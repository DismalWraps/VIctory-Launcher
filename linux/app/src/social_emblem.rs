// A crew's emblem, as the session server keeps it (JSON, format 1) and as both launchers draw
// it: a background shape, up to 8 layers of simple shapes, and up to four letters or digits.
// Drawn on a box of 100 x 100 (the centre at 50, 50), scaled to where it is shown.
// GPL-3.0-or-later.

use eframe::egui::{self, pos2, vec2, Color32, Pos2, Rect, Shape, Stroke};
use serde::{Deserialize, Serialize};

#[derive(Serialize, Deserialize, Clone, Debug, PartialEq)]
pub struct Emblem {
    pub v: u8,
    pub background: Background,
    #[serde(default)]
    pub layers: Vec<Layer>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub text: Option<EmblemText>,
}
#[derive(Serialize, Deserialize, Clone, Debug, PartialEq)]
pub struct Background {
    pub shape: u8,
    pub color: String,
}
#[derive(Serialize, Deserialize, Clone, Debug, PartialEq)]
pub struct Layer {
    pub shape: u8,
    pub color: String,
    pub x: i16,
    pub y: i16,
    pub scale: u16,
    #[serde(default)]
    pub rotation: u16,
    #[serde(default)]
    pub flip: bool,
}
#[derive(Serialize, Deserialize, Clone, Debug, PartialEq)]
pub struct EmblemText {
    pub value: String,
    pub color: String,
    #[serde(default)]
    pub font: u8,
}

pub const MAX_LAYERS: usize = 8;
/// The shapes the editor offers (the server takes 0–15 and 0–63; the rest is drawn as the first).
pub const BACKGROUNDS: u8 = 8;
pub const LAYER_SHAPES: u8 = 12;
pub const PALETTE: [&str; 16] = [
    "#1E1E1E", "#FFFFFF", "#9E9E9E", "#E53935", "#FF7043", "#FFB300", "#FDD835", "#7CB342", "#2E7D32", "#26C6DA", "#1E88E5", "#3949AB", "#8E24AA", "#EC407A", "#FD8AB4", "#6D4C41",
];

impl Emblem {
    /// A new crew's: its tag on a dark disc.
    pub fn default_for(tag: &str) -> Emblem {
        Emblem { v: 1, background: Background { shape: 0, color: "#1E1E1E".into() }, layers: Vec::new(), text: Some(EmblemText { value: tag.to_string(), color: "#FFFFFF".into(), font: 0 }) }
    }
    pub fn from_json(v: &serde_json::Value) -> Option<Emblem> {
        serde_json::from_value(v.clone()).ok()
    }
    pub fn to_json(&self) -> serde_json::Value {
        serde_json::to_value(self).unwrap_or(serde_json::Value::Null)
    }
    /// Kept within what the server takes.
    pub fn clamp(&mut self) {
        self.v = 1;
        self.background.shape = self.background.shape.min(15);
        self.layers.truncate(MAX_LAYERS);
        for l in &mut self.layers {
            l.shape = l.shape.min(63);
            l.x = l.x.clamp(-100, 100);
            l.y = l.y.clamp(-100, 100);
            l.scale = l.scale.clamp(10, 200);
            l.rotation %= 360;
        }
        if let Some(t) = &mut self.text {
            t.value = t.value.to_ascii_uppercase().chars().filter(|c| c.is_ascii_alphanumeric()).take(4).collect();
            t.font = t.font.min(3);
        }
    }
}

/// "#RRGGBB" as a colour (anything else: grey).
pub fn colour(s: &str) -> Color32 {
    let h = s.trim_start_matches('#');
    if h.len() == 6 && h.chars().all(|c| c.is_ascii_hexdigit()) {
        let n = u32::from_str_radix(h, 16).unwrap_or(0x808080);
        Color32::from_rgb((n >> 16) as u8, (n >> 8) as u8, n as u8)
    } else {
        Color32::GRAY
    }
}
pub fn colour_ok(s: &str) -> bool {
    s.len() == 7 && s.starts_with('#') && s[1..].chars().all(|c| c.is_ascii_hexdigit())
}

