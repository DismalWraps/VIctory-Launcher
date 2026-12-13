// SOCIAL › Sync: settings, saves and achievements between PCs, each switched on by itself, only
// while the game does not run: before a start, after the game, and on "Sync now". A save is
// never overwritten without the player's word; a first settings sync on a PC shows what differs.
// The rules of the files are in social_sync.rs.
// GPL-3.0-or-later.

use crate::app::App;
use crate::look::{self, c, fade};
use crate::social::{self, ApiErr, Reply};
use crate::social_sync::{self as sync, SettingsPlan, SlotState, SlotWay};
use crate::social_ui::{arr, ask_frame, js, txt, when};
use eframe::egui::{self, pos2, vec2, Align2, Color32, Rect, Ui};
use serde_json::{json, Value};
use std::collections::{BTreeMap, BTreeSet, VecDeque};
use std::path::PathBuf;
use std::time::{Duration, Instant};

/// A start waiting for the sync before it.
pub struct Pre {
    pub since: Instant,
    pub jobs: BTreeSet<String>,
    pub done: bool,
}

/// A slot the server has newer: take it (or keep this PC's), or, changed on both sides, the
/// conflict dialog.
#[derive(Clone, Debug)]
pub struct SaveAsk {
    pub conflict: bool,
    pub profile: String,
    pub slot: String,
    pub dest: PathBuf,
    /// The server's latest version ({version, title, saved_at, progress, device, blake3}).
    pub server: Value,
    /// This PC's ({title, saved_at, progress, device, hash}); null where it has none.
    pub local: Value,
    pub job: String,
    pub fake: bool,
}

#[derive(Default)]
pub struct FlowView {
    /// The account's switches {settings, saves, achievements}.
    pub flags: Option<Value>,
    pub pre: Option<Pre>,
    /// A first settings sync: what differs, before anything is changed.
    pub preview: Option<(SettingsPlan, i64, String)>,
    pub asks: VecDeque<SaveAsk>,
    /// After the questions: the changed slots uploaded (Sync now).
    pub upload_after: Option<String>,
    pub fake_conflict: Option<Value>,
    /// What the last sync did.
    pub lines: Vec<(String, bool)>,
}

fn stamp() -> String {
    let t = social::rfc3339(std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0));
    t.replace(['-', ':'], "").replace('T', "-").trim_end_matches('Z').to_string()
}
fn now_rfc() -> String {
    social::rfc3339(std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map(|d| d.as_secs() as i64).unwrap_or(0))
}
fn bool_text(b: bool) -> String {
    if b { "1" } else { "0" }.into()
}

impl App {
    /// The account's switch of a sync (only with Social on and signed in).
    pub fn soc_flag(&self, k: &str) -> bool {
        self.soc_live() && self.soc_signed_in() && self.social.flow.flags.as_ref().map(|f| f[k].as_bool().unwrap_or(false)).unwrap_or(false)
    }
    fn soc_line(&mut self, text: String, error: bool) {
        self.say(&format!("Social: {}", text));
        self.social.flow.lines.push((text, error));
        let n = self.social.flow.lines.len();
        if n > 12 {
            self.social.flow.lines.drain(..n - 12);
        }
    }
    /// The story's data folder a start passes (the save profile's, else the runtime's own).
    fn soc_data(&self) -> Option<PathBuf> {
        self.fork_data().into_iter().next()
    }
    fn soc_settings_ini(&self) -> Option<PathBuf> {
        let d = self.soc_data()?;
        let t = sync::titles(&d).into_iter().next()?;
        Some(d.join(t).join("settings.ini"))
    }
    fn soc_achievements_file(&self) -> Option<PathBuf> {
        let d = self.soc_data()?;
        let t = sync::titles(&d).into_iter().next()?;
        Some(d.join(t).join("achievements.txt"))
    }
    fn soc_controls_ini(&self) -> PathBuf {
        self.controls_dir().join("palmline-controls.ini")
    }

    // ================= Settings =================

