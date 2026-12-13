// Palmline Social's sync: what is read and written on this PC for it (the network is social.rs).
// The same scopes, keys, hashes and files as the Windows launcher, so that one account carries
// its settings, saves and achievements between both. Each kind only where its switch is on, and
// only while the game is not running: before a start and after the game ends.
//
//   settings      scope `launcher` (language, skip_intro, skip_prologue, no_nudity, fps_panel),
//                 `radio` (on, volume, dj_every, key, game_radio), `f1` (the allowed keys of the
//                 title's settings.ini) and `controls` (the lines of the player's controls file;
//                 those under [pad] as pad.<key>). Nothing of this PC alone: no folders, no card,
//                 no screen, no upscaler.
//   saves         each slot container (<data>/<TITLE>/saves/<user>/<conf>/SARCnnnn~<hash>) as a
//                 zip; its hash over the files' list; versions on the server, never overwritten
//                 without asking.
//   achievements  <data>/<TITLE>/achievements.txt (id, percent, unix time of 100 %).
// GPL-3.0-or-later.

use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use std::collections::BTreeMap;
use std::fs;
use std::io::{Read, Write};
use std::path::{Path, PathBuf};

/// What is kept of the sync between starts (launcher.json, `socialSync`): the settings as last
/// synced and the server's revision of them, and each save slot's last synced version and hash.
#[derive(Serialize, Deserialize, Clone, Debug, Default, PartialEq)]
#[serde(default)]
pub struct SyncState {
    pub rev: i64,
    pub snapshot: BTreeMap<String, String>,
    pub slots: BTreeMap<String, SlotState>,
}
impl SyncState {
    /// Nothing synced yet (then not written into the launcher's settings at all).
    pub fn is_empty(&self) -> bool {
        self.rev == 0 && self.snapshot.is_empty() && self.slots.is_empty()
    }
}
#[derive(Serialize, Deserialize, Clone, Debug, Default, PartialEq)]
#[serde(default)]
pub struct SlotState {
    pub version: String,
    pub hash: String,
}

// ---- Settings ----

pub const F1_KEYS: &[&str] = &[
    "language",
    "hud_placement",
    "hud_scale",
    "gps_line",
    "gps_line_strength",
    "gps_line_colour",
    "depth_of_field",
    "exposure",
    "first_person",
    "weather_fix",
    "motion_blur",
    "motion_blur_limit",
    "motion_blur_scale",
    "gamma",
];

/// A key that may be synced from the controls file.
pub fn control_key_ok(k: &str) -> bool {
    let low = k.to_ascii_lowercase();
    !k.is_empty() && k.len() <= 128 && k.chars().all(|c| c.is_ascii_alphanumeric() || "_.-".contains(c)) && !low.contains("device") && !low.contains("guid") && !low.contains("pad_id")
}

/// The `key = value` lines of an ini (sections give their keys the section's name and a dot, but
/// for none and [main]; `;` and `#` comments left out), in their order.
pub fn ini_entries(text: &str, sections: bool) -> Vec<(String, String)> {
    let mut out = Vec::new();
    let mut section = String::new();
    for line in text.trim_start_matches('\u{feff}').lines() {
        let t = line.trim();
        if t.starts_with('[') && t.ends_with(']') {
            section = t[1..t.len() - 1].trim().to_ascii_lowercase();
            continue;
        }
        if t.is_empty() || t.starts_with(';') || t.starts_with('#') {
            continue;
        }
        let Some((k, v)) = t.split_once('=') else { continue };
        let v = v.split([';', '#']).next().unwrap_or("").trim();
        let k = k.trim();
        let key = if sections && !section.is_empty() && section != "main" { format!("{}.{}", section, k) } else { k.to_string() };
        out.push((key, v.to_string()));
    }
    out
}

