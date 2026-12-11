// The settings a fork's start scripts would set on Windows (scripts\play.ps1 and a wrapper such
// as play-nvidia.ps1), read out of their text. Under Proton the scripts cannot run, so what they
// set is taken from them: not by running PowerShell, but by reading the small part of it these
// scripts are written in:
//   $settings = @{ NAME = 'value'; ... }      a table of settings
//   $settings.NAME = 'value'                  one setting
//   if (...) { } elseif (...) { } else { }    conditions on the script's switches (-Safe,
//   switch ($kind) { 'amd' { } 'arc' { } }    -RayTracing, -SeriesS, -Smaller ...), on the card's
//                                             maker and memory and on the logical processors
//   $SeriesS = $true / $RayTracing = $false   what a script decides for a card (with the sentence
//   Write-Host '...'                          it says when it does)
//   $name = <condition>                       a condition kept under a name
//   & (Join-Path $PSScriptRoot 'play.ps1') …  the script it hands on to
// A condition is worked out from the launcher's own state (its ray tracing switch, its profile,
// the card it found, the processors). A setting under a condition it cannot work out, or whose
// value is worked out when the script runs, is not taken and listed with that condition, so the
// player can add it by hand. Functions and loops are passed over.

use std::collections::BTreeMap;
use std::path::{Path, PathBuf};

#[derive(Clone, Debug, PartialEq)]
pub enum V {
    B(bool),
    N(f64),
    S(String),
}
impl V {
    fn truth(&self) -> bool {
        match self {
            V::B(b) => *b,
            V::N(n) => *n != 0.0,
            V::S(s) => !s.is_empty(),
        }
    }
}

/// What the launcher knows that the scripts ask.
#[derive(Clone, Debug, Default)]
pub struct State {
    pub safe: bool,
    pub ray_tracing: bool,
    pub series_s: bool,
    pub smaller: bool,
    /// The card's maker as the scripts name it: nvidia, amd, arc ('' where none was found).
    pub kind: String,
    /// The card's own memory in GB (0 where not known).
    pub gb: f64,
    pub cores: usize,
}

#[derive(Clone, Debug, PartialEq)]
pub enum How {
    /// Always set.
    Taken,
    /// Set because its condition holds here.
    TakenIf,
    /// Its condition does not hold here.
    NotHere,
    /// Not taken: its condition, or its value, cannot be worked out here.
    NotTaken(String),
}

#[derive(Clone, Debug)]
pub struct Entry {
    pub name: String,
    pub value: String,
    pub script: String,
    pub line: usize,
    pub cond: String,
    pub how: How,
}

/// What a script decided for the card (Series S, no ray tracing), with the sentence it says.
#[derive(Clone, Debug, PartialEq)]
pub struct Decision {
    pub switch: String,
    pub value: bool,
    pub said: String,
    pub script: String,
}

#[derive(Clone, Debug, Default)]
pub struct Read {
    pub scripts: Vec<String>,
    pub entries: Vec<Entry>,
    pub decisions: Vec<Decision>,
    pub has_safe: bool,
    /// The program's command the scripts prepare with before a first start (`& $victory shaders
    /// (Split-Path -Parent $Exe)`: shaders, given the game's folder), where they have one.
    pub prepare: Option<String>,
}
impl Read {
    /// The settings in effect, in order: the last script's table first, overridden by the one
    /// that hands on to it (its table is given as -More, which wins).
    pub fn settings(&self) -> Vec<(String, String)> {
        let mut out: Vec<(String, String)> = Vec::new();
        for s in self.scripts.iter().rev() {
            for e in self.entries.iter().filter(|e| &e.script == s && matches!(e.how, How::Taken | How::TakenIf)) {
                out.retain(|(k, _)| k != &e.name);
                out.push((e.name.clone(), e.value.clone()));
            }
        }
        out
    }
}

/// The scripts of the fork whose program is `program`: scripts/ in the folder it belongs to (a
/// checkout, where it lies under target/) or beside it.
pub fn scripts_dir(program: &Path) -> Option<PathBuf> {
    let mut places = Vec::new();
    places.push(crate::plan::root_of(program).join("scripts"));
    if let Some(d) = program.parent() {
        places.push(d.join("scripts"));
    }
    places.into_iter().find(|d| d.join("play.ps1").is_file() || d.join("play-nvidia.ps1").is_file())
}

/// Which script the start begins with: the wrapper for the card's maker where the fork has one
/// (play-nvidia.ps1, play-amd.ps1, play-arc.ps1 or play-intel.ps1), else play-nvidia.ps1 (the
/// one the Windows launcher looks for first), else play.ps1.
pub fn first_script(dir: &Path, kind: &str) -> Option<PathBuf> {
    let mut names: Vec<String> = Vec::new();
    match kind {
        "amd" => names.push("play-amd.ps1".into()),
        "arc" => {
            names.push("play-arc.ps1".into());
            names.push("play-intel.ps1".into());
        }
        _ => {}
    }
    names.push("play-nvidia.ps1".into());
    names.push("play.ps1".into());
    names.into_iter().map(|n| dir.join(n)).find(|p| p.is_file())
}

