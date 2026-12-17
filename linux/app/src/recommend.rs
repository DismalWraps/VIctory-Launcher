// Palmline's recommended settings on the PC check (the Windows launcher's launcher-pc.ps1, the
// same way). Palmline proposes the settings that players with the same kind of hardware report as
// working best (its docs/recommended-settings.md): `palmline.exe recommend [<game exe>]` prints
// each line with what is set now, what it proposes and why, and changes nothing; `recommend
// --apply` writes those lines into settings.ini and the menu's file beside it. It is asked through
// victory-proton (`--ask-recommend`), with the start's own arguments, so it reads and writes the
// very settings file the game is started with; the window's one button adds `-- --apply`.
// Nothing is written without that click.
//
// Palmline has no machine-readable form of it: its printed lines are read by their shape, not by
// the words between them (the reasons and the advice are in the language asked for):
//   this PC        <card, memory, ...>          settings       <path> | not found (...); ...
//   Recommended (now -> recommended):  or  Nothing to change: ...
//     <key> : <now> -> <proposed>
//         <reason>
//         [<source>]
//   <heading of the advice>
//     - <advice>
//   <n> written to <path> and the menu's file beside it. ...      (with --apply)
// The program's log lines (a time at the start of the line) and the layer's own are passed over;
// an answer with none of these lines is said not to be readable.
// GPL-3.0-or-later.

use crate::app::{App, Msg};
use crate::look::{self, c, fade};
use crate::store::Config;
use eframe::egui::{self, pos2, vec2, Rect, Ui};
use std::time::Duration;

/// One line Palmline proposes.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Line {
    /// Its key in settings.ini or the menu's file (`upscaler_mode`, `console`).
    pub key: String,
    pub from: String,
    pub to: String,
    pub why: String,
    pub source: String,
}

/// What Palmline answered.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Answer {
    /// "NVIDIA GeForce RTX 4070, 12 GB · 32 GB RAM · ...".
    pub hardware: String,
    /// The settings file it read (empty where it found none: then `found` is false).
    pub settings: String,
    pub found: bool,
    pub lines: Vec<Line>,
    pub advice_head: String,
    pub advice: Vec<String>,
    /// Whether any of its lines was there to read.
    pub read: bool,
    /// With --apply: how many lines were written, and where.
    pub written: Option<(u32, String)>,
    /// What went wrong, as it says it ("Error: ...").
    pub error: String,
}

/// Palmline's printed answer, read by the shape of its lines.
pub fn read(text: &str) -> Answer {
    let mut a = Answer::default();
    let mut last: Option<usize> = None;
    let mut head = String::new();
    for l in text.lines() {
        let l = l.trim_end_matches('\r');
        // (Not Palmline's answer: the layer's lines, and the program's log lines, which begin
        // with a time: "2026-12-17T20:31:54.96Z  INFO ...".)
        if l.starts_with("[victory-proton]") || is_log_line(l) {
            continue;
        }
        if let Some(e) = l.strip_prefix("Error:") {
            a.error = e.trim().to_string();
            continue;
        }
        if let Some(v) = field(l, "this PC") {
            a.hardware = v;
            a.read = true;
            last = None;
            continue;
        }
        if let Some(v) = field(l, "settings") {
            a.read = true;
            last = None;
            if v.starts_with("not found") {
                a.found = false;
            } else {
                a.found = true;
                a.settings = v;
            }
            continue;
        }
        if let Some(rest) = l.strip_prefix("  - ") {
            if a.advice.is_empty() {
                a.advice_head = head.clone();
            }
            a.advice.push(rest.trim().to_string());
            last = None;
            continue;
        }
        if let Some(line) = change(l) {
            a.lines.push(line);
            last = Some(a.lines.len() - 1);
            continue;
        }
        if l.starts_with("    ") && !l.trim().is_empty() {
            if let Some(i) = last {
                let t = l.trim();
                let x = &mut a.lines[i];
                if t.starts_with('[') && t.ends_with(']') {
                    x.source = t[1..t.len() - 1].to_string();
                } else if t.starts_with('(') && t.ends_with(')') {
                    // (Palmline's word on its own start scripts: not the launcher's way.)
                } else if x.why.is_empty() {
                    x.why = t.to_string();
                } else {
                    x.why.push(' ');
                    x.why.push_str(t);
                }
                continue;
            }
        }
        if let Some((n, rest)) = l.split_once(" written to ") {
            if let Ok(n) = n.trim().parse::<u32>() {
                let to = rest.split(" and the menu").next().unwrap_or(rest).trim().to_string();
                a.written = Some((n, to));
                a.read = true;
                continue;
            }
        }
        if l.starts_with("Recommended (") || l.starts_with("Nothing to change") {
            a.read = true;
            last = None;
            continue;
        }
        // (Another line at the left edge: a fact of the head (a name, two spaces, its value),
        // the closing note, or the heading of the advice that follows.)
        if !l.is_empty() && !l.starts_with(' ') {
            last = None;
            if !is_fact(l) && !l.starts_with("Nothing was changed") {
                head = l.trim().to_string();
            }
        }
    }
    a
}

