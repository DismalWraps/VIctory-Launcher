// The Mods tab's logic (the Windows launcher's launcher-mods.ps1): the mods of a Palmline
// package listed, switched on and off, installed from a zip or a folder, and the nine hotkey slots
// of the in-game mod menu. The window is in mods_ui.rs; nothing here needs it.
//
// What is listed is what `palmline.exe mods list --json` says (docs/modding.md of Palmline): the
// program is asked through the runner (`victory-proton --ask-mods`, as it is asked for its commands
// and its list of controls). Where it cannot be asked (no runner, the program without the command),
// the mods folder and the manifests are read directly with the same rules as far as they can be
// read without the program (`read_direct`: no licence list, no DLL look); the window says so.
//
// What is written, and where: the package's mods folder (<package>/mods/, beside palmline.exe, or
// above bin/ where the program is in one) and nothing else: mods moved into or out of
// mods/.disabled/, installed mods, hotkeys.toml, legacy-confirmed.toml, quarantine.toml (an entry
// taken out), and mods/.install/ (where a zip or a folder is unpacked and looked at before it is
// kept; emptied again). Not the game's folder, not the prefix's own mods folder.
//   - enable/disable: the folder or file is moved into mods/.disabled/ or back; never over another.
//   - a legacy .dll/.asi (no manifest, source unknown) is loaded only after a confirmation that is
//     one block in legacy-confirmed.toml: the file's name and its SHA-256.
//   - a mod in quarantine is let out by taking its entry out of quarantine.toml.
//   - install: a zip's entries are refused whole if one has "..", an absolute path or a drive
//     letter; the zip or folder is put in mods/.install/, each mod in it is checked, and what will
//     be written where is shown before anything is kept. A bare .dll/.asi is installed as a legacy
//     file. An existing mod is never overwritten without a question; the old one is moved into
//     mods/.disabled/, not deleted.
//   - `merge_folder`: an update or a new ready-made version that brings its own mods/ keeps the
//     player's mods, .disabled/, hotkeys.toml, order.toml, quarantine.toml, legacy-confirmed.toml
//     and each mod's settings.toml and store/, and does not bring back a bundled mod the player
//     removed (.bundled.txt).

use crate::store;
use serde_json::Value;
use std::collections::BTreeMap;
use std::fs;
use std::path::{Path, PathBuf};

// ---- The package and its mods folder ----
#[derive(Clone, Debug, PartialEq)]
pub struct Target {
    pub exe: PathBuf,
    pub pkg: PathBuf,
    pub mods: PathBuf,
}

/// The package a Palmline program belongs to and its mods folder: `exe` is a palmline.exe, in the
/// package's folder or in a bin/ below it. None for any other program.
pub fn target_of(exe: &Path) -> Option<Target> {
    let leaf = exe.file_name()?.to_string_lossy().to_lowercase();
    if leaf != "palmline.exe" {
        return None;
    }
    let dir = exe.parent()?;
    let pkg = match (dir.file_name(), dir.parent()) {
        (Some(n), Some(up)) if n == "bin" && !up.as_os_str().is_empty() => up,
        _ => dir,
    };
    Some(Target { exe: exe.to_path_buf(), pkg: pkg.to_path_buf(), mods: pkg.join("mods") })
}

/// The package inside a folder just unpacked or in place: the folder itself where palmline.exe is
/// in it (or in its bin/), else its one subfolder that has it, else the folder.
pub fn package_root(dir: &Path) -> PathBuf {
    let has = |d: &Path| d.join("palmline.exe").is_file() || d.join("bin/palmline.exe").is_file();
    if has(dir) {
        return dir.to_path_buf();
    }
    let subs: Vec<PathBuf> = fs::read_dir(dir).map(|rd| rd.flatten().map(|e| e.path()).filter(|p| p.is_dir() && has(p)).collect()).unwrap_or_default();
    if subs.len() == 1 {
        return subs[0].clone();
    }
    dir.to_path_buf()
}

fn inside(path: &Path, folder: &Path) -> bool {
    let a = lexical(path);
    let b = lexical(folder);
    a != b && a.starts_with(&b)
}
/// A path with `.` and `..` worked out by its text (the files need not be there).
fn lexical(p: &Path) -> PathBuf {
    let mut out = PathBuf::new();
    for c in p.components() {
        match c {
            std::path::Component::ParentDir => {
                out.pop();
            }
            std::path::Component::CurDir => {}
            o => out.push(o.as_os_str()),
        }
    }
    out
}

// ---- What the runtime says ----
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Problem {
    pub code: String,
    pub severity: String,
    pub message: String,
}
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Manifest {
    pub name: String,
    pub version: String,
    pub authors: Vec<String>,
    pub license: String,
    pub actions: Vec<(String, String)>,
}
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Mod {
    pub id: String,
    pub kind: String,
    pub state: String,
    pub folder: String,
    pub folder_role: String,
    pub path: PathBuf,
    pub sha256: String,
    pub source_known: bool,
    pub host: String,
    pub conflicts_with: String,
    pub missing: String,
    pub cycle: Vec<String>,
    pub manifest: Option<Manifest>,
    pub problems: Vec<Problem>,
    /// In the package's own mods folder (the launcher may change it).
    pub managed: bool,
}
impl Mod {
    pub fn name(&self) -> String {
        self.manifest.as_ref().map(|m| m.name.clone()).filter(|n| !n.is_empty()).unwrap_or_else(|| self.id.clone())
    }
}
#[derive(Clone, Debug, Default)]
pub struct Listing {
    pub sdk_mods_run: bool,
    pub no_mods: bool,
    pub mods: Vec<Mod>,
    pub outside: Vec<Mod>,
    /// The first folder Palmline looks in (where it reads hotkeys.toml from).
    pub first: String,
    /// Read from the files directly, not by the program.
    pub direct: bool,
}

/// A path the program wrote (Z:\... as Wine shows the file system, or one relative to the
/// package) as Linux sees it.
pub fn linux_of(p: &str, pkg: &Path) -> PathBuf {
    if let Some(l) = crate::startfile::linux_path(p) {
        return l;
    }
    let rel = p.replace('\\', "/");
    if rel.starts_with('/') {
        return PathBuf::from(rel);
    }
    pkg.join(rel.trim_start_matches("./"))
}

/// The JSON a command printed (from its first brace to its last), or None.
pub fn json_of(text: &str) -> Option<Value> {
    let a = text.find('{')?;
    let b = text.rfind('}')?;
    if b < a {
        return None;
    }
    serde_json::from_str(&text[a..=b]).ok()
}

fn sv(v: &Value, k: &str) -> String {
    v.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string()
}
fn strings(v: &Value, k: &str) -> Vec<String> {
    v.get(k).and_then(|x| x.as_array()).map(|a| a.iter().filter_map(|s| s.as_str().map(|s| s.to_string())).collect()).unwrap_or_default()
}

pub fn mod_of(v: &Value, pkg: &Path, managed: bool) -> Mod {
    let manifest = v.get("manifest").filter(|m| m.is_object()).map(|m| Manifest {
        name: sv(m, "name"),
        version: sv(m, "version"),
        authors: strings(m, "authors"),
        license: sv(m, "license"),
        actions: m.get("actions").and_then(|a| a.as_array()).map(|a| a.iter().map(|x| (sv(x, "id"), sv(x, "label"))).filter(|(i, _)| !i.is_empty()).collect()).unwrap_or_default(),
    });
    Mod {
        id: sv(v, "id"),
        kind: sv(v, "kind"),
        state: sv(v, "state"),
        folder: sv(v, "folder"),
        folder_role: sv(v, "folder_role"),
        path: linux_of(&sv(v, "path"), pkg),
        sha256: sv(v, "sha256").to_lowercase(),
        source_known: v.get("source_known").and_then(|x| x.as_bool()).unwrap_or(false),
        host: sv(v, "host"),
        conflicts_with: sv(v, "conflicts_with"),
        missing: sv(v, "missing"),
        cycle: strings(v, "cycle"),
        manifest,
        problems: v
            .get("problems")
            .and_then(|a| a.as_array())
            .map(|a| a.iter().map(|p| Problem { code: sv(p, "code"), severity: sv(p, "severity"), message: sv(p, "message") }).collect())
            .unwrap_or_default(),
        managed,
    }
}

/// The two answers of `mods list --json`: with `--dir` (the package's own folder) and without
/// (every folder it loads from; of that the mods of other folders are shown for information).
pub fn listing_of(own: &Value, all: Option<&Value>, t: &Target) -> Listing {
    let mine = lexical(&t.mods);
    let mods: Vec<Mod> = own.get("mods").and_then(|a| a.as_array()).map(|a| a.iter().map(|m| mod_of(m, &t.pkg, true)).collect()).unwrap_or_default();
    let mut l = Listing {
        sdk_mods_run: own.get("sdk_mods_run").and_then(|x| x.as_bool()).unwrap_or(false),
        no_mods: own.get("no_mods").and_then(|x| x.as_bool()).unwrap_or(false),
        mods,
        ..Default::default()
    };
    if let Some(d2) = all {
        if let Some(f) = d2.get("folders").and_then(|a| a.as_array()).and_then(|a| a.first()) {
            l.first = sv(f, "path");
        }
        for m in d2.get("mods").and_then(|a| a.as_array()).into_iter().flatten() {
            let md = mod_of(m, &t.pkg, false);
            if md.folder.is_empty() {
                continue;
            }
            if linux_of(&md.folder, &t.pkg) != mine && !inside(&md.path, &t.mods) {
                l.outside.push(md);
            }
        }
    }
    l
}

