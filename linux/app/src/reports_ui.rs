// Log reports in the window (reports.rs is the queue and the network, logpack.rs the packing):
// the question asked once, Settings › Logs, the report made after each session, its line in the
// history and the session's summary with "Delete report", and HISTORY's "Pack the logs".
//
// Nothing is packed or sent unless the player said yes (`logReports` = on in launcher.json; ''
// not asked yet, off: asked, no). The packing and the sending run beside the window; what came of
// them comes back as a message. A waiting report is tried after packing, when the window opens and
// every 10 minutes while one waits. Deleting a sent report is the player's own click and goes to
// the server whatever the setting.
// GPL-3.0-or-later.

use crate::app::{App, Ask, Msg};
use crate::logpack::{self, Hide, Hiding, Piece};
use crate::look::{self, c, fade};
use crate::reports::{self, Meta, Report};
use crate::store;
use eframe::egui::{self, pos2, vec2, Rect, Ui};
use std::path::{Path, PathBuf};
use std::time::Instant;

/// What came back from the work beside the window.
pub enum Event {
    /// A report packed and queued after a session (its number), or why not.
    Packed(Result<String, String>),
    /// A round of sending.
    Round(reports::Round),
    /// A report deleted (its number), or why not.
    Deleted(String, Result<(), String>),
    /// "Pack the logs": the zip, how many files, how many replacements; or why not.
    Manual(Result<(PathBuf, usize, u64), String>),
}

#[derive(Default)]
pub struct ReportsView {
    /// The queue as last read.
    pub list: Vec<Report>,
    loaded: bool,
    /// The question was looked at in this run.
    asked: bool,
    pub packing: bool,
    pub sending: bool,
    /// A try is wanted now (after packing, at the start, after a yes).
    due: bool,
    last_try: Option<Instant>,
    /// The last try reached no server: the waiting reports' quiet line.
    pub no_server: bool,
    /// A report being deleted, and the quiet line after one that was not.
    pub deleting: Option<String>,
    pub note: Option<String>,
    /// "Pack the logs" under way.
    pub manual: bool,
}

/// Everything a pack needs, taken from the window before the work goes beside it.
struct Job {
    files: Vec<Piece>,
    hide: Hide,
    head: Vec<String>,
    facts: Option<crate::pc::Facts>,
    title: String,
    made: String,
}

impl Job {
    fn system(&self) -> String {
        let facts = self.facts.clone().unwrap_or_else(crate::pc::gather);
        let mut l = self.head.clone();
        l.extend(logpack::system_lines(&facts));
        l.join("\n") + "\n"
    }
}

impl App {
    pub fn reports_dir(&self) -> PathBuf {
        reports::dir(&self.store.dir)
    }
    fn reports_reload(&mut self) {
        self.reports.list = reports::load(&self.reports_dir());
    }
    pub fn log_reports_on(&self) -> bool {
        self.cfg.log_reports == "on"
    }
    pub fn set_log_reports(&mut self, on: bool) {
        self.cfg.log_reports = if on { "on" } else { "off" }.into();
        self.save_cfg();
        if on {
            self.reports.due = true;
        }
    }

    /// Each frame: the queue read once, the question once, and the waiting reports sent when due.
    pub fn reports_step(&mut self) {
        if !self.reports.loaded {
            self.reports.loaded = true;
            reports::clear_parts(&self.reports_dir());
            self.reports_reload();
            self.reports.due = true;
        }
        if self.shot_mode() {
            return;
        }
        if !self.reports.asked {
            if !self.cfg.log_reports.is_empty() {
                self.reports.asked = true;
            } else if self.ask.is_none() {
                // (Asked once: the answer is no until the player says yes, also where the window
                // is closed over the question. Only where a server is named: without one nothing
                // is asked, looked at once a start, and the question comes at a later start.)
                self.reports.asked = true;
                if self.soc_url().is_err() {
                    return;
                }
                self.cfg.log_reports = "off".into();
                self.save_cfg();
                self.ask = Some(Ask::LogReports);
            }
        }
        if !self.log_reports_on() || self.reports.sending || self.reports.packing {
            return;
        }
        if !self.reports.list.iter().any(|r| r.state == "waiting") {
            self.reports.no_server = false;
            return;
        }
        let now = Instant::now();
        if !self.reports.due && self.reports.last_try.is_some_and(|t| now.duration_since(t).as_secs() < reports::RETRY_SECS) {
            return;
        }
        self.reports.due = false;
        self.reports.last_try = Some(now);
        let Ok(server) = self.soc_url() else {
            self.reports.no_server = true;
            return;
        };
        self.reports.sending = true;
        let (dir, tx) = (self.reports_dir(), self.tx.clone());
        std::thread::spawn(move || {
            let round = reports::send_waiting(&dir, &server, || reports::utc(store::now_secs()));
            let _ = tx.send(Msg::Reports(Event::Round(round)));
        });
    }