/// A log line of the program's: it begins with a date and a time ("2026-12-17T...").
fn is_log_line(l: &str) -> bool {
    let b = l.as_bytes();
    b.len() > 11 && b[..4].iter().all(u8::is_ascii_digit) && b[4] == b'-' && b[7] == b'-' && b[10] == b'T'
}
/// "<name>  <value>" at the left edge: one or two words, then two spaces or more.
fn is_fact(l: &str) -> bool {
    let Some(i) = l.find("  ") else { return false };
    let name = &l[..i];
    !name.is_empty() && name.split(' ').count() <= 2 && !l[i..].trim().is_empty()
}
/// The value of the head's fact `name` ("settings       <path>").
fn field(l: &str, name: &str) -> Option<String> {
    let rest = l.strip_prefix(name)?;
    (rest.starts_with("  ")).then(|| rest.trim().to_string()).filter(|v| !v.is_empty())
}
/// "  <key> : <now> -> <proposed>".
fn change(l: &str) -> Option<Line> {
    let rest = l.strip_prefix("  ")?;
    let (key, rest) = rest.split_once(" : ")?;
    if key.is_empty() || !key.chars().all(|ch| ch.is_ascii_alphanumeric() || ch == '_' || ch == '.') {
        return None;
    }
    let (from, to) = rest.split_once(" -> ")?;
    Some(Line { key: key.to_string(), from: from.trim().to_string(), to: to.trim().to_string(), ..Default::default() })
}

/// What following a line comes to in the launcher's settings: what PLAY then shows differently
/// (its words), or why the launcher cannot follow.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Take {
    pub key: String,
    pub also: Vec<String>,
    pub why: String,
}

/// What of the launcher's settings a line can change, to see whether it did.
fn shown(c: &Config) -> [String; 9] {
    [c.profile.clone(), c.output.clone(), c.render_scale.clone(), c.upscaler.clone(), c.host_upscaler.clone(), c.dlss.clone(), c.frame_gen.clone(), c.stream_budget.clone(), c.card_budget.clone()]
}

/// One line taken into the launcher's settings `c`, so that a start passes what Palmline wrote and
/// not its own (a variable or option a start passes goes before settings.ini). By the variables a
/// start passes them by, as what Palmline's F1 menu changed is taken back (plan::take_switch);
/// the budgets as the options the window passes, where the program has them (`budgets`). Back:
/// what PLAY then shows differently, and whether the line needs one of Palmline's upscalers to
/// take effect (the mode and frame generation). A line the launcher passes nothing for changes
/// nothing.
pub fn follow(c: &mut Config, l: &Line, lang: &str, screen: &str, budgets: (bool, bool)) -> (Vec<String>, bool) {
    let mut also = Vec::new();
    let to = l.to.trim();
    let value = if to == "default" { None } else { Some(to) };
    let var = match l.key.as_str() {
        "console" => "PALMLINE_CONSOLE",
        "resolution" => "PALMLINE_RESOLUTION",
        "upscaler_mode" => "PALMLINE_UPSCALER_SCALE",
        "frame_generation" => "PALMLINE_FRAME_GENERATION",
        _ => "",
    };
    if !var.is_empty() {
        let before = shown(c);
        if let Ok(Some(what)) = crate::plan::take_switch(c, var, value, lang, screen, &[]) {
            if shown(c) != before {
                also.push(what);
            }
        }
    }
    let de = lang == "de";
    let budget = match l.key.as_str() {
        "stream_budget" if budgets.0 => Some((&mut c.stream_budget, if de { "Streaming-Budget" } else { "stream budget" })),
        "card_budget" if budgets.1 => Some((&mut c.card_budget, if de { "VRAM-Grenze" } else { "VRAM limit" })),
        _ => None,
    };
    if let Some((b, name)) = budget {
        let v = match value {
            None => String::new(),
            Some(n) if !n.is_empty() && n.chars().all(|ch| ch.is_ascii_digit()) => n.to_string(),
            Some(_) => b.clone(),
        };
        if *b != v {
            also.push(format!("{} {}", name, if v.is_empty() { if de { "Standard" } else { "default" } } else { v.as_str() }));
            *b = v;
        }
    }
    let needs = match l.key.as_str() {
        "upscaler_mode" => value.is_some(),
        "frame_generation" => value.is_some() && to != "off",
        _ => false,
    };
    (also, needs)
}

/// Where the card stands.
#[derive(Clone, Debug, Default, PartialEq)]
pub enum State {
    /// Not a runtime of Palmline's: no part of the card.
    #[default]
    None,
    /// No palmline.exe chosen (the Palmline Launcher).
    Missing,
    /// Its --help does not name `recommend`.
    Old,
    /// It said nothing to --help.
    NoHelp,
    Asking,
    Writing,
    Failed(String),
    Done(Answer),
}

