// The tabs: FIRST STEPS, PLAY, FORKS, SAVES, PC CHECK, HISTORY, laid out as the Windows
// launcher's are (its XAML in launcher.ps1), on the window of 1440 x 960.

use crate::app::{fmt_time, App, Ask, Pick, PrepStep, Sub, Tab, SUBS};
use crate::controls::{self, Side};
use crate::look::{self, c, fade};
use crate::net;
use crate::plan;
use crate::saves;
use crate::store::{self, Fork};
use eframe::egui::{self, pos2, vec2, Align2, Color32, Rect, Ui};
use std::path::PathBuf;

const TOP: f32 = 228.0;
const BOTTOM: f32 = 100.0;

/// The rows of PICTURE and LIGHT: their key and the values they offer (as on Windows).
fn options(key: &str) -> &'static [&'static str] {
    match key {
        "output" => &["", "3840x2160", "2560x1440", "1920x1080", "1664x936", "1280x720"],
        "renderScale" => &["", "0.5", "0.6", "0.75", "0.85", "1.0"],
        // (The upscaler: one list of the game's own two and Palmline's, kept as the two settings
        // before it: plan::scaler_entry, plan::pick_scaler.)
        "scaler" => &["game", "fidelity", "dlss", "fsr", "xess", "dittosr"],
        "frameInterval" => &["", "16.667"],
        "windowMax" => &["screen", "3840x2160", "2560x1440", "1920x1080", "1280x720"],
        // (The substitute light's strength: never off, so it starts at 0.2.)
        "ambient" => &["0.2", "0.4", "0.6", "0.8", "1"],
        "ambientAir" => &["0", "1", "1.5", "2", "3"],
        "dlss" => &["", "dlaa", "quality", "balanced", "performance"],
        "frameGen" => &["", "2", "3", "4"],
        // (Palmline's own upscalers' mode and frame generation: off unless chosen.)
        "upscaleMode" => &["", "dlaa", "ultraquality", "quality", "balanced", "performance", "ultraperformance"],
        "frameGenerator" => &["", "dlss", "fsr", "mvfg", "ditto", "xess"],
        "reflex" => &["", "off", "on", "boost"],
        "dlssPreset" => &["", "J", "K", "L", "M"],
        "threadPriorities" => &["", "on", "off"],
        // (Palmline's budgets in MB, and the game's language: '' = the program's own choice.)
        "streamBudget" => &["", "1024", "2048", "3072", "4096", "6144"],
        "cardBudget" => &["", "4096", "6144", "8192", "10240", "12288"],
        "gameLang" => &["", "en-US", "de-DE", "fr-FR", "es-ES", "it-IT", "pt-BR", "ja-JP"],
        "warmLoad" => &["full", "gentle", "background"],
        _ => &[],
    }
}
/// The keys of the rows whose texts are made of their key (key.title, key.text).
#[cfg_attr(not(test), allow(dead_code))]
pub const ROWS: &[&str] = &[
    "output", "renderScale", "scaler", "frameInterval", "windowMax", "ambient", "ambientAir", "dlss", "frameGen", "streamBudget", "cardBudget", "gameLang", "warmLoad", "upscaleMode", "frameGenerator", "reflex", "dlssPreset", "threadPriorities",
];

pub fn open_folder(p: &std::path::Path) {
    let _ = std::fs::create_dir_all(p);
    let mut cmd = std::process::Command::new("xdg-open");
    cmd.arg(p);
    crate::session::clean_env(&mut cmd);
    let _ = cmd.spawn();
}

impl App {
    fn get(&self, key: &str) -> String {
        let c = &self.cfg;
        match key {
            "output" => c.output.clone(),
            "renderScale" => c.render_scale.clone(),
            "scaler" => plan::scaler_entry(c, self.prog.as_ref()),
            "frameInterval" => c.frame_interval.clone(),
            "windowMax" => c.window_max.clone(),
            "ambient" => c.ambient.clone(),
            "ambientAir" => c.ambient_air.clone(),
            "dlss" => c.dlss.clone(),
            "frameGen" => c.frame_gen.clone(),
            "streamBudget" => c.stream_budget.clone(),
            "cardBudget" => c.card_budget.clone(),
            "gameLang" => c.game_lang.clone(),
            "warmLoad" => c.warm_load.clone(),
            "upscaleMode" => c.dlss.clone(),
            "frameGenerator" => c.frame_generator.clone(),
            "reflex" => c.reflex.clone(),
            "dlssPreset" => c.dlss_preset.clone(),
            "threadPriorities" => c.thread_priorities.clone(),
            _ => String::new(),
        }
    }
    fn set(&mut self, key: &str, v: &str) {
        let v = v.to_string();
        let c = &mut self.cfg;
        match key {
            "output" => c.output = v,
            "renderScale" => c.render_scale = v,
            "scaler" => plan::pick_scaler(c, &v),
            "frameInterval" => c.frame_interval = v,
            "windowMax" => c.window_max = v,
            "ambient" => c.ambient = crate::plan::light_strength(&v),
            "ambientAir" => c.ambient_air = v,
            "dlss" => c.dlss = v,
            "frameGen" => c.frame_gen = v,
            "streamBudget" => c.stream_budget = v,
            "cardBudget" => c.card_budget = v,
            "gameLang" => c.game_lang = v,
            "warmLoad" => c.warm_load = v,
            "upscaleMode" => c.dlss = v,
            "frameGenerator" => c.frame_generator = v,
            "reflex" => c.reflex = v,
            "dlssPreset" => c.dlss_preset = v,
            "threadPriorities" => c.thread_priorities = v,
            _ => {}
        }
        // (Which profile that is.)
        if c.profile != "s" {
            c.profile = plan::profile_of(c);
        }
        self.save_cfg();
    }
    fn chip_label(&self, key: &str, v: &str) -> String {
        let x = |s: &str| s.replace('x', "×");
        match (key, v) {
            ("output", "") => self.t("console"),
            ("renderScale", "") => self.t("gameScale"),
            ("scaler", "game") => self.t("scalerGame"),
            ("scaler", "fidelity") => self.t("scalerFidelity"),
            ("frameInterval", "") => self.t("pace30"),
            ("frameInterval", "16.667") => self.t("upTo60"),
            ("frameInterval", "0") => self.t("uncapped"),
            ("frameInterval", ms) => self.tf("upToN", &[&format!("{:.0}", 1000.0 / ms.parse::<f64>().unwrap_or(33.333).max(0.1))]),
            ("reflex", "off") => self.t("off"),
            ("scaler", "dlss") | ("frameGenerator", "dlss") => "DLSS".into(),
            ("scaler", "fsr") | ("frameGenerator", "fsr") => "FSR".into(),
            ("scaler", "dittosr") | ("frameGenerator", "ditto") => "DittoSR".into(),
            ("scaler", "xess") | ("frameGenerator", "xess") => "XeSS".into(),
            ("frameGenerator", "mvfg") => "MVFG".into(),
            ("upscaleMode", "") | ("frameGenerator", "") | ("reflex", "") | ("dlssPreset", "") => self.t("palmOwn"),
            ("upscaleMode", m) => self.t(&format!("dlss_{}", m)),
            ("reflex", "on") => self.t("ctlOn"),
            ("reflex", "boost") => "Boost".into(),
            ("threadPriorities", "") => self.t("prioAuto"),
            ("threadPriorities", "on") => self.t("ctlOn"),
            ("threadPriorities", "off") => self.t("off"),
            ("windowMax", "screen") => self.tf("screenSize", &[&x(&self.screen)]),
            ("ambientAir", "0") | ("dlss", "") | ("frameGen", "") => self.t("off"),
            ("dlss", d) => self.t(&format!("dlss_{}", d)),
            ("frameGen", n) => format!("{}×", n),
            ("streamBudget", "") | ("cardBudget", "") => self.t("ownChoice"),
            ("streamBudget", mb) | ("cardBudget", mb) => {
                let gb = format!("{} GB", mb.parse::<f64>().unwrap_or(0.0) / 1024.0);
                if self.lang == "de" { gb.replace('.', ",") } else { gb }
            }
            ("gameLang", "") => self.t("langSystem"),
            ("gameLang", tag) => tag.to_string(),
            ("warmLoad", l) => self.t(&format!("load_{}", l)),
            ("renderScale", s) => format!("{:.0} %", s.parse::<f64>().unwrap_or(0.0) * 100.0),
            ("output", s) | ("windowMax", s) => x(s),
            (_, s) => {
                let n = s.parse::<f64>().map(|f| format!("{:.1}", f)).unwrap_or_else(|_| s.to_string());
                if self.lang == "de" { n.replace('.', ",") } else { n }
            }
        }
    }

    /// A row of choices: title, a note at its right, what it does, its chips. The height taken.
    fn choice_row(&mut self, ui: &mut Ui, x: f32, y: f32, w: f32, key: &str, note: &str, enabled: bool, say: bool) -> f32 {
        let op = if enabled { 1.0 } else { 0.5 };
        let p = ui.painter().clone();
        let title = self.t(&format!("{}.title", key));
        let tr = p.text(pos2(x, y), Align2::LEFT_TOP, &title, look::semibold(13.5), fade(c(look::FG), op));
        self.look.mark(ui, tr, "row", &title, &self.t(&format!("{}.text", key)));
        *self.look.context.borrow_mut() = title.clone();
        if !note.is_empty() {
            p.text(pos2(x + w, y + 3.0), Align2::RIGHT_TOP, note, look::regular(11.5), c("#ffb27a"));
        }
        let mut h = 22.0;
        if say {
            h += self.look.para(ui, x, y + 21.0, w, &self.t(&format!("{}.text", key)), look::regular(11.0), fade(c(look::FG), 0.7 * op)) + 6.0;
        }
        let cur = self.get(key);
        let offered = self.offered(key);
        let items: Vec<(String, bool)> = offered.iter().map(|v| (self.chip_label(key, v), plan_same(&cur, v))).collect();
        // (XeSS greyed out while no libxess.dll is found, its frame generation while libxess_fg.dll and
        // libxell.dll are not beside it; it is offered on every card.)
        let xess_there = match key {
            "scaler" => cur == "xess" || self.host().xess.is_some(),
            "frameGenerator" => cur == "xess" || self.host().xess_fg,
            _ => true,
        };
        let each: Vec<bool> = offered.iter().map(|v| enabled && (v != "xess" || xess_there)).collect();
        let (clicked, ch) = self.look.chips_each(ui, x, y + h, w, key, &items, &each);
        if let Some(i) = clicked {
            self.set(key, &offered[i]);
        }
        h + ch + 6.0
    }
    /// The values a row offers: its own, without DLSS where the card is none of NVIDIA's, and the
    /// value set where it is none of them (one Palmline's F1 menu chose: 120 fps, 3440×1440, …).
    /// The upscaler's list: the game's own always, its FidelityFX where the program has the game's
    /// switch, Palmline's where it has those.
    fn offered(&self, key: &str) -> Vec<String> {
        let nvidia = self.card_in_use().map(|c| c.kind() == "nvidia").unwrap_or(false);
        let cur = self.get(key);
        let (title, own) = (plan::has_row(self.prog.as_ref(), "upscaler"), plan::has_row(self.prog.as_ref(), "hostUpscaler"));
        let mut v: Vec<String> = options(key)
            .iter()
            .map(|s| s.to_string())
            .filter(|s| !(s == "dlss" && !nvidia && cur != "dlss" && (key == "scaler" || key == "frameGenerator")))
            .filter(|s| key != "scaler" || s == "game" || (s == "fidelity" && title) || (s != "fidelity" && own))
            .collect();
        if !cur.is_empty() && !v.iter().any(|x| plan_same(x, &cur)) && !matches!(key, "ambient") {
            v.push(cur);
        }
        v
    }

    /// The box of lines: what the steps and the session said.
    pub fn lines_box(&mut self, ui: &mut Ui, r: Rect) {
        ui.painter().rect_filled(r, egui::CornerRadius::same(10), c("#150d1c"));
        ui.painter().rect_stroke(r, egui::CornerRadius::same(10), egui::Stroke::new(1.0, c("#2c2034")), egui::StrokeKind::Inside);
        let lines = self.lines.clone();
        ui.scope_builder(egui::UiBuilder::new().max_rect(r.shrink2(vec2(10.0, 8.0))), |ui| {
            egui::ScrollArea::vertical().id_salt(("lines", r.left() as i32)).auto_shrink([false, false]).stick_to_bottom(true).show(ui, |ui| {
                ui.spacing_mut().item_spacing.y = 1.0;
                for l in &lines {
                    let col = if l.starts_with('!') || l.contains('✗') { c("#ff8a8a") } else if l.contains('⚠') { c("#ffd166") } else { fade(c(look::FG), 0.88) };
                    ui.add(egui::Label::new(egui::RichText::new(l).font(look::regular(11.5)).color(col)).wrap());
                }
            });
        });
    }

    /// The room of a tab: right of the sidebar, under the header card, over the start line.
    pub fn area(&self, r: Rect) -> Rect {
        Rect::from_min_max(pos2(r.left() + 256.0, r.top() + TOP), pos2(r.right() - 24.0, r.bottom() - BOTTOM))
    }

    // ================= PLAY =================
    /// PLAY in parts, each a tab of its own: playing (the save profile, its story, its time and
    /// frame rate, whether all is ready), then the settings by kind.
    pub fn play_tab(&mut self, ui: &mut Ui, r: Rect) {
        let a = self.area(r);
        let mut x = a.left() + 4.0;
        for (sub, key, name) in SUBS {
            let label = self.t(key);
            let (resp, w) = self.look.subtab(ui, x, a.top() - 6.0, &format!("sub-{}", name), &label, self.sub == *sub);
            if resp.clicked() {
                self.sub = *sub;
            }
            x += w + 6.0;
        }
        self.play_body(ui, r);
    }
    /// The part of PLAY chosen, under its tabs.
    pub fn play_body(&mut self, ui: &mut Ui, r: Rect) {
        let a = self.area(r);
        let body = Rect::from_min_max(pos2(a.left(), a.top() + 34.0), a.max);
        match self.sub {
            Sub::Play => self.sub_play(ui, body),
            Sub::Picture => self.sub_picture(ui, body),
            Sub::Performance => self.sub_performance(ui, body),
            Sub::Controls => self.sub_controls(ui, body),
            Sub::Radio => self.sub_radio(ui, body),
            Sub::Preparation => self.sub_preparation(ui, body),
            Sub::Advanced => self.sub_advanced(ui, body),
        }
    }

    /// Two cards side by side: the first `left` wide.
    fn two_cards(&self, ui: &mut Ui, body: Rect, left: f32) -> (Rect, Rect) {
        let l = Rect::from_min_size(body.min, vec2(left, body.height()));
        let rr = Rect::from_min_max(pos2(l.right() + 16.0, body.top()), body.max);
        self.look.card(ui, l);
        self.look.card(ui, rr);
        (l, rr)
    }

    /// The newest slot of a save profile ('' = the runtime's own data in its prefix), read again
    /// every 15 s at most.
    pub fn slot_of(&self, save: &str) -> Option<saves::Slot> {
        let key = format!("{}|{}", self.fork_key, save);
        if let Some((at, s)) = self.slots.borrow().get(&key) {
            if at.elapsed() < std::time::Duration::from_secs(15) {
                return s.clone();
            }
        }
        let dirs = if save.is_empty() { self.fork_data() } else { vec![self.save_data(save)] };
        let s = dirs.iter().filter_map(|d| saves::newest_slot(d)).max_by_key(|s| s.time);
        self.slots.borrow_mut().insert(key, (std::time::Instant::now(), s.clone()));
        s
    }
    /// A slot said short: its mission, how far the story is, the day.
    pub fn slot_text(&self, s: &saves::Slot) -> String {
        let title = if s.title.is_empty() { self.t("slotNoTitle") } else { s.title.clone() };
        let pct = format!("{:.1} %", s.percent);
        let pct = if self.lang == "de" { pct.replace('.', ",") } else { pct };
        let day = if s.time > 0 { store::format_time(s.time, if self.lang == "de" { "%d.%m." } else { "%b %d" }) } else { String::new() };
        [title, pct, day].into_iter().filter(|p| !p.is_empty()).collect::<Vec<_>>().join(" · ")
    }
    /// The time played and the mean frame rate with a save profile and the fork in use, from the
    /// history (the steady mean without the warm-up, where it was kept): seconds, mean, sessions.
    pub fn profile_stats(&self, save: &str) -> (u64, Option<f64>, usize) {
        let name = self.fork().map(|f| f.name.clone()).unwrap_or_default();
        let (mut secs, mut sum, mut weight, mut n) = (0u64, 0.0f64, 0.0f64, 0usize);
        for h in self.history.iter().filter(|h| h.key == "histSession") {
            let v = |i: usize| h.values.get(i).map(|s| s.as_str()).unwrap_or("");
            let same_fork = if !v(12).is_empty() { v(12) == self.fork_key } else { v(0) == name };
            if !same_fork || v(10) != save {
                continue;
            }
            let s = v(1).parse::<u64>().unwrap_or(0);
            if s < 86400 {
                secs += s;
            }
            let readings = v(3).parse::<f64>().unwrap_or(0.0);
            let mean = if !v(11).is_empty() { v(11) } else { v(2) }.parse::<f64>().ok().filter(|m| *m > 0.0);
            if let (Some(m), true) = (mean, readings > 0.0) {
                sum += m * readings;
                weight += readings;
                n += 1;
            }
        }
        (secs, (weight > 0.0).then(|| sum / weight), n)
    }
    /// Whether the shaders and pipelines of this build are made, line by line, with their colour.
    pub fn ready_lines(&self) -> Vec<(String, Color32)> {
        let mut v = Vec::new();
        let (green, yellow, quiet) = (c("#7dffb0"), c("#ffd166"), fade(c(look::FG), 0.75));
        if let Some(verb) = self.prepare_verb() {
            v.push(match self.prepared().1 {
                Some(when) => (self.tf("preparedYes", &[&verb, &when]), green),
                None if self.cfg.prepare_on_play => (self.tf("shadersOnPlay", &[&verb]), quiet),
                None => (self.tf("preparedNo", &[&verb]), yellow),
            });
        }
        if self.can_warm() {
            v.push(match self.warmed() {
                Some(when) => (self.tf("pipesWarmed", &[&when]), green),
                _ if self.cfg.prepare_on_play => (self.t("pipesOnPlay"), quiet),
                _ => (self.t("pipesNot"), yellow),
            });
        }
        if self.help_busy {
            v.push((self.t("helpAskingShort"), quiet));
        }
        if v.is_empty() && self.prog.is_some() {
            v.push((self.t("readyNothingToBuild"), quiet));
        }
        // (A shader cache that is very full: NVIDIA's at 10 GB, a runtime's by its measure.)
        for w in self.cache_warnings() {
            v.push((w, yellow));
        }
        v
    }