    pub fn reports_event(&mut self, ev: Event) {
        match ev {
            Event::Packed(r) => {
                self.reports.packing = false;
                if let Err(e) = r {
                    self.say(&self.tf("lrPackFailed", &[&e]));
                }
                self.reports_reload();
                self.reports.due = true;
            }
            Event::Round(r) => {
                self.reports.sending = false;
                self.reports.no_server = r.waiting.is_some();
                self.reports_reload();
            }
            Event::Deleted(n, r) => {
                self.reports.deleting = None;
                self.reports.note = r.err().map(|e| self.tf("lrNotDeleted", &[&n, &e]));
                self.reports_reload();
            }
            Event::Manual(r) => {
                self.reports.manual = false;
                match r {
                    Ok((zip, files, replaced)) => {
                        let (z, f, n) = (zip.display().to_string(), files.to_string(), replaced.to_string());
                        self.say(&self.tf("lrPackDone", &[&z, &f, &n]));
                        self.add_history("launcher", "lrPackDone", vec![z, f, n]);
                        crate::tabs::open_folder(zip.parent().unwrap_or(Path::new(".")));
                    }
                    Err(e) => self.say(&self.tf("lrPackFailed", &[&e])),
                }
            }
        }
    }

    /// The logs to pack: the launcher's (its history, what the setup ran, the lines of the
    /// window), the session's log (`session_log`, else the newest), and the runtime's own: the
    /// newest three it wrote beside its program, in its prefixes and beside its shared data.
    /// Saves are never among them: only files named *.log in folders of logs (and the data
    /// folder's top) are taken.
    fn log_files(&self, session_log: Option<PathBuf>) -> Vec<Piece> {
        let d = &self.store.dir;
        let mut v = Vec::new();
        let mut seen: Vec<PathBuf> = Vec::new();
        let mut take = |v: &mut Vec<Piece>, name: String, p: &Path| {
            let real = std::fs::canonicalize(p).unwrap_or_else(|_| p.to_path_buf());
            if real.is_file() && !seen.contains(&real) {
                seen.push(real.clone());
                // (Two files of one name from different folders: the second gets a number.)
                let mut name = name;
                let mut k = 2;
                while v.iter().any(|x| x.name == name) {
                    name = format!("{}-{}", name.trim_end_matches(&format!("-{}", k - 1)), k);
                    k += 1;
                }
                v.push(Piece::file(&name, &real));
            }
        };
        take(&mut v, "launcher/history.json".into(), &d.join("history.json"));
        take(&mut v, "launcher/setup.log".into(), &d.join("setup/setup.log"));
        let log = session_log.filter(|p| p.is_file()).unwrap_or_else(|| d.join("logs/last.log"));
        let real = std::fs::canonicalize(&log).unwrap_or(log);
        let name = real.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_else(|| "session.log".into());
        take(&mut v, format!("runtime/{}", name), &real);
        let is_log = |n: &str| n.ends_with(".log");
        if let Some(p) = &self.prog {
            let stem = p.file.file_stem().map(|s| s.to_string_lossy().to_lowercase()).unwrap_or_default();
            if let Some(dir) = p.file.parent() {
                for f in logpack::newest(&dir.join("logs"), 3, |n| is_log(n) && n.to_lowercase().starts_with(&format!("{}-", stem))) {
                    take(&mut v, format!("runtime/own/{}", f.file_name().unwrap_or_default().to_string_lossy()), &f);
                }
            }
            // (Where the runtime keeps its logs in its prefixes: AppData/Local/<name>/logs.)
            let mut apps = vec!["victory".to_string()];
            if !p.kin.is_empty() {
                apps.push(p.kin.to_lowercase());
            }
            let base = d.join("prefixes").join(self.key_name(&self.fork_key));
            let mut found: Vec<PathBuf> = Vec::new();
            for runner in ["umu", "proton", "wine"] {
                let mut r = base.join(runner);
                if r.join("pfx").is_dir() {
                    r = r.join("pfx");
                }
                for app in &apps {
                    let local = r.join("drive_c/users/steamuser/AppData/Local").join(app);
                    found.extend(logpack::newest(&local.join("logs"), 3, is_log));
                    found.extend(logpack::newest(&local, 3, is_log));
                }
            }
            if let Some(shared) = self.shared_data() {
                if let Some(top) = shared.parent() {
                    found.extend(logpack::newest(&top.join("logs"), 3, is_log));
                }
                found.extend(logpack::newest(&shared, 3, is_log));
            }
            found.sort_by_key(|f| std::cmp::Reverse(std::fs::metadata(f).and_then(|m| m.modified()).unwrap_or(std::time::UNIX_EPOCH)));
            for f in found.into_iter().take(3) {
                take(&mut v, format!("runtime/data/{}", f.file_name().unwrap_or_default().to_string_lossy()), &f);
            }
        }
        let lines = self.lines.join("\n");
        if !lines.is_empty() {
            v.push(Piece::text("launcher/lines.txt", lines + "\n"));
        }
        v
    }

