// PLAY › Radio: the car radio of a Palmline runtime, as the Windows launcher's launcher-radio.ps1
// shows it. On the left whether the runtime has it, the radio folder and its stations with
// "Open radio folder" and "New station"; on the right its settings and how it works. What is
// counted, checked and passed is in radio.rs.
//
// The radio folder is one for every save profile (the music is the player's, not a save's): the
// folder <NAME>_RADIO_DIR names (the fork's own switches, else the environment), else `radio` in
// the folder <NAME>_DATA_DIR names there (a Linux path or one on Wine's drive Z:), else `radio` in
// the launcher's shared data folder of the runtime. Where a save profile is chosen, the start
// passes its folder as the data folder: the runtime is then told <NAME>_RADIO_DIR, this folder.

use crate::app::App;
use crate::look::{self, c, fade};
use crate::plan;
use crate::radio::{self, Station};
use eframe::egui::{self, pos2, vec2, Align2, Color32, Rect, Ui};
use std::path::PathBuf;
use std::time::{Duration, Instant};

/// What the part keeps while the window is open.
#[derive(Default)]
pub struct RadioView {
    /// The stations as last counted: of which folder, and when.
    pub scanned: Option<(PathBuf, Instant, Vec<Station>)>,
    /// The name typed for a new station.
    pub name: String,
    /// What the last button said, and in which colour.
    pub note: Option<(String, Color32)>,
    /// A folder shown as the radio folder for a picture (--poke radiodir=<folder>).
    pub poke_dir: Option<PathBuf>,
}

/// The radio folder, and why it is that one: `from` is switch (`by` names the variable),
/// launcher or poke.
pub struct Place {
    pub dir: PathBuf,
    pub from: &'static str,
    pub by: String,
}

fn open_file(p: &std::path::Path) {
    let mut cmd = std::process::Command::new("xdg-open");
    cmd.arg(p);
    crate::session::clean_env(&mut cmd);
    let _ = cmd.spawn();
}

impl App {
    /// The name the runtime reads its switches by.
    fn radio_kin(&self) -> String {
        self.prog.as_ref().map(|p| p.kin.clone()).filter(|k| !k.is_empty()).unwrap_or_else(|| "PALMLINE".into())
    }
    /// A variable the fork's own switches set, else the environment ('' or not there: None).
    fn radio_var(&self, name: &str) -> Option<String> {
        let own = plan::own_switches(&self.fork().map(|f| f.switches.clone()).unwrap_or_default());
        own.into_iter().rev().find(|(k, _)| k == name).map(|(_, v)| v).or_else(|| std::env::var(name).ok()).map(|v| v.trim().to_string()).filter(|v| !v.is_empty())
    }
    /// The radio folder: the same for every save profile.
    pub fn radio_place(&self) -> Option<Place> {
        if let Some(d) = &self.radio.poke_dir {
            return Some(Place { dir: d.clone(), from: "poke", by: String::new() });
        }
        self.radio_place_own()
    }
    fn radio_place_own(&self) -> Option<Place> {
        self.prog.as_ref()?;
        let kin = self.radio_kin();
        let n = format!("{}_RADIO_DIR", kin);
        if let Some(d) = self.radio_var(&n).and_then(|v| radio::linux_path(&v)) {
            return Some(Place { dir: d, from: "switch", by: n });
        }
        let n = format!("{}_DATA_DIR", kin);
        if let Some(d) = self.radio_var(&n).and_then(|v| radio::linux_path(&v)) {
            return Some(Place { dir: d.join("radio"), from: "switch", by: n });
        }
        let d = self.shared_data().or_else(|| self.own_data().into_iter().next())?;
        Some(Place { dir: d.join("radio"), from: "launcher", by: String::new() })
    }
    /// <NAME>_RADIO_DIR as a start passes it (radio::shared_dir_switch): where a save profile is
    /// chosen, its folder is the runtime's data folder, and the player's radio folder is named to it.
    pub fn radio_dir_switch(&self) -> Option<(String, String)> {
        let p = self.prog.as_ref()?;
        let kin = self.radio_kin();
        let set = self.radio_var(&format!("{}_RADIO_DIR", kin)).is_some();
        let save_data = !self.cfg.save.is_empty() && self.radio_var(&format!("{}_DATA_DIR", kin)).is_none();
        let place = self.radio_place_own()?;
        radio::shared_dir_switch(&self.cfg, &kin, p.radio, set, save_data, &place.dir)
    }
    /// The guide beside the runtime (docs/radio.md of its package or checkout).
    fn radio_docs(&self) -> Option<PathBuf> {
        let p = self.prog.as_ref()?;
        let mut dirs: Vec<PathBuf> = Vec::new();
        if let Some(d) = p.file.parent() {
            dirs.push(d.to_path_buf());
        }
        dirs.push(p.root.clone());
        dirs.into_iter().map(|d| d.join("docs").join("radio.md")).find(|f| f.is_file())
    }
    fn radio_key_text(&self, k: &str) -> String {
        match k {
            "." => self.tf("radioDefault", &[&self.t("radioKeyPeriod")]),
            "Comma" | "," => self.t("radioKeyComma"),
            other => other.to_string(),
        }
    }
    /// A label with an explanation for whoever points at it: the height it took.
    fn radio_label(&self, ui: &mut Ui, x: f32, y: f32, key: &str) -> f32 {
        let r = ui.painter().text(pos2(x, y), Align2::LEFT_TOP, self.t(key), look::regular(12.0), fade(c(look::FG), 0.8));
        let tip = format!("{}Tip", key);
        ui.interact(r, ui.id().with(("radio-label", key)), egui::Sense::hover()).on_hover_text(self.t(&tip));
        20.0
    }

