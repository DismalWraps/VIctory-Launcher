// SOCIAL › Sessions and Crews: hosting a session, invites, joinable sessions, starting with the
// session's ticket (<KIN>_MP=hub, <KIN>_MP_TICKET for that one start), the direct way on a LAN or
// a VPN (<KIN>_MP=host / join:, with the warning about the IP address), crews with their
// emblem, members and chat.
// GPL-3.0-or-later.

use crate::app::App;
use crate::look::{self, c, fade};
use crate::social::{self, Build, Reply};
use crate::social_emblem::{self as emblem, Emblem, Layer, EmblemText};
use crate::social_ui::{arr, ask_frame, avatar, cut, js, txt, when, Report};
use eframe::egui::{self, pos2, vec2, Align2, Color32, Rect, Ui};
use serde_json::{json, Value};
use std::path::PathBuf;

pub const LOBBIES: [&str; 4] = ["public", "crew", "friends", "private"];
pub const JOIN_MODES: [&str; 3] = ["invite", "request", "open"];
pub const DIRECT_PORT: u16 = 27650;

/// The crew's look (name, tag, emblem) is locked by the server after the crew was made and after
/// each change: the time (seconds) it opens, while that is ahead of `now`.
pub fn look_locked_until(cr: &Value, now: i64) -> Option<i64> {
    cr["look_editable_at"].as_str().and_then(social::parse_time).filter(|t| *t > now)
}

/// The emblem being edited: of which crew ('' a new one), and the layer chosen.
#[derive(Clone, Debug)]
pub struct EmblemEdit {
    pub crew: String,
    pub e: Emblem,
    pub layer: usize,
}

pub struct PlayView {
    pub crew_sel: Option<String>,
    /// The session this player hosts (GET /sessions/{id}), fetched anew where asked.
    pub mine: Option<Value>,
    pub mine_refresh: bool,
    /// The game running now was started with a session's ticket.
    pub hub_running: bool,
    pub host_name: String,
    pub lobby: usize,
    pub max: u32,
    pub mods: bool,
    pub invite_to: usize,
    /// Switches for the next start only (a session's ticket, the direct way).
    pub mp_env: Vec<(String, String)>,
    pub mp_hub: bool,
    /// The game runs: close it and join? (the switches, the session's name)
    pub close_ask: Option<(Vec<(String, String)>, String)>,
    /// Started once the game has ended.
    pub join_after: Option<Vec<(String, String)>>,
    pub d_host: bool,
    pub d_addr: String,
    pub d_port: String,
    pub d_password: String,
    pub d_name: String,
    pub d_understood: bool,
    pub new_crew: bool,
    pub c_name: String,
    pub c_tag: String,
    pub c_motto: String,
    pub c_mode: usize,
    pub c_emblem: Option<Emblem>,
    pub chat: String,
    pub edit: Option<EmblemEdit>,
    pub build: Option<Build>,
    pub crew_invite_to: usize,
}
impl Default for PlayView {
    fn default() -> Self {
        PlayView {
            crew_sel: None,
            mine: None,
            mine_refresh: false,
            hub_running: false,
            host_name: String::new(),
            lobby: 2,
            max: 8,
            mods: false,
            invite_to: 0,
            mp_env: Vec::new(),
            mp_hub: false,
            close_ask: None,
            join_after: None,
            d_host: false,
            d_addr: String::new(),
            d_port: String::new(),
            d_password: String::new(),
            d_name: String::new(),
            d_understood: false,
            new_crew: false,
            c_name: String::new(),
            c_tag: String::new(),
            c_motto: String::new(),
            c_mode: 0,
            c_emblem: None,
            chat: String::new(),
            edit: None,
            build: None,
            crew_invite_to: 0,
        }
    }
}

/// A host or address as typed for the direct way: letters, digits, '.', '-', ':' and brackets.
pub fn addr_ok(a: &str) -> bool {
    !a.is_empty() && a.len() <= 253 && a.chars().all(|ch| ch.is_ascii_alphanumeric() || ".-:[]".contains(ch))
}
/// The direct way's switches: host or join, port, password, name ('' fault key: none).
pub fn direct_env(kin: &str, host: bool, addr: &str, port: &str, password: &str, name: &str) -> Result<Vec<(String, String)>, &'static str> {
    let port = port.trim();
    let p = if port.is_empty() { None } else { Some(port.parse::<u16>().ok().filter(|p| *p > 0).ok_or("socDirectBadPort")?) };
    let mut v = Vec::new();
    if host {
        v.push((format!("{}_MP", kin), match p { Some(p) if p != DIRECT_PORT => format!("host:{}", p), _ => "host".into() }));
    } else {
        let a = addr.trim();
        if !addr_ok(a) {
            return Err("socDirectBadAddr");
        }
        let a = if a.contains(':') && !a.starts_with('[') { format!("[{}]", a) } else { a.to_string() };
        v.push((format!("{}_MP", kin), match p { Some(p) => format!("join:{}:{}", a, p), None => format!("join:{}", a) }));
    }
    if !password.trim().is_empty() {
        v.push((format!("{}_MP_PASSWORD", kin), password.trim().to_string()));
    }
    if !name.trim().is_empty() {
        v.push((format!("{}_MP_NAME", kin), name.trim().chars().take(32).collect()));
    }
    Ok(v)
}

impl App {
    pub(crate) fn soc_kin(&self) -> String {
        self.prog.as_ref().map(|p| p.kin.clone()).filter(|k| !k.is_empty()).unwrap_or_else(|| "PALMLINE".into())
    }
    /// The game's program, as the session server compares builds.
    pub fn soc_game_exe(&self) -> Option<PathBuf> {
        let p = PathBuf::from(self.cfg.exe.trim());
        if p.is_file() {
            return Some(p);
        }
        if !p.is_dir() {
            return None;
        }
        let named = crate::gamefolder::read_config(&p).map(|c| c.executables).unwrap_or_default();
        named.iter().map(|n| p.join(n)).chain(std::iter::once(p.join("game_scarlett_master.exe"))).find(|f| f.is_file())
    }
    /// What this PC's build is (the game's program hashed beside the window).
    pub fn soc_build(&mut self) {
        if self.soc_busy("build") || self.social.fake {
            return;
        }
        let exe = self.soc_game_exe();
        let version: String = self.package().and_then(|d| crate::update::package_version(&d)).unwrap_or_else(|| "0.0.0".into()).chars().take(32).collect();
        let protocol = self.social.data.get("meta").and_then(|m| m["min_protocol"].as_u64()).unwrap_or(0);
        let tx = self.social.tx.clone();
        self.social.busy.insert("build".into());
        std::thread::spawn(move || {
            let gb = exe.and_then(|e| social::game_build(&e)).unwrap_or_default();
            let b = json!({ "palmline_version": version, "protocol_version": protocol, "game_build": gb });
            let _ = tx.send(Reply { what: "build".into(), ctx: String::new(), result: Ok(b) });
        });
    }
    fn soc_build_json(&self) -> Value {
        self.social.play.build.as_ref().map(|b| b.json()).unwrap_or_else(|| Build { palmline_version: "0.0.0".into(), ..Default::default() }.json())
    }
    /// The sessions this player may join (with whether the build fits).
    pub fn soc_joinable(&mut self) {
        if !self.soc_signed_in() || self.social.fake {
            return;
        }
        match self.social.play.build.clone() {
            None => self.soc_build(),
            Some(b) if !b.game_build.is_empty() => self.soc_get("joinable", &format!("/sessions/joinable?game_build={}&protocol_version={}", b.game_build, b.protocol)),
            Some(_) => self.soc_get("joinable", "/sessions/joinable"),
        }
    }
    pub fn soc_crew_reload(&mut self) {
        if let Some(id) = self.social.play.crew_sel.clone() {
            self.soc_get("crew", &format!("/crews/{}", id));
        }
    }
    pub fn soc_chat_reload(&mut self) {
        if let Some(id) = self.social.play.crew_sel.clone() {
            self.soc_get("messages", &format!("/crews/{}/messages?limit=50", id));
        }
    }

