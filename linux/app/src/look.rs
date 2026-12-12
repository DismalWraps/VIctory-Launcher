// The look: the Windows launcher's styles (launcher.ps1, Window.Resources) drawn here, by the
// same colours and measures: the card, the heading, the pill, the chip, the switch, the tab of the
// sidebar, the quiet and the ghost button, the start button, the text box. Everything is laid out
// on a window of 1440 x 960, as there, and drawn smaller or larger to fit.
//
// The widgets also tell the window's search what they show (`seen`), and light up when the search
// led to them (`flash`).

use eframe::egui::{self, epaint::RectShape, pos2, vec2, Align2, Color32, CornerRadius, CursorIcon, FontFamily, FontId, Pos2, Rect, Response, Sense, Stroke, StrokeKind, TextureId, Ui};
use std::cell::RefCell;
use std::sync::Arc;

pub const W: f32 = 1440.0;
pub const H: f32 = 960.0;

/// A colour as WPF writes it: #rrggbb or #aarrggbb.
pub fn c(hex: &str) -> Color32 {
    let h = hex.trim_start_matches('#');
    let v = |i: usize| u8::from_str_radix(&h[i..i + 2], 16).unwrap_or(0);
    if h.len() == 8 {
        Color32::from_rgba_unmultiplied(v(2), v(4), v(6), v(0))
    } else {
        Color32::from_rgb(v(0), v(2), v(4))
    }
}
pub fn fade(col: Color32, opacity: f32) -> Color32 {
    col.gamma_multiply(opacity)
}

pub const FG: &str = "#f5eef7";
/// The colour of every chosen thing's edge, of headings and of the switch that is on.
pub const PINK: &str = "#fd8ab4";
/// The ground of a chosen chip, pill or part ("Sel").
pub const SEL: &str = "#613d68";
pub fn regular(size: f32) -> FontId {
    FontId::new(size, FontFamily::Proportional)
}
pub fn semibold(size: f32) -> FontId {
    FontId::new(size, FontFamily::Name("semibold".into()))
}
pub fn bold(size: f32) -> FontId {
    FontId::new(size, FontFamily::Name("bold".into()))
}
pub fn mono(size: f32) -> FontId {
    FontId::new(size, FontFamily::Monospace)
}
/// The narrow face of the name, the tab's title and the start button (Barlow Condensed, bold):
/// where the Windows launcher has Bahnschrift Condensed.
pub fn cond(size: f32) -> FontId {
    FontId::new(size, FontFamily::Name("cond".into()))
}
/// The half-narrow face of headings and the sidebar's tabs (Barlow Semi Condensed, semibold).
pub fn semicond(size: f32) -> FontId {
    FontId::new(size, FontFamily::Name("semicond".into()))
}
/// The same, bold (the start button).
pub fn semicond_bold(size: f32) -> FontId {
    FontId::new(size, FontFamily::Name("semicondbold".into()))
}

/// What a widget showed, for the window's search: its kind (head, row, chip, switch, button,
/// part), its words, and what more it says (a switch's line, a chip's setting).
#[derive(Clone, Debug, PartialEq)]
pub struct Seen {
    pub kind: &'static str,
    pub title: String,
    pub more: String,
}

/// The search led to a widget: its words, since when (seconds of the window's clock), and whether
/// it was scrolled to already.
#[derive(Clone, Debug)]
pub struct Flash {
    pub title: String,
    pub since: f64,
    pub scrolled: bool,
    /// (Kept lit: for pictures, where the clock runs on.)
    pub steady: bool,
}

/// The gradient of the start button and of bars ("Glow": #fd8ab4 to #ffb38a, left to right), as a
/// texture a shape is filled with.
pub struct Look {
    pub glow: TextureId,
    /// What the widgets drew while `collect` is on (the tab's content, not the questions over it).
    pub seen: RefCell<Vec<Seen>>,
    pub collect: std::cell::Cell<bool>,
    /// The setting the chips drawn now belong to (for the search: a chip is found by it too).
    pub context: RefCell<String>,
    pub flash: RefCell<Option<Flash>>,
}

impl Look {
    pub fn new(ctx: &egui::Context) -> (Look, egui::TextureHandle) {
        let (a, b) = (c(PINK), c("#ffb38a"));
        let n = 64;
        let px: Vec<Color32> = (0..n)
            .map(|i| {
                let t = i as f32 / (n - 1) as f32;
                let m = |x: u8, y: u8| (x as f32 + (y as f32 - x as f32) * t).round() as u8;
                Color32::from_rgb(m(a.r(), b.r()), m(a.g(), b.g()), m(a.b(), b.b()))
            })
            .collect();
        let img = egui::ColorImage { size: [n, 1], pixels: px };
        let tex = ctx.load_texture("glow", img, egui::TextureOptions::LINEAR);
        (Look { glow: tex.id(), seen: RefCell::new(Vec::new()), collect: std::cell::Cell::new(false), context: RefCell::new(String::new()), flash: RefCell::new(None) }, tex)
    }

