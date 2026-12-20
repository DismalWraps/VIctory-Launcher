// Piper and the spoken DJ's voices fetched from their sources, only when asked and the question
// that follows is answered with yes. The runtime runs under Proton and starts Piper there, so it
// is Piper's Windows build, the same as on Windows: piper_windows_amd64.zip of Piper's release
// 2023.11.14-2 on GitHub, the licence texts of Piper, espeak-ng and ONNX Runtime at fixed commits,
// and the voices de_DE-thorsten-high, de_DE-thorsten_emotional-medium (German with moods, which
// the runtime takes first for German, thorsten-high staying as its fallback) and
// en_US-norman-medium with their model cards from Piper's list of voices on Hugging Face at its
// v1.0.0 commit (later ones of the voice with moods need a newer Piper); every file with its size
// and SHA-256 written down here. Only the voices for the language chosen are fetched.
//
// Every file goes to _voice/.fetch-<this process> first and is taken only if its size and SHA-256
// are the ones written down; if one is not, or anything fails, that folder goes and nothing is
// kept. Then they go where the runtime looks by itself (_voice in the radio folder), so no folder
// has to be named: the zip unpacked into _voice/piper (piper.exe in _voice/piper/piper), the
// licence texts beside it, the voices and their model cards into _voice/voices, each in place of
// one of the same name only. `remove` takes away only these.

use crate::store;
use std::fs;
use std::io::Read;
use std::path::{Path, PathBuf};

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum To {
    /// Piper's zip: unpacked into piper/.
    Zip,
    /// Beside the unpacked Piper (its licence texts).
    Piper,
    Voices,
}

pub struct File {
    pub name: &'static str,
    pub to: To,
    pub size: u64,
    pub sha: &'static str,
    pub url: &'static str,
}

pub struct Kind {
    /// piper, de, en.
    pub id: &'static str,
    /// The name said when it is fetched.
    pub who: &'static str,
    pub version: &'static str,
    pub page: &'static str,
    pub files: &'static [File],
}

impl Kind {
    pub fn size(&self) -> u64 {
        self.files.iter().map(|f| f.size).sum()
    }
}

/// The folder in the radio folder where the runtime looks by itself (radio::VOICE_TOOLS).
pub fn root(radio_dir: &Path) -> PathBuf {
    radio_dir.join(crate::radio::VOICE_TOOLS)
}

macro_rules! voice_url {
    ($p:literal) => {
        concat!("https://huggingface.co/rhasspy/piper-voices/resolve/375a0fe641dea077c2a47b4e9a056d6da521eed3/", $p)
    };
}

pub const PIPER: Kind = Kind {
    id: "piper",
    who: "Piper 2023.11.14-2",
    version: "2023.11.14-2",
    page: "https://github.com/rhasspy/piper/releases/tag/2023.11.14-2",
    files: &[
        File { name: "piper_windows_amd64.zip", to: To::Zip, size: 22477236, sha: "f3c58906402b24f3a96d92145f58acba6d86c9b5db896d207f78dc80811efcea", url: "https://github.com/rhasspy/piper/releases/download/2023.11.14-2/piper_windows_amd64.zip" },
        File { name: "LICENSE-piper.md", to: To::Piper, size: 1071, sha: "4cd71dece7037f1d6d93cce7570c57ab75ea9ac566fd4990be2f3ab08d15b47f", url: "https://raw.githubusercontent.com/rhasspy/piper/38917ffd8c0e219c6581d73e07b30ef1d572fce1/LICENSE.md" },
        File { name: "COPYING-espeak-ng.txt", to: To::Piper, size: 35147, sha: "8ceb4b9ee5adedde47b31e975c1d90c73ad27b6b165a1dcd80c7c545eb65b903", url: "https://raw.githubusercontent.com/espeak-ng/espeak-ng/2e9a5fccbb0095e87b2769e9249ea1f821918ecd/COPYING" },
        File { name: "LICENSE-onnxruntime.txt", to: To::Piper, size: 1073, sha: "2f07c72751aed99790b8a4869cf2311df85a860b22ded05fa22803587a48922c", url: "https://raw.githubusercontent.com/microsoft/onnxruntime/c57cf374b67f72575546d7b4c69a1af4972e2b54/LICENSE" },
    ],
};

