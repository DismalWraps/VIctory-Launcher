# The launcher's tab of what was done, newest first. Read into launcher.ps1 (it uses that file's
# window, texts and question; it is not run by itself).
#
# What is kept (launcher.ps1, Add-History; %LOCALAPPDATA%\VIctory-Launcher\history.json, the last
# 400): every session with its fork, its time, its frame rate (the mean, and behind what an entry
# always held the median, the low end, the worst reading and the seconds to the first reading),
# the settings it ran with and the code it ended with by itself (and, behind all of these, what
# its last lines said of why, where they said something known: "Why a session ended", below;
# and behind that its low figures without the warm-up and its peaks of memory);
# every step that ended (a download, a build, the preparation),
# with its code where it failed (and, of a download or a build, what its last lines said of why,
# where they said something known: launcher-forks.ps1); every check of the game's files;
# changes of the fork in use and of the save. An entry is a key of a text and what is put into
# it, so that it reads in the language shown now.
#
# The logs, packed for someone else to read ("Pack the logs"): a zip on the desktop (in the
# launcher's own folder where there is no desktop; beside the settings file where another one
# than launcher.json is used), named VIctory-logs-<time>.zip, with
#   launcher/...     the lines of the steps the launcher ran (launcher-*.out), and history.json
#   runtime/...      the lines of the session that runs or ran last (logs\session.out), the newest
#                    logs kept of the fork chosen ("Log the session"), and *.log files that fork
#                    wrote into its own data folder
#   system.txt       the launcher and the fork, Windows, processor, memory, graphics cards and
#                    their drivers (no name of the computer or its user, no serial number, no
#                    address of a network card)
#   MANIFEST.txt     each file, with how much was replaced in it
# Every file in it is text and goes through the replacements while it is written: the user's
# folder (as it is written with \, with the \\ of JSON, or with /) becomes %USERPROFILE%, the
# game's folder <game>, the user's name <user> and the computer's name <pc>; the two names only
# where they stand as words of their own, not inside a longer one; all without regard to case.
# Of a file over 200 MB only the last 200 MB go in. The zip is written as <name>.zip.partial and
# gets its name when it is whole; where that fails the part is removed and why is said. Nothing
# of the game, no save and no memory dump is taken, and nothing is sent anywhere.
# The work runs beside the window (a runspace, as the PC check's), with all it needs given to it;
# the window's timer says what came of it.

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            hHistory = 'VERLAUF'; hClear = 'Verlauf leeren'
            historyNone = 'Noch nichts. Hier steht, was du mit dem Launcher gemacht hast: Sitzungen mit Dauer und Bildrate, Downloads und Builds, Prüfungen, Wechsel von Fork und Spielstand.'
            hSessionSaid = '{0}: {1} gespielt, Ø {2:n1} fps aus {3:n0} Messwerten'; hSessionNone = '{0}: Sitzung von {1}, die Laufzeit hat keine Bildrate gemeldet'; hWithSave = 'Spielstand „{0}“'
            hStepDone = '{0}: fertig nach {1}'; hStepFailed = '{0}: mit Fehler {1} beendet'; hStepStopped = '{0}: abgebrochen'; hWithExit = 'endete mit Fehler {0}'
            hCheck_same = 'Spieldateien geprüft: alle {0:n0} Dateien ({1:n1} GB) stimmen'; hCheck_differs = 'Spieldateien geprüft: {3} verändert, {4} fehlen, {5} unlesbar (von {0:n0} Dateien)'
            hCheck_recorded = 'Stand der Spieldateien festgehalten: {0:n0} Dateien ({1:n1} GB)'; hWithList = 'Prüfsummenliste „{0}“'
            hSessionUnseen = '{0}: gestartet; die Startzeile kam sofort zurück, {1} läuft weiter. Keine Spielzeit gezählt'; hWithNoCount = 'nicht zur Spielzeit gezählt (länger als {0} am Stück)'
            hUse = 'Fork in Verwendung: {0}'; hPcApplied = 'Empfehlung des PC-Checks übernommen: {0}'
            hSaveFix = 'Spielstand in Ordnung gebracht: {0} ({1})'; hSaveExport = 'Spielstand exportiert: {0} → {1}'; hSaveImport = 'Spielstand importiert: {0} → {1}'; hSaveBack = 'Ordner des Spielstands zurückgeholt: {0} (Kopie vom {1})'
            hSaveUse = 'Spielstand gewählt: {0}'; hSaveOwn = 'Spielstand gewählt: der aktive des Forks'; hSaveNew = 'Neuer Spielstand: {0}'
            hSaveCopy = 'Spielstand kopiert: {0} → {1}'; hSaveRename = 'Spielstand umbenannt: {0} → {1}'; hSaveDelete = 'Spielstand gelöscht (verschoben): {0}'; hSaveTake = 'Spielstand übernommen: {0} → {1}'
            askClearTitle = 'Verlauf leeren?'; askClear = 'Alle Einträge des Verlaufs werden entfernt. Messwerte und Spielzeiten der Forks bleiben.'; askClearYes = 'Leeren'
            hWithGuard = 'vom Speicherwächter beendet'; hWithStall = 'vom Einfrier-Wächter beendet'
            hSaveRestore = 'Sicherung der Spielstände zurückgeholt: {0} ({1:n0} Dateien)'; hProgramTaken = 'Programm von {0} als neuer Stand übernommen'
            hPack = 'Logs packen'; hPacking = 'Logs werden gepackt …'
            hPackTip = 'Schreibt VIctory-logs-<Zeit>.zip nach {0}: die Zeilen der Schritte des Launchers, den Verlauf, die neuesten Protokolle der Laufzeit des gewählten Forks (Schalter „Sitzung protokollieren“) und eine system.txt (Windows, Prozessor, Arbeitsspeicher, Grafikkarte und Treiber). In jeder Datei werden der Pfad des Benutzerordners, der Benutzer- und der Rechnername und der Spielordner ersetzt. Spieldateien, Spielstände und Speicherabbilder kommen nicht hinein. Es wird nichts gesendet.'
            packDone = 'Log-Paket geschrieben: {0} ({1} Dateien, {2} Ersetzungen).'; packFailed = 'Das Log-Paket ließ sich nicht schreiben: {0} Die angefangene Datei wurde entfernt.'
            packNoLog = 'Im Paket ist kein Protokoll der Laufzeit. Dafür „Sitzung protokollieren“ einschalten, einmal spielen und neu packen.'
            hPackDone = 'Log-Paket geschrieben: {0} ({1} Dateien, {2} Ersetzungen)'; hPackFailed = 'Log-Paket nicht geschrieben: {0}'
            hPlayTime = 'SPIELZEIT'; hPlayFps = 'Ø BILDRATE'; playFps = '{0:0.0} fps'
            playTimeNote = '{0:n0} Sitzung(en) mit {1} in diesem Spielstand, zuletzt {2}'; playTimeEmpty = 'Noch keine Sitzung mit {0} in diesem Spielstand.'
            playFpsSteady = 'ohne die Aufwärmphase (die ersten {0} s jeder Sitzung)'; playFpsMixed = 'ohne die Aufwärmphase, wo die Sitzung sie kennt; ältere aus allen Messwerten'
            playFpsAll = 'aus allen Messwerten (diese Sitzungen kennen die Aufwärmphase noch nicht)'; playFpsNone = 'Noch keine gemessene Sitzung.'
            causeGuard = 'Der Speicherwächter des Launchers hat die Sitzung beendet, weil Arbeitsspeicher oder Commit fast aufgebraucht waren. Vor dem nächsten Start andere Programme schließen, das Profil „Series S“ wählen (weniger Speicher) oder Windows die Auslagerungsdatei verwalten lassen.'
            causeStall = 'Der Einfrier-Wächter des Launchers hat die Sitzung beendet, weil Übergaben an den Grafiktreiber mehrmals hintereinander sehr lange gedauert haben. Den Grafiktreiber aktualisieren, „Raytracing“ ausschalten oder „Sicherer Modus“ einschalten.'
            causeGone = 'Das Programm der Laufzeit ist nicht (mehr) da. Wahrscheinlich hat ein Schutzprogramm es entfernt (in dessen Quarantäne nachsehen), oder der Fork ist noch nicht fertig gebaut: im Tab FORKS neu installieren oder bauen.'
            causeBlocked = 'Windows oder ein Schutzprogramm hat das Programm der Laufzeit nicht starten lassen. Im Schutzprogramm nachsehen, was es gemeldet hat, und dort eine Ausnahme für den Ordner des Forks anlegen, wenn du dem Fork vertraust.'
            causePolicy = 'Windows hat ein Skript des Forks nicht laufen lassen: Die Ausführungsrichtlinie von PowerShell verbietet es, wahrscheinlich durch eine Vorgabe dieses Rechners (Gruppenrichtlinie). In PowerShell zeigt „Get-ExecutionPolicy -List“, welche Richtlinie gilt; oder einen Fork wählen, der ohne Startskript läuft.'
            causeTools = 'Das Startskript dieses Forks wollte die Laufzeit erst bauen, und dafür fehlt ein Werkzeug (cargo von Rust oder die C++-Build-Tools). Den Fork im Tab FORKS bauen: Dort steht, was fehlt und wie es installiert wird.'
            causeAgility = 'Wahrscheinlich fehlt das neuere Direct3D 12 von Microsoft (Agility SDK: D3D12Core.dll in einem Ordner neben dem Programm der Laufzeit), oder es passt nicht zu ihr; die Laufzeit braucht Shader Model 6.6, das Windows 10 nicht mitbringt. Beim Fork im Tab FORKS steht, ob die Datei da ist; ist sie da, den Grafiktreiber aktualisieren.'
            causeCommit = 'Windows konnte der Laufzeit keinen Speicher mehr zusagen: Arbeitsspeicher und Auslagerungsdatei zusammen (Commit) waren aufgebraucht. Andere Programme schließen und Windows die Größe der Auslagerungsdatei verwalten lassen; das Profil „Series S“ braucht weniger Speicher.'
            causeMemory = 'Wahrscheinlich ist der Laufzeit der Speicher ausgegangen: der Grafikspeicher der Karte oder der Arbeitsspeicher. Andere Programme schließen, ein kleineres Profil wählen („Series S“ braucht am wenigsten) und „Raytracing“ ausschalten.'
            causeDevice = 'Wahrscheinlich hat der Grafiktreiber die Karte zurückgesetzt, oder sie hat nicht mehr geantwortet (device removed). Den Grafiktreiber aktualisieren, eine Übertaktung zurücknehmen und es mit „Sicherer Modus“ oder ohne „Raytracing“ versuchen. Auf Karten von NVIDIA: im Tab PC-CHECK den Shader-Heap auf 2048 MiB setzen.'
            causeGameFile = 'Der Laufzeit fehlt eine Datei des Spiels, oder im gewählten Ordner liegt nicht das ganze Spiel. Im Tab SPIELEN nachsehen, ob oben die ausführbare Datei des eigenen Spiels gewählt ist; „Spieldateien prüfen“ zeigt, welche Dateien fehlen.'
            causeVersion = 'Die ausführbare Datei des Spiels ist nicht die, die diese Laufzeit erwartet: wahrscheinlich eine andere Version, nachträglich verändert (etwa durch einen FPS-Patch) oder beschädigt. „Spieldateien prüfen“ zeigt, ob sie verändert ist; dann die unveränderte Datei zurückkopieren.'
            causeAccess = 'Windows hat den Zugriff auf eine Datei oder einen Ordner verweigert, wahrscheinlich auf den Daten- oder Cache-Ordner der Laufzeit. Nachsehen, ob ein Schutzprogramm den Ordner sperrt (etwa der überwachte Ordnerzugriff von Windows) und ob der Ordner des Spielstands schreibgeschützt ist.'
            causeCache = 'Möglicherweise liegt es am Shader- oder Pipeline-Cache der Laufzeit: Sie hat gemeldet, dass sie ihn nicht lesen oder nicht schreiben konnte. „Alles vorbereiten“ im Tab SPIELEN baut ihn neu auf.'
            causeFile = 'Die Laufzeit hat eine Datei oder einen Ordner nicht gefunden. Wahrscheinlich fehlt eine Datei des Spiels, oder sein Ordner wurde verschoben: „Spieldateien prüfen“ zeigt, was fehlt.'
            causeCrash = 'Die Laufzeit ist abgestürzt: ein Fehler in ihrem eigenen Programm oder im Spiel. „Sicherer Modus“ einschalten oder eine andere Version des Forks versuchen; „Logs packen“ im Tab VERLAUF sammelt, was das Projekt des Forks für eine Meldung braucht.'
        }
        en = @{
            hHistory = 'HISTORY'; hClear = 'Clear the history'
            historyNone = 'Nothing yet. This is where what you did with the launcher is kept: sessions with their time and frame rate, downloads and builds, checks, changes of fork and save.'
            hSessionSaid = '{0}: played {1}, {2:n1} fps on average of {3:n0} readings'; hSessionNone = '{0}: a session of {1}, the runtime said no frame rate'; hWithSave = 'save "{0}"'
            hStepDone = '{0}: done after {1}'; hStepFailed = '{0}: ended with error {1}'; hStepStopped = '{0}: cancelled'; hWithExit = 'ended with error {0}'
            hCheck_same = 'Game files verified: all {0:n0} files ({1:n1} GB) match'; hCheck_differs = 'Game files verified: {3} changed, {4} missing, {5} unreadable (of {0:n0} files)'
            hCheck_recorded = 'State of the game files written down: {0:n0} files ({1:n1} GB)'; hWithList = 'list of checksums "{0}"'
            hSessionUnseen = '{0}: started; the start line came back at once, {1} runs on. No time counted'; hWithNoCount = 'not added to the time played (more than {0} in one go)'
            hUse = 'Fork in use: {0}'; hPcApplied = 'The PC check''s recommendation applied: {0}'
            hSaveFix = 'Save put right: {0} ({1})'; hSaveExport = 'Save exported: {0} → {1}'; hSaveImport = 'Save imported: {0} → {1}'; hSaveBack = 'Folder of the save brought back: {0} (copy of {1})'
            hSaveUse = 'Save chosen: {0}'; hSaveOwn = 'Save chosen: the fork''s active one'; hSaveNew = 'New save: {0}'
            hSaveCopy = 'Save copied: {0} → {1}'; hSaveRename = 'Save renamed: {0} → {1}'; hSaveDelete = 'Save deleted (moved aside): {0}'; hSaveTake = 'Save taken over: {0} → {1}'
            askClearTitle = 'Clear the history?'; askClear = 'Every entry of the history is removed. The forks'' readings and times played stay.'; askClearYes = 'Clear'
            hWithGuard = 'ended by the memory guard'; hWithStall = 'ended by the freeze watch'
            hSaveRestore = 'Backup of the saves brought back: {0} ({1:n0} files)'; hProgramTaken = 'Program of {0} taken as the new state'
            hPack = 'Pack the logs'; hPacking = 'Packing the logs …'
            hPackTip = 'Writes VIctory-logs-<time>.zip to {0}: the lines of the steps the launcher ran, the history, the newest logs of the runtime of the fork chosen (switch "Log the session") and a system.txt (Windows, processor, memory, graphics card and driver). In every file the path of the user''s folder, the user''s and the computer''s name and the game''s folder are replaced. No game files, saves or memory dumps go in. Nothing is sent.'
            packDone = 'Log package written: {0} ({1} files, {2} replacements).'; packFailed = 'The log package could not be written: {0} The part begun was removed.'
            packNoLog = 'There is no log of the runtime in the package. For one, turn on "Log the session", play once and pack again.'
            hPackDone = 'Log package written: {0} ({1} files, {2} replacements)'; hPackFailed = 'Log package not written: {0}'
            hPlayTime = 'PLAY TIME'; hPlayFps = 'AVERAGE FPS'; playFps = '{0:0.0} fps'
            playTimeNote = '{0:n0} session(s) with {1} in this save, last {2}'; playTimeEmpty = 'No session with {0} in this save yet.'
            playFpsSteady = 'without the warm-up (the first {0} s of each session)'; playFpsMixed = 'without the warm-up where a session kept it; older ones of all readings'
            playFpsAll = 'of all readings (these sessions predate the warm-up figure)'; playFpsNone = 'No measured session yet.'
            causeGuard = 'The launcher''s memory guard ended the session because memory or commit was almost used up. Before the next start, close other programs, choose the profile "Series S" (less memory) or let Windows manage the page file.'
            causeStall = 'The launcher''s freeze watch ended the session because submissions to the graphics driver took very long several times in a row. Update the graphics driver, turn off "Ray tracing" or turn on "Safe mode".'
            causeGone = 'The runtime''s program is not there (any more). Probably a virus scanner removed it (look into its quarantine), or the fork is not built yet: install or build it again on the FORKS tab.'
            causeBlocked = 'Windows or a virus scanner did not let the runtime''s program start. Look at what the scanner reported and, if you trust the fork, make an exception there for the fork''s folder.'
            causePolicy = 'Windows did not let one of the fork''s scripts run: PowerShell''s execution policy forbids it, probably by a rule of this computer (group policy). In PowerShell, "Get-ExecutionPolicy -List" shows which policy applies; or choose a fork that runs without a start script.'
            causeTools = 'This fork''s start script wanted to build the runtime first, and a tool for that is missing (Rust''s cargo or the C++ build tools). Build the fork on the FORKS tab: it says there what is missing and how it is installed.'
            causeAgility = 'Probably Microsoft''s newer Direct3D 12 is missing (Agility SDK: D3D12Core.dll in a folder beside the runtime''s program), or it does not fit the runtime, which needs shader model 6.6, and Windows 10 does not have that by itself. The fork on the FORKS tab says whether the file is there; if it is, update the graphics driver.'
            causeCommit = 'Windows could not promise the runtime any more memory: memory and page file together (commit) were used up. Close other programs and let Windows manage the size of the page file; the profile "Series S" needs less memory.'
            causeMemory = 'Probably the runtime ran out of memory: the graphics card''s or the computer''s. Close other programs, choose a smaller profile ("Series S" needs least) and turn off "Ray tracing".'
            causeDevice = 'Probably the graphics driver reset the card, or the card stopped answering (device removed). Update the graphics driver, take back any overclocking and try "Safe mode" or no "Ray tracing". On cards of NVIDIA: set the shader heap to 2048 MiB on the PC CHECK tab.'
            causeGameFile = 'A file of the game is missing for the runtime, or the folder chosen does not hold the whole game. Look on the PLAY tab whether the executable of your own game is chosen at the top; "Verify game files" shows which files are missing.'
            causeVersion = 'The game''s executable is not the one this runtime expects: probably another version, changed afterwards (by an FPS patch, say) or damaged. "Verify game files" shows whether it is changed; then copy the unchanged file back.'
            causeAccess = 'Windows denied access to a file or a folder, probably the runtime''s data or cache folder. Look whether a virus scanner locks the folder (Windows'' controlled folder access, for one) and whether the save''s folder is read-only.'
            causeCache = 'Possibly it is the runtime''s shader or pipeline cache: it said that it could not read or could not write it. "Prepare everything" on the PLAY tab builds it anew.'
            causeFile = 'The runtime did not find a file or a folder. Probably a file of the game is missing, or its folder was moved: "Verify game files" shows what is missing.'
            causeCrash = 'The runtime crashed: a fault in its own program or in the game. Turn on "Safe mode" or try another version of the fork; "Pack the logs" on the HISTORY tab gathers what the fork''s project needs for a report.'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}
