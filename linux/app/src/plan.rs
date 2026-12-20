// What the choices come to (Get-Plan and Get-StartCommand of the Windows launcher), and what a
// fork's program has: its switches are looked up in it by their names, as they are written, so
// a choice whose switch is not in the program is not offered and not passed.

use crate::store::Config;
use memchr::memmem;
use std::collections::BTreeMap;
use std::path::{Path, PathBuf};

pub const SWITCH_NAMES: &[&str] = &[
    "VICTORY_D3D12_ADAPTER", "VICTORY_ADAPTER", "VICTORY_OUTPUT", "VICTORY_RENDER_SCALE", "VICTORY_UPSCALER", "VICTORY_FRAME_INTERVAL_MS",
    "VICTORY_FRAME_INTERVAL_US", "VICTORY_WINDOW_MAX", "VICTORY_PANEL", "VICTORY_AMBIENT", "VICTORY_AMBIENT_AIR", "VICTORY_BVH_BUILDER",
    "VICTORY_DLSS", "VICTORY_FRAMEGEN", "VICTORY_FRAMEGEN_X", "VICTORY_FSR_FRAMEGEN", "VICTORY_PIPELINE_BOOK", "VICTORY_SKIP_INTRO",
];

/// The switches of the window that Palmline is not given (Windows launcher 1.6.0): it always
/// keeps its list of pipelines; the frame rate is said once; FSR's frame generation is only
/// looked for.
pub const NOT_TO_PALMLINE: &[&str] = &["VICTORY_PIPELINE_BOOK", "VICTORY_FRAME_INTERVAL_US", "VICTORY_FSR_FRAMEGEN", "VICTORY_ADAPTER"];

/// Palmline's own names for the window's switches, where it has one of the same meaning (the
/// Windows launcher's table, 1.6.0); every other VICTORY_ switch goes to it as PALMLINE_ and what
/// follows VICTORY_ (PALMLINE_RENDER_SCALE, PALMLINE_WINDOW_MAX, PALMLINE_BVH_BUILDER,
/// PALMLINE_AMBIENT, PALMLINE_AMBIENT_AIR, PALMLINE_D3D12_ADAPTER, PALMLINE_SAFE). So no choice is
/// hidden from it: one it does not read yet changes nothing until it does. The values that are
/// written otherwise are converted in `to_palmline`.
pub const PALMLINE_KIN: &[(&str, &str)] = &[
    ("VICTORY_OUTPUT", "PALMLINE_RESOLUTION"),
    ("VICTORY_DLSS", "PALMLINE_UPSCALER"),
    ("VICTORY_DLSS_MODE", "PALMLINE_UPSCALER_SCALE"),
    ("VICTORY_FRAMEGEN", "PALMLINE_FRAME_GENERATION"),
    ("VICTORY_FRAME_INTERVAL_MS", "PALMLINE_FRAME_RATE"),
    ("VICTORY_PANEL", "PALMLINE_PERF_OVERLAY"),
    ("VICTORY_UPSCALER", "PALMLINE_TITLE_UPSCALER"),
];
/// The upscaler's modes (DLSS's names) as Palmline's scale of the picture it renders, and the
/// names Palmline reads for them.
pub const PALMLINE_SCALE: &[(&str, &str)] = &[("dlaa", "1"), ("ultraquality", "0.77"), ("quality", "0.667"), ("balanced", "0.58"), ("performance", "0.5"), ("ultraperformance", "0.333")];
pub const PALMLINE_SCALE_NAMES: &[(&str, &str)] = &[("native", "dlaa"), ("ultra quality", "ultraquality"), ("quality", "quality"), ("balanced", "balanced"), ("performance", "performance"), ("ultra performance", "ultraperformance")];

#[derive(Clone, Debug, Default)]
pub struct Program {
    pub file: PathBuf,
    pub root: PathBuf,
    pub knows: BTreeMap<String, bool>,
    pub play_set: bool,
    pub folder_names: Vec<String>,
    pub controls_names: Vec<String>,
    pub name: String,
    /// It compiles helper shaders with d3dcompiler_47.dll (it names that file).
    pub d3dc: bool,
    /// A runtime of a name of its own (Palmline, larp, …): the name it reads its folders and
    /// switches by (PALMLINE, LARP; '' for one that kept the upstream's VICTORY).
    pub kin: String,
    /// Of the names the window's switches have in such a runtime (<kin>_RESOLUTION, …), those its
    /// program names. Palmline is given every one (its new switches are coming).
    pub kin_names: std::collections::BTreeSet<String>,
    /// Palmline: a program that reads its folders from PALMLINE_DATA_DIR.
    pub palmline: bool,
    /// A Windows program without a console (subsystem 2: Palmline's).
    pub windowed: bool,
    /// The options of its command that runs a title, where its text names them.
    pub stream_budget: bool,
    pub card_budget: bool,
    pub lang: bool,
    /// Its text speaks of a preparation's lines (pipelines known, shaders in the cache): it is
    /// asked for its commands.
    pub prep_text: bool,
    /// The car radio (PLAY › Radio): a runtime of a name of its own whose program names
    /// <NAME>_RADIO_DJ_EVERY.
    pub radio: bool,
    /// The player's stations as one entry on the car's radio wheel, where told so: its program
    /// names <NAME>_RADIO_IN_MENU.
    pub radio_in_menu: bool,
    /// The spoken DJ of the car radio: its program names <NAME>_RADIO_DJ_VOICE.
    pub radio_voice: bool,
    /// Palmline with native 16-bit shader operations: its program names the switch of its
    /// shader passes and the pass's own check of the card (PALMLINE_SHADER_OPT and
    /// PALMLINE_HOST_NATIVE16). A program from before that pass is given nothing.
    pub native16: bool,
}
impl Program {
    pub fn has(&self, n: &str) -> bool {
        self.knows.get(n).copied().unwrap_or(false)
    }
    /// The name the program reads the window's switch `n` by.
    pub fn switch_name(&self, n: &str) -> String {
        if self.kin.is_empty() {
            return n.to_string();
        }
        to_kin(&[(n.to_string(), "1".to_string())], &self.kin).first().map(|x| x.0.clone()).unwrap_or_else(|| n.to_string())
    }
    /// The switches as this program is given them: by its own names (a runtime of a name of
    /// its own), of those only what it names (Palmline: all of them); the upstream's as they are.
    pub fn convert(&self, more: &[(String, String)]) -> Vec<(String, String)> {
        if self.kin.is_empty() {
            return more.to_vec();
        }
        let pre = format!("{}_", self.kin);
        to_kin(more, &self.kin).into_iter().filter(|(k, _)| self.palmline || !k.starts_with(&pre) || self.kin_names.contains(k)).collect()
    }
}

/// The switches as a runtime of the name `kin` reads them: Palmline's names (to_palmline), with
/// PALMLINE_ put as <kin>_ (larp: LARP_RESOLUTION, LARP_UPSCALER, …).
pub fn to_kin(more: &[(String, String)], kin: &str) -> Vec<(String, String)> {
    let all = to_palmline(more);
    if kin == "PALMLINE" {
        return all;
    }
    all.into_iter().map(|(k, v)| (if let Some(rest) = k.strip_prefix("PALMLINE_") { format!("{}_{}", kin, rest) } else { k }, v)).collect()
}

/// The window's switches (by the upstream's names) as Palmline reads them (Convert-Switches of
/// the Windows launcher): its own name where it has one, with the value written as it reads it;
/// every other VICTORY_ one as PALMLINE_ and the rest of its name; a name that is not the
/// upstream's (the fork's own switches) stays as it is.
pub fn to_palmline(more: &[(String, String)]) -> Vec<(String, String)> {
    let get = |k: &str| more.iter().rev().find(|(a, _)| a == k).map(|(_, v)| v.clone());
    let dlss = get("VICTORY_DLSS").map(|v| v != "0").unwrap_or(false);
    let fg_on = get("VICTORY_FRAMEGEN").map(|v| v != "0").unwrap_or(false);
    let mut out: Vec<(String, String)> = Vec::new();
    let mut put = |k: &str, v: String| {
        out.retain(|(a, _)| a != k);
        out.push((k.to_string(), v));
    };
    for (k, v) in more {
        match k.as_str() {
            "VICTORY_DLSS" => {
                if dlss {
                    put("PALMLINE_UPSCALER", "dlss".into());
                }
            }
            "VICTORY_DLSS_MODE" => {
                if let Some((_, s)) = PALMLINE_SCALE.iter().find(|(m, _)| m.eq_ignore_ascii_case(v)) {
                    put("PALMLINE_UPSCALER_SCALE", s.to_string());
                }
            }
            "VICTORY_FRAMEGEN" => {
                if v != "0" && !more.iter().any(|(a, x)| a == "VICTORY_FRAMEGEN_X" && ["2", "3", "4"].contains(&x.as_str())) {
                    put("PALMLINE_FRAME_GENERATION", "2x".into());
                }
            }
            "VICTORY_FRAMEGEN_X" => {
                if fg_on && ["2", "3", "4"].contains(&v.as_str()) {
                    put("PALMLINE_FRAME_GENERATION", format!("{}x", v));
                }
            }
            "VICTORY_FRAME_INTERVAL_MS" => {
                if let Ok(ms) = v.trim().parse::<f64>() {
                    if ms > 0.0 {
                        put("PALMLINE_FRAME_RATE", format!("{}", (1000.0 / ms).round() as i64));
                    } else if ms == 0.0 {
                        // (0 ms: no cap, as Palmline's F1 menu sets it.)
                        put("PALMLINE_FRAME_RATE", "0".into());
                    }
                }
            }
            // (Which of the title's two upscalers: then neither is replaced by one of Palmline's,
            // unless DLSS is chosen.)
            "VICTORY_UPSCALER" => {
                put("PALMLINE_TITLE_UPSCALER", v.clone());
                if !dlss {
                    put("PALMLINE_UPSCALER", "off".into());
                }
            }
            "VICTORY_ADAPTER" => {
                if get("VICTORY_D3D12_ADAPTER").is_none() {
                    put("PALMLINE_D3D12_ADAPTER", v.clone());
                }
            }
            n if NOT_TO_PALMLINE.contains(&n) => {}
            n => {
                if let Some((_, to)) = PALMLINE_KIN.iter().find(|(a, _)| *a == n) {
                    put(to, v.clone());
                } else if n.starts_with("VICTORY_") && !["VICTORY_CONFIG", "VICTORY_GAME_DIR", "VICTORY_CACHE_DIR", "VICTORY_DATA_DIR"].contains(&n) {
                    put(&format!("PALMLINE_{}", &n[8..]), v.clone());
                } else {
                    put(n, v.clone());
                }
            }
        }
    }
    out
}

/// Whether a file is a Windows program without a console: subsystem 2 in its optional header
/// (at 92 behind the PE header, in both of its forms).
pub fn windowed(bytes: &[u8]) -> bool {
    if bytes.len() < 64 || &bytes[..2] != b"MZ" {
        return false;
    }
    let pe = u32::from_le_bytes([bytes[60], bytes[61], bytes[62], bytes[63]]) as usize;
    pe + 94 <= bytes.len() && &bytes[pe..pe + 4] == b"PE\0\0" && u16::from_le_bytes([bytes[pe + 92], bytes[pe + 93]]) == 2
}

/// The fork's program in a folder: a checkout's build (for Windows, made on Linux or Windows),
/// or victory.exe itself; a checkout one folder down is looked into as well. Then Palmline's: a
/// checkout's release build first (the one its README builds and its packages hold), or a
/// package's palmline.exe (beside D3D12/ and shader-replace/).
pub fn find_program(folder: &Path) -> Option<PathBuf> {
    if folder.is_file() {
        if crate::store::palmline_edition() && !std::fs::read(folder).map(|b| memmem::find(&b, b"PALMLINE_DATA_DIR").is_some()).unwrap_or(false) {
            return None;
        }
        return Some(folder.to_path_buf());
    }
    if !folder.is_dir() {
        return None;
    }
    let mut places = vec![folder.to_path_buf()];
    if let Ok(rd) = std::fs::read_dir(folder) {
        for e in rd.flatten() {
            if e.path().join("Cargo.toml").is_file() {
                places.push(e.path());
            }
        }
    }
    // (Palmline Launcher knows only Palmline.)
    let palm = crate::store::palmline_edition();
    let names: &[&str] = if palm { &["palmline.exe"] } else { KNOWN_PROGRAMS };
    for p in &places {
        for name in names {
            for dir in ["target/x86_64-pc-windows-msvc/release", "target/x86_64-pc-windows-msvc/diag", "target/diag", "target/release", "target/debug", "", "bin"] {
                // (VIctory's checkouts take their diagnostics build first, as their scripts do;
                // the others their release build, as their READMEs build it.)
                let f = if dir.is_empty() { p.join(name) } else { p.join(dir).join(name) };
                if f.is_file() {
                    return Some(f);
                }
            }
        }
    }
    // A runtime of another name: a Windows program in the folder, its bin/, its build's folders
    // or one folder down (a release packed in a folder of its own, its bin/ too) that says what it
    // is for ("Run an Xbox Series title") or has a `run` command with --execute. One that says it
    // goes before one known only by --execute; a launcher, setup, installer or updater of a
    // project's own only where there is no other.
    let mut dirs: Vec<PathBuf> = Vec::new();
    for p in &places {
        for dir in ["", "bin", "target/release", "target/diag", "target/x86_64-pc-windows-msvc/release"] {
            dirs.push(if dir.is_empty() { p.clone() } else { p.join(dir) });
        }
    }
    if let Ok(rd) = std::fs::read_dir(folder) {
        let mut subs: Vec<PathBuf> = rd.flatten().map(|e| e.path()).filter(|d| d.is_dir() && !d.file_name().map(|n| n.to_string_lossy().starts_with('.') || n == "target").unwrap_or(true)).collect();
        subs.sort();
        for d in subs.into_iter().take(24) {
            dirs.push(d.join("bin"));
            dirs.push(d);
        }
    }
    let mut best: Option<(u8, PathBuf)> = None;
    for d in dirs {
        let Ok(rd) = std::fs::read_dir(&d) else { continue };
        let mut exes: Vec<PathBuf> = rd.flatten().map(|e| e.path()).filter(|f| f.is_file() && f.extension().map(|x| x.eq_ignore_ascii_case("exe")).unwrap_or(false)).collect();
        exes.sort();
        for f in exes.into_iter().take(24) {
            if !f.metadata().map(|m| m.len() < 512 << 20).unwrap_or(false) {
                continue;
            }
            let Ok(b) = std::fs::read(&f) else { continue };
            if !is_runtime(&b) || (palm && memmem::find(&b, b"PALMLINE_DATA_DIR").is_none()) {
                continue;
            }
            let name = f.file_name().map(|n| n.to_string_lossy().to_lowercase()).unwrap_or_default();
            let helper = ["launcher", "setup", "install", "update"].iter().any(|w| name.contains(w));
            let score = if memmem::find(&b, b"Run an Xbox Series title").is_some() { 2 } else { 1 } + if helper { 0 } else { 2 };
            if best.as_ref().map(|(s, _)| score > *s).unwrap_or(true) {
                best = Some((score, f));
            }
        }
    }
    best.map(|(_, f)| f)
}
/// The runtimes known by the name of their program, in this order.
pub const KNOWN_PROGRAMS: &[&str] = &["victory.exe", "palmline.exe", "larp.exe"];
/// Whether a program's text says it runs an Xbox Series title: clap's line about it, or a `run`
/// command with --execute and a --console of the Series.
pub fn is_runtime(b: &[u8]) -> bool {
    if b.len() < 2 || &b[..2] != b"MZ" {
        return false;
    }
    memmem::find(b, b"Run an Xbox Series title").is_some() || (memmem::find(b, b"--execute").is_some() && memmem::find(b, b"series-s").is_some() && memmem::find(b, b"_DATA_DIR").is_some())
}

/// The folder the program belongs to (the checkout, where it lies under target/; a package's
/// root, where it lies in bin/ as larp's does).
pub fn root_of(file: &Path) -> PathBuf {
    let mut p = file.parent().map(|p| p.to_path_buf()).unwrap_or_default();
    for anc in file.ancestors() {
        if anc.file_name().map(|n| n == "target").unwrap_or(false) {
            if let Some(r) = anc.parent() {
                return r.to_path_buf();
            }
        }
    }
    if p.file_name().map(|n| n.eq_ignore_ascii_case("bin")).unwrap_or(false) {
        if let Some(r) = p.parent() {
            p = r.to_path_buf();
        }
    }
    p
}

