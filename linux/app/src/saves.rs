// The saves: folders under saves/ in the data folder, each a whole folder a runtime keeps its
// data in (VICTORY_DATA_DIR). The same layout, the same checks and the same words as the Windows
// launcher's Saves tab (launcher-saves.ps1):
//   <data folder>/<title id>/saves/<user>/<configuration>/<container>~<hash>/v<N>/...
// How a save's folder is laid out (Shape) is read from the names of its folders, a few levels
// down; no file is read. A folder with a level too many or too few is put right where what
// belongs where is certain (Fix), with a copy of the whole folder kept first; what cannot be
// known is said and not moved. Nothing is ever written under the game's folder.

use crate::store::{self, copy_tree, folder_info, within};
use serde::{Deserialize, Serialize};
use std::fs;
use std::path::{Path, PathBuf};

pub const SAVE_USER: &str = "0009000000000001";

fn hex(s: &str, n: usize) -> bool {
    s.len() == n && s.chars().all(|c| c.is_ascii_hexdigit())
}
fn sub_names(dir: &Path) -> Vec<String> {
    let mut v: Vec<String> = fs::read_dir(dir)
        .map(|rd| rd.flatten().filter(|e| e.file_type().map(|t| t.is_dir()).unwrap_or(false)).map(|e| e.file_name().to_string_lossy().into_owned()).collect())
        .unwrap_or_default();
    v.sort_by_key(|a| a.to_lowercase());
    v
}
fn save_titles(dir: &Path) -> Vec<String> {
    sub_names(dir).into_iter().filter(|n| hex(n, 8) && dir.join(n).join("saves").is_dir()).collect()
}
fn save_users(saves: &Path) -> Vec<String> {
    let mut out = Vec::new();
    for u in sub_names(saves).into_iter().filter(|u| hex(u, 16)) {
        let at = saves.join(&u);
        for c in sub_names(&at) {
            if sub_names(&at.join(&c)).iter().any(|x| !x.ends_with(".gone")) {
                out.push(u.clone());
                break;
            }
        }
    }
    out
}
fn save_containers(dir: &Path) -> Vec<String> {
    sub_names(dir)
        .into_iter()
        .filter(|n| {
            n.len() > 17 && n.as_bytes()[n.len() - 17] == b'~' && hex(&n[n.len() - 16..], 16)
                && sub_names(&dir.join(n)).iter().any(|v| v.len() > 1 && v.starts_with('v') && v[1..].chars().all(|c| c.is_ascii_digit()) && !v[1..].starts_with('0'))
        })
        .collect()
}
fn is_guid(s: &str) -> bool {
    let p: Vec<&str> = s.split('-').collect();
    p.len() == 5 && [8, 4, 4, 4, 12].iter().zip(&p).all(|(n, x)| hex(x, *n))
}
fn uniq_sorted(mut v: Vec<String>) -> Vec<String> {
    v.sort_by_key(|a| a.to_lowercase());
    v.dedup_by(|a, b| a.eq_ignore_ascii_case(b));
    v
}

#[derive(Clone, Debug, Default, PartialEq)]
pub struct Shape {
    pub kind: String, // ok, user, empty, deeper, above, several, none
    pub data: PathBuf,
    pub inner: String,
    pub titles: Vec<String>,
    pub found: Vec<String>,
    pub level: String,
    pub sign: String,
    pub items: Vec<String>,
    pub users: Vec<String>,
    pub fresh: bool,
    pub strays: Vec<String>,
}

struct Place {
    kind: String,
    dir: PathBuf,
    way: String,
    titles: Vec<String>,
    users: Vec<String>,
    level: String,
    items: Vec<String>,
    holds: bool,
}

/// How the folder `dir` of a save is laid out, and which folder a runtime is given for it
/// (Get-SaveShape of the Windows launcher, kind by kind).
pub fn shape(dir: &Path) -> Shape {
    let mut s = Shape { kind: "none".into(), data: dir.to_path_buf(), ..Default::default() };
    if !dir.is_dir() {
        s.kind = "empty".into();
        return s;
    }
    let titles = save_titles(dir);
    let users = uniq_sorted(titles.iter().flat_map(|t| save_users(&dir.join(t).join("saves"))).collect());
    if titles.is_empty() && !any_file(dir) {
        s.kind = "empty".into();
        return s;
    }
    let mut places: Vec<Place> = Vec::new();
    let mut level = vec![dir.to_path_buf()];
    let mut left = 400i32;
    for depth in 1..=3 {
        if level.is_empty() || left <= 0 {
            break;
        }
        let mut next = Vec::new();
        for folder in &level {
            for name in sub_names(folder) {
                if depth == 1 && titles.contains(&name) {
                    continue;
                }
                if left <= 0 {
                    break;
                }
                left -= 1;
                let one = folder.join(&name);
                let inn = save_titles(&one);
                if inn.is_empty() {
                    next.push(one);
                    continue;
                }
                let held = uniq_sorted(inn.iter().flat_map(|t| save_users(&one.join(t).join("saves"))).collect());
                let way = one.strip_prefix(dir).map(|p| p.to_string_lossy().into_owned()).unwrap_or_default();
                places.push(Place { kind: "deeper".into(), dir: one, way, titles: inn, holds: !held.is_empty(), users: held, level: String::new(), items: vec![] });
            }
        }
        level = next;
    }
    let in16: Vec<String> = sub_names(&dir.join("saves")).into_iter().filter(|n| hex(n, 16)).collect();
    if !in16.is_empty() {
        let holds = !save_users(&dir.join("saves")).is_empty();
        places.push(Place { kind: "above".into(), dir: dir.into(), way: "saves".into(), titles: vec![], users: vec![], level: "title".into(), items: vec![], holds });
    } else {
        let held = save_users(dir);
        if !held.is_empty() {
            places.push(Place { kind: "above".into(), dir: dir.into(), way: held[0].clone(), titles: vec![], users: vec![], level: "saves".into(), items: held, holds: true });
        } else {
            let configs: Vec<String> = sub_names(dir).into_iter().filter(|n| (is_guid(n) || n == "default") && !save_containers(&dir.join(n)).is_empty()).collect();
            if !configs.is_empty() {
                places.push(Place { kind: "above".into(), dir: dir.into(), way: configs[0].clone(), titles: vec![], users: vec![], level: "user".into(), items: configs, holds: true });
            } else {
                let cont = save_containers(dir);
                if !cont.is_empty() {
                    places.push(Place { kind: "above".into(), dir: dir.into(), way: cont[0].clone(), titles: vec![], users: vec![], level: "config".into(), items: cont, holds: true });
                }
            }
        }
    }
    let holders: Vec<&Place> = places.iter().filter(|p| p.holds).collect();
    if !titles.is_empty() && !users.is_empty() {
        s.kind = if users.iter().any(|u| u == SAVE_USER) { "ok" } else { "user" }.into();
        s.titles = titles;
        s.users = users;
        s.strays = uniq_sorted(holders.iter().map(|p| p.way.clone()).collect());
        return s;
    }
    let pick: Vec<&Place> = if !holders.is_empty() { holders } else if titles.is_empty() { places.iter().collect() } else { vec![] };
    if pick.len() > 1 {
        s.kind = "several".into();
        s.found = uniq_sorted(pick.iter().map(|p| p.way.clone()).collect());
        return s;
    }
    if let Some(p) = pick.first() {
        s.kind = p.kind.clone();
        s.fresh = !titles.is_empty();
        s.found = vec![p.way.clone()];
        if p.kind == "deeper" {
            s.data = p.dir.clone();
            s.inner = p.way.clone();
            s.titles = p.titles.clone();
            s.users = p.users.clone();
        } else {
            s.level = p.level.clone();
            s.sign = p.way.clone();
            s.items = p.items.clone();
            s.titles = titles;
        }
        return s;
    }
    if !titles.is_empty() {
        s.kind = "ok".into();
        s.titles = titles;
    }
    s
}

fn any_file(dir: &Path) -> bool {
    let mut stack = vec![dir.to_path_buf()];
    while let Some(d) = stack.pop() {
        match fs::read_dir(&d) {
            Ok(rd) => {
                for e in rd.flatten() {
                    match e.file_type() {
                        Ok(t) if t.is_dir() => stack.push(e.path()),
                        Ok(_) => return true,
                        Err(_) => {}
                    }
                }
            }
            Err(_) => return true,
        }
    }
    false
}

/// How a save's folder is put right (Get-SaveFix): whether that can be done, why not, and what
/// is moved. `title_id`: the id of the game chosen ('' where it is not known).
#[derive(Debug, Default, Clone)]
pub struct Fix {
    pub can: bool,
    pub why: String, // a key: fixWhyConfig, fixWhyTitle, fixWhyTitles, fixWhyGame, fixWhyBig
    pub why_values: Vec<String>,
    pub aside: Vec<(String, String)>,
    pub make: String,
    pub moves: Vec<(String, String)>,
    pub wrappers: Vec<String>,
}
impl Fix {
    pub fn text(&self) -> String {
        let said: Vec<String> = self.aside.iter().chain(self.moves.iter()).map(|(a, b)| format!("{} → {}", a, b)).collect();
        if said.len() > 6 {
            format!("{}; +{}", said[..5].join("; "), said.len() - 5)
        } else {
            said.join("; ")
        }
    }
}