// ---- Reading the folder directly ----
/// The manifest's words as far as the launcher reads them: `[mod]` keys, `[actions]`, as
/// "table.key" => text, and string lists.
#[derive(Default, Debug)]
pub struct Toml {
    pub keys: BTreeMap<String, String>,
    pub lists: BTreeMap<String, Vec<String>>,
}
fn unquote(s: &str) -> Option<String> {
    let s = s.trim();
    let inner = s.strip_prefix('"')?;
    let mut out = String::new();
    let mut chars = inner.chars();
    while let Some(c) = chars.next() {
        match c {
            '\\' => match chars.next()? {
                'n' => out.push('\n'),
                't' => out.push('\t'),
                o => out.push(o),
            },
            '"' => return Some(out),
            o => out.push(o),
        }
    }
    None
}
/// A small reader of TOML: tables, `key = "text"`, `key = ["a", "b"]` (also over several lines),
/// numbers and booleans as text. Enough for mod.toml; anything it cannot read is an error.
pub fn read_toml(text: &str) -> Result<Toml, String> {
    let mut t = Toml::default();
    let mut table = String::new();
    let mut open: Option<(String, String)> = None;
    for (n, raw) in text.lines().enumerate() {
        let mut line = raw.trim().to_string();
        if let Some((key, mut acc)) = open.take() {
            acc.push(' ');
            acc.push_str(&strip_comment(&line));
            if acc.contains(']') {
                t.lists.insert(key, quoted_all(&acc));
            } else {
                open = Some((key, acc));
            }
            continue;
        }
        line = strip_comment(&line);
        if line.is_empty() {
            continue;
        }
        if line.starts_with("[[") && line.ends_with("]]") {
            table = line[2..line.len() - 2].trim().to_string();
            continue;
        }
        if line.starts_with('[') && line.ends_with(']') {
            table = line[1..line.len() - 1].trim().to_string();
            continue;
        }
        let Some((k, v)) = line.split_once('=') else { return Err(format!("line {}", n + 1)) };
        let k = k.trim().trim_matches('"').to_string();
        let v = v.trim();
        let key = if table.is_empty() { k } else { format!("{}.{}", table, k) };
        if v.starts_with('[') {
            if v.contains(']') {
                t.lists.insert(key, quoted_all(v));
            } else {
                open = Some((key, v.to_string()));
            }
        } else if v.starts_with('"') {
            let s = unquote(v).ok_or_else(|| format!("line {}", n + 1))?;
            t.keys.insert(key, s);
        } else if v.is_empty() {
            return Err(format!("line {}", n + 1));
        } else {
            t.keys.insert(key, v.to_string());
        }
    }
    Ok(t)
}
fn strip_comment(l: &str) -> String {
    let mut in_str = false;
    let mut esc = false;
    for (i, ch) in l.char_indices() {
        if in_str {
            if esc {
                esc = false;
            } else if ch == '\\' {
                esc = true;
            } else if ch == '"' {
                in_str = false;
            }
        } else if ch == '"' {
            in_str = true;
        } else if ch == '#' {
            return l[..i].trim().to_string();
        }
    }
    l.trim().to_string()
}
fn quoted_all(s: &str) -> Vec<String> {
    let mut out = Vec::new();
    let mut chars = s.chars();
    while let Some(c) = chars.next() {
        if c != '"' {
            continue;
        }
        let mut cur = String::new();
        while let Some(d) = chars.next() {
            match d {
                '\\' => {
                    if let Some(e) = chars.next() {
                        cur.push(match e {
                            'n' => '\n',
                            't' => '\t',
                            o => o,
                        });
                    }
                }
                '"' => break,
                o => cur.push(o),
            }
        }
        out.push(cur);
    }
    out
}

pub fn problem(code: &str, severity: &str) -> Problem {
    Problem { code: code.into(), severity: severity.into(), message: String::new() }
}

/// An SDK mod's folder judged by its files alone: the manifest's fields, the id against the
/// folder, the licence named, the source there. (What the program also does and this does not: the
/// list of licences, the entry DLL's export, the ABI, the pinned files.)
pub fn check_direct(dir: &Path) -> Mod {
    let folder_name = dir.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
    let mut m = Mod { id: folder_name.clone(), kind: "unknown".into(), path: dir.to_path_buf(), ..Default::default() };
    let text = match fs::read(dir.join("mod.toml")) {
        Ok(b) if b.len() <= 65536 => String::from_utf8_lossy(&b).into_owned(),
        Ok(_) => {
            m.state = "refused".into();
            m.problems.push(problem("manifest-field", "error"));
            return m;
        }
        Err(_) => {
            m.state = "refused".into();
            m.problems.push(problem("manifest-unreadable", "error"));
            return m;
        }
    };
    let Ok(t) = read_toml(&text) else {
        m.state = "refused".into();
        m.problems.push(problem("manifest-syntax", "error"));
        return m;
    };
    let g = |k: &str| t.keys.get(&format!("mod.{}", k)).cloned().unwrap_or_default();
    let (id, name, version, license, entry) = (g("id"), g("name"), g("version"), g("license"), g("entry"));
    let kind = if g("kind").is_empty() { "native".to_string() } else { g("kind") };
    let mut errs = Vec::new();
    if !valid_id(&id) || name.is_empty() || version.is_empty() || (kind == "native" && entry.is_empty()) {
        errs.push("manifest-field");
    }
    if valid_id(&id) && id != folder_name {
        errs.push("id-not-folder");
    }
    if license.is_empty() {
        errs.push("license-missing");
    }
    let src_url = g("source");
    let in_folder = ["src", "source"].iter().any(|d| fs::read_dir(dir.join(d)).map(|mut r| r.next().is_some()).unwrap_or(false)) || dir.join("source.zip").is_file();
    if src_url.is_empty() && !in_folder {
        errs.push("source-missing");
    } else if !src_url.is_empty() && !(src_url.starts_with("https://") || src_url.starts_with("http://")) {
        errs.push("source-url-invalid");
    }
    if kind == "lua" {
        errs.push("kind-not-supported-yet");
    }
    if !entry.is_empty() && !dir.join(&entry).is_file() {
        errs.push("entry-not-found");
    }
    m.id = if id.is_empty() { folder_name } else { id };
    m.kind = if kind == "native" || kind == "lua" { kind } else { "unknown".into() };
    m.source_known = !src_url.is_empty() || in_folder;
    m.manifest = Some(Manifest {
        name,
        version,
        authors: t.lists.get("mod.authors").cloned().unwrap_or_default(),
        license,
        actions: t.keys.iter().filter_map(|(k, v)| k.strip_prefix("actions.").map(|a| (a.to_string(), v.clone()))).collect(),
    });
    if !entry.is_empty() {
        if let Ok(h) = store::sha256_file(&dir.join(&entry)) {
            m.sha256 = h;
        }
    }
    m.state = if errs.is_empty() { "ready".into() } else { "refused".into() };
    m.problems = errs.into_iter().map(|c| problem(c, "error")).collect();
    m
}

pub fn valid_id(id: &str) -> bool {
    if id.is_empty() || id.len() > 64 {
        return false;
    }
    id.split('-').all(|w| !w.is_empty() && w.chars().all(|c| c.is_ascii_lowercase() || c.is_ascii_digit()))
}

/// The package's mods folder read without the program: SDK mods, legacy files, what lies in
/// .disabled/, quarantine.toml and legacy-confirmed.toml applied.
pub fn read_direct(t: &Target) -> Listing {
    let mut l = Listing { direct: true, first: t.mods.display().to_string(), ..Default::default() };
    let quarantined: Vec<(String, String)> = split_blocks(&read_text(&t.mods.join("quarantine.toml")), "quarantined").1.iter().map(|b| (block_value(b, "id").unwrap_or_default(), block_value(b, "sha256").unwrap_or_default())).collect();
    let confirmed: Vec<String> = split_blocks(&read_text(&t.mods.join("legacy-confirmed.toml")), "confirmed").1.iter().filter_map(|b| block_value(b, "sha256")).map(|s| s.to_lowercase()).collect();
    let mut scan = |dir: &Path, disabled: bool| {
        let mut names: Vec<_> = fs::read_dir(dir).map(|rd| rd.flatten().collect::<Vec<_>>()).unwrap_or_default();
        names.sort_by_key(|e| e.file_name().to_string_lossy().to_lowercase());
        for e in names {
            let name = e.file_name().to_string_lossy().into_owned();
            if name.starts_with('.') {
                continue;
            }
            let p = e.path();
            let low = name.to_lowercase();
            let mut m;
            if p.is_dir() {
                if !p.join("mod.toml").is_file() {
                    continue;
                }
                m = check_direct(&p);
                if quarantined.iter().any(|(id, _)| *id == m.id) && m.state == "ready" {
                    m.state = "quarantined".into();
                    m.problems.push(problem("quarantined", "error"));
                }
            } else if p.is_file() && (low.ends_with(".dll") || low.ends_with(".asi")) {
                let sha = store::sha256_file(&p).unwrap_or_default();
                m = Mod { id: name.clone(), kind: if low.ends_with(".asi") { "legacy-asi".into() } else { "legacy-dll".into() }, path: p.clone(), sha256: sha.clone(), ..Default::default() };
                if confirmed.contains(&sha) {
                    m.state = "ready".into();
                } else {
                    m.state = "needs-confirmation".into();
                    m.problems.push(problem("legacy-not-confirmed", "error"));
                }
            } else {
                continue;
            }
            if disabled {
                m.state = "disabled".into();
            }
            m.folder = dir.display().to_string();
            m.folder_role = "package".into();
            m.managed = true;
            if l.mods.iter().any(|o| o.id == m.id && o.state != "disabled" && !disabled) {
                m.state = "duplicate".into();
            }
            l.mods.push(m);
        }
    };
    scan(&t.mods, false);
    scan(&t.mods.join(".disabled"), true);
    l
}