    pub fn sub_radio(&mut self, ui: &mut Ui, body: Rect) {
        let lw = ((body.width() - 16.0) * 780.0 / 1376.0).round();
        let left = Rect::from_min_size(body.min, vec2(lw, body.height()));
        let right = Rect::from_min_max(pos2(left.right() + 16.0, body.top()), body.max);
        self.look.card(ui, left);
        let (x, w) = (left.left() + 22.0, left.width() - 44.0);
        let mut y = left.top() + 16.0;
        y += self.look.head(ui, x, y, &self.t("hRadio")) + 2.0;
        let place = match &self.prog {
            None if self.radio.poke_dir.is_none() => {
                self.look.para(ui, x, y, w, &self.t("radioNoRuntime"), look::regular(12.5), c("#ffd166"));
                return;
            }
            Some(p) if !p.radio && self.radio.poke_dir.is_none() => {
                let name = p.file.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
                self.look.para(ui, x, y, w, &self.tf("radioNone", &[&name]), look::regular(12.5), c("#ffd166"));
                return;
            }
            _ => match self.radio_place() {
                Some(p) => p,
                None => return,
            },
        };
        self.look.card(ui, right);
        y += self.look.para(ui, x, y, w, &self.t("radioIntro"), look::regular(12.5), fade(c(look::FG), 0.85)) + 14.0;

        // The stations, counted again when the folder changes, on "Read again", and every 10 s.
        let due = match &self.radio.scanned {
            Some((d, at, _)) => d != &place.dir || at.elapsed() > Duration::from_secs(10),
            None => true,
        };
        if due {
            self.radio.scanned = Some((place.dir.clone(), Instant::now(), radio::stations(&place.dir)));
        }

        // The folder: where it is, why there, and the buttons.
        y += self.look.head(ui, x, y, &self.t("hRadioFolder")) + 2.0;
        let there = place.dir.is_dir();
        y += self.look.para(ui, x, y, w, &self.tf("radioAt", &[&place.dir.display().to_string()]), look::regular(12.0), fade(c(look::FG), 0.9)) + 2.0;
        let mut why = match place.from {
            "switch" => self.tf("radioFrom_switch", &[&place.by]),
            other => self.t(&format!("radioFrom_{}", other)),
        };
        why.push(' ');
        why.push_str(&match self.radio_dir_switch() {
            Some((k, _)) => self.tf("radioSharedSave", &[&self.cfg.save, &k]),
            None => self.t("radioShared"),
        });
        y += self.look.para(ui, x, y, w, &why, look::regular(11.5), fade(c(look::FG), 0.65)) + 2.0;
        if !there {
            y += self.look.para(ui, x, y, w, &self.t("radioAtMissing"), look::regular(11.5), c("#ffd166")) + 2.0;
        }
        y += 8.0;
        let mut bx = x;
        for (id, key) in [("radio-open", "radioOpen"), ("radio-refresh", "radioRefresh")] {
            let label = self.t(key);
            let bw = self.look.quiet_width(ui, &label);
            let resp = self.look.quiet(ui, Rect::from_min_size(pos2(bx, y), vec2(bw, 31.0)), id, &label, true);
            if resp.clicked() {
                if id == "radio-open" {
                    // (Made on the click, then opened.)
                    match std::fs::create_dir_all(&place.dir) {
                        Ok(()) => crate::tabs::open_folder(&place.dir),
                        Err(e) => self.radio.note = Some((self.tf("radioNewFailed", &[&e.to_string()]), c("#ff7a8a"))),
                    }
                } else {
                    self.radio.note = None;
                }
                self.radio.scanned = None;
            }
            resp.on_hover_text(self.t(&format!("{}Tip", key)));
            bx += bw + 6.0;
        }
        y += 31.0 + 14.0;
        // A new station: its name, and the button.
        ui.painter().text(pos2(x, y), Align2::LEFT_TOP, self.t("radioNewName"), look::regular(11.0), fade(c(look::FG), 0.7));
        y += 17.0;
        let label = self.t("radioNew");
        let bw = self.look.quiet_width(ui, &label);
        let mut name = std::mem::take(&mut self.radio.name);
        let field = self.look.field(ui, Rect::from_min_size(pos2(x, y), vec2(w - bw - 8.0, 31.0)), "radio-name", &mut name, "Night Drive");
        let enter = field.lost_focus() && ui.input(|i| i.key_pressed(egui::Key::Enter));
        let resp = self.look.quiet(ui, Rect::from_min_size(pos2(x + w - bw, y), vec2(bw, 31.0)), "radio-new", &label, true);
        let make = resp.clicked() || enter;
        resp.on_hover_text(self.t("radioNewTip"));
        self.radio.name = name;
        if make {
            let typed = self.radio.name.trim().to_string();
            self.radio.note = Some(match radio::make_station(&place.dir, &typed) {
                Ok(dir) => {
                    self.radio.name.clear();
                    crate::tabs::open_folder(&dir);
                    (self.tf("radioNewMade", &[&typed]), c("#7ee0a0"))
                }
                Err((key, e)) => {
                    let failed = key == "radioNewFailed";
                    (self.tf(key, &[if failed { e.as_str() } else { typed.as_str() }]), if failed { c("#ff7a8a") } else { c("#ffd166") })
                }
            });
            self.radio.scanned = Some((place.dir.clone(), Instant::now(), radio::stations(&place.dir)));
        }
        y += 31.0 + 8.0;
        if let Some((s, col)) = self.radio.note.clone() {
            y += self.look.para(ui, x, y, w, &s, look::regular(12.0), col) + 8.0;
        }

        // The stations.
        y += 6.0;
        y += self.look.head(ui, x, y, &self.t("hRadioStations")) + 2.0;
        let stations: Vec<Station> = self.radio.scanned.as_ref().map(|s| s.2.clone()).unwrap_or_default();
        let seen = self.t("radioSeen");
        let seen_h = ui.painter().layout(seen.clone(), look::regular(11.5), Color32::WHITE, w).size().y;
        let list = Rect::from_min_max(pos2(x, y), pos2(x + w, left.bottom() - 18.0 - seen_h - 8.0));
        self.look.para(ui, x, left.bottom() - 16.0 - seen_h, w, &seen, look::regular(11.5), fade(c(look::FG), 0.65));
        if stations.is_empty() {
            let key = self.radio_key_text(self.cfg.radio_key.trim());
            self.look.para(ui, x, y, w, &self.tf("radioEmpty", &[&key]), look::regular(12.5), fade(c(look::FG), 0.85));
        } else {
            let mut open: Option<PathBuf> = None;
            ui.scope_builder(egui::UiBuilder::new().max_rect(list), |ui| {
                egui::ScrollArea::vertical().id_salt("radiolist").auto_shrink([false, false]).show(ui, |ui| {
                    let width = ui.available_width() - 10.0;
                    for (i, s) in stations.iter().enumerate() {
                        if let Some(d) = self.radio_row(ui, width, i, s) {
                            open = Some(d);
                        }
                    }
                });
            });
            if let Some(d) = open {
                crate::tabs::open_folder(&d);
            }
        }

        // (The settings scroll where they are taller than the card.)
        let view = Rect::from_min_max(pos2(right.left(), right.top() + 4.0), pos2(right.right() - 4.0, right.bottom() - 4.0));
        ui.scope_builder(egui::UiBuilder::new().max_rect(view), |ui| {
            egui::ScrollArea::vertical().id_salt("radiosettings").auto_shrink([false, false]).show(ui, |ui| {
                let top = ui.max_rect().top() - 4.0;
                let h = self.radio_settings(ui, Rect::from_min_size(pos2(right.left(), top), vec2(right.width() - 6.0, right.height())));
                ui.allocate_space(vec2(1.0, h));
            });
        });
    }

