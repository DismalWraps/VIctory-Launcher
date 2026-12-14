// The window's search (Ctrl+K or Ctrl+F, or "Search" at the foot of the sidebar): a box over the
// window that finds a setting, a switch, a button or a heading by its words, says where it is,
// and leads there (launcher-find.ps1 of the Windows launcher, by the same order of hits).
//
// What there is to find is what the widgets drew (look.rs tells it): the tab shown, and once when
// the box opens every part that draws nothing but itself (the parts of PLAY, the first steps,
// the saves, the PC check, the history), drawn unseen and unclickable. What a tab fetches or asks
// a program for first (the forks, the mods, the controls) is found once it has been open.
// Nothing is written.

use crate::app::{App, Sub, Tab, SUBS, TABS};
use crate::look::{self, c, fade, Seen};
use eframe::egui::{self, pos2, vec2, Align2, Color32, CornerRadius, Rect, Stroke, StrokeKind, Ui};

/// Where a hit is: a tab, a part of PLAY, a part of MODS.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Place {
    Tab(Tab),
    Play(Sub),
    Mods(u8),
}

/// A hit: its kind (tab, head, row, chip, switch, button), its words, what more it says, where.
#[derive(Clone, Debug, PartialEq)]
pub struct Item {
    pub kind: &'static str,
    pub title: String,
    pub more: String,
    pub place: String,
    pub to: Place,
}

/// The box while it is open: the words typed, the hit chosen, whether the field has the keys.
#[derive(Clone, Debug, Default)]
pub struct FindView {
    pub query: String,
    pub sel: usize,
    pub focused: bool,
}

/// What fits the words typed, the best first: a name that begins with them, one that has them,
/// one that has each word; then what says them only in what more it says (a chip one more). At
/// most ten; nothing typed: the tabs and their parts.
pub fn find_items<'a>(items: &'a [Item], query: &str) -> Vec<&'a Item> {
    let q = query.split_whitespace().collect::<Vec<_>>().join(" ").to_lowercase();
    if q.is_empty() {
        return items.iter().filter(|i| i.kind == "tab").collect();
    }
    let words: Vec<&str> = q.split(' ').collect();
    let mut hits: Vec<(u8, usize, usize, &Item)> = Vec::new();
    for (n, it) in items.iter().enumerate() {
        let low = it.title.to_lowercase();
        let hay = format!("{} {} {}", low, it.more.to_lowercase(), it.place.to_lowercase());
        if !words.iter().all(|w| hay.contains(w)) {
            continue;
        }
        let in_title = words.iter().all(|w| low.contains(w));
        let mut score = if low.starts_with(&q) {
            0
        } else if low.contains(&q) {
            1
        } else if in_title {
            2
        } else {
            4
        };
        if it.kind == "chip" {
            score += 1;
        }
        hits.push((score, low.chars().count(), n, it));
    }
    hits.sort_by_key(|h| (h.0, h.1, h.2));
    hits.into_iter().take(10).map(|h| h.3).collect()
}

/// The parts drawn unseen when the box opens (those that only draw: no program is asked, nothing
/// is fetched for them).
const QUIET_PARTS: &[Place] = &[
    Place::Play(Sub::Play),
    Place::Play(Sub::Picture),
    Place::Play(Sub::Performance),
    Place::Play(Sub::Preparation),
    Place::Play(Sub::Advanced),
    Place::Tab(Tab::Guide),
    Place::Tab(Tab::Saves),
    Place::Tab(Tab::Pc),
    Place::Tab(Tab::History),
];

impl App {
    /// The place shown now.
    pub fn place_now(&self) -> Place {
        match self.tab {
            Tab::Play => Place::Play(self.sub),
            Tab::Forks if crate::store::palmline_edition() => Place::Play(self.sub),
            Tab::Mods => Place::Mods(self.mods.sub),
            t => Place::Tab(t),
        }
    }
    fn tab_name(&self, t: Tab) -> String {
        TABS.iter().find(|x| x.0 == t).map(|x| self.t(x.1)).unwrap_or_default()
    }
    pub fn place_name(&self, p: Place) -> String {
        match p {
            Place::Tab(t) => self.tab_name(t),
            Place::Play(s) => format!("{} › {}", self.tab_name(Tab::Play), SUBS.iter().find(|x| x.0 == s).map(|x| self.t(x.1)).unwrap_or_default()),
            Place::Mods(m) => format!("{} › {}", self.tab_name(Tab::Mods), self.t(if m == 1 { "modsSubKeys" } else { "modsSubList" })),
        }
    }
    /// The tabs of the sidebar: Palmline Launcher has no list of forks; Social is hidden unless
    /// it is switched on for tests (social_ui.rs, social_shown).
    pub(crate) fn tab_shown(&self, t: Tab) -> bool {
        !(crate::store::palmline_edition() && t == Tab::Forks) && (t != Tab::Social || crate::social_ui::social_shown())
    }

