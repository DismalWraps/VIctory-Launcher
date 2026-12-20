// The game's files, before a start and after a crash (launcher-gamefiles.ps1 of the Windows
// launcher, by the same rules): whether every file the checksum list names is there with its size
// (the quick check), and whether three parts of 1 MiB of each (its start, middle and end) have the
// SHA-256 the list of samples gives them (the sample check). The full check reads every file the
// list names whole. All three only read: nothing in the game's folder is written, renamed or
// deleted.
//
// Players crashed within seconds because a file of the game was cut short, or filled with zeros
// at its full size, after an interrupted copy or extraction; the runtime then names the cause ("an
// extracted .rpf file may be smaller than expected or contain zeros ...") but not the file.

use crate::gamefolder::{self, List};
use sha2::{Digest, Sha256};
use std::collections::{BTreeMap, HashSet};
use std::io::{Read, Seek, SeekFrom};
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, AtomicU64, AtomicUsize, Ordering};
use std::sync::{Arc, Mutex};

#[cfg(test)]
const MIB: u64 = 1 << 20;
const BUILT_IN: &str = include_str!("../../assets/checksums/xbox-1.0.2.1.samples.txt");
const BUILT_IN_NAME: &str = "xbox-1.0.2.1.samples.txt";

// ---- What the runtime says of such a session ----

/// The breakpoint 0x80000003 of Palmline's crash classifier at a place of 1.0.2.1 `rvas` names
/// ("palmline: unhandled exception 0x80000003 at palmline-image-<hash>.dll+0x1ce6e13"); with
/// `unhandled`, only the one that ended the program.
fn breakpoint_at(line: &str, unhandled: bool, rvas: &[&str]) -> bool {
    let l = line.to_ascii_lowercase();
    let words: Vec<&str> = l.split_whitespace().collect();
    words.windows(4).enumerate().any(|(i, w)| {
        w[0] == "exception" && w[1] == "0x80000003" && w[2] == "at" && (!unhandled || (i > 0 && words[i - 1] == "unhandled")) && rvas.iter().any(|r| w[3].ends_with(&format!("+{}", r)))
    })
}
/// A line that puts a session's end down to a damaged file of the game: the classifier's known
/// causes ("an extracted .rpf file may be smaller than expected ...", "the title could not mount
/// its packages") and its breakpoint where a package is read (+0x1ce6e13, +0x29defb1) or the
/// packages are mounted (+0x2237178, +0x2237320); and Palmline's DirectStorage reader, where a file
/// it reads does not come out right ("the game's files may be damaged; let the launcher check
/// them"). Its files are checked then.
pub fn says_damaged(line: &str) -> bool {
    let l = line.to_ascii_lowercase().split_whitespace().collect::<Vec<_>>().join(" ");
    l.contains("the game's files may be damaged") || l.contains("an extracted .rpf file may be smaller than expected") || l.contains("could not mount its packages") || breakpoint_at(line, true, &["0x1ce6e13", "0x29defb1", "0x2237178", "0x2237320"])
}
/// The breakpoint where a package is read, first-chance or not: the cause of the history's entry
/// (session::cause, causeRpfDamaged).
pub fn read_breakpoint(line: &str) -> bool {
    breakpoint_at(line, false, &["0x1ce6e13", "0x29defb1"])
}

// ---- The lists ----

/// One sample: so many bytes of a file, from an offset, and their SHA-256.
#[derive(Clone, Debug, PartialEq)]
pub struct Sample {
    pub at: u64,
    pub len: u64,
    pub sha: String,
}
/// A list of samples ("# VIctory launcher samples 1", beside the list of checksums it belongs to
/// as <list>.samples.txt): its title (the list's), its file's name, and each file's samples by
/// its path in small letters (with the path as the list writes it).
#[derive(Clone, Debug, Default)]
pub struct Samples {
    pub title: String,
    pub name: String,
    pub files: BTreeMap<String, (String, Vec<Sample>)>,
    pub count: usize,
    pub bytes: u64,
}

