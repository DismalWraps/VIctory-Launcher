// What the launcher keeps, and where: $XDG_DATA_HOME/victory-launcher (~/.local/share/
// victory-launcher), the same folder victory-proton keeps its prefixes, caches and logs in.
//   launcher.json      the choices, the forks known, what was measured
//   history.json       what was done (the last 400 entries)
//   saves/, saves-deleted/, save-backups/   the saves the launcher keeps (as on Windows)
//   forks/             ready-made versions of forks fetched here (unless another folder is chosen)
//   controls/          a fork's key bindings, once there are any
//   palmline-start.ini the start settings shared with Palmline's in-game menu (startfile.rs)
// A file is written beside its place first and then put there in one step; one that cannot be
// read is not written over but moved aside (<name>.broken-<time>), and that is said.

use serde::{Deserialize, Serialize};
use std::collections::BTreeMap;
use std::fs;
use std::io::Write;
use std::path::{Path, PathBuf};

pub fn data_home() -> PathBuf {
    if let Ok(d) = std::env::var("VICTORY_LAUNCHER_HOME") {
        if !d.is_empty() {
            return PathBuf::from(d);
        }
    }
    let base = match std::env::var("XDG_DATA_HOME") {
        Ok(d) if d.starts_with('/') => PathBuf::from(d),
        _ => home().join(".local/share"),
    };
    base.join(data_name())
}

/// The edition: Palmline Launcher (only Palmline, no list of forks, no downloads) where the file
/// `launcher-edition.txt` beside the program says `palmline` (the build's `--edition palmline`
/// puts it there; the Windows launcher reads the same file), or LAUNCHER_EDITION=palmline says
/// it; else VIctory Launcher.
pub fn palmline_edition() -> bool {
    static ED: std::sync::OnceLock<bool> = std::sync::OnceLock::new();
    *ED.get_or_init(|| {
        if let Ok(v) = std::env::var("LAUNCHER_EDITION") {
            return v.trim().eq_ignore_ascii_case("palmline");
        }
        std::env::current_exe()
            .ok()
            .and_then(|me| me.parent().map(|d| d.join("launcher-edition.txt")))
            .and_then(|f| fs::read_to_string(f).ok())
            .map(|s| s.trim().eq_ignore_ascii_case("palmline"))
            .unwrap_or(false)
    })
}
/// The name of the data folder (and of the program, as the desktop knows it).
pub fn data_name() -> &'static str {
    if palmline_edition() { "palmline-launcher" } else { "victory-launcher" }
}
/// The window's name.
pub fn product_name() -> &'static str {
    if palmline_edition() { "Palmline Launcher" } else { "VIctory Launcher" }
}
pub fn home() -> PathBuf {
    std::env::var("HOME").map(PathBuf::from).unwrap_or_else(|_| PathBuf::from("/"))
}

/// A fork as the launcher knows it (the fields the Windows launcher's record has, where they
/// mean the same here).
#[derive(Serialize, Deserialize, Clone, Default, Debug)]
#[serde(default)]
pub struct Fork {
    pub name: String,
    pub repo: String,
    pub dir: String,
    pub local: bool,
    pub args: String,
    pub switches: String,
    pub verb: String,
    pub release: String,
    #[serde(rename = "releaseOld")]
    pub release_old: String,
    #[serde(rename = "programFile")]
    pub program_file: String,
    #[serde(rename = "programSha256")]
    pub program_sha256: String,
    pub samples: u64,
    pub mean: f64,
    pub seconds: u64,
    pub played: String,
    /// The program (size and time) whose pipelines `warm` built last, as the Windows launcher
    /// keeps `warmed`.
    pub warmed: String,
    /// That its repository can no longer be downloaded, as GitHub said when it was last asked
    /// (or as a download of it ended): "takedown" (HTTP 451, blocked for legal reasons) or
    /// "missing" (HTTP 404: deleted, made private or renamed); '' where it is there or not known.
    /// The fork stays in the list, marked; a copy that is here stays usable. Kept as the Windows
    /// launcher keeps it (`gone`, `goneAt`).
    pub gone: String,
    #[serde(rename = "goneAt")]
    pub gone_at: String,
    /// That the player said to start it all the same on a processor without AVX2 (asked once a
    /// fork); the start then passes the runtimes' switch past their check. As the Windows
    /// launcher keeps it (`cpuAnyway`).
    #[serde(rename = "cpuAnyway")]
    pub cpu_anyway: bool,
    /// The tag of the latest release where it is another than the one installed, as the last
    /// look at its releases found it ('' where it is the same, or nothing was found); and the
    /// newer version "Play anyway" was said for, so that the question of it does not come again.
    /// As the Windows launcher keeps them (`newer`, `updateSkipped`): app.rs, fork_update_fine.
    pub newer: String,
    #[serde(rename = "updateSkipped")]
    pub update_skipped: String,
}

