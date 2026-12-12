// What the launcher reads of a project's checkout before anything of it is built, as the Windows
// launcher's launcher-detect.ps1 does (Get-SrcFacts, Get-SrcRecipe, Get-SrcNames), for
// `victory-launcher --print-build <folder>`. Nothing here runs a project's code or writes
// anything; files are only read.
//
// A project is one of these kinds (`kind`):
//   rust     a Cargo workspace with a runtime in it: a program whose command line has a command
//            that runs a title (`run <exe> --execute` or `play [<exe>]`)
//   tool     a Cargo workspace without such a command: a research toolkit that cannot start the game
//   cmake    a C or C++ project (CMakeLists.txt, or sources with build scripts of their own)
//   python   a project of Python scripts
//   release  no source to build (a README and pictures): what it publishes as a release is all
//   none     nothing of the above
// How it would be built here: the Windows launcher builds with Microsoft's tools; on Linux the
// same Rust workspace is built for Windows with cargo-xwin (`cargo xwin build --target
// x86_64-pc-windows-msvc`, which needs clang and lld). The README's own cargo lines are taken where
// it has them; a build script of its own (.ps1, .cmd) or a CMake/MSVC project is said to need
// Windows. The launcher installs none of these tools; it says which are missing.

use std::fs;
use std::path::{Path, PathBuf};

const SKIP: &[&str] = &["target", "node_modules", ".git", ".github", ".vscode", ".idea", "third_party", "vendor", "old", "archive", "legacy", "backup", "dist", "out", "build", "bin", "obj", "fixtures", "screenshots", "shots", "assets", "images"];
pub const TARGET: &str = "x86_64-pc-windows-msvc";

fn read(p: &Path) -> String {
    fs::read(p).map(|b| String::from_utf8_lossy(&b).replace('\r', "")).unwrap_or_default()
}

#[derive(Clone, Debug, Default)]
pub struct Toml {
    pub dir: PathBuf,
    pub workspace: bool,
    pub members: Vec<String>,
    pub name: String,
    pub default_run: String,
    pub bins: Vec<(String, String)>,
    pub profiles: Vec<String>,
}

/// The text of a TOML table `[name]` (up to the next table).
fn table<'a>(text: &'a str, name: &str) -> Option<&'a str> {
    let mut at = None;
    let mut pos = 0;
    for line in text.split_inclusive('\n') {
        let t = line.trim();
        if at.is_none() {
            if t == format!("[{}]", name) {
                at = Some(pos + line.len());
            }
        } else if t.starts_with('[') {
            return Some(&text[at.unwrap_or(0)..pos]);
        }
        pos += line.len();
    }
    at.map(|a| &text[a..])
}
fn key(text: &str, k: &str) -> String {
    for line in text.lines() {
        let t = line.trim();
        if let Some(rest) = t.strip_prefix(k) {
            let rest = rest.trim_start();
            if let Some(v) = rest.strip_prefix('=') {
                let v = v.trim();
                if let Some(v) = v.strip_prefix('"') {
                    return v.split('"').next().unwrap_or("").to_string();
                }
            }
        }
    }
    String::new()
}
fn quoted(text: &str) -> Vec<String> {
    text.split('"').skip(1).step_by(2).map(|s| s.to_string()).collect()
}

pub fn read_toml(file: &Path) -> Toml {
    let text = read(file);
    let mut t = Toml { dir: file.parent().map(|p| p.to_path_buf()).unwrap_or_default(), ..Default::default() };
    if let Some(ws) = table(&text, "workspace") {
        t.workspace = true;
        if let Some(i) = ws.find("members") {
            let rest = &ws[i..];
            if let (Some(a), Some(b)) = (rest.find('['), rest.find(']')) {
                if a < b {
                    t.members = quoted(&rest[a + 1..b]);
                }
            }
        }
    }
    if let Some(pkg) = table(&text, "package") {
        t.name = key(pkg, "name");
        t.default_run = key(pkg, "default-run");
    }
    let mut rest = text.as_str();
    while let Some(i) = rest.find("[[bin]]") {
        let after = &rest[i + 7..];
        let end = after.find("\n[").map(|e| e + 1).unwrap_or(after.len());
        let block = &after[..end];
        let name = key(block, "name");
        if !name.is_empty() {
            t.bins.push((name, key(block, "path")));
        }
        rest = &after[end..];
    }
    for line in text.lines() {
        let l = line.trim();
        if let Some(p) = l.strip_prefix("[profile.").and_then(|x| x.strip_suffix(']')) {
            t.profiles.push(p.to_string());
        }
    }
    t
}

