// The network, only when a button asks for it: a fork's latest release on GitHub (its list of
// files, then the one file chosen, compared with the SHA-256 GitHub names for it), and the
// launcher's own latest release (the address github.com answers with, not the API).
// Everything runs beside the window, on a thread of its own; what came of it comes back as a
// message.

use crate::store;
use serde::Deserialize;
use std::fs;
use std::io::Read;
use std::path::{Path, PathBuf};

const AGENT: &str = concat!("VIctory-Launcher-Linux/", env!("CARGO_PKG_VERSION"));

fn agent() -> ureq::Agent {
    ureq::AgentBuilder::new().user_agent(AGENT).timeout_connect(std::time::Duration::from_secs(15)).timeout_read(std::time::Duration::from_secs(60)).build()
}

/// `owner/name`, or a github.com link to it, as `owner/name`.
pub fn repo_of(text: &str) -> Option<String> {
    let t = text.trim().trim_end_matches('/').trim_end_matches(".git");
    let t = t.strip_prefix("https://github.com/").or_else(|| t.strip_prefix("http://github.com/")).or_else(|| t.strip_prefix("github.com/")).unwrap_or(t);
    let parts: Vec<&str> = t.split('/').collect();
    if parts.len() < 2 {
        return None;
    }
    let ok = |s: &str| !s.is_empty() && s.chars().all(|c| c.is_ascii_alphanumeric() || "_.-".contains(c)) && s != "." && s != "..";
    if ok(parts[0]) && ok(parts[1]) && (parts.len() == 2 || t.starts_with(parts[0])) {
        Some(format!("{}/{}", parts[0], parts[1]))
    } else {
        None
    }
}

#[derive(Deserialize)]
struct ApiRelease {
    tag_name: String,
    assets: Vec<ApiAsset>,
}
#[derive(Deserialize)]
struct ApiAsset {
    name: String,
    browser_download_url: String,
    size: u64,
    #[serde(default)]
    digest: Option<String>,
}

#[derive(Clone, Debug, Default)]
pub struct Release {
    pub tag: String,
    pub name: String,
    pub url: String,
    pub size: u64,
    pub sha256: String,
    /// A list of checksums the release has beside the file (SHA256SUMS.txt, <file>.sha256): its
    /// address and name; fetched after the file and compared with it.
    pub sums: String,
    pub sums_name: String,
}

/// Whether an asset's name is a list of checksums (`SHA256SUMS`, `checksums.txt`, `<file>.sha256`).
pub fn is_sums_name(name: &str) -> bool {
    let n = name.to_lowercase();
    let stem = n.strip_suffix(".txt").unwrap_or(&n);
    ["sha256sums", "sha256sum", "checksums", "checksum", "sha256", "sums"].contains(&stem) || stem.ends_with(".sha256") || stem.ends_with(".sha256sum") || stem.ends_with(".sha256sums")
}

/// What a list of checksums says of a file: its line (`<hex>  <name>`, `<hex> *<name>`, or the
/// bare hex of a list made for one file) compared with the SHA-256 the file has.
#[derive(Debug, PartialEq)]
pub enum Sums {
    Match,
    Mismatch(String),
    NotListed,
}
pub fn check_sums(text: &str, name: &str, sha: &str) -> Sums {
    let hex = |s: &str| s.len() == 64 && s.chars().all(|c| c.is_ascii_hexdigit());
    let sha = sha.to_lowercase();
    let lines: Vec<&str> = text.lines().map(|l| l.trim()).filter(|l| !l.is_empty() && !l.starts_with('#')).collect();
    for l in &lines {
        let mut it = l.split_whitespace();
        let (Some(h), Some(f)) = (it.next(), it.next()) else { continue };
        let f = f.trim_start_matches('*');
        let f = f.rsplit(['/', '\\']).next().unwrap_or(f);
        if hex(h) && f == name {
            return if h.to_lowercase() == sha { Sums::Match } else { Sums::Mismatch(h.to_lowercase()) };
        }
    }
    // (A list of one bare hash: made for this file.)
    if lines.len() == 1 && hex(lines[0]) {
        return if lines[0].to_lowercase() == sha { Sums::Match } else { Sums::Mismatch(lines[0].to_lowercase()) };
    }
    Sums::NotListed
}

/// A text fetched (at most `limit` bytes).
pub fn fetch_text(url: &str, limit: u64) -> Result<String, String> {
    let r = agent().get(url).set("Accept", "application/json, text/plain, */*").call().map_err(|e| e.to_string())?;
    let mut s = String::new();
    r.into_reader().take(limit).read_to_string(&mut s).map_err(|e| e.to_string())?;
    Ok(s)
}

