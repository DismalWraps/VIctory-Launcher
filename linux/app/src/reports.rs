// Log reports: with the player's yes (Settings › Logs, asked once), the logs of each session are
// packed after it ends (logpack.rs: names, folders and IP addresses replaced) and sent to the
// same server as Palmline Social. Off unless the player says yes; while off no report is made and
// nothing is sent.
//
// The queue: <data folder>/reports/PL-XXXXXX.zip and reports/reports.json (each report's number,
// when it was made, its state: waiting, sent, refused or deleted, the server's id and delete
// token, when it was sent, its size and why it was refused). The 10 newest are kept. A zip is at
// most 1,000,000 bytes; one that cannot be packed that small is not sent ("too_large").
//
// The server (its contract is fixed):
//   POST   <server>/v1/log-reports        the zip as it is (application/zip), a few headers of
//                                         plain ASCII: X-Report-Number, X-Launcher-Version,
//                                         X-Runtime-Build, X-Card, X-Exit-Code, X-Session-Secs.
//                                         No account, no cookies, no Authorization.
//     201 {id, delete_token, expires_at}  sent
//     400/413 {error: code}               refused (too_large, bad_zip, bad_entry, zip_too_big,
//                                         too_many_files): not sent again
//     429, 5xx, 503 log_reports_off, no answer   stays waiting, tried again later
//   DELETE <server>/v1/log-reports/{id}   Authorization: Bearer <delete_token>; 204, or 404 for
//                                         one already gone: deleted, and the zip here removed
// https only; plain http only for this PC itself (localhost, 127.0.0.1, [::1]).
// GPL-3.0-or-later.

use serde::{Deserialize, Serialize};
use std::fs;
use std::io::Read;
use std::path::{Path, PathBuf};
use std::sync::Mutex;
use std::time::Duration;

/// How many reports are kept, how large a zip may be, how long a waiting one waits between tries.
pub const KEEP: usize = 10;
pub const LIMIT: u64 = 1_000_000;
pub const RETRY_SECS: u64 = 600;
/// Each file's first cap (its end is kept), and how often the largest one's is halved.
pub const FILE_CAP: u64 = 4 << 20;
pub const TRIES: u32 = 10;

const AGENT: &str = concat!("VIctory-Launcher-Linux/", env!("CARGO_PKG_VERSION"));

/// What is sent with a report beside the zip (as headers).
#[derive(Serialize, Deserialize, Clone, Debug, Default, PartialEq)]
#[serde(default)]
pub struct Meta {
    pub launcher: String,
    pub runtime_build: String,
    pub card: String,
    pub exit_code: String,
    pub session_secs: String,
}

/// A report as the queue keeps it.
#[derive(Serialize, Deserialize, Clone, Debug, Default, PartialEq)]
#[serde(default)]
pub struct Report {
    /// PL- and six hexadecimal digits, by chance.
    pub number: String,
    /// When it was packed (UTC, RFC 3339).
    pub made: String,
    /// waiting, sent, refused or deleted.
    pub state: String,
    pub server_id: String,
    pub delete_token: String,
    /// When it was sent (UTC, RFC 3339), and until when the server keeps it, as it said.
    pub sent: String,
    pub expires: String,
    pub size: u64,
    /// Why it was refused (the server's code, or too_large here).
    pub why: String,
    /// The session it belongs to: the time of its entry in the history, and the fork.
    pub session: String,
    pub fork: String,
    pub meta: Meta,
    /// The team's messages about it (replies.rs): the server no longer has it (not asked again),
    /// the messages' ids already taken, and the messages kept to be shown.
    pub replies_done: bool,
    pub seen: Vec<String>,
    pub replies: Vec<crate::replies::Shown>,
}

#[derive(Serialize, Deserialize, Default)]
#[serde(default)]
struct Index {
    reports: Vec<Report>,
}

/// One change of the index at a time (the window and the threads that pack and send).
static LOCK: Mutex<()> = Mutex::new(());

