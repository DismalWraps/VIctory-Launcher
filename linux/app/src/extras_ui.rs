// What came with the Windows launcher 1.8.0, as the window shows it: finding the game (the
// magnifier beside its field), cleaning up the game's folder (its question and its progress),
// the shader and runtime caches (the PC check's rows, their questions, the lines under "Ready to
// play"), and the owner's own background picture. The work itself is in gamefolder.rs and
// caches.rs.

use crate::app::{App, Ask, Msg, Pick};
use crate::caches::{self, Clear, Measure};
use crate::gamefolder::{self, CleanPlan};
use crate::look::{self, c, fade};
use eframe::egui::{self, pos2, vec2, Align2, Color32, CornerRadius, Rect, Stroke, StrokeKind, Ui};
use std::path::{Path, PathBuf};
use std::sync::atomic::Ordering;
use std::time::Duration;

/// The question of the clean-up while it is open: the plan, the folder typed, whether to delete
/// instead, and whether the folder typed was refused.
#[derive(Clone, Debug)]
pub struct CleanAsk {
    pub plan: CleanPlan,
    pub to: String,
    pub delete: bool,
    pub bad: bool,
}

impl App {
    /// Bytes as GB with one place, in the window's language.
    pub fn gb(&self, bytes: u64) -> String {
        let s = format!("{:.1}", bytes as f64 / caches::GB as f64);
        if self.lang == "de" { s.replace('.', ",") } else { s }
    }
    fn home_short(&self, p: &Path) -> String {
        let home = crate::store::home().display().to_string();
        let s = p.display().to_string();
        if home.len() > 1 && s.starts_with(&home) { s.replacen(&home, "~", 1) } else { s }
    }

