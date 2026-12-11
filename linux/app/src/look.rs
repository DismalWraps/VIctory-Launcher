// The look: the Windows launcher's styles (launcher.ps1, Window.Resources) drawn here, by the
// same colours and measures: the card, the heading, the pill, the chip, the switch, the tab,
// the quiet and the ghost button, the start button, the text box. Everything is laid out on a
// window of 1440 x 960, as there, and drawn smaller or larger to fit.

use eframe::egui::{self, epaint::RectShape, pos2, vec2, Align2, Color32, CornerRadius, CursorIcon, FontFamily, FontId, Rect, Response, Sense, Stroke, StrokeKind, TextureId, Ui};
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

pub const FG: &str = "#f2eaff";
pub fn regular(size: f32) -> FontId {
    FontId::new(size, FontFamily::Proportional)
}
pub fn semibold(size: f32) -> FontId {
    FontId::new(size, FontFamily::Name("semibold".into()))
}
pub fn bold(size: f32) -> FontId {
    FontId::new(size, FontFamily::Name("bold".into()))
}
pub fn black(size: f32) -> FontId {
    FontId::new(size, FontFamily::Name("black".into()))
}
pub fn mono(size: f32) -> FontId {
    FontId::new(size, FontFamily::Monospace)
}

/// The gradient of every chosen thing ("Glow": #ff3d9a to #ff8a3d, left to right), as a texture
/// a shape is filled with.
pub struct Look {
    pub glow: TextureId,
}

impl Look {
    pub fn new(ctx: &egui::Context) -> (Look, egui::TextureHandle) {
        let (a, b) = (c("#ff3d9a"), c("#ff8a3d"));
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
        (Look { glow: tex.id() }, tex)
    }

    pub fn glow_rect(&self, ui: &Ui, r: Rect, radius: f32, opacity: f32) {
        let shape = RectShape::filled(r, CornerRadius::same(radius as u8), Color32::WHITE.gamma_multiply(opacity)).with_texture(self.glow, Rect::from_min_max(pos2(0.0, 0.0), pos2(1.0, 1.0)));
        ui.painter().add(shape);
    }

    pub fn card(&self, ui: &Ui, r: Rect) {
        let p = ui.painter();
        p.rect_filled(r, CornerRadius::same(14), c("#e6120a26"));
        p.rect_stroke(r, CornerRadius::same(14), Stroke::new(1.0, c("#44c9a6ff")), StrokeKind::Inside);
    }

