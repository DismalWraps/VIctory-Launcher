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

/// `owner/name`, or a github.com link to it, as `owner/name`; a project on a Gitea, Forgejo or
/// Codeberg host as its https address (`https://<host>/<owner>/<name>`).
pub fn repo_of(text: &str) -> Option<String> {
    if let Some((host, owner, name)) = forge(text) {
        return Some(format!("https://{}/{}/{}", host, owner, name));
    }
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

/// A project on a host of its own (Gitea, Forgejo, Codeberg): host, owner, name. Only https, only
/// a host name of letters, digits, dots and dashes; github.com is not one.
pub fn forge(text: &str) -> Option<(String, String, String)> {
    let t = text.trim().strip_prefix("https://")?;
    let mut parts = t.split('/');
    let host = parts.next()?.to_lowercase();
    let (owner, name) = (parts.next()?, parts.next()?.trim_end_matches(".git"));
    let rest: Vec<&str> = parts.filter(|x| !x.is_empty()).collect();
    let host_ok = host.contains('.') && host.chars().all(|c| c.is_ascii_alphanumeric() || ".-".contains(c)) && !host.starts_with('.') && !host.starts_with('-');
    let ok = |s: &str| !s.is_empty() && s.chars().all(|c| c.is_ascii_alphanumeric() || "_.-".contains(c)) && s != "." && s != ".." && !s.starts_with('-');
    let github = ["github.com", "www.github.com", "api.github.com", "raw.githubusercontent.com", "objects.githubusercontent.com"].contains(&host.as_str());
    // (An address of a page of it is the project too: /releases, /src/branch/main ...)
    let page = rest.is_empty() || ["releases", "src", "tree", "archive", "tags", "commits", "issues", "wiki", "-"].contains(&rest[0]);
    (host_ok && !github && ok(owner) && ok(name) && page).then(|| (host, owner.to_string(), name.to_string()))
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
    #[serde(default)]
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
    /// Where it was found when not on the project's GitHub page: the host its README says the
    /// code and releases moved to.
    pub moved: String,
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
/// does not; never an installer). A project on a forge is asked through its API (the same form as
/// GitHub's); a GitHub project with nothing to run whose README says its code moved to such a host
/// is followed there (`Release::moved`).
pub fn latest_release(repo: &str) -> Result<Option<Release>, String> {
    if let Some((host, owner, name)) = forge(repo) {
        return forge_release(&host, &owner, &name);
    }
    let r = agent().get(&format!("https://api.github.com/repos/{}/releases/latest", repo)).set("Accept", "application/vnd.github+json").call();
    let found = match r {
        Ok(r) => {
            let rel: ApiRelease = r.into_json().map_err(|e| e.to_string())?;
            pick_release(&rel, &format!("https://github.com/{}/releases/download/", repo))
        }
        // (A repository blocked for legal reasons answers 451 here as well: why_none says which.)
        Err(ureq::Error::Status(404 | 451, _)) => None,
        Err(ureq::Error::Status(403 | 429, _)) => return Err(RATE.into()),
        Err(e) => return Err(e.to_string()),
    };
    if found.is_some() {
        return Ok(found);
    }
    if let Some(url) = moved_to(repo) {
        if let Some((host, owner, name)) = forge(&url) {
            if let Ok(Some(mut rel)) = forge_release(&host, &owner, &name) {
                rel.moved = url;
                return Ok(Some(rel));
            }
        }
    }
    Ok(None)
}

/// What a lookup answers when GitHub's lookups for the hour are used up (said in words by the window).
pub const RATE: &str = "github-rate-limit";

fn forge_release(host: &str, owner: &str, name: &str) -> Result<Option<Release>, String> {
    let r = agent().get(&format!("https://{}/api/v1/repos/{}/{}/releases/latest", host, owner, name)).set("Accept", "application/json").call();
    match r {
        Ok(r) => {
            let rel: ApiRelease = r.into_json().map_err(|e| e.to_string())?;
            Ok(pick_release(&rel, &format!("https://{}/", host)))
        }
        Err(ureq::Error::Status(404, _)) => Ok(None),
        Err(e) => Err(e.to_string()),
    }
}

/// Of a release's files, the one that can be run here, and the list of checksums beside it.
/// Only files whose address begins with `prefix` (the project's own downloads).
fn pick_release(rel: &ApiRelease, prefix: &str) -> Option<Release> {
    let good_tag = !rel.tag_name.is_empty() && rel.tag_name.chars().all(|c| c.is_ascii_alphanumeric() || "._+-".contains(c));
    if !good_tag {
        return None;
    }
    let assets: Vec<&ApiAsset> = rel
        .assets
        .iter()
        .filter(|a| a.browser_download_url.starts_with(prefix) && (a.name.to_lowercase().ends_with(".exe") || a.name.to_lowercase().ends_with(".zip")) && !a.name.contains('/') && !a.name.contains('\\') && !a.name.starts_with('.'))
        .collect();
    let low = |a: &&ApiAsset| a.name.to_lowercase();
    let bad = |n: &str| ["linux", "mac", "darwin", "arm64", "aarch64", "symbols", "pdb", "source", "src"].iter().any(|x| n.contains(x));
    let helper = |n: &str| ["setup", "install", "update", "uninstall"].iter().any(|x| n.contains(x));
    let mut pick = assets.iter().find(|a| low(a).ends_with(".exe") && !helper(&low(a)) && !low(a).contains("launcher")).copied();
    if pick.is_none() {
        pick = assets.iter().find(|a| low(a).ends_with(".zip") && ["win", "x64", "x86_64", "portable"].iter().any(|x| low(a).contains(x)) && !bad(&low(a))).copied();
    }
    if pick.is_none() {
        let zips: Vec<&&ApiAsset> = assets.iter().filter(|a| low(a).ends_with(".zip") && !bad(&low(a))).collect();
        if zips.len() == 1 {
            pick = Some(*zips[0]);
        }
    }
    // (The list of checksums beside the release: the one made for the file first, else a common list.)
    let sums: Vec<&ApiAsset> = rel.assets.iter().filter(|a| a.browser_download_url.starts_with(prefix) && is_sums_name(&a.name) && !a.name.contains('/') && a.size < (1 << 20)).collect();
    pick.map(|a| {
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
            moved: String::new(),
        }
    })
}

/// The forge a GitHub project's README says its code or releases moved to: an https address of a
/// project on another host, in a README that speaks of moving there, which that host's API knows
/// as a project. None where there is none.
pub fn moved_to(repo: &str) -> Option<String> {
    let text = fetch_text(&format!("https://raw.githubusercontent.com/{}/HEAD/README.md", repo), 256 << 10).ok()?;
    for url in moved_links(&text) {
        let (host, owner, name) = forge(&url)?;
        if let Ok(r) = agent().get(&format!("https://{}/api/v1/repos/{}/{}", host, owner, name)).set("Accept", "application/json").call() {
            if r.into_json::<serde_json::Value>().ok().and_then(|j| j.get("full_name").cloned()).is_some() {
                return Some(format!("https://{}/{}/{}", host, owner, name));
            }
        }
    }
    None
}

/// The forge addresses a README names where it speaks of the code or the releases being elsewhere
/// (moved, migrated, hosted on, mirror, Gitea, Forgejo, Codeberg), each once, at most three.
pub fn moved_links(text: &str) -> Vec<String> {
    let low = text.to_lowercase();
    let speaks = ["moved", "migrated", "hosted on", "hosted at", "lives on", "lives at", "now on", "mirror", "gitea", "forgejo", "codeberg", "code is on", "code is at", "releases are on", "releases are at", "development happens", "code:", "source:", "source code:", "repository:", "releases at", "own releases"].iter().any(|w| low.contains(w));
    if !speaks {
        return Vec::new();
    }
    let mut out: Vec<String> = Vec::new();
    let mut at = 0;
    while let Some(i) = text[at..].find("https://") {
        let start = at + i;
        let end = text[start..].find(|c: char| c.is_whitespace() || "()<>[]\"'`,;".contains(c)).map(|e| start + e).unwrap_or(text.len());
        let url = text[start..end].trim_end_matches(['.', ':', '!', '?']);
        if let Some((host, owner, name)) = forge(url) {
            let u = format!("https://{}/{}/{}", host, owner, name);
            let picture = [".png", ".jpg", ".svg", ".gif"].iter().any(|x| url.to_lowercase().ends_with(x)) || host.contains("shields.io") || host.contains("discord");
            if !picture && !out.contains(&u) {
                out.push(u);
            }
        }
        at = end.max(start + 8);
        if out.len() >= 3 {
            break;
        }
    }
    out
}

/// Why a project has no release to run here, where GitHub says: a key of the texts and what goes
/// into it ('' where nothing more is known, e.g. the lookups are used up for the hour).
pub fn why_none(repo: &str) -> (String, Vec<String>) {
    if forge(repo).is_some() {
        return ("repoNoRelease".into(), vec![repo.to_string()]);
    }
    match agent().get(&format!("https://api.github.com/repos/{}", repo)).set("Accept", "application/vnd.github+json").call() {
        Err(ureq::Error::Status(404, _)) => ("repoGone".into(), vec![repo.to_string()]),
        Err(ureq::Error::Status(451, _)) => ("repoDmca".into(), vec![repo.to_string()]),
        Err(ureq::Error::Status(403, _)) | Err(ureq::Error::Status(429, _)) => (String::new(), Vec::new()),
        Err(e) => ("netFailed".into(), vec![e.to_string()]),
        Ok(r) => {
            let j: serde_json::Value = r.into_json().unwrap_or_default();
            let empty = j.get("size").and_then(|x| x.as_u64()) == Some(0);
            if empty {
                return ("repoEmpty".into(), vec![repo.to_string()]);
            }
            // (Something there beside the README: source to build, or only a README and pictures.)
            match agent().get(&format!("https://api.github.com/repos/{}/contents/", repo)).set("Accept", "application/vnd.github+json").call() {
                Ok(r) => {
                    let names: Vec<String> = r.into_json::<serde_json::Value>().ok().and_then(|v| v.as_array().cloned()).unwrap_or_default().iter().filter_map(|e| e.get("name").and_then(|n| n.as_str()).map(|n| n.to_lowercase())).collect();
                    if source_names(&names) {
                        ("repoSourceOnly".into(), vec![repo.to_string()])
                    } else {
                        ("repoNothing".into(), vec![repo.to_string()])
                    }
                }
                Err(_) => ("repoNoRelease".into(), vec![repo.to_string()]),
            }
        }
    }
}

/// What a reason of why_none says of the repository itself: "takedown" (451), "missing" (404),
/// or None where it is there (or nothing is known).
pub fn gone_of(why: &str) -> Option<&'static str> {
    match why {
        "repoDmca" => Some("takedown"),
        "repoGone" => Some("missing"),
        _ => None,
    }
}