/// The numbers of a version ("v1.2.3", "2026.12.22.2"), or None where it is no such.
pub fn version_numbers(s: &str) -> Option<Vec<u64>> {
    let t = s.trim().trim_start_matches(['v', 'V']);
    let end = t.find(|c: char| !c.is_ascii_digit() && c != '.').unwrap_or(t.len());
    let head = t[..end].trim_end_matches('.');
    let parts: Vec<&str> = head.split('.').collect();
    if parts.len() < 2 || parts.iter().any(|p| p.is_empty() || p.len() > 15) {
        return None;
    }
    parts.iter().map(|p| p.parse::<u64>().ok()).collect()
}

/// Whether version `a` is higher than `b` (Some(Greater)), the same or lower; None where either is
/// no version number.
pub fn compare_versions(a: &str, b: &str) -> Option<std::cmp::Ordering> {
    let (mut x, mut y) = (version_numbers(a)?, version_numbers(b)?);
    let n = x.len().max(y.len());
    x.resize(n, 0);
    y.resize(n, 0);
    Some(x.cmp(&y))
}

/// A newer version known of a fork: its kind ("release", "package"), the one here and the newer.
#[derive(Clone, Debug, PartialEq)]
pub struct Update {
    pub kind: &'static str,
    pub from: String,
    pub to: String,
}

/// What is known of a newer version: of a ready-made version installed, the latest release found
/// by the last look at its releases where that is another (and, where both are version numbers,
/// the higher one); of a Palmline package (`pkg`: its version and the newer one found by "Look
/// for an update"), that one where it is newer. None for a folder of one's own, one that can no
/// longer be downloaded, or where nothing newer is known.
pub fn fork_update(f: Option<&Fork>, pkg: Option<(&str, &str)>) -> Option<Update> {
    if let Some(f) = f.filter(|f| !f.local && f.gone_why().is_none()) {
        let (from, to) = (f.release.trim(), f.newer.trim());
        if !from.is_empty() && !to.is_empty() && from != to && !matches!(compare_versions(to, from), Some(std::cmp::Ordering::Less | std::cmp::Ordering::Equal)) {
            return Some(Update { kind: "release", from: from.into(), to: to.into() });
        }
    }
    let (here, found) = pkg?;
    (!here.is_empty() && compare_versions(found, here) == Some(std::cmp::Ordering::Greater)).then(|| Update { kind: "package", from: here.into(), to: found.into() })
}

/// Whether to ask of `u`: the question is on, and "Play anyway" was not said for that version.
pub fn ask_update(u: Option<&Update>, on: bool, skipped: &str) -> bool {
    u.is_some_and(|u| on && skipped != u.to)
}

impl Fork {
    /// The reason it can no longer be downloaded ("takedown" or "missing"), or None. A folder of
    /// one's own is never gone.
    pub fn gone_why(&self) -> Option<&str> {
        if self.local {
            return None;
        }
        match self.gone.as_str() {
            "takedown" => Some("takedown"),
            "missing" => Some("missing"),
            _ => None,
        }
    }
}