    /// A widget's words, for the search; and the light where the search led to it.
    pub fn mark(&self, ui: &Ui, r: Rect, kind: &'static str, title: &str, more: &str) {
        let title = title.split_whitespace().collect::<Vec<_>>().join(" ");
        if self.collect.get() && title.chars().count() >= 2 && title.chars().count() <= 90 && title.chars().any(|ch| ch.is_alphabetic()) {
            let more = if kind == "chip" { self.context.borrow().clone() } else { more.split_whitespace().collect::<Vec<_>>().join(" ") };
            let s = Seen { kind, title: title.clone(), more };
            let mut v = self.seen.borrow_mut();
            if !v.contains(&s) {
                v.push(s);
            }
        }
        let mut f = self.flash.borrow_mut();
        let Some(fl) = f.as_mut() else { return };
        if fl.title != title {
            return;
        }
        let now = ui.input(|i| i.time);
        let age = (now - fl.since) as f32;
        if !fl.steady && age > 1.8 {
            *f = None;
            return;
        }
        if !fl.scrolled {
            fl.scrolled = true;
            ui.scroll_to_rect(r, Some(egui::Align::Center));
        }
        // (Lit up three times, as the Windows launcher's flash: brighter, fainter, brighter.)
        let k = if fl.steady { 1.0 } else { 0.35 + 0.65 * (0.5 + 0.5 * (age * std::f32::consts::TAU / 0.6).cos()) };
        let p = ui.painter();
        let out = r.expand(4.0);
        p.rect_filled(out, CornerRadius::same(10), fade(c(PINK), 0.16 * k));
        p.rect_stroke(out, CornerRadius::same(10), Stroke::new(2.0, fade(c(PINK), k)), StrokeKind::Outside);
        ui.ctx().request_repaint();
    }

    pub fn glow_rect(&self, ui: &Ui, r: Rect, radius: f32, opacity: f32) {
        let shape = RectShape::filled(r, CornerRadius::same(radius as u8), Color32::WHITE.gamma_multiply(opacity)).with_texture(self.glow, Rect::from_min_max(pos2(0.0, 0.0), pos2(1.0, 1.0)));
        ui.painter().add(shape);
    }

    pub fn card(&self, ui: &Ui, r: Rect) {
        let p = ui.painter();
        p.rect_filled(r, CornerRadius::same(16), c("#f01e1428"));
        p.rect_stroke(r, CornerRadius::same(16), Stroke::new(1.0, c("#1affffff")), StrokeKind::Inside);
    }

    /// A card's heading (pink, half-narrow, 13): the height it took.
    pub fn head(&self, ui: &Ui, x: f32, y: f32, text: &str) -> f32 {
        let r = ui.painter().text(pos2(x, y - 1.0), Align2::LEFT_TOP, text, semicond(13.5), c(PINK));
        self.mark(ui, r, "head", text, "");
        19.0
    }

    /// Text wrapped at `width`: the height it took.
    pub fn para(&self, ui: &Ui, x: f32, y: f32, width: f32, text: &str, font: FontId, col: Color32) -> f32 {
        let g = ui.painter().layout(text.to_string(), font, col, width);
        let h = g.size().y;
        ui.painter().galley(pos2(x, y), g, col);
        h
    }
    pub fn text_width(&self, ui: &Ui, text: &str, font: FontId) -> f32 {
        ui.painter().layout_no_wrap(text.to_string(), font, Color32::WHITE).size().x
    }

    fn base(&self, ui: &mut Ui, r: Rect, id: &str, enabled: bool) -> Response {
        let resp = ui.interact(r, ui.id().with(id), if enabled { Sense::click() } else { Sense::hover() });
        if enabled {
            resp.clone().on_hover_cursor(CursorIcon::PointingHand)
        } else {
            resp
        }
    }

    /// The frame of a chip, a pill or a part: chosen (Sel with a pink edge) or not.
    fn chosen_frame(&self, ui: &Ui, r: Rect, radius: u8, on: bool, hovered: bool, ground: &str, op: f32) {
        let p = ui.painter();
        if on {
            p.rect_filled(r, CornerRadius::same(radius), fade(c(SEL), op));
            p.rect_stroke(r, CornerRadius::same(radius), Stroke::new(1.0, fade(c(PINK), op)), StrokeKind::Inside);
        } else {
            p.rect_filled(r, CornerRadius::same(radius), fade(c(ground), op));
            let border = if hovered { c(PINK) } else { c("#3d2c48") };
            p.rect_stroke(r, CornerRadius::same(radius), Stroke::new(1.0, fade(border, op)), StrokeKind::Inside);
        }
    }