pub fn read_fork(program: &Path, st: &State) -> Option<Read> {
    let dir = scripts_dir(program)?;
    let first = first_script(&dir, &st.kind)?;
    let mut r = Read::default();
    let mut vars = initial_vars(st);
    let mut file = first;
    for _ in 0..4 {
        let Ok(text) = std::fs::read_to_string(&file) else { break };
        let name = format!("scripts/{}", file.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default());
        r.scripts.push(name.clone());
        let next = read_script(&text, &name, &mut vars, &mut r);
        match next {
            Some(n) if !r.scripts.contains(&format!("scripts/{}", n)) => file = dir.join(n),
            _ => break,
        }
    }
    Some(r)
}

/// The variables a script asks that the launcher answers.
pub fn initial_vars(st: &State) -> BTreeMap<String, Option<V>> {
    let mut v: BTreeMap<String, Option<V>> = BTreeMap::new();
    let mut put = |k: &str, x: V| {
        v.insert(k.to_lowercase(), Some(x));
    };
    put("true", V::B(true));
    put("false", V::B(false));
    put("safe", V::B(st.safe));
    put("raytracing", V::B(st.ray_tracing));
    put("seriess", V::B(st.series_s));
    put("smaller", V::B(st.smaller));
    put("console", V::S(if st.series_s { "series-s".into() } else { String::new() }));
    put("kind", V::S(st.kind.clone()));
    put("gb", V::N(st.gb));
    put("cores", V::N(st.cores as f64));
    put("found", V::B(!st.kind.is_empty()));
    put("card", V::S("auto".into()));
    // (Switches the launcher does not offer: not given.)
    for k in ["oncard", "offcard", "ports", "prepare", "log", "fsr4k", "build"] {
        v.insert(k.into(), Some(if k == "fsr4k" || k == "build" { V::S(String::new()) } else { V::B(false) }));
    }
    v
}
/// Variables the launcher answers itself: a script's own way of working them out is passed over.
const ANSWERED: &[&str] = &["kind", "gb", "cores", "found", "card"];
/// The switches whose change by a script is a decision for the card.
const DECIDED: &[&str] = &["seriess", "raytracing", "safe", "smaller"];

// ---- The text, piece by piece ----

struct P<'a> {
    s: &'a [u8],
    i: usize,
    text: &'a str,
}
impl<'a> P<'a> {
    fn line(&self, at: usize) -> usize {
        self.s[..at.min(self.s.len())].iter().filter(|b| **b == b'\n').count() + 1
    }
    fn peek(&self) -> u8 {
        *self.s.get(self.i).unwrap_or(&0)
    }
    fn eof(&self) -> bool {
        self.i >= self.s.len()
    }
    /// Blanks, comments and (with `lines`) line ends and ';'.
    fn skip(&mut self, lines: bool) {
        while !self.eof() {
            let c = self.peek();
            if c == b' ' || c == b'\t' || c == b'\r' || (lines && (c == b'\n' || c == b';')) {
                self.i += 1;
            } else if c == b'`' && self.s.get(self.i + 1) == Some(&b'\n') {
                self.i += 2;
            } else if c == b'<' && self.s.get(self.i + 1) == Some(&b'#') {
                while !self.eof() && !(self.peek() == b'#' && self.s.get(self.i + 1) == Some(&b'>')) {
                    self.i += 1;
                }
                self.i += 2;
            } else if c == b'#' {
                while !self.eof() && self.peek() != b'\n' {
                    self.i += 1;
                }
            } else {
                break;
            }
        }
    }
    fn word_at(&self, w: &str) -> bool {
        let e = self.i + w.len();
        e <= self.s.len() && self.s[self.i..e].eq_ignore_ascii_case(w.as_bytes()) && self.s.get(e).map(|c| !(c.is_ascii_alphanumeric() || *c == b'_' || *c == b'-')).unwrap_or(true)
    }
    /// From an opening bracket to its closing one (strings and comments inside are passed
    /// over): the text between.
    fn group(&mut self) -> Option<(usize, usize)> {
        let open = self.peek();
        let close = match open {
            b'(' => b')',
            b'{' => b'}',
            b'[' => b']',
            _ => return None,
        };
        let start = self.i + 1;
        let mut depth = 0i32;
        while !self.eof() {
            let c = self.peek();
            if c == b'\'' || c == b'"' {
                self.string();
                continue;
            }
            if c == b'#' && self.i > 0 && matches!(self.s[self.i - 1], b' ' | b'\t' | b'\n' | b';' | b'{') {
                while !self.eof() && self.peek() != b'\n' {
                    self.i += 1;
                }
                continue;
            }
            if c == open {
                depth += 1;
            } else if c == close {
                depth -= 1;
                if depth == 0 {
                    self.i += 1;
                    return Some((start, self.i - 1));
                }
            }
            self.i += 1;
        }
        None
    }
    fn string(&mut self) -> String {
        let q = self.peek();
        self.i += 1;
        let mut out = Vec::new();
        while !self.eof() {
            let c = self.peek();
            if c == q {
                if self.s.get(self.i + 1) == Some(&q) {
                    out.push(q);
                    self.i += 2;
                    continue;
                }
                self.i += 1;
                break;
            }
            if q == b'"' && c == b'`' {
                self.i += 1;
            }
            out.push(self.peek());
            self.i += 1;
        }
        String::from_utf8_lossy(&out).into_owned()
    }
    /// To the end of the statement (a line end or ';' outside brackets and strings).
    fn rest(&mut self) -> (usize, usize) {
        let start = self.i;
        while !self.eof() {
            let c = self.peek();
            match c {
                b'\n' | b';' => break,
                b'\'' | b'"' => {
                    self.string();
                }
                b'(' | b'{' | b'[' => {
                    if self.group().is_none() {
                        break;
                    }
                }
                b'#' => break,
                b'`' if self.s.get(self.i + 1) == Some(&b'\n') => self.i += 2,
                b'}' => break,
                _ => self.i += 1,
            }
        }
        (start, self.i)
    }
    fn ident(&mut self) -> String {
        let st = self.i;
        while !self.eof() && (self.peek().is_ascii_alphanumeric() || self.peek() == b'_') {
            self.i += 1;
        }
        self.text[st..self.i].to_string()
    }
}