#[derive(Serialize, Deserialize, Clone, Debug)]
#[serde(default)]
pub struct Config {
    pub exe: String,
    pub runtime: String,
    pub profile: String,
    #[serde(rename = "rayTracing")]
    pub ray_tracing: bool,
    pub panel: bool,
    pub output: String,
    #[serde(rename = "renderScale")]
    pub render_scale: String,
    pub upscaler: String,
    #[serde(rename = "frameInterval")]
    pub frame_interval: String,
    #[serde(rename = "windowMax")]
    pub window_max: String,
    pub dlss: String,
    #[serde(rename = "frameGen")]
    pub frame_gen: String,
    pub ambient: String,
    #[serde(rename = "ambientAir")]
    pub ambient_air: String,
    pub language: String,
    #[serde(rename = "installDir")]
    pub install_dir: String,
    pub save: String,
    pub forks: BTreeMap<String, Fork>,
    pub backup: bool,
    #[serde(rename = "backupKeep")]
    pub backup_keep: u32,
    #[serde(rename = "stopGrace")]
    pub stop_grace: u32,
    #[serde(rename = "updateCheck")]
    pub update_check: bool,
    pub proton: String,
    #[serde(rename = "pcSeen")]
    pub pc_seen: bool,
    /// The fork's scripts' -Safe (shown for a fork whose scripts have it).
    pub safe: bool,
    /// The graphics card the game is to take, by its PCI address ('' = as the system orders them).
    pub card: String,
    /// The card maker's defaults turned on or off by the player (id → on); those not here are
    /// as victory-proton offers them.
    #[serde(rename = "cardDefaults")]
    pub card_defaults: BTreeMap<String, bool>,
    /// Palmline's budgets (MB, '' = its own choice) and the game's language ('' = as the system).
    #[serde(rename = "streamBudget")]
    pub stream_budget: String,
    #[serde(rename = "cardBudget")]
    pub card_budget: String,
    #[serde(rename = "gameLanguage")]
    pub game_lang: String,
    /// What programs said of their commands (`--help`), by their file; asked once per size and time.
    #[serde(rename = "helpSeen")]
    pub help_seen: BTreeMap<String, crate::plan::Help>,
    /// On "Play": what is missing (shaders, pipelines) is built first, and the title starts only
    /// when all is ready.
    #[serde(rename = "prepareOnPlay")]
    pub prepare_on_play: bool,
    /// How much of the PC the building of pipelines may take: full, gentle, background.
    #[serde(rename = "warmLoad")]
    pub warm_load: String,
    /// The intro films skipped (the fork's <NAME>_SKIP_INTRO=1).
    #[serde(rename = "skipIntro")]
    pub skip_intro: bool,
    /// On "Play": the package's save after the prologue put in as a new slot where the save
    /// profile has no save or its newest is still in the prologue.
    #[serde(rename = "skipPrologue")]
    pub skip_prologue: bool,
    /// Palmline's "no nudity": the trainer keeps the player dressed (PALMLINE_NO_NUDITY=1); off
    /// unless chosen, and not passed at all while off.
    #[serde(rename = "noNudity")]
    pub no_nudity: bool,
    /// Palmline's native 16-bit shader operations (PALMLINE_SHADER_OPT=1151): on unless turned off,
    /// also in settings from before (a missing value is the default, on); off passes 127, as the
    /// runtime's own default is on. Only to a program that has the pass (plan::Program::native16).
    #[serde(rename = "native16")]
    pub native16: bool,
    /// Performance values shared anonymously after a session (perf.rs): off unless ticked; the
    /// installation's random number (32 hex digits, only for this); whether the one line that
    /// says it exists was said; whether the question was asked (once, reports_ui.rs: a no, also
    /// the answer of a question closed unanswered, is kept by it).
    #[serde(rename = "perfShare")]
    pub perf_share: bool,
    #[serde(rename = "perfInstall")]
    pub perf_install: String,
    #[serde(rename = "perfHinted")]
    pub perf_hinted: bool,
    #[serde(rename = "perfAsked")]
    pub perf_asked: bool,
    /// The game's executable as it was last looked at ("<size>|<time>|<SHA-256>"), and the one the
    /// player started though it is not of a supported version ("<size>|<time>"): app.rs,
    /// game_build_fine.
    #[serde(rename = "gameBuildSeen")]
    pub game_build_seen: String,
    #[serde(rename = "gameBuildAnyway")]
    pub game_build_anyway: String,
    /// The file chosen as the game that "Start anyway" was said for although no
    /// MicrosoftGame.config lies beside it ("<path>|<size>|<time>"): app.rs, game_config_fine.
    #[serde(rename = "gameConfigAnyway")]
    pub game_config_anyway: String,
    /// The sample check of the game's files (gamefiles.rs): the folder and list of samples last
    /// checked whole ("<folder>|<list>"), the folder and list what was found of each file is kept
    /// for, that as "<path>|<size>|<time>|<result>", and the folder of a session that ended on a
    /// damaged file, checked before the next start.
    #[serde(rename = "gameSampled")]
    pub game_sampled: String,
    #[serde(rename = "gameSampleDir")]
    pub game_sample_dir: String,
    #[serde(rename = "gameSampleSeen")]
    pub game_sample_seen: Vec<String>,
    #[serde(rename = "gameFilesCrash")]
    pub game_files_crash: String,
    /// Whether a start asks where a newer version of the fork in use is known: on unless "Don't
    /// ask again" or the switch under Settings turned it off. app.rs, fork_update_fine.
    #[serde(rename = "forkUpdateAsk")]
    pub fork_update_ask: bool,
    /// When the team's messages about reports were asked for last (seconds since 1970).
    #[serde(rename = "reportRepliesAt")]
    pub report_replies_at: i64,
    /// Safe Mode for the next start alone (a message's suggestion): off again after it.
    #[serde(rename = "safeOnce")]
    pub safe_once: bool,
    /// Where the desktop has no inhibitor of its own (X11 without GNOME or KDE): the X server's
    /// screensaver and DPMS switched off while the game runs, and put back afterwards. A change
    /// of the system's settings, so only where ticked.
    #[serde(rename = "screenAwakeXset")]
    pub screen_awake_xset: bool,
    /// Palmline's own upscaler (PALMLINE_UPSCALER): '' off (the default), dlss, fsr, xess, dittosr.
    /// Its mode is `dlss` (dlaa … ultraperformance, '' = Palmline's own). With `upscaler` (the
    /// game's own two: '' its pick, 6, 7) it is what the upscaler's one list shows and sets
    /// (plan::scaler_entry, plan::pick_scaler): the two are kept so an older launcher reads the same.
    #[serde(rename = "hostUpscaler")]
    pub host_upscaler: String,
    /// What generates the frames between (PALMLINE_FRAME_GENERATOR): '' Palmline's pick, dlss,
    /// fsr, mvfg, ditto.
    #[serde(rename = "frameGenerator")]
    pub frame_generator: String,
    /// NVIDIA Reflex (PALMLINE_REFLEX): '' Palmline's own, off, on, boost.
    pub reflex: String,
    /// DLSS's model preset (PALMLINE_DLSS_PRESET): '' Palmline's own, J … M.
    #[serde(rename = "dlssPreset")]
    pub dlss_preset: String,
    /// Palmline's thread priorities (PALMLINE_HELPER_PRIORITY, PALMLINE_TITLE_PRIORITIES): ''
    /// automatic (on for an Intel card, nothing passed on others), on, off.
    #[serde(rename = "threadPriorities")]
    pub thread_priorities: String,
    /// The player's own nvngx_dlss.dll (or a folder with it), chosen or found in the Steam
    /// libraries ('' = looked for beside Palmline and in the launcher's dlss folder). Only read.
    #[serde(rename = "dlssDll")]
    pub dlss_dll: String,
    /// The player's own libxess.dll (Intel's XeSS), chosen or found in the Steam libraries ('' =
    /// looked for beside Palmline and in the launcher's xess folder). Only read.
    #[serde(rename = "xessDll")]
    pub xess_dll: String,
    /// The SHA-256 of the last palmline-start.ini whose changes from the game were taken.
    #[serde(rename = "startTaken")]
    pub start_taken: String,
    /// The switches written into palmline-start.ini at the last start (taken out again when not
    /// set any more; keys the launcher never wrote stay as they are).
    #[serde(rename = "startKeys")]
    pub start_keys: Vec<String>,
    /// The folder the clean-up of the game's folder last moved its extra files to.
    #[serde(rename = "cleanupDir")]
    pub cleanup_dir: String,
    /// The car radio of PLAY › Radio (radio.rs): on (PALMLINE_RADIO=0 where off), its volume
    /// 0–100, a DJ clip or jingle after so many songs (0 never), the key for the next station, and
    /// whether it plays whatever the game's own radio does. Passed only where not the default.
    #[serde(rename = "radioOn")]
    pub radio_on: bool,
    #[serde(rename = "radioVolume")]
    pub radio_volume: u32,
    #[serde(rename = "radioDjEvery")]
    pub radio_dj_every: u32,
    #[serde(rename = "radioKey")]
    pub radio_key: String,
    #[serde(rename = "radioGameRadio")]
    pub radio_game_radio: bool,
    /// "Own radio on the car's radio wheel (test)": <NAME>_RADIO_IN_MENU=1 at a start, where the
    /// runtime knows it (radio::menu_switch). Off unless chosen.
    #[serde(rename = "radioInMenu")]
    pub radio_in_menu: bool,
    /// The spoken DJ (radio::voice_switches): '' off (the game's F1 menu sets it per station),
    /// auto, de or en; and the folders of Piper and its voices ('' the runtime's own, _voice/piper
    /// and _voice/voices in the radio folder).
    #[serde(rename = "radioDjVoice")]
    pub radio_dj_voice: String,
    #[serde(rename = "radioPiper")]
    pub radio_piper: String,
    #[serde(rename = "radioVoices")]
    pub radio_voices: String,
    /// Palmline Social (social_ui.rs): on, off, or not decided yet (asked at the start, unless
    /// "Don't show again" was ticked); the player's own server ('' the package's); whether the
    /// sign-in is kept; what the sync knows of this PC.
    #[serde(rename = "socialOn", skip_serializing_if = "Option::is_none")]
    pub social_on: Option<bool>,
    #[serde(rename = "socialAskNever")]
    pub social_ask_never: bool,
    #[serde(rename = "socialServer")]
    pub social_server: String,
    #[serde(rename = "socialStay")]
    pub social_stay: bool,
    #[serde(rename = "socialSync", skip_serializing_if = "crate::social_sync::SyncState::is_empty")]
    pub social_sync: crate::social_sync::SyncState,
    /// Log reports (reports_ui.rs): '' not asked yet, "off" (asked: no, also the answer of a
    /// question closed unanswered), "on" (a report after every session).
    #[serde(rename = "logReports")]
    pub log_reports: String,
    /// Whether ray tracing was turned off once for an Intel Arc card of the A series
    /// (pc::rt_arc_a_step).
    #[serde(rename = "rtArcA")]
    pub rt_arc_a: bool,
}