/// The ini with `changes` put in: a line there gets its new value (its inline comment kept); a key
/// it lacks goes at the end of its section (a section it lacks is made), a key of no section
/// before the first section.
pub fn ini_apply(text: &str, changes: &BTreeMap<String, String>, sections: bool) -> String {
    let bom = text.starts_with('\u{feff}');
    let nl = if text.contains("\r\n") { "\r\n" } else { "\n" };
    let mut lines: Vec<String> = text.trim_start_matches('\u{feff}').lines().map(|l| l.to_string()).collect();
    let mut done: Vec<String> = Vec::new();
    let mut section = String::new();
    for line in lines.iter_mut() {
        let t = line.trim().to_string();
        if t.starts_with('[') && t.ends_with(']') {
            section = t[1..t.len() - 1].trim().to_ascii_lowercase();
            continue;
        }
        if t.is_empty() || t.starts_with(';') || t.starts_with('#') {
            continue;
        }
        let Some((k, rest)) = line.split_once('=') else { continue };
        let k = k.trim().to_string();
        let key = if sections && !section.is_empty() && section != "main" { format!("{}.{}", section, k) } else { k.clone() };
        if let Some(v) = changes.get(&key) {
            let comment = rest.find([';', '#']).map(|i| format!(" {}", rest[i..].trim_end())).unwrap_or_default();
            *line = format!("{} = {}{}", k, v, comment);
            done.push(key);
        }
    }
    for (key, v) in changes.iter().filter(|(k, _)| !done.contains(k)) {
        let (sec, k) = match key.split_once('.') {
            Some((s, k)) if sections => (s.to_ascii_lowercase(), k.to_string()),
            _ => (String::new(), key.clone()),
        };
        let entry = format!("{} = {}", k, v);
        if sec.is_empty() {
            let first = lines.iter().position(|l| {
                let t = l.trim();
                sections && t.starts_with('[') && t.ends_with(']')
            });
            match first {
                Some(i) => {
                    // (Before the first section, after the lines that are there.)
                    let mut at = i;
                    while at > 0 && lines[at - 1].trim().is_empty() {
                        at -= 1;
                    }
                    lines.insert(at, entry);
                }
                None => lines.push(entry),
            }
        } else {
            let head = format!("[{}]", sec);
            match lines.iter().position(|l| l.trim().eq_ignore_ascii_case(&head)) {
                Some(h) => {
                    let mut end = lines[h + 1..].iter().position(|l| l.trim().starts_with('[')).map(|p| h + 1 + p).unwrap_or(lines.len());
                    while end > h + 1 && lines[end - 1].trim().is_empty() {
                        end -= 1;
                    }
                    lines.insert(end, entry);
                }
                None => {
                    if lines.last().map(|l| !l.trim().is_empty()).unwrap_or(false) {
                        lines.push(String::new());
                    }
                    lines.push(head);
                    lines.push(entry);
                }
            }
        }
    }
    let mut out = if bom { "\u{feff}".to_string() } else { String::new() };
    out.push_str(&lines.join(nl));
    out.push_str(nl);
    out
}

/// The settings of the files: `f1:<key>` of settings.ini (only the allowed keys) and
/// `controls:<key>` of the controls file.
pub fn file_settings(settings_ini: Option<&str>, controls: Option<&str>) -> BTreeMap<String, String> {
    let mut out = BTreeMap::new();
    if let Some(t) = settings_ini {
        for (k, v) in ini_entries(t, false) {
            if F1_KEYS.contains(&k.as_str()) {
                out.insert(format!("f1:{}", k), v);
            }
        }
    }
    if let Some(t) = controls {
        for (k, v) in ini_entries(t, true) {
            if control_key_ok(&k) {
                out.insert(format!("controls:{}", k), v);
            }
        }
    }
    out
}

/// What a settings sync does: the changes to send, the entries to apply here, and for a first
/// sync on this PC the keys where both sides differ (the player decides).
#[derive(Clone, Debug, Default, PartialEq)]
pub struct SettingsPlan {
    pub send: BTreeMap<String, String>,
    pub apply: BTreeMap<String, String>,
    pub differ: Vec<(String, String, String)>,
}