/// One condition of a branch: its text and what it comes to here (None: cannot be worked out).
#[derive(Clone)]
struct Cond {
    text: String,
    value: Option<bool>,
}

fn read_script(text: &str, name: &str, vars: &mut BTreeMap<String, Option<V>>, r: &mut Read) -> Option<String> {
    let mut p = P { s: text.as_bytes(), i: 0, text };
    // The parameters: switches are false unless the launcher says otherwise; a value given in
    // the param block is the default.
    p.skip(true);
    let mut next = None;
    block(&mut p, name, vars, r, &mut Vec::new(), &mut next, usize::MAX);
    next
}

fn conds_value(c: &[Cond]) -> Option<bool> {
    let mut all = true;
    for x in c {
        match x.value {
            Some(false) => return Some(false),
            Some(true) => {}
            None => all = false,
        }
    }
    if all {
        Some(true)
    } else {
        None
    }
}

fn block(p: &mut P, name: &str, vars: &mut BTreeMap<String, Option<V>>, r: &mut Read, conds: &mut Vec<Cond>, next: &mut Option<String>, end: usize) {
    let mut said = String::new();
    loop {
        p.skip(true);
        if p.eof() || p.i >= end || p.peek() == b'}' {
            return;
        }
        let at = p.i;
        if p.word_at("param") {
            p.i += 5;
            p.skip(false);
            if let Some((a, b)) = p.group() {
                let body = &p.text[a..b];
                r.has_safe |= body.to_lowercase().contains("[switch]$safe");
                // (A parameter not answered by the launcher: its default, or nothing.)
                for (i, _) in body.match_indices('$') {
                    let n: String = body[i + 1..].chars().take_while(|c| c.is_ascii_alphanumeric() || *c == '_').collect();
                    let k = n.to_lowercase();
                    if !n.is_empty() && !vars.contains_key(&k) {
                        let after = body[i + 1 + n.len()..].trim_start();
                        let v = if let Some(rest) = after.strip_prefix('=') {
                            let rest = rest.trim_start();
                            if let Some(q) = rest.strip_prefix('\'') { Some(V::S(q.split('\'').next().unwrap_or("").to_string())) } else { None }
                        } else if body[..i].to_lowercase().ends_with("[switch]") {
                            Some(V::B(false))
                        } else {
                            Some(V::S(String::new()))
                        };
                        vars.insert(k, v);
                    }
                }
            }
            continue;
        }
        if p.word_at("function") {
            p.rest_until_block();
            continue;
        }
        if p.word_at("foreach") || p.word_at("while") || p.word_at("for") || p.word_at("catch") || p.word_at("finally") {
            p.rest_until_block();
            continue;
        }
        if p.word_at("try") {
            p.i += 3;
            p.skip(true);
            if p.peek() == b'{' {
                let (a, b) = p.group().unwrap_or((p.i, p.i));
                let mut q = P { s: p.s, i: a, text: p.text };
                block(&mut q, name, vars, r, conds, next, b);
            }
            continue;
        }
        if p.word_at("if") {
            if_chain(p, name, vars, r, conds, next);
            continue;
        }
        if p.word_at("switch") {
            p.i += 6;
            p.skip(false);
            let Some((a, b)) = p.group() else { continue };
            let subject = p.text[a..b].trim().to_string();
            let subject_v = eval(&subject, vars);
            p.skip(true);
            let Some((ba, bb)) = p.group() else { continue };
            let mut q = P { s: p.s, i: ba, text: p.text };
            loop {
                q.skip(true);
                if q.i >= bb {
                    break;
                }
                let label = if q.peek() == b'\'' || q.peek() == b'"' { q.string() } else { q.ident() };
                q.skip(false);
                let Some((ca, cb)) = q.group() else { break };
                let text = format!("{} -eq '{}'", subject, label);
                let value = if label.eq_ignore_ascii_case("default") {
                    None
                } else {
                    subject_v.clone().map(|v| matches!(v, V::S(s) if s.eq_ignore_ascii_case(&label)))
                };
                conds.push(Cond { text, value });
                let mut c = P { s: p.s, i: ca, text: p.text };
                block(&mut c, name, vars, r, conds, next, cb);
                conds.pop();
            }
            continue;
        }
        if p.peek() == b'&' {
            let (a, b) = p.rest();
            let stmt = &p.text[a..b];
            // (The program run with a command of its own and the game's folder: its preparation.)
            let words: Vec<&str> = stmt.split_whitespace().collect();
            if words.len() >= 3 && words[0] == "&" && words[1].eq_ignore_ascii_case("$victory") && stmt.contains("Split-Path -Parent $Exe") {
                let verb = words[2];
                if verb.chars().all(|c| c.is_ascii_lowercase() || c == '-') && verb != "run" && verb != "play" && r.prepare.is_none() {
                    r.prepare = Some(verb.to_string());
                }
            }
            if let Some(i) = stmt.find("$PSScriptRoot") {
                if let Some(q) = stmt[i..].split('\'').nth(1) {
                    if q.to_lowercase().ends_with(".ps1") && conds_value(conds) != Some(false) {
                        *next = Some(q.to_string());
                    }
                }
            }
            continue;
        }
        if p.word_at("write-host") {
            p.i += 10;
            p.skip(false);
            if p.peek() == b'\'' {
                said = p.string();
            }
            p.rest();
            continue;
        }
        if p.peek() == b'$' {
            p.i += 1;
            let var = p.ident();
            let lower = var.to_lowercase();
            // $settings.NAME = value  /  $settings = @{ ... }
            if lower == "settings" && p.peek() == b'.' {
                p.i += 1;
                let key = p.ident();
                p.skip(false);
                if p.peek() == b'=' {
                    p.i += 1;
                    p.skip(false);
                    let line = p.line(at);
                    let (vs, ve) = p.rest();
                    add(r, name, line, &key, p.text[vs..ve].trim(), conds);
                } else {
                    p.rest();
                }
                continue;
            }
            p.skip(false);
            if p.peek() == b'=' && p.s.get(p.i + 1) != Some(&b'=') {
                p.i += 1;
                p.skip(false);
                if lower == "settings" && p.peek() == b'@' {
                    p.i += 1;
                    if let Some((a, b)) = p.group() {
                        table(p.text, a, b, p, r, name, conds);
                    }
                    continue;
                }
                let (vs, ve) = p.rest();
                let value_text = p.text[vs..ve].trim().to_string();
                if ANSWERED.contains(&lower.as_str()) {
                    continue;
                }
                let here = conds_value(conds);
                if DECIDED.contains(&lower.as_str()) {
                    if here == Some(true) {
                        if let Some(V::B(b)) = eval(&value_text, vars) {
                            vars.insert(lower.clone(), Some(V::B(b)));
                            r.decisions.push(Decision { switch: var.clone(), value: b, said: said.clone(), script: name.to_string() });
                        }
                    }
                    continue;
                }
                // (A condition kept under a name, or anything else: known where it can be
                // worked out and holds unconditionally.)
                let v = if here == Some(true) { eval(&value_text, vars) } else { None };
                vars.insert(lower, v);
                continue;
            }
            p.rest();
            continue;
        }
        p.rest();
        if p.i == at {
            p.i += 1;
        }
    }
}