$historyColour = @{ session = '#fd8ab4'; step = '#ffb27a'; check = '#7ef0b0'; fork = '#8aecff'; save = '#e2cce8'; pc = '#ffd166' }

# ---- What the first tab says of playing: the time and the frame rate in the save chosen ----
# Of the sessions the history holds (each kept with its fork's name, the first value, and the
# save it played, the fifth: launcher.ps1, Complete-Session), those of the fork `$fork` in the
# save `$save` ('' is the fork's own): their time played, counted as Get-TitlePlayed counts it
# (only a time that can be one session's), how many there are and when the last one was; and
# their mean frame rate. Of each session that is the mean without its warm-up where its entry
# keeps it (the twenty-first value, Get-SteadyMean; weighed by the readings after the warm-up,
# the fifteenth), else the mean of all its readings (the third, weighed by their number, the
# fourth). `steady`: every one of them without the warm-up; `mixed`: some. Read with care: a
# file written by hand may hold anything in those places.
function Get-PlayFigures($fork, $save) {
    $f = @{ seconds = 0; sessions = 0; last = ''; fps = $null; steady = $false; mixed = $false }
    $number = { param($value, $most) $one = 0.0; if ("$value" -and [double]::TryParse("$value", [Globalization.NumberStyles]::Float, $inv, [ref]$one) -and $one -ge 0 -and $one -le $most) { $one } }
    $sum = 0.0; $weight = 0.0; $calm = 0; $plain = 0
    foreach ($h in $script:history) {
        $v = @($h.values)
        if ($h.key -ne 'hSession' -or $v.Count -lt 5 -or "$($v[0])" -ne "$fork" -or "$($v[4])" -ne "$save") { continue }
        $f.sessions++
        if ("$($h.at)" -gt $f.last) { $f.last = "$($h.at)" }
        if (Test-SessionTime $v[1]) { $f.seconds += [int][double]::Parse("$($v[1])", [Globalization.NumberStyles]::Float, $inv) }
        $mean = if ($v.Count -ge 21) { & $number $v[20] 10000 } else { $null }
        $count = if ($v.Count -ge 15) { & $number $v[14] 1e9 } else { $null }
        if ($null -ne $mean -and $count -gt 0) { $sum += $mean * $count; $weight += $count; $calm++; continue }
        $mean = & $number $v[2] 10000; $count = & $number $v[3] 1e9
        if ($null -ne $mean -and $count -gt 0) { $sum += $mean * $count; $weight += $count; $plain++ }
    }
    if ($weight -gt 0) { $f.fps = [math]::Round($sum / $weight, 1); $f.steady = -not $plain; $f.mixed = [bool]($calm -and $plain) }
    $f
}
# The two figures on the first tab's part "Play", of the fork chosen and the save chosen.
function Show-PlayStats {
    if (-not $ui.PlayTime) { return }
    $fork = if ($script:fork -and "$($script:fork.name)") { "$($script:fork.name)" } else { 'victory' }
    $f = Get-PlayFigures $fork "$($config.save)"
    if ($f.sessions) {
        $ui.PlayTime.Text = Format-Time $f.seconds
        $when = try { [datetime]::ParseExact($f.last, 'yyyy-MM-dd HH:mm:ss', $inv).ToString((T 'date')) } catch { $f.last }
        $ui.PlayTimeNote.Text = T 'playTimeNote' @($f.sessions, $fork, $when)
    } else { $ui.PlayTime.Text = '–'; $ui.PlayTimeNote.Text = T 'playTimeEmpty' @($fork) }
    if ($null -ne $f.fps) { $ui.PlayFps.Text = T 'playFps' @($f.fps); $ui.PlayFpsNote.Text = T $(if ($f.steady) { 'playFpsSteady' } elseif ($f.mixed) { 'playFpsMixed' } else { 'playFpsAll' }) @($script:warmSeconds) }
    else { $ui.PlayFps.Text = '–'; $ui.PlayFpsNote.Text = T 'playFpsNone' }
}

