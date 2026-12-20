# The part "Radio" of the first tab: the car radio of a Palmline runtime (its docs\radio.md).
# Read into launcher.ps1 after the other parts (it uses that file's window, texts, settings and
# functions; it is not run by itself).
#
# The runtime plays the player's own songs in a vehicle, one folder a station, from `radio` in
# its data folder (or the folder <NAME>_RADIO_DIR names). This part shows:
#   - whether the runtime chosen has the radio: its program names <NAME>_RADIO_DJ_EVERY (read
#     once for each file, size and time; a checkout not built yet: a crates\*-radio folder);
#     without it, only that it has none.
#   - the radio folder, one for every save (the music is the player's, not a save's): the folder
#     <NAME>_RADIO_DIR names (the fork's own switches, else Windows' environment), else `radio` in
#     the folder <NAME>_DATA_DIR names there, else a package's data\radio, else the runtime's own
#     %LOCALAPPDATA%\<name>\data\radio. Where a save is chosen, the start gives the runtime the
#     save's folder as its data folder: it is then told <NAME>_RADIO_DIR, this folder, too.
#   - the stations in it, counted as the runtime counts them (MP3, OGG, FLAC, WAV, M4A/AAC; in
#     the station's folder and below it, 8 levels at most; _dj and _jingles one level only; names
#     that begin with _ or . are no songs and are not looked into). A folder without songs is
#     listed too, marked: the runtime passes it over.
#   - its five settings, saved in launcher.json (radioOn, radioVolume, radioDjEvery, radioKey,
#     radioGameRadio) and passed by Get-StartSwitches as <NAME>_RADIO, _RADIO_VOLUME,
#     _RADIO_DJ_EVERY, _RADIO_KEY and _RADIO_GAME_RADIO, each only where it is not the default
#     (and _RADIO_DIR with a save chosen, as above, unless one is set already).
#   - and, where the runtime's program names <NAME>_RADIO_IN_MENU, the switch "Own radio on the
#     car's radio wheel (test)" (radioInMenu, off by default): on passes <NAME>_RADIO_IN_MENU=1 at
#     a start (with the radio on; the preparation needs nothing of it).
#     What the fork's own switches say has the last word.
#   - and, where the runtime's program names <NAME>_RADIO_DJ_VOICE, the spoken DJ (Piper on this
#     PC, the runtime's palmline-radio speech): radioDjVoice '' (off: nothing passed; the game's
#     F1 menu sets it per station), auto, de or en, passed as <NAME>_RADIO_DJ_VOICE; and the
#     folders of Piper and of its voices (radioPiper, radioVoices; empty: the runtime's own,
#     _voice\piper and _voice\voices in the radio folder), passed as <NAME>_RADIO_PIPER and
#     <NAME>_RADIO_VOICES where set. A line says whether piper.exe and a voice are found there.
# Nothing is written by looking: the radio folder and a station's folders (with _dj and _jingles)
# are made only by a click on "Open radio folder" or "New station".
#
# For whoever changes it (-Poke): radio=dir:<folder> shows that folder as the radio folder (for a
# picture; nothing is passed for it), radio=new:<name> makes a station as the button does (without
# opening it), radio=list prints the stations, radio=switches what a start passes, radio=voice
# whether the spoken DJ's Piper and voices are found, radio=voiceask renders the question before
# they are fetched, radio=voiceget[:<folder or URL>] fetches what is missing without the question
# (from that folder or address by the files' names; without one, or with "sources", from their
# sources) and radio=voiceremove takes away what was fetched, without the question.

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            play_radio = 'Radio'
            hRadio = 'AUTORADIO'
            radioIntro = 'Deine eigene Musik im Spiel: Jeder Ordner im Radio-Ordner ist ein Sender. Er spielt, solange du in einem Fahrzeug sitzt und das Radio des Spiels aus ist.'
            radioNoRuntime = 'Hier ist keine Laufzeit gewählt. Wähle unter „Vorbereitung“ ein Palmline-Paket, dann lässt sich hier sein Autoradio einrichten.'
            radioNone = 'Die gewählte Laufzeit ({0}) hat kein Autoradio. Das haben nur Palmline-Fassungen, die es mitbringen.'
            hRadioFolder = 'RADIO-ORDNER'
            radioAt = 'Ordner: {0}'
            radioAtMissing = 'Den Ordner gibt es noch nicht. „Radio-Ordner öffnen“ oder „Neuer Sender“ legt ihn an.'
            radioFrom_switch = 'So von {0} genannt.'
            radioFrom_package = 'Im Datenordner des Pakets (data\radio).'
            radioFrom_own = 'Im eigenen Datenordner der Laufzeit.'
            radioShared = 'Die Sender gehören dir, nicht einem Spielstand: Jeder Spielstand hört dieselben.'
            radioSharedSave = 'Die Sender gehören dir, nicht einem Spielstand: Auch mit dem Spielstand „{0}“ hört das Spiel diese (der Start gibt den Ordner als {1} mit).'
            radioFrom_poke = 'Zur Ansicht gewählt (-Poke).'
            radioOpen = 'Radio-Ordner öffnen'; radioOpenTip = 'Öffnet den Radio-Ordner im Explorer; legt ihn vorher an, wenn es ihn noch nicht gibt.'
            radioRefresh = 'Neu lesen'; radioRefreshTip = 'Liest die Sender und ihre Dateien neu.'
            radioDocs = 'Anleitung (radio.md)'; radioDocsTip = 'Öffnet die Anleitung zum Autoradio, die bei der Laufzeit liegt: {0}'
            radioNewName = 'Name des neuen Senders'
            radioNew = 'Neuer Sender'; radioNewTip = 'Legt im Radio-Ordner einen Ordner mit diesem Namen an, darin _dj und _jingles, und öffnet ihn.'
            radioNewEmpty = 'Bitte zuerst einen Namen für den Sender eingeben.'
            radioNewBad = '„{0}“ geht nicht als Ordnername (keines von \ / : * ? " < > |, nicht leer, nicht auf Punkt oder Leerzeichen endend).'
            radioNewSkipped = '„{0}“ beginnt mit _ oder . und wäre damit kein Sender.'
            radioNewExists = 'Einen Ordner „{0}“ gibt es schon im Radio-Ordner.'
            radioNewMade = 'Sender „{0}“ angelegt. Leg jetzt Lieder hinein; Ansagen kommen nach _dj, Jingles nach _jingles.'
            radioNewFailed = 'Der Sender ließ sich nicht anlegen: {0}'
            radioOpenFailed = 'Der Ordner ließ sich nicht anlegen oder öffnen: {0}'
            hRadioStations = 'SENDER'
            radioCounts = '{0} Lieder   ·   {1} DJ-Ansagen   ·   {2} Jingles'
            radioNoSongs = 'Noch keine Lieder darin: so ist es noch kein Sender.'
            radioStationOpen = 'Öffnen'; radioStationOpenTip = 'Öffnet den Ordner dieses Senders im Explorer.'
            radioEmpty = 'Noch keine Sender. So geht es los:{0}1. „Neuer Sender“ mit einem Namen, etwa „Night Drive“.{0}2. Lieder in seinen Ordner legen: MP3, OGG, FLAC, WAV oder M4A, gern auch in Unterordnern (ein Album). Ansagen in _dj, Jingles in _jingles (beides kann leer bleiben).{0}3. Im Spiel in ein Fahrzeug steigen, das Radio des Spiels ausschalten und {1} drücken.'
            radioSeen = 'Neue Sender, Lieder und Einstellungen gelten ab dem nächsten Start des Spiels.'
            radioTooMany = 'Nicht alle Dateien gezählt: Nach {0} Dateien hört das Zählen auf.'
            hRadioSettings = 'EINSTELLUNGEN'
            radioOn = 'Autoradio an'; radioOnTag = 'Aus: Die Laufzeit spielt keine eigene Musik (PALMLINE_RADIO=0).'
            radioVolume = 'Lautstärke'; radioVolumeTip = 'Die Lautstärke des Autoradios, 0 bis 100 (Standard 70). Die Lieder werden vorher auf etwa gleiche Lautheit gebracht.'
            radioDj = 'DJ-Ansage oder Jingle nach so vielen Liedern'; radioDjTip = '0: nie. Standard 2. Eine Ansage aus _dj läuft über den Anfang des nächsten Lieds, ein Jingle aus _jingles allein zwischen zwei Liedern; hat ein Sender beides, wechseln sie sich ab.'
            radioKey = 'Taste für den nächsten Sender'; radioKeyTip = 'Schaltet weiter: Sender 1, Sender 2, …, aus, wieder Sender 1. Das Spiel bekommt diese Taste nicht. Die Steuerung hat keinen Radio-Knopf.'
            radioKeyPeriod = 'Punkt ( . )'; radioKeyComma = 'Komma ( , )'
            radioInMenu = 'Eigenes Radio im Radiorad des Autos (Test)'; radioInMenuTag = 'Deine Sender erscheinen als ein Eintrag am Ende des Radiorads im Auto, wie Spotify. Mit der Taste . wechselst du den Sender. Noch im Test: klappt es nicht, läuft das Radio wie bisher.'
            radioGame = 'Immer (ersetzt das Spielradio)'; radioGameTag = 'Spielt deinen Sender in jedem Fahrzeug, egal was das Radio des Spiels macht (PALMLINE_RADIO_GAME_RADIO=any). Seit Palmline 2026.12.19 schaltet die Laufzeit das Radio des Spiels dabei selbst aus; du musst das nicht mehr tun (bei älteren Builds noch von Hand).'
            radioVoice = 'Sprechender DJ'; radioVoiceTip = 'Ein DJ, der zwischen den Liedern spricht: Er sagt den Sender an, das Lied, das kam, und das, das kommt. Gesprochen von Piper auf diesem PC, ohne Internet. Wie oft, bestimmt „DJ-Ansage oder Jingle nach so vielen Liedern“.'
            radioVoiceOff = 'Aus'; radioVoiceAuto = 'Spielsprache'; radioVoiceDe = 'Deutsch'; radioVoiceEn = 'Englisch'
            radioVoiceOffTag = 'Aus: Der Start gibt nichts dazu mit. Im Spiel lässt sich der DJ dann unter F1 › Mod-Einstellungen für jeden Sender einzeln einschalten.'
            radioVoiceOnTag = 'Für alle Sender, über das hinweg, was im Spiel unter F1 › Mod-Einstellungen für einen Sender gewählt ist. „Spielsprache“: Deutsch, wenn das Spiel auf Deutsch läuft, sonst Englisch.'
            radioVoiceNotIn = 'Die gewählte Laufzeit ({0}) hat noch keinen sprechenden DJ.'
            radioPiper = 'Piper-Ordner'; radioPiperTip = 'Der Ordner mit piper.exe (direkt darin oder in seinem Ordner „piper“). Leer: der Ordner, in dem die Laufzeit von selbst sucht.'
            radioVoices = 'Stimmen-Ordner'; radioVoicesTip = 'Der Ordner mit den Stimmen: je eine .onnx-Datei mit ihrer .onnx.json daneben. Leer: der Ordner, in dem die Laufzeit von selbst sucht.'
            radioBrowse = 'Durchsuchen …'; radioBrowsePiper = 'Den Ordner wählen, in dem piper.exe liegt'; radioBrowseVoices = 'Den Ordner mit den Stimmen (.onnx und .onnx.json) wählen'
            radioPathClear = 'Leeren'; radioPathClearTip = 'Wieder den Ordner nehmen, in dem die Laufzeit von selbst sucht.'
            radioPathEmpty = 'Leer: {0}'
            radioPiperFound = 'Piper gefunden: {0}'
            radioPiperMissing = 'Piper nicht gefunden: kein piper.exe in {0} (auch nicht in dessen Ordner „piper“).'
            radioVoicesFound = 'Stimmen gefunden: {0} Deutsch, {1} Englisch, in {2}'
            radioVoicesMissing = 'Keine Stimme gefunden in {0}: Gebraucht wird eine .onnx-Datei mit ihrer .onnx.json daneben, deren Name mit de_ oder en_ beginnt.'
            radioVoiceLangMissing = 'Für {0} fehlt noch eine Stimme.'
            radioVoiceReady = 'Bereit: Der DJ kann sprechen.'
            radioVoiceSwitch = 'So von {0} genannt.'
            voiceGet = 'Piper und Stimmen laden …'
            voiceGetTip = 'Lädt Piper und die Stimmen, die für die gewählte Sprache fehlen, von ihren offiziellen Quellen, je in einer festen Version, in den Ordner, in dem die Laufzeit sie von selbst findet: {0}. Vorher wird gefragt; jede Datei wird nur genommen, wenn Größe und SHA-256 stimmen.'
            voiceGetTitle = 'Piper und Stimmen laden?'
            voiceGetAsk = 'Für den sprechenden DJ fehlt noch etwas. Der Launcher kann es von den offiziellen Quellen laden:{2}{2}{0}{2}{2}Zusammen {3:n1} MB. Ziel: {1}{2}Jede Datei wird erst genommen, wenn ihre Größe und ihr SHA-256 mit den im Launcher festgeschriebenen übereinstimmen; sonst bleibt nichts liegen. Die Dateien stehen unter der Lizenz ihrer Urheber, nicht unter der des Launchers; die Lizenztexte und Modellkarten kommen mit.'
            voiceGetKind_piper = 'Piper {0} für Windows: piper_windows_amd64.zip ({1:n1} MB, entpackt etwa 37 MB){2}Quelle: {3}{2}Lizenz: MIT; darin espeak-ng (GPL-3.0-or-later) und ONNX Runtime (MIT)'
            voiceGetKind_de = 'Deutsche Stimme de_DE-thorsten-high ({1:n1} MB){2}Quelle: {3}{2}Lizenz: CC0 (Thorsten-Voice)'
            voiceGetKind_de_emotional = 'Deutsche Stimme mit Stimmungen de_DE-thorsten_emotional-medium ({1:n1} MB; die Laufzeit nimmt sie für Deutsch zuerst, thorsten-high bleibt als Ersatz){2}Quelle: {3}{2}Lizenz: CC0 (Thorsten-Voice)'
            voiceGetKind_en = 'Englische Stimme en_US-norman-medium ({1:n1} MB){2}Quelle: {3}{2}Lizenz: gemeinfrei (public domain; Aufnahmen von LibriVox)'
            voiceGetYes = 'Laden'
            voiceFetching = 'Lade {0} … {1:n1} von {2:n1} MB'
            voiceFetchingBar = 'Lade Piper und Stimmen'
            voiceGot = 'Geladen und geprüft: {0}, in {1}.'
            voiceFailed = 'Piper und Stimmen nicht geladen ({0}). Nichts davon wurde behalten.'
            voiceBad = '{0} ist nicht die erwartete Datei (SHA-256 {1}, erwartet {2})'
            voiceBadSize = '{0} hat {1:n0} Bytes statt {2:n0}'
            voiceNothing = 'Piper und die Stimmen für die gewählte Sprache sind schon da.'
            voiceOverrideCleared = '„{0}“ hatte nicht, was gebraucht wird: Das Feld ist wieder leer, es gilt der Ordner, in dem die Laufzeit von selbst sucht.'
            voiceLicences = 'Lizenztexte: {0} (LICENSE-piper.md, COPYING-espeak-ng.txt, LICENSE-onnxruntime.txt); die Modellkarten liegen bei den Stimmen.'
            voiceRemove = 'Piper und Stimmen entfernen'
            voiceRemoveTip = 'Entfernt, was der Launcher geladen hat (Piper mit seinen Lizenztexten, die Stimmen mit ihren Modellkarten), aus {0}. Anderes in diesen Ordnern bleibt.'
            voiceRemoveTitle = 'Piper und Stimmen entfernen?'
            voiceRemoveAsk = 'Entfernt wird, was der Launcher geladen hat:{1}{0}{1}{1}Anderes in diesen Ordnern bleibt. Der sprechende DJ schweigt danach, bis Piper und eine Stimme wieder da sind.'
            voiceRemoveYes = 'Entfernen'
            voiceRemoved = 'Piper und Stimmen entfernt ({0} Dateien und Ordner) aus {1}.'
            voiceRemoveFailed = 'Nicht alles ließ sich entfernen: {0}'
            radioVoiceHow = 'So kommen Piper und die Stimmen dazu: Piper für Windows aus den Releases von Piper auf GitHub (rhasspy/piper: piper_windows_amd64.zip, Version 2023.11.14-2) in den Piper-Ordner entpacken. Aus Pipers Stimmenliste (rhasspy/piper-voices) die Stimmen de_DE-thorsten-high und en_US-norman-medium laden, je die .onnx- und die .onnx.json-Datei, und in den Stimmen-Ordner legen. Andere Stimmen gehen auch, wenn sie für Piper 1.0 bis 1.2 gemacht sind; solche mit „Requires Piper 1.5“ (etwa de_DE-thorsten-medium) gehen mit diesem Piper nicht.'
            radioDefault = '{0} (Standard)'
            radioPassed = 'Der nächste Start gibt mit: {0}'
            radioPassedNone = 'Alles wie die Laufzeit es von selbst macht: Der Start gibt nichts dazu mit.'
            radioPassedOwn = 'Die eigenen Schalter des Forks setzen {0}; das hat Vorrang.'
            hRadioHow = 'SO FUNKTIONIERT ES'
            radioHow = 'Wie ein echter Sender: Jeder Sender läuft weiter, während du nicht zuhörst, und beim Einschalten bist du mitten in einem Lied. Die Lieder kommen gemischt, keins wiederholt sich, bevor alle gelaufen sind, mit kurzen Überblendungen. Alle werden auf etwa gleiche Lautheit gebracht; beim ersten Start mit vielen neuen Liedern dauert das Messen eine Weile.{0}Die Musik pausiert im Pausemenü, auf der Karte und in Ladebildschirmen und klingt aus, wenn du aussteigst oder das Radio des Spiels einschaltest. Der Name des Senders und jedes neue Lied stehen kurz unten links. Sie spielt über das Standard-Ausgabegerät von Windows, neben dem Ton des Spiels.'
        }
        en = @{
            play_radio = 'Radio'
            hRadio = 'CAR RADIO'
            radioIntro = 'Your own music in the game: each folder in the radio folder is one station. It plays while you sit in a vehicle with the game''s own radio switched off.'
            radioNoRuntime = 'No runtime is chosen here. Pick a Palmline package under “Preparation”, and its car radio can be set up here.'
            radioNone = 'The runtime chosen ({0}) has no car radio. Only Palmline builds that come with it have one.'
            hRadioFolder = 'RADIO FOLDER'
            radioAt = 'Folder: {0}'
            radioAtMissing = 'The folder is not there yet. “Open radio folder” or “New station” makes it.'
            radioFrom_switch = 'Named so by {0}.'
            radioFrom_package = 'In the package''s data folder (data\radio).'
            radioFrom_own = 'In the runtime''s own data folder.'
            radioShared = 'The stations are yours, not a save''s: every save hears the same ones.'
            radioSharedSave = 'The stations are yours, not a save''s: with the save “{0}” too the game hears these (the start passes the folder as {1}).'
            radioFrom_poke = 'Chosen for a look (-Poke).'
            radioOpen = 'Open radio folder'; radioOpenTip = 'Opens the radio folder in Explorer; makes it first where it is not there yet.'
            radioRefresh = 'Read again'; radioRefreshTip = 'Reads the stations and their files again.'
            radioDocs = 'Guide (radio.md)'; radioDocsTip = 'Opens the car radio''s guide that comes with the runtime: {0}'
            radioNewName = 'Name of the new station'
            radioNew = 'New station'; radioNewTip = 'Makes a folder of this name in the radio folder, with _dj and _jingles in it, and opens it.'
            radioNewEmpty = 'Please type a name for the station first.'
            radioNewBad = '“{0}” cannot be a folder''s name (none of \ / : * ? " < > |, not empty, not ending in a dot or a space).'
            radioNewSkipped = '“{0}” begins with _ or . and would be no station.'
            radioNewExists = 'There is a folder “{0}” in the radio folder already.'
            radioNewMade = 'Station “{0}” made. Put songs in it now; announcements go into _dj, jingles into _jingles.'
            radioNewFailed = 'The station could not be made: {0}'
            radioOpenFailed = 'The folder could not be made or opened: {0}'
            hRadioStations = 'STATIONS'
            radioCounts = '{0} songs   ·   {1} DJ clips   ·   {2} jingles'
            radioNoSongs = 'No songs in it yet: not a station so far.'
            radioStationOpen = 'Open'; radioStationOpenTip = 'Opens this station''s folder in Explorer.'
            radioEmpty = 'No stations yet. To begin:{0}1. “New station” with a name, “Night Drive” say.{0}2. Put songs in its folder: MP3, OGG, FLAC, WAV or M4A, in folders below it too (an album). Announcements into _dj, jingles into _jingles (both may stay empty).{0}3. In the game get into a vehicle, switch the game''s radio off and press {1}.'
            radioSeen = 'New stations, songs and settings count from the game''s next start.'
            radioTooMany = 'Not every file counted: counting stops after {0} files.'
            hRadioSettings = 'SETTINGS'
            radioOn = 'Car radio on'; radioOnTag = 'Off: the runtime plays no music of its own (PALMLINE_RADIO=0).'
            radioVolume = 'Volume'; radioVolumeTip = 'The car radio''s volume, 0 to 100 (default 70). The songs are first brought to about the same loudness.'
            radioDj = 'DJ clip or jingle after this many songs'; radioDjTip = '0: never. Default 2. A clip from _dj plays over the next song''s start, a jingle from _jingles alone between two songs; a station with both takes turns.'
            radioKey = 'Key for the next station'; radioKeyTip = 'Steps on: station 1, station 2, …, off, station 1 again. The game is not given this key. The controller has no radio button.'
            radioKeyPeriod = 'Period ( . )'; radioKeyComma = 'Comma ( , )'
            radioInMenu = 'Own radio on the car''s radio wheel (test)'; radioInMenuTag = 'Your stations appear as one entry at the end of the car''s radio wheel, like Spotify. Press . to switch station. Still in test: if it does not work, the radio plays as before.'
            radioGame = 'Always (replaces the game''s radio)'; radioGameTag = 'Plays your station in any vehicle, whatever the game''s radio does (PALMLINE_RADIO_GAME_RADIO=any). Since Palmline 2026.12.19 the runtime switches the game''s radio off itself then; you need not do that any more (with older builds still by hand).'
            radioVoice = 'Spoken DJ'; radioVoiceTip = 'A DJ who speaks between the songs: names the station, the song that played and the one coming up. Spoken by Piper on this PC, without the internet. How often is set by "DJ clip or jingle after this many songs".'
            radioVoiceOff = 'Off'; radioVoiceAuto = 'Game language'; radioVoiceDe = 'German'; radioVoiceEn = 'English'
            radioVoiceOffTag = 'Off: the start passes nothing for it. In the game the DJ can then be turned on for each station under F1 › Mod settings.'
            radioVoiceOnTag = 'For every station, over what is chosen for a station in the game under F1 › Mod settings. "Game language": German where the game runs in German, else English.'
            radioVoiceNotIn = 'The runtime chosen ({0}) has no spoken DJ yet.'
            radioPiper = 'Piper folder'; radioPiperTip = 'The folder with piper.exe (directly in it or in its folder "piper"). Empty: the folder the runtime looks in by itself.'
            radioVoices = 'Voices folder'; radioVoicesTip = 'The folder with the voices: each a .onnx file with its .onnx.json beside it. Empty: the folder the runtime looks in by itself.'
            radioBrowse = 'Browse …'; radioBrowsePiper = 'Choose the folder piper.exe is in'; radioBrowseVoices = 'Choose the folder with the voices (.onnx and .onnx.json)'
            radioPathClear = 'Clear'; radioPathClearTip = 'Take the folder the runtime looks in by itself again.'
            radioPathEmpty = 'Empty: {0}'
            radioPiperFound = 'Piper found: {0}'
            radioPiperMissing = 'Piper not found: no piper.exe in {0} (nor in its folder "piper").'
            radioVoicesFound = 'Voices found: {0} German, {1} English, in {2}'
            radioVoicesMissing = 'No voice found in {0}: it takes a .onnx file with its .onnx.json beside it, its name beginning with de_ or en_.'
            radioVoiceLangMissing = 'A voice for {0} is still missing.'
            radioVoiceReady = 'Ready: the DJ can speak.'
            radioVoiceSwitch = 'Named so by {0}.'
            voiceGet = 'Fetch Piper and voices …'
            voiceGetTip = 'Fetches Piper and the voices the chosen language is missing from their official sources, each at one fixed version, into the folder the runtime finds them in by itself: {0}. It asks first; each file is taken only if its size and SHA-256 are right.'
            voiceGetTitle = 'Fetch Piper and the voices?'
            voiceGetAsk = 'Something is still missing for the spoken DJ. The launcher can fetch it from the official sources:{2}{2}{0}{2}{2}{3:n1} MB in all. To: {1}{2}Each file is taken only once its size and SHA-256 match the ones written into the launcher; otherwise nothing is kept. The files are under their makers'' licences, not the launcher''s; the licence texts and model cards come with them.'
            voiceGetKind_piper = 'Piper {0} for Windows: piper_windows_amd64.zip ({1:n1} MB, about 37 MB unpacked){2}Source: {3}{2}Licence: MIT; with espeak-ng (GPL-3.0-or-later) and ONNX Runtime (MIT) in it'
            voiceGetKind_de = 'German voice de_DE-thorsten-high ({1:n1} MB){2}Source: {3}{2}Licence: CC0 (Thorsten-Voice)'
            voiceGetKind_de_emotional = 'German voice with moods de_DE-thorsten_emotional-medium ({1:n1} MB; the runtime takes it first for German, thorsten-high stays as the fallback){2}Source: {3}{2}Licence: CC0 (Thorsten-Voice)'
            voiceGetKind_en = 'English voice en_US-norman-medium ({1:n1} MB){2}Source: {3}{2}Licence: public domain (recordings from LibriVox)'
            voiceGetYes = 'Fetch'
            voiceFetching = 'Fetching {0} … {1:n1} of {2:n1} MB'
            voiceFetchingBar = 'Fetching Piper and voices'
            voiceGot = 'Fetched and checked: {0}, in {1}.'
            voiceFailed = 'Piper and voices not fetched ({0}). Nothing of it was kept.'
            voiceBad = '{0} is not the file expected (SHA-256 {1}, expected {2})'
            voiceBadSize = '{0} has {1:n0} bytes instead of {2:n0}'
            voiceNothing = 'Piper and the voices for the chosen language are there already.'
            voiceOverrideCleared = '"{0}" did not have what is needed: the field is empty again, and the folder the runtime looks in by itself counts.'
            voiceLicences = 'Licence texts: {0} (LICENSE-piper.md, COPYING-espeak-ng.txt, LICENSE-onnxruntime.txt); the model cards lie beside the voices.'
            voiceRemove = 'Remove Piper and voices'
            voiceRemoveTip = 'Removes what the launcher fetched (Piper with its licence texts, the voices with their model cards) from {0}. Anything else in these folders stays.'
            voiceRemoveTitle = 'Remove Piper and the voices?'
            voiceRemoveAsk = 'What the launcher fetched is removed:{1}{0}{1}{1}Anything else in these folders stays. The spoken DJ is silent then until Piper and a voice are there again.'
            voiceRemoveYes = 'Remove'
            voiceRemoved = 'Piper and voices removed ({0} files and folders) from {1}.'
            voiceRemoveFailed = 'Not everything could be removed: {0}'
            radioVoiceHow = 'How to get Piper and the voices: unpack Piper for Windows from Piper''s releases on GitHub (rhasspy/piper: piper_windows_amd64.zip, version 2023.11.14-2) into the Piper folder. From Piper''s list of voices (rhasspy/piper-voices) get the voices de_DE-thorsten-high and en_US-norman-medium, each its .onnx and its .onnx.json file, and put them into the voices folder. Other voices work too where they are made for Piper 1.0 to 1.2; those that say "Requires Piper 1.5" (de_DE-thorsten-medium, for one) do not work with this Piper.'
            radioDefault = '{0} (default)'
            radioPassed = 'The next start passes: {0}'
            radioPassedNone = 'All as the runtime does by itself: the start passes nothing for it.'
            radioPassedOwn = 'The fork''s own switches set {0}; they come first.'
            hRadioHow = 'HOW IT WORKS'
            radioHow = 'Like a live station: each station runs on while you are not listening, and when you tune in you join a song in the middle. Songs come shuffled, none repeats before all have played, with short crossfades. All are brought to about the same loudness; the first start with many new songs takes a while for that.{0}The music pauses in the pause menu, on the map and on loading screens, and fades out when you get out or switch the game''s radio on. The station''s name and each new song show briefly in the bottom left corner. It plays on Windows'' default sound output, beside the game''s own sound.'
        }
    }
    # (The Palmline Launcher has no forks: the switches typed there are the player's own.)
    if ($script:edition) { $more.de.radioPassedOwn = 'Deine eigenen Schalter setzen {0}; das hat Vorrang.'; $more.en.radioPassedOwn = 'Your own switches set {0}; they come first.' }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}