impl Default for Config {
    fn default() -> Self {
        Config {
            exe: String::new(),
            runtime: String::new(),
            profile: "x4k".into(),
            ray_tracing: true,
            panel: true,
            output: String::new(),
            render_scale: String::new(),
            upscaler: String::new(),
            frame_interval: String::new(),
            window_max: "screen".into(),
            dlss: String::new(),
            frame_gen: String::new(),
            ambient: "0.8".into(),
            ambient_air: "1.5".into(),
            language: String::new(),
            install_dir: String::new(),
            save: String::new(),
            forks: BTreeMap::new(),
            backup: true,
            backup_keep: 10,
            stop_grace: 5,
            update_check: false,
            proton: String::new(),
            pc_seen: false,
            safe: false,
            card: String::new(),
            card_defaults: BTreeMap::new(),
            stream_budget: String::new(),
            card_budget: String::new(),
            game_lang: String::new(),
            help_seen: BTreeMap::new(),
            prepare_on_play: true,
            warm_load: "gentle".into(),
            skip_intro: true,
            skip_prologue: false,
            no_nudity: false,
            native16: true,
            perf_share: false,
            perf_install: String::new(),
            perf_hinted: false,
            perf_asked: false,
            game_build_seen: String::new(),
            game_build_anyway: String::new(),
            game_config_anyway: String::new(),
            game_sampled: String::new(),
            game_sample_dir: String::new(),
            game_sample_seen: Vec::new(),
            game_files_crash: String::new(),
            fork_update_ask: true,
            report_replies_at: 0,
            safe_once: false,
            screen_awake_xset: false,
            host_upscaler: String::new(),
            frame_generator: String::new(),
            reflex: String::new(),
            dlss_preset: String::new(),
            thread_priorities: String::new(),
            dlss_dll: String::new(),
            xess_dll: String::new(),
            start_taken: String::new(),
            start_keys: Vec::new(),
            cleanup_dir: String::new(),
            radio_on: true,
            radio_volume: crate::radio::VOLUME,
            radio_dj_every: crate::radio::DJ_EVERY,
            radio_key: ".".into(),
            radio_game_radio: false,
            radio_in_menu: false,
            radio_dj_voice: String::new(),
            radio_piper: String::new(),
            radio_voices: String::new(),
            social_on: None,
            social_ask_never: false,
            social_server: String::new(),
            social_stay: false,
            social_sync: Default::default(),
            log_reports: String::new(),
            rt_arc_a: false,
        }
    }
}