# ---- Why a session ended ----
# A session that ends with an error is said with its code (launcher.ps1, Complete-Session). Often
# the last lines the runtime or the fork's start script wrote say more: the launcher keeps those
# (Step-Session; no more than `$script:tailMost`), and at the session's end looks in them for the
# wording below. The first row that fits is the cause: said in one line in the box, under the
# code, and kept with the session's entry as the row's key, so that it reads in the language
# shown now. It only says: nothing is repaired, cleared or fetched because of a line. An end that
# fits no row gets no cause, and the code and the lines stand as they always did.
# This is the one table of it. It stands here and not in launcher.ps1 because the History tab has
# to read an entry's cause again (Get-HistoryText) and take no key that is not one of these.
# A row: `key` (its sentences, in the tables above), and what makes it fit:
#   `by`       the session was ended here by that (Stop-Session's `$why`): no line is looked at;
#   `gone`     the program that was there at the start is not there at the end;
#   `pattern`  a regular expression, tried without regard to case on the last lines, which are put
#              together with a line end between them. Windows PowerShell breaks its own messages
#              into lines as wide as a console (120 signs where none is shown), so where a
#              pattern has words of a message of Windows', any white space may stand between
#              them (\s+); and a letter that is not plain ASCII may come out as other signs
#              (the stream is in the console's code page), so it is a dot;
#   `code`     a regular expression for the code the session ended with, as eight digits in sixteens.
# `clean`: the row also fits a session that ended with 0 before the runtime said any frame rate.
# Windows PowerShell's own errors and a start script's "return" end the start line with 0, and
# that is no session that went well. All other rows want a code that is not 0.
# The rows go from the particular to the general: of two that fit, the earlier one is said. The
# comment over a row says where its wording is from: the file in a runtime's sources (the same
# in the forks of this family that have it) and what writes it there, or Windows itself.
$script:causes = @(
    # Stop-Session 'guard' and 'stall' (launcher.ps1, Invoke-Guard and Invoke-Stall).
    @{ key = 'causeGuard'; by = 'guard' }
    @{ key = 'causeStall'; by = 'stall' }
    # The program's file, looked at as Confirm-Program does before a start (launcher-forks.ps1).
    @{ key = 'causeGone'; gone = $true; clean = $true }
    # Windows' own texts for a program it does not start: error 225 (a virus or unwanted software
    # in the file), 1260 (blocked by group policy) and 4551 (blocked by an Application Control
    # policy), in English and German, and the same as Rust's std::io::Error writes them ("os error").
    @{ key = 'causeBlocked'; clean = $true; pattern = 'contains\s+a\s+virus\s+or\s+potentially\s+unwanted\s+software|einen\s+Virus\s+oder\s+m.{1,3}glicherweise\s+unerw.{1,3}nschte\s+Software|blocked\s+by\s+group\s+policy|durch\s+eine\s+Gruppenrichtlinie\s+geblockt|Application\s+Control\s+policy\s+has\s+blocked|Anwendungssteuerungsrichtlinie\s+hat\s+diese\s+Datei\s+blockiert|\(os error (?:225|1260|4551)\)' }
    # Windows PowerShell's error for a script the execution policy does not let run (running
    # scripts is disabled; or the script is not signed), in English and German.
    @{ key = 'causePolicy'; clean = $true; pattern = 'running\s+scripts\s+is\s+disabled\s+on\s+this\s+system|Ausf.{1,3}hrung\s+von\s+Skripts\s+auf\s+diesem\s+System\s+deaktiviert|is\s+not\s+digitally\s+signed|ist\s+nicht\s+digital\s+signiert|about_Execution_Policies' }
    # scripts/play-foxhound.ps1 (Write-Host: "No <program>, and no cargo to build it with: install
    # Rust (README), then start this again."); Windows PowerShell's error for a command that is not
    # there, where the command is cargo, rustc or rustup; rustc's own "linker `link.exe` not found".
    @{ key = 'causeTools'; clean = $true; pattern = 'no\s+cargo\s+to\s+build\s+it\s+with|(?:The\s+term|Die\s+Benennung)\s+["'']?(?:cargo|rustc|rustup)(?:\.exe)?["'']?\s|linker\s+.link\.exe.\s+not\s+found' }
    # Windows PowerShell's error for a command that is not there, where the command is a file
    # named with its folder (the start line's own "& '<program>'"; a long path is broken at any
    # sign, so it is known by a \ in it, not by its ending); scripts/play.ps1 and
    # play-foxhound.ps1 (Write-Host: "No <program>. Build it first (README.md).").
    @{ key = 'causeGone'; clean = $true; pattern = '(?:The\s+term|Die\s+Benennung)\s+["''][^"'']*[\\/][^"'']*["'']\s+(?:is\s+not\s+recognized|wurde\s+nicht\s+als\s+Name)|\.exe\.\s+Build\s+it\s+first\s+\(README' }
    # crates/victory-gpu/src/host.rs (require_direct_heaps, println! and tracing::error!: "Error:
    # this PC's Direct3D 12 cannot run the translated shaders: they need Shader Model 6.6 ...";
    # tracing::error!: "host shader model below 6.6: no translated shader can run here ...");
    # apps/victory/src/play.rs (anyhow::bail!: "this PC's Direct3D 12 runs shader model 6.5, and
    # the game needs 6.6 ..."); what Direct3D 12 answers to a root signature of the translated
    # shaders under Windows 10 ("Unsupported bit-flag set (root signature flags c00)", as the same
    # file's comments quote it); and Windows' text and code for D3D12CreateDevice with a
    # D3D12Core.dll of another version than the program asks for (0x887E0003, apps/victory/src/main.rs).
    @{ key = 'causeAgility'; pattern = 'cannot\s+run\s+the\s+translated\s+shaders|host\s+shader\s+model\s+below\s+6\.6|and\s+the\s+game\s+needs\s+6\.6|Unsupported\s+bit-flag\s+set|0x887E0003|D3D12\s+SDK\s+version\s+configuration|D3D12-SDK-Versionskonfiguration' }
    # crates/victory-hle/src/modules/xmem.rs (commit_limit_message, through log_crash: "VIctory:
    # Windows commit limit reached while committing <n> bytes of <what>: <Windows' text> (os error
    # 1455)."); Windows' code of a program ended for it (STATUS_COMMITMENT_LIMIT).
    @{ key = 'causeCommit'; pattern = 'Windows\s+commit\s+limit\s+reached|\(os error 1455\)'; code = '^C000012D$' }
    # E_OUTOFMEMORY as the windows crate writes an error of Direct3D's ("<Windows' text>
    # (0x8007000E)", in crates/victory-gpu wherever an error is put into a line, as in
    # pipeline/host.rs "host pipeline refused"); Rust's own "memory allocation of <n> bytes
    # failed"; crates/victory-hle/src/modules/xmem.rs (tracing::warn!: "XMemAllocDefault: the host
    # heap is out of memory"); Windows' codes of a program ended for it (E_OUTOFMEMORY, STATUS_NO_MEMORY).
    @{ key = 'causeMemory'; pattern = '0x8007000E|E_OUTOFMEMORY|memory\s+allocation\s+of\s+\d+\s+bytes\s+failed|the\s+host\s+heap\s+is\s+out\s+of\s+memory'; code = '^(?:8007000E|C0000017)$' }
    # crates/victory-gpu/src/host.rs (fail: "host GPU device removed after a submission of <n>
    # lists ...; device removed: <Windows' text> (0x887A0006)", written by tracing::error! and,
    # through crates/victory-hle/src/modules/d3d12x.rs, as "VIctory: host GPU failure: ..."; and
    # "when the host device went: ..."). The codes are DXGI_ERROR_DEVICE_REMOVED (0x887A0005),
    # _HUNG (0x887A0006) and _RESET (0x887A0007); Windows' texts for them name
    # GetDeviceRemovedReason. d3d12x.rs ends the program with 0x887A0005 on such a failure.
    @{ key = 'causeDevice'; pattern = 'device\s+removed|the\s+host\s+device\s+went|0x887A000[567]|DXGI_ERROR_DEVICE_(?:REMOVED|HUNG|RESET)|GetDeviceRemovedReason'; code = '^887A000[567]$' }
    # apps/victory/src/run.rs (anyhow: "<path> does not exist: give the title's executable, or the
    # folder it is in"; "<path> is a folder with no executable in it: ..."; "<names> not in
    # <folder>, and neither the host nor VIctory provides them: the package is incomplete; copy
    # every file of the package next to the executable"; "the title's own DLLs are missing: ...").
    @{ key = 'causeGameFile'; pattern = 'does\s+not\s+exist:\s+give\s+the\s+title''s\s+executable|is\s+a\s+folder\s+with\s+no\s+executable\s+in\s+it|the\s+package\s+is\s+incomplete|the\s+title''s\s+own\s+DLLs\s+are\s+missing' }
    # scripts/play.ps1 and play-foxhound.ps1 (Write-Host: "No <the game's executable>.", a line of its own).
    @{ key = 'causeGameFile'; clean = $true; pattern = '(?m)^No\s.*\.exe\.\s*$' }
    # apps/victory/src/run.rs (changed_copy: "<path> is not the unchanged retail executable ...");
    # crates/victory-pe/src/lib.rs (the error "malformed image: ...").
    @{ key = 'causeVersion'; pattern = 'is\s+not\s+the\s+unchanged\s+retail\s+executable|malformed\s+image' }
    # Windows' error 5 as Rust's std::io::Error writes it ("Access is denied. (os error 5)",
    # "Zugriff verweigert. (os error 5)"; behind "creating <folder>" in apps/victory/src/play.rs and
    # crates/victory-loader/src/windows.rs), and as .NET writes it in a start script (the
    # UnauthorizedAccessException: "Access to the path '<path>' is denied.", "Der Zugriff auf den
    # Pfad "<path>" wurde verweigert.").
    @{ key = 'causeAccess'; pattern = '\(os error 5\)|Access\s+is\s+denied|Zugriff\s+verweigert|Access\s+to\s+the\s+path\s|Der\s+Zugriff\s+auf\s+den\s+Pfad\s|UnauthorizedAccess' }
    # crates/victory-gpu/src/shader_cache.rs (tracing::warn!: "no shader cache", with the error
    # behind it); crates/victory-gpu/src/pipeline/library.rs (tracing::info!: "host pipeline
    # library rejected; starting an empty one"; tracing::warn!: "host pipeline library not saved",
    # "host pipeline library not serialised").
    @{ key = 'causeCache'; pattern = 'no\s+shader\s+cache\s+error=|host\s+pipeline\s+library\s+(?:rejected|not\s+saved|not\s+serialised)' }
    # Windows' errors 2 and 3 (file not found, path not found) as Rust's std::io::Error writes
    # them, behind "reading <file>" in apps/victory/src/run.rs and wherever else a file is opened.
    @{ key = 'causeFile'; pattern = '\(os error [23]\)' }
    # What is said at every start under Windows 10 without the file, so it is looked at late:
    # scripts/play-nvidia.ps1 (Write-Host: "Windows 10: no D3D12\D3D12Core.dll (Agility SDK 1.616)
    # beside victory.exe. If the start fails at the graphics device, that is why.");
    # apps/victory/src/play.rs (println!: "Starting with Windows 10's own Direct3D 12: the game
    # may close at the start.").
    @{ key = 'causeAgility'; pattern = 'no\s+D3D12\\D3D12Core\.dll\s+\(Agility\s+SDK|Starting\s+with\s+Windows\s+10''s\s+own\s+Direct3D\s+12' }
    # (No row for "build          unknown (<hash>)" of apps/victory/src/run.rs: these runtimes
    # know no build by its hash, and write that line at every start.)
    # Rust's own line of a panic ("thread 'main' panicked at <file>:<line>:<column>:", with the
    # thread's number behind its name from Rust 1.91 on); crates/victory-loader/src/crash.rs
    # ("VIctory: panic on thread ...", "VIctory: unhandled exception 0xc0000005 at ...").
    @{ key = 'causeCrash'; pattern = 'thread\s+''[^'']*''(?:\s+\(\d+\))?\s+panicked\s+at|VIctory:\s+panic\s+on\s+thread|VIctory:\s+unhandled\s+exception' }
)
# The cause of a session's end: the first row of the table that fits, or nothing. `$lines`: the
# last lines it wrote; `$code`: what it ended with by itself ('' where it was ended here, or the
# window closed on it); `$stoppedBy`: by what it was ended here; `$played`: whether the runtime
# said a frame rate; `$gone`: whether its program, there at the start, is not there now.
# A session that ended with 0 after it was played, or that the owner ended, has no cause.
function Get-SessionCause($lines, $code, $stoppedBy, $played = $true, $gone = $false) {
    $n = 0L
    $ended = "$code" -ne '' -and [long]::TryParse("$code", [ref]$n)
    $failed = $ended -and $n -ne 0
    $unplayed = $ended -and $n -eq 0 -and -not $played
    $hex = if ($failed) { ($n -band 4294967295L).ToString('X8') } else { '' }
    # (A line of advice a runtime writes at its start says what could happen, not what did: not
    # looked at. Palmline's locales\en.json, "advisor.nv_heap_warn": "[advisor] NVIDIA shader heap
    # is at default 512 MiB (can cause 0x887A0005 Device Lost crashes).", at every start on such a
    # PC, would otherwise read as a device removed.)
    $text = if ($failed -or $unplayed) { @($lines | ForEach-Object { "$_" } | Where-Object { $_ -notmatch '^\s*\[advisor\]' }) -join "`n" } else { '' }
    foreach ($row in $script:causes) {
        if ($row.by) { if ($row.by -eq "$stoppedBy") { return $row }; continue }
        if (-not $failed -and -not ($unplayed -and $row.clean)) { continue }
        if ($row.gone) { if ($gone -and -not $played) { return $row }; continue }
        if ($row.code -and $hex -match $row.code) { return $row }
        if ($row.pattern -and $text -and [regex]::IsMatch($text, $row.pattern, [Text.RegularExpressions.RegexOptions]'IgnoreCase, CultureInvariant')) { return $row }
    }
}

