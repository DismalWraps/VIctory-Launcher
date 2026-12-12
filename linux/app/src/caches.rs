// The shader caches: the drivers' (NVIDIA's GLCache, Mesa's for AMD and Intel, the pipelines of
// vkd3d-proton the launcher's layer keeps per fork) and the runtimes' own (what Palmline, VIctory,
// larp and the forks keep of the title: translated shaders, built pipelines, decoded pictures,
// DirectStorage's files). Their sizes go into the PC check, NVIDIA's very full one is said under
// "Ready to play" too, and each can be cleared after a question (launcher-caches.ps1 and the PC
// check of the Windows launcher).
//
// Only cache folders are measured and cleared: of a runtime's cache folder only the parts named
// here (shaders, pipelines, images, dstorage), never the data folder beside it (the saves). The
// folders themselves stay; links are not followed. Measuring and clearing run on a thread of
// their own (a cache holds hundreds of thousands of small files), and nothing is cleared while a
// runtime runs.

use std::path::{Path, PathBuf};
use std::time::{Duration, SystemTime};

pub const PARTS: [&str; 4] = ["shaders", "pipelines", "images", "dstorage"];
pub const GB: u64 = 1 << 30;
/// How long a measure is taken as it is.
pub const FRESH: Duration = Duration::from_secs(600);
/// Files not written for this long are unused (where they are not the chosen fork's).
const UNUSED: Duration = Duration::from_secs(14 * 86400);

/// A driver's cache: its kind (nvidia, mesa, vkd3d), its folders and loose files, and what they
/// hold; the unused part (not written for 14 days and not the chosen fork's).
#[derive(Clone, Debug, Default)]
pub struct DriverCache {
    pub kind: &'static str,
    pub dirs: Vec<PathBuf>,
    pub files: Vec<PathBuf>,
    /// The chosen fork's own folder of it (never unused).
    pub own: Option<PathBuf>,
    pub count: u64,
    pub bytes: u64,
    pub old_count: u64,
    pub old_bytes: u64,
}

/// A runtime's cache folder: where, by what name, whether it is the chosen fork's, its parts'
/// bytes (as PARTS), and the free room on its drive in GB (negative: not known).
#[derive(Clone, Debug, Default)]
pub struct RtCache {
    pub dir: PathBuf,
    pub name: String,
    pub own: bool,
    pub parts: [u64; 4],
    pub bytes: u64,
    pub free_gb: f64,
}

impl RtCache {
    /// Very full: 40 GB, or under 25 GB free on its drive (with 2 GB of it at least).
    pub fn full(&self) -> bool {
        self.bytes >= 40 * GB || self.low_disk()
    }
    pub fn low_disk(&self) -> bool {
        self.free_gb >= 0.0 && self.free_gb < 25.0 && self.bytes >= 2 * GB
    }
}

/// What the measure found, and when.
#[derive(Clone, Debug)]
pub struct Measure {
    pub at: std::time::Instant,
    pub drivers: Vec<DriverCache>,
    pub runtimes: Vec<RtCache>,
}

impl Measure {
    pub fn nvidia_bytes(&self) -> u64 {
        self.drivers.iter().filter(|d| d.kind == "nvidia").map(|d| d.bytes).sum()
    }
}

/// What a clearing did: files and bytes gone, files that could not go (and the first of them).
#[derive(Clone, Debug, Default)]
pub struct Cleared {
    pub what: String,
    pub files: u64,
    pub bytes: u64,
    pub failed: u64,
    pub first: String,
    /// The chosen fork's own cache was among it: its preparation is to be made again.
    pub own: bool,
}

/// What is to be cleared.
#[derive(Clone, Debug)]
pub enum Clear {
    /// A driver's cache whole (`old`: only its unused files).
    Driver(DriverCache, bool),
    /// A runtime's cache folder: its parts.
    Runtime(RtCache),
}

/// The folders where the caches are looked for.
#[derive(Clone, Debug, Default)]
pub struct Roots {
    /// The user's cache folder ($XDG_CACHE_HOME, else ~/.cache).
    pub cache_home: PathBuf,
    /// The launcher's data folder (shadercache/<fork>, cache/<fork>, prefixes/<fork>).
    pub data: PathBuf,
    /// The chosen fork's name there.
    pub own_key: String,
    /// The program name of the chosen runtime (palmline, victory, larp, …), in small letters.
    pub own_program: String,
    /// Cache folders the chosen fork is given by its own switches (<NAME>_CACHE_DIR).
    pub own_dirs: Vec<PathBuf>,
    /// __GL_SHADER_DISK_CACHE_PATH and MESA_SHADER_CACHE_DIR, where set.
    pub gl_env: Option<PathBuf>,
    pub mesa_env: Option<PathBuf>,
}

