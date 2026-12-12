// "Set up the environment": what the PC and the fork need for the best result, as victory-proton
// plans it (--setup --plan-lines), shown step by step with why, the exact commands, what is
// downloaded (with its checksum), where it writes and how to undo it. Nothing runs without a tick
// and the confirmation under the list; the ticked steps then run as a session of their own
// (--setup --only <ids> --yes-all), a step that needs root through pkexec, which asks for the
// password itself. "What the setup did" lists what it put into the data folder and the commands
// that revert what it changed in the system (--setup-undo).
// GPL-3.0-or-later.

use crate::app::{App, Msg};
use crate::look::{self, c, fade};
use crate::session;
use eframe::egui::{self, pos2, vec2, Align2, Color32, Rect, Sense, Ui};

#[derive(Clone, Debug, Default, PartialEq)]
pub struct Step {
    pub id: String,
    /// "todo", "done" or "advice".
    pub state: String,
    pub root: bool,
    pub title: String,
    pub why: String,
    pub cmds: Vec<String>,
    /// URL, size in bytes, SHA-256, where the checksum comes from.
    pub gets: Vec<(String, u64, String, String)>,
    pub writes: Vec<String>,
    pub undo: Vec<String>,
}

#[derive(Default)]
pub struct View {
    pub steps: Vec<Step>,
    pub ticked: Vec<String>,
    pub confirmed: bool,
    pub loading: bool,
    pub failed: String,
    /// What the setup did, when that view is open: what it put into the data folder and is still
    /// there, and the commands that revert what it changed in the system.
    pub undo: Option<(Vec<String>, Vec<String>)>,
    pub undo_busy: bool,
    /// Every step to do ticked and confirmed once the plan is there (for pictures of the dialog).
    pub tick_all: bool,
}

/// The plan from victory-proton's lines (other lines, such as what it says on the way, are left).
pub fn parse(out: &str) -> Vec<Step> {
    let mut steps: Vec<Step> = Vec::new();
    for l in out.lines() {
        let f: Vec<&str> = l.split('\t').collect();
        if f.len() < 3 {
            continue;
        }
        if f[0] == "step" {
            if f.len() >= 5 {
                steps.push(Step { id: f[1].into(), state: f[2].into(), root: f[3] == "1", title: f[4..].join("\t"), ..Default::default() });
            }
            continue;
        }
        let Some(s) = steps.iter_mut().rev().find(|s| s.id == f[1]) else { continue };
        let rest = f[2..].join("\t");
        match f[0] {
            "why" => s.why = rest,
            "cmd" => s.cmds.push(rest),
            "writes" => s.writes.push(rest),
            "undo" => s.undo.push(rest),
            "get" if f.len() >= 5 => s.gets.push((f[2].into(), f[3].parse().unwrap_or(0), f[4].into(), f.get(5).unwrap_or(&"").to_string())),
            _ => {}
        }
    }
    steps
}

/// A size in bytes as people read it.
fn size_text(b: u64) -> String {
    if b >= 1 << 20 {
        format!("{:.1} MB", b as f64 / 1048576.0)
    } else {
        format!("{} KB", b.div_ceil(1024))
    }
}

impl App {
    /// The arguments every setup call is given: those of a start (the fork, the game, the
    /// Proton, the language), without the program's own, and the fork's preparation.
    fn setup_args(&self) -> Vec<String> {
        let mut a = self.start_args();
        if let Some(i) = a.iter().position(|x| x == "--") {
            a.truncate(i);
        }
        if a.is_empty() {
            a.push("--lang".into());
            a.push(self.lang.clone());
            if !self.cfg.exe.trim().is_empty() {
                a.push("--game".into());
                a.push(self.cfg.exe.trim().to_string());
            }
        }
        if let Some(v) = self.prepare_verb() {
            a.push("--script-prepare".into());
            a.push(v);
        }
        a
    }