/// The Cargo.toml files of a checkout, its own and those up to three folders down, nearest first.
pub fn find_tomls(dir: &Path) -> Vec<(PathBuf, usize)> {
    let mut found = Vec::new();
    let mut level = vec![dir.to_path_buf()];
    for depth in 0..=3 {
        let mut next = Vec::new();
        for d in &level {
            let t = d.join("Cargo.toml");
            if t.is_file() {
                found.push((t, depth));
            }
            if depth < 3 {
                if let Ok(rd) = fs::read_dir(d) {
                    let mut subs: Vec<PathBuf> = rd.flatten().filter(|e| e.file_type().map(|f| f.is_dir()).unwrap_or(false)).map(|e| e.path()).filter(|p| p.file_name().map(|n| { let n = n.to_string_lossy().to_lowercase(); !n.starts_with('.') && !SKIP.contains(&n.as_str()) }).unwrap_or(false)).collect();
                    subs.sort();
                    next.extend(subs);
                }
            }
        }
        level = next;
    }
    found
}

/// The packages of a workspace (its members, globs such as crates/* opened), each read.
pub fn packages(ws: &Toml) -> Vec<Toml> {
    let mut list = Vec::new();
    if !ws.name.is_empty() {
        list.push(ws.clone());
    }
    let mut dirs: Vec<PathBuf> = Vec::new();
    for m in &ws.members {
        let m = m.trim_end_matches('/');
        if m.contains("..") {
            continue;
        }
        if let Some(base) = m.strip_suffix("/*") {
            if let Ok(rd) = fs::read_dir(ws.dir.join(base)) {
                let mut v: Vec<PathBuf> = rd.flatten().map(|e| e.path()).filter(|p| p.is_dir()).collect();
                v.sort();
                dirs.extend(v);
            }
        } else if !m.contains('*') {
            dirs.push(ws.dir.join(m));
        }
    }
    if ws.members.is_empty() {
        for sub in ["apps", "crates"] {
            if let Ok(rd) = fs::read_dir(ws.dir.join(sub)) {
                let mut v: Vec<PathBuf> = rd.flatten().map(|e| e.path()).filter(|p| p.is_dir()).collect();
                v.sort();
                dirs.extend(v);
            }
        }
    }
    for d in dirs {
        let t = d.join("Cargo.toml");
        if t.is_file() {
            list.push(read_toml(&t));
        }
    }
    list
}

/// The program a package makes (its name) and its main source file, as Cargo finds them.
pub fn bin_of(p: &Toml) -> (String, PathBuf) {
    let file = |name: &str, path: &str| -> String {
        if !path.is_empty() {
            path.to_string()
        } else if p.dir.join(format!("src/bin/{}.rs", name)).is_file() {
            format!("src/bin/{}.rs", name)
        } else if p.dir.join(format!("src/bin/{}/main.rs", name)).is_file() {
            format!("src/bin/{}/main.rs", name)
        } else {
            "src/main.rs".into()
        }
    };
    if let Some((n, path)) = p.bins.iter().find(|(n, _)| !p.default_run.is_empty() && *n == p.default_run) {
        return (n.clone(), p.dir.join(file(n, path)));
    }
    if let Some((n, _)) = p.bins.iter().find(|(n, path)| file(n, path) == "src/main.rs") {
        return (n.clone(), p.dir.join("src/main.rs"));
    }
    if !p.bins.is_empty() && p.dir.join("src/main.rs").is_file() {
        return (p.name.clone(), p.dir.join("src/main.rs"));
    }
    if let Some((n, path)) = p.bins.first() {
        return (n.clone(), p.dir.join(file(n, path)));
    }
    (if p.default_run.is_empty() { p.name.clone() } else { p.default_run.clone() }, p.dir.join("src/main.rs"))
}

/// What a program's command that runs a title takes.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Verbs {
    pub verbs: Vec<String>,
    pub verb: String,
    pub exe: bool,
    pub execute: bool,
    pub console: bool,
    pub set: bool,
}

/// The text of the block whose opening brace or parenthesis is at byte `at`, without the two.
fn block(text: &str, at: usize) -> &str {
    let b = text.as_bytes();
    let mut depth = 0i32;
    let mut i = at;
    while i < b.len() {
        match b[i] {
            b'"' => {
                i += 1;
                while i < b.len() && b[i] != b'"' {
                    if b[i] == b'\\' {
                        i += 1;
                    }
                    i += 1;
                }
            }
            b'{' | b'(' => depth += 1,
            b'}' | b')' => {
                depth -= 1;
                if depth == 0 {
                    return &text[at + 1..i];
                }
            }
            _ => {}
        }
        i += 1;
    }
    &text[(at + 1).min(text.len())..]
}

fn kebab(name: &str) -> String {
    let mut out = String::new();
    let mut prev_low = false;
    for ch in name.chars() {
        if ch.is_ascii_uppercase() && prev_low {
            out.push('-');
        }
        prev_low = ch.is_ascii_lowercase() || ch.is_ascii_digit();
        out.push(ch.to_ascii_lowercase());
    }
    out.replace('_', "-")
}

fn rs_files(dir: &Path, out: &mut Vec<PathBuf>, depth: usize) {
    if depth > 6 || out.len() > 4000 {
        return;
    }
    let Ok(rd) = fs::read_dir(dir) else { return };
    for e in rd.flatten() {
        let p = e.path();
        let n = e.file_name().to_string_lossy().to_lowercase();
        if p.is_dir() {
            if !n.starts_with('.') && !["target", "tests", "benches", "examples"].contains(&n.as_str()) {
                rs_files(&p, out, depth + 1);
            }
        } else if n.ends_with(".rs") {
            out.push(p);
        }
    }
}

