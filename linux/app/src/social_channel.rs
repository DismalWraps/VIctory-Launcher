// The local control channel of Palmline Social: the in-game overlay talks to the launcher,
// never to the server, as the game holds no account token. While Social is on and a player is
// signed in, the launcher listens on a unix socket in $XDG_RUNTIME_DIR (mode 0600; for native
// tools and tests) and on 127.0.0.1 with a port of the system's choosing (a Windows program
// under Wine or Proton reaches TCP, not a unix socket). Both take one key of 64 hex digits, new
// each launcher start; the game is told the address and the key at its start
// (PALMLINE_SOCIAL_ADDR, PALMLINE_SOCIAL_KEY), never through a file.
//
// One JSON object a line (at most 16 KiB). The first line is a hello with the key, within 5
// seconds; then requests ({id, op, …}) that go to the server with the launcher's tokens, and
// pushes from its event stream ({push, n, at, text, data}). The last 100 pushes are kept.
// Limits per connection: 10 requests a second and 300 a minute, a crew message every 2 seconds
// and 20 a minute, an invite accepted every 5 seconds; at most 4 calls to the server at once,
// 20 more waiting. Five wrong keys close the channel for the rest of the launcher start.
// GPL-3.0-or-later.

use crate::app::App;
use crate::social::{rfc3339, ApiErr, Build, Client};
use eframe::egui;
use serde_json::{json, Value};
use std::collections::{HashMap, VecDeque};
use std::io::{BufRead, BufReader, Read, Write};
use std::net::{Ipv4Addr, Shutdown, SocketAddr, TcpListener, TcpStream};
use std::os::unix::fs::PermissionsExt;
use std::os::unix::net::{UnixListener, UnixStream};
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, AtomicU32, AtomicU64, Ordering};
use std::sync::mpsc::{channel, Receiver, Sender};
use std::sync::{Arc, Condvar, Mutex, MutexGuard};
use std::time::{Duration, Instant};

pub const PROTO: u64 = 1;
pub const LINE_MAX: usize = 16 * 1024;
pub const HELLO_WAIT: Duration = Duration::from_secs(5);
pub const BAD_KEYS_MAX: u32 = 5;
pub const KEEP: usize = 100;
const AT_ONCE: usize = 4;
const QUEUE: usize = 20;
const CONNS: usize = 8;
const BODY_MAX: usize = 500;
/// The switches a start gets, and that no file and no line of the log shows.
pub const ADDR_VAR: &str = "PALMLINE_SOCIAL_ADDR";
pub const KEY_VAR: &str = "PALMLINE_SOCIAL_KEY";
/// Each push and the text it is said with.
pub const PUSHES: [(&str, &str); 9] = [
    ("friend_online", "socPushOnline"),
    ("friend_request", "socPushRequest"),
    ("invite", "socPushInvite"),
    ("invite_gone", "socPushGone"),
    ("crew_message", "socPushCrew"),
    ("achievement", "socPushAchievement"),
    ("notice", "socPushNotice"),
    ("join", "socPushJoin"),
    ("social_offline", "socPushOffline"),
];

/// What the channel asks of the server: the launcher's client, or a fake one in the tests.
pub trait Api: Send + Sync + 'static {
    fn call(&self, method: &str, path: &str, body: Option<Value>) -> Result<Value, ApiErr>;
}
impl Api for Client {
    fn call(&self, method: &str, path: &str, body: Option<Value>) -> Result<Value, ApiErr> {
        Client::call(self, method, path, body)
    }
}

/// What the game asked of the launcher itself.
#[derive(Clone, Debug, PartialEq)]
pub enum Ask {
    /// An invite accepted in the game: the running game ended and started into the session.
    Join { invite: String, session_id: String, bundle: String },
    /// The game says where it is: story or mp.
    State(String),
}
pub type Hook = Arc<dyn Fn(Ask) + Send + Sync>;

/// `n` random bytes as hex, from the system's generator.
pub fn random_hex(n: usize) -> std::io::Result<String> {
    let mut b = vec![0u8; n];
    std::fs::File::open("/dev/urandom")?.read_exact(&mut b)?;
    Ok(b.iter().map(|x| format!("{:02x}", x)).collect())
}
/// A key for one launcher start.
pub fn new_key() -> std::io::Result<String> {
    random_hex(32)
}
/// The same text, compared in a time that does not tell where they differ.
fn same(a: &str, b: &str) -> bool {
    a.len() == b.len() && a.bytes().zip(b.bytes()).fold(0u8, |x, (p, q)| x | (p ^ q)) == 0
}
/// A switch that no line of the log shows (the channel's, a session's ticket): its value hidden.
pub fn secret_switch(name: &str) -> bool {
    name.ends_with("_SOCIAL_KEY") || name.ends_with("_SOCIAL_ADDR") || name.ends_with("_MP_TICKET")
}
pub fn hide_secret(arg: &str) -> String {
    match arg.split_once('=') {
        Some((k, _)) if secret_switch(k) => format!("{}=…", k),
        _ => arg.to_string(),
    }
}

// ---- A connection, over either listener ----

enum Conn {
    Tcp(TcpStream),
    Unix(UnixStream),
}
impl Conn {
    fn try_clone(&self) -> std::io::Result<Conn> {
        Ok(match self {
            Conn::Tcp(s) => Conn::Tcp(s.try_clone()?),
            Conn::Unix(s) => Conn::Unix(s.try_clone()?),
        })
    }
    fn shutdown(&self) {
        let _ = match self {
            Conn::Tcp(s) => s.shutdown(Shutdown::Both),
            Conn::Unix(s) => s.shutdown(Shutdown::Both),
        };
    }
    fn set_write_timeout(&self, d: Duration) {
        let _ = match self {
            Conn::Tcp(s) => s.set_write_timeout(Some(d)),
            Conn::Unix(s) => s.set_write_timeout(Some(d)),
        };
    }
}
impl Read for Conn {
    fn read(&mut self, b: &mut [u8]) -> std::io::Result<usize> {
        match self {
            Conn::Tcp(s) => s.read(b),
            Conn::Unix(s) => s.read(b),
        }
    }
}
impl Write for Conn {
    fn write(&mut self, b: &[u8]) -> std::io::Result<usize> {
        match self {
            Conn::Tcp(s) => s.write(b),
            Conn::Unix(s) => s.write(b),
        }
    }
    fn flush(&mut self) -> std::io::Result<()> {
        match self {
            Conn::Tcp(s) => s.flush(),
            Conn::Unix(s) => s.flush(),
        }
    }
}

/// A line: its text, or the end (closed, cut off, too long, not UTF-8).
fn read_line<R: Read>(r: &mut BufReader<R>) -> Option<String> {
    let mut buf = Vec::new();
    match r.by_ref().take(LINE_MAX as u64 + 1).read_until(b'\n', &mut buf) {
        Ok(n) if n > 0 && buf.last() == Some(&b'\n') => {
            buf.pop();
            if buf.last() == Some(&b'\r') {
                buf.pop();
            }
            String::from_utf8(buf).ok()
        }
        _ => None,
    }
}
fn send(w: &Mutex<Conn>, v: &Value) -> bool {
    let mut line = v.to_string();
    line.push('\n');
    match w.lock() {
        Ok(mut c) => c.write_all(line.as_bytes()).and_then(|_| c.flush()).is_ok(),
        Err(_) => false,
    }
}
type Answer = Result<Value, (String, String)>;
fn answer(w: &Mutex<Conn>, id: &Value, a: Answer) {
    let v = match a {
        Ok(data) => json!({ "id": id, "ok": true, "data": data }),
        Err((code, message)) => json!({ "id": id, "ok": false, "error": code, "message": message }),
    };
    send(w, &v);
}
fn fault(code: &str, message: &str) -> (String, String) {
    (code.to_string(), message.to_string())
}
/// A server's answer as the game is told it: no answer or no sign-in is "offline"; its own
/// codes are passed through.
fn api_fault(e: ApiErr) -> (String, String) {
    match &e {
        ApiErr::Net(t) => fault("offline", t),
        ApiErr::Status { code, error, message, .. } => {
            if *code == 401 || error == "signed_out" {
                fault("offline", "the launcher is signed out")
            } else {
                (error.clone(), if message.is_empty() { e.text() } else { message.clone() })
            }
        }
    }
}