/// `local`: this PC's values now (scope:key → value); `remote`: the server's entries since the
/// last revision; `snapshot`: the values as last synced (empty: the first sync on this PC).
pub fn plan_settings(snapshot: &BTreeMap<String, String>, local: &BTreeMap<String, String>, remote: &BTreeMap<String, String>) -> SettingsPlan {
    let mut p = SettingsPlan::default();
    let first = snapshot.is_empty();
    for (k, v) in local {
        let changed_here = snapshot.get(k) != Some(v);
        if !changed_here {
            continue;
        }
        if first {
            match remote.get(k) {
                Some(r) if r != v => p.differ.push((k.clone(), v.clone(), r.clone())),
                Some(_) => {}
                None => {
                    p.send.insert(k.clone(), v.clone());
                }
            }
        } else {
            p.send.insert(k.clone(), v.clone());
        }
    }
    for (k, r) in remote {
        if p.send.contains_key(k) || p.differ.iter().any(|d| &d.0 == k) {
            continue;
        }
        if local.get(k) != Some(r) {
            p.apply.insert(k.clone(), r.clone());
        }
    }
    p
}

// ---- Saves ----

/// A slot container on this PC.
#[derive(Clone, Debug, PartialEq)]
pub struct LocalSlot {
    /// The server's name of the slot: <TITLE>~<user>~<conf>~<container folder>.
    pub slot: String,
    pub dir: PathBuf,
    pub hash: String,
    pub head: Option<crate::saves::Slot>,
}

fn dirs(d: &Path) -> Vec<String> {
    let mut v: Vec<String> = fs::read_dir(d)
        .map(|rd| rd.flatten().filter(|e| e.file_type().map(|t| t.is_dir()).unwrap_or(false)).map(|e| e.file_name().to_string_lossy().into_owned()).collect())
        .unwrap_or_default();
    v.sort();
    v
}
fn hexn(s: &str, n: usize) -> bool {
    s.len() == n && s.chars().all(|c| c.is_ascii_hexdigit())
}
/// A container's folder name: SARCnnnn~<16 hex>.
pub fn is_container(n: &str) -> bool {
    let up = n.to_ascii_uppercase();
    up.len() == 25 && up.starts_with("SARC") && up[4..8].chars().all(|c| c.is_ascii_digit()) && &up[8..9] == "~" && hexn(&up[9..], 16)
}
pub fn slot_name_ok(t: &str) -> bool {
    !t.is_empty() && t.len() <= 128 && t.bytes().all(|b| b.is_ascii_alphanumeric() || b"_.-~ ".contains(&b)) && t != "." && t != ".."
}
/// The server's name of a save profile: `default` for the runtime's own folder, else the name with
/// every sign outside A-Z a-z 0-9 _ . - ~ and space made `_`.
pub fn profile_name(save: &str) -> String {
    if save.trim().is_empty() {
        return "default".into();
    }
    let s: String = save.chars().map(|c| if c.is_ascii_alphanumeric() || "_.-~ ".contains(c) { c } else { '_' }).take(128).collect();
    if s == "." || s == ".." { "_".into() } else { s }
}

/// Every file of a folder, by its path from it ('/' between), sorted.
fn files_of(dir: &Path) -> Vec<(String, PathBuf)> {
    let mut out = Vec::new();
    let mut todo = vec![(dir.to_path_buf(), String::new())];
    while let Some((d, rel)) = todo.pop() {
        let Ok(rd) = fs::read_dir(&d) else { continue };
        for e in rd.flatten() {
            let name = e.file_name().to_string_lossy().into_owned();
            let r = if rel.is_empty() { name.clone() } else { format!("{}/{}", rel, name) };
            match e.file_type() {
                Ok(t) if t.is_dir() => todo.push((e.path(), r)),
                Ok(t) if t.is_file() => out.push((r, e.path())),
                _ => {}
            }
        }
    }
    out.sort_by(|a, b| a.0.as_bytes().cmp(b.0.as_bytes()));
    out
}
fn sha_hex(b: &[u8]) -> String {
    Sha256::digest(b).iter().map(|x| format!("{:02x}", x)).collect()
}
/// The content hash of a container: SHA-256 over "<path>\0<size>\0<sha256 of the file>\n" of
/// each file, sorted by path. The same on Windows.
pub fn content_hash(dir: &Path) -> std::io::Result<String> {
    let mut list = Vec::new();
    for (rel, p) in files_of(dir) {
        let b = fs::read(&p)?;
        list.extend_from_slice(format!("{}\0{}\0{}\n", rel, b.len(), sha_hex(&b)).as_bytes());
    }
    Ok(sha_hex(&list))
}