    /// This PC's settings as the sync knows them (scope:key → value).
    pub fn soc_local_settings(&self) -> BTreeMap<String, String> {
        let mut m = BTreeMap::new();
        if self.lang == "de" || self.lang == "en" {
            m.insert("launcher:language".into(), self.lang.clone());
        }
        m.insert("launcher:skip_intro".into(), bool_text(self.cfg.skip_intro));
        m.insert("launcher:skip_prologue".into(), bool_text(self.cfg.skip_prologue));
        m.insert("launcher:no_nudity".into(), bool_text(self.cfg.no_nudity));
        m.insert("launcher:fps_panel".into(), bool_text(self.cfg.panel));
        m.insert("radio:on".into(), bool_text(self.cfg.radio_on));
        m.insert("radio:volume".into(), self.cfg.radio_volume.min(100).to_string());
        m.insert("radio:dj_every".into(), self.cfg.radio_dj_every.min(10).to_string());
        if !self.cfg.radio_key.trim().is_empty() && self.cfg.radio_key.trim() != "." {
            m.insert("radio:key".into(), self.cfg.radio_key.trim().to_string());
        }
        m.insert("radio:game_radio".into(), bool_text(self.cfg.radio_game_radio));
        let ini = self.soc_settings_ini().and_then(|f| std::fs::read_to_string(f).ok());
        let ctl = std::fs::read_to_string(self.soc_controls_ini()).ok();
        m.extend(sync::file_settings(ini.as_deref(), ctl.as_deref()));
        m
    }
    /// Entries of the server put in here.
    fn soc_apply_settings(&mut self, apply: &BTreeMap<String, String>) {
        let mut f1 = BTreeMap::new();
        let mut ctl = BTreeMap::new();
        let yes = |v: &str| v == "1" || v.eq_ignore_ascii_case("true");
        for (k, v) in apply {
            let Some((scope, key)) = k.split_once(':') else { continue };
            let v = v.trim();
            match (scope, key) {
                ("launcher", "language") if v == "de" || v == "en" => self.lang = v.to_string(),
                ("launcher", "skip_intro") => self.cfg.skip_intro = yes(v),
                ("launcher", "skip_prologue") => self.cfg.skip_prologue = yes(v),
                ("launcher", "no_nudity") => self.cfg.no_nudity = yes(v),
                ("launcher", "fps_panel") => self.cfg.panel = yes(v),
                ("radio", "on") => self.cfg.radio_on = yes(v),
                ("radio", "volume") => self.cfg.radio_volume = v.parse::<u32>().map(|n| n.min(100)).unwrap_or(self.cfg.radio_volume),
                ("radio", "dj_every") => self.cfg.radio_dj_every = v.parse::<u32>().map(|n| n.min(10)).unwrap_or(self.cfg.radio_dj_every),
                ("radio", "key") if crate::radio::key_ok(v) => self.cfg.radio_key = v.to_string(),
                ("radio", "game_radio") => self.cfg.radio_game_radio = yes(v),
                ("f1", k) if sync::F1_KEYS.contains(&k) => {
                    f1.insert(k.to_string(), v.to_string());
                }
                ("controls", k) if sync::control_key_ok(k) => {
                    ctl.insert(k.to_string(), v.to_string());
                }
                _ => {}
            }
        }
        if !f1.is_empty() {
            if let Some(f) = self.soc_settings_ini() {
                let text = std::fs::read_to_string(&f).unwrap_or_default();
                if let Err(e) = crate::store::write_whole(&f, &sync::ini_apply(&text, &f1, false)) {
                    self.soc_line(format!("{}: {}", f.display(), e), true);
                }
            }
        }
        // (The controls only where this PC has the file.)
        let cf = self.soc_controls_ini();
        if !ctl.is_empty() && cf.is_file() {
            let text = std::fs::read_to_string(&cf).unwrap_or_default();
            if let Err(e) = crate::store::write_whole(&cf, &sync::ini_apply(&text, &ctl, true)) {
                self.soc_line(format!("{}: {}", cf.display(), e), true);
            }
            self.reread_controls();
        }
        self.save_cfg();
    }
    fn soc_sync_settings(&mut self, job: &str) {
        let rev = self.cfg.social_sync.rev;
        self.soc_run("settings-get", job, move |c| c.get(&format!("/sync/settings?since={}", rev)));
    }
    /// The plan carried out: `keep` answers a first sync's preview (Some(true): this PC's
    /// values win, Some(false): the server's).
    fn soc_settings_finish(&mut self, mut plan: SettingsPlan, rev: i64, keep: Option<bool>, job: &str) {
        for (k, here, there) in std::mem::take(&mut plan.differ) {
            match keep {
                Some(true) => {
                    plan.send.insert(k, here);
                }
                _ => {
                    plan.apply.insert(k, there);
                }
            }
        }
        let taken = plan.apply.len();
        self.soc_apply_settings(&plan.apply);
        self.cfg.social_sync.rev = self.cfg.social_sync.rev.max(rev);
        if plan.send.is_empty() {
            self.cfg.social_sync.snapshot = self.soc_local_settings();
            self.save_cfg();
            self.soc_line(self.tf("socSyncSettings", &["0", &taken.to_string()]), false);
            self.soc_job_done(job, "settings");
            return;
        }
        let at = now_rfc();
        let changes: Vec<Value> = plan.send.iter().filter_map(|(k, v)| k.split_once(':').map(|(s, key)| json!({ "scope": s, "key": key, "value": v, "changed_at": at }))).collect();
        let body = json!({ "device": social::device_label(), "changes": changes });
        let line = self.tf("socSyncSettings", &[&plan.send.len().to_string(), &taken.to_string()]);
        self.soc_run("settings-put", &format!("{}|{}", job, line), move |c| c.call("PUT", "/sync/settings", Some(body)));
    }

    // ================= Saves =================