# ---- The settings ----
# (Taken from launcher.json as they were written; anything else is the default.)
if ($config.radioOn -isnot [bool]) { $config.radioOn = $true }
if ($config.radioGameRadio -isnot [bool]) { $config.radioGameRadio = $false }
if ($config.radioInMenu -isnot [bool]) { $config.radioInMenu = $false }
# (The spoken DJ: '' is off, the runtime's own choice per station.)
$config.radioDjVoice = "$($config.radioDjVoice)".Trim().ToLowerInvariant()
if (@('', 'auto', 'de', 'en') -notcontains $config.radioDjVoice) { $config.radioDjVoice = '' }
$config.radioPiper = "$($config.radioPiper)".Trim()
$config.radioVoices = "$($config.radioVoices)".Trim()
$n = 0
$config.radioVolume = if ([int]::TryParse("$($config.radioVolume)", [ref]$n)) { [math]::Max(0, [math]::Min(100, $n)) } else { 70 }
$config.radioDjEvery = if ([int]::TryParse("$($config.radioDjEvery)", [ref]$n)) { [math]::Max(0, [math]::Min(100, $n)) } else { 2 }
$config.radioKey = "$($config.radioKey)".Trim()
if ($config.radioKey -notmatch '^(\.|,|[A-Za-z][A-Za-z0-9]{0,15}|0x[0-9A-Fa-f]{2})$') { $config.radioKey = '.' }
# The keys offered (a name as controls.ini writes it; '.' is the runtime's own).
$script:radioKeys = @('.', 'Comma', 'F10', 'F11', 'F12', 'Insert', 'Home', 'End', 'PageUp', 'PageDown', 'Num0', 'NumAdd', 'NumSubtract', 'NumMultiply', 'NumDivide')

