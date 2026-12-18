// Messages of the project's team about a log report, only while log reports are on: at the start
// and after each session, at most every 30 minutes, each report sent in the last 30 days that
// the server still has is asked for them, with its delete token as the bearer and nothing else:
//   GET  <server>/v1/log-reports/{id}/replies                     200 {"replies":[{id, at, text, actions}]}
//                                                                 404: the report is gone, not asked again
//   POST <server>/v1/log-reports/{id}/replies/{reply_id}/read     after it was shown
// No answer, an error: nothing is said. A message is shown as plain text (no markup; a link only
// where it is one of the project's website, else it is taken out). Its suggestions are buttons
// that do nothing until clicked and confirmed; each is undone with the setting it changes.
// GPL-3.0-or-later.

use serde::{Deserialize, Serialize};
use std::io::Read;
use std::time::Duration;

const AGENT: &str = concat!("VIctory-Launcher-Linux/", env!("CARGO_PKG_VERSION"));
/// How often the server is asked at most, and how old a report may be to be asked about.
pub const EVERY_SECS: i64 = 1800;
pub const DAYS: i64 = 30;
/// The suggestions a message may make, in the order their buttons stand.
pub const ACTIONS: &[&str] = &["rt_off", "rt_on", "fg_off", "upscaler_off", "native16_off", "safe_mode_next", "tdr_delay", "pack_logs", "update_package"];

/// A message as it is kept with its report and shown.
#[derive(Serialize, Deserialize, Clone, Debug, Default, PartialEq)]
#[serde(default)]
pub struct Shown {
    pub id: String,
    /// When it was written (as the server said it, YYYY-MM-DDTHH:MMZ).
    pub at: String,
    pub text: String,
    pub links: Vec<String>,
    pub actions: Vec<String>,
    pub hidden: bool,
}

/// What the server said of one report.
#[derive(Debug, PartialEq)]
pub enum Answer {
    /// The messages it has (new or not).
    Replies(Vec<Shown>),
    /// It no longer has the report.
    Gone,
    /// No answer, an error: nothing.
    Nothing,
}

/// A message's text as it is shown, and the website's links in it (for their buttons): no
/// markup, no control signs but line ends, at most 2,000 signs, every link that is not https on
/// the website (`site`, or a name under it) replaced by `gone`.
pub fn text_of(text: &str, site: &str, gone: &str) -> (String, Vec<String>) {
    // (Markup out.)
    let mut plain = String::new();
    let mut inside = false;
    for ch in text.chars() {
        match ch {
            '<' => inside = true,
            '>' if inside => {
                inside = false;
                plain.push(' ');
            }
            _ if inside => {}
            '\r' => {}
            '\n' => plain.push('\n'),
            c if c.is_control() => plain.push(' '),
            c => plain.push(c),
        }
    }
    let mut links = Vec::new();
    let mut out_lines = Vec::new();
    for line in plain.split('\n') {
        let mut words = Vec::new();
        for w in line.split(' ').filter(|w| !w.is_empty()) {
            let low = w.to_ascii_lowercase();
            let is_link = ["http://", "https://", "ftp://", "file://", "javascript:", "data:", "www."].iter().any(|p| low.contains(p));
            if !is_link {
                words.push(w.to_string());
                continue;
            }
            let core = w.trim_end_matches(['.', ',', ';', ':', ')', '!', '?']);
            let tail = &w[core.len()..];
            let ok = core.strip_prefix("https://").map(|rest| {
                let host = rest.split(['/', '?', '#']).next().unwrap_or("").to_ascii_lowercase();
                !site.is_empty() && !host.contains('@') && (host == site || host.ends_with(&format!(".{}", site)))
            });
            if ok == Some(true) && core.starts_with("https://") {
                if !links.contains(&core.to_string()) && links.len() < 3 {
                    links.push(core.to_string());
                }
                words.push(w.to_string());
            } else {
                words.push(format!("{}{}", gone, tail));
            }
        }
        out_lines.push(words.join(" "));
    }
    let mut t = out_lines.join("\n");
    while t.contains("\n\n\n") {
        t = t.replace("\n\n\n", "\n\n");
    }
    let t = t.trim().to_string();
    let t = if t.chars().count() > 2000 { format!("{}…", t.chars().take(1999).collect::<String>()) } else { t };
    (t, links)
}
/// The suggestions of a message this launcher knows, each once, in their own order.
pub fn actions_of(list: &[String]) -> Vec<String> {
    let have: Vec<String> = list.iter().map(|a| a.trim().to_ascii_lowercase()).collect();
    ACTIONS.iter().filter(|a| have.iter().any(|h| h == *a)).map(|a| a.to_string()).collect()
}
/// A message id as it may go into a path.
pub fn plain_id(s: &str) -> bool {
    !s.is_empty() && s.len() <= 64 && s.chars().all(|c| c.is_ascii_alphanumeric() || c == '-')
}
/// Seconds since 1970 of an RFC 3339 time as reports keep it (2026-12-16T10:00:00Z), None where
/// it is not one.
pub fn secs_of(t: &str) -> Option<i64> {
    let b = t.as_bytes();
    if b.len() < 10 {
        return None;
    }
    let num = |a: usize, n: usize| t.get(a..a + n).and_then(|s| s.parse::<i64>().ok());
    let (y, m, d) = (num(0, 4)?, num(5, 2)?, num(8, 2)?);
    let (hh, mm, ss) = (num(11, 2).unwrap_or(0), num(14, 2).unwrap_or(0), num(17, 2).unwrap_or(0));
    // (Days from 1970-01-01, the civil calendar.)
    let (y2, m2) = if m <= 2 { (y - 1, m + 9) } else { (y, m - 3) };
    let era = y2.div_euclid(400);
    let yoe = y2 - era * 400;
    let doy = (153 * m2 + 2) / 5 + d - 1;
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    Some((era * 146097 + doe - 719468) * 86400 + hh * 3600 + mm * 60 + ss)
}
/// Whether a report is asked for messages: sent, with its id and token, in the last 30 days, and
/// not gone from the server.
pub fn asked(r: &crate::reports::Report, now: i64) -> bool {
    r.state == "sent" && !r.server_id.is_empty() && !r.delete_token.is_empty() && !r.replies_done && secs_of(&r.sent).is_some_and(|s| now - s <= DAYS * 86400)
}