// ---- Files the launcher writes in the mods folder ----
pub fn read_text(file: &Path) -> String {
    fs::read(file).map(|b| String::from_utf8_lossy(&b).into_owned()).unwrap_or_default()
}
/// A text cut at the lines `[[name]]`: what is before the first, and each block with its line.
pub fn split_blocks(text: &str, name: &str) -> (String, Vec<String>) {
    let want = format!("[[{}]]", name);
    let mut head = String::new();
    let mut blocks: Vec<String> = Vec::new();
    let mut current: Option<String> = None;
    for line in text.lines() {
        if line.trim() == want {
            if let Some(c) = current.take() {
                blocks.push(c.trim_end().to_string());
            }
            current = Some(line.to_string());
        } else if let Some(c) = current.as_mut() {
            c.push('\n');
            c.push_str(line);
        } else {
            head.push_str(line);
            head.push('\n');
        }
    }
    if let Some(c) = current {
        blocks.push(c.trim_end().to_string());
    }
    (head, blocks)
}
pub fn block_value(block: &str, key: &str) -> Option<String> {
    for line in block.lines() {
        let l = line.trim_start();
        if let Some(rest) = l.strip_prefix(key) {
            let rest = rest.trim_start();
            if let Some(v) = rest.strip_prefix('=') {
                if let Some(s) = unquote(v.trim_start()) {
                    return Some(s);
                }
            }
        }
    }
    None
}
fn toml_str(s: &str) -> String {
    format!("\"{}\"", s.replace('\\', "\\\\").replace('"', "\\\""))
}

/// The player's confirmation of a legacy file: one block, replacing a block for the same file or hash.
pub fn add_confirmation(mods: &Path, name: &str, sha: &str) -> std::io::Result<()> {
    let file = mods.join("legacy-confirmed.toml");
    let (mut head, blocks) = split_blocks(&read_text(&file), "confirmed");
    if head.trim().is_empty() {
        head = "# Written by the Palmline launcher.\nformat = 1\n".into();
    }
    let keep: Vec<&String> = blocks.iter().filter(|b| block_value(b, "sha256").as_deref() != Some(sha) && block_value(b, "file").as_deref() != Some(name)).collect();
    let mine = format!("[[confirmed]]\nfile = {}\nsha256 = \"{}\"", toml_str(name), sha);
    let mut text = format!("{}\n", head.trim_end());
    for b in keep.into_iter().chain(std::iter::once(&mine)) {
        text.push_str(&format!("\n{}\n", b));
    }
    store::write_whole(&file, &text)
}
/// The entry of a mod taken out of quarantine.toml: whether there was one. The file goes where
/// none is left.
pub fn remove_quarantine(mods: &Path, id: &str) -> bool {
    let file = mods.join("quarantine.toml");
    let text = read_text(&file);
    if text.is_empty() {
        return false;
    }
    let (head, blocks) = split_blocks(&text, "quarantined");
    let keep: Vec<&String> = blocks.iter().filter(|b| block_value(b, "id").as_deref() != Some(id)).collect();
    if keep.len() == blocks.len() {
        return false;
    }
    if keep.is_empty() {
        return fs::remove_file(&file).is_ok();
    }
    let mut out = format!("{}\n", head.trim_end());
    for b in keep {
        out.push_str(&format!("\n{}\n", b));
    }
    store::write_whole(&file, &out).is_ok()
}
/// What Palmline wrote for a mod in quarantine: its reason ('' where none).
pub fn quarantine_reason(mods: &Path, id: &str) -> String {
    let (_, blocks) = split_blocks(&read_text(&mods.join("quarantine.toml")), "quarantined");
    blocks.iter().find(|b| block_value(b, "id").as_deref() == Some(id)).and_then(|b| block_value(b, "reason")).unwrap_or_default()
}

// ---- Switching a mod on and off ----
#[derive(Clone, Debug, PartialEq)]
pub struct Moved {
    pub ok: bool,
    /// disabled | enabled | exists | outside | gone | failed
    pub code: &'static str,
    pub why: String,
    pub name: String,
}
/// A mod's folder or file moved into mods/.disabled/ or back. Never over another thing.
pub fn set_enabled(mods: &Path, path: &Path, enable: bool) -> Moved {
    let name = path.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
    let mut res = Moved { ok: false, code: "failed", why: String::new(), name: name.clone() };
    let off = mods.join(".disabled");
    let in_folder = if enable { off.clone() } else { mods.to_path_buf() };
    if path.parent().map(lexical) != Some(lexical(&in_folder)) || name.starts_with('.') || name.is_empty() {
        res.code = "outside";
        return res;
    }
    let Ok(meta) = fs::symlink_metadata(path) else {
        res.code = "gone";
        return res;
    };
    let to = if enable { mods.join(&name) } else { off.join(&name) };
    if fs::symlink_metadata(&to).is_ok() {
        res.code = "exists";
        return res;
    }
    let r = (|| -> std::io::Result<()> {
        if !enable {
            fs::create_dir_all(&off)?;
        }
        let _ = meta;
        fs::rename(path, &to)
    })();
    match r {
        Ok(()) => {
            res.ok = true;
            res.code = if enable { "enabled" } else { "disabled" };
        }
        Err(e) => res.why = e.to_string(),
    }
    res
}
#[derive(Clone, Debug, PartialEq)]
pub struct Confirmed {
    pub ok: bool,
    /// confirmed | changed | gone | outside | failed
    pub code: &'static str,
    pub sha: String,
    pub why: String,
}
/// A legacy file confirmed: its SHA-256 as it is now, which must be the one the list showed.
pub fn confirm_legacy(mods: &Path, path: &Path, listed: &str) -> Confirmed {
    let mut res = Confirmed { ok: false, code: "failed", sha: String::new(), why: String::new() };
    if !path.is_file() {
        res.code = "gone";
        return res;
    }
    if path.parent().map(lexical) != Some(lexical(mods)) {
        res.code = "outside";
        return res;
    }
    match store::sha256_file(path) {
        Ok(sha) => {
            res.sha = sha.clone();
            if !listed.is_empty() && sha != listed.to_lowercase() {
                res.code = "changed";
                return res;
            }
            let name = path.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
            match add_confirmation(mods, &name, &sha) {
                Ok(()) => {
                    res.ok = true;
                    res.code = "confirmed";
                }
                Err(e) => res.why = e.to_string(),
            }
        }
        Err(e) => res.why = e.to_string(),
    }
    res
}