    // ---- Finding the game ----
    pub fn find_game(&mut self) {
        if self.finding_game {
            return;
        }
        self.finding_game = true;
        self.say(&self.t("findGameLooking"));
        let tx = self.tx.clone();
        std::thread::spawn(move || {
            let found = gamefolder::find_copies(&gamefolder::search_roots(), Duration::from_secs(40));
            let _ = tx.send(Msg::GameCopies(found));
        });
    }
    pub fn found_game(&mut self, mut f: gamefolder::Found) {
        self.finding_game = false;
        if f.slow {
            self.say(&self.tf("findGameSlow", &["40"]));
        }
        // (Only the game's folders are offered: one of Palmline's own, or without the game's files,
        // is said and passed over.)
        let copies = std::mem::take(&mut f.copies);
        for p in copies {
            if self.game_check(&p.display().to_string()).ok() {
                f.copies.push(p);
            } else {
                self.say(&self.tf("findGameSkipped", &[&p.display().to_string()]));
            }
        }
        if f.copies.is_empty() {
            return self.say(&self.t("findGameNone"));
        }
        self.ask = Some(Ask::FindGame(f.copies, 0));
    }
    /// The question for the copy `i` of `list`: its title, the text, and the "next" button.
    pub fn find_game_ask(&self, list: &[PathBuf], i: usize) -> (String, String) {
        let p = &list[i];
        let read = p.parent().and_then(gamefolder::read_config).unwrap_or_default();
        let said = [read.name, read.version].into_iter().filter(|s| !s.is_empty()).collect::<Vec<_>>().join("  ·  ");
        (self.tf("findGameTitle", &[&(i + 1).to_string(), &list.len().to_string()]), self.tf("findGameAsk", &[&said, "\n\n", &p.display().to_string()]))
    }
    /// The look at the folder given as the game's, with the programs of the forks this launcher
    /// knows (never the title) and the folders no other file of which is: the launcher's own and
    /// the runtimes' (gamefolder::check_folder_beside).
    pub fn game_check(&self, path: &str) -> gamefolder::FolderCheck {
        let mut programs: Vec<String> = Vec::new();
        let mut own: Vec<(PathBuf, &str)> = Vec::new();
        if let Some(d) = crate::app::package_dir() {
            own.push((d, "launcher"));
        }
        let mut files: Vec<PathBuf> = self.cfg.forks.values().filter(|f| !f.program_file.trim().is_empty()).map(|f| PathBuf::from(f.program_file.trim())).collect();
        if let Some(p) = &self.prog {
            files.push(p.file.clone());
            own.push((p.root.clone(), "runtime"));
        }
        for f in files {
            if let Some(n) = f.file_name() {
                programs.push(n.to_string_lossy().into_owned());
            }
            if let Some(d) = f.parent() {
                own.push((d.to_path_buf(), "runtime"));
            }
        }
        for d in self.cfg.forks.values().map(|f| f.dir.trim()).chain(std::iter::once(self.cfg.runtime.trim())).filter(|d| !d.is_empty()) {
            own.push((PathBuf::from(d), "runtime"));
        }
        gamefolder::check_folder_beside(path, &programs, &own)
    }
    /// What is expected in place of what was refused: of a file that is not the game, the game's
    /// program in the game's folder; else the game's folder.
    pub fn game_folder_want(&self, c: &gamefolder::FolderCheck) -> String {
        self.t(if c.not_the_file() { "gameNotGame" } else { "gameBadWant" })
    }
    /// What a look at the game's folder that refused it found, in a sentence.
    pub fn game_folder_text(&self, c: &gamefolder::FolderCheck) -> String {
        let folder = c.folder.display().to_string();
        match c.why {
            Some(gamefolder::NotGame::Runtime) => self.tf("gameBadRuntime", &[&c.file, &c.folder.join(&c.file).display().to_string()]),
            Some(gamefolder::NotGame::Own) => self.tf(if c.own == "launcher" { "gameBadOwnLauncher" } else { "gameBadOwnRuntime" }, &[&c.file, &folder]),
            Some(gamefolder::NotGame::Package) => self.tf("gameBadPackage", &[&folder, &c.runtime]),
            Some(gamefolder::NotGame::NoProgram) => {
                let found = if c.found.is_empty() {
                    self.t("gameBadNothing")
                } else if c.more > 0 {
                    format!("{} {}", c.found.join(", "), self.tf("gameBadMore", &[&c.more.to_string()]))
                } else {
                    c.found.join(", ")
                };
                self.tf("gameBadNoExe", &[&folder, &found])
            }
            Some(gamefolder::NotGame::NoArchive) => self.tf("gameBadNoRpf", &[&folder]),
            _ => self.tf("notFound", &[self.cfg.exe.trim()]),
        }
    }
    /// Whether the folder given as the game's is (gamefolder::check_folder), before anything is
    /// translated or started. Where it is not, that is said, the question with "Choose another
    /// folder" is set, and false comes back. A path that names nothing is said where it is used.
    pub fn game_folder_fine(&mut self) -> bool {
        if self.cfg.exe.trim().is_empty() || self.game_dir().is_none() {
            return true;
        }
        let c = self.game_check(&self.cfg.exe);
        if c.ok() {
            return true;
        }
        let text = self.game_folder_text(&c);
        let want = self.game_folder_want(&c);
        self.say(&format!("✗ {} {}", text, want));
        self.ask = Some(Ask::GameFolder(format!("{}\n\n{}", text, want), c.not_the_file()));
        false
    }
    pub fn take_game(&mut self, exe: &Path) {
        self.cfg.exe = exe.display().to_string();
        self.save_cfg();
        self.say(&self.tf("findGameSaid", &[&exe.display().to_string()]));
    }