fn agent() -> ureq::Agent {
    ureq::AgentBuilder::new().user_agent(AGENT).timeout_connect(Duration::from_secs(15)).timeout_read(Duration::from_secs(30)).build()
}
fn ok_part(s: &str) -> bool {
    !s.is_empty() && s.len() <= 128 && s.chars().all(|c| c.is_ascii_alphanumeric() || c == '-' || c == '_')
}
/// Parses an answer of 200 (`site`, `gone`: as `text_of` takes them).
pub fn parse(body: &str, site: &str, gone: &str) -> Answer {
    let Ok(v) = serde_json::from_str::<serde_json::Value>(body) else { return Answer::Nothing };
    let Some(list) = v["replies"].as_array() else { return Answer::Nothing };
    let mut out = Vec::new();
    for r in list {
        let id = r["id"].as_str().unwrap_or("");
        if !plain_id(id) {
            continue;
        }
        let (text, links) = text_of(r["text"].as_str().unwrap_or(""), site, gone);
        if text.is_empty() {
            continue;
        }
        let acts: Vec<String> = r["actions"].as_array().map(|a| a.iter().filter_map(|x| x.as_str().map(String::from)).collect()).unwrap_or_default();
        let at: String = r["at"].as_str().unwrap_or("").chars().filter(|c| c.is_ascii_alphanumeric() || matches!(c, '-' | ':' | 'T' | 'Z')).take(25).collect();
        out.push(Shown { id: id.to_string(), at, text, links, actions: actions_of(&acts), hidden: false });
    }
    Answer::Replies(out)
}
/// Asks the server for a report's messages.
pub fn fetch(server: &str, id: &str, token: &str, site: &str, gone: &str) -> Answer {
    let Ok(base) = crate::social::server_url(server) else { return Answer::Nothing };
    if !ok_part(id) || !ok_part(token) {
        return Answer::Nothing;
    }
    match agent().get(&format!("{}/v1/log-reports/{}/replies", base, id)).set("Authorization", &format!("Bearer {}", token)).call() {
        Ok(r) if r.status() == 200 => {
            let mut body = String::new();
            if r.into_reader().take(1 << 20).read_to_string(&mut body).is_err() {
                return Answer::Nothing;
            }
            parse(&body, site, gone)
        }
        Err(ureq::Error::Status(404, _)) => Answer::Gone,
        _ => Answer::Nothing,
    }
}
/// Says a message was shown.
pub fn mark_read(server: &str, id: &str, reply: &str, token: &str) -> bool {
    let Ok(base) = crate::social::server_url(server) else { return false };
    if !ok_part(id) || !ok_part(token) || !plain_id(reply) {
        return false;
    }
    agent().post(&format!("{}/v1/log-reports/{}/replies/{}/read", base, id, reply)).set("Authorization", &format!("Bearer {}", token)).send_bytes(&[]).is_ok()
}

