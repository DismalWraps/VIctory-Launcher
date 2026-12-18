# The Palmline edition's own part: what the Palmline Launcher says in its own words, and the update
# of the Palmline package it lies in. Read into launcher.ps1 (it uses that file's window, texts,
# question and steps; it is not run by itself). Without the edition's marker (launcher-edition.txt,
# launcher.ps1) nothing of it is shown or done.
#
# Its words. Once all the tables of texts are read, every text is gone through (Use-EditionTexts):
# a switch named by the upstream's name (VICTORY_OUTPUT, ...) is named as Palmline reads it
# (PALMLINE_RESOLUTION, ...: Get-KinName), the launcher's folder %LOCALAPPDATA%\VIctory-Launcher is
# Palmline-Launcher, the zip of "Pack the logs" Palmline-logs-<time>.zip; and the texts that name
# VIctory, larp or the Forks tab and can be seen in this edition have one of their own here
# ($script:editionTexts).
#
# The package. A Palmline package is one folder: palmline.exe, shader-replace\, D3D12\, SDL3.dll,
# its texts, VERSION, update-source.txt, and the Palmline Launcher's folder. An update replaces the
# whole of it, runtime and launcher together.
#   - <pkg>\VERSION: one line, numbers with points between them (2026.12.06, 2026.12.06.2); two
#     versions are compared number by number.
#   - <pkg>\update-source.txt: one line, the https address of a description of the newest version
#     (lines beginning with # are passed over). Missing, empty or not https: no updates.
#   - That description is JSON: {"version":"…","url":"https://….zip","sha256":"<64 hex>","size":n,
#     "notes":"…"}; url has to be https and sha256 is required.
#   - The zip holds the whole package, at its top or in one folder at its top, with a VERSION
#     that is the description's version.
# No address is written into the launcher: the package names it. Nothing is asked of the network
# unless "Check for update" is pressed, or the switch "Check at start" (off unless turned on) is on.
# An update is asked first. Then the zip is downloaded into update\ of the launcher's own folder
# (%LOCALAPPDATA%\Palmline-Launcher) with a bar, and taken only with the size and the SHA-256 the
# description names; unpacked beside the package as <pkg>.new (a <pkg>.new left from before is
# replaced); what the old package has at its top and the new one lacks (the user's logs, an ini of
# their own) is copied over; and once the launcher has closed, launcher-swap.ps1 (copied into
# update\ and run from there) renames <pkg> to <pkg>.old-<old version> and <pkg>.new to <pkg> and
# starts the new launcher. "Back to <version>" renames them back, after a question. Only the
# newest previous version is needed for that: older ones are deleted only after a question. The
# game's folder and what the launcher keeps are never inside what is renamed (Get-PackageRisk).

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            footPkg = '   ·   Palmline {0}'; pkgUnknown = 'unbekannt'
            pkgSay = 'Palmline-Paket {0}'; pkgFrom = 'Updates von {0}'
            pkgOffNone = 'keine Updates: im Paket liegt keine update-source.txt'; pkgOffEmpty = 'keine Updates: update-source.txt nennt keine Adresse'
            pkgOffHttps = 'keine Updates: update-source.txt nennt keine https-Adresse'; pkgOffVersion = 'keine Updates: die Datei VERSION des Pakets ist nicht zu lesen'
            pkgNone = 'Kein Palmline-Paket erkannt (keine Datei VERSION neben palmline.exe): Updates des Pakets gibt es hier nicht.'
            pkgNews = 'Neuere Version: {0}.'; pkgCurrent = 'Das Paket ist aktuell ({0}).'; pkgLooking = 'Sehe nach …'
            pkgCheck = 'Nach Update sehen'; pkgApply = 'Auf {0} aktualisieren'; pkgBack = 'Zurück auf {0}'
            pkgCheckTip = 'Fragt die Adresse aus update-source.txt des Pakets, ob es eine neuere Version gibt. Nichts wird geladen, bevor du es bestätigst.'
            pkgBackTip = 'Die vorige Version liegt noch neben dem Paket ({0}). Fragt erst, dann schließt sich der Launcher und tauscht die beiden Ordner zurück.'
            pkgAtStart = 'Beim Start nachsehen'; pkgAtStartTag = 'Fragt beim Öffnen des Fensters die Adresse aus update-source.txt nach einer neueren Version. Aus: Beim Start geht nichts ins Netz.'
            pkgNotChecked = 'Nicht nachgesehen: {0}'; pkgBadManifest = 'Die Angaben zum Update sind nicht zu gebrauchen: {0}'
            pkgWhy_json = 'kein JSON'; pkgWhy_version = 'keine Versionsnummer'; pkgWhy_url = 'die Adresse des Pakets ist keine https-Adresse'; pkgWhy_sha = 'keine SHA-256 (64 Hex-Zeichen)'; pkgWhy_size = 'keine gültige Größe'
            pkgBusy = 'Erst wenn nichts mehr läuft: kein Schritt der Vorbereitung und keine Laufzeit.'
            pkgRisk = 'Update nicht möglich: {0} liegt im Paketordner {1} oder umgekehrt. Der Launcher tauscht nichts, was den Spielordner oder seine eigenen Einstellungen enthält.'
            askPkgTitle = 'Palmline auf {0} aktualisieren?'
            askPkg = 'Palmline {1} → {0}{2}, von{6}{3}{6}{6}{4}Der Launcher lädt das Paket nach{6}{5}{6}prüft Größe und SHA-256 und entpackt es neben dem Paket. Was nur im alten Paket liegt (deine Logs, deine eigene ini), wird übernommen. Dann schließt er sich, tauscht die Ordner und startet neu. Das alte Paket bleibt als {7} für den Weg zurück.{8}{6}{6}Der Spielordner und die Einstellungen des Launchers bleiben unberührt.'
            askPkgSize = ', {0:n1} MB'; askPkgNotes = '{0}{1}{1}'; askPkgLeftover = ' Ein {0} von einem früheren Versuch wird ersetzt.'
            askPkgYes = 'Laden und tauschen'
            pkgGet = 'Palmline {0} laden'; pkgGot = 'Geladen: {0:n1} MB. Größe und SHA-256 stimmen.'
            pkgBad_size = 'Das geladene Paket hat {0} Bytes statt {1}: nichts geändert.'; pkgBad_sha = 'Die SHA-256 des geladenen Pakets stimmt nicht: nichts geändert.'
            pkgBad_layout = 'Im Zip liegt kein Paket (keine VERSION oben oder in einem Ordner oben): nichts geändert.'
            pkgBad_version = 'Das Paket im Zip hat die Version {0} statt {1}: nichts geändert.'
            pkgBad_path = 'Im Zip steht ein Pfad, der aus dem Paket hinausführt: nichts geändert.'
            pkgFailed = 'Update nicht möglich: {0}'; pkgUnpack = 'Entpacke nach {0} …'; pkgLeft = 'Übernommen aus dem alten Paket: {0}'
            askPkgOlderTitle = 'Ältere Versionen löschen?'
            askPkgOlder = 'Nach dem Tausch ist Palmline {0} die vorige Version, mit der du zurück kannst. Neben dem Paket liegen noch ältere:{2}{1}{2}{2}Gebraucht wird nur die neueste vorige. Die älteren löschen?'
            askPkgOlderYes = 'Löschen'; askPkgOlderNo = 'Behalten'
            pkgSwap = 'Palmline {0} liegt bereit. Der Launcher schließt sich jetzt, tauscht die Ordner und startet neu.'
            askBackTitle = 'Zurück auf Palmline {0}?'
            askBack = 'Der Launcher schließt sich, benennt{4}{1}{4}in {2} um und {3} in {1}, und startet dann Palmline {0}.{4}{4}Der Spielordner und die Einstellungen des Launchers bleiben unberührt.'
            askBackYes = 'Zurück'; pkgBackBlocked = 'Zurück geht nicht: {0} gibt es schon.'
        }
        en = @{
            footPkg = '   ·   Palmline {0}'; pkgUnknown = 'unknown'
            pkgSay = 'Palmline package {0}'; pkgFrom = 'updates from {0}'
            pkgOffNone = 'no updates: the package has no update-source.txt'; pkgOffEmpty = 'no updates: update-source.txt names no address'
            pkgOffHttps = 'no updates: update-source.txt names no https address'; pkgOffVersion = 'no updates: the package''s VERSION file cannot be read'
            pkgNone = 'No Palmline package found (no VERSION file beside palmline.exe): there are no package updates here.'
            pkgNews = 'Newer version: {0}.'; pkgCurrent = 'The package is up to date ({0}).'; pkgLooking = 'Checking …'
            pkgCheck = 'Check for update'; pkgApply = 'Update to {0}'; pkgBack = 'Back to {0}'
            pkgCheckTip = 'Asks the address in the package''s update-source.txt whether there is a newer version. Nothing is downloaded before you confirm it.'
            pkgBackTip = 'The previous version still lies beside the package ({0}). Asks first; then the launcher closes and swaps the two folders back.'
            pkgAtStart = 'Check at start'; pkgAtStartTag = 'When the window opens, asks the address in update-source.txt for a newer version. Off: nothing goes to the network at the start.'
            pkgNotChecked = 'Not checked: {0}'; pkgBadManifest = 'The description of the update cannot be used: {0}'
            pkgWhy_json = 'not JSON'; pkgWhy_version = 'no version number'; pkgWhy_url = 'the package''s address is not an https address'; pkgWhy_sha = 'no SHA-256 (64 hex digits)'; pkgWhy_size = 'no valid size'
            pkgBusy = 'Only once nothing runs: no preparation step and no runtime.'
            pkgRisk = 'No update: {0} lies inside the package folder {1}, or the other way round. The launcher swaps nothing that holds the game''s folder or its own settings.'
            askPkgTitle = 'Update Palmline to {0}?'
            askPkg = 'Palmline {1} → {0}{2}, from{6}{3}{6}{6}{4}The launcher downloads the package to{6}{5}{6}checks its size and SHA-256 and unpacks it beside the package. What only the old package has (your logs, your own ini) is taken over. Then it closes, swaps the folders and starts again. The old package stays as {7} for the way back.{8}{6}{6}The game''s folder and the launcher''s settings are not touched.'
            askPkgSize = ', {0:n1} MB'; askPkgNotes = '{0}{1}{1}'; askPkgLeftover = ' A {0} left from an earlier try is replaced.'
            askPkgYes = 'Download and swap'
            pkgGet = 'Downloading Palmline {0}'; pkgGot = 'Downloaded: {0:n1} MB. Size and SHA-256 are right.'
            pkgBad_size = 'The package downloaded has {0} bytes instead of {1}: nothing changed.'; pkgBad_sha = 'The SHA-256 of the package downloaded is not right: nothing changed.'
            pkgBad_layout = 'The zip holds no package (no VERSION at its top or in one folder at its top): nothing changed.'
            pkgBad_version = 'The package in the zip is version {0} instead of {1}: nothing changed.'
            pkgBad_path = 'The zip has a path in it that leads out of the package: nothing changed.'
            pkgFailed = 'No update: {0}'; pkgUnpack = 'Unpacking to {0} …'; pkgLeft = 'Taken over from the old package: {0}'
            askPkgOlderTitle = 'Delete older versions?'
            askPkgOlder = 'After the swap Palmline {0} is the previous version, the one to go back to. Older ones still lie beside the package:{2}{1}{2}{2}Only the newest previous one is needed. Delete the older ones?'
            askPkgOlderYes = 'Delete'; askPkgOlderNo = 'Keep'
            pkgSwap = 'Palmline {0} is ready. The launcher closes now, swaps the folders and starts again.'
            askBackTitle = 'Back to Palmline {0}?'
            askBack = 'The launcher closes, renames{4}{1}{4}to {2} and {3} to {1}, and then starts Palmline {0}.{4}{4}The game''s folder and the launcher''s settings are not touched.'
            askBackYes = 'Go back'; pkgBackBlocked = 'Cannot go back: {0} is there already.'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}