/// What the program has in it: its switches, whether it is started as `play` with `--set`, the
/// names it reads its folders from and whether it reads a file of key bindings.
pub fn scan(file: &Path) -> Program {
    let mut p = Program { file: file.to_path_buf(), root: root_of(file), ..Default::default() };
    p.name = p.root.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
    let Ok(bytes) = std::fs::read(file) else { return p };
    for n in SWITCH_NAMES {
        if memmem::find(&bytes, n.as_bytes()).is_some() {
            p.knows.insert(n.to_string(), true);
        }
    }
    p.play_set = memmem::find(&bytes, b"NAME=VALUE").is_some();
    p.d3dc = memmem::find(&bytes, b"d3dcompiler_47").is_some();
    p.folder_names = folder_names(&bytes);
    let mut names = vec!["VICTORY".to_string()];
    names.extend(p.folder_names.iter().cloned());
    names.dedup();
    p.controls_names = names.into_iter().filter(|n| memmem::find(&bytes, format!("{}_CONTROLS_FILE", n).as_bytes()).is_some()).collect();
    p.windowed = windowed(&bytes);
    // A runtime of a name of its own (it reads <NAME>_DATA_DIR): given each choice of the window
    // by its own name for it (to_kin), where its program names that; Palmline every one.
    if memmem::find(&bytes, b"PALMLINE_DATA_DIR").is_some() && !p.folder_names.iter().any(|n| n == "PALMLINE") {
        p.folder_names.push("PALMLINE".into());
    }
    // (Of the names it reads folders by, the runtime's own: the one its program is named by, else
    // only one that has at least two of the switches such a runtime has by it. Palmline's
    // program also names the built-in mod menu's RAXU_MENU_DATA_DIR, which is no runtime.)
    let own = file.file_stem().map(|s| s.to_string_lossy().to_uppercase()).unwrap_or_default();
    let mut cands: Vec<&String> = p.folder_names.iter().filter(|n| **n == own).collect();
    cands.extend(p.folder_names.iter().filter(|n| *n != "VICTORY" && **n != own));
    p.kin = cands
        .into_iter()
        .find(|n| **n == own || ["RESOLUTION", "UPSCALER", "PERF_OVERLAY"].iter().filter(|s| has_word(&bytes, &format!("{}_{}", n, s))).count() >= 2)
        .cloned()
        .unwrap_or_default();
    p.palmline = p.kin == "PALMLINE";
    if !p.kin.is_empty() {
        let mut all: Vec<(String, String)> = SWITCH_NAMES.iter().filter(|n| !NOT_TO_PALMLINE.contains(n)).map(|n| (n.to_string(), "1".to_string())).collect();
        all.extend([("VICTORY_DLSS_MODE".to_string(), "quality".to_string()), ("VICTORY_FRAMEGEN_X".into(), "2".into()), ("VICTORY_SAFE".into(), "1".into())]);
        for (k, _) in to_kin(&all, &p.kin) {
            if memmem::find(&bytes, k.as_bytes()).is_some() {
                p.kin_names.insert(k);
            }
        }
        for n in SWITCH_NAMES {
            if NOT_TO_PALMLINE.contains(n) {
                continue;
            }
            let named = p.switch_name(n);
            if p.palmline || p.kin_names.contains(&named) {
                p.knows.insert(n.to_string(), true);
            }
        }
    }
    p.stream_budget = memmem::find(&bytes, b"stream-budget").is_some();
    p.card_budget = memmem::find(&bytes, b"card-budget").is_some();
    p.lang = p.palmline || (!p.kin.is_empty() && memmem::find(&bytes, format!("{}_LANGUAGE", p.kin).as_bytes()).is_some());
    p.prep_text = memmem::find(&bytes, b"pipelines known").is_some() || memmem::find(&bytes, b"shaders in the cache").is_some();
    p.radio = !p.kin.is_empty() && memmem::find(&bytes, format!("{}_RADIO_DJ_EVERY", p.kin).as_bytes()).is_some();
    p.radio_in_menu = p.radio && memmem::find(&bytes, format!("{}_RADIO_IN_MENU", p.kin).as_bytes()).is_some();
    p.radio_voice = p.radio && memmem::find(&bytes, format!("{}_RADIO_DJ_VOICE", p.kin).as_bytes()).is_some();
    p.native16 = p.palmline && memmem::find(&bytes, b"PALMLINE_SHADER_OPT").is_some() && memmem::find(&bytes, b"PALMLINE_HOST_NATIVE16").is_some();
    p
}

/// What a program's own `--help` says it has: its commands of the preparation (`shaders`,
/// `warm`), as the Windows launcher reads them (a command's name at the beginning of a line,
/// indented).
#[derive(Clone, Debug, Default, PartialEq, serde::Serialize, serde::Deserialize)]
#[serde(default)]
pub struct Help {
    /// The program's size and time when it was asked.
    pub at: String,
    pub shaders: bool,
    pub warm: bool,
    /// `controls` (its list of controls, `controls --list`; it reads PALMLINE_CONTROLS).
    pub controls: bool,
    /// `mods` (`mods list`, `mods check`).
    pub mods: bool,
    /// `recommend` (Palmline's recommended settings for this PC: recommend.rs); None where the
    /// answer was kept by a launcher that did not look for it.
    pub recommend: Option<bool>,
}
pub fn read_help(text: &str) -> Help {
    let has = |cmd: &str| {
        text.lines().any(|l| {
            let t = l.trim_start();
            t.len() < l.len() && t.starts_with(cmd) && t[cmd.len()..].starts_with(char::is_whitespace)
        })
    };
    Help { at: String::new(), shaders: has("shaders"), warm: has("warm"), controls: has("controls"), mods: has("mods"), recommend: Some(has("recommend")) }
}
/// A program's size and time, as its answer is kept by.
pub fn program_at(file: &Path) -> String {
    let Ok(m) = std::fs::metadata(file) else { return String::new() };
    let ns = m.modified().ok().and_then(|t| t.duration_since(std::time::UNIX_EPOCH).ok()).map(|d| d.as_nanos()).unwrap_or(0);
    format!("{}-{}", m.len(), ns)
}
/// When the pipelines were built for the program at `at` (its size and time, `program_at`), by
/// the fork's `warmed` ("<at>|<when>"); `None` where they were built for another program, or never.
pub fn warmed_when<'a>(warmed: &'a str, at: &str) -> Option<&'a str> {
    warmed.split_once('|').filter(|(w, _)| !at.is_empty() && *w == at).map(|(_, when)| when)
}

/// What a preparation step says of how far it is (the lines of `shaders` and `warm`, as
/// VIctory's and Palmline's commands print them; a tracing beginning "<time>Z  INFO where: " is
/// taken off first): (done, total) where the line says it, and whether the line is one to keep
/// in the box (every thousandth of the counted ones).
#[derive(Clone, Debug, PartialEq)]
pub enum Step {
    /// N pipelines known, ...; M to make
    Known(u64),
    /// i of n, ...
    Of(u64, u64),
    /// N made in X s
    Made(u64),
    /// N shaders in the cache[, K do not translate]: the last one when K is said
    Shaders(u64, bool),
}
pub fn strip_tracing(line: &str) -> &str {
    let b = line.trim_start();
    if !crate::session::runtime_line(b) {
        return line;
    }
    // (The time, the level, where from: three words, the last ending in ':'.)
    let mut rest = b;
    for i in 0..3 {
        rest = rest.trim_start();
        let end = rest.find(char::is_whitespace).unwrap_or(rest.len());
        let word = &rest[..end];
        if i == 1 && !word.chars().all(|c| c.is_ascii_uppercase()) {
            return line;
        }
        if i == 2 && !word.ends_with(':') {
            return line;
        }
        rest = &rest[end..];
    }
    rest.trim_start()
}
pub fn step_line(line: &str) -> Option<Step> {
    let s = strip_tracing(line).trim();
    let num = |t: &str| t.trim().parse::<u64>().ok();
    let first = s.split_whitespace().next().and_then(num)?;
    let after = s.split_once(char::is_whitespace).map(|x| x.1).unwrap_or("");
    if after.starts_with("pipelines known") {
        // ("…; 88791 to make" or "…; 88791 to make, 15 threads")
        let m = s.rsplit_once("; ")?.1;
        let n = m.split_once(" to make").map(|x| x.0).and_then(num)?;
        return Some(Step::Known(n));
    }
    if let Some(r) = after.strip_prefix("of ") {
        let n = r.split(|c: char| c == ',' || c.is_whitespace()).next().and_then(num)?;
        return Some(Step::Of(first, n));
    }
    if after.starts_with("made in ") {
        return Some(Step::Made(first));
    }
    if after.starts_with("shaders in the cache") {
        return Some(Step::Shaders(first, after.contains("do not translate")));
    }
    None
}

/// Whether `word` stands in `text` as a name of its own: not as the beginning of a longer one
/// (PALMLINE_DLSS in PALMLINE_DLSS_PATH), but where the next one begins right behind it, as names
/// do in a program ("PALMLINE_UPSCALERPALMLINE_UPSCALER_SCALE"). The Windows launcher's Test-Word.
pub fn has_word(text: &[u8], word: &str) -> bool {
    let w = word.as_bytes();
    memmem::find_iter(text, w).any(|at| {
        let rest = &text[at + w.len()..];
        match rest.first() {
            None => true,
            Some(&n) if !(n.is_ascii_uppercase() || n.is_ascii_digit() || n == b'_') => true,
            Some(&n) if n.is_ascii_uppercase() => {
                // ([A-Z][A-Z0-9]{1,23}_: another name begins.)
                let mut i = 1;
                while i < rest.len() && i < 25 && (rest[i].is_ascii_uppercase() || rest[i].is_ascii_digit()) {
                    i += 1;
                }
                (2..=24).contains(&i) && rest.get(i) == Some(&b'_')
            }
            _ => false,
        }
    })
}

fn is_name_char(b: u8) -> bool {
    b.is_ascii_uppercase() || b.is_ascii_digit() || b == b'_'
}

/// The names a program reads its folders from, as what stands before _DATA_DIR in it
/// (Find-FolderNames of the Windows launcher): of the endings of that text the one is taken that
/// most often begins a word in the program with an underscore behind it.
pub fn folder_names(text: &[u8]) -> Vec<String> {
    let mut found: Vec<String> = Vec::new();
    let mut words: BTreeMap<String, BTreeMap<String, usize>> = BTreeMap::new();
    for at in memmem::find_iter(text, b"_DATA_DIR") {
        let from = at.saturating_sub(64);
        let mut s = at;
        while s > from && is_name_char(text[s - 1]) {
            s -= 1;
        }
        let before = &text[s..at];
        let after = &text[at + 9..(at + 15).min(text.len())];
        if before.len() < 3 || !(before[before.len() - 1].is_ascii_uppercase() || before[before.len() - 1].is_ascii_digit()) {
            continue;
        }
        if (after.first() == Some(&b'S') && after.get(1).map(|b| !is_name_char(*b)).unwrap_or(true)) || after.starts_with(b"ECTOR") {
            continue;
        }
        let before = String::from_utf8_lossy(before).into_owned();
        let end = before[before.len() - 3..].to_string();
        let counts = words.entry(end.clone()).or_insert_with(|| {
            let mut m = BTreeMap::new();
            let pat = format!("{}_", end);
            for i in memmem::find_iter(text, pat.as_bytes()) {
                let start = i.saturating_sub(22);
                let mut w = i + 3;
                while w > start && is_name_char(text[w - 1]) {
                    w -= 1;
                }
                // (A word begins after a sign that is none of these, with a capital letter.)
                while w < i + 3 && !text[w].is_ascii_uppercase() {
                    w += 1;
                }
                if w > start && w < i + 3 && !is_name_char(text[w - 1]) {
                    let word = String::from_utf8_lossy(&text[w..i + 3]).into_owned();
                    *m.entry(word).or_insert(0usize) += 1;
                }
            }
            m
        });
        let mut name = String::new();
        let mut most = 0;
        let max = before.len().min(24);
        for n in (3..=max).rev() {
            let cand = &before[before.len() - n..];
            let times = counts.get(cand).copied().unwrap_or(0);
            if times > most {
                name = cand.to_string();
                most = times;
            }
        }
        if !name.is_empty() && !found.contains(&name) {
            found.push(name);
        }
    }
    found
}

pub struct Plan {
    pub series_s: bool,
    pub own: String,
    pub output: String,
    pub upscaler: u32,
    pub scaled: bool,
    pub window: String,
    pub drawn: String,
    pub more: Vec<(String, String)>,
}

/// The sizes in effect and the settings passed (Get-Plan): a switch the program does not have
/// is not passed.
pub fn plan(c: &Config, p: Option<&Program>, screen: &str) -> Plan {
    let series_s = c.profile == "s";
    let own = if series_s { "1920x1080" } else { "3840x2160" }.to_string();
    let output = if c.output.is_empty() { own.clone() } else { c.output.clone() };
    let own_for_s = series_s && output != "1920x1080" && c.upscaler.is_empty();
    let upscaler: u32 = if !c.upscaler.is_empty() { c.upscaler.parse().unwrap_or(6) } else if series_s && !own_for_s { 7 } else { 6 };
    let scaled = !series_s && upscaler == 6;
    let mut scale = 2.0 / 3.0;
    if scaled && !c.render_scale.is_empty() {
        scale = c.render_scale.parse().unwrap_or(scale);
    } else if upscaler == 7 && !series_s {
        scale = 1.0;
    }
    let window = if c.window_max == "screen" { screen.to_string() } else { c.window_max.clone() };
    let knows = |n: &str| p.map(|p| p.has(n)).unwrap_or(true);
    let mut more: Vec<(String, String)> = Vec::new();
    let mut put = |n: &str, v: String| {
        if knows(n) {
            more.push((n.to_string(), v));
        }
    };
    if output != own {
        put("VICTORY_OUTPUT", output.clone());
    }
    if scaled && !c.render_scale.is_empty() {
        put("VICTORY_RENDER_SCALE", c.render_scale.clone());
    }
    if !c.upscaler.is_empty() {
        put("VICTORY_UPSCALER", c.upscaler.clone());
    } else if own_for_s {
        put("VICTORY_UPSCALER", "6".into());
    }
    if !c.frame_interval.is_empty() {
        put("VICTORY_FRAME_INTERVAL_MS", c.frame_interval.clone());
        let us = (c.frame_interval.parse::<f64>().unwrap_or(0.0) * 1000.0).round() as i64;
        put("VICTORY_FRAME_INTERVAL_US", us.to_string());
    }
    put("VICTORY_WINDOW_MAX", window.clone());
    put("VICTORY_PANEL", if c.panel { "1" } else { "0" }.into());
    // (The intro films: skipped where chosen; else as the program does by itself.)
    if c.skip_intro {
        put("VICTORY_SKIP_INTRO", "1".into());
    }
    // (The substitute light goes with ray tracing: always on without it, never with it.)
    if !c.ray_tracing {
        put("VICTORY_AMBIENT", light_strength(&c.ambient));
        put("VICTORY_AMBIENT_AIR", c.ambient_air.clone());
    }
    let (w, h) = output.split_once('x').map(|(a, b)| (a.parse::<f64>().unwrap_or(0.0), b.parse::<f64>().unwrap_or(0.0))).unwrap_or((0.0, 0.0));
    Plan { series_s, own, output, upscaler, scaled, window, drawn: format!("{}x{}", (w * scale).round() as i64, (h * scale).round() as i64), more }
}

