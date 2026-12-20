// The checks of the game's files as the window shows them (gamefiles.rs does the work): before a
// start the quick check and, where due, the sample check; after a session that ended on a
// damaged file both at once; the question that names the files found ("Game files are damaged");
// the full check begun from it, with its progress and Stop; and the question at its end. The
// same rules and words as the Windows launcher's launcher-gamefiles.ps1.

use crate::app::{App, Ask};
use crate::gamefiles::{self, Bad, Fit, Job, Plan, What};
use crate::look::{self, c, fade};
use eframe::egui::{self, pos2, vec2, Align2, Color32, Rect, Ui};
use std::collections::HashSet;
use std::path::PathBuf;
use std::sync::atomic::Ordering;
use std::sync::Arc;
use std::time::Instant;

/// Which question: before a start, after a session that ended on such a file, at the end of the
/// full check.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum FilesKind {
    Start,
    Crash,
    Full,
}
/// The question of the game's files: the files found (none: they look right), what the full
/// check reads, whether the samples were looked at, and what a full check found it with.
#[derive(Clone, Debug)]
pub struct FilesAsk {
    pub kind: FilesKind,
    pub bad: Vec<Bad>,
    pub game: PathBuf,
    pub gb: f64,
    pub sampled: bool,
    pub files: usize,
    pub bytes: u64,
    pub list: String,
}
/// A check under way: the job, what it is (the samples, with their plan, or the full check),
/// what it is for, and the list it goes by.
pub struct FilesRun {
    pub job: Arc<Job>,
    pub plan: Option<Plan>,
    pub kind: FilesKind,
    pub fit: Fit,
    pub began: Instant,
}

/// Bytes with the window's language's separators.
fn num(n: u64, de: bool) -> String {
    let s = n.to_string();
    let mut out = String::new();
    for (i, ch) in s.chars().enumerate() {
        if i > 0 && (s.len() - i) % 3 == 0 {
            out.push(if de { '.' } else { ',' });
        }
        out.push(ch);
    }
    out
}
fn one_place(x: f64, de: bool) -> String {
    let s = format!("{:.1}", x);
    if de { s.replace('.', ",") } else { s }
}
const GIB: f64 = (1u64 << 30) as f64;

impl App {
    /// The list of the game chosen, where its program is the one a list that comes with the
    /// launcher names (the SHA-256 kept as the version check keeps it).
    fn files_fit(&mut self) -> Option<Fit> {
        let lists = crate::gamefolder::lists();
        let known = crate::gamefolder::supported_exes(&lists);
        let exe = self.game_exe(&known)?;
        let mut seen = self.cfg.game_build_seen.clone();
        let f = gamefiles::fit_list(&exe, &lists, &mut seen);
        if seen != self.cfg.game_build_seen {
            self.cfg.game_build_seen = seen;
            self.save_cfg();
        }
        f
    }
    fn files_ask(&self, kind: FilesKind, bad: Vec<Bad>, fit: &Fit, sampled: bool) -> Ask {
        Ask::GameFiles(FilesAsk { kind, bad, game: fit.game.clone(), gb: gamefiles::list_bytes(&fit.list) as f64 / GIB, sampled, files: 0, bytes: 0, list: fit.list.title.clone() })
    }
    pub fn files_line(&self, b: &Bad) -> String {
        let de = self.lang == "de";
        match b.what {
            What::Missing => self.tf("gfMissing", &[&b.path]),
            What::Small => self.tf("gfSmall", &[&b.path, &num(b.found, de), &num(b.want, de)]),
            What::Large => self.tf("gfLarge", &[&b.path, &num(b.found, de), &num(b.want, de)]),
            What::Zeros => self.tf("gfZeros", &[&b.path, &num(b.at, de)]),
            What::Differs => self.tf("gfDiffers", &[&b.path, &num(b.at, de)]),
            What::Changed => self.tf("gfChanged", &[&b.path]),
            What::Unreadable => self.tf("gfUnreadable", &[&b.path, &b.err]),
        }
    }
    /// The files in the question: each in a line of its own, the first twelve.
    fn files_list12(&self, bad: &[Bad]) -> String {
        let mut lines: Vec<String> = bad.iter().take(12).map(|b| format!("•  {}", self.files_line(b))).collect();
        if bad.len() > 12 {
            lines.push(format!("    {}", self.tf("gfMore", &[&(bad.len() - 12).to_string()])));
        }
        lines.join("\n")
    }
    /// The files found, said in the lines and kept in the history (their names, the first twelve).
    fn files_said(&mut self, bad: &[Bad]) {
        if bad.is_empty() {
            return;
        }
        let mut names = bad.iter().take(12).map(|b| b.path.clone()).collect::<Vec<_>>().join(", ");
        if bad.len() > 12 {
            names = format!("{} {}", names, self.tf("gfMore", &[&(bad.len() - 12).to_string()]));
        }
        self.say(&self.tf("gfSaidBad", &[&names]));
        for b in bad.iter().take(12) {
            let l = format!("   {}", self.files_line(b));
            self.say(&l);
        }
        self.add_history("check", "hFilesBad", vec![bad.len().to_string(), names]);
    }