    fn soc_profile_name(&self) -> String {
        sync::profile_name(&self.cfg.save)
    }
    /// The server's slots against this PC's: questions where the server has newer ones.
    fn soc_saves_check(&mut self, job: &str) {
        let Some(data) = self.soc_data() else { return self.soc_job_done(job, "saves") };
        self.soc_run("saves-check", job, move |c| {
            let list = c.get("/sync/saves")?;
            let locals: Vec<Value> = sync::local_slots(&data)
                .into_iter()
                .map(|l| {
                    let h = l.head.unwrap_or_default();
                    json!({ "slot": l.slot, "dir": l.dir.display().to_string(), "hash": l.hash, "title": h.title, "saved_at": social::rfc3339(h.time), "progress": h.percent, "device": social::device_label() })
                })
                .collect();
            Ok(json!({ "list": list, "locals": locals, "data": data.display().to_string() }))
        });
    }
    pub fn soc_saves_list(&mut self) {
        if self.soc_live() && self.soc_signed_in() && self.soc_flag("saves") {
            self.soc_get("saves", "/sync/saves");
        }
    }
    /// The slots changed since their last sync uploaded (`only`: one slot, with the base given).
    fn soc_saves_upload(&mut self, job: &str, only: Option<(String, String)>) {
        let Some(data) = self.soc_data() else { return self.soc_job_done(job, "saves") };
        let states = self.cfg.social_sync.slots.clone();
        let profile = self.soc_profile_name();
        self.soc_run("saves-up", job, move |c| {
            let mut out = Vec::new();
            for l in sync::local_slots(&data) {
                let st = states.get(&l.slot).cloned().unwrap_or_default();
                let base = match &only {
                    Some((s, b)) if *s == l.slot => b.clone(),
                    Some(_) => continue,
                    None if st.hash == l.hash => continue,
                    None => st.version.clone(),
                };
                let zip = match sync::zip_dir(&l.dir) {
                    Ok(z) if z.len() <= 4 << 20 => z,
                    Ok(z) => {
                        out.push(json!({ "slot": l.slot, "error": format!("{} MiB > 4 MiB", z.len() >> 20) }));
                        continue;
                    }
                    Err(e) => {
                        out.push(json!({ "slot": l.slot, "error": e }));
                        continue;
                    }
                };
                let h = l.head.clone().unwrap_or_default();
                let q = [
                    ("blake3", l.hash.clone()),
                    ("base", base),
                    ("title", h.title.clone()),
                    ("saved_at", if h.time > 0 { h.time.to_string() } else { String::new() }),
                    ("progress", format!("{:.2}", h.percent)),
                    ("autosave", h.auto.to_string()),
                    ("device", social::device_label()),
                ];
                let local = json!({ "title": h.title, "saved_at": social::rfc3339(h.time), "progress": h.percent, "device": social::device_label(), "hash": l.hash });
                match c.upload_save(&profile, &l.slot, &q, zip) {
                    Ok(v) => out.push(json!({ "slot": l.slot, "version": v["version"]["version"], "hash": l.hash, "dir": l.dir.display().to_string() })),
                    Err(ApiErr::Status { error, body, .. }) if error == "save_conflict" => {
                        out.push(json!({ "slot": l.slot, "conflict": body["server"], "local": local, "dir": l.dir.display().to_string() }))
                    }
                    Err(e) => out.push(json!({ "slot": l.slot, "error": e.text() })),
                }
            }
            Ok(json!({ "results": out, "profile": profile }))
        });
    }
    /// A slot of the server fetched and put in: in place (the one here moved to conflicts/), or
    /// beside it ("Keep both").
    fn soc_save_fetch(&mut self, a: &SaveAsk, both: bool) {
        let (profile, slot, version, dest) = (a.profile.clone(), a.slot.clone(), js(&a.server, "version"), a.dest.clone());
        let what = if both { "save-both" } else { "save-taken" };
        self.soc_run(what, &a.job.clone(), move |c| {
            let bytes = c.download_save(&profile, &slot, &version)?;
            let st = stamp();
            let net = |e: String| ApiErr::Net(e);
            if both {
                let to = sync::keep_both(&bytes, &dest, &st).map_err(net)?;
                Ok(json!({ "slot": slot, "version": version, "to": to.display().to_string() }))
            } else {
                let moved = sync::put_in_place(&bytes, &dest, &st).map_err(net)?;
                let hash = sync::content_hash(&dest).map_err(|e| ApiErr::Net(e.to_string()))?;
                Ok(json!({ "slot": slot, "version": version, "hash": hash, "moved": moved.map(|m| m.display().to_string()) }))
            }
        });
    }

    // ================= Achievements =================

    fn soc_ach_up(&mut self, job: &str) {
        let Some(f) = self.soc_achievements_file() else { return };
        let Ok(text) = std::fs::read_to_string(&f) else { return };
        let list = sync::read_achievements(&text);
        if list.is_empty() {
            return;
        }
        let body = sync::achievements_json(&list);
        self.soc_run("ach-up", job, move |c| c.call("PUT", "/sync/achievements/story", Some(body)));
    }
    fn soc_ach_down(&mut self, job: &str) {
        self.soc_run("ach-get", job, |c| c.get("/sync/achievements"));
    }

    // ================= When =================