pub const DE: Kind = Kind {
    id: "de",
    who: "de_DE-thorsten-high",
    version: "v1.0.0",
    page: "https://huggingface.co/rhasspy/piper-voices/tree/v1.0.0/de/de_DE/thorsten/high",
    files: &[
        File { name: "de_DE-thorsten-high.onnx", to: To::Voices, size: 113895201, sha: "9df1c43c61149ef9b39e618e2b861fbe41e1fcea9390b2dac62e8761573ea4f1", url: voice_url!("de/de_DE/thorsten/high/de_DE-thorsten-high.onnx") },
        File { name: "de_DE-thorsten-high.onnx.json", to: To::Voices, size: 4875, sha: "6de734444e4c3f9e33b7ebe2746dbc19b71e85f613e79c65acf623200b99a76a", url: voice_url!("de/de_DE/thorsten/high/de_DE-thorsten-high.onnx.json") },
        File { name: "de_DE-thorsten-high.MODEL_CARD.md", to: To::Voices, size: 281, sha: "35cd458c7691a668ec59c63eec3ccad5c7ce7ed36c9f946766616b266a038d57", url: voice_url!("de/de_DE/thorsten/high/MODEL_CARD") },
    ],
};

pub const DE_EMOTIONAL: Kind = Kind {
    id: "de_emotional",
    who: "de_DE-thorsten_emotional-medium",
    version: "v1.0.0",
    page: "https://huggingface.co/rhasspy/piper-voices/tree/v1.0.0/de/de_DE/thorsten_emotional/medium",
    files: &[
        File { name: "de_DE-thorsten_emotional-medium.onnx", to: To::Voices, size: 76745905, sha: "c1764e652266cd6dcebf1b95c61973df5970a5f5272e94b655ff1ddf9a99d1ff", url: voice_url!("de/de_DE/thorsten_emotional/medium/de_DE-thorsten_emotional-medium.onnx") },
        File { name: "de_DE-thorsten_emotional-medium.onnx.json", to: To::Voices, size: 5031, sha: "92895b9e99f7cfc13f4a9879da615c3d6e0baa4d660e26d7b685abdd27a6d1d3", url: voice_url!("de/de_DE/thorsten_emotional/medium/de_DE-thorsten_emotional-medium.onnx.json") },
        File { name: "de_DE-thorsten_emotional-medium.MODEL_CARD.md", to: To::Voices, size: 302, sha: "7c3201dbccb062f071a3cdda0dce7eb05fe1f889fba2c6180994f97ec5eeafd8", url: voice_url!("de/de_DE/thorsten_emotional/medium/MODEL_CARD") },
    ],
};

pub const EN: Kind = Kind {
    id: "en",
    who: "en_US-norman-medium",
    version: "v1.0.0",
    page: "https://huggingface.co/rhasspy/piper-voices/tree/v1.0.0/en/en_US/norman/medium",
    files: &[
        File { name: "en_US-norman-medium.onnx", to: To::Voices, size: 63531379, sha: "b9739443232a80a59c7d18810dd856899bf16a7964725f5ab81ea49b1351cb71", url: voice_url!("en/en_US/norman/medium/en_US-norman-medium.onnx") },
        File { name: "en_US-norman-medium.onnx.json", to: To::Voices, size: 4968, sha: "6c2db7f558a4a8deb9fe822583c1c5105f6c4e834dd0f9de8ad17a888ee9fe1d", url: voice_url!("en/en_US/norman/medium/en_US-norman-medium.onnx.json") },
        File { name: "en_US-norman-medium.MODEL_CARD.md", to: To::Voices, size: 528, sha: "60eaf4d10009d1bd4a1aa555d337dae00f60421d72fee415b9139a021e7cb5d0", url: voice_url!("en/en_US/norman/medium/MODEL_CARD") },
    ],
};

pub const KINDS: [&Kind; 4] = [&PIPER, &DE, &DE_EMOTIONAL, &EN];

pub fn by_id(id: &str) -> Option<&'static Kind> {
    KINDS.iter().copied().find(|k| k.id == id)
}

