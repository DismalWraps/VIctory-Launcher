// Palmline Social: the account, friends, sessions and crews on a session server, as the Windows
// launcher's launcher-social.ps1 has them. This file is the model and the network; social_ui.rs
// draws it, social_sync.rs reads and writes what is synced, social_emblem.rs is the crew emblem.
//
// Off unless the player turns it on (the question at the first start, or the switch in the Social
// tab): while off, nothing is asked of the social server at all.
//
// The server: VICTORY_SOCIAL_SERVER in the environment (tests, one's own server), else the
// player's own address (settings), else the package's social-source.txt (one line; '#' lines are
// notes), else the project's server (PROJECT_SERVER). https only, http only for this PC itself.
//
// Signing in gives an access token (kept in memory, 15 minutes) and a refresh token (in memory;
// kept only with "Stay signed in": in the desktop's keyring through secret-tool, else in a file
// only the player can read). Refresh tokens rotate and a reused one ends the device: a refresh is
// never run twice at once.
//
// Every call runs beside the window, on a thread of its own; what came of it comes back as a
// Reply on the view's channel. The event stream is a long poll on a thread of its own.
// GPL-3.0-or-later.

use serde_json::{json, Value};
use sha2::{Digest, Sha256};
use std::io::Read;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::Sender;
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

const AGENT: &str = concat!("VIctory-Launcher-Linux/", env!("CARGO_PKG_VERSION"));

// ---- The server's address ----

/// The project's server for Social and the log reports, taken where nothing names another.
pub const PROJECT_SERVER: &str = "https://palmline.eu";

/// The server VICTORY_SOCIAL_SERVER names (for tests, or one's own server), before all others.
pub fn env_server() -> Option<String> {
    std::env::var("VICTORY_SOCIAL_SERVER").ok().map(|s| s.trim().to_string()).filter(|s| !s.is_empty())
}

/// A page of the project's website (/account/, /reports/): only where `url` is the project's
/// server (another server need not have these pages).
pub fn web_page(url: &str, path: &str) -> Option<String> {
    (url == PROJECT_SERVER).then(|| format!("{}{}", PROJECT_SERVER, path))
}

/// The address typed or read, checked and made plain: `https://host[:port][/path]` without a
/// trailing slash; `http://` only for localhost, 127.0.0.1 and [::1].
pub fn server_url(text: &str) -> Result<String, &'static str> {
    let t = text.trim().trim_end_matches('/');
    if t.is_empty() {
        return Err("socialUrlEmpty");
    }
    if t.contains(char::is_whitespace) || t.contains('?') || t.contains('#') || t.contains('@') {
        return Err("socialUrlBad");
    }
    let (scheme, rest) = t.split_once("://").ok_or("socialUrlBad")?;
    let host = rest.split('/').next().unwrap_or("");
    if host.is_empty() {
        return Err("socialUrlBad");
    }
    let name = if host.starts_with('[') { host.split(']').next().map(|h| format!("{}]", h)).unwrap_or_default() } else { host.split(':').next().unwrap_or("").to_string() };
    match scheme.to_ascii_lowercase().as_str() {
        "https" => Ok(format!("https://{}", rest)),
        "http" if ["localhost", "127.0.0.1", "[::1]"].contains(&name.to_ascii_lowercase().as_str()) => Ok(format!("http://{}", rest)),
        "http" => Err("socialUrlHttp"),
        _ => Err("socialUrlBad"),
    }
}

/// The server's host and port, as a file's or a key's name: every sign outside A-Z a-z 0-9 . -
/// made `_`.
pub fn host_key(url: &str) -> String {
    let rest = url.split_once("://").map(|x| x.1).unwrap_or(url);
    let host = rest.split('/').next().unwrap_or("");
    host.chars().map(|c| if c.is_ascii_alphanumeric() || c == '.' || c == '-' { c } else { '_' }).collect()
}

/// What a package's social-source.txt names (the first line that is not empty and no note).
pub fn source_of(text: &str) -> Option<String> {
    let l = text.lines().map(str::trim).find(|l| !l.is_empty() && !l.starts_with('#'))?;
    server_url(l).ok()
}
pub fn package_source(pkg: &Path) -> Option<String> {
    source_of(&std::fs::read_to_string(pkg.join("social-source.txt")).ok()?)
}

/// The name this device is shown by in the account's list of devices (never the PC's own name).
pub fn device_label() -> String {
    format!("{} (Linux)", crate::store::product_name())
}

// ---- Errors ----

#[derive(Clone, Debug, PartialEq)]
pub enum ApiErr {
    /// No answer (the network, the server not there).
    Net(String),
    /// An answer with an error: its status, its code and message, and the whole of it.
    Status { code: u16, error: String, message: String, body: Value },
}
impl ApiErr {
    pub fn code(&self) -> &str {
        match self {
            ApiErr::Net(_) => "network",
            ApiErr::Status { error, .. } => error,
        }
    }
    pub fn status(&self) -> u16 {
        match self {
            ApiErr::Net(_) => 0,
            ApiErr::Status { code, .. } => *code,
        }
    }
    pub fn text(&self) -> String {
        match self {
            ApiErr::Net(e) => e.clone(),
            ApiErr::Status { code, error, message, .. } => {
                if message.is_empty() {
                    format!("{} (HTTP {})", error, code)
                } else {
                    format!("{} ({})", message, error)
                }
            }
        }
    }
}

// ---- The client ----

/// The tokens of a sign-in.
#[derive(Clone, Debug)]
pub struct Tokens {
    pub access: String,
    pub access_until: Instant,
    pub refresh: String,
}