impl P<'_> {
    /// Passes over a statement with a block (a function, a loop): to the end of its block.
    fn rest_until_block(&mut self) {
        while !self.eof() && self.peek() != b'{' && self.peek() != b'\n' {
            if self.peek() == b'(' {
                self.group();
                continue;
            }
            self.i += 1;
        }
        self.skip(false);
        if self.peek() == b'{' {
            self.group();
        }
    }
}

fn if_chain(p: &mut P, name: &str, vars: &mut BTreeMap<String, Option<V>>, r: &mut Read, conds: &mut Vec<Cond>, next: &mut Option<String>) {
    let mut before: Vec<Cond> = Vec::new();
    p.i += 2;
    loop {
        p.skip(false);
        let Some((a, b)) = p.group() else { return };
        let text = p.text[a..b].trim().to_string();
        let value = eval(&text, vars).map(|v| v.truth());
        p.skip(true);
        let Some((ba, bb)) = p.group() else { return };
        let pushed = before.len() + 1;
        for c in &before {
            conds.push(c.clone());
        }
        conds.push(Cond { text: text.clone(), value });
        let mut q = P { s: p.s, i: ba, text: p.text };
        block(&mut q, name, vars, r, conds, next, bb);
        for _ in 0..pushed {
            conds.pop();
        }
        before.push(Cond { text: format!("-not ({})", text), value: value.map(|v| !v) });
        // elseif / else
        let save = p.i;
        p.skip(true);
        if p.word_at("elseif") {
            p.i += 6;
            continue;
        }
        if p.word_at("else") {
            p.i += 4;
            p.skip(true);
            let Some((ea, eb)) = p.group() else { return };
            let n = before.len();
            for c in &before {
                conds.push(c.clone());
            }
            let mut q = P { s: p.s, i: ea, text: p.text };
            block(&mut q, name, vars, r, conds, next, eb);
            for _ in 0..n {
                conds.pop();
            }
            return;
        }
        p.i = save;
        return;
    }
}

