// A session: victory-proton started with what was chosen, in a process group of its own, its
// lines read as they come (frame rates to the readings, the others to the box of lines), and
// ended in two steps when asked: the group is asked to end (TERM; victory-proton passes it on),
// and what still runs after the grace time is ended (KILL). The launcher ends only what it
// started.

use std::io::{BufRead, BufReader};
use std::os::unix::process::CommandExt;
use std::process::{Child, Command, Stdio};
use std::sync::mpsc::{channel, Receiver};
use std::time::Instant;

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
    let mut cmd = Command::new(layer_path());
    cmd.args(args).stdin(Stdio::null()).stdout(Stdio::piped()).stderr(Stdio::piped());
    clean_env(&mut cmd);
    cmd.process_group(0);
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
    Ok(Session::new(child, rx, fork_key, title))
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
    /// What still runs after the grace time is ended.
    pub fn stop_now(&mut self) {
        unsafe {
            libc::kill(-self.pid(), libc::SIGKILL);
        }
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
    if has("0xc000001d") || has("Exception 0xc000001d") {
        return Some("causeCompiler");
    }
    if has("has overflowed its stack") {
        return Some("causeStack");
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