struct Inner {
    tokens: Mutex<Option<Tokens>>,
    /// Held while a refresh runs: one at a time.
    refreshing: Mutex<()>,
    /// The refresh token changed (a refresh, a sign-in): to be kept anew where it is kept.
    changed: AtomicBool,
    /// The sign-in ended on the server's side (a refresh refused, the device signed out).
    ended: AtomicBool,
}

/// The API of one server. Cloned freely: the clones share the tokens.
#[derive(Clone)]
pub struct Client {
    pub base: String,
    inner: Arc<Inner>,
}

fn agent(read_secs: u64) -> ureq::Agent {
    ureq::AgentBuilder::new().user_agent(AGENT).timeout_connect(Duration::from_secs(10)).timeout_read(Duration::from_secs(read_secs)).build()
}

/// An answer's body as JSON (an empty one: null).
fn body_json(r: ureq::Response) -> Value {
    let mut s = String::new();
    let _ = r.into_reader().take(4 << 20).read_to_string(&mut s);
    if s.trim().is_empty() {
        Value::Null
    } else {
        serde_json::from_str(&s).unwrap_or(Value::String(s))
    }
}
fn failed(e: ureq::Error) -> ApiErr {
    match e {
        ureq::Error::Status(code, r) => {
            let body = body_json(r);
            let error = body["error"].as_str().unwrap_or("").to_string();
            let message = body["message"].as_str().unwrap_or("").to_string();
            ApiErr::Status { code, error: if error.is_empty() { format!("http_{}", code) } else { error }, message, body }
        }
        ureq::Error::Transport(t) => ApiErr::Net(t.to_string()),
    }
}

/// A request's body.
pub enum Send_ {
    None,
    Json(Value),
    Bytes(Vec<u8>),
}

impl Client {
    pub fn new(base: &str) -> Client {
        Client {
            base: base.trim_end_matches('/').to_string(),
            inner: Arc::new(Inner { tokens: Mutex::new(None), refreshing: Mutex::new(()), changed: AtomicBool::new(false), ended: AtomicBool::new(false) }),
        }
    }
    fn url(&self, path: &str) -> String {
        format!("{}/v1{}", self.base, path)
    }
    pub fn tokens(&self) -> Option<Tokens> {
        self.inner.tokens.lock().map(|t| t.clone()).unwrap_or(None)
    }
    pub fn signed_in(&self) -> bool {
        self.tokens().is_some()
    }
    /// The tokens of a sign-in answer ({access_token, access_expires_in, refresh_token, …}).
    pub fn take_tokens(&self, v: &Value) -> bool {
        let (Some(a), Some(r)) = (v["access_token"].as_str(), v["refresh_token"].as_str()) else { return false };
        let secs = v["access_expires_in"].as_u64().unwrap_or(900);
        if let Ok(mut t) = self.inner.tokens.lock() {
            *t = Some(Tokens { access: a.into(), access_until: Instant::now() + Duration::from_secs(secs), refresh: r.into() });
        }
        self.inner.changed.store(true, Ordering::SeqCst);
        self.inner.ended.store(false, Ordering::SeqCst);
        true
    }
    /// A refresh token kept from before: the access token is fetched with the first call.
    pub fn use_refresh(&self, refresh: &str) {
        if let Ok(mut t) = self.inner.tokens.lock() {
            *t = Some(Tokens { access: String::new(), access_until: Instant::now(), refresh: refresh.into() });
        }
    }
    pub fn forget(&self) {
        if let Ok(mut t) = self.inner.tokens.lock() {
            *t = None;
        }
    }
    /// Whether the refresh token changed since this was last asked (it is to be kept anew).
    pub fn take_changed(&self) -> bool {
        self.inner.changed.swap(false, Ordering::SeqCst)
    }
    /// Whether the server ended the sign-in since this was last asked.
    pub fn take_ended(&self) -> bool {
        self.inner.ended.swap(false, Ordering::SeqCst)
    }

    /// One request, as it is: no token, no second try.
    fn raw(&self, method: &str, path: &str, token: Option<&str>, body: &Send_, read_secs: u64) -> Result<(Value, Vec<(String, String)>), ApiErr> {
        let mut req = agent(read_secs).request(method, &self.url(path)).set("Accept", "application/json");
        if let Some(t) = token.filter(|t| !t.is_empty()) {
            req = req.set("Authorization", &format!("Bearer {}", t));
        }
        let r = match body {
            Send_::None => req.call(),
            Send_::Json(v) => req.send_json(v.clone()),
            Send_::Bytes(b) => req.set("Content-Type", "application/octet-stream").send_bytes(b),
        }
        .map_err(failed)?;
        let headers: Vec<(String, String)> = ["x-save-blake3", "content-type"].iter().filter_map(|h| r.header(h).map(|v| (h.to_string(), v.to_string()))).collect();
        if r.content_type() == "application/octet-stream" {
            let mut b = Vec::new();
            r.into_reader().take(8 << 20).read_to_end(&mut b).map_err(|e| ApiErr::Net(e.to_string()))?;
            return Ok((Value::String(b64(&b)), headers));
        }
        Ok((body_json(r), headers))
    }