/// The entries of a table @{ NAME = value; ... }.
fn table(text: &str, a: usize, b: usize, outer: &P, r: &mut Read, name: &str, conds: &[Cond]) {
    let mut q = P { s: text.as_bytes(), i: a, text };
    loop {
        q.skip(true);
        if q.i >= b {
            break;
        }
        let at = q.i;
        let key = if q.peek() == b'\'' || q.peek() == b'"' { q.string() } else { q.ident() };
        q.skip(false);
        if key.is_empty() || q.peek() != b'=' {
            q.rest();
            if q.i == at {
                q.i += 1;
            }
            continue;
        }
        q.i += 1;
        q.skip(false);
        let (vs, ve) = q.rest();
        add(r, name, outer.line(at), &key, text[vs..ve.min(b)].trim(), conds);
    }
}

fn add(r: &mut Read, script: &str, line: usize, key: &str, value_text: &str, conds: &[Cond]) {
    let literal = literal(value_text);
    let cond = conds.iter().map(|c| c.text.clone()).collect::<Vec<_>>().join(" -and ");
    let here = conds_value(conds);
    let how = match (here, &literal) {
        (Some(false), _) => How::NotHere,
        (None, _) => How::NotTaken(cond.clone()),
        (Some(true), None) => How::NotTaken(format!("= {}", value_text)),
        (Some(true), Some(_)) if conds.is_empty() => How::Taken,
        (Some(true), Some(_)) => How::TakenIf,
    };
    r.entries.push(Entry { name: key.to_string(), value: literal.unwrap_or_else(|| value_text.to_string()), script: script.to_string(), line, cond, how });
}

/// A value written as it is: 'text', "text" without $, or a number.
fn literal(t: &str) -> Option<String> {
    let t = t.trim();
    if t.len() >= 2 && t.starts_with('\'') && t.ends_with('\'') {
        return Some(t[1..t.len() - 1].replace("''", "'"));
    }
    if t.len() >= 2 && t.starts_with('"') && t.ends_with('"') && !t.contains('$') && !t.contains('`') {
        return Some(t[1..t.len() - 1].to_string());
    }
    if !t.is_empty() && t.parse::<f64>().is_ok() {
        return Some(t.to_string());
    }
    None
}

// ---- Conditions: -not, -and, -or, comparisons, ( ), $variables, literals ----

#[derive(Clone, Debug, PartialEq)]
enum T {
    Var(String),
    Lit(V),
    Op(String),
    Open,
    Close,
}

