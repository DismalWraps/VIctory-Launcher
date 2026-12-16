// PortWatch's lists (the Windows launcher's launcher-lab.ps1): its Lab builds and its tracker,
// fetched only when asked for and added to the list of forks on a click (nothing is downloaded
// then); the preset "Lab test" of PLAY; and the look at a folder that holds source or a tool but
// no program ("cannot start the game"). Nothing here runs a project's code.

use crate::app::App;
use crate::look::{self, c, fade};
use crate::store::Fork;
use eframe::egui::{self, pos2, vec2, Align2, Rect, Ui};
use serde_json::Value;
use std::path::Path;

pub const URL_BUILDS: &str = "https://portwatch-vi.xyz/api/lab/builds";
pub const URL_TRACKER: &str = "https://portwatch-vi.xyz/data/tracker.json";

#[derive(Clone, Debug, Default, PartialEq)]
pub struct Entry {
    pub name: String,
    pub repo: String,
    pub branch: String,
    /// The second line: what the list says of it.
    pub sub: String,
    /// What the tracker says of its repository: "takedown" (taken down: its note names HTTP 451 or
    /// a DMCA notice), "missing" (not there any more), or ''.
    pub gone: String,
}

/// What the tracker says of an effort's repository: "takedown", "missing", or ''. Of its note on
/// one that is gone: HTTP 451 named, a takedown; else HTTP 404 named, missing; else a DMCA notice
/// or a takedown spoken of (not "no DMCA notice"), a takedown; else missing.
fn gone_said(x: &Value) -> String {
    let note = x.pointer("/nuked/note").and_then(|n| n.as_str()).unwrap_or("").to_lowercase();
    let nuked = x.get("nuked").map(|n| !n.is_null() && n != &Value::Bool(false)).unwrap_or(false);
    let missing = x.pointer("/stats/missing").and_then(|m| m.as_bool()).unwrap_or(false);
    let words: Vec<&str> = note.split(|c: char| !c.is_ascii_alphanumeric()).filter(|w| !w.is_empty()).collect();
    let has = |w: &str| words.contains(&w);
    let dmca = words.iter().enumerate().any(|(i, w)| *w == "dmca" && (i == 0 || words[i - 1] != "no"));
    if !nuked && !missing {
        String::new()
    } else if has("451") {
        "takedown".into()
    } else if has("404") {
        "missing".into()
    } else if dmca || has("takedown") || note.contains("taken down") {
        "takedown".into()
    } else {
        "missing".into()
    }
}
#[derive(Clone, Debug, Default)]
pub struct Data {
    pub builds: Vec<Entry>,
    pub tracker: Vec<Entry>,
    pub error: String,
}
#[derive(Default)]
pub struct Lab {
    pub view: bool,
    pub busy: bool,
    pub data: Option<Data>,
}

/// `owner/name` of a repository named as an address or as it is, where it is a public GitHub one;
/// a project on a Gitea, Forgejo or Codeberg host as its https address.
pub fn repo_name(text: &str) -> Option<String> {
    if let Some((host, owner, name)) = crate::net::forge(text) {
        return Some(format!("https://{}/{}/{}", host, owner, name));
    }
    let t = text.trim().trim_start_matches("https://github.com/").trim_end_matches(".git").trim_end_matches('/');
    let parts: Vec<&str> = t.split('/').collect();
    let ok = |s: &str| !s.is_empty() && !s.starts_with('-') && s != "." && s != ".." && !s.contains("..") && s.chars().all(|c| c.is_ascii_alphanumeric() || "_.-".contains(c));
    (parts.len() == 2 && ok(parts[0]) && ok(parts[1])).then(|| t.to_string())
}

fn sv(v: &Value, k: &str) -> String {
    match v.get(k) {
        Some(Value::String(s)) => s.clone(),
        Some(Value::Number(n)) => n.to_string(),
        _ => String::new(),
    }
}