// ---- Installing ----
/// Whether a zip entry's name stays inside the folder it is unpacked into.
pub fn entry_name_ok(name: &str) -> bool {
    let n = name.replace('\\', "/");
    if n.is_empty() || n.starts_with('/') || n.contains(':') {
        return false;
    }
    if n.chars().any(|c| "<>\"|?*".contains(c) || (c as u32) < 0x20) {
        return false;
    }
    !n.split('/').any(|p| p == "..")
}
#[derive(Clone, Debug, PartialEq)]
pub enum Why {
    Kind(String),
    ZipPath(String),
    ZipBig(String),
    ZipBad(String),
    Link(String),
    None,
    NoDir(String),
    Check(String),
}
impl Why {
    pub fn key(&self) -> &'static str {
        match self {
            Why::Kind(_) => "modInstallWhy_kind",
            Why::ZipPath(_) => "modInstallWhy_zipPath",
            Why::ZipBig(_) => "modInstallWhy_zipBig",
            Why::ZipBad(_) => "modInstallWhy_zipBad",
            Why::Link(_) => "modInstallWhy_link",
            Why::None => "modInstallWhy_none",
            Why::NoDir(_) => "modInstallWhy_nodir",
            Why::Check(_) => "modInstallWhy_check",
        }
    }
    pub fn detail(&self) -> String {
        match self {
            Why::Kind(s) | Why::ZipPath(s) | Why::ZipBig(s) | Why::ZipBad(s) | Why::Link(s) | Why::NoDir(s) | Why::Check(s) => s.clone(),
            Why::None => String::new(),
        }
    }
}
/// Unpacks a zip into `dest` (made new): every entry's name is looked at first, and one that
/// leaves the folder refuses the whole zip. Nothing is written then.
pub fn expand_zip(zip_file: &Path, dest: &Path, most_bytes: u64, most_entries: usize) -> Result<(), Why> {
    let f = fs::File::open(zip_file).map_err(|e| Why::ZipBad(e.to_string()))?;
    let mut z = zip::ZipArchive::new(f).map_err(|e| Why::ZipBad(e.to_string()))?;
    if z.len() > most_entries {
        return Err(Why::ZipBig(z.len().to_string()));
    }
    let mut total = 0u64;
    for i in 0..z.len() {
        let e = z.by_index_raw(i).map_err(|e| Why::ZipBad(e.to_string()))?;
        if !entry_name_ok(e.name()) || e.enclosed_name().is_none() {
            return Err(Why::ZipPath(e.name().to_string()));
        }
        // (A link in a zip: the mode's file type bits.)
        if e.unix_mode().map(|m| m & 0o170000 == 0o120000).unwrap_or(false) {
            return Err(Why::Link(e.name().to_string()));
        }
        total += e.size();
        if total > most_bytes {
            return Err(Why::ZipBig(format!("{} MB", total >> 20)));
        }
    }
    fs::create_dir_all(dest).map_err(|e| Why::ZipBad(e.to_string()))?;
    for i in 0..z.len() {
        let mut e = z.by_index(i).map_err(|e| Why::ZipBad(e.to_string()))?;
        let rel = e.enclosed_name().ok_or_else(|| Why::ZipPath(e.name().to_string()))?;
        let target = dest.join(&rel);
        if !target.starts_with(dest) {
            return Err(Why::ZipPath(e.name().to_string()));
        }
        if e.is_dir() {
            fs::create_dir_all(&target).map_err(|x| Why::ZipBad(x.to_string()))?;
            continue;
        }
        if let Some(p) = target.parent() {
            fs::create_dir_all(p).map_err(|x| Why::ZipBad(x.to_string()))?;
        }
        let mut out = fs::File::create(&target).map_err(|x| Why::ZipBad(x.to_string()))?;
        std::io::copy(&mut e, &mut out).map_err(|x| Why::ZipBad(x.to_string()))?;
    }
    Ok(())
}
/// The first link (symbolic link) under a folder, or None.
pub fn find_link(folder: &Path) -> Option<PathBuf> {
    for e in fs::read_dir(folder).ok()?.flatten() {
        let Ok(ft) = e.file_type() else { continue };
        if ft.is_symlink() {
            return Some(e.path());
        }
        if ft.is_dir() {
            if let Some(l) = find_link(&e.path()) {
                return Some(l);
            }
        }
    }
    None
}
#[derive(Clone, Debug, PartialEq)]
pub enum Cand {
    Sdk(PathBuf),
    Legacy(PathBuf),
}
/// The mods in a folder: a folder with mod.toml (the folder itself, or one or two levels below
/// it) is an SDK mod; where there is none, the .dll/.asi files at its top are legacy files.
pub fn find_candidates(root: &Path) -> Vec<Cand> {
    if root.join("mod.toml").is_file() {
        return vec![Cand::Sdk(root.to_path_buf())];
    }
    let subdirs = |d: &Path| -> Vec<PathBuf> {
        let mut v: Vec<PathBuf> = fs::read_dir(d).map(|rd| rd.flatten().map(|e| e.path()).filter(|p| p.is_dir() && !p.file_name().map(|n| n.to_string_lossy().starts_with('.')).unwrap_or(true)).collect()).unwrap_or_default();
        v.sort();
        v
    };
    let mut found = Vec::new();
    for d in subdirs(root) {
        if d.join("mod.toml").is_file() {
            found.push(Cand::Sdk(d));
            continue;
        }
        for d2 in subdirs(&d) {
            if d2.join("mod.toml").is_file() {
                found.push(Cand::Sdk(d2));
            }
        }
    }
    if found.is_empty() {
        let mut files: Vec<PathBuf> = fs::read_dir(root)
            .map(|rd| {
                rd.flatten()
                    .map(|e| e.path())
                    .filter(|p| p.is_file() && p.extension().map(|x| ["dll", "asi"].contains(&x.to_string_lossy().to_lowercase().as_str())).unwrap_or(false))
                    .collect()
            })
            .unwrap_or_default();
        files.sort();
        found.extend(files.into_iter().map(Cand::Legacy));
    }
    found
}
fn tree_size(folder: &Path) -> (u64, u64) {
    let (n, b, _) = store::folder_info(folder);
    (n, b)
}

#[derive(Clone, Debug, PartialEq)]
pub struct Item {
    pub legacy: bool,
    pub id: String,
    pub name: String,
    pub version: String,
    pub from: PathBuf,
    pub target: PathBuf,
    pub replaces: Vec<PathBuf>,
    pub accepted: bool,
    pub state: String,
    pub problems: Vec<Problem>,
    pub files: u64,
    pub bytes: u64,
}
#[derive(Clone, Debug, PartialEq)]
pub struct Plan {
    pub source: PathBuf,
    pub staging: PathBuf,
    pub items: Vec<Item>,
}

/// What an install of `source` (a .zip, a folder, or a .dll/.asi) would do, with nothing kept yet:
/// it is put in mods/.install/<stamp>/ and each SDK mod in it is run through `check` (the
/// program's `mods check`, or the direct reader). On a refusal the staging is removed again.
pub fn build_plan(mods: &Path, source: &Path, stamp: &str, check: &dyn Fn(&Path) -> Result<Mod, String>) -> Result<Plan, Why> {
    let is_dir = source.is_dir();
    let is_file = source.is_file();
    let ext = source.extension().map(|e| e.to_string_lossy().to_lowercase()).unwrap_or_default();
    if !is_dir && !(is_file && ["zip", "dll", "asi"].contains(&ext.as_str())) {
        return Err(Why::Kind(source.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default()));
    }
    let stage = mods.join(".install").join(stamp);
    fs::create_dir_all(&stage).map_err(|e| Why::NoDir(e.to_string()))?;
    let result = (|| -> Result<Plan, Why> {
        let root;
        if is_dir {
            if let Some(l) = find_link(source) {
                return Err(Why::Link(l.display().to_string()));
            }
            root = source.to_path_buf();
        } else if ext == "zip" {
            root = stage.join("zip");
            expand_zip(source, &root, 1 << 30, 20000)?;
            if let Some(l) = find_link(&root) {
                return Err(Why::Link(l.display().to_string()));
            }
        } else {
            root = stage.join("file");
            fs::create_dir_all(&root).map_err(|e| Why::NoDir(e.to_string()))?;
            fs::copy(source, root.join(source.file_name().unwrap_or_default())).map_err(|e| Why::NoDir(e.to_string()))?;
        }
        let cands = find_candidates(&root);
        if cands.is_empty() {
            return Err(Why::None);
        }
        let off = mods.join(".disabled");
        let mut items = Vec::new();
        for (n, c) in cands.iter().enumerate() {
            match c {
                Cand::Legacy(p) => {
                    let name = p.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
                    let target = mods.join(&name);
                    let mut it = Item {
                        legacy: true,
                        id: name.clone(),
                        name: name.clone(),
                        version: String::new(),
                        from: p.clone(),
                        target: target.clone(),
                        replaces: vec![],
                        accepted: true,
                        state: String::new(),
                        problems: vec![],
                        files: 1,
                        bytes: fs::metadata(p).map(|m| m.len()).unwrap_or(0),
                    };
                    if !legacy_name_ok(&name) {
                        it.accepted = false;
                        it.state = "name".into();
                    }
                    for w in [target, off.join(&name)] {
                        if fs::symlink_metadata(&w).is_ok() {
                            it.replaces.push(w);
                        }
                    }
                    items.push(it);
                }
                Cand::Sdk(p) => {
                    let mut j = check(p).map_err(Why::Check)?;
                    let mut dir = p.clone();
                    // (A folder name that is not its id: a copy under its id is checked.)
                    if j.problems.iter().any(|x| x.code == "id-not-folder") && valid_id(&j.id) {
                        dir = stage.join(format!("id{}", n + 1)).join(&j.id);
                        fs::create_dir_all(dir.parent().unwrap_or(&stage)).map_err(|e| Why::NoDir(e.to_string()))?;
                        store::copy_tree(p, &dir).map_err(|e| Why::NoDir(e.to_string()))?;
                        j = check(&dir).map_err(Why::Check)?;
                    }
                    let id = j.id.clone();
                    let (files, bytes) = tree_size(&dir);
                    let ok_id = valid_id(&id);
                    let target = mods.join(&id);
                    let mut it = Item {
                        legacy: false,
                        id: id.clone(),
                        name: j.name(),
                        version: j.manifest.as_ref().map(|m| m.version.clone()).unwrap_or_default(),
                        from: dir,
                        target: target.clone(),
                        replaces: vec![],
                        accepted: j.state != "refused" && ok_id,
                        state: j.state.clone(),
                        problems: j.problems.clone(),
                        files,
                        bytes,
                    };
                    if ok_id {
                        for w in [target, off.join(&id)] {
                            if fs::symlink_metadata(&w).is_ok() {
                                it.replaces.push(w);
                            }
                        }
                    }
                    items.push(it);
                }
            }
        }
        Ok(Plan { source: source.to_path_buf(), staging: stage.clone(), items })
    })();
    if result.is_err() {
        remove_staging(mods, &stage);
    }
    result
}
pub fn legacy_name_ok(name: &str) -> bool {
    let low = name.to_lowercase();
    if !(low.ends_with(".dll") || low.ends_with(".asi")) {
        return false;
    }
    let mut ch = name.chars();
    ch.next().map(|c| c.is_ascii_alphanumeric()).unwrap_or(false) && name.chars().all(|c| c.is_ascii_alphanumeric() || "._ -".contains(c))
}
/// The staging folder removed (only a folder inside mods/.install/), and .install/ where it is empty.
pub fn remove_staging(mods: &Path, staging: &Path) {
    let base = mods.join(".install");
    if staging.as_os_str().is_empty() || !inside(staging, &base) {
        return;
    }
    let _ = fs::remove_dir_all(staging);
    if fs::read_dir(&base).map(|mut r| r.next().is_none()).unwrap_or(false) {
        let _ = fs::remove_dir(&base);
    }
}
fn copy_any(from: &Path, to: &Path) -> std::io::Result<()> {
    if from.is_dir() {
        store::copy_tree(from, to).map(|_| ())
    } else {
        if let Some(p) = to.parent() {
            fs::create_dir_all(p)?;
        }
        fs::copy(from, to).map(|_| ())
    }
}
/// Puts the accepted items of a plan in place: what is there is moved into mods/.disabled/ under a
/// new name (never deleted, never overwritten), a replaced mod keeps its settings.toml and store/.
/// Returns the names done and the failures (name, why).
pub fn complete_plan(mods: &Path, plan: &Plan, stamp: &str) -> (Vec<String>, Vec<(String, String)>) {
    let (mut done, mut failed) = (Vec::new(), Vec::new());
    let off = mods.join(".disabled");
    for item in plan.items.iter().filter(|i| i.accepted) {
        let r = (|| -> std::io::Result<()> {
            fs::create_dir_all(mods)?;
            let mut old: Option<PathBuf> = None;
            for w in &item.replaces {
                if fs::symlink_metadata(w).is_err() {
                    continue;
                }
                fs::create_dir_all(&off)?;
                let leaf = w.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
                let mut aside = off.join(format!("{}.replaced-{}", leaf, stamp));
                let mut k = 2;
                while fs::symlink_metadata(&aside).is_ok() {
                    aside = off.join(format!("{}.replaced-{}-{}", leaf, stamp, k));
                    k += 1;
                }
                fs::rename(w, &aside)?;
                if *w == item.target {
                    old = Some(aside);
                }
            }
            if item.legacy {
                fs::copy(&item.from, &item.target)?;
            } else {
                store::copy_tree(&item.from, &item.target)?;
                if let Some(o) = old.filter(|o| o.is_dir()) {
                    for keep in ["settings.toml", "store"] {
                        let (a, b) = (o.join(keep), item.target.join(keep));
                        if a.exists() && !b.exists() {
                            copy_any(&a, &b)?;
                        }
                    }
                }
            }
            Ok(())
        })();
        match r {
            Ok(()) => done.push(item.name.clone()),
            Err(e) => failed.push((item.name.clone(), e.to_string())),
        }
    }
    (done, failed)
}