    /// The refresh, one at a time: where another ran while this one waited, its tokens are taken.
    pub fn refresh(&self, seen: &str) -> Result<(), ApiErr> {
        let _one = self.inner.refreshing.lock().map_err(|_| ApiErr::Net("lock".into()))?;
        let Some(t) = self.tokens() else { return Err(ApiErr::Status { code: 401, error: "signed_out".into(), message: String::new(), body: Value::Null }) };
        if t.refresh != seen {
            return Ok(());
        }
        match self.raw("POST", "/auth/refresh", None, &Send_::Json(json!({ "refresh_token": t.refresh })), 30) {
            Ok((v, _)) => {
                self.take_tokens(&v);
                Ok(())
            }
            Err(e) => {
                if e.status() == 401 || e.status() == 403 {
                    self.forget();
                    self.inner.ended.store(true, Ordering::SeqCst);
                }
                Err(e)
            }
        }
    }

    /// A call with the access token, refreshed first where it is about to end, and once more on
    /// a 401 (then tried again once).
    pub fn send(&self, method: &str, path: &str, body: Send_, read_secs: u64) -> Result<(Value, Vec<(String, String)>), ApiErr> {
        let Some(t) = self.tokens() else { return self.raw(method, path, None, &body, read_secs) };
        let t = if t.access.is_empty() || t.access_until.saturating_duration_since(Instant::now()) < Duration::from_secs(120) {
            self.refresh(&t.refresh)?;
            self.tokens().ok_or_else(|| ApiErr::Net("signed out".into()))?
        } else {
            t
        };
        match self.raw(method, path, Some(&t.access), &body, read_secs) {
            Err(e) if e.status() == 401 && e.code() != "signed_out" && e.code() != "invalid_credentials" => {
                self.refresh(&t.refresh)?;
                let t = self.tokens().ok_or_else(|| ApiErr::Net("signed out".into()))?;
                self.raw(method, path, Some(&t.access), &body, read_secs)
            }
            Err(e) if e.code() == "signed_out" => {
                self.forget();
                self.inner.ended.store(true, Ordering::SeqCst);
                Err(e)
            }
            other => other,
        }
    }
    pub fn call(&self, method: &str, path: &str, body: Option<Value>) -> Result<Value, ApiErr> {
        self.send(method, path, body.map(Send_::Json).unwrap_or(Send_::None), 30).map(|x| x.0)
    }
    pub fn get(&self, path: &str) -> Result<Value, ApiErr> {
        self.call("GET", path, None)
    }
    pub fn post(&self, path: &str, body: Value) -> Result<Value, ApiErr> {
        self.call("POST", path, Some(body))
    }

    // ---- Sign-up and sign-in ----

    /// Sign-up up to the recovery codes: the proof of work, then /auth/register (the answer has
    /// the codes, the confirm token and which code is to be typed back).
    pub fn register(&self, login: &str, password: &str, name: &str) -> Result<Value, ApiErr> {
        let c = self.raw("GET", "/auth/register/challenge", None, &Send_::None, 30)?.0;
        let challenge = c["challenge"].as_str().unwrap_or("").to_string();
        let bits = c["bits"].as_u64().unwrap_or(20) as u32;
        let nonce = solve_pow(&challenge, &login.trim().to_lowercase(), bits).ok_or_else(|| ApiErr::Net("proof of work".into()))?;
        let body = json!({ "login_id": login.trim(), "password": password, "display_name": name.trim(), "pow": { "challenge": challenge, "nonce": nonce }, "device_label": device_label() });
        Ok(self.raw("POST", "/auth/register", None, &Send_::Json(body), 30)?.0)
    }
    pub fn confirm(&self, confirm_token: &str, index: i64, code: &str) -> Result<Value, ApiErr> {
        let v = self.raw("POST", "/auth/register/confirm", None, &Send_::Json(json!({ "confirm_token": confirm_token, "code_index": index, "code": code.trim() })), 30)?.0;
        self.take_tokens(&v);
        Ok(v)
    }
    pub fn login(&self, login: &str, password: &str) -> Result<Value, ApiErr> {
        let v = self.raw("POST", "/auth/login", None, &Send_::Json(json!({ "login_id": login.trim(), "password": password, "device_label": device_label() })), 30)?.0;
        self.take_tokens(&v);
        Ok(v)
    }
    pub fn recover(&self, login: &str, code: &str, new_password: &str) -> Result<Value, ApiErr> {
        let body = json!({ "login_id": login.trim(), "recovery_code": code.trim(), "new_password": new_password, "device_label": device_label() });
        let v = self.raw("POST", "/auth/recover", None, &Send_::Json(body), 30)?.0;
        self.take_tokens(&v);
        Ok(v)
    }
    pub fn discord_begin(&self) -> Result<Value, ApiErr> {
        Ok(self.raw("POST", "/auth/discord/begin", None, &Send_::Json(json!({ "device_label": device_label() })), 30)?.0)
    }
    /// One look at a Discord sign-in: waiting, failed, needs_name, or the tokens (taken).
    pub fn discord_poll(&self, pending: &str, secret: &str) -> Result<Value, ApiErr> {
        let v = self.raw("POST", "/auth/discord/poll", None, &Send_::Json(json!({ "pending_id": pending, "poll_secret": secret })), 30)?.0;
        self.take_tokens(&v);
        Ok(v)
    }
    pub fn discord_finish(&self, signup: &str, name: &str) -> Result<Value, ApiErr> {
        let v = self.raw("POST", "/auth/discord/finish", None, &Send_::Json(json!({ "signup_token": signup, "display_name": name.trim() })), 30)?.0;
        self.take_tokens(&v);
        Ok(v)
    }
    /// Signs this device out on the server (what comes of it does not matter: the tokens are
    /// forgotten here either way).
    pub fn logout(&self) {
        if let Some(t) = self.tokens() {
            let _ = self.send("POST", "/auth/logout", Send_::Json(json!({ "refresh_token": t.refresh })), 15);
        }
        self.forget();
    }