# One entry as text: what happened, and a second line where there is more to say. Of a session
# whose readings were kept, a line of its `figures` too: the median, the low end, the worst
# reading and how long the runtime took to its first (the ninth to twelfth value of its entry;
# an entry from before has eight, and reads as it always did). And of a session whose end had a
# known `cause`, its sentences: the key of it is the thirteenth value of its entry (the four
# before it are empty where no readings were kept), and the fifth of a session that said no
# frame rate. An entry from before has no such value, and a launcher from before does not read it.
# Behind the cause's place a session keeps seven values more, the fourteenth to the twentieth:
# its low figures without the warm-up and its peaks of memory (launcher.ps1, Get-SessionMore),
# said in two lines under the figures (`steady` and `peaks`: Get-FiguresMore). An entry with
# fewer values has none of that and says nothing of it.
# The same line says, of a download or a build that failed, what its last lines said of why
# (launcher-forks.ps1, `$script:faults`): the key of that is the third value of the step's entry,
# behind the two it always had.
function Get-HistoryText($h) {
    $v = @($h.values); $more = ''; $figures = ''; $why = ''; $fault = ''; $two = @{ steady = ''; peaks = '' }
    $text = switch ($h.key) {
        'hSession' {
            $said = @()
            if ($v.Count -ge 12) {
                # (Only where all four read as numbers: a file written by hand may say anything.)
                $n = @()
                foreach ($value in $v[8..11]) { $one = 0.0; if ([double]::TryParse("$value", [Globalization.NumberStyles]::Float, $inv, [ref]$one) -and $one -ge 0 -and $one -le 1e9) { $n += $one } }
                if ($n.Count -eq 4) { $figures = T 'figures' @($n[0], $n[1], $n[2], (Format-Time $n[3])) }
            }
            if ($h.set) { try { $said += Get-SummaryOf (ConvertTo-Table $h.set) } catch { } }
            if ("$($v[4])") { $said += T 'hWithSave' @("$($v[4])") }
            # (The code it ended with by itself, where that was not 0; an entry from before has none.)
            if ("$($v[5])" -and "$($v[5])" -ne '0') { $said += T 'hWithExit' @((Get-Exit $v[5]).text) }
            # (And by what it was ended here, where it was the memory guard.)
            if ("$($v[6])" -eq 'guard') { $said += T 'hWithGuard' } elseif ("$($v[6])" -eq 'stall') { $said += T 'hWithStall' }
            # (And that its time is in no total, where it is more than one session's can be.)
            $long = 0.0
            if ([double]::TryParse("$($v[1])", [Globalization.NumberStyles]::Float, $inv, [ref]$long) -and $long -gt $script:sessionMost) { $said += T 'hWithNoCount' @((Format-Time $script:sessionMost)) }
            $more = $said -join '  ·  '
            if ($v.Count -ge 13) { $why = "$($v[12])" }
            if ($v.Count -ge 20) { $two = Get-FiguresMore $v[13..19] }
            T 'hSessionSaid' @($v[0], (Format-Time $v[1]), [double]$v[2], [int]$v[3])
        }
        'hSessionNone' {
            if ($v.Count -ge 5) { $why = "$($v[4])" }
            if ("$($v[2])" -and "$($v[2])" -ne '0') { $more = T 'hWithExit' @((Get-Exit $v[2]).text) } elseif ("$($v[3])" -eq 'guard') { $more = T 'hWithGuard' } elseif ("$($v[3])" -eq 'stall') { $more = T 'hWithStall' }
            T 'hSessionNone' @($v[0], (Format-Time $v[1]))
        }
        'hStepDone' { T 'hStepDone' @($v[0], (Format-Time $v[1])) }
        # (When the backup that was brought back was made: kept as its manifest writes it, said as the language shown writes a time.)
        'hSaveRestore' { $when = try { [datetime]::ParseExact("$($v[0])", 'yyyy-MM-dd HH:mm:ss', $inv).ToString((T 'date')) } catch { "$($v[0])" }; T 'hSaveRestore' @($when, $v[1]) }
        # (Of a download or a build that failed for a known reason, the key of it is the third value: launcher-forks.ps1.)
        'hStepFailed' { $code = Get-Exit $v[1]; if ($code.means) { $more = $code.text }; if ($v.Count -ge 3) { $fault = "$($v[2])" }; T 'hStepFailed' @($v[0], $code.name) }
        # (Of a checkout that was updated, what was new: behind the project and the two commits stand
        # how many commits came, whether those are all of them (1) or what was fetched (0), and the
        # first of their subjects: launcher-forks.ps1, Complete-Checkout. No more than that file keeps
        # are read, each cut where it is long; an entry with the three values alone reads without.)
        'hForkUpdate' {
            $count = 0
            if ($v.Count -ge 6 -and [int]::TryParse("$($v[3])", [ref]$count) -and $count -gt 0) {
                $named = @($v[5..($v.Count - 1)] | ForEach-Object { Get-Short "$_".Trim() $script:newsWide } | Where-Object { $_ } | Select-Object -First $script:newsKept)
                if ($named.Count) { $more = (T $(if ("$($v[4])" -eq '1') { 'hNews' } else { 'hNewsCut' }) @($count, ($named -join '  ·  '))) + $(if ($count -gt $named.Count) { T 'hNewsMore' @($count - $named.Count) }) }
            }
            T 'hForkUpdate' @("$($v[0])", "$($v[1])", "$($v[2])")
        }
        { $_ -like 'hCheck_*' } { if ("$($v[2])") { $more = T 'hWithList' @("$($v[2])") }; T $h.key $v }
        default { if ($script:texts.de.ContainsKey("$($h.key)")) { T $h.key $v } else { "$($h.key) $($v -join ' ')" } }
    }
    # (Only a key of the table of causes is said: a file written by hand, or by a launcher that
    # knows more causes, may hold anything in that place.)
    $cause = if ($why -and @($script:causes | Where-Object { $_.key -ceq $why }).Count) { T $why }
        elseif ($fault -and @($script:faults | Where-Object { $_.key -ceq $fault }).Count) { T $fault } else { '' }
    @{ text = $text; more = $more; figures = $figures; steady = $two.steady; peaks = $two.peaks; cause = $cause }
}
function Show-History {
    if ($script:tab -ne 'history') { return }
    $panel = $ui.HList; $panel.Children.Clear()
    $ui.HClear.IsEnabled = $script:history.Count -gt 0
    # (A file of the history that could not be read and was moved aside: said here too.)
    if ($script:historyBrokenAt) { $note = New-Text (T 'historyBroken' @($script:historyBrokenAt)) 12 1 '#ffd166' -Wrap; $note.Margin = New-Edge 0 0 0 12; [void]$panel.Children.Add($note) }
    if (-not $script:history.Count) { [void]$panel.Children.Add((New-Text (T 'historyNone') 12.5 0.7 $null -Wrap)); return }
    $day = ''; $tip = Get-FiguresTip
    # (Newest first; the last 200 are shown.)
    for ($i = $script:history.Count - 1; $i -ge [math]::Max(0, $script:history.Count - 200); $i--) {
        $h = $script:history[$i]
        $when = try { [datetime]::ParseExact($h.at, 'yyyy-MM-dd HH:mm:ss', $inv) } catch { $null }
        $date = if ($when) { $when.ToString($(if ($config.language -eq 'de') { 'dddd, d. MMMM yyyy' } else { 'dddd, MMMM d, yyyy' }), $(if ($config.language -eq 'de') { [Globalization.CultureInfo]::GetCultureInfo('de-DE') } else { [Globalization.CultureInfo]::GetCultureInfo('en-US') })) } else { '' }
        if ($date -ne $day) {
            $day = $date
            $head = New-Text $date 11 0.6 $null -Bold; $head.Margin = New-Edge 0 $(if ($panel.Children.Count) { 12 } else { 0 }) 0 6
            [void]$panel.Children.Add($head)
        }
        $said = Get-HistoryText $h
        $row = New-Object Windows.Controls.Border
        $row.CornerRadius = 8; $row.Padding = New-Edge 12 7 12 8; $row.Margin = New-Edge 0 0 0 4; $row.Background = Get-Brush '#281a35'; $row.BorderBrush = Get-Brush '#3a2a44'; $row.BorderThickness = 1
        $g = New-Object Windows.Controls.Grid
        foreach ($w in 56, 20, 0) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = if ($w) { New-Object Windows.GridLength $w } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($c) }
        $time = New-Text $(if ($when) { $when.ToString('HH:mm') } else { '' }) 12 0.6; $time.VerticalAlignment = 'Top'; $time.Margin = New-Edge 0 1 0 0
        $dot = New-Object Windows.Shapes.Ellipse; $dot.Width = 9; $dot.Height = 9; $dot.Fill = Get-Brush $(if ($historyColour["$($h.kind)"]) { $historyColour["$($h.kind)"] } else { '#9a8aa2' }); $dot.VerticalAlignment = 'Top'; $dot.HorizontalAlignment = 'Left'; $dot.Margin = New-Edge 0 5 0 0
        $text = New-Object Windows.Controls.StackPanel
        [void]$text.Children.Add((New-Text $said.text 13 1 $null -Bold -Wrap))
        # (A session's figures: one line, and two more where it kept them. Whoever points at one reads how each is counted.)
        foreach ($line in $said.figures, $said.steady, $said.peaks) { if ($line) { $one = New-Text $line 11.5 0.95 '#ffb27a' -Wrap; $one.ToolTip = New-Tip $tip; [void]$text.Children.Add($one) } }
        if ($said.more) { [void]$text.Children.Add((New-Text $said.more 11.5 0.65 $null -Wrap)) }
        # (Why it ended, where its last lines said something known: in the colour of a note.)
        if ($said.cause) { $why = New-Text $said.cause 11.5 0.95 '#ffd166' -Wrap; $why.Margin = New-Edge 0 3 0 0; [void]$text.Children.Add($why) }
        Add-Cell $g 0 $time; Add-Cell $g 1 $dot; Add-Cell $g 2 $text
        $row.Child = $g
        [void]$panel.Children.Add($row)
    }
}
function Set-HistoryTexts {
    $ui.HHistory.Text = T 'hHistory'; $ui.HClear.Content = T 'hClear'
    Show-Pack
    Show-History
}
$ui.HClear.Add_Click({
    if (-not (Show-Ask (T 'askClearTitle') (T 'askClear') (T 'askClearYes') (T 'askNo'))) { return }
    $script:history.Clear()
    Save-History
    Show-History
    # (The time played of the title is read from these entries: launcher.ps1, Get-TitlePlayed.)
    Show-Game
})

