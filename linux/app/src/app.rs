// The window: its state, what its buttons do, and its frame (the backdrop, the title, the tabs,
// the two buttons of its own at the top right, the summary and the start line at the bottom).
// The tabs themselves are drawn in tabs.rs.

use crate::look::{self, c, fade, Look, H, W};
use crate::net;
use crate::pc;
use crate::plan::{self, Program};
use crate::saves;
use crate::scripts;
use crate::session::{self, Session};
use crate::store::{self, Config, Entry, Fork, Store};
use crate::texts;
use eframe::egui::{self, pos2, vec2, Align2, Color32, Rect, Ui, ViewportCommand};
use std::path::{Path, PathBuf};
use std::sync::mpsc::{channel, Receiver};
use std::time::{Duration, Instant};

pub const LAUNCHER_VERSION: &str = "1.10.5";
pub const SELF_REPO: &str = "DismalWraps/VIctory-Launcher";

/// The parts of PLAY, each a tab of its own: playing itself first, then the settings by kind.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Sub {
    Play,
    Picture,
    /// (Performance, ray tracing and light, session and display: one part.)
    Performance,
    Controls,
    /// The car radio of a Palmline runtime (radio_ui.rs).
    Radio,
    Preparation,
    Advanced,
}
pub const SUBS: &[(Sub, &str, &str)] = &[
    (Sub::Play, "subPlay", "play"),
    (Sub::Picture, "subPicture", "picture"),
    (Sub::Performance, "subPerformance", "settings"),
    (Sub::Controls, "subControls", "controls"),
    (Sub::Radio, "subRadio", "radio"),
    (Sub::Preparation, "subPreparation", "preparation"),
    (Sub::Advanced, "subAdvanced", "advanced"),
];