    /// One station's row: its folder, where its button was clicked.
    fn radio_row(&self, ui: &mut Ui, width: f32, i: usize, s: &Station) -> Option<PathBuf> {
        let label = self.t("radioStationOpen");
        let bw = self.look.quiet_width(ui, &label);
        let text_w = width - bw - 36.0;
        let mut notes: Vec<String> = Vec::new();
        if s.songs == 0 {
            notes.push(self.t("radioNoSongs"));
        }
        if s.cut {
            notes.push(self.tf("radioTooMany", &[&radio::MOST.to_string()]));
        }
        let heights: Vec<f32> = notes.iter().map(|n| ui.painter().layout(n.clone(), look::regular(11.5), Color32::WHITE, text_w).size().y).collect();
        let h = 8.0 + 20.0 + 18.0 + heights.iter().map(|x| x + 2.0).sum::<f32>() + 8.0;
        let (rr, _) = ui.allocate_exact_size(vec2(width, h.max(48.0)), egui::Sense::hover());
        ui.add_space(5.0);
        let p = ui.painter();
        p.rect_filled(rr, egui::CornerRadius::same(8), c("#281a35"));
        p.rect_stroke(rr, egui::CornerRadius::same(8), egui::Stroke::new(1.0, c("#3a2a44")), egui::StrokeKind::Inside);
        let (tx, mut ty) = (rr.left() + 12.0, rr.top() + 8.0);
        p.text(pos2(tx, ty), Align2::LEFT_TOP, &s.name, look::semibold(13.5), if s.songs > 0 { c(look::FG) } else { c("#a89cae") });
        ty += 20.0;
        let counts = self.tf("radioCounts", &[&s.songs.to_string(), &s.dj.to_string(), &s.jingles.to_string()]);
        p.text(pos2(tx, ty), Align2::LEFT_TOP, counts, look::regular(11.5), fade(c(look::FG), 0.75));
        ty += 18.0;
        for (n, hh) in notes.iter().zip(heights.iter()) {
            self.look.para(ui, tx, ty, text_w, n, look::regular(11.5), c("#ffd166"));
            ty += hh + 2.0;
        }
        let br = Rect::from_min_size(pos2(rr.right() - 12.0 - bw, rr.center().y - 15.5), vec2(bw, 31.0));
        let resp = self.look.quiet(ui, br, &format!("radio-station-{}", i), &label, true);
        let got = resp.clicked().then(|| s.dir.clone());
        resp.on_hover_text(self.t("radioStationOpenTip"));
        got
    }