    /// The main part: playing. On the left the save (a list of the profiles, each with its newest
    /// slot), how far its story is, the time played and the frame rate with it; on the right
    /// whether all is ready, and what is happening.
    fn sub_play(&mut self, ui: &mut Ui, body: Rect) {
        let left_w = ((body.width() - 16.0) * 780.0 / 1376.0).round();
        let (l, rc) = self.two_cards(ui, body, left_w);
        let (x, w) = (l.left() + 22.0, l.width() - 44.0);
        let mut y = l.top() + 16.0;
        // (Messages of the project's team about a log report: reports_ui.rs.)
        y += self.replies_banner(ui, x, y, w);
        // SAVE, with "Manage…" at its right.
        let manage = self.t("saveManage");
        let mw = self.look.quiet_width(ui, &manage);
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - mw, y), vec2(mw, 30.0)), "save-manage", &manage, true).clicked() {
            self.tab = Tab::Saves;
        }
        self.look.head(ui, x, y + 8.0, &self.t("hSave"));
        y += 39.0;
        let names = saves::list(&self.saves_dir());
        if !self.cfg.save.is_empty() && !names.contains(&self.cfg.save) {
            let gone = self.cfg.save.clone();
            self.cfg.save.clear();
            let line = self.tf("saveGone", &[&gone, &self.t("saveOwn")]);
            self.say(&line);
            self.save_cfg();
        }
        let with_slot = |me: &Self, name: String, save: &str| match me.slot_of(save) {
            Some(s) => format!("{}   —   {}", name, me.slot_text(&s)),
            None => name,
        };
        let mut items = vec![(with_slot(self, self.t("saveOwn"), ""), self.cfg.save.is_empty())];
        for n in &names {
            items.push((with_slot(self, n.clone(), n), &self.cfg.save == n));
        }
        let (clicked, ch) = self.look.dropdown(ui, x, y, w, "profile-dd", &items, self.session.is_none());
        if let Some(i) = clicked {
            let n = if i == 0 { String::new() } else { names[i - 1].clone() };
            self.use_save(&n);
        }
        y += ch;
        let note = if self.cfg.save.is_empty() { self.t("saveNoteOwn") } else { self.tf("saveNoteNamed", &[&self.cfg.save]) };
        y += self.look.para(ui, x + 2.0, y, w, &note, look::regular(11.0), fade(c(look::FG), 0.7)) + 24.0;
        // PROGRESS: how far the story is, by the newest slot of the profile.
        y += self.look.head(ui, x, y, &self.t("hProgress")) + 6.0;
        let save = self.cfg.save.clone();
        let slot = self.slot_of(&save);
        let (said, part, kind) = match &slot {
            Some(s) => (self.slot_text(s), (s.percent / 100.0) as f32, format!("{}  ·  {}", self.t("storyProgress"), if s.auto { self.t("slotAuto") } else { self.t("slotManual") })),
            None => (self.t("slotNone"), 0.0, self.t("storyProgress")),
        };
        ui.painter().with_clip_rect(Rect::from_min_size(pos2(x, y), vec2(w, 24.0))).text(pos2(x, y), Align2::LEFT_TOP, &said, look::semibold(16.0), c(look::FG));
        y += 30.0;
        self.look.bar(ui, Rect::from_min_size(pos2(x, y), vec2(w, 18.0)), Some(part.max(0.012)), "");
        y += 24.0;
        y += self.look.para(ui, x + 2.0, y, w, &kind, look::regular(11.0), fade(c(look::FG), 0.7)) + 26.0;
        // PLAY TIME and AVERAGE FPS with this profile, as two tiles.
        let (secs, avg, n) = self.profile_stats(&save);
        let tw = (w - 14.0) / 2.0;
        let tiles = [
            (self.t("hPlayTime"), if secs > 0 { fmt_time(secs as f64) } else { "—".into() }, if secs > 0 { self.t("playTimeNote") } else { self.t("notPlayedYet") }),
            (
                self.t("hPlayFps"),
                avg.map(|m| if self.lang == "de" { format!("{:.1}", m).replace('.', ",") } else { format!("{:.1}", m) }).unwrap_or_else(|| "—".into()),
                if avg.is_some() { self.tf("avgFpsNote", &[&n.to_string()]) } else { self.t("notMeasured") },
            ),
        ];
        for (i, (label, value, note)) in tiles.iter().enumerate() {
            let t = Rect::from_min_size(pos2(x + i as f32 * (tw + 14.0), y), vec2(tw, 116.0));
            ui.painter().rect_filled(t, egui::CornerRadius::same(14), c("#1e1428"));
            ui.painter().rect_stroke(t, egui::CornerRadius::same(14), egui::Stroke::new(1.0, c("#1affffff")), egui::StrokeKind::Inside);
            self.look.head(ui, t.left() + 18.0, t.top() + 14.0, label);
            ui.painter().text(t.min + vec2(18.0, 36.0), Align2::LEFT_TOP, value, look::cond(30.0), Color32::WHITE);
            self.look.para(ui, t.left() + 18.0, t.top() + 74.0, tw - 36.0, note, look::regular(11.0), fade(c(look::FG), 0.7));
        }
        y += 132.0;
        // The game and the runtime, said; chosen under ADVANCED.
        let (_, name, version) = self.game_title();
        let game = if name.is_empty() { self.t("gameNotChosen") } else if version.is_empty() { name } else { format!("{} {}", name, self.tf("gameVersion", &[&version])) };
        let fork = match (&self.prog, self.fork()) {
            (Some(p), Some(f)) => format!("{} · {}", f.name, p.file.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default()),
            _ => self.t("runtimeNotChosen"),
        };
        let line = self.tf("playWith", &[&game, &fork]);
        if y + 60.0 < l.bottom() {
            let h = self.look.para(ui, x, y, w, &line, look::regular(11.5), fade(c(look::FG), 0.8));
            y += h + 8.0;
        }
        let change = self.t("changeGameRuntime");
        let cw = self.look.quiet_width(ui, &change);
        if y + 31.0 < l.bottom() - 10.0 && self.look.quiet(ui, Rect::from_min_size(pos2(x, y), vec2(cw, 31.0)), "to-advanced", &change, true).clicked() {
            self.sub = Sub::Advanced;
        }
        // (The preset of a Lab test, as the Windows launcher has it: 4K output drawn at 1440p.)
        if !crate::store::palmline_edition() && y + 31.0 < l.bottom() - 10.0 {
            let lab = self.t("pLab");
            let lw = self.look.quiet_width(ui, &lab);
            let resp = self.look.quiet(ui, Rect::from_min_size(pos2(x + cw + 8.0, y), vec2(lw, 31.0)), "lab-preset", &lab, self.session.is_none());
            if resp.clicked() {
                self.lab_preset();
            }
            resp.on_hover_text(self.t("pLabTip"));
        }
        // (The fork's last session, with the way to its summary.)
        y += 31.0 + 22.0;
        if y + 70.0 < l.bottom() {
            self.last_session_line(ui, x, y, w);
        }

        // ---- The right card: ready to play, a preparation under way, and what is happening ----
        let (x, w) = (rc.left() + 18.0, rc.width() - 36.0);
        let mut y = rc.top() + 16.0;
        let to_prep = self.t("playPrepOpen");
        let pw = self.look.text_width(ui, &to_prep, look::regular(11.0));
        let pr = Rect::from_min_size(pos2(x + w - pw, y + 1.0), vec2(pw, 15.0));
        let presp = ui.interact(pr, ui.id().with("to-prep"), egui::Sense::click()).on_hover_cursor(egui::CursorIcon::PointingHand);
        ui.painter().text(pr.min, Align2::LEFT_TOP, &to_prep, look::regular(11.0), if presp.hovered() { c(look::FG) } else { fade(c(look::FG), 0.8) });
        if presp.clicked() {
            self.sub = Sub::Preparation;
        }
        y += self.look.head(ui, x, y, &self.t("hPlayReady")) + 4.0;
        for (line, col) in self.ready_lines() {
            y += self.look.para(ui, x, y, w, &format!("● {}", line.trim_start_matches(['●', '⚠', '✓', ' '])), look::regular(11.5), col) + 3.0;
        }
        y += 10.0;
        if let Some(s) = self.session.as_ref().filter(|s| s.preparing) {
            let (step, done, total) = (s.step.clone(), s.done, s.total);
            y += self.look.head(ui, x, y, &self.t("hPrepRunning"));
            y += 22.0;
            self.step_bar(ui, Rect::from_min_size(pos2(x, y), vec2(w, 12.0)), &step, done, total);
            y += 26.0;
        }
        y += self.look.head(ui, x, y, &self.t("hPlayLines")) + 4.0;
        self.lines_box(ui, Rect::from_min_max(pos2(x, y), pos2(x + w, rc.bottom() - 14.0)));
    }

    /// The bar of a preparation step: "warm: 1200 of 3800 (32 %)".
    fn step_bar(&self, ui: &Ui, r: Rect, step: &str, done: u64, total: u64) {
        if total > 0 {
            let mut text = self.tf("stepOf", &[step, &done.to_string(), &total.to_string(), &format!("{:.0}", done as f64 * 100.0 / total as f64)]);
            // (How long it still takes, by its pace so far: `warm` runs for many minutes.)
            if let Some(left) = self.session.as_ref().filter(|s| s.preparing).and_then(|s| s.left_secs()) {
                text = format!("{} · {}", text, self.tf("stepLeft", &[&fmt_time(left as f64)]));
            }
            self.look.bar(ui, r, Some(done as f32 / total as f32), &text);
        } else {
            let text = if done > 0 { self.tf("stepCount", &[step, &done.to_string()]) } else { self.tf("stepBegins", &[step]) };
            self.look.bar(ui, r, None, &text);
        }
        ui.ctx().request_repaint_after(std::time::Duration::from_millis(100));
    }

    /// The note of the upscaler's list for one of the game's own: FidelityFX as Series S at
    /// another size than 1920x1080 ends the game.
    fn scaler_note(&self) -> String {
        let pl = plan::plan(&self.cfg, self.prog.as_ref(), &self.screen);
        if self.get("scaler") == "fidelity" && self.cfg.upscaler == "7" && pl.series_s && pl.output != "1920x1080" {
            self.t("noteFidelityS")
        } else {
            String::new()
        }
    }

    /// A row of choices for a setting the program may not have: shown all the same, greyed out
    /// with "not in this program".
    fn row_or_not(&mut self, ui: &mut Ui, x: f32, y: f32, w: f32, key: &str, note: &str, on: bool) -> f32 {
        let there = plan::has_row(self.prog.as_ref(), key);
        let note = if there { note.to_string() } else { self.t("notInProgram") };
        self.choice_row(ui, x, y, w, key, &note, on && there, true)
    }

    /// PICTURE: the console, the sizes, the window. (The upscaler is one list in SETTINGS.)
    fn sub_picture(&mut self, ui: &mut Ui, body: Rect) {
        let (l, rc) = self.two_cards(ui, body, 380.0);
        let (x, w) = (l.left() + 18.0, l.width() - 36.0);
        let mut y = l.top() + 14.0;
        y += self.look.head(ui, x, y, &self.t("hProfile"));
        let pw = (w - 8.0) / 2.0;
        let pills = [("x4k", "p4k"), ("small", "pSmall"), ("s", "pS"), ("custom", "pCustom")];
        let sizes = plan::has_row(self.prog.as_ref(), "output");
        for (i, (val, key)) in pills.iter().enumerate() {
            let rr = Rect::from_min_size(pos2(x + (i % 2) as f32 * (pw + 8.0), y + (i / 2) as f32 * 58.0), vec2(pw, 50.0));
            let enabled = *val == "x4k" || *val == "s" || sizes;
            if self.look.pill(ui, rr, key, &self.t(key), &self.t(&format!("{}Tag", key)), self.cfg.profile == *val, enabled).clicked() {
                match *val {
                    "x4k" => {
                        self.cfg.output.clear();
                        self.cfg.render_scale.clear();
                        self.cfg.upscaler.clear();
                    }
                    "small" => {
                        self.cfg.output = "2560x1440".into();
                        self.cfg.render_scale = "0.75".into();
                        self.cfg.upscaler.clear();
                    }
                    _ => {}
                }
                self.cfg.profile = val.to_string();
                self.save_cfg();
            }
        }
        y += 120.0;
        // (What the fork's scripts decide for this card, as on Windows: said, and set.)
        for d in self.script_forced() {
            if !d.said.is_empty() {
                y += self.look.para(ui, x, y, w, &format!("⚠ {}", d.said), look::regular(11.0), c("#ffd166")) + 2.0;
            }
        }
        // (A runtime of a name of its own is told the console with --console.)
        if self.prog.as_ref().map(|p| !p.kin.is_empty()).unwrap_or(false) {
            let console = if self.cfg.profile == "s" { "series-s" } else { "series-x" };
            y += self.look.para(ui, x, y + 4.0, w, &self.tf("consoleSaid", &[console]), look::regular(11.0), fade(c(look::FG), 0.7)) + 6.0;
        }
        self.start_section(ui, x, y + 14.0, w);
        let (x, w) = (rc.left() + 18.0, rc.width() - 36.0);
        let mut y = rc.top() + 14.0;
        y += self.look.head(ui, x, y, &self.t("hPicture"));
        let pl = plan::plan(&self.cfg, self.prog.as_ref(), &self.screen);
        let xs = |s: &str| s.replace('x', "×");
        let drawn = self.tf("drawn", &[&xs(&pl.drawn)]);
        for key in ["output", "renderScale", "windowMax"] {
            let (note, on) = match key {
                "output" => (if pl.output == pl.own { self.tf("noteConsole", &[&xs(&pl.own)]) } else { String::new() }, true),
                "renderScale" => {
                    if pl.series_s {
                        (self.tf("noteXOnly", &[&drawn]), false)
                    } else if !pl.scaled {
                        (self.tf("noteNotFidelity", &[&drawn]), false)
                    } else {
                        (drawn.clone(), true)
                    }
                }
                _ => (String::new(), true),
            };
            y += self.row_or_not(ui, x, y, w, key, &note, on) + 4.0;
        }
    }

    /// GAME START (on PICTURE, beside the profile): the intro films, the prologue (the package's
    /// save after it), no nudity, the question of a newer version of the fork before a start.
    fn start_section(&mut self, ui: &mut Ui, x: f32, y: f32, w: f32) {
        let mut y = y;
        y += self.look.head(ui, x, y, &self.t("hStart"));
        let can_intro = plan::has_row(self.prog.as_ref(), "skipIntro");
        let named = self.prog.as_ref().map(|p| p.switch_name("VICTORY_SKIP_INTRO")).unwrap_or_else(|| if crate::store::palmline_edition() { "PALMLINE_SKIP_INTRO" } else { "VICTORY_SKIP_INTRO" }.into());
        let tag = if can_intro { self.tf("skipIntroTag", &[&named]) } else { format!("{} ({})", self.tf("skipIntroTag", &[&named]), self.t("notInProgram")) };
        let (resp, h) = self.look.switch(ui, x, y, w, "skipIntro", &self.t("skipIntro"), &tag, self.cfg.skip_intro, can_intro);
        if resp.clicked() && can_intro {
            self.cfg.skip_intro = !self.cfg.skip_intro;
            self.save_cfg();
        }
        y += h + 4.0;
        let tpl = self.prologue_template();
        let tag = match &tpl {
            Some(t) => {
                let pct = format!("{:.1}", t.slot.percent);
                self.tf("skipPrologueTag", &[&if self.lang == "de" { pct.replace('.', ",") } else { pct }])
            }
            None => self.t("noPrologueSave"),
        };
        let (resp, h) = self.look.switch(ui, x, y, w, "skipPrologue", &self.t("skipPrologue"), &tag, self.cfg.skip_prologue && tpl.is_some(), tpl.is_some());
        if resp.clicked() && tpl.is_some() {
            self.cfg.skip_prologue = !self.cfg.skip_prologue;
            self.save_cfg();
        }
        y += h + 4.0;
        // (No nudity: Palmline's PALMLINE_NO_NUDITY, also in its F1 menu.)
        let can_nude = plan::has_row(self.prog.as_ref(), "noNudity");
        let tag = if can_nude { self.tf("noNudityTag", &["PALMLINE_NO_NUDITY"]) } else { format!("{} ({})", self.tf("noNudityTag", &["PALMLINE_NO_NUDITY"]), self.t("notInProgram")) };
        let (resp, h) = self.look.switch(ui, x, y, w, "noNudity", &self.t("noNudity"), &tag, self.cfg.no_nudity && can_nude, can_nude);
        if resp.clicked() && can_nude {
            self.cfg.no_nudity = !self.cfg.no_nudity;
            self.save_cfg();
        }
        y += h + 4.0;
        // (The question before a start when a newer version of the fork in use is known.)
        let (resp, _) = self.look.switch(ui, x, y, w, "forkUpdateAsk", &self.t("updSwitch"), &self.t("updSwitchTag"), self.cfg.fork_update_ask, true);
        if resp.clicked() {
            self.cfg.fork_update_ask = !self.cfg.fork_update_ask;
            self.save_cfg();
        }
    }

    /// SETTINGS, one part for what were three: on the left the performance (the
    /// frame rate, DLSS and frame generation, the budgets); on the right ray tracing and the light,
    /// then the session and the display (the overlay, the safe mode).
    fn sub_performance(&mut self, ui: &mut Ui, body: Rect) {
        // (Palmline: a third card in the middle for its upscalers and frame generation.)
        let palm = self.prog.as_ref().map(|p| p.palmline).unwrap_or_else(store::palmline_edition);
        let (l, rc) = if palm {
            let third = ((body.width() - 32.0) / 3.0).max(300.0);
            let l = Rect::from_min_size(body.min, vec2(third, body.height()));
            let m = Rect::from_min_size(pos2(l.right() + 16.0, body.top()), vec2(third, body.height()));
            let rc = Rect::from_min_max(pos2(m.right() + 16.0, body.top()), body.max);
            for r in [l, m, rc] {
                self.look.card(ui, r);
            }
            self.upscale_card(ui, m);
            (l, rc)
        } else {
            let half = ((body.width() - 16.0) / 2.0).max(320.0);
            self.two_cards(ui, body, half)
        };
        let (x, w) = (l.left() + 18.0, l.width() - 36.0);
        let mut y = l.top() + 14.0;
        y += self.look.head(ui, x, y, &self.t(if palm { "hFrameRate" } else { "hFrames" }));
        // (The upscaler's one list: here, above DLSS; with Palmline in the middle card.)
        let rows: &[&str] = if palm { &["frameInterval"] } else { &["frameInterval", "scaler", "dlss", "frameGen"] };
        for key in rows {
            let note = if *key == "scaler" { self.scaler_note() } else { String::new() };
            y += self.row_or_not(ui, x, y, w, key, &note, true) + 4.0;
        }
        if !palm && !plan::has_row(self.prog.as_ref(), "dlss") && !plan::has_row(self.prog.as_ref(), "frameGen") {
            y += self.look.para(ui, x, y + 2.0, w, &self.t("noDlssLinux"), look::regular(11.0), fade(c(look::FG), 0.6)) + 4.0;
        }
        y += 8.0;
        y += self.look.head(ui, x, y, &self.t("hBudgets"));
        for key in ["streamBudget", "cardBudget"] {
            y += self.row_or_not(ui, x, y, w, key, "", true) + 4.0;
        }
        // (Palmline's thread priorities: automatic = on for an Intel card, nothing on others.)
        if palm {
            let here = plan::thread_priorities(&self.cfg, &self.host()).is_some_and(|v| v == "1");
            let note = if self.cfg.thread_priorities.is_empty() { self.t(if here { "prioAutoOn" } else { "prioAutoOff" }) } else { String::new() };
            self.row_or_not(ui, x, y, w, "threadPriorities", &note, true);
        }
        let (x, w) = (rc.left() + 18.0, rc.width() - 36.0);
        let mut y = rc.top() + 14.0;
        y += self.light_section(ui, x, y, w) + 8.0;
        y += self.look.head(ui, x, y, &self.t("hSession"));
        let can_panel = plan::has_row(self.prog.as_ref(), "panel");
        let tag = if can_panel { self.t("panelTag") } else { format!("{} ({})", self.t("panelTag"), self.t("notInProgram")) };
        let (resp, h) = self.look.switch(ui, x, y, w, "panel", &self.t("panel"), &tag, self.cfg.panel, can_panel);
        if resp.clicked() && can_panel {
            self.cfg.panel = !self.cfg.panel;
            self.save_cfg();
        }
        y += h + 4.0;
        // (The scripts' -Safe; for a runtime of a name of its own, its <NAME>_SAFE.)
        let can_safe = self.script_read().map(|r| r.has_safe).unwrap_or(false) || plan::has_row(self.prog.as_ref(), "safe") && self.prog.is_some();
        let tag = if can_safe { self.t("safeTag") } else { format!("{} ({})", self.t("safeTag"), self.t("notInProgram")) };
        let (resp, h) = self.look.switch(ui, x, y, w, "safe", &self.t("safe"), &tag, self.cfg.safe, can_safe);
        if resp.clicked() && can_safe {
            self.cfg.safe = !self.cfg.safe;
            // (Set by hand: the player's again, not for the next start alone.)
            self.cfg.safe_once = false;
            self.save_cfg();
        }
        y += h + 4.0;
        // (Palmline's native 16-bit shader operations: shown only where its program has them.)
        if plan::has_row(self.prog.as_ref(), "native16") {
            let (resp, h) = self.look.switch(ui, x, y, w, "native16", &self.t("native16"), &self.t("native16Tag"), self.cfg.native16, true);
            if resp.clicked() {
                self.cfg.native16 = !self.cfg.native16;
                self.save_cfg();
            }
            y += h + 4.0;
        }
        y += 8.0;
        // (Whether the logs go to the server after each session, and the performance values.)
        let h = self.logs_section(ui, x, y, w);
        self.perf_row(ui, x, y + h + 4.0, w);
    }

    /// Palmline's upscalers, frame generation, Reflex and DLSS's preset (off unless chosen; DLSS
    /// and Reflex only on NVIDIA), with what is there of their files: NVIDIA's nvngx_dlss.dll is
    /// the player's own (searched for in the Steam libraries or chosen by its folder; only read),
    /// the frame generation's beside it or the driver's.
    fn upscale_card(&mut self, ui: &mut Ui, m: Rect) {
        let (x, w) = (m.left() + 18.0, m.width() - 36.0);
        let mut y = m.top() + 14.0;
        y += self.look.head(ui, x, y, &self.t("hUpscale"));
        let host = self.host();
        let (passed, why) = plan::host_switches(&self.cfg, &host);
        let nvidia = host.kind == "nvidia";
        let up_on = passed.iter().any(|(k, v)| k == "PALMLINE_UPSCALER" && v != "off");
        let note_of = |keys: &[&str]| why.iter().find(|(k, _)| keys.contains(k)).map(|(k, v)| self.tf(k, &[v])).unwrap_or_default();
        // (The upscaler's one list: the game's own two and Palmline's; the mode is for Palmline's.)
        let own_chosen = !self.cfg.host_upscaler.is_empty();
        let scaler_note = if own_chosen { note_of(&["hostDlssNotNvidia", "hostNoDlssDll", "hostNoFsrDll", "hostNoDittoDll", "hostNoXessDll"]) } else { self.scaler_note() };
        let rows: [(&str, String, bool); 6] = [
            ("scaler", scaler_note, true),
            ("upscaleMode", if own_chosen { String::new() } else { self.t("modeNeedsOwn") }, own_chosen),
            ("frameGen", if self.cfg.frame_gen.is_empty() || up_on { String::new() } else { self.t("hostFgNoUpscaler") }, true),
            ("frameGenerator", if self.cfg.frame_gen.is_empty() { String::new() } else { note_of(&["hostNoDlssgDll", "hostNoXessFgDll"]) }, !self.cfg.frame_gen.is_empty()),
            ("reflex", if nvidia { String::new() } else { self.t("onlyNvidia") }, nvidia),
            ("dlssPreset", String::new(), self.cfg.host_upscaler == "dlss" && nvidia),
        ];
        for (key, note, on) in rows {
            let there = plan::has_row(self.prog.as_ref(), key);
            let note = if there { note } else { self.t("notInProgram") };
            y += self.choice_row(ui, x, y, w, key, &note, on && there, false) + 2.0;
        }
        y += 4.0;
        let home = store::home().display().to_string();
        let short = |p: &std::path::Path| {
            let s = p.display().to_string();
            if home.len() > 1 { s.replacen(&home, "~", 1) } else { s }
        };
        // (NVIDIA's files, on an NVIDIA card or where DLSS is chosen.)
        if nvidia || self.cfg.host_upscaler == "dlss" || self.cfg.frame_generator == "dlss" {
            let (line, col) = match &host.dlss {
                Some(f) => (self.tf("dlssFound", &[&short(f)]), c("#7dffb0")),
                None => (self.tf("dlssMissing", &[&short(&self.store.dir.join("dlss"))]), c("#ffd166")),
            };
            y += self.look.para(ui, x, y, w, &line, look::regular(11.0), col) + 2.0;
            let (line, col) = match &host.dlssg {
                Some(f) => (self.tf("dlssgFound", &[&short(f)]), fade(c(look::FG), 0.75)),
                None => (self.t("dlssgMissing"), c("#ffd166")),
            };
            y += self.look.para(ui, x, y, w, &line, look::regular(11.0), col) + 2.0;
        }
        // (Intel's XeSS, on any card.)
        let (line, col) = match &host.xess {
            Some(f) => (self.tf("xessFound", &[&short(f)]), fade(c(look::FG), 0.75)),
            None => (self.tf("xessMissing", &[&short(&self.store.dir.join("xess"))]), fade(c(look::FG), 0.6)),
        };
        y += self.look.para(ui, x, y, w, &line, look::regular(11.0), col) + 6.0;
        let search = self.t(if self.dlss_busy { "dlssSearching" } else { "dlssSearch" });
        let pick = self.t("dlssPickButton");
        let sw = self.look.quiet_width(ui, &search);
        let pw = self.look.quiet_width(ui, &pick);
        if self.look.quiet(ui, Rect::from_min_size(pos2(x, y), vec2(sw, 29.0)), "dlss-search", &search, !self.dlss_busy).clicked() {
            self.search_dlss();
        }
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + sw + 8.0, y), vec2(pw, 29.0)), "dlss-pick", &pick, true).clicked() {
            let from = if self.cfg.dlss_dll.is_empty() { self.cfg.xess_dll.clone() } else { self.cfg.dlss_dll.clone() };
            self.open_browser(Pick::DlssDir, &from);
        }
        // (Fetched from the maker, after a question: only where something is missing.)
        if self.dll_busy || !self.dlls_wanted().is_empty() {
            let get = self.t(if self.dll_busy { "dllGetting" } else { "dllGet" });
            let gw = self.look.quiet_width(ui, &get);
            let r = self.look.quiet(ui, Rect::from_min_size(pos2(x + sw + 8.0 + pw + 8.0, y), vec2(gw, 29.0)), "dll-get", &get, !self.dll_busy && !self.dlss_busy);
            if r.clicked() {
                self.ask_dlls();
            }
            if !self.dll_busy {
                r.on_hover_text(self.t("dllGetTip"));
            }
        }
        y += 36.0;
        if self.dll_busy {
            let pr = self.progress.map(|(a, b)| format!("{:.1} / {:.1} MB", a as f64 / 1048576.0, b as f64 / 1048576.0)).unwrap_or_default();
            y += self.look.para(ui, x, y, w, &self.tf("dllProgress", &[&pr]), look::regular(11.0), c("#ffd166")) + 4.0;
        }
        // (Two or more copies found: which one.)
        if let Some(list) = self.dlss_found.clone().filter(|l| l.len() >= 2) {
            let items: Vec<(String, bool)> = list.iter().map(|f| (ellipsis(&short(f), 70), f.display().to_string() == self.cfg.dlss_dll)).collect();
            let (got, _) = self.look.dropdown(ui, x, y, w, "dlss-found", &items, true);
            if let Some(i) = got {
                self.cfg.dlss_dll = list[i].display().to_string();
                self.save_cfg();
            }
            y += 32.0;
        }
        if let Some(list) = self.xess_found.clone().filter(|l| l.len() >= 2) {
            let items: Vec<(String, bool)> = list.iter().map(|f| (ellipsis(&short(f), 70), f.display().to_string() == self.cfg.xess_dll)).collect();
            let (got, _) = self.look.dropdown(ui, x, y, w, "xess-found", &items, true);
            if let Some(i) = got {
                self.cfg.xess_dll = list[i].display().to_string();
                self.save_cfg();
            }
            y += 32.0;
        }
        if !host.fsr && (self.cfg.host_upscaler == "fsr" || self.cfg.frame_generator == "fsr" || !nvidia) {
            y += self.look.para(ui, x, y, w, &self.t("fsrMissing"), look::regular(11.0), c("#ffd166")) + 2.0;
        }
        let _ = y;
    }

    /// RAY TRACING AND LIGHT, a section of SETTINGS; its height.
    fn light_section(&mut self, ui: &mut Ui, x: f32, top: f32, w: f32) -> f32 {
        let mut y = top;
        y += self.look.head(ui, x, y, &self.t("hLight"));
        let can_rt = plan::has_row(self.prog.as_ref(), "rt");
        let tag = if can_rt { self.t("rtTag") } else { format!("{} ({})", self.t("rtTag"), self.t("notInProgram")) };
        let (resp, h) = self.look.switch(ui, x, y, w, "rt", &self.t("rt"), &tag, self.cfg.ray_tracing, can_rt);
        if resp.clicked() && can_rt {
            self.cfg.ray_tracing = !self.cfg.ray_tracing;
            self.save_cfg();
        }
        y += h + 4.0;
        // (The substitute light goes with ray tracing: on without it, off with it; not a choice.)
        let light_on = !self.cfg.ray_tracing;
        let tag = format!("{} {}", self.t("lightTag"), self.t(if light_on { "lightAlwaysOn" } else { "lightOnlyRtOff" }));
        let (_, h) = self.look.switch(ui, x, y, w, "light", &self.t("light"), &tag, light_on, false);
        y += h + 8.0;
        for key in ["ambient", "ambientAir"] {
            let note = if self.cfg.ray_tracing { self.t("noteNoRt") } else { String::new() };
            y += self.row_or_not(ui, x, y, w, key, &note, !self.cfg.ray_tracing) + 4.0;
        }
        y - top
    }

    /// CONTROLS of a fork that reads a file of key bindings of its own (<NAME>_CONTROLS_FILE):
    /// the file is only passed on.
    fn controls_of_a_fork(&mut self, ui: &mut Ui, body: Rect) {
        let card = Rect::from_min_size(body.min, vec2(body.width().min(900.0), body.height()));
        self.look.card(ui, card);
        let (x, w) = (card.left() + 18.0, card.width() - 36.0);
        let mut y = card.top() + 14.0;
        y += self.look.head(ui, x, y, &self.t("hControls"));
        y += self.look.para(ui, x, y, w, &self.t("controlsSay"), look::regular(12.0), fade(c(look::FG), 0.85)) + 12.0;
        let file = self.controls_dir().join(format!("{}.txt", self.key_name(&self.fork_key)));
        let vars = self.prog.as_ref().map(|p| p.controls_names.iter().map(|n| format!("{}_CONTROLS_FILE", n)).collect::<Vec<_>>().join(", ")).unwrap_or_default();
        let (line, col) = if file.is_file() {
            (self.tf("controlsPassed", &[&vars, &file.display().to_string()]), c("#7dffb0"))
        } else {
            (self.tf("controlsNoFile", &[&vars, &file.display().to_string()]), fade(c(look::FG), 0.85))
        };
        y += self.look.para(ui, x, y, w, &line, look::regular(12.0), col) + 12.0;
        let open = self.t("controlsOpen");
        let ow = self.look.quiet_width(ui, &open);
        if self.look.quiet(ui, Rect::from_min_size(pos2(x, y), vec2(ow, 31.0)), "controls-open", &open, true).clicked() {
            open_folder(&self.controls_dir());
        }
    }

    /// CONTROLS: for the keyboard and mouse every action under its group's heading with its two
    /// keys or mouse buttons; for the controller every button the game sees, with the actions it
    /// does and the button pressed for it (in PlayStation's or Xbox's signs); then the file's
    /// options. A click, then a press: that is the binding. Nothing is typed, no file is shown.
    fn sub_controls(&mut self, ui: &mut Ui, body: Rect) {
        if self.prog.as_ref().is_some_and(|p| !p.palmline && !p.controls_names.is_empty()) {
            return self.controls_of_a_fork(ui, body);
        }
        // (The list is the program's in use; another program's goes back to the one kept here.)
        let file = self.prog.as_ref().map(|p| p.file.display().to_string()).unwrap_or_default();
        if !self.ctl_from.is_empty() && self.ctl_from != file {
            self.ctl_list = controls::stand_in();
            self.ctl_from.clear();
        }
        self.ask_controls();
        self.look.card(ui, body);
        let (x, w) = (body.left() + 18.0, body.width() - 36.0);
        let top = body.top() + 14.0;
        let mut y = top;
        y += self.look.head(ui, x, y, &self.t("hControls"));
        // The views, and "Reset all" (of the view's side), at the top right.
        let side = if self.ctl_view == 0 { Side::Keys } else { Side::Pad };
        let reset = self.t("ctlResetAll");
        let rw = self.look.quiet_width(ui, &reset);
        let any = self.ctl_bind.any(&self.ctl_list, side);
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - rw, top - 2.0), vec2(rw, 29.0)), "ctl-reset-all", &reset, any).clicked() {
            self.ctl_bind.reset_all(&self.ctl_list, side);
            self.save_controls();
        }
        let views = [self.t("ctlKeys"), "PlayStation".to_string(), "Xbox".to_string()];
        let items: Vec<(String, bool)> = views.iter().enumerate().map(|(i, v)| (v.clone(), self.ctl_view as usize == i)).collect();
        let cw: f32 = items.iter().map(|(t, _)| self.look.chip_width(ui, t) + 6.0).sum();
        let (clicked, _) = self.look.chips(ui, x + w - rw - 18.0 - cw, top, cw + 4.0, "ctl-view", &items, true);
        if let Some(i) = clicked {
            self.ctl_view = i as u8;
        }
        let say_w = w - rw - cw - 40.0;
        let say = self.t(if side == Side::Keys { "ctlSay" } else { "ctlSayPad" });
        y += self.look.para(ui, x, y + 2.0, say_w, &say, look::regular(12.0), fade(c(look::FG), 0.85)) + 6.0;
        y = y.max(top + 52.0);
        let (line, col) = match &self.prog {
            None => (self.t("runtimeNotChosen"), c("#ffd166")),
            Some(p) if !p.palmline => (self.t("ctlNotRead"), fade(c(look::FG), 0.7)),
            Some(_) if !self.controls_read() => (self.t("ctlWaiting"), c("#ffd166")),
            Some(_) if !self.controls_listed() && self.ctl_busy => (self.t("ctlAsking"), fade(c(look::FG), 0.7)),
            Some(_) if !self.controls_listed() => (self.t("ctlNoList"), c("#ffd166")),
            Some(_) => (self.t("ctlPassed"), c("#7dffb0")),
        };
        y += self.look.para(ui, x, y, w, &line, look::regular(11.5), col) + 10.0;

        // ---- The rows, in two columns, then the options ----
        const ROW: f32 = 30.0;
        const HEAD: f32 = 28.0;
        const GAP: f32 = 10.0;
        const OPT: f32 = 40.0;
        // (Each part: its heading and its rows, by id.)
        let mut parts: Vec<(String, Vec<String>)> = Vec::new();
        if side == Side::Keys {
            for g in &self.ctl_list.groups {
                let ids: Vec<String> = self.ctl_list.actions.iter().filter(|a| a.group == g.id).map(|a| a.id.clone()).collect();
                parts.push((controls::pick(&self.lang, &g.de, &g.en).to_uppercase(), ids));
            }
            let other: Vec<String> = self.ctl_list.actions.iter().filter(|a| !self.ctl_list.groups.iter().any(|g| g.id == a.group)).map(|a| a.id.clone()).collect();
            parts.push((self.t("ctlOther").to_uppercase(), other));
        } else {
            let ids: Vec<String> = self.ctl_list.pads.iter().map(|p| p.id.clone()).collect();
            let half = ids.len().div_ceil(2);
            parts.push((self.t("ctlPadButtons").to_uppercase(), ids[..half].to_vec()));
            parts.push((self.t("ctlPadButtons").to_uppercase(), ids[half..].to_vec()));
        }
        parts.retain(|p| !p.1.is_empty());
        let height = |p: &(String, Vec<String>)| HEAD + p.1.len() as f32 * ROW + GAP;
        // (The split that keeps both columns nearest to the same length, the parts in order.)
        let total: f32 = parts.iter().map(height).sum();
        let (mut split, mut best, mut acc) = (parts.len(), f32::MAX, 0.0f32);
        for k in 0..=parts.len() {
            let worst = acc.max(total - acc);
            if worst < best {
                best = worst;
                split = k;
            }
            if k < parts.len() {
                acc += height(&parts[k]);
            }
        }
        if side == Side::Pad && !parts.is_empty() {
            split = 1;
            best = height(&parts[0]);
        }
        let section = if side == Side::Keys { "main" } else { "pad" };
        let opts: Vec<controls::Opt> = self.ctl_list.options.iter().filter(|o| o.section == section).cloned().collect();
        let opt_h = if opts.is_empty() { 0.0 } else { HEAD + opts.len().div_ceil(2) as f32 * OPT };
        let region = Rect::from_min_max(pos2(x, y), pos2(x + w, body.bottom() - 12.0));
        let col_w = (w - 40.0) / 2.0;
        let view = self.ctl_view;
        enum Did {
            Capture(String, usize),
            Reset(String),
            Opt(String, String),
        }
        let mut did: Option<Did> = None;
        ui.scope_builder(egui::UiBuilder::new().max_rect(region), |ui| {
            egui::ScrollArea::vertical().id_salt("ctl-rows").auto_shrink([false, false]).show(ui, |ui| {
                let (area, _) = ui.allocate_exact_size(vec2(region.width() - 12.0, best + opt_h + 4.0), egui::Sense::hover());
                for (ci, col_parts) in [&parts[..split], &parts[split..]].iter().enumerate() {
                    let cx = area.left() + ci as f32 * (col_w + 28.0);
                    let mut cy = area.top();
                    for (pi, (name, ids)) in col_parts.iter().enumerate() {
                        ui.painter().text(pos2(cx + 2.0, cy + 8.0), Align2::LEFT_TOP, name, look::semicond(13.5), c("#fd8ab4"));
                        // (Over the first part of each column: what the columns on the right are.)
                        if pi == 0 {
                            let caps: Vec<String> = if side == Side::Keys { vec![self.t("ctlSlot1"), self.t("ctlSlot2")] } else { vec![self.t("ctlPressedWith")] };
                            for (k, t) in caps.iter().enumerate() {
                                let r = Self::slot_rect(Rect::from_min_size(pos2(cx, cy), vec2(col_w, HEAD)), caps.len() - 1 - k);
                                ui.painter().text(pos2(r.center().x, cy + 8.0), Align2::CENTER_TOP, t, look::regular(10.5), fade(c(look::FG), 0.55));
                            }
                        }
                        cy += HEAD;
                        for id in ids {
                            let r = Rect::from_min_size(pos2(cx, cy), vec2(col_w, ROW - 4.0));
                            if let Some(d) = self.control_row(ui, r, id, side, view) {
                                did = Some(match d {
                                    Ok(slot) => Did::Capture(id.clone(), slot),
                                    Err(()) => Did::Reset(id.clone()),
                                });
                            }
                            cy += ROW;
                        }
                        cy += GAP;
                    }
                }
                // The options of the file for this side.
                if !opts.is_empty() {
                    let oy = area.top() + best + 4.0;
                    ui.painter().text(pos2(area.left() + 2.0, oy + 8.0), Align2::LEFT_TOP, self.t("ctlOptions").to_uppercase(), look::semicond(13.5), c("#fd8ab4"));
                    for (i, o) in opts.iter().enumerate() {
                        let ox = area.left() + (i % 2) as f32 * (col_w + 28.0);
                        let oy = oy + HEAD + (i / 2) as f32 * OPT;
                        let label = controls::pick(&self.lang, &o.de, &o.en);
                        let now = self.ctl_bind.option(&self.ctl_list, &o.id);
                        if o.kind == "bool" {
                            let (resp, _) = self.look.switch(ui, ox, oy, col_w, &format!("ctl-opt-{}", o.id), label, "", now == "1", true);
                            if resp.clicked() {
                                did = Some(Did::Opt(o.id.clone(), if now == "1" { "0".into() } else { "1".into() }));
                            }
                        } else {
                            ui.painter().text(pos2(ox, oy + 4.0), Align2::LEFT_TOP, label, look::semibold(13.0), c(look::FG));
                            let values = Self::option_values(o, &now);
                            let items: Vec<(String, bool)> = values.iter().map(|v| (self.option_word(v), Self::same_value(v, &now))).collect();
                            let iw: f32 = items.iter().map(|(t, _)| self.look.chip_width(ui, t) + 6.0).sum();
                            let (got, _) = self.look.chips(ui, ox + col_w - iw, oy, iw + 4.0, &format!("ctl-opt-{}", o.id), &items, true);
                            if let Some(k) = got {
                                did = Some(Did::Opt(o.id.clone(), values[k].clone()));
                            }
                        }
                    }
                }
            });
        });
        match did {
            Some(Did::Capture(id, slot)) => self.begin_capture(&id, slot),
            Some(Did::Reset(id)) => {
                self.ctl_bind.reset(side, &id);
                self.save_controls();
            }
            Some(Did::Opt(id, v)) => {
                self.ctl_bind.set_option(&self.ctl_list, &id, &v);
                self.save_controls();
            }
            None => {}
        }
    }

    /// The places of a row's bindings, from the right: 0 the last one, 1 the one before (the ↺ of
    /// a changed row is right of them).
    fn slot_rect(row: Rect, from_right: usize) -> Rect {
        const SW: f32 = 122.0;
        let right = row.right() - 34.0 - from_right as f32 * (SW + 8.0);
        Rect::from_min_max(pos2(right - SW, row.top() + 1.0), pos2(right, row.bottom() - 1.0))
    }

    /// The values offered for an option that is no switch: its choices, or for a number a row of
    /// steps within its bounds (with the one set, where it is none of them).
    fn option_values(o: &controls::Opt, now: &str) -> Vec<String> {
        if let Some(list) = o.kind.strip_prefix("choice:") {
            return list.split(',').map(String::from).collect();
        }
        let mut v: Vec<String> = Vec::new();
        if let Some(range) = o.kind.strip_prefix("number:") {
            let (lo, hi) = range.split_once(':').map(|(a, b)| (a.parse::<f64>().unwrap_or(0.0), b.parse::<f64>().unwrap_or(f64::MAX))).unwrap_or((0.0, f64::MAX));
            for s in [0.5, 0.75, 1.0, 1.25, 1.5, 2.0, 3.0] {
                if (lo..=hi).contains(&s) {
                    v.push(format!("{}", s));
                }
            }
            if !v.iter().any(|x| Self::same_value(x, now)) && !now.is_empty() {
                v.push(now.to_string());
                v.sort_by(|a, b| a.parse::<f64>().unwrap_or(0.0).total_cmp(&b.parse::<f64>().unwrap_or(0.0)));
            }
        }
        v
    }
    fn same_value(a: &str, b: &str) -> bool {
        match (a.parse::<f64>(), b.parse::<f64>()) {
            (Ok(x), Ok(y)) => (x - y).abs() < 1e-9,
            _ => a == b,
        }
    }
    fn option_word(&self, v: &str) -> String {
        match v {
            "1" => self.t("ctlOn"),
            "0" => self.t("ctlOff"),
            "auto" => self.t("ctlAuto"),
            other => other.replace('.', if self.lang == "de" { "," } else { "." }),
        }
    }

    /// A row of CONTROLS: an action with its two bindings, or one of the game's pad buttons with
    /// the actions it does and the button pressed for it; a changed one is marked and has ↺.
    /// Some(Ok(slot)): a binding is to be pressed; Some(Err(())): back to the default.
    fn control_row(&self, ui: &mut Ui, r: Rect, id: &str, side: Side, view: u8) -> Option<Result<usize, ()>> {
        let resp = self.look.row(ui, r, &format!("ctl-{}", id), false);
        let changed = self.ctl_bind.changed(side, id);
        let cy = r.center().y;
        if changed {
            ui.painter().circle_filled(pos2(r.left() + 11.0, cy), 3.5, c("#fd8ab4"));
        }
        let name = self.action_name(side, id);
        let font = if changed { look::semibold(13.0) } else { look::regular(13.0) };
        let colour = if changed { Color32::WHITE } else { fade(c(look::FG), 0.9) };
        let slots = if side == Side::Keys { 2 } else { 1 };
        let name_right = Self::slot_rect(r, slots - 1).left() - 8.0;
        let mut name_x = r.left() + 22.0;
        if side == Side::Pad {
            // (The button the game sees, before what it does.)
            // (Its column as wide as the widest sign, "Options", so that the names line up.)
            self.binding_sign(ui, pos2(r.left() + 58.0, cy), view, Side::Pad, id);
            name_x = r.left() + 102.0;
        }
        let clip = Rect::from_min_max(pos2(name_x, r.top()), pos2(name_right, r.bottom()));
        let g = ui.painter().layout_no_wrap(name.clone(), font, colour);
        let cut = g.size().x > clip.width();
        ui.painter().with_clip_rect(clip).galley(pos2(name_x, cy - g.size().y / 2.0), g, colour);
        let resp = if cut { resp.on_hover_text(&name) } else { resp };
        let mut out = None;
        if changed {
            let rr = Rect::from_min_size(pos2(r.right() - 30.0, r.top() + 3.0), vec2(26.0, r.height() - 6.0));
            let rs = ui.interact(rr, ui.id().with(("ctl-reset", id)), egui::Sense::click()).on_hover_cursor(egui::CursorIcon::PointingHand).on_hover_text(self.t("ctlResetOne"));
            ui.painter().text(rr.center(), Align2::CENTER_CENTER, "↺", look::regular(15.0), if rs.hovered() { c("#fd8ab4") } else { fade(c(look::FG), 0.75) });
            if rs.clicked() {
                out = Some(Err(()));
            }
        }
        let values: Vec<String> = if side == Side::Keys { self.ctl_bind.keys_of(&self.ctl_list, id).to_vec() } else { vec![self.ctl_bind.pad_of(id)] };
        for (k, v) in values.iter().enumerate() {
            let sr = Self::slot_rect(r, values.len() - 1 - k);
            let s = ui.interact(sr, ui.id().with(("ctl-slot", id, k)), egui::Sense::click()).on_hover_cursor(egui::CursorIcon::PointingHand);
            if s.hovered() {
                ui.painter().rect_stroke(sr, egui::CornerRadius::same(7), egui::Stroke::new(1.0, fade(c("#fd8ab4"), 0.7)), egui::StrokeKind::Inside);
            }
            self.binding_sign(ui, sr.center(), view, side, v);
            if s.clicked() && out.is_none() {
                out = Some(Ok(k));
            }
        }
        if resp.clicked() && out.is_none() {
            out = Some(Ok(0));
        }
        out
    }

    /// A binding as it is seen, centred at `at`: a key cap for the keyboard and mouse; for the
    /// controller its button in PlayStation's or Xbox's signs. Its width.
    pub fn binding_sign(&self, ui: &Ui, at: egui::Pos2, view: u8, side: Side, v: &str) -> f32 {
        let p = ui.painter();
        let stroke = |col: Color32| egui::Stroke::new(1.5, col);
        if v.is_empty() {
            let t = self.t("ctlNone");
            p.text(at, Align2::CENTER_CENTER, &t, look::regular(11.5), fade(c(look::FG), 0.45));
            return self.look.text_width(ui, &t, look::regular(11.5));
        }
        // (A pill with a text: a key, a shoulder button, a stick, the middle buttons.)
        let pill = |text: &str, round: u8| {
            let tw = self.look.text_width(ui, text, look::semibold(12.0));
            let w = (tw + 18.0).max(28.0);
            let r = Rect::from_center_size(at, vec2(w, 22.0));
            p.rect_filled(r.translate(vec2(0.0, 2.0)), egui::CornerRadius::same(round), c("#150d1c"));
            p.rect_filled(r, egui::CornerRadius::same(round), c("#2e2038"));
            p.rect_stroke(r, egui::CornerRadius::same(round), egui::Stroke::new(1.0, c("#7a5a84")), egui::StrokeKind::Inside);
            p.text(r.center(), Align2::CENTER_CENTER, text, look::semibold(12.0), Color32::WHITE);
            w
        };
        if side == Side::Keys {
            return pill(&controls::key_label(v, &self.lang), 5);
        }
        let center = at;
        match v {
            "a" | "b" | "x" | "y" if view == 1 => {
                // (PlayStation: cross, circle, square, triangle, in their colours.)
                let col = match v {
                    "a" => c("#7cb4ff"),
                    "b" => c("#ff6b6b"),
                    "x" => c("#fd8ab4"),
                    _ => c("#4fe0a8"),
                };
                p.circle_filled(center, 11.0, c("#1a1121"));
                p.circle_stroke(center, 11.0, egui::Stroke::new(1.0, fade(col, 0.6)));
                match v {
                    "a" => {
                        p.line_segment([center + vec2(-4.5, -4.5), center + vec2(4.5, 4.5)], stroke(col));
                        p.line_segment([center + vec2(4.5, -4.5), center + vec2(-4.5, 4.5)], stroke(col));
                    }
                    "b" => {
                        p.circle_stroke(center, 5.0, stroke(col));
                    }
                    "x" => {
                        p.rect_stroke(Rect::from_center_size(center, vec2(9.0, 9.0)), egui::CornerRadius::ZERO, stroke(col), egui::StrokeKind::Middle);
                    }
                    _ => {
                        let (t, l, rr) = (center + vec2(0.0, -5.5), center + vec2(-5.5, 4.0), center + vec2(5.5, 4.0));
                        p.line_segment([t, l], stroke(col));
                        p.line_segment([l, rr], stroke(col));
                        p.line_segment([rr, t], stroke(col));
                    }
                }
                22.0
            }
            "a" | "b" | "x" | "y" => {
                // (Xbox: the letter in its colour.)
                let col = match v {
                    "a" => c("#6bd66b"),
                    "b" => c("#ff6060"),
                    "x" => c("#5aa0ff"),
                    _ => c("#ffd23f"),
                };
                p.circle_filled(center, 11.0, c("#1a1121"));
                p.circle_stroke(center, 11.0, egui::Stroke::new(1.5, col));
                p.text(center, Align2::CENTER_CENTER, v.to_uppercase(), look::bold(12.0), col);
                22.0
            }
            "dpad_up" | "dpad_down" | "dpad_left" | "dpad_right" => {
                // (The cross, the pressed arm lit.)
                let dim = c("#3a2844");
                p.rect_filled(Rect::from_center_size(center, vec2(6.0, 20.0)), egui::CornerRadius::same(1), dim);
                p.rect_filled(Rect::from_center_size(center, vec2(20.0, 6.0)), egui::CornerRadius::same(1), dim);
                let arm = match v {
                    "dpad_up" => Rect::from_min_max(center + vec2(-3.0, -10.0), center + vec2(3.0, -3.0)),
                    "dpad_down" => Rect::from_min_max(center + vec2(-3.0, 3.0), center + vec2(3.0, 10.0)),
                    "dpad_left" => Rect::from_min_max(center + vec2(-10.0, -3.0), center + vec2(-3.0, 3.0)),
                    _ => Rect::from_min_max(center + vec2(3.0, -3.0), center + vec2(10.0, 3.0)),
                };
                p.rect_filled(arm, egui::CornerRadius::same(1), c("#ffb27a"));
                22.0
            }
            other => pill(&self.pad_name(other), 11),
        }
    }

    /// A binding in words, for the questions of the capture and of a clash.
    fn binding_words(&self, side: Side, v: &str) -> String {
        if v.is_empty() {
            self.t("ctlNone")
        } else if side == Side::Keys {
            controls::key_label(v, &self.lang)
        } else {
            self.pad_name(v)
        }
    }

    /// The capture: over the window, "Press a key …" for the action, until a press, Esc or
    /// its time is up. Keys and mouse buttons come from the window; the controller's buttons
    /// from the thread that reads it.
    pub fn capture_card(&mut self, ui: &mut Ui, r: Rect) {
        let shot = self.shot_mode();
        let list = &self.ctl_list;
        let Some(cap) = self.ctl_capture.as_mut() else { return };
        // (What is under it takes no click while it is open.)
        ui.interact(r, ui.id().with("ctl-capture"), egui::Sense::click_and_drag());
        let (events, mods) = ui.input(|i| (i.events.clone(), i.modifiers));
        let mut got: Option<String> = None;
        let mut cancel = false;
        if cap.armed {
            for ev in &events {
                if matches!(ev, egui::Event::Key { key: egui::Key::Escape, pressed: true, .. }) {
                    cancel = true;
                    break;
                }
                if cap.side == Side::Keys {
                    if let Some(n) = controls::pressed(list, ev) {
                        got = Some(n);
                        break;
                    }
                }
            }
            // (Shift, Ctrl and Alt alone come only as a change of the modifiers: by their
            // generic names, which match either side.)
            if cap.side == Side::Keys && got.is_none() && !cancel {
                if mods.shift && !cap.mods.0 {
                    got = Some("Shift".into());
                } else if mods.ctrl && !cap.mods.1 {
                    got = Some("Ctrl".into());
                } else if mods.alt && !cap.mods.2 {
                    got = Some("Alt".into());
                }
            }
        }
        cap.mods = (mods.shift, mods.ctrl, mods.alt);
        cap.armed = true;
        if let Some(rx) = &cap.pad {
            while let Ok(n) = rx.try_recv() {
                if n.is_empty() {
                    cap.no_pad = true;
                } else if got.is_none() {
                    got = Some(n);
                }
            }
        }
        let gone = cap.began.elapsed().as_secs();
        if gone >= controls::CAPTURE_SECS && !shot {
            cancel = true;
        }
        let (side, id, slot, no_pad) = (cap.side, cap.id.clone(), cap.slot, cap.no_pad);
        let left = controls::CAPTURE_SECS.saturating_sub(gone);
        let p = ui.painter().clone();
        p.rect_filled(r, egui::CornerRadius::ZERO, Color32::from_black_alpha(160));
        let card = Rect::from_center_size(r.center(), vec2(560.0, 240.0));
        p.rect_filled(card, egui::CornerRadius::same(14), c("#1b1224"));
        p.rect_stroke(card, egui::CornerRadius::same(14), egui::Stroke::new(1.0, c("#fd8ab4")), egui::StrokeKind::Inside);
        let title = self.t(if side == Side::Keys { "ctlPressKey" } else { "ctlPressPad" });
        p.text(pos2(card.center().x, card.top() + 28.0), Align2::CENTER_TOP, &title, look::semibold(17.0), c(look::FG));
        let name = self.action_name(side, &id);
        let g = p.layout(name, look::bold(20.0), Color32::WHITE, card.width() - 48.0);
        p.galley(pos2(card.center().x - g.size().x / 2.0, card.top() + 64.0), g, Color32::WHITE);
        let now = if side == Side::Keys { self.ctl_bind.keys_of(&self.ctl_list, &id)[slot].clone() } else { self.ctl_bind.pad_of(&id) };
        let label = if side == Side::Keys { self.tf("ctlNowSlot", &[&(slot + 1).to_string()]) } else { self.t("ctlNow") };
        let lw = self.look.text_width(ui, &label, look::regular(12.0));
        let sw = (self.look.text_width(ui, &self.binding_words(side, &now), look::semibold(12.0)) + 18.0).max(28.0);
        let sx = card.center().x - (lw + 10.0 + sw) / 2.0;
        let sy = card.top() + 136.0;
        p.text(pos2(sx, sy), Align2::LEFT_CENTER, &label, look::regular(12.0), fade(c(look::FG), 0.7));
        self.binding_sign(ui, pos2(sx + lw + 10.0 + sw / 2.0, sy), self.ctl_view, side, &now);
        if no_pad {
            p.text(pos2(card.center().x, card.top() + 158.0), Align2::CENTER_TOP, self.t("ctlNoPad"), look::regular(12.0), c("#ffd166"));
        }
        let hint = self.tf("ctlEscCancels", &[&left.to_string()]);
        p.text(pos2(card.left() + 24.0, card.bottom() - 38.0), Align2::LEFT_CENTER, &hint, look::regular(12.0), fade(c(look::FG), 0.65));
        // (For the controller a button to cancel too: the mouse binds nothing there.)
        if side == Side::Pad {
            let t = self.t("ctlCancel");
            let bw = self.look.quiet_width(ui, &t).max(90.0);
            if self.look.quiet(ui, Rect::from_min_size(pos2(card.right() - 24.0 - bw, card.bottom() - 54.0), vec2(bw, 31.0)), "ctl-cancel", &t, true).clicked() {
                cancel = true;
            }
        }
        if cancel {
            self.ctl_capture = None;
        } else if let Some(v) = got {
            self.captured(v);
        }
        ui.ctx().request_repaint_after(std::time::Duration::from_millis(40));
    }

    /// A binding that is taken already: swap, replace, or leave it.
    pub fn clash_card(&mut self, ui: &mut Ui, r: Rect) {
        let Some(cl) = self.ctl_clash.as_ref() else { return };
        ui.interact(r, ui.id().with("ctl-clash"), egui::Sense::click_and_drag());
        let names = cl.others.iter().map(|(o, _)| self.action_name(cl.side, o)).collect::<Vec<_>>().join(", ");
        let old = if cl.side == Side::Keys { self.ctl_bind.keys_of(&self.ctl_list, &cl.id)[cl.slot].clone() } else { self.ctl_bind.pad_of(&cl.id) };
        let value = self.binding_words(cl.side, &cl.value);
        let (title, text) = if cl.side == Side::Keys {
            (self.tf("ctlClashTitle", &[&value]), self.tf("ctlClash", &[&names, &self.binding_words(cl.side, &old)]))
        } else {
            (self.tf("ctlClashTitle", &[&value]), self.tf("ctlClashPad", &[&value, &names, &self.binding_words(cl.side, &old)]))
        };
        let p = ui.painter().clone();
        p.rect_filled(r, egui::CornerRadius::ZERO, Color32::from_black_alpha(160));
        let text_h = p.layout(text.clone(), look::regular(12.5), Color32::WHITE, 512.0).size().y;
        let card = Rect::from_center_size(r.center(), vec2(560.0, (text_h + 140.0).max(220.0)));
        p.rect_filled(card, egui::CornerRadius::same(14), c("#1b1224"));
        p.rect_stroke(card, egui::CornerRadius::same(14), egui::Stroke::new(1.0, c("#fd8ab4")), egui::StrokeKind::Inside);
        p.text(card.min + vec2(24.0, 20.0), Align2::LEFT_TOP, &title, look::semibold(17.0), c(look::FG));
        self.look.para(ui, card.left() + 24.0, card.top() + 58.0, 512.0, &text, look::regular(12.5), fade(c(look::FG), 0.85));
        let (swap, replace, cancel) = (self.t("ctlSwap"), self.t("ctlReplace"), self.t("ctlCancel"));
        let ws = self.look.quiet_width(ui, &swap).max(96.0);
        let wr = self.look.quiet_width(ui, &replace).max(96.0);
        let wc = self.look.quiet_width(ui, &cancel).max(96.0);
        let by = card.bottom() - 52.0;
        let cr = Rect::from_min_size(pos2(card.right() - 24.0 - wc, by), vec2(wc, 32.0));
        let rr = Rect::from_min_size(pos2(cr.left() - 8.0 - wr, by), vec2(wr, 32.0));
        let sr = Rect::from_min_size(pos2(rr.left() - 8.0 - ws, by), vec2(ws, 32.0));
        let resp = ui.interact(sr, ui.id().with("ctl-swap"), egui::Sense::click()).on_hover_cursor(egui::CursorIcon::PointingHand);
        self.look.glow_rect(ui, sr, 9.0, if resp.hovered() { 0.88 } else { 1.0 });
        p.text(sr.center(), Align2::CENTER_CENTER, &swap, look::semibold(12.5), Color32::WHITE);
        let choice = if resp.clicked() {
            Some(true)
        } else if self.look.quiet(ui, rr, "ctl-replace", &replace, true).clicked() {
            Some(false)
        } else {
            None
        };
        let leave = self.look.quiet(ui, cr, "ctl-leave", &cancel, true).clicked() || ui.input(|i| i.key_pressed(egui::Key::Escape));
        if let Some(swap) = choice {
            if let Some(cl) = self.ctl_clash.take() {
                self.bind_now(cl.side, &cl.id, cl.slot, &cl.value, swap);
            }
        } else if leave {
            self.ctl_clash = None;
        }
    }

    /// PREPARATION: shaders and pipelines (built by the launcher before the title starts), the
    /// load they may take, the card; and victory-proton's check with Proton and the card maker's
    /// defaults.
    fn sub_preparation(&mut self, ui: &mut Ui, body: Rect) {
        let (l, rc) = self.two_cards(ui, body, 600.0);
        let (x, w) = (l.left() + 18.0, l.width() - 36.0);
        let mut y = l.top() + 14.0;
        y += self.look.head(ui, x, y, &self.t("hShadersPipes"));
        for (line, col) in self.ready_lines() {
            y += self.look.para(ui, x, y, w, &line, look::regular(11.5), col) + 3.0;
        }
        y += 6.0;
        // The progress of the step under way: "n of all".
        if let Some(s) = self.session.as_ref().filter(|s| s.preparing) {
            let (step, done, total) = (s.step.clone(), s.done, s.total);
            y += 20.0;
            self.step_bar(ui, Rect::from_min_size(pos2(x, y), vec2(w, 12.0)), &step, done, total);
            y += 22.0;
            if !self.prep_queue.is_empty() {
                let next: Vec<String> = self.prep_queue.iter().map(|s| s.verb.clone()).collect();
                y += self.look.para(ui, x, y, w, &self.tf("stepsNext", &[&next.join(", ")]), look::regular(11.0), fade(c(look::FG), 0.7)) + 4.0;
            }
        }
        let verb = self.prepare_verb();
        let warm = self.can_warm();
        let idle = self.session.is_none() && self.game_dir().is_some() && self.prog.is_some();
        let preparing = self.session.as_ref().map(|s| s.preparing).unwrap_or(false);
        let items = vec![
            (self.t("buildMissing"), idle && (verb.is_some() || warm)),
            (self.t("buildShaders"), idle && verb.is_some()),
            (self.t("buildPipes"), idle && warm),
            (self.t("buildPipesAgain"), idle && warm),
            (self.t("stopStep"), preparing),
            (self.clean_button_text(), self.session.is_none() && self.clean_job.is_none() && self.game_dir().is_some()),
        ];
        let (b, bh) = self.look.buttons(ui, x, y, w, "steps", &items);
        match b {
            Some(0) => {
                let steps = self.prep_steps(true);
                self.run_steps(steps, false);
            }
            Some(1) => self.ask = Some(Ask::Prepare(false)),
            Some(2) => self.run_steps(vec![PrepStep { verb: "warm".into(), args: vec![], again: false }], false),
            Some(3) => self.run_steps(vec![PrepStep { verb: "warm".into(), args: vec!["--again".into()], again: false }], false),
            Some(4) => {
                self.prep_queue.clear();
                if let Some(s) = self.session.as_mut() {
                    s.ask_stop();
                }
            }
            Some(5) => self.clean_look(),
            _ => {}
        }
        y += bh + 6.0;
        // What "Play" does: build what is missing first (on by default).
        let (resp, h) = self.look.switch(ui, x, y, w, "prep-on-play", &self.t("prepareOnPlay"), &self.t("prepareOnPlayTag"), self.cfg.prepare_on_play, true);
        if resp.clicked() {
            self.cfg.prepare_on_play = !self.cfg.prepare_on_play;
            self.save_cfg();
        }
        y += h + 6.0;
        // How much of the PC the building may take.
        y += self.choice_row(ui, x, y, w, "warmLoad", "", true, true) + 2.0;
        // The card the game and its preparation use.
        let cards: Vec<crate::pc::Card> = self.facts.as_ref().map(|f| f.cards.clone()).unwrap_or_default();
        if !cards.is_empty() {
            ui.painter().text(pos2(x, y), Align2::LEFT_TOP, self.t("cardForBoth"), look::semibold(13.5), c(look::FG));
            y += 22.0;
            let auto = self.facts.as_ref().and_then(|f| f.card_for("")).map(|c| short_card(&c.label())).unwrap_or_default();
            let mut items = vec![(self.tf("cardAuto", &[&auto]), self.cfg.card.is_empty())];
            for cd in &cards {
                items.push((short_card(&cd.label()), self.cfg.card == cd.slot));
            }
            let (clicked, dh) = self.look.dropdown(ui, x, y, w, "card", &items, self.session.is_none());
            if let Some(i) = clicked {
                self.cfg.card = if i == 0 { String::new() } else { cards[i - 1].slot.clone() };
                self.save_cfg();
                self.apply_decisions();
                self.load_card_defaults();
            }
            y += dh;
        }
        // THE SCREEN while the game runs: GNOME's and KDE's inhibitor are held by themselves (they
        // change no setting); the X server's screensaver and DPMS only where ticked.
        y += 10.0;
        y += self.look.head(ui, x, y, &self.t("hScreen"));
        let (resp, _) = self.look.switch(ui, x, y, w, "screenAwakeXset", &self.t("screenAwakeXset"), &self.t("screenAwakeXsetTag"), self.cfg.screen_awake_xset, true);
        if resp.clicked() {
            self.cfg.screen_awake_xset = !self.cfg.screen_awake_xset;
            self.save_cfg();
        }

        // ---- The right card: victory-proton's check, Proton, the card maker's defaults ----
        let (x, w) = (rc.left() + 18.0, rc.width() - 36.0);
        let mut y = rc.top() + 14.0;
        y += self.look.head(ui, x, y, &self.t("hPrepLinux"));
        let more = if self.ready_open { self.t("readyLess") } else { self.t("readyMore") };
        let mw = self.look.text_width(ui, &more, look::regular(11.5));
        let mr = Rect::from_min_size(pos2(x + w - mw, y - 19.0), vec2(mw, 16.0));
        if ui.interact(mr, ui.id().with("more"), egui::Sense::click()).on_hover_cursor(egui::CursorIcon::PointingHand).clicked() {
            self.ready_open = !self.ready_open;
        }
        ui.painter().text(mr.min, Align2::LEFT_TOP, &more, look::regular(11.5), c("#cbbcd0"));
        let shown: Vec<String> = if self.checks.is_empty() {
            vec![if self.checking { self.t("checking") } else { self.t("checkNotYet") }]
        } else if self.ready_open {
            self.checks.clone()
        } else {
            let open: Vec<String> = self.checks.iter().filter(|l| l.starts_with('⚠') || l.starts_with('✗') || l.contains("Not started") || l.contains("Nicht gestartet")).cloned().collect();
            if open.is_empty() { vec![self.t("readyAll")] } else { open }
        };
        let below = 38.0 + 38.0 + if self.card_defaults.1.is_empty() { 0.0 } else { 38.0 };
        let room = (rc.bottom() - 14.0 - y - 6.0 - below).max(40.0);
        let box_r = Rect::from_min_size(pos2(x, y), vec2(w, room));
        ui.scope_builder(egui::UiBuilder::new().max_rect(box_r), |ui| {
            egui::ScrollArea::vertical().id_salt("ready").auto_shrink([false, false]).show(ui, |ui| {
                ui.spacing_mut().item_spacing.y = 2.0;
                for l in &shown {
                    let col = if l.starts_with('✗') { c("#ff8a8a") } else if l.starts_with('⚠') { c("#ffd166") } else { c(look::FG) };
                    ui.add(egui::Label::new(egui::RichText::new(l).font(look::regular(11.5)).color(col)).wrap());
                }
            });
        });
        y += room + 6.0;
        // Proton: found ones, or let victory-proton choose.
        ui.painter().text(pos2(x, y + 5.0), Align2::LEFT_TOP, "Proton:", look::regular(11.5), fade(c(look::FG), 0.8));
        let mut items = vec![(self.t("protonAuto"), self.cfg.proton.is_empty())];
        for (v, path) in self.protons.iter() {
            items.push((v.clone(), &self.cfg.proton == path));
        }
        let (clicked, ch) = self.look.dropdown(ui, x + 70.0, y, w - 70.0, "proton", &items, true);
        if let Some(i) = clicked {
            self.cfg.proton = if i == 0 { String::new() } else { self.protons[i - 1].1.clone() };
            self.save_cfg();
            self.run_check();
        }
        y += ch;
        // The card maker's defaults (other forks' Linux notes): on or off, each said with its
        // reason in the box above once checked.
        let kind = self.card_in_use().map(|c| c.kind().to_string()).unwrap_or_default();
        if !kind.is_empty() && self.card_defaults.0 == kind && !self.card_defaults.1.is_empty() {
            ui.painter().text(pos2(x, y + 5.0), Align2::LEFT_TOP, self.t("defaultsSay"), look::regular(11.5), fade(c(look::FG), 0.8));
            let list = self.card_defaults.1.clone();
            let items: Vec<(String, bool)> = list.iter().map(|d| (d.id.clone(), *self.cfg.card_defaults.get(&d.id).unwrap_or(&d.on))).collect();
            let (clicked, ch) = self.look.chips(ui, x + 70.0, y, w - 70.0, "defaults", &items, true);
            if let Some(i) = clicked {
                let d = &list[i];
                let now = !items[i].1;
                if now == d.on {
                    self.cfg.card_defaults.remove(&d.id);
                } else {
                    self.cfg.card_defaults.insert(d.id.clone(), now);
                }
                self.save_cfg();
                self.run_check();
            }
            let said: Vec<String> = list.iter().zip(items.iter()).map(|(d, (_, on))| format!("{} {}={}: {}", if *on { "●" } else { "○" }, d.var, d.value, d.why)).collect();
            let row = Rect::from_min_size(pos2(x, y), vec2(66.0, ch.min(31.0)));
            ui.interact(row, ui.id().with("defaults-why"), egui::Sense::hover()).on_hover_text(said.join("\n\n"));
            y += ch;
        }
        let items = vec![(self.t("checkNow"), self.prog.is_some() && !self.checking), (self.t("setupButton"), true)];
        let (b, _) = self.look.buttons(ui, x, y, w, "prep", &items);
        match b {
            Some(0) => self.run_check(),
            Some(1) => self.open_setup(),
            _ => {}
        }
    }

    /// ADVANCED: the game and the runtime, the game's language, the whole start line.
    fn sub_advanced(&mut self, ui: &mut Ui, body: Rect) {
        let (l, rc) = self.two_cards(ui, body, 600.0);
        let (x, w) = (l.left() + 18.0, l.width() - 36.0);
        let mut y = l.top() + 14.0;
        y += self.look.head(ui, x, y, &self.t("hGame"));
        let mut exe = self.cfg.exe.clone();
        let f = self.look.field(ui, Rect::from_min_size(pos2(x, y), vec2(w - 100.0, 30.0)), "exe", &mut exe, &self.t("pickExeHint"));
        if f.changed() {
            self.cfg.exe = exe;
        }
        if f.lost_focus() {
            self.save_cfg();
        }
        // (The magnifier: the game looked for on this PC, each copy offered with a question.)
        let mr = Rect::from_min_size(pos2(x + w - 92.0, y), vec2(44.0, 30.0));
        let mresp = self.look.quiet(ui, mr, "find-game", "", !self.finding_game);
        crate::find::magnifier_sign(ui.painter(), mr.center(), fade(c(look::FG), if self.finding_game { 0.4 } else { 0.9 }));
        if mresp.on_hover_text(self.t("findGameTip")).clicked() {
            self.find_game();
        }
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - 44.0, y), vec2(44.0, 30.0)), "browse-exe", "…", true).clicked() {
            let from = self.cfg.exe.clone();
            self.open_browser(Pick::Game, &from);
        }
        y += 34.0;
        let (id, name, version) = self.game_title();
        // (A folder that is not the game's: said where it is chosen, before anything is started.)
        let check = if self.game_dir().is_some() { Some(self.game_check(&self.cfg.exe)) } else { None };
        let exe = std::path::PathBuf::from(self.cfg.exe.trim());
        let game_line = if self.game_dir().is_none() && !self.cfg.exe.trim().is_empty() {
            (self.tf("notFound", &[self.cfg.exe.trim()]), c("#ffd166"))
        } else if let Some(bad) = check.filter(|c| !c.ok()) {
            (format!("⚠ {} {}", self.game_folder_text(&bad), self.game_folder_want(&bad)), c("#ffd166"))
        } else if crate::gamefolder::config_missing(&exe) {
            // (No MicrosoftGame.config beside the file chosen: mostly not the game; asked about
            // before a start, app.rs game_config_fine.)
            (self.tf("gameNoConfig", &[&exe.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default()]), c("#ffd166"))
        } else if !name.is_empty() {
            let mut parts = vec![name.clone()];
            if !version.is_empty() {
                parts.push(self.tf("gameVersion", &[&version]));
            }
            let played: u64 = self.history.iter().filter(|h| h.key == "histSession" && h.values.get(9).map(|v| v == &id).unwrap_or(false)).filter_map(|h| h.values.get(1).and_then(|s| s.parse::<u64>().ok())).filter(|s| *s < 86400).sum();
            if played > 0 {
                parts.push(self.tf("gamePlayed", &[&fmt_time(played as f64)]));
            }
            (parts.join("  ·  "), fade(c(look::FG), 0.75))
        } else {
            (String::new(), Color32::WHITE)
        };
        if !game_line.0.is_empty() {
            // (Wrapped: what a look at a folder that is not the game's found is longer than a line.)
            y += self.look.para(ui, x, y, w, &game_line.0, look::regular(11.0), game_line.1).max(14.0) + 4.0;
        }
        y += 8.0;
        y += self.look.head(ui, x, y, &self.t("hRuntime"));
        let mut rt = self.cfg.runtime.clone();
        let f = self.look.field(ui, Rect::from_min_size(pos2(x, y), vec2(w - 52.0, 30.0)), "runtime", &mut rt, &self.t("pickRuntimeHint"));
        if f.changed() {
            self.cfg.runtime = rt;
        }
        if f.lost_focus() {
            let d = self.cfg.runtime.clone();
            self.set_runtime(&d);
            self.save_cfg();
        }
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - 44.0, y), vec2(44.0, 30.0)), "browse-rt", "…", true).clicked() {
            let from = if !self.cfg.runtime.is_empty() {
                self.cfg.runtime.clone()
            } else if crate::store::palmline_edition() {
                crate::app::package_dir().map(|d| d.display().to_string()).unwrap_or_default()
            } else {
                self.install_dir().display().to_string()
            };
            self.open_browser(Pick::Fork, &from);
        }
        y += 34.0;
        let prog_line = match &self.prog {
            Some(p) => {
                let how = if !p.kin.is_empty() {
                    self.tf("startKin", &[&p.kin])
                } else if p.knows.is_empty() && !p.play_set {
                    String::new()
                } else if p.play_set {
                    self.t("startPlaySet")
                } else {
                    self.t("startRun")
                };
                (format!("{}  ·  {}", p.file.display(), how).trim_end_matches("  ·  ").to_string(), fade(c(look::FG), 0.75))
            }
            None if !self.cfg.runtime.is_empty() => (self.t("noBuildFound"), c("#ffd166")),
            None => (String::new(), Color32::WHITE),
        };
        if !prog_line.0.is_empty() {
            y += self.look.para(ui, x, y, w, &prog_line.0, look::regular(11.0), prog_line.1) + 4.0;
        }
        // What the program said of its commands (asked once per build).
        if let Some(p) = self.prog.clone() {
            if !p.kin.is_empty() || p.prep_text {
                let line = match self.help() {
                    _ if self.help_busy => self.t("helpAskingShort"),
                    Some(h) if h.shaders || h.warm => {
                        let cmds: Vec<&str> = [(h.shaders, "shaders"), (h.warm, "warm")].iter().filter(|(on, _)| *on).map(|(_, n)| *n).collect();
                        self.tf("helpHas", &[&cmds.join(", ")])
                    }
                    Some(_) => self.t("helpNone"),
                    None => self.t("helpNotYet"),
                };
                y += self.look.para(ui, x, y, w - 120.0, &line, look::regular(11.0), fade(c(look::FG), 0.75));
                let again = self.t("helpAgain");
                let aw = self.look.quiet_width(ui, &again);
                if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - aw, y - 14.0), vec2(aw, 26.0)), "help-again", &again, !self.help_busy && self.session.is_none()).clicked() {
                    self.cfg.help_seen.remove(&p.file.display().to_string());
                    self.help_failed.retain(|f| f != &p.file.display().to_string());
                    self.ask_help();
                }
                y += 18.0;
            }
        }
        // What the fork's start scripts set (on Windows it is started through them).
        if let Some(read) = self.script_read() {
            let taken = read.settings().len();
            let not = read.entries.iter().filter(|e| matches!(e.how, crate::scripts::How::NotTaken(_))).count();
            let names: Vec<String> = read.scripts.iter().map(|s| s.trim_start_matches("scripts/").to_string()).collect();
            let line = if not > 0 { self.tf("scriptsLineNot", &[&names.join(" → "), &taken.to_string(), &not.to_string()]) } else { self.tf("scriptsLine", &[&names.join(" → "), &taken.to_string()]) };
            let rr = Rect::from_min_size(pos2(x, y), vec2(w, 16.0));
            let resp = ui.interact(rr, ui.id().with("scriptsline"), egui::Sense::click()).on_hover_cursor(egui::CursorIcon::PointingHand);
            ui.painter().text(rr.min, Align2::LEFT_TOP, format!("{}  ▾", line), look::regular(11.0), if resp.hovered() { c("#fd8ab4") } else { c("#cbbcd0") });
            if resp.clicked() {
                self.scripts_open = true;
            }
        }
        // The Palmline package: its version, and its updates where it names an address for them.
        if let Some(pkg) = self.package() {
            y += 20.0;
            y += self.look.head(ui, x, y, &self.t("hPackage"));
            let ver = crate::update::package_version(&pkg).unwrap_or_default();
            let source = crate::update::update_source(&pkg);
            let mut line = self.tf("updVersion", &[&ver]);
            line = match (&source, &self.upd_seen) {
                (None, _) => format!("{}  ·  {}", line, self.t("updOff")),
                (Some(_), _) if self.upd_busy => format!("{}  ·  {}", line, self.t("updBusy")),
                (Some(_), Some(Ok(m))) if crate::update::newer(&m.version, &ver) => {
                    let mb = format!("{:.0}", m.size as f64 / 1048576.0);
                    format!("{}  ·  {}", line, self.tf("updNew", &[&m.version, &mb]))
                }
                (Some(_), Some(Ok(_))) => format!("{}  ·  {}", line, self.t("updSame")),
                (Some(_), _) => line,
            };
            if let (true, Some((a, b))) = (self.upd_busy, self.progress) {
                if b > 0 {
                    line = format!("{}  ·  {:.0} %", line, a as f64 * 100.0 / b as f64);
                }
            }
            y += self.look.para(ui, x, y, w, &line, look::regular(11.5), c(look::FG)) + 6.0;
            if let Some(Ok(m)) = &self.upd_seen {
                if !m.notes.is_empty() && crate::update::newer(&m.version, &ver) {
                    y += self.look.para(ui, x, y, w, &crate::tabs::ellipsis(&m.notes, 300), look::regular(11.0), fade(c(look::FG), 0.7)) + 6.0;
                }
            }
            let can_new = matches!(&self.upd_seen, Some(Ok(m)) if crate::update::newer(&m.version, &ver));
            let prev = crate::update::previous(&pkg).into_iter().next();
            let idle = !self.upd_busy && self.session.is_none();
            let mut items = vec![(self.t("updLook"), source.is_some() && idle)];
            items.push((self.t("updInstall"), can_new && idle));
            items.push((prev.as_ref().map(|(_, v)| self.tf("updBack", &[v])).unwrap_or_else(|| self.t("updBackNone")), prev.is_some() && idle));
            let bw: f32 = items.iter().map(|(t, _)| self.look.quiet_width(ui, t) + 6.0).sum();
            let (b, _) = self.look.buttons(ui, x, y, bw, "updbar", &items);
            match b {
                Some(0) => self.update_look(),
                Some(1) => self.update_install(),
                Some(2) => self.update_rollback(),
                _ => {}
            }
        }

        let (x, w) = (rc.left() + 18.0, rc.width() - 36.0);
        let mut y = rc.top() + 14.0;
        y += self.look.head(ui, x, y, &self.t("hGameLang"));
        y += self.row_or_not(ui, x, y, w, "gameLang", "", true) + 8.0;
        // (Palmline Launcher has no FORKS tab: Palmline's own switches and arguments are here.)
        if crate::store::palmline_edition() {
            let key = self.fork_key.clone();
            if let Some(f) = self.cfg.forks.get(&key).cloned() {
                y += self.look.head(ui, x, y, &self.t("hForkSettings"));
                ui.painter().text(pos2(x, y + 7.0), Align2::LEFT_TOP, self.t("forkArgs"), look::regular(11.5), fade(c(look::FG), 0.8));
                let mut args = f.args.clone();
                let r1 = self.look.field(ui, Rect::from_min_size(pos2(x + 150.0, y), vec2(w - 150.0, 30.0)), "pargs", &mut args, "--lang de");
                y += 36.0;
                ui.painter().text(pos2(x, y + 7.0), Align2::LEFT_TOP, self.t("forkSwitches"), look::regular(11.5), fade(c(look::FG), 0.8));
                let mut sw = f.switches.clone();
                let r2 = self.look.field(ui, Rect::from_min_size(pos2(x + 150.0, y), vec2(w - 150.0, 30.0)), "pswitches", &mut sw, "PALMLINE_X=1; PALMLINE_Y=2");
                y += 40.0;
                if r1.changed() || r2.changed() {
                    if let Some(ff) = self.cfg.forks.get_mut(&key) {
                        ff.args = args;
                        ff.switches = sw;
                    }
                }
                if r1.lost_focus() || r2.lost_focus() {
                    self.save_cfg();
                }
            }
        }
        y += self.look.head(ui, x, y, &self.t("hStartLine"));
        let line = self.start_line();
        self.look.para(ui, x, y, w, &line, look::mono(11.0), c("#dacfdf"));
    }

    pub fn use_save(&mut self, name: &str) {
        if self.session.is_some() {
            return self.say(&self.t("running"));
        }
        self.cfg.save = name.to_string();
        self.save_cfg();
        if !name.is_empty() {
            self.repair_save(name, false);
        }
        let shown = if name.is_empty() { self.t("saveOwn") } else { name.to_string() };
        self.say(&self.tf("saveNow", &[&shown]));
        self.add_history("save", "hSaveUse", vec![shown]);
    }

    // ================= FORKS =================
    pub fn forks_tab(&mut self, ui: &mut Ui, r: Rect) {
        let a = self.area(r);
        let left = Rect::from_min_size(a.min, vec2(680.0, a.height()));
        let right = Rect::from_min_max(pos2(left.right() + 16.0, a.top()), a.max);
        self.look.card(ui, left);
        self.look.card(ui, right);
        let (x, w) = (left.left() + 18.0, left.width() - 36.0);
        let mut y = left.top() + 14.0;
        self.look.head(ui, x, y + 8.0, &self.t("hForks"));
        let upd = self.t("checkUpdates");
        let uw = self.look.quiet_width(ui, &upd);
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - uw, y), vec2(uw, 31.0)), "selfcheck", &upd, true).clicked() {
            self.check_self();
        }
        // (PortWatch's lists: fetched only on a click inside them.)
        let lab = self.t("fLab");
        let lw = self.look.quiet_width(ui, &lab);
        let lr = self.look.quiet(ui, Rect::from_min_size(pos2(x + w - uw - 8.0 - lw, y), vec2(lw, 31.0)), "labview", &lab, true);
        if lr.clicked() {
            self.lab.view = !self.lab.view;
        }
        lr.on_hover_text(self.t("fLabTip"));
        y += 40.0;
        let add = self.t("forkAdd");
        let own = self.t("forkOwn");
        let aw = self.look.quiet_width(ui, &add);
        let ow = self.look.quiet_width(ui, &own);
        let mut t = self.add_text.clone();
        let fr = self.look.field(ui, Rect::from_min_size(pos2(x, y), vec2(w - aw - ow - 16.0, 31.0)), "addfork", &mut t, &self.t("forkAddHint"));
        self.add_text = t;
        let enter = fr.lost_focus() && ui.input(|i| i.key_pressed(egui::Key::Enter));
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - aw - ow - 8.0, y), vec2(aw, 31.0)), "addfork-b", &add, true).clicked() || enter {
            match net::repo_of(&self.add_text) {
                Some(repo) => {
                    if !self.cfg.forks.contains_key(&repo) {
                        let name = repo.split('/').nth(1).unwrap_or("").to_string();
                        self.cfg.forks.insert(repo.clone(), Fork { name: name.clone(), repo: repo.clone(), ..Default::default() });
                        self.add_history("fork", "hForkAdd", vec![repo.clone()]);
                        self.save_cfg();
                    }
                    self.fork_pick = repo;
                    self.add_text.clear();
                }
                None => self.say(&self.tf("forkBadRepo", &[self.add_text.trim()])),
            }
        }
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - ow, y), vec2(ow, 31.0)), "ownfork", &own, true).clicked() {
            let from = self.install_dir().display().to_string();
            self.open_browser(Pick::Fork, &from);
        }
        y += 42.0;
        let cols = [(0.0, "colProject"), (310.0, "colState"), (440.0, "colFps"), (530.0, "colPlayed")];
        for (cx, k) in cols {
            ui.painter().text(pos2(x + 12.0 + cx, y), Align2::LEFT_TOP, self.t(k), look::regular(11.0), fade(c(look::FG), 0.6));
        }
        y += 20.0;
        let list = Rect::from_min_max(pos2(x, y), pos2(x + w, left.bottom() - 150.0));
        let keys: Vec<String> = self.cfg.forks.keys().cloned().collect();
        let mut pick: Option<String> = None;
        let mut start_key: Option<String> = None;
        ui.scope_builder(egui::UiBuilder::new().max_rect(list), |ui| {
            egui::ScrollArea::vertical().id_salt("forklist").auto_shrink([false, false]).show(ui, |ui| {
                if keys.is_empty() {
                    ui.add(egui::Label::new(egui::RichText::new(self.t("forksNone")).font(look::regular(12.0)).color(fade(c(look::FG), 0.7))).wrap());
                }
                for k in &keys {
                    let f = self.cfg.forks[k].clone();
                    // (One that can no longer be downloaded has a third line: that, and why.)
                    let gone = f.gone_why().map(|w| w.to_string());
                    let (rr, _) = ui.allocate_exact_size(vec2(ui.available_width() - 10.0, if gone.is_some() { 64.0 } else { 48.0 }), egui::Sense::hover());
                    ui.add_space(4.0);
                    let resp = self.look.row(ui, rr, &format!("fork-{}", k), self.fork_pick == *k);
                    if resp.clicked() {
                        pick = Some(k.clone());
                    }
                    if resp.double_clicked() {
                        start_key = Some(k.clone());
                    }
                    let p = ui.painter();
                    let star = if self.fork_key == *k { "★ " } else { "" };
                    p.text(rr.min + vec2(12.0, 7.0), Align2::LEFT_TOP, format!("{}{}", star, if f.name.is_empty() { k.clone() } else { f.name.clone() }), look::semibold(13.5), c(look::FG));
                    let sub = if f.local { f.dir.clone() } else if f.release.is_empty() { f.repo.clone() } else { format!("{}  ·  {}", f.repo, f.release) };
                    p.text(rr.min + vec2(12.0, 27.0), Align2::LEFT_TOP, ellipsis(&sub, 44), look::regular(11.0), fade(c(look::FG), 0.65));
                    let here = !f.dir.is_empty() && plan::find_program(std::path::Path::new(&f.dir)).is_some();
                    let (state, col) = if self.fork_key == *k {
                        (self.t("stateInUse"), c("#fd8ab4"))
                    } else if here {
                        (self.t("stateInstalled"), c("#7dffb0"))
                    } else if let Some(w) = &gone {
                        (self.t(&format!("stateGone_{}", w)), c("#ff6a8a"))
                    } else {
                        (self.t("stateAvailable"), fade(c(look::FG), 0.7))
                    };
                    p.text(rr.min + vec2(322.0, 16.0), Align2::LEFT_TOP, state, look::regular(12.0), col);
                    if let Some(w) = &gone {
                        let mut line = format!("✕ {}  ·  {}", self.t("goneTag").to_uppercase(), self.t(&format!("goneWhy_{}", w)));
                        if here || self.fork_key == *k {
                            line.push_str(&format!("  ·  {}", self.t("goneRowKept")));
                        }
                        p.text(rr.min + vec2(12.0, 44.0), Align2::LEFT_TOP, line, look::semibold(10.5), c("#ff6a8a"));
                    }
                    let fps = if f.samples > 0 { format!("{:.1}", f.mean) } else { "–".into() };
                    p.text(rr.min + vec2(452.0, 16.0), Align2::LEFT_TOP, fps, look::regular(12.0), c("#ffb27a"));
                    let played = if f.seconds > 0 { fmt_time(f.seconds as f64) } else { "–".into() };
                    p.text(rr.min + vec2(542.0, 16.0), Align2::LEFT_TOP, played, look::regular(12.0), c(look::FG));
                }
            });
        });
        if let Some(k) = pick {
            self.fork_pick = k;
        }
        if let Some(k) = start_key {
            self.use_fork(&k);
        }
        let mut y = left.bottom() - 140.0;
        ui.painter().text(pos2(x, y + 8.0), Align2::LEFT_TOP, self.t("hInstallDir"), look::semicond(13.5), c("#fd8ab4"));
        let mut d = self.cfg.install_dir.clone();
        let hint = self.store.dir.join("forks").display().to_string();
        let fr = self.look.field(ui, Rect::from_min_size(pos2(x + 180.0, y), vec2(w - 180.0 - 52.0, 31.0)), "installdir", &mut d, &hint);
        if fr.changed() {
            self.cfg.install_dir = d;
        }
        if fr.lost_focus() {
            self.save_cfg();
        }
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - 44.0, y), vec2(44.0, 31.0)), "installdir-b", "…", true).clicked() {
            let from = self.install_dir().display().to_string();
            self.open_browser(Pick::InstallDir, &from);
        }
        y += 44.0;
        ui.painter().text(pos2(x, y + 4.0), Align2::LEFT_TOP, self.t("hUpdates"), look::semicond(13.5), c("#fd8ab4"));
        let (resp, _) = self.look.switch(ui, x + 180.0, y, w - 180.0, "updcheck", &self.t("updateCheck"), &self.t("updateCheckTag"), self.cfg.update_check, true);
        if resp.clicked() {
            self.cfg.update_check = !self.cfg.update_check;
            self.save_cfg();
        }

        // ---- PortWatch's lists, where asked for ----
        if self.lab.view {
            self.lab_card(ui, right);
            return;
        }
        // ---- The fork chosen ----
        let (x, w) = (right.left() + 18.0, right.width() - 36.0);
        let mut y = right.top() + 14.0;
        let key = if self.fork_pick.is_empty() { self.fork_key.clone() } else { self.fork_pick.clone() };
        let Some(f) = self.cfg.forks.get(&key).cloned() else {
            self.look.para(ui, x, y, w, &self.t("forkPickOne"), look::regular(12.0), fade(c(look::FG), 0.7));
            self.lines_box(ui, Rect::from_min_max(pos2(x, right.bottom() - 220.0), pos2(x + w, right.bottom() - 14.0)));
            return;
        };
        ui.painter().text(pos2(x, y), Align2::LEFT_TOP, if f.name.is_empty() { &key } else { &f.name }, look::semibold(18.0), c(look::FG));
        y += 28.0;
        let sub = if f.local { self.t("forkLocal") } else { f.repo.clone() };
        ui.painter().text(pos2(x, y), Align2::LEFT_TOP, sub, look::regular(11.5), fade(c(look::FG), 0.7));
        y += 26.0;
        let has_prog = !f.dir.is_empty() && plan::find_program(std::path::Path::new(&f.dir)).is_some();
        let rel = self.releases.get(&key).cloned();
        let busy = !self.net_busy.is_empty();
        // (That it can no longer be downloaded, why, since when, and that a copy here stays usable.)
        let gone = f.gone_why().map(|w| w.to_string());
        if let Some(why) = &gone {
            let head = format!("✕ {}  ·  {}", self.t("goneTag").to_uppercase(), self.t(&format!("goneWhy_{}", why)));
            y += self.look.para(ui, x, y, w, &head, look::semibold(12.5), c("#ff6a8a")) + 2.0;
            let mut text = self.t(&format!("goneText_{}", why));
            if !f.gone_at.is_empty() {
                text.push(' ');
                text.push_str(&self.tf("goneFrom", &[&f.gone_at]));
            }
            y += self.look.para(ui, x, y, w, &text, look::regular(12.0), c("#ff6a8a")) + 2.0;
            if has_prog {
                y += self.look.para(ui, x, y, w, &self.t("goneKeep"), look::regular(11.5), fade(c(look::FG), 0.85)) + 2.0;
            }
            y += 6.0;
        }
        let mut items: Vec<(String, bool)> = Vec::new();
        let mut acts: Vec<&str> = Vec::new();
        if !f.local {
            match (&rel, &gone) {
                // (Shown, not offered: the reason stands under it.)
                (_, Some(_)) => {
                    items.push((self.t("goneGet"), false));
                    acts.push("none");
                    items.push((self.t("goneLookAgain"), !busy));
                    acts.push("look");
                }
                (Some(Some(r)), None) => {
                    items.push((self.tf("releaseGet", &[&r.tag]), !busy && self.session.is_none()));
                    acts.push("install");
                }
                _ => {
                    items.push((self.t("releaseLook"), !busy));
                    acts.push("look");
                }
            }
        }
        items.push((self.t("forkUse"), has_prog && self.fork_key != key));
        acts.push("use");
        items.push((self.t("forkStart"), has_prog && self.session.is_none()));
        acts.push("start");
        items.push((self.t("sdOpen"), !f.dir.is_empty()));
        acts.push("open");
        if !f.local && !f.release_old.is_empty() {
            items.push((self.t("forkOldKept"), false));
            acts.push("none");
        }
        items.push((self.t("forkRemove"), self.session.is_none()));
        acts.push("remove");
        let (b, bh) = self.look.buttons(ui, x, y, w, "forkact", &items);
        if let Some(i) = b {
            match acts[i] {
                "look" => self.look_release(&key),
                "install" => self.ask = Some(Ask::Install(key.clone())),
                "use" => self.use_fork(&key),
                "start" => {
                    if self.fork_key != key {
                        self.use_fork(&key);
                    }
                    self.start_title();
                }
                "open" => open_folder(std::path::Path::new(&f.dir)),
                "remove" => self.ask = Some(Ask::RemoveFork(key.clone())),
                _ => {}
            }
        }
        y += bh + 6.0;
        if !self.net_busy.is_empty() {
            let pr = self.progress.map(|(a, b)| if b > 0 { format!("  ·  {:.0} %", a as f64 * 100.0 / b as f64) } else { format!("  ·  {:.1} MB", a as f64 / 1048576.0) }).unwrap_or_default();
            ui.painter().text(pos2(x, y), Align2::LEFT_TOP, format!("{}{}", self.net_busy, pr), look::regular(11.5), c("#ffd166"));
            y += 20.0;
        }
        y += self.look.head(ui, x, y, &self.t("hState"));
        let mut state = vec![self.tf("stateFolder", &[if f.dir.is_empty() { "–" } else { &f.dir }])];
        if let Some(p) = plan::find_program(std::path::Path::new(&f.dir)) {
            state.push(self.tf("stateProgram", &[&p.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default()]));
        }
        if !f.release.is_empty() {
            state.push(self.tf("stateRelease", &[&f.release]));
        }
        if !f.program_sha256.is_empty() {
            state.push(format!("SHA-256 {}", f.program_sha256));
        }
        if let Some(Some(r)) = &rel {
            state.push(self.tf("releaseSeen", &[&r.tag, &r.name, &format!("{:.1}", r.size as f64 / 1048576.0), if r.sha256.is_empty() { "–" } else { &r.sha256[..16] }]));
        }
        for l in state {
            y += self.look.para(ui, x, y, w, &l, look::regular(11.5), c(look::FG)) + 3.0;
        }
        y += 8.0;
        y += self.look.head(ui, x, y, &self.t("hForkSettings"));
        ui.painter().text(pos2(x, y + 7.0), Align2::LEFT_TOP, self.t("forkArgs"), look::regular(11.5), fade(c(look::FG), 0.8));
        let mut args = f.args.clone();
        let r1 = self.look.field(ui, Rect::from_min_size(pos2(x + 150.0, y), vec2(w - 150.0, 30.0)), "fargs", &mut args, "--preload");
        y += 36.0;
        ui.painter().text(pos2(x, y + 7.0), Align2::LEFT_TOP, self.t("forkSwitches"), look::regular(11.5), fade(c(look::FG), 0.8));
        let mut sw = f.switches.clone();
        let r2 = self.look.field(ui, Rect::from_min_size(pos2(x + 150.0, y), vec2(w - 150.0, 30.0)), "fswitches", &mut sw, "VICTORY_X=1; VICTORY_Y=2");
        y += 38.0;
        if r1.changed() || r2.changed() {
            if let Some(ff) = self.cfg.forks.get_mut(&key) {
                ff.args = args;
                ff.switches = sw;
            }
        }
        if r1.lost_focus() || r2.lost_focus() {
            self.save_cfg();
        }
        ui.painter().text(pos2(x, y + 5.0), Align2::LEFT_TOP, self.t("forkVerb"), look::regular(11.5), fade(c(look::FG), 0.8));
        let items = vec![(self.t("verbAuto"), f.verb.is_empty()), ("play".to_string(), f.verb == "play"), ("run".to_string(), f.verb == "run")];
        let (clicked, ch) = self.look.chips(ui, x + 150.0, y, w - 150.0, "fverb", &items, true);
        if let Some(i) = clicked {
            if let Some(ff) = self.cfg.forks.get_mut(&key) {
                ff.verb = ["", "play", "run"][i].into();
            }
            self.save_cfg();
        }
        y += ch + 4.0;
        y += self.look.head(ui, x, y, &self.t("hMeasured"));
        let m = if f.samples > 0 { self.tf("measured", &[&format!("{:.1}", f.mean), &fmt_time(f.seconds as f64), &f.samples.to_string()]) } else { self.t("measuredNone") };
        y += self.look.para(ui, x, y, w, &m, look::regular(11.5), c(look::FG)) + 10.0;
        let box_r = Rect::from_min_max(pos2(x, y.max(right.bottom() - 220.0)), pos2(x + w, right.bottom() - 14.0));
        if box_r.height() > 40.0 {
            self.lines_box(ui, box_r);
        }
    }

    // ================= SAVES =================
    pub fn saves_tab(&mut self, ui: &mut Ui, r: Rect) {
        let a = self.area(r);
        let left = Rect::from_min_size(a.min, vec2(620.0, a.height()));
        let right = Rect::from_min_max(pos2(left.right() + 16.0, a.top()), a.max);
        self.look.card(ui, left);
        self.look.card(ui, right);
        let (x, w) = (left.left() + 18.0, left.width() - 36.0);
        let mut y = left.top() + 14.0;
        self.look.head(ui, x, y + 8.0, &self.t("hSaves"));
        let items = [(self.t("sNew"), true), (self.t("sImport"), true), (self.t("sImportDir"), true), (self.t("sFolder"), true)];
        let bw: f32 = items.iter().map(|(t, _)| self.look.quiet_width(ui, t) + 6.0).sum();
        let (b, _) = self.look.buttons(ui, x + w - bw + 6.0, y, bw, "savebar", &items);
        match b {
            Some(0) => {
                let mut n = 1;
                let mut name = self.tf("saveName", &[&n.to_string()]);
                while self.saves_dir().join(&name).exists() {
                    n += 1;
                    name = self.tf("saveName", &[&n.to_string()]);
                }
                if std::fs::create_dir_all(self.saves_dir().join(&name)).is_ok() {
                    self.say(&self.tf("saveMade", &[&name]));
                    self.add_history("save", "hSaveNew", vec![name.clone()]);
                    self.save_pick = Some(name);
                }
            }
            Some(1) => {
                let from = store::home().display().to_string();
                self.open_browser(Pick::ImportZip, &from);
            }
            Some(2) => {
                let from = store::home().display().to_string();
                self.open_browser(Pick::ImportDir, &from);
            }
            Some(3) => open_folder(&self.saves_dir()),
            _ => {}
        }
        y += 44.0;
        y += self.look.para(ui, x, y, w, &self.t("savesSay"), look::regular(11.5), fade(c(look::FG), 0.85)) + 10.0;
        let names = saves::list(&self.saves_dir());
        let list = Rect::from_min_max(pos2(x, y), pos2(x + w, left.bottom() - 190.0));
        let mut pick: Option<Option<String>> = None;
        let mut twice: Option<String> = None;
        let mut rows: Vec<(String, String, String)> = vec![(String::new(), self.t("sdOwn"), self.t("sOwnSub"))];
        for n in &names {
            let dir = self.saves_dir().join(n);
            let sh = saves::shape(&dir);
            let (files, bytes, last) = store::folder_info(&dir);
            let sub = if files == 0 { self.t("sEmpty") } else { self.tf("sSub", &[&format!("{:.1} MB", bytes as f64 / 1048576.0), &store::format_time(last, if self.lang == "de" { "%d.%m.%Y %H:%M" } else { "%Y-%m-%d %H:%M" })]) };
            let label = match sh.kind.as_str() {
                "deeper" => self.t("sDeeper"),
                "above" => self.t("sAbove"),
                "none" => self.t("sNoSaves"),
                "several" => self.t("sSeveral"),
                "user" => self.t("sUser"),
                _ if !sh.strays.is_empty() => self.t("sStray"),
                _ => String::new(),
            };
            rows.push((n.clone(), n.clone(), if label.is_empty() { sub } else { format!("{}  ·  ⚠ {}", sub, label) }));
        }
        ui.scope_builder(egui::UiBuilder::new().max_rect(list), |ui| {
            egui::ScrollArea::vertical().id_salt("savelist").auto_shrink([false, false]).show(ui, |ui| {
                for (key, title, sub) in &rows {
                    let (rr, _) = ui.allocate_exact_size(vec2(ui.available_width() - 10.0, 46.0), egui::Sense::hover());
                    ui.add_space(4.0);
                    let chosen = self.save_pick.as_deref() == Some(key.as_str()) || (self.save_pick.is_none() && &self.cfg.save == key);
                    let resp = self.look.row(ui, rr, &format!("save-{}", key), chosen);
                    if resp.clicked() {
                        pick = Some(Some(key.clone()));
                    }
                    if resp.double_clicked() {
                        twice = Some(key.clone());
                    }
                    let p = ui.painter();
                    p.text(rr.min + vec2(12.0, 6.0), Align2::LEFT_TOP, title, look::semibold(13.5), c(look::FG));
                    p.text(rr.min + vec2(12.0, 26.0), Align2::LEFT_TOP, ellipsis(sub, 90), look::regular(11.0), fade(c(look::FG), 0.7));
                    let used = &self.cfg.save == key;
                    let tag = if used { self.t("sUsed") } else if chosen { self.t("sPicked") } else { String::new() };
                    p.text(pos2(rr.right() - 12.0, rr.center().y), Align2::RIGHT_CENTER, tag, look::regular(12.0), c("#fd8ab4"));
                }
            });
        });
        if let Some(p) = pick {
            self.save_pick = p;
            self.renaming = false;
        }
        if let Some(n) = twice {
            self.use_save(&n);
        }
        // What can be done with the save selected.
        let mut y = left.bottom() - 180.0;
        let sel = self.save_pick.clone().unwrap_or_else(|| self.cfg.save.clone());
        if sel.is_empty() {
            self.look.para(ui, x, y, w, &self.t("sdOwnSay"), look::regular(11.5), fade(c(look::FG), 0.8));
            if self.cfg.save.is_empty() {
                return self.saves_right(ui, right);
            }
            let (b, _) = self.look.buttons(ui, x, y + 40.0, w, "ownuse", &[(self.t("sdUse"), self.session.is_none())]);
            if b.is_some() {
                self.use_save("");
            }
            return self.saves_right(ui, right);
        }
        let dir = self.saves_dir().join(&sel);
        let sh = saves::shape(&dir);
        let (id, _, _) = self.game_title();
        let game = self.game_dir();
        let fix = saves::get_fix(&dir, &sh, &id, game.as_deref());
        let running_here = self.session.is_some() && self.cfg.save == sel;
        if self.renaming {
            let mut t = self.rename_text.clone();
            let fr = self.look.field(ui, Rect::from_min_size(pos2(x, y), vec2(w - 200.0, 31.0)), "rename", &mut t, &self.t("sdName"));
            self.rename_text = t;
            let ok = self.look.quiet(ui, Rect::from_min_size(pos2(x + w - 192.0, y), vec2(90.0, 31.0)), "rename-ok", &self.t("sdRename"), true).clicked() || (fr.lost_focus() && ui.input(|i| i.key_pressed(egui::Key::Enter)));
            if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - 96.0, y), vec2(96.0, 31.0)), "rename-no", &self.t("stop"), true).clicked() {
                self.renaming = false;
            }
            if ok {
                let new = self.rename_text.trim().to_string();
                if !saves::good_name(&new) || self.saves_dir().join(&new).exists() {
                    self.say(&self.t("sdBadName"));
                } else if std::fs::rename(&dir, self.saves_dir().join(&new)).is_ok() {
                    if self.cfg.save == sel {
                        self.cfg.save = new.clone();
                        self.save_cfg();
                    }
                    self.say(&self.tf("saveRenamed", &[&new]));
                    self.add_history("save", "hSaveRename", vec![sel.clone(), new.clone()]);
                    self.save_pick = Some(new);
                    self.renaming = false;
                }
            }
            y += 40.0;
        } else {
            let items = vec![
                (if self.cfg.save == sel { self.t("sdInUse") } else { self.t("sdUse") }, self.cfg.save != sel && self.session.is_none()),
                (self.t("sdCopy"), true),
                (self.t("sdRename"), !running_here),
                (self.t("sdDelete"), !running_here),
                (self.t("sdFix"), fix.can && !running_here),
                (self.t("sdExport"), true),
                (self.t("sdOpen"), true),
            ];
            let (b, bh) = self.look.buttons(ui, x, y, w, "saveact", &items);
            match b {
                Some(0) => self.use_save(&sel),
                Some(1) => {
                    let mut to = self.tf("saveCopyName", &[&sel]);
                    let mut n = 1;
                    while self.saves_dir().join(&to).exists() {
                        n += 1;
                        to = format!("{} {}", self.tf("saveCopyName", &[&sel]), n);
                    }
                    match saves::copy_save(&self.saves_dir(), &sel, &to) {
                        Ok(_) => {
                            self.say(&self.tf("saveCopied", &[&to]));
                            self.add_history("save", "hSaveCopy", vec![sel.clone(), to.clone()]);
                            self.save_pick = Some(to);
                        }
                        Err(e) => self.say(&format!("! {}", e)),
                    }
                }
                Some(2) => {
                    self.rename_text = sel.clone();
                    self.renaming = true;
                }
                Some(3) => self.ask = Some(Ask::DeleteSave(sel.clone())),
                Some(4) => self.repair_save(&sel, false),
                Some(5) => {
                    let from = store::home().display().to_string();
                    self.open_browser(Pick::ExportZip, &from);
                }
                Some(6) => open_folder(&dir),
                _ => {}
            }
            y += bh;
        }
        let mut note = self.save_note(&sel, &sh, Some(&fix));
        if self.cfg.save != sel {
            let used = if self.cfg.save.is_empty() { self.t("saveOwn") } else { self.cfg.save.clone() };
            note = format!("{} {}", self.tf("sdNotUsed", &[&used]), note).trim().to_string();
        }
        let at = self.tf("sdAt", &[&sh.data.display().to_string()]);
        let text = if note.is_empty() { at } else { format!("{}\n{}", note, at) };
        self.look.para(ui, x, y, w, &text, look::regular(11.5), if sh.kind == "ok" || sh.kind == "empty" { fade(c(look::FG), 0.8) } else { c("#ffd166") });
        self.saves_right(ui, right);
    }

    fn saves_right(&mut self, ui: &mut Ui, right: Rect) {
        let (x, w) = (right.left() + 18.0, right.width() - 36.0);
        let mut y = right.top() + 14.0;
        y += self.look.head(ui, x, y, &self.t("hTake"));
        y += self.look.para(ui, x, y, w, &self.t("takeSay"), look::regular(11.5), fade(c(look::FG), 0.8)) + 6.0;
        // (A runtime's own in the prefixes, copied whole; another launcher's data folder, copied as a
        // folder is imported: its titles' folders, all of it looked at first.)
        let mut found: Vec<(String, PathBuf, bool)> = saves::found_in_prefixes(&self.store.dir).into_iter().map(|(l, p)| (l, p, false)).collect();
        for (l, p) in saves::found_elsewhere_now(&self.store.dir, &store::home()) {
            if !found.iter().any(|f| f.1 == p) {
                found.push((l, p, true));
            }
        }
        if found.is_empty() {
            y += self.look.para(ui, x, y, w, &self.t("takeNone"), look::regular(11.5), fade(c(look::FG), 0.6)) + 10.0;
        } else {
            for (i, (label, path, other)) in found.iter().enumerate().take(6) {
                let t = self.tf("takeDo", &[label]);
                let bw = self.look.quiet_width(ui, &t).min(w);
                if self.look.quiet(ui, Rect::from_min_size(pos2(x, y), vec2(bw, 31.0)), &format!("take-{}", i), &ellipsis(&t, 70), true).clicked() {
                    let name = store::safe_name(label.split(" · ").next().unwrap_or("save"));
                    let mut to = self.saves_dir().join(&name);
                    let mut n = 1;
                    while to.exists() {
                        n += 1;
                        to = self.saves_dir().join(format!("{} {}", name, n));
                    }
                    let done = if *other {
                        let (id, _, _) = self.game_title();
                        saves::import_dir(path, &to, &id, 20000, 2 << 30).map(|_| ()).map_err(|e| self.tf(e.0, &[&e.1]))
                    } else {
                        store::copy_tree(path, &to).map(|_| ()).map_err(|e| e.to_string())
                    };
                    match done {
                        Ok(_) => {
                            let nm = to.file_name().map(|x| x.to_string_lossy().into_owned()).unwrap_or_default();
                            self.say(&self.tf("saveTaken", &[&nm]));
                            self.add_history("save", "hSaveTake", vec![nm.clone()]);
                            self.save_pick = Some(nm);
                        }
                        Err(e) => self.say(&if *other { self.tf("takeFailed", &[label, &e]) } else { format!("! {}", e) }),
                    }
                    if *other {
                        let nm = to.file_name().map(|x| x.to_string_lossy().into_owned()).unwrap_or_default();
                        if to.is_dir() {
                            self.repair_save(&nm, false);
                        }
                    }
                }
                y += 38.0;
            }
        }
        y += 6.0;
        y += self.look.head(ui, x, y, &self.t("hBackup"));
        let place = self.backups_dir().join(self.key_name(&self.fork_key));
        let tag = self.tf("backupTag", &[&place.display().to_string()]);
        let (resp, h) = self.look.switch(ui, x, y, w, "backup", &self.t("backup"), &tag, self.cfg.backup, true);
        if resp.clicked() {
            self.cfg.backup = !self.cfg.backup;
            self.save_cfg();
        }
        y += h + 2.0;
        ui.painter().text(pos2(x, y + 5.0), Align2::LEFT_TOP, self.t("backupKeep"), look::regular(11.5), fade(c(look::FG), 0.85));
        let keeps = [5u32, 10, 20, 50];
        let items: Vec<(String, bool)> = keeps.iter().map(|k| (k.to_string(), self.cfg.backup_keep == *k)).collect();
        let (clicked, ch) = self.look.chips(ui, x + 110.0, y, w - 110.0, "keep", &items, true);
        if let Some(i) = clicked {
            self.cfg.backup_keep = keeps[i];
            self.save_cfg();
        }
        y += ch;
        let list = saves::backups(&place);
        let open = self.t("backupOpen");
        let ow = self.look.quiet_width(ui, &open);
        if self.look.quiet(ui, Rect::from_min_size(pos2(x, y), vec2(ow, 31.0)), "backupopen", &open, true).clicked() {
            open_folder(&place);
        }
        ui.painter().text(pos2(x + ow + 12.0, y + 8.0), Align2::LEFT_TOP, self.tf("backupCount", &[&list.len().to_string()]), look::regular(11.5), fade(c(look::FG), 0.75));
        y += 44.0;
        y += self.look.head(ui, x, y, &self.t("hRestore"));
        if list.is_empty() {
            y += self.look.para(ui, x, y, w, &self.t("restoreNone"), look::regular(11.5), fade(c(look::FG), 0.6)) + 8.0;
        } else {
            let lr = Rect::from_min_size(pos2(x, y), vec2(w, (list.len().min(5) as f32) * 33.0));
            let mut pick = None;
            ui.scope_builder(egui::UiBuilder::new().max_rect(lr), |ui| {
                egui::ScrollArea::vertical().id_salt("backuplist").auto_shrink([false, false]).show(ui, |ui| {
                    for (i, (dir, m)) in list.iter().enumerate() {
                        let (rr, _) = ui.allocate_exact_size(vec2(ui.available_width() - 10.0, 29.0), egui::Sense::hover());
                        ui.add_space(4.0);
                        if self.look.row(ui, rr, &format!("bk-{}", i), self.backup_pick == Some(i)).clicked() {
                            pick = Some(i);
                        }
                        let bytes: u64 = m.files.iter().map(|f| f.size).sum();
                        let t = format!("{}  ·  {}  ·  {:.1} MB", m.made, self.tf("files", &[&m.files.len().to_string()]), bytes as f64 / 1048576.0);
                        ui.painter().text(rr.left_center() + vec2(10.0, 0.0), Align2::LEFT_CENTER, t, look::regular(12.0), c(look::FG));
                        let _ = dir;
                    }
                });
            });
            if pick.is_some() {
                self.backup_pick = pick;
            }
            y += lr.height() + 6.0;
            let t = self.t("restoreDo");
            let tw = self.look.quiet_width(ui, &t);
            if self.look.quiet(ui, Rect::from_min_size(pos2(x, y), vec2(tw, 31.0)), "restore", &t, self.backup_pick.is_some() && self.session.is_none()).clicked() {
                if let Some(i) = self.backup_pick {
                    self.ask = Some(Ask::Restore(i));
                }
            }
            y += 40.0;
        }
        let box_r = Rect::from_min_max(pos2(x, y.max(right.bottom() - 160.0)), pos2(x + w, right.bottom() - 14.0));
        if box_r.height() > 40.0 {
            self.lines_box(ui, box_r);
        }
    }

    // ================= PC CHECK =================
    pub fn pc_tab(&mut self, ui: &mut Ui, r: Rect) {
        let a = self.area(r);
        let left = Rect::from_min_size(a.min, vec2(600.0, a.height()));
        let right = Rect::from_min_max(pos2(left.right() + 16.0, a.top()), a.max);
        self.look.card(ui, left);
        self.look.card(ui, right);
        let (x, w) = (left.left() + 18.0, left.width() - 36.0);
        let mut y = left.top() + 14.0;
        self.look.head(ui, x, y + 8.0, &self.t("hPc"));
        let t = self.t("pcCheck");
        let tw = self.look.quiet_width(ui, &t);
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - tw, y), vec2(tw, 31.0)), "pccheck", &t, !self.facts_busy).clicked() {
            self.check_pc();
            // (Palmline's proposal asked anew too: the game's own menu may have changed the settings.)
            self.rec.key.clear();
        }
        let st = self.t("setupButton");
        let sw = self.look.quiet_width(ui, &st);
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - tw - 8.0 - sw, y), vec2(sw, 31.0)), "pcsetup", &st, true).clicked() {
            self.open_setup();
        }
        y += 44.0;
        let lr = Rect::from_min_max(pos2(x, y), pos2(left.right() - 8.0, left.bottom() - 12.0));
        let to_end = self.pc_to_end;
        if !self.shot_mode() {
            self.pc_to_end = false;
        }
        ui.scope_builder(egui::UiBuilder::new().max_rect(lr), |ui| {
            egui::ScrollArea::vertical().id_salt("pcfacts").auto_shrink([false, false]).show(ui, |ui| {
                let top = ui.cursor().top();
                let mut y = top;
                self.pc_facts(ui, x, &mut y, w);
                y += 10.0;
                y += self.cache_rows(ui, x, y, w);
                ui.allocate_space(vec2(w, (y - top).max(1.0)));
                if to_end {
                    ui.scroll_to_cursor(Some(egui::Align::BOTTOM));
                }
            });
        });
        let (x, w) = (right.left() + 18.0, right.width() - 36.0);
        let mut y = right.top() + 14.0;
        // (For a runtime of Palmline's, its recommended settings head the card: recommend.rs.)
        self.rec_step();
        if self.rec.state != crate::recommend::State::None {
            y += self.recommend_part(ui, x, y, w, right.height() * 0.62) + 16.0;
        }
        y += self.look.head(ui, x, y, &self.t("hPcStart"));
        y += self.look.para(ui, x, y, w, &self.t("pcStartSay"), look::regular(11.5), fade(c(look::FG), 0.8)) + 8.0;
        let lines = if self.checks.is_empty() { vec![self.t(if self.prog.is_none() { "pcNoFork" } else if self.checking { "checking" } else { "checkNotYet" })] } else { self.checks.clone() };
        let lr = Rect::from_min_max(pos2(x, y), pos2(x + w, right.bottom() - 14.0));
        ui.scope_builder(egui::UiBuilder::new().max_rect(lr), |ui| {
            egui::ScrollArea::vertical().id_salt("pcchecks").auto_shrink([false, false]).show(ui, |ui| {
                ui.spacing_mut().item_spacing.y = 4.0;
                for l in &lines {
                    let col = if l.starts_with('✗') { c("#ff8a8a") } else if l.starts_with('⚠') { c("#ffd166") } else { c(look::FG) };
                    ui.add(egui::Label::new(egui::RichText::new(l).font(look::regular(11.5)).color(col)).wrap());
                }
            });
        });
    }

    /// The PC's facts, as rows of a name and what it says, from `y` on.
    fn pc_facts(&mut self, ui: &mut Ui, x: f32, y: &mut f32, w: f32) {
        match self.facts.clone() {
            None => {
                *y += self.look.para(ui, x, *y, w, &self.t(if self.facts_busy { "checking" } else { "pcNotYet" }), look::regular(12.0), fade(c(look::FG), 0.7)) + 8.0;
            }
            Some(f) => {
                let mut rows: Vec<(String, String, Color32)> = vec![
                    (self.t("pcSystem"), format!("{}  ·  {} {}", f.system, self.t("pcKernel"), f.kernel), c(look::FG)),
                    (self.t("pcCpu"), format!("{}  ·  {} {}", f.cpu, f.cores, self.t("pcThreads")), c(look::FG)),
                    (self.t("pcRam"), format!("{:.1} GB", f.ram_gb), c(look::FG)),
                ];
                if f.cards.is_empty() {
                    rows.push((self.t("pcCard"), self.t(if f.wsl { "pcNoCardWsl" } else { "pcNoCard" }), c("#ffd166")));
                }
                for card in &f.cards {
                    let mut s = format!("{}  ·  {} {}", card.name, self.t("pcDriver"), if card.driver_version.is_empty() { card.driver.clone() } else { format!("{} {}", card.driver, card.driver_version) });
                    if card.vram_mb > 0 {
                        s.push_str(&format!("  ·  {:.1} GB", card.vram_mb as f64 / 1024.0));
                    }
                    rows.push((self.t("pcCard"), s, c(look::FG)));
                    let (rb, col) = match crate::pc::rebar(card) {
                        Some(true) => (self.tf("rebarOn", &[&card.bar_mb.to_string()]), c("#7dffb0")),
                        Some(false) => (self.tf("rebarOff", &[&card.bar_mb.to_string()]), c("#ffd166")),
                        None => (self.t("rebarUnknown"), fade(c(look::FG), 0.7)),
                    };
                    rows.push(("Resizable BAR".into(), rb, col));
                }
                // (Which card the game takes, where there are two or more.)
                if f.cards.len() >= 2 {
                    let text = if self.cfg.card.is_empty() {
                        let auto = f.card_for("").map(|c| c.label()).unwrap_or_default();
                        self.tf("pcGameCardAuto", &[&auto])
                    } else {
                        let chosen = f.card_for(&self.cfg.card).map(|c| c.label()).unwrap_or_default();
                        self.tf("pcGameCardChosen", &[&chosen])
                    };
                    rows.push((self.t("pcGameCard"), text, c("#ffd166")));
                }
                if f.vulkan.is_empty() {
                    rows.push(("Vulkan".into(), self.t("pcNoVulkaninfo"), fade(c(look::FG), 0.7)));
                }
                for v in &f.vulkan {
                    let soft = v.contains("cpu") || v.contains("llvmpipe");
                    rows.push(("Vulkan".into(), v.clone(), if soft { c("#ffd166") } else { c(look::FG) }));
                }
                let map_ok = f.max_map.parse::<u64>().map(|m| m >= 262144).unwrap_or(true);
                rows.push(("vm.max_map_count".into(), f.max_map.clone(), if map_ok { c(look::FG) } else { c("#ffd166") }));
                let fd_ok = f.fd_hard == "unlimited" || f.fd_hard.parse::<u64>().map(|m| m >= 65536).unwrap_or(true);
                rows.push((self.t("pcFd"), f.fd_hard.clone(), if fd_ok { c(look::FG) } else { c("#ffd166") }));
                let protons = if self.protons.is_empty() { self.t("pcNoProton") } else { self.protons.iter().map(|p| p.0.clone()).collect::<Vec<_>>().join(", ") };
                rows.push(("Proton".into(), protons, if self.protons.is_empty() { c("#ffd166") } else { c(look::FG) }));
                // (What other players with this card got: perf.rs; nothing without a server.)
                let others = self.perf_rows(&f);
                let has_others = !others.is_empty();
                rows.extend(others);
                for (k, v, col) in rows {
                    ui.painter().text(pos2(x, *y), Align2::LEFT_TOP, k, look::semibold(12.0), fade(c(look::FG), 0.8));
                    *y += self.look.para(ui, x + 150.0, *y, w - 150.0, &v, look::regular(12.0), col) + 8.0;
                }
                if has_others {
                    *y += self.perf_web_button(ui, x + 150.0, *y);
                }
                *y += 6.0;
                *y += self.look.para(ui, x, *y, w, &self.t("pcSaysOnly"), look::regular(11.0), fade(c(look::FG), 0.6)) + 6.0;
            }
        }
    }

    // ================= HISTORY =================
    pub fn history_tab(&mut self, ui: &mut Ui, r: Rect) {
        let a = self.area(r);
        self.look.card(ui, a);
        let (x, w) = (a.left() + 18.0, a.width() - 36.0);
        let y = a.top() + 14.0;
        self.look.head(ui, x, y + 8.0, &self.t("hHistory"));
        let t = self.t("openLogs");
        let tw = self.look.quiet_width(ui, &t);
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - tw, y), vec2(tw, 31.0)), "logs", &t, true).clicked() {
            open_folder(&self.store.dir.join("logs"));
        }
        // (The logs packed into a zip with the same placeholders as the reports; nothing sent.)
        let pt = self.t(if self.reports.manual { "lrPacking" } else { "lrPack" });
        let pw = self.look.quiet_width(ui, &pt);
        let packed = self.look.quiet(ui, Rect::from_min_size(pos2(x + w - tw - 8.0 - pw, y), vec2(pw, 31.0)), "pack-logs", &pt, !self.reports.manual).on_hover_text(self.t("lrPackTip"));
        if packed.clicked() {
            self.pack_logs();
        }
        // (Reports that wait because no server answers: one quiet line.)
        if self.log_reports_on() && self.reports.no_server && self.reports.list.iter().any(|r| r.state == "waiting") {
            let left = x + 150.0;
            let room = (w - tw - 8.0 - pw - 12.0 - 150.0).max(100.0);
            self.look.para(ui, left, y + 8.0, room, &self.t("lrNoServerWaiting"), look::regular(11.0), c("#ffd166"));
        }
        let lr = Rect::from_min_max(pos2(x, y + 44.0), pos2(x + w, a.bottom() - 14.0));
        let entries: Vec<_> = self.history.iter().rev().cloned().collect();
        ui.scope_builder(egui::UiBuilder::new().max_rect(lr), |ui| {
            egui::ScrollArea::vertical().id_salt("history").auto_shrink([false, false]).show(ui, |ui| {
                if entries.is_empty() {
                    ui.add(egui::Label::new(egui::RichText::new(self.t("historyNone")).font(look::regular(12.0)).color(fade(c(look::FG), 0.7))));
                }
                let count = entries.len();
                for (k, e) in entries.into_iter().enumerate() {
                    let v = |i: usize| e.values.get(i).cloned().unwrap_or_default();
                    let (main, more, col) = if e.key == "histSession" {
                        let secs = v(1).parse::<f64>().unwrap_or(0.0);
                        let samples = v(3).parse::<u64>().unwrap_or(0);
                        let main = if samples > 0 { self.tf("histSession", &[&v(0), &fmt_time(secs), &v(2)]) } else { self.tf("histSessionNone", &[&v(0)]) };
                        let mut more = Vec::new();
                        if samples > 0 {
                            more.push(self.tf("figuresShort", &[&v(6), &v(7), &v(8)]));
                        }
                        let code = v(4);
                        let failed = !code.is_empty() && code != "0" && code != "ended";
                        if failed {
                            more.push(self.tf("hEndedWith", &[&code]));
                        }
                        let failed = failed || !v(25).is_empty();
                        if !v(25).is_empty() {
                            more.push(self.tf("hCrashed", &[&v(25)]));
                        }
                        if !v(5).is_empty() {
                            more.push(self.t(&v(5)));
                        }
                        if v(22) == "runtime" {
                            let why = if v(23).is_empty() { "-".to_string() } else { v(23) };
                            more.push(self.tf("hSafeRuntime", &[&why]));
                        }
                        if let Some(r) = self.report_of(&e.at) {
                            more.push(self.report_line(r).0);
                        }
                        (main, more.join("\n"), if failed { c("#ffd166") } else { c(look::FG) })
                    } else {
                        let mut vals: Vec<String> = e.values.clone();
                        // (Entries of a preparation before 0.3.0 name no step: theirs were shaders.)
                        if e.key.starts_with("hPrepare") && vals.len() == 2 {
                            vals.push("shaders".into());
                        }
                        let refs: Vec<&str> = vals.iter().map(|s| s.as_str()).collect();
                        (self.tf(&e.key, &refs), String::new(), c(look::FG))
                    };
                    let row = ui.horizontal_top(|ui| {
                        ui.add_sized([150.0, 16.0], egui::Label::new(egui::RichText::new(&e.at).font(look::regular(11.5)).color(fade(c(look::FG), 0.6))).selectable(false));
                        ui.vertical(|ui| {
                            ui.add(egui::Label::new(egui::RichText::new(&main).font(look::regular(12.5)).color(col)).wrap().selectable(false));
                            if !more.is_empty() {
                                ui.add(egui::Label::new(egui::RichText::new(&more).font(look::regular(11.0)).color(fade(c(look::FG), 0.7))).wrap().selectable(false));
                            }
                        });
                    });
                    // (A session's row opens its summary.)
                    if e.key == "histSession" {
                        let resp = ui.interact(row.response.rect.expand(3.0), ui.id().with("hist-row").with(k), egui::Sense::click()).on_hover_cursor(egui::CursorIcon::PointingHand).on_hover_text(self.t("lsHistoryTip"));
                        if resp.hovered() {
                            ui.painter().rect_stroke(row.response.rect.expand(3.0), egui::CornerRadius::same(6), egui::Stroke::new(1.0, fade(c(look::PINK), 0.5)), egui::StrokeKind::Outside);
                        }
                        if resp.clicked() {
                            self.summary_of = Some(count - 1 - k);
                        }
                    }
                    ui.add_space(6.0);
                }
            });
        });
    }

    // ================= FIRST STEPS =================
    pub fn guide_tab(&mut self, ui: &mut Ui, r: Rect) {
        let a = self.area(r);
        let card = Rect::from_min_size(a.min, vec2(740.0, a.height()));
        self.look.card(ui, card);
        let side = Rect::from_min_max(pos2(card.right() + 16.0, a.top()), a.max);
        self.look.card(ui, side);
        let (x, w) = (card.left() + 18.0, card.width() - 36.0);
        let mut y = card.top() + 14.0;
        y += self.look.head(ui, x, y, &self.t("hGuide"));
        y += self.look.para(ui, x, y, w, &self.t("guideSay"), look::regular(12.0), fade(c(look::FG), 0.85)) + 12.0;
        // (Plain wine is the last resort, not what this step asks for.)
        let has_runner = !self.protons.is_empty() || which("umu-run");
        let steps: Vec<(bool, String, String, &str)> = vec![
            (self.game_dir().is_some(), self.t("g1"), self.t("g1Say"), "game"),
            (has_runner, self.t("g2"), self.t("g2Say"), "pc"),
            (self.prog.is_some(), self.t("g3"), self.t("g3Say"), "forks"),
            (self.cfg.pc_seen, self.t("g4"), self.t("g4Say"), "pc"),
            (self.history.iter().any(|h| h.key == "histSession"), self.t("g5"), self.t("g5Say"), "play"),
        ];
        for (i, (done, title, say, to)) in steps.into_iter().enumerate() {
            let mark = if done { "✓" } else { "●" };
            ui.painter().text(pos2(x, y), Align2::LEFT_TOP, format!("{}  {}. {}", mark, i + 1, title), look::semibold(14.0), if done { c("#7dffb0") } else { c(look::FG) });
            let go = self.t("guideGo");
            let gw = self.look.quiet_width(ui, &go);
            if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - gw, y - 4.0), vec2(gw, 28.0)), &format!("g{}", i), &go, true).clicked() {
                match to {
                    "game" => {
                        self.tab = Tab::Play;
                        let from = self.cfg.exe.clone();
                        self.open_browser(Pick::Game, &from);
                    }
                    "forks" if crate::store::palmline_edition() => {
                        self.tab = Tab::Play;
                        self.sub = Sub::Advanced;
                    }
                    "forks" => self.tab = Tab::Forks,
                    "pc" => {
                        self.tab = Tab::Pc;
                        self.check_pc();
                    }
                    _ => self.tab = Tab::Play,
                }
            }
            y += 24.0;
            y += self.look.para(ui, x + 22.0, y, w - 22.0 - gw - 12.0, &say, look::regular(11.5), fade(c(look::FG), 0.75)) + 16.0;
        }
        let (x, w) = (side.left() + 18.0, side.width() - 36.0);
        let mut y = side.top() + 14.0;
        y += self.look.head(ui, x, y, &self.t("hLinuxNote"));
        self.look.para(ui, x, y, w, &self.t("linuxNote"), look::regular(11.5), fade(c(look::FG), 0.8));
        let _ = PathBuf::new();
    }
}