// ---- The limits of one connection ----

#[derive(Default)]
struct Limits {
    all: VecDeque<Instant>,
    crew: VecDeque<Instant>,
    accept: Option<Instant>,
}
impl Limits {
    /// Whether a request may go; counted where it may.
    fn take(&mut self, op: &str, now: Instant) -> bool {
        let minute = Duration::from_secs(60);
        while self.all.front().map(|t| now.duration_since(*t) >= minute).unwrap_or(false) {
            self.all.pop_front();
        }
        while self.crew.front().map(|t| now.duration_since(*t) >= minute).unwrap_or(false) {
            self.crew.pop_front();
        }
        let second = self.all.iter().rev().take_while(|t| now.duration_since(**t) < Duration::from_secs(1)).count();
        if second >= 10 || self.all.len() >= 300 {
            return false;
        }
        if op == "crew_send" && (self.crew.back().map(|t| now.duration_since(*t) < Duration::from_secs(2)).unwrap_or(false) || self.crew.len() >= 20) {
            return false;
        }
        if op == "invite_accept" && self.accept.map(|t| now.duration_since(t) < Duration::from_secs(5)).unwrap_or(false) {
            return false;
        }
        self.all.push_back(now);
        if op == "crew_send" {
            self.crew.push_back(now);
        }
        if op == "invite_accept" {
            self.accept = Some(now);
        }
        true
    }
}

/// At most 4 calls to the server at once; 20 more wait, beyond that the answer is rate_limited.
#[derive(Default)]
struct Gate {
    m: Mutex<(usize, usize)>,
    cv: Condvar,
}
impl Gate {
    fn lock(&self) -> MutexGuard<'_, (usize, usize)> {
        self.m.lock().unwrap_or_else(|e| e.into_inner())
    }
    /// A place in the line, or none.
    fn reserve(&self) -> bool {
        let mut g = self.lock();
        if g.0 + g.1 >= AT_ONCE + QUEUE {
            return false;
        }
        g.1 += 1;
        true
    }
    /// A reserved call run, once one of the 4 is free.
    fn run<T>(&self, f: impl FnOnce() -> T) -> T {
        let mut g = self.lock();
        while g.0 >= AT_ONCE {
            g = self.cv.wait(g).unwrap_or_else(|e| e.into_inner());
        }
        g.1 -= 1;
        g.0 += 1;
        drop(g);
        let out = f();
        self.lock().0 -= 1;
        self.cv.notify_all();
        out
    }
}

// ---- The channel ----

struct Out {
    id: u64,
    w: Arc<Mutex<Conn>>,
    ready: Arc<AtomicBool>,
}

struct Shared {
    key: String,
    hello_wait: Duration,
    stop: AtomicBool,
    bad_keys: AtomicU32,
    next_conn: AtomicU64,
    conns: Mutex<Vec<Out>>,
    notes: Mutex<(u64, VecDeque<Value>)>,
    gate: Gate,
    api: Arc<dyn Api>,
    hook: Hook,
    lang: Mutex<String>,
    build: Mutex<Option<Build>>,
    me: Mutex<Value>,
    /// Friends by id: their name and last state (for friend_online).
    friends: Mutex<HashMap<String, (String, String)>>,
    /// Crews by id: {id, tag, name}.
    crews: Mutex<HashMap<String, Value>>,
    sock: Option<PathBuf>,
}

fn lock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| e.into_inner())
}

pub struct Opts {
    /// Where the unix socket goes ($XDG_RUNTIME_DIR); none: TCP only.
    pub run_dir: Option<PathBuf>,
    pub key: String,
    pub lang: String,
    pub hello_wait: Duration,
}

pub struct Channel {
    s: Arc<Shared>,
    addr: SocketAddr,
}

impl Channel {
    pub fn start(api: Arc<dyn Api>, hook: Hook, o: Opts) -> std::io::Result<Channel> {
        if o.key.len() != 64 {
            return Err(std::io::Error::new(std::io::ErrorKind::InvalidInput, "key"));
        }
        // (The loopback address only: never 0.0.0.0 or ::.)
        let tcp = TcpListener::bind((Ipv4Addr::LOCALHOST, 0))?;
        let addr = tcp.local_addr()?;
        tcp.set_nonblocking(true)?;
        let mut unix = None;
        let mut sock = None;
        if let Some(d) = o.run_dir.filter(|d| d.is_absolute() && d.is_dir()) {
            let p = d.join(format!("palmline-social-{}.sock", random_hex(16)?));
            if let Ok(l) = UnixListener::bind(&p) {
                if std::fs::set_permissions(&p, std::fs::Permissions::from_mode(0o600)).is_ok() && l.set_nonblocking(true).is_ok() {
                    unix = Some(l);
                    sock = Some(p);
                } else {
                    let _ = std::fs::remove_file(&p);
                }
            }
        }
        let s = Arc::new(Shared {
            key: o.key,
            hello_wait: o.hello_wait,
            stop: AtomicBool::new(false),
            bad_keys: AtomicU32::new(0),
            next_conn: AtomicU64::new(1),
            conns: Mutex::new(Vec::new()),
            notes: Mutex::new((0, VecDeque::new())),
            gate: Gate::default(),
            api,
            hook,
            lang: Mutex::new(o.lang),
            build: Mutex::new(None),
            me: Mutex::new(Value::Null),
            friends: Mutex::new(HashMap::new()),
            crews: Mutex::new(HashMap::new()),
            sock,
        });
        let st = s.clone();
        std::thread::spawn(move || {
            while !st.stop.load(Ordering::SeqCst) {
                match tcp.accept() {
                    Ok((c, _)) => {
                        let _ = c.set_nonblocking(false);
                        serve(&st, Conn::Tcp(c));
                    }
                    Err(_) => std::thread::sleep(Duration::from_millis(40)),
                }
            }
        });
        if let Some(l) = unix {
            let su = s.clone();
            std::thread::spawn(move || {
                while !su.stop.load(Ordering::SeqCst) {
                    match l.accept() {
                        Ok((c, _)) => {
                            let _ = c.set_nonblocking(false);
                            serve(&su, Conn::Unix(c));
                        }
                        Err(_) => std::thread::sleep(Duration::from_millis(40)),
                    }
                }
            });
        }
        Ok(Channel { s, addr })
    }
    pub fn addr(&self) -> SocketAddr {
        self.addr
    }
    pub fn sock(&self) -> Option<&Path> {
        self.s.sock.as_deref()
    }
    /// Closed: stopped, or after five wrong keys.
    pub fn closed(&self) -> bool {
        self.s.stop.load(Ordering::SeqCst)
    }
    /// The switches a start gets (none once closed).
    pub fn env(&self) -> Vec<(String, String)> {
        if self.closed() {
            return Vec::new();
        }
        vec![(ADDR_VAR.into(), self.addr.to_string()), (KEY_VAR.into(), self.s.key.clone())]
    }
    pub fn set_lang(&self, lang: &str) {
        let mut l = lock(&self.s.lang);
        if *l != lang {
            *l = lang.to_string();
        }
    }
    pub fn set_build(&self, b: &Build) {
        let mut g = lock(&self.s.build);
        if g.as_ref() != Some(b) {
            *g = Some(b.clone());
        }
    }
    /// The player's /me: their id (their own crew messages are not pushed), their active crew.
    pub fn set_me(&self, me: &Value) {
        self.s.keep_me(me);
    }
    /// The friends list (GET /friends): names and states, without pushes.
    pub fn seed_friends(&self, v: &Value) {
        let mut m = HashMap::new();
        for f in arr(v, "friends") {
            let state = f["presence"]["state"].as_str().unwrap_or("offline").to_string();
            m.insert(js(&f, "id"), (js(&f, "name"), state));
        }
        *lock(&self.s.friends) = m;
    }
    /// The player's crews (GET /me/crews).
    pub fn seed_crews(&self, v: &Value) {
        let mut g = lock(&self.s.crews);
        for c in arr(v, "crews") {
            g.insert(js(&c, "id"), json!({ "id": c["id"], "tag": c["tag"], "name": c["name"] }));
        }
    }
    /// What the event stream told ({events: [{type, data}]}), as pushes.
    pub fn on_events(&self, v: &Value) {
        for e in arr(v, "events") {
            for (kind, data) in self.s.event_pushes(&js(&e, "type"), &e["data"]) {
                self.s.push(kind, data);
            }
        }
    }
    /// A push to every game that said hello; the last 100 kept.
    pub fn push(&self, kind: &str, data: Value) {
        self.s.push(kind, data);
    }
    /// Stopped; with `offline`, the games told first (Social off, signed out, the launcher
    /// closing).
    pub fn stop(&self, offline: bool) {
        if offline && !self.closed() {
            self.s.push("social_offline", json!({}));
        }
        self.s.shut();
    }
}
impl Drop for Channel {
    fn drop(&mut self) {
        self.s.shut();
    }
}