pub fn get_fix(root: &Path, s: &Shape, title_id: &str, game: Option<&Path>) -> Fix {
    let mut f = Fix::default();
    let st = store::stamp();
    if s.kind == "deeper" {
        for t in &s.titles {
            if root.join(t).exists() {
                f.aside.push((t.clone(), format!("{}.before-fix-{}", t, st)));
            }
            f.moves.push((format!("{}/{}", s.inner, t), t.clone()));
        }
        let mut way = PathBuf::from(&s.inner);
        loop {
            if way.as_os_str().is_empty() {
                break;
            }
            f.wrappers.push(way.to_string_lossy().into_owned());
            way = way.parent().map(|p| p.to_path_buf()).unwrap_or_default();
        }
    } else if s.kind == "above" {
        if s.level == "config" {
            f.why = "fixWhyConfig".into();
            return f;
        }
        let mut id = title_id.trim().to_uppercase();
        if !hex(&id, 8) {
            id.clear();
        }
        if !id.is_empty() && !s.titles.is_empty() && !s.titles.iter().any(|t| t.eq_ignore_ascii_case(&id)) {
            f.why = "fixWhyTitles".into();
            f.why_values = vec![id, s.titles.join(", ")];
            return f;
        }
        if id.is_empty() && s.titles.len() == 1 {
            id = s.titles[0].clone();
        }
        if id.is_empty() {
            f.why = "fixWhyTitle".into();
            return f;
        }
        f.make = match s.level.as_str() {
            "title" => id.clone(),
            "saves" => format!("{}/saves", id),
            _ => format!("{}/saves/{}", id, SAVE_USER),
        };
        let items: Vec<String> = if s.level == "title" {
            let mut v: Vec<String> = fs::read_dir(root).map(|rd| rd.flatten().map(|e| e.file_name().to_string_lossy().into_owned()).filter(|n| n != &id).collect()).unwrap_or_default();
            v.sort();
            v
        } else {
            s.items.clone()
        };
        if root.join(&id).exists() {
            f.aside.push((id.clone(), format!("{}.before-fix-{}", id, st)));
        }
        for it in items {
            f.moves.push((it.clone(), format!("{}/{}", f.make, it)));
        }
    } else {
        return f;
    }
    if let Some(g) = game {
        if !g.as_os_str().is_empty() && within(root, g) {
            f.why = "fixWhyGame".into();
            return f;
        }
    }
    let (n, bytes, _) = folder_info(root);
    if n > 20000 || bytes > 2 << 30 {
        f.why = "fixWhyBig".into();
        f.why_values = vec![n.to_string(), format!("{:.1} MB", bytes as f64 / 1048576.0)];
        return f;
    }
    f.can = true;
    f
}

/// A backup: a copy of files with a manifest naming each with its size and SHA-256.
#[derive(Serialize, Deserialize, Clone, Debug, Default)]
#[serde(default)]
pub struct Manifest {
    pub from: String,
    pub made: String,
    pub files: Vec<ManifestFile>,
    pub folders: Vec<String>,
}
#[derive(Serialize, Deserialize, Clone, Debug, Default)]
#[serde(default)]
pub struct ManifestFile {
    pub path: String,
    pub size: u64,
    pub sha256: String,
}

fn list_files(root: &Path, only: &dyn Fn(&str) -> bool) -> (Vec<String>, Vec<String>) {
    let (mut files, mut folders) = (Vec::new(), Vec::new());
    let mut stack = vec![PathBuf::new()];
    while let Some(rel) = stack.pop() {
        let Ok(rd) = fs::read_dir(root.join(&rel)) else { continue };
        for e in rd.flatten() {
            let r = rel.join(e.file_name());
            let rs = r.to_string_lossy().into_owned();
            match e.file_type() {
                Ok(t) if t.is_dir() => {
                    if only(&rs) {
                        folders.push(rs);
                    }
                    stack.push(r);
                }
                Ok(t) if t.is_file() => {
                    if only(&rs) {
                        files.push(rs);
                    }
                }
                _ => {}
            }
        }
    }
    files.sort();
    folders.sort();
    (files, folders)
}

/// Whether a path (from a data folder on) lies in a `saves` folder of a title.
fn in_saves(p: &str) -> bool {
    let parts: Vec<&str> = p.split('/').collect();
    parts.len() >= 2 && hex(parts[0], 8) && parts[1] == "saves"
}

pub struct BackupResult {
    pub state: String, // made, same, failed, nothing
    pub dir: PathBuf,
    pub files: usize,
    pub why: String,
}

/// The save files of `data` (or, `whole`, the whole folder) copied to `place/<time>` with a
/// manifest; read again and compared; nothing copied where the newest backup has them as they
/// are. The newest `keep` are kept.
pub fn backup(data: &Path, place: &Path, keep: usize, whole: bool) -> BackupResult {
    let only: Box<dyn Fn(&str) -> bool> = if whole { Box::new(|_: &str| true) } else { Box::new(in_saves) };
    let (files, folders) = list_files(data, &*only);
    if files.is_empty() {
        return BackupResult { state: "nothing".into(), dir: PathBuf::new(), files: 0, why: String::new() };
    }
    let mut list = Vec::new();
    for f in &files {
        let p = data.join(f);
        let size = fs::metadata(&p).map(|m| m.len()).unwrap_or(0);
        let sha = store::sha256_file(&p).unwrap_or_default();
        list.push(ManifestFile { path: f.clone(), size, sha256: sha });
    }
    if !whole {
        if let Some(newest) = backups(place).into_iter().next() {
            if newest.1.files.len() == list.len() && newest.1.files.iter().zip(&list).all(|(a, b)| a.path == b.path && a.sha256 == b.sha256) {
                return BackupResult { state: "same".into(), dir: newest.0, files: list.len(), why: String::new() };
            }
        }
    }
    let name = store::stamp();
    let partial = place.join(format!("{}.partial", name));
    let mut done = place.join(&name);
    let mut n = 1;
    while done.exists() {
        n += 1;
        done = place.join(format!("{}-{}", name, n));
    }
    let run = || -> Result<(), String> {
        fs::create_dir_all(&partial).map_err(|e| e.to_string())?;
        for d in &folders {
            fs::create_dir_all(partial.join(d)).map_err(|e| e.to_string())?;
        }
        for f in &list {
            let to = partial.join(&f.path);
            if let Some(dir) = to.parent() {
                fs::create_dir_all(dir).map_err(|e| e.to_string())?;
            }
            fs::copy(data.join(&f.path), &to).map_err(|e| format!("{}: {}", f.path, e))?;
            if store::sha256_file(&to).unwrap_or_default() != f.sha256 {
                return Err(f.path.clone());
            }
        }
        let m = Manifest { from: data.to_string_lossy().into_owned(), made: store::now_text(), files: list.clone(), folders: folders.clone() };
        store::write_whole(&partial.join("manifest.json"), &serde_json::to_string_pretty(&m).unwrap_or_default()).map_err(|e| e.to_string())?;
        fs::rename(&partial, &done).map_err(|e| e.to_string())
    };
    match run() {
        Ok(()) => {
            prune(place, keep, &done);
            BackupResult { state: "made".into(), dir: done, files: list.len(), why: String::new() }
        }
        Err(why) => {
            let _ = fs::remove_dir_all(&partial);
            BackupResult { state: "failed".into(), dir: PathBuf::new(), files: 0, why }
        }
    }
}

/// The backups in `place`, newest first, with their manifests.
pub fn backups(place: &Path) -> Vec<(PathBuf, Manifest)> {
    let mut v: Vec<(PathBuf, Manifest)> = fs::read_dir(place)
        .map(|rd| {
            rd.flatten()
                .filter(|e| {
                    let n = e.file_name().to_string_lossy().into_owned();
                    n.len() >= 15 && n.as_bytes()[8] == b'-' && !n.ends_with(".partial")
                })
                .filter_map(|e| {
                    let m: Manifest = serde_json::from_str(&fs::read_to_string(e.path().join("manifest.json")).ok()?).ok()?;
                    Some((e.path(), m))
                })
                .collect()
        })
        .unwrap_or_default();
    v.sort_by(|a, b| b.0.file_name().cmp(&a.0.file_name()));
    v
}

fn prune(place: &Path, keep: usize, protect: &Path) {
    for (i, (dir, _)) in backups(place).into_iter().enumerate() {
        if i >= keep.max(1) && dir != protect {
            let _ = fs::remove_dir_all(dir);
        }
    }
}

