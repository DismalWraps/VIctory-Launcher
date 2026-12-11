// Updates of a whole Palmline package (palmline.exe, shader-replace/, D3D12/, SDL3, its texts and
// the Palmline Launcher of both systems): one update for the runtime and the launcher together.
// The format is the Windows launcher's too:
//   <package>/VERSION             one line, the package's version (2026.12.06, 2026.12.06.2)
//   <package>/update-source.txt   one line, the https address of the manifest; '#' lines are notes;
//                                 missing or empty: no updates (no address is built in)
//   the manifest (JSON)           {"version", "url" (https, a zip), "sha256", "size", "notes"}
// Only when a button asks: the manifest is read; then the zip is fetched into the launcher's data
// folder, its SHA-256 compared, unpacked beside the package (<package>.new), what the player added
// to the package carried over, and the two folders swapped by renaming (<package>.old-<version>
// keeps the one before, for going back). The game's folder and the launcher's data are not
// touched.

use crate::store;
use serde::Deserialize;
use std::fs;
use std::io::Read;
use std::path::{Path, PathBuf};

#[derive(Clone, Debug, Default, Deserialize, PartialEq)]
#[serde(default)]
pub struct Manifest {
    pub version: String,
    pub url: String,
    pub sha256: String,
    pub size: u64,
    pub notes: String,
}

/// A version as the package writes it: digits and dots (and a few signs), nothing else.
fn good_version(v: &str) -> bool {
    !v.is_empty() && v.len() <= 40 && v.chars().all(|c| c.is_ascii_alphanumeric() || ".-_+".contains(c)) && v.chars().next().map(|c| c.is_ascii_alphanumeric()).unwrap_or(false)
}

/// The package's version (its VERSION file), where it has one.
pub fn package_version(pkg: &Path) -> Option<String> {
    let text = fs::read_to_string(pkg.join("VERSION")).ok()?;
    let v = text.lines().map(str::trim).find(|l| !l.is_empty() && !l.starts_with('#'))?.to_string();
    good_version(&v).then_some(v)
}

/// The address of the manifest (update-source.txt): None where there is none (updates off).
pub fn update_source(pkg: &Path) -> Option<String> {
    let text = fs::read_to_string(pkg.join("update-source.txt")).ok()?;
    source_of(&text)
}
pub fn source_of(text: &str) -> Option<String> {
    let l = text.lines().map(str::trim).find(|l| !l.is_empty() && !l.starts_with('#'))?;
    (l.starts_with("https://") && !l.contains(char::is_whitespace) && l.len() > 8).then(|| l.to_string())
}

/// A manifest read and checked: a version, an https zip, a SHA-256 of 64 hex digits.
pub fn read_manifest(text: &str) -> Result<Manifest, String> {
    let mut m: Manifest = serde_json::from_str(text).map_err(|e| format!("manifest: {}", e))?;
    m.sha256 = m.sha256.trim().to_lowercase();
    if !good_version(&m.version) {
        return Err(format!("manifest: version \"{}\"", m.version));
    }
    if !m.url.starts_with("https://") || m.url.contains(char::is_whitespace) {
        return Err("manifest: the url is not https".into());
    }
    if m.sha256.len() != 64 || !m.sha256.chars().all(|c| c.is_ascii_hexdigit()) {
        return Err("manifest: no SHA-256".into());
    }
    Ok(m)
}

/// Whether version `a` is newer than `b` (numbers between the dots).
pub fn newer(a: &str, b: &str) -> bool {
    crate::net::newer(a, b)
}

fn agent() -> ureq::Agent {
    ureq::AgentBuilder::new()
        .user_agent(concat!("Palmline-Launcher-Linux/", env!("CARGO_PKG_VERSION")))
        .timeout_connect(std::time::Duration::from_secs(15))
        .timeout_read(std::time::Duration::from_secs(60))
        .build()
}

