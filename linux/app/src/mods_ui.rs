// The Mods tab's window (the Windows launcher's launcher-mods.ps1, "The window"): the list of
// the mods of the Palmline package with its buttons, the install questions, and the nine hotkey
// slots. What is done to the files is in mods.rs.

use crate::app::{App, Msg};
use crate::look::{self, c, fade};
use crate::mods::{self, Hotkeys, Listing, Mod, Plan, Target, Why};
use crate::session;
use crate::visf;
use eframe::egui::{self, pos2, vec2, Align2, Color32, Rect, Ui};
use std::path::{Path, PathBuf};
use std::time::Duration;

/// A question of the tab, answered on a card.
pub enum ModAsk {
    /// Confirming a legacy file (the mod as listed).
    Confirm(Mod),
    /// Letting a mod out of quarantine.
    Release(Mod),
    /// Installing: what the plan says (and whether the program was not asked for the check).
    Install(Plan, bool),
    /// VISF installed or updated: the question about age and consent (visf.rs).
    VisfInstall,
    /// VISF taken out.
    VisfRemove,
}

#[derive(Default)]
pub struct ModsView {
    /// 0 the list, 1 the hotkeys.
    pub sub: u8,
    /// What was read, for which program (its file).
    pub listing: Option<Result<Listing, String>>,
    pub for_exe: String,
    pub busy: bool,
    /// An install under way (the check runs beside the window).
    pub planning: bool,
    /// The line under the list and its colour (true: went well).
    pub say: Option<(String, bool)>,
    pub ask: Option<ModAsk>,
    /// The hotkeys: the file as read, and the text in each key's field.
    pub hot: Hotkeys,
    pub key_text: Vec<String>,
    pub keys_loaded: bool,
    /// VISF: whether the program (its file) starts mods of the BBC mod ABI, what is installed (read
    /// anew where None), and a fetch under way.
    pub visf_abi: Option<(String, bool)>,
    pub visf: Option<visf::State>,
    pub visf_busy: bool,
}

/// Where the program's answer ends up: the base arguments of a start (up to its `--`), then
/// `--ask-mods -- <tail>`.
fn ask_args(base: &[String], tail: &[String]) -> Vec<String> {
    let mut a = base.to_vec();
    a.push("--ask-mods".into());
    a.push("--".into());
    a.extend(tail.iter().cloned());
    a
}
/// Palmline asked (through the runner): what it printed as JSON, or None.
fn ask_json(base: &[String], tail: &[&str]) -> Option<serde_json::Value> {
    let tail: Vec<String> = tail.iter().map(|s| s.to_string()).collect();
    let lines = session::run_for(&ask_args(base, &tail), Duration::from_secs(60));
    let said: Vec<String> = lines.into_iter().filter(|l| !l.starts_with("[victory-proton]")).collect();
    mods::json_of(&said.join("\n"))
}

fn state_colour(state: &str) -> Color32 {
    match state {
        "ready" | "left-to-host" => c("#7ee0a0"),
        "disabled" | "duplicate" => c("#a89cae"),
        "needs-confirmation" | "held-back" => c("#ffd166"),
        "quarantined" => c("#ffb27a"),
        _ => c("#ff7a8a"),
    }
}
fn key_of(prefix: &str, code: &str) -> String {
    format!("{}_{}", prefix, code.replace('-', "_"))
}

impl App {
    pub fn mods_target(&self) -> Option<Target> {
        self.prog.as_ref().and_then(|p| mods::target_of(&p.file))
    }
    /// Whether the tab's own texts know a key (a state, kind or problem the program may name that
    /// this launcher has no words for is shown as the program says it).
    fn known(&self, key: &str) -> bool {
        crate::texts::t("en", key) != "?"
    }
    pub fn mods_say(&mut self, text: String, ok: bool) {
        self.mods.say = Some((text, ok));
    }
    /// The program's base arguments for asking (a start's, up to its `--`).
    fn mods_base(&self) -> Vec<String> {
        let mut args = self.start_args();
        if let Some(i) = args.iter().position(|a| a == "--") {
            args.truncate(i);
        }
        args
    }
    /// The list read anew (beside the window; in a picture, from the files at once).
    pub fn mods_reload(&mut self) {
        self.mods.listing = None;
        self.mods.keys_loaded = false;
        let Some(t) = self.mods_target() else { return };
        self.mods.for_exe = t.exe.display().to_string();
        self.mods.visf = None;
        if self.shot_mode() {
            self.mods.visf_abi = Some((self.mods.for_exe.clone(), visf::has_bbc(&t.exe)));
            self.mods.listing = Some(Ok(mods::read_direct(&t)));
            return;
        }
        if self.mods.busy {
            return;
        }
        self.mods.busy = true;
        let base = self.mods_base();
        let tx = self.tx.clone();
        let exe = self.mods.for_exe.clone();
        std::thread::spawn(move || {
            let mods_dir = t.mods.display().to_string();
            let own = ask_json(&base, &["list", "--json", "--dir", &mods_dir]);
            let l = match own {
                Some(own) if own.get("mods").is_some() => {
                    let all = ask_json(&base, &["list", "--json"]);
                    mods::listing_of(&own, all.as_ref(), &t)
                }
                // (Palmline could not be asked: the folder is read as it lies.)
                _ => mods::read_direct(&t),
            };
            let _ = tx.send(Msg::ModsList(exe.clone(), l));
            let _ = tx.send(Msg::VisfAbi(exe, visf::has_bbc(&t.exe)));
        });
    }
    pub fn mods_loaded(&mut self, exe: String, l: Listing) {
        self.mods.busy = false;
        self.mods.visf = None;
        if exe == self.mods.for_exe {
            self.mods.listing = Some(Ok(l));
        }
    }
    fn mods_hot_reload(&mut self) {
        let Some(t) = self.mods_target() else { return };
        self.mods.hot = mods::read_hotkeys(&t.mods);
        self.mods.key_text = (1..=9).map(|n| mods::key_of(&self.mods.hot, n)).collect();
        self.mods.keys_loaded = true;
    }
    /// A zip, folder or file chosen to install: the plan is made beside the window (each mod is
    /// run through `mods check`), then the question comes.
    pub fn mods_install(&mut self, source: PathBuf) {
        let Some(t) = self.mods_target() else { return };
        if self.session.is_some() {
            return self.mods_say(self.t("modsRunning"), false);
        }
        if self.mods.planning {
            return;
        }
        self.mods.planning = true;
        let base = self.mods_base();
        let tx = self.tx.clone();
        let stamp = crate::store::stamp();
        let shot = self.shot_mode();
        std::thread::spawn(move || {
            let used_direct = std::cell::Cell::new(false);
            let check = |dir: &Path| -> Result<Mod, String> {
                if !shot {
                    if let Some(j) = ask_json(&base, &["check", &dir.display().to_string(), "--json"]) {
                        if j.get("id").is_some() {
                            return Ok(mods::mod_of(&j, &t.pkg, true));
                        }
                    }
                }
                used_direct.set(true);
                Ok(mods::check_direct(dir))
            };
            let r = mods::build_plan(&t.mods, &source, &stamp, &check);
            let _ = tx.send(Msg::ModsPlan(r, used_direct.get()));
        });
    }
    pub fn mods_planned(&mut self, r: Result<Plan, Why>, direct: bool) {
        self.mods.planning = false;
        match r {
            Err(why) => {
                let l = self.tf(why.key(), &[&why.detail()]);
                self.mods_say(l, false);
            }
            Ok(plan) => {
                if plan.items.iter().any(|i| i.accepted) || !plan.items.is_empty() {
                    self.mods.ask = Some(ModAsk::Install(plan, direct));
                }
            }
        }
    }

