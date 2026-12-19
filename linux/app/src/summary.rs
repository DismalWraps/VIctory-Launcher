// A session's summary ("Last session"), as the Windows launcher shows it (launcher-history.ps1):
// a card over the window, of one session of the history, opened by the line of the fork's last
// session on PLAY and by a click on a session's row on HISTORY. Of what that session's entry keeps:
//   the fork and its build, when it ended, its length, its picture and mode and its save;
//   Real FPS        the median of all its readings; an entry that kept no median says its mean;
//   slow moments    the reading 9 of 10 readings are above (the tenth of the way up the sorted ones);
//   frames over 100 ms   as the runtime counted them, or what its percentiles prove ("at least");
//   ERROR lines and warnings of the runtime's own log;
//   behind each, the same figure of the session before with the same fork ("before");
//   a comparison of the two Real FPS, with a note where the one before ran with another picture
//   or mode, or another build;
//   and a table of the other builds played: of each other fork its last session with the same
//   picture and mode, else its last at all (marked as not like for like); of the same fork one row
//   for each other build it was played with.
// The readings are what the runtime says of its frame rate: the frames the title draws. Frame
// generation adds frames on the screen that are in none of them; nothing of it is counted here.
// No row for the open world against cutscenes and interiors: no runtime says in its lines which of
// them is on screen, so they cannot be told apart honestly.
//
// A session's entry (history.json, "histSession") keeps behind its first thirteen values nine
// more: 13 the slow moments, 14 the frames over 100 ms, 15 how they were counted ("count" or
// "least"), 16 the ERROR lines, 17 the warnings, 18 the build, 19 the picture key (what makes two
// sessions like for like), 20 the picture and mode as the bottom line said them, 21 the frame
// generation chosen; and three more of the runtime's own Safe Mode, where it chose it by itself:
// 22 "runtime", 23 its reason, 24 "off" where it turned frame generation off in it; 25 the first
// line of a crash the runtime wrote down in the session (its crashes.log). An entry from before
// has none of them and still loads: "not written down".

use crate::app::App;
use crate::look::{self, c, fade};
use crate::store::Entry;
use eframe::egui::{self, pos2, vec2, Align2, Color32, CornerRadius, Rect, Stroke, StrokeKind, Ui};

/// What a running session's lines say for its summary.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Counts {
    pub errors: u64,
    pub warnings: u64,
    /// Frames over 100 ms as the runtime counted them ("frame times: …; <n> over 50 ms, <m> over 100 ms").
    pub exact: u64,
    pub counted: bool,
    /// What the percentiles of Palmline's and larp's line prove of them, where a runtime counts none.
    pub least: u64,
    pub bounded: bool,
    /// The build a runtime names of itself (build="<name>"; "dev" says nothing).
    pub build: String,
}

fn number_before(text: &str) -> Option<f64> {
    let t = text.trim_end();
    let start = t.rfind(|ch: char| !(ch.is_ascii_digit() || ch == '.')).map(|i| i + 1).unwrap_or(0);
    t[start..].parse().ok()
}
fn number_after(text: &str) -> Option<f64> {
    let t = text.trim_start();
    let end = t.find(|ch: char| !(ch.is_ascii_digit() || ch == '.')).unwrap_or(t.len());
    t[..end].parse().ok()
}

