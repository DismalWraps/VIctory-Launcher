// palmline-start.ini: the start settings the launcher and Palmline's in-game menu (F1) share.
// The launcher writes it whole before every start, with the values it starts with (the same as
// the environment it passes), and passes its path as PALMLINE_START_SETTINGS (as Windows sees
// it, Z:\…). Palmline writes it when the player changes a value in its F1 menu, with
// `written_by = palmline` and the keys it changed under [changed]. After the game and when the
// window opens, the launcher takes those into its own settings (plan::take_switch).
//
//   [palmline-start]   format, version, written_by, written_at
//   [switches]         <the runtime's environment variable> = <its text as the variable carries it>
//   [changed]          written by the runtime only: <variable> = 1
//   [choices]          optional, the launcher's: <variable> = <a> | <b> | …
//
// Every write goes to a file beside it first and is then renamed over it. What the launcher
// does not know (keys, sections, comments) stays as it was.

use std::path::{Path, PathBuf};

pub const FILE: &str = "palmline-start.ini";
pub const VAR: &str = "PALMLINE_START_SETTINGS";
pub const HEAD: &str = "palmline-start";
pub const SWITCHES: &str = "switches";
pub const CHANGED: &str = "changed";
pub const CHOICES: &str = "choices";

/// An INI file kept as its lines, by section ('' for the lines before the first section).
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Ini {
    pub sections: Vec<(String, Vec<String>)>,
}

/// A line's key and value (`key = value`, a comment after ` ;` or ` #` taken off); None for a
/// comment, a blank line or a section's head.
pub fn pair(line: &str) -> Option<(String, String)> {
    let t = line.trim();
    if t.is_empty() || t.starts_with(';') || t.starts_with('#') || t.starts_with('[') {
        return None;
    }
    let (k, v) = t.split_once('=')?;
    let mut v = v.trim();
    for (i, ch) in v.char_indices() {
        if (ch == ';' || ch == '#') && (i == 0 || v[..i].ends_with(char::is_whitespace)) {
            v = v[..i].trim_end();
            break;
        }
    }
    let k = k.trim();
    (!k.is_empty()).then(|| (k.to_string(), v.to_string()))
}

fn same(a: &str, b: &str) -> bool {
    a.trim().eq_ignore_ascii_case(b.trim())
}

impl Ini {
    pub fn parse(text: &str) -> Ini {
        let mut ini = Ini { sections: vec![(String::new(), Vec::new())] };
        for line in text.trim_start_matches('\u{feff}').split('\n') {
            let line = line.strip_suffix('\r').unwrap_or(line);
            let t = line.trim();
            if t.starts_with('[') && t.ends_with(']') {
                ini.sections.push((t[1..t.len() - 1].trim().to_string(), Vec::new()));
            } else if let Some(s) = ini.sections.last_mut() {
                s.1.push(line.to_string());
            }
        }
        // (The last line's end is no line of its own.)
        if let Some(s) = ini.sections.last_mut() {
            if s.1.last().map(|l| l.is_empty()).unwrap_or(false) {
                s.1.pop();
            }
        }
        ini
    }
    fn section(&self, name: &str) -> Option<&Vec<String>> {
        self.sections.iter().find(|(n, _)| same(n, name)).map(|s| &s.1)
    }
    pub fn has_section(&self, name: &str) -> bool {
        self.section(name).is_some()
    }
    /// A section's keys and values, in order (a key twice: the later one).
    pub fn pairs(&self, name: &str) -> Vec<(String, String)> {
        let mut out: Vec<(String, String)> = Vec::new();
        for l in self.section(name).map(|v| v.as_slice()).unwrap_or(&[]) {
            if let Some((k, v)) = pair(l) {
                out.retain(|(a, _)| !same(a, &k));
                out.push((k, v));
            }
        }
        out
    }
    pub fn get(&self, name: &str, key: &str) -> Option<String> {
        self.pairs(name).into_iter().find(|(k, _)| same(k, key)).map(|x| x.1)
    }
    /// A key set: in its place where it is there (a second line of it removed), else at the end
    /// of its section (before the section's last blank lines), the section made where there is none.
    /// A section made at the end where there is none (a blank line before it).
    pub fn ensure(&mut self, name: &str) {
        if self.has_section(name) {
            return;
        }
        if let Some(last) = self.sections.last_mut() {
            if last.1.last().map(|l| !l.trim().is_empty()).unwrap_or(!last.0.is_empty()) {
                last.1.push(String::new());
            }
        }
        self.sections.push((name.to_string(), Vec::new()));
    }
    pub fn set(&mut self, name: &str, key: &str, value: &str) {
        let line = format!("{} = {}", key, value);
        self.ensure(name);
        let lines = &mut self.sections.iter_mut().find(|(n, _)| same(n, name)).unwrap().1;
        let mut put = false;
        lines.retain_mut(|l| {
            if pair(l).map(|(k, _)| same(&k, key)).unwrap_or(false) {
                if put {
                    return false;
                }
                *l = line.clone();
                put = true;
            }
            true
        });
        if !put {
            let mut at = lines.len();
            while at > 0 && lines[at - 1].trim().is_empty() {
                at -= 1;
            }
            lines.insert(at, line);
        }
    }
    pub fn remove(&mut self, name: &str, key: &str) {
        for (n, lines) in self.sections.iter_mut() {
            if same(n, name) {
                lines.retain(|l| !pair(l).map(|(k, _)| same(&k, key)).unwrap_or(false));
            }
        }
    }
    pub fn remove_section(&mut self, name: &str) {
        self.sections.retain(|(n, _)| !same(n, name));
    }
    pub fn text(&self) -> String {
        let mut out = String::new();
        for (i, (n, lines)) in self.sections.iter().enumerate() {
            if i > 0 || !n.is_empty() {
                out.push_str(&format!("[{}]\n", n));
            }
            for l in lines {
                out.push_str(l);
                out.push('\n');
            }
        }
        out
    }
}