    // ---- Saves ----
    pub fn upload_save(&self, profile: &str, slot: &str, query: &[(&str, String)], zip: Vec<u8>) -> Result<Value, ApiErr> {
        let q: Vec<String> = query.iter().filter(|(_, v)| !v.is_empty()).map(|(k, v)| format!("{}={}", k, enc(v))).collect();
        let path = format!("/sync/saves/{}/{}?{}", enc(profile), enc(slot), q.join("&"));
        // (A 409 save_conflict is an answer: it carries the server's version.)
        self.send("PUT", &path, Send_::Bytes(zip), 60).map(|x| x.0)
    }
    pub fn download_save(&self, profile: &str, slot: &str, version: &str) -> Result<Vec<u8>, ApiErr> {
        let (v, _) = self.send("GET", &format!("/sync/saves/{}/{}/{}", enc(profile), enc(slot), enc(version)), Send_::None, 60)?;
        v.as_str().and_then(unb64).ok_or_else(|| ApiErr::Net("the save came in no form that can be read".into()))
    }
}

/// A part of a path or a query, percent-encoded (letters, digits and - _ . ~ stay).
pub fn enc(s: &str) -> String {
    s.bytes().map(|b| if b.is_ascii_alphanumeric() || b"-_.~".contains(&b) { (b as char).to_string() } else { format!("%{:02X}", b) }).collect()
}

const B64: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
/// Bytes carried in a JSON string between the network thread and the caller.
fn b64(b: &[u8]) -> String {
    let mut out = String::with_capacity(b.len().div_ceil(3) * 4);
    for c in b.chunks(3) {
        let n = (c[0] as u32) << 16 | (*c.get(1).unwrap_or(&0) as u32) << 8 | *c.get(2).unwrap_or(&0) as u32;
        for i in 0..4 {
            if i <= c.len() {
                out.push(B64[(n >> (18 - 6 * i) & 63) as usize] as char);
            } else {
                out.push('=');
            }
        }
    }
    out
}
fn unb64(s: &str) -> Option<Vec<u8>> {
    let mut out = Vec::with_capacity(s.len() / 4 * 3);
    let mut acc = 0u32;
    let mut n = 0;
    for ch in s.bytes().filter(|b| *b != b'=') {
        let v = B64.iter().position(|x| *x == ch)? as u32;
        acc = acc << 6 | v;
        n += 1;
        if n == 4 {
            out.extend_from_slice(&[(acc >> 16) as u8, (acc >> 8) as u8, acc as u8]);
            acc = 0;
            n = 0;
        }
    }
    match n {
        2 => out.push((acc >> 4) as u8),
        3 => out.extend_from_slice(&[(acc >> 10) as u8, (acc >> 2) as u8]),
        0 => {}
        _ => return None,
    }
    Some(out)
}

// ---- The proof of work at sign-up ----

fn leading_zero_bits(h: &[u8]) -> u32 {
    let mut n = 0;
    for b in h {
        if *b == 0 {
            n += 8;
        } else {
            return n + b.leading_zeros();
        }
    }
    n
}
/// The nonce (a decimal number, from 0 up) for which SHA-256(challenge 0 login 0 nonce) begins
/// with `bits` zero bits. About a second at 20 bits.
pub fn solve_pow(challenge: &str, login_key: &str, bits: u32) -> Option<String> {
    let mut base = Sha256::new();
    base.update(challenge.as_bytes());
    base.update([0u8]);
    base.update(login_key.as_bytes());
    base.update([0u8]);
    for n in 0u64..(1u64 << 36) {
        let mut h = base.clone();
        h.update(n.to_string().as_bytes());
        if leading_zero_bits(&h.finalize()) >= bits {
            return Some(n.to_string());
        }
    }
    None
}

// ---- Checks before anything is sent ----

pub fn login_fault(s: &str) -> Option<&'static str> {
    let t = s.trim();
    (!(3..=32).contains(&t.len()) || !t.chars().all(|c| c.is_ascii_alphanumeric() || "._-".contains(c))).then_some("socialBadLogin")
}
pub fn name_fault(s: &str) -> Option<&'static str> {
    let t = s.trim();
    let n = t.chars().count();
    (!(3..=16).contains(&n) || !t.chars().all(|c| c.is_alphanumeric() || "_-.".contains(c))).then_some("socialBadName")
}
pub fn password_fault(p: &str, again: &str) -> Option<&'static str> {
    let n = p.chars().count();
    if !(10..=128).contains(&n) {
        Some("socialBadPassword")
    } else if p != again {
        Some("socialPasswordsDiffer")
    } else {
        None
    }
}

// ---- Where a refresh token is kept ("Stay signed in") ----

pub trait TokenStore: Send {
    fn load(&self) -> Option<String>;
    fn save(&self, token: &str) -> Result<(), String>;
    fn delete(&self);
}