    // ---- The buttons of a row ----
    fn mods_button(&mut self, verb: &str, m: &Mod) {
        let Some(t) = self.mods_target() else { return };
        if self.session.is_some() {
            return self.mods_say(self.t("modsRunning"), false);
        }
        match verb {
            "disable" | "enable" => {
                let r = mods::set_enabled(&t.mods, &m.path, verb == "enable");
                let l = if r.code == "failed" { self.tf("modsRes_failed", &[&r.why]) } else { self.tf(&format!("modsRes_{}", r.code), &[&r.name]) };
                self.mods_say(l, r.ok);
                self.mods_reload();
            }
            "confirm" => self.mods.ask = Some(ModAsk::Confirm(m.clone())),
            "release" => self.mods.ask = Some(ModAsk::Release(m.clone())),
            _ => {}
        }
    }
    fn mods_answer(&mut self, ask: ModAsk, yes: bool) {
        let Some(t) = self.mods_target() else { return };
        match ask {
            ModAsk::Install(plan, _) => {
                if yes {
                    let stamp = crate::store::stamp();
                    let (done, failed) = mods::complete_plan(&t.mods, &plan, &stamp);
                    let mut parts = Vec::new();
                    if !done.is_empty() {
                        parts.push(self.tf("modsRes_installed", &[&done.join(", ")]));
                    }
                    for (n, w) in &failed {
                        parts.push(self.tf("modsRes_failed", &[&format!("{}: {}", n, w)]));
                    }
                    self.mods_say(parts.join("  "), failed.is_empty() && !done.is_empty());
                    self.add_history("mods", "hModsInstalled", vec![done.join(", ")]);
                } else {
                    self.mods_say(self.t("modsRes_installNone"), false);
                }
                mods::remove_staging(&t.mods, &plan.staging);
                self.mods_reload();
            }
            ModAsk::Confirm(m) if yes => {
                let r = mods::confirm_legacy(&t.mods, &m.path, &m.sha256);
                let l = if r.code == "failed" { self.tf("modsRes_failed", &[&r.why]) } else { self.tf(&format!("modsRes_{}", if r.code == "confirmed" { "confirmed" } else if r.code == "changed" { "changed" } else { r.code }), &[&m.id]) };
                self.mods_say(l, r.ok);
                self.mods_reload();
            }
            ModAsk::Release(m) if yes => {
                let done = mods::remove_quarantine(&t.mods, &m.id);
                let l = self.tf(if done { "modsRes_released" } else { "modsRes_notheld" }, &[&m.name()]);
                self.mods_say(l, done);
                self.mods_reload();
            }
            ModAsk::VisfInstall if yes => {
                if self.mods.visf_busy || self.session.is_some() {
                    return;
                }
                self.mods.visf_busy = true;
                self.progress = Some((0, visf::ZIP.size));
                self.mods_say(self.tf("visfFetching", &[visf::ZIP.name]), true);
                let (tx, mods_dir, stamp) = (self.tx.clone(), t.mods.clone(), crate::store::stamp());
                std::thread::spawn(move || {
                    let t2 = tx.clone();
                    let r = visf::fetch_and_install(&mods_dir, &stamp, &move |a| {
                        let _ = t2.send(Msg::Progress(a, visf::ZIP.size));
                    });
                    let _ = tx.send(Msg::VisfDone(r));
                });
            }
            ModAsk::VisfRemove if yes => {
                match visf::uninstall(&t.mods) {
                    Ok(u) => {
                        let mut said = self.tf("visfRemoved", &[&u.gone.join(", ")]);
                        for l in &u.left {
                            said.push_str("  ");
                            said.push_str(&self.tf("visfLeft", &[&l.display().to_string()]));
                        }
                        self.mods_say(said, u.left.is_empty());
                    }
                    Err(e) => self.mods_say(self.tf("modsRes_failed", &[&e]), false),
                }
                self.mods_reload();
            }
            _ => {}
        }
    }