fn regular(n: usize, r: f32, start_deg: f32) -> Vec<(f32, f32)> {
    (0..n).map(|i| {
        let a = (start_deg + 360.0 * i as f32 / n as f32).to_radians();
        (r * a.cos(), r * a.sin())
    }).collect()
}
fn star(points: usize, outer: f32, inner: f32) -> Vec<(f32, f32)> {
    (0..points * 2).map(|i| {
        let r = if i % 2 == 0 { outer } else { inner };
        let a = (-90.0 + 180.0 * i as f32 / points as f32).to_radians();
        (r * a.cos(), r * a.sin())
    }).collect()
}
fn circle(r: f32) -> Vec<(f32, f32)> {
    regular(48, r, 0.0)
}

/// A background's outline on the 100 box, around (0, 0).
pub fn background_outline(shape: u8) -> Vec<(f32, f32)> {
    match shape {
        1 => vec![(-46.0, -46.0), (46.0, -46.0), (46.0, 46.0), (-46.0, 46.0)],
        2 => {
            // (A square of 4..96 with corners of 16.)
            let mut v = Vec::new();
            for (cx, cy, start) in [(30.0, -30.0, -90.0f32), (30.0, 30.0, 0.0), (-30.0, 30.0, 90.0), (-30.0, -30.0, 180.0)] {
                for k in 0..=8 {
                    let a = (start + 90.0 * k as f32 / 8.0).to_radians();
                    v.push((cx + 16.0 * a.cos(), cy + 16.0 * a.sin()));
                }
            }
            v
        }
        3 => {
            // (M 10,8 H 90 V 50 Q 90,82 50,96 Q 10,82 10,50 Z, around the centre.)
            let mut v = vec![(-40.0, -42.0), (40.0, -42.0), (40.0, 0.0)];
            let q = |p0: (f32, f32), c: (f32, f32), p1: (f32, f32), t: f32| {
                let u = 1.0 - t;
                (u * u * p0.0 + 2.0 * u * t * c.0 + t * t * p1.0, u * u * p0.1 + 2.0 * u * t * c.1 + t * t * p1.1)
            };
            for k in 1..=10 {
                v.push(q((40.0, 0.0), (40.0, 32.0), (0.0, 46.0), k as f32 / 10.0));
            }
            for k in 1..=10 {
                v.push(q((0.0, 46.0), (-40.0, 32.0), (-40.0, 0.0), k as f32 / 10.0));
            }
            v
        }
        4 => regular(6, 48.0, -90.0),
        5 => regular(4, 48.0, -90.0),
        6 => regular(8, 48.0, -67.5),
        7 => star(12, 48.0, 40.0),
        _ => circle(48.0),
    }
}

/// A layer's shape as polygons of a size of 1 (around 0, 0); a ring and a crescent are two
/// outlines (the second is cut out: drawn in the background's colour).
pub fn layer_outline(shape: u8) -> (Vec<(f32, f32)>, Option<Vec<(f32, f32)>>) {
    let rect = |w: f32, h: f32| vec![(-w / 2.0, -h / 2.0), (w / 2.0, -h / 2.0), (w / 2.0, h / 2.0), (-w / 2.0, h / 2.0)];
    match shape {
        1 => (rect(1.0, 1.0), None),
        2 => (vec![(0.0, -0.5), (0.5, 0.43), (-0.5, 0.43)], None),
        3 => (regular(4, 0.5, -90.0), None),
        4 => (star(5, 0.5, 0.2), None),
        5 => (circle(0.5), Some(circle(0.32))),
        6 => (rect(1.0, 0.22), None),
        7 => {
            let t = 0.14;
            (vec![(-t, -0.5), (t, -0.5), (t, -t), (0.5, -t), (0.5, t), (t, t), (t, 0.5), (-t, 0.5), (-t, t), (-0.5, t), (-0.5, -t), (-t, -t)], None)
        }
        8 => (vec![(0.0, -0.3), (0.5, 0.2), (0.5, 0.45), (0.0, -0.05), (-0.5, 0.45), (-0.5, 0.2)], None),
        9 => (regular(6, 0.5, -90.0), None),
        10 => (circle(0.5), Some(circle(0.5).into_iter().map(|(x, y)| (x + 0.25, y)).collect())),
        11 => (vec![(0.1, -0.5), (-0.3, 0.05), (0.0, 0.05), (-0.1, 0.5), (0.3, -0.1), (0.0, -0.1)], None),
        _ => (circle(0.5), None),
    }
}