    /// The runtime's program and its date, as the report's header names it.
    fn runtime_build(&self) -> String {
        let Some(p) = &self.prog else { return String::new() };
        let name = p.file.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
        let at = std::fs::metadata(&p.file).and_then(|m| m.modified()).ok().and_then(|t| t.duration_since(std::time::UNIX_EPOCH).ok()).map(|d| reports::utc(d.as_secs() as i64)).unwrap_or_default();
        format!("{} {}", name, at).trim().to_string()
    }

    /// What a pack needs: the files, the replacements, what system.txt begins with (in English).
    fn pack_job(&mut self, session_log: Option<PathBuf>) -> Job {
        let made = reports::utc(store::now_secs());
        let title = format!("{} {} for Linux", store::product_name(), crate::app::LAUNCHER_VERSION);
        let mut head = vec![title.clone(), format!("Made: {}", made)];
        if self.prog.is_some() {
            let name = self.cfg.forks.get(&self.fork_key).map(|f| f.name.clone()).filter(|n| !n.is_empty()).unwrap_or_else(|| self.fork_key.clone());
            head.push(format!("Fork: {} ({})", name, self.runtime_build()));
            // (The runtime's own Safe Mode in the session that runs, or else in the fork's newest
            // one; frame generation said as it ran where the runtime turned it off.)
            let ran = self.safe_ran();
            let shown = std::mem::replace(&mut self.lang, "en".into());
            let fg = if ran.as_ref().is_some_and(|r| r.1) { std::mem::take(&mut self.cfg.frame_gen) } else { String::new() };
            let mut sum = self.summary();
            if !fg.is_empty() {
                self.cfg.frame_gen = fg;
                sum.push_str("  ·  frame generation off (the runtime's safe mode)");
            }
            head.push(format!("Settings: {}", sum));
            self.lang = shown;
            if let Some((why, fg_off)) = ran {
                head.push(format!("Safe Mode: by the runtime (its last session), reason: {}{}", if why.is_empty() { "not said" } else { &why }, if fg_off { "; frame generation turned off by it" } else { "" }));
            }
        }
        head.push(String::new());
        Job { files: self.log_files(session_log), hide: Hide::here(self.game_dir().as_deref()), head, facts: self.facts.clone(), title, made }
    }

    /// What the runtime changed by itself in the session that runs, or else in the fork's newest
    /// session: its own Safe Mode's reason, and whether it turned frame generation off in it.
    fn safe_ran(&self) -> Option<(String, bool)> {
        if let Some(s) = &self.session {
            if !s.preparing && s.safe.on && !self.cfg.safe {
                return Some((s.safe.why.clone(), s.safe.fg_off));
            }
        }
        let e = self.history.iter().rev().find(|e| e.key == "histSession" && e.values.get(12).map(|k| k == &self.fork_key).unwrap_or(false))?;
        let v = |i: usize| e.values.get(i).cloned().unwrap_or_default();
        (v(22) == "runtime").then(|| (v(23), v(24) == "off"))
    }

