// The car radio of a Palmline runtime (its docs/radio.md): the part "Radio" of PLAY, as the
// Windows launcher's launcher-radio.ps1 has it. Here what needs no window: the stations counted
// as the runtime counts them, a new station's name checked and its folders made, the switches a
// start passes, and the part's texts. The part itself is drawn in radio_ui.rs.
//
// - The runtime has the radio where its program names <NAME>_RADIO_DJ_EVERY (plan::scan).
// - A station is a folder of the radio folder whose name does not begin with _ or .; its songs
//   are the MP3, OGG, FLAC, WAV and M4A/AAC files in it and in folders below it (8 levels at
//   most; folders and files whose names begin with _ or . are left out); its DJ clips and
//   jingles are those directly in _dj and _jingles. A folder without songs is listed, marked:
//   the runtime passes it over.
// - The settings (Config: radio_on, radio_volume, radio_dj_every, radio_key, radio_game_radio)
//   are passed as <NAME>_RADIO, _RADIO_VOLUME, _RADIO_DJ_EVERY, _RADIO_KEY and _RADIO_GAME_RADIO,
//   each only where it is not the runtime's default.
// - The spoken DJ (radio_dj_voice, radio_piper, radio_voices), where the runtime's program names
//   <NAME>_RADIO_DJ_VOICE: passed as _RADIO_DJ_VOICE (auto, de, en; off: nothing), _RADIO_PIPER
//   and _RADIO_VOICES (where set; else the runtime looks in _voice of the radio folder).
// Nothing is written by looking: folders are made only on a click.

use crate::store::Config;
use std::path::{Path, PathBuf};

/// The file kinds the runtime plays, by extension (lower case).
pub const KINDS: &[&str] = &["mp3", "ogg", "oga", "flac", "wav", "m4a", "mp4", "aac"];
/// How deep below a station's folder songs are counted.
const DEPTH: u32 = 8;
/// Counting stops after so many files of a station: a whole disk named by mistake is not read through.
pub const MOST: usize = 200_000;
/// The keys offered (a name as the runtime's controls.ini writes it; "." is its own).
pub const KEYS: &[&str] = &[".", "Comma", "F10", "F11", "F12", "Insert", "Home", "End", "PageUp", "PageDown", "Num0", "NumAdd", "NumSubtract", "NumMultiply", "NumDivide"];
pub const VOLUME: u32 = 70;
pub const DJ_EVERY: u32 = 2;

/// One folder of the radio folder.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Station {
    pub name: String,
    pub dir: PathBuf,
    pub songs: usize,
    pub dj: usize,
    pub jingles: usize,
    /// Counting stopped at MOST files.
    pub cut: bool,
}

fn skipped(name: &str) -> bool {
    name.starts_with('_') || name.starts_with('.')
}
/// Whether a file of this name is played: a kind the runtime reads, not a name left out.
pub fn playable(name: &str) -> bool {
    if skipped(name) {
        return false;
    }
    match name.rsplit_once('.') {
        Some((stem, ext)) if !stem.is_empty() => KINDS.iter().any(|k| ext.eq_ignore_ascii_case(k)),
        _ => false,
    }
}

fn count_songs(dir: &Path) -> (usize, bool) {
    let (mut songs, mut seen) = (0usize, 0usize);
    let mut todo = vec![(dir.to_path_buf(), 0u32)];
    while let Some((d, depth)) = todo.pop() {
        let Ok(read) = std::fs::read_dir(&d) else { continue };
        for e in read.flatten() {
            let Some(name) = e.file_name().to_str().map(str::to_owned) else { continue };
            // (A link is followed as the runtime follows it.)
            let is_dir = e.path().is_dir();
            if is_dir {
                if !skipped(&name) && depth < DEPTH {
                    todo.push((e.path(), depth + 1));
                }
            } else {
                seen += 1;
                if playable(&name) {
                    songs += 1;
                }
                if seen >= MOST {
                    return (songs, true);
                }
            }
        }
    }
    (songs, false)
}

fn count_clips(dir: &Path) -> usize {
    let Ok(read) = std::fs::read_dir(dir) else { return 0 };
    read.flatten().filter(|e| e.path().is_file() && e.file_name().to_str().is_some_and(playable)).count()
}

/// The folders of `root` that may be stations, by name (case left aside). None for a folder that
/// is not there.
pub fn stations(root: &Path) -> Vec<Station> {
    let Ok(read) = std::fs::read_dir(root) else { return Vec::new() };
    let mut out: Vec<Station> = read
        .flatten()
        .filter(|e| e.path().is_dir())
        .filter_map(|e| {
            let name = e.file_name().to_str()?.to_owned();
            if skipped(&name) {
                return None;
            }
            let dir = e.path();
            let (songs, cut) = count_songs(&dir);
            Some(Station { songs, cut, dj: count_clips(&dir.join("_dj")), jingles: count_clips(&dir.join("_jingles")), name, dir })
        })
        .collect();
    out.sort_by_key(|s| s.name.to_lowercase());
    out
}

/// What is wrong with `name` for a station's folder, as the key of its text (None: nothing). The
/// folder is read by a Windows program: Windows' rules for names hold.
pub fn name_fault(name: &str) -> Option<&'static str> {
    if name.is_empty() {
        return Some("radioNewEmpty");
    }
    let upper = name.split('.').next().unwrap_or("").to_ascii_uppercase();
    let reserved = ["CON", "PRN", "AUX", "NUL"].contains(&upper.as_str()) || ((upper.starts_with("COM") || upper.starts_with("LPT")) && upper.len() == 4 && upper.as_bytes()[3].is_ascii_digit() && upper.as_bytes()[3] != b'0');
    if name.chars().any(|ch| "\\/:*?\"<>|".contains(ch) || ch.is_control()) || name.ends_with('.') || name.ends_with(' ') || name.chars().count() > 120 || reserved {
        return Some("radioNewBad");
    }
    if skipped(name) {
        return Some("radioNewSkipped");
    }
    None
}