    // ---- The tab ----
    pub fn mods_tab(&mut self, ui: &mut Ui, r: Rect) {
        let a = self.area(r);
        self.look.card(ui, a);
        let (x, w) = (a.left() + 18.0, a.width() - 36.0);
        let mut y = a.top() + 14.0;
        self.look.head(ui, x, y + 8.0, &self.t("hMods"));
        let target = self.mods_target();
        let exe = target.as_ref().map(|t| t.exe.display().to_string()).unwrap_or_default();
        if target.is_some() && (self.mods.for_exe != exe || (self.mods.listing.is_none() && !self.mods.busy)) {
            self.mods_reload();
        }
        // The buttons at the right.
        let sdk_dir = target.as_ref().map(|t| t.pkg.join("sdk"));
        let mut right = x + w;
        let mut reload = false;
        for (id, key, on) in [
            ("mods-sdk", "modsSdk", sdk_dir.as_ref().map(|d| d.is_dir()).unwrap_or(false)),
            ("mods-open", "modsOpen", target.is_some()),
            ("mods-refresh", "modsRefresh", target.is_some()),
        ] {
            let label = self.t(key);
            let bw = self.look.quiet_width(ui, &label);
            right -= bw;
            let resp = self.look.quiet(ui, Rect::from_min_size(pos2(right, y), vec2(bw, 31.0)), id, &label, on);
            if resp.clicked() {
                match id {
                    "mods-sdk" => {
                        if let Some(d) = &sdk_dir {
                            crate::tabs::open_folder(d);
                        }
                    }
                    "mods-open" => {
                        if let Some(t) = &target {
                            crate::tabs::open_folder(&t.mods);
                        }
                    }
                    _ => reload = true,
                }
            }
            if on && self.known(&format!("{}Tip", key)) {
                resp.on_hover_text(self.t(&format!("{}Tip", key)));
            }
            right -= 8.0;
        }
        if reload {
            self.mods_reload();
        }
        y += 44.0;
        let Some(t) = target else {
            let key = if self.prog.is_some() { "modsNotSupported" } else { "modsNoRuntime" };
            let name = self.prog.as_ref().and_then(|p| p.file.file_name().map(|n| n.to_string_lossy().into_owned())).unwrap_or_default();
            self.look.para(ui, x, y, w, &self.tf(key, &[&name]), look::regular(12.5), if self.prog.is_some() { c("#ffd166") } else { fade(c(look::FG), 0.85) });
            return;
        };
        // The two parts, and the installing.
        let mut sx = x;
        for (i, key) in [(0u8, "modsSubList"), (1u8, "modsSubKeys")] {
            let (resp, bw) = self.look.subtab(ui, sx, y, &format!("mods-sub-{}", i), &self.t(key), self.mods.sub == i);
            if resp.clicked() {
                self.mods.sub = i;
                self.mods.keys_loaded = false;
            }
            sx += bw + 6.0;
        }
        let mut right = x + w;
        for (id, key) in [("mods-dir", "modsInstallDir"), ("mods-zip", "modsInstallZip")] {
            let label = self.t(key);
            let bw = self.look.quiet_width(ui, &label);
            right -= bw;
            let resp = self.look.quiet(ui, Rect::from_min_size(pos2(right, y), vec2(bw, 31.0)), id, &label, !self.mods.planning);
            if resp.clicked() {
                let from = t.pkg.display().to_string();
                self.open_browser(if id == "mods-zip" { crate::app::Pick::ModZip } else { crate::app::Pick::ModDir }, &from);
            }
            resp.on_hover_text(self.t(&format!("{}Tip", key)));
            right -= 8.0;
        }
        y += 40.0;
        let pkg_line = self.tf("modsPkg", &[&t.pkg.display().to_string(), &t.mods.display().to_string()]);
        y += self.look.para(ui, x, y, w, &pkg_line, look::regular(11.5), fade(c(look::FG), 0.65)) + 6.0;
        // The next start without mods: holds for one start (PALMLINE_NO_MODS=1), then switches itself off.
        let (once_title, once_tag) = (self.t("modsOnce"), self.t("modsOnceTag"));
        let (resp, sh) = self.look.switch(ui, x, y, w, "mods-once", &once_title, &once_tag, self.mods_once, self.session.is_none());
        if resp.clicked() {
            self.mods_once = !self.mods_once;
        }
        y += sh + 8.0;
        // What the last button said.
        let say_h = match &self.mods.say {
            Some((s, ok)) => self.look.para(ui, x, a.bottom() - 14.0 - 34.0, w, s, look::regular(12.0), if *ok { c("#7ee0a0") } else { c("#ffb27a") }),
            None => 0.0,
        };
        let _ = say_h;
        let body = Rect::from_min_max(pos2(x, y), pos2(x + w, a.bottom() - 14.0 - 40.0));
        if self.mods.planning || self.mods.busy {
            ui.painter().text(pos2(x, y), Align2::LEFT_TOP, self.t("modsAsking"), look::regular(12.0), fade(c(look::FG), 0.8));
        }
        let listing = match &self.mods.listing {
            Some(Ok(l)) => l.clone(),
            Some(Err(e)) => {
                self.look.para(ui, x, y + 22.0, w, &self.tf("modsLookFailed", &[e]), look::regular(12.5), c("#ff7a8a"));
                return;
            }
            None => return,
        };
        if self.mods.sub == 1 {
            self.mods_keys(ui, body, &t, &listing);
        } else {
            self.mods_list(ui, body, &t, &listing);
        }
    }