    /// After a session of play: its report packed and queued, where the player said yes.
    pub fn report_session(&mut self, session_log: &str) {
        if self.shot_mode() || !self.log_reports_on() {
            return;
        }
        let Some(e) = self.history.last().filter(|e| e.key == "histSession").cloned() else { return };
        let v = |i: usize| e.values.get(i).cloned().unwrap_or_default();
        let log = Some(PathBuf::from(session_log)).filter(|p| !session_log.is_empty() && p.is_file());
        let job = self.pack_job(log);
        let number = reports::new_number(&self.reports.list);
        let meta = Meta {
            launcher: crate::app::LAUNCHER_VERSION.into(),
            runtime_build: self.runtime_build(),
            card: self.card_in_use().map(|c| c.label()).unwrap_or_default(),
            exit_code: v(4),
            session_secs: v(1),
        };
        let mut report = Report { number: number.clone(), made: job.made.clone(), state: "waiting".into(), session: e.at.clone(), fork: v(12), meta, ..Default::default() };
        self.reports.packing = true;
        let (dir, tx) = (self.reports_dir(), self.tx.clone());
        std::thread::spawn(move || {
            let hiding = Hiding::new(&job.hide);
            let done = logpack::pack_capped(&job.files, reports::FILE_CAP, reports::LIMIT, reports::TRIES, &job.system(), &job.title, &job.made, &hiding).and_then(|c| match c {
                Some(c) => {
                    report.size = c.zip.len() as u64;
                    reports::add(&dir, report, Some(&c.zip))
                }
                None => {
                    // (Too large even with every file cut: kept as refused here, never sent.)
                    report.state = "refused".into();
                    report.why = "too_large".into();
                    reports::add(&dir, report, None)
                }
            });
            let _ = tx.send(Msg::Reports(Event::Packed(done.map(|_| number).map_err(|e| e.to_string()))));
        });
    }

    /// HISTORY's "Pack the logs": the same replacements, into a zip in the data folder (each file
    /// at most its last 32 MB, no limit for the whole), then the folder opened. Nothing is sent.
    pub fn pack_logs(&mut self) {
        if self.reports.manual || self.shot_mode() {
            return;
        }
        let job = self.pack_job(None);
        let to = self.store.dir.join(format!("{}-logs-{}.zip", if store::palmline_edition() { "Palmline" } else { "VIctory" }, store::stamp()));
        self.reports.manual = true;
        let tx = self.tx.clone();
        std::thread::spawn(move || {
            let hiding = Hiding::new(&job.hide);
            let done = logpack::pack(&job.files, &[32 << 20], &job.system(), &job.title, &job.made, &hiding).and_then(|(zip, files)| {
                let part = to.with_extension("zip.part");
                std::fs::write(&part, &zip)?;
                std::fs::rename(&part, &to)?;
                let replaced = files.iter().map(|f| f.counts.total()).sum::<u64>();
                Ok((to, files.iter().filter(|f| f.failed.is_empty()).count(), replaced))
            });
            let _ = tx.send(Msg::Reports(Event::Manual(done.map_err(|e| e.to_string()))));
        });
    }

    /// A sent report deleted on the server and here (the player's click).
    pub fn delete_report(&mut self, number: &str) {
        if self.reports.deleting.is_some() {
            return;
        }
        let server = match self.soc_url() {
            Ok(s) => s,
            Err(_) => {
                self.reports.note = Some(self.tf("lrNotDeleted", &[number, &self.t("lrNoServer")]));
                return;
            }
        };
        self.reports.deleting = Some(number.to_string());
        self.reports.note = None;
        let (dir, tx, n) = (self.reports_dir(), self.tx.clone(), number.to_string());
        std::thread::spawn(move || {
            let r = reports::delete(&dir, &server, &n);
            let _ = tx.send(Msg::Reports(Event::Deleted(n, r)));
        });
    }