    /// A session's ticket: the game started with it (once the running one is closed, if asked).
    fn soc_start_hub(&mut self, bundle: &str, name: &str) {
        if bundle.is_empty() {
            return self.soc_note(self.t("socNoTicket"), true);
        }
        let kin = self.soc_kin();
        let env = vec![(format!("{}_MP", kin), "hub".to_string()), (format!("{}_MP_TICKET", kin), bundle.to_string())];
        self.soc_start_with(env, name, true);
    }
    pub(crate) fn soc_start_with(&mut self, env: Vec<(String, String)>, name: &str, hub: bool) {
        if self.session.is_some() {
            self.social.play.close_ask = Some((env, name.to_string()));
            self.social.play.mp_hub = hub;
            return;
        }
        self.social.play.mp_env = env;
        self.social.play.mp_hub = hub;
        self.say(&self.tf("socStarting", &[name]));
        self.start_title();
    }
    /// The switches for the next start only (own_settings), and the channel of the game's
    /// overlay (for every start while Social is on and a player signed in).
    pub fn soc_start_env(&self) -> Vec<(String, String)> {
        if !crate::social_ui::social_shown() {
            return Vec::new();
        }
        let mut env = self.social.play.mp_env.clone();
        env.extend(self.soc_channel_env());
        env
    }
    /// The start went: the switches were for it alone.
    pub fn soc_started(&mut self) {
        self.social.play.hub_running = self.social.play.mp_hub && !self.social.play.mp_env.is_empty();
        self.social.play.mp_env.clear();
        self.social.play.mp_hub = false;
        // (Where the new game is, it tells the channel itself.)
        self.social.chan.game_state = None;
    }

    pub fn social_play_step(&mut self) {
        if self.session.is_none() {
            if let Some(env) = self.social.play.join_after.take() {
                self.social.play.mp_env = env;
                self.start_title();
            }
        }
        if self.social.play.mine_refresh {
            self.social.play.mine_refresh = false;
            if let Some(id) = self.social.play.mine.as_ref().map(|m| js(m, "session_id")).filter(|s| !s.is_empty()) {
                self.soc_get("session-mine", &format!("/sessions/{}", id));
            }
        }
    }

    pub fn social_play_reply(&mut self, r: &Reply) -> bool {
        let ok = r.result.as_ref().ok().cloned();
        match (r.what.as_str(), ok) {
            ("build", Some(v)) => {
                self.social.play.build = Some(Build { palmline_version: js(&v, "palmline_version"), protocol: v["protocol_version"].as_u64().unwrap_or(0), game_build: js(&v, "game_build") });
                self.soc_joinable();
            }
            ("joinable", Some(v)) => {
                self.social.data.insert("joinable".into(), v);
            }
            ("session-create", Some(v)) => {
                let name = self.social.play.host_name.trim().to_string();
                self.social.play.mine = Some(json!({ "session_id": js(&v, "session_id"), "name": name, "lobby": js(&v, "lobby"), "state": "open", "members": [] }));
                self.social.play.mine_refresh = true;
                let b = js(&v, "bundle");
                self.soc_start_hub(&b, &name);
            }
            ("session-mine", Some(v)) => {
                if js(&v, "state") == "ended" {
                    self.social.play.mine = None;
                } else {
                    self.social.play.mine = Some(v);
                }
            }
            ("session-end", Some(_)) => {
                self.social.play.mine = None;
                self.soc_note(self.t("socSessionEnded"), false);
            }
            ("session-join" | "invite-accept", Some(v)) => {
                let b = js(&v, "bundle");
                self.soc_get("invites", "/invites");
                self.soc_start_hub(&b, &r.ctx);
            }
            ("invite-decline", Some(_)) => self.soc_get("invites", "/invites"),
            ("session-invite", Some(_)) => {
                self.soc_note(self.tf("socInvited", &[&r.ctx]), false);
                self.social.play.mine_refresh = true;
            }
            ("session-kick", Some(_)) => self.social.play.mine_refresh = true,
            ("crew", Some(v)) => {
                self.social.data.insert("crew".into(), v);
            }
            ("messages", Some(v)) => {
                self.social.data.insert("messages".into(), v);
            }
            ("crew-create", Some(v)) => {
                self.social.play.new_crew = false;
                self.social.play.c_emblem = None;
                self.social.play.crew_sel = Some(js(&v, "id"));
                self.soc_get("crews", "/me/crews");
                self.soc_crew_reload();
                self.soc_chat_reload();
                self.soc_note(self.t("socCrewMade"), false);
            }
            ("crew-do", Some(_)) => {
                self.soc_get("crews", "/me/crews");
                self.soc_get("me", "/me");
                self.soc_crew_reload();
                self.soc_note(self.t("socDone"), false);
            }
            ("crew-left", Some(_)) => {
                self.social.play.crew_sel = None;
                self.social.data.remove("crew");
                self.social.data.remove("messages");
                self.soc_get("crews", "/me/crews");
                self.soc_get("me", "/me");
            }
            ("crew-emblem", Some(_)) => {
                self.social.play.edit = None;
                self.soc_get("crews", "/me/crews");
                self.soc_crew_reload();
            }
            // (Locked meanwhile: the line with the time instead of the editor.)
            ("crew-emblem", None) if r.result.as_ref().err().is_some_and(|e| e.code() == "crew_look_locked") => {
                if let Err(e) = &r.result {
                    self.soc_err(e);
                }
                self.social.play.edit = None;
                self.soc_crew_reload();
            }
            ("chat-sent", Some(_)) => {
                self.social.play.chat.clear();
                self.soc_chat_reload();
            }
            ("chat-delete", Some(_)) => self.soc_chat_reload(),
            ("session-mine", None) => {
                // (The session is gone: nothing more to show of it.)
                self.social.play.mine = None;
            }
            _ => return false,
        }
        true
    }

    // ================= Sessions =================

    pub fn soc_sessions(&mut self, ui: &mut Ui, body: Rect, signed: bool) {
        let left = Rect::from_min_max(body.min, pos2(body.left() + 560.0, body.bottom()));
        let right = Rect::from_min_max(pos2(left.right() + 12.0, body.top()), body.max);
        if signed {
            let host = Rect::from_min_max(left.min, pos2(left.right(), left.top() + 268.0));
            let direct = Rect::from_min_max(pos2(left.left(), host.bottom() + 12.0), left.max);
            self.soc_host_card(ui, host);
            self.soc_direct_card(ui, direct);
            self.soc_join_card(ui, right);
        } else {
            self.soc_direct_card(ui, left);
            self.look.card(ui, right);
            let (x, w) = (right.left() + 20.0, right.width() - 40.0);
            let y = right.top() + 18.0 + self.look.head(ui, right.left() + 20.0, right.top() + 18.0, &self.t("socHubHead"));
            let key = if self.cfg.social_on == Some(true) { "socHubSignIn" } else { "socHubOff" };
            self.look.para(ui, x, y + 4.0, w, &self.t(key), look::regular(12.5), fade(c(look::FG), 0.85));
        }
    }