    pub fn open_setup(&mut self) {
        let mut v = self.setup.take().unwrap_or_default();
        v.loading = true;
        v.failed.clear();
        self.setup = Some(v);
        let mut args = self.setup_args();
        args.push("--setup".into());
        args.push("--plan-lines".into());
        let tx = self.tx.clone();
        std::thread::spawn(move || {
            let mut cmd = std::process::Command::new(session::layer_path());
            cmd.args(&args).stdin(std::process::Stdio::null());
            session::clean_env(&mut cmd);
            let r = match cmd.output() {
                Ok(o) => {
                    let out = String::from_utf8_lossy(&o.stdout).into_owned();
                    let steps = parse(&out);
                    if steps.is_empty() {
                        Err(String::from_utf8_lossy(&o.stderr).lines().last().unwrap_or("").to_string())
                    } else {
                        Ok(steps)
                    }
                }
                Err(e) => Err(e.to_string()),
            };
            let _ = tx.send(Msg::SetupPlan(r));
        });
    }

    pub fn setup_planned(&mut self, r: Result<Vec<Step>, String>) {
        let Some(v) = self.setup.as_mut() else { return };
        v.loading = false;
        match r {
            Ok(steps) => {
                v.ticked.retain(|id| steps.iter().any(|s| &s.id == id && s.state == "todo"));
                if std::mem::take(&mut v.tick_all) {
                    v.ticked = steps.iter().filter(|s| s.state == "todo").map(|s| s.id.clone()).collect();
                    v.confirmed = !v.ticked.is_empty();
                }
                v.steps = steps;
            }
            Err(e) => v.failed = e,
        }
    }

    fn run_setup(&mut self) {
        let Some(v) = self.setup.as_ref() else { return };
        let ids: Vec<String> = v.steps.iter().filter(|s| s.state == "todo" && v.ticked.contains(&s.id)).map(|s| s.id.clone()).collect();
        if ids.is_empty() || !v.confirmed {
            return;
        }
        if self.session.is_some() {
            return self.say(&self.t("running"));
        }
        if let Some(v) = self.setup.as_mut() {
            v.confirmed = false;
        }
        let mut args = self.setup_args();
        args.extend(["--setup".into(), "--only".into(), ids.join(","), "--yes-all".into()]);
        self.say(&format!("— {}: {} —", self.t("setupRuns"), ids.join(", ")));
        match session::start(&args, &self.fork_key, "") {
            Ok(mut s) => {
                s.setting_up = ids.join(", ");
                self.session = Some(s);
            }
            Err(e) => {
                let l = self.tf("startFailed", &[&session::layer_path(), &e]);
                self.say(&l);
            }
        }
    }

    /// After the ticked steps ran: said, kept in the history, and the plan and what depends on it
    /// looked at again.
    pub fn setup_ended(&mut self, ids: &str, code: Option<i32>, stopped: bool) {
        let code_text = code.map(|c| c.to_string()).unwrap_or_else(|| "–".into());
        if code == Some(0) && !stopped {
            self.say(&self.tf("setupDone", &[ids]));
        } else {
            self.say(&self.tf("setupFailed", &[ids, &code_text]));
        }
        self.add_history("setup", "hSetup", vec![ids.to_string(), code_text]);
        self.list_protons();
        self.gather_facts();
        self.run_check();
        if self.setup.is_some() {
            self.open_setup();
        }
    }

    pub fn setup_undo(&mut self, remove: bool) {
        let Some(v) = self.setup.as_mut() else { return };
        v.undo_busy = true;
        if v.undo.is_none() {
            v.undo = Some(Default::default());
        }
        let mut args = self.setup_args();
        args.push("--setup-undo".into());
        args.push(if remove { "--yes-all" } else { "--dry-run" }.into());
        args.push("--plan-lines".into());
        let tx = self.tx.clone();
        std::thread::spawn(move || {
            let mut cmd = std::process::Command::new(session::layer_path());
            cmd.args(&args).stdin(std::process::Stdio::null());
            session::clean_env(&mut cmd);
            let out = cmd.output().map(|o| String::from_utf8_lossy(&o.stdout).into_owned()).unwrap_or_default();
            let (mut files, mut reverts, mut removed) = (Vec::new(), Vec::new(), None);
            for l in out.lines() {
                match l.split_once('\t') {
                    Some(("file", p)) => files.push(p.to_string()),
                    Some(("revert", r)) => reverts.push(r.to_string()),
                    Some(("removed", n)) => removed = n.trim().parse::<usize>().ok(),
                    _ => {}
                }
            }
            let _ = tx.send(Msg::SetupUndo(files, reverts, removed));
        });
    }