pub fn is_samples(text: &str) -> bool {
    text.trim_start_matches('\u{feff}').starts_with("# VIctory launcher samples")
}
/// Lines of `<sha256> <offset> <length> <path>`; lines that begin with # are said of the list.
/// None where it is no list of samples, or has none.
pub fn read_samples(text: &str, name: &str) -> Option<Samples> {
    if !is_samples(text) {
        return None;
    }
    let mut s = Samples { name: name.to_string(), ..Default::default() };
    for line in text.lines() {
        let line = line.trim_end_matches('\r');
        if let Some(rest) = line.strip_prefix('#') {
            if let Some(t) = rest.trim_start().strip_prefix("title:") {
                s.title = t.trim().to_string();
            }
            continue;
        }
        let mut p = line.splitn(4, ' ');
        let (Some(sha), Some(at), Some(len), Some(path)) = (p.next(), p.next(), p.next(), p.next()) else { continue };
        let (Ok(at), Ok(len)) = (at.parse::<u64>(), len.parse::<u64>()) else { continue };
        if sha.len() != 64 || !sha.chars().all(|c| c.is_ascii_hexdigit()) || len == 0 || path.is_empty() {
            continue;
        }
        let e = s.files.entry(path.to_lowercase()).or_insert_with(|| (path.to_string(), Vec::new()));
        e.1.push(Sample { at, len, sha: sha.to_ascii_lowercase() });
        s.count += 1;
        s.bytes += len;
    }
    (s.count > 0).then_some(s)
}
/// The samples of the list titled `title`: the ones built in, else a <list>.samples.txt in the
/// folder "checksums" beside the launcher.
pub fn samples_for(title: &str) -> Option<Samples> {
    let mut all = vec![read_samples(BUILT_IN, BUILT_IN_NAME)];
    if let Some(dir) = crate::app::package_dir().map(|d| d.join("checksums")) {
        if let Ok(rd) = std::fs::read_dir(&dir) {
            let mut files: Vec<PathBuf> = rd.flatten().map(|e| e.path()).filter(|p| p.to_string_lossy().ends_with(".samples.txt")).collect();
            files.sort();
            for f in files {
                let name = f.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
                all.push(std::fs::read_to_string(&f).ok().and_then(|t| read_samples(&t, &name)));
            }
        }
    }
    all.into_iter().flatten().find(|s| s.title == title)
}

/// The list whose executable is the game's program (by its name, size and SHA-256, the version
/// check's, which keeps the SHA-256 in `seen`), the game's folder and its program. None where no
/// list names that program (another version: the version check asks about it).
#[derive(Clone, Debug)]
pub struct Fit {
    pub list: List,
    pub game: PathBuf,
}
pub fn fit_list(exe: &Path, lists: &[List], seen: &mut String) -> Option<Fit> {
    let size = std::fs::metadata(exe).ok().filter(|m| m.is_file())?.len();
    let name = exe.file_name()?.to_string_lossy().to_lowercase();
    let fits: Vec<&List> = lists.iter().filter(|l| l.files.get(&name).is_some_and(|f| f.1 == size)).collect();
    if fits.is_empty() {
        return None;
    }
    let known = gamefolder::supported_exes(&fits.iter().map(|l| (*l).clone()).collect::<Vec<_>>());
    let (ok, id) = gamefolder::check_build(exe, &known, seen);
    if !ok || id.is_empty() {
        return None;
    }
    let sha = seen.strip_prefix(&format!("{}|", id))?.to_ascii_lowercase();
    let list = fits.into_iter().find(|l| l.files.get(&name).is_some_and(|f| f.0.eq_ignore_ascii_case(&sha)))?;
    Some(Fit { list: list.clone(), game: exe.parent()?.to_path_buf() })
}