    /// The question's title, text and buttons (yes, no, and the third: "Start anyway"); an empty
    /// "no" is not shown.
    pub fn files_card_texts(&self, a: &FilesAsk) -> (String, String, String, String, Option<String>) {
        let gb = a.gb.round().max(1.0).to_string();
        if a.kind == FilesKind::Full {
            if a.bad.is_empty() {
                let text = self.tf("gfFullOk", &[&a.files.to_string(), &one_place(a.bytes as f64 / GIB, self.lang == "de"), &a.list, "\n\n"]);
                return (self.t("gfFullOkTitle"), text, self.t("gfClose"), String::new(), None);
            }
            let text = format!("{}\n\n{}\n\n{}", self.tf("gfFullIntro", &[&a.files.to_string(), &one_place(a.bytes as f64 / GIB, self.lang == "de")]), self.files_list12(&a.bad), self.t("gfHelp"));
            return (self.t("gfTitle"), text, self.t("gfOpen"), self.t("gfClose"), None);
        }
        if a.bad.is_empty() {
            let text = self.tf(if a.sampled { "gfOkCrash" } else { "gfOkCrashQuick" }, &["\n\n", &gb]);
            return (self.t("gfOkTitle"), text, self.t("gfFull"), self.t("gfClose"), None);
        }
        let intro = self.t(if a.kind == FilesKind::Crash { "gfCrashIntro" } else { "gfIntro" });
        let text = format!("{}\n\n{}\n\n{}\n\n{}", intro, self.files_list12(&a.bad), self.t("gfHelp"), self.tf("gfFullNote", &[&gb]));
        if a.kind == FilesKind::Start {
            (self.t("gfTitle"), text, self.t("gfFull"), self.t("askNo"), Some(self.t("gfAnyway")))
        } else {
            (self.t("gfTitle"), text, self.t("gfFull"), self.t("gfClose"), None)
        }
    }
    /// What the buttons of the question do: "yes" (check fully, or the game's folder), "next"
    /// (start anyway) and "no".
    pub fn files_answer(&mut self, a: FilesAsk, answer: &str) {
        match answer {
            "yes" if a.kind == FilesKind::Full => {
                if !a.bad.is_empty() {
                    crate::tabs::open_folder(&a.game);
                }
            }
            "yes" => self.files_full(),
            "next" => {
                self.say(&self.t("gfAnywaySaid"));
                self.files_anyway = a.game.display().to_string();
                self.start_title();
            }
            _ => {
                if a.kind == FilesKind::Start {
                    self.say(&self.t("gfNotStarted"));
                }
            }
        }
    }