    /// Before a start: the sync runs first, and the start goes on once it is done (true: the
    /// start waits).
    pub fn soc_hold_start(&mut self) -> bool {
        if !crate::social_ui::social_shown() {
            return false;
        }
        if let Some(p) = &self.social.flow.pre {
            if p.done {
                self.social.flow.pre = None;
                return false;
            }
            return true;
        }
        let mut jobs = BTreeSet::new();
        if self.soc_flag("settings") {
            jobs.insert("settings".to_string());
        }
        // (A session's start leaves the story's saves alone: the game keeps its own for it.)
        if self.soc_flag("saves") && self.social.play.mp_env.is_empty() {
            jobs.insert("saves".to_string());
        }
        if self.soc_flag("achievements") {
            jobs.insert("ach".to_string());
        }
        if jobs.is_empty() {
            return false;
        }
        self.say(&self.t("socSyncBefore"));
        let todo = jobs.clone();
        self.social.flow.pre = Some(Pre { since: Instant::now(), jobs, done: false });
        if todo.contains("settings") {
            self.soc_sync_settings("pre");
        }
        if todo.contains("saves") {
            self.soc_saves_check("pre");
        }
        if todo.contains("ach") {
            self.soc_ach_down("pre");
        }
        true
    }
    fn soc_job_done(&mut self, job: &str, part: &str) {
        if job == "pre" {
            if let Some(p) = self.social.flow.pre.as_mut() {
                p.jobs.remove(part);
                p.since = Instant::now();
            }
        }
    }
    /// After the game: what changed in it goes up.
    pub fn social_after_game(&mut self, hub: bool) {
        if !crate::social_ui::social_shown() {
            return;
        }
        if self.soc_flag("settings") {
            self.soc_sync_settings("after");
        }
        if !hub && self.soc_flag("saves") {
            self.soc_saves_upload("after", None);
        }
        if !hub && self.soc_flag("achievements") {
            self.soc_ach_up("after");
        }
    }
    /// "Sync now": both ways, questions where needed.
    pub fn soc_sync_now(&mut self) {
        self.social.flow.lines.clear();
        if self.soc_flag("settings") {
            self.soc_sync_settings("now");
        }
        if self.soc_flag("saves") {
            self.soc_saves_check("now");
        }
        if self.soc_flag("achievements") {
            self.soc_ach_up("now");
            self.soc_ach_down("now");
        }
    }

    pub fn social_flow_step(&mut self) {
        let open = self.social.flow.preview.is_some() || !self.social.flow.asks.is_empty();
        let working = self.social.busy.iter().any(|b| b.starts_with("save") || b.starts_with("settings") || b.starts_with("ach"));
        if let Some(after) = self.social.flow.upload_after.clone() {
            if !open && !working {
                self.social.flow.upload_after = None;
                self.soc_saves_upload(&after, None);
            }
        }
        let Some(p) = self.social.flow.pre.as_mut() else { return };
        if p.done {
            return;
        }
        if open {
            p.since = Instant::now();
            return;
        }
        let late = p.since.elapsed() > Duration::from_secs(45);
        if (p.jobs.is_empty() && !working) || late {
            p.done = true;
            if late {
                self.say(&self.t("socSyncLate"));
            }
            if self.session.is_none() {
                self.start_now();
            } else {
                self.social.flow.pre = None;
            }
        }
    }