impl Roots {
    pub fn from_env(data: &Path, own_key: &str, own_program: &str, own_dirs: Vec<PathBuf>) -> Roots {
        let env = |k: &str| std::env::var(k).ok().filter(|v| !v.trim().is_empty()).map(PathBuf::from);
        let cache_home = env("XDG_CACHE_HOME").unwrap_or_else(|| crate::store::home().join(".cache"));
        Roots { cache_home, data: data.to_path_buf(), own_key: own_key.to_string(), own_program: own_program.to_lowercase(), own_dirs, gl_env: env("__GL_SHADER_DISK_CACHE_PATH"), mesa_env: env("MESA_SHADER_CACHE_DIR") }
    }
}

fn sub_dirs(dir: &Path) -> Vec<PathBuf> {
    let mut v: Vec<PathBuf> = std::fs::read_dir(dir).map(|rd| rd.flatten().filter(|e| e.file_type().map(|t| t.is_dir()).unwrap_or(false)).map(|e| e.path()).collect()).unwrap_or_default();
    v.sort();
    v
}

/// A folder named by a setting, taken only where it is a cache's by its name (one set to a home
/// folder by mistake is not measured, let alone cleared): itself where its name says cache, else
/// its subfolders `inner` names.
fn env_dirs(dir: &Path, inner: &[&str]) -> Vec<PathBuf> {
    let name = dir.file_name().map(|n| n.to_string_lossy().to_lowercase()).unwrap_or_default();
    if name.contains("cache") {
        return vec![dir.to_path_buf()];
    }
    sub_dirs(dir).into_iter().filter(|d| d.file_name().map(|n| inner.iter().any(|i| n.to_string_lossy().starts_with(i))).unwrap_or(false)).collect()
}

/// The drivers' caches there are on this PC (each only where a folder of it is there).
pub fn driver_caches(r: &Roots) -> Vec<DriverCache> {
    let mut out = Vec::new();
    let shader = r.data.join("shadercache");
    let forks = sub_dirs(&shader);
    let own = |inner: &str| (!r.own_key.is_empty()).then(|| shader.join(&r.own_key).join(inner));
    // NVIDIA: its own folder, the one set for it, and the one the layer gives each fork.
    let mut nv = vec![r.cache_home.join("nvidia").join("GLCache")];
    if let Some(g) = &r.gl_env {
        nv.extend(env_dirs(g, &["GLCache"]));
    }
    nv.extend(forks.iter().map(|f| f.join("nvidia")));
    out.push(DriverCache { kind: "nvidia", dirs: nv, own: own("nvidia"), ..Default::default() });
    // Mesa (AMD's and Intel's drivers): its folders and RADV's built-in shaders.
    let mut mesa: Vec<PathBuf> = ["mesa_shader_cache", "mesa_shader_cache_db", "mesa_shader_cache_sf"].iter().map(|n| r.cache_home.join(n)).collect();
    if let Some(m) = &r.mesa_env {
        mesa.extend(env_dirs(m, &["mesa_shader_cache"]));
    }
    let radv: Vec<PathBuf> = std::fs::read_dir(&r.cache_home)
        .map(|rd| rd.flatten().filter(|e| e.file_type().map(|t| t.is_file()).unwrap_or(false) && e.file_name().to_string_lossy().starts_with("radv_builtin_shaders")).map(|e| e.path()).collect())
        .unwrap_or_default();
    out.push(DriverCache { kind: "mesa", dirs: mesa, files: radv, ..Default::default() });
    // vkd3d-proton: the folder the layer gives each fork, and the prefixes' own (umu, Proton).
    let mut vk: Vec<PathBuf> = forks.iter().map(|f| f.join("vkd3d")).collect();
    for fork in sub_dirs(&r.data.join("prefixes")) {
        for runner in sub_dirs(&fork) {
            vk.push(runner.join("shadercache"));
            vk.push(runner.join("pfx").join("shadercache"));
        }
    }
    out.push(DriverCache { kind: "vkd3d", dirs: vk, own: own("vkd3d"), ..Default::default() });
    for d in &mut out {
        let mut seen: Vec<PathBuf> = Vec::new();
        d.dirs.retain(|p| {
            let c = std::fs::canonicalize(p).unwrap_or_else(|_| p.clone());
            if !c.is_dir() || seen.contains(&c) {
                false
            } else {
                seen.push(c);
                true
            }
        });
    }
    out.retain(|d| !d.dirs.is_empty() || !d.files.is_empty());
    out
}