// ---- The update of a package ----
/// Where `new` is a package folder just unpacked and `old` the one it replaces: the player's
/// mods/ is carried over into the new one's mods/ (which holds the mods the package brings).
///   - the player's own mods, mods/.disabled/ and what lies in it come over;
///   - hotkeys.toml, order.toml, quarantine.toml and legacy-confirmed.toml are the player's: the
///     old ones replace what the package brings;
///   - of a mod in both, the new files stay but settings.toml and store/ of the old one come over;
///   - a bundled mod the player had turned off stays off (the new one is moved into .disabled/);
///   - a bundled mod the player removed is not brought back: the names a package brought are
///     written to mods/.bundled.txt, and one that was in the old list but is in neither mods/ nor
///     mods/.disabled/ of the old package is taken out of the new one.
/// Returns the names that were carried over or kept out.
pub fn merge_folder(old: &Path, new: &Path) -> Vec<String> {
    let (o, n) = (old.join("mods"), new.join("mods"));
    let mut said: Vec<String> = Vec::new();
    if !o.is_dir() {
        return said;
    }
    // (A package that brings no mods of its own: the old folder is simply copied over.)
    if !n.exists() {
        if store::copy_tree(&o, &n).is_ok() {
            said.push("mods".into());
        }
        return said;
    }
    if !n.is_dir() {
        return said;
    }
    let names_in = |d: &Path| -> Vec<String> { fs::read_dir(d).map(|rd| rd.flatten().map(|e| e.file_name().to_string_lossy().into_owned()).collect()).unwrap_or_default() };
    let mine = ["hotkeys.toml", "order.toml", "quarantine.toml", "legacy-confirmed.toml"];
    let shipped: Vec<String> = names_in(&n).into_iter().filter(|x| x != ".bundled.txt").collect();
    let was_shipped: Vec<String> = read_text(&o.join(".bundled.txt")).lines().map(|l| l.trim().to_string()).filter(|l| !l.is_empty()).collect();
    let old_names = names_in(&o);
    let off_dir = o.join(".disabled");
    let old_off = if off_dir.is_dir() { names_in(&off_dir) } else { vec![] };
    // (What the player removed of what the last package brought: not brought back.)
    for name in &shipped {
        if name == ".disabled" {
            continue;
        }
        if was_shipped.contains(name) && !old_names.contains(name) && !old_off.contains(name) {
            let gone = n.join(name);
            if inside(&gone, &n) {
                let _ = if gone.is_dir() { fs::remove_dir_all(&gone) } else { fs::remove_file(&gone) };
                said.push(format!("mods/{} (removed by you, not brought back)", name));
            }
        }
    }
    let mut entries: Vec<_> = fs::read_dir(&o).map(|rd| rd.flatten().collect()).unwrap_or_default();
    entries.sort_by_key(|e: &fs::DirEntry| e.file_name());
    for item in entries {
        let name = item.file_name().to_string_lossy().into_owned();
        if name == ".bundled.txt" {
            continue;
        }
        let to = n.join(&name);
        let is_dir = item.path().is_dir();
        if name == ".disabled" && is_dir {
            let _ = fs::create_dir_all(&to);
            for d in fs::read_dir(item.path()).map(|r| r.flatten().collect::<Vec<_>>()).unwrap_or_default() {
                let dto = to.join(d.file_name());
                if fs::symlink_metadata(&dto).is_err() && copy_any(&d.path(), &dto).is_ok() {
                    said.push(format!("mods/.disabled/{}", d.file_name().to_string_lossy()));
                }
                // (Turned off before and shipped again turned on: it stays off, the new one is the one kept.)
            }
            continue;
        }
        if mine.contains(&name.as_str()) && !is_dir {
            if fs::copy(item.path(), &to).is_ok() {
                said.push(format!("mods/{}", name));
            }
            continue;
        }
        if fs::symlink_metadata(&to).is_err() {
            if copy_any(&item.path(), &to).is_ok() {
                said.push(format!("mods/{}", name));
            }
            continue;
        }
        if is_dir && to.is_dir() {
            for keep in ["settings.toml", "store"] {
                let a = item.path().join(keep);
                if a.exists() && copy_any(&a, &to.join(keep)).is_ok() {
                    said.push(format!("mods/{}/{}", name, keep));
                }
            }
        }
    }
    // (A bundled mod that was off before is moved into .disabled/ beside the player's.)
    for name in &old_off {
        let on = n.join(name);
        if shipped.contains(name) && fs::symlink_metadata(&on).is_ok() {
            let dest = n.join(".disabled").join(name);
            let _ = fs::create_dir_all(n.join(".disabled"));
            if fs::symlink_metadata(&dest).is_ok() {
                // (The version it brings replaces the one that was off; that one's own settings stay.)
                for keep in ["settings.toml", "store"] {
                    let a = dest.join(keep);
                    if a.exists() && !on.join(keep).exists() {
                        let _ = copy_any(&a, &on.join(keep));
                    }
                }
                let _ = if dest.is_dir() { fs::remove_dir_all(&dest) } else { fs::remove_file(&dest) };
            }
            let _ = fs::rename(&on, &dest);
        }
    }
    let list: Vec<&String> = shipped.iter().filter(|x| *x != ".disabled").collect();
    let text = format!("{}\n", list.iter().map(|s| s.as_str()).collect::<Vec<_>>().join("\n"));
    let _ = store::write_whole(&n.join(".bundled.txt"), &text);
    said
}