# ---- What the runtime has, and where its stations are ----
# The name the runtime reads its switches by (PALMLINE, or another of larp's family).
function Get-RadioKin { if ($script:kin) { "$($script:kin)" } else { 'PALMLINE' } }
$script:radioSeen = @{}
# Whether the runtime chosen has the car radio: its program names <NAME>_RADIO_DJ_EVERY.
function Test-RadioIn {
    if (-not $script:victory -or -not $script:kin) { return $false }
    # (A checkout not built yet: by its source, a crate of the radio.)
    if ($script:planned) { return [bool](@(Get-ChildItem -LiteralPath (Join-Path $script:root 'crates') -Directory -Filter '*-radio' -ErrorAction SilentlyContinue).Count) }
    try { $file = Get-Item -LiteralPath $script:victory -ErrorAction Stop } catch { return $false }
    $key = "$($file.FullName)|$($file.Length)|$($file.LastWriteTimeUtc.Ticks)|$($script:kin)"
    if (-not $script:radioSeen.ContainsKey($key)) {
        $has = $false
        try { $has = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($file.FullName)).Contains("$($script:kin)_RADIO_DJ_EVERY") } catch { }
        $script:radioSeen[$key] = $has
    }
    [bool]$script:radioSeen[$key]
}
# Whether the runtime chosen shows the player's radio on the car's radio wheel when told so: its
# program names <NAME>_RADIO_IN_MENU (Set-Runtime reads that into kinHas). A program from before
# it is offered nothing.
function Test-RadioInMenu { [bool]($script:victory -and $script:kin -and $script:kinHas -and $script:kinHas["$($script:kin)_RADIO_IN_MENU"]) }
# Whether the runtime chosen has the spoken DJ: its program names <NAME>_RADIO_DJ_VOICE (kinHas).
function Test-RadioVoiceIn { [bool]($script:victory -and $script:kin -and $script:kinHas -and $script:kinHas["$($script:kin)_RADIO_DJ_VOICE"]) }
# A variable the fork's own switches set, else Windows' environment: its value and who set it, or $null.
function Get-RadioVariable($name) {
    $extra = Get-Switches
    if ($extra.Contains($name) -and "$($extra[$name])".Trim()) { return "$($extra[$name])".Trim() }
    $v = "$([Environment]::GetEnvironmentVariable($name))".Trim()
    if ($v) { return $v }
    $null
}
# The radio folder and why it is that one: `dir`, `from` (switch, package, own, poke) and `by`
# (the variable that named it, for `switch`). The save chosen plays no part: the stations are the
# player's, the same for every save (Get-RadioSwitches tells the runtime so where a save is chosen).
function Get-RadioPlace([switch]$NoPoke) {
    if ($script:radioPokeDir -and -not $NoPoke) { return @{ dir = $script:radioPokeDir; from = 'poke'; by = '' } }
    $kin = Get-RadioKin
    $n = "$($kin)_RADIO_DIR"; $v = Get-RadioVariable $n
    if ($v) { return @{ dir = $v; from = 'switch'; by = $n } }
    $n = "$($kin)_DATA_DIR"; $v = Get-RadioVariable $n
    if ($v) { return @{ dir = (Join-Path $v 'radio'); from = 'switch'; by = $n } }
    if ($script:kinPackage) { return @{ dir = (Join-Path $script:kinPackage 'data\radio'); from = 'package'; by = '' } }
    $base = [Environment]::GetFolderPath('LocalApplicationData')
    @{ dir = (Join-Path $base "$($kin.ToLowerInvariant())\data\radio"); from = 'own'; by = '' }
}
# Whether a start gives the runtime the folder of the save chosen as its data folder, so that it
# would look for its stations there: then it is told <NAME>_RADIO_DIR (Get-RadioSwitches).
function Test-RadioSaveData {
    if (-not $config.save) { return $false }
    $n = "$(Get-RadioKin)_DATA_DIR"
    if (Get-RadioVariable $n) { return $false }
    $paths = Get-PathSettings
    $paths.Contains($n) -and [bool]"$($paths[$n])"
}
# The guide beside the runtime (docs\radio.md of its package or checkout), or ''.
function Get-RadioDocs {
    $dirs = @()
    if ($script:victory) { $dirs += Split-Path $script:victory }
    if ($script:kinPackage) { $dirs += $script:kinPackage }
    if ($script:root) { $dirs += $script:root }
    foreach ($d in $dirs) { $f = Join-Path $d 'docs\radio.md'; if (Test-Path -LiteralPath $f -PathType Leaf) { return $f } }
    ''
}

