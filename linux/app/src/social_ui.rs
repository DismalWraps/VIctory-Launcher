// SOCIAL: Palmline Social in the launcher. Profile · Friends · Sessions · Crews · Sync, the
// question at the start whether to join, signing up (with the recovery codes typed back),
// signing in, recovering, Discord. Nothing is asked of the server while Social is off.
//
// The calls run beside the window (social.rs, one thread each) and come back over a channel;
// sessions and crews are in social_play.rs, the sync in social_flow.rs.
// GPL-3.0-or-later.

use crate::app::{App, Tab};
use crate::look::{self, c, fade};
use crate::social::{self, ApiErr, Client, Reply};
use crate::store;
use eframe::egui::{self, pos2, vec2, Align2, Color32, FontId, Pos2, Rect, Ui};
use serde_json::{json, Value};
use std::collections::{BTreeMap, BTreeSet};
use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::{channel, Receiver, Sender};
use std::sync::Arc;
use std::time::{Duration, Instant};

#[derive(Clone, Copy, PartialEq, Eq, Debug, Default)]
pub enum Part {
    #[default]
    Profile,
    Friends,
    Sessions,
    Crews,
    Sync,
}
pub const PARTS: [(Part, &str, &str); 5] =
    [(Part::Profile, "socProfile", "profile"), (Part::Friends, "socFriends", "friends"), (Part::Sessions, "socSessions", "sessions"), (Part::Crews, "socCrews", "crews"), (Part::Sync, "socSync", "sync")];

/// The way in while signed out.
#[derive(Clone, Copy, PartialEq, Eq, Debug, Default)]
pub enum Door {
    #[default]
    SignIn,
    SignUp,
    Codes,
    Recover,
    Discord,
    DiscordName,
}

/// A Discord sign-in under way.
#[derive(Clone, Debug)]
pub struct Discord {
    pub pending: String,
    pub secret: String,
    pub code: String,
    pub url: String,
    pub every: u64,
    pub next: Instant,
}

/// A player to report, and what about.
#[derive(Clone, Debug, Default)]
pub struct Report {
    pub target: String,
    pub name: String,
    pub context: String,
    pub crew: String,
    pub message: String,
    pub reason: String,
    pub note: String,
}

pub const REASONS: [&str; 8] = ["cheating", "harassment", "hate", "sexual", "spam", "name", "impersonation", "other"];

pub struct SocialView {
    pub part: Part,
    pub door: Door,
    /// The door is shown even where signed in (--poke social=tab:signin).
    pub door_forced: bool,
    pub started: bool,
    pub client: Option<Client>,
    /// The server in use ('' none), and why there is none (a text key).
    pub url: String,
    pub url_fault: Option<&'static str>,
    /// The server's /v1/meta did not answer (said calmly in the tab; asked again once a minute).
    pub meta_down: bool,
    pub meta_at: Option<Instant>,
    /// The server for this run only (--poke social=server:<url>).
    pub url_poke: Option<String>,
    pub tx: Sender<Reply>,
    pub rx: Receiver<Reply>,
    /// The calls under way, by what they are.
    pub busy: BTreeSet<String>,
    /// What the last action came to (an error in red).
    pub note: Option<(String, bool)>,
    /// Recorded answers instead of a server (--poke social=fake:<file>).
    pub fake: bool,
    /// The answers as last fetched: me, friends, invites, joinable, crews, crew, messages,
    /// devices, achievements, saves, meta.
    pub data: BTreeMap<String, Value>,
    // The forms of the door.
    pub login: String,
    pub password: String,
    pub password2: String,
    pub name: String,
    pub code: String,
    pub server: String,
    /// The desktop's keyring answers (None: not asked yet).
    pub keyring: Option<bool>,
    /// The refresh token changed and is to be kept anew ("Stay signed in").
    pub token_dirty: bool,
    pub codes: Vec<String>,
    /// The sign-up to finish: the confirm token, the code's index and its number as shown.
    pub confirm: Option<(String, i64, i64)>,
    /// The codes came with a Discord sign-up (typing one back is not needed).
    pub codes_optional: bool,
    pub discord: Option<Discord>,
    pub signup_token: String,
    /// The question at the start, and its tick "Don't show again".
    pub ask: bool,
    pub ask_never: bool,
    pub events_stop: Option<Arc<AtomicBool>>,
    pub beat: Option<Instant>,
    pub minimized: bool,
    pub report: Option<Report>,
    pub add_friend: String,
    pub new_name: String,
    pub play: crate::social_play::PlayView,
    pub flow: crate::social_flow::FlowView,
    /// The channel the game's overlay talks to (social_channel.rs).
    pub chan: crate::social_channel::ChanView,
}

impl Default for SocialView {
    fn default() -> Self {
        let (tx, rx) = channel();
        SocialView {
            part: Part::Profile,
            door: Door::SignIn,
            door_forced: false,
            started: false,
            client: None,
            url: String::new(),
            url_fault: None,
            meta_down: false,
            meta_at: None,
            url_poke: None,
            tx,
            rx,
            busy: BTreeSet::new(),
            note: None,
            fake: false,
            data: BTreeMap::new(),
            login: String::new(),
            password: String::new(),
            password2: String::new(),
            name: String::new(),
            code: String::new(),
            server: String::new(),
            keyring: None,
            token_dirty: false,
            codes: Vec::new(),
            confirm: None,
            codes_optional: false,
            discord: None,
            signup_token: String::new(),
            ask: false,
            ask_never: false,
            events_stop: None,
            beat: None,
            minimized: false,
            report: None,
            add_friend: String::new(),
            new_name: String::new(),
            play: Default::default(),
            flow: Default::default(),
            chan: Default::default(),
        }
    }
}

impl SocialView {
    pub fn wants_repaint(&self) -> bool {
        !self.busy.is_empty() || self.discord.is_some() || self.flow.pre.is_some()
    }
}

// ---- Small helpers for the answers ----

/// A field of an answer as text (a string as it is, a number written out, else '').
pub fn js(v: &Value, k: &str) -> String {
    match &v[k] {
        Value::String(s) => s.clone(),
        Value::Number(n) => n.to_string(),
        Value::Bool(b) => b.to_string(),
        _ => String::new(),
    }
}
/// An array of an answer (or the answer itself, where it is one).
pub fn arr(v: &Value, k: &str) -> Vec<Value> {
    if let Some(a) = v.as_array() {
        return a.clone();
    }
    v[k].as_array().cloned().unwrap_or_default()
}
/// A server time as "2026-12-13 10:20" (UTC).
pub fn when(s: &str) -> String {
    if s.len() >= 16 {
        format!("{} {}", &s[..10], &s[11..16])
    } else {
        s.to_string()
    }
}
/// Text drawn from its top left: the rect it took.
pub fn txt(ui: &Ui, x: f32, y: f32, s: &str, font: FontId, col: Color32) -> Rect {
    ui.painter().text(pos2(x, y), Align2::LEFT_TOP, s, font, col)
}
/// Text cut to a width (with "…").
pub fn cut(ui: &Ui, s: &str, font: &FontId, width: f32) -> String {
    let w = |t: &str| ui.painter().layout_no_wrap(t.to_string(), font.clone(), Color32::WHITE).size().x;
    if w(s) <= width {
        return s.to_string();
    }
    let mut t: Vec<char> = s.chars().collect();
    while !t.is_empty() && w(&format!("{}…", t.iter().collect::<String>())) > width {
        t.pop();
    }
    format!("{}…", t.iter().collect::<String>())
}
/// A player's picture: a preset (p:N, a colour of its own with the first letter) or Discord's
/// (drawn as Discord's colour with the letter: the picture itself is not fetched).
pub fn avatar(ui: &Ui, centre: Pos2, r: f32, avatar: &str, name: &str) {
    let col = match avatar.strip_prefix("p:").and_then(|n| n.parse::<u32>().ok()) {
        Some(n) => Color32::from(egui::epaint::Hsva::new((n % 24) as f32 / 24.0, 0.55, 0.85, 1.0)),
        None if avatar == "discord" => c("#5865F2"),
        None => c("#6d5a78"),
    };
    let p = ui.painter();
    p.circle_filled(centre, r, col);
    p.circle_stroke(centre, r, egui::Stroke::new(1.0, Color32::from_white_alpha(60)));
    let letter: String = name.chars().next().map(|ch| ch.to_uppercase().collect()).unwrap_or_default();
    p.text(centre, Align2::CENTER_CENTER, letter, look::bold(r * 1.05), Color32::WHITE);
}
/// A card like the window's questions: dark, with a pink edge.
pub fn ask_frame(ui: &Ui, r: Rect, card: Rect) {
    let p = ui.painter();
    p.rect_filled(r, egui::CornerRadius::ZERO, Color32::from_black_alpha(150));
    p.rect_filled(card, egui::CornerRadius::same(14), c("#1b1224"));
    p.rect_stroke(card, egui::CornerRadius::same(14), egui::Stroke::new(1.0, c(look::PINK)), egui::StrokeKind::Inside);
}

impl App {
    // ================= The state =================