// ---- The hotkeys' file ----
const KEY_WORDS: [&str; 37] = [
    "Backspace", "Tab", "Clear", "Enter", "Pause", "CapsLock", "Esc", "Space", "PageUp", "PageDown", "End", "Home", "Left", "Up", "Right", "Down", "PrintScreen", "Insert", "Delete", "Num*", "Num+", "Num-", "Num.", "Num/", "NumLock",
    "ScrollLock", ";", "=", ",", "-", ".", "/", "`", "[", "\\", "]", "'",
];
/// A key as the file writes it (Ctrl+Shift+Alt+<key>), or None where it is no key name.
pub fn key_name(text: &str) -> Option<String> {
    let s = text.trim();
    if s.is_empty() || s.eq_ignore_ascii_case("none") {
        return Some("none".into());
    }
    let (mut ctrl, mut shift, mut alt) = (false, false, false);
    let mut key = s.to_string();
    // (The key is what follows the last "+", except where that is the key "Num+" or "+" itself.)
    loop {
        let Some(i) = key.find('+') else { break };
        if i == 0 {
            break;
        }
        let word = key[..i].trim().to_lowercase();
        match word.as_str() {
            "alt" => alt = true,
            "ctrl" | "control" => ctrl = true,
            "shift" => shift = true,
            _ => break,
        }
        key = key[i + 1..].trim().to_string();
    }
    let low = key.to_lowercase();
    let name: String = if key.chars().count() == 1 && key.chars().all(|c| c.is_ascii_alphanumeric()) {
        key.to_uppercase()
    } else if low.len() == 4 && low.starts_with("num") && low.as_bytes()[3].is_ascii_digit() {
        format!("Num{}", &low[3..])
    } else if low.starts_with('f') && low.len() <= 3 && low[1..].chars().all(|c| c.is_ascii_digit()) && !low[1..].is_empty() && (1..=24).contains(&low[1..].parse::<u32>().unwrap_or(0)) {
        format!("F{}", low[1..].parse::<u32>().unwrap_or(0))
    } else if low.len() == 5 && low.starts_with("key") && low[3..].chars().all(|c| c.is_ascii_hexdigit()) {
        format!("Key{}", low[3..].to_uppercase())
    } else if let Some(w) = KEY_WORDS.iter().find(|w| w.eq_ignore_ascii_case(&key)) {
        w.to_string()
    } else {
        return None;
    };
    let mut parts: Vec<&str> = Vec::new();
    if ctrl {
        parts.push("Ctrl");
    }
    if shift {
        parts.push("Shift");
    }
    if alt {
        parts.push("Alt");
    }
    parts.push(&name);
    Some(parts.join("+"))
}
pub fn default_key(slot: usize) -> String {
    format!("Alt+Num{}", slot)
}
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Hotkeys {
    pub slots: BTreeMap<usize, String>,
    pub keys: BTreeMap<usize, String>,
    pub exists: bool,
}
pub fn read_hotkeys(mods: &Path) -> Hotkeys {
    let mut h = Hotkeys::default();
    let file = mods.join("hotkeys.toml");
    if !file.is_file() {
        return h;
    }
    h.exists = true;
    let mut section = String::new();
    for line in read_text(&file).lines() {
        let l = line.trim();
        if l.starts_with('[') {
            section = l.trim_matches(|c| c == '[' || c == ']').split('#').next().unwrap_or("").trim().to_string();
            continue;
        }
        let Some((k, v)) = l.split_once('=') else { continue };
        let Ok(n) = k.trim().parse::<usize>() else { continue };
        if !(1..=9).contains(&n) {
            continue;
        }
        let Some(v) = unquote(strip_comment(v).trim()) else { continue };
        match section.as_str() {
            "slots" => {
                h.slots.insert(n, v);
            }
            "keys" => {
                h.keys.insert(n, v);
            }
            _ => {}
        }
    }
    h
}
pub fn action_ok(s: &str) -> bool {
    match s.split_once(':') {
        Some((m, a)) => valid_id(m) && !a.is_empty() && a.len() <= 64 && a.chars().all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == '_'),
        None => false,
    }
}
/// The file as Palmline's menu writes it.
pub fn write_hotkeys(mods: &Path, h: &Hotkeys) -> std::io::Result<()> {
    let mut text = String::from("# The mod menu's nine hotkey slots (F2 -> Hotkeys), written by Palmline and\n# the launcher. [slots]: \"<mod id>:<action id>\" each slot runs. [keys]: a\n# slot's key where it is not Alt+Num<slot>, e.g. \"Ctrl+K\" or \"none\".\nformat = 1\n\n[slots]\n");
    for n in 1..=9 {
        if let Some(s) = h.slots.get(&n).filter(|s| !s.is_empty()) {
            text.push_str(&format!("{} = {}\n", n, toml_str(s)));
        }
    }
    text.push_str("\n[keys]\n");
    for n in 1..=9 {
        if let Some(k) = h.keys.get(&n).filter(|k| !k.is_empty() && **k != default_key(n)) {
            text.push_str(&format!("{} = {}\n", n, toml_str(k)));
        }
    }
    fs::create_dir_all(mods)?;
    store::write_whole(&mods.join("hotkeys.toml"), &text)
}
/// One slot's action ('' = none) or key set and the file written. '' or the reason (keyBad,
/// actionBad, slotBad).
pub fn set_hotkey(mods: &Path, slot: usize, action: Option<&str>, key: Option<&str>) -> &'static str {
    if !(1..=9).contains(&slot) {
        return "slotBad";
    }
    let mut h = read_hotkeys(mods);
    if let Some(a) = action {
        if !a.is_empty() && !action_ok(a) {
            return "actionBad";
        }
        if a.is_empty() {
            h.slots.remove(&slot);
        } else {
            h.slots.insert(slot, a.to_string());
        }
    }
    if let Some(k) = key {
        let Some(k) = key_name(k) else { return "keyBad" };
        if k == default_key(slot) {
            h.keys.remove(&slot);
        } else {
            h.keys.insert(slot, k);
        }
    }
    match write_hotkeys(mods, &h) {
        Ok(()) => "",
        Err(_) => "writeFailed",
    }
}
/// The key a slot has: the file's, else the default.
pub fn key_of(h: &Hotkeys, slot: usize) -> String {
    h.keys.get(&slot).filter(|k| !k.is_empty()).and_then(|k| key_name(k)).unwrap_or_else(|| default_key(slot))
}
/// Keys of Palmline's own: (key, text key).
pub const OWN_KEYS: [(&str, &str); 11] = [
    ("F1", "keysTakenF1"),
    ("F2", "keysTakenF2"),
    ("F3", "keysTakenF3"),
    ("F5", "keysTakenF5"),
    ("F6", "keysTakenF6"),
    ("F7", "keysTakenF7"),
    ("F8", "keysTakenF8"),
    ("F9", "keysTakenF9"),
    ("[", "keysTakenBr"),
    ("]", "keysTakenBr"),
    ("Alt+Enter", "keysTakenAltEnter"),
];

#[cfg(test)]
mod tests {
    use super::*;
    use std::io::Write;

    fn tmp(name: &str) -> PathBuf {
        let t = std::env::temp_dir().join(format!("vl-mods-{}-{}", name, std::process::id()));
        let _ = fs::remove_dir_all(&t);
        fs::create_dir_all(&t).unwrap();
        t
    }
    fn write(p: &Path, text: &str) {
        fs::create_dir_all(p.parent().unwrap()).unwrap();
        fs::write(p, text).unwrap();
    }
    fn make_zip(path: &Path, entries: &[(&str, &str)]) {
        let f = fs::File::create(path).unwrap();
        let mut z = zip::ZipWriter::new(f);
        let o = zip::write::SimpleFileOptions::default();
        for (n, d) in entries {
            z.start_file(*n, o).unwrap();
            z.write_all(d.as_bytes()).unwrap();
        }
        z.finish().unwrap();
    }
    const MOD: &str = "[mod]\nid = \"hello\"\nname = \"Hello\"\nversion = \"0.1.0\"\nauthors = [\"A\", \"B\"]\nlicense = \"GPL-3.0-or-later\"\nkind = \"native\"\nentry = \"hello.dll\"\nabi = \"1.0\"\n\n[actions]\ngreet = \"Say hello\"\n";

    #[test]
    fn the_package_of_a_program() {
        let t = target_of(Path::new("/p/Palmline/bin/palmline.exe")).unwrap();
        assert_eq!((t.pkg.as_path(), t.mods.as_path()), (Path::new("/p/Palmline"), Path::new("/p/Palmline/mods")));
        let t = target_of(Path::new("/p/Palmline/palmline.exe")).unwrap();
        assert_eq!(t.mods, Path::new("/p/Palmline/mods"));
        assert!(target_of(Path::new("/p/victory.exe")).is_none());
    }

    #[test]
    fn the_runtimes_json() {
        let t = target_of(Path::new("/p/Palmline/palmline.exe")).unwrap();
        let own = json_of("noise\n{\"format\":1,\"sdk_mods_run\":false,\"no_mods\":false,\"mods\":[{\"id\":\"hello\",\"kind\":\"native\",\"state\":\"ready\",\"folder\":\"Z:\\\\p\\\\Palmline\\\\mods\",\"folder_role\":\"package\",\"path\":\"Z:\\\\p\\\\Palmline\\\\mods\\\\hello\",\"sha256\":\"AB\",\"source_known\":true,\"manifest\":{\"name\":\"Hello\",\"version\":\"0.1.0\",\"authors\":[\"x\"],\"license\":\"MIT\",\"actions\":[{\"id\":\"greet\",\"label\":\"Say\"}]},\"problems\":[{\"code\":\"unknown-key\",\"severity\":\"warning\",\"message\":\"m\"}]}]}\nmore").unwrap();
        let all = json_of("{\"folders\":[{\"path\":\"Z:\\\\u\\\\mods\"}],\"mods\":[{\"id\":\"x\",\"folder\":\"Z:\\\\u\\\\mods\",\"path\":\"Z:\\\\u\\\\mods\\\\x\",\"folder_role\":\"user\"},{\"id\":\"hello\",\"folder\":\"Z:\\\\p\\\\Palmline\\\\mods\",\"path\":\"Z:\\\\p\\\\Palmline\\\\mods\\\\hello\"}]}").unwrap();
        let l = listing_of(&own, Some(&all), &t);
        assert_eq!(l.mods.len(), 1);
        assert_eq!(l.mods[0].path, Path::new("/p/Palmline/mods/hello"));
        assert_eq!(l.mods[0].sha256, "ab");
        assert_eq!(l.mods[0].manifest.as_ref().unwrap().actions, vec![("greet".to_string(), "Say".to_string())]);
        assert_eq!(l.outside.len(), 1, "only the mod of another folder is outside");
        assert_eq!(l.outside[0].id, "x");
        assert!(!l.outside[0].managed && l.mods[0].managed);
        assert_eq!(l.first, "Z:\\u\\mods");
    }