/// Every runtime cache folder there is: the ones the chosen fork is given by its own switches,
/// the one the layer gives each fork (cache/<fork> in the data folder), and the runtimes' own in
/// the prefixes (AppData/Local/<palmline|victory|larp>/cache). Each once.
pub fn runtime_caches(r: &Roots) -> Vec<RtCache> {
    let mut out: Vec<RtCache> = Vec::new();
    let mut add = |dir: PathBuf, name: String, own: bool| {
        let c = std::fs::canonicalize(&dir).unwrap_or_else(|_| dir.clone());
        if let Some(e) = out.iter_mut().find(|e| std::fs::canonicalize(&e.dir).unwrap_or_else(|_| e.dir.clone()) == c) {
            e.own |= own;
            return;
        }
        if c.is_dir() {
            out.push(RtCache { dir, name, own, free_gb: -1.0, ..Default::default() });
        }
    };
    for d in &r.own_dirs {
        add(d.clone(), d.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default(), true);
    }
    for d in sub_dirs(&r.data.join("cache")) {
        let name = d.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
        let own = !r.own_key.is_empty() && name == r.own_key && r.own_dirs.is_empty();
        add(d, name, own);
    }
    for fork in sub_dirs(&r.data.join("prefixes")) {
        for runner in sub_dirs(&fork) {
            for pfx in [runner.clone(), runner.join("pfx")] {
                let local = pfx.join("drive_c/users/steamuser/AppData/Local");
                for n in ["palmline", "victory", "larp"] {
                    let own = r.own_program == n && fork.file_name().map(|f| f.to_string_lossy() == r.own_key).unwrap_or(false) && r.own_dirs.is_empty();
                    add(local.join(n).join("cache"), n.to_string(), own);
                }
            }
        }
    }
    out
}

/// The files under `dir` (links not followed): each with its size and when it was written.
fn walk(dir: &Path, each: &mut dyn FnMut(&Path, u64, Option<SystemTime>)) {
    let mut stack = vec![dir.to_path_buf()];
    while let Some(d) = stack.pop() {
        let Ok(rd) = std::fs::read_dir(&d) else { continue };
        for e in rd.flatten() {
            let Ok(ft) = e.file_type() else { continue };
            if ft.is_dir() {
                stack.push(e.path());
            } else if ft.is_file() {
                if let Ok(m) = e.metadata() {
                    each(&e.path(), m.len(), m.modified().ok());
                }
            }
        }
    }
}

/// A driver's cache measured (and its unused part).
pub fn measure_driver(mut d: DriverCache) -> DriverCache {
    let now = SystemTime::now();
    let (mut count, mut bytes, mut oc, mut ob) = (0u64, 0u64, 0u64, 0u64);
    let own = d.own.clone();
    let counts_old = d.kind != "mesa";
    for dir in &d.dirs {
        let mine = own.as_ref().map(|o| dir.starts_with(o)).unwrap_or(false);
        walk(dir, &mut |_, len, at| {
            count += 1;
            bytes += len;
            if counts_old && !mine && at.and_then(|t| now.duration_since(t).ok()).map(|age| age > UNUSED).unwrap_or(false) {
                oc += 1;
                ob += len;
            }
        });
    }
    for f in &d.files {
        if let Ok(m) = std::fs::symlink_metadata(f) {
            if m.is_file() {
                count += 1;
                bytes += m.len();
            }
        }
    }
    d.count = count;
    d.bytes = bytes;
    d.old_count = oc;
    d.old_bytes = ob;
    d
}

/// Free room on the drive of `dir`, in GB (negative: not known).
pub fn free_gb(dir: &Path) -> f64 {
    let Ok(c) = std::ffi::CString::new(dir.as_os_str().as_encoded_bytes()) else { return -1.0 };
    unsafe {
        let mut s: libc::statvfs = std::mem::zeroed();
        if libc::statvfs(c.as_ptr(), &mut s) != 0 {
            return -1.0;
        }
        (s.f_bavail as f64) * (s.f_frsize as f64) / GB as f64
    }
}

pub fn measure_runtime(mut e: RtCache) -> RtCache {
    e.free_gb = free_gb(&e.dir);
    e.bytes = 0;
    for (i, p) in PARTS.iter().enumerate() {
        let mut sum = 0u64;
        walk(&e.dir.join(p), &mut |_, len, _| sum += len);
        e.parts[i] = sum;
        e.bytes += sum;
    }
    e
}

