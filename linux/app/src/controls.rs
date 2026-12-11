// The bindings of the controls, edited in the window (CONTROLS), as Palmline lists what can be
// bound (`palmline controls --list`, its docs/controls-list.md): the actions of keyboard and
// mouse in their groups, each with two keys or mouse buttons; the pad as a remap of the buttons
// in the player's hands onto the buttons the game sees; the file's options.
// The player only clicks and presses; there is no file to edit. What differs from Palmline's
// defaults is kept in the launcher's data folder (controls/bindings.json); for a start it is
// written to controls/palmline-controls.ini there, only for Palmline to read
// (PALMLINE_CONTROLS_INI=<that file>, as Windows sees it), never shown.
// A controller is read for the capture directly from the kernel (evdev: /dev/input/event*, the
// devices the desktop gives the user), so that no library is needed for it.

use serde::{Deserialize, Serialize};
use std::collections::BTreeMap;
use std::path::Path;

#[derive(Clone, Debug, Default, PartialEq)]
pub struct Group {
    pub id: String,
    pub en: String,
    pub de: String,
}
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Action {
    pub id: String,
    pub group: String,
    pub en: String,
    pub de: String,
    /// The default key and the default mouse button ('' where none).
    pub key: String,
    pub mouse: String,
    /// The pad buttons the action presses in the game (several: pressed together).
    pub pad: Vec<String>,
    /// Older names the file reads for it.
    pub aliases: Vec<String>,
}
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Key {
    pub name: String,
    pub vk: u8,
    pub aliases: Vec<String>,
    pub mouse: bool,
}
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Pad {
    pub id: String,
    pub xbox: String,
    pub ps: String,
    pub en: String,
    pub de: String,
    /// The other names the file reads (PlayStation's among them).
    pub aliases: Vec<String>,
}
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Opt {
    pub id: String,
    /// `main` (with the actions) or `pad` (under [pad]).
    pub section: String,
    /// `bool`, `number:<min>:<max>` or `choice:<a>,<b>,…`.
    pub kind: String,
    pub default: String,
    pub en: String,
    pub de: String,
}
/// What Palmline says can be bound.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct List {
    pub groups: Vec<Group>,
    pub actions: Vec<Action>,
    pub keys: Vec<Key>,
    pub pads: Vec<Pad>,
    pub options: Vec<Opt>,
    /// The word that unbinds (`none`), and the others the file reads.
    pub unbind: String,
    pub unbind_words: Vec<String>,
}
pub fn pick<'a>(lang: &str, de: &'a str, en: &'a str) -> &'a str {
    if lang == "de" && !de.is_empty() { de } else { en }
}
impl List {
    /// A key or mouse button by its name or one of its other names, as the file writes it.
    pub fn key(&self, name: &str) -> Option<&Key> {
        let n = name.to_ascii_lowercase();
        self.keys.iter().find(|k| k.name.to_ascii_lowercase() == n || k.aliases.iter().any(|a| a.to_ascii_lowercase() == n))
    }
    pub fn is_mouse(&self, name: &str) -> bool {
        self.key(name).map(|k| k.mouse).unwrap_or(false)
    }
    pub fn action(&self, id: &str) -> Option<&Action> {
        self.actions.iter().find(|a| a.id == id)
    }
    pub fn pad(&self, id: &str) -> Option<&Pad> {
        self.pads.iter().find(|p| p.id == id)
    }
    pub fn option(&self, id: &str) -> Option<&Opt> {
        self.options.iter().find(|o| o.id == id)
    }
}

/// The list as Palmline prints it, kept with the launcher: used until the Palmline in use gives
/// its own (a build without `controls --list` gets no file).
pub const STAND_IN: &str = include_str!("../../assets/palmline-controls-list.txt");

/// Palmline's list read from what it said (lines of the runner's before it are passed over);
/// None where it is not one, of another version, or cut off (no `end`).
pub fn read_list(text: &str) -> Option<List> {
    let mut l = List { unbind: "none".into(), ..Default::default() };
    let (mut started, mut ended) = (false, false);
    let opt = |s: &str| if s == "-" { String::new() } else { s.to_string() };
    let words = |s: &str| if s == "-" { Vec::new() } else { s.split(' ').filter(|x| !x.is_empty()).map(String::from).collect() };
    let mut groups: Vec<(u32, Group)> = Vec::new();
    let mut actions: Vec<(usize, u32, Action)> = Vec::new();
    for line in text.lines() {
        let line = line.trim_end_matches('\r');
        let f: Vec<&str> = line.split('\t').collect();
        if !started {
            if f.len() >= 2 && f[0].trim_start_matches('\u{feff}') == "palmline-controls" {
                if f[1].trim() != "1" {
                    return None;
                }
                started = true;
            }
            continue;
        }
        match f[0] {
            "group" if f.len() >= 5 => groups.push((f[2].parse().unwrap_or(0), Group { id: f[1].into(), en: f[3].into(), de: f[4].into() })),
            "action" if f.len() >= 10 => {
                let a = Action {
                    id: f[1].into(),
                    group: f[2].into(),
                    en: f[4].into(),
                    de: f[5].into(),
                    key: opt(f[6]),
                    mouse: opt(f[7]),
                    pad: if f[8] == "-" { Vec::new() } else { f[8].split('+').map(String::from).collect() },
                    aliases: f.get(9).copied().map(words).unwrap_or_default(),
                };
                actions.push((actions.len(), f[3].parse().unwrap_or(0), a));
            }
            "key" | "mouse" if f.len() >= 4 => {
                let Ok(vk) = u8::from_str_radix(f[2].trim_start_matches("0x"), 16) else { continue };
                l.keys.push(Key { name: f[1].into(), vk, aliases: words(f[3]), mouse: f[0] == "mouse" });
            }
            "pad" if f.len() >= 7 => l.pads.push(Pad { id: f[1].into(), xbox: f[3].into(), ps: f[4].into(), en: f[5].into(), de: f[6].into(), aliases: f.get(10).copied().map(words).unwrap_or_default() }),
            "option" if f.len() >= 7 => l.options.push(Opt { id: f[1].into(), section: f[2].into(), kind: f[3].into(), default: f[4].into(), en: f[5].into(), de: f[6].into() }),
            "unbind" if f.len() >= 2 => {
                l.unbind = f[1].into();
                l.unbind_words = f[1..].iter().flat_map(|s| words(*s)).collect();
            }
            "end" => {
                ended = true;
                break;
            }
            _ => {}
        }
    }
    groups.sort_by_key(|g| g.0);
    l.groups = groups.into_iter().map(|g| g.1).collect();
    // (The actions by their group's order, then their own.)
    let gi = |g: &str| l.groups.iter().position(|x| x.id == g).unwrap_or(usize::MAX);
    actions.sort_by_key(|(i, o, a)| (gi(&a.group), *o, *i));
    l.actions = actions.into_iter().map(|a| a.2).collect();
    let ok = |s: &str| !s.is_empty() && s.len() <= 64 && s.chars().all(|c| c.is_ascii_alphanumeric() || c == '_');
    let fine = l.actions.iter().all(|a| ok(&a.id)) && l.pads.iter().all(|p| ok(&p.id)) && l.options.iter().all(|o| ok(&o.id)) && ok(&l.unbind);
    (ended && fine && !l.actions.is_empty()).then_some(l)
}
pub fn stand_in() -> List {
    read_list(STAND_IN).unwrap_or_default()
}