    // ---- Cleaning up the game's folder ----
    /// The folders that stay where they lie inside the game's: the launcher's own, the runtime's,
    /// and the one the files went to before.
    fn clean_keep(&self) -> Vec<PathBuf> {
        let mut v = Vec::new();
        if let Some(d) = crate::app::package_dir() {
            v.push(d);
        }
        if let Some(p) = &self.prog {
            if let Some(d) = p.file.parent() {
                v.push(d.to_path_buf());
            }
        }
        if !self.cfg.runtime.trim().is_empty() {
            v.push(PathBuf::from(self.cfg.runtime.trim()));
        }
        if !self.cfg.cleanup_dir.trim().is_empty() {
            v.push(PathBuf::from(self.cfg.cleanup_dir.trim()));
        }
        v.push(self.store.dir.clone());
        v
    }
    pub fn busy_for_clean(&self) -> bool {
        self.session.is_some() || self.clean_job.is_some()
    }
    /// The button's click: look, then ask.
    pub fn clean_look(&mut self) {
        if self.clean_job.is_some() {
            return;
        }
        let Some(game) = self.game_dir() else { return self.say(&self.tf("notFound", &[self.cfg.exe.trim()])) };
        if self.busy_for_clean() {
            return self.say(&self.t("cleanBusy"));
        }
        self.say(&self.t("cleanLooking"));
        let plan = gamefolder::clean_plan(&game, &gamefolder::lists(), &self.clean_keep());
        let Some(list) = &plan.list else { return self.say(&self.tf("cleanNoList", &[&plan.present.to_string(), &plan.listed.to_string()])) };
        if plan.extra.is_empty() {
            return self.say(&self.tf("cleanNothing", &[&list.title]));
        }
        let to = if self.cfg.cleanup_dir.trim().is_empty() {
            let leaf = game.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
            game.parent().map(|p| p.join(format!("{} extras", leaf))).unwrap_or_default().display().to_string()
        } else {
            self.cfg.cleanup_dir.clone()
        };
        self.clean = Some(CleanAsk { plan, to, delete: false, bad: false });
    }
    /// The plan's question text: how many files, which (the first twelve), what stays.
    pub fn clean_text(&self, plan: &CleanPlan) -> String {
        let de = self.lang == "de";
        let mut shown: Vec<String> = plan.extra.iter().take(12).map(|(n, s)| format!("  {}  ({})", n, gamefolder::size_text(*s, de))).collect();
        if plan.extra.len() > 12 {
            shown.push(format!("  {}", self.tf("cleanMoreFiles", &[&(plan.extra.len() - 12).to_string()])));
        }
        let title = plan.list.as_ref().map(|l| l.title.clone()).unwrap_or_default();
        let mut text = self.tf("cleanAsk", &[&plan.extra.len().to_string(), &gamefolder::size_text(plan.bytes, de), &title, "\n", &shown.join("\n")]);
        if !plan.kept.is_empty() {
            let kept: Vec<String> = plan.kept.iter().take(4).map(|k| self.home_short(k)).collect();
            text.push_str(&format!("\n\n{}", self.tf("cleanKept", &[&kept.join(", ")])));
        }
        text
    }
    /// The question of the clean-up, over the window.
    pub fn clean_card(&mut self, ui: &mut Ui, r: Rect) {
        let Some(mut a) = self.clean.take() else { return };
        let p = ui.painter().clone();
        p.rect_filled(r, CornerRadius::ZERO, Color32::from_black_alpha(150));
        let text = self.clean_text(&a.plan);
        let w = 640.0;
        let tw = w - 52.0;
        let text_h = p.layout(text.clone(), look::regular(12.5), Color32::WHITE, tw).size().y;
        let h = 22.0 + 30.0 + text_h + 16.0 + 24.0 + 32.0 + 14.0 + 44.0 + if a.bad { 24.0 } else { 0.0 } + 20.0 + 44.0;
        let card = Rect::from_center_size(r.center(), vec2(w, h.min(r.height() - 40.0)));
        let shadow = egui::epaint::Shadow { offset: [0, 0], blur: 36, spread: 0, color: fade(c(look::PINK), 0.4) };
        p.add(shadow.as_shape(card, CornerRadius::same(16)));
        p.rect_filled(card, CornerRadius::same(16), c("#fb1b1224"));
        p.rect_stroke(card, CornerRadius::same(16), Stroke::new(1.0, c("#99e2cce8")), StrokeKind::Inside);
        let x = card.left() + 26.0;
        let mut y = card.top() + 22.0;
        p.text(pos2(x, y), Align2::LEFT_TOP, self.t("cleanTitle"), look::bold(18.0), c(look::FG));
        y += 30.0;
        y += self.look.para(ui, x, y, tw, &text, look::regular(12.5), fade(c(look::FG), 0.92)) + 16.0;
        let op = if a.delete { 0.45 } else { 1.0 };
        p.text(pos2(x, y), Align2::LEFT_TOP, self.t("cleanTo"), look::semibold(12.5), fade(c(look::FG), op));
        y += 24.0;
        let field = Rect::from_min_size(pos2(x, y), vec2(tw - 48.0, 32.0));
        if a.delete {
            p.rect_filled(field, CornerRadius::same(2), c("#1a1121"));
            p.with_clip_rect(field.shrink(6.0)).text(pos2(field.left() + 8.0, field.center().y), Align2::LEFT_CENTER, &a.to, look::regular(12.0), fade(c(look::FG), 0.4));
        } else {
            let resp = self.look.field(ui, field, "clean-to", &mut a.to, "");
            resp.on_hover_text(self.t("cleanToTip"));
        }
        if self.look.quiet(ui, Rect::from_min_size(pos2(field.right() + 8.0, y), vec2(40.0, 32.0)), "clean-pick", "…", !a.delete).clicked() {
            let from = a.to.clone();
            self.clean = Some(a);
            self.open_browser(Pick::CleanDir, &from);
            return;
        }
        y += 32.0 + 14.0;
        let (resp, sh) = self.look.switch(ui, x, y, tw, "clean-delete", &self.t("cleanDelete"), &self.t("cleanDeleteTag"), a.delete, true);
        if resp.clicked() {
            a.delete = !a.delete;
            a.bad = false;
        }
        y += sh + 4.0;
        if a.bad {
            self.look.para(ui, x, y, tw, &self.t("cleanBadTarget"), look::regular(12.0), c("#ffb27a"));
        }
        // The buttons: cancel, and move (or delete …), lit.
        let yes = self.t(if a.delete { "cleanDel" } else { "cleanMove" });
        let no = self.t("askNo");
        let wy = self.look.text_width(ui, &yes, look::semicond_bold(15.0)) + 60.0;
        let wn = self.look.quiet_width(ui, &no).max(110.0);
        let by = card.bottom() - 22.0 - 40.0;
        let yr = Rect::from_min_size(pos2(card.right() - 26.0 - wy, by), vec2(wy, 40.0));
        let nr = Rect::from_min_size(pos2(yr.left() - 10.0 - wn, by + 4.0), vec2(wn, 32.0));
        let yes_click = self.look.go(ui, yr, "clean-yes", &yes, true).clicked();
        let no_click = self.look.quiet(ui, nr, "clean-no", &no, true).clicked() || ui.input(|i| i.key_pressed(egui::Key::Escape));
        if no_click {
            return;
        }
        if yes_click {
            if a.delete {
                self.clean_pending = Some(a.plan);
                self.ask = Some(Ask::CleanSure);
                return;
            }
            let t = PathBuf::from(a.to.trim().trim_end_matches('/'));
            let ok = t.is_absolute() && !t.as_os_str().is_empty() && !crate::store::within(&t, &a.plan.game) && !a.plan.game.starts_with(&t);
            if !ok {
                a.bad = true;
                self.clean = Some(a);
                return;
            }
            self.cfg.cleanup_dir = t.display().to_string();
            self.save_cfg();
            self.clean_start(a.plan, Some(t));
            return;
        }
        self.clean = Some(a);
    }
    /// The answer carried out (looked at again just before: a runtime may have been started).
    pub fn clean_start(&mut self, plan: CleanPlan, target: Option<PathBuf>) {
        if self.busy_for_clean() {
            return self.say(&self.t("cleanBusy"));
        }
        let dest = target.map(|t| gamefolder::clean_dest(&t, &plan.game));
        self.clean_job = Some(gamefolder::start_clean(&plan, dest));
    }
    /// A clean-up under way: done once it is finished, said in the lines.
    pub fn clean_step(&mut self) {
        let Some(j) = self.clean_job.clone() else { return };
        if !j.finished.load(Ordering::SeqCst) {
            return;
        }
        self.clean_job = None;
        let done = j.done.load(Ordering::SeqCst).to_string();
        match &j.dest {
            Some(d) => self.say(&self.tf("cleanMoved", &[&done, &d.display().to_string()])),
            None => self.say(&self.tf("cleanDeleted", &[&done])),
        }
        let failed = j.failed.load(Ordering::SeqCst);
        if failed > 0 {
            let how = self.t(if j.dest.is_some() { "cleanFailMove" } else { "cleanFailDelete" });
            let first = j.first.lock().map(|f| f.clone()).unwrap_or_default();
            self.say(&self.tf("cleanFailed", &[&failed.to_string(), &how, &first]));
        }
        let folders = j.folders.load(Ordering::SeqCst);
        if folders > 0 {
            self.say(&self.tf("cleanFolders", &[&folders.to_string()]));
        }
    }
    /// `--poke clean=…`: look (the card), delete (the card with deleting chosen),
    /// sure (the last question before deleting), move:<folder> (carried out, waited for).
    pub fn clean_poke(&mut self, v: &str) {
        match v {
            "look" | "ask" => self.clean_look(),
            "delete" => {
                self.clean_look();
                if let Some(a) = self.clean.as_mut() {
                    a.delete = true;
                }
            }
            "sure" => {
                self.clean_look();
                if let Some(a) = self.clean.take() {
                    self.clean_pending = Some(a.plan);
                    self.ask = Some(Ask::CleanSure);
                }
            }
            _ => {
                let Some(dir) = v.strip_prefix("move:") else { return };
                self.clean_look();
                let Some(a) = self.clean.take() else { return };
                self.clean_start(a.plan, Some(PathBuf::from(dir)));
                let since = std::time::Instant::now();
                while let Some(j) = self.clean_job.clone() {
                    if j.finished.load(Ordering::SeqCst) || since.elapsed().as_secs() > 60 {
                        break;
                    }
                    std::thread::sleep(std::time::Duration::from_millis(20));
                }
                self.clean_step();
            }
        }
    }
    /// The text of the button: what it does, or how far it is.
    pub fn clean_button_text(&self) -> String {
        match &self.clean_job {
            Some(j) => self.tf("cleanWorking", &[&(j.done.load(Ordering::SeqCst) + j.failed.load(Ordering::SeqCst)).to_string(), &j.total.to_string()]),
            None => self.t("cleanButton"),
        }
    }

