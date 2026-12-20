// The game's folder: what its MicrosoftGame.config says, the copies of the game on this PC (the
// magnifier beside the game's field), and cleaning up what lies in the folder and is not the
// game's (launcher-cleanup.ps1 of the Windows launcher, by the same rules).
//
// Finding only reads. Cleaning up is the one thing the launcher ever does in the game's folder,
// and only as the player's own act after a question (a deletion is asked about twice): what is
// the game's is what the checksum list that comes with the launcher names by its path, and that
// is never touched; without a list that fits this copy closely (95 % of its files there) nothing
// is. The launcher's own folder, the runtime's and the folder the files go to stay where they lie
// inside the game's, and so do folders that are links to somewhere else.

use std::collections::{HashMap, HashSet};
use std::os::unix::fs::MetadataExt;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::sync::{Arc, Mutex};
use std::time::{Duration, Instant};

/// What MicrosoftGame.config says: the title's id, name and version, and its executables.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct GameConfig {
    pub id: String,
    pub name: String,
    pub version: String,
    pub executables: Vec<String>,
}

/// A file of the folder by its name, whatever the case of its letters (the lists and the config
/// were made on Windows, where "MicrosoftGame.Config" is "MicrosoftGame.config").
pub fn find_name(dir: &Path, name: &str) -> Option<PathBuf> {
    let exact = dir.join(name);
    if exact.exists() {
        return Some(exact);
    }
    std::fs::read_dir(dir).ok()?.flatten().map(|e| e.path()).find(|p| p.file_name().map(|n| n.to_string_lossy().eq_ignore_ascii_case(name)).unwrap_or(false))
}

/// MicrosoftGame.config in `dir`, read (None: none there, or not one).
pub fn read_config(dir: &Path) -> Option<GameConfig> {
    let file = find_name(dir, "MicrosoftGame.config")?;
    // (Such a file is a few thousand signs: one far larger is something else.)
    if std::fs::metadata(&file).ok()?.len() > 4 << 20 {
        return None;
    }
    let bytes = std::fs::read(&file).ok()?;
    Some(parse_config(&bytes))
}

pub fn parse_config(bytes: &[u8]) -> GameConfig {
    let text = if bytes.len() >= 2 && bytes[0] == 0xFF && bytes[1] == 0xFE {
        String::from_utf16_lossy(&bytes[2..].chunks(2).map(|c| u16::from_le_bytes([c[0], *c.get(1).unwrap_or(&0)])).collect::<Vec<_>>())
    } else {
        String::from_utf8_lossy(bytes).trim_start_matches('\u{feff}').to_string()
    };
    let first = |tag: &str, name: &str| attrs(&text, tag, name).into_iter().next().unwrap_or_default();
    let id = text.find("<TitleId>").and_then(|i| text[i + 9..].split('<').next()).map(|s| s.trim().to_string()).unwrap_or_else(|| first("Identity", "Name"));
    let mut name = first("ShellVisuals", "DefaultDisplayName");
    if name.is_empty() || name.starts_with("ms-resource:") {
        name = first("Identity", "Name");
    }
    let executables = attrs(&text, "Executable", "Name").into_iter().filter(|s| !s.is_empty()).collect();
    GameConfig { id, name, version: first("Identity", "Version"), executables }
}

/// Every value of the attribute `name` of the elements `tag` (`<Executable` is not
/// `<ExecutableList`, and ` Name=` not ` DisplayName=`).
fn attrs(text: &str, tag: &str, name: &str) -> Vec<String> {
    let mut out = Vec::new();
    let mut at = 0;
    let open = format!("<{}", tag);
    while let Some(i) = text[at..].find(&open) {
        let s = at + i + open.len();
        let next = text[s..].chars().next().unwrap_or('>');
        let end = text[s..].find('>').map(|e| s + e).unwrap_or(text.len());
        if next.is_whitespace() || next == '/' || next == '>' {
            let body = format!(" {}", &text[s..end]);
            let key = format!(" {}=\"", name);
            // (Whitespace before the name may be a line break or a tab.)
            let body = body.replace(['\n', '\r', '\t'], " ");
            if let Some(k) = body.find(&key) {
                let v = &body[k + key.len()..];
                out.push(v.split('"').next().unwrap_or("").replace("&amp;", "&").trim().to_string());
            }
        }
        at = end.max(s);
    }
    out
}

// ---- Finding the game ----

/// Folders of Steam to start from (each with steamapps/libraryfolders.vdf naming the others).
pub fn steam_homes(home: &Path) -> Vec<PathBuf> {
    vec![home.join(".steam/steam"), home.join(".steam/root"), home.join(".local/share/Steam"), home.join(".var/app/com.valvesoftware.Steam/.local/share/Steam"), home.join("snap/steam/common/.local/share/Steam")]
}

