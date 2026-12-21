// A session: victory-proton started with what was chosen, in a process group of its own, its
// lines read as they come (frame rates to the readings, the others to the box of lines), and
// ended in two steps when asked: the group is asked to end (TERM; victory-proton passes it on),
// and what still runs after the grace time is ended (KILL). The launcher ends only what it
// started: each start carries a mark of its own in its environment, which the runner and every
// program it starts inherit (victory-proton keeps its VICTORY_PROTON_*), and what is ended at
// the last is the group and what carries that mark, its own session of setsid's included. A
// launcher that goes without a word (killed, crashed) ends victory-proton too: it is told TERM
// as its parent goes, and passes that on.

use std::io::{BufRead, BufReader, Read, Seek, SeekFrom};
use std::os::unix::process::CommandExt;
use std::path::{Path, PathBuf};
use std::process::{Child, Command, Stdio};
use std::sync::mpsc::{channel, Receiver};
use std::time::{Duration, Instant, SystemTime};

pub enum Line {
    Out(String),
}

pub struct Session {
    pub child: Child,
    pub lines: Receiver<Line>,
    pub began: Instant,
    pub first: Option<f64>,
    pub readings: Vec<f64>,
    pub times: Vec<f64>,
    pub tail: Vec<String>,
    pub stopping: Option<Instant>,
    pub fork_key: String,
    pub title: String,
    pub log: String,
    pub ended: Option<i32>,
    pub signal: Option<i32>,
    /// Whether a line of the program itself came (the runtimes begin theirs with a time).
    pub spoke: bool,
    /// A preparation (the fork's own command before a first start), not a session of play.
    pub preparing: bool,
    /// The start that is to follow it, if it ends well.
    pub then_start: bool,
    pub last_line: String,
    /// Steps of "Set up the environment" (their names), not a session of play.
    pub setting_up: String,
    /// The preparation's command (shaders, warm), and how far it says it is (done, of total; 0
    /// where it said no total).
    pub step: String,
    pub done: u64,
    pub total: u64,
    /// Since when and from how many the step counts "i of n" (for the time it still takes).
    pub counted_from: Option<(Instant, u64)>,
    /// The program asked for its commands (--ask-help): its answer, not a session of play.
    pub asking: bool,
    pub said: Vec<String>,
    /// The save profile played with ('' = the runtime's own data).
    pub save: String,
    /// What the session's summary counts of its lines (`crate::summary::Counts`).
    pub counts: crate::summary::Counts,
    /// The runtime's own Safe Mode, where it said it chose it (`Safe::read`).
    pub safe: Safe,
    /// The card the runtime drew with, as its own line says it (perf.rs, gpu_line).
    pub gpu_ran: Option<(String, u32, u64)>,
    /// The data folder the runtime was given, and its crash logs' sizes at the start
    /// (`crash_sizes`): what a crash during the session added is read from there (`crash_new`).
    pub crash_dir: Option<PathBuf>,
    pub crashes: Vec<(PathBuf, u64)>,
    pub began_wall: SystemTime,
    /// The mark of this start in the environment of all it started (`MARK_VAR`=this).
    pub mark: String,
    /// A preparation's own lines that begin "error:" (the first eight, 300 signs at most): a
    /// translation that found none of the game's shaders says why in them, then ends with 80.
    pub error_lines: Vec<String>,
}

/// The variable that marks what a start of the launcher's started (`Session::mark`).
pub const MARK_VAR: &str = "VICTORY_PROTON_LAUNCHER_MARK";
/// The code a runtime's preparation ends with where it found none of the game's shaders in the
/// folder given (`apps/palmline/src/prepare.rs`, EXIT_NO_GAME_SHADERS).
pub const EXIT_NO_GAME_SHADERS: i32 = 80;
static STARTS: std::sync::atomic::AtomicU64 = std::sync::atomic::AtomicU64::new(0);

/// The processes whose environment holds `var`=`mark` exactly (this one left out): only those of
/// this user can be read, and only what a start of the launcher's started carries it.
pub fn marked_pids(var: &str, mark: &str) -> Vec<i32> {
    let want = format!("{}={}", var, mark);
    let me = std::process::id() as i32;
    let Ok(dir) = std::fs::read_dir("/proc") else { return Vec::new() };
    let mut out = Vec::new();
    for e in dir.flatten() {
        let Some(pid) = e.file_name().to_str().and_then(|n| n.parse::<i32>().ok()) else { continue };
        if pid == me {
            continue;
        }
        let Ok(env) = std::fs::read(e.path().join("environ")) else { continue };
        if env.split(|b| *b == 0).any(|v| v == want.as_bytes()) {
            out.push(pid);
        }
    }
    out
}

/// What a runtime said of its own Safe Mode: Palmline's and larp's block at the start, "SAFE MODE:
/// crash-recovery overrides for this run only", with the reason and the switches it set for the
/// run indented under it ("  reason   the previous run ... ended without a clean exit", or
/// "reason: ..."; "  PALMLINE_FRAME_GENERATION=off ..."). Read as the Windows launcher reads it
/// (launcher-history.ps1, Read-SafeLine).
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Safe {
    pub on: bool,
    open: bool,
    /// Its reason, as said ('' where none was).
    pub why: String,
    /// It turned frame generation off for the run.
    pub fg_off: bool,
}

impl Safe {
    pub fn read(&mut self, line: &str) {
        let text = crate::plan::strip_tracing(line);
        let trimmed = text.trim_start();
        if trimmed.starts_with("SAFE MODE") && !trimmed[9..].starts_with(|c: char| c.is_alphanumeric() || c == '_') {
            self.on = true;
            self.open = true;
            return;
        }
        if !self.open {
            return;
        }
        let indented = text.starts_with(' ') || text.starts_with('\t');
        let lower = trimmed.to_ascii_lowercase();
        let key_value = trimmed.split_once('=').map(|(k, _)| !k.is_empty() && k.chars().all(|c| c.is_ascii_alphanumeric() || c == '_')).unwrap_or(false);
        let reason = lower.starts_with("reason") && trimmed[6..].starts_with(|c: char| c.is_whitespace() || c == ':' || c == '=');
        if !indented && !reason && !key_value {
            self.open = false;
            return;
        }
        if reason && self.why.is_empty() {
            let r = trimmed[6..].trim_start_matches(|c: char| c == ':' || c == '=' || c.is_whitespace()).trim();
            self.why = r.chars().take(300).collect();
        }
        if let Some((k, v)) = trimmed.split_once('=') {
            let k = k.trim().to_ascii_uppercase();
            let v = v.split_whitespace().next().unwrap_or("").to_ascii_lowercase();
            if (k.ends_with("_FRAME_GENERATION") || k.ends_with("_FRAMEGEN") || k.ends_with("_FRAME_GEN")) && matches!(v.as_str(), "off" | "0" | "false") {
                self.fg_off = true;
            }
        }
    }
}