/// The slots of a data folder (the story's: never the MP sandbox's), each with its hash and what
/// its newest version's header says.
pub fn local_slots(data: &Path) -> Vec<LocalSlot> {
    let mut out = Vec::new();
    for title in dirs(data).into_iter().filter(|t| hexn(t, 8)) {
        let saves = data.join(&title).join("saves");
        for user in dirs(&saves).into_iter().filter(|u| hexn(u, 16)) {
            for conf in dirs(&saves.join(&user)).into_iter().filter(|c| !c.ends_with(".gone") && c != "conflicts") {
                let at = saves.join(&user).join(&conf);
                for cont in dirs(&at).into_iter().filter(|c| is_container(c)) {
                    let dir = at.join(&cont);
                    let slot = format!("{}~{}~{}~{}", title, user, conf, cont);
                    if !slot_name_ok(&slot) {
                        continue;
                    }
                    let Ok(hash) = content_hash(&dir) else { continue };
                    out.push(LocalSlot { slot, head: newest_head(&dir), dir, hash });
                }
            }
        }
    }
    out
}
/// What the newest version's file 0 says (title, time, progress, autosave).
pub fn newest_head(container: &Path) -> Option<crate::saves::Slot> {
    let k = dirs(container).into_iter().filter_map(|v| v.strip_prefix('v').and_then(|n| n.parse::<u32>().ok())).max()?;
    let mut head = vec![0u8; 0x160];
    fs::File::open(container.join(format!("v{}", k)).join("0")).and_then(|mut f| f.read_exact(&mut head)).ok()?;
    let mut s = crate::saves::read_slot(&head)?;
    s.version = k;
    s.container = container.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
    Some(s)
}
/// Where a slot of the server goes in a data folder (None: a name that is not one).
pub fn slot_dir(data: &Path, slot: &str) -> Option<PathBuf> {
    let p: Vec<&str> = slot.splitn(4, '~').collect();
    if p.len() != 4 || !hexn(p[0], 8) || !hexn(p[1], 16) || p[2].is_empty() || p[2].contains(['/', '\\']) || p[2] == "." || p[2] == ".." {
        return None;
    }
    let cont = &slot[p[0].len() + p[1].len() + p[2].len() + 3..];
    is_container(cont).then(|| data.join(p[0]).join("saves").join(p[1]).join(p[2]).join(cont))
}

/// A container as a zip (deflate), its files by their paths from it.
pub fn zip_dir(dir: &Path) -> Result<Vec<u8>, String> {
    let mut buf = std::io::Cursor::new(Vec::new());
    {
        let mut z = zip::ZipWriter::new(&mut buf);
        let opt = zip::write::SimpleFileOptions::default().compression_method(zip::CompressionMethod::Deflated);
        for (rel, p) in files_of(dir) {
            z.start_file(rel, opt).map_err(|e| e.to_string())?;
            z.write_all(&fs::read(&p).map_err(|e| e.to_string())?).map_err(|e| e.to_string())?;
        }
        z.finish().map_err(|e| e.to_string())?;
    }
    Ok(buf.into_inner())
}
/// A zip of a container unpacked into `to` (made new; nothing outside it is written).
pub fn unzip_to(bytes: &[u8], to: &Path) -> Result<(), String> {
    let mut z = zip::ZipArchive::new(std::io::Cursor::new(bytes)).map_err(|e| e.to_string())?;
    if z.len() > 4096 {
        return Err("too many files".into());
    }
    fs::create_dir_all(to).map_err(|e| e.to_string())?;
    let mut total = 0u64;
    for i in 0..z.len() {
        let mut f = z.by_index(i).map_err(|e| e.to_string())?;
        let Some(rel) = f.enclosed_name() else { return Err("a name that leads out of the slot".into()) };
        let out = to.join(rel);
        if f.is_dir() {
            fs::create_dir_all(&out).map_err(|e| e.to_string())?;
            continue;
        }
        if let Some(d) = out.parent() {
            fs::create_dir_all(d).map_err(|e| e.to_string())?;
        }
        let mut b = Vec::new();
        (&mut f).take(64 << 20).read_to_end(&mut b).map_err(|e| e.to_string())?;
        total += b.len() as u64;
        if total > 256 << 20 {
            return Err("too large".into());
        }
        fs::write(&out, b).map_err(|e| e.to_string())?;
    }
    Ok(())
}