/// The languages the spoken DJ as chosen (radio::dj_voice) speaks: de or en the one chosen; auto
/// (and off, whose stations each choose in the game) both.
pub fn langs(choice: &str) -> &'static [&'static str] {
    match choice {
        "de" => &["de"],
        "en" => &["en"],
        _ => &["de", "en"],
    }
}

/// What is missing where the runtime will look: piper (no piper.exe in `piper_dir`), and each
/// language of `choice` without a voice in `voices_dir` (German: thorsten-high and the voice with
/// moods, de_emotional).
pub fn needed(choice: &str, piper_dir: Option<&Path>, voices_dir: Option<&Path>) -> Vec<&'static str> {
    let mut out = Vec::new();
    if piper_dir.and_then(crate::radio::find_piper).is_none() {
        out.push("piper");
    }
    let (de, en) = voices_dir.map(crate::radio::voice_count).unwrap_or((0, 0));
    for l in langs(choice) {
        if (*l == "de" && de == 0) || (*l == "en" && en == 0) {
            out.push(l);
            if *l == "de" {
                out.push("de_emotional");
            }
        }
    }
    out
}

/// None if `file` is the one written down (its size, then its SHA-256), else why not.
pub fn check(file: &Path, want: &File) -> Option<String> {
    let size = match fs::metadata(file) {
        Ok(m) => m.len(),
        Err(e) => return Some(format!("{}: {}", want.name, e)),
    };
    if size != want.size {
        return Some(format!("{}: {} bytes ≠ {}", want.name, size, want.size));
    }
    match store::sha256_file(file) {
        Ok(s) if s == want.sha => None,
        Ok(s) => Some(format!("{}: SHA-256 {} ≠ {}", want.name, s, want.sha)),
        Err(e) => Some(format!("{}: {}", want.name, e)),
    }
}

fn agent() -> ureq::Agent {
    ureq::AgentBuilder::new()
        .user_agent(concat!("VIctory-Launcher-Linux/", env!("CARGO_PKG_VERSION")))
        .timeout_connect(std::time::Duration::from_secs(15))
        .timeout_read(std::time::Duration::from_secs(120))
        .https_only(true)
        .build()
}

/// A file from its source, over HTTPS only.
pub fn from_source(f: &File) -> Result<Box<dyn Read + Send>, String> {
    if !f.url.starts_with("https://") {
        return Err(format!("{}: not https", f.name));
    }
    let resp = agent().get(f.url).call().map_err(|e| format!("{}: {}", f.name, e))?;
    Ok(Box::new(resp.into_reader()))
}

/// The stage of this process in `root`.
fn stage_of(root: &Path) -> PathBuf {
    root.join(format!(".fetch-{}", std::process::id()))
}