/// The file systems a game can lie on, from /proc/mounts: real ones (no proc, sysfs, tmpfs …),
/// the root among them.
pub fn mount_points(mounts: &str) -> Vec<PathBuf> {
    const REAL: &[&str] = &["ext2", "ext3", "ext4", "btrfs", "xfs", "f2fs", "zfs", "bcachefs", "jfs", "reiserfs", "ntfs", "ntfs3", "fuseblk", "vfat", "exfat", "hfsplus", "9p", "drvfs", "virtiofs", "nfs", "nfs4", "cifs", "smb3", "fuse.sshfs", "fuse.mergerfs"];
    let mut out: Vec<PathBuf> = Vec::new();
    for line in mounts.lines() {
        let f: Vec<&str> = line.split_whitespace().collect();
        if f.len() < 3 || !REAL.contains(&f[2]) {
            continue;
        }
        // (A space in a mount point is written \040.)
        let p = PathBuf::from(f[1].replace("\\040", " ").replace("\\011", "\t").replace("\\134", "\\"));
        let s = p.to_string_lossy().to_string();
        if ["/boot", "/efi", "/proc", "/sys", "/dev", "/usr", "/var", "/snap", "/nix"].iter().any(|x| s == *x || s.starts_with(&format!("{}/", x))) {
            continue;
        }
        if !out.contains(&p) {
            out.push(p);
        }
    }
    out
}

/// Where the game is looked for: the folders of `VICTORY_LAUNCHER_FIND_ROOTS` (':' between them;
/// for tests and pictures), else the file systems, the Steam libraries and the home folder.
pub fn search_roots() -> Vec<PathBuf> {
    if let Ok(v) = std::env::var("VICTORY_LAUNCHER_FIND_ROOTS") {
        return v.split(':').filter(|s| !s.is_empty()).map(PathBuf::from).collect();
    }
    let home = crate::store::home();
    let mut roots = vec![home.clone()];
    for lib in crate::plan::steam_libraries(&steam_homes(&home)) {
        roots.push(lib.join("steamapps").join("common"));
    }
    roots.extend(mount_points(&std::fs::read_to_string("/proc/mounts").unwrap_or_default()));
    let mut seen: Vec<PathBuf> = Vec::new();
    roots.retain(|r| {
        let c = std::fs::canonicalize(r).unwrap_or_else(|_| r.clone());
        if !c.is_dir() || seen.contains(&c) {
            false
        } else {
            seen.push(c);
            true
        }
    });
    roots
}

/// The copies found (each the executable the config names, that lies beside it), and whether
/// the search stopped at its time limit.
#[derive(Clone, Debug, Default)]
pub struct Found {
    pub copies: Vec<PathBuf>,
    pub slow: bool,
}

/// Folders a game does not lie in (Windows' and Linux' own, tools' folders).
fn skipped(name: &str, top: bool) -> bool {
    let n = name.to_lowercase();
    if n.starts_with('.') || n.starts_with("$windows.") || n.starts_with("program files") {
        return true;
    }
    if ["windows", "programdata", "$recycle.bin", "system volume information", "recovery", "appdata", "node_modules", "target", "msocache", "perflogs", "lost+found"].contains(&n.as_str()) {
        return true;
    }
    // (The system's own folders, under / only.)
    top && ["proc", "sys", "dev", "run", "tmp", "usr", "etc", "var", "boot", "efi", "lib", "lib32", "lib64", "libx32", "bin", "sbin", "snap", "srv", "nix"].contains(&n.as_str())
}

/// Folders with a MicrosoftGame.config whose executable lies beside it, up to three levels under
/// each root; links are not followed, other file systems not gone into (they are roots of their
/// own). Only reads.
pub fn find_copies(roots: &[PathBuf], limit: Duration) -> Found {
    let began = Instant::now();
    let mut found = Found::default();
    let mut seen: HashSet<PathBuf> = HashSet::new();
    for root in roots {
        let Ok(rm) = std::fs::metadata(root) else { continue };
        let dev = rm.dev();
        let mut level = vec![root.clone()];
        for depth in 0..=3 {
            let mut next = Vec::new();
            for dir in &level {
                if began.elapsed() > limit {
                    found.slow = true;
                    return found;
                }
                let Ok(rd) = std::fs::read_dir(dir) else { continue };
                let mut has_config = false;
                let mut files: Vec<String> = Vec::new();
                for e in rd.flatten() {
                    let Ok(ft) = e.file_type() else { continue };
                    let name = e.file_name().to_string_lossy().into_owned();
                    if ft.is_dir() {
                        if depth < 3 && !skipped(&name, dir.as_path() == Path::new("/")) && e.metadata().map(|m| m.dev() == dev).unwrap_or(false) {
                            next.push(e.path());
                        }
                    } else {
                        if name.eq_ignore_ascii_case("MicrosoftGame.config") {
                            has_config = true;
                        }
                        files.push(name);
                    }
                }
                if has_config {
                    if let Some(cfg) = read_config(dir) {
                        for exe in &cfg.executables {
                            if let Some(f) = files.iter().find(|f| f.eq_ignore_ascii_case(exe)) {
                                let p = dir.join(f);
                                let key = std::fs::canonicalize(&p).unwrap_or_else(|_| p.clone());
                                if seen.insert(key) {
                                    found.copies.push(p);
                                }
                            }
                        }
                    }
                }
            }
            level = next;
            if level.is_empty() {
                break;
            }
        }
    }
    found
}

// ---- The checksum lists ----

/// A checksum list ("# VIctory launcher checksums 1"): its title, the folder it was made of, and
/// each file by its path ('/' between folders) with its SHA-256 and size. Paths are compared
/// without regard to the case of letters, as on Windows, where the lists are made.
#[derive(Clone, Debug, Default)]
pub struct List {
    pub title: String,
    pub folder: String,
    /// By the path in small letters: (SHA-256, size, the path as the list writes it).
    pub files: HashMap<String, (String, u64, String)>,
}