impl Config {
    /// The substitute light is never off: a setting from before (off, or weaker than the launcher
    /// offers) is turned back on when read. With ray tracing on it is not passed at all.
    pub fn fix_light(&mut self) {
        self.ambient = crate::plan::light_strength(&self.ambient);
    }
}

/// An entry of the history: when, what kind, a text by its key, and what is put in it.
#[derive(Serialize, Deserialize, Clone, Debug, Default)]
#[serde(default)]
pub struct Entry {
    pub at: String,
    pub kind: String,
    pub key: String,
    pub values: Vec<String>,
}

pub fn now_text() -> String {
    format_time(now_secs(), "%Y-%m-%d %H:%M:%S")
}
pub fn stamp() -> String {
    format_time(now_secs(), "%Y%m%d-%H%M%S")
}
pub fn now_secs() -> i64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0)
}
/// A time as local time, by strftime (the C library's own: it knows the time zone).
pub fn format_time(secs: i64, form: &str) -> String {
    unsafe {
        let t: libc::time_t = secs as libc::time_t;
        let mut tm: libc::tm = std::mem::zeroed();
        if libc::localtime_r(&t, &mut tm).is_null() {
            return String::new();
        }
        let mut buf = [0u8; 64];
        let f = std::ffi::CString::new(form).unwrap_or_default();
        let n = libc::strftime(buf.as_mut_ptr() as *mut libc::c_char, buf.len(), f.as_ptr(), &tm);
        String::from_utf8_lossy(&buf[..n]).into_owned()
    }
}