    /// The profile's pill: a title and a line under it; chosen, it is lit.
    pub fn pill(&self, ui: &mut Ui, r: Rect, id: &str, title: &str, tag: &str, on: bool, enabled: bool) -> Response {
        let resp = self.base(ui, r, id, enabled);
        let op = if enabled { 1.0 } else { 0.45 };
        self.chosen_frame(ui, r, 10, on, resp.hovered() && enabled, "#281a35", op);
        let fg = fade(if on { Color32::WHITE } else { c("#cbbcd0") }, op);
        ui.painter().text(pos2(r.left() + 13.0, r.top() + 8.0), Align2::LEFT_TOP, title, semibold(13.5), fg);
        ui.painter().text(pos2(r.left() + 13.0, r.top() + 29.0), Align2::LEFT_TOP, tag, regular(11.0), fade(fg, 0.75));
        self.mark(ui, r, "switch", title, tag);
        resp
    }

    /// A chip: the width it takes for its text.
    pub fn chip_width(&self, ui: &Ui, text: &str) -> f32 {
        self.text_width(ui, text, regular(12.0)) + 17.0
    }
    pub fn chip(&self, ui: &mut Ui, r: Rect, id: &str, text: &str, on: bool, enabled: bool) -> Response {
        let resp = self.base(ui, r, id, enabled);
        let op = if enabled { 1.0 } else { 0.4 };
        self.chosen_frame(ui, r, 8, on, resp.hovered() && enabled, "#281a35", op);
        let fg = fade(if on { Color32::WHITE } else { c("#dacfdf") }, op);
        ui.painter().text(r.center(), Align2::CENTER_CENTER, text, regular(12.0), fg);
        self.mark(ui, r, "chip", text, "");
        resp
    }
    /// A row of chips from `x` on, wrapping at `width`: which was clicked, and the height taken.
    pub fn chips(&self, ui: &mut Ui, x: f32, y: f32, width: f32, id: &str, items: &[(String, bool)], enabled: bool) -> (Option<usize>, f32) {
        self.chips_each(ui, x, y, width, id, items, &vec![enabled; items.len()])
    }
    /// The same, each chip enabled or greyed out by itself.
    pub fn chips_each(&self, ui: &mut Ui, x: f32, y: f32, width: f32, id: &str, items: &[(String, bool)], enabled: &[bool]) -> (Option<usize>, f32) {
        let (mut cx, mut cy) = (x, y);
        let mut clicked = None;
        for (i, (text, on)) in items.iter().enumerate() {
            let w = self.chip_width(ui, text);
            if cx > x && cx + w > x + width {
                cx = x;
                cy += 31.0;
            }
            let r = Rect::from_min_size(pos2(cx, cy), vec2(w, 25.0));
            if self.chip(ui, r, &format!("{}-{}", id, i), text, *on, enabled.get(i).copied().unwrap_or(false)).clicked() {
                clicked = Some(i);
            }
            cx += w + 6.0;
        }
        (clicked, cy - y + 31.0)
    }

    /// A drop-down list from `x` on, `width` wide: the chosen item in a field with an arrow, and
    /// under it, while open, every item over everything else (a click outside closes it). For
    /// lists that grow with the PC (cards, Protons), where a row of chips would run out of its
    /// card. Which item was clicked, and the height taken.
    pub fn dropdown(&self, ui: &mut Ui, x: f32, y: f32, width: f32, id: &str, items: &[(String, bool)], enabled: bool) -> (Option<usize>, f32) {
        const ROW: f32 = 25.0;
        let r = Rect::from_min_size(pos2(x, y), vec2(width, ROW));
        let resp = self.base(ui, r, id, enabled);
        let open_id = ui.id().with(id).with("open");
        let mut open = enabled && ui.data(|d| d.get_temp::<bool>(open_id).unwrap_or(false));
        if resp.clicked() {
            open = !open;
        }
        let op = if enabled { 1.0 } else { 0.45 };
        ui.painter().rect_filled(r, CornerRadius::same(8), fade(c("#281a35"), op));
        let edge = if open || resp.hovered() { c(PINK) } else { c("#3d2c48") };
        ui.painter().rect_stroke(r, CornerRadius::same(8), Stroke::new(1.0, fade(edge, op)), StrokeKind::Inside);
        let chosen = items.iter().find(|(_, on)| *on).map(|(t, _)| t.as_str()).unwrap_or("");
        let text_room = Rect::from_min_max(pos2(r.left() + 10.0, r.top()), pos2(r.right() - 26.0, r.bottom()));
        ui.painter().with_clip_rect(text_room).text(
            pos2(text_room.left(), r.center().y),
            Align2::LEFT_CENTER,
            chosen,
            regular(12.0),
            fade(Color32::WHITE, op),
        );
        // (The arrow: a small V, as the Windows list's.)
        let m = pos2(r.right() - 16.0, r.center().y);
        let s = Stroke::new(1.6, fade(c("#cbbcd0"), op));
        let d = if open { -1.0 } else { 1.0 };
        ui.painter().line_segment([m + vec2(-4.5, -2.2 * d), m + vec2(0.0, 2.3 * d)], s);
        ui.painter().line_segment([m + vec2(0.0, 2.3 * d), m + vec2(4.5, -2.2 * d)], s);
        for (t, _) in items {
            self.mark(ui, r, "chip", t, "");
        }
        let mut clicked = None;
        if open {
            let at = pos2(x, r.bottom() + 3.0);
            let list = Rect::from_min_size(at, vec2(width, items.len() as f32 * (ROW + 3.0) + 5.0));
            let shown = egui::Area::new(ui.id().with(id).with("list"))
                .order(egui::Order::Foreground)
                .fixed_pos(at)
                .show(ui.ctx(), |ui| {
                    ui.painter().rect_filled(list, CornerRadius::same(8), c("#fa1b1224"));
                    ui.painter().rect_stroke(list, CornerRadius::same(8), Stroke::new(1.0, c("#7a5a84")), StrokeKind::Inside);
                    let mut got = None;
                    for (i, (text, on)) in items.iter().enumerate() {
                        let row = Rect::from_min_size(pos2(at.x + 3.0, at.y + 4.0 + i as f32 * (ROW + 3.0)), vec2(width - 6.0, ROW));
                        let resp = ui.interact(row, ui.id().with(id).with("item").with(i), Sense::click()).on_hover_cursor(CursorIcon::PointingHand);
                        let bg = if *on { c(SEL) } else if resp.hovered() { c("#3a2844") } else { Color32::TRANSPARENT };
                        ui.painter().rect_filled(row, CornerRadius::same(6), bg);
                        ui.painter().text(pos2(row.left() + 10.0, row.center().y), Align2::LEFT_CENTER, text, regular(12.0), if *on { Color32::WHITE } else { c("#dacfdf") });
                        if resp.clicked() {
                            got = Some(i);
                        }
                    }
                    ui.allocate_rect(list, Sense::hover());
                    got
                });
            if let Some(i) = shown.inner {
                clicked = Some(i);
                open = false;
            } else if !resp.clicked() && ui.input(|i| i.pointer.any_click()) {
                let at_pointer = ui.input(|i| i.pointer.interact_pos());
                if !at_pointer.is_some_and(|p| list.contains(p)) {
                    open = false;
                }
            }
        }
        ui.data_mut(|d| d.insert_temp(open_id, open));
        (clicked, ROW + 6.0)
    }