impl Counts {
    /// A line of the session that is no frame rate (without its colours).
    pub fn take(&mut self, plain: &str) {
        // (A line of the runtime's own log: tracing's time, then its level.)
        let mut words = plain.split_whitespace();
        if let (Some(time), Some(level)) = (words.next(), words.next()) {
            let b = time.as_bytes();
            let stamp = b.len() >= 11 && b[..4].iter().all(|x| x.is_ascii_digit()) && b[4] == b'-' && b[10] == b'T';
            if stamp && (level == "ERROR" || level == "WARN") {
                if level == "ERROR" {
                    self.errors += 1;
                } else {
                    self.warnings += 1;
                }
                return;
            }
        }
        if let Some(at) = plain.find("frame times") {
            let rest = &plain[at..];
            if let (Some(semi), Some(over)) = (rest.find(';'), rest.find(" over 100 ms")) {
                if semi < over && rest[semi..over].contains(" over 50 ms,") {
                    if let Some(n) = number_before(&rest[..over]) {
                        self.exact += n as u64;
                        self.counted = true;
                        return;
                    }
                }
            }
        }
        if let Some(at) = plain.find("times between presents over ") {
            let rest = &plain[at + "times between presents over ".len()..];
            let part = |key: &str| rest.find(key).and_then(|i| number_after(&rest[i + key.len()..]));
            if let (Some(n), Some(median), Some(p95), Some(p99), Some(longest)) = (number_after(rest), part("median "), part("95th percentile "), part("99th "), part("longest ")) {
                let n = n as u64;
                let place = |share: f64| (((n.max(1) - 1) as f64) * share).round() as u64;
                self.least += if n < 1 {
                    0
                } else if median > 100.0 {
                    n - place(0.5)
                } else if p95 > 100.0 {
                    n - place(0.95)
                } else if p99 > 100.0 {
                    n - place(0.99)
                } else if longest > 100.0 {
                    1
                } else {
                    0
                };
                self.bounded = true;
                return;
            }
        }
        if self.build.is_empty() {
            if let Some(i) = plain.find("build=\"") {
                let rest = &plain[i + 7..];
                if let Some(end) = rest.find('"') {
                    let b = &rest[..end];
                    if !b.is_empty() && b.chars().count() <= 40 && !b.contains(char::is_whitespace) && b != "dev" {
                        self.build = b.to_string();
                    }
                }
            }
        }
    }
    /// The frames over 100 ms and how they were counted ('' where the runtime said nothing).
    pub fn over(&self) -> (String, &'static str) {
        if self.counted {
            (self.exact.to_string(), "count")
        } else if self.bounded {
            (self.least.to_string(), "least")
        } else {
            (String::new(), "")
        }
    }
}

/// The reading 9 of 10 readings are above (or as high as): of the sorted readings the one at the
/// tenth of the way. None for fewer than ten.
pub fn slow_reading(readings: &[f64]) -> Option<f64> {
    if readings.len() < 10 {
        return None;
    }
    let mut s = readings.to_vec();
    s.sort_by(|a, b| a.partial_cmp(b).unwrap_or(std::cmp::Ordering::Equal));
    Some(s[((s.len() - 1) as f64 * 0.1).floor() as usize])
}

/// A session's entry read for the summary: each figure None where the entry has none.
#[derive(Clone, Debug, Default)]
pub struct Facts {
    pub index: usize,
    pub fork: String,
    pub fork_key: String,
    pub at: String,
    pub seconds: Option<f64>,
    pub real: Option<f64>,
    pub real_mean: bool,
    pub slow: Option<f64>,
    pub over: Option<u64>,
    pub how: String,
    pub errors: Option<u64>,
    pub warnings: Option<u64>,
    pub build: String,
    pub picture: String,
    pub picture_text: String,
    pub frame_gen: String,
    pub save: String,
    /// The first line of a crash the runtime wrote down in the session ('' where none).
    pub crash: String,
    /// The entry is from a launcher that keeps the summary's values.
    pub kept: bool,
}

pub fn facts(h: &[Entry], index: usize) -> Facts {
    let e = &h[index];
    let v = |i: usize| e.values.get(i).map(|s| s.trim().to_string()).unwrap_or_default();
    let num = |i: usize, most: f64| v(i).parse::<f64>().ok().filter(|x| x.is_finite() && *x >= 0.0 && *x <= most);
    let readings = num(3, 1e9).unwrap_or(0.0);
    let (mean, median) = if readings > 0.0 { (num(2, 10000.0), num(6, 10000.0).filter(|m| *m > 0.0)) } else { (None, None) };
    let kept = e.values.len() >= 22;
    let how = if ["count", "least"].contains(&v(15).as_str()) { v(15) } else { String::new() };
    Facts {
        index,
        fork: v(0),
        fork_key: v(12),
        at: e.at.clone(),
        seconds: num(1, 1e9),
        real: median.or(mean),
        real_mean: median.is_none() && mean.is_some(),
        slow: if kept { num(13, 10000.0) } else { None },
        over: if kept && !how.is_empty() { num(14, 1e9).map(|x| x as u64) } else { None },
        how,
        errors: if kept { num(16, 1e9).map(|x| x as u64) } else { None },
        warnings: if kept { num(17, 1e9).map(|x| x as u64) } else { None },
        build: crate::tabs::ellipsis(&v(18), 60),
        picture: v(19),
        picture_text: v(20),
        frame_gen: v(21),
        save: v(10),
        crash: v(25),
        kept,
    }
}