/// A backup brought back into the data folder `data`: the saves as they are now are backed up
/// first; the backup's files are copied beside each `saves` folder and compared with the
/// manifest; only when all match do the folders change places. Where a step fails, each folder
/// is put back. Not under the game's folder.
pub fn restore(backup_dir: &Path, m: &Manifest, data: &Path, place: &Path, keep: usize) -> Result<usize, String> {
    let before = backup(data, place, keep + 1, false);
    if before.state == "failed" {
        return Err(before.why);
    }
    let st = store::stamp();
    // The `saves` folders the backup has files of: <title>/saves.
    let mut roots: Vec<String> = m.files.iter().filter_map(|f| {
        let p: Vec<&str> = f.path.split('/').collect();
        if p.len() > 2 && in_saves(&f.path) && !p.iter().any(|x| *x == ".." || x.is_empty()) { Some(format!("{}/{}", p[0], p[1])) } else { None }
    }).collect();
    roots.sort();
    roots.dedup();
    if roots.is_empty() {
        return Err("no save files".into());
    }
    let mut staged = Vec::new();
    let result = (|| -> Result<(), String> {
        for r in &roots {
            let stage = data.join(format!("{}.restoring-{}", r, st));
            for f in m.files.iter().filter(|f| f.path.starts_with(&format!("{}/", r))) {
                let to = stage.join(&f.path[r.len() + 1..]);
                fs::create_dir_all(to.parent().unwrap_or(&stage)).map_err(|e| e.to_string())?;
                fs::copy(backup_dir.join(&f.path), &to).map_err(|e| e.to_string())?;
                if fs::metadata(&to).map(|x| x.len()).unwrap_or(u64::MAX) != f.size || store::sha256_file(&to).unwrap_or_default() != f.sha256 {
                    return Err(f.path.clone());
                }
            }
            staged.push((r.clone(), stage));
        }
        Ok(())
    })();
    if let Err(e) = result {
        for (_, s) in &staged {
            let _ = fs::remove_dir_all(s);
        }
        return Err(e);
    }
    let mut swapped: Vec<(PathBuf, Option<PathBuf>)> = Vec::new();
    for (r, stage) in &staged {
        let target = data.join(r);
        let aside = data.join(format!("{}.before-restore-{}", r, st));
        let had = target.exists();
        if had {
            if let Err(e) = fs::rename(&target, &aside) {
                undo(&swapped);
                return Err(e.to_string());
            }
        }
        if let Err(e) = fs::rename(stage, &target) {
            if had {
                let _ = fs::rename(&aside, &target);
            }
            undo(&swapped);
            return Err(e.to_string());
        }
        swapped.push((target, if had { Some(aside) } else { None }));
    }
    for (_, aside) in &swapped {
        if let Some(a) = aside {
            let _ = fs::remove_dir_all(a);
        }
    }
    Ok(m.files.len())
}
fn undo(swapped: &[(PathBuf, Option<PathBuf>)]) {
    for (target, aside) in swapped.iter().rev() {
        let _ = fs::remove_dir_all(target);
        if let Some(a) = aside {
            let _ = fs::rename(a, target);
        }
    }
}

/// The folder of a save put right (Repair-SaveShape): the whole folder copied to the backups
/// first, then the folders moved, each a rename; afterwards it has to be laid out as a runtime
/// reads it, else every move is taken back.
pub fn repair(root: &Path, fix: &Fix, place: &Path, keep: usize) -> Result<PathBuf, String> {
    let made = backup(root, place, keep, true);
    if made.state == "failed" {
        return Err(format!("copy: {}", made.why));
    }
    let mut done: Vec<(String, PathBuf, PathBuf)> = Vec::new();
    let res = (|| -> Result<(), String> {
        for (a, b) in &fix.aside {
            fs::rename(root.join(a), root.join(b)).map_err(|e| e.to_string())?;
            done.push(("move".into(), root.join(a), root.join(b)));
        }
        let mut at = root.to_path_buf();
        for part in fix.make.split('/').filter(|p| !p.is_empty()) {
            at = at.join(part);
            if !at.exists() {
                fs::create_dir(&at).map_err(|e| e.to_string())?;
                done.push(("made".into(), at.clone(), PathBuf::new()));
            }
        }
        for (a, b) in &fix.moves {
            fs::rename(root.join(a), root.join(b)).map_err(|e| e.to_string())?;
            done.push(("move".into(), root.join(a), root.join(b)));
        }
        for w in &fix.wrappers {
            let at = root.join(w);
            if at.is_dir() && fs::read_dir(&at).map(|mut r| r.next().is_none()).unwrap_or(false) {
                fs::remove_dir(&at).map_err(|e| e.to_string())?;
                done.push(("gone".into(), at, PathBuf::new()));
            }
        }
        let after = shape(root);
        if after.kind != "ok" && after.kind != "user" {
            return Err("after the move the folder was not laid out as the game reads it".into());
        }
        Ok(())
    })();
    match res {
        Ok(()) => Ok(made.dir),
        Err(why) => {
            for (what, a, b) in done.iter().rev() {
                match what.as_str() {
                    "move" => {
                        let _ = fs::rename(b, a);
                    }
                    "made" => {
                        let _ = fs::remove_dir(a);
                    }
                    _ => {
                        let _ = fs::create_dir(a);
                    }
                }
            }
            Err(why)
        }
    }
}

/// A save's own name may be a folder's: not empty, no '/', not . or .., no NUL.
pub fn good_name(name: &str) -> bool {
    let n = name.trim();
    !n.is_empty() && n != "." && n != ".." && !n.contains('/') && !n.contains('\0') && n.len() <= 120
}

/// The saves the launcher keeps, by name.
pub fn list(saves_dir: &Path) -> Vec<String> {
    let mut v: Vec<String> = fs::read_dir(saves_dir)
        .map(|rd| rd.flatten().filter(|e| e.file_type().map(|t| t.is_dir()).unwrap_or(false)).map(|e| e.file_name().to_string_lossy().into_owned()).filter(|n| !n.starts_with('.')).collect())
        .unwrap_or_default();
    v.sort_by_key(|a| a.to_lowercase());
    v
}

pub fn copy_save(saves_dir: &Path, from: &str, to: &str) -> std::io::Result<u64> {
    copy_tree(&saves_dir.join(from), &saves_dir.join(to))
}

/// A save deleted is moved to saves-deleted, with the time in its name.
pub fn delete_save(saves_dir: &Path, gone_dir: &Path, name: &str) -> std::io::Result<PathBuf> {
    fs::create_dir_all(gone_dir)?;
    let mut to = gone_dir.join(format!("{} {}", name, store::stamp()));
    let mut n = 1;
    while to.exists() {
        n += 1;
        to = gone_dir.join(format!("{} {}-{}", name, store::stamp(), n));
    }
    fs::rename(saves_dir.join(name), &to)?;
    Ok(to)
}

/// Out: the save files alone, laid out as a runtime reads them (<title id>/saves/...).
pub fn export_zip(data: &Path, zip_path: &Path) -> Result<usize, String> {
    use std::io::Write;
    let (files, _) = list_files(data, &in_saves);
    if files.is_empty() {
        return Ok(0);
    }
    let tmp = zip_path.with_extension("zip.partial");
    let f = fs::File::create(&tmp).map_err(|e| e.to_string())?;
    let mut z = zip::ZipWriter::new(f);
    let opt = zip::write::SimpleFileOptions::default().compression_method(zip::CompressionMethod::Deflated);
    for p in &files {
        z.start_file(p.as_str(), opt).map_err(|e| e.to_string())?;
        z.write_all(&fs::read(data.join(p)).map_err(|e| e.to_string())?).map_err(|e| e.to_string())?;
    }
    z.finish().map_err(|e| e.to_string())?;
    fs::rename(&tmp, zip_path).map_err(|e| e.to_string())?;
    Ok(files.len())
}

/// In: into a new save, every entry looked at before anything is unpacked.
pub fn import_zip(zip_path: &Path, into: &Path) -> Result<usize, String> {
    let f = fs::File::open(zip_path).map_err(|e| e.to_string())?;
    let mut z = zip::ZipArchive::new(f).map_err(|e| e.to_string())?;
    let (mut n, mut bytes) = (0usize, 0u64);
    for i in 0..z.len() {
        let e = z.by_index(i).map_err(|e| e.to_string())?;
        if e.enclosed_name().is_none() {
            return Err(format!("{}: leads out of the save's folder", e.name()));
        }
        if !e.is_dir() {
            n += 1;
            bytes += e.size();
        }
    }
    if n == 0 {
        return Err("the archive holds no files".into());
    }
    if n > 20000 || bytes > 2 << 30 {
        return Err("the archive holds more than a save can".into());
    }
    if into.exists() {
        return Err("a save of that name is there already".into());
    }
    let stage = into.with_file_name(format!(".{}.importing", into.file_name().unwrap_or_default().to_string_lossy()));
    let res = (|| -> Result<(), String> {
        for i in 0..z.len() {
            let mut e = z.by_index(i).map_err(|e| e.to_string())?;
            let rel = e.enclosed_name().ok_or("bad entry")?;
            let to = stage.join(rel);
            if e.is_dir() {
                fs::create_dir_all(&to).map_err(|e| e.to_string())?;
            } else {
                fs::create_dir_all(to.parent().unwrap_or(&stage)).map_err(|e| e.to_string())?;
                let mut out = fs::File::create(&to).map_err(|e| e.to_string())?;
                std::io::copy(&mut e, &mut out).map_err(|e| e.to_string())?;
            }
        }
        fs::rename(&stage, into).map_err(|e| e.to_string())
    })();
    if let Err(e) = res {
        let _ = fs::remove_dir_all(&stage);
        return Err(e);
    }
    Ok(n)
}

// ---- A save from a folder (the Windows launcher's Find-SaveSource and Import-SaveFolder) ----

/// What a folder holds of a runtime's saves, for an import from it, by the names of its folders
/// (no file is read): its `level`, the folder taken (`dir`), the `parts` copied (each a folder and
/// the way in the new save it goes to), and `why` not (a text's key, with the `names` it says)
/// where it cannot be taken. The levels, as a runtime lays them out:
///   data    a data folder: titles' folders with saves in them, each copied whole to its name
///           (what lies loose beside them, a runtime's logs, stays out);
///   title   a title's folder (`saves` with a user's folder that holds saves): to <title id>;
///   saves   a folder `saves`: to <title id>/saves;
///   user    a user's folder (configurations' folders with containers): to <title id>/saves/<user>;
///   config  a configuration's folder (containers): to <title id>/saves/<user>/<its name>.
/// A name above the folder chosen is taken from the folders it lies in where they are named so,
/// else the title's id is the game's and the user's the one every runtime reads. The
/// configuration's name is written nowhere else: a folder of containers is taken only where it is
/// named as a configuration is. Where the folder is none of these, the folders in it are looked at
/// for a data folder, a title's folder or `saves` (a launcher's own folder with its `data` in it):
/// one of them is taken; where there are several, which is meant cannot be known.
#[derive(Debug, Default)]
pub struct Source {
    pub level: &'static str,
    pub dir: PathBuf,
    pub parts: Vec<(PathBuf, PathBuf)>,
    pub why: &'static str,
    pub names: String,
}