    /// What a place drew, kept for the search.
    pub fn keep_seen(&mut self, p: Place, seen: Vec<Seen>) {
        if let Some(e) = self.find_seen.iter_mut().find(|e| e.0 == p) {
            e.1 = seen;
        } else {
            self.find_seen.push((p, seen));
        }
    }

    /// The quiet parts drawn unseen, for the search (once each time the box opens).
    pub fn find_collect(&mut self, ui: &mut Ui, r: Rect) {
        let (tab, sub) = (self.tab, self.sub);
        let lines = self.lines.len();
        for p in QUIET_PARTS {
            ui.scope_builder(egui::UiBuilder::new().invisible().id_salt(("find-collect", format!("{:?}", p))), |ui| {
                self.look.seen.borrow_mut().clear();
                self.look.collect.set(true);
                match *p {
                    Place::Play(s) => {
                        self.tab = Tab::Play;
                        self.sub = s;
                        self.play_body(ui, r);
                    }
                    Place::Tab(Tab::Guide) => self.guide_tab(ui, r),
                    Place::Tab(Tab::Saves) => self.saves_tab(ui, r),
                    Place::Tab(Tab::Pc) => self.pc_tab(ui, r),
                    Place::Tab(Tab::History) => self.history_tab(ui, r),
                    _ => {}
                }
                self.look.collect.set(false);
            });
            let seen = std::mem::take(&mut *self.look.seen.borrow_mut());
            self.keep_seen(*p, seen);
        }
        self.tab = tab;
        self.sub = sub;
        // (What the unseen parts said is not said twice.)
        self.lines.truncate(lines);
    }

    /// Everything there is to find, in the order of the window: the tabs and their parts, then
    /// what each place drew.
    pub fn find_index(&self) -> Vec<Item> {
        let mut items = Vec::new();
        let tabs_word = self.t("findTabs");
        for (t, _, _, _) in TABS.iter().filter(|x| self.tab_shown(x.0)) {
            items.push(Item { kind: "tab", title: self.tab_name(*t), more: String::new(), place: tabs_word.clone(), to: Place::Tab(*t) });
            if *t == Tab::Play {
                for (s, k, _) in SUBS {
                    items.push(Item { kind: "tab", title: self.t(k), more: String::new(), place: self.tab_name(Tab::Play), to: Place::Play(*s) });
                }
            }
            if *t == Tab::Mods {
                for (m, k) in [(0u8, "modsSubList"), (1u8, "modsSubKeys")] {
                    items.push(Item { kind: "tab", title: self.t(k), more: String::new(), place: self.tab_name(Tab::Mods), to: Place::Mods(m) });
                }
            }
        }
        for (p, seen) in &self.find_seen {
            if let Place::Tab(t) = p {
                if !self.tab_shown(*t) {
                    continue;
                }
            }
            let place = self.place_name(*p);
            let tab_title = match p {
                Place::Tab(t) => self.tab_name(*t),
                _ => String::new(),
            };
            for s in seen {
                // (A tab's heading that is its name says no more than the tab itself.)
                if s.kind == "head" && s.title.eq_ignore_ascii_case(&tab_title) {
                    continue;
                }
                items.push(Item { kind: s.kind, title: s.title.clone(), more: s.more.clone(), place: place.clone(), to: *p });
            }
        }
        // (The same words at the same place once.)
        let mut out: Vec<Item> = Vec::new();
        for it in items {
            if !out.iter().any(|o| o.kind == it.kind && o.title == it.title && o.place == it.place) {
                out.push(it);
            }
        }
        out
    }