fn same_fork(e: &Entry, f: &Facts) -> bool {
    let key = e.values.get(12).map(|s| s.as_str()).unwrap_or("");
    if !f.fork_key.is_empty() && !key.is_empty() {
        key == f.fork_key
    } else {
        e.values.first().map(|s| s.as_str()).unwrap_or("") == f.fork
    }
}

/// The session before the one at `index` with the same fork.
pub fn before(h: &[Entry], index: usize) -> Option<Facts> {
    let this = facts(h, index);
    (0..index).rev().find(|k| h[*k].key == "histSession" && same_fork(&h[*k], &this)).map(|k| facts(h, k))
}

/// The newest session (of the fork with the key given, where one is).
pub fn last(h: &[Entry], fork_key: &str) -> Option<usize> {
    (0..h.len()).rev().find(|k| h[*k].key == "histSession" && (fork_key.is_empty() || h[*k].values.get(12).map(|s| s == fork_key).unwrap_or(false)))
}

/// The rows of the table of other builds: of each other fork its last session with the same
/// picture and mode, else its last at all; of the same fork one of each other build. Like for like
/// first, each part newest first. (`.1`: like for like.)
pub fn others(h: &[Entry], this: &Facts) -> Vec<(Facts, bool)> {
    let mut groups: Vec<(String, Facts, bool)> = Vec::new();
    for k in (0..h.len()).rev() {
        if k == this.index || h[k].key != "histSession" {
            continue;
        }
        let f = facts(h, k);
        if f.real.is_none() {
            continue;
        }
        let group = if !same_fork(&h[k], this) {
            format!("f:{}", if f.fork_key.is_empty() { &f.fork } else { &f.fork_key })
        } else if !f.build.is_empty() && f.build != this.build {
            format!("b:{}", f.build)
        } else {
            continue;
        };
        let like = !this.picture.is_empty() && f.picture == this.picture;
        match groups.iter_mut().find(|g| g.0 == group) {
            None => groups.push((group, f, like)),
            Some(g) => {
                if like && !g.2 {
                    g.1 = f;
                    g.2 = true;
                }
            }
        }
    }
    let mut out: Vec<(Facts, bool)> = groups.iter().filter(|g| g.2).map(|g| (g.1.clone(), true)).collect();
    out.extend(groups.iter().filter(|g| !g.2).map(|g| (g.1.clone(), false)));
    out
}

/// When a session ended ("2026-11-30 19:41:05"), as the language writes a day and a time.
pub fn ended_text(at: &str, de: bool, short: bool) -> String {
    let p = |a: usize, b: usize| at.get(a..b).and_then(|s| s.parse::<i64>().ok());
    let (Some(y), Some(m), Some(d)) = (p(0, 4), p(5, 7), p(8, 10)) else { return at.to_string() };
    let hm = at.get(11..16).unwrap_or("");
    if !(1..=12).contains(&m) {
        return at.to_string();
    }
    // (The day of the week: days since 1970-01-01, a Thursday.)
    let (yy, mm) = if m <= 2 { (y - 1, m + 9) } else { (y, m - 3) };
    let era = yy.div_euclid(400);
    let yoe = yy - era * 400;
    let doy = (153 * mm + 2) / 5 + d - 1;
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    let days = era * 146097 + doe - 719468;
    let wd = (days + 4).rem_euclid(7) as usize;
    let (days_de, days_en) = (["Sonntag", "Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag"], ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]);
    let (months_de, months_en) = (
        ["Januar", "Februar", "März", "April", "Mai", "Juni", "Juli", "August", "September", "Oktober", "November", "Dezember"],
        ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"],
    );
    let mi = (m - 1) as usize;
    let cut = |s: &str| s.chars().take(3).collect::<String>();
    match (de, short) {
        (true, false) => format!("{}, {}. {} {}, {}", days_de[wd], d, months_de[mi], y, hm),
        (false, false) => format!("{}, {} {}, {}, {}", days_en[wd], months_en[mi], d, y, hm),
        (true, true) => format!("{} {}. {}, {}", days_de[wd].chars().take(2).collect::<String>(), d, cut(months_de[mi]), hm),
        (false, true) => format!("{}, {} {}, {}", cut(days_en[wd]), cut(months_en[mi]), d, hm),
    }
}

