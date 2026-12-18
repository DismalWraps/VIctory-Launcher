// NVIDIA's DLSS and Intel's XeSS fetched from their makers, only when a button asks and the
// question that follows is answered with yes. Neither may ride in Palmline's open-source package;
// where no game here brings them, they come from the makers' own repositories on GitHub
// (NVIDIA/DLSS and intel/xess), each at one fixed commit, every file with its size and SHA-256
// written down here, the maker's licence beside them. A file is fetched into a folder of its own
// first and taken only if its size and SHA-256 are the ones written down; if one of a kind is
// not, nothing of that kind is kept. The files go into the launcher's own folders dlss/ and xess/
// (which the launcher looks in anyway), replacing only files of the same names. These are Windows
// DLLs: the game runs them in Wine or Proton, as on Windows. nvngx_dlssd.dll (ray
// reconstruction) is not fetched: Palmline does not load it.

use crate::store;
use std::fs;
use std::io::Read;
use std::path::{Path, PathBuf};

pub struct File {
    pub path: &'static str,
    pub size: u64,
    pub sha: &'static str,
}

pub struct Kind {
    /// Also the name of its folder in the launcher's own.
    pub id: &'static str,
    pub who: &'static str,
    pub version: &'static str,
    pub page: &'static str,
    pub licence: &'static str,
    pub base: &'static str,
    pub files: &'static [File],
}

impl Kind {
    pub fn name(f: &File) -> &'static str {
        f.path.rsplit('/').next().unwrap_or(f.path)
    }
    pub fn size(&self) -> u64 {
        self.files.iter().map(|f| f.size).sum()
    }
    /// The DLLs' names, for the question.
    pub fn dlls(&self) -> String {
        self.files.iter().map(Kind::name).filter(|n| n.ends_with(".dll")).collect::<Vec<_>>().join(", ")
    }
}

pub const DLSS: Kind = Kind {
    id: "dlss",
    who: "NVIDIA DLSS",
    version: "310.9.16",
    page: "https://github.com/NVIDIA/DLSS/tree/v310.9.16",
    licence: "https://github.com/NVIDIA/DLSS/blob/v310.9.16/LICENSE.txt",
    base: "https://raw.githubusercontent.com/NVIDIA/DLSS/9981c6350dc58c0ce21f024fd65e31e851c31689/",
    files: &[
        File { path: "lib/Windows_x86_64/rel/nvngx_dlss.dll", size: 58956912, sha: "d00b5b0ab29c3ca101b70c3a5ecb3a01b7ef33766a3383a28a18623083e6123e" },
        File { path: "lib/Windows_x86_64/rel/nvngx_dlssg.dll", size: 7506544, sha: "8d59d49b36410dd6b62fef2503a5871d347415bd85d943fa0848563a95dd50c7" },
        // (DLSS Ray Reconstruction.)
        File { path: "lib/Windows_x86_64/rel/nvngx_dlssd.dll", size: 48343664, sha: "b49435ae346f227feafe7bbe937d88277ea0ee7323975ec06488f377fdb46cee" },
        File { path: "LICENSE.txt", size: 26620, sha: "d4216e39ebef5f9b50a6712ebb37beeb5379862a67733a9999c651f21592aaf0" },
    ],
};

pub const XESS: Kind = Kind {
    id: "xess",
    who: "Intel XeSS",
    version: "3.0.2",
    page: "https://github.com/intel/xess/tree/v3.0.2",
    licence: "https://github.com/intel/xess/blob/v3.0.2/LICENSE.txt",
    base: "https://raw.githubusercontent.com/intel/xess/8fe81bdbbaf00b3c1b733fd0d830c333dc84e6f0/",
    files: &[
        File { path: "bin/libxess.dll", size: 77795704, sha: "251659dd84a3e84de67c886a4186e01f3eca49b00641906fe38bb6b807e5d5b7" },
        File { path: "bin/libxess_fg.dll", size: 22957432, sha: "ec5e0c65e075570c6ede72618bb666d0be0c2e10b2ea9762c0fe8cb8e375ab27" },
        File { path: "bin/libxell.dll", size: 415368, sha: "d2030dcd694fda8f2ec7e044b13e6db8f0b56d4ba9113a5efad334e3f3ded8c7" },
        File { path: "LICENSE.txt", size: 4194, sha: "784be42c39a4a4d03cf85d88e15e59d75828fca773ce45b8dbfffbd7eaf208df" },
    ],
};

pub const KINDS: [&Kind; 2] = [&DLSS, &XESS];

pub fn by_id(id: &str) -> Option<&'static Kind> {
    KINDS.iter().copied().find(|k| k.id == id)
}

/// The kind's folder in the launcher's own (`store_dir`).
pub fn dir(store_dir: &Path, k: &Kind) -> PathBuf {
    store_dir.join(k.id)
}

/// None if `file` is the one written down (its size, then its SHA-256), else why not.
pub fn check(file: &Path, want: &File) -> Option<String> {
    let size = match fs::metadata(file) {
        Ok(m) => m.len(),
        Err(e) => return Some(e.to_string()),
    };
    if size != want.size {
        return Some(format!("{}: {} bytes ≠ {}", Kind::name(want), size, want.size));
    }
    match store::sha256_file(file) {
        Ok(s) if s == want.sha => None,
        Ok(s) => Some(format!("{}: SHA-256 {} ≠ {}", Kind::name(want), s, want.sha)),
        Err(e) => Some(e.to_string()),
    }
}

/// Whether the kind lies in `dir` already, whole and as written down.
pub fn got(dir: &Path, k: &Kind) -> bool {
    k.files.iter().all(|f| check(&dir.join(Kind::name(f)), f).is_none())
}