    pub fn social_flow_reply(&mut self, r: &Reply) -> bool {
        let (job, extra) = r.ctx.split_once('|').map(|(a, b)| (a.to_string(), b.to_string())).unwrap_or((r.ctx.clone(), String::new()));
        match (r.what.as_str(), &r.result) {
            ("sync-flags", Ok(v)) => {
                self.social.flow.flags = Some(v.clone());
                self.soc_saves_list();
            }
            ("saves", Ok(v)) => {
                self.social.data.insert("saves".into(), v.clone());
            }
            ("settings-get", Ok(v)) => {
                let remote: BTreeMap<String, String> = arr(v, "entries").iter().map(|e| (format!("{}:{}", js(e, "scope"), js(e, "key")), js(e, "value").trim().to_string())).collect();
                let rev = v["rev"].as_i64().unwrap_or(0);
                let local = self.soc_local_settings();
                let plan = sync::plan_settings(&self.cfg.social_sync.snapshot, &local, &remote);
                if !plan.differ.is_empty() {
                    self.social.flow.preview = Some((plan, rev, job));
                } else {
                    self.soc_settings_finish(plan, rev, None, &job);
                }
            }
            ("settings-put", Ok(v)) => {
                self.cfg.social_sync.rev = self.cfg.social_sync.rev.max(v["rev"].as_i64().unwrap_or(0));
                self.cfg.social_sync.snapshot = self.soc_local_settings();
                self.save_cfg();
                self.soc_line(extra, false);
                self.soc_job_done(&job, "settings");
            }
            ("saves-check", Ok(v)) => {
                self.social.data.insert("saves".into(), v["list"].clone());
                let data = PathBuf::from(js(v, "data"));
                let profile = self.soc_profile_name();
                let locals = arr(v, "locals");
                let mut asks = 0;
                for s in arr(&v["list"], "slots") {
                    if js(&s, "profile") != profile {
                        continue;
                    }
                    let slot = js(&s, "slot");
                    let latest = s["latest"].clone();
                    let (ver, shash) = (js(&latest, "version"), js(&latest, "blake3"));
                    let local = locals.iter().find(|l| js(l, "slot") == slot).cloned();
                    let lhash = local.as_ref().map(|l| js(l, "hash"));
                    let state = self.cfg.social_sync.slots.get(&slot).cloned();
                    let Some(dest) = local.as_ref().map(|l| PathBuf::from(js(l, "dir"))).or_else(|| sync::slot_dir(&data, &slot)) else { continue };
                    match sync::slot_way(state.as_ref(), lhash.as_deref(), &ver, &shash) {
                        SlotWay::Nothing => {
                            if lhash.as_deref() == Some(shash.as_str()) {
                                self.cfg.social_sync.slots.insert(slot.clone(), SlotState { version: ver, hash: shash });
                            }
                        }
                        way => {
                            asks += 1;
                            self.social.flow.asks.push_back(SaveAsk { conflict: way == SlotWay::Conflict, profile: profile.clone(), slot, dest, server: latest, local: local.unwrap_or(Value::Null), job: job.clone(), fake: false });
                        }
                    }
                }
                self.save_cfg();
                if asks == 0 {
                    self.soc_line(self.t("socSyncSavesSame"), false);
                }
                if job == "now" {
                    self.social.flow.upload_after = Some(job.clone());
                }
                self.soc_job_done(&job, "saves");
            }
            ("saves-up", Ok(v)) => {
                let (mut up, mut bad) = (0, 0);
                let profile = js(v, "profile");
                for x in arr(v, "results") {
                    let slot = js(&x, "slot");
                    if !x["conflict"].is_null() {
                        self.social.flow.asks.push_back(SaveAsk { conflict: true, profile: profile.clone(), slot: slot.clone(), dest: PathBuf::from(js(&x, "dir")), server: x["conflict"].clone(), local: x["local"].clone(), job: job.clone(), fake: false });
                    } else if !js(&x, "error").is_empty() {
                        bad += 1;
                        self.soc_line(format!("{}: {}", slot, js(&x, "error")), true);
                    } else {
                        up += 1;
                        self.cfg.social_sync.slots.insert(slot, SlotState { version: js(&x, "version"), hash: js(&x, "hash") });
                    }
                }
                self.save_cfg();
                if up > 0 || bad == 0 {
                    self.soc_line(self.tf("socSyncSavesUp", &[&up.to_string()]), false);
                }
                self.soc_saves_list();
            }
            ("save-taken", Ok(v)) => {
                self.cfg.social_sync.slots.insert(js(v, "slot"), SlotState { version: js(v, "version"), hash: js(v, "hash") });
                self.save_cfg();
                let moved = js(v, "moved");
                self.soc_line(if moved.is_empty() { self.tf("socSaveTaken", &[&js(v, "slot")]) } else { self.tf("socSaveTakenMoved", &[&js(v, "slot"), &moved]) }, false);
            }
            ("save-both", Ok(v)) => {
                self.soc_line(self.tf("socSaveBoth", &[&js(v, "to")]), false);
                // (This PC's slot goes up over the server's, the other one beside it as a new slot.)
                let slot = js(v, "slot");
                self.soc_saves_upload(&job, Some((slot, js(v, "version"))));
                self.social.flow.upload_after = Some(job.clone());
            }
            ("ach-get", Ok(v)) => {
                self.social.data.insert("achievements".into(), v.clone());
                if let Some(f) = self.soc_achievements_file() {
                    let text = std::fs::read_to_string(&f).unwrap_or_default();
                    if let Some(merged) = sync::merge_achievements(&text, &v["story"]) {
                        match crate::store::write_whole(&f, &merged) {
                            Ok(()) => self.soc_line(self.t("socAchMerged"), false),
                            Err(e) => self.soc_line(format!("{}: {}", f.display(), e), true),
                        }
                    }
                }
                self.soc_job_done(&job, "ach");
            }
            ("ach-up", Ok(_)) => {
                self.soc_line(self.t("socAchUp"), false);
                self.soc_get("achievements", "/sync/achievements");
            }
            (w, Err(e)) if ["settings-get", "settings-put", "saves-check", "saves-up", "save-taken", "save-both", "ach-get", "ach-up", "sync-flags", "saves"].contains(&w) => {
                if w != "saves" {
                    self.soc_line(format!("{}: {}", self.t("socSyncFailed"), e.text()), true);
                }
                let part = if w.starts_with("settings") { "settings" } else if w.starts_with("ach") { "ach" } else { "saves" };
                self.soc_job_done(&job, part);
            }
            _ => return false,
        }
        true
    }

    // ================= The part =================