/// The time as the file writes it: 2026-12-08T18:00:00Z.
pub fn utc_now() -> String {
    utc(crate::store::now_secs())
}
pub fn utc(secs: i64) -> String {
    let days = secs.div_euclid(86400);
    let s = secs.rem_euclid(86400);
    // (Days since 1970-01-01 to a date: Howard Hinnant's civil_from_days.)
    let z = days + 719468;
    let era = z.div_euclid(146097);
    let doe = z - era * 146097;
    let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let m = if mp < 10 { mp + 3 } else { mp - 9 };
    let y = yoe + era * 400 + if m <= 2 { 1 } else { 0 };
    format!("{:04}-{:02}-{:02}T{:02}:{:02}:{:02}Z", y, m, d, s / 3600, s % 3600 / 60, s % 60)
}

/// The file in the launcher's folder.
pub fn path_in(dir: &Path) -> PathBuf {
    dir.join(FILE)
}

/// What the launcher writes before a start.
pub struct Write<'a> {
    /// The switches it starts with (the runtime's names, the values as passed).
    pub switches: &'a [(String, String)],
    /// The switches it may set: those of them not set now are taken out of the file (any other
    /// key stays as it is).
    pub known: &'a [String],
    /// [choices]: a key's values as offered; the keys of `known` not here are taken out.
    pub choices: &'a [(String, String)],
    pub at: &'a str,
}

/// The file as it is to be after the launcher's write, from what it was (or nothing).
pub fn launcher_text(before: Option<&str>, w: &Write) -> String {
    let mut ini = before.map(Ini::parse).unwrap_or_default();
    // (A file without its head, or none: laid out afresh, with what it had of its own after it.)
    if !ini.has_section(HEAD) {
        let mut fresh = Ini { sections: vec![(HEAD.to_string(), Vec::new())] };
        if let Some(first) = ini.sections.first() {
            if first.0.is_empty() && first.1.iter().any(|l| !l.trim().is_empty()) {
                fresh.sections.insert(0, first.clone());
            }
        }
        fresh.sections.extend(ini.sections.into_iter().filter(|(n, _)| !n.is_empty()));
        ini = fresh;
    }
    ini.set(HEAD, "format", "palmline-start");
    ini.set(HEAD, "version", "1");
    ini.set(HEAD, "written_by", "launcher");
    ini.set(HEAD, "written_at", w.at);
    ini.ensure(SWITCHES);
    for k in w.known {
        if !w.switches.iter().any(|(a, _)| same(a, k)) {
            ini.remove(SWITCHES, k);
        }
    }
    for (k, v) in w.switches {
        ini.set(SWITCHES, k, v);
    }
    ini.remove_section(CHANGED);
    for k in w.known {
        if !w.choices.iter().any(|(a, _)| same(a, k)) {
            ini.remove(CHOICES, k);
        }
    }
    for (k, v) in w.choices {
        ini.set(CHOICES, k, v);
    }
    // (An empty [choices] the launcher made is left out.)
    if ini.pairs(CHOICES).is_empty() && ini.section(CHOICES).map(|l| l.iter().all(|x| x.trim().is_empty())).unwrap_or(false) {
        ini.remove_section(CHOICES);
    }
    ini.text()
}