impl App {
    fn fps_text(&self, v: Option<f64>) -> String {
        match v {
            Some(x) => self.tf("lsFps", &[&self.num1(x)]),
            None => "–".into(),
        }
    }
    fn num1(&self, x: f64) -> String {
        let s = format!("{:.1}", x);
        if self.lang == "de" {
            s.replace('.', ",")
        } else {
            s
        }
    }
    fn signed(&self, x: f64) -> String {
        let r = (x * 10.0).round() / 10.0;
        let s = if r > 0.0 { format!("+{}", self.num1(r)) } else if r < 0.0 { format!("−{}", self.num1(-r)) } else { format!("±{}", self.num1(0.0)) };
        s
    }

    /// The line of the fork's last session on PLAY, and its button to the summary: the height taken.
    pub fn last_session_line(&mut self, ui: &mut Ui, x: f32, y: f32, w: f32) -> f32 {
        let Some(i) = last(&self.history, &self.fork_key) else { return 0.0 };
        let f = facts(&self.history, i);
        let de = self.lang == "de";
        let real = f.real.map(|r| self.num1(r)).unwrap_or_else(|| "–".into());
        let mut line = self.tf("lsPlayLine", &[&f.fork, &ended_text(&f.at, de, true), &real]);
        if let (Some(b), Some(r)) = (before(&self.history, i), f.real) {
            if let Some(br) = b.real {
                line.push_str(&format!("  ·  {}", self.tf("lsPlayVs", &[&ended_text(&b.at, de, true), &self.signed(r - br)])));
            }
        }
        let label = self.t("lsPlayOpen");
        let bw = self.look.quiet_width(ui, &label);
        ui.painter().text(pos2(x, y), Align2::LEFT_TOP, self.t("lsHead"), look::semicond(13.5), c(look::PINK));
        let h = self.look.para(ui, x, y + 22.0, w - bw - 12.0, &line, look::regular(12.0), fade(c(look::FG), 0.85));
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - bw, y + 14.0), vec2(bw, 30.0)), "ls-open", &label, true).clicked() {
            self.summary_of = Some(i);
        }
        22.0 + h.max(30.0)
    }

    /// The summary of the session at `summary_of`, over the window.
    pub fn summary_card(&mut self, ui: &mut Ui, r: Rect) {
        let Some(i) = self.summary_of else { return };
        if i >= self.history.len() || self.history[i].key != "histSession" {
            self.summary_of = None;
            return;
        }
        let de = self.lang == "de";
        let f = facts(&self.history, i);
        let b = before(&self.history, i);
        let rows = others(&self.history, &f);
        let p = ui.painter().clone();
        p.rect_filled(r, CornerRadius::ZERO, Color32::from_black_alpha(150));
        let w = 820.0;
        let shown = rows.len().min(6);
        let _ = shown;
        // (As high as its content was the frame before.)
        let h = self.summary_h.clamp(300.0, r.height() - 40.0);
        let card = Rect::from_center_size(r.center(), vec2(w, h));
        let shadow = egui::epaint::Shadow { offset: [0, 0], blur: 36, spread: 0, color: fade(c(look::PINK), 0.4) };
        p.add(shadow.as_shape(card, CornerRadius::same(16)));
        p.rect_filled(card, CornerRadius::same(16), c("#fb1b1224"));
        p.rect_stroke(card, CornerRadius::same(16), Stroke::new(1.0, c("#99e2cce8")), StrokeKind::Inside);
        let x = card.left() + 28.0;
        let tw = w - 56.0;
        let mut y = card.top() + 22.0;
        let newest = last(&self.history, "") == Some(i);
        p.text(pos2(x, y), Align2::LEFT_TOP, self.t(if newest { "lsHead" } else { "lsHeadOf" }), look::semicond(13.5), c(look::PINK));
        y += 22.0;
        let build = if f.build.is_empty() { self.t("lsBuildNone") } else { self.tf("lsBuild", &[&f.build]) };
        p.text(pos2(x, y), Align2::LEFT_TOP, format!("{}  ·  {}", f.fork, build), look::bold(18.0), c(look::FG));
        y += 34.0;
        let label_w = 380.0;
        let dim = fade(c(look::FG), 0.72);
        let row = |y: &mut f32, k: &str, v: &str, col: Color32| {
            let kg = p.layout(k.to_string(), look::regular(12.5), dim, label_w - 16.0);
            let kh = kg.size().y;
            p.galley(pos2(x, *y), kg, dim);
            let g = p.layout(v.to_string(), look::semibold(12.5), col, tw - label_w);
            let gh = g.size().y;
            p.galley(pos2(x + label_w, *y), g, col);
            *y += gh.max(kh).max(17.0) + 4.0;
        };
        let not_kept = self.t("lsNotKept");
        row(&mut y, &self.t("lsEnded"), &ended_text(&f.at, de, false), c(look::FG));
        if !f.crash.is_empty() {
            row(&mut y, &self.t("lsCrashed"), &f.crash, c("#ff9aa8"));
        }
        row(&mut y, &self.t("lsLength"), &f.seconds.map(crate::app::fmt_time).unwrap_or_else(|| "–".into()), c(look::FG));
        row(&mut y, &self.t("lsPicture"), if f.picture_text.is_empty() { &not_kept } else { &f.picture_text }, c(look::FG));
        let save = if f.save.is_empty() { self.t("lsSaveOwn") } else { f.save.clone() };
        row(&mut y, &self.t("lsSave"), &save, c(look::FG));
        // The breakdown, each figure with the one of the session before.
        y += 10.0;
        p.text(pos2(x, y), Align2::LEFT_TOP, self.t("lsBreakdown"), look::semicond(13.5), c(look::PINK));
        y += 24.0;
        let with_before = |now: String, then: Option<String>| match then {
            Some(t) if !t.is_empty() && t != "–" => format!("{}   {}", now, self.tf("lsBefore", &[&t])),
            _ => now,
        };
        let real_key = if f.real_mean { "lsRealMean" } else { "lsReal" };
        row(&mut y, &self.t(real_key), &with_before(self.fps_text(f.real), b.as_ref().map(|b| self.fps_text(b.real))), c(look::FG));
        let slow_text = |g: &Facts| match g.slow {
            Some(s) => self.fps_text(Some(s)),
            None if g.kept => self.t("lsSlowFew"),
            None => not_kept.clone(),
        };
        row(&mut y, &self.t("lsSlow"), &with_before(slow_text(&f), b.as_ref().filter(|b| b.slow.is_some()).map(|b| slow_text(b))), c(look::FG));
        let over_text = |g: &Facts| match (g.over, g.how.as_str()) {
            (Some(n), "least") => self.tf("lsLeast", &[&n.to_string()]),
            (Some(n), _) => n.to_string(),
            (None, _) if g.kept => self.t("lsUnsaid"),
            (None, _) => not_kept.clone(),
        };
        let over_col = if f.over.unwrap_or(0) > 0 { c("#ffd166") } else { c(look::FG) };
        row(&mut y, &self.t("lsStutter"), &with_before(over_text(&f), b.as_ref().filter(|b| b.over.is_some()).map(|b| over_text(b))), over_col);
        let count_text = |v: Option<u64>| v.map(|n| n.to_string()).unwrap_or_else(|| not_kept.clone());
        let err_col = if f.errors.unwrap_or(0) > 0 { c("#ff9aa8") } else { c(look::FG) };
        row(&mut y, &self.t("lsErrors"), &with_before(count_text(f.errors), b.as_ref().and_then(|b| b.errors).map(|n| n.to_string())), err_col);
        row(&mut y, &self.t("lsWarnings"), &with_before(count_text(f.warnings), b.as_ref().and_then(|b| b.warnings).map(|n| n.to_string())), c(look::FG));
        let mut note = self.t("lsRealNote");
        if !f.frame_gen.is_empty() {
            note.push(' ');
            note.push_str(&self.tf("lsFgOn", &[&f.frame_gen]));
        }
        y += 2.0;
        y += self.look.para(ui, x, y, tw, &note, look::regular(11.0), fade(c(look::FG), 0.6)) + 12.0;
        // Compared with the session before.
        match &b {
            None => {
                p.text(pos2(x, y), Align2::LEFT_TOP, self.t("lsCompareHead"), look::semicond(13.5), c(look::PINK));
                y += 24.0;
                y += self.look.para(ui, x, y, tw, &self.tf("lsNoBefore", &[&f.fork]), look::regular(12.5), dim) + 10.0;
            }
            Some(b) => {
                p.text(pos2(x, y), Align2::LEFT_TOP, self.tf("lsCompare", &[&ended_text(&b.at, de, true)]), look::semicond(13.5), c(look::PINK));
                y += 24.0;
                if let (Some(now), Some(then)) = (f.real, b.real) {
                    let d = now - then;
                    let key = if d >= 0.05 { "lsBetter" } else if d <= -0.05 { "lsWorse" } else { "lsSame" };
                    let col = if d >= 0.05 { c("#7ee0a0") } else if d <= -0.05 { c("#ffb27a") } else { c(look::FG) };
                    y += self.look.para(ui, x, y, tw, &self.tf(key, &[&self.signed(d)]), look::semibold(13.0), col) + 4.0;
                }
                if !f.picture.is_empty() && !b.picture.is_empty() && f.picture != b.picture {
                    let what = if b.picture_text.is_empty() { self.t("lsOtherSettings") } else { b.picture_text.clone() };
                    y += self.look.para(ui, x, y, tw, &self.tf("lsUnfair", &[&what]), look::regular(12.0), c("#ffd166")) + 4.0;
                }
                if !b.build.is_empty() && !f.build.is_empty() && b.build != f.build {
                    y += self.look.para(ui, x, y, tw, &self.tf("lsOtherBuild", &[&b.build]), look::regular(12.0), dim) + 4.0;
                }
                y += 8.0;
            }
        }
        // The other builds.
        p.text(pos2(x, y), Align2::LEFT_TOP, self.t("lsOthers"), look::semicond(13.5), c(look::PINK));
        y += 22.0;
        if rows.is_empty() {
            y += self.look.para(ui, x, y, tw, &self.t("lsOthersNone"), look::regular(12.0), dim);
        } else {
            let cols = [x, x + 250.0, x + 390.0, x + 475.0, x + 565.0];
            for (k, key) in ["lsColBuild", "lsColEnded", "lsColFps", "lsColDiff", "lsColLike"].iter().enumerate() {
                p.text(pos2(cols[k], y), Align2::LEFT_TOP, self.t(key), look::semibold(11.5), dim);
            }
            y += 20.0;
            for (o, like) in rows.iter().take(6) {
                let name = if o.build.is_empty() { o.fork.clone() } else { format!("{} · {}", o.fork, o.build) };
                let col = if *like { c(look::FG) } else { fade(c(look::FG), 0.62) };
                p.with_clip_rect(Rect::from_min_size(pos2(cols[0], y), vec2(240.0, 20.0))).text(pos2(cols[0], y), Align2::LEFT_TOP, crate::tabs::ellipsis(&name, 34), look::regular(12.0), col);
                p.text(pos2(cols[1], y), Align2::LEFT_TOP, ended_text(&o.at, de, true), look::regular(12.0), col);
                let fps = if o.real_mean { self.tf("lsMean", &[&self.fps_text(o.real)]) } else { self.fps_text(o.real) };
                p.text(pos2(cols[2], y), Align2::LEFT_TOP, fps, look::regular(12.0), col);
                if let (Some(now), Some(then)) = (f.real, o.real) {
                    let d = now - then;
                    let dc = if !*like { col } else if d >= 0.05 { c("#7ee0a0") } else if d <= -0.05 { c("#ffb27a") } else { col };
                    p.text(pos2(cols[3], y), Align2::LEFT_TOP, self.signed(d), look::semibold(12.0), dc);
                }
                p.text(pos2(cols[4], y), Align2::LEFT_TOP, self.t(if *like { "lsLike" } else { "lsUnlike" }), look::regular(12.0), if *like { c("#7ee0a0") } else { c("#ffd166") });
                y += 24.0;
            }
            y += 4.0;
            y += self.look.para(ui, x, y, tw, &self.t("lsOthersNote"), look::regular(11.0), fade(c(look::FG), 0.6));
        }
        if !rows.is_empty() {
            y += 16.0;
        }
        // (Its log report, where one was made.)
        let at = self.history[i].at.clone();
        y += self.summary_report(ui, x, y, tw, &at);
        self.summary_h = (y - card.top()) + 22.0 + 34.0 + 26.0;
        // Close.
        let label = self.t("lsClose");
        let bw = self.look.quiet_width(ui, &label).max(110.0);
        let br = Rect::from_min_size(pos2(card.right() - 28.0 - bw, card.bottom() - 22.0 - 34.0), vec2(bw, 34.0));
        let closed = self.look.quiet(ui, br, "ls-close", &label, true).clicked() || ui.input(|i| i.key_pressed(egui::Key::Escape));
        let outside = ui.input(|i| i.pointer.any_click() && i.pointer.interact_pos().is_some_and(|q| !card.contains(q)));
        if closed || outside {
            self.summary_of = None;
        }
    }

    /// What makes two sessions like for like: the settings that change what is drawn and how fast
    /// (the fork's own switches are not in it).
    pub fn picture_key(&self) -> String {
        let cfg = &self.cfg;
        let lit = if cfg.ray_tracing { "rt".to_string() } else { format!("{}/{}", cfg.ambient, cfg.ambient_air) };
        let key = [cfg.profile.clone(), cfg.output.clone(), cfg.render_scale.clone(), cfg.upscaler.clone(), cfg.frame_interval.clone(), cfg.window_max.clone(), lit, cfg.safe.to_string(), cfg.dlss.clone(), cfg.frame_gen.clone(), cfg.card.clone()].join("|");
        // (Native 16-bit shaders: '|n16' where on, '|f32' where the program has them and they are
        // turned off; sessions of programs without them keep the keys they had.)
        if crate::plan::has_row(self.prog.as_ref(), "native16") {
            return key + if cfg.native16 { "|n16" } else { "|f32" };
        }
        key
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn entry(at: &str, values: &[&str]) -> Entry {
        Entry { at: at.into(), kind: "session".into(), key: "histSession".into(), values: values.iter().map(|s| s.to_string()).collect() }
    }

    #[test]
    fn the_lines_counted() {
        let mut c = Counts::default();
        c.take("2026-12-06T10:00:00.120Z ERROR palmline::gpu: lost");
        c.take("2026-12-06T10:00:01Z  WARN victory: slow");
        c.take("2026-12-06T10:00:01Z  INFO victory: fine");
        c.take("ERROR without a time is a script's");
        assert_eq!((c.errors, c.warnings), (1, 1));
        c.take("frame times: 150 frames, median 33.3 ms; 4 over 50 ms, 2 over 100 ms");
        c.take("frame times over the last 5 s: 150 frames; 1 over 50 ms, 1 over 100 ms");
        assert_eq!((c.exact, c.counted), (3, true));
        assert_eq!(c.over(), ("3".to_string(), "count"));
        let mut d = Counts::default();
        d.take("times between presents over 151 frames: shortest 30.1 ms, median 33.3, 95th percentile 40.0, 99th 120.5, longest 300.2; 30.0 fps");
        // (place round(150 * 0.99) = 149: 151 - 149 = 2.)
        assert_eq!((d.least, d.bounded), (2, true));
        d.take("times between presents over 150 frames: shortest 30.1 ms, median 33.3, 95th percentile 40.0, 99th 60.5, longest 101.0");
        assert_eq!(d.least, 3);
        assert_eq!(d.over(), ("3".to_string(), "least"));
        d.take("2026-12-06T10:00:00Z  INFO palmline: Palmline: palmline build build=\"2026.12.12.2\" ready");
        assert_eq!(d.build, "2026.12.12.2");
        let mut e = Counts::default();
        e.take("build=\"dev\"");
        assert_eq!(e.build, "");
    }

    #[test]
    fn slow_moments() {
        assert_eq!(slow_reading(&[30.0; 9]), None);
        let r: Vec<f64> = (1..=20).map(|x| x as f64).collect();
        assert_eq!(slow_reading(&r), Some(2.0));
    }

    #[test]
    fn entries_old_and_new() {
        let h = vec![
            // (Before the summary's values: thirteen.)
            entry("2026-11-30 19:41:05", &["A", "5520", "23.9", "5400", "0", "", "24.1", "17.2", "11.0", "T", "Save 1", "24.6", "owner/A"]),
            entry("2026-12-01 20:00:00", &["B", "600", "30.0", "120", "0", "", "31.0", "20", "10", "T", "", "30.5", "owner/B", "25.0", "2", "least", "1", "3", "v2", "x4k|rt", "Series X · ray tracing on", ""]),
            entry("2026-12-02 21:00:00", &["A", "3000", "25.0", "600", "0", "", "26.0", "20", "10", "T", "Save 1", "25.5", "owner/A", "22.0", "0", "count", "0", "1", "v3", "x4k|rt", "Series X · ray tracing on", "2x"]),
        ];
        let old = facts(&h, 0);
        assert!(!old.kept);
        assert_eq!(old.real, Some(24.1));
        assert_eq!(old.slow, None);
        let now = facts(&h, 2);
        assert!(now.kept);
        assert_eq!((now.slow, now.over, now.errors, now.build.as_str(), now.frame_gen.as_str()), (Some(22.0), Some(0), Some(0), "v3", "2x"));
        assert_eq!(before(&h, 2).map(|b| b.index), Some(0));
        assert_eq!(last(&h, "owner/B"), Some(1));
        assert_eq!(last(&h, ""), Some(2));
        let o = others(&h, &now);
        // (B like for like; A's old entry names no build: no row of its own.)
        assert_eq!(o.len(), 1);
        assert_eq!((o[0].0.fork.as_str(), o[0].1), ("B", true));
        let mut h2 = h.clone();
        h2[0].values.extend(["".into(), "".into(), "".into(), "".into(), "".into(), "v1".into(), "x1080|rt".into(), "".into(), "".into()]);
        let o2 = others(&h2, &facts(&h2, 2));
        assert_eq!(o2.len(), 2);
        assert_eq!((o2[1].0.index, o2[1].1), (0, false));
        // (No readings: no Real FPS.)
        let none = vec![entry("2026-12-03 10:00:00", &["A", "10", "0.0", "0", "1", "", "0.0", "0.0", "0.0"])];
        assert_eq!(facts(&none, 0).real, None);
    }

    #[test]
    fn days_written() {
        assert_eq!(ended_text("2026-12-12 13:56:00", false, false), "Saturday, December 12, 2026, 13:56");
        assert_eq!(ended_text("2026-12-12 13:56:00", true, true), "Sa 12. Dez, 13:56");
        assert_eq!(ended_text("broken", true, true), "broken");
    }
}