    /// The switch with its title and the line under it: the height it took.
    pub fn switch(&self, ui: &mut Ui, x: f32, y: f32, width: f32, id: &str, title: &str, tag: &str, on: bool, enabled: bool) -> (Response, f32) {
        let op = if enabled { 1.0 } else { 0.5 };
        let track = Rect::from_min_size(pos2(x, y + 2.0), vec2(42.0, 22.0));
        if on {
            ui.painter().rect_filled(track, CornerRadius::same(11), fade(c(PINK), op));
        } else {
            ui.painter().rect_filled(track, CornerRadius::same(11), fade(c("#2e2038"), op));
            ui.painter().rect_stroke(track, CornerRadius::same(11), Stroke::new(1.0, fade(c("#3d2c48"), op)), StrokeKind::Inside);
        }
        let tx = if on { track.right() - 10.0 } else { track.left() + 10.0 };
        ui.painter().circle_filled(pos2(tx, track.center().y), 7.0, fade(if on { Color32::WHITE } else { c("#9a8aa2") }, op));
        ui.painter().text(pos2(x + 54.0, y), Align2::LEFT_TOP, title, semibold(13.5), fade(c(FG), op));
        let h = if tag.is_empty() { 0.0 } else { self.para(ui, x + 54.0, y + 21.0, width - 54.0, tag, regular(11.0), fade(c(FG), 0.7 * op)) };
        let all = Rect::from_min_size(pos2(x, y), vec2(width, 22.0 + h));
        let resp = self.base(ui, all, id, enabled);
        self.mark(ui, all, "switch", title, tag);
        (resp, 28.0 + h)
    }

    /// A tab of the sidebar: its sign (a path of the Windows launcher's, in a box of 24) and its
    /// name in capitals; chosen, a pink tick at its left.
    pub fn nav(&self, ui: &mut Ui, r: Rect, id: &str, text: &str, icon: &str, on: bool) -> Response {
        let resp = self.base(ui, r, id, true);
        let p = ui.painter();
        if on {
            p.rect_filled(r, CornerRadius::same(10), c("#a6613d68"));
            let tick = Rect::from_center_size(pos2(r.left() + 1.5, r.center().y), vec2(3.0, 20.0));
            p.rect_filled(tick, CornerRadius::same(2), c(PINK));
        } else if resp.hovered() {
            p.rect_filled(r, CornerRadius::same(10), c("#12ffffff"));
        }
        let col = if on { c(PINK) } else { c("#8f7f96") };
        let ib = Rect::from_min_size(pos2(r.left() + 14.0, r.center().y - 9.5), vec2(19.0, 19.0));
        for line in icon_lines(icon, ib) {
            p.add(egui::Shape::line(line, Stroke::new(1.7, col)));
        }
        let fg = if on { Color32::WHITE } else if resp.hovered() { c(FG) } else { c("#b9aabf") };
        p.text(pos2(ib.right() + 14.0, r.center().y), Align2::LEFT_CENTER, text.to_uppercase(), semicond(15.5), fg);
        resp
    }