fn is_config(s: &str) -> bool {
    is_guid(s) || s == "default"
}

fn holds_saves(data: &Path) -> bool {
    save_titles(data).iter().any(|t| !save_users(&data.join(t).join("saves")).is_empty())
}

pub fn find_source(dir: &Path, title_id: &str, here: bool) -> Source {
    let mut src = Source::default();
    if !dir.is_dir() {
        return src;
    }
    src.dir = dir.to_path_buf();
    // (The names of the folder and of those it lies in, the nearest first.)
    let mut names: Vec<String> = dir.ancestors().take(4).map(|a| a.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default()).collect();
    names.resize(4, String::new());
    let id = if hex(title_id, 8) { title_id.to_uppercase() } else { String::new() };
    let title_of = |n: &str| if hex(n, 8) { n.to_uppercase() } else { id.clone() };
    let user_of = |n: &str| if hex(n, 16) { n.to_string() } else { SAVE_USER.to_string() };
    let titles: Vec<String> = save_titles(dir).into_iter().filter(|t| !save_users(&dir.join(t).join("saves")).is_empty()).collect();
    if !titles.is_empty() {
        src.level = "data";
        src.parts = titles.iter().map(|t| (dir.join(t), PathBuf::from(t))).collect();
        return src;
    }
    let (title, to) = if !save_users(&dir.join("saves")).is_empty() {
        src.level = "title";
        let t = title_of(&names[0]);
        (t.clone(), PathBuf::from(&t))
    } else if !save_users(dir).is_empty() {
        src.level = "saves";
        let t = title_of(&names[1]);
        (t.clone(), Path::new(&t).join("saves"))
    } else if sub_names(dir).iter().any(|c| is_config(c) && !save_containers(&dir.join(c)).is_empty()) {
        src.level = "user";
        let t = title_of(if names[1] == "saves" { &names[2] } else { "" });
        (t.clone(), Path::new(&t).join("saves").join(user_of(&names[0])))
    } else if !save_containers(dir).is_empty() {
        src.level = "config";
        if !is_config(&names[0]) {
            src.why = "fixWhyConfig";
            return src;
        }
        let t = title_of(if names[2] == "saves" { &names[3] } else { "" });
        (t.clone(), Path::new(&t).join("saves").join(user_of(&names[1])).join(&names[0]))
    } else {
        (String::new(), PathBuf::new())
    };
    if !src.level.is_empty() {
        if title.is_empty() {
            src.why = "fixWhyTitle";
        } else {
            src.parts = vec![(dir.to_path_buf(), to)];
        }
        return src;
    }
    if here {
        return src;
    }
    let mut found: Vec<Source> = sub_names(dir).into_iter().take(400).map(|n| find_source(&dir.join(n), title_id, true)).filter(|s| matches!(s.level, "data" | "title" | "saves")).collect();
    if found.len() > 1 {
        src.why = "importDirSeveral";
        src.names = found.iter().map(|s| s.dir.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default()).collect::<Vec<_>>().join(", ");
    } else if let Some(one) = found.pop() {
        return one;
    } else {
        src.why = "importDirNone";
    }
    src
}

/// What a copy of the folder `dir` is named by: the first of it and of the folders it lies in that
/// is not named as a level of the saves is ("data", "saves", an id).
pub fn import_name(dir: &Path) -> String {
    for a in dir.ancestors() {
        let n = a.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
        if n.is_empty() {
            break;
        }
        if !(n == "data" || n == "saves" || hex(&n, 8) || hex(&n, 16) || is_config(&n)) {
            return n;
        }
    }
    String::new()
}

/// Why a folder was not imported: a text's key, and what it names.
#[derive(Debug, PartialEq)]
pub struct NotImported(pub &'static str, pub String);

/// A folder of saves copied into the new save `into` (what find_source finds in `dir`). As with
/// an archive, all that is copied is looked at before anything is: more files or bytes than a
/// save can be, and a link (which could lead anywhere), stop it there; a file that turns out to be
/// other than it was while it is copied (a runtime still writing it) stops it as well. Each file
/// keeps the time it was last written. It is copied beside the saves and renamed into its place
/// when it is whole. The folder itself is only read: nothing in it is moved or changed. The files
/// and bytes copied, and the level the saves were found at.
pub fn import_dir(dir: &Path, into: &Path, title_id: &str, most_files: usize, most_bytes: u64) -> Result<(usize, u64, &'static str), NotImported> {
    let io = |e: std::io::Error| NotImported("importDirIo", e.to_string());
    let src = find_source(dir, title_id, false);
    if !src.why.is_empty() {
        return Err(NotImported(src.why, src.names));
    }
    if src.parts.is_empty() {
        return Err(NotImported("importDirNone", String::new()));
    }
    let big = || NotImported("importDirBig", most_files.to_string());
    let mut files: Vec<(PathBuf, PathBuf, u64)> = Vec::new();
    let mut folders: Vec<PathBuf> = Vec::new();
    let mut bytes = 0u64;
    for (from, to) in &src.parts {
        let mut todo = vec![(from.clone(), to.clone())];
        while let Some((d, rel)) = todo.pop() {
            if fs::symlink_metadata(&d).map_err(io)?.file_type().is_symlink() {
                return Err(NotImported("importDirLink", d.display().to_string()));
            }
            folders.push(rel.clone());
            if folders.len() > most_files {
                return Err(big());
            }
            for e in fs::read_dir(&d).map_err(io)? {
                let e = e.map_err(io)?;
                let ft = e.file_type().map_err(io)?;
                if ft.is_symlink() {
                    return Err(NotImported("importDirLink", e.path().display().to_string()));
                }
                if ft.is_dir() {
                    todo.push((e.path(), rel.join(e.file_name())));
                } else if ft.is_file() {
                    let len = e.metadata().map_err(io)?.len();
                    bytes += len;
                    files.push((e.path(), rel.join(e.file_name()), len));
                    if files.len() > most_files || bytes > most_bytes {
                        return Err(big());
                    }
                }
                // (Anything else, a pipe or a device, is no save: it stays out.)
            }
        }
    }
    if files.is_empty() {
        return Err(NotImported("importDirNone", String::new()));
    }
    if into.exists() {
        return Err(NotImported("sdBadName", String::new()));
    }
    let stage = into.with_file_name(format!(".{}.importing", into.file_name().unwrap_or_default().to_string_lossy()));
    let _ = fs::remove_dir_all(&stage);
    let res = (|| -> Result<(), NotImported> {
        for f in &folders {
            fs::create_dir_all(stage.join(f)).map_err(io)?;
        }
        for (from, rel, len) in &files {
            let mut input = fs::File::open(from).map_err(io)?;
            let mut out = fs::OpenOptions::new().write(true).create_new(true).open(stage.join(rel)).map_err(io)?;
            let n = std::io::copy(&mut std::io::Read::take(&mut input, len + 1), &mut out).map_err(io)?;
            if n != *len {
                return Err(NotImported("importDirChanged", rel.display().to_string()));
            }
            if let Ok(t) = input.metadata().and_then(|m| m.modified()) {
                let _ = out.set_modified(t);
            }
        }
        fs::rename(&stage, into).map_err(io)
    })();
    if let Err(e) = res {
        let _ = fs::remove_dir_all(&stage);
        return Err(e);
    }
    Ok((files.len(), bytes, src.level))
}

/// The data folders another launcher of the family keeps on this computer, each where it holds a
/// title's saves: the one its settings file launcher-config.json names (`paths.dataDir`, the
/// folder its player chose; nothing else of the file is read) and its folder `data` beside that
/// file. Such a launcher keeps the file in a folder named by its app's id: under the user's
/// settings ($XDG_CONFIG_HOME, ~/.config), and, run for Windows in one of this launcher's
/// prefixes, under AppData/Roaming there (a Windows path in it is read as the prefix's drive C:,
/// or Z: as the root). And the folders `data` under $XDG_DATA_HOME (~/.local/share/<its name>/data)
/// that a runtime or its launcher takes by itself. Not this launcher's own. Each with a name to tell
/// it apart by: the folder holding it, with the data folder's name behind it where that is not
/// `data`, and the fork before it where it lies in a prefix.
pub fn found_elsewhere(state: &Path, home: &Path) -> Vec<(String, PathBuf)> {
    let xdg = |var: &str, rel: &str| std::env::var(var).ok().filter(|v| v.starts_with('/')).map(PathBuf::from).unwrap_or_else(|| home.join(rel));
    found_elsewhere_in(state, &xdg("XDG_CONFIG_HOME", ".config"), &xdg("XDG_DATA_HOME", ".local/share"))
}
/// The same, looked for again at most every few seconds (the tab is drawn many times a second).
pub fn found_elsewhere_now(state: &Path, home: &Path) -> Vec<(String, PathBuf)> {
    use std::sync::Mutex;
    use std::time::{Duration, Instant};
    static LAST: Mutex<Option<(Instant, PathBuf, Vec<(String, PathBuf)>)>> = Mutex::new(None);
    let mut last = LAST.lock().unwrap_or_else(|e| e.into_inner());
    if let Some((at, s, v)) = last.as_ref() {
        if at.elapsed() < Duration::from_secs(3) && s == state {
            return v.clone();
        }
    }
    let v = found_elsewhere(state, home);
    *last = Some((Instant::now(), state.to_path_buf(), v.clone()));
    v
}
fn found_elsewhere_in(state: &Path, config: &Path, data_home: &Path) -> Vec<(String, PathBuf)> {
    let mut places: Vec<(String, PathBuf, Option<PathBuf>)> = Vec::new();
    for app in sub_names(config) {
        places.push((app.clone(), config.join(&app), None));
    }
    for app in sub_names(data_home) {
        places.push((app.clone(), data_home.join(&app), None));
    }
    let pre = state.join("prefixes");
    for fork in sub_names(&pre) {
        for runner in sub_names(&pre.join(&fork)) {
            let mut base = pre.join(&fork).join(&runner);
            if base.join("pfx").is_dir() {
                base = base.join("pfx");
            }
            let users = base.join("drive_c/users");
            for user in sub_names(&users) {
                let roaming = users.join(&user).join("AppData/Roaming");
                for app in sub_names(&roaming) {
                    places.push((format!("{} · {}", fork, app), roaming.join(&app), Some(base.clone())));
                }
            }
        }
    }
    // (What the launcher keeps is its own, but for its prefixes.)
    let own = |p: &Path| within(p, state) && !within(p, &state.join("prefixes"));
    let mut out: Vec<(String, PathBuf)> = Vec::new();
    for (label, dir, prefix) in places {
        if own(&dir) {
            continue;
        }
        let mut named = None;
        let file = dir.join("launcher-config.json");
        if fs::metadata(&file).map(|m| m.is_file() && m.len() <= 1 << 20).unwrap_or(false) {
            if let Some(v) = fs::read_to_string(&file).ok().and_then(|t| serde_json::from_str::<serde_json::Value>(t.trim_start_matches('\u{feff}')).ok()) {
                named = v["paths"]["dataDir"].as_str().and_then(|s| unix_path(s.trim(), prefix.as_deref()));
            }
        }
        for data in named.into_iter().chain(std::iter::once(dir.join("data"))) {
            if !holds_saves(&data) || out.iter().any(|(_, p)| *p == data) || own(&data) {
                continue;
            }
            let leaf = data.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
            let mut name = if leaf == "data" { label.clone() } else { format!("{} · {}", label, leaf) };
            let mut n = 1;
            while out.iter().any(|(l, _)| *l == name) {
                n += 1;
                name = format!("{} ({})", if leaf == "data" { label.clone() } else { format!("{} · {}", label, leaf) }, n);
            }
            out.push((name, data));
        }
    }
    out
}

/// A path as a launcher's settings name it, here: a path from the root as it is; in a prefix, a
/// Windows path on C: in the prefix's drive_c, and one on Z: from the root. Else none.
fn unix_path(s: &str, prefix: Option<&Path>) -> Option<PathBuf> {
    if s.starts_with('/') {
        return Some(PathBuf::from(s));
    }
    let b = s.as_bytes();
    if b.len() < 3 || b[1] != b':' || !(b[2] == b'\\' || b[2] == b'/') {
        return None;
    }
    let rest: Vec<&str> = s[3..].split(['\\', '/']).filter(|p| !p.is_empty()).collect();
    if rest.iter().any(|p| *p == "..") {
        return None;
    }
    let root = match (b[0].to_ascii_lowercase(), prefix) {
        (b'c', Some(p)) => p.join("drive_c"),
        (b'z', _) => PathBuf::from("/"),
        _ => return None,
    };
    Some(rest.iter().fold(root, |acc, p| acc.join(p)))
}

/// Saves a runtime already has on this computer: the data folders in the forks' prefixes
/// (<prefix>/drive_c/users/<user>/AppData/Local/<name>/data and data-*).
pub fn found_in_prefixes(state: &Path) -> Vec<(String, PathBuf)> {
    let mut out = Vec::new();
    let pre = state.join("prefixes");
    for fork in sub_names(&pre) {
        for runner in sub_names(&pre.join(&fork)) {
            let mut base = pre.join(&fork).join(&runner);
            if base.join("pfx").is_dir() {
                base = base.join("pfx");
            }
            let users = base.join("drive_c/users");
            for user in sub_names(&users) {
                let local = users.join(&user).join("AppData/Local");
                for app in sub_names(&local) {
                    for d in sub_names(&local.join(&app)) {
                        if d == "data" || d.starts_with("data-") {
                            let p = local.join(&app).join(&d);
                            if !save_titles(&p).is_empty() {
                                out.push((format!("{} · {}/{}", fork, app, d), p));
                            }
                        }
                    }
                }
            }
        }
    }
    out
}

/// What a save slot says of itself (the header of its file, "ASAV"): the mission it was saved in,
/// when, how far the story is, and whether the game saved it by itself.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Slot {
    pub title: String,
    pub time: i64,
    pub percent: f32,
    pub auto: bool,
    /// Its container (SARC00NN~<hash>), and its version (v<k>).
    pub container: String,
    pub version: u32,
}