/// What became of a line.
#[derive(Debug, PartialEq)]
pub enum Taken {
    /// A frame rate.
    Fps(f64),
    /// A line to show.
    Say,
    /// A line counted only (a preparation's progress between the thousandths).
    Quiet,
}

/// The program the window starts: victory-proton beside this program (in the AppImage), else
/// the one on PATH, else the one in the source tree.
pub fn layer_path() -> String {
    if let Ok(me) = std::env::current_exe() {
        if let Some(dir) = me.parent() {
            for p in [dir.join("victory-proton"), dir.join("../../proton/victory-proton"), dir.join("../../../proton/victory-proton")] {
                if p.is_file() {
                    return p.canonicalize().unwrap_or(p).to_string_lossy().into_owned();
                }
            }
        }
    }
    "victory-proton".into()
}

/// The environment a started program gets: the AppImage's own variables are not its business
/// (a launcher that passed them on made git and cargo take its libraries).
pub fn clean_env(cmd: &mut Command) {
    for k in ["APPIMAGE", "APPDIR", "OWD", "ARGV0", "APPIMAGE_EXTRACT_AND_RUN"] {
        cmd.env_remove(k);
    }
    // (victory-proton keeps its prefixes, caches and logs in the edition's data folder.)
    if crate::store::palmline_edition() {
        cmd.env("LAUNCHER_EDITION", "palmline");
    } else {
        cmd.env_remove("LAUNCHER_EDITION");
    }
    for k in ["LD_LIBRARY_PATH", "LD_PRELOAD", "PYTHONHOME", "PYTHONPATH"] {
        if let Ok(v) = std::env::var(format!("VICTORY_LAUNCHER_KEPT_{}", k)) {
            cmd.env(k, v);
        } else if std::env::var("APPDIR").is_ok() {
            cmd.env_remove(k);
        }
    }
}

/// victory-proton run with `args` to its end, at most `limit` long (then its group is ended):
/// every line it and the program said, without their colours.
pub fn run_for(args: &[String], limit: std::time::Duration) -> Vec<String> {
    let Ok(mut s) = start(args, "", "") else { return Vec::new() };
    let mut out = Vec::new();
    let until = Instant::now() + limit;
    loop {
        while let Ok(Line::Out(l)) = s.lines.try_recv() {
            out.push(strip_colours(&l));
        }
        if s.poll() {
            break;
        }
        if Instant::now() > until {
            s.ask_stop();
            std::thread::sleep(std::time::Duration::from_secs(3));
            s.stop_now();
            let _ = s.child.wait();
            break;
        }
        std::thread::sleep(std::time::Duration::from_millis(200));
    }
    std::thread::sleep(std::time::Duration::from_millis(100));
    while let Ok(Line::Out(l)) = s.lines.try_recv() {
        out.push(strip_colours(&l));
    }
    out
}

pub fn start(args: &[String], fork_key: &str, title: &str) -> Result<Session, String> {
    start_as(args, fork_key, title, None)
}

/// A preparation step (shaders, warm) started: as `start`, with victory-proton's grace time the
/// launcher's own (`grace` seconds: what it waits for after TERM, before it ends the program
/// hard), and told TERM when the launcher goes, as it is told by "Stop". A step that went on
/// after the launcher was closed ran beside the next attempt, and both took far longer.
pub fn start_step(args: &[String], fork_key: &str, grace: u64) -> Result<Session, String> {
    start_as(args, fork_key, "", Some(grace))
}

/// What makes a start a step's: the grace time passed on, and TERM when the thread that started it
/// goes (the window's own, which lasts as long as the launcher). Where that went before the
/// program began, it ends at once.
fn as_step(cmd: &mut Command, grace: u64) {
    cmd.env("VICTORY_PROTON_GRACE", grace.clamp(1, 30).to_string());
    let parent = std::process::id() as libc::pid_t;
    unsafe {
        cmd.pre_exec(move || {
            libc::prctl(libc::PR_SET_PDEATHSIG, libc::SIGTERM as libc::c_ulong, 0 as libc::c_ulong, 0 as libc::c_ulong, 0 as libc::c_ulong);
            if libc::getppid() != parent {
                libc::_exit(143);
            }
            Ok(())
        });
    }
}

fn start_as(args: &[String], fork_key: &str, title: &str, step_grace: Option<u64>) -> Result<Session, String> {
    let mut cmd = Command::new(layer_path());
    cmd.args(args).stdin(Stdio::null()).stdout(Stdio::piped()).stderr(Stdio::piped());
    clean_env(&mut cmd);
    cmd.process_group(0);
    let mark = format!("{}-{}-{}", std::process::id(), STARTS.fetch_add(1, std::sync::atomic::Ordering::Relaxed), SystemTime::now().duration_since(SystemTime::UNIX_EPOCH).map(|d| d.subsec_nanos()).unwrap_or(0));
    cmd.env(MARK_VAR, &mark);
    if let Some(grace) = step_grace {
        as_step(&mut cmd, grace);
    }
    let mut child = cmd.spawn().map_err(|e| e.to_string())?;
    let (tx, rx) = channel();
    if let Some(out) = child.stdout.take() {
        let tx = tx.clone();
        std::thread::spawn(move || {
            for l in BufReader::new(out).lines().map_while(Result::ok) {
                let _ = tx.send(Line::Out(l));
            }
        });
    }
    if let Some(err) = child.stderr.take() {
        std::thread::spawn(move || {
            for l in BufReader::new(err).lines().map_while(Result::ok) {
                let _ = tx.send(Line::Out(l));
            }
        });
    }
    let mut s = Session::new(child, rx, fork_key, title);
    s.mark = mark;
    Ok(s)
}