/// The desktop's keyring (the Secret Service), through libsecret's secret-tool.
pub struct SecretTool {
    pub host: String,
}
fn app_attr() -> &'static str {
    crate::store::data_name()
}
fn run_with_timeout(mut cmd: std::process::Command, input: Option<&str>, secs: u64) -> Option<(i32, String, String)> {
    use std::io::Write;
    cmd.stdin(std::process::Stdio::piped()).stdout(std::process::Stdio::piped()).stderr(std::process::Stdio::piped());
    let mut child = cmd.spawn().ok()?;
    if let Some(mut si) = child.stdin.take() {
        if let Some(t) = input {
            let _ = si.write_all(t.as_bytes());
        }
    }
    let until = Instant::now() + Duration::from_secs(secs);
    loop {
        match child.try_wait() {
            Ok(Some(st)) => {
                let mut out = String::new();
                let mut err = String::new();
                if let Some(mut o) = child.stdout.take() {
                    let _ = o.read_to_string(&mut out);
                }
                if let Some(mut e) = child.stderr.take() {
                    let _ = e.read_to_string(&mut err);
                }
                return Some((st.code().unwrap_or(-1), out, err));
            }
            Ok(None) if Instant::now() < until => std::thread::sleep(Duration::from_millis(30)),
            _ => {
                let _ = child.kill();
                let _ = child.wait();
                return None;
            }
        }
    }
}
impl SecretTool {
    /// Whether secret-tool is there and a keyring answers it (a lookup of nothing ends with 1
    /// and says nothing; without a keyring it says why).
    pub fn works() -> bool {
        let mut cmd = std::process::Command::new("secret-tool");
        cmd.args(["lookup", "application", app_attr(), "server", "-probe-"]);
        matches!(run_with_timeout(cmd, None, 4), Some((0 | 1, _, err)) if err.trim().is_empty())
    }
}
impl TokenStore for SecretTool {
    fn load(&self) -> Option<String> {
        let mut cmd = std::process::Command::new("secret-tool");
        cmd.args(["lookup", "application", app_attr(), "server", &self.host]);
        let (code, out, _) = run_with_timeout(cmd, None, 8)?;
        let t = out.trim().to_string();
        (code == 0 && !t.is_empty()).then_some(t)
    }
    fn save(&self, token: &str) -> Result<(), String> {
        let mut cmd = std::process::Command::new("secret-tool");
        let label = format!("{}: {}", crate::store::product_name(), self.host);
        cmd.args(["store", &format!("--label={}", label), "application", app_attr(), "server", &self.host]);
        match run_with_timeout(cmd, Some(token), 10) {
            Some((0, _, _)) => Ok(()),
            Some((_, _, e)) => Err(e.trim().to_string()),
            None => Err("secret-tool did not answer".into()),
        }
    }
    fn delete(&self) {
        let mut cmd = std::process::Command::new("secret-tool");
        cmd.args(["clear", "application", app_attr(), "server", &self.host]);
        let _ = run_with_timeout(cmd, None, 8);
    }
}

/// A file only the player can read (mode 0600), where no keyring answers.
pub struct FileStore {
    pub path: PathBuf,
}
impl TokenStore for FileStore {
    fn load(&self) -> Option<String> {
        let t = std::fs::read_to_string(&self.path).ok()?.trim().to_string();
        (!t.is_empty()).then_some(t)
    }
    fn save(&self, token: &str) -> Result<(), String> {
        use std::io::Write;
        use std::os::unix::fs::OpenOptionsExt;
        use std::os::unix::fs::PermissionsExt;
        if let Some(d) = self.path.parent() {
            std::fs::create_dir_all(d).map_err(|e| e.to_string())?;
        }
        let tmp = self.path.with_extension(format!("tmp-{}", std::process::id()));
        let mut f = std::fs::OpenOptions::new().write(true).create(true).truncate(true).mode(0o600).open(&tmp).map_err(|e| e.to_string())?;
        let _ = std::fs::set_permissions(&tmp, std::fs::Permissions::from_mode(0o600));
        f.write_all(token.as_bytes()).map_err(|e| e.to_string())?;
        f.sync_all().map_err(|e| e.to_string())?;
        std::fs::rename(&tmp, &self.path).map_err(|e| e.to_string())
    }
    fn delete(&self) {
        let _ = std::fs::remove_file(&self.path);
    }
}

/// Where the token of `url` is kept here: the keyring where one answers, else the file.
pub fn token_store(url: &str, data_dir: &Path, keyring: bool) -> Box<dyn TokenStore> {
    let host = host_key(url);
    if keyring {
        Box::new(SecretTool { host })
    } else {
        Box::new(FileStore { path: data_dir.join(format!("social-{}.token", host)) })
    }
}

// ---- What comes back to the window ----

/// What a call came to: what it was (`what`, a word the window knows), what it was about
/// (`ctx`: an id, a name), and its answer.
#[derive(Debug)]
pub struct Reply {
    pub what: String,
    pub ctx: String,
    pub result: Result<Value, ApiErr>,
}

/// A call beside the window.
pub fn run<F>(client: &Client, tx: &Sender<Reply>, what: &str, ctx: &str, f: F)
where
    F: FnOnce(&Client) -> Result<Value, ApiErr> + Send + 'static,
{
    let (c, tx, what, ctx) = (client.clone(), tx.clone(), what.to_string(), ctx.to_string());
    std::thread::spawn(move || {
        let result = f(&c);
        let _ = tx.send(Reply { what, ctx, result });
    });
}