fn tokens(s: &str) -> Option<Vec<T>> {
    let b = s.as_bytes();
    let mut i = 0;
    let mut out = Vec::new();
    while i < b.len() {
        let c = b[i];
        if c.is_ascii_whitespace() {
            i += 1;
        } else if c == b'(' {
            out.push(T::Open);
            i += 1;
        } else if c == b')' {
            out.push(T::Close);
            i += 1;
        } else if c == b'!' {
            out.push(T::Op("-not".into()));
            i += 1;
        } else if c == b'$' {
            let st = i + 1;
            i += 1;
            while i < b.len() && (b[i].is_ascii_alphanumeric() || b[i] == b'_') {
                i += 1;
            }
            // (A method or a property of it: not this part of the language.)
            if i < b.len() && (b[i] == b'.' || b[i] == b'[') {
                return None;
            }
            out.push(T::Var(s[st..i].to_lowercase()));
        } else if c == b'-' && i + 1 < b.len() && b[i + 1].is_ascii_alphabetic() {
            let st = i;
            i += 1;
            while i < b.len() && b[i].is_ascii_alphabetic() {
                i += 1;
            }
            let op = s[st..i].to_lowercase();
            if !["-not", "-and", "-or", "-eq", "-ne", "-ge", "-gt", "-le", "-lt"].contains(&op.as_str()) {
                return None;
            }
            out.push(T::Op(op));
        } else if c == b'\'' || c == b'"' {
            let q = c;
            let st = i + 1;
            i += 1;
            while i < b.len() && b[i] != q {
                i += 1;
            }
            let v = &s[st..i.min(s.len())];
            if q == b'"' && v.contains('$') {
                return None;
            }
            out.push(T::Lit(V::S(v.to_string())));
            i += 1;
        } else if c.is_ascii_digit() {
            let st = i;
            while i < b.len() && (b[i].is_ascii_digit() || b[i] == b'.') {
                i += 1;
            }
            out.push(T::Lit(V::N(s[st..i].parse().ok()?)));
        } else {
            return None;
        }
    }
    Some(out)
}