/// Every setting a start passes, in order (Get-StartCommand for a program started by itself):
/// the plan's, ray tracing, DLSS and frame generation, the pipeline book, and last the fork's
/// own switches, which have the last word.
pub fn start_settings(c: &Config, p: Option<&Program>, own: &str, screen: &str) -> Vec<(String, String)> {
    start_settings_with(c, p, own, screen, &Host::default())
}
/// The same, with what this PC has for Palmline's upscalers and frame generation (`host`).
pub fn start_settings_with(c: &Config, p: Option<&Program>, own: &str, screen: &str, host: &Host) -> Vec<(String, String)> {
    let pl = plan(c, p, screen);
    let mut more = pl.more;
    let knows = |n: &str| p.map(|p| p.has(n)).unwrap_or(false);
    let mut set = |k: &str, v: &str| {
        more.retain(|(a, _)| a != k);
        more.push((k.to_string(), v.to_string()));
    };
    // (A runtime of a name of its own: Palmline, larp, …)
    let renamed = p.map(|p| !p.kin.is_empty()).unwrap_or(false);
    let palm = p.map(|p| p.palmline).unwrap_or(false);
    if c.ray_tracing && knows("VICTORY_BVH_BUILDER") && !renamed {
        set("VICTORY_BVH_BUILDER", "1");
    } else if renamed && !c.ray_tracing {
        // (Palmline traces rays unless told not to.)
        set("VICTORY_BVH_BUILDER", "0");
    } else if palm {
        // (Said either way, as the F1 menu shows it; a card that cannot trace rays stays off.)
        set("VICTORY_BVH_BUILDER", "1");
    }
    // (Palmline has no start script with -Safe: it is asked by a switch.)
    if c.safe && renamed {
        set("VICTORY_SAFE", "1");
    }
    // (No nudity: only to Palmline, which reads it, and only where it is on.)
    if c.no_nudity && palm {
        set("VICTORY_NO_NUDITY", "1");
    }
    // (Palmline's upscalers and frame generation are its own switches: host_switches.)
    if !c.dlss.is_empty() && has_row(p, "dlss") && !palm {
        set("VICTORY_DLSS", "1");
        set("VICTORY_DLSS_MODE", &c.dlss);
    }
    if !c.frame_gen.is_empty() && has_row(p, "frameGen") && !palm {
        set("VICTORY_FRAMEGEN", "1");
        if knows("VICTORY_FRAMEGEN_X") {
            set("VICTORY_FRAMEGEN_X", &c.frame_gen);
        }
    }
    if knows("VICTORY_PIPELINE_BOOK") {
        set("VICTORY_PIPELINE_BOOK", "1");
    }
    // (To Palmline and the like by their own names; what the fork's own switches say stays as typed.)
    if let Some(p) = p {
        more = p.convert(&more);
    }
    if palm {
        for (k, v) in host_switches(c, host).0 {
            more.retain(|(a, _)| a != &k);
            more.push((k, v));
        }
        // (With one of Palmline's upscalers running the game does not scale: neither of its own
        // two is said.)
        if more.iter().any(|(k, v)| k == "PALMLINE_UPSCALER" && v != "off") {
            more.retain(|(k, _)| k != "PALMLINE_TITLE_UPSCALER");
        }
        // (Native 16-bit shader operations: Palmline's shader passes with bit 1024 where on, without
        // it where turned off (said, as the runtime's own default is on), where its program has
        // them. A preparation is given the same, as the value is part of the key its pipelines are
        // kept under.)
        if p.map(|p| p.native16).unwrap_or(false) {
            more.retain(|(a, _)| a != "PALMLINE_SHADER_OPT");
            more.push(("PALMLINE_SHADER_OPT".into(), (if c.native16 { NATIVE16_VALUE } else { NATIVE16_OFF_VALUE }).into()));
        }
    }
    for (k, v) in own_switches(own) {
        // (Not even the fork's own switches turn the substitute light off without ray tracing, or on with it.)
        let light = k.ends_with("_AMBIENT") || k.ends_with("_AMBIENT_AIR");
        if light && c.ray_tracing || k.ends_with("_AMBIENT") && light_strength(&v) != v.trim() {
            continue;
        }
        more.retain(|(a, _)| a != &k);
        more.push((k, v));
    }
    more
}

/// PALMLINE_SHADER_OPT with native 16-bit shaders on: the runtime's default passes (127) and
/// bit 1024.
pub const NATIVE16_VALUE: &str = "1151";
/// PALMLINE_SHADER_OPT with native 16-bit shaders turned off: the passes without bit 1024.
pub const NATIVE16_OFF_VALUE: &str = "127";
/// Whether a value of PALMLINE_SHADER_OPT (decimal or 0x hex, as the runtime reads it) has native
/// 16-bit operations, bit 1024 (`None` for a value that is no number).
pub fn shader_opt_native16(v: &str) -> Option<bool> {
    let t = v.trim();
    let n = match t.strip_prefix("0x").or_else(|| t.strip_prefix("0X")) {
        Some(h) => u64::from_str_radix(h, 16).ok()?,
        None if !t.is_empty() && t.bytes().all(|b| b.is_ascii_digit()) => t.parse::<u64>().ok()?,
        None => return None,
    };
    Some(n & 1024 != 0)
}

/// The weakest substitute light the launcher passes: it is never off without ray tracing.
pub const LIGHT_LEAST: f64 = 0.2;
/// The substitute light's strength as passed: between 0.2 and 1; off, below or unreadable
/// becomes the default 0.8.
pub fn light_strength(v: &str) -> String {
    match v.trim().parse::<f64>() {
        Ok(f) if f > 1.0 => "1".into(),
        Ok(f) if f >= LIGHT_LEAST => v.trim().to_string(),
        _ => "0.8".into(),
    }
}

/// The options of the program's command that runs a title which the window sets (Palmline's
/// `run`): the budgets and the language, where the program has them and one is chosen.
pub fn program_options(c: &Config, p: Option<&Program>) -> Vec<String> {
    let mut a = Vec::new();
    let Some(p) = p else { return a };
    let n = |s: &str| s.trim().parse::<u32>().ok().filter(|v| *v > 0);
    if let (true, Some(v)) = (p.stream_budget, n(&c.stream_budget)) {
        a.extend(["--stream-budget".to_string(), v.to_string()]);
    }
    if let (true, Some(v)) = (p.card_budget, n(&c.card_budget)) {
        a.extend(["--card-budget".to_string(), v.to_string()]);
    }
    if p.lang && !c.game_lang.is_empty() && c.game_lang.chars().all(|ch| ch.is_ascii_alphanumeric() || ch == '-') {
        a.extend(["--lang".to_string(), c.game_lang.clone()]);
    }
    a
}

/// What this PC has for Palmline's upscalers and frame generation: the maker of the card in use
/// (nvidia, amd, arc); NVIDIA's nvngx_dlss.dll (not in Palmline's package: NVIDIA's licence does
/// not let an open-source package carry it; the player's own copy, chosen or found), and
/// nvngx_dlssg.dll / nvngx_dlssd.dll beside it or in the NVIDIA driver's Wine folder; the folder
/// passed as PALMLINE_DLSS_PATH; whether FSR's and DittoSR's files are beside palmline.exe
/// (fsr\, which the package has; dittosr\).
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Host {
    pub kind: String,
    pub dlss: Option<PathBuf>,
    pub dlssg: Option<PathBuf>,
    pub dlssd: Option<PathBuf>,
    /// The folder passed: the one nvngx_dlss.dll is in where the others are beside it (or
    /// nowhere); else the launcher's own folder of links (`links`), which it makes before the
    /// start. Without nvngx_dlss.dll, the dlss\ folder beside palmline.exe where there is one.
    pub dlss_dir: Option<PathBuf>,
    pub links: bool,
    pub fsr: bool,
    pub ditto: bool,
    /// Intel's libxess.dll (not in Palmline's package): the player's own copy, chosen or found;
    /// its folder is passed as PALMLINE_XESS_PATH.
    pub xess: Option<PathBuf>,
    /// Whether XeSS's frame generation can run: libxess_fg.dll and libxell.dll beside that
    /// libxess.dll (Palmline looks for them where PALMLINE_XESS_PATH points).
    pub xess_fg: bool,
}
/// The names of the DLLs the launcher looks for in the Steam libraries, only read: NVIDIA's DLSS
/// and Intel's XeSS, neither of which Palmline's package may carry.
pub const DLSS_DLL: &str = "nvngx_dlss.dll";
pub const XESS_DLL: &str = "libxess.dll";
/// What XeSS's frame generation needs beside libxess.dll: its own library and Intel's latency one.
pub const XESS_FG_DLLS: [&str; 2] = ["libxess_fg.dll", "libxell.dll"];
/// Whether a libxess.dll has XeSS's frame generation beside it.
pub fn xess_fg_beside(xess: &Path) -> bool {
    xess.parent().map(|d| XESS_FG_DLLS.iter().all(|n| d.join(n).is_file())).unwrap_or(false)
}
/// The NVIDIA driver's Wine folders (where it keeps nvngx_dlssg.dll and nvngx_dlssd.dll), as the
/// distributions install them.
pub const NVIDIA_WINE_DIRS: &[&str] = &["/run/opengl-driver/lib/nvidia/wine", "/usr/lib/nvidia/wine", "/usr/lib64/nvidia/wine", "/usr/lib/x86_64-linux-gnu/nvidia/wine", "/usr/lib/x86_64-linux-gnu/GL/default/lib/nvidia/wine"];
impl Host {
    /// Looked for, only read: nvngx_dlss.dll where `chosen` names it (the file, or a folder with
    /// it), else in the dlss\ folder beside the program, else in `places` (the launcher's own
    /// dlss folder, …); the frame generation's and ray reconstruction's DLLs beside it, else in
    /// `driver` (NVIDIA_WINE_DIRS); FSR's and DittoSR's beside the program, or named by the
    /// fork's own switches. `links` is the launcher's folder of links. libxess.dll the same way
    /// as nvngx_dlss.dll: `xess_chosen`, the xess\ folder beside the program, `xess_places`.
    #[allow(clippy::too_many_arguments)]
    pub fn find(kind: &str, program: Option<&Path>, chosen: &str, places: &[PathBuf], driver: &[PathBuf], links: &Path, own: &str, xess_chosen: &str, xess_places: &[PathBuf]) -> Host {
        let dir = program.and_then(|p| p.parent()).map(|d| d.to_path_buf());
        let owned = own_switches(own);
        let named = |k: &str| owned.iter().any(|(a, v)| a == k && !v.trim().is_empty());
        let first = |chosen: &str, sub: &str, places: &[PathBuf], name: &str| -> Option<PathBuf> {
            let mut cands: Vec<PathBuf> = Vec::new();
            let ch = PathBuf::from(chosen.trim());
            if !chosen.trim().is_empty() {
                cands.push(if ch.is_dir() { ch.join(name) } else { ch.clone() });
            }
            if let Some(d) = &dir {
                cands.push(d.join(sub).join(name));
            }
            cands.extend(places.iter().map(|d| d.join(name)));
            cands.into_iter().find(|f| f.is_file())
        };
        let dlss = first(chosen, "dlss", places, DLSS_DLL);
        // (A folder the fork's own switches name counts as found.)
        let xess = first(xess_chosen, "xess", xess_places, XESS_DLL).or_else(|| owned.iter().find(|(a, v)| a == "PALMLINE_XESS_PATH" && !v.trim().is_empty()).map(|(_, v)| PathBuf::from(v.trim()).join(XESS_DLL)));
        let beside = |name: &str| -> Option<PathBuf> {
            let near = dlss.as_ref().and_then(|f| f.parent()).map(|d| d.join(name)).filter(|f| f.is_file());
            near.or_else(|| driver.iter().map(|d| d.join(name)).find(|f| f.is_file()))
        };
        let (dlssg, dlssd) = (beside("nvngx_dlssg.dll"), beside("nvngx_dlssd.dll"));
        let (mut dlss_dir, mut linked) = (None, false);
        if let Some(f) = &dlss {
            let home = f.parent().map(|d| d.to_path_buf());
            let together = [&dlssg, &dlssd].iter().all(|x| x.as_ref().map(|x| x.parent().map(|d| d.to_path_buf()) == home).unwrap_or(true));
            if together {
                dlss_dir = home;
            } else {
                dlss_dir = Some(links.to_path_buf());
                linked = true;
            }
        } else if let Some(d) = dir.as_ref().map(|d| d.join("dlss")).filter(|d| d.is_dir()) {
            dlss_dir = Some(d);
        }
        Host {
            kind: kind.to_string(),
            dlss,
            dlssg,
            dlssd,
            dlss_dir,
            links: linked,
            fsr: named("PALMLINE_FSR_PATH") || dir.as_ref().map(|d| d.join("fsr").join("amd_fidelityfx_loader_dx12.dll").is_file()).unwrap_or(false),
            ditto: named("PALMLINE_DITTOSR_PATH") || dir.as_ref().map(|d| d.join("dittosr").join("amd_fidelityfx_dx12.dll").is_file()).unwrap_or(false),
            xess_fg: xess.as_deref().map(xess_fg_beside).unwrap_or(false),
            xess,
        }
    }
    /// The launcher's folder of links made (or put right): nvngx_dlss.dll to the copy found, the
    /// other two to theirs. Only links, only in that folder: a real file there stays, a link that
    /// points elsewhere is pointed anew. Nothing is copied.
    #[cfg(unix)]
    pub fn make_links(&self) -> std::io::Result<()> {
        let Some(dir) = self.dlss_dir.as_ref().filter(|_| self.links) else { return Ok(()) };
        std::fs::create_dir_all(dir)?;
        for (name, to) in [("nvngx_dlss.dll", &self.dlss), ("nvngx_dlssg.dll", &self.dlssg), ("nvngx_dlssd.dll", &self.dlssd)] {
            let Some(to) = to else { continue };
            let l = dir.join(name);
            match std::fs::symlink_metadata(&l) {
                Ok(m) if !m.file_type().is_symlink() => continue,
                Ok(_) => {
                    if std::fs::read_link(&l).map(|t| &t == to).unwrap_or(false) {
                        continue;
                    }
                    std::fs::remove_file(&l)?;
                }
                Err(_) => {}
            }
            // (A link to itself would be none.)
            if to.parent() == Some(dir.as_path()) {
                continue;
            }
            std::os::unix::fs::symlink(to, &l)?;
        }
        Ok(())
    }
    #[cfg(not(unix))]
    pub fn make_links(&self) -> std::io::Result<()> {
        Ok(())
    }
}

/// nvngx_dlss.dll in the Steam libraries (the games' folders, and the Windows folders of the
/// prefixes Steam made for them), only read: the newest first, at most `limit`. `homes` are the
/// Steam folders to start from (each with steamapps/libraryfolders.vdf naming the others).
#[cfg_attr(not(test), allow(dead_code))]
pub fn find_dlss_in_steam(steams: &[PathBuf], limit: usize) -> Vec<PathBuf> {
    find_in_steam(steams, &[DLSS_DLL], limit).remove(0)
}
/// The Steam libraries (folders with steamapps) the Steam folders `steams` are and name in their
/// libraryfolders.vdf, each once.
pub fn steam_libraries(steams: &[PathBuf]) -> Vec<PathBuf> {
    let mut libs: Vec<PathBuf> = Vec::new();
    for s in steams {
        let vdf = s.join("steamapps").join("libraryfolders.vdf");
        if s.join("steamapps").is_dir() {
            libs.push(s.clone());
        }
        if let Ok(t) = std::fs::read_to_string(&vdf) {
            for line in t.lines() {
                let l = line.trim();
                if let Some(rest) = l.strip_prefix("\"path\"") {
                    let p = rest.trim().trim_matches('"').replace("\\\\", "\\");
                    if p.starts_with('/') {
                        libs.push(PathBuf::from(p));
                    }
                }
            }
        }
    }
    let mut seen: Vec<PathBuf> = Vec::new();
    libs.retain(|l| {
        let c = std::fs::canonicalize(l).unwrap_or_else(|_| l.clone());
        if seen.contains(&c) {
            false
        } else {
            seen.push(c);
            true
        }
    });
    libs
}
/// The same for several DLLs in one walk (nvngx_dlss.dll and libxess.dll): one list per name.
pub fn find_in_steam(steams: &[PathBuf], names: &[&str], limit: usize) -> Vec<Vec<PathBuf>> {
    let libs = steam_libraries(steams);
    let mut found: Vec<Vec<(std::time::SystemTime, PathBuf)>> = vec![Vec::new(); names.len()];
    let mut budget: usize = 600_000;
    for lib in &libs {
        let apps = lib.join("steamapps");
        walk_for(&apps.join("common"), 6, &mut budget, names, &mut found);
        if let Ok(rd) = std::fs::read_dir(apps.join("compatdata")) {
            for e in rd.flatten() {
                walk_for(&e.path().join("pfx").join("drive_c"), 7, &mut budget, names, &mut found);
            }
        }
    }
    found
        .into_iter()
        .map(|mut f| {
            f.sort_by(|a, b| b.0.cmp(&a.0));
            f.dedup_by(|a, b| a.1 == b.1);
            f.into_iter().take(limit).map(|x| x.1).collect()
        })
        .collect()
}
fn walk_for(dir: &Path, depth: u32, budget: &mut usize, names: &[&str], found: &mut [Vec<(std::time::SystemTime, PathBuf)>]) {
    if depth == 0 || *budget == 0 {
        return;
    }
    let Ok(rd) = std::fs::read_dir(dir) else { return };
    for e in rd.flatten() {
        if *budget == 0 {
            return;
        }
        *budget -= 1;
        let Ok(ft) = e.file_type() else { continue };
        if ft.is_dir() {
            // (Not into Windows' own folders of a prefix: no game keeps DLSS there.)
            let n = e.file_name().to_string_lossy().to_ascii_lowercase();
            if !["windows", "programdata", "shadercache", "__pycache__"].contains(&n.as_str()) {
                walk_for(&e.path(), depth - 1, budget, names, found);
            }
        } else if ft.is_file() {
            let n = e.file_name().to_string_lossy().to_string();
            if let Some(i) = names.iter().position(|x| n.eq_ignore_ascii_case(x)) {
                let t = e.metadata().and_then(|m| m.modified()).unwrap_or(std::time::UNIX_EPOCH);
                found[i].push((t, e.path()));
            }
        }
    }
}

