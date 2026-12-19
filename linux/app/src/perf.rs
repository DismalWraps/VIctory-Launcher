// Performance values shared anonymously (PLAY › Settings, below Logs; off unless ticked, its own
// choice: neither log reports nor Social need be on; asked once per installation where a server
// is named, after the log reports' question, reports_ui.rs). After a session of at least 5 minutes from
// its first frame rate, with frame rates, not in Safe Mode (chosen or the runtime's own), one
// sample goes to the server Social and the log reports use:
//   POST <server>/v1/perf-samples   application/json, exactly the fields of `Sample`
// No server, no answer, an error: the sample is dropped, nothing waits and nothing is said.
// Nothing of the player is in it: a random number of this installation (32 hex digits, made once
// and only for this, new with "Reset"), the versions, the card the runtime drew with (its own
// "gpu … MB of its own memory" line, else the PC check's card without virtual or built-in ones),
// the processor, the memory, the main settings, the session's length and its frame-rate figures.
// No name, no save, no path, no log, no report number, no time of day.
//
// The PC check shows what other players with the same card got:
//   GET <server>/v1/perf-overview   kept an hour; without a server or an answer nothing is shown.
// GPL-3.0-or-later.

use serde::{Deserialize, Serialize};
use std::io::Read;
use std::time::Duration;

const AGENT: &str = concat!("VIctory-Launcher-Linux/", env!("CARGO_PKG_VERSION"));
/// The shortest session that is sent, in seconds from its first frame rate.
pub const LEAST_SECS: f64 = 300.0;

/// One sample, as the server takes it (the fields in this order, null where there is nothing).
#[derive(Serialize, Deserialize, Clone, Debug, PartialEq)]
pub struct Sample {
    pub v: u32,
    pub install: String,
    pub launcher: String,
    pub package: Option<String>,
    pub build: String,
    pub os: String,
    pub os_build: String,
    pub gpu: String,
    pub gpu_vendor: String,
    pub vram_mb: Option<u64>,
    pub cpu: String,
    pub cpu_threads: u32,
    pub ram_gb: u32,
    pub console: String,
    pub output: String,
    pub drawn: String,
    pub upscaler: String,
    pub upscaler_mode: Option<String>,
    pub frame_gen: String,
    pub rt: bool,
    pub safe_mode: bool,
    pub fps_cap: u32,
    pub session_secs: u64,
    pub fps_median: f64,
    pub fps_low5: f64,
    pub fps_low1: Option<f64>,
    pub fps_steady: Option<f64>,
    pub frames_over_100ms: u64,
    pub ram_peak_mb: Option<u64>,
    pub vram_peak_mb: Option<u64>,
}

/// The card a sample names: its name, maker (nvidia, amd, intel, other) and memory in MB.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct CardSaid {
    pub name: String,
    pub vendor: String,
    pub mb: Option<u64>,
}

/// What a sample is made of, gathered by the window (app.rs) at the end of a session.
#[derive(Clone, Debug, Default)]
pub struct Input {
    pub install: String,
    pub launcher: String,
    pub package: String,
    /// The fork's name and the build as the history names it.
    pub fork: String,
    pub build: String,
    pub os_build: String,
    pub card: CardSaid,
    pub cpu: String,
    pub cpu_threads: u32,
    pub ram_gb: u32,
    pub series_s: bool,
    pub output: String,
    pub drawn: String,
    /// Palmline's own upscaler where one runs (dlss, fsr, xess, dittosr), with its mode (`dlss`
    /// of the settings: dlaa, ultraquality, quality, balanced, performance, ultraperformance).
    pub host: String,
    pub mode: String,
    /// DLSS of another runtime (not Palmline's own upscalers).
    pub legacy_dlss: bool,
    /// The game's own upscaler: 6 its own, 7 FidelityFX.
    pub game_upscaler: u32,
    /// Frame generation as passed (2, 3, 4; '' off).
    pub frame_gen: String,
    pub rt: bool,
    pub safe: bool,
    pub frame_interval: String,
    pub secs: f64,
    pub median: Option<f64>,
    pub low5: Option<f64>,
    pub steady: Option<f64>,
    pub over: Option<u64>,
}

/// Printable, one line, at most `max` signs.
pub fn text(s: &str, max: usize) -> String {
    let t: String = s.chars().map(|c| if c.is_control() { ' ' } else { c }).collect();
    t.split_whitespace().collect::<Vec<_>>().join(" ").chars().take(max).collect::<String>().trim().to_string()
}