pub fn read_list(text: &str, title: &str) -> List {
    let mut l = List { title: title.to_string(), ..Default::default() };
    // (A list of samples beside the lists, <list>.samples.txt, is not one: it names no files
    // here. gamefiles.rs reads it.)
    if crate::gamefiles::is_samples(text) {
        return l;
    }
    for line in text.lines() {
        let line = line.trim_end_matches('\r');
        if let Some(rest) = line.strip_prefix('#') {
            let rest = rest.trim_start();
            if let Some(t) = rest.strip_prefix("title:") {
                l.title = t.trim().to_string();
            } else if let Some(f) = rest.strip_prefix("folder:") {
                l.folder = f.trim().to_string();
            }
            continue;
        }
        let mut parts = line.splitn(3, ' ');
        if let (Some(sum), Some(size), Some(path)) = (parts.next(), parts.next(), parts.next()) {
            if let Ok(n) = size.parse::<u64>() {
                l.files.insert(path.to_lowercase(), (sum.to_string(), n, path.to_string()));
            }
        }
    }
    l
}

/// The lists that come with the launcher: the one built into it, and those in a folder
/// "checksums" beside it (the AppImage's folder), each title once.
pub fn lists() -> Vec<List> {
    let mut out = vec![read_list(include_str!("../../assets/checksums/xbox-1.0.2.1.txt"), "xbox-1.0.2.1")];
    if let Some(dir) = crate::app::package_dir().map(|d| d.join("checksums")) {
        if let Ok(rd) = std::fs::read_dir(&dir) {
            let mut files: Vec<PathBuf> = rd.flatten().map(|e| e.path()).filter(|p| p.extension().map(|x| x == "txt").unwrap_or(false) && !p.to_string_lossy().ends_with(".samples.txt")).collect();
            files.sort();
            for f in files {
                let Ok(text) = std::fs::read_to_string(&f) else { continue };
                let l = read_list(&text, &f.file_stem().map(|s| s.to_string_lossy().into_owned()).unwrap_or_default());
                if !l.files.is_empty() && !out.iter().any(|o| o.title == l.title) {
                    out.push(l);
                }
            }
        }
    }
    out
}

// ---- The game's version ----

/// An executable of the game a list names at its top: its name, size, SHA-256 and the version of
/// the list's title ("Xbox 1.0.2.1": 1.0.2.1).
#[derive(Clone, Debug, PartialEq)]
pub struct KnownExe {
    pub name: String,
    pub size: u64,
    pub sha256: String,
    pub version: String,
}

pub fn supported_exes(lists: &[List]) -> Vec<KnownExe> {
    let mut out = Vec::new();
    for l in lists {
        let version = l.title.split_whitespace().rev().find(|w| w.starts_with(|c: char| c.is_ascii_digit()) && w.contains('.')).unwrap_or(l.title.as_str()).to_string();
        let mut names: Vec<&(String, u64, String)> = l.files.values().filter(|(_, _, p)| !p.contains('/') && !p.contains('\\') && p.to_lowercase().ends_with(".exe")).collect();
        names.sort_by(|a, b| a.2.cmp(&b.2));
        for (sum, size, path) in names {
            out.push(KnownExe { name: path.clone(), size: *size, sha256: sum.to_lowercase(), version: version.clone() });
        }
    }
    out
}

/// Whether `exe` is one of `known`, and its id ("<size>|<time>", no path). Its size first; its
/// SHA-256 only where a size fits, and then kept in `seen` ("<id>|<sha>") so that it is reckoned
/// once for each file. A file that cannot be read counts as fine: the start says what is wrong.
pub fn check_build(exe: &Path, known: &[KnownExe], seen: &mut String) -> (bool, String) {
    let Ok(m) = std::fs::metadata(exe) else { return (true, String::new()) };
    let ns = m.modified().ok().and_then(|t| t.duration_since(std::time::UNIX_EPOCH).ok()).map(|d| d.as_nanos()).unwrap_or(0);
    let id = format!("{}|{}", m.len(), ns);
    let same: Vec<&KnownExe> = known.iter().filter(|k| k.size == m.len()).collect();
    if same.is_empty() {
        return (false, id);
    }
    let kept = seen.strip_prefix(&format!("{}|", id)).filter(|s| !s.is_empty()).map(str::to_string);
    let sha = match kept {
        Some(s) => s,
        None => match crate::store::sha256_file(exe) {
            Ok(s) => {
                *seen = format!("{}|{}", id, s);
                s
            }
            Err(_) => return (true, id),
        },
    };
    (same.iter().any(|k| k.sha256.eq_ignore_ascii_case(&sha)), id)
}

// ---- Cleaning up ----

/// What the clean-up would do: the list it goes by (None: none fits), the files not on it with
/// their bytes, what stays though not on it, and how close the list (or the nearest) comes.
#[derive(Clone, Debug, Default)]
pub struct CleanPlan {
    pub game: PathBuf,
    pub list: Option<List>,
    pub extra: Vec<(String, u64)>,
    pub bytes: u64,
    pub kept: Vec<PathBuf>,
    pub present: usize,
    pub listed: usize,
}