/// Which bindings: keyboard and mouse, or the pad.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Side {
    Keys,
    Pad,
}

/// What differs from the defaults: an action's two keys or mouse buttons ('' = none), the
/// physical pad button that gives a game's pad button ('' = none), and the options.
#[derive(Clone, Debug, Default, Serialize, Deserialize, PartialEq)]
#[serde(default)]
pub struct Bindings {
    pub keys: BTreeMap<String, [String; 2]>,
    pub pad: BTreeMap<String, String>,
    pub options: BTreeMap<String, String>,
}
fn same(a: &str, b: &str) -> bool {
    a.eq_ignore_ascii_case(b)
}
impl Bindings {
    fn key_default(list: &List, id: &str) -> [String; 2] {
        list.action(id).map(|a| [a.key.clone(), a.mouse.clone()]).unwrap_or_default()
    }
    /// An action's two keys or mouse buttons now.
    pub fn keys_of(&self, list: &List, id: &str) -> [String; 2] {
        self.keys.get(id).cloned().unwrap_or_else(|| Self::key_default(list, id))
    }
    /// The physical button that gives the game's pad button `g` now.
    pub fn pad_of(&self, g: &str) -> String {
        self.pad.get(g).cloned().unwrap_or_else(|| g.to_string())
    }
    pub fn changed(&self, s: Side, id: &str) -> bool {
        if s == Side::Keys { self.keys.contains_key(id) } else { self.pad.contains_key(id) }
    }
    fn put_keys(&mut self, list: &List, id: &str, v: [String; 2]) {
        if v == Self::key_default(list, id) {
            self.keys.remove(id);
        } else {
            self.keys.insert(id.to_string(), v);
        }
    }
    fn put_pad(&mut self, g: &str, p: &str) {
        if g == p {
            self.pad.remove(g);
        } else {
            self.pad.insert(g.to_string(), p.to_string());
        }
    }
    /// Where `v` is bound already, as (action, slot): within the action's group (actions of
    /// different groups share keys, as Palmline's own do: walking and driving are never at
    /// once), and anywhere for a mouse button (Palmline gives one mouse button to one action).
    pub fn key_clashes(&self, list: &List, id: &str, slot: usize, v: &str) -> Vec<(String, usize)> {
        if v.is_empty() {
            return Vec::new();
        }
        let g = list.action(id).map(|a| a.group.clone()).unwrap_or_default();
        let mouse = list.is_mouse(v);
        let mut out = Vec::new();
        for a in &list.actions {
            if a.group != g && !mouse {
                continue;
            }
            for (k, have) in self.keys_of(list, &a.id).iter().enumerate() {
                if (a.id != id || k != slot) && same(have, v) {
                    out.push((a.id.clone(), k));
                }
            }
        }
        out
    }
    /// The game's other pad buttons that the physical button `p` gives already.
    pub fn pad_clashes(&self, list: &List, g: &str, p: &str) -> Vec<String> {
        if p.is_empty() {
            return Vec::new();
        }
        list.pads.iter().filter(|x| x.id != g && self.pad_of(&x.id) == p).map(|x| x.id.clone()).collect()
    }
    /// The action's slot gets `v`; with `swap`, where `v` was gets what the slot had, else none.
    pub fn bind_key(&mut self, list: &List, id: &str, slot: usize, v: &str, swap: bool) {
        let before = self.keys_of(list, id)[slot.min(1)].clone();
        for (other, k) in self.key_clashes(list, id, slot, v) {
            let mut o = self.keys_of(list, &other);
            o[k] = if swap { before.clone() } else { String::new() };
            self.put_keys(list, &other, o);
        }
        let mut now = self.keys_of(list, id);
        now[slot.min(1)] = v.to_string();
        self.put_keys(list, id, now);
    }
    /// The game's pad button `g` comes from the physical `p`; with `swap`, the game's buttons `p`
    /// gave so far come from the button that gave `g`, else from none.
    pub fn bind_pad(&mut self, list: &List, g: &str, p: &str, swap: bool) {
        let before = self.pad_of(g);
        for other in self.pad_clashes(list, g, p) {
            let to = if swap { before.clone() } else { String::new() };
            self.put_pad(&other, &to);
        }
        self.put_pad(g, p);
    }
    pub fn reset(&mut self, s: Side, id: &str) {
        if s == Side::Keys {
            self.keys.remove(id);
        } else {
            self.pad.remove(id);
        }
    }
    /// Everything of a side back to Palmline's defaults, its options too.
    pub fn reset_all(&mut self, list: &List, s: Side) {
        let section = if s == Side::Keys { "main" } else { "pad" };
        if s == Side::Keys {
            self.keys.clear();
        } else {
            self.pad.clear();
        }
        self.options.retain(|k, _| list.option(k).map(|o| o.section != section).unwrap_or(false));
    }
    pub fn any(&self, list: &List, s: Side) -> bool {
        let section = if s == Side::Keys { "main" } else { "pad" };
        (if s == Side::Keys { !self.keys.is_empty() } else { !self.pad.is_empty() }) || self.options.keys().any(|k| list.option(k).map(|o| o.section == section).unwrap_or(false))
    }
    pub fn option(&self, list: &List, id: &str) -> String {
        self.options.get(id).cloned().unwrap_or_else(|| list.option(id).map(|o| o.default.clone()).unwrap_or_default())
    }
    pub fn set_option(&mut self, list: &List, id: &str, v: &str) {
        if list.option(id).map(|o| o.default == v).unwrap_or(true) {
            self.options.remove(id);
        } else {
            self.options.insert(id.to_string(), v.to_string());
        }
    }
}