    /// The report of the session whose history entry has the time `at`.
    pub fn report_of(&self, at: &str) -> Option<&Report> {
        if at.is_empty() {
            return None;
        }
        self.reports.list.iter().rev().find(|r| r.session == at)
    }
    /// A report's line, and its colour.
    pub fn report_line(&self, r: &Report) -> (String, egui::Color32) {
        match r.state.as_str() {
            "sent" => (self.tf("lrSent", &[&r.number]), c("#7ee0a0")),
            "refused" if r.why == "too_large" && r.server_id.is_empty() && r.size == 0 => (self.tf("lrTooLarge", &[&r.number]), c("#ffd166")),
            "refused" if r.why == "missing" => (self.tf("lrMissing", &[&r.number]), c("#ffd166")),
            "refused" => (self.tf("lrRefused", &[&r.number, &r.why]), c("#ffd166")),
            "deleted" => (self.tf("lrDeleted", &[&r.number]), fade(c(look::FG), 0.7)),
            _ => (self.tf("lrWaiting", &[&r.number]), fade(c(look::FG), 0.8)),
        }
    }

    /// In the session's summary: its report, and "Delete report" on one that was sent. The
    /// height taken.
    pub fn summary_report(&mut self, ui: &mut Ui, x: f32, y: f32, w: f32, at: &str) -> f32 {
        let Some(r) = self.report_of(at).cloned() else { return 0.0 };
        let top = y;
        let mut y = y + 12.0;
        let (line, col) = self.report_line(&r);
        y += self.look.para(ui, x, y, w, &line, look::semibold(12.5), col) + 6.0;
        if r.state == "sent" {
            let busy = self.reports.deleting.as_deref() == Some(r.number.as_str());
            let label = self.t("lrDelete");
            let bw = self.look.quiet_width(ui, &label);
            if self.look.quiet(ui, Rect::from_min_size(pos2(x, y), vec2(bw, 29.0)), "lr-delete", &label, !busy).clicked() {
                self.delete_report(&r.number);
            }
            y += 35.0;
        }
        if let Some(n) = self.reports.note.clone() {
            y += self.look.para(ui, x, y, w, &n, look::regular(11.5), c("#ffd166")) + 4.0;
        }
        y - top
    }

    /// SETTINGS › Logs: send after every session or not, what that means, the last report.
    pub fn logs_section(&mut self, ui: &mut Ui, x: f32, y: f32, w: f32) -> f32 {
        let top = y;
        let mut y = y + self.look.head(ui, x, y, &self.t("lrHead"));
        let on = self.log_reports_on();
        let items = vec![(self.t("lrSend"), on), (self.t("lrNoSend"), !on)];
        let (clicked, h) = self.look.chips(ui, x, y, w, "log-reports", &items, true);
        match clicked {
            Some(0) if !on => self.set_log_reports(true),
            Some(1) if on || self.cfg.log_reports.is_empty() => self.set_log_reports(false),
            _ => {}
        }
        y += h;
        y += self.look.para(ui, x, y, w, &self.t("lrAskText"), look::regular(10.5), fade(c(look::FG), 0.6)) + 6.0;
        if self.log_reports_on() && self.reports.no_server && self.reports.list.iter().any(|r| r.state == "waiting") {
            y += self.look.para(ui, x, y, w, &self.t("lrNoServerWaiting"), look::regular(11.0), c("#ffd166")) + 4.0;
        }
        let dir = self.reports_dir();
        let any = self.reports.list.iter().any(|r| reports::zip_of(&dir, &r.number).is_file());
        let label = self.t("lrView");
        let bw = self.look.quiet_width(ui, &label);
        if self.look.quiet(ui, Rect::from_min_size(pos2(x, y), vec2(bw, 29.0)), "lr-view", &label, any).clicked() {
            crate::tabs::open_folder(&dir);
        }
        // (The project's page about log reports, where they go to its server.)
        if let Some(page) = self.soc_url().ok().and_then(|u| crate::social::web_page(&u, "/reports/")) {
            let web = self.t("lrWeb");
            let ww = self.look.quiet_width(ui, &web);
            if self.look.quiet(ui, Rect::from_min_size(pos2(x + bw + 8.0, y), vec2(ww, 29.0)), "lr-web", &web, true).on_hover_text(&page).clicked() {
                self.soc_open_web(&page);
            }
        }
        y += 35.0;
        y - top
    }
}