    pub fn open_find(&mut self, query: &str) {
        self.find = Some(FindView { query: query.to_string(), sel: 0, focused: false });
        self.find_due = true;
    }

    /// To what was found: its tab and part shown, and it lit up there (and scrolled to).
    pub fn find_go(&mut self, it: &Item) {
        match it.to {
            Place::Tab(t) => {
                self.tab = t;
                if t == Tab::Pc && self.facts.is_none() {
                    self.check_pc();
                }
            }
            Place::Play(s) => {
                self.tab = Tab::Play;
                self.sub = s;
            }
            Place::Mods(m) => {
                self.tab = Tab::Mods;
                self.mods.sub = m;
            }
        }
        if it.kind != "tab" {
            let now = self.now_time;
            *self.look.flash.borrow_mut() = Some(look::Flash { title: it.title.clone(), since: now, scrolled: false, steady: self.shot_mode() });
        }
    }

    /// The box over the window.
    pub fn find_card(&mut self, ui: &mut Ui, r: Rect) {
        let Some(mut v) = self.find.take() else { return };
        let items = self.find_index();
        // (The keys of the box, taken before the field sees them.)
        let (down, up, enter, esc) = ui.ctx().input_mut(|i| {
            (
                i.consume_key(egui::Modifiers::NONE, egui::Key::ArrowDown),
                i.consume_key(egui::Modifiers::NONE, egui::Key::ArrowUp),
                i.consume_key(egui::Modifiers::NONE, egui::Key::Enter),
                i.consume_key(egui::Modifiers::NONE, egui::Key::Escape),
            )
        });
        let hits: Vec<Item> = find_items(&items, &v.query).into_iter().cloned().collect();
        if !hits.is_empty() {
            if down {
                v.sel = (v.sel + 1) % hits.len();
            }
            if up {
                v.sel = (v.sel + hits.len() - 1) % hits.len();
            }
            v.sel = v.sel.min(hits.len() - 1);
        }
        let p = ui.painter().clone();
        p.rect_filled(r, CornerRadius::ZERO, Color32::from_black_alpha(150));
        let row_h = 48.0;
        let list_h = if hits.is_empty() { 52.0 } else { hits.len() as f32 * row_h };
        let w = 640.0;
        let card = Rect::from_min_size(pos2(r.center().x - w / 2.0, r.top() + r.height() * 0.14), vec2(w, 16.0 + 44.0 + 10.0 + list_h + 8.0 + 16.0 + 12.0));
        let shadow = egui::epaint::Shadow { offset: [0, 0], blur: 36, spread: 0, color: fade(c(look::PINK), 0.4) };
        p.add(shadow.as_shape(card, CornerRadius::same(16)));
        p.rect_filled(card, CornerRadius::same(16), c("#fb1b1224"));
        p.rect_stroke(card, CornerRadius::same(16), Stroke::new(1.0, c("#99e2cce8")), StrokeKind::Inside);
        // The field, with a magnifier.
        let field = Rect::from_min_size(card.min + vec2(18.0, 16.0), vec2(w - 36.0, 44.0));
        p.rect_filled(field, CornerRadius::same(10), c("#1a1121"));
        p.rect_stroke(field, CornerRadius::same(10), Stroke::new(1.0, c(look::PINK)), StrokeKind::Inside);
        magnifier(&p, pos2(field.left() + 22.0, field.center().y), fade(c(look::FG), 0.75));
        let text_r = Rect::from_min_max(pos2(field.left() + 40.0, field.top()), pos2(field.right() - 10.0, field.bottom()));
        let edit = egui::TextEdit::singleline(&mut v.query)
            .id_salt("find-box")
            .frame(false)
            .font(look::regular(15.0))
            .text_color(c(look::FG))
            .margin(vec2(2.0, 10.0))
            .vertical_align(egui::Align::Center)
            .hint_text(egui::RichText::new(self.t("findHint")).color(fade(c(look::FG), 0.45)));
        let resp = ui.put(text_r, edit);
        if !v.focused {
            resp.request_focus();
            v.focused = true;
        }
        if resp.changed() {
            v.sel = 0;
        }
        // The hits.
        let mut chosen: Option<usize> = if enter && !hits.is_empty() { Some(v.sel) } else { None };
        let mut y = field.bottom() + 10.0;
        if hits.is_empty() {
            self.look.para(ui, card.left() + 30.0, y + 10.0, w - 60.0, &self.t("findNone"), look::regular(12.0), fade(c(look::FG), 0.7));
        }
        for (i, h) in hits.iter().enumerate() {
            let row = Rect::from_min_size(pos2(card.left() + 18.0, y), vec2(w - 36.0, row_h - 2.0));
            let rr = ui.interact(row, ui.id().with("find-hit").with(i), egui::Sense::click()).on_hover_cursor(egui::CursorIcon::PointingHand);
            if rr.hovered() && ui.input(|i| i.pointer.delta() != egui::Vec2::ZERO) {
                v.sel = i;
            }
            if rr.clicked() {
                chosen = Some(i);
            }
            if i == v.sel {
                p.rect_filled(row, CornerRadius::same(10), c("#5a334e"));
            }
            let clip = p.with_clip_rect(row.shrink2(vec2(12.0, 0.0)));
            clip.text(pos2(row.left() + 12.0, row.top() + 7.0), Align2::LEFT_TOP, &h.title, look::semibold(13.5), c(look::FG));
            let sub = if !h.more.is_empty() && h.kind != "tab" { format!("{}  ·  {}", h.place, h.more) } else { h.place.clone() };
            clip.text(pos2(row.left() + 12.0, row.top() + 27.0), Align2::LEFT_TOP, crate::tabs::ellipsis(&sub, 110), look::regular(11.0), fade(c(look::FG), 0.68));
            y += row_h;
        }
        p.text(pos2(card.right() - 20.0, card.bottom() - 12.0), Align2::RIGHT_BOTTOM, self.t("findKeys"), look::regular(10.5), fade(c(look::FG), 0.5));
        // (A click beside the box closes it.)
        let outside = ui.input(|i| i.pointer.any_click() && i.pointer.interact_pos().is_some_and(|q| !card.contains(q)));
        if let Some(i) = chosen {
            let it = hits[i].clone();
            self.find_go(&it);
            return;
        }
        if esc || outside {
            return;
        }
        self.find = Some(v);
    }
}