pub fn load(file: &Path) -> Bindings {
    std::fs::read_to_string(file).ok().and_then(|t| serde_json::from_str(&t).ok()).unwrap_or_default()
}

/// The file Palmline reads (its docs/controls-list.md): the options and actions that differ,
/// then [pad] with a line for each physical button not in its own place
/// (`<pressed> = <what the game sees>`), and the pad's options.
pub fn transport(list: &List, b: &Bindings) -> String {
    let mut out = String::from("; Written by the launcher for Palmline (PALMLINE_CONTROLS_INI); its CONTROLS tab sets these.\n");
    for o in list.options.iter().filter(|o| o.section == "main") {
        if let Some(v) = b.options.get(&o.id) {
            out.push_str(&format!("{} = {}\n", o.id, v));
        }
    }
    for a in &list.actions {
        if let Some(v) = b.keys.get(&a.id) {
            let set: Vec<&str> = v.iter().map(|s| s.as_str()).filter(|s| !s.is_empty()).collect();
            out.push_str(&format!("{} = {}\n", a.id, if set.is_empty() { list.unbind.clone() } else { set.join(", ") }));
        }
    }
    let mut pad = String::new();
    for p in &list.pads {
        let seen: Vec<&str> = list.pads.iter().filter(|g| b.pad_of(&g.id) == p.id).map(|g| g.id.as_str()).collect();
        if seen != [p.id.as_str()] {
            pad.push_str(&format!("{} = {}\n", p.id, if seen.is_empty() { list.unbind.clone() } else { seen.join(", ") }));
        }
    }
    for o in list.options.iter().filter(|o| o.section == "pad") {
        if let Some(v) = b.options.get(&o.id) {
            pad.push_str(&format!("{} = {}\n", o.id, v));
        }
    }
    if !pad.is_empty() {
        out.push_str("\n[pad]\n");
        out.push_str(&pad);
    }
    out
}

/// A number written another way than the default (1.00 for 1.0) is the default.
fn same_number(default: &str, v: &str) -> String {
    match (default.parse::<f64>(), v.parse::<f64>()) {
        (Ok(a), Ok(b)) if (a - b).abs() < 1e-9 => default.to_string(),
        _ => v.to_string(),
    }
}