    fn soc_host_card(&mut self, ui: &mut Ui, r: Rect) {
        self.look.card(ui, r);
        let (x, w) = (r.left() + 20.0, r.width() - 40.0);
        let mut y = r.top() + 18.0;
        if let Some(m) = self.social.play.mine.clone() {
            return self.soc_mine_card(ui, r, &m);
        }
        y += self.look.head(ui, x, y, &self.t("socHostHead"));
        let fr = Rect::from_min_size(pos2(x, y + 2.0), vec2(w, 28.0));
        let mut n = std::mem::take(&mut self.social.play.host_name);
        self.look.field(ui, fr, "soc-host-name", &mut n, &self.t("socHostNameHint"));
        self.social.play.host_name = n.chars().take(40).collect();
        y += 40.0;
        txt(ui, x, y, &self.t("socLobby"), look::regular(11.5), fade(c(look::FG), 0.75));
        let items: Vec<(String, bool)> = LOBBIES.iter().enumerate().map(|(i, l)| (self.t(&format!("socLobby_{}", l)), self.social.play.lobby == i)).collect();
        let (hit, _) = self.look.chips(ui, x + 110.0, y - 4.0, w - 110.0, "soc-lobby", &items, true);
        if let Some(k) = hit {
            self.social.play.lobby = k;
            if k == 0 {
                self.social.play.mods = false;
            }
        }
        y += 32.0;
        txt(ui, x, y, &self.t("socMaxPlayers"), look::regular(11.5), fade(c(look::FG), 0.75));
        let sizes = [2u32, 4, 6, 8, 12, 16];
        let items: Vec<(String, bool)> = sizes.iter().map(|s| (s.to_string(), self.social.play.max == *s)).collect();
        let (hit, _) = self.look.chips(ui, x + 110.0, y - 4.0, w - 110.0, "soc-max", &items, true);
        if let Some(k) = hit {
            self.social.play.max = sizes[k];
        }
        y += 34.0;
        let public = self.social.play.lobby == 0;
        let (resp, h) = self.look.switch(ui, x, y, w, "soc-mods", &self.t("socModsAllowed"), &self.t(if public { "socModsPublic" } else { "socModsTag" }), self.social.play.mods && !public, !public);
        if resp.clicked() && !public {
            self.social.play.mods = !self.social.play.mods;
        }
        y += h + 4.0;
        let ok = (3..=40).contains(&self.social.play.host_name.trim().chars().count());
        let busy = self.soc_busy("session-create") || self.soc_busy("build");
        let ready = self.prog.is_some() && self.game_dir().is_some();
        if self.look.go(ui, Rect::from_min_size(pos2(x, y.min(r.bottom() - 58.0)), vec2(220.0, 42.0)), "soc-host-go", &self.t("socHostGo"), ok && !busy && ready).clicked() {
            let mut b = self.soc_build_json();
            b["name"] = json!(self.social.play.host_name.trim());
            b["lobby"] = json!(LOBBIES[self.social.play.lobby]);
            b["max_players"] = json!(self.social.play.max);
            b["mods_allowed"] = json!(self.social.play.mods && !public);
            self.soc_run("session-create", "", move |c| c.post("/sessions", b));
        }
        if !ready {
            txt(ui, x + 236.0, y.min(r.bottom() - 58.0) + 13.0, &self.t("socNeedGame"), look::regular(11.5), c("#ffd166"));
        }
    }

    /// The session this player hosts: its players, inviting, ending it.
    fn soc_mine_card(&mut self, ui: &mut Ui, r: Rect, m: &Value) {
        let (x, w) = (r.left() + 20.0, r.width() - 40.0);
        let mut y = r.top() + 18.0;
        let sid = js(m, "session_id");
        y += self.look.head(ui, x, y, &self.tf("socMineHead", &[&js(m, "name")]));
        let members = arr(m, "members");
        txt(ui, x, y, &self.tf("socMineLine", &[&self.t(&format!("socLobby_{}", js(m, "lobby"))), &js(m, "state"), &members.len().to_string(), &js(m, "max_players")]), look::regular(12.0), fade(c(look::FG), 0.8));
        y += 24.0;
        let me_id = js(&self.soc_me(), "id");
        for (i, p) in members.iter().take(4).enumerate() {
            avatar(ui, pos2(x + 11.0, y + 12.0), 11.0, &js(p, "avatar"), &js(p, "name"));
            txt(ui, x + 30.0, y + 4.0, &js(p, "name"), look::regular(12.5), c(look::FG));
            if js(p, "id") != me_id && self.look.quiet(ui, Rect::from_min_size(pos2(x + w - 80.0, y), vec2(80.0, 26.0)), &format!("soc-kick-{}", i), &self.t("socKick"), true).clicked() {
                let (path, acc) = (format!("/sessions/{}/kick", sid), js(p, "id"));
                self.soc_run("session-kick", "", move |c| c.post(&path, json!({ "account": acc })));
            }
            y += 30.0;
        }
        // Inviting a friend.
        let friends = arr(self.social.data.get("friends").unwrap_or(&Value::Null), "friends");
        let by = r.bottom() - 58.0;
        if !friends.is_empty() {
            let pick = self.social.play.invite_to.min(friends.len() - 1);
            let items: Vec<(String, bool)> = friends.iter().enumerate().map(|(i, f)| (js(f, "name"), i == pick)).collect();
            let (hit, _) = self.look.dropdown(ui, x, by - 38.0, 220.0, "soc-inv-pick", &items, true);
            if let Some(k) = hit {
                self.social.play.invite_to = k;
            }
            if self.look.quiet(ui, Rect::from_min_size(pos2(x + 228.0, by - 39.0), vec2(100.0, 28.0)), "soc-inv-go", &self.t("socInvite"), true).clicked() {
                let f = friends[pick].clone();
                let (path, to) = (format!("/sessions/{}/invite", sid), js(&f, "id"));
                self.soc_run("session-invite", &js(&f, "name"), move |c| c.post(&path, json!({ "to": to })));
            }
        }
        let items = vec![(self.t("socReload"), true), (self.t("socEndSession"), true)];
        let (hit, _) = self.look.buttons(ui, x, by, w, "soc-mine", &items);
        match hit {
            Some(0) => self.social.play.mine_refresh = true,
            Some(1) => self.soc_run("session-end", "", move |c| c.call("DELETE", &format!("/sessions/{}", sid), None)),
            _ => {}
        }
    }