#[derive(Default)]
pub struct RecView {
    pub state: State,
    /// What the answer depends on (the program, the game, the data folder, the language).
    pub key: String,
    pub busy: bool,
    pub again: bool,
    /// The last proposal read: what --apply writes.
    pub last: Answer,
}

impl App {
    /// What the answer depends on.
    fn rec_key(&self) -> String {
        let Some(p) = &self.prog else { return String::new() };
        let args = self.start_args();
        let data = args.iter().position(|a| a == "--data").and_then(|i| args.get(i + 1)).cloned().unwrap_or_default();
        format!("{}|{}|{}|{}|{}", p.file.display(), crate::plan::program_at(&p.file), self.cfg.exe.trim(), data, self.lang)
    }
    /// Before the card is drawn: whether Palmline is asked, and asked anew where what it depends on
    /// changed. Never for a picture (--shot): no program runs then.
    pub fn rec_step(&mut self) {
        let palmline = crate::store::palmline_edition() || self.prog.as_ref().map(|p| p.palmline || p.kin == "PALMLINE").unwrap_or(false);
        let Some(p) = self.prog.clone() else {
            self.rec.state = if palmline { State::Missing } else { State::None };
            return;
        };
        if self.shot_mode() {
            return;
        }
        let file = p.file.display().to_string();
        let help = self.help().cloned();
        let knows = match &help {
            Some(h) => h.recommend,
            None => None,
        };
        match knows {
            Some(true) => {}
            Some(false) => {
                self.rec.state = if palmline { State::Old } else { State::None };
                return;
            }
            None => {
                // (Its --help not read yet, or read by a launcher that did not look for this.)
                if self.help_failed.contains(&file) {
                    self.rec.state = if palmline { State::NoHelp } else { State::None };
                } else {
                    if palmline || !p.kin.is_empty() {
                        self.rec.state = State::Asking;
                    }
                    self.ask_help();
                }
                return;
            }
        }
        let key = self.rec_key();
        if self.rec.busy {
            if key != self.rec.key {
                self.rec.again = true;
            }
            return;
        }
        if key != self.rec.key || matches!(self.rec.state, State::None | State::Old | State::NoHelp | State::Missing) {
            self.ask_recommend(false);
        }
    }
    /// Palmline asked (with `apply`: told to write), beside the window.
    pub fn ask_recommend(&mut self, apply: bool) {
        if self.rec.busy || self.prog.is_none() || self.session.is_some() {
            return;
        }
        let key = self.rec_key();
        self.rec.key = key.clone();
        self.rec.busy = true;
        self.rec.again = false;
        self.rec.state = if apply { State::Writing } else { State::Asking };
        let mut args = self.start_args();
        if let Some(i) = args.iter().position(|a| a == "--") {
            args.truncate(i);
        }
        args.push("--ask-recommend".into());
        if apply {
            args.push("--".into());
            args.push("--apply".into());
        }
        let tx = self.tx.clone();
        std::thread::spawn(move || {
            let lines = crate::session::run_for(&args, Duration::from_secs(120));
            let _ = tx.send(Msg::Recommend(key, apply, lines));
        });
    }
    /// What came of it.
    pub fn recommend_event(&mut self, key: String, apply: bool, lines: Vec<String>) {
        self.rec.busy = false;
        let a = read(&lines.join("\n"));
        if apply {
            match &a.written {
                Some((n, to)) => {
                    let done: Vec<String> = self.rec.last.lines.iter().map(|l| format!("{} {}", self.rec_label(&l.key), self.rec_value(&l.to))).collect();
                    let line = self.tf("recApplied", &[&n.to_string(), to]);
                    self.say(&line);
                    // (What the launcher's own start passes of it follows: PLAY's choices are set to
                    // the lines written, so that the next start passes them and not its own.)
                    let lines = self.rec.last.lines.clone();
                    let (cfg, plan) = self.rec_plan(&lines);
                    let also: Vec<String> = plan.iter().flat_map(|t| t.also.clone()).collect();
                    let mut said = format!("Palmline: {}", done.join(", "));
                    if !also.is_empty() {
                        self.cfg = cfg;
                        self.cfg.fix_light();
                        self.save_cfg();
                        let line = self.tf("recAlso", &[&also.join(", ")]);
                        self.say(&line);
                        said = format!("{} · {}", said, self.tf("recPlayTab", &[&also.join(", ")]));
                    }
                    self.add_history("pc", "hPcApplied", vec![said]);
                }
                None => {
                    let why = if !a.error.is_empty() { a.error.clone() } else { self.t("recUnread") };
                    let line = self.tf("recApplyFailed", &[&why]);
                    self.say(&line);
                }
            }
            // (What is set now, asked anew.)
            self.rec.state = State::Asking;
            self.ask_recommend(false);
            return;
        }
        if key != self.rec.key {
            return;
        }
        if !a.read {
            let why = if !a.error.is_empty() { a.error.clone() } else if lines.is_empty() { self.t("recNoAnswer") } else { self.t("recUnread") };
            self.rec.state = State::Failed(why);
        } else {
            self.rec.last = a.clone();
            self.rec.state = State::Done(a);
        }
        if self.rec.again {
            self.ask_recommend(false);
        }
    }
    /// A key of Palmline's by its name in the window's words, else as it is.
    fn rec_label(&self, key: &str) -> String {
        let k = format!("recKey_{}", key);
        if pair(&k).is_some() {
            self.t(&k)
        } else {
            key.to_string()
        }
    }
    /// A value as the card shows it.
    fn rec_value(&self, v: &str) -> String {
        match v {
            "default" => self.t("recDefault"),
            "series-s" => "Xbox Series S".into(),
            "series-x" => "Xbox Series X".into(),
            _ => match v.split_once('x') {
                Some((w, h)) if !w.is_empty() && w.chars().all(|c| c.is_ascii_digit()) && !h.is_empty() && h.chars().all(|c| c.is_ascii_digit()) => format!("{}×{}", w, h),
                _ => v.to_string(),
            },
        }
    }
    /// The fork's own start options that set what line `key` proposes, as typed ('' none): a switch
    /// (NAME=value) or an option of its command among the arguments typed. These come after
    /// everything the launcher sets, so it cannot follow.
    fn rec_typed(&self, key: &str, kin: &str) -> String {
        let f = self.fork().cloned().unwrap_or_default();
        let sw = crate::plan::own_switches(&f.switches);
        let find = |n: &str| sw.iter().find(|(k, _)| k == n).cloned();
        let var = match key {
            "resolution" => "RESOLUTION",
            "upscaler_mode" => "UPSCALER_SCALE",
            "frame_generation" => "FRAME_GENERATION",
            "texture_detail" => "TEXTURE_DETAIL",
            _ => "",
        };
        if !var.is_empty() {
            if let Some((k, v)) = find(&format!("{}_{}", kin, var)) {
                return format!("{} = {}", k, v);
            }
        }
        // (The upscaler typed off: the mode and frame generation need one.)
        if key == "upscaler_mode" || key == "frame_generation" {
            if let Some((k, v)) = find(&format!("{}_UPSCALER", kin)) {
                if matches!(v.trim().to_ascii_lowercase().as_str(), "" | "off" | "0") {
                    return format!("{} = {}", k, v);
                }
            }
        }
        let flag = match key {
            "stream_budget" => "--stream-budget",
            "card_budget" => "--card-budget",
            _ => return String::new(),
        };
        let a = crate::plan::split_args(&f.args);
        let with = format!("{}=", flag);
        for (i, w) in a.iter().enumerate() {
            if w == flag {
                return format!("{} {}", flag, a.get(i + 1).map(String::as_str).unwrap_or("")).trim().to_string();
            }
            if w.starts_with(&with) {
                return w.clone();
            }
        }
        String::new()
    }
    /// What following Palmline's lines comes to in the launcher's settings (the Windows launcher's
    /// Get-RecPlan): the settings as they would be (nothing is set here), and by line what PLAY then
    /// shows differently or why the launcher cannot follow. The console first: the output size is
    /// measured by it. The mode and frame generation need one of Palmline's upscalers: where none
    /// is chosen or the one chosen cannot run here, the first that can, by the card's maker (DLSS on
    /// NVIDIA, XeSS on Intel, else FSR).
    pub fn rec_plan(&self, lines: &[Line]) -> (Config, Vec<Take>) {
        let mut c = self.cfg.clone();
        let mut out: Vec<Take> = Vec::new();
        let Some(p) = self.prog.clone() else { return (c, out) };
        let kin = if p.kin.is_empty() { "PALMLINE".to_string() } else { p.kin.clone() };
        let follows = p.palmline || kin == "PALMLINE";
        let mut needs: Option<usize> = None;
        for l in lines.iter().filter(|l| l.key == "console").chain(lines.iter().filter(|l| l.key != "console")) {
            let mut t = Take { key: l.key.clone(), ..Default::default() };
            let typed = self.rec_typed(&l.key, &kin);
            if !typed.is_empty() {
                t.why = self.tf("recTyped", &[&typed]);
            } else if follows {
                let (also, need) = follow(&mut c, l, &self.lang, &self.screen, (p.stream_budget, p.card_budget));
                t.also = also;
                if need && needs.is_none() {
                    needs = Some(out.len());
                }
            }
            out.push(t);
        }
        if let Some(i) = needs {
            let h = self.host();
            let runs = |c: &Config| crate::plan::host_switches(c, &h).0.iter().any(|(k, v)| k == "PALMLINE_UPSCALER" && v != "off");
            if !runs(&c) {
                let order: &[&str] = match h.kind.as_str() {
                    "nvidia" => &["dlss", "fsr", "dittosr", "xess"],
                    "intel" => &["xess", "fsr", "dittosr"],
                    _ => &["fsr", "dittosr", "xess"],
                };
                let pick = order.iter().find(|u| {
                    let mut t = c.clone();
                    t.host_upscaler = u.to_string();
                    runs(&t)
                });
                match pick {
                    Some(u) => {
                        crate::plan::pick_scaler(&mut c, u);
                        let name = if self.lang == "de" { "Hochskalierer" } else { "upscaler" };
                        let label = match *u {
                            "dlss" => "DLSS",
                            "fsr" => "FSR",
                            "dittosr" => "DittoSR",
                            _ => "XeSS",
                        };
                        out[i].also.insert(0, format!("{} {}", name, label));
                    }
                    None => {
                        let exe = p.file.file_name().map(|n| n.to_string_lossy().to_string()).unwrap_or_default();
                        out[i].why = self.tf("recNoUpscaler", &[&exe]);
                    }
                }
            }
        }
        (c, out)
    }
    /// The card's part: Palmline's lines, each with why and its source, what the launcher's start
    /// does to it, the advice, the file, and the one button. From `y`, at most `room` high; the
    /// height taken.
    pub fn recommend_part(&mut self, ui: &mut Ui, x: f32, y: f32, w: f32, room: f32) -> f32 {
        let top = y;
        let mut y = y;
        y += self.look.head(ui, x, y, &self.t("recHeadCaps"));
        y += self.look.para(ui, x, y, w, &self.t("recHead"), look::semibold(14.0), c("#ffb27a")) + 6.0;
        let yellow = c("#ffd166");
        let mut rows: Vec<(String, egui::FontId, egui::Color32, f32)> = Vec::new();
        let mut can = false;
        let program = self.prog.as_ref().map(|p| p.file.display().to_string()).unwrap_or_default();
        match self.rec.state.clone() {
            State::None => return 0.0,
            State::Missing => rows.push((self.t("recMissing"), look::regular(12.0), yellow, 6.0)),
            State::Old => rows.push((self.tf("recOld", &[&program]), look::regular(12.0), yellow, 6.0)),
            State::NoHelp => rows.push((self.tf("recNoHelp", &[&program]), look::regular(12.0), yellow, 6.0)),
            State::Failed(why) => rows.push((self.tf("recFailed", &[&why]), look::regular(12.0), yellow, 6.0)),
            State::Asking => rows.push((self.t("recAsking"), look::regular(12.0), fade(c(look::FG), 0.8), 6.0)),
            State::Writing => rows.push((self.t("recWriting"), look::regular(12.0), fade(c(look::FG), 0.8), 6.0)),
            State::Done(a) => {
                if !a.hardware.is_empty() {
                    rows.push((self.tf("recSees", &[&a.hardware]), look::regular(11.0), fade(c(look::FG), 0.6), 8.0));
                }
                let (_, plan) = self.rec_plan(&a.lines);
                if a.lines.is_empty() {
                    rows.push((self.t("recNothing"), look::regular(12.5), c("#9df0c0"), 10.0));
                }
                for l in &a.lines {
                    // (The console as the launcher names it at its start: by the profile.)
                    let from = if l.key == "console" { if self.cfg.profile == "s" { "series-s".to_string() } else { "series-x".to_string() } } else { l.from.clone() };
                    rows.push((self.tf("recLine", &[&self.rec_label(&l.key), &self.rec_value(&from), &self.rec_value(&l.to)]), look::semibold(13.0), c(look::FG), 2.0));
                    if !l.why.is_empty() {
                        rows.push((l.why.clone(), look::regular(11.5), fade(c(look::FG), 0.85), 2.0));
                    }
                    // (What "Apply the recommendation" also sets on PLAY, and why the launcher cannot follow.)
                    if let Some(t) = plan.iter().find(|t| t.key == l.key) {
                        if !t.also.is_empty() {
                            rows.push((self.tf("recAlso", &[&t.also.join(", ")]), look::regular(11.5), c("#9df0c0"), 2.0));
                        }
                        if !t.why.is_empty() {
                            rows.push((t.why.clone(), look::regular(11.5), yellow, 2.0));
                        }
                    }
                    if !l.source.is_empty() {
                        rows.push((self.tf("recSource", &[&l.source]), look::regular(10.5), fade(c(look::FG), 0.5), 2.0));
                    }
                    if let Some(r) = rows.last_mut() {
                        r.3 = 10.0;
                    }
                }
                if !a.advice.is_empty() {
                    if !a.advice_head.is_empty() {
                        rows.push((a.advice_head.clone(), look::semibold(12.0), fade(c(look::FG), 0.95), 4.0));
                    }
                    for x in &a.advice {
                        rows.push((format!("•  {}", x), look::regular(11.5), fade(c(look::FG), 0.85), 4.0));
                    }
                    if let Some(r) = rows.last_mut() {
                        r.3 = 10.0;
                    }
                }
                if a.found {
                    rows.push((self.tf("recFile", &[&a.settings]), look::regular(10.5), fade(c(look::FG), 0.55), 4.0));
                } else {
                    rows.push((self.t("recNoFile"), look::regular(11.5), yellow, 6.0));
                }
                can = a.found && !a.lines.is_empty();
                if can {
                    rows.push((self.t("recOnClick"), look::regular(10.5), fade(c(look::FG), 0.55), 4.0));
                }
            }
        }
        // (The lines in a part that scrolls where they are more than the room; the button below.)
        let button = 44.0;
        let lr = Rect::from_min_max(pos2(x, y), pos2(x + w, top + room - button));
        let used = ui
            .scope_builder(egui::UiBuilder::new().max_rect(lr), |ui| {
                egui::ScrollArea::vertical().id_salt("pcrecommend").auto_shrink([false, true]).max_height(lr.height()).show(ui, |ui| {
                    ui.spacing_mut().item_spacing.y = 0.0;
                    for (text, font, col, below) in &rows {
                        ui.add(egui::Label::new(egui::RichText::new(text).font(font.clone()).color(*col)).wrap());
                        ui.add_space(*below);
                    }
                })
            })
            .response
            .rect
            .height();
        y += used.min(lr.height()) + 6.0;
        let t = self.t("pcApply");
        let bw = self.look.text_width(ui, &t, look::semicond_bold(19.0)) + 56.0;
        let enabled = can && !self.rec.busy && self.session.is_none();
        if self.look.go(ui, Rect::from_min_size(pos2(x, y), vec2(bw, 36.0)), "pcapply", &t, enabled).clicked() {
            self.ask_recommend(true);
            let line = self.t("recWriting");
            self.say(&line);
        }
        y += 36.0;
        y - top
    }
}