    /// A tab within a tab (the parts of PLAY): a pill, lit when chosen.
    pub fn subtab(&self, ui: &mut Ui, x: f32, y: f32, id: &str, text: &str, on: bool) -> (Response, f32) {
        let w = self.text_width(ui, text, semibold(12.5)) + 30.0;
        let r = Rect::from_min_size(pos2(x, y), vec2(w, 30.0));
        let resp = self.base(ui, r, id, true);
        self.chosen_frame(ui, r, 9, on, resp.hovered(), "#1e1428", 1.0);
        ui.painter().text(r.center(), Align2::CENTER_CENTER, text, semibold(12.5), if on { Color32::WHITE } else { c("#dacfdf") });
        (resp, w)
    }

    /// A bar of how far something is (0 to 1; None: under way, of no known length), with a text
    /// over it.
    pub fn bar(&self, ui: &Ui, r: Rect, part: Option<f32>, text: &str) {
        let p = ui.painter();
        p.rect_filled(r, CornerRadius::same((r.height() / 2.0) as u8), c("#1a1121"));
        p.rect_stroke(r, CornerRadius::same((r.height() / 2.0) as u8), Stroke::new(1.0, c("#3d2c48")), StrokeKind::Inside);
        let fill = match part {
            Some(f) => Rect::from_min_size(r.min, vec2(r.width() * f.clamp(0.0, 1.0), r.height())),
            None => {
                // (Under way: a piece that walks along.)
                let t = (ui.input(|i| i.time) * 0.5).fract() as f32;
                let w = r.width() * 0.25;
                Rect::from_min_size(pos2(r.left() + (r.width() - w) * t, r.top()), vec2(w, r.height()))
            }
        };
        if fill.width() >= 1.0 {
            self.glow_rect(ui, fill, r.height() / 2.0, 1.0);
        }
        if !text.is_empty() {
            p.text(pos2(r.left(), r.top() - 4.0), Align2::LEFT_BOTTOM, text, semibold(12.5), c(FG));
        }
    }

    pub fn quiet_width(&self, ui: &Ui, text: &str) -> f32 {
        self.text_width(ui, text, regular(12.0)) + 22.0
    }
    /// The quiet button (most buttons of the window).
    pub fn quiet(&self, ui: &mut Ui, r: Rect, id: &str, text: &str, enabled: bool) -> Response {
        let resp = self.base(ui, r, id, enabled);
        let op = if enabled { 1.0 } else { 0.45 };
        ui.painter().rect_filled(r, CornerRadius::same(9), fade(c("#281a35"), op));
        let border = if resp.hovered() && enabled { c(PINK) } else { c("#3d2c48") };
        ui.painter().rect_stroke(r, CornerRadius::same(9), Stroke::new(1.0, fade(border, op)), StrokeKind::Inside);
        ui.painter().text(r.center(), Align2::CENTER_CENTER, text, regular(12.0), fade(c(FG), op));
        self.mark(ui, r, "button", text, "");
        resp
    }
    /// Quiet buttons in a row from `x` on, wrapping at `width`: which was clicked, and the height.
    pub fn buttons(&self, ui: &mut Ui, x: f32, y: f32, width: f32, id: &str, items: &[(String, bool)]) -> (Option<usize>, f32) {
        let (mut bx, mut by) = (x, y);
        let mut clicked = None;
        for (i, (text, enabled)) in items.iter().enumerate() {
            let w = self.quiet_width(ui, text);
            if bx > x && bx + w > x + width {
                bx = x;
                by += 38.0;
            }
            if self.quiet(ui, Rect::from_min_size(pos2(bx, by), vec2(w, 31.0)), &format!("{}-{}", id, i), text, *enabled).clicked() {
                clicked = Some(i);
            }
            bx += w + 6.0;
        }
        (clicked, by - y + 38.0)
    }

    /// The ghost button (the sidebar's foot): in a rect of its own.
    pub fn ghost_in(&self, ui: &mut Ui, r: Rect, id: &str, text: &str, opacity: f32, enabled: bool) -> Response {
        let resp = self.base(ui, r, id, enabled);
        let op = if enabled { 1.0 } else { 0.45 };
        ui.painter().rect_filled(r, CornerRadius::same(8), fade(c("#99150d1c"), op));
        ui.painter().rect_stroke(r, CornerRadius::same(8), Stroke::new(1.0, fade(if resp.hovered() && enabled { c(PINK) } else { c("#55ffffff") }, op)), StrokeKind::Inside);
        ui.painter().with_clip_rect(r.shrink(2.0)).text(r.center(), Align2::CENTER_CENTER, text, regular(11.5), fade(c("#f6eef8"), opacity * op));
        resp
    }