impl Session {
    fn new(child: Child, rx: Receiver<Line>, fork_key: &str, title: &str) -> Session {
        Session {
        child,
        lines: rx,
        began: Instant::now(),
        first: None,
        readings: Vec::new(),
        times: Vec::new(),
        tail: Vec::new(),
        stopping: None,
        fork_key: fork_key.into(),
        title: title.into(),
        log: String::new(),
        ended: None,
        signal: None,
        spoke: false,
        preparing: false,
        then_start: false,
        last_line: String::new(),
        setting_up: String::new(),
        step: String::new(),
        done: 0,
        total: 0,
        counted_from: None,
        asking: false,
        said: Vec::new(),
        save: String::new(),
        counts: Default::default(),
        safe: Default::default(),
            gpu_ran: None,
            crash_dir: None,
            crashes: Vec::new(),
            began_wall: SystemTime::now(),
            mark: String::new(),
            error_lines: Vec::new(),
        }
    }
    #[cfg(test)]
    fn test() -> Session {
        let (_tx, rx) = channel();
        Session::new(Command::new("true").spawn().expect("true"), rx, "", "")
    }
    pub fn pid(&self) -> i32 {
        self.child.id() as i32
    }
    /// Asked to end: its group is sent TERM.
    pub fn ask_stop(&mut self) {
        if self.stopping.is_none() {
            self.stopping = Some(Instant::now());
            unsafe {
                libc::kill(-self.pid(), libc::SIGTERM);
            }
        }
    }
    /// What still runs after the grace time is ended: the group, and what carries this start's
    /// mark (the runner in a session of its own, what it started, the prefix's wineserver).
    pub fn stop_now(&mut self) {
        unsafe {
            libc::kill(-self.pid(), libc::SIGKILL);
        }
        self.end_marked();
    }
    /// What still runs of this start's after its program has ended or was ended: KILL to each
    /// process with its mark (nothing where it has none).
    pub fn end_marked(&self) -> usize {
        if self.mark.is_empty() {
            return 0;
        }
        let pids = marked_pids(MARK_VAR, &self.mark);
        for p in &pids {
            unsafe {
                libc::kill(*p, libc::SIGKILL);
            }
        }
        pids.len()
    }
    /// Whether it ended (and with what).
    pub fn poll(&mut self) -> bool {
        if self.ended.is_some() || self.signal.is_some() {
            return true;
        }
        match self.child.try_wait() {
            Ok(Some(st)) => {
                use std::os::unix::process::ExitStatusExt;
                self.ended = st.code();
                self.signal = st.signal();
                true
            }
            _ => false,
        }
    }
    /// A line: a frame rate the runtime says ("28.4 fps, 35.2 ms/frame"), a preparation's
    /// progress, or a line to keep.
    pub fn take(&mut self, line: &str) -> Taken {
        let plain = strip_colours(line);
        if self.asking {
            if !plain.starts_with("[victory-proton]") {
                self.said.push(plain.clone());
            }
            return Taken::Quiet;
        }
        if self.preparing {
            if let Some(st) = crate::plan::step_line(&plain) {
                self.spoke = true;
                self.last_line = crate::plan::strip_tracing(&plain).trim().chars().take(120).collect();
                let quiet = match st {
                    crate::plan::Step::Known(n) => {
                        self.total = n;
                        self.done = 0;
                        self.counted_from = None;
                        false
                    }
                    crate::plan::Step::Of(i, n) => {
                        if n != self.total || self.counted_from.map(|(_, f)| i < f).unwrap_or(true) {
                            self.counted_from = Some((Instant::now(), i));
                        }
                        self.total = n;
                        self.done = i;
                        i % 1000 != 0
                    }
                    crate::plan::Step::Made(n) => {
                        self.done = n;
                        self.total = n;
                        false
                    }
                    crate::plan::Step::Shaders(n, last) => {
                        self.done = n;
                        if last {
                            self.total = n;
                            false
                        } else {
                            if n > self.total {
                                self.total = 0;
                            }
                            n % 5000 != 0
                        }
                    }
                };
                return if quiet { Taken::Quiet } else { Taken::Say };
            }
        }
        self.take_line(plain)
    }
    /// How long the step still takes, by its pace since it began counting (seconds).
    pub fn left_secs(&self) -> Option<u64> {
        let (t, from) = self.counted_from?;
        time_left(from, self.done, self.total, t.elapsed().as_secs_f64())
    }
    fn take_line(&mut self, plain: String) -> Taken {
        if plain.starts_with("[victory-proton] ") {
            if let Some(i) = plain.find("Log: ").or_else(|| plain.find("Protokoll: ")) {
                self.log = plain[i..].split_once(": ").map(|x| x.1.to_string()).unwrap_or_default();
            }
        }
        if runtime_line(&plain) {
            self.spoke = true;
        }
        if !plain.trim().is_empty() && !plain.starts_with("[victory-proton]") {
            self.last_line = plain.chars().take(120).collect();
        }
        if let Some(fps) = fps_of(&plain) {
            let t = self.began.elapsed().as_secs_f64();
            if self.first.is_none() {
                self.first = Some(t);
            }
            if self.readings.len() < 400_000 {
                self.readings.push(fps);
                self.times.push(t);
            }
            return Taken::Fps(fps);
        }
        if !plain.starts_with("[victory-proton]") {
            self.counts.take(&plain);
            self.safe.read(&plain);
            if self.gpu_ran.is_none() {
                self.gpu_ran = crate::perf::gpu_line(&plain);
            }
        }
        if self.preparing && self.error_lines.len() < 8 {
            let own = crate::plan::strip_tracing(&plain).trim().to_string();
            if own.starts_with("error: ") {
                self.error_lines.push(own.chars().take(300).collect());
            }
        }
        self.tail.push(plain.chars().take(300).collect());
        if self.tail.len() > 60 {
            self.tail.remove(0);
        }
        Taken::Say
    }
}