/// Everything measured.
pub fn measure(r: &Roots) -> Measure {
    let drivers = driver_caches(r).into_iter().map(measure_driver).collect();
    let runtimes = runtime_caches(r).into_iter().map(measure_runtime).collect();
    Measure { at: std::time::Instant::now(), drivers, runtimes }
}

/// Files removed under `dir` (those `pick` takes), then the folders left empty under it; the
/// folder itself stays.
fn clear_under(dir: &Path, pick: &dyn Fn(Option<SystemTime>) -> bool, out: &mut Cleared) {
    // (Never through a link: a cache folder that is a link to elsewhere is cleared in itself only
    // as far as it is a folder; its files are walked without following links.)
    let mut files = Vec::new();
    walk(dir, &mut |p, len, at| {
        if pick(at) {
            files.push((p.to_path_buf(), len));
        }
    });
    for (f, len) in files {
        match std::fs::remove_file(&f) {
            Ok(()) => {
                out.files += 1;
                out.bytes += len;
            }
            Err(e) => {
                out.failed += 1;
                if out.first.is_empty() {
                    out.first = format!("{}: {}", f.display(), e);
                }
            }
        }
    }
    // (The folders left empty, the deepest first.)
    let mut dirs = Vec::new();
    let mut stack = vec![dir.to_path_buf()];
    while let Some(d) = stack.pop() {
        if let Ok(rd) = std::fs::read_dir(&d) {
            for e in rd.flatten() {
                if e.file_type().map(|t| t.is_dir()).unwrap_or(false) {
                    dirs.push(e.path());
                    stack.push(e.path());
                }
            }
        }
    }
    dirs.sort_by_key(|d| std::cmp::Reverse(d.components().count()));
    for d in dirs {
        let _ = std::fs::remove_dir(&d);
    }
}