# ---- The spoken DJ: Piper and its voices ----
# Where the runtime looks for Piper (`what` piper) or the voices (voices): `dir`, and `from`
# (switch: a variable the fork's own switches or Windows set, `by` names it; setting: the
# launcher's; own: _voice\piper or _voice\voices in the radio folder).
function Get-RadioVoicePlace([string]$what) {
    $kin = Get-RadioKin
    $n = if ($what -eq 'piper') { "$($kin)_RADIO_PIPER" } else { "$($kin)_RADIO_VOICES" }
    $v = Get-RadioVariable $n
    if ($v) { return @{ dir = $v; from = 'switch'; by = $n } }
    $set = if ($what -eq 'piper') { "$($config.radioPiper)" } else { "$($config.radioVoices)" }
    if ($set) { return @{ dir = $set; from = 'setting'; by = '' } }
    @{ dir = (Join-Path (Get-RadioPlace -NoPoke).dir "_voice\$what"); from = 'own'; by = '' }
}
# Piper's program as the runtime finds it: the file named, else piper.exe in the folder or in its
# folder "piper"; '' where there is none.
function Find-RadioPiper([string]$path) {
    if (-not $path) { return '' }
    try {
        if ([IO.File]::Exists($path)) { return $path }
        foreach ($f in (Join-Path $path 'piper.exe'), (Join-Path $path 'piper\piper.exe')) { if ([IO.File]::Exists($f)) { return $f } }
    } catch { }
    ''
}
# The voices in `$dir` as the runtime takes them: *.onnx with its .onnx.json beside it, of a
# language the DJ speaks by the start of its name (de_..., en_...): how many of each.
function Get-RadioVoiceCount([string]$dir) {
    $n = @{ de = 0; en = 0 }
    if (-not $dir -or -not [IO.Directory]::Exists($dir)) { return $n }
    try { $files = [IO.Directory]::GetFiles($dir, '*.onnx') } catch { $files = @() }
    foreach ($f in $files) {
        if (-not $f.EndsWith('.onnx', [StringComparison]::OrdinalIgnoreCase) -or -not [IO.File]::Exists("$f.json")) { continue }
        $lang = ([IO.Path]::GetFileNameWithoutExtension($f) -split '[-_]', 2)[0].ToLowerInvariant()
        if ($n.ContainsKey($lang)) { $n[$lang]++ }
    }
    $n
}
# What is found for the spoken DJ: the lines to say and whether it can speak (`ready`).
function Get-RadioVoiceState {
    $piper = Get-RadioVoicePlace 'piper'; $voices = Get-RadioVoicePlace 'voices'
    $exe = Find-RadioPiper $piper.dir
    $n = Get-RadioVoiceCount $voices.dir
    $lines = @()
    $lines += if ($exe) { T 'radioPiperFound' @($exe) } else { T 'radioPiperMissing' @($piper.dir) }
    if ($piper.from -eq 'switch') { $lines[-1] += ' ' + (T 'radioVoiceSwitch' @($piper.by)) }
    $lines += if ($n.de + $n.en) { T 'radioVoicesFound' @($n.de, $n.en, $voices.dir) } else { T 'radioVoicesMissing' @($voices.dir) }
    if ($voices.from -eq 'switch') { $lines[-1] += ' ' + (T 'radioVoiceSwitch' @($voices.by)) }
    $want = "$($config.radioDjVoice)"
    $langOk = $true
    if (($want -eq 'de' -or $want -eq 'en') -and ($n.de + $n.en) -and -not $n[$want]) { $lines += T 'radioVoiceLangMissing' @((T $(if ($want -eq 'de') { 'radioVoiceDe' } else { 'radioVoiceEn' }))); $langOk = $false }
    $ready = [bool]$exe -and [bool]($n.de + $n.en) -and $langOk
    if ($ready) { $lines += T 'radioVoiceReady' }
    @{ lines = $lines; ready = $ready; piper = $piper; voices = $voices }
}