/// The event stream: a long poll, one after the other, until `stop` is set. Each answer comes
/// back as a Reply "events" ({events, next, reset}); a sign-out as "events" with its error.
pub fn events_loop(client: Client, tx: Sender<Reply>, stop: Arc<AtomicBool>, mut after: u64) {
    std::thread::spawn(move || {
        let mut quiet = 0u32;
        while !stop.load(Ordering::SeqCst) {
            match client.send("GET", &format!("/events/poll?after={}&wait=25", after), Send_::None, 40) {
                Ok((v, _)) => {
                    quiet = 0;
                    after = v["next"].as_u64().unwrap_or(after);
                    if stop.load(Ordering::SeqCst) {
                        break;
                    }
                    if v["reset"].as_bool().unwrap_or(false) || v["events"].as_array().map(|a| !a.is_empty()).unwrap_or(false) {
                        let _ = tx.send(Reply { what: "events".into(), ctx: String::new(), result: Ok(v) });
                    }
                }
                Err(e) => {
                    let end = e.status() == 401 || e.code() == "signed_out";
                    let _ = tx.send(Reply { what: "events".into(), ctx: String::new(), result: Err(e) });
                    if end {
                        break;
                    }
                    // (The server not there: looked again after a while, longer each time.)
                    quiet = (quiet + 1).min(6);
                    for _ in 0..(5 * quiet) {
                        if stop.load(Ordering::SeqCst) {
                            break;
                        }
                        std::thread::sleep(Duration::from_secs(1));
                    }
                }
            }
        }
    });
}

// ---- The game's build ----

/// The first 16 hex digits of the BLAKE3 of the game's program, as the session server compares
/// builds (cached by the file's path, size and time).
pub fn game_build(exe: &Path) -> Option<String> {
    static CACHE: Mutex<Option<(String, String)>> = Mutex::new(None);
    let m = std::fs::metadata(exe).ok()?;
    let at = m.modified().ok().and_then(|t| t.duration_since(std::time::UNIX_EPOCH).ok()).map(|d| d.as_secs()).unwrap_or(0);
    let key = format!("{}|{}|{}", exe.display(), m.len(), at);
    if let Ok(c) = CACHE.lock() {
        if let Some((k, v)) = c.as_ref() {
            if *k == key {
                return Some(v.clone());
            }
        }
    }
    let mut h = blake3::Hasher::new();
    let mut f = std::fs::File::open(exe).ok()?;
    let mut buf = vec![0u8; 1 << 20];
    loop {
        let n = f.read(&mut buf).ok()?;
        if n == 0 {
            break;
        }
        h.update(&buf[..n]);
    }
    let hex = h.finalize().to_hex().to_string();
    let short = hex[..16].to_string();
    if let Ok(mut c) = CACHE.lock() {
        *c = Some((key, short.clone()));
    }
    Some(short)
}

/// What a session asks of this PC's build: palmline_version, protocol_version, game_build.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Build {
    pub palmline_version: String,
    pub protocol: u64,
    pub game_build: String,
}
impl Build {
    pub fn json(&self) -> Value {
        json!({ "palmline_version": self.palmline_version, "protocol_version": self.protocol, "game_build": self.game_build })
    }
}

// ---- Dates as the server writes them (RFC 3339, UTC) ----