fn js(v: &Value, k: &str) -> String {
    match &v[k] {
        Value::String(s) => s.clone(),
        Value::Number(n) => n.to_string(),
        _ => String::new(),
    }
}
fn arr(v: &Value, k: &str) -> Vec<Value> {
    v[k].as_array().cloned().unwrap_or_default()
}
/// An id as the server writes them (digits, letters, - and _), from text or a number.
fn id_of(v: &Value) -> Option<String> {
    let s = match v {
        Value::String(s) => s.clone(),
        Value::Number(n) if n.is_u64() => n.to_string(),
        _ => return None,
    };
    (!s.is_empty() && s.len() <= 40 && s.chars().all(|c| c.is_ascii_alphanumeric() || c == '-' || c == '_')).then_some(s)
}
fn person(v: &Value) -> Value {
    json!({ "id": v["id"], "name": v["name"] })
}
fn session_short(v: &Value) -> Value {
    json!({ "name": v["name"], "lobby": v["lobby"], "players": v["players"], "max": v["max"] })
}
fn friend_view(f: &Value) -> Value {
    let p = &f["presence"];
    let state = p["state"].as_str().unwrap_or("offline");
    let mut out = json!({ "id": f["id"], "name": f["name"], "state": state });
    if state == "session" {
        let s = &p["session"];
        out["session"] = json!({ "name": s["name"], "players": s["players"], "max": s["max"], "joinable": s["joinable"].as_bool().unwrap_or(false) });
    }
    out
}
fn invite_view(i: &Value) -> Value {
    json!({ "id": i["id"], "from": person(&i["from"]), "session": session_short(&i["session"]), "expires_at": i["expires_at"] })
}
fn message_view(m: &Value) -> Value {
    json!({ "id": m["id"], "author": person(&m["author"]), "body": m["body"], "created_at": m["created_at"] })
}

fn serve(s: &Arc<Shared>, c: Conn) {
    if s.stop.load(Ordering::SeqCst) || lock(&s.conns).len() >= CONNS {
        return;
    }
    let s = s.clone();
    std::thread::spawn(move || {
        let Ok(w) = c.try_clone() else { return };
        w.set_write_timeout(Duration::from_secs(5));
        let w = Arc::new(Mutex::new(w));
        let id = s.next_conn.fetch_add(1, Ordering::SeqCst);
        let ready = Arc::new(AtomicBool::new(false));
        let keyed = Arc::new(AtomicBool::new(false));
        lock(&s.conns).push(Out { id, w: w.clone(), ready: ready.clone() });
        // (The hello within its time, or the connection closed without an answer.)
        {
            let (w, keyed, wait) = (w.clone(), keyed.clone(), s.hello_wait);
            std::thread::spawn(move || {
                std::thread::sleep(wait);
                if !keyed.load(Ordering::SeqCst) {
                    lock(&w).shutdown();
                }
            });
        }
        if !s.stop.load(Ordering::SeqCst) {
            s.session(c, &w, &ready, &keyed);
        }
        lock(&s.conns).retain(|o| o.id != id);
        lock(&w).shutdown();
    });
}

impl Shared {
    fn shut(&self) {
        self.stop.store(true, Ordering::SeqCst);
        for o in lock(&self.conns).drain(..) {
            lock(&o.w).shutdown();
        }
        if let Some(p) = &self.sock {
            let _ = std::fs::remove_file(p);
        }
    }

    fn text(&self, kind: &str, data: &Value) -> String {
        let Some((_, key)) = PUSHES.iter().find(|(k, _)| *k == kind) else { return String::new() };
        let lang = lock(&self.lang).clone();
        let body: String = data["message"]["body"].as_str().unwrap_or("").chars().take(120).collect();
        let values: Vec<String> = match kind {
            "friend_online" => vec![js(data, "name")],
            "friend_request" | "invite" => vec![js(&data["from"], "name"), js(&data["session"], "name")],
            "crew_message" => vec![js(&data["crew"], "tag"), js(&data["message"]["author"], "name"), body],
            "achievement" => vec![js(data, "name")],
            "notice" => vec![js(data, "text")],
            _ => Vec::new(),
        };
        let mut s = crate::texts::t(&lang, key);
        for (i, v) in values.iter().enumerate() {
            s = s.replace(&format!("{{{}}}", i), v);
        }
        s
    }