# ---- Fetching Piper and its voices ----
# Piper and its voices are not the launcher's to bring, but their makers' (Piper: MIT, with
# espeak-ng under GPL-3.0-or-later and ONNX Runtime under MIT in its Windows build; the German
# voice CC0, the English one public domain). "Fetch Piper and voices …" (and the question when the
# spoken DJ is set and something is missing) fetches what the chosen language lacks from their
# official sources, each at one fixed version: Piper's Windows build from its release on GitHub,
# the voices from rhasspy/piper-voices on Hugging Face at a fixed revision, with their model cards,
# and the licence texts of Piper, espeak-ng and ONNX Runtime from their repositories at fixed
# commits. Nothing is fetched before the question, which names the source, the licence, the size
# and the folder, is answered with yes. Every file goes to _voice\.fetch-<this process> first and
# is taken only if its size and SHA-256 are the ones written down; if one is not, or anything fails,
# that folder goes and nothing is kept. Then they go where the runtime looks by itself, so no folder
# has to be named: the zip unpacked into _voice\piper (piper.exe in _voice\piper\piper), the licence
# texts beside it, the voices and their model cards into _voice\voices, each in place of one of the
# same name only. "Remove Piper and voices" takes away only these.
$script:voiceVoicesAt = 'https://huggingface.co/rhasspy/piper-voices/resolve/375a0fe641dea077c2a47b4e9a056d6da521eed3/'
$script:voiceGet = [ordered]@{
    piper = @{ version = '2023.11.14-2'; page = 'https://github.com/rhasspy/piper/releases/tag/2023.11.14-2'
        files = @(
            @{ name = 'piper_windows_amd64.zip'; to = 'zip'; size = 22477236; sha = 'f3c58906402b24f3a96d92145f58acba6d86c9b5db896d207f78dc80811efcea'; url = 'https://github.com/rhasspy/piper/releases/download/2023.11.14-2/piper_windows_amd64.zip' }
            @{ name = 'LICENSE-piper.md'; to = 'piper'; size = 1071; sha = '4cd71dece7037f1d6d93cce7570c57ab75ea9ac566fd4990be2f3ab08d15b47f'; url = 'https://raw.githubusercontent.com/rhasspy/piper/38917ffd8c0e219c6581d73e07b30ef1d572fce1/LICENSE.md' }
            @{ name = 'COPYING-espeak-ng.txt'; to = 'piper'; size = 35147; sha = '8ceb4b9ee5adedde47b31e975c1d90c73ad27b6b165a1dcd80c7c545eb65b903'; url = 'https://raw.githubusercontent.com/espeak-ng/espeak-ng/2e9a5fccbb0095e87b2769e9249ea1f821918ecd/COPYING' }
            @{ name = 'LICENSE-onnxruntime.txt'; to = 'piper'; size = 1073; sha = '2f07c72751aed99790b8a4869cf2311df85a860b22ded05fa22803587a48922c'; url = 'https://raw.githubusercontent.com/microsoft/onnxruntime/c57cf374b67f72575546d7b4c69a1af4972e2b54/LICENSE' }
        ) }
    de = @{ version = 'v1.0.0'; page = 'https://huggingface.co/rhasspy/piper-voices/tree/v1.0.0/de/de_DE/thorsten/high'
        files = @(
            @{ name = 'de_DE-thorsten-high.onnx'; to = 'voices'; size = 113895201; sha = '9df1c43c61149ef9b39e618e2b861fbe41e1fcea9390b2dac62e8761573ea4f1'; url = $script:voiceVoicesAt + 'de/de_DE/thorsten/high/de_DE-thorsten-high.onnx' }
            @{ name = 'de_DE-thorsten-high.onnx.json'; to = 'voices'; size = 4875; sha = '6de734444e4c3f9e33b7ebe2746dbc19b71e85f613e79c65acf623200b99a76a'; url = $script:voiceVoicesAt + 'de/de_DE/thorsten/high/de_DE-thorsten-high.onnx.json' }
            @{ name = 'de_DE-thorsten-high.MODEL_CARD.md'; to = 'voices'; size = 281; sha = '35cd458c7691a668ec59c63eec3ccad5c7ce7ed36c9f946766616b266a038d57'; url = $script:voiceVoicesAt + 'de/de_DE/thorsten/high/MODEL_CARD' }
        ) }
    de_emotional = @{ version = 'v1.0.0'; page = 'https://huggingface.co/rhasspy/piper-voices/tree/v1.0.0/de/de_DE/thorsten_emotional/medium'
        files = @(
            @{ name = 'de_DE-thorsten_emotional-medium.onnx'; to = 'voices'; size = 76745905; sha = 'c1764e652266cd6dcebf1b95c61973df5970a5f5272e94b655ff1ddf9a99d1ff'; url = $script:voiceVoicesAt + 'de/de_DE/thorsten_emotional/medium/de_DE-thorsten_emotional-medium.onnx' }
            @{ name = 'de_DE-thorsten_emotional-medium.onnx.json'; to = 'voices'; size = 5031; sha = '92895b9e99f7cfc13f4a9879da615c3d6e0baa4d660e26d7b685abdd27a6d1d3'; url = $script:voiceVoicesAt + 'de/de_DE/thorsten_emotional/medium/de_DE-thorsten_emotional-medium.onnx.json' }
            @{ name = 'de_DE-thorsten_emotional-medium.MODEL_CARD.md'; to = 'voices'; size = 302; sha = '7c3201dbccb062f071a3cdda0dce7eb05fe1f889fba2c6180994f97ec5eeafd8'; url = $script:voiceVoicesAt + 'de/de_DE/thorsten_emotional/medium/MODEL_CARD' }
        ) }
    en = @{ version = 'v1.0.0'; page = 'https://huggingface.co/rhasspy/piper-voices/tree/v1.0.0/en/en_US/norman/medium'
        files = @(
            @{ name = 'en_US-norman-medium.onnx'; to = 'voices'; size = 63531379; sha = 'b9739443232a80a59c7d18810dd856899bf16a7964725f5ab81ea49b1351cb71'; url = $script:voiceVoicesAt + 'en/en_US/norman/medium/en_US-norman-medium.onnx' }
            @{ name = 'en_US-norman-medium.onnx.json'; to = 'voices'; size = 4968; sha = '6c2db7f558a4a8deb9fe822583c1c5105f6c4e834dd0f9de8ad17a888ee9fe1d'; url = $script:voiceVoicesAt + 'en/en_US/norman/medium/en_US-norman-medium.onnx.json' }
            @{ name = 'en_US-norman-medium.MODEL_CARD.md'; to = 'voices'; size = 528; sha = '60eaf4d10009d1bd4a1aa555d337dae00f60421d72fee415b9139a021e7cb5d0'; url = $script:voiceVoicesAt + 'en/en_US/norman/medium/MODEL_CARD' }
        ) }
}
$script:voiceFetch = $null
# (For whoever tests it, -Poke radio=voiceget:<folder or URL>: the files are asked for there, by
# their names, instead of from their sources; their sizes and SHA-256 count all the same.)
$script:voiceGetFrom = ''
# The folder the runtime looks in by itself: _voice in the radio folder.
function Get-VoiceRoot { Join-Path (Get-RadioPlace -NoPoke).dir '_voice' }
function Get-VoiceKindSize($kind) { [double](@($script:voiceGet[$kind].files | ForEach-Object { $_.size }) | Measure-Object -Sum).Sum }
# The languages the spoken DJ as chosen speaks: auto (and off, whose stations each choose in the
# game) both, else the one chosen.
function Get-VoiceLangs { switch ("$($config.radioDjVoice)") { 'de' { @('de') } 'en' { @('en') } default { @('de', 'en') } } }
# What is missing where the runtime will look (the folders named, else its own): piper, de, en.
function Get-VoiceNeeded {
    $out = @()
    if (-not (Find-RadioPiper (Get-RadioVoicePlace 'piper').dir)) { $out += 'piper' }
    $n = Get-RadioVoiceCount (Get-RadioVoicePlace 'voices').dir
    # (German missing: thorsten-high and the voice with moods, which the runtime takes first.)
    foreach ($l in Get-VoiceLangs) { if (-not $n[$l]) { $out += $l; if ($l -eq 'de') { $out += 'de_emotional' } } }
    $out
}
# Whether something the launcher fetched lies where the runtime looks by itself.
function Test-VoiceFetched {
    $root = Get-VoiceRoot
    if (Test-Path -LiteralPath (Join-Path $root 'piper\piper\piper.exe')) { return $true }
    foreach ($kind in $script:voiceGet.Keys) { foreach ($f in $script:voiceGet[$kind].files) { if ($f.to -ne 'zip' -and (Test-Path -LiteralPath (Join-Path $root "$($f.to)\$($f.name)"))) { return $true } } }
    $false
}
# '' if `$file` is the one written down (its size, then its SHA-256), else why not.
function Test-VoiceFile($file, $want) {
    try {
        $size = (New-Object IO.FileInfo $file).Length
        if ($size -ne $want.size) { return T 'voiceBadSize' @($want.name, $size, $want.size) }
        $sha = [Security.Cryptography.SHA256]::Create(); $in = [IO.File]::OpenRead($file)
        try { $has = [BitConverter]::ToString($sha.ComputeHash($in)).Replace('-', '').ToLowerInvariant() } finally { $in.Dispose(); $sha.Dispose() }
        if ($has -ne $want.sha) { return T 'voiceBad' @($want.name, $has, $want.sha) }
        ''
    } catch { "$($_.Exception.Message)" }
}
function Get-VoiceAskText($kinds) {
    $mb = 0.0
    $parts = foreach ($kind in $kinds) {
        $g = $script:voiceGet[$kind]; $size = (Get-VoiceKindSize $kind) / 1MB; $mb += $size
        T "voiceGetKind_$kind" @($g.version, $size, "`n", $g.page)
    }
    T 'voiceGetAsk' @(($parts -join "`n`n"), (Get-VoiceRoot), "`n", $mb)
}
# The button pressed, or the spoken DJ set while something is missing: the question, then the
# fetch beside the window (Step-VoiceFetch, by the timer). `-Now`: no question, and the fetch is
# seen to its end here (-Poke radio=voiceget).
function Request-VoiceGet([switch]$Now) {
    if ($script:voiceFetch) { return }
    $kinds = @(Get-VoiceNeeded)
    if (-not $kinds.Count) { Say (T 'voiceNothing'); return }
    if (-not $Now) {
        if ($Shot -or $PrintStart) { return }
        if (-not (Show-Ask (T 'voiceGetTitle') (Get-VoiceAskText $kinds) (T 'voiceGetYes') (T 'askNo'))) { return }
    }
    $root = Get-VoiceRoot
    $stage = Join-Path $root ".fetch-$PID"
    $jobs = foreach ($kind in $kinds) { foreach ($f in $script:voiceGet[$kind].files) { @{ kind = $kind; want = $f; url = $(if ($script:voiceGetFrom) { $script:voiceGetFrom.TrimEnd('/', '\') + '/' + $f.name } else { $f.url }); part = (Join-Path $stage "$($f.name).part") } } }
    $script:voiceFetch = @{ kinds = $kinds; jobs = @($jobs); at = -1; root = $root; stage = $stage; began = Get-Date; total = [double](@($jobs | ForEach-Object { $_.want.size }) | Measure-Object -Sum).Sum; done = 0.0; said = '' }
    try {
        foreach ($old in @(Get-ChildItem -LiteralPath $root -Directory -Filter '.fetch-*' -Force -ErrorAction SilentlyContinue)) { Remove-Item -LiteralPath $old.FullName -Recurse -Force -ErrorAction SilentlyContinue }
        [void][IO.Directory]::CreateDirectory($stage)
    } catch { Stop-VoiceFetch "$($_.Exception.Message)"; return }
    if ($Now) { Invoke-VoiceFetchNow; return }
    Start-VoiceNext
    Show-Radio
}
# The fetch seen to its end here, one file after the other (-Poke radio=voiceget: the window's
# timer does not run then).
function Invoke-VoiceFetchNow {
    $f = $script:voiceFetch
    foreach ($j in $f.jobs) {
        $why = ''
        try { $client = New-Object Net.WebClient; Set-WebClient $client; try { $client.DownloadFile([Uri]$j.url, $j.part) } finally { $client.Dispose() } } catch { $why = "$($_.Exception.Message)" }
        if ($why -and (Start-VoiceCurl $j)) { $j.process.WaitForExit(); $why = if ($j.process.ExitCode) { "curl $($j.process.ExitCode)" } else { '' } }
        if (-not $why) { $why = Test-VoiceFile $j.part $j.want }
        if ($why) { Stop-VoiceFetch $(if ($why -like "$($j.want.name)*") { $why } else { "$($j.want.name): $why" }); return }
        $f.done += $j.want.size
    }
    Complete-VoiceFetch
}
# The next file, first by .NET, then (where that fails) by Windows' curl.exe.
function Start-VoiceNext {
    $f = $script:voiceFetch
    $f.at++
    if ($f.at -ge $f.jobs.Count) { Complete-VoiceFetch; return }
    $j = $f.jobs[$f.at]
    try {
        $client = New-Object Net.WebClient; Set-WebClient $client
        $j.client = $client; $j.task = $client.DownloadFileTaskAsync([Uri]$j.url, $j.part)
    } catch { $j.client = $null; $j.why = "$($_.Exception.Message)"; if (-not (Start-VoiceCurl $j)) { Stop-VoiceFetch "$($j.want.name): $($j.why)" } }
}
function Start-VoiceCurl($j) {
    $curl = Get-Curl
    if (-not $curl -or $j.curled -or $j.url -notlike 'https://*') { return $false }
    $j.curled = $true
    try {
        if (Test-Path -LiteralPath $j.part) { Remove-Item -LiteralPath $j.part -Force -ErrorAction Stop }
        $line = @('--silent', '--fail', '--location', '--proto', '=https', '--connect-timeout', '20', '--max-time', '1800', '--user-agent', 'VIctory-Launcher', '--output', ('"{0}"' -f (Split-Path -Leaf $j.part)), ('"{0}"' -f $j.url))
        $p = Start-Process -FilePath $curl -ArgumentList $line -WorkingDirectory (Get-Literal (Split-Path $j.part)) -WindowStyle Hidden -PassThru
        $null = $p.Handle
        $j.process = $p
        $true
    } catch { $false }
}
# Given up: the folder being filled goes, nothing is kept.
function Stop-VoiceFetch($why) {
    $f = $script:voiceFetch
    $script:voiceFetch = $null
    if ($f) {
        foreach ($j in $f.jobs) { try { if ($j.client) { $j.client.CancelAsync(); $j.client.Dispose() } } catch { }; try { if ($j.process -and -not $j.process.HasExited) { $j.process.Kill() } } catch { } }
        try { if (Test-Path -LiteralPath $f.stage) { Remove-Item -LiteralPath $f.stage -Recurse -Force -ErrorAction Stop } } catch { }
    }
    Say (T 'voiceFailed' @("$why".Trim()))
    if ($null -eq $script:step -and -not $script:queue.Count) { Hide-Progress }
    Show-Radio
}
# (Each look of the window's timer.)
function Step-VoiceFetch {
    $f = $script:voiceFetch
    if (-not $f -or $f.at -lt 0 -or $f.at -ge $f.jobs.Count) { return }
    $j = $f.jobs[$f.at]
    $ended = if ($j.process) { $j.process.HasExited } elseif ($j.task) { $j.task.IsCompleted } else { $true }
    if (-not $ended) {
        $now = 0.0; try { if (Test-Path -LiteralPath $j.part) { $now = [double](New-Object IO.FileInfo $j.part).Length } } catch { }
        # (Too much is never taken: a file larger than written down is given up at once; and one
        # that has not grown for a minute is given up too.)
        if ($now -gt $j.want.size) { Stop-VoiceFetch (T 'voiceBadSize' @($j.want.name, $now, $j.want.size)); return }
        if ($now -ne $j.seen) { $j.seen = $now; $j.seenAt = Get-Date } elseif ($j.seenAt -and ((Get-Date) - $j.seenAt).TotalSeconds -gt 60) { Stop-VoiceFetch "$($j.want.name): no data for 60 s"; return }
        $f.said = T 'voiceFetching' @($j.want.name, (($f.done + $now) / 1MB), ($f.total / 1MB))
        if ($script:voiceSay) { $script:voiceSay.Text = $f.said }
        if ($null -eq $script:step -and -not $script:queue.Count -and $window) { Show-Progress (T 'voiceFetchingBar') ([int](($f.done + $now) / 1MB)) ([int]($f.total / 1MB)) ((Get-Date) - $f.began).TotalSeconds 'MB' }
        return
    }
    $why = ''
    if ($j.process) { if ($j.process.ExitCode -ne 0) { $why = "curl $($j.process.ExitCode)" } }
    elseif ($j.task) {
        if ($j.task.Status -ne 'RanToCompletion') { $e = $j.task.Exception; while ($e -and $e.InnerException) { $e = $e.InnerException }; $why = if ($e) { "$($e.Message)" } else { 'canceled' } }
        try { $j.client.Dispose() } catch { }
        $j.client = $null; $j.task = $null
        if ($why -and (Start-VoiceCurl $j)) { return }
    }
    if (-not $why) { $why = Test-VoiceFile $j.part $j.want }
    if ($why) { Stop-VoiceFetch $(if ($why -like "$($j.want.name)*") { $why } else { "$($j.want.name): $why" }); return }
    $f.done += $j.want.size
    Start-VoiceNext
}
# All fetched and checked: unpacked and put where the runtime looks, each in place of one of the
# same name only; the folder of the fetch goes.
function Complete-VoiceFetch {
    $f = $script:voiceFetch
    $root = $f.root; $stage = $f.stage
    try {
        foreach ($j in $f.jobs) { $why = Test-VoiceFile $j.part $j.want; if ($why) { throw $why } }
        $zip = @($f.jobs | Where-Object { $_.want.to -eq 'zip' })
        if ($zip.Count) {
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            $unz = Join-Path $stage 'unpacked'
            [IO.Compression.ZipFile]::ExtractToDirectory($zip[0].part, $unz)
            if (-not (Test-Path -LiteralPath (Join-Path $unz 'piper\piper.exe') -PathType Leaf)) { throw 'piper.exe is not in the zip' }
            $dir = Join-Path $root 'piper'
            [void][IO.Directory]::CreateDirectory($dir)
            $to = Join-Path $dir 'piper'
            if (Test-Path -LiteralPath $to) { Remove-Item -LiteralPath $to -Recurse -Force -ErrorAction Stop }
            [IO.Directory]::Move((Join-Path $unz 'piper'), $to)
        }
        foreach ($j in @($f.jobs | Where-Object { $_.want.to -ne 'zip' })) {
            $dir = Join-Path $root $j.want.to
            [void][IO.Directory]::CreateDirectory($dir)
            $to = Join-Path $dir $j.want.name
            if (Test-Path -LiteralPath $to) { Remove-Item -LiteralPath $to -Force -ErrorAction Stop }
            [IO.File]::Move($j.part, $to)
        }
    } catch { Stop-VoiceFetch "$($_.Exception.Message)"; return }
    $script:voiceFetch = $null
    try { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction Stop } catch { }
    $names = @(foreach ($k in $f.kinds) { switch ($k) { 'piper' { "Piper $($script:voiceGet.piper.version)" } 'de' { 'de_DE-thorsten-high' } 'de_emotional' { 'de_DE-thorsten_emotional-medium' } 'en' { 'en_US-norman-medium' } } })
    Say (T 'voiceGot' @(($names -join ', '), $root))
    # (A folder named in the settings that lacks what is needed: emptied, so the runtime's own counts.)
    if ($config.radioPiper -and -not (Find-RadioPiper $config.radioPiper)) { Say (T 'voiceOverrideCleared' @($config.radioPiper)); $config.radioPiper = '' }
    if ($config.radioVoices) { $n = Get-RadioVoiceCount $config.radioVoices; if (@(Get-VoiceLangs | Where-Object { -not $n[$_] }).Count) { Say (T 'voiceOverrideCleared' @($config.radioVoices)); $config.radioVoices = '' } }
    Save-Config
    if ($null -eq $script:step -and -not $script:queue.Count) { Hide-Progress }
    Show-Radio
}
# What "Remove Piper and voices" takes away: the paths of what the launcher fetched that are there.
function Get-VoiceFetchedPaths {
    $root = Get-VoiceRoot
    $out = @()
    $exe = Join-Path $root 'piper\piper'
    if (Test-Path -LiteralPath (Join-Path $exe 'piper.exe')) { $out += $exe }
    foreach ($kind in $script:voiceGet.Keys) { foreach ($f in $script:voiceGet[$kind].files) { if ($f.to -ne 'zip') { $p = Join-Path $root "$($f.to)\$($f.name)"; if (Test-Path -LiteralPath $p) { $out += $p } } } }
    $out
}
function Remove-VoiceFetched([switch]$Now) {
    if ($script:voiceFetch) { return }
    $paths = @(Get-VoiceFetchedPaths)
    if (-not $paths.Count) { return }
    if (-not $Now) {
        if ($Shot -or $PrintStart) { return }
        if (-not (Show-Ask (T 'voiceRemoveTitle') (T 'voiceRemoveAsk' @((($paths | ForEach-Object { "  $_" }) -join "`n"), "`n")) (T 'voiceRemoveYes') (T 'askNo'))) { return }
    }
    $gone = 0; $bad = @()
    foreach ($p in $paths) { try { Remove-Item -LiteralPath $p -Recurse -Force -ErrorAction Stop; $gone++ } catch { $bad += "$($_.Exception.Message)" } }
    # (The folders left empty go too.)
    $root = Get-VoiceRoot
    foreach ($d in (Join-Path $root 'piper'), (Join-Path $root 'voices'), $root) { try { if ([IO.Directory]::Exists($d) -and -not @([IO.Directory]::EnumerateFileSystemEntries($d)).Count) { [IO.Directory]::Delete($d) } } catch { } }
    if ($bad.Count) { Say (T 'voiceRemoveFailed' @(($bad -join '; '))) } else { Say (T 'voiceRemoved' @($gone, $root)) }
    Show-Radio
}
if ($timer) { $timer.Add_Tick({ if ($script:voiceFetch) { Step-VoiceFetch } }) }

# ---- The stations, counted as the runtime counts them ----
$script:radioKinds = @('mp3', 'ogg', 'oga', 'flac', 'wav', 'm4a', 'mp4', 'aac')
# (Counting stops after so many files of a station: a whole disk named by mistake is not read through.)
$script:radioMost = 200000
function Test-RadioSkipped([string]$name) { $name.StartsWith('_') -or $name.StartsWith('.') }
function Test-RadioPlayable([string]$name) {
    if (Test-RadioSkipped $name) { return $false }
    $i = $name.LastIndexOf('.')
    $i -gt 0 -and $script:radioKinds -contains $name.Substring($i + 1).ToLowerInvariant()
}
# The songs in `$dir` and below it (8 levels down at most), and whether counting stopped.
function Get-RadioSongCount([string]$dir) {
    $count = 0; $seen = 0
    $todo = New-Object Collections.Stack
    $todo.Push(@($dir, 0))
    while ($todo.Count) {
        $d, $depth = $todo.Pop()
        try { $files = [IO.Directory]::GetFiles($d) } catch { $files = @() }
        foreach ($f in $files) { $seen++; if (Test-RadioPlayable ([IO.Path]::GetFileName($f))) { $count++ } }
        if ($seen -ge $script:radioMost) { return @{ songs = $count; cut = $true } }
        if ($depth -ge 8) { continue }
        try { $subs = [IO.Directory]::GetDirectories($d) } catch { $subs = @() }
        foreach ($s in $subs) { if (-not (Test-RadioSkipped ([IO.Path]::GetFileName($s)))) { $todo.Push(@($s, ($depth + 1))) } }
    }
    @{ songs = $count; cut = $false }
}
# The clips directly in `$dir` (_dj, _jingles).
function Get-RadioClipCount([string]$dir) {
    if (-not [IO.Directory]::Exists($dir)) { return 0 }
    try { @([IO.Directory]::GetFiles($dir) | Where-Object { Test-RadioPlayable ([IO.Path]::GetFileName($_)) }).Count } catch { 0 }
}
# The folders of `$root` that may be stations, by name (case left aside): name, dir, songs, dj,
# jingles, cut. Those without songs are among them (`songs` 0): the runtime passes them over.
function Get-RadioStations([string]$root) {
    if (-not $root -or -not [IO.Directory]::Exists($root)) { return @() }
    try { $dirs = [IO.Directory]::GetDirectories($root) } catch { return @() }
    $list = foreach ($d in $dirs) {
        $name = [IO.Path]::GetFileName($d)
        if (Test-RadioSkipped $name) { continue }
        $c = Get-RadioSongCount $d
        @{ name = $name; dir = $d; songs = $c.songs; cut = $c.cut; dj = (Get-RadioClipCount (Join-Path $d '_dj')); jingles = (Get-RadioClipCount (Join-Path $d '_jingles')) }
    }
    @($list | Sort-Object { $_.name.ToLowerInvariant() })
}

# ---- What a start passes ----
# The radio's switches, by the runtime's names, each only where it is not the default (none for a
# runtime without the radio).
function Get-RadioSwitches {
    $out = [ordered]@{}
    if (-not (Test-RadioIn)) { return $out }
    $kin = Get-RadioKin
    if (-not $config.radioOn) { $out["$($kin)_RADIO"] = '0'; return $out }
    if ([int]$config.radioVolume -ne 70) { $out["$($kin)_RADIO_VOLUME"] = "$([int]$config.radioVolume)" }
    if ([int]$config.radioDjEvery -ne 2) { $out["$($kin)_RADIO_DJ_EVERY"] = "$([int]$config.radioDjEvery)" }
    if ("$($config.radioKey)" -ne '.') { $out["$($kin)_RADIO_KEY"] = "$($config.radioKey)" }
    if ($config.radioGameRadio) { $out["$($kin)_RADIO_GAME_RADIO"] = 'any' }
    # (The stations on the car's radio wheel: only where chosen and the runtime knows the switch.)
    if ($config.radioInMenu -and (Test-RadioInMenu)) { $out["$($kin)_RADIO_IN_MENU"] = '1' }
    # (The spoken DJ: only where the runtime has it. The folders count for a station's own DJ, set
    # in the game, too.)
    if (Test-RadioVoiceIn) {
        if ($config.radioDjVoice) { $out["$($kin)_RADIO_DJ_VOICE"] = "$($config.radioDjVoice)" }
        if ($config.radioPiper) { $out["$($kin)_RADIO_PIPER"] = "$($config.radioPiper)" }
        if ($config.radioVoices) { $out["$($kin)_RADIO_VOICES"] = "$($config.radioVoices)" }
    }
    # (The stations are the same for every save: where the start gives the runtime a save's folder
    # as its data folder, it is told the player's radio folder, unless one is named already. The
    # folder is not made for it.)
    if (-not (Get-RadioVariable "$($kin)_RADIO_DIR") -and (Test-RadioSaveData)) { $out["$($kin)_RADIO_DIR"] = (Get-RadioPlace -NoPoke).dir }
    $out
}

# ---- Making folders (on a click only) ----
function Open-RadioFolder([string]$dir) {
    try {
        [void][IO.Directory]::CreateDirectory($dir)
        Start-Process -FilePath 'explorer.exe' -ArgumentList ('"' + $dir.TrimEnd('\') + '"')
        $true
    } catch { $script:radioNote = @{ text = (T 'radioOpenFailed' @($_.Exception.Message)); colour = '#ff7a8a' }; $false }
}
# Whether `$name` may be a station's folder: '' if so, else the key of what is wrong.
function Test-RadioName([string]$name) {
    if (-not $name) { return 'radioNewEmpty' }
    if ($name.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or $name.EndsWith('.') -or $name.EndsWith(' ') -or $name.Length -gt 120) { return 'radioNewBad' }
    if ($name -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\..*)?$') { return 'radioNewBad' }
    if (Test-RadioSkipped $name) { return 'radioNewSkipped' }
    ''
}
# A new station `$name` in the radio folder, with _dj and _jingles, opened unless `-NoOpen`.
# What happened is said under the buttons; the name typed is kept where it was not taken.
function New-RadioStation([string]$name, [switch]$NoOpen) {
    $name = "$name".Trim()
    $why = Test-RadioName $name
    if ($why) { $script:radioNote = @{ text = (T $why @($name)); colour = '#ffd166' }; return $false }
    $place = Get-RadioPlace
    $dir = Join-Path $place.dir $name
    if ([IO.Directory]::Exists($dir) -or [IO.File]::Exists($dir)) { $script:radioNote = @{ text = (T 'radioNewExists' @($name)); colour = '#ffd166' }; return $false }
    try {
        foreach ($d in (Join-Path $dir '_dj'), (Join-Path $dir '_jingles')) { [void][IO.Directory]::CreateDirectory($d) }
    } catch { $script:radioNote = @{ text = (T 'radioNewFailed' @($_.Exception.Message)); colour = '#ff7a8a' }; return $false }
    $script:radioNote = @{ text = (T 'radioNewMade' @($name)); colour = '#7ee0a0' }
    $script:radioName = ''
    if (-not $NoOpen) { [void](Open-RadioFolder $dir) }
    $true
}

# ---- The window ----
# The part's tab beside the others, and its two cards: the folder and its stations on the left,
# the settings and how it works on the right (filled by Show-Radio when it is shown).
$script:radioNote = $null; $script:radioName = ''; $script:radioPokeDir = ''; $script:radioLoading = $false; $script:radioPassedText = $null
function New-RadioCard($column) {
    $card = New-Object Windows.Controls.Border; $card.Style = $window.FindResource('Card'); $card.Padding = New-Object Windows.Thickness 22, 16, 22, 14
    [Windows.Controls.Grid]::SetColumn($card, $column)
    $scroll = New-Object Windows.Controls.ScrollViewer; $scroll.VerticalScrollBarVisibility = 'Auto'; $scroll.HorizontalScrollBarVisibility = 'Disabled'; $scroll.Focusable = $false
    $panel = New-Object Windows.Controls.StackPanel; $panel.Margin = New-Object Windows.Thickness 0, 0, 12, 0
    $scroll.Content = $panel; $card.Child = $scroll
    @{ card = $card; panel = $panel }
}
if ($ui.TabPlay -and $ui.PlayControlsPick) {
    $pick = New-Object Windows.Controls.RadioButton
    $pick.GroupName = 'playTab'; $pick.Style = $window.FindResource('SubTab'); $pick.Tag = 'radio'
    $pick.Add_Click({ Set-PlayTab 'radio' })
    [void]$ui.PlayControlsPick.Parent.Children.Add($pick)
    $grid = New-Object Windows.Controls.Grid; $grid.Visibility = 'Collapsed'
    foreach ($w in 780, 16, 596) { $col = New-Object Windows.Controls.ColumnDefinition; $col.Width = if ($w -eq 16) { New-Object Windows.GridLength 16 } else { New-Object Windows.GridLength $w, ([Windows.GridUnitType]::Star) }; $grid.ColumnDefinitions.Add($col) }
    [Windows.Controls.Grid]::SetRow($grid, 1)
    $left = New-RadioCard 0; $right = New-RadioCard 2
    [void]$grid.Children.Add($left.card); [void]$grid.Children.Add($right.card)
    [void]$ui.TabPlay.Children.Add($grid)
    $ui.PlayRadio = $grid; $ui.PlayRadioPick = $pick
    $ui.RadioLeft = $left.panel; $ui.RadioRight = $right.panel; $ui.RadioRightCard = $right.card
    $script:playTabs['radio'] = 'PlayRadio'
    $pick.Content = T 'play_radio'
}
function Add-RadioPart($panel, $element, $below = 8) {
    $m = $element.Margin; $element.Margin = New-Object Windows.Thickness $m.Left, $m.Top, $m.Right, $below
    [void]$panel.Children.Add($element)
}
function New-RadioHead($text, $above = 0) {
    $h = New-Object Windows.Controls.TextBlock; $h.Style = $window.FindResource('Head'); $h.Text = $text; $h.Margin = New-Object Windows.Thickness 0, $above, 0, 6
    $h
}
function New-RadioButton($text, $tip) {
    $b = New-Object Windows.Controls.Button
    $b.Style = $window.FindResource('Quiet'); $b.Content = $text; $b.Margin = New-Object Windows.Thickness 0, 0, 6, 0; $b.VerticalAlignment = 'Center'
    if ($tip) { $b.ToolTip = New-Tip $tip }
    $b
}
# A row of chips for a number: `$values`, the one chosen, and what a click sets.
function New-RadioChips($group, $values, $chosen, $default, $set) {
    $row = New-Object Windows.Controls.WrapPanel; $row.Margin = New-Object Windows.Thickness 0, 0, -6, 0
    foreach ($v in @(@($values) + @([int]$chosen) | Sort-Object -Unique)) {
        $chip = New-Object Windows.Controls.RadioButton
        $chip.Style = $window.FindResource('Chip'); $chip.GroupName = $group; $chip.Tag = $v; $chip.Content = "$v"; $chip.IsChecked = ([int]$chosen -eq $v)
        if ($v -eq $default) { $chip.ToolTip = T 'radioDefault' @("$v") }
        $chip.Add_Click($set)
        [void]$row.Children.Add($chip)
    }
    $row
}
function Get-RadioKeyText($key) {
    $text = switch ("$key") { '.' { T 'radioKeyPeriod' } 'Comma' { T 'radioKeyComma' } ',' { T 'radioKeyComma' } default { "$key" } }
    if ("$key" -eq '.') { T 'radioDefault' @($text) } else { $text }
}
# The line of what the next start passes for the radio (and what the fork's own switches say of it).
function Show-RadioPassed {
    if (-not $script:radioPassedText) { return }
    $sw = Get-RadioSwitches
    $text = if ($sw.Count) { T 'radioPassed' @((@($sw.Keys | ForEach-Object { "$_=$($sw[$_])" }) -join '   ')) } else { T 'radioPassedNone' }
    $extra = Get-Switches
    $own = @($extra.Keys | Where-Object { "$_" -like "$(Get-RadioKin)_RADIO*" } | ForEach-Object { "$_=$($extra[$_])" })
    if ($own.Count) { $text += "`n" + (T 'radioPassedOwn' @(($own -join '   '))) }
    $script:radioPassedText.Text = $text
}
# A setting changed: kept, and the start line and the line above follow it.
function Set-RadioSetting($key, $value) {
    if ($script:radioLoading) { return }
    $config[$key] = $value
    Save-Config
    if (Get-Command Update-Form -ErrorAction SilentlyContinue) { Update-Form }
    Show-RadioPassed
}
# A folder of the spoken DJ (`$key` radioPiper or radioVoices): its label, the field (empty: the
# runtime's own folder, said under it), Browse and Clear.
function Add-RadioFolderRow($panel, $key, $what) {
    $label = New-Text (T $key) 12 0.8; $label.ToolTip = New-Tip (T "$($key)Tip")
    Add-RadioPart $panel $label 4
    $line = New-Object Windows.Controls.DockPanel
    $browse = New-RadioButton (T 'radioBrowse') (T $(if ($what -eq 'piper') { 'radioBrowsePiper' } else { 'radioBrowseVoices' })); $browse.Margin = New-Object Windows.Thickness 8, 0, 0, 0; $browse.Tag = $key
    $clear = New-RadioButton (T 'radioPathClear') (T 'radioPathClearTip'); $clear.Margin = New-Object Windows.Thickness 6, 0, 0, 0; $clear.Tag = $key
    [Windows.Controls.DockPanel]::SetDock($clear, 'Right'); [void]$line.Children.Add($clear)
    [Windows.Controls.DockPanel]::SetDock($browse, 'Right'); [void]$line.Children.Add($browse)
    $box = New-Object Windows.Controls.TextBox
    $box.Text = "$($config[$key])"; $box.FontSize = 12; $box.Padding = New-Object Windows.Thickness 8, 5, 8, 5; $box.Tag = $key; $box.ToolTip = New-Tip (T "$($key)Tip")
    $box.Background = Get-Brush '#1a1121'; $box.Foreground = Get-Brush '#f5eef7'; $box.BorderBrush = Get-Brush '#3d2c48'; $box.CaretBrush = Get-Brush '#f5eef7'
    $box.Add_LostFocus({ param($from, $e) $v = "$($from.Text)".Trim(); if ($v -ne "$($config[$from.Tag])") { Set-RadioSetting $from.Tag $v; Show-Radio } })
    $box.Add_KeyDown({ param($from, $e) if ($e.Key -eq 'Return') { $v = "$($from.Text)".Trim(); if ($v -ne "$($config[$from.Tag])") { Set-RadioSetting $from.Tag $v; Show-Radio } } })
    $browse.Add_Click({ param($from, $e)
            $d = New-Object Windows.Forms.FolderBrowserDialog
            $d.Description = T $(if ("$($from.Tag)" -eq 'radioPiper') { 'radioBrowsePiper' } else { 'radioBrowseVoices' })
            $now = "$($config[$from.Tag])"; if ($now -and [IO.Directory]::Exists($now)) { $d.SelectedPath = $now }
            if ($d.ShowDialog() -eq 'OK') { Set-RadioSetting $from.Tag $d.SelectedPath; Show-Radio }
        })
    $clear.Add_Click({ param($from, $e) Set-RadioSetting $from.Tag ''; Show-Radio })
    [void]$line.Children.Add($box)
    Add-RadioPart $panel $line 2
    $place = Get-RadioVoicePlace $what
    if (-not "$($config[$key])") { Add-RadioPart $panel (New-Text (T 'radioPathEmpty' @($place.dir)) 11 0.6 $null -Wrap) 8 } else { Add-RadioPart $panel (New-Object Windows.Controls.Border) 6 }
}
# The spoken DJ: its choice, the folders of Piper and its voices, what is found there, and how to
# get them. Where the runtime has none, a line that says so.
function Add-RadioVoicePart($panel) {
    $label = New-Text (T 'radioVoice') 12 0.8; $label.ToolTip = New-Tip (T 'radioVoiceTip')
    Add-RadioPart $panel $label 4
    if (-not (Test-RadioVoiceIn)) { Add-RadioPart $panel (New-Text (T 'radioVoiceNotIn' @((Split-Path "$($script:victory)" -Leaf))) 11.5 0.85 '#ffd166' -Wrap) 10; return }
    $row = New-Object Windows.Controls.WrapPanel; $row.Margin = New-Object Windows.Thickness 0, 0, -6, 0
    foreach ($v in @(@('', 'radioVoiceOff'), @('auto', 'radioVoiceAuto'), @('de', 'radioVoiceDe'), @('en', 'radioVoiceEn'))) {
        # (No group name: the chips of one row are a group by their panel; the part is drawn anew
        # on a click, and a name would tie the new chips to the old ones.)
        $chip = New-Object Windows.Controls.RadioButton
        $chip.Style = $window.FindResource('Chip'); $chip.Tag = $v[0]; $chip.Content = T $v[1]; $chip.IsChecked = ("$($config.radioDjVoice)" -eq $v[0])
        if (-not $v[0]) { $chip.ToolTip = T 'radioDefault' @((T $v[1])) }
        $chip.Add_Click({ param($from, $e) Set-RadioSetting 'radioDjVoice' "$($from.Tag)"; Show-Radio; if ("$($from.Tag)" -and (Test-RadioVoiceIn) -and @(Get-VoiceNeeded).Count) { Request-VoiceGet } })
        [void]$row.Children.Add($chip)
    }
    Add-RadioPart $panel $row 3
    Add-RadioPart $panel (New-Text (T $(if ($config.radioDjVoice) { 'radioVoiceOnTag' } else { 'radioVoiceOffTag' })) 11.5 0.65 $null -Wrap) 8
    Add-RadioFolderRow $panel 'radioPiper' 'piper'
    Add-RadioFolderRow $panel 'radioVoices' 'voices'
    $state = Get-RadioVoiceState
    Add-RadioPart $panel (New-Text ($state.lines -join "`n") 11.5 1 $(if ($state.ready) { '#7ee0a0' } else { '#ffd166' }) -Wrap) 6
    # Fetching what is missing, and taking away what was fetched.
    $script:voiceSay = $null
    if ($script:voiceFetch) {
        $script:voiceSay = New-Text "$($script:voiceFetch.said)" 11.5 0.85 $null -Wrap
        Add-RadioPart $panel $script:voiceSay 6
    } else {
        $bar = New-Object Windows.Controls.WrapPanel
        if (@(Get-VoiceNeeded).Count) {
            $get = New-RadioButton (T 'voiceGet') (T 'voiceGetTip' @((Get-VoiceRoot)))
            $get.Add_Click({ Request-VoiceGet })
            [void]$bar.Children.Add($get)
        }
        if (@(Get-VoiceFetchedPaths).Count) {
            $rem = New-RadioButton (T 'voiceRemove') (T 'voiceRemoveTip' @((Get-VoiceRoot)))
            $rem.Add_Click({ Remove-VoiceFetched })
            [void]$bar.Children.Add($rem)
        }
        if ($bar.Children.Count) { Add-RadioPart $panel $bar 6 }
    }
    if (Test-Path -LiteralPath (Join-Path (Get-VoiceRoot) 'piper\LICENSE-piper.md')) { Add-RadioPart $panel (New-Text (T 'voiceLicences' @((Join-Path (Get-VoiceRoot) 'piper'))) 11 0.65 $null -Wrap) 6 }
    Add-RadioPart $panel (New-Text (T 'radioVoiceHow') 11 0.65 $null -Wrap) 10
}
# The part as it is now (only while it is shown; Set-PlayTab and Set-Texts ask for it).
function Show-Radio {
    if (-not $ui.PlayRadio -or $script:playTab -ne 'radio') { return }
    $l = $ui.RadioLeft; $r = $ui.RadioRight
    $l.Children.Clear(); $r.Children.Clear(); $script:radioPassedText = $null
    Add-RadioPart $l (New-RadioHead (T 'hRadio')) 4
    $ui.RadioRightCard.Visibility = 'Collapsed'
    if (-not $script:victory) { Add-RadioPart $l (New-Text (T 'radioNoRuntime') 12.5 0.85 '#ffd166' -Wrap); return }
    if (-not (Test-RadioIn)) { Add-RadioPart $l (New-Text (T 'radioNone' @((Split-Path "$($script:victory)" -Leaf))) 12.5 0.85 '#ffd166' -Wrap); return }
    $ui.RadioRightCard.Visibility = 'Visible'
    Add-RadioPart $l (New-Text (T 'radioIntro') 12.5 0.85 $null -Wrap) 14

    # The folder: where it is, why there, and the buttons.
    $place = Get-RadioPlace
    $there = [IO.Directory]::Exists($place.dir)
    Add-RadioPart $l (New-RadioHead (T 'hRadioFolder'))
    $at = New-Text (T 'radioAt' @($place.dir)) 12 0.9 $null -Wrap; $at.ToolTip = $place.dir
    Add-RadioPart $l $at 2
    $why = switch ($place.from) { 'switch' { T 'radioFrom_switch' @($place.by) } default { T "radioFrom_$($place.from)" } }
    $why += ' ' + $(if ($config.radioOn -and (Test-RadioSaveData) -and -not (Get-RadioVariable "$(Get-RadioKin)_RADIO_DIR")) { T 'radioSharedSave' @($config.save, "$(Get-RadioKin)_RADIO_DIR") } else { T 'radioShared' })
    Add-RadioPart $l (New-Text $why 11.5 0.65 $null -Wrap) $(if ($there) { 10 } else { 2 })
    if (-not $there) { Add-RadioPart $l (New-Text (T 'radioAtMissing') 11.5 0.9 '#ffd166' -Wrap) 10 }
    $bar = New-Object Windows.Controls.WrapPanel
    $open = New-RadioButton (T 'radioOpen') (T 'radioOpenTip')
    $open.Add_Click({ $p = Get-RadioPlace; [void](Open-RadioFolder $p.dir); Show-Radio })
    [void]$bar.Children.Add($open)
    $again = New-RadioButton (T 'radioRefresh') (T 'radioRefreshTip')
    $again.Add_Click({ $script:radioNote = $null; Show-Radio })
    [void]$bar.Children.Add($again)
    Add-RadioPart $l $bar 12
    # A new station: its name, and the button.
    Add-RadioPart $l (New-Text (T 'radioNewName') 11 0.7) 3
    $line = New-Object Windows.Controls.DockPanel
    $make = New-RadioButton (T 'radioNew') (T 'radioNewTip'); $make.Margin = New-Object Windows.Thickness 8, 0, 0, 0
    [Windows.Controls.DockPanel]::SetDock($make, 'Right'); [void]$line.Children.Add($make)
    $box = New-Object Windows.Controls.TextBox
    $box.Text = $script:radioName; $box.FontSize = 12.5; $box.Padding = New-Object Windows.Thickness 8, 6, 8, 6; $box.MaxLength = 120
    $box.Background = Get-Brush '#1a1121'; $box.Foreground = Get-Brush '#f5eef7'; $box.BorderBrush = Get-Brush '#3d2c48'; $box.CaretBrush = Get-Brush '#f5eef7'
    $box.Add_TextChanged({ param($from, $e) $script:radioName = $from.Text })
    $box.Add_KeyDown({ param($from, $e) if ($e.Key -eq 'Return') { [void](New-RadioStation $from.Text); Show-Radio } })
    $make.Add_Click({ [void](New-RadioStation $script:radioName); Show-Radio })
    [void]$line.Children.Add($box)
    Add-RadioPart $l $line 8
    if ($script:radioNote) { Add-RadioPart $l (New-Text $script:radioNote.text 12 1 $script:radioNote.colour -Wrap) 8 }

    # The stations.
    Add-RadioPart $l (New-RadioHead (T 'hRadioStations') 8)
    $window.Cursor = [Windows.Input.Cursors]::Wait
    try { $stations = @(Get-RadioStations $place.dir) } finally { $window.Cursor = $null }
    if (-not $stations.Count) {
        Add-RadioPart $l (New-Text (T 'radioEmpty' @("`n", (Get-RadioKeyText $config.radioKey))) 12.5 0.85 $null -Wrap) 10
    }
    foreach ($s in $stations) {
        $row = New-Object Windows.Controls.Border
        $row.CornerRadius = 8; $row.Padding = New-Object Windows.Thickness 12, 8, 12, 9; $row.Background = Get-Brush '#281a35'; $row.BorderBrush = Get-Brush '#3a2a44'; $row.BorderThickness = 1
        $g = New-Object Windows.Controls.Grid
        foreach ($w in 0, 1) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = if ($w) { [Windows.GridLength]::Auto } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($c) }
        $text = New-Object Windows.Controls.StackPanel
        [void]$text.Children.Add((New-Text $s.name 13.5 1 $(if ($s.songs) { $null } else { '#a89cae' }) -Bold))
        $count = New-Text (T 'radioCounts' @($s.songs, $s.dj, $s.jingles)) 11.5 0.75; $count.Margin = New-Object Windows.Thickness 0, 2, 0, 0
        [void]$text.Children.Add($count)
        if (-not $s.songs) { $no = New-Text (T 'radioNoSongs') 11.5 1 '#ffd166' -Wrap; $no.Margin = New-Object Windows.Thickness 0, 2, 0, 0; [void]$text.Children.Add($no) }
        if ($s.cut) { $no = New-Text (T 'radioTooMany' @($script:radioMost)) 11.5 1 '#ffd166' -Wrap; $no.Margin = New-Object Windows.Thickness 0, 2, 0, 0; [void]$text.Children.Add($no) }
        Add-Cell $g 0 $text
        $b = New-RadioButton (T 'radioStationOpen') (T 'radioStationOpenTip'); $b.Margin = New-Object Windows.Thickness 8, 0, 0, 0; $b.Tag = $s.dir
        $b.Add_Click({ param($from, $e) [void](Open-RadioFolder "$($from.Tag)") })
        Add-Cell $g 1 $b
        $row.Child = $g
        Add-RadioPart $l $row 5
    }
    Add-RadioPart $l (New-Text (T 'radioSeen') 11.5 0.65 $null -Wrap) 0

    # The settings.
    $script:radioLoading = $true
    try {
        Add-RadioPart $r (New-RadioHead (T 'hRadioSettings')) 8
        $on = New-Object Windows.Controls.CheckBox
        $on.Style = $window.FindResource('Switch'); $on.Content = T 'radioOn'; $on.Tag = T 'radioOnTag'; $on.IsChecked = [bool]$config.radioOn
        $on.Add_Click({ param($from, $e) Set-RadioSetting 'radioOn' ([bool]$from.IsChecked) })
        Add-RadioPart $r $on 10
        $label = New-Text (T 'radioVolume') 12 0.8; $label.ToolTip = New-Tip (T 'radioVolumeTip')
        Add-RadioPart $r $label 4
        Add-RadioPart $r (New-RadioChips 'radioVolume' @(0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100) $config.radioVolume 70 { param($from, $e) Set-RadioSetting 'radioVolume' ([int]$from.Tag) }) 6
        $label = New-Text (T 'radioDj') 12 0.8; $label.ToolTip = New-Tip (T 'radioDjTip')
        Add-RadioPart $r $label 4
        Add-RadioPart $r (New-RadioChips 'radioDjEvery' @(0..10) $config.radioDjEvery 2 { param($from, $e) Set-RadioSetting 'radioDjEvery' ([int]$from.Tag) }) 6
        $label = New-Text (T 'radioKey') 12 0.8; $label.ToolTip = New-Tip (T 'radioKeyTip')
        Add-RadioPart $r $label 4
        $combo = New-Object Windows.Controls.ComboBox
        $combo.Style = $window.FindResource('Drop'); $combo.HorizontalAlignment = 'Left'; $combo.MinWidth = 220; $combo.ToolTip = New-Tip (T 'radioKeyTip')
        $keys = @($script:radioKeys); if ($keys -notcontains "$($config.radioKey)") { $keys += "$($config.radioKey)" }
        foreach ($k in $keys) {
            $item = New-Object Windows.Controls.ComboBoxItem; $item.Content = Get-RadioKeyText $k; $item.Tag = $k
            [void]$combo.Items.Add($item)
            if ($k -eq "$($config.radioKey)") { $combo.SelectedItem = $item }
        }
        $combo.Add_SelectionChanged({ param($from, $e) if ($from.SelectedItem) { Set-RadioSetting 'radioKey' "$($from.SelectedItem.Tag)" } })
        Add-RadioPart $r $combo 10
        $game = New-Object Windows.Controls.CheckBox
        $game.Style = $window.FindResource('Switch'); $game.Content = T 'radioGame'; $game.Tag = T 'radioGameTag'; $game.IsChecked = [bool]$config.radioGameRadio
        $game.Add_Click({ param($from, $e) Set-RadioSetting 'radioGameRadio' ([bool]$from.IsChecked) })
        Add-RadioPart $r $game 8
        if (Test-RadioInMenu) {
            $menu = New-Object Windows.Controls.CheckBox
            $menu.Style = $window.FindResource('Switch'); $menu.Content = T 'radioInMenu'; $menu.Tag = T 'radioInMenuTag'; $menu.IsChecked = [bool]$config.radioInMenu
            $menu.Add_Click({ param($from, $e) Set-RadioSetting 'radioInMenu' ([bool]$from.IsChecked) })
            Add-RadioPart $r $menu 8
        }
        Add-RadioVoicePart $r
        $script:radioPassedText = New-Text '' 11.5 0.7 $null -Wrap
        Add-RadioPart $r $script:radioPassedText 4
        Show-RadioPassed
    } finally { $script:radioLoading = $false }

    # How it works, and the guide where the runtime has it.
    Add-RadioPart $r (New-RadioHead (T 'hRadioHow') 14)
    Add-RadioPart $r (New-Text (T 'radioHow' @("`n`n")) 12 0.85 $null -Wrap) 10
    $docs = Get-RadioDocs
    if ($docs) {
        $b = New-RadioButton (T 'radioDocs') (T 'radioDocsTip' @($docs)); $b.HorizontalAlignment = 'Left'; $b.Tag = $docs
        $b.Add_Click({ param($from, $e) $f = "$($from.Tag)"; try { Start-Process -FilePath $f -ErrorAction Stop } catch { try { Start-Process -FilePath 'notepad.exe' -ArgumentList ('"' + $f + '"') } catch { } } })
        Add-RadioPart $r $b 0
    }
}
function Set-RadioTexts {
    if ($ui.PlayRadioPick) { $ui.PlayRadioPick.Content = T 'play_radio' }
    Show-Radio
}

# -Poke radio=dir:<folder>, radio=new:<name>, radio=list, radio=switches (see the head of this file).
function Invoke-RadioPoke($value) {
    $verb, $arg = "$value" -split ':', 2
    switch ($verb) {
        'dir' { $script:radioPokeDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath("$arg"); Show-Radio }
        'new' { $ok = New-RadioStation "$arg" -NoOpen; Show-Radio; "radio new $arg -> $(if ($ok) { 'made' } else { $script:radioNote.text })" }
        'list' { $p = Get-RadioPlace; "radio folder: $($p.dir) ($($p.from))"; foreach ($s in @(Get-RadioStations $p.dir)) { "  $($s.name): $($s.songs) songs, $($s.dj) dj, $($s.jingles) jingles" } }
        'switches' { "radio in the runtime: $(Test-RadioIn), on the radio wheel: $(Test-RadioInMenu)"; $sw = Get-RadioSwitches; foreach ($k in $sw.Keys) { "  $k=$($sw[$k])" } }
        'voice' { "spoken DJ in the runtime: $(Test-RadioVoiceIn), chosen: '$($config.radioDjVoice)'"; foreach ($l in (Get-RadioVoiceState).lines) { "  $l" }; "  missing: $(@(Get-VoiceNeeded) -join ', ')"; "  fetched here: $(@(Get-VoiceFetchedPaths).Count)" }
        'voiceask' { $null = Show-Ask (T 'voiceGetTitle') (Get-VoiceAskText @('piper', 'de', 'de_emotional', 'en')) (T 'voiceGetYes') (T 'askNo') $ShotOut; exit 0 }
        'voiceget' {
            $script:voiceGetFrom = $(if ("$arg" -and "$arg" -ne 'sources') { "$arg" } else { '' })
            $old = ${function:Say}; ${function:Say} = { param($text) $script:voiceSaid += "$text" }; $script:voiceSaid = @()
            try { Request-VoiceGet -Now } finally { ${function:Say} = $old }
            foreach ($l in $script:voiceSaid) { "radio voiceget: $l" }
        }
        'voiceremove' {
            $old = ${function:Say}; ${function:Say} = { param($text) $script:voiceSaid += "$text" }; $script:voiceSaid = @()
            try { Remove-VoiceFetched -Now } finally { ${function:Say} = $old }
            foreach ($l in $script:voiceSaid) { "radio voiceremove: $l" }
        }
        default { throw '-Poke: radio is dir:<folder>, new:<name>, list, switches, voice, voiceask, voiceget[:<folder or URL>] or voiceremove' }
    }
}