/// Every file under `game` by its path from there ('/' between folders) and size; folders that
/// are links are not gone into (they are named in `links`). A link to a file is a file here.
fn files_under(game: &Path, links: &mut Vec<PathBuf>) -> Vec<(String, u64)> {
    let mut out = Vec::new();
    let mut stack = vec![game.to_path_buf()];
    while let Some(d) = stack.pop() {
        let Ok(rd) = std::fs::read_dir(&d) else { continue };
        for e in rd.flatten() {
            let Ok(m) = std::fs::symlink_metadata(e.path()) else { continue };
            if m.is_dir() {
                stack.push(e.path());
            } else if m.file_type().is_symlink() && e.path().is_dir() {
                links.push(e.path());
            } else if let Ok(rel) = e.path().strip_prefix(game) {
                let name = rel.components().map(|c| c.as_os_str().to_string_lossy().into_owned()).collect::<Vec<_>>().join("/");
                out.push((name, m.len()));
            }
        }
    }
    out
}

/// The list of this copy: the one most of whose files are there with their sizes (half of them
/// at least), else none.
pub fn find_list<'a>(files: &[(String, u64)], lists: &'a [List]) -> Option<&'a List> {
    let sizes: HashMap<String, u64> = files.iter().map(|(n, s)| (n.to_lowercase(), *s)).collect();
    let mut best = None;
    let mut most = 0;
    for l in lists {
        let same = l.files.iter().filter(|(k, v)| sizes.get(*k) == Some(&v.1)).count();
        if same > most && same * 2 >= l.files.len() {
            best = Some(l);
            most = same;
        }
    }
    best
}

/// The plan for `game` by the lists; `keep`: folders that stay where they lie inside it (the
/// launcher's own, the runtime's, the folder the files went to before).
pub fn clean_plan(game: &Path, lists: &[List], keep: &[PathBuf]) -> CleanPlan {
    let mut links = Vec::new();
    let all = files_under(game, &mut links);
    let mut plan = CleanPlan { game: game.to_path_buf(), kept: links, ..Default::default() };
    let Some(list) = find_list(&all, lists) else {
        // (For the line: how close the nearest list comes.)
        let there: HashSet<String> = all.iter().map(|(n, _)| n.to_lowercase()).collect();
        for l in lists {
            let n = l.files.keys().filter(|k| there.contains(*k)).count();
            if n >= plan.present {
                plan.present = n;
                plan.listed = l.files.len();
            }
        }
        return plan;
    };
    plan.listed = list.files.len();
    let game_c = std::fs::canonicalize(game).unwrap_or_else(|_| game.to_path_buf());
    let keep: Vec<PathBuf> = keep.iter().filter(|k| !k.as_os_str().is_empty()).map(|k| std::fs::canonicalize(k).unwrap_or_else(|_| k.clone())).filter(|k| k.starts_with(&game_c) && k != &game_c).collect();
    let mut extra = Vec::new();
    for (name, size) in all {
        if list.files.contains_key(&name.to_lowercase()) {
            plan.present += 1;
            continue;
        }
        let full = game_c.join(&name);
        if let Some(k) = keep.iter().find(|k| full.starts_with(k)) {
            if !plan.kept.contains(k) {
                plan.kept.push(k.clone());
            }
            continue;
        }
        plan.bytes += size;
        extra.push((name, size));
    }
    // (A list of another version, or of a copy half gone: nothing is called extra by it.)
    if plan.present < (plan.listed * 95).div_ceil(100) {
        plan.extra.clear();
        plan.bytes = 0;
        return plan;
    }
    extra.sort();
    plan.extra = extra;
    plan.list = Some(list.clone());
    plan
}

/// A clean-up under way, on a thread of its own (a move to another file system copies).
#[derive(Debug, Default)]
pub struct CleanJob {
    pub total: u64,
    pub done: AtomicU64,
    pub failed: AtomicU64,
    pub folders: AtomicU64,
    pub finished: AtomicBool,
    pub first: Mutex<String>,
    /// Where the files went (None: deleted).
    pub dest: Option<PathBuf>,
}

/// One file moved: renamed, else (another file system) copied and then removed.
fn move_file(from: &Path, to: &Path) -> std::io::Result<()> {
    if to.exists() {
        return Err(std::io::Error::new(std::io::ErrorKind::AlreadyExists, to.display().to_string()));
    }
    if let Some(d) = to.parent() {
        std::fs::create_dir_all(d)?;
    }
    match std::fs::rename(from, to) {
        Ok(()) => Ok(()),
        Err(_) => {
            let m = std::fs::symlink_metadata(from)?;
            if m.file_type().is_symlink() {
                std::os::unix::fs::symlink(std::fs::read_link(from)?, to)?;
            } else {
                std::fs::copy(from, to)?;
            }
            std::fs::remove_file(from)
        }
    }
}