/// What a round of asking found: for each report asked (its number), what the server said.
pub type Round = Vec<(String, Answer)>;
/// One round: each report asked in turn, each new message (not among the report's `seen`) said
/// read once it is kept. Runs beside the window.
pub fn round(server: &str, list: &[crate::reports::Report], now: i64, site: &str, gone: &str) -> Round {
    let mut out = Vec::new();
    for r in list.iter().filter(|r| asked(r, now)) {
        let a = fetch(server, &r.server_id, &r.delete_token, site, gone);
        out.push((r.number.clone(), a));
    }
    out
}
/// Takes a round into the queue's reports: 404, gone; new messages kept with their report.
/// Gives back the new ones (number, id, token, message), to show and to say read.
pub fn take(list: &mut [crate::reports::Report], round: Round) -> Vec<(String, String, String, Shown)> {
    let mut new = Vec::new();
    for (number, a) in round {
        let Some(r) = list.iter_mut().find(|r| r.number == number) else { continue };
        match a {
            Answer::Gone => r.replies_done = true,
            Answer::Replies(ms) => {
                for m in ms {
                    if r.seen.contains(&m.id) {
                        continue;
                    }
                    r.seen.push(m.id.clone());
                    r.replies.push(m.clone());
                    new.push((number.clone(), r.server_id.clone(), r.delete_token.clone(), m));
                }
            }
            Answer::Nothing => {}
        }
    }
    new
}