    pub fn setup_undone(&mut self, files: Vec<String>, reverts: Vec<String>, removed: Option<usize>) {
        if self.setup.is_none() {
            return;
        }
        if let Some(n) = removed {
            // (Removed: the list is looked at again.)
            self.say(&self.tf("setupUndoDone", &[&n.to_string()]));
            self.add_history("setup", "hSetupUndo", vec![n.to_string()]);
            self.list_protons();
            self.setup_undo(false);
            return;
        }
        if let Some(v) = self.setup.as_mut() {
            v.undo_busy = false;
            v.undo = Some((files, reverts));
        }
    }

    /// The dialog.
    pub fn setup_card(&mut self, ui: &mut Ui, r: Rect) {
        let p = ui.painter().clone();
        p.rect_filled(r, egui::CornerRadius::ZERO, Color32::from_black_alpha(150));
        let card = Rect::from_center_size(r.center(), vec2(1120.0, 800.0));
        p.rect_filled(card, egui::CornerRadius::same(14), c("#1b1224"));
        p.rect_stroke(card, egui::CornerRadius::same(14), egui::Stroke::new(1.0, c("#fd8ab4")), egui::StrokeKind::Inside);
        let (x, w) = (card.left() + 24.0, card.width() - 48.0);
        let mut y = card.top() + 18.0;
        let undo_view = self.setup.as_ref().map(|v| v.undo.is_some()).unwrap_or(false);
        p.text(pos2(x, y), Align2::LEFT_TOP, self.t(if undo_view { "setupUndoTitle" } else { "setupTitle" }), look::semibold(17.0), c(look::FG));
        y += 30.0;
        y += self.look.para(ui, x, y, w, &self.t(if undo_view { "setupUndoSay" } else { "setupSay" }), look::regular(11.5), fade(c(look::FG), 0.8)) + 10.0;
        let list = Rect::from_min_max(pos2(x, y), pos2(x + w, card.bottom() - 104.0));
        let Some(mut v) = self.setup.take() else { return };
        let busy = self.session.as_ref().map(|s| !s.setting_up.is_empty()).unwrap_or(false);
        ui.scope_builder(egui::UiBuilder::new().max_rect(list), |ui| {
            egui::ScrollArea::vertical().id_salt(if undo_view { "setupundo" } else { "setuplist" }).auto_shrink([false, false]).show(ui, |ui| {
                ui.spacing_mut().item_spacing.y = 2.0;
                if let Some((files, reverts)) = &v.undo {
                    if v.undo_busy && files.is_empty() && reverts.is_empty() {
                        ui.label(egui::RichText::new(self.t("setupLoading")).font(look::regular(12.0)).color(fade(c(look::FG), 0.7)));
                        return;
                    }
                    if files.is_empty() && reverts.is_empty() {
                        ui.label(egui::RichText::new(self.t("setupUndoNothing")).font(look::regular(12.0)).color(fade(c(look::FG), 0.8)));
                    }
                    if !files.is_empty() {
                        ui.label(egui::RichText::new(self.tf("setupUndoFiles", &[&files.len().to_string()])).font(look::semicond(13.5)).color(c("#fd8ab4")));
                        for f in files {
                            ui.add(egui::Label::new(egui::RichText::new(format!("    {}", f)).font(look::mono(11.5)).color(c(look::FG))).wrap());
                        }
                        ui.add_space(10.0);
                    }
                    if !reverts.is_empty() {
                        ui.label(egui::RichText::new(self.t("setupUndoSystem")).font(look::semicond(13.5)).color(c("#fd8ab4")));
                        for r in reverts {
                            ui.add(egui::Label::new(egui::RichText::new(format!("    sudo {}", r)).font(look::mono(11.5)).color(c("#ffd166"))).wrap());
                        }
                    }
                    return;
                }
                if v.loading && v.steps.is_empty() {
                    ui.label(egui::RichText::new(self.t("setupLoading")).font(look::regular(12.0)).color(fade(c(look::FG), 0.7)));
                }
                if !v.failed.is_empty() {
                    ui.add(egui::Label::new(egui::RichText::new(self.tf("setupNoPlan", &[&v.failed])).font(look::regular(12.0)).color(c("#ff8a8a"))).wrap());
                }
                for s in &v.steps {
                    ui.add_space(8.0);
                    let on = v.ticked.contains(&s.id);
                    ui.horizontal(|ui| {
                        let (rect, resp) = ui.allocate_exact_size(vec2(22.0, 20.0), if s.state == "todo" && !busy { Sense::click() } else { Sense::hover() });
                        let b = Rect::from_center_size(rect.center(), vec2(17.0, 17.0));
                        match s.state.as_str() {
                            "todo" => {
                                ui.painter().rect_filled(b, egui::CornerRadius::same(4), if on { c("#fd8ab4") } else { c("#281a35") });
                                ui.painter().rect_stroke(b, egui::CornerRadius::same(4), egui::Stroke::new(1.0, if resp.hovered() { c("#fd8ab4") } else { c("#6e4c78") }), egui::StrokeKind::Inside);
                                if on {
                                    ui.painter().text(b.center(), Align2::CENTER_CENTER, "✓", look::bold(12.0), Color32::WHITE);
                                }
                                if resp.clicked() {
                                    if on {
                                        v.ticked.retain(|i| i != &s.id);
                                    } else {
                                        v.ticked.push(s.id.clone());
                                    }
                                }
                            }
                            "done" => {
                                ui.painter().text(b.center(), Align2::CENTER_CENTER, "✓", look::bold(14.0), c("#7dffb0"));
                            }
                            _ => {
                                ui.painter().text(b.center(), Align2::CENTER_CENTER, "ⓘ", look::bold(14.0), c("#ffd166"));
                            }
                        }
                        let col = match s.state.as_str() {
                            "done" => c("#7dffb0"),
                            "advice" => c("#ffd166"),
                            _ => c(look::FG),
                        };
                        ui.label(egui::RichText::new(&s.title).font(look::semibold(13.5)).color(col));
                        let tag = match s.state.as_str() {
                            "done" => self.t("setupStateDone"),
                            "advice" => self.t("setupStateAdvice"),
                            _ if s.root => self.t("setupStateRoot"),
                            _ => self.t("setupStateTodo"),
                        };
                        ui.label(egui::RichText::new(format!("  {}", tag)).font(look::regular(11.0)).color(fade(c(look::FG), 0.6)));
                    });
                    let indent = 30.0;
                    let body = |ui: &mut Ui, text: String, font: egui::FontId, col: Color32| {
                        ui.horizontal(|ui| {
                            ui.add_space(indent);
                            ui.add(egui::Label::new(egui::RichText::new(text).font(font).color(col)).wrap());
                        });
                    };
                    if !s.why.is_empty() {
                        body(ui, s.why.clone(), look::regular(11.5), fade(c(look::FG), 0.8));
                    }
                    for l in &s.cmds {
                        let shown = match l.strip_prefix("root: ") {
                            Some(r) => format!("{} {}   ({})", self.t("setupRunsLine"), r, self.t("setupAsRoot")),
                            None => match l.strip_prefix("self: ") {
                                Some(r) => format!("{} victory-proton {}", self.t("setupRunsLine"), r),
                                None => format!("{} {}", self.t("setupRunsLine"), l),
                            },
                        };
                        body(ui, shown, look::mono(11.0), c("#dacfdf"));
                    }
                    for (u, size, sha, src) in &s.gets {
                        let from = if src == "github" { self.t("setupSumGithub") } else { src.clone() };
                        body(ui, format!("{} {}", self.t("setupFetches"), u), look::mono(11.0), c("#dacfdf"));
                        body(ui, format!("    {}, SHA-256 {} ({})", size_text(*size), sha, from), look::mono(10.5), fade(c(look::FG), 0.65));
                    }
                    for l in &s.writes {
                        body(ui, format!("{} {}", self.t("setupWrites"), l), look::mono(11.0), fade(c(look::FG), 0.7));
                    }
                    for l in &s.undo {
                        body(ui, format!("{} {}", self.t("setupUndoLine"), l), look::mono(11.0), fade(c(look::FG), 0.7));
                    }
                }
            });
        });
        // Under the list: the confirmation and the buttons.
        let by = card.bottom() - 92.0;
        let ticked = v.steps.iter().filter(|s| s.state == "todo" && v.ticked.contains(&s.id)).count();
        if v.undo.is_none() {
            let any_todo = v.steps.iter().any(|s| s.state == "todo");
            let (resp, _) = self.look.switch(ui, x, by, w * 0.62, "setup-confirm", &self.t("setupConfirm"), &self.t("setupConfirmTag"), v.confirmed, ticked > 0 && !busy);
            if resp.clicked() && ticked > 0 && !busy {
                v.confirmed = !v.confirmed;
            }
            let run = self.tf("setupRun", &[&ticked.to_string()]);
            let all = self.t("setupTickAll");
            let undo = self.t("setupUndoOpen");
            let close = self.t("setupClose");
            let (b, _) = self.look.buttons(ui, x + w * 0.64, by, w * 0.36, "setup-b", &[
                (run, v.confirmed && ticked > 0 && self.session.is_none()),
                (all, any_todo && !busy),
                (undo, !v.undo_busy),
                (close, true),
            ]);
            match b {
                Some(0) => {
                    self.setup = Some(v);
                    self.run_setup();
                    return;
                }
                Some(1) => {
                    v.ticked = v.steps.iter().filter(|s| s.state == "todo").map(|s| s.id.clone()).collect();
                }
                Some(2) => {
                    self.setup = Some(v);
                    self.setup_undo(false);
                    return;
                }
                Some(3) => return,
                _ => {}
            }
            if busy {
                p.text(pos2(x, card.bottom() - 34.0), Align2::LEFT_TOP, self.t("setupBusy"), look::regular(11.0), c("#ffd166"));
            }
        } else {
            let remove = self.t("setupUndoRemove");
            let back = self.t("setupUndoBack");
            let has_files = v.undo.as_ref().map(|(f, _)| !f.is_empty()).unwrap_or(false);
            let (b, _) = self.look.buttons(ui, x, by + 20.0, w, "setup-u", &[(remove, has_files && !v.undo_busy && self.session.is_none()), (back, true)]);
            match b {
                Some(0) => {
                    self.setup = Some(v);
                    self.setup_undo(true);
                    return;
                }
                Some(1) => v.undo = None,
                _ => {}
            }
        }
        self.setup = Some(v);
    }
}