/// A slot of the server put in place of the one here (or where there is none): unpacked beside it
/// first, then the old one moved into `<saves>/conflicts/<slot>-<time>/` (kept, never deleted)
/// and the new one renamed into place. The moved folder, if one was moved.
pub fn put_in_place(bytes: &[u8], dest: &Path, stamp: &str) -> Result<Option<PathBuf>, String> {
    let parent = dest.parent().ok_or("no folder")?;
    let name = dest.file_name().map(|n| n.to_string_lossy().into_owned()).ok_or("no name")?;
    fs::create_dir_all(parent).map_err(|e| e.to_string())?;
    let stage = parent.join(format!(".launcher-sync-{}", std::process::id()));
    let _ = fs::remove_dir_all(&stage);
    if let Err(e) = unzip_to(bytes, &stage) {
        let _ = fs::remove_dir_all(&stage);
        return Err(e);
    }
    let mut moved = None;
    if dest.exists() {
        let saves = saves_root(dest).ok_or("no saves folder")?;
        let keep = saves.join("conflicts").join(format!("{}-{}", name, stamp));
        fs::create_dir_all(keep.parent().unwrap_or(&saves)).map_err(|e| e.to_string())?;
        fs::rename(dest, &keep).map_err(|e| e.to_string())?;
        moved = Some(keep);
    }
    fs::rename(&stage, dest).map_err(|e| e.to_string())?;
    Ok(moved)
}
/// The `saves` folder a container lies in (<TITLE>/saves/<user>/<conf>/<container>).
fn saves_root(container: &Path) -> Option<PathBuf> {
    Some(container.parent()?.parent()?.parent()?.to_path_buf())
}

/// "Keep both": the server's slot put in as another slot of the same configuration folder (the
/// first free of SARC0000–SARC0014, named with its hash), else into conflicts/. Where it went.
pub fn keep_both(bytes: &[u8], dest: &Path, stamp: &str) -> Result<PathBuf, String> {
    let conf = dest.parent().ok_or("no folder")?;
    let stage = conf.join(format!(".launcher-both-{}", std::process::id()));
    let _ = fs::remove_dir_all(&stage);
    unzip_to(bytes, &stage)?;
    let used: Vec<u32> = dirs(conf).iter().filter(|n| is_container(n)).filter_map(|n| n[4..8].parse().ok()).collect();
    let free = (0..crate::saves::SLOTS).filter(|n| *n != crate::saves::AUTOSAVE_SLOT).find(|n| !used.contains(n));
    let res = match free {
        Some(n) => {
            let found = newest_version_dir(&stage);
            match found {
                Some(v) => {
                    let slot = crate::saves::read_slot(&fs::read(v.join("0")).unwrap_or_default()).unwrap_or_default();
                    let own = dest.file_name().and_then(|x| x.to_string_lossy().get(4..8).and_then(|d| d.parse::<u32>().ok())).unwrap_or(0);
                    let t = crate::saves::Template { rel: None, version: v, slot: crate::saves::Slot { container: format!("SARC{:04}", own), ..slot } };
                    crate::saves::put_slot(conf, &t, n, own).map_err(|e| e.to_string())
                }
                None => Err("the slot has no version".into()),
            }
        }
        None => {
            let saves = saves_root(dest).ok_or("no saves folder")?;
            let to = saves.join("conflicts").join(format!("{}-{}-cloud", dest.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default(), stamp));
            fs::create_dir_all(to.parent().unwrap_or(&saves)).map_err(|e| e.to_string())?;
            fs::rename(&stage, &to).map_err(|e| e.to_string())?;
            return Ok(to);
        }
    };
    let _ = fs::remove_dir_all(&stage);
    res
}
fn newest_version_dir(container: &Path) -> Option<PathBuf> {
    let k = dirs(container).into_iter().filter_map(|v| v.strip_prefix('v').and_then(|n| n.parse::<u32>().ok())).max()?;
    Some(container.join(format!("v{}", k)))
}