fn mode_scale(m: &str) -> Option<(f64, &'static str)> {
    Some(match m {
        "dlaa" => (1.0, "native"),
        "ultraquality" => (0.77, "custom"),
        "quality" => (2.0 / 3.0, "quality"),
        "balanced" => (0.58, "balanced"),
        "performance" => (0.5, "performance"),
        "ultraperformance" => (1.0 / 3.0, "ultra-performance"),
        _ => return None,
    })
}
/// The mode of a scale (the size drawn to the output's).
pub fn mode_of(scale: f64) -> &'static str {
    for (s, m) in [(1.0, "native"), (2.0 / 3.0, "quality"), (0.58, "balanced"), (0.5, "performance"), (1.0 / 3.0, "ultra-performance")] {
        if (scale - s).abs() < 0.02 {
            return m;
        }
    }
    "custom"
}
fn size(s: &str) -> Option<(u64, u64)> {
    let (w, h) = s.split_once('x')?;
    Some((w.parse().ok()?, h.parse().ok()?))
}

/// The sample of a session, or None where it is not one to send (shorter than 5 minutes, no
/// figures, Safe Mode, no installation number, an upscaler the server does not know).
pub fn sample(i: &Input) -> Option<Sample> {
    let (median, low5) = (i.median?, i.low5?);
    if i.secs < LEAST_SECS || i.safe || i.install.len() != 32 || !i.install.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)) {
        return None;
    }
    let mut drawn = i.drawn.clone();
    let (upscaler, mode) = if !i.host.is_empty() {
        let u = match i.host.as_str() {
            "dlss" | "fsr" | "xess" => i.host.clone(),
            _ => return None,
        };
        let m = mode_scale(&i.mode);
        if let (Some((f, _)), Some((w, h))) = (m, size(&i.output)) {
            drawn = format!("{}x{}", (w as f64 * f).round() as u64, (h as f64 * f).round() as u64);
        }
        (u, m.map(|(_, n)| n.to_string()))
    } else if i.legacy_dlss {
        ("dlss".to_string(), mode_scale(&i.mode).map(|(_, n)| n.to_string()))
    } else if i.drawn == i.output {
        ("off".to_string(), None)
    } else {
        let u = if i.game_upscaler == 7 { "fsr" } else { "game" };
        let m = match (size(&i.drawn), size(&i.output)) {
            (Some((dw, _)), Some((ow, _))) if ow > 0 => Some(mode_of(dw as f64 / ow as f64).to_string()),
            _ => None,
        };
        (u.to_string(), m)
    };
    let fg = match i.frame_gen.as_str() {
        "2" | "3" | "4" => format!("{}x", i.frame_gen),
        _ => "off".to_string(),
    };
    let cap = i.frame_interval.parse::<f64>().ok().filter(|ms| *ms > 0.0).map(|ms| (1000.0 / ms).round() as u32).unwrap_or(0);
    let words = |s: &str| s.split_whitespace().filter(|w| !w.contains('/') && !w.contains('\\')).collect::<Vec<_>>().join(" ");
    let build = [words(&i.fork), words(&i.build)].into_iter().filter(|s| !s.is_empty()).collect::<Vec<_>>().join(" · ");
    let r1 = |x: f64| (x * 10.0).round() / 10.0;
    let vendor = match i.card.vendor.as_str() {
        "nvidia" | "amd" | "intel" => i.card.vendor.clone(),
        _ => "other".to_string(),
    };
    Some(Sample {
        v: 1,
        install: i.install.clone(),
        launcher: text(&i.launcher, 32),
        package: Some(text(&i.package, 32)).filter(|p| !p.is_empty()),
        build: text(&build, 80),
        os: "linux".into(),
        os_build: text(&i.os_build, 32),
        gpu: text(&i.card.name, 120),
        gpu_vendor: vendor,
        vram_mb: i.card.mb,
        cpu: text(&i.cpu, 120),
        cpu_threads: i.cpu_threads,
        ram_gb: i.ram_gb,
        console: if i.series_s { "series-s" } else { "series-x" }.into(),
        output: i.output.clone(),
        drawn,
        upscaler,
        upscaler_mode: mode,
        frame_gen: fg,
        rt: i.rt,
        safe_mode: i.safe,
        fps_cap: cap,
        session_secs: i.secs.floor() as u64,
        fps_median: r1(median),
        fps_low5: r1(low5),
        fps_low1: None,
        fps_steady: i.steady.map(r1),
        frames_over_100ms: i.over.unwrap_or(0),
        ram_peak_mb: None,
        vram_peak_mb: None,
    })
}