/// The commands of a program's command line (clap's enum of them) and what the one that runs a
/// title takes; a command line read by hand (`[cmd, exe] if cmd == "play"`) too.
pub fn verbs(main: &Path) -> Verbs {
    let mut v = Verbs::default();
    if !main.is_file() {
        return v;
    }
    let folder = main.parent().unwrap_or(Path::new("."));
    let mut files = Vec::new();
    rs_files(folder, &mut files, 0);
    files.sort();
    let all: String = files.iter().map(|f| read(f)).collect::<Vec<_>>().join("\n");
    let text = read(main);
    let mut body: Option<String> = None;
    let mut source_all = all.clone();
    'outer: for source in [&text, &all] {
        let mut from = 0;
        while let Some(i) = source[from..].find("Subcommand") {
            let at = from + i;
            from = at + 10;
            // (Within a derive, then the enum it is on.)
            let before = &source[..at];
            let Some(d) = before.rfind("#[derive(") else { continue };
            if before[d..].contains(')') && before[d..].find(')').map(|x| d + x < at).unwrap_or(false) {
                continue;
            }
            let Some(e) = source[at..].find("enum ") else { continue };
            let Some(brace) = source[at + e..].find('{') else { continue };
            let open = at + e + brace;
            let b = block(source, open);
            let has = b.lines().any(|l| {
                let t = l.trim_start();
                ["Play", "Run", "Launch", "Start"].iter().any(|n| t.strip_prefix(n).map(|r| r.trim_start().starts_with(['(', '{', ',']) || r.trim().is_empty()).unwrap_or(false))
            });
            if has {
                body = Some(b.to_string());
                source_all = source.to_string() + "\n" + &all;
                break 'outer;
            }
        }
    }
    let Some(body) = body else {
        for verb in ["play", "run"] {
            if text.contains(&format!("== \"{}\"", verb)) || text.contains(&format!("Some(\"{}\")", verb)) || text.contains(&format!("\"{}\" =>", verb)) {
                v.verbs = vec![verb.into()];
                v.verb = verb.into();
                v.exe = true;
                v.execute = text.contains("\"--execute\"");
                return v;
            }
        }
        return v;
    };
    // (Each variant at the enum's first level.)
    let mut depth = 0i32;
    for line in body.lines() {
        let t = line.trim();
        if depth == 0 {
            let name: String = t.chars().take_while(|c| c.is_ascii_alphanumeric()).collect();
            if name.chars().next().map(|c| c.is_ascii_uppercase()).unwrap_or(false) {
                let rest = t[name.len()..].trim_start();
                if rest.is_empty() || rest.starts_with(['(', '{', ',']) {
                    v.verbs.push(kebab(&name));
                }
            }
        }
        if !t.starts_with("//") {
            depth += line.matches(['{', '(']).count() as i32 - line.matches(['}', ')']).count() as i32;
            depth = depth.max(0);
        }
    }
    for verb in ["play", "run", "launch", "start"] {
        if v.verbs.iter().any(|x| x == verb) {
            v.verb = verb.into();
            break;
        }
    }
    if v.verb.is_empty() {
        return v;
    }
    let name = format!("{}{}", v.verb[..1].to_uppercase(), &v.verb[1..]);
    // (The variant's fields: in its own block, or in the struct it holds.)
    let mut fields = String::new();
    for (k, _) in body.match_indices(&name) {
        let rest = body[k + name.len()..].trim_start();
        let line_start = body[..k].rfind('\n').map(|x| x + 1).unwrap_or(0);
        if !body[line_start..k].trim().is_empty() {
            continue;
        }
        if rest.starts_with('{') {
            let open = k + name.len() + body[k + name.len()..].find('{').unwrap_or(0);
            fields = block(&body, open).to_string();
        } else if rest.starts_with('(') {
            let inner = block(&body, k + name.len() + body[k + name.len()..].find('(').unwrap_or(0));
            let st = inner.trim().rsplit("::").next().unwrap_or("").to_string();
            if let Some(si) = source_all.find(&format!("struct {} ", st)).or_else(|| source_all.find(&format!("struct {}{{", st))) {
                if let Some(ob) = source_all[si..].find('{') {
                    fields = block(&source_all, si + ob).to_string();
                }
            }
        }
        break;
    }
    let mut arg = String::new();
    for line in fields.lines() {
        let t = line.trim();
        if t.starts_with("#[arg(") || t.starts_with("#[clap(") {
            arg.push(' ');
            arg.push_str(t);
            continue;
        }
        if t.starts_with("///") || t.starts_with("#[") || t.is_empty() {
            continue;
        }
        let t2 = t.trim_start_matches("pub(crate) ").trim_start_matches("pub ");
        if let Some((field, ty)) = t2.split_once(':') {
            let field = field.trim();
            if !field.chars().all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == '_') || field.is_empty() {
                arg.clear();
                continue;
            }
            let long = if arg.contains("long") {
                match arg.find("long = \"").or_else(|| arg.find("long=\"")) {
                    Some(i) => format!("--{}", arg[i..].split('"').nth(1).unwrap_or("")),
                    None => format!("--{}", field.replace('_', "-")),
                }
            } else {
                String::new()
            };
            if long.is_empty() {
                if ["exe", "game", "image", "title", "target", "file", "path"].contains(&field) || ty.contains("PathBuf") {
                    v.exe = true;
                }
            } else {
                v.execute |= long == "--execute";
                v.console |= long == "--console";
                v.set |= long == "--set";
            }
            arg.clear();
        }
    }
    v
}