    // ---- Before a start ----
    /// Start (start_title): the quick check, and asked about at once where it finds something;
    /// then, where it is due, the sample check, after which the start goes on by itself (or its
    /// files are asked about). True: go on.
    pub fn game_files_fine(&mut self) -> bool {
        if self.files_run.is_some() {
            self.say(&self.t("gfBusy"));
            return false;
        }
        let Some(fit) = self.files_fit() else { return true };
        let game = fit.game.display().to_string();
        // ("Start anyway" was the answer for this start.)
        if self.files_anyway == game {
            self.files_anyway.clear();
            return true;
        }
        // (A MicrosoftGame.config that is not there was asked about before, on its own, and "Start
        // anyway" was said for it: app.rs, game_config_fine.)
        let bad: Vec<gamefiles::Bad> = gamefiles::quick(&fit.game, &fit.list).into_iter().filter(|b| !(b.what == gamefiles::What::Missing && b.path.eq_ignore_ascii_case("MicrosoftGame.config"))).collect();
        if !bad.is_empty() {
            self.files_said(&bad);
            self.ask = Some(self.files_ask(FilesKind::Start, bad, &fit, false));
            return false;
        }
        if self.files_passed == game {
            return true;
        }
        let Some(samples) = gamefiles::samples_for(&fit.list.title) else { return true };
        let key = gamefiles::plan_key(&fit.game, &samples);
        // (Due once for a game folder newly chosen, and after a session that ended on such a file.)
        if self.cfg.game_sampled == key && self.cfg.game_files_crash != game {
            return true;
        }
        let plan = gamefiles::plan(&fit, &samples, &self.cfg.game_sample_dir, &self.cfg.game_sample_seen, &HashSet::new());
        if plan.items.is_empty() {
            return self.files_samples_done(plan, None, false, FilesKind::Start, fit, 0.0, true);
        }
        self.say(&format!("— {} —", self.t("stepSamples")));
        let job = gamefiles::start_samples(&plan, 4);
        self.files_run = Some(FilesRun { job, plan: Some(plan), kind: FilesKind::Start, fit, began: Instant::now() });
        false
    }
    /// What a sample check found, said, kept and acted on. `now`: in the start itself, where true
    /// comes back for a start that goes on; else the start is begun anew.
    #[allow(clippy::too_many_arguments)]
    fn files_samples_done(&mut self, plan: Plan, results: Option<Vec<String>>, stopped: bool, kind: FilesKind, fit: Fit, secs: f64, now: bool) -> bool {
        if stopped {
            self.say(&self.t("gfStopped"));
            return false;
        }
        let (bad, kept, files) = gamefiles::sample_result(&plan, results.as_deref());
        self.cfg.game_sample_dir = plan.key.clone();
        self.cfg.game_sample_seen = kept;
        self.cfg.game_sampled = plan.key.clone();
        self.save_cfg();
        if !bad.is_empty() {
            self.files_said(&bad);
        } else {
            let l = self.tf("gfSamplesOk", &[&files.to_string(), &num((plan.bytes as f64 / 1048576.0).round() as u64, self.lang == "de"), &one_place(secs, self.lang == "de")]);
            self.say(&l);
        }
        if kind == FilesKind::Crash {
            self.ask = Some(self.files_ask(FilesKind::Crash, bad, &fit, true));
            return false;
        }
        if !bad.is_empty() {
            self.ask = Some(self.files_ask(FilesKind::Start, bad, &fit, true));
            return false;
        }
        self.files_passed = fit.game.display().to_string();
        if now {
            return true;
        }
        self.start_title();
        false
    }

    // ---- After a session ----
    /// A session whose last lines (or what the runtime wrote of its crash) say such a file: kept
    /// for the next start, and the files are checked at once (the quick check, then the samples);
    /// the question is asked when they are done. A session that played without it clears that.
    pub fn files_after_session(&mut self, lines: &[String], played: bool) {
        if !lines.iter().any(|l| gamefiles::says_damaged(l)) {
            if played && !self.cfg.game_files_crash.is_empty() {
                self.cfg.game_files_crash.clear();
                self.save_cfg();
            }
            return;
        }
        self.files_passed.clear();
        let Some(fit) = self.files_fit() else {
            self.cfg.game_files_crash = self.game_dir().map(|d| d.display().to_string()).unwrap_or_default();
            self.save_cfg();
            return;
        };
        self.cfg.game_files_crash = fit.game.display().to_string();
        self.save_cfg();
        if self.files_run.is_some() {
            return;
        }
        self.say(&self.t("gfCrashSaid"));
        let bad = gamefiles::quick(&fit.game, &fit.list);
        let samples = gamefiles::samples_for(&fit.list.title);
        if !bad.is_empty() || samples.is_none() {
            self.files_said(&bad);
            self.ask = Some(self.files_ask(FilesKind::Crash, bad, &fit, samples.is_some()));
            return;
        }
        let samples = samples.unwrap();
        let plan = gamefiles::plan(&fit, &samples, &self.cfg.game_sample_dir, &self.cfg.game_sample_seen, &HashSet::new());
        if plan.items.is_empty() {
            self.files_samples_done(plan, None, false, FilesKind::Crash, fit, 0.0, false);
            return;
        }
        self.say(&format!("— {} —", self.t("stepSamples")));
        let job = gamefiles::start_samples(&plan, 4);
        self.files_run = Some(FilesRun { job, plan: Some(plan), kind: FilesKind::Crash, fit, began: Instant::now() });
    }