    // ---- The caches ----
    pub fn cache_roots(&self) -> caches::Roots {
        let mut own_dirs = Vec::new();
        let mut program = String::new();
        if let (Some(p), Some(f)) = (&self.prog, self.fork()) {
            program = p.file.file_stem().map(|s| s.to_string_lossy().to_lowercase()).unwrap_or_default();
            for (k, v) in self.own_settings(p, f) {
                if k.ends_with("_CACHE_DIR") && !v.trim().is_empty() {
                    let d = if v.starts_with('/') { Some(PathBuf::from(v.trim())) } else { crate::startfile::linux_path(&v) };
                    own_dirs.extend(d);
                }
            }
        }
        caches::Roots::from_env(&self.store.dir, &self.key_name(&self.fork_key), &program, own_dirs)
    }
    /// The caches measured anew, beside the window (not while one is cleared).
    pub fn measure_caches(&mut self) {
        if self.caches_busy {
            return;
        }
        self.caches_busy = true;
        let roots = self.cache_roots();
        let tx = self.tx.clone();
        std::thread::spawn(move || {
            let _ = tx.send(Msg::Caches(caches::measure(&roots)));
        });
    }
    /// The last measure, where it is fresh; else one begun.
    pub fn caches_now(&mut self) -> Option<Measure> {
        let fresh = self.caches.as_ref().map(|m| m.at.elapsed() < caches::FRESH).unwrap_or(false);
        if !fresh && !self.caches_busy {
            self.measure_caches();
        }
        self.caches.clone()
    }
    /// The question before a cache is cleared: its title, text and yes.
    pub fn cache_ask(&self, what: &Clear) -> (String, String, String) {
        match what {
            Clear::Driver(d, true) => {
                let dirs: Vec<String> = d.dirs.iter().filter(|x| d.own.as_ref().map(|o| !x.starts_with(o)).unwrap_or(true)).map(|x| self.home_short(x)).collect();
                (self.t("cacheAskTitle"), self.tf("cacheAsk", &[&d.old_count.to_string(), &self.gb(d.old_bytes), &dirs.join(", "), "\n\n"]), self.t("cacheYes"))
            }
            Clear::Driver(d, false) => {
                let mut dirs: Vec<String> = d.dirs.iter().map(|x| format!("  {}", self.home_short(x))).collect();
                dirs.extend(d.files.iter().map(|x| format!("  {}", self.home_short(x))));
                let name = self.t(&format!("cache_{}", d.kind));
                (self.tf("cacheAllTitle", &[&name]), self.tf("cacheAll", &[&d.count.to_string(), &self.gb(d.bytes), "\n", &dirs.join("\n"), "\n\n"]), self.t("cacheYes"))
            }
            Clear::Runtime(e) => (self.t("rtAskTitle"), self.tf("rtAsk", &[&self.home_short(&e.dir), &self.gb(e.bytes), "\n\n"]), self.t("rtYes")),
        }
    }
    pub fn clear_cache_asked(&mut self, what: Clear) {
        if self.session.is_some() {
            return self.say(&self.t("rtBusy"));
        }
        if self.caches_busy {
            return;
        }
        self.caches_busy = true;
        self.caches_clearing = true;
        let tx = self.tx.clone();
        std::thread::spawn(move || {
            let _ = tx.send(Msg::CachesCleared(caches::clear(&what)));
        });
    }
    pub fn caches_cleared(&mut self, c: caches::Cleared) {
        self.caches_busy = false;
        self.caches_clearing = false;
        if c.what.starts_with('/') {
            self.say(&self.tf("rtDone", &[&self.home_short(Path::new(&c.what)), &self.gb(c.bytes)]));
            if c.failed > 0 {
                self.say(&self.tf("rtFailed", &[&c.failed.to_string(), &c.first]));
            }
        } else {
            self.say(&self.tf("cacheDone", &[&c.files.to_string(), &self.gb(c.bytes), &c.failed.to_string()]));
        }
        // (The chosen fork's own cache gone: its preparation is to be made again.)
        if c.own || c.what == "nvidia" {
            let key = self.fork_key.clone();
            if let Some(f) = self.cfg.forks.get_mut(&key) {
                f.warmed.clear();
            }
            self.save_cfg();
        }
        self.caches = None;
        self.measure_caches();
    }
    /// The lines under "Ready to play": NVIDIA's cache at 10 GB and more, a runtime's cache that
    /// is very full (by the last measure; none is begun from here).
    pub fn cache_warnings(&self) -> Vec<String> {
        let mut out = Vec::new();
        if let Some(m) = &self.caches {
            let nv = m.nvidia_bytes();
            if nv >= 10 * caches::GB {
                out.push(self.tf("rtWarnNv", &[&self.gb(nv)]));
            }
            for e in m.runtimes.iter().filter(|e| e.full()) {
                let name = if e.name.is_empty() { e.dir.display().to_string() } else { e.name.clone() };
                out.push(self.tf("rtWarnRt", &[&name, &self.gb(e.bytes)]));
            }
        }
        out
    }