    #[test]
    fn switching_off_and_on() {
        let d = tmp("switch");
        let mods = d.join("mods");
        write(&mods.join("hello/mod.toml"), MOD);
        write(&mods.join("a.asi"), "x");
        let r = set_enabled(&mods, &mods.join("hello"), false);
        assert_eq!((r.ok, r.code), (true, "disabled"));
        assert!(mods.join(".disabled/hello/mod.toml").is_file() && !mods.join("hello").exists());
        // (Never over another: a new hello in the way.)
        write(&mods.join("hello/mod.toml"), MOD);
        let r = set_enabled(&mods, &mods.join(".disabled/hello"), true);
        assert_eq!(r.code, "exists");
        fs::remove_dir_all(mods.join("hello")).unwrap();
        let r = set_enabled(&mods, &mods.join(".disabled/hello"), true);
        assert_eq!(r.code, "enabled");
        // (Outside the folder, a name with a dot, gone.)
        assert_eq!(set_enabled(&mods, &d.join("elsewhere"), false).code, "outside");
        assert_eq!(set_enabled(&mods, &mods.join("../x/hello"), false).code, "outside");
        assert_eq!(set_enabled(&mods, &mods.join("nothing"), false).code, "gone");
        assert_eq!(set_enabled(&mods, &mods.join(".disabled"), false).code, "outside");
        let _ = fs::remove_dir_all(&d);
    }

    #[test]
    fn confirming_a_legacy_file_and_letting_one_out_of_quarantine() {
        let d = tmp("confirm");
        let mods = d.join("mods");
        write(&mods.join("fps.dll"), "dll bytes");
        let sha = store::sha256_file(&mods.join("fps.dll")).unwrap();
        // (A listed hash that is not the file's: changed since the list was read.)
        assert_eq!(confirm_legacy(&mods, &mods.join("fps.dll"), &"0".repeat(64)).code, "changed");
        assert!(!mods.join("legacy-confirmed.toml").exists());
        let r = confirm_legacy(&mods, &mods.join("fps.dll"), &sha);
        assert_eq!((r.ok, r.code), (true, "confirmed"));
        let text = read_text(&mods.join("legacy-confirmed.toml"));
        assert!(text.contains("format = 1") && text.contains("file = \"fps.dll\"") && text.contains(&sha), "{}", text);
        // (Again: one block, not two.)
        confirm_legacy(&mods, &mods.join("fps.dll"), &sha);
        assert_eq!(split_blocks(&read_text(&mods.join("legacy-confirmed.toml")), "confirmed").1.len(), 1);
        assert_eq!(confirm_legacy(&mods, &d.join("fps.dll"), "").code, "gone");
        // (Quarantine: one of two taken out; the last one takes the file away.)
        write(&mods.join("quarantine.toml"), "# Written by Palmline\nformat = 1\n\n[[quarantined]]\nid = \"a\"\nsha256 = \"1\"\nreason = \"it faulted: panic\"\n\n[[quarantined]]\nid = \"b\"\nsha256 = \"2\"\nreason = \"hung\"\n");
        assert_eq!(quarantine_reason(&mods, "a"), "it faulted: panic");
        assert!(remove_quarantine(&mods, "a"));
        assert!(!remove_quarantine(&mods, "a"));
        let left = read_text(&mods.join("quarantine.toml"));
        assert!(left.contains("id = \"b\"") && !left.contains("id = \"a\"") && left.contains("format = 1"), "{}", left);
        assert!(remove_quarantine(&mods, "b"));
        assert!(!mods.join("quarantine.toml").exists());
        let _ = fs::remove_dir_all(&d);
    }

    #[test]
    fn a_zip_with_a_way_out_is_refused_whole() {
        assert!(entry_name_ok("hello/mod.toml") && entry_name_ok("hello\\src\\a.rs"));
        for bad in ["../x", "a/../../x", "/etc/passwd", "C:\\x\\y", "C:/x", "a\\..\\..\\b", "a/b:c", ""] {
            assert!(!entry_name_ok(bad), "{}", bad);
        }
        let d = tmp("zipbad");
        let mods = d.join("mods");
        fs::create_dir_all(&mods).unwrap();
        for (n, bad) in [("dots.zip", "../evil.dll"), ("abs.zip", "/tmp/evil.dll"), ("drive.zip", "C:\\evil.dll"), ("deep.zip", "hello/../../evil.dll")] {
            make_zip(&d.join(n), &[("hello/mod.toml", MOD), (bad, "x")]);
            let r = build_plan(&mods, &d.join(n), "s", &|_| Err("not asked".into()));
            assert!(matches!(r, Err(Why::ZipPath(_))), "{}: {:?}", n, r);
            // (Nothing unpacked, no staging left, nothing written outside.)
            assert!(!mods.join(".install").exists(), "{}", n);
            assert!(!mods.join("hello").exists());
        }
        assert!(!d.join("evil.dll").exists() && !mods.join("evil.dll").exists());
        // (Too many entries, too big, not a zip.)
        make_zip(&d.join("ok.zip"), &[("a.txt", "x")]);
        assert!(matches!(expand_zip(&d.join("ok.zip"), &d.join("out1"), 1 << 30, 0), Err(Why::ZipBig(_))));
        assert!(matches!(expand_zip(&d.join("ok.zip"), &d.join("out2"), 0, 10), Err(Why::ZipBig(_))));
        write(&d.join("no.zip"), "not a zip");
        assert!(matches!(expand_zip(&d.join("no.zip"), &d.join("out3"), 1 << 30, 10), Err(Why::ZipBad(_))));
        assert!(!d.join("out1").exists() && !d.join("out2").exists());
        // (A file that is neither.)
        write(&d.join("notes.txt"), "x");
        assert!(matches!(build_plan(&mods, &d.join("notes.txt"), "s", &|_| Err(String::new())), Err(Why::Kind(_))));
        let _ = fs::remove_dir_all(&d);
    }

    #[test]
    fn installing_from_a_zip_a_folder_and_a_file() {
        let d = tmp("install");
        let mods = d.join("mods");
        fs::create_dir_all(&mods).unwrap();
        // The check as the direct reader does it (the program is not here).
        let check = |p: &Path| -> Result<Mod, String> { Ok(check_direct(p)) };
        // A zip: a mod one folder down, with its source and entry.
        make_zip(&d.join("hello.zip"), &[("pack/hello/mod.toml", MOD), ("pack/hello/hello.dll", "MZ"), ("pack/hello/src/lib.rs", "// source")]);
        let plan = build_plan(&mods, &d.join("hello.zip"), "s1", &check).unwrap();
        assert_eq!(plan.items.len(), 1);
        let it = &plan.items[0];
        assert!(it.accepted && !it.legacy && it.id == "hello" && it.version == "0.1.0" && it.state == "ready", "{:?}", it);
        assert_eq!(it.target, mods.join("hello"));
        assert!(!mods.join("hello").exists(), "nothing is kept before the answer");
        let (done, failed) = complete_plan(&mods, &plan, "20260101-000000");
        remove_staging(&mods, &plan.staging);
        assert_eq!((done, failed.len()), (vec!["Hello".to_string()], 0));
        assert!(mods.join("hello/hello.dll").is_file() && mods.join("hello/src/lib.rs").is_file());
        assert!(!mods.join(".install").exists(), "the staging is emptied");
        // The same again: the old one is moved aside (not deleted), its settings and store stay.
        write(&mods.join("hello/settings.toml"), "greeting = \"Hi\"\n");
        write(&mods.join("hello/store/data.bin"), "d");
        let plan = build_plan(&mods, &d.join("hello.zip"), "s2", &check).unwrap();
        assert_eq!(plan.items[0].replaces, vec![mods.join("hello")]);
        let (done, _) = complete_plan(&mods, &plan, "20260101-000001");
        remove_staging(&mods, &plan.staging);
        assert_eq!(done.len(), 1);
        assert!(mods.join(".disabled/hello.replaced-20260101-000001/hello.dll").is_file());
        assert!(mods.join("hello/settings.toml").is_file() && mods.join("hello/store/data.bin").is_file());
        // A folder without source: refused by the check, not installed.
        write(&d.join("closed/closed/mod.toml"), &MOD.replace("hello", "closed").replace("GPL-3.0-or-later", "LicenseRef-Closed"));
        write(&d.join("closed/closed/closed.dll"), "MZ");
        let plan = build_plan(&mods, &d.join("closed"), "s3", &check).unwrap();
        assert!(!plan.items[0].accepted && plan.items[0].state == "refused");
        assert!(plan.items[0].problems.iter().any(|p| p.code == "source-missing"));
        assert_eq!(complete_plan(&mods, &plan, "x").0.len(), 0);
        remove_staging(&mods, &plan.staging);
        assert!(!mods.join("closed").exists());
        // A single .dll: a legacy file; a bad name is refused.
        write(&d.join("fps-overlay.dll"), "MZ");
        let plan = build_plan(&mods, &d.join("fps-overlay.dll"), "s4", &check).unwrap();
        assert!(plan.items[0].legacy && plan.items[0].accepted);
        complete_plan(&mods, &plan, "y");
        remove_staging(&mods, &plan.staging);
        assert!(mods.join("fps-overlay.dll").is_file());
        assert!(!legacy_name_ok("-x.dll") && !legacy_name_ok("a/b.dll") && legacy_name_ok("Vice Hook-2.asi"));
        // A folder with nothing in it.
        fs::create_dir_all(d.join("empty")).unwrap();
        assert!(matches!(build_plan(&mods, &d.join("empty"), "s5", &check), Err(Why::None)));
        assert!(!mods.join(".install").exists());
        // A folder with a link in it is not taken over.
        fs::create_dir_all(d.join("linked/m")).unwrap();
        write(&d.join("linked/m/mod.toml"), MOD);
        std::os::unix::fs::symlink("/etc", d.join("linked/m/etc")).unwrap();
        assert!(matches!(build_plan(&mods, &d.join("linked"), "s6", &check), Err(Why::Link(_))));
        let _ = fs::remove_dir_all(&d);
    }