    // ---- The full check ----
    pub fn files_full(&mut self) {
        if self.files_run.is_some() || self.session.is_some() {
            return self.say(&self.t("gfBusy"));
        }
        let Some(fit) = self.files_fit() else { return };
        self.say(&format!("— {} —", self.t("stepVerifyFull")));
        let job = gamefiles::start_full(&fit.game, &fit.list, 4);
        self.files_run = Some(FilesRun { job, plan: None, kind: FilesKind::Full, fit, began: Instant::now() });
    }
    /// A check under way: done once it is finished.
    pub fn files_step(&mut self) {
        if !self.files_run.as_ref().is_some_and(|r| r.job.is_finished()) {
            return;
        }
        let Some(run) = self.files_run.take() else { return };
        let stopped = run.job.stopped();
        let results = run.job.results.lock().map(|r| r.clone()).unwrap_or_default();
        let secs = run.began.elapsed().as_secs_f64();
        match run.plan {
            Some(plan) => {
                self.files_samples_done(plan, Some(results), stopped, run.kind, run.fit, secs, false);
            }
            None => {
                if stopped {
                    return self.say(&self.t("gfStopped"));
                }
                let (bad, files, bytes) = gamefiles::full_result(&run.fit.list, &results);
                let de = self.lang == "de";
                if bad.is_empty() {
                    let l = self.tf("gfFullSaid", &[&files.to_string(), &one_place(bytes as f64 / GIB, de), &format!("{:.0}", secs)]);
                    self.say(&l);
                    if self.cfg.game_files_crash == run.fit.game.display().to_string() {
                        self.cfg.game_files_crash.clear();
                        self.save_cfg();
                    }
                } else {
                    self.files_said(&bad);
                }
                let mut a = match self.files_ask(FilesKind::Full, bad, &run.fit, true) {
                    Ask::GameFiles(a) => a,
                    _ => unreachable!(),
                };
                a.files = files;
                a.bytes = bytes;
                self.ask = Some(Ask::GameFiles(a));
            }
        }
    }
    /// How far a check is, on a card of its own with Stop (over the window, while no question is
    /// open).
    pub fn files_card(&mut self, ui: &mut Ui, r: Rect) {
        let Some(run) = &self.files_run else { return };
        let (done, total) = (run.job.done.load(Ordering::SeqCst), run.job.total.max(1));
        let title = self.t(if run.plan.is_some() { "stepSamples" } else { "stepVerifyFull" });
        let de = self.lang == "de";
        let text = self.tf("gfProgress", &[&num(done / 1048576, de), &num(total / 1048576, de), &format!("{:.0}", run.began.elapsed().as_secs_f64())]);
        let p = ui.painter().clone();
        p.rect_filled(r, egui::CornerRadius::ZERO, Color32::from_black_alpha(120));
        let card = Rect::from_center_size(r.center(), vec2(560.0, 170.0));
        let shadow = egui::epaint::Shadow { offset: [0, 0], blur: 36, spread: 0, color: fade(c(look::PINK), 0.4) };
        p.add(shadow.as_shape(card, egui::CornerRadius::same(16)));
        p.rect_filled(card, egui::CornerRadius::same(16), c("#fb1b1224"));
        p.rect_stroke(card, egui::CornerRadius::same(16), egui::Stroke::new(1.0, c("#99e2cce8")), egui::StrokeKind::Inside);
        p.text(card.min + vec2(24.0, 20.0), Align2::LEFT_TOP, &title, look::semibold(17.0), c(look::FG));
        let bar = Rect::from_min_size(pos2(card.left() + 24.0, card.top() + 84.0), vec2(card.width() - 48.0, 10.0));
        self.look.bar(ui, bar, Some(done as f32 / total as f32), &text);
        let stop = self.t("gfStop");
        let w = self.look.quiet_width(ui, &stop).max(90.0);
        let sr = Rect::from_min_size(pos2(card.right() - 24.0 - w, card.bottom() - 52.0), vec2(w, 32.0));
        if self.look.quiet(ui, sr, "files-stop", &stop, true).clicked() {
            run.job.stop.store(true, Ordering::SeqCst);
        }
        ui.ctx().request_repaint_after(std::time::Duration::from_millis(200));
    }