    /// The start button: rounded, lit, with a glow around it.
    pub fn go(&self, ui: &mut Ui, r: Rect, id: &str, text: &str, enabled: bool) -> Response {
        let resp = self.base(ui, r, id, enabled);
        let op = if !enabled { 0.4 } else if resp.hovered() { 0.9 } else { 1.0 };
        let radius = (r.height() / 2.0).min(28.0);
        let shadow = egui::epaint::Shadow { offset: [0, 0], blur: 24, spread: 0, color: fade(c(PINK), 0.45 * op) };
        ui.painter().add(shadow.as_shape(r, CornerRadius::same(radius as u8)));
        self.glow_rect(ui, r, radius, op);
        ui.painter().text(r.center(), Align2::CENTER_CENTER, text, semicond_bold(19.0), fade(Color32::WHITE, op));
        resp
    }

    /// A text box: its frame drawn here, the editing egui's.
    pub fn field(&self, ui: &mut Ui, r: Rect, id: &str, text: &mut String, hint: &str) -> Response {
        ui.painter().rect_filled(r, CornerRadius::same(2), c("#1a1121"));
        ui.painter().rect_stroke(r, CornerRadius::same(2), Stroke::new(1.0, c("#3d2c48")), StrokeKind::Inside);
        let edit = egui::TextEdit::singleline(text)
            .id_salt(id)
            .frame(false)
            .font(regular(12.0))
            .text_color(c(FG))
            .margin(vec2(8.0, 6.0))
            .vertical_align(egui::Align::Center)
            .hint_text(egui::RichText::new(hint).color(fade(c(FG), 0.45)));
        ui.put(r, edit)
    }

    /// The window's own two buttons.
    pub fn frame_button(&self, ui: &mut Ui, r: Rect, id: &str, close: bool) -> Response {
        let resp = self.base(ui, r, id, true);
        let bg = if resp.hovered() { if close { c("#f0ff3d6a") } else { c("#33ffffff") } } else { c("#66150d1c") };
        ui.painter().rect_filled(r, CornerRadius::same(8), bg);
        let s = Stroke::new(1.6, c("#f6eef8"));
        let m = r.center();
        if close {
            ui.painter().line_segment([m + vec2(-5.0, -5.0), m + vec2(5.0, 5.0)], s);
            ui.painter().line_segment([m + vec2(5.0, -5.0), m + vec2(-5.0, 5.0)], s);
        } else {
            ui.painter().line_segment([m + vec2(-6.0, 4.0), m + vec2(6.0, 4.0)], s);
        }
        resp
    }

    /// A row of a list (a save, a fork, a backup): its frame, chosen or not.
    pub fn row(&self, ui: &mut Ui, r: Rect, id: &str, chosen: bool) -> Response {
        let resp = self.base(ui, r, id, true);
        let bg = if chosen { c(SEL) } else { c("#1a1121") };
        ui.painter().rect_filled(r, CornerRadius::same(8), bg);
        let border = if chosen { c(PINK) } else if resp.hovered() { c("#7a5a84") } else { c("#2c2034") };
        ui.painter().rect_stroke(r, CornerRadius::same(8), Stroke::new(1.0, border), StrokeKind::Inside);
        resp
    }
}

/// A shade from left to right as a texture: one colour, its opacity at each stop (0 to 1).
pub fn gradient(ctx: &egui::Context, name: &str, rgb: (u8, u8, u8), stops: &[(f32, u8)]) -> egui::TextureHandle {
    let n = 128;
    let px: Vec<Color32> = (0..n)
        .map(|i| {
            let t = i as f32 / (n - 1) as f32;
            let k = stops.windows(2).position(|w| t >= w[0].0 && t <= w[1].0).unwrap_or(stops.len().saturating_sub(2));
            let (a, b) = (stops[k], stops[(k + 1).min(stops.len() - 1)]);
            let f = if b.0 > a.0 { (t - a.0) / (b.0 - a.0) } else { 0.0 };
            let alpha = (a.1 as f32 + (b.1 as f32 - a.1 as f32) * f.clamp(0.0, 1.0)).round() as u8;
            Color32::from_rgba_unmultiplied(rgb.0, rgb.1, rgb.2, alpha)
        })
        .collect();
    ctx.load_texture(name, egui::ColorImage { size: [n, 1], pixels: px }, egui::TextureOptions::LINEAR)
}

/// A light as WPF's RadialGradientBrush draws it: `inner` at `centre`, nothing at the ellipse of
/// radii `radii` (within `clip`).
pub fn radial(p: &egui::Painter, clip: Rect, centre: Pos2, radii: egui::Vec2, inner: Color32) {
    let mut mesh = egui::Mesh::default();
    mesh.colored_vertex(centre, inner);
    let n = 72;
    for i in 0..=n {
        let a = i as f32 / n as f32 * std::f32::consts::TAU;
        mesh.colored_vertex(pos2(centre.x + radii.x * a.cos(), centre.y + radii.y * a.sin()), Color32::TRANSPARENT);
        if i > 0 {
            mesh.add_triangle(0, i as u32, i as u32 + 1);
        }
    }
    p.with_clip_rect(clip).add(egui::Shape::mesh(mesh));
}

