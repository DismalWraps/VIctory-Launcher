// The Mods tab's entry for VISF, a third-party mod by fxceless (https://github.com/fxceless/VISF,
// GPL-3.0-or-later) for adults only: the Windows launcher's launcher-visf.ps1. The window's part is
// in mods_ui.rs; nothing here needs it.
//
// Nothing of VISF comes with the launcher or with Palmline's package. The entry is shown only where
// the Palmline program chosen starts mods of the BBC mod ABI (its file names PALMLINE_BBC_MODS and
// bbc_mod_init), or where VISF is installed already (so it can be taken out again). Only after the
// question about age and consent is answered with yes is the release zip fetched from the author's
// own GitHub release, at the tag written down here, and kept only if its size and SHA-256 are the
// ones written down (and the DLL in it too). Its bin/bbc_mods.dll goes to mods/bbc_mods.dll, its
// mods/intimacy/packs/ to mods/bbc/intimacy/packs/; its xinput1_4.dll and everything else for bin/
// is left out. The DLL's SHA-256 is written into mods/legacy-confirmed.toml. What was installed is
// written down in mods/bbc/launcher-install.toml (the same file the Windows launcher writes, so
// either launcher can take out what the other put in).
//   - "Enable in game" writes intimacy.enabled = 1 or 0 into mods/bbc/mods.ini. An install writes
//     it on where the file does not set it yet; a 0 set before stays. A file that does not set it
//     counts as on (Palmline turns the mod on then).
//   - The texture copies (the author's two patch programs, Windows programs run in their copy mode)
//     are made only by the Windows launcher: this one has no way to run a Windows tool of that kind
//     (its runner starts the Palmline program alone). Copies made there are named in the record and
//     taken out by "Uninstall" here too.
//   - "Uninstall" takes out exactly what was installed: the DLL (where it is still that file),
//     mods/bbc/, the copies, the DLL's block in legacy-confirmed.toml, and the folders that are
//     empty then; nothing else.

use crate::mods;
use crate::store;
use std::fs;
use std::io::Read;
use std::path::{Path, PathBuf};

pub struct Pinned {
    pub name: &'static str,
    pub size: u64,
    pub sha: &'static str,
}

pub const TAG: &str = "v0.1.10-wip";
pub const AUTHOR: &str = "fxceless";
pub const LICENCE: &str = "GPL-3.0-or-later";
pub const PAGE: &str = "https://github.com/fxceless/VISF";
pub const BASE: &str = "https://github.com/fxceless/VISF/releases/download/v0.1.10-wip/";
pub const ZIP: Pinned = Pinned { name: "VISF-v0.1.10-wip.zip", size: 24272969, sha: "4d2a7c03ec5ddd837378d95b7977fe2e3aca027fde3e530703dea9249fc78f04" };
/// The DLL as it lies in the zip (`DLL_ENTRY`).
pub const DLL: Pinned = Pinned { name: "bbc_mods.dll", size: 1357824, sha: "5790c71f5f821b32f9a8088e4bf1e01105d23e558cdabcc3a6fa7c69b9acbfcd" };
pub const DLL_ENTRY: &str = "bin/bbc_mods.dll";
pub const PACKS: &str = "mods/intimacy/packs/";
/// The SHA-256 of the two patch programs of this release, in the Windows launcher's order: copies
/// made by others than these are made anew there after an update. Only the tests here read it.
#[cfg(test)]
pub const TOOLS: [&str; 2] = ["fbf12dc8a2c2ba1130a7ac40885a185bb5c97fe7f0addefb7eeafeab968e3b22", "5d337df2188b8600fdeddc22f4dfff10c1169ccf7c25aa086c8acb1f6e6c95de"];

/// Whether a palmline.exe starts mods of the BBC mod ABI: its file names the switch of that start
/// and the export it calls.
pub fn has_bbc(exe: &Path) -> bool {
    match fs::read(exe) {
        Ok(b) => memchr::memmem::find(&b, b"PALMLINE_BBC_MODS").is_some() && memchr::memmem::find(&b, b"bbc_mod_init").is_some(),
        Err(_) => false,
    }
}