/// The texts of the log reports, German and English.
pub fn pair(key: &str) -> Option<(&'static str, &'static str)> {
    Some(match key {
        "lrAskTitle" => ("Dürfen wir uns deine Logs ansehen?", "May we look at your logs?"),
        "lrAskText" => (
            "Nach jeder Sitzung packt der Launcher die Protokolle des Spiels und des Launchers in eine Zip-Datei. Vorher ersetzt er deinen Benutzernamen, den Namen deines PCs, deinen Spielordner und IP-Adressen durch Platzhalter. Spielstände und Dateien des Spiels sind nie dabei. Die Datei geht verschlüsselt an unseren Server, nur wir können sie dort lesen, und nach 30 Tagen wird sie gelöscht. Deine IP-Adresse speichern wir nicht. Mit der Berichtsnummer, die der Launcher dir zeigt, kannst du jederzeit die Löschung verlangen.",
            "After every session the launcher packs the logs of the game and of the launcher into a zip file. Before that it replaces your user name, your PC's name, your game folder and IP addresses with placeholders. Saves and the game's files are never in it. The file goes encrypted to our server, only we can read it there, and it is deleted after 30 days. We do not store your IP address. With the report number the launcher shows you, you can ask for it to be deleted at any time.",
        ),
        "lrAskNote" => ("Änderbar unter Einstellungen → Logs.", "You can change this under Settings → Logs."),
        "lrAskYes" => ("Ja, Logs senden", "Yes, send logs"),
        "lrAskNo" => ("Nein, danke", "No, thanks"),
        "lrHead" => ("LOGS", "LOGS"),
        "lrSend" => ("Nach jeder Sitzung senden", "Send after every session"),
        "lrNoSend" => ("Nicht senden", "Do not send"),
        "lrView" => ("Letzten Bericht ansehen", "View the last report"),
        "lrWeb" => ("Deine Log-Berichte im Web", "Your log reports on the web"),
        "lrNoServerWaiting" => ("Berichte warten: kein Server erreichbar.", "Reports are waiting: no server reachable."),
        "lrSent" => ("Bericht {0} gesendet", "Report {0} sent"),
        "lrWaiting" => ("Bericht {0} wartet auf den Server", "Report {0} is waiting for the server"),
        "lrRefused" => ("Bericht {0} vom Server abgelehnt ({1})", "Report {0} refused by the server ({1})"),
        "lrDeleted" => ("Bericht {0} gelöscht", "Report {0} deleted"),
        "lrTooLarge" => ("Bericht {0} nicht gesendet: auch gekürzt zu groß", "Report {0} not sent: too large even when cut"),
        "lrMissing" => ("Bericht {0} nicht gesendet: seine Datei fehlt", "Report {0} not sent: its file is missing"),
        "lrDelete" => ("Bericht löschen", "Delete report"),
        "lrNotDeleted" => ("Bericht {0} nicht gelöscht: {1}", "Report {0} not deleted: {1}"),
        "lrNoServer" => ("kein Server erreichbar", "no server reachable"),
        "lrPack" => ("Logs packen", "Pack the logs"),
        "lrPacking" => ("Logs werden gepackt …", "Packing the logs …"),
        "lrPackTip" => (
            "Packt die Protokolle des Launchers und des Spiels in eine Zip-Datei im Datenordner, mit denselben Platzhaltern wie die Berichte (Benutzername, PC-Name, Spielordner, IP-Adressen). Gesendet wird nichts.",
            "Packs the logs of the launcher and of the game into a zip file in the data folder, with the same placeholders as the reports (user name, PC name, game folder, IP addresses). Nothing is sent.",
        ),
        "lrPackDone" => ("Logs gepackt: {0} ({1} Dateien, {2} Ersetzungen).", "Logs packed: {0} ({1} files, {2} replacements)."),
        "lrPackFailed" => ("! Logs nicht gepackt: {0}", "! Logs not packed: {0}"),
        _ => return None,
    })
}