pub fn strip_colours(s: &str) -> String {
    let mut out = String::with_capacity(s.len());
    let mut it = s.chars().peekable();
    while let Some(c) = it.next() {
        if c == '\u{1b}' && it.peek() == Some(&'[') {
            it.next();
            for d in it.by_ref() {
                if d.is_ascii_alphabetic() {
                    break;
                }
            }
        } else {
            out.push(c);
        }
    }
    out
}

/// A line of the runtime itself: it begins with its time (2026-12-01T12:00:00…).
pub fn runtime_line(l: &str) -> bool {
    let b = l.trim_start().as_bytes();
    b.len() >= 14 && b[..4].iter().all(|c| c.is_ascii_digit()) && b[4] == b'-' && b[7] == b'-' && b[10] == b'T' && b[11..13].iter().all(|c| c.is_ascii_digit())
}

/// "<number> fps, <number> ms/frame" anywhere in a line.
pub fn fps_of(line: &str) -> Option<f64> {
    let at = line.find(" fps, ")?;
    let rest = &line[at + 6..];
    let ms_end = rest.find(" ms/frame")?;
    rest[..ms_end].trim().parse::<f64>().ok()?;
    let head = &line[..at];
    let start = head.rfind(|c: char| !(c.is_ascii_digit() || c == '.')).map(|i| i + 1).unwrap_or(0);
    head[start..].parse::<f64>().ok()
}

/// The figures of a session (Get-SessionFigures): mean, median, the 5 % low (the mean of the
/// worst twentieth), the worst reading.
pub fn figures(r: &[f64]) -> Option<(f64, f64, f64, f64)> {
    if r.is_empty() {
        return None;
    }
    let mut s = r.to_vec();
    s.sort_by(|a, b| a.partial_cmp(b).unwrap_or(std::cmp::Ordering::Equal));
    let mean = s.iter().sum::<f64>() / s.len() as f64;
    let median = if s.len() % 2 == 1 { s[s.len() / 2] } else { (s[s.len() / 2 - 1] + s[s.len() / 2]) / 2.0 };
    let n = (s.len() / 20).max(1);
    let low = s[..n].iter().sum::<f64>() / n as f64;
    Some((mean, median, low, s[0]))
}

/// The mean of the steady readings: those from 30 s after the first one on (the warm-up, while
/// shaders and pipelines are still made, left out); the whole mean where the session was shorter.
/// The time a step still takes: what is left at the pace since it began counting (`from` done
/// then, `done` now, `secs` since). None in its first 10 s or before it counted any.
pub fn time_left(from: u64, done: u64, total: u64, secs: f64) -> Option<u64> {
    let made = done.saturating_sub(from);
    if made == 0 || secs < 10.0 || done >= total {
        return None;
    }
    Some(((total - done) as f64 * secs / made as f64).round() as u64)
}

pub fn steady_mean(readings: &[f64], times: &[f64]) -> Option<f64> {
    let first = *times.first()?;
    let kept: Vec<f64> = readings.iter().zip(times).filter(|(_, t)| **t >= first + 30.0).map(|(r, _)| *r).collect();
    let v = if kept.is_empty() { readings } else { &kept[..] };
    (!v.is_empty()).then(|| v.iter().sum::<f64>() / v.len() as f64)
}

// ---- A crash the runtime wrote down ----
// Palmline and the runtimes after it write an entry for each crash into crashes.log in the
// title's folder of their data ("unix time ..., process ...", the exception and where, a known
// cause and what helps where they know one, the stack, the minidump), as the Windows launcher
// reads it (launcher-history.ps1, Get-CrashNew).

/// The crash logs of a data folder: crashes.log in it and in each folder in it.
pub fn crash_files(data: &Path) -> Vec<PathBuf> {
    let mut v = Vec::new();
    let top = data.join("crashes.log");
    if top.is_file() {
        v.push(top);
    }
    if let Ok(rd) = std::fs::read_dir(data) {
        let mut dirs: Vec<PathBuf> = rd.flatten().map(|e| e.path()).filter(|p| p.is_dir()).collect();
        dirs.sort();
        for d in dirs {
            let f = d.join("crashes.log");
            if f.is_file() {
                v.push(f);
            }
        }
    }
    v
}

/// The crash logs of a data folder with their sizes, before a start.
pub fn crash_sizes(data: &Path) -> Vec<(PathBuf, u64)> {
    crash_files(data).into_iter().filter_map(|f| std::fs::metadata(&f).ok().map(|m| (f, m.len()))).collect()
}

/// What a session's crash logs got: their new lines, the first that says what happened (not the
/// time, the stack, the known cause or the minidump), and the known cause where one is named.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Crash {
    pub lines: Vec<String>,
    pub first: String,
    pub known: String,
}

fn crash_head(l: &str) -> bool {
    let after_hash = l.strip_prefix('#').map(|r| r.trim_start_matches(|c: char| c.is_ascii_digit()).len() < r.len() && r.trim_start_matches(|c: char| c.is_ascii_digit()).starts_with(char::is_whitespace)).unwrap_or(false);
    let time = l.strip_prefix("unix time ").map(|r| r.starts_with(|c: char| c.is_ascii_digit())).unwrap_or(false);
    time || after_hash || l.starts_with("minidump:") || l.starts_with("known cause:") || l.starts_with("what helps:")
}