    fn push(&self, kind: &str, data: Value) {
        let text = self.text(kind, &data);
        let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0);
        let p = {
            let mut g = lock(&self.notes);
            g.0 += 1;
            let p = json!({ "push": kind, "n": g.0, "at": rfc3339(now), "text": text, "data": data });
            g.1.push_back(p.clone());
            while g.1.len() > KEEP {
                g.1.pop_front();
            }
            p
        };
        let outs: Vec<Arc<Mutex<Conn>>> = lock(&self.conns).iter().filter(|o| o.ready.load(Ordering::SeqCst)).map(|o| o.w.clone()).collect();
        for w in outs {
            send(&w, &p);
        }
    }

    fn notes_after(&self, after: u64) -> Value {
        let g = lock(&self.notes);
        let list: Vec<Value> = g.1.iter().filter(|p| p["n"].as_u64().unwrap_or(0) > after).cloned().collect();
        json!({ "notifications": list, "next": g.0 })
    }

    /// An event of the server's stream as pushes (none for most).
    fn event_pushes(&self, kind: &str, d: &Value) -> Vec<(&'static str, Value)> {
        match kind {
            "presence" => {
                let who = js(d, "account");
                let new = d["state"].as_str().unwrap_or("offline").to_string();
                let mut f = lock(&self.friends);
                let Some((name, old)) = f.get_mut(&who) else { return Vec::new() };
                let went_on = old == "offline" && new != "offline";
                *old = new.clone();
                if went_on {
                    return vec![("friend_online", json!({ "id": who, "name": name.clone(), "state": new }))];
                }
                Vec::new()
            }
            "friend_request" => vec![("friend_request", json!({ "id": d["id"], "from": person(&d["from"]) }))],
            "invite" => vec![("invite", json!({ "id": d["id"], "from": person(&d["from"]), "session": session_short(&d["session"]) }))],
            "invite_gone" => vec![("invite_gone", json!({ "id": d["id"], "why": d["why"] }))],
            "crew_message" => {
                let me = js(&lock(&self.me), "id");
                if d["deleted"].as_bool().unwrap_or(false) || (!me.is_empty() && js(&d["author"], "id") == me) {
                    return Vec::new();
                }
                let cid = js(d, "crew");
                let crew = lock(&self.crews).get(&cid).cloned().unwrap_or_else(|| json!({ "id": cid }));
                vec![("crew_message", json!({ "crew": crew, "message": message_view(d) }))]
            }
            "achievement" | "mp_achievement" => vec![("achievement", json!({ "id": d["id"], "name": d["name"] }))],
            "notice" => vec![("notice", json!({ "text": d["text"] }))],
            _ => Vec::new(),
        }
    }

    /// The player's /me kept, with their active crew.
    fn keep_me(&self, me: &Value) {
        if let Some(c) = me.get("active_crew").filter(|c| c["id"].is_string()) {
            lock(&self.crews).insert(js(c, "id"), json!({ "id": c["id"], "tag": c["tag"], "name": c["name"] }));
        }
        *lock(&self.me) = me.clone();
    }
    /// The account as the hello answers it.
    fn account(&self) -> Answer {
        let me = match self.api.call("GET", "/me", None) {
            Ok(v) => {
                self.keep_me(&v);
                v
            }
            Err(e) => {
                let kept = lock(&self.me).clone();
                if kept.is_null() {
                    return Err(api_fault(e));
                }
                kept
            }
        };
        let tag = me["active_crew"]["tag"].clone();
        Ok(json!({ "id": me["id"], "name": me["name"], "crew_tag": if tag.is_string() { tag } else { Value::Null } }))
    }
    /// The crew asked for, or the active one.
    fn crew_of(&self, v: &Value) -> Result<String, (String, String)> {
        if !v["crew"].is_null() {
            return id_of(&v["crew"]).ok_or_else(|| fault("bad_request", "crew is not an id"));
        }
        let mut me = lock(&self.me).clone();
        if me.is_null() {
            me = self.api.call("GET", "/me", None).map_err(api_fault)?;
            self.keep_me(&me);
        }
        id_of(&me["active_crew"]["id"]).ok_or_else(|| fault("not_found", "no active crew"))
    }
    fn crew_card(&self, id: &str) -> Value {
        if let Some(c) = lock(&self.crews).get(id).cloned() {
            return c;
        }
        match self.api.call("GET", &format!("/crews/{}", id), None) {
            Ok(c) => {
                let card = json!({ "id": c["id"], "tag": c["tag"], "name": c["name"] });
                lock(&self.crews).insert(id.to_string(), card.clone());
                card
            }
            Err(_) => json!({ "id": id }),
        }
    }

    /// A request that goes to the server.
    fn call_op(&self, op: &str, v: &Value) -> Answer {
        let api = &self.api;
        match op {
            "friends" => {
                let f = api.call("GET", "/friends", None).map_err(api_fault)?;
                Ok(json!({ "friends": arr(&f, "friends").iter().map(friend_view).collect::<Vec<_>>() }))
            }
            "invites" => {
                let i = api.call("GET", "/invites", None).map_err(api_fault)?;
                Ok(json!({ "invites": arr(&i, "invites").iter().map(invite_view).collect::<Vec<_>>() }))
            }
            "invite_accept" => {
                let id = id_of(&v["invite"]).ok_or_else(|| fault("bad_request", "invite is not an id"))?;
                let build = lock(&self.build).clone().filter(|b| !b.game_build.is_empty()).ok_or_else(|| fault("not_ready", "the launcher does not know the game's build yet"))?;
                let r = api.call("POST", &format!("/invites/{}/accept", id), Some(build.json())).map_err(api_fault)?;
                let (sid, bundle) = (js(&r, "session_id"), js(&r, "bundle"));
                if bundle.is_empty() {
                    return Err(fault("offline", "the server gave no ticket"));
                }
                Ok(json!({ "join": { "session_id": sid, "bundle": bundle, "restart": true } }))
            }
            "invite_decline" => {
                let id = id_of(&v["invite"]).ok_or_else(|| fault("bad_request", "invite is not an id"))?;
                api.call("POST", &format!("/invites/{}/decline", id), None).map_err(api_fault)?;
                Ok(json!({}))
            }
            "crew_messages" => {
                let crew = self.crew_of(v)?;
                let mut path = format!("/crews/{}/messages?limit=50", crew);
                if !v["before"].is_null() {
                    path.push_str(&format!("&before={}", id_of(&v["before"]).filter(|b| b.chars().all(|c| c.is_ascii_digit())).ok_or_else(|| fault("bad_request", "before is not a message id"))?));
                }
                let m = api.call("GET", &path, None).map_err(api_fault)?;
                let list: Vec<Value> = arr(&m, "messages").iter().filter(|x| !x["deleted"].as_bool().unwrap_or(false)).map(message_view).collect();
                Ok(json!({ "crew": self.crew_card(&crew), "messages": list }))
            }
            "crew_send" => {
                let crew = self.crew_of(v)?;
                let body = v["body"].as_str().unwrap_or("").trim().to_string();
                if body.is_empty() || body.chars().count() > BODY_MAX {
                    return Err(fault("bad_request", "body: 1 to 500 characters"));
                }
                let m = api.call("POST", &format!("/crews/{}/messages", crew), Some(json!({ "body": body }))).map_err(api_fault)?;
                Ok(json!({ "message": message_view(&m) }))
            }
            _ => Err(fault("unknown_op", op)),
        }
    }

    /// One connection: the hello, then its requests until it ends.
    fn session(self: &Arc<Self>, c: Conn, w: &Arc<Mutex<Conn>>, ready: &AtomicBool, keyed: &AtomicBool) {
        let mut r = BufReader::new(c);
        let Some(line) = read_line(&mut r) else { return };
        let Ok(v) = serde_json::from_str::<Value>(&line) else { return };
        if v["op"].as_str() != Some("hello") {
            return;
        }
        let id = v.get("id").cloned().unwrap_or(Value::Null);
        if !same(v["key"].as_str().unwrap_or(""), &self.key) {
            send(w, &json!({ "id": id, "ok": false, "error": "bad_key", "message": "wrong key" }));
            if self.bad_keys.fetch_add(1, Ordering::SeqCst) + 1 >= BAD_KEYS_MAX {
                self.shut();
            }
            return;
        }
        keyed.store(true, Ordering::SeqCst);
        if !v["proto"].is_null() && v["proto"].as_u64() != Some(PROTO) {
            answer(w, &id, Err(fault("bad_request", "proto 1 only")));
            return;
        }
        match self.account() {
            Ok(a) => {
                // (Ready under the writer's lock: no push comes before this answer.)
                let mut c = lock(w);
                ready.store(true, Ordering::SeqCst);
                let line = format!("{}\n", json!({ "id": id, "ok": true, "data": { "proto": PROTO, "social": "on", "account": a } }));
                if c.write_all(line.as_bytes()).and_then(|_| c.flush()).is_err() {
                    return;
                }
            }
            Err(e) => {
                answer(w, &id, Err(e));
                return;
            }
        }
        let mut lim = Limits::default();
        loop {
            if self.stop.load(Ordering::SeqCst) {
                return;
            }
            let Some(line) = read_line(&mut r) else { return };
            let v = match serde_json::from_str::<Value>(&line) {
                Ok(v @ Value::Object(_)) => v,
                _ => {
                    answer(w, &Value::Null, Err(fault("bad_request", "not a JSON object")));
                    continue;
                }
            };
            let id = v.get("id").cloned().unwrap_or(Value::Null);
            if !id.is_number() {
                answer(w, &id, Err(fault("bad_request", "id is not a number")));
                continue;
            }
            let op = v["op"].as_str().unwrap_or("").to_string();
            if !lim.take(&op, Instant::now()) {
                answer(w, &id, Err(fault("rate_limited", "too many requests")));
                continue;
            }
            match op.as_str() {
                "bye" => return,
                "hello" => answer(w, &id, Err(fault("bad_request", "hello was said"))),
                "notifications" => answer(w, &id, Ok(self.notes_after(v["after"].as_u64().unwrap_or(0)))),
                "set_state" => match v["state"].as_str() {
                    Some(st @ ("story" | "mp")) => {
                        (self.hook)(Ask::State(st.to_string()));
                        answer(w, &id, Ok(json!({})));
                    }
                    _ => answer(w, &id, Err(fault("bad_request", "state: story or mp"))),
                },
                "friends" | "invites" | "invite_accept" | "invite_decline" | "crew_messages" | "crew_send" => {
                    if !self.gate.reserve() {
                        answer(w, &id, Err(fault("rate_limited", "too many calls waiting")));
                        continue;
                    }
                    let (s, w) = (self.clone(), w.clone());
                    std::thread::spawn(move || {
                        let a = s.gate.run(|| s.call_op(&op, &v));
                        let join = if op == "invite_accept" { a.as_ref().ok().map(|d| d["join"].clone()) } else { None };
                        answer(&w, &id, a);
                        // (The accept also pushed once; then the game is ended and started into
                        // the session.)
                        if let Some(j) = join {
                            s.push("join", j.clone());
                            (s.hook)(Ask::Join { invite: id_of(&v["invite"]).unwrap_or_default(), session_id: js(&j, "session_id"), bundle: js(&j, "bundle") });
                        }
                    });
                }
                _ => answer(w, &id, Err(fault("unknown_op", &op))),
            }
        }
    }
}