/// Seconds since 1970 of an RFC 3339 time (2026-12-13T10:20:30.123Z, or with +hh:mm).
pub fn parse_time(s: &str) -> Option<i64> {
    let s = s.trim();
    if s.len() < 19 {
        return None;
    }
    let n = |a: usize, b: usize| s.get(a..b).and_then(|x| x.parse::<i64>().ok());
    let (y, mo, d, h, mi, se) = (n(0, 4)?, n(5, 7)?, n(8, 10)?, n(11, 13)?, n(14, 16)?, n(17, 19)?);
    let days = days_from_civil(y, mo, d);
    let mut t = days * 86400 + h * 3600 + mi * 60 + se;
    let rest = &s[19..];
    let zone = rest.trim_start_matches(|c: char| c == '.' || c.is_ascii_digit());
    if let Some(z) = zone.strip_prefix('+').or_else(|| zone.strip_prefix('-')) {
        let off = z.get(0..2).and_then(|x| x.parse::<i64>().ok()).unwrap_or(0) * 3600 + z.get(3..5).and_then(|x| x.parse::<i64>().ok()).unwrap_or(0) * 60;
        t -= if zone.starts_with('+') { off } else { -off };
    }
    Some(t)
}
fn days_from_civil(y: i64, m: i64, d: i64) -> i64 {
    let y = if m <= 2 { y - 1 } else { y };
    let era = if y >= 0 { y } else { y - 399 } / 400;
    let yoe = y - era * 400;
    let doy = (153 * (m + if m > 2 { -3 } else { 9 }) + 2) / 5 + d - 1;
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    era * 146097 + doe - 719468
}
/// A time (seconds since 1970) as RFC 3339 in UTC.
pub fn rfc3339(secs: i64) -> String {
    let days = secs.div_euclid(86400);
    let rem = secs.rem_euclid(86400);
    let z = days + 719468;
    let era = if z >= 0 { z } else { z - 146096 } / 146097;
    let doe = z - era * 146097;
    let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let m = if mp < 10 { mp + 3 } else { mp - 9 };
    let y = yoe + era * 400 + if m <= 2 { 1 } else { 0 };
    format!("{:04}-{:02}-{:02}T{:02}:{:02}:{:02}Z", y, m, d, rem / 3600, rem / 60 % 60, rem % 60)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn addresses() {
        assert_eq!(server_url(" https://social.example.org/ "), Ok("https://social.example.org".to_string()));
        assert_eq!(server_url("http://127.0.0.1:8080"), Ok("http://127.0.0.1:8080".to_string()));
        assert_eq!(server_url("http://localhost:8080/"), Ok("http://localhost:8080".to_string()));
        assert_eq!(server_url("http://[::1]:8080"), Ok("http://[::1]:8080".to_string()));
        assert_eq!(server_url("http://social.example.org"), Err("socialUrlHttp"));
        assert_eq!(server_url("ftp://x"), Err("socialUrlBad"));
        assert_eq!(server_url(""), Err("socialUrlEmpty"));
        assert_eq!(server_url(PROJECT_SERVER), Ok(PROJECT_SERVER.to_string()));
        assert_eq!(web_page(PROJECT_SERVER, "/account/"), Some("https://palmline.eu/account/".to_string()));
        assert_eq!(web_page("https://social.example.org", "/account/"), None);
        assert_eq!(host_key("http://127.0.0.1:8080"), "127.0.0.1_8080");
        assert_eq!(host_key("https://[::1]:9/x"), "___1__9");
        assert_eq!(source_of("# the server\n\nhttps://s.example.org\n"), Some("https://s.example.org".to_string()));
        assert_eq!(source_of("# none\n"), None);
    }

    #[test]
    fn proof_of_work_as_the_server_checks_it() {
        let n = solve_pow("pc1.abc.def", "alice", 12).unwrap();
        let mut h = Sha256::new();
        h.update(b"pc1.abc.def\0alice\0");
        h.update(n.as_bytes());
        assert!(leading_zero_bits(&h.finalize()) >= 12);
    }

    #[test]
    fn checks_before_sending() {
        assert_eq!(login_fault("ab"), Some("socialBadLogin"));
        assert_eq!(login_fault("ana.vice_1"), None);
        assert_eq!(login_fault("ana vice"), Some("socialBadLogin"));
        assert_eq!(name_fault("Ana_Vice"), None);
        assert_eq!(name_fault("A"), Some("socialBadName"));
        assert_eq!(name_fault("Ana Vice"), Some("socialBadName"));
        assert_eq!(password_fault("short", "short"), Some("socialBadPassword"));
        assert_eq!(password_fault("long enough pw", "long enough pW"), Some("socialPasswordsDiffer"));
        assert_eq!(password_fault("long enough pw", "long enough pw"), None);
    }

    #[test]
    fn times_and_bytes() {
        assert_eq!(parse_time("1970-01-01T00:00:00Z"), Some(0));
        assert_eq!(parse_time("2026-12-13T10:20:30.123456Z"), Some(1_797_157_230));
        assert_eq!(parse_time("2026-12-13T11:20:30+01:00"), Some(1_797_157_230));
        assert_eq!(rfc3339(1_797_157_230), "2026-12-13T10:20:30Z");
        for b in [&b""[..], b"a", b"ab", b"abc", b"abcd", &[0u8, 255, 7, 9, 200][..]] {
            assert_eq!(unb64(&b64(b)).unwrap(), b);
        }
        assert_eq!(enc("Ana Vice/1"), "Ana%20Vice%2F1");
    }

    #[test]
    fn the_file_store_is_for_the_player_alone() {
        use std::os::unix::fs::PermissionsExt;
        let dir = std::env::temp_dir().join(format!("social-token-{}", std::process::id()));
        let s = FileStore { path: dir.join("social-x.token") };
        s.save("tok-1").unwrap();
        assert_eq!(s.load().as_deref(), Some("tok-1"));
        assert_eq!(std::fs::metadata(&s.path).unwrap().permissions().mode() & 0o777, 0o600);
        s.delete();
        assert_eq!(s.load(), None);
        let _ = std::fs::remove_dir_all(&dir);
    }
}

/// Against a session server on this PC (http://127.0.0.1:8080, rate limits off): skipped where
/// none answers.
#[cfg(test)]
pub(crate) mod live {
    use super::*;

    pub(crate) fn server() -> Option<Client> {
        let ok = ureq::AgentBuilder::new().timeout_connect(Duration::from_secs(2)).timeout_read(Duration::from_secs(3)).build().get("http://127.0.0.1:8080/v1/meta").call().is_ok();
        if !ok {
            eprintln!("no session server at 127.0.0.1:8080: skipped");
            return None;
        }
        Some(Client::new("http://127.0.0.1:8080"))
    }
    pub(crate) fn unique(p: &str) -> String {
        let n = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap().as_nanos() % 100_000_000;
        format!("{}{}{}", p, std::process::id() % 1000, n)
    }
    /// A new account, signed in: its login and display name.
    pub(crate) fn sign_up(c: &Client, p: &str) -> (String, String) {
        let login = unique(&format!("lt{}", p));
        let name: String = format!("T{}", &login[login.len() - 9..]);
        let v = c.register(&login, "a long password 1", &name).expect("register");
        let codes: Vec<String> = v["recovery_codes"].as_array().unwrap().iter().map(|x| x.as_str().unwrap().to_string()).collect();
        assert_eq!(codes.len(), 10);
        let idx = v["confirm_index"].as_i64().unwrap();
        c.confirm(v["confirm_token"].as_str().unwrap(), idx, &codes[idx as usize]).expect("confirm");
        assert!(c.signed_in());
        (login, name)
    }

