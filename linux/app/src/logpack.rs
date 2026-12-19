// Packing the logs: the launcher's and the runtime's logs into one zip, each file through the
// same replacements as the Windows launcher makes (launcher-history.ps1), plus the IP addresses.
//
// Replaced in every text, without regard to case:
//   the home folder     -> $HOME    (with /, \ or the \\ of JSON between its parts, a Wine drive
//                                    such as Z: before it; not where its last part goes on as a
//                                    longer word: /home/max does not hide /home/maxine)
//   the game's folder   -> <game>
//   the user's name     -> <user>   (only as a word of its own: no letter or digit before or after;
//                                    a name of one or two signs, or one without a letter, only in a
//                                    path behind /home/ or \Users\, or as the value of USER=,
//                                    USERNAME=, LOGNAME=: else 1.9.7 would hide a user named 7)
//   the computer's name -> <pc>     (the same; a short one only behind \\ or HOSTNAME=, COMPUTERNAME=)
//   every IP address    -> <ip>     (IPv4 and IPv6; a port after it stays: <ip>:27660, [<ip>]:443;
//                                    four numbers behind driver, build, version and the like are a
//                                    version and stay, unless a port follows them)
// The longer folder is tried before the shorter, the folders before the names. Kept as they are:
// this PC's own loopback addresses (127.0.0.0/8, ::1), the unspecified ones (0.0.0.0, ::) and
// the hub's virtual net fd50:6c6d::/32 (a made-up address that only carries a seat number).
//
// A file larger than its cap keeps only its end, from the first whole line on. What was replaced
// is counted by kind for MANIFEST.txt. Saves and the game's files are never packed.
// GPL-3.0-or-later.

use std::io::{Cursor, Read, Seek, SeekFrom, Write};
use std::net::{Ipv4Addr, Ipv6Addr};
use std::path::{Path, PathBuf};

/// How many replacements of each kind were made.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Counts {
    pub home: u64,
    pub game: u64,
    pub user: u64,
    pub pc: u64,
    pub ip: u64,
}