/// A file of the game by the path the list gives it ('/' between folders), whatever the case of
/// its letters (the lists are made on Windows).
pub fn resolve(game: &Path, path: &str) -> Option<PathBuf> {
    let exact = game.join(path);
    if exact.exists() {
        return Some(exact);
    }
    let mut at = game.to_path_buf();
    for part in path.split('/').filter(|p| !p.is_empty()) {
        at = gamefolder::find_name(&at, part)?;
    }
    Some(at)
}

// ---- What is found ----

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum What {
    Missing,
    Small,
    Large,
    Zeros,
    Differs,
    Changed,
    Unreadable,
}
/// A file that is not right: its path as the list writes it, what is wrong, the size found and
/// the one expected, where zeros or another content begin, and why it could not be read.
#[derive(Clone, Debug, PartialEq)]
pub struct Bad {
    pub path: String,
    pub what: What,
    pub found: u64,
    pub want: u64,
    pub at: u64,
    pub err: String,
}
impl Bad {
    fn new(path: &str, what: What) -> Bad {
        Bad { path: path.to_string(), what, found: 0, want: 0, at: 0, err: String::new() }
    }
}

/// The quick check: every file the list names there, with the size it gives it (files it does
/// not name are no matter). Only names and sizes are looked at.
pub fn quick(game: &Path, list: &List) -> Vec<Bad> {
    let mut out = Vec::new();
    let mut files: Vec<&(String, u64, String)> = list.files.values().collect();
    files.sort_by(|a, b| a.2.cmp(&b.2));
    for (_, want, path) in files {
        match resolve(game, path).and_then(|f| std::fs::metadata(f).ok()).filter(|m| m.is_file()) {
            None => out.push(Bad { want: *want, ..Bad::new(path, What::Missing) }),
            Some(m) if m.len() != *want => out.push(Bad { found: m.len(), want: *want, ..Bad::new(path, if m.len() < *want { What::Small } else { What::Large }) }),
            Some(_) => {}
        }
    }
    out
}

/// What is to be read for the sample check: each file the list names that is there with its
/// size (not one of `skip`, which the quick check found) and was not read before as it is now. A
/// file read before as it is now (the same size and time, kept as "<path>|<size>|<time>|<result>"
/// in `kept`, for the folder and list of samples `kept_for`) keeps what was found of it.
#[derive(Clone, Debug, Default)]
pub struct Plan {
    pub key: String,
    pub items: Vec<Item>,
    pub known: BTreeMap<String, String>,
    pub ids: BTreeMap<String, String>,
    pub read: usize,
    pub bytes: u64,
}
#[derive(Clone, Debug)]
pub struct Item {
    pub file: PathBuf,
    pub at: u64,
    pub len: u64,
    pub sha: String,
    pub path: String,
}
pub fn plan_key(game: &Path, s: &Samples) -> String {
    format!("{}|{}", game.display(), s.name)
}
fn file_id(m: &std::fs::Metadata) -> String {
    let ns = m.modified().ok().and_then(|t| t.duration_since(std::time::UNIX_EPOCH).ok()).map(|d| d.as_nanos()).unwrap_or(0);
    format!("{}|{}", m.len(), ns)
}
pub fn plan(fit: &Fit, s: &Samples, kept_for: &str, kept: &[String], skip: &HashSet<String>) -> Plan {
    let key = plan_key(&fit.game, s);
    let mut was: BTreeMap<String, (String, String)> = BTreeMap::new();
    if kept_for == key {
        for e in kept {
            let p: Vec<&str> = e.splitn(4, '|').collect();
            if p.len() == 4 {
                was.insert(p[0].to_string(), (format!("{}|{}", p[1], p[2]), p[3].to_string()));
            }
        }
    }
    let mut plan = Plan { key, ..Default::default() };
    for (lower, (path, samples)) in &s.files {
        let Some(want) = fit.list.files.get(lower).map(|f| f.1) else { continue };
        if skip.contains(lower) {
            continue;
        }
        let Some(file) = resolve(&fit.game, path) else { continue };
        let Some(m) = std::fs::metadata(&file).ok().filter(|m| m.is_file() && m.len() == want) else { continue };
        let id = file_id(&m);
        plan.ids.insert(path.clone(), id.clone());
        if let Some((wid, res)) = was.get(path) {
            if *wid == id {
                plan.known.insert(path.clone(), res.clone());
                continue;
            }
        }
        plan.read += 1;
        for one in samples.iter().filter(|o| o.at + o.len <= m.len()) {
            plan.items.push(Item { file: file.clone(), at: one.at, len: one.len, sha: one.sha.clone(), path: path.clone() });
            plan.bytes += one.len;
        }
    }
    plan
}