    /// The PC check's rows of the caches, from `y` on: the height they took.
    pub fn cache_rows(&mut self, ui: &mut Ui, x: f32, top: f32, w: f32) -> f32 {
        let mut y = top;
        let m = self.caches_now();
        let label_w = 150.0;
        let row = |me: &App, ui: &Ui, y: &mut f32, k: &str, v: &str, col: Color32, note: &str| {
            ui.painter().text(pos2(x, *y), Align2::LEFT_TOP, k, look::semibold(12.0), fade(c(look::FG), 0.8));
            *y += me.look.para(ui, x + label_w, *y, w - label_w, v, look::regular(12.0), col) + 2.0;
            if !note.is_empty() {
                *y += me.look.para(ui, x + label_w, *y, w - label_w, note, look::regular(11.0), fade(c(look::FG), 0.65)) + 2.0;
            }
            *y += 6.0;
        };
        let Some(m) = m else {
            let say = self.t(if self.caches_clearing { "rtCleaning" } else { "rtMeasuring" });
            row(self, ui, &mut y, &self.t("pcCache"), &say, fade(c(look::FG), 0.7), "");
            return y - top;
        };
        let mut clicked: Option<Clear> = None;
        let enabled = !self.caches_busy && self.session.is_none();
        if m.drivers.is_empty() {
            row(self, ui, &mut y, &self.t("pcCache"), &self.t("cacheNone"), fade(c(look::FG), 0.7), "");
        }
        for d in &m.drivers {
            let full = d.kind == "nvidia" && d.bytes >= 10 * caches::GB;
            let big = d.bytes >= 20 * caches::GB;
            let mut notes = Vec::new();
            let first = d.dirs.first().map(|p| self.home_short(p)).unwrap_or_default();
            let more = d.dirs.len() + d.files.len();
            notes.push(if more > 1 { format!("{} (+{})", first, more - 1) } else { first });
            notes.push(match d.kind {
                "mesa" => self.t("cacheMesa"),
                "vkd3d" => self.t("cacheVkd3d"),
                _ => String::new(),
            });
            notes.push(if full {
                self.t("cacheFull")
            } else if d.old_bytes >= caches::GB {
                self.tf("cacheOld", &[&self.gb(d.old_bytes)])
            } else if big {
                self.t("cacheBig")
            } else {
                String::new()
            });
            let note = notes.into_iter().filter(|s| !s.is_empty()).collect::<Vec<_>>().join("\n");
            let warn = full || big || d.old_bytes >= 5 * caches::GB;
            let name = self.t(&format!("cache_{}", d.kind));
            row(self, ui, &mut y, &self.t("pcCache"), &self.tf("cacheSaid", &[&name, &self.gb(d.bytes)]), if warn { c("#ffd166") } else { c(look::FG) }, &note);
            let mut buttons: Vec<(String, Clear)> = Vec::new();
            if full {
                buttons.push((self.t("cacheCleanAll"), Clear::Driver(d.clone(), false)));
            }
            if d.old_bytes >= caches::GB {
                buttons.push((self.t("cacheClean"), Clear::Driver(d.clone(), true)));
            }
            if !full && d.bytes >= 64 << 20 {
                buttons.push((self.t("cacheCleanOne"), Clear::Driver(d.clone(), false)));
            }
            if !buttons.is_empty() {
                let items: Vec<(String, bool)> = buttons.iter().map(|b| (b.0.clone(), enabled)).collect();
                let (got, bh) = self.look.buttons(ui, x + label_w, y - 4.0, w - label_w, &format!("cache-{}", d.kind), &items);
                if let Some(i) = got {
                    clicked = Some(buttons[i].1.clone());
                }
                y += bh;
            }
        }
        if self.caches_clearing {
            row(self, ui, &mut y, &self.t("pcRtCache"), &self.t("rtCleaning"), fade(c(look::FG), 0.7), "");
        }
        // (Another fork's cache under half a gigabyte is left out: not worth a row.)
        for (i, e) in m.runtimes.iter().enumerate().filter(|(_, e)| e.bytes > 0 && (e.own || e.bytes >= 512 << 20)) {
            let full = e.full();
            let parts: Vec<String> = caches::PARTS.iter().enumerate().filter(|(k, _)| e.parts[*k] >= 50 << 20).map(|(k, p)| self.tf("rtPartSaid", &[&self.t(&format!("rtPart_{}", p)), &self.gb(e.parts[k])])).collect();
            let why = if e.low_disk() { self.tf("rtLowDisk", &[&format!("{:.0}", e.free_gb)]) } else if full { self.t("rtFull") } else { String::new() };
            let name = format!("{}{}", e.name, if e.own { self.t("rtOwn") } else { String::new() });
            let note = [self.home_short(&e.dir), parts.join(" · "), why].into_iter().filter(|s| !s.is_empty()).collect::<Vec<_>>().join("\n");
            row(self, ui, &mut y, &self.t("pcRtCache"), &self.tf("rtSaid", &[&name, &self.gb(e.bytes)]), if full { c("#ffd166") } else { c(look::FG) }, &note);
            if e.bytes >= caches::GB {
                let t = self.t("rtClean");
                let bw = self.look.quiet_width(ui, &t);
                if self.look.quiet(ui, Rect::from_min_size(pos2(x + label_w, y - 4.0), vec2(bw, 29.0)), &format!("rt-clear-{}", i), &t, enabled).clicked() {
                    clicked = Some(Clear::Runtime(e.clone()));
                }
                y += 34.0;
            }
        }
        if let Some(what) = clicked {
            if self.session.is_some() {
                self.say(&self.t("rtBusy"));
            } else {
                self.ask = Some(Ask::CacheClear(what));
            }
        }
        y - top
    }