/// Palmline's upscaler, its mode, frame generation, Reflex, DLSS's preset and folder, as the
/// launcher passes them (defaults off: PALMLINE_UPSCALER=off unless one is chosen and can run
/// here), and why a choice is not passed (a text's key and its value).
pub fn host_switches(c: &Config, h: &Host) -> (Vec<(String, String)>, Vec<(&'static str, String)>) {
    let mut out: Vec<(String, String)> = Vec::new();
    let mut why: Vec<(&'static str, String)> = Vec::new();
    let nvidia = h.kind == "nvidia";
    let up = match c.host_upscaler.as_str() {
        "dlss" if !nvidia => {
            why.push(("hostDlssNotNvidia", String::new()));
            "off"
        }
        "dlss" if h.dlss.is_none() => {
            why.push(("hostNoDlssDll", String::new()));
            "off"
        }
        "fsr" if !h.fsr => {
            why.push(("hostNoFsrDll", String::new()));
            "off"
        }
        "dittosr" if !h.ditto => {
            why.push(("hostNoDittoDll", String::new()));
            "off"
        }
        "xess" if h.xess.is_none() => {
            why.push(("hostNoXessDll", String::new()));
            "off"
        }
        "dlss" | "fsr" | "dittosr" | "xess" => c.host_upscaler.as_str(),
        _ => "off",
    };
    out.push(("PALMLINE_UPSCALER".into(), up.into()));
    if up != "off" {
        if let Some((_, s)) = PALMLINE_SCALE.iter().find(|(m, _)| *m == c.dlss) {
            out.push(("PALMLINE_UPSCALER_SCALE".into(), s.to_string()));
        }
    }
    // Always written; generated frames need an upscaler: without one "off" is passed and the
    // player's choice is kept for when one is chosen.
    let fg_chosen = ["2", "3", "4"].contains(&c.frame_gen.as_str());
    if fg_chosen && up == "off" {
        why.push(("hostFgNoUpscaler", String::new()));
    }
    let fg_on = fg_chosen && up != "off";
    // (XeSS's frame generation is a switch of its own, 2x only, in place of Palmline's own.)
    let by_xess = fg_on && c.frame_generator == "xess";
    out.push((
        "PALMLINE_FRAME_GENERATION".into(),
        if fg_on && !by_xess { format!("{}x", c.frame_gen) } else { "off".into() },
    ));
    if by_xess {
        if h.xess_fg {
            out.push(("PALMLINE_XESS_FG".into(), "2".into()));
        } else {
            why.push(("hostNoXessFgDll", String::new()));
        }
    } else if fg_on {
        let gen = match c.frame_generator.as_str() {
            "dlss" if !nvidia => {
                why.push(("hostDlssNotNvidia", String::new()));
                ""
            }
            "dlss" if h.dlssg.is_none() || h.dlss.is_none() => {
                why.push(("hostNoDlssgDll", String::new()));
                ""
            }
            "fsr" if !h.fsr => {
                why.push(("hostNoFsrDll", String::new()));
                ""
            }
            "ditto" if !h.ditto => {
                why.push(("hostNoDittoDll", String::new()));
                ""
            }
            g @ ("dlss" | "fsr" | "mvfg" | "ditto") => g,
            _ => "",
        };
        if !gen.is_empty() {
            out.push(("PALMLINE_FRAME_GENERATOR".into(), gen.into()));
        }
    }
    if ["off", "on", "boost"].contains(&c.reflex.as_str()) {
        if nvidia {
            out.push(("PALMLINE_REFLEX".into(), c.reflex.clone()));
        } else {
            why.push(("hostReflexNotNvidia", String::new()));
        }
    }
    if up == "dlss" && c.dlss_preset.len() == 1 && c.dlss_preset.chars().all(|ch| ch.is_ascii_uppercase()) {
        out.push(("PALMLINE_DLSS_PRESET".into(), c.dlss_preset.clone()));
    }
    if let Some(d) = &h.dlss_dir {
        out.push(("PALMLINE_DLSS_PATH".into(), d.display().to_string()));
    }
    if let Some(d) = h.xess.as_ref().and_then(|f| f.parent()) {
        out.push(("PALMLINE_XESS_PATH".into(), d.display().to_string()));
    }
    // (The thread priorities: off in the runtime, as they cost an 8-core NVIDIA PC about 3 fps;
    // on an Intel card turned on unless chosen otherwise, nothing passed on others.)
    if let Some(v) = thread_priorities(c, h) {
        for k in ["PALMLINE_HELPER_PRIORITY", "PALMLINE_TITLE_PRIORITIES"] {
            out.push((k.into(), v.into()));
        }
    }
    (out, why)
}

/// What the thread priorities' setting passes on this card: "1", "0", or nothing.
pub fn thread_priorities(c: &Config, h: &Host) -> Option<&'static str> {
    match c.thread_priorities.as_str() {
        "on" => Some("1"),
        "off" => Some("0"),
        _ if h.kind == "arc" => Some("1"),
        _ => None,
    }
}

/// The switches the launcher sets for Palmline and shares with its F1 menu (the Windows
/// launcher's table of 2026-12-08): the variable, its name in both languages. The last two are
/// the launcher's own (no variable of the runtime: the save after the prologue, the console as
/// `--console`).
pub const START_SWITCHES: &[(&str, &str, &str)] = &[
    ("PALMLINE_RESOLUTION", "Auflösung", "resolution"),
    ("PALMLINE_WINDOW_MAX", "Fenstergröße", "window size"),
    ("PALMLINE_RENDER_SCALE", "interne Zeichengröße", "internal drawing size"),
    ("PALMLINE_TITLE_UPSCALER", "Hochskalierer des Spiels", "the game's upscaler"),
    ("PALMLINE_FRAME_RATE", "Bildrate", "frame rate"),
    ("PALMLINE_PERF_OVERLAY", "Leistungsanzeige", "performance overlay"),
    ("PALMLINE_SKIP_INTRO", "Intro überspringen", "skip intro"),
    ("PALMLINE_SKIP_PROLOGUE", "Prolog überspringen", "skip prologue"),
    ("PALMLINE_CONSOLE", "Konsole", "console"),
    ("PALMLINE_BVH_BUILDER", "Raytracing", "ray tracing"),
    ("PALMLINE_AMBIENT", "Ersatzlicht", "substitute light"),
    ("PALMLINE_AMBIENT_AIR", "Dunst in Räumen", "haze in rooms"),
    ("PALMLINE_D3D12_ADAPTER", "Grafikkarte", "graphics card"),
    ("PALMLINE_SAFE", "sicherer Modus", "safe mode"),
    ("PALMLINE_UPSCALER", "Hochskalierer", "upscaler"),
    ("PALMLINE_UPSCALER_SCALE", "Stufe des Hochskalierers", "upscaler mode"),
    ("PALMLINE_FRAME_GENERATION", "Frame Generation", "frame generation"),
    ("PALMLINE_FRAME_GENERATOR", "Erzeuger der Zwischenbilder", "frame generator"),
    ("PALMLINE_REFLEX", "NVIDIA Reflex", "NVIDIA Reflex"),
    ("PALMLINE_DLSS_PRESET", "DLSS-Modell", "DLSS model"),
    ("PALMLINE_DLSS_PATH", "DLSS-Ordner", "DLSS folder"),
    ("PALMLINE_XESS_PATH", "XeSS-Ordner", "XeSS folder"),
    ("PALMLINE_HELPER_PRIORITY", "Thread-Prioritäten", "thread priorities"),
    ("PALMLINE_TITLE_PRIORITIES", "Thread-Prioritäten", "thread priorities"),
    ("PALMLINE_NO_NUDITY", "Keine Nacktheit", "no nudity"),
    ("PALMLINE_SHADER_OPT", "Native 16-Bit-Shader", "native 16-bit shaders"),
];
/// The launcher's own keys of the file: no variable of the runtime.
pub const LAUNCHER_ONLY: &[&str] = &["PALMLINE_SKIP_PROLOGUE", "PALMLINE_CONSOLE"];
/// Switches the launcher passes that are no start setting (folders, files): not in the file.
pub const NOT_IN_START_FILE: &[&str] = &["PALMLINE_CONTROLS_INI", "PALMLINE_START_SETTINGS", "PALMLINE_DATA_DIR", "PALMLINE_CACHE_DIR", "PALMLINE_GAME_DIR", "PALMLINE_SHADER_REPLACE", "PALMLINE_FSR_PATH", "PALMLINE_DITTOSR_PATH", "PALMLINE_STREAMLINE_DIR"];

/// The profile the sizes come to on Series X (as PICTURE names it).
pub fn profile_of(c: &Config) -> String {
    let own = c.output.is_empty() || c.output == "3840x2160";
    if own && c.render_scale.is_empty() && c.upscaler.is_empty() {
        "x4k".into()
    } else if c.output == "2560x1440" && c.render_scale == "0.75" && c.upscaler.is_empty() {
        "small".into()
    } else {
        "custom".into()
    }
}

fn is_size(v: &str) -> bool {
    v.split_once('x').map(|(a, b)| !a.is_empty() && !b.is_empty() && a.len() <= 5 && b.len() <= 5 && a.chars().chain(b.chars()).all(|ch| ch.is_ascii_digit())).unwrap_or(false)
}
fn number_in(v: &str, lo: f64, hi: f64) -> Option<f64> {
    v.trim().parse::<f64>().ok().filter(|f| f.is_finite() && *f >= lo - 1e-9 && *f <= hi + 1e-9)
}
fn yes_no(v: &str) -> Option<bool> {
    match v.trim().to_ascii_lowercase().as_str() {
        "1" | "on" | "true" | "yes" => Some(true),
        "0" | "off" | "false" | "no" | "" => Some(false),
        _ => None,
    }
}

/// A switch changed in Palmline's F1 menu, taken into the launcher's settings: `value` as
/// [switches] holds it (None: not there, back to the default). Ok(Some(what)) with what is to be
/// said of it ("Bildrate 60"), Ok(None) for one taken without a word (the DLSS folder, which the
/// menu only shows), Err(()) for a key or value the launcher does not know (left as it was).
/// `screen` is the screen's size, `cards` the cards known (their PCI address and name).
pub fn take_switch(c: &mut Config, key: &str, value: Option<&str>, lang: &str, screen: &str, cards: &[(String, String)]) -> Result<Option<String>, ()> {
    let de = lang == "de";
    let k = key.trim().to_ascii_uppercase();
    let v = value.map(|s| s.trim()).unwrap_or("");
    let lower = v.to_ascii_lowercase();
    let absent = value.is_none();
    let series_s = c.profile == "s";
    match k.as_str() {
        "PALMLINE_RESOLUTION" => {
            let size = match lower.as_str() {
                "" => String::new(),
                "4k" | "2160p" => "3840x2160".into(),
                "1440p" => "2560x1440".into(),
                "1080p" => "1920x1080".into(),
                "936p" => "1664x936".into(),
                "720p" => "1280x720".into(),
                s if is_size(s) => s.to_string(),
                _ => return Err(()),
            };
            let own = if series_s { "1920x1080" } else { "3840x2160" };
            c.output = if size == own { String::new() } else { size };
        }
        "PALMLINE_WINDOW_MAX" => {
            c.window_max = if absent || lower.is_empty() || lower == screen.to_ascii_lowercase() {
                "screen".into()
            } else if is_size(&lower) {
                lower.clone()
            } else {
                return Err(());
            };
        }
        "PALMLINE_RENDER_SCALE" => {
            c.render_scale = if absent || v.is_empty() { String::new() } else { number_in(v, 0.5, 1.0).map(|_| v.to_string()).ok_or(())? };
        }
        "PALMLINE_TITLE_UPSCALER" => {
            c.upscaler = match v {
                "" => String::new(),
                "6" | "7" => v.to_string(),
                _ => return Err(()),
            };
        }
        "PALMLINE_FRAME_RATE" => {
            c.frame_interval = match lower.as_str() {
                "" | "30" => String::new(),
                "0" | "uncapped" => "0".into(),
                "60" => "16.667".into(),
                "120" => "8.333".into(),
                s => {
                    let n: u32 = s.parse().map_err(|_| ())?;
                    if !(1..=1000).contains(&n) {
                        return Err(());
                    }
                    let ms = format!("{:.3}", 1000.0 / n as f64);
                    ms.trim_end_matches('0').trim_end_matches('.').to_string()
                }
            };
        }
        "PALMLINE_PERF_OVERLAY" => {
            c.panel = !matches!(lower.as_str(), "" | "0" | "off");
        }
        "PALMLINE_SKIP_INTRO" => c.skip_intro = yes_no(v).ok_or(())?,
        "PALMLINE_SKIP_PROLOGUE" => c.skip_prologue = yes_no(v).ok_or(())?,
        "PALMLINE_SAFE" => c.safe = yes_no(v).ok_or(())?,
        "PALMLINE_NO_NUDITY" => c.no_nudity = yes_no(v).ok_or(())?,
        // (Native 16-bit shaders: on where the passes have bit 1024, and where the key is gone: the
        // runtime's own default is on.)
        "PALMLINE_SHADER_OPT" => c.native16 = if absent { true } else { shader_opt_native16(v).ok_or(())? },
        "PALMLINE_CONSOLE" => match lower.as_str() {
            "series-s" | "s" => c.profile = "s".into(),
            "" | "series-x" | "x" => {
                if series_s {
                    c.profile = profile_of(c);
                }
            }
            _ => return Err(()),
        },
        "PALMLINE_BVH_BUILDER" => c.ray_tracing = if absent { true } else { yes_no(v).ok_or(())? },
        "PALMLINE_AMBIENT" => c.ambient = if absent { "0.8".into() } else { number_in(v, LIGHT_LEAST, 1.0).map(|_| v.to_string()).ok_or(())? },
        "PALMLINE_AMBIENT_AIR" => c.ambient_air = if absent { "1.5".into() } else { number_in(v, 0.0, 100.0).map(|_| v.to_string()).ok_or(())? },
        "PALMLINE_D3D12_ADAPTER" => {
            if v.is_empty() {
                c.card.clear();
            } else {
                let card = cards.iter().find(|(_, n)| n.trim().eq_ignore_ascii_case(v)).or_else(|| cards.iter().find(|(_, n)| n.to_ascii_lowercase().contains(&lower))).ok_or(())?;
                c.card = card.0.clone();
            }
        }
        "PALMLINE_UPSCALER" => {
            c.host_upscaler = match lower.as_str() {
                "" | "off" | "0" => String::new(),
                "dlss" | "1" => "dlss".into(),
                "fsr" | "2" => "fsr".into(),
                "dittosr" | "3" => "dittosr".into(),
                "xess" => "xess".into(),
                _ => return Err(()),
            };
        }
        "PALMLINE_UPSCALER_SCALE" => {
            c.dlss = if v.is_empty() {
                String::new()
            } else if let Some((_, m)) = PALMLINE_SCALE_NAMES.iter().find(|(n, _)| *n == lower || n.replace(' ', "") == lower) {
                m.to_string()
            } else {
                let f = number_in(v, 0.33, 1.0).ok_or(())?;
                PALMLINE_SCALE.iter().find(|(_, s)| (s.parse::<f64>().unwrap_or(0.0) - f).abs() < 0.006).map(|(m, _)| m.to_string()).ok_or(())?
            };
        }
        "PALMLINE_FRAME_GENERATION" => {
            c.frame_gen = match lower.as_str() {
                "" | "off" | "0" => String::new(),
                "1" | "2" | "2x" => "2".into(),
                "3" | "3x" => "3".into(),
                "4" | "4x" => "4".into(),
                _ => return Err(()),
            };
        }
        "PALMLINE_FRAME_GENERATOR" => {
            c.frame_generator = match lower.as_str() {
                "" => String::new(),
                "dlss" | "1" => "dlss".into(),
                "fsr" | "2" => "fsr".into(),
                "mvfg" | "3" => "mvfg".into(),
                "ditto" | "4" => "ditto".into(),
                _ => return Err(()),
            };
        }
        "PALMLINE_REFLEX" => {
            c.reflex = match lower.as_str() {
                "" => String::new(),
                "off" | "on" | "boost" => lower.clone(),
                _ => return Err(()),
            };
        }
        "PALMLINE_DLSS_PRESET" => {
            c.dlss_preset = if v.is_empty() {
                String::new()
            } else if v.len() == 1 && ('A'..='O').contains(&v.chars().next().unwrap().to_ascii_uppercase()) {
                v.to_ascii_uppercase()
            } else {
                let n: u8 = v.parse().map_err(|_| ())?;
                if !(1..=15).contains(&n) {
                    return Err(());
                }
                ((b'A' + n - 1) as char).to_string()
            };
        }
        // (One setting for both: taken from whichever the menu changed; absent = automatic.)
        "PALMLINE_HELPER_PRIORITY" | "PALMLINE_TITLE_PRIORITIES" => {
            c.thread_priorities = if absent {
                String::new()
            } else {
                match yes_no(v) {
                    Some(true) => "on".into(),
                    Some(false) => "off".into(),
                    None => return Err(()),
                }
            };
        }
        // (The menu only shows them.)
        "PALMLINE_DLSS_PATH" | "PALMLINE_XESS_PATH" => return Ok(None),
        _ => return Err(()),
    }
    // (The profile the sizes come to, on Series X.)
    if c.profile != "s" && ["PALMLINE_RESOLUTION", "PALMLINE_RENDER_SCALE", "PALMLINE_TITLE_UPSCALER"].contains(&k.as_str()) {
        c.profile = profile_of(c);
    }
    let name = START_SWITCHES.iter().find(|(n, _, _)| *n == k).map(|(_, d, e)| if de { *d } else { *e }).unwrap_or(key);
    let shown = if absent {
        (if de { "Standard" } else { "default" }).to_string()
    } else if k == "PALMLINE_SHADER_OPT" {
        let on = shader_opt_native16(v).unwrap_or(false);
        (if on { if de { "an" } else { "on" } } else if de { "aus" } else { "off" }).to_string()
    } else if matches!(k.as_str(), "PALMLINE_SKIP_INTRO" | "PALMLINE_SKIP_PROLOGUE" | "PALMLINE_SAFE" | "PALMLINE_BVH_BUILDER" | "PALMLINE_PERF_OVERLAY" | "PALMLINE_HELPER_PRIORITY" | "PALMLINE_TITLE_PRIORITIES" | "PALMLINE_NO_NUDITY") {
        let on = yes_no(v).unwrap_or(true);
        (if on { if de { "an" } else { "on" } } else if de { "aus" } else { "off" }).to_string()
    } else {
        v.to_string()
    };
    Ok(Some(format!("{} {}", name, shown)))
}

/// Whether the game's own upscaler as set (`v`: '' the game's pick, 6, 7) comes to its FidelityFX:
/// 7, or nothing chosen as Series S at its own 1920x1080 (plan: own_for_s).
pub fn title_fidelity(c: &Config, v: &str) -> bool {
    if !v.is_empty() {
        return v == "7";
    }
    c.profile == "s" && (c.output.is_empty() || c.output == "1920x1080")
}

/// The upscaler's one list ("scaler"): the game's own (game), its FidelityFX (fidelity), and
/// Palmline's dlss, fsr, xess, dittosr. It is kept as the two settings that were before it, so that
/// an older launcher reads the same choice: `upscaler` (the game's: '' its own pick, 6, 7) and
/// `hostUpscaler` (Palmline's: '' none). The entry they come to: Palmline's where one is set and
/// the program has them; else FidelityFX or the game's own, as the game will take it.
pub fn scaler_entry(c: &Config, p: Option<&Program>) -> String {
    if !c.host_upscaler.is_empty() && has_row(p, "hostUpscaler") {
        return c.host_upscaler.clone();
    }
    if has_row(p, "upscaler") && title_fidelity(c, &c.upscaler) { "fidelity" } else { "game" }.into()
}

/// An entry of the list chosen: one of Palmline's sets it and the game's own pick; one of the
/// game's sets Palmline's off, and the game's pick where that is not the game's own way already (so
/// that a change of the console or the output size later still leaves it to the game).
pub fn pick_scaler(c: &mut Config, v: &str) {
    match v {
        "game" | "fidelity" => {
            let fidelity = v == "fidelity";
            c.host_upscaler.clear();
            c.upscaler = if title_fidelity(c, "") == fidelity { String::new() } else if fidelity { "7".into() } else { "6".into() };
        }
        _ => {
            c.host_upscaler = v.to_string();
            c.upscaler.clear();
        }
    }
}

/// Whether a row of PICTURE is there for the program chosen (all of the usual ones while there
/// is none; DLSS and frame generation only with a program that has them).
pub fn has_row(p: Option<&Program>, key: &str) -> bool {
    // (The upscaler's one list: where the program has the game's switch or Palmline's own.)
    if key == "scaler" {
        return has_row(p, "upscaler") || has_row(p, "hostUpscaler");
    }
    let Some(p) = p else { return !["dlss", "frameGen", "streamBudget", "cardBudget", "gameLang", "hostUpscaler", "upscaleMode", "frameGenerator", "reflex", "dlssPreset", "threadPriorities", "native16"].contains(&key) };
    match key {
        // (Palmline's own upscalers and frame generation, its thread priorities.)
        "hostUpscaler" | "upscaleMode" | "frameGenerator" | "reflex" | "dlssPreset" | "threadPriorities" => p.palmline,
        "streamBudget" => p.stream_budget,
        "cardBudget" => p.card_budget,
        "gameLang" => p.lang,
        "output" => p.has("VICTORY_OUTPUT"),
        "renderScale" => p.has("VICTORY_RENDER_SCALE"),
        "upscaler" => p.has("VICTORY_UPSCALER"),
        "frameInterval" => p.has("VICTORY_FRAME_INTERVAL_MS") || p.has("VICTORY_FRAME_INTERVAL_US"),
        "windowMax" => p.has("VICTORY_WINDOW_MAX"),
        "dlss" => p.has("VICTORY_DLSS"),
        "frameGen" => p.has("VICTORY_FRAMEGEN") || p.has("VICTORY_FSR_FRAMEGEN"),
        "ambient" => p.has("VICTORY_AMBIENT"),
        "ambientAir" => p.has("VICTORY_AMBIENT_AIR"),
        "rt" => p.has("VICTORY_BVH_BUILDER"),
        "panel" => p.has("VICTORY_PANEL"),
        "skipIntro" => p.has("VICTORY_SKIP_INTRO"),
        "noNudity" => p.palmline,
        "native16" => p.palmline && p.native16,
        "safe" => !p.kin.is_empty(),
        _ => true,
    }
}

/// The fork's own switches, as typed (NAME=value; ...).
pub fn own_switches(text: &str) -> Vec<(String, String)> {
    let mut out: Vec<(String, String)> = Vec::new();
    for item in text.split([';', '\n', '\r']) {
        if let Some((k, v)) = item.split_once('=') {
            let k = k.trim().to_uppercase();
            if !k.is_empty() && k.chars().next().map(|c| c.is_ascii_alphabetic() || c == '_').unwrap_or(false) && k.chars().all(|c| c.is_ascii_alphanumeric() || c == '_') {
                out.retain(|(a, _)| a != &k);
                out.push((k, v.trim().to_string()));
            }
        }
    }
    out
}

/// What is typed as more arguments, cut into pieces as a shell would (blanks separate; quotes
/// hold a piece together); each piece is passed as the text it is, never run.
pub fn split_args(text: &str) -> Vec<String> {
    let mut out = Vec::new();
    let mut cur = String::new();
    let mut quote: Option<char> = None;
    let mut any = false;
    let mut chars = text.chars().peekable();
    while let Some(ch) = chars.next() {
        match quote {
            Some(q) if ch == q => quote = None,
            Some('"') if ch == '\\' => {
                if let Some(&n) = chars.peek() {
                    if n == '"' || n == '\\' {
                        cur.push(n);
                        chars.next();
                        continue;
                    }
                }
                cur.push(ch);
            }
            Some(_) => cur.push(ch),
            None if ch == '"' || ch == '\'' => {
                quote = Some(ch);
                any = true;
            }
            None if ch.is_whitespace() => {
                if any || !cur.is_empty() {
                    out.push(std::mem::take(&mut cur));
                    any = false;
                }
            }
            None => cur.push(ch),
        }
    }
    if any || !cur.is_empty() {
        out.push(cur);
    }
    out
}

/// A word as it can be typed into a shell (for the start line that is shown).
pub fn quote(a: &str) -> String {
    if !a.is_empty() && a.chars().all(|c| c.is_ascii_alphanumeric() || "_./:=,+@%-".contains(c)) {
        a.to_string()
    } else {
        format!("'{}'", a.replace('\'', "'\\''"))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn names_of_folders() {
        let t = b"\0VICTORY_CACHE_DIRVICTORY_DATA_DIRVICTORY_GAME_DIR\0VICTORY_OUTPUT\0VICTORY_PANEL\0";
        assert_eq!(folder_names(t), vec!["VICTORY".to_string()]);
        let t = b"\0SCARLETT_DATA_DIR\0SCARLETT_OUTPUT\0SCARLETT_CACHE_DIR\0SCARLETT_X\0";
        assert_eq!(folder_names(t), vec!["SCARLETT".to_string()]);
        assert!(folder_names(b"\0VICTORY_DATA_DIRS\0").is_empty());
    }
    #[test]
    fn the_runtime_is_named_by_its_own_switches_not_by_a_mod_menu() {
        let dir = std::env::temp_dir().join(format!("vl-kin-{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let exe = dir.join("palmline.exe");
        let text = b"\0RAXU_MENU_DATA_DIR\0RAXU_MENU_SKIP_INTRO\0PALMLINE_DATA_DIRPALMLINE_CACHE_DIR\0PALMLINE_RESOLUTIONPALMLINE_UPSCALERPALMLINE_UPSCALER_SCALE\0PALMLINE_PERF_OVERLAY\0";
        std::fs::write(&exe, text).unwrap();
        let p = scan(&exe);
        std::fs::remove_dir_all(&dir).ok();
        assert!(p.folder_names.contains(&"RAXU_MENU".to_string()), "{:?}", p.folder_names);
        assert_eq!(p.kin, "PALMLINE");
        assert!(p.palmline);
        assert!(has_word(text, "PALMLINE_UPSCALER"));
        assert!(!has_word(b"\0PALMLINE_DLSS_PATH\0", "PALMLINE_DLSS"));
        // (Under another file name the switches decide.)
        let dir = std::env::temp_dir().join(format!("vl-kin2-{}", std::process::id()));
        std::fs::create_dir_all(&dir).unwrap();
        let exe = dir.join("start.exe");
        std::fs::write(&exe, text).unwrap();
        let p = scan(&exe);
        std::fs::remove_dir_all(&dir).ok();
        assert_eq!(p.kin, "PALMLINE");
    }
    #[test]
    fn arguments() {
        assert_eq!(split_args(r#"--a "b c" 'd e' f\g "" "#), vec!["--a", "b c", "d e", r"f\g", ""]);
        assert_eq!(split_args("x;rm -rf $(y)"), vec!["x;rm", "-rf", "$(y)"]);
        assert_eq!(quote("Z:\\a b"), "'Z:\\a b'");
        assert_eq!(own_switches("victory_x = 1; VICTORY_Y=2\nbad name=3"), vec![("VICTORY_X".into(), "1".into()), ("VICTORY_Y".into(), "2".into())]);
    }
    #[test]
    fn the_plan() {
        let mut c = Config::default();
        let p = plan(&c, None, "2560x1440");
        assert_eq!(p.drawn, "2560x1440");
        assert!(p.more.contains(&("VICTORY_WINDOW_MAX".into(), "2560x1440".into())));
        c.profile = "s".into();
        c.output = "2560x1440".into();
        let p = plan(&c, None, "2560x1440");
        assert!(p.more.contains(&("VICTORY_UPSCALER".into(), "6".into())), "Series S at another size takes the game's own upscaler");
    }
    fn kv(v: &[(&str, &str)]) -> Vec<(String, String)> {
        v.iter().map(|(a, b)| (a.to_string(), b.to_string())).collect()
    }
    #[test]
    fn palmline_names() {
        // The Windows launcher's table (1.6.0).
        let got = to_palmline(&kv(&[
            ("VICTORY_OUTPUT", "2560x1440"),
            ("VICTORY_DLSS", "1"),
            ("VICTORY_DLSS_MODE", "balanced"),
            ("VICTORY_FRAMEGEN", "1"),
            ("VICTORY_FRAMEGEN_X", "3"),
            ("VICTORY_FRAME_INTERVAL_MS", "16.667"),
            ("VICTORY_PANEL", "0"),
            ("VICTORY_RENDER_SCALE", "0.75"),
            ("VICTORY_WINDOW_MAX", "1920x1080"),
            ("VICTORY_BVH_BUILDER", "0"),
            ("VICTORY_AMBIENT", "0.8"),
            ("VICTORY_AMBIENT_AIR", "1.5"),
            ("VICTORY_PIPELINE_BOOK", "1"),
            ("VICTORY_FRAME_INTERVAL_US", "16667"),
            ("VICTORY_FSR_FRAMEGEN", "1"),
            ("VICTORY_SAFE", "1"),
            ("PROTON_ENABLE_NVAPI", "1"),
        ]));
        let want = kv(&[
            ("PALMLINE_RESOLUTION", "2560x1440"),
            ("PALMLINE_UPSCALER", "dlss"),
            ("PALMLINE_UPSCALER_SCALE", "0.58"),
            ("PALMLINE_FRAME_GENERATION", "3x"),
            ("PALMLINE_FRAME_RATE", "60"),
            ("PALMLINE_PERF_OVERLAY", "0"),
            ("PALMLINE_RENDER_SCALE", "0.75"),
            ("PALMLINE_WINDOW_MAX", "1920x1080"),
            ("PALMLINE_BVH_BUILDER", "0"),
            ("PALMLINE_AMBIENT", "0.8"),
            ("PALMLINE_AMBIENT_AIR", "1.5"),
            ("PALMLINE_SAFE", "1"),
            ("PROTON_ENABLE_NVAPI", "1"),
        ]);
        assert_eq!(got, want);
        // The title's upscaler: Palmline's own is off unless DLSS is chosen.
        assert_eq!(to_palmline(&kv(&[("VICTORY_UPSCALER", "6")])), kv(&[("PALMLINE_TITLE_UPSCALER", "6"), ("PALMLINE_UPSCALER", "off")]));
        assert_eq!(to_palmline(&kv(&[("VICTORY_DLSS", "1"), ("VICTORY_UPSCALER", "7")])), kv(&[("PALMLINE_UPSCALER", "dlss"), ("PALMLINE_TITLE_UPSCALER", "7")]));
        assert_eq!(to_palmline(&kv(&[("VICTORY_FRAMEGEN", "1")])), kv(&[("PALMLINE_FRAME_GENERATION", "2x")]));
        assert_eq!(to_palmline(&kv(&[("VICTORY_ADAPTER", "Arc")])), kv(&[("PALMLINE_D3D12_ADAPTER", "Arc")]));
        // larp: the same, as LARP_.
        assert_eq!(to_kin(&kv(&[("VICTORY_OUTPUT", "1920x1080"), ("VICTORY_PANEL", "1")]), "LARP"), kv(&[("LARP_RESOLUTION", "1920x1080"), ("LARP_PERF_OVERLAY", "1")]));
        // A runtime that names only some: given only those; Palmline every one.
        let p = Program { kin: "LARP".into(), kin_names: ["LARP_RESOLUTION".to_string()].into_iter().collect(), ..Default::default() };
        assert_eq!(p.convert(&kv(&[("VICTORY_OUTPUT", "1920x1080"), ("VICTORY_PANEL", "1"), ("DXVK_HUD", "1")])), kv(&[("LARP_RESOLUTION", "1920x1080"), ("DXVK_HUD", "1")]));
        assert_eq!(p.switch_name("VICTORY_D3D12_ADAPTER"), "LARP_D3D12_ADAPTER");
        let v = Program::default();
        assert_eq!(v.convert(&kv(&[("VICTORY_OUTPUT", "1x1")])), kv(&[("VICTORY_OUTPUT", "1x1")]));
    }
    /// A Windows program's first bytes: MZ, the PE header at 0x80, its subsystem.
    fn pe(subsystem: u16, text: &[u8]) -> Vec<u8> {
        let mut b = vec![0u8; 0x200];
        b[..2].copy_from_slice(b"MZ");
        b[60..64].copy_from_slice(&0x80u32.to_le_bytes());
        b[0x80..0x84].copy_from_slice(b"PE\0\0");
        b[0x84..0x86].copy_from_slice(&0x8664u16.to_le_bytes());
        b[0x80 + 92..0x80 + 94].copy_from_slice(&subsystem.to_le_bytes());
        b.extend_from_slice(text);
        b
    }
    #[test]
    fn runtimes_found() {
        let t = std::env::temp_dir().join(format!("vl-runtimes-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&t);
        // Palmline's package: palmline.exe beside D3D12/ and shader-replace/.
        let pkg = t.join("Palmline-2026-12-06");
        std::fs::create_dir_all(pkg.join("D3D12")).unwrap();
        std::fs::write(pkg.join("palmline.exe"), pe(2, b"\0PALMLINE_DATA_DIR\0PALMLINE_CACHE_DIR\0PALMLINE_RESOLUTION\0--stream-budget\0--card-budget\0pipelines known\0")).unwrap();
        let f = find_program(&pkg).unwrap();
        assert_eq!(f, pkg.join("palmline.exe"));
        let p = scan(&f);
        assert!(p.palmline && p.windowed && p.stream_budget && p.card_budget && p.lang && p.prep_text);
        assert_eq!(p.kin, "PALMLINE");
        assert!(p.has("VICTORY_OUTPUT") && p.has("VICTORY_AMBIENT") && !p.has("VICTORY_PIPELINE_BOOK"));
        assert_eq!(root_of(&f), pkg);
        assert!(!p.radio && !p.radio_in_menu);
        // (One with the car radio, then also with its entry on the radio wheel.)
        std::fs::write(pkg.join("palmline.exe"), pe(2, b"\0PALMLINE_DATA_DIR\0PALMLINE_CACHE_DIR\0PALMLINE_RESOLUTION\0PALMLINE_RADIO_DJ_EVERY\0")).unwrap();
        let p = scan(&f);
        assert!(p.radio && !p.radio_in_menu);
        std::fs::write(pkg.join("palmline.exe"), pe(2, b"\0PALMLINE_DATA_DIR\0PALMLINE_CACHE_DIR\0PALMLINE_RESOLUTION\0PALMLINE_RADIO_DJ_EVERY\0PALMLINE_RADIO_IN_MENU\0")).unwrap();
        let p = scan(&f);
        assert!(p.radio && p.radio_in_menu && !p.radio_voice);
        // (And with its spoken DJ.)
        std::fs::write(pkg.join("palmline.exe"), pe(2, b"\0PALMLINE_DATA_DIR\0PALMLINE_CACHE_DIR\0PALMLINE_RESOLUTION\0PALMLINE_RADIO_DJ_EVERY\0PALMLINE_RADIO_DJ_VOICE\0")).unwrap();
        let p = scan(&f);
        assert!(p.radio && p.radio_voice);
        // larp's: bin/larp.exe, its root above bin/.
        let larp = t.join("larp-pkg");
        std::fs::create_dir_all(larp.join("bin")).unwrap();
        std::fs::write(larp.join("bin/larp.exe"), pe(3, b"\0LARP_DATA_DIR\0LARP_CACHE_DIR\0LARP_RESOLUTION\0")).unwrap();
        let f = find_program(&larp).unwrap();
        assert_eq!(f, larp.join("bin/larp.exe"));
        assert_eq!(root_of(&f), larp);
        let p = scan(&f);
        assert_eq!(p.kin, "LARP");
        assert!(!p.windowed && !p.palmline && p.has("VICTORY_OUTPUT") && !p.has("VICTORY_PANEL"));
        // One of another name, by what it says of itself.
        let other = t.join("other");
        std::fs::create_dir_all(other.join("bin")).unwrap();
        std::fs::write(other.join("bin/tool.exe"), pe(3, b"nothing")).unwrap();
        std::fs::write(other.join("bin/sunset.exe"), pe(3, b"Run an Xbox Series title\0SUNSET_DATA_DIR\0")).unwrap();
        assert_eq!(find_program(&other).unwrap(), other.join("bin/sunset.exe"));
        assert!(find_program(&t.join("nothing")).is_none());
        // A release with a launcher of its own on top and the runtime one folder down; one with
        // the runtime in <name>-<version>/bin/.
        let vesper = t.join("vesper-release");
        std::fs::create_dir_all(vesper.join("vesper")).unwrap();
        std::fs::write(vesper.join("VesperLauncher.exe"), pe(3, b"--execute\0series-s\0VESPER_DATA_DIR\0")).unwrap();
        std::fs::write(vesper.join("vesper/vesper.exe"), pe(3, b"Run an Xbox Series title\0VESPER_DATA_DIR\0")).unwrap();
        assert_eq!(find_program(&vesper).unwrap(), vesper.join("vesper/vesper.exe"));
        let nb = t.join("nb-release");
        std::fs::create_dir_all(nb.join("NonbigR-1.2/bin")).unwrap();
        std::fs::write(nb.join("NonbigR-1.2/bin/nonbigr-runtime.exe"), pe(3, b"Run an Xbox Series title\0NONBIGR_DATA_DIR\0")).unwrap();
        assert_eq!(find_program(&nb).unwrap(), nb.join("NonbigR-1.2/bin/nonbigr-runtime.exe"));
        let _ = std::fs::remove_dir_all(&t);
    }
    /// A real package, where one is named (VL_RUNTIME_DIR=<folder>): what is found in it, said.
    #[test]
    fn a_real_package() {
        let Ok(dir) = std::env::var("VL_RUNTIME_DIR") else { return };
        let f = find_program(Path::new(&dir)).expect("a program in the package");
        let p = scan(&f);
        eprintln!("program {} root {} kin {} palmline {} windowed {} stream {} card {} lang {} prep {} names {:?}", f.display(), p.root.display(), p.kin, p.palmline, p.windowed, p.stream_budget, p.card_budget, p.lang, p.prep_text, p.kin_names);
        assert!(!p.kin.is_empty());
    }
    #[test]
    fn warmed_for_this_program_only() {
        assert_eq!(warmed_when("1234-5678|2026-12-14 10:00", "1234-5678"), Some("2026-12-14 10:00"));
        // (A new package: another size or time; never built; a program not to be read.)
        assert_eq!(warmed_when("1234-5678|2026-12-14 10:00", "1234-9999"), None);
        assert_eq!(warmed_when("", "1234-5678"), None);
        assert_eq!(warmed_when("|2026-12-14 10:00", ""), None);
        assert_eq!(warmed_when("1234-5678", "1234-5678"), None);
    }
    #[test]
    fn help_and_steps() {
        let h = read_help("Run an Xbox Series title\n\nUsage: palmline.exe <COMMAND>\n\nCommands:\n  run      Run a title\n  shaders  Translate the shaders\n  warm     Build the pipelines\n  help     Print this\n");
        assert!(h.shaders && h.warm);
        let h = read_help("Usage: victory.exe run\nshaders are made as it runs\n  run   Run\n");
        assert!(!h.shaders && !h.warm);
        // (Palmline's own answer, as its build of 2026-12-06 gives it.)
        let real = "Run an Xbox Series title natively on Windows\n\nUsage: palmline.exe [OPTIONS] <COMMAND>\n\nCommands:\n  inspect       Summarise one PE image: headers, sections, imports, TLS, build id\n  translate     Run every shader found (containers, SGD5 files) through the translator and report what it cannot handle yet\n  shaders       Translate every shader of the game's files (as `translate` finds them) into the cache a run reads, so that no start has to; those translated before are counted, not translated again. Defaults to the game directory (`PALMLINE_GAME_DIR`)\n  warm          Make on this PC's card every host pipeline a start makes while it holds the title at its menu (this PC's lists of earlier runs and the program's own map), and keep their blobs, so that the start compiles none. Run `shaders` first\n  pipeline-map  Write the program's own map of pipelines (`assets/pipeline-map.bin`) anew from the lists of earlier runs in a pipelines folder, with the pipelines of the map built in that they lack\n  run           Prepare, map and bind a title executable; with --execute, run it\n  help          Print this message or the help of the given subcommand(s)\n\nOptions:\n      --lang <TAG>  Display language (e.g. en, de, fr, es, pl, pt-BR, tr, zh-CN, zh-TW, auto)\n  -h, --help        Print help\n  -V, --version     Print version\n";
        let h = read_help(real);
        assert!(h.shaders && h.warm && !h.controls);
        assert!(read_help("Commands:\n  controls      List or check the bindings\n").controls);
        // (A program with pipeline-map but neither command has neither.)
        let h = read_help("Commands:\n  pipeline-map  Write the map\n  run  Run\n");
        assert!(!h.shaders && !h.warm);
        assert_eq!(step_line("88946 pipelines known, 150 with a blob already, 5 without a translated shader; 88791 to make, 15 threads"), Some(Step::Known(88791)));
        assert_eq!(strip_tracing("2026-12-06T10:00:00.1Z  INFO palmline::warm: 12 of 40, ps"), "12 of 40, ps");
        assert_eq!(strip_tracing("12 of 40"), "12 of 40");
        assert_eq!(step_line("2026-12-06T10:00:00Z  INFO palmline::warm: 5000 pipelines known, 1200 in the cache; 3800 to make"), Some(Step::Known(3800)));
        // (The warm step's known line with its threads and how many the free memory lets.)
        assert_eq!(step_line("20456 pipelines known, 312 the host cannot make; 1234 to make, 4 threads, up to 15 as the free memory lets"), Some(Step::Known(1234)));
        assert_eq!(step_line("2026-12-19T10:00:00Z  INFO palmline::warm: 20456 pipelines known, 0 the host cannot make; 77 to make, 4 threads"), Some(Step::Known(77)));
        assert_eq!(step_line("error: no shader of the game was found in /games/palmline"), None);
        assert_eq!(step_line("12 of 40, vertex"), Some(Step::Of(12, 40)));
        assert_eq!(step_line("40 made in 3.2 s"), Some(Step::Made(40)));
        assert_eq!(step_line("7000 shaders in the cache"), Some(Step::Shaders(7000, false)));
        assert_eq!(step_line("7012 shaders in the cache, 3 do not translate"), Some(Step::Shaders(7012, true)));
        assert_eq!(step_line("30.0 fps, 33.3 ms/frame"), None);
        // The options of `run`: only what the program has.
        let mut c = Config { stream_budget: "2048".into(), card_budget: "6144".into(), game_lang: "de-DE".into(), ..Default::default() };
        let p = Program { stream_budget: true, card_budget: false, lang: true, ..Default::default() };
        assert_eq!(program_options(&c, Some(&p)), vec!["--stream-budget", "2048", "--lang", "de-DE"]);
        c.game_lang = "de;rm".into();
        assert_eq!(program_options(&c, Some(&p)), vec!["--stream-budget", "2048"]);
    }
    #[test]
    fn palmline_start_settings() {
        let p = Program { kin: "PALMLINE".into(), palmline: true, knows: SWITCH_NAMES.iter().filter(|n| !NOT_TO_PALMLINE.contains(n)).map(|n| (n.to_string(), true)).collect(), ..Default::default() };
        let mut c = Config { ray_tracing: false, safe: true, ..Default::default() };
        let s = start_settings(&c, Some(&p), "PROTON_ENABLE_NVAPI=1", "2560x1440");
        assert!(s.contains(&("PALMLINE_BVH_BUILDER".into(), "0".into())));
        assert!(s.contains(&("PALMLINE_SAFE".into(), "1".into())));
        assert!(s.contains(&("PALMLINE_WINDOW_MAX".into(), "2560x1440".into())));
        assert!(s.contains(&("PALMLINE_AMBIENT".into(), "0.8".into())));
        assert!(s.contains(&("PALMLINE_AMBIENT_AIR".into(), "1.5".into())));
        assert_eq!(s.last(), Some(&("PROTON_ENABLE_NVAPI".to_string(), "1".to_string())));
        assert!(!s.iter().any(|(k, _)| k.starts_with("VICTORY_")));
        c.ray_tracing = true;
        let s = start_settings(&c, Some(&p), "", "2560x1440");
        assert!(!s.iter().any(|(k, _)| k == "PALMLINE_AMBIENT"));
        // (Ray tracing said either way, as the F1 menu shows it.)
        assert!(s.contains(&("PALMLINE_BVH_BUILDER".into(), "1".into())));
        // (Palmline's upscaler is off unless chosen: its own default would take DLSS or FSR.)
        assert!(s.contains(&("PALMLINE_UPSCALER".into(), "off".into())));
        assert_eq!(s.iter().filter(|(k, _)| k == "PALMLINE_FRAME_GENERATION").cloned().collect::<Vec<_>>(), kv(&[("PALMLINE_FRAME_GENERATION", "off")]));
        assert!(!s.iter().any(|(k, _)| k == "PALMLINE_REFLEX" || k == "PALMLINE_UPSCALER_SCALE"));
        // (An old choice of the DLSS row does not turn it on.)
        c.dlss = "quality".into();
        c.frame_gen = String::new();
        let s = start_settings(&c, Some(&p), "", "2560x1440");
        assert_eq!(s.iter().filter(|(k, _)| k.starts_with("PALMLINE_UPSCALER")).cloned().collect::<Vec<_>>(), kv(&[("PALMLINE_UPSCALER", "off")]));
    }

    /// The upscaler's one list, kept as the two settings before it: what an entry sets, what the
    /// two come to, and that the game's switch is not passed while one of Palmline's runs.
    #[test]
    fn one_upscaler_list() {
        let p = Program { kin: "PALMLINE".into(), palmline: true, knows: SWITCH_NAMES.iter().filter(|n| !NOT_TO_PALMLINE.contains(n)).map(|n| (n.to_string(), true)).collect(), ..Default::default() };
        let get = |s: &[(String, String)], k: &str| s.iter().rev().find(|(a, _)| a == k).map(|(_, v)| v.clone());
        let amd = Host { kind: "amd".into(), fsr: true, ..Default::default() };
        // (Settings of before: Palmline's first, then FidelityFX, else the game's own.)
        let mut c = Config { host_upscaler: "fsr".into(), upscaler: "7".into(), ..Default::default() };
        assert_eq!(scaler_entry(&c, Some(&p)), "fsr");
        c.host_upscaler.clear();
        assert_eq!(scaler_entry(&c, Some(&p)), "fidelity");
        c.upscaler.clear();
        assert_eq!(scaler_entry(&c, Some(&p)), "game");
        c.upscaler = "6".into();
        assert_eq!(scaler_entry(&c, Some(&p)), "game");
        // (Series S at its own size: the game's pick is FidelityFX, shown so.)
        let mut s = Config { profile: "s".into(), ..Default::default() };
        assert_eq!(scaler_entry(&s, Some(&p)), "fidelity");
        s.output = "2560x1440".into();
        assert_eq!(scaler_entry(&s, Some(&p)), "game");
        // (A program without Palmline's upscalers: the entry is the game's, the setting kept.)
        let other = Program { knows: [("VICTORY_UPSCALER".to_string(), true)].into_iter().collect(), ..Default::default() };
        let c = Config { host_upscaler: "dlss".into(), ..Default::default() };
        assert_eq!(scaler_entry(&c, Some(&other)), "game");
        assert!(has_row(Some(&other), "scaler") && has_row(Some(&p), "scaler") && has_row(None, "scaler"));
        assert!(!has_row(Some(&Program::default()), "scaler"));
        // (Picked: one of Palmline's clears the game's pick; one of the game's clears Palmline's,
        // and is said only where it is not the game's own way.)
        let mut c = Config { upscaler: "7".into(), ..Default::default() };
        pick_scaler(&mut c, "xess");
        assert_eq!((c.host_upscaler.as_str(), c.upscaler.as_str()), ("xess", ""));
        pick_scaler(&mut c, "fidelity");
        assert_eq!((c.host_upscaler.as_str(), c.upscaler.as_str()), ("", "7"));
        pick_scaler(&mut c, "game");
        assert_eq!((c.host_upscaler.as_str(), c.upscaler.as_str()), ("", ""));
        let mut s = Config { profile: "s".into(), ..Default::default() };
        pick_scaler(&mut s, "game");
        assert_eq!(s.upscaler, "6");
        pick_scaler(&mut s, "fidelity");
        assert_eq!(s.upscaler, "");
        // (Passed: Palmline's upscaler and no title upscaler; the game's own with Palmline's off.)
        let c = Config { host_upscaler: "fsr".into(), upscaler: "7".into(), ..Default::default() };
        let st = start_settings_with(&c, Some(&p), "", "1920x1080", &amd);
        assert_eq!(get(&st, "PALMLINE_UPSCALER").as_deref(), Some("fsr"));
        assert!(get(&st, "PALMLINE_TITLE_UPSCALER").is_none());
        let s2 = Config { profile: "s".into(), output: "2560x1440".into(), host_upscaler: "fsr".into(), ..Default::default() };
        assert!(get(&start_settings_with(&s2, Some(&p), "", "1920x1080", &amd), "PALMLINE_TITLE_UPSCALER").is_none());
        // (Palmline's chosen but not to be had here: off, and the game's own as before.)
        let st = start_settings_with(&c, Some(&p), "", "1920x1080", &Host { kind: "amd".into(), ..Default::default() });
        assert_eq!((get(&st, "PALMLINE_UPSCALER").as_deref(), get(&st, "PALMLINE_TITLE_UPSCALER").as_deref()), (Some("off"), Some("7")));
        let c = Config { upscaler: "7".into(), ..Default::default() };
        let st = start_settings_with(&c, Some(&p), "", "1920x1080", &amd);
        assert_eq!((get(&st, "PALMLINE_UPSCALER").as_deref(), get(&st, "PALMLINE_TITLE_UPSCALER").as_deref()), (Some("off"), Some("7")));
        // (The fork's own switches still have the last word.)
        let c = Config { host_upscaler: "fsr".into(), ..Default::default() };
        assert_eq!(get(&start_settings_with(&c, Some(&p), "PALMLINE_TITLE_UPSCALER=6", "1920x1080", &amd), "PALMLINE_TITLE_UPSCALER").as_deref(), Some("6"));
    }

    /// DLSS, FSR, frame generation, Reflex: passed where chosen and where the card and the files
    /// allow; otherwise off, with the reason.
    #[test]
    fn palmline_upscalers() {
        let p = Program { kin: "PALMLINE".into(), palmline: true, knows: SWITCH_NAMES.iter().filter(|n| !NOT_TO_PALMLINE.contains(n)).map(|n| (n.to_string(), true)).collect(), ..Default::default() };
        let get = |s: &[(String, String)], k: &str| s.iter().rev().find(|(a, _)| a == k).map(|(_, v)| v.clone());
        let nv = Host { kind: "nvidia".into(), dlss: Some("/d/nvngx_dlss.dll".into()), dlssg: Some("/d/nvngx_dlssg.dll".into()), dlss_dir: Some("/d".into()), ..Default::default() };
        let mut c = Config { host_upscaler: "dlss".into(), dlss: "balanced".into(), frame_gen: "3".into(), frame_generator: "dlss".into(), reflex: "boost".into(), dlss_preset: "K".into(), ..Default::default() };
        let s = start_settings_with(&c, Some(&p), "", "1920x1080", &nv);
        for (k, v) in [("PALMLINE_UPSCALER", "dlss"), ("PALMLINE_UPSCALER_SCALE", "0.58"), ("PALMLINE_FRAME_GENERATION", "3x"), ("PALMLINE_FRAME_GENERATOR", "dlss"), ("PALMLINE_REFLEX", "boost"), ("PALMLINE_DLSS_PRESET", "K"), ("PALMLINE_DLSS_PATH", "/d")] {
            assert_eq!(get(&s, k).as_deref(), Some(v), "{}", k);
        }
        // (The fork's own switches still have the last word.)
        assert_eq!(get(&start_settings_with(&c, Some(&p), "PALMLINE_REFLEX=off", "1920x1080", &nv), "PALMLINE_REFLEX").as_deref(), Some("off"));
        // (No DLL: off, said.)
        let no_dll = Host { kind: "nvidia".into(), ..Default::default() };
        let (s, why) = host_switches(&c, &no_dll);
        assert_eq!(get(&s, "PALMLINE_UPSCALER").as_deref(), Some("off"));
        assert!(get(&s, "PALMLINE_DLSS_PRESET").is_none() && get(&s, "PALMLINE_FRAME_GENERATOR").is_none() && get(&s, "PALMLINE_DLSS_PATH").is_none());
        // (Frame generation without an upscaler: off passed, the choice kept.)
        assert_eq!(get(&s, "PALMLINE_FRAME_GENERATION").as_deref(), Some("off"));
        assert_eq!(c.frame_gen, "3");
        assert!(why.iter().any(|w| w.0 == "hostNoDlssDll") && why.iter().any(|w| w.0 == "hostFgNoUpscaler"));
        // (The upscaler there, the driver's frame generation file not: no generator named.)
        let no_dlssg = Host { kind: "nvidia".into(), dlss: Some("/d/nvngx_dlss.dll".into()), ..Default::default() };
        let (s, why) = host_switches(&c, &no_dlssg);
        assert_eq!(get(&s, "PALMLINE_FRAME_GENERATION").as_deref(), Some("3x"));
        assert!(get(&s, "PALMLINE_FRAME_GENERATOR").is_none() && why.iter().any(|w| w.0 == "hostNoDlssgDll"));
        // (DLSS and Reflex only on NVIDIA; FSR with its files, on any card.)
        let amd = Host { kind: "amd".into(), fsr: true, ..Default::default() };
        let (s, why) = host_switches(&c, &amd);
        assert_eq!(get(&s, "PALMLINE_UPSCALER").as_deref(), Some("off"));
        assert!(get(&s, "PALMLINE_REFLEX").is_none());
        assert!(why.iter().any(|w| w.0 == "hostDlssNotNvidia") && why.iter().any(|w| w.0 == "hostReflexNotNvidia"));
        c.host_upscaler = "fsr".into();
        c.frame_generator = "fsr".into();
        c.reflex.clear();
        let (s, why) = host_switches(&c, &amd);
        assert_eq!(s, kv(&[("PALMLINE_UPSCALER", "fsr"), ("PALMLINE_UPSCALER_SCALE", "0.58"), ("PALMLINE_FRAME_GENERATION", "3x"), ("PALMLINE_FRAME_GENERATOR", "fsr")]));
        assert!(why.is_empty());
        let (s, _) = host_switches(&c, &Host { kind: "arc".into(), ..Default::default() });
        assert_eq!(get(&s, "PALMLINE_UPSCALER").as_deref(), Some("off"));
        // (Nothing chosen: off, nothing else.)
        assert_eq!(host_switches(&Config::default(), &nv).0, kv(&[("PALMLINE_UPSCALER", "off"), ("PALMLINE_FRAME_GENERATION", "off"), ("PALMLINE_DLSS_PATH", "/d")]));
        // (Thread priorities: automatic = on for an Intel card, nothing elsewhere; chosen: said.)
        let arc = Host { kind: "arc".into(), ..Default::default() };
        let prio = |c: &Config, h: &Host| host_switches(c, h).0.into_iter().filter(|(k, _)| k.ends_with("_PRIORITY") || k.ends_with("_PRIORITIES")).collect::<Vec<_>>();
        assert_eq!(prio(&Config::default(), &arc), kv(&[("PALMLINE_HELPER_PRIORITY", "1"), ("PALMLINE_TITLE_PRIORITIES", "1")]));
        assert!(prio(&Config::default(), &nv).is_empty() && prio(&Config::default(), &amd).is_empty());
        let mut t = Config { thread_priorities: "off".into(), ..Default::default() };
        assert_eq!(prio(&t, &arc), kv(&[("PALMLINE_HELPER_PRIORITY", "0"), ("PALMLINE_TITLE_PRIORITIES", "0")]));
        t.thread_priorities = "on".into();
        assert_eq!(prio(&t, &nv), kv(&[("PALMLINE_HELPER_PRIORITY", "1"), ("PALMLINE_TITLE_PRIORITIES", "1")]));
        assert_eq!(take_switch(&mut t, "PALMLINE_TITLE_PRIORITIES", Some("0"), "de", "", &[]), Ok(Some("Thread-Prioritäten aus".into())));
        assert_eq!(t.thread_priorities, "off");
        take_switch(&mut t, "PALMLINE_HELPER_PRIORITY", None, "en", "", &[]).unwrap();
        assert_eq!(t.thread_priorities, "");
        assert_eq!(take_switch(&mut t, "PALMLINE_HELPER_PRIORITY", Some("maybe"), "en", "", &[]), Err(()));
        // (The files looked for, only read: the copy chosen first, then beside the program, then
        // the other places; FSR's beside the program; the driver's DLLs where the copy has none.)
        let t = std::env::temp_dir().join(format!("vl-host-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&t);
        for d in ["pkg/fsr", "pkg/dlss", "data/dlss", "game/bin", "driver"] {
            std::fs::create_dir_all(t.join(d)).unwrap();
        }
        std::fs::write(t.join("pkg/palmline.exe"), b"MZ").unwrap();
        std::fs::write(t.join("pkg/fsr/amd_fidelityfx_loader_dx12.dll"), b"MZ").unwrap();
        std::fs::write(t.join("data/dlss/nvngx_dlss.dll"), b"MZ").unwrap();
        std::fs::write(t.join("game/bin/nvngx_dlss.dll"), b"MZ").unwrap();
        let (exe, places, links) = (t.join("pkg/palmline.exe"), [t.join("data/dlss")], t.join("links"));
        let h = Host::find("nvidia", Some(&exe), "", &places, &[], &links, "", "", &[]);
        assert_eq!(h.dlss, Some(t.join("data/dlss/nvngx_dlss.dll")));
        assert_eq!(h.dlss_dir, Some(t.join("data/dlss")));
        assert!(h.fsr && !h.ditto && h.dlssg.is_none() && !h.links);
        // (A copy chosen, by its folder; the driver's frame generation elsewhere: a folder of links.)
        std::fs::write(t.join("driver/nvngx_dlssg.dll"), b"MZ").unwrap();
        let h = Host::find("nvidia", Some(&exe), &t.join("game/bin").display().to_string(), &places, &[t.join("driver")], &links, "", "", &[]);
        assert_eq!((h.dlss.clone(), h.dlssg.clone(), h.dlssd.clone()), (Some(t.join("game/bin/nvngx_dlss.dll")), Some(t.join("driver/nvngx_dlssg.dll")), None));
        assert!(h.links && h.dlss_dir == Some(links.clone()));
        #[cfg(unix)]
        {
            h.make_links().unwrap();
            assert_eq!(std::fs::read_link(links.join("nvngx_dlss.dll")).unwrap(), t.join("game/bin/nvngx_dlss.dll"));
            assert_eq!(std::fs::read_link(links.join("nvngx_dlssg.dll")).unwrap(), t.join("driver/nvngx_dlssg.dll"));
            assert!(!links.join("nvngx_dlssd.dll").exists());
            // (Made again: the same; another copy chosen: pointed anew; a real file stays.)
            h.make_links().unwrap();
            std::fs::write(links.join("nvngx_dlssd.dll"), b"own").unwrap();
            let h2 = Host { dlss: Some(t.join("data/dlss/nvngx_dlss.dll")), dlssd: Some(t.join("driver/x.dll")), ..h.clone() };
            h2.make_links().unwrap();
            assert_eq!(std::fs::read_link(links.join("nvngx_dlss.dll")).unwrap(), t.join("data/dlss/nvngx_dlss.dll"));
            assert_eq!(std::fs::read(links.join("nvngx_dlssd.dll")).unwrap(), b"own");
            // (Only links were made: the copies are as they were.)
            assert_eq!(std::fs::read(t.join("game/bin/nvngx_dlss.dll")).unwrap(), b"MZ");
        }
        // (No copy: the dlss folder beside the program is passed all the same.)
        std::fs::remove_file(t.join("data/dlss/nvngx_dlss.dll")).unwrap();
        let h = Host::find("nvidia", Some(&exe), "", &places, &[], &links, "PALMLINE_DITTOSR_PATH=Z:\\x", "", &[]);
        assert!(h.dlss.is_none() && h.ditto && !h.links && h.xess.is_none());
        assert_eq!(h.dlss_dir, Some(t.join("pkg/dlss")));
        // (XeSS: libxess.dll looked for as nvngx_dlss.dll is, on any card; its folder passed.)
        std::fs::create_dir_all(t.join("data/xess")).unwrap();
        std::fs::write(t.join("data/xess/libxess.dll"), b"MZ").unwrap();
        let h = Host::find("amd", Some(&exe), "", &places, &[], &links, "", "", &[t.join("data/xess")]);
        assert_eq!(h.xess, Some(t.join("data/xess/libxess.dll")));
        let h = Host::find("arc", Some(&exe), "", &places, &[], &links, "", &t.join("game/bin").display().to_string(), &[t.join("data/xess")]);
        assert_eq!(h.xess, Some(t.join("data/xess/libxess.dll")));
        let c = Config { host_upscaler: "xess".into(), dlss: "quality".into(), ..Default::default() };
        let (s, why) = host_switches(&c, &h);
        assert_eq!(get(&s, "PALMLINE_UPSCALER").as_deref(), Some("xess"));
        assert_eq!(get(&s, "PALMLINE_XESS_PATH"), Some(t.join("data/xess").display().to_string()));
        assert!(why.is_empty());
        let (s, why) = host_switches(&c, &Host { kind: "nvidia".into(), ..Default::default() });
        assert_eq!(get(&s, "PALMLINE_UPSCALER").as_deref(), Some("off"));
        assert!(get(&s, "PALMLINE_XESS_PATH").is_none() && why.iter().any(|w| w.0 == "hostNoXessDll"));
        // (XeSS's frame generation: only with libxess_fg.dll and libxell.dll beside libxess.dll; then
        // PALMLINE_XESS_FG=2 in place of Palmline's own frame generation.)
        let c = Config { host_upscaler: "xess".into(), dlss: "quality".into(), frame_gen: "2".into(), frame_generator: "xess".into(), ..Default::default() };
        let h = Host::find("amd", Some(&exe), "", &places, &[], &links, "", "", &[t.join("data/xess")]);
        assert!(!h.xess_fg);
        let (s, why) = host_switches(&c, &h);
        assert!(get(&s, "PALMLINE_XESS_FG").is_none() && why.iter().any(|w| w.0 == "hostNoXessFgDll"));
        assert_eq!(get(&s, "PALMLINE_FRAME_GENERATION").as_deref(), Some("off"));
        std::fs::write(t.join("data/xess/libxess_fg.dll"), b"MZ").unwrap();
        assert!(!Host::find("amd", Some(&exe), "", &places, &[], &links, "", "", &[t.join("data/xess")]).xess_fg);
        std::fs::write(t.join("data/xess/libxell.dll"), b"MZ").unwrap();
        let h = Host::find("amd", Some(&exe), "", &places, &[], &links, "", "", &[t.join("data/xess")]);
        assert!(h.xess_fg);
        let (s, why) = host_switches(&c, &h);
        assert_eq!((get(&s, "PALMLINE_XESS_FG").as_deref(), get(&s, "PALMLINE_FRAME_GENERATION").as_deref()), (Some("2"), Some("off")));
        assert!(get(&s, "PALMLINE_FRAME_GENERATOR").is_none() && why.is_empty());
        // (The Steam libraries: a game's copy and one in a prefix, found; Windows' own folders not read.)
        let steam = t.join("steam");
        let lib2 = t.join("lib2");
        std::fs::create_dir_all(steam.join("steamapps/common/Game A/bin")).unwrap();
        std::fs::create_dir_all(lib2.join("steamapps/compatdata/123/pfx/drive_c/Program Files/Game B")).unwrap();
        std::fs::create_dir_all(lib2.join("steamapps/compatdata/123/pfx/drive_c/windows/system32")).unwrap();
        std::fs::write(steam.join("steamapps/common/Game A/bin/nvngx_dlss.dll"), b"MZ").unwrap();
        std::fs::write(lib2.join("steamapps/compatdata/123/pfx/drive_c/Program Files/Game B/NVNGX_DLSS.DLL"), b"MZ").unwrap();
        std::fs::write(lib2.join("steamapps/compatdata/123/pfx/drive_c/windows/system32/nvngx_dlss.dll"), b"MZ").unwrap();
        std::fs::write(steam.join("steamapps/libraryfolders.vdf"), format!("\"libraryfolders\"\n{{\n\t\"0\"\n\t{{\n\t\t\"path\"\t\t\"{}\"\n\t}}\n\t\"1\"\n\t{{\n\t\t\"path\"\t\t\"{}\"\n\t}}\n}}\n", steam.display(), lib2.display())).unwrap();
        let mut got = find_dlss_in_steam(&[steam.clone(), t.join("no-steam")], 10);
        got.sort();
        assert_eq!(got, vec![lib2.join("steamapps/compatdata/123/pfx/drive_c/Program Files/Game B/NVNGX_DLSS.DLL"), steam.join("steamapps/common/Game A/bin/nvngx_dlss.dll")]);
        // (Both DLLs in one walk.)
        std::fs::write(steam.join("steamapps/common/Game A/bin/libxess.dll"), b"MZ").unwrap();
        let both = find_in_steam(&[steam.clone()], &[DLSS_DLL, XESS_DLL], 10);
        assert_eq!((both[0].len(), both[1].clone()), (2, vec![steam.join("steamapps/common/Game A/bin/libxess.dll")]));
        let _ = std::fs::remove_dir_all(&t);
    }

    /// What Palmline's F1 menu changed, taken back into the launcher's settings.
    #[test]
    fn taken_from_the_game() {
        let cards = kv(&[("0000:01:00.0", "NVIDIA GeForce RTX 4070"), ("0000:03:00.0", "Intel(R) Arc(TM) B580 Graphics")]);
        let mut c = Config::default();
        let take = |c: &mut Config, k: &str, v: Option<&str>| take_switch(c, k, v, "en", "2560x1440", &cards);
        assert_eq!(take(&mut c, "PALMLINE_FRAME_RATE", Some("60")), Ok(Some("frame rate 60".into())));
        assert_eq!(c.frame_interval, "16.667");
        // (And back: the value passed is the one taken.)
        assert_eq!(to_palmline(&kv(&[("VICTORY_FRAME_INTERVAL_MS", &c.frame_interval)])), kv(&[("PALMLINE_FRAME_RATE", "60")]));
        for (v, ms, back) in [("40", "25", "40"), ("120", "8.333", "120"), ("uncapped", "0", "0"), ("30", "", "")] {
            take(&mut c, "PALMLINE_FRAME_RATE", Some(v)).unwrap();
            assert_eq!(c.frame_interval, ms, "{}", v);
            let passed = to_palmline(&kv(&[("VICTORY_FRAME_INTERVAL_MS", ms)]));
            assert_eq!(passed.first().map(|x| x.1.as_str()).unwrap_or(""), back, "{}", v);
        }
        assert_eq!(take(&mut c, "PALMLINE_FRAME_RATE", Some("fast")), Err(()));
        assert_eq!(c.frame_interval, "");
        take(&mut c, "PALMLINE_RESOLUTION", Some("1440p")).unwrap();
        assert_eq!((c.output.as_str(), c.profile.as_str()), ("2560x1440", "custom"));
        take(&mut c, "PALMLINE_RESOLUTION", Some("3840x2160")).unwrap();
        assert_eq!((c.output.as_str(), c.profile.as_str()), ("", "x4k"));
        assert_eq!(take(&mut c, "PALMLINE_RESOLUTION", Some("big")), Err(()));
        take(&mut c, "PALMLINE_WINDOW_MAX", Some("1920x1080")).unwrap();
        assert_eq!(c.window_max, "1920x1080");
        take(&mut c, "PALMLINE_WINDOW_MAX", Some("2560x1440")).unwrap();
        assert_eq!(c.window_max, "screen");
        assert_eq!(take(&mut c, "PALMLINE_BVH_BUILDER", Some("off")), Ok(Some("ray tracing off".into())));
        assert!(!c.ray_tracing);
        take(&mut c, "PALMLINE_BVH_BUILDER", None).unwrap();
        assert!(c.ray_tracing);
        take(&mut c, "PALMLINE_D3D12_ADAPTER", Some("B580")).unwrap();
        assert_eq!(c.card, "0000:03:00.0");
        assert_eq!(take(&mut c, "PALMLINE_D3D12_ADAPTER", Some("Radeon")), Err(()));
        assert_eq!(c.card, "0000:03:00.0");
        take(&mut c, "PALMLINE_D3D12_ADAPTER", None).unwrap();
        assert_eq!(c.card, "");
        take(&mut c, "PALMLINE_UPSCALER", Some("1")).unwrap();
        take(&mut c, "PALMLINE_UPSCALER_SCALE", Some("ultra performance")).unwrap();
        take(&mut c, "PALMLINE_FRAME_GENERATION", Some("4x")).unwrap();
        take(&mut c, "PALMLINE_FRAME_GENERATOR", Some("3")).unwrap();
        take(&mut c, "PALMLINE_REFLEX", Some("Boost")).unwrap();
        take(&mut c, "PALMLINE_DLSS_PRESET", Some("12")).unwrap();
        assert_eq!((c.host_upscaler.as_str(), c.dlss.as_str(), c.frame_gen.as_str(), c.frame_generator.as_str(), c.reflex.as_str(), c.dlss_preset.as_str()), ("dlss", "ultraperformance", "4", "mvfg", "boost", "L"));
        take(&mut c, "PALMLINE_UPSCALER_SCALE", Some("0.667")).unwrap();
        assert_eq!(c.dlss, "quality");
        assert_eq!(take(&mut c, "PALMLINE_FRAME_GENERATION", Some("6x")), Err(()));
        assert_eq!(c.frame_gen, "4");
        take(&mut c, "PALMLINE_UPSCALER", None).unwrap();
        assert_eq!(c.host_upscaler, "");
        take(&mut c, "PALMLINE_CONSOLE", Some("series-s")).unwrap();
        assert_eq!(c.profile, "s");
        take(&mut c, "PALMLINE_CONSOLE", Some("series-x")).unwrap();
        assert_eq!(c.profile, "x4k");
        take(&mut c, "PALMLINE_SKIP_PROLOGUE", Some("1")).unwrap();
        assert!(c.skip_prologue);
        assert_eq!(take(&mut c, "PALMLINE_AMBIENT", Some("0.1")), Err(()));
        assert_eq!(take(&mut c, "PALMLINE_SHARPENING", Some("0.4")), Err(()));
        assert_eq!(take(&mut c, "PALMLINE_DLSS_PATH", Some("Z:\\x")), Ok(None));
        // (In German.)
        assert_eq!(take_switch(&mut c, "PALMLINE_SAFE", Some("1"), "de", "", &[]), Ok(Some("sicherer Modus an".into())));
        assert_eq!(take_switch(&mut c, "PALMLINE_RESOLUTION", None, "de", "", &[]), Ok(Some("Auflösung Standard".into())));
    }
    /// The intro: skipped by default, by the program's own name for it, and only where it has one.
    #[test]
    fn skipping_the_intro() {
        let get = |s: &[(String, String)], k: &str| s.iter().rev().find(|(a, _)| a == k).map(|(_, v)| v.clone());
        let palm = Program { kin: "PALMLINE".into(), palmline: true, knows: SWITCH_NAMES.iter().filter(|n| !NOT_TO_PALMLINE.contains(n)).map(|n| (n.to_string(), true)).collect(), ..Default::default() };
        let mut c = Config::default();
        assert!(c.skip_intro && !c.skip_prologue);
        assert_eq!(get(&start_settings(&c, Some(&palm), "", "1920x1080"), "PALMLINE_SKIP_INTRO").as_deref(), Some("1"));
        assert!(has_row(Some(&palm), "skipIntro"));
        // A VIctory fork that names it, one of a name of its own (LARP_SKIP_INTRO), and one without.
        let fork = Program { knows: [("VICTORY_SKIP_INTRO".to_string(), true)].into(), ..Default::default() };
        assert_eq!(get(&start_settings(&c, Some(&fork), "", "1920x1080"), "VICTORY_SKIP_INTRO").as_deref(), Some("1"));
        let larp = Program { kin: "LARP".into(), knows: [("VICTORY_SKIP_INTRO".to_string(), true)].into(), kin_names: ["LARP_SKIP_INTRO".to_string()].into(), ..Default::default() };
        assert_eq!(get(&start_settings(&c, Some(&larp), "", "1920x1080"), "LARP_SKIP_INTRO").as_deref(), Some("1"));
        let old = Program::default();
        assert!(!start_settings(&c, Some(&old), "", "1920x1080").iter().any(|(k, _)| k.ends_with("_SKIP_INTRO")));
        assert!(!has_row(Some(&old), "skipIntro"));
        // Turned off: not passed at all (the program does as it does by itself).
        c.skip_intro = false;
        assert!(!start_settings(&c, Some(&palm), "", "1920x1080").iter().any(|(k, _)| k.ends_with("_SKIP_INTRO")));
    }
    /// No nudity: off by default and then not passed; on, passed to Palmline only; taken back
    /// from the game's F1 menu.
    #[test]
    fn no_nudity() {
        let get = |s: &[(String, String)], k: &str| s.iter().rev().find(|(a, _)| a == k).map(|(_, v)| v.clone());
        let palm = Program { kin: "PALMLINE".into(), palmline: true, knows: SWITCH_NAMES.iter().filter(|n| !NOT_TO_PALMLINE.contains(n)).map(|n| (n.to_string(), true)).collect(), ..Default::default() };
        let mut c = Config::default();
        assert!(!c.no_nudity);
        assert!(!start_settings(&c, Some(&palm), "", "1920x1080").iter().any(|(k, _)| k.ends_with("_NO_NUDITY")));
        c.no_nudity = true;
        assert_eq!(get(&start_settings(&c, Some(&palm), "", "1920x1080"), "PALMLINE_NO_NUDITY").as_deref(), Some("1"));
        assert!(has_row(Some(&palm), "noNudity"));
        let fork = Program { knows: [("VICTORY_SKIP_INTRO".to_string(), true)].into(), ..Default::default() };
        assert!(!start_settings(&c, Some(&fork), "", "1920x1080").iter().any(|(k, _)| k.ends_with("_NO_NUDITY")));
        assert!(!has_row(Some(&fork), "noNudity"));
        let mut d = Config::default();
        assert_eq!(take_switch(&mut d, "PALMLINE_NO_NUDITY", Some("1"), "de", "", &[]), Ok(Some("Keine Nacktheit an".into())));
        assert!(d.no_nudity);
    }
    /// Native 16-bit shaders: on by default, PALMLINE_SHADER_OPT=1151 to a Palmline whose program
    /// has the pass; turned off 127 to it; nothing to one without it or to another runtime either
    /// way; the fork's own switches have the last word; taken back from the start file by bit
    /// 1024, a key that is gone as on; settings from before without the value read as on.
    #[test]
    fn native16() {
        let get = |s: &[(String, String)], k: &str| s.iter().rev().find(|(a, _)| a == k).map(|(_, v)| v.clone());
        let knows: BTreeMap<String, bool> = SWITCH_NAMES.iter().filter(|n| !NOT_TO_PALMLINE.contains(n)).map(|n| (n.to_string(), true)).collect();
        let palm = Program { kin: "PALMLINE".into(), palmline: true, native16: true, knows: knows.clone(), ..Default::default() };
        let old = Program { kin: "PALMLINE".into(), palmline: true, native16: false, knows, ..Default::default() };
        let mut c = Config::default();
        assert!(c.native16);
        let before: Config = serde_json::from_str("{}").unwrap();
        assert!(before.native16);
        assert_eq!(get(&start_settings(&c, Some(&palm), "", "1920x1080"), "PALMLINE_SHADER_OPT").as_deref(), Some("1151"));
        assert!(get(&start_settings(&c, Some(&old), "", "1920x1080"), "PALMLINE_SHADER_OPT").is_none());
        c.native16 = false;
        assert_eq!(get(&start_settings(&c, Some(&palm), "", "1920x1080"), "PALMLINE_SHADER_OPT").as_deref(), Some("127"));
        assert!(get(&start_settings(&c, Some(&old), "", "1920x1080"), "PALMLINE_SHADER_OPT").is_none());
        c.native16 = true;
        assert_eq!(get(&start_settings(&c, Some(&palm), "PALMLINE_SHADER_OPT=2047", "1920x1080"), "PALMLINE_SHADER_OPT").as_deref(), Some("2047"));
        let fork = Program { knows: [("VICTORY_SKIP_INTRO".to_string(), true)].into(), native16: true, ..Default::default() };
        assert!(!start_settings(&c, Some(&fork), "", "1920x1080").iter().any(|(k, _)| k.ends_with("_SHADER_OPT")));
        assert!(has_row(Some(&palm), "native16"));
        assert!(!has_row(Some(&old), "native16"));
        assert!(!has_row(Some(&fork), "native16"));
        assert!(!has_row(None, "native16"));
        assert_eq!(shader_opt_native16("1151"), Some(true));
        assert_eq!(shader_opt_native16("0x47F"), Some(true));
        assert_eq!(shader_opt_native16("127"), Some(false));
        assert_eq!(shader_opt_native16("fast"), None);
        let mut d = Config::default();
        assert_eq!(take_switch(&mut d, "PALMLINE_SHADER_OPT", Some("1151"), "en", "", &[]), Ok(Some("native 16-bit shaders on".into())));
        assert!(d.native16);
        assert_eq!(take_switch(&mut d, "PALMLINE_SHADER_OPT", Some("127"), "de", "", &[]), Ok(Some("Native 16-Bit-Shader aus".into())));
        assert!(!d.native16);
        assert_eq!(take_switch(&mut d, "PALMLINE_SHADER_OPT", None, "de", "", &[]), Ok(Some("Native 16-Bit-Shader Standard".into())));
        assert!(d.native16);
        assert!(take_switch(&mut d, "PALMLINE_SHADER_OPT", Some("fast"), "de", "", &[]).is_err());
    }
    /// The substitute light goes with ray tracing: always on without it, never with it, for
    /// Palmline and for a VIctory fork, whatever the settings or the own switches say.
    #[test]
    fn light_goes_with_ray_tracing() {
        let palm = Program { kin: "PALMLINE".into(), palmline: true, knows: SWITCH_NAMES.iter().filter(|n| !NOT_TO_PALMLINE.contains(n)).map(|n| (n.to_string(), true)).collect(), ..Default::default() };
        let fork = Program { knows: SWITCH_NAMES.iter().map(|n| (n.to_string(), true)).collect(), ..Default::default() };
        for (p, n) in [(&palm, "PALMLINE"), (&fork, "VICTORY")] {
            let (amb, air, bvh) = (format!("{n}_AMBIENT"), format!("{n}_AMBIENT_AIR"), format!("{n}_BVH_BUILDER"));
            let get = |s: &[(String, String)], k: &str| s.iter().rev().find(|(a, _)| a == k).map(|(_, v)| v.clone());
            // RT off, the light set to off and turned off by an own switch too: it is on.
            let mut c = Config { ray_tracing: false, ambient: "0".into(), ..Default::default() };
            let s = start_settings(&c, Some(p), &format!("{amb}=0"), "2560x1440");
            assert_eq!(get(&s, &amb).as_deref(), Some("0.8"), "{n}");
            assert_eq!(get(&s, &air).as_deref(), Some("1.5"), "{n}");
            if n == "PALMLINE" {
                assert_eq!(get(&s, &bvh).as_deref(), Some("0"));
            }
            c.ambient = "0.1".into();
            assert_eq!(get(&start_settings(&c, Some(p), "", "1920x1080"), &amb).as_deref(), Some("0.8"));
            c.ambient = "0.2".into();
            assert_eq!(get(&start_settings(&c, Some(p), &format!("{amb}=0.4"), "1920x1080"), &amb).as_deref(), Some("0.4"));
            assert_eq!(get(&start_settings(&c, Some(p), "", "1920x1080"), &amb).as_deref(), Some("0.2"));
            // RT on: no substitute light at all, not even by an own switch.
            c.ray_tracing = true;
            let s = start_settings(&c, Some(p), &format!("{amb}=0.8; {air}=2"), "2560x1440");
            assert!(!s.iter().any(|(k, _)| k == &amb || k == &air), "{n}: {s:?}");
        }
        assert_eq!(light_strength("0"), "0.8");
        assert_eq!(light_strength("off"), "0.8");
        assert_eq!(light_strength("3"), "1");
        assert_eq!(light_strength("0.6"), "0.6");
        // An old setting with the light off is turned on when read.
        let mut c = Config { ray_tracing: false, ambient: "0".into(), ..Default::default() };
        c.fix_light();
        assert_eq!(c.ambient, "0.8");
    }
}