/// A check under way, on threads of its own (the window looks at how far it is): the bytes to
/// read and read, whether it is to stop or has finished, and what was found of each item.
#[derive(Debug, Default)]
pub struct Job {
    pub total: u64,
    pub done: AtomicU64,
    pub stop: AtomicBool,
    pub finished: AtomicBool,
    pub results: Mutex<Vec<String>>,
    next: AtomicUsize,
    running: AtomicUsize,
}
impl Job {
    pub fn stopped(&self) -> bool {
        self.stop.load(Ordering::SeqCst)
    }
    pub fn is_finished(&self) -> bool {
        self.finished.load(Ordering::SeqCst)
    }
    pub fn wait(&self) {
        while !self.is_finished() {
            std::thread::sleep(std::time::Duration::from_millis(10));
        }
    }
}

/// The thread at a priority under the window's, for the processor and the disk (nice 15, and
/// the idle class of I/O), so that what else runs is not slowed by it.
fn low_priority() {
    unsafe {
        let tid = libc::syscall(libc::SYS_gettid) as libc::id_t;
        libc::setpriority(libc::PRIO_PROCESS as _, tid, 15);
        // (ioprio_set(IOPRIO_WHO_PROCESS, this thread, IOPRIO_CLASS_IDLE).)
        libc::syscall(libc::SYS_ioprio_set, 1, 0, 3 << 13);
    }
}

/// `count` items done by `threads` threads, each with `one(i)`, its bytes added as they are read.
fn run(total: u64, count: usize, threads: usize, one: Arc<dyn Fn(usize, &Job) -> String + Send + Sync>) -> Arc<Job> {
    let job = Arc::new(Job { total, results: Mutex::new(vec![String::new(); count]), ..Default::default() });
    if count == 0 {
        job.finished.store(true, Ordering::SeqCst);
        return job;
    }
    let n = threads.clamp(1, count);
    job.running.store(n, Ordering::SeqCst);
    for _ in 0..n {
        let j = job.clone();
        let one = one.clone();
        std::thread::spawn(move || {
            low_priority();
            loop {
                let i = j.next.fetch_add(1, Ordering::SeqCst);
                if i >= count || j.stopped() {
                    break;
                }
                let r = one(i, &j);
                if let Ok(mut v) = j.results.lock() {
                    v[i] = r;
                }
            }
            if j.running.fetch_sub(1, Ordering::SeqCst) == 1 {
                j.finished.store(true, Ordering::SeqCst);
            }
        });
    }
    job
}