/// The project's latest release and the file of it that can be run here (Read-Release of the
/// Windows launcher: a program before an archive; an archive that names Windows before one that
/// does not; never an installer).
pub fn latest_release(repo: &str) -> Result<Option<Release>, String> {
    let r = agent().get(&format!("https://api.github.com/repos/{}/releases/latest", repo)).set("Accept", "application/vnd.github+json").call();
    let r = match r {
        Ok(r) => r,
        Err(ureq::Error::Status(404, _)) => return Ok(None),
        Err(e) => return Err(e.to_string()),
    };
    let rel: ApiRelease = r.into_json().map_err(|e| e.to_string())?;
    let good_tag = !rel.tag_name.is_empty() && rel.tag_name.chars().all(|c| c.is_ascii_alphanumeric() || "._+-".contains(c));
    if !good_tag {
        return Ok(None);
    }
    let prefix = format!("https://github.com/{}/releases/download/", repo);
    let assets: Vec<&ApiAsset> = rel
        .assets
        .iter()
        .filter(|a| a.browser_download_url.starts_with(&prefix) && (a.name.ends_with(".exe") || a.name.ends_with(".zip")) && !a.name.contains('/') && !a.name.starts_with('.'))
        .collect();
    let low = |a: &&ApiAsset| a.name.to_lowercase();
    let bad = |n: &str| ["linux", "mac", "darwin", "arm", "symbols", "pdb", "source"].iter().any(|x| n.contains(x));
    let mut pick = assets.iter().find(|a| low(a).ends_with(".exe") && !low(a).contains("setup") && !low(a).contains("install")).copied();
    if pick.is_none() {
        pick = assets.iter().find(|a| low(a).ends_with(".zip") && ["win", "x64", "x86_64"].iter().any(|x| low(a).contains(x)) && !bad(&low(a))).copied();
    }
    if pick.is_none() {
        let zips: Vec<&&ApiAsset> = assets.iter().filter(|a| low(a).ends_with(".zip") && !bad(&low(a))).collect();
        if zips.len() == 1 {
            pick = Some(*zips[0]);
        }
    }
    // (The list of checksums beside the release: the one made for the file first, else a common list.)
    let sums: Vec<&ApiAsset> = rel.assets.iter().filter(|a| a.browser_download_url.starts_with(&prefix) && is_sums_name(&a.name) && !a.name.contains('/') && a.size < (1 << 20)).collect();
    Ok(pick.map(|a| {
        let want = format!("{}.sha256", a.name.to_lowercase());
        let own = sums.iter().find(|s| s.name.to_lowercase().starts_with(&want)).or_else(|| sums.iter().find(|s| !s.name.to_lowercase().ends_with(".sha256")));
        let (sums_url, sums_name) = own.map(|s| (s.browser_download_url.clone(), s.name.clone())).unwrap_or_default();
        Release {
        sums: sums_url,
        sums_name,
        tag: rel.tag_name.clone(),
        name: a.name.clone(),
        url: a.browser_download_url.clone(),
        size: a.size,
        sha256: a.digest.as_deref().and_then(|d| d.strip_prefix("sha256:")).filter(|d| d.len() == 64 && d.chars().all(|c| c.is_ascii_hexdigit())).map(|d| d.to_lowercase()).unwrap_or_default(),
        }
    }))
}

/// The file fetched to `<folder>.download`, its SHA-256 compared with the one GitHub names (a
/// file with another is not taken), unpacked beside the version that is there, and put in its
/// place in one step; the one before is kept as `<folder>.old`. What came of it: the SHA-256.
pub fn install_release(rel: &Release, folder: &Path, progress: &dyn Fn(u64, u64)) -> Result<(String, String), String> {
    let parent = folder.parent().ok_or("no folder")?;
    fs::create_dir_all(parent).map_err(|e| e.to_string())?;
    let file = PathBuf::from(format!("{}.download", folder.display()));
    let r = agent().get(&rel.url).call().map_err(|e| e.to_string())?;
    let mut body = r.into_reader().take(2 << 30);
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
        progress(got, rel.size);
    }
    drop(out);
    let sha = store::sha256_file(&file).map_err(|e| e.to_string())?;
    if !rel.sha256.is_empty() && sha != rel.sha256 {
        let _ = fs::remove_file(&file);
        return Err(format!("SHA-256 {} ≠ {}", sha, rel.sha256));
    }
    // (The list of checksums beside the release, where it has one: fetched now and compared. A
    // file it names with another SHA-256 is not taken; one it does not name, or a list that cannot
    // be fetched, is said, not an error.)
    let mut note = String::new();
    if !rel.sums.is_empty() {
        match fetch_text(&rel.sums, 1 << 20) {
            Ok(t) => match check_sums(&t, &rel.name, &sha) {
                Sums::Match => note = format!("sumsChecked|{}", rel.sums_name),
                Sums::Mismatch(want) => {
                    let _ = fs::remove_file(&file);
                    return Err(format!("SHA-256 {} ≠ {} ({})", sha, want, rel.sums_name));
                }
                Sums::NotListed => note = format!("sumsNotListed|{}", rel.sums_name),
            },
            Err(e) => note = format!("sumsUnreadable|{}|{}", rel.sums_name, e),
        }
    }
    let stage = PathBuf::from(format!("{}.new", folder.display()));
    let _ = fs::remove_dir_all(&stage);
    fs::create_dir_all(&stage).map_err(|e| e.to_string())?;
    let res = (|| -> Result<(), String> {
        if rel.name.to_lowercase().ends_with(".zip") {
            let f = fs::File::open(&file).map_err(|e| e.to_string())?;
            let mut z = zip::ZipArchive::new(f).map_err(|e| e.to_string())?;
            for i in 0..z.len() {
                let e = z.by_index(i).map_err(|e| e.to_string())?;
                if e.enclosed_name().is_none() {
                    return Err(format!("{}: leads out of the folder", e.name()));
                }
            }
            z.extract(&stage).map_err(|e| e.to_string())?;
        } else {
            fs::copy(&file, stage.join(&rel.name)).map_err(|e| e.to_string())?;
        }
        let rec = serde_json::json!({ "release": rel.tag, "file": rel.name, "from": rel.url, "sha256": sha, "compared": !rel.sha256.is_empty() || note.starts_with("sumsChecked"), "sums": note, "at": store::now_text() });
        store::write_whole(&stage.join("launcher-install.json"), &serde_json::to_string_pretty(&rec).unwrap_or_default()).map_err(|e| e.to_string())?;
        let old = PathBuf::from(format!("{}.old", folder.display()));
        // (The player's mods, hotkeys and the mods' settings of the version in place come along.)
        if folder.exists() {
            crate::mods::merge_folder(&crate::mods::package_root(folder), &crate::mods::package_root(&stage));
        }
        if folder.exists() {
            let _ = fs::remove_dir_all(&old);
            fs::rename(folder, &old).map_err(|e| e.to_string())?;
        }
        if let Err(e) = fs::rename(&stage, folder) {
            if old.exists() {
                let _ = fs::rename(&old, folder);
            }
            return Err(e.to_string());
        }
        Ok(())
    })();
    let _ = fs::remove_file(&file);
    if let Err(e) = res {
        let _ = fs::remove_dir_all(&stage);
        return Err(e);
    }
    Ok((sha, note))
}