/// Written whole or not at all: beside its place first, then renamed.
pub fn write_whole(file: &Path, text: &str) -> std::io::Result<()> {
    if let Some(dir) = file.parent() {
        fs::create_dir_all(dir)?;
    }
    let tmp = file.with_extension(format!("tmp-{}", std::process::id()));
    {
        let mut f = fs::File::create(&tmp)?;
        f.write_all(text.as_bytes())?;
        f.sync_all()?;
    }
    fs::rename(&tmp, file)
}

/// A file that cannot be read is moved aside; the name it was moved to.
pub fn move_aside(file: &Path) -> Option<PathBuf> {
    let to = PathBuf::from(format!("{}.broken-{}", file.display(), stamp()));
    fs::rename(file, &to).ok().map(|_| to)
}

pub struct Store {
    pub dir: PathBuf,
    pub broken: Vec<PathBuf>,
}

impl Store {
    pub fn new() -> Store {
        let dir = data_home();
        let _ = fs::create_dir_all(&dir);
        Store { dir, broken: Vec::new() }
    }
    pub fn file(&self, name: &str) -> PathBuf {
        self.dir.join(name)
    }
    pub fn load_config(&mut self) -> Config {
        let f = self.file("launcher.json");
        match fs::read_to_string(&f) {
            Ok(text) if !text.trim().is_empty() => match serde_json::from_str::<Config>(&text) {
                Ok(mut c) => {
                    c.fix_light();
                    c
                }
                Err(_) => {
                    if let Some(to) = move_aside(&f) {
                        self.broken.push(to);
                    }
                    Config::default()
                }
            },
            _ => Config::default(),
        }
    }
    pub fn save_config(&self, c: &Config) -> Result<(), String> {
        let text = serde_json::to_string_pretty(c).map_err(|e| e.to_string())?;
        write_whole(&self.file("launcher.json"), &(text + "\n")).map_err(|e| e.to_string())
    }
    pub fn load_history(&mut self) -> Vec<Entry> {
        let f = self.file("history.json");
        match fs::read_to_string(&f) {
            Ok(text) if !text.trim().is_empty() => match serde_json::from_str::<Vec<Entry>>(&text) {
                Ok(h) => h,
                Err(_) => {
                    if let Some(to) = move_aside(&f) {
                        self.broken.push(to);
                    }
                    Vec::new()
                }
            },
            _ => Vec::new(),
        }
    }
    pub fn save_history(&self, h: &[Entry]) -> Result<(), String> {
        let text = serde_json::to_string_pretty(h).map_err(|e| e.to_string())?;
        write_whole(&self.file("history.json"), &(text + "\n")).map_err(|e| e.to_string())
    }
}

/// A name as a folder's name may have it: [A-Za-z0-9_.-], others as '-'.
pub fn safe_name(s: &str) -> String {
    let mut out: String = s.chars().map(|c| if c.is_ascii_alphanumeric() || "_.-".contains(c) { c } else { '-' }).collect();
    while out.contains("--") {
        out = out.replace("--", "-");
    }
    out.trim_matches('-').to_string()
}

/// The first eight signs of a text's SHA-256.
pub fn mark(s: &str) -> String {
    use sha2::{Digest, Sha256};
    let h = Sha256::digest(s.as_bytes());
    h.iter().take(4).map(|b| format!("{:02x}", b)).collect()
}

pub fn sha256_file(p: &Path) -> std::io::Result<String> {
    use sha2::{Digest, Sha256};
    use std::io::Read;
    let mut f = fs::File::open(p)?;
    let mut h = Sha256::new();
    let mut buf = vec![0u8; 1 << 20];
    loop {
        let n = f.read(&mut buf)?;
        if n == 0 {
            break;
        }
        h.update(&buf[..n]);
    }
    Ok(h.finalize().iter().map(|b| format!("{:02x}", b)).collect())
}

/// Whether `inner` is `outer` or lies in it (both made whole first).
pub fn within(inner: &Path, outer: &Path) -> bool {
    let a = fs::canonicalize(inner).unwrap_or_else(|_| inner.to_path_buf());
    let b = fs::canonicalize(outer).unwrap_or_else(|_| outer.to_path_buf());
    if b.as_os_str().is_empty() {
        return false;
    }
    a.starts_with(&b)
}