fn hex(d: &[u8]) -> String {
    d.iter().map(|b| format!("{:02x}", b)).collect()
}
/// One sample read and compared: "ok", "zeros:<offset>" (zeros from there to the sample's end,
/// or all of it), "short:<offset>" (the file ends there), "differs:<offset>" or "error:<why>".
pub fn one_sample(file: &Path, at: u64, len: u64, sha: &str) -> String {
    let mut buf = vec![0u8; len as usize];
    let mut got = 0usize;
    let read = (|| -> std::io::Result<()> {
        let mut f = std::fs::File::open(file)?;
        f.seek(SeekFrom::Start(at))?;
        while got < buf.len() {
            let n = f.read(&mut buf[got..])?;
            if n == 0 {
                break;
            }
            got += n;
        }
        Ok(())
    })();
    if let Err(e) = read {
        return format!("error:{}", e.to_string().replace(['\r', '\n'], " ").replace('|', "/"));
    }
    let piece = &buf[..got];
    if got == buf.len() && hex(&Sha256::digest(piece)).eq_ignore_ascii_case(sha) {
        return "ok".into();
    }
    // (Zeros at the end of what was read: from where they begin, where all of it is zeros or at
    // least 64 KiB of its end are.)
    let z = piece.iter().rposition(|b| *b != 0).map(|i| i + 1).unwrap_or(0);
    if got > 0 && (z == 0 || got - z >= 65536) {
        return format!("zeros:{}", at + z as u64);
    }
    if got < buf.len() {
        return format!("short:{}", at + got as u64);
    }
    format!("differs:{}", at)
}
pub fn start_samples(plan: &Plan, threads: usize) -> Arc<Job> {
    let items = Arc::new(plan.items.clone());
    let it = items.clone();
    run(plan.bytes, items.len(), threads, Arc::new(move |i: usize, j: &Job| {
        let x = &it[i];
        let r = one_sample(&x.file, x.at, x.len, &x.sha);
        j.done.fetch_add(x.len, Ordering::SeqCst);
        r
    }))
}
/// What the sample check found (`results`: of each item; None where nothing was read): each
/// file whose samples are not right, by path; what is kept of every file ("<path>|<size>|<time>|
/// <result>"); and how many files were looked at.
pub fn sample_result(plan: &Plan, results: Option<&[String]>) -> (Vec<Bad>, Vec<String>, usize) {
    let mut found = plan.known.clone();
    if let Some(r) = results {
        let mut mine: BTreeMap<String, String> = BTreeMap::new();
        for (i, x) in plan.items.iter().enumerate() {
            let res = r.get(i).filter(|s| !s.is_empty()).cloned().unwrap_or_else(|| "error:not read".into());
            let e = mine.entry(x.path.clone()).or_insert_with(|| "ok".into());
            if res != "ok" && e == "ok" {
                *e = res;
            }
        }
        found.extend(mine);
    }
    let mut bad = Vec::new();
    for (path, res) in &found {
        if res == "ok" {
            continue;
        }
        let (kind, rest) = res.split_once(':').unwrap_or((res.as_str(), ""));
        let at = rest.parse::<u64>().unwrap_or(0);
        bad.push(match kind {
            "zeros" => Bad { at, ..Bad::new(path, What::Zeros) },
            "error" => Bad { err: rest.to_string(), ..Bad::new(path, What::Unreadable) },
            _ => Bad { at, ..Bad::new(path, What::Differs) },
        });
    }
    let kept = found.iter().filter_map(|(p, r)| plan.ids.get(p).map(|id| format!("{}|{}|{}", p, id, r))).collect();
    (bad, kept, found.len())
}

// ---- The full check ----