/// A slot's header, read only (little-endian): +0x20 the time (u32, Unix), +0x28 the title
/// (UTF-16, padded with zeros), +0x158 the completion in percent (f32), +0x15c 15 for an autosave.
pub fn read_slot(b: &[u8]) -> Option<Slot> {
    if b.len() < 0x160 || &b[..4] != b"ASAV" {
        return None;
    }
    let u32_at = |i: usize| u32::from_le_bytes([b[i], b[i + 1], b[i + 2], b[i + 3]]);
    let units: Vec<u16> = b[0x28..0x158].chunks(2).map(|c| u16::from_le_bytes([c[0], c[1]])).take_while(|u| *u != 0).take(64).collect();
    let title = String::from_utf16_lossy(&units).trim().to_string();
    let percent = f32::from_le_bytes([b[0x158], b[0x159], b[0x15a], b[0x15b]]);
    let percent = if percent.is_finite() { percent.clamp(0.0, 100.0) } else { 0.0 };
    Some(Slot { title, time: u32_at(0x20) as i64, percent, auto: u32_at(0x15c) == 15, ..Default::default() })
}

/// The newest slot in a data folder: of every container SARC00NN~<hash> under
/// <title id>/saves/<user>/<configuration>/, its newest version v<k>, its file 0; the newest by
/// the time it says. Only the first bytes of each are read; nothing is written.
pub fn newest_slot(data: &Path) -> Option<Slot> {
    let mut best: Option<Slot> = None;
    for s in all_slots(data) {
        if best.as_ref().map(|b| s.time > b.time).unwrap_or(true) {
            best = Some(s);
        }
    }
    best
}

/// Every slot in a data folder, each in its newest version, as newest_slot reads them.
pub fn all_slots(data: &Path) -> Vec<Slot> {
    let mut out = Vec::new();
    for t in save_titles(data) {
        let saves = data.join(&t).join("saves");
        for u in sub_names(&saves).into_iter().filter(|u| hex(u, 16)) {
            for conf in sub_names(&saves.join(&u)) {
                let at = saves.join(&u).join(&conf);
                for cont in save_containers(&at).into_iter().filter(|c| c.to_ascii_uppercase().starts_with("SARC")) {
                    let newest = sub_names(&at.join(&cont)).into_iter().filter_map(|v| v.strip_prefix('v').and_then(|n| n.parse::<u32>().ok())).max();
                    let Some(k) = newest else { continue };
                    let file = at.join(&cont).join(format!("v{}", k)).join("0");
                    let mut head = vec![0u8; 0x160];
                    let ok = fs::File::open(&file).and_then(|mut f| std::io::Read::read_exact(&mut f, &mut head)).is_ok();
                    if let Some(mut s) = ok.then(|| read_slot(&head)).flatten() {
                        s.container = cont.clone();
                        s.version = k;
                        out.push(s);
                    }
                }
            }
        }
    }
    out
}

// ---- Skipping the prologue: the save after it, put in as a new slot ----

/// The slots of the game: SARC0000 to SARC0014 by hand, SARC0015 the game's own (autosave).
pub const SLOTS: u32 = 16;
pub const AUTOSAVE_SLOT: u32 = 15;

/// A save shipped with the package (saves-template/after-prologue): the path from
/// the template's root to the folder holding it (where the template is laid out as a data folder
/// is: <title>/saves/<user>/<configuration>), its newest version and what its header says.
#[derive(Clone, Debug)]
pub struct Template {
    pub rel: Option<PathBuf>,
    pub version: PathBuf,
    pub slot: Slot,
}

/// The container's folder name as the runtime makes it: the name, `~`, and the 64-bit FNV-1a
/// hash of the name (Palmline's xgamesave.rs, container_dir).
pub fn container_folder(name: &str) -> String {
    let hash = name.bytes().fold(0xcbf2_9ce4_8422_2325_u64, |h, b| (h ^ u64::from(b)).wrapping_mul(0x100_0000_01b3));
    format!("{}~{:016x}", name, hash)
}
/// The slot number of a container's folder (SARC00NN~…).
fn slot_number(folder: &str) -> Option<u32> {
    let up = folder.to_ascii_uppercase();
    let rest = up.strip_prefix("SARC")?;
    let (n, _) = rest.split_once('~')?;
    (n.len() == 4 && n.chars().all(|c| c.is_ascii_digit())).then(|| n.parse().ok()).flatten()
}
fn newest_version(container: &Path) -> Option<PathBuf> {
    let k = sub_names(container).into_iter().filter_map(|v| v.strip_prefix('v').and_then(|n| n.parse::<u32>().ok())).max()?;
    Some(container.join(format!("v{}", k)))
}
fn head_of(file: &Path) -> Option<Vec<u8>> {
    let mut head = vec![0u8; 0x160];
    fs::File::open(file).and_then(|mut f| std::io::Read::read_exact(&mut f, &mut head)).ok()?;
    Some(head)
}