    /// `--poke gamefiles=…`: look (what the checks find of the game chosen, said and printed),
    /// ask (the question a start would ask: the quick check's files, else the samples'), crash
    /// (the one after a session that ended on such a file), full (the one at the end of the full
    /// check), progress (the card of a full check under way). Each run here and waited for;
    /// nothing in the game's folder is written.
    pub fn files_poke(&mut self, v: &str) {
        let Some(fit) = self.files_fit() else {
            println!("gamefiles: no list names the game's program");
            return self.say("gamefiles: no list names the game's program");
        };
        let t0 = Instant::now();
        let bad = gamefiles::quick(&fit.game, &fit.list);
        let ms = t0.elapsed().as_secs_f64() * 1000.0;
        let samples = gamefiles::samples_for(&fit.list.title);
        let sample_bad = |fit: &Fit| -> (Vec<Bad>, u64, f64) {
            let Some(s) = &samples else { return (Vec::new(), 0, 0.0) };
            let skip: HashSet<String> = bad.iter().map(|b| b.path.to_lowercase()).collect();
            let p = gamefiles::plan(fit, s, "", &[], &skip);
            let t = Instant::now();
            let j = gamefiles::start_samples(&p, 4);
            j.wait();
            let r = j.results.lock().map(|r| r.clone()).unwrap_or_default();
            (gamefiles::sample_result(&p, Some(&r)).0, p.bytes, t.elapsed().as_secs_f64())
        };
        match v {
            "look" => {
                let line = format!("gamefiles: list={} files={} quick={} ({:.1} ms) {}", fit.list.title, fit.list.files.len(), bad.len(), ms, bad.iter().map(|b| format!("{}:{:?}", b.path, b.what)).collect::<Vec<_>>().join(" "));
                println!("{}", line);
                self.say(&line);
                let line = match &samples {
                    Some(s) => {
                        let (sb, bytes, secs) = sample_bad(&fit);
                        format!("gamefiles: samples={} read={:.1} MB in {:.2} s bad={} {}", s.count, bytes as f64 / 1048576.0, secs, sb.len(), sb.iter().map(|b| format!("{}:{:?}@{}", b.path, b.what, b.at)).collect::<Vec<_>>().join(" "))
                    }
                    None => "gamefiles: samples=none".into(),
                };
                println!("{}", line);
                self.say(&line);
            }
            "ask" => {
                let all = if bad.is_empty() { sample_bad(&fit).0 } else { bad.clone() };
                self.ask = Some(self.files_ask(FilesKind::Start, all, &fit, samples.is_some()));
            }
            "crash" => {
                let all = if bad.is_empty() { sample_bad(&fit).0 } else { bad.clone() };
                self.ask = Some(self.files_ask(FilesKind::Crash, all, &fit, samples.is_some()));
            }
            "full" | "progress" => {
                let job = gamefiles::start_full(&fit.game, &fit.list, 4);
                if v == "progress" {
                    // (Shown part of the way: the job is held where it is.)
                    while job.done.load(Ordering::SeqCst) < job.total / 3 && !job.is_finished() {
                        std::thread::sleep(std::time::Duration::from_millis(5));
                    }
                    job.stop.store(true, Ordering::SeqCst);
                    job.wait();
                    job.stop.store(false, Ordering::SeqCst);
                    job.finished.store(false, Ordering::SeqCst);
                    self.files_run = Some(FilesRun { job, plan: None, kind: FilesKind::Full, fit, began: Instant::now() - std::time::Duration::from_secs(12) });
                    return;
                }
                job.wait();
                let (fb, files, bytes) = gamefiles::full_result(&fit.list, &job.results.lock().map(|r| r.clone()).unwrap_or_default());
                let mut a = match self.files_ask(FilesKind::Full, fb, &fit, true) {
                    Ask::GameFiles(a) => a,
                    _ => unreachable!(),
                };
                a.files = files;
                a.bytes = bytes;
                self.ask = Some(Ask::GameFiles(a));
            }
            _ => {}
        }
    }
}