/// A path of WPF's mini-language (M, L, H, V, C, A, Z; absolute only) as lines, fitted into `into`
/// as WPF's Stretch="Uniform" does: by the bounds of its points, centred.
pub fn icon_lines(path: &str, into: Rect) -> Vec<Vec<Pos2>> {
    let mut lines: Vec<Vec<Pos2>> = Vec::new();
    let mut cur = pos2(0.0, 0.0);
    let mut start = cur;
    let mut nums: Vec<f32> = Vec::new();
    let mut cmd = ' ';
    // (The numbers after each command, read as one list.)
    let mut tokens: Vec<(char, Vec<f32>)> = Vec::new();
    let mut num = String::new();
    let flush = |num: &mut String, nums: &mut Vec<f32>| {
        if !num.is_empty() {
            nums.push(num.parse().unwrap_or(0.0));
            num.clear();
        }
    };
    for ch in path.chars() {
        if ch.is_ascii_alphabetic() && ch != 'e' {
            flush(&mut num, &mut nums);
            if cmd != ' ' {
                tokens.push((cmd, std::mem::take(&mut nums)));
            }
            cmd = ch;
        } else if ch == ',' || ch.is_whitespace() {
            flush(&mut num, &mut nums);
        } else if ch == '-' && !num.is_empty() {
            flush(&mut num, &mut nums);
            num.push(ch);
        } else {
            num.push(ch);
        }
    }
    flush(&mut num, &mut nums);
    if cmd != ' ' {
        tokens.push((cmd, nums));
    }
    for (cmd, n) in tokens {
        match cmd {
            'M' => {
                for (i, xy) in n.chunks(2).enumerate() {
                    if xy.len() < 2 {
                        break;
                    }
                    cur = pos2(xy[0], xy[1]);
                    if i == 0 {
                        start = cur;
                        lines.push(vec![cur]);
                    } else if let Some(l) = lines.last_mut() {
                        l.push(cur);
                    }
                }
            }
            'L' => {
                for xy in n.chunks(2) {
                    if xy.len() == 2 {
                        cur = pos2(xy[0], xy[1]);
                        if let Some(l) = lines.last_mut() {
                            l.push(cur);
                        }
                    }
                }
            }
            'H' => {
                for x in n {
                    cur = pos2(x, cur.y);
                    if let Some(l) = lines.last_mut() {
                        l.push(cur);
                    }
                }
            }
            'V' => {
                for y in n {
                    cur = pos2(cur.x, y);
                    if let Some(l) = lines.last_mut() {
                        l.push(cur);
                    }
                }
            }
            'C' => {
                for k in n.chunks(6) {
                    if k.len() < 6 {
                        break;
                    }
                    let (p0, p1, p2, p3) = (cur, pos2(k[0], k[1]), pos2(k[2], k[3]), pos2(k[4], k[5]));
                    for s in 1..=16 {
                        let t = s as f32 / 16.0;
                        let u = 1.0 - t;
                        let x = u * u * u * p0.x + 3.0 * u * u * t * p1.x + 3.0 * u * t * t * p2.x + t * t * t * p3.x;
                        let y = u * u * u * p0.y + 3.0 * u * u * t * p1.y + 3.0 * u * t * t * p2.y + t * t * t * p3.y;
                        if let Some(l) = lines.last_mut() {
                            l.push(pos2(x, y));
                        }
                    }
                    cur = p3;
                }
            }
            'A' => {
                for k in n.chunks(7) {
                    if k.len() < 7 {
                        break;
                    }
                    let to = pos2(k[5], k[6]);
                    for q in arc_points(cur, to, k[0], k[3] != 0.0, k[4] != 0.0) {
                        if let Some(l) = lines.last_mut() {
                            l.push(q);
                        }
                    }
                    cur = to;
                }
            }
            'Z' | 'z' => {
                if let Some(l) = lines.last_mut() {
                    l.push(start);
                }
                cur = start;
            }
            _ => {}
        }
    }
    // (Fitted by the bounds of the points.)
    let mut b = Rect::NOTHING;
    for l in &lines {
        for q in l {
            b.extend_with(*q);
        }
    }
    if lines.is_empty() || (b.width() <= 0.0 && b.height() <= 0.0) {
        return lines;
    }
    let k = (into.width() / b.width().max(0.001)).min(into.height() / b.height().max(0.001));
    let off = into.center() - b.center().to_vec2() * k;
    lines.into_iter().map(|l| l.into_iter().map(|q| pos2(off.x + q.x * k, off.y + q.y * k)).collect()).collect()
}