    fn mods_list(&mut self, ui: &mut Ui, body: Rect, t: &Target, l: &Listing) {
        let running = self.session.is_some();
        let mut clicked: Option<(String, Mod)> = None;
        let mut notes: Vec<(String, Color32)> = Vec::new();
        // (VISF, a mod of a third party offered for download, where this Palmline starts such mods: visf.rs.)
        if self.mods.visf.is_none() {
            self.mods.visf = Some(visf::state(&t.mods));
        }
        let vs = self.mods.visf.clone().unwrap_or_default();
        let abi = matches!(&self.mods.visf_abi, Some((e, true)) if *e == t.exe.display().to_string());
        let mut visf_clicked: Option<&'static str> = None;
        if l.direct {
            notes.push((self.t("modsDirect"), c("#ffd166")));
        }
        if l.no_mods {
            notes.push((self.t("modsNoModsEnv"), c("#ffd166")));
        }
        if !l.sdk_mods_run && !l.direct {
            notes.push((self.t("modsNoRun"), c("#cbbdd0")));
        }
        if running {
            notes.push((self.t("modsRunning"), c("#ffd166")));
        }
        if l.mods.is_empty() && l.outside.is_empty() {
            notes.push((self.t("modsNoMods"), fade(c(look::FG), 0.85)));
        }
        ui.scope_builder(egui::UiBuilder::new().max_rect(body), |ui| {
            egui::ScrollArea::vertical().id_salt("modslist").auto_shrink([false, false]).show(ui, |ui| {
                let width = ui.available_width() - 10.0;
                for (n, col) in &notes {
                    let h = ui.painter().layout(n.clone(), look::regular(12.0), *col, width).size().y;
                    let (rr, _) = ui.allocate_exact_size(vec2(width, h + 6.0), egui::Sense::hover());
                    self.look.para(ui, rr.left(), rr.top() + 2.0, width, n, look::regular(12.0), *col);
                }
                if vs.installed || abi {
                    visf_clicked = self.visf_row(ui, width, &vs, abi, running);
                }
                for (i, m) in l.mods.iter().enumerate() {
                    if let Some(v) = self.mods_row(ui, width, i, m, t, running) {
                        clicked = Some((v, m.clone()));
                    }
                }
                if !l.outside.is_empty() {
                    ui.add_space(8.0);
                    let s = self.t("modsOutside");
                    let h = ui.painter().layout(s.clone(), look::regular(11.5), Color32::WHITE, width).size().y;
                    let (rr, _) = ui.allocate_exact_size(vec2(width, h + 8.0), egui::Sense::hover());
                    self.look.para(ui, rr.left(), rr.top(), width, &s, look::regular(11.5), fade(c(look::FG), 0.7));
                    for (i, m) in l.outside.iter().enumerate() {
                        let _ = self.mods_row(ui, width, 1000 + i, m, t, running);
                    }
                }
            });
        });
        if let Some((verb, m)) = clicked {
            self.mods_button(&verb, &m);
        }
        if let Some(v) = visf_clicked {
            self.visf_button(v);
        }
    }

    // ---- VISF ----
    /// The entry: its name, what is installed, the switch, and its buttons; the verb of what was clicked.
    fn visf_row(&self, ui: &mut Ui, width: f32, s: &visf::State, abi: bool, running: bool) -> Option<&'static str> {
        let free = !running && !self.mods.visf_busy;
        let tag = s.record.as_ref().map(|r| r.tag.clone()).unwrap_or_default();
        let mut verbs: Vec<(&'static str, String, String, bool)> = vec![("page", self.t("visfPage"), self.tf("visfPageTip", &[visf::PAGE]), true)];
        if !s.installed {
            verbs.push(("install", self.t("visfInstall"), self.t("visfInstallTip"), free));
        } else {
            if s.update || s.dll.is_none() {
                verbs.push(("install", self.tf("visfUpdate", &[visf::TAG]), self.t("visfInstallTip"), free));
            }
            verbs.push(("remove", self.t("visfRemove"), self.t("visfRemoveTip"), free));
        }
        let widths: Vec<f32> = verbs.iter().map(|(_, l, _, _)| self.look.quiet_width(ui, l)).collect();
        let bar_w: f32 = widths.iter().sum::<f32>() + 8.0 * widths.len() as f32;
        let text_w = width - bar_w - 28.0;
        let mut lines: Vec<(String, Color32)> = Vec::new();
        if !s.installed {
            lines.push((self.tf("visfNone", &[visf::TAG]), c("#cbbdd0")));
        } else if s.update {
            lines.push((self.tf("visfOld", &[&tag, visf::TAG]), c("#ffd166")));
        } else {
            lines.push((self.tf("visfHave", &[&tag]), c("#7ee0a0")));
        }
        if s.installed && s.dll.is_none() {
            lines.push((self.t("visfGone"), c("#ffb27a")));
        } else if s.off {
            lines.push((self.t("visfOff"), c("#a89cae")));
        }
        if s.installed && !abi {
            lines.push((self.t("visfNoAbi"), c("#ffd166")));
        }
        if s.installed {
            lines.push((self.t(if s.pictures { "visfPicsHave" } else { "visfPicsLinux" }), fade(c(look::FG), 0.6)));
        }
        let heights: Vec<f32> = lines.iter().map(|(t, col)| ui.painter().layout(t.clone(), look::regular(11.5), *col, text_w).size().y).collect();
        let (on_title, on_tag) = (self.t("visfOn"), self.t("visfOnTag"));
        let switch_h = if s.installed { 8.0 + 28.0 + ui.painter().layout(on_tag.clone(), look::regular(11.0), Color32::WHITE, text_w - 54.0).size().y } else { 0.0 };
        let h = 12.0 + 22.0 + heights.iter().map(|x| x + 2.0).sum::<f32>() + switch_h + 8.0;
        let (rr, _) = ui.allocate_exact_size(vec2(width, h.max(52.0)), egui::Sense::hover());
        ui.add_space(10.0);
        let p = ui.painter();
        p.rect_filled(rr, egui::CornerRadius::same(8), c("#2a1a33"));
        p.rect_stroke(rr, egui::CornerRadius::same(8), egui::Stroke::new(1.0, c("#6a3a5a")), egui::StrokeKind::Inside);
        let mut cx = rr.left() + 12.0;
        let cy = rr.top() + 8.0;
        let name = self.tf("visfName", &[visf::AUTHOR]);
        let nw = self.look.text_width(ui, &name, look::semibold(13.5));
        p.text(pos2(cx, cy), Align2::LEFT_TOP, &name, look::semibold(13.5), c(look::FG));
        cx += nw + 8.0;
        if s.installed {
            let vw = self.look.text_width(ui, &tag, look::regular(12.0));
            p.text(pos2(cx, cy + 1.0), Align2::LEFT_TOP, &tag, look::regular(12.0), fade(c(look::FG), 0.65));
            cx += vw + 10.0;
        }
        for (t, col) in [("18+".to_string(), c("#ff7a8a")), (visf::LICENCE.to_string(), c("#9a8aa2"))] {
            let tw = self.look.text_width(ui, &t, look::regular(10.5)) + 14.0;
            let tr = Rect::from_min_size(pos2(cx, cy), vec2(tw, 18.0));
            p.rect_stroke(tr, egui::CornerRadius::same(9), egui::Stroke::new(1.0, fade(col, 0.8)), egui::StrokeKind::Inside);
            p.text(tr.center(), Align2::CENTER_CENTER, &t, look::regular(10.5), col);
            cx += tw + 6.0;
        }
        let mut ty = cy + 22.0;
        for ((t, col), hh) in lines.iter().zip(heights.iter()) {
            self.look.para(ui, rr.left() + 12.0, ty, text_w, t, look::regular(11.5), *col);
            ty += hh + 2.0;
        }
        let mut got = None;
        if s.installed {
            let (resp, _) = self.look.switch(ui, rr.left() + 12.0, ty + 8.0, text_w, "visf-on", &on_title, &on_tag, s.enabled, free);
            if resp.clicked() && free {
                got = Some(if s.enabled { "off" } else { "on" });
            }
        }
        let mut bx = rr.right() - 12.0;
        for ((verb, label, tip, on), bw) in verbs.iter().zip(widths.iter()).rev() {
            bx -= bw;
            let resp = self.look.quiet(ui, Rect::from_min_size(pos2(bx, rr.top() + 8.0), vec2(*bw, 31.0)), &format!("visf-{}", verb), label, *on);
            let tip = if *on || *verb == "page" { tip.clone() } else { self.t("modsRunningTip") };
            if resp.clicked() && *on {
                got = Some(*verb);
            }
            resp.on_hover_text(tip);
            bx -= 8.0;
        }
        got
    }
    fn visf_button(&mut self, verb: &str) {
        let Some(t) = self.mods_target() else { return };
        if verb == "page" {
            let mut cmd = std::process::Command::new("xdg-open");
            cmd.arg(visf::PAGE);
            crate::session::clean_env(&mut cmd);
            let _ = cmd.spawn();
            return;
        }
        if self.session.is_some() {
            return self.mods_say(self.t("modsRunning"), false);
        }
        if self.mods.visf_busy {
            return;
        }
        match verb {
            "install" => self.mods.ask = Some(ModAsk::VisfInstall),
            "remove" => self.mods.ask = Some(ModAsk::VisfRemove),
            "on" | "off" => {
                match visf::set_enabled(&t.mods, verb == "on") {
                    Ok(f) => self.mods_say(self.tf("visfIni", &[if verb == "on" { "1" } else { "0" }, &f.display().to_string()]), true),
                    Err(e) => self.mods_say(self.tf("modsRes_failed", &[&e.to_string()]), false),
                }
                self.mods.visf = None;
            }
            _ => {}
        }
    }
    pub fn visf_done(&mut self, r: Result<visf::Installed, String>) {
        self.mods.visf_busy = false;
        self.progress = None;
        match r {
            Ok(i) => {
                let text = if i.update {
                    "visfUpdated"
                } else if i.on {
                    "visfInstalled"
                } else {
                    "visfInstalledOff"
                };
                let mut said = self.tf(text, &[visf::TAG]);
                if let Some(a) = &i.aside {
                    said.push_str("  ");
                    said.push_str(&self.tf("visfAside", &[&a.display().to_string()]));
                }
                self.mods_say(said, true);
            }
            Err(e) => self.mods_say(self.tf("visfFailed", &[&e]), false),
        }
        self.mods_reload();
    }
    /// (For pictures: visf=ask, visf=askremove.)
    pub fn visf_poke(&mut self, v: &str) {
        self.mods.ask = match v {
            "ask" => Some(ModAsk::VisfInstall),
            "askremove" => Some(ModAsk::VisfRemove),
            _ => None,
        };
    }

