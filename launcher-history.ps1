# The launcher's tab of what was done, newest first. Read into launcher.ps1 (it uses that file's
# window, texts and question; it is not run by itself).
#
# What is kept (launcher.ps1, Add-History; %LOCALAPPDATA%\VIctory-Launcher\history.json, the last
# 400): every session with its fork, its time, its frame rate (the mean, and behind what an entry
# always held the median, the low end, the worst reading and the seconds to the first reading),
# the settings it ran with and the code it ended with by itself (and, behind all of these, what
# its last lines said of why, where they said something known: "Why a session ended", below;
# and behind that its low figures without the warm-up and its peaks of memory; and behind those
# what its summary says beyond them: its slow moments, its frames over 100 ms, the ERROR lines and
# warnings of its log and its build: "A session's summary", below);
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
# And every IP address (IPv4 and IPv6; a port behind one stays) becomes <ip>: a log of online play
# can hold other players' addresses, and no player's address is to reach anyone. Kept as they are:
# this PC itself (127.x.x.x, ::1), the address of none (0.0.0.0, ::) and the session hub's own net
# fd50:6c6d::/32, whose addresses stand for seats and are no one's.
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
            hPackTip = 'Schreibt VIctory-logs-<Zeit>.zip nach {0}: die Zeilen der Schritte des Launchers, den Verlauf, die neuesten Protokolle der Laufzeit des gewählten Forks (Schalter „Sitzung protokollieren“) und eine system.txt (Windows, Prozessor, Arbeitsspeicher, Grafikkarte und Treiber). In jeder Datei werden der Pfad des Benutzerordners, der Benutzer- und der Rechnername, der Spielordner und IP-Adressen ersetzt. Spieldateien, Spielstände und Speicherabbilder kommen nicht hinein. Es wird nichts gesendet.'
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
            causeIntelRt = 'Auf dieser Intel-Karte hat die Laufzeit mit Raytracing eine Befehlsliste der Karte verloren, gleich in den ersten Bildern mit Raytracing-Licht; auf Arc-A-Karten (etwa der A770) enden so die meisten Läufe mit Raytracing. Unter Einstellungen den Schalter „Raytracing“ ausschalten und neu starten; das Spiel nimmt dann das Ersatzlicht.'
            causeArcNoUpload = 'Auf einer Intel-Arc-Karte ohne GPU_UPLOAD-Heaps (Resizable BAR ist aus, oder Windows ist älter als 11 24H2) hat die Laufzeit eine Befehlsliste der Karte verloren; so enden die meisten Läufe auf solchen PCs. Im Setup des Mainboards (UEFI) „Resizable BAR“ (ReBAR) und „Above 4G Decoding“ einschalten und Windows aktualisieren. Der Tab PC-CHECK zeigt, ob Resizable BAR an ist.'
            causeAppControl = 'Die Anwendungssteuerung von Windows (die intelligente App-Steuerung oder eine Richtlinie von App Control for Business) hat das Programm der Laufzeit blockiert. Die intelligente App-Steuerung lässt Programme ohne Signatur nicht starten und kennt keine Ausnahmen: Sie lässt sich in „Windows-Sicherheit“ unter „App- und Browsersteuerung“, „Einstellungen für intelligente App-Steuerung“ ausschalten, wenn du dem Fork vertraust. Auf einem PC, den eine Organisation verwaltet, legt deren Administrator die Richtlinie fest.'
            causePolicy = 'Windows hat ein Skript des Forks nicht laufen lassen: Die Ausführungsrichtlinie von PowerShell verbietet es, wahrscheinlich durch eine Vorgabe dieses Rechners (Gruppenrichtlinie). In PowerShell zeigt „Get-ExecutionPolicy -List“, welche Richtlinie gilt; oder einen Fork wählen, der ohne Startskript läuft.'
            causeTools = 'Das Startskript dieses Forks wollte die Laufzeit erst bauen, und dafür fehlt ein Werkzeug (cargo von Rust oder die C++-Build-Tools). Den Fork im Tab FORKS bauen: Dort steht, was fehlt und wie es installiert wird.'
            causeAgility = 'Wahrscheinlich fehlt das neuere Direct3D 12 von Microsoft (Agility SDK: D3D12Core.dll in einem Ordner neben dem Programm der Laufzeit), oder es passt nicht zu ihr; die Laufzeit braucht Shader Model 6.6, das Windows 10 nicht mitbringt. Beim Fork im Tab FORKS steht, ob die Datei da ist; ist sie da, den Grafiktreiber aktualisieren.'
            causeCommit = 'Windows konnte der Laufzeit keinen Speicher mehr zusagen: Arbeitsspeicher und Auslagerungsdatei zusammen (Commit) waren aufgebraucht. Andere Programme schließen und Windows die Größe der Auslagerungsdatei verwalten lassen; das Profil „Series S“ braucht weniger Speicher.'
            causeMemory = 'Wahrscheinlich ist der Laufzeit der Speicher ausgegangen: der Grafikspeicher der Karte oder der Arbeitsspeicher. Andere Programme schließen, ein kleineres Profil wählen („Series S“ braucht am wenigsten) und „Raytracing“ ausschalten.'
            causeDevice = 'Wahrscheinlich hat der Grafiktreiber die Karte zurückgesetzt, oder sie hat nicht mehr geantwortet (device removed). Den Grafiktreiber aktualisieren, eine Übertaktung zurücknehmen und es mit „Sicherer Modus“ oder ohne „Raytracing“ versuchen.'
            causeTdr = 'Windows hat die Grafikkarte zurückgesetzt, weil ein Bild länger gebraucht hat als das Zeitlimit des Treibers (TDR, ohne Einstellung 2 Sekunden). Mehr Zeit gibt „Zeitlimit auf 10 s anheben …“ in der Zusammenfassung dieser Sitzung oder im Tab PC-CHECK; das gilt nach einem Neustart von Windows. Sonst hilft, was bei „device removed“ hilft: Grafiktreiber aktualisieren, Übertaktung zurücknehmen, „Sicherer Modus“.'
            causeDll = 'Windows konnte die Laufzeit nicht laden: Eine DLL fehlt, passt nicht oder ließ sich nicht starten. Meist fehlen Dateien neben dem Programm (den Fork im Tab FORKS neu installieren oder bauen) oder die Microsoft Visual C++ Runtime (x64); auch ein Schutzprogramm kann eine DLL entfernt haben.'
            causeWindowsOld = 'Dieses Windows ist älter als Windows 11 24H2 (Build 26100). Die Laufzeit braucht 24H2 oder neuer, wegen DirectStorage und der Grafikfunktionen von Direct3D 12. Aktualisieren über Einstellungen › Windows Update oder mit dem Installationsassistenten für Windows 11.'
            causeCpu = 'Dem Prozessor fehlt AVX2, das die Laufzeit voraussetzt (oder er kennt einen ihrer Befehle nicht, 0xC000001D). Der Tab PC-CHECK zeigt, ob er AVX2 hat; ohne AVX2 läuft das Spiel nicht.'
            causeNotStarted = 'Das Spiel wurde nicht gestartet: Die Startzeile lief, aber kein Programm wurde ausgeführt. Darunter steht die erste Fehlermeldung des Starts. Meist verhindert eine Regel des PCs den Start (AppLocker, ein Virenschutz, eine eingeschränkte PowerShell), oder das Programm der Laufzeit fehlt.'
            causeLanguage = 'PowerShell ist auf diesem PC eingeschränkt (Constrained Language Mode, durch AppLocker oder Windows Defender Application Control): Das Startskript des Forks durfte Teile von .NET nicht benutzen. Den Fork ohne sein Startskript starten (Tab FORKS) oder den fragen, der den PC verwaltet.'
            hStartFailed = '{0}: Das Spiel wurde nicht gestartet'; hSafeRuntime = 'sicherer Modus durch die Laufzeit, Grund: {0}'
            hCrash = '{0}: Das Spiel ist abgestürzt: {1}'
            causeFilesDamaged = 'Eine Datei des Spiels ist wahrscheinlich beschädigt: Die Laufzeit hat beim Laden gemeldet, dass die Dateien des Spiels beschädigt sein können, und nennt in ihrer Zeile die Datei. Der Launcher prüft die Spieldateien dann gleich und nennt die beschädigten; „Spieldateien prüfen“ im Tab SPIELEN prüft auch alle ganz. Was hilft: genau diese Dateien noch einmal vom Original kopieren oder entpacken, oder im Store „Überprüfen“ wählen.'
            causeMount = 'Die Spieldateien passen nicht zur ausführbaren Datei des Spiels: Das Spiel konnte seine Pakete (die .rpf-Dateien) nicht einbinden. Meist stammen sie von einer anderen Version, fehlen, sind beschädigt oder umbenannt, oder die .exe liegt nicht im selben Ordner wie die .rpf-Dateien. „Spieldateien prüfen“ im Tab SPIELEN zeigt, welche Dateien abweichen; die Spieldateien dann über den Store prüfen oder neu herunterladen, sodass alle zur selben Version gehören wie die .exe.'
            causeRpfDamaged = 'Eine Datei des Spiels ist wahrscheinlich beschädigt: Die Laufzeit nennt eine .rpf-Datei, die kleiner ist als erwartet oder an ihrer erwarteten Größe Nullen enthält, wie nach einem abgebrochenen Kopieren oder Entpacken. Der Launcher prüft die Spieldateien dann gleich und nennt die beschädigten; was hilft: genau diese Dateien noch einmal vom Original kopieren oder entpacken, oder im Store „Überprüfen“ wählen.'
            causeNoDevice = 'Die Grafikkarte oder ihr Treiber konnte der Laufzeit kein Direct3D-12-Gerät geben, und sie hat ohne Karte zum Zeichnen aufgehört (Exit 78). Den Grafiktreiber aktualisieren; im Tab PC-CHECK nachsehen, welche Karte gewählt ist (auf Laptops die starke, nicht die eingebaute); und ob D3D12\D3D12Core.dll neben dem Programm die des Pakets ist. Was die Karte abgelehnt hat, steht in der Zeile der Laufzeit.'
            causeGpuUnsupported = 'Der Grafikkarte fehlt etwas, das die Laufzeit braucht (Raytracing DXR 1.1, Mesh-Shader oder SV_Barycentrics). Das ist kein Absturz und keine verlorene Karte: ältere Karten wie GTX 10/16, RX 5000 oder viele eingebaute Grafikchips können es nicht. Ein neuer Treiber hilft nur, wo die Karte es kann; auf Laptops im Tab PC-CHECK die starke Karte wählen.'
            causeNoShaders = 'Im gewählten Ordner des Spiels liegen die Shader des Spiels nicht (Exit 80): Das ist nicht der Ordner des Spiels (etwa der von Palmline), oder darin liegen die Dateien einer anderen Version. Im Tab SPIELEN den Ordner mit game_scarlett_master.exe und seinen .rpf-Dateien wählen, dann erneut übersetzen.'
            causeUnknown = 'Die Laufzeit hat nicht gesagt, warum. „Logs packen“ im Tab VERLAUF sammelt, was das Projekt des Forks für eine Meldung braucht.'
            causeGameFile = 'Der Laufzeit fehlt eine Datei des Spiels, oder im gewählten Ordner liegt nicht das ganze Spiel. Im Tab SPIELEN nachsehen, ob oben die ausführbare Datei des eigenen Spiels gewählt ist; „Spieldateien prüfen“ zeigt, welche Dateien fehlen.'
            causeVersion = 'Die ausführbare Datei des Spiels ist nicht die, die diese Laufzeit erwartet: wahrscheinlich eine andere Version, nachträglich verändert (etwa durch einen FPS-Patch) oder beschädigt. „Spieldateien prüfen“ zeigt, ob sie verändert ist; dann die unveränderte Datei zurückkopieren.'
            causeOtherVersion = 'Die als Spiel gewählte Datei ist das Spiel, aber eine andere Version als die, die Palmline unterstützt (Exit 82). Unterstützt wird nur Version 1.0.2.1: Alle Dateien des Spiels (game_scarlett_master.exe, die .rpf-Dateien und die übrigen) müssen zu genau dieser Version gehören. Bitte die Dateien von Version 1.0.2.1 zurückholen; „Spieldateien prüfen“ im Tab SPIELEN zeigt, welche abweichen.'
            causeNotGame = 'Die als Spiel gewählte Datei ist nicht das Spiel, etwa dieser Launcher, palmline.exe oder das Programm eines anderen Spiels. Bitte im Tab SPIELEN game_scarlett_master.exe im Spielordner wählen. Ist es schon diese Datei, gehört sie zu einer anderen Version des Spiels.'
            causeNotGameRead = 'Windows hat der Laufzeit das Lesen der als Spiel gewählten Datei verweigert (os error 5). Meist ist das nicht das Spiel, sondern die Datei eines anderen Programms, etwa eines anderen Spiels mit eigenem Schutz. Bitte im Tab SPIELEN game_scarlett_master.exe im Spielordner wählen. Ist es schon diese Datei, sperrt ein Schutzprogramm sie, oder sie liegt in einem geschützten Ordner: den Ordner des Spiels dann an einen anderen Ort kopieren.'
            causeAccess = 'Windows hat den Zugriff auf eine Datei oder einen Ordner verweigert, wahrscheinlich auf den Daten- oder Cache-Ordner der Laufzeit. Nachsehen, ob ein Schutzprogramm den Ordner sperrt (etwa der überwachte Ordnerzugriff von Windows) und ob der Ordner des Spielstands schreibgeschützt ist.'
            causeCache = 'Möglicherweise liegt es am Shader- oder Pipeline-Cache der Laufzeit: Sie hat gemeldet, dass sie ihn nicht lesen oder nicht schreiben konnte. „Alles vorbereiten“ im Tab SPIELEN baut ihn neu auf.'
            causeFile = 'Die Laufzeit hat eine Datei oder einen Ordner nicht gefunden. Wahrscheinlich fehlt eine Datei des Spiels, oder sein Ordner wurde verschoben: „Spieldateien prüfen“ zeigt, was fehlt.'
            causeCrash = 'Die Laufzeit ist abgestürzt: ein Fehler in ihrem eigenen Programm oder im Spiel. „Sicherer Modus“ einschalten oder eine andere Version des Forks versuchen; „Logs packen“ im Tab VERLAUF sammelt, was das Projekt des Forks für eine Meldung braucht.'
            lsHead = 'LETZTE SITZUNG'; lsHeadOf = 'SITZUNG'; lsBuild = 'Build {0}'; lsBuildNone = 'Build nicht bekannt'
            lsEnded = 'Beendet'; lsLength = 'Dauer'; lsPicture = 'Bild und Modus'; lsSave = 'Spielstand'; lsPictureNone = 'nicht festgehalten'
            lsBreakdown = 'AUFSCHLÜSSELUNG'; lsReal = 'Echte FPS (Median von allem, was gespielt wurde)'; lsRealMean = 'Echte FPS (Mittelwert: diese Sitzung hat noch keinen Median festgehalten)'
            lsSlow = 'Langsame Momente (9 von 10 Fenstern liegen darüber)'; lsSlowFew = 'zu wenige Fenster'
            lsStutter = 'Bilder über 100 ms (Ruckler)'; lsLeast = 'mindestens {0:n0}'; lsUnsaid = 'nicht gemeldet'; lsNotKept = 'nicht festgehalten'
            lsLeastTip = 'Diese Laufzeit nennt alle 5 Sekunden nur Perzentile ihrer Bildzeiten (Median, 95., 99., längstes Bild), keine Anzahl. Gezählt ist, was diese Werte sicher belegen; es können mehr gewesen sein.'
            lsWindowTip = 'Ein Fenster ist eine Messung der Laufzeit, etwa alle 5 Sekunden. 9 von 10 dieser Messungen lagen über diesem Wert.'
            lsBefore = '(vorher {0})'; lsFps = '{0:n1} fps'; lsCount = '{0:n0}'
            lsRealNote = 'Echte FPS: die Bilder, die das Spiel zeichnet. Bildgenerierung zeigt mehr auf dem Bildschirm.'
            lsFgOn = 'Bildgenerierung war an ({0}). Sie steckt in keiner dieser Zahlen.'
            lsLog = 'PROTOKOLL'; lsErrors = 'ERROR-Zeilen im Protokoll'; lsWarnings = 'Warnungen'
            lsCompare = 'VERGLICHEN MIT DER SITZUNG DAVOR ({0})'; lsNoBefore = 'Noch keine Sitzung davor mit {0}.'
            lsBetter = 'Besser als die davor: {0} FPS'; lsWorse = 'Schlechter als die davor: {0} FPS'; lsSame = 'Gleich wie die davor: {0} FPS'
            lsUnfair = 'Die Sitzung davor lief mit anderem Bild oder Modus: {0}. Der Vergleich ist daher nicht fair.'
            lsOtherBuild = 'Die Sitzung davor lief mit einem anderen Build: {0}.'
            lsOthers = 'ANDERE BUILDS'; lsOthersNone = 'Noch keine Sitzung mit einem anderen Fork oder Build.'
            lsOthersNote = 'Je Fork die letzte Sitzung mit gleichem Bild und Modus, sonst seine letzte überhaupt; vom selben Fork je anderem Build.'
            lsColBuild = 'Fork und Build'; lsColEnded = 'Beendet'; lsColFps = 'Echte FPS'; lsColDiff = 'Diese Sitzung'; lsColLike = 'Vergleich'
            lsLike = 'gleiches Bild und gleicher Modus'; lsUnlike = 'nicht vergleichbar'; lsMean = '{0} (Mittelwert)'
            lsClose = 'Schließen'; lsPlayNone = 'Noch keine Sitzung mit {0}.'; lsPlayOpen = 'Zusammenfassung …'
            lsPlayLine = '{0}  ·  {1}  ·  Echte FPS {2}'
            lsHistoryTip = 'Klicken: die Zusammenfassung dieser Sitzung.'
            lsSigned = '{0:+0.0;−0.0;±0.0}'; lsOtherSettings = 'andere Einstellungen'
            lsWhy = 'WIE SIE ENDETE'; lsCode = 'Fehler'; lsBy = 'Beendet'
            lsDoTitle = 'Einstellung ändern?'; lsDo_rt_off = 'Raytracing ausschalten …'; lsDone_rt_off = 'Raytracing ausgeschaltet.'; lsDoneAlready_rt_off = 'Raytracing ist schon aus.'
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
            hPackTip = 'Writes VIctory-logs-<time>.zip to {0}: the lines of the steps the launcher ran, the history, the newest logs of the runtime of the fork chosen (switch "Log the session") and a system.txt (Windows, processor, memory, graphics card and driver). In every file the path of the user''s folder, the user''s and the computer''s name, the game''s folder and IP addresses are replaced. No game files, saves or memory dumps go in. Nothing is sent.'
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
            causeIntelRt = 'On this Intel card the runtime lost one of the card''s command lists with ray tracing on, right in the first frames with ray-traced light; on Arc A-series cards (the A770, for one) most runs with ray tracing end this way. Turn off the "Ray tracing" switch under Settings and start again; the game then takes the substitute light.'
            causeArcNoUpload = 'On an Intel Arc card without GPU_UPLOAD heaps (Resizable BAR is off, or Windows is older than 11 24H2) the runtime lost one of the card''s command lists; most runs on such PCs end this way. Turn on Resizable BAR (ReBAR) and Above 4G Decoding in the mainboard''s setup (UEFI), and update Windows. The PC CHECK tab shows whether Resizable BAR is on.'
            causeAppControl = 'Windows'' application control (Smart App Control, or an App Control for Business policy) blocked the runtime''s program. Smart App Control does not let unsigned programs start and has no exceptions: if you trust the fork, it can be turned off in Windows Security under App & browser control, Smart App Control settings. On a PC an organisation manages, its administrator sets the policy.'
            causePolicy = 'Windows did not let one of the fork''s scripts run: PowerShell''s execution policy forbids it, probably by a rule of this computer (group policy). In PowerShell, "Get-ExecutionPolicy -List" shows which policy applies; or choose a fork that runs without a start script.'
            causeTools = 'This fork''s start script wanted to build the runtime first, and a tool for that is missing (Rust''s cargo or the C++ build tools). Build the fork on the FORKS tab: it says there what is missing and how it is installed.'
            causeAgility = 'Probably Microsoft''s newer Direct3D 12 is missing (Agility SDK: D3D12Core.dll in a folder beside the runtime''s program), or it does not fit the runtime, which needs shader model 6.6, and Windows 10 does not have that by itself. The fork on the FORKS tab says whether the file is there; if it is, update the graphics driver.'
            causeCommit = 'Windows could not promise the runtime any more memory: memory and page file together (commit) were used up. Close other programs and let Windows manage the size of the page file; the profile "Series S" needs less memory.'
            causeMemory = 'Probably the runtime ran out of memory: the graphics card''s or the computer''s. Close other programs, choose a smaller profile ("Series S" needs least) and turn off "Ray tracing".'
            causeDevice = 'Probably the graphics driver reset the card, or the card stopped answering (device removed). Update the graphics driver, take back any overclocking and try "Safe mode" or no "Ray tracing".'
            causeTdr = 'Windows reset the graphics card because a frame took longer than the driver''s time limit (TDR, 2 seconds where it is not set). "Raise the time limit to 10 s …" in this session''s summary or on the PC CHECK tab gives more time; it applies after a restart of Windows. Otherwise what helps with "device removed" helps: update the graphics driver, take back overclocking, "Safe mode".'
            causeDll = 'Windows could not load the runtime: a DLL is missing, does not fit or could not start. Mostly files beside the program are missing (install or build the fork again on the FORKS tab) or the Microsoft Visual C++ runtime (x64); a virus scanner may also have removed a DLL.'
            causeWindowsOld = 'This Windows is older than Windows 11 24H2 (build 26100). The runtime needs 24H2 or newer, for DirectStorage and the Direct3D 12 graphics features it uses. Update through Settings › Windows Update, or with the Windows 11 Installation Assistant.'
            causeCpu = 'The processor lacks AVX2, which the runtime needs (or it does not know one of its instructions, 0xC000001D). The PC CHECK tab shows whether it has AVX2; without it the game does not run.'
            causeNotStarted = 'The game was not started: the start line ran, but no program was run. The start''s first error message is below. Mostly a rule of the PC prevents the start (AppLocker, a virus scanner, a restricted PowerShell), or the runtime''s program is missing.'
            causeLanguage = 'PowerShell is restricted on this PC (Constrained Language Mode, set by AppLocker or Windows Defender Application Control): the fork''s start script was not allowed to use parts of .NET. Start the fork without its start script (FORKS tab) or ask whoever manages the PC.'
            hStartFailed = '{0}: the game was not started'; hSafeRuntime = 'safe mode by the runtime, reason: {0}'
            hCrash = '{0}: the game crashed: {1}'
            causeFilesDamaged = 'A file of the game is probably damaged: while loading, the runtime said that the game''s files may be damaged, and its line names the file. The launcher then checks the game''s files at once and names the damaged ones; "Verify game files" on the PLAY tab checks them all in full too. What helps: copy or extract exactly those files again from the original, or choose "Verify" in the store.'
            causeMount = 'The game''s files do not match its executable: the game could not mount its packages (the .rpf files). Mostly they are of another version, missing, damaged or renamed, or the .exe is not in the same folder as the .rpf files. "Verify game files" on the PLAY tab shows which files differ; then verify or download the game''s files again through the store, so that all of them belong to the same version as the .exe.'
            causeRpfDamaged = 'A file of the game is probably damaged: the runtime names an .rpf file that is smaller than expected or holds zeros at its expected size, as after an interrupted copy or extraction. The launcher then checks the game''s files at once and names the damaged ones; what helps: copy or extract exactly those files again from the original, or choose "Verify" in the store.'
            causeNoDevice = 'The graphics card or its driver could not give the runtime a Direct3D 12 device, and it stopped with nothing to draw with (exit 78). Update the graphics driver; on the PC CHECK tab, look which card is chosen (on a laptop the strong one, not the built-in one); and whether D3D12\D3D12Core.dll beside the program is the package''s. The runtime''s line says what the card refused.'
            causeGpuUnsupported = 'The graphics card lacks something the runtime needs (ray tracing DXR 1.1, mesh shaders or SV_Barycentrics). This is no crash and no lost card: older cards such as GTX 10/16, RX 5000 or many built-in graphics chips cannot do it. A new driver helps only where the card can; on a laptop choose the strong card on the PC CHECK tab.'
            causeNoShaders = 'The game folder chosen does not contain the game''s shaders (exit 80): it is not the game''s folder (Palmline''s own, for one), or it holds another version''s files. On the PLAY tab, choose the folder with game_scarlett_master.exe and its .rpf files, then translate again.'
            causeUnknown = 'The runtime did not say why. "Pack the logs" on the HISTORY tab gathers what the fork''s project needs for a report.'
            causeGameFile = 'A file of the game is missing for the runtime, or the folder chosen does not hold the whole game. Look on the PLAY tab whether the executable of your own game is chosen at the top; "Verify game files" shows which files are missing.'
            causeVersion = 'The game''s executable is not the one this runtime expects: probably another version, changed afterwards (by an FPS patch, say) or damaged. "Verify game files" shows whether it is changed; then copy the unchanged file back.'
            causeOtherVersion = 'The file chosen as the game is the game, but another version than the one Palmline supports (exit 82). Only version 1.0.2.1 is supported: all of the game''s files (game_scarlett_master.exe, the .rpf files and the rest) must belong to exactly that version. Please put back the files of version 1.0.2.1; "Verify game files" on the PLAY tab shows which of them differ.'
            causeNotGame = 'The file chosen as the game is not the game: this launcher, palmline.exe or another game''s program, for one. On the PLAY tab, please choose game_scarlett_master.exe in the game folder. If it is that file already, it belongs to another version of the game.'
            causeNotGameRead = 'Windows did not let the runtime read the file chosen as the game (os error 5). Mostly that is not the game but another program''s file, such as another game with a protection of its own. On the PLAY tab, please choose game_scarlett_master.exe in the game folder. If it is that file already, a security program locks it, or it lies in a protected folder: then copy the game''s folder to another place.'
            causeAccess = 'Windows denied access to a file or a folder, probably the runtime''s data or cache folder. Look whether a virus scanner locks the folder (Windows'' controlled folder access, for one) and whether the save''s folder is read-only.'
            causeCache = 'Possibly it is the runtime''s shader or pipeline cache: it said that it could not read or could not write it. "Prepare everything" on the PLAY tab builds it anew.'
            causeFile = 'The runtime did not find a file or a folder. Probably a file of the game is missing, or its folder was moved: "Verify game files" shows what is missing.'
            causeCrash = 'The runtime crashed: a fault in its own program or in the game. Turn on "Safe mode" or try another version of the fork; "Pack the logs" on the HISTORY tab gathers what the fork''s project needs for a report.'
            lsHead = 'LAST SESSION'; lsHeadOf = 'SESSION'; lsBuild = 'build {0}'; lsBuildNone = 'build not known'
            lsEnded = 'Ended'; lsLength = 'Length'; lsPicture = 'Picture and mode'; lsSave = 'Save'; lsPictureNone = 'not written down'
            lsBreakdown = 'BREAKDOWN'; lsReal = 'Real FPS (median of all that was played)'; lsRealMean = 'Real FPS (the mean: this session kept no median yet)'
            lsSlow = 'Slow moments (9 windows of 10 are above)'; lsSlowFew = 'too few windows'
            lsStutter = 'Frames over 100 ms (stutters)'; lsLeast = 'at least {0:n0}'; lsUnsaid = 'not reported'; lsNotKept = 'not written down'
            lsLeastTip = 'Every 5 seconds this runtime names only percentiles of its frame times (median, 95th, 99th, longest frame), not a count. Counted is what those prove for certain; there may have been more.'
            lsWindowTip = 'A window is one reading of the runtime, about every 5 seconds. 9 of 10 of these readings were above this figure.'
            lsBefore = '(before {0})'; lsFps = '{0:n1} fps'; lsCount = '{0:n0}'
            lsRealNote = 'Real FPS: the frames the game draws. Frame generation shows more on screen.'
            lsFgOn = 'Frame generation was on ({0}). It is in none of these figures.'
            lsLog = 'LOG'; lsErrors = 'ERROR lines in the log'; lsWarnings = 'Warnings'
            lsCompare = 'COMPARED WITH THE SESSION BEFORE ({0})'; lsNoBefore = 'No session before with {0} yet.'
            lsBetter = 'Better than the one before: {0} FPS'; lsWorse = 'Worse than the one before: {0} FPS'; lsSame = 'The same as the one before: {0} FPS'
            lsUnfair = 'The session before ran with another picture or mode: {0}. So the comparison is not fair.'
            lsOtherBuild = 'The session before ran another build: {0}.'
            lsOthers = 'OTHER BUILDS'; lsOthersNone = 'No session with another fork or build yet.'
            lsOthersNote = 'Of each fork the last session with the same picture and mode, else its last at all; of the same fork, one of each other build.'
            lsColBuild = 'Fork and build'; lsColEnded = 'Ended'; lsColFps = 'Real FPS'; lsColDiff = 'This session'; lsColLike = 'Comparison'
            lsLike = 'same picture and mode'; lsUnlike = 'not like for like'; lsMean = '{0} (mean)'
            lsClose = 'Close'; lsPlayNone = 'No session with {0} yet.'; lsPlayOpen = 'Summary …'
            lsPlayLine = '{0}  ·  {1}  ·  Real FPS {2}'
            lsHistoryTip = 'Click: this session''s summary.'
            lsSigned = '{0:+0.0;−0.0;±0.0}'; lsOtherSettings = 'other settings'
            lsWhy = 'HOW IT ENDED'; lsCode = 'Error'; lsBy = 'Ended'
            lsDoTitle = 'Change the setting?'; lsDo_rt_off = 'Turn ray tracing off …'; lsDone_rt_off = 'Ray tracing turned off.'; lsDoneAlready_rt_off = 'Ray tracing is off already.'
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
    # (And under them the fork's last session in one line, with the way to its summary: below.)
    Show-PlayLast $fork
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
# `action`: a suggestion of launcher-reports.ps1's (Invoke-ReplyAction) that the session's summary
# offers as a button under the cause, where it would change something.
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
    # A session that ended with an error under Windows older than 11 24H2 (build 26100; launcher-forks.ps1,
    # Test-WindowsTooOld): that first, whatever its lines say. A start is not made there any more
    # (launcher-pc.ps1, Confirm-WindowsBuild); this is for a session from before.
    @{ key = 'causeWindowsOld'; windows = $true }
    # A program Windows does not start, by the error's code (`refused`, Test-StartRefused): its
    # text in this Windows' own language, as Windows gives it for the code, so that a start refused
    # on a Danish or any other Windows is understood. Start-Process says only the text, no code.
    # 4551: blocked by Windows' application control (Smart App Control, App Control for Business
    # (WDAC)); 225: a virus or unwanted software in the file; 1260: blocked by group policy. Besides,
    # the English and German texts and the code as Rust's std::io::Error writes it ("os error").
    @{ key = 'causeAppControl'; clean = $true; refused = @(4551); pattern = 'Application\s+Control\s+policy\s+has\s+blocked|Anwendungssteuerungsrichtlinie\s+hat\s+diese\s+Datei\s+blockiert|\(os error 4551\)' }
    @{ key = 'causeBlocked'; clean = $true; refused = @(225, 1260); pattern = 'contains\s+a\s+virus\s+or\s+potentially\s+unwanted\s+software|einen\s+Virus\s+oder\s+m.{1,3}glicherweise\s+unerw.{1,3}nschte\s+Software|blocked\s+by\s+group\s+policy|durch\s+eine\s+Gruppenrichtlinie\s+geblockt|\(os error (?:225|1260)\)' }
    # Windows PowerShell's error for a script the execution policy does not let run (running
    # scripts is disabled; or the script is not signed), in English and German.
    # A PowerShell in Constrained Language Mode (AppLocker, Windows Defender Application Control)
    # that refused a start script's .NET types or methods: its errors, in English and German
    # ("Cannot create type. Only core types are supported in this language mode.", "Die Methode
    # kann nicht aufgerufen werden. Der Methodenaufruf wird in diesem Sprachmodus nur ...").
    @{ key = 'causeLanguage'; clean = $true; pattern = 'supported\s+in\s+this\s+language\s+mode|in\s+diesem\s+Sprachmodus' }
    # The runtimes' own check of the processor before a start, apps/victory/src/main.rs of the
    # upstream and the same in the forks under their own names (PALMLINE_, LARP_, ...): "this CPU
    # does not support AVX2, which Xbox Series titles require; set VICTORY_SKIP_CPU_CHECK=1 to
    # bypass this check". It ends the program with 1.
    @{ key = 'causeCpu'; pattern = 'CPU\s+does\s+not\s+support\s+AVX2|set\s+[A-Z][A-Z0-9]*_SKIP_CPU_CHECK=1\s+to\s+bypass' }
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
    # Palmline's and larp's crates/palmline-gpu/src/host/device.rs: a card that lacks what the
    # runtime needs (require_ray_queries, require_shader_caps, tracing::error!: "host device:
    # unsupported GPU: it reports no DirectX ray tracing ...", "... it does not support <mesh
    # shaders, SV_Barycentrics> ..."); and no device at all (stop_without_device: "host device: no
    # usable D3D12 device (<the last card's refusal>), so the runtime stops here ...", or "host
    # device: the D3D12 device was made, but <step> failed (<error>, HRESULT 0x...) ..."). Each
    # ends the program with 78 (EXIT_UNSUPPORTED_GPU), for a game's start as for a preparation;
    # the code alone is the second row's. `show`: the runtime's line is said under the cause
    # (Complete-Session), as it names the refusal. Before the rows of memory and of a device
    # removed, whose words the refusal in its brackets may hold.
    # Palmline's crash classifier (written into the session's lines and into crashes.log, which
    # Complete-Session puts among the last lines: Get-CrashNew): "known cause: the title could not
    # mount its packages: appdata0.rpf is missing, damaged or renamed, or game_scarlett_master.exe is
    # not in the folder of the .rpf files": the game's files are not those of its executable. Before
    # the row of a crash's code (0x80000003), which fits it too.
    # Before it the classifier's "known cause: an extracted .rpf file may be smaller than expected
    # or contain zeros at its expected size after an interrupted copy or extraction", and its
    # breakpoint 0x80000003 at the two places of 1.0.2.1 where a package is read (+0x1ce6e13,
    # +0x29defb1): a file of the game cut short or filled with zeros. Its files are checked then
    # and named (launcher-gamefiles.ps1).
    @{ key = 'causeRpfDamaged'; pattern = 'an\s+extracted\s+\.rpf\s+file\s+may\s+be\s+smaller|exception\s+0x80000003\s+at\s+\S+\+0x(?:1ce6e13|29defb1)\b' }
    # Palmline's DirectStorage reader (a WARN): "... the game's files may be damaged; let the launcher
    # check them", with the file's name. Its files are checked then (launcher-gamefiles.ps1).
    @{ key = 'causeFilesDamaged'; pattern = 'the\s+game''s\s+files\s+may\s+be\s+damaged' }
    @{ key = 'causeMount'; pattern = 'could\s+not\s+mount\s+its\s+packages' }
    @{ key = 'causeGpuUnsupported'; show = $true; pattern = 'host\s+device:\s+unsupported\s+GPU' }
    @{ key = 'causeNoDevice'; show = $true; pattern = 'host\s+device:\s+(?:no\s+usable\s+D3D12\s+device|the\s+D3D12\s+device\s+was\s+made,\s+but)'; code = '^0000004E$' }
    # Palmline's apps/palmline/src/prepare.rs (shaders, no_game_shaders: "error: no shader of the
    # game was found in <folders>", "error: choose the game folder with game_scarlett_master.exe and
    # its .rpf files, of the supported version", println!): the folder given as the game's holds
    # none of its shaders (Palmline's own folder, or another version's files). It ends the step
    # with 80 (EXIT_NO_GAME_SHADERS). `show`: the step's own error: lines are said under it
    # (Read-StepLines keeps them, launcher.ps1).
    @{ key = 'causeNoShaders'; show = $true; pattern = 'error:\s+choose\s+the\s+game\s+folder\s+with\s+game_scarlett_master\.exe'; code = '^00000050$' }
    # The game's own program of another version than the supported one (with its
    # MicrosoftGame.config beside it): Palmline's apps/palmline/src/run/not_the_game.rs
    # (exit_if_other_version) stops such a start with 82 (EXIT_OTHER_VERSION) and a line that
    # begins "another version of the game: <the version its config gives, or its build>; Palmline
    # runs version 1.0.2.1 only, put back that version's files". A runtime from before it ended 1 s
    # in with 1 on "no table of the pieces' functions", which the row below puts down to a file
    # that is not the game. `show`: the runtime's line is said under the cause, as it names the
    # version found. Before the row of a file that is not the game.
    @{ key = 'causeOtherVersion'; show = $true; pattern = 'another\s+version\s+of\s+the\s+game:'; code = '^00000052$' }
    # A file chosen as the game that is not the game (the launcher's own program, palmline.exe, the
    # program of another game): Palmline's apps/palmline/src/run.rs stops such a start with 81 and
    # a line that begins "the chosen file is not the game"; a runtime from before it went on to
    # apps/palmline/src/pieces.rs ("Error: no table of the pieces' functions for this build
    # (pieces): ..."), which an executable of another build than 1.0.2.1 ends with too: that one is
    # asked about before the start (launcher-pc.ps1, Confirm-GameBuild), so the line is put down to
    # a file that is not the game. The line of 81 names the file and why ("it is a PC program (it
    # uses <dll>)", "no MicrosoftGame.config beside it", "reading it was refused (os error 5)").
    # Before the row of another version, and before the rows of error 5.
    @{ key = 'causeNotGame'; show = $true; pattern = 'the\s+chosen\s+file\s+is\s+not\s+the\s+game|no\s+table\s+of\s+the\s+pieces''\s+functions\s+for\s+this\s+build'; code = '^00000051$' }
    # Palmline's apps/palmline/src/cpu_check.rs: a build made for newer processors than this one
    # ends with 79 (EXIT_UNSUPPORTED_CPU) and its text in the language of the PC
    # ("cpu.missing_features" in its locales), so it is known by the code alone.
    @{ key = 'causeCpu'; show = $true; code = '^0000004F$' }
    @{ key = 'causeCommit'; pattern = 'Windows\s+commit\s+limit\s+reached|\(os error 1455\)'; code = '^C000012D$' }
    # A host command list that did not close out of memory on an Intel card (Arc or not) with ray
    # tracing on: Palmline's crates/palmline-gpu/src/host/host_list.rs and arc.rs
    # (close_failure_cause: "a host command list did not close (<Windows' text> (0x8007000E)) with
    # ray tracing on; likely cause: ray tracing on this Intel card: ..."), in the failure's ERROR
    # line and the crash report. There is no code of its own: the program ends with 0x887A0005 as
    # on every GPU failure. `action`: the summary offers to turn ray tracing off. Before the rows
    # of an Arc card without GPU_UPLOAD heaps, of memory and of a device removed, whose words the
    # failure's line also holds.
    @{ key = 'causeIntelRt'; action = 'rt_off'; pattern = 'likely\s+cause:\s+ray\s+tracing\s+on\s+this\s+Intel\s+card' }
    # A host GPU failure on an Intel Arc card without GPU_UPLOAD heaps: Palmline's
    # crates/palmline-gpu/src/arc.rs adds "; likely cause: Intel Arc card without GPU_UPLOAD heaps
    # (Resizable BAR is off, or Windows is older than 11 24H2): ..." to the failure's ERROR line and
    # the crash report. Not its WARN line at the start, which such a PC writes at every start; and
    # before E_OUTOFMEMORY and a removed device, which the failure's text also names.
    @{ key = 'causeArcNoUpload'; pattern = 'likely\s+cause:\s+Intel\s+Arc\s+card\s+without\s+GPU_UPLOAD\s+heaps' }
    # E_OUTOFMEMORY as the windows crate writes an error of Direct3D's ("<Windows' text>
    # (0x8007000E)", in crates/victory-gpu wherever an error is put into a line, as in
    # pipeline/host.rs "host pipeline refused"); Rust's own "memory allocation of <n> bytes
    # failed"; crates/victory-hle/src/modules/xmem.rs (tracing::warn!: "XMemAllocDefault: the host
    # heap is out of memory"); Windows' codes of a program ended for it (E_OUTOFMEMORY, STATUS_NO_MEMORY).
    @{ key = 'causeMemory'; pattern = '0x8007000E|E_OUTOFMEMORY|memory\s+allocation\s+of\s+\d+\s+bytes\s+failed|the\s+host\s+heap\s+is\s+out\s+of\s+memory'; code = '^(?:8007000E|C0000017)$' }
    # A card Windows reset because a frame took longer than its timeout (TdrDelay): Palmline's
    # crates/palmline-gpu/src/tdr.rs (note_removal, tracing::error!: "device removal with a short
    # GPU timeout (TdrDelay): ..."), written when the device was found removed and TdrDelay is
    # under 10 s; and Windows' own record of it, event 4101 of "Display" in the System log, which
    # Complete-Session (launcher.ps1) puts among the last lines as "launcher: Windows reset the
    # display driver". Before the general row of a device removed, which fits these too.
    @{ key = 'causeTdr'; pattern = 'short\s+GPU\s+timeout\s+\(TdrDelay\)|launcher:\s+Windows\s+reset\s+the\s+display\s+driver' }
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
    # The file chosen as the game read by the runtime and refused by Windows: apps/palmline/src/run.rs
    # (anyhow: "Error: reading <the file>", and under "Caused by:" Windows' "Access is denied. (os
    # error 5)"). Players had chosen another game's program, which its own protection keeps from
    # being read. Not of the game's own program (game_scarlett_master.exe): a runtime refused that
    # one for its data or cache folders, and keeps the old error for it. Before the general row of
    # error 5, whose advice is of the data and cache folders.
    @{ key = 'causeNotGameRead'; pattern = 'reading\s+(?![^\n]*game_scarlett_master\.exe)[^\n]*\.exe\s*\n(?:[^\n]*\n){0,4}?[^\n]*\(os error 5\)' }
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
    # Where no line said more, Windows' codes of a program it could not load (a DLL not found,
    # 0xC0000135; of the wrong kind, 0xC000007B; that failed to start, 0xC0000142), of an
    # instruction the processor does not have (0xC000001D), and of a crash: an access violation
    # (0xC0000005), a stack overflow (0xC00000FD), a heap found broken (0xC0000374), a program
    # that ended itself at once on a fault (0xC0000409, fail-fast) and a breakpoint (0x80000003).
    # (Not 101, a Rust panic's code: cargo ends with it too, where a start script builds and the
    # build fails.)
    @{ key = 'causeDll'; code = '^(?:C0000135|C000007B|C0000142)$' }
    @{ key = 'causeCpu'; code = '^C000001D$' }
    @{ key = 'causeCrash'; code = '^(?:C0000005|C00000FD|C0000374|C0000409|80000003)$' }
    # The start line's own code where no program ran in it (launcher.ps1, Get-StartLine,
    # $script:notStartedCode): last, so that a row above that names why says it first.
    @{ key = 'causeNotStarted'; code = '^4C4E5354$' }
)
# Windows' own text for the error `code` in this Windows' language (as a program that failed with it
# was told), kept once asked; '' where Windows has none. Set beforehand for a test.
$script:refusalTexts = @{}
function Get-RefusalText([int]$code) {
    if (-not $script:refusalTexts.ContainsKey($code)) {
        $said = ''
        try { $said = "$((New-Object ComponentModel.Win32Exception $code).Message)" } catch { }
        # (A code Windows has no text for: "Unknown error (0x11c7)", in .NET's language.)
        if ($said -match '\(0x[0-9A-Fa-f]+\)\s*$') { $said = '' }
        $script:refusalTexts[$code] = $said
    }
    "$($script:refusalTexts[$code])"
}
# Whether `$text` (a start's last lines) holds Windows' own text for one of the error `$codes`
# (Get-RefusalText): word by word, the line may break between words, and a place Windows fills in
# (%1) may stand for anything.
function Test-StartRefused([string]$text, $codes) {
    if (-not $text) { return $false }
    foreach ($code in @($codes)) {
        $said = (Get-RefusalText $code).Trim().TrimEnd('.').Trim()
        if ($said.Length -lt 12) { continue }
        $parts = @($said -split '%\d+' | ForEach-Object { $_.Trim() } | Where-Object { $_ } | ForEach-Object { ([regex]::Escape($_)) -replace '(?:\\ )+', '\s+' })
        if ($parts.Count -and [regex]::IsMatch($text, ($parts -join '.*?'), [Text.RegularExpressions.RegexOptions]'IgnoreCase, CultureInvariant, Singleline')) { return $true }
    }
    $false
}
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
        if ($row.windows) { if ($failed -and (Get-Command Test-WindowsTooOld -ErrorAction SilentlyContinue) -and (Test-WindowsTooOld)) { return $row }; continue }
        if ($row.code -and $hex -match $row.code) { return $row }
        if ($row.refused -and $text -and (Get-Command Test-StartRefused -ErrorAction SilentlyContinue) -and (Test-StartRefused $text $row.refused)) { return $row }
        if ($row.pattern -and $text -and [regex]::IsMatch($text, $row.pattern, [Text.RegularExpressions.RegexOptions]'IgnoreCase, CultureInvariant')) { return $row }
    }
}