    #[test]
    fn the_direct_reader() {
        let d = tmp("direct");
        let pkg = d.join("Palmline");
        let mods = pkg.join("mods");
        write(&pkg.join("palmline.exe"), "MZ");
        write(&mods.join("hello/mod.toml"), MOD);
        write(&mods.join("hello/hello.dll"), "MZ");
        write(&mods.join("hello/src/lib.rs"), "x");
        write(&mods.join("crashy/mod.toml"), &MOD.replace("hello", "crashy"));
        write(&mods.join("crashy/crashy.dll"), "MZ");
        write(&mods.join("crashy/src/lib.rs"), "x");
        write(&mods.join("quarantine.toml"), "format = 1\n[[quarantined]]\nid = \"crashy\"\nreason = \"r\"\n");
        write(&mods.join("bad/mod.toml"), "this is not = = toml [");
        write(&mods.join("fps.dll"), "bytes");
        write(&mods.join("old.asi"), "other");
        write(&mods.join(".disabled/off/mod.toml"), &MOD.replace("hello", "off"));
        write(&mods.join("plain-folder/readme.txt"), "not a mod");
        let sha = store::sha256_file(&mods.join("old.asi")).unwrap();
        add_confirmation(&mods, "old.asi", &sha).unwrap();
        let t = target_of(&pkg.join("palmline.exe")).unwrap();
        let l = read_direct(&t);
        assert!(l.direct);
        let st = |id: &str| l.mods.iter().find(|m| m.id == id).map(|m| m.state.clone()).unwrap_or_else(|| "missing".into());
        assert_eq!(st("hello"), "ready");
        assert_eq!(st("crashy"), "quarantined");
        assert_eq!(st("bad"), "refused");
        assert_eq!(st("fps.dll"), "needs-confirmation");
        assert_eq!(st("old.asi"), "ready");
        assert_eq!(st("off"), "disabled");
        assert_eq!(st("plain-folder"), "missing");
        let h = l.mods.iter().find(|m| m.id == "hello").unwrap();
        assert_eq!(h.manifest.as_ref().unwrap().authors, vec!["A", "B"]);
        assert_eq!(h.manifest.as_ref().unwrap().actions, vec![("greet".to_string(), "Say hello".to_string())]);
        assert!(h.managed && h.source_known);
        let _ = fs::remove_dir_all(&d);
    }

    #[test]
    fn merging_the_mods_of_an_update() {
        let d = tmp("merge");
        let (old, new) = (d.join("old"), d.join("new"));
        // The old package: bundled a, b, c, s (one bundled turned off: c; one removed by the player: b),
        // the player's own p, settings and store in a, files of the player.
        write(&old.join("mods/.bundled.txt"), "a\nb\nc\ns\n");
        write(&old.join("mods/a/mod.toml"), "old a");
        write(&old.join("mods/a/settings.toml"), "mine");
        write(&old.join("mods/a/store/x.bin"), "data");
        write(&old.join("mods/.disabled/c/mod.toml"), "old c");
        write(&old.join("mods/.disabled/c/settings.toml"), "c settings");
        write(&old.join("mods/p/mod.toml"), "player's own");
        write(&old.join("mods/hotkeys.toml"), "old hotkeys");
        write(&old.join("mods/quarantine.toml"), "old q");
        write(&old.join("mods/legacy-confirmed.toml"), "old confirmed");
        write(&old.join("mods/order.toml"), "old order");
        write(&old.join("mods/s/mod.toml"), "old s");
        // The new package brings a (changed), b (removed by the player before), c, d (new), s, hotkeys of its own.
        write(&new.join("mods/a/mod.toml"), "new a");
        write(&new.join("mods/b/mod.toml"), "new b");
        write(&new.join("mods/c/mod.toml"), "new c");
        write(&new.join("mods/d/mod.toml"), "new d");
        write(&new.join("mods/s/mod.toml"), "new s");
        write(&new.join("mods/hotkeys.toml"), "package hotkeys");
        let said = merge_folder(&old, &new);
        let m = new.join("mods");
        assert!(!said.is_empty());
        assert_eq!(read_text(&m.join("a/mod.toml")), "new a", "the package's files stay");
        assert_eq!(read_text(&m.join("a/settings.toml")), "mine");
        assert_eq!(read_text(&m.join("a/store/x.bin")), "data");
        assert!(!m.join("b").exists(), "a bundled mod the player removed is not brought back");
        assert!(m.join("d/mod.toml").is_file(), "a new bundled mod comes");
        assert_eq!(read_text(&m.join("p/mod.toml")), "player's own");
        assert!(!m.join("c").exists() && read_text(&m.join(".disabled/c/mod.toml")) == "new c", "a bundled mod that was off stays off, the new version");
        assert_eq!(read_text(&m.join(".disabled/c/settings.toml")), "c settings");
        for (f, v) in [("hotkeys.toml", "old hotkeys"), ("quarantine.toml", "old q"), ("legacy-confirmed.toml", "old confirmed"), ("order.toml", "old order")] {
            assert_eq!(read_text(&m.join(f)), v, "{}", f);
        }
        let list = read_text(&m.join(".bundled.txt"));
        let mut names: Vec<&str> = list.lines().filter(|l| !l.is_empty() && !["hotkeys.toml", "p", "quarantine.toml", "legacy-confirmed.toml", "order.toml"].contains(l)).collect();
        names.sort();
        assert!(names.contains(&"a") && names.contains(&"d") && names.contains(&"s"), "{:?}", names);
        // (A package without mods of its own: the old folder is copied over.)
        let bare = d.join("bare");
        fs::create_dir_all(&bare).unwrap();
        assert_eq!(merge_folder(&old, &bare), vec!["mods".to_string()]);
        assert_eq!(read_text(&bare.join("mods/p/mod.toml")), "player's own");
        // (No old mods folder: nothing.)
        assert!(merge_folder(&d.join("nothing"), &new).is_empty());
        let _ = fs::remove_dir_all(&d);
    }

    #[test]
    fn keys_and_the_hotkeys_file() {
        assert_eq!(key_name("alt+num1").as_deref(), Some("Alt+Num1"));
        assert_eq!(key_name("ctrl+shift+k").as_deref(), Some("Ctrl+Shift+K"));
        assert_eq!(key_name("Shift+Control+Alt+f10").as_deref(), Some("Ctrl+Shift+Alt+F10"));
        assert_eq!(key_name("  NONE ").as_deref(), Some("none"));
        assert_eq!(key_name("").as_deref(), Some("none"));
        assert_eq!(key_name("Alt+Num+").as_deref(), Some("Alt+Num+"));
        assert_eq!(key_name("pageup").as_deref(), Some("PageUp"));
        assert_eq!(key_name("key1f").as_deref(), Some("Key1F"));
        assert_eq!(key_name("F25"), None);
        assert_eq!(key_name("Alt+Banana"), None);
        assert_eq!(key_name("Alt+"), None);
        assert!(action_ok("hello:greet") && !action_ok("hello") && !action_ok("Hello:greet") && !action_ok("hello:Gr"));
        let d = tmp("hotkeys");
        let mods = d.join("mods");
        assert!(!read_hotkeys(&mods).exists);
        assert_eq!(set_hotkey(&mods, 2, Some("hello:greet"), None), "");
        assert_eq!(set_hotkey(&mods, 3, None, Some("ctrl+k")), "");
        assert_eq!(set_hotkey(&mods, 4, None, Some("Alt+Num4")), "", "the default key is not written");
        assert_eq!(set_hotkey(&mods, 5, Some("bad action"), None), "actionBad");
        assert_eq!(set_hotkey(&mods, 5, None, Some("Hyper+Q")), "keyBad");
        assert_eq!(set_hotkey(&mods, 10, None, None), "slotBad");
        let text = read_text(&mods.join("hotkeys.toml"));
        assert!(text.contains("format = 1") && text.contains("[slots]\n2 = \"hello:greet\"\n") && text.contains("[keys]\n3 = \"Ctrl+K\"\n"), "{}", text);
        assert!(!text.contains("4 ="), "{}", text);
        let h = read_hotkeys(&mods);
        assert_eq!(h.slots.get(&2).map(|s| s.as_str()), Some("hello:greet"));
        assert_eq!((key_of(&h, 3).as_str(), key_of(&h, 1).as_str()), ("Ctrl+K", "Alt+Num1"));
        // (Clearing a slot; the other slots stay; the file reads back the same.)
        assert_eq!(set_hotkey(&mods, 2, Some(""), None), "");
        let h2 = read_hotkeys(&mods);
        assert!(h2.slots.is_empty() && h2.keys.get(&3).map(|s| s.as_str()) == Some("Ctrl+K"));
        assert_eq!(set_hotkey(&mods, 3, None, Some("Alt+Num3")), "");
        assert!(read_hotkeys(&mods).keys.is_empty());
        let _ = fs::remove_dir_all(&d);
    }

    #[test]
    fn the_small_toml_reader() {
        let t = read_toml("# c\n[mod]\nid = \"a\" # note\nauthors = [\n  \"x\",\n  \"y # z\"\n]\nname = \"Q\\\"uote\"\n[[confirmed]]\nfile = \"f\"\n").unwrap();
        assert_eq!(t.keys.get("mod.id").map(|s| s.as_str()), Some("a"));
        assert_eq!(t.lists.get("mod.authors").unwrap(), &vec!["x".to_string(), "y # z".to_string()]);
        assert_eq!(t.keys.get("mod.name").map(|s| s.as_str()), Some("Q\"uote"));
        assert!(read_toml("= nothing").is_err() || read_toml("a b c").is_err());
        assert!(read_toml("a b c").is_err());
    }
}