/// The manifest at the package's address.
pub fn fetch_manifest(url: &str) -> Result<Manifest, String> {
    let r = agent().get(url).call().map_err(|e| e.to_string())?;
    let mut text = String::new();
    r.into_reader().take(1 << 20).read_to_string(&mut text).map_err(|e| e.to_string())?;
    read_manifest(&text)
}

/// The folders beside the package that hold an earlier version (<package>.old-<version>), the
/// newest first.
pub fn previous(pkg: &Path) -> Vec<(PathBuf, String)> {
    let (Some(parent), Some(name)) = (pkg.parent(), pkg.file_name().map(|n| n.to_string_lossy().into_owned())) else { return Vec::new() };
    let pre = format!("{}.old-", name);
    let mut v: Vec<(PathBuf, String)> = fs::read_dir(parent)
        .map(|rd| rd.flatten().filter_map(|e| e.file_name().to_string_lossy().strip_prefix(&pre).map(|ver| (e.path(), ver.to_string()))).filter(|(p, _)| p.is_dir()).collect())
        .unwrap_or_default();
    v.sort_by(|a, b| if newer(&a.1, &b.1) { std::cmp::Ordering::Less } else if newer(&b.1, &a.1) { std::cmp::Ordering::Greater } else { b.1.cmp(&a.1) });
    v
}

/// Whether the package and the game's folder lie apart (neither within the other).
pub fn apart(pkg: &Path, game: Option<&Path>) -> bool {
    let Some(g) = game else { return true };
    let (a, b) = (fs::canonicalize(pkg).unwrap_or_else(|_| pkg.to_path_buf()), fs::canonicalize(g).unwrap_or_else(|_| g.to_path_buf()));
    !store::within(&a, &b) && !store::within(&b, &a)
}

/// The update put in place: fetched into `cache`, compared, unpacked beside the package, what the
/// player added carried over, and swapped. What came of it: the folder the version before is in.
pub fn install(pkg: &Path, m: &Manifest, cache: &Path, game: Option<&Path>, progress: &dyn Fn(u64, u64)) -> Result<PathBuf, String> {
    if !apart(pkg, game) {
        return Err("the package and the game's folder lie within each other: nothing is changed".into());
    }
    fs::create_dir_all(cache).map_err(|e| e.to_string())?;
    let file = cache.join(format!("palmline-{}.zip", m.version));
    let r = agent().get(&m.url).call().map_err(|e| e.to_string())?;
    let mut body = r.into_reader().take(8 << 30);
    let mut out = fs::File::create(&file).map_err(|e| e.to_string())?;
    let mut buf = vec![0u8; 1 << 16];
    let mut got = 0u64;
    loop {
        let n = body.read(&mut buf).map_err(|e| e.to_string())?;
        if n == 0 {
            break;
        }
        std::io::Write::write_all(&mut out, &buf[..n]).map_err(|e| e.to_string())?;
        got += n as u64;
        progress(got, m.size);
    }
    drop(out);
    let res = install_zip(pkg, m, &file);
    let _ = fs::remove_file(&file);
    res
}