/// What to do with a slot before a start, as the server and this PC have it.
#[derive(Clone, Debug, PartialEq)]
pub enum SlotWay {
    /// The same, or only here and new: nothing to fetch (uploaded after the game).
    Nothing,
    /// The server has a newer one and this PC did not change its own since (or has none): ask
    /// whether to take it.
    Take,
    /// Both changed since the last sync: the conflict dialog.
    Conflict,
}
pub fn slot_way(state: Option<&SlotState>, local_hash: Option<&str>, server_version: &str, server_hash: &str) -> SlotWay {
    if local_hash == Some(server_hash) {
        return SlotWay::Nothing;
    }
    match (state, local_hash) {
        (Some(s), _) if s.version == server_version => SlotWay::Nothing,
        (_, None) => SlotWay::Take,
        (Some(s), Some(h)) if s.hash == h => SlotWay::Take,
        _ => SlotWay::Conflict,
    }
}

// ---- Achievements ----

/// One line of achievements.txt: id, the highest percent, the unix time of reaching 100 % (0: not yet).
#[derive(Clone, Debug, PartialEq)]
pub struct Got {
    pub id: String,
    pub percent: u32,
    pub when: u64,
}
pub fn read_achievements(text: &str) -> Vec<Got> {
    let mut out: Vec<Got> = Vec::new();
    for l in text.trim_start_matches('\u{feff}').lines() {
        let l = l.trim();
        if l.is_empty() || l.starts_with('#') {
            continue;
        }
        let mut f = l.split_whitespace();
        let (Some(id), Some(p)) = (f.next().filter(|i| i.parse::<u32>().is_ok()), f.next().and_then(|p| p.parse::<u32>().ok())) else { continue };
        let when = f.next().and_then(|w| w.parse::<u64>().ok()).unwrap_or(0);
        out.push(Got { id: id.to_string(), percent: p.min(100), when: if p >= 100 { when } else { 0 } });
    }
    out
}
/// The entries as the server takes them.
pub fn achievements_json(list: &[Got]) -> serde_json::Value {
    serde_json::json!({ "entries": list.iter().map(|g| serde_json::json!({ "id": g.id, "percent": g.percent as f32, "unlocked_at": if g.when > 0 { serde_json::Value::String(crate::social::rfc3339(g.when as i64)) } else { serde_json::Value::Null } })).collect::<Vec<_>>() })
}
/// The file with the server's story achievements merged in: only entries it lacks or has lower
/// (nothing of it is lost). None where nothing changes.
pub fn merge_achievements(text: &str, server: &serde_json::Value) -> Option<String> {
    let mut have = read_achievements(text);
    let mut changed = false;
    for e in server.as_array().into_iter().flatten() {
        let Some(id) = e["id"].as_str().filter(|i| i.parse::<u32>().is_ok()) else { continue };
        let p = e["percent"].as_f64().unwrap_or(0.0).clamp(0.0, 100.0) as u32;
        let when = e["unlocked_at"].as_str().and_then(crate::social::parse_time).unwrap_or(0).max(0) as u64;
        match have.iter_mut().find(|g| g.id == id) {
            Some(g) if g.percent < p => {
                g.percent = p;
                g.when = if p >= 100 { when } else { 0 };
                changed = true;
            }
            Some(_) => {}
            None => {
                have.push(Got { id: id.into(), percent: p, when: if p >= 100 { when } else { 0 } });
                changed = true;
            }
        }
    }
    if !changed {
        return None;
    }
    have.sort_by_key(|g| g.id.parse::<u32>().unwrap_or(0));
    let head: String = text.trim_start_matches('\u{feff}').lines().take_while(|l| l.trim_start().starts_with('#')).map(|l| format!("{}\n", l)).collect();
    let mut out = head;
    for g in &have {
        out.push_str(&format!("{}\t{}\t{}\n", g.id, g.percent, g.when));
    }
    Some(out)
}