/// The clearing carried out.
pub fn clear(what: &Clear) -> Cleared {
    let mut out = Cleared::default();
    match what {
        Clear::Driver(d, old) => {
            out.what = d.kind.to_string();
            let now = SystemTime::now();
            for dir in &d.dirs {
                let mine = d.own.as_ref().map(|o| dir.starts_with(o)).unwrap_or(false);
                if *old && mine {
                    continue;
                }
                let only_old = *old;
                clear_under(dir, &move |at| !only_old || at.and_then(|t| now.duration_since(t).ok()).map(|age| age > UNUSED).unwrap_or(false), &mut out);
                if mine {
                    out.own = true;
                }
            }
            if !*old {
                for f in &d.files {
                    let len = std::fs::symlink_metadata(f).map(|m| m.len()).unwrap_or(0);
                    match std::fs::remove_file(f) {
                        Ok(()) => {
                            out.files += 1;
                            out.bytes += len;
                        }
                        Err(e) => {
                            out.failed += 1;
                            if out.first.is_empty() {
                                out.first = format!("{}: {}", f.display(), e);
                            }
                        }
                    }
                }
            }
        }
        Clear::Runtime(e) => {
            out.what = e.dir.display().to_string();
            for p in PARTS {
                let d = e.dir.join(p);
                // (A part that is a link to elsewhere is left alone.)
                if std::fs::symlink_metadata(&d).map(|m| m.is_dir()).unwrap_or(false) {
                    clear_under(&d, &|_| true, &mut out);
                    let _ = std::fs::remove_dir(&d);
                }
            }
            // (The launcher's marks of a made preparation in it go too: it is to be made again.)
            if let Ok(rd) = std::fs::read_dir(&e.dir) {
                for f in rd.flatten() {
                    let n = f.file_name().to_string_lossy().into_owned();
                    if n.starts_with("shaders-prepared-") && n.ends_with(".txt") && f.file_type().map(|t| t.is_file()).unwrap_or(false) {
                        let _ = std::fs::remove_file(f.path());
                    }
                }
            }
            out.own = e.own;
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    fn temp(name: &str) -> PathBuf {
        let d = std::env::temp_dir().join(format!("vl-caches-{}-{}", name, std::process::id()));
        let _ = std::fs::remove_dir_all(&d);
        std::fs::create_dir_all(&d).unwrap();
        d
    }
    fn file(p: &Path, n: usize) {
        std::fs::create_dir_all(p.parent().unwrap()).unwrap();
        std::fs::write(p, vec![1u8; n]).unwrap();
    }
    fn old(p: &Path) {
        let f = std::fs::File::options().write(true).open(p).unwrap();
        f.set_modified(SystemTime::now() - Duration::from_secs(30 * 86400)).unwrap();
    }

    #[test]
    fn found_measured_and_cleared() {
        let t = temp("all");
        let (home, data) = (t.join("cache"), t.join("data"));
        file(&home.join("nvidia/GLCache/a/b.bin"), 100);
        file(&home.join("mesa_shader_cache_db/index"), 10);
        file(&home.join("radv_builtin_shaders"), 5);
        file(&home.join("other/keep.txt"), 7);
        file(&data.join("shadercache/fork-a/nvidia/x.bin"), 50);
        file(&data.join("shadercache/fork-b/nvidia/y.bin"), 60);
        old(&data.join("shadercache/fork-a/nvidia/x.bin"));
        old(&data.join("shadercache/fork-b/nvidia/y.bin"));
        file(&data.join("shadercache/fork-a/vkd3d/p.cache"), 20);
        file(&data.join("cache/fork-a/shaders/s1"), 1000);
        file(&data.join("cache/fork-a/pipelines/p1"), 500);
        file(&data.join("cache/fork-a/settings.ini"), 3);
        file(&data.join("cache/fork-a/shaders-prepared-1-2.txt"), 3);
        file(&data.join("prefixes/fork-b/umu/drive_c/users/steamuser/AppData/Local/palmline/cache/images/i1"), 30);
        file(&data.join("prefixes/fork-b/umu/drive_c/users/steamuser/AppData/Local/palmline/data/save.sav"), 9);
        let r = Roots { cache_home: home.clone(), data: data.clone(), own_key: "fork-a".into(), own_program: "victory".into(), ..Default::default() };
        let m = measure(&r);
        let nv = m.drivers.iter().find(|d| d.kind == "nvidia").unwrap();
        assert_eq!((nv.count, nv.bytes), (3, 210));
        // (Fork A's old file is its own, so only fork B's counts as unused.)
        assert_eq!((nv.old_count, nv.old_bytes), (1, 60));
        let mesa = m.drivers.iter().find(|d| d.kind == "mesa").unwrap();
        assert_eq!(mesa.bytes, 15);
        assert_eq!(m.drivers.iter().find(|d| d.kind == "vkd3d").unwrap().bytes, 20);
        assert_eq!(m.runtimes.len(), 2);
        let a = m.runtimes.iter().find(|e| e.name == "fork-a").unwrap();
        assert!(a.own && a.bytes == 1500 && a.parts == [1000, 500, 0, 0]);
        let p = m.runtimes.iter().find(|e| e.name == "palmline").unwrap();
        assert!(!p.own && p.bytes == 30);
        // The unused files only.
        let c = clear(&Clear::Driver(nv.clone(), true));
        assert_eq!((c.files, c.bytes, c.own), (1, 60, false));
        assert!(data.join("shadercache/fork-a/nvidia/x.bin").is_file());
        // The runtime's parts: its settings and the data beside it stay, the marks go.
        let c = clear(&Clear::Runtime(a.clone()));
        assert_eq!((c.files, c.bytes, c.own), (2, 1500, true));
        assert!(data.join("cache/fork-a/settings.ini").is_file() && data.join("cache/fork-a").is_dir());
        assert!(!data.join("cache/fork-a/shaders-prepared-1-2.txt").exists());
        let c = clear(&Clear::Runtime(p.clone()));
        assert_eq!(c.bytes, 30);
        assert!(data.join("prefixes/fork-b/umu/drive_c/users/steamuser/AppData/Local/palmline/data/save.sav").is_file());
        // Mesa whole: its folders stay (empty), what is beside them stays.
        let c = clear(&Clear::Driver(mesa.clone(), false));
        assert_eq!(c.bytes, 15);
        assert!(home.join("mesa_shader_cache_db").is_dir() && home.join("other/keep.txt").is_file());
        let _ = std::fs::remove_dir_all(&t);
    }

    #[test]
    fn a_setting_pointing_elsewhere_is_not_taken_whole() {
        let t = temp("env");
        file(&t.join("Documents/letter.txt"), 4);
        file(&t.join("Documents/GLCache/c.bin"), 4);
        assert_eq!(env_dirs(&t.join("Documents"), &["GLCache"]), [t.join("Documents/GLCache")]);
        assert_eq!(env_dirs(&t.join("Documents/GLCache"), &["GLCache"]), [t.join("Documents/GLCache")]);
        let _ = std::fs::remove_dir_all(&t);
    }

    #[test]
    fn full() {
        let e = RtCache { bytes: 3 * GB, free_gb: 10.0, ..Default::default() };
        assert!(e.full() && e.low_disk());
        let e = RtCache { bytes: 3 * GB, free_gb: 100.0, ..Default::default() };
        assert!(!e.full());
        let e = RtCache { bytes: 41 * GB, free_gb: -1.0, ..Default::default() };
        assert!(e.full() && !e.low_disk());
    }
}