    pub fn soc_sync_part(&mut self, ui: &mut Ui, body: Rect) {
        let left = Rect::from_min_max(body.min, pos2(body.left() + 600.0, body.bottom()));
        let right = Rect::from_min_max(pos2(left.right() + 12.0, body.top()), body.max);
        self.look.card(ui, left);
        let (x, w) = (left.left() + 22.0, left.width() - 44.0);
        let mut y = left.top() + 18.0;
        y += self.look.head(ui, x, y, &self.t("socSyncHead"));
        y += self.look.para(ui, x, y + 2.0, w, &self.t("socSyncText"), look::regular(12.0), fade(c(look::FG), 0.8)) + 12.0;
        let flags = self.social.flow.flags.clone().unwrap_or(json!({}));
        for (k, title, tag) in [("settings", "socSyncSettingsOn", "socSyncSettingsTag"), ("saves", "socSyncSavesOn", "socSyncSavesTag"), ("achievements", "socSyncAchOn", "socSyncAchTag")] {
            let on = flags[k].as_bool().unwrap_or(false);
            let (resp, h) = self.look.switch(ui, x, y, w, &format!("soc-sync-{}", k), &self.t(title), &self.t(tag), on, !self.soc_busy("sync-flags"));
            if resp.clicked() {
                let mut f = flags.clone();
                f[k] = json!(!on);
                if self.social.fake {
                    self.social.flow.flags = Some(f);
                } else {
                    let b = json!({ k: !on });
                    self.soc_run("sync-flags", "", move |c| c.call("PUT", "/me/sync", Some(b)));
                }
            }
            y += h + 6.0;
        }
        y += 6.0;
        let running = self.session.is_some();
        let busy = self.social.busy.iter().any(|b| b.starts_with("save") || b.starts_with("settings") || b.starts_with("ach"));
        let any = ["settings", "saves", "achievements"].iter().any(|k| flags[*k].as_bool().unwrap_or(false));
        let label = if busy { self.t("socWorking") } else { self.t("socSyncNow") };
        if self.look.go(ui, Rect::from_min_size(pos2(x, y), vec2(200.0, 42.0)), "soc-sync-now", &label, any && !running && !busy).clicked() {
            self.soc_sync_now();
        }
        if running {
            txt(ui, x + 216.0, y + 14.0, &self.t("socSyncGameRuns"), look::regular(11.5), c("#ffd166"));
        }
        y += 56.0;
        y += self.look.head(ui, x, y, &self.t("socSyncLast"));
        let lines = self.social.flow.lines.clone();
        if lines.is_empty() {
            txt(ui, x, y + 2.0, &self.t("socSyncNothingYet"), look::regular(12.0), fade(c(look::FG), 0.6));
        }
        for (l, err) in lines.iter().rev() {
            if y > left.bottom() - 30.0 {
                break;
            }
            y += self.look.para(ui, x, y + 2.0, w, l, look::regular(11.5), if *err { c("#ffb3b3") } else { fade(c(look::FG), 0.8) }) + 4.0;
        }
        // Right: the saves on the server.
        self.look.card(ui, right);
        let (x, w) = (right.left() + 20.0, right.width() - 40.0);
        let mut y = right.top() + 18.0;
        y += self.look.head(ui, x, y, &self.t("socSavesHead"));
        let sv = self.social.data.get("saves").cloned().unwrap_or(Value::Null);
        let (used, quota) = (sv["used_bytes"].as_f64().unwrap_or(0.0), sv["quota_bytes"].as_f64().unwrap_or(0.0));
        if quota > 0.0 {
            y += 24.0;
            self.look.bar(ui, Rect::from_min_size(pos2(x, y), vec2(w, 8.0)), Some((used / quota) as f32), &self.tf("socQuota", &[&format!("{:.1}", used / 1048576.0), &format!("{:.0}", quota / 1048576.0)]));
            y += 20.0;
        }
        let profile = self.soc_profile_name();
        txt(ui, x, y, &self.tf("socSavesProfile", &[&profile]), look::regular(11.5), fade(c(look::FG), 0.7));
        y += 22.0;
        let slots: Vec<Value> = arr(&sv, "slots").into_iter().filter(|s| js(s, "profile") == profile).collect();
        if slots.is_empty() {
            txt(ui, x, y, &self.t(if self.soc_flag("saves") || self.social.fake { "socSavesNone" } else { "socSavesOff" }), look::regular(12.0), fade(c(look::FG), 0.6));
        }
        for s in slots {
            if y > right.bottom() - 60.0 {
                break;
            }
            let l = &s["latest"];
            let row = Rect::from_min_size(pos2(x - 6.0, y), vec2(w + 12.0, 46.0));
            ui.painter().rect_filled(row, egui::CornerRadius::same(8), c("#1a1121"));
            let title = if js(l, "title").is_empty() { js(&s, "slot") } else { js(l, "title") };
            txt(ui, x + 4.0, y + 6.0, &crate::social_ui::cut(ui, &title, &look::semibold(12.5), w - 80.0), look::semibold(12.5), Color32::WHITE);
            txt(ui, x + w - 4.0 - 60.0, y + 6.0, &format!("{:.1} %", l["progress"].as_f64().unwrap_or(0.0)), look::regular(12.0), c(look::PINK));
            let n = arr(&s, "versions").len();
            txt(ui, x + 4.0, y + 26.0, &self.tf(if n == 1 { "socSaveLine1" } else { "socSaveLine" }, &[&when(&js(l, "saved_at")), &js(l, "device"), &n.to_string()]), look::regular(11.0), fade(c(look::FG), 0.65));
            y += 52.0;
        }
        if let Some(d) = self.soc_data() {
            let note = self.tf("socConflictsWhere", &[&d.display().to_string()]);
            self.look.para(ui, x, right.bottom() - 44.0, w, &note, look::regular(11.0), fade(c(look::FG), 0.55));
        }
    }