/// The plan carried out: each extra file moved into `dest` (its folders kept), or deleted where
/// `dest` is None; then the folders the files left empty that the list has nothing in.
pub fn start_clean(plan: &CleanPlan, dest: Option<PathBuf>) -> Arc<CleanJob> {
    let job = Arc::new(CleanJob { total: plan.extra.len() as u64, dest: dest.clone(), ..Default::default() });
    let Some(list) = plan.list.clone() else {
        job.finished.store(true, Ordering::SeqCst);
        return job;
    };
    let game = plan.game.clone();
    let names: Vec<String> = plan.extra.iter().map(|(n, _)| n.clone()).collect();
    let j = job.clone();
    std::thread::spawn(move || {
        // (The folders the list has files in stay, even where they are left empty.)
        let mut listed: HashSet<String> = HashSet::new();
        for k in list.files.keys() {
            let mut p = k.as_str();
            while let Some(i) = p.rfind('/') {
                p = &p[..i];
                listed.insert(p.to_string());
            }
        }
        for n in &names {
            // (Never a file the list names, nor anything outside the game's folder.)
            if list.files.contains_key(&n.to_lowercase()) || n.split('/').any(|c| c == ".." || c.is_empty()) {
                continue;
            }
            let from = game.join(n);
            let r = match &dest {
                Some(d) => move_file(&from, &d.join(n)),
                None => std::fs::remove_file(&from),
            };
            match r {
                Ok(()) => {
                    j.done.fetch_add(1, Ordering::SeqCst);
                }
                Err(e) => {
                    j.failed.fetch_add(1, Ordering::SeqCst);
                    let mut f = j.first.lock().unwrap();
                    if f.is_empty() {
                        *f = format!("{}: {}", n, e);
                    }
                }
            }
        }
        let mut dirs: Vec<String> = names
            .iter()
            .flat_map(|n| {
                let mut v = Vec::new();
                let mut p = n.as_str();
                while let Some(i) = p.rfind('/') {
                    p = &p[..i];
                    v.push(p.to_string());
                }
                v
            })
            .collect();
        dirs.sort();
        dirs.dedup();
        dirs.sort_by_key(|d| std::cmp::Reverse(d.len()));
        for d in dirs {
            if listed.contains(&d.to_lowercase()) {
                continue;
            }
            let full = game.join(&d);
            let empty = std::fs::read_dir(&full).map(|mut rd| rd.next().is_none()).unwrap_or(false);
            if empty && std::fs::remove_dir(&full).is_ok() {
                j.folders.fetch_add(1, Ordering::SeqCst);
            }
        }
        j.finished.store(true, Ordering::SeqCst);
    });
    job
}

/// The folder the files go to: in the folder chosen, one with the game folder's name, the date
/// and the time.
pub fn clean_dest(target: &Path, game: &Path) -> PathBuf {
    let leaf = game.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_else(|| "game".into());
    target.join(format!("{} {}", leaf, crate::store::format_time(crate::store::now_secs(), "%Y-%m-%d %H%M%S")))
}

/// Bytes said as the Windows launcher's clean-up says them: GB, MB or KB.
pub fn size_text(bytes: u64, de: bool) -> String {
    let b = bytes as f64;
    let s = if b >= 1073741824.0 {
        format!("{} GB", trim_num(format!("{:.2}", b / 1073741824.0)))
    } else if b >= 1048576.0 {
        format!("{} MB", trim_num(format!("{:.1}", b / 1048576.0)))
    } else {
        format!("{} KB", trim_num(format!("{:.1}", b / 1024.0)))
    };
    if de {
        s.replace('.', ",")
    } else {
        s
    }
}
fn trim_num(s: String) -> String {
    if s.contains('.') {
        s.trim_end_matches('0').trim_end_matches('.').to_string()
    } else {
        s
    }
}

/// The game's program and the archive of its files that must lie beside it, and the programs of
/// a runtime (Palmline's package, a fork's build, this launcher) that are never the title.
pub const GAME_PROGRAM: &str = "game_scarlett_master.exe";
pub const GAME_ARCHIVE: &str = "appdata0.rpf";
pub const RUNTIME_PROGRAMS: [&str; 5] = ["palmline.exe", "victory.exe", "larp.exe", "VIctory-Launcher.exe", "Palmline-Launcher.exe"];

/// Why a folder given as the game's is not (`FolderCheck::why`).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum NotGame {
    /// Nothing there: the path names no file and no folder.
    Missing,
    /// A runtime's or a launcher's program chosen as the title (palmline.exe, Palmline-Launcher.exe).
    Runtime,
    /// Another file than the game's program, in the launcher's own folder or a runtime's
    /// (`FolderCheck::own` says which).
    Own,
    /// A runtime's folder (Palmline's own package) without the game's program.
    Package,
    /// Neither the game's program nor a runtime's.
    NoProgram,
    /// The game's program, but not the archive of its files (appdata0.rpf).
    NoArchive,
}

/// What a look at the folder given as the game's found: why it is not the game's (None: it is),
/// the folder and the file chosen in it, the runtime's program found, whose own folder the file
/// lies in ("launcher" or "runtime"), and the first eight names that lie there (folders with a /
/// behind them) and how many more. Only names are looked at.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct FolderCheck {
    pub why: Option<NotGame>,
    pub folder: PathBuf,
    pub file: String,
    pub runtime: String,
    pub own: String,
    pub found: Vec<String>,
    pub more: usize,
}

impl FolderCheck {
    pub fn ok(&self) -> bool {
        self.why.is_none()
    }
    /// Whether the file chosen is refused itself (a runtime's or a launcher's program, or a file
    /// of their own folders), not its folder: "This file is not the game" is said of it.
    pub fn not_the_file(&self) -> bool {
        matches!(self.why, Some(NotGame::Runtime) | Some(NotGame::Own))
    }
}

/// Whether no MicrosoftGame.config lies beside the file `exe` (whatever the case of its letters):
/// such a file is mostly not the game. False for a path that is no file.
pub fn config_missing(exe: &Path) -> bool {
    exe.is_file() && exe.parent().is_none_or(|d| find_name(d, "MicrosoftGame.config").is_none())
}