/// What the crash logs of `data` got since the start (`before`, `crash_sizes`; files not written
/// since `since` are not looked at): None where nothing. At most the last 64 KB of each are read.
pub fn crash_new(before: &[(PathBuf, u64)], data: &Path, since: SystemTime) -> Option<Crash> {
    let since = since.checked_sub(Duration::from_secs(2)).unwrap_or(since);
    let mut lines: Vec<String> = Vec::new();
    for f in crash_files(data) {
        let Ok(m) = std::fs::metadata(&f) else { continue };
        if m.modified().map(|t| t < since).unwrap_or(true) {
            continue;
        }
        let len = m.len();
        let mut from = before.iter().find(|(p, _)| *p == f).map(|x| x.1).unwrap_or(0);
        if len < from {
            from = 0;
        }
        if len == from {
            continue;
        }
        from = from.max(len.saturating_sub(64 << 10));
        let Ok(mut file) = std::fs::File::open(&f) else { continue };
        if file.seek(SeekFrom::Start(from)).is_err() {
            continue;
        }
        let mut buf = Vec::new();
        if file.take(len - from).read_to_end(&mut buf).is_err() {
            continue;
        }
        lines.extend(String::from_utf8_lossy(&buf).lines().map(|l| l.trim_end_matches('\r').to_string()));
    }
    lines.retain(|l| !l.trim().is_empty());
    if lines.is_empty() {
        return None;
    }
    let first = lines.iter().map(|l| l.trim()).find(|l| !crash_head(l)).unwrap_or("").to_string();
    let known = lines.iter().find_map(|l| l.trim().strip_prefix("known cause:").map(|r| r.trim().to_string()).filter(|r| !r.is_empty())).unwrap_or_default();
    Some(Crash { lines, first, known })
}

/// What a session's last lines say of why it ended, where it is something known: a key of the
/// texts, said with the code.
pub fn cause(tail: &[String]) -> Option<&'static str> {
    // (Palmline's advisor names what could go wrong as advice; that is no cause. Its tracing
    // beginning is taken off, so its own lines read as VIctory's.)
    let all = tail
        .iter()
        .filter(|l| !l.contains("advisor:") && !crate::plan::strip_tracing(l).trim_start().starts_with("[advisor]"))
        .map(|l| crate::plan::strip_tracing(l))
        .collect::<Vec<_>>()
        .join("\n");
    let has = |s: &str| all.contains(s);
    let has_i = |s: &str| all.to_ascii_lowercase().contains(&s.to_ascii_lowercase());
    // (The runtimes' own check of the processor before a start: "this CPU does not support AVX2,
    // which Xbox Series titles require; set VICTORY_SKIP_CPU_CHECK=1 to bypass this check", by
    // the upstream's name or a fork's own, PALMLINE_, LARP_, ...)
    if has("does not support AVX2") || has("_SKIP_CPU_CHECK=1 to bypass") {
        return Some("causeCpu");
    }
    // (A translation that found none of the game's shaders in the folder given: its own "error:"
    // lines, before it ends with 80, EXIT_NO_GAME_SHADERS.)
    if has("error: choose the game folder with game_scarlett_master.exe") {
        return Some("causeNoShaders");
    }
    // (A file of the game cut short or filled with zeros: the runtime's "an extracted .rpf file may
    // be smaller than expected or contain zeros ...", or its breakpoint where 1.0.2.1 reads a
    // package. Its files are checked then: gamefiles.rs.)
    if has_i("an extracted .rpf file may be smaller") || tail.iter().any(|l| crate::gamefiles::read_breakpoint(l)) {
        return Some("causeRpfDamaged");
    }
    // (The runtime's own words in its crash log when the title's packages, the .rpf files, do not
    // fit the executable: "the title could not mount its packages".)
    if has_i("could not mount its packages") {
        return Some("causeMount");
    }
    // (Palmline's DirectStorage reader, a WARN: "the game's files may be damaged; let the launcher
    // check them", with the file's name. Its files are checked then: gamefiles.rs.)
    if has_i("the game's files may be damaged") {
        return Some("causeFilesDamaged");
    }
    // (The game's own program of another version than the supported one: Palmline stops such a
    // start with 82 and a line that begins "another version of the game: <its version>; Palmline
    // runs version 1.0.2.1 only". A runtime from before it ended on "no table of the pieces'
    // functions", below.)
    if has_i("another version of the game:") {
        return Some("causeOtherVersion");
    }
    // (A file chosen as the game that is not the game: Palmline stops such a start with 81 and a
    // line that begins "the chosen file is not the game"; a runtime from before it went on to "no
    // table of the pieces' functions for this build", which another version of the game ends with
    // too, but that one is asked about before the start: app.rs, game_build_fine.)
    if has_i("the chosen file is not the game") || has("no table of the pieces' functions for this build") {
        return Some("causeNotGame");
    }
    if has("is not the unchanged retail executable") || has_i("malformed image") {
        return Some("causeVersion");
    }
    // (The file chosen as the game read and refused: "Error: reading <the file>", and under
    // "Caused by:" "Access is denied. (os error 5)". Players had chosen another game's program.
    // Not the game's own program: a runtime refused that one for its data or cache folders, and
    // keeps the old error for it.)
    let lines: Vec<&str> = all.lines().collect();
    for (i, l) in lines.iter().enumerate() {
        let named = l.find("reading ").is_some_and(|at| {
            let rest = l[at..].trim_end().to_ascii_lowercase();
            rest.ends_with(".exe") && !rest.ends_with(crate::gamefolder::GAME_PROGRAM)
        });
        if named && lines[i + 1..].iter().take(5).any(|n| n.contains("(os error 5)")) {
            return Some("causeNotGameRead");
        }
    }
    if has("0xc000001d") || has("Exception 0xc000001d") {
        return Some("causeCompiler");
    }
    if has("has overflowed its stack") {
        return Some("causeStack");
    }
    // (A host command list that did not close out of memory on an Intel card with ray tracing on:
    // Palmline's "... with ray tracing on; likely cause: ray tracing on this Intel card: ...". It
    // ends as every GPU failure does, and its line names memory too: before both.)
    if has_i("likely cause: ray tracing on this Intel card") {
        return Some("causeIntelRt");
    }
    if has("DEVICE_REMOVED") || has_i("device removed") || has("VK_ERROR_DEVICE_LOST") || has_i("device lost") || has_i("0x887A0005") || has_i("0x887A0006") || has_i("0x887A0007") || has("DXGI_ERROR_DEVICE_") {
        return Some("causeDevice");
    }
    if has_i("out of memory") || has("0x8007000E") || has("E_OUTOFMEMORY") || has_i("memory allocation failed") || has("VK_ERROR_OUT_OF_DEVICE_MEMORY") {
        return Some("causeMemory");
    }
    if has("D3D12Core.dll") && (has_i("not found") || has_i("failed") || has_i("could not")) {
        return Some("causeAgility");
    }
    if has("game_scarlett_master.exe") && (has("not found") || has("No such file")) {
        return Some("causeGame");
    }
    if has("d3dcompiler_47") && (has("E5005") || has("X3506") || has("failed")) {
        return Some("causeD3dc");
    }
    if has("Not started:") || has("Nicht gestartet:") {
        return Some("causeMissing");
    }
    if has("panicked at") {
        return Some("causePanic");
    }
    None
}