/// Written before a start: beside it first, then renamed over it.
pub fn write(file: &Path, w: &Write) -> std::io::Result<()> {
    let before = std::fs::read(file).ok().map(|b| String::from_utf8_lossy(&b).into_owned());
    crate::store::write_whole(file, &launcher_text(before.as_deref(), w))
}

/// What the game changed: when the file says `written_by = palmline`, its time and each key
/// under [changed] with the value [switches] holds (None: the key is not there, the runtime's
/// own default).
#[derive(Clone, Debug, PartialEq)]
pub struct FromGame {
    /// The file's `version` (the launcher knows 1; another one is not taken).
    pub version: String,
    pub changed: Vec<(String, Option<String>)>,
}
impl FromGame {
    pub fn known_version(&self) -> bool {
        self.version.is_empty() || self.version == "1"
    }
}
pub fn from_game(text: &str) -> Option<FromGame> {
    let ini = Ini::parse(text);
    let by = ini.get(HEAD, "written_by")?;
    if !same(&by, "palmline") {
        return None;
    }
    let switches = ini.pairs(SWITCHES);
    let changed = ini
        .pairs(CHANGED)
        .into_iter()
        .filter(|(_, v)| !["0", "off", "false", "no"].iter().any(|x| same(x, v)))
        .map(|(k, _)| {
            let v = switches.iter().find(|(a, _)| same(a, &k)).map(|x| x.1.clone());
            (k, v)
        })
        .collect();
    Some(FromGame { version: ini.get(HEAD, "version").unwrap_or_default(), changed })
}
pub fn read_from_game(file: &Path) -> Option<FromGame> {
    let b = std::fs::read(file).ok()?;
    from_game(&String::from_utf8_lossy(&b))
}