    /// The words under a mod's name: what becomes of it and why.
    fn mods_why(&self, m: &Mod, l_run: bool, mods_dir: Option<&Path>) -> Vec<(String, Color32)> {
        let mut lines = Vec::new();
        let state = m.state.as_str();
        let mut key = key_of("modWhy", state);
        if state == "ready" && m.kind == "native" && !l_run {
            key = "modWhy_readyNoRun".into();
        }
        if !self.known(&key) {
            key = "modWhy_refused".into();
        }
        let arg = match state {
            "left-to-host" => m.host.clone(),
            "conflict" => m.conflicts_with.clone(),
            "missing-requirement" => m.missing.clone(),
            "cycle" => m.cycle.join(", "),
            _ => String::new(),
        };
        lines.push((self.tf(&key, &[&arg]), state_colour(state)));
        let covered = ["legacy-not-confirmed", "legacy-host-held", "duplicate-id", "load-cycle", "conflict", "missing-requirement", "quarantined"];
        for p in &m.problems {
            if covered.contains(&p.code.as_str()) {
                continue;
            }
            let k = key_of("modProb", &p.code);
            let text = if self.known(&k) { self.t(&k) } else { p.message.clone() };
            lines.push((format!("  · {}", text), if p.severity == "error" { c("#ffb0b8") } else { c("#cbbdd0") }));
        }
        if state == "quarantined" {
            if let Some(d) = mods_dir {
                let why = mods::quarantine_reason(d, &m.id);
                if !why.is_empty() {
                    lines.push((format!("  · {}", self.tf("modQuarantineReason", &[&why])), c("#ffb27a")));
                }
            }
        }
        lines
    }