    /// Social is on and has a server (and is not only pictures of recorded answers).
    pub fn soc_live(&self) -> bool {
        self.cfg.social_on == Some(true) && self.social.client.is_some() && !self.social.fake && !self.shot_mode()
    }
    pub fn soc_signed_in(&self) -> bool {
        self.social.fake || self.social.client.as_ref().map(|c| c.signed_in()).unwrap_or(false)
    }
    pub fn soc_me(&self) -> Value {
        self.social.data.get("me").cloned().unwrap_or(Value::Null)
    }
    pub fn soc_note(&mut self, text: String, error: bool) {
        self.social.note = Some((text, error));
    }
    /// A server time (seconds) as this PC's local time.
    pub fn soc_local_when(&self, secs: i64) -> String {
        store::format_time(secs, if self.lang == "de" { "%d.%m.%Y %H:%M" } else { "%Y-%m-%d %H:%M" })
    }
    pub fn soc_err(&mut self, e: &ApiErr) {
        let t = match e {
            ApiErr::Net(n) => self.tf("socNoServer", &[n]),
            _ => match e.code() {
                "invalid_credentials" => self.t("socWrongLogin"),
                "rate_limited" => self.t("socRateLimited"),
                "crew_look_locked" => match e {
                    ApiErr::Status { body, .. } => body["retry_at"].as_str().and_then(social::parse_time).map(|t| self.tf("socLookLocked", &[&self.soc_local_when(t)])).unwrap_or_else(|| e.text()),
                    _ => e.text(),
                },
                _ => e.text(),
            },
        };
        self.soc_note(t, true);
    }