/// The facts of a checkout.
#[derive(Clone, Debug, Default)]
pub struct Facts {
    pub dir: PathBuf,
    pub kind: String,
    pub ws: PathBuf,
    pub package: String,
    pub exe: String,
    pub verbs: Verbs,
    pub profiles: Vec<String>,
    pub scripts: Vec<String>,
    pub recipe: Vec<String>,
    pub prefix: String,
    pub prefixes: Vec<String>,
    pub family: String,
}

const ENGINE: &[&str] = &["hle", "gpu", "loader", "shader"];
const NOT_RUNNER: &[&str] = &["hle", "gpu", "loader", "shader", "core", "formats", "pe", "pipeline", "game", "tracy", "test", "tests", "probe", "xtask"];

pub fn facts(dir: &Path) -> Option<Facts> {
    if !dir.is_dir() {
        return None;
    }
    let mut f = Facts { dir: dir.to_path_buf(), kind: "none".into(), ..Default::default() };
    // (What the project's own start scripts say: a workspace they name is the one they start from.)
    let mut starts = String::new();
    for d in [dir.to_path_buf(), dir.join("scripts")] {
        if let Ok(rd) = fs::read_dir(&d) {
            for e in rd.flatten() {
                let p = e.path();
                let ext = p.extension().map(|x| x.to_string_lossy().to_lowercase()).unwrap_or_default();
                if ["ps1", "cmd", "bat", "sh"].contains(&ext.as_str()) && p.metadata().map(|m| m.len() < 512 << 10).unwrap_or(false) {
                    starts.push_str(&read(&p).replace('\\', "/"));
                    starts.push('\n');
                    let stem = p.file_stem().map(|s| s.to_string_lossy().to_lowercase()).unwrap_or_default();
                    if ["play", "start", "run", "launch"].iter().any(|w| stem.starts_with(w)) && ext != "sh" {
                        f.scripts.push(p.strip_prefix(dir).unwrap_or(&p).display().to_string());
                    }
                }
            }
        }
    }
    f.scripts.sort();
    let tomls = find_tomls(dir);
    let mut best: Option<(i64, Toml, Vec<Toml>, Option<(Toml, String, PathBuf, Verbs)>)> = None;
    for (t, depth) in &tomls {
        let ws = read_toml(t);
        let tdir = t.parent().unwrap_or(dir);
        if !ws.workspace && *depth > 0 && tomls.iter().any(|(o, od)| od < depth && o.parent().map(|od| tdir.starts_with(od)).unwrap_or(false)) {
            continue;
        }
        let pkgs = packages(&ws);
        let engine = pkgs.iter().filter(|p| ENGINE.iter().any(|e| p.name.ends_with(e))).count() as i64;
        let mut runner: Option<(Toml, String, PathBuf, Verbs)> = None;
        for p in &pkgs {
            if NOT_RUNNER.iter().any(|e| p.name.ends_with(e)) && p.bins.is_empty() {
                continue;
            }
            let (bin, main) = bin_of(p);
            if !main.is_file() {
                continue;
            }
            let v = verbs(&main);
            let apps = p.dir.components().any(|c| c.as_os_str() == "apps");
            if !v.verb.is_empty() && (runner.is_none() || (runner.as_ref().map(|r| r.3.verb != "play").unwrap_or(true) && v.verb == "play") || apps) {
                runner = Some((p.clone(), bin, main, v));
                if apps {
                    break;
                }
            }
        }
        let rel = tdir.strip_prefix(dir).map(|r| r.display().to_string()).unwrap_or_default();
        let named = !rel.is_empty() && starts.to_lowercase().contains(&rel.to_lowercase());
        let score = engine * 10 + if runner.is_some() { 100 } else { 0 } + if named { 50 } else { 0 } - *depth as i64;
        if best.as_ref().map(|b| score > b.0).unwrap_or(true) {
            best = Some((score, ws, pkgs, runner));
        }
    }
    if let Some((_, ws, pkgs, runner)) = &best {
        f.ws = ws.dir.clone();
        f.profiles = ws.profiles.clone();
        match runner {
            Some((p, bin, _, v)) => {
                f.kind = "rust".into();
                f.package = p.name.clone();
                f.exe = bin.clone();
                f.verbs = v.clone();
            }
            None => {
                f.kind = "tool".into();
                if let Some(p) = pkgs.iter().find(|p| !(p.name == "xtask" || p.name.ends_with("-test") || p.name.ends_with("-tests") || p.name.ends_with("-probe")) && (!p.bins.is_empty() || p.dir.join("src/main.rs").is_file())) {
                    f.package = p.name.clone();
                    f.exe = bin_of(p).0;
                }
            }
        }
    } else if dir.join("CMakeLists.txt").is_file() {
        f.kind = "cmake".into();
    } else {
        let mut code = (0, 0, 0);
        let mut files = 0;
        walk(dir, 0, 2, &mut |p: &Path| {
            files += 1;
            match p.extension().map(|x| x.to_string_lossy().to_lowercase()).unwrap_or_default().as_str() {
                "c" | "cpp" | "h" | "hpp" | "cs" => code.0 += 1,
                "py" => code.1 += 1,
                "rs" | "ps1" | "bat" | "cmd" => code.2 += 1,
                _ => {}
            }
            files < 400
        });
        f.kind = if code.0 > 0 { "cmake" } else if code.1 > 0 { "python" } else if code.2 == 0 { "release" } else { "none" }.into();
    }
    f.recipe = recipe(&f);
    names(&mut f);
    Some(f)
}