/// Every file the list names read whole and its SHA-256 compared: of each (in the order of
/// `full_paths`) "ok", "changed", "missing" or "error:<why>".
pub fn full_paths(list: &List) -> Vec<(String, u64, String)> {
    let mut v: Vec<(String, u64, String)> = list.files.values().map(|(sha, size, path)| (path.clone(), *size, sha.clone())).collect();
    v.sort();
    v
}
pub fn start_full(game: &Path, list: &List, threads: usize) -> Arc<Job> {
    let files = Arc::new(full_paths(list));
    let total = files.iter().map(|f| f.1).sum();
    let game = game.to_path_buf();
    let fs = files.clone();
    run(total, files.len(), threads, Arc::new(move |i: usize, j: &Job| {
        let (path, _, want) = &fs[i];
        let Some(file) = resolve(&game, path) else { return "missing".into() };
        let r = (|| -> std::io::Result<String> {
            let mut f = std::fs::File::open(&file)?;
            let mut h = Sha256::new();
            let mut buf = vec![0u8; 4 << 20];
            loop {
                if j.stopped() {
                    return Ok(String::new());
                }
                let n = f.read(&mut buf)?;
                if n == 0 {
                    break;
                }
                h.update(&buf[..n]);
                j.done.fetch_add(n as u64, Ordering::SeqCst);
            }
            Ok(hex(&h.finalize()))
        })();
        match r {
            Ok(s) if s.is_empty() => String::new(),
            Ok(s) if s.eq_ignore_ascii_case(want) => "ok".into(),
            Ok(_) => "changed".into(),
            Err(e) => format!("error:{}", e),
        }
    }))
}
/// What the full check found: the files changed, missing or unreadable; how many were read whole,
/// and their bytes.
pub fn full_result(list: &List, results: &[String]) -> (Vec<Bad>, usize, u64) {
    let mut bad = Vec::new();
    let (mut files, mut bytes) = (0usize, 0u64);
    for (i, (path, size, _)) in full_paths(list).iter().enumerate() {
        let r = results.get(i).map(|s| s.as_str()).unwrap_or("");
        match r {
            "ok" | "changed" => {
                files += 1;
                bytes += size;
                if r == "changed" {
                    bad.push(Bad::new(path, What::Changed));
                }
            }
            "missing" => bad.push(Bad { want: *size, ..Bad::new(path, What::Missing) }),
            _ => bad.push(Bad { err: r.strip_prefix("error:").unwrap_or(r).to_string(), ..Bad::new(path, What::Unreadable) }),
        }
    }
    (bad, files, bytes)
}

