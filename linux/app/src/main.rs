// VIctory Launcher for Linux: a window to choose the game, a fork and its settings and save, and
// to start the fork's Windows program under Proton (through victory-proton beside it). It looks
// and works as the Windows launcher does; what is in this first Linux edition and what is not,
// the README says.
//
//   victory-launcher                        the window
//   victory-launcher --print-start          the line "Start game" would run, printed (no window)
//   victory-launcher --save-shape <folder>  how a saves' folder is laid out (as victory-proton says it)
//   victory-launcher --shot <png> [--poke tab=saves,language=en]
//                                           the window rendered to a picture, then closed
//                                           (for whoever changes it; nothing is started)
// GPL-3.0-or-later.

mod app;
mod caches;
mod controls;
mod dllget;
mod extras_ui;
mod find;
mod gamefiles;
mod gamefiles_ui;
mod gamefolder;
mod lab;
mod logpack;
mod look;
mod mods;
mod mods_texts;
mod mods_ui;
mod net;
mod pc;
mod perf;
mod plan;
mod radio;
mod radio_ui;
mod recommend;
mod reports;
mod reports_ui;
mod replies;
mod saves;
mod scripts;
mod session;
mod setup;
mod social;
mod social_channel;
mod social_emblem;
mod social_flow;
mod social_play;
mod social_sync;
mod social_texts;
mod social_ui;
mod source;
mod startfile;
mod store;
mod summary;
mod tabs;
mod texts;
mod texts_extra;
mod update;
mod visf;
mod voiceget;

use eframe::egui;

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let mut opts = app::Options { shot: None, poke: String::new() };
    let mut i = 0;
    while i < args.len() {
        match args[i].as_str() {
            "--version" => {
                if store::palmline_edition() {
                    println!("palmline-launcher {} (Palmline Launcher, Linux edition)", env!("CARGO_PKG_VERSION"));
                } else {
                    println!("victory-launcher {} (VIctory Launcher {})", env!("CARGO_PKG_VERSION"), app::LAUNCHER_VERSION);
                }
                return;
            }
            "-h" | "--help" => {
                println!("victory-launcher [--print-start] [--print-build <folder>] [--save-shape <folder>] [--shot <png> [--poke k=v,...]] [--version]");
                return;
            }
            "--shot" if i + 1 < args.len() => {
                opts.shot = Some(std::path::PathBuf::from(&args[i + 1]));
                i += 1;
            }
            "--poke" if i + 1 < args.len() => {
                opts.poke = args[i + 1].clone();
                i += 1;
            }
            "--save-shape" if i + 1 < args.len() => {
                let dir = std::fs::canonicalize(&args[i + 1]).unwrap_or_else(|_| std::path::PathBuf::from(&args[i + 1]));
                let s = saves::shape(&dir);
                let passed = s.data.strip_prefix(&dir).map(|p| if p.as_os_str().is_empty() { String::new() } else { format!("/{}", p.display()) }).unwrap_or_default();
                let found = if s.kind == "deeper" || s.kind == "above" || s.kind == "several" { s.found.join(", ") } else { String::new() };
                println!("{}|{}|{}|{}|{}", s.kind, passed, s.level, found, s.strays.join(", "));
                return;
            }
            "--script-settings" if i + 1 < args.len() => {
                // What a fork's start scripts set, for victory-proton started alone:
                //   --script-settings <program> [--profile x|s] [--ray-tracing] [--safe] [--card <PCI address>]
                let program = std::path::PathBuf::from(&args[i + 1]);
                let rest = &args[i + 2..];
                let has = |f: &str| rest.iter().any(|a| a == f);
                let value = |f: &str| rest.iter().position(|a| a == f).and_then(|k| rest.get(k + 1)).cloned().unwrap_or_default();
                let facts = pc::gather();
                let card = facts.card_for(&value("--card")).cloned().unwrap_or_default();
                let st = scripts::State {
                    safe: has("--safe"),
                    ray_tracing: has("--ray-tracing"),
                    series_s: value("--profile") == "s",
                    smaller: false,
                    kind: card.kind().to_string(),
                    gb: card.vram_mb as f64 / 1024.0,
                    cores: facts.cores,
                };
                print!("{}", script_lines(&program, &st));
                return;
            }
            "--script-report" if i + 1 < args.len() => {
                // Every entry of a fork's start scripts with how it is taken, for a card, memory,
                // processors and choice given (for whoever changes the reader):
                //   --script-report <program> [--kind nvidia|amd|arc] [--gb N] [--cores N] [--profile x|s|small] [--ray-tracing] [--safe]
                let program = std::path::PathBuf::from(&args[i + 1]);
                let rest = &args[i + 2..];
                let has = |f: &str| rest.iter().any(|a| a == f);
                let value = |f: &str| rest.iter().position(|a| a == f).and_then(|k| rest.get(k + 1)).cloned().unwrap_or_default();
                let st = scripts::State {
                    safe: has("--safe"),
                    ray_tracing: has("--ray-tracing"),
                    series_s: value("--profile") == "s",
                    smaller: value("--profile") == "small",
                    kind: value("--kind"),
                    gb: value("--gb").parse().unwrap_or(0.0),
                    cores: value("--cores").parse().unwrap_or(8),
                };
                let Some(r) = scripts::read_fork(&program, &st) else {
                    println!("no start scripts");
                    return;
                };
                println!("scripts: {}", r.scripts.join(" -> "));
                for d in &r.decisions {
                    println!("decides: ${} = {}  ({}: {})", d.switch, d.value, d.script, d.said);
                }
                for e in &r.entries {
                    let how = match &e.how {
                        scripts::How::Taken => "taken".to_string(),
                        scripts::How::TakenIf => format!("taken if  {}", e.cond),
                        scripts::How::NotHere => format!("not here  {}", e.cond),
                        scripts::How::NotTaken(w) => format!("NOT TAKEN {}", w),
                    };
                    println!("{}:{}  {}={}  {}", e.script, e.line, e.name, e.value, how);
                }
                println!("in effect: {}", r.settings().iter().map(|(k, v)| format!("{}={}", k, v)).collect::<Vec<_>>().join(" "));
                return;
            }
            "--print-build" if i + 1 < args.len() => {
                // What the launcher reads of a checkout there: its kind, workspace, program, start
                // command, family, how it would be built here and what that lacks (nothing is built).
                let dir = std::path::PathBuf::from(&args[i + 1]);
                println!("{}", source::print_build(&dir));
                return;
            }
            "--print-release" if i + 1 < args.len() => {
                // A project's latest release as "Look for a ready-made version" reads it (the file
                // it would take, where it was found), or why there is none. Asks the network.
                let Some(repo) = net::repo_of(&args[i + 1]) else {
                    println!("not a project: {}", args[i + 1]);
                    return;
                };
                match net::latest_release(&repo) {
                    Ok(Some(r)) => println!("release: {} {} ({} bytes){}{}", r.tag, r.name, r.size, if r.sha256.is_empty() { "" } else { " sha256 named" }, if r.moved.is_empty() { String::new() } else { format!(" moved to {}", r.moved) }),
                    Ok(None) => {
                        let (k, v) = net::why_none(&repo);
                        println!("none: {} {}", if k.is_empty() { "unknown" } else { &k }, v.join(" "));
                    }
                    Err(e) => println!("error: {}", e),
                }
                return;
            }
            "--print-start" => {
                let mut st = store::Store::new();
                let cfg = st.load_config();
                println!("{}", print_start(cfg));
                return;
            }
            other => {
                eprintln!("victory-launcher: unknown option {}", other);
                std::process::exit(64);
            }
        }
        i += 1;
    }
    // (The edition's own icon and name: Palmline Launcher, or VIctory Launcher.)
    let icon_bytes: &[u8] = if store::palmline_edition() { include_bytes!("../../assets/palmline-launcher.png") } else { include_bytes!("../../assets/victory-launcher.png") };
    let icon = image::load_from_memory(icon_bytes).ok().map(|img| {
        let rgba = img.to_rgba8();
        egui::IconData { width: rgba.width(), height: rgba.height(), rgba: rgba.into_raw() }
    });
    let mut viewport = egui::ViewportBuilder::default()
        .with_title(store::product_name())
        .with_app_id(store::data_name())
        .with_inner_size([look::W, look::H])
        .with_min_inner_size([640.0, 426.0])
        .with_decorations(false);
    if let Some(icon) = icon {
        viewport = viewport.with_icon(icon);
    }
    let native = eframe::NativeOptions { viewport, ..Default::default() };
    let result = eframe::run_native(store::product_name(), native, Box::new(move |cc| Ok(Box::new(app::App::new(cc, opts)))));
    if let Err(e) = result {
        eprintln!("victory-launcher: the window could not be opened: {}", e);
        eprintln!("(It needs a desktop, X11 or Wayland, and OpenGL through libEGL or libGL: Mesa's, or the graphics driver's. Every desktop installation has them; on a minimal system they are the packages libegl1 and libgl1 with Mesa (libegl-mesa0, libgl1-mesa-dri) or their names on your distribution. victory-proton works without them, from a terminal: AppImage proton --help.)");
        std::process::exit(1);
    }
}