/// The points of a circle's arc (SVG's endpoint form, both radii the same) from `a` to `b`.
fn arc_points(a: Pos2, b: Pos2, r: f32, large: bool, sweep: bool) -> Vec<Pos2> {
    let mid = pos2((a.x + b.x) / 2.0, (a.y + b.y) / 2.0);
    let d = b - a;
    let half = d.length() / 2.0;
    if half < 1e-4 {
        return vec![b];
    }
    let r = r.max(half);
    let h = (r * r - half * half).max(0.0).sqrt();
    // (The centre lies on the perpendicular through the middle; which side is by the flags.)
    let n = vec2(-d.y, d.x) / d.length();
    let sign = if large != sweep { 1.0 } else { -1.0 };
    let centre = mid + n * h * sign;
    let a0 = (a.y - centre.y).atan2(a.x - centre.x);
    let a1 = (b.y - centre.y).atan2(b.x - centre.x);
    let mut delta = a1 - a0;
    let tau = std::f32::consts::TAU;
    if sweep && delta < 0.0 {
        delta += tau;
    }
    if !sweep && delta > 0.0 {
        delta -= tau;
    }
    let steps = ((delta.abs() / tau) * 48.0).ceil().max(4.0) as usize;
    (1..=steps)
        .map(|s| {
            let t = a0 + delta * s as f32 / steps as f32;
            pos2(centre.x + r * t.cos(), centre.y + r * t.sin())
        })
        .collect()
}

/// The fonts: Noto Sans in four weights and Noto Sans Mono, with Noto's symbols and egui's own
/// emoji fonts behind them for the signs (✓ ⚠ ⓘ ▶ ★); and Barlow's narrow faces for the name,
/// the headings, the sidebar and the start button (all under the SIL Open Font License).
pub fn fonts(ctx: &egui::Context) {
    let mut f = egui::FontDefinitions::default();
    let add = |f: &mut egui::FontDefinitions, name: &str, bytes: &'static [u8]| {
        f.font_data.insert(name.into(), Arc::new(egui::FontData::from_static(bytes)));
    };
    add(&mut f, "regular", include_bytes!("../../assets/fonts/NotoSans-Regular.ttf"));
    add(&mut f, "semibold", include_bytes!("../../assets/fonts/NotoSans-SemiBold.ttf"));
    add(&mut f, "bold", include_bytes!("../../assets/fonts/NotoSans-Bold.ttf"));
    add(&mut f, "mono", include_bytes!("../../assets/fonts/NotoSansMono-Regular.ttf"));
    add(&mut f, "symbols", include_bytes!("../../assets/fonts/NotoSansSymbols-Regular.ttf"));
    add(&mut f, "symbols2", include_bytes!("../../assets/fonts/NotoSansSymbols2-Regular.ttf"));
    add(&mut f, "cond", include_bytes!("../../assets/fonts/BarlowCondensed-Bold.ttf"));
    add(&mut f, "semicond", include_bytes!("../../assets/fonts/BarlowSemiCondensed-SemiBold.ttf"));
    add(&mut f, "semicondbold", include_bytes!("../../assets/fonts/BarlowSemiCondensed-Bold.ttf"));
    let fallback: Vec<String> = f.families.get(&FontFamily::Proportional).cloned().unwrap_or_default();
    let with = |first: &str| {
        let mut v = vec![first.to_string(), "symbols".into(), "symbols2".into()];
        v.extend(fallback.iter().cloned());
        v
    };
    f.families.insert(FontFamily::Proportional, with("regular"));
    f.families.insert(FontFamily::Name("semibold".into()), with("semibold"));
    f.families.insert(FontFamily::Name("bold".into()), with("bold"));
    // (Barlow has Latin letters only: what it has not, Noto draws.)
    for (name, first) in [("cond", "cond"), ("semicond", "semicond"), ("semicondbold", "semicondbold")] {
        let mut v = vec![first.to_string(), "semibold".into(), "symbols".into(), "symbols2".into()];
        v.extend(fallback.iter().cloned());
        f.families.insert(FontFamily::Name(name.into()), v);
    }
    let mut m = vec!["mono".to_string(), "symbols".into(), "symbols2".into()];
    m.extend(fallback.iter().cloned());
    f.families.insert(FontFamily::Monospace, m);
    ctx.set_fonts(f);
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn icons_fit_their_box() {
        let into = Rect::from_min_size(pos2(10.0, 20.0), vec2(19.0, 19.0));
        for p in crate::app::NAV_ICONS {
            let lines = icon_lines(p, into);
            assert!(!lines.is_empty(), "{p}");
            for l in &lines {
                for q in l {
                    assert!(into.expand(0.05).contains(*q), "{p}: {q:?}");
                }
            }
        }
        // (The clock: a whole circle of two arcs, as wide as high.)
        let clock = icon_lines(crate::app::NAV_ICONS[6], into);
        let xs: Vec<f32> = clock.iter().flatten().map(|q| q.x).collect();
        let w = xs.iter().cloned().fold(f32::MIN, f32::max) - xs.iter().cloned().fold(f32::MAX, f32::min);
        assert!((w - 19.0).abs() < 0.5, "{w}");
    }
}