pub fn dir(data: &Path) -> PathBuf {
    data.join("reports")
}
pub fn zip_of(dir: &Path, number: &str) -> PathBuf {
    dir.join(format!("{}.zip", number))
}

fn load_unlocked(dir: &Path) -> Vec<Report> {
    let f = dir.join("reports.json");
    match fs::read_to_string(&f) {
        Ok(text) if !text.trim().is_empty() => match serde_json::from_str::<Index>(&text) {
            Ok(i) => i.reports,
            Err(_) => {
                // (One that cannot be read is moved aside, not written over.)
                crate::store::move_aside(&f);
                Vec::new()
            }
        },
        _ => Vec::new(),
    }
}
fn save_unlocked(dir: &Path, list: &[Report]) -> std::io::Result<()> {
    let text = serde_json::to_string_pretty(&Index { reports: list.to_vec() }).map_err(std::io::Error::other)?;
    crate::store::write_whole(&dir.join("reports.json"), &(text + "\n"))
}

/// The reports as kept (oldest first).
pub fn load(dir: &Path) -> Vec<Report> {
    let _g = LOCK.lock().unwrap_or_else(|e| e.into_inner());
    load_unlocked(dir)
}

/// The index changed by `f` and written again: the reports as they are now.
pub fn change(dir: &Path, f: impl FnOnce(&mut Vec<Report>)) -> std::io::Result<Vec<Report>> {
    let _g = LOCK.lock().unwrap_or_else(|e| e.into_inner());
    let mut list = load_unlocked(dir);
    f(&mut list);
    save_unlocked(dir, &list)?;
    Ok(list)
}

/// Only the `KEEP` newest are kept: the numbers of those let go.
pub fn trim(list: &mut Vec<Report>) -> Vec<String> {
    list.sort_by(|a, b| a.made.cmp(&b.made));
    let over = list.len().saturating_sub(KEEP);
    list.drain(..over).map(|r| r.number).collect()
}

/// A report put in the queue (its zip, where there is one), the oldest let go beyond the 10
/// newest (their zips removed): the reports as they are now.
pub fn add(dir: &Path, report: Report, zip: Option<&[u8]>) -> std::io::Result<Vec<Report>> {
    fs::create_dir_all(dir)?;
    if let Some(bytes) = zip {
        let to = zip_of(dir, &report.number);
        let part = to.with_extension("zip.part");
        fs::write(&part, bytes)?;
        fs::rename(&part, &to)?;
    }
    let mut gone = Vec::new();
    let list = change(dir, |list| {
        list.retain(|r| r.number != report.number);
        list.push(report);
        gone = trim(list);
    })?;
    for n in gone {
        let _ = fs::remove_file(zip_of(dir, &n));
    }
    Ok(list)
}

/// Zips left half written by a launcher that was closed while it packed.
pub fn clear_parts(dir: &Path) {
    if let Ok(rd) = fs::read_dir(dir) {
        for e in rd.flatten() {
            if e.file_name().to_string_lossy().ends_with(".part") {
                let _ = fs::remove_file(e.path());
            }
        }
    }
}

/// Bytes from the system's randomness (/dev/urandom, else getrandom).
pub(crate) fn random_bytes(n: usize) -> Vec<u8> {
    let mut b = vec![0u8; n];
    let ok = fs::File::open("/dev/urandom").and_then(|mut f| f.read_exact(&mut b)).is_ok();
    if !ok {
        unsafe {
            libc::getrandom(b.as_mut_ptr() as *mut libc::c_void, n, 0);
        }
    }
    b
}

/// A new report number: PL- and six hexadecimal digits (upper case) by chance, none of those in
/// the queue. Nothing of the player or the PC goes into it.
pub fn new_number(taken: &[Report]) -> String {
    loop {
        let b = random_bytes(3);
        let n = format!("PL-{:02X}{:02X}{:02X}", b[0], b[1], b[2]);
        if !taken.iter().any(|r| r.number == n) {
            return n;
        }
    }
}
#[cfg(test)]
pub fn is_number(s: &str) -> bool {
    s.len() == 9 && s.starts_with("PL-") && s[3..].chars().all(|c| c.is_ascii_digit() || ('A'..='F').contains(&c))
}