/// The files under a folder (count, bytes, newest change in seconds).
pub fn folder_info(dir: &Path) -> (u64, u64, i64) {
    let (mut n, mut bytes, mut last) = (0u64, 0u64, 0i64);
    let mut stack = vec![dir.to_path_buf()];
    while let Some(d) = stack.pop() {
        if let Ok(rd) = fs::read_dir(&d) {
            for e in rd.flatten() {
                let Ok(m) = e.metadata() else { continue };
                if m.is_dir() {
                    stack.push(e.path());
                } else {
                    n += 1;
                    bytes += m.len();
                    if let Ok(t) = m.modified() {
                        if let Ok(d) = t.duration_since(std::time::UNIX_EPOCH) {
                            last = last.max(d.as_secs() as i64);
                        }
                    }
                }
            }
        }
    }
    if n == 0 {
        if let Ok(m) = fs::metadata(dir) {
            if let Ok(t) = m.modified() {
                if let Ok(d) = t.duration_since(std::time::UNIX_EPOCH) {
                    last = d.as_secs() as i64;
                }
            }
        }
    }
    (n, bytes, last)
}

/// Of the data folders a runtime named `app` keeps in the launcher's prefixes
/// (prefixes/<fork>/<runner>[/pfx]/drive_c/users/steamuser/AppData/Local/<app>/data), the one with
/// the newest file in it: where it was played last. None where no such folder holds a file.
pub fn newest_prefix_data(prefixes: &Path, app: &str) -> Option<PathBuf> {
    let mut best: Option<(std::time::SystemTime, PathBuf)> = None;
    for fork in fs::read_dir(prefixes).ok()?.flatten() {
        for runner in ["umu", "proton", "wine"] {
            let mut p = fork.path().join(runner);
            if p.join("pfx").is_dir() {
                p = p.join("pfx");
            }
            let d = p.join("drive_c/users/steamuser/AppData/Local").join(app).join("data");
            if let Some(t) = newest_file_time(&d, 6) {
                if best.as_ref().map(|(b, _)| t > *b).unwrap_or(true) {
                    best = Some((t, d));
                }
            }
        }
    }
    best.map(|(_, d)| d)
}

/// The newest change time of a file in `dir`, `depth` folders down at most.
fn newest_file_time(dir: &Path, depth: u32) -> Option<std::time::SystemTime> {
    let mut newest = None;
    for e in fs::read_dir(dir).ok()?.flatten() {
        let Ok(ft) = e.file_type() else { continue };
        let t = if ft.is_dir() && depth > 0 {
            newest_file_time(&e.path(), depth - 1)
        } else if ft.is_file() {
            e.metadata().and_then(|m| m.modified()).ok()
        } else {
            None
        };
        if t > newest {
            newest = t;
        }
    }
    newest
}

/// A folder copied whole (files and folders); symbolic links are left out.
pub fn copy_tree(from: &Path, to: &Path) -> std::io::Result<u64> {
    fs::create_dir_all(to)?;
    let mut n = 0;
    for e in fs::read_dir(from)? {
        let e = e?;
        let ft = e.file_type()?;
        let dest = to.join(e.file_name());
        if ft.is_dir() {
            n += copy_tree(&e.path(), &dest)?;
        } else if ft.is_file() {
            fs::copy(e.path(), &dest)?;
            n += 1;
        }
    }
    Ok(n)
}

#[cfg(test)]
mod shared_data_tests {
    use super::*;

    #[test]
    fn the_saves_played_last_are_the_ones_taken_over() {
        let t = std::env::temp_dir().join(format!("vl-shared-data-{}", std::process::id()));
        let _ = fs::remove_dir_all(&t);
        let old = t.join("Palmline-2026.12.12.3-1a2b3c4d/proton/pfx/drive_c/users/steamuser/AppData/Local/palmline/data");
        let new = t.join("Palmline-2026.12.12.4-5e6f7a8b/umu/drive_c/users/steamuser/AppData/Local/palmline/data");
        let empty = t.join("Palmline-2026.12.12.5-9c0d1e2f/wine/drive_c/users/steamuser/AppData/Local/palmline/data");
        let other = t.join("larp-0a0b0c0d/wine/drive_c/users/steamuser/AppData/Local/larp/data");
        for d in [&old, &new, &empty, &other] {
            fs::create_dir_all(d).unwrap();
        }
        fs::create_dir_all(old.join("7952987A/user")).unwrap();
        fs::write(old.join("7952987A/user/slot0"), "older").unwrap();
        fs::write(new.join("settings.ini"), "newer").unwrap();
        fs::write(other.join("slot"), "newest, of another name").unwrap();
        let back = std::time::SystemTime::now() - std::time::Duration::from_secs(3600);
        fs::File::options().write(true).open(old.join("7952987A/user/slot0")).unwrap().set_modified(back).unwrap();
        assert_eq!(newest_prefix_data(&t, "palmline"), Some(new.clone()));
        fs::File::options().write(true).open(new.join("settings.ini")).unwrap().set_modified(back - std::time::Duration::from_secs(60)).unwrap();
        assert_eq!(newest_prefix_data(&t, "palmline"), Some(old.clone()));
        assert_eq!(newest_prefix_data(&t, "victory"), None);
        assert_eq!(newest_prefix_data(&t.join("none"), "palmline"), None);
        let _ = fs::remove_dir_all(&t);
    }
}