pub fn pair(key: &str) -> Option<(&'static str, &'static str)> {
    Some(match key {
        "gfTitle" => ("Spieldateien sind beschädigt", "Game files are damaged"),
        "gfIntro" => ("Im Ordner des Spiels stimmen diese Dateien nicht:", "In the game's folder these files are not right:"),
        "gfCrashIntro" => (
            "Das Spiel wurde mit einem Fehler beendet, den die Laufzeit beschädigten .rpf-Dateien zuschreibt. Die Prüfung hat diese Dateien gefunden, die nicht stimmen:",
            "The game ended with a fault the runtime puts down to damaged .rpf files. The check found these files that are not right:",
        ),
        "gfFullIntro" => ("Die genaue Prüfung ({0} Dateien, {1} GB) hat diese Dateien gefunden, die nicht stimmen:", "The full check ({0} files, {1} GB) found these files that are not right:"),
        "gfMissing" => ("{0}: fehlt", "{0}: missing"),
        "gfSmall" => ("{0}: zu klein, {1} statt {2} Bytes", "{0}: too small, {1} instead of {2} bytes"),
        "gfLarge" => ("{0}: zu groß, {1} statt {2} Bytes", "{0}: too large, {1} instead of {2} bytes"),
        "gfZeros" => ("{0}: Nullen gefunden, ab Byte {1}", "{0}: zeros found, from byte {1} on"),
        "gfDiffers" => ("{0}: Inhalt weicht ab, bei Byte {1}", "{0}: content differs, at byte {1}"),
        "gfChanged" => ("{0}: Inhalt weicht ab (SHA-256)", "{0}: content differs (SHA-256)"),
        "gfUnreadable" => ("{0}: nicht lesbar ({1})", "{0}: cannot be read ({1})"),
        "gfMore" => ("… und {0} weitere", "… and {0} more"),
        "gfHelp" => (
            "Was hilft: genau diese Dateien noch einmal vom Original kopieren oder entpacken, vollständig und ohne Abbruch, oder im Store „Überprüfen“ oder „Reparieren“ wählen, wo er das anbietet. Mit beschädigten Dateien stürzt das Spiel meist nach wenigen Sekunden ab.",
            "What helps: copy or extract exactly these files again from the original, completely and without interruption, or choose \"Verify\" or \"Repair\" in the store where it offers that. With damaged files the game mostly crashes within seconds.",
        ),
        "gfFullNote" => (
            "„Dateien genau prüfen“ liest jede Datei ganz (etwa {0} GB) und vergleicht ihre SHA-256. Das dauert eine Weile und lässt sich mit „Stopp“ abbrechen.",
            "\"Check files fully\" reads every file whole (about {0} GB) and compares its SHA-256. That takes a while and can be cancelled with \"Stop\".",
        ),
        "gfFull" => ("Dateien genau prüfen", "Check files fully"),
        "gfAnyway" => ("Trotzdem starten", "Start anyway"),
        "gfClose" => ("Schließen", "Close"),
        "gfOpen" => ("Ordner des Spiels öffnen", "Open the game's folder"),
        "gfOkTitle" => ("Die Spieldateien sehen richtig aus", "The game files look right"),
        "gfOkCrash" => (
            "Das Spiel wurde mit einem Fehler beendet, den die Laufzeit beschädigten .rpf-Dateien zuschreibt, etwa nach einem abgebrochenen Kopieren oder Entpacken. Die schnelle Prüfung (jede Datei da, mit ihrer Größe) und die Stichproben (Anfang, Mitte und Ende jeder Datei) haben nichts gefunden.{0}Eine beschädigte Stelle dazwischen findet nur die genaue Prüfung: Sie liest jede Datei ganz (etwa {1} GB) und vergleicht ihre SHA-256.",
            "The game ended with a fault the runtime puts down to damaged .rpf files, as after an interrupted copy or extraction. The quick check (every file there, with its size) and the samples (the start, middle and end of each file) found nothing wrong.{0}A damaged spot in between is found only by the full check: it reads every file whole (about {1} GB) and compares its SHA-256.",
        ),
        "gfOkCrashQuick" => (
            "Das Spiel wurde mit einem Fehler beendet, den die Laufzeit beschädigten .rpf-Dateien zuschreibt, etwa nach einem abgebrochenen Kopieren oder Entpacken. Die schnelle Prüfung (jede Datei da, mit ihrer Größe) hat nichts gefunden; Stichproben gibt es für diese Version nicht.{0}Eine Datei der richtigen Größe mit falschem Inhalt findet nur die genaue Prüfung: Sie liest jede Datei ganz (etwa {1} GB) und vergleicht ihre SHA-256.",
            "The game ended with a fault the runtime puts down to damaged .rpf files, as after an interrupted copy or extraction. The quick check (every file there, with its size) found nothing wrong; there are no samples for this version.{0}A file of the right size with the wrong content is found only by the full check: it reads every file whole (about {1} GB) and compares its SHA-256.",
        ),
        "gfFullOkTitle" => ("Alle Spieldateien stimmen", "All game files match"),
        "gfFullOk" => (
            "Die genaue Prüfung hat jede der {0} Dateien ({1} GB) ganz gelesen: Alle stimmen mit der Liste „{2}“ überein.{3}Stürzt das Spiel trotzdem ab, liegt es nicht an seinen Dateien. „Logs packen“ im Tab VERLAUF sammelt, was für eine Meldung gebraucht wird.",
            "The full check read each of the {0} files ({1} GB) whole: all of them match the list \"{2}\".{3}If the game still crashes, its files are not the cause. \"Pack the logs\" on the HISTORY tab gathers what a report needs.",
        ),
        "stepSamples" => ("Stichproben der Spieldateien prüfen", "Checking samples of the game files"),
        "stepVerifyFull" => ("Spieldateien genau prüfen", "Checking the game files fully"),
        "gfProgress" => ("{0} von {1} MB gelesen · {2} s", "{0} of {1} MB read · {2} s"),
        "gfSamplesOk" => ("Stichproben der Spieldateien: {0} Dateien stimmen ({1} MB gelesen, {2} s).", "Samples of the game files: {0} files are right ({1} MB read, {2} s)."),
        "gfFullSaid" => ("✓ Spieldateien genau geprüft: {0} Dateien ({1} GB) stimmen ({2} s).", "✓ Game files checked fully: {0} files ({1} GB) are right ({2} s)."),
        "gfSaidBad" => ("✗ Spieldateien beschädigt: {0}", "✗ Game files damaged: {0}"),
        "gfNotStarted" => ("Nicht gestartet: Spieldateien sind beschädigt.", "Not started: game files are damaged."),
        "gfAnywaySaid" => ("Gestartet, obwohl Spieldateien beschädigt sind.", "Started although game files are damaged."),
        "gfCrashSaid" => ("Die Laufzeit nennt beschädigte .rpf-Dateien als Ursache: Die Spieldateien werden geprüft.", "The runtime names damaged .rpf files as the cause: the game files are checked."),
        "gfStop" => ("Stopp", "Stop"),
        "gfStopped" => ("Prüfung der Spieldateien abgebrochen.", "Check of the game files stopped."),
        "gfBusy" => ("Gerade läuft schon eine Prüfung der Spieldateien oder eine Sitzung; danach noch einmal.", "A check of the game files or a session runs already; try again after it."),
        "hFilesBad" => ("Spieldateien beschädigt: {1}", "Game files damaged: {1}"),
        _ => return None,
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn numbers() {
        assert_eq!(num(4206649, true), "4.206.649");
        assert_eq!(num(4206649, false), "4,206,649");
        assert_eq!(num(999, false), "999");
        assert_eq!(num(1000, true), "1.000");
        assert_eq!(one_place(208.62, true), "208,6");
    }
    #[test]
    fn the_texts() {
        for k in ["gfTitle", "gfIntro", "gfCrashIntro", "gfFullIntro", "gfMissing", "gfSmall", "gfLarge", "gfZeros", "gfDiffers", "gfChanged", "gfUnreadable", "gfMore", "gfHelp", "gfFullNote", "gfFull", "gfAnyway", "gfClose", "gfOpen", "gfOkTitle", "gfOkCrash", "gfOkCrashQuick", "gfFullOkTitle", "gfFullOk", "stepSamples", "stepVerifyFull", "gfProgress", "gfSamplesOk", "gfFullSaid", "gfSaidBad", "gfNotStarted", "gfAnywaySaid", "gfCrashSaid", "gfBusy", "hFilesBad", "causeRpfDamaged"] {
            for lang in ["de", "en"] {
                let s = crate::texts::t(lang, k);
                assert!(s != "?" && !s.is_empty(), "{} {}", lang, k);
                let l = s.to_lowercase();
                assert!(!l.contains("gta") && !l.contains("grand theft") && !l.contains("leonida"), "{} {} names the title", lang, k);
            }
        }
    }
}