#[cfg(test)]
mod tests {
    #[test]
    fn the_plan_is_read() {
        let out = "[victory-proton] ✓ something said on the way\n\
                   step\tumu\ttodo\t0\tumu-launcher, its own release\n\
                   why\tumu\tIt starts Proton outside Steam.\n\
                   cmd\tumu\ttar -xf /d/umu.tar -C /d\n\
                   get\tumu\thttps://example.org/umu.tar\t430080\tabc\tgithub\n\
                   writes\tumu\t/d/umu/umu-run\n\
                   undo\tumu\trm -r /d/umu\n\
                   step\tmax-map\tdone\t1\tvm.max_map_count\n";
        let s = super::parse(out);
        assert_eq!(s.len(), 2);
        assert_eq!(s[0].id, "umu");
        assert_eq!(s[0].state, "todo");
        assert!(!s[0].root);
        assert_eq!(s[0].cmds, vec!["tar -xf /d/umu.tar -C /d".to_string()]);
        assert_eq!(s[0].gets, vec![("https://example.org/umu.tar".to_string(), 430080, "abc".to_string(), "github".to_string())]);
        assert_eq!(s[0].writes.len(), 1);
        assert_eq!(s[0].undo.len(), 1);
        assert!(s[1].root);
        assert_eq!(s[1].state, "done");
        assert_eq!(super::size_text(430080), "420 KB");
        assert_eq!(super::size_text(598727793), "571.0 MB");
    }
}