fn walk(dir: &Path, depth: usize, most: usize, each: &mut dyn FnMut(&Path) -> bool) -> bool {
    let Ok(rd) = fs::read_dir(dir) else { return true };
    let mut v: Vec<PathBuf> = rd.flatten().map(|e| e.path()).collect();
    v.sort();
    for p in v {
        if p.file_name().map(|n| n == ".git").unwrap_or(false) {
            continue;
        }
        if p.is_dir() {
            if depth < most && !walk(&p, depth + 1, most, each) {
                return false;
            }
        } else if !each(&p) {
            return false;
        }
    }
    true
}

/// The README's code lines in its sections about building or running (each with the folder a
/// `cd` before it moved to), as the Windows launcher reads them.
fn readme_lines(dir: &Path) -> Vec<(String, String)> {
    let text = read(&dir.join("README.md"));
    let mut out = Vec::new();
    let mut in_code = false;
    let mut section_ok = true;
    let mut at = String::new();
    for line in text.lines() {
        let t = line.trim();
        if t.starts_with("```") {
            in_code = !in_code;
            if !in_code {
                at.clear();
            }
            continue;
        }
        if !in_code {
            if t.starts_with('#') {
                let l = t.to_lowercase();
                section_ok = ["build", "compil", "quick", "start", "usage", "getting", "install", "setup", "run", "bau"].iter().any(|w| l.contains(w));
            }
            continue;
        }
        if !section_ok {
            continue;
        }
        let t = t.trim_start_matches("$ ").trim_start_matches("> ").trim_start_matches("PS> ");
        if let Some(d) = t.strip_prefix("cd ") {
            let d = d.trim().trim_matches(['"', '\'']).replace('\\', "/");
            if !d.starts_with('/') && !d.contains("..") && !d.contains(':') && dir.join(&d).is_dir() {
                at = d;
            }
            continue;
        }
        out.push((at.clone(), t.to_string()));
    }
    out
}

/// The cargo line for this system: `cargo xwin build` for Windows' target, without --offline and
/// without a --target of another system.
fn xwin_line(line: &str) -> String {
    let mut parts: Vec<String> = line.split_whitespace().map(|s| s.to_string()).collect();
    let mut out: Vec<String> = Vec::new();
    let mut i = 0;
    while i < parts.len() {
        let p = &parts[i];
        if p == "--offline" {
            i += 1;
            continue;
        }
        if p == "--target" {
            i += 2;
            continue;
        }
        if p.starts_with("--target=") {
            i += 1;
            continue;
        }
        out.push(std::mem::take(&mut parts[i]));
        i += 1;
    }
    if out.len() >= 2 && out[0] == "cargo" && out[1] == "build" {
        out[1] = "xwin build".into();
    }
    format!("{} --target {}", out.join(" "), TARGET)
}