/// A time (seconds since 1970) as UTC in RFC 3339: 2026-12-16T10:00:00Z.
pub fn utc(secs: i64) -> String {
    unsafe {
        let t: libc::time_t = secs as libc::time_t;
        let mut tm: libc::tm = std::mem::zeroed();
        if libc::gmtime_r(&t, &mut tm).is_null() {
            return String::new();
        }
        format!("{:04}-{:02}-{:02}T{:02}:{:02}:{:02}Z", tm.tm_year + 1900, tm.tm_mon + 1, tm.tm_mday, tm.tm_hour, tm.tm_min, tm.tm_sec)
    }
}

/// The server's address checked as Social checks it: https, or http for this PC itself.
pub fn check_server(url: &str) -> Result<String, &'static str> {
    crate::social::server_url(url)
}

/// A header's value: printable ASCII only, trimmed, at most `max` signs.
pub fn header_value(s: &str, max: usize) -> String {
    s.chars().filter(|c| (' '..='~').contains(c)).collect::<String>().trim().chars().take(max).collect::<String>().trim().to_string()
}

fn agent() -> ureq::Agent {
    ureq::AgentBuilder::new().user_agent(AGENT).timeout_connect(Duration::from_secs(15)).timeout_read(Duration::from_secs(60)).timeout_write(Duration::from_secs(120)).build()
}

/// What came of sending one report.
#[derive(Debug, PartialEq)]
pub enum Sent {
    /// Taken: the server's id, the delete token, until when it is kept.
    Taken(String, String, String),
    /// Refused for good (the server's code).
    Refused(String),
    /// Not now (no answer, busy, off): stays waiting.
    Later(String),
}

/// The server's code in an answer's body ({"error": "too_large", …}).
fn error_code(r: ureq::Response, status: u16) -> String {
    let mut body = String::new();
    let _ = r.into_reader().take(64 * 1024).read_to_string(&mut body);
    serde_json::from_str::<serde_json::Value>(&body)
        .ok()
        .and_then(|v| v["error"].as_str().map(|s| header_value(s, 40)))
        .filter(|s| !s.is_empty())
        .unwrap_or_else(|| format!("http_{}", status))
}

/// The id and token as the server gives them, checked: plain signs only (the id goes into a path).
fn plain(s: &str) -> bool {
    !s.is_empty() && s.len() <= 128 && s.chars().all(|c| c.is_ascii_alphanumeric() || c == '-' || c == '_')
}

/// One report sent.
pub fn upload(server: &str, zip: &[u8], number: &str, meta: &Meta) -> Sent {
    let url = match check_server(server) {
        Ok(u) => format!("{}/v1/log-reports", u),
        Err(k) => return Sent::Later(k.to_string()),
    };
    let mut req = agent().post(&url).set("Content-Type", "application/zip");
    for (name, value, max) in [
        ("X-Report-Number", number, 16),
        ("X-Launcher-Version", meta.launcher.as_str(), 32),
        ("X-Runtime-Build", meta.runtime_build.as_str(), 64),
        ("X-Card", meta.card.as_str(), 96),
        ("X-Exit-Code", meta.exit_code.as_str(), 16),
        ("X-Session-Secs", meta.session_secs.as_str(), 16),
    ] {
        let v = header_value(value, max);
        if !v.is_empty() {
            req = req.set(name, &v);
        }
    }
    match req.send_bytes(zip) {
        Ok(r) => {
            let status = r.status();
            let v: serde_json::Value = r.into_json().unwrap_or(serde_json::Value::Null);
            let id = v["id"].as_str().unwrap_or("").to_string();
            let token = v["delete_token"].as_str().unwrap_or("").to_string();
            if (200..300).contains(&status) && plain(&id) && plain(&token) {
                Sent::Taken(id, token, v["expires_at"].as_str().map(|s| header_value(s, 40)).unwrap_or_default())
            } else {
                Sent::Later(format!("http_{}", status))
            }
        }
        Err(ureq::Error::Status(code, r)) if code == 400 || code == 413 => Sent::Refused(error_code(r, code)),
        Err(ureq::Error::Status(code, r)) => Sent::Later(error_code(r, code)),
        Err(ureq::Error::Transport(t)) => Sent::Later(t.to_string()),
    }
}