    // ================= Questions =================

    pub fn social_flow_overlay(&self) -> bool {
        self.social.flow.preview.is_some() || !self.social.flow.asks.is_empty()
    }
    pub fn social_flow_card(&mut self, ui: &mut Ui, r: Rect) {
        if self.social.flow.preview.is_some() {
            return self.soc_preview_card(ui, r);
        }
        if let Some(a) = self.social.flow.asks.front().cloned() {
            if a.conflict {
                self.soc_conflict_card(ui, r, &a);
            } else {
                self.soc_take_card(ui, r, &a);
            }
        }
    }
    /// Answer buttons at a card's foot, the first lit: which was clicked.
    fn soc_answers(&mut self, ui: &mut Ui, card: Rect, id: &str, labels: &[String]) -> Option<usize> {
        let mut right = card.right() - 26.0;
        let mut hit = None;
        for (i, l) in labels.iter().enumerate().rev() {
            let w = self.look.quiet_width(ui, l).max(110.0);
            right -= w;
            let br = Rect::from_min_size(pos2(right, card.bottom() - 52.0), vec2(w, 32.0));
            if i == 0 {
                let resp = ui.interact(br, ui.id().with((id, i)), egui::Sense::click());
                self.look.glow_rect(ui, br, 9.0, if resp.hovered() { 0.88 } else { 1.0 });
                ui.painter().text(br.center(), Align2::CENTER_CENTER, l, look::semibold(12.5), Color32::WHITE);
                if resp.clicked() {
                    hit = Some(i);
                }
            } else if self.look.quiet(ui, br, &format!("{}-{}", id, i), l, true).clicked() {
                hit = Some(i);
            }
            right -= 8.0;
        }
        hit
    }

    fn soc_preview_card(&mut self, ui: &mut Ui, r: Rect) {
        let Some((plan, rev, job)) = self.social.flow.preview.clone() else { return };
        let card = Rect::from_center_size(r.center(), vec2(760.0, 520.0));
        ask_frame(ui, r, card);
        let (x, w) = (card.left() + 26.0, card.width() - 52.0);
        txt(ui, x, card.top() + 22.0, &self.t("socPreviewTitle"), look::semibold(18.0), c(look::FG));
        let h = self.look.para(ui, x, card.top() + 58.0, w, &self.t("socPreviewText"), look::regular(12.0), fade(c(look::FG), 0.8));
        let list = Rect::from_min_max(pos2(x, card.top() + 66.0 + h), pos2(card.right() - 20.0, card.bottom() - 64.0));
        let (here, there) = (self.t("socThisPc"), self.t("socCloud"));
        ui.scope_builder(egui::UiBuilder::new().max_rect(list), |ui| {
            egui::ScrollArea::vertical().id_salt("soc-preview").auto_shrink([false, false]).show(ui, |ui| {
                for (k, a, b) in &plan.differ {
                    let (scope, key) = k.split_once(':').unwrap_or(("", k));
                    let line = format!("{} {}: {} {} → {} {}", scope, key, here, a, there, b);
                    let (rr, _) = ui.allocate_exact_size(vec2(w - 10.0, 22.0), egui::Sense::hover());
                    txt(ui, rr.left(), rr.top() + 3.0, &line, look::mono(12.0), c(look::FG));
                }
            });
        });
        let labels = [self.t("socApply"), self.t("socKeepMine")];
        if let Some(k) = self.soc_answers(ui, card, "soc-preview", &labels) {
            self.social.flow.preview = None;
            self.soc_settings_finish(plan, rev, Some(k == 1), &job);
        }
    }

    /// A side of a save, in words.
    fn soc_side(&self, v: &Value) -> String {
        if v.is_null() {
            return self.t("socSideNone");
        }
        let title = js(v, "title");
        self.tf("socSide", &[if title.is_empty() { "—" } else { &title }, &when(&js(v, "saved_at")), &format!("{:.1}", v["progress"].as_f64().unwrap_or(0.0)), &js(v, "device")])
    }