/// How it would be built here, line by line ("cd <folder> && <command>"); a line beginning with
/// "windows:" is a step this system cannot run (a build script of the project's own for Windows).
pub fn recipe(f: &Facts) -> Vec<String> {
    let dir = &f.dir;
    let mut script: Option<String> = None;
    let mut cargo: Vec<String> = Vec::new();
    for (at, line) in readme_lines(dir) {
        if line.contains(['<', '>', '|', '`']) || line.contains("${") || line.contains("/path/to") || line.contains(":\\") {
            continue;
        }
        let prefix = if at.is_empty() { String::new() } else { format!("cd {} && ", at) };
        let first = line.split_whitespace().next().unwrap_or("").trim_start_matches("./").trim_start_matches(".\\").to_string();
        let low = first.to_lowercase();
        let own = (low.ends_with(".ps1") || low.ends_with(".cmd") || low.ends_with(".bat")) && (low.contains("build") || low.starts_with("make"));
        if own && script.is_none() && cargo.is_empty() && dir.join(&at).join(first.replace('\\', "/")).is_file() {
            script = Some(format!("windows: {}{}", prefix, line));
            continue;
        }
        if line.starts_with("cargo build") && line.split_whitespace().all(|w| w.chars().all(|c| c.is_ascii_alphanumeric() || "_./=:,+-".contains(c))) {
            let c = format!("{}{}", prefix, xwin_line(&line));
            if !cargo.contains(&c) && cargo.len() < 3 {
                cargo.push(c);
            }
        }
    }
    match f.kind.as_str() {
        "rust" | "tool" => {
            let ws_rel = f.ws.strip_prefix(dir).map(|r| r.display().to_string()).unwrap_or_default();
            let cd = if ws_rel.is_empty() { String::new() } else { format!("cd {} && ", ws_rel) };
            let builds_ws = cargo.iter().any(|c| c.strip_prefix(&cd).is_some() || (cd.is_empty() && !c.starts_with("cd ")));
            if cargo.is_empty() || (f.kind == "rust" && !builds_ws) {
                let mut own = format!("{}cargo xwin build --release --target {}", cd, TARGET);
                if !f.package.is_empty() {
                    own.push_str(&format!(" -p {}", f.package));
                }
                cargo.push(own);
            }
            let mut out = Vec::new();
            if let Some(s) = script {
                out.push(s);
            }
            out.extend(cargo);
            out
        }
        "cmake" => vec!["windows: CMake with Microsoft's compiler (MSVC); not built on Linux".into()],
        "python" => vec!["windows: the project's Python scripts drive Windows tools; not built on Linux".into()],
        _ => Vec::new(),
    }
}

/// The prefix its switches have (the one with most of the usual names), the others of its family,
/// and the family, from the PREFIX_NAME strings of its Rust sources.
const CORE: &[&str] = &["OUTPUT", "DLSS", "DLSS_MODE", "FRAMEGEN", "PANEL", "DATA_DIR", "CACHE_DIR", "GAME_DIR", "BVH_BUILDER", "HW_RT", "WINDOW_MAX", "RENDER_SCALE", "UPSCALER", "FRAME_INTERVAL_MS", "AMBIENT", "LOG", "ADAPTER", "RESOLUTION", "FRAME_RATE", "UPSCALER_SCALE", "FRAME_GENERATION", "PERF_OVERLAY", "DISPLAY_MODE", "DLSS_PATH", "FSR_PATH", "SKIP_INTRO", "D3D12_ADAPTER", "FULLSCREEN"];
fn names(f: &mut Facts) {
    if f.ws.as_os_str().is_empty() {
        return;
    }
    let mut files = Vec::new();
    for sub in ["apps", "crates", "src", "runtime", "engine"] {
        rs_files(&f.ws.join(sub), &mut files, 0);
    }
    let mut count: std::collections::HashMap<String, usize> = std::collections::HashMap::new();
    for file in files.iter().take(4000) {
        let t = read(file);
        for q in t.split('"').skip(1).step_by(2) {
            let Some((p, rest)) = q.split_once('_') else { continue };
            let ok_p = p.len() >= 2 && p.len() <= 16 && p.chars().next().map(|c| c.is_ascii_uppercase()).unwrap_or(false) && p.chars().all(|c| c.is_ascii_uppercase() || c.is_ascii_digit());
            let ok_r = rest.len() >= 2 && rest.len() <= 49 && !rest.ends_with('_') && rest.chars().all(|c| c.is_ascii_uppercase() || c.is_ascii_digit() || c == '_');
            if ok_p && ok_r {
                *count.entry(q.to_string()).or_default() += 1;
            }
        }
    }
    let mut by: std::collections::BTreeMap<String, (usize, usize)> = std::collections::BTreeMap::new();
    for name in count.keys() {
        let (p, rest) = name.split_once('_').unwrap_or((name, ""));
        let e = by.entry(p.to_string()).or_default();
        e.1 += 1;
        if CORE.contains(&rest) {
            e.0 += 1;
        }
    }
    let mut best = 0usize;
    for (p, (core, all)) in &by {
        let s = core * 1000 + all;
        if *core >= 3 && s > best {
            best = s;
            f.prefix = p.clone();
        }
    }
    if f.prefix.is_empty() {
        let skip = ["CARGO", "RUST", "CMAKE", "WINDOWS", "PATH", "HOME", "USER", "LOCALAPPDATA", "APPDATA", "PROGRAM", "SYSTEM", "TEMP", "TMP", "GITHUB", "CI", "RUNNER"];
        for (p, (_, all)) in &by {
            if !skip.contains(&p.as_str()) && *all >= 4 && *all > best {
                best = *all;
                f.prefix = p.clone();
            }
        }
    }
    let has = |n: &str| count.contains_key(&format!("{}_{}", f.prefix, n));
    let larpish = ["RESOLUTION", "UPSCALER_SCALE", "FRAME_GENERATION", "PERF_OVERLAY", "FRAME_RATE", "DISPLAY_MODE"].iter().filter(|n| has(n)).count();
    let victoryish = ["OUTPUT", "DLSS_MODE", "FRAMEGEN", "BVH_BUILDER", "WINDOW_MAX", "PANEL"].iter().filter(|n| has(n)).count();
    let core = by.get(&f.prefix).map(|x| x.0).unwrap_or(0);
    let style = if f.prefix.is_empty() || core < 3 { "" } else if larpish >= 2 && larpish >= victoryish { "larp" } else { "victory" };
    f.prefixes = std::iter::once(f.prefix.clone()).filter(|p| !p.is_empty()).chain(by.iter().filter(|(p, (_, all))| **p != f.prefix && ["VICTORY", "LARP", "DARNER", "PALMLINE"].contains(&p.as_str()) && *all >= 8).map(|(p, _)| p.clone())).collect();
    let darner = f.prefix == "DARNER" || f.ws.join("crates/darner-core").is_dir() || read(&f.dir.join("README.md")).to_lowercase().matches("darner").count() >= 7;
    f.family = if style == "larp" { "larp" } else if darner { "darner" } else if !style.is_empty() { "victory" } else { "" }.into();
}