    /// Where the runtime looks for Piper (`what` "piper") or its voices ("voices"): the folder and
    /// who named it (the variable of the fork's own switches or the environment; '' the launcher's
    /// setting or the runtime's own place, _voice in the radio folder).
    fn radio_voice_place(&self, what: &str) -> Option<(PathBuf, String)> {
        let kin = self.radio_kin();
        let n = format!("{}_RADIO_{}", kin, what.to_ascii_uppercase());
        if let Some(d) = self.radio_var(&n).and_then(|v| radio::linux_path(&v)) {
            return Some((d, n));
        }
        let set = if what == "piper" { &self.cfg.radio_piper } else { &self.cfg.radio_voices };
        if !set.trim().is_empty() {
            return radio::linux_path(set).map(|d| (d, String::new()));
        }
        self.radio_place_own().map(|p| (p.dir.join(radio::VOICE_TOOLS).join(what), String::new()))
    }
    /// What is found for the spoken DJ: the lines to say, and whether it can speak.
    fn radio_voice_state(&self) -> (Vec<String>, bool) {
        let mut lines = Vec::new();
        let piper = self.radio_voice_place("piper");
        let found = piper.as_ref().and_then(|(d, _)| radio::find_piper(d));
        match (&piper, &found) {
            (_, Some(f)) => lines.push(self.tf("radioPiperFound", &[&f.display().to_string()])),
            (Some((d, _)), None) => lines.push(self.tf("radioPiperMissing", &[&d.display().to_string()])),
            (None, None) => lines.push(self.tf("radioPiperMissing", &[&self.cfg.radio_piper])),
        }
        if let Some((_, by)) = piper.as_ref().filter(|(_, by)| !by.is_empty()) {
            let l = lines.last_mut().unwrap();
            l.push(' ');
            l.push_str(&self.tf("radioVoiceSwitch", &[by]));
        }
        let voices = self.radio_voice_place("voices");
        let (de, en) = voices.as_ref().map(|(d, _)| radio::voice_count(d)).unwrap_or((0, 0));
        let vdir = voices.as_ref().map(|(d, _)| d.display().to_string()).unwrap_or_else(|| self.cfg.radio_voices.clone());
        lines.push(if de + en > 0 { self.tf("radioVoicesFound", &[&de.to_string(), &en.to_string(), &vdir]) } else { self.tf("radioVoicesMissing", &[&vdir]) });
        if let Some((_, by)) = voices.as_ref().filter(|(_, by)| !by.is_empty()) {
            let l = lines.last_mut().unwrap();
            l.push(' ');
            l.push_str(&self.tf("radioVoiceSwitch", &[by]));
        }
        let want = radio::dj_voice(&self.cfg);
        let lang_ok = match want {
            "de" if de + en > 0 && de == 0 => {
                lines.push(self.tf("radioVoiceLangMissing", &[&self.t("radioVoiceDe")]));
                false
            }
            "en" if de + en > 0 && en == 0 => {
                lines.push(self.tf("radioVoiceLangMissing", &[&self.t("radioVoiceEn")]));
                false
            }
            _ => true,
        };
        let ready = found.is_some() && de + en > 0 && lang_ok;
        if ready {
            lines.push(self.t("radioVoiceReady"));
        }
        (lines, ready)
    }
    /// A folder of the spoken DJ: its label, the field (empty: the runtime's own, said under it),
    /// Browse and Clear. The height it took, and whether it changed.
    fn radio_folder_row(&mut self, ui: &mut Ui, x: f32, y: f32, w: f32, what: &str) -> (f32, bool) {
        let key = if what == "piper" { "radioPiper" } else { "radioVoices" };
        let mut h = self.radio_label(ui, x, y, key);
        let (browse, clear) = (self.t("radioBrowse"), self.t("radioPathClear"));
        let (bw, cw) = (self.look.quiet_width(ui, &browse), self.look.quiet_width(ui, &clear));
        let mut text = if what == "piper" { self.cfg.radio_piper.clone() } else { self.cfg.radio_voices.clone() };
        let before = text.clone();
        let field = self.look.field(ui, Rect::from_min_size(pos2(x, y + h), vec2(w - bw - cw - 16.0, 31.0)), &format!("radio-{}-field", what), &mut text, "");
        let done = field.lost_focus();
        field.on_hover_text(self.t(&format!("{}Tip", key)));
        let resp = self.look.quiet(ui, Rect::from_min_size(pos2(x + w - bw - cw - 6.0, y + h), vec2(bw, 31.0)), &format!("radio-{}-browse", what), &browse, true);
        if resp.clicked() {
            let from = if text.trim().is_empty() { self.radio_voice_place(what).map(|(d, _)| d.display().to_string()).unwrap_or_default() } else { text.clone() };
            self.open_browser(if what == "piper" { crate::app::Pick::RadioPiper } else { crate::app::Pick::RadioVoices }, &from);
        }
        resp.on_hover_text(self.t(if what == "piper" { "radioBrowsePiper" } else { "radioBrowseVoices" }));
        let resp = self.look.quiet(ui, Rect::from_min_size(pos2(x + w - cw, y + h), vec2(cw, 31.0)), &format!("radio-{}-clear", what), &clear, true);
        let cleared = resp.clicked();
        resp.on_hover_text(self.t("radioPathClearTip"));
        if cleared {
            text.clear();
        }
        if done {
            text = text.trim().to_string();
        }
        let changed = text != before;
        let target = if what == "piper" { &mut self.cfg.radio_piper } else { &mut self.cfg.radio_voices };
        *target = text;
        h += 31.0 + 3.0;
        if target.trim().is_empty() {
            let own = self.radio_voice_place(what).map(|(d, _)| d.display().to_string()).unwrap_or_default();
            h += self.look.para(ui, x, y + h, w, &self.tf("radioPathEmpty", &[&own]), look::regular(11.0), fade(c(look::FG), 0.6));
        }
        (h + 8.0, changed)
    }
    /// The spoken DJ: its choice, the folders of Piper and its voices, what is found there, and how
    /// to get them; where the runtime has none, a line that says so. The height it took, and
    /// whether a setting changed.
    fn radio_voice_part(&mut self, ui: &mut Ui, x: f32, y: f32, w: f32) -> (f32, bool) {
        let mut h = self.radio_label(ui, x, y, "radioVoice");
        let mut changed = false;
        let Some(p) = self.prog.as_ref() else { return (h, false) };
        if !p.radio_voice {
            let name = p.file.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
            h += self.look.para(ui, x, y + h, w, &self.tf("radioVoiceNotIn", &[&name]), look::regular(11.5), c("#ffd166"));
            return (h + 10.0, false);
        }
        let now = radio::dj_voice(&self.cfg);
        let keys = ["radioVoiceOff", "radioVoiceAuto", "radioVoiceDe", "radioVoiceEn"];
        let items: Vec<(String, bool)> = radio::DJ_VOICES.iter().zip(keys).map(|(v, k)| (self.t(k), *v == now)).collect();
        let (hit, ch) = self.look.chips(ui, x, y + h, w, "radio-dj-voice", &items, true);
        if let Some(i) = hit {
            self.cfg.radio_dj_voice = radio::DJ_VOICES[i].to_string();
            changed = true;
            // (Anything but off where Piper or the voice is missing: the offer to fetch them.)
            if !radio::dj_voice(&self.cfg).is_empty() && !self.voices_needed().is_empty() {
                self.ask_voices();
            }
        }
        h += ch + 3.0;
        let tag = if radio::dj_voice(&self.cfg).is_empty() { "radioVoiceOffTag" } else { "radioVoiceOnTag" };
        h += self.look.para(ui, x, y + h, w, &self.t(tag), look::regular(11.5), fade(c(look::FG), 0.65)) + 8.0;
        for what in ["piper", "voices"] {
            let (fh, fc) = self.radio_folder_row(ui, x, y + h, w, what);
            h += fh;
            changed |= fc;
        }
        let (lines, ready) = self.radio_voice_state();
        h += self.look.para(ui, x, y + h, w, &lines.join("\n"), look::regular(11.5), if ready { c("#7ee0a0") } else { c("#ffd166") }) + 6.0;
        h += self.voice_fetch_row(ui, x, y + h, w);
        h += self.look.para(ui, x, y + h, w, &self.t("radioVoiceHow"), look::regular(11.0), fade(c(look::FG), 0.65)) + 10.0;
        (h, changed)
    }
    /// "Fetch Piper and voices …" where something is missing, "Remove Piper and voices" where the
    /// launcher fetched some, the licence texts' folder; while fetching, a line that says so. The
    /// height it took.
    fn voice_fetch_row(&mut self, ui: &mut Ui, x: f32, y: f32, w: f32) -> f32 {
        let Some(root) = self.voice_root() else { return 0.0 };
        let mut h = 0.0;
        if self.voice_busy {
            h += self.look.para(ui, x, y, w, &self.t("voiceFetchingBar"), look::regular(11.5), c("#ffd166")) + 6.0;
            return h;
        }
        let (get, del) = (self.t("voiceGet"), self.t("voiceRemove"));
        let mut bx = x;
        if !self.voices_needed().is_empty() {
            let gw = self.look.quiet_width(ui, &get);
            let r = self.look.quiet(ui, Rect::from_min_size(pos2(bx, y), vec2(gw, 29.0)), "radio-voice-get", &get, !self.dll_busy);
            if r.clicked() {
                self.ask_voices();
            }
            r.on_hover_text(self.tf("voiceGetTip", &[&root.display().to_string()]));
            bx += gw + 8.0;
        }
        if !crate::voiceget::fetched(&root).is_empty() {
            let dw = self.look.quiet_width(ui, &del);
            let r = self.look.quiet(ui, Rect::from_min_size(pos2(bx, y), vec2(dw, 29.0)), "radio-voice-remove", &del, true);
            if r.clicked() {
                self.ask = Some(crate::app::Ask::VoiceRemove);
            }
            r.on_hover_text(self.tf("voiceRemoveTip", &[&root.display().to_string()]));
            bx += dw + 8.0;
        }
        if bx > x {
            h += 29.0 + 8.0;
        }
        if let Some(d) = crate::voiceget::licences(&root) {
            h += self.look.para(ui, x, y + h, w, &self.tf("voiceLicences", &[&d.display().to_string()]), look::regular(11.0), fade(c(look::FG), 0.65)) + 6.0;
        }
        h
    }