/// The last four folders of a slot's parent where they are a data folder's
/// <title id>/saves/<user>/<configuration>: where the slot goes in a save profile, however deep
/// the template lies (and whatever folders are around it).
fn data_rel(conf: &Path) -> Option<PathBuf> {
    let names: Vec<String> = conf.components().map(|c| c.as_os_str().to_string_lossy().into_owned()).collect();
    let k = names.len().checked_sub(4)?;
    let tail = &names[k..];
    (hex(&tail[0], 8) && tail[1].eq_ignore_ascii_case("saves") && hex(&tail[2], 16) && !tail[3].is_empty()).then(|| tail.iter().collect())
}

/// The save after the prologue in a template folder: the newest slot container found in it
/// (a few levels deep), with its manifest and its file 0. Nothing is written.
pub fn find_template(dir: &Path) -> Option<Template> {
    let mut best: Option<Template> = None;
    let mut todo = vec![(dir.to_path_buf(), 0usize)];
    while let Some((d, depth)) = todo.pop() {
        for n in sub_names(&d) {
            let p = d.join(&n);
            if slot_number(&n).is_some() {
                let Some(v) = newest_version(&p) else { continue };
                if !v.join("manifest").is_file() {
                    continue;
                }
                let Some(slot) = head_of(&v.join("0")).and_then(|h| read_slot(&h)) else { continue };
                let rel = data_rel(&d);
                if best.as_ref().map(|b| slot.time > b.slot.time).unwrap_or(true) {
                    best = Some(Template { rel, version: v, slot: Slot { container: n.clone(), ..slot } });
                }
            } else if depth < 12 {
                todo.push((p, depth + 1));
            }
        }
    }
    best
}

/// What skipping the prologue did.
#[derive(Clone, Debug, PartialEq)]
pub enum Prologue {
    /// The newest save is past the prologue already (its percent): nothing done.
    Past(f32),
    /// The template is in, as this new slot folder.
    Copied(PathBuf),
    /// The template is in a slot already (this container), put in at an earlier start.
    There(String),
    /// Every slot is taken: nothing done.
    NoFreeSlot,
    /// No folder for the saves is known yet: nothing done.
    NoPlace,
    Failed(String),
}

/// Before a start: where the save profile `data` has no save, or its newest is still in the
/// prologue (a completion below the template's), the template is put in as a new slot. A slot
/// that is there is never written, renamed or removed.
pub fn skip_prologue(data: &Path, t: &Template) -> Prologue {
    let slots = all_slots(data);
    if let Some(n) = slots.iter().max_by_key(|s| s.time) {
        if n.percent >= t.slot.percent {
            return Prologue::Past(n.percent);
        }
    }
    // (Put in before and not played on since: not a second time. Its own time stays the
    // template's, so a newer save in the prologue would otherwise bring it in at every start.)
    if let Some(s) = slots.iter().find(|s| s.title == t.slot.title && s.time == t.slot.time && s.percent == t.slot.percent) {
        return Prologue::There(s.container.clone());
    }
    // (Where the slots go: as the template is laid out, else beside the profile's own slots.)
    let conf = match &t.rel {
        Some(rel) => data.join(rel),
        None => {
            let mut found = None;
            for title in save_titles(data) {
                let saves = data.join(&title).join("saves");
                for u in sub_names(&saves).into_iter().filter(|u| hex(u, 16)) {
                    if let Some(c) = sub_names(&saves.join(&u)).first() {
                        found.get_or_insert(saves.join(&u).join(c));
                    }
                }
            }
            match found {
                Some(c) => c,
                None => return Prologue::NoPlace,
            }
        }
    };
    if !data.is_dir() {
        return Prologue::NoPlace;
    }
    let used: Vec<u32> = sub_names(&conf).iter().filter_map(|n| slot_number(n)).collect();
    // (The template's own slot where it is free; else the first free one kept for the player's
    // saves, never the game's own autosave slot taken for another.)
    // (A template saved in the autosave slot goes into a slot of the player's: never SARC0015.)
    let own = slot_number(&t.slot.container).unwrap_or(0);
    let mut order: Vec<u32> = if own < SLOTS && own != AUTOSAVE_SLOT { vec![own] } else { Vec::new() };
    order.extend((0..SLOTS).filter(|n| *n != AUTOSAVE_SLOT));
    let Some(n) = order.into_iter().find(|n| !used.contains(n)) else { return Prologue::NoFreeSlot };
    match put_slot(&conf, t, n, own) {
        Ok(p) => Prologue::Copied(p),
        Err(e) => Prologue::Failed(e.to_string()),
    }
}

/// The template's newest version written as slot `n` (SARC00NN, v1) beside the others: its
/// files copied, the manifest's name (and display name, where it was the name) made the new
/// one, and the slot number in the header's +0x15c where the template has its own there. Made in
/// a folder of its own first and then renamed into place, so the game never sees half of it.
pub(crate) fn put_slot(conf: &Path, t: &Template, n: u32, own: u32) -> std::io::Result<PathBuf> {
    let name = format!("SARC{:04}", n);
    let to = conf.join(container_folder(&name));
    if to.exists() {
        return Err(std::io::Error::new(std::io::ErrorKind::AlreadyExists, "slot taken"));
    }
    fs::create_dir_all(conf)?;
    // (No `~` in it: the runtime takes only such folders for containers.)
    let stage = conf.join(format!(".launcher-{}-{}", name, std::process::id()));
    let _ = fs::remove_dir_all(&stage);
    let v1 = stage.join("v1");
    fs::create_dir_all(&v1)?;
    let made = (|| -> std::io::Result<()> {
        for e in fs::read_dir(&t.version)?.flatten() {
            if e.file_type()?.is_file() {
                fs::copy(e.path(), v1.join(e.file_name()))?;
            }
        }
        let m = fs::read(v1.join("manifest"))?;
        let mut names = Vec::new();
        let mut rest = &m[..];
        while rest.len() >= 4 {
            let len = u32::from_le_bytes([rest[0], rest[1], rest[2], rest[3]]) as usize;
            let s = rest.get(4..4 + len).ok_or_else(|| std::io::Error::new(std::io::ErrorKind::InvalidData, "manifest"))?;
            names.push(String::from_utf8_lossy(s).into_owned());
            rest = &rest[4 + len..];
        }
        if names.len() < 2 {
            return Err(std::io::Error::new(std::io::ErrorKind::InvalidData, "manifest"));
        }
        let old = names[0].clone();
        names[0] = name.clone();
        if names[1] == old {
            names[1] = name.clone();
        }
        let mut out = Vec::new();
        for s in &names {
            out.extend_from_slice(&(s.len() as u32).to_le_bytes());
            out.extend_from_slice(s.as_bytes());
        }
        fs::write(v1.join("manifest"), out)?;
        // (The header's slot number, where the template's is its own slot's.)
        let data = v1.join("0");
        let mut b = fs::read(&data)?;
        if n != own && b.len() >= 0x160 && u32::from_le_bytes([b[0x15c], b[0x15d], b[0x15e], b[0x15f]]) == own {
            b[0x15c..0x160].copy_from_slice(&n.to_le_bytes());
            fs::write(&data, b)?;
        }
        Ok(())
    })();
    if let Err(e) = made {
        let _ = fs::remove_dir_all(&stage);
        return Err(e);
    }
    if to.exists() {
        let _ = fs::remove_dir_all(&stage);
        return Err(std::io::Error::new(std::io::ErrorKind::AlreadyExists, "slot taken"));
    }
    fs::rename(&stage, &to)?;
    Ok(to)
}

#[cfg(test)]
mod tests {
    use super::*;
    /// A slot file's first bytes as the game writes them.
    pub fn slot_bytes(title: &str, time: u32, percent: f32, auto: bool) -> Vec<u8> {
        let mut b = vec![0u8; 0x200];
        b[..4].copy_from_slice(b"ASAV");
        b[0x20..0x24].copy_from_slice(&time.to_le_bytes());
        for (i, u) in title.encode_utf16().enumerate() {
            b[0x28 + i * 2..0x2a + i * 2].copy_from_slice(&u.to_le_bytes());
        }
        b[0x158..0x15c].copy_from_slice(&percent.to_le_bytes());
        b[0x15c..0x160].copy_from_slice(&(if auto { 15u32 } else { 0 }).to_le_bytes());
        b
    }
    #[test]
    fn slots() {
        let s = read_slot(&slot_bytes("Company Cars", 1_764_115_200, 70.3, true)).unwrap();
        assert_eq!((s.title.as_str(), s.time, s.auto), ("Company Cars", 1_764_115_200, true));
        assert!((s.percent - 70.3).abs() < 0.01);
        assert_eq!(read_slot(b"ASAV"), None);
        assert_eq!(read_slot(&[0u8; 0x200]), None);
        let t = std::env::temp_dir().join(format!("vl-slots-{}", std::process::id()));
        let _ = fs::remove_dir_all(&t);
        let base = t.join(format!("7952987A/saves/{}/00000000-0000-0000-0000-00007952987a", SAVE_USER));
        for (cont, v, title, time, pct) in [("SARC0015~0123456789ABCDEF", 3, "Autosave", 200u32, 41.0f32), ("SARC0001~0123456789ABCDEF", 1, "Old", 100, 12.0), ("SARC0001~0123456789ABCDEF", 2, "Company Cars", 300, 70.3)] {
            let d = base.join(cont).join(format!("v{}", v));
            fs::create_dir_all(&d).unwrap();
            fs::write(d.join("0"), slot_bytes(title, time, pct, cont.starts_with("SARC0015"))).unwrap();
        }
        let n = newest_slot(&t).unwrap();
        assert_eq!((n.title.as_str(), n.version, n.container.as_str()), ("Company Cars", 2, "SARC0001~0123456789ABCDEF"));
        assert_eq!(newest_slot(&t.join("nothing")), None);
        let _ = fs::remove_dir_all(&t);
    }
    /// A slot container as the runtime writes it: SARC00NN~<hash>/v<k>/ with 0 (the header with
    /// its slot number at +0x15c), 1 and the manifest.
    fn slot_at(conf: &Path, n: u32, v: u32, title: &str, time: u32, percent: f32) -> PathBuf {
        let name = format!("SARC{:04}", n);
        let d = conf.join(container_folder(&name)).join(format!("v{}", v));
        fs::create_dir_all(&d).unwrap();
        let mut b = slot_bytes(title, time, percent, false);
        b[0x15c..0x160].copy_from_slice(&n.to_le_bytes());
        fs::write(d.join("0"), b).unwrap();
        fs::write(d.join("1"), b"header").unwrap();
        let mut m = Vec::new();
        for s in [name.as_str(), name.as_str(), "Save Game Data", "Save Game Header"] {
            m.extend_from_slice(&(s.len() as u32).to_le_bytes());
            m.extend_from_slice(s.as_bytes());
        }
        fs::write(d.join("manifest"), m).unwrap();
        d
    }
    /// Every file under a folder with its bytes, to see that nothing that was there changed.
    fn all_files(dir: &Path) -> Vec<(PathBuf, Vec<u8>)> {
        let mut out = Vec::new();
        let mut todo = vec![dir.to_path_buf()];
        while let Some(d) = todo.pop() {
            for e in fs::read_dir(&d).into_iter().flatten().flatten() {
                if e.path().is_dir() {
                    todo.push(e.path());
                } else {
                    out.push((e.path(), fs::read(e.path()).unwrap()));
                }
            }
        }
        out.sort();
        out
    }