impl Counts {
    fn add(&mut self, kind: Kind) {
        match kind {
            Kind::Home => self.home += 1,
            Kind::Game => self.game += 1,
            Kind::User => self.user += 1,
            Kind::Pc => self.pc += 1,
        }
    }
    pub fn total(&self) -> u64 {
        self.home + self.game + self.user + self.pc + self.ip
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Kind {
    Home,
    Game,
    User,
    Pc,
}

/// What is to be hidden: the home folder, the game's folder, the user's and the computer's name
/// ('' where there is none).
#[derive(Clone, Debug, Default)]
pub struct Hide {
    pub home: String,
    pub game: String,
    pub user: String,
    pub pc: String,
}

impl Hide {
    /// This PC's: $HOME, the user's name ($USER, else $LOGNAME, else the home folder's last part)
    /// and the computer's name as the kernel has it.
    pub fn here(game: Option<&Path>) -> Hide {
        let home = std::env::var("HOME").unwrap_or_default();
        let user = ["USER", "LOGNAME"]
            .iter()
            .filter_map(|k| std::env::var(k).ok())
            .map(|v| v.trim().to_string())
            .find(|v| !v.is_empty())
            .or_else(|| Path::new(&home).file_name().map(|n| n.to_string_lossy().into_owned()))
            .unwrap_or_default();
        Hide { home, game: game.map(|g| g.display().to_string()).unwrap_or_default(), user, pc: host_name() }
    }
}

/// The computer's name (without its domain), '' where it cannot be read.
pub fn host_name() -> String {
    let mut buf = [0u8; 256];
    let ok = unsafe { libc::gethostname(buf.as_mut_ptr() as *mut libc::c_char, buf.len()) } == 0;
    let name = if ok {
        let n = buf.iter().position(|b| *b == 0).unwrap_or(buf.len());
        String::from_utf8_lossy(&buf[..n]).into_owned()
    } else {
        std::fs::read_to_string("/proc/sys/kernel/hostname").unwrap_or_default()
    };
    name.trim().split('.').next().unwrap_or("").to_string()
}

enum Rule {
    /// A folder: its parts (lower case), what it becomes.
    Folder(Kind, Vec<Vec<char>>, &'static str),
    /// A name (lower case), what it becomes, and whether it is short (only in a path or as a value).
    Name(Kind, Vec<char>, &'static str, bool),
}

/// The replacements, ready to be run over texts.
pub struct Hiding {
    rules: Vec<Rule>,
}

fn fold(ch: char) -> char {
    if ch.is_ascii() {
        ch.to_ascii_lowercase()
    } else {
        ch.to_lowercase().next().unwrap_or(ch)
    }
}
fn word(ch: char) -> bool {
    ch.is_alphanumeric()
}
fn lower(s: &str) -> Vec<char> {
    s.chars().map(fold).collect()
}

impl Hiding {
    pub fn new(h: &Hide) -> Hiding {
        let mut folders: Vec<(usize, Rule)> = Vec::new();
        for (kind, path, with) in [(Kind::Home, &h.home, "$HOME"), (Kind::Game, &h.game, "<game>")] {
            let parts: Vec<Vec<char>> = path.trim().split(['/', '\\']).filter(|p| !p.is_empty()).map(lower).collect();
            // (The root alone, or one folder below it such as /root, is nobody's folder: a name
            // that common would be replaced everywhere.)
            if parts.len() < 2 {
                continue;
            }
            let long = parts.iter().map(|p| p.len() + 1).sum();
            folders.push((long, Rule::Folder(kind, parts, with)));
        }
        let mut names: Vec<(usize, Rule)> = Vec::new();
        for (kind, name, with) in [(Kind::User, &h.user, "<user>"), (Kind::Pc, &h.pc, "<pc>")] {
            let n = name.trim();
            // (The name every PC has for itself says nothing about anyone.)
            if n.is_empty() || n.eq_ignore_ascii_case("localhost") {
                continue;
            }
            let short = n.chars().count() < 3 || !n.chars().any(|c| c.is_alphabetic());
            names.push((n.chars().count(), Rule::Name(kind, lower(n), with, short)));
        }
        folders.sort_by(|a, b| b.0.cmp(&a.0));
        names.sort_by(|a, b| b.0.cmp(&a.0));
        Hiding { rules: folders.into_iter().chain(names).map(|x| x.1).collect() }
    }

    /// A text with every replacement made (the folders and names, then the IP addresses).
    pub fn text(&self, s: &str, counts: &mut Counts) -> String {
        let named = self.names(s, counts);
        mask_ips(&named, counts)
    }

    fn names(&self, s: &str, counts: &mut Counts) -> String {
        if self.rules.is_empty() {
            return s.to_string();
        }
        let t: Vec<char> = s.chars().collect();
        let mut out = String::with_capacity(s.len());
        let mut i = 0;
        while i < t.len() {
            let mut hit = None;
            for r in &self.rules {
                let end = match r {
                    Rule::Folder(_, parts, _) => folder_at(&t, i, parts),
                    Rule::Name(kind, name, _, short) => name_at(&t, i, name).filter(|_| !short || name_place(&t, i, *kind)),
                };
                if let Some(end) = end {
                    hit = Some((end, r));
                    break;
                }
            }
            match hit {
                Some((end, Rule::Folder(kind, _, with))) | Some((end, Rule::Name(kind, _, with, _))) => {
                    out.push_str(with);
                    counts.add(*kind);
                    i = end;
                }
                None => {
                    out.push(t[i]);
                    i += 1;
                }
            }
        }
        out
    }
}

/// A folder beginning at `i` (a Wine drive such as Z: and the separators before its first part
/// taken with it): where it ends.
fn folder_at(t: &[char], i: usize, parts: &[Vec<char>]) -> Option<usize> {
    if i > 0 && word(t[i - 1]) {
        return None;
    }
    let mut j = i;
    let sep = |j: &mut usize| -> bool {
        if t.get(*j) == Some(&'/') {
            *j += 1;
            return true;
        }
        let mut n = 0;
        while n < 4 && t.get(*j) == Some(&'\\') {
            *j += 1;
            n += 1;
        }
        n > 0
    };
    // (Z:\home\… as Wine writes this PC's folders.)
    if t.get(j).is_some_and(|c| c.is_ascii_alphabetic()) && t.get(j + 1) == Some(&':') && matches!(t.get(j + 2), Some('/') | Some('\\')) {
        j += 2;
        if !sep(&mut j) {
            return None;
        }
    } else {
        sep(&mut j);
    }
    for (k, part) in parts.iter().enumerate() {
        if k > 0 && !sep(&mut j) {
            return None;
        }
        for pc in part {
            match t.get(j) {
                Some(c) if fold(*c) == *pc => j += 1,
                _ => return None,
            }
        }
    }
    if t.get(j).is_some_and(|c| word(*c)) {
        return None;
    }
    Some(j)
}

/// A name standing as a word of its own at `i`: where it ends.
fn name_at(t: &[char], i: usize, name: &[char]) -> Option<usize> {
    if i > 0 && word(t[i - 1]) {
        return None;
    }
    let end = i + name.len();
    if end > t.len() || !t[i..end].iter().zip(name).all(|(a, b)| fold(*a) == *b) {
        return None;
    }
    if t.get(end).is_some_and(|c| word(*c)) {
        return None;
    }
    Some(end)
}

/// Whether a short name at `i` stands where only a name can: behind /home/ or \Users\ (any / or
/// \ between) or as the value of USER=, USERNAME=, LOGNAME= (the user's); behind \\ or as the
/// value of HOSTNAME=, COMPUTERNAME= (the computer's). As the Windows launcher's New-Hiding.
fn name_place(t: &[char], i: usize, kind: Kind) -> bool {
    let low = |a: usize, b: usize| -> String { t[a..b].iter().map(|c| fold(*c)).collect() };
    // (NAME=value, NAME: value, NAME="value".)
    let mut j = i;
    if j > 0 && (t[j - 1] == '"' || t[j - 1] == '\'') {
        j -= 1;
    }
    while j > 0 && t[j - 1].is_whitespace() {
        j -= 1;
    }
    if j > 0 && (t[j - 1] == '=' || t[j - 1] == ':') {
        let mut k = j - 1;
        while k > 0 && t[k - 1].is_whitespace() {
            k -= 1;
        }
        let e = k;
        while k > 0 && t[k - 1].is_ascii_alphabetic() {
            k -= 1;
        }
        if k < e && !(k > 0 && (word(t[k - 1]) || t[k - 1] == '_')) {
            let w = low(k, e);
            let keys: &[&str] = if kind == Kind::Pc { &["computername", "hostname"] } else { &["username", "user", "logname"] };
            if keys.contains(&w.as_str()) {
                return true;
            }
        }
    }
    // (A path: the separators right before it.)
    let mut j = i;
    let mut n = 0;
    while j > 0 && n < 4 && (t[j - 1] == '\\' || t[j - 1] == '/') {
        j -= 1;
        n += 1;
    }
    if n == 0 {
        return false;
    }
    if kind == Kind::Pc {
        return n >= 2 && t[j..i].iter().all(|c| *c == '\\');
    }
    let e = j;
    while j > 0 && t[j - 1].is_ascii_alphabetic() {
        j -= 1;
    }
    let w = low(j, e);
    (w == "users" || w == "home") && (j == 0 || t[j - 1] == '/' || t[j - 1] == '\\')
}

// ---- IP addresses ----

/// The words that make four numbers behind them a version, not an address (driver 10.3.2.12,
/// game build 1.0.2.1, Version: 2.1.0.4).
const VERSION_WORDS: &[&str] = &["driver", "drivers", "treiber", "build", "version", "versions", "ver", "v", "rev", "revision", "release", "firmware", "bios", "sdk", "agility", "package", "paket"];

/// Whether such a word stands right before `i`: as a word of its own, with at most four blanks,
/// colons, equals signs, #, quotes or an opening bracket between.
fn version_before(t: &[char], i: usize) -> bool {
    let mut j = i;
    let mut n = 0;
    while j > 0 && n < 4 && (t[j - 1].is_whitespace() || matches!(t[j - 1], ':' | '=' | '#' | '"' | '\'' | '(')) {
        j -= 1;
        n += 1;
    }
    let e = j;
    while j > 0 && t[j - 1].is_alphabetic() {
        j -= 1;
    }
    if j == e || (j > 0 && (word(t[j - 1]) || t[j - 1] == '_')) {
        return false;
    }
    let w: String = t[j..e].iter().map(|c| fold(*c)).collect();
    VERSION_WORDS.contains(&w.as_str())
}

/// Kept as they are: loopback, unspecified, and the hub's virtual net fd50:6c6d::/32.
fn keep_v4(a: Ipv4Addr) -> bool {
    a.is_loopback() || a.is_unspecified()
}
fn keep_v6(a: Ipv6Addr) -> bool {
    if a.is_loopback() || a.is_unspecified() {
        return true;
    }
    if let Some(v4) = a.to_ipv4_mapped() {
        return keep_v4(v4);
    }
    let s = a.segments();
    s[0] == 0xfd50 && s[1] == 0x6c6d
}

/// An IPv4 address beginning at `i`: where it ends, and whether it is kept. Not glued to a letter,
/// a digit or a dot before it, nor to a digit or a dot and a digit after it (version numbers
/// such as 10.0.26300.1 or 1.2.3.4.5 are not addresses), nor behind a version's word unless a
/// port follows it (version_before).
fn v4_at(t: &[char], i: usize) -> Option<(usize, bool)> {
    if i > 0 && (word(t[i - 1]) || t[i - 1] == '.') {
        return None;
    }
    let mut j = i;
    for part in 0..4 {
        if part > 0 {
            if t.get(j) != Some(&'.') {
                return None;
            }
            j += 1;
        }
        let from = j;
        while j < t.len() && t[j].is_ascii_digit() && j - from < 3 {
            j += 1;
        }
        if j == from {
            return None;
        }
    }
    if t.get(j).is_some_and(|c| c.is_ascii_digit()) || (t.get(j) == Some(&'.') && t.get(j + 1).is_some_and(|c| c.is_ascii_digit())) {
        return None;
    }
    let s: String = t[i..j].iter().collect();
    let a: Ipv4Addr = s.parse().ok()?;
    let port = t.get(j) == Some(&':') && t.get(j + 1).is_some_and(|c| c.is_ascii_digit());
    if !port && version_before(t, i) {
        return None;
    }
    Some((j, keep_v4(a)))
}

/// An IPv6 address beginning at `i` (full, ::-compressed, with an IPv4 part): where the address
/// ends, where its zone (%eth0) ends, and whether it is kept. Nothing of a letter, digit,
/// underscore or colon directly before it; it must name at least one digit (so Rust's paths such
/// as `face::bad` stay) and must not run on into a letter or digit.
fn v6_at(t: &[char], i: usize) -> Option<(usize, usize, bool)> {
    if i > 0 && (word(t[i - 1]) || t[i - 1] == '_' || t[i - 1] == ':') {
        return None;
    }
    let max = t.len().min(i + 64);
    let mut j = i;
    while j < max && (t[j].is_ascii_hexdigit() || t[j] == ':' || t[j] == '.') {
        j += 1;
    }
    let run = &t[i..j];
    if !run.contains(&':') {
        return None;
    }
    for e in (2..=run.len()).rev() {
        // (An end only where a group or a number ends: not in the middle of one.)
        if e < run.len() && run[e].is_ascii_hexdigit() {
            continue;
        }
        let part = &run[..e];
        if !part.contains(&':') || !part.iter().any(|c| c.is_ascii_digit()) {
            continue;
        }
        let s: String = part.iter().collect();
        let Ok(a) = s.parse::<Ipv6Addr>() else { continue };
        let end = i + e;
        let after = t.get(end).copied();
        if after.is_some_and(|c| word(c) || c == '_') {
            return None;
        }
        let mut zone = end;
        if after == Some('%') {
            let mut k = end + 1;
            while k < t.len() && (t[k].is_ascii_alphanumeric() || "_.-".contains(t[k])) {
                k += 1;
            }
            if k > end + 1 {
                zone = k;
            }
        }
        return Some((end, zone, keep_v6(a)));
    }
    None
}

/// Every IP address in a text as <ip> (a port or a zone after it stays), counted.
pub fn mask_ips(s: &str, counts: &mut Counts) -> String {
    let t: Vec<char> = s.chars().collect();
    let mut out = String::with_capacity(s.len());
    let mut i = 0;
    while i < t.len() {
        let ch = t[i];
        if ch.is_ascii_hexdigit() || ch == ':' {
            if let Some((end, zone, keep)) = v6_at(&t, i) {
                if keep {
                    out.extend(&t[i..zone]);
                } else {
                    out.push_str("<ip>");
                    out.extend(&t[end..zone]);
                    counts.ip += 1;
                }
                i = zone;
                continue;
            }
        }
        if ch.is_ascii_digit() {
            if let Some((end, keep)) = v4_at(&t, i) {
                if keep {
                    out.extend(&t[i..end]);
                } else {
                    out.push_str("<ip>");
                    counts.ip += 1;
                }
                i = end;
                continue;
            }
        }
        out.push(ch);
        i += 1;
    }
    out
}

// ---- Files ----

/// A file to pack: its name in the zip, where it is (or its text, for one made here).
#[derive(Clone, Debug)]
pub struct Piece {
    pub name: String,
    pub from: PathBuf,
    pub text: Option<String>,
}

impl Piece {
    pub fn file(name: &str, from: &Path) -> Piece {
        Piece { name: name.to_string(), from: from.to_path_buf(), text: None }
    }
    pub fn text(name: &str, text: String) -> Piece {
        Piece { name: name.to_string(), from: PathBuf::new(), text: Some(text) }
    }
}

/// A text's last `cap` bytes, from the first whole line of them on; whether it was cut; its
/// bytes kept.
pub fn tail_text(t: &str, cap: u64) -> (String, bool, u64) {
    if (t.len() as u64) <= cap {
        return (t.to_string(), false, t.len() as u64);
    }
    let mut from = t.len() - cap as usize;
    while !t.is_char_boundary(from) {
        from += 1;
    }
    let rest = &t[from..];
    let kept = match rest.find('\n') {
        Some(n) => rest[n + 1..].to_string(),
        None => String::new(),
    };
    (kept, true, rest.len() as u64)
}

/// What became of a file in the zip.
#[derive(Clone, Debug, Default)]
pub struct Packed {
    pub name: String,
    /// Its bytes as packed (after the replacements), and its bytes as read (after the cap).
    pub bytes: u64,
    pub read: u64,
    /// Only its end was packed.
    pub cut: bool,
    pub counts: Counts,
    /// Why it could not be read ('' where it was).
    pub failed: String,
}

/// A file's last `cap` bytes, from the first whole line of them on, as text (UTF-8, or UTF-16
/// where its mark says so); whether it was cut; how many bytes were read.
pub fn read_tail(file: &Path, cap: u64) -> std::io::Result<(String, bool, u64)> {
    let mut f = std::fs::File::open(file)?;
    let len = f.metadata()?.len();
    let mut mark = [0u8; 2];
    let two = f.read(&mut mark)? == 2;
    let wide = two && ((mark == [0xFF, 0xFE]) || (mark == [0xFE, 0xFF]));
    let cut = len > cap;
    let mut skip = if cut { len - cap } else { 0 };
    if wide && skip % 2 == 1 {
        skip += 1;
    }
    f.seek(SeekFrom::Start(skip))?;
    let mut bytes = Vec::with_capacity((len - skip) as usize);
    f.take(cap.max(2)).read_to_end(&mut bytes)?;
    let read = bytes.len() as u64;
    let mut text = if wide {
        let le = mark == [0xFF, 0xFE];
        let units: Vec<u16> = bytes.chunks_exact(2).map(|c| if le { u16::from_le_bytes([c[0], c[1]]) } else { u16::from_be_bytes([c[0], c[1]]) }).collect();
        String::from_utf16_lossy(&units)
    } else {
        String::from_utf8_lossy(&bytes).into_owned()
    };
    if !cut {
        if let Some(rest) = text.strip_prefix('\u{feff}') {
            text = rest.to_string();
        }
    } else {
        // (The first line may begin in the middle: from the first whole line on.)
        text = match text.find('\n') {
            Some(n) => text[n + 1..].to_string(),
            None => String::new(),
        };
    }
    Ok((text, cut, read))
}

/// The files, system.txt and MANIFEST.txt into a zip in memory: each file at most its cap
/// (`caps`, by place; the last one for those beyond), every text through the replacements.
pub fn pack(files: &[Piece], caps: &[u64], system: &str, title: &str, made: &str, hiding: &Hiding) -> std::io::Result<(Vec<u8>, Vec<Packed>)> {
    let mut z = zip::ZipWriter::new(Cursor::new(Vec::new()));
    let opt = zip::write::SimpleFileOptions::default().compression_method(zip::CompressionMethod::Deflated);
    let mut done = Vec::new();
    for (k, f) in files.iter().enumerate() {
        let cap = caps.get(k).or(caps.last()).copied().unwrap_or(4 << 20);
        let mut said = Packed { name: f.name.clone(), ..Default::default() };
        let got = match &f.text {
            Some(t) => Ok(tail_text(t, cap)),
            None => read_tail(&f.from, cap),
        };
        let text = match got {
            Ok((text, cut, read)) => {
                said.cut = cut;
                said.read = read;
                text
            }
            Err(e) => {
                // (A log that cannot be read is said so in the list; the others still go in.)
                said.failed = e.to_string();
                done.push(said);
                continue;
            }
        };
        let made_text = hiding.text(&text, &mut said.counts);
        said.bytes = made_text.len() as u64;
        z.start_file(f.name.as_str(), opt).map_err(std::io::Error::other)?;
        z.write_all(made_text.as_bytes())?;
        done.push(said);
    }
    let mut sys = Packed { name: "system.txt".into(), ..Default::default() };
    let sys_text = hiding.text(system, &mut sys.counts);
    sys.bytes = sys_text.len() as u64;
    z.start_file("system.txt", opt).map_err(std::io::Error::other)?;
    z.write_all(sys_text.as_bytes())?;
    done.push(sys);
    let manifest = hiding.text(&manifest(title, made, &done, caps), &mut Counts::default());
    z.start_file("MANIFEST.txt", opt).map_err(std::io::Error::other)?;
    z.write_all(manifest.as_bytes())?;
    let bytes = z.finish().map_err(std::io::Error::other)?.into_inner();
    Ok((bytes, done))
}

/// MANIFEST.txt: what is in the zip, and how many replacements of each kind each file had.
fn manifest(title: &str, made: &str, files: &[Packed], caps: &[u64]) -> String {
    let mut l = vec![
        format!("{} log package", title),
        format!("Made: {}", made),
        "Replaced in every file, without regard to case: the user's folder -> $HOME; the game's folder -> <game>; the user's name -> <user>; the computer's name -> <pc> (a name only where it stands as a word of its own); every IP address -> <ip> (a port after it stays; loopback, unspecified and the hub's virtual addresses fd50:6c6d::/32 stay).".to_string(),
        "Not in it: files of the game, saves, memory dumps.".to_string(),
        String::new(),
        format!("{:<44} {:>11} {:>6} {:>6} {:>6} {:>6} {:>6}  {}", "file", "bytes", "home", "game", "user", "pc", "ip", "note"),
    ];
    for (k, f) in files.iter().enumerate() {
        let cap = caps.get(k).or(caps.last()).copied().unwrap_or(0);
        let mut note = Vec::new();
        if f.cut {
            note.push(format!("only its last {} bytes", cap));
        }
        if !f.failed.is_empty() {
            note.push(format!("not read: {}", f.failed));
        }
        let c = &f.counts;
        l.push(format!("{:<44} {:>11} {:>6} {:>6} {:>6} {:>6} {:>6}  {}", f.name, f.bytes, c.home, c.game, c.user, c.pc, c.ip, note.join("; ")));
    }
    l.push(String::new());
    l.push("MANIFEST.txt (this list) went through the same replacements and is not counted here.".to_string());
    l.join("\n") + "\n"
}

/// The result of packing within a size limit.
pub struct Capped {
    pub zip: Vec<u8>,
    /// What each file became, and the cap it was packed with.
    #[allow(dead_code)]
    pub files: Vec<Packed>,
    #[allow(dead_code)]
    pub caps: Vec<u64>,
}

/// Where the logs of the sessions before the last go in a pack, newest first.
pub const OLDER: &str = "runtime/sessions/";

/// Packed so that the zip is at most `limit` bytes: every file first at most `cap` bytes (its
/// end; the logs of older sessions, `OLDER`, each a quarter of the one before it); while the zip
/// is larger, the oldest of those that still has more than 4 KB, else the largest file, gets its
/// cap halved and all is packed again, at most `tries` times. None where it is still too large
/// then.
pub fn pack_capped(files: &[Piece], cap: u64, limit: u64, tries: u32, system: &str, title: &str, made: &str, hiding: &Hiding) -> std::io::Result<Option<Capped>> {
    let mut caps = vec![cap; files.len()];
    let mut older = 0u32;
    for (k, f) in files.iter().enumerate() {
        if f.name.starts_with(OLDER) {
            caps[k] = cap >> (2 * older.min(8));
            older += 1;
        }
    }
    for _ in 0..tries.max(1) {
        let (zip, done) = pack(files, &caps, system, title, made, hiding)?;
        if zip.len() as u64 <= limit {
            return Ok(Some(Capped { zip, files: done, caps }));
        }
        // (The oldest session's log first; else the file that took the most, by what was read of it.)
        let oldest = done.iter().take(files.len()).enumerate().filter(|(k, p)| files[*k].name.starts_with(OLDER) && p.read > 4096).map(|(k, p)| (k, p.read)).last();
        let Some((k, read)) = oldest.or_else(|| done.iter().take(files.len()).enumerate().map(|(k, p)| (k, p.read)).max_by_key(|x| x.1)) else { break };
        if read < 1024 {
            break;
        }
        caps[k] = caps[k].min(read) / 2;
    }
    Ok(None)
}

/// The newest `n` files in `dir` whose names `take` accepts, newest first.
pub fn newest(dir: &Path, n: usize, take: impl Fn(&str) -> bool) -> Vec<PathBuf> {
    let mut v: Vec<(std::time::SystemTime, PathBuf)> = Vec::new();
    if let Ok(rd) = std::fs::read_dir(dir) {
        for e in rd.flatten() {
            let name = e.file_name().to_string_lossy().into_owned();
            let Ok(m) = e.metadata() else { continue };
            if !m.is_file() || m.len() == 0 || !take(&name) {
                continue;
            }
            v.push((m.modified().unwrap_or(std::time::UNIX_EPOCH), e.path()));
        }
    }
    v.sort_by(|a, b| b.0.cmp(&a.0));
    v.into_iter().take(n).map(|x| x.1).collect()
}

/// What the computer is, as far as it matters to whoever reads the logs: the system, the
/// processor, the memory, the graphics cards and their drivers. No name of the computer or of its
/// user, no serial number, no address.
pub fn system_lines(f: &crate::pc::Facts) -> Vec<String> {
    let mut l = Vec::new();
    l.push(format!("System: {}, kernel {}{}", if f.system.is_empty() { "Linux" } else { &f.system }, f.kernel, if f.wsl { " (WSL)" } else { "" }));
    l.push(if f.cpu.is_empty() { "Processor: not read".to_string() } else { format!("Processor: {}, {} threads", f.cpu, f.cores) });
    l.push(format!("Memory: {:.1} GB", f.ram_gb));
    if f.cards.is_empty() {
        l.push("Graphics card: not read".to_string());
    }
    for c in &f.cards {
        let mut s = format!("Graphics card: {}, driver {}", c.label(), if c.driver.is_empty() { "?" } else { &c.driver });
        if !c.driver_version.is_empty() {
            s.push_str(&format!(" {}", c.driver_version));
        }
        if c.vram_mb > 0 {
            s.push_str(&format!(", {} MB", c.vram_mb));
        }
        l.push(s);
    }
    for v in &f.vulkan {
        l.push(format!("Vulkan: {}", v));
    }
    l
}

#[cfg(test)]
mod tests {
    use super::*;

    fn hiding() -> Hiding {
        Hiding::new(&Hide { home: "/home/max".into(), game: "/mnt/games/The Game".into(), user: "max".into(), pc: "box7".into() })
    }
    fn hide(s: &str) -> (String, Counts) {
        let mut c = Counts::default();
        (hiding().text(s, &mut c), c)
    }
    fn ips(s: &str) -> String {
        mask_ips(s, &mut Counts::default())
    }

    #[test]
    fn folders_and_names() {
        let (t, c) = hide("log at /home/max/.local/share/x.log, game Z:\\mnt\\games\\The Game\\title.exe by max on BOX7");
        assert_eq!(t, "log at $HOME/.local/share/x.log, game <game>\\title.exe by <user> on <pc>");
        assert_eq!(c, Counts { home: 1, game: 1, user: 1, pc: 1, ip: 0 });
        // (Wine's drive, JSON's doubled backslashes, another case.)
        assert_eq!(hide("Z:\\\\HOME\\\\Max\\\\x").0, "$HOME\\\\x");
        assert_eq!(hide("Z:\\home\\max").0, "$HOME");
        // (Not where the last part goes on, nor a name inside a longer word.)
        assert_eq!(hide("/home/maxine/a and maximal, max2, _max_").0, "/home/maxine/a and maximal, max2, _<user>_");
        assert_eq!(hide("xhome/max").0, "xhome/<user>");
        // (The game's folder lies under no rule but its own; the longer folder first.)
        let h = Hiding::new(&Hide { home: "/home/max".into(), game: "/home/max/Games/G".into(), user: String::new(), pc: String::new() });
        let mut c = Counts::default();
        assert_eq!(h.text("/home/max/Games/G/a /home/max/b", &mut c), "<game>/a $HOME/b");
        assert_eq!((c.game, c.home), (1, 1));
        // (A home of one part, a one-sign name and localhost hide nothing.)
        let h = Hiding::new(&Hide { home: "/root".into(), game: String::new(), user: "a".into(), pc: "localhost".into() });
        assert_eq!(h.text("/root a localhost", &mut Counts::default()), "/root a localhost");
        // (A short name only in a path or as a value: not in version numbers or words.)
        let h = Hiding::new(&Hide { home: String::new(), game: String::new(), user: "ab".into(), pc: "PC".into() });
        assert_eq!(
            h.text("Launcher 1.9.7 ab /home/ab/x C:\\Users\\ab\\y USER=ab LOGNAME: \"ab\" \\\\PC\\share HOSTNAME=pc pc", &mut Counts::default()),
            "Launcher 1.9.7 ab /home/<user>/x C:\\Users\\<user>\\y USER=<user> LOGNAME: \"<user>\" \\\\<pc>\\share HOSTNAME=<pc> pc"
        );
        let h = Hiding::new(&Hide { home: String::new(), game: String::new(), user: "7".into(), pc: String::new() });
        assert_eq!(h.text("Launcher 1.9.7, blake3 v1.8.7, /home/7/x", &mut Counts::default()), "Launcher 1.9.7, blake3 v1.8.7, /home/<user>/x");
        let h = Hiding::new(&Hide { home: String::new(), game: String::new(), user: "123".into(), pc: String::new() });
        assert_eq!(h.text("1.9.123 and 123 and /home/123/x", &mut Counts::default()), "1.9.123 and 123 and /home/<user>/x");
        // (Letters beyond ASCII, without regard to case.)
        let h = Hiding::new(&Hide { home: "/home/jürgen".into(), game: String::new(), user: "Jürgen".into(), pc: String::new() });
        assert_eq!(h.text("/home/JÜRGEN/x jürgen", &mut Counts::default()), "$HOME/x <user>");
    }

    #[test]
    fn ipv4() {
        assert_eq!(ips("from 203.0.113.5 and 198.51.100.7:27660."), "from <ip> and <ip>:27660.");
        assert_eq!(ips("(10.1.2.3)"), "(<ip>)");
        // (Kept: loopback and unspecified.)
        assert_eq!(ips("127.0.0.1:8080 127.5.5.5 0.0.0.0:0"), "127.0.0.1:8080 127.5.5.5 0.0.0.0:0");
        // (Versions are no addresses: glued before, a fifth part, a part over 255, a long part.)
        assert_eq!(ips("v1.2.3.4 build 10.0.26300.1 at 1.2.3.4.5 or 1.2.3.256 or 1.2.3.4567 x.1.2.3.4"), "v1.2.3.4 build 10.0.26300.1 at 1.2.3.4.5 or 1.2.3.256 or 1.2.3.4567 x.1.2.3.4");
        // (Four parts of 255 or less with nothing glued are taken for an address, but not behind a
        // version's word, unless a port follows.)
        assert_eq!(ips("at 2.0.1.3"), "at <ip>");
        assert_eq!(ips("version 2.0.1.3, driver 10.3.2.12, game build 1.0.2.1 at 0x7ffa, for build 1.0.2.1 (x), Version: 2.1.0.4, \"version\":\"1.0.2.1\""), "version 2.0.1.3, driver 10.3.2.12, game build 1.0.2.1 at 0x7ffa, for build 1.0.2.1 (x), Version: 2.1.0.4, \"version\":\"1.0.2.1\"");
        assert_eq!(ips("build 192.0.2.47:5000 server 192.0.2.48 peer 203.0.113.5 address=192.0.2.44 to (192.0.2.45) https://192.0.2.46/x"), "build <ip>:5000 server <ip> peer <ip> address=<ip> to (<ip>) https://<ip>/x");
        let mut c = Counts::default();
        mask_ips("1.1.1.1 8.8.8.8 127.0.0.1", &mut c);
        assert_eq!(c.ip, 2);
    }

    #[test]
    fn ipv6() {
        assert_eq!(ips("peer 2001:0db8:0000:0000:0000:ff00:0042:8329 up"), "peer <ip> up");
        assert_eq!(ips("peer 2001:db8::1 up"), "peer <ip> up");
        assert_eq!(ips("[2001:db8::1]:443"), "[<ip>]:443");
        assert_eq!(ips("mapped ::ffff:203.0.113.5, done"), "mapped <ip>, done");
        assert_eq!(ips("link fe80::1%eth0 there"), "link <ip>%eth0 there");
        assert_eq!(ips("ends at fe80::abcd:1."), "ends at <ip>.");
        // (Kept: loopback, unspecified, mapped loopback, the hub's virtual net.)
        assert_eq!(ips("[::1]:8080 :: ::ffff:127.0.0.1 fd50:6c6d::7 fd50:6c6d:0:1::2"), "[::1]:8080 :: ::ffff:127.0.0.1 fd50:6c6d::7 fd50:6c6d:0:1::2");
        // (But not the net beside it.)
        assert_eq!(ips("fd50:6c6e::7"), "<ip>");
        // (Times, Rust's paths, MAC addresses and words stay.)
        assert_eq!(ips("12:34:56 at 2026-12-06T10:00:00.120Z palmline::gpu face::bad aa:bb:cc:dd:ee:ff x_::1 ::1::2"), "12:34:56 at 2026-12-06T10:00:00.120Z palmline::gpu face::bad aa:bb:cc:dd:ee:ff x_::1 ::1::2");
        assert_eq!(ips("fe80::1g"), "fe80::1g");
        let mut c = Counts::default();
        mask_ips("2001:db8::1 ::1 [2001:db8::2]:1", &mut c);
        assert_eq!(c.ip, 2);
    }

    #[test]
    fn a_cut_file_keeps_its_end_from_a_whole_line() {
        let dir = std::env::temp_dir().join(format!("vl-logpack-tail-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        let f = dir.join("a.log");
        std::fs::write(&f, "first line\nsecond line\nthird\n").unwrap();
        let (t, cut, _) = read_tail(&f, 1000).unwrap();
        assert_eq!((t.as_str(), cut), ("first line\nsecond line\nthird\n", false));
        let (t, cut, read) = read_tail(&f, 15).unwrap();
        assert_eq!((t.as_str(), cut, read), ("third\n", true, 15));
        // (UTF-16 with its mark.)
        let mut wide = vec![0xFF, 0xFE];
        for u in "Zeile\nzwei\n".encode_utf16() {
            wide.extend(u.to_le_bytes());
        }
        std::fs::write(dir.join("w.log"), &wide).unwrap();
        assert_eq!(read_tail(&dir.join("w.log"), 1000).unwrap().0, "Zeile\nzwei\n");
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn packed_within_the_limit_keeps_the_end_of_the_largest() {
        let dir = std::env::temp_dir().join(format!("vl-logpack-cap-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        // (Lines that do not compress well: a counter and a hash of it, by a small generator.)
        let mut big = String::new();
        let mut x: u64 = 0x9E3779B97F4A7C15;
        for n in 0..60000 {
            x ^= x << 13;
            x ^= x >> 7;
            x ^= x << 17;
            big.push_str(&format!("line {} {:016x} from 192.0.2.{} by max\n", n, x, n % 200 + 1));
        }
        big.push_str("THE LAST LINE\n");
        std::fs::write(dir.join("big.log"), &big).unwrap();
        std::fs::write(dir.join("small.log"), "small one at /home/max/x\n").unwrap();
        let files = vec![Piece::file("runtime/big.log", &dir.join("big.log")), Piece::file("launcher/small.log", &dir.join("small.log")), Piece::file("runtime/gone.log", &dir.join("gone.log")), Piece::text("launcher/lines.txt", "said: from 2001:db8::5\n".into())];
        let h = hiding();
        let c = pack_capped(&files, 4 << 20, 300_000, 8, "System: test", "Test", "2026-12-16 10:00:00", &h).unwrap().expect("fits after halving");
        assert!(c.zip.len() <= 300_000, "{}", c.zip.len());
        assert!(c.caps[0] < 4 << 20 && c.caps[1] == 4 << 20);
        let mut z = zip::ZipArchive::new(Cursor::new(c.zip.clone())).unwrap();
        let mut names: Vec<String> = z.file_names().map(|s| s.to_string()).collect();
        names.sort();
        assert_eq!(names, ["MANIFEST.txt", "launcher/lines.txt", "launcher/small.log", "runtime/big.log", "system.txt"]);
        let mut said = String::new();
        z.by_name("launcher/lines.txt").unwrap().read_to_string(&mut said).unwrap();
        assert_eq!(said, "said: from <ip>\n");
        assert_eq!(tail_text("one\ntwo\nthree\n", 8), ("three\n".to_string(), true, 8));
        assert_eq!(tail_text("ä\nb\n", 4), ("b\n".to_string(), true, 3));
        let mut text = String::new();
        z.by_name("runtime/big.log").unwrap().read_to_string(&mut text).unwrap();
        assert!(text.ends_with("THE LAST LINE\n") && text.starts_with("line ") && !text.contains("line 0 "));
        assert!(text.contains("from <ip> by <user>") && !text.contains("192.0.2."));
        let mut m = String::new();
        z.by_name("MANIFEST.txt").unwrap().read_to_string(&mut m).unwrap();
        assert!(m.contains("runtime/big.log") && m.contains("only its last") && m.contains("runtime/gone.log") && m.contains("not read"));
        let mut s = String::new();
        z.by_name("launcher/small.log").unwrap().read_to_string(&mut s).unwrap();
        assert_eq!(s, "small one at $HOME/x\n");
        assert!(c.files[0].counts.ip > 0 && c.files[1].counts.home == 1);
        // (Too small a limit: given up.)
        assert!(pack_capped(&files, 4 << 20, 300, 3, "", "Test", "", &h).unwrap().is_none());
        // (The logs of older sessions: smaller from the start, the oldest cut first.)
        std::fs::write(dir.join("s1.log"), &big).unwrap();
        std::fs::write(dir.join("s2.log"), &big).unwrap();
        let files = vec![Piece::file("runtime/small.log", &dir.join("small.log")), Piece::file(&format!("{}s1.log", OLDER), &dir.join("s1.log")), Piece::file(&format!("{}s2.log", OLDER), &dir.join("s2.log"))];
        let c = pack_capped(&files, 4 << 20, 900_000, 16, "", "Test", "", &h).unwrap().expect("fits");
        assert!(c.caps[1] <= 4 << 20 && c.caps[2] < 1 << 20, "{:?}", c.caps);
        assert!(c.caps[2] < c.caps[1] && c.caps[0] == 4 << 20, "{:?}", c.caps);
        let _ = std::fs::remove_dir_all(&dir);
    }
}