/// What a condition comes to here (None: it cannot be worked out).
pub fn eval(s: &str, vars: &BTreeMap<String, Option<V>>) -> Option<V> {
    let t = tokens(s)?;
    let mut i = 0;
    let v = or(&t, &mut i, vars)?;
    (i == t.len()).then_some(v)
}
fn or(t: &[T], i: &mut usize, vars: &BTreeMap<String, Option<V>>) -> Option<V> {
    let mut a = and(t, i, vars)?;
    while t.get(*i) == Some(&T::Op("-or".into())) {
        *i += 1;
        let b = and(t, i, vars)?;
        a = V::B(a.truth() || b.truth());
    }
    Some(a)
}
fn and(t: &[T], i: &mut usize, vars: &BTreeMap<String, Option<V>>) -> Option<V> {
    let mut a = not(t, i, vars)?;
    while t.get(*i) == Some(&T::Op("-and".into())) {
        *i += 1;
        let b = not(t, i, vars)?;
        a = V::B(a.truth() && b.truth());
    }
    Some(a)
}
fn not(t: &[T], i: &mut usize, vars: &BTreeMap<String, Option<V>>) -> Option<V> {
    if t.get(*i) == Some(&T::Op("-not".into())) {
        *i += 1;
        return Some(V::B(!not(t, i, vars)?.truth()));
    }
    cmp(t, i, vars)
}
fn cmp(t: &[T], i: &mut usize, vars: &BTreeMap<String, Option<V>>) -> Option<V> {
    let a = primary(t, i, vars)?;
    if let Some(T::Op(op)) = t.get(*i) {
        if ["-eq", "-ne", "-ge", "-gt", "-le", "-lt"].contains(&op.as_str()) {
            let op = op.clone();
            *i += 1;
            let b = primary(t, i, vars)?;
            let num = |v: &V| match v {
                V::N(n) => Some(*n),
                V::S(s) => s.parse().ok(),
                V::B(b) => Some(if *b { 1.0 } else { 0.0 }),
            };
            return Some(V::B(match op.as_str() {
                "-eq" | "-ne" => {
                    let same = match (&a, &b) {
                        (V::S(x), V::S(y)) => x.eq_ignore_ascii_case(y),
                        _ => num(&a)? == num(&b)?,
                    };
                    if op == "-eq" { same } else { !same }
                }
                "-ge" => num(&a)? >= num(&b)?,
                "-gt" => num(&a)? > num(&b)?,
                "-le" => num(&a)? <= num(&b)?,
                _ => num(&a)? < num(&b)?,
            }));
        }
    }
    Some(a)
}
fn primary(t: &[T], i: &mut usize, vars: &BTreeMap<String, Option<V>>) -> Option<V> {
    match t.get(*i)? {
        T::Open => {
            *i += 1;
            let v = or(t, i, vars)?;
            if t.get(*i) != Some(&T::Close) {
                return None;
            }
            *i += 1;
            Some(v)
        }
        T::Var(n) => {
            *i += 1;
            vars.get(n).cloned().flatten()
        }
        T::Lit(v) => {
            *i += 1;
            Some(v.clone())
        }
        _ => None,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    // A wrapper and the script it hands on to, written in the forms the forks' scripts use.
    const WRAPPER: &str = r#"
# Starts the title with the settings for the card found.
param(
    [string]$Exe = $env:VICTORY_GAME_EXE,
    [switch]$SeriesS, [switch]$RayTracing, [switch]$Smaller, [switch]$Safe,
    [switch]$OnCard, [switch]$OffCard,
    [ValidateSet('auto', 'nvidia', 'amd', 'arc')][string]$Card = 'auto',
    [switch]$Ports,
    [hashtable]$More = @{}
)
if (-not $Exe -or -not (Test-Path -LiteralPath $Exe -PathType Leaf)) { throw "No executable" }
function Get-Card {
    $best = $null
    try { foreach ($k in Get-ChildItem 'HKLM:\x') { $settings.VICTORY_IN_FUNCTION = '1' } } catch { }
    $best
}
$found = Get-Card
$gb = if ($found) { $found.bytes / 1GB } else { 0 }
$kind = if ($Card -ne 'auto') { $Card } else { 'nvidia' }
$cores = [Environment]::ProcessorCount
$settings = @{
    VICTORY_PIPELINE_BOOK       = '1'      # a comment
    VICTORY_WINDOW_MAX          = '2560x1440' # the window
    # a comment line
    VICTORY_PANEL = '1'; VICTORY_NUMBER = 3
}
if ($gb -ge 20) {
    $settings.VICTORY_CARD_BUFFERS_MB     = '4096'
} elseif ($gb -ge 12) {
    $settings.VICTORY_CARD_BUFFERS_MB     = '2048'
} elseif ($gb -gt 0) {
    $settings.VICTORY_CARD_BUFFERS_MB     = '768'
}
if ($cores -ge 16) {
    $settings.VICTORY_LAND_THREADS = '6'
}
switch ($kind) {
    'amd' {
        $settings.VICTORY_D3D12_DRED = 'light'
        if ($Ports) {
            $settings.VICTORY_PORT_CONSTANTS   = '1'
        }
    }
    'arc' {
        $settings.VICTORY_D3D12_BACKGROUND = '0'  # off
        if (-not $SeriesS) { Write-Host 'Intel Arc: started as Series S (the only profile).'; $SeriesS = $true }
        if ($RayTracing) { Write-Host 'Intel Arc: ray tracing is not started.'; $RayTracing = $false }
    }
}
if ([Environment]::OSVersion.Version.Build -lt 22000) { $settings.VICTORY_WINDOWS10 = '1' }
if ($Smaller -and -not $SeriesS) {
    $settings.VICTORY_OUTPUT       = '2560x1440'
}
$onCardByItself = $kind -eq 'nvidia' -and $gb -ge 20 -and $RayTracing -and -not $Safe
if (($OnCard -or $onCardByItself) -and -not $OffCard) {
    $settings.VICTORY_LAND_NOT_WC_KB = '1024'
    if (-not $OnCard) { Write-Host 'stays on the card' }
}
foreach ($k in $More.Keys) { $settings[$k] = $More[$k] }
$settings.VICTORY_FROM_ENV = $env:SOMETHING
$console = if ($SeriesS) { 'series-s' } else { '' }
& (Join-Path $PSScriptRoot 'play.ps1') -Exe $Exe -Safe:$Safe -RayTracing:$RayTracing -More $settings -Console $console
"#;
    const PLAY: &str = r#"
param(
    [Parameter(Mandatory)][string]$Exe,
    [switch]$Safe,
    [switch]$RayTracing,
    [ValidateSet('quality', 'balanced', 'performance')][string]$Fsr4K,
    [hashtable]$More = @{},
    [ValidateSet('', 'series-x', 'series-s')][string]$Console = ''
)
$settings = @{
    VICTORY_TEXTURE_NO_WAIT = '1'; VICTORY_RELAY = '2'
    VICTORY_PANEL = '0'; VICTORY_AMBIENT = '0.8'
}
if ($Safe) {
    $settings.VICTORY_UNDER_WIDE = '0'; $settings.VICTORY_LAND_ECHO = '0'
} else {
    $settings.VICTORY_THIN = '1'; $settings.VICTORY_JOIN_PARTS = '8'
}
if ($RayTracing) { $settings.VICTORY_BVH_BUILDER = '1'; $settings.VICTORY_KEEP_ON_CARD = '0' }
if ($Fsr4K) { $settings.VICTORY_FSR_4K = $Fsr4K.ToLowerInvariant() }
foreach ($k in $More.Keys) { $settings[$k] = $More[$k] }
try {
    if ($Prepare) {
        & $victory shaders (Split-Path -Parent $Exe)
    }
    if ($Console) { & $victory run $Exe --execute --console $Console } else { & $victory run $Exe --execute }
} finally { Pop-Location }
"#;

    fn run(st: State) -> Read {
        let dir = std::env::temp_dir().join(format!("vl-scripts-{}-{}-{}", std::process::id(), st.kind, st.ray_tracing));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(dir.join("scripts")).unwrap();
        std::fs::write(dir.join("scripts/play-nvidia.ps1"), WRAPPER).unwrap();
        std::fs::write(dir.join("scripts/play.ps1"), PLAY).unwrap();
        std::fs::write(dir.join("victory.exe"), b"MZ").unwrap();
        let r = read_fork(&dir.join("victory.exe"), &st).unwrap();
        let _ = std::fs::remove_dir_all(&dir);
        r
    }
    fn get<'a>(r: &'a Read, n: &str) -> Vec<&'a Entry> {
        r.entries.iter().filter(|e| e.name == n).collect()
    }
    fn setting(r: &Read, n: &str) -> Option<String> {
        r.settings().into_iter().find(|(k, _)| k == n).map(|(_, v)| v)
    }

    #[test]
    fn nvidia_with_ray_tracing() {
        let r = run(State { ray_tracing: true, kind: "nvidia".into(), gb: 24.0, cores: 16, ..Default::default() });
        assert_eq!(r.scripts, vec!["scripts/play-nvidia.ps1".to_string(), "scripts/play.ps1".to_string()]);
        assert!(r.has_safe);
        assert_eq!(setting(&r, "VICTORY_PIPELINE_BOOK").as_deref(), Some("1"));
        assert_eq!(setting(&r, "VICTORY_NUMBER").as_deref(), Some("3"));
        assert_eq!(setting(&r, "VICTORY_CARD_BUFFERS_MB").as_deref(), Some("4096"));
        assert_eq!(setting(&r, "VICTORY_LAND_THREADS").as_deref(), Some("6"));
        assert_eq!(setting(&r, "VICTORY_LAND_NOT_WC_KB").as_deref(), Some("1024"));
        assert_eq!(setting(&r, "VICTORY_BVH_BUILDER").as_deref(), Some("1"));
        assert_eq!(setting(&r, "VICTORY_THIN").as_deref(), Some("1"));
        assert_eq!(setting(&r, "VICTORY_UNDER_WIDE"), None);
        // (The wrapper's table is given as -More and wins over play.ps1's own.)
        assert_eq!(setting(&r, "VICTORY_PANEL").as_deref(), Some("1"));
        assert_eq!(setting(&r, "VICTORY_D3D12_DRED"), None);
        assert!(get(&r, "VICTORY_IN_FUNCTION").is_empty(), "a function is not run");
        assert!(matches!(get(&r, "VICTORY_WINDOWS10")[0].how, How::NotTaken(_)), "a condition that cannot be worked out");
        assert!(matches!(get(&r, "VICTORY_FROM_ENV")[0].how, How::NotTaken(_)), "a value worked out when it runs");
        assert_eq!(get(&r, "VICTORY_FSR_4K")[0].how, How::NotHere);
        assert_eq!(get(&r, "VICTORY_CARD_BUFFERS_MB").iter().filter(|e| e.how == How::TakenIf).count(), 1);
        assert_eq!(get(&r, "VICTORY_PIPELINE_BOOK")[0].how, How::Taken);
        assert!(r.decisions.is_empty());
        assert_eq!(r.prepare.as_deref(), Some("shaders"), "the scripts' preparation, whatever its condition");
    }

    #[test]
    fn intel_arc_takes_series_s_and_no_ray_tracing() {
        let r = run(State { ray_tracing: true, kind: "arc".into(), gb: 12.0, cores: 8, ..Default::default() });
        assert_eq!(r.decisions.len(), 2);
        assert_eq!((r.decisions[0].switch.as_str(), r.decisions[0].value), ("SeriesS", true));
        assert_eq!(r.decisions[0].said, "Intel Arc: started as Series S (the only profile).");
        assert_eq!((r.decisions[1].switch.as_str(), r.decisions[1].value), ("RayTracing", false));
        assert_eq!(setting(&r, "VICTORY_D3D12_BACKGROUND").as_deref(), Some("0"));
        assert_eq!(setting(&r, "VICTORY_CARD_BUFFERS_MB").as_deref(), Some("2048"));
        assert_eq!(setting(&r, "VICTORY_LAND_THREADS"), None);
        // (Ray tracing is off from the wrapper's decision on, in play.ps1 too.)
        assert_eq!(setting(&r, "VICTORY_BVH_BUILDER"), None);
        assert_eq!(setting(&r, "VICTORY_LAND_NOT_WC_KB"), None);
    }

    #[test]
    fn conditions() {
        let mut v = initial_vars(&State { kind: "amd".into(), gb: 8.0, cores: 12, ..Default::default() });
        v.insert("x".into(), None);
        assert_eq!(eval("$kind -eq 'AMD' -and $gb -gt 0", &v), Some(V::B(true)));
        assert_eq!(eval("-not ($cores -ge 16) -or $Safe", &v), Some(V::B(true)));
        assert_eq!(eval("!$Safe", &v), Some(V::B(true)));
        assert_eq!(eval("$x", &v), None);
        assert_eq!(eval("$Exe.Length -gt 0", &v), None);
        assert_eq!(eval("(Test-Path 'a')", &v), None);
        assert_eq!(eval("\"$kind\" -eq 'amd'", &v), None);
    }
}