/// The launcher's own latest release, from the address github.com answers with for
/// `<project>/releases/latest` (no API): its tag.
pub fn latest_launcher_tag(repo: &str) -> Result<String, String> {
    let a = ureq::AgentBuilder::new().user_agent(AGENT).redirects(0).timeout_connect(std::time::Duration::from_secs(15)).build();
    let url = format!("https://github.com/{}/releases/latest", repo);
    let r = match a.head(&url).call() {
        Ok(r) => r,
        Err(ureq::Error::Status(_, r)) => r,
        Err(e) => return Err(e.to_string()),
    };
    let loc = r.header("location").ok_or("no answer")?;
    let tag = loc.rsplit("/tag/").next().filter(|_| loc.contains("/tag/")).ok_or("no release")?;
    Ok(tag.to_string())
}

/// Whether version `a` (v1.2.3) is newer than `b`.
pub fn newer(a: &str, b: &str) -> bool {
    let p = |s: &str| s.trim_start_matches('v').split(['.', '-']).map(|x| x.parse::<u64>().unwrap_or(0)).collect::<Vec<_>>();
    p(a) > p(b)
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn repos() {
        assert_eq!(repo_of("owner/name"), Some("owner/name".into()));
        assert_eq!(repo_of("https://github.com/owner/na.me.git"), Some("owner/na.me".into()));
        assert_eq!(repo_of("https://github.com/owner/name/tree/main"), Some("owner/name".into()));
        assert_eq!(repo_of("owner"), None);
        assert_eq!(repo_of("../x"), None);
        assert!(newer("v1.6.0", "1.5.0"));
        assert!(!newer("v1.5.0", "1.5.0"));
    }
    #[test]
    fn lists_of_checksums() {
        let a = "a".repeat(64);
        let b = "b".repeat(64);
        assert!(is_sums_name("SHA256SUMS.txt") && is_sums_name("SHA256SUMS") && is_sums_name("checksums.txt") && is_sums_name("x.zip.sha256") && is_sums_name("x.zip.sha256sum"));
        assert!(!is_sums_name("x.zip") && !is_sums_name("source.tar.gz") && !is_sums_name("notes.txt"));
        let list = format!("# sums
{}  other.zip
{} *Palmline-win.zip
", b, a.to_uppercase());
        assert_eq!(check_sums(&list, "Palmline-win.zip", &a), Sums::Match);
        assert_eq!(check_sums(&list, "other.zip", &a), Sums::Mismatch(b.clone()));
        assert_eq!(check_sums(&list, "third.zip", &a), Sums::NotListed);
        // (A list made for one file: the bare hash; a path in front of the name.)
        assert_eq!(check_sums(&format!("{}
", a), "x.zip", &a), Sums::Match);
        assert_eq!(check_sums(&format!("{}
", b), "x.zip", &a), Sums::Mismatch(b.clone()));
        assert_eq!(check_sums(&format!("{}  dist/x.zip
", a), "x.zip", &a), Sums::Match);
        assert_eq!(check_sums("", "x.zip", &a), Sums::NotListed);
    }
}