# ---- Its words ----
# The texts of the edition's own that name VIctory, larp or the Forks tab and can be seen in it.
$script:editionTexts = @{
    de = @{
        hRuntime = 'LAUFZEIT (PALMLINE)'
        pickRuntime = 'Der Ordner mit palmline.exe: der des Launchers oder der darüber'
        noBuildFound = '● Keine Laufzeit gefunden: palmline.exe liegt weder im Ordner des Launchers noch im Ordner darüber. Der Palmline Launcher gehört in den Ordner eines Palmline-Pakets, neben palmline.exe.'
        noDlss = 'Hochskalierer (DLSS, FSR) und Frame Generation von Palmline stehen hier, sobald palmline.exe gefunden ist. Aus, solange du nichts wählst. Zwischenbilder von außen (Treiber, Lossless Scaling) stehen im Tab PC-CHECK.'
        netOpen = 'ⓘ Netzwerk: nicht blockiert.'
        keysUpstream = 'Die festen Tasten der Laufzeit, solange keine eigenen gesetzt sind. Sie gelten nur, solange kein Controller angeschlossen ist; die Maus tut dabei nichts.'
        adviceOther = 'Gemessen wurde mit Palmline, aber auf einem einzigen Rechner (Grundlage unten): auf anderen Karten und Prozessoren kann es anders laufen. Was es hier wirklich schafft, zeigt der Tab SPIELEN nach der ersten Sitzung (mittlere Bildrate).'
        adviceWhyLow = 'Deine Karte hat weniger als 8 GB eigenen Speicher. Am ehesten geht Series S in kleinster Ausgabegröße ohne Raytracing.'
        noteAmd = 'Die Messwerte stammen von einer NVIDIA-Karte. Auf AMD- und Intel-Karten können die Zahlen deutlich anders ausfallen; FSR läuft auf jeder Karte.'
        vramLow = 'unter 8 GB: Palmline nimmt die Texturen dann von selbst gröber (bis zwei Stufen), eng bleibt es trotzdem. Was nicht passt, lagert der Treiber in den Arbeitsspeicher aus, und das wird sehr langsam.'
        barNeed = 'Es wird gebraucht: Laufzeiten, die den Speicher des Spiels im eigenen Speicher der Karte halten (der schnelle Weg, ohne ihn in jedem Bild hin und her zu kopieren), brauchen Resizable BAR. Ohne es nehmen sie den langsameren Weg, und eine, die keinen anderen hat, startet nicht.'
        # (pcBasis: made from $script:palmlineBasis below.)
        causeAgility = 'Wahrscheinlich fehlt das neuere Direct3D 12 von Microsoft (Agility SDK: D3D12Core.dll im Ordner D3D12\ neben palmline.exe), oder es passt nicht zur Laufzeit; sie braucht Shader Model 6.6, das Windows 10 nicht mitbringt. Fehlt die Datei, das Palmline-Paket neu entpacken; ist sie da, den Grafiktreiber aktualisieren.'
        causeGone = 'Das Programm der Laufzeit (palmline.exe) ist nicht (mehr) da. Wahrscheinlich hat ein Schutzprogramm es entfernt (in dessen Quarantäne nachsehen); sonst das Palmline-Paket neu entpacken.'
        causeTools = 'Das Startskript wollte die Laufzeit erst bauen, und dafür fehlt ein Werkzeug (cargo von Rust oder die C++-Build-Tools). Ein Palmline-Paket bringt sein Programm fertig mit: das Paket neu entpacken.'
        hPackTip = 'Schreibt Palmline-logs-<Zeit>.zip nach {0}: die Zeilen der Schritte des Launchers, den Verlauf, die neuesten Protokolle der Laufzeit (Schalter „Sitzung protokollieren“) und eine system.txt (Windows, Prozessor, Arbeitsspeicher, Grafikkarte und Treiber). In jeder Datei werden der Pfad des Benutzerordners, der Benutzer- und der Rechnername, der Spielordner und IP-Adressen ersetzt. Spieldateien, Spielstände und Speicherabbilder kommen nicht hinein. Es wird nichts gesendet.'
        w10Open = 'Windows vor 11 24H2: Bei palmline.exe liegt keine D3D12Core.dll (Agility SDK), die die Laufzeit dort braucht. Im Palmline-Paket liegt sie im Ordner D3D12\; fehlt sie, das Paket neu entpacken.'
        askGone = '{0}{1}{1}war da und ist jetzt nicht mehr da. Ein Schutzprogramm kann es entfernt haben (in dessen Quarantäne nachsehen).{1}{1}Ein Start wird sehr wahrscheinlich scheitern. Der Launcher repariert nichts: das Palmline-Paket neu entpacken.'
        gFork = 'Die Laufzeit'; gForkSay = 'palmline.exe des Pakets, im Ordner des Launchers oder im Ordner darüber.'; gForkDo = 'Zur Vorbereitung'
        gTools = 'Werkzeuge zum Bauen'; gToolsOk = 'Nicht nötig: das Palmline-Paket bringt sein Programm fertig mit.'
        gToolsNeed = 'Es fehlt: {0}. Für den Palmline Launcher nicht nötig: das Paket bringt sein Programm fertig mit.'; gToolsLater = 'Es fehlt: {0}. Für den Palmline Launcher nicht nötig.'; gToolsDo = 'Fehlende installieren'
        guideNote = 'Diese Seite erscheint von selbst, solange das Spiel oder palmline.exe fehlt. Über den Tab kommst du jederzeit hierher zurück.'
        'frameInterval.text' = 'Das Spiel taktet auf 30 Bilder in der Sekunde. Die anderen Werte erlauben ihm 60 oder 120 (PALMLINE_FRAME_RATE=60 oder 120) oder nehmen die Grenze weg (0): Menüs und Videos erreichen das, die Spielwelt mit dem heutigen Build nicht unbedingt.'
    }
    en = @{
        hRuntime = 'RUNTIME (PALMLINE)'
        pickRuntime = 'The folder with palmline.exe: the launcher''s own or the one above it'
        noBuildFound = '● No runtime found: palmline.exe is neither in the launcher''s folder nor in the one above it. The Palmline Launcher belongs in the folder of a Palmline package, beside palmline.exe.'
        noDlss = 'Palmline''s upscalers (DLSS, FSR) and frame generation are offered here once palmline.exe is found. They stay off unless you choose them. Frames in between from outside (driver, Lossless Scaling) are on the PC CHECK tab.'
        netOpen = 'ⓘ Network: not blocked.'
        keysUpstream = 'The runtime''s fixed keys, as long as none of your own are set. They hold only while no controller is connected; the mouse does nothing then.'
        adviceOther = 'The measurements were made with Palmline, but on one computer only (basis below): on other cards and processors it may run differently. What it really manages here, the PLAY tab shows after the first session (average frame rate).'
        adviceWhyLow = 'Your card has less than 8 GB of its own memory. Series S at the smallest output size without ray tracing is the most likely to work.'
        noteAmd = 'The figures were measured on an NVIDIA card. On AMD and Intel cards they may come out quite differently; FSR runs on every card.'
        vramLow = 'below 8 GB: Palmline then makes the textures coarser by itself (up to two steps), but it stays tight. What does not fit, the driver moves to the PC''s memory, and that gets very slow.'
        barNeed = 'It is needed: runtimes that keep the game''s memory in the card''s own memory (the fast way, without copying it back and forth every frame) need Resizable BAR. Without it they take the slower way, and one that has no other does not start.'
        # (pcBasis: made from $script:palmlineBasis below.)
        causeAgility = 'Probably Microsoft''s newer Direct3D 12 is missing (Agility SDK: D3D12Core.dll in the folder D3D12\ beside palmline.exe), or it does not fit the runtime, which needs shader model 6.6, and Windows 10 does not have that by itself. If the file is missing, unpack the Palmline package anew; if it is there, update the graphics driver.'
        causeGone = 'The runtime''s program (palmline.exe) is not there (any more). Probably a virus scanner removed it (look into its quarantine); otherwise unpack the Palmline package anew.'
        causeTools = 'The start script wanted to build the runtime first, and a tool for that is missing (Rust''s cargo or the C++ build tools). A Palmline package brings its program ready-made: unpack the package anew.'
        hPackTip = 'Writes Palmline-logs-<time>.zip to {0}: the lines of the steps the launcher ran, the history, the newest logs of the runtime (switch "Log the session") and a system.txt (Windows, processor, memory, graphics card and driver). In every file the path of the user''s folder, the user''s and the computer''s name, the game''s folder and IP addresses are replaced. No game files, saves or memory dumps go in. Nothing is sent.'
        w10Open = 'Windows before 11 24H2: no D3D12Core.dll (Agility SDK) lies beside palmline.exe, where the runtime needs it. In the Palmline package it is in the folder D3D12\; if it is missing, unpack the package anew.'
        askGone = '{0}{1}{1}was there and is not there now. A virus scanner may have removed it (look into its quarantine).{1}{1}A start will most likely fail. The launcher repairs nothing: unpack the Palmline package anew.'
        gFork = 'The runtime'; gForkSay = 'The package''s palmline.exe, in the launcher''s folder or the one above it.'; gForkDo = 'To Preparation'
        gTools = 'Tools to build with'; gToolsOk = 'Not needed: the Palmline package brings its program ready-made.'
        gToolsNeed = 'Missing: {0}. Not needed for the Palmline Launcher: the package brings its program ready-made.'; gToolsLater = 'Missing: {0}. Not needed for the Palmline Launcher.'; gToolsDo = 'Install what is missing'
        guideNote = 'This page comes up by itself as long as the game or palmline.exe is missing. The tab brings you back here at any time.'
        'frameInterval.text' = 'The game paces itself at 30 frames a second. The other values allow it 60 or 120 (PALMLINE_FRAME_RATE=60 or 120) or take the cap away (0): menus and videos reach that, the game world not necessarily with today''s build.'
    }
}