/// The exit codes of Palmline's that say why by themselves: 78, no card to run on
/// (EXIT_UNSUPPORTED_GPU); 79, a processor without an instruction set the build uses
/// (EXIT_UNSUPPORTED_CPU); 80, no shader of the game in the folder given (EXIT_NO_GAME_SHADERS);
/// 81, the file chosen is not the game; 82, the game of another version than the supported one
/// (EXIT_OTHER_VERSION). Looked at before the lines (cause), whose words of a
/// card's refusal could read as another cause.
pub const EXIT_UNSUPPORTED_GPU: i32 = 78;
pub const EXIT_UNSUPPORTED_CPU: i32 = 79;
pub const EXIT_NOT_THE_GAME: i32 = 81;
pub const EXIT_OTHER_VERSION: i32 = 82;
pub fn cause_code(code: Option<i32>) -> Option<&'static str> {
    match code? {
        EXIT_UNSUPPORTED_GPU => Some("causeNoDevice"),
        EXIT_UNSUPPORTED_CPU => Some("causeCpu"),
        EXIT_NO_GAME_SHADERS => Some("causeNoShaders"),
        EXIT_NOT_THE_GAME => Some("causeNotGame"),
        EXIT_OTHER_VERSION => Some("causeOtherVersion"),
        _ => None,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn frame_rates() {
        assert_eq!(fps_of("2026-11-28T10:00:00Z INFO frame: 28.4 fps, 35.2 ms/frame"), Some(28.4));
        assert_eq!(fps_of("\u{1b}[32m30 fps, 33.3 ms/frame\u{1b}[0m"), Some(30.0));
        assert_eq!(fps_of(&strip_colours("\u{1b}[32m30 fps, 33.3 ms/frame\u{1b}[0m")), Some(30.0));
        assert_eq!(fps_of("nothing"), None);
        assert!(runtime_line("2026-12-01T12:00:00.123Z  INFO victory: started"));
        assert!(!runtime_line("[victory-proton] ⓘ Start: umu-run …"));
        assert!(!runtime_line("ntsync: up and running."));
        let f = figures(&[10.0, 20.0, 30.0, 40.0]).unwrap();
        assert_eq!((f.0, f.1, f.2, f.3), (25.0, 25.0, 10.0, 10.0));
        // Palmline's frame line, from its own log or its piped output.
        assert_eq!(fps_of("2026-12-06T10:00:00.120Z  INFO palmline::present: 30.0 fps, 33.3 ms/frame (cpu 12.1 ms, gpu 30.2 ms)"), Some(30.0));
        assert_eq!(fps_of("30.0 fps, 33.3 ms/frame (cpu 12.1 ms)"), Some(30.0));
        assert_eq!(steady_mean(&[10.0, 30.0, 30.0], &[0.0, 31.0, 40.0]), Some(30.0));
        assert_eq!(steady_mean(&[10.0, 20.0], &[0.0, 5.0]), Some(15.0));
        assert_eq!(steady_mean(&[], &[]), None);
    }
    #[test]
    fn causes() {
        let t = |l: &[&str]| cause(&l.iter().map(|s| s.to_string()).collect::<Vec<_>>());
        assert_eq!(t(&["2026-12-06T10:00:00Z  ERROR palmline::d3d12: Present failed: 0x887A0006"]), Some("causeDevice"));
        assert_eq!(t(&["DXGI_ERROR_DEVICE_HUNG"]), Some("causeDevice"));
        assert_eq!(t(&["memory allocation failed: 4096 bytes"]), Some("causeMemory"));
        assert_eq!(t(&["thread 'main' panicked at src/run.rs:10:5"]), Some("causePanic"));
        // (The advisor's words of what could happen are no cause.)
        assert_eq!(t(&["[advisor] out of memory is likely with 8 GB"]), None);
        assert_eq!(t(&["2026-12-06T10:00:00Z  WARN palmline::advisor: device removed happens on old drivers"]), None);
        assert_eq!(t(&["nothing"]), None);
        assert_eq!(t(&["Error: this CPU does not support AVX2, which Xbox Series titles require; set VICTORY_SKIP_CPU_CHECK=1 to bypass this check"]), Some("causeCpu"));
        assert_eq!(t(&["Error: this CPU lacks it; set PALMLINE_SKIP_CPU_CHECK=1 to bypass this check"]), Some("causeCpu"));
        assert_eq!(t(&["launch  --execute; LARP_SKIP_CPU_CHECK=1 LARP_DATA_DIR=<path>"]), None);
        assert_eq!(t(&["palmline: unhandled exception 0x80000003 at x", "  known cause: the title could not mount its packages: appdata0.rpf is missing"]), Some("causeMount"));
        assert_eq!(t(&["palmline: unhandled exception 0x80000003 at palmline-image-b99f876b74d4a77f.dll+0x1ce6e13", "  known cause: an extracted .rpf file may be smaller than expected or contain zeros at its expected size after an interrupted copy or extraction"]), Some("causeRpfDamaged"));
        assert_eq!(t(&["palmline: first-chance exception 0x80000003 at palmline-image-0123.dll+0x29defb1"]), Some("causeRpfDamaged"));
        assert_eq!(t(&["palmline: unhandled exception 0x80000003 at palmline-image-0123.dll+0x1ce6e14"]), None);
        assert_eq!(t(&["Error: no table of the pieces' functions for this build (pieces): streamed buffers cannot be bound"]), Some("causeNotGame"));
        assert_eq!(t(&["Error: the chosen file is not the game: Palmline-Launcher.exe"]), Some("causeNotGame"));
        assert_eq!(t(&["Error: reading Z:\\games\\Other\\Other Game.exe", "", "Caused by:", "    Access is denied. (os error 5)"]), Some("causeNotGameRead"));
        assert_ne!(t(&["Error: reading Z:\\games\\pack\\game_scarlett_master.exe", "", "Caused by:", "    Access is denied. (os error 5)"]), Some("causeNotGameRead"));
        for why in ["it is a PC program (it uses UnityPlayer.dll)", "no MicrosoftGame.config beside it", "reading it was refused (os error 5)"] {
            assert_eq!(t(&[&format!("the chosen file is not the game: Other Game.exe, {}; choose game_scarlett_master.exe in the game's folder", why)]), Some("causeNotGame"));
        }
        assert_eq!(t(&["2026-12-20T10:00:00Z WARN palmline_hle::dstorage: x.rpf: the game's files may be damaged; let the launcher check them"]), Some("causeFilesDamaged"));
        assert_eq!(t(&["reading the cache", "Access is denied. (os error 5)"]), None);
        assert_eq!(cause_code(Some(78)), Some("causeNoDevice"));
        assert_eq!(cause_code(Some(79)), Some("causeCpu"));
        assert_eq!(cause_code(Some(80)), Some("causeNoShaders"));
        assert_eq!(cause_code(Some(81)), Some("causeNotGame"));
        assert_eq!(cause_code(Some(82)), Some("causeOtherVersion"));
        assert_eq!(t(&["another version of the game: version 1.0.3.0 (build 72cf8b80); Palmline runs version 1.0.2.1 only, put back that version's files"]), Some("causeOtherVersion"));
        // (The line of a runtime from before exit 82 stays the one of a file that is not the game.)
        assert_eq!(t(&["Error: no table of the pieces' functions for this build (pieces): streamed buffers cannot be bound"]), Some("causeNotGame"));
        let rt = "2026-12-21T10:01:09Z ERROR palmline_gpu::host::failure: host GPU failure: a host command list did not close (Not enough memory resources are available to complete this operation. (0x8007000E)) with ray tracing on; likely cause: ray tracing on this Intel card: on such cards most runs with it lost a host command list at its close in the first frames with ray-traced light; turn \"Ray tracing\" off under Settings in the launcher (PALMLINE_BVH_BUILDER=0) and start again, the substitute light stands in for it";
        assert_eq!(t(&[rt, "host GPU device removed after a submission of 3 lists; device removed (0x887A0005)"]), Some("causeIntelRt"));
        // (The same failure without that hint: memory, as before.)
        assert_eq!(t(&["host GPU failure: a host command list did not close (Not enough memory resources are available to complete this operation. (0x8007000E)): a command recorded into it was invalid"]), Some("causeMemory"));
        assert_eq!(cause_code(Some(1)), None);
        assert_eq!(cause_code(None), None);
        assert_eq!(t(&["error: no shader of the game was found in /games/pack", "error: choose the game folder with game_scarlett_master.exe and its .rpf files, of the supported version"]), Some("causeNoShaders"));
    }
    #[test]
    fn error_lines_of_a_step() {
        let mut s = Session::test();
        s.preparing = true;
        for l in ["translating", "error: no shader of the game was found in /games/pack", "2026-12-19T10:00:00Z  ERROR palmline::prepare: error: choose the game folder with game_scarlett_master.exe and its .rpf files", "an error: in the middle"] {
            s.take(l);
        }
        assert_eq!(s.error_lines, vec!["error: no shader of the game was found in /games/pack".to_string(), "error: choose the game folder with game_scarlett_master.exe and its .rpf files".to_string()]);
        for i in 0..20 {
            s.take(&format!("error: {}", i));
        }
        assert_eq!(s.error_lines.len(), 8);
        // (A session of play keeps none.)
        let mut p = Session::test();
        p.take("error: something");
        assert!(p.error_lines.is_empty());
    }
    #[test]
    fn marked_processes() {
        // (A process started with a mark is found by it, and ended; one without it is not.)
        let mark = format!("test-{}", std::process::id());
        let mut a = Command::new("sleep").arg("30").env(MARK_VAR, &mark).spawn().expect("sleep");
        let mut b = Command::new("sleep").arg("30").spawn().expect("sleep");
        std::thread::sleep(Duration::from_millis(200));
        let found = marked_pids(MARK_VAR, &mark);
        assert_eq!(found, vec![a.id() as i32]);
        let mut s = Session::test();
        s.mark = mark.clone();
        assert_eq!(s.end_marked(), 1);
        let st = a.wait().expect("wait");
        assert!(!st.success());
        assert!(b.try_wait().expect("try_wait").is_none());
        let _ = b.kill();
        let _ = b.wait();
        assert!(marked_pids(MARK_VAR, &mark).is_empty());
        // (Without a mark nothing is ended.)
        assert_eq!(Session::test().end_marked(), 0);
    }
    #[test]
    fn a_step_ends_when_its_starter_goes() {
        // (A step is given the grace time.)
        let mut c = Command::new("sh");
        c.args(["-c", "echo \"$VICTORY_PROTON_GRACE\""]).stdout(Stdio::piped());
        as_step(&mut c, 7);
        let out = c.output().expect("sh");
        assert_eq!(String::from_utf8_lossy(&out.stdout).trim(), "7");
        // (Started as a step by a thread that then ends, as the launcher's window going: the step
        // is told TERM.)
        let mut c = Command::new("sleep");
        c.arg("30");
        as_step(&mut c, 7);
        let began = Instant::now();
        let mut child = std::thread::spawn(move || c.spawn().expect("sleep")).join().expect("thread");
        let st = child.wait().expect("wait");
        use std::os::unix::process::ExitStatusExt;
        assert_eq!(st.signal(), Some(libc::SIGTERM));
        assert!(began.elapsed() < Duration::from_secs(10));
    }
    #[test]
    fn a_crash_written_down() {
        let dir = std::env::temp_dir().join(format!("vl-crash-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        let title = dir.join("00000000");
        std::fs::create_dir_all(&title).unwrap();
        let log = title.join("crashes.log");
        std::fs::write(&log, "unix time 1797600000, process 1\npalmline: unhandled exception 0xc0000005 at palmline.exe+0x10\n\n").unwrap();
        let began = SystemTime::now();
        let before = crash_sizes(&dir);
        assert_eq!(before.len(), 1);
        assert_eq!(crash_new(&before, &dir, began), None);
        let mut f = std::fs::OpenOptions::new().append(true).open(&log).unwrap();
        use std::io::Write;
        f.write_all(b"unix time 1797670775, process 12468\npalmline: unhandled exception 0x80000003 at palmline-image.dll+0x2237178\n  known cause: the title could not mount its packages: appdata0.rpf is missing\n  #0  palmline-image.dll+0x2237178\nminidump: x.dmp\n").unwrap();
        drop(f);
        let c = crash_new(&before, &dir, began).expect("a new entry");
        assert_eq!(c.first, "palmline: unhandled exception 0x80000003 at palmline-image.dll+0x2237178");
        assert!(c.known.starts_with("the title could not mount its packages"));
        assert!(!c.lines.iter().any(|l| l.contains("0xc0000005")));
        assert_eq!(cause(&c.lines), Some("causeMount"));
        // (A crash log begun in the session counts whole.)
        let other = dir.join("OTHER");
        std::fs::create_dir_all(&other).unwrap();
        std::fs::write(other.join("crashes.log"), "unix time 1, process 2\n#1 x\npalmline: panic on thread main\n").unwrap();
        let c = crash_new(&before, &dir, began).unwrap();
        assert!(c.lines.iter().any(|l| l == "palmline: panic on thread main"));
        // (Files not written since the start are not looked at.)
        let later = SystemTime::now() + Duration::from_secs(3600);
        assert_eq!(crash_new(&[], &dir, later), None);
        assert!(crash_head("#12 palmline.dll+0x1") && !crash_head("#define x") && crash_head("unix time 5, process 1") && !crash_head("unix time is"));
        let _ = std::fs::remove_dir_all(&dir);
    }
    #[test]
    fn the_runtimes_own_safe_mode() {
        let mut s = Session::test();
        for l in [
            "launch         --console series-x --execute; PALMLINE_FRAME_GENERATION=2x",
            "SAFE MODE: crash-recovery overrides for this run only",
            "  reason                        the previous run of this executable ended without a clean exit (crash marker)",
            "  refuse automatic Safe Mode    set PALMLINE_SAFE_MODE=0 before the next start",
            "  PALMLINE_FRAME_GENERATION=off     frame generation off; its path touches the upscaler",
            "settings       menu: PALMLINE_RAXU_MENU=0",
            "  PALMLINE_FRAMEGEN=off later",
        ] {
            s.take(l);
        }
        assert!(s.safe.on && s.safe.fg_off);
        assert_eq!(s.safe.why, "the previous run of this executable ended without a clean exit (crash marker)");
        let mut t = Safe::default();
        for l in ["2026-12-18T10:00:00.1Z  WARN palmline::safe: SAFE MODE: on", "2026-12-18T10:00:00.1Z  WARN palmline::safe: reason: asked twice", "PALMLINE_FRAME_GENERATION=2x set"] {
            t.read(l);
        }
        assert!(t.on && !t.fg_off);
        assert_eq!(t.why, "asked twice");
        let mut u = Safe::default();
        for l in ["  reason  nothing", "safe mode is a word here", "PALMLINE_FRAME_GENERATION=off"] {
            u.read(l);
        }
        assert_eq!(u, Safe::default());
    }
    #[test]
    fn preparation_lines() {
        let mut s = Session::test();
        s.preparing = true;
        assert_eq!(s.take("2026-12-06T10:00:00Z  INFO palmline::warm: 5000 pipelines known, 1200 in the cache; 3800 to make"), Taken::Say);
        assert_eq!((s.done, s.total), (0, 3800));
        // (Palmline's own lines, as its warm and shaders print them.)
        assert_eq!(s.take("2026-12-06T10:00:00.5Z  INFO palmline::warm: 88946 pipelines known, 150 with a blob already, 5 without a translated shader (skipped); 88791 to make, 15 threads"), Taken::Say);
        assert_eq!((s.done, s.total), (0, 88791));
        assert_eq!(s.take("2000 of 88791, ps 0123456789abcdef"), Taken::Say);
        assert!(s.counted_from.is_some());
        assert_eq!(s.take("88791 made in 1418 s (0 have no host pipeline, 0 blobs not written)"), Taken::Say);
        assert_eq!((s.done, s.total), (88791, 88791));
        assert_eq!(s.take("25753 shaders in the cache, 232 do not translate"), Taken::Say);
        assert_eq!((s.done, s.total), (25753, 25753));
        // (The time left, by the pace: 2000 made in 60 s, 86791 to go.)
        assert_eq!(time_left(0, 2000, 88791, 60.0), Some(2604));
        assert_eq!(time_left(1000, 3000, 5000, 40.0), Some(40));
        assert_eq!(time_left(0, 2000, 88791, 5.0), None);
        assert_eq!(time_left(500, 500, 900, 60.0), None);
        assert_eq!(time_left(0, 900, 900, 60.0), None);
        s.total = 3800;
        assert_eq!(s.take("1 of 3800, vertex 1a2b"), Taken::Quiet);
        assert_eq!(s.take("1000 of 3800, pixel 1a2b"), Taken::Say);
        assert_eq!((s.done, s.total), (1000, 3800));
        assert_eq!(s.take("3800 made in 61.2 s"), Taken::Say);
        assert_eq!((s.done, s.total), (3800, 3800));
        assert_eq!(s.take("4000 shaders in the cache"), Taken::Quiet);
        assert_eq!(s.take("12000 shaders in the cache, 3 do not translate"), Taken::Say);
        assert_eq!((s.done, s.total), (12000, 12000));
        s.preparing = false;
        s.asking = true;
        assert_eq!(s.take("  warm      Build the pipelines"), Taken::Quiet);
        assert_eq!(s.said, vec!["  warm      Build the pipelines".to_string()]);
    }
}