pub fn pair(key: &str) -> Option<(&'static str, &'static str)> {
    Some(match key {
        "recHeadCaps" => ("EMPFEHLUNG", "RECOMMENDATION"),
        "recHead" => ("Palmlines Vorschlag für diesen Rechner", "Palmline's proposal for this PC"),
        "pcApply" => ("Empfehlung übernehmen", "Apply the recommendation"),
        "recAsking" => ("Palmline wird nach seinem Vorschlag gefragt …", "Palmline is asked for its proposal …"),
        "recWriting" => ("Palmline schreibt die Empfehlung …", "Palmline writes the recommendation …"),
        "recMissing" => ("Es wurde keine palmline.exe gefunden, also gibt es hier keinen Vorschlag von Palmline. Angeboten wird nichts.", "No palmline.exe was found, so there is no proposal of Palmline's here. Nothing is offered."),
        "recOld" => ("Die verwendete palmline.exe ({0}) ist zu alt für die empfohlenen Einstellungen: Sie kennt „recommend“ noch nicht. Ein neueres Palmline hat sie. Angeboten wird nichts.", "The palmline.exe in use ({0}) is too old for the recommended settings: it does not know \"recommend\" yet. A newer Palmline has them. Nothing is offered."),
        "recNoHelp" => ("Die verwendete palmline.exe ({0}) hat nicht gesagt, welche Befehle sie kennt. Angeboten wird nichts.", "The palmline.exe in use ({0}) did not say which commands it knows. Nothing is offered."),
        "recFailed" => ("Palmlines Vorschlag ließ sich nicht lesen: {0}. Angeboten wird nichts.", "Palmline's proposal could not be read: {0}. Nothing is offered."),
        "recUnread" => ("in seiner Antwort stand keine der erwarteten Zeilen", "its answer had none of the lines expected"),
        "recNoAnswer" => ("keine Antwort über den Läufer", "no answer through the runner"),
        "recSees" => ("Palmline sieht: {0}", "Palmline sees: {0}"),
        "recFile" => ("Einstellungsdatei: {0}", "Settings file: {0}"),
        "recNoFile" => ("Palmline hat keine Einstellungsdatei des Spiels gefunden: im Tab SPIELEN das Spiel wählen. Der Vorschlag ist gegen eine neue Installation gerechnet; geschrieben werden kann noch nichts.", "Palmline found no settings file of the game: choose the game on the PLAY tab. The proposal is reckoned against a new install; nothing can be written yet."),
        "recNothing" => ("Nichts zu ändern: Die Einstellungen entsprechen schon der Empfehlung für diesen Rechner.", "Nothing to change: the settings match the recommendation for this PC already."),
        "recLine" => ("{0}: {1} → {2}", "{0}: {1} → {2}"),
        "recDefault" => ("Standard", "default"),
        "recSource" => ("Quelle: {0}", "Source: {0}"),
        "recAlso" => ("„Empfehlung übernehmen“ stellt das auch im Tab SPIELEN ein, damit der Start es mitgibt: {0}.", "\"Apply the recommendation\" also sets this on the PLAY tab, so that the start passes it: {0}."),
        "recTyped" => ("{0} steht in den eigenen Startoptionen des Forks und geht vor: Die Zeile wird geschrieben, wirkt aber erst, wenn diese Option dort geändert oder entfernt ist.", "{0} is among the fork's own start options and goes first: the line is written, but takes effect only once that option is changed or taken out there."),
        "recNoUpscaler" => ("Modus und Frame Generation brauchen einen Hochskalierer, und keiner von {0} kann auf diesem PC laufen (seine Dateien fehlen, oder die Karte hat keinen): Die Zeile wird geschrieben, wirkt aber erst, wenn einer laufen kann.", "The mode and frame generation need an upscaler, and none of {0}'s can run on this PC (its files are missing, or the card has none): the line is written, but takes effect only once one can."),
        "recPlayTab" => ("Tab SPIELEN: {0}", "PLAY tab: {0}"),
        "recOnClick" => ("Geschrieben wird nur mit dem Klick auf „Empfehlung übernehmen“ (palmline recommend --apply), in die Einstellungsdatei, mit der der Launcher das Spiel startet.", "Written only with the click on \"Apply the recommendation\" (palmline recommend --apply), into the settings file the launcher starts the game with."),
        "recApplied" => ("Palmlines Empfehlung geschrieben: {0} Zeile(n) in {1}.", "Palmline's recommendation written: {0} line(s) in {1}."),
        "recApplyFailed" => ("! Empfehlung nicht geschrieben: {0}", "! Recommendation not written: {0}"),
        "hPcApplied" => ("Empfehlung des PC-Checks übernommen: {0}", "The PC check's recommendation applied: {0}"),
        "recKey_console" => ("Konsole", "Console"),
        "recKey_resolution" => ("Ausgabegröße", "Output size"),
        "recKey_upscaler_mode" => ("Modus des Hochskalierers", "Upscaler mode"),
        "recKey_texture_detail" => ("Texturdetails", "Texture detail"),
        "recKey_frame_generation" => ("Frame Generation", "Frame generation"),
        "recKey_stream_budget" => ("Streaming-Budget", "Stream budget"),
        "recKey_card_budget" => ("VRAM-Grenze", "VRAM limit"),
        "recKey_global_illumination_quality" => ("Globale Beleuchtung", "Global illumination"),
        _ => return None,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    // (As palmline.exe 2026.12.20 printed it for an RTX 5090, with its log lines in between, as
    // they come through the layer's file.)
    const DONE: &str = "nvidia         effective application: profile \"Palmline (shader heap)\", shader heap not set (the driver's 512 MiB)
2026-12-17T20:31:54.962989Z  INFO palmline_gpu::host::adapter: host device: cards seen: 1
this PC        NVIDIA GeForce RTX 5090, 31 GB · 96 GB RAM · 16 threads · Windows 11 · 5120x1440 240 Hz
cpu            AMD Ryzen 7 9800X3D 8-Core Processor
class          Rtx50, Gb16
settings       Z:\\home\\someone\\.local\\share\\palmline-launcher\\data\\7952987A\\settings.ini

Recommended (now -> recommended):
  upscaler_mode : default -> quality
      The mode barely changes the frame rate (the processor is the limit), and this card has the memory for the sharper picture.
      [settings-by-spec: 8 reports (RTX 3080, 4070 family, 4090, RX 6700/6700 XT); 4 reports that the mode does not change the frame rate]
  frame_generation : default -> 2x
      The game runs at about 25 to 30 frames a second on any card; built-in frame generation shows 50 to 60.
      [settings-by-spec: 6 reports]

Nothing was changed. `palmline recommend --apply` writes these lines; F1 has the same under \"Recommend settings for my PC\".
";

    #[test]
    fn reads_the_proposal() {
        let a = read(DONE);
        assert!(a.read && a.found);
        assert!(a.hardware.starts_with("NVIDIA GeForce RTX 5090, 31 GB"));
        assert!(a.settings.ends_with("7952987A\\settings.ini"));
        assert_eq!(a.lines.len(), 2);
        assert_eq!((a.lines[0].key.as_str(), a.lines[0].from.as_str(), a.lines[0].to.as_str()), ("upscaler_mode", "default", "quality"));
        assert!(a.lines[0].why.starts_with("The mode barely"));
        assert!(a.lines[0].source.starts_with("settings-by-spec: 8 reports"));
        assert_eq!(a.lines[1].to, "2x");
        assert!(a.advice.is_empty() && a.written.is_none() && a.error.is_empty());
    }

    #[test]
    fn reads_advice_the_console_and_a_new_install() {
        let text = "this PC        AMD Radeon RX 6600, 8 GB · 16 GB RAM · 8 threads · Windows 11
class          Rdna2, Gb8
settings       not found (no title found: give the title's executable); shown against a new install

Recommended (now -> recommended):
  console : series-x -> series-s
      Series S rechnet ein kleineres Bild.
      [settings-by-spec: 10+ reports on 8 GB cards]
      (the series-s.cmd and series-x.cmd launchers name the console themselves: start series-s.cmd)
  stream_budget : 6000 -> default
      Nicht über den Anteil der Karte.

Nicht von palmline gesetzt, deine Entscheidung:
  - OptiScaler auf Radeon: bekannte Abstürze.
  - Mit 16 GB Arbeitsspeicher oder weniger: andere Programme schließen.
";
        let a = read(text);
        assert!(a.read && !a.found && a.settings.is_empty());
        assert_eq!(a.lines.len(), 2);
        assert_eq!(a.lines[0].key, "console");
        assert_eq!(a.lines[0].why, "Series S rechnet ein kleineres Bild.");
        assert_eq!(a.lines[1].from, "6000");
        assert_eq!(a.advice_head, "Nicht von palmline gesetzt, deine Entscheidung:");
        assert_eq!(a.advice.len(), 2);
    }

    #[test]
    fn reads_what_was_written_and_errors() {
        let a = read("[victory-proton] ⓘ asked\n2 written to Z:\\data\\7952987A\\settings.ini and the menu's file beside it. A variable or launcher option that sets the same thing still goes first.\n");
        assert_eq!(a.written, Some((2, "Z:\\data\\7952987A\\settings.ini".to_string())));
        let e = read("Error: no title found: give the title's executable\n");
        assert!(!e.read);
        assert_eq!(e.error, "no title found: give the title's executable");
        assert!(!read("Usage: palmline.exe <COMMAND>\n").read);
    }

    #[test]
    fn lines_followed_by_the_launcher() {
        let line = |key: &str, from: &str, to: &str| Line { key: key.into(), from: from.into(), to: to.into(), ..Default::default() };
        let mut c = Config { profile: "x4k".into(), stream_budget: "6000".into(), ..Default::default() };
        // (The console first; then the size is Series S's own, and nothing is passed for it.)
        let (also, needs) = follow(&mut c, &line("console", "series-x", "series-s"), "en", "", (true, true));
        assert_eq!((c.profile.as_str(), also.len(), needs), ("s", 1, false));
        let (also, _) = follow(&mut c, &line("resolution", "3840x2160", "1920x1080"), "en", "", (true, true));
        assert!(also.is_empty() && c.output.is_empty());
        let (also, needs) = follow(&mut c, &line("upscaler_mode", "default", "ultra quality"), "en", "", (true, true));
        assert_eq!((c.dlss.as_str(), also, needs), ("ultraquality", vec!["upscaler mode ultra quality".to_string()], true));
        let (_, needs) = follow(&mut c, &line("frame_generation", "default", "2x"), "en", "", (true, true));
        assert_eq!((c.frame_gen.as_str(), needs), ("2", true));
        let (also, needs) = follow(&mut c, &line("frame_generation", "2x", "off"), "de", "", (true, true));
        assert_eq!((c.frame_gen.as_str(), also.len(), needs), ("", 1, false));
        let (also, _) = follow(&mut c, &line("stream_budget", "6000", "default"), "de", "", (true, true));
        assert_eq!((c.stream_budget.as_str(), also), ("", vec!["Streaming-Budget Standard".to_string()]));
        // (A budget the program has no option for, and a line the launcher passes nothing for: unchanged.)
        let (also, _) = follow(&mut c, &line("card_budget", "default", "4096"), "en", "", (true, false));
        assert!(also.is_empty() && c.card_budget.is_empty());
        let before = c.clone();
        let (also, needs) = follow(&mut c, &line("texture_detail", "default", "1 level down"), "en", "", (true, true));
        assert!(also.is_empty() && !needs && shown(&c) == shown(&before));
        // (The same value again: nothing to say.)
        let (also, _) = follow(&mut c, &line("upscaler_mode", "default", "ultra quality"), "en", "", (true, true));
        assert!(also.is_empty());
        // (A size of its own and back to the console's.)
        c.profile = "x4k".into();
        follow(&mut c, &line("resolution", "default", "2560x1440"), "en", "", (true, true));
        assert_eq!(c.output, "2560x1440");
        follow(&mut c, &line("resolution", "2560x1440", "default"), "en", "", (true, true));
        assert_eq!(c.output, "");
    }

    #[test]
    fn every_text_in_both_languages() {
        for k in ["recHeadCaps", "recHead", "pcApply", "recAsking", "recWriting", "recMissing", "recOld", "recNoHelp", "recFailed", "recUnread", "recNoAnswer", "recSees", "recFile", "recNoFile", "recNothing", "recLine", "recDefault", "recSource", "recAlso", "recTyped", "recNoUpscaler", "recPlayTab", "recOnClick", "recApplied", "recApplyFailed", "hPcApplied"] {
            let (de, en) = pair(k).unwrap_or(("", ""));
            assert!(!de.is_empty() && !en.is_empty(), "{}", k);
        }
    }
}