/// A Linux path as the Windows program under Wine sees it (Z:\…), as victory-proton's
/// `--windows-path` gives it: made whole (links followed where the path is there), and None for
/// a path with a sign Windows cannot have in a name.
pub fn wine_path(p: &Path) -> Option<String> {
    let abs = if p.is_absolute() { p.to_path_buf() } else { std::env::current_dir().ok()?.join(p) };
    let whole = std::fs::canonicalize(&abs).unwrap_or_else(|_| {
        // (Not there: what of it is there made whole, the rest put on by its names.)
        let mut base = abs.clone();
        let mut rest: Vec<std::ffi::OsString> = Vec::new();
        while !base.exists() {
            // (The last part as it is, "." and ".." too, which file_name() does not give.)
            let last = match base.components().next_back() {
                Some(std::path::Component::Normal(n)) => Some(n.to_os_string()),
                Some(std::path::Component::ParentDir) => Some("..".into()),
                Some(std::path::Component::CurDir) => Some(".".into()),
                _ => None,
            };
            match (last, base.parent()) {
                (Some(n), Some(up)) => {
                    rest.push(n);
                    base = up.to_path_buf();
                }
                _ => break,
            }
        }
        let mut out = std::fs::canonicalize(&base).unwrap_or(base);
        for n in rest.into_iter().rev() {
            if n == ".." {
                out.pop();
            } else if n != "." {
                out.push(n);
            }
        }
        out
    });
    let s = whole.to_str()?;
    if !s.starts_with('/') || s.chars().any(|c| "\\:*?\"<>|".contains(c)) {
        return None;
    }
    Some(format!("Z:{}", s.replace('/', "\\")))
}
/// A path the Windows program wrote (Z:\…, or Z:/…) as Linux sees it; None for another drive.
pub fn linux_path(w: &str) -> Option<PathBuf> {
    let w = w.trim();
    let rest = w.strip_prefix("Z:").or_else(|| w.strip_prefix("z:"))?;
    let p = rest.replace('\\', "/");
    p.starts_with('/').then(|| PathBuf::from(p))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn kv(v: &[(&str, &str)]) -> Vec<(String, String)> {
        v.iter().map(|(a, b)| (a.to_string(), b.to_string())).collect()
    }

    #[test]
    fn written_fresh_and_read_back() {
        let sw = kv(&[("PALMLINE_FRAME_RATE", "30"), ("PALMLINE_RESOLUTION", "2560x1440"), ("PALMLINE_BVH_BUILDER", "0")]);
        let known: Vec<String> = ["PALMLINE_FRAME_RATE", "PALMLINE_RESOLUTION", "PALMLINE_BVH_BUILDER", "PALMLINE_D3D12_ADAPTER", "PALMLINE_SAFE"].iter().map(|s| s.to_string()).collect();
        let ch = kv(&[("PALMLINE_D3D12_ADAPTER", "Card One | Card Two")]);
        let t = launcher_text(None, &Write { switches: &sw, known: &known, choices: &ch, at: "2026-12-08T18:00:00Z" });
        assert_eq!(
            t,
            "[palmline-start]\nformat = palmline-start\nversion = 1\nwritten_by = launcher\nwritten_at = 2026-12-08T18:00:00Z\n\n[switches]\nPALMLINE_FRAME_RATE = 30\nPALMLINE_RESOLUTION = 2560x1440\nPALMLINE_BVH_BUILDER = 0\n\n[choices]\nPALMLINE_D3D12_ADAPTER = Card One | Card Two\n"
        );
        let ini = Ini::parse(&t);
        assert_eq!(ini.pairs(SWITCHES), sw);
        assert_eq!(ini.get(HEAD, "WRITTEN_BY").as_deref(), Some("launcher"));
        // (The launcher's own file is nothing from the game.)
        assert_eq!(from_game(&t), None);
        // (Written again with the same: the same file.)
        assert_eq!(launcher_text(Some(&t), &Write { switches: &sw, known: &known, choices: &ch, at: "2026-12-08T18:00:00Z" }), t);
        // (On disk: whole, through a file beside it.)
        let dir = std::env::temp_dir().join(format!("startfile-test-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        let f = path_in(&dir);
        write(&f, &Write { switches: &sw, known: &known, choices: &[], at: "2026-12-08T18:00:00Z" }).unwrap();
        let back = std::fs::read_to_string(&f).unwrap();
        assert_eq!(Ini::parse(&back).pairs(SWITCHES), sw);
        assert!(!back.contains("[choices]"));
        assert_eq!(std::fs::read_dir(&dir).unwrap().count(), 1, "no file beside it left");
        let _ = std::fs::remove_dir_all(&dir);
    }

    #[test]
    fn what_the_launcher_does_not_know_stays() {
        // (As the runtime may write it: CRLF, a BOM, comments, a key of its own, a section of its
        // own, [changed].)
        let game = "\u{feff}; palmline's own note\r\n[palmline-start]\r\nformat = palmline-start\r\nversion = 1\r\nwritten_by = palmline        ; or: launcher\r\nwritten_at = 2026-12-08T19:00:00Z\r\nmenu_seen = 3\r\n\r\n[switches]\r\n; the frame rate\r\nPALMLINE_FRAME_RATE = 60\r\nPALMLINE_SHARPENING = 0.4\r\nPALMLINE_SAFE = 1\r\n\r\n[changed]\r\nPALMLINE_FRAME_RATE = 1\r\nPALMLINE_SAFE = 1\r\nPALMLINE_RESOLUTION = 1\r\n\r\n[menu]\r\npage = graphics\r\n";
        let g = from_game(game).unwrap();
        assert!(g.version == "1" && g.known_version());
        assert!(!from_game(&game.replace("version = 1", "version = 2")).unwrap().known_version());
        assert_eq!(
            g.changed,
            vec![("PALMLINE_FRAME_RATE".to_string(), Some("60".to_string())), ("PALMLINE_SAFE".to_string(), Some("1".to_string())), ("PALMLINE_RESOLUTION".to_string(), None)]
        );
        let sw = kv(&[("PALMLINE_FRAME_RATE", "60"), ("PALMLINE_RESOLUTION", "1920x1080")]);
        let known: Vec<String> = ["PALMLINE_FRAME_RATE", "PALMLINE_RESOLUTION", "PALMLINE_SAFE"].iter().map(|s| s.to_string()).collect();
        let t = launcher_text(Some(game), &Write { switches: &sw, known: &known, choices: &[], at: "2026-12-08T20:00:00Z" });
        let ini = Ini::parse(&t);
        // (Its head: the launcher's now, the key of the runtime's own kept.)
        assert_eq!(ini.get(HEAD, "written_by").as_deref(), Some("launcher"));
        assert_eq!(ini.get(HEAD, "written_at").as_deref(), Some("2026-12-08T20:00:00Z"));
        assert_eq!(ini.get(HEAD, "menu_seen").as_deref(), Some("3"));
        // (The switches: the launcher's set, its own not set taken out, the unknown kept.)
        assert_eq!(ini.pairs(SWITCHES), kv(&[("PALMLINE_FRAME_RATE", "60"), ("PALMLINE_SHARPENING", "0.4"), ("PALMLINE_RESOLUTION", "1920x1080")]));
        // ([changed] gone; the section of its own and the comments kept.)
        assert!(!ini.has_section(CHANGED));
        assert_eq!(ini.get("menu", "page").as_deref(), Some("graphics"));
        assert!(t.starts_with("; palmline's own note\n[palmline-start]\n"), "{}", t);
        assert!(t.contains("; the frame rate\n"));
        assert!(!t.contains('\r') && !t.contains('\u{feff}'));
        assert_eq!(from_game(&t), None);
    }

    #[test]
    fn lines_and_times() {
        assert_eq!(pair("a = b ; note"), Some(("a".into(), "b".into())));
        assert_eq!(pair("a = Intel(R) Arc(TM) B580"), Some(("a".into(), "Intel(R) Arc(TM) B580".into())));
        assert_eq!(pair("a=b#c"), Some(("a".into(), "b#c".into())));
        assert_eq!(pair("a ="), Some(("a".into(), String::new())));
        assert_eq!(pair("; a = b"), None);
        assert_eq!(pair("[x]"), None);
        assert_eq!(utc(0), "1970-01-01T00:00:00Z");
        assert_eq!(utc(1_796_752_800), "2026-12-08T18:00:00Z");
        assert_eq!(utc(951_825_600), "2000-02-29T12:00:00Z");
        // (A file with no head: laid out afresh.)
        let t = launcher_text(Some("PALMLINE_X = 1\n"), &Write { switches: &kv(&[("PALMLINE_FRAME_RATE", "30")]), known: &[], choices: &[], at: "t" });
        assert!(t.starts_with("PALMLINE_X = 1\n[palmline-start]\n"), "{}", t);
    }

    #[test]
    fn wine_paths() {
        assert_eq!(wine_path(Path::new("/")).as_deref(), Some("Z:\\"));
        assert_eq!(wine_path(Path::new("/no-such-folder-here/a b/palmline-start.ini")).as_deref(), Some("Z:\\no-such-folder-here\\a b\\palmline-start.ini"));
        assert_eq!(wine_path(Path::new("/no-such-folder-here/x/../y")).as_deref(), Some("Z:\\no-such-folder-here\\y"));
        assert_eq!(wine_path(Path::new("/no-such-folder-here/a:b")), None);
        assert_eq!(wine_path(Path::new("/no-such-folder-here/a\\b")), None);
        // (Links followed, as realpath does.)
        let dir = std::env::temp_dir().join(format!("winepath-test-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(dir.join("real")).unwrap();
        #[cfg(unix)]
        {
            std::os::unix::fs::symlink(dir.join("real"), dir.join("link")).unwrap();
            let real = std::fs::canonicalize(dir.join("real")).unwrap();
            assert_eq!(wine_path(&dir.join("link").join(FILE)), Some(format!("Z:{}", real.join(FILE).display().to_string().replace('/', "\\"))));
        }
        let _ = std::fs::remove_dir_all(&dir);
        assert_eq!(linux_path("Z:\\home\\a b\\dlss"), Some(PathBuf::from("/home/a b/dlss")));
        assert_eq!(linux_path("z:/opt/dlss"), Some(PathBuf::from("/opt/dlss")));
        assert_eq!(linux_path("C:\\dlss"), None);
    }
}