/// A sent report deleted on the server: Ok also where the server no longer has it (404).
pub fn delete_remote(server: &str, id: &str, token: &str) -> Result<(), String> {
    if !plain(id) || !plain(token) {
        return Err("no id".into());
    }
    let url = format!("{}/v1/log-reports/{}", check_server(server).map_err(|k| k.to_string())?, id);
    match agent().delete(&url).set("Authorization", &format!("Bearer {}", token)).call() {
        Ok(_) => Ok(()),
        Err(ureq::Error::Status(404, _)) => Ok(()),
        Err(ureq::Error::Status(code, r)) => Err(error_code(r, code)),
        Err(ureq::Error::Transport(t)) => Err(t.to_string()),
    }
}

/// What a round of sending did: how many were sent and refused, and why the rest still wait
/// (None where none waits any more).
#[derive(Debug, Default, PartialEq)]
pub struct Round {
    pub sent: usize,
    pub refused: usize,
    pub waiting: Option<String>,
}

/// Every waiting report sent, oldest first; at the first that cannot go now the round ends
/// (the others would not reach the server either).
pub fn send_waiting(dir: &Path, server: &str, now: impl Fn() -> String) -> Round {
    let mut round = Round::default();
    let waiting: Vec<Report> = load(dir).into_iter().filter(|r| r.state == "waiting").collect();
    for r in waiting {
        let bytes = match fs::read(zip_of(dir, &r.number)) {
            Ok(b) => b,
            Err(_) => {
                // (Its zip was removed by hand: there is nothing to send.)
                let _ = change(dir, |l| mark(l, &r.number, |x| {
                    x.state = "refused".into();
                    x.why = "missing".into();
                }));
                continue;
            }
        };
        match upload(server, &bytes, &r.number, &r.meta) {
            Sent::Taken(id, token, expires) => {
                round.sent += 1;
                let at = now();
                let _ = change(dir, |l| mark(l, &r.number, |x| {
                    x.state = "sent".into();
                    x.server_id = id;
                    x.delete_token = token;
                    x.expires = expires;
                    x.sent = at;
                    x.why.clear();
                }));
            }
            Sent::Refused(code) => {
                round.refused += 1;
                let _ = change(dir, |l| mark(l, &r.number, |x| {
                    x.state = "refused".into();
                    x.why = code;
                }));
            }
            Sent::Later(why) => {
                round.waiting = Some(why);
                break;
            }
        }
    }
    round
}

fn mark(list: &mut [Report], number: &str, f: impl FnOnce(&mut Report)) {
    if let Some(r) = list.iter_mut().find(|r| r.number == number) {
        f(r);
    }
}