// ---- The files in the mods folder ----
pub fn data_dir(mods: &Path) -> PathBuf {
    mods.join("bbc")
}
fn record_file(mods: &Path) -> PathBuf {
    data_dir(mods).join("launcher-install.toml")
}
fn ini_file(mods: &Path) -> PathBuf {
    data_dir(mods).join("mods.ini")
}
/// Lexically inside `folder` (not the folder itself).
fn inside(path: &Path, folder: &Path) -> bool {
    path != folder && path.starts_with(folder) && !path.components().any(|c| matches!(c, std::path::Component::ParentDir))
}

#[derive(Clone, Debug, Default, PartialEq)]
pub struct Record {
    pub tag: String,
    pub dll: String,
    pub dll_sha: String,
    pub packs: Vec<String>,
    /// Below the mods folder, with `/`.
    pub copies: Vec<String>,
    pub copies_by: Vec<String>,
}
impl Record {
    fn dll_name(&self) -> &str {
        if self.dll.is_empty() {
            DLL.name
        } else {
            &self.dll
        }
    }
}
/// What the launcher (this one or the Windows one) wrote down of its install; None where it
/// installed nothing here.
pub fn read_record(mods: &Path) -> Option<Record> {
    let f = record_file(mods);
    if !f.is_file() {
        return None;
    }
    let text = mods::read_text(&f);
    let v = |k: &str| mods::block_value(&text, k).unwrap_or_default();
    let list = |k: &str| v(k).split(',').map(|s| s.trim().replace('\\', "/")).filter(|s| !s.is_empty()).collect::<Vec<_>>();
    Some(Record { tag: v("tag"), dll: v("dll"), dll_sha: v("dll_sha256").to_lowercase(), packs: list("packs"), copies: list("copies"), copies_by: list("copies_by") })
}
pub fn write_record(mods: &Path, r: &Record) -> std::io::Result<()> {
    let q = |s: &str| format!("\"{}\"", s.replace('\\', "/").replace('"', ""));
    let text = format!(
        "# Written by the launcher: what it installed here for VISF. Its \"Uninstall\" takes out exactly this.\nformat = 1\ntag = {}\ndll = {}\ndll_sha256 = {}\npacks = {}\ncopies = {}\ncopies_by = {}\n",
        q(&r.tag),
        q(&r.dll),
        q(&r.dll_sha),
        q(&r.packs.join(",")),
        q(&r.copies.join(",")),
        q(&r.copies_by.join(","))
    );
    store::write_whole(&record_file(mods), &text)
}