/// What the reader of the start scripts found, as lines victory-proton reads: the scripts, each
/// setting, a decision for the card (Series S) with what the script says, and what is not taken.
pub fn script_lines(program: &std::path::Path, st: &scripts::State) -> String {
    let Some(r) = scripts::read_fork(program, st) else { return String::new() };
    let mut out = format!("scripts {}\n", r.scripts.join(", "));
    if let Some(p) = &r.prepare {
        out.push_str(&format!("prepare {}\n", p));
    }
    for d in &r.decisions {
        if d.switch.eq_ignore_ascii_case("SeriesS") && d.value {
            out.push_str("profile s\n");
        }
        if !d.said.is_empty() {
            out.push_str(&format!("said {}\n", d.said));
        }
    }
    for (k, v) in r.settings() {
        out.push_str(&format!("set {}={}\n", k, v));
    }
    for e in r.entries.iter().filter(|e| matches!(e.how, scripts::How::NotTaken(_))) {
        if let scripts::How::NotTaken(why) = &e.how {
            out.push_str(&format!("nottaken {} ({}:{}: {})\n", e.name, e.script, e.line, why));
        }
    }
    out
}

/// The start line from what launcher.json holds, without a window.
fn print_start(cfg: store::Config) -> String {
    let mut parts = vec!["victory-proton".to_string()];
    let Some(file) = plan::find_program(std::path::Path::new(cfg.runtime.trim())) else { return "(no fork's program found)".into() };
    let p = plan::scan(&file);
    for (k, v) in [("--program", file.display().to_string()), ("--game", cfg.exe.clone()), ("--profile", if cfg.profile == "s" { "s".into() } else { "x".into() })] {
        parts.push(k.into());
        parts.push(plan::quote(&v));
    }
    for (k, v) in plan::start_settings(&cfg, Some(&p), "", "2560x1440") {
        parts.push("--set".into());
        parts.push(plan::quote(&format!("{}={}", k, v)));
    }
    parts.join(" ")
}