/// The texts of the messages, German and English.
pub fn pair(key: &str) -> Option<(&'static str, &'static str)> {
    Some(match key {
        "replyHead" => ("Nachricht vom Palmline-Team zu deinem Bericht {0}", "Message from the Palmline team about your report {0}"),
        "hReply" => ("Nachricht vom Palmline-Team zu deinem Bericht {0} ({1}): {2}", "Message from the Palmline team about your report {0} ({1}): {2}"),
        "replyLinkGone" => ("[Link entfernt]", "[link removed]"),
        "replyLink" => ("Öffnen: {0}", "Open: {0}"),
        "replyHide" => ("Ausblenden", "Hide"),
        "replyAskTitle" => ("Vorschlag des Palmline-Teams übernehmen?", "Take the Palmline team's suggestion?"),
        "replyAskYes" => ("Übernehmen", "Take it"),
        "replyDo_rt_off" => ("Raytracing ausschalten", "Turn ray tracing off"),
        "replyDo_rt_on" => ("Raytracing einschalten", "Turn ray tracing on"),
        "replyDo_fg_off" => ("Frame Generation ausschalten", "Turn frame generation off"),
        "replyDo_upscaler_off" => ("Hochskalierer der Laufzeit ausschalten", "Turn the runtime's upscaler off"),
        "replyDo_native16_off" => ("Native 16-Bit-Shader ausschalten", "Turn native 16-bit shaders off"),
        "replyDo_safe_mode_next" => ("Nächsten Start im sicheren Modus", "Next start in safe mode"),
        "replyDo_pack_logs" => ("Logs packen", "Pack the logs"),
        "replyDo_update_package" => ("Nach Updates suchen", "Check for updates"),
        "replyAsk_rt_off" => ("Raytracing wird ausgeschaltet; das Spiel nimmt dann das Ersatzlicht. Zurück geht es unter Einstellungen mit dem Schalter „Raytracing“.", "Ray tracing is turned off; the game then takes the substitute light. To undo it, use the \"Ray tracing\" switch under Settings."),
        "replyAsk_rt_on" => ("Raytracing wird eingeschaltet. Zurück geht es unter Einstellungen mit dem Schalter „Raytracing“.", "Ray tracing is turned on. To undo it, use the \"Ray tracing\" switch under Settings."),
        "replyAsk_fg_off" => ("Frame Generation wird ausgeschaltet. Zurück geht es unter Einstellungen bei „Frame Generation“.", "Frame generation is turned off. To undo it, use \"Frame generation\" under Settings."),
        "replyAsk_upscaler_off" => ("Der Hochskalierer der Laufzeit (DLSS, FSR, XeSS oder DittoSR) wird ausgeschaltet; das Spiel nimmt dann seinen eigenen. Zurück geht es unter Einstellungen bei „Hochskalierer“.", "The runtime's upscaler (DLSS, FSR, XeSS or DittoSR) is turned off; the game then takes its own. To undo it, use \"Upscaler\" under Settings."),
        "replyAsk_native16_off" => ("Die nativen 16-Bit-Shader werden ausgeschaltet; beim nächsten Start baut die Laufzeit ihre Pipelines einmal neu (einige Minuten). Zurück geht es unter Einstellungen mit dem Schalter „Native 16-Bit-Shader“.", "Native 16-bit shaders are turned off; at the next start the runtime rebuilds its pipelines once (a few minutes). To undo it, use the \"Native 16-bit shaders\" switch under Settings."),
        "replyAsk_safe_mode_next" => ("Der nächste Start läuft im sicheren Modus, ohne die neueren, schnelleren Wege; danach ist er wieder aus. Zurück geht es vorher unter Einstellungen mit dem Schalter „Sicherer Modus“.", "The next start runs in safe mode, without the newer, faster paths; after it, safe mode is off again. To undo it before then, use the \"Safe mode\" switch under Settings."),
        "replyAsk_pack_logs" => ("Die Logs werden jetzt in eine Zip-Datei gepackt, wie mit „Logs packen“ im Verlauf; dein Benutzername, PC-Name, Spielordner und IP-Adressen werden dabei ersetzt. Gesendet wird nichts.", "The logs are packed into a zip file now, as \"Pack the logs\" in the history does; your user name, PC name, game folder and IP addresses are replaced in it. Nothing is sent."),
        "replyAsk_update_package" => ("Der Launcher sucht jetzt nach einem Update des Pakets. Installiert wird nur, was du danach selbst bestätigst.", "The launcher checks for an update of the package now. Only what you confirm afterwards is installed."),
        "replyDone" => ("Vorschlag des Palmline-Teams übernommen: {0}.", "The Palmline team's suggestion taken: {0}."),
        "replySafeOver" => ("Sicherer Modus wieder aus: Er war nur für diesen einen Start.", "Safe mode off again: it was for that one start only."),
        _ => return None,
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::reports::Report;
    use std::io::{BufRead, BufReader, Write};
    use std::net::TcpListener;

    #[test]
    fn the_text() {
        let (t, links) = text_of("<b>Hi</b> see https://palmline.eu/help/rt?x=1, and https://docs.palmline.eu/a or http://palmline.eu/x and https://evil.example/p and https://palmline.eu.evil.example/ and javascript:alert(1) www.evil.example\r\nbye", "palmline.eu", "[link removed]");
        assert!(t.starts_with("Hi see https://palmline.eu/help/rt?x=1,"), "{}", t);
        assert_eq!(links, vec!["https://palmline.eu/help/rt?x=1".to_string(), "https://docs.palmline.eu/a".to_string()]);
        assert!(!t.contains("evil") && !t.contains("http://") && !t.contains("javascript") && !t.contains("<b>"), "{}", t);
        assert_eq!(t.matches("[link removed]").count(), 5, "{}", t);
        assert!(t.ends_with("\nbye"));
        assert_eq!(text_of(&"a".repeat(5000), "palmline.eu", "x").0.chars().count(), 2000);
        assert_eq!(actions_of(&["pack_logs".into(), "RT_OFF".into(), "format_disk".into(), "rt_off".into()]), vec!["rt_off".to_string(), "pack_logs".to_string()]);
    }

    #[test]
    fn the_answers() {
        assert_eq!(secs_of("2026-12-16T10:00:00Z"), Some(1_797_415_200));
        let now = 1_797_415_200;
        let r = |n: &str, id: &str, tok: &str, sent: &str| Report { number: n.into(), state: "sent".into(), server_id: id.into(), delete_token: tok.into(), sent: sent.into(), ..Default::default() };
        let mut list = vec![r("PL-00AA11", "LR-AAA", "tok-AAA", "2026-12-14T10:00:00Z"), r("PL-00BB22", "LR-BBB", "tok-BBB", "2026-11-01T10:00:00Z")];
        assert!(asked(&list[0], now) && !asked(&list[1], now));
        let body = r#"{"replies":[{"id":"6f1c2b9e-1111","at":"2026-12-18T10:15Z","text":"Please try without ray tracing.","actions":["rt_off","explode"]},{"id":"bad id","text":"no"}]}"#;
        let a = parse(body, "palmline.eu", "x");
        let Answer::Replies(ms) = &a else { panic!() };
        assert_eq!(ms.len(), 1);
        assert_eq!((ms[0].id.as_str(), ms[0].actions.clone()), ("6f1c2b9e-1111", vec!["rt_off".to_string()]));
        assert_eq!(parse("not json", "", "x"), Answer::Nothing);
        let new = take(&mut list, vec![("PL-00AA11".into(), a)]);
        assert_eq!(new.len(), 1);
        assert_eq!((new[0].0.as_str(), new[0].1.as_str(), new[0].2.as_str()), ("PL-00AA11", "LR-AAA", "tok-AAA"));
        assert!(take(&mut list, vec![("PL-00AA11".into(), parse(body, "palmline.eu", "x"))]).is_empty());
        take(&mut list, vec![("PL-00AA11".into(), Answer::Gone)]);
        assert!(list[0].replies_done && !asked(&list[0], now));
    }

    #[test]
    fn the_calls() {
        let l = TcpListener::bind("127.0.0.1:0").unwrap();
        let url = format!("http://127.0.0.1:{}", l.local_addr().unwrap().port());
        let (tx, rx) = std::sync::mpsc::channel();
        std::thread::spawn(move || {
            for (status, body) in [(200u16, r#"{"replies":[{"id":"aaaa-bbbb","at":"2026-12-18T10:15Z","text":"Try safe mode once.","actions":["safe_mode_next"]}]}"#), (404, "{\"error\":\"not_found\"}"), (204, "")] {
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
                let _ = tx.send(head);
                let mut s = s;
                let _ = write!(s, "HTTP/1.1 {} X\r\nContent-Type: application/json\r\nContent-Length: {}\r\nConnection: close\r\n\r\n{}", status, body.len(), body);
            }
        });
        let now = 1_797_415_200;
        let r = |n: &str, id: &str, tok: &str| Report { number: n.into(), state: "sent".into(), server_id: id.into(), delete_token: tok.into(), sent: "2026-12-15T10:00:00Z".into(), ..Default::default() };
        let mut list = vec![r("PL-00CC44", "LR-AAA", "tok-AAA"), r("PL-00DD55", "LR-BBB", "tok-BBB")];
        let got = round(&url, &list, now, "palmline.eu", "x");
        let first = rx.recv().unwrap();
        assert!(first.starts_with("GET /v1/log-reports/LR-AAA/replies HTTP/1.1") && first.to_ascii_lowercase().contains("authorization: bearer tok-aaa"), "{}", first);
        let second = rx.recv().unwrap();
        assert!(second.starts_with("GET /v1/log-reports/LR-BBB/replies HTTP/1.1") && second.to_ascii_lowercase().contains("authorization: bearer tok-bbb"), "{}", second);
        let new = take(&mut list, got);
        assert_eq!(new.len(), 1);
        assert!(list[1].replies_done);
        assert!(mark_read(&url, &new[0].1, &new[0].3.id, &new[0].2));
        let third = rx.recv().unwrap();
        assert!(third.starts_with("POST /v1/log-reports/LR-AAA/replies/aaaa-bbbb/read HTTP/1.1") && third.to_ascii_lowercase().contains("authorization: bearer tok-aaa") && !third.to_ascii_lowercase().contains("cookie"), "{}", third);
        // (No call to a server that is not https.)
        assert_eq!(fetch("http://example.org", "LR-AAA", "t", "", "x"), Answer::Nothing);
    }
}