    /// Where the launcher puts Piper and the voices: _voice in the radio folder, where the runtime
    /// looks by itself.
    fn voice_root(&self) -> Option<PathBuf> {
        self.radio_place_own().map(|p| crate::voiceget::root(&p.dir))
    }
    /// What is missing where the runtime will look (the folders named, else its own): piper, de, en.
    pub fn voices_needed(&self) -> Vec<&'static str> {
        if !self.prog.as_ref().is_some_and(|p| p.radio_voice) {
            return Vec::new();
        }
        let piper = self.radio_voice_place("piper").map(|(d, _)| d);
        let voices = self.radio_voice_place("voices").map(|(d, _)| d);
        crate::voiceget::needed(radio::dj_voice(&self.cfg), piper.as_deref(), voices.as_deref())
    }
    /// "Fetch Piper and voices …": the question for what is missing, or that nothing is.
    pub fn ask_voices(&mut self) {
        if self.voice_busy || self.shot_mode() || self.ask.is_some() {
            return;
        }
        let need = self.voices_needed();
        if need.is_empty() {
            self.say(&self.t("voiceNothing"));
            return;
        }
        self.ask = Some(crate::app::Ask::VoiceGet(need));
    }
    /// The question's text.
    pub fn voice_ask_text(&self, ids: &[&'static str]) -> String {
        let de = self.lang == "de";
        let mut total = 0u64;
        let parts: Vec<String> = ids
            .iter()
            .filter_map(|id| crate::voiceget::by_id(id))
            .map(|k| {
                total += k.size();
                self.tf(&format!("voiceGetKind_{}", k.id), &[k.version, &mb(k.size(), de), "\n", k.page])
            })
            .collect();
        let root = self.voice_root().map(|d| d.display().to_string()).unwrap_or_default();
        self.tf("voiceGetAsk", &[&parts.join("\n\n"), &root, "\n", &mb(total, de)])
    }
    pub fn voice_remove_text(&self) -> String {
        let list: Vec<String> = self.voice_root().map(|r| crate::voiceget::fetched(&r)).unwrap_or_default().iter().map(|p| format!("  {}", p.display())).collect();
        self.tf("voiceRemoveAsk", &[&list.join("\n"), "\n"])
    }
    /// The kinds fetched one after the other, beside the window.
    pub fn fetch_voices(&mut self, ids: Vec<&'static str>) {
        let kinds: Vec<&'static crate::voiceget::Kind> = ids.iter().filter_map(|id| crate::voiceget::by_id(id)).collect();
        let Some(root) = self.voice_root() else { return };
        if kinds.is_empty() || self.voice_busy {
            return;
        }
        self.voice_busy = true;
        let total: u64 = kinds.iter().map(|k| k.size()).sum();
        self.progress = Some((0, total));
        self.say(&self.tf("voiceFetching", &[&kinds.iter().map(|k| k.who).collect::<Vec<_>>().join(", "), &mb(total, self.lang == "de")]));
        let tx = self.tx.clone();
        std::thread::spawn(move || {
            let t2 = tx.clone();
            let r = crate::voiceget::fetch(&kinds, &root, &crate::voiceget::from_source, &move |a| {
                let _ = t2.send(crate::app::Msg::Progress(a, total));
            });
            let _ = tx.send(crate::app::Msg::VoiceGot(kinds.iter().map(|k| k.id).collect(), root, r));
        });
    }
    /// What came of the fetch. A folder named in the settings that lacks what is needed is
    /// emptied, so that the runtime's own counts.
    pub fn voices_got(&mut self, ids: Vec<&'static str>, root: PathBuf, r: Result<(), String>) {
        self.voice_busy = false;
        self.progress = None;
        if let Err(e) = r {
            self.say(&self.tf("voiceFailed", &[&e]));
            return;
        }
        let names: Vec<&str> = ids.iter().filter_map(|id| crate::voiceget::by_id(id)).map(|k| k.who).collect();
        self.say(&self.tf("voiceGot", &[&names.join(", "), &root.display().to_string()]));
        let piper = self.cfg.radio_piper.trim().to_string();
        if !piper.is_empty() && radio::linux_path(&piper).and_then(|d| radio::find_piper(&d)).is_none() {
            self.say(&self.tf("voiceOverrideCleared", &[&piper]));
            self.cfg.radio_piper.clear();
        }
        let voices = self.cfg.radio_voices.trim().to_string();
        if !voices.is_empty() {
            let (de, en) = radio::linux_path(&voices).map(|d| radio::voice_count(&d)).unwrap_or((0, 0));
            if crate::voiceget::langs(radio::dj_voice(&self.cfg)).iter().any(|l| (*l == "de" && de == 0) || (*l == "en" && en == 0)) {
                self.say(&self.tf("voiceOverrideCleared", &[&voices]));
                self.cfg.radio_voices.clear();
            }
        }
        self.save_cfg();
    }
    /// What the launcher fetched removed (after the question).
    pub fn remove_voices(&mut self) {
        let Some(root) = self.voice_root() else { return };
        if self.voice_busy {
            return;
        }
        let (gone, bad) = crate::voiceget::remove(&root);
        if bad.is_empty() {
            self.say(&self.tf("voiceRemoved", &[&gone.to_string(), &root.display().to_string()]));
        } else {
            self.say(&self.tf("voiceRemoveFailed", &[&bad.join("; ")]));
        }
    }

    /// The right card: the settings, what the next start passes, how it works and the guide. The
    /// height it took.
    fn radio_settings(&mut self, ui: &mut Ui, r: Rect) -> f32 {
        let (x, w) = (r.left() + 22.0, r.width() - 44.0);
        let mut y = r.top() + 16.0;
        let mut changed = false;
        y += self.look.head(ui, x, y, &self.t("hRadioSettings")) + 6.0;
        let (resp, h) = self.look.switch(ui, x, y, w, "radio-on", &self.t("radioOn"), &self.t("radioOnTag"), self.cfg.radio_on, true);
        if resp.clicked() {
            self.cfg.radio_on = !self.cfg.radio_on;
            changed = true;
        }
        y += h + 4.0;
        // (A number written into the settings by hand gets a chip of its own.)
        let chips = |all: &mut Vec<u32>, now: u32| {
            if !all.contains(&now) {
                all.push(now);
                all.sort_unstable();
            }
        };
        y += self.radio_label(ui, x, y, "radioVolume");
        let mut vols: Vec<u32> = (0..=10).map(|n| n * 10).collect();
        chips(&mut vols, self.cfg.radio_volume);
        let items: Vec<(String, bool)> = vols.iter().map(|v| (v.to_string(), *v == self.cfg.radio_volume)).collect();
        let (hit, h) = self.look.chips(ui, x, y, w, "radio-volume", &items, true);
        if let Some(i) = hit {
            self.cfg.radio_volume = vols[i];
            changed = true;
        }
        y += h + 4.0;
        y += self.radio_label(ui, x, y, "radioDj");
        let mut djs: Vec<u32> = (0..=10).collect();
        chips(&mut djs, self.cfg.radio_dj_every);
        let items: Vec<(String, bool)> = djs.iter().map(|v| (v.to_string(), *v == self.cfg.radio_dj_every)).collect();
        let (hit, h) = self.look.chips(ui, x, y, w, "radio-dj", &items, true);
        if let Some(i) = hit {
            self.cfg.radio_dj_every = djs[i];
            changed = true;
        }
        y += h + 4.0;
        y += self.radio_label(ui, x, y, "radioKey");
        let mut keys: Vec<String> = radio::KEYS.iter().map(|k| k.to_string()).collect();
        let now = self.cfg.radio_key.trim().to_string();
        if !now.is_empty() && radio::key_ok(&now) && !keys.contains(&now) {
            keys.push(now.clone());
        }
        let items: Vec<(String, bool)> = keys.iter().map(|k| (self.radio_key_text(k), *k == now || (now.is_empty() && k == "."))).collect();
        let key_y = y;
        y += 25.0 + 14.0;
        let (resp, h) = self.look.switch(ui, x, y, w, "radio-game", &self.t("radioGame"), &self.t("radioGameTag"), self.cfg.radio_game_radio, true);
        if resp.clicked() {
            self.cfg.radio_game_radio = !self.cfg.radio_game_radio;
            changed = true;
        }
        y += h + 6.0;
        // (The stations on the car's radio wheel: only where the runtime knows the switch.)
        let in_menu = self.prog.as_ref().is_some_and(|p| p.radio_in_menu);
        if in_menu {
            let (resp, h) = self.look.switch(ui, x, y, w, "radio-in-menu", &self.t("radioInMenu"), &self.t("radioInMenuTag"), self.cfg.radio_in_menu, true);
            if resp.clicked() {
                self.cfg.radio_in_menu = !self.cfg.radio_in_menu;
                changed = true;
            }
            y += h + 6.0;
        }
        // The spoken DJ.
        let (h, dj_changed) = self.radio_voice_part(ui, x, y, w);
        y += h;
        changed |= dj_changed;
        // What the next start passes for it, and what the fork's own switches set.
        let kin = self.radio_kin();
        let mut sw = radio::switches(&self.cfg, &kin);
        sw.extend(radio::menu_switch(&self.cfg, &kin, in_menu));
        sw.extend(radio::voice_switches(&self.cfg, &kin, self.prog.as_ref().is_some_and(|p| p.radio_voice)));
        let mut passed = if sw.is_empty() {
            self.t("radioPassedNone")
        } else {
            self.tf("radioPassed", &[&sw.iter().map(|(k, v)| format!("{}={}", k, v)).collect::<Vec<_>>().join("   ")])
        };
        let own = plan::own_switches(&self.fork().map(|f| f.switches.clone()).unwrap_or_default());
        let mine: Vec<String> = own.iter().filter(|(k, _)| k.starts_with(&format!("{}_RADIO", kin))).map(|(k, v)| format!("{}={}", k, v)).collect();
        if !mine.is_empty() {
            passed.push('\n');
            passed.push_str(&self.tf("radioPassedOwn", &[&mine.join("   ")]));
        }
        y += self.look.para(ui, x, y, w, &passed, look::regular(11.5), fade(c(look::FG), 0.7)) + 14.0;
        // How it works, and the guide where the runtime has it.
        y += self.look.head(ui, x, y, &self.t("hRadioHow")) + 2.0;
        y += self.look.para(ui, x, y, w, &self.t("radioHow"), look::regular(12.0), fade(c(look::FG), 0.85)) + 10.0;
        if let Some(doc) = self.radio_docs() {
            let label = self.t("radioDocs");
            let bw = self.look.quiet_width(ui, &label);
            let resp = self.look.quiet(ui, Rect::from_min_size(pos2(x, y), vec2(bw, 31.0)), "radio-docs", &label, true);
            if resp.clicked() {
                open_file(&doc);
            }
            resp.on_hover_text(self.tf("radioDocsTip", &[&doc.display().to_string()]));
            y += 31.0;
        }
        // (The list of keys last: open, it lies over what is under it.)
        let (hit, _) = self.look.dropdown(ui, x, key_y, 240.0_f32.min(w), "radio-key", &items, true);
        if let Some(i) = hit {
            self.cfg.radio_key = keys[i].clone();
            changed = true;
        }
        if changed {
            self.save_cfg();
        }
        y + 16.0 - r.top()
    }
}

/// Bytes as MB with one decimal, a comma in German.
fn mb(bytes: u64, de: bool) -> String {
    let s = format!("{:.1}", bytes as f64 / 1048576.0);
    if de {
        s.replace('.', ",")
    } else {
        s
    }
}