    /// One mod's row: the verb of the button clicked, if one was.
    fn mods_row(&self, ui: &mut Ui, width: f32, i: usize, m: &Mod, t: &Target, running: bool) -> Option<String> {
        let l_run = matches!(&self.mods.listing, Some(Ok(l)) if l.sdk_mods_run);
        let why = self.mods_why(m, l_run, if m.managed { Some(&t.mods) } else { None });
        let mut verbs: Vec<(&str, &str)> = Vec::new();
        if m.managed {
            if m.state == "needs-confirmation" {
                verbs.push(("confirm", "modBtnConfirm"));
            }
            if m.state == "quarantined" {
                verbs.push(("release", "modBtnRelease"));
            }
            verbs.push(if m.state == "disabled" { ("enable", "modBtnOn") } else { ("disable", "modBtnOff") });
        }
        let widths: Vec<f32> = verbs.iter().map(|(_, k)| self.look.quiet_width(ui, &self.t(k))).collect();
        let bar_w: f32 = widths.iter().sum::<f32>() + 8.0 * widths.len() as f32;
        let text_w = width - bar_w - 28.0;
        let mut meta = vec![self.tf("modMeta", &[&m.id])];
        if let Some(mf) = &m.manifest {
            if !mf.authors.is_empty() {
                meta.push(self.tf("modMetaAuthors", &[&mf.authors.join(", ")]));
            }
            if !mf.license.is_empty() {
                meta.push(self.tf("modMetaLicense", &[&mf.license]));
            }
        }
        if m.sha256.len() >= 12 {
            meta.push(self.tf("modMetaSha", &[&m.sha256[..12]]));
        }
        let meta = meta.join("   ·   ");
        let mut h = 12.0 + 20.0;
        let heights: Vec<f32> = why.iter().map(|(s, col)| ui.painter().layout(s.clone(), look::regular(11.5), *col, text_w).size().y).collect();
        h += heights.iter().map(|x| x + 2.0).sum::<f32>();
        let meta_h = ui.painter().layout(meta.clone(), look::regular(11.0), Color32::WHITE, text_w).size().y;
        h += meta_h + 8.0;
        let (rr, _) = ui.allocate_exact_size(vec2(width, h.max(44.0)), egui::Sense::hover());
        ui.add_space(5.0);
        let p = ui.painter();
        p.rect_filled(rr, egui::CornerRadius::same(8), c("#281a35"));
        p.rect_stroke(rr, egui::CornerRadius::same(8), egui::Stroke::new(1.0, c("#3a2a44")), egui::StrokeKind::Inside);
        let mut cx = rr.left() + 12.0;
        let cy = rr.top() + 8.0;
        let name = m.name();
        let nw = self.look.text_width(ui, &name, look::semibold(13.5));
        p.text(pos2(cx, cy), Align2::LEFT_TOP, &name, look::semibold(13.5), c(look::FG));
        cx += nw + 8.0;
        if let Some(v) = m.manifest.as_ref().map(|x| x.version.clone()).filter(|v| !v.is_empty()) {
            let vw = self.look.text_width(ui, &v, look::regular(12.0));
            p.text(pos2(cx, cy + 1.0), Align2::LEFT_TOP, &v, look::regular(12.0), fade(c(look::FG), 0.65));
            cx += vw + 10.0;
        }
        let mut tags: Vec<(String, Color32)> = Vec::new();
        let sk = key_of("modState", &m.state);
        tags.push((if self.known(&sk) { self.t(&sk) } else { m.state.clone() }, state_colour(&m.state)));
        let kk = key_of("modKind", &m.kind);
        tags.push((if self.known(&kk) { self.t(&kk) } else { m.kind.clone() }, c("#9a8aa2")));
        if !(m.managed && m.folder_role == "package") {
            let rk = format!("modRole_{}", m.folder_role);
            tags.push((if self.known(&rk) { self.t(&rk) } else { m.folder_role.clone() }, c("#7fb5ff")));
        }
        if !m.source_known {
            if m.sha256.eq_ignore_ascii_case(crate::visf::DLL.sha) {
                tags.push(("VISF (18+)".to_string(), c("#ff8fb1")));
            } else {
                tags.push((self.t("modNoSource"), c("#ffd166")));
            }
        }
        for (s, col) in tags {
            let tw = self.look.text_width(ui, &s, look::regular(10.5)) + 14.0;
            let tr = Rect::from_min_size(pos2(cx, cy), vec2(tw, 18.0));
            p.rect_stroke(tr, egui::CornerRadius::same(9), egui::Stroke::new(1.0, fade(col, 0.8)), egui::StrokeKind::Inside);
            p.text(tr.center(), Align2::CENTER_CENTER, &s, look::regular(10.5), col);
            cx += tw + 6.0;
        }
        let mut ty = cy + 22.0;
        for ((s, col), hh) in why.iter().zip(heights.iter()) {
            self.look.para(ui, rr.left() + 12.0, ty, text_w, s, look::regular(11.5), *col);
            ty += hh + 2.0;
        }
        let info = self.look.para(ui, rr.left() + 12.0, ty + 3.0, text_w, &meta, look::regular(11.0), fade(c(look::FG), 0.55));
        let _ = info;
        let mut got = None;
        let mut bx = rr.right() - 12.0;
        for (k, ((verb, key), bw)) in verbs.iter().zip(widths.iter()).enumerate().rev() {
            bx -= bw;
            let on = !running;
            let resp = self.look.quiet(ui, Rect::from_min_size(pos2(bx, rr.center().y - 15.5), vec2(*bw, 31.0)), &format!("modbtn-{}-{}-{}", i, k, verb), &self.t(key), on);
            if on {
                resp.clone().on_hover_text(self.t(&format!("{}Tip", key)));
            }
            if resp.clicked() {
                got = Some(verb.to_string());
            }
            bx -= 8.0;
        }
        got
    }