# The last of `$lines` that fits `$pattern`, without the time, level and place a log line of
# Palmline's kind begins with, and no longer than 600 signs; '' where none fits.
function Get-CauseLine($lines, $pattern) {
    $found = ''
    foreach ($line in @($lines)) {
        $plain = "$line" -replace '^\s*\d{4}-\d\d-\d\dT[\d:.]+Z?\s+[A-Z]+\s+[\w:]+:\s+', ''
        if ($pattern -and [regex]::IsMatch($plain, $pattern, [Text.RegularExpressions.RegexOptions]'IgnoreCase, CultureInvariant')) { $found = Get-Short $plain.Trim() 600 }
    }
    $found
}

# ---- A crash the runtime wrote down ----
# Palmline's kind writes each crash into crashes.log in the folder of the title in its data folder
# (<data>\<title id>\crashes.log, Get-ForkData): a block that begins "unix time <n>, process <n>",
# then its first line ("palmline: unhandled exception 0x80000003 at ...") and, where the runtime
# knows the cause, "known cause: ...". The sizes of those files at a session's start
# (Get-CrashSizes, kept with the session), and what was added to them while it ran (Get-CrashNew):
# its lines, the first of them that says the error, and the known cause. Only read.
function Get-CrashFiles {
    $data = try { Get-ForkData } catch { '' }
    if (-not $data -or -not (Test-Path -LiteralPath $data -PathType Container)) { return @() }
    $dirs = @($data) + @(Get-ChildItem -LiteralPath $data -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
    @($dirs | ForEach-Object { Join-Path $_ 'crashes.log' } | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | ForEach-Object { Get-Item -LiteralPath $_ })
}
function Get-CrashSizes { $sizes = @{}; foreach ($f in @(Get-CrashFiles)) { $sizes[$f.FullName] = [long]$f.Length }; $sizes }
# `$before`: the sizes at the start; `$began`: the start (a file not written since is not looked at).
# $null where nothing was added.
function Get-CrashNew($before, [datetime]$began) {
    $lines = @()
    foreach ($f in @(Get-CrashFiles)) {
        if ($f.LastWriteTimeUtc -lt $began.ToUniversalTime().AddSeconds(-2)) { continue }
        $from = if ($before -and $before.ContainsKey($f.FullName)) { [long]$before[$f.FullName] } else { 0L }
        if ([long]$f.Length -lt $from) { $from = 0L }
        if ([long]$f.Length -eq $from) { continue }
        # (At most its last 64 KB: an entry is a few.)
        $from = [math]::Max($from, [long]$f.Length - 64KB)
        try {
            $s = [IO.File]::Open($f.FullName, 'Open', 'Read', 'ReadWrite')
            try { [void]$s.Seek($from, 'Begin'); $buf = New-Object byte[] ([int]($f.Length - $from)); $n = $s.Read($buf, 0, $buf.Length) } finally { $s.Dispose() }
            $lines += @([Text.Encoding]::UTF8.GetString($buf, 0, $n) -split "\r?\n")
        } catch { }
    }
    $lines = @($lines | Where-Object { "$_".Trim() })
    if (-not $lines.Count) { return $null }
    $first = @($lines | ForEach-Object { "$_".Trim() } | Where-Object { $_ -notmatch '^unix time \d+' -and $_ -notmatch '^(?:minidump|known cause|what helps):' -and $_ -notmatch '^#\d+\s' }) | Select-Object -First 1
    $known = @($lines | Where-Object { "$_" -match '^\s*known cause:\s*\S' } | ForEach-Object { ("$_" -replace '^\s*known cause:\s*', '').Trim() }) | Select-Object -First 1
    @{ lines = $lines; first = "$first"; known = "$known" }
}
# One line through the replacements "Pack the logs" makes (the user's folder, the game's folder, the
# user's and the computer's name, IP addresses): the pack's own functions, taken from `$script:packWork`.
$script:hideText = $null
function Get-HiddenLine([string]$text) {
    if (-not $text) { return '' }
    if ($null -eq $script:hideText) {
        $script:hideText = @($script:packWork.Ast.FindAll({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -in 'New-Hiding', 'Test-KeptIp', 'Hide-Text' }, $true) | ForEach-Object { $_.Extent.Text }) -join "`r`n"
    }
    . ([scriptblock]::Create($script:hideText))
    $hiding = New-Hiding @{ home = "$env:USERPROFILE"; game = "$(Get-Game)"; user = "$env:USERNAME"; pc = "$env:COMPUTERNAME" }
    (Hide-Text $hiding $text 0 $text.Length @{}).text
}

# ---- A copy of each session's lines ----
# Whatever "Log the session" says, the lines of a session that ended are kept in a copy of their
# own: logs\sessions\<fork>-<date>-<time>.log, the runtime's errors and warnings (session.out.err,
# where its log lines go) first, then its other lines (session.out) and a log of its own
# (Read-OwnLog), each part at most its last MB-s (`$script:copyMost`, the errors the most), the
# newest `$script:copiesKept` kept. "Pack the logs" and the log reports take the newest three
# (Get-PackJob), the older ones cut first (launcher-reports.ps1).
$script:copiesKept = 10
$script:copyMost = @{ err = 3MB; out = 1MB }
function Get-CopyDir { Join-Path $state 'logs\sessions' }
function Save-SessionCopy($x) {
    $parts = @(@{ file = "$($x.log).err"; most = $script:copyMost.err; head = 'session.out.err (the runtime''s log lines: errors and warnings among them)' }, @{ file = "$($x.log)"; most = $script:copyMost.out; head = 'session.out (its other lines)' })
    if ($x.ownLog -and $x.ownLog.file) { $parts += @{ file = "$($x.ownLog.file)"; most = $script:copyMost.out; head = "$(Split-Path $x.ownLog.file -Leaf) (the log the program wrote beside itself)" } }
    $parts = @($parts | Where-Object { (Test-Path -LiteralPath $_.file -PathType Leaf) -and (Get-Item -LiteralPath $_.file).Length -gt 0 })
    if (-not $parts.Count) { return '' }
    $dir = Get-CopyDir
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force $dir | Out-Null }
    $copy = Join-Path $dir ('{0}-{1}.log' -f ("$($x.name)" -replace '[^A-Za-z0-9_.-]+', '-'), $x.began.ToString('yyyyMMdd-HHmmss', $inv))
    $out = [IO.File]::Open($copy, 'Create', 'Write', 'Read')
    try {
        foreach ($p in $parts) {
            $head = [Text.Encoding]::UTF8.GetBytes("==== $($p.head)`r`n"); $out.Write($head, 0, $head.Length)
            $in = [IO.File]::Open($p.file, 'Open', 'Read', 'ReadWrite')
            try {
                # (Of a larger one its end, from the first whole line on.)
                if ($in.Length -gt $p.most) {
                    [void]$in.Seek($in.Length - $p.most, 'Begin')
                    $skip = 0; while ($skip -lt 4096) { $c = $in.ReadByte(); $skip++; if ($c -lt 0 -or $c -eq 10) { break } }
                    $cut = [Text.Encoding]::UTF8.GetBytes("(only its last $([int]($p.most / 1MB)) MB)`r`n"); $out.Write($cut, 0, $cut.Length)
                }
                $in.CopyTo($out)
            } finally { $in.Dispose() }
            $end = [Text.Encoding]::UTF8.GetBytes("`r`n"); $out.Write($end, 0, $end.Length)
        }
    } finally { $out.Dispose() }
    # (The newest ten are kept.)
    foreach ($old in @(Get-ChildItem -LiteralPath $dir -File -Filter '*.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTimeUtc -Descending | Select-Object -Skip $script:copiesKept)) { Remove-Item -LiteralPath $old.FullName -Force -ErrorAction SilentlyContinue }
    $copy
}

# Why a preparation step of the runtime (shaders, warm) ended with `$code`, where it is a card to
# run on that it did not find, or a game folder without the game's shaders: the rows of the table
# above that `show` their line, tried on the lines of that kind it said (Read-StepLines: its card's
# lines and its own "error:" lines), else the row of the code alone (78, 80). `row` and its `line`;
# nothing where neither fits.
function Get-PrepCause($s, $code) {
    $lines = @(@($s.gpuLines) + @($s.errorLines) | Where-Object { $_ })
    foreach ($row in @($script:causes | Where-Object { $_.show })) {
        $line = Get-CauseLine $lines $row.pattern
        if ($line) { return @{ row = $row; line = $line } }
    }
    $n = 0L
    if ([long]::TryParse("$code", [ref]$n) -and $n -ne 0) {
        $hex = ($n -band 4294967295L).ToString('X8')
        foreach ($row in @($script:causes | Where-Object { $_.show -and $_.code })) { if ($hex -match $row.code) { return @{ row = $row; line = '' } } }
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
            if ($h.set) { $safeSaid = Get-SafeWhy $h.set; if ($safeSaid) { $said += $safeSaid } }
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
            if ($h.set) { $safeSaid = Get-SafeWhy $h.set; if ($safeSaid) { $more = (@($more, $safeSaid) | Where-Object { $_ }) -join '  ·  ' } }
            T 'hSessionNone' @($v[0], (Format-Time $v[1]))
        }
        # (A start in which no program ran: its cause, and the first line of its errors under it.)
        'hStartFailed' { if ($v.Count -ge 2) { $why = "$($v[1])" }; if ($v.Count -ge 3 -and "$($v[2])") { $more = Get-Short "$($v[2])" 300 }; T 'hStartFailed' @($v[0]) }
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
        # (A log report sent after a session: said as it stands now, launcher-reports.ps1.)
        'hReport' { if (Get-Command Get-ReportText -ErrorAction SilentlyContinue) { Get-ReportText "$($v[0])" } else { "$($v[0])" } }
        default { if ($script:texts.de.ContainsKey("$($h.key)")) { T $h.key $v } else { "$($h.key) $($v -join ' ')" } }
    }
    # (Only a key of the table of causes is said: a file written by hand, or by a launcher that
    # knows more causes, may hold anything in that place.)
    $cause = if ($why -and @($script:causes | Where-Object { $_.key -ceq $why }).Count) { T $why }
        elseif ($fault -and @($script:faults | Where-Object { $_.key -ceq $fault }).Count) { T $fault }
        # (A preparation that found no card to run on keeps the key of that cause: Get-PrepCause.)
        elseif ($fault -and @($script:causes | Where-Object { $_.show -and $_.key -ceq $fault }).Count) { T $fault } else { '' }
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
        # (A log report's row: its button to delete it on the server, launcher-reports.ps1.)
        if ($h.key -eq 'hReport' -and (Get-Command Add-ReportButton -ErrorAction SilentlyContinue)) { Add-ReportButton $text "$(@($h.values)[0])" }
        Add-Cell $g 0 $time; Add-Cell $g 1 $dot; Add-Cell $g 2 $text
        $row.Child = $g
        # (A session's row opens its summary when clicked: Show-SessionSummary, below.)
        if ($h.key -eq 'hSession') {
            $row.Cursor = [Windows.Input.Cursors]::Hand; $row.Tag = $h; $row.ToolTip = T 'lsHistoryTip'
            $row.Add_MouseEnter({ param($from, $e) $from.BorderBrush = Get-Brush '#fd8ab4' })
            $row.Add_MouseLeave({ param($from, $e) $from.BorderBrush = Get-Brush '#3a2a44' })
            $row.Add_MouseLeftButtonUp({ param($from, $e) Show-SessionSummary $from.Tag })
        }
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

# ---- A session's summary ("Last session") ----
# A card over the window, as a question is (Show-Ask), of one session of the history: opened by
# the first tab's line of the fork's last session (Show-PlayLast) and by a click on a session's
# row on the History tab. It says, of what that session's entry keeps:
#   the fork and its build, when it ended, its length, its picture and mode and its save;
#   Real FPS        the median of all its readings (the ninth value); an entry that kept no median
#                   says its mean (the third), marked so;
#   slow moments    the reading 9 of 10 readings are above (the twenty-second value, Get-SlowReading);
#   frames over 100 ms   as the runtime counted them (the twenty-third, with how in the twenty-fourth:
#                   Read-SessionLine);
#   ERROR lines and warnings in its log (the twenty-fifth and twenty-sixth);
#   behind each, the same figure of the session before with the same fork ("before");
#   a comparison of the two Real FPS, with a note where the one before ran with other settings
#   (Get-RunKey: what a fork's frame rates are kept by) or another build;
#   and a table of the other builds played: of each other fork its last session with the same
#   picture and mode (Get-PictureKey: the settings that change what is drawn, without the fork's
#   own switches, which another fork does not have), else its last at all, marked as not like for
#   like; of the same fork one row for each other build it was played with.
# The readings are what the runtime says of its frame rate: the frames the title draws. Frame
# generation adds frames on the screen that are in none of them (Palmline counts a frame at the
# title's own present, palmline-gpu host\present.rs, also where its frame generation presents
# more). Nothing of that is counted in here, and nothing here is guessed: where the runtime said
# nothing of a figure, or the entry is from before it was kept, that is said.
# (No row for the open world against cutscenes and interiors: no runtime of these families says in
# its lines which of them is on screen, and the number of draws a frame does not tell them apart.)

# A line of a running session that the summary counts (Step-Session, launcher.ps1, gives every line
# that is no frame rate, without its colours). `$x.lines` holds the counts:
#   errors, warnings   lines of the runtime's own log with that level (tracing's form: the time,
#                      then ERROR or WARN); a start script's lines are not counted;
#   exact              frames over 100 ms as the runtime counted them: "frame times: <n> frames, ...;
#                      <n> over 50 ms, <n> over 100 ms" (VIctory-NVIDIA's line, in foxhound,
#                      Darner and their forks; "frame times over the last 5 s: ..." in Whiplash);
#   least              what Palmline's and larp's line proves of them where a runtime counts none:
#                      "times between presents over <n> frames: shortest <ms> ms, median <ms>, 95th
#                      percentile <ms>, 99th <ms>, longest <ms>; ..." (palmline-gpu host\meter.rs,
#                      intervals_line; every 5 s). A percentile there is the time at the place
#                      round((n - 1) * share) of the sorted times, so where it is over 100 ms, so are
#                      all from that place on: n minus that place. Where only the longest is, one;
#   build              the build a runtime names of itself (Palmline: "Palmline: palmline build
#                      <name>" with build="<name>"; "dev", a build of no release, says nothing).
# The runtime's own Safe Mode, where it chose it by itself: Palmline's and larp's block of lines at
# the start, "SAFE MODE: crash-recovery overrides for this run only", and under it, indented, the
# reason ("  reason   the previous run ... ended without a clean exit", or "reason: ...") and the
# switches it set for the run ("  PALMLINE_FRAME_GENERATION=off ..."). Kept in the session's
# `safe`: whether it was on, its reason, and whether frame generation was turned off in it. A line
# of the block may carry the time, level and place of a log line before it.
function Read-SafeLine($x, $plain) {
    $s = $x.safe
    if (-not $s) { return }
    $text = "$plain" -replace '^\s*\d{4}-\d\d-\d\dT[\d:.]+Z?\s+[A-Z]+\s+[\w:]+:\s+', ''
    if ($text -cmatch '^\s*SAFE MODE\b') { $s.on = $true; $s.open = $true; return }
    if (-not $s.open) { return }
    if ($text -notmatch '^\s' -and $text -notmatch '^(?:reason\b|[A-Z][A-Z0-9_]*=)') { $s.open = $false; return }
    if (-not $s.why -and $text -match '^\s*reason\s*[:=]?\s+(\S.*)$') { $s.why = Get-Short $matches[1].Trim() 300 }
    if ($text -match '^\s*[A-Z][A-Z0-9]*_FRAME_?GEN(?:ERATION)?=(?:off|0|false)\b') { $s.fgOff = $true }
}
# Of a session's settings (`$set`), the line that the runtime chose its own Safe Mode, with its
# reason; '' where it did not.
function Get-SafeWhy($set) {
    $t = ConvertTo-Table $set
    if ("$($t.safeBy)" -ne 'runtime') { return '' }
    T 'hSafeRuntime' @($(if ("$($t.safeWhy)") { Get-Short "$($t.safeWhy)" 200 } else { '-' }))
}
# What the runtime changed by itself in the session that runs, or else in the newest session of the
# fork chosen: its own Safe Mode (`safeBy`, `safeWhy`) and frame generation it turned off in it
# (`fgOff`); $null where that session had none of it. For system.txt of the log packages.
function Get-SafeRan {
    $x = $script:session
    if ($x -and $x.safe -and $x.safe.on -and -not $x.set.safe) { return @{ safeBy = 'runtime'; safeWhy = "$($x.safe.why)"; fgOff = [bool]$x.safe.fgOff } }
    $fork = if ($script:fork -and "$($script:fork.name)") { "$($script:fork.name)" } else { 'victory' }
    for ($k = $script:history.Count - 1; $k -ge 0; $k--) {
        $h = $script:history[$k]
        if ($h.key -notin 'hSession', 'hSessionNone' -or "$(@($h.values)[0])" -ne $fork) { continue }
        $set = if ($h.set) { ConvertTo-Table $h.set } else { @{} }
        if ("$($set.safeBy)" -eq 'runtime') { return @{ safeBy = 'runtime'; safeWhy = "$($set.safeWhy)"; fgOff = [bool]$set.fgOff } }
        return $null
    }
    $null
}
function Read-SessionLine($x, $plain) {
    $l = $x.lines
    if ($null -eq $l) { return }
    if ($plain -match '^\s*\d{4}-\d\d-\d\dT[0-9:.]+Z?\s+(ERROR|WARN)\b') { if ($matches[1] -eq 'ERROR') { $l.errors++ } else { $l.warnings++ }; return }
    if ($plain -match 'frame times\b[^;]*;\s*\d+ over 50 ms, (\d+) over 100 ms') { $l.exact += [int]$matches[1]; $l.counted = $true; return }
    if ($plain -match 'times between presents over (\d+) frames: shortest [0-9.]+ ms, median ([0-9.]+), 95th percentile ([0-9.]+), 99th ([0-9.]+), longest ([0-9.]+)') {
        $m = $matches; $n = [int]$m[1]
        $median = [double]::Parse($m[2], $inv); $p95 = [double]::Parse($m[3], $inv); $p99 = [double]::Parse($m[4], $inv); $longest = [double]::Parse($m[5], $inv)
        $place = { param($share) [int][math]::Round(($n - 1) * $share, [MidpointRounding]::AwayFromZero) }
        $l.least += $(if ($n -lt 1) { 0 } elseif ($median -gt 100) { $n - (& $place 0.5) } elseif ($p95 -gt 100) { $n - (& $place 0.95) } elseif ($p99 -gt 100) { $n - (& $place 0.99) } elseif ($longest -gt 100) { 1 } else { 0 })
        $l.bounded = $true; return
    }
    if (-not $l.build -and $plain -match '\bbuild="([^"\s]{1,40})"' -and $matches[1] -ne 'dev') { $l.build = $matches[1] }
}
# The reading 9 of 10 of a session's readings are above (or as high as), to one decimal: of the
# sorted readings the one at the tenth of the way. $null where there are fewer than ten (some fifty
# seconds of a runtime that says a frame rate every five).
function Get-SlowReading($readings) {
    if ($null -eq $readings) { return $null }
    $sorted = if ($readings -is [Collections.Generic.List[double]]) { $readings.ToArray() } else { [double[]]@($readings) }
    if ($sorted.Count -lt 10) { return $null }
    [array]::Sort($sorted)
    [math]::Round($sorted[[int][math]::Floor(($sorted.Count - 1) * 0.1)], 1)
}
# The build a session ran: the fork's ready-made version or the commit it was built from (as the
# launcher wrote it down when it installed or built it), and the build the runtime named of itself.
function Get-BuildName($fork, $said) {
    $own = if ($fork -and "$($fork.release)") { "$($fork.release)" } elseif ($fork -and "$($fork.commit)") { "$($fork.commit)" } else { '' }
    (@(@($own, "$said") | Where-Object { $_ } | Select-Object -Unique)) -join ' · '
}
# What a session's entry keeps behind its twenty-one values (launcher.ps1, Complete-Session), six
# more, the twenty-second to the twenty-seventh: the slow moments (Get-SlowReading), the frames over
# 100 ms and how they were counted ('count' or 'least'; both '' where the runtime said nothing of
# its frame times), the ERROR lines and the warnings, and the build. A place is '' where there is
# no figure for it.
function Get-SessionLast($x) {
    $l = $x.lines
    $slow = Get-SlowReading $x.readings
    $over = ''; $how = ''
    if ($l) { if ($l.counted) { $over = [int]$l.exact; $how = 'count' } elseif ($l.bounded) { $over = [int]$l.least; $how = 'least' } }
    @($(if ($null -ne $slow) { $slow } else { '' }), $over, $how, $(if ($l) { [int]$l.errors } else { '' }), $(if ($l) { [int]$l.warnings } else { '' }), (Get-BuildName $x.fork $(if ($l) { $l.build })))
}
# The settings that change what is drawn and how fast, as one text: two sessions with the same are
# like for like, whichever fork ran them (the fork's own switches are not in it: Get-RunKey has them).
function Get-PictureKey($set) {
    if (-not $set) { return '' }
    $s = ConvertTo-Table $set
    $lit = if ($s.rayTracing) { 'rt' } else { "$($s.ambient)/$($s.ambientAir)" }
    @("$($s.profile)", "$($s.output)", "$($s.renderScale)", "$($s.upscaler)", "$($s.frameInterval)", "$($s.windowMax)", $lit, [bool]$s.safe, "$($s.hostUpscaler):$($s.dlss)", "$($s.frameGen)", "$($s.frameGenerator)", "$($s.dlssPreset)", "$($s.reflex)", [bool]$s.lossless, "$($s.adapter)") -join '|'
}
# A session's entry read for the summary: each figure $null where the entry has none, or where a
# file written by hand holds something else there. `kept`: the entry is from a launcher that keeps
# the six values of the summary (an older one has none of them: "not written down").
function Get-SessionFacts($h) {
    $v = @($h.values)
    $num = { param($i, $most) if ($v.Count -gt $i) { $one = 0.0; if ("$($v[$i])" -and [double]::TryParse("$($v[$i])", [Globalization.NumberStyles]::Float, $inv, [ref]$one) -and $one -ge 0 -and $one -le $most) { $one } } }
    $set = if ($h.set) { ConvertTo-Table $h.set } else { $null }
    $f = @{ entry = $h; fork = "$($v[0])"; at = $(try { [datetime]::ParseExact("$($h.at)", 'yyyy-MM-dd HH:mm:ss', $inv) } catch { $null })
        seconds = (& $num 1 1e9); mean = (& $num 2 10000); readings = (& $num 3 1e9); median = (& $num 8 10000); slow = (& $num 21 10000)
        over = (& $num 22 1e9); how = ''; errors = (& $num 24 1e9); warnings = (& $num 25 1e9); build = ''; set = $set; save = "$($v[4])"; kept = ($v.Count -ge 27) }
    if ($v.Count -gt 23 -and "$($v[23])" -cin 'count', 'least') { $f.how = "$($v[23])" } else { $f.over = $null }
    if ($v.Count -gt 26) { $f.build = Get-Short "$($v[26])".Trim() 60 }
    # (How it ended: the code it ended with by itself, by what it was ended here, and the key of its
    # cause where it is one of the table's.)
    $f.code = "$($v[5])".Trim(); $f.by = "$($v[6])"
    $f.cause = if ($v.Count -gt 12 -and "$($v[12])" -and @($script:causes | Where-Object { $_.key -ceq "$($v[12])" }).Count) { "$($v[12])" } else { '' }
    $f.real = if ($null -ne $f.median) { $f.median } else { $f.mean }
    $f.realMean = ($null -eq $f.median -and $null -ne $f.mean)
    $f.run = if ($set) { Get-RunKey $set } else { '' }
    $f.picture = Get-PictureKey $set
    $f
}
# Where an entry stands in the history (-1: not there).
function Get-HistoryIndex($h) {
    for ($i = $script:history.Count - 1; $i -ge 0; $i--) { if ([object]::ReferenceEquals($script:history[$i], $h)) { return $i } }
    -1
}
# The session before `$h` with the same fork, or $null.
function Get-SessionBefore($h) {
    $fork = "$(@($h.values)[0])"
    for ($k = (Get-HistoryIndex $h) - 1; $k -ge 0; $k--) { $o = $script:history[$k]; if ($o.key -eq 'hSession' -and "$(@($o.values)[0])" -eq $fork) { return $o } }
    $null
}
# The newest session of the fork `$fork` ($null: none); with no fork named, the newest of all.
function Get-LastSession($fork) {
    for ($k = $script:history.Count - 1; $k -ge 0; $k--) { $o = $script:history[$k]; if ($o.key -eq 'hSession' -and (-not "$fork" -or "$(@($o.values)[0])" -eq "$fork")) { return $o } }
    $null
}
# The rows of the table of other builds, of the session `$this` (Get-SessionFacts): see above.
# Each is the facts of one session, with `like` (the same picture and mode). Those like for like
# first, each part newest first.
function Get-OtherBuilds($this) {
    $groups = [ordered]@{}
    for ($k = $script:history.Count - 1; $k -ge 0; $k--) {
        $o = $script:history[$k]
        if ($o.key -ne 'hSession' -or [object]::ReferenceEquals($o, $this.entry)) { continue }
        $f = Get-SessionFacts $o
        if ($null -eq $f.real) { continue }
        $group = if ($f.fork -ne $this.fork) { "f:$($f.fork)" } elseif ($f.build -and $f.build -ne $this.build) { "b:$($f.build)" } else { '' }
        if (-not $group) { continue }
        $f.like = [bool]($this.picture -and $f.picture -eq $this.picture)
        $was = $groups[$group]
        if (-not $was) { $groups[$group] = $f } elseif ($f.like -and -not $was.like) { $groups[$group] = $f }
    }
    @(@($groups.Values | Where-Object { $_.like }) + @($groups.Values | Where-Object { -not $_.like }))
}
# A figure as the summary says it: fps, a count, a difference with its sign.
function Format-Fps($value) { if ($null -eq $value) { '–' } else { T 'lsFps' @([double]$value) } }
function Format-Signed($value) { T 'lsSigned' @([math]::Round([double]$value, 1)) }
# When a session ended, as the language writes a day and a time.
function Format-Ended($when, [switch]$Short) {
    if (-not $when) { return '–' }
    $culture = [Globalization.CultureInfo]::GetCultureInfo($(if ($config.language -eq 'de') { 'de-DE' } else { 'en-US' }))
    $form = if ($Short) { if ($config.language -eq 'de') { 'ddd d. MMM, HH:mm' } else { 'ddd, MMM d, HH:mm' } } elseif ($config.language -eq 'de') { 'dddd, d. MMMM yyyy, HH:mm' } else { 'dddd, MMMM d, yyyy, HH:mm' }
    $when.ToString($form, $culture)
}
# What differs in the picture and mode of `$before` from `$this`: the parts of its summary that
# this one's has not (Get-SummaryOf), or "other settings" where the difference is in none of them.
function Get-SetDifference($this, $before) {
    $mine = @(if ($this.set) { (Get-SummaryOf $this.set) -split '\s+·\s+' })
    $theirs = @(if ($before.set) { (Get-SummaryOf $before.set) -split '\s+·\s+' })
    $other = @($theirs | Where-Object { $_ -and $mine -notcontains $_ })
    if ($other.Count) { $other -join ' · ' } else { T 'lsOtherSettings' }
}
# The first tab's line of the fork's last session, under the time played and the frame rate: when
# it ended, its length and its Real FPS, and under it how it stands against the session before.
function Show-PlayLast($fork) {
    if (-not $ui.PlayLastBox) { return }
    $ui.HPlayLast.Text = T 'lsHead'; $ui.PlayLastOpen.Content = T 'lsPlayOpen'
    $h = Get-LastSession $fork
    $ui.PlayLastOpen.Tag = $h; $ui.PlayLastOpen.IsEnabled = [bool]$h
    if (-not $h) { $ui.PlayLast.Text = '–'; $ui.PlayLastNote.Text = T 'lsPlayNone' @($fork); $ui.PlayLastNote.Foreground = Get-Brush '#f5eef7'; return }
    $f = Get-SessionFacts $h
    $real = if ($f.realMean) { T 'lsMean' @((Format-Fps $f.real)) } else { Format-Fps $f.real }
    $ui.PlayLast.Text = T 'lsPlayLine' @((Format-Ended $f.at -Short), $(if ($null -ne $f.seconds) { Format-Time $f.seconds } else { '–' }), $real)
    $note = ''; $colour = '#f5eef7'
    $was = Get-SessionBefore $h
    if ($was) {
        $b = Get-SessionFacts $was
        if ($null -ne $f.real -and $null -ne $b.real) {
            $d = [math]::Round($f.real - $b.real, 1)
            $note = T $(if ($d -ge 0.05) { 'lsBetter' } elseif ($d -le -0.05) { 'lsWorse' } else { 'lsSame' }) @((Format-Signed $d))
            $colour = if ($d -ge 0.05) { '#7ef0b0' } elseif ($d -le -0.05) { '#ff9466' } else { '#f5eef7' }
            if ($f.run -ne $b.run) { $note += '  ·  ' + (T 'lsUnlike'); $colour = '#ffd166' }
        }
    } else { $note = T 'lsNoBefore' @($f.fork) }
    $ui.PlayLastNote.Text = $note; $ui.PlayLastNote.Foreground = Get-Brush $colour
}
# The summary's card of the session `$h`. With `$shot`, rendered to that file and not shown (for
# whoever changes its look: -Poke summary=last).
function Show-SessionSummary($h, $shot = '') {
    if (-not $h) { return }
    $f = Get-SessionFacts $h
    $was = Get-SessionBefore $h
    $b = if ($was) { Get-SessionFacts $was }
    [xml]$form = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="VIctory" SizeToContent="WidthAndHeight" ResizeMode="NoResize" WindowStartupLocation="CenterOwner" ShowInTaskbar="False"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" FontFamily="Segoe UI Variable Text, Segoe UI" Foreground="#f5eef7" UseLayoutRounding="True">
  <Border x:Name="Card" Margin="30" CornerRadius="16" Background="#fb1b1224" BorderBrush="#99e2cce8" BorderThickness="1" Padding="26,22,26,20" Width="780">
    <Border.Effect><DropShadowEffect Color="#fd8ab4" BlurRadius="36" ShadowDepth="0" Opacity="0.4"/></Border.Effect>
    <StackPanel>
      <Grid Margin="0,0,0,14">
        <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
        <Border Width="42" Height="42" CornerRadius="21" VerticalAlignment="Top" Margin="0,2,16,0">
          <Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#fd8ab4" Offset="0"/><GradientStop Color="#ffb38a" Offset="1"/></LinearGradientBrush></Border.Background>
          <Path Data="M2,15 V10 M7.5,15 V3 M13,15 V7" Stroke="#ffffff" StrokeThickness="2.6" StrokeStartLineCap="Round" StrokeEndLineCap="Round" HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Border>
        <StackPanel Grid.Column="1">
          <TextBlock x:Name="Kicker" FontFamily="Bahnschrift" FontStretch="SemiCondensed" FontSize="13" FontWeight="SemiBold" Foreground="#fd8ab4" Margin="0,0,0,2"/>
          <TextBlock x:Name="Head" FontSize="21" FontWeight="Bold" Foreground="#ffffff" TextWrapping="Wrap"/>
          <TextBlock x:Name="Build" FontSize="12" Opacity="0.7" TextWrapping="Wrap" Margin="0,2,0,0"/>
        </StackPanel>
      </Grid>
      <ScrollViewer x:Name="Scroll" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Focusable="False">
        <StackPanel x:Name="Body"/>
      </ScrollViewer>
      <StackPanel x:Name="Buttons" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,18,0,0"/>
    </StackPanel>
  </Border>
</Window>
'@
    $box = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $form))
    $box.Title = $script:appName
    # (The window's own scroll bar, in its colours.)
    try { $bar = $window.TryFindResource([Windows.Controls.Primitives.ScrollBar]); if ($bar) { $box.Resources.Add([Windows.Controls.Primitives.ScrollBar], $bar) } } catch { }
    $card = $box.FindName('Card'); $body = $box.FindName('Body')
    $box.FindName('Kicker').Text = T $(if ([object]::ReferenceEquals($h, (Get-LastSession ''))) { 'lsHead' } else { 'lsHeadOf' })
    $box.FindName('Head').Text = $f.fork
    $box.FindName('Build').Text = if ($f.build) { T 'lsBuild' @($f.build) } else { T 'lsBuildNone' }
    $headStyle = $window.FindResource('Head')
    $section = { param($text) $t = New-Object Windows.Controls.TextBlock; $t.Style = $headStyle; $t.Text = "$text"; $t.Margin = New-Edge 0 16 0 6; [void]$body.Children.Add($t) }
    $panel = { $p = New-Object Windows.Controls.Border; $p.CornerRadius = 12; $p.Background = Get-Brush '#cc281a35'; $p.BorderBrush = Get-Brush '#3d2c48'; $p.BorderThickness = 1; $p.Padding = New-Edge 16 8 16 8; $s = New-Object Windows.Controls.StackPanel; $p.Child = $s; [void]$body.Children.Add($p); $s }
    $quiet = @((T 'lsNotKept'), (T 'lsUnsaid'), (T 'lsSlowFew'), '–')
    # (A row: what it is, its figure, and that of the session before.)
    $row = { param($into, $label, $value, $before, $colour, $tip, [double]$size = 15)
        $g = New-Object Windows.Controls.Grid; $g.Margin = New-Edge 0 4 0 4
        foreach ($w in 0, 150, 150) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = if ($w) { New-Object Windows.GridLength $w } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($c) }
        $l = New-Text $label 12.5 0.88 $null -Wrap; $l.Margin = New-Edge 0 0 12 0
        # (Where there is no figure, what is said instead stands quieter than a figure would.)
        $n = if ("$value" -cin $quiet) { New-Text $value 12 0.6 } else { New-Text $value $size 1 $(if ($colour) { $colour } else { '#ffffff' }) -Bold }
        $n.HorizontalAlignment = 'Right'; if ("$value" -cnotin $quiet) { $n.FontWeight = [Windows.FontWeights]::Bold }
        $o = New-Text "$before" 12 0.6; $o.Margin = New-Edge 14 0 0 0
        if ($tip) { $n.ToolTip = New-Tip $tip; $l.ToolTip = New-Tip $tip }
        Add-Cell $g 0 $l; Add-Cell $g 1 $n; Add-Cell $g 2 $o
        [void]$into.Children.Add($g) }
    $fact = { param($label, $value)
        $g = New-Object Windows.Controls.Grid; $g.Margin = New-Edge 0 2 0 2
        foreach ($w in 150, 0) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = if ($w) { New-Object Windows.GridLength $w } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($c) }
        $l = New-Text $label 12.5 0.65; $l.VerticalAlignment = 'Top'; $v = New-Text $value 12.5 0.95 $null -Wrap
        Add-Cell $g 0 $l; Add-Cell $g 1 $v; [void]$body.Children.Add($g) }
    $before = { param($value) if ("$value" -and "$value" -ne '–') { T 'lsBefore' @("$value") } else { '' } }
    # The facts of the session.
    & $fact (T 'lsEnded') (Format-Ended $f.at)
    & $fact (T 'lsLength') $(if ($null -ne $f.seconds) { Format-Time $f.seconds } else { '–' })
    & $fact (T 'lsPicture') $(if ($f.set) { try { Get-SummaryOf $f.set } catch { T 'lsPictureNone' } } else { T 'lsPictureNone' })
    if ($f.save) { & $fact (T 'lsSave') $f.save }
    # How it ended, where it did not end well: the code in Windows' words (Get-Exit), or the guard
    # that ended it, and in plain words why (its cause, else that the runtime did not say). After a
    # reset of the card by its timeout, the way to give it more time (launcher-pc.ps1, Set-Tdr):
    # the card is closed first, then the question is asked. Of a cause with an `action`, that
    # suggestion (launcher-reports.ps1, Invoke-ReplyAction) in the same way, where it would still
    # change something; else that it is done already.
    $failed = $f.code -and $f.code -ne '0'
    if ($failed -or $f.by -in 'guard', 'stall' -or $f.cause) {
        & $section (T 'lsWhy')
        $p = & $panel
        $top = if ($failed) { "$(T 'lsCode'): $((Get-Exit $f.code).text)" } elseif ($f.by -eq 'guard') { "$(T 'lsBy'): $(T 'hWithGuard')" } elseif ($f.by -eq 'stall') { "$(T 'lsBy'): $(T 'hWithStall')" } else { '' }
        if ($top) { $t = New-Text $top 13 1 '#ff9466' -Bold -Wrap; $t.Margin = New-Edge 0 4 0 4; [void]$p.Children.Add($t) }
        $why = if ($f.cause) { T $f.cause } elseif ($failed) { T 'causeUnknown' } else { '' }
        if ($why) { $t = New-Text $why 12.5 0.92 $null -Wrap; $t.Margin = New-Edge 0 2 0 6; [void]$p.Children.Add($t) }
        if ($f.cause -eq 'causeTdr' -and (Get-Command Get-TdrRoom -ErrorAction SilentlyContinue)) {
            $room = Get-TdrRoom
            if ($room.low) {
                $raise = New-Object Windows.Controls.Button
                $raise.Style = $window.FindResource('Quiet'); $raise.Content = T 'tdrButton' @($script:tdrRoomy); $raise.HorizontalAlignment = 'Left'; $raise.Margin = New-Edge 0 2 0 6
                $raise.ToolTip = New-Tip (T 'tdrNote' @((Get-TdrText $room)))
                $raise.Add_Click({ param($from, $e) $script:afterSummary = 'tdr'; [Windows.Window]::GetWindow($from).DialogResult = $false })
                [void]$p.Children.Add($raise)
            } else { $t = New-Text (T 'tdrRoomy' @((Get-TdrText $room))) 12 0.8 '#7ef0b0' -Wrap; $t.Margin = New-Edge 0 2 0 6; [void]$p.Children.Add($t) }
        }
        $act = if ($f.cause) { "$(@($script:causes | Where-Object { $_.key -ceq $f.cause -and $_.action } | Select-Object -First 1).action)" } else { '' }
        if ($act -and (Get-Command Invoke-ReplyAction -ErrorAction SilentlyContinue)) {
            $needed = switch ($act) { 'rt_off' { $ui.Rt.IsChecked -eq $true } default { $true } }
            if ($needed) {
                $do = New-Object Windows.Controls.Button
                $do.Style = $window.FindResource('Quiet'); $do.Content = T "lsDo_$act"; $do.HorizontalAlignment = 'Left'; $do.Margin = New-Edge 0 2 0 6; $do.Tag = $act
                $do.Add_Click({ param($from, $e) $script:afterSummary = "do:$($from.Tag)"; [Windows.Window]::GetWindow($from).DialogResult = $false })
                [void]$p.Children.Add($do)
            } else { $t = New-Text (T "lsDoneAlready_$act") 12 0.8 '#7ef0b0' -Wrap; $t.Margin = New-Edge 0 2 0 6; [void]$p.Children.Add($t) }
        }
    }
    # The breakdown: the frame rates, and what the runtime said of its frame times.
    & $section (T 'lsBreakdown')
    $p = & $panel
    $slowSaid = { param($x) if ($null -ne $x.slow) { Format-Fps $x.slow } elseif ($x.kept) { T 'lsSlowFew' } else { T 'lsNotKept' } }
    $overSaid = { param($x) if ($null -ne $x.over) { if ($x.how -eq 'least') { T 'lsLeast' @([int]$x.over) } else { T 'lsCount' @([int]$x.over) } } elseif ($x.kept) { T 'lsUnsaid' } else { T 'lsNotKept' } }
    $real = if ($f.realMean) { T 'lsMean' @((Format-Fps $f.real)) } else { Format-Fps $f.real }
    & $row $p (T $(if ($f.realMean) { 'lsRealMean' } else { 'lsReal' })) $real (& $before $(if ($b) { Format-Fps $b.real })) '#ffffff' $null 20
    & $row $p (T 'lsSlow') (& $slowSaid $f) (& $before $(if ($b -and $null -ne $b.slow) { Format-Fps $b.slow })) $null (T 'lsWindowTip')
    & $row $p (T 'lsStutter') (& $overSaid $f) (& $before $(if ($b -and $null -ne $b.over) { & $overSaid $b })) $(if ($null -ne $f.over -and $f.over -gt 0) { '#ffb27a' }) $(if ($f.how -eq 'least') { T 'lsLeastTip' })
    $note = New-Text (T 'lsRealNote') 11.5 0.7 $null -Wrap; $note.Margin = New-Edge 2 8 0 0; $note.FontStyle = [Windows.FontStyles]::Italic; [void]$body.Children.Add($note)
    # (Frames made on the way to the screen, by the runtime's frame generation or by Lossless Scaling: said, and in no figure.)
    $made = @(if ($f.set) { if ("$($f.set.frameGen)" -in '2', '3', '4') { T 'sumFg' @("$($f.set.frameGen)") }; if ($f.set.lossless -eq $true) { 'Lossless Scaling' } })
    if ($made.Count) { $fg = New-Text (T 'lsFgOn' @(($made -join ', '))) 11.5 0.85 '#8aecff' -Wrap; $fg.Margin = New-Edge 2 4 0 0; [void]$body.Children.Add($fg) }
    # The log: its ERROR lines and its warnings.
    & $section (T 'lsLog')
    $p = & $panel
    $countSaid = { param($x, $value) if ($null -ne $value) { T 'lsCount' @([int]$value) } elseif ($x.kept) { T 'lsUnsaid' } else { T 'lsNotKept' } }
    & $row $p (T 'lsErrors') (& $countSaid $f $f.errors) (& $before $(if ($b -and $null -ne $b.errors) { T 'lsCount' @([int]$b.errors) })) $(if ($f.errors -gt 0) { '#ff9466' })
    & $row $p (T 'lsWarnings') (& $countSaid $f $f.warnings) (& $before $(if ($b -and $null -ne $b.warnings) { T 'lsCount' @([int]$b.warnings) })) $(if ($f.warnings -gt 0) { '#ffd166' })
    # Against the session before with the same fork.
    if ($b) {
        & $section (T 'lsCompare' @((Format-Ended $b.at -Short)))
        $p = & $panel
        if ($null -ne $f.real -and $null -ne $b.real) {
            $d = [math]::Round($f.real - $b.real, 1)
            $verdict = New-Text (T $(if ($d -ge 0.05) { 'lsBetter' } elseif ($d -le -0.05) { 'lsWorse' } else { 'lsSame' }) @((Format-Signed $d))) 16 1 $(if ($d -ge 0.05) { '#7ef0b0' } elseif ($d -le -0.05) { '#ff9466' } else { '#ffffff' }) -Wrap
            $verdict.FontWeight = [Windows.FontWeights]::Bold; $verdict.Margin = New-Edge 0 4 0 4; [void]$p.Children.Add($verdict)
        }
        if ($f.run -ne $b.run) { $t = New-Text ('⚠ ' + (T 'lsUnfair' @((Get-SetDifference $f $b)))) 12 0.95 '#ffd166' -Wrap; $t.Margin = New-Edge 0 2 0 4; [void]$p.Children.Add($t) }
        if ($b.build -and $f.build -and $b.build -ne $f.build) { $t = New-Text (T 'lsOtherBuild' @($b.build)) 12 0.75 $null -Wrap; $t.Margin = New-Edge 0 2 0 4; [void]$p.Children.Add($t) }
    } else {
        & $section (T 'lsCompare' @('–'))
        $t = New-Text (T 'lsNoBefore' @($f.fork)) 12 0.75 $null -Wrap; [void]$body.Children.Add($t)
    }
    # The other builds played.
    & $section (T 'lsOthers')
    $others = @(Get-OtherBuilds $f)
    if ($others.Count) {
        $p = & $panel
        $line = { param($cells, [switch]$Top)
            $g = New-Object Windows.Controls.Grid; $g.Margin = New-Edge 0 $(if ($Top) { 2 } else { 5 }) 0 $(if ($Top) { 4 } else { 5 })
            foreach ($w in 0, 150, 100, 110, 170) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = if ($w) { New-Object Windows.GridLength $w } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($c) }
            for ($i = 0; $i -lt $cells.Count; $i++) { $cell = $cells[$i]; if ($i -in 2, 3) { $cell.HorizontalAlignment = 'Right' }; if ($i -eq 4) { $cell.Margin = New-Edge 16 0 0 0 }; Add-Cell $g $i $cell }
            [void]$p.Children.Add($g) }
        & $line @((New-Text (T 'lsColBuild') 11 0.6), (New-Text (T 'lsColEnded') 11 0.6), (New-Text (T 'lsColFps') 11 0.6), (New-Text (T 'lsColDiff') 11 0.6), (New-Text (T 'lsColLike') 11 0.6)) -Top
        foreach ($o in $others) {
            $name = New-Object Windows.Controls.StackPanel
            [void]$name.Children.Add((New-Text $o.fork 13 1 $null -Bold))
            if ($o.build) { [void]$name.Children.Add((New-Text (T 'lsBuild' @($o.build)) 11 0.6)) }
            $fps = New-Text $(if ($o.realMean) { T 'lsMean' @((Format-Fps $o.real)) } else { Format-Fps $o.real }) 13 1 '#ffffff' -Bold
            $diff = if ($null -ne $f.real) { [math]::Round($f.real - $o.real, 1) } else { $null }
            $vs = New-Text $(if ($null -ne $diff) { (Format-Signed $diff) + ' FPS' } else { '–' }) 13 1 $(if ($null -eq $diff -or -not $o.like) { '#cbbcd0' } elseif ($diff -ge 0.05) { '#7ef0b0' } elseif ($diff -le -0.05) { '#ff9466' } else { '#ffffff' }) -Bold
            $mark = New-Object Windows.Controls.Grid; $mark.VerticalAlignment = 'Center'
            foreach ($w in 15, 0) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = if ($w) { New-Object Windows.GridLength $w } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $mark.ColumnDefinitions.Add($c) }
            $dot = New-Object Windows.Shapes.Ellipse; $dot.Width = 8; $dot.Height = 8; $dot.Fill = Get-Brush $(if ($o.like) { '#7ef0b0' } else { '#ffd166' }); $dot.VerticalAlignment = 'Top'; $dot.HorizontalAlignment = 'Left'; $dot.Margin = New-Edge 0 4 0 0
            Add-Cell $mark 0 $dot; Add-Cell $mark 1 (New-Text (T $(if ($o.like) { 'lsLike' } else { 'lsUnlike' })) 11.5 0.85 $null -Wrap)
            if (-not $o.like -and $f.set -and $o.set) { $mark.ToolTip = New-Tip (Get-SetDifference $f $o) }
            & $line @($name, (New-Text (Format-Ended $o.at -Short) 12 0.8), $fps, $vs, $mark)
        }
        $t = New-Text (T 'lsOthersNote') 11 0.6 $null -Wrap; $t.Margin = New-Edge 2 6 0 0; [void]$body.Children.Add($t)
    } else { [void]$body.Children.Add((New-Text (T 'lsOthersNone') 12 0.75 $null -Wrap)) }
    # Its one button.
    $close = New-Object Windows.Controls.Button
    $close.Style = $window.FindResource('Quiet'); $close.Content = T 'lsClose'; $close.IsCancel = $true; $close.IsDefault = $true; $close.FontSize = 13; $close.MinWidth = 120; $close.Margin = New-Edge 0 0 0 0
    $close.Add_Click({ param($from, $e) [Windows.Window]::GetWindow($from).DialogResult = $false })
    [void]$box.FindName('Buttons').Children.Add($close)
    $card.Add_MouseLeftButtonDown({ param($from, $e) try { [Windows.Window]::GetWindow($from).DragMove() } catch { } })
    if ($shot) {
        $card.Measure((New-Object Windows.Size 2000, 4000)); $card.Arrange((New-Object Windows.Rect $card.DesiredSize)); $card.UpdateLayout()
        $bmp = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]$card.DesiredSize.Width), ([int]$card.DesiredSize.Height), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
        $bmp.Render($card)
        $enc = New-Object Windows.Media.Imaging.PngBitmapEncoder; $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
        $file = [IO.File]::Create($shot); try { $enc.Save($file) } finally { $file.Close() }
        return
    }
    # (No higher than the screen leaves: the part under the head scrolls.)
    $box.FindName('Scroll').MaxHeight = [math]::Max(240, ([Windows.SystemParameters]::WorkArea.Height / [math]::Max(0.5, $script:scale)) - 280)
    if ($script:scale -lt 1) { $card.LayoutTransform = New-Object Windows.Media.ScaleTransform $script:scale, $script:scale }
    try { $box.Owner = $window } catch { $box.WindowStartupLocation = 'CenterScreen'; $box.Topmost = $true }
    $ui.Shade.Visibility = 'Visible'
    $script:afterSummary = ''
    try { [void]$box.ShowDialog() } finally { $ui.Shade.Visibility = 'Collapsed' }
    # (What a button of the card asked for, now that the card is closed.)
    if ($script:afterSummary -eq 'tdr') { $script:afterSummary = ''; Set-Tdr $false }
    elseif ($script:afterSummary -like 'do:*') { $act = $script:afterSummary.Substring(3); $script:afterSummary = ''; [void](Invoke-ReplyAction $act -Title 'lsDoTitle' -Done "lsDone_$act") }
}
$ui.PlayLastOpen.Add_Click({ if ($ui.PlayLastOpen.Tag) { Show-SessionSummary $ui.PlayLastOpen.Tag } })
# The session the poke summary=<which> means: `last`, the fork chosen's last session (or the
# newest of all where it has none); a number n, the n-th newest session of all (1: the newest).
function Get-SummaryPoke($which) {
    $n = 0
    if ([int]::TryParse("$which", [ref]$n) -and $n -ge 1) {
        for ($k = $script:history.Count - 1; $k -ge 0; $k--) { if ($script:history[$k].key -eq 'hSession') { $n--; if (-not $n) { return $script:history[$k] } } }
        return $null
    }
    if ("$which" -ne 'last') { throw "-Poke: summary is last or a number (1: the newest session)" }
    $fork = if ($script:fork -and "$($script:fork.name)") { "$($script:fork.name)" } else { 'victory' }
    $h = Get-LastSession $fork
    if (-not $h) { $h = Get-LastSession '' }
    $h
}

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
        # A name of one or two signs, or one without a letter, would be found in every version
        # number and word (1.9.7 for a user named 7): such a name only where it stands in a path or
        # as a value of its own, behind \Users\ or /home/ (any \ or / between), behind USERNAME=,
        # USER=, LOGNAME= (the user's), behind COMPUTERNAME=, HOSTNAME= or \\ (the computer's).
        $after = @{ user = '(?:[\\/]{1,4}(?:Users|home)[\\/]{1,4}|(?<![\p{L}\p{N}_])(?:USERNAME|USER|LOGNAME)\s*[=:]\s*["'']?)'
            pc = '(?:\\\\|(?<![\p{L}\p{N}_])(?:COMPUTERNAME|HOSTNAME)\s*[=:]\s*["'']?)' }
        foreach ($pair in @('user', '<user>'), @('pc', '<pc>')) {
            $name = "$($hide[$pair[0]])".Trim()
            if (-not $name) { continue }
            $short = $name.Length -lt 3 -or $name -notmatch '\p{L}'
            $before = if ($short) { "(?<=$($after[$pair[0]]))" } else { '(?<![\p{L}\p{N}])' }
            $names += @{ key = $pair[0]; with = $pair[1]; long = $name.Length; most = 2 * $name.Length; pattern = $before + (& $plain $name) + '(?![\p{L}\p{N}])' }
        }
        if ($folders.Count -eq 2 -and $folders[1].long -gt $folders[0].long) { $folders = @($folders[1], $folders[0]) }
        if ($names.Count -eq 2 -and $names[1].long -gt $names[0].long) { $names = @($names[1], $names[0]) }
        # IP addresses, in every file and whatever else is replaced: an IPv4 address with nothing
        # of a word or a number glued to it (v1.2.3.4 and 10.0.19045.1 stay), and not behind a word
        # that makes it a version (driver 10.3.2.12, game build 1.0.2.1, Version: 2.1.0.4: `$ver`)
        # unless a port follows it (1.2.3.4:27660 is an address whatever stands before), an IPv6 address in
        # any of its written forms (with :: , with an IPv4 address at its end), with no letter,
        # digit or : before it. Of what fits, Hide-Text keeps what is no one's address
        # (Test-KeptIp). A port or a zone behind it stays. `most`: the longest one can be.
        $octet = '(?:25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)'
        $v4 = "$octet(?:\.$octet){3}"
        $h = '[0-9A-Fa-f]{1,4}'
        $v6 = @("(?:${h}:){6}$v4", "::(?:[Ff]{4}(?::0{1,4})?:)?$v4", "(?:${h}:){1,4}:$v4", "(?:${h}:){7}$h", "(?:${h}:){1,6}:$h",
            "(?:${h}:){1,5}(?::$h){1,2}", "(?:${h}:){1,4}(?::$h){1,3}", "(?:${h}:){1,3}(?::$h){1,4}", "(?:${h}:){1,2}(?::$h){1,5}",
            "${h}:(?::$h){1,6}", "(?:${h}:){1,7}:", ":(?::$h){1,7}", '::') -join '|'
        $ver = '(?<![\p{L}\p{N}_])(?:driver|drivers|treiber|build|version|versions|ver|v|rev|revision|release|firmware|bios|sdk|agility|package|paket)[\s:=#"''(]{0,4}'
        $ip = @{ key = 'ip'; with = '<ip>'; most = 46
            pattern = "(?<![\p{L}\p{N}_.])$v4(?=:\d{1,5}(?!\d))|(?<![\p{L}\p{N}_.])(?<!$ver)$v4(?!\p{N}|\.\p{N})|(?<![\p{L}\p{N}_:.])(?:$v6)(?![\p{L}\p{N}_:]|\.\p{N})" }
        $rules = @($folders) + @($names) + @($ip)
        $hiding = @{ keys = @($rules | ForEach-Object { $_.key }); with = @{}; hold = 2; regex = $null }
        foreach ($rule in $rules) { $hiding.with[$rule.key] = $rule.with; $hiding.hold = [math]::Max($hiding.hold, $rule.most + 2) }
        if ($rules.Count) {
            $hiding.regex = New-Object Text.RegularExpressions.Regex ((@($rules | ForEach-Object { "(?<$($_.key)>$($_.pattern))" }) -join '|'), ([Text.RegularExpressions.RegexOptions]'IgnoreCase, CultureInvariant, Compiled'))
        }
        $hiding
    }
    # Whether an address found is to stay as it is: this PC itself (127.x.x.x, ::1), the address of
    # none (0.0.0.0, ::), the session hub's own net fd50:6c6d::/32; and what only looks like one
    # (an IPv6 address without a digit, as face::bad among a program's names, is taken for words).
    function Test-KeptIp($text) {
        $a = $null
        if (-not [Net.IPAddress]::TryParse("$text", [ref]$a)) { return $true }
        if ($a.AddressFamily -eq [Net.Sockets.AddressFamily]::InterNetworkV6) {
            if ("$text" -notmatch '\d') { return $true }
            if ($a.IsIPv4MappedToIPv6) { $a = $a.MapToIPv4() }
        }
        $b = $a.GetAddressBytes()
        if ($a.AddressFamily -eq [Net.Sockets.AddressFamily]::InterNetwork) { return ($b[0] -eq 127 -or ($b[0] -eq 0 -and $b[1] -eq 0 -and $b[2] -eq 0 -and $b[3] -eq 0)) }
        [Net.IPAddress]::IsLoopback($a) -or $a.Equals([Net.IPAddress]::IPv6Any) -or ($b[0] -eq 0xfd -and $b[1] -eq 0x50 -and $b[2] -eq 0x6c -and $b[3] -eq 0x6d)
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
                foreach ($key in $hiding.keys) {
                    if (-not $found.Groups[$key].Success) { continue }
                    if ($key -eq 'ip' -and (Test-KeptIp $found.Value)) { [void]$made.Append($found.Value) }
                    else { [void]$made.Append($hiding.with[$key]); $counts[$key] = [int]$counts[$key] + 1 }
                    break
                }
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
    # be the beginning of one is held back and looked at again with the next block, and 40 signs
    # stay before it to be looked back at (the word before four numbers that makes them a version,
    # the sign before a name). The bytes written.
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
                $kept = [math]::Max(0, $made.end - 40)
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
        $said = @{ name = "$name"; bytes = [long]0; cut = $false; counts = @{ home = 0; game = 0; user = 0; pc = 0; ip = 0 }; failed = ''; cap = $cap; size = [long]0 }
        $from = [IO.File]::Open($file, 'Open', 'Read', 'ReadWrite')
        try {
            $mark = New-Object byte[] 2
            $two = $from.Read($mark, 0, 2) -eq 2; $from.Position = 0
            $wide = $two -and (($mark[0] -eq 0xFF -and $mark[1] -eq 0xFE) -or ($mark[0] -eq 0xFE -and $mark[1] -eq 0xFF))
            $code = if (-not $wide) { New-Object Text.UTF8Encoding $false } elseif ($mark[0] -eq 0xFF) { [Text.Encoding]::Unicode } else { [Text.Encoding]::BigEndianUnicode }
            $said.size = $from.Length; $said.cut = $from.Length -gt $cap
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
        $said = @{ name = "$name"; bytes = [long]0; cut = $false; counts = @{ home = 0; game = 0; user = 0; pc = 0; ip = 0 }; failed = '' }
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
                    # (A file may have a limit of its own: the reports cut their largest file further.)
                    try { $result.files += Add-Hidden $zip $f.name $f.from $hiding $(if ($f.cap) { $f.cap } else { $job.cap }) $job.block }
                    catch {
                        $why = $_.Exception; if ($why.InnerException) { $why = $why.InnerException }
                        $result.files += @{ name = "$($f.name)"; bytes = [long]0; cut = $false; counts = @{ home = 0; game = 0; user = 0; pc = 0; ip = 0 }; failed = "$($why.Message)".Trim() }
                    }
                }
                $result.files += Add-HiddenText $zip 'system.txt' (Get-SystemText $job.system) $hiding $job.block
                $names = @{ home = 'the user''s folder -> %USERPROFILE%'; game = 'the game''s folder -> <game>'; user = 'the user''s name -> <user>'; pc = 'the computer''s name -> <pc>'
                    ip = 'IP addresses -> <ip> (127.x.x.x, ::1, 0.0.0.0, :: and fd50:6c6d:: stay; four numbers behind driver, build, version and the like are a version, unless a port follows)' }
                $list = @("$($job.name) log package", "Made: $($job.made)",
                    "Replaced in every file, without regard to case: $(@($hiding.keys | ForEach-Object { $names[$_] }) -join '; ') (a name only where it stands as a word of its own; a name of one or two signs, or without a letter, only in a path or as a value such as USERNAME=).",
                    'Not in it: files of the game, saves, memory dumps.', '',
                    ('{0,-44} {1,13} {2,7} {3,6} {4,6} {5,6} {6,6}  {7}' -f 'file', 'bytes', 'folder', 'game', 'user', 'pc', 'ip', 'note'))
                foreach ($f in $result.files) {
                    $cap = if ($f.cap) { $f.cap } else { $job.cap }
                    $note = @($(if ($f.cut) { if ($cap -ge 1MB) { "only its last $([int]($cap / 1MB)) MB" } else { "only its last $([int]($cap / 1KB)) KB" } }), $(if ($f.failed) { "not read whole: $($f.failed)" })) | Where-Object { $_ }
                    $list += '{0,-44} {1,13} {2,7} {3,6} {4,6} {5,6} {6,6}  {7}' -f $f.name, $f.bytes, $f.counts.home, $f.counts.game, $f.counts.user, $f.counts.pc, $f.counts.ip, ($note -join '; ')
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
    # (The copies of the newest three sessions, Save-SessionCopy: `age` 1 the newest. A report too
    # large cuts the oldest of them first, launcher-reports.ps1.)
    $age = 0
    foreach ($f in @(Get-ChildItem -LiteralPath (Get-CopyDir) -File -Filter '*.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTimeUtc -Descending | Select-Object -First 3)) { $one = & $take "runtime/sessions/$($f.Name)" $f.FullName; if ($one) { $age++; $one.age = $age; $files += $one } }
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
        $ran = Get-SafeRan
        try { $config.language = 'en'; $script:ranAs = $ran; $system += "Settings: $(Get-Summary)" } catch { } finally { $config.language = $shown; $script:ranAs = $null }
        if ($ran) { $system += "Safe Mode: by the runtime (its last session), reason: $(if ($ran.safeWhy) { $ran.safeWhy } else { 'not said' })$(if ($ran.fgOff) { '; frame generation turned off by it' })" }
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