    /// The server: this run's, VICTORY_SOCIAL_SERVER, the player's own, what the package names,
    /// else the project's (one that is named but not usable is not passed over).
    pub fn soc_url(&self) -> Result<String, &'static str> {
        Ok(self.soc_url_from()?.0)
    }
    /// The server and where it comes from (a text key for the settings card).
    pub fn soc_url_from(&self) -> Result<(String, &'static str), &'static str> {
        if let Some(u) = &self.social.url_poke {
            return social::server_url(u).map(|u| (u, "socServerOwn"));
        }
        if let Some(u) = social::env_server() {
            return social::server_url(&u).map(|u| (u, "socServerEnv"));
        }
        if !self.cfg.social_server.trim().is_empty() {
            return social::server_url(&self.cfg.social_server).map(|u| (u, "socServerOwn"));
        }
        let dirs = self.package().into_iter().chain(crate::app::package_dir());
        for d in dirs {
            if let Some(u) = social::package_source(&d) {
                return Ok((u, "socServerPackage"));
            }
        }
        Ok((social::PROJECT_SERVER.to_string(), "socServerProject"))
    }
    /// A page of the project's website in the browser (xdg-open).
    pub fn soc_open_web(&self, url: &str) {
        let mut cmd = std::process::Command::new("xdg-open");
        cmd.arg(url);
        crate::session::clean_env(&mut cmd);
        let _ = cmd.spawn();
    }

    /// A call beside the window, kept as under way until it answers.
    pub fn soc_run<F>(&mut self, what: &str, ctx: &str, f: F)
    where
        F: FnOnce(&Client) -> Result<Value, ApiErr> + Send + 'static,
    {
        if self.social.fake {
            self.soc_note(self.t("socFakeNoNet"), false);
            return;
        }
        let Some(cl) = self.social.client.clone() else {
            let k = self.social.url_fault.unwrap_or("socNoPackageServer");
            self.soc_note(self.t(k), true);
            return;
        };
        self.social.busy.insert(what.to_string());
        social::run(&cl, &self.social.tx, what, ctx, f);
    }
    pub fn soc_get(&mut self, what: &str, path: &str) {
        let p = path.to_string();
        self.soc_run(what, "", move |c| c.get(&p));
    }
    pub fn soc_busy(&self, what: &str) -> bool {
        self.social.busy.contains(what)
    }

    // ================= Turning on and off, connecting =================

    /// Social on: the server read, the keyring asked, a kept sign-in taken up.
    pub fn soc_connect(&mut self) {
        self.soc_stop();
        self.social.data.clear();
        match self.soc_url() {
            Ok(u) => {
                self.social.url = u.clone();
                self.social.url_fault = None;
                self.social.client = Some(Client::new(&u));
            }
            Err(k) => {
                self.social.url.clear();
                self.social.url_fault = Some(k);
                self.social.client = None;
                return;
            }
        }
        if self.shot_mode() {
            return;
        }
        self.social.meta_down = false;
        self.social.meta_at = Some(Instant::now());
        self.soc_get("meta", "/meta");
        // (The keyring asked, and the token kept with "Stay signed in" read: beside the window,
        // secret-tool may take a moment.)
        let (url, dir, stay, tx) = (self.social.url.clone(), self.store.dir.clone(), self.cfg.social_stay, self.social.tx.clone());
        self.social.busy.insert("stored".into());
        std::thread::spawn(move || {
            let ok = social::SecretTool::works();
            let _ = tx.send(Reply { what: "keyring".into(), ctx: String::new(), result: Ok(json!(ok)) });
            let token = if stay { social::token_store(&url, &dir, ok).load() } else { None };
            let _ = tx.send(Reply { what: "stored".into(), ctx: String::new(), result: Ok(token.map(Value::String).unwrap_or(Value::Null)) });
        });
    }
    /// Everything that runs stopped (the event stream, the heartbeat); the tokens forgotten here.
    pub fn soc_stop(&mut self) {
        self.soc_channel_stop();
        if let Some(s) = self.social.events_stop.take() {
            s.store(true, Ordering::SeqCst);
        }
        self.social.beat = None;
        self.social.discord = None;
        if let Some(c) = &self.social.client {
            c.forget();
        }
    }
    /// Social switched on or off (off: signed out here only, the kept token deleted).
    pub fn soc_set_on(&mut self, on: bool) {
        self.cfg.social_on = Some(on);
        if on {
            self.save_cfg();
            self.soc_connect();
        } else {
            self.soc_forget_kept();
            self.soc_stop();
            self.social.client = None;
            self.social.data.clear();
            self.social.fake = false;
            self.save_cfg();
        }
    }
    /// The kept refresh token deleted (beside the window: secret-tool may take a moment).
    pub fn soc_forget_kept(&mut self) {
        if self.social.url.is_empty() || self.shot_mode() {
            return;
        }
        let (url, dir, keyring) = (self.social.url.clone(), self.store.dir.clone(), self.social.keyring.unwrap_or(false));
        std::thread::spawn(move || {
            social::token_store(&url, &dir, keyring).delete();
            // (Where the keyring was asked: the file is gone too, should one be there from before.)
            social::token_store(&url, &dir, false).delete();
        });
    }
    /// Signed in: everything loaded, the event stream and the heartbeat started.
    pub fn soc_signed_in_now(&mut self) {
        self.social.door = Door::SignIn;
        self.social.password.clear();
        self.social.password2.clear();
        self.social.code.clear();
        self.social.token_dirty = true;
        self.soc_load_all();
        if let (Some(cl), None) = (self.social.client.clone(), &self.social.events_stop) {
            let stop = Arc::new(AtomicBool::new(false));
            social::events_loop(cl, self.social.tx.clone(), stop.clone(), 0);
            self.social.events_stop = Some(stop);
        }
        self.social.beat = None;
    }
    pub fn soc_load_all(&mut self) {
        self.soc_get("me", "/me");
        self.soc_get("friends", "/friends");
        self.soc_get("invites", "/invites");
        self.soc_get("crews", "/me/crews");
        self.soc_get("devices", "/me/devices");
        self.soc_get("achievements", "/sync/achievements");
        self.soc_joinable();
    }
    /// Signed out: here, and on the server unless it ended there already.
    pub fn soc_sign_out(&mut self, tell_server: bool) {
        self.soc_channel_stop();
        if let Some(cl) = self.social.client.clone() {
            if tell_server {
                std::thread::spawn(move || cl.logout());
            } else {
                cl.forget();
            }
        }
        if let Some(s) = self.social.events_stop.take() {
            s.store(true, Ordering::SeqCst);
        }
        self.soc_forget_kept();
        self.social.data.retain(|k, _| k == "meta");
        self.social.beat = None;
        self.social.door = Door::SignIn;
        self.social.fake = false;
    }

    // ================= Each frame =================

    pub fn social_step(&mut self, ctx: &egui::Context) {
        if !self.social.started {
            self.social.started = true;
            if !self.shot_mode() {
                if self.cfg.social_on == Some(true) {
                    self.soc_connect();
                } else if self.cfg.social_on.is_none() && !self.cfg.social_ask_never {
                    self.social.ask = true;
                }
            }
        }
        while let Ok(r) = self.social.rx.try_recv() {
            self.social.busy.remove(&r.what);
            self.social_reply(r, ctx);
        }
        self.social.minimized = ctx.input(|i| i.viewport().minimized.unwrap_or(false));
        // (The channel of the game's overlay: while Social is on and a player signed in.)
        self.soc_channel_step(ctx);
        let Some(cl) = self.social.client.clone() else { return };
        if self.social.fake {
            return;
        }
        // (A server that did not answer is asked again once a minute.)
        if self.social.meta_down && !self.soc_busy("meta") && self.social.meta_at.map(|t| t.elapsed() >= Duration::from_secs(60)).unwrap_or(true) {
            self.social.meta_at = Some(Instant::now());
            self.soc_get("meta", "/meta");
        }
        if cl.take_ended() {
            self.soc_sign_out(false);
            self.soc_note(self.t("socEnded"), true);
            return;
        }
        if cl.take_changed() {
            self.social.token_dirty = true;
        }
        // (The refresh token kept anew, where "Stay signed in" is on and the keyring was asked.)
        if self.social.token_dirty && self.cfg.social_stay && cl.signed_in() {
            if let (Some(k), Some(t)) = (self.social.keyring, cl.tokens()) {
                self.social.token_dirty = false;
                let (url, dir) = (self.social.url.clone(), self.store.dir.clone());
                std::thread::spawn(move || {
                    let _ = social::token_store(&url, &dir, k).save(&t.refresh);
                });
            }
        }
        // (The heartbeat: every 60 seconds while signed in.)
        if cl.signed_in() && self.social.beat.map(|b| b.elapsed() >= Duration::from_secs(60)).unwrap_or(true) {
            self.social.beat = Some(Instant::now());
            // (A game that told the channel it is in MP leaves "in session" to the hub.)
            let in_mp = self.social.chan.game_state.as_deref() == Some("mp");
            let state = if self.session.as_ref().map(|s| !s.preparing && s.setting_up.is_empty()).unwrap_or(false) && !self.social.play.hub_running && !in_mp {
                "story"
            } else if self.social.minimized {
                "away"
            } else {
                "online"
            };
            let st = state.to_string();
            social::run(&cl, &self.social.tx, "presence", "", move |c| c.post("/presence", json!({ "state": st })));
        }
        // (A Discord sign-in: looked at every few seconds.)
        if let Some(d) = self.social.discord.clone() {
            if Instant::now() >= d.next && !self.soc_busy("discord-poll") {
                if let Some(x) = self.social.discord.as_mut() {
                    x.next = Instant::now() + Duration::from_secs(d.every.clamp(2, 30));
                }
                self.soc_run("discord-poll", "", move |c| c.discord_poll(&d.pending, &d.secret));
            }
        }
        self.social_play_step();
        self.social_flow_step();
    }

    /// An answer of a call.
    fn social_reply(&mut self, r: Reply, ctx: &egui::Context) {
        if self.social_play_reply(&r) || self.social_flow_reply(&r) {
            return;
        }
        let what = r.what.as_str();
        // (What the channel of the game's overlay keeps: the player, friends, crews, events.)
        if let (Some(ch), Ok(v)) = (&self.social.chan.chan, &r.result) {
            match what {
                "me" | "me-patch" => ch.set_me(v),
                "friends" => ch.seed_friends(v),
                "crews" => ch.seed_crews(v),
                "events" => ch.on_events(v),
                _ => {}
            }
        }
        match (what, r.result) {
            ("keyring", Ok(v)) => self.social.keyring = v.as_bool(),
            ("stored", Ok(Value::String(t))) => {
                if let Some(cl) = &self.social.client {
                    cl.use_refresh(&t);
                    self.soc_signed_in_now();
                    self.social.token_dirty = false;
                }
            }
            ("stored", _) => {}
            ("meta", Ok(v)) => {
                self.social.meta_down = false;
                self.social.data.insert("meta".into(), v);
                self.soc_joinable();
            }
            ("me", Ok(v)) => {
                if self.social.new_name.is_empty() {
                    self.social.new_name = js(&v, "name");
                }
                if let Some(f) = v.get("sync") {
                    self.social.flow.flags = Some(f.clone());
                }
                self.social.data.insert("me".into(), v);
            }
            ("me-patch", Ok(v)) => {
                self.social.new_name = js(&v, "name");
                self.social.data.insert("me".into(), v);
                self.soc_get("me", "/me");
                self.soc_note(self.t("socSaved"), false);
            }
            ("friends" | "invites" | "crews" | "devices" | "achievements", Ok(v)) => {
                self.social.data.insert(what.into(), v);
            }
            ("login" | "confirm" | "recover" | "discord-finish", Ok(_)) => {
                self.social.discord = None;
                self.soc_signed_in_now();
                self.soc_note(self.t("socWelcome"), false);
            }
            ("register", Ok(v)) => {
                self.social.codes = arr(&v, "recovery_codes").iter().filter_map(|x| x.as_str().map(String::from)).collect();
                self.social.confirm = Some((js(&v, "confirm_token"), v["confirm_index"].as_i64().unwrap_or(0), v["confirm_number"].as_i64().unwrap_or(1)));
                self.social.codes_optional = false;
                self.social.code.clear();
                self.social.door = Door::Codes;
                self.social.note = None;
            }
            ("discord-begin", Ok(v)) => {
                self.social.discord = Some(Discord {
                    pending: js(&v, "pending_id"),
                    secret: js(&v, "poll_secret"),
                    code: js(&v, "confirm_code"),
                    url: js(&v, "browser_url"),
                    every: v["poll_every"].as_u64().unwrap_or(3),
                    next: Instant::now() + Duration::from_secs(v["poll_every"].as_u64().unwrap_or(3)),
                });
                self.social.door = Door::Discord;
            }
            ("discord-poll", Ok(v)) => match v["state"].as_str().unwrap_or("") {
                "waiting" => {}
                "failed" => {
                    self.social.discord = None;
                    self.social.door = Door::SignIn;
                    self.soc_note(self.tf("socDiscordFailed", &[&js(&v, "reason")]), true);
                }
                "needs_name" => {
                    self.social.discord = None;
                    self.social.signup_token = js(&v, "signup_token");
                    self.social.door = Door::DiscordName;
                }
                _ if self.social.client.as_ref().map(|c| c.signed_in()).unwrap_or(false) => {
                    self.social.discord = None;
                    self.soc_signed_in_now();
                    self.soc_note(self.t("socWelcome"), false);
                }
                _ => {}
            },
            ("discord-finish-codes", Ok(v)) => {
                // (A Discord sign-up: signed in, its codes shown once; typing one back is not needed.)
                self.social.codes = arr(&v, "recovery_codes").iter().filter_map(|x| x.as_str().map(String::from)).collect();
                self.soc_signed_in_now();
                if !self.social.codes.is_empty() {
                    self.social.codes_optional = true;
                    self.social.door = Door::Codes;
                    self.social.door_forced = true;
                }
            }
            ("events", Ok(v)) => self.soc_events(&v, ctx),
            ("events", Err(e)) => {
                if e.status() == 401 || e.code() == "signed_out" {
                    self.soc_sign_out(false);
                    self.soc_note(self.t("socEnded"), true);
                }
            }
            ("presence", _) => {}
            ("device-out", Ok(_)) => {
                self.soc_get("devices", "/me/devices");
                self.soc_note(self.t("socDeviceOut"), false);
            }
            ("report", Ok(_)) => {
                self.social.report = None;
                self.soc_note(self.t("socReported"), false);
            }
            ("friend-do", Ok(_)) => {
                self.soc_get("friends", "/friends");
                self.soc_note(self.t("socDone"), false);
            }
            ("friend-request", Ok(_)) => {
                self.social.add_friend.clear();
                self.soc_get("friends", "/friends");
                self.soc_note(self.t("socRequestSent"), false);
            }
            ("meta", Err(_)) => self.social.meta_down = true,
            ("devices", Err(_)) | ("achievements", Err(_)) => {}
            (_, Err(e)) => {
                if what == "discord-poll" || what == "discord-begin" {
                    if what == "discord-begin" {
                        self.social.door = Door::SignIn;
                    }
                    self.social.discord = None;
                }
                self.soc_err(&e);
            }
            _ => {}
        }
    }

    /// What the event stream told: the lists concerned fetched anew.
    fn soc_events(&mut self, v: &Value, ctx: &egui::Context) {
        if v["reset"].as_bool().unwrap_or(false) {
            self.soc_load_all();
            return;
        }
        let mut friends = false;
        let mut invites = false;
        let mut crews = false;
        let mut chat = false;
        let mut attention = false;
        for e in arr(v, "events") {
            let t = js(&e, "type");
            let data = &e["data"];
            match t.as_str() {
                "presence" => {
                    // (A friend's presence: changed in place.)
                    let who = js(data, "account");
                    if let Some(list) = self.social.data.get_mut("friends").and_then(|f| f["friends"].as_array_mut()) {
                        for f in list.iter_mut() {
                            if f["id"].as_str() == Some(who.as_str()) {
                                f["presence"] = data.clone();
                            }
                        }
                    }
                }
                x if x.starts_with("friend") => {
                    friends = true;
                    attention |= x == "friend_request";
                }
                x if x.starts_with("invite") || x == "session" || x == "kicked" => {
                    invites = true;
                    attention |= x == "invite";
                    if x == "kicked" || (x == "session" && js(data, "state") == "ended") {
                        self.social.play.mine_refresh = true;
                    }
                }
                x if x.starts_with("crew_message") => chat = true,
                x if x.starts_with("crew") => {
                    crews = true;
                    attention |= x == "crew_invite";
                }
                _ => {}
            }
        }
        if friends {
            self.soc_get("friends", "/friends");
        }
        if invites {
            self.soc_get("invites", "/invites");
            self.soc_joinable();
        }
        if crews {
            self.soc_get("crews", "/me/crews");
            self.soc_crew_reload();
        }
        if chat {
            self.soc_chat_reload();
        }
        if attention && self.social.minimized {
            ctx.send_viewport_cmd(egui::ViewportCommand::RequestUserAttention(egui::UserAttentionType::Informational));
        }
    }

    // ================= Pictures =================

    /// --poke social=fake:<file>|tab:<part>|ask|codes|conflict|server:<url>
    pub fn social_poke(&mut self, v: &str) {
        self.social.started = true;
        let (verb, arg) = v.split_once(':').unwrap_or((v, ""));
        match verb {
            "fake" => self.soc_fake(PathBuf::from(arg)),
            "tab" => {
                self.tab = Tab::Social;
                if arg == "signin" {
                    self.social.part = Part::Profile;
                    self.social.door = Door::SignIn;
                    self.social.door_forced = true;
                } else if let Some((p, _, _)) = PARTS.iter().find(|(_, _, n)| *n == arg) {
                    self.social.part = *p;
                }
            }
            "ask" => self.social.ask = true,
            "codes" => {
                if self.social.codes.is_empty() {
                    self.social.codes = (0..10).map(|i| format!("{:04X}-{:04X}-{:04X}", 0x3A7 * (i + 3), 0x91 * (i + 11), 0x5C3 * (i + 7))).collect();
                }
                self.social.confirm = Some((String::new(), 6, 7));
                self.social.codes_optional = false;
                self.tab = Tab::Social;
                self.social.part = Part::Profile;
                self.social.door = Door::Codes;
                self.social.door_forced = true;
                if self.cfg.social_on.is_none() {
                    self.cfg.social_on = Some(true);
                }
            }
            "conflict" => self.soc_fake_conflict(),
            // (The emblem editor over the crew chosen, or a new crew's.)
            "emblem" => {
                let cr = self.social.data.get("crew").cloned().unwrap_or(Value::Null);
                let e = crate::social_emblem::Emblem::from_json(&cr["emblem"]).unwrap_or_else(|| crate::social_emblem::Emblem::default_for("NEW"));
                self.social.play.edit = Some(crate::social_play::EmblemEdit { crew: js(&cr, "id"), e, layer: 0 });
            }
            "server" => {
                self.social.url_poke = Some(arg.to_string());
                self.cfg.social_on = Some(true);
                self.soc_connect();
            }
            _ => self.say(&format!("social: no such poke '{}'", v)),
        }
    }
    /// Recorded answers instead of a server: everything shown, nothing sent.
    fn soc_fake(&mut self, file: PathBuf) {
        let v: Value = match std::fs::read_to_string(&file).ok().and_then(|t| serde_json::from_str(&t).ok()) {
            Some(v) => v,
            None => return self.say(&format!("social: {} could not be read", file.display())),
        };
        self.cfg.social_on = Some(true);
        self.social.fake = true;
        self.social.url = self.soc_url().unwrap_or_else(|_| "https://social.example".into());
        self.social.client = Some(Client::new(&self.social.url));
        for k in ["me", "friends", "invites", "joinable", "crews", "crew", "messages", "devices", "achievements", "saves", "mine"] {
            if !v[k].is_null() {
                self.social.data.insert(k.into(), v[k].clone());
            }
        }
        if let Some(m) = v.get("me") {
            self.social.new_name = js(m, "name");
        }
        self.social.flow.flags = v.get("sync").cloned().or_else(|| v["me"].get("sync").cloned());
        self.social.codes = arr(&v, "codes").iter().filter_map(|x| x.as_str().map(String::from)).collect();
        if let Some(cr) = v.get("crew") {
            self.social.play.crew_sel = Some(js(cr, "id"));
        }
        if let Some(cf) = v.get("conflict") {
            self.social.flow.fake_conflict = Some(cf.clone());
        }
        self.social.keyring = Some(true);
    }

    // ================= The tab =================

    pub fn social_tab(&mut self, ui: &mut Ui, r: Rect) {
        let a = self.area(r);
        let mut x = a.left() + 4.0;
        for (part, key, name) in PARTS {
            let label = self.t(key);
            let (resp, w) = self.look.subtab(ui, x, a.top() - 6.0, &format!("soc-{}", name), &label, self.social.part == part);
            if resp.clicked() {
                self.social.part = part;
                if part == Part::Sync {
                    self.soc_saves_list();
                }
            }
            x += w + 6.0;
        }
        // (At the right of the parts: who is signed in, where.)
        let status = if self.cfg.social_on != Some(true) {
            self.t("socStatusOff")
        } else if self.soc_signed_in() {
            let me = self.soc_me();
            self.tf("socStatusIn", &[&js(&me, "name"), &social::host_key(&self.social.url).replace('_', ":")])
        } else if self.social.client.is_some() {
            self.tf("socStatusOut", &[&social::host_key(&self.social.url).replace('_', ":")])
        } else {
            self.t(self.social.url_fault.unwrap_or("socNoPackageServer"))
        };
        ui.painter().text(pos2(a.right() - 6.0, a.top() + 9.0), Align2::RIGHT_CENTER, &status, look::regular(11.5), fade(c(look::FG), 0.7));
        let body = Rect::from_min_max(pos2(a.left(), a.top() + 34.0), a.max);
        // (What the last action came to, under the parts.)
        let body = if let Some((n, err)) = self.social.note.clone() {
            let line = Rect::from_min_size(body.min, vec2(body.width(), 24.0));
            ui.painter().rect_filled(line, egui::CornerRadius::same(8), if err { c("#40ff5a5a") } else { c("#2afd8ab4") });
            let shown = cut(ui, &n, &look::regular(12.0), line.width() - 60.0);
            txt(ui, line.left() + 10.0, line.top() + 5.0, &shown, look::regular(12.0), if err { c("#ffb3b3") } else { c(look::FG) });
            if self.look.quiet(ui, Rect::from_min_size(pos2(line.right() - 28.0, line.top() + 1.0), vec2(26.0, 22.0)), "soc-note-x", "×", true).clicked() {
                self.social.note = None;
            }
            Rect::from_min_max(pos2(body.left(), body.top() + 30.0), body.max)
        } else {
            body
        };
        let signed = self.soc_signed_in() && !self.social.door_forced;
        match self.social.part {
            Part::Sessions => self.soc_sessions(ui, body, signed),
            _ if !signed => self.soc_signed_out(ui, body),
            Part::Profile => self.soc_profile(ui, body),
            Part::Friends => self.soc_friends(ui, body),
            Part::Crews => self.soc_crews(ui, body),
            Part::Sync => self.soc_sync_part(ui, body),
        }
    }

    // ================= Signed out =================

    fn soc_signed_out(&mut self, ui: &mut Ui, body: Rect) {
        let left = Rect::from_min_max(body.min, pos2(body.left() + 600.0, body.bottom()));
        let right = Rect::from_min_max(pos2(left.right() + 12.0, body.top()), body.max);
        self.soc_settings_card(ui, right, false);
        self.look.card(ui, left);
        let (x, w) = (left.left() + 22.0, left.width() - 44.0);
        let mut y = left.top() + 18.0;
        if self.cfg.social_on != Some(true) {
            y += self.look.head(ui, x, y, &self.t("socOffHead"));
            y += self.look.para(ui, x, y + 4.0, w, &self.t("socOffText"), look::regular(12.5), fade(c(look::FG), 0.85)) + 18.0;
            if self.look.go(ui, Rect::from_min_size(pos2(x, y), vec2(220.0, 44.0)), "soc-on", &self.t("socTurnOn"), true).clicked() {
                self.soc_set_on(true);
            }
            return;
        }
        if self.social.client.is_none() {
            y += self.look.head(ui, x, y, &self.t("socNoServerHead"));
            self.look.para(ui, x, y + 4.0, w, &self.t(self.social.url_fault.unwrap_or("socNoPackageServer")), look::regular(12.5), fade(c(look::FG), 0.85));
            return;
        }
        match self.social.door {
            Door::SignIn => self.soc_door_signin(ui, x, y, w),
            Door::SignUp => self.soc_door_signup(ui, x, y, w),
            Door::Codes => self.soc_door_codes(ui, x, y, w),
            Door::Recover => self.soc_door_recover(ui, x, y, w),
            Door::Discord => self.soc_door_discord(ui, x, y, w),
            Door::DiscordName => self.soc_door_discord_name(ui, x, y, w),
        }
    }

    /// A labelled text box: the height it took.
    fn soc_field(&mut self, ui: &mut Ui, x: f32, y: f32, w: f32, id: &str, label: &str, which: u8, secret: bool) -> f32 {
        txt(ui, x, y, label, look::semibold(12.0), fade(c(look::FG), 0.85));
        let r = Rect::from_min_size(pos2(x, y + 19.0), vec2(w, 30.0));
        ui.painter().rect_filled(r, egui::CornerRadius::same(2), c("#1a1121"));
        ui.painter().rect_stroke(r, egui::CornerRadius::same(2), egui::Stroke::new(1.0, c("#3d2c48")), egui::StrokeKind::Inside);
        let s = &mut self.social;
        let text = match which {
            0 => &mut s.login,
            1 => &mut s.password,
            2 => &mut s.password2,
            3 => &mut s.name,
            4 => &mut s.code,
            5 => &mut s.server,
            6 => &mut s.add_friend,
            _ => &mut s.new_name,
        };
        let edit = egui::TextEdit::singleline(text).id_salt(id).frame(false).password(secret).font(look::regular(12.5)).text_color(c(look::FG)).margin(vec2(8.0, 7.0)).vertical_align(egui::Align::Center);
        ui.put(r, edit);
        56.0
    }
    fn soc_check(&mut self, faults: &[Option<&'static str>]) -> bool {
        if let Some(k) = faults.iter().flatten().next() {
            self.soc_note(self.t(k), true);
            return false;
        }
        true
    }

    fn soc_door_signin(&mut self, ui: &mut Ui, x: f32, mut y: f32, w: f32) {
        y += self.look.head(ui, x, y, &self.t("socSignInHead"));
        y += self.look.para(ui, x, y + 2.0, w, &self.t("socSignInText"), look::regular(12.0), fade(c(look::FG), 0.8)) + 14.0;
        // (Whether the server answers, said calmly; the form stays.)
        let want = self.social.data.get("meta").map(|m| js(m, "min_launcher")).unwrap_or_default();
        if !want.is_empty() && crate::net::newer(&want, crate::app::LAUNCHER_VERSION) {
            y += self.look.para(ui, x, y, w, &self.tf("socServerOld", &[&want]), look::regular(12.0), c("#ffd166")) + 10.0;
        } else if self.social.meta_down {
            y += self.look.para(ui, x, y, w, &self.t("socServerDown"), look::regular(12.0), c("#ffd166")) + 10.0;
        }
        let fw = w.min(380.0);
        y += self.soc_field(ui, x, y, fw, "soc-login", &self.t("socLoginId"), 0, false);
        y += self.soc_field(ui, x, y, fw, "soc-pw", &self.t("socPassword"), 1, true);
        let busy = self.soc_busy("login");
        let label = if busy { self.t("socWorking") } else { self.t("socSignIn") };
        let enter = ui.input(|i| i.key_pressed(egui::Key::Enter)) && !self.social.password.is_empty();
        if (self.look.go(ui, Rect::from_min_size(pos2(x, y + 4.0), vec2(180.0, 40.0)), "soc-signin", &label, !busy).clicked() || enter) && !busy {
            if self.soc_check(&[social::login_fault(&self.social.login)]) {
                let (l, p) = (self.social.login.clone(), self.social.password.clone());
                self.social.note = None;
                self.soc_run("login", "", move |c| c.login(&l, &p));
            }
        }
        y += 62.0;
        let discord = self.social.data.get("meta").map(|m| m["discord_enabled"].as_bool().unwrap_or(false)).unwrap_or(true);
        let items = vec![(self.t("socCreate"), true), (self.t("socForgot"), true), (self.t("socDiscord"), discord && !self.soc_busy("discord-begin"))];
        let (hit, h) = self.look.buttons(ui, x, y, w, "soc-door", &items);
        match hit {
            Some(0) => {
                self.social.door = Door::SignUp;
                self.social.note = None;
            }
            Some(1) => {
                self.social.door = Door::Recover;
                self.social.note = None;
            }
            Some(2) => self.soc_run("discord-begin", "", |c| c.discord_begin()),
            _ => {}
        }
        y += h + 10.0;
        self.look.para(ui, x, y, w, &self.t("socPrivacyNote"), look::regular(11.0), fade(c(look::FG), 0.6));
    }

    fn soc_door_signup(&mut self, ui: &mut Ui, x: f32, mut y: f32, w: f32) {
        y += self.look.head(ui, x, y, &self.t("socSignUpHead"));
        y += self.look.para(ui, x, y + 2.0, w, &self.t("socSignUpText"), look::regular(12.0), fade(c(look::FG), 0.8)) + 12.0;
        let fw = (w - 16.0) / 2.0;
        self.soc_field(ui, x, y, fw, "soc-up-login", &self.t("socLoginIdRule"), 0, false);
        y += self.soc_field(ui, x + fw + 16.0, y, fw, "soc-up-name", &self.t("socNameRule"), 3, false);
        self.soc_field(ui, x, y, fw, "soc-up-pw", &self.t("socPasswordRule"), 1, true);
        y += self.soc_field(ui, x + fw + 16.0, y, fw, "soc-up-pw2", &self.t("socPasswordAgain"), 2, true);
        let busy = self.soc_busy("register");
        let label = if busy { self.t("socProving") } else { self.t("socCreate") };
        if self.look.go(ui, Rect::from_min_size(pos2(x, y + 4.0), vec2(220.0, 40.0)), "soc-register", &label, !busy).clicked() && !busy {
            let faults = [social::login_fault(&self.social.login), social::name_fault(&self.social.name), social::password_fault(&self.social.password, &self.social.password2)];
            if self.soc_check(&faults) {
                let (l, p, n) = (self.social.login.clone(), self.social.password.clone(), self.social.name.clone());
                self.social.note = None;
                self.soc_run("register", "", move |c| c.register(&l, &p, &n));
            }
        }
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + 236.0, y + 9.0), vec2(110.0, 31.0)), "soc-up-back", &self.t("socBack"), !busy).clicked() {
            self.social.door = Door::SignIn;
        }
        y += 60.0;
        self.look.para(ui, x, y, w, &self.t("socCodesComing"), look::regular(11.5), fade(c(look::FG), 0.65));
    }

    fn soc_door_codes(&mut self, ui: &mut Ui, x: f32, mut y: f32, w: f32) {
        y += self.look.head(ui, x, y, &self.t("socCodesHead"));
        y += self.look.para(ui, x, y + 2.0, w, &self.t("socCodesText"), look::regular(12.0), c("#ffd166")) + 12.0;
        let codes = self.social.codes.clone();
        let box_r = Rect::from_min_size(pos2(x, y), vec2(w, 26.0 * 5.0 + 20.0));
        ui.painter().rect_filled(box_r, egui::CornerRadius::same(10), c("#120b18"));
        ui.painter().rect_stroke(box_r, egui::CornerRadius::same(10), egui::Stroke::new(1.0, c("#3d2c48")), egui::StrokeKind::Inside);
        for (i, code) in codes.iter().enumerate() {
            let (col, row) = (i / 5, i % 5);
            let cx = x + 18.0 + col as f32 * (w / 2.0);
            let cy = y + 10.0 + row as f32 * 26.0;
            txt(ui, cx, cy + 2.0, &format!("{:>2}.", i + 1), look::mono(13.0), fade(c(look::FG), 0.5));
            txt(ui, cx + 34.0, cy, code, look::mono(15.0), Color32::WHITE);
        }
        y += box_r.height() + 12.0;
        let items = vec![(self.t("socCopy"), true), (self.t("socSaveCodes"), true)];
        let (hit, h) = self.look.buttons(ui, x, y, w, "soc-codes", &items);
        match hit {
            Some(0) => {
                ui.ctx().copy_text(codes.join("\n"));
                self.soc_note(self.t("socCopied"), false);
            }
            Some(1) => self.soc_save_codes(),
            _ => {}
        }
        y += h + 6.0;
        if self.social.codes_optional {
            if self.look.go(ui, Rect::from_min_size(pos2(x, y), vec2(200.0, 40.0)), "soc-codes-done", &self.t("socCodesDone"), true).clicked() {
                self.social.codes.clear();
                self.social.door = Door::SignIn;
                self.social.door_forced = false;
            }
            return;
        }
        let n = self.social.confirm.as_ref().map(|c| c.2).unwrap_or(1);
        y += self.soc_field(ui, x, y, 260.0, "soc-code-back", &self.tf("socTypeCode", &[&n.to_string()]), 4, false);
        let busy = self.soc_busy("confirm");
        if self.look.go(ui, Rect::from_min_size(pos2(x, y + 2.0), vec2(220.0, 40.0)), "soc-confirm", &self.t("socFinish"), !busy && !self.social.code.trim().is_empty()).clicked() {
            if let Some((tok, idx, _)) = self.social.confirm.clone() {
                let code = self.social.code.clone();
                self.soc_run("confirm", "", move |c| c.confirm(&tok, idx, &code));
            }
        }
    }
    /// The codes as a text file in the player's documents (or home), named so it is found.
    fn soc_save_codes(&mut self) {
        let home = store::home();
        let dir = [home.join("Documents"), home.clone()].into_iter().find(|d| d.is_dir()).unwrap_or(home);
        let who = if self.social.login.trim().is_empty() { "account".to_string() } else { store::safe_name(self.social.login.trim()) };
        let file = dir.join(format!("palmline-social-recovery-codes-{}.txt", who));
        let text = format!("{}\n{}\n\n{}\n", self.t("socCodesFileHead"), social::host_key(&self.social.url), self.social.codes.join("\n"));
        let done = {
            use std::io::Write;
            use std::os::unix::fs::OpenOptionsExt;
            std::fs::OpenOptions::new().write(true).create(true).truncate(true).mode(0o600).open(&file).and_then(|mut f| f.write_all(text.as_bytes()))
        };
        match done {
            Ok(()) => self.soc_note(self.tf("socCodesSaved", &[&file.display().to_string()]), false),
            Err(e) => self.soc_note(format!("{}: {}", file.display(), e), true),
        }
    }

    fn soc_door_recover(&mut self, ui: &mut Ui, x: f32, mut y: f32, w: f32) {
        y += self.look.head(ui, x, y, &self.t("socRecoverHead"));
        y += self.look.para(ui, x, y + 2.0, w, &self.t("socRecoverText"), look::regular(12.0), fade(c(look::FG), 0.8)) + 12.0;
        let fw = (w - 16.0) / 2.0;
        self.soc_field(ui, x, y, fw, "soc-rc-login", &self.t("socLoginId"), 0, false);
        y += self.soc_field(ui, x + fw + 16.0, y, fw, "soc-rc-code", &self.t("socRecoveryCode"), 4, false);
        self.soc_field(ui, x, y, fw, "soc-rc-pw", &self.t("socNewPassword"), 1, true);
        y += self.soc_field(ui, x + fw + 16.0, y, fw, "soc-rc-pw2", &self.t("socPasswordAgain"), 2, true);
        let busy = self.soc_busy("recover");
        if self.look.go(ui, Rect::from_min_size(pos2(x, y + 4.0), vec2(260.0, 40.0)), "soc-recover", &self.t("socRecoverGo"), !busy).clicked() && !busy {
            let faults = [social::login_fault(&self.social.login), social::password_fault(&self.social.password, &self.social.password2)];
            if self.soc_check(&faults) {
                let (l, code, p) = (self.social.login.clone(), self.social.code.clone(), self.social.password.clone());
                self.soc_run("recover", "", move |c| c.recover(&l, &code, &p));
            }
        }
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + 276.0, y + 9.0), vec2(110.0, 31.0)), "soc-rc-back", &self.t("socBack"), !busy).clicked() {
            self.social.door = Door::SignIn;
        }
        y += 62.0;
        self.look.para(ui, x, y, w, &self.t("socRecoverNote"), look::regular(11.5), fade(c(look::FG), 0.65));
    }

    fn soc_door_discord(&mut self, ui: &mut Ui, x: f32, mut y: f32, w: f32) {
        y += self.look.head(ui, x, y, &self.t("socDiscordHead"));
        y += self.look.para(ui, x, y + 2.0, w, &self.t("socDiscordText"), look::regular(12.0), fade(c(look::FG), 0.8)) + 14.0;
        let d = self.social.discord.clone();
        let code = d.as_ref().map(|d| d.code.clone()).unwrap_or_default();
        txt(ui, x, y, &self.t("socDiscordCode"), look::semibold(12.0), fade(c(look::FG), 0.8));
        txt(ui, x, y + 20.0, &code, look::mono(30.0), Color32::WHITE);
        y += 70.0;
        let url = d.as_ref().map(|d| d.url.clone()).unwrap_or_default();
        if self.look.go(ui, Rect::from_min_size(pos2(x, y), vec2(300.0, 40.0)), "soc-discord-open", &self.t("socDiscordOpen"), !url.is_empty()).clicked() {
            let mut cmd = std::process::Command::new("xdg-open");
            cmd.arg(&url);
            crate::session::clean_env(&mut cmd);
            let _ = cmd.spawn();
        }
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + 316.0, y + 5.0), vec2(110.0, 31.0)), "soc-discord-cancel", &self.t("socCancel"), true).clicked() {
            self.social.discord = None;
            self.social.door = Door::SignIn;
        }
        y += 58.0;
        let dots = ".".repeat(1 + (self.now_time as usize) % 3);
        txt(ui, x, y, &format!("{}{}", self.t("socDiscordWaiting"), dots), look::regular(12.0), fade(c(look::FG), 0.7));
    }

    fn soc_door_discord_name(&mut self, ui: &mut Ui, x: f32, mut y: f32, w: f32) {
        y += self.look.head(ui, x, y, &self.t("socDiscordNameHead"));
        y += self.look.para(ui, x, y + 2.0, w, &self.t("socDiscordNameText"), look::regular(12.0), fade(c(look::FG), 0.8)) + 12.0;
        y += self.soc_field(ui, x, y, 300.0, "soc-dn-name", &self.t("socNameRule"), 3, false);
        let busy = self.soc_busy("discord-finish-codes");
        if self.look.go(ui, Rect::from_min_size(pos2(x, y + 4.0), vec2(220.0, 40.0)), "soc-dn-go", &self.t("socCreate"), !busy).clicked() && !busy && self.soc_check(&[social::name_fault(&self.social.name)]) {
            let (t, n) = (self.social.signup_token.clone(), self.social.name.clone());
            self.soc_run("discord-finish-codes", "", move |c| c.discord_finish(&t, &n));
        }
    }

    // ================= Settings of Social (beside the door and the profile) =================

    fn soc_settings_card(&mut self, ui: &mut Ui, r: Rect, signed: bool) {
        self.look.card(ui, r);
        let (x, w) = (r.left() + 20.0, r.width() - 40.0);
        let mut y = r.top() + 18.0;
        y += self.look.head(ui, x, y, &self.t("socSettingsHead")) + 6.0;
        let on = self.cfg.social_on == Some(true);
        let (resp, h) = self.look.switch(ui, x, y, w, "soc-switch", &self.t("socUse"), &self.t("socUseTag"), on, true);
        if resp.clicked() {
            self.soc_set_on(!on);
        }
        y += h + 8.0;
        // The server.
        txt(ui, x, y, &self.t("socServer"), look::semibold(12.0), fade(c(look::FG), 0.85));
        y += 19.0;
        let shown = if self.social.url.is_empty() { self.t("socServerNone") } else { self.social.url.clone() };
        let from = self.t(self.soc_url_from().map(|(_, k)| k).unwrap_or("socServerOwn"));
        txt(ui, x, y, &cut(ui, &format!("{} · {}", shown, from), &look::regular(12.0), w), look::regular(12.0), c(look::FG));
        y += 22.0;
        let fr = Rect::from_min_size(pos2(x, y), vec2(w - 190.0, 28.0));
        let mut s = std::mem::take(&mut self.social.server);
        self.look.field(ui, fr, "soc-server", &mut s, "https://…");
        self.social.server = s;
        if self.look.quiet(ui, Rect::from_min_size(pos2(fr.right() + 6.0, y - 1.0), vec2(80.0, 30.0)), "soc-server-use", &self.t("socServerUse"), !self.social.server.trim().is_empty()).clicked() {
            match social::server_url(&self.social.server) {
                Ok(u) => {
                    if signed {
                        self.soc_sign_out(true);
                    }
                    self.cfg.social_server = u;
                    self.social.server.clear();
                    self.save_cfg();
                    if on {
                        self.soc_connect();
                    }
                }
                Err(k) => self.soc_note(self.t(k), true),
            }
        }
        if self.look.quiet(ui, Rect::from_min_size(pos2(fr.right() + 92.0, y - 1.0), vec2(98.0, 30.0)), "soc-server-reset", &self.t("socServerReset"), !self.cfg.social_server.is_empty()).clicked() {
            if signed {
                self.soc_sign_out(true);
            }
            self.cfg.social_server.clear();
            self.save_cfg();
            if on {
                self.soc_connect();
            }
        }
        y += 40.0;
        // Stay signed in.
        let tag = match self.social.keyring {
            Some(false) => {
                let file = self.store.dir.join(format!("social-{}.token", social::host_key(&self.social.url)));
                self.tf("socStayFile", &[&file.display().to_string()])
            }
            _ => self.t("socStayKeyring"),
        };
        let (resp, h) = self.look.switch(ui, x, y, w, "soc-stay", &self.t("socStay"), &tag, self.cfg.social_stay, on);
        if resp.clicked() {
            self.cfg.social_stay = !self.cfg.social_stay;
            if self.cfg.social_stay {
                self.social.token_dirty = true;
            } else {
                self.soc_forget_kept();
            }
            self.save_cfg();
        }
        y += h + 6.0;
        if !signed {
            return;
        }
        // The devices signed in, and signing out.
        let me = self.soc_me();
        y += 6.0;
        y += self.look.head(ui, x, y, &self.t("socDevices"));
        let devices = arr(self.social.data.get("devices").unwrap_or(&Value::Null), "devices");
        for (i, d) in devices.iter().take(6).enumerate() {
            let current = d["current"].as_bool().unwrap_or(false);
            let line = format!("{}{} · {}", js(d, "label"), if current { self.t("socThisDevice") } else { String::new() }, when(&js(d, "last_used_at")));
            txt(ui, x, y + 4.0, &cut(ui, &line, &look::regular(12.0), w - 100.0), look::regular(12.0), if current { Color32::WHITE } else { fade(c(look::FG), 0.8) });
            if !current && self.look.quiet(ui, Rect::from_min_size(pos2(x + w - 90.0, y), vec2(90.0, 26.0)), &format!("soc-dev-{}", i), &self.t("socSignOutDevice"), true).clicked() {
                let id = js(d, "id");
                self.soc_run("device-out", &id.clone(), move |c| c.call("DELETE", &format!("/me/devices/{}", id), None));
            }
            y += 30.0;
        }
        y += 6.0;
        let left = me["recovery_codes_left"].as_i64().unwrap_or(0);
        self.look.para(ui, x, y, w, &self.tf("socCodesLeft", &[&left.to_string()]), look::regular(11.5), if left <= 2 { c("#ffd166") } else { fade(c(look::FG), 0.7) });
        let bw = 130.0;
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - bw, r.bottom() - 48.0), vec2(bw, 31.0)), "soc-signout", &self.t("socSignOut"), true).clicked() {
            self.soc_sign_out(!self.social.fake);
        }
        // (The project's account page: devices, saves, export and deletion on the web; its own server only.)
        if let Some(page) = social::web_page(&self.social.url, "/account/") {
            let aw = (w - bw - 10.0).min(240.0);
            if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - bw - 10.0 - aw, r.bottom() - 48.0), vec2(aw, 31.0)), "soc-account-web", &self.t("socAccountWeb"), true).on_hover_text(&page).clicked() {
                self.soc_open_web(&page);
            }
        }
    }

    // ================= Profile =================

    fn soc_profile(&mut self, ui: &mut Ui, body: Rect) {
        let left = Rect::from_min_max(body.min, pos2(body.left() + 720.0, body.bottom()));
        let right = Rect::from_min_max(pos2(left.right() + 12.0, body.top()), body.max);
        self.soc_settings_card(ui, right, true);
        self.look.card(ui, left);
        let me = self.soc_me();
        let (x, w) = (left.left() + 22.0, left.width() - 44.0);
        let mut y = left.top() + 20.0;
        avatar(ui, pos2(x + 34.0, y + 34.0), 34.0, &js(&me, "avatar"), &js(&me, "name"));
        txt(ui, x + 84.0, y + 4.0, &js(&me, "name"), look::semicond_bold(26.0), Color32::WHITE);
        let crew = &me["active_crew"];
        let crew_t = if crew.is_object() { format!("  [{}] {}", js(crew, "tag"), js(crew, "name")) } else { String::new() };
        txt(ui, x + 84.0, y + 38.0, &format!("{} {}{}", self.t("socPlayerId"), js(&me, "id"), crew_t), look::regular(12.0), fade(c(look::FG), 0.75));
        // Level and XP.
        let level = me["level"].as_i64().unwrap_or(1);
        let xp = me["xp"].as_i64().unwrap_or(0);
        let lr = Rect::from_min_size(pos2(x + w - 220.0, y + 22.0), vec2(220.0, 8.0));
        let part = (xp % 1000) as f32 / 1000.0;
        self.look.bar(ui, lr, Some(part), &self.tf("socLevel", &[&level.to_string(), &xp.to_string()]));
        y += 84.0;
        // Stats.
        let st = &me["stats"];
        let hours = st["mp_play_seconds"].as_i64().unwrap_or(0) as f64 / 3600.0;
        let figures = [
            (self.t("socStatTime"), format!("{:.1} h", hours)),
            (self.t("socStatJoined"), js(st, "sessions_joined")),
            (self.t("socStatHosted"), js(st, "sessions_hosted")),
            (self.t("socStatDistance"), format!("{:.1} km", st["distance_m"].as_f64().unwrap_or(0.0) / 1000.0)),
            (self.t("socStatFriends"), js(st, "friends")),
        ];
        let fw = w / figures.len() as f32;
        for (i, (k, v)) in figures.iter().enumerate() {
            let fx = x + i as f32 * fw;
            txt(ui, fx, y, v, look::semicond_bold(20.0), Color32::WHITE);
            txt(ui, fx, y + 26.0, k, look::regular(11.0), fade(c(look::FG), 0.65));
        }
        y += 56.0;
        // The name and the picture.
        y += self.look.head(ui, x, y, &self.t("socNameAndPicture"));
        let fr = Rect::from_min_size(pos2(x, y + 2.0), vec2(220.0, 28.0));
        let mut n = std::mem::take(&mut self.social.new_name);
        self.look.field(ui, fr, "soc-newname", &mut n, "");
        self.social.new_name = n;
        let changed = self.social.new_name.trim() != js(&me, "name");
        if self.look.quiet(ui, Rect::from_min_size(pos2(fr.right() + 6.0, y + 1.0), vec2(110.0, 30.0)), "soc-rename", &self.t("socRename"), changed).clicked() {
            if self.soc_check(&[social::name_fault(&self.social.new_name)]) {
                let name = self.social.new_name.trim().to_string();
                self.soc_run("me-patch", "", move |c| c.call("PATCH", "/me", Some(json!({ "display_name": name }))));
            }
        }
        let until = js(&me, "name_changeable_at");
        if !until.is_empty() {
            txt(ui, fr.right() + 128.0, y + 8.0, &self.tf("socRenameFrom", &[&when(&until)]), look::regular(11.0), fade(c(look::FG), 0.6));
        }
        y += 40.0;
        let mine = js(&me, "avatar");
        let discord = me["logins"]["discord"].as_bool().unwrap_or(false);
        let count = self.social.data.get("meta").and_then(|m| m["avatar_presets"].as_u64()).unwrap_or(24).min(32) as usize;
        let per_row = ((w + 6.0) / 32.0).floor() as usize;
        for i in 0..count + discord as usize {
            let key = if i < count { format!("p:{}", i) } else { "discord".into() };
            let (col, row) = (i % per_row, i / per_row);
            let cr = Rect::from_min_size(pos2(x + col as f32 * 32.0, y + row as f32 * 32.0), vec2(28.0, 28.0));
            let resp = ui.interact(cr, ui.id().with(("soc-av", i)), egui::Sense::click()).on_hover_cursor(egui::CursorIcon::PointingHand);
            avatar(ui, cr.center(), 13.0, &key, &js(&me, "name"));
            if key == mine {
                ui.painter().circle_stroke(cr.center(), 15.0, egui::Stroke::new(2.0, c(look::PINK)));
            }
            if resp.clicked() && key != mine {
                self.soc_run("me-patch", "", move |c| c.call("PATCH", "/me", Some(json!({ "avatar": key }))));
            }
        }
        y += 32.0 * ((count + discord as usize + per_row - 1) / per_row) as f32 + 8.0;
        // Privacy.
        y += self.look.head(ui, x, y, &self.t("socPrivacy"));
        let pv = me["privacy"].clone();
        let rows: [(&str, &str, &[&str]); 4] = [
            ("profile", "socPrivProfile", &["everyone", "friends", "nobody"]),
            ("online", "socPrivOnline", &["friends", "nobody"]),
            ("friend_requests", "socPrivRequests", &["everyone", "nobody"]),
            ("invites", "socPrivInvites", &["friends", "nobody"]),
        ];
        let half = w / 2.0;
        for (i, (key, label, values)) in rows.iter().enumerate() {
            let (cx, cy) = (x + (i % 2) as f32 * half, y + (i / 2) as f32 * 52.0);
            txt(ui, cx, cy, &self.t(label), look::regular(11.5), fade(c(look::FG), 0.75));
            let now = js(&pv, key);
            let items: Vec<(String, bool)> = values.iter().map(|v| (self.t(&format!("socAud_{}", v)), now == *v)).collect();
            let (hit, _) = self.look.chips(ui, cx, cy + 17.0, half - 12.0, &format!("soc-pv-{}", key), &items, true);
            if let Some(k) = hit {
                let (k2, v2) = (key.to_string(), values[k].to_string());
                self.soc_run("me-patch", "", move |c| c.call("PATCH", "/me", Some(json!({ "privacy": { k2: v2 } }))));
            }
        }
        y += 108.0;
        for (i, (key, label)) in [("appear_offline", "socPrivOffline"), ("searchable", "socPrivSearchable")].iter().enumerate() {
            let on = pv[*key].as_bool().unwrap_or(*key == "searchable");
            let (resp, _) = self.look.switch(ui, x + i as f32 * half, y, half - 12.0, &format!("soc-pv-{}", key), &self.t(label), "", on, true);
            if resp.clicked() {
                let k2 = key.to_string();
                self.soc_run("me-patch", "", move |c| c.call("PATCH", "/me", Some(json!({ "privacy": { k2: !on } }))));
            }
        }
        y += 36.0;
        // Achievements: the story's as the game reported them, the sessions' from the server.
        y += self.look.head(ui, x, y, &self.t("socAchievements"));
        let ach = self.social.data.get("achievements").cloned().unwrap_or(Value::Null);
        let story = arr(&ach, "story");
        let mp = arr(&ach, "mp");
        let done = |l: &Vec<Value>| l.iter().filter(|e| e["percent"].as_f64().unwrap_or(0.0) >= 100.0).count();
        let line = self.tf("socAchLine", &[&done(&story).to_string(), &story.len().to_string(), &done(&mp).to_string(), &mp.len().to_string()]);
        self.look.para(ui, x, y + 2.0, w, &line, look::regular(12.0), fade(c(look::FG), 0.8));
        let _ = left.bottom();
    }

    // ================= Friends =================

    fn soc_friends(&mut self, ui: &mut Ui, body: Rect) {
        let left = Rect::from_min_max(body.min, pos2(body.left() + 400.0, body.bottom()));
        let right = Rect::from_min_max(pos2(left.right() + 12.0, body.top()), body.max);
        let fr = self.social.data.get("friends").cloned().unwrap_or(Value::Null);
        // Left: adding a friend, the requests.
        self.look.card(ui, left);
        let (x, w) = (left.left() + 20.0, left.width() - 40.0);
        let mut y = left.top() + 18.0;
        y += self.look.head(ui, x, y, &self.t("socAddFriend"));
        let f = Rect::from_min_size(pos2(x, y + 2.0), vec2(w - 96.0, 28.0));
        let mut t = std::mem::take(&mut self.social.add_friend);
        self.look.field(ui, f, "soc-addfriend", &mut t, &self.t("socAddFriendHint"));
        self.social.add_friend = t;
        if self.look.quiet(ui, Rect::from_min_size(pos2(f.right() + 6.0, y + 1.0), vec2(90.0, 30.0)), "soc-addfriend-go", &self.t("socSend"), !self.social.add_friend.trim().is_empty()).clicked() {
            let to = self.social.add_friend.trim().to_string();
            self.soc_run("friend-request", "", move |c| c.post("/friends/requests", json!({ "to": to })));
        }
        y += 46.0;
        let incoming = arr(&fr, "incoming");
        let outgoing = arr(&fr, "outgoing");
        y += self.look.head(ui, x, y, &self.tf("socIncoming", &[&incoming.len().to_string()]));
        for (i, q) in incoming.iter().take(6).enumerate() {
            let from = &q["from"];
            avatar(ui, pos2(x + 12.0, y + 14.0), 12.0, &js(from, "avatar"), &js(from, "name"));
            txt(ui, x + 32.0, y + 5.0, &cut(ui, &js(from, "name"), &look::semibold(12.5), w - 210.0), look::semibold(12.5), c(look::FG));
            let id = js(q, "id");
            let items = vec![(self.t("socAccept"), true), (self.t("socDecline"), true)];
            let (hit, _) = self.look.buttons(ui, x + w - 172.0, y, 172.0, &format!("soc-in-{}", i), &items);
            if let Some(k) = hit {
                let verb = if k == 0 { "accept" } else { "decline" };
                let path = format!("/friends/requests/{}/{}", id, verb);
                self.soc_run("friend-do", &id, move |c| c.post(&path, json!({})));
            }
            y += 36.0;
        }
        y += 8.0;
        y += self.look.head(ui, x, y, &self.tf("socOutgoing", &[&outgoing.len().to_string()]));
        for (i, q) in outgoing.iter().take(6).enumerate() {
            let to = &q["to"];
            avatar(ui, pos2(x + 12.0, y + 14.0), 12.0, &js(to, "avatar"), &js(to, "name"));
            txt(ui, x + 32.0, y + 5.0, &cut(ui, &js(to, "name"), &look::regular(12.5), w - 140.0), look::regular(12.5), fade(c(look::FG), 0.85));
            if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - 100.0, y), vec2(100.0, 28.0)), &format!("soc-out-{}", i), &self.t("socWithdraw"), true).clicked() {
                let id = js(q, "id");
                self.soc_run("friend-do", &id.clone(), move |c| c.call("DELETE", &format!("/friends/requests/{}", id), None));
            }
            y += 36.0;
        }
        // Right: the friends.
        self.look.card(ui, right);
        let (x, w) = (right.left() + 20.0, right.width() - 40.0);
        let friends = arr(&fr, "friends");
        self.look.head(ui, x, right.top() + 18.0, &self.tf("socFriendsHead", &[&friends.len().to_string()]));
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - 90.0, right.top() + 12.0), vec2(90.0, 28.0)), "soc-fr-reload", &self.t("socReload"), true).clicked() {
            self.soc_get("friends", "/friends");
        }
        let list = Rect::from_min_max(pos2(right.left() + 12.0, right.top() + 50.0), pos2(right.right() - 8.0, right.bottom() - 10.0));
        let hosting = self.social.play.mine.as_ref().map(|m| js(m, "session_id")).filter(|s| !s.is_empty());
        let mut act: Option<(String, Value)> = None;
        ui.scope_builder(egui::UiBuilder::new().max_rect(list), |ui| {
            egui::ScrollArea::vertical().id_salt("soc-friends").auto_shrink([false, false]).show(ui, |ui| {
                let width = ui.available_width() - 10.0;
                if friends.is_empty() {
                    let (rr, _) = ui.allocate_exact_size(vec2(width, 40.0), egui::Sense::hover());
                    txt(ui, rr.left() + 8.0, rr.top() + 8.0, &self.t("socNoFriends"), look::regular(12.0), fade(c(look::FG), 0.7));
                }
                for (i, f) in friends.iter().enumerate() {
                    let (rr, _) = ui.allocate_exact_size(vec2(width, 52.0), egui::Sense::hover());
                    let row = Rect::from_min_size(rr.min, vec2(width, 46.0));
                    self.look.row(ui, row, &format!("soc-fr-{}", i), false);
                    avatar(ui, pos2(row.left() + 24.0, row.center().y), 15.0, &js(f, "avatar"), &js(f, "name"));
                    txt(ui, row.left() + 48.0, row.top() + 6.0, &js(f, "name"), look::semibold(13.0), Color32::WHITE);
                    let (state, col) = self.soc_presence(&f["presence"]);
                    ui.painter().circle_filled(pos2(row.left() + 52.0, row.top() + 32.0), 4.0, col);
                    txt(ui, row.left() + 60.0, row.top() + 25.0, &cut(ui, &state, &look::regular(11.5), 300.0), look::regular(11.5), fade(c(look::FG), 0.75));
                    let mut items = Vec::new();
                    if hosting.is_some() {
                        items.push((self.t("socInvite"), "invite"));
                    }
                    items.push((self.t("socRemove"), "remove"));
                    items.push((self.t("socBlock"), "block"));
                    items.push((self.t("socReport"), "report"));
                    let mut bx = row.right() - 8.0;
                    for (label, verb) in items.iter().rev() {
                        let bw = self.look.quiet_width(ui, label);
                        bx -= bw;
                        if self.look.quiet(ui, Rect::from_min_size(pos2(bx, row.top() + 8.0), vec2(bw, 30.0)), &format!("soc-fr-{}-{}", i, verb), label, true).clicked() {
                            act = Some((verb.to_string(), f.clone()));
                        }
                        bx -= 6.0;
                    }
                }
            });
        });
        if let Some((verb, f)) = act {
            let id = js(&f, "id");
            match verb.as_str() {
                "invite" => {
                    if let Some(sid) = &hosting {
                        let path = format!("/sessions/{}/invite", sid);
                        let to = id.clone();
                        self.soc_run("session-invite", &js(&f, "name"), move |c| c.post(&path, json!({ "to": to })));
                    }
                }
                "remove" => self.soc_run("friend-do", &id.clone(), move |c| c.call("DELETE", &format!("/friends/{}", id), None)),
                "block" => self.soc_run("friend-do", &id.clone(), move |c| c.call("PUT", &format!("/blocks/{}", id), Some(json!({})))),
                _ => self.social.report = Some(Report { target: id, name: js(&f, "name"), context: "profile".into(), ..Default::default() }),
            }
        }
    }

    /// A presence in words, with its colour.
    pub fn soc_presence(&self, p: &Value) -> (String, Color32) {
        match p["state"].as_str().unwrap_or("offline") {
            "online" => (self.t("socOnline"), c("#5fd38d")),
            "away" => (self.t("socAway"), c("#ffd166")),
            "story" => (self.t("socInStory"), c("#8ab4fd")),
            "session" => {
                let s = &p["session"];
                (self.tf("socInSession", &[&js(s, "name"), &js(s, "players"), &js(s, "max")]), c(look::PINK))
            }
            _ => {
                let seen = js(p, "last_seen");
                (if seen.is_empty() { self.t("socOffline") } else { self.tf("socLastSeen", &[&when(&seen)]) }, c("#6d5a78"))
            }
        }
    }

    // ================= What opens over the window =================

    pub fn social_overlay(&self) -> bool {
        self.social.ask || self.social.report.is_some() || self.social_flow_overlay() || self.social_play_overlay()
    }
    pub fn social_card(&mut self, ui: &mut Ui, r: Rect) {
        if self.social.ask {
            self.soc_ask_card(ui, r);
        } else if self.social_flow_overlay() {
            self.social_flow_card(ui, r);
        } else if self.social_play_overlay() {
            self.social_play_card(ui, r);
        } else if self.social.report.is_some() {
            self.soc_report_card(ui, r);
        }
    }

    /// The question at the start: join Palmline Social?
    fn soc_ask_card(&mut self, ui: &mut Ui, r: Rect) {
        let card = Rect::from_center_size(r.center(), vec2(620.0, 206.0));
        ask_frame(ui, r, card);
        let x = card.left() + 26.0;
        txt(ui, x, card.top() + 22.0, &self.t("socAskTitle"), look::semibold(19.0), c(look::FG));
        self.look.para(ui, x, card.top() + 62.0, card.width() - 52.0, &self.t("socAskText"), look::regular(13.0), fade(c(look::FG), 0.88));
        let tick = Rect::from_min_size(pos2(x, card.bottom() - 50.0), vec2(250.0, 30.0));
        let (resp, _) = self.look.switch(ui, tick.left(), tick.top() + 2.0, 260.0, "soc-ask-never", &self.t("socAskNever"), "", self.social.ask_never, true);
        if resp.clicked() {
            self.social.ask_never = !self.social.ask_never;
        }
        let yes = self.t("socYes");
        let no = self.t("socNo");
        let wy = self.look.quiet_width(ui, &yes).max(96.0);
        let wn = self.look.quiet_width(ui, &no).max(96.0);
        let yr = Rect::from_min_size(pos2(card.right() - 26.0 - wy - wn - 8.0, card.bottom() - 54.0), vec2(wy, 34.0));
        let resp = ui.interact(yr, ui.id().with("soc-ask-yes"), egui::Sense::click());
        self.look.glow_rect(ui, yr, 9.0, if resp.hovered() { 0.88 } else { 1.0 });
        ui.painter().text(yr.center(), Align2::CENTER_CENTER, &yes, look::semibold(12.5), Color32::WHITE);
        if resp.clicked() {
            self.social.ask = false;
            self.soc_set_on(true);
            self.tab = Tab::Social;
            self.social.part = Part::Profile;
        }
        if self.look.quiet(ui, Rect::from_min_size(pos2(card.right() - 26.0 - wn, card.bottom() - 54.0), vec2(wn, 34.0)), "soc-ask-no", &no, true).clicked() {
            self.social.ask = false;
            if self.social.ask_never {
                self.cfg.social_on = Some(false);
                self.cfg.social_ask_never = true;
                self.save_cfg();
            }
        }
    }

    /// Reporting a player (a profile, a crew message, a crew, a session).
    fn soc_report_card(&mut self, ui: &mut Ui, r: Rect) {
        let Some(rep) = self.social.report.clone() else { return };
        let card = Rect::from_center_size(r.center(), vec2(640.0, 330.0));
        ask_frame(ui, r, card);
        let (x, w) = (card.left() + 26.0, card.width() - 52.0);
        txt(ui, x, card.top() + 22.0, &self.tf("socReportTitle", &[&rep.name]), look::semibold(18.0), c(look::FG));
        let mut y = card.top() + 60.0;
        y += self.look.para(ui, x, y, w, &self.t("socReportText"), look::regular(12.0), fade(c(look::FG), 0.8)) + 10.0;
        let items: Vec<(String, bool)> = REASONS.iter().map(|k| (self.t(&format!("socWhy_{}", k)), rep.reason == *k)).collect();
        let (hit, h) = self.look.chips(ui, x, y, w, "soc-rep-why", &items, true);
        if let (Some(k), Some(rp)) = (hit, self.social.report.as_mut()) {
            rp.reason = REASONS[k].to_string();
        }
        y += h + 6.0;
        let fr = Rect::from_min_size(pos2(x, y), vec2(w, 28.0));
        let mut n = self.social.report.as_mut().map(|rp| std::mem::take(&mut rp.note)).unwrap_or_default();
        self.look.field(ui, fr, "soc-rep-note", &mut n, &self.t("socReportNote"));
        if let Some(rp) = self.social.report.as_mut() {
            rp.note = n.chars().take(1000).collect();
        }
        let send = self.t("socReportSend");
        let ws = self.look.quiet_width(ui, &send).max(110.0);
        if self.look.quiet(ui, Rect::from_min_size(pos2(card.right() - 26.0 - ws, card.bottom() - 52.0), vec2(ws, 32.0)), "soc-rep-go", &send, !rep.reason.is_empty() && !self.soc_busy("report")).clicked() {
            let mut b = json!({ "target": rep.target, "context": rep.context, "reason": rep.reason, "note": rep.note });
            if !rep.crew.is_empty() {
                b["crew"] = json!(rep.crew);
            }
            if !rep.message.is_empty() {
                b["crew_message_id"] = json!(rep.message);
            }
            self.soc_run("report", "", move |c| c.post("/reports", b));
        }
        let cancel = self.t("socCancel");
        let wc = self.look.quiet_width(ui, &cancel).max(96.0);
        if self.look.quiet(ui, Rect::from_min_size(pos2(card.right() - 26.0 - ws - 8.0 - wc, card.bottom() - 52.0), vec2(wc, 32.0)), "soc-rep-no", &cancel, true).clicked() {
            self.social.report = None;
        }
    }
}