/// The two lists as PortWatch serves them: `builds` (name, repo, source, status, endorsements)
/// and the tracker's `efforts` (name, repo, branch, tier, gpu, stats.missing, stats.archived).
/// `t` is a text by its key in the language in use (labNoRepo, labStatus, labMissing, labArchived).
pub fn read_lists(builds: Option<&str>, tracker: Option<&str>, t: &dyn Fn(&str, &[&str]) -> String) -> Data {
    let mut d = Data::default();
    if let Some(text) = builds {
        match serde_json::from_str::<Value>(text) {
            Ok(j) => {
                for x in j.get("builds").and_then(|a| a.as_array()).into_iter().flatten() {
                    let repo = sv(x, "repo");
                    let repo = repo_name(&repo);
                    let first = match &repo {
                        Some(r) => r.clone(),
                        None => t("labNoRepo", &[&crate::tabs::ellipsis(&sv(x, "source"), 140)]),
                    };
                    let sub = format!("{}  ·  {}", first, t("labStatus", &[&sv(x, "status"), &sv(x, "endorsements")]));
                    d.builds.push(Entry { name: sv(x, "name"), repo: repo.unwrap_or_default(), branch: String::new(), sub, gone: String::new() });
                }
            }
            Err(e) => d.error = e.to_string(),
        }
    }
    if let Some(text) = tracker {
        match serde_json::from_str::<Value>(text) {
            Ok(j) => {
                for x in j.get("efforts").and_then(|a| a.as_array()).into_iter().flatten() {
                    let repo = sv(x, "repo");
                    let branch = sv(x, "branch");
                    let mut parts = vec![if branch.is_empty() { repo.clone() } else { format!("{} @ {}", repo, branch) }, sv(x, "tier")];
                    if let Some(g) = x.get("gpu").and_then(|g| g.as_array()) {
                        parts.push(g.iter().filter_map(|s| s.as_str()).collect::<Vec<_>>().join(", "));
                    }
                    if x.pointer("/stats/missing").and_then(|m| m.as_bool()).unwrap_or(false) {
                        parts.push(t("labMissing", &[]));
                    }
                    if x.pointer("/stats/archived").and_then(|m| m.as_bool()).unwrap_or(false) {
                        parts.push(t("labArchived", &[]));
                    }
                    parts.retain(|p| !p.is_empty());
                    d.tracker.push(Entry { name: sv(x, "name"), repo: repo_name(&repo).unwrap_or_default(), branch, sub: parts.join("  ·  "), gone: gone_said(x) });
                }
            }
            Err(e) => {
                if !d.error.is_empty() {
                    d.error.push_str("  ·  ");
                }
                d.error.push_str(&e.to_string());
            }
        }
    }
    d
}

/// What a folder holds that has no program in it: Rust source (a Cargo.toml in it or one folder
/// below), C/C++ source (CMakeLists.txt), or Python scripts. None for a folder of neither.
pub fn research_kind(dir: &Path) -> Option<&'static str> {
    if !dir.is_dir() {
        return None;
    }
    let subs: Vec<std::path::PathBuf> = std::fs::read_dir(dir).map(|rd| rd.flatten().map(|e| e.path()).filter(|p| p.is_dir()).collect()).unwrap_or_default();
    let has = |name: &str| dir.join(name).is_file() || subs.iter().any(|s| s.join(name).is_file());
    if has("Cargo.toml") {
        Some("rust")
    } else if has("CMakeLists.txt") {
        Some("cmake")
    } else if std::fs::read_dir(dir).map(|rd| rd.flatten().any(|e| e.path().extension().map(|x| x == "py").unwrap_or(false))).unwrap_or(false) {
        Some("python")
    } else {
        None
    }
}