/// A card's name short enough for a chip.
pub fn short_card(name: &str) -> String {
    let n = name.replace("(R)", "").replace("(TM)", "").replace("Corporation", "").replace("Advanced Micro Devices, Inc.", "AMD");
    let n = n.split_whitespace().collect::<Vec<_>>().join(" ");
    ellipsis(&n, 30)
}

impl App {
    /// The list of what the fork's start scripts set: taken, taken under a condition that holds
    /// here, not for this PC or choice, and not taken (with the condition, to be added by hand).
    pub fn scripts_card(&mut self, ui: &mut Ui, r: Rect) {
        let p = ui.painter().clone();
        p.rect_filled(r, egui::CornerRadius::ZERO, Color32::from_black_alpha(150));
        let card = Rect::from_center_size(r.center(), vec2(1000.0, 760.0));
        p.rect_filled(card, egui::CornerRadius::same(14), c("#1b1224"));
        p.rect_stroke(card, egui::CornerRadius::same(14), egui::Stroke::new(1.0, c("#fd8ab4")), egui::StrokeKind::Inside);
        let Some(read) = self.script_read() else {
            self.scripts_open = false;
            return;
        };
        let (x, w) = (card.left() + 24.0, card.width() - 48.0);
        let mut y = card.top() + 18.0;
        p.text(pos2(x, y), Align2::LEFT_TOP, self.t("scriptsTitle"), look::semibold(17.0), c(look::FG));
        y += 30.0;
        let st = self.script_state();
        let state = self.tf("scriptsState", &[
            &read.scripts.join(" → "),
            if st.kind.is_empty() { "–" } else { &st.kind },
            &format!("{:.0}", st.gb),
            &st.cores.to_string(),
            if st.series_s { "Series S" } else if st.smaller { "Series X · smaller" } else { "Series X" },
            if st.ray_tracing { "RT" } else { "–" },
        ]);
        y += self.look.para(ui, x, y, w, &format!("{}\n{}", self.t("scriptsSay"), state), look::regular(11.5), fade(c(look::FG), 0.8)) + 10.0;
        let own: Vec<String> = self.prog.as_ref().map(|p| plan::start_settings(&self.cfg, Some(p), &self.fork().map(|f| f.switches.clone()).unwrap_or_default(), &self.screen).into_iter().map(|(k, _)| k).collect()).unwrap_or_default();
        let list = Rect::from_min_max(pos2(x, y), pos2(x + w, card.bottom() - 64.0));
        let groups = [
            (self.t("scriptsTaken"), 0),
            (self.t("scriptsTakenIf"), 1),
            (self.t("scriptsNotTaken"), 3),
            (self.t("scriptsNotHere"), 2),
        ];
        ui.scope_builder(egui::UiBuilder::new().max_rect(list), |ui| {
            egui::ScrollArea::vertical().id_salt("scriptslist").auto_shrink([false, false]).show(ui, |ui| {
                ui.spacing_mut().item_spacing.y = 2.0;
                for d in &read.decisions {
                    ui.add(egui::Label::new(egui::RichText::new(format!("⚠ {} ({})", d.said, d.script)).font(look::regular(12.0)).color(c("#ffd166"))).wrap());
                }
                for (head, n) in groups {
                    let rows: Vec<&crate::scripts::Entry> = read
                        .entries
                        .iter()
                        .filter(|e| match (&e.how, n) {
                            (crate::scripts::How::Taken, 0) | (crate::scripts::How::TakenIf, 1) | (crate::scripts::How::NotHere, 2) | (crate::scripts::How::NotTaken(_), 3) => true,
                            _ => false,
                        })
                        .collect();
                    if rows.is_empty() {
                        continue;
                    }
                    ui.add_space(8.0);
                    ui.label(egui::RichText::new(format!("{} ({})", head, rows.len())).font(look::semicond(13.5)).color(c("#fd8ab4")));
                    for e in rows {
                        let mut t = format!("{} = {}", e.name, e.value);
                        if own.contains(&e.name) && n <= 1 {
                            t.push_str(&format!("   ({})", self.t("scriptsOwnWins")));
                        }
                        let col = match n {
                            0 | 1 => c(look::FG),
                            3 => c("#ffd166"),
                            _ => fade(c(look::FG), 0.5),
                        };
                        let cond = match &e.how {
                            crate::scripts::How::NotTaken(why) => format!("   {}:{}   {}", e.script.trim_start_matches("scripts/"), e.line, why),
                            _ if !e.cond.is_empty() => format!("   {}:{}   if {}", e.script.trim_start_matches("scripts/"), e.line, e.cond),
                            _ => format!("   {}:{}", e.script.trim_start_matches("scripts/"), e.line),
                        };
                        ui.horizontal_wrapped(|ui| {
                            ui.label(egui::RichText::new(t).font(look::mono(11.5)).color(col));
                            ui.label(egui::RichText::new(cond).font(look::regular(11.0)).color(fade(c(look::FG), 0.55)));
                        });
                    }
                }
            });
        });
        let close = self.t("scriptsClose");
        let cw = self.look.quiet_width(ui, &close);
        if self.look.quiet(ui, Rect::from_min_size(pos2(card.right() - 24.0 - cw, card.bottom() - 50.0), vec2(cw, 32.0)), "scripts-close", &close, true).clicked() {
            self.scripts_open = false;
        }
        p.text(pos2(x, card.bottom() - 42.0), Align2::LEFT_TOP, self.t("scriptsAddHint"), look::regular(11.0), fade(c(look::FG), 0.6));
    }
}

fn which(name: &str) -> bool {
    std::env::var("PATH").unwrap_or_default().split(':').any(|d| !d.is_empty() && std::path::Path::new(d).join(name).is_file())
}

fn plan_same(a: &str, b: &str) -> bool {
    match (a.parse::<f64>(), b.parse::<f64>()) {
        (Ok(x), Ok(y)) => (x - y).abs() < 1e-9,
        _ => a == b,
    }
}

pub fn ellipsis(s: &str, n: usize) -> String {
    if s.chars().count() > n {
        s.chars().take(n - 1).collect::<String>() + "…"
    } else {
        s.to_string()
    }
}