/// The mod's switch in mods/bbc/mods.ini (its own format: `key = 1`, `;` and `#` begin a remark).
fn ini_key(line: &str) -> Option<(&str, &str)> {
    let l = line.trim();
    if l.starts_with(';') || l.starts_with('#') {
        return None;
    }
    l.split_once('=').map(|(k, v)| (k.trim(), v.trim()))
}
/// The switch as the file sets it (`None` where it does not).
fn switch_set(mods: &Path) -> Option<bool> {
    let text = mods::read_text(&ini_file(mods));
    for line in text.lines() {
        if let Some(("intimacy.enabled", v)) = ini_key(line) {
            return Some(v == "1" || v.eq_ignore_ascii_case("on") || v.eq_ignore_ascii_case("true"));
        }
    }
    None
}
/// On unless the file says off: Palmline turns the mod on where the file does not set it.
pub fn enabled(mods: &Path) -> bool {
    switch_set(mods).unwrap_or(true)
}
/// The line written (replacing the one there, or added); every other line stays as it is.
pub fn set_enabled(mods: &Path, on: bool) -> std::io::Result<PathBuf> {
    let f = ini_file(mods);
    let value = if on { "1" } else { "0" };
    let text = mods::read_text(&f);
    let mut lines: Vec<String> = Vec::new();
    let mut done = false;
    if text.is_empty() {
        lines.push("; Mod Settings. 1 = on, 0 = off. Written by the game and by the launcher.".into());
    } else {
        for line in text.lines() {
            if !done && matches!(ini_key(line), Some(("intimacy.enabled", _))) {
                lines.push(format!("intimacy.enabled = {}", value));
                done = true;
            } else {
                lines.push(line.to_string());
            }
        }
        while lines.last().map(|l| l.trim().is_empty()).unwrap_or(false) {
            lines.pop();
        }
    }
    if !done {
        lines.push(format!("intimacy.enabled = {}", value));
    }
    store::write_whole(&f, &(lines.join("\n") + "\n"))?;
    Ok(f)
}
/// After an install: the switch written on where the file does not set it (a 0 set before
/// stays). Whether the mod is on.
fn switch_on_unless_set(mods: &Path) -> std::io::Result<bool> {
    match switch_set(mods) {
        Some(on) => Ok(on),
        None => set_enabled(mods, true).map(|_| true),
    }
}
/// A legacy file's confirmation taken out of legacy-confirmed.toml by its SHA-256; the file goes
/// where no confirmation is left in it. Whether there was one.
pub fn remove_confirmation(mods: &Path, sha: &str) -> bool {
    let file = mods.join("legacy-confirmed.toml");
    let text = mods::read_text(&file);
    if text.is_empty() {
        return false;
    }
    let (head, blocks) = mods::split_blocks(&text, "confirmed");
    let keep: Vec<&String> = blocks.iter().filter(|b| mods::block_value(b, "sha256").map(|s| s.to_lowercase()) != Some(sha.to_lowercase())).collect();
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
/// The folders from `dir` up to (not including) `top` taken away while they are empty.
fn remove_empty(dir: &Path, top: &Path) {
    let mut d = dir.to_path_buf();
    while inside(&d, top) && fs::read_dir(&d).map(|mut r| r.next().is_none()).unwrap_or(false) {
        if fs::remove_dir(&d).is_err() {
            break;
        }
        match d.parent() {
            Some(p) => d = p.to_path_buf(),
            None => break,
        }
    }
}
/// Where the DLL lies: in the mods folder or in its .disabled/.
pub fn find_dll(mods: &Path, name: &str) -> Option<PathBuf> {
    [mods.join(name), mods.join(".disabled").join(name)].into_iter().find(|p| p.is_file())
}

#[derive(Clone, Debug, Default)]
pub struct State {
    pub installed: bool,
    pub record: Option<Record>,
    pub update: bool,
    pub dll: Option<PathBuf>,
    pub off: bool,
    pub pictures: bool,
    pub enabled: bool,
}
pub fn state(mods: &Path) -> State {
    let Some(r) = read_record(mods) else { return State::default() };
    let dll = find_dll(mods, r.dll_name());
    let off = dll.as_ref().and_then(|d| d.parent()).and_then(|p| p.file_name()).map(|n| n == ".disabled").unwrap_or(false);
    let pictures = r.copies.iter().any(|c| mods.join(c).is_file());
    State { installed: true, update: r.tag != TAG, dll, off, pictures, enabled: enabled(mods), record: Some(r) }
}

// ---- Installing and taking out ----
/// None where `file` is the one written down (its size, then its SHA-256), else why not.
pub fn check(file: &Path, want: &Pinned) -> Option<String> {
    let size = match fs::metadata(file) {
        Ok(m) => m.len(),
        Err(e) => return Some(e.to_string()),
    };
    if size != want.size {
        return Some(format!("{}: {} bytes ≠ {}", want.name, size, want.size));
    }
    match store::sha256_file(file) {
        Ok(s) if s == want.sha => None,
        Ok(s) => Some(format!("{}: SHA-256 {} ≠ {}", want.name, s, want.sha)),
        Err(e) => Some(e.to_string()),
    }
}
fn pack_name_ok(n: &str) -> bool {
    n.chars().next().map(|c| c.is_ascii_alphanumeric()).unwrap_or(false) && n.chars().all(|c| c.is_ascii_alphanumeric() || "._ -".contains(c))
}
/// What is taken from the release zip, unpacked into `stage`: the DLL (stage/bbc_mods.dll) and the
/// packs (stage/packs/<pack>/...). Every entry's name is looked at first: one that would leave the
/// folder refuses the whole zip. Returns the DLL, the packs' names and their folder.
pub fn expand(zip_file: &Path, stage: &Path) -> Result<(PathBuf, Vec<String>, PathBuf), String> {
    let f = fs::File::open(zip_file).map_err(|e| e.to_string())?;
    let mut z = zip::ZipArchive::new(f).map_err(|e| e.to_string())?;
    if z.len() > 20000 {
        return Err(format!("{} entries", z.len()));
    }
    let packs_dir = stage.join("packs");
    let mut take: Vec<(usize, PathBuf, Option<String>)> = Vec::new();
    let mut total = 0u64;
    for i in 0..z.len() {
        let e = z.by_index_raw(i).map_err(|e| e.to_string())?;
        let name = e.name().replace('\\', "/");
        if !mods::entry_name_ok(&name) || e.enclosed_name().is_none() || e.unix_mode().map(|m| m & 0o170000 == 0o120000).unwrap_or(false) {
            return Err(format!("zip: {}", e.name()));
        }
        if name == DLL_ENTRY {
            take.push((i, stage.join(DLL.name), None));
            total += e.size();
        } else if let Some(rest) = name.strip_prefix(PACKS) {
            if name.ends_with('/') {
                continue;
            }
            let pack = rest.split('/').next().unwrap_or("").to_string();
            if !pack_name_ok(&pack) || !rest.contains('/') {
                return Err(format!("zip: {}", e.name()));
            }
            take.push((i, packs_dir.join(rest), Some(pack)));
            total += e.size();
        }
    }
    if total > 1 << 30 {
        return Err(format!("zip: {} MB", total >> 20));
    }
    if !take.iter().any(|(_, _, p)| p.is_none()) {
        return Err(format!("zip: {} missing", DLL_ENTRY));
    }
    let mut packs: Vec<String> = Vec::new();
    for (i, to, pack) in &take {
        if !to.starts_with(stage) {
            return Err(format!("zip: {}", to.display()));
        }
        let mut e = z.by_index(*i).map_err(|e| e.to_string())?;
        if let Some(p) = to.parent() {
            fs::create_dir_all(p).map_err(|e| e.to_string())?;
        }
        let mut out = fs::File::create(to).map_err(|e| e.to_string())?;
        std::io::copy(&mut e, &mut out).map_err(|e| e.to_string())?;
        if let Some(p) = pack {
            if !packs.contains(p) {
                packs.push(p.clone());
            }
        }
    }
    let dll = stage.join(DLL.name);
    if let Some(why) = check(&dll, &DLL) {
        return Err(why);
    }
    Ok((dll, packs, packs_dir))
}

#[derive(Debug)]
pub struct Installed {
    pub update: bool,
    /// A bbc_mods.dll that was there and is not one the launcher put there: moved here.
    pub aside: Option<PathBuf>,
    /// Whether the mod is on in game (written on where mods.ini did not set it; a 0 set before stays).
    pub on: bool,
}
/// The checked release zip put in place. An install there before (by the record) is replaced: its
/// DLL (where it is still that file), its packs, its confirmation; mods.ini, the keys and the
/// copies stay. A bbc_mods.dll there that the launcher did not put there is moved into .disabled/,
/// not deleted. The new DLL goes where the old one was (into .disabled/ if the player had turned it off).
/// The switch is written on where mods.ini does not set it; a 0 set before stays.
pub fn install_zip(mods: &Path, zip_file: &Path, stage: &Path, stamp: &str) -> Result<Installed, String> {
    let (dll, packs, packs_dir) = expand(zip_file, &stage.join("x"))?;
    let old = read_record(mods);
    let off = mods.join(".disabled");
    let mut into = mods.to_path_buf();
    let mut aside = None;
    let e = |e: std::io::Error| e.to_string();
    for p in [mods.join(DLL.name), off.join(DLL.name)] {
        if !p.is_file() {
            continue;
        }
        let sha = store::sha256_file(&p).map_err(e)?;
        let mine = sha == DLL.sha || old.as_ref().map(|o| o.dll_sha == sha).unwrap_or(false);
        let in_off = p.parent() == Some(off.as_path());
        if mine {
            if in_off {
                into = off.clone();
            }
            fs::remove_file(&p).map_err(e)?;
        } else if !in_off {
            fs::create_dir_all(&off).map_err(e)?;
            let mut to = off.join(format!("{}.replaced-{}", DLL.name, stamp));
            let mut k = 2;
            while to.exists() {
                to = off.join(format!("{}.replaced-{}-{}", DLL.name, stamp, k));
                k += 1;
            }
            fs::rename(&p, &to).map_err(e)?;
            aside = Some(to);
        }
    }
    if let Some(o) = &old {
        if !o.dll_sha.is_empty() && o.dll_sha != DLL.sha {
            remove_confirmation(mods, &o.dll_sha);
        }
    }
    let packs_to = data_dir(mods).join("intimacy").join("packs");
    fs::create_dir_all(&packs_to).map_err(e)?;
    let mut all: Vec<String> = old.as_ref().map(|o| o.packs.clone()).unwrap_or_default();
    all.extend(packs.iter().cloned());
    for p in all.iter().filter(|p| pack_name_ok(p)) {
        let d = packs_to.join(p);
        if inside(&d, &packs_to) && d.exists() {
            fs::remove_dir_all(&d).map_err(e)?;
        }
    }
    for p in &packs {
        fs::rename(packs_dir.join(p), packs_to.join(p)).map_err(e)?;
    }
    fs::create_dir_all(&into).map_err(e)?;
    fs::rename(&dll, into.join(DLL.name)).map_err(e)?;
    mods::add_confirmation(mods, DLL.name, DLL.sha).map_err(e)?;
    let (copies, copies_by) = old.as_ref().map(|o| (o.copies.clone(), o.copies_by.clone())).unwrap_or_default();
    write_record(mods, &Record { tag: TAG.into(), dll: DLL.name.into(), dll_sha: DLL.sha.into(), packs, copies, copies_by }).map_err(e)?;
    let on = switch_on_unless_set(mods).map_err(e)?;
    Ok(Installed { update: old.is_some(), aside, on })
}

/// The release zip fetched into a staging folder of its own (mods/.install/visf-<stamp>/), checked,
/// and put in place (`install_zip`); the staging folder goes whatever happens. `progress` hears the
/// bytes so far.
pub fn fetch_and_install(mods: &Path, stamp: &str, progress: &dyn Fn(u64)) -> Result<Installed, String> {
    let stage = mods.join(".install").join(format!("visf-{}-{}", stamp, std::process::id()));
    let r = (|| {
        fs::create_dir_all(&stage).map_err(|e| e.to_string())?;
        let part = stage.join(format!("{}.part", ZIP.name));
        let agent = ureq::AgentBuilder::new()
            .user_agent(concat!("VIctory-Launcher-Linux/", env!("CARGO_PKG_VERSION")))
            .timeout_connect(std::time::Duration::from_secs(15))
            .timeout_read(std::time::Duration::from_secs(120))
            .build();
        let resp = agent.get(&format!("{}{}", BASE, ZIP.name)).call().map_err(|e| format!("{}: {}", ZIP.name, e))?;
        // (Never more than the file written down, and a little.)
        let mut body = resp.into_reader().take(ZIP.size + 1);
        let mut out = fs::File::create(&part).map_err(|e| e.to_string())?;
        let mut buf = vec![0u8; 1 << 16];
        let mut got = 0u64;
        loop {
            let n = body.read(&mut buf).map_err(|e| format!("{}: {}", ZIP.name, e))?;
            if n == 0 {
                break;
            }
            std::io::Write::write_all(&mut out, &buf[..n]).map_err(|e| e.to_string())?;
            got += n as u64;
            progress(got);
        }
        drop(out);
        if let Some(why) = check(&part, &ZIP) {
            return Err(why);
        }
        let zip_file = stage.join(ZIP.name);
        fs::rename(&part, &zip_file).map_err(|e| e.to_string())?;
        install_zip(mods, &zip_file, &stage, stamp)
    })();
    mods::remove_staging(mods, &stage);
    r
}

/// The copies taken away (those the record names, below the mods folder only), and the folders that
/// are empty then. The record says no copies afterwards.
pub fn remove_copies(mods: &Path) -> Vec<String> {
    let mut gone = Vec::new();
    let Some(mut r) = read_record(mods) else { return gone };
    for c in &r.copies {
        let p = mods.join(c);
        if !inside(&p, mods) {
            continue;
        }
        for f in [p.clone(), PathBuf::from(format!("{}.part", p.display()))] {
            if f.is_file() && fs::remove_file(&f).is_ok() && !gone.contains(c) {
                gone.push(c.clone());
            }
        }
        if let Some(d) = p.parent() {
            remove_empty(d, mods);
        }
    }
    r.copies.clear();
    r.copies_by.clear();
    let _ = write_record(mods, &r);
    gone
}
/// What "Uninstall" takes away, as lines for the question.
pub fn remove_list(mods: &Path) -> Vec<String> {
    let Some(r) = read_record(mods) else { return Vec::new() };
    let mut lines = Vec::new();
    if let Some(d) = find_dll(mods, r.dll_name()) {
        lines.push(format!("  {}", d.display()));
    }
    lines.push(format!("  {}/", data_dir(mods).display()));
    for c in &r.copies {
        let p = mods.join(c);
        if p.exists() {
            lines.push(format!("  {}", p.display()));
        }
    }
    lines.push(format!("  {} ({}, SHA-256 {}…)", mods.join("legacy-confirmed.toml").display(), r.dll_name(), r.dll_sha.chars().take(12).collect::<String>()));
    lines
}
#[derive(Debug)]
pub struct Uninstalled {
    pub gone: Vec<String>,
    /// A DLL of that name that is not the file installed here: left.
    pub left: Vec<PathBuf>,
}
/// Everything the record names taken out, and mods/bbc/.
pub fn uninstall(mods: &Path) -> Result<Uninstalled, String> {
    let mut u = Uninstalled { gone: Vec::new(), left: Vec::new() };
    let Some(r) = read_record(mods) else { return Ok(u) };
    u.gone.extend(remove_copies(mods));
    for p in [mods.join(r.dll_name()), mods.join(".disabled").join(r.dll_name())] {
        if !p.is_file() {
            continue;
        }
        let sha = store::sha256_file(&p).map_err(|e| e.to_string())?;
        if sha == r.dll_sha || sha == DLL.sha {
            fs::remove_file(&p).map_err(|e| e.to_string())?;
            u.gone.push(r.dll_name().to_string());
            if let Some(d) = p.parent() {
                remove_empty(d, mods);
            }
        } else {
            u.left.push(p);
        }
    }
    if !r.dll_sha.is_empty() && remove_confirmation(mods, &r.dll_sha) {
        u.gone.push("legacy-confirmed.toml".into());
    }
    let data = data_dir(mods);
    if inside(&data, mods) && data.exists() {
        fs::remove_dir_all(&data).map_err(|e| e.to_string())?;
        u.gone.push("bbc/".into());
    }
    Ok(u)
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::io::Write;

    fn tmp(name: &str) -> PathBuf {
        let d = std::env::temp_dir().join(format!("vl-visf-{}-{}", name, std::process::id()));
        let _ = fs::remove_dir_all(&d);
        fs::create_dir_all(&d).unwrap();
        d
    }
    fn make_zip(path: &Path, entries: &[(&str, &[u8])]) {
        let f = fs::File::create(path).unwrap();
        let mut z = zip::ZipWriter::new(f);
        for (n, b) in entries {
            z.start_file(*n, zip::write::SimpleFileOptions::default()).unwrap();
            z.write_all(b).unwrap();
        }
        z.finish().unwrap();
    }
    fn listing(root: &Path) -> Vec<String> {
        let mut out = Vec::new();
        fn walk(d: &Path, root: &Path, out: &mut Vec<String>) {
            let mut es: Vec<_> = fs::read_dir(d).unwrap().flatten().collect();
            es.sort_by_key(|e| e.file_name());
            for e in es {
                let p = e.path();
                out.push(format!("{}{}", p.strip_prefix(root).unwrap().display(), if p.is_dir() { "/" } else { "" }));
                if p.is_dir() {
                    walk(&p, root, out);
                }
            }
        }
        walk(root, root, &mut out);
        out
    }

    #[test]
    fn the_pins_are_whole() {
        for p in [&ZIP, &DLL] {
            assert_eq!(p.sha.len(), 64);
            assert!(p.sha.chars().all(|c| c.is_ascii_hexdigit() && !c.is_ascii_uppercase()));
            assert!(p.size > 0);
        }
        assert!(BASE.starts_with(PAGE) && BASE.ends_with(&format!("/{}/", TAG)));
        assert!(ZIP.name.contains(TAG));
        for s in TOOLS {
            assert_eq!(s.len(), 64);
        }
    }

    #[test]
    fn a_zip_with_a_way_out_or_a_wrong_dll_is_refused_and_nothing_changes() {
        let t = tmp("refused");
        let mods = t.join("pkg/mods");
        fs::create_dir_all(&mods).unwrap();
        let evil = t.join("evil.zip");
        make_zip(&evil, &[("bin/bbc_mods.dll", b"x"), ("mods/intimacy/packs/../../../x.txt", b"x")]);
        assert!(install_zip(&mods, &evil, &t.join("s1"), "1").unwrap_err().contains("x.txt"));
        let wrong = t.join("wrong.zip");
        make_zip(&wrong, &[("bin/bbc_mods.dll", b"x"), ("bin/xinput1_4.dll", b"x"), ("mods/intimacy/packs/p/a.json", b"{}")]);
        assert!(install_zip(&mods, &wrong, &t.join("s2"), "1").unwrap_err().contains("bytes"));
        assert!(!t.join("s2/x/xinput1_4.dll").exists());
        assert!(listing(&mods).is_empty());
        let none = t.join("none.zip");
        make_zip(&none, &[("README.txt", b"x")]);
        assert!(install_zip(&mods, &none, &t.join("s3"), "1").unwrap_err().contains("missing"));
        let _ = fs::remove_dir_all(&t);
    }

    #[test]
    fn the_switch_file() {
        let t = tmp("ini");
        let mods = t.join("mods");
        assert_eq!(switch_set(&mods), None);
        assert!(enabled(&mods), "a file that does not set it counts as on");
        let f = set_enabled(&mods, true).unwrap();
        assert!(enabled(&mods));
        assert!(fs::read_to_string(&f).unwrap().contains("intimacy.enabled = 1\n"));
        fs::write(&f, "; intimacy.enabled = 1\r\nfree_combat.on = 1\r\nintimacy.enabled=1\r\n").unwrap();
        assert!(enabled(&mods));
        set_enabled(&mods, false).unwrap();
        let text = fs::read_to_string(&f).unwrap();
        assert_eq!(text, "; intimacy.enabled = 1\nfree_combat.on = 1\nintimacy.enabled = 0\n");
        assert!(!enabled(&mods));
        let _ = fs::remove_dir_all(&t);
    }

    #[test]
    fn an_install_switches_the_mod_on_unless_it_was_set_off() {
        let t = tmp("on");
        let mods = t.join("mods");
        // Nothing set: written on.
        assert!(switch_on_unless_set(&mods).unwrap());
        assert_eq!(switch_set(&mods), Some(true));
        assert!(fs::read_to_string(ini_file(&mods)).unwrap().contains("intimacy.enabled = 1\n"));
        // Set off before: stays off, the file as it was.
        set_enabled(&mods, false).unwrap();
        let before = fs::read_to_string(ini_file(&mods)).unwrap();
        assert!(!switch_on_unless_set(&mods).unwrap());
        assert_eq!(fs::read_to_string(ini_file(&mods)).unwrap(), before);
        // Set on before: stays on.
        set_enabled(&mods, true).unwrap();
        assert!(switch_on_unless_set(&mods).unwrap());
        let _ = fs::remove_dir_all(&t);
    }

    #[test]
    fn confirmations_and_the_record() {
        let t = tmp("conf");
        let mods = t.join("mods");
        fs::create_dir_all(&mods).unwrap();
        mods::add_confirmation(&mods, "a.dll", &"a".repeat(64)).unwrap();
        mods::add_confirmation(&mods, "b.dll", &"b".repeat(64)).unwrap();
        assert!(remove_confirmation(&mods, &"a".repeat(64)));
        assert!(!remove_confirmation(&mods, &"c".repeat(64)));
        let text = fs::read_to_string(mods.join("legacy-confirmed.toml")).unwrap();
        assert!(!text.contains("a.dll") && text.contains("b.dll"));
        assert!(remove_confirmation(&mods, &"b".repeat(64)));
        assert!(!mods.join("legacy-confirmed.toml").exists());
        // (The record as the Windows launcher writes it, with backslashes in the copies.)
        fs::create_dir_all(data_dir(&mods)).unwrap();
        fs::write(record_file(&mods), "format = 1\r\ntag = \"v0.1.9-wip\"\r\ndll = \"bbc_mods.dll\"\r\ndll_sha256 = \"ABC\"\r\npacks = \"p1,p2\"\r\ncopies = \"G/data/ttdb/ui/ttdb_ui.ttpf\"\r\ncopies_by = \"x,y\"\r\n").unwrap();
        let r = read_record(&mods).unwrap();
        assert_eq!((r.tag.as_str(), r.dll_sha.as_str(), r.packs.len(), r.copies[0].as_str()), ("v0.1.9-wip", "abc", 2, "G/data/ttdb/ui/ttdb_ui.ttpf"));
        write_record(&mods, &r).unwrap();
        assert_eq!(read_record(&mods).unwrap(), r);
        let s = state(&mods);
        assert!(s.installed && s.update && s.dll.is_none() && !s.pictures);
        let _ = fs::remove_dir_all(&t);
    }

    #[test]
    fn uninstall_takes_out_exactly_what_was_installed() {
        let t = tmp("uninstall");
        let mods = t.join("pkg/mods");
        fs::create_dir_all(mods.join("other-mod")).unwrap();
        fs::write(mods.join("other-mod/mod.toml"), "x").unwrap();
        mods::add_confirmation(&mods, "keep.dll", &"k".repeat(64)).unwrap();
        let before = listing(&mods);
        let keep_text = fs::read_to_string(mods.join("legacy-confirmed.toml")).unwrap();
        // (An install as install_zip leaves it, with an older DLL of its own and two copies.)
        let dll = mods.join("bbc_mods.dll");
        fs::write(&dll, b"old dll").unwrap();
        let sha = store::sha256_file(&dll).unwrap();
        mods::add_confirmation(&mods, "bbc_mods.dll", &sha).unwrap();
        fs::create_dir_all(data_dir(&mods).join("intimacy/packs/p1")).unwrap();
        fs::write(data_dir(&mods).join("intimacy/packs/p1/a.json"), "{}").unwrap();
        set_enabled(&mods, true).unwrap();
        for c in ["G/data/ttdb/ui/ttdb_ui.ttpf", "G/data/ttdb/peds/ttdb_peds_1_3.ttpf"] {
            fs::create_dir_all(mods.join(c).parent().unwrap()).unwrap();
            fs::write(mods.join(c), "copy").unwrap();
        }
        write_record(&mods, &Record { tag: "v0".into(), dll: "bbc_mods.dll".into(), dll_sha: sha.clone(), packs: vec!["p1".into()], copies: vec!["G/data/ttdb/ui/ttdb_ui.ttpf".into(), "G/data/ttdb/peds/ttdb_peds_1_3.ttpf".into()], copies_by: TOOLS.iter().map(|s| s.to_string()).collect() }).unwrap();
        let s = state(&mods);
        assert!(s.installed && s.pictures && s.enabled && !s.off);
        assert_eq!(remove_list(&mods).len(), 5);
        let u = uninstall(&mods).unwrap();
        assert!(u.left.is_empty());
        assert_eq!(listing(&mods), before);
        assert_eq!(fs::read_to_string(mods.join("legacy-confirmed.toml")).unwrap(), keep_text);
        // (A DLL of that name that is another file is left.)
        fs::write(&dll, b"someone else's").unwrap();
        write_record(&mods, &Record { tag: TAG.into(), dll: "bbc_mods.dll".into(), dll_sha: sha, ..Default::default() }).unwrap();
        let u = uninstall(&mods).unwrap();
        assert_eq!(u.left, vec![dll.clone()]);
        assert!(dll.is_file() && !data_dir(&mods).exists());
        let _ = fs::remove_dir_all(&t);
    }

    #[test]
    fn the_abi_is_read_from_the_program() {
        let t = tmp("abi");
        let a = t.join("a.exe");
        fs::write(&a, b"MZ....PALMLINE_BBC_MODS\0....bbc_mod_init\0").unwrap();
        let b = t.join("b.exe");
        fs::write(&b, b"MZ....PALMLINE_NO_MODS\0").unwrap();
        assert!(has_bbc(&a) && !has_bbc(&b) && !has_bbc(&t.join("none.exe")));
        let _ = fs::remove_dir_all(&t);
    }
}