/// The kinds fetched into the stage, each file read through `get`, checked, then placed
/// (`install`). `progress` hears the bytes so far. Whatever goes wrong, the stage goes, and
/// `root` too where it was made for this and is empty.
pub fn fetch(kinds: &[&Kind], root: &Path, get: &dyn Fn(&File) -> Result<Box<dyn Read + Send>, String>, progress: &dyn Fn(u64)) -> Result<(), String> {
    let made_root = !root.exists();
    // (Stages left by a launcher that ended in the middle go first.)
    if let Ok(rd) = fs::read_dir(root) {
        for e in rd.flatten() {
            if e.file_name().to_string_lossy().starts_with(".fetch-") {
                let _ = fs::remove_dir_all(e.path());
            }
        }
    }
    let stage = stage_of(root);
    let r = (|| {
        fs::create_dir_all(&stage).map_err(|e| e.to_string())?;
        let mut before = 0u64;
        for k in kinds {
            for f in k.files {
                let to = stage.join(f.name);
                // (Never more than the file written down, and a little.)
                let mut body = get(f)?.take(f.size + 1);
                let mut out = fs::File::create(&to).map_err(|e| e.to_string())?;
                let mut buf = vec![0u8; 1 << 16];
                let mut got = 0u64;
                loop {
                    let n = body.read(&mut buf).map_err(|e| format!("{}: {}", f.name, e))?;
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
        }
        install(&stage, root, kinds)
    })();
    let _ = fs::remove_dir_all(&stage);
    if r.is_err() && made_root {
        let _ = fs::remove_dir(root);
    }
    r
}

/// The checked files of `stage` put where the runtime looks in `root`: the zip unpacked (it must
/// hold piper/piper.exe) as root/piper/piper, the licence texts in root/piper, the voices in
/// root/voices, each in place of one of the same name only. All are checked before anything moves.
pub fn install(stage: &Path, root: &Path, kinds: &[&Kind]) -> Result<(), String> {
    for k in kinds {
        for f in k.files {
            if let Some(why) = check(&stage.join(f.name), f) {
                return Err(why);
            }
        }
    }
    let all = || kinds.iter().flat_map(|k| k.files.iter());
    if let Some(z) = all().find(|f| f.to == To::Zip) {
        let unz = stage.join("unpacked");
        crate::net::unzip(&stage.join(z.name), &unz)?;
        if !unz.join("piper").join("piper.exe").is_file() {
            return Err("piper.exe is not in the zip".into());
        }
        let dir = root.join("piper");
        fs::create_dir_all(&dir).map_err(|e| e.to_string())?;
        let to = dir.join("piper");
        if to.exists() {
            fs::remove_dir_all(&to).map_err(|e| e.to_string())?;
        }
        fs::rename(unz.join("piper"), &to).map_err(|e| e.to_string())?;
    }
    for f in all().filter(|f| f.to != To::Zip) {
        let dir = root.join(if f.to == To::Piper { "piper" } else { "voices" });
        fs::create_dir_all(&dir).map_err(|e| e.to_string())?;
        fs::rename(stage.join(f.name), dir.join(f.name)).map_err(|e| e.to_string())?;
    }
    Ok(())
}

/// What the launcher fetched that lies in `root`: the unpacked Piper and each file of its own.
pub fn fetched(root: &Path) -> Vec<PathBuf> {
    let mut out = Vec::new();
    let exe = root.join("piper").join("piper");
    if exe.join("piper.exe").is_file() {
        out.push(exe);
    }
    for k in KINDS {
        for f in k.files.iter().filter(|f| f.to != To::Zip) {
            let p = root.join(if f.to == To::Piper { "piper" } else { "voices" }).join(f.name);
            if p.is_file() {
                out.push(p);
            }
        }
    }
    out
}

/// Whether the licence texts lie beside the fetched Piper.
pub fn licences(root: &Path) -> Option<PathBuf> {
    let d = root.join("piper");
    d.join("LICENSE-piper.md").is_file().then_some(d)
}

/// What `fetched` lists removed, then the folders left empty: how many went, and what failed.
pub fn remove(root: &Path) -> (usize, Vec<String>) {
    let (mut gone, mut bad) = (0, Vec::new());
    for p in fetched(root) {
        let r = if p.is_dir() { fs::remove_dir_all(&p) } else { fs::remove_file(&p) };
        match r {
            Ok(()) => gone += 1,
            Err(e) => bad.push(format!("{}: {}", p.display(), e)),
        }
    }
    for d in [root.join("piper"), root.join("voices"), root.to_path_buf()] {
        if fs::read_dir(&d).map(|mut r| r.next().is_none()).unwrap_or(false) {
            let _ = fs::remove_dir(&d);
        }
    }
    (gone, bad)
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::io::Write;

    fn tmp(name: &str) -> PathBuf {
        let d = std::env::temp_dir().join(format!("vl-voiceget-{}-{}", name, std::process::id()));
        let _ = fs::remove_dir_all(&d);
        fs::create_dir_all(&d).unwrap();
        d
    }

    #[test]
    fn the_pins_are_whole() {
        for k in KINDS {
            assert!(k.page.starts_with("https://"));
            for f in k.files {
                assert!(f.url.starts_with("https://github.com/rhasspy/piper/releases/download/2023.11.14-2/") || f.url.starts_with("https://raw.githubusercontent.com/") || f.url.starts_with("https://huggingface.co/rhasspy/piper-voices/resolve/375a0fe641dea077c2a47b4e9a056d6da521eed3/"), "{}", f.url);
                assert_eq!(f.sha.len(), 64);
                assert!(f.sha.chars().all(|c| c.is_ascii_hexdigit() && !c.is_ascii_uppercase()));
                assert!(f.size > 0);
            }
        }
        assert_eq!(PIPER.files.iter().filter(|f| f.to == To::Zip).count(), 1);
        assert_eq!(PIPER.files.iter().filter(|f| f.to == To::Piper).count(), 3);
        for k in [&DE, &DE_EMOTIONAL, &EN] {
            assert!(k.files.iter().any(|f| f.name.ends_with(".onnx")) && k.files.iter().any(|f| f.name.ends_with(".onnx.json")) && k.files.iter().any(|f| f.name.ends_with("MODEL_CARD.md")));
            assert!(k.files.iter().all(|f| f.name.starts_with(&format!("{}_", &k.id[..2])) && f.name.starts_with(k.who)));
        }
        // (The sizes the question names: 21.5, 108.6, 73.2 and 60.6 MB.)
        let mb = |k: &Kind| format!("{:.1}", k.size() as f64 / 1048576.0);
        assert_eq!([mb(&PIPER), mb(&DE), mb(&DE_EMOTIONAL), mb(&EN)].join(" "), "21.5 108.6 73.2 60.6");
    }

    // (Over the network, from the real sources: only where VL_VOICE_REAL names an empty folder to
    // fetch into; run by hand with --ignored.)
    #[test]
    #[ignore]
    fn the_real_sources_give_the_files_written_down() {
        let Some(dir) = std::env::var_os("VL_VOICE_REAL").map(PathBuf::from) else { return };
        let root = dir.join("_voice");
        fetch(&KINDS, &root, &from_source, &|_| {}).unwrap();
        assert!(crate::radio::find_piper(&root.join("piper")).is_some());
        assert_eq!(crate::radio::voice_count(&root.join("voices")), (2, 1));
        assert!(licences(&root).is_some());
    }

    #[test]
    fn only_what_the_language_needs() {
        let t = tmp("needed");
        let (p, v) = (t.join("piper"), t.join("voices"));
        assert_eq!(needed("de", Some(&p), Some(&v)), vec!["piper", "de", "de_emotional"]);
        assert_eq!(needed("en", Some(&p), Some(&v)), vec!["piper", "en"]);
        assert_eq!(needed("auto", None, None), vec!["piper", "de", "de_emotional", "en"]);
        fs::create_dir_all(p.join("piper")).unwrap();
        fs::write(p.join("piper").join("piper.exe"), b"x").unwrap();
        fs::create_dir_all(&v).unwrap();
        fs::write(v.join("en_US-x.onnx"), b"x").unwrap();
        fs::write(v.join("en_US-x.onnx.json"), b"{}").unwrap();
        assert_eq!(needed("en", Some(&p), Some(&v)), Vec::<&str>::new());
        assert_eq!(needed("auto", Some(&p), Some(&v)), vec!["de", "de_emotional"]);
        let _ = fs::remove_dir_all(&t);
    }

    // A kind of small files, as written down, for fetching from memory.
    fn zip_with_piper() -> Vec<u8> {
        let mut buf = std::io::Cursor::new(Vec::new());
        {
            let mut z = zip::ZipWriter::new(&mut buf);
            let o = zip::write::SimpleFileOptions::default();
            z.start_file("piper/piper.exe", o).unwrap();
            z.write_all(b"exe").unwrap();
            z.start_file("piper/espeak-ng-data/x", o).unwrap();
            z.write_all(b"d").unwrap();
            z.finish().unwrap();
        }
        buf.into_inner()
    }

    fn sha(b: &[u8]) -> String {
        use sha2::{Digest, Sha256};
        Sha256::digest(b).iter().map(|x| format!("{:02x}", x)).collect()
    }

    fn leak(s: String) -> &'static str {
        Box::leak(s.into_boxed_str())
    }

    fn small() -> (Vec<&'static Kind>, std::collections::HashMap<&'static str, Vec<u8>>) {
        let zip = zip_with_piper();
        let mut data = std::collections::HashMap::new();
        let mut file = |name: &'static str, to: To, b: Vec<u8>| {
            let f = File { name, to, size: b.len() as u64, sha: leak(sha(&b)), url: "https://example.invalid/" };
            data.insert(name, b);
            f
        };
        let piper: &'static [File] = Box::leak(vec![file("piper_windows_amd64.zip", To::Zip, zip), file("LICENSE-piper.md", To::Piper, b"MIT".to_vec())].into_boxed_slice());
        let de: &'static [File] = Box::leak(vec![file("de_DE-thorsten-high.onnx", To::Voices, b"onnx".to_vec()), file("de_DE-thorsten-high.onnx.json", To::Voices, b"{}".to_vec())].into_boxed_slice());
        let kp: &'static Kind = Box::leak(Box::new(Kind { id: "piper", who: "P", version: "1", page: "", files: piper }));
        let kd: &'static Kind = Box::leak(Box::new(Kind { id: "de", who: "D", version: "1", page: "", files: de }));
        (vec![kp, kd], data)
    }

    #[test]
    fn fetched_files_go_where_the_runtime_looks_and_come_away_again() {
        let t = tmp("place");
        let root = t.join("radio").join("_voice");
        let (kinds, data) = small();
        fs::create_dir_all(root.join("voices")).unwrap();
        fs::write(root.join("voices").join("mine.onnx"), b"keep").unwrap();
        let get = |f: &File| -> Result<Box<dyn Read + Send>, String> { Ok(Box::new(std::io::Cursor::new(data[f.name].clone()))) };
        let seen = std::cell::Cell::new(0u64);
        fetch(&kinds, &root, &get, &|n| seen.set(n)).unwrap();
        assert_eq!(seen.get(), kinds.iter().map(|k| k.size()).sum::<u64>());
        assert_eq!(crate::radio::find_piper(&root.join("piper")), Some(root.join("piper").join("piper").join("piper.exe")));
        assert!(root.join("piper").join("piper").join("espeak-ng-data").join("x").is_file());
        assert!(licences(&root).is_some());
        assert_eq!(crate::radio::voice_count(&root.join("voices")), (1, 0));
        assert!(!fs::read_dir(&root).unwrap().flatten().any(|e| e.file_name().to_string_lossy().starts_with(".fetch-")));
        // (Again: the same names replaced, nothing else touched.)
        fetch(&kinds, &root, &get, &|_| {}).unwrap();
        let (gone, bad) = remove(&root);
        assert!(bad.is_empty());
        // (Of the real kinds' names only these lie there: Piper's folder, its licence, the de voice's two.)
        assert_eq!(gone, 4);
        assert_eq!(fs::read(root.join("voices").join("mine.onnx")).unwrap(), b"keep");
        assert!(!root.join("piper").exists());
        let _ = fs::remove_dir_all(&t);
    }

    #[test]
    fn a_wrong_file_leaves_nothing() {
        let t = tmp("wrong");
        let root = t.join("_voice");
        let (kinds, mut data) = small();
        data.get_mut("de_DE-thorsten-high.onnx.json").unwrap()[0] ^= 1;
        let get = |f: &File| -> Result<Box<dyn Read + Send>, String> { Ok(Box::new(std::io::Cursor::new(data[f.name].clone()))) };
        let why = fetch(&kinds, &root, &get, &|_| {}).unwrap_err();
        assert!(why.contains("de_DE-thorsten-high.onnx.json") && why.contains("SHA-256"), "{}", why);
        assert!(!root.exists());
        // (A file longer than written down: refused by its size.)
        let (kinds, mut data) = small();
        data.get_mut("LICENSE-piper.md").unwrap().extend_from_slice(b"more");
        let get = |f: &File| -> Result<Box<dyn Read + Send>, String> { Ok(Box::new(std::io::Cursor::new(data[f.name].clone()))) };
        assert!(fetch(&kinds, &root, &get, &|_| {}).unwrap_err().contains("bytes"));
        assert!(!root.exists());
        // (A source that fails: the stage goes, a root that was there stays as it was.)
        fs::create_dir_all(root.join("voices")).unwrap();
        let get = |_: &File| -> Result<Box<dyn Read + Send>, String> { Err("down".into()) };
        assert_eq!(fetch(&kinds, &root, &get, &|_| {}).unwrap_err(), "down");
        assert_eq!(fs::read_dir(&root).unwrap().count(), 1);
        let _ = fs::remove_dir_all(&t);
    }
}