/// The file of the bindings read back (as Palmline's F1 menu or the launcher wrote it, its
/// docs/controls-list.md): the actions and `main` options before any section, then [pad]. What
/// differs from the defaults, as the launcher keeps it. Names in any case and by their aliases
/// (an action's older name wins over its id, as Palmline reads it), keys also as `0x` codes; a
/// comment after `;` or `#`; a line not understood is passed over.
pub fn read_file(list: &List, text: &str) -> Bindings {
    let norm = |s: &str| s.chars().filter(|c| !matches!(c, '_' | '-' | ' ')).collect::<String>().to_ascii_lowercase();
    let none = |v: &str| v.eq_ignore_ascii_case(&list.unbind) || list.unbind_words.iter().any(|w| w.eq_ignore_ascii_case(v));
    let key_name = |v: &str| -> String {
        if let Some(h) = v.strip_prefix("0x").or_else(|| v.strip_prefix("0X")) {
            if let Ok(vk) = u8::from_str_radix(h, 16) {
                if let Some(k) = list.keys.iter().find(|k| k.vk == vk) {
                    return k.name.clone();
                }
            }
        }
        list.key(v).map(|k| k.name.clone()).unwrap_or_else(|| v.to_string())
    };
    let pad_id = |v: &str| -> Option<String> {
        let n = norm(v);
        list.pads.iter().find(|p| norm(&p.id) == n || p.aliases.iter().any(|a| norm(a) == n)).map(|p| p.id.clone())
    };
    let mut b = Bindings::default();
    // (An action's values by the line they came from: by an alias, or by its id.)
    let mut keys: BTreeMap<String, (bool, [String; 2])> = BTreeMap::new();
    let mut lines: BTreeMap<String, Vec<String>> = BTreeMap::new();
    let mut section = String::new();
    for raw in text.trim_start_matches('\u{feff}').lines() {
        let line = raw.trim();
        if line.is_empty() || line.starts_with(';') || line.starts_with('#') {
            continue;
        }
        if line.starts_with('[') && line.ends_with(']') {
            section = line[1..line.len() - 1].trim().to_ascii_lowercase();
            continue;
        }
        let Some((k, v)) = line.split_once('=') else { continue };
        let (k, mut v) = (k.trim(), v.trim());
        if let Some(i) = v.find(" ;").or_else(|| v.find(" #")) {
            v = v[..i].trim();
        }
        if section.is_empty() {
            if let Some(o) = list.options.iter().find(|o| o.section == "main" && o.id.eq_ignore_ascii_case(k)) {
                b.set_option(list, &o.id.clone(), &same_number(&o.default, v));
                continue;
            }
            let by_id = list.actions.iter().find(|a| a.id.eq_ignore_ascii_case(k));
            let by_alias = list.actions.iter().find(|a| a.aliases.iter().any(|x| x.eq_ignore_ascii_case(k)));
            let Some((a, alias)) = by_id.map(|a| (a, false)).or_else(|| by_alias.map(|a| (a, true))) else { continue };
            let vals: Vec<String> = v.split(',').map(|x| x.trim()).filter(|x| !x.is_empty() && !none(x)).map(key_name).collect();
            let slots = [vals.first().cloned().unwrap_or_default(), vals.get(1).cloned().unwrap_or_default()];
            if alias || !keys.get(&a.id).map(|x| x.0).unwrap_or(false) {
                keys.insert(a.id.clone(), (alias, slots));
            }
        } else if section == "pad" {
            if let Some(o) = list.options.iter().find(|o| o.section == "pad" && o.id.eq_ignore_ascii_case(k)) {
                b.set_option(list, &o.id.clone(), &same_number(&o.default, v));
                continue;
            }
            let Some(p) = pad_id(k) else { continue };
            let seen: Vec<String> = v.split(',').map(|x| x.trim()).filter(|x| !x.is_empty() && !none(x)).filter_map(pad_id).collect();
            lines.insert(p, seen);
        }
    }
    for (id, (_, slots)) in keys {
        let default = Bindings::key_default(list, &id);
        let same_set = |a: &[String; 2], d: &[String; 2]| {
            let mut x: Vec<String> = a.iter().map(|s| s.to_ascii_lowercase()).collect();
            let mut y: Vec<String> = d.iter().map(|s| s.to_ascii_lowercase()).collect();
            x.sort();
            y.sort();
            x == y
        };
        if !same_set(&slots, &default) {
            b.keys.insert(id, slots);
        }
    }
    // (The game's button g comes from the first physical button whose line names it, or from
    // its own place where that has no line.)
    for g in &list.pads {
        let from = list.pads.iter().find(|p| match lines.get(&p.id) {
            Some(seen) => seen.contains(&g.id),
            None => p.id == g.id,
        });
        b.put_pad(&g.id, &from.map(|p| p.id.clone()).unwrap_or_default());
    }
    b
}

/// What a press of the keyboard or mouse binds, by the names Palmline writes (None for what
/// binds nothing: a release, a repeat, a move, a key Palmline has no name for).
pub fn pressed(list: &List, ev: &eframe::egui::Event) -> Option<String> {
    use eframe::egui::{Event, PointerButton};
    let name = match ev {
        Event::Key { key, pressed: true, repeat: false, .. } => key_name(*key)?,
        Event::PointerButton { button, pressed: true, .. } => match button {
            PointerButton::Primary => "Mouse1",
            PointerButton::Secondary => "Mouse2",
            PointerButton::Middle => "Mouse3",
            PointerButton::Extra1 => "Mouse4",
            PointerButton::Extra2 => "Mouse5",
        }
        .to_string(),
        _ => return None,
    };
    list.key(&name).map(|k| k.name.clone())
}

/// A key as the window saw it, by Palmline's name for it.
pub fn key_name(k: eframe::egui::Key) -> Option<String> {
    use eframe::egui::Key;
    let s = match k {
        Key::ArrowUp => "Up",
        Key::ArrowDown => "Down",
        Key::ArrowLeft => "Left",
        Key::ArrowRight => "Right",
        Key::Escape => "Esc",
        Key::Enter => "Enter",
        Key::Space => "Space",
        Key::Tab => "Tab",
        Key::Backspace => "Backspace",
        Key::Insert => "Insert",
        Key::Delete => "Delete",
        Key::Home => "Home",
        Key::End => "End",
        Key::PageUp => "PageUp",
        Key::PageDown => "PageDown",
        Key::Minus => "Minus",
        Key::Equals | Key::Plus => "Equals",
        Key::Comma => "Comma",
        Key::Period => "Period",
        Key::Semicolon => "Semicolon",
        Key::Slash => "Slash",
        Key::Backslash => "Backslash",
        Key::OpenBracket => "LBracket",
        Key::CloseBracket => "RBracket",
        Key::Quote => "Quote",
        Key::Backtick => "Grave",
        Key::Num0 => "0",
        Key::Num1 => "1",
        Key::Num2 => "2",
        Key::Num3 => "3",
        Key::Num4 => "4",
        Key::Num5 => "5",
        Key::Num6 => "6",
        Key::Num7 => "7",
        Key::Num8 => "8",
        Key::Num9 => "9",
        other => {
            let n = other.name();
            // (Letters and F1 to F12 are their own names.)
            if (n.len() == 1 && n.chars().all(|c| c.is_ascii_uppercase())) || (n.starts_with('F') && n[1..].parse::<u8>().map(|x| (1..=12).contains(&x)).unwrap_or(false)) {
                return Some(n.to_string());
            }
            return None;
        }
    };
    Some(s.to_string())
}