    // ---- The hotkeys ----
    fn mods_keys(&mut self, ui: &mut Ui, body: Rect, t: &Target, l: &Listing) {
        if !self.mods.keys_loaded {
            self.mods_hot_reload();
        }
        let (x, w) = (body.left(), body.width());
        let mut y = body.top();
        y += self.look.para(ui, x, y, w, &self.t("keysSay"), look::regular(12.0), fade(c(look::FG), 0.8)) + 6.0;
        let mut actions: Vec<(String, String)> = Vec::new();
        for m in l.mods.iter().filter(|m| m.state == "ready") {
            if let Some(mf) = &m.manifest {
                for (id, label) in &mf.actions {
                    actions.push((format!("{}:{}", m.id, id), format!("{}: {}", m.name(), label)));
                }
            }
        }
        if !l.sdk_mods_run && !l.direct {
            y += self.look.para(ui, x, y, w, &self.t("modsNoRun"), look::regular(11.5), c("#cbbdd0")) + 4.0;
        }
        if actions.is_empty() {
            y += self.look.para(ui, x, y, w, &self.t("keysNoActions"), look::regular(11.5), c("#ffd166")) + 4.0;
        }
        if !l.first.is_empty() && mods::linux_of(&l.first, &t.pkg) != t.mods {
            y += self.look.para(ui, x, y, w, &self.tf("keysHome", &[&l.first]), look::regular(11.5), c("#ffd166")) + 4.0;
        }
        y += 4.0;
        let keys: Vec<String> = (1..=9).map(|n| mods::key_of(&self.mods.hot, n)).collect();
        let mut save: Option<(usize, Option<String>, Option<String>)> = None;
        for n in 1..=9usize {
            let row = Rect::from_min_size(pos2(x, y), vec2(w, 36.0));
            ui.painter().rect_filled(row, egui::CornerRadius::same(8), c("#281a35"));
            ui.painter().rect_stroke(row, egui::CornerRadius::same(8), egui::Stroke::new(1.0, c("#3a2a44")), egui::StrokeKind::Inside);
            ui.painter().text(pos2(row.left() + 12.0, row.center().y), Align2::LEFT_CENTER, self.tf("keysSlot", &[&n.to_string()]), look::semibold(12.5), c(look::FG));
            let mut text = self.mods.key_text.get(n - 1).cloned().unwrap_or_default();
            let fr = self.look.field(ui, Rect::from_min_size(pos2(row.left() + 96.0, row.top() + 3.0), vec2(160.0, 30.0)), &format!("mkey{}", n), &mut text, "");
            if let Some(slot) = self.mods.key_text.get_mut(n - 1) {
                *slot = text.clone();
            }
            if fr.lost_focus() {
                save = Some((n, None, Some(text)));
            }
            fr.on_hover_text(self.t("keysKeyTip"));
            // The action: a drop-down over the actions of the mods that load.
            let have = self.mods.hot.slots.get(&n).cloned().unwrap_or_default();
            let mut items: Vec<(String, bool)> = vec![(self.t("keysNone"), have.is_empty())];
            let mut values = vec![String::new()];
            for (v, label) in &actions {
                items.push((label.clone(), *v == have));
                values.push(v.clone());
            }
            if !have.is_empty() && !actions.iter().any(|(v, _)| *v == have) {
                items.push((self.tf("keysUnavailable", &[&have]), true));
                values.push(have.clone());
            }
            let dd_w = w - 96.0 - 160.0 - 10.0 - 96.0 - 24.0;
            let (picked, _) = self.look.dropdown(ui, row.left() + 96.0 + 160.0 + 10.0, row.top() + 5.5, dd_w, &format!("mact{}", n), &items, true);
            if let Some(i) = picked {
                save = Some((n, Some(values[i].clone()), None));
            }
            let def = mods::default_key(n);
            let label = self.t("keysDefault");
            let bw = self.look.quiet_width(ui, &label).max(80.0);
            let resp = self.look.quiet(ui, Rect::from_min_size(pos2(row.right() - 10.0 - bw, row.top() + 3.0), vec2(bw, 30.0)), &format!("mdef{}", n), &label, keys[n - 1] != def);
            if resp.clicked() {
                save = Some((n, None, Some(def.clone())));
            }
            resp.on_hover_text(self.tf("keysDefaultTip", &[&def]));
            y += 40.0;
            // (What this key shares with another slot or with a key of Palmline's.)
            let k = &keys[n - 1];
            let mut notes = Vec::new();
            if k != "none" {
                for o in 1..=9usize {
                    if o != n && keys[o - 1] == *k {
                        notes.push(self.tf("keysDup", &[k, &o.to_string()]));
                    }
                }
                if let Some((_, tk)) = mods::OWN_KEYS.iter().find(|(own, _)| own == k) {
                    notes.push(self.tf("keysTaken", &[k, &self.t(tk)]));
                }
            }
            if !notes.is_empty() {
                y += self.look.para(ui, x + 12.0, y - 2.0, w - 24.0, &notes.join("  "), look::regular(11.5), c("#ffd166")) + 2.0;
            }
        }
        ui.painter().text(pos2(x, y + 2.0), Align2::LEFT_TOP, self.tf("keysFile", &[&t.mods.join("hotkeys.toml").display().to_string()]), look::regular(11.0), fade(c(look::FG), 0.55));
        if let Some((n, action, key)) = save {
            if self.shot_mode() {
                return;
            }
            // (Nothing is written where nothing changed.)
            let now = &self.mods.hot;
            let same = match (&action, &key) {
                (Some(a), _) => now.slots.get(&n).cloned().unwrap_or_default() == *a,
                (_, Some(k)) => mods::key_name(k).map(|k| k == mods::key_of(now, n)).unwrap_or(false),
                _ => true,
            };
            if !same {
                let why = mods::set_hotkey(&t.mods, n, action.as_deref(), key.as_deref());
                match why {
                    "" => self.mods_say(self.t("modsRes_keySaved"), true),
                    "keyBad" => self.mods_say(self.tf("modsRes_keyBad", &[key.as_deref().unwrap_or("")]), false),
                    w => self.mods_say(self.tf("modsRes_failed", &[w]), false),
                }
            }
            self.mods_hot_reload();
        }
    }