# ---- The logs, packed for someone else to read ----
# The work, as it runs beside the window. `$job`: `zip` (the file to make), `files` (each `name`,
# as it is called in the zip, and `from`, the file it is read from), `hide` (what is replaced:
# `home`, `game`, `user`, `pc`), `system` (the lines system.txt begins with), `made` (when),
# `cap` (of one file, no more than its last so many bytes) and `block` (so many signs are read
# at a time). What it gives back: `zip`, `error` ('' if the zip is there), and of each file its
# `name`, its `bytes` as written, whether it was `cut`, the `counts` of what was replaced in it,
# and `failed` (why it is not, or not all, in the zip).
$script:packWork = {
    param($job)
    # What is replaced, as one pattern that goes through a text once: at each place the first of
    # these that fits is taken, the longer folder before the shorter, then the longer name before
    # the shorter. A folder fits however its parts are held together (\, the \\ and \\\\ of JSON,
    # or /) and not where its last part goes on (a home folder ...\Max does not hide ...\Maxine); a
    # name fits only where no letter or digit stands before or behind it. `hold`: no more signs
    # than that can be one replacement together with the sign behind it.
    function New-Hiding($hide) {
        # (A sign that is not plain ASCII may have been written in another code page than the one
        # it is read in: any one or two such signs stand for it.)
        $plain = { param($text) -join @("$text".ToCharArray() | ForEach-Object { if ([int]$_ -lt 128) { [regex]::Escape("$_") } else { '[^\x00-\x7F]{1,2}' } }) }
        $folders = @(); $names = @()
        foreach ($pair in @('home', '%USERPROFILE%'), @('game', '<game>')) {
            $parts = @("$($hide[$pair[0]])".Trim().TrimEnd('\', '/') -split '[\\/]+' | Where-Object { $_ })
            # (A drive alone is nobody's folder: a game in D:\ gives nothing to replace.)
            if ($parts.Count -lt 2) { continue }
            $folders += @{ key = $pair[0]; with = $pair[1]; long = ($parts -join '\').Length; most = 2 * ($parts -join '').Length + 4 * ($parts.Count - 1)
                pattern = (@($parts | ForEach-Object { & $plain $_ }) -join '(?:\\{1,4}|/)') + '(?![\p{L}\p{N}])' }
        }
        foreach ($pair in @('user', '<user>'), @('pc', '<pc>')) {
            $name = "$($hide[$pair[0]])".Trim()
            if (-not $name) { continue }
            $names += @{ key = $pair[0]; with = $pair[1]; long = $name.Length; most = 2 * $name.Length; pattern = '(?<![\p{L}\p{N}])' + (& $plain $name) + '(?![\p{L}\p{N}])' }
        }
        if ($folders.Count -eq 2 -and $folders[1].long -gt $folders[0].long) { $folders = @($folders[1], $folders[0]) }
        if ($names.Count -eq 2 -and $names[1].long -gt $names[0].long) { $names = @($names[1], $names[0]) }
        $rules = @($folders) + @($names)
        $hiding = @{ keys = @($rules | ForEach-Object { $_.key }); with = @{}; hold = 2; regex = $null }
        foreach ($rule in $rules) { $hiding.with[$rule.key] = $rule.with; $hiding.hold = [math]::Max($hiding.hold, $rule.most + 2) }
        if ($rules.Count) {
            $hiding.regex = New-Object Text.RegularExpressions.Regex ((@($rules | ForEach-Object { "(?<$($_.key)>$($_.pattern))" }) -join '|'), ([Text.RegularExpressions.RegexOptions]'IgnoreCase, CultureInvariant, Compiled'))
        }
        $hiding
    }
    # A piece of `$text` with the replacements made, counted by kind in `$counts`. The piece
    # begins at `$from` (what stands before it is only looked back at) and no replacement begins
    # at `$upTo` or behind it. What was made of it, and where in `$text` it ended.
    function Hide-Text($hiding, $text, $from, $upTo, $counts) {
        $made = New-Object Text.StringBuilder
        $at = $from
        if ($hiding.regex) {
            $found = $hiding.regex.Match($text, $from)
            while ($found.Success -and $found.Index -lt $upTo) {
                [void]$made.Append($text, $at, $found.Index - $at)
                foreach ($key in $hiding.keys) { if ($found.Groups[$key].Success) { [void]$made.Append($hiding.with[$key]); $counts[$key] = [int]$counts[$key] + 1; break } }
                $at = $found.Index + $found.Length
                $found = $found.NextMatch()
            }
        }
        $end = [math]::Max($at, [math]::Min($upTo, $text.Length))
        [void]$made.Append($text, $at, $end - $at)
        @{ text = $made.ToString(); end = $end }
    }
    # A text through the replacements, from `$reader` to `$writer`, a block at a time. No
    # replacement is cut in two where one block ends: of what is read, the end that could still
    # be the beginning of one is held back and looked at again with the next block, and one sign
    # stays before it to be looked back at. The bytes written.
    function Copy-Hidden($reader, $writer, $hiding, $counts, $block) {
        $buffer = New-Object char[] ([math]::Max(1, [int]$block))
        $text = ''; $from = 0; $bytes = [long]0
        for (;;) {
            $read = $reader.Read($buffer, 0, $buffer.Length)
            $last = $read -le 0
            if (-not $last) { $text += [string]::new($buffer, 0, $read) }
            $upTo = if ($last) { $text.Length } else { $text.Length - $hiding.hold }
            if ($upTo -gt $from) {
                $made = Hide-Text $hiding $text $from $upTo $counts
                $writer.Write($made.text); $bytes += [Text.Encoding]::UTF8.GetByteCount($made.text)
                $kept = [math]::Max(0, $made.end - 1)
                $text = $text.Substring($kept); $from = $made.end - $kept
            }
            if ($last) { break }
        }
        $writer.Flush()
        $bytes
    }
    # One file into the zip (its last `$cap` bytes, from the first whole line of them). It is
    # opened as a log that is still being written can be, and read as its mark says it is written
    # (UTF-8 where it has none).
    function Add-Hidden($zip, $name, $file, $hiding, $cap, $block) {
        $said = @{ name = "$name"; bytes = [long]0; cut = $false; counts = @{ home = 0; game = 0; user = 0; pc = 0 }; failed = '' }
        $from = [IO.File]::Open($file, 'Open', 'Read', 'ReadWrite')
        try {
            $mark = New-Object byte[] 2
            $two = $from.Read($mark, 0, 2) -eq 2; $from.Position = 0
            $wide = $two -and (($mark[0] -eq 0xFF -and $mark[1] -eq 0xFE) -or ($mark[0] -eq 0xFE -and $mark[1] -eq 0xFF))
            $code = if (-not $wide) { New-Object Text.UTF8Encoding $false } elseif ($mark[0] -eq 0xFF) { [Text.Encoding]::Unicode } else { [Text.Encoding]::BigEndianUnicode }
            $said.cut = $from.Length -gt $cap
            if ($said.cut) { $skip = $from.Length - $cap; if ($wide) { $skip -= $skip % 2 }; $from.Position = $skip }
            $reader = New-Object IO.StreamReader $from, $code, (-not $said.cut), 65536
            if ($said.cut) { [void]$reader.ReadLine() }
            $to = $zip.CreateEntry("$name", [IO.Compression.CompressionLevel]::Optimal).Open()
            try {
                $writer = New-Object IO.StreamWriter $to, (New-Object Text.UTF8Encoding $false), 65536
                $said.bytes = Copy-Hidden $reader $writer $hiding $said.counts $block
            } finally { $to.Dispose() }
        } finally { $from.Dispose() }
        $said
    }
    # A text made here (system.txt, MANIFEST.txt) into the zip, through the same replacements.
    function Add-HiddenText($zip, $name, $text, $hiding, $block) {
        $said = @{ name = "$name"; bytes = [long]0; cut = $false; counts = @{ home = 0; game = 0; user = 0; pc = 0 }; failed = '' }
        $to = $zip.CreateEntry("$name", [IO.Compression.CompressionLevel]::Optimal).Open()
        try {
            $writer = New-Object IO.StreamWriter $to, (New-Object Text.UTF8Encoding $false), 65536
            $said.bytes = Copy-Hidden (New-Object IO.StringReader "$text") $writer $hiding $said.counts $block
        } finally { $to.Dispose() }
        $said
    }
    # What the computer is, as far as it matters to whoever reads the logs: read from Windows,
    # and only this of it (no name of the computer or its user, no serial number, no address).
    function Get-SystemText($before) {
        $inv = [Globalization.CultureInfo]::InvariantCulture
        $lines = @($before)
        try {
            $os = Get-CimInstance Win32_OperatingSystem -Property Caption, Version, OSArchitecture, TotalVirtualMemorySize -ErrorAction Stop
            $lines += "Windows: $("$($os.Caption)".Replace('Microsoft ', '').Trim()), $($os.OSArchitecture), version $($os.Version)"
            $lines += [string]::Format($inv, 'Commit limit: {0:0.0} GB', [double]$os.TotalVirtualMemorySize / 1MB)
        } catch { $lines += "Windows: $([Environment]::OSVersion.VersionString)" }
        try { foreach ($cpu in @(Get-CimInstance Win32_Processor -Property Name, NumberOfCores, NumberOfLogicalProcessors -ErrorAction Stop)) { $lines += "Processor: $("$($cpu.Name)".Trim() -replace '\s+', ' '), $($cpu.NumberOfCores) cores, $($cpu.NumberOfLogicalProcessors) threads" } } catch { $lines += 'Processor: not read' }
        try { $lines += [string]::Format($inv, 'Memory: {0:0.0} GB', [double](Get-CimInstance Win32_ComputerSystem -Property TotalPhysicalMemory -ErrorAction Stop).TotalPhysicalMemory / 1GB) } catch { $lines += 'Memory: not read' }
        try { foreach ($card in @(Get-CimInstance Win32_VideoController -Property Name, DriverVersion -ErrorAction Stop)) { $lines += "Graphics card: $($card.Name), driver $($card.DriverVersion)" } } catch { $lines += 'Graphics card: not read' }
        ($lines -join "`r`n") + "`r`n"
    }
    $partial = "$($job.zip).partial"
    $result = @{ zip = "$($job.zip)"; error = ''; files = @() }
    try {
        Add-Type -AssemblyName System.IO.Compression
        $hiding = New-Hiding $job.hide
        $file = [IO.File]::Open($partial, 'Create', 'ReadWrite', 'None')
        try {
            $zip = New-Object IO.Compression.ZipArchive $file, ([IO.Compression.ZipArchiveMode]::Create), $true
            try {
                foreach ($f in @($job.files)) {
                    # (A log that cannot be read is said so in the list; the others still go in.)
                    try { $result.files += Add-Hidden $zip $f.name $f.from $hiding $job.cap $job.block }
                    catch {
                        $why = $_.Exception; if ($why.InnerException) { $why = $why.InnerException }
                        $result.files += @{ name = "$($f.name)"; bytes = [long]0; cut = $false; counts = @{ home = 0; game = 0; user = 0; pc = 0 }; failed = "$($why.Message)".Trim() }
                    }
                }
                $result.files += Add-HiddenText $zip 'system.txt' (Get-SystemText $job.system) $hiding $job.block
                $names = @{ home = 'the user''s folder -> %USERPROFILE%'; game = 'the game''s folder -> <game>'; user = 'the user''s name -> <user>'; pc = 'the computer''s name -> <pc>' }
                $list = @("$($job.name) log package", "Made: $($job.made)",
                    "Replaced in every file, without regard to case: $(@($hiding.keys | ForEach-Object { $names[$_] }) -join '; ') (a name only where it stands as a word of its own).",
                    'Not in it: files of the game, saves, memory dumps.', '',
                    ('{0,-44} {1,13} {2,7} {3,6} {4,6} {5,6}  {6}' -f 'file', 'bytes', 'folder', 'game', 'user', 'pc', 'note'))
                foreach ($f in $result.files) {
                    $note = @($(if ($f.cut) { "only its last $([int]($job.cap / 1MB)) MB" }), $(if ($f.failed) { "not read whole: $($f.failed)" })) | Where-Object { $_ }
                    $list += '{0,-44} {1,13} {2,7} {3,6} {4,6} {5,6}  {6}' -f $f.name, $f.bytes, $f.counts.home, $f.counts.game, $f.counts.user, $f.counts.pc, ($note -join '; ')
                }
                $list += '', 'MANIFEST.txt (this list) went through the same replacements and is not counted here.'
                $result.files += Add-HiddenText $zip 'MANIFEST.txt' (($list -join "`r`n") + "`r`n") $hiding $job.block
            } finally { $zip.Dispose() }
        } finally { $file.Dispose() }
        if ([IO.File]::Exists($job.zip)) { [IO.File]::Delete($job.zip) }
        [IO.File]::Move($partial, $job.zip)
    } catch {
        $why = $_.Exception; if ($why.InnerException) { $why = $why.InnerException }
        $result.error = "$($why.Message)".Trim()
        try { if ([IO.File]::Exists($partial)) { [IO.File]::Delete($partial) } } catch { }
    }
    $result
}
$script:pack = $null
# Where the zip goes: the desktop; the folder of what the launcher keeps where there is none, or
# where another settings file than launcher.json is in use (a trial leaves the desktop alone).
function Get-PackPlace {
    $desk = [Environment]::GetFolderPath('Desktop')
    if ($ConfigFile -or -not $desk -or -not (Test-Path -LiteralPath $desk -PathType Container)) { Split-Path $historyFile } else { $desk }
}
# What goes into the package now: where it is written, the files that are there, what is replaced.
function Get-PackJob {
    $to = Get-PackPlace
    $now = Get-Date
    $files = @()
    $take = { param($name, $file) if ((Test-Path -LiteralPath $file -PathType Leaf) -and (Get-Item -LiteralPath $file).Length -gt 0) { @{ name = $name; from = "$file" } } }
    # The launcher's own: what its steps said, and what was done.
    foreach ($f in @(Get-ChildItem -LiteralPath $state -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^launcher-[A-Za-z]+\.out(\.err)?$' } | Sort-Object Name)) { $files += & $take "launcher/$($f.Name)" $f.FullName }
    $files += & $take 'launcher/history.json' $historyFile
    # The runtime's: the session that runs or ran last, the newest logs kept of the fork chosen
    # (named as Complete-Session names them), and the logs that fork wrote beside its own data.
    $logs = Join-Path $state 'logs'
    foreach ($name in 'session.out', 'session.out.err') { $files += & $take "runtime/$name" (Join-Path $logs $name) }
    $named = "$(if ($script:fork.name) { $script:fork.name } else { 'victory' })" -replace '[^A-Za-z0-9_.-]+', '-'
    if (Test-Path -LiteralPath $logs) {
        foreach ($f in @(Get-ChildItem -LiteralPath $logs -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match ('^' + [regex]::Escape($named) + '-\d{8}-\d{4}\.log$') } | Sort-Object LastWriteTime -Descending | Select-Object -First 3)) { $files += & $take "runtime/$($f.Name)" $f.FullName }
    }
    # (The newest logs a program without a console wrote beside itself: Palmline's
    # logs\palmline-<date>-<time>.log, Read-OwnLog in launcher.ps1.)
    if ($script:windowed -and "$($script:victory)") {
        $own = Join-Path (Split-Path "$($script:victory)") 'logs'
        foreach ($f in @(Get-ChildItem -LiteralPath $own -File -Filter "$($script:procName)-*.log" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 3)) { $files += & $take "runtime/own/$($f.Name)" $f.FullName }
    }
    $data = Get-ForkData
    if ($data -and (Test-Path -LiteralPath $data -PathType Container)) {
        $near = @(Get-ChildItem -LiteralPath $data -File -Filter '*.log' -ErrorAction SilentlyContinue) + @(Get-ChildItem -LiteralPath $data -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'saves' } | ForEach-Object { Get-ChildItem -LiteralPath $_.FullName -File -Filter '*.log' -ErrorAction SilentlyContinue })
        foreach ($f in @($near | Where-Object { $_.Extension -eq '.log' } | Sort-Object LastWriteTime -Descending | Select-Object -First 3)) { $files += & $take ('runtime/data/' + $f.FullName.Substring($data.TrimEnd('\').Length + 1).Replace('\', '/')) $f.FullName }
    }
    # What system.txt begins with: the launcher, and the fork with what is chosen (said in English, as the rest of that file).
    # (The Palmline Launcher names itself, its package's version and its zip by Palmline: Palmline-logs-<time>.zip.)
    $name = if ($script:edition) { 'Palmline Launcher' } else { 'VIctory Launcher' }
    $system = @("$name $launcherVersion", "Made: $($now.ToString('yyyy-MM-dd HH:mm:ss', $inv))")
    if ($script:edition) { $system += "Package: $(if ($script:package -and $script:package.version) { $script:package.version } else { 'unknown' })" }
    if ($script:victory) {
        $system += "Fork: $(if ($script:fork.name) { $script:fork.name } else { Split-Path $script:root -Leaf }) ($(Split-Path $script:victory -Leaf) of $((Get-Item -LiteralPath $script:victory).LastWriteTime.ToString('yyyy-MM-dd HH:mm', $inv)), translator $($script:version))"
        $system += "Started through: $(if ($script:starter -eq 'direct') { "$($script:procName).exe $($script:verb)".Trim() } else { "scripts\$($script:starter).ps1" })"
        $shown = $config.language
        try { $config.language = 'en'; $system += "Settings: $(Get-Summary)" } catch { } finally { $config.language = $shown }
    }
    @{ zip = (Join-Path $to "$(if ($script:edition) { 'Palmline' } else { 'VIctory' })-logs-$($now.ToString('yyyyMMdd-HHmmss', $inv)).zip"); files = @($files | Where-Object { $_ }); cap = 200MB; block = 1MB; name = $name
        hide = @{ home = "$env:USERPROFILE"; game = (Get-Game); user = "$env:USERNAME"; pc = "$env:COMPUTERNAME" }; system = $system; made = $now.ToString('yyyy-MM-dd HH:mm:ss', $inv) }
}
# The button is pressed: the work is begun beside the window.
function Start-Pack {
    if ($script:pack) { return }
    try {
        $job = Get-PackJob
        $shell = [powershell]::Create()
        [void]$shell.AddScript($script:packWork.ToString()).AddArgument($job)
        $script:pack = @{ shell = $shell; handle = $shell.BeginInvoke(); zip = "$($job.zip)" }
    } catch { $script:pack = $null; Say (T 'packFailed' @($_.Exception.Message)); Add-History 'launcher' 'hPackFailed' @($_.Exception.Message) }
    Show-Pack
}
# (The window closes while the logs are packed: the work is stopped, and its part removed.)
function Stop-Pack {
    $p = $script:pack
    if (-not $p) { return }
    $script:pack = $null
    try { $p.shell.Stop() } catch { }
    try { $p.shell.Dispose() } catch { }
    try { if ([IO.File]::Exists("$($p.zip).partial")) { [IO.File]::Delete("$($p.zip).partial") } } catch { }
}
# (Each look of the window's timer.) The work is over: what came of it is said, in the lines and
# as an entry here.
function Step-Pack {
    $p = $script:pack
    if (-not $p -or -not $p.handle.IsCompleted) { return }
    $script:pack = $null
    $made = @{}; $why = ''
    try {
        $made = ConvertTo-Table (@($p.shell.EndInvoke($p.handle)) | Select-Object -Last 1)
        if (-not $made.zip -and $p.shell.Streams.Error.Count) { $why = "$($p.shell.Streams.Error[0])" }
    } catch { $why = $_.Exception.Message } finally { $p.shell.Dispose() }
    if ($made.error) { $why = "$($made.error)" }
    if ($made.zip -and -not $why) {
        $files = @($made.files | ForEach-Object { ConvertTo-Table $_ })
        $replaced = 0
        foreach ($f in $files) { foreach ($n in @((ConvertTo-Table $f.counts).Values)) { $replaced += [int]$n } }
        Say (T 'packDone' @("$($made.zip)", $files.Count, $replaced))
        if (-not @($files | Where-Object { "$($_.name)" -like 'runtime/*' }).Count) { Say (T 'packNoLog') }
        Add-History 'launcher' 'hPackDone' @("$($made.zip)", $files.Count, $replaced)
    } else {
        if (-not $why) { $why = '?' }
        Say (T 'packFailed' @($why)); Add-History 'launcher' 'hPackFailed' @($why)
    }
    Show-Pack
}
function Show-Pack {
    $ui.HPack.Content = T $(if ($script:pack) { 'hPacking' } else { 'hPack' }); $ui.HPack.IsEnabled = -not $script:pack
    $ui.HPack.ToolTip = T 'hPackTip' @((Get-PackPlace))
}
$ui.HPack.Add_Click({ Start-Pack })