/// Whether a project's top folder holds source to build (by its files' names).
pub fn source_names(names: &[String]) -> bool {
    names.iter().any(|n| ["cargo.toml", "cmakelists.txt", "src", "crates", "runtime", "engine", "setup.py", "pyproject.toml", "build.ps1", "build.cmd", "build.sh", "makefile"].contains(&n.as_str()) || n.ends_with(".sln") || n.ends_with(".rs") || n.ends_with(".cpp") || n.ends_with(".c") || n.ends_with(".py"))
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
            unzip(&file, &stage)?;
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

/// A zip unpacked into `to`. A name with backslashes (zips packed by Windows tools that write them
/// so) is taken as folders; a name that leads out of the folder (absolute, a drive, "..") stops it.
pub fn unzip(file: &Path, to: &Path) -> Result<(), String> {
    let f = fs::File::open(file).map_err(|e| e.to_string())?;
    let mut z = zip::ZipArchive::new(f).map_err(|e| e.to_string())?;
    let mut plan: Vec<(usize, PathBuf, bool)> = Vec::new();
    for i in 0..z.len() {
        let e = z.by_index(i).map_err(|e| e.to_string())?;
        let raw = e.name().replace('\\', "/");
        let dir = raw.ends_with('/') || e.is_dir();
        let parts: Vec<&str> = raw.split('/').filter(|p| !p.is_empty() && *p != ".").collect();
        let bad = raw.starts_with('/') || parts.iter().any(|p| *p == ".." || p.contains(':'));
        if bad {
            return Err(format!("{}: leads out of the folder", e.name()));
        }
        if parts.is_empty() {
            continue;
        }
        plan.push((i, parts.iter().collect::<PathBuf>(), dir));
    }
    for (i, rel, dir) in plan {
        let out = to.join(&rel);
        if dir {
            fs::create_dir_all(&out).map_err(|e| e.to_string())?;
            continue;
        }
        if let Some(parent) = out.parent() {
            fs::create_dir_all(parent).map_err(|e| e.to_string())?;
        }
        let mut e = z.by_index(i).map_err(|e| e.to_string())?;
        let mut w = fs::File::create(&out).map_err(|e| e.to_string())?;
        std::io::copy(&mut e, &mut w).map_err(|e| e.to_string())?;
    }
    Ok(())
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
        // (Projects on a host of their own.)
        assert_eq!(repo_of("https://git.example.org/Owner/project"), Some("https://git.example.org/Owner/project".into()));
        assert_eq!(repo_of("https://codeberg.org/owner/name.git"), Some("https://codeberg.org/owner/name".into()));
        assert_eq!(repo_of("https://git.example.org/Owner/project/releases"), Some("https://git.example.org/Owner/project".into()));
        assert_eq!(forge("http://git.example.org/a/b"), None);
        assert_eq!(forge("https://github.com/a/b"), None);
        assert_eq!(forge("https://git.example.org/a/b/raw/main/x.png"), None);
        let sixmoon = "- **Download:** the installer.\n- **Code:** https://git.example.org/Owner/project\n- **Discord:** [x](https://discord.gg/abc)";
        assert_eq!(moved_links(sixmoon), vec!["https://git.example.org/Owner/project".to_string()]);
        let readme = "# Project\n\nThe code and the releases moved to https://git.example.org/Owner/project (Forgejo).\n![b](https://img.shields.io/badge/x/y)\nhttps://discord.gg/abc/def";
        assert_eq!(moved_links(readme), vec!["https://git.example.org/Owner/project".to_string()]);
        assert!(moved_links("See https://git.example.org/Owner/project for pictures.").is_empty());
        assert!(source_names(&["cargo.toml".into()]) && !source_names(&["readme.md".into(), "shot.png".into()]));
        assert!(newer("v1.6.0", "1.5.0"));
        assert!(!newer("v1.5.0", "1.5.0"));
    }
    #[test]
    fn the_file_of_a_release() {
        let asset = |n: &str| ApiAsset { name: n.into(), browser_download_url: format!("https://github.com/o/r/releases/download/v1/{}", n), size: 10, digest: None };
        let rel = |names: &[&str]| ApiRelease { tag_name: "v1".into(), assets: names.iter().map(|n| asset(n)).collect() };
        let pre = "https://github.com/o/r/releases/download/";
        assert_eq!(pick_release(&rel(&["sixmoon-setup.exe"]), pre).map(|r| r.name), None);
        assert_eq!(pick_release(&rel(&["Lator.zip"]), pre).map(|r| r.name), Some("Lator.zip".into()));
        assert_eq!(pick_release(&rel(&["port.exe", "port-linux.zip"]), pre).map(|r| r.name), Some("port.exe".into()));
        assert_eq!(pick_release(&rel(&["VIvidia-portable.zip", "VIvidia-src.zip"]), pre).map(|r| r.name), Some("VIvidia-portable.zip".into()));
    }
    #[test]
    fn zips_with_backslashes() {
        let dir = std::env::temp_dir().join(format!("vl-unzip-{}", std::process::id()));
        let _ = fs::remove_dir_all(&dir);
        fs::create_dir_all(&dir).unwrap();
        let zf = dir.join("a.zip");
        {
            let mut w = zip::ZipWriter::new(fs::File::create(&zf).unwrap());
            let o: zip::write::SimpleFileOptions = Default::default();
            w.start_file("VIvidia\\bin\\vividia.exe", o).unwrap();
            std::io::Write::write_all(&mut w, b"MZ").unwrap();
            w.start_file("readme.txt", o).unwrap();
            w.finish().unwrap();
        }
        unzip(&zf, &dir.join("out")).unwrap();
        assert!(dir.join("out/VIvidia/bin/vividia.exe").is_file());
        assert!(dir.join("out/readme.txt").is_file());
        let bad = dir.join("b.zip");
        {
            let mut w = zip::ZipWriter::new(fs::File::create(&bad).unwrap());
            w.start_file("..\\evil.exe", zip::write::SimpleFileOptions::default()).unwrap();
            w.finish().unwrap();
        }
        assert!(unzip(&bad, &dir.join("out2")).is_err());
        let _ = fs::remove_dir_all(&dir);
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