/// A new station `name` in `root`, with _dj and _jingles in it: its folder, or the key of the
/// text that says why not (and the error's words).
pub fn make_station(root: &Path, name: &str) -> Result<PathBuf, (&'static str, String)> {
    let name = name.trim();
    if let Some(k) = name_fault(name) {
        return Err((k, String::new()));
    }
    let dir = root.join(name);
    if dir.exists() {
        return Err(("radioNewExists", String::new()));
    }
    for sub in ["_dj", "_jingles"] {
        std::fs::create_dir_all(dir.join(sub)).map_err(|e| ("radioNewFailed", e.to_string()))?;
    }
    Ok(dir)
}

/// A key as it is given in the settings: one of the names, '.', ',' or 0x and two hex digits.
pub fn key_ok(k: &str) -> bool {
    let k = k.trim();
    if k == "." || k == "," {
        return true;
    }
    if let Some(h) = k.strip_prefix("0x").or_else(|| k.strip_prefix("0X")) {
        return h.len() == 2 && h.chars().all(|ch| ch.is_ascii_hexdigit());
    }
    let mut ch = k.chars();
    ch.next().is_some_and(|f| f.is_ascii_alphabetic()) && k.len() <= 16 && ch.all(|c| c.is_ascii_alphanumeric())
}

/// The radio's switches by the runtime's name `kin`, each only where it is not the default.
pub fn switches(c: &Config, kin: &str) -> Vec<(String, String)> {
    let mut out = Vec::new();
    if !c.radio_on {
        out.push((format!("{}_RADIO", kin), "0".to_string()));
        return out;
    }
    let volume = c.radio_volume.min(100);
    if volume != VOLUME {
        out.push((format!("{}_RADIO_VOLUME", kin), volume.to_string()));
    }
    let dj = c.radio_dj_every.min(100);
    if dj != DJ_EVERY {
        out.push((format!("{}_RADIO_DJ_EVERY", kin), dj.to_string()));
    }
    let key = c.radio_key.trim();
    if !key.is_empty() && key != "." && key_ok(key) {
        out.push((format!("{}_RADIO_KEY", kin), key.to_string()));
    }
    if c.radio_game_radio {
        out.push((format!("{}_RADIO_GAME_RADIO", kin), "any".to_string()));
    }
    out
}

/// <kin>_RADIO_IN_MENU=1: the stations as one entry at the end of the car's radio wheel. Only
/// where chosen, with the radio on, and where the runtime's program knows it (`has`).
pub fn menu_switch(c: &Config, kin: &str, has: bool) -> Option<(String, String)> {
    (has && c.radio_on && c.radio_in_menu).then(|| (format!("{}_RADIO_IN_MENU", kin), "1".to_string()))
}

/// The spoken DJ's choices as the settings keep them: '' (off: nothing passed; the game's F1 menu
/// sets it per station), auto (the game's language), de, en.
pub const DJ_VOICES: &[&str] = &["", "auto", "de", "en"];
/// The folder in the radio folder where the runtime looks for Piper and its voices by itself.
pub const VOICE_TOOLS: &str = "_voice";

/// The spoken DJ chosen, as one of DJ_VOICES (anything else: off).
pub fn dj_voice(c: &Config) -> &'static str {
    let v = c.radio_dj_voice.trim();
    DJ_VOICES.iter().find(|x| x.eq_ignore_ascii_case(v)).copied().unwrap_or("")
}

/// <kin>_RADIO_DJ_VOICE (where chosen), _RADIO_PIPER and _RADIO_VOICES (where set): only where the
/// runtime's program knows them (`has`) and with the radio on. The folders count for a station's
/// own DJ, set in the game, too.
pub fn voice_switches(c: &Config, kin: &str, has: bool) -> Vec<(String, String)> {
    let mut out = Vec::new();
    if !has || !c.radio_on {
        return out;
    }
    let voice = dj_voice(c);
    if !voice.is_empty() {
        out.push((format!("{}_RADIO_DJ_VOICE", kin), voice.to_string()));
    }
    for (name, v) in [("PIPER", &c.radio_piper), ("VOICES", &c.radio_voices)] {
        if !v.trim().is_empty() {
            out.push((format!("{}_RADIO_{}", kin, name), v.trim().to_string()));
        }
    }
    out
}

/// Piper's program as the runtime finds it under Proton: the file named, else piper.exe in the
/// folder or in its folder "piper".
pub fn find_piper(p: &Path) -> Option<PathBuf> {
    if p.is_file() {
        return Some(p.to_path_buf());
    }
    [p.join("piper.exe"), p.join("piper").join("piper.exe")].into_iter().find(|f| f.is_file())
}

/// The voices in `dir` as the runtime takes them: *.onnx with its .onnx.json beside it, of a
/// language the DJ speaks by the start of its name: how many German, how many English.
pub fn voice_count(dir: &Path) -> (usize, usize) {
    let (mut de, mut en) = (0, 0);
    let Ok(read) = std::fs::read_dir(dir) else { return (0, 0) };
    for e in read.flatten() {
        let Some(name) = e.file_name().to_str().map(str::to_owned) else { continue };
        let Some(stem) = name.strip_suffix(".onnx") else { continue };
        if !dir.join(format!("{}.json", name)).is_file() {
            continue;
        }
        match stem.split(['-', '_']).next().unwrap_or("").to_ascii_lowercase().as_str() {
            "de" => de += 1,
            "en" => en += 1,
            _ => {}
        }
    }
    (de, en)
}

/// <kin>_RADIO_DIR = `dir` (the player's radio folder) where a start passes a save profile's
/// folder as the data folder (`save_data`): the stations are the same for every save. Only for a
/// runtime with the radio (`has`), with the radio on, and where no <kin>_RADIO_DIR is set
/// already (`set`). The folder is not made for it.
pub fn shared_dir_switch(c: &Config, kin: &str, has: bool, set: bool, save_data: bool, dir: &Path) -> Option<(String, String)> {
    (has && c.radio_on && !set && save_data).then(|| (format!("{}_RADIO_DIR", kin), dir.display().to_string()))
}