// ---- In the launcher ----

/// The channel as the launcher keeps it.
pub struct ChanView {
    pub chan: Option<Channel>,
    /// The key of this launcher start.
    pub key: String,
    /// Closed for the rest of this launcher start (five wrong keys, or it could not start).
    pub dead: bool,
    pub tx: Sender<Ask>,
    pub rx: Receiver<Ask>,
    /// What the game said where it is (story or mp); none until it says.
    pub game_state: Option<String>,
}
impl Default for ChanView {
    fn default() -> Self {
        let (tx, rx) = channel();
        ChanView { chan: None, key: String::new(), dead: false, tx, rx, game_state: None }
    }
}

impl App {
    /// Each frame: the channel runs while Social is on and a player is signed in.
    pub fn soc_channel_step(&mut self, ctx: &egui::Context) {
        let want = self.cfg.social_on == Some(true) && !self.social.fake && !self.shot_mode() && self.soc_signed_in();
        if !want {
            if self.social.chan.chan.is_some() {
                self.soc_channel_stop();
            }
            return;
        }
        if self.social.chan.chan.is_none() && !self.social.chan.dead {
            self.soc_channel_start(ctx);
        }
        if self.social.chan.chan.as_ref().map(|c| c.closed()).unwrap_or(false) {
            self.social.chan.chan = None;
            self.social.chan.dead = true;
        }
        if let Some(ch) = &self.social.chan.chan {
            ch.set_lang(&self.lang);
            if let Some(b) = &self.social.play.build {
                ch.set_build(b);
            }
        }
        while let Ok(a) = self.social.chan.rx.try_recv() {
            match a {
                Ask::State(st) => {
                    if self.social.chan.game_state.as_deref() != Some(st.as_str()) {
                        self.social.chan.game_state = Some(st);
                        self.social.beat = None;
                    }
                }
                Ask::Join { invite, bundle, .. } => self.soc_channel_join(&invite, &bundle),
            }
        }
    }
    fn soc_channel_start(&mut self, ctx: &egui::Context) {
        let Some(cl) = self.social.client.clone() else { return };
        if self.social.chan.key.is_empty() {
            match new_key() {
                Ok(k) => self.social.chan.key = k,
                Err(_) => {
                    self.social.chan.dead = true;
                    return;
                }
            }
        }
        let (tx, c2) = (self.social.chan.tx.clone(), ctx.clone());
        let hook: Hook = Arc::new(move |a| {
            let _ = tx.send(a);
            c2.request_repaint();
        });
        let run_dir = std::env::var_os("XDG_RUNTIME_DIR").map(PathBuf::from);
        let o = Opts { run_dir, key: self.social.chan.key.clone(), lang: self.lang.clone(), hello_wait: HELLO_WAIT };
        match Channel::start(Arc::new(cl), hook, o) {
            Ok(ch) => {
                if let Some(v) = self.social.data.get("me") {
                    ch.set_me(v);
                }
                if let Some(v) = self.social.data.get("friends") {
                    ch.seed_friends(v);
                }
                if let Some(v) = self.social.data.get("crews") {
                    ch.seed_crews(v);
                }
                match &self.social.play.build {
                    Some(b) => ch.set_build(b),
                    None => self.soc_build(),
                }
                self.social.chan.chan = Some(ch);
            }
            Err(_) => self.social.chan.dead = true,
        }
    }
    /// Stopped, the games told "social offline" (Social off, signed out, the launcher closing).
    pub fn soc_channel_stop(&mut self) {
        if let Some(ch) = self.social.chan.chan.take() {
            ch.stop(true);
        }
    }
    /// The switches of the channel for a start: only with Social on and signed in.
    pub fn soc_channel_env(&self) -> Vec<(String, String)> {
        if self.cfg.social_on != Some(true) || self.social.fake || !self.soc_signed_in() {
            return Vec::new();
        }
        self.social.chan.chan.as_ref().map(|c| c.env()).unwrap_or_default()
    }
    /// An invite accepted in the game: the game ended as its Stop does, and started again into
    /// the session (no question: the player asked in the game).
    fn soc_channel_join(&mut self, invite: &str, bundle: &str) {
        let name = self.social.data.get("invites").map(|v| arr(v, "invites")).unwrap_or_default().iter().find(|i| js(i, "id") == invite).map(|i| js(&i["session"], "name")).unwrap_or_default();
        let kin = self.soc_kin();
        let env = vec![(format!("{}_MP", kin), "hub".to_string()), (format!("{}_MP_TICKET", kin), bundle.to_string())];
        self.social.play.mp_hub = true;
        if let Some(s) = self.session.as_mut() {
            s.ask_stop();
            let l = self.tf("stopAsked", &[&self.cfg.stop_grace.to_string()]);
            self.say(&l);
            let l = self.tf("socStarting", &[&name]);
            self.say(&l);
            self.social.play.join_after = Some(env);
        } else {
            self.soc_start_with(env, &name, true);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::io::BufReader;

    /// A server that answers from a table, and writes down what it was asked.
    #[derive(Default)]
    struct FakeApi {
        asked: Mutex<Vec<(String, String, Option<Value>)>>,
        sent: Mutex<Vec<String>>,
    }
    impl Api for FakeApi {
        fn call(&self, method: &str, path: &str, body: Option<Value>) -> Result<Value, ApiErr> {
            lock(&self.asked).push((method.into(), path.into(), body.clone()));
            let me = json!({ "id": "P100", "name": "Sunrunner", "active_crew": { "id": "c7", "tag": "PALM", "name": "Palm Crew" } });
            match (method, path) {
                ("GET", "/me") => Ok(me),
                ("GET", "/friends") => Ok(json!({ "friends": [
                    { "id": "P2", "name": "Ana", "avatar": "p:1", "presence": { "account": "P2", "state": "session", "session": { "id": "s9", "name": "Night run", "lobby": "friends", "players": 2, "max": 8, "joinable": true } } },
                    { "id": "P3", "name": "Bo", "avatar": "p:2", "presence": { "account": "P3", "state": "offline", "last_seen": "2026-12-13T10:00:00Z" } }
                ], "incoming": [], "outgoing": [] })),
                ("GET", "/invites") => Ok(json!({ "invites": [ { "id": "7", "from": { "id": "P2", "name": "Ana", "avatar": "p:1" }, "state": "open", "expires_at": "2026-12-13T12:00:00Z", "session": { "id": "s9", "name": "Night run", "lobby": "friends", "players": 2, "max": 8, "host": null } } ] })),
                ("POST", "/invites/7/accept") => Ok(json!({ "session_id": "s9", "lobby": "friends", "peer": 2, "bundle": "pb1.ticket", "bundle_expires_in": 120 })),
                ("POST", "/invites/8/accept") => Err(ApiErr::Status { code: 410, error: "invite_gone".into(), message: "this invite has expired or was withdrawn".into(), body: Value::Null }),
                ("POST", "/invites/7/decline") => Ok(Value::Null),
                ("POST", "/crews/c7/messages") => {
                    let b = body.unwrap_or_default()["body"].as_str().unwrap_or("").to_string();
                    lock(&self.sent).push(b.clone());
                    Ok(json!({ "id": format!("{}", 500 + lock(&self.sent).len()), "crew": "c7", "author": { "id": "P100", "name": "Sunrunner", "avatar": "p:3" }, "body": b, "deleted": false, "created_at": "2026-12-13T11:00:00Z" }))
                }
                ("GET", p) if p.starts_with("/crews/c7/messages") => {
                    let list: Vec<Value> = lock(&self.sent).iter().enumerate().rev().map(|(i, b)| json!({ "id": format!("{}", 501 + i), "crew": "c7", "author": { "id": "P100", "name": "Sunrunner", "avatar": "p:3" }, "body": b, "deleted": false, "created_at": "2026-12-13T11:00:00Z" })).collect();
                    Ok(json!({ "messages": list }))
                }
                _ => Err(ApiErr::Status { code: 404, error: "not_found".into(), message: "no such thing".into(), body: Value::Null }),
            }
        }
    }

    struct Rig {
        ch: Channel,
        api: Arc<FakeApi>,
        asks: Arc<Mutex<Vec<Ask>>>,
        dir: PathBuf,
    }
    impl Drop for Rig {
        fn drop(&mut self) {
            let _ = std::fs::remove_dir_all(&self.dir);
        }
    }
    fn rig(hello_wait: Duration) -> Rig {
        let dir = std::env::temp_dir().join(format!("soc-chan-{}", random_hex(6).unwrap()));
        std::fs::create_dir_all(&dir).unwrap();
        let api = Arc::new(FakeApi::default());
        let asks = Arc::new(Mutex::new(Vec::new()));
        let a2 = asks.clone();
        let hook: Hook = Arc::new(move |a: Ask| lock(&a2).push(a));
        let ch = Channel::start(api.clone(), hook, Opts { run_dir: Some(dir.clone()), key: "ab".repeat(32), lang: "en".into(), hello_wait }).unwrap();
        ch.set_build(&Build { palmline_version: "2026.12.13".into(), protocol: 3, game_build: "0123456789abcdef".into() });
        Rig { ch, api, asks, dir }
    }

    /// The game's side: lines out, lines in.
    struct Game {
        w: Box<dyn Write>,
        r: BufReader<Box<dyn Read>>,
        next: u64,
    }
    impl Game {
        fn tcp(ch: &Channel) -> Game {
            let s = TcpStream::connect(ch.addr()).unwrap();
            s.set_read_timeout(Some(Duration::from_secs(5))).unwrap();
            Game { w: Box::new(s.try_clone().unwrap()), r: BufReader::new(Box::new(s)), next: 1 }
        }
        fn unix(ch: &Channel) -> Game {
            let s = UnixStream::connect(ch.sock().unwrap()).unwrap();
            s.set_read_timeout(Some(Duration::from_secs(5))).unwrap();
            Game { w: Box::new(s.try_clone().unwrap()), r: BufReader::new(Box::new(s)), next: 1 }
        }
        fn line(&mut self, v: &Value) {
            let mut l = v.to_string();
            l.push('\n');
            self.w.write_all(l.as_bytes()).unwrap();
        }
        /// The next line, or none at the end.
        fn read(&mut self) -> Option<Value> {
            let mut s = String::new();
            match self.r.read_line(&mut s) {
                Ok(n) if n > 0 => Some(serde_json::from_str(&s).unwrap()),
                _ => None,
            }
        }
        /// A request and its answer (pushes on the way kept aside).
        fn ask(&mut self, op: &str, mut v: Value, pushes: &mut Vec<Value>) -> Value {
            let id = self.next;
            self.next += 1;
            v["id"] = json!(id);
            v["op"] = json!(op);
            self.line(&v);
            loop {
                let a = self.read().expect("an answer");
                if a.get("push").is_some() {
                    pushes.push(a);
                } else {
                    assert_eq!(a["id"], json!(id), "{}", a);
                    return a;
                }
            }
        }
        fn hello(&mut self, key: &str) -> Value {
            self.ask("hello", json!({ "key": key, "client": "palmline test", "proto": 1 }), &mut Vec::new())
        }
    }
    const KEY: &str = "abababababababababababababababababababababababababababababababab";

    #[test]
    fn hello_with_the_right_and_a_wrong_key_over_both() {
        let r = rig(HELLO_WAIT);
        let sock = r.ch.sock().unwrap().to_path_buf();
        let mode = std::fs::metadata(&sock).unwrap().permissions().mode() & 0o777;
        assert_eq!(mode, 0o600);
        assert!(r.ch.addr().ip().is_loopback());
        for mut g in [Game::tcp(&r.ch), Game::unix(&r.ch)] {
            let a = g.hello(KEY);
            assert_eq!(a["ok"], true, "{}", a);
            assert_eq!(a["data"]["proto"], 1);
            assert_eq!(a["data"]["social"], "on");
            assert_eq!(a["data"]["account"], json!({ "id": "P100", "name": "Sunrunner", "crew_tag": "PALM" }));
        }
        for mut g in [Game::tcp(&r.ch), Game::unix(&r.ch)] {
            let a = g.hello(&"cd".repeat(32));
            assert_eq!(a["ok"], false);
            assert_eq!(a["error"], "bad_key");
            assert!(g.read().is_none(), "closed after a wrong key");
        }
        assert!(!r.ch.closed());
        let env = r.ch.env();
        assert_eq!(env[0], (ADDR_VAR.to_string(), r.ch.addr().to_string()));
        assert!(env[0].1.starts_with("127.0.0.1:"));
        assert_eq!(env[1], (KEY_VAR.to_string(), KEY.to_string()));
    }

    #[test]
    fn five_wrong_keys_close_the_channel() {
        let r = rig(HELLO_WAIT);
        let sock = r.ch.sock().unwrap().to_path_buf();
        for i in 0..BAD_KEYS_MAX {
            let mut g = if i % 2 == 0 { Game::tcp(&r.ch) } else { Game::unix(&r.ch) };
            assert_eq!(g.hello("nope")["error"], "bad_key");
        }
        assert!(r.ch.closed());
        assert!(r.ch.env().is_empty(), "a closed channel is not passed on");
        assert!(!sock.exists(), "the socket file is gone");
        std::thread::sleep(Duration::from_millis(200));
        // (The port no longer answers: refused, or closed at once.)
        if let Ok(s) = TcpStream::connect(r.ch.addr()) {
            s.set_read_timeout(Some(Duration::from_secs(2))).unwrap();
            let mut g = Game { w: Box::new(s.try_clone().unwrap()), r: BufReader::new(Box::new(s)), next: 1 };
            let _ = g.w.write_all(format!("{}\n", json!({ "id": 1, "op": "hello", "key": KEY })).as_bytes());
            assert!(g.read().is_none());
        }
    }

    #[test]
    fn no_hello_in_time_and_other_first_lines_close_without_an_answer() {
        let r = rig(Duration::from_millis(300));
        let mut g = Game::tcp(&r.ch);
        let t = Instant::now();
        assert!(g.read().is_none());
        assert!(t.elapsed() < Duration::from_secs(3));
        let mut g = Game::unix(&r.ch);
        g.line(&json!({ "id": 1, "op": "friends" }));
        assert!(g.read().is_none());
        // (A line longer than 16 KiB ends the connection.)
        let mut g = Game::tcp(&r.ch);
        assert_eq!(g.hello(KEY)["ok"], true);
        let long = format!("{{\"id\":2,\"op\":\"friends\",\"x\":\"{}\"}}\n", "y".repeat(LINE_MAX));
        let _ = g.w.write_all(long.as_bytes());
        assert!(g.read().is_none());
    }

    #[test]
    fn friends_and_invites() {
        let r = rig(HELLO_WAIT);
        let mut g = Game::unix(&r.ch);
        assert_eq!(g.hello(KEY)["ok"], true);
        let mut p = Vec::new();
        let f = g.ask("friends", json!({}), &mut p);
        assert_eq!(f["ok"], true, "{}", f);
        assert_eq!(f["data"]["friends"][0], json!({ "id": "P2", "name": "Ana", "state": "session", "session": { "name": "Night run", "players": 2, "max": 8, "joinable": true } }));
        assert_eq!(f["data"]["friends"][1], json!({ "id": "P3", "name": "Bo", "state": "offline" }));
        let i = g.ask("invites", json!({}), &mut p);
        assert_eq!(i["data"]["invites"][0], json!({ "id": "7", "from": { "id": "P2", "name": "Ana" }, "session": { "name": "Night run", "lobby": "friends", "players": 2, "max": 8 }, "expires_at": "2026-12-13T12:00:00Z" }));
        let d = g.ask("invite_decline", json!({ "invite": "7" }), &mut p);
        assert_eq!(d["ok"], true);
        let u = g.ask("dance", json!({}), &mut p);
        assert_eq!(u["error"], "unknown_op");
        let b = g.ask("invite_decline", json!({ "invite": "../me" }), &mut p);
        assert_eq!(b["error"], "bad_request");
        // (The server's own codes pass through.)
        let n = g.ask("invite_decline", json!({ "invite": "99" }), &mut p);
        assert_eq!(n["error"], "not_found");
    }

    #[test]
    fn invite_accept_answers_pushes_join_and_restarts() {
        let r = rig(HELLO_WAIT);
        let mut g = Game::tcp(&r.ch);
        assert_eq!(g.hello(KEY)["ok"], true);
        let mut p = Vec::new();
        let a = g.ask("invite_accept", json!({ "invite": "7" }), &mut p);
        assert_eq!(a["data"], json!({ "join": { "session_id": "s9", "bundle": "pb1.ticket", "restart": true } }));
        let push = if p.is_empty() { g.read().unwrap() } else { p.remove(0) };
        assert_eq!(push["push"], "join");
        assert_eq!(push["data"]["bundle"], "pb1.ticket");
        assert!(!push["text"].as_str().unwrap().is_empty());
        std::thread::sleep(Duration::from_millis(100));
        assert_eq!(lock(&r.asks).as_slice(), &[Ask::Join { invite: "7".into(), session_id: "s9".into(), bundle: "pb1.ticket".into() }]);
        // (Accepted with the launcher's build.)
        let asked = lock(&r.api.asked).clone();
        let acc = asked.iter().find(|(m, p, _)| m == "POST" && p == "/invites/7/accept").unwrap();
        assert_eq!(acc.2.as_ref().unwrap()["game_build"], "0123456789abcdef");
        assert_eq!(acc.2.as_ref().unwrap()["protocol_version"], 3);
        // (One every 5 seconds.)
        let again = g.ask("invite_accept", json!({ "invite": "8" }), &mut p);
        assert_eq!(again["error"], "rate_limited");
        assert_eq!(lock(&r.asks).len(), 1);
        // (A set_state reaches the launcher.)
        assert_eq!(g.ask("set_state", json!({ "state": "mp" }), &mut p)["ok"], true);
        assert_eq!(g.ask("set_state", json!({ "state": "dancing" }), &mut p)["error"], "bad_request");
        std::thread::sleep(Duration::from_millis(50));
        assert_eq!(lock(&r.asks).last(), Some(&Ask::State("mp".into())));
    }

    #[test]
    fn invite_gone_passes_the_servers_code() {
        let r = rig(HELLO_WAIT);
        let mut g = Game::unix(&r.ch);
        g.hello(KEY);
        let a = g.ask("invite_accept", json!({ "invite": 8 }), &mut Vec::new());
        assert_eq!(a["error"], "invite_gone");
        assert!(lock(&r.asks).is_empty());
    }

    #[test]
    fn crew_send_and_crew_messages() {
        let r = rig(HELLO_WAIT);
        let mut g = Game::unix(&r.ch);
        g.hello(KEY);
        let mut p = Vec::new();
        let s = g.ask("crew_send", json!({ "body": "  meet at the pier  " }), &mut p);
        assert_eq!(s["ok"], true, "{}", s);
        assert_eq!(s["data"]["message"]["body"], "meet at the pier");
        assert_eq!(s["data"]["message"]["author"], json!({ "id": "P100", "name": "Sunrunner" }));
        // (One every 2 seconds.)
        assert_eq!(g.ask("crew_send", json!({ "body": "again" }), &mut p)["error"], "rate_limited");
        std::thread::sleep(Duration::from_millis(2100));
        assert_eq!(g.ask("crew_send", json!({ "body": "x".repeat(501) }), &mut p)["error"], "bad_request");
        std::thread::sleep(Duration::from_millis(2100));
        assert_eq!(g.ask("crew_send", json!({ "crew": "c7", "body": "second" }), &mut p)["ok"], true);
        let m = g.ask("crew_messages", json!({}), &mut p);
        assert_eq!(m["data"]["crew"], json!({ "id": "c7", "tag": "PALM", "name": "Palm Crew" }));
        let bodies: Vec<&str> = m["data"]["messages"].as_array().unwrap().iter().map(|x| x["body"].as_str().unwrap()).collect();
        assert_eq!(bodies, ["second", "meet at the pier"]);
        assert_eq!(g.ask("crew_messages", json!({ "before": "abc" }), &mut p)["error"], "bad_request");
        assert!(lock(&r.api.asked).iter().any(|(_, p, _)| p == "/crews/c7/messages?limit=50"));
    }

    #[test]
    fn pushes_from_events_and_notifications() {
        let r = rig(HELLO_WAIT);
        r.ch.set_me(&json!({ "id": "P100", "name": "Sunrunner", "active_crew": { "id": "c7", "tag": "PALM", "name": "Palm Crew" } }));
        r.ch.seed_friends(&json!({ "friends": [ { "id": "P3", "name": "Bo", "presence": { "account": "P3", "state": "offline" } } ] }));
        let mut g = Game::tcp(&r.ch);
        g.hello(KEY);
        r.ch.on_events(&json!({ "events": [
            { "seq": 1, "type": "presence", "data": { "account": "P3", "state": "online" } },
            { "seq": 2, "type": "presence", "data": { "account": "P3", "state": "story" } },
            { "seq": 3, "type": "presence", "data": { "account": "P9", "state": "online" } },
            { "seq": 4, "type": "crew_message", "data": { "id": "40", "crew": "c7", "author": { "id": "P100", "name": "Sunrunner" }, "body": "mine", "deleted": false, "created_at": "2026-12-13T11:00:00Z" } },
            { "seq": 5, "type": "crew_message", "data": { "id": "41", "crew": "c7", "author": { "id": "P2", "name": "Ana" }, "body": "hi all", "deleted": false, "created_at": "2026-12-13T11:00:01Z" } },
            { "seq": 6, "type": "friend_request", "data": { "id": "12", "from": { "id": "P5", "name": "Cy", "avatar": "p:4" } } },
            { "seq": 7, "type": "invite_gone", "data": { "id": "7", "why": "withdrawn" } },
            { "seq": 8, "type": "notice", "data": { "kind": "warning", "text": "Be kind.", "until": null } }
        ] }));
        let got: Vec<Value> = (0..5).map(|_| g.read().unwrap()).collect();
        let kinds: Vec<&str> = got.iter().map(|p| p["push"].as_str().unwrap()).collect();
        assert_eq!(kinds, ["friend_online", "crew_message", "friend_request", "invite_gone", "notice"]);
        assert_eq!(got[0]["data"], json!({ "id": "P3", "name": "Bo", "state": "online" }));
        assert_eq!(got[0]["text"], "Bo is online.");
        assert_eq!(got[1]["data"]["crew"]["tag"], "PALM");
        assert_eq!(got[1]["data"]["message"]["body"], "hi all");
        assert_eq!(got[1]["text"], "[PALM] Ana: hi all");
        assert_eq!(got[0]["n"], 1);
        assert_eq!(got[4]["n"], 5);
        assert!(got[0]["at"].as_str().unwrap().ends_with('Z'));
        let n = g.ask("notifications", json!({ "after": 2 }), &mut Vec::new());
        assert_eq!(n["data"]["next"], 5);
        assert_eq!(n["data"]["notifications"].as_array().unwrap().len(), 3);
        // (The last 100 kept.)
        for i in 0..120 {
            r.ch.push("notice", json!({ "text": format!("n{}", i) }));
        }
        for _ in 0..120 {
            g.read().unwrap();
        }
        let n = g.ask("notifications", json!({ "after": 0 }), &mut Vec::new());
        assert_eq!(n["data"]["notifications"].as_array().unwrap().len(), KEEP);
        assert_eq!(n["data"]["next"], 125);
        // (Stopped: "social offline", then closed.)
        r.ch.stop(true);
        let last = g.read().unwrap();
        assert_eq!(last["push"], "social_offline");
        assert!(g.read().is_none());
    }

    #[test]
    fn the_rate_limit() {
        let r = rig(HELLO_WAIT);
        let mut g = Game::unix(&r.ch);
        g.hello(KEY);
        let mut p = Vec::new();
        for _ in 0..10 {
            assert_eq!(g.ask("notifications", json!({ "after": 0 }), &mut p)["ok"], true);
        }
        assert_eq!(g.ask("notifications", json!({ "after": 0 }), &mut p)["error"], "rate_limited");
        // (Counted per connection: another game is not held back.)
        let mut h = Game::tcp(&r.ch);
        h.hello(KEY);
        assert_eq!(h.ask("notifications", json!({}), &mut p)["ok"], true);
        // (The minute's limit, and the crew's, with times of their own.)
        let mut l = Limits::default();
        let t0 = Instant::now();
        let mut ok = 0;
        for i in 0..400u64 {
            if l.take("friends", t0 + Duration::from_millis(i * 150)) {
                ok += 1;
            }
        }
        assert_eq!(ok, 300, "300 a minute");
        let mut l = Limits::default();
        let sent = (0..40u64).filter(|i| l.take("crew_send", t0 + Duration::from_millis(i * 2100))).count();
        // (20 in the first minute; from 60.9 s on, one each time the oldest is a minute old.)
        assert_eq!(sent, 20 + 11);
    }

    #[test]
    fn the_gate_holds_four_and_a_queue_of_twenty() {
        let g = Gate::default();
        for _ in 0..AT_ONCE + QUEUE {
            assert!(g.reserve());
        }
        assert!(!g.reserve());
    }

    #[test]
    fn secrets_are_hidden_in_lines() {
        assert_eq!(hide_secret("PALMLINE_SOCIAL_KEY=abc"), "PALMLINE_SOCIAL_KEY=…");
        assert_eq!(hide_secret("PALMLINE_SOCIAL_ADDR=127.0.0.1:4000"), "PALMLINE_SOCIAL_ADDR=…");
        assert_eq!(hide_secret("PALMLINE_MP_TICKET=pb1.x"), "PALMLINE_MP_TICKET=…");
        assert_eq!(hide_secret("PALMLINE_MP=hub"), "PALMLINE_MP=hub");
        assert_eq!(hide_secret("--set"), "--set");
    }

    /// The same against the local session server, where one answers (else skipped): a friend
    /// hosts a session and invites the player, whose game asks through the channel.
    #[test]
    fn against_the_local_server() {
        use crate::social::live::{server, sign_up};
        let Some(a) = server() else { return };
        let b = Client::new("http://127.0.0.1:8080");
        let (_, name_a) = sign_up(&a, "ca");
        let (_, name_b) = sign_up(&b, "cb");
        a.post("/friends/requests", json!({ "to": name_b })).expect("request");
        let req = b.get("/friends").unwrap()["incoming"].as_array().unwrap().iter().find(|r| r["from"]["name"] == name_a.as_str()).expect("incoming").clone();
        b.post(&format!("/friends/requests/{}/accept", req["id"].as_str().unwrap()), json!({})).expect("accept");
        let id_a = a.get("/me").unwrap()["id"].as_str().unwrap().to_string();
        let proto = b.get("/meta").unwrap()["min_protocol"].as_u64().unwrap_or(0);
        let build = Build { palmline_version: "0.0.0-test".into(), protocol: proto, game_build: "0123456789abcdef".into() };
        let mut body = build.json();
        body["name"] = json!("Channel test");
        body["lobby"] = json!("private");
        body["max_players"] = json!(4);
        body["mods_allowed"] = json!(false);
        let sid = b.post("/sessions", body).expect("session")["session_id"].as_str().unwrap().to_string();
        b.post(&format!("/sessions/{}/invite", sid), json!({ "to": id_a })).expect("invite");

        let dir = std::env::temp_dir().join(format!("soc-chan-live-{}", random_hex(6).unwrap()));
        std::fs::create_dir_all(&dir).unwrap();
        let asks = Arc::new(Mutex::new(Vec::new()));
        let a2 = asks.clone();
        let ch = Channel::start(Arc::new(a.clone()), Arc::new(move |x: Ask| lock(&a2).push(x)), Opts { run_dir: Some(dir.clone()), key: KEY.into(), lang: "en".into(), hello_wait: HELLO_WAIT }).unwrap();
        ch.set_build(&build);
        let mut g = Game::tcp(&ch);
        let h = g.hello(KEY);
        assert_eq!(h["data"]["account"]["name"], name_a.as_str(), "{}", h);
        let mut p = Vec::new();
        let f = g.ask("friends", json!({}), &mut p);
        assert!(f["data"]["friends"].as_array().unwrap().iter().any(|x| x["name"] == name_b.as_str()), "{}", f);
        let mut u = Game::unix(&ch);
        u.hello(KEY);
        let i = u.ask("invites", json!({}), &mut p);
        let inv = i["data"]["invites"].as_array().unwrap().iter().find(|x| x["session"]["name"] == "Channel test").expect("the invite").clone();
        assert_eq!(inv["from"]["name"], name_b.as_str());
        let j = g.ask("invite_accept", json!({ "invite": inv["id"] }), &mut p);
        assert_eq!(j["data"]["join"]["session_id"], sid.as_str(), "{}", j);
        assert!(!j["data"]["join"]["bundle"].as_str().unwrap_or("").is_empty());
        std::thread::sleep(Duration::from_millis(100));
        assert!(matches!(lock(&asks).first(), Some(Ask::Join { session_id, .. }) if *session_id == sid));
        b.call("DELETE", &format!("/sessions/{}", sid), None).expect("end");
        ch.stop(true);
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn every_push_has_its_texts() {
        for (_, k) in PUSHES {
            for l in ["de", "en"] {
                let t = crate::texts::t(l, k);
                assert!(t != "?" && !t.is_empty(), "{} {}", l, k);
            }
        }
    }
}