/// A key or mouse button as its cap shows it.
pub fn key_label(name: &str, lang: &str) -> String {
    let de = lang == "de";
    let s = match name {
        "Mouse1" => if de { "Maus links" } else { "Mouse left" },
        "Mouse2" => if de { "Maus rechts" } else { "Mouse right" },
        "Mouse3" => if de { "Mausrad-Klick" } else { "Wheel click" },
        "Mouse4" => if de { "Maus zurück" } else { "Mouse back" },
        "Mouse5" => if de { "Maus vor" } else { "Mouse forward" },
        "Space" => if de { "Leertaste" } else { "Space" },
        "Shift" => if de { "Umschalt" } else { "Shift" },
        "LShift" => if de { "Umschalt links" } else { "Left Shift" },
        "RShift" => if de { "Umschalt rechts" } else { "Right Shift" },
        "Ctrl" => if de { "Strg" } else { "Ctrl" },
        "LCtrl" => if de { "Strg links" } else { "Left Ctrl" },
        "RCtrl" => if de { "Strg rechts" } else { "Right Ctrl" },
        "LAlt" => if de { "Alt links" } else { "Left Alt" },
        "RAlt" => "Alt Gr",
        "CapsLock" => if de { "Feststell" } else { "Caps Lock" },
        "Backspace" => if de { "Rücktaste" } else { "Backspace" },
        "Delete" => if de { "Entf" } else { "Del" },
        "Insert" => if de { "Einfg" } else { "Ins" },
        "Home" => if de { "Pos1" } else { "Home" },
        "End" => if de { "Ende" } else { "End" },
        "PageUp" => if de { "Bild ↑" } else { "PgUp" },
        "PageDown" => if de { "Bild ↓" } else { "PgDn" },
        "Up" => "↑",
        "Down" => "↓",
        "Left" => "←",
        "Right" => "→",
        "Period" => ".",
        "Comma" => ",",
        "Minus" => "-",
        "Equals" => "=",
        "Semicolon" => ";",
        "Slash" => "/",
        "Backslash" => "\\",
        "LBracket" => "[",
        "RBracket" => "]",
        "Quote" => "'",
        "Grave" => "`",
        other => return other.strip_prefix("Num").filter(|d| d.len() == 1).map(|d| format!("Num {}", d)).unwrap_or_else(|| other.to_string()),
    };
    s.to_string()
}

/// A capture under way: which action (or game's pad button) and slot, of which side, since when;
/// the controller's presses come through `pad` (an empty name: no controller found).
pub struct Capture {
    pub id: String,
    pub side: Side,
    pub slot: usize,
    pub began: std::time::Instant,
    pub armed: bool,
    pub mods: (bool, bool, bool),
    pub pad: Option<std::sync::mpsc::Receiver<String>>,
    pub stop: std::sync::Arc<std::sync::atomic::AtomicBool>,
    pub no_pad: bool,
}
impl Drop for Capture {
    fn drop(&mut self) {
        self.stop.store(true, std::sync::atomic::Ordering::Relaxed);
    }
}
/// How long a capture waits for a press.
pub const CAPTURE_SECS: u64 = 10;

// ---- A controller, read for the capture ----

/// The pad button of a kernel input event, by Palmline's ids (None for what is no press).
/// Triggers come as buttons (BTN_TL2/TR2) or as axes past the middle (ABS_Z/RZ, also ABS_BRAKE/
/// GAS); the cross as buttons (BTN_DPAD_*) or as a hat (ABS_HAT0X/Y). The face buttons by their
/// place (BTN_NORTH is the top one), except for the xpad driver, which reports Xbox's X and Y by
/// their letters (BTN_X, BTN_Y: the same codes the other way round).
pub fn pad_of(kind: u16, code: u16, value: i32, half: &dyn Fn(u16) -> i32, xpad: bool) -> Option<&'static str> {
    const EV_KEY: u16 = 1;
    const EV_ABS: u16 = 3;
    match kind {
        EV_KEY if value == 1 => Some(match code {
            0x130 => "a",
            0x131 => "b",
            0x133 if xpad => "x",
            0x134 if xpad => "y",
            0x133 => "y",
            0x134 => "x",
            0x136 => "lb",
            0x137 => "rb",
            0x138 => "lt",
            0x139 => "rt",
            0x13a => "view",
            0x13b => "menu",
            0x13d => "ls",
            0x13e => "rs",
            0x220 => "dpad_up",
            0x221 => "dpad_down",
            0x222 => "dpad_left",
            0x223 => "dpad_right",
            _ => return None,
        }),
        EV_ABS => match code {
            0x10 if value < 0 => Some("dpad_left"),
            0x10 if value > 0 => Some("dpad_right"),
            0x11 if value < 0 => Some("dpad_up"),
            0x11 if value > 0 => Some("dpad_down"),
            0x02 | 0x0a if value > half(code) => Some("lt"),
            0x05 | 0x09 if value > half(code) => Some("rt"),
            _ => None,
        },
        _ => None,
    }
}