/// A folder as the fork's own switches may name it for the Windows program: a Linux path as it
/// is, Z:\… (Wine's drive of the whole system) as the Linux path; any other drive is not known here.
pub fn linux_path(v: &str) -> Option<PathBuf> {
    let v = v.trim();
    if v.starts_with('/') {
        return Some(PathBuf::from(v));
    }
    let b = v.as_bytes();
    if b.len() >= 3 && (b[0] == b'Z' || b[0] == b'z') && b[1] == b':' && (b[2] == b'\\' || b[2] == b'/') {
        return Some(PathBuf::from(v[2..].replace('\\', "/")));
    }
    None
}

pub fn pair(key: &str) -> Option<(&'static str, &'static str)> {
    Some(match key {
        "subRadio" => ("Radio", "Radio"),
        "hRadio" => ("AUTORADIO", "CAR RADIO"),
        "radioIntro" => (
            "Deine eigene Musik im Spiel: Jeder Ordner im Radio-Ordner ist ein Sender. Er spielt, solange du in einem Fahrzeug sitzt und das Radio des Spiels aus ist.",
            "Your own music in the game: each folder in the radio folder is one station. It plays while you sit in a vehicle with the game's own radio switched off.",
        ),
        "radioNoRuntime" => (
            "Hier ist keine Laufzeit gewählt. Wähle unter SPIELEN › Erweitert ein Palmline-Paket, dann lässt sich hier sein Autoradio einrichten.",
            "No runtime is chosen here. Pick a Palmline package under PLAY › Advanced, and its car radio can be set up here.",
        ),
        "radioNone" => ("Die gewählte Laufzeit ({0}) hat kein Autoradio. Das haben nur Palmline-Fassungen, die es mitbringen.", "The runtime chosen ({0}) has no car radio. Only Palmline builds that come with it have one."),
        "hRadioFolder" => ("RADIO-ORDNER", "RADIO FOLDER"),
        "radioAt" => ("Ordner: {0}", "Folder: {0}"),
        "radioAtMissing" => ("Den Ordner gibt es noch nicht. „Radio-Ordner öffnen“ oder „Neuer Sender“ legt ihn an.", "The folder is not there yet. “Open radio folder” or “New station” makes it."),
        "radioFrom_switch" => ("So von {0} genannt.", "Named so by {0}."),
        "radioFrom_launcher" => ("Im Datenordner, den der Launcher der Laufzeit gibt.", "In the data folder the launcher gives the runtime."),
        "radioShared" => ("Die Sender gehören dir, nicht einem Spielstand: Jeder Spielstand hört dieselben.", "The stations are yours, not a save's: every save hears the same ones."),
        "radioSharedSave" => (
            "Die Sender gehören dir, nicht einem Spielstand: Auch mit dem Spielstand „{0}“ hört das Spiel diese (der Start gibt den Ordner als {1} mit).",
            "The stations are yours, not a save's: with the save “{0}” too the game hears these (the start passes the folder as {1}).",
        ),
        "radioFrom_poke" => ("Zur Ansicht gewählt (--poke).", "Chosen for a look (--poke)."),
        "radioOpen" => ("Radio-Ordner öffnen", "Open radio folder"),
        "radioOpenTip" => ("Öffnet den Radio-Ordner in der Dateiverwaltung; legt ihn vorher an, wenn es ihn noch nicht gibt.", "Opens the radio folder in the file manager; makes it first where it is not there yet."),
        "radioRefresh" => ("Neu lesen", "Read again"),
        "radioRefreshTip" => ("Liest die Sender und ihre Dateien neu.", "Reads the stations and their files again."),
        "radioDocs" => ("Anleitung (radio.md)", "Guide (radio.md)"),
        "radioDocsTip" => ("Öffnet die Anleitung zum Autoradio, die bei der Laufzeit liegt: {0}", "Opens the car radio's guide that comes with the runtime: {0}"),
        "radioNewName" => ("Name des neuen Senders", "Name of the new station"),
        "radioNew" => ("Neuer Sender", "New station"),
        "radioNewTip" => ("Legt im Radio-Ordner einen Ordner mit diesem Namen an, darin _dj und _jingles, und öffnet ihn.", "Makes a folder of this name in the radio folder, with _dj and _jingles in it, and opens it."),
        "radioNewEmpty" => ("Bitte zuerst einen Namen für den Sender eingeben.", "Please type a name for the station first."),
        "radioNewBad" => (
            "„{0}“ geht nicht als Ordnername (keines von \\ / : * ? \" < > |, nicht leer, nicht auf Punkt oder Leerzeichen endend).",
            "“{0}” cannot be a folder's name (none of \\ / : * ? \" < > |, not empty, not ending in a dot or a space).",
        ),
        "radioNewSkipped" => ("„{0}“ beginnt mit _ oder . und wäre damit kein Sender.", "“{0}” begins with _ or . and would be no station."),
        "radioNewExists" => ("Einen Ordner „{0}“ gibt es schon im Radio-Ordner.", "There is a folder “{0}” in the radio folder already."),
        "radioNewMade" => ("Sender „{0}“ angelegt. Leg jetzt Lieder hinein; Ansagen kommen nach _dj, Jingles nach _jingles.", "Station “{0}” made. Put songs in it now; announcements go into _dj, jingles into _jingles."),
        "radioNewFailed" => ("Der Sender ließ sich nicht anlegen: {0}", "The station could not be made: {0}"),
        "hRadioStations" => ("SENDER", "STATIONS"),
        "radioCounts" => ("{0} Lieder   ·   {1} DJ-Ansagen   ·   {2} Jingles", "{0} songs   ·   {1} DJ clips   ·   {2} jingles"),
        "radioNoSongs" => ("Noch keine Lieder darin: so ist es noch kein Sender.", "No songs in it yet: not a station so far."),
        "radioStationOpen" => ("Öffnen", "Open"),
        "radioStationOpenTip" => ("Öffnet den Ordner dieses Senders in der Dateiverwaltung.", "Opens this station's folder in the file manager."),
        "radioEmpty" => (
            "Noch keine Sender. So geht es los:\n1. „Neuer Sender“ mit einem Namen, etwa „Night Drive“.\n2. Lieder in seinen Ordner legen: MP3, OGG, FLAC, WAV oder M4A, gern auch in Unterordnern (ein Album). Ansagen in _dj, Jingles in _jingles (beides kann leer bleiben).\n3. Im Spiel in ein Fahrzeug steigen, das Radio des Spiels ausschalten und {0} drücken.",
            "No stations yet. To begin:\n1. “New station” with a name, “Night Drive” say.\n2. Put songs in its folder: MP3, OGG, FLAC, WAV or M4A, in folders below it too (an album). Announcements into _dj, jingles into _jingles (both may stay empty).\n3. In the game get into a vehicle, switch the game's radio off and press {0}.",
        ),
        "radioSeen" => ("Neue Sender, Lieder und Einstellungen gelten ab dem nächsten Start des Spiels.", "New stations, songs and settings count from the game's next start."),
        "radioTooMany" => ("Nicht alle Dateien gezählt: Nach {0} Dateien hört das Zählen auf.", "Not every file counted: counting stops after {0} files."),
        "hRadioSettings" => ("EINSTELLUNGEN", "SETTINGS"),
        "radioOn" => ("Autoradio an", "Car radio on"),
        "radioOnTag" => ("Aus: Die Laufzeit spielt keine eigene Musik (PALMLINE_RADIO=0).", "Off: the runtime plays no music of its own (PALMLINE_RADIO=0)."),
        "radioVolume" => ("Lautstärke", "Volume"),
        "radioVolumeTip" => ("Die Lautstärke des Autoradios, 0 bis 100 (Standard 70). Die Lieder werden vorher auf etwa gleiche Lautheit gebracht.", "The car radio's volume, 0 to 100 (default 70). The songs are first brought to about the same loudness."),
        "radioDj" => ("DJ-Ansage oder Jingle nach so vielen Liedern", "DJ clip or jingle after this many songs"),
        "radioDjTip" => (
            "0: nie. Standard 2. Eine Ansage aus _dj läuft über den Anfang des nächsten Lieds, ein Jingle aus _jingles allein zwischen zwei Liedern; hat ein Sender beides, wechseln sie sich ab.",
            "0: never. Default 2. A clip from _dj plays over the next song's start, a jingle from _jingles alone between two songs; a station with both takes turns.",
        ),
        "radioKey" => ("Taste für den nächsten Sender", "Key for the next station"),
        "radioKeyTip" => (
            "Schaltet weiter: Sender 1, Sender 2, …, aus, wieder Sender 1. Das Spiel bekommt diese Taste nicht. Die Steuerung hat keinen Radio-Knopf.",
            "Steps on: station 1, station 2, …, off, station 1 again. The game is not given this key. The controller has no radio button.",
        ),
        "radioKeyPeriod" => ("Punkt ( . )", "Period ( . )"),
        "radioKeyComma" => ("Komma ( , )", "Comma ( , )"),
        "radioGame" => ("Immer (ersetzt das Spielradio)", "Always (replaces the game's radio)"),
        "radioGameTag" => (
            "Spielt deinen Sender in jedem Fahrzeug, egal was das Radio des Spiels macht (PALMLINE_RADIO_GAME_RADIO=any). Seit Palmline 2026.12.19 schaltet die Laufzeit das Radio des Spiels dabei selbst aus; du musst das nicht mehr tun (bei älteren Builds noch von Hand).",
            "Plays your station in any vehicle, whatever the game's radio does (PALMLINE_RADIO_GAME_RADIO=any). Since Palmline 2026.12.19 the runtime switches the game's radio off itself then; you need not do that any more (with older builds still by hand).",
        ),
        "radioInMenu" => ("Eigenes Radio im Radiorad des Autos (Test)", "Own radio on the car's radio wheel (test)"),
        "radioInMenuTag" => (
            "Deine Sender erscheinen als ein Eintrag am Ende des Radiorads im Auto, wie Spotify. Mit der Taste . wechselst du den Sender. Noch im Test: klappt es nicht, läuft das Radio wie bisher.",
            "Your stations appear as one entry at the end of the car's radio wheel, like Spotify. Press . to switch station. Still in test: if it does not work, the radio plays as before.",
        ),
        "radioVoice" => ("Sprechender DJ", "Spoken DJ"),
        "radioVoiceTip" => (
            "Ein DJ, der zwischen den Liedern spricht: Er sagt den Sender an, das Lied, das kam, und das, das kommt. Gesprochen von Piper auf diesem PC, ohne Internet. Wie oft, bestimmt „DJ-Ansage oder Jingle nach so vielen Liedern“.",
            "A DJ who speaks between the songs: names the station, the song that played and the one coming up. Spoken by Piper on this PC, without the internet. How often is set by \"DJ clip or jingle after this many songs\".",
        ),
        "radioVoiceOff" => ("Aus", "Off"),
        "radioVoiceAuto" => ("Spielsprache", "Game language"),
        "radioVoiceDe" => ("Deutsch", "German"),
        "radioVoiceEn" => ("Englisch", "English"),
        "radioVoiceOffTag" => (
            "Aus: Der Start gibt nichts dazu mit. Im Spiel lässt sich der DJ dann unter F1 › Mod-Einstellungen für jeden Sender einzeln einschalten.",
            "Off: the start passes nothing for it. In the game the DJ can then be turned on for each station under F1 › Mod settings.",
        ),
        "radioVoiceOnTag" => (
            "Für alle Sender, über das hinweg, was im Spiel unter F1 › Mod-Einstellungen für einen Sender gewählt ist. „Spielsprache“: Deutsch, wenn das Spiel auf Deutsch läuft, sonst Englisch.",
            "For every station, over what is chosen for a station in the game under F1 › Mod settings. \"Game language\": German where the game runs in German, else English.",
        ),
        "radioVoiceNotIn" => ("Die gewählte Laufzeit ({0}) hat noch keinen sprechenden DJ.", "The runtime chosen ({0}) has no spoken DJ yet."),
        "radioPiper" => ("Piper-Ordner", "Piper folder"),
        "radioPiperTip" => (
            "Der Ordner mit piper.exe (direkt darin oder in seinem Ordner „piper“). Leer: der Ordner, in dem die Laufzeit von selbst sucht.",
            "The folder with piper.exe (directly in it or in its folder \"piper\"). Empty: the folder the runtime looks in by itself.",
        ),
        "radioVoices" => ("Stimmen-Ordner", "Voices folder"),
        "radioVoicesTip" => (
            "Der Ordner mit den Stimmen: je eine .onnx-Datei mit ihrer .onnx.json daneben. Leer: der Ordner, in dem die Laufzeit von selbst sucht.",
            "The folder with the voices: each a .onnx file with its .onnx.json beside it. Empty: the folder the runtime looks in by itself.",
        ),
        "radioBrowse" => ("Durchsuchen …", "Browse …"),
        "radioBrowsePiper" => ("Den Ordner wählen, in dem piper.exe liegt", "Choose the folder piper.exe is in"),
        "radioBrowseVoices" => ("Den Ordner mit den Stimmen (.onnx und .onnx.json) wählen", "Choose the folder with the voices (.onnx and .onnx.json)"),
        "radioPathClear" => ("Leeren", "Clear"),
        "radioPathClearTip" => ("Wieder den Ordner nehmen, in dem die Laufzeit von selbst sucht.", "Take the folder the runtime looks in by itself again."),
        "radioPathEmpty" => ("Leer: {0}", "Empty: {0}"),
        "radioPiperFound" => ("Piper gefunden: {0}", "Piper found: {0}"),
        "radioPiperMissing" => ("Piper nicht gefunden: kein piper.exe in {0} (auch nicht in dessen Ordner „piper“).", "Piper not found: no piper.exe in {0} (nor in its folder \"piper\")."),
        "radioVoicesFound" => ("Stimmen gefunden: {0} Deutsch, {1} Englisch, in {2}", "Voices found: {0} German, {1} English, in {2}"),
        "radioVoicesMissing" => (
            "Keine Stimme gefunden in {0}: Gebraucht wird eine .onnx-Datei mit ihrer .onnx.json daneben, deren Name mit de_ oder en_ beginnt.",
            "No voice found in {0}: it takes a .onnx file with its .onnx.json beside it, its name beginning with de_ or en_.",
        ),
        "radioVoiceLangMissing" => ("Für {0} fehlt noch eine Stimme.", "A voice for {0} is still missing."),
        "radioVoiceReady" => ("Bereit: Der DJ kann sprechen.", "Ready: the DJ can speak."),
        "radioVoiceSwitch" => ("So von {0} genannt.", "Named so by {0}."),
        "radioVoiceHow" => (
            "So kommen Piper und die Stimmen dazu: Die Laufzeit läuft unter Proton und startet Piper dort, also Piper für Windows aus den Releases von Piper auf GitHub (rhasspy/piper: piper_windows_amd64.zip, Version 2023.11.14-2) in den Piper-Ordner entpacken. Aus Pipers Stimmenliste (rhasspy/piper-voices) die Stimmen de_DE-thorsten-high und en_US-norman-medium laden, je die .onnx- und die .onnx.json-Datei, und in den Stimmen-Ordner legen. Andere Stimmen gehen auch, wenn sie für Piper 1.0 bis 1.2 gemacht sind; solche mit „Requires Piper 1.5“ (etwa de_DE-thorsten-medium) gehen mit diesem Piper nicht.",
            "How to get Piper and the voices: the runtime runs under Proton and starts Piper there, so unpack Piper for Windows from Piper's releases on GitHub (rhasspy/piper: piper_windows_amd64.zip, version 2023.11.14-2) into the Piper folder. From Piper's list of voices (rhasspy/piper-voices) get the voices de_DE-thorsten-high and en_US-norman-medium, each its .onnx and its .onnx.json file, and put them into the voices folder. Other voices work too where they are made for Piper 1.0 to 1.2; those that say \"Requires Piper 1.5\" (de_DE-thorsten-medium, for one) do not work with this Piper.",
        ),
        "voiceGet" => ("Piper und Stimmen laden …", "Fetch Piper and voices …"),
        "voiceGetTip" => (
            "Lädt Piper und die Stimmen, die für die gewählte Sprache fehlen, von ihren offiziellen Quellen, je in einer festen Version, in den Ordner, in dem die Laufzeit sie von selbst findet: {0}. Vorher wird gefragt; jede Datei wird nur genommen, wenn Größe und SHA-256 stimmen. Es ist Piper für Windows: Die Laufzeit startet es unter Proton.",
            "Fetches Piper and the voices the chosen language is missing from their official sources, each at one fixed version, into the folder the runtime finds them in by itself: {0}. It asks first; each file is taken only if its size and SHA-256 are right. It is Piper for Windows: the runtime starts it under Proton.",
        ),
        "voiceGetTitle" => ("Piper und Stimmen laden?", "Fetch Piper and the voices?"),
        "voiceGetAsk" => (
            "Für den sprechenden DJ fehlt noch etwas. Der Launcher kann es von den offiziellen Quellen laden:{2}{2}{0}{2}{2}Zusammen {3} MB. Ziel: {1}{2}Jede Datei wird erst genommen, wenn ihre Größe und ihr SHA-256 mit den im Launcher festgeschriebenen übereinstimmen; sonst bleibt nichts liegen. Die Dateien stehen unter der Lizenz ihrer Urheber, nicht unter der des Launchers; die Lizenztexte und Modellkarten kommen mit.",
            "Something is still missing for the spoken DJ. The launcher can fetch it from the official sources:{2}{2}{0}{2}{2}{3} MB in all. To: {1}{2}Each file is taken only once its size and SHA-256 match the ones written into the launcher; otherwise nothing is kept. The files are under their makers' licences, not the launcher's; the licence texts and model cards come with them.",
        ),
        "voiceGetKind_piper" => (
            "Piper {0} für Windows (läuft unter Proton): piper_windows_amd64.zip ({1} MB, entpackt etwa 37 MB){2}Quelle: {3}{2}Lizenz: MIT; darin espeak-ng (GPL-3.0-or-later) und ONNX Runtime (MIT)",
            "Piper {0} for Windows (runs under Proton): piper_windows_amd64.zip ({1} MB, about 37 MB unpacked){2}Source: {3}{2}Licence: MIT; with espeak-ng (GPL-3.0-or-later) and ONNX Runtime (MIT) in it",
        ),
        "voiceGetKind_de" => (
            "Deutsche Stimme de_DE-thorsten-high ({1} MB){2}Quelle: {3}{2}Lizenz: CC0 (Thorsten-Voice)",
            "German voice de_DE-thorsten-high ({1} MB){2}Source: {3}{2}Licence: CC0 (Thorsten-Voice)",
        ),
        "voiceGetKind_de_emotional" => (
            "Deutsche Stimme mit Stimmungen de_DE-thorsten_emotional-medium ({1} MB; die Laufzeit nimmt sie für Deutsch zuerst, thorsten-high bleibt als Ersatz){2}Quelle: {3}{2}Lizenz: CC0 (Thorsten-Voice)",
            "German voice with moods de_DE-thorsten_emotional-medium ({1} MB; the runtime takes it first for German, thorsten-high stays as the fallback){2}Source: {3}{2}Licence: CC0 (Thorsten-Voice)",
        ),
        "voiceGetKind_en" => (
            "Englische Stimme en_US-norman-medium ({1} MB){2}Quelle: {3}{2}Lizenz: gemeinfrei (public domain; Aufnahmen von LibriVox)",
            "English voice en_US-norman-medium ({1} MB){2}Source: {3}{2}Licence: public domain (recordings from LibriVox)",
        ),
        "voiceGetYes" => ("Laden", "Fetch"),
        "voiceFetching" => ("Lade {0} ({1} MB) …", "Fetching {0} ({1} MB) …"),
        "voiceFetchingBar" => ("Lade Piper und Stimmen …", "Fetching Piper and voices …"),
        "voiceGot" => ("Geladen und geprüft: {0}, in {1}.", "Fetched and checked: {0}, in {1}."),
        "voiceFailed" => ("Piper und Stimmen nicht geladen ({0}). Nichts davon wurde behalten.", "Piper and voices not fetched ({0}). Nothing of it was kept."),
        "voiceNothing" => ("Piper und die Stimmen für die gewählte Sprache sind schon da.", "Piper and the voices for the chosen language are there already."),
        "voiceOverrideCleared" => (
            "„{0}“ hatte nicht, was gebraucht wird: Das Feld ist wieder leer, es gilt der Ordner, in dem die Laufzeit von selbst sucht.",
            "\"{0}\" did not have what is needed: the field is empty again, and the folder the runtime looks in by itself counts.",
        ),
        "voiceLicences" => (
            "Lizenztexte: {0} (LICENSE-piper.md, COPYING-espeak-ng.txt, LICENSE-onnxruntime.txt); die Modellkarten liegen bei den Stimmen.",
            "Licence texts: {0} (LICENSE-piper.md, COPYING-espeak-ng.txt, LICENSE-onnxruntime.txt); the model cards lie beside the voices.",
        ),
        "voiceRemove" => ("Piper und Stimmen entfernen", "Remove Piper and voices"),
        "voiceRemoveTip" => (
            "Entfernt, was der Launcher geladen hat (Piper mit seinen Lizenztexten, die Stimmen mit ihren Modellkarten), aus {0}. Anderes in diesen Ordnern bleibt.",
            "Removes what the launcher fetched (Piper with its licence texts, the voices with their model cards) from {0}. Anything else in these folders stays.",
        ),
        "voiceRemoveTitle" => ("Piper und Stimmen entfernen?", "Remove Piper and the voices?"),
        "voiceRemoveAsk" => (
            "Entfernt wird, was der Launcher geladen hat:{1}{0}{1}{1}Anderes in diesen Ordnern bleibt. Der sprechende DJ schweigt danach, bis Piper und eine Stimme wieder da sind.",
            "What the launcher fetched is removed:{1}{0}{1}{1}Anything else in these folders stays. The spoken DJ is silent then until Piper and a voice are there again.",
        ),
        "voiceRemoveYes" => ("Entfernen", "Remove"),
        "voiceRemoved" => ("Piper und Stimmen entfernt ({0} Dateien und Ordner) aus {1}.", "Piper and voices removed ({0} files and folders) from {1}."),
        "voiceRemoveFailed" => ("Nicht alles ließ sich entfernen: {0}", "Not everything could be removed: {0}"),
        "radioDefault" => ("{0} (Standard)", "{0} (default)"),
        "radioPassed" => ("Der nächste Start gibt mit: {0}", "The next start passes: {0}"),
        "radioPassedNone" => ("Alles wie die Laufzeit es von selbst macht: Der Start gibt nichts dazu mit.", "All as the runtime does by itself: the start passes nothing for it."),
        "radioPassedOwn" => ("Die eigenen Schalter des Forks setzen {0}; das hat Vorrang.", "The fork's own switches set {0}; they come first."),
        "hRadioHow" => ("SO FUNKTIONIERT ES", "HOW IT WORKS"),
        "radioHow" => (
            "Wie ein echter Sender: Jeder Sender läuft weiter, während du nicht zuhörst, und beim Einschalten bist du mitten in einem Lied. Die Lieder kommen gemischt, keins wiederholt sich, bevor alle gelaufen sind, mit kurzen Überblendungen. Alle werden auf etwa gleiche Lautheit gebracht; beim ersten Start mit vielen neuen Liedern dauert das Messen eine Weile.\n\nDie Musik pausiert im Pausemenü, auf der Karte und in Ladebildschirmen und klingt aus, wenn du aussteigst oder das Radio des Spiels einschaltest. Der Name des Senders und jedes neue Lied stehen kurz unten links. Unter Proton oder Wine spielt sie über die Standard-Tonausgabe des Systems, neben dem Ton des Spiels.",
            "Like a live station: each station runs on while you are not listening, and when you tune in you join a song in the middle. Songs come shuffled, none repeats before all have played, with short crossfades. All are brought to about the same loudness; the first start with many new songs takes a while for that.\n\nThe music pauses in the pause menu, on the map and on loading screens, and fades out when you get out or switch the game's radio on. The station's name and each new song show briefly in the bottom left corner. Under Proton or Wine it plays on the system's default sound output, beside the game's own sound.",
        ),
        _ => return None,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn scratch(name: &str) -> PathBuf {
        let d = std::env::temp_dir().join(format!("vl-radio-{}-{}", name, std::process::id()));
        let _ = std::fs::remove_dir_all(&d);
        std::fs::create_dir_all(&d).unwrap();
        d
    }

    #[test]
    fn counts_as_the_runtime_does() {
        let root = scratch("count");
        for f in [
            "Night Drive/01 a.mp3",
            "Night Drive/cover.jpg",
            "Night Drive/Album/t1.FLAC",
            "Night Drive/Album/t2.m4a",
            "Night Drive/_dj/hi.ogg",
            "Night Drive/_dj/deeper/no.mp3",
            "Night Drive/_jingles/j.wav",
            "Night Drive/_hidden.mp3",
            "Night Drive/.x/y.mp3",
            "Night Drive/_other/z.mp3",
            "Night Drive/.mp3",
            "alpha/x.aac",
            "Empty/_dj/a.mp3",
            "_skip/a.mp3",
            ".hid/a.mp3",
        ] {
            let p = root.join(f);
            std::fs::create_dir_all(p.parent().unwrap()).unwrap();
            std::fs::write(p, b"x").unwrap();
        }
        let got: Vec<(String, usize, usize, usize)> = stations(&root).into_iter().map(|s| (s.name, s.songs, s.dj, s.jingles)).collect();
        assert_eq!(got, vec![("alpha".into(), 1, 0, 0), ("Empty".into(), 0, 1, 0), ("Night Drive".into(), 3, 1, 1)]);
        assert!(stations(&root.join("not there")).is_empty());
        let _ = std::fs::remove_dir_all(&root);
    }

    #[test]
    fn names_and_new_stations() {
        assert_eq!(name_fault(""), Some("radioNewEmpty"));
        assert_eq!(name_fault("Good One"), None);
        for bad in ["a:b", "a/b", "a\\b", "end.", "end ", "CON", "com1", "NUL.txt"] {
            assert_eq!(name_fault(bad), Some("radioNewBad"), "{}", bad);
        }
        assert_eq!(name_fault("COM0"), None);
        assert_eq!(name_fault("_x"), Some("radioNewSkipped"));
        assert_eq!(name_fault(".y"), Some("radioNewSkipped"));
        let root = scratch("new");
        let made = make_station(&root.join("radio"), " Fresh ").unwrap();
        assert_eq!(made, root.join("radio/Fresh"));
        assert!(made.join("_dj").is_dir() && made.join("_jingles").is_dir());
        assert_eq!(make_station(&root.join("radio"), "Fresh").unwrap_err().0, "radioNewExists");
        assert_eq!(make_station(&root.join("radio"), "a?").unwrap_err().0, "radioNewBad");
        // (A folder without songs is listed, with none.)
        assert_eq!(stations(&root.join("radio")).iter().map(|s| (s.name.as_str(), s.songs)).collect::<Vec<_>>(), vec![("Fresh", 0)]);
        let _ = std::fs::remove_dir_all(&root);
    }

    #[test]
    fn only_what_is_not_the_default_is_passed() {
        let mut c = Config::default();
        assert!(switches(&c, "PALMLINE").is_empty());
        c.radio_volume = 55;
        c.radio_key = "F10".into();
        assert_eq!(switches(&c, "PALMLINE"), vec![("PALMLINE_RADIO_VOLUME".to_string(), "55".to_string()), ("PALMLINE_RADIO_KEY".into(), "F10".into())]);
        c.radio_volume = 70;
        c.radio_key = ".".into();
        c.radio_dj_every = 0;
        c.radio_game_radio = true;
        assert_eq!(switches(&c, "LARP"), vec![("LARP_RADIO_DJ_EVERY".to_string(), "0".to_string()), ("LARP_RADIO_GAME_RADIO".into(), "any".into())]);
        c.radio_on = false;
        assert_eq!(switches(&c, "PALMLINE"), vec![("PALMLINE_RADIO".to_string(), "0".to_string())]);
        // (A key that is no key name is not passed: the runtime's own holds.)
        let mut d = Config::default();
        d.radio_key = "a b".into();
        assert!(switches(&d, "PALMLINE").is_empty());
        for k in KEYS {
            assert!(key_ok(k), "{}", k);
        }
        assert!(key_ok("0xBE") && key_ok(",") && !key_ok("0xBEE") && !key_ok("") && !key_ok("1a"));
    }

    #[test]
    fn the_radio_wheel() {
        let mut c = Config::default();
        // (Off by default, also in settings from before the switch.)
        assert!(!c.radio_in_menu);
        assert!(!serde_json::from_str::<Config>("{}").unwrap().radio_in_menu);
        assert_eq!(menu_switch(&c, "PALMLINE", true), None);
        c.radio_in_menu = true;
        assert_eq!(menu_switch(&c, "PALMLINE", true), Some(("PALMLINE_RADIO_IN_MENU".to_string(), "1".to_string())));
        // (Not for a runtime that does not know it, nor with the radio off.)
        assert_eq!(menu_switch(&c, "PALMLINE", false), None);
        c.radio_on = false;
        assert_eq!(menu_switch(&c, "PALMLINE", true), None);
        let back: Config = serde_json::from_str(r#"{"radioInMenu":true}"#).unwrap();
        assert!(back.radio_in_menu);
    }

    #[test]
    fn the_spoken_dj() {
        let mut c = Config::default();
        // (Off and no folders by default, also in settings from before it.)
        assert_eq!(dj_voice(&c), "");
        assert!(serde_json::from_str::<Config>("{}").unwrap().radio_dj_voice.is_empty());
        assert!(voice_switches(&c, "PALMLINE", true).is_empty());
        c.radio_dj_voice = " DE ".into();
        c.radio_piper = "/opt/piper".into();
        assert_eq!(voice_switches(&c, "PALMLINE", true), vec![("PALMLINE_RADIO_DJ_VOICE".to_string(), "de".to_string()), ("PALMLINE_RADIO_PIPER".into(), "/opt/piper".into())]);
        c.radio_dj_voice = "loud".into();
        c.radio_voices = "/opt/voices".into();
        assert_eq!(voice_switches(&c, "PALMLINE", true), vec![("PALMLINE_RADIO_PIPER".to_string(), "/opt/piper".to_string()), ("PALMLINE_RADIO_VOICES".into(), "/opt/voices".into())]);
        // (Not for a runtime that does not know it, nor with the radio off.)
        assert!(voice_switches(&c, "PALMLINE", false).is_empty());
        c.radio_on = false;
        assert!(voice_switches(&c, "PALMLINE", true).is_empty());
        let back: Config = serde_json::from_str(r#"{"radioDjVoice":"auto","radioPiper":"/p","radioVoices":"/v"}"#).unwrap();
        assert_eq!((dj_voice(&back), back.radio_piper.as_str(), back.radio_voices.as_str()), ("auto", "/p", "/v"));
    }

    #[test]
    fn piper_and_voices_found() {
        let root = scratch("voice");
        for f in ["piper/piper/piper.exe", "voices/de_DE-thorsten-high.onnx", "voices/de_DE-thorsten-high.onnx.json", "voices/en_US-norman-medium.onnx", "voices/en_US-norman-medium.onnx.json", "voices/en_GB-nojson.onnx", "voices/fr_FR-x.onnx", "voices/fr_FR-x.onnx.json"] {
            let p = root.join(f);
            std::fs::create_dir_all(p.parent().unwrap()).unwrap();
            std::fs::write(p, b"x").unwrap();
        }
        assert_eq!(find_piper(&root.join("piper")), Some(root.join("piper").join("piper").join("piper.exe")));
        assert_eq!(find_piper(&root.join("piper").join("piper").join("piper.exe")), Some(root.join("piper").join("piper").join("piper.exe")));
        assert_eq!(find_piper(&root.join("voices")), None);
        assert_eq!(voice_count(&root.join("voices")), (1, 1));
        assert_eq!(voice_count(&root.join("not there")), (0, 0));
        let _ = std::fs::remove_dir_all(&root);
    }

    #[test]
    fn one_radio_folder_for_every_save() {
        let mut c = Config::default();
        let dir = Path::new("/data/palmline/data/radio");
        // (With a save profile: its folder is the data folder, so the player's radio folder is named.)
        assert_eq!(shared_dir_switch(&c, "PALMLINE", true, false, true, dir), Some(("PALMLINE_RADIO_DIR".to_string(), "/data/palmline/data/radio".to_string())));
        // (Without one, set already, without the radio in the runtime, or with the radio off: nothing.)
        assert_eq!(shared_dir_switch(&c, "PALMLINE", true, false, false, dir), None);
        assert_eq!(shared_dir_switch(&c, "PALMLINE", true, true, true, dir), None);
        assert_eq!(shared_dir_switch(&c, "PALMLINE", false, false, true, dir), None);
        c.radio_on = false;
        assert_eq!(shared_dir_switch(&c, "PALMLINE", true, false, true, dir), None);
    }

    #[test]
    fn folders_named_for_windows() {
        assert_eq!(linux_path("/home/a/radio"), Some(PathBuf::from("/home/a/radio")));
        assert_eq!(linux_path("Z:\\home\\a\\radio"), Some(PathBuf::from("/home/a/radio")));
        assert_eq!(linux_path("C:\\users\\radio"), None);
        assert_eq!(linux_path("radio"), None);
    }

    #[test]
    fn both_languages() {
        for k in ["subRadio", "hRadio", "radioIntro", "radioEmpty", "radioHow", "radioCounts", "radioNewBad", "radioVoice", "radioVoiceHow", "radioPiperMissing", "radioVoicesFound"] {
            let (de, en) = pair(k).unwrap();
            assert!(!de.is_empty() && !en.is_empty(), "{}", k);
        }
        // (The fetch's texts: both languages, with the same places for the values.)
        for k in ["voiceGet", "voiceGetTip", "voiceGetTitle", "voiceGetAsk", "voiceGetKind_piper", "voiceGetKind_de", "voiceGetKind_de_emotional", "voiceGetKind_en", "voiceGetYes", "voiceFetching", "voiceFetchingBar", "voiceGot", "voiceFailed", "voiceNothing", "voiceOverrideCleared", "voiceLicences", "voiceRemove", "voiceRemoveTip", "voiceRemoveTitle", "voiceRemoveAsk", "voiceRemoveYes", "voiceRemoved", "voiceRemoveFailed"] {
            let (de, en) = pair(k).unwrap();
            for i in 0..5 {
                let m = format!("{{{}}}", i);
                assert_eq!(de.contains(&m), en.contains(&m), "{} {}", k, m);
            }
        }
    }
}