/// The folder given as the game's (its program, or the folder itself) looked at before anything
/// is translated or started: the game's program must lie there, and beside it appdata0.rpf; a
/// runtime's program is never the title. A folder that cannot be read is not refused.
pub fn check_folder(path: &str) -> FolderCheck {
    check_folder_beside(path, &[], &[])
}

/// As check_folder, and besides: `programs`, the names of more programs that are never the title
/// (the forks' this launcher knows), and `own`, folders no file of which is the title but the
/// game's program (the launcher's own, "launcher", and the runtimes', "runtime").
pub fn check_folder_beside(path: &str, programs: &[String], own: &[(PathBuf, &str)]) -> FolderCheck {
    let p = PathBuf::from(path.trim());
    let mut c = FolderCheck::default();
    if path.trim().is_empty() || !(p.is_file() || p.is_dir()) {
        c.why = Some(NotGame::Missing);
        c.folder = p;
        return c;
    }
    if p.is_file() {
        c.folder = p.parent().map(Path::to_path_buf).unwrap_or_default();
        c.file = p.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
    } else {
        c.folder = p;
    }
    if std::fs::read_dir(&c.folder).is_err() {
        return c;
    }
    if !c.file.is_empty() && (RUNTIME_PROGRAMS.iter().any(|r| r.eq_ignore_ascii_case(&c.file)) || programs.iter().any(|r| !r.eq_ignore_ascii_case(GAME_PROGRAM) && r.eq_ignore_ascii_case(&c.file))) {
        c.why = Some(NotGame::Runtime);
        c.runtime = c.file.clone();
        return c;
    }
    if !c.file.is_empty() && !c.file.eq_ignore_ascii_case(GAME_PROGRAM) {
        let here = std::fs::canonicalize(&c.folder).unwrap_or_else(|_| c.folder.clone());
        if let Some((_, what)) = own.iter().find(|(d, _)| !d.as_os_str().is_empty() && std::fs::canonicalize(d).unwrap_or_else(|_| d.clone()) == here) {
            c.why = Some(NotGame::Own);
            c.own = what.to_string();
            return c;
        }
    }
    let has = |name: &str| find_name(&c.folder, name).is_some_and(|f| f.is_file());
    if !has(GAME_PROGRAM) {
        c.runtime = RUNTIME_PROGRAMS.iter().find(|r| has(r)).map(|r| r.to_string()).unwrap_or_default();
        c.why = Some(if c.runtime.is_empty() { NotGame::NoProgram } else { NotGame::Package });
    } else if !has(GAME_ARCHIVE) {
        c.why = Some(NotGame::NoArchive);
    }
    if c.why.is_some() {
        let mut names: Vec<String> = std::fs::read_dir(&c.folder)
            .map(|d| {
                d.flatten()
                    .take(400)
                    .map(|e| {
                        let n = e.file_name().to_string_lossy().into_owned();
                        if e.path().is_dir() {
                            format!("{}/", n)
                        } else {
                            n
                        }
                    })
                    .collect()
            })
            .unwrap_or_default();
        names.sort_by_key(|n| n.to_lowercase());
        c.more = names.len().saturating_sub(8);
        names.truncate(8);
        c.found = names;
    }
    c
}

#[cfg(test)]
mod tests {
    use super::*;

    fn temp(name: &str) -> PathBuf {
        let d = std::env::temp_dir().join(format!("vl-gamefolder-{}-{}", name, std::process::id()));
        let _ = std::fs::remove_dir_all(&d);
        std::fs::create_dir_all(&d).unwrap();
        d
    }
    const CONFIG: &str = r#"<?xml version="1.0"?><Game configVersion="1"><Identity Name="Example.Game" Publisher="CN=Someone" Version="1.0.2.1"/><ExecutableList><Executable Name="game_example.exe" Id="Game"/><Executable
 Name="second.exe" TargetDeviceFamily="Scarlett"/></ExecutableList><ShellVisuals DefaultDisplayName="Example Game"/></Game>"#;

    #[test]
    fn the_config() {
        let c = parse_config(CONFIG.as_bytes());
        assert_eq!(c.name, "Example Game");
        assert_eq!(c.version, "1.0.2.1");
        assert_eq!(c.executables, ["game_example.exe", "second.exe"]);
        // (UTF-16 with its mark, as Windows writes it.)
        let mut b = vec![0xFF, 0xFE];
        for u in CONFIG.encode_utf16() {
            b.extend(u.to_le_bytes());
        }
        assert_eq!(parse_config(&b), c);
    }

    #[test]
    fn copies_are_found_three_levels_deep_and_no_deeper() {
        let root = temp("find");
        let a = root.join("Games/Example");
        std::fs::create_dir_all(&a).unwrap();
        std::fs::write(a.join("MicrosoftGame.Config"), CONFIG).unwrap();
        std::fs::write(a.join("game_example.exe"), b"MZ").unwrap();
        // (Too deep: four levels.)
        let deep = root.join("a/b/c/d");
        std::fs::create_dir_all(&deep).unwrap();
        std::fs::write(deep.join("MicrosoftGame.config"), CONFIG).unwrap();
        std::fs::write(deep.join("game_example.exe"), b"MZ").unwrap();
        // (A config without its executable beside it.)
        let lone = root.join("Lone");
        std::fs::create_dir_all(&lone).unwrap();
        std::fs::write(lone.join("MicrosoftGame.config"), CONFIG).unwrap();
        // (A link to the copy: not followed, so the copy is found once.)
        std::os::unix::fs::symlink(&a, root.join("Link")).unwrap();
        // (A hidden folder is not gone into.)
        let hidden = root.join(".cache/x");
        std::fs::create_dir_all(&hidden).unwrap();
        std::fs::write(hidden.join("MicrosoftGame.config"), CONFIG).unwrap();
        std::fs::write(hidden.join("game_example.exe"), b"MZ").unwrap();
        let f = find_copies(&[root.clone(), root.clone()], Duration::from_secs(30));
        assert_eq!(f.copies, [a.join("game_example.exe")]);
        assert!(!f.slow);
        let _ = std::fs::remove_dir_all(&root);
    }