/// The runtime's line of the card it draws with: "gpu   <name> (vendor 0x10de, device …), driver
/// …, 16376 MB of its own memory, …". The name, the maker's PCI id and the MB.
pub fn gpu_line(line: &str) -> Option<(String, u32, u64)> {
    let at = line.find("MB of its own memory")?;
    let start = line.find("gpu  ")?;
    let rest = line[start + 3..].trim_start();
    let open = rest.find(" (vendor 0x")?;
    let name = rest[..open].trim().to_string();
    let hex: String = rest[open + 11..].chars().take_while(|c| c.is_ascii_hexdigit()).collect();
    let vendor = u32::from_str_radix(&hex, 16).ok()?;
    let mb: String = line[..at].trim_end().chars().rev().take_while(|c| c.is_ascii_digit()).collect::<Vec<_>>().into_iter().rev().collect();
    let mb = mb.parse().ok()?;
    (!name.is_empty()).then_some((name, vendor, mb))
}
/// A card that draws nothing of its own: a virtual display or a software one.
pub fn is_virtual(name: &str) -> bool {
    let n = name.to_ascii_lowercase();
    ["virtual", "parsec", "remote", "basic display", "basic render", "llvmpipe", "softpipe", "lavapipe", "swiftshader", "spacedesk", "displaylink", "virtio", "vmware", "virtualbox", "qxl", "bochs", "cirrus", "hyper-v", "citrix", "usb"].iter().any(|w| n.contains(w))
}
pub fn vendor_of(id: u32, name: &str) -> String {
    match id {
        0x10de => return "nvidia".into(),
        0x1002 | 0x1022 => return "amd".into(),
        0x8086 => return "intel".into(),
        _ => {}
    }
    let n = name.to_ascii_lowercase();
    if n.contains("nvidia") || n.contains("geforce") || n.contains("rtx") || n.contains("gtx") {
        "nvidia".into()
    } else if n.contains("amd") || n.contains("radeon") {
        "amd".into()
    } else if n.contains("intel") || n.contains(" arc") {
        "intel".into()
    } else {
        "other".into()
    }
}
/// The card a sample names: the runtime's own line, else the chosen one (its PCI address), else
/// the one with the most memory that is neither virtual nor built in (a built-in one only where
/// there is no other).
pub fn pick_card(ran: Option<&(String, u32, u64)>, cards: &[crate::pc::Card], chosen: &str) -> CardSaid {
    if let Some((name, id, mb)) = ran {
        return CardSaid { name: name.clone(), vendor: vendor_of(*id, name), mb: Some(*mb).filter(|m| *m > 0) };
    }
    let real: Vec<&crate::pc::Card> = cards.iter().filter(|c| !c.name.trim().is_empty() && !is_virtual(&c.name)).collect();
    let own: Vec<&crate::pc::Card> = real.iter().copied().filter(|c| !c.integrated).collect();
    let pool = if own.is_empty() { real } else { own };
    let pick = pool.iter().copied().find(|c| !chosen.is_empty() && c.slot == chosen).or_else(|| pool.iter().copied().max_by_key(|c| c.vram_mb));
    match pick {
        Some(c) => {
            let name = if c.vk_name.is_empty() { c.name.clone() } else { c.vk_name.clone() };
            CardSaid { vendor: vendor_of(u32::from_str_radix(&c.vendor, 16).unwrap_or(0), &name), name, mb: Some(c.vram_mb).filter(|m| *m > 0) }
        }
        None => CardSaid { name: String::new(), vendor: "other".into(), mb: None },
    }
}

/// 32 hexadecimal digits from the system's randomness: nothing of the PC or the player.
pub fn new_install() -> String {
    crate::reports::random_bytes(16).iter().map(|b| format!("{:02x}", b)).collect()
}
pub fn is_install(s: &str) -> bool {
    s.len() == 32 && s.bytes().all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
}