#[cfg(test)]
mod fork_update_tests {
    use super::*;
    use std::cmp::Ordering;

    fn rel(release: &str, newer: &str) -> Fork {
        Fork { release: release.into(), newer: newer.into(), ..Default::default() }
    }

    #[test]
    fn versions_are_compared_by_their_numbers() {
        assert_eq!(compare_versions("v1.2.3", "1.2"), Some(Ordering::Greater));
        assert_eq!(compare_versions("1.10.0", "1.9.9"), Some(Ordering::Greater));
        assert_eq!(compare_versions("2026.12.22", "2026.12.6.2"), Some(Ordering::Greater));
        assert_eq!(compare_versions("v1.5", "1.5.0"), Some(Ordering::Equal));
        assert_eq!(compare_versions("v2.0.0-beta", "v1.9"), Some(Ordering::Greater));
        assert_eq!(compare_versions("nightly", "v1.0"), None);
        assert_eq!(version_numbers("7"), None);
    }

    #[test]
    fn what_is_known_of_a_newer_version() {
        let u = fork_update(Some(&rel("v1.4.0", "v1.5.0")), None).unwrap();
        assert_eq!((u.kind, u.from.as_str(), u.to.as_str()), ("release", "v1.4.0", "v1.5.0"));
        // (Nothing newer known, the same, or a lower number than the one here: nothing.)
        assert!(fork_update(Some(&rel("v1.4.0", "")), None).is_none());
        assert!(fork_update(Some(&rel("v1.4.0", "v1.4.0")), None).is_none());
        assert!(fork_update(Some(&rel("v1.6.0-rc1", "v1.5.0")), None).is_none());
        assert!(fork_update(Some(&rel("", "v1.5.0")), None).is_none());
        // (Tags without numbers that differ: the host's latest counts as newer.)
        assert_eq!(fork_update(Some(&rel("nightly-a", "nightly-b")), None).map(|u| u.kind), Some("release"));
        // (A folder of one's own, one that can no longer be downloaded: nothing.)
        let mut own = rel("v1.4.0", "v1.5.0");
        own.local = true;
        assert!(fork_update(Some(&own), None).is_none());
        let mut gone = rel("v1.4.0", "v1.5.0");
        gone.gone = "takedown".into();
        assert!(fork_update(Some(&gone), None).is_none());
        // (A Palmline package: only a newer one found by its look.)
        let p = fork_update(None, Some(("2026.12.06", "2026.12.07"))).unwrap();
        assert_eq!((p.kind, p.from.as_str(), p.to.as_str()), ("package", "2026.12.06", "2026.12.07"));
        assert!(fork_update(None, Some(("2026.12.07", "2026.12.07"))).is_none());
        assert!(fork_update(None, Some(("2026.12.07", ""))).is_none());
        assert!(fork_update(None, None).is_none());
        // (A release known goes before the package.)
        assert_eq!(fork_update(Some(&rel("v1.4.0", "v1.5.0")), Some(("2026.12.06", "2026.12.07"))).map(|u| u.kind), Some("release"));
        assert_eq!(fork_update(Some(&rel("v1.4.0", "")), Some(("2026.12.06", "2026.12.07"))).map(|u| u.kind), Some("package"));
    }

    #[test]
    fn whether_it_is_asked() {
        let u = fork_update(Some(&rel("v1.4.0", "v1.5.0")), None);
        assert!(ask_update(u.as_ref(), true, ""));
        assert!(!ask_update(u.as_ref(), false, ""));
        assert!(!ask_update(u.as_ref(), true, "v1.5.0"));
        let newer = fork_update(Some(&rel("v1.4.0", "v1.6.0")), None);
        assert!(ask_update(newer.as_ref(), true, "v1.5.0"));
        assert!(!ask_update(None, true, ""));
    }

    #[test]
    fn the_settings_of_before_ask() {
        let c: Config = serde_json::from_str("{}").unwrap();
        assert!(c.fork_update_ask);
        let c: Config = serde_json::from_str(r#"{"forkUpdateAsk": false, "forks": {"o/r": {"release": "v1", "newer": "v2", "updateSkipped": "v2"}}}"#).unwrap();
        assert!(!c.fork_update_ask);
        assert_eq!(c.forks["o/r"].update_skipped, "v2");
    }
}