    // ---- The owner's own background picture ----
    /// Where it is kept: beside launcher.json, as .png or .jpg.
    pub fn photo_files(&self) -> [PathBuf; 2] {
        [self.store.dir.join("launcher-background.jpg"), self.store.dir.join("launcher-background.png")]
    }
    /// The picture read into a texture (None: none, or not readable, which is said).
    pub fn load_photo(&mut self, ctx: &egui::Context) {
        self.photo = None;
        let Some(file) = self.photo_files().into_iter().find(|f| f.is_file()) else { return };
        match image::open(&file) {
            Ok(img) => {
                // (A very large picture is made smaller: the card is at most 1160 wide, twice that is plenty.)
                let img = if img.width() > 2880 { img.resize(2880, 2880 * img.height() / img.width().max(1), image::imageops::FilterType::Triangle) } else { img };
                let rgba = img.to_rgba8();
                let size = [rgba.width() as usize, rgba.height() as usize];
                self.photo = Some(ctx.load_texture("photo", egui::ColorImage::from_rgba_unmultiplied(size, rgba.as_raw()), egui::TextureOptions::LINEAR));
            }
            Err(e) => self.say(&self.tf("bgUnreadable", &[&file.display().to_string(), &e.to_string()])),
        }
    }
    /// A picture chosen: read once to see that it is one, then copied (a .png or .jpg as it is,
    /// any other kind the image library reads as .png).
    pub fn set_photo(&mut self, from: &Path) {
        let kind = from.extension().map(|x| x.to_string_lossy().to_lowercase()).unwrap_or_default();
        let r = image::open(from).map_err(|e| e.to_string()).and_then(|img| {
            for f in self.photo_files() {
                let _ = std::fs::remove_file(f);
            }
            let [jpg, png] = self.photo_files();
            std::fs::create_dir_all(&self.store.dir).map_err(|e| e.to_string())?;
            match kind.as_str() {
                "jpg" | "jpeg" => std::fs::copy(from, &jpg).map(|_| ()).map_err(|e| e.to_string()),
                "png" => std::fs::copy(from, &png).map(|_| ()).map_err(|e| e.to_string()),
                _ => img.save(&png).map_err(|e| e.to_string()),
            }
        });
        if let Err(e) = r {
            self.say(&self.tf("bgNotTaken", &[&from.display().to_string(), &e]));
        }
        self.photo_due = true;
    }
    pub fn clear_photo(&mut self) {
        for f in self.photo_files() {
            let _ = std::fs::remove_file(f);
        }
        self.photo_due = true;
    }
}