    #[test]
    fn skipping_the_prologue() {
        let t = std::env::temp_dir().join(format!("vl-prologue-{}", std::process::id()));
        let _ = fs::remove_dir_all(&t);
        let rel = format!("7952987A/saves/{}/00000000-0000-0000-0000-00007952987a", SAVE_USER);
        // The template: the save after the prologue (3.5 %), slot 0, laid out as a data folder.
        let tdir = t.join("package/saves-template/after-prologue");
        slot_at(&tdir.join(&rel), 0, 2, "After the prologue", 500, 3.5);
        let tpl = find_template(&tdir).unwrap();
        assert_eq!(tpl.slot.container, container_folder("SARC0000"));
        assert_eq!(tpl.rel.as_deref(), Some(Path::new(&rel)));
        assert!((tpl.slot.percent - 3.5).abs() < 0.01);
        assert!(find_template(&t.join("nothing")).is_none());
        assert_eq!(container_folder("SARC0000"), "SARC0000~f3a9b4e1a0576c96");
        assert_eq!(container_folder("SARC0015"), "SARC0015~f3ad35e1a05a7da0");

        // No save at all: the template comes in as its own slot.
        let a = t.join("a");
        fs::create_dir_all(&a).unwrap();
        let Prologue::Copied(p) = skip_prologue(&a, &tpl) else { panic!() };
        assert_eq!(p, a.join(&rel).join("SARC0000~f3a9b4e1a0576c96"));
        let n = newest_slot(&a).unwrap();
        assert_eq!((n.title.as_str(), n.version), ("After the prologue", 1));
        assert_eq!(fs::read(p.join("v1/manifest")).unwrap(), fs::read(tpl.version.join("manifest")).unwrap());
        // (And not twice: it is past the prologue now.)
        assert!(matches!(skip_prologue(&a, &tpl), Prologue::Past(_)));

        // The newest save still in the prologue: a new slot beside it, the old one untouched.
        let b = t.join("b");
        slot_at(&b.join(&rel), 0, 1, "Prologue", 100, 1.0);
        slot_at(&b.join(&rel), 15, 4, "Autosave", 200, 2.0);
        let before = all_files(&b);
        let Prologue::Copied(p) = skip_prologue(&b, &tpl) else { panic!() };
        assert_eq!(p.file_name().unwrap().to_string_lossy(), container_folder("SARC0001"));
        let m = fs::read(p.join("v1/manifest")).unwrap();
        assert!(m.windows(8).filter(|w| w == b"SARC0001").count() == 2 && !m.windows(8).any(|w| w == b"SARC0000"));
        let h = fs::read(p.join("v1/0")).unwrap();
        assert_eq!(u32::from_le_bytes([h[0x15c], h[0x15d], h[0x15e], h[0x15f]]), 1);
        assert_eq!(read_slot(&h).unwrap().title, "After the prologue");
        let after: Vec<_> = all_files(&b).into_iter().filter(|(f, _)| !f.starts_with(&p)).collect();
        assert_eq!(before, after);
        assert!(!fs::read_dir(b.join(&rel)).unwrap().flatten().any(|e| e.file_name().to_string_lossy().starts_with(".launcher-")));
        // (A newer save in the prologue after that: the template is in already, not a second time.)
        slot_at(&b.join(&rel), 2, 1, "Prologue again", 1000, 0.5);
        let before = all_files(&b);
        assert_eq!(skip_prologue(&b, &tpl), Prologue::There(container_folder("SARC0001")));
        assert_eq!(all_files(&b), before);

        // The newest save past the prologue: nothing.
        let c = t.join("c");
        slot_at(&c.join(&rel), 3, 1, "Later", 900, 12.0);
        let before = all_files(&c);
        assert!(matches!(skip_prologue(&c, &tpl), Prologue::Past(p) if (p - 12.0).abs() < 0.01));
        assert_eq!(all_files(&c), before);

        // Every slot taken (and the newest in the prologue): nothing written, nothing removed.
        let d = t.join("d");
        for k in 0..SLOTS {
            slot_at(&d.join(&rel), k, 1, "Prologue", 100 + k, 1.0);
        }
        let before = all_files(&d);
        assert_eq!(skip_prologue(&d, &tpl), Prologue::NoFreeSlot);
        assert_eq!(all_files(&d), before);

        // A data folder that is not there: no place.
        assert_eq!(skip_prologue(&t.join("missing"), &tpl), Prologue::NoPlace);

        // A template saved in the autosave slot (SARC0015), unpacked deep (a path of over 1500
        // signs, a folder of its own around the data folder): it goes into SARC0000, never 15.
        let mut deep = t.join("deep");
        for i in 0..48 {
            deep = deep.join(format!("a folder with a rather long name {:02}", i));
        }
        let tdir = deep.join("saves-template/after-prologue");
        let mut b = slot_bytes("After the prologue", 500, 3.5, true);
        b[0x15c..0x160].copy_from_slice(&15u32.to_le_bytes());
        let v = slot_at(&tdir.join("data").join(&rel), 15, 3, "After the prologue", 500, 3.5);
        fs::write(v.join("0"), &b).unwrap();
        assert!(tdir.to_string_lossy().len() > 1500);
        let tpl15 = find_template(&tdir).unwrap();
        assert_eq!(tpl15.rel.as_deref(), Some(Path::new(&rel)));
        assert_eq!(tpl15.slot.container, container_folder("SARC0015"));
        let e = t.join("e");
        fs::create_dir_all(&e).unwrap();
        let Prologue::Copied(p) = skip_prologue(&e, &tpl15) else { panic!() };
        assert_eq!(p, e.join(&rel).join(container_folder("SARC0000")));
        let h = fs::read(p.join("v1/0")).unwrap();
        assert_eq!(u32::from_le_bytes([h[0x15c], h[0x15d], h[0x15e], h[0x15f]]), 0);
        assert!(!read_slot(&h).unwrap().auto);
        // (With SARC0000 taken, the next of the player's; the autosave slot stays free.)
        let f = t.join("f");
        slot_at(&f.join(&rel), 0, 1, "Prologue", 100, 1.0);
        let Prologue::Copied(p) = skip_prologue(&f, &tpl15) else { panic!() };
        assert_eq!(p.file_name().unwrap().to_string_lossy(), container_folder("SARC0001"));
        assert!(!f.join(&rel).join(container_folder("SARC0015")).exists());
        // (Every one of SARC0000–0014 taken and 15 free: still no free slot, 15 is not used.)
        let g = t.join("g");
        for k in 0..AUTOSAVE_SLOT {
            slot_at(&g.join(&rel), k, 1, "Prologue", 100 + k, 1.0);
        }
        assert_eq!(skip_prologue(&g, &tpl15), Prologue::NoFreeSlot);
        assert!(!g.join(&rel).join(container_folder("SARC0015")).exists());
        let _ = fs::remove_dir_all(&t);
    }