    /// The invites and the sessions this player may join.
    fn soc_join_card(&mut self, ui: &mut Ui, r: Rect) {
        self.look.card(ui, r);
        let (x, w) = (r.left() + 20.0, r.width() - 40.0);
        let mut y = r.top() + 18.0;
        let invites = arr(self.social.data.get("invites").unwrap_or(&Value::Null), "invites");
        let joinable = arr(self.social.data.get("joinable").unwrap_or(&Value::Null), "sessions");
        self.look.head(ui, x, y, &self.tf("socInvitesHead", &[&invites.len().to_string()]));
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - 90.0, y - 6.0), vec2(90.0, 28.0)), "soc-join-reload", &self.t("socReload"), true).clicked() {
            self.soc_get("invites", "/invites");
            self.soc_joinable();
        }
        y += 30.0;
        let ready = self.prog.is_some() && self.game_dir().is_some();
        let mut act: Option<(&str, Value)> = None;
        for (i, inv) in invites.iter().take(4).enumerate() {
            let s = &inv["session"];
            let row = Rect::from_min_size(pos2(x - 6.0, y), vec2(w + 12.0, 50.0));
            self.look.row(ui, row, &format!("soc-inv-{}", i), false);
            avatar(ui, pos2(row.left() + 22.0, row.center().y), 14.0, &js(&inv["from"], "avatar"), &js(&inv["from"], "name"));
            txt(ui, row.left() + 44.0, row.top() + 7.0, &cut(ui, &self.tf("socInviteFrom", &[&js(&inv["from"], "name"), &js(s, "name")]), &look::semibold(12.5), w - 230.0), look::semibold(12.5), Color32::WHITE);
            txt(ui, row.left() + 44.0, row.top() + 27.0, &self.tf("socSessionLine", &[&js(s, "players"), &js(s, "max"), &self.t(&format!("socLobby_{}", js(s, "lobby")))]), look::regular(11.0), fade(c(look::FG), 0.7));
            let items = vec![(self.t("socJoin"), ready), (self.t("socDecline"), true)];
            let (hit, _) = self.look.buttons(ui, row.right() - 170.0, row.top() + 9.0, 170.0, &format!("soc-inv-b-{}", i), &items);
            match hit {
                Some(0) => act = Some(("invite-accept", inv.clone())),
                Some(1) => act = Some(("invite-decline", inv.clone())),
                _ => {}
            }
            y += 56.0;
        }
        if invites.is_empty() {
            txt(ui, x, y, &self.t("socNoInvites"), look::regular(12.0), fade(c(look::FG), 0.65));
            y += 26.0;
        }
        y += 10.0;
        y += self.look.head(ui, x, y, &self.tf("socJoinableHead", &[&joinable.len().to_string()]));
        for (i, s) in joinable.iter().enumerate() {
            if y + 50.0 > r.bottom() - 10.0 {
                break;
            }
            let row = Rect::from_min_size(pos2(x - 6.0, y), vec2(w + 12.0, 50.0));
            self.look.row(ui, row, &format!("soc-jn-{}", i), false);
            let host = &s["host"];
            avatar(ui, pos2(row.left() + 22.0, row.center().y), 14.0, &js(host, "avatar"), &js(host, "name"));
            txt(ui, row.left() + 44.0, row.top() + 7.0, &cut(ui, &format!("{} · {}", js(s, "name"), js(host, "name")), &look::semibold(12.5), w - 200.0), look::semibold(12.5), Color32::WHITE);
            let fits = s["build_ok"].as_bool();
            let (fit_t, fit_c) = match fits {
                Some(true) => (self.t("socBuildOk"), c("#5fd38d")),
                Some(false) => (self.t("socBuildOther"), c("#ffd166")),
                None => (String::new(), Color32::TRANSPARENT),
            };
            let line = format!("{} · {}", self.tf("socSessionLine", &[&js(s, "players"), &js(s, "max"), &self.t(&format!("socLobby_{}", js(s, "lobby")))]), self.t(&format!("socVia_{}", js(s, "via"))));
            let lr = txt(ui, row.left() + 44.0, row.top() + 27.0, &line, look::regular(11.0), fade(c(look::FG), 0.7));
            txt(ui, lr.right() + 8.0, row.top() + 27.0, &fit_t, look::regular(11.0), fit_c);
            if self.look.quiet(ui, Rect::from_min_size(pos2(row.right() - 90.0, row.top() + 10.0), vec2(80.0, 30.0)), &format!("soc-jn-go-{}", i), &self.t("socJoin"), ready && fits != Some(false)).clicked() {
                act = Some(("session-join", s.clone()));
            }
            y += 56.0;
        }
        if joinable.is_empty() {
            txt(ui, x, y + 4.0, &self.t("socNoJoinable"), look::regular(12.0), fade(c(look::FG), 0.65));
        }
        if let Some((what, v)) = act {
            let b = self.soc_build_json();
            match what {
                "invite-accept" => {
                    let (id, name) = (js(&v, "id"), js(&v["session"], "name"));
                    self.soc_run("invite-accept", &name, move |c| c.post(&format!("/invites/{}/accept", id), b));
                }
                "invite-decline" => {
                    let id = js(&v, "id");
                    self.soc_run("invite-decline", "", move |c| c.post(&format!("/invites/{}/decline", id), json!({})));
                }
                _ => {
                    let (id, name) = (js(&v, "id"), js(&v, "name"));
                    self.soc_run("session-join", &name, move |c| c.post(&format!("/sessions/{}/join", id), b));
                }
            }
        }
    }

    /// The direct way (a LAN, a VPN): no server, the IP address seen by everyone.
    fn soc_direct_card(&mut self, ui: &mut Ui, r: Rect) {
        self.look.card(ui, r);
        let (x, w) = (r.left() + 20.0, r.width() - 40.0);
        let mut y = r.top() + 18.0;
        y += self.look.head(ui, x, y, &self.t("socDirectHead"));
        let items = vec![(self.t("socDirectJoin"), !self.social.play.d_host), (self.t("socDirectHost"), self.social.play.d_host)];
        let (hit, h) = self.look.chips(ui, x, y, w, "soc-d-mode", &items, true);
        if let Some(k) = hit {
            self.social.play.d_host = k == 1;
        }
        y += h + 2.0;
        let half = (w - 12.0) / 2.0;
        let pv = &mut self.social.play;
        let mut fields: Vec<(&str, String, String, f32, f32)> = Vec::new();
        if !pv.d_host {
            fields.push(("soc-d-addr", std::mem::take(&mut pv.d_addr), "socDirectAddr".into(), x, half));
        }
        fields.push(("soc-d-port", std::mem::take(&mut pv.d_port), "socDirectPort".into(), if pv.d_host { x } else { x + half + 12.0 }, half));
        fields.push(("soc-d-pw", std::mem::take(&mut pv.d_password), "socDirectPassword".into(), x, half));
        fields.push(("soc-d-name", std::mem::take(&mut pv.d_name), "socDirectName".into(), x + half + 12.0, half));
        let mut row_y = y;
        let mut out = Vec::new();
        for (i, (id, mut text, key, fx, fw)) in fields.into_iter().enumerate() {
            if i > 0 && fx == x {
                row_y += 50.0;
            }
            txt(ui, fx, row_y, &self.t(&key), look::regular(11.5), fade(c(look::FG), 0.75));
            let hint = if id == "soc-d-port" { DIRECT_PORT.to_string() } else { String::new() };
            self.look.field(ui, Rect::from_min_size(pos2(fx, row_y + 17.0), vec2(fw, 27.0)), id, &mut text, &hint);
            out.push((id, text));
        }
        for (id, text) in out {
            let pv = &mut self.social.play;
            match id {
                "soc-d-addr" => pv.d_addr = text,
                "soc-d-port" => pv.d_port = text,
                "soc-d-pw" => pv.d_password = text,
                _ => pv.d_name = text,
            }
        }
        y = row_y + 54.0;
        // The warning, and "I understand" before the start.
        let warn = self.t("socDirectWarn");
        let wh = ui.painter().layout(warn.clone(), look::regular(12.0), Color32::WHITE, w - 24.0).size().y;
        let wr = Rect::from_min_size(pos2(x, y), vec2(w, wh + 16.0));
        ui.painter().rect_filled(wr, egui::CornerRadius::same(8), c("#33ffd166"));
        ui.painter().rect_stroke(wr, egui::CornerRadius::same(8), egui::Stroke::new(1.0, c("#ffd166")), egui::StrokeKind::Inside);
        self.look.para(ui, x + 12.0, y + 8.0, w - 24.0, &warn, look::regular(12.0), c("#ffe6a8"));
        y += wr.height() + 10.0;
        let (resp, h) = self.look.switch(ui, x, y, w, "soc-d-ok", &self.t("socUnderstand"), "", self.social.play.d_understood, true);
        if resp.clicked() {
            self.social.play.d_understood = !self.social.play.d_understood;
        }
        y += h;
        let ready = self.prog.is_some() && self.game_dir().is_some();
        let label = if self.social.play.d_host { self.t("socDirectHostGo") } else { self.t("socDirectJoinGo") };
        if self.look.go(ui, Rect::from_min_size(pos2(x, y.min(r.bottom() - 56.0)), vec2(220.0, 42.0)), "soc-d-go", &label, self.social.play.d_understood && ready).clicked() {
            let p = &self.social.play;
            match direct_env(&self.soc_kin(), p.d_host, &p.d_addr, &p.d_port, &p.d_password, &p.d_name) {
                Ok(env) => {
                    let name = self.t("socDirectHead");
                    self.soc_start_with(env, &name, false);
                }
                Err(k) => self.soc_note(self.t(k), true),
            }
        }
    }

    // ================= Crews =================

    pub fn soc_crews(&mut self, ui: &mut Ui, body: Rect) {
        let left = Rect::from_min_max(body.min, pos2(body.left() + 330.0, body.bottom()));
        let mid = Rect::from_min_max(pos2(left.right() + 10.0, body.top()), pos2(left.right() + 410.0, body.bottom()));
        let right = Rect::from_min_max(pos2(mid.right() + 10.0, body.top()), body.max);
        let mc = self.social.data.get("crews").cloned().unwrap_or(Value::Null);
        let crews = arr(&mc, "crews");
        if self.social.play.crew_sel.is_none() {
            if let Some(f) = crews.first() {
                self.social.play.crew_sel = Some(js(f, "id"));
                self.soc_crew_reload();
                self.soc_chat_reload();
            }
        }
        // Left: my crews, invites, a new crew.
        self.look.card(ui, left);
        let (x, w) = (left.left() + 18.0, left.width() - 36.0);
        let mut y = left.top() + 18.0;
        self.look.head(ui, x, y, &self.tf("socMyCrews", &[&crews.len().to_string()]));
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - 96.0, y - 6.0), vec2(96.0, 28.0)), "soc-crew-new", &self.t("socNewCrew"), !self.social.play.new_crew).clicked() {
            self.social.play.new_crew = true;
        }
        y += 30.0;
        for (i, cr) in crews.iter().enumerate() {
            let id = js(cr, "id");
            let row = Rect::from_min_size(pos2(x - 6.0, y), vec2(w + 12.0, 52.0));
            let chosen = self.social.play.crew_sel.as_deref() == Some(id.as_str());
            if self.look.row(ui, row, &format!("soc-crew-{}", i), chosen).clicked() {
                self.social.play.crew_sel = Some(id.clone());
                self.social.play.new_crew = false;
                self.social.data.remove("crew");
                self.social.data.remove("messages");
                self.soc_crew_reload();
                self.soc_chat_reload();
            }
            let e = Emblem::from_json(&cr["emblem"]).unwrap_or_else(|| Emblem::default_for(&js(cr, "tag")));
            emblem::draw(ui.painter(), Rect::from_center_size(pos2(row.left() + 26.0, row.center().y), vec2(40.0, 40.0)), &e);
            txt(ui, row.left() + 54.0, row.top() + 8.0, &cut(ui, &format!("{} [{}]", js(cr, "name"), js(cr, "tag")), &look::semibold(12.5), w - 70.0), look::semibold(12.5), Color32::WHITE);
            let active = if cr["active"].as_bool().unwrap_or(false) { format!(" · {}", self.t("socActive")) } else { String::new() };
            txt(ui, row.left() + 54.0, row.top() + 28.0, &format!("{} · {}{}", self.t(&format!("socRole_{}", js(cr, "my_role"))), self.tf("socMembers", &[&js(cr, "member_count")]), active), look::regular(11.0), fade(c(look::FG), 0.7));
            y += 58.0;
        }
        let invites: Vec<Value> = arr(&mc, "invites");
        if !invites.is_empty() {
            y += 6.0;
            y += self.look.head(ui, x, y, &self.t("socCrewInvites"));
            for (i, inv) in invites.iter().take(4).enumerate() {
                txt(ui, x, y + 4.0, &cut(ui, &format!("[{}] {} · {}", js(&inv["crew"], "tag"), js(&inv["crew"], "name"), js(&inv["by"], "name")), &look::regular(12.0), w - 150.0), look::regular(12.0), c(look::FG));
                let items = vec![(self.t("socAccept"), true), (self.t("socDecline"), true)];
                let (hit, _) = self.look.buttons(ui, x + w - 146.0, y - 2.0, 146.0, &format!("soc-ci-{}", i), &items);
                if let Some(k) = hit {
                    let path = format!("/crews/invites/{}/{}", js(inv, "id"), if k == 0 { "accept" } else { "decline" });
                    self.soc_run("crew-do", "", move |c| c.post(&path, json!({})));
                }
                y += 34.0;
            }
        }
        let requests = arr(&mc, "requests");
        if !requests.is_empty() {
            y += 6.0;
            y += self.look.head(ui, x, y, &self.t("socCrewRequests"));
            for (i, q) in requests.iter().take(4).enumerate() {
                txt(ui, x, y + 4.0, &cut(ui, &format!("{} → [{}]", js(&q["by"], "name"), js(&q["crew"], "tag")), &look::regular(12.0), w - 150.0), look::regular(12.0), c(look::FG));
                let items = vec![(self.t("socAccept"), true), (self.t("socDecline"), true)];
                let (hit, _) = self.look.buttons(ui, x + w - 146.0, y - 2.0, 146.0, &format!("soc-cq-{}", i), &items);
                if let Some(k) = hit {
                    let path = format!("/crews/invites/{}/{}", js(q, "id"), if k == 0 { "accept" } else { "decline" });
                    self.soc_run("crew-do", "", move |c| c.post(&path, json!({})));
                }
                y += 34.0;
            }
        }
        if crews.is_empty() && invites.is_empty() && !self.social.play.new_crew {
            self.look.para(ui, x, y, w, &self.t("socNoCrews"), look::regular(12.0), fade(c(look::FG), 0.7));
        }
        if self.social.play.new_crew {
            self.soc_new_crew(ui, mid);
            self.look.card(ui, right);
            return;
        }
        self.soc_crew_card(ui, mid);
        self.soc_chat_card(ui, right);
    }

    fn soc_new_crew(&mut self, ui: &mut Ui, r: Rect) {
        self.look.card(ui, r);
        let (x, w) = (r.left() + 18.0, r.width() - 36.0);
        let mut y = r.top() + 18.0;
        y += self.look.head(ui, x, y, &self.t("socNewCrew"));
        let pv = &mut self.social.play;
        let (mut name, mut tag, mut motto) = (std::mem::take(&mut pv.c_name), std::mem::take(&mut pv.c_tag), std::mem::take(&mut pv.c_motto));
        txt(ui, x, y, &self.t("socCrewName"), look::regular(11.5), fade(c(look::FG), 0.75));
        self.look.field(ui, Rect::from_min_size(pos2(x, y + 17.0), vec2(w, 27.0)), "soc-c-name", &mut name, "");
        y += 52.0;
        txt(ui, x, y, &self.t("socCrewTag"), look::regular(11.5), fade(c(look::FG), 0.75));
        self.look.field(ui, Rect::from_min_size(pos2(x, y + 17.0), vec2(120.0, 27.0)), "soc-c-tag", &mut tag, "ABCD");
        y += 52.0;
        txt(ui, x, y, &self.t("socCrewMotto"), look::regular(11.5), fade(c(look::FG), 0.75));
        self.look.field(ui, Rect::from_min_size(pos2(x, y + 17.0), vec2(w, 27.0)), "soc-c-motto", &mut motto, "");
        y += 52.0;
        let tag: String = tag.to_ascii_uppercase().chars().filter(|ch| ch.is_ascii_alphanumeric()).take(4).collect();
        let pv = &mut self.social.play;
        pv.c_name = name.chars().take(32).collect();
        pv.c_motto = motto.chars().take(80).collect();
        pv.c_tag = tag.clone();
        txt(ui, x, y, &self.t("socJoinMode"), look::regular(11.5), fade(c(look::FG), 0.75));
        let items: Vec<(String, bool)> = JOIN_MODES.iter().enumerate().map(|(i, m)| (self.t(&format!("socMode_{}", m)), self.social.play.c_mode == i)).collect();
        let (hit, h) = self.look.chips(ui, x, y + 17.0, w, "soc-c-mode", &items, true);
        if let Some(k) = hit {
            self.social.play.c_mode = k;
        }
        y += h + 24.0;
        let e = self.social.play.c_emblem.clone().unwrap_or_else(|| Emblem::default_for(&tag));
        emblem::draw(ui.painter(), Rect::from_min_size(pos2(x, y), vec2(84.0, 84.0)), &e);
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + 100.0, y + 26.0), vec2(140.0, 30.0)), "soc-c-emblem", &self.t("socEditEmblem"), true).clicked() {
            self.social.play.edit = Some(EmblemEdit { crew: String::new(), e: e.clone(), layer: 0 });
        }
        y += 100.0;
        let ok = self.social.play.c_name.trim().chars().count() >= 3 && (2..=4).contains(&tag.len());
        if self.look.go(ui, Rect::from_min_size(pos2(x, y.min(r.bottom() - 56.0)), vec2(180.0, 40.0)), "soc-c-go", &self.t("socCreateCrew"), ok && !self.soc_busy("crew-create")).clicked() {
            let mut e = e;
            if self.social.play.c_emblem.is_none() {
                e = Emblem::default_for(&tag);
            }
            let b = json!({ "name": self.social.play.c_name.trim(), "tag": tag, "motto": self.social.play.c_motto.trim(), "emblem": e.to_json(), "join_mode": JOIN_MODES[self.social.play.c_mode] });
            self.soc_run("crew-create", "", move |c| c.post("/crews", b));
        }
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + 196.0, y.min(r.bottom() - 56.0) + 5.0), vec2(100.0, 31.0)), "soc-c-cancel", &self.t("socCancel"), true).clicked() {
            self.social.play.new_crew = false;
        }
    }

    /// The crew chosen: its emblem, members, and what this player may do.
    fn soc_crew_card(&mut self, ui: &mut Ui, r: Rect) {
        self.look.card(ui, r);
        let Some(cr) = self.social.data.get("crew").cloned() else {
            if self.social.play.crew_sel.is_some() {
                txt(ui, r.left() + 18.0, r.top() + 18.0, &self.t("socLoading"), look::regular(12.0), fade(c(look::FG), 0.6));
            }
            return;
        };
        let (x, w) = (r.left() + 18.0, r.width() - 36.0);
        let mut y = r.top() + 18.0;
        let id = js(&cr, "id");
        let role = js(&cr, "my_role");
        let e = Emblem::from_json(&cr["emblem"]).unwrap_or_else(|| Emblem::default_for(&js(&cr, "tag")));
        emblem::draw(ui.painter(), Rect::from_min_size(pos2(x, y), vec2(96.0, 96.0)), &e);
        txt(ui, x + 110.0, y + 4.0, &cut(ui, &js(&cr, "name"), &look::semicond_bold(22.0), w - 110.0), look::semicond_bold(22.0), Color32::WHITE);
        txt(ui, x + 110.0, y + 34.0, &format!("[{}] · {} · {}", js(&cr, "tag"), self.t(&format!("socMode_{}", js(&cr, "join_mode"))), self.tf("socMembers", &[&js(&cr, "member_count")])), look::regular(12.0), fade(c(look::FG), 0.8));
        self.look.para(ui, x + 110.0, y + 56.0, w - 110.0, &js(&cr, "motto"), look::regular(12.0), fade(c(look::FG), 0.7));
        y += 108.0;
        let lead = role == "leader" || role == "officer";
        // (Name, tag and emblem: the leader's, and only while the server's lock is over.)
        let locked = if role == "leader" { look_locked_until(&cr, crate::store::now_secs()) } else { None };
        if locked.is_some() && self.social.play.edit.as_ref().is_some_and(|ed| ed.crew == id) {
            self.social.play.edit = None;
        }
        let active = js(&self.soc_me()["active_crew"], "id") == id;
        let mut items = vec![(self.t(if active { "socActiveNone" } else { "socSetActive" }), true), (self.t("socLeave"), !role.is_empty())];
        if role == "leader" && locked.is_none() {
            items.push((self.t("socEditEmblem"), true));
        }
        let (hit, h) = self.look.buttons(ui, x, y, w, "soc-crew-b", &items);
        let my_id = js(&self.soc_me(), "id");
        match hit {
            Some(0) => {
                let crew = if active { Value::Null } else { json!(id) };
                self.soc_run("crew-do", "", move |c| c.call("PUT", "/me/active-crew", Some(json!({ "crew": crew }))));
            }
            Some(1) => {
                let path = format!("/crews/{}/members/{}", id, my_id);
                self.soc_run("crew-left", "", move |c| c.call("DELETE", &path, None));
            }
            Some(2) => self.social.play.edit = Some(EmblemEdit { crew: id.clone(), e: e.clone(), layer: 0 }),
            _ => {}
        }
        y += h + 2.0;
        if let Some(t) = locked {
            txt(ui, x, y + 2.0, &self.tf("socLookLocked", &[&self.soc_local_when(t)]), look::regular(12.0), fade(c(look::FG), 0.75));
            y += 24.0;
        }
        // Inviting a friend (leader, officer).
        if lead {
            let friends = arr(self.social.data.get("friends").unwrap_or(&Value::Null), "friends");
            if !friends.is_empty() {
                let pick = self.social.play.crew_invite_to.min(friends.len() - 1);
                let items: Vec<(String, bool)> = friends.iter().enumerate().map(|(i, f)| (js(f, "name"), i == pick)).collect();
                let (hit, _) = self.look.dropdown(ui, x, y, 200.0, "soc-cinv-pick", &items, true);
                if let Some(k) = hit {
                    self.social.play.crew_invite_to = k;
                }
                if self.look.quiet(ui, Rect::from_min_size(pos2(x + 208.0, y - 1.0), vec2(110.0, 28.0)), "soc-cinv-go", &self.t("socInvite"), true).clicked() {
                    let to = js(&friends[pick], "id");
                    let path = format!("/crews/{}/invites", id);
                    self.soc_run("crew-do", "", move |c| c.post(&path, json!({ "to": to })));
                }
                y += 36.0;
            }
        }
        y += self.look.head(ui, x, y, &self.t("socMembersHead"));
        let members = arr(&cr, "members");
        let list = Rect::from_min_max(pos2(r.left() + 10.0, y), pos2(r.right() - 6.0, r.bottom() - 10.0));
        let mut act: Option<(String, Value)> = None;
        ui.scope_builder(egui::UiBuilder::new().max_rect(list), |ui| {
            egui::ScrollArea::vertical().id_salt("soc-members").auto_shrink([false, false]).show(ui, |ui| {
                let width = ui.available_width() - 8.0;
                for (i, m) in members.iter().enumerate() {
                    let (rr, _) = ui.allocate_exact_size(vec2(width, 40.0), egui::Sense::hover());
                    avatar(ui, pos2(rr.left() + 16.0, rr.center().y), 13.0, &js(m, "avatar"), &js(m, "name"));
                    txt(ui, rr.left() + 36.0, rr.top() + 4.0, &cut(ui, &js(m, "name"), &look::semibold(12.5), width - 200.0), look::semibold(12.5), c(look::FG));
                    let (state, col) = self.soc_presence(&m["presence"]);
                    txt(ui, rr.left() + 36.0, rr.top() + 22.0, &format!("{} · ", self.t(&format!("socRole_{}", js(m, "role")))), look::regular(11.0), fade(c(look::FG), 0.65));
                    let rl = ui.painter().layout_no_wrap(format!("{} · ", self.t(&format!("socRole_{}", js(m, "role")))), look::regular(11.0), Color32::WHITE).size().x;
                    txt(ui, rr.left() + 36.0 + rl, rr.top() + 22.0, &cut(ui, &state, &look::regular(11.0), 140.0), look::regular(11.0), col);
                    if js(m, "id") == my_id {
                        continue;
                    }
                    let mut items: Vec<(String, &str)> = Vec::new();
                    if role == "leader" && js(m, "role") == "member" {
                        items.push((self.t("socPromote"), "officer"));
                    }
                    if role == "leader" && js(m, "role") == "officer" {
                        items.push((self.t("socDemote"), "member"));
                    }
                    if lead && js(m, "role") == "member" || role == "leader" && js(m, "role") == "officer" {
                        items.push((self.t("socKick"), "kick"));
                    }
                    let mut bx = rr.right();
                    for (label, verb) in items.iter().rev() {
                        let bw = self.look.quiet_width(ui, label);
                        bx -= bw;
                        if self.look.quiet(ui, Rect::from_min_size(pos2(bx, rr.top() + 6.0), vec2(bw, 28.0)), &format!("soc-m-{}-{}", i, verb), label, true).clicked() {
                            act = Some((verb.to_string(), m.clone()));
                        }
                        bx -= 4.0;
                    }
                }
            });
        });
        if let Some((verb, m)) = act {
            let path = format!("/crews/{}/members/{}", id, js(&m, "id"));
            if verb == "kick" {
                self.soc_run("crew-do", "", move |c| c.call("DELETE", &path, None));
            } else {
                self.soc_run("crew-do", "", move |c| c.call("PUT", &path, Some(json!({ "role": verb, "confirm": false }))));
            }
        }
    }

    /// The crew's chat.
    fn soc_chat_card(&mut self, ui: &mut Ui, r: Rect) {
        self.look.card(ui, r);
        let Some(id) = self.social.play.crew_sel.clone() else { return };
        let (x, w) = (r.left() + 18.0, r.width() - 36.0);
        self.look.head(ui, x, r.top() + 18.0, &self.t("socChat"));
        if self.look.quiet(ui, Rect::from_min_size(pos2(x + w - 90.0, r.top() + 12.0), vec2(90.0, 28.0)), "soc-chat-reload", &self.t("socReload"), true).clicked() {
            self.soc_chat_reload();
        }
        let mut msgs = arr(self.social.data.get("messages").unwrap_or(&Value::Null), "messages");
        msgs.sort_by_key(|m| js(m, "id").parse::<i64>().unwrap_or(0));
        let my_id = js(&self.soc_me(), "id");
        let lead = matches!(self.social.data.get("crew").map(|c| js(c, "my_role")).as_deref(), Some("leader" | "officer"));
        let list = Rect::from_min_max(pos2(r.left() + 10.0, r.top() + 48.0), pos2(r.right() - 6.0, r.bottom() - 54.0));
        let mut act: Option<(&str, Value)> = None;
        ui.scope_builder(egui::UiBuilder::new().max_rect(list), |ui| {
            egui::ScrollArea::vertical().id_salt("soc-chat").auto_shrink([false, false]).stick_to_bottom(true).show(ui, |ui| {
                let width = ui.available_width() - 8.0;
                if msgs.is_empty() {
                    let (rr, _) = ui.allocate_exact_size(vec2(width, 30.0), egui::Sense::hover());
                    txt(ui, rr.left() + 6.0, rr.top() + 6.0, &self.t("socChatEmpty"), look::regular(12.0), fade(c(look::FG), 0.6));
                }
                for (i, m) in msgs.iter().enumerate() {
                    let deleted = m["deleted"].as_bool().unwrap_or(false);
                    let body = if deleted { self.t("socChatDeleted") } else { js(m, "body") };
                    let h = ui.painter().layout(body.clone(), look::regular(12.0), Color32::WHITE, width - 70.0).size().y;
                    let (rr, _) = ui.allocate_exact_size(vec2(width, h + 26.0), egui::Sense::hover());
                    let author = &m["author"];
                    let head = txt(ui, rr.left() + 4.0, rr.top() + 2.0, &js(author, "name"), look::semibold(12.0), c(look::PINK));
                    txt(ui, head.right() + 8.0, rr.top() + 3.0, &when(&js(m, "created_at")), look::regular(10.5), fade(c(look::FG), 0.5));
                    self.look.para(ui, rr.left() + 4.0, rr.top() + 19.0, width - 70.0, &body, look::regular(12.0), if deleted { fade(c(look::FG), 0.45) } else { c(look::FG) });
                    if deleted {
                        continue;
                    }
                    let mine = js(author, "id") == my_id;
                    let (label, verb) = if mine || lead { (self.t("socDelete"), "chat-delete") } else { (self.t("socReport"), "chat-report") };
                    let bw = self.look.quiet_width(ui, &label);
                    if self.look.quiet(ui, Rect::from_min_size(pos2(rr.right() - bw, rr.top()), vec2(bw, 22.0)), &format!("soc-chat-{}", i), &label, true).clicked() {
                        act = Some((verb, m.clone()));
                    }
                }
            });
        });
        if let Some((verb, m)) = act {
            if verb == "chat-delete" {
                let path = format!("/crews/{}/messages/{}", id, js(&m, "id"));
                self.soc_run("chat-delete", "", move |c| c.call("DELETE", &path, None));
            } else {
                self.social.report = Some(Report { target: js(&m["author"], "id"), name: js(&m["author"], "name"), context: "crew_chat".into(), crew: id.clone(), message: js(&m, "id"), ..Default::default() });
            }
        }
        let fr = Rect::from_min_size(pos2(x, r.bottom() - 46.0), vec2(w - 96.0, 30.0));
        let mut t = std::mem::take(&mut self.social.play.chat);
        let resp = self.look.field(ui, fr, "soc-chat-text", &mut t, &self.t("socChatHint"));
        self.social.play.chat = t.chars().take(500).collect();
        let enter = resp.lost_focus() && ui.input(|i| i.key_pressed(egui::Key::Enter));
        let can = !self.social.play.chat.trim().is_empty() && !self.soc_busy("chat-sent");
        if (self.look.quiet(ui, Rect::from_min_size(pos2(fr.right() + 6.0, fr.top()), vec2(90.0, 30.0)), "soc-chat-go", &self.t("socSend"), can).clicked() || enter) && can {
            let body = self.social.play.chat.trim().to_string();
            self.soc_run("chat-sent", "", move |c| c.post(&format!("/crews/{}/messages", id), json!({ "body": body })));
        }
    }

    // ================= Over the window =================

    pub fn social_play_overlay(&self) -> bool {
        self.social.play.close_ask.is_some() || self.social.play.edit.is_some()
    }
    pub fn social_play_card(&mut self, ui: &mut Ui, r: Rect) {
        if self.social.play.close_ask.is_some() {
            return self.soc_close_card(ui, r);
        }
        if self.social.play.edit.is_some() {
            self.soc_emblem_card(ui, r);
        }
    }

    /// The game runs: close it and join? (no switching inside the game yet)
    fn soc_close_card(&mut self, ui: &mut Ui, r: Rect) {
        let Some((env, name)) = self.social.play.close_ask.clone() else { return };
        let card = Rect::from_center_size(r.center(), vec2(560.0, 200.0));
        ask_frame(ui, r, card);
        let x = card.left() + 26.0;
        txt(ui, x, card.top() + 22.0, &self.t("socCloseTitle"), look::semibold(18.0), c(look::FG));
        self.look.para(ui, x, card.top() + 60.0, card.width() - 52.0, &self.tf("socCloseText", &[&name]), look::regular(12.5), fade(c(look::FG), 0.85));
        let (yes, no) = (self.t("socCloseYes"), self.t("socNo"));
        let wy = self.look.quiet_width(ui, &yes).max(96.0);
        let wn = self.look.quiet_width(ui, &no).max(96.0);
        let yr = Rect::from_min_size(pos2(card.right() - 26.0 - wy - 8.0 - wn, card.bottom() - 52.0), vec2(wy, 32.0));
        let resp = ui.interact(yr, ui.id().with("soc-close-yes"), egui::Sense::click());
        self.look.glow_rect(ui, yr, 9.0, if resp.hovered() { 0.88 } else { 1.0 });
        ui.painter().text(yr.center(), Align2::CENTER_CENTER, &yes, look::semibold(12.5), Color32::WHITE);
        if resp.clicked() {
            self.social.play.close_ask = None;
            if let Some(s) = self.session.as_mut() {
                s.ask_stop();
            }
            self.social.play.join_after = Some(env);
        }
        if self.look.quiet(ui, Rect::from_min_size(pos2(card.right() - 26.0 - wn, card.bottom() - 52.0), vec2(wn, 32.0)), "soc-close-no", &no, true).clicked() {
            self.social.play.close_ask = None;
            self.social.play.mp_hub = false;
        }
    }

    /// The emblem editor: background, up to 8 layers, the letters; a preview.
    fn soc_emblem_card(&mut self, ui: &mut Ui, r: Rect) {
        let Some(mut ed) = self.social.play.edit.clone() else { return };
        let card = Rect::from_center_size(r.center(), vec2(980.0, 600.0));
        ask_frame(ui, r, card);
        let x = card.left() + 24.0;
        txt(ui, x, card.top() + 20.0, &self.t("socEmblemTitle"), look::semibold(18.0), c(look::FG));
        // The preview.
        let pv = Rect::from_min_size(pos2(x, card.top() + 60.0), vec2(220.0, 220.0));
        ui.painter().rect_filled(pv, egui::CornerRadius::same(10), c("#120b18"));
        emblem::draw(ui.painter(), pv.shrink(10.0), &ed.e);
        emblem::draw(ui.painter(), Rect::from_min_size(pos2(x, pv.bottom() + 12.0), vec2(48.0, 48.0)), &ed.e);
        emblem::draw(ui.painter(), Rect::from_min_size(pos2(x + 60.0, pv.bottom() + 22.0), vec2(28.0, 28.0)), &ed.e);
        let cx = x + 250.0;
        let cw = card.right() - 24.0 - cx;
        let mut y = card.top() + 58.0;
        // Background.
        y += self.look.head(ui, cx, y, &self.t("socEmBackground"));
        let shapes: Vec<(String, bool)> = (0..emblem::BACKGROUNDS).map(|i| (self.t(&format!("socBg_{}", i)), ed.e.background.shape == i)).collect();
        let (hit, h) = self.look.chips(ui, cx, y, cw, "soc-em-bg", &shapes, true);
        if let Some(k) = hit {
            ed.e.background.shape = k as u8;
        }
        y += h;
        y += self.soc_palette(ui, cx, y, "soc-em-bgc", &mut ed.e.background.color) + 6.0;
        // Layers.
        y += self.look.head(ui, cx, y, &self.tf("socEmLayers", &[&ed.e.layers.len().to_string()]));
        let mut items: Vec<(String, bool)> = (0..ed.e.layers.len()).map(|i| (format!("{}", i + 1), ed.layer == i)).collect();
        items.push((self.t("socEmAdd"), false));
        let enabled: Vec<bool> = (0..items.len()).map(|i| i < ed.e.layers.len() || ed.e.layers.len() < emblem::MAX_LAYERS).collect();
        let (hit, h) = self.look.chips_each(ui, cx, y, cw - 120.0, "soc-em-layers", &items, &enabled);
        if let Some(k) = hit {
            if k == ed.e.layers.len() {
                ed.e.layers.push(Layer { shape: 4, color: "#FFFFFF".into(), x: 0, y: 0, scale: 60, rotation: 0, flip: false });
                ed.layer = ed.e.layers.len() - 1;
            } else {
                ed.layer = k;
            }
        }
        if !ed.e.layers.is_empty() && self.look.quiet(ui, Rect::from_min_size(pos2(cx + cw - 110.0, y - 2.0), vec2(110.0, 28.0)), "soc-em-del", &self.t("socEmRemove"), true).clicked() {
            let k = ed.layer.min(ed.e.layers.len() - 1);
            ed.e.layers.remove(k);
            ed.layer = k.saturating_sub(1);
        }
        y += h;
        if let Some(l) = ed.e.layers.get_mut(ed.layer) {
            let shapes: Vec<(String, bool)> = (0..emblem::LAYER_SHAPES).map(|i| (self.t(&format!("socShape_{}", i)), l.shape == i)).collect();
            let (hit, h) = self.look.chips(ui, cx, y, cw, "soc-em-shape", &shapes, true);
            if let Some(k) = hit {
                l.shape = k as u8;
            }
            y += h;
            let mut col = l.color.clone();
            y += self.soc_palette(ui, cx, y, "soc-em-lc", &mut col);
            if let Some(l) = ed.e.layers.get_mut(ed.layer) {
                l.color = col;
                let half = (cw - 20.0) / 2.0;
                let sliders: [(&str, i32, i32, i32); 4] = [("socEmX", l.x as i32, -100, 100), ("socEmY", l.y as i32, -100, 100), ("socEmScale", l.scale as i32, 10, 200), ("socEmRotation", l.rotation as i32, 0, 359)];
                let mut vals = [0i32; 4];
                for (i, (key, v, lo, hi)) in sliders.iter().enumerate() {
                    let sx = cx + (i % 2) as f32 * (half + 20.0);
                    let sy = y + (i / 2) as f32 * 30.0;
                    txt(ui, sx, sy + 4.0, &self.t(key), look::regular(11.5), fade(c(look::FG), 0.75));
                    let mut val = *v;
                    ui.put(Rect::from_min_size(pos2(sx + 70.0, sy), vec2(half - 70.0, 22.0)), egui::Slider::new(&mut val, *lo..=*hi));
                    vals[i] = val;
                }
                l.x = vals[0] as i16;
                l.y = vals[1] as i16;
                l.scale = vals[2] as u16;
                l.rotation = vals[3] as u16;
                y += 62.0;
                let flip = l.flip;
                let (resp, _) = self.look.switch(ui, cx, y, 200.0, "soc-em-flip", &self.t("socEmFlip"), "", flip, true);
                if resp.clicked() {
                    if let Some(l) = ed.e.layers.get_mut(ed.layer) {
                        l.flip = !flip;
                    }
                }
                y += 30.0;
            }
        }
        // The letters.
        y += self.look.head(ui, cx, y, &self.t("socEmText"));
        let mut t = ed.e.text.clone().unwrap_or(EmblemText { value: String::new(), color: "#FFFFFF".into(), font: 0 });
        self.look.field(ui, Rect::from_min_size(pos2(cx, y), vec2(100.0, 27.0)), "soc-em-text", &mut t.value, "ABCD");
        let fonts: Vec<(String, bool)> = (0..4u8).map(|i| (self.t(&format!("socFont_{}", i)), t.font == i)).collect();
        let (hit, _) = self.look.chips(ui, cx + 112.0, y + 1.0, cw - 112.0, "soc-em-font", &fonts, true);
        if let Some(k) = hit {
            t.font = k as u8;
        }
        y += 34.0;
        self.soc_palette(ui, cx, y, "soc-em-tc", &mut t.color);
        ed.e.text = if t.value.trim().is_empty() { None } else { Some(t) };
        ed.e.clamp();
        // Save or not.
        let save = self.t("socEmSave");
        let ws = self.look.quiet_width(ui, &save).max(110.0);
        let sr = Rect::from_min_size(pos2(card.right() - 24.0 - ws, card.bottom() - 50.0), vec2(ws, 32.0));
        let resp = ui.interact(sr, ui.id().with("soc-em-save"), egui::Sense::click());
        self.look.glow_rect(ui, sr, 9.0, if resp.hovered() { 0.88 } else { 1.0 });
        ui.painter().text(sr.center(), Align2::CENTER_CENTER, &save, look::semibold(12.5), Color32::WHITE);
        let cancel = self.t("socCancel");
        let wc = self.look.quiet_width(ui, &cancel).max(96.0);
        let cancelled = self.look.quiet(ui, Rect::from_min_size(pos2(sr.left() - 8.0 - wc, sr.top()), vec2(wc, 32.0)), "soc-em-cancel", &cancel, true).clicked();
        if cancelled {
            self.social.play.edit = None;
            return;
        }
        if resp.clicked() {
            if ed.crew.is_empty() {
                self.social.play.c_emblem = Some(ed.e.clone());
                self.social.play.edit = None;
            } else {
                let (path, e) = (format!("/crews/{}", ed.crew), ed.e.to_json());
                self.social.play.edit = Some(ed);
                self.soc_run("crew-emblem", "", move |c| c.call("PATCH", &path, Some(json!({ "emblem": e }))));
            }
            return;
        }
        self.social.play.edit = Some(ed);
    }

    /// The 16 colours and "#RRGGBB" typed: the height it took.
    fn soc_palette(&self, ui: &mut Ui, x: f32, y: f32, id: &str, col: &mut String) -> f32 {
        for (i, p) in emblem::PALETTE.iter().enumerate() {
            let r = Rect::from_min_size(pos2(x + i as f32 * 26.0, y), vec2(22.0, 22.0));
            let resp = ui.interact(r, ui.id().with((id, i)), egui::Sense::click()).on_hover_cursor(egui::CursorIcon::PointingHand);
            ui.painter().rect_filled(r, egui::CornerRadius::same(4), emblem::colour(p));
            let on = col.eq_ignore_ascii_case(p);
            ui.painter().rect_stroke(r, egui::CornerRadius::same(4), egui::Stroke::new(if on { 2.0 } else { 1.0 }, if on { c(look::PINK) } else { Color32::from_white_alpha(40) }), egui::StrokeKind::Outside);
            if resp.clicked() {
                *col = p.to_string();
            }
        }
        let fx = x + 16.0 * 26.0 + 8.0;
        // (What is typed is kept while the box has the focus: a colour is taken once it is whole.)
        let key = ui.id().with((id, "hex-typed"));
        let mut typed = ui.data(|d| d.get_temp::<String>(key)).unwrap_or_else(|| col.clone());
        let resp = self.look.field(ui, Rect::from_min_size(pos2(fx, y - 2.0), vec2(90.0, 26.0)), &format!("{}-hex", id), &mut typed, "#RRGGBB");
        if resp.has_focus() {
            ui.data_mut(|d| d.insert_temp(key, typed.clone()));
            let t = typed.trim().to_ascii_uppercase();
            if emblem::colour_ok(&t) {
                *col = t;
            }
        } else {
            ui.data_mut(|d| d.remove::<String>(key));
        }
        30.0
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn look_lock_from_the_card() {
        let now = social::parse_time("2026-12-14T10:00:00Z").unwrap();
        let card = |v: Value| json!({ "id": "C-0000-0001", "look_editable_at": v });
        assert_eq!(look_locked_until(&card(json!("2026-12-21T10:00:00.123456Z")), now), social::parse_time("2026-12-21T10:00:00Z"));
        assert_eq!(look_locked_until(&card(json!("2026-12-14T09:59:59Z")), now), None, "over");
        assert_eq!(look_locked_until(&card(Value::Null), now), None, "open now");
        assert_eq!(look_locked_until(&json!({ "id": "C-0000-0001" }), now), None, "an older server");
    }

    #[test]
    fn direct_switches() {
        assert_eq!(direct_env("PALMLINE", true, "", "", "", "").unwrap(), vec![("PALMLINE_MP".to_string(), "host".to_string())]);
        assert_eq!(direct_env("PALMLINE", true, "", "27651", "pw", "Ana").unwrap()[0].1, "host:27651");
        let j = direct_env("PALMLINE", false, "192.168.1.20", "", "", "Ana").unwrap();
        assert_eq!(j, vec![("PALMLINE_MP".into(), "join:192.168.1.20".into()), ("PALMLINE_MP_NAME".into(), "Ana".into())]);
        assert_eq!(direct_env("PALMLINE", false, "fd00::1", "27650", "", "").unwrap()[0].1, "join:[fd00::1]:27650");
        assert_eq!(direct_env("PALMLINE", false, "", "", "", ""), Err("socDirectBadAddr"));
        assert_eq!(direct_env("PALMLINE", false, "host; rm", "", "", ""), Err("socDirectBadAddr"));
        assert_eq!(direct_env("PALMLINE", true, "", "70000", "", ""), Err("socDirectBadPort"));
    }
}