impl App {
    pub fn lab_load(&mut self) {
        if self.lab.busy || self.shot_mode() {
            return;
        }
        self.lab.busy = true;
        let tx = self.tx.clone();
        std::thread::spawn(move || {
            let b = crate::net::fetch_text(URL_BUILDS, 8 << 20);
            let t = crate::net::fetch_text(URL_TRACKER, 8 << 20);
            let _ = tx.send(crate::app::Msg::Lab(b, t));
        });
    }
    /// What came of the two fetches: the lists, or what went wrong.
    pub fn lab_loaded(&mut self, b: Result<String, String>, t: Result<String, String>) {
        self.lab.busy = false;
        let lang = self.lang.clone();
        let tr = |k: &str, v: &[&str]| {
            let mut s = crate::texts::t(&lang, k);
            for (i, x) in v.iter().enumerate() {
                s = s.replace(&format!("{{{}}}", i), x);
            }
            s
        };
        let mut d = read_lists(b.as_deref().ok(), t.as_deref().ok(), &tr);
        let mut errors = Vec::new();
        if let Err(e) = &b {
            errors.push(format!("{}: {}", URL_BUILDS, e));
        }
        if let Err(e) = &t {
            errors.push(format!("{}: {}", URL_TRACKER, e));
        }
        if !errors.is_empty() {
            d.error = errors.join("  ·  ");
        }
        self.lab.data = Some(d);
    }
    /// Two example lists, for pictures (`--poke lab=sample`); nothing is fetched.
    pub fn lab_sample(&mut self) {
        let lang = self.lang.clone();
        let tr = |k: &str, v: &[&str]| {
            let mut s = crate::texts::t(&lang, k);
            for (i, x) in v.iter().enumerate() {
                s = s.replace(&format!("{{{}}}", i), x);
            }
            s
        };
        let builds = r#"{"builds":[{"name":"Example Build","repo":"https://github.com/owner/Example-Build","status":"verified","endorsements":4},{"name":"Closed Build","repo":"","source":"shared as a file","status":"new","endorsements":0}]}"#;
        let tracker = r#"{"efforts":[{"name":"Example Fork","repo":"owner/VIctory-Example","branch":"main","tier":"A","gpu":["nvidia","amd"],"stats":{"missing":false,"archived":false}},{"name":"Old Fork","repo":"owner/Old-Fork","tier":"C","stats":{"missing":true,"archived":true}}]}"#;
        self.lab.data = Some(read_lists(Some(builds), Some(tracker), &tr));
    }
    /// A project of the lists taken into the list of forks (not downloaded: that is done from there).
    pub fn lab_add(&mut self, repo: &str, name: &str) {
        let Some(repo) = repo_name(repo) else {
            let l = self.tf("labNoRepoAdd", &[name]);
            return self.say(&l);
        };
        if !self.cfg.forks.keys().any(|k| k.eq_ignore_ascii_case(&repo)) {
            let name = if name.is_empty() { repo.split('/').nth(1).unwrap_or("").to_string() } else { name.to_string() };
            self.cfg.forks.insert(repo.clone(), Fork { name, repo: repo.clone(), ..Default::default() });
            self.add_history("fork", "hForkAdd", vec![repo.clone()]);
            self.save_cfg();
            let l = self.tf("labAddedSaid", &[&repo]);
            self.say(&l);
        }
    }
    /// The preset "Lab test": output 4K, drawn at 1440p (DLSS Quality on NVIDIA, FSR Quality
    /// elsewhere, each in the mode that draws 2/3 of the output; the program's own upscaler where
    /// it has none of its own), frame generation off, the overlay on.
    pub fn lab_preset(&mut self) {
        let kind = self.host().kind;
        self.cfg.profile = "x4k".into();
        self.cfg.output.clear();
        self.cfg.render_scale.clear();
        self.cfg.upscaler.clear();
        self.cfg.host_upscaler.clear();
        let palm = self.prog.as_ref().map(|p| p.palmline).unwrap_or(false);
        let used = if palm {
            self.cfg.host_upscaler = if kind == "nvidia" { "dlss".into() } else { "fsr".into() };
            self.cfg.dlss = "quality".into();
            if kind == "nvidia" { "dlss" } else { "fsr" }
        } else if kind == "nvidia" {
            self.cfg.dlss = "quality".into();
            "dlss"
        } else {
            self.cfg.dlss.clear();
            "own"
        };
        self.cfg.frame_gen.clear();
        self.cfg.frame_generator.clear();
        self.cfg.panel = true;
        self.save_cfg();
        let l = self.tf("labRules", &[&self.t(&format!("labUp_{}", used))]);
        self.say(&l);
    }