    fn mk(root: &Path, p: &str) {
        let d = root.join(p);
        fs::create_dir_all(&d).unwrap();
        if p.ends_with("/v1") {
            fs::write(d.join("0"), b"save").unwrap();
        }
    }
    #[test]
    fn every_shape() {
        let t = std::env::temp_dir().join(format!("vl-shapes-{}", std::process::id()));
        let _ = fs::remove_dir_all(&t);
        let u = SAVE_USER;
        let c = "Slot~0123456789ABCDEF/v1";
        mk(&t, &format!("ok/1A2B3C4D/saves/{u}/default/{c}"));
        mk(&t, &format!("user/1A2B3C4D/saves/0009000000000002/default/{c}"));
        mk(&t, "empty");
        mk(&t, &format!("deeper/inner/1A2B3C4D/saves/{u}/default/{c}"));
        mk(&t, &format!("above-title/saves/{u}/default/{c}"));
        mk(&t, &format!("above-saves/{u}/default/{c}"));
        mk(&t, &format!("above-user/default/{c}"));
        mk(&t, &format!("above-config/{c}"));
        mk(&t, &format!("several/a/1A2B3C4D/saves/{u}/default/{c}"));
        mk(&t, &format!("several/b/1A2B3C4D/saves/{u}/default/{c}"));
        mk(&t, "none");
        fs::write(t.join("none/readme.txt"), b"x").unwrap();
        mk(&t, &format!("stray/1A2B3C4D/saves/{u}/default/{c}"));
        mk(&t, &format!("stray/old/1A2B3C4D/saves/{u}/default/{c}"));
        let k = |n: &str| shape(&t.join(n));
        assert_eq!(k("ok").kind, "ok");
        assert_eq!(k("user").kind, "user");
        assert_eq!(k("empty").kind, "empty");
        let d = k("deeper");
        assert_eq!((d.kind.as_str(), d.inner.as_str()), ("deeper", "inner"));
        assert_eq!(d.data, t.join("deeper/inner"));
        assert_eq!((k("above-title").kind, k("above-title").level), ("above".into(), "title".into()));
        assert_eq!(k("above-saves").level, "saves");
        assert_eq!(k("above-user").level, "user");
        assert_eq!(k("above-config").level, "config");
        assert_eq!(k("several").found, vec!["a".to_string(), "b".to_string()]);
        assert_eq!(k("none").kind, "none");
        assert_eq!(k("stray").strays, vec!["old".to_string()]);
        // Put right: a level too many, and one too few.
        let s = k("deeper");
        let f = get_fix(&t.join("deeper"), &s, "", None);
        assert!(f.can);
        repair(&t.join("deeper"), &f, &t.join("backups/deeper"), 10).unwrap();
        assert_eq!(k("deeper").kind, "ok");
        let s = k("above-saves");
        assert_eq!(get_fix(&t.join("above-saves"), &s, "", None).why, "fixWhyTitle");
        let f = get_fix(&t.join("above-saves"), &s, "1A2B3C4D", None);
        repair(&t.join("above-saves"), &f, &t.join("backups/above"), 10).unwrap();
        assert_eq!(k("above-saves").kind, "ok");
        assert_eq!(get_fix(&t.join("above-config"), &k("above-config"), "1A2B3C4D", None).why, "fixWhyConfig");
        // A backup, unchanged a second time, and brought back.
        let place = t.join("backups/ok");
        let b = backup(&t.join("ok"), &place, 10, false);
        assert_eq!(b.state, "made");
        assert_eq!(backup(&t.join("ok"), &place, 10, false).state, "same");
        let file = t.join(format!("ok/1A2B3C4D/saves/{u}/default/{c}/0"));
        fs::write(&file, b"changed").unwrap();
        let (dir, m) = backups(&place).into_iter().next().unwrap();
        restore(&dir, &m, &t.join("ok"), &place, 10).unwrap();
        assert_eq!(fs::read(&file).unwrap(), b"save");
        // Out and in again.
        let z = t.join("out.zip");
        assert_eq!(export_zip(&t.join("ok"), &z).unwrap(), 1);
        assert_eq!(import_zip(&z, &t.join("imported")).unwrap(), 1);
        assert_eq!(k("imported").kind, "ok");
        let _ = fs::remove_dir_all(&t);
    }
}

#[cfg(test)]
mod import_dir_tests {
    use super::*;

    fn mk(root: &Path, p: &str) {
        let d = root.join(p);
        fs::create_dir_all(&d).unwrap();
        if p.ends_with("/v1") {
            fs::write(d.join("0"), b"save").unwrap();
        }
    }

    #[test]
    fn a_folder_imported_and_other_launchers_found() {
        let t = std::env::temp_dir().join(format!("vl-import-dir-{}", std::process::id()));
        let _ = fs::remove_dir_all(&t);
        let u = SAVE_USER;
        let g = "00000000-0000-0000-0000-00006a1b2c3d";
        let c = "SARC0001~0123456789abcdef/v1";
        mk(&t, &format!("Other/data/7952987A/saves/{u}/{g}/{c}"));
        mk(&t, "Other/data/7952987A/storage");
        fs::write(t.join("Other/data/stalls.log"), b"log").unwrap();
        let data = t.join("Other/data");
        let sv = data.join("7952987A/saves");
        let into = t.join("saves");
        fs::create_dir_all(&into).unwrap();
        // Every level the saves can be chosen at: laid out as a runtime reads them, the log left out.
        let cases = [(data.clone(), "data"), (data.join("7952987A"), "title"), (sv.clone(), "saves"), (sv.join(u), "user"), (sv.join(u).join(g), "config"), (t.join("Other"), "data")];
        for (i, (dir, level)) in cases.iter().enumerate() {
            let to = into.join(format!("n{}", i));
            let (n, _, l) = import_dir(dir, &to, "", 100, 1 << 20).unwrap();
            assert_eq!((n, l), (1, *level));
            assert_eq!(shape(&to).kind, "ok");
            assert_eq!(fs::read(to.join(format!("7952987A/saves/{u}/{g}/{c}/0"))).unwrap(), b"save");
            assert!(!to.join("stalls.log").exists());
        }
        assert_eq!(import_name(&sv.join(u)), "Other");
        // The title's id from the game alone; a configuration's name nowhere; several; none; too much.
        mk(&t, &format!("Backup/saves/{u}/{g}/{c}"));
        assert_eq!(import_dir(&t.join("Backup"), &into.join("x"), "", 100, 1 << 20).unwrap_err().0, "fixWhyTitle");
        assert_eq!(import_dir(&t.join("Backup"), &into.join("b"), "7952987A", 100, 1 << 20).unwrap().2, "title");
        assert_eq!(shape(&into.join("b")).kind, "ok");
        mk(&t, &format!("SARC only/{c}"));
        assert_eq!(import_dir(&t.join("SARC only"), &into.join("x"), "7952987A", 100, 1 << 20).unwrap_err().0, "fixWhyConfig");
        mk(&t, &format!("Two/one/7952987A/saves/{u}/{g}/{c}"));
        mk(&t, &format!("Two/two/7952987A/saves/{u}/{g}/{c}"));
        assert_eq!(import_dir(&t.join("Two"), &into.join("x"), "", 100, 1 << 20).unwrap_err(), NotImported("importDirSeveral", "one, two".into()));
        mk(&t, "Nothing/x");
        assert_eq!(import_dir(&t.join("Nothing"), &into.join("x"), "", 100, 1 << 20).unwrap_err().0, "importDirNone");
        assert_eq!(import_dir(&data, &into.join("x"), "", 1, 1 << 20).unwrap_err().0, "importDirBig");
        assert_eq!(import_dir(&data, &into.join("x"), "", 100, 2).unwrap_err().0, "importDirBig");
        #[cfg(unix)]
        {
            let link = sv.join(u).join(g).join("SARC0009~0123456789abcdef");
            std::os::unix::fs::symlink(t.join("Nothing"), &link).unwrap();
            assert_eq!(import_dir(&data, &into.join("x"), "", 100, 1 << 20).unwrap_err().0, "importDirLink");
            fs::remove_file(&link).unwrap();
        }
        assert!(!into.join("x").exists() && !into.join(".x.importing").exists());
        assert_eq!(fs::read(data.join(format!("7952987A/saves/{u}/{g}/{c}/0"))).unwrap(), b"save");
        // Another launcher's data folders: named in its settings, beside them, its runtime's own, in a prefix.
        let config = t.join("config");
        let share = t.join("share");
        let state = share.join("victory-launcher");
        mk(&t, &format!("elsewhere/Chosen/7952987A/saves/{u}/{g}/{c}"));
        fs::create_dir_all(config.join("otherlauncher")).unwrap();
        fs::write(config.join("otherlauncher/launcher-config.json"), format!("\u{feff}{{\"paths\":{{\"dataDir\":{:?}}}}}", t.join("elsewhere/Chosen").display().to_string())).unwrap();
        mk(&t, &format!("config/app.some.launcher/data/7952987A/saves/{u}/{g}/{c}"));
        fs::create_dir_all(config.join("broken")).unwrap();
        fs::write(config.join("broken/launcher-config.json"), "{ \"paths\": ").unwrap();
        mk(&t, &format!("share/larp/data/7952987A/saves/{u}/{g}/{c}"));
        mk(&t, &format!("share/victory-launcher/data/7952987A/saves/{u}/{g}/{c}"));
        let roaming = state.join("prefixes/fork/proton/pfx/drive_c/users/steamuser/AppData/Roaming/app.some.launcher");
        fs::create_dir_all(&roaming).unwrap();
        fs::write(roaming.join("launcher-config.json"), r#"{"paths":{"dataDir":"C:\\Games\\Picked Data"}}"#).unwrap();
        mk(&state, &format!("prefixes/fork/proton/pfx/drive_c/Games/Picked Data/7952987A/saves/{u}/{g}/{c}"));
        let found = found_elsewhere_in(&state, &config, &share);
        let names: Vec<&str> = found.iter().map(|(n, _)| n.as_str()).collect();
        assert_eq!(names, vec!["app.some.launcher", "otherlauncher · Chosen", "larp", "fork · app.some.launcher · Picked Data"]);
        let (n, _, _) = import_dir(&found[1].1, &into.join("taken"), "", 100, 1 << 20).unwrap();
        assert_eq!((n, shape(&into.join("taken")).kind.as_str()), (1, "ok"));
        assert_eq!(unix_path("Z:\\home\\a\\data", None), Some(PathBuf::from("/home/a/data")));
        assert_eq!(unix_path("D:\\x", None), None);
        assert_eq!(unix_path("C:\\..\\x", Some(Path::new("/p"))), None);
        let _ = fs::remove_dir_all(&t);
    }
}