/// A layer's polygon placed: centre (50 + x/2, 50 + y/2), size 40 × scale / 100, turned
/// clockwise, mirrored where flipped.
pub fn place(points: &[(f32, f32)], l: &Layer) -> Vec<(f32, f32)> {
    let size = 40.0 * l.scale as f32 / 100.0;
    let (cx, cy) = (50.0 + l.x as f32 / 2.0, 50.0 + l.y as f32 / 2.0);
    let a = (l.rotation as f32).to_radians();
    points
        .iter()
        .map(|(x, y)| {
            let x = if l.flip { -x } else { *x } * size;
            let y = y * size;
            (cx + x * a.cos() - y * a.sin(), cy + x * a.sin() + y * a.cos())
        })
        .collect()
}

/// A polygon filled, cut into triangles from its centre (the shapes here are star-shaped around it).
fn fill(p: &egui::Painter, pts: &[Pos2], col: Color32) {
    if pts.len() < 3 {
        return;
    }
    let c = pos2(pts.iter().map(|q| q.x).sum::<f32>() / pts.len() as f32, pts.iter().map(|q| q.y).sum::<f32>() / pts.len() as f32);
    let mut mesh = egui::epaint::Mesh::default();
    mesh.colored_vertex(c, col);
    for q in pts {
        mesh.colored_vertex(*q, col);
    }
    let n = pts.len() as u32;
    for i in 0..n {
        mesh.add_triangle(0, 1 + i, 1 + (i + 1) % n);
    }
    p.add(Shape::mesh(mesh));
}

/// The emblem drawn into `r` (a square).
pub fn draw(p: &egui::Painter, r: Rect, e: &Emblem) {
    let k = r.width().min(r.height()) / 100.0;
    let o = r.center() - vec2(50.0 * k, 50.0 * k);
    let at = |x: f32, y: f32| pos2(o.x + x * k, o.y + y * k);
    let bg = colour(&e.background.color);
    let outline: Vec<Pos2> = background_outline(if e.background.shape < BACKGROUNDS { e.background.shape } else { 0 }).iter().map(|(x, y)| at(50.0 + x, 50.0 + y)).collect();
    fill(p, &outline, bg);
    p.add(Shape::closed_line(outline.clone(), Stroke::new(1.0, Color32::from_white_alpha(40))));
    let clip = p.with_clip_rect(r);
    for l in e.layers.iter().take(MAX_LAYERS) {
        let (a, cut) = layer_outline(if l.shape < LAYER_SHAPES { l.shape } else { 0 });
        let pts: Vec<Pos2> = place(&a, l).iter().map(|(x, y)| at(*x, *y)).collect();
        if l.shape == 7 || l.shape == 8 || l.shape == 11 || l.shape == 2 {
            // (Shapes not star-shaped from their middle: cut into ears.)
            fill_any(&clip, &pts, colour(&l.color));
        } else {
            fill(&clip, &pts, colour(&l.color));
        }
        if let Some(cut) = cut {
            let pts: Vec<Pos2> = place(&cut, l).iter().map(|(x, y)| at(*x, *y)).collect();
            fill(&clip, &pts, bg);
        }
    }
    if let Some(t) = &e.text {
        if !t.value.is_empty() {
            let font = match t.font {
                1 => crate::look::cond(30.0 * k),
                2 => egui::FontId::proportional(30.0 * k),
                3 => crate::look::mono(26.0 * k),
                _ => crate::look::bold(28.0 * k),
            };
            clip.text(at(50.0, 52.0), egui::Align2::CENTER_CENTER, &t.value, font, colour(&t.color));
        }
    }
}