    #[test]
    fn mounts() {
        let m = "proc /proc proc rw 0 0\n/dev/sda2 / ext4 rw 0 0\n/dev/sda1 /boot/efi vfat rw 0 0\ntmpfs /tmp tmpfs rw 0 0\n/dev/sdb1 /run/media/me/Big\\040Disk ntfs3 rw 0 0\nC:\\134 /mnt/c 9p rw 0 0\n";
        assert_eq!(mount_points(m), [PathBuf::from("/"), PathBuf::from("/run/media/me/Big Disk"), PathBuf::from("/mnt/c")]);
    }

    /// A copy of the game made of empty files of the list's sizes, with things of its own.
    fn sample_copy(name: &str) -> (PathBuf, List) {
        let game = temp(name);
        let mut text = String::from("# VIctory launcher checksums 1\r\n# title: Sample 1.0\r\n");
        for (i, f) in ["a.bin", "Data/b.rpf", "Data/Deep/c.rpf", "MicrosoftGame.Config"].iter().enumerate() {
            text.push_str(&format!("{} {} {}\r\n", "0".repeat(64), 10 + i, f));
        }
        let list = read_list(&text, "sample");
        for (_, (_, size, path)) in &list.files {
            let p = game.join(path.replace("MicrosoftGame.Config", "MicrosoftGame.config"));
            std::fs::create_dir_all(p.parent().unwrap()).unwrap();
            std::fs::write(&p, vec![0u8; *size as usize]).unwrap();
        }
        (game, list)
    }

    #[test]
    fn the_plan_and_the_move() {
        let (game, list) = sample_copy("clean");
        assert_eq!(list.title, "Sample 1.0");
        std::fs::write(game.join("extra.dll"), b"12345").unwrap();
        std::fs::create_dir_all(game.join("mods/x")).unwrap();
        std::fs::write(game.join("mods/x/m.asi"), b"1").unwrap();
        std::fs::write(game.join("Data/added.txt"), b"1").unwrap();
        std::fs::create_dir_all(game.join("launcher")).unwrap();
        std::fs::write(game.join("launcher/own.txt"), b"1").unwrap();
        let outside = temp("clean-outside");
        std::os::unix::fs::symlink(&outside, game.join("linked")).unwrap();
        let plan = clean_plan(&game, &[list.clone()], &[game.join("launcher")]);
        assert!(plan.list.is_some());
        assert_eq!(plan.present, 4);
        let names: Vec<&str> = plan.extra.iter().map(|(n, _)| n.as_str()).collect();
        assert_eq!(names, ["Data/added.txt", "extra.dll", "mods/x/m.asi"]);
        assert_eq!(plan.bytes, 7);
        assert!(plan.kept.iter().any(|k| k.ends_with("launcher")));
        assert!(plan.kept.iter().any(|k| k.ends_with("linked")));
        let target = temp("clean-target");
        let dest = clean_dest(&target, &game);
        let job = start_clean(&plan, Some(dest.clone()));
        while !job.finished.load(Ordering::SeqCst) {
            std::thread::sleep(Duration::from_millis(10));
        }
        assert_eq!(job.done.load(Ordering::SeqCst), 3);
        assert!(dest.join("mods/x/m.asi").is_file() && dest.join("Data/added.txt").is_file());
        // (Every listed file stays; the folders left empty go, "Data" stays.)
        for (_, (_, _, p)) in &list.files {
            assert!(find_name(game.join(p).parent().unwrap(), Path::new(p).file_name().unwrap().to_str().unwrap()).is_some(), "{p}");
        }
        assert!(!game.join("mods").exists());
        assert!(game.join("Data").is_dir() && game.join("launcher/own.txt").is_file());
        for d in [game, outside, target] {
            let _ = std::fs::remove_dir_all(d);
        }
    }

    #[test]
    fn without_a_fitting_list_nothing_is_extra() {
        let (game, list) = sample_copy("nolist");
        // (One of the four gone: 3 of 4 is under 95 %.)
        std::fs::remove_file(game.join("a.bin")).unwrap();
        std::fs::write(game.join("extra.dll"), b"1").unwrap();
        let plan = clean_plan(&game, &[list], &[]);
        assert!(plan.list.is_none() && plan.extra.is_empty());
        assert_eq!((plan.present, plan.listed), (3, 4));
        let job = start_clean(&plan, None);
        assert!(job.finished.load(Ordering::SeqCst));
        assert!(game.join("extra.dll").is_file());
        let _ = std::fs::remove_dir_all(game);
    }

    #[test]
    fn the_list_that_comes_along() {
        let l = &lists()[0];
        assert!(l.files.len() > 100);
        assert!(l.files.contains_key("microsoftgame.config"));
        assert_eq!(size_text(1536, true), "1,5 KB");
        assert_eq!(size_text(3 << 30, false), "3 GB");
    }