/// The zip, fetched already, compared and put in place (the part without the network).
pub fn install_zip(pkg: &Path, m: &Manifest, file: &Path) -> Result<PathBuf, String> {
    let sha = store::sha256_file(file).map_err(|e| e.to_string())?;
    if sha != m.sha256 {
        return Err(format!("SHA-256 {} ≠ {}: not taken", sha, m.sha256));
    }
    let name = pkg.file_name().ok_or("no package folder")?.to_string_lossy().into_owned();
    let parent = pkg.parent().ok_or("no package folder")?;
    let stage = parent.join(format!("{}.new", name));
    let _ = fs::remove_dir_all(&stage);
    fs::create_dir_all(&stage).map_err(|e| e.to_string())?;
    let res = (|| -> Result<PathBuf, String> {
        let f = fs::File::open(file).map_err(|e| e.to_string())?;
        let mut z = zip::ZipArchive::new(f).map_err(|e| e.to_string())?;
        for i in 0..z.len() {
            let e = z.by_index(i).map_err(|e| e.to_string())?;
            if e.enclosed_name().is_none() {
                return Err(format!("{}: leads out of the folder", e.name()));
            }
        }
        z.extract(&stage).map_err(|e| e.to_string())?;
        // (The package at the zip's top, or in its one folder.)
        let mut root = stage.clone();
        if !root.join("VERSION").is_file() {
            let dirs: Vec<PathBuf> = fs::read_dir(&stage).map_err(|e| e.to_string())?.flatten().map(|e| e.path()).collect();
            if dirs.len() == 1 && dirs[0].is_dir() {
                root = dirs[0].clone();
            }
        }
        if package_version(&root).as_deref() != Some(m.version.as_str()) {
            return Err(format!("the package's VERSION is not {}", m.version));
        }
        if !root.join("palmline.exe").is_file() {
            return Err("no palmline.exe in the package".into());
        }
        // (The player's mods, their settings and hotkeys are merged into the mods the new package
        // brings; a bundled mod the player removed is not brought back: mods.rs, merge_folder.)
        crate::mods::merge_folder(pkg, &root);
        // (What the player added to the package (its logs, an ini of their own) comes along.)
        if let Ok(rd) = fs::read_dir(pkg) {
            for e in rd.flatten() {
                let to = root.join(e.file_name());
                if !to.exists() {
                    if e.path().is_dir() {
                        store::copy_tree(&e.path(), &to).map_err(|x| x.to_string())?;
                    } else {
                        fs::copy(e.path(), &to).map_err(|x| x.to_string())?;
                    }
                }
            }
        }
        let was = package_version(pkg).unwrap_or_else(|| "before".into());
        let old = parent.join(format!("{}.old-{}", name, was));
        // (One version before is kept.)
        for (p, _) in previous(pkg) {
            let _ = fs::remove_dir_all(p);
        }
        fs::rename(pkg, &old).map_err(|e| e.to_string())?;
        if let Err(e) = fs::rename(&root, pkg) {
            let _ = fs::rename(&old, pkg);
            return Err(e.to_string());
        }
        Ok(old)
    })();
    let _ = fs::remove_dir_all(&stage);
    res
}