/// The title folders (8 hex digits) of a data folder.
pub fn titles(data: &Path) -> Vec<String> {
    dirs(data).into_iter().filter(|t| hexn(t, 8)).collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn scratch(name: &str) -> PathBuf {
        let d = std::env::temp_dir().join(format!("social-sync-{}-{}", name, std::process::id()));
        let _ = fs::remove_dir_all(&d);
        fs::create_dir_all(&d).unwrap();
        d
    }

    #[test]
    fn ini_read_and_write() {
        let t = "\u{feff}# note\nlanguage = de ; mine\nresolution = 3840x2160\n\n[picture]\ngamma = 1.0\n";
        let e = ini_entries(t, false);
        assert_eq!(e, vec![("language".into(), "de".into()), ("resolution".into(), "3840x2160".into()), ("gamma".into(), "1.0".into())]);
        let f = file_settings(Some(t), None);
        assert_eq!(f.keys().cloned().collect::<Vec<_>>(), vec!["f1:gamma", "f1:language"]);
        let mut ch = BTreeMap::new();
        ch.insert("language".to_string(), "en".to_string());
        ch.insert("exposure".to_string(), "0.5".to_string());
        let out = ini_apply(t, &ch, false);
        assert!(out.starts_with('\u{feff}'));
        assert!(out.contains("language = en ; mine\n"), "{}", out);
        assert!(out.ends_with("gamma = 1.0\nexposure = 0.5\n"), "{}", out);
        // (The controls file: [pad] as pad.<key>; a key of no section before the first section.)
        let c = "profile = classic\nmove_up = W\nsome_device = 3\n\n[pad]\na = rb\n";
        let f = file_settings(None, Some(c));
        assert_eq!(f.get("controls:pad.a").map(String::as_str), Some("rb"));
        assert!(!f.contains_key("controls:some_device"));
        let mut ch = BTreeMap::new();
        ch.insert("pad.b".to_string(), "a".to_string());
        ch.insert("jump".to_string(), "Space".to_string());
        ch.insert("move_up".to_string(), "Up".to_string());
        let out = ini_apply(c, &ch, true);
        assert_eq!(out, "profile = classic\nmove_up = Up\nsome_device = 3\njump = Space\n\n[pad]\na = rb\nb = a\n");
    }

    #[test]
    fn settings_plans() {
        let m = |v: &[(&str, &str)]| v.iter().map(|(a, b)| (a.to_string(), b.to_string())).collect::<BTreeMap<_, _>>();
        // (First sync: same values nothing, different ones asked, only here sent, only there applied.)
        let p = plan_settings(&BTreeMap::new(), &m(&[("radio:volume", "50"), ("launcher:language", "de"), ("f1:gamma", "1.0")]), &m(&[("radio:volume", "60"), ("launcher:language", "de"), ("radio:key", "F10")]));
        assert_eq!(p.differ, vec![("radio:volume".into(), "50".into(), "60".into())]);
        assert_eq!(p.send, m(&[("f1:gamma", "1.0")]));
        assert_eq!(p.apply, m(&[("radio:key", "F10")]));
        // (Later: changed here is sent and wins; the rest of the server's is applied.)
        let snap = m(&[("radio:volume", "50"), ("radio:key", "F10")]);
        let p = plan_settings(&snap, &m(&[("radio:volume", "55"), ("radio:key", "F10")]), &m(&[("radio:volume", "70"), ("radio:key", "F11")]));
        assert_eq!(p.send, m(&[("radio:volume", "55")]));
        assert_eq!(p.apply, m(&[("radio:key", "F11")]));
        assert!(p.differ.is_empty());
    }

    fn slot_file(title: &str, time: u32, pct: f32) -> Vec<u8> {
        let mut b = vec![0u8; 0x200];
        b[..4].copy_from_slice(b"ASAV");
        b[0x20..0x24].copy_from_slice(&time.to_le_bytes());
        for (i, u) in title.encode_utf16().enumerate() {
            b[0x28 + 2 * i..0x2a + 2 * i].copy_from_slice(&u.to_le_bytes());
        }
        b[0x158..0x15c].copy_from_slice(&pct.to_le_bytes());
        b
    }
    fn manifest(name: &str) -> Vec<u8> {
        let mut out = Vec::new();
        for s in [name, name] {
            out.extend_from_slice(&(s.len() as u32).to_le_bytes());
            out.extend_from_slice(s.as_bytes());
        }
        out
    }

    #[test]
    fn slots_hashes_zips_and_keeping_both() {
        let d = scratch("slots");
        let conf = d.join("7952987A/saves/0009000000000001/00000000-0000-0000-0000-00007952987a");
        let c3 = conf.join(crate::saves::container_folder("SARC0003"));
        fs::create_dir_all(c3.join("v2")).unwrap();
        fs::write(c3.join("v2/0"), slot_file("Fishing", 1_700_000_000, 2.97)).unwrap();
        fs::write(c3.join("v2/manifest"), manifest("SARC0003")).unwrap();
        // (The MP sandbox is not a story save.)
        fs::create_dir_all(d.join("7952987A/mp/saves")).unwrap();
        let s = local_slots(&d);
        assert_eq!(s.len(), 1);
        assert_eq!(s[0].slot, format!("7952987A~0009000000000001~00000000-0000-0000-0000-00007952987a~{}", crate::saves::container_folder("SARC0003")));
        assert_eq!(s[0].head.as_ref().map(|h| (h.title.as_str(), h.time)), Some(("Fishing", 1_700_000_000)));
        assert_eq!(slot_dir(&d, &s[0].slot), Some(c3.clone()));
        assert_eq!(slot_dir(&d, "7952987A~0009000000000001~..~SARC0003~0000000000000000"), None);
        // (The hash: the listing's; the same after a zip and back.)
        let h = content_hash(&c3).unwrap();
        let listing = format!("v2/0\0{}\0{}\nv2/manifest\0{}\0{}\n", 0x200, sha_hex(&fs::read(c3.join("v2/0")).unwrap()), manifest("SARC0003").len(), sha_hex(&manifest("SARC0003")));
        assert_eq!(h, sha_hex(listing.as_bytes()));
        let z = zip_dir(&c3).unwrap();
        let back = d.join("back");
        unzip_to(&z, &back).unwrap();
        assert_eq!(content_hash(&back).unwrap(), h);
        // (Put in place: the one here kept in conflicts/.)
        let moved = put_in_place(&z, &c3, "20261213-120000").unwrap().unwrap();
        assert!(moved.ends_with(format!("conflicts/{}-20261213-120000", crate::saves::container_folder("SARC0003"))));
        assert_eq!(content_hash(&c3).unwrap(), h);
        // (Keep both: into the first free slot, renamed.)
        let to = keep_both(&z, &c3, "x").unwrap();
        assert_eq!(to, conf.join(crate::saves::container_folder("SARC0000")));
        assert!(fs::read(to.join("v1/manifest")).unwrap().windows(8).any(|w| w == b"SARC0000"));
        assert_eq!(local_slots(&d).len(), 2);
        let _ = fs::remove_dir_all(&d);
    }

    #[test]
    fn slot_ways() {
        let st = SlotState { version: "5".into(), hash: "aa".into() };
        assert_eq!(slot_way(Some(&st), Some("aa"), "5", "aa"), SlotWay::Nothing);
        assert_eq!(slot_way(Some(&st), Some("aa"), "6", "bb"), SlotWay::Take);
        assert_eq!(slot_way(Some(&st), Some("cc"), "6", "bb"), SlotWay::Conflict);
        assert_eq!(slot_way(None, None, "6", "bb"), SlotWay::Take);
        assert_eq!(slot_way(None, Some("cc"), "6", "bb"), SlotWay::Conflict);
        assert_eq!(slot_way(None, Some("bb"), "6", "bb"), SlotWay::Nothing);
        assert_eq!(profile_name(""), "default");
        assert_eq!(profile_name("Run #2/ä"), "Run _2__");
    }

    #[test]
    fn achievements() {
        let t = "# kept by the runtime\n1\t100\t1700000000\n2\t40\t0\n";
        let g = read_achievements(t);
        assert_eq!(g, vec![Got { id: "1".into(), percent: 100, when: 1_700_000_000 }, Got { id: "2".into(), percent: 40, when: 0 }]);
        let j = achievements_json(&g);
        assert_eq!(j["entries"][0]["unlocked_at"], "2023-11-14T22:13:20Z");
        assert!(j["entries"][1]["unlocked_at"].is_null());
        let server = serde_json::json!([{ "id": "2", "percent": 100.0, "unlocked_at": "2023-11-14T22:13:20Z" }, { "id": "1", "percent": 50.0 }, { "id": "3", "percent": 10.0 }]);
        let m = merge_achievements(t, &server).unwrap();
        assert_eq!(m, "# kept by the runtime\n1\t100\t1700000000\n2\t100\t1700000000\n3\t10\t0\n");
        assert_eq!(merge_achievements(&m, &server), None);
    }
}