    #[test]
    fn against_the_local_server() {
        let Some(a) = server() else { return };
        let b = Client::new(&a.base);
        let (login_a, name_a) = sign_up(&a, "a");
        let (_, name_b) = sign_up(&b, "b");
        // Signing in again (another device).
        let a2 = Client::new(&a.base);
        a2.login(&login_a, "a long password 1").expect("login");
        assert_eq!(a2.get("/me").unwrap()["name"], name_a);
        assert_eq!(a.login(&login_a, "wrong password!").unwrap_err().code(), "invalid_credentials");

        // A friend request between the two.
        a2.post("/friends/requests", json!({ "to": name_b })).expect("request");
        let fb = b.get("/friends").unwrap();
        let req = fb["incoming"].as_array().unwrap().iter().find(|r| r["from"]["name"] == name_a).expect("incoming").clone();
        b.post(&format!("/friends/requests/{}/accept", req["id"].as_str().unwrap()), json!({})).expect("accept");
        let fa = a2.get("/friends").unwrap();
        let friend = fa["friends"].as_array().unwrap().iter().find(|f| f["name"] == name_b).expect("friend").clone();
        let id_b = friend["id"].as_str().unwrap().to_string();

        // A session: hosted, a friend invited, joinable for them with the build checked.
        let proto = a2.get("/meta").unwrap()["min_protocol"].as_u64().unwrap_or(0);
        let build = Build { palmline_version: "0.0.0-test".into(), protocol: proto, game_build: "0123456789abcdef".into() };
        let mut body = build.json();
        body["name"] = json!("Live test");
        body["lobby"] = json!("private");
        body["max_players"] = json!(4);
        body["mods_allowed"] = json!(false);
        let s = a2.post("/sessions", body).expect("session");
        let sid = s["session_id"].as_str().unwrap().to_string();
        assert!(!s["bundle"].as_str().unwrap_or("").is_empty());
        a2.post(&format!("/sessions/{}/invite", sid), json!({ "to": id_b })).expect("invite");
        let inv = b.get("/invites").unwrap();
        assert!(inv["invites"].as_array().unwrap().iter().any(|i| i["session"]["id"] == sid.as_str()));
        let j = b.get(&format!("/sessions/joinable?game_build={}&protocol_version={}", build.game_build, proto)).unwrap();
        let mine = j["sessions"].as_array().unwrap().iter().find(|x| x["id"] == sid.as_str()).expect("joinable").clone();
        assert_eq!(mine["build_ok"], true);
        assert_eq!(mine["via"], "invite");
        a2.call("DELETE", &format!("/sessions/{}", sid), None).expect("end");

        // A crew with its emblem, and its chat. (A server makes a crew only for an account old
        // enough, CREW_MIN_ACCOUNT_HOURS: an older one may be named by SOCIAL_LIVE_CREW_LOGIN and
        // SOCIAL_LIVE_CREW_PASSWORD; else, on a server that asks for the age, this part is skipped.)
        let cc = match std::env::var("SOCIAL_LIVE_CREW_LOGIN") {
            Ok(l) if !l.is_empty() => {
                let c = Client::new(&a.base);
                c.login(&l, &std::env::var("SOCIAL_LIVE_CREW_PASSWORD").unwrap_or_else(|_| "a long password 1".into())).expect("crew login");
                c
            }
            _ => a2.clone(),
        };
        let tag: String = unique("").chars().rev().take(3).collect::<String>().chars().map(|ch| ((ch as u8 - b'0') + b'A') as char).collect();
        let emblem = crate::social_emblem::Emblem::default_for(&tag).to_json();
        match cc.post("/crews", json!({ "name": format!("Crew {}", tag), "tag": tag, "motto": "live", "emblem": emblem, "join_mode": "invite" })) {
            Err(e) if e.code() == "account_too_new" => eprintln!("crews: the server asks for an older account; crew part skipped"),
            r => {
                let crew = r.expect("crew");
                let cid = crew["id"].as_str().unwrap().to_string();
                let mc = cc.get("/me/crews").unwrap();
                assert!(mc["crews"].as_array().unwrap().iter().any(|c| c["id"] == cid.as_str() && c["my_role"] == "leader"));
                cc.post(&format!("/crews/{}/messages", cid), json!({ "body": "hello from the launcher" })).expect("message");
                let msgs = cc.get(&format!("/crews/{}/messages", cid)).unwrap();
                assert!(msgs["messages"].as_array().unwrap().iter().any(|m| m["body"] == "hello from the launcher"));
                let got = cc.get(&format!("/crews/{}", cid)).unwrap();
                assert_eq!(crate::social_emblem::Emblem::from_json(&got["emblem"]).unwrap().text.unwrap().value, tag);
                // (Left again: the leader alone ends the crew.)
                let me = cc.get("/me").unwrap();
                let _ = cc.call("DELETE", &format!("/crews/{}/members/{}", cid, me["id"].as_str().unwrap_or("")), None);
            }
        }

        // The settings sync: switched on, a change up, read back from another device.
        a2.call("PUT", "/me/sync", Some(json!({ "settings": true }))).expect("flags");
        let put = a2.call("PUT", "/sync/settings", Some(json!({ "device": device_label(), "changes": [{ "scope": "radio", "key": "volume", "value": "42", "changed_at": rfc3339(1_797_157_230) }] }))).expect("put");
        assert!(put["rev"].as_i64().unwrap_or(0) > 0);
        let back = a.get("/sync/settings?since=0").unwrap();
        let e = back["entries"].as_array().unwrap().iter().find(|e| e["scope"] == "radio" && e["key"] == "volume").expect("entry").clone();
        assert_eq!(e["value"], "42");
        let plan = crate::social_sync::plan_settings(&[("radio:volume".to_string(), "80".to_string())].into(), &[("radio:volume".to_string(), "80".to_string())].into(), &[("radio:volume".to_string(), "42".to_string())].into());
        assert_eq!(plan.apply.get("radio:volume").map(String::as_str), Some("42"));

        // Signing out ends the device.
        a2.logout();
        assert!(!a2.signed_in());
    }
}