    #[test]
    fn the_folder_of_the_game() {
        let d = temp("check");
        let make = |dir: &str, files: &[&str], dirs: &[&str]| {
            let p = d.join(dir);
            std::fs::create_dir_all(&p).unwrap();
            for f in files {
                std::fs::write(p.join(f), "x").unwrap();
            }
            for f in dirs {
                std::fs::create_dir_all(p.join(f)).unwrap();
            }
            p
        };
        let good = make("good", &["game_scarlett_master.exe", "appdata0.rpf", "common.rpf"], &[]);
        assert!(check_folder(&good.join("game_scarlett_master.exe").display().to_string()).ok());
        assert!(check_folder(&format!("  {}  ", good.display())).ok());
        // (Its names as Windows wrote them, whatever their case.)
        let upper = make("upper", &["Game_Scarlett_Master.EXE", "AppData0.RPF"], &[]);
        assert!(check_folder(&upper.display().to_string()).ok());
        let pack = make("pack", &["palmline.exe", "README.txt"], &["shader-replace"]);
        let c = check_folder(&pack.join("palmline.exe").display().to_string());
        assert_eq!((c.why, c.runtime.as_str()), (Some(NotGame::Runtime), "palmline.exe"));
        let c = check_folder(&pack.display().to_string());
        assert_eq!((c.why, c.runtime.as_str()), (Some(NotGame::Package), "palmline.exe"));
        assert_eq!(c.found, ["palmline.exe", "README.txt", "shader-replace/"]);
        let both = make("both", &["game_scarlett_master.exe", "appdata0.rpf", "palmline.exe"], &[]);
        assert!(check_folder(&both.join("game_scarlett_master.exe").display().to_string()).ok());
        assert_eq!(check_folder(&both.join("palmline.exe").display().to_string()).why, Some(NotGame::Runtime));
        let nested = make("nested", &["a", "b", "c", "d", "e", "f", "g"], &["Palmline", "Game"]);
        let c = check_folder(&nested.display().to_string());
        assert_eq!((c.why, c.found.len(), c.more), (Some(NotGame::NoProgram), 8, 1));
        let norpf = make("norpf", &["game_scarlett_master.exe"], &[]);
        assert_eq!(check_folder(&norpf.join("game_scarlett_master.exe").display().to_string()).why, Some(NotGame::NoArchive));
        assert_eq!(check_folder(&d.join("not-there").display().to_string()).why, Some(NotGame::Missing));
        assert_eq!(check_folder("").why, Some(NotGame::Missing));
        let _ = std::fs::remove_dir_all(&d);
    }

    #[test]
    fn a_file_that_is_not_the_game() {
        let d = temp("notgame");
        let make = |dir: &str, files: &[&str]| {
            let p = d.join(dir);
            std::fs::create_dir_all(&p).unwrap();
            for f in files {
                std::fs::write(p.join(f), "x").unwrap();
            }
            p
        };
        // (The launcher's own program, by its name, wherever it lies.)
        let dl = make("Downloads", &["Palmline-Launcher.exe", "VIctory-Launcher.exe"]);
        let c = check_folder(&dl.join("Palmline-Launcher.exe").display().to_string());
        assert_eq!(c.why, Some(NotGame::Runtime));
        assert!(c.not_the_file());
        // (A fork's program of a name of its own, named by its record.)
        let fork = make("fork", &["mygame-rt.exe", "helper.exe"]);
        let names = vec!["MyGame-RT.exe".to_string(), GAME_PROGRAM.to_string()];
        assert_eq!(check_folder_beside(&fork.join("mygame-rt.exe").display().to_string(), &names, &[]).why, Some(NotGame::Runtime));
        // (Another file of a runtime's folder or the launcher's own.)
        let own = vec![(fork.clone(), "runtime"), (dl.clone(), "launcher")];
        let c = check_folder_beside(&fork.join("helper.exe").display().to_string(), &names, &own);
        assert_eq!((c.why, c.own.as_str()), (Some(NotGame::Own), "runtime"));
        std::fs::write(dl.join("tool.exe"), "x").unwrap();
        let c = check_folder_beside(&dl.join("tool.exe").display().to_string(), &names, &own);
        assert_eq!((c.why, c.own.as_str()), (Some(NotGame::Own), "launcher"));
        // (The game's program in a runtime's folder that is the game's too is the game.)
        let both = make("both", &["game_scarlett_master.exe", "appdata0.rpf", "palmline.exe"]);
        assert!(check_folder_beside(&both.join("game_scarlett_master.exe").display().to_string(), &names, &[(both.clone(), "runtime")]).ok());
        // (Another game's program, in its own folder: no game program there.)
        let other = make("Other Game", &["Other Game.exe", "UnityPlayer.dll"]);
        let c = check_folder_beside(&other.join("Other Game.exe").display().to_string(), &names, &own);
        assert_eq!(c.why, Some(NotGame::NoProgram));
        assert!(!c.not_the_file());
        // (MicrosoftGame.config beside the file, whatever its case.)
        assert!(config_missing(&other.join("Other Game.exe")));
        std::fs::write(both.join("MicrosoftGame.Config"), "x").unwrap();
        assert!(!config_missing(&both.join("game_scarlett_master.exe")));
        assert!(!config_missing(&d.join("not-there.exe")));
        let _ = std::fs::remove_dir_all(&d);
    }
}