/// Where the program will be once built here, nearest first.
pub fn planned(f: &Facts) -> Vec<PathBuf> {
    if f.exe.is_empty() || !(f.kind == "rust" || f.kind == "tool") {
        return Vec::new();
    }
    let mut out = Vec::new();
    for line in &f.recipe {
        if !line.contains("cargo xwin build") {
            continue;
        }
        let at = line.strip_prefix("cd ").and_then(|r| r.split_once(" && ")).map(|(d, _)| f.dir.join(d)).unwrap_or_else(|| f.dir.clone());
        let words: Vec<&str> = line.split_whitespace().collect();
        let profile = words.iter().position(|w| *w == "--profile").and_then(|i| words.get(i + 1)).map(|s| s.to_string()).unwrap_or_else(|| if words.contains(&"--release") || words.contains(&"-r") { "release".into() } else { "debug".into() });
        let p = at.join("target").join(TARGET).join(&profile).join(format!("{}.exe", f.exe));
        if !out.contains(&p) {
            out.push(p);
        }
    }
    out
}

/// Which of the tools a build here needs are not on this system (looked for in PATH only).
pub fn lacking(f: &Facts) -> (Vec<&'static str>, Vec<&'static str>) {
    let needs: Vec<&'static str> = match f.kind.as_str() {
        "rust" | "tool" if f.recipe.iter().any(|l| l.contains("cargo xwin")) => vec!["cargo", "cargo-xwin", "clang", "lld"],
        _ => Vec::new(),
    };
    let path = std::env::var_os("PATH").unwrap_or_default();
    let found = |name: &str| -> bool {
        let alts: &[&str] = match name {
            "lld" => &["lld", "ld.lld", "lld-link"],
            "clang" => &["clang", "clang-cl"],
            _ => &[],
        };
        let names: Vec<&str> = if alts.is_empty() { vec![name] } else { alts.to_vec() };
        std::env::split_paths(&path).any(|d| names.iter().any(|n| d.join(n).is_file())) || (name.starts_with("cargo") && crate::store::home().join(".cargo/bin").join(name).is_file())
    };
    let missing = needs.iter().copied().filter(|n| !found(n)).collect();
    (needs, missing)
}