/// Back to the version before: the package that is there now is set aside and the newest one
/// before put in its place. What came of it: the version now in place.
pub fn rollback(pkg: &Path) -> Result<String, String> {
    let Some((old, ver)) = previous(pkg).into_iter().next() else { return Err("no version before".into()) };
    let name = pkg.file_name().ok_or("no package folder")?.to_string_lossy().into_owned();
    let now = package_version(pkg).unwrap_or_else(|| "now".into());
    let aside = pkg.with_file_name(format!("{}.rolled-back-{}", name, now));
    let _ = fs::remove_dir_all(&aside);
    fs::rename(pkg, &aside).map_err(|e| e.to_string())?;
    if let Err(e) = fs::rename(&old, pkg) {
        let _ = fs::rename(&aside, pkg);
        return Err(e.to_string());
    }
    let _ = fs::remove_dir_all(&aside);
    Ok(ver)
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::io::Write;

    fn zip_of(files: &[(&str, &[u8])]) -> Vec<u8> {
        let mut buf = std::io::Cursor::new(Vec::new());
        {
            let mut z = zip::ZipWriter::new(&mut buf);
            let o = zip::write::SimpleFileOptions::default();
            for (n, b) in files {
                z.start_file(*n, o).unwrap();
                z.write_all(b).unwrap();
            }
            z.finish().unwrap();
        }
        buf.into_inner()
    }

    #[test]
    fn sources_and_manifests() {
        assert_eq!(source_of("# where updates come from\nhttps://example.invalid/palmline.json\n"), Some("https://example.invalid/palmline.json".into()));
        assert_eq!(source_of(""), None);
        assert_eq!(source_of("http://example.invalid/x.json"), None);
        assert_eq!(source_of("# nothing yet\n"), None);
        let ok = format!("{{\"version\":\"2026.12.07\",\"url\":\"https://example.invalid/p.zip\",\"sha256\":\"{}\",\"size\":5,\"notes\":\"n\"}}", "A".repeat(64));
        let m = read_manifest(&ok).unwrap();
        assert_eq!((m.version.as_str(), m.size, m.sha256.len()), ("2026.12.07", 5, 64));
        assert!(m.sha256.chars().all(|c| c == 'a'));
        assert!(read_manifest(&ok.replace("https://", "http://")).is_err());
        assert!(read_manifest(&ok.replace(&"A".repeat(64), "abc")).is_err());
        assert!(read_manifest(&ok.replace("2026.12.07", "../x")).is_err());
        assert!(newer("2026.12.07", "2026.12.06.2"));
        assert!(!newer("2026.12.06", "2026.12.06"));
    }

    #[test]
    fn swap_and_back() {
        let base = std::env::temp_dir().join(format!("pl-update-test-{}", std::process::id()));
        let _ = fs::remove_dir_all(&base);
        let pkg = base.join("Palmline");
        fs::create_dir_all(pkg.join("logs")).unwrap();
        fs::write(pkg.join("VERSION"), "2026.12.06\n").unwrap();
        fs::write(pkg.join("palmline.exe"), "old").unwrap();
        fs::write(pkg.join("logs/play.log"), "mine").unwrap();
        fs::write(pkg.join("controls.ini"), "mine").unwrap();
        let game = base.join("Game");
        fs::create_dir_all(&game).unwrap();
        fs::write(game.join("game.exe"), "game").unwrap();
        // A zip with one top folder; another SHA-256 is refused, a VERSION that differs too.
        let bytes = zip_of(&[("Palmline-2026.12.07/VERSION", b"2026.12.07\n"), ("Palmline-2026.12.07/palmline.exe", b"new"), ("Palmline-2026.12.07/shader-replace/a.dxil", b"x")]);
        let zf = base.join("p.zip");
        fs::write(&zf, &bytes).unwrap();
        let sha = store::sha256_file(&zf).unwrap();
        let mut m = Manifest { version: "2026.12.07".into(), url: "https://example.invalid/p.zip".into(), sha256: "0".repeat(64), size: 0, notes: String::new() };
        assert!(install_zip(&pkg, &m, &zf).unwrap_err().contains("not taken"));
        assert_eq!(fs::read_to_string(pkg.join("palmline.exe")).unwrap(), "old");
        m.sha256 = sha.clone();
        m.version = "2026.12.08".into();
        assert!(install_zip(&pkg, &m, &zf).is_err());
        m.version = "2026.12.07".into();
        let old = install_zip(&pkg, &m, &zf).unwrap();
        assert_eq!(fs::read_to_string(pkg.join("palmline.exe")).unwrap(), "new");
        assert_eq!(package_version(&pkg).as_deref(), Some("2026.12.07"));
        assert_eq!(fs::read_to_string(pkg.join("logs/play.log")).unwrap(), "mine");
        assert_eq!(fs::read_to_string(pkg.join("controls.ini")).unwrap(), "mine");
        assert!(old.ends_with("Palmline.old-2026.12.06"));
        assert_eq!(previous(&pkg).len(), 1);
        assert!(!base.join("Palmline.new").exists());
        assert_eq!(fs::read_to_string(game.join("game.exe")).unwrap(), "game");
        // Back to the one before.
        assert_eq!(rollback(&pkg).unwrap(), "2026.12.06");
        assert_eq!(fs::read_to_string(pkg.join("palmline.exe")).unwrap(), "old");
        assert!(previous(&pkg).is_empty());
        // Not where the game lies within the package.
        assert!(!apart(&base, Some(&game)));
        assert!(apart(&pkg, Some(&game)));
        let _ = fs::remove_dir_all(&base);
    }
}