/// The bytes of every file the list names, what the full check reads.
pub fn list_bytes(list: &List) -> u64 {
    list.files.values().map(|f| f.1).sum()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn temp(name: &str) -> PathBuf {
        let d = std::env::temp_dir().join(format!("victory-gamefiles-{}-{}", name, std::process::id()));
        let _ = std::fs::remove_dir_all(&d);
        std::fs::create_dir_all(&d).unwrap();
        d
    }
    fn bytes(n: usize, seed: u64) -> Vec<u8> {
        let mut x = seed.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407);
        (0..n)
            .map(|_| {
                x = x.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407);
                (x >> 33) as u8
            })
            .collect()
    }
    fn places(size: u64) -> Vec<(u64, u64)> {
        if size < 3 * MIB {
            vec![(0, size.min(MIB))]
        } else {
            vec![(0, MIB), (size / 2 / MIB * MIB, MIB), (size - MIB, MIB)]
        }
    }
    /// A stand-in game (the program, three packages, one in a folder of capital letters), its
    /// list and its samples.
    fn stand_in(name: &str) -> (PathBuf, List, Samples, Vec<(String, Vec<u8>)>) {
        let dir = temp(name);
        let files = vec![
            ("game_scarlett_master.exe".to_string(), bytes(300 * 1024, 1)),
            ("appdata0.rpf".to_string(), bytes(4 * MIB as usize + 12345, 2)),
            ("common.rpf".to_string(), bytes(5 * MIB as usize, 3)),
            ("X64/levels/one.rpf".to_string(), bytes(2 * MIB as usize + 7, 4)),
        ];
        let mut list = String::from("# VIctory launcher checksums 1\n# title: Stand-in 1.0\n");
        let mut samples = String::from("# VIctory launcher samples 1\n# title: Stand-in 1.0\n");
        for (p, b) in &files {
            let f = dir.join(p);
            std::fs::create_dir_all(f.parent().unwrap()).unwrap();
            std::fs::write(&f, b).unwrap();
            list += &format!("{} {} {}\n", hex(&Sha256::digest(b)), b.len(), p.to_lowercase());
            for (at, len) in places(b.len() as u64) {
                samples += &format!("{} {} {} {}\n", hex(&Sha256::digest(&b[at as usize..(at + len) as usize])), at, len, p.to_lowercase());
            }
        }
        (dir, gamefolder::read_list(&list, "stand-in"), read_samples(&samples, "stand-in.samples.txt").unwrap(), files)
    }
    fn fit(dir: &Path, list: &List) -> Fit {
        let mut seen = String::new();
        fit_list(&dir.join("game_scarlett_master.exe"), std::slice::from_ref(list), &mut seen).expect("the stand-in's list fits")
    }

    #[test]
    fn the_lines_of_such_a_session() {
        assert!(says_damaged("palmline: unhandled exception 0x80000003 at palmline-image-b99f876b74d4a77f.dll+0x1ce6e13"));
        assert!(says_damaged("  known cause: an extracted .rpf file may be smaller than expected or contain zeros at its expected size after an interrupted copy or extraction"));
        assert!(says_damaged("  known cause: the title could not mount its packages: appdata0.rpf is missing"));
        assert!(says_damaged("palmline: unhandled exception 0x80000003 at palmline-image-0123.dll+0x2237320"));
        assert!(says_damaged("2026-12-20T10:00:00Z WARN palmline_hle::dstorage: x.rpf: the game's files may be damaged; let the launcher check them"));
        assert!(!says_damaged("palmline: first-chance exception 0x80000003 at palmline-image-b99f876b74d4a77f.dll+0x1ce6e13"));
        assert!(!says_damaged("palmline: unhandled exception 0x80000003 at palmline-image-0123.dll+0x1ce6e14"));
        assert!(!says_damaged("palmline: unhandled exception 0xc0000005 at palmline-image-0123.dll+0x1ce6e13"));
        assert!(read_breakpoint("palmline: first-chance exception 0x80000003 at palmline-image-0123.dll+0x29defb1"));
        assert!(!read_breakpoint("palmline: unhandled exception 0x80000003 at palmline-image-0123.dll+0x2237178"));
    }

    #[test]
    fn the_list_of_samples_that_comes_along() {
        let s = read_samples(BUILT_IN, BUILT_IN_NAME).unwrap();
        assert_eq!(s.title, "Xbox 1.0.2.1");
        assert_eq!(s.count, 255);
        assert_eq!(s.files.len(), 109);
        assert_eq!(s.bytes, 240_021_964);
        // (Every file of the list of checksums has its samples, and no other.)
        let l = gamefolder::read_list(include_str!("../../assets/checksums/xbox-1.0.2.1.txt"), "x");
        assert!(s.files.keys().all(|k| l.files.contains_key(k)) && l.files.len() == s.files.len());
        // (Read as a list of checksums it names no files.)
        assert!(gamefolder::read_list(BUILT_IN, "x").files.is_empty());
        assert!(read_samples("# VIctory launcher checksums 1\nab 1 x", "x").is_none());
    }

    #[test]
    fn the_quick_check() {
        let (dir, list, _, _) = stand_in("quick");
        let f = fit(&dir, &list);
        assert_eq!(f.list.title, "Stand-in 1.0");
        assert!(quick(&dir, &list).is_empty(), "{:?}", quick(&dir, &list));
        std::fs::write(dir.join("extra.txt"), b"x").unwrap();
        assert!(quick(&dir, &list).is_empty());
        std::fs::remove_file(dir.join("common.rpf")).unwrap();
        std::fs::OpenOptions::new().write(true).open(dir.join("appdata0.rpf")).unwrap().set_len(3 * MIB).unwrap();
        std::fs::OpenOptions::new().write(true).open(dir.join("X64/levels/one.rpf")).unwrap().set_len(2 * MIB + 100).unwrap();
        let q = quick(&dir, &list);
        assert_eq!(q.iter().map(|b| (b.path.as_str(), b.what)).collect::<Vec<_>>(), vec![("appdata0.rpf", What::Small), ("common.rpf", What::Missing), ("x64/levels/one.rpf", What::Large)]);
        assert_eq!((q[0].found, q[0].want), (3 * MIB, 4 * MIB + 12345));
        // (Another program: no list.)
        std::fs::write(dir.join("game_scarlett_master.exe"), bytes(300 * 1024, 9)).unwrap();
        let mut seen = String::new();
        assert!(fit_list(&dir.join("game_scarlett_master.exe"), std::slice::from_ref(&list), &mut seen).is_none());
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn the_sample_check() {
        let (dir, list, samples, files) = stand_in("samples");
        let f = fit(&dir, &list);
        // (The right sizes, but zeros at the end of one, zeros in the end's sample of another, a byte
        // changed in a third.)
        let mut b = files[2].1.clone();
        b[3 * MIB as usize..].fill(0);
        std::fs::write(dir.join("common.rpf"), &b).unwrap();
        let mut b = files[1].1.clone();
        let n = b.len();
        b[n - 300_000..].fill(0);
        std::fs::write(dir.join("appdata0.rpf"), &b).unwrap();
        let mut b = files[3].1.clone();
        b[500] ^= 1;
        std::fs::write(dir.join("X64/levels/one.rpf"), &b).unwrap();
        assert!(quick(&dir, &list).is_empty());
        let p = plan(&f, &samples, "", &[], &HashSet::new());
        assert_eq!((p.items.len(), p.read), (8, 4));
        let j = start_samples(&p, 4);
        j.wait();
        let r = j.results.lock().unwrap().clone();
        let (bad, kept, n) = sample_result(&p, Some(&r));
        assert_eq!(n, 4);
        assert_eq!(bad.iter().map(|b| (b.path.as_str(), b.what, b.at)).collect::<Vec<_>>(), vec![("appdata0.rpf", What::Zeros, 4 * MIB + 12345 - 300_000),("common.rpf", What::Zeros, 4 * MIB), ("x64/levels/one.rpf", What::Differs, 0)]);
        assert_eq!(kept.len(), 4);
        // (Looked at again with what was kept: nothing read, the same found.)
        let p2 = plan(&f, &samples, &p.key, &kept, &HashSet::new());
        assert!(p2.items.is_empty() && p2.known.len() == 4);
        assert_eq!(sample_result(&p2, None).0, bad);
        // (What the quick check found is not read.)
        let skip: HashSet<String> = ["common.rpf".to_string()].into();
        assert!(!plan(&f, &samples, "", &[], &skip).ids.contains_key("common.rpf"));
        // (A file that cannot be opened, and one that ends in its sample.)
        assert!(one_sample(&dir.join("gone.rpf"), 0, 10, &"0".repeat(64)).starts_with("error:"));
        std::fs::write(dir.join("short.bin"), bytes(1000, 7)).unwrap();
        assert_eq!(one_sample(&dir.join("short.bin"), 500, 1000, &"0".repeat(64)), "short:1000");
        let _ = std::fs::remove_dir_all(&dir);
    }
    #[test]
    fn the_full_check() {
        let (dir, list, _, files) = stand_in("full");
        let j = start_full(&dir, &list, 2);
        j.wait();
        let (bad, n, bytes) = full_result(&list, &j.results.lock().unwrap());
        assert!(bad.is_empty() && n == 4 && bytes == files.iter().map(|f| f.1.len() as u64).sum::<u64>());
        let mut b = files[2].1.clone();
        b[10] ^= 1;
        std::fs::write(dir.join("common.rpf"), &b).unwrap();
        std::fs::remove_file(dir.join("appdata0.rpf")).unwrap();
        let j = start_full(&dir, &list, 2);
        j.wait();
        let (bad, n, _) = full_result(&list, &j.results.lock().unwrap());
        assert_eq!(bad.iter().map(|b| (b.path.as_str(), b.what)).collect::<Vec<_>>(), vec![("appdata0.rpf", What::Missing), ("common.rpf", What::Changed)]);
        assert_eq!(n, 3);
        let _ = std::fs::remove_dir_all(&dir);
    }
}