    fn soc_take_card(&mut self, ui: &mut Ui, r: Rect, a: &SaveAsk) {
        let card = Rect::from_center_size(r.center(), vec2(640.0, 250.0));
        ask_frame(ui, r, card);
        let (x, w) = (card.left() + 26.0, card.width() - 52.0);
        txt(ui, x, card.top() + 22.0, &self.t("socTakeTitle"), look::semibold(18.0), c(look::FG));
        let s = &a.server;
        let text = self.tf("socTakeText", &[&js(s, "device"), &js(s, "title"), &when(&js(s, "saved_at")), &format!("{:.1}", s["progress"].as_f64().unwrap_or(0.0))]);
        let h = self.look.para(ui, x, card.top() + 60.0, w, &text, look::regular(12.5), fade(c(look::FG), 0.88));
        self.look.para(ui, x, card.top() + 70.0 + h, w, &format!("{}: {}", self.t("socThisPc"), self.soc_side(&a.local)), look::regular(11.5), fade(c(look::FG), 0.65));
        let labels = [self.t("socTake"), self.t("socKeepMine")];
        if let Some(k) = self.soc_answers(ui, card, "soc-take", &labels) {
            let a = self.social.flow.asks.pop_front().unwrap_or_else(|| a.clone());
            if a.fake {
                return;
            }
            if k == 0 {
                self.soc_save_fetch(&a, false);
            } else {
                self.soc_keep_mine(&a);
            }
        }
    }
    /// "Keep this PC's": this PC's slot goes up over the server's (or, where this PC has none,
    /// the server's is not asked about again).
    fn soc_keep_mine(&mut self, a: &SaveAsk) {
        let ver = js(&a.server, "version");
        if a.local.is_null() {
            self.cfg.social_sync.slots.insert(a.slot.clone(), SlotState { version: ver, hash: String::new() });
            self.save_cfg();
        } else {
            self.soc_saves_upload(&a.job.clone(), Some((a.slot.clone(), ver)));
        }
    }

    fn soc_conflict_card(&mut self, ui: &mut Ui, r: Rect, a: &SaveAsk) {
        let card = Rect::from_center_size(r.center(), vec2(820.0, 300.0));
        ask_frame(ui, r, card);
        let (x, w) = (card.left() + 26.0, card.width() - 52.0);
        txt(ui, x, card.top() + 22.0, &self.t("socConflictTitle"), look::semibold(18.0), c(look::FG));
        let h = self.look.para(ui, x, card.top() + 58.0, w, &self.t("socConflictText"), look::regular(12.0), fade(c(look::FG), 0.8));
        let y = card.top() + 70.0 + h;
        let half = (w - 16.0) / 2.0;
        for (i, (head, v)) in [(self.t("socThisPc"), &a.local), (self.t("socOtherPc"), &a.server)].iter().enumerate() {
            let b = Rect::from_min_size(pos2(x + i as f32 * (half + 16.0), y), vec2(half, 112.0));
            ui.painter().rect_filled(b, egui::CornerRadius::same(10), c("#120b18"));
            ui.painter().rect_stroke(b, egui::CornerRadius::same(10), egui::Stroke::new(1.0, c("#3d2c48")), egui::StrokeKind::Inside);
            txt(ui, b.left() + 14.0, b.top() + 10.0, head, look::semibold(12.0), c(look::PINK));
            let title = js(v, "title");
            txt(ui, b.left() + 14.0, b.top() + 32.0, &crate::social_ui::cut(ui, if title.is_empty() { "—" } else { &title }, &look::semibold(14.0), half - 28.0), look::semibold(14.0), Color32::WHITE);
            txt(ui, b.left() + 14.0, b.top() + 56.0, &self.tf("socSavedAt", &[&when(&js(v, "saved_at"))]), look::regular(12.0), fade(c(look::FG), 0.8));
            txt(ui, b.left() + 14.0, b.top() + 74.0, &self.tf("socProgress", &[&format!("{:.1}", v["progress"].as_f64().unwrap_or(0.0))]), look::regular(12.0), fade(c(look::FG), 0.8));
            txt(ui, b.left() + 14.0, b.top() + 92.0, &js(v, "device"), look::regular(11.0), fade(c(look::FG), 0.6));
        }
        let labels = [self.t("socKeepMine"), self.t("socTakeOther"), self.t("socKeepBoth")];
        if let Some(k) = self.soc_answers(ui, card, "soc-conflict", &labels) {
            let a = self.social.flow.asks.pop_front().unwrap_or_else(|| a.clone());
            if a.fake {
                return;
            }
            match k {
                0 => self.soc_keep_mine(&a),
                1 => self.soc_save_fetch(&a, false),
                _ => self.soc_save_fetch(&a, true),
            }
        }
    }

    /// For pictures (--poke social=conflict): the dialog with recorded sides.
    pub fn soc_fake_conflict(&mut self) {
        let cf = self.social.flow.fake_conflict.clone().unwrap_or_else(|| {
            json!({
                "local": { "title": "Chapter 4", "saved_at": "2026-12-12T21:14:00Z", "progress": 41.5, "device": social::device_label() },
                "server": { "title": "Chapter 5", "saved_at": "2026-12-13T09:02:00Z", "progress": 43.0, "device": social::device_label().replace("Linux", "Windows") }
            })
        });
        self.social.flow.asks.push_back(SaveAsk { conflict: true, profile: "default".into(), slot: String::new(), dest: PathBuf::new(), server: cf["server"].clone(), local: cf["local"].clone(), job: String::new(), fake: true });
    }
}