/// The lines `--print-build <folder>` prints.
pub fn print_build(dir: &Path) -> String {
    let Some(f) = facts(dir) else { return format!("not a folder: {}\nresult: error", dir.display()) };
    let mut out = Vec::new();
    out.push(format!("kind: {}", f.kind));
    out.push(format!("workspace: {}", f.ws.strip_prefix(dir).map(|r| if r.as_os_str().is_empty() { ".".into() } else { r.display().to_string() }).unwrap_or_default()));
    out.push(format!("package: {}", f.package));
    out.push(format!("exe: {}", if f.exe.is_empty() { String::new() } else { format!("{}.exe", f.exe) }));
    let v = &f.verbs;
    out.push(format!(
        "start: {}{}{}{}{}",
        v.verb,
        if v.exe { " <exe>" } else { "" },
        if v.execute { " --execute" } else { "" },
        if v.console { " --console" } else { "" },
        if v.set { " --set" } else { "" }
    ));
    out.push(format!("commands: {}", v.verbs.join(" ")));
    out.push(format!("family: {}; prefix: {}; prefixes: {}", f.family, f.prefix, f.prefixes.join(" ")));
    out.push(format!("scripts: {}", f.scripts.join(", ")));
    for line in &f.recipe {
        out.push(format!("build: {}", line));
    }
    let (needs, missing) = lacking(&f);
    out.push(format!("tools: {}; lacking: {}", needs.join(", "), missing.join(", ")));
    let planned = planned(&f);
    out.push(format!("planned: {}", planned.first().map(|p| p.display().to_string()).unwrap_or_default()));
    let program = crate::plan::find_program(dir).or_else(|| planned.iter().find(|p| p.is_file()).cloned());
    out.push(format!("program: {}", program.as_ref().map(|p| p.display().to_string()).unwrap_or_default()));
    // (What can be done with it here: started as it is, built then started, or neither, and why.)
    let buildable = f.kind == "rust" && f.recipe.iter().any(|l| l.contains("cargo xwin")) && !f.recipe.iter().any(|l| l.starts_with("windows:"));
    let result = if program.is_some() {
        "ok: a program is there to start".to_string()
    } else if buildable {
        if missing.is_empty() {
            "ok: buildable here with cargo-xwin".to_string()
        } else {
            format!("buildable with cargo-xwin, lacking {}", missing.join(", "))
        }
    } else {
        match f.kind.as_str() {
            "rust" => "not here as its README builds it: a Windows build script of its own (cargo-xwin of the workspace alone would leave out what the script adds)".into(),
            "tool" => "not here: a research toolkit, no command that runs a title".into(),
            "cmake" => "not here: C/C++ built with Microsoft's compiler".into(),
            "python" => "not here: Python scripts that drive Windows tools".into(),
            "release" => "release only: no source; its release is what can be fetched".into(),
            _ => "nothing: no source and no program".into(),
        }
    };
    out.push(format!("result: {}", result));
    out.join("\n")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_checkout_read() {
        let t = std::env::temp_dir().join(format!("vl-source-{}", std::process::id()));
        let _ = fs::remove_dir_all(&t);
        let w = t.join("runtime");
        fs::create_dir_all(w.join("apps/sunset/src")).unwrap();
        fs::create_dir_all(w.join("crates/sunset-gpu/src")).unwrap();
        fs::create_dir_all(w.join("crates/sunset-hle/src")).unwrap();
        fs::write(w.join("Cargo.toml"), "[workspace]\nmembers = [\"apps/*\", \"crates/*\"]\n\n[profile.diag]\ninherits = \"release\"\n").unwrap();
        fs::write(w.join("apps/sunset/Cargo.toml"), "[package]\nname = \"sunset\"\n\n[[bin]]\nname = \"sunset\"\npath = \"src/main.rs\"\n").unwrap();
        fs::write(w.join("crates/sunset-gpu/Cargo.toml"), "[package]\nname = \"sunset-gpu\"\n").unwrap();
        fs::write(w.join("crates/sunset-hle/Cargo.toml"), "[package]\nname = \"sunset-hle\"\n").unwrap();
        fs::write(
            w.join("apps/sunset/src/main.rs"),
            "#[derive(Parser)]\nstruct Cli { #[command(subcommand)] cmd: Cmd }\n#[derive(Subcommand)]\nenum Cmd {\n    /// Run an Xbox Series title\n    Run(RunArgs),\n    Info { path: PathBuf },\n}\n#[derive(Args)]\nstruct RunArgs {\n    exe: PathBuf,\n    #[arg(long)]\n    execute: bool,\n    #[arg(long, value_parser = [\"series-x\", \"series-s\"])]\n    console: Option<String>,\n    #[arg(long = \"set\")]\n    sets: Vec<String>,\n}\nfn main() { let a = \"SUNSET_OUTPUT\"; let b = \"SUNSET_PANEL\"; let c = \"SUNSET_DATA_DIR\"; let d = \"SUNSET_WINDOW_MAX\"; }\n",
        )
        .unwrap();
        fs::write(t.join("README.md"), "# Sunset\n\n## Building\n\n```\ncd runtime\ncargo build --release -p sunset --offline\n```\n").unwrap();
        let f = facts(&t).unwrap();
        assert_eq!((f.kind.as_str(), f.package.as_str(), f.exe.as_str()), ("rust", "sunset", "sunset"));
        assert_eq!(f.verbs, Verbs { verbs: vec!["run".into(), "info".into()], verb: "run".into(), exe: true, execute: true, console: true, set: true });
        assert_eq!(f.recipe, vec![format!("cd runtime && cargo xwin build --release -p sunset --target {}", TARGET)]);
        assert_eq!((f.prefix.as_str(), f.family.as_str()), ("SUNSET", "victory"));
        assert_eq!(planned(&f), vec![w.join(format!("target/{}/release/sunset.exe", TARGET))]);
        let p = print_build(&t);
        assert!(p.contains("start: run <exe> --execute --console --set") && p.contains("result: "));
        // (A README and pictures only.)
        let r = t.join("release-only");
        fs::create_dir_all(&r).unwrap();
        fs::write(r.join("README.md"), "# A build\nDownload the release.").unwrap();
        fs::write(r.join("shot.png"), "x").unwrap();
        assert_eq!(facts(&r).unwrap().kind, "release");
        assert!(print_build(&r).contains("result: release only"));
        // (A command line read by hand.)
        let h = t.join("hand");
        fs::create_dir_all(h.join("src")).unwrap();
        fs::write(h.join("Cargo.toml"), "[package]\nname = \"hand\"\n").unwrap();
        fs::write(h.join("src/main.rs"), "fn main() { let a: Vec<String> = vec![]; match a.as_slice() { [cmd, exe] if cmd == \"play\" => {}, _ => {} } }").unwrap();
        let f = facts(&h).unwrap();
        assert_eq!((f.kind.as_str(), f.verbs.verb.as_str(), f.verbs.exe), ("rust", "play", true));
        assert_eq!(f.recipe, vec![format!("cargo xwin build --release --target {} -p hand", TARGET)]);
        let _ = fs::remove_dir_all(&t);
    }
}