/// The magnifier of the search field: a ring and its handle.
fn magnifier(p: &egui::Painter, at: egui::Pos2, col: Color32) {
    p.circle_stroke(at + vec2(1.5, -1.5), 5.5, Stroke::new(1.6, col));
    p.line_segment([at + vec2(-2.4, 2.4), at + vec2(-6.5, 6.5)], Stroke::new(1.8, col));
}

/// The magnifier as a button's sign (beside the game's field).
pub fn magnifier_sign(p: &egui::Painter, centre: egui::Pos2, col: Color32) {
    magnifier(p, centre + vec2(1.5, -1.0), col);
}

#[cfg(test)]
mod tests {
    use super::*;

    fn it(kind: &'static str, title: &str, more: &str) -> Item {
        Item { kind, title: title.into(), more: more.into(), place: "PLAY › Settings".into(), to: Place::Play(Sub::Performance) }
    }

    #[test]
    fn the_order_of_hits() {
        let items = vec![
            it("tab", "Settings", ""),
            it("row", "Upscaler of the host", "DLSS, FSR or XeSS"),
            it("chip", "DLSS", "Upscaler of the host"),
            it("row", "DLSS preset", ""),
            it("button", "Translate shaders", ""),
            it("switch", "Shaders before the start", "builds the shaders"),
        ];
        let t = |q: &str| find_items(&items, q).iter().map(|i| i.title.clone()).collect::<Vec<_>>();
        // (A name beginning with the words first, the shorter first; a chip one later; then
        // what has them only in what more it says.)
        assert_eq!(t("dlss"), ["DLSS preset", "DLSS", "Upscaler of the host"]);
        assert_eq!(t("shader"), ["Shaders before the start", "Translate shaders"]);
        assert_eq!(t("before shaders"), ["Shaders before the start"]);
        assert_eq!(t(""), ["Settings"]);
        assert!(t("nothing like this").is_empty());
        // (The place counts as words too.)
        assert_eq!(t("settings dlss preset"), ["DLSS preset"]);
    }
}