/// A step of the preparation: the program's command (shaders, warm) and its own arguments, and
/// whether it is done again where its mark says it was done.
#[derive(Clone, Debug, PartialEq)]
pub struct PrepStep {
    pub verb: String,
    pub args: Vec<String>,
    pub again: bool,
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Tab {
    Guide,
    Play,
    Forks,
    Saves,
    Mods,
    Social,
    Pc,
    History,
}

/// The signs of the sidebar's tabs: the Windows launcher's paths, in a box of 24 (a flag, a
/// triangle, a branch, a folder, a box, a screen, a clock, two heads).
pub const NAV_ICONS: [&str; 8] = [
    "M5,21 V4 M5,4.5 H17 L14.5,8.5 L17,12.5 H5",
    "M8,5 L19,12 L8,19 Z",
    "M7,3 V21 M7,15 C7,10 17,12.5 17,7 M17,3 V7",
    "M4,6 H10 L12,8 H20 V19 H4 Z",
    "M12,3 L20,7.5 V16.5 L12,21 L4,16.5 V7.5 Z M4,7.5 L12,12 L20,7.5 M12,12 V21",
    "M3,5 H21 V16 H3 Z M9,20 H15 M12,16 V20",
    "M12,3 A9,9 0 1 1 3,12 M3,12 A9,9 0 0 1 12,3 M12,7.5 V12 L15.5,14",
    "M9,4 A3.5,3.5 0 1 1 5.5,7.5 M5.5,7.5 A3.5,3.5 0 0 1 9,4 M3,20 C3,14.5 15,14.5 15,20 M16,4.5 A3,3 0 0 1 16,10.5 M17.5,14 C19.5,14.5 21,16.5 21,19.5",
];
/// The tabs in the sidebar's order: the tab, its name's key, its name for --poke, its sign.
pub const TABS: [(Tab, &str, &str, &str); 8] = [
    (Tab::Guide, "tabGuide", "guide", NAV_ICONS[0]),
    (Tab::Play, "tabPlay", "play", NAV_ICONS[1]),
    (Tab::Forks, "tabForks", "forks", NAV_ICONS[2]),
    (Tab::Saves, "tabSaves", "saves", NAV_ICONS[3]),
    (Tab::Mods, "tabMods", "mods", NAV_ICONS[4]),
    (Tab::Social, "tabSocial", "social", NAV_ICONS[7]),
    (Tab::Pc,"tabPc", "pc", NAV_ICONS[5]),
    (Tab::History, "tabHistory", "history", NAV_ICONS[6]),
];

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Pick {
    Game,
    Fork,
    InstallDir,
    ImportZip,
    /// A folder of saves (another launcher's data folder, its title's folder, `saves`, ...).
    ImportDir,
    ExportZip,
    /// A folder with the player's own nvngx_dlss.dll.
    DlssDir,
    /// A mod's zip (or a single .dll/.asi) to install, and a mod's folder.
    ModZip,
    ModDir,
    /// The owner's own background picture.
    Background,
    /// The folder the clean-up moves the game folder's extra files to.
    CleanDir,
    /// The spoken DJ's folders of Piper and of its voices (PLAY › Radio).
    RadioPiper,
    RadioVoices,
}

/// The window's own folder browser (no dialog of the desktop's is needed).
pub struct Browser {
    pub purpose: Pick,
    pub dir: PathBuf,
    pub typed: String,
    pub entries: Vec<(String, bool)>,
    pub files: bool,
}

pub enum Ask {
    DeleteSave(String),
    Restore(usize),
    EndOwn,
    Install(String),
    RemoveFork(String),
    /// Before a start without Microsoft's d3dcompiler_47.dll beside a program that uses it.
    D3dc,
    /// Before the fork's preparation (`then_start`: the start follows it).
    Prepare(bool),
    /// Before a first start of a build that is not prepared.
    PrepareFirst,
    /// A copy of the game found: the copies, and which is asked about.
    FindGame(Vec<PathBuf>, usize),
    /// Before the clean-up deletes for good (its plan waits in `clean_pending`).
    CleanSure,
    /// Before a cache is cleared.
    CacheClear(crate::caches::Clear),
    /// Before DLSS or XeSS is fetched from its maker (the kinds, by their ids).
    DllGet(Vec<&'static str>),
    /// Before Piper or the spoken DJ's voices are fetched (the kinds, by their ids: piper, de, en).
    VoiceGet(Vec<&'static str>),
    /// Before what was fetched for the spoken DJ is removed.
    VoiceRemove,
    /// Whether the logs may be sent after each session (asked once; closed unanswered: no).
    LogReports,
    /// Whether performance values may be shared anonymously (asked once, after the log reports'
    /// question where both are due; closed unanswered: no).
    PerfShare,
    /// Before a start on a processor without AVX2 (asked once a fork).
    Avx2,
    /// Before a start with a game executable that is not the one of a supported version: the
    /// file's name, its id (gamefolder::check_build), the version and the executable supported.
    GameBuild { file: String, id: String, version: String, supported: String },
    /// Before a start where a newer version of the fork in use is known (store::fork_update): the
    /// fork's key and name, and what is known.
    ForkUpdate { key: String, name: String, update: store::Update },
    /// Before a suggestion of a message about a report is taken (its key, replies.rs).
    ReplyAction(String),
    /// The folder given as the game's is not (gamefolder::check_folder): what was found, what is
    /// expected (and, where it was just chosen, that it is not taken), and whether the file itself
    /// is not the game (a runtime's or a launcher's program, or a file of their folders: its title
    /// says so). "Choose another folder" opens the choice of the game; there is no "start anyway".
    GameFolder(String, bool),
    /// Before a start where no MicrosoftGame.config lies beside the file chosen as the game: the
    /// file's name and its id ("<path>|<size>|<time>"), kept where "Start anyway" is said for it.
    GameConfig { file: String, id: String },
    /// The game's files that are not right, before a start, after a session that ended on such a
    /// file or at the end of the full check (or that they look right): gamefiles_ui.rs.
    GameFiles(crate::gamefiles_ui::FilesAsk),
}

pub enum Msg {
    Scanned(Program),
    Checked(Vec<String>),
    Protons(Vec<(String, String)>),
    Facts(pc::Facts),
    /// A fork's latest release (none: why, as a key of the texts and what goes into it).
    Release(String, Result<Option<net::Release>, String>, (String, Vec<String>)),
    Progress(u64, u64),
    Installed(String, Result<(String, net::Release, String, String), String>),
    SelfTag(Result<String, String>),
    /// The plan of "Set up the environment", or why there is none.
    SetupPlan(Result<Vec<crate::setup::Step>, String>),
    /// What the setup did: files in the data folder, reverts of the system, how many were removed.
    SetupUndo(Vec<String>, Vec<String>, Option<usize>),
    /// The card maker's defaults, as victory-proton offers them for that maker.
    Defaults(String, Vec<CardDefault>),
    /// What a program said of its commands (its file, its answer; None where it gave none).
    Help(String, Option<plan::Help>),
    /// The Palmline package's manifest, as read from its update address.
    UpdateSeen(Result<crate::update::Manifest, String>),
    /// The update put in place (the folder of the version before), or why not.
    Updated(Result<PathBuf, String>),
    /// The program's list of controls (its file; None where it gave none).
    Controls(String, Option<crate::controls::List>),
    /// nvngx_dlss.dll as found in the Steam libraries.
    /// The copies of nvngx_dlss.dll and of libxess.dll found in the Steam libraries.
    DlssFound(Vec<PathBuf>, Vec<PathBuf>),
    /// DLSS or XeSS as fetched from its maker: each kind's id and what came of it.
    DllGot(Vec<(&'static str, Result<(), String>)>),
    /// Piper and the voices as fetched (crate::voiceget): the kinds, the folder, what came of it.
    VoiceGot(Vec<&'static str>, PathBuf, Result<(), String>),
    /// The mods of the package (its program's file; what was read).
    ModsList(String, crate::mods::Listing),
    /// The plan of an install, or why there is none (and whether the check was the launcher's own).
    ModsPlan(Result<crate::mods::Plan, crate::mods::Why>, bool),
    /// Whether the program (its file) starts mods of the BBC mod ABI (visf.rs).
    VisfAbi(String, bool),
    /// VISF fetched and installed, or why not.
    VisfDone(Result<crate::visf::Installed, String>),
    /// PortWatch's two lists (Lab builds, tracker) as fetched.
    Lab(Result<String, String>, Result<String, String>),
    /// The copies of the game found.
    GameCopies(crate::gamefolder::Found),
    /// The caches measured, and a clearing done.
    Caches(crate::caches::Measure),
    CachesCleared(crate::caches::Cleared),
    /// Log reports: packed, sent, deleted; the logs packed by hand.
    Reports(crate::reports_ui::Event),
    /// Palmline's recommended settings: what they depend on, whether it was told to write, its lines.
    Recommend(String, bool, Vec<String>),
}

/// Two actions (or two of the game's pad buttons) want the same binding: which, its side and
/// slot, the binding, and where it is already (with the slot there).
pub struct Clash {
    pub id: String,
    pub side: crate::controls::Side,
    pub slot: usize,
    pub value: String,
    pub others: Vec<(String, usize)>,
}

/// A variable victory-proton sets (or offers) for a card maker's driver, with its reason.
#[derive(Clone, Debug, Default)]
pub struct CardDefault {
    pub id: String,
    pub var: String,
    pub value: String,
    pub on: bool,
    /// (Shown under the chips; the check says it with every start too.)
    pub why: String,
}

pub struct App {
    /// The Mods tab, and PortWatch's lists on the Forks tab.
    pub mods: crate::mods_ui::ModsView,
    pub lab: crate::lab::Lab,
    /// The Palmline package's update: the manifest seen (or why none), and whether one runs.
    pub upd_seen: Option<Result<crate::update::Manifest, String>>,
    pub upd_busy: bool,
    /// CONTROLS: the actions (the program's list, else the stand-in until it gives one), the
    /// program it came from, the bindings, the view (0 keyboard and mouse, 1 PlayStation, 2
    /// Xbox), a capture under way and a clash to settle.
    pub ctl_list: crate::controls::List,
    pub ctl_from: String,
    pub ctl_asked: Vec<String>,
    pub ctl_busy: bool,
    pub ctl_bind: crate::controls::Bindings,
    pub ctl_view: u8,
    pub ctl_capture: Option<crate::controls::Capture>,
    pub ctl_clash: Option<Clash>,
    /// The file of the bindings as last written or read (size, time).
    pub ctl_seen: Option<(u64, Option<std::time::SystemTime>)>,
    /// nvngx_dlss.dll as found in the Steam libraries (None: not looked yet), and a search under way.
    pub dlss_found: Option<Vec<PathBuf>>,
    pub xess_found: Option<Vec<PathBuf>>,
    pub dlss_busy: bool,
    /// DLSS or XeSS being fetched from its maker (crate::dllget).
    pub dll_busy: bool,
    /// Piper or the spoken DJ's voices being fetched (crate::voiceget).
    pub voice_busy: bool,
    /// What the game changed was looked at once the window had its cards.
    taken_at_open: bool,
    /// Whether there were settings to read at the start (rt_arc_a).
    had_cfg: bool,
    /// The package's save after the prologue, as looked for for the program in use (its file).
    pub prologue_tpl: Option<(String, Option<saves::Template>)>,
    pub lang: String,
    pub store: Store,
    pub cfg: Config,
    pub history: Vec<Entry>,
    pub tab: Tab,
    pub look: Look,
    _glow: egui::TextureHandle,
    backdrop: Option<egui::TextureHandle>,
    /// The shades over the header card's picture (left to right), as textures.
    hero_shade: egui::TextureHandle,
    photo_shade: egui::TextureHandle,
    pub prog: Option<Program>,
    pub fork_key: String,
    pub lines: Vec<String>,
    pub session: Option<Session>,
    pub checks: Vec<String>,
    pub checking: bool,
    pub ready_open: bool,
    pub protons: Vec<(String, String)>,
    pub facts: Option<pc::Facts>,
    pub facts_busy: bool,
    pub add_text: String,
    pub fork_pick: String,
    pub releases: std::collections::BTreeMap<String, Option<net::Release>>,
    /// The fork whose release is looked for after "Get the update": its download question
    /// follows the look (get_update).
    pub update_after_look: String,
    pub net_busy: String,
    pub progress: Option<(u64, u64)>,
    pub save_pick: Option<String>,
    pub rename_text: String,
    pub renaming: bool,
    pub backup_pick: Option<usize>,
    pub ask: Option<Ask>,
    pub browser: Option<Browser>,
    pub screen: String,
    pub self_tag: String,
    pub(crate) tx: std::sync::mpsc::Sender<Msg>,
    rx: Receiver<Msg>,
    /// "Set up the environment", while it is open.
    pub setup: Option<crate::setup::View>,
    /// The card maker's defaults (for the maker named first).
    pub card_defaults: (String, Vec<CardDefault>),
    shot: Option<(PathBuf, u32)>,
    pokes: Vec<(String, String)>,
    sized: bool,
    last_fps: f64,
    /// The list of what the fork's start scripts set is open.
    pub scripts_open: bool,
    /// The decisions of the scripts for a card that were said already (fork, card, switch).
    decided: Vec<String>,
    sample_cards: bool,
    /// The part of PLAY shown.
    pub sub: Sub,
    /// The steps of the preparation still to come after the one that runs, and whether the
    /// title starts once they are done.
    pub prep_queue: Vec<PrepStep>,
    pub prep_then_start: bool,
    /// The program is being asked for its commands; programs that gave no answer (not asked
    /// again until the window is opened anew).
    pub help_busy: bool,
    pub help_failed: Vec<String>,
    /// The newest save slot of each save profile, as last read (by fork and profile).
    pub slots: std::cell::RefCell<std::collections::BTreeMap<String, (Instant, Option<saves::Slot>)>>,
    /// The search: the box while open, whether the quiet parts are to be drawn for it, what each
    /// place drew, and a hit to go to once they are (--poke find=).
    pub find: Option<crate::find::FindView>,
    pub find_due: bool,
    pub find_seen: Vec<(crate::find::Place, Vec<look::Seen>)>,
    pub find_go_pending: Option<String>,
    /// The window's clock (seconds), as of this frame.
    pub now_time: f64,
    /// The game being looked for.
    pub finding_game: bool,
    /// The clean-up: its question, its work under way, and its plan before "delete for good".
    pub clean: Option<crate::extras_ui::CleanAsk>,
    pub clean_job: Option<std::sync::Arc<crate::gamefolder::CleanJob>>,
    pub clean_pending: Option<crate::gamefolder::CleanPlan>,
    /// The checks of the game's files (gamefiles_ui.rs): one under way, the game folder whose
    /// samples were checked for the start under way, and the one "Start anyway" was said for.
    pub files_run: Option<crate::gamefiles_ui::FilesRun>,
    pub files_passed: String,
    pub files_anyway: String,
    /// The caches as last measured; a measure or a clearing under way (and which).
    pub caches: Option<crate::caches::Measure>,
    pub caches_busy: bool,
    pub caches_clearing: bool,
    /// The owner's own background picture, and whether it is to be read again.
    pub photo: Option<egui::TextureHandle>,
    pub photo_due: bool,
    /// The next start without mods (PALMLINE_NO_MODS=1 for one start; not kept).
    pub mods_once: bool,
    /// PLAY › Radio: the stations as last counted, the name typed, what the last button said.
    pub radio: crate::radio_ui::RadioView,
    /// The session whose summary is open over the window (its place in the history).
    pub summary_of: Option<usize>,
    /// How high the summary's content was the frame before.
    pub summary_h: f32,
    /// The PC check is to be scrolled to its end (--poke rtcache=end); a picture to show as the
    /// owner's own for pictures (--poke bg=).
    pub pc_to_end: bool,
    pub photo_poke: Option<PathBuf>,
    /// SOCIAL: Palmline Social (social_ui.rs).
    pub social: crate::social_ui::SocialView,
    /// Log reports (reports_ui.rs).
    pub reports: crate::reports_ui::ReportsView,
    /// Palmline's recommended settings on the PC check (recommend.rs).
    pub rec: crate::recommend::RecView,
}

pub struct Options {
    pub shot: Option<PathBuf>,
    pub poke: String,
}

impl App {
    pub fn new(cc: &eframe::CreationContext, opts: Options) -> App {
        look::fonts(&cc.egui_ctx);
        let mut style = (*cc.egui_ctx.style()).clone();
        style.visuals = egui::Visuals::dark();
        style.visuals.selection.bg_fill = c("#fd8ab4").gamma_multiply(0.6);
        style.visuals.extreme_bg_color = c("#1a1121");
        style.visuals.panel_fill = c("#150d1c");
        style.visuals.widgets.noninteractive.fg_stroke.color = c(look::FG);
        style.visuals.text_cursor.stroke.color = c("#fd8ab4");
        style.spacing.scroll.bar_width = 8.0;
        cc.egui_ctx.set_style(style);
        let (look, glow) = Look::new(&cc.egui_ctx);
        let backdrop = image::load_from_memory(include_bytes!("../../assets/backdrop.png")).ok().map(|img| {
            let rgba = img.to_rgba8();
            let size = [rgba.width() as usize, rgba.height() as usize];
            cc.egui_ctx.load_texture("backdrop", egui::ColorImage::from_rgba_unmultiplied(size, rgba.as_raw()), egui::TextureOptions::LINEAR)
        });
        let mut st = Store::new();
        let had_cfg = st.file("launcher.json").exists();
        let cfg = st.load_config();
        let history = st.load_history();
        let lang = if cfg.language == "de" || cfg.language == "en" {
            cfg.language.clone()
        } else if std::env::var("LC_ALL").or_else(|_| std::env::var("LC_MESSAGES")).or_else(|_| std::env::var("LANG")).unwrap_or_default().starts_with("de") {
            "de".into()
        } else {
            "en".into()
        };
        let (tx, rx) = channel();
        let mut app = App {
            mods: Default::default(),
            lab: Default::default(),
            lang,
            store: st,
            cfg,
            history,
            tab: Tab::Play,
            look,
            _glow: glow,
            backdrop,
            hero_shade: look::gradient(&cc.egui_ctx, "hero-shade", (0x12, 0x0a, 0x16), &[(0.0, 0xe0), (0.38, 0x80), (0.62, 0x00), (1.0, 0x00)]),
            photo_shade: look::gradient(&cc.egui_ctx, "photo-shade", (0x12, 0x0a, 0x16), &[(0.0, 0xb0), (0.3, 0x50), (0.55, 0x00), (1.0, 0x00)]),
            prog: None,
            fork_key: String::new(),
            lines: Vec::new(),
            session: None,
            checks: Vec::new(),
            checking: false,
            ready_open: false,
            protons: Vec::new(),
            facts: None,
            facts_busy: false,
            add_text: String::new(),
            fork_pick: String::new(),
            releases: Default::default(),
            update_after_look: String::new(),
            net_busy: String::new(),
            progress: None,
            save_pick: None,
            rename_text: String::new(),
            renaming: false,
            backup_pick: None,
            ask: None,
            browser: None,
            screen: "2560x1440".into(),
            self_tag: String::new(),
            tx,
            rx,
            setup: None,
            card_defaults: (String::new(), Vec::new()),
            shot: opts.shot.map(|p| (p, 0)),
            pokes: Vec::new(),
            sized: false,
            last_fps: 0.0,
            scripts_open: false,
            decided: Vec::new(),
            sample_cards: false,
            sub: Sub::Play,
            prep_queue: Vec::new(),
            prep_then_start: false,
            help_busy: false,
            help_failed: Vec::new(),
            slots: Default::default(),
            upd_seen: None,
            upd_busy: false,
            ctl_list: crate::controls::stand_in(),
            ctl_from: String::new(),
            ctl_asked: Vec::new(),
            ctl_busy: false,
            ctl_bind: Default::default(),
            ctl_view: 0,
            ctl_capture: None,
            ctl_clash: None,
            ctl_seen: None,
            dlss_found: None,
            xess_found: None,
            dlss_busy: false,
            dll_busy: false,
            voice_busy: false,
            taken_at_open: false,
            had_cfg,
            prologue_tpl: None,
            find: None,
            find_due: false,
            find_seen: Vec::new(),
            find_go_pending: None,
            now_time: 0.0,
            finding_game: false,
            clean: None,
            clean_job: None,
            clean_pending: None,
            files_run: None,
            files_passed: String::new(),
            files_anyway: String::new(),
            caches: None,
            caches_busy: false,
            caches_clearing: false,
            photo: None,
            photo_due: true,
            mods_once: false,
            radio: Default::default(),
            summary_of: None,
            summary_h: 640.0,
            pc_to_end: false,
            photo_poke: None,
            social: Default::default(),
            reports: Default::default(),
            rec: Default::default(),
        };
        app.ctl_bind = crate::controls::load(&app.controls_dir().join("bindings.json"));
        for b in app.store.broken.clone() {
            app.say(&app.tf("savedBroken", &[&b.display().to_string()]));
        }
        app.pokes = opts.poke.split(',').filter_map(|p| p.split_once('=').map(|(a, b)| (a.trim().to_string(), b.trim().to_string()))).collect();
        // (Palmline Launcher takes the Palmline it came with: palmline.exe beside the AppImage,
        // unless another folder with Palmline is chosen.)
        if store::palmline_edition() {
            let chosen = plan::find_program(Path::new(app.cfg.runtime.trim()));
            if chosen.is_none() {
                if let Some(dir) = package_dir().filter(|d| plan::find_program(d).is_some()) {
                    app.cfg.runtime = dir.display().to_string();
                }
            }
        }
        if app.cfg.exe.is_empty() || app.cfg.runtime.is_empty() {
            app.tab = Tab::Guide;
        }
        app.set_runtime(&app.cfg.runtime.clone());
        app.list_protons();
        // (The cards: which one the scripts go by and which the game can be given.)
        app.gather_facts();
        // (The caches, for "Ready to play" and the PC check.)
        app.measure_caches();
        if app.cfg.update_check && app.shot.is_none() && !store::palmline_edition() {
            app.check_self();
        }
        app
    }

    // ---- Texts ----
    pub fn t(&self, key: &str) -> String {
        texts::t(&self.lang, key).to_string()
    }
    pub fn tf(&self, key: &str, values: &[&str]) -> String {
        let mut s = self.t(key);
        for (i, v) in values.iter().enumerate() {
            s = s.replace(&format!("{{{}}}", i), v);
        }
        s
    }
    pub fn say(&mut self, line: &str) {
        for l in line.lines() {
            self.lines.push(l.to_string());
        }
        let n = self.lines.len();
        if n > 600 {
            self.lines.drain(..n - 600);
        }
    }

    // ---- What is kept ----
    pub fn save_cfg(&mut self) {
        if self.shot.is_some() {
            return;
        }
        self.cfg.language = self.lang.clone();
        if let Err(e) = self.store.save_config(&self.cfg) {
            let line = self.tf("saveFailed", &[&self.store.file("launcher.json").display().to_string(), &e]);
            self.say(&line);
        }
    }
    pub fn add_history(&mut self, kind: &str, key: &str, values: Vec<String>) {
        self.history.push(Entry { at: store::now_text(), kind: kind.into(), key: key.into(), values });
        if self.history.len() > 400 {
            let n = self.history.len() - 400;
            self.history.drain(..n);
        }
        if self.shot.is_none() {
            if let Err(e) = self.store.save_history(&self.history) {
                let line = self.tf("historyFailed", &[&self.store.file("history.json").display().to_string(), &e]);
                self.say(&line);
            }
        }
    }
    pub fn saves_dir(&self) -> PathBuf {
        self.store.dir.join("saves")
    }
    pub fn backups_dir(&self) -> PathBuf {
        self.store.dir.join("save-backups")
    }
    pub fn install_dir(&self) -> PathBuf {
        if self.cfg.install_dir.trim().is_empty() {
            self.store.dir.join("forks")
        } else {
            PathBuf::from(self.cfg.install_dir.trim())
        }
    }

    // ---- The fork in use ----
    /// The key of the fork whose folder `root` is: a fork on the list, else one of the owner's own.
    pub fn fork_of(&mut self, root: &Path) -> String {
        let r = root.to_string_lossy().to_string();
        for (k, f) in &self.cfg.forks {
            let d = f.dir.trim_end_matches('/');
            if !d.is_empty() && (r == d || r.starts_with(&format!("{}/", d))) {
                return k.clone();
            }
        }
        let key = format!("local:{}", r);
        self.cfg.forks.insert(key.clone(), Fork { name: root.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default(), dir: r, local: true, ..Default::default() });
        key
    }
    /// The fork's key as a folder's name: owner-name for one of GitHub, name-<mark> for a folder
    /// of one's own (as the Windows launcher names its controls file and backups).
    pub fn key_name(&self, key: &str) -> String {
        let f = self.cfg.forks.get(key);
        if key.starts_with("local:") || f.map(|f| f.local).unwrap_or(false) {
            let name = f.map(|f| f.name.clone()).filter(|n| !n.is_empty()).unwrap_or_else(|| "fork".into());
            format!("{}-{}", store::safe_name(&name), store::mark(key))
        } else {
            store::safe_name(key)
        }
    }
    pub fn fork(&self) -> Option<&Fork> {
        self.cfg.forks.get(&self.fork_key)
    }
    pub fn set_runtime(&mut self, folder: &str) {
        self.prog = None;
        self.fork_key.clear();
        let f = folder.trim();
        if f.is_empty() {
            return;
        }
        let Some(file) = plan::find_program(Path::new(f)) else {
            // (Source or a tool without a program: said once, as the Windows launcher does.)
            if let Some(kind) = crate::lab::research_kind(Path::new(f)) {
                let l = self.tf("startResearch", &[f, kind]);
                self.say(&l);
            }
            return;
        };
        let root = plan::root_of(&file);
        self.fork_key = self.fork_of(&root);
        // (What the program has is read beside the window: it can be large.)
        let tx = self.tx.clone();
        let scan = file.clone();
        std::thread::spawn(move || {
            let _ = tx.send(Msg::Scanned(plan::scan(&scan)));
        });
        self.prog = Some(Program { file: file.clone(), root, ..Default::default() });
    }
    pub fn use_fork(&mut self, key: &str) {
        if let Some(f) = self.cfg.forks.get(key) {
            self.cfg.runtime = f.dir.clone();
            let d = f.dir.clone();
            self.set_runtime(&d);
            self.save_cfg();
            let name = self.fork().map(|f| f.name.clone()).unwrap_or_default();
            self.add_history("fork", "hForkUse", vec![name]);
        }
    }

    // ---- The game ----
    pub fn game_dir(&self) -> Option<PathBuf> {
        let p = PathBuf::from(self.cfg.exe.trim());
        if p.is_file() {
            p.parent().map(|x| x.to_path_buf())
        } else if p.is_dir() {
            Some(p)
        } else {
            None
        }
    }
    /// What MicrosoftGame.config beside the game says: id, name, version.
    pub fn game_title(&self) -> (String, String, String) {
        let Some(c) = self.game_dir().and_then(|d| crate::gamefolder::read_config(&d)) else { return Default::default() };
        (c.id, c.name, c.version)
    }

    // ---- The save in use ----
    pub fn save_data(&self, name: &str) -> PathBuf {
        saves::shape(&self.saves_dir().join(name)).data
    }

    // ---- The start ----
    pub fn start_args(&self) -> Vec<String> {
        let mut a: Vec<String> = Vec::new();
        let Some(p) = &self.prog else { return a };
        a.push("--program".into());
        a.push(p.file.display().to_string());
        a.push("--game".into());
        a.push(self.cfg.exe.trim().to_string());
        a.push("--fork".into());
        a.push(self.key_name(&self.fork_key));
        a.push("--profile".into());
        a.push(if self.cfg.profile == "s" { "s" } else { "x" }.into());
        a.push("--lang".into());
        a.push(self.lang.clone());
        if !self.cfg.save.is_empty() {
            a.push("--data".into());
            a.push(self.save_data(&self.cfg.save).display().to_string());
        } else if let Some(d) = self.shared_data() {
            let _ = std::fs::create_dir_all(&d);
            a.push("--data".into());
            a.push(d.display().to_string());
        }
        // (A runtime of a name of its own gets its folders by that name alone: not a mod menu's
        // RAXU_MENU_DATA_DIR, which the runtime points into its own data folder.)
        let others: Vec<String> = if p.kin.is_empty() { p.folder_names.iter().filter(|n| *n != "VICTORY").cloned().collect() } else { vec![p.kin.clone()] };
        if !others.is_empty() {
            a.push("--names".into());
            a.push(others.join(","));
        }
        let controls = self.store.dir.join("controls").join(format!("{}.txt", self.key_name(&self.fork_key)));
        if controls.is_file() && !p.controls_names.is_empty() {
            a.push("--controls".into());
            a.push(controls.display().to_string());
        }
        if !self.cfg.proton.is_empty() {
            a.push("--proton".into());
            a.push(self.cfg.proton.clone());
        }
        let f = self.fork().cloned().unwrap_or_default();
        if f.verb == "play" || f.verb == "run" {
            a.push("--verb".into());
            a.push(f.verb.clone());
        }
        let own = self.own_settings(p, &f);
        // (What the fork's start scripts set, read out of them; the launcher's own settings
        // have the last word.)
        if let Some(r) = self.script_read() {
            a.push("--scripts".into());
            a.push(r.scripts.join(", "));
            for (k, v) in r.settings() {
                if !own.iter().any(|(o, _)| o == &k) {
                    a.push("--script-set".into());
                    a.push(format!("{}={}", k, v));
                }
            }
        }
        // (The card maker's defaults: the maker, and what the player turned on or off.)
        let kind = self.card_in_use().map(|c| c.kind().to_string()).unwrap_or_default();
        if !kind.is_empty() {
            a.push("--card-kind".into());
            a.push(kind.clone());
        }
        let loaded = self.card_defaults.0 == kind;
        for (id, on) in &self.cfg.card_defaults {
            let same = loaded && self.card_defaults.1.iter().any(|d| &d.id == id && d.on == *on);
            if !same && (!loaded || self.card_defaults.1.iter().any(|d| &d.id == id)) {
                a.push("--default".into());
                a.push(format!("{}={}", id, if *on { "on" } else { "off" }));
            }
        }
        // (The X server's screensaver and DPMS off while the game runs: only where ticked.)
        if self.cfg.screen_awake_xset {
            a.push("--keep-awake-xset".into());
        }
        // (Started without AVX2 where the player said so: the runtimes' switch past their check
        // of the processor, by the upstream's name, Palmline's, larp's and the program's own.)
        if f.cpu_anyway && crate::pc::has_avx2() == Some(false) {
            let mut names: Vec<String> = vec!["VICTORY".into(), "PALMLINE".into(), "LARP".into()];
            if !p.kin.is_empty() && !names.contains(&p.kin) {
                names.push(p.kin.clone());
            }
            for n in names {
                a.push("--env".into());
                a.push(format!("{}_SKIP_CPU_CHECK=1", n));
            }
        }
        // (The card the game is to take, where one is chosen.)
        if !self.cfg.card.is_empty() {
            if let Some(c) = self.facts.as_ref().and_then(|x| x.cards.iter().find(|c| c.slot == self.cfg.card)) {
                for (k, v) in pc::card_env(c) {
                    a.push("--env".into());
                    a.push(format!("{}={}", k, v));
                }
            }
        }
        for (k, v) in own {
            a.push("--set".into());
            a.push(format!("{}={}", k, v));
        }
        // (The options of the program's own command: Palmline's budgets and language; then what
        // is typed for the fork.)
        let mut after = plan::program_options(&self.cfg, Some(p));
        after.extend(plan::split_args(&f.args));
        if !after.is_empty() {
            a.push("--".into());
            a.extend(after);
        }
        a
    }
    pub fn start_line(&self) -> String {
        let args = self.start_args();
        if args.is_empty() {
            return self.t("noBuildFound");
        }
        let home = store::home().display().to_string();
        let mut s = String::from("victory-proton");
        for x in args {
            // (A session's ticket and the channel's key are never shown.)
            let q = plan::quote(&crate::social_channel::hide_secret(&x));
            s.push(' ');
            s.push_str(&if home.len() > 1 { q.replace(&home, "~") } else { q });
        }
        s
    }

    /// The settings a start passes as NAME=VALUE (the plan's, Palmline's upscalers, the card by
    /// its name, the files of the bindings and of the start settings), the fork's own switches
    /// having the last word.
    pub fn own_settings(&self, p: &Program, f: &Fork) -> Vec<(String, String)> {
        let host = self.host();
        let mut own = plan::start_settings_with(&self.cfg, Some(p), &f.switches, &self.screen, &host);
        // (A runtime of a name of its own is told the card by its name, where there are two or
        // more: <NAME>_D3D12_ADAPTER, unless the fork's own switches say it.)
        if !p.kin.is_empty() && self.facts.as_ref().map(|x| x.cards.len() >= 2).unwrap_or(false) {
            let n = p.switch_name("VICTORY_D3D12_ADAPTER");
            let name = self.card_in_use().map(|c| c.label()).unwrap_or_default();
            if !name.is_empty() && (p.palmline || p.kin_names.contains(&n)) && !own.iter().any(|(k, _)| k == &n) {
                own.push((n, name));
            }
        }
        // (The bindings of CONTROLS, for Palmline: PALMLINE_CONTROLS_INI=<file>, unless its own
        // switches name a file already; so that its F1 menu writes the launcher's file.)
        if let Some(file) = self.controls_file() {
            if !own.iter().any(|(k, _)| k == "PALMLINE_CONTROLS_INI") {
                own.push(("PALMLINE_CONTROLS_INI".into(), file.display().to_string()));
            }
        }
        // (The start settings shared with Palmline's F1 menu: PALMLINE_START_SETTINGS=<file>.)
        if p.palmline && !own.iter().any(|(k, _)| k == crate::startfile::VAR) {
            own.push((crate::startfile::VAR.into(), self.start_file().display().to_string()));
        }
        // (The next start without mods, where the program has mods: for this one start.)
        if self.mods_once && self.mods_target().is_some() && !own.iter().any(|(k, _)| k == "PALMLINE_NO_MODS") {
            own.push(("PALMLINE_NO_MODS".into(), "1".into()));
        }
        // (The car radio's settings of PLAY › Radio, each only where it is not the runtime's
        // default, and not where the fork's own switches set it.)
        // (And, with a save profile chosen, the player's radio folder: the stations are the same for
        // every save. radio_ui.rs, radio_dir_switch.)
        if p.radio {
            for (k, v) in crate::radio::switches(&self.cfg, &p.kin).into_iter().chain(crate::radio::menu_switch(&self.cfg, &p.kin, p.radio_in_menu)).chain(crate::radio::voice_switches(&self.cfg, &p.kin, p.radio_voice)).chain(self.radio_dir_switch()) {
                if !own.iter().any(|(o, _)| o == &k) {
                    own.push((k, v));
                }
            }
        }
        // (A Palmline Social session's ticket, or the direct way: for the next start only.)
        for (k, v) in self.soc_start_env() {
            own.retain(|(o, _)| o != &k);
            own.push((k, v));
        }
        own
    }

    // ---- The start settings shared with Palmline's F1 menu ----
    pub fn start_file(&self) -> PathBuf {
        crate::startfile::path_in(&self.store.dir)
    }
    /// What this PC has for Palmline's upscalers: the card in use, NVIDIA's DLLs (the player's
    /// copy, beside Palmline, the launcher's dlss folder, a Linux setup's), FSR's beside Palmline.
    pub fn host(&self) -> plan::Host {
        // (An Intel card by its maker 0x8086, or by "Intel"/"Arc" in its name.)
        let kind = self
            .card_in_use()
            .map(|c| {
                let l = c.label();
                if c.kind().is_empty() && (l.contains("Intel") || l.split(|ch: char| !ch.is_alphanumeric()).any(|w| w == "Arc")) {
                    "arc".to_string()
                } else {
                    c.kind().to_string()
                }
            })
            .unwrap_or_default();
        let xdg = match std::env::var("XDG_DATA_HOME") {
            Ok(d) if d.starts_with('/') => PathBuf::from(d),
            _ => store::home().join(".local/share"),
        };
        let places = [self.store.dir.join("dlss"), xdg.join("palmline").join("dlss")];
        let driver: Vec<PathBuf> = plan::NVIDIA_WINE_DIRS.iter().map(PathBuf::from).collect();
        let own = self.fork().map(|f| f.switches.clone()).unwrap_or_default();
        let xess_places = [self.store.dir.join("xess"), xdg.join("palmline").join("xess")];
        plan::Host::find(&kind, self.prog.as_ref().map(|p| p.file.as_path()), &self.cfg.dlss_dll, &places, &driver, &self.store.dir.join("dlss-links"), &own, &self.cfg.xess_dll, &xess_places)
    }
    /// nvngx_dlss.dll and libxess.dll looked for in the Steam libraries, beside the window (only
    /// read).
    pub fn search_dlss(&mut self) {
        if self.dlss_busy {
            return;
        }
        self.dlss_busy = true;
        let steams = crate::gamefolder::steam_homes(&store::home());
        let tx = self.tx.clone();
        std::thread::spawn(move || {
            let mut found = plan::find_in_steam(&steams, &[plan::DLSS_DLL, plan::XESS_DLL], 40);
            let xess = found.pop().unwrap_or_default();
            let dlss = found.pop().unwrap_or_default();
            let _ = tx.send(Msg::DlssFound(dlss, xess));
        });
    }
    /// The kinds "Download …" offers: DLSS where the card is (or may be) NVIDIA's and its
    /// nvngx_dlss.dll, nvngx_dlssg.dll or nvngx_dlssd.dll (Ray Reconstruction) is missing; XeSS where libxess.dll is missing, or its
    /// frame generation's files beside it.
    pub fn dlls_wanted(&self) -> Vec<&'static crate::dllget::Kind> {
        if !self.prog.as_ref().map(|p| p.palmline).unwrap_or(false) {
            return Vec::new();
        }
        let h = self.host();
        let mut out = Vec::new();
        if (h.kind == "nvidia" || h.kind.is_empty()) && (h.dlss.is_none() || h.dlssg.is_none() || h.dlssd.is_none()) {
            out.push(&crate::dllget::DLSS);
        }
        if h.xess.is_none() || !h.xess_fg {
            out.push(&crate::dllget::XESS);
        }
        out
    }
    /// "Download …" pressed: what lies fetched already is taken; for the rest the question.
    pub fn ask_dlls(&mut self) {
        if self.dll_busy || self.dlss_busy || self.shot.is_some() {
            return;
        }
        let mut left = Vec::new();
        for k in self.dlls_wanted() {
            let dir = crate::dllget::dir(&self.store.dir, k);
            if crate::dllget::got(&dir, k) {
                self.take_dlls(k, &dir);
                self.say(&self.tf("dllHave", &[k.who, k.version, &dir.display().to_string()]));
            } else {
                left.push(k.id);
            }
        }
        if !left.is_empty() {
            self.ask = Some(Ask::DllGet(left));
        }
    }
    /// A fetched kind's folder chosen, as a folder found would be.
    fn take_dlls(&mut self, k: &crate::dllget::Kind, dir: &Path) {
        let v = dir.display().to_string();
        if k.id == "dlss" {
            self.cfg.dlss_dll = v;
        } else {
            self.cfg.xess_dll = v;
        }
        self.save_cfg();
    }
    /// The question's text.
    fn dll_ask_text(&self, ids: &[&'static str]) -> String {
        let parts: Vec<String> = ids
            .iter()
            .filter_map(|id| crate::dllget::by_id(id))
            .map(|k| self.tf("dllAskKind", &[k.who, k.version, &k.dlls(), &format!("{:.0}", k.size() as f64 / 1048576.0), k.page, k.licence, "\n"]))
            .collect();
        self.tf("dllAsk", &[&parts.join("\n\n"), &self.store.dir.display().to_string(), "\n"])
    }
    /// The kinds fetched, one after the other, beside the window.
    pub fn fetch_dlls(&mut self, ids: Vec<&'static str>) {
        let kinds: Vec<&'static crate::dllget::Kind> = ids.iter().filter_map(|id| crate::dllget::by_id(id)).collect();
        if kinds.is_empty() || self.dll_busy {
            return;
        }
        self.dll_busy = true;
        let total: u64 = kinds.iter().map(|k| k.size()).sum();
        self.progress = Some((0, total));
        let names: Vec<&str> = kinds.iter().map(|k| k.who).collect();
        self.say(&self.tf("dllFetching", &[&names.join(", ")]));
        let (tx, store_dir) = (self.tx.clone(), self.store.dir.clone());
        std::thread::spawn(move || {
            let mut out = Vec::new();
            let mut before = 0u64;
            for k in kinds {
                let t2 = tx.clone();
                let r = crate::dllget::fetch(k, &crate::dllget::dir(&store_dir, k), &move |a| {
                    let _ = t2.send(Msg::Progress(before + a, total));
                });
                before += k.size();
                out.push((k.id, r));
            }
            let _ = tx.send(Msg::DllGot(out));
        });
    }
    /// The start settings as the file has them: the PALMLINE_ switches passed (no folders or
    /// files but the DLSS folder, as Windows sees it), and the launcher's own two.
    pub fn start_file_switches(&self, own: &[(String, String)]) -> Vec<(String, String)> {
        let mut out: Vec<(String, String)> = Vec::new();
        for (k, v) in own {
            // (A session's ticket and the direct way are for one start: never in the file; nor
            // the address and key of Social's channel.)
            if !k.starts_with("PALMLINE_") || k.starts_with("PALMLINE_MP") || k.starts_with("PALMLINE_SOCIAL") || plan::NOT_IN_START_FILE.contains(&k.as_str()) || plan::LAUNCHER_ONLY.contains(&k.as_str()) {
                continue;
            }
            let v = if (k == "PALMLINE_DLSS_PATH" || k == "PALMLINE_XESS_PATH") && v.starts_with('/') { crate::startfile::wine_path(Path::new(v)).unwrap_or_else(|| v.clone()) } else { v.clone() };
            out.retain(|(a, _)| a != k);
            out.push((k.clone(), v));
        }
        out.push(("PALMLINE_CONSOLE".into(), if self.cfg.profile == "s" { "series-s" } else { "series-x" }.into()));
        // (Only where the package has the save after the prologue.)
        let tpl = self.prologue_tpl.as_ref().map(|(_, t)| t.is_some()).unwrap_or(false);
        if tpl {
            out.push(("PALMLINE_SKIP_PROLOGUE".into(), if self.cfg.skip_prologue { "1" } else { "0" }.into()));
        }
        out
    }
    /// palmline-start.ini written before a start (or a preparation), with the values it starts
    /// with; what the game changed is taken first, so that nothing of it is lost.
    pub fn write_start_file(&mut self) {
        let Some(p) = self.prog.clone() else { return };
        if !p.palmline || self.shot.is_some() {
            return;
        }
        self.take_from_game();
        let f = self.fork().cloned().unwrap_or_default();
        let own = self.own_settings(&p, &f);
        let switches = self.start_file_switches(&own);
        let mut known: Vec<String> = plan::START_SWITCHES.iter().map(|(k, _, _)| k.to_string()).collect();
        known.extend(self.cfg.start_keys.iter().cloned());
        let cards: Vec<String> = self.facts.as_ref().map(|x| x.cards.iter().map(|c| c.label()).filter(|l| !l.is_empty()).collect()).unwrap_or_default();
        let choices = if cards.len() >= 2 { vec![("PALMLINE_D3D12_ADAPTER".to_string(), cards.join(" | "))] } else { Vec::new() };
        let at = crate::startfile::utc_now();
        let file = self.start_file();
        match crate::startfile::write(&file, &crate::startfile::Write { switches: &switches, known: &known, choices: &choices, at: &at }) {
            Ok(()) => {
                self.cfg.start_keys = switches.iter().map(|(k, _)| k.clone()).collect();
                self.save_cfg();
            }
            Err(e) => {
                let l = self.tf("saveFailed", &[&file.display().to_string(), &e.to_string()]);
                self.say(&l);
            }
        }
        // (The folder of the bindings, for the F1 menu to write its file into.)
        let _ = std::fs::create_dir_all(self.controls_dir());
        // (What keeps a choice of the upscalers from being passed, said; the DLSS links made.)
        let host = self.host();
        for (key, v) in plan::host_switches(&self.cfg, &host).1 {
            let l = self.tf(key, &[&v]);
            self.say(&format!("⚠ {}", l));
        }
        // (The folder passed as PALMLINE_DLSS_PATH must be there when it is one of links.)
        if let Err(e) = host.make_links() {
            let l = self.tf("dlssLinksFailed", &[&host.dlss_dir.as_ref().map(|d| d.display().to_string()).unwrap_or_default(), &e.to_string()]);
            self.say(&l);
        }
        let dlss_used = plan::host_switches(&self.cfg, &host).0.iter().any(|(k, v)| (k == "PALMLINE_UPSCALER" || k == "PALMLINE_FRAME_GENERATOR") && v == "dlss");
        if dlss_used && self.cfg.card_defaults.get("force-nvapi") == Some(&false) {
            self.say(&format!("⚠ {}", self.t("dlssNoNvapi")));
        }
    }
    /// What Palmline's F1 menu changed (the file says written_by = palmline), taken into the
    /// launcher's settings once, with one line naming it; a value the launcher does not know is
    /// left and said.
    pub fn take_from_game(&mut self) {
        if self.shot.is_some() {
            return;
        }
        let file = self.start_file();
        let Some(g) = crate::startfile::read_from_game(&file) else { return };
        // A file taken once is known by its SHA-256 (as the Windows launcher keeps it), so its
        // changes are not taken twice.
        let Ok(mark) = store::sha256_file(&file) else { return };
        if mark == self.cfg.start_taken {
            return;
        }
        if !g.known_version() {
            self.cfg.start_taken = mark;
            self.save_cfg();
            self.say(&format!("⚠ {}", self.tf("inGameVersion", &[&g.version])));
            return;
        }
        let cards: Vec<(String, String)> = self.facts.as_ref().map(|x| x.cards.iter().map(|c| (c.slot.clone(), c.label())).collect()).unwrap_or_default();
        let (mut done, mut bad) = (Vec::new(), Vec::new());
        for (k, v) in &g.changed {
            let lang = self.lang.clone();
            let screen = self.screen.clone();
            match plan::take_switch(&mut self.cfg, k, v.as_deref(), &lang, &screen, &cards) {
                Ok(Some(what)) => done.push(what),
                Ok(None) => {}
                Err(()) => bad.push(format!("{} = {}", k, v.as_deref().unwrap_or("-"))),
            }
        }
        self.cfg.fix_light();
        self.cfg.start_taken = mark;
        self.save_cfg();
        if !done.is_empty() {
            let what = done.join(", ");
            self.say(&self.tf("inGameChanged", &[&what]));
            self.add_history("ingame", "inGameChanged", vec![what]);
        }
        for b in bad {
            self.say(&format!("⚠ {}", self.tf("inGameNotTaken", &[&b])));
            self.add_history("ingame", "inGameNotTaken", vec![b]);
        }
    }

    // ---- The fork's start scripts and the card ----
    /// The card the scripts go by and the game is given: the one chosen, else the one with the
    /// most memory of its own.
    pub fn card_in_use(&self) -> Option<pc::Card> {
        self.facts.as_ref().and_then(|f| f.card_for(&self.cfg.card).cloned())
    }
    pub fn script_state(&self) -> scripts::State {
        let card = self.card_in_use().unwrap_or_default();
        scripts::State {
            safe: self.cfg.safe,
            ray_tracing: self.cfg.ray_tracing,
            series_s: self.cfg.profile == "s",
            smaller: self.cfg.profile == "small",
            kind: card.kind().to_string(),
            gb: card.vram_mb as f64 / 1024.0,
            cores: self.facts.as_ref().map(|f| f.cores).unwrap_or_else(|| std::thread::available_parallelism().map(|n| n.get()).unwrap_or(1)),
        }
    }
    /// What the fork's start scripts set here ('None' for a fork without them).
    pub fn script_read(&self) -> Option<scripts::Read> {
        let p = self.prog.as_ref()?;
        scripts::read_fork(&p.file, &self.script_state())
    }
    /// What the scripts decide for the card (Series S, no ray tracing) is set here as well, as the
    /// script does it on Windows, and said once with the script's own sentence.
    /// What the scripts force for the card in use, whatever is chosen here (read as if Series X
    /// with ray tracing were asked for, as a script sees it before it decides).
    pub fn script_forced(&self) -> Vec<scripts::Decision> {
        let Some(p) = self.prog.as_ref() else { return Vec::new() };
        let mut st = self.script_state();
        st.series_s = false;
        st.ray_tracing = true;
        scripts::read_fork(&p.file, &st).map(|r| r.decisions).unwrap_or_default()
    }
    pub fn apply_decisions(&mut self) {
        let decisions = self.script_forced();
        if decisions.is_empty() {
            return;
        }
        let r = scripts::Read { decisions, ..Default::default() };
        let card = self.card_in_use().map(|c| c.slot).unwrap_or_default();
        let mut changed = false;
        for d in &r.decisions {
            let key = format!("{}|{}|{}", self.fork_key, card, d.switch.to_lowercase());
            match (d.switch.to_lowercase().as_str(), d.value) {
                ("seriess", true) if self.cfg.profile != "s" => {
                    self.cfg.profile = "s".into();
                    changed = true;
                }
                ("raytracing", false) if self.cfg.ray_tracing => {
                    self.cfg.ray_tracing = false;
                    changed = true;
                }
                _ => {}
            }
            if !self.decided.contains(&key) {
                self.decided.push(key);
                if !d.said.is_empty() {
                    let line = self.tf("scriptSays", &[&d.script, &d.said]);
                    self.say(&line);
                }
            }
        }
        if changed {
            self.save_cfg();
        }
    }
    /// Ray tracing off once on an Intel Arc card of the A series (pc::rt_arc_a_step), when the
    /// cards are known: said and kept in the history where settings from before had it on.
    fn rt_arc_a(&mut self) {
        let Some(card) = self.card_in_use() else { return };
        let step = pc::rt_arc_a_step(&mut self.cfg.ray_tracing, &mut self.cfg.rt_arc_a, card.arc_a(), self.had_cfg);
        if step.is_empty() {
            return;
        }
        if step == "said" {
            let name = card.label();
            self.say(&self.tf("rtArcASaid", &[&name]));
            self.add_history("pc", "hRtArcA", vec![name]);
        }
        self.save_cfg();
    }
    /// Whether the program compiles helper shaders with d3dcompiler_47.dll and there is none
    /// beside it.
    pub fn d3dc_missing(&self) -> bool {
        let Some(p) = &self.prog else { return false };
        if !p.d3dc {
            return false;
        }
        let dir = p.file.parent().map(|d| d.to_path_buf()).unwrap_or_default();
        !std::fs::read_dir(&dir).map(|rd| rd.flatten().any(|e| e.file_name().to_string_lossy().eq_ignore_ascii_case("d3dcompiler_47.dll"))).unwrap_or(false)
    }

    // ---- The fork's preparation ----
    /// The command the fork builds its shaders with: its scripts', else `shaders` where the
    /// program's answer to --help names it.
    pub fn prepare_verb(&self) -> Option<String> {
        self.script_read().and_then(|r| r.prepare).or_else(|| self.help().filter(|h| h.shaders).map(|_| "shaders".to_string()))
    }
    /// Whether the program builds its pipelines before a start (`warm`, by its answer to --help).
    pub fn can_warm(&self) -> bool {
        self.help().map(|h| h.warm).unwrap_or(false)
    }
    /// What the program said of its commands, where that is known for this build of it.
    pub fn help(&self) -> Option<&plan::Help> {
        let p = self.prog.as_ref()?;
        let h = self.cfg.help_seen.get(&p.file.display().to_string())?;
        (h.at == plan::program_at(&p.file)).then_some(h)
    }
    /// The program is asked for its commands once per build (a runtime of a name of its own, or
    /// one whose text speaks of pipelines or a shader cache), beside the window.
    pub fn ask_help(&mut self) {
        let Some(p) = self.prog.clone() else { return };
        let file = p.file.display().to_string();
        if self.shot.is_some() || self.help_busy || self.session.is_some() || (p.kin.is_empty() && !p.prep_text) || self.help().is_some_and(|h| h.recommend.is_some()) || self.help_failed.contains(&file) {
            return;
        }
        self.help_busy = true;
        let mut args = self.start_args();
        if let Some(i) = args.iter().position(|a| a == "--") {
            args.truncate(i);
        }
        args.push("--ask-help".into());
        self.say(&self.tf("helpAsking", &[&p.file.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default()]));
        let tx = self.tx.clone();
        std::thread::spawn(move || {
            let lines = session::run_for(&args, Duration::from_secs(120));
            let said: Vec<String> = lines.iter().filter(|l| !l.starts_with("[victory-proton]")).cloned().collect();
            let mut h = plan::read_help(&said.join("\n"));
            let answer = (!said.is_empty() && (h.shaders || h.warm || h.controls || said.iter().any(|l| l.to_lowercase().contains("usage")))).then(|| {
                h.at = plan::program_at(Path::new(&file));
                h
            });
            let _ = tx.send(Msg::Help(file, answer));
        });
    }

    // ---- CONTROLS ----
    /// The window is only rendered to a picture (--shot): nothing is kept, nothing waits.
    pub fn shot_mode(&self) -> bool {
        self.shot.is_some()
    }
    pub fn controls_dir(&self) -> PathBuf {
        self.store.dir.join("controls")
    }
    /// Whether the program in use reads the bindings: a Palmline whose answer names `controls`.
    pub fn controls_read(&self) -> bool {
        self.prog.as_ref().map(|p| p.palmline).unwrap_or(false) && self.help().map(|h| h.controls).unwrap_or(false)
    }
    /// Whether the list in use is the program's own (`controls --list` answered).
    pub fn controls_listed(&self) -> bool {
        !self.ctl_from.is_empty() && self.prog.as_ref().map(|p| p.file.display().to_string() == self.ctl_from).unwrap_or(false)
    }
    /// The file of the bindings Palmline is given: where the file is there, only to a build that
    /// listed them (an older one would take a [pad] it does not know); where it is not there yet,
    /// to every Palmline, so that its F1 menu saves the bindings into the launcher's file.
    pub fn controls_file(&self) -> Option<PathBuf> {
        let f = self.controls_dir().join("palmline-controls.ini");
        let palm = self.prog.as_ref().map(|p| p.palmline).unwrap_or(false);
        (palm && (!f.exists() || self.controls_read() && self.controls_listed())).then_some(f)
    }
    /// The file of the bindings read again where it changed since the launcher wrote or read it
    /// (Palmline's F1 menu writes it): what differs from the defaults is kept, the file itself is
    /// left as it is.
    pub fn reread_controls(&mut self) {
        if self.shot.is_some() {
            return;
        }
        let f = self.controls_dir().join("palmline-controls.ini");
        let Ok(m) = std::fs::metadata(&f) else { return };
        let stamp = (m.len(), m.modified().ok());
        if self.ctl_seen == Some(stamp) {
            return;
        }
        self.ctl_seen = Some(stamp);
        let Ok(b) = std::fs::read(&f) else { return };
        let read = crate::controls::read_file(&self.ctl_list, &String::from_utf8_lossy(&b));
        if read != self.ctl_bind {
            self.ctl_bind = read;
            let json = serde_json::to_string_pretty(&self.ctl_bind).unwrap_or_default();
            if let Err(e) = store::write_whole(&self.controls_dir().join("bindings.json"), &json) {
                let line = self.tf("saveFailed", &[&self.controls_dir().display().to_string(), &e.to_string()]);
                self.say(&line);
            }
            self.say(&self.t("ctlFromGame"));
        }
    }
    /// The bindings kept, and the file for Palmline written anew from them.
    pub fn save_controls(&mut self) {
        if self.shot.is_some() {
            return;
        }
        let dir = self.controls_dir();
        let json = serde_json::to_string_pretty(&self.ctl_bind).unwrap_or_default();
        // (The file for Palmline only from its own list: the stand-in's names are not its.)
        let r = store::write_whole(&dir.join("bindings.json"), &json)
            .and_then(|_| if self.ctl_from.is_empty() { Ok(()) } else { store::write_whole(&dir.join("palmline-controls.ini"), &crate::controls::transport(&self.ctl_list, &self.ctl_bind)) });
        if let Err(e) = r {
            let line = self.tf("saveFailed", &[&dir.display().to_string(), &e.to_string()]);
            self.say(&line);
        }
        // (What the launcher wrote itself is not read back as a change of the game's.)
        if let Ok(m) = std::fs::metadata(dir.join("palmline-controls.ini")) {
            self.ctl_seen = Some((m.len(), m.modified().ok()));
        }
    }
    /// Palmline is asked for its list of controls (`controls --list`) once per build, where its
    /// answer to --help names the command.
    pub fn ask_controls(&mut self) {
        let Some(p) = self.prog.clone() else { return };
        let file = p.file.display().to_string();
        if self.shot.is_some() || self.ctl_busy || self.session.is_some() || !self.controls_read() || self.ctl_from == file || self.ctl_asked.contains(&file) {
            return;
        }
        self.ctl_busy = true;
        self.ctl_asked.push(file.clone());
        let mut args = self.start_args();
        if let Some(i) = args.iter().position(|a| a == "--") {
            args.truncate(i);
        }
        args.push("--ask-controls".into());
        let tx = self.tx.clone();
        std::thread::spawn(move || {
            let lines = session::run_for(&args, Duration::from_secs(60));
            let said: Vec<String> = lines.iter().filter(|l| !l.starts_with("[victory-proton]")).cloned().collect();
            let _ = tx.send(Msg::Controls(file, crate::controls::read_list(&said.join("\n"))));
        });
    }
    /// A capture begins: the next key, mouse button or controller button is the action's.
    pub fn begin_capture(&mut self, id: &str, slot: usize) {
        use crate::controls::{Capture, Side};
        let side = if self.ctl_view == 0 { Side::Keys } else { Side::Pad };
        let stop = std::sync::Arc::new(std::sync::atomic::AtomicBool::new(false));
        let pad = if side == Side::Pad && self.shot.is_none() {
            let (tx, rx) = channel();
            crate::controls::watch_pads(tx, stop.clone());
            Some(rx)
        } else {
            None
        };
        self.ctl_capture = Some(Capture { id: id.to_string(), side, slot: slot.min(1), began: Instant::now(), armed: false, mods: (false, false, false), pad, stop, no_pad: false });
    }
    /// What was pressed for the capture: bound, or asked about where it is already.
    pub fn captured(&mut self, value: String) {
        use crate::controls::Side;
        let Some(cap) = self.ctl_capture.take() else { return };
        let now = if cap.side == Side::Keys { self.ctl_bind.keys_of(&self.ctl_list, &cap.id)[cap.slot].clone() } else { self.ctl_bind.pad_of(&cap.id) };
        if now.eq_ignore_ascii_case(&value) {
            return;
        }
        let others: Vec<(String, usize)> = if cap.side == Side::Keys {
            self.ctl_bind.key_clashes(&self.ctl_list, &cap.id, cap.slot, &value)
        } else {
            self.ctl_bind.pad_clashes(&self.ctl_list, &cap.id, &value).into_iter().map(|g| (g, 0)).collect()
        };
        if others.is_empty() {
            self.bind_now(cap.side, &cap.id, cap.slot, &value, false);
        } else {
            self.ctl_clash = Some(Clash { id: cap.id.clone(), side: cap.side, slot: cap.slot, value, others });
        }
    }
    pub fn bind_now(&mut self, side: crate::controls::Side, id: &str, slot: usize, value: &str, swap: bool) {
        if side == crate::controls::Side::Keys {
            self.ctl_bind.bind_key(&self.ctl_list, id, slot, value, swap);
        } else {
            self.ctl_bind.bind_pad(&self.ctl_list, id, value, swap);
        }
        self.save_controls();
    }
    /// What a row of CONTROLS is called: an action's name; for one of the game's pad buttons the
    /// actions it does (else its own name).
    pub fn action_name(&self, side: crate::controls::Side, id: &str) -> String {
        use crate::controls::pick;
        if side == crate::controls::Side::Keys {
            return self.ctl_list.action(id).map(|a| pick(&self.lang, &a.de, &a.en).to_string()).unwrap_or_default();
        }
        let mut names: Vec<String> = Vec::new();
        for a in self.ctl_list.actions.iter().filter(|a| a.pad.iter().any(|p| p == id)) {
            let n = pick(&self.lang, &a.de, &a.en).to_string();
            // (One pressed together with another: said with it.)
            let n = if a.pad.len() > 1 {
                let with: Vec<String> = a.pad.iter().filter(|p| *p != id).map(|p| self.pad_name(p)).collect();
                format!("{} (+ {})", n, with.join(" + "))
            } else {
                n
            };
            if !names.contains(&n) {
                names.push(n);
            }
        }
        if names.is_empty() {
            self.ctl_list.pad(id).map(|p| pick(&self.lang, &p.de, &p.en).to_string()).unwrap_or_default()
        } else {
            names.join(" · ")
        }
    }
    /// A pad button's name in the view's signs (PlayStation's or Xbox's).
    pub fn pad_name(&self, id: &str) -> String {
        let Some(p) = self.ctl_list.pad(id) else { return id.to_string() };
        if self.ctl_view == 1 { p.ps.clone() } else { p.xbox.clone() }
    }
    /// The steps of the preparation: the shaders (where the program or its scripts have that
    /// command) and the pipelines (where it has `warm`). On "Play" only what is missing: the
    /// shaders where this build has no mark yet, and `warm --used` where the fork's `warmed` is not
    /// of this program (a new build or package, or never built), as the Windows launcher decides
    /// it. Palmline's `warm` makes every pipeline a start makes that has no blob yet, `--used` or
    /// not; once it has ended well for a program, the next starts skip it.
    pub fn prep_steps(&self, on_play: bool) -> Vec<PrepStep> {
        let mut v = Vec::new();
        if let Some(verb) = self.prepare_verb() {
            if !on_play || self.prepared().1.is_none() {
                v.push(PrepStep { verb, args: vec![], again: !on_play });
            }
        }
        if self.can_warm() && !(on_play && self.warmed().is_some()) {
            v.push(PrepStep { verb: "warm".into(), args: if on_play { vec!["--used".into()] } else { vec![] }, again: false });
        }
        v
    }
    /// The steps one after the other, each through victory-proton as a start is (its runner,
    /// prefix, cache folder and card), with the load chosen; the title after them, where asked.
    pub fn run_steps(&mut self, mut steps: Vec<PrepStep>, then_start: bool) {
        if self.session.is_some() {
            return self.say(&self.t("running"));
        }
        if !self.game_folder_fine() {
            return;
        }
        if steps.is_empty() {
            if then_start {
                self.start_checked();
            }
            return;
        }
        let first = steps.remove(0);
        self.prep_queue = steps;
        self.prep_then_start = then_start;
        self.run_step(first);
    }
    fn run_step(&mut self, st: PrepStep) {
        self.write_start_file();
        let mut args = self.start_args();
        if let Some(i) = args.iter().position(|a| a == "--") {
            args.truncate(i);
        }
        // (A step keeps no list of pipelines of the start's: it makes them.)
        let mut i = 0;
        while i + 1 < args.len() {
            if args[i] == "--set" && args[i + 1].ends_with("PIPELINE_BOOK=1") {
                args.drain(i..i + 2);
            } else {
                i += 1;
            }
        }
        args.push("--prepare".into());
        args.push(st.verb.clone());
        for x in &st.args {
            args.push("--prepare-arg".into());
            args.push(x.clone());
        }
        if st.again {
            args.push("--again".into());
        }
        if self.cfg.warm_load == "gentle" || self.cfg.warm_load == "background" {
            args.push("--load".into());
            args.push(self.cfg.warm_load.clone());
        }
        let line = args.iter().map(|a| plan::quote(a)).collect::<Vec<_>>().join(" ");
        self.say(&format!("— {}: victory-proton {} —", self.t("prepareRuns"), line.replace(&store::home().display().to_string(), "~")));
        match session::start_step(&args, &self.fork_key, self.cfg.stop_grace as u64) {
            Ok(mut s) => {
                s.preparing = true;
                s.step = st.verb.clone();
                s.then_start = self.prep_then_start;
                self.session = Some(s);
            }
            Err(e) => {
                self.prep_queue.clear();
                let l = self.tf("startFailed", &[&session::layer_path(), &e]);
                self.say(&l);
            }
        }
    }
    /// The mark the fork's scripts write when this build is prepared with this cache folder
    /// (shaders-prepared-<size hex>-<time hex>.txt, the time in Windows' ticks), and when it was.
    pub fn prepared(&self) -> (PathBuf, Option<String>) {
        let Some(p) = &self.prog else { return (PathBuf::new(), None) };
        let Ok(m) = std::fs::metadata(&p.file) else { return (PathBuf::new(), None) };
        let ns = m.modified().ok().and_then(|t| t.duration_since(std::time::UNIX_EPOCH).ok()).map(|d| d.as_nanos()).unwrap_or(0);
        let ticks = (ns / 100) as u64 + 621_355_968_000_000_000;
        let mark = self.store.dir.join("cache").join(self.key_name(&self.fork_key)).join(format!("shaders-prepared-{:x}-{:x}.txt", m.len(), ticks));
        let when = std::fs::read_to_string(&mark).ok().map(|t| t.lines().next().unwrap_or("").replace('T', " "));
        (mark, when)
    }
    /// When `warm` last ended well for this program (`plan::warmed_when`); `None` where it has not
    /// for this one.
    pub fn warmed(&self) -> Option<String> {
        let at = self.prog.as_ref().map(|p| plan::program_at(&p.file)).unwrap_or_default();
        self.fork().and_then(|f| plan::warmed_when(&f.warmed, &at).map(str::to_string))
    }
    /// The shaders built (again), and the title after them where asked.
    pub fn run_prepare(&mut self, then_start: bool) {
        let Some(verb) = self.prepare_verb() else { return };
        let mut steps = vec![PrepStep { verb, args: vec![], again: !then_start }];
        if then_start && self.can_warm() && self.warmed().is_none() {
            steps.push(PrepStep { verb: "warm".into(), args: vec!["--used".into()], again: false });
        }
        self.run_steps(steps, then_start);
    }

    pub fn start_title(&mut self) {
        // (A folder that is not the game's: said and asked about, nothing translated or started.)
        if self.session.is_none() && !self.game_folder_fine() {
            return;
        }
        let ready = self.prog.is_some() && self.game_dir().is_some() && self.session.is_none();
        // (A processor without AVX2: asked once a fork whether to start all the same, before the
        // preparation too; "Start anyway" is kept with the fork, and the start passes the
        // runtimes' switch past their check: start_args.)
        if ready && crate::pc::has_avx2() == Some(false) && self.fork().is_some_and(|f| !f.cpu_anyway) {
            self.ask = Some(Ask::Avx2);
            return;
        }
        // (No MicrosoftGame.config beside the file chosen as the game, which is mostly not the game
        // then: asked whether to start all the same, once for that file.)
        if ready && !self.game_config_fine() {
            return;
        }
        // (A game executable of another version than the supported one: asked whether to start
        // all the same, once for that file.)
        if ready && !self.game_build_fine() {
            return;
        }
        // (The game's files: each there with its size, and where due their samples, after which
        // the start goes on by itself. Asked about by name where one is not right.)
        if ready && !self.game_files_fine() {
            return;
        }
        // (A newer version of the fork known: asked whether to play anyway, get the update first,
        // or not be asked again; before the preparation, which an update would want anew.)
        if ready && !self.fork_update_fine() {
            return;
        }
        // (What is missing is built first, and the title starts once all is ready: the
        // launcher's work, never the game window's.)
        if ready && self.cfg.prepare_on_play {
            let steps = self.prep_steps(true);
            if !steps.is_empty() {
                let names: Vec<String> = steps.iter().map(|s| s.verb.clone()).collect();
                self.say(&self.tf("prepareOnPlayRuns", &[&names.join(", ")]));
                return self.run_steps(steps, true);
            }
        }
        // (Otherwise a build that is not prepared yet: the preparation is offered first, as the
        // fork's scripts do it with -Prepare.)
        if ready && !self.cfg.prepare_on_play && self.prepare_verb().is_some() && self.prepared().1.is_none() {
            self.ask = Some(Ask::PrepareFirst);
            return;
        }
        self.start_checked();
    }
    /// The game's executable as the start passes it: the file chosen, or in the folder chosen the
    /// one the launcher's lists name.
    pub fn game_exe(&self, known: &[crate::gamefolder::KnownExe]) -> Option<PathBuf> {
        let p = PathBuf::from(self.cfg.exe.trim());
        if p.is_file() {
            return Some(p);
        }
        if !p.is_dir() {
            return None;
        }
        known.iter().find_map(|k| crate::gamefolder::find_name(&p, &k.name).filter(|f| f.is_file()))
    }
    /// Whether a MicrosoftGame.config lies beside the file chosen as the game (the game's folder
    /// holds one beside its program), or the player said "Start anyway" for this file as it is
    /// now. Where neither, the question is set and false comes back. The quick check of the
    /// game's files then leaves that file out (gamefiles_ui.rs, game_files_fine).
    fn game_config_fine(&mut self) -> bool {
        let exe = PathBuf::from(self.cfg.exe.trim());
        if !crate::gamefolder::config_missing(&exe) {
            return true;
        }
        let Ok(m) = std::fs::metadata(&exe) else { return true };
        let ns = m.modified().ok().and_then(|t| t.duration_since(std::time::UNIX_EPOCH).ok()).map(|d| d.as_nanos()).unwrap_or(0);
        let id = format!("{}|{}|{}", exe.display(), m.len(), ns);
        if self.cfg.game_config_anyway == id {
            return true;
        }
        let file = exe.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
        self.ask = Some(Ask::GameConfig { file, id });
        false
    }
    /// Whether the game's executable is the one of a version the launcher's lists know (its size,
    /// then its SHA-256, kept with its size and time), or the player said "Start anyway" for this
    /// file. Where neither, the question is set and false comes back.
    fn game_build_fine(&mut self) -> bool {
        let known = crate::gamefolder::supported_exes(&crate::gamefolder::lists());
        let Some(first) = known.first().cloned() else { return true };
        let Some(exe) = self.game_exe(&known) else { return true };
        let mut seen = self.cfg.game_build_seen.clone();
        let (ok, id) = crate::gamefolder::check_build(&exe, &known, &mut seen);
        if seen != self.cfg.game_build_seen {
            self.cfg.game_build_seen = seen;
            self.save_cfg();
        }
        if ok || (!id.is_empty() && self.cfg.game_build_anyway == id) {
            return true;
        }
        let file = exe.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
        self.ask = Some(Ask::GameBuild { file, id, version: first.version, supported: first.name });
        false
    }
    /// What is known of a newer version of the fork in use (store::fork_update): of its record (a
    /// ready-made version and the latest release the last look found), else of the Palmline
    /// package it is in (a newer one "Look for an update" found). Nothing is asked of the network.
    pub fn fork_update_now(&self) -> Option<store::Update> {
        let here = self.package().and_then(|p| crate::update::package_version(&p)).unwrap_or_default();
        let found = match &self.upd_seen {
            Some(Ok(m)) => m.version.clone(),
            _ => String::new(),
        };
        store::fork_update(self.fork(), Some((here.as_str(), found.as_str())))
    }
    /// Whether the start goes on past the question of a newer version: asked where one is known,
    /// the question is on (`forkUpdateAsk`) and "Play anyway" was not said for that version.
    /// Where it is asked, false: its answer goes on (ask_card).
    fn fork_update_fine(&mut self) -> bool {
        let u = self.fork_update_now();
        let skipped = self.fork().map(|f| f.update_skipped.clone()).unwrap_or_default();
        let Some(update) = u.filter(|u| store::ask_update(Some(u), self.cfg.fork_update_ask, &skipped)) else { return true };
        let name = if update.kind == "package" { "Palmline".to_string() } else { self.fork().map(|f| f.name.clone()).filter(|n| !n.is_empty()).unwrap_or_else(|| self.fork_key.clone()) };
        self.ask = Some(Ask::ForkUpdate { key: self.fork_key.clone(), name, update });
        false
    }
    /// "Get the update": the fork's own way of updating, as its buttons run it: a release's
    /// download question (after a look for it where this window has not seen that release yet),
    /// or the Palmline package's update. Nothing is started; the player starts again once it is
    /// done.
    fn get_update(&mut self, key: &str, name: &str, u: &store::Update) {
        if u.kind == "package" {
            self.update_install();
            return self.say(&self.tf("updQueued", &[name]));
        }
        if self.releases.get(key).is_some_and(|r| r.as_ref().is_some_and(|r| r.tag == u.to)) {
            self.ask = Some(Ask::Install(key.to_string()));
            return;
        }
        if self.cfg.forks.get(key).is_none_or(|f| f.repo.is_empty()) || !self.net_busy.is_empty() {
            self.say(&self.tf("updNoFile", &[name]));
            self.fork_pick = key.to_string();
            self.tab = Tab::Forks;
            return;
        }
        self.update_after_look = key.to_string();
        self.look_release(key);
    }
    pub fn start_checked(&mut self) {
        if self.prog.is_some() && self.game_dir().is_some() && self.session.is_none() && self.d3dc_missing() {
            self.ask = Some(Ask::D3dc);
            return;
        }
        self.start_now();
    }
    pub fn start_now(&mut self) {
        if self.session.is_some() {
            return self.say(&self.t("running"));
        }
        if self.game_dir().is_none() {
            return self.say(&self.tf("notFound", &[self.cfg.exe.trim()]));
        }
        if !self.game_folder_fine() {
            return;
        }
        if self.prog.is_none() {
            return self.say(&self.t("noBuildFound"));
        }
        // (Palmline Social's sync first, where it is switched on: the start goes on after it.)
        if self.soc_hold_start() {
            return;
        }
        self.apply_decisions();
        self.save_cfg();
        // (The save in use: put right where it is laid out with a level too many or too few,
        // with a copy first; what cannot be is said.)
        if !self.cfg.save.is_empty() {
            let name = self.cfg.save.clone();
            self.repair_save(&name, true);
        }
        if self.cfg.backup {
            self.backup_before_start();
        }
        // (Past the prologue: the package's save after it in as a new slot where needed; what
        // could not be is said, and the title starts all the same.)
        if self.cfg.skip_prologue {
            self.skip_prologue_now();
        }
        // (The start settings shared with Palmline's F1 menu, as this start passes them.)
        let _ = self.prologue_template();
        self.write_start_file();
        let args = self.start_args();
        let line = self.start_line();
        self.say(&format!("— Start: {} —", line));
        let (id, _, _) = self.game_title();
        // (The crash logs of the data folder the runtime is given, as they are before it starts.)
        let data = if !self.cfg.save.is_empty() { Some(self.save_data(&self.cfg.save)) } else { self.shared_data() };
        let crashes = data.as_deref().map(session::crash_sizes).unwrap_or_default();
        match session::start(&args, &self.fork_key, &id) {
            Ok(mut s) => {
                s.save = self.cfg.save.clone();
                s.crash_dir = data;
                s.crashes = crashes;
                self.session = Some(s);
                // (The next start without mods was this one; so was a session's ticket.)
                self.mods_once = false;
                self.soc_started();
            }
            Err(e) => {
                let l = self.tf("startFailed", &[&session::layer_path(), &e]);
                self.say(&l);
            }
        }
    }

    /// The package's save after the prologue (saves-template/after-prologue): beside the launcher
    /// (the AppImage's folder, or the program's), in the AppImage, or beside the fork's program
    /// (its folder and the one above). Looked for once per program.
    pub fn prologue_template(&mut self) -> Option<saves::Template> {
        let key = self.prog.as_ref().map(|p| p.file.display().to_string()).unwrap_or_default();
        if let Some((k, t)) = &self.prologue_tpl {
            if *k == key {
                return t.clone();
            }
        }
        let mut places: Vec<PathBuf> = Vec::new();
        places.extend(package_dir());
        if let Some(bin) = std::env::current_exe().ok().and_then(|me| me.parent().map(|d| d.to_path_buf())) {
            for id in ["palmline-launcher", "victory-launcher"] {
                places.push(bin.join("../share").join(id));
            }
        }
        if let Some(p) = &self.prog {
            places.push(p.root.clone());
            places.extend(p.root.parent().map(|d| d.to_path_buf()));
        }
        let found = places.iter().map(|d| d.join("saves-template").join("after-prologue")).filter(|d| d.is_dir()).find_map(|d| saves::find_template(&d));
        self.prologue_tpl = Some((key, found.clone()));
        found
    }

    /// Before a start: the save after the prologue put in as a new slot of the save profile in
    /// use, where it has no save or its newest is still in the prologue. Never over a save.
    pub fn skip_prologue_now(&mut self) {
        let Some(t) = self.prologue_template() else { return self.say(&self.t("noPrologueSave")) };
        // (The launcher's own save folder may be made; a fork's own in its prefix is the game's to make.)
        if !self.cfg.save.is_empty() {
            let _ = std::fs::create_dir_all(self.saves_dir().join(&self.cfg.save));
        }
        let Some(data) = self.fork_data().into_iter().next() else { return self.say(&self.t("prologueNoPlace")) };
        let de = self.lang == "de";
        let num = |v: f32| if de { format!("{:.1}", v).replace('.', ",") } else { format!("{:.1}", v) };
        let pct = num(t.slot.percent);
        let line = match saves::skip_prologue(&data, &t) {
            saves::Prologue::Past(p) => self.tf("prologuePast", &[&num(p), &pct]),
            saves::Prologue::Copied(p) => {
                let slot = p.file_name().map(|n| n.to_string_lossy().split('~').next().unwrap_or_default().to_string()).unwrap_or_default();
                self.slots.borrow_mut().clear();
                self.tf("prologueCopied", &[&slot, &t.slot.title, &pct])
            }
            saves::Prologue::There(c) => self.tf("prologueThere", &[c.split('~').next().unwrap_or_default()]),
            saves::Prologue::NoFreeSlot => self.t("prologueNoSlot"),
            saves::Prologue::NoPlace => self.t("prologueNoPlace"),
            saves::Prologue::Failed(e) => self.tf("prologueFailed", &[&e]),
        };
        self.say(&line);
    }

    /// The saves of the fork chosen, kept before each start (Invoke-Backup).
    pub fn backup_before_start(&mut self) {
        let place = self.backups_dir().join(self.key_name(&self.fork_key));
        for data in self.fork_data() {
            let r = saves::backup(&data, &place, self.cfg.backup_keep.clamp(1, 50) as usize, false);
            match r.state.as_str() {
                "made" => self.say(&self.tf("backupMade", &[&r.files.to_string(), &r.dir.display().to_string()])),
                "same" => self.say(&self.tf("backupSame", &[&r.dir.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default()])),
                "failed" => self.say(&self.tf("backupFailed", &[&r.why])),
                _ => {}
            }
        }
    }
    /// The data folders the fork keeps its saves in: the launcher's save in use, else the fork's
    /// own in its prefixes.
    pub fn fork_data(&self) -> Vec<PathBuf> {
        if !self.cfg.save.is_empty() {
            return vec![self.save_data(&self.cfg.save)];
        }
        if let Some(d) = self.shared_data() {
            return vec![d];
        }
        self.own_data()
    }
    /// The data folder of a runtime of a name of its own (Palmline, larp, ...): one for every build
    /// of that name, wherever it was unpacked, as Windows keeps it in %LOCALAPPDATA%\<name>\data.
    /// Each folder has a prefix of its own here, so without it a build unpacked anew started
    /// without the saves of the one before.
    /// A line through the replacements the log pack makes (the user's folder, the game's folder,
    /// the user's and the computer's name, IP addresses).
    pub fn hidden_line(&self, s: &str) -> String {
        crate::logpack::Hiding::new(&crate::logpack::Hide::here(self.game_dir().as_deref())).text(s, &mut Default::default())
    }
    pub fn shared_data(&self) -> Option<PathBuf> {
        let kin = self.prog.as_ref().map(|p| p.kin.to_lowercase()).filter(|k| !k.is_empty())?;
        Some(self.store.dir.join("runtime-data").join(store::safe_name(&kin)).join("data"))
    }
    /// Once, while the shared data folder is still empty: what the runtime kept in its prefixes
    /// (the folder with the newest file, where it was played last) is copied into it. The prefixes
    /// keep theirs; a copy that fails leaves nothing half done behind.
    pub fn adopt_shared_data(&mut self) {
        let Some(to) = self.shared_data() else { return };
        if std::fs::read_dir(&to).map(|mut d| d.next().is_some()).unwrap_or(false) {
            return;
        }
        let Some(kin) = self.prog.as_ref().map(|p| p.kin.to_lowercase()) else { return };
        let Some(from) = store::newest_prefix_data(&self.store.dir.join("prefixes"), &kin) else { return };
        let part = to.with_file_name("data.part");
        let _ = std::fs::remove_dir_all(&part);
        let done = store::copy_tree(&from, &part).and_then(|n| {
            let _ = std::fs::remove_dir(&to);
            std::fs::rename(&part, &to).map(|_| n)
        });
        let line = match done {
            Ok(n) => self.tf("dataAdopted", &[&n.to_string(), &from.display().to_string(), &to.display().to_string()]),
            Err(e) => {
                let _ = std::fs::remove_dir_all(&part);
                self.tf("dataAdoptFailed", &[&from.display().to_string(), &e.to_string()])
            }
        };
        self.say(&line);
    }
    /// The data folders of the fork's own saves, in its prefixes.
    pub fn own_data(&self) -> Vec<PathBuf> {
        let mut v = Vec::new();
        let base = self.store.dir.join("prefixes").join(self.key_name(&self.fork_key));
        // (VIctory's data folder first; then a runtime of another name's own: palmline, larp, …)
        let mut apps = vec!["victory".to_string()];
        if let Some(k) = self.prog.as_ref().map(|p| p.kin.to_lowercase()).filter(|k| !k.is_empty()) {
            apps.push(k);
        }
        for runner in ["umu", "proton", "wine"] {
            let mut p = base.join(runner);
            if p.join("pfx").is_dir() {
                p = p.join("pfx");
            }
            for app in &apps {
                let d = p.join("drive_c/users/steamuser/AppData/Local").join(app).join("data");
                if d.is_dir() {
                    v.push(d);
                }
            }
        }
        v
    }

    /// The folder of the save `name` put right where that can be done (with a copy first).
    pub fn repair_save(&mut self, name: &str, before_start: bool) {
        let dir = self.saves_dir().join(name);
        let s = saves::shape(&dir);
        if s.kind != "deeper" && s.kind != "above" {
            let note = self.save_note(name, &s, None);
            if !note.is_empty() && before_start {
                self.say(&self.tf("saveWrong", &[name, &note]));
            }
            return;
        }
        if self.session.is_some() {
            return self.say(&self.tf("fixRuns", &[name]));
        }
        let (id, _, _) = self.game_title();
        let game = self.game_dir();
        let fix = saves::get_fix(&dir, &s, &id, game.as_deref());
        if !fix.can {
            let note = self.save_note(name, &s, Some(&fix));
            return self.say(&self.tf("saveWrong", &[name, &note]));
        }
        let place = self.backups_dir().join(format!("save-{}-{}", store::safe_name(name), store::mark(&name.to_lowercase())));
        match saves::repair(&dir, &fix, &place, self.cfg.backup_keep.max(1) as usize) {
            Ok(copy) => {
                self.say(&self.tf("fixDone", &[name, &fix.text(), &copy.display().to_string()]));
                self.add_history("save", "hSaveFix", vec![name.into(), fix.text()]);
            }
            Err(why) => self.say(&self.tf("fixFailed", &[name, &why])),
        }
    }

    /// What is said of how a save's folder is laid out ('' where it is as a runtime looks).
    pub fn save_note(&self, name: &str, s: &saves::Shape, fix: Option<&saves::Fix>) -> String {
        let said = match s.kind.as_str() {
            "deeper" => self.tf("sdDeeper", &[&s.inner]),
            "above" => {
                let at = self.tf(&format!("sdAt{}", s.level), &[&s.sign]);
                self.tf("sdAbove", &[name, &at, saves::SAVE_USER])
            }
            "none" => return self.t("sdNoSaves"),
            "several" => return self.tf("sdSeveral", &[&s.found.join(", ")]),
            "user" => self.tf("sdUser", &[&s.users.join(", "), saves::SAVE_USER]),
            _ => String::new(),
        };
        if s.kind == "ok" || s.kind == "user" {
            let stray = if s.strays.is_empty() { String::new() } else { self.tf("sdStray", &[&s.strays.join(", "), &s.titles.join(", ")]) };
            return format!("{} {}", said, stray).trim().to_string();
        }
        if said.is_empty() {
            return said;
        }
        let (id, _, _) = self.game_title();
        let dir = self.saves_dir().join(name);
        let game = self.game_dir();
        let own;
        let fix = match fix {
            Some(f) => f,
            None => {
                own = saves::get_fix(&dir, s, &id, game.as_deref());
                &own
            }
        };
        if fix.can {
            format!("{} {}", said, self.tf("sdFixCan", &[&fix.text()]))
        } else {
            let vals: Vec<&str> = fix.why_values.iter().map(|s| s.as_str()).collect();
            format!("{} {}", said, self.tf("sdFixCannot", &[&self.tf(&fix.why, &vals)]))
        }
    }

    // ---- Beside the window ----
    pub fn run_check(&mut self) {
        if self.checking || self.prog.is_none() {
            return;
        }
        self.checking = true;
        let mut args = self.start_args();
        if let Some(i) = args.iter().position(|a| a == "--") {
            args.truncate(i);
        }
        args.push("--check".into());
        let tx = self.tx.clone();
        std::thread::spawn(move || {
            let mut cmd = std::process::Command::new(session::layer_path());
            cmd.args(&args);
            session::clean_env(&mut cmd);
            let out = cmd.output().map(|o| String::from_utf8_lossy(&o.stdout).into_owned() + &String::from_utf8_lossy(&o.stderr)).unwrap_or_else(|e| e.to_string());
            let lines = out.lines().map(|l| l.trim_start_matches("[victory-proton] ").to_string()).filter(|l| !l.trim().is_empty()).collect();
            let _ = tx.send(Msg::Checked(lines));
        });
    }
    pub fn list_protons(&mut self) {
        let tx = self.tx.clone();
        // (The order depends on the card's maker: on AMD a Proton with FSR 4 comes first.)
        let kind = self.card_in_use().map(|c| c.kind().to_string()).unwrap_or_default();
        let (fsr4, radv_bad) = (self.t("protonFsr4"), self.t("protonRadvBad"));
        std::thread::spawn(move || {
            let mut cmd = std::process::Command::new(session::layer_path());
            cmd.arg("--list-protons");
            if !kind.is_empty() {
                cmd.args(["--card-kind", &kind]);
            }
            session::clean_env(&mut cmd);
            let out = cmd.output().map(|o| String::from_utf8_lossy(&o.stdout).into_owned()).unwrap_or_default();
            // (Each line: the Proton's version, its folder, the version of its vkd3d-proton, and a
            // note: fsr4 where it turns FSR 3.1 into FSR 4 on AMD, radv-bad where it crashes on RADV.)
            let list = out
                .lines()
                .filter_map(|l| {
                    let f: Vec<&str> = l.split('\t').collect();
                    (f.len() >= 2).then(|| {
                        let mut label = match f.get(2).map(|s| s.trim()).filter(|s| !s.is_empty()) {
                            Some(vk) => format!("{} · vkd3d-proton {}", f[0], vk),
                            None => f[0].to_string(),
                        };
                        match f.get(3).map(|s| s.trim()) {
                            Some("fsr4") => label = format!("{label} · {fsr4}"),
                            Some("radv-bad") => label = format!("{label} · {radv_bad}"),
                            _ => {}
                        }
                        (label, f[1].to_string())
                    })
                })
                .collect();
            let _ = tx.send(Msg::Protons(list));
        });
    }
    fn add_sample_cards(&mut self) {
        let Some(f) = self.facts.as_mut() else { return };
        if f.cards.iter().any(|c| c.slot == "0000:03:00.0") {
            return;
        }
        f.cards.push(pc::Card { name: "Example Arc B000 (sample)".into(), driver: "xe".into(), driver_version: "Mesa 26.x".into(), vram_mb: 12288, bar_mb: 16384, slot: "0000:03:00.0".into(), vendor: "8086".into(), device: "e20b".into(), integrated: false, vk_name: "Example Arc B000 Graphics".into() });
        f.cards.push(pc::Card { name: "Example Radeon Graphics (sample)".into(), driver: "amdgpu".into(), driver_version: "Mesa 26.x".into(), vram_mb: 512, bar_mb: 256, slot: "0000:0e:00.0".into(), vendor: "1002".into(), device: "164e".into(), integrated: true, vk_name: "Example Radeon Graphics".into() });
        self.apply_decisions();
        self.load_card_defaults();
    }
    /// The card maker's defaults as victory-proton offers them, for the card in use.
    pub fn load_card_defaults(&mut self) {
        let kind = self.card_in_use().map(|c| c.kind().to_string()).unwrap_or_default();
        if kind.is_empty() || self.card_defaults.0 == kind {
            if kind.is_empty() {
                self.card_defaults = (String::new(), Vec::new());
            }
            return;
        }
        let tx = self.tx.clone();
        std::thread::spawn(move || {
            let mut cmd = std::process::Command::new(session::layer_path());
            cmd.args(["--defaults", "--card-kind", &kind]).stdin(std::process::Stdio::null());
            session::clean_env(&mut cmd);
            let out = cmd.output().map(|o| String::from_utf8_lossy(&o.stdout).into_owned()).unwrap_or_default();
            let list = out
                .lines()
                .filter_map(|l| {
                    let f: Vec<&str> = l.split('\t').collect();
                    (f.len() >= 6 && f[0] == "default").then(|| CardDefault { id: f[1].into(), var: f[2].into(), value: f[3].into(), on: f[4] == "on", why: f[5].into() })
                })
                .collect();
            let _ = tx.send(Msg::Defaults(kind, list));
        });
    }
    pub fn gather_facts(&mut self) {
        if self.facts_busy {
            return;
        }
        self.facts_busy = true;
        let tx = self.tx.clone();
        std::thread::spawn(move || {
            let _ = tx.send(Msg::Facts(pc::gather()));
        });
    }
    pub fn check_pc(&mut self) {
        self.gather_facts();
        self.run_check();
        if !self.cfg.pc_seen {
            self.cfg.pc_seen = true;
            self.save_cfg();
        }
    }
    pub fn look_release(&mut self, key: &str) {
        if !self.net_busy.is_empty() {
            return;
        }
        let repo = self.cfg.forks.get(key).map(|f| f.repo.clone()).unwrap_or_default();
        if repo.is_empty() {
            return;
        }
        self.net_busy = self.tf("netAsking", &[&repo]);
        let (tx, key) = (self.tx.clone(), key.to_string());
        std::thread::spawn(move || {
            let r = net::latest_release(&repo);
            let why = if matches!(r, Ok(None)) { net::why_none(&repo) } else { (String::new(), Vec::new()) };
            let _ = tx.send(Msg::Release(key, r, why));
        });
    }
    pub fn install(&mut self, key: &str) {
        let Some(Some(rel)) = self.releases.get(key).cloned() else { return };
        let f = self.cfg.forks.get(key).cloned().unwrap_or_default();
        // (Nothing is fetched of a fork that can no longer be downloaded.)
        if let Some(why) = f.gone_why() {
            let name = if f.name.is_empty() { key.to_string() } else { f.name.clone() };
            return self.say(&self.tf("goneNoFetch", &[&name, &self.t(&format!("goneWhy_{}", why))]));
        }
        let folder = self.install_dir().join(format!("{}-release", store::safe_name(&f.repo)));
        self.net_busy = self.tf("netFetching", &[&rel.name]);
        self.progress = Some((0, rel.size));
        let (tx, key) = (self.tx.clone(), key.to_string());
        std::thread::spawn(move || {
            let t2 = tx.clone();
            let r = net::install_release(&rel, &folder, &move |a, b| {
                let _ = t2.send(Msg::Progress(a, b));
            });
            let _ = tx.send(Msg::Installed(key, r.map(|(sha, note)| (folder.display().to_string(), rel, sha, note))));
        });
    }
    // ---- The Palmline package's updates (only when a button asks) ----
    /// The package Palmline is in, where it is one (palmline.exe with a VERSION beside it).
    pub fn package(&self) -> Option<PathBuf> {
        let p = self.prog.as_ref().filter(|p| p.palmline)?;
        let dir = p.file.parent()?.to_path_buf();
        crate::update::package_version(&dir).map(|_| dir)
    }
    pub fn update_look(&mut self) {
        let Some(url) = self.package().and_then(|p| crate::update::update_source(&p)) else { return };
        self.upd_busy = true;
        self.upd_seen = None;
        let tx = self.tx.clone();
        std::thread::spawn(move || {
            let _ = tx.send(Msg::UpdateSeen(crate::update::fetch_manifest(&url)));
        });
    }
    pub fn update_install(&mut self) {
        if self.session.is_some() {
            return self.say(&self.t("running"));
        }
        let (Some(pkg), Some(Ok(m))) = (self.package(), self.upd_seen.clone()) else { return };
        self.upd_busy = true;
        self.progress = Some((0, m.size));
        self.say(&self.tf("updFetching", &[&m.version, &m.url]));
        let (tx, cache, game) = (self.tx.clone(), self.store.dir.join("update"), self.game_dir());
        std::thread::spawn(move || {
            let t2 = tx.clone();
            let r = crate::update::install(&pkg, &m, &cache, game.as_deref(), &move |a, b| {
                let _ = t2.send(Msg::Progress(a, b));
            });
            let _ = tx.send(Msg::Updated(r));
        });
    }
    pub fn update_rollback(&mut self) {
        if self.session.is_some() {
            return self.say(&self.t("running"));
        }
        let Some(pkg) = self.package() else { return };
        match crate::update::rollback(&pkg) {
            Ok(v) => {
                self.say(&self.tf("updRolledBack", &[&v]));
                self.add_history("update", "updRolledBack", vec![v]);
                let rt = self.cfg.runtime.clone();
                self.set_runtime(&rt);
            }
            Err(e) => self.say(&self.tf("updFailed", &[&e])),
        }
    }

    pub fn check_self(&mut self) {
        let tx = self.tx.clone();
        std::thread::spawn(move || {
            let _ = tx.send(Msg::SelfTag(net::latest_launcher_tag(SELF_REPO)));
        });
    }

    fn take_messages(&mut self) {
        while let Ok(m) = self.rx.try_recv() {
            match m {
                Msg::GameCopies(f) => self.found_game(f),
                Msg::Caches(m) => {
                    self.caches_busy = false;
                    self.caches = Some(m);
                }
                Msg::CachesCleared(c) => self.caches_cleared(c),
                Msg::UpdateSeen(r) => {
                    self.upd_busy = false;
                    if let Err(e) = &r {
                        self.say(&self.tf("updFailed", &[e]));
                    }
                    self.upd_seen = Some(r);
                }
                Msg::Updated(r) => {
                    self.upd_busy = false;
                    self.progress = None;
                    match r {
                        Ok(old) => {
                            let v = self.package().and_then(|p| crate::update::package_version(&p)).unwrap_or_default();
                            self.say(&self.tf("updDone", &[&v, &old.display().to_string()]));
                            self.add_history("update", "updDone", vec![v, old.display().to_string()]);
                            self.upd_seen = None;
                            let rt = self.cfg.runtime.clone();
                            self.set_runtime(&rt);
                        }
                        Err(e) => self.say(&self.tf("updFailed", &[&e])),
                    }
                }
                Msg::Scanned(p) => {
                    if self.prog.as_ref().map(|x| x.file == p.file).unwrap_or(false) {
                        self.prog = Some(p);
                        self.adopt_shared_data();
                        if self.facts.is_some() {
                            self.apply_decisions();
                        }
                        self.ask_help();
                        self.ask_controls();
                    }
                }
                Msg::Controls(file, list) => {
                    self.ctl_busy = false;
                    match list {
                        Some(l) if self.prog.as_ref().map(|p| p.file.display().to_string() == file).unwrap_or(false) => {
                            self.say(&self.tf("ctlListed", &[&l.actions.len().to_string()]));
                            self.ctl_list = l;
                            self.ctl_from = file;
                            self.save_controls();
                        }
                        Some(_) => {}
                        None => self.say(&self.t("ctlNoList")),
                    }
                }
                Msg::Help(file, h) => {
                    self.help_busy = false;
                    match h {
                        Some(h) => {
                            let mut cmds = Vec::new();
                            if h.shaders {
                                cmds.push("shaders");
                            }
                            if h.warm {
                                cmds.push("warm");
                            }
                            if h.controls {
                                cmds.push("controls");
                            }
                            let line = if cmds.is_empty() { self.t("helpNone") } else { self.tf("helpHas", &[&cmds.join(", ")]) };
                            self.say(&line);
                            self.cfg.help_seen.insert(file, h);
                            self.save_cfg();
                            self.ask_controls();
                        }
                        None => {
                            self.say(&self.t("helpNoAnswer"));
                            self.help_failed.push(file);
                        }
                    }
                }
                Msg::Checked(l) => {
                    self.checks = l;
                    self.checking = false;
                }
                Msg::Protons(l) => self.protons = l,
                Msg::Facts(f) => {
                    self.facts = Some(f);
                    self.facts_busy = false;
                    if self.sample_cards {
                        self.add_sample_cards();
                    }
                    // (A card chosen that is not there any more: as the system orders them.)
                    if !self.cfg.card.is_empty() && !self.facts.as_ref().map(|x| x.cards.iter().any(|c| c.slot == self.cfg.card)).unwrap_or(false) {
                        self.cfg.card.clear();
                    }
                    self.apply_decisions();
                    self.rt_arc_a();
                    self.load_card_defaults();
                    // (When the window opens: what Palmline's F1 menu changed since the last
                    // start, now that the cards are known by their names; the bindings too.)
                    if !self.taken_at_open {
                        self.taken_at_open = true;
                        self.take_from_game();
                        self.reread_controls();
                    }
                }
                Msg::DlssFound(list, xess) => {
                    self.dlss_busy = false;
                    let line = if list.is_empty() { self.t("dlssSearchNone") } else { self.tf("dlssSearchFound", &[&list.len().to_string()]) };
                    self.say(&line);
                    let line = if xess.is_empty() { self.t("xessSearchNone") } else { self.tf("xessSearchFound", &[&xess.len().to_string()]) };
                    self.say(&line);
                    // (A copy with XeSS's frame generation beside it first; one taken before
                    // without it gives way to one with it.)
                    let whole = xess.iter().find(|f| plan::xess_fg_beside(f)).cloned();
                    let had = PathBuf::from(&self.cfg.xess_dll);
                    let had_whole = !self.cfg.xess_dll.is_empty() && plan::xess_fg_beside(&(if had.is_dir() { had.join(plan::XESS_DLL) } else { had.clone() }));
                    if let Some(f) = whole.filter(|_| !had_whole) {
                        self.cfg.xess_dll = f.display().to_string();
                        self.save_cfg();
                        self.say(&self.tf("xessFgChosen", &[&f.display().to_string()]));
                    } else if self.cfg.xess_dll.is_empty() {
                        if let Some(f) = xess.first() {
                            self.cfg.xess_dll = f.display().to_string();
                            self.save_cfg();
                            self.say(&self.tf("xessChosen", &[&f.display().to_string()]));
                        }
                    }
                    self.xess_found = Some(xess);
                    // (None chosen yet: the newest copy found.)
                    if self.cfg.dlss_dll.is_empty() {
                        if let Some(f) = list.first() {
                            self.cfg.dlss_dll = f.display().to_string();
                            self.save_cfg();
                            self.say(&self.tf("dlssChosen", &[&f.display().to_string()]));
                        }
                    }
                    self.dlss_found = Some(list);
                }
                Msg::DllGot(list) => {
                    self.dll_busy = false;
                    self.progress = None;
                    for (id, r) in list {
                        let Some(k) = crate::dllget::by_id(id) else { continue };
                        match r {
                            Ok(()) => {
                                let dir = crate::dllget::dir(&self.store.dir, k);
                                self.take_dlls(k, &dir);
                                self.say(&self.tf("dllGot", &[k.who, k.version, &dir.display().to_string()]));
                            }
                            Err(e) => self.say(&self.tf("dllFailed", &[k.who, k.version, &e])),
                        }
                    }
                }
                Msg::VoiceGot(kinds, root, r) => self.voices_got(kinds, root, r),
                Msg::ModsList(exe, l) => self.mods_loaded(exe, l),
                Msg::ModsPlan(r, direct) => self.mods_planned(r, direct),
                Msg::VisfAbi(exe, abi) => self.mods.visf_abi = Some((exe, abi)),
                Msg::VisfDone(r) => self.visf_done(r),
                Msg::Lab(b, t) => self.lab_loaded(b, t),
                Msg::Release(k, r, (why, args)) => {
                    self.net_busy.clear();
                    match r {
                        Ok(rel) => {
                            if rel.is_none() {
                                // (Why: gone, blocked, empty, source only, nothing to run; else the general line.)
                                if why.is_empty() {
                                    self.say(&self.t("releaseNone"));
                                } else {
                                    let refs: Vec<&str> = args.iter().map(|a| a.as_str()).collect();
                                    self.say(&self.tf(&why, &refs));
                                }
                            }
                            if let Some(m) = rel.as_ref().map(|r| r.moved.clone()).filter(|m| !m.is_empty()) {
                                let repo = self.cfg.forks.get(&k).map(|f| f.repo.clone()).unwrap_or_default();
                                self.say(&self.tf("releaseMoved", &[&repo, &m]));
                            }
                            // (Blocked or deleted: kept with the fork, so that the list marks it from
                            // then on without asking again; a release found, or another reason
                            // (it is there), takes that back.)
                            let gone = if rel.is_some() { None } else { net::gone_of(&why) };
                            // (Only an answer about the repository itself counts: not a network fault.)
                            let known = rel.is_some() || gone.is_some() || matches!(why.as_str(), "repoEmpty" | "repoNothing" | "repoSourceOnly");
                            let now = gone.unwrap_or("");
                            let changed = match self.cfg.forks.get_mut(&k) {
                                Some(f) if known && f.gone != now => {
                                    f.gone = now.to_string();
                                    f.gone_at = if now.is_empty() { String::new() } else { store::now_text() };
                                    true
                                }
                                _ => false,
                            };
                            if changed {
                                self.save_cfg();
                            }
                            // (A ready-made version here and a latest release that is another one:
                            // kept with the fork, so that a start can ask about it (fork_update_fine);
                            // the same one takes that back.)
                            let mut newer_changed = false;
                            if let (Some(r), Some(f)) = (rel.as_ref(), self.cfg.forks.get_mut(&k)) {
                                let newer = if !f.release.is_empty() && f.release != r.tag { r.tag.clone() } else { String::new() };
                                if f.newer != newer {
                                    f.newer = newer;
                                    newer_changed = true;
                                }
                            }
                            if newer_changed {
                                self.save_cfg();
                            }
                            // ("Get the update" waited for this look: its download question now.)
                            let then_install = self.update_after_look == k && rel.is_some();
                            if self.update_after_look == k {
                                self.update_after_look.clear();
                            }
                            self.releases.insert(k.clone(), rel);
                            if then_install && self.ask.is_none() {
                                self.ask = Some(Ask::Install(k));
                            }
                        }
                        Err(e) if e == net::RATE => {
                            self.update_after_look.clear();
                            self.say(&self.t("netRateLimit"))
                        }
                        Err(e) => {
                            self.update_after_look.clear();
                            self.say(&self.tf("netFailed", &[&e]))
                        }
                    }
                }
                Msg::Progress(a, b) => self.progress = Some((a, b)),
                Msg::Installed(k, r) => {
                    self.net_busy.clear();
                    self.progress = None;
                    match r {
                        Ok((dir, rel, sha, note)) => {
                            let line = self.tf("installed", &[&rel.tag, &rel.name, &sha, &dir]);
                            self.say(&line);
                            // (What the release's own list of checksums said, SHA256SUMS or <file>.sha256.)
                            let parts: Vec<&str> = note.splitn(3, '|').collect();
                            if parts.len() >= 2 {
                                let l = self.tf(parts[0], &[parts[1], parts.get(2).copied().unwrap_or("")]);
                                self.say(&l);
                            }
                            if rel.sha256.is_empty() && !note.starts_with("sumsChecked") {
                                self.say(&self.tf("installedUnchecked", &[&sha]));
                            }
                            if let Some(f) = self.cfg.forks.get_mut(&k) {
                                f.release_old = std::mem::take(&mut f.release);
                                f.release = rel.tag.clone();
                                f.newer.clear();
                                f.dir = dir.clone();
                                f.local = false;
                                if let Some(p) = plan::find_program(Path::new(&dir)) {
                                    f.program_file = p.display().to_string();
                                    f.program_sha256 = store::sha256_file(&p).unwrap_or_default();
                                }
                            }
                            let name = self.cfg.forks.get(&k).map(|f| f.name.clone()).unwrap_or_default();
                            self.add_history("fork", "hInstalled", vec![name, rel.tag.clone(), sha.clone()]);
                            self.save_cfg();
                            if self.fork_key == k || self.cfg.runtime.is_empty() {
                                self.cfg.runtime = dir.clone();
                                self.set_runtime(&dir);
                                self.save_cfg();
                            }
                        }
                        Err(e) => {
                            self.say(&self.tf("installFailed", &[&e]));
                            // (The file itself was refused for legal reasons: the repository was
                            // blocked meanwhile. Kept with the fork, as a look would have kept it.)
                            if e.contains("status code 451") {
                                if let Some(f) = self.cfg.forks.get_mut(&k) {
                                    f.gone = "takedown".into();
                                    f.gone_at = store::now_text();
                                }
                                self.releases.remove(&k);
                                let name = self.cfg.forks.get(&k).map(|f| if f.name.is_empty() { k.clone() } else { f.name.clone() }).unwrap_or_default();
                                self.say(&self.tf("goneSaid", &[&name, &self.t("goneWhy_takedown")]));
                                self.save_cfg();
                            }
                        }
                    }
                }
                Msg::SelfTag(r) => match r {
                    Ok(tag) => {
                        self.self_tag = tag.clone();
                        let line = if net::newer(&tag, LAUNCHER_VERSION) {
                            self.tf("selfNewer", &[&tag, &format!("https://github.com/{}/releases/latest", SELF_REPO)])
                        } else {
                            self.tf("selfSame", &[&tag])
                        };
                        self.say(&line);
                    }
                    Err(e) => self.say(&self.tf("netFailed", &[&e])),
                },
                Msg::SetupPlan(r) => self.setup_planned(r),
                Msg::SetupUndo(files, reverts, removed) => self.setup_undone(files, reverts, removed),
                Msg::Defaults(kind, list) => self.card_defaults = (kind, list),
                Msg::Reports(ev) => self.reports_event(ev),
                Msg::Recommend(key, apply, lines) => self.recommend_event(key, apply, lines),
            }
        }
    }

    fn step_session(&mut self) {
        let Some(mut s) = self.session.take() else { return };
        let mut said = Vec::new();
        while let Ok(session::Line::Out(l)) = s.lines.try_recv() {
            match s.take(&l) {
                session::Taken::Fps(fps) => self.last_fps = fps,
                session::Taken::Say => said.push(session::strip_colours(&l)),
                session::Taken::Quiet => {}
            }
        }
        for l in said {
            self.say(&l.chars().take(400).collect::<String>());
        }
        if let Some(at) = s.stopping {
            if at.elapsed() > Duration::from_secs(self.cfg.stop_grace.clamp(1, 30) as u64 + 3) {
                s.stop_now();
            }
        }
        if s.poll() {
            // (What it started and left running where it was stopped: what carries its mark.)
            if s.stopping.is_some() {
                s.end_marked();
            }
            // (Its last lines.)
            std::thread::sleep(Duration::from_millis(50));
            while let Ok(session::Line::Out(l)) = s.lines.try_recv() {
                if s.take(&l) == session::Taken::Say {
                    self.say(&session::strip_colours(&l));
                }
            }
            self.complete(s);
        } else {
            self.session = Some(s);
        }
    }

    /// What is said of a preparation step that failed: its code and the cause where one is known.
    /// A game folder without the game's shaders: the runtime ends with 80 and says why in
    /// "error:" lines, said again under the cause, 150 signs at most; nothing can be started with
    /// that folder, so a start is not offered.
    fn say_step_failed(&mut self, ended: Option<i32>, tail: &[String], error_lines: &[String]) {
        let code = ended.map(|c| c.to_string()).unwrap_or_default();
        let cause = session::cause_code(ended).or_else(|| session::cause(tail));
        self.say(&self.tf(if cause == Some("causeNoShaders") { "prepareNoShaders" } else { "prepareFailed" }, &[&code]));
        if let Some(c) = cause {
            self.say(&self.t(c));
            if c == "causeNoShaders" {
                for l in error_lines {
                    self.say(&format!("   {}", l.chars().take(150).collect::<String>()));
                }
            }
        }
    }

    fn complete(&mut self, s: Session) {
        // (Steps of "Set up the environment".)
        if !s.setting_up.is_empty() {
            let ids = s.setting_up.clone();
            return self.setup_ended(&ids, s.ended, s.stopping.is_some());
        }
        // (A preparation: said, kept in the history, and the start offered where it ended well.)
        if s.preparing {
            let took = fmt_time(s.began.elapsed().as_secs_f64());
            let ok = s.ended == Some(0) && s.stopping.is_none();
            let name = self.cfg.forks.get(&s.fork_key).map(|f| f.name.clone()).unwrap_or_default();
            if ok {
                self.say(&self.tf("prepareDone", &[&took]));
                self.add_history("prepare", "hPrepared", vec![name, took, s.step.clone()]);
                if s.step == "warm" {
                    let at = self.prog.as_ref().map(|p| plan::program_at(&p.file)).unwrap_or_default();
                    if let Some(f) = self.cfg.forks.get_mut(&s.fork_key) {
                        f.warmed = format!("{}|{}", at, store::now_text());
                    }
                    self.save_cfg();
                }
                // (The next step; the title once all are done, where that was asked.)
                if !self.prep_queue.is_empty() {
                    let next = self.prep_queue.remove(0);
                    return self.run_step(next);
                }
                if s.then_start {
                    self.say(&self.t("prepareAllReady"));
                    self.start_checked();
                }
            } else {
                self.prep_queue.clear();
                if s.stopping.is_some() {
                    self.say(&self.t("prepareStopped"));
                } else {
                    let code = s.ended.map(|c| c.to_string()).unwrap_or_default();
                    self.say_step_failed(s.ended, &s.tail, &s.error_lines);
                    self.add_history("prepare", "hPrepareFailed", vec![name, code, s.step.clone()]);
                    if s.then_start {
                        self.say(&self.t("prepareNotStarted"));
                    }
                }
            }
            return;
        }
        let secs = s.first.map(|f| (s.began.elapsed().as_secs_f64() - f).max(0.0)).unwrap_or(0.0);
        let code = s.ended.map(|c| c.to_string()).unwrap_or_else(|| s.signal.map(|x| format!("signal {}", x)).unwrap_or_default());
        // (A crash the runtime wrote into its crash log during the session: its lines go with the
        // last ones for the cause; its first line, through the replacements of the log pack, is
        // said and kept with the entry.)
        let crash = s.crash_dir.as_deref().and_then(|d| session::crash_new(&s.crashes, d, s.began_wall));
        let mut tail = s.tail.clone();
        if let Some(c) = &crash {
            tail.extend(c.lines.iter().cloned());
        }
        let failed = s.ended.unwrap_or(0) != 0 || crash.is_some();
        let cause = if failed && s.stopping.is_none() { session::cause_code(s.ended).or_else(|| session::cause(&tail)).unwrap_or("") } else { "" };
        let crash_line = crash.as_ref().filter(|c| !c.first.is_empty()).map(|c| crate::tabs::ellipsis(&self.hidden_line(&c.first), 300)).unwrap_or_default();
        let name = self.cfg.forks.get(&s.fork_key).map(|f| f.name.clone()).unwrap_or_default();
        let fig = session::figures(&s.readings);
        match fig {
            Some((mean, median, low, worst)) => {
                self.say(&self.tf("sessionEnd", &[&fmt_time(secs), &format!("{:.1}", mean), &s.readings.len().to_string()]));
                self.say(&self.tf("figures", &[&format!("{:.1}", median), &format!("{:.1}", low), &format!("{:.1}", worst), &fmt_time(s.first.unwrap_or(0.0))]));
                if let Some(f) = self.cfg.forks.get_mut(&s.fork_key) {
                    let n = f.samples + s.readings.len() as u64;
                    f.mean = (f.mean * f.samples as f64 + mean * s.readings.len() as f64) / n.max(1) as f64;
                    f.samples = n;
                    if secs < 86400.0 {
                        f.seconds += secs as u64;
                    }
                    f.played = store::now_text();
                }
            }
            None => self.say(&self.tf("sessionEndNone", &[&fmt_time(s.began.elapsed().as_secs_f64())])),
        }
        if s.stopping.is_none() && s.ended.unwrap_or(0) != 0 {
            self.say(&self.tf("sessionFailed", &[&code]));
        }
        if !crash_line.is_empty() {
            self.say(&format!("⚠ {}", self.tf("sessionCrashed", &[&crash_line])));
        }
        if !cause.is_empty() {
            self.say(&self.t(cause));
        }
        if !s.spoke {
            self.say(&self.t("noLinesSaid"));
        }
        if !s.log.is_empty() {
            self.say(&self.tf("sessionLog", &[&s.log]));
        }
        // (The runtime's own Safe Mode, where it chose it by itself: said, and kept with the entry.)
        let safe_by = s.safe.on && !self.cfg.safe;
        if safe_by {
            let why = if s.safe.why.is_empty() { "-".to_string() } else { s.safe.why.clone() };
            self.say(&self.tf(if s.safe.fg_off { "safeByRuntimeFg" } else { "safeByRuntime" }, &[&why]));
        }
        let (mean, median, low, worst) = fig.unwrap_or((0.0, 0.0, 0.0, 0.0));
        let values = vec![
            name,
            format!("{:.0}", secs),
            format!("{:.1}", mean),
            s.readings.len().to_string(),
            if s.stopping.is_some() { "ended".into() } else { code },
            cause.to_string(),
            format!("{:.1}", median),
            format!("{:.1}", low),
            format!("{:.1}", worst),
            s.title.clone(),
            // (The save profile it was played with, the mean without the warm-up, the fork.)
            s.save.clone(),
            session::steady_mean(&s.readings, &s.times).map(|m| format!("{:.1}", m)).unwrap_or_default(),
            s.fork_key.clone(),
        ];
        // (What the session's summary needs beyond them: crate::summary.)
        let (over, how) = s.counts.over();
        let own_build = self.cfg.forks.get(&s.fork_key).map(|f| if !f.release.is_empty() { f.release.clone() } else { f.program_sha256.chars().take(10).collect() }).unwrap_or_default();
        let mut builds: Vec<String> = vec![own_build, s.counts.build.clone()].into_iter().filter(|b| !b.is_empty()).collect();
        builds.dedup();
        let mut values = values;
        values.extend([
            crate::summary::slow_reading(&s.readings).map(|x| format!("{:.1}", x)).unwrap_or_default(),
            over,
            how.to_string(),
            s.counts.errors.to_string(),
            s.counts.warnings.to_string(),
            builds.join(" · "),
            self.picture_key(),
            self.summary(),
            if plan::has_row(self.prog.as_ref(), "frameGen") { self.cfg.frame_gen.clone() } else { String::new() },
            // (The runtime's own Safe Mode: "runtime", its reason, "off" where it turned frame generation off.)
            if safe_by { "runtime".to_string() } else { String::new() },
            if safe_by { s.safe.why.clone() } else { String::new() },
            if safe_by && s.safe.fg_off { "off".to_string() } else { String::new() },
            // (25: the first line of a crash the runtime wrote down in the session.)
            crash_line,
        ]);
        let played = !s.readings.is_empty();
        // (Its performance values, shared anonymously where the player ticked it: perf.rs.)
        let perf_in = self.perf_input(&s, secs, fig, &values);
        self.add_history("session", "histSession", values);
        self.perf_send(perf_in);
        // (Its report, where the player said yes to sending the logs.)
        self.report_session(&s.log);
        // (Safe Mode for that one start, a suggestion of a message: off again. The messages about
        // reports are asked for again.)
        self.safe_once_over();
        self.reports.replies_due = true;
        if played {
            self.summary_of = crate::summary::last(&self.history, "");
        }
        self.save_cfg();
        // (A session that ended on a damaged file of the game, as its runtime says: the files are
        // checked at once and asked about by name. gamefiles_ui.rs.)
        if s.stopping.is_none() {
            self.files_after_session(&tail, played);
        }
        // (What the player changed in Palmline's F1 menu: its start settings and its bindings.)
        self.take_from_game();
        self.reread_controls();
        // (Palmline Social's sync after the game.)
        let hub = std::mem::take(&mut self.social.play.hub_running);
        self.social_after_game(hub);
    }

    /// The pokes of a picture: tab=saves, language=en, and so on.
    fn poke(&mut self) {
        for (k, v) in std::mem::take(&mut self.pokes) {
            match k.as_str() {
                "tab" => {
                    self.tab = TABS.iter().find(|x| x.2 == v && self.tab_shown(x.0)).map(|x| x.0).unwrap_or(Tab::Play);
                    if self.tab == Tab::Pc {
                        self.check_pc();
                    }
                }
                "sub" => {
                    // (Performance and ray tracing and light are sections of the settings part now.)
                    let v = if v == "light" || v == "performance" { "settings".to_string() } else { v };
                    if let Some((s, _, _)) = SUBS.iter().find(|(_, _, n)| *n == v) {
                        self.sub = *s;
                    }
                }
                // (CONTROLS for pictures: ctlview=keys|ps|xbox; capture=<action>;
                // clash=<action>:<binding>, as if that was pressed for it.)
                "ctlview" => self.ctl_view = if v == "ps" { 1 } else if v == "xbox" { 2 } else { 0 },
                "capture" => self.begin_capture(&v, 0),
                "clash" => {
                    if let Some((id, value)) = v.split_once(':') {
                        self.begin_capture(id, 0);
                        self.captured(value.to_string());
                    }
                }
                "bind" => {
                    // (bind=<action>:<binding>: a changed binding, for pictures; nothing is kept.)
                    if let Some((id, value)) = v.split_once(':') {
                        let side = if self.ctl_view == 0 { crate::controls::Side::Keys } else { crate::controls::Side::Pad };
                        self.bind_now(side, id, 0, value, true);
                    }
                }
                // (MODS for pictures: mods=list|keys, the part shown; mods=once: the next start
                // without mods switched on.)
                "mods" if v == "once" => self.mods_once = true,
                // (SOCIAL for pictures: social=fake:<file>|tab:<part>|ask|codes|conflict|server:<url>.)
                "social" => self.social_poke(&v),
                // (PLAY › Radio for pictures: radiodir=<folder>, shown as the radio folder; nothing
                // is passed for it.)
                "radiodir" => {
                    self.radio.poke_dir = Some(PathBuf::from(&v));
                    self.radio.scanned = None;
                }
                "mods" => self.mods.sub = if v == "keys" { 1 } else { 0 },
                // (visf=ask or visf=askremove: the Mods tab's question about VISF, for pictures.)
                "visf" => self.visf_poke(&v),
                // (The search: findbox=<words>, the box with them typed; find=<words>, led to
                // what it finds first.)
                "findbox" => self.open_find(&v),
                // (summary=last: the summary of the newest session; summary=<n>: of the n-th newest.)
                "summary" => {
                    let n = if v == "last" { 1 } else { v.parse::<usize>().unwrap_or(1).max(1) };
                    let all: Vec<usize> = (0..self.history.len()).rev().filter(|k| self.history[*k].key == "histSession").collect();
                    self.summary_of = all.get(n - 1).copied();
                }
                "find" => {
                    self.find_due = true;
                    self.find_go_pending = Some(v);
                }
                // (findgame=ask: the question for each copy as the magnifier asks it, the copies
                // looked for where VICTORY_LAUNCHER_FIND_ROOTS says; findgame=look: said only.)
                "findgame" => {
                    let f = crate::gamefolder::find_copies(&crate::gamefolder::search_roots(), Duration::from_secs(40));
                    if v == "ask" {
                        self.found_game(f);
                    } else {
                        for c in &f.copies {
                            self.say(&format!("findgame {}", c.display()));
                        }
                    }
                }
                // (clean=ask: the clean-up's question; clean=delete: the same with deleting chosen;
                // clean=sure: the last question before deleting; clean=move:<folder>: carried out.)
                "clean" => self.clean_poke(&v),
                // (rtcache=look: the caches measured and said in the lines; rtcache=end: the PC
                // check scrolled to its end, where they are.)
                "rtcache" => {
                    let m = crate::caches::measure(&self.cache_roots());
                    for d in &m.drivers {
                        self.say(&format!("cache {} {} files {} bytes, unused {} bytes", d.kind, d.count, d.bytes, d.old_bytes));
                    }
                    for e in &m.runtimes {
                        self.say(&format!("rtcache {} own={} {} bytes free={:.0}", e.dir.display(), e.own, e.bytes, e.free_gb));
                    }
                    self.caches = Some(m);
                    if v == "end" {
                        self.tab = Tab::Pc;
                        self.pc_to_end = true;
                    }
                }
                // (bg=<file>: the owner's own picture, for pictures of it; nothing is kept.)
                "bg" => self.photo_poke = Some(PathBuf::from(v)),
                "lab" => {
                    self.lab.view = true;
                    self.tab = Tab::Forks;
                    if v == "sample" {
                        self.lab_sample();
                    }
                }
                "language" => self.lang = v,
                "pick" => self.fork_pick = v,
                "save" => self.save_pick = Some(v),
                "line" => self.say(&v),
                "check" => self.run_check(),
                "ready" => self.ready_open = v == "open",
                "ask" if v == "d3dc" => self.ask = Some(Ask::D3dc),
                "ask" if v == "avx2" => self.ask = Some(Ask::Avx2),
                "ask" if v == "logs" => self.ask = Some(Ask::LogReports),
                "ask" if v == "perf" => self.ask = Some(Ask::PerfShare),
                // (ask=voiceget: the question with all three kinds; ask=voiceremove: its own.)
                "ask" if v == "voiceget" => self.ask = Some(Ask::VoiceGet(vec!["piper", "de", "en"])),
                "ask" if v == "voiceremove" => self.ask = Some(Ask::VoiceRemove),
                // (gamefolder=ask: the folder in use looked at as a start would; chosen: as the
                // choice in the browser; look: what the look found, said; noshaders: what is said
                // of a translation that ended with 80.)
                "gamefolder" if v == "ask" => {
                    let _ = self.game_folder_fine();
                }
                "gamefolder" if v == "chosen" => {
                    let p = PathBuf::from(self.cfg.exe.trim());
                    self.picked(Pick::Game, p);
                }
                // (gamefiles=look, ask, crash, full or progress: the checks of the game's files and
                // their questions, gamefiles_ui.rs.)
                "gamefiles" => self.files_poke(&v),
                "gamefolder" if v == "look" => {
                    let c = self.game_check(&self.cfg.exe.clone());
                    let config = if crate::gamefolder::config_missing(Path::new(self.cfg.exe.trim())) { "none" } else { "there" };
                    self.say(&format!("gamefolder {:?} runtime={} own={} found={} more={} config={}", c.why, c.runtime, c.own, c.found.join("|"), c.more, config));
                }
                // (gamefolder=config: the question before a start where no MicrosoftGame.config lies
                // beside the file chosen.)
                "gamefolder" if v == "config" => {
                    let file = PathBuf::from(self.cfg.exe.trim()).file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_else(|| crate::gamefolder::GAME_PROGRAM.to_string());
                    self.ask = Some(Ask::GameConfig { file, id: String::new() });
                }
                "gamefolder" if v == "noshaders" => {
                    let lines = vec![
                        "error: no shader of the game was found in /games/Palmline".to_string(),
                        "error: choose the game folder with game_scarlett_master.exe and its .rpf files, of the supported version".to_string(),
                        "error: not Palmline's own folder, and not another version's files".to_string(),
                    ];
                    for l in &lines {
                        self.say(l);
                    }
                    self.say_step_failed(Some(session::EXIT_NO_GAME_SHADERS), &lines, &lines);
                }
                "ask" if v == "build" => {
                    let k = crate::gamefolder::supported_exes(&crate::gamefolder::lists()).into_iter().next();
                    let supported = k.as_ref().map(|k| k.name.clone()).unwrap_or_default();
                    let file = PathBuf::from(self.cfg.exe.trim()).file_name().map(|n| n.to_string_lossy().into_owned()).filter(|n| n.to_lowercase().ends_with(".exe")).unwrap_or_else(|| supported.clone());
                    self.ask = Some(Ask::GameBuild { file, id: String::new(), version: k.map(|k| k.version).unwrap_or_default(), supported });
                }
                // (ask=update: the question before a start where a newer version of the fork is
                // known, of the fork in use where one is, else of an example; forkupdate=look says
                // what is known and whether a start would ask; forkupdate=on or off: the switch.)
                "ask" if v == "update" => {
                    let update = self.fork_update_now().unwrap_or(store::Update { kind: "release", from: "v1.4.0".into(), to: "v1.5.0".into() });
                    let name = if update.kind == "package" { "Palmline".to_string() } else { self.fork().map(|f| f.name.clone()).filter(|n| !n.is_empty()).unwrap_or_else(|| "Palmline".into()) };
                    self.ask = Some(Ask::ForkUpdate { key: self.fork_key.clone(), name, update });
                }
                "forkupdate" if v == "look" => {
                    let line = match self.fork_update_now() {
                        Some(u) => {
                            let skipped = self.fork().map(|f| f.update_skipped.clone()).unwrap_or_default();
                            format!("forkupdate: {} {} -> {}, ask {}", u.kind, u.from, u.to, store::ask_update(Some(&u), self.cfg.fork_update_ask, &skipped))
                        }
                        None => "forkupdate: nothing newer known".to_string(),
                    };
                    println!("{}", line);
                    self.say(&line);
                }
                "forkupdate" if v == "on" || v == "off" => self.cfg.fork_update_ask = v == "on",
                "scripts" => self.scripts_open = v == "open",
                // (setup=open: the plan; setup=ticked: with every step to do ticked and
                // confirmed, as before "Run"; setup=undo: what the setup did.)
                "setup" => {
                    self.open_setup();
                    match v.as_str() {
                        "ticked" => {
                            if let Some(s) = self.setup.as_mut() {
                                s.tick_all = true;
                            }
                        }
                        "undo" => self.setup_undo(false),
                        _ => {}
                    }
                }
                // (Two example cards beside what the PC has, for pictures of the card choice:
                // an Intel Arc of its own and a Radeon built into the processor.)
                "cards" if v == "sample" => {
                    self.sample_cards = true;
                    self.add_sample_cards();
                }
                _ => {}
            }
        }
    }
}

/// The folder the launcher came in: the AppImage's (APPIMAGE), else the program's. Palmline
/// Launcher looks for palmline.exe there.
pub fn package_dir() -> Option<PathBuf> {
    if let Ok(a) = std::env::var("APPIMAGE") {
        if let Some(d) = Path::new(&a).parent() {
            return Some(d.to_path_buf());
        }
    }
    std::env::current_exe().ok().and_then(|me| me.parent().map(|d| d.to_path_buf()))
}

pub fn fmt_time(secs: f64) -> String {
    let s = secs.max(0.0) as u64;
    if s >= 3600 {
        format!("{} h {} min", s / 3600, (s % 3600) / 60)
    } else if s >= 60 {
        format!("{} min {} s", s / 60, s % 60)
    } else {
        format!("{} s", s)
    }
}

impl eframe::App for App {
    fn clear_color(&self, _: &egui::Visuals) -> [f32; 4] {
        [0.082, 0.051, 0.110, 1.0]
    }

    fn update(&mut self, ctx: &egui::Context, _frame: &mut eframe::Frame) {
        self.now_time = ctx.input(|i| i.time);
        self.take_messages();
        self.social_step(ctx);
        self.reports_step();
        self.step_session();
        self.clean_step();
        self.files_step();
        if self.photo_due {
            self.photo_due = false;
            self.load_photo(ctx);
        }
        if let Some(f) = self.photo_poke.take() {
            if let Ok(img) = image::open(&f) {
                let rgba = img.to_rgba8();
                let size = [rgba.width() as usize, rgba.height() as usize];
                self.photo = Some(ctx.load_texture("photo", egui::ColorImage::from_rgba_unmultiplied(size, rgba.as_raw()), egui::TextureOptions::LINEAR));
            }
        }
        // (The search: Ctrl+K or Ctrl+F, not while a question or a key to take is open.)
        let overlay = self.ctl_clash.is_some() || self.ctl_capture.is_some() || self.browser.is_some() || self.ask.is_some() || self.files_run.is_some() || self.clean.is_some() || self.mods.ask.is_some() || self.setup.is_some() || self.scripts_open || self.summary_of.is_some() || self.social_overlay();
        if self.find.is_none() && !overlay && ctx.input_mut(|i| i.consume_key(egui::Modifiers::COMMAND, egui::Key::K) || i.consume_key(egui::Modifiers::COMMAND, egui::Key::F)) {
            self.open_find("");
        }
        // (The window fits the desktop: on a smaller one all of it is drawn smaller.)
        if !self.sized {
            if let Some(m) = ctx.input(|i| i.viewport().monitor_size) {
                self.sized = true;
                self.screen = format!("{}x{}", (m.x * ctx.native_pixels_per_point().unwrap_or(1.0)).round(), (m.y * ctx.native_pixels_per_point().unwrap_or(1.0)).round());
                let k = (m.x * 0.94 / W).min(m.y * 0.92 / H).min(1.0);
                if k < 1.0 && self.shot.is_none() {
                    ctx.send_viewport_cmd(ViewportCommand::InnerSize(vec2(W * k, H * k)));
                }
            }
        }
        let full = ctx.screen_rect();
        let z = ctx.zoom_factor();
        let want = (full.width() * z / W).min(full.height() * z / H).clamp(0.3, 4.0);
        if (want - z).abs() > 0.002 {
            ctx.set_zoom_factor(want);
        }
        if !self.pokes.is_empty() {
            self.poke();
        }
        egui::CentralPanel::default().frame(egui::Frame::default().fill(c("#150d1c"))).show(ctx, |ui| {
            let full = ui.max_rect();
            let at = pos2(full.left() + ((full.width() - W) / 2.0).max(0.0), full.top() + ((full.height() - H) / 2.0).max(0.0));
            let r = Rect::from_min_size(at, vec2(W, H));
            self.frame(ui, r);
            // (What the tab draws is kept for the search.)
            let place = self.place_now();
            self.look.seen.borrow_mut().clear();
            self.look.collect.set(true);
            match self.tab {
                Tab::Guide => self.guide_tab(ui, r),
                Tab::Play => self.play_tab(ui, r),
                Tab::Forks if store::palmline_edition() => self.play_tab(ui, r),
                Tab::Forks => self.forks_tab(ui, r),
                Tab::Saves => self.saves_tab(ui, r),
                Tab::Mods => self.mods_tab(ui, r),
                Tab::Social => self.social_tab(ui, r),
                Tab::Pc => self.pc_tab(ui, r),
                Tab::History => self.history_tab(ui, r),
            }
            self.look.collect.set(false);
            let seen = std::mem::take(&mut *self.look.seen.borrow_mut());
            self.keep_seen(place, seen);
            if self.find_due {
                self.find_due = false;
                self.find_collect(ui, r);
                if let Some(q) = self.find_go_pending.take() {
                    let items = self.find_index();
                    match crate::find::find_items(&items, &q).first().map(|h| (*h).clone()) {
                        Some(h) => self.find_go(&h),
                        None => self.say(&format!("find: nothing for '{}'", q)),
                    }
                }
            }
            self.bottom(ui, r);
            if self.find.is_some() {
                self.find_card(ui, r);
            } else if self.ctl_clash.is_some() {
                self.clash_card(ui, r);
            } else if self.ctl_capture.is_some() {
                self.capture_card(ui, r);
            } else if self.browser.is_some() {
                self.browser_card(ui, r);
            } else if self.ask.is_some() {
                self.ask_card(ui, r);
            } else if self.files_run.is_some() {
                self.files_card(ui, r);
            } else if self.clean.is_some() {
                self.clean_card(ui, r);
            } else if self.mods.ask.is_some() {
                self.mods_ask_card(ui, r);
            } else if self.setup.is_some() {
                self.setup_card(ui, r);
            } else if self.scripts_open {
                self.scripts_card(ui, r);
            } else if self.summary_of.is_some() {
                self.summary_card(ui, r);
            } else if self.social_overlay() {
                self.social_card(ui, r);
            }
        });
        // A picture of the window, for whoever changes it (--shot): taken after a few frames.
        if let Some((file, n)) = self.shot.clone() {
            // (Taken once what is asked beside the window has answered: the PC check, the check.)
            let setup_busy = self.setup.as_ref().map(|v| v.loading || v.undo_busy).unwrap_or(false);
            let ready = n >= 30 && !self.checking && !self.facts_busy && !setup_busy && !self.caches_busy && !self.finding_game && self.clean_job.is_none() && !self.find_due;
            if n < 100_000 && (ready || n > 900) {
                ctx.send_viewport_cmd(ViewportCommand::Screenshot(egui::UserData::default()));
                self.shot = Some((file.clone(), 100_000));
            } else {
                self.shot = Some((file.clone(), n + 1));
            }
            let got = ctx.input(|i| i.events.iter().find_map(|e| if let egui::Event::Screenshot { image, .. } = e { Some(image.clone()) } else { None }));
            if let Some(img) = got {
                let buf: Vec<u8> = img.pixels.iter().flat_map(|p| [p.r(), p.g(), p.b(), p.a()]).collect();
                match image::save_buffer(&file, &buf, img.size[0] as u32, img.size[1] as u32, image::ExtendedColorType::Rgba8) {
                    Ok(()) => println!("{}", file.display()),
                    Err(e) => eprintln!("{}: {}", file.display(), e),
                }
                ctx.send_viewport_cmd(ViewportCommand::Close);
            }
            if n > 100_300 {
                eprintln!("no picture came");
                ctx.send_viewport_cmd(ViewportCommand::Close);
            }
            ctx.request_repaint();
        }
        if self.session.is_some() || self.checking || self.facts_busy || self.caches_busy || self.finding_game || self.clean_job.is_some() || self.files_run.is_some() || self.find.is_some() || self.help_busy || self.ctl_busy || self.mods.busy || self.mods.planning || self.lab.busy || !self.net_busy.is_empty() || self.setup.as_ref().map(|v| v.loading || v.undo_busy).unwrap_or(false) || self.social.wants_repaint() {
            ctx.request_repaint_after(Duration::from_millis(250));
        } else {
            ctx.request_repaint_after(Duration::from_secs(2));
        }
    }

    fn on_exit(&mut self, _gl: Option<&eframe::glow::Context>) {
        // (A session the window closes on is asked to end, as the Windows launcher does: its
        // time is what was seen of it. A preparation step too, with all it started: nothing is
        // queued after it, and it is said as stopped. victory-proton is given its grace time and a
        // moment for its own hard end; what still runs then of the start's is ended.)
        self.prep_queue.clear();
        if let Some(mut s) = self.session.take() {
            s.ask_stop();
            let until = Instant::now() + Duration::from_secs(self.cfg.stop_grace.clamp(1, 30) as u64 + 5);
            while Instant::now() < until && !s.poll() {
                std::thread::sleep(Duration::from_millis(100));
            }
            if !s.poll() {
                s.stop_now();
                let _ = s.child.wait();
                s.poll();
            }
            s.end_marked();
            self.complete(s);
        }
        // (The game's overlay told "social offline".)
        self.soc_channel_stop();
        self.save_cfg();
    }
}

impl App {
    /// The frame: the ground, the sidebar (the name, the tabs, at its foot the search, the
    /// languages and the backdrop), the header card with the tab's title, the window's buttons.
    fn frame(&mut self, ui: &mut Ui, r: Rect) {
        let p = ui.painter().clone();
        // The ground: plum, with a faint light from the top right.
        p.rect_filled(r, egui::CornerRadius::ZERO, c("#150d1c"));
        look::radial(&p, r, pos2(r.left() + 0.9 * r.width(), r.top() + 0.05 * r.height()), vec2(0.85 * r.width(), 0.95 * r.height()), c("#33613d68"));
        // The window is moved by its upper part (the tabs and buttons drawn after it come first).
        let drag = ui.interact(Rect::from_min_max(r.min, pos2(r.right(), r.top() + 222.0)), ui.id().with("drag"), egui::Sense::click_and_drag());
        if drag.drag_started() {
            ui.ctx().send_viewport_cmd(ViewportCommand::StartDrag);
        }
        if drag.double_clicked() {
            let max = ui.ctx().input(|i| i.viewport().maximized.unwrap_or(false));
            ui.ctx().send_viewport_cmd(ViewportCommand::Maximized(!max));
        }
        // The sidebar's ground.
        let side = Rect::from_min_size(r.min, vec2(232.0, r.height()));
        p.rect_filled(side, egui::CornerRadius::ZERO, c("#100a16"));
        p.line_segment([pos2(side.right() - 0.5, side.top()), pos2(side.right() - 0.5, side.bottom())], egui::Stroke::new(1.0, c("#14ffffff")));
        // The header card.
        let hero = Rect::from_min_max(pos2(r.left() + 256.0, r.top() + 18.0), pos2(r.right() - 24.0, r.top() + 212.0));
        self.hero(ui, hero);
        // The name, with its pink glow, and the line under it. (Palmline Launcher: in two lines.)
        let lines: &[&str] = if store::palmline_edition() { &["Palmline", "Launcher"] } else { &["VIctory"] };
        let at = pos2(r.left() + 26.0, r.top() + 30.0);
        for (i, line) in lines.iter().enumerate() {
            let y = at.y + 40.0 * i as f32 - 5.0;
            for k in 0..12 {
                let a = k as f32 / 12.0 * std::f32::consts::TAU;
                for (d, alpha) in [(2.5f32, 2u8), (6.0, 1)] {
                    p.text(pos2(at.x + a.cos() * d, y + a.sin() * d), Align2::LEFT_TOP, *line, look::cond(42.0), Color32::from_rgba_unmultiplied(0xfd, 0x8a, 0xb4, alpha));
                }
            }
            p.text(pos2(at.x, y), Align2::LEFT_TOP, *line, look::cond(42.0), Color32::WHITE);
        }
        let bar_y = at.y + 40.0 * lines.len() as f32 + 6.0;
        self.look.glow_rect(ui, Rect::from_min_size(pos2(at.x + 2.0, bar_y), vec2(38.0, 3.0)), 1.5, 1.0);
        // The tabs. (Palmline Launcher has no list of forks: it knows only the Palmline beside it.
        // Social only where it is switched on: find.rs, tab_shown.)
        let mut y = bar_y + 3.0 + 36.0;
        let shown: Vec<_> = TABS.iter().filter(|(t, ..)| self.tab_shown(*t)).collect();
        for (tab, key, name, icon) in shown {
            let item = Rect::from_min_size(pos2(r.left() + 12.0, y), vec2(208.0, 44.0));
            if self.look.nav(ui, item, &format!("nav-{}", name), &self.t(key), icon, self.tab == *tab).clicked() {
                self.tab = *tab;
                if *tab == Tab::Pc && self.facts.is_none() {
                    self.check_pc();
                }
            }
            y += 48.0;
        }
        // The sidebar's foot: the search, the languages, the own picture and its reset.
        let (x0, x1) = (r.left() + 16.0, r.left() + 216.0);
        let row = |top: f32| Rect::from_min_max(pos2(x0, top), pos2(x1, top + 27.0));
        let reset = row(r.bottom() - 20.0 - 27.0);
        let pick = row(reset.top() - 6.0 - 27.0);
        let langs = row(pick.top() - 6.0 - 27.0);
        let search = row(langs.top() - 10.0 - 27.0);
        if self.look.ghost_in(ui, search, "find-open", &self.t("findOpen"), 1.0, true).on_hover_text(self.t("findOpenTip")).clicked() {
            self.open_find("");
        }
        let half = (langs.width() - 6.0) / 2.0;
        let de = Rect::from_min_size(langs.min, vec2(half, 27.0));
        let en = Rect::from_min_size(pos2(langs.right() - half, langs.top()), vec2(half, 27.0));
        if self.look.ghost_in(ui, de, "de", "Deutsch", if self.lang == "de" { 1.0 } else { 0.55 }, true).clicked() {
            self.lang = "de".into();
            self.save_cfg();
        }
        if self.look.ghost_in(ui, en, "en", "English", if self.lang == "en" { 1.0 } else { 0.55 }, true).clicked() {
            self.lang = "en".into();
            self.save_cfg();
        }
        if self.look.ghost_in(ui, pick, "bg-pick", &self.t("bgPick"), 1.0, true).on_hover_text(self.t("bgPickTip")).clicked() {
            let from = store::home().join("Pictures");
            self.open_browser(Pick::Background, &from.display().to_string());
        }
        let own = self.photo_files().iter().any(|f| f.is_file());
        // Only shown while an own picture is set, like the Windows launcher.
        if own && self.look.ghost_in(ui, reset, "bg-reset", &self.t("bgReset"), 1.0, true).on_hover_text(self.t("bgResetTip")).clicked() {
            self.clear_photo();
        }
        // The window's own two buttons, on the header card.
        let close = Rect::from_min_size(pos2(r.right() - 38.0 - 38.0, r.top() + 30.0), vec2(38.0, 28.0));
        if self.look.frame_button(ui, close, "close", true).on_hover_text(self.t("winClose")).clicked() {
            ui.ctx().send_viewport_cmd(ViewportCommand::Close);
        }
        let min = Rect::from_min_size(pos2(close.left() - 4.0 - 38.0, close.top()), vec2(38.0, 28.0));
        if self.look.frame_button(ui, min, "min", false).on_hover_text(self.t("winMin")).clicked() {
            ui.ctx().send_viewport_cmd(ViewportCommand::Minimized(true));
        }
    }

    /// The header card: the backdrop (the drawn one, or the owner's own picture), a shade from
    /// the left, the tab's title and the line under it.
    fn hero(&mut self, ui: &mut Ui, hero: Rect) {
        let p = ui.painter().clone();
        let radius = egui::CornerRadius::same(16);
        let full = Rect::from_min_max(pos2(0.0, 0.0), pos2(1.0, 1.0));
        if let Some(photo) = &self.photo {
            // (As WPF's UniformToFill: the picture fills the card, cut at its sides or its top
            // and bottom, centred.)
            let s = photo.size_vec2();
            let k = (hero.width() / s.x).max(hero.height() / s.y);
            let (uw, uh) = (hero.width() / k / s.x, hero.height() / k / s.y);
            let uv = Rect::from_center_size(pos2(0.5, 0.5), vec2(uw, uh));
            p.add(egui::epaint::RectShape::filled(hero, radius, Color32::WHITE).with_texture(photo.id(), uv));
            p.add(egui::epaint::RectShape::filled(hero, radius, Color32::WHITE).with_texture(self.photo_shade.id(), full));
        } else if let Some(t) = &self.backdrop {
            // (The scene of 1440 x 920 as wide as the card, from its top.)
            let k = hero.width() / 1440.0;
            let uv = Rect::from_min_max(pos2(0.0, 0.0), pos2(1.0, (hero.height() / k / 920.0).min(1.0)));
            p.add(egui::epaint::RectShape::filled(hero, radius, Color32::WHITE).with_texture(t.id(), uv));
        }
        p.add(egui::epaint::RectShape::filled(hero, radius, Color32::WHITE).with_texture(self.hero_shade.id(), full));
        p.rect_stroke(hero, radius, egui::Stroke::new(1.0, c("#1fffffff")), egui::StrokeKind::Inside);
        // The title: the tab's name in capitals, with a dark shade around it.
        let key = TABS.iter().find(|x| x.0 == self.tab).map(|x| x.1).unwrap_or("tabPlay");
        let title = self.t(key).to_uppercase();
        let tp = pos2(hero.left() + 30.0, hero.top() + 92.0);
        for k in 0..12 {
            let a = k as f32 / 12.0 * std::f32::consts::TAU;
            for (d, alpha) in [(2.0f32, 40u8), (5.0, 18), (9.0, 8)] {
                p.text(tp + vec2(a.cos() * d, a.sin() * d), Align2::LEFT_TOP, &title, look::cond(50.0), Color32::from_rgba_unmultiplied(0x12, 0x0a, 0x16, alpha));
            }
        }
        p.text(tp, Align2::LEFT_TOP, &title, look::cond(50.0), Color32::WHITE);
        let card = self.card_in_use().map(|c| c.name).or_else(|| self.facts.as_ref().and_then(|f| f.cards.first().map(|c| c.name.clone()))).unwrap_or_default();
        let sub = if card.is_empty() { self.t("heroSubBare") } else { self.tf("heroSub", &[&card]) };
        let sp = pos2(hero.left() + 32.0, hero.top() + 153.0);
        for (d, alpha) in [(1.0f32, 70u8), (2.5, 30)] {
            for k in 0..8 {
                let a = k as f32 / 8.0 * std::f32::consts::TAU;
                p.text(sp + vec2(a.cos() * d, a.sin() * d), Align2::LEFT_TOP, &sub, look::regular(14.0), Color32::from_rgba_unmultiplied(0x12, 0x0a, 0x16, alpha));
            }
        }
        p.text(sp, Align2::LEFT_TOP, &sub, look::regular(14.0), c("#f3dff0"));
    }

    /// The bottom: what is chosen in a line (or the session's state), the start line in two, the
    /// foot, and the start button.
    fn bottom(&mut self, ui: &mut Ui, r: Rect) {
        let x = r.left() + 256.0;
        let p = ui.painter().clone();
        let go = Rect::from_min_size(pos2(r.right() - 28.0 - 192.0, r.bottom() - 80.0), vec2(192.0, 51.0));
        let mut right = go.left() - 26.0;
        // (A session: its state in place of the summary, and "End" beside the start button.)
        let state = self.session.as_ref().map(|s| {
            if s.stopping.is_some() {
                self.t("runningStops")
            } else if !s.setting_up.is_empty() {
                self.tf("setupRunningNow", &[&fmt_time(s.began.elapsed().as_secs_f64()), &s.setting_up])
            } else if s.preparing && s.total > 0 {
                let t = self.tf("preparingOf", &[&s.step, &s.done.to_string(), &s.total.to_string(), &format!("{:.0}", s.done as f64 * 100.0 / s.total as f64), &fmt_time(s.began.elapsed().as_secs_f64())]);
                match s.left_secs() {
                    Some(left) => format!("{}  ·  {}", t, self.tf("stepLeft", &[&fmt_time(left as f64)])),
                    None => t,
                }
            } else if s.preparing {
                self.tf("preparingNow", &[&fmt_time(s.began.elapsed().as_secs_f64()), &crate::tabs::ellipsis(&s.last_line, 60)])
            } else if !s.spoke {
                self.tf("runningNoLines", &[&fmt_time(s.began.elapsed().as_secs_f64())])
            } else if s.readings.is_empty() {
                self.t("runningWait")
            } else {
                let mean = s.readings.iter().sum::<f64>() / s.readings.len() as f64;
                self.tf("runningNow", &[&format!("{:.1}", self.last_fps), &format!("{:.1}", mean), &fmt_time(s.began.elapsed().as_secs_f64())])
            }
        });
        if state.is_some() {
            let end = self.t("endRuntime");
            let w = self.look.quiet_width(ui, &end);
            let er = Rect::from_min_size(pos2(go.left() - 14.0 - w, go.center().y - 15.0), vec2(w, 30.0));
            if self.look.quiet(ui, er, "end", &end, true).clicked() {
                self.ask = Some(Ask::EndOwn);
            }
            right = er.left() - 14.0;
        }
        let width = right - x;
        let first = match &state {
            Some(s) => (s.clone(), c("#ffd166")),
            None => (self.summary(), c(look::FG)),
        };
        let one = |text: String, font: egui::FontId, col: Color32, rows: usize| {
            let mut job = egui::text::LayoutJob::simple(text, font, col, width);
            job.wrap.max_rows = rows;
            job.wrap.break_anywhere = rows > 1;
            job.wrap.overflow_character = Some('…');
            p.layout_job(job)
        };
        let y = r.bottom() - 96.0 + 12.0;
        p.galley(pos2(x, y), one(first.0, look::semibold(13.5), first.1, 1), Color32::WHITE);
        let line = self.start_line();
        let resp = ui.interact(Rect::from_min_size(pos2(x, y + 20.0), vec2(width, 28.0)), ui.id().with("startline"), egui::Sense::hover());
        p.galley(pos2(x, y + 21.0), one(line.clone(), look::mono(10.5), c("#dacfdf"), 2), Color32::WHITE);
        resp.on_hover_text(line);
        let mut fork = self.fork().map(|f| if f.release.is_empty() { f.name.clone() } else { format!("{} {}", f.name, f.release) }).unwrap_or_else(|| self.t("missing"));
        // (A Palmline package says its version: VERSION.)
        if let Some(v) = self.package().and_then(|p| crate::update::package_version(&p)) {
            fork = if store::palmline_edition() { v } else { format!("Palmline {}", v) };
        }
        let foot = self.tf("footLinux", &[&fork, LAUNCHER_VERSION, env!("CARGO_PKG_VERSION")]);
        p.galley(pos2(x, y + 50.0), one(foot, look::regular(11.0), fade(c(look::FG), 0.6), 1), Color32::WHITE);
        let can = self.session.is_none() && self.prog.is_some() && self.game_dir().is_some();
        if self.look.go(ui, go, "go", &self.t("start"), can).clicked() {
            self.start_title();
        }
    }

    pub fn summary(&self) -> String {
        let pl = plan::plan(&self.cfg, self.prog.as_ref(), &self.screen);
        let x = |s: &str| s.replace('x', "×");
        let mut parts = vec![if pl.series_s { "Series S".to_string() } else { "Series X".to_string() }];
        // (One upscaler is said: Palmline's where one runs (its mode with it), else DLSS of another
        // runtime, else the game's own.)
        let palm = self.prog.as_ref().map(|p| p.palmline).unwrap_or(false);
        let own = if palm { plan::host_switches(&self.cfg, &self.host()).0.into_iter().find(|(k, _)| k == "PALMLINE_UPSCALER").map(|(_, v)| v).filter(|v| v != "off") } else { None };
        let dlss = !palm && !self.cfg.dlss.is_empty() && plan::has_row(self.prog.as_ref(), "dlss");
        if plan::has_row(self.prog.as_ref(), "output") {
            parts.push(x(&pl.output));
            parts.push(self.tf("drawn", &[&x(&pl.drawn)]));
            if own.is_none() && !dlss {
                parts.push(if pl.upscaler == 7 { "FidelityFX".into() } else { self.t("sumUpscaler") });
            }
        }
        if let Some(up) = own {
            let mut name = match up.as_str() {
                "dlss" => "DLSS".to_string(),
                "fsr" => "FSR".into(),
                "xess" => "XeSS".into(),
                "dittosr" => "DittoSR".into(),
                _ => up.clone(),
            };
            if !self.cfg.dlss.is_empty() {
                name = format!("{} {}", name, self.t(&format!("dlss_{}", self.cfg.dlss)));
            }
            parts.push(self.tf("sumHost", &[&name]));
        } else if dlss {
            parts.push(format!("DLSS {}", self.t(&format!("dlss_{}", self.cfg.dlss))));
        }
        if !self.cfg.frame_gen.is_empty() && plan::has_row(self.prog.as_ref(), "frameGen") {
            parts.push(self.tf("sumFg", &[&self.cfg.frame_gen]));
        }
        if !self.cfg.frame_interval.is_empty() {
            parts.push(self.tf("sumUpTo", &[&format!("{:.0}", 1000.0 / self.cfg.frame_interval.parse::<f64>().unwrap_or(33.3).max(1.0))]));
        } else {
            parts.push(self.t("sum30"));
        }
        parts.push(self.tf("sumWindow", &[&x(&pl.window)]));
        parts.push(if self.cfg.ray_tracing { self.t("sumRtOn") } else { self.tf("sumRtOff", &[&self.cfg.ambient]) });
        if !self.cfg.panel {
            parts.push(self.t("sumNoPanel"));
        }
        parts.join("  ·  ")
    }

    // ---- The question card ----
    fn ask_card(&mut self, ui: &mut Ui, r: Rect) {
        let Some(ask) = &self.ask else { return };
        let (title, text, yes) = match ask {
            Ask::DeleteSave(n) => (self.tf("askDeleteTitle", &[n]), self.tf("askDelete", &["\n", &self.store.dir.join("saves-deleted").display().to_string()]), self.t("askDeleteYes")),
            Ask::Restore(i) => {
                let b = saves::backups(&self.backups_dir().join(self.key_name(&self.fork_key)));
                let (dir, m) = b.get(*i).cloned().unwrap_or_default();
                let to = self.fork_data().first().map(|p| p.display().to_string()).unwrap_or_default();
                (self.tf("askRestoreTitle", &[&m.made]), self.tf("askRestore", &[&m.files.len().to_string(), &dir.display().to_string(), &to, "\n"]), self.t("askRestoreYes"))
            }
            Ask::EndOwn => (self.t("askEndTitle"), self.tf("askEndOwn", &["", "\n", &self.cfg.stop_grace.to_string()]), self.t("askEndYes")),
            Ask::Install(k) => {
                let rel = self.releases.get(k).cloned().flatten().unwrap_or_default();
                let extra = if rel.sha256.is_empty() { self.t("askInstallNoSum") } else { self.tf("askInstallSum", &[&rel.sha256]) };
                (self.tf("askInstallTitle", &[&rel.name]), format!("{}\n\n{}", self.tf("askInstall", &[k, &rel.tag, &format!("{:.1}", rel.size as f64 / 1048576.0)]), extra), self.t("askInstallYes"))
            }
            Ask::RemoveFork(k) => (self.tf("askRemoveTitle", &[k]), self.t("askRemove"), self.t("askRemoveYes")),
            Ask::D3dc => {
                let dir = self.prog.as_ref().and_then(|p| p.file.parent().map(|d| d.display().to_string())).unwrap_or_default();
                (self.t("askD3dcTitle"), self.tf("askD3dc", &[&dir, "\n"]), self.t("askD3dcYes"))
            }
            Ask::Prepare(_) | Ask::PrepareFirst => {
                let verb = self.prepare_verb().unwrap_or_default();
                let first = matches!(ask, Ask::PrepareFirst);
                (self.t(if first { "askPrepareFirstTitle" } else { "askPrepareTitle" }), self.tf("askPrepare", &[&verb, "\n"]), self.t("askPrepareYes"))
            }
            Ask::FindGame(list, i) => {
                let (title, text) = self.find_game_ask(list, *i);
                (title, text, self.t("findGameYes"))
            }
            Ask::CleanSure => {
                let plan = self.clean_pending.clone().unwrap_or_default();
                (self.t("cleanSureTitle"), self.tf("cleanSure", &[&plan.extra.len().to_string(), &crate::gamefolder::size_text(plan.bytes, self.lang == "de"), &plan.game.display().to_string()]), self.t("cleanSureYes"))
            }
            Ask::CacheClear(what) => self.cache_ask(what),
            Ask::DllGet(ids) => (self.t("dllAskTitle"), self.dll_ask_text(ids), self.t("dllAskYes")),
            Ask::VoiceGet(ids) => (self.t("voiceGetTitle"), self.voice_ask_text(ids), self.t("voiceGetYes")),
            Ask::VoiceRemove => (self.t("voiceRemoveTitle"), self.voice_remove_text(), self.t("voiceRemoveYes")),
            Ask::LogReports => (self.t("lrAskTitle"), format!("{}\n\n{}", self.t("lrAskText"), self.t("lrAskNote")), self.t("lrAskYes")),
            Ask::PerfShare => (self.t("pfAskTitle"), format!("{}\n\n{}", self.t("pfAskText"), self.t("pfAskNote")), self.t("pfAskYes")),
            Ask::Avx2 => (self.t("avx2Title"), self.tf("avx2Ask", &["\n\n"]), self.t("avx2Yes")),
            Ask::GameBuild { file, version, supported, .. } => (self.t("buildTitle"), self.tf("buildAsk", &[file, version, supported, "\n\n"]), self.t("buildYes")),
            Ask::ForkUpdate { name, update, .. } => (
                self.tf("updAskTitle", &[name, &update.from, &update.to]),
                format!("{}\n\n{}\n\n{}", self.tf("updAskText", &[name, &update.from, &update.to]), self.t(&format!("updHow_{}", update.kind)), self.t("updAskWhere")),
                self.t("updAskGet"),
            ),
            Ask::ReplyAction(a) => (self.t("replyAskTitle"), self.t(&format!("replyAsk_{}", a)), self.t("replyAskYes")),
            Ask::GameFolder(text, file) => (self.t(if *file { "gameNotGameTitle" } else { "gameBadTitle" }), text.clone(), self.t("gameBadYes")),
            Ask::GameConfig { file, .. } => (self.t("configTitle"), self.tf("configAsk", &[file, "\n\n"]), self.t("configYes")),
            Ask::GameFiles(a) => {
                let (title, text, yes, _, _) = self.files_card_texts(a);
                (title, text, yes)
            }
        };
        // (A third button: the next copy found; "Don't ask again" of the question of an update;
        // "Start anyway" of damaged game files.)
        let next = match &self.ask {
            Some(Ask::FindGame(list, i)) if i + 1 < list.len() => Some(self.t("findGameNext")),
            Some(Ask::ForkUpdate { .. }) => Some(self.t("updAskNever")),
            Some(Ask::GameFiles(a)) => self.files_card_texts(a).4,
            _ => None,
        };
        let p = ui.painter().clone();
        p.rect_filled(r, egui::CornerRadius::ZERO, Color32::from_black_alpha(150));
        // (As high as its text needs.)
        let text_h = p.layout(text.clone(), look::regular(12.5), Color32::WHITE, 572.0).size().y;
        let card = Rect::from_center_size(r.center(), vec2(620.0, (text_h + 130.0).max(220.0)));
        let shadow = egui::epaint::Shadow { offset: [0, 0], blur: 36, spread: 0, color: fade(c(look::PINK), 0.4) };
        p.add(shadow.as_shape(card, egui::CornerRadius::same(16)));
        p.rect_filled(card, egui::CornerRadius::same(16), c("#fb1b1224"));
        p.rect_stroke(card, egui::CornerRadius::same(16), egui::Stroke::new(1.0, c("#99e2cce8")), egui::StrokeKind::Inside);
        p.text(card.min + vec2(24.0, 20.0), Align2::LEFT_TOP, &title, look::semibold(17.0), c(look::FG));
        self.look.para(ui, card.left() + 24.0, card.top() + 56.0, 572.0, &text, look::regular(12.5), fade(c(look::FG), 0.85));
        let no = match &self.ask {
            Some(Ask::GameFiles(a)) => self.files_card_texts(a).3,
            _ => self.t(match self.ask {
                Some(Ask::D3dc) => "askD3dcNo",
                Some(Ask::PrepareFirst) => "askPrepareFirstNo",
                Some(Ask::LogReports) => "lrAskNo",
                Some(Ask::PerfShare) => "pfAskNo",
                Some(Ask::GameBuild { .. }) => "buildNo",
                Some(Ask::GameConfig { .. }) => "configNo",
                Some(Ask::ForkUpdate { .. }) => "updAskPlay",
                _ => "askNo",
            }),
        };
        // (A question with one answer only, no "no": its button stands at the right.)
        let only = no.is_empty();
        let wy = self.look.quiet_width(ui, &yes).max(90.0);
        let wn = if only { -8.0 } else { self.look.quiet_width(ui, &no).max(90.0) };
        let yr = Rect::from_min_size(pos2(card.right() - 24.0 - wy - wn - 8.0, card.bottom() - 52.0), vec2(wy, 32.0));
        let nr = Rect::from_min_size(pos2(card.right() - 24.0 - wn, card.bottom() - 52.0), vec2(wn, 32.0));
        let yes_click = {
            let resp = ui.interact(yr, ui.id().with("ask-yes"), egui::Sense::click());
            self.look.glow_rect(ui, yr, 16.0, if resp.hovered() { 0.88 } else { 1.0 });
            p.text(yr.center(), Align2::CENTER_CENTER, &yes, look::semibold(12.5), Color32::WHITE);
            resp.clicked()
        };
        let no_click = !only && self.look.quiet(ui, nr, "ask-no", &no, true).clicked();
        let next_click = match &next {
            Some(n) => {
                let wx = self.look.quiet_width(ui, n).max(90.0);
                let xr = Rect::from_min_size(pos2(yr.left() - 8.0 - wx, yr.top()), vec2(wx, 32.0));
                self.look.quiet(ui, xr, "ask-next", n, true).clicked()
            }
            None => false,
        };
        if next_click {
            match self.ask.take() {
                Some(Ask::FindGame(list, i)) => self.ask = Some(Ask::FindGame(list, i + 1)),
                // ("Don't ask again": off for every fork, until the switch under Settings is on again; the start goes on.)
                Some(Ask::ForkUpdate { .. }) => {
                    self.cfg.fork_update_ask = false;
                    self.save_cfg();
                    self.say(&self.t("updNever"));
                    self.start_title();
                }
                Some(Ask::GameFiles(a)) => self.files_answer(a, "next"),
                _ => {}
            }
            return;
        }
        if yes_click {
            let ask = self.ask.take();
            match ask {
                Some(Ask::DeleteSave(n)) => self.delete_save(&n),
                Some(Ask::Restore(i)) => self.restore_backup(i),
                Some(Ask::EndOwn) => {
                    if let Some(s) = &mut self.session {
                        s.ask_stop();
                        let l = self.tf("stopAsked", &[&self.cfg.stop_grace.to_string()]);
                        self.say(&l);
                    }
                }
                Some(Ask::Install(k)) => self.install(&k),
                Some(Ask::D3dc) => self.start_now(),
                Some(Ask::Prepare(then)) => self.run_prepare(then),
                Some(Ask::PrepareFirst) => self.run_prepare(true),
                Some(Ask::FindGame(list, i)) => self.take_game(&list[i]),
                Some(Ask::CleanSure) => {
                    if let Some(plan) = self.clean_pending.take() {
                        self.clean_start(plan, None);
                    }
                }
                Some(Ask::CacheClear(what)) => self.clear_cache_asked(what),
                Some(Ask::DllGet(ids)) => self.fetch_dlls(ids),
                Some(Ask::VoiceGet(ids)) => self.fetch_voices(ids),
                Some(Ask::VoiceRemove) => self.remove_voices(),
                Some(Ask::LogReports) => self.set_log_reports(true),
                Some(Ask::PerfShare) => self.set_perf_share(true),
                Some(Ask::Avx2) => {
                    if let Some(f) = self.cfg.forks.get_mut(&self.fork_key) {
                        f.cpu_anyway = true;
                    }
                    self.save_cfg();
                    self.start_title();
                }
                Some(Ask::GameBuild { id, version, .. }) => {
                    if !id.is_empty() {
                        self.cfg.game_build_anyway = id;
                        self.save_cfg();
                        self.say(&self.tf("buildAnyway", &[&version]));
                        self.start_title();
                    }
                }
                Some(Ask::GameConfig { id, .. }) => {
                    if !id.is_empty() {
                        self.cfg.game_config_anyway = id;
                        self.save_cfg();
                        self.say(&self.t("configAnyway"));
                        self.start_title();
                    }
                }
                Some(Ask::ForkUpdate { key, name, update }) => self.get_update(&key, &name, &update),
                Some(Ask::ReplyAction(a)) => self.do_reply_action(&a),
                Some(Ask::GameFolder(..)) => {
                    let from = self.cfg.exe.clone();
                    self.open_browser(Pick::Game, &from);
                }
                Some(Ask::GameFiles(a)) => self.files_answer(a, "yes"),
                Some(Ask::RemoveFork(k)) => {
                    self.cfg.forks.remove(&k);
                    if self.fork_key == k {
                        self.cfg.runtime.clear();
                        self.set_runtime("");
                    }
                    self.fork_pick.clear();
                    self.save_cfg();
                }
                None => {}
            }
        } else if no_click {
            // (Not prepared first: started without, after the other question there may be.)
            let was_first = matches!(self.ask, Some(Ask::PrepareFirst));
            if matches!(self.ask, Some(Ask::Avx2)) {
                self.say(&self.t("avx2NotStarted"));
            }
            if let Some(Ask::GameBuild { version, .. }) = &self.ask {
                let l = self.tf("buildNotStarted", &[version]);
                self.say(&l);
            }
            if matches!(self.ask, Some(Ask::GameConfig { .. })) {
                self.say(&self.t("configNotStarted"));
            }
            if let Some(Ask::GameFiles(a)) = self.ask.take() {
                self.files_answer(a, "no");
            }
            // ("Play anyway": for that newer version the question does not come again; the start goes on.)
            let anyway = match &self.ask {
                Some(Ask::ForkUpdate { key, name, update }) => Some((key.clone(), name.clone(), update.to.clone())),
                _ => None,
            };
            self.ask = None;
            if was_first {
                self.start_checked();
            }
            if let Some((key, name, to)) = anyway {
                if let Some(f) = self.cfg.forks.get_mut(&key) {
                    f.update_skipped = to.clone();
                }
                self.save_cfg();
                self.say(&self.tf("updSkipped", &[&name, &to]));
                self.start_title();
            }
        }
    }

    pub fn delete_save(&mut self, name: &str) {
        if self.session.is_some() && self.cfg.save == name {
            return self.say(&self.t("sdRuns"));
        }
        match saves::delete_save(&self.saves_dir(), &self.store.dir.join("saves-deleted"), name) {
            Ok(to) => {
                self.say(&self.tf("saveDeleted", &[&to.display().to_string()]));
                if self.cfg.save == name {
                    self.cfg.save.clear();
                    self.save_cfg();
                }
                self.save_pick = None;
                self.add_history("save", "hSaveDelete", vec![name.into()]);
            }
            Err(e) => self.say(&format!("! {}", e)),
        }
    }
    pub fn restore_backup(&mut self, i: usize) {
        if self.session.is_some() {
            return self.say(&self.t("restoreRuns"));
        }
        let place = self.backups_dir().join(self.key_name(&self.fork_key));
        let list = saves::backups(&place);
        let Some((dir, m)) = list.get(i).cloned() else { return };
        let Some(data) = self.fork_data().into_iter().next() else { return self.say(&self.t("restoreNoData")) };
        if let Some(g) = self.game_dir() {
            if store::within(&data, &g) {
                return self.say(&self.tf("restoreInGame", &[&data.display().to_string()]));
            }
        }
        match saves::restore(&dir, &m, &data, &place, self.cfg.backup_keep as usize) {
            Ok(n) => {
                self.say(&self.tf("restoreDone", &[&m.made, &n.to_string(), &data.display().to_string()]));
                self.add_history("save", "histRestore", vec![m.made.clone()]);
            }
            Err(e) => self.say(&self.tf("restoreFailed", &[&e])),
        }
    }

    // ---- The folder browser ----
    pub fn open_browser(&mut self, purpose: Pick, from: &str) {
        let files = matches!(purpose, Pick::Game | Pick::ImportZip | Pick::ModZip | Pick::Background);
        let mut dir = PathBuf::from(from.trim());
        while !dir.as_os_str().is_empty() && !dir.is_dir() {
            dir = dir.parent().map(|p| p.to_path_buf()).unwrap_or_default();
        }
        if dir.as_os_str().is_empty() {
            dir = store::home();
        }
        let mut b = Browser { purpose, typed: dir.display().to_string(), dir, entries: vec![], files };
        read_dir_into(&mut b);
        self.browser = Some(b);
    }

    fn browser_card(&mut self, ui: &mut Ui, r: Rect) {
        let p = ui.painter().clone();
        p.rect_filled(r, egui::CornerRadius::ZERO, Color32::from_black_alpha(150));
        let card = Rect::from_center_size(r.center(), vec2(760.0, 560.0));
        p.rect_filled(card, egui::CornerRadius::same(14), c("#1b1224"));
        p.rect_stroke(card, egui::CornerRadius::same(14), egui::Stroke::new(1.0, c("#fd8ab4")), egui::StrokeKind::Inside);
        let Some(mut b) = self.browser.take() else { return };
        let title = match b.purpose {
            Pick::Game => self.t("pickGame"),
            Pick::Fork => self.t("pickRuntime"),
            Pick::InstallDir => self.t("pickInstall"),
            Pick::ImportZip => self.t("importPick"),
            Pick::ImportDir => self.t("importDirPick"),
            Pick::ExportZip => self.t("exportPick"),
            Pick::DlssDir => self.t("dlssPick"),
            Pick::ModZip => self.t("modsInstallZipTitle"),
            Pick::ModDir => self.t("modsInstallDirTitle"),
            Pick::Background => self.t("bgPickTitle"),
            Pick::CleanDir => self.t("cleanPick"),
            Pick::RadioPiper => self.t("radioBrowsePiper"),
            Pick::RadioVoices => self.t("radioBrowseVoices"),
        };
        p.text(card.min + vec2(22.0, 18.0), Align2::LEFT_TOP, &title, look::semibold(15.0), c(look::FG));
        let field = Rect::from_min_size(card.min + vec2(22.0, 50.0), vec2(card.width() - 44.0 - 60.0, 30.0));
        let resp = self.look.field(ui, field, "browse-path", &mut b.typed, "");
        let go_r = Rect::from_min_size(pos2(field.right() + 8.0, field.top()), vec2(52.0, 30.0));
        if self.look.quiet(ui, go_r, "browse-go", "↵", true).clicked() || (resp.lost_focus() && ui.input(|i| i.key_pressed(egui::Key::Enter))) {
            let t = PathBuf::from(b.typed.trim());
            if t.is_dir() {
                b.dir = t;
                read_dir_into(&mut b);
            }
        }
        let list = Rect::from_min_max(card.min + vec2(22.0, 90.0), pos2(card.right() - 22.0, card.bottom() - 64.0));
        p.rect_filled(list, egui::CornerRadius::same(8), c("#1a1121"));
        let mut go_to: Option<PathBuf> = None;
        let mut chosen: Option<PathBuf> = None;
        ui.scope_builder(egui::UiBuilder::new().max_rect(list.shrink(6.0)), |ui| {
            egui::ScrollArea::vertical().id_salt("browse-list").auto_shrink([false, false]).show(ui, |ui| {
                if let Some(up) = b.dir.parent() {
                    let (rr, resp) = ui.allocate_exact_size(vec2(ui.available_width(), 24.0), egui::Sense::click());
                    if resp.hovered() {
                        ui.painter().rect_filled(rr, egui::CornerRadius::same(4), c("#2e2038"));
                    }
                    ui.painter().text(rr.left_center() + vec2(8.0, 0.0), Align2::LEFT_CENTER, "⬑  ..", look::regular(12.5), c(look::FG));
                    if resp.clicked() {
                        go_to = Some(up.to_path_buf());
                    }
                }
                for (name, is_dir) in &b.entries {
                    let (rr, resp) = ui.allocate_exact_size(vec2(ui.available_width(), 24.0), egui::Sense::click());
                    if resp.hovered() {
                        ui.painter().rect_filled(rr, egui::CornerRadius::same(4), c("#2e2038"));
                    }
                    let mark = if *is_dir { "▸  " } else { "    " };
                    ui.painter().text(rr.left_center() + vec2(8.0, 0.0), Align2::LEFT_CENTER, format!("{}{}", mark, name), look::regular(12.5), if *is_dir { c(look::FG) } else { c("#ffd98a") });
                    if resp.clicked() || resp.double_clicked() {
                        if *is_dir {
                            go_to = Some(b.dir.join(name));
                        } else {
                            chosen = Some(b.dir.join(name));
                        }
                    }
                }
            });
        });
        if let Some(d) = go_to {
            b.dir = d;
            b.typed = b.dir.display().to_string();
            read_dir_into(&mut b);
        }
        let here = self.t("pickHere");
        let cancel = self.t("stop");
        let wh = self.look.quiet_width(ui, &here);
        let wc = self.look.quiet_width(ui, &cancel);
        let y = card.bottom() - 48.0;
        let folder_ok = !b.files || b.purpose == Pick::Game;
        if folder_ok && self.look.quiet(ui, Rect::from_min_size(pos2(card.right() - 22.0 - wc - 8.0 - wh, y), vec2(wh, 31.0)), "browse-here", &here, true).clicked() {
            chosen = Some(b.dir.clone());
        }
        if self.look.quiet(ui, Rect::from_min_size(pos2(card.right() - 22.0 - wc, y), vec2(wc, 31.0)), "browse-cancel", &cancel, true).clicked() {
            return;
        }
        p.text(pos2(card.left() + 22.0, y + 8.0), Align2::LEFT_TOP, self.t(if b.files { "pickHintFile" } else { "pickHintFolder" }), look::regular(11.0), fade(c(look::FG), 0.6));
        if let Some(path) = chosen {
            self.picked(b.purpose, path);
        } else {
            self.browser = Some(b);
        }
    }

    fn picked(&mut self, purpose: Pick, path: PathBuf) {
        let s = path.display().to_string();
        match purpose {
            Pick::Game => {
                // (A folder chosen: the title's executable in it, where there is one. A folder that
                // is not the game's is not taken: said, and asked about.)
                let exe = if path.is_dir() { crate::gamefolder::find_name(&path, crate::gamefolder::GAME_PROGRAM).unwrap_or_else(|| path.join(crate::gamefolder::GAME_PROGRAM)) } else { path.clone() };
                let chosen = if exe.is_file() { exe.display().to_string() } else { s };
                let check = self.game_check(&chosen);
                if !check.ok() {
                    let text = self.game_folder_text(&check);
                    let want = self.game_folder_want(&check);
                    self.say(&format!("✗ {} {} {}", text, want, self.t("gameBadNotTaken")));
                    self.ask = Some(Ask::GameFolder(format!("{}\n\n{} {}", text, want, self.t("gameBadNotTaken")), check.not_the_file()));
                    return;
                }
                self.cfg.exe = chosen;
                self.save_cfg();
            }
            Pick::Fork => {
                self.cfg.runtime = s.clone();
                self.set_runtime(&s);
                if self.prog.is_none() {
                    self.say(&self.t("noBuildFound"));
                }
                self.save_cfg();
            }
            Pick::InstallDir => {
                self.cfg.install_dir = s;
                self.save_cfg();
            }
            Pick::DlssDir => {
                // (Only a folder with one of the DLLs is taken, nvngx_dlss.dll or libxess.dll;
                // nothing is copied out of it.)
                let find = |name: &str| std::fs::read_dir(&path).ok().and_then(|rd| rd.flatten().map(|e| e.path()).find(|f| f.is_file() && f.file_name().map(|n| n.to_string_lossy().eq_ignore_ascii_case(name)).unwrap_or(false)));
                let (dlss, xess) = (find(plan::DLSS_DLL), find(plan::XESS_DLL));
                if let Some(f) = &dlss {
                    self.cfg.dlss_dll = f.display().to_string();
                    self.say(&self.tf("dlssChosen", &[&f.display().to_string()]));
                }
                if let Some(f) = &xess {
                    self.cfg.xess_dll = f.display().to_string();
                    self.say(&self.tf("xessChosen", &[&f.display().to_string()]));
                }
                if dlss.is_none() && xess.is_none() {
                    self.say(&self.tf("dlssNotInFolder", &[&s]));
                } else {
                    self.save_cfg();
                }
            }
            Pick::ImportZip => {
                let name = path.file_stem().map(|n| n.to_string_lossy().into_owned()).unwrap_or_else(|| "import".into());
                let mut to = self.saves_dir().join(&name);
                let mut n = 1;
                while to.exists() {
                    n += 1;
                    to = self.saves_dir().join(format!("{} {}", name, n));
                }
                let _ = std::fs::create_dir_all(self.saves_dir());
                match saves::import_zip(&path, &to) {
                    Ok(k) => {
                        let nm = to.file_name().map(|x| x.to_string_lossy().into_owned()).unwrap_or_default();
                        self.say(&self.tf("importDone", &[&nm, &k.to_string()]));
                        self.repair_save(&nm, false);
                        self.save_pick = Some(nm);
                    }
                    Err(e) => self.say(&self.tf("importFailed", &[&s, &e])),
                }
            }
            Pick::ImportDir => {
                let mut name = store::safe_name(&saves::import_name(&path));
                if name.is_empty() {
                    name = "import".into();
                }
                let mut to = self.saves_dir().join(&name);
                let mut n = 1;
                while to.exists() {
                    n += 1;
                    to = self.saves_dir().join(format!("{} {}", name, n));
                }
                let _ = std::fs::create_dir_all(self.saves_dir());
                let (id, _, _) = self.game_title();
                match saves::import_dir(&path, &to, &id, 20000, 2 << 30) {
                    Ok((k, _, _)) => {
                        let nm = to.file_name().map(|x| x.to_string_lossy().into_owned()).unwrap_or_default();
                        self.say(&self.tf("importDirDone", &[&nm, &k.to_string(), &s]));
                        self.repair_save(&nm, false);
                        self.save_pick = Some(nm);
                    }
                    Err(e) => {
                        let why = self.tf(e.0, &[&e.1]);
                        self.say(&self.tf("importDirFailed", &[&s, &why]));
                    }
                }
            }
            Pick::ModZip | Pick::ModDir => self.mods_install(path),
            Pick::Background => self.set_photo(&path),
            Pick::CleanDir => {
                if let Some(a) = self.clean.as_mut() {
                    a.to = s;
                    a.bad = false;
                }
            }
            Pick::RadioPiper => {
                self.cfg.radio_piper = s;
                self.save_cfg();
            }
            Pick::RadioVoices => {
                self.cfg.radio_voices = s;
                self.save_cfg();
            }
            Pick::ExportZip => {
                if let Some(name) = self.save_pick.clone().filter(|n| !n.is_empty()) {
                    let zip = path.join(format!("{}.zip", store::safe_name(&name)));
                    match saves::export_zip(&self.save_data(&name), &zip) {
                        Ok(0) => self.say(&self.tf("exportNone", &[&name])),
                        Ok(k) => self.say(&self.tf("exportDone", &[&name, &k.to_string(), &zip.display().to_string()])),
                        Err(e) => self.say(&self.tf("exportFailed", &[&name, &e])),
                    }
                }
            }
        }
    }
}

fn read_dir_into(b: &mut Browser) {
    let mut v: Vec<(String, bool)> = std::fs::read_dir(&b.dir)
        .map(|rd| {
            rd.flatten()
                .filter_map(|e| {
                    let n = e.file_name().to_string_lossy().into_owned();
                    if n.starts_with('.') {
                        return None;
                    }
                    let d = e.path().is_dir();
                    let low = n.to_lowercase();
                    let keep = d || (b.files && match b.purpose {
                        Pick::ModZip => low.ends_with(".zip") || low.ends_with(".dll") || low.ends_with(".asi"),
                        Pick::Background => low.ends_with(".png") || low.ends_with(".jpg") || low.ends_with(".jpeg"),
                        _ => low.ends_with(".exe") || low.ends_with(".zip"),
                    });
                    keep.then_some((n, d))
                })
                .collect()
        })
        .unwrap_or_default();
    v.sort_by(|a, b2| b2.1.cmp(&a.1).then(a.0.to_lowercase().cmp(&b2.0.to_lowercase())));
    b.entries = v;
}