/// Any simple polygon filled (ear clipping).
fn fill_any(p: &egui::Painter, pts: &[Pos2], col: Color32) {
    let mut idx: Vec<usize> = (0..pts.len()).collect();
    let area: f32 = (0..pts.len()).map(|i| {
        let (a, b) = (pts[i], pts[(i + 1) % pts.len()]);
        a.x * b.y - b.x * a.y
    }).sum();
    if area < 0.0 {
        idx.reverse();
    }
    let mut mesh = egui::epaint::Mesh::default();
    for q in pts {
        mesh.colored_vertex(*q, col);
    }
    let cross = |a: Pos2, b: Pos2, c: Pos2| (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x);
    let inside = |p0: Pos2, a: Pos2, b: Pos2, c: Pos2| cross(a, b, p0) >= 0.0 && cross(b, c, p0) >= 0.0 && cross(c, a, p0) >= 0.0;
    let mut guard = 0;
    while idx.len() > 3 && guard < 500 {
        guard += 1;
        let n = idx.len();
        let mut cut = false;
        for i in 0..n {
            let (ia, ib, ic) = (idx[(i + n - 1) % n], idx[i], idx[(i + 1) % n]);
            let (a, b, c) = (pts[ia], pts[ib], pts[ic]);
            if cross(a, b, c) <= 0.0 {
                continue;
            }
            if idx.iter().any(|&j| j != ia && j != ib && j != ic && inside(pts[j], a, b, c)) {
                continue;
            }
            mesh.add_triangle(ia as u32, ib as u32, ic as u32);
            idx.remove(i);
            cut = true;
            break;
        }
        if !cut {
            break;
        }
    }
    if idx.len() == 3 {
        mesh.add_triangle(idx[0] as u32, idx[1] as u32, idx[2] as u32);
    }
    p.add(Shape::mesh(mesh));
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_servers_format() {
        let v = serde_json::json!({ "v": 1, "background": { "shape": 3, "color": "#102030" }, "layers": [{ "shape": 10, "color": "#FFAA00", "x": -20, "y": 40, "scale": 80, "rotation": 45 }], "text": { "value": "VICE", "color": "#FFFFFF", "font": 1 } });
        let e = Emblem::from_json(&v).unwrap();
        assert_eq!(e.layers[0].scale, 80);
        assert!(!e.layers[0].flip);
        let back = e.to_json();
        assert_eq!(back["layers"][0]["rotation"], 45);
        assert_eq!(back["text"]["value"], "VICE");
        let d = Emblem::default_for("SUN").to_json();
        assert_eq!(d, serde_json::json!({ "v": 1, "background": { "shape": 0, "color": "#1E1E1E" }, "layers": [], "text": { "value": "SUN", "color": "#FFFFFF", "font": 0 } }));
        let mut e = e;
        e.layers[0].x = 300;
        e.text.as_mut().unwrap().value = "vice-5".into();
        e.clamp();
        assert_eq!(e.layers[0].x, 100);
        assert_eq!(e.text.unwrap().value, "VICE");
        assert!(colour_ok("#A0b0C0") && !colour_ok("red"));
        assert_eq!(colour("#FF0080"), Color32::from_rgb(255, 0, 128));
    }

    #[test]
    fn layers_are_placed_as_both_launchers_place_them() {
        let l = Layer { shape: 1, color: "#000000".into(), x: 20, y: -40, scale: 50, rotation: 90, flip: false };
        let p = place(&[(0.5, 0.0)], &l);
        // (Size 20, centre 60,30; turned 90° clockwise: right becomes down.)
        assert!((p[0].0 - 60.0).abs() < 0.01 && (p[0].1 - 40.0).abs() < 0.01, "{:?}", p);
        let f = Layer { flip: true, rotation: 0, ..l };
        assert!((place(&[(0.5, 0.0)], &f)[0].0 - 50.0).abs() < 0.01);
    }
}