    /// The right card of FORKS while PortWatch's lists are shown.
    pub fn lab_card(&mut self, ui: &mut Ui, right: Rect) {
        let (x, w) = (right.left() + 18.0, right.width() - 36.0);
        let mut y = right.top() + 14.0;
        y += self.look.head(ui, x, y, &self.t("labHead"));
        y += self.look.para(ui, x, y, w, &self.t("labSay"), look::regular(11.5), fade(c(look::FG), 0.75)) + 8.0;
        let load = self.t(if self.lab.data.is_some() { "labReload" } else { "labLoad" });
        let lw = self.look.quiet_width(ui, &load);
        if self.look.quiet(ui, Rect::from_min_size(pos2(x, y), vec2(lw, 31.0)), "lab-load", &load, !self.lab.busy).clicked() {
            self.lab_load();
        }
        let back = self.t("labClose");
        let bw = self.look.quiet_width(ui, &back);
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - bw, y), vec2(bw, 31.0)), "lab-back", &back, true).clicked() {
            self.lab.view = false;
        }
        y += 40.0;
        if self.lab.busy {
            ui.painter().text(pos2(x, y), Align2::LEFT_TOP, self.t("labLoading"), look::regular(12.0), fade(c(look::FG), 0.8));
            y += 22.0;
        }
        let Some(d) = self.lab.data.clone() else { return };
        if !d.error.is_empty() {
            y += self.look.para(ui, x, y, w, &self.tf("labFailed", &[&d.error]), look::regular(12.0), c("#ff6a8a")) + 6.0;
        }
        ui.painter().text(pos2(x, y), Align2::LEFT_TOP, self.tf("labLoaded", &[&d.builds.len().to_string(), &d.tracker.len().to_string()]), look::regular(11.5), fade(c(look::FG), 0.7));
        y += 22.0;
        let list = Rect::from_min_max(pos2(x, y), pos2(x + w, right.bottom() - 14.0));
        let mut add: Option<(String, String)> = None;
        let mut show: Option<String> = None;
        ui.scope_builder(egui::UiBuilder::new().max_rect(list), |ui| {
            egui::ScrollArea::vertical().id_salt("lablist").auto_shrink([false, false]).show(ui, |ui| {
                for (head, rows, pre) in [(self.tf("labBuilds", &[&d.builds.len().to_string()]), &d.builds, "b"), (self.tf("labTracker", &[&d.tracker.len().to_string()]), &d.tracker, "t")] {
                    ui.add_space(6.0);
                    ui.label(egui::RichText::new(head).font(look::semicond(13.5)).color(c("#fd8ab4")));
                    for (i, e) in rows.iter().enumerate() {
                        // (Whether it can no longer be downloaded: what the look at it here found,
                        // else what the tracker says. Nothing is asked of the network for this.)
                        let gone = self.cfg.forks.iter().find(|(k, _)| !e.repo.is_empty() && k.eq_ignore_ascii_case(&e.repo)).and_then(|(_, f)| f.gone_why()).map(|w| w.to_string()).or_else(|| (!e.gone.is_empty()).then(|| e.gone.clone()));
                        let (rr, _) = ui.allocate_exact_size(vec2(ui.available_width() - 10.0, if gone.is_some() { 58.0 } else { 44.0 }), egui::Sense::hover());
                        ui.painter().text(rr.min + vec2(2.0, 4.0), Align2::LEFT_TOP, crate::tabs::ellipsis(&e.name, 44), look::semibold(12.5), c(look::FG));
                        ui.painter().text(rr.min + vec2(2.0, 23.0), Align2::LEFT_TOP, crate::tabs::ellipsis(&e.sub, 88), look::regular(10.5), fade(c(look::FG), 0.6));
                        if let Some(w) = &gone {
                            let line = format!("✕ {}  ·  {}", self.t("goneTag"), self.t(&format!("goneWhy_{}", w)));
                            ui.painter().text(rr.min + vec2(2.0, 39.0), Align2::LEFT_TOP, line, look::semibold(10.5), c("#ff6a8a"));
                        }
                        if !e.repo.is_empty() {
                            let there = self.cfg.forks.keys().any(|k| k.eq_ignore_ascii_case(&e.repo));
                            let label = self.t(if there { "labShow" } else { "labAdd" });
                            let bw = self.look.quiet_width(ui, &label).max(96.0);
                            if self.look.quiet(ui, Rect::from_min_size(pos2(rr.right() - bw, rr.top() + 6.0), vec2(bw, 28.0)), &format!("lab-{}-{}", pre, i), &label, true).clicked() {
                                if there {
                                    show = Some(e.repo.clone());
                                } else {
                                    add = Some((e.repo.clone(), e.name.clone()));
                                }
                            }
                        } else {
                            // (No public repository: the button says why it cannot be fetched.)
                            let label = self.t("labWhyNot");
                            let bw = self.look.quiet_width(ui, &label).max(96.0);
                            if self.look.quiet(ui, Rect::from_min_size(pos2(rr.right() - bw, rr.top() + 6.0), vec2(bw, 28.0)), &format!("lab-{}-{}", pre, i), &label, true).clicked() {
                                add = Some((String::new(), e.name.clone()));
                            }
                        }
                    }
                }
            });
        });
        if let Some((repo, name)) = add {
            self.lab_add(&repo, &name);
        }
        if let Some(repo) = show {
            if let Some(k) = self.cfg.forks.keys().find(|k| k.eq_ignore_ascii_case(&repo)).cloned() {
                self.fork_pick = k;
                self.lab.view = false;
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn tr(k: &str, v: &[&str]) -> String {
        format!("{}:{}", k, v.join("/"))
    }
    #[test]
    fn the_two_lists() {
        let builds = r#"{"builds":[{"name":"Alpha","repo":"https://github.com/o/alpha.git","status":"verified","endorsements":3},{"name":"Closed","repo":"","source":"a private share","status":"new","endorsements":0}]}"#;
        let tracker = r#"{"efforts":[{"name":"Beta","repo":"o/beta","branch":"main","tier":"A","gpu":["nvidia","amd"],"stats":{"missing":true,"archived":false}},{"name":"Gamma","repo":"bad repo"}]}"#;
        let d = read_lists(Some(builds), Some(tracker), &tr);
        assert_eq!((d.builds.len(), d.tracker.len()), (2, 2));
        assert_eq!(d.builds[0].repo, "o/alpha");
        assert!(d.builds[0].sub.contains("o/alpha") && d.builds[0].sub.contains("labStatus:verified/3"));
        assert_eq!(d.builds[1].repo, "", "no public repository: no Add button");
        assert!(d.builds[1].sub.starts_with("labNoRepo:a private share"));
        assert_eq!(d.tracker[0].repo, "o/beta");
        assert!(d.tracker[0].sub.contains("o/beta @ main") && d.tracker[0].sub.contains("nvidia, amd") && d.tracker[0].sub.contains("labMissing") && !d.tracker[0].sub.contains("labArchived"));
        assert_eq!(d.tracker[1].repo, "");
        assert_eq!(d.tracker[0].gone, "missing", "missing, and no note of a takedown");
        assert_eq!(d.tracker[1].gone, "");
        assert!(d.builds.iter().all(|b| b.gone.is_empty()));
        assert!(d.error.is_empty());
        let bad = read_lists(Some("not json"), None, &tr);
        assert!(!bad.error.is_empty() && bad.builds.is_empty());
    }
    #[test]
    fn what_the_tracker_says_of_a_repository() {
        let tracker = r#"{"efforts":[{"name":"A","repo":"o/a","nuked":{"note":"Disabled by a DMCA notice (HTTP 451)."},"stats":{"missing":true}},{"name":"B","repo":"o/b","nuked":{"note":"Repository deleted by its owner."}},{"name":"C","repo":"o/c","stats":{"missing":false,"archived":true}},{"name":"D","repo":"o/d","nuked":null},
            {"name":"E","repo":"o/e","nuked":{"note":"Repo gone (HTTP 404). No DMCA notice is published."}},{"name":"F","repo":"o/f","nuked":{"note":"Gone; no DMCA notice known."}},{"name":"G","repo":"o/g","nuked":{"note":"A DMCA notice disabled its network."}}]}"#;
        let d = read_lists(None, Some(tracker), &tr);
        let gone: Vec<&str> = d.tracker.iter().map(|e| e.gone.as_str()).collect();
        assert_eq!(gone, ["takedown", "missing", "", "", "missing", "missing", "takedown"]);
    }
    #[test]
    fn a_fork_that_is_gone() {
        let mut f = Fork { repo: "o/a".into(), gone: "takedown".into(), ..Default::default() };
        assert_eq!(f.gone_why(), Some("takedown"));
        f.gone = "missing".into();
        assert_eq!(f.gone_why(), Some("missing"));
        f.gone = "maybe".into();
        assert_eq!(f.gone_why(), None, "another word is passed over");
        f.gone = "takedown".into();
        f.local = true;
        assert_eq!(f.gone_why(), None, "a folder of one's own is never gone");
        assert_eq!(crate::net::gone_of("repoDmca"), Some("takedown"));
        assert_eq!(crate::net::gone_of("repoGone"), Some("missing"));
        assert_eq!(crate::net::gone_of("netFailed"), None);
        // (Kept and read back under the Windows launcher's names.)
        let j = serde_json::to_value(&Fork { gone: "missing".into(), gone_at: "2026-12-16 09:00:00".into(), ..Default::default() }).unwrap();
        assert_eq!((j["gone"].as_str(), j["goneAt"].as_str()), (Some("missing"), Some("2026-12-16 09:00:00")));
        let back: Fork = serde_json::from_str(r#"{"repo":"o/a"}"#).unwrap();
        assert_eq!((back.gone.as_str(), back.gone_at.as_str()), ("", ""), "an older config has neither");
    }
    #[test]
    fn repository_names() {
        assert_eq!(repo_name("o/n").as_deref(), Some("o/n"));
        assert_eq!(repo_name("https://github.com/o/n.git").as_deref(), Some("o/n"));
        for bad in ["", "o", "o/n/x", "../x", "o/..", "-a/b", "a b/c", "o/n?x=1"] {
            assert_eq!(repo_name(bad), None, "{}", bad);
        }
    }
    #[test]
    fn a_folder_without_a_program() {
        let t = std::env::temp_dir().join(format!("vl-research-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&t);
        std::fs::create_dir_all(t.join("a/b")).unwrap();
        std::fs::create_dir_all(t.join("c")).unwrap();
        std::fs::create_dir_all(t.join("d")).unwrap();
        std::fs::write(t.join("a/Cargo.toml"), "[workspace]").unwrap();
        std::fs::write(t.join("c/CMakeLists.txt"), "project(x)").unwrap();
        std::fs::write(t.join("d/build.py"), "").unwrap();
        assert_eq!(research_kind(&t.join("a")), Some("rust"));
        assert_eq!(research_kind(&t), Some("rust"), "a Cargo.toml one folder below");
        assert_eq!(research_kind(&t.join("c")), Some("cmake"));
        assert_eq!(research_kind(&t.join("d")), Some("python"));
        assert_eq!(research_kind(&t.join("a/b")), None);
        assert_eq!(research_kind(&t.join("nothing")), None);
        let _ = std::fs::remove_dir_all(&t);
    }
}