    /// A card's heading (pink, bold, 11): the height it took.
    pub fn head(&self, ui: &Ui, x: f32, y: f32, text: &str) -> f32 {
        ui.painter().text(pos2(x, y), Align2::LEFT_TOP, text, bold(11.0), c("#ff8ac0"));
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

    /// The profile's pill: a title and a line under it; chosen, it glows.
    pub fn pill(&self, ui: &mut Ui, r: Rect, id: &str, title: &str, tag: &str, on: bool, enabled: bool) -> Response {
        let resp = self.base(ui, r, id, enabled);
        let op = if enabled { 1.0 } else { 0.45 };
        if on {
            self.glow_rect(ui, r, 10.0, op);
            ui.painter().rect_stroke(r, CornerRadius::same(10), Stroke::new(1.0, fade(c("#ffb27a"), op)), StrokeKind::Inside);
        } else {
            ui.painter().rect_filled(r, CornerRadius::same(10), fade(c("#1e1338"), op));
            let border = if resp.hovered() && enabled { c("#ff5ea8") } else { c("#4a2f7a") };
            ui.painter().rect_stroke(r, CornerRadius::same(10), Stroke::new(1.0, fade(border, op)), StrokeKind::Inside);
        }
        let fg = fade(if on { Color32::WHITE } else { c("#cdbdf0") }, op);
        ui.painter().text(pos2(r.left() + 13.0, r.top() + 8.0), Align2::LEFT_TOP, title, semibold(13.5), fg);
        ui.painter().text(pos2(r.left() + 13.0, r.top() + 29.0), Align2::LEFT_TOP, tag, regular(11.0), fade(fg, 0.75));
        resp
    }

    /// A chip: the width it takes for its text.
    pub fn chip_width(&self, ui: &Ui, text: &str) -> f32 {
        self.text_width(ui, text, regular(12.0)) + 17.0
    }
    pub fn chip(&self, ui: &mut Ui, r: Rect, id: &str, text: &str, on: bool, enabled: bool) -> Response {
        let resp = self.base(ui, r, id, enabled);
        let op = if enabled { 1.0 } else { 0.4 };
        if on {
            self.glow_rect(ui, r, 8.0, op);
            ui.painter().rect_stroke(r, CornerRadius::same(8), Stroke::new(1.0, fade(c("#ffb27a"), op)), StrokeKind::Inside);
        } else {
            ui.painter().rect_filled(r, CornerRadius::same(8), fade(c("#241643"), op));
            let border = if resp.hovered() && enabled { c("#ff5ea8") } else { c("#4a2f7a") };
            ui.painter().rect_stroke(r, CornerRadius::same(8), Stroke::new(1.0, fade(border, op)), StrokeKind::Inside);
        }
        let fg = fade(if on { Color32::WHITE } else { c("#d8caf5") }, op);
        ui.painter().text(r.center(), Align2::CENTER_CENTER, text, regular(12.0), fg);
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
    /// under it, while open, every item as a chip over everything else (a click outside closes it).
    /// For lists that grow with the PC (cards, Protons), where a row of chips would run out of its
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
        ui.painter().rect_filled(r, CornerRadius::same(8), fade(c("#1e1338"), op));
        let edge = if open || resp.hovered() { c("#ff8ac0") } else { c("#4a2f7a") };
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
        ui.painter().text(pos2(r.right() - 13.0, r.center().y), Align2::CENTER_CENTER, if open { "▴" } else { "▾" }, regular(12.0), fade(c("#ffb27a"), op));
        let mut clicked = None;
        if open {
            let at = pos2(x, r.bottom() + 3.0);
            let list = Rect::from_min_size(at, vec2(width, items.len() as f32 * (ROW + 3.0) + 5.0));
            let shown = egui::Area::new(ui.id().with(id).with("list"))
                .order(egui::Order::Foreground)
                .fixed_pos(at)
                .show(ui.ctx(), |ui| {
                    ui.painter().rect_filled(list, CornerRadius::same(10), c("#0c0719"));
                    ui.painter().rect_stroke(list, CornerRadius::same(10), Stroke::new(1.0, c("#4a2f7a")), StrokeKind::Inside);
                    let mut got = None;
                    for (i, (text, on)) in items.iter().enumerate() {
                        let row = Rect::from_min_size(pos2(at.x + 3.0, at.y + 4.0 + i as f32 * (ROW + 3.0)), vec2(width - 6.0, ROW));
                        if self.chip(ui, row, &format!("{id}-item-{i}"), text, *on, true).clicked() {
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
            self.glow_rect(ui, track, 11.0, op);
        } else {
            ui.painter().rect_filled(track, CornerRadius::same(11), fade(c("#2a1b4d"), op));
            ui.painter().rect_stroke(track, CornerRadius::same(11), Stroke::new(1.0, fade(c("#4a2f7a"), op)), StrokeKind::Inside);
        }
        let tx = if on { track.right() - 10.0 } else { track.left() + 10.0 };
        ui.painter().circle_filled(pos2(tx, track.center().y), 7.0, fade(if on { Color32::WHITE } else { c("#9d8ac7") }, op));
        ui.painter().text(pos2(x + 54.0, y), Align2::LEFT_TOP, title, semibold(13.5), fade(c(FG), op));
        let h = if tag.is_empty() { 0.0 } else { self.para(ui, x + 54.0, y + 21.0, width - 54.0, tag, regular(11.0), fade(c(FG), 0.7 * op)) };
        let all = Rect::from_min_size(pos2(x, y), vec2(width, 22.0 + h));
        let resp = self.base(ui, all, id, enabled);
        (resp, 28.0 + h)
    }

    /// A tab of the window.
    pub fn tab(&self, ui: &mut Ui, x: f32, bottom: f32, id: &str, text: &str, on: bool) -> (Response, f32) {
        let w = self.text_width(ui, text, bold(13.0)) + 40.0;
        let r = Rect::from_min_max(pos2(x, bottom - 34.0), pos2(x + w, bottom));
        let resp = self.base(ui, r, id, true);
        if on {
            self.glow_rect(ui, r, 10.0, 1.0);
            ui.painter().rect_stroke(r, CornerRadius::same(10), Stroke::new(1.0, c("#ffb27a")), StrokeKind::Inside);
        } else {
            ui.painter().rect_filled(r, CornerRadius::same(10), c("#c00c0719"));
            ui.painter().rect_stroke(r, CornerRadius::same(10), Stroke::new(1.0, if resp.hovered() { c("#ff8ac0") } else { c("#55ffffff") }), StrokeKind::Inside);
        }
        ui.painter().text(r.center(), Align2::CENTER_CENTER, text, bold(13.0), if on { Color32::WHITE } else { c("#e6dcff") });
        (resp, w)
    }

    /// A tab within a tab (the parts of PLAY): smaller than the window's, the same glow.
    pub fn subtab(&self, ui: &mut Ui, x: f32, y: f32, id: &str, text: &str, on: bool) -> (Response, f32) {
        let w = self.text_width(ui, text, semibold(12.5)) + 28.0;
        let r = Rect::from_min_size(pos2(x, y), vec2(w, 30.0));
        let resp = self.base(ui, r, id, true);
        if on {
            self.glow_rect(ui, r, 9.0, 1.0);
            ui.painter().rect_stroke(r, CornerRadius::same(9), Stroke::new(1.0, c("#ffb27a")), StrokeKind::Inside);
        } else {
            ui.painter().rect_filled(r, CornerRadius::same(9), c("#d0120a26"));
            ui.painter().rect_stroke(r, CornerRadius::same(9), Stroke::new(1.0, if resp.hovered() { c("#ff8ac0") } else { c("#4a2f7a") }), StrokeKind::Inside);
        }
        ui.painter().text(r.center(), Align2::CENTER_CENTER, text, semibold(12.5), if on { Color32::WHITE } else { c("#d8caf5") });
        (resp, w)
    }

    /// A bar of how far something is (0 to 1; None: under way, of no known length), with a text
    /// over it.
    pub fn bar(&self, ui: &Ui, r: Rect, part: Option<f32>, text: &str) {
        let p = ui.painter();
        p.rect_filled(r, CornerRadius::same((r.height() / 2.0) as u8), c("#241643"));
        p.rect_stroke(r, CornerRadius::same((r.height() / 2.0) as u8), Stroke::new(1.0, c("#4a2f7a")), StrokeKind::Inside);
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
        ui.painter().rect_filled(r, CornerRadius::same(9), fade(c("#1e1338"), op));
        let border = if resp.hovered() && enabled { c("#ff5ea8") } else { c("#4a2f7a") };
        ui.painter().rect_stroke(r, CornerRadius::same(9), Stroke::new(1.0, fade(border, op)), StrokeKind::Inside);
        ui.painter().text(r.center(), Align2::CENTER_CENTER, text, regular(12.0), fade(c(FG), op));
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

    /// The ghost button of the window's top row.
    pub fn ghost(&self, ui: &mut Ui, right: f32, y: f32, id: &str, text: &str, opacity: f32) -> (Response, f32) {
        let w = self.text_width(ui, text, regular(11.5)) + 20.0;
        let r = Rect::from_min_size(pos2(right - w, y), vec2(w, 26.0));
        let resp = self.base(ui, r, id, true);
        ui.painter().rect_filled(r, CornerRadius::same(8), c("#990c0719"));
        ui.painter().rect_stroke(r, CornerRadius::same(8), Stroke::new(1.0, if resp.hovered() { c("#ff8ac0") } else { c("#55ffffff") }), StrokeKind::Inside);
        ui.painter().text(r.center(), Align2::CENTER_CENTER, text, regular(11.5), fade(c("#f6e9ff"), opacity));
        (resp, w)
    }

    /// The start button.
    pub fn go(&self, ui: &mut Ui, r: Rect, id: &str, text: &str, enabled: bool) -> Response {
        let resp = self.base(ui, r, id, enabled);
        let op = if !enabled { 0.4 } else if resp.hovered() { 0.88 } else { 1.0 };
        self.glow_rect(ui, r, 12.0, op);
        ui.painter().text(r.center(), Align2::CENTER_CENTER, text, bold(17.0), fade(Color32::WHITE, op));
        resp
    }

    /// A text box: its frame drawn here, the editing egui's.
    pub fn field(&self, ui: &mut Ui, r: Rect, id: &str, text: &mut String, hint: &str) -> Response {
        ui.painter().rect_filled(r, CornerRadius::same(2), c("#1a1030"));
        ui.painter().rect_stroke(r, CornerRadius::same(2), Stroke::new(1.0, c("#4a2f7a")), StrokeKind::Inside);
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
        let bg = if resp.hovered() { if close { c("#f0ff3d6a") } else { c("#33ffffff") } } else { c("#660c0719") };
        ui.painter().rect_filled(r, CornerRadius::same(8), bg);
        let s = Stroke::new(1.6, c("#f6e9ff"));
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
        let bg = if chosen { c("#3a1f66") } else { c("#1a1030") };
        ui.painter().rect_filled(r, CornerRadius::same(8), bg);
        let border = if chosen { c("#ff5ea8") } else if resp.hovered() { c("#7a4fb0") } else { c("#2f1d52") };
        ui.painter().rect_stroke(r, CornerRadius::same(8), Stroke::new(1.0, border), StrokeKind::Inside);
        resp
    }
}

/// The fonts: Noto Sans in four weights and Noto Sans Mono (SIL Open Font License), with Noto's
/// symbols and egui's own emoji fonts behind them for the signs (✓ ⚠ ⓘ ▶ ★).
pub fn fonts(ctx: &egui::Context) {
    let mut f = egui::FontDefinitions::default();
    let add = |f: &mut egui::FontDefinitions, name: &str, bytes: &'static [u8]| {
        f.font_data.insert(name.into(), Arc::new(egui::FontData::from_static(bytes)));
    };
    add(&mut f, "regular", include_bytes!("../../assets/fonts/NotoSans-Regular.ttf"));
    add(&mut f, "semibold", include_bytes!("../../assets/fonts/NotoSans-SemiBold.ttf"));
    add(&mut f, "bold", include_bytes!("../../assets/fonts/NotoSans-Bold.ttf"));
    add(&mut f, "black", include_bytes!("../../assets/fonts/NotoSans-Black.ttf"));
    add(&mut f, "mono", include_bytes!("../../assets/fonts/NotoSansMono-Regular.ttf"));
    add(&mut f, "symbols", include_bytes!("../../assets/fonts/NotoSansSymbols-Regular.ttf"));
    add(&mut f, "symbols2", include_bytes!("../../assets/fonts/NotoSansSymbols2-Regular.ttf"));
    let fallback: Vec<String> = f.families.get(&FontFamily::Proportional).cloned().unwrap_or_default();
    let with = |first: &str| {
        let mut v = vec![first.to_string(), "symbols".into(), "symbols2".into()];
        v.extend(fallback.iter().cloned());
        v
    };
    f.families.insert(FontFamily::Proportional, with("regular"));
    f.families.insert(FontFamily::Name("semibold".into()), with("semibold"));
    f.families.insert(FontFamily::Name("bold".into()), with("bold"));
    f.families.insert(FontFamily::Name("black".into()), with("black"));
    let mut m = vec!["mono".to_string(), "symbols".into(), "symbols2".into()];
    m.extend(fallback.iter().cloned());
    f.families.insert(FontFamily::Monospace, m);
    ctx.set_fonts(f);
}