/// The checked files of `stage` moved into `dir` (made if missing), each in place of one of the
/// same name; `stage` goes.
pub fn place(stage: &Path, dir: &Path, k: &Kind) -> Result<(), String> {
    for f in k.files {
        if let Some(why) = check(&stage.join(Kind::name(f)), f) {
            return Err(why);
        }
    }
    fs::create_dir_all(dir).map_err(|e| e.to_string())?;
    for f in k.files {
        let n = Kind::name(f);
        fs::rename(stage.join(n), dir.join(n)).map_err(|e| e.to_string())?;
    }
    let _ = fs::remove_dir_all(stage);
    Ok(())
}

fn agent() -> ureq::Agent {
    ureq::AgentBuilder::new()
        .user_agent(concat!("VIctory-Launcher-Linux/", env!("CARGO_PKG_VERSION")))
        .timeout_connect(std::time::Duration::from_secs(15))
        .timeout_read(std::time::Duration::from_secs(120))
        .build()
}

/// The kind fetched into `<dir>.new-<this process>`, checked, then placed (`place`). `progress`
/// hears the bytes of this kind so far. Whatever goes wrong, the folder being filled goes.
pub fn fetch(k: &Kind, dir: &Path, progress: &dyn Fn(u64)) -> Result<(), String> {
    let stage = PathBuf::from(format!("{}.new-{}", dir.display(), std::process::id()));
    let _ = fs::remove_dir_all(&stage);
    let r = (|| {
        fs::create_dir_all(&stage).map_err(|e| e.to_string())?;
        let mut before = 0u64;
        for f in k.files {
            let to = stage.join(Kind::name(f));
            let resp = agent().get(&format!("{}{}", k.base, f.path)).call().map_err(|e| format!("{}: {}", Kind::name(f), e))?;
            // (Never more than the file written down, and a little.)
            let mut body = resp.into_reader().take(f.size + 1);
            let mut out = fs::File::create(&to).map_err(|e| e.to_string())?;
            let mut buf = vec![0u8; 1 << 16];
            let mut got = 0u64;
            loop {
                let n = body.read(&mut buf).map_err(|e| format!("{}: {}", Kind::name(f), e))?;
                if n == 0 {
                    break;
                }
                std::io::Write::write_all(&mut out, &buf[..n]).map_err(|e| e.to_string())?;
                got += n as u64;
                progress(before + got);
            }
            drop(out);
            if let Some(why) = check(&to, f) {
                return Err(why);
            }
            before += f.size;
        }
        place(&stage, dir, k)
    })();
    if r.is_err() {
        let _ = fs::remove_dir_all(&stage);
    }
    r
}

#[cfg(test)]
mod tests {
    use super::*;

    fn tmp(name: &str) -> PathBuf {
        let d = std::env::temp_dir().join(format!("vl-dllget-{}-{}", name, std::process::id()));
        let _ = fs::remove_dir_all(&d);
        fs::create_dir_all(&d).unwrap();
        d
    }

    #[test]
    fn the_pins_are_whole() {
        for k in KINDS {
            assert!(k.base.starts_with("https://raw.githubusercontent.com/") && k.base.ends_with('/'));
            assert!(k.page.starts_with("https://github.com/") && k.licence.starts_with("https://github.com/"));
            assert!(k.files.iter().any(|f| f.path == "LICENSE.txt"));
            for f in k.files {
                assert_eq!(f.sha.len(), 64);
                assert!(f.sha.chars().all(|c| c.is_ascii_hexdigit() && !c.is_ascii_uppercase()));
                assert!(f.size > 0);
            }
        }
        assert_eq!(DLSS.dlls(), "nvngx_dlss.dll, nvngx_dlssg.dll, nvngx_dlssd.dll");
        assert_eq!(XESS.dlls(), "libxess.dll, libxess_fg.dll, libxell.dll");
        // (What the launcher looks for beside libxess.dll for XeSS's frame generation is fetched.)
        for n in crate::plan::XESS_FG_DLLS {
            assert!(XESS.files.iter().any(|f| Kind::name(f) == n));
        }
    }

    static SMALL: [File; 1] = [File { path: "x/a.dll", size: 3, sha: "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad" }];
    const K: Kind = Kind { id: "t", who: "T", version: "1", page: "", licence: "", base: "", files: &SMALL };

    #[test]
    fn a_wrong_file_is_not_placed() {
        let t = tmp("wrong");
        let (stage, dir) = (t.join("stage"), t.join("dir"));
        fs::create_dir_all(&stage).unwrap();
        fs::write(stage.join("a.dll"), b"abd").unwrap();
        assert!(place(&stage, &dir, &K).unwrap_err().contains("SHA-256"));
        assert!(!dir.exists());
        fs::write(stage.join("a.dll"), b"abcd").unwrap();
        assert!(place(&stage, &dir, &K).unwrap_err().contains("bytes"));
        let _ = fs::remove_dir_all(&t);
    }

    #[test]
    fn a_right_file_is_placed_over_its_name_only() {
        let t = tmp("right");
        let (stage, dir) = (t.join("stage"), t.join("dir"));
        fs::create_dir_all(&stage).unwrap();
        fs::create_dir_all(&dir).unwrap();
        fs::write(stage.join("a.dll"), b"abc").unwrap();
        fs::write(dir.join("a.dll"), b"old").unwrap();
        fs::write(dir.join("other.dll"), b"keep").unwrap();
        assert!(!got(&dir, &K));
        place(&stage, &dir, &K).unwrap();
        assert!(got(&dir, &K));
        assert_eq!(fs::read(dir.join("other.dll")).unwrap(), b"keep");
        assert!(!stage.exists());
        let _ = fs::remove_dir_all(&t);
    }
}