/// The controllers' presses, read beside the window until `stop` is set: the first button
/// pressed is sent (an empty name where no controller is there). Only devices with a gamepad's
/// buttons are read.
#[cfg(target_os = "linux")]
pub fn watch_pads(tx: std::sync::mpsc::Sender<String>, stop: std::sync::Arc<std::sync::atomic::AtomicBool>) {
    use std::os::unix::io::AsRawFd;
    std::thread::spawn(move || {
        let mut devs: Vec<(std::fs::File, [i32; 64], bool)> = Vec::new();
        if let Ok(rd) = std::fs::read_dir("/dev/input") {
            for e in rd.flatten() {
                let name = e.file_name().to_string_lossy().into_owned();
                if !name.starts_with("event") {
                    continue;
                }
                let Ok(f) = std::fs::OpenOptions::new().read(true).custom_flags_nonblock().open(e.path()) else { continue };
                // (A gamepad has BTN_SOUTH: the key bits of the device, EVIOCGBIT(EV_KEY).)
                let mut bits = [0u8; 96];
                let req = ioc_read(0x20 + 1, bits.len());
                if unsafe { libc::ioctl(f.as_raw_fd(), req as _, bits.as_mut_ptr()) } < 0 || bits[0x130 / 8] & (1 << (0x130 % 8)) == 0 {
                    continue;
                }
                // (The middle of each axis, for the triggers.)
                let mut half = [i32::MAX; 64];
                for code in [0x02u16, 0x05, 0x09, 0x0a] {
                    let mut info = [0i32; 6];
                    let req = ioc_read(0x40 + code as u32, 24);
                    if unsafe { libc::ioctl(f.as_raw_fd(), req as _, info.as_mut_ptr()) } >= 0 && info[2] > info[1] {
                        half[code as usize] = info[1] + (info[2] - info[1]) / 2;
                    }
                }
                let driver = std::fs::read_link(format!("/sys/class/input/{}/device/device/driver", name)).ok().and_then(|p| p.file_name().map(|n| n.to_string_lossy().into_owned())).unwrap_or_default();
                devs.push((f, half, driver == "xpad"));
            }
        }
        if devs.is_empty() {
            let _ = tx.send(String::new());
            return;
        }
        let until = std::time::Instant::now() + std::time::Duration::from_secs(CAPTURE_SECS + 5);
        let mut buf = [0u8; 24 * 32];
        while !stop.load(std::sync::atomic::Ordering::Relaxed) && std::time::Instant::now() < until {
            for (f, half, xpad) in devs.iter_mut() {
                use std::io::Read;
                let Ok(n) = f.read(&mut buf) else { continue };
                for ev in buf[..n].chunks_exact(24) {
                    let kind = u16::from_ne_bytes([ev[16], ev[17]]);
                    let code = u16::from_ne_bytes([ev[18], ev[19]]);
                    let value = i32::from_ne_bytes([ev[20], ev[21], ev[22], ev[23]]);
                    let h = *half;
                    if let Some(b) = pad_of(kind, code, value, &|c| h.get(c as usize).copied().unwrap_or(i32::MAX), *xpad) {
                        let _ = tx.send(b.to_string());
                        return;
                    }
                }
            }
            std::thread::sleep(std::time::Duration::from_millis(8));
        }
    });
}
#[cfg(not(target_os = "linux"))]
pub fn watch_pads(tx: std::sync::mpsc::Sender<String>, _stop: std::sync::Arc<std::sync::atomic::AtomicBool>) {
    let _ = tx.send(String::new());
}
#[cfg(target_os = "linux")]
fn ioc_read(nr: u32, size: usize) -> u64 {
    // _IOR('E', nr, size)
    ((2u64) << 30) | ((size as u64) << 16) | ((b'E' as u64) << 8) | nr as u64
}
#[cfg(target_os = "linux")]
trait NonBlock {
    fn custom_flags_nonblock(&mut self) -> &mut Self;
}
#[cfg(target_os = "linux")]
impl NonBlock for std::fs::OpenOptions {
    fn custom_flags_nonblock(&mut self) -> &mut Self {
        use std::os::unix::fs::OpenOptionsExt;
        self.custom_flags(libc::O_NONBLOCK)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_list() {
        let l = stand_in();
        assert_eq!(l.groups.iter().map(|g| g.id.as_str()).collect::<Vec<_>>(), ["movement", "combat", "vehicle", "flight", "menu_map", "dpad"]);
        assert_eq!(l.actions.len(), 44);
        assert_eq!(l.actions.iter().filter(|a| a.group == "flight").count(), 10);
        // (`-` as a default key, mouse button or pad: none.)
        let walk = l.action("walk").unwrap();
        assert!(walk.key.is_empty() && walk.mouse.is_empty() && walk.pad.is_empty());
        let up = l.action("flight_throttle_up").unwrap();
        assert_eq!((up.key.as_str(), up.pad.clone()), ("", vec!["rt".to_string()]));
        assert_eq!(l.key("NUM+").map(|k| (k.name.as_str(), k.vk)), Some(("NumAdd", 0x6B)));
        assert!(l.key("-").is_none());
        // (The actions in the groups' order: flight between vehicle and menu_map.)
        let at = |id: &str| l.actions.iter().position(|a| a.id == id).unwrap();
        assert!(at("headlights") < at("flight_throttle_up") && at("flight_gear") < at("menu"));
        assert_eq!(l.option("vehicle_auto_center").map(|o| o.kind.as_str()), Some("choice:1,0,auto"));
        assert_eq!(l.pads.len(), 16);
        assert_eq!(l.unbind, "none");
        for a in &l.actions {
            assert!(l.groups.iter().any(|g| g.id == a.group), "{}", a.id);
            assert!(!a.de.is_empty() && !a.en.is_empty() && a.de != a.id, "{}", a.id);
            assert!(a.key.is_empty() || l.key(&a.key).is_some(), "{} {}", a.id, a.key);
            assert!(a.pad.iter().all(|p| l.pad(p).is_some()), "{}", a.id);
        }
        let aim = l.action("aim_key").unwrap();
        assert_eq!((aim.key.as_str(), aim.mouse.as_str(), aim.pad.clone()), ("Z", "Mouse2", vec!["lt".to_string()]));
        assert_eq!(l.action("focus").unwrap().pad, ["ls", "rs"]);
        assert_eq!(l.key("escape").map(|k| k.name.as_str()), Some("Esc"));
        assert_eq!(l.key("Mouse1").map(|k| (k.vk, k.mouse)), Some((1, true)));
        assert_eq!(l.pad("a").map(|p| p.ps.as_str()), Some("Cross"));
        assert_eq!(l.option("swap_sticks").map(|o| o.section.as_str()), Some("pad"));
        // (Cut off, another version, no list at all: none.)
        let cut = STAND_IN.lines().filter(|l| l.trim_end() != "end").collect::<Vec<_>>().join("\n");
        assert!(read_list(&cut).is_none());
        assert!(read_list(&STAND_IN.replace("palmline-controls\t1", "palmline-controls\t2")).is_none());
        assert!(read_list("Usage: palmline <COMMAND>").is_none());
        // (Lines of the runner's before it are passed over.)
        assert!(read_list(&format!("[victory-proton] asking\r\n{}", STAND_IN.replace('\n', "\r\n"))).is_some());
    }

    #[test]
    fn keys_and_mouse() {
        let l = stand_in();
        let mut b = Bindings::default();
        assert_eq!(b.keys_of(&l, "aim_key"), ["Z".to_string(), "Mouse2".to_string()]);
        // Space: jump's in movement; handbrake (vehicle) has it too, which is no clash.
        assert!(b.key_clashes(&l, "jump", 0, "Space").is_empty());
        // W within movement: move_up has it.
        assert_eq!(b.key_clashes(&l, "jump", 0, "w"), vec![("move_up".to_string(), 0)]);
        // A mouse button clashes in any group: Mouse2 is aim's.
        assert_eq!(b.key_clashes(&l, "jump", 1, "Mouse2"), vec![("aim_key".to_string(), 1)]);
        // The defaults have no clash.
        for a in &l.actions {
            for (k, v) in b.keys_of(&l, &a.id).iter().enumerate() {
                assert!(b.key_clashes(&l, &a.id, k, v).is_empty(), "{} {}", a.id, v);
            }
        }
        b.bind_key(&l, "jump", 0, "W", true);
        assert_eq!(b.keys_of(&l, "jump")[0], "W");
        assert_eq!(b.keys_of(&l, "move_up")[0], "Space");
        b.bind_key(&l, "jump", 1, "Mouse2", false);
        assert_eq!(b.keys_of(&l, "aim_key"), ["Z".to_string(), String::new()]);
        b.bind_key(&l, "reload", 0, "", false);
        let t = transport(&l, &b);
        assert!(t.contains("\njump = W, Mouse2\n") && t.contains("\nmove_up = Space\n") && t.contains("\naim_key = Z\n") && t.contains("\nreload = none\n"), "{}", t);
        assert!(!t.contains("[pad]") && !t.contains("sprint"), "{}", t);
        b.reset(Side::Keys, "reload");
        assert!(!b.changed(Side::Keys, "reload"));
        // Back to the default: no longer kept.
        b.bind_key(&l, "jump", 0, "Space", true);
        assert_eq!(b.keys_of(&l, "move_up")[0], "W");
        assert!(!b.changed(Side::Keys, "move_up"));
        b.set_option(&l, "sensitivity", "1.5");
        b.set_option(&l, "swap_sticks", "1");
        assert!(transport(&l, &b).starts_with("; Written") && transport(&l, &b).contains("\nsensitivity = 1.5\n"));
        b.reset_all(&l, Side::Keys);
        assert!(b.keys.is_empty() && !b.options.contains_key("sensitivity") && b.options.contains_key("swap_sticks"));
        b.set_option(&l, "swap_sticks", "0");
        assert!(b.options.is_empty());
    }

    #[test]
    fn the_pad_remap() {
        let l = stand_in();
        let mut b = Bindings::default();
        assert_eq!(b.pad_of("a"), "a");
        assert_eq!(transport(&l, &b).lines().count(), 1);
        // The game's a (sprint) from the physical rb, swapped: rb = a, a = rb.
        assert_eq!(b.pad_clashes(&l, "a", "rb"), vec!["rb".to_string()]);
        b.bind_pad(&l, "a", "rb", true);
        assert_eq!((b.pad_of("a").as_str(), b.pad_of("rb").as_str()), ("rb", "a"));
        let t = transport(&l, &b);
        assert!(t.contains("\n[pad]\na = rb\nrb = a\n"), "{}", t);
        // Replaced: the game's lt from the physical b; the physical lt then gives nothing, and
        // the game's b (from b so far) comes from none.
        let mut c = Bindings::default();
        c.bind_pad(&l, "lt", "b", false);
        let t = transport(&l, &c);
        assert!(t.contains("\nb = lt\n") && t.contains("\nlt = none\n"), "{}", t);
        c.set_option(&l, "invert_right_y", "1");
        assert!(transport(&l, &c).ends_with("invert_right_y = 1\n"));
        c.reset_all(&l, Side::Pad);
        assert!(c.pad.is_empty() && c.options.is_empty());
        // Back: swapped again.
        b.bind_pad(&l, "a", "a", true);
        assert!(b.pad.is_empty());
    }

    /// The file read back: what the launcher wrote gives the same bindings; what Palmline's F1
    /// menu writes (its own spelling, comments, aliases, codes) is taken as it means it.
    #[test]
    fn the_file_read_back() {
        let l = stand_in();
        // (Nothing changed: nothing kept.)
        assert_eq!(read_file(&l, &transport(&l, &Bindings::default())), Bindings::default());
        let mut b = Bindings::default();
        b.bind_key(&l, "jump", 0, "W", true);
        b.bind_key(&l, "jump", 1, "Mouse2", false);
        b.bind_key(&l, "reload", 0, "", false);
        b.bind_key(&l, "flight_fire", 0, "Mouse1", false);
        b.bind_pad(&l, "a", "rb", true);
        b.bind_pad(&l, "lt", "b", false);
        b.set_option(&l, "sensitivity", "1.5");
        b.set_option(&l, "invert_right_y", "1");
        b.set_option(&l, "vehicle_auto_center", "auto");
        assert_eq!(read_file(&l, &transport(&l, &b)), b);
        assert_eq!(read_file(&l, &transport(&l, &b).replace('\n', "\r\n")), b);
        // (As the F1 menu may write it.)
        let game = "\u{feff}# written by palmline\nenabled = 1\nsensitivity = 1.00\nSPRINT = shift, 0x05 ; back button\nmoveup = Up\naim_key = Mouse2, Z\nhorn = H\nfocus = unbound\n\n[pad]\nCross = circle\nB = A\nL2 = none\nswap_sticks = 1\nturbo = 1\n";
        let r = read_file(&l, game);
        assert!(r.options.get("enabled").is_none() && r.options.get("sensitivity").is_none(), "{:?}", r.options);
        assert_eq!(r.options.get("swap_sticks").map(|s| s.as_str()), Some("1"));
        assert_eq!(r.keys_of(&l, "sprint"), ["Shift".to_string(), "Mouse4".to_string()]);
        // (moveup is move_up's older name.)
        assert_eq!(r.keys_of(&l, "move_up")[0], "Up");
        // (The same two as the default, the other way round: no change.)
        assert!(!r.changed(Side::Keys, "aim_key"));
        assert_eq!(r.keys_of(&l, "horn")[0], "H");
        assert_eq!(r.keys_of(&l, "focus"), [String::new(), String::new()]);
        assert!(r.changed(Side::Keys, "focus"));
        // (Pad: the physical a gives b, the physical b gives a, the physical lt nothing.)
        assert_eq!((r.pad_of("b").as_str(), r.pad_of("a").as_str(), r.pad_of("lt").as_str(), r.pad_of("x").as_str()), ("a", "b", "", "x"));
        // (Written again and read: the same.)
        assert_eq!(read_file(&l, &transport(&l, &r)), r);
        // (An older name wins over the id, as Palmline reads it.)
        let r = read_file(&l, "move_up = W\nmoveup = I\n");
        assert_eq!(r.keys_of(&l, "move_up")[0], "I");
        let r = read_file(&l, "moveup = I\nmove_up = W\n");
        assert_eq!(r.keys_of(&l, "move_up")[0], "I");
    }

    #[test]
    fn presses() {
        use eframe::egui::{pos2, vec2, Event, Key, Modifiers, MouseWheelUnit, PointerButton};
        let l = stand_in();
        let key = |k: Key, pressed: bool, repeat: bool| Event::Key { key: k, physical_key: None, pressed, repeat, modifiers: Modifiers::NONE };
        assert_eq!(pressed(&l, &key(Key::G, true, false)).as_deref(), Some("G"));
        assert_eq!(pressed(&l, &key(Key::Space, true, false)).as_deref(), Some("Space"));
        assert_eq!(pressed(&l, &key(Key::ArrowUp, true, false)).as_deref(), Some("Up"));
        assert_eq!(pressed(&l, &key(Key::F5, true, false)).as_deref(), Some("F5"));
        assert_eq!(pressed(&l, &key(Key::Num7, true, false)).as_deref(), Some("7"));
        assert_eq!(pressed(&l, &key(Key::F20, true, false)), None);
        assert_eq!(pressed(&l, &key(Key::G, false, false)), None);
        assert_eq!(pressed(&l, &key(Key::G, true, true)), None);
        let click = |b: PointerButton, p: bool| Event::PointerButton { pos: pos2(1.0, 1.0), button: b, pressed: p, modifiers: Modifiers::NONE };
        assert_eq!(pressed(&l, &click(PointerButton::Secondary, true)).as_deref(), Some("Mouse2"));
        assert_eq!(pressed(&l, &click(PointerButton::Extra2, true)).as_deref(), Some("Mouse5"));
        assert_eq!(pressed(&l, &click(PointerButton::Primary, false)), None);
        assert_eq!(pressed(&l, &Event::MouseWheel { unit: MouseWheelUnit::Line, delta: vec2(0.0, 1.0), modifiers: Modifiers::NONE }), None);
        assert_eq!(key_label("Space", "de"), "Leertaste");
        assert_eq!(key_label("Mouse1", "en"), "Mouse left");
        assert_eq!(key_label("Num4", "de"), "Num 4");
        assert_eq!(key_label("Q", "de"), "Q");
        // The controller.
        let half = |_c: u16| 128;
        assert_eq!(pad_of(1, 0x130, 1, &half, false), Some("a"));
        assert_eq!(pad_of(1, 0x130, 0, &half, false), None);
        assert_eq!(pad_of(1, 0x134, 1, &half, false), Some("x"));
        assert_eq!(pad_of(1, 0x134, 1, &half, true), Some("y"));
        assert_eq!(pad_of(1, 0x13a, 1, &half, false), Some("view"));
        assert_eq!(pad_of(3, 0x11, -1, &half, false), Some("dpad_up"));
        assert_eq!(pad_of(3, 0x02, 200, &half, false), Some("lt"));
        assert_eq!(pad_of(3, 0x02, 20, &half, false), None);
        assert_eq!(pad_of(3, 0x00, 30000, &half, false), None);
        for id in ["a", "b", "x", "y", "lb", "rb", "lt", "rt", "view", "menu", "ls", "rs", "dpad_up"] {
            assert!(l.pad(id).is_some(), "{}", id);
        }
    }
}