    // ---- The questions ----
    pub fn mods_ask_card(&mut self, ui: &mut Ui, r: Rect) {
        let Some(t) = self.mods_target() else {
            self.mods.ask = None;
            return;
        };
        let (title, text, yes, only_ok) = match self.mods.ask.as_ref() {
            Some(ModAsk::Confirm(m)) => {
                let sha = m.sha256.chars().take(12).collect::<String>();
                (self.tf("askModConfirmTitle", &[&m.id]), self.tf("askModConfirm", &[&m.id, "\n", &sha, &t.mods.join("legacy-confirmed.toml").display().to_string()]), self.t("askModConfirmYes"), false)
            }
            Some(ModAsk::Release(m)) => {
                let why = mods::quarantine_reason(&t.mods, &m.id);
                let said = if why.is_empty() { String::new() } else { self.tf("modQuarantineReason", &[&why]) };
                (self.tf("askModReleaseTitle", &[&m.name()]), self.tf("askModRelease", &[&m.name(), "\n", &said, &t.mods.join("quarantine.toml").display().to_string()]), self.t("askModReleaseYes"), false)
            }
            Some(ModAsk::VisfInstall) => {
                let installed = visf::read_record(&t.mods).is_some();
                let title = if installed { self.tf("askVisfUpdateTitle", &[visf::TAG]) } else { self.t("askVisfTitle") };
                let packs = visf::data_dir(&t.mods).join("intimacy").join("packs");
                let text = self.tf(
                    "askVisf",
                    &["\n", visf::AUTHOR, visf::LICENCE, visf::PAGE, visf::ZIP.name, &format!("{:.1}", visf::ZIP.size as f64 / 1048576.0), visf::TAG, &t.mods.join(visf::DLL.name).display().to_string(), &format!("{}/", packs.display())],
                );
                (title, text, self.t("askVisfYes"), false)
            }
            Some(ModAsk::VisfRemove) => (self.t("askVisfRemoveTitle"), self.tf("askVisfRemove", &["\n", &visf::remove_list(&t.mods).join("\n")]), self.t("askVisfRemoveYes"), false),
            Some(ModAsk::Install(plan, direct)) => {
                let body = self.mods_plan_text(plan, &t);
                let any = plan.items.iter().any(|i| i.accepted);
                let mut tail = if any { self.t("modPlanTail") } else { self.t("modPlanNothing") };
                if *direct {
                    tail = format!("{}\n\n{}", self.t("modsDirect"), tail);
                }
                let head = if any { self.t("askInstallModTitle") } else { self.t("askInstallModNone") };
                (head, self.tf("askInstallMod", &[&plan.source.display().to_string(), "\n", &body, &tail]), if any { self.t("askInstallModYes") } else { self.t("modsOk") }, !any)
            }
            None => return,
        };
        let p = ui.painter().clone();
        p.rect_filled(r, egui::CornerRadius::ZERO, Color32::from_black_alpha(150));
        let text_h = p.layout(text.clone(), look::regular(12.5), Color32::WHITE, 692.0).size().y;
        let card = Rect::from_center_size(r.center(), vec2(740.0, (text_h + 130.0).clamp(220.0, 820.0)));
        self.look.card(ui, card);
        p.rect_filled(card, egui::CornerRadius::same(14), c("#1b1224"));
        p.rect_stroke(card, egui::CornerRadius::same(14), egui::Stroke::new(1.0, c("#fd8ab4")), egui::StrokeKind::Inside);
        p.text(card.min + vec2(24.0, 20.0), Align2::LEFT_TOP, &title, look::semibold(17.0), c(look::FG));
        self.look.para(ui, card.left() + 24.0, card.top() + 56.0, 692.0, &text, look::regular(12.5), fade(c(look::FG), 0.85));
        let no = self.t("askNo");
        let wy = self.look.quiet_width(ui, &yes).max(90.0);
        let wn = self.look.quiet_width(ui, &no).max(90.0);
        let yr = Rect::from_min_size(pos2(card.right() - 24.0 - wy - if only_ok { 0.0 } else { wn + 8.0 }, card.bottom() - 52.0), vec2(wy, 32.0));
        let resp = ui.interact(yr, ui.id().with("mods-yes"), egui::Sense::click());
        self.look.glow_rect(ui, yr, 9.0, if resp.hovered() { 0.88 } else { 1.0 });
        p.text(yr.center(), Align2::CENTER_CENTER, &yes, look::semibold(12.5), Color32::WHITE);
        let yes_click = resp.clicked();
        let no_click = if only_ok {
            false
        } else {
            let nr = Rect::from_min_size(pos2(card.right() - 24.0 - wn, card.bottom() - 52.0), vec2(wn, 32.0));
            self.look.quiet(ui, nr, "mods-no", &no, true).clicked()
        };
        if yes_click || no_click {
            if let Some(ask) = self.mods.ask.take() {
                let go = yes_click && !only_ok;
                self.mods_answer(ask, go);
            }
        }
    }

    /// What an install is to do, as the question's words.
    pub fn mods_plan_text(&self, plan: &Plan, t: &Target) -> String {
        let mut lines: Vec<String> = Vec::new();
        let off = t.mods.join(".disabled");
        for item in &plan.items {
            if item.legacy {
                if item.accepted {
                    lines.push(self.tf("modPlanLegacy", &[&item.name, &item.target.display().to_string()]));
                    for r in &item.replaces {
                        let leaf = r.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
                        lines.push(self.tf("modPlanReplaceFile", &[&r.display().to_string(), &off.join(leaf).display().to_string()]));
                    }
                } else {
                    lines.push(self.tf("modPlanRefused", &[&item.name]));
                    lines.push(format!("  {}", self.tf("modInstallWhy_name", &[&item.name])));
                }
                continue;
            }
            let problem_text = |p: &mods::Problem| {
                let k = key_of("modProb", &p.code);
                if self.known(&k) {
                    self.t(&k)
                } else {
                    p.message.clone()
                }
            };
            if item.accepted {
                let sk = key_of("modState", &item.state);
                let state = if self.known(&sk) { self.t(&sk) } else { item.state.clone() };
                lines.push(self.tf("modPlanSdk", &[&item.name, &item.version, &state]));
                lines.push(self.tf("modPlanTo", &[&item.target.display().to_string(), &item.files.to_string(), &format!("{:.1}", item.bytes as f64 / 1048576.0)]));
                for r in &item.replaces {
                    let leaf = r.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
                    lines.push(self.tf("modPlanReplace", &[&r.display().to_string(), &off.join(format!("{}.replaced-…", leaf)).display().to_string()]));
                }
                for p in item.problems.iter().filter(|p| p.severity != "error") {
                    lines.push(format!("  · {}", problem_text(p)));
                }
            } else {
                lines.push(self.tf("modPlanRefused", &[&item.name]));
                for p in item.problems.iter().filter(|p| p.severity == "error") {
                    lines.push(format!("  · {}", problem_text(p)));
                }
                if !mods::valid_id(&item.id) {
                    lines.push(format!("  · {}", self.t("modInstallWhy_id")));
                }
            }
        }
        lines.join("\n")
    }
}