fn agent() -> ureq::Agent {
    ureq::AgentBuilder::new().user_agent(AGENT).timeout_connect(Duration::from_secs(15)).timeout_read(Duration::from_secs(30)).timeout_write(Duration::from_secs(30)).build()
}
/// One sample sent: the server's status, or why there was none.
pub fn send(server: &str, s: &Sample) -> Result<u16, String> {
    let url = format!("{}/v1/perf-samples", crate::social::server_url(server).map_err(|k| k.to_string())?);
    let body = serde_json::to_string(s).map_err(|e| e.to_string())?;
    match agent().post(&url).set("Content-Type", "application/json").send_string(&body) {
        Ok(r) => Ok(r.status()),
        Err(ureq::Error::Status(code, _)) => Ok(code),
        Err(ureq::Error::Transport(t)) => Err(t.to_string()),
    }
}

/// The overview as the server gives it (only what is shown is read).
#[derive(Serialize, Deserialize, Clone, Debug, Default, PartialEq)]
#[serde(default)]
pub struct Group {
    pub gpu: String,
    pub gpu_vendor: String,
    pub vram_gb: Option<f64>,
    pub console: String,
    pub output: String,
    pub drawn: String,
    pub upscaler: String,
    pub upscaler_mode: Option<String>,
    pub frame_gen: String,
    pub rt: bool,
    pub installs: u64,
    pub sessions: u64,
    pub fps_median: f64,
    pub fps_p25: f64,
    pub fps_p75: f64,
    pub fps_low1_median: Option<f64>,
    pub last_package: Option<String>,
}
#[derive(Serialize, Deserialize, Clone, Debug, Default, PartialEq)]
#[serde(default)]
pub struct Overview {
    pub updated: String,
    pub groups: Vec<Group>,
}
pub fn fetch_overview(server: &str) -> Option<Overview> {
    let url = format!("{}/v1/perf-overview", crate::social::server_url(server).ok()?);
    let r = agent().get(&url).call().ok()?;
    if r.status() != 200 {
        return None;
    }
    let mut body = String::new();
    r.into_reader().take(4 << 20).read_to_string(&mut body).ok()?;
    serde_json::from_str(&body).ok()
}
/// A card's name as the overview compares it: without ™ ® (TM) (R), one blank between words.
pub fn card_key(name: &str) -> String {
    let mut t = name.replace(['™', '®'], " ");
    for w in ["(TM)", "(tm)", "(Tm)", "(R)", "(r)"] {
        t = t.replace(w, " ");
    }
    t.split_whitespace().collect::<Vec<_>>().join(" ").to_lowercase()
}
/// A card's name as a player says it: without the maker's words before the model.
pub fn card_short(name: &str) -> String {
    let mut t = name.replace(['™', '®'], " ");
    for w in ["(TM)", "(tm)", "(R)", "(r)"] {
        t = t.replace(w, " ");
    }
    let mut words: Vec<&str> = t.split_whitespace().collect();
    if words.first().is_some_and(|w| w.eq_ignore_ascii_case("nvidia")) {
        words.remove(0);
    }
    if words.first().is_some_and(|w| w.eq_ignore_ascii_case("geforce")) {
        words.remove(0);
    }
    if words.len() > 1 && words[0].eq_ignore_ascii_case("amd") && words[1].eq_ignore_ascii_case("radeon") {
        words.remove(0);
    }
    if words.len() > 1 && words[0].eq_ignore_ascii_case("intel") && words[1].eq_ignore_ascii_case("arc") {
        words.remove(0);
    }
    if words.is_empty() { name.to_string() } else { words.join(" ") }
}
/// The overview's groups of a card: the 1 to 3 with the most players.
pub fn groups(o: &Overview, card: &str) -> Vec<Group> {
    let key = card_key(card);
    if key.is_empty() {
        return Vec::new();
    }
    let mut g: Vec<Group> = o.groups.iter().filter(|g| card_key(&g.gpu) == key).cloned().collect();
    g.sort_by(|a, b| b.installs.cmp(&a.installs).then(b.sessions.cmp(&a.sessions)));
    g.truncate(3);
    g
}
fn size_name(s: &str) -> String {
    match size(s) {
        Some((_, 2160)) => "4K".into(),
        Some((_, h)) => format!("{}p", h),
        None => s.to_string(),
    }
}
/// One group as the PC check says it.
pub fn group_text(g: &Group, card: &str, de: bool) -> String {
    let up = match g.upscaler.as_str() {
        "dlss" => "DLSS".to_string(),
        "fsr" => "FSR".into(),
        "xess" => "XeSS".into(),
        "game" => (if de { "Hochskalierer des Spiels" } else { "the game's upscaler" }).into(),
        "off" => (if de { "ohne Hochskalierer" } else { "no upscaler" }).into(),
        o => o.to_string(),
    };
    let mode = match (g.upscaler.as_str(), g.upscaler_mode.as_deref()) {
        ("off", _) | (_, None) => String::new(),
        (_, Some(m)) => {
            let (d, e) = match m {
                "quality" => ("Qualität", "Quality"),
                "balanced" => ("Ausgewogen", "Balanced"),
                "performance" => ("Leistung", "Performance"),
                "ultra-performance" => ("Ultra-Leistung", "Ultra Performance"),
                "native" => ("nativ", "native"),
                "custom" => ("eigene Stufe", "custom"),
                _ => ("", ""),
            };
            if d.is_empty() { String::new() } else { format!(" {}", if de { d } else { e }) }
        }
    };
    let fg = if !g.frame_gen.is_empty() && g.frame_gen != "off" { if de { format!(", mit Frame Generation ({})", g.frame_gen) } else { format!(", with frame generation ({})", g.frame_gen) } } else { String::new() };
    let rt = if g.rt { if de { "an" } else { "on" } } else if de { "aus" } else { "off" };
    let players = match (g.installs, de) {
        (1, true) => "1 Spieler".to_string(),
        (n, true) => format!("{} Spieler", n),
        (1, false) => "1 player".to_string(),
        (n, false) => format!("{} players", n),
    };
    let n = |x: f64| x.round() as i64;
    if de {
        format!("Spieler mit einer {}: meist ~{} fps ({}–{}) bei {}, {}{}, RT {}{} – {}", card_short(card), n(g.fps_median), n(g.fps_p25), n(g.fps_p75), size_name(&g.output), up, mode, rt, fg, players)
    } else {
        format!("Players with a {}: mostly ~{} fps ({}–{}) at {}, {}{}, RT {}{} – {}", card_short(card), n(g.fps_median), n(g.fps_p25), n(g.fps_p75), size_name(&g.output), up, mode, rt, fg, players)
    }
}