/// A sent report deleted on the server, then here (its zip removed, its entry kept as deleted).
pub fn delete(dir: &Path, server: &str, number: &str) -> Result<(), String> {
    let r = load(dir).into_iter().find(|r| r.number == number).ok_or_else(|| "not in the list".to_string())?;
    delete_remote(server, &r.server_id, &r.delete_token)?;
    let _ = fs::remove_file(zip_of(dir, number));
    change(dir, |l| mark(l, number, |x| {
        x.state = "deleted".into();
        x.delete_token.clear();
    }))
    .map(|_| ())
    .map_err(|e| e.to_string())
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::io::{BufRead, BufReader, Write};
    use std::net::TcpListener;

    fn tmp(name: &str) -> PathBuf {
        let t = std::env::temp_dir().join(format!("vl-reports-{}-{}", name, std::process::id()));
        let _ = fs::remove_dir_all(&t);
        fs::create_dir_all(&t).unwrap();
        t
    }

    #[test]
    fn numbers() {
        let mut seen = std::collections::BTreeSet::new();
        for _ in 0..50 {
            let n = new_number(&[]);
            assert!(is_number(&n), "{}", n);
            seen.insert(n);
        }
        assert!(seen.len() > 40);
        assert!(!is_number("PL-12345g") && !is_number("PL-1234") && !is_number("XX-123456") && !is_number("PL-abcdef"));
        assert_eq!(utc(0), "1970-01-01T00:00:00Z");
        assert_eq!(utc(1_797_415_200), "2026-12-16T10:00:00Z");
    }

    #[test]
    fn the_queue_keeps_the_ten_newest() {
        let d = tmp("trim");
        for k in 0..13 {
            let r = Report { number: format!("PL-0000{:02X}", k), made: format!("2026-12-16T10:{:02}:00Z", k), state: "waiting".into(), ..Default::default() };
            add(&d, r, Some(b"zip")).unwrap();
        }
        let list = load(&d);
        assert_eq!(list.len(), KEEP);
        assert_eq!(list.first().unwrap().number, "PL-000003");
        assert_eq!(list.last().unwrap().number, "PL-00000C");
        assert!(!zip_of(&d, "PL-000002").exists() && zip_of(&d, "PL-000003").exists());
        // (A report too large to pack is kept without a zip.)
        add(&d, Report { number: "PL-0000FF".into(), made: "2026-12-16T11:00:00Z".into(), state: "refused".into(), why: "too_large".into(), ..Default::default() }, None).unwrap();
        assert!(!zip_of(&d, "PL-0000FF").exists() && !zip_of(&d, "PL-000003").exists());
        // (A broken index is moved aside, and an empty one is a start.)
        fs::write(d.join("reports.json"), "{broken").unwrap();
        assert!(load(&d).is_empty());
        let _ = fs::remove_dir_all(&d);
    }

    #[test]
    fn headers_and_addresses() {
        assert_eq!(header_value("  NVIDIA GeForce RTX 4080 ™ \n", 96), "NVIDIA GeForce RTX 4080");
        assert_eq!(header_value("123456789012345678", 16), "1234567890123456");
        assert!(check_server("http://example.org").is_err());
        assert!(check_server("ftp://example.org").is_err());
        assert_eq!(check_server("https://example.org/").unwrap(), "https://example.org");
        for ok in ["http://localhost:8080", "http://127.0.0.1:9", "http://[::1]:9"] {
            assert!(check_server(ok).is_ok(), "{}", ok);
        }
        // (No call is made to a server that is not https.)
        assert_eq!(upload("http://example.org", b"x", "PL-000001", &Meta::default()), Sent::Later("socialUrlHttp".into()));
    }

    /// A server of a few lines on this PC: answers each request with the next of `answers`
    /// (status, body); what it was asked, line by line, comes back through the channel.
    fn stub(answers: Vec<(u16, &'static str)>) -> (String, std::sync::mpsc::Receiver<String>) {
        let l = TcpListener::bind("127.0.0.1:0").unwrap();
        let url = format!("http://127.0.0.1:{}", l.local_addr().unwrap().port());
        let (tx, rx) = std::sync::mpsc::channel();
        std::thread::spawn(move || {
            for (status, body) in answers {
                let Ok((s, _)) = l.accept() else { return };
                let mut r = BufReader::new(s.try_clone().unwrap());
                let mut head = String::new();
                let mut len = 0usize;
                loop {
                    let mut line = String::new();
                    if r.read_line(&mut line).unwrap_or(0) == 0 || line == "\r\n" {
                        break;
                    }
                    if let Some(v) = line.to_ascii_lowercase().strip_prefix("content-length:") {
                        len = v.trim().parse().unwrap_or(0);
                    }
                    head.push_str(&line);
                }
                let mut b = vec![0u8; len];
                let _ = r.read_exact(&mut b);
                head.push_str(&format!("BODY {}\n", String::from_utf8_lossy(&b)));
                let _ = tx.send(head);
                let reason = match status { 201 => "Created", 204 => "No Content", 404 => "Not Found", 429 => "Too Many Requests", _ => "Other" };
                let mut s = s;
                let _ = write!(s, "HTTP/1.1 {} {}\r\nContent-Type: application/json\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{}", status, reason, body.len(), body);
            }
        });
        (url, rx)
    }

    #[test]
    fn answers_of_the_server() {
        let d = tmp("send");
        let token = "a".repeat(64);
        let taken: &'static str = Box::leak(format!("{{\"id\":\"LR-7Q2\",\"delete_token\":\"{}\",\"expires_at\":\"2027-01-15T10:00:00Z\"}}", token).into_boxed_str());
        for (k, n) in ["PL-00000A", "PL-00000B", "PL-00000C"].iter().enumerate() {
            let meta = Meta { launcher: "1.9.6".into(), card: "Example Card".into(), exit_code: "0".into(), session_secs: "120".into(), ..Default::default() };
            add(&d, Report { number: n.to_string(), made: format!("2026-12-16T10:0{}:00Z", k), state: "waiting".into(), meta, ..Default::default() }, Some(b"PK-zip")).unwrap();
        }
        // (The first taken, the second refused, the third: the server is busy, it waits.)
        let (url, rx) = stub(vec![(201, taken), (413, "{\"error\":\"too_large\",\"limit\":1000000}"), (429, "{\"error\":\"rate_limited\"}")]);
        let round = send_waiting(&d, &url, || "2026-12-16T10:10:00Z".into());
        assert_eq!(round, Round { sent: 1, refused: 1, waiting: Some("rate_limited".into()) });
        let asked = rx.recv().unwrap();
        assert!(asked.starts_with("POST /v1/log-reports HTTP/1.1"), "{}", asked);
        let low = asked.to_ascii_lowercase();
        assert!(low.contains("content-type: application/zip") && low.contains("x-report-number: pl-00000a") && low.contains("x-card: example card") && low.contains("x-session-secs: 120"), "{}", asked);
        assert!(!low.contains("authorization") && !low.contains("cookie") && asked.contains("BODY PK-zip"));
        let list = load(&d);
        let st: Vec<(&str, &str, &str)> = list.iter().map(|r| (r.number.as_str(), r.state.as_str(), r.why.as_str())).collect();
        assert_eq!(st, [("PL-00000A", "sent", ""), ("PL-00000B", "refused", "too_large"), ("PL-00000C", "waiting", "")]);
        assert_eq!((list[0].server_id.as_str(), list[0].delete_token.as_str(), list[0].sent.as_str()), ("LR-7Q2", token.as_str(), "2026-12-16T10:10:00Z"));
        // (Deleted: 204; a second report the server no longer has: 404 counts as gone; a fault
        // keeps it.)
        let (url, rx) = stub(vec![(204, ""), (500, "{\"error\":\"internal\"}")]);
        delete(&d, &url, "PL-00000A").unwrap();
        let asked = rx.recv().unwrap();
        assert!(asked.starts_with("DELETE /v1/log-reports/LR-7Q2 HTTP/1.1") && asked.to_ascii_lowercase().contains(&format!("authorization: bearer {}", token)), "{}", asked);
        assert_eq!(load(&d)[0].state, "deleted");
        assert!(!zip_of(&d, "PL-00000A").exists());
        change(&d, |l| {
            l[1].state = "sent".into();
            l[1].server_id = "LR-8".into();
            l[1].delete_token = token.clone();
        })
        .unwrap();
        assert_eq!(delete(&d, &url, "PL-00000B"), Err("internal".into()));
        assert_eq!(load(&d)[1].state, "sent");
        let (url, _rx) = stub(vec![(404, "{\"error\":\"not_found\"}")]);
        delete(&d, &url, "PL-00000B").unwrap();
        assert_eq!(load(&d)[1].state, "deleted");
        // (No server at all: it waits.)
        let round = send_waiting(&d, "http://127.0.0.1:9", || String::new());
        assert!(round.waiting.is_some() && round.sent == 0);
        let _ = fs::remove_dir_all(&d);
    }
}