# ---- PC-Check: what was measured with Palmline ----
# The one table to update when a new run is measured: each row one way of running it, with the run's
# name and date; `fps` the mean frame rate the game itself ran at (measured without the 30 cap, the first 5-s window
# left out), `first` its slowest 5-s window. A row
# with `fps = $null` has not been measured yet and says so. Frames made in between by frame
# generation never go into these figures: what it adds is said on a line of its own.
$script:palmlineBasis = @{
    pc = @{ card = 'GeForce RTX 5090 (32 GB)'; cpu = 'Ryzen 7 9800X3D'; seconds = 180 }
    rows = @(
        @{ what = 'native'; run = 'pc2-native'; date = '2026-12-12'; fps = 37.5; first = 20.6 }
        @{ what = 'nort'; run = 'pc2-nort'; date = '2026-12-12'; fps = 38.6; first = 29.2 }
        @{ what = 'seriess'; run = 'pc2-s'; date = '2026-12-12'; fps = 39.1; first = 33.7 }
        @{ what = 'outside'; run = 'pc2-world'; date = '2026-12-12'; fps = 44.0; first = 19.0 }
        @{ what = 'dlss'; run = 'pc2-dlss'; date = '2026-12-12'; fps = 37.0; first = 31.5 }
        @{ what = 'dlssfg'; run = 'pc2-dlssfg'; date = '2026-12-12'; fps = 36.2; first = 26.5 }
        @{ what = 'fsr'; run = 'pc2-fsr'; date = '2026-12-12'; fps = 42.4; first = 31.7 }
        @{ what = 'fsrfg'; run = 'pc2-fsrfg'; date = '2026-12-12'; fps = 39.7; first = 17.5 }
        @{ what = 'xess'; run = 'pc2-xess'; date = '2026-12-12'; fps = 39.8; first = 22.3 }
        @{ what = 'world'; run = ''; date = ''; fps = $null; first = $null }
    )
}
$script:palmlineBasisWords = @{
    de = @{
        native = 'Bild wie Series X, mit Raytracing und dem eigenen Hochskalierer des Spiels, im Haus des Freie-Fahrt-Spielstands'
        dlss = 'mit DLSS (Qualität)'; dlssfg = 'mit DLSS (Qualität) und DLSS-Frame-Generation'; fsr = 'mit FSR (Qualität)'; fsrfg = 'mit FSR (Qualität) und FSR-Frame-Generation'; xess = 'mit XeSS (Qualität)'
        nort = 'ohne Raytracing (Ersatzlicht)'; seriess = 'mit dem Bild der Series S'; outside = 'draußen zu Fuß, vor dem Haus'
        world = 'beim Fahren durch die offene Welt'
        basis = 'Grundlage: Palmline-Lauf {0} vom {1} auf {2} und {3}: {4}, {5} s. Gemessen ohne die 30er-Grenze des Spiels, damit die Reserve sichtbar wird: im Mittel {6} Bilder/s, im langsamsten 5-Sekunden-Fenster {7}. Ein einziger Rechner: eine Schätzung, keine Zusage.'
        measured = '{0}: {1} Bilder/s (Lauf {2}, {3}).'; notYet = 'Noch nicht gemessen: {0}.'; or = '; '
    }
    en = @{
        native = 'the Series X picture with ray tracing and the title''s own upscaler, in the house of the free-roam save'
        dlss = 'with DLSS (quality)'; dlssfg = 'with DLSS (quality) and DLSS frame generation'; fsr = 'with FSR (quality)'; fsrfg = 'with FSR (quality) and FSR frame generation'; xess = 'with XeSS (quality)'
        nort = 'without ray tracing (stand-in light)'; seriess = 'with the Series S picture'; outside = 'outdoors on foot, outside the house'
        world = 'driving through the open world'
        basis = 'Basis: Palmline run {0} of {1} on a {2} and a {3}: {4}, {5} s. Measured without the game''s 30 cap, to show the headroom: mean {6} frames a second, the slowest 5-second window {7}. One computer only: an estimate, not a promise.'
        measured = '{0}: {1} frames a second (run {2}, {3}).'; notYet = 'Not measured yet: {0}.'; or = '; '
    }
}
# A figure or a date in a language's way of writing it.
function Format-PalmlineNumber($language, $n) { ([double]$n).ToString('0.0', [Globalization.CultureInfo]::GetCultureInfo($(if ($language -eq 'de') { 'de-DE' } else { 'en-US' }))) }
function Format-PalmlineDate($language, $date) {
    if ($language -ne 'de' -or "$date" -notmatch '^(\d{4})-(\d{2})-(\d{2})$') { return "$date" }
    "$([int]$matches[3]).$([int]$matches[2]).$($matches[1])"
}
function Get-PalmlineRow($what) { @($script:palmlineBasis.rows | Where-Object { $_.what -eq $what })[0] }
# The basis line of the PC-Check tab: the measured run, then what was measured besides it and what not yet.
function Format-PalmlineBasis($language) {
    $w = $script:palmlineBasisWords[$language]; $b = $script:palmlineBasis; $n = Get-PalmlineRow 'native'
    $lines = @($w.basis -f $n.run, (Format-PalmlineDate $language $n.date), $b.pc.card, $b.pc.cpu, $w.native, $b.pc.seconds, (Format-PalmlineNumber $language $n.fps), (Format-PalmlineNumber $language $n.first))
    $not = @()
    foreach ($r in @($b.rows | Where-Object { $_.what -ne 'native' })) {
        if ($null -ne $r.fps) { $say = "$($w[$r.what])"; $lines += $w.measured -f ($say.Substring(0, 1).ToUpper() + $say.Substring(1)),(Format-PalmlineNumber $language $r.fps), $r.run, (Format-PalmlineDate $language $r.date) }
        else { $not += $w[$r.what] }
    }
    if ($not.Count) { $lines += $w.notYet -f ($not -join $w.or) }
    $lines -join ' '
}
foreach ($language in 'de', 'en') {
    $script:editionTexts[$language].pcBasis = Format-PalmlineBasis $language
    $more = @{
        de = @{
            adviceFps = 'Zu erwarten, grob: {0} Bilder/s im Haus des Spielstands (Series X mit Raytracing), {1} draußen zu Fuß.'
            adviceFpsNote = 'Geschätzt aus dem Palmline-Lauf am Vergleichsrechner (Grundlage unten), umgerechnet mit dem Tempo deines Prozessors. Das Spiel selbst geht höchstens mit 30 Bildern/s; Zwischenbilder der Frame Generation zählen hier nicht mit.'
            adviceRtCost = 'Raytracing beleuchtet Räume und Schatten erst richtig. Am Vergleichsrechner kostete es kaum Bildrate (37,5 statt 38,6 Bilder/s), weil dort der Prozessor bremst; auf schwächeren Karten kostet es mehr. Wird es zu langsam, zuerst das abschalten.'
            pcNotYet = 'noch nicht gemessen'
            upAdviceRtxFg = 'Für deine Karte: DLSS (Qualität) als Hochskalierer und DLSS-Frame-Generation (Tab SPIELEN, Einstellungen, Karte BILDRATE UND HOCHSKALIERUNG). Die DLSS-Dateien bringt Palmline nicht mit: „DLSS-/XeSS-DLL suchen“ findet sie in deinen installierten Spielen.'
            upAdviceRtx = 'Für deine Karte: DLSS (Qualität) als Hochskalierer (Tab SPIELEN, Einstellungen, Karte BILDRATE UND HOCHSKALIERUNG); DLSS-Frame-Generation braucht eine RTX 40 oder neuer, darum FSR-Frame-Generation. Die DLSS-Dateien bringt Palmline nicht mit: „DLSS-/XeSS-DLL suchen“ findet sie in deinen installierten Spielen.'
            upAdviceArc = 'Für deine Karte: XeSS als Hochskalierer (oder FSR) und FSR-Frame-Generation (Tab SPIELEN, Einstellungen, Karte BILDRATE UND HOCHSKALIERUNG). Die XeSS-Datei bringt Palmline nicht mit: „DLSS-/XeSS-DLL suchen“ findet sie in deinen installierten Spielen; FSR liegt im Palmline-Paket. Die Thread-Prioritäten sind auf Intel-Karten von selbst an.'
            upAdviceFsr = 'Für deine Karte: FSR als Hochskalierer und FSR-Frame-Generation (Tab SPIELEN, Einstellungen, Karte BILDRATE UND HOCHSKALIERUNG). FSR läuft auf jeder Karte; seine Dateien liegen im Palmline-Paket.'
            upAdviceFgEffect = 'Mit Frame Generation: gezeigte Bilder ≈ ×2. Das Spiel selbst läuft weiter mit der echten Bildrate oben; die Steuerung reagiert nicht schneller.'
            upAdviceOff = 'Hochskalierer und Frame Generation sind aus, solange du sie nicht wählst.'
        }
        en = @{
            adviceFps = 'To expect, roughly: {0} frames a second in the house of the save (Series X with ray tracing), {1} outdoors on foot.'
            adviceFpsNote = 'Estimated from the Palmline run on the reference computer (basis below), scaled by your processor''s speed. The game itself goes at 30 frames a second at most; frames made in between by frame generation do not count here.'
            adviceRtCost = 'Only ray tracing lights rooms and shadows as they should be. On the reference computer it cost hardly any frame rate (37.5 instead of 38.6 frames a second), as the processor held it back there; on weaker cards it costs more. If it gets too slow, turn that off first.'
            pcNotYet = 'not measured yet'
            upAdviceRtxFg = 'For your card: DLSS (quality) as the upscaler and DLSS frame generation (PLAY tab, Settings, card FRAME RATE AND UPSCALING). Palmline does not bring the DLSS files: "Find DLSS/XeSS DLL" finds them in the games you have installed.'
            upAdviceRtx = 'For your card: DLSS (quality) as the upscaler (PLAY tab, Settings, card FRAME RATE AND UPSCALING); DLSS frame generation needs an RTX 40 or newer, so FSR frame generation. Palmline does not bring the DLSS files: "Find DLSS/XeSS DLL" finds them in the games you have installed.'
            upAdviceArc = 'For your card: XeSS as the upscaler (or FSR) and FSR frame generation (PLAY tab, Settings, card FRAME RATE AND UPSCALING). Palmline does not bring the XeSS file: "Find DLSS/XeSS DLL" finds it in the games you have installed; FSR comes in the Palmline package. The thread priorities are on by themselves on Intel cards.'
            upAdviceFsr = 'For your card: FSR as the upscaler and FSR frame generation (PLAY tab, Settings, card FRAME RATE AND UPSCALING). FSR runs on every card; its files come in the Palmline package.'
            upAdviceFgEffect = 'With frame generation: frames shown ≈ ×2. The game itself still runs at the real frame rate above; the controls do not answer any faster.'
            upAdviceOff = 'Upscalers and frame generation stay off unless you choose them.'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:editionTexts[$language][$k] = $more[$language][$k] }
}
# The edition's estimate: the frame rate in the house from the Palmline run (its slowest window to its
# mean, measured without the 30 cap and clamped to 30 here), scaled by the processor as the upstream's is; the open world, not measured yet, says so.
${function:Get-PcAdviceBase} = ${function:Get-PcAdvice}
function Get-PcAdvice($pc) {
    $a = Get-PcAdviceBase $pc
    if (-not $script:edition) { return $a }
    $n = Get-PalmlineRow $(if ($a.profile -eq 's') { 'seriess' } else { 'native' }); $out = Get-PalmlineRow 'outside'
    $part = if ($pc.speed) { [math]::Max(0.3, [math]::Min(1.15, $pc.speed / $pcReference.speed)) } else { 1.0 }
    if (-not $a.rayTracing) { $part /= $pcReference.rtCost }
    $round = { param($x) [int][math]::Round([math]::Min(30, $x * $part)) }
    $span = { param($r) $lo = & $round $r.first; $hi = & $round $r.fps; if ($lo -eq $hi) { "$hi" } else { T 'fpsRange' @($lo, $hi) } }
    $a.scenes = & $span $n
    $a.world = if ($null -ne $out.fps) { & $span $out } else { T 'pcNotYet' }
    $a
}
# The lines of the advice on upscalers and frame generation, by the card: DLSS on NVIDIA RTX (its
# frame generation from RTX 40 on), XeSS or FSR on Intel's, FSR on every other card; then what frame generation does, on a
# line of its own. Only in the edition.
function Get-PcUpscaleAdvice($pc) {
    if (-not $script:edition) { return }
    $name = "$($pc.card.name)"
    $rtx = $name -match 'NVIDIA|GeForce|Quadro' -and $name -match '\bRTX\b'
    $fg = $rtx -and ($name -match 'RTX\s*[4-9]0\d0' -or $name -match '\bAda\b|Blackwell')
    $arc = $name -match '\bIntel\b|\bArc\b'
    $key = if ($fg) { 'upAdviceRtxFg' } elseif ($rtx) { 'upAdviceRtx' } elseif ($arc) { 'upAdviceArc' } else { 'upAdviceFsr' }
    @{ text = (T $key); colour = '#9df0c0' }
    @{ text = (T 'upAdviceFgEffect'); colour = $null }
    @{ text = (T 'upAdviceOff'); colour = $null }
}
# The name Palmline reads a switch by that is named by the upstream's (VICTORY_OUTPUT is
# PALMLINE_RESOLUTION): as the runtime chosen names it, Palmline (Get-KinName), whether or not a
# palmline.exe is there yet; one Palmline has no name of its own for keeps the rest of its name.
function Get-EditionSwitch($name) {
    $was = $script:kin; $script:kin = 'PALMLINE'
    try { $as = Get-KinName $name } finally { $script:kin = $was }
    if ($as) { $as } else { 'PALMLINE_' + "$name".Substring(8) }
}
# A text in the edition's words: switches by Palmline's names, the launcher's folder and the zip of
# its logs by Palmline's name.
function Convert-EditionText($text) {
    if ($text -isnot [string]) { return $text }
    $t = [regex]::Replace($text, '\bVICTORY_[A-Z0-9_]*[A-Z0-9]', [Text.RegularExpressions.MatchEvaluator] { param($m) Get-EditionSwitch $m.Value })
    $t = $t -creplace '\bVICTORY_', 'PALMLINE_'
    $t.Replace('VIctory-Launcher', 'Palmline-Launcher').Replace('VIctory-logs', 'Palmline-logs')
}
# Every text of both languages, once the tables are read (launcher.ps1, before the window's texts are set).
function Use-EditionTexts {
    foreach ($language in 'de', 'en') {
        $t = $script:texts[$language]
        foreach ($k in @($t.Keys)) { $t[$k] = Convert-EditionText $t[$k] }
        foreach ($k in $script:editionTexts[$language].Keys) { $t[$k] = Convert-EditionText $script:editionTexts[$language][$k] }
    }
}

# ---- The package ----
$script:package = $null   # dir, version, source (the address of the description), why (no updates: none, empty, https, version), olds
$script:pkgAsk = $null    # the look on its way
$script:pkgFound = $null  # what it found that is newer: the description, read
$script:pkgGet = $null    # the download on its way
# Whether an address is one an update is asked of or fetched from: https, and nothing else.
function Test-PackageUrl($url) { "$url" -cmatch '^https://[A-Za-z0-9.-]+(:\d+)?(/[^\s"<>\\]*)?$' }
function Test-PackageVersion($version) { "$version" -match '^\d{1,9}(\.\d{1,9}){0,7}$' }
# -1, 0 or 1: `$a` before, the same as or after `$b`, number by number (a number that is not there is 0).
function Compare-PackageVersion($a, $b) {
    $x = @("$a".Split('.') | ForEach-Object { [long]$_ }); $y = @("$b".Split('.') | ForEach-Object { [long]$_ })
    for ($i = 0; $i -lt [math]::Max($x.Count, $y.Count); $i++) {
        $p = if ($i -lt $x.Count) { $x[$i] } else { 0 }; $q = if ($i -lt $y.Count) { $y[$i] } else { 0 }
        if ($p -ne $q) { if ($p -lt $q) { return -1 } else { return 1 } }
    }
    0
}
# The version a package's VERSION says ('' if it has none that is one).
function Read-PackageVersion($dir) {
    $file = Join-Path $dir 'VERSION'
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { return '' }
    $v = "$(Get-Content -LiteralPath $file -TotalCount 1 -ErrorAction SilentlyContinue)".Trim()
    if (Test-PackageVersion $v) { return $v }
    # (A first line that names the package with a date, as "Palmline 2026-12-06-2" does: its date
    # and number, with points between them.)
    if ($v -match '(?<![\d.])(\d{4})[-.](\d{1,2})[-.](\d{1,2})(?:[-.](\d{1,3}))?(?![\d])') {
        $n = @($matches[1], $matches[2], $matches[3]); if ($matches[4]) { $n += $matches[4] }
        $w = $n -join '.'
        if (Test-PackageVersion $w) { return $w }
    }
    ''
}
# What a package's update-source.txt says: `url`, or '' and `why` (none, empty, https).
function Read-PackageSource($dir) {
    $file = Join-Path $dir 'update-source.txt'
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { return @{ url = ''; why = 'none' } }
    $line = @(Get-Content -LiteralPath $file -ErrorAction SilentlyContinue | ForEach-Object { "$_".Trim() } | Where-Object { $_ -and -not $_.StartsWith('#') }) | Select-Object -First 1
    if (-not $line) { return @{ url = ''; why = 'empty' } }
    if (-not (Test-PackageUrl $line)) { return @{ url = ''; why = 'https' } }
    @{ url = "$line"; why = '' }
}
# The package this launcher is in: the folder of palmline.exe, the launcher's own or the one above,
# with a VERSION beside palmline.exe ('' if there is none).
function Find-PackageDir {
    $places = @()
    if ($script:victory) { $places += Split-Path "$($script:victory)" }
    $places += @($PSScriptRoot, (Split-Path $PSScriptRoot))
    foreach ($d in $places) {
        if ($d -and (Test-Path -LiteralPath (Join-Path $d 'VERSION') -PathType Leaf) -and (Test-Path -LiteralPath (Join-Path $d 'palmline.exe') -PathType Leaf)) { return [IO.Path]::GetFullPath($d).TrimEnd('\') }
    }
    ''
}
# The previous versions beside the package (<pkg>.old-<version>), the newest first.
function Get-PackageOlds($dir) {
    if (-not $dir) { return @() }
    $parent = Split-Path $dir; $leaf = Split-Path $dir -Leaf
    $found = @(Get-ChildItem -LiteralPath $parent -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name.StartsWith("$leaf.old-", [StringComparison]::OrdinalIgnoreCase) } | ForEach-Object {
            $rest = $_.Name.Substring($leaf.Length + 5)
            $v = if ($rest -match '^(\d{1,9}(\.\d{1,9}){0,7})(-\d+)?$') { $matches[1] } else { '' }
            @{ dir = $_.FullName; name = $_.Name; version = $v; time = $_.LastWriteTimeUtc
                key = $(if ($v) { (@($v.Split('.') | ForEach-Object { $_.PadLeft(10, '0') }) -join '.') } else { '' }) }
        })
    @($found | Sort-Object @{ Expression = { $_.key }; Descending = $true }, @{ Expression = { $_.time }; Descending = $true })
}
function Read-Package {
    $dir = Find-PackageDir
    if (-not $dir) { $script:package = @{ dir = ''; version = ''; source = ''; why = 'none'; olds = @() }; return }
    $s = Read-PackageSource $dir
    $v = Read-PackageVersion $dir
    $script:package = @{ dir = $dir; version = $v; source = $(if ($v) { $s.url } else { '' }); why = $(if (-not $v) { 'version' } else { $s.why }); olds = @(Get-PackageOlds $dir) }
}
# A description of the newest version, read: version, url, sha256, size (0: not said), notes; or `why` it cannot be used.
function Read-PackageManifest($text) {
    $m = $null
    try { $m = ConvertFrom-Json "$text" } catch { }
    if ($m -isnot [Management.Automation.PSCustomObject]) { return @{ why = 'json' } }
    $v = "$($m.version)".Trim()
    if (-not (Test-PackageVersion $v)) { return @{ why = 'version' } }
    $url = "$($m.url)".Trim()
    if (-not (Test-PackageUrl $url)) { return @{ why = 'url' } }
    $sha = "$($m.sha256)".Trim().ToLowerInvariant()
    if ($sha -notmatch '^[0-9a-f]{64}$') { return @{ why = 'sha' } }
    $size = 0L
    if ($null -ne $m.size -and "$($m.size)" -ne '') { if (-not [long]::TryParse("$($m.size)", [ref]$size) -or $size -le 0) { return @{ why = 'size' } } }
    # (What it says of itself: shown with the question, without signs that are no text, and not too long.)
    $notes = ("$($m.notes)" -replace '[\x00-\x09\x0B-\x1F\x7F]', ' ').Trim()
    if ($notes.Length -gt 900) { $notes = $notes.Substring(0, 900).TrimEnd() + ' …' }
    @{ why = ''; version = $v; url = $url; sha256 = $sha; size = $size; notes = $notes }
}
# Whether a file downloaded is the one described: '' or why not (size, sha).
function Test-PackageFile($file, $m) {
    $length = (Get-Item -LiteralPath $file).Length
    if ($m.size -and $length -ne $m.size) { return @{ why = 'size'; size = $length } }
    $sha = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($sha -ne $m.sha256) { return @{ why = 'sha'; size = $length } }
    @{ why = ''; size = $length }
}
# The zip unpacked beside the package as <pkg>.new: `dir`, or `why` it was not (path, layout,
# version), with nothing left of it beside the package then.
function Expand-Package($zip, $dir, $version) {
    $new = "$dir.new"; $unpack = "$dir.unpack"
    foreach ($d in $new, $unpack) { if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force } }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [IO.Compression.ZipFile]::OpenRead($zip)
    try {
        foreach ($e in $archive.Entries) {
            $n = $e.FullName.Replace('\', '/')
            if ($n.StartsWith('/') -or $n.Contains(':') -or $n -match '(^|/)\.\.(/|$)') { return @{ why = 'path' } }
        }
    } finally { $archive.Dispose() }
    try {
        [IO.Compression.ZipFile]::ExtractToDirectory($zip, $unpack)
        $top = $unpack
        if (-not (Test-Path -LiteralPath (Join-Path $unpack 'VERSION') -PathType Leaf)) {
            $items = @(Get-ChildItem -LiteralPath $unpack -Force)
            if ($items.Count -eq 1 -and $items[0].PSIsContainer -and (Test-Path -LiteralPath (Join-Path $items[0].FullName 'VERSION') -PathType Leaf)) { $top = $items[0].FullName } else { return @{ why = 'layout' } }
        }
        $got = Read-PackageVersion $top
        if (-not $got -or (Compare-PackageVersion $got $version) -ne 0) { return @{ why = 'version'; got = $got } }
        [IO.Directory]::Move($top, $new)
        @{ why = ''; dir = $new }
    } finally { if (Test-Path -LiteralPath $unpack) { Remove-Item -LiteralPath $unpack -Recurse -Force -ErrorAction SilentlyContinue } }
}
# What the old package has at its top and the new one lacks, copied into the new one: the names.
function Copy-PackageLeft($dir, $new) {
    # (The Linux launcher of the old package stays behind where the new one brings its own: the file
    # name carries the version, so the old one would sit beside the new one.)
    $newLinux = @(Get-ChildItem -LiteralPath $new -Filter 'Palmline-Launcher-*.AppImage' -File -ErrorAction SilentlyContinue).Count
    foreach ($item in @(Get-ChildItem -LiteralPath $dir -Force)) {
        if ($newLinux -and -not $item.PSIsContainer -and $item.Name -like 'Palmline-Launcher-*.AppImage') { continue }
        $to = Join-Path $new $item.Name
        if (Test-Path -LiteralPath $to) {
            # (The player's mods are merged into the ones the new package brings: launcher-mods.ps1.)
            if ($item.Name -eq 'mods' -and $item.PSIsContainer -and (Get-Command Merge-ModsFolder -ErrorAction SilentlyContinue)) {
                if (@(Merge-ModsFolder $dir $new).Count) { 'mods' }
            }
            continue
        }
        Copy-Item -LiteralPath $item.FullName -Destination $to -Recurse -Force
        $item.Name
    }
}
# Whether the folder `$a` is `$b` or lies inside it.
function Test-PackageInside($a, $b) {
    $x = [IO.Path]::GetFullPath("$a").TrimEnd('\') + '\'; $y = [IO.Path]::GetFullPath("$b").TrimEnd('\') + '\'
    $x.StartsWith($y, [StringComparison]::OrdinalIgnoreCase)
}
# What would be renamed with the package and must not be ('' if nothing): what the launcher keeps,
# and the game's folder.
function Get-PackageRisk($dir) {
    foreach ($p in @("$state", "$(Get-Game)")) {
        if ($p -and ((Test-PackageInside $p $dir) -or (Test-PackageInside $dir $p))) { return $p }
    }
    ''
}
# The helper that swaps the folders once the launcher has closed, copied into update\ and started
# from there; and the launcher closes. `$back`: the name of the previous version to go back to.
function Start-PackageSwap($dir, $oldVersion, $back = '') {
    $work = Join-Path $state 'update'
    New-Item -ItemType Directory -Force $work | Out-Null
    $helper = Join-Path $work 'launcher-swap.ps1'
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'launcher-swap.ps1') -Destination $helper -Force
    # (The launcher is started again from where it lies in the package then: the same place in it.)
    $here = [IO.Path]::GetFullPath($PSScriptRoot).TrimEnd('\')
    $launch = if (Test-PackageInside $here $dir) { Join-Path $dir $here.Substring($dir.Length).TrimStart('\') } else { $here }
    $line = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', (Get-Argument $helper), '-Package', (Get-Argument $dir), '-OldVersion', (Get-Argument "$oldVersion"), '-LauncherPid', "$PID", '-Launch', (Get-Argument $launch))
    if ($back) { $line += @('-Back', '-Old', (Get-Argument $back)) }
    Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList ($line -join ' ') -WindowStyle Hidden -WorkingDirectory (Get-Literal $work)
    $window.Close()
}
# ---- What the window does with it ----
function Test-PackageBusy { [bool]($script:session -or $script:step -or $script:queue.Count -or (Test-Running)) }
# "Check for update", or the look at the start: the description is asked for without the window waiting.
function Start-PackageCheck([switch]$Asked) {
    if (-not $script:edition -or $script:pkgAsk -or $script:pkgGet) { return }
    Read-Package
    $p = $script:package
    if (-not $p.dir -or -not $p.source) { Show-Package; return }
    $script:pkgAsk = @{ web = (Start-Web $p.source -most 60); asked = [bool]$Asked }
    Show-Package
}
# (When the window opens: only where it was turned on, and not for a picture, a printed line or a
# run that closes by itself.)
function Start-PackageAtStart {
    if (-not $script:edition -or -not $keep -or $Shot -or -not $config.pkgCheckAtStart) { return }
    if ($Prepare -or $Verify -or $MakeList -or $Start -or $Install -or $Run -or $PrintStart -or $PrintBuild) { return }
    Start-PackageCheck
}
# (Each look of the window's timer.)
function Step-Package {
    $a = $script:pkgAsk
    if ($a -and (Step-Web $a.web)) {
        $script:pkgAsk = $null; $script:pkgFound = $null
        $p = $script:package
        if ($null -eq $a.web.text) { Say (T 'pkgNotChecked' @($a.web.error)) }
        else {
            $m = Read-PackageManifest $a.web.text
            if ($m.why) { Say (T 'pkgBadManifest' @((T "pkgWhy_$($m.why)"))) }
            elseif ((Compare-PackageVersion $m.version $p.version) -gt 0) { $script:pkgFound = $m; Say (T 'pkgNews' @($m.version)) }
            elseif ($a.asked) { Say (T 'pkgCurrent' @($p.version)) }
        }
        Show-Package
    }
    $g = $script:pkgGet
    if (-not $g) { return }
    if (-not $g.task.IsCompleted) {
        # (The bar is the steps' own while a step runs: it shows this only when none does.)
        if (-not $script:step) {
            $done = 0.0; try { if (Test-Path -LiteralPath $g.part) { $done = [double](Get-Item -LiteralPath $g.part).Length } } catch { }
            Show-Progress (T 'pkgGet' @($g.m.version)) ([int]($done / 1MB)) ([int]($g.m.size / 1MB)) ((Get-Date) - $g.began).TotalSeconds 'MB'
        }
        return
    }
    $script:pkgGet = $null
    try { $g.client.Dispose() } catch { }
    if (-not $script:step) { Hide-Progress }
    if ($g.task.Status -ne 'RanToCompletion') {
        $e = $g.task.Exception; while ($e -and $e.InnerException) { $e = $e.InnerException }
        Say (T 'pkgFailed' @($(if ($e) { $e.Message } else { "$($g.task.Status)" })))
        Remove-Item -LiteralPath $g.part -ErrorAction SilentlyContinue
        Show-Package; return
    }
    Complete-PackageDownload $g
}
# "Update to <version>": asked, then downloaded beside the window (Step-Package).
function Start-PackageDownload {
    $m = $script:pkgFound; $p = $script:package
    if (-not $m -or -not $p.dir -or $script:pkgGet) { return }
    if (Test-PackageBusy) { Say (T 'pkgBusy'); return }
    $risk = Get-PackageRisk $p.dir
    if ($risk) { Say (T 'pkgRisk' @($risk, $p.dir)); return }
    if (-not (Test-PackageUrl $m.url)) { Say (T 'pkgBadManifest' @((T 'pkgWhy_url'))); return }
    $work = Join-Path $state 'update'
    $leaf = Split-Path $p.dir -Leaf
    $size = if ($m.size) { T 'askPkgSize' @(($m.size / 1MB)) } else { '' }
    $notes = if ($m.notes) { T 'askPkgNotes' @($m.notes, "`n") } else { '' }
    $leftover = if (Test-Path -LiteralPath "$($p.dir).new") { T 'askPkgLeftover' @("$leaf.new") } else { '' }
    $asked = T 'askPkg' @($m.version, $p.version, $size, $m.url, $notes, $work, "`n", "$leaf.old-$($p.version)", $leftover)
    if (-not (Show-Ask (T 'askPkgTitle' @($m.version)) $asked (T 'askPkgYes') (T 'askNo'))) { return }
    try {
        New-Item -ItemType Directory -Force $work | Out-Null
        $file = Join-Path $work "palmline-$($m.version).zip"; $part = "$file.part"
        Remove-Item -LiteralPath $part, $file -ErrorAction SilentlyContinue
        $client = New-Object Net.WebClient
        Set-WebClient $client; $client.Headers['User-Agent'] = 'Palmline-Launcher'
        $task = $client.DownloadFileTaskAsync([Uri]$m.url, $part)
    } catch { Say (T 'pkgFailed' @($_.Exception.Message)); return }
    $script:pkgGet = @{ m = $m; file = $file; part = $part; client = $client; task = $task; began = Get-Date }
    Show-Package
}
# The download is there: checked, unpacked as <pkg>.new with what only the old one has, the older
# previous versions deleted if the answer is yes, and the folders swapped once the launcher has closed.
function Complete-PackageDownload($g) {
    $p = $script:package
    $window.Cursor = [Windows.Input.Cursors]::Wait
    try {
        $check = Test-PackageFile $g.part $g.m
        if ($check.why) { Say (T "pkgBad_$($check.why)" @($check.size, $g.m.size)); Remove-Item -LiteralPath $g.part -ErrorAction SilentlyContinue; return }
        Move-Item -LiteralPath $g.part -Destination $g.file -Force
        Say (T 'pkgGot' @(($check.size / 1MB)))
        Say (T 'pkgUnpack' @("$($p.dir).new"))
        $window.Dispatcher.Invoke([Action] { }, [Windows.Threading.DispatcherPriority]::Background)
        $x = Expand-Package $g.file $p.dir $g.m.version
        if ($x.why) { Say (T "pkgBad_$($x.why)" @($x.got, $g.m.version)); return }
        $left = @(Copy-PackageLeft $p.dir $x.dir)
        if ($left.Count) { Say (T 'pkgLeft' @($left -join ', ')) }
    } catch { Say (T 'pkgFailed' @($_.Exception.Message)); return }
    finally { $window.Cursor = $null; Remove-Item -LiteralPath $g.file -ErrorAction SilentlyContinue; Show-Package }
    # (Only the newest previous version is kept for the way back: older ones go only after a question.)
    $olds = @(Get-PackageOlds $p.dir)
    if ($olds.Count -and (Show-Ask (T 'askPkgOlderTitle') (T 'askPkgOlder' @($p.version, (@($olds | ForEach-Object { "  $($_.name)" }) -join "`n"), "`n")) (T 'askPkgOlderYes') (T 'askPkgOlderNo'))) {
        foreach ($o in $olds) { try { Remove-Item -LiteralPath $o.dir -Recurse -Force -ErrorAction Stop } catch { Say (T 'pkgFailed' @($_.Exception.Message)) } }
    }
    Say (T 'pkgSwap' @($g.m.version))
    Start-PackageSwap $p.dir $p.version
}
# "Back to <version>": asked, then the folders are swapped back once the launcher has closed.
function Invoke-PackageBack {
    Read-Package
    $p = $script:package
    $o = @($p.olds)[0]
    if (-not $o -or -not $p.dir) { Show-Package; return }
    if ((Test-PackageBusy) -or $script:pkgGet) { Say (T 'pkgBusy'); return }
    $risk = Get-PackageRisk $p.dir
    if ($risk) { Say (T 'pkgRisk' @($risk, $p.dir)); return }
    $leaf = Split-Path $p.dir -Leaf
    if (Test-Path -LiteralPath "$($p.dir).new") { Say (T 'pkgBackBlocked' @("$($p.dir).new")); return }
    $v = if ($o.version) { $o.version } else { $o.name }
    if (-not (Show-Ask (T 'askBackTitle' @($v)) (T 'askBack' @($v, $p.dir, "$leaf.new", $o.name, "`n")) (T 'askBackYes') (T 'askNo'))) { return }
    Start-PackageSwap $p.dir $p.version $o.name
}
function Show-Package {
    if (-not $ui.PkgBox) { return }
    if (-not $script:edition) { $ui.PkgBox.Visibility = 'Collapsed'; return }
    $ui.PkgBox.Visibility = 'Visible'
    if (-not $script:package) { Read-Package }
    $p = $script:package
    if (-not $p.dir) { $ui.PkgSay.Text = T 'pkgNone' }
    else {
        $from = switch ($p.why) { '' { T 'pkgFrom' @(([Uri]$p.source).Host) } 'none' { T 'pkgOffNone' } 'empty' { T 'pkgOffEmpty' } 'https' { T 'pkgOffHttps' } default { T 'pkgOffVersion' } }
        $now = if ($script:pkgAsk) { T 'pkgLooking' } elseif ($script:pkgFound) { T 'pkgNews' @($script:pkgFound.version) } else { '' }
        $ui.PkgSay.Text = (@((T 'pkgSay' @($(if ($p.version) { $p.version } else { T 'pkgUnknown' }))), $from, $now) | Where-Object { $_ }) -join '   ·   '
    }
    $ui.PkgCheck.Content = T 'pkgCheck'; $ui.PkgCheck.ToolTip = T 'pkgCheckTip'
    $ui.PkgCheck.IsEnabled = [bool]($p.dir -and $p.source -and -not $script:pkgAsk -and -not $script:pkgGet)
    $ui.PkgCheck.Visibility = $(if ($p.dir) { 'Visible' } else { 'Collapsed' })
    $ui.PkgApply.Visibility = $(if ($script:pkgFound) { 'Visible' } else { 'Collapsed' })
    if ($script:pkgFound) { $ui.PkgApply.Content = T 'pkgApply' @($script:pkgFound.version); $ui.PkgApply.IsEnabled = -not $script:pkgGet }
    $o = @($p.olds)[0]
    $ui.PkgBack.Visibility = $(if ($o) { 'Visible' } else { 'Collapsed' })
    if ($o) { $ui.PkgBack.Content = T 'pkgBack' @($(if ($o.version) { $o.version } else { $o.name })); $ui.PkgBack.ToolTip = T 'pkgBackTip' @($o.name); $ui.PkgBack.IsEnabled = -not $script:pkgGet }
    $ui.PkgAtStart.Content = T 'pkgAtStart'; $ui.PkgAtStart.Tag = T 'pkgAtStartTag'; $ui.PkgAtStart.IsChecked = [bool]$config.pkgCheckAtStart
    $ui.PkgAtStart.Visibility = $(if ($p.source) { 'Visible' } else { 'Collapsed' })
}

foreach ($n in 'PkgBox', 'PkgSay', 'PkgCheck', 'PkgApply', 'PkgBack', 'PkgAtStart') { $ui[$n] = $window.FindName($n) }
if ($script:edition) {
    # (The look at the start: off unless turned on.)
    if ($config.pkgCheckAtStart -isnot [bool]) { $config.pkgCheckAtStart = $false }
    Read-Package
}
$ui.PkgCheck.Add_Click({ Start-PackageCheck -Asked })
$ui.PkgApply.Add_Click({ Start-PackageDownload })
$ui.PkgBack.Add_Click({ Invoke-PackageBack })
$ui.PkgAtStart.Add_Click({ param($from, $e) $config.pkgCheckAtStart = [bool]$from.IsChecked; Save-Config })
$timer.Add_Tick({ if ($script:pkgAsk -or $script:pkgGet) { Step-Package } })