/// The texts of the performance values, German and English.
pub fn pair(key: &str) -> Option<(&'static str, &'static str)> {
    Some(match key {
        "pfTitle" => ("Leistungswerte anonym teilen", "Share performance values anonymously"),
        "pfText" => (
            "Nach jeder Sitzung ab 5 Minuten schickt der Launcher Grafikkarte, Prozessor, Arbeitsspeicher, die wichtigsten Einstellungen und die gemessenen Bilder pro Sekunde an den Server von Palmline. Kein Name, keine Spielstände, keine Logs, keine IP wird gespeichert. Die Werte erscheinen nur zusammengefasst mit anderen in der Leistungsübersicht auf der Website und werden nach 180 Tagen gelöscht.",
            "After every session of 5 minutes or more the launcher sends the graphics card, processor, memory, the main settings and the measured frames per second to Palmline's server. No name, no saves, no logs and no IP address are stored. The values only appear summed up with others in the performance overview on the website and are deleted after 180 days.",
        ),
        "pfWeb" => ("Übersicht ansehen", "View the overview"),
        "pfReset" => ("Zurücksetzen", "Reset"),
        "pfResetTip" => (
            "Gibt dieser Installation eine neue Zufallsnummer: Was bisher geschickt wurde, lässt sich danach nicht mehr mit dem Neuen verbinden.",
            "Gives this installation a new random number: what was sent before can then no longer be linked to what is sent next.",
        ),
        "pfResetDone" => ("Neue Zufallsnummer für die Leistungswerte.", "New random number for the performance values."),
        "pfAskTitle" => ("Leistungswerte anonym teilen?", "Share performance values anonymously?"),
        "pfAskText" => (
            "Hilf anderen, ihre Karte einzuschätzen: Nach einer Sitzung ab 5 Minuten (nicht im sicheren Modus) schickt der Launcher deine Grafikkarte und ihren Speicher, deinen Prozessor, die Größe deines Arbeitsspeichers, die Version des Linux-Kernels, die Versionen von Launcher, Paket und Laufzeit, deine Einstellungen (Konsole, Auflösung, Upscaler, Frame Generation, Raytracing, Bildratengrenze), die Länge der Sitzung und deine fps an unseren Server, dazu eine Zufallsnummer, die nur dafür gemacht wird. Ohne Namen, ohne Logs, ohne Spielstände; deine IP-Adresse wird nicht gespeichert. Auf der Webseite erscheinen nur zusammengefasste Werte, sobald mindestens zwei Spieler mit derselben Karte und denselben Einstellungen dabei sind.",
            "Help others judge their card: after a session of 5 minutes or more (not in safe mode) the launcher sends your graphics card and its memory, your processor, how much memory your PC has, the Linux kernel's version, the versions of the launcher, the package and the runtime, your settings (console, resolution, upscaler, frame generation, ray tracing, frame-rate cap), the session's length and your fps to our server, with a random number made only for this. No name, no logs, no saves; your IP address is not stored. The website shows only summed-up values, and only once at least two players with the same card and the same settings have sent theirs.",
        ),
        "pfAskNote" => ("Änderbar unter Einstellungen → Leistungswerte anonym teilen.", "You can change this under Settings → Share performance values anonymously."),
        "pfAskYes" => ("Ja, Werte teilen", "Yes, share values"),
        "pfAskNo" => ("Nein, danke", "No, thanks"),
        "pfHint" => ("Du kannst Leistungswerte anonym teilen: Einstellungen → Leistungswerte anonym teilen.", "You can share performance values anonymously: Settings → Share performance values anonymously."),
        "pfSent" => ("Leistungswerte dieser Sitzung anonym geteilt.", "This session's performance values shared anonymously."),
        "pfOthers" => ("Andere Spieler", "Other players"),
        "pfNone" => ("Für deine Karte gibt es noch keine Werte.", "There are no values for your card yet."),
        _ => return None,
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::io::{BufRead, BufReader, Write};
    use std::net::TcpListener;

    fn input() -> Input {
        Input {
            install: "a".repeat(32),
            launcher: "0.5.8".into(),
            package: "2026.12.22".into(),
            fork: "palmline".into(),
            build: "v0.9.3 /home/someone/build".into(),
            os_build: "6.8.0-45-generic".into(),
            card: CardSaid { name: "NVIDIA GeForce RTX 3070".into(), vendor: "nvidia".into(), mb: Some(8192) },
            cpu: "AMD Ryzen 7 5800X 8-Core Processor".into(),
            cpu_threads: 16,
            ram_gb: 32,
            series_s: false,
            output: "2560x1440".into(),
            drawn: "1707x960".into(),
            host: "fsr".into(),
            mode: "quality".into(),
            legacy_dlss: false,
            game_upscaler: 6,
            frame_gen: String::new(),
            rt: false,
            safe: false,
            frame_interval: String::new(),
            secs: 509.4,
            median: Some(38.71),
            low5: Some(27.1),
            steady: Some(37.5),
            over: Some(5),
        }
    }

    #[test]
    fn the_sample_of_a_session() {
        let s = sample(&input()).unwrap();
        let json = serde_json::to_string(&s).unwrap();
        let keys: Vec<String> = serde_json::from_str::<serde_json::Map<String, serde_json::Value>>(&json).unwrap().keys().cloned().collect();
        let mut want = vec!["v", "install", "launcher", "package", "build", "os", "os_build", "gpu", "gpu_vendor", "vram_mb", "cpu", "cpu_threads", "ram_gb", "console", "output", "drawn", "upscaler", "upscaler_mode", "frame_gen", "rt", "safe_mode", "fps_cap", "session_secs", "fps_median", "fps_low5", "fps_low1", "fps_steady", "frames_over_100ms", "ram_peak_mb", "vram_peak_mb"];
        assert!(json.starts_with("{\"v\":1,\"install\":\"aaaa"), "{}", json);
        want.sort();
        let mut keys = keys;
        keys.sort();
        assert_eq!(keys, want);
        assert!(!json.contains("someone") && !json.contains("/home"), "{}", json);
        assert_eq!(s.build, "palmline · v0.9.3");
        assert_eq!((s.upscaler.as_str(), s.upscaler_mode.as_deref(), s.drawn.as_str()), ("fsr", Some("quality"), "1707x960"));
        assert_eq!((s.session_secs, s.fps_median, s.fps_low5, s.fps_steady, s.frames_over_100ms), (509, 38.7, 27.1, Some(37.5), 5));
        assert!(json.contains("\"fps_low1\":null") && json.contains("\"ram_peak_mb\":null") && json.contains("\"os\":\"linux\""));
        // (Not sent: too short, Safe Mode, no figures, no number, an upscaler the server does not know.)
        let mut i = input();
        i.secs = 299.0;
        assert!(sample(&i).is_none());
        let mut i = input();
        i.safe = true;
        assert!(sample(&i).is_none());
        let mut i = input();
        i.median = None;
        assert!(sample(&i).is_none());
        let mut i = input();
        i.install = "XYZ".into();
        assert!(sample(&i).is_none());
        let mut i = input();
        i.host = "dittosr".into();
        assert!(sample(&i).is_none());
        // (The game's FidelityFX at 2/3 as Series S, frame generation, a cap; DLSS at 4K.)
        let mut i = input();
        i.host.clear();
        i.series_s = true;
        i.output = "1920x1080".into();
        i.drawn = "1280x720".into();
        i.game_upscaler = 7;
        i.frame_gen = "2".into();
        i.frame_interval = "16.667".into();
        i.package.clear();
        let s = sample(&i).unwrap();
        assert_eq!((s.console.as_str(), s.upscaler.as_str(), s.upscaler_mode.as_deref(), s.frame_gen.as_str(), s.fps_cap, s.package.clone()), ("series-s", "fsr", Some("quality"), "2x", 60, None));
        let mut i = input();
        i.host = "dlss".into();
        i.mode = "performance".into();
        i.output = "3840x2160".into();
        let s = sample(&i).unwrap();
        assert_eq!((s.upscaler.as_str(), s.upscaler_mode.as_deref(), s.drawn.as_str()), ("dlss", Some("performance"), "1920x1080"));
        let mut i = input();
        i.host.clear();
        i.drawn = i.output.clone();
        let s = sample(&i).unwrap();
        assert_eq!((s.upscaler.as_str(), s.upscaler_mode.clone()), ("off", None));
    }

    #[test]
    fn the_card() {
        let l = "2026-12-18T10:00:00Z INFO palmline_gpu::host: gpu            AMD Radeon RX 7900 XT (vendor 0x1002, device 0x744c), driver 2.0.0, 20464 MB of its own memory, budget not given by the system";
        let ran = gpu_line(l).unwrap();
        assert_eq!(ran, ("AMD Radeon RX 7900 XT".to_string(), 0x1002, 20464));
        assert!(gpu_line("gpu  nothing").is_none());
        let card = |name: &str, vendor: &str, mb: u64, integrated: bool, slot: &str| crate::pc::Card { name: name.into(), vendor: vendor.into(), vram_mb: mb, integrated, slot: slot.into(), ..Default::default() };
        let cards = vec![card("llvmpipe (LLVM 17.0.6, 256 bits)", "10005", 0, false, ""), card("Intel UHD Graphics 770", "8086", 256, true, "0000:00:02.0"), card("NVIDIA GeForce RTX 4070", "10de", 12282, false, "0000:01:00.0")];
        let c = pick_card(None, &cards, "");
        assert_eq!((c.name.as_str(), c.vendor.as_str(), c.mb), ("NVIDIA GeForce RTX 4070", "nvidia", Some(12282)));
        // (The built-in card chosen is not taken over one with its own memory; the runtime's line goes first.)
        assert_eq!(pick_card(None, &cards, "0000:00:02.0").name, "NVIDIA GeForce RTX 4070");
        let c = pick_card(Some(&ran), &cards, "");
        assert_eq!((c.name.as_str(), c.vendor.as_str(), c.mb), ("AMD Radeon RX 7900 XT", "amd", Some(20464)));
        let c = pick_card(None, &cards[..2], "");
        assert_eq!((c.name.as_str(), c.vendor.as_str()), ("Intel UHD Graphics 770", "intel"));
        assert!(is_virtual("Parsec Virtual Display") && is_virtual("llvmpipe (LLVM)") && !is_virtual("AMD Radeon RX 7800 XT"));
        let n = new_install();
        assert!(is_install(&n) && n != new_install());
    }

    #[test]
    fn the_overview() {
        let o: Overview = serde_json::from_str(r#"{"updated":"x","gpus":[{"gpu":"NVIDIA GeForce RTX 3070","gpu_vendor":"nvidia","installs":9,"sessions":40}],"groups":[
            {"gpu":"NVIDIA GeForce RTX(TM) 3070","gpu_vendor":"nvidia","vram_gb":8,"console":"series-x","output":"1920x1080","drawn":"1280x720","upscaler":"fsr","upscaler_mode":"quality","frame_gen":"off","rt":false,"installs":4,"sessions":12,"fps_median":35.2,"fps_p25":30.1,"fps_p75":40.4,"fps_low1_median":24,"last_package":"2026.12.22"},
            {"gpu":"NVIDIA GeForce  RTX 3070","gpu_vendor":"nvidia","vram_gb":8,"console":"series-x","output":"2560x1440","drawn":"1280x720","upscaler":"dlss","upscaler_mode":"performance","frame_gen":"2x","rt":true,"installs":2,"sessions":5,"fps_median":52,"fps_p25":48,"fps_p75":57,"fps_low1_median":null,"last_package":null},
            {"gpu":"NVIDIA GeForce RTX 3070","console":"series-s","output":"1920x1080","upscaler":"game","upscaler_mode":"quality","frame_gen":"off","rt":false,"installs":1,"sessions":1,"fps_median":40,"fps_p25":38,"fps_p75":44},
            {"gpu":"NVIDIA GeForce RTX 3070","output":"3840x2160","upscaler":"off","frame_gen":"off","installs":1,"sessions":0,"fps_median":20,"fps_p25":18,"fps_p75":22},
            {"gpu":"AMD Radeon RX 7900 XT","output":"3840x2160","upscaler":"fsr","installs":3,"sessions":9,"fps_median":30,"fps_p25":28,"fps_p75":33}]}"#).unwrap();
        let g = groups(&o, "NVIDIA GeForce RTX 3070");
        assert_eq!(g.len(), 3);
        assert_eq!((g[0].installs, g[1].installs), (4, 2));
        assert_eq!(group_text(&g[0], "NVIDIA GeForce RTX 3070", true), "Spieler mit einer RTX 3070: meist ~35 fps (30–40) bei 1080p, FSR Qualität, RT aus – 4 Spieler");
        let t = group_text(&g[1], "NVIDIA GeForce RTX 3070", false);
        assert!(t.contains("with frame generation (2x)") && t.contains("DLSS Performance") && t.contains("RT on") && t.ends_with("2 players"), "{}", t);
        assert!(groups(&o, "NVIDIA GeForce RTX 5090").is_empty());
    }

    #[test]
    fn sent_and_fetched() {
        let l = TcpListener::bind("127.0.0.1:0").unwrap();
        let url = format!("http://127.0.0.1:{}", l.local_addr().unwrap().port());
        let (tx, rx) = std::sync::mpsc::channel();
        std::thread::spawn(move || {
            for (status, body) in [(201u16, "{}"), (200, "{\"updated\":\"x\",\"gpus\":[],\"groups\":[{\"gpu\":\"X\",\"installs\":1}]}")] {
                let Ok((s, _)) = l.accept() else { return };
                let mut r = BufReader::new(s.try_clone().unwrap());
                let (mut head, mut len) = (String::new(), 0usize);
                loop {
                    let mut line = String::new();
                    if r.read_line(&mut line).unwrap_or(0) == 0 || line == "\r\n" {
                        break;
                    }
                    if let Some(v) = line.to_ascii_lowercase().strip_prefix("content-length:") {
                        len = v.trim().parse().unwrap_or(0);
                    }
                    head.push_str(&line);
                }
                let mut b = vec![0u8; len];
                let _ = r.read_exact(&mut b);
                head.push_str(&format!("BODY {}\n", String::from_utf8_lossy(&b)));
                let _ = tx.send(head);
                let mut s = s;
                let _ = write!(s, "HTTP/1.1 {} X\r\nContent-Type: application/json\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{}", status, body.len(), body);
            }
        });
        assert_eq!(send(&url, &sample(&input()).unwrap()), Ok(201));
        let asked = rx.recv().unwrap();
        let low = asked.to_ascii_lowercase();
        assert!(asked.starts_with("POST /v1/perf-samples HTTP/1.1") && low.contains("content-type: application/json") && asked.contains("BODY {\"v\":1,\"install\":\"aaaa"), "{}", asked);
        assert!(!low.contains("authorization") && !low.contains("cookie"));
        let o = fetch_overview(&url).unwrap();
        assert_eq!(o.groups.len(), 1);
        assert!(rx.recv().unwrap().starts_with("GET /v1/perf-overview HTTP/1.1"));
        // (No call to a server that is not https.)
        assert!(send("http://example.org", &sample(&input()).unwrap()).is_err());
    }
}
