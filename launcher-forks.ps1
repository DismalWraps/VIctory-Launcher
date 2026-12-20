# The launcher's second tab: forks of the runtime side by side. Read into launcher.ps1 (it uses
# that file's window, texts, steps and lines; it is not run by itself).
#
# What is shown of a project chosen has four parts (the chips at its top): the overview (how
# far PortWatch says it is: the steps it has reached, its marks, what works and what does not),
# what can be done with it here (download, build, use, its state, what it ran at), its own
# settings, and its keyboard and mouse bindings, where its program reads such ("Keyboard and
# mouse", below).
# A project that publishes its program ready-made (a release on GitHub with an .exe or a .zip)
# can be had that way too: no tools to build with are needed then. And a project can be
# downloaded without being built, to be looked at first.
# The list is the public one of PortWatch (portwatch-vi.xyz/data/tracker.json: fetched when the
# tab is opened, kept in %LOCALAPPDATA%\VIctory-Launcher\portwatch.json for the next time and for
# when the site cannot be reached), and what the owner added: a Git link, or a folder of their
# own. Nothing of the list is trusted beyond being shown: a repository's name and branch must be
# plain ones, and what is downloaded is built and run only after the owner said so for that
# project.
#
# A project is downloaded with git into the folder chosen (one folder each) and built there as
# the project itself says: the `cargo build` its README names and the build scripts of its own
# beside it (Get-BuildRecipe), else the build its start script takes, else the release build. A
# checkout that lacks a file its source takes in is not built before that file is there
# (Get-BuildNeeds). What comes of the build need not be a victory.exe (Find-Program; Palmline's
# palmline.exe is known by its name, as victory.exe is). It then
# is a fork like a folder of one's own: "Use" makes it the one the first tab prepares and starts. Git, Rust and
# the C++ build tools are looked for where their installers put them; what is missing is
# installed with winget when the owner asks (Windows asks for permission for each).
# What a fork ran at here is kept with it (launcher.ps1, Step-Session): shown in the list and,
# by the settings chosen, with the fork.
# With a fork's settings stands what Windows Firewall does with its program, and two buttons that
# make and remove a block of it (launcher.ps1, Get-Net and Start-NetChange; the rules themselves
# are launcher-firewall.ps1's, which Windows asks an administrator's rights for).
# The launcher has a list of its own as well (launcher-forks.json beside this file, read at the
# start: Import-Known): projects it names itself, with what it knows of each beyond the name:
# whose cards it is made for and what it needs at least (hints), a note, how it is built, and
# a version it is held at (a pin). A file that is missing or cannot be read is said under the
# list, and the list built in here stands in for it; an entry that cannot be read is left out
# and counted. What PortWatch says of a project stays what is shown of it; what the owner set
# for a project (its branch, its build, its pin) goes before what this list says.
# A pin is a release (its tag, its file, and that file's SHA-256) or a commit. A pinned
# release's file is compared with the pinned SHA-256 before anything is unpacked, and one that
# differs is not installed; a pinned commit is what the checkout is set to, and a checkout that
# is not at it is not built. The owner pins the version that is installed, with the project
# ("Pin this version"), and leaves a pin there.
# From the hints and what the PC check found, one project at most is marked as recommended for
# this PC (Get-Recommended). And under Windows 10 a fork's program that has no D3D12Core.dll
# beside it is said so (Get-AgilityNote); the launcher fetches and copies no such file.
# A download or a build that fails is said with its code, and where its last lines say something
# known (the project's submodules are missing, the C++ build tools or a Rust toolchain, the
# drive is full, the network failed, a path is too long, a file is locked by a program that
# still runs), one more line says what it probably is and what can be done about it ("Why a
# build or a download failed", below). Two things are offered with a project and never done
# unasked: "Fetch submodules", where its checkout names submodules whose folders are empty, and
# "Try the download again", where the last fetch of its ready-made version failed.
# An update of a checkout the launcher downloaded has a safety net ("A safety net when a
# checkout is updated", below): the commit it was at is remembered, and "Back to the version
# before" sets it to that one again and builds it; what is new is said, by the subjects of the
# commits that came; and what its owner changed in it is never thrown away: it is written as a
# patch into the launcher's own folder first, and Git sets the checkout only where that leaves
# those changes as they are. A folder of the owner's own is never changed by any of this.
# (That a failed build's lines are looked through for a known cause, with what to do about it,
# follows VILauncher: see THIRD-PARTY-NOTICES.md.)
# (The list as data with its pins, the check of a pinned file before it is unpacked and of a
# pinned commit after the checkout, the recommendation from hints, and the look for the
# Direct3D 12 runtime under Windows 10 follow XSEmu's launcher, core\Runner.h, core\Runner.cpp
# and core\RunnerInstall.cpp: see THIRD-PARTY-NOTICES.md.)

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            hForks = 'FORKS UND PROJEKTE'; fReload = 'Liste neu laden'; fCheck = 'Auf Updates prüfen'
            fLinkHint = 'Git-Link (https://…) oder owner/name von GitHub'; fAdd = '+ Hinzufügen'; fAddFolder = '+ Eigener Ordner…'
            colProject = 'PROJEKT'; colState = 'STATUS'; colTheirs = 'PORTWATCH'; colMine = 'Ø FPS HIER'; colTime = 'SPIELZEIT'
            stInstalled = '● installiert'; stLocal = '● eigener Ordner'; stAvailable = '○ verfügbar'; stUpdate = '● Update da'; stNotBuilt = '● nicht gebaut'; stUsed = '▶ in Verwendung'
            fSourceLive = 'Liste: PortWatch (portwatch-vi.xyz), Stand {0}. Die Projekte sind die Arbeit ihrer Autoren; ihre Angaben sind ihre eigenen oder die von PortWatch.'
            fSourceCached = 'Liste: PortWatch, gespeicherter Stand {0} (gerade nicht erreichbar: {1}).'
            fSourceNone = 'Die Liste von PortWatch ist nicht geladen ({0}). Meist steht dann etwas zwischen diesem PC und portwatch-vi.xyz: ein Proxy, ein Schutzprogramm oder ein Filter im Netz. Eigene Ordner und Git-Links gehen trotzdem.'; fSourceLoading = 'Die Liste von PortWatch wird geladen …'; fNever = 'noch nie abgerufen'
            hTools = 'WERKZEUGE ZUM BAUEN'; toolMsvc = 'C++-Buildtools'; fTools = 'Befehle für Fehlendes'
            fToolsTip = 'Zeigt die winget-Befehle für das, was fehlt, und legt sie in die Zwischenablage; der Launcher selbst installiert nichts: {0}.'
            noWinget = 'winget fehlt auf diesem Rechner: bitte Git, Rust (rustup) und die „Build Tools für Visual Studio“ (Arbeitslast C++) von Hand installieren.'; toolsCommands = '{0} Befehl(e) in der Zwischenablage; selbst in einer Konsole ausführen; ein weiterer Klick hier sucht danach neu:'; planRelease = '{0}: Dieses Projekt hat keinen Quelltext zum Bauen, nur fertige Versionen. Mit „Fertige Version laden“ holen.'; planUnknown = '{0}: Der Bau braucht ein Programm, das der Launcher nicht startet. Selbst ausführen: {1}'
            hInstall = 'INSTALLATIONSORDNER'; pickInstall = 'Der Ordner, in den Projekte heruntergeladen und in dem sie gebaut werden (mehrere GB je Projekt)'
            pickFolder = 'Der Ordner eines Forks (mit target\…\victory.exe darin, oder der Ordner mit victory.exe); ein Palmline-Ordner (mit palmline.exe oder target\…\palmline.exe darin) geht auch'
            dNone = 'Wähle links ein Projekt.'
            dTab_overview = 'Übersicht'; dTab_general = 'Allgemein'; dTab_settings = 'Einstellungen'
            ovNone = 'Zu diesem Eintrag gibt es keine Angaben von PortWatch (ein eigener Ordner oder ein eigener Link).'
            ovSteps = 'Lädt|Startet|Menü|Welt|Spielbar'; ovHow = 'WIE WEIT ES IST'; ovStory = 'Story-Fortschritt'; ovRender = 'Bilddarstellung'; ovStability = 'Stabilität'; ovFps = 'Bildrate'; ovFpsSaid = '{0} fps'; ovPercent = '{0} %'
            ovGood = 'WAS GEHT'; ovBad = 'WAS HAKT'; ovBased = 'Baut auf: {0}'; ovAssessed = 'Bewertet am {0}'; ovActivity = '{0} Commits in 7 Tagen'; ovIssues = '{0:n0} offene Meldungen'; ovForks = '{0:n0} Forks'
            ovSource = 'Stand und Bewertung: PortWatch (portwatch-vi.xyz). Die Angaben sind die von PortWatch oder die des Projekts selbst, nicht die des Launchers.'
            bOnly = '⬇  Nur herunterladen'; bOnlyTip = 'Holt den Quelltext, ohne ihn zu bauen: zum Ansehen, bevor sein Programmcode hier läuft. „Neu bauen“ baut ihn danach.'
            bRelease = '⬇  Fertige Version laden ({0})'; bReleaseTip = 'Lädt das Programm, das das Projekt selbst fertig gebaut veröffentlicht ({0}, {1:n1} MB). Dafür braucht es weder Git noch Rust noch die C++-Buildtools.'
            askReleaseTitle = 'Fertige Version von „{0}“ laden?'; askReleaseYes = 'Laden'
            askRelease = 'Das fertige Programm ({1}, {2:n1} MB) wird von{4}{3}{4}geladen. Es ist vom Projekt selbst gebaut, nicht auf diesem Rechner aus dem einsehbaren Quelltext; beim Starten läuft es hier mit deinen Rechten.{4}{4}Nur fortfahren, wenn du dem Projekt vertraust.'
            askSums = 'Nach dem Herunterladen wird die Datei mit der Prüfsummenliste {0} der Veröffentlichung verglichen; beide Werte werden angezeigt.'
            stepSums = 'Prüfsummenliste {0} laden'
            sumsOk = '✓ {0}: SHA-256 der Datei {1} · laut {2}: {3} – gleich.'
            sumsBad = '✗ {0}: SHA-256 der Datei {1} · laut {2}: {3} – verschieden. Nicht installiert; „Download noch einmal versuchen“ holt die Datei noch einmal.'
            sumsNoEntry = '{0} nennt keine Prüfsumme für {1}.'
            sumsFailed = 'Die Prüfsummenliste {0} kam nicht an; die Datei wird nur mit dem geprüft, was es sonst gibt.'
            askSha = 'SHA-256 laut GitHub: {0}';askInstaller = 'Das ist ein Installationsprogramm: Der Launcher lädt es nur herunter und prüft es, er führt es nie aus. Starten musst du es selbst.'; installerSaved = '{0}: Installationsprogramm geladen nach {1} (SHA-256 {2}). Der Launcher führt es nicht aus; selbst starten, wenn du dem Projekt vertraust.'
            stepRelease = 'Fertige Version laden: {0}'; releaseDone = '{0}: Version {1} liegt in {2}.'; releaseBad = 'Die geladene Datei hat nicht die Prüfsumme, die GitHub für sie nennt: sie wurde nicht übernommen.'; releaseNone = 'In der geladenen Datei wurde kein Programm gefunden.'
            askUnverifiedTitle = '„{0}“ ohne Prüfsumme installieren?'; askUnverifiedYes = 'Ungeprüft installieren'
            askUnverified = 'Das Release nennt für {0} keine Prüfsumme. Der Launcher kann deshalb nicht prüfen, ob die geladene Datei die ist, die das Projekt veröffentlicht hat.{1}{1}Wird sie trotzdem installiert, steht ihre SHA-256 danach in den Zeilen und im Installationsvermerk, zum Vergleichen von Hand.'
            releaseSha = 'Ungeprüft übernommen (GitHub nennt keine Prüfsumme). SHA-256 der geladenen Datei: {0}'
            releaseKept = 'Die Version davor liegt in {0}; „Zur vorigen Version“ holt sie zurück.'
            releaseFailed = 'Die fertige Version wurde nicht installiert: {0} Was vorher installiert war, liegt unverändert an seinem Platz.'
            releaseUnsafe = 'das Archiv enthält einen Eintrag, der außerhalb seines Ordners landen würde ({0}).'
            bBack = '↩  Zur vorigen Version'; bBackTip = 'Tauscht die installierte fertige Version gegen die davor ({0}). Die jetzige bleibt daneben liegen, der Tausch lässt sich wiederholen.'; bBackNone = 'Es liegt keine vorige Version daneben (sie entsteht, wenn eine fertige Version über eine andere installiert wird).'
            backDone = '{0}: wieder Version {1}. Die bisherige liegt in {2}.'; backFailed = 'Die vorige Version ließ sich nicht zurückholen: {0} Es wurde nichts verändert.'; backUnknown = 'unbekannt'
            dRelease = 'Fertige Version {0} des Projekts (nicht hier gebaut).'; dSize = 'Belegt: {0}'; dSizeCache = 'Shader-Cache: {0}'; dSizing = 'Belegter Platz wird gezählt …'; dGb = '{0:n1} GB'; dMb = '{0:n0} MB'
            dBranch = 'Zweig {0}'; dStars = '★ {0:n0}'; dPushed = 'zuletzt geändert {0}'; dVerified = '✓ von PortWatch geprüft'; dSelf = 'Angaben des Projekts selbst'; dGpu = 'gemacht für {0}'
            dTheirs = 'PortWatch nennt {0} fps'; scores = 'lädt|startet|Menü|Welt|spielbar|Story|Bild|Stabilität'
            hMine = 'BEI DIR GEMESSEN'; mineNone = 'Noch keine Sitzung über diesen Launcher. Gemessen wird, sobald du diesen Fork hier startest.'
            mineAll = 'Ø {0:n1} fps aus {1:n0} Messwerten · zuletzt {2:n1} fps · Spielzeit {3} · zuletzt gespielt {4}'
            mineRun = 'Ø {0:n1} fps · {1}'; mineReset = 'Messwerte zurücksetzen'; mineNote = 'Jede Bildrate, die die Laufzeit meldet, zählt – auch Menüs, Videos und Ladebildschirme. Aufgeteilt nach den Einstellungen, mit denen gestartet wurde:'
            hState = 'STAND'; dAt = 'Ordner: {0}'; dCommit = 'Stand {0} · gebaut {1}'; dCommitV = 'Version {0} (Stand {1}) · gebaut {2}'; dNotHere = 'Nicht heruntergeladen.'; dNoProgram = 'Heruntergeladen, aber noch nicht gebaut.'; dNewer = 'Neuere Fassung vorhanden ({0}).'; dProgram = 'Programm: {0}'
            hSettings = 'EINSTELLUNGEN DIESES FORKS'; sBranch = 'Zweig (leer: der des Projekts)'; sBuild = 'Build-Befehle (leer: automatisch; mehrere mit ; trennen)'; sBuildAuto = 'automatisch: {0}'
            sArgs = 'Weitere Argumente für seinen Start'; sArgsHas = 'Sein Start kennt außerdem: {0}'; sArgsNone = ''
            sSwitches = 'Zusätzliche Schalter (NAME=Wert; …)'
            bDownload = '⬇  Herunterladen'; bUpdateOnly = '⟳  Aktualisieren'
            bDownloadTip = 'Dieses Projekt liefert eine Datei getrennt von seinem Quelltext: es wird heruntergeladen, aber erst gebaut, wenn sein eigenes Skript sie bereitgestellt hat.'
            bInstall = '⬇  Herunterladen und bauen'; bUpdate = '⟳  Aktualisieren und bauen'; bBuild = 'Neu bauen'; bUse = 'Verwenden'; bPlay = '▶  Starten'
            bFolder = 'Ordner öffnen'; bWeb = 'Projektseite'; bFork = 'Auf GitHub forken'; bRemove = 'Aus der Liste nehmen'; bUninstall = 'Deinstallieren'; bPin = '☆ Merken'; bPinned = '★ Gemerkt'
            bUpdateTip = 'Holt den neuesten Stand und baut ihn. Der Stand davor wird gemerkt: „Zurück zur Version davor“ führt dorthin. Eigene Änderungen in der Kopie des Launchers werden nie verworfen: Sie werden vorher als Patch gesichert, und steht eine dem neuen Stand im Weg, hält das Update an (für eigene Arbeit: „Eigener Ordner“).'
            askInstallTitle = '„{0}“ herunterladen und bauen?'
            askInstall = 'Das Projekt wird von{2}{1}{2}heruntergeladen und auf diesem Rechner gebaut. Dabei und beim Starten läuft Programmcode dieses Projekts hier, mit deinen Rechten.{2}{2}Nur fortfahren, wenn du dem Projekt vertraust.'
            askMoved = 'Warum von dort: Das GitHub-Repository {0} sagt in seiner README, dass Code und Releases auf {1} liegen („{2}“).'
            dMoved = 'Code und Releases kommen von {1}: Das GitHub-Repository {0} enthält sie nicht und sagt in seiner README: „{2}“. Quelltext und fertige Version holt der Launcher deshalb von dort (nur über https, mit denselben Prüfungen wie bei GitHub).'
            dMovedOff = 'Laut README liegt der Code auf {0}; du hast gewählt, beim GitHub-Repository zu bleiben.'
            dHost = 'Liegt nicht auf GitHub, sondern auf {0} ({1}). Quelltext und fertige Versionen kommen von dort, nur über https.'
            host_gitea = 'Gitea/Forgejo'; host_gitlab = 'GitLab'
            dGone = 'GitHub sagt: Dieses Repository gibt es nicht (mehr) – gelöscht, privat gestellt oder umbenannt. Herunterladen geht nicht; der Launcher fragt nach keiner Anmeldung.'
            dTakedown = 'GitHub hat dieses Repository aus rechtlichen Gründen gesperrt (HTTP 451, etwa nach einer DMCA-Meldung). Herunterladen geht nicht mehr.'
            stGone_takedown = '✕ gesperrt'; stGone_missing = '✕ gelöscht'; tagGone = 'nicht mehr verfügbar'; goneRowKept = 'deine Kopie hier bleibt nutzbar'
            goneWhy_takedown = 'gesperrt (DMCA, HTTP 451)'; goneWhy_missing = 'gelöscht, privat oder umbenannt (HTTP 404)'
            goneFrom_check = 'Das hat der Launcher beim letzten Nachsehen erfahren ({0}).'; goneFrom_fetch = 'Das hat der Launcher gemerkt, als das Herunterladen am {0} fehlschlug.'
            goneFrom_portwatch = 'Das sagt die Liste von PortWatch.'; goneFrom_list = 'Das sagt die eigene Liste des Launchers.'
            goneKeep = 'Deine Kopie auf diesem PC bleibt voll nutzbar: Starten, Einstellungen und Neu bauen aus der Kopie gehen weiter. Nur Herunterladen und Aktualisieren gehen nicht mehr.'
            goneOff = 'Nicht mehr verfügbar: {0}'
            goneNoFetch = '{0} ist nicht mehr verfügbar, {1}. Es wird nichts heruntergeladen oder aktualisiert. Eine Kopie auf diesem PC lässt sich weiter starten und neu bauen.'
            goneSkip = '{0}: nicht mehr verfügbar, {1}. Nicht nach Updates gefragt.'
            goneSaid = '{0} ist nicht mehr verfügbar, {1}. Die Liste zeigt das ab jetzt an; Herunterladen und Aktualisieren werden dafür nicht mehr angeboten.'
            bMovedOff = 'Beim GitHub-Repository bleiben'; bMovedOffTip = 'Holt Quelltext und fertige Versionen wieder von {0} auf GitHub statt von dem Ort, den die README nennt.'
            bMovedOn = 'Zu {0} folgen'; bMovedOnTip = 'Holt Quelltext und fertige Versionen von {0}, wie es die README des GitHub-Repositorys sagt.'
            movedStay = '{0}: Quelltext und fertige Versionen kommen wieder von {1} auf GitHub.'; movedFollow = '{0}: Quelltext und fertige Versionen kommen von {1}.'
            askInstallYes = 'Herunterladen und bauen'; askNo = 'Abbrechen'
            askUninstallTitle = '„{0}“ deinstallieren?'
            askUninstall = 'Der Ordner{2}{0}{2}mit dem heruntergeladenen und gebauten Projekt wird gelöscht. Messwerte und Spielstände bleiben.'
            askUninstallYes = 'Löschen'
            stepClone = 'Herunterladen: {0}'; stepFetch = 'Neuen Stand holen: {0}'; stepReset = 'Auf den neuen Stand setzen: {0}'; stepBuild = 'Bauen: {0}'; stepLs = 'Auf Updates prüfen: {0}'; stepWinget = 'Installieren: {0}'; stepDelete = 'Löschen: {0}'
            toolsMissing = 'Zum Herunterladen und Bauen fehlt noch: {0}. Unten links: „Fehlende installieren“.'
            badLink = 'Das ist kein Git-Link, den der Launcher nimmt (https://… oder owner/name).'; noProgramIn = 'In {0} ist kein gebautes Programm (weder unter target\ noch im Ordner selbst).'
            stepPlan = 'Lesen, wie {0} gebaut wird'; planSaid = 'So wird gebaut: {0}'; planNone = '{0}: Der Launcher findet nichts, womit sich dieses Projekt bauen lässt (kein Cargo-Projekt und keine Bauanleitung, die er lesen kann).'
            builtOther = '{0} ist gebaut: {1}. Das ist eine Laufzeit mit eigenem Programm (kein victory.exe); der Launcher startet sie über ihren eigenen Befehl.'
            dOther = 'Eigene Laufzeit mit eigenem Programm (kein victory.exe). Gestartet wird über ihren eigenen Befehl; ihre Optionen stehen unter EINSTELLUNGEN, sobald sie in Verwendung ist.'
            toolPython = '○ Python (nur für manche Projekte)'; flagTip = 'Ein Schalter des Starts dieses Projekts: ein Klick nimmt ihn dazu oder wieder heraus.'; choiceTip = 'Eine Wahl, die der Start dieses Projekts kennt. Ein Klick setzt sie, ein zweiter nimmt sie wieder heraus; ohne Wahl gilt der Wert des Projekts ({0}).'; choiceUsual = '{0} (üblich)'
            folderThere = 'Den Ordner {0} gibt es schon, und er ist kein Git-Klon: bitte einen anderen Installationsordner wählen oder ihn wegräumen.'
            upToDate = '{0}: aktuell.'; newerSaid = '{0}: neuere Fassung vorhanden ({1}).'; forkUsed = 'In Verwendung: {0}'; builtSaid = '{0} ist gebaut: {1}'; builtNot = '{0}: Der Build lief durch, aber es ist kein Programm entstanden, das der Launcher starten kann.'
            hHelpers = 'WAS DIESER FORK NOCH BRAUCHT'; helpersSay = 'Eigene Skripte des Forks, die etwas bereitstellen, das nicht in seinem Quelltext liegt (eine getrennt gelieferte Datei, Dateien des Kartenherstellers für DLSS). Manche müssen vor dem Bauen laufen. Jedes läuft in einem eigenen Fenster und sagt dort, was es tut.'
            stPrep = '● Vorbereitung nötig'
            dNeeds = 'Vor dem Bauen fehlt: {0}. Der Fork liefert das getrennt von seinem Quelltext.'; dNeedsHelp = 'Unter „Was dieser Fork noch braucht“ steht sein Skript dafür; danach „Neu bauen“.'
            needsTip = 'Bauen geht erst, wenn die fehlende Datei da ist (siehe STAND).'
            needsSaid = '{0} ist heruntergeladen, wird aber noch nicht gebaut: es fehlt {1}. Der Fork liefert das getrennt von seinem Quelltext.'
            needsHelpers = 'Er bringt dafür mit: {0}. Im Abschnitt „Was dieser Fork noch braucht“ ausführen, dann „Neu bauen“.'
            buildHint = 'Der Build ist gescheitert. Manche Forks brauchen vorher einen eigenen Schritt; dieser bringt dafür mit: {0}. Im Tab FORKS unter „Was dieser Fork noch braucht“ ausführen, dann „Neu bauen“.'
            mark_dlss = 'DLSS'; mark_fg = 'FRAME GEN · NVIDIA'; mark_fsrfg = 'FRAME GEN · AMD FSR 3'
            markShort_dlss = 'DLSS'; markShort_fg = 'FG · NVIDIA'; markShort_fsrfg = 'FG · AMD'
            markTip_dlss = 'NVIDIAs Hochskalierer DLSS. Braucht eine GeForce RTX.'
            markTip_fg = 'DLSS Frame Generation: Zwischenbilder von NVIDIA. Braucht eine GeForce RTX 40 oder 50 (mehr als 2× nur RTX 50).'
            markTip_fsrfg = 'FSR 3 Frame Generation: Zwischenbilder von AMD, laufen auf Karten aller Hersteller (AMD Radeon, Intel Arc, GeForce), höchstens 2×.'
            markSure = 'Im gebauten Programm dieses Forks gefunden.'; markSaid = 'Laut der Beschreibung bei PortWatch; sicher weiß es der Launcher erst, wenn der Fork gebaut ist.'
            markNone = 'Kein DLSS und keine Frame Generation in diesem Fork.'
            toolsAgain = 'Werkzeuge neu gesucht.'; inUse = 'Dieser Fork ist gerade in Verwendung.'
            hNet = 'NETZWERK (FREIWILLIG)'; netBlock = 'Netzwerkzugriff sperren (Administrator)'; netUnblock = 'Sperre aufheben'
            netSay = 'Zum Starten ist das nie nötig. „Sperren“ legt zwei Regeln der Windows-Firewall an (ein- und ausgehend), die genau dieses eine Programm vom Netzwerk trennen: {0}. Windows fragt dafür einmal nach Administratorrechten. Ein Fork, der zur Laufzeit eigene Dateien nachlädt (etwa die DLSS-Dateien des Kartenherstellers), ist dann davon abgeschnitten. Die Regeln gelten nur für diesen einen Pfad: ein Build an anderer Stelle oder ein Programm anderen Namens ist nicht gesperrt.'
            netBlockTip = 'Fragt nach Administratorrechten und legt zwei Firewall-Regeln nur für diesen einen Programmpfad an. Ein Fork, der zur Laufzeit Dateien nachlädt, ist danach davon abgeschnitten.'
            netUnblockTip = 'Entfernt die Regeln, die dieser Launcher für dieses Programm angelegt hat (fragt nach Administratorrechten).'; netNotOurs = 'Für dieses Programm gibt es keine Regeln dieses Launchers.'
            netReading = 'Die Regeln der Windows-Firewall werden gelesen …'
            knownMissing = 'Die eigene Liste des Launchers (launcher-forks.json) liegt nicht bei seinen Skripten: es gilt die eingebaute.'
            knownBroken = 'Die eigene Liste des Launchers (launcher-forks.json) lässt sich nicht lesen ({0}): es gilt die eingebaute.'
            knownSkipped = 'Aus der eigenen Liste des Launchers (launcher-forks.json) wurden {0} Einträge ausgelassen: sie lassen sich nicht lesen.'
            ovKnown = 'Dieser Eintrag steht in der eigenen Liste des Launchers; PortWatch nennt ihn nicht.'
            tagRec = 'EMPFOHLEN'; tagRecTip = 'Für diesen PC empfohlen: {0}.'; tagPin = 'FEST · {0}'; tagPinTip = 'Auf {0} festgelegt.'
            dRec = '✓ Für diesen PC empfohlen: {0}.'; recSource = 'Verglichen wurde, was die eigene Liste des Launchers zu diesem Projekt nennt, mit dem letzten PC-Check. Eine Empfehlung, keine Zusage.'
            recGpu = 'gemacht für {0} (deine Karte: {1})'; recVram = 'ab {0:n0} GB Kartenspeicher (deine: {1:n0} GB)'; recVramMost = 'für Karten bis {0:n0} GB (deine: {1:n0} GB)'; recRam = 'ab {0:n0} GB Arbeitsspeicher (hier: {1:n0} GB)'; recBuild = 'ab Windows-Build {0} (hier: {1})'
            dHints = 'Die Liste des Launchers nennt: {0}.'; hintGpu = 'gemacht für {0}'; hintVram = 'ab {0:n0} GB Kartenspeicher'; hintVramMost = 'für Karten bis {0:n0} GB'; hintRam = 'ab {0:n0} GB Arbeitsspeicher'; hintBuild = 'ab Windows-Build {0}'
            dPin = 'Festgelegt auf {0}.'; dPinKnown = 'Von der eigenen Liste des Launchers festgelegt auf {0}.'; dPinSha = 'Die geladene Datei muss diese SHA-256 haben: {0}'
            dPinTag = 'Die Festlegung gilt der fertigen Version; ein Build aus dem Quelltext folgt dem Zweig.'; dPinCommit = 'Herunterladen und Aktualisieren setzen die Kopie genau auf diesen Stand; eine fertige Version wird solange nicht angeboten.'
            dPinOther = 'Installiert ist {0}, nicht die festgelegte Version.'
            dPinBad = '✗ Die Festlegung dieses Projekts lässt sich nicht lesen. Solange wird für es nichts geladen und nichts gebaut: Festlegung aufheben oder berichtigen.'
            bPinVersion = 'Diese Version festlegen ({0})'; bPinState = 'Diesen Stand festlegen'
            bPinVersionTip = 'Hält das Projekt auf der fertigen Version, die jetzt installiert ist. Ihre Datei und deren SHA-256 kommen aus dem Installationsvermerk; beim nächsten Laden wird genau diese Datei verlangt.'
            bPinStateTip = 'Hält das Projekt auf dem Stand (Commit), auf dem seine Kopie jetzt steht: Aktualisieren setzt sie genau darauf, und gebaut wird nur dieser Stand.'
            bUnpinBranch = 'Wieder dem Zweig folgen'; bUnpinRelease = 'Wieder der neuesten Version folgen'; bUnpinTip = 'Hebt die Festlegung auf {0} auf. Was installiert ist, bleibt, wie es ist.'
            bPinKnown = 'Festlegen wie die Liste ({0})'; bPinKnownTip = 'Nimmt wieder die Version, auf die die eigene Liste des Launchers dieses Projekt festlegt.'
            pinSet = '{0}: festgelegt auf {1}.'; pinSetSha = '{0}: festgelegt auf {1}. Die Datei {2} muss beim Laden die SHA-256 {3} haben.'
            pinNoRecord = '{0}: festgelegt auf {1}. Der Installationsvermerk dieser Version nennt keine Datei mit SHA-256: geprüft wird beim Laden wie ohne Festlegung.'
            pinNoCommit = '{0}: Der Stand der Kopie lässt sich nicht lesen (Git fehlt, oder der Ordner ist kein Git-Klon). Nichts festgelegt.'
            pinNoVersion = '{0}: Die installierte Version hat keinen Namen, auf den sich festlegen lässt. Nichts festgelegt.'
            pinGone = '{0}: Festlegung aufgehoben.'; pinAgain = '{0}: wieder festgelegt wie in der Liste des Launchers ({1}).'
            pinUnreadable = '{0}: Die Festlegung dieses Projekts lässt sich nicht lesen. Es wird nichts geladen und nichts gebaut, solange sie nicht aufgehoben oder berichtigt ist.'
            pinBad = 'Die geladene Datei {0} hat nicht die festgelegte Prüfsumme: sie wurde weder entpackt noch übernommen. Festgelegt: {1}. Geladen: {2}. Entweder wurde die Datei beim Projekt ausgetauscht, oder der Download ist beschädigt. Was installiert war, liegt unverändert an seinem Platz.'
            pinOk = 'Die geladene Datei hat die festgelegte SHA-256.'
            bReleasePin = '⬇  Festgelegte Version laden ({0})'; bReleasePinTip = 'Lädt die fertige Version {0}, auf die das Projekt festgelegt ist ({1}). Vor dem Entpacken wird die Datei mit der festgelegten SHA-256 verglichen.'
            bReleasePinTipNone = 'Lädt die fertige Version {0}, auf die das Projekt festgelegt ist ({1}). Eine SHA-256 ist für sie nicht festgelegt: geprüft wird wie ohne Festlegung.'
            askReleasePin = 'Das fertige Programm ({1}, Version {2}) wird von{4}{3}{4}geladen. Es ist vom Projekt selbst gebaut, nicht auf diesem Rechner aus dem einsehbaren Quelltext; beim Starten läuft es hier mit deinen Rechten.{4}{4}{5}{4}{4}Nur fortfahren, wenn du dem Projekt vertraust.'
            askPinChecked = 'Das Projekt ist auf diese Version festgelegt. Vor dem Entpacken wird die Datei mit der festgelegten SHA-256 verglichen ({0} …); stimmt sie nicht, wird nichts installiert.'
            askPinUnchecked = 'Das Projekt ist auf diese Version festgelegt; eine SHA-256 ist für sie nicht festgelegt.'
            stepPinFetch = 'Festgelegten Stand holen: {0}'; stepPinReset = 'Auf den festgelegten Stand setzen: {0}'; stepPinCheck = 'Festgelegten Stand prüfen: {0}'
            pinAt = '{0}: Die Kopie steht auf dem festgelegten Stand {1}.'
            pinNotThere = '{0}: Die Kopie steht nicht auf dem festgelegten Stand {1}, sondern auf {2}. Es wird nicht gebaut. „Aktualisieren“ setzt sie darauf; „Wieder dem Zweig folgen“ hebt die Festlegung auf.'
            pinNoFetch = '{0}: Das Repository des Projekts hat den festgelegten Stand {1} nicht herausgegeben.'
            pinKept = '{0}: festgelegt auf {1}, nicht auf Updates geprüft.'
            hPin = 'Festgelegt: {0} auf {1}'; hUnpin = 'Festlegung aufgehoben: {0}'
            sBuildKnown = 'aus der Liste des Launchers: {0}'
            w10NoAgility = 'Windows vor 11 24H2: Bei {0} liegt keine D3D12Core.dll, weder im Ordner des Programms noch eine Ebene darunter. Die Laufzeit braucht ein neueres Direct3D 12, als dieses Windows mitbringt (Microsofts Agility SDK), in einem Ordner neben ihrem Programm. Der Launcher lädt und kopiert diese Datei nicht.'
            w10Helper = 'Der Fork bringt dafür mit: {0} (unter „Was dieser Fork noch braucht“).'
            w10Open = 'Windows vor 11 24H2: Beim Programm dieses Forks liegt keine D3D12Core.dll (Agility SDK), die die Laufzeit dort braucht. Mehr beim Fork im Tab FORKS.'
            mineLast = 'Letzte Sitzung: Median {0:n1} fps · untere 5 % {1:n1} · schlechtester Wert {2:n1}'
            mineRunLast = 'zuletzt: Median {0:n1} · untere 5 % {1:n1} · schlechtester Wert {2:n1}'
            programChanged = '⚠ Das Programm dieses Forks ist nicht mehr die Datei, die der Launcher beim Installieren oder Bauen festgehalten hat: {0}. Ein Schutzprogramm kann sie verändert haben, ein Build kann unfertig sein, oder sie wurde außerhalb des Launchers neu gebaut.'
            programGone = '⚠ Das Programm dieses Forks fehlt: {0}. Beim Installieren oder Bauen war es da. Ein Schutzprogramm kann es entfernt haben (in dessen Quarantäne nachsehen), oder ein Build ist unfertig.'
            askProgramTitle = 'Das Programm von „{0}“ hat sich geändert. Trotzdem starten?'
            askProgram = '{0}{1}{1}ist nicht mehr die Datei, die der Launcher festgehalten hat, als er diesen Fork installiert oder gebaut hat: Ihre SHA-256 ist jetzt eine andere.{1}{1}Ein Schutzprogramm kann sie verändert haben, ein Build kann unfertig sein, oder du hast sie selbst außerhalb des Launchers neu gebaut. Der Launcher repariert nichts.{1}{1}„Neuen Stand übernehmen“ hält die Datei fest, wie sie jetzt ist, und startet: das Richtige nach einem eigenen Build.{1}„Trotzdem starten“ startet, ohne etwas festzuhalten, und fragt beim nächsten Start wieder.'
            askProgramYes = 'Trotzdem starten'; askProgramNo = 'Nicht starten'; askProgramTake = 'Neuen Stand übernehmen'
            askGoneTitle = 'Das Programm von „{0}“ fehlt. Trotzdem starten?'
            askGone = '{0}{1}{1}war da, als der Launcher diesen Fork installiert oder gebaut hat, und ist jetzt nicht mehr da. Ein Schutzprogramm kann es entfernt haben (in dessen Quarantäne nachsehen), oder ein Build ist unfertig.{1}{1}Ein Start wird sehr wahrscheinlich scheitern. Der Launcher repariert nichts: den Fork im Tab FORKS neu installieren oder neu bauen.'
            programTaken = 'Der jetzige Stand des Programms ist als neuer festgehalten: {0}'; programNotStarted = 'Nicht gestartet.'
            bSubmodules = 'Submodule holen'; stepSubmodules = 'Submodule holen: {0}'
            bSubmodulesTip = 'Dieses Projekt bindet andere Repositorys als Submodule ein, und diese Ordner davon sind noch leer: {0}. Holt sie mit „git submodule update --init --recursive“ in den Ordner des Projekts. Gebaut wird dabei nichts.'
            dSubmodules = '⚠ Leere Submodule: {0}. Das Projekt bindet diese Repositorys ein, und beim Herunterladen kommen sie nicht mit; ein Build scheitert dann meist an einer fehlenden Datei. „Submodule holen“ holt sie.'
            submodulesDone = '{0}: Die Submodule sind da. Gebaut wurde nichts: Das macht „Neu bauen“.'
            submodulesStill = '{0}: Git ist durchgelaufen, aber diese Ordner sind weiterhin leer: {1}. Wahrscheinlich nennt die .gitmodules des Projekts sie, ohne dass sie in seinem Stand als Submodule eingetragen sind; das kann nur das Projekt beheben.'
            submodulesFailed = '{0}: Die Submodule wurden nicht geholt (siehe die Zeilen darüber). Nennt Git dort einen Ordner ohne Adresse oder ohne Eintrag, passt die .gitmodules des Projekts nicht zu seinem Stand: Das kann nur das Projekt beheben.'
            bRetry = '⟳  Download noch einmal versuchen'
            bRetryTip = 'Der letzte Download von {0} ist gescheitert. Holt dieselbe Datei noch einmal von {1} und prüft sie wie beim ersten Mal: Eine Datei mit anderer Prüfsumme wird wieder abgelehnt. Gefragt wird dafür nicht noch einmal.'
            faultSubmodules = 'Wahrscheinlich fehlen die Submodule dieses Projekts: Es bindet andere Repositorys ein, deren Ordner noch leer sind. Im Tab FORKS beim Projekt „Submodule holen“ drücken, dann „Neu bauen“.'
            faultLinker = 'Wahrscheinlich fehlen die C++-Buildtools von Visual Studio oder ihr Linker (link.exe): Rust und CMake bauen unter Windows damit. Im Tab FORKS unten links „Fehlende installieren“ drücken (oder im Visual Studio Installer die Arbeitslast „Desktopentwicklung mit C++“ nachinstallieren), dann „Neu bauen“.'
            faultToolchain = 'Wahrscheinlich fehlt Rust oder die Rust-Version, die dieses Projekt verlangt (eine Toolchain oder ein Ziel von rustup). Fehlt cargo ganz, im Tab FORKS „Fehlende installieren“ drücken; sonst in einem Terminal im Ordner des Projekts ausführen, was rustup in den Zeilen darüber vorschlägt (meist „rustup toolchain install“ oder „rustup target add …“), dann „Neu bauen“.'
            faultDisk = 'Wahrscheinlich ist das Laufwerk voll: Ein Build braucht mehrere GB, im Ordner des Projekts und im Benutzerordner (.cargo). Platz schaffen oder unten im Tab FORKS einen Installationsordner auf einem anderen Laufwerk wählen, dann noch einmal versuchen.'
            faultNetwork = 'Wahrscheinlich ein Netzwerkproblem: Git, cargo oder der Download haben ihren Server nicht erreicht oder die Verbindung verloren (GitHub, crates.io). Verbindung, Proxy, VPN und Schutzprogramm prüfen und es noch einmal versuchen.'
            faultPath = 'Wahrscheinlich ist ein Pfad zu lang: Windows lässt ohne Weiteres nur 260 Zeichen zu, und ein Build legt tief verschachtelte Ordner an. Unten im Tab FORKS einen kurzen Installationsordner wählen (etwa D:\vi) und das Projekt dorthin neu herunterladen; oder in Windows lange Pfade einschalten und für Git „git config --global core.longpaths true“ setzen.'
            faultLocked = 'Wahrscheinlich hält ein anderes Programm eine Datei offen, die der Build ersetzen will: das Programm des Forks, das noch irgendwo läuft, oder ein Schutzprogramm, das es gerade prüft. Das Programm schließen oder kurz warten, dann „Neu bauen“.'
            faultLockedRuns = 'Wahrscheinlich kann der Build das Programm des Forks nicht ersetzen, weil es noch läuft: {0} ist gerade offen. Die Laufzeit beenden (im Tab SPIELEN: „beenden“ neben der Zeile, dass sie läuft), dann „Neu bauen“.'
            bBefore = '↩  Zurück zur Version davor'; stepBefore = 'Zurück zur Version davor: {0}'
            bBeforeTip = 'Setzt die Kopie wieder auf den Stand, auf dem sie vor dem letzten Update stand ({0} · {1}), und baut ihn neu. Vorher wird gefragt. Der jetzige Stand wird gemerkt: Derselbe Knopf führt danach wieder zu ihm.'
            dBefore = 'Stand davor: {0} · {1}. „Zurück zur Version davor“ führt dorthin.'
            dBeforePinned = 'Der Stand davor ({0}) ist gemerkt. Zurück dorthin wird nicht angeboten, solange das Projekt auf {1} festgelegt ist: Dafür erst „Wieder dem Zweig folgen“.'
            dNewsBefore = 'Die Version davor ({0}) ist neuer als dieser Stand.'
            askBeforeTitle = '„{0}“ auf die Version davor zurücksetzen?'; askBeforeYes = 'Zurücksetzen und bauen'
            askBefore = 'Die Kopie steht auf{5}{1} · {2}{5}{5}und wird zurückgesetzt auf{5}{3} · {4}{5}{5}Danach wird sie neu gebaut. Der jetzige Stand wird gemerkt: „Zurück zur Version davor“ führt dann wieder zu ihm.{5}{5}Eigene Änderungen in der Kopie werden nicht verworfen: Sie werden vorher als Patch gesichert, und steht eine im Weg, wird nichts verändert.'
            keepUnread = '{0}: Der Stand der Kopie lässt sich nicht lesen (Git nennt weder ihren Commit noch ihre Änderungen). Sie wird nicht angefasst: Es wurde nichts verändert.'
            keepPatch = '{0}: Die Kopie hat eigene Änderungen, die in keinem Commit stehen (Dateien: {1:n0}): {2}. Sie werden nicht verworfen. Als Patch gesichert in: {3}'
            keepNoPatch = '{0}: Die Kopie hat eigene Änderungen ({2}), und der Patch dazu ließ sich nicht nach {1} schreiben. Ohne diese Sicherung wird sie nicht angefasst: Es wurde nichts verändert.'
            keepUntracked = '{0}: Dateien in der Kopie, die Git nicht kennt, bleiben, wo sie sind: {1}.'
            keepKept = '{0}: Deine Änderungen stehen weiter in den Dateien; ein Build nimmt sie mit.'
            keepBlocked = '{0}: Git hat die Kopie nicht umgesetzt, weil etwas von dir im Weg steht (die Zeilen darüber nennen die Datei). Es wurde nichts verändert: Die Kopie und deine Änderungen sind, wie sie waren. Räum die Datei selbst aus dem Weg oder nimm deine Änderung an ihr zurück, dann noch einmal versuchen; für eigene Arbeit am Quelltext gibt es „Eigener Ordner“.'
            keepPatchAt = 'Die Sicherung deiner Änderungen liegt in {0} („git apply“ spielt sie wieder ein).'
            updateSame = '{0}: Es gab nichts Neues: Die Kopie steht weiter auf {1}.'
            updateDone = '{0}: Die Kopie steht jetzt auf {2} (vorher: {1}). Der Stand davor ist gemerkt: „Zurück zur Version davor“ führt dorthin.'
            beforeDone = '{0}: Die Kopie steht wieder auf {1} · {2}. Der Stand, von dem es zurückging ({3}), ist gemerkt: Derselbe Knopf führt wieder dorthin.'
            newsHead = 'Was neu ist (von {0} zu {1}, Commits: {2:n0}):'
            newsHeadCut = 'Die neuesten Commits bis {1} (der Stand {0} liegt nicht im geladenen Verlauf: weiter zurück, oder auf einem anderen Zweig):'
            newsLine = '   · {0}'; newsMore = '   … und {0:n0} weitere.'; newsMoreCut = '   … und {0:n0} weitere, soweit der Verlauf geladen ist.'
            hForkUpdate = 'Fork aktualisiert: {0}, von {1} auf {2}'; hForkBack = 'Zurück zur Version davor: {0}, von {1} auf {2}'
            hNews = 'Neu ({0:n0}): {1}'; hNewsCut = 'Die neuesten Commits dort: {1}'; hNewsMore = ' … und {0:n0} weitere'
            dTab_keys = 'Tastatur & Maus'; hKeys = 'TASTATUR UND MAUS'; hKeysMouse = 'MAUS'
            keysNotHere = 'Ob dieser Fork eine Tastenbelegung liest, sieht der Launcher an seinem Programm, sobald es da ist (herunterladen und bauen, oder eine fertige Version laden).'
            keysSay = 'Dieser Fork liest eine Tastenbelegung: Tastatur und Maus drücken die Knöpfe eines Gamepads, das das Spiel sieht. Der Launcher gibt sie ihm beim Start als {0} mit; jeder Fork hat seine eigene. Klick auf eine Taste und drück dann die neue Taste, oder klick mit der Maustaste, die es sein soll.'
            keysFile = 'Gespeichert in {0}. Ein Spiel, das mit dieser Datei gestartet wurde, übernimmt Änderungen innerhalb einer halben Sekunde.'
            keysNoFile = 'Für diesen Fork noch nichts geändert: Das Spiel nimmt seine eigenen Standardtasten, und beim Start wird nichts übergeben. Die erste Änderung legt die Datei {0} an.'
            keysWide = 'Die Datei ist in UTF-16 gespeichert. So liest das Spiel sie nicht und nimmt seine Standardtasten; die nächste Änderung hier schreibt sie in UTF-8.'
            keysNone = 'Dieser Fork hat keine Tastenbelegung dieser Art: Sein Programm nennt {0} nicht, liest also keine Datei mit Tasten. Hier gibt es für ihn nichts einzustellen.'
            keysUpstream = 'Die festen Tasten von VIctory selbst, die ein Fork hat, solange er sie nicht ändert. Sie gelten nur, solange kein Controller angeschlossen ist; die Maus tut dabei nichts.'
            ctlGroups = 'Knöpfe|Steuerkreuz|Schultertasten, Sticks und Trigger|Linker Stick (gehen)|Rechter Stick (Kamera)'
            ctlNames = 'menu=Menü (Start)|view=Ansicht (Back)|a=A|b=B|x=X|y=Y|up=hoch|down=runter|left=links|right=rechts|lb=LB (linke Schultertaste)|rb=RB (rechte Schultertaste)|ls=LS (linken Stick drücken)|rs=RS (rechten Stick drücken)|lt=LT (linker Trigger)|rt=RT (rechter Trigger)|move_up=hoch|move_down=runter|move_left=links|move_right=rechts|look_up=hoch|look_down=runter|look_left=links|look_right=rechts'
            keyNames = '01=Linke Maustaste|02=Rechte Maustaste|04=Mittlere Maustaste|05=Maus-Seitentaste 1|06=Maus-Seitentaste 2|08=Rücktaste|09=Tab|0D=Eingabe|10=Umschalt|11=Strg|12=Alt|13=Pause|14=Feststell|1B=Esc|20=Leertaste|21=Bild auf|22=Bild ab|23=Ende|24=Pos1|25=← links|26=↑ hoch|27=→ rechts|28=↓ runter|2D=Einfg|2E=Entf|5B=Windows links|5C=Windows rechts|6A=Num *|6B=Num +|6D=Num -|6E=Num ,|6F=Num /|A0=Umschalt links|A1=Umschalt rechts|A2=Strg links|A3=Strg rechts|A4=Alt links|A5=Alt rechts'
            keyNone = 'keine'; keysWaiting = 'Taste drücken …'; keysFirst = 'erste Taste'; keysSecond = 'zweite Taste'
            keysFunction = 'Im Datei-Format heißt diese Funktion „{0}“.'
            keysCapTip = 'Klicken, dann die neue Taste drücken oder mit der gewünschten Maustaste hier in den Bereich klicken (jetzt: Code {0}).'
            keysTwice = 'Dieselbe Taste drückt auch: {0}. Beides geschieht dann zugleich.'
            keysPress = 'Drück jetzt die Taste für „{0}“ ({1}), oder klick mit der Maustaste hier in diesen Bereich. Esc und Tab sind dabei Tasten wie alle anderen; ein Klick außerhalb bricht ab.'
            keysClear = 'Keine Taste'; keysCancel = 'Abbrechen'
            keysMouse = 'Die Maus dreht die Kamera'; keysMouseTag = 'Sie drückt dann den rechten Stick, je schneller, desto weiter, und der Mauszeiger verschwindet im Spielfenster (Alt+Tab gibt ihn zurück). Aus: Der Zeiger bleibt frei, die Maustasten wirken weiter.'
            keysInvert = 'Y-Achse umkehren'; keysInvertTag = 'Maus nach oben schaut nach unten.'
            keysSensitivity = 'Empfindlichkeit (0,05 bis 20; üblich 1)'; keysSensitivityTip = 'Wie weit dieselbe Mausbewegung den Stick drückt: mit 2 doppelt so weit.'
            keysDeadzone = 'Mindestausschlag (0 bis 0,9; üblich 0,2)'; keysDeadzoneTip = 'Wie weit der Stick mindestens gedrückt wird, sobald sich die Maus überhaupt bewegt. Kleiner, wenn die Kamera bei der leisesten Bewegung springt; größer, wenn langsame Bewegungen sie nicht drehen.'
            keysDefaults = 'Standardbelegung'; keysDefaultsTip = 'Setzt alle Tasten und die Maus dieses Forks wieder auf das, was das Spiel ohne Datei nimmt (fragt vorher). Die anderen Forks behalten ihre.'
            keysFrom = 'Die Belegung eines anderen Forks übernehmen (als Kopie):'; keysFromTip = 'Kopiert die Belegung von „{0}“ ({1}) zu diesem Fork. Danach sind es zwei Dateien: Was du hier änderst, ändert die von „{0}“ nicht.'
            askKeysFromTitle = 'Die Belegung von „{0}“ übernehmen?'; askKeysFrom = 'Die Tasten und die Maus von „{1}“ werden durch eine Kopie der Belegung von „{0}“ ersetzt. Was du für „{1}“ belegt hast, ist danach weg.'; askKeysFromYes = 'Übernehmen'
            keysTaken = 'Die Belegung von „{0}“ ist zu „{1}“ kopiert.'
            askKeysTitle = 'Alles auf die Standardbelegung setzen?'; askKeys = 'Bei diesem Fork bekommt jede Funktion wieder ihre Standardtasten, und Maus, Empfindlichkeit, Y-Achse und Mindestausschlag ihre Standardwerte. Was du belegt hast, ist danach weg.'; askKeysYes = 'Auf Standard setzen'
            keysSaveFailed = '! Die Tastenbelegung ließ sich nicht nach {0} schreiben: {1}'
        }
        en = @{
            hForks = 'FORKS AND PROJECTS'; fReload = 'Reload the list'; fCheck = 'Check for updates'
            fLinkHint = 'Git link (https://…) or owner/name on GitHub'; fAdd = '+ Add'; fAddFolder = '+ Folder of my own…'
            colProject = 'PROJECT'; colState = 'STATE'; colTheirs = 'PORTWATCH'; colMine = 'AVG FPS HERE'; colTime = 'PLAYED'
            stInstalled = '● installed'; stLocal = '● own folder'; stAvailable = '○ available'; stUpdate = '● update'; stNotBuilt = '● not built'; stUsed = '▶ in use'
            fSourceLive = 'List: PortWatch (portwatch-vi.xyz), as of {0}. The projects are their authors'' work; what is said of them is their own or PortWatch''s.'
            fSourceCached = 'List: PortWatch, kept from {0} (cannot be reached now: {1}).'
            fSourceNone = 'PortWatch''s list is not loaded ({0}). Mostly something then stands between this PC and portwatch-vi.xyz: a proxy, a security program or a filter in the network. Folders of your own and Git links work all the same.'; fSourceLoading = 'Loading PortWatch''s list …'; fNever = 'never fetched'
            hTools = 'TOOLS TO BUILD WITH'; toolMsvc = 'C++ build tools'; fTools = 'Commands for what is missing'
            fToolsTip = 'Shows the winget commands for what is missing and puts them on the clipboard; the launcher itself installs nothing: {0}.'
            noWinget = 'There is no winget on this computer: please install Git, Rust (rustup) and the "Build Tools for Visual Studio" (C++ workload) by hand.'; toolsCommands = '{0} command(s) on the clipboard; run them yourself in a console; another click here looks again afterwards:'; planRelease = '{0}: this project has no source to build, only ready-made versions. Use "Get the ready-made version".'; planUnknown = '{0}: the build needs a program the launcher does not start. Run it yourself: {1}'
            hInstall = 'INSTALL FOLDER'; pickInstall = 'The folder projects are downloaded into and built in (several GB a project)'
            pickFolder = 'The folder of a fork (with target\…\victory.exe in it, or the folder with victory.exe); a Palmline folder (with palmline.exe or target\…\palmline.exe in it) works too'
            dNone = 'Pick a project on the left.'
            dTab_overview = 'Overview'; dTab_general = 'General'; dTab_settings = 'Settings'
            ovNone = 'PortWatch says nothing of this entry (a folder or a link of your own).'
            ovSteps = 'Loads|Boots|Menu|World|Playable'; ovHow = 'HOW FAR IT IS'; ovStory = 'Story progress'; ovRender = 'Picture'; ovStability = 'Stability'; ovFps = 'Frame rate'; ovFpsSaid = '{0} fps'; ovPercent = '{0} %'
            ovGood = 'WHAT WORKS'; ovBad = 'WHAT DOES NOT YET'; ovBased = 'Built on: {0}'; ovAssessed = 'Assessed on {0}'; ovActivity = '{0} commits in 7 days'; ovIssues = '{0:n0} open issues'; ovForks = '{0:n0} forks'
            ovSource = 'State and assessment: PortWatch (portwatch-vi.xyz). What is said is PortWatch''s or the project''s own, not the launcher''s.'
            bOnly = '⬇  Download only'; bOnlyTip = 'Fetches the source without building it: to look at it before its code runs here. "Build again" builds it afterwards.'
            bRelease = '⬇  Get the ready-made version ({0})'; bReleaseTip = 'Downloads the program the project itself publishes ready-built ({0}, {1:n1} MB). Neither Git nor Rust nor the C++ build tools are needed for it.'
            askReleaseTitle = 'Get the ready-made version of "{0}"?'; askReleaseYes = 'Download'
            askRelease = 'The ready-made program ({1}, {2:n1} MB) is downloaded from{4}{3}{4}It was built by the project itself, not on this computer from the source you can read; when started it runs here with your rights.{4}{4}Go on only if you trust the project.'
            askSums = 'After the download the file is compared with the release''s checksum list {0}; both values are shown.'
            stepSums = 'Fetch the checksum list {0}'
            sumsOk = '✓ {0}: SHA-256 of the file {1} · in {2}: {3} – the same.'
            sumsBad = '✗ {0}: SHA-256 of the file {1} · in {2}: {3} – different. Not installed; "Try the download again" fetches the file once more.'
            sumsNoEntry = '{0} names no checksum for {1}.'
            sumsFailed = 'The checksum list {0} did not arrive; the file is checked only by what else there is.'
            askSha = 'SHA-256 as GitHub names it: {0}';askInstaller = 'This is an installer: the launcher only downloads and checks it, it never runs it. You start it yourself.'; installerSaved = '{0}: installer downloaded to {1} (SHA-256 {2}). The launcher does not run it; start it yourself if you trust the project.'
            stepRelease = 'Get the ready-made version: {0}'; releaseDone = '{0}: version {1} is in {2}.'; releaseBad = 'The downloaded file does not have the checksum GitHub names for it: it was not taken.'; releaseNone = 'No program was found in the downloaded file.'
            askUnverifiedTitle = 'Install "{0}" without a checksum?'; askUnverifiedYes = 'Install unverified'
            askUnverified = 'The release names no checksum for {0}. So the launcher cannot check that the downloaded file is the one the project published.{1}{1}If it is installed all the same, its SHA-256 is said in the lines afterwards and kept in the install record, to compare by hand.'
            releaseSha = 'Taken unverified (GitHub names no checksum). SHA-256 of the downloaded file: {0}'
            releaseKept = 'The version before it is in {0}; "Back to the previous version" brings it back.'
            releaseFailed = 'The ready-made version was not installed: {0} What was installed before is in its place, as it was.'
            releaseUnsafe = 'the archive has an entry that would land outside its folder ({0}).'
            bBack = '↩  Back to the previous version'; bBackTip = 'Swaps the installed ready-made version for the one before it ({0}). The present one stays beside it, so the swap can be made again.'; bBackNone = 'There is no previous version beside it (one is kept when a ready-made version is installed over another).'
            backDone = '{0}: version {1} again. The one it replaced is in {2}.'; backFailed = 'The previous version could not be brought back: {0} Nothing was changed.'; backUnknown = 'unknown'
            dRelease = 'The project''s ready-made version {0} (not built here).'; dSize = 'Takes up: {0}'; dSizeCache = 'shader cache: {0}'; dSizing = 'Counting the room it takes …'; dGb = '{0:n1} GB'; dMb = '{0:n0} MB'
            dBranch = 'branch {0}'; dStars = '★ {0:n0}'; dPushed = 'last changed {0}'; dVerified = '✓ verified by PortWatch'; dSelf = 'the project''s own account'; dGpu = 'made for {0}'
            dTheirs = 'PortWatch says {0} fps'; scores = 'loads|boots|menu|world|playable|story|picture|stability'
            hMine = 'MEASURED ON YOUR PC'; mineNone = 'No session through this launcher yet. It is measured as soon as you start this fork here.'
            mineAll = '{0:n1} fps on average of {1:n0} readings · last {2:n1} fps · played {3} · last played {4}'
            mineRun = '{0:n1} fps avg · {1}'; mineReset = 'Reset the readings'; mineNote = 'Every frame rate the runtime says counts, menus, videos and loading screens too. By the settings it was started with:'
            hState = 'STATE'; dAt = 'Folder: {0}'; dCommit = 'at {0} · built {1}'; dCommitV = 'version {0} (at {1}) · built {2}'; dNotHere = 'Not downloaded.'; dNoProgram = 'Downloaded, not built yet.'; dNewer = 'A newer version is there ({0}).'; dProgram = 'Program: {0}'
            hSettings = 'THIS FORK''S SETTINGS'; sBranch = 'Branch (empty: the project''s)'; sBuild = 'Build commands (empty: automatic; several with ; between)'; sBuildAuto = 'automatic: {0}'
            sArgs = 'More arguments for its start'; sArgsHas = 'Its start also has: {0}'; sArgsNone = ''
            sSwitches = 'More switches (NAME=value; …)'
            bDownload = '⬇  Download'; bUpdateOnly = '⟳  Update'
            bDownloadTip = 'This project supplies a file apart from its source: it is downloaded, but built only once its own script has made that file ready.'
            bInstall = '⬇  Download and build'; bUpdate = '⟳  Update and build'; bBuild = 'Build again'; bUse = 'Use'; bPlay = '▶  Start'
            bFolder = 'Open folder'; bWeb = 'Project page'; bFork = 'Fork on GitHub'; bRemove = 'Take off the list'; bUninstall = 'Uninstall'; bPin = '☆ Star'; bPinned = '★ Starred'
            bUpdateTip = 'Fetches the newest version and builds it. The version before is remembered: "Back to the version before" leads there. Changes of your own in the launcher''s copy are never thrown away: they are saved as a patch first, and where one stands in the new version''s way the update stops (for work of your own: "Folder of my own").'
            askInstallTitle = 'Download and build "{0}"?'
            askInstall = 'The project is downloaded from{2}{1}{2}and built on this computer. While that happens and when it is started, this project''s code runs here, with your rights.{2}{2}Go on only if you trust the project.'
            askMoved = 'Why from there: the GitHub repository {0} says in its README that its code and releases are on {1} ("{2}").'
            dMoved = 'Code and releases come from {1}: the GitHub repository {0} does not hold them and says in its README: "{2}". So the launcher fetches the source and the ready-made version from there (by https only, with the same checks as on GitHub).'
            dMovedOff = 'Its README says the code is on {0}; you chose to stay with the GitHub repository.'
            dHost = 'Not on GitHub but on {0} ({1}). The source and ready-made versions come from there, by https only.'
            host_gitea = 'Gitea/Forgejo'; host_gitlab = 'GitLab'
            dGone = 'GitHub says this repository does not exist (any more): deleted, made private or renamed. It cannot be downloaded; the launcher asks for no sign-in.'
            dTakedown = 'GitHub has blocked this repository for legal reasons (HTTP 451, after a DMCA notice, for instance). It can no longer be downloaded.'
            stGone_takedown = '✕ blocked'; stGone_missing = '✕ deleted'; tagGone = 'no longer available'; goneRowKept = 'your copy here stays usable'
            goneWhy_takedown = 'blocked (DMCA, HTTP 451)'; goneWhy_missing = 'deleted, private or renamed (HTTP 404)'
            goneFrom_check = 'The launcher learned this when it last looked ({0}).'; goneFrom_fetch = 'The launcher noticed this when a download failed on {0}.'
            goneFrom_portwatch = 'PortWatch''s list says so.'; goneFrom_list = 'The launcher''s own list says so.'
            goneKeep = 'Your copy on this PC stays fully usable: starting it, its settings and a new build from the copy all still work. Only downloading and updating do not any more.'
            goneOff = 'No longer available: {0}'
            goneNoFetch = '{0} is no longer available, {1}. Nothing is downloaded or updated. A copy on this PC can still be started and built again.'
            goneSkip = '{0}: no longer available, {1}. Not asked for updates.'
            goneSaid = '{0} is no longer available, {1}. The list shows this from now on; downloading and updating are no longer offered for it.'
            bMovedOff = 'Stay with the GitHub repository'; bMovedOffTip = 'Fetches the source and ready-made versions from {0} on GitHub again instead of the place its README names.'
            bMovedOn = 'Follow to {0}'; bMovedOnTip = 'Fetches the source and ready-made versions from {0}, as the GitHub repository''s README says.'
            movedStay = '{0}: the source and ready-made versions come from {1} on GitHub again.'; movedFollow = '{0}: the source and ready-made versions come from {1}.'
            askInstallYes = 'Download and build'; askNo = 'Cancel'
            askUninstallTitle = 'Uninstall "{0}"?'
            askUninstall = 'The folder{2}{0}{2}with the downloaded and built project is deleted. Readings and saves stay.'
            askUninstallYes = 'Delete'
            stepClone = 'Download: {0}'; stepFetch = 'Fetch the new version: {0}'; stepReset = 'Set to the new version: {0}'; stepBuild = 'Build: {0}'; stepLs = 'Check for updates: {0}'; stepWinget = 'Install: {0}'; stepDelete = 'Delete: {0}'
            toolsMissing = 'To download and build, this is still missing: {0}. Bottom left: "Install what is missing".'
            badLink = 'That is not a Git link the launcher takes (https://… or owner/name).'; noProgramIn = 'There is no built program in {0} (neither under target\ nor in the folder itself).'
            stepPlan = 'Reading how {0} is built'; planSaid = 'This is how it is built: {0}'; planNone = '{0}: the launcher finds nothing to build this project with (no Cargo project and no build instructions it can read).'
            builtOther = '{0} is built: {1}. That is a runtime with a program of its own (no victory.exe); the launcher starts it by its own command.'
            dOther = 'A runtime with a program of its own (no victory.exe). It is started by its own command; its options are under SETTINGS once it is in use.'
            toolPython = '○ Python (only for some projects)'; flagTip = 'A switch of this project''s start: a click puts it in or takes it out.'; choiceTip = 'A choice this project''s start knows. A click sets it, a second one takes it out again; with none the project''s own value holds ({0}).'; choiceUsual = '{0} (usual)'
            folderThere = 'The folder {0} is there already and is not a Git clone: please choose another install folder or move it away.'
            upToDate = '{0}: up to date.'; newerSaid = '{0}: a newer version is there ({1}).'; forkUsed = 'In use: {0}'; builtSaid = '{0} is built: {1}'; builtNot = '{0}: the build went through, but no program came of it that the launcher can start.'
            hHelpers = 'WHAT THIS FORK ALSO NEEDS'; helpersSay = 'The fork''s own scripts that make something ready which is not in its source (a file supplied apart, a card maker''s files for DLSS). Some have to run before the build. Each runs in a window of its own and says there what it does.'
            stPrep = '● needs a step first'
            dNeeds = 'Missing before a build: {0}. The fork supplies that apart from its source.'; dNeedsHelp = 'Its script for it is under "What this fork also needs"; then "Build again".'
            needsTip = 'It can be built only once the missing file is there (see STATE).'
            needsSaid = '{0} is downloaded but not built yet: {1} is missing. The fork supplies that apart from its source.'
            needsHelpers = 'It brings for that: {0}. Run it under "What this fork also needs", then "Build again".'
            buildHint = 'The build failed. Some forks need a step of their own first; this one brings: {0}. Run it on the FORKS tab under "What this fork also needs", then "Build again".'
            mark_dlss = 'DLSS'; mark_fg = 'FRAME GEN · NVIDIA'; mark_fsrfg = 'FRAME GEN · AMD FSR 3'
            markShort_dlss = 'DLSS'; markShort_fg = 'FG · NVIDIA'; markShort_fsrfg = 'FG · AMD'
            markTip_dlss = 'NVIDIA''s upscaler DLSS. Needs a GeForce RTX.'
            markTip_fg = 'DLSS frame generation: NVIDIA''s frames in between. Needs a GeForce RTX 40 or 50 (more than 2× only an RTX 50).'
            markTip_fsrfg = 'FSR 3 frame generation: AMD''s frames in between, which run on any maker''s cards (AMD Radeon, Intel Arc, GeForce), 2× at most.'
            markSure = 'Found in this fork''s built program.'; markSaid = 'By what PortWatch says of it; the launcher knows for sure only once the fork is built.'
            markNone = 'No DLSS and no frame generation in this fork.'
            toolsAgain = 'Looked for the tools again.'; inUse = 'This fork is in use at the moment.'
            hNet = 'NETWORK (OPTIONAL)'; netBlock = 'Block network access (administrator)'; netUnblock = 'Remove the block'
            netSay = 'A start never needs this. "Block" makes two rules of Windows Firewall (incoming and outgoing) that cut exactly this one program off from the network: {0}. Windows asks for an administrator''s rights for it once. A fork that fetches files of its own while it runs (a card maker''s DLSS files, for instance) is then cut off from them. The rules hold for this one path only: a build in another place, or a program of another name, is not blocked.'
            netBlockTip = 'Asks for an administrator''s rights and makes two firewall rules for this one program path only. A fork that fetches files while it runs is cut off from them afterwards.'
            netUnblockTip = 'Removes the rules this launcher made for this program (asks for an administrator''s rights).'; netNotOurs = 'There are no rules of this launcher for this program.'
            netReading = 'Reading the rules of Windows Firewall …'
            knownMissing = 'The launcher''s own list (launcher-forks.json) is not beside its scripts: the built-in one is used.'
            knownBroken = 'The launcher''s own list (launcher-forks.json) cannot be read ({0}): the built-in one is used.'
            knownSkipped = '{0} entries of the launcher''s own list (launcher-forks.json) were left out: they cannot be read.'
            ovKnown = 'This entry is in the launcher''s own list; PortWatch does not name it.'
            tagRec = 'RECOMMENDED'; tagRecTip = 'Recommended for this PC: {0}.'; tagPin = 'PINNED · {0}'; tagPinTip = 'Pinned to {0}.'
            dRec = '✓ Recommended for this PC: {0}.'; recSource = 'What the launcher''s own list says of this project was compared with the last PC check. A recommendation, not a promise.'
            recGpu = 'made for {0} (your card: {1})'; recVram = 'from {0:n0} GB of card memory (yours: {1:n0} GB)'; recVramMost = 'for cards of up to {0:n0} GB (yours: {1:n0} GB)'; recRam = 'from {0:n0} GB of memory (here: {1:n0} GB)'; recBuild = 'from Windows build {0} (here: {1})'
            dHints = 'The launcher''s list says: {0}.'; hintGpu = 'made for {0}'; hintVram = 'from {0:n0} GB of card memory'; hintVramMost = 'for cards of up to {0:n0} GB'; hintRam = 'from {0:n0} GB of memory'; hintBuild = 'from Windows build {0}'
            dPin = 'Pinned to {0}.'; dPinKnown = 'Pinned to {0} by the launcher''s own list.'; dPinSha = 'The downloaded file must have this SHA-256: {0}'
            dPinTag = 'The pin holds for the ready-made version; a build from the source follows the branch.'; dPinCommit = 'Download and Update set the copy to exactly this commit; no ready-made version is offered meanwhile.'
            dPinOther = 'Installed is {0}, not the pinned version.'
            dPinBad = '✗ This project''s pin cannot be read. Until then nothing is downloaded or built for it: leave the pin or put it right.'
            bPinVersion = 'Pin this version ({0})'; bPinState = 'Pin this version'
            bPinVersionTip = 'Keeps the project at the ready-made version that is installed now. Its file and that file''s SHA-256 are taken from the install record; the next download has to be exactly that file.'
            bPinStateTip = 'Keeps the project at the commit its copy is at now: Update sets the copy to exactly that commit, and only that commit is built.'
            bUnpinBranch = 'Follow the branch again'; bUnpinRelease = 'Follow the latest version again'; bUnpinTip = 'Leaves the pin to {0}. What is installed stays as it is.'
            bPinKnown = 'Pin as the list does ({0})'; bPinKnownTip = 'Takes the version again that the launcher''s own list pins this project to.'
            pinSet = '{0}: pinned to {1}.'; pinSetSha = '{0}: pinned to {1}. The file {2} must have the SHA-256 {3} when it is downloaded.'
            pinNoRecord = '{0}: pinned to {1}. This version''s install record names no file with a SHA-256: a download is checked as without a pin.'
            pinNoCommit = '{0}: the commit of the copy cannot be read (Git is missing, or the folder is not a Git clone). Nothing was pinned.'
            pinNoVersion = '{0}: the installed version has no name it could be pinned to. Nothing was pinned.'
            pinGone = '{0}: the pin was left.'; pinAgain = '{0}: pinned again as in the launcher''s list ({1}).'
            pinUnreadable = '{0}: this project''s pin cannot be read. Nothing is downloaded or built until the pin is left or put right.'
            pinBad = 'The downloaded file {0} does not have the pinned checksum: it was neither unpacked nor taken. Pinned: {1}. Downloaded: {2}. Either the project has replaced the file, or the download is damaged. What was installed before is in its place, as it was.'
            pinOk = 'The downloaded file has the pinned SHA-256.'
            bReleasePin = '⬇  Get the pinned version ({0})'; bReleasePinTip = 'Downloads the ready-made version {0} the project is pinned to ({1}). Before anything is unpacked the file is compared with the pinned SHA-256.'
            bReleasePinTipNone = 'Downloads the ready-made version {0} the project is pinned to ({1}). No SHA-256 is pinned for it: it is checked as without a pin.'
            askReleasePin = 'The ready-made program ({1}, version {2}) is downloaded from{4}{3}{4}It was built by the project itself, not on this computer from the source you can read; when started it runs here with your rights.{4}{4}{5}{4}{4}Go on only if you trust the project.'
            askPinChecked = 'The project is pinned to this version. Before anything is unpacked the file is compared with the pinned SHA-256 ({0} …); if it differs, nothing is installed.'
            askPinUnchecked = 'The project is pinned to this version; no SHA-256 is pinned for it.'
            stepPinFetch = 'Fetch the pinned commit: {0}'; stepPinReset = 'Set to the pinned commit: {0}'; stepPinCheck = 'Check the pinned commit: {0}'
            pinAt = '{0}: the copy is at the pinned commit {1}.'
            pinNotThere = '{0}: the copy is not at the pinned commit {1} but at {2}. It is not built. "Update" sets it to that commit; "Follow the branch again" leaves the pin.'
            pinNoFetch = '{0}: the project''s repository did not give the pinned commit {1}.'
            pinKept = '{0}: pinned to {1}, not checked for updates.'
            hPin = 'Pinned: {0} to {1}'; hUnpin = 'Pin left: {0}'
            sBuildKnown = 'from the launcher''s list: {0}'
            w10NoAgility = 'Windows before 11 24H2: there is no D3D12Core.dll at {0}, neither in the program''s folder nor one folder below. The runtime needs a newer Direct3D 12 than this Windows has (Microsoft''s Agility SDK), in a folder beside its program. The launcher does not fetch or copy that file.'
            w10Helper = 'The fork brings for that: {0} (under "What this fork also needs").'
            w10Open = 'Windows before 11 24H2: no D3D12Core.dll (Agility SDK) lies beside this fork''s program, where the runtime needs it. More with the fork on the FORKS tab.'
            mineLast = 'Last session: median {0:n1} fps · 5 % low {1:n1} · worst {2:n1}'
            mineRunLast = 'last: median {0:n1} · 5 % low {1:n1} · worst {2:n1}'
            programChanged = '⚠ This fork''s program is no longer the file the launcher wrote down when it installed or built it: {0}. A virus scanner may have changed it, a build may be unfinished, or it was built anew outside the launcher.'
            programGone = '⚠ This fork''s program is missing: {0}. It was there when it was installed or built. A virus scanner may have removed it (look into its quarantine), or a build is unfinished.'
            askProgramTitle = 'The program of "{0}" has changed. Start anyway?'
            askProgram = '{0}{1}{1}is no longer the file the launcher wrote down when it installed or built this fork: its SHA-256 is another one now.{1}{1}A virus scanner may have changed it, a build may be unfinished, or you built it anew yourself outside the launcher. The launcher repairs nothing.{1}{1}"Take as the new state" writes the file down as it is now, and starts: the right thing after a build of your own.{1}"Start anyway" starts without writing anything down, and asks again at the next start.'
            askProgramYes = 'Start anyway'; askProgramNo = 'Do not start'; askProgramTake = 'Take as the new state'
            askGoneTitle = 'The program of "{0}" is missing. Start anyway?'
            askGone = '{0}{1}{1}was there when the launcher installed or built this fork, and is not there now. A virus scanner may have removed it (look into its quarantine), or a build is unfinished.{1}{1}A start will most likely fail. The launcher repairs nothing: install or build the fork again on the FORKS tab.'
            programTaken = 'The program''s present state is written down as the new one: {0}'; programNotStarted = 'Not started.'
            bSubmodules = 'Fetch submodules'; stepSubmodules = 'Fetch submodules: {0}'
            bSubmodulesTip = 'This project takes in other repositories as submodules, and these folders of them are still empty: {0}. Fetches them into the project''s folder with "git submodule update --init --recursive". Nothing is built by that.'
            dSubmodules = '⚠ Empty submodules: {0}. The project takes in these repositories, and a download does not bring them; a build then mostly fails at a missing file. "Fetch submodules" fetches them.'
            submodulesDone = '{0}: the submodules are there. Nothing was built: "Build again" does that.'
            submodulesStill = '{0}: Git went through, but these folders are still empty: {1}. Probably the project''s .gitmodules names them without their being entered as submodules in its commit; only the project can put that right.'
            submodulesFailed = '{0}: the submodules were not fetched (see the lines above). If Git names a folder without an address or without an entry there, the project''s .gitmodules does not fit its commit: only the project can put that right.'
            bRetry = '⟳  Try the download again'
            bRetryTip = 'The last download of {0} failed. Fetches the same file again from {1} and checks it as the first time: a file with another checksum is refused again. It is not asked about a second time.'
            faultSubmodules = 'Probably this project''s submodules are missing: it takes in other repositories whose folders are still empty. Press "Fetch submodules" with the project on the FORKS tab, then "Build again".'
            faultLinker = 'Probably the C++ build tools of Visual Studio or their linker (link.exe) are missing: Rust and CMake build with them under Windows. Press "Install what is missing" at the bottom left of the FORKS tab (or add the workload "Desktop development with C++" in the Visual Studio Installer), then "Build again".'
            faultToolchain = 'Probably Rust is missing, or the version of Rust this project asks for (a toolchain or a target of rustup). If cargo is missing altogether, press "Install what is missing" on the FORKS tab; otherwise run in a terminal in the project''s folder what rustup suggests in the lines above (mostly "rustup toolchain install" or "rustup target add …"), then "Build again".'
            faultDisk = 'Probably the drive is full: a build needs several GB, in the project''s folder and in your user folder (.cargo). Make room, or choose an install folder on another drive at the bottom of the FORKS tab, then try again.'
            faultNetwork = 'Probably a network problem: Git, cargo or the download did not reach their server or lost the connection (GitHub, crates.io). Check the connection, proxy, VPN and security program and try again.'
            faultPath = 'Probably a path is too long: Windows takes only 260 signs without more ado, and a build makes deeply nested folders. Choose a short install folder at the bottom of the FORKS tab (D:\vi, say) and download the project there anew; or turn on long paths in Windows and set "git config --global core.longpaths true" for Git.'
            faultLocked = 'Probably another program holds a file open that the build wants to replace: the fork''s program, still running somewhere, or a security program that is checking it at the moment. Close the program or wait a little, then "Build again".'
            faultLockedRuns = 'Probably the build cannot replace the fork''s program because it is still running: {0} is open at the moment. End the runtime (on the PLAY tab: "end it" beside the line that says it runs), then "Build again".'
            bBefore = '↩  Back to the version before'; stepBefore = 'Back to the version before: {0}'
            bBeforeTip = 'Sets the copy to the commit it was at before the last update again ({0} · {1}) and builds it anew. It asks first. The present commit is remembered: the same button then leads to it again.'
            dBefore = 'Before it: {0} · {1}. "Back to the version before" leads there.'
            dBeforePinned = 'The version before ({0}) is remembered. Going back to it is not offered while the project is pinned to {1}: for that, "Follow the branch again" first.'
            dNewsBefore = 'The version before ({0}) is newer than this one.'
            askBeforeTitle = 'Set "{0}" back to the version before?'; askBeforeYes = 'Go back and build'
            askBefore = 'The copy is at{5}{1} · {2}{5}{5}and is set back to{5}{3} · {4}{5}{5}It is built anew afterwards. The present commit is remembered: "Back to the version before" then leads to it again.{5}{5}Changes of your own in the copy are not thrown away: they are saved as a patch first, and where one stands in the way, nothing is changed.'
            keepUnread = '{0}: the state of the copy cannot be read (Git names neither its commit nor its changes). It is not touched: nothing was changed.'
            keepPatch = '{0}: the copy has changes of your own that are in no commit (files: {1:n0}): {2}. They are not thrown away. Saved as a patch in: {3}'
            keepNoPatch = '{0}: the copy has changes of your own ({2}), and the patch of them could not be written to {1}. Without that safeguard it is not touched: nothing was changed.'
            keepUntracked = '{0}: files in the copy that Git does not know stay where they are: {1}.'
            keepKept = '{0}: your changes are still in the files; a build takes them in.'
            keepBlocked = '{0}: Git did not set the copy, because something of yours stands in the way (the lines above name the file). Nothing was changed: the copy and your changes are as they were. Move the file out of the way yourself, or undo your change to it, then try again; for work of your own on the source there is "Folder of my own".'
            keepPatchAt = 'The safeguard of your changes is in {0} ("git apply" puts them back).'
            updateSame = '{0}: there was nothing new: the copy is still at {1}.'
            updateDone = '{0}: the copy is at {2} now (before: {1}). The version before is remembered: "Back to the version before" leads there.'
            beforeDone = '{0}: the copy is at {1} · {2} again. The commit it went back from ({3}) is remembered: the same button leads there again.'
            newsHead = 'What is new (from {0} to {1}, commits: {2:n0}):'
            newsHeadCut = 'The newest commits up to {1} (the commit {0} is not in the history that was fetched: further back, or on another branch):'
            newsLine = '   · {0}'; newsMore = '   … and {0:n0} more.'; newsMoreCut = '   … and {0:n0} more, as far as the history was fetched.'
            hForkUpdate = 'Fork updated: {0}, from {1} to {2}'; hForkBack = 'Back to the version before: {0}, from {1} to {2}'
            hNews = 'New ({0:n0}): {1}'; hNewsCut = 'The newest commits there: {1}'; hNewsMore = ' … and {0:n0} more'
            dTab_keys = 'Keyboard & mouse'; hKeys = 'KEYBOARD AND MOUSE'; hKeysMouse = 'MOUSE'
            keysNotHere = 'Whether this fork reads key bindings, the launcher sees from its program once that is here (download and build it, or fetch a ready-made version).'
            keysSay = 'This fork reads key bindings: the keyboard and the mouse press the buttons of a gamepad the game sees. The launcher hands them to it at its start as {0}; each fork has its own. Click a key, then press the new key, or click with the mouse button it is to be.'
            keysFile = 'Saved in {0}. A game that was started with this file takes changes within half a second.'
            keysNoFile = 'Nothing changed for this fork yet: the game takes its own default keys, and nothing is handed over at the start. The first change makes the file {0}.'
            keysWide = 'The file is saved as UTF-16. The game does not read it so and takes its default keys; the next change here writes it as UTF-8.'
            keysNone = 'This fork has no key bindings of this kind: its program does not name {0}, so it reads no file of keys. There is nothing to set here for it.'
            keysUpstream = 'The fixed keys of VIctory itself, which a fork has as long as it does not change them. They hold only while no controller is connected; the mouse does nothing then.'
            ctlGroups = 'Buttons|D-pad|Bumpers, stick clicks and triggers|Left stick (move)|Right stick (camera)'
            ctlNames = 'menu=Menu (Start)|view=View (Back)|a=A|b=B|x=X|y=Y|up=up|down=down|left=left|right=right|lb=LB (left bumper)|rb=RB (right bumper)|ls=LS (left stick click)|rs=RS (right stick click)|lt=LT (left trigger)|rt=RT (right trigger)|move_up=up|move_down=down|move_left=left|move_right=right|look_up=up|look_down=down|look_left=left|look_right=right'
            keyNames = '01=Left mouse button|02=Right mouse button|04=Middle mouse button|05=Mouse side button 1|06=Mouse side button 2|08=Backspace|09=Tab|0D=Enter|10=Shift|11=Ctrl|12=Alt|13=Pause|14=Caps Lock|1B=Esc|20=Space|21=Page Up|22=Page Down|23=End|24=Home|25=← left|26=↑ up|27=→ right|28=↓ down|2D=Insert|2E=Delete|5B=Left Windows|5C=Right Windows|6A=Num *|6B=Num +|6D=Num -|6E=Num .|6F=Num /|A0=Left Shift|A1=Right Shift|A2=Left Ctrl|A3=Right Ctrl|A4=Left Alt|A5=Right Alt'
            keyNone = 'none'; keysWaiting = 'Press a key …'; keysFirst = 'first key'; keysSecond = 'second key'
            keysFunction = 'In the file this function is named "{0}".'
            keysCapTip = 'Click, then press the new key, or click in this area with the mouse button it is to be (now: code {0}).'
            keysTwice = 'The same key also presses: {0}. Both then happen at once.'
            keysPress = 'Press the key for "{0}" ({1}) now, or click in this area with the mouse button. Esc and Tab are keys like any other here; a click outside cancels.'
            keysClear = 'No key'; keysCancel = 'Cancel'
            keysMouse = 'The mouse turns the camera'; keysMouseTag = 'It then pushes the right stick, further the faster it moves, and the cursor is hidden in the game''s window (Alt+Tab gives it back). Off: the cursor stays free; the mouse buttons keep working.'
            keysInvert = 'Invert the Y axis'; keysInvertTag = 'Moving the mouse up looks down.'
            keysSensitivity = 'Sensitivity (0.05 to 20; usual 1)'; keysSensitivityTip = 'How far the same mouse movement pushes the stick: with 2, twice as far.'
            keysDeadzone = 'Dead zone (0 to 0.9; usual 0.2)'; keysDeadzoneTip = 'The least push the stick gets when the mouse moves at all. Lower it if the camera jumps at the slightest movement; raise it if slow movement does not turn it.'
            keysDefaults = 'Default bindings'; keysDefaultsTip = 'Sets every key and the mouse of this fork back to what the game takes without a file (asks first). The other forks keep theirs.'
            keysFrom = 'Take over the bindings of another fork (as a copy):'; keysFromTip = 'Copies the bindings of "{0}" ({1}) to this fork. They are two files then: what you change here does not change those of "{0}".'
            askKeysFromTitle = 'Take over the bindings of "{0}"?'; askKeysFrom = 'The keys and the mouse of "{1}" are replaced by a copy of the bindings of "{0}". What you bound for "{1}" is gone afterwards.'; askKeysFromYes = 'Take over'
            keysTaken = 'The bindings of "{0}" were copied to "{1}".'
            askKeysTitle = 'Set everything back to the default bindings?'; askKeys = 'For this fork, every function gets its default keys again, and the mouse, sensitivity, Y axis and dead zone their default values. What you bound is gone afterwards.'; askKeysYes = 'Set to default'
            keysSaveFailed = '! The key bindings could not be written to {0}: {1}'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}
# (The question at Play where a newer version of the fork in use is known: Confirm-ForkUpdate.)
foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            updAskTitle = 'Es gibt ein Update für {0} ({1} → {2})'
            updAskText = 'Neu ist {2}, hier ist noch {1} installiert. Du kannst gleich spielen oder dir zuerst das Update holen.'
            updHow_release = '„Update holen“ lädt die neue Version wie der Tab FORKS (mit seiner Rückfrage). Danach einfach noch einmal „Spiel starten“ drücken.'
            updHow_source = '„Update holen“ holt den neuen Stand und baut ihn wie der Tab FORKS. Danach einfach noch einmal „Spiel starten“ drücken.'
            updHow_package = '„Update holen“ lädt das neue Paket (mit seiner Rückfrage); danach startet der Launcher neu.'
            updAskWhere = '„Nicht mehr fragen“ lässt sich unter Einstellungen → Spielstart wieder einschalten.'
            updAskPlay = 'Trotzdem spielen'; updAskGet = 'Update holen'; updAskNever = 'Nicht mehr fragen'
            updSkipped = 'Gestartet ohne das Update auf {1}: Für {0} {1} kommt die Frage nicht wieder, erst bei einer neueren Version.'
            updNever = 'Vor dem Spielen fragt der Launcher nicht mehr nach Updates. Wieder einschalten: Einstellungen → Spielstart.'
            updQueued = 'Das Update von {0} läuft. Wenn es fertig ist, noch einmal „Spiel starten“ drücken.'
            updNoFile = 'Für {0} ist gerade keine Datei des Updates bekannt: Der Tab FORKS zeigt, was es gibt.'
            updSwitch = 'Vor dem Spielen nach Updates fragen'
            updSwitchTag = 'Weiß der Launcher von einer neueren Version des Forks als der hier, fragt er vor dem Spielen kurz nach: trotzdem spielen, Update holen oder nicht mehr fragen. „Trotzdem spielen“ gilt für diese eine Version. Er geht nach der letzten Suche nach Updates; beim Start fragt er dafür nichts im Netz.'
        }
        en = @{
            updAskTitle = 'There is an update for {0} ({1} → {2})'
            updAskText = '{2} is out, and {1} is still installed here. You can play right away or get the update first.'
            updHow_release = '"Get the update" downloads the new version as the FORKS tab does (with its question). Then just press "Start game" again.'
            updHow_source = '"Get the update" fetches the new state and builds it as the FORKS tab does. Then just press "Start game" again.'
            updHow_package = '"Get the update" downloads the new package (with its question); the launcher then starts again.'
            updAskWhere = '"Don''t ask again" can be turned back on under Settings → Game start.'
            updAskPlay = 'Play anyway'; updAskGet = 'Get the update'; updAskNever = 'Don''t ask again'
            updSkipped = 'Started without the update to {1}: for {0} {1} the question does not come again, only for a newer version.'
            updNever = 'The launcher no longer asks about updates before playing. To turn it back on: Settings → Game start.'
            updQueued = 'The update of {0} is running. Once it is done, press "Start game" again.'
            updNoFile = 'No file of the update is known for {0} right now: the FORKS tab shows what there is.'
            updSwitch = 'Ask about updates before playing'
            updSwitchTag = 'Where the launcher knows of a newer version of the fork than the one here, it asks briefly before playing: play anyway, get the update, or do not ask again. "Play anyway" holds for that one version. It goes by the last look for updates; nothing is asked of the network for it at the start.'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}

$script:catalogUrl = 'https://portwatch-vi.xyz/data/tracker.json'
$script:catalogFile = Join-Path $state 'portwatch.json'
$script:catalog = @(); $script:catalogGone = @{}; $script:catalogAt = '';$script:catalogError = ''; $script:fetch = $null; $script:fetched = [datetime]::MinValue
$script:pick = ''; $script:tools = $null; $script:forkParts = @{}; $script:forkTab = 'overview'
# (Looks that run beside the window: the latest release of a project, and the room a folder takes.)
$script:releaseAsk = $null; $script:sizeAsk = $null; $script:sizes = @{}

# ---- The launcher's own list, and what it says of a project ----
# launcher-forks.json beside this file: `schema` (1) and `forks`, a list of entries. An entry:
#   repo        owner/name on GitHub (or `url`: an https Git link of a project that is not there)
#   name        how it is called in the list (else the repository's name)
#   branch      the branch that is downloaded (else the project's own)
#   gpu         whose cards it is made for: "nvidia", "amd", "intel", one or several
#   minVramGb, maxVramGb, minRamGb, minBuild
#               what it needs: the card's memory from and up to, the PC's memory, Windows' build
#   needs       what it needs beyond those, as names, one or several: "rebar" (Resizable BAR:
#               its program wants the card's memory written directly; before a start of it the
#               launcher says what the PC check found of that, launcher-pc.ps1). A name this
#               launcher does not know is passed over.
#   note        a line said with the project (one text, or { "de": ..., "en": ... })
#   build       how it is built where its owner typed nothing (cargo ..., a .py, .ps1 or .cmd of
#               its own; several with ; between), in place of what the launcher would read
#   pin         the version it is held at: { "tag", "asset", "sha256" } of a release, or { "commit" }
#   gone        that it can no longer be downloaded: "takedown" (its host blocked it for legal
#               reasons, HTTP 451) or "missing" (deleted, made private or renamed away, HTTP 404).
#               The entry stays in the list, so that a copy that is here is still found and
#               started; it is marked "no longer available", and nothing of it is fetched
#               (Get-ForkGone). Another word is passed over.
# Fields it does not know are passed over. An entry that cannot be read as this (no plain
# repository, a value of another kind, a pin that is not whole) is left out, and how many were
# is said; a file that is no such table is not taken at all.
$script:knownFile = Join-Path $PSScriptRoot 'launcher-forks.json'
$script:knownSchema = 1
# (What stands in for a file that is missing or cannot be read: the launcher names no project by itself.)
$script:knownDefault = '{ "schema": 1, "forks": [] }'
$script:known = @(); $script:knownOf = @{}; $script:knownSaid = $null
$script:makerName = @{ nvidia = 'NVIDIA'; amd = 'AMD'; intel = 'Intel' }
# A pin as it is written (a table with `tag`, `asset` and `sha256`, or with `commit`), read:
# nothing where it names nothing; `bad` where what it names cannot be a pin (a commit that is
# not 40 signs of a checksum, a SHA-256 that is not 64, a tag or a file's name that is not a
# plain one, a commit and a release at once). A pin that cannot be read never counts as none.
function Read-Pin($p) {
    if ($null -eq $p) { return $null }
    $bad = @{ bad = $true; tag = ''; asset = ''; sha256 = ''; commit = '' }
    if ($p -isnot [Collections.IDictionary] -and $p -isnot [Management.Automation.PSCustomObject]) { return $bad }
    $t = ConvertTo-Table $p; $v = @{}
    foreach ($name in 'tag', 'asset', 'sha256', 'commit') {
        if ($null -eq $t[$name]) { $v[$name] = '' } elseif ($t[$name] -is [string]) { $v[$name] = $t[$name].Trim() } else { return $bad }
    }
    if (-not ($v.tag + $v.asset + $v.sha256 + $v.commit)) { return $null }
    if ($v.commit) {
        if ($v.tag -or $v.asset -or $v.sha256 -or $v.commit -notmatch '^[0-9a-f]{40}$') { return $bad }
        return @{ bad = $false; tag = ''; asset = ''; sha256 = ''; commit = $v.commit.ToLowerInvariant() }
    }
    if ($v.tag -notmatch '^[A-Za-z0-9][A-Za-z0-9._+-]*$' -or $v.tag.Contains('..')) { return $bad }
    if ($v.asset -and $v.asset -notmatch '^[A-Za-z0-9][A-Za-z0-9 ._+()-]*\.(exe|zip)$') { return $bad }
    if ($v.sha256 -and $v.sha256 -notmatch '^[0-9a-f]{64}$') { return $bad }
    @{ bad = $false; tag = $v.tag; asset = $v.asset; sha256 = $v.sha256.ToLowerInvariant(); commit = '' }
}
# One entry of the list as it is written, read; nothing where it cannot be read.
function Read-KnownEntry($f) {
    if ($f -isnot [Management.Automation.PSCustomObject]) { return $null }
    $has = { param($name) $null -ne $f.PSObject.Properties[$name] -and $null -ne $f.$name }
    # (A text: '' where it is not said, nothing where what is said is not a text.)
    $text = { param($name) if (-not (& $has $name)) { '' } elseif ($f.$name -is [string]) { $f.$name.Trim() } else { $null } }
    $e = @{ key = ''; name = ''; repo = ''; url = ''; branch = ''; gpu = @(); minVramGb = $null; maxVramGb = $null; minRamGb = $null; minBuild = $null; needs = @(); note = @{ de = ''; en = '' }; build = ''; pin = $null; gone = ''; at = 0 }
    $repo = & $text 'repo'; $url = & $text 'url'; $name = & $text 'name'; $branch = & $text 'branch'; $build = & $text 'build'; $gone = & $text 'gone'
    if ($null -eq $repo -or $null -eq $url -or $null -eq $name -or $null -eq $branch -or $null -eq $build -or $null -eq $gone) { return $null }
    # (That it can no longer be downloaded: "takedown" or "missing". Another word is passed over.)
    if ($gone.ToLowerInvariant() -in 'takedown', 'missing') { $e.gone = $gone.ToLowerInvariant() }
    if ($repo) {
        # (As PortWatch's are taken: a plain owner/name, and not a link beside it.)
        if ($url -or $repo -notmatch '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$' -or $repo.StartsWith('-') -or $repo.Contains('..')) { return $null }
        $e.repo = $repo; $e.key = $repo.ToLowerInvariant(); $e.url = "https://github.com/$repo.git"; $e.name = ($repo -split '/')[-1]
    } elseif ($url) {
        if ($url -notmatch '^https://[A-Za-z0-9.-]+(:\d+)?/[A-Za-z0-9_./~-]+$' -or $url.Contains('..')) { return $null }
        $e.url = $url; $e.key = ($url -replace '^https://', '' -replace '\.git$', '').ToLowerInvariant(); $e.name = ($e.key -split '/')[-1]
    } else { return $null }
    if ($name) { $e.name = $name.Substring(0, [math]::Min(60, $name.Length)) }
    if ($branch -and ($branch -notmatch '^[A-Za-z0-9_][A-Za-z0-9_./-]*$' -or $branch.Contains('..'))) { return $null }
    $e.branch = $branch
    if (& $has 'gpu') {
        foreach ($g in @($f.gpu)) {
            if ($g -isnot [string] -or -not $script:makerName.ContainsKey($g.Trim())) { return $null }
            $maker = $g.Trim().ToLowerInvariant(); if ($e.gpu -notcontains $maker) { $e.gpu += $maker }
        }
    }
    foreach ($pair in @('minVramGb', 4096), @('maxVramGb', 4096), @('minRamGb', 65536), @('minBuild', 999999)) {
        if (-not (& $has $pair[0])) { continue }
        $v = $f.($pair[0])
        if ($v -isnot [ValueType] -or $v -is [bool] -or $v -is [char] -or [double]$v -lt 0 -or [double]$v -gt $pair[1]) { return $null }
        # (0 says nothing, as not said.)
        if ([double]$v -gt 0) { $e[$pair[0]] = [double]$v }
    }
    if ($null -ne $e.minBuild -and $e.minBuild -ne [math]::Floor($e.minBuild)) { return $null }
    # (What it needs beyond those: names, each a text. Of them this launcher knows "rebar".)
    if (& $has 'needs') {
        foreach ($n in @($f.needs)) {
            if ($n -isnot [string]) { return $null }
            $need = $n.Trim().ToLowerInvariant(); if ($need -eq 'rebar' -and $e.needs -notcontains $need) { $e.needs += $need }
        }
    }
    if ($null -ne $e.minVramGb -and $null -ne $e.maxVramGb -and $e.maxVramGb -lt $e.minVramGb) { return $null }
    if (& $has 'note') {
        $n = $f.note
        if ($n -is [string]) { $e.note = @{ de = $n.Trim(); en = $n.Trim() } }
        elseif ($n -is [Management.Automation.PSCustomObject]) {
            foreach ($l in 'de', 'en') { if ($null -ne $n.$l) { if ($n.$l -isnot [string]) { return $null }; $e.note[$l] = $n.$l.Trim() } }
            # (Said in one language only: that text stands for both.)
            if (-not $e.note.de) { $e.note.de = $e.note.en }; if (-not $e.note.en) { $e.note.en = $e.note.de }
        } else { return $null }
        foreach ($l in 'de', 'en') { if ($e.note[$l].Length -gt 400) { $e.note[$l] = $e.note[$l].Substring(0, 400) } }
    }
    if ($build) {
        # (Only what a build may be here: cargo, or a script of the project's own inside its folder.)
        foreach ($line in @($build -split '\s*;\s*' | Where-Object { $_ })) {
            if ($line.Contains('..') -or $line -notmatch '^(cargo(\s+[A-Za-z0-9_./\\=:,+-]+)+|(python3?|py)\s+[A-Za-z0-9_.-][A-Za-z0-9_./\\-]*\.py(\s+[A-Za-z0-9_./\\=:-]+)*|(\.[\\/])?[A-Za-z0-9_.-][A-Za-z0-9_.\\/-]*\.(ps1|cmd)(\s+[A-Za-z0-9_./\\=:-]+)*)$') { return $null }
        }
        $e.build = $build
    }
    if (& $has 'pin') { $pin = Read-Pin $f.pin; if (-not $pin -or $pin.bad) { return $null }; $e.pin = $pin }
    $e
}
# The list as its file's text says it: `forks` (the entries that can be read, each once, in the
# file's order: `at`) and `skipped` (how many were left out). A text that is no such table
# throws, with why.
function Read-Known($text) {
    $data = ConvertFrom-Json "$text"
    if ($data -isnot [Management.Automation.PSCustomObject] -or $null -eq $data.PSObject.Properties['forks'] -or ($null -ne $data.forks -and $data.forks -isnot [array])) { throw 'it is not a table with a list "forks"' }
    if ($null -ne $data.PSObject.Properties['schema']) {
        if ($data.schema -isnot [int] -or $data.schema -lt 1) { throw 'its "schema" is not a whole number from 1' }
        if ($data.schema -gt $script:knownSchema) { throw "it is of schema $($data.schema), and this launcher reads up to $($script:knownSchema)" }
    }
    $list = @(); $skipped = 0; $have = @{}; $all = @()
    if ($null -ne $data.forks) { $all = @($data.forks) }
    foreach ($f in $all) {
        $e = Read-KnownEntry $f
        if (-not $e -or $have[$e.key]) { $skipped++; continue }
        $e.at = $list.Count; $have[$e.key] = $true; $list += $e
    }
    @{ forks = $list; skipped = $skipped }
}
# The list is read from its file. Where there is no file, or one that cannot be read, the list
# built in stands in for it, and which of the two it was is kept to be said under the list
# (Show-Source); so is how many entries were left out. Nothing here throws.
function Import-Known {
    $script:knownSaid = $null; $read = $null
    try {
        if (-not (Test-Path -LiteralPath $script:knownFile -PathType Leaf)) { $script:knownSaid = @{ key = 'knownMissing'; values = @() } }
        else { $read = Read-Known ([IO.File]::ReadAllText($script:knownFile)) }
    } catch {
        $why = $_.Exception; while ($why.InnerException) { $why = $why.InnerException }
        $why = "$($why.Message)".Trim() -replace '\s+', ' '
        $script:knownSaid = @{ key = 'knownBroken'; values = @($why.Substring(0, [math]::Min(140, $why.Length))) }
        $read = $null
    }
    if (-not $read) { $read = try { Read-Known $script:knownDefault } catch { @{ forks = @(); skipped = 0 } } }
    elseif ($read.skipped) { $script:knownSaid = @{ key = 'knownSkipped'; values = @([int]$read.skipped) } }
    $script:known = @($read.forks); $script:knownOf = @{}
    foreach ($k in $script:known) { $script:knownOf[$k.key] = $k }
}
Import-Known
# What the list has of the project a record is of (by its repository, or its link); nothing for
# a folder of the owner's own.
function Get-KnownOf($r) {
    if (-not $r -or $r.local) { return $null }
    $key = if ("$($r.repo)") { "$($r.repo)".ToLowerInvariant() } elseif ("$($r.url)") { ("$($r.url)" -replace '^https://', '' -replace '\.git$', '').ToLowerInvariant() } else { '' }
    if ($key) { $script:knownOf[$key] } else { $null }
}
# The version an entry is held at, or nothing: what its owner pinned it to (kept with its record:
# pinTag, pinAsset and pinSha256, or pinCommit), else what the launcher's list pins it to, unless
# its owner left that pin (pinOff). `kind`: 'tag' or 'commit'; `short`: the tag, or the commit's
# first seven signs; `from`: 'own' or 'known'; `bad`: it is there and cannot be read.
function Get-Pin($e) {
    if (-not $e) { return $null }
    $r = $e.rec; $read = $null; $from = ''
    if ($r -and $r.local) { return $null }
    if ($r -and "$($r.pinTag)$($r.pinAsset)$($r.pinSha256)$($r.pinCommit)") { $read = Read-Pin @{ tag = $r.pinTag; asset = $r.pinAsset; sha256 = $r.pinSha256; commit = $r.pinCommit }; $from = 'own' }
    elseif ($e.known -and $e.known.pin -and -not ($r -and $r.pinOff)) { $read = $e.known.pin; $from = 'known' }
    if (-not $read) { return $null }
    $p = @{}; foreach ($k in $read.Keys) { $p[$k] = $read[$k] }
    $p.from = $from
    $p.kind = if ($p.bad) { '' } elseif ($p.commit) { 'commit' } else { 'tag' }
    $p.short = if ($p.bad) { '?' } elseif ($p.commit) { $p.commit.Substring(0, 7) } else { $p.tag }
    $p
}
# The maker of a graphics card, by its name as Windows says it: 'nvidia', 'amd', 'intel', or ''.
function Get-CardMaker($name) {
    $n = "$name"
    if ($n -match 'NVIDIA|GeForce|RTX|GTX|Quadro') { 'nvidia' }
    elseif ($n -match '\bAMD\b|Radeon|\bATI\b') { 'amd' }
    elseif ($n -match '\bIntel\b|\bArc\b|\bIris\b') { 'intel' }
    else { '' }
}
# What the PC check found, the last time it ran (nothing before the first).
function Get-PcFacts {
    if ($script:pc) { return $script:pc }
    if ($config.pcFacts) { try { return Use-PcResult $config.pcFacts } catch { } }
    $null
}
# The one entry to mark as recommended for this PC, or nothing: of the entries the launcher's
# list gives hints for, those whose every hint fits what the PC check found (`$pc`): the card's
# maker is one of `gpu`, the card's memory is within minVramGb and maxVramGb, the PC's memory is
# at least minRamGb, Windows' build at least minBuild. An entry that says neither whose cards it
# is for nor how much of a card's memory it wants is never one, and without a PC check there is
# none. Of several that fit: the one that gives the most hints; of those, the one that asks for
# the most memory of the card; of those, the first in the list's file. Nothing here knows any PC
# or any project: only the list's hints and the check's figures are compared. The memories are
# compared in whole GB, as the PC check shows them.
function Get-Recommended($entries, $pc) {
    if (-not $pc -or -not $pc.card) { return $null }
    $maker = Get-CardMaker $pc.card.name
    $vram = [math]::Round([double]$pc.card.memory / 1GB); $ram = [math]::Round([double]$pc.ram / 1GB); $build = [int]$pc.build
    $best = $null
    foreach ($e in @($entries)) {
        $k = $e.known
        if (-not $k) { continue }
        # (Not one that is not here and can no longer be downloaded.)
        if (-not ($e.rec -and $e.rec.dir) -and (Get-ForkGone $e)) { continue }
        $gpu = @($k.gpu)
        if (-not $gpu.Count -and $null -eq $k.minVramGb -and $null -eq $k.maxVramGb) { continue }
        if ($gpu.Count -and (-not $maker -or $gpu -notcontains $maker)) { continue }
        if (($null -ne $k.minVramGb -or $null -ne $k.maxVramGb) -and $vram -le 0) { continue }
        if ($null -ne $k.minVramGb -and $vram -lt $k.minVramGb) { continue }
        if ($null -ne $k.maxVramGb -and $vram -gt $k.maxVramGb) { continue }
        if ($null -ne $k.minRamGb -and ($ram -le 0 -or $ram -lt $k.minRamGb)) { continue }
        if ($null -ne $k.minBuild -and ($build -le 0 -or $build -lt $k.minBuild)) { continue }
        $said = [int]([bool]$gpu.Count) + [int]($null -ne $k.minVramGb) + [int]($null -ne $k.maxVramGb) + [int]($null -ne $k.minRamGb) + [int]($null -ne $k.minBuild)
        $one = @{ key = $e.key; said = $said; wants = [double]$(if ($null -ne $k.minVramGb) { $k.minVramGb } else { 0 }); at = [int]$k.at; maker = $maker; card = "$($pc.card.name)"; vram = $vram; ram = $ram; build = $build }
        if (-not $best -or $one.said -gt $best.said -or ($one.said -eq $best.said -and ($one.wants -gt $best.wants -or ($one.wants -eq $best.wants -and $one.at -lt $best.at)))) { $best = $one }
    }
    $best
}
# What the launcher's list says an entry needs, as short texts.
function Get-HintTexts($k) {
    $said = @()
    if (-not $k) { return $said }
    if (@($k.gpu).Count) { $said += T 'hintGpu' @((@($k.gpu | ForEach-Object { $script:makerName[$_] }) -join ', ')) }
    if ($null -ne $k.minVramGb) { $said += T 'hintVram' @($k.minVramGb) }
    if ($null -ne $k.maxVramGb) { $said += T 'hintVramMost' @($k.maxVramGb) }
    if ($null -ne $k.minRamGb) { $said += T 'hintRam' @($k.minRamGb) }
    if ($null -ne $k.minBuild) { $said += T 'hintBuild' @([int]$k.minBuild) }
    $said
}
# Why an entry is the one recommended: each hint of it with what this PC has.
function Get-RecommendedText($e) {
    $k = $e.known; $why = $e.why; $said = @()
    if (-not $k -or -not $why) { return '' }
    if (@($k.gpu).Count) { $said += T 'recGpu' @((@($k.gpu | ForEach-Object { $script:makerName[$_] }) -join ', '), $why.card) }
    if ($null -ne $k.minVramGb) { $said += T 'recVram' @($k.minVramGb, $why.vram) }
    if ($null -ne $k.maxVramGb) { $said += T 'recVramMost' @($k.maxVramGb, $why.vram) }
    if ($null -ne $k.minRamGb) { $said += T 'recRam' @($k.minRamGb, $why.ram) }
    if ($null -ne $k.minBuild) { $said += T 'recBuild' @([int]$k.minBuild, $why.build) }
    $said -join '; '
}
# Windows' build (22000 and up is Windows 11), read where it is written down whatever the
# program this runs in tells Windows of itself; 0 where it cannot be read. (-Poke windows=<build>
# gives another, for pictures.)
$script:windowsBuild = $null
function Get-WindowsBuild {
    if ($null -eq $script:windowsBuild) {
        $n = 0
        try { [void][int]::TryParse("$((Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -Name CurrentBuildNumber -ErrorAction Stop).CurrentBuildNumber)", [ref]$n) } catch { $n = 0 }
        if ($n -le 0) { try { $n = [int][Environment]::OSVersion.Version.Build } catch { $n = 0 } }
        $script:windowsBuild = $n
    }
    [int]$script:windowsBuild
}
# (Windows 10's builds begin at 10240; a number below that is not a build that was read.)
function Test-Windows10 { $b = Get-WindowsBuild; $b -ge 10240 -and $b -lt 22000 }
# The runtimes need Windows 11 24H2 (build 26100) or newer: DirectStorage and the Direct3D 12
# graphics features they use are there only from it on. Below it no start is made
# (launcher-pc.ps1, Confirm-WindowsBuild); a build that could not be read (0) is not held against
# the PC. Newer builds, Insider builds too, count as newer.
$script:windowsNeeded = 26100
$script:windowsBuildPoked = $false
function Test-WindowsTooOld { $b = Get-WindowsBuild; $b -gt 0 -and $b -lt $script:windowsNeeded }
# Windows as a player knows it: Windows 10 or 11 by its build, with the version Windows writes down
# (DisplayVersion, such as 23H2) where the build is this PC's own.
function Get-WindowsLabel {
    $b = Get-WindowsBuild
    $name = if ($b -ge 22000) { 'Windows 11' } elseif ($b -ge 10240) { 'Windows 10' } else { 'Windows' }
    if (-not $script:windowsBuildPoked) {
        try { $v = "$((Get-ItemProperty -LiteralPath 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -Name DisplayVersion -ErrorAction Stop).DisplayVersion)".Trim(); if ($v -match '^\w{2,8}$') { $name += " $v" } } catch { }
    }
    $name
}
# Where the Direct3D 12 runtime of Microsoft's Agility SDK lies beside a program: D3D12Core.dll
# in the program's folder or one folder below it ('' where it is in neither).
function Find-Agility($program) {
    if (-not "$program" -or -not (Test-Path -LiteralPath $program -PathType Leaf)) { return '' }
    $folder = [IO.Path]::GetDirectoryName("$program")
    $here = Join-Path $folder 'D3D12Core.dll'
    if (Test-Path -LiteralPath $here -PathType Leaf) { return $here }
    foreach ($sub in @(Get-ChildItem -LiteralPath $folder -Directory -Force -ErrorAction SilentlyContinue)) {
        $file = Join-Path $sub.FullName 'D3D12Core.dll'
        if (Test-Path -LiteralPath $file -PathType Leaf) { return $file }
    }
    ''
}
# What is to be said of a fork's program under a Windows whose own Direct3D 12 lacks what the
# runtimes need (Windows 10, and Windows 11 before 24H2, build 26100: no enhanced barriers there):
# that this file is not beside it, where it is not, and which of the fork's own scripts are named
# after it (`$r`: the fork's record, for those); '' under a newer Windows, without a program, or
# where the file is there. Only looked at and
# said: the launcher fetches and copies no such file.
function Get-AgilityNote($program, $r = $null) {
    $b = Get-WindowsBuild
    if ($b -lt 10240 -or $b -ge 26100 -or -not "$program" -or -not (Test-Path -LiteralPath $program -PathType Leaf)) { return '' }
    if (Find-Agility $program) { return '' }
    $said = T 'w10NoAgility' @([IO.Path]::GetDirectoryName("$program"))
    $own = @(if ($r) { Get-Helpers $r | Where-Object { $_ -match 'd3d12|agility' } })
    if ($own.Count) { $said += ' ' + (T 'w10Helper' @($own -join ', ')) }
    $said
}
# A text cut to so many signs, with a sign that it was.
function Get-Short($text, $most) { $t = "$text"; if ($t.Length -gt $most) { $t.Substring(0, $most - 1) + '…' } else { $t } }

# ---- Small pieces of the window, made here ----
function New-Text($text, $size = 12, $opacity = 1.0, $colour = $null, [switch]$Bold, [switch]$Wrap) {
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = "$text"; $t.FontSize = $size; $t.Opacity = $opacity; $t.VerticalAlignment = 'Center'
    if ($colour) { $t.Foreground = Get-Brush $colour }
    if ($Bold) { $t.FontWeight = [Windows.FontWeights]::SemiBold }
    if ($Wrap) { $t.TextWrapping = 'Wrap' } else { $t.TextTrimming = 'CharacterEllipsis' }
    $t
}
# A long explanation for whoever points at something: broken into lines, no wider than a column of text.
function New-Tip($text) { $t = New-Object Windows.Controls.TextBlock; $t.Text = "$text"; $t.TextWrapping = 'Wrap'; $t.MaxWidth = 560; $t }
function New-Edge($l, $t, $r, $b) { New-Object Windows.Thickness $l, $t, $r, $b }
function New-ForkGrid {
    $g = New-Object Windows.Controls.Grid
    foreach ($w in 0, 124, 112, 96, 92) {
        $c = New-Object Windows.Controls.ColumnDefinition
        $c.Width = if ($w) { New-Object Windows.GridLength $w } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }
        $g.ColumnDefinitions.Add($c)
    }
    $g
}
function Add-Cell($grid, $column, $element) { [Windows.Controls.Grid]::SetColumn($element, $column); [void]$grid.Children.Add($element) }
function New-Button($text, $tag, $tip = $null) {
    $b = New-Object Windows.Controls.Button
    $b.Style = $window.FindResource('Quiet'); $b.Content = $text; $b.Tag = $tag; if ($tip) { $b.ToolTip = $tip }
    $b.Add_Click({ param($from, $e) Invoke-Fork ([string]$from.Tag) })
    $b
}
function New-Field($label, $value, $name) {
    $p = New-Object Windows.Controls.StackPanel; $p.Margin = New-Edge 0 0 0 7
    [void]$p.Children.Add((New-Text $label 11 0.7))
    $box = New-Object Windows.Controls.TextBox
    $box.Text = "$value"; $box.Tag = $name; $box.FontSize = 12; $box.Padding = New-Edge 8 5 8 5; $box.Margin = New-Edge 0 3 0 0
    $box.Background = Get-Brush '#1a1121'; $box.Foreground = Get-Brush '#f5eef7'; $box.BorderBrush = Get-Brush '#3d2c48'
    $box.Add_LostFocus({ param($from, $e) Set-ForkField ([string]$from.Tag) $from.Text })
    [void]$p.Children.Add($box)
    $script:forkParts[$name] = $box
    $p
}

# ---- The list: PortWatch's, and what the owner has ----
# What PortWatch's note on a project that is gone says of its repository: 'takedown' where it
# names HTTP 451, else 'missing' where it names HTTP 404, else 'takedown' where it speaks of a
# DMCA notice or a takedown (not "no DMCA notice"), else 'missing'.
function Get-NoteGone($note) {
    $n = "$note"
    if ($n -match '\b451\b') { 'takedown' }
    elseif ($n -match '\b404\b') { 'missing' }
    elseif ($n -match '(?i)(?<!\bno\s)\bDMCA\b|\btakedown\b|\btaken\s+down\b') { 'takedown' }
    else { 'missing' }
}
function Read-Catalog($text) {
    $data = $text | ConvertFrom-Json
    $list = @(); $gone = @{}
    foreach ($e in @($data.efforts)) {
        $repo = "$($e.repo)"; $link = ''
        # (A repository named by its link: on GitHub as owner/name, on another host by that link: Get-RepoPlace.)
        if ($repo -match '^https://') { $p = Get-RepoPlace $repo; if (-not $p) { continue }; if ($p.kind -eq 'github') { $repo = "$($p.owner)/$($p.name)" } else { $link = $p.git; $repo = '' } }
        if (-not $link -and ($repo -notmatch '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$' -or $repo.StartsWith('-') -or $repo.Contains('..'))) { continue }
        # (One PortWatch says was taken down or is not there any more is not offered; what it says is
        # kept by its key, so that a copy that is here is marked as no longer available: Get-ForkGone.)
        if ($e.nuked -or ($e.stats -and $e.stats.missing)) {
            $key = if ($link) { ($link -replace '^https://', '' -replace '\.git$', '').ToLowerInvariant() } else { $repo.ToLowerInvariant() }
            $gone[$key] = Get-NoteGone "$($e.nuked.note)"
        }
        if ($e.nuked -or ($e.stats -and ($e.stats.missing -or $e.stats.archived))) { continue }
        # (What it says of how far a project is lies under a field named after the title: the one
        # with a frame rate in it.)
        $scores = $null
        foreach ($p in $e.PSObject.Properties) { if ($p.Name -ne 'stats' -and $p.Value -is [Management.Automation.PSCustomObject] -and $null -ne $p.Value.fps) { $scores = $p.Value; break } }
        $branch = "$($e.branch)"; if ($branch -notmatch '^[A-Za-z0-9_][A-Za-z0-9_./-]*$' -or $branch.Contains('..')) { $branch = '' }
        $number = { param($v) if ($v -is [ValueType] -and $v -isnot [bool]) { [double]$v } else { $null } }
        $list += @{ key = $(if ($link) { ($link -replace '^https://', '' -replace '\.git$', '').ToLowerInvariant() } else { $repo.ToLowerInvariant() }); name = "$($e.name)"; repo = $repo; url = $(if ($link) { $link } else { "https://github.com/$repo.git" }); branch = $branch
            gpu = @($e.gpu | Where-Object { $_ } | ForEach-Object { "$_" }); approach = "$($e.approach)"; summary = "$($e.summary)"
            highlights = @($e.highlights | Where-Object { $_ } | ForEach-Object { "$_" }); blockers = @($e.blockers | Where-Object { $_ } | ForEach-Object { "$_" })
            verified = ("$($e.verification)" -eq 'portwatch'); scores = $scores; fps = $(if ($scores) { & $number $scores.fps }); render = $(if ($scores) { & $number $scores.render })
            stars = $(if ($e.stats) { $e.stats.stars }); pushed = $(if ($e.stats) { "$($e.stats.pushedAt)" } else { '' })
            basedOn = @($e.basedOn | Where-Object { $_ } | ForEach-Object { "$_" }); assessed = "$($e.assessedAt)"
            forks = $(if ($e.stats) { $e.stats.forks }); issues = $(if ($e.stats) { $e.stats.openIssues }); commits = $(if ($e.stats) { $e.stats.commits7d }) }
    }
    $script:catalog = $list; $script:catalogGone = $gone
    $script:catalogAt =try { ([datetime]$data.updated).ToLocalTime().ToString((T 'date')) } catch { "$($data.updated)" }
}
function Start-Fetch {
    # (Not for a picture or a printed line: those show what is kept. Never in the Palmline Launcher,
    # which has no list of forks.)
    if ($script:fetch -or -not $keep -or $Shot -or $script:edition) { return }
    $script:fetched = Get-Date
    $script:fetch = Start-Web $script:catalogUrl
    Show-Source
}
# (Each look of the window's timer.)
function Step-Forks {
    Step-Release; Step-Size
    if (Get-Command Step-Lab -ErrorAction SilentlyContinue) { Step-Lab }
    $f = $script:fetch
    if (-not $f -or -not (Step-Web $f)) { return }
    $script:fetch = $null; $script:fetched = Get-Date
    if ($null -ne $f.text) {
        try {
            Read-Catalog $f.text
            [IO.File]::WriteAllText($script:catalogFile, $f.text, (New-Object Text.UTF8Encoding $false))
            $script:catalogError = ''
        } catch { $script:catalogError = $_.Exception.Message }
    } else { $script:catalogError = $f.error }
    Show-Forks; Show-Fork; Show-Source
}
function Show-Source {
    $said = if ($script:fetch) { T 'fSourceLoading' }
        elseif ($script:catalog.Count -and $script:catalogError) { T 'fSourceCached' @($script:catalogAt, $script:catalogError) }
        elseif ($script:catalog.Count) { T 'fSourceLive' @($script:catalogAt) }
        else { T 'fSourceNone' @($(if ($script:catalogError) { $script:catalogError } else { T 'fNever' })) }
    # (The launcher's own list, where its file is not there or could not be read whole: Import-Known.)
    if ($script:knownSaid) { $said += ' ' + (T $script:knownSaid.key @($script:knownSaid.values)) }
    $ui.FSource.Text = $said
}
# Every entry: PortWatch's with what is known of them here, then what the launcher's own list
# names beyond those, then the owner's own. Where the launcher's list has an entry too, its
# hints, its note and its pin go with the entry (`known`); what PortWatch says of a project
# stays what is shown of it, and what the owner set for it (its record: link, branch, build,
# pin) goes before what either list says. First what is here (pinned, downloaded, a folder),
# then the others: the one recommended for this PC, then by what PortWatch says of them.
function Get-Entries {
    $seen = @{}; $mine = @(); $others = @()
    foreach ($c in $script:catalog) {
        $e = @{}; foreach ($k in $c.Keys) { $e[$k] = $c[$k] }
        $e.rec = $config.forks[$c.key]; $seen[$c.key] = $true
        $known = $script:knownOf[$c.key]
        if ($known) { $e.known = $known; if (-not $e.name) { $e.name = $known.name }; if (-not $e.branch) { $e.branch = $known.branch } }
        if ($e.rec -and ($e.rec.dir -or $e.rec.pinned)) { $mine += $e } else { $others += $e }
    }
    foreach ($known in $script:known) {
        if ($seen[$known.key]) { continue }
        $seen[$known.key] = $true
        $r = $config.forks[$known.key]
        $e = @{ key = $known.key; name = $known.name; repo = $known.repo; url = $(if ($r -and "$($r.url)") { "$($r.url)" } else { $known.url }); branch = $known.branch
            gpu = @($known.gpu | ForEach-Object { $script:makerName[$_] }); approach = ''; summary = ''; highlights = @(); blockers = @()
            verified = $false; scores = $null; fps = $null; render = $null; stars = $null; pushed = ''; rec = $r; known = $known; knownOnly = $true }
        if ($r -and ($r.dir -or $r.pinned)) { $mine += $e } else { $others += $e }
    }
    foreach ($key in @($config.forks.Keys)) {
        if ($seen[$key]) { continue }
        $r = $config.forks[$key]
        $mine += @{ key = $key; name = "$($r.name)"; repo = "$($r.repo)"; url = "$($r.url)"; branch = "$($r.branch)"; gpu = @(); approach = ''; summary = ''; highlights = @(); blockers = @()
            verified = $false; scores = $null; fps = $null; render = $null; stars = $null; pushed = ''; rec = $r; own = $true }
    }
    # (Which one fits this PC, by the list's hints and what the PC check found.)
    $why = Get-Recommended (@($mine) + @($others)) (Get-PcFacts)
    if ($why) { foreach ($e in @($mine) + @($others)) { if ($e.key -eq $why.key) { $e.recommended = $true; $e.why = $why } } }
    $rank = { param($e) $(if ($e.key -eq $script:forkKey) { 0 } elseif ($e.rec.pinned) { 1 } else { 2 }) }
    $score = { param($e) [double]$e.render * 10 + [double]$e.fps + $(if ($e.verified) { 5 } else { 0 }) }
    # (Of those not here, one that can no longer be downloaded goes last.)
    @($mine | Sort-Object @{ Expression = { & $rank $_ } }, @{ Expression = { $_.name } }) + @($others | Sort-Object @{ Expression = { [bool](Get-ForkGone $_) } }, @{ Expression = { [bool]$_.recommended }; Descending = $true },@{ Expression = { & $score $_ }; Descending = $true }, @{ Expression = { $_.name } })
}
function Get-Entry($key) { foreach ($e in Get-Entries) { if ($e.key -eq $key) { return $e } }; $null }
# The record of an entry (made if it has none yet: something of it is to be kept).
function Get-Record($e) {
    if (-not $config.forks[$e.key]) { $config.forks[$e.key] = New-Fork @{ name = $e.name; repo = $e.repo; url = $e.url; branch = $e.branch } }
    $config.forks[$e.key]
}
function Get-State($e) {
    $r = $e.rec
    if (-not $r -or -not $r.dir -or -not (Test-Path -LiteralPath $r.dir)) { return 'Available' }
    if ($e.key -eq $script:forkKey) { return 'Used' }
    if (-not (Find-Program $r.dir)) { if (@(Get-BuildNeeds $r).Count) { return 'Prep' } else { return 'NotBuilt' } }
    if ($r.newer) { return 'Update' }
    if ($r.local) { 'Local' } else { 'Installed' }
}
$stateColour = @{ Available = '#9a8aa2'; Gone = '#ff6a8a';Used = '#fd8ab4'; NotBuilt = '#ffb27a'; Prep = '#ffd166'; Update = '#ffd166'; Local = '#7ef0b0'; Installed = '#7ef0b0' }

function Show-Forks {
    if ($script:tab -ne 'forks') { return }
    $ui.FList.Children.Clear()
    foreach ($e in Get-Entries) {
        $row = New-Object Windows.Controls.Border
        $row.CornerRadius = 9; $row.Padding = New-Edge 10 6 10 7; $row.Margin = New-Edge 0 0 0 4; $row.BorderThickness = 1; $row.Cursor = 'Hand'; $row.Tag = $e.key
        $row.Add_MouseLeftButtonUp({ param($from, $x) Select-Fork ([string]$from.Tag) })
        $g = New-ForkGrid
        $names = New-Object Windows.Controls.StackPanel
        [void]$names.Children.Add((New-Text $(if ($e.rec -and $e.rec.pinned) { "★ $($e.name)" } else { $e.name }) 13.5 1 $null -Bold))
        $has = Get-Marks $e
        $sub = @($(if ($e.repo) { $e.repo } elseif ($e.url -and -not ($e.rec -and $e.rec.local)) { "$($e.url)" -replace '^https://', '' -replace '\.git$', '' } elseif ($e.rec) { $e.rec.dir })) +@($(if ($e.gpu.Count) { $e.gpu -join ', ' })) + @($e.approach) | Where-Object { $_ }
        # (What it can do about upscaling and frames in between stands before where it is from.)
        $second = New-Object Windows.Controls.DockPanel; $second.Margin = New-Edge 0 1 8 0
        # (First: that it is the one recommended for this PC, and the version it is held at.)
        $pin = Get-Pin $e; $tags = @()
        $gone = Get-ForkGone $e
        if ($e.recommended) { $tags += , (New-Tag (T 'tagRec') '#9df0c0' (T 'tagRecTip' @((Get-RecommendedText $e)))) }
        if ($pin) { $tags += , (New-Tag (T 'tagPin' @((Get-Short $pin.short 16))) $(if ($pin.bad) { '#ff6a8a' } else { '#8aecff' }) $(if ($pin.bad) { T 'dPinBad' } else { T 'tagPinTip' @($pin.short) })) }
        foreach ($tag in $tags) { $tag.Margin = New-Edge 0 0 6 0; [Windows.Controls.DockPanel]::SetDock($tag, 'Left'); [void]$second.Children.Add($tag) }
        foreach ($mark in $has.marks) { $m = New-Mark $mark $has.sure; $m.Margin = New-Edge 0 0 6 0; [Windows.Controls.DockPanel]::SetDock($m, 'Left'); [void]$second.Children.Add($m) }
        [void]$second.Children.Add((New-Text ($sub -join '  ·  ') 11 0.62))
        [void]$names.Children.Add($second)
        Add-Cell $g 0 $names
        $st = Get-State $e
        # (One that is not here and can no longer be downloaded is not "available": why, in a word.)
        if ($st -eq 'Available' -and $gone) { Add-Cell $g 1 (New-Text (T "stGone_$($gone.why)") 12 1 $stateColour.Gone) }
        else { Add-Cell $g 1 (New-Text (T "st$st") 12 1 $stateColour[$st]) }
        Add-Cell $g 2 (New-Text $(if ($null -ne $e.fps) { "$(Format-Decimal $e.fps) fps$(if ($e.verified) { ' ✓' })" } else { '–' }) 12 0.85)
        $r = $e.rec
        Add-Cell $g 3 (New-Text $(if ($r -and [int]$r.samples) { (T 'fpsOnly' @([double]$r.mean)) } else { '–' }) 13 1 $(if ($r -and [int]$r.samples) { '#ffb27a' }) -Bold)
        Add-Cell $g 4 (New-Text $(if ($r -and [int]$r.seconds) { Format-Time $r.seconds } else { '–' }) 12 0.85)
        # (That it can no longer be downloaded: a line of its own under the row, as wide as the row,
        # with the reason; that a copy here stays usable; the whole of it for whoever points at it.)
        if ($gone) {
            foreach ($i in 0, 1) { $g.RowDefinitions.Add((New-Object Windows.Controls.RowDefinition -Property @{ Height = [Windows.GridLength]::Auto })) }
            $said = "✕ $((T 'tagGone').ToUpperInvariant())  ·  $(Get-GoneShort $gone)$(if ($st -ne 'Available') { '  ·  ' + (T 'goneRowKept') })"
            $line = New-Text $said 10.5 1 '#ff6a8a' -Bold; $line.Margin = New-Edge 0 3 0 0
            $line.ToolTip = New-Tip "$(Get-GoneText $gone) $(Get-GoneFrom $gone)"
            [Windows.Controls.Grid]::SetRow($line, 1); [Windows.Controls.Grid]::SetColumnSpan($line, 5); [void]$g.Children.Add($line)
        }
        $row.Child = $g
        [void]$ui.FList.Children.Add($row)
    }
    Show-Picked
}
function Show-Picked {
    foreach ($row in $ui.FList.Children) {
        $on = [string]$row.Tag -eq $script:pick
        $row.Background = Get-Brush $(if ($on) { '#4a3054' } else { '#281a35' }); $row.BorderBrush = Get-Brush $(if ($on) { '#fd8ab4' } else { '#3a2a44' })
    }
}
function Select-Fork($key) { $script:pick = $key; $script:labView = $false; Show-Picked; Show-Fork }

# ---- One project: what it is, what it ran at here, its settings, what can be done ----
function Show-Fork {
    if ($script:tab -ne 'forks') { return }
    $panel = $ui.FDetail; $panel.Children.Clear(); $script:forkParts = @{}
    # (PortWatch's lists, shown in place of a project: launcher-lab.ps1.)
    if ($script:labView -and (Get-Command Show-LabLists -ErrorAction SilentlyContinue)) { Show-LabLists $panel; return }
    $e = if ($script:pick) { Get-Entry $script:pick } else { $null }
    if (-not $e) { [void]$panel.Children.Add((New-Text (T 'dNone') 12.5 0.7)); return }
    $r = $e.rec
    $add = { param($element, $below = 6) $element.Margin = New-Edge 0 0 0 $below; [void]$panel.Children.Add($element) }
    $head = { param($key) $t = New-Object Windows.Controls.TextBlock; $t.Style = $window.FindResource('Head'); $t.Text = T $key; $t.Margin = New-Edge 0 8 0 6; [void]$panel.Children.Add($t) }
    & $add (New-Text $e.name 19 1 $null -Bold) 2
    $facts = @($(if ($e.repo) { $e.repo } elseif ($e.url -and -not ($r -and $r.local)) { "$($e.url)" -replace '^https://', '' -replace '\.git$', '' })) +@($(if ($e.branch -or ($r -and $r.branch)) { T 'dBranch' @($(if ($r -and $r.branch) { $r.branch } else { $e.branch })) }))
    if ($null -ne $e.stars) { $facts += T 'dStars' @([int]$e.stars) }
    if ($e.pushed) { $facts += T 'dPushed' @($(try { ([datetime]$e.pushed).ToLocalTime().ToString((T 'date')) } catch { $e.pushed })) }
    & $add (New-Text (($facts | Where-Object { $_ }) -join '  ·  ') 11.5 0.7 $null -Wrap)
    # Its three parts.
    $tabs = New-Object Windows.Controls.WrapPanel; $tabs.Margin = New-Edge 0 2 0 8
    foreach ($name in @('overview', 'general', 'settings', 'keys') + @(if (Get-Command Show-ForkOptions -ErrorAction SilentlyContinue) { 'options' })) {
        $chip = New-Object Windows.Controls.RadioButton
        $chip.Style = $window.FindResource('Chip'); $chip.GroupName = 'forkTab'; $chip.Tag = $name; $chip.Content = T "dTab_$name"; $chip.IsChecked = ($script:forkTab -eq $name)
        $chip.Add_Click({ param($from, $event) $script:forkTab = "$($from.Tag)"; Show-Fork })
        [void]$tabs.Children.Add($chip)
    }
    [void]$panel.Children.Add($tabs)
    $st = Get-State $e
    $sayMarks = {
        # What it can do about upscaling and frames in between, and for which cards.
        $has = Get-Marks $e
        if ($has.marks.Count) {
            foreach ($mark in $has.marks) { & $add (New-Text "$(T "mark_$mark"):  $(T "markTip_$mark")" 12 1 $markColour[$mark] -Wrap) 2 }
            & $add (New-Text $(if ($has.sure) { T 'markSure' } else { T 'markSaid' }) 11 0.6 $null -Wrap) 8
        } elseif ($has.sure) { & $add (New-Text (T 'markNone') 11.5 0.6 $null -Wrap) 8 }
    }
    $sayAbout = {
        # Where it is fetched from, where that is not its GitHub repository: the host its README sent
        # it to and why (or that its owner stays on GitHub), or the host its link names; and that the
        # host said it is not there.
        if (-not ($r -and $r.local)) {
            $moved = Get-Moved $e $r
            if ($moved -and -not $moved.off) { & $add (New-Text (T 'dMoved' @($e.repo, $moved.url, $moved.line)) 12 1 '#8aecff' -Wrap) 6 }
            elseif ($moved) { & $add (New-Text (T 'dMovedOff' @($moved.url)) 11.5 0.75 $null -Wrap) 6 }
            else { $place = Get-ReleasePlace $e $r; if ($place -and $place.kind -ne 'github') { & $add (New-Text (T 'dHost' @($place.web, (T "host_$($place.kind)"))) 11.5 0.8 '#8aecff' -Wrap) 6 } }
            # (That it can no longer be downloaded, why, where that is known from, and that a copy here stays usable.)
            $gone = Get-ForkGone $e
            if ($gone) {
                & $add (New-Text "✕ $((T 'tagGone').ToUpperInvariant())  ·  $(Get-GoneShort $gone)" 12.5 1 '#ff6a8a' -Bold -Wrap) 2
                & $add (New-Text "$(Get-GoneText $gone) $(Get-GoneFrom $gone)" 12 1 '#ff6a8a' -Wrap) 2
                if ($st -ne 'Available') { & $add (New-Text (T 'goneKeep') 11.5 0.85 $null -Wrap) 6 } else { $gap = New-Object Windows.Controls.Border; $gap.Height = 4; [void]$panel.Children.Add($gap) }
            }
        }
        # What the launcher's own list says of it: whether it is the one recommended for this PC
        # (and by which of its hints), its note, what it needs; and the version it is held at.
        if ($e.recommended) { & $add (New-Text (T 'dRec' @((Get-RecommendedText $e))) 12 1 '#9df0c0' -Wrap) 2; & $add (New-Text (T 'recSource') 11 0.6 $null -Wrap) 6 }
        if ($e.known) {
            $note = "$($e.known.note[$config.language])"
            if ($note) { & $add (New-Text $note 12 0.95 $null -Wrap) 4 }
            $hints = @(Get-HintTexts $e.known)
            if ($hints.Count -and -not $e.recommended) { & $add (New-Text (T 'dHints' @($hints -join ' · ')) 11.5 0.7 $null -Wrap) 6 }
        }
        $pin = Get-Pin $e
        if ($pin -and $pin.bad) { & $add (New-Text (T 'dPinBad') 12 1 '#ff6a8a' -Wrap) 6 }
        elseif ($pin) {
            & $add (New-Text "$(T $(if ($pin.from -eq 'known') { 'dPinKnown' } else { 'dPin' }) @($pin.short)) $(T $(if ($pin.kind -eq 'commit') { 'dPinCommit' } else { 'dPinTag' }))" 12 1 '#8aecff' -Wrap) 2
            if ($pin.sha256) { & $add (New-Text (T 'dPinSha' @($pin.sha256)) 11 0.7 $null -Wrap) 2 }
            # (What is installed, where that is another version than the pinned one.)
            $now = if ($st -eq 'Available' -or -not $r) { '' } elseif ($pin.kind -eq 'tag') { "$($r.release)" } elseif (-not $r.release) { "$($r.commit)" } else { '' }
            $same = if ($pin.kind -eq 'tag') { $now -eq $pin.tag } else { $pin.commit.StartsWith($now) }
            if ($now -and -not $same) { & $add (New-Text (T 'dPinOther' @($now)) 12 1 '#ffd166' -Wrap) 2 }
            $gap = New-Object Windows.Controls.Border; $gap.Height = 4; [void]$panel.Children.Add($gap)
        }
    }
    $sayOverview = {
        # How far PortWatch says it is.
        if ($e.own -or -not $e.scores) { & $add (New-Text (T $(if ($e.knownOnly) { 'ovKnown' } else { 'ovNone' })) 12 0.7 $null -Wrap) 8; & $sayMarks; return }
        $badges = @($(if ($e.verified) { T 'dVerified' } else { T 'dSelf' })) + @($(if ($e.gpu.Count) { T 'dGpu' @($e.gpu -join ', ') })) + @($e.approach) | Where-Object { $_ }
        & $add (New-Text ($badges -join '  ·  ') 11.5 1 '#fd8ab4' -Wrap)
        if ($e.summary) { & $add (New-Text $e.summary 12.5 0.95 $null -Wrap) 6 }
        & $head 'ovHow'
        $number = { param($v) if ($v -is [ValueType] -and $v -isnot [bool]) { [double]$v } else { $null } }
        # (The steps a project takes on its way: reached, partly, not yet.)
        $steps = New-Object Windows.Controls.WrapPanel; $steps.Margin = New-Edge 0 0 -6 4
        $names = (T 'ovSteps') -split '\|'; $i = 0
        foreach ($k in 'loads', 'boots', 'menu', 'world', 'playable') {
            $v = & $number $e.scores.$k
            $box = New-Object Windows.Controls.Border
            $box.CornerRadius = New-Object Windows.CornerRadius 9; $box.Padding = New-Edge 10 4 10 5; $box.Margin = New-Edge 0 0 6 6; $box.BorderThickness = New-Object Windows.Thickness 1
            $done = $null -ne $v -and $v -ge 1; $part = $null -ne $v -and $v -gt 0 -and $v -lt 1
            $box.Background = Get-Brush $(if ($done) { '#173d2c' } elseif ($part) { '#3d3317' } else { '#281a35' })
            $box.BorderBrush = Get-Brush $(if ($done) { '#3f9f74' } elseif ($part) { '#a8893a' } else { '#3a2a44' })
            $box.Child = New-Text "$(if ($done) { '✓' } elseif ($part) { '◐' } else { '○' })  $($names[$i])" 11.5 $(if ($done -or $part) { 1 } else { 0.6 }) $(if ($done) { '#9df0c0' } elseif ($part) { '#ffd166' } else { $null })
            [void]$steps.Children.Add($box); $i++
        }
        [void]$panel.Children.Add($steps)
        # (Its marks as bars.)
        $bar = {
            param($label, $part, $said)
            if ($null -eq $part) { return }
            $part = [math]::Max(0.0, [math]::Min(1.0, [double]$part))
            $g = New-Object Windows.Controls.Grid; $g.Margin = New-Edge 0 0 0 6
            foreach ($w in 128, 0, 86) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = if ($w) { New-Object Windows.GridLength $w } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($c) }
            $name = New-Text $label 11.5 0.8; $name.VerticalAlignment = 'Center'
            $track = New-Object Windows.Controls.Grid; $track.Height = 8; $track.VerticalAlignment = 'Center'
            $back = New-Object Windows.Controls.Border; $back.CornerRadius = New-Object Windows.CornerRadius 4; $back.Background = Get-Brush '#2e2038'
            [void]$track.Children.Add($back)
            $inner = New-Object Windows.Controls.Grid
            foreach ($w in $part, (1.0 - $part)) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = New-Object Windows.GridLength ([math]::Max(0.0001, $w)), ([Windows.GridUnitType]::Star); $inner.ColumnDefinitions.Add($c) }
            $fill = New-Object Windows.Controls.Border; $fill.CornerRadius = New-Object Windows.CornerRadius 4; $fill.Background = $window.FindResource('Glow')
            if ($part -gt 0) { [void]$inner.Children.Add($fill) }
            [void]$track.Children.Add($inner)
            $value = New-Text $said 11.5 1 '#ffb27a' -Bold; $value.HorizontalAlignment = 'Right'; $value.VerticalAlignment = 'Center'
            Add-Cell $g 0 $name; Add-Cell $g 1 $track; Add-Cell $g 2 $value
            [void]$panel.Children.Add($g)
        }
        foreach ($pair in @('story', 'ovStory'), @('render', 'ovRender'), @('stability', 'ovStability')) {
            $v = & $number $e.scores.($pair[0])
            if ($null -ne $v) { & $bar (T $pair[1]) $v (T 'ovPercent' @([int][math]::Round($v * 100))) }
        }
        # (The title itself goes at 30 frames a second: that is the bar's end.)
        if ($null -ne $e.fps) { & $bar (T 'ovFps') ([double]$e.fps / 30.0) (T 'ovFpsSaid' @((Format-Decimal $e.fps))) }
        if ($e.highlights.Count) { & $head 'ovGood'; foreach ($line in $e.highlights) { & $add (New-Text "+  $line" 11.5 0.9 '#9df0c0' -Wrap) 3 } }
        if ($e.blockers.Count) { & $head 'ovBad'; foreach ($line in $e.blockers) { & $add (New-Text "–  $line" 11.5 0.9 '#ffc49a' -Wrap) 3 } }
        $more = @($(if ($e.basedOn.Count) { T 'ovBased' @($e.basedOn -join ', ') })) + @($(if ($e.assessed) { T 'ovAssessed' @($(try { ([datetime]$e.assessed).ToString((T 'date').Split(' ')[0]) } catch { $e.assessed })) }))
        $more += @($(if ($null -ne $e.commits) { T 'ovActivity' @([int]$e.commits) })) + @($(if ($null -ne $e.issues) { T 'ovIssues' @([int]$e.issues) })) + @($(if ($null -ne $e.forks) { T 'ovForks' @([int]$e.forks) }))
        $more = @($more | Where-Object { $_ })
        if ($more.Count) { $line = New-Text ($more -join '  ·  ') 11 0.65 $null -Wrap; $line.Margin = New-Edge 0 8 0 4; [void]$panel.Children.Add($line) }
        & $sayMarks
        & $add (New-Text (T 'ovSource') 10.5 0.5 $null -Wrap) 0
    }
    $sayMine = {
        # What it ran at here.
        & $head 'hMine'
        if ($r -and [int]$r.samples) {
            $played = try { [datetime]::ParseExact("$($r.played)", 'yyyy-MM-dd HH:mm', $inv).ToString((T 'date')) } catch { '–' }
            & $add (New-Text (T 'mineAll' @([double]$r.mean, [int]$r.samples, [double]$r.last, (Format-Time $r.seconds), $played)) 12.5 1 '#ffb27a' -Bold -Wrap) 4
            # (Beyond the mean, of its last session: the median, the low end and the worst reading. A
            # record from before these were kept has none, and says nothing of them.)
            # (Under them, where that session kept them: its low figures without the warm-up and its peaks
            # of memory, launcher.ps1, Get-FiguresMore. Whoever points at these lines reads how each is counted.)
            if ([double]$r.lastMedian -gt 0) {
                $two = Get-FiguresMore @($r.lastMore)
                $lines = @((T 'mineLast' @([double]$r.lastMedian, [double]$r.lastLow, [double]$r.lastWorst)), $two.steady, $two.peaks) | Where-Object { $_ }
                foreach ($line in $lines) { $said = New-Text $line 11.5 0.95 '#ffb27a' -Wrap; $said.ToolTip = New-Tip (Get-FiguresTip); & $add $said $(if ($line -eq @($lines)[-1]) { 4 } else { 1 }) }
            }
            & $add (New-Text (T 'mineNote') 11 0.6 $null -Wrap) 4
            foreach ($k in @($r.runs.Keys | Sort-Object { -[double]$r.runs[$_].mean })) {
                $run = $r.runs[$k]
                if (-not [int]$run.samples) { continue }
                $label = try { Get-SummaryOf $run.set } catch { $k }
                & $add (New-Text ("$(T 'mineRun' @([double]$run.mean, (Format-Time $run.seconds)))   $label") 11.5 0.9 $null -Wrap) $(if ([double]$run.lastMedian -gt 0) { 0 } else { 3 })
                # (And of the last session with these settings, the same three.)
                if ([double]$run.lastMedian -gt 0) { & $add (New-Text (T 'mineRunLast' @([double]$run.lastMedian, [double]$run.lastLow, [double]$run.lastWorst)) 11 0.65 $null -Wrap) 4 }
            }
            $b = New-Button (T 'mineReset') 'reset'; $b.HorizontalAlignment = 'Left'; & $add $b 0
        } else { & $add (New-Text (T 'mineNone') 12 0.7 $null -Wrap) }
    }
    $sayState = {
        # Where it is and how far.
        & $head 'hState'
        if ($st -eq 'Available') { & $add (New-Text (T 'dNotHere') 12 0.8) }
        else {
            & $add (New-Text (T 'dAt' @($r.dir)) 11.5 0.8 $null -Wrap) 3
            $program = Find-Program $r.dir
            if ($program) { & $add (New-Text (T 'dProgram' @($program.Substring($r.dir.TrimEnd('\').Length + 1))) 11.5 0.8 $null -Wrap) 3 } else { & $add (New-Text (T 'dNoProgram') 12 1 '#ffb27a') 3 }
            if ($program -and (Split-Path $program -Leaf) -notin 'victory.exe', 'palmline.exe', 'larp.exe') { & $add (New-Text (T 'dOther') 11.5 1 '#8aecff' -Wrap) 3 }
            # (Under Windows 10: whether the newer Direct3D 12 the runtime needs lies beside its program.)
            $lacks = Get-AgilityNote $program $r
            if ($lacks) { & $add (New-Text "⚠ $lacks" 12 1 '#ffd166' -Wrap) 3 }
            $needs = @(Get-BuildNeeds $r)
            if ($needs.Count) { & $add (New-Text "$(T 'dNeeds' @($needs -join ', '))$(if (@(Get-Helpers $r).Count) { ' ' + (T 'dNeedsHelp') })" 12 1 '#ffd166' -Wrap) 3 }
            # (Submodule folders its checkout names that are empty: a build would want what is in them.)
            $empty = @(if (Test-Path -LiteralPath (Join-Path $r.dir '.git')) { Get-SubmodulesMissing $r.dir })
            if ($empty.Count) { & $add (New-Text (T 'dSubmodules' @((Get-Short ($empty -join ', ') 160))) 12 1 '#ffd166' -Wrap) 3 }
            if ($r.release) { & $add (New-Text (T 'dRelease' @($r.release)) 11.5 1 '#8aecff' -Wrap) 3 }
            if ($r.commit) {
                $version = Get-SourceVersion $r.dir
                & $add (New-Text $(if ($version) { T 'dCommitV' @($version, $r.commit, $r.built) } else { T 'dCommit' @($r.commit, $r.built) }) 11.5 0.8) 3
            }
            $room = Get-ForkSize $e $r
            & $add (New-Text $room 11.5 0.8 $null -Wrap) 3
            if ($r.newer) { & $add (New-Text (T 'dNewer' @($r.newer)) 12 1 '#ffd166') 3 }
            # (A checkout the launcher downloaded: what is new in a newer commit it has already, before
            # an update sets it to that one; and the commit from before its last update, where the way
            # back leads, or why that way is not offered.)
            $co = Get-Checkout $e
            if ($co -and $co.news -and $co.news.count) {
                if ($co.newsOf -eq 'before') { & $add (New-Text (T 'dNewsBefore' @($co.old.Substring(0, 7))) 12 1 '#ffd166' -Wrap) 3 }
                & $add (New-Text (@(Get-NewsLines $co.news) -join "`n") 11.5 0.9 $null -Wrap) 3
            }
            if ($co -and $co.before) { & $add (New-Text (T 'dBefore' @($co.before.commit.Substring(0, 7), $co.before.subject)) 11.5 0.8 $null -Wrap) 3 }
            elseif ($co -and $co.pinned) { & $add (New-Text (T 'dBeforePinned' @($co.old.Substring(0, 7), $co.held.Substring(0, 7))) 11.5 0.8 $null -Wrap) 3 }
        }
    }
    $saySettings = {
        # Its own settings.
        & $head 'hSettings'
        if (-not ($r -and $r.local)) { & $add (New-Field (T 'sBranch') $(if ($r) { $r.branch } else { $e.branch }) 'branch') 0 }
        $auto = if ($r -and $r.dir -and (Test-Path -LiteralPath $r.dir)) { @(Get-BuildRecipe $r -Automatic) -join '  ;  ' } else { '' }
        # (With nothing typed, what the launcher's list says of its build goes before what is read from the project.)
        $listed = if ($e.known -and -not ($r -and "$($r.build)".Trim())) { "$($e.known.build)" } else { '' }
        & $add (New-Field $(if ($listed) { "$(T 'sBuild')  ·  $(T 'sBuildKnown' @($listed))" } elseif ($auto) { "$(T 'sBuild')  ·  $(T 'sBuildAuto' @($auto))" } else { T 'sBuild' }) $(if ($r) { $r.build }) 'build') 0
        & $add (New-Field (T 'sArgs') $(if ($r) { $r.args }) 'args') 0
        if ($e.key -eq $script:forkKey) { & $add (New-Text $(if ($script:starterNotes.Count) { T 'sArgsHas' @($script:starterNotes -join '   ') } elseif ($script:starter -eq 'direct') { T 'sArgsNone' } else { '' }) 11 0.6 $null -Wrap) 6 }
        # (What its start takes as plain switches: one click each.)
        if ($e.key -eq $script:forkKey -and $script:starterFlags.Count) {
            $flags = New-Object Windows.Controls.WrapPanel; $flags.Margin = New-Edge 0 0 -6 6
            $have = @(Split-Arguments $r.args)
            foreach ($flag in $script:starterFlags) { [void]$flags.Children.Add((New-Button $(if ($have -contains $flag) { "✓ $flag" } else { $flag }) "flag:$flag" (T 'flagTip'))) }
            [void]$panel.Children.Add($flags)
        }
        # (What its start takes as one of several values: a row of them each.)
        if ($e.key -eq $script:forkKey -and $script:starterChoices.Count) {
            $tokens = @(Split-Arguments $r.args)
            foreach ($name in $script:starterChoices.Keys) {
                $choice = $script:starterChoices[$name]
                $at = [array]::IndexOf($tokens, "-$name"); $now = if ($at -ge 0 -and $at + 1 -lt $tokens.Count) { $tokens[$at + 1] } else { '' }
                $row = New-Object Windows.Controls.WrapPanel; $row.Margin = New-Edge 0 0 -6 6
                $label = New-Text "-$name" 11.5 0.7; $label.VerticalAlignment = 'Center'; $label.Margin = New-Edge 0 0 8 6; [void]$row.Children.Add($label)
                foreach ($value in $choice.values) {
                    $said = if ($value -eq $choice.usual) { T 'choiceUsual' @($value) } else { $value }
                    [void]$row.Children.Add((New-Button $(if ($now -eq $value) { "✓ $said" } else { $said }) "choice:$name=$value" (T 'choiceTip' @($choice.usual))))
                }
                [void]$panel.Children.Add($row)
            }
        }
        & $add (New-Field (T 'sSwitches') $(if ($r) { $r.switches }) 'switches') 0
        # Its program and the network: what Windows Firewall does with it now (launcher.ps1,
        # Get-Net), what a block would mean, and the two buttons that make and remove one.
        $program = if ($r -and $r.dir) { Find-Program $r.dir } else { $null }
        if ($program) {
            & $head 'hNet'
            $net = Get-Net $program
            & $add (New-Text $(if ($net) { Get-NetLine $net } else { T 'netReading' }) 12 1 $(if ($net -and $net.in -and $net.out -and $net.on -and -not $net.error) { '#7ef0b0' } elseif ($net -and ($net.in -or $net.out) -and -not $net.error) { '#ffd166' } else { $null }) -Wrap) 4
            & $add (New-Text (T 'netSay' @($program)) 11 0.6 $null -Wrap) 6
            $buttons = New-Object Windows.Controls.WrapPanel; $buttons.Margin = New-Edge 0 0 -6 0
            foreach ($pair in @('netBlock', 'block', 'netBlockTip'), @('netUnblock', 'unblock', 'netUnblockTip')) { $b = New-Button (T $pair[0]) $pair[1] (T $pair[2]); $script:forkParts["b:$($pair[1])"] = $b; [void]$buttons.Children.Add($b) }
            [void]$panel.Children.Add($buttons)
        }
    }
    $sayButtons = {
        # What can be done with it.
        $buttons = New-Object Windows.Controls.WrapPanel; $buttons.Margin = New-Edge 0 6 -6 0
        $put = { param($text, $tag, $tip = $null) $b = New-Button (T $text) $tag $tip; $script:forkParts["b:$tag"] = $b; [void]$buttons.Children.Add($b) }
        $git = $r -and $r.dir -and (Test-Path -LiteralPath (Join-Path $r.dir '.git'))
        # (A project that takes in a file it supplies apart is not built in the same go: only fetched.)
    $apart = $r -and $r.needs -and ($st -eq 'Available' -or @(Get-BuildNeeds $r).Count)
    if ($e.url -and -not ($r -and $r.local)) {
        $source = $r -and $r.dir -and (Test-Path -LiteralPath (Join-Path $r.dir '.git'))
        if ($st -eq 'Available' -or -not $source) {
            & $put $(if ($apart) { 'bDownload' } else { 'bInstall' }) 'install' $(if ($apart) { T 'bDownloadTip' })
            if (-not $apart) { & $put 'bOnly' 'download' (T 'bOnlyTip') }
        }
        else { & $put $(if ($apart) { 'bUpdateOnly' } else { 'bUpdate' }) 'install' (T 'bUpdateTip') }
        # (A program the project publishes ready-made, if its latest release has one.)
        $asset = Get-ReleaseAsset $e $r
        if ($asset -and "$($r.release)" -ne $asset.tag) {
            # (A pinned version is offered as that, with what its file is compared with.)
            $b = if ($asset.pinned) { New-Button (T 'bReleasePin' @($asset.tag)) 'release' (T $(if ($asset.pin) { 'bReleasePinTip' } else { 'bReleasePinTipNone' }) @($asset.tag, $asset.name)) }
                else { New-Button (T 'bRelease' @($asset.tag)) 'release' (T 'bReleaseTip' @($asset.name, ($asset.size / 1MB))) }
            $script:forkParts['b:release'] = $b; [void]$buttons.Children.Add($b)
            # (The last fetch of this very file failed: it can be asked for once more.)
            if (Test-FetchFailed $e.key $asset) { & $put 'bRetry' 'retry' (T 'bRetryTip' @($asset.name, $asset.url)) }
        }
    }
        if ($st -ne 'Available') {
            if (-not $r.release) { & $put 'bBuild' 'build' }
            # (Submodules its checkout names and does not have: fetched when asked, never by themselves.)
            $empty = @(if ($git) { Get-SubmodulesMissing $r.dir })
            if ($empty.Count) { & $put 'bSubmodules' 'submodules' (T 'bSubmodulesTip' @((Get-Short ($empty -join ', ') 160))) }
            if (Find-Program $r.dir) { & $put 'bUse' 'use'; & $put 'bPlay' 'play' }
            & $put 'bFolder' 'folder'
        }
        # (A ready-made version: the one before it, kept beside it when this one was installed, can be put back.)
        if ($r -and $r.release -and $r.dir -and $st -ne 'Available') {
            $before = Get-ReleaseBefore $r
            & $put 'bBack' 'back' $(if ($before) { T 'bBackTip' @($(if ($before.tag) { $before.tag } else { T 'backUnknown' })) } else { T 'bBackNone' })
        }
        # (A checkout: the commit it was at before its last update can be gone back to, where one is
        # remembered, is still in the checkout, and no pin that is on holds the project elsewhere.)
        $co = if ($st -ne 'Available') { Get-Checkout $e } else { $null }
        if ($co -and $co.before) { & $put 'bBefore' 'before' (T 'bBeforeTip' @($co.before.commit.Substring(0, 7), $co.before.subject)) }
        # The version it is held at: the one installed can be pinned; a pin can be left; and one
        # of the launcher's list that was left can be taken again.
        $pin = Get-Pin $e
        $say = { param($label, $tag, $tip) $b = New-Button $label $tag $tip; $script:forkParts["b:$tag"] = $b; [void]$buttons.Children.Add($b) }
        if ($r -and -not $r.local -and $st -ne 'Available') {
            if ($r.release) { if (-not ($pin -and $pin.from -eq 'own' -and $pin.tag -eq "$($r.release)")) { & $say (T 'bPinVersion' @($r.release)) 'pinversion' (T 'bPinVersionTip') } }
            elseif ($git -and -not ($pin -and $pin.from -eq 'own' -and "$($r.commit)" -and $pin.commit.StartsWith("$($r.commit)"))) { & $say (T 'bPinState') 'pinversion' (T 'bPinStateTip') }
        }
        if ($pin) { & $say (T $(if ($pin.kind -eq 'tag') { 'bUnpinRelease' } else { 'bUnpinBranch' })) 'unpin' (T 'bUnpinTip' @($pin.short)) }
        elseif ($r -and $r.pinOff -and $e.known -and $e.known.pin) { & $say (T 'bPinKnown' @($(if ($e.known.pin.commit) { $e.known.pin.commit.Substring(0, 7) } else { $e.known.pin.tag }))) 'pinknown' (T 'bPinKnownTip') }
        $place = Get-ReleasePlace $e $r
        if ($e.repo -or ($place -and $place.kind -ne 'github')) { & $put 'bWeb' 'web' }
        if ($e.repo) { & $put 'bFork' 'fork' }
        # (A GitHub repository whose README sends it elsewhere: followed there, or not, by its owner's word.)
        $moved = if ($r -and -not $r.local) { Get-Moved $e $r } else { $null }
        if ($moved) { & $say $(if ($moved.off) { T 'bMovedOn' @($moved.place.host) } else { T 'bMovedOff' }) $(if ($moved.off) { 'movedon' } else { 'movedoff' }) $(if ($moved.off) { T 'bMovedOnTip' @($moved.url) } else { T 'bMovedOffTip' @($e.repo) }) }
        & $put $(if ($r -and $r.pinned) { 'bPinned' } else { 'bPin' }) 'pin'
        if ($r -and $r.local) { & $put 'bRemove' 'remove' } elseif ($st -ne 'Available') { & $put 'bUninstall' 'uninstall' }
        [void]$panel.Children.Add($buttons)
    }
    $sayHelpers = {
        # What the fork brings to fetch things it needs beyond its source (files of a card's maker,
        # a newer Direct3D): its own scripts, run in a window of their own where they can ask and say.
        $helpers = @(Get-Helpers $r)
        if ($helpers.Count) {
            & $head 'hHelpers'
            & $add (New-Text (T 'helpersSay') 11 0.6 $null -Wrap) 6
            $wrap = New-Object Windows.Controls.WrapPanel; $wrap.Margin = New-Edge 0 0 -6 0
            foreach ($file in $helpers) { [void]$wrap.Children.Add((New-Button $file "helper:$file")) }
            [void]$panel.Children.Add($wrap)
        }
    }
    # What can be done with it stands first. A project that is here: where it is and what it
    # still needs, what it ran at, its settings, and last what is said of it; one that is not
    # here yet: what is said of it before the rest.
    # (A key that waits to be pressed waits only while its part is shown.)
    if ($script:forkTab -ne 'keys') { $script:keyCatch = $null }
    switch ($script:forkTab) {
        'general' { & $sayButtons; & $sayAbout; & $sayHelpers; & $sayState; & $sayMine }
        'settings' { & $saySettings }
        'keys' { Show-Controls $panel $r }
        'options' { Show-ForkOptions $panel $e $r }
        default { & $sayAbout; & $sayOverview }
    }
    Show-ForkButtons
}
# The fork's own scripts that make something ready which is not in its source (a file that is
# supplied apart, a card maker's files, a newer Direct3D): in its folder and in scripts\, by
# what their names begin with.
function Get-Helpers($r) {
    if (-not $r -or -not $r.dir -or -not (Test-Path -LiteralPath $r.dir)) { return @() }
    $ws = Get-Workspace $r.dir
    $named = '^(get|setup|install|init|initialize|prepare|bootstrap|fetch|download)[-_.]'
    $found = @()
    # (In the checkout's own folder and in its runtime's workspace, where that lies further down:
    # named from the checkout on.)
    foreach ($base in @(@($r.dir, $ws) | Where-Object { $_ } | ForEach-Object { "$_".TrimEnd('\') } | Select-Object -Unique)) {
        $rel = if ($base.Length -gt "$($r.dir)".TrimEnd('\').Length) { $base.Substring("$($r.dir)".TrimEnd('\').Length + 1) + '\' } else { '' }
        $found += @(Get-ChildItem -LiteralPath $base -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.cmd', '.ps1' -and ($_.Name -match $named -or $_.BaseName -match '^(setup|install|init|bootstrap)$') } | Sort-Object Name | ForEach-Object { "$rel$($_.Name)" })
        if (Test-Path -LiteralPath (Join-Path $base 'scripts')) { $found += @(Get-ChildItem -LiteralPath (Join-Path $base 'scripts') -Filter '*.ps1' -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match $named } | Sort-Object Name | ForEach-Object { "${rel}scripts\$($_.Name)" }) }
    }
    @($found | Select-Object -Unique | Select-Object -First 10)
}
# What a checkout's source takes in at build time and does not have: files named by
# include_bytes!("...") or include_str!("...") that are not there. A fork that supplies such a
# file apart from its source cannot be built before that file is made ready (by a script of its
# own, see Get-Helpers). The places the source names are read once per checkout; whether the
# files are there is looked at every time.
$script:needsOf = @{}
function Get-BuildNeeds($r, [switch]$Fresh) {
    if (-not $r -or -not $r.dir -or -not (Test-Path -LiteralPath $r.dir)) { return @() }
    $ws = Get-Workspace $r.dir
    if ($Fresh -or -not $script:needsOf.ContainsKey($ws)) {
        $named = @()
        $folders = @('crates', 'apps', 'src', 'xtask' | ForEach-Object { Join-Path $ws $_ } | Where-Object { Test-Path -LiteralPath $_ })
        if ($folders.Count) {
            foreach ($hit in @(Get-ChildItem -LiteralPath $folders -Recurse -Filter '*.rs' -File -ErrorAction SilentlyContinue | Select-String -Pattern 'include_(?:bytes|str)!\(\s*"([^"]+)"\s*\)' -AllMatches -ErrorAction SilentlyContinue)) {
                foreach ($m in $hit.Matches) { $named += Join-Path (Split-Path $hit.Path) $m.Groups[1].Value.Replace('/', '\') }
            }
        }
        $script:needsOf[$ws] = @($named | Select-Object -Unique)
    }
    $missing = @($script:needsOf[$ws] | Where-Object { -not (Test-Path -LiteralPath $_) } | ForEach-Object { $_.Substring($ws.TrimEnd('\').Length + 1) } | Select-Object -First 6)
    # (Kept with the project: one that wanted a step first is offered as a download, not as a
    # download and a build, the next time too.)
    if ($missing.Count) { $r.needs = $true }
    $missing
}
# What a project can do about upscaling and frames in between, as marks: `dlss` (NVIDIA's
# upscaler), `fg` (NVIDIA's frame generation), `fsrfg` (AMD's, which runs on any card). Of a
# fork that is built here it is looked up in its program (once per build); of one that is only
# on the list, in what PortWatch says of it.
function Get-Marks($e) {
    $r = $e.rec
    $program = if ($r -and $r.dir) { Find-Program $r.dir } else { $null }
    if ($program) {
        $at = (Get-Item -LiteralPath $program).LastWriteTimeUtc.ToString('yyyyMMddHHmmss')
        if ("$($r.hasAt)" -ne $at) {
            $found = @()
            try {
                $text = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($program))
                $in = { param($word) $text.IndexOf($word, [StringComparison]::OrdinalIgnoreCase) -ge 0 }
                if ((& $in 'VICTORY_DLSS') -or (& $in 'nvngx_dlss') -or (& $in 'sl.dlss')) { $found += 'dlss' }
                if ((& $in 'VICTORY_FRAMEGEN') -or (& $in 'dlss_g') -or (& $in 'dlssg')) { $found += 'fg' }
                if ((& $in 'FSR_FRAMEGEN') -or (& $in 'fidelityfx_framegeneration') -or (& $in 'ffx_frameinterpolation')) { $found += 'fsrfg' }
                $text = $null
            } catch { }
            $r.has = $found -join ','; $r.hasAt = $at
        }
        return @{ marks = @("$($r.has)" -split ',' | Where-Object { $_ }); sure = $true }
    }
    $said = (@($e.name, $e.summary) + @($e.highlights)) -join ' '
    $found = @()
    if ($said -match '(?i)\bDLSS\b') { $found += 'dlss' }
    if ($said -match '(?i)DLSS[^.]{0,40}frame gen|frame gen[^.]{0,40}DLSS|\bMFG\b') { $found += 'fg' }
    if ($said -match '(?i)FSR ?3|FSR[^.]{0,30}frame gen|frame gen[^.]{0,30}FSR') { $found += 'fsrfg' }
    if ($found -notcontains 'fg' -and $found -notcontains 'fsrfg' -and $said -match '(?i)frame gen') { $found += $(if ($found -contains 'dlss') { 'fg' } else { 'fsrfg' }) }
    @{ marks = $found; sure = $false }
}
$markColour = @{ dlss = '#8fd400'; fg = '#8fd400'; fsrfg = '#ff7a66' }
function New-Mark($mark, [bool]$sure) {
    $b = New-Object Windows.Controls.Border
    $b.CornerRadius = 5; $b.BorderThickness = 1; $b.BorderBrush = Get-Brush $markColour[$mark]; $b.Padding = New-Edge 5 0 5 1; $b.Margin = New-Edge 6 0 0 0; $b.VerticalAlignment = 'Center'
    $b.Child = New-Text (T "markShort_$mark") 9.5 1 $markColour[$mark] -Bold
    $b.ToolTip = "$(T "markTip_$mark")  $(if ($sure) { T 'markSure' } else { T 'markSaid' })"
    $b
}
# A mark of the same shape with a text of its own (recommended; pinned to a version).
function New-Tag($text, $colour, $tip = $null) {
    $b = New-Object Windows.Controls.Border
    $b.CornerRadius = 5; $b.BorderThickness = 1; $b.BorderBrush = Get-Brush $colour; $b.Padding = New-Edge 5 0 5 1; $b.VerticalAlignment = 'Center'
    $b.Child = New-Text $text 9.5 1 $colour -Bold
    if ($tip) { $b.ToolTip = $tip }
    $b
}
# While a step runs (or the title), nothing that would start another or take a fork away.
function Show-ForkButtons {
    $busy = $ui.Stop.IsEnabled
    $runs = (Test-Running)
    foreach ($tag in 'install', 'download', 'release', 'retry', 'build', 'submodules', 'before', 'uninstall', 'use', 'pinversion', 'unpin', 'pinknown', 'movedoff', 'movedon') { $b = $script:forkParts["b:$tag"]; if ($b) { $b.IsEnabled = -not $busy -and -not ($runs -and $script:pick -eq $script:forkKey) } }
    # (A checkout that lacks a file its source takes in is not built: only once the file is there.)
    $e = if ($script:pick) { Get-Entry $script:pick } else { $null }
    $b = $script:forkParts['b:build']
    if ($b -and $e -and $e.rec -and @(Get-BuildNeeds $e.rec).Count) { $b.IsEnabled = $false; $b.ToolTip = T 'needsTip' }
    # (A project that can no longer be downloaded: what would fetch from its repository is shown,
    # not offered, and says why. What is here stays as it is: start, settings, a build from the copy.)
    $gone = if ($e) { Get-ForkGone $e } else { $null }
    if ($gone) {
        foreach ($tag in 'install', 'download', 'release', 'retry', 'fork') {
            $b = $script:forkParts["b:$tag"]
            if ($b) { $b.IsEnabled = $false; $b.ToolTip = New-Tip ((T 'goneOff' @((Get-GoneShort $gone))) + ' ' + (Get-GoneText $gone)); [Windows.Controls.ToolTipService]::SetShowOnDisabled($b, $true) }
        }
    }
    $b = $script:forkParts['b:play']; if ($b) { $b.IsEnabled = -not $busy -and -not $runs }
    $b = $script:forkParts['b:remove']; if ($b) { $b.IsEnabled = $script:pick -ne $script:forkKey; if (-not $b.IsEnabled) { $b.ToolTip = T 'inUse' } }
    $b = $script:forkParts['b:uninstall']; if ($b -and $script:pick -eq $script:forkKey -and $runs) { $b.IsEnabled = $false }
    # (The version before: only where one lies beside the one installed, and not while that one runs.)
    $b = $script:forkParts['b:back']
    if ($b) { $b.IsEnabled = [bool](-not $busy -and -not ($runs -and $script:pick -eq $script:forkKey) -and $e -and $e.rec -and (Get-ReleaseBefore $e.rec)) }
    # (The firewall's rules: not while a change of them is on its way, and nothing to remove
    # where none of them is this launcher's.)
    $b = $script:forkParts['b:block']; if ($b) { $b.IsEnabled = -not $script:netChange }
    $b = $script:forkParts['b:unblock']
    if ($b) {
        $program = if ($e -and $e.rec -and $e.rec.dir) { Find-Program $e.rec.dir } else { $null }
        $net = if ($program) { Get-Net $program } else { $null }
        $b.IsEnabled = [bool](-not $script:netChange -and $net -and [int]$net.ours -gt 0)
        if ($net -and -not [int]$net.ours) { $b.ToolTip = T 'netNotOurs' }
    }
    foreach ($n in 'FCheck', 'FTools') { $ui[$n].IsEnabled = -not $busy }
}
function Set-ForkField($name, $value) {
    $e = Get-Entry $script:pick; if (-not $e) { return }
    $value = "$value".Trim()
    if (-not $e.rec -and -not $value) { return }
    $r = Get-Record $e
    if ($name -eq 'branch' -and $value -and ($value -notmatch '^[A-Za-z0-9_][A-Za-z0-9_./-]*$' -or $value.Contains('..'))) { $script:forkParts.branch.Text = "$($r.branch)"; return }
    if ("$($r[$name])" -eq $value) { return }
    $r[$name] = $value; Save-Config
    if ($e.key -eq $script:forkKey) { Update-Form }
}

# ---- The tools a build needs ----
function Find-Tools {
    $place = {
        param($name, $places)
        $c = Get-Command $name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($c) { return $c.Source }
        foreach ($p in $places) { if ($p -and (Test-Path -LiteralPath $p -PathType Leaf)) { return $p } }
        $null
    }
    $pf = $env:ProgramFiles; $pf86 = ${env:ProgramFiles(x86)}
    $git = & $place 'git.exe' @("$pf\Git\cmd\git.exe", "$pf86\Git\cmd\git.exe", "$env:LOCALAPPDATA\Programs\Git\cmd\git.exe")
    $cargo = & $place 'cargo.exe' @($(if ($env:CARGO_HOME) { "$env:CARGO_HOME\bin\cargo.exe" }), "$env:USERPROFILE\.cargo\bin\cargo.exe")
    $winget = & $place 'winget.exe' @("$env:LOCALAPPDATA\Microsoft\WindowsApps\winget.exe")
    # The C++ build tools: any Visual Studio (the Build Tools too) with the 64-bit linker Rust uses.
    $roots = @()
    $vswhere = "$pf86\Microsoft Visual Studio\Installer\vswhere.exe"
    if (Test-Path -LiteralPath $vswhere) { try { $roots += @(& $vswhere -all -products * -property installationPath 2>$null) } catch { } }
    foreach ($base in $pf, $pf86) { if ($base) { $roots += @(Get-ChildItem "$base\Microsoft Visual Studio\*\*" -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName }) } }
    $msvc = [bool]($roots | Where-Object { $_ -and (Test-Path (Join-Path $_ 'VC\Tools\MSVC\*\bin\Hostx64\x64\link.exe')) } | Select-Object -First 1)
    # Python, for a project whose build has a script of its own in it (not the entry Windows puts
    # on the path that only opens the Store).
    $python = Get-Command python.exe, py.exe -CommandType Application -ErrorAction SilentlyContinue | Where-Object { $_.Source -notlike '*\WindowsApps\*' } | Select-Object -First 1 | ForEach-Object { $_.Source }
    if (-not $python) { $python = Get-ChildItem "$env:LOCALAPPDATA\Programs\Python\Python3*\python.exe", "$pf\Python3*\python.exe" -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1 | ForEach-Object { $_.FullName } }
    # (What some projects' builds run besides: CMake and Ninja (also the ones Visual Studio brings),
    # PowerShell 7, Node and .NET. Only looked for; asked for when a project's build wants one.)
    $vsCmake = $roots | Where-Object { $_ } | ForEach-Object { Join-Path $_ 'Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe' }
    $vsNinja = $roots | Where-Object { $_ } | ForEach-Object { Join-Path $_ 'Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja\ninja.exe' }
    $cmake = & $place 'cmake.exe' @(@("$pf\CMake\bin\cmake.exe") + @($vsCmake))
    $ninja = & $place 'ninja.exe' @($vsNinja)
    $pwsh = & $place 'pwsh.exe' @("$pf\PowerShell\7\pwsh.exe")
    $node = & $place 'node.exe' @("$pf\nodejs\node.exe")
    $dotnet = & $place 'dotnet.exe' @("$pf\dotnet\dotnet.exe")
    $script:tools = @{ git = $git; cargo = $cargo; msvc = $msvc; winget = $winget; python = $python; cmake = $cmake; ninja = $ninja; pwsh = $pwsh; node = $node; dotnet = $dotnet }
    # (cargo runs rustc and git by their names: their folders are on this window's path.)
    foreach ($t in $git, $cargo) {
        if ($t -and $t.Contains('\')) { $d = Split-Path $t; if (($env:PATH -split ';') -notcontains $d) { $env:PATH = "$d;$env:PATH" } }
    }
}
function Get-Missing {
    $need = @()
    if (-not $script:tools.git) { $need += 'Git' }
    if (-not $script:tools.cargo) { $need += 'Rust' }
    if (-not $script:tools.msvc) { $need += T 'toolMsvc' }
    # (Asked for only once a project's build was seen to want it.)
    if ($script:needPython -and -not $script:tools.python) { $need += 'Python' }
    $need
}
# Of the tools a project's source says its build runs (launcher-detect.ps1), the ones not here, by name.
function Get-ToolsLacking($wanted) {
    if (-not $script:tools) { Find-Tools }
    $names = @{ cargo = 'Rust (cargo)'; msvc = (T 'toolMsvc'); cmake = 'CMake'; ninja = 'Ninja'; python = 'Python'; pwsh = 'PowerShell 7 (pwsh)'; node = 'Node.js'; dotnet = '.NET SDK'; git = 'Git' }
    @($wanted | Where-Object { $names.ContainsKey("$_") -and -not $script:tools["$_"] } | ForEach-Object { $names["$_"] } | Select-Object -Unique)
}
# The program names a checkout's source builds (its runtime's [[bin]] or package name).
function Get-SrcExeNames($dir) {
    if (-not (Get-Command Get-SrcFacts -ErrorAction SilentlyContinue)) { return @() }
    $f = Get-SrcFacts $dir
    if ($f -and $f.exe) { @("$($f.exe).exe") } else { @() }
}
function Show-Tools {
    if (-not $script:tools) { return }
    $mark = { param($ok) if ($ok) { '✓' } else { '✗' } }
    $ui.FToolsText.Text = "$(& $mark $script:tools.git) Git   ·   $(& $mark $script:tools.cargo) Rust (cargo)   ·   $(& $mark $script:tools.msvc) $(T 'toolMsvc')   ·   $(if ($script:tools.python) { '✓ Python' } elseif ($script:needPython) { '✗ Python' } else { T 'toolPython' })"
    $need = @(Get-Missing)
    $ui.FTools.Visibility = $(if ($need.Count) { 'Visible' } else { 'Collapsed' })
    $ui.FTools.ToolTip = $(if ($script:tools.winget) { T 'fToolsTip' @($need -join ', ') } else { T 'noWinget' })
}
# What winget is called with for each thing missing (Rust last: its installer looks for the linker).
function Get-ToolSteps {
    $common = '--exact', '--source', 'winget', '--accept-package-agreements', '--accept-source-agreements'
    $steps = @()
    if (-not $script:tools.git) { $steps += , @('Git', (@('install', '--id', 'Git.Git') + $common + '--silent')) }
    if (-not $script:tools.msvc) { $steps += , @((T 'toolMsvc'), (@('install', '--id', 'Microsoft.VisualStudio.2022.BuildTools') + $common + @('--override', '--wait --passive --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended'))) }
    if (-not $script:tools.cargo) { $steps += , @('Rust', (@('install', '--id', 'Rustlang.Rustup') + $common + '--silent')) }
    if ($script:needPython -and -not $script:tools.python) { $steps += , @('Python', (@('install', '--id', 'Python.Python.3.12') + $common + '--silent')) }
    $steps
}
# The launcher installs nothing on the computer: it shows the exact winget commands for what is
# missing and puts them on the clipboard, for the owner to run them where and when they like.
function Install-Tools {
    if ($script:edition) { return }
    Find-Tools
    $steps = @(Get-ToolSteps)
    if (-not $steps.Count) { Show-Tools; Say (T 'toolsAgain'); return }
    $lines = @($steps | ForEach-Object { 'winget ' + (@($_[1] | ForEach-Object { if ("$_" -match '\s') { "`"$_`"" } else { "$_" } }) -join ' ') })
    try { [Windows.Clipboard]::SetText(($lines -join "`r`n")) } catch { }
    Say "$(T 'toolsCommands' @($lines.Count))`n$($lines -join "`n")$(if (-not $script:tools.winget) { "`n" + (T 'noWinget') })"
    Find-Tools; Show-Tools
}

# ---- Download, build, update ----
function Get-InstallDir { if ($config.installDir) { $config.installDir } else { Join-Path $state 'forks' } }
# The folder of a checkout its runtime's Cargo workspace is in: as its source says
# (launcher-detect.ps1: the workspace with the engine and the program that runs a title, which
# may lie further down, in runtime\, engine\base-d\, larp-src\ ...), else its own folder where its
# Cargo.toml is there, else the first one down with one.
function Get-Workspace($dir) {
    if (-not $dir -or -not (Test-Path -LiteralPath $dir)) { return $dir }
    if (Get-Command Get-SrcFacts -ErrorAction SilentlyContinue) { $f = Get-SrcFacts $dir; if ($f -and $f.ws) { return $f.ws } }
    if (Test-Path -LiteralPath (Join-Path $dir 'Cargo.toml')) { return $dir }
    $sub = Get-ChildItem -LiteralPath $dir -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'Cargo.toml') } | Select-Object -First 1
    if ($sub) { $sub.FullName } else { $dir }
}
# What cargo is called with: what the owner typed, else the build the fork's own start script
# takes by itself (target\release or target\diag), else the diagnostics build where the project
# has that profile (the upstream's scripts start it), else the release build.
function Get-BuildArgs($r, [switch]$Automatic) {
    $typed = "$($r.build)".Trim() -replace '^cargo\s+', ''
    if ($typed -and -not $Automatic) { return @($typed -split '\s+') }
    $ws = Get-Workspace $r.dir
    $toml = Join-Path $ws 'Cargo.toml'
    if (-not (Test-Path -LiteralPath $toml)) { return @() }
    $text = Get-Content -LiteralPath $toml -Raw
    $package = 'apps\victory', 'crates\victory', 'victory', 'apps\palmline', 'apps\larp' | Where-Object { Test-Path -LiteralPath (Join-Path $ws "$_\Cargo.toml") } | Select-Object -First 1
    $profile = ''
    # (Palmline's program is apps\palmline, larp's apps\larp; their READMEs and packages take the release build.)
    if ($package -in 'apps\palmline', 'apps\larp') { $profile = 'release' }
    foreach ($name in 'play-nvidia', 'play') {
        $file = Join-Path $ws "scripts\$name.ps1"
        if (-not (Test-Path -LiteralPath $file)) { continue }
        $raw = Get-Content -LiteralPath $file -Raw
        if ($raw -match '(?m)^\s*&\s*"\$PSScriptRoot\\([A-Za-z0-9_.-]+\.ps1)"\s+@args\s*$' -and (Test-Path -LiteralPath (Join-Path $ws "scripts\$($matches[1])"))) { $raw = Get-Content -LiteralPath (Join-Path $ws "scripts\$($matches[1])") -Raw }
        if ($raw -match "\[string\]\s*\`$Build\s*=\s*'(diag|release)'") { $profile = $matches[1] }
        break
    }
    if (-not $profile) { $profile = if ($text -match '(?m)^\[profile\.diag\]') { 'diag' } else { 'release' } }
    $a = @('build')
    if ($profile -eq 'diag' -and $text -match '(?m)^\[profile\.diag\]') { $a += '--profile', 'diag' } else { $a += '--release'; $profile = 'release' }
    if (Test-Path -LiteralPath (Join-Path $ws 'Cargo.lock')) { $a += '--locked' }
    if ($package) {
        $a += '-p', (Split-Path $package -Leaf)
        if ($profile -eq 'diag' -and (Get-Content -LiteralPath (Join-Path $ws "$package\Cargo.toml") -Raw) -match '(?m)^diagnostics\s*=') { $a += '--features', 'diagnostics' }
    }
    $a
}
# How a project is built, as lines of commands in order. What the owner typed for it (several
# with ; between them); else what the project says: the first `cargo build ...` of its README's
# sections about building and running, and beside it the Python scripts of its own that the
# README runs there and whose names say they build or set up (a runtime that fetches and patches
# its engine with one); else the build its start script takes, else the release build
# (Get-BuildArgs). Only plain lines are taken: none with a placeholder or a variable in it.
function Get-BuildRecipe($r, [switch]$Automatic) {
    $typed = "$($r.build)".Trim()
    # (Nothing typed: how the launcher's own list says this project is built, where it says so.)
    if (-not $typed -and -not $Automatic) { $listed = Get-KnownOf $r; if ($listed) { $typed = "$($listed.build)".Trim() } }
    if ($typed -and -not $Automatic) {
        $script:recipeFrom = 'ws'
        return @($typed -split '\s*;\s*' | Where-Object { $_ } | ForEach-Object { if ($_ -match '^(cargo|python3?|py|powershell|pwsh)\s|^\.?[\\/]?[A-Za-z0-9_.\\/-]+\.(ps1|cmd|py)(\s|$)') { $_ } else { "cargo $_" } })
    }
    if (-not $r.dir -or -not (Test-Path -LiteralPath $r.dir)) { return @() }
    # (What the source says, read by launcher-detect.ps1: a line that runs further down begins
    # with `cd <folder> && `, every line runs from the checkout on.)
    if (Get-Command Get-SrcFacts -ErrorAction SilentlyContinue) { $f = Get-SrcFacts $r.dir; if ($f -and $f.recipe.Count) { $script:recipeFrom = 'src'; return @($f.recipe) } }
    $script:recipeFrom = 'ws'
    $ws = Get-Workspace $r.dir
    $lines = @(); $cargo = $false
    $readme = @((Join-Path $ws 'README.md'), (Join-Path $r.dir 'README.md')) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if ($readme) {
        $text = (Get-Content -LiteralPath $readme -Raw) -replace "`r", ''
        # (The sections whose headings speak of building or running, each up to the next heading.)
        foreach ($section in [regex]::Matches($text, '(?ims)^#{1,5}[ \t]+[^\n]*\b(build|building|compil\w*|from source|how to run|quick ?start|getting started)\b[^\n]*\n(.*?)(?=^#{1,5}[ \t]|\z)')) {
            foreach ($block in [regex]::Matches($section.Groups[2].Value, '(?s)```[^\n]*\n(.*?)```')) {
                foreach ($line in ($block.Groups[1].Value -split "`n")) {
                    $line = ($line -replace '\s+#.*$', '').Trim()
                    if (-not $line -or $line -match '[<>$`|&;]') { continue }
                    if (-not $cargo -and $line -match '^cargo\s+build(\s+[A-Za-z0-9_./\\=:,+-]+)*$') { $cargo = $true; $lines += $line }
                    elseif ($line -match '^(python3?|py)\s+([A-Za-z0-9_./\\-]+\.py)((\s+[A-Za-z0-9_./\\=:-]+)*)$') {
                        $file = $matches[2].Replace('/', '\')
                        if ((Split-Path $file -Leaf) -match '^(build|setup|install|init|prepare|bootstrap|fetch)' -and (Test-Path -LiteralPath (Join-Path $ws $file)) -and $lines -notcontains "python $file$($matches[3])") { $lines += "python $file$($matches[3])" }
                    }
                }
            }
        }
    }
    if (-not $cargo -and (Test-Path -LiteralPath (Join-Path $ws 'Cargo.toml'))) { $lines = @('cargo ' + (@(Get-BuildArgs $r -Automatic) -join ' ')) + $lines }
    @($lines | Select-Object -First 6)
}
# A command line in its pieces (what is in quotes stays one).
function Split-Command($line) { @([regex]::Matches("$line", '"([^"]*)"|''([^'']*)''|(\S+)') | ForEach-Object { if ($_.Groups[1].Success) { $_.Groups[1].Value } elseif ($_.Groups[2].Success) { $_.Groups[2].Value } else { $_.Groups[3].Value } }) }
function Get-Commit($dir) {
    if (-not $script:tools.git -or -not (Test-Path -LiteralPath (Join-Path $dir '.git'))) { return '' }
    try { "$(& $script:tools.git -C $dir rev-parse HEAD 2>$null)".Trim() } catch { '' }
}
# (The release a checkout says it is, from a VERSION file at its root, as Palmline's: a build from
# source then shows the same version as the release's program and its log, not only the build's date.
# Only a first line that looks like a version, as 2026.12.22 or v1.9.8; '' otherwise.)
function Get-SourceVersion($dir) {
    if (-not $dir) { return '' }
    $file = Join-Path $dir 'VERSION'
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { return '' }
    try { $line = "$(Get-Content -LiteralPath $file -TotalCount 1 -ErrorAction Stop)".Trim() } catch { return '' }
    if ($line -match '^[vV]?(\d+(\.\d+){1,3})$') { $Matches[1] } else { '' }
}
function Add-Build($e, $r) {
    # (What is to be run is read from the checkout, which is there only when this step's turn
    # comes: it puts the build's steps behind itself. What a step's blocks need travels with it.)
    $script:queue.Enqueue(@{ kind = 'plan'; title = T 'stepPlan' @($e.name); rec = $r; key = $e.key; name = $e.name
        make = {
            param($s)
            $r = $s.rec
            $stop = { param($text) Say $text; $script:queue.Clear(); Save-Config; Show-Forks; Show-Fork }
            $recipe = @(Get-BuildRecipe $r)
            if (-not $recipe.Count) { & $stop (T 'planNone' @($s.name)); return }
            # A checkout that lacks a file its source takes in is not built: it is said what it wants first.
            $needs = @(Get-BuildNeeds $r -Fresh)
            if ($needs.Count) {
                $helpers = @(Get-Helpers $r)
                & $stop "$(T 'needsSaid' @($s.name, ($needs -join ', ')))$(if ($helpers.Count) { ' ' + (T 'needsHelpers' @($helpers -join ', ')) })"
                return
            }
            $from = "$script:recipeFrom"
            if (@($recipe | Where-Object { $_ -match '^(cd\s+\S+\s+&&\s+)?(python3?|py)\s|\.py(\s|$)' }).Count -and -not $script:tools.python) {
                $script:needPython = $true; Show-Tools
                & $stop (T 'toolsMissing' @('Python')); return
            }
            # (What else the project's build runs, as its source says: named, never fetched.)
            $facts = if (Get-Command Get-SrcFacts -ErrorAction SilentlyContinue) { Get-SrcFacts $r.dir } else { $null }
            if ($facts) {
                if ($facts.kind -eq 'release') { & $stop (T 'planRelease' @($s.name)); return }
                if ($facts.kind -in 'tool', 'cmake', 'python') { Say (T 'planResearch' @($s.name)) }
                $lack = @(Get-ToolsLacking $facts.tools)
                if ($lack.Count) { & $stop (T 'toolsMissing' @($lack -join ', ')); return }
            }
            Say (T 'planSaid' @($recipe -join '   →   '))
            $ws = Get-Workspace $r.dir
            for ($i = 0; $i -lt $recipe.Count; $i++) {
                # (A line of the source's recipe runs from the checkout on, or from the folder its `cd` names.)
                $line = $recipe[$i]; $here = if ($from -eq 'src') { $r.dir } else { $ws }
                if ($line -match '^cd\s+("[^"]+"|\S+)\s+&&\s+(.+)$') { $here = Join-Path $r.dir $matches[1].Trim('"'); $line = $matches[2] }
                $tokens = @(Split-Command $line); $tool = $tokens[0]; $rest = @($tokens | Select-Object -Skip 1)
                $exe = $tool
                if ($tool -eq 'cargo') { $exe = $script:tools.cargo }
                elseif ($tool -match '^(python3?|py)$') { $exe = $script:tools.python }
                elseif ($tool -match '^(?i)powershell(\.exe)?$') { $exe = (Join-Path $PSHOME 'powershell.exe') }
                elseif ($tool -match '^(?i)pwsh(\.exe)?$') { $exe = $script:tools.pwsh }
                elseif ($tool -match '^(?i)cmake(\.exe)?$') { $exe = $script:tools.cmake }
                elseif ($tool -match '\.ps1$') { $exe = (Join-Path $PSHOME 'powershell.exe'); $rest = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $here $tool)) + $rest }
                elseif ($tool -match '\.(cmd|bat)$') { $exe = $env:ComSpec; $rest = @('/c', (Join-Path $here $tool)) + $rest }
                elseif ($tool -match '\.py$') { $exe = $script:tools.python; $rest = @((Join-Path $here $tool)) + $rest }
                # (Nothing else is run: a line of another tool is shown, for the owner to run it.)
                if (-not $exe -or ($exe -eq $tool -and $tool -notmatch '\\|/')) { & $stop (T 'planUnknown' @($s.name, $recipe[$i])); return }
                if ($tool -match '^(?i)(pwsh|powershell)(\.exe)?$' -and $rest.Count -and $rest[0] -match '\.ps1$') { $rest = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $here $rest[0])) + @($rest | Select-Object -Skip 1) }
                elseif ($tool -match '^(?i)(pwsh|powershell)(\.exe)?$') { $rest = @($rest | ForEach-Object { if ($_ -match '\.ps1$' -and -not [IO.Path]::IsPathRooted($_)) { Join-Path $here $_ } else { $_ } }) }
                $step = @{ kind = 'tool'; title = "$(T 'stepBuild' @($s.name))$(if ($recipe.Count -gt 1) { "  ·  $($recipe[$i])" })"; exe = $exe; args = $rest; dir = $here; rec = $r; key = $s.key; name = $s.name
                    # (A build that fails may want something the fork makes ready with a script of its own.)
                    fail = { param($s) $helpers = @(Get-Helpers $s.rec); if ($helpers.Count) { Say (T 'buildHint' @($helpers -join ', ')) }; Show-Fork } }
                if ($i -eq $recipe.Count - 1) {
                    $step.then = {
                        param($s)
                        $r = $s.rec
                        $commit = Get-Commit $r.dir
                        $r.commit = $(if ($commit) { $commit.Substring(0, [math]::Min(7, $commit.Length)) } else { '' }); $r.built = (Get-Date).ToString((T 'date')); $r.newer = ''
                        $program = Find-Program $r.dir
                        Say $(if (-not $program) { T 'builtNot' @($s.name) } elseif ((Split-Path $program -Leaf) -notin @(@('victory.exe', 'palmline.exe', 'larp.exe') + @(Get-SrcExeNames $r.dir))) { T 'builtOther' @($s.name, $program) } else { T 'builtSaid' @($s.name, $program) })
                        # (The program as this build left it is written down, to be looked at again before a start.)
                        $null = Set-ProgramRecord $r $program
                        Save-Config
                        # (The fork in use was built anew, or there was none yet: what its program has is looked up.)
                        if ($s.key -eq $script:forkKey -or -not $script:victory) { if (-not $script:victory -and $program) { $ui.Runtime.Text = $r.dir }; Use-Runtime; Save-Config }
                        Show-Forks; Show-Fork
                    }
                }
                $script:queue.Enqueue($step)
            }
        } })
}
function Install-Fork($e, [switch]$BuildOnly, [switch]$DownloadOnly) {
    # (Nothing is fetched of a project that can no longer be downloaded; a build of the copy here goes on.)
    $gone = if (-not $BuildOnly) { Get-ForkGone $e } else { $null }
    if ($gone) { Say (T 'goneNoFetch' @($e.name, (Get-GoneShort $gone))); return }
    Find-Tools; Show-Tools
    $r = Get-Record $e
    $need = @(Get-Missing)
    # (What a build needs depends on the project's kind (Rust, C/C++ with CMake, Python): read from
    # its source once that is here. A copy still to be fetched needs only Git now; its build's tools
    # are asked for after the clone, by the plan step (Add-Build), and only those of its kind.)
    $here = $r.local -or ($r.dir -and (Test-Path -LiteralPath (Join-Path $r.dir '.git')))
    $facts = if ($here -and $r.dir -and (Get-Command Get-SrcFacts -ErrorAction SilentlyContinue)) { Get-SrcFacts $r.dir } else { $null }
    if (-not $here -and -not $BuildOnly) { $need = @($need | Where-Object { $_ -eq 'Git' }) }
    elseif ($facts -and $facts.kind -ne 'none') { $need = @(@($need | Where-Object { $_ -eq 'Git' }) + @(Get-ToolsLacking $facts.tools)) }
    if ($BuildOnly) { $need = @($need | Where-Object { $_ -ne 'Git' }) }
    # (To fetch the source only Git is needed.)
    if ($DownloadOnly) { $need = @($need | Where-Object { $_ -eq 'Git' }) }
    if ($need.Count) { Say (T 'toolsMissing' @($need -join ', ')); return }
    # A project pinned to a commit: its copy is set to exactly that commit, in place of the
    # branch's newest, and nothing is built of a copy that is not at it (the look at the end).
    $pin = Get-Pin $e
    if ($pin -and $pin.bad) { Say (T 'pinUnreadable' @($e.name)); return }
    $commit = if ($pin -and $pin.kind -eq 'commit' -and -not $r.local) { $pin.commit } else { '' }
    # (The commit a copy is at is asked of Git, also where it is only built.)
    if ($commit -and -not $script:tools.git) { Say (T 'toolsMissing' @('Git')); return }
    if (-not $r.local -and -not $BuildOnly) {
        # (From the host its README sent it to, where it did and that was not turned off: Get-CloneUrl.)
        $from = Get-CloneUrl $e $r
        if (-not $from -or $from -notmatch '^https://[A-Za-z0-9.-]+(:\d+)?/[A-Za-z0-9_./~-]+$' -or $from.Contains('..')) { Say (T 'badLink'); return }
        # (A ready-made version had before: the source goes beside it, and is what is used from now on.)
        if ($r.release -and $r.sourceDir -and (Test-Path -LiteralPath (Join-Path $r.sourceDir '.git'))) { $r.dir = $r.sourceDir }
        $there = $r.dir -and (Test-Path -LiteralPath (Join-Path $r.dir '.git'))
        if ($r.release -and -not $there) { $r.dir = '' }
        if (-not $there) {
            $asked = T 'askInstall' @($e.name, $from, "`n")
            $moved = Get-Moved $e $r
            if ($moved -and -not $moved.off) { $asked += "`n`n" + (T 'askMoved' @($e.repo, $moved.place.host, $moved.line)) }
            if (-not (Show-Ask (T 'askInstallTitle' @($e.name)) $asked (T 'askInstallYes') (T 'askNo'))) { return }
            $r.dir = Join-Path (Get-InstallDir) ($e.key -replace '[^A-Za-z0-9_.-]+', '-')
            if ((Test-Path -LiteralPath $r.dir) -and @(Get-ChildItem -LiteralPath $r.dir -Force | Select-Object -First 1).Count) { Say (T 'folderThere' @($r.dir)); $r.dir = ''; return }
            New-Item -ItemType Directory -Force (Get-InstallDir) | Out-Null
            # (A branch named for the GitHub repository is not asked of the host it moved to: that host's own is taken.)
            $a = @('clone', '--depth', '1', '--progress'); if ($r.branch -and -not ($moved -and -not $moved.off)) { $a += '--branch', $r.branch }; $a += '--', $from, $r.dir
            # (`goneKey`: a failure that says the repository cannot be read is kept with the project: Set-ForkGone.)
            $script:queue.Enqueue(@{ kind = 'tool'; title = T 'stepClone' @($e.name); exe = $script:tools.git; args = $a; dir = (Get-InstallDir); goneKey = $e.key; name = $e.name })
        } elseif (-not $commit) {
            # (An update of a copy that is here: the fetch asks for as many commits as what is new can
            # be named of (Set-FetchDepth), and the copy is set with `reset --keep`, which throws
            # nothing of its owner's away (Protect-Checkout). Each step is queued with the command it
            # runs; at its turn it is looked at once more, by what the copy holds then. What came is
            # said afterwards (Complete-Checkout). "A safety net when a checkout is updated", below.)
            $fetch = @{ kind = 'tool'; title = T 'stepFetch' @($e.name); exe = $script:tools.git; args = @('fetch', '--progress', 'origin', $(if ($r.branch) { $r.branch } else { 'HEAD' })); dir = $r.dir; rec = $r; goneKey = $e.key; name = $e.name
                ready = { param($s) Set-FetchDepth $s } }
            $null = Set-FetchDepth $fetch
            $script:queue.Enqueue($fetch)
            $script:queue.Enqueue(@{ kind = 'tool'; title = T 'stepReset' @($e.name); exe = $script:tools.git; args = @('reset', '--keep', 'FETCH_HEAD'); dir = $r.dir; rec = $r; key = $e.key; name = $e.name; to = 'FETCH_HEAD'
                ready = { param($s) Protect-Checkout $s }; then = { param($s) Complete-Checkout $s }; fail = { param($s) Stop-Checkout $s } })
        }
        if ($commit) {
            # (The pinned commit is asked of the repository by its whole checksum, and the copy set to it:
            # with the same care for what its owner has in it. A copy that was only just downloaded has no
            # commit from before to remember: `fresh`.)
            $script:queue.Enqueue(@{ kind = 'tool'; title = T 'stepPinFetch' @($e.name); exe = $script:tools.git; args = @('fetch', '--depth', '1', '--progress', 'origin', $commit); dir = $r.dir; name = $e.name; commit = $commit; goneKey = $e.key
                fail = { param($s) Say (T 'pinNoFetch' @($s.name, $s.commit.Substring(0, 7))) } })
            $script:queue.Enqueue(@{ kind = 'tool'; title = T 'stepPinReset' @($e.name); exe = $script:tools.git; args = @('reset', '--keep', $commit); dir = $r.dir; rec = $r; key = $e.key; name = $e.name; to = $commit; fresh = (-not $there)
                ready = { param($s) Protect-Checkout $s }; then = { param($s) Complete-Checkout $s }; fail = { param($s) Stop-Checkout $s } })
        }
    }
    $r.release = ''
    if ($commit) {
        $script:queue.Enqueue(@{ kind = 'plan'; title = T 'stepPinCheck' @($e.name); rec = $r; name = $e.name; commit = $commit
            make = {
                param($s)
                $at = Get-Commit $s.rec.dir
                if ($at -eq $s.commit) { Say (T 'pinAt' @($s.name, $s.commit.Substring(0, 7))); return }
                Say (T 'pinNotThere' @($s.name, $s.commit.Substring(0, 7), $(if ($at) { $at.Substring(0, [math]::Min(7, $at.Length)) } else { '?' })))
                $script:queue.Clear(); Save-Config; Show-Forks; Show-Fork
            } })
    }
    if ($DownloadOnly) {
        # (Nothing is built: once it is here, the lists say so.)
        $script:queue.Enqueue(@{ kind = 'plan'; title = $e.name; make = { param($s) Show-Forks; Show-Fork } })
    } else { Add-Build $e $r }
    Save-Config
}

# ---- A safety net when a checkout is updated ----
# Only for a checkout the launcher downloaded: a folder of the owner's own is never fetched
# into, never set to a commit, and not looked at by any of this.
# An update sets the checkout to the branch's newest commit (or to the pinned one). Around that
# step stands this:
#   the commit before    The commit the checkout is at when the step's turn comes is remembered
#                        with the project once the step is done (`commitOld`, as `releaseOld` is
#                        the ready-made version before the one installed). A step that fails
#                        leaves what is remembered as it was.
#   its owner's changes  What its owner changed in tracked files (`git status --porcelain`) is
#                        never thrown away and never put into a stash. It is written as a patch
#                        into the launcher's own folder first (patches\<project>-<date>-<time>.patch,
#                        from `git diff --binary HEAD`: `git apply` puts it onto that commit
#                        again), and the lines say where. The checkout is then set with Git's
#                        `reset --keep`, not with `reset --hard`: that carries a change over
#                        where the other commit does not touch the file, and where a change, or
#                        a file Git does not know, stands in the other commit's way it changes
#                        nothing and ends with an error. So an update either goes on with the
#                        changes still in the files, or stops with everything as it was and
#                        says so, with the patch's place. Files Git does not know are left
#                        where they are and named. Where the patch cannot be written, nothing
#                        is run.
#   what is new          The subjects of the commits between the one before and the new one
#                        (`git log --format=%s`), no more than `$script:newsMost` of them and
#                        then how many more: said in the lines after the update, and kept with
#                        its entry in the history (the first `$script:newsKept`). So that there
#                        is a history to read them from, an update fetches the newest
#                        `$script:newsDeep` commits and not the newest alone. Before an update
#                        they stand with the project, where the newer commit is in the checkout
#                        already.
#   the way back         "Back to the version before": after a question that names both
#                        commits, the checkout is set to the remembered one as it is set to a
#                        pinned one (`git reset`, with the same care for its owner's changes),
#                        and built anew as after an update. The commit it leaves is remembered
#                        in its place, so the same button leads forth again, as "Back to the
#                        previous version" does for a ready-made version. It is there where a
#                        commit is remembered and is still in the checkout.
# The way back and a pin: a project pinned to a commit stays at it. While such a pin is on, the
# way back is not offered (unless the commit before is the pinned one), and the pane says so:
# the pin is left first ("Follow the branch again"), and leaving it is the owner's to say. A pin
# to a release holds for the ready-made version alone and does not stand in the way.
$script:newsMost = 20; $script:newsDeep = 50; $script:newsWide = 120; $script:newsKept = 10
# (What Get-Checkout found of a checkout, kept until something in it moves.)
$script:checkoutSeen = @{}
# Git asked something of a checkout, with the window waiting: only what is answered at once
# (nothing that goes to the network: that is a step's). `code`: what it ended with, -1 where it
# could not be run; `lines`: what it wrote, read as UTF-8 (as Git writes a commit's subject).
function Invoke-Git($dir, [string[]]$list) {
    $said = @{ code = -1; lines = @() }
    if (-not $script:tools) { Find-Tools }
    if (-not $script:tools.git -or -not "$dir" -or -not (Test-Path -LiteralPath (Join-Path "$dir" '.git'))) { return $said }
    try {
        $info = New-Object Diagnostics.ProcessStartInfo $script:tools.git
        $info.Arguments = @(@($script:gitQuiet) + @('-C', "$dir") + $list | Where-Object { $null -ne $_ } | ForEach-Object { if ("$_" -match '[\s"]') { '"' + "$_".TrimEnd('\').Replace('"', '\"') + '"' } else { "$_" } }) -join ' '
        $info.UseShellExecute = $false; $info.CreateNoWindow = $true; $info.RedirectStandardOutput = $true; $info.RedirectStandardError = $true
        $info.StandardOutputEncoding = New-Object Text.UTF8Encoding $false; $info.StandardErrorEncoding = $info.StandardOutputEncoding
        $p = [Diagnostics.Process]::Start($info)
        $out = $p.StandardOutput.ReadToEndAsync(); $err = $p.StandardError.ReadToEndAsync()
        if (-not $p.WaitForExit(30000)) { try { $p.Kill() } catch { }; return $said }
        $p.WaitForExit(); $null = $err.Result
        $said.lines = @("$($out.Result)" -split "`r?`n" | Where-Object { $_ }); $said.code = $p.ExitCode
    } catch { }
    $said
}
# The first line of a commit's message, cut where it is long; '' where Git cannot say.
function Get-Subject($dir, $commit) {
    $said = Invoke-Git $dir @('log', '-1', '--format=%s', "$commit")
    if ($said.code -eq 0 -and $said.lines.Count) { Get-Short "$($said.lines[0])".Trim() $script:newsWide } else { '' }
}
# What a checkout holds of its owner's beyond its commit: `changed`, the tracked files that are
# not as the commit has them (changed, deleted, added: what `git reset --hard` would put back),
# and `untracked`, the files and folders Git does not know (what the project says to ignore is
# not among them). Submodules are not looked into: setting the checkout to a commit does not
# touch what is in them. Nothing where Git cannot say.
function Get-Changes($dir) {
    $said = Invoke-Git $dir @('status', '--porcelain', '--ignore-submodules=all')
    if ($said.code -ne 0) { return $null }
    $changed = @(); $untracked = @()
    foreach ($line in $said.lines) {
        if ($line.Length -lt 4) { continue }
        if ($line.StartsWith('??')) { $untracked += $line.Substring(3) } else { $changed += $line.Substring(3) }
    }
    @{ changed = $changed; untracked = $untracked }
}
# The changes of a checkout's tracked files, written as a patch into the launcher's own folder
# by Git itself (`git diff --binary HEAD`, so that a file that is no text is in it whole). The
# file's place; '' where Git finds the files' content no other than the commit's (a change that
# is only marked for a commit and was taken back in the file: there is nothing to write, and no
# empty file is left); nothing where the patch could not be written.
function Save-Patch($key, $dir) {
    try {
        $folder = Join-Path $state 'patches'
        [void][IO.Directory]::CreateDirectory($folder)
        $name = "$(("$key" -replace '[^A-Za-z0-9_.-]+', '-').Trim('-'))-$((Get-Date).ToString('yyyyMMdd-HHmmss', $inv))"
        $file = Join-Path $folder "$name.patch"; $n = 1
        while (Test-Path -LiteralPath $file) { $n++; $file = Join-Path $folder "$name-$n.patch" }
        $made = Invoke-Git $dir @('diff', '--binary', '--ignore-submodules=all', "--output=$file", 'HEAD')
        $there = Test-Path -LiteralPath $file -PathType Leaf
        if ($made.code -eq 0 -and $there -and (Get-Item -LiteralPath $file).Length -gt 0) { return $file }
        Remove-Item -LiteralPath $file -ErrorAction SilentlyContinue
        if ($made.code -eq 0 -and $there) { return '' }
    } catch { }
    $null
}
# An update's fetch, when it is queued and again at its turn (its `ready`). A checkout whose
# history is cut, as every one downloaded here is, asks for the newest `$script:newsDeep` commits
# in place of the newest alone, so that what is new can be named afterwards (Get-News); one that
# has its whole history is fetched without a depth, which would cut it.
function Set-FetchDepth($s) {
    $cut = Test-Path -LiteralPath (Join-Path "$($s.rec.dir)" '.git\shallow') -PathType Leaf
    $s.args = @('fetch') + @(if ($cut) { '--depth', "$script:newsDeep" }) + @('--progress', 'origin', $s.args[-1])
    $true
}
# A step that sets a checkout to a commit (an update's, a pinned commit's, the way back's), at
# its turn (its `ready`): the commit the checkout is at is kept with the step (`before`), and
# what its owner has in it is looked at. Tracked files that were changed are written as a patch
# first (`patch`) and said with its place; files Git does not know are named. The step is then
# run as `git reset --keep <to>`, which sets the checkout only where that throws nothing away.
# $false, with why said, where the checkout cannot be read or the patch not written: then
# nothing is run.
function Protect-Checkout($s) {
    $r = $s.rec
    $s.before = "$(Get-Commit $r.dir)"; $s.patch = ''; $s.kept = $false
    $has = Get-Changes $r.dir
    if (-not $has -or $s.before -notmatch '^[0-9a-f]{40}$') { Say (T 'keepUnread' @($s.name)); return $false }
    if ($has.changed.Count) {
        $named = Get-Short ($has.changed -join ', ') 300
        $made = Save-Patch $s.key $r.dir
        if ($null -eq $made) { Say (T 'keepNoPatch' @($s.name, (Join-Path $state 'patches'), $named)); return $false }
        $s.patch = "$made"
        if ($s.patch) { Say (T 'keepPatch' @($s.name, $has.changed.Count, $named, $s.patch)) }
    }
    if ($has.untracked.Count) { Say (T 'keepUntracked' @($s.name, (Get-Short ($has.untracked -join ', ') 300))) }
    $s.kept = [bool]($has.changed.Count -or $has.untracked.Count)
    $s.args = @('reset', '--keep', $s.to)
    $true
}
# Such a step failed: Git changed nothing, and what is remembered of the checkout stays as it
# was. Where something of its owner's was seen in it, that is said to be why, with the patch's
# place.
function Stop-Checkout($s) {
    if ($s.kept) { Say "⚠ $(T 'keepBlocked' @($s.name))$(if ($s.patch) { ' ' + (T 'keepPatchAt' @($s.patch)) })" }
    Show-Fork
}
# Such a step is done. Where the checkout is at another commit than before, the one before is
# remembered with the project (not of a checkout that was only just downloaded), and it is
# said: after an update with what is new, which is kept with its entry in the history; after
# the way back with the commit that was left.
function Complete-Checkout($s) {
    $r = $s.rec; $script:checkoutSeen = @{}
    $now = "$(Get-Commit $r.dir)"
    if ($s.patch) { Say (T 'keepKept' @($s.name)) }
    if ($s.fresh -or $now -notmatch '^[0-9a-f]{40}$') { return }
    if ($now -eq $s.before) { if ($s.to -eq 'FETCH_HEAD') { Say (T 'updateSame' @($s.name, $now.Substring(0, 7))) }; return }
    $r.commitOld = $s.before
    if ($s.back) {
        Say (T 'beforeDone' @($s.name, $now.Substring(0, 7), (Get-Subject $r.dir $now), $s.before.Substring(0, 7)))
        Add-History 'fork' 'hForkBack' @($s.name, $s.before.Substring(0, 7), $now.Substring(0, 7))
    } else {
        # (The checkout is at what was fetched: nothing newer is known of.)
        $r.newer = ''
        $news = Get-News $r.dir $s.before $now
        Say (T 'updateDone' @($s.name, $s.before.Substring(0, 7), $now.Substring(0, 7)))
        foreach ($line in @(Get-NewsLines $news)) { Say $line }
        Add-History 'fork' 'hForkUpdate' (@($s.name, $s.before.Substring(0, 7), $now.Substring(0, 7)) + @(if ($news) { @($news.count, [int]$news.whole) + @($news.subjects | Select-Object -First $script:newsKept) }))
    }
    Save-Config; Show-Forks; Show-Fork
}
# What lies between two commits of a checkout, as far as it has their history: `subjects`, the
# first lines of the commits that `$to` has and `$from` has not, newest first, no more than
# `$script:newsMost` and each cut where it is long; `count`: how many such commits there are;
# `whole`: whether `$from` is among those `$to` comes from. Then that is all of them; else the
# history that was fetched does not reach back to `$from`, or it is on another branch, and
# `count` is how many were fetched. Nothing where Git cannot say.
function Get-News($dir, $from, $to) {
    $count = Invoke-Git $dir @('rev-list', '--count', "$from..$to")
    $log = Invoke-Git $dir @('log', '--format=%s', '-n', "$script:newsMost", "$from..$to")
    if ($count.code -ne 0 -or $log.code -ne 0 -or "$($count.lines[0])" -notmatch '^\d+$') { return $null }
    @{ from = "$from"; to = "$to"; count = [int]"$($count.lines[0])"; whole = ((Invoke-Git $dir @('merge-base', '--is-ancestor', "$from", "$to")).code -eq 0)
        subjects = @($log.lines | Select-Object -First $script:newsMost | ForEach-Object { Get-Short "$_".Trim() $script:newsWide }) }
}
# What Get-News found, as lines: a heading, a line for each subject, and where there are more
# commits than are named, how many more. None where nothing is new.
function Get-NewsLines($news) {
    if (-not $news -or -not $news.count) { return @() }
    $lines = @(T $(if ($news.whole) { 'newsHead' } else { 'newsHeadCut' }) @($news.from.Substring(0, [math]::Min(7, $news.from.Length)), $news.to.Substring(0, [math]::Min(7, $news.to.Length)), $news.count))
    foreach ($subject in $news.subjects) { $lines += T 'newsLine' @($subject) }
    if ($news.count -gt $news.subjects.Count) { $lines += T $(if ($news.whole) { 'newsMore' } else { 'newsMoreCut' }) @($news.count - $news.subjects.Count) }
    $lines
}
# What the pane says of a checkout the launcher downloaded, beyond its record: asked of Git,
# and kept until something in the checkout moves (its HEAD, its index, what was fetched last)
# or what is remembered of it changes, for the pane is drawn often. Nothing for a folder of the
# owner's own, a ready-made version, or a folder that is no checkout.
#   `at`      the commit it is at;
#   `old`     the commit remembered from before its last update (commitOld), where that one is
#             still in the checkout and is not the one it is at;
#   `held`    the commit a pin that is on holds it at; `pinned`: that this is another one than
#             `old`, so that the way back is not offered;
#   `before`  where the way back is offered: its `commit` and that commit's `subject`;
#   `news`    what is new (Get-News) in a newer commit that is in the checkout already: the one
#             the last look for updates named (`newsOf` is 'newer'), else the remembered one
#             where it is ahead of the one the checkout is at ('before').
function Get-Checkout($e) {
    $r = $e.rec
    if (-not $r -or $r.local -or $r.release -or -not "$($r.dir)" -or -not (Test-Path -LiteralPath (Join-Path $r.dir '.git'))) { return $null }
    if (-not $script:tools) { Find-Tools }
    if (-not $script:tools.git) { return $null }
    $pin = Get-Pin $e
    $held = if ($pin -and $pin.kind -eq 'commit') { "$($pin.commit)" } else { '' }
    $stamp = (@(@('.git\HEAD', '.git\logs\HEAD', '.git\index', '.git\FETCH_HEAD') | ForEach-Object { $f = Join-Path $r.dir $_; if (Test-Path -LiteralPath $f -PathType Leaf) { $i = Get-Item -LiteralPath $f -Force; "$($i.Length)/$($i.LastWriteTimeUtc.Ticks)" } else { '-' } }) + @("$($r.commitOld)", "$($r.newer)", $held)) -join '|'
    if (-not $script:checkoutSeen) { $script:checkoutSeen = @{} }
    $seen = $script:checkoutSeen["$($r.dir)"]
    if ($seen -and $seen.stamp -eq $stamp) { return $seen.note }
    $note = @{ at = "$(Get-Commit $r.dir)"; old = ''; held = $held; pinned = $false; before = $null; news = $null; newsOf = '' }
    if ($note.at -match '^[0-9a-f]{40}$') {
        $old = "$($r.commitOld)"
        if ($old -match '^[0-9a-f]{40}$' -and $old -ne $note.at -and (Invoke-Git $r.dir @('cat-file', '-e', "$old^{commit}")).code -eq 0) {
            $note.old = $old
            if ($held -and $held -ne $old) { $note.pinned = $true } else { $note.before = @{ commit = $old; subject = (Get-Subject $r.dir $old) } }
        }
        $newer = ''
        if ("$($r.newer)" -match '^[0-9a-f]{7,40}$') { $found = Invoke-Git $r.dir @('rev-parse', '--verify', '--quiet', "$($r.newer)^{commit}"); if ($found.code -eq 0) { $newer = "$($found.lines[0])".Trim() } }
        if ($newer -and $newer -ne $note.at) { $note.news = Get-News $r.dir $note.at $newer; $note.newsOf = 'newer' }
        elseif ($note.old -and (Invoke-Git $r.dir @('merge-base', '--is-ancestor', $note.at, $note.old)).code -eq 0) { $note.news = Get-News $r.dir $note.at $note.old; $note.newsOf = 'before' }
    }
    $script:checkoutSeen["$($r.dir)"] = @{ stamp = $stamp; note = $note }
    $note
}
# "Back to the version before": the checkout is set to the commit it was at before its last
# update, and built anew as after an update. Asked first, with both commits by their first
# signs and their subjects. The step is the one a pinned commit is set with, so what its owner
# has in the checkout is kept or stops it (Protect-Checkout), and once it is done the commit
# that was left is the one remembered (Complete-Checkout): the same button leads forth again.
function Restore-Commit($e) {
    Find-Tools; Show-Tools
    $need = @(Get-Missing)
    # (Its build's tools by the project's kind, as for Install-Fork.)
    $facts = if ($e.rec -and $e.rec.dir -and (Get-Command Get-SrcFacts -ErrorAction SilentlyContinue)) { Get-SrcFacts $e.rec.dir } else { $null }
    if ($facts -and $facts.kind -ne 'none') { $need = @(@($need | Where-Object { $_ -eq 'Git' }) + @(Get-ToolsLacking $facts.tools)) }
    if ($need.Count) { Say (T 'toolsMissing' @($need -join ', ')); return }
    # (Looked at now, not as the pane last saw it.)
    $script:checkoutSeen = @{}
    $co = Get-Checkout $e
    if (-not $co -or -not $co.before) { return }
    $r = $e.rec; $to = $co.before.commit
    if (-not (Show-Ask (T 'askBeforeTitle' @($e.name)) (T 'askBefore' @($e.name, $co.at.Substring(0, 7), (Get-Subject $r.dir $co.at), $to.Substring(0, 7), $co.before.subject, "`n")) (T 'askBeforeYes') (T 'askNo'))) { return }
    $script:queue.Enqueue(@{ kind = 'tool'; title = T 'stepBefore' @($e.name); exe = $script:tools.git; args = @('reset', '--keep', $to); dir = $r.dir; rec = $r; key = $e.key; name = $e.name; to = $to; back = $true
        ready = { param($s) Protect-Checkout $s }; then = { param($s) Complete-Checkout $s }; fail = { param($s) Stop-Checkout $s } })
    Add-Build $e $r
    Save-Config
}

# ---- Why a build or a download failed ----
# A step that fails is said with its code (launcher.ps1, the window's timer). Often the last
# lines git, cargo, rustc, cmake or curl wrote say more: the launcher keeps those of a step
# (its `tail`: no more than `$script:tailMost`), and where the step fails looks in them for the
# wording below. The first row that fits is said in one line in the box, under the code, and
# kept with the step's entry in the history as the row's key (its third value; an entry from
# before has two), so that it reads in the language shown now. It only says: nothing is
# fetched, installed or built because of a line, and a failure that fits no row stands with its
# code and its lines as it always did.
# This is the one table of it, in the form of the table of why a session ended
# (launcher-history.ps1, `$script:causes`). A row: `key` (its sentences, in the tables above)
# and `pattern`, a regular expression tried without regard to case on the last lines, put
# together with a line end between them. Where a pattern has words of a message that is broken
# into lines, any white space may stand between them (\s+); and a letter that is not plain
# ASCII may come out as other signs (the stream is in the console's code page), so it is a dot.
# Windows says its own messages in its own language: where the text is Windows', the English
# and the German one stand in the pattern, and the number behind them ("os error <n>", as Rust
# writes it) fits whatever the language.
#   `inside`  the row fits only where its wording stands no more than four lines from the name
#             of one of the checkout's submodule folders that are empty (Get-SubmodulesMissing):
#             a file that is missing anywhere else is not a submodule's;
#   `runs`    the row has a second sentence (<key>Runs) that names a runtime's program, said in
#             place of the first while one runs (Test-Running).
# The rows go from the particular to the general: of two that fit, the earlier one is said. The
# comment over a row says where its wording is from: the tool that writes it (its version, where
# the text was read from that tool on 2026-12-01), or Windows itself.
$script:faults = @(
    # A repository that is not there to be read (deleted, made private, taken down, moved): GitHub
    # asks for a sign-in then, and git, which is told never to ask (launcher.ps1, $script:gitQuiet),
    # ends at once ("fatal: could not read Username for 'https://github.com': terminal prompts
    # disabled"; "remote: Repository not found."; "Authentication failed"; a takedown's "HTTP 451"
    # or "Access to this repository has been disabled"). Git 2.51 with no credential helper and
    # credential.interactive=false, as the launcher runs it, says only "fatal: unable to get
    # password from user" for such a repository on GitHub. (launcher-lab.ps1 has its texts.)
    @{ key = 'faultGone'; pattern = 'unable\s+to\s+get\s+(?:password|username)\s+from\s+user|could\s+not\s+read\s+(?:Username|Password)|terminal\s+prompts\s+disabled|Repository\s+not\s+found|repository\s+''[^'']+''\s+not\s+found|Authentication\s+failed|Invalid\s+username\s+or\s+(?:password|token)|(?:HTTP|returned\s+error:)\s*451|451\s+Unavailable|repository\s+has\s+been\s+disabled|access\s+to\s+this\s+repository' }
    # git 2.51 (`git submodule update`: "fatal: No url found for submodule path 'vendor/thing' in
    # .gitmodules"; `git submodule status`: "fatal: no submodule mapping found in .gitmodules for
    # path 'vendor/thing'"); and what the build scripts of projects with vendored sources write
    # where those are not there ("... did you forget to run `git submodule update --init`?").
    @{ key = 'faultSubmodules'; pattern = 'No\s+url\s+found\s+for\s+submodule\s+path|no\s+submodule\s+mapping\s+found|git\s+submodule\s+update' }
    # A file or a folder that is not there, named in an empty submodule folder. cargo 1.100
    # ("error: failed to load manifest for workspace member `<folder>`", "failed to read
    # `<folder>\Cargo.toml`" with Windows' error 2 or 3 behind it; "error: no matching package
    # named `thing` found", "location searched: <folder>"); a build script that reads a file
    # there (Rust's "Os { code: 3, kind: NotFound, message: ... }"); cmake 4.1 ("The source
    # directory <folder> does not contain a CMakeLists.txt file."); a C compiler (MSVC's C1083,
    # the same number in every language; gcc's and clang's "No such file or directory").
    @{ key = 'faultSubmodules'; inside = $true; pattern = '\(os error [23]\)|code:\s*[23],\s*kind:\s*NotFound|No\s+such\s+file\s+or\s+directory|\bC1083\b|does\s+not\s+contain\s+a\s+CMakeLists\.txt|no\s+matching\s+package\s+named|failed\s+to\s+(?:read|open|load\s+manifest)|(?:cannot|could\s+not|couldn.t|unable\s+to)\s+(?:find|open|read)|not\s+found|does\s+not\s+exist' }
    # rustc 1.100 ("error: linker `<name>` not found", for the usual one "linker `link.exe` not
    # found"; "note: the msvc targets depend on the msvc linker but `link.exe` was not found",
    # "note: please ensure that Visual Studio 2017 or later, or Build Tools for Visual Studio
    # were installed with the Visual C++ option"); the cc crate in a build script ("failed to
    # find tool \"cl.exe\"", earlier "Failed to find tool. Is `cl.exe` installed?"); cmake ("No
    # CMAKE_C_COMPILER could be found.", "Generator Visual Studio 17 2022 could not find any
    # instance of Visual Studio."; cmake 4.1: "CMake Error: CMAKE_C_COMPILER not set, after
    # EnableLanguage"); Python's setuptools in a project's build script ("error: Microsoft
    # Visual C++ 14.0 or greater is required."); and cmd.exe, for a command of the build tools
    # that is not there, in English and German.
    @{ key = 'faultLinker'; pattern = 'linker\s+.[^\s`'']+.\s+not\s+found|msvc\s+linker\s+but\s+.link\.exe.\s+was\s+not\s+found|installed\s+with\s+the\s+Visual\s+C\+\+\s+option|Microsoft\s+Visual\s+C\+\+\s+(?:[\d.]+\s+)?(?:or\s+greater\s+)?is\s+required|failed\s+to\s+find\s+tool|No\s+CMAKE_C(?:XX)?_COMPILER\s+could\s+be\s+found|CMAKE_C(?:XX)?_COMPILER\s+not\s+set|could\s+not\s+find\s+any\s+instance\s+of\s+Visual\s+Studio|[''"](?:cl|link|nmake|msbuild)(?:\.exe)?[''"]\s+is\s+not\s+recognized|Der\s+Befehl\s+"(?:cl|link|nmake|msbuild)(?:\.exe)?"\s+ist\s+entweder\s+falsch\s+geschrieben' }
    # rustup 1.29 ("error: toolchain '1.60.0-x86_64-pc-windows-msvc' is not installed", "help:
    # run `rustup toolchain install` to install it": what a rust-toolchain.toml that asks for a
    # toolchain which is not there ends in), and rustup with no toolchain at all ("error: rustup
    # could not choose a version of cargo to run, because one wasn't specified explicitly, and
    # no default is configured.", earlier "no default toolchain configured"); rustc 1.100
    # ("error[E0463]: can't find crate for `std`", "note: the `<target>` target may not be
    # installed", "help: consider downloading the target with `rustup target add <target>`");
    # and cmd.exe and Windows PowerShell, for cargo, rustc or rustup not being there, in
    # English and German ("'cargo' is not recognized as an internal or external command", "Der
    # Befehl "cargo" ist entweder falsch geschrieben oder konnte nicht gefunden werden.", "The
    # term 'cargo' is not recognized ...", "Die Benennung "cargo" wurde nicht als Name eines
    # Cmdlet ... erkannt.").
    @{ key = 'faultToolchain'; pattern = 'toolchain\s+''[^'']*''\s+is\s+not\s+install|rustup\s+toolchain\s+install|rustup\s+could\s+not\s+choose\s+a\s+version|no\s+default\s+toolchain|can.t\s+find\s+crate\s+for\s+.(?:std|core|alloc).|target\s+may\s+not\s+be\s+installed|rustup\s+target\s+add|[''"](?:cargo|rustc|rustup)(?:\.exe)?[''"]\s+is\s+not\s+recognized|Der\s+Befehl\s+"(?:cargo|rustc|rustup)(?:\.exe)?"\s+ist\s+entweder\s+falsch\s+geschrieben|(?:The\s+term|Die\s+Benennung)\s+["'']?(?:cargo|rustc|rustup)(?:\.exe)?["'']?\s' }
    # Windows' error 112 as Rust writes it ("There is not enough space on the disk. (os error
    # 112)", "Es steht nicht genug Speicherplatz auf dem Datenträger zur Verfügung. (os error
    # 112)") and as .NET does (the same text); git and whatever else was written for Unix first
    # ("fatal: write error: No space left on device"); curl ("curl: (23) Failure writing output
    # to destination", which a file that cannot be written ends a download with).
    @{ key = 'faultDisk'; pattern = '\(os error 112\)|not\s+enough\s+space\s+on\s+the\s+disk|nicht\s+genug\s+Speicherplatz|No\s+space\s+left\s+on\s+device|\bENOSPC\b|Failure\s+writing\s+output\s+to\s+destination' }
    # git 2.51 ("fatal: unable to access 'https://<host>/x.git/': Could not resolve host:
    # <host>", "... Failed to connect to <host> port 443 after 2058 ms: Could not connect to
    # server"), and Git over a connection that breaks ("error: RPC failed; curl 56 ...",
    # "fatal: early EOF", "fatal: the remote end hung up unexpectedly", "fetch-pack: unexpected
    # disconnect while reading sideband packet"); cargo 1.100 ("warning: spurious network error
    # (1 try remaining): [7] Could not connect to server", "unable to update registry
    # `crates-io`", "download of config.json failed"), and cargo for a crate or an index it
    # does not get ("failed to download from `https://...`", "failed to fetch `https://...`");
    # curl 8.23, which fetches a ready-made version ("curl: (6) Could not resolve host:
    # <host>", "curl: (7) Failed to connect to ..."), and curl's other ends of that kind
    # ("curl: (28) Connection timed out after ...", "curl: (35) ... SSL connect error", "curl:
    # (56) Recv failure: Connection was reset"); and .NET, where there is no curl, in English
    # and German ("The remote name could not be resolved", "Der Remotename konnte nicht
    # aufgelöst werden", "Unable to connect to the remote server", "Die Verbindung mit dem
    # Remoteserver kann nicht hergestellt werden", "The operation has timed out", "Timeout für
    # Vorgang überschritten").
    @{ key = 'faultNetwork'; pattern = 'Could\s+not\s+resolve\s+host|Could(?:\s+not|n.t)\s+connect\s+to\s+server|Failed\s+to\s+connect\s+to\s|unable\s+to\s+access\s+''https?://|spurious\s+network\s+error|unable\s+to\s+update\s+registry|download\s+of\s+[^\r\n]{1,80}\s+failed|failed\s+to\s+download|failed\s+to\s+fetch|SSL\s+connect\s+error|schannel:\s+failed|Connection\s+timed\s+out|Operation\s+timed\s+out|Connection\s+(?:was\s+)?reset|RPC\s+failed|early\s+EOF|remote\s+end\s+hung\s+up|unexpected\s+disconnect\s+while\s+reading|network\s+is\s+unreachable|The\s+remote\s+name\s+could\s+not\s+be\s+resolved|Der\s+Remotename\s+konnte\s+nicht\s+aufgel|Unable\s+to\s+connect\s+to\s+the\s+remote\s+server|Verbindung\s+mit\s+dem\s+Remoteserver\s+kann\s+nicht\s+hergestellt|The\s+operation\s+has\s+timed\s+out|Timeout\s+f.{1,3}r\s+Vorgang' }
    # git 2.51 ("error: unable to create file <path>: Filename too long"); Windows' error 206 as
    # Rust writes it ("The filename or extension is too long. (os error 206)", "Der Dateiname
    # oder die Erweiterung ist zu lang. (os error 206)"); .NET and MSBuild in a project's build
    # script (PathTooLongException: "The specified path, file name, or both are too long. The
    # fully qualified file name must be less than 260 characters"); cmake ("The object file
    # directory ... has 221 characters. The maximum full path to an object file is 250
    # characters (see CMAKE_OBJECT_PATH_MAX)."); and whoever names Windows' limit, MAX_PATH.
    @{ key = 'faultPath'; pattern = 'Filename\s+too\s+long|path\s+(?:is\s+)?too\s+long|\(os error 206\)|filename\s+or\s+extension\s+is\s+too\s+long|Dateiname\s+oder\s+die\s+Erweiterung\s+ist\s+zu\s+lang|PathTooLong|file\s+name,\s+or\s+both\s+are\s+too\s+long|must\s+be\s+less\s+than\s+260\s+characters|CMAKE_OBJECT_PATH_MAX|\bMAX_PATH\b' }
    # cargo 1.100, which removes the program before it writes the new one ("error: failed to
    # remove file `<folder>\target\release\victory.exe`", and behind it Windows' error 5 or 32:
    # "Access is denied. (os error 5)", "Zugriff verweigert (os error 5)"; an error 5 that names
    # no program under target\ is not this); Windows' error 32 as Rust and .NET write it ("The
    # process cannot access the file because it is being used by another process. (os error
    # 32)", "Der Prozess kann nicht auf die Datei zugreifen, da sie von einem anderen Prozess
    # verwendet wird."); and MSVC's linker for a program it cannot write (LNK1104 with the
    # program's name, the same number in every language).
    @{ key = 'faultLocked'; runs = $true; pattern = 'failed\s+to\s+remove\s+file\s+[^\r\n]*\.exe|[\\/]target[\\/][^\r\n]*\.exe\b(?:[^\n]*\n){0,4}?[^\n]*\(os error 5\)|\(os error 32\)|being\s+used\s+by\s+another\s+process|von\s+einem\s+anderen\s+Prozess\s+verwendet|LNK1104[^\r\n]*\.exe' }
)
# The first row of the table that fits `$lines` (the last lines a failed step wrote), or
# nothing. `$empty`: the checkout's submodule folders that are empty, for the rows that want one
# of them named; `$not`: a key whose rows are passed over (the step that fetches the submodules
# is not told to fetch them).
function Get-BuildFault($lines, $empty = @(), $not = '') {
    $text = @($lines | ForEach-Object { "$_" }) -join "`n"
    if (-not $text.Trim()) { return }
    $options = [Text.RegularExpressions.RegexOptions]'IgnoreCase, CultureInvariant'
    foreach ($row in $script:faults) {
        if ("$not" -and $row.key -ceq "$not") { continue }
        if (-not $row.inside) { if ([regex]::IsMatch($text, $row.pattern, $options)) { return $row }; continue }
        foreach ($path in @($empty)) {
            # (The folder as it is written with \ or with /, and not as the beginning of a longer name.)
            $parts = @("$path" -split '[\\/]+' | Where-Object { $_ } | ForEach-Object { [regex]::Escape($_) })
            if (-not $parts.Count) { continue }
            $named = '(?<![A-Za-z0-9_.-])' + ($parts -join '[\\/]+') + '(?![A-Za-z0-9_.-])'; $near = '(?:[^\n]*\n){0,4}?[^\n]*'
            if ([regex]::IsMatch($text, "$named$near(?:$($row.pattern))|(?:$($row.pattern))$near$named", $options)) { return $row }
        }
    }
}
# The programs of runtimes that run now, as their files are called: those of the name in use
# and any victory.exe or palmline.exe; where only the session started here is known of, the name
# in use.
function Get-RunningNames {
    $names = @(@("$($script:procName)", 'victory', 'palmline', 'larp') | Where-Object { $_ } | Select-Object -Unique)
    $found = @(Get-Process -Name $names -ErrorAction SilentlyContinue | ForEach-Object { "$($_.ProcessName).exe" } | Select-Object -Unique)
    if ($found.Count) { $found } else { @("$($names[0]).exe") }
}
# A row's sentence in the language shown: what it probably is and what can be done. Of a row
# that `runs`, while a runtime runs, the sentence that names its program.
function Get-BuildFaultText($row) {
    if ($row.runs -and (Test-Running)) { return T "$($row.key)Runs" @((@(Get-RunningNames) -join ', ')) }
    T $row.key
}
# The row for a step `$s` that failed, or nothing: its last lines, the submodule folders of its
# checkout that are empty, and what it says not to be told (`faultNot`). A step that is neither
# a download nor a build says so (`faults` is $false), and its lines are not looked at.
function Get-StepFault($s) {
    if (-not $s -or $null -eq $s.tail -or $s.faults -eq $false) { return }
    $empty = @(if ($s.rec -and "$($s.rec.dir)") { Get-SubmodulesMissing $s.rec.dir })
    Get-BuildFault $s.tail.ToArray() $empty "$($s.faultNot)"
}

# ---- Submodules ----
# A project may take in other repositories as submodules (its .gitmodules names their folders).
# The download here does not bring them (it fetches the project's own newest commit and no
# more), so their folders are there and empty, and a build that wants a file out of one fails.
# The launcher looks and offers: where a checkout names submodule folders that are empty or
# missing, the project's pane says so and has "Fetch submodules", which runs
# `git submodule update --init --recursive` in the checkout as a step, and says what came of
# it. It is never run unasked, and it builds nothing.
# The submodule folders a checkout names that are missing or empty, as paths from `$dir` on;
# those of a submodule that is there are looked at too (three levels down at most). Only what
# .gitmodules says is read: Git is not asked.
function Get-SubmodulesMissing($dir, [int]$depth = 0) {
    if (-not "$dir" -or $depth -gt 3) { return @() }
    $file = Join-Path "$dir" '.gitmodules'
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { return @() }
    $missing = @()
    try { $text = [IO.File]::ReadAllText($file) } catch { return @() }
    foreach ($m in [regex]::Matches($text, '(?m)^[ \t]*path[ \t]*=[ \t]*(.+?)[ \t]*\r?$')) {
        $path = $m.Groups[1].Value.Trim('"').Replace('/', '\').Trim('\')
        # (Only a folder inside the checkout.)
        if (-not $path -or $path.Contains(':') -or @($path -split '\\' | Where-Object { $_ -eq '..' }).Count) { continue }
        $folder = Join-Path "$dir" $path
        if (-not (Test-Path -LiteralPath $folder -PathType Container) -or -not @(Get-ChildItem -LiteralPath $folder -Force -ErrorAction SilentlyContinue | Select-Object -First 1).Count) { $missing += $path }
        else { $missing += @(Get-SubmodulesMissing $folder ($depth + 1) | ForEach-Object { Join-Path $path $_ }) }
    }
    @($missing | Select-Object -Unique)
}
# "Fetch submodules": Git's own command for it, as a step in the project's checkout. What came
# of it is said: that they are there, or which folders are still empty.
function Update-Submodules($e) {
    $r = $e.rec
    if (-not $r -or -not "$($r.dir)" -or -not @(Get-SubmodulesMissing $r.dir).Count) { return }
    Find-Tools; Show-Tools
    if (-not $script:tools.git) { Say (T 'toolsMissing' @('Git')); return }
    $script:queue.Enqueue(@{ kind = 'tool'; title = T 'stepSubmodules' @($e.name); exe = $script:tools.git; args = @('submodule', 'update', '--init', '--recursive'); dir = $r.dir; rec = $r; name = $e.name; faultNot = 'faultSubmodules'
        then = {
            param($s)
            $left = @(Get-SubmodulesMissing $s.rec.dir)
            Say $(if ($left.Count) { T 'submodulesStill' @($s.name, ($left -join ', ')) } else { T 'submodulesDone' @($s.name) })
            Show-Forks; Show-Fork
        }
        # (Where its last lines said nothing known, what a failure of it mostly is.)
        fail = { param($s) if (-not $s.fault) { Say (T 'submodulesFailed' @($s.name)) }; Show-Fork } })
}

# ---- A program the project publishes ready-made ----
# What a project's latest release on GitHub has that can be run here: an .exe, or a .zip for
# Windows. Asked of GitHub when the project is looked at (at most every six hours for each), and
# kept with it.
# `$place` (Get-RepoPlace): the host it was asked of. A release on GitHub is taken from where
# GitHub keeps a release's files; one on another host only with files on that same host, by https
# (a link of a release that leads elsewhere is passed over). GitLab names its files as links
# (`assets.links`): read as the others are.
function Read-Release($json, $place = $null) {
    try { $release = ConvertFrom-Json $json } catch { return @{ at = (Get-Date).ToString('o') } }
    $found = @{ at = (Get-Date).ToString('o'); tag = "$($release.tag_name)" }
    if ($found.tag -notmatch '^[A-Za-z0-9][A-Za-z0-9._+-]*$') { return @{ at = $found.at } }
    $fileUrl = if ($place -and $place.kind -ne 'github') { '^' + [regex]::Escape("$($place.base)") + '/[^\s"<>]+$' } else { '^https://github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/releases/download/[^\s"<>]+$' }
    $all = @($release.assets)
    # (GitLab's `assets` is one table with `links` in it; GitHub's and Gitea's a list of files.)
    if ($release.assets -is [Management.Automation.PSCustomObject] -and $release.assets.PSObject.Properties['links']) {
        $all = @($release.assets.links | ForEach-Object { [pscustomobject]@{ name = "$($_.name)"; browser_download_url = $(if ("$($_.direct_asset_url)") { "$($_.direct_asset_url)" } else { "$($_.url)" }); size = 0; digest = '' } })
    }
    $assets = @($all | Where-Object { "$($_.browser_download_url)" -match $fileUrl -and -not "$($_.browser_download_url)".Contains('..') -and "$($_.name)" -match '^[A-Za-z0-9][A-Za-z0-9 ._+()-]*\.(exe|zip)$' })
    # (The whole package for Windows first (an archive that names Windows, not an update to one);
    # then the program named like the project; then another archive or program; an installer
    # last, and that one is only downloaded, never run: Install-Release.)
    $repoWord = if ($place) { ("$($place.name)" -replace '[^A-Za-z0-9]', '').ToLowerInvariant() } else { ("$($release.html_url)" -replace '^https://[^/]+/[^/]+/([^/]+)/.*$', '$1' -replace '[^A-Za-z0-9]', '').ToLowerInvariant() }
    $i = 0
    $scored = foreach ($a in $assets) {
        $i++; $n = "$($a.name)"; $word = ($n -replace '\.(exe|zip)$', '' -replace '[^A-Za-z0-9]', '').ToLowerInvariant()
        if ($n -match '(?i)linux|mac|darwin|arm64|aarch64|symbols|pdb|source|proton|appimage') { continue }
        $installer = $n -match '\.exe$' -and $n -match '(?i)setup|install'
        $s = if ($installer) { 10 }
            elseif ($n -match '\.zip$' -and $n -match '(?i)setup|install') { 40 }
            elseif ($n -match '\.zip$' -and $n -match '(?i)update|patch') { 30 }
            elseif ($n -match '\.zip$' -and $n -match '(?i)win|x64|x86_64|full|portable') { 100 }
            elseif ($n -match '\.exe$' -and ($word -in 'victory', 'larp', 'palmline' -or ($repoWord.Length -ge 4 -and ($word.StartsWith($repoWord.Substring(0, [math]::Min(6, $repoWord.Length))) -or $repoWord.StartsWith($word))))) { 90 }
            elseif ($n -match '\.zip$') { 80 } else { 50 }
        if ($n -match '(?i)\b(amd|nvidia|intel|arc|rdna\d?)\b' -and $s -ge 80) { $s -= 5 }
        @{ a = $a; s = $s; installer = $installer; i = $i }
    }
    $best = @($scored | Sort-Object @{ Expression = { $_.s }; Descending = $true }, @{ Expression = { $_.i } } | Select-Object -First 1)
    if ($best.Count) {
        $pick = $best[0].a
        $found.name = "$($pick.name)"; $found.url = "$($pick.browser_download_url)"; $found.size = [double]$pick.size; $found.installer = [bool]$best[0].installer
        $found.digest = $(if ("$($pick.digest)" -match '^sha256:([0-9a-fA-F]{64})$') { $matches[1].ToLowerInvariant() } else { '' })
        # (A list of checksums the release has beside, SHA256SUMS.txt or <file>.sha256: fetched after
        # the file and compared with it, Install-Release. The one made for the file itself first.)
        $sums = @($all | Where-Object { "$($_.browser_download_url)" -match $fileUrl -and "$($_.name)" -match '(?i)^(sha256sums?|checksums?|sha256|sums)(\.txt)?$|\.sha256(sums?)?(\.txt)?$' -and [double]$_.size -lt 1MB })
        $own = @($sums | Where-Object { "$($_.name)" -match "^(?i)$([regex]::Escape($found.name))\.sha256" })
        $list = @($sums | Where-Object { "$($_.name)" -match '(?i)^(sha256sums?|checksums?|sha256|sums)(\.txt)?$' })
        $sum = @($own + $list | Select-Object -First 1)
        if ($sum.Count) { $found.sums = "$($sum[0].browser_download_url)"; $found.sumsName = "$($sum[0].name)" }
    }
    $found
}
# ---- Repositories on other hosts, and a GitHub repository that says its code is elsewhere ----
# A project may lie on another host than GitHub: a Gitea or a Forgejo (Codeberg is one), or a
# GitLab. Its entry names it by its https link (`url`: launcher-forks.json, Add-Link, PortWatch's
# lists); its source is fetched from there with Git as from GitHub (Git never asks for a sign-in:
# launcher.ps1, $script:gitQuiet), and its latest release is asked of that host's interface:
# /api/v1/repos/<owner>/<name>/releases/latest (Gitea, Forgejo, Codeberg), or
# /api/v4/projects/<owner>%2F<name>/releases/permalink/latest (GitLab: a project directly under
# its group or user). Its files are taken only from that host and only by https (Read-Release),
# and checked and unpacked as a GitHub release's are (Install-Release).
# A GitHub repository may hold no more than a README and an installer and say in its README that
# its code and its releases are elsewhere ("Code: https://git.example.org/owner/name"). Where its
# latest release on GitHub has nothing to run but an installer, or there is none, its README is
# read (from raw.githubusercontent.com: no part of the API's hourly allowance). A line of it that
# names the code, the source, a move or the releases beside an https link <host>/<owner>/<name>
# on another host is taken (Find-MovedLine), once that host's interface says it has such a
# repository. From then on the project is followed there: its source is fetched from there and so
# is its ready-made version. Its pane says where it goes and the README's line that says why, and
# "Stay on GitHub" turns that off for it (`movedOff`). Kept with its record (`moved`: url, line,
# at), else for the window's time ($script:movedOf).
$script:movedOf = @{}
# An https link of a repository read: `kind` ('github'; 'gitea' for Gitea, Forgejo and Codeberg;
# 'gitlab'), `host`, `base` (https://<host>[:<port>]), `owner`, `name`, `web` (its page), `git`
# (what Git fetches), `api` (its latest release) and `repoApi` (the repository itself). Nothing
# for a link that is not https://<host>/<owner>/<name> (a .git behind it is taken).
function Get-RepoPlace($url) {
    $u = "$url".Trim().TrimEnd('/') -replace '\.git$', ''
    if ($u -notmatch '^https://([A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+)(:\d{1,5})?/([A-Za-z0-9_.-]+)/([A-Za-z0-9_.-]+)$') { return $null }
    $hostName = $matches[1].ToLowerInvariant(); $port = "$($matches[2])"; $owner = $matches[3]; $name = $matches[4]
    if ($owner.StartsWith('-') -or $name.StartsWith('-') -or $owner.StartsWith('.') -or $name.StartsWith('.') -or $u.Contains('..')) { return $null }
    $base = "https://$hostName$port"
    $p = @{ host = $hostName; base = $base; owner = $owner; name = $name; web = "$base/$owner/$name"; git = "$base/$owner/$name.git" }
    if ($hostName -eq 'github.com' -or $hostName -eq 'www.github.com') {
        $p.kind = 'github'; $p.host = 'github.com'; $p.base = 'https://github.com'; $p.web = "https://github.com/$owner/$name"; $p.git = "https://github.com/$owner/$name.git"
        $p.api = "https://api.github.com/repos/$owner/$name/releases/latest"; $p.repoApi = "https://api.github.com/repos/$owner/$name"
    } elseif ($hostName -eq 'gitlab.com' -or $hostName.StartsWith('gitlab.')) {
        $p.kind = 'gitlab'; $id = [Uri]::EscapeDataString("$owner/$name")
        $p.api = "$base/api/v4/projects/$id/releases/permalink/latest"; $p.repoApi = "$base/api/v4/projects/$id"
    } else {
        $p.kind = 'gitea'
        $p.api = "$base/api/v1/repos/$owner/$name/releases/latest"; $p.repoApi = "$base/api/v1/repos/$owner/$name"
    }
    $p
}
# The host a GitHub repository's README says its code lives on (Get-Moved: `url`, `git`, `line`,
# `place`, and `off` where its owner said to stay on GitHub); nothing where none is known.
function Get-Moved($e, $r = $null) {
    if (-not $r) { $r = $e.rec }
    $m = if ($r -and $r.moved) { ConvertTo-Table $r.moved } else { ConvertTo-Table $script:movedOf["$($e.key)"] }
    if (-not $m -or -not "$($m.url)") { return $null }
    $place = Get-RepoPlace "$($m.url)"
    if (-not $place -or $place.kind -eq 'github') { return $null }
    @{ url = $place.web; git = $place.git; line = "$($m.line)"; place = $place; off = [bool]($r -and $r.movedOff) }
}
# Where an entry's releases are asked and its source is fetched: the host its README sent it to
# (unless its owner said to stay), its GitHub repository, or the host its link names.
function Get-ReleasePlace($e, $r = $null) {
    if (-not $r) { $r = $e.rec }
    if ($r -and $r.local) { return $null }
    $moved = Get-Moved $e $r
    if ($moved -and -not $moved.off) { return $moved.place }
    if ("$($e.repo)" -match '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$') { return Get-RepoPlace "https://github.com/$($e.repo)" }
    $url = if ($r -and "$($r.url)") { "$($r.url)" } else { "$($e.url)" }
    if ($url) { return Get-RepoPlace $url }
    $null
}
# The link Git fetches an entry's source from.
function Get-CloneUrl($e, $r) {
    $moved = Get-Moved $e $r
    if ($moved -and -not $moved.off) { return $moved.git }
    if ($r -and "$($r.url)") { "$($r.url)" } else { "$($e.url)" }
}
# The line of a README that says the code is elsewhere, and where: `url` (the repository's page)
# and `line` (as it stands, without the signs of Markdown); nothing where no line says so. A link
# to GitHub itself, a chat, a video or a picture is no such place.
function Find-MovedLine($text) {
    $best = $null
    foreach ($line in @("$text" -split '\r?\n')) {
        if ($line.Length -gt 800 -or $line -notmatch 'https://') { continue }
        foreach ($m in [regex]::Matches($line, 'https://[A-Za-z0-9.-]+(?::\d{1,5})?/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+(?:/[^\s)\]>"''<]*)?')) {
            $link = $m.Value -replace '/(?:releases|src|tree|-|archive|commits?|raw|blob|wiki|issues|tags)(?:/.*)?$', '' -replace '[/.,;:]+$', ''
            $place = Get-RepoPlace $link
            if (-not $place -or $place.kind -eq 'github' -or $place.host -match '(^|\.)(githubusercontent\.com|githubassets\.com|github\.io|discord(app)?\.(gg|com)|youtube\.com|youtu\.be|twitter\.com|x\.com|reddit\.com|patreon\.com|ko-fi\.com|shields\.io|imgur\.com|twitch\.tv|rumble\.com|portwatch-vi\.xyz)$') { continue }
            $words = $line.Replace($m.Value, ' ')
            # (Said right before the link: "Code: <link>", "moved to <link>". Before a line that only
            # names the code somewhere.)
            $before = ($line.Substring(0, $m.Index) -replace '[*_`#>\[\]()]', ' ').TrimEnd()
            $score = if ($before -match '(?i)\b(code|source(?:\s+code)?|sources|repository|repo|git|c.digo(?:\s+fonte)?|quelltext|moved\s+to|migrated\s+to|now\s+at|lives\s+(?:at|on))\s*[:=-]?$') { 4 }
                elseif ($words -match '(?i)\b(moved|migrated|now\s+lives|lives\s+(?:at|on)|hosted\s+(?:at|on)|mudou|movido|umgezogen)\b') { 3 } elseif ($words -match '(?i)\b(code|source|sources|repository|repo|c.digo|quelltext)\b') { 2 } elseif ($words -match '(?i)\breleases?\b') { 1 } else { 0 }
            if ($score -and (-not $best -or $score -gt $best.score)) { $best = @{ score = $score; url = $place.web; line = (Get-Short (($line -replace '[*_`#>]', '' -replace '^\s*[-+]\s+', '' -replace '\s+', ' ').Trim()) 220) } }
        }
    }
    $best
}
# What was found of an entry's latest release at the place asked now (an answer of another place,
# from before a move was known or after it was turned off, is not this one's).
function Get-ReleaseSeen($e, $r, $place) {
    $seen = if ($r) { ConvertTo-Table $r.releaseSeen } else { ConvertTo-Table $script:releaseOf[$e.key] }
    if (-not $seen) { return @{} }
    $from = if ("$($seen.from)") { "$($seen.from)" } else { "https://api.github.com/repos/$($e.repo)/releases/latest" }
    if (-not $place -or $from -ne $place.api) { return @{} }
    $seen
}
# What is known of a project's latest release (see Read-Release); asks for it where that is old.
# A project pinned to a release is offered that release and no other: its file by the pin's
# names, from where GitHub (or a Gitea or Forgejo) keeps a release's files, with the pinned
# SHA-256 to compare it with (`pin`; `pinned`), so the host need not have answered for it. One
# pinned to a commit, or with a pin that cannot be read, is offered no ready-made version.
function Get-ReleaseAsset($e, $r) {
    if ($r -and $r.local) { return $null }
    $place = Get-ReleasePlace $e $r
    if (-not $place) { return $null }
    $seen = Get-ReleaseSeen $e $r $place
    $old = $true
    if ($seen.at) { try { $old = ((Get-Date) - [datetime]$seen.at).TotalHours -ge 6 } catch { } }
    if ($old -and -not $script:releaseAsk -and $keep -and -not $Shot) {
        $script:releaseAsk = @{ key = $e.key; repo = "$($e.repo)"; place = $place; phase = 'release'; web = Start-Web $place.api }
    }
    $pin = Get-Pin $e
    if ($pin) {
        if ($pin.kind -ne 'tag') { return $null }
        # (The latest release is the pinned one: what the host says of its file is known as well.)
        if ($seen.url -and "$($seen.tag)" -eq $pin.tag -and (-not $pin.asset -or "$($seen.name)" -eq $pin.asset)) {
            $a = @{}; foreach ($k in $seen.Keys) { $a[$k] = $seen[$k] }
            $a.pin = $pin.sha256; $a.pinned = $true
            return $a
        }
        if (-not $pin.asset -or $place.kind -eq 'gitlab') { return $null }
        return @{ tag = $pin.tag; name = $pin.asset; url = "$($place.web)/releases/download/$([Uri]::EscapeDataString($pin.tag))/$([Uri]::EscapeDataString($pin.asset))"; size = 0.0; digest = ''; pin = $pin.sha256; pinned = $true }
    }
    if ($seen.url) { $seen } else { $null }
}
# Whether the host said the repository is not there: 'takedown' (HTTP 451: blocked for legal
# reasons) or 'missing' (HTTP 404 for the repository itself: deleted, private or renamed away);
# '' where it did not say so.
function Get-RepoGone($e, $r = $null) {
    if (-not $r) { $r = $e.rec }
    $place = Get-ReleasePlace $e $r
    if (-not $place) { return '' }
    "$((Get-ReleaseSeen $e $r $place).gone)"
}
# ---- A project that can no longer be downloaded ----
# A repository its host blocked (HTTP 451, after a DMCA notice) or that is not there any more
# (deleted, made private, renamed away: HTTP 404) stays in the lists, marked "no longer
# available" with the reason, and nothing of it is fetched: "Download", "Update", the ready-made
# version and "Fork on GitHub" are shown disabled with the reason (Show-ForkButtons), Install-Fork
# and Install-Release say so and do nothing, and the look for updates passes it over. A copy that
# is here stays fully usable: started, set, and built again from the copy (a build fetches
# nothing). Where it is known from, first that which says the most recent:
#   check      the look at its latest release (Step-Release, Get-RepoGone): what the host said
#              when last asked, not asked again for six hours;
#   fetch      a download, an update or a look for updates of it that failed with what Git says
#              of a repository it cannot read (the row faultGone, launcher.ps1): kept with its
#              record (`gone`, `goneAt`; Set-ForkGone) until a later download of it or a look
#              that found it says otherwise;
#   portwatch  PortWatch's list, which says it was taken down or is missing (Read-Catalog);
#   list       the launcher's own list (launcher-forks.json, `gone`).
# A look that found the repository there, after the last time one of the others said it is gone,
# goes before them. Nothing here asks the network.
# What is known: `why` ('takedown' or 'missing'), `from` (one of the four) and `at`; nothing
# where it is not known to be gone, and for a folder of the owner's own.
function Get-ForkGone($e) {
    if (-not $e) { return $null }
    $r = $e.rec
    if ($r -and $r.local) { return $null }
    $place = Get-ReleasePlace $e $r
    $seen = if ($place) { Get-ReleaseSeen $e $r $place } else { @{} }
    $when = { param($t) $d = [datetime]::MinValue; if ("$t") { try { $d = [datetime]"$t" } catch { } }; $d }
    if ("$($seen.gone)" -in 'takedown', 'missing') { return @{ why = "$($seen.gone)"; from = 'check'; at = "$($seen.at)" } }
    # (The host answered for it: it is there, as of then.)
    $there = [bool]($seen.there -or $seen.url -or $seen.tag)
    if ($r -and "$($r.gone)" -in 'takedown', 'missing' -and -not ($there -and (& $when $seen.at) -gt (& $when $r.goneAt))) { return @{ why = "$($r.gone)"; from = 'fetch'; at = "$($r.goneAt)" } }
    if ($there) { return $null }
    $said = $script:catalogGone["$($e.key)"]
    if ($said) { return @{ why = $said; from = 'portwatch'; at = '' } }
    $known = if ($e.known) { $e.known } else { Get-KnownOf $r }
    if ($known -and $known.gone) { return @{ why = "$($known.gone)"; from = 'list'; at = '' } }
    $null
}
# The reason in a few words ('gesperrt (DMCA)'), and whole (dTakedown or dGone).
function Get-GoneShort($gone) { T "goneWhy_$($gone.why)" }
function Get-GoneText($gone) { T $(if ($gone.why -eq 'takedown') { 'dTakedown' } else { 'dGone' }) }
# Where it is known from, as a sentence.
function Get-GoneFrom($gone) {
    $at = if ($gone.at) { try { ([datetime]$gone.at).ToString((T 'date')) } catch { "$($gone.at)" } } else { '' }
    T "goneFrom_$($gone.from)" @($at)
}
# A step that fetches from a project's repository (its download, its update, the look for a
# newer commit: they carry `goneKey`) failed with what Git says of a repository it cannot read
# (launcher.ps1, where a step ends): kept with its record, so that the lists say it from then on
# without asking the network again. HTTP 451 in its last lines: blocked; else not there.
function Set-ForkGone($s) {
    $r = $config.forks["$($s.goneKey)"]
    if (-not $r -or $r.local) { return }
    $lines = @(if ($s.tail) { $s.tail.ToArray() }) -join "`n"
    $r.gone = if ($lines -match '(?i)\b451\b|repository\s+has\s+been\s+disabled|access\s+to\s+this\s+repository') { 'takedown' } else { 'missing' }
    $r.goneAt = (Get-Date).ToString('o')
    Save-Config
    Say (T 'goneSaid' @($(if ("$($s.name)") { "$($s.name)" } elseif ("$($r.name)") { "$($r.name)" } else { "$($s.goneKey)" }), (T "goneWhy_$($r.gone)")))
    # (Git says the same of a blocked repository as of a deleted one: which of the two it is, is
    # asked once of the host, by the look at its latest release (Step-Release: 451 or 404), whose
    # answer goes before this one from then on.)
    $e = Get-Entry "$($s.goneKey)"
    $place = if ($e) { Get-ReleasePlace $e $r } else { $null }
    if ($place -and -not $script:releaseAsk -and $keep -and -not $Shot) { $script:releaseAsk = @{ key = $e.key; repo = "$($e.repo)"; place = $place; phase = 'release'; web = Start-Web $place.api } }
    Show-Forks; Show-Fork
}
# Such a step that went through: what was kept of a failure before is no longer so.
function Clear-ForkGone($s) {
    $r = $config.forks["$($s.goneKey)"]
    if (-not $r -or -not "$($r.gone)") { return }
    $r.gone = ''; $r.goneAt = ''
    Save-Config
}
$script:releaseOf = @{}
# The HTTP status an answer that did not come names ("(404)", "(451)"); 0 where it names none.
function Get-WebStatus($w) { if ("$($w.error)" -match '\((\d{3})\)') { [int]$matches[1] } else { 0 } }
# (Each look of the window's timer.) A look goes through these, each a question of its own:
#   release   the latest release, of the place asked (Get-ReleasePlace);
#   repo      on GitHub, where it said 404 for that: the repository itself (gone, or there without
#             a release); a 451 says it was taken down;
#   readme    on GitHub, where there was nothing to run but an installer, or no release: its
#             README, for a line that says the code is elsewhere (Find-MovedLine);
#   probe     the host that line names: whether it has that repository; if it has, the project is
#             followed there, and its release asked of it (release again, of that place).
# What the first look found is kept, whatever comes after it, so that it is not asked again for
# six hours; a host that does not answer leaves the project where it was.
function Step-Release {
    $a = $script:releaseAsk
    if (-not $a -or -not (Step-Web $a.web)) { return }
    $script:releaseAsk = $null
    $now = (Get-Date).ToString('o')
    $next = $null
    switch ($a.phase) {
        'release' {
            # (No release at all is an answer too: not asked again for six hours.)
            $found = if ($null -ne $a.web.text) { Read-Release $a.web.text $a.place } else { @{ at = $now } }
            $found.from = $a.place.api
            $status = if ($null -eq $a.web.text) { Get-WebStatus $a.web } else { 0 }
            if ($status -eq 451) { $found.gone = 'takedown' }
            # (An answer of the host: the repository is there. Get-ForkGone.)
            if ($null -ne $a.web.text) { $found.there = $true }
            $a.found = $found
            if ($a.place.kind -eq 'github' -and -not $found.gone) {
                if ($status -eq 404) { $next = 'repo' }
                elseif (-not $found.url -or $found.installer) { $next = 'readme' }
            }
        }
        'repo' {
            $status = if ($null -eq $a.web.text) { Get-WebStatus $a.web } else { 0 }
            if ($status -eq 451) { $a.found.gone = 'takedown' } elseif ($status -eq 404) { $a.found.gone = 'missing' }
            elseif ($null -ne $a.web.text) { $a.found.there = $true; $next = 'readme' }
        }
        'readme' {
            $said = if ($null -ne $a.web.text -and "$($a.web.text)".Length -lt 2MB) { Find-MovedLine "$($a.web.text)" } else { $null }
            if ($said) { $a.moved = $said; $next = 'probe' }
        }
        'probe' {
            $there = $false
            if ($null -ne $a.web.text) { try { $j = ConvertFrom-Json "$($a.web.text)"; $there = [bool]("$($j.full_name)$($j.path_with_namespace)") } catch { } }
            if ($there) {
                $moved = @{ url = $a.moved.url; line = $a.moved.line; at = $now }
                $r = $config.forks[$a.key]
                if ($r) { $r.moved = $moved } else { $script:movedOf[$a.key] = $moved }
                # (Its owner said to stay on GitHub: what GitHub said is all.)
                if ($r -and $r.movedOff) { break }
                # (What GitHub said is kept as GitHub's; the host's release is asked now.)
                if ($r) { $r.releaseSeen = $a.found; Save-Config } else { $script:releaseOf[$a.key] = $a.found }
                $place = Get-RepoPlace $a.moved.url
                if ($place) { $script:releaseAsk = @{ key = $a.key; repo = $a.repo; place = $place; phase = 'release'; web = Start-Web $place.api } }
                if ($script:pick -eq $a.key) { Show-Fork }
                return
            }
        }
    }
    if ($next) {
        $url = switch ($next) {
            'repo' { $a.place.repoApi }
            'readme' { "https://raw.githubusercontent.com/$($a.place.owner)/$($a.place.name)/HEAD/README.md" }
            'probe' { (Get-RepoPlace $a.moved.url).repoApi }
        }
        $a.phase = $next; $a.web = Start-Web $url
        $script:releaseAsk = $a
        return
    }
    $found = $a.found
    $r = $config.forks[$a.key]
    if ($r) {
        $r.releaseSeen = $found
        # (A ready-made version that is here and is no longer the latest; not said of a project that is pinned.)
        if ($r.release -and $found.tag -and $found.url -and $r.release -ne $found.tag -and -not (Get-Pin (Get-Entry $a.key))) { $r.newer = $found.tag }
        Save-Config
    } else { $script:releaseOf[$a.key] = $found }
    # (Whether it is there or gone shows in the list too: Get-ForkGone.)
    if ($found.gone -or $found.there) { Show-Forks }
    if ($script:pick -eq $a.key -and ($found.url -or $found.gone -or $found.there)) { Show-Fork }
}
# A ready-made version lies in a folder of its own, <key>-release, and is put there in one step:
# it is unpacked into a folder beside it (<folder>.new; an archive that wraps everything in one
# folder is taken from that folder), given a record of what it is, and then the folder that is
# there is renamed to <folder>.old (an older one of that name goes) and the new one takes its
# place. Where a step of that fails, what was there is put back and why is said. The version
# before thus stays beside the one installed, and "Back to the previous version" swaps the two.
# The record (launcher-install.json in the version's folder, written whole): the project, the
# release's tag, the file and where it was fetched from, when, the SHA-256 of the file as it
# arrived, the checksum GitHub published for it if it did, whether the two were compared, and
# the SHA-256 the project was pinned to if it was (`pin`: the file had it, or it is not here).
# (The folder beside, the step down into an archive's one folder, the .old and its way back
# follow XSEmu's launcher, core\RunnerInstall.cpp: see THIRD-PARTY-NOTICES.md.)
# A fetch that did not bring the file (the address was not reached, the transfer broke off, or
# what came did not have the checksum it is compared with) is kept for the project while the
# window is open (`$script:fetchFailed`: the file's address and the checksums it was to be
# compared with), and the project's pane then has "Try the download again": the same file
# asked for once more, by the same step, with the same checks. That file was asked about when
# it was first fetched, and is not asked about a second time; where another file is offered
# meanwhile (a newer release, another pin), the button is gone and the questions come again.
$script:installRecord = 'launcher-install.json'
$script:fetchFailed = @{}
# The last fetch of the project `$key` failed for the file `$asset`; with no file, that it did
# not (a new fetch begins, or the file came and was right).
function Set-FetchFailed($key, $asset = $null) {
    if ($asset) { $script:fetchFailed["$key"] = @{ url = "$($asset.url)"; pin = "$($asset.pin)"; digest = "$($asset.digest)" } }
    else { $script:fetchFailed.Remove("$key") }
}
# Whether the file offered now (`$asset`) is the one whose fetch failed last: the same address,
# to be compared with the same checksums.
function Test-FetchFailed($key, $asset) {
    $was = $script:fetchFailed["$key"]
    [bool]($was -and $asset -and $was.url -eq "$($asset.url)" -and $was.pin -eq "$($asset.pin)" -and $was.digest -eq "$($asset.digest)")
}
function Read-InstallRecord($folder) {
    try { ConvertTo-Table (ConvertFrom-Json ([IO.File]::ReadAllText((Join-Path $folder $script:installRecord)))) } catch { @{} }
}
# ---- A fork's program, as it was when the launcher installed or built it ----
# Written down with the fork in launcher.json (not in the fork's folder: an install replaces that
# folder whole, and what is to be compared with a file should not lie beside it): `programFile`
# (the program, from the fork's folder on), `programSize`, `programTime` (when it was last
# written, in UTC, as ticks) and `programSha256`. It is written down when a ready-made version is
# put in place or put back, and when a build the launcher ran has ended well. A folder of the
# owner's own that the launcher never built has no such record and is never looked at.
# Before a start (Confirm-Program, from launcher.ps1's Start-Title) the program that is about to
# be started is held against it: its size and its time first, and only where one of them is
# another (or the program is another file) its SHA-256. A program with other bytes, or one that
# is gone, is said in the lines and asked about once: start anyway, do not start, or, of one
# that changed, take it as the new state (what a build made outside the launcher wants). Nothing
# is repaired, nothing is fetched, and without a "no" to that question the start goes on.
# The size and the time of the file `$program` now ($null where it is not there).
function Get-ProgramFacts($program) {
    try {
        $file = New-Object IO.FileInfo "$program"
        if (-not $file.Exists) { return $null }
        @{ size = [long]$file.Length; time = "$($file.LastWriteTimeUtc.Ticks)" }
    } catch { $null }
}
# The record `$r`'s program written down as it is now (`$program`, else the one found in its
# folder). Whether there is one written down afterwards: a fork without a program, or one whose
# program cannot be read, is left without a record, and so without a check.
function Set-ProgramRecord($r, $program = $null) {
    if (-not $r) { return $false }
    if (-not "$program") { $program = Find-Program $r.dir }
    $r.programFile = ''; $r.programSize = 0; $r.programTime = ''; $r.programSha256 = ''
    $facts = if ("$program") { Get-ProgramFacts $program } else { $null }
    if (-not $facts) { return $false }
    try { $sha = Get-Sha256 "$program" } catch { return $false }
    $dir = "$($r.dir)".TrimEnd('\')
    $r.programFile = if ($dir -and "$program".StartsWith("$dir\", [StringComparison]::OrdinalIgnoreCase)) { "$program".Substring($dir.Length + 1) } else { "$program" }
    $r.programSize = $facts.size; $r.programTime = $facts.time; $r.programSha256 = $sha
    $true
}
# The program `$program` of the record `$r`, against what was written down: 'none' (nothing was),
# 'same', 'changed' (other bytes) or 'gone'. The same bytes with another time, or found at
# another place in the fork's folder, are the same program: that is written down, and nothing said.
function Test-ProgramRecord($r, $program) {
    if (-not $r -or "$($r.programSha256)" -notmatch '^[0-9a-fA-F]{64}$') { return 'none' }
    $dir = "$($r.dir)".TrimEnd('\')
    $was = if ([IO.Path]::IsPathRooted("$($r.programFile)") -or -not $dir) { "$($r.programFile)" } else { Join-Path $dir "$($r.programFile)" }
    $now = if ("$program") { "$program" } else { $was }
    $facts = Get-ProgramFacts $now
    if (-not $facts) { return 'gone' }
    $there = [string]::Equals($now, $was, [StringComparison]::OrdinalIgnoreCase)
    if ($there -and $facts.size -eq [long]$r.programSize -and $facts.time -eq "$($r.programTime)") { return 'same' }
    try { $sha = Get-Sha256 $now } catch { return 'changed' }
    if ($sha -ne "$($r.programSha256)".ToLowerInvariant()) { return 'changed' }
    $r.programFile = if ($dir -and $now.StartsWith("$dir\", [StringComparison]::OrdinalIgnoreCase)) { $now.Substring($dir.Length + 1) } else { $now }
    $r.programSize = $facts.size; $r.programTime = $facts.time
    'same'
}
# Before a start: whether it goes on. The program of the fork in use, where one was written
# down, is looked at (Test-ProgramRecord); one that changed or is gone is said and asked about.
function Confirm-Program {
    $r = $script:fork
    $state = Test-ProgramRecord $r $script:victory
    if ($state -in 'none', 'same') { return $true }
    $name = if ($r.name) { "$($r.name)" } else { Split-Path "$($script:root)" -Leaf }
    if ($state -eq 'gone') {
        Say (T 'programGone' @("$($script:victory)"))
        if (Show-Ask (T 'askGoneTitle' @($name)) (T 'askGone' @("$($script:victory)", "`n")) (T 'askProgramYes') (T 'askProgramNo')) { return $true }
        Say (T 'programNotStarted')
        return $false
    }
    Say (T 'programChanged' @("$($script:victory)"))
    $answer = Show-Ask (T 'askProgramTitle' @($name)) (T 'askProgram' @("$($script:victory)", "`n")) (T 'askProgramYes') (T 'askProgramNo') '' (T 'askProgramTake')
    if ("$answer" -eq 'other') {
        # (As it is now, by the owner's word: after a build of their own it is the program they made.)
        if (Set-ProgramRecord $r $script:victory) { Say (T 'programTaken' @("$($script:victory)")); Save-Config; Add-History 'fork' 'hProgramTaken' @($name) }
        return $true
    }
    if ($answer) { return $true }
    Say (T 'programNotStarted')
    $false
}
# ---- A newer version of the fork in use, before a start ----
# Where the launcher already knows that the fork in use has a newer version than the one here,
# a start asks once (Confirm-ForkUpdate, from Start-Play and Start-Title, after the question of the
# game's version): "There is an update for <fork> (<here> → <new>)", with
#   Get the update    the launcher's own way of updating that kind of fork, as the FORKS tab runs it
#                     (with its questions): nothing is started, and the player starts again once
#                     it is done (Start-ForkUpdate);
#   Play anyway       the start goes on; for that new version the question does not come again
#                     (`updateSkipped` of the fork's record), for a newer one it does. Esc is this;
#   Don't ask again   the start goes on, and the question is off for this installation and every
#                     fork (`forkUpdateAsk` in launcher.json; the switch under Settings → Game start
#                     turns it on again).
# What is known, by the fork's kind (Get-ForkUpdate). Nothing is asked of the network for it:
#   release  a ready-made version installed (`release`, its tag) and the host's latest release
#            another (`newer`, kept by the look at its release, Step-Release: not more often than
#            every six hours, when its pane is shown). Where both tags are version numbers, the
#            latest must be the higher one.
#   source   a checkout the launcher built (`commit`) and the branch's newest commit another
#            (`newer`, from "Check for updates": Find-Updates).
#   package  the Palmline Launcher's package (its VERSION) and a newer one its look for an update
#            found (launcher-edition.ps1, Step-Package).
# Nothing is asked of a folder of the owner's own, of a fork pinned to a version or one that can no
# longer be downloaded, where nothing newer is known, or for a start by -Start. ("Prepare before
# starting" builds shaders and pipelines only; it updates no fork, so it stands in for none of this.)
# The numbers of a version ('v1.2.3', '2026.12.22.2'), or $null where it is no such.
function Get-VersionNumbers($text) {
    if ("$text".Trim() -notmatch '^[vV]?(\d{1,15}(?:\.\d{1,15})+)') { return $null }
    , @($matches[1] -split '\.' | ForEach-Object { [double]$_ })
}
# 1 where `$a` is the higher version, -1 where `$b` is, 0 where they are the same; $null where
# either is no version number.
function Compare-ForkVersion($a, $b) {
    $x = Get-VersionNumbers $a; $y = Get-VersionNumbers $b
    if ($null -eq $x -or $null -eq $y) { return $null }
    for ($i = 0; $i -lt [math]::Max($x.Count, $y.Count); $i++) {
        $p = if ($i -lt $x.Count) { $x[$i] } else { 0 }
        $q = if ($i -lt $y.Count) { $y[$i] } else { 0 }
        if ($p -ne $q) { return $(if ($p -gt $q) { 1 } else { -1 }) }
    }
    0
}
# What is known of a newer version: `kind` (release, source, package), `from` (the one here) and
# `to` (the newer one); $null where nothing is. `$r`: the fork's record; `$held`: it is pinned to
# a version or can no longer be downloaded; `$pkg`: of the Palmline Launcher, its package's
# `version` and the newer one `found`.
function Get-ForkUpdate($r, [bool]$held = $false, $pkg = $null) {
    if ($pkg) {
        if ("$($pkg.found)" -and "$($pkg.version)" -and (Compare-ForkVersion "$($pkg.found)" "$($pkg.version)") -eq 1) { return @{ kind = 'package'; from = "$($pkg.version)"; to = "$($pkg.found)" } }
        return $null
    }
    if (-not $r -or $r.local -or $held) { return $null }
    $to = "$($r.newer)".Trim()
    if (-not $to) { return $null }
    $from = "$($r.release)".Trim()
    if ($from) {
        # (A tag that is the one here, or a lower version than it, is no update.)
        if ($to -eq $from -or (Compare-ForkVersion $to $from) -in 0, -1) { return $null }
        return @{ kind = 'release'; from = $from; to = $to }
    }
    if ($to -notmatch '^[0-9a-f]{7,40}$' -or -not "$($r.dir)") { return $null }
    $from = "$($r.commit)".Trim()
    if ($from -and ($to.StartsWith($from) -or $from.StartsWith($to))) { return $null }
    @{ kind = 'source'; from = $from; to = $to.Substring(0, 7) }
}
# Whether `$update` is to be asked about: the question is on (`$on`), and "Play anyway" was not
# said for that version (`$skipped`).
function Test-ForkUpdateAsk($update, [bool]$on, $skipped) { [bool]($update -and $on -and "$skipped" -ne "$($update.to)") }
# Get-ForkUpdate of the fork in use, with its `name` and its `entry`.
function Get-ForkUpdateNow {
    if ($script:edition) {
        if (-not $script:pkgFound -or -not $script:package) { return $null }
        $u = Get-ForkUpdate $null $false @{ version = "$($script:package.version)"; found = "$($script:pkgFound.version)" }
        if ($u) { $u.name = 'Palmline' }
        return $u
    }
    $r = $script:fork
    if (-not $script:forkKey -or -not $r -or $r.local -or -not "$($r.newer)") { return $null }
    $e = Get-Entry $script:forkKey
    if (-not $e) { return $null }
    $u = Get-ForkUpdate $r ([bool]((Get-Pin $e) -or (Get-ForkGone $e)))
    if (-not $u) { return $null }
    # (A checkout the launcher did not build: the commit it is at, as Git says it.)
    if ($u.kind -eq 'source' -and -not $u.from) { $c = Get-Commit $r.dir; $u.from = $(if ($c) { $c.Substring(0, [math]::Min(7, $c.Length)) } else { '?' }) }
    $u.name = $(if ($e.name) { "$($e.name)" } else { "$($r.name)" }); $u.entry = $e
    $u
}
# Before a start: whether it goes on. With `$shot`, the question is rendered to that file (of the
# fork in use where an update of it is known, else of an example) and nothing is asked.
function Confirm-ForkUpdate([string]$shot = '') {
    if (-not $shot -and ($Start -or -not $config.forkUpdateAsk)) { return $true }
    $u = try { Get-ForkUpdateNow } catch { $null }
    if ($shot -and -not $u) { $u = @{ kind = 'release'; from = 'v1.4.0'; to = 'v1.5.0'; name = $(if ("$($script:fork.name)") { "$($script:fork.name)" } else { 'Palmline' }) } }
    $r = $script:fork
    if (-not $shot -and -not (Test-ForkUpdateAsk $u ([bool]$config.forkUpdateAsk) "$($r.updateSkipped)")) { return $true }
    $text = (T 'updAskText' @($u.name, $u.from, $u.to)) + "`n`n" + (T "updHow_$($u.kind)") + "`n`n" + (T 'updAskWhere')
    $answer = Show-Ask (T 'updAskTitle' @($u.name, $u.from, $u.to)) $text (T 'updAskGet') (T 'updAskPlay') $shot (T 'updAskNever')
    if ($shot) { return $false }
    if ("$answer" -eq 'other') { $config.forkUpdateAsk = $false; Save-Config; Show-UpdateAskRow; Say (T 'updNever'); return $true }
    if ($answer -ne $true) { $r.updateSkipped = "$($u.to)"; Save-Config; Say (T 'updSkipped' @($u.name, $u.to)); return $true }
    Start-ForkUpdate $u
    $false
}
# "Get the update": the update of that kind of fork, as its own buttons start it (with their
# questions); said where it runs, and where there is nothing to fetch it by, its pane is shown.
function Start-ForkUpdate($u) {
    if ($u.kind -eq 'package') { if (Get-Command Start-PackageDownload -ErrorAction SilentlyContinue) { Start-PackageDownload }; return }
    $e = if ($u.entry) { $u.entry } else { Get-Entry $script:forkKey }
    if (-not $e) { return }
    $was = $script:queue.Count
    if ($u.kind -eq 'release') { Install-Release $e } else { Install-Fork $e }
    if ($script:queue.Count -gt $was) { Say (T 'updQueued' @($e.name)); return }
    if ($u.kind -eq 'release' -and -not (Get-ReleaseAsset $e $e.rec)) { Say (T 'updNoFile' @($e.name)); Set-Tab 'forks'; Select-Fork $e.key }
}
# The switch under Settings → Game start.
function Show-UpdateAskRow {
    if (-not $ui.AskUpdate) { return }
    $ui.AskUpdate.Content = T 'updSwitch'; $ui.AskUpdate.Tag = T 'updSwitchTag'; $ui.AskUpdate.IsChecked = [bool]$config.forkUpdateAsk
}
# -Poke forkupdate=look (what is known of the fork in use, and whether a start would ask),
# forkupdate=ask (with -Shot: the question rendered to -ShotOut), forkupdate=on or off (the switch),
# forkupdate=show (with -Shot: Settings at its end, with the switch).
function Invoke-ForkUpdatePoke($value) {
    switch ("$value") {
        'look' {
            $u = Get-ForkUpdateNow
            if (-not $u) { 'forkupdate: nothing newer known'; return }
            "forkupdate: $($u.kind) $($u.name) $($u.from) -> $($u.to), ask $(Test-ForkUpdateAsk $u ([bool]$config.forkUpdateAsk) "$($script:fork.updateSkipped)")"
        }
        'ask' { if ($Shot -and $ShotOut) { [void](Confirm-ForkUpdate $ShotOut); exit 0 } else { "forkupdate: asked, $(Confirm-ForkUpdate)" } }
        { $_ -in 'on', 'off' } { $config.forkUpdateAsk = ($value -eq 'on'); Show-UpdateAskRow; "forkupdate: $value" }
        # (With -Shot: Settings, scrolled to its end, where the switch is.)
        'show' {
            Set-Tab 'play'; Set-PlayTab 'settings'
            $size = New-Object Windows.Size $ui.Root.Width, $ui.Root.Height
            $ui.Root.Measure($size); $ui.Root.Arrange((New-Object Windows.Rect $size)); $ui.Root.UpdateLayout()
            $window.FindName('PlaySettings').ScrollToEnd(); $ui.Root.UpdateLayout()
        }
        default { throw '-Poke: forkupdate is look, ask, on, off or show' }
    }
}
# The version before the one installed, where it lies beside it: its `folder` and its `tag`
# ('' where neither its record nor the project's own says); $null where there is none.
function Get-ReleaseBefore($r) {
    if (-not $r -or -not $r.release -or -not "$($r.dir)") { return $null }
    $old = "$("$($r.dir)".TrimEnd('\')).old"
    if (-not (Test-Path -LiteralPath $old -PathType Container) -or -not (Find-Program $old)) { return $null }
    $tag = "$((Read-InstallRecord $old).tag)"
    @{ folder = $old; tag = $(if ($tag) { $tag } else { "$($r.releaseOld)" }) }
}
# An archive unpacked into `$folder` (which is there and empty), with .NET's own ZipFile:
# Expand-Archive reads [ and ] in the folder's name as a pattern. An archive with an entry that
# would land outside the folder (a whole path, or a .. in it) is not unpacked at all. Each entry is
# written by its own name, with \ and / both read as a folder's sign (an archive made on Windows
# by some tools names its folders with \), so that what is unpacked does not depend on how the
# .NET of this Windows reads such names; names with letters beyond ASCII (UTF-8 in the archive)
# are written as they are.
function Expand-Release($file, $folder) {
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    $root = [IO.Path]::GetFullPath("$folder").TrimEnd('\') + '\'
    $zip = [IO.Compression.ZipFile]::OpenRead($file)
    try {
        $plan = @()
        foreach ($entry in $zip.Entries) {
            $name = "$($entry.FullName)"
            $parts = @($name -split '[\\/]+' | Where-Object { $_ -ne '' -and $_ -ne '.' })
            if ($name -match '^[\\/]' -or $name.Contains(':') -or @($parts | Where-Object { $_ -eq '..' }).Count) { throw (T 'releaseUnsafe' @($name)) }
            if (-not $parts.Count) { continue }
            $to = [IO.Path]::GetFullPath((Join-Path $root ($parts -join '\')))
            if (-not $to.StartsWith($root, [StringComparison]::OrdinalIgnoreCase)) { throw (T 'releaseUnsafe' @($name)) }
            $plan += , @($entry, $to, ($name -match '[\\/]$' -and $entry.Length -eq 0))
        }
        foreach ($p in $plan) {
            if ($p[2]) { [void][IO.Directory]::CreateDirectory($p[1]); continue }
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($p[1]))
            $in = $p[0].Open()
            try { $out = [IO.File]::Open($p[1], [IO.FileMode]::Create, [IO.FileAccess]::Write, [IO.FileShare]::None); try { $in.CopyTo($out) } finally { $out.Dispose() } } finally { $in.Dispose() }
            try { [IO.File]::SetLastWriteTime($p[1], $p[0].LastWriteTime.DateTime) } catch { }
        }
    } finally { $zip.Dispose() }
}
# The folder `$from` takes the place of `$folder`; what was there is kept as <folder>.old, and an
# older one of that name goes once the new one is in its place. Where a step fails, each folder
# is put back where it was. '' if it is done, else why it is not.
function Switch-Release($from, $folder) {
    $old = "$folder.old"; $spare = "$folder.old.$PID"
    $spared = $false; $moved = $false
    try {
        if (Test-Path -LiteralPath $spare) { Remove-Item -LiteralPath $spare -Recurse -Force -ErrorAction Stop }
        if (Test-Path -LiteralPath $folder) {
            if (Test-Path -LiteralPath $old) { [IO.Directory]::Move($old, $spare); $spared = $true }
            [IO.Directory]::Move($folder, $old); $moved = $true
        }
        [IO.Directory]::Move($from, $folder)
    } catch {
        $why = $_.Exception; while ($why.InnerException) { $why = $why.InnerException }
        try { if ($moved -and -not (Test-Path -LiteralPath $folder)) { [IO.Directory]::Move($old, $folder) } } catch { }
        try { if ($spared -and -not (Test-Path -LiteralPath $old)) { [IO.Directory]::Move($spare, $old) } } catch { }
        return "$($why.Message)".Trim()
    }
    if ($spared) { Remove-Item -LiteralPath $spare -Recurse -Force -ErrorAction SilentlyContinue }
    ''
}
# "Back to the previous version": the folder installed and the one kept beside it change places
# (so the way back can be gone again), and the project is the version it was before.
function Restore-Release($e) {
    $r = $e.rec
    $before = Get-ReleaseBefore $r
    if (-not $before) { return }
    $folder = "$($r.dir)".TrimEnd('\'); $swap = "$folder.swap.$PID"
    $at = 0
    try {
        if (Test-Path -LiteralPath $swap) { Remove-Item -LiteralPath $swap -Recurse -Force -ErrorAction Stop }
        [IO.Directory]::Move($folder, $swap); $at = 1
        [IO.Directory]::Move($before.folder, $folder); $at = 2
        [IO.Directory]::Move($swap, $before.folder)
    } catch {
        $why = $_.Exception; while ($why.InnerException) { $why = $why.InnerException }
        try { if ($at -eq 2) { [IO.Directory]::Move($folder, $before.folder); $at = 1 } } catch { }
        try { if ($at -eq 1) { [IO.Directory]::Move($swap, $folder) } } catch { }
        Say (T 'backFailed' @("$($why.Message)".Trim()))
        Show-Forks; Show-Fork
        return
    }
    $was = "$($r.release)"
    $r.release = $(if ($before.tag) { $before.tag } else { '?' }); $r.releaseOld = $was
    $r.newer = ''; $r.built = (Get-Date).ToString('yyyy-MM-dd HH:mm', $inv); $r.translated = ''; $r.warmed = ''
    # (The program in its folder is the earlier version's now: that one is written down.)
    $null = Set-ProgramRecord $r
    Save-Config
    Say (T 'backDone' @($e.name, $r.release, $before.folder))
    if ($e.key -eq $script:forkKey) { Use-Runtime }
    Show-Forks; Show-Fork
}
# The ready-made version is fetched (after a question), checked and put into a folder of its own.
# `-Again` ("Try the download again"): where the file offered is the one whose fetch failed
# last, it is fetched without the questions, which were answered for it then; it is checked as
# ever.
function Install-Release($e, [switch]$Again) {
    $gone = Get-ForkGone $e
    if ($gone) { Say (T 'goneNoFetch' @($e.name, (Get-GoneShort $gone))); return }
    $r = Get-Record $e
    $pin = Get-Pin $e
    if ($pin -and $pin.bad) { Say (T 'pinUnreadable' @($e.name)); return }
    $asset = Get-ReleaseAsset $e $r
    if (-not $asset -or "$($asset.url)" -notmatch '^https://') { return }
    if (-not ($Again -and (Test-FetchFailed $e.key $asset))) {
        # (Of a pinned version the question says that it is, and what its file will be compared with.)
        $asked = if ($asset.pinned) { T 'askReleasePin' @($e.name, $asset.name, $asset.tag, $asset.url, "`n", $(if ($asset.pin) { T 'askPinChecked' @("$($asset.pin)".Substring(0, 16)) } else { T 'askPinUnchecked' })) }
            else { T 'askRelease' @($e.name, $asset.name, ($asset.size / 1MB), $asset.url, "`n") }
        # (The checksum GitHub names for the file, to be seen before the yes; an installer is only downloaded.)
        if ($asset.digest) { $asked += "`n`n" + (T 'askSha' @($asset.digest)) }
        if ($asset.sums) { $asked += "`n`n" + (T 'askSums' @($asset.sumsName)) }
        if ($asset.installer) { $asked += "`n`n" + (T 'askInstaller') }
        if (-not (Show-Ask (T 'askReleaseTitle' @($e.name)) $asked (T 'askReleaseYes') (T 'askNo'))) { return }
        # (GitHub names a checksum for a file only where it has one: without it the file cannot be
        # checked, and it is not installed unless that is said yes to as well. A pinned SHA-256 is
        # such a check, and the stronger one: with it nothing more is asked. A list of checksums in
        # the release is one too; where it has no line for the file, that is asked after the fetch.)
        if (-not $asset.pin -and -not $asset.digest -and -not $asset.sums -and -not (Show-Ask (T 'askUnverifiedTitle' @($e.name)) (T 'askUnverified' @($asset.name, "`n")) (T 'askUnverifiedYes') (T 'askNo'))) { return }
    }
    # (A new fetch: whether the last one failed is what this one says.)
    Set-FetchFailed $e.key
    $curl = Get-Curl
    $folder = Join-Path (Get-InstallDir) (($e.key -replace '[^A-Za-z0-9_.-]+', '-') + '-release')
    New-Item -ItemType Directory -Force (Get-InstallDir) | Out-Null
    $file = Join-Path (Get-InstallDir) ('release-' + [guid]::NewGuid().ToString('n') + $(if ($asset.name -match '\.zip$') { '.zip' } else { '.exe' }))
    $done = {
        param($s)
        $r = $s.rec; $asset = $s.asset
        $new = "$($s.folder).new"; $placed = $false
        try {
            $sha = (Get-FileHash -LiteralPath $s.file -Algorithm SHA256).Hash.ToLowerInvariant()
            # (What the project is pinned to decides, before what GitHub names and before anything
            # is unpacked: a file with another checksum is not the pinned one, whatever else says.)
            # (A file with another checksum may be a damaged download: it can be asked for again.)
            if ($asset.pin) { if ($sha -ne "$($asset.pin)") { Say (T 'pinBad' @($asset.name, "$($asset.pin)", $sha)); Set-FetchFailed $s.key $asset; return } }
            elseif ($asset.digest -and $sha -ne $asset.digest) { Say (T 'releaseBad'); Set-FetchFailed $s.key $asset; return }
            # (The release's own list of checksums, where it has one: both are said, and a file it
            # names with another checksum is not installed.)
            $listed = ''
            if ($asset.sums) {
                $listed = if (Test-Path -LiteralPath "$($s.file).sums") { Read-SumsFor "$($s.file).sums" $asset.name -Alone:("$($asset.sumsName)" -match "^(?i)$([regex]::Escape($asset.name))\.sha256") } else { $null }
                if ($null -eq $listed) { Say (T 'sumsFailed' @($asset.sumsName)); $listed = '' }
                elseif (-not $listed) { Say (T 'sumsNoEntry' @($asset.sumsName, $asset.name)) }
                elseif ($listed -ne $sha) { Say (T 'sumsBad' @($asset.name, $sha, $asset.sumsName, $listed)); Set-FetchFailed $s.key $asset; return }
                else { Say (T 'sumsOk' @($asset.name, $sha, $asset.sumsName, $listed)) }
                # (Nothing else to check it by: asked now, as it is before a fetch without any checksum.)
                if (-not $listed -and -not $asset.pin -and -not $asset.digest -and -not (Show-Ask (T 'askUnverifiedTitle' @($s.name)) (T 'askUnverified' @($asset.name, "`n")) (T 'askUnverifiedYes') (T 'askNo'))) { return }
            }
            # (An installer is put in a folder of its own and left there: the launcher never runs it.)
            if ($asset.installer) {
                $keepDir = "$($s.folder)-installer"; [void][IO.Directory]::CreateDirectory($keepDir)
                $kept = Join-Path $keepDir $asset.name
                if (Test-Path -LiteralPath $kept) { Remove-Item -LiteralPath $kept -Force }
                Move-Item -LiteralPath $s.file -Destination $kept
                Say (T 'installerSaved' @($s.name, $kept, $sha))
                return
            }
            if (Test-Path -LiteralPath $new) { Remove-Item -LiteralPath $new -Recurse -Force -ErrorAction Stop }
            [void][IO.Directory]::CreateDirectory($new)
            if ($s.file -match '\.zip$') { Expand-Release $s.file $new } else { [IO.File]::Copy($s.file, (Join-Path $new $asset.name)) }
            # (An archive that wraps everything in one folder: that folder is the version. Looked at
            # first, as Find-Program looks one folder down as well.)
            $from = $new
            $inside = @(Get-ChildItem -LiteralPath $new -Force)
            if ($inside.Count -eq 1 -and $inside[0].PSIsContainer -and (Find-Program $inside[0].FullName)) { $from = $inside[0].FullName }
            elseif (-not (Find-Program $new)) { Say (T 'releaseNone'); return }
            $record = [ordered]@{ project = "$($s.name)"; repository = "$($s.repo)"; tag = "$($asset.tag)"; file = "$($asset.name)"; from = "$($asset.url)"; installed = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ', $inv)
                sha256 = $sha; published = "$($asset.digest)"; verified = [bool](($asset.digest -and $sha -eq $asset.digest) -or ($listed -and $sha -eq $listed)); pin = "$($asset.pin)"
                sums = "$($asset.sumsName)"; listed = "$listed" }
            Write-Whole (Join-Path $from $script:installRecord) (($record | ConvertTo-Json) + "`r`n")
            # (A Palmline package: the player's mods of the version it replaces come over, launcher-mods.ps1.)
            if ((Test-Path -LiteralPath $s.folder -PathType Container) -and (Get-Command Merge-ModsFolder -ErrorAction SilentlyContinue) -and (Get-ModsTargetOf (Find-Program $from))) {
                try { $carried = @(Merge-ModsFolder $s.folder $from); if ($carried.Count) { Say (T 'modsCarried' @($carried.Count)) } } catch { Say (T 'releaseFailed' @("$($_.Exception.Message)".Trim())) }
            }
            # (What the runtime keeps lies elsewhere: the folder holds the program only.)
            $why = Switch-Release $from $s.folder
            if ($why) { Say (T 'releaseFailed' @($why)); return }
            $placed = $true
            $was = "$($r.release)"
            if ($r.dir -and $r.dir -ne $s.folder -and (Test-Path -LiteralPath (Join-Path $r.dir '.git'))) { $r.sourceDir = $r.dir }
            $r.dir = $s.folder; $r.release = $asset.tag; $r.commit = ''; $r.newer = ''; $r.built = (Get-Date).ToString('yyyy-MM-dd HH:mm', $inv); $r.translated = ''; $r.warmed = ''
            if (Test-Path -LiteralPath "$($s.folder).old") { $r.releaseOld = $was }
            # (Its program as it was installed is written down, to be looked at again before a start.)
            $null = Set-ProgramRecord $r
            Save-Config
            Say (T 'releaseDone' @($s.name, $asset.tag, $s.folder))
            if ($asset.pin) { Say (T 'pinOk') } elseif (-not $asset.digest -and -not $listed) { Say (T 'releaseSha' @($sha)) }
            if (Test-Path -LiteralPath "$($s.folder).old") { Say (T 'releaseKept' @("$($s.folder).old")) }
            if ($s.key -eq $script:forkKey) { Use-Runtime }
        } catch {
            $why = $_.Exception; while ($why.InnerException) { $why = $why.InnerException }
            Say $(if ($placed) { "! $($why.Message)" } else { T 'releaseFailed' @("$($why.Message)".Trim()) })
        } finally {
            if (Test-Path -LiteralPath $new) { Remove-Item -LiteralPath $new -Recurse -Force -ErrorAction SilentlyContinue }
            Remove-Item -LiteralPath $s.file, "$($s.file).sums" -ErrorAction SilentlyContinue; Show-Forks; Show-Fork
        }
    }
    $place = Get-ReleasePlace $e $r
    $step = @{ kind = 'tool'; title = T 'stepRelease' @($e.name); dir = (Get-InstallDir); rec = $r; asset = $asset; file = $file; folder = $folder; name = $e.name; repo = $(if ($place -and $place.kind -ne 'github') { "$($place.web)" } else { "$($e.repo)" }); key = $e.key; then = $done
        # (The file did not come: the fetch is kept as failed, and the pane offers it again.)
        fail = { param($s) Remove-Item -LiteralPath $s.file -ErrorAction SilentlyContinue; Set-FetchFailed $s.key $s.asset; Show-Fork } }
    # (By https alone, also where the host sends it on: --proto and --proto-redir. The file is named
    # without its folder, which the step starts curl in: an older curl.exe of Windows reads its
    # arguments in the system's code page and loses letters such as ä or Cyrillic in a folder's
    # name; the name of the file itself is plain.)
    if ($curl) { $step.exe = $curl; $step.args = @('--silent', '--show-error', '--fail', '--location', '--proto', '=https', '--proto-redir', '=https', '--max-time', '1800', '--user-agent', 'VIctory-Launcher', '--output', (Split-Path -Leaf $file), $asset.url) }
    else {
        # (No curl on this Windows: fetched here, with the window waiting. A failure is said as a
        # step's is: with what it probably is, where its text says something known.)
        try { [IO.File]::WriteAllBytes($file, (Get-WebBytes $asset.url)) }
        catch {
            Say "! $($_.Exception.Message)"
            $fault = Get-BuildFault @("$($_.Exception.Message)")
            if ($fault) { Say "⚠ $(Get-BuildFaultText $fault)" }
            Remove-Item -LiteralPath $file -ErrorAction SilentlyContinue
            Set-FetchFailed $e.key $asset; Show-Fork
            return
        }
        $step.exe = $env:ComSpec; $step.args = @('/c', 'rem')
    }
    # (With a list of checksums in the release: that list is fetched after the file, and the file is
    # checked and installed when it is there; a list that does not come is said, not a failure.)
    if ($asset.sums) {
        $sums = @{}; foreach ($k in $step.Keys) { $sums[$k] = $step[$k] }
        $sums.title = T 'stepSums' @($asset.sumsName); $sums.fail = $done; $sums.faults = $false
        $step.then = $null
        if ($curl) { $sums.exe = $curl; $sums.args = @('--silent', '--show-error', '--fail', '--location', '--proto', '=https', '--proto-redir', '=https', '--max-time', '120', '--max-filesize', '1048576', '--user-agent', 'VIctory-Launcher', '--output', "$(Split-Path -Leaf $file).sums", $asset.sums) }
        else { try { [IO.File]::WriteAllBytes("$file.sums", (Get-WebBytes $asset.sums)) } catch { }; $sums.exe = $env:ComSpec; $sums.args = @('/c', 'rem') }
        $script:queue.Enqueue($step); $script:queue.Enqueue($sums)
        return
    }
    $script:queue.Enqueue($step)
}
# The SHA-256 a list of checksums names for the file `$name`: lines "<hex>  <name>" (also "*<name>"
# and a folder before it), "SHA256 (<name>) = <hex>", or a file of one checksum alone (<file>.sha256).
# '' where it names none for it; $null where the list cannot be read.
function Read-SumsFor($file, $name, [switch]$Alone) {
    try { $text = [IO.File]::ReadAllText($file) } catch { return $null }
    if ($text.Length -gt 1MB) { return $null }
    $lines = @($text -split '\r?\n' | Where-Object { $_.Trim() })
    foreach ($line in $lines) {
        if ($line -match '^\s*([0-9a-fA-F]{64})\s+\*?(?:.*[\\/])?(.+?)\s*$' -and $matches[2] -ieq $name) { return $matches[1].ToLowerInvariant() }
        if ($line -match '^\s*SHA256\s*\((?:.*[\\/])?(.+?)\)\s*=\s*([0-9a-fA-F]{64})\s*$' -and $matches[1] -ieq $name) { return $matches[2].ToLowerInvariant() }
    }
    if ($Alone -and $lines.Count -eq 1 -and $lines[0] -match '^\s*([0-9a-fA-F]{64})(?![0-9a-fA-F])') { return $matches[1].ToLowerInvariant() }
    ''
}

# ---- The room a project takes ----
# The bytes under its folder and under its shader cache, counted beside the window (a build's
# folder has tens of thousands of files) and kept for ten minutes.
function Get-ForkSize($e, $r) {
    $known = $script:sizes[$e.key]
    $fresh = $known -and ((Get-Date) - $known.at).TotalMinutes -lt 10 -and $known.dir -eq $r.dir
    if (-not $fresh -and -not $script:sizeAsk -and $keep -and -not $Shot) {
        try {
            $cache = Join-Path $state ('cache\' + ($e.key -replace '[^A-Za-z0-9_.-]+', '-'))
            $shell = [powershell]::Create()
            [void]$shell.AddScript({
                    param($folders)
                    foreach ($folder in $folders) {
                        $sum = 0.0
                        if ($folder -and (Test-Path -LiteralPath $folder)) { foreach ($f in Get-ChildItem -LiteralPath $folder -Recurse -File -Force -ErrorAction SilentlyContinue) { $sum += $f.Length } }
                        $sum
                    }
                }.ToString()).AddArgument(@($r.dir, $cache))
            $script:sizeAsk = @{ key = $e.key; dir = $r.dir; shell = $shell; handle = $shell.BeginInvoke() }
        } catch { }
    }
    if (-not $known -or $known.dir -ne $r.dir) { return T 'dSizing' }
    $said = { param($bytes) if ($bytes -ge 1GB) { T 'dGb' @($bytes / 1GB) } else { T 'dMb' @($bytes / 1MB) } }
    $text = T 'dSize' @((& $said $known.folder))
    if ($known.cache -gt 0) { $text += '  ·  ' + (T 'dSizeCache' @((& $said $known.cache))) }
    $text
}
# (Each look of the window's timer.)
function Step-Size {
    $a = $script:sizeAsk
    if (-not $a -or -not $a.handle.IsCompleted) { return }
    $script:sizeAsk = $null
    try {
        $both = @($a.shell.EndInvoke($a.handle))
        $script:sizes[$a.key] = @{ at = Get-Date; dir = $a.dir; folder = [double]$both[0]; cache = [double]$both[1] }
    } catch { } finally { $a.shell.Dispose() }
    if ($script:pick -eq $a.key -and $script:forkTab -eq 'general' -and -not $ui.FDetail.IsKeyboardFocusWithin) { Show-Fork }
}
# Whether the projects downloaded have a newer version (asked of their repositories; nothing is fetched).
function Find-Updates {
    if ($script:edition) { return }
    Find-Tools
    if (-not $script:tools.git) { Say (T 'toolsMissing' @('Git')); return }
    foreach ($e in Get-Entries) {
        $r = $e.rec
        if (-not $r -or $r.local -or -not $r.url -or -not $r.dir -or -not (Test-Path -LiteralPath (Join-Path $r.dir '.git'))) { continue }
        # (A project pinned to a commit stays at it: there is nothing to look for.)
        $pin = Get-Pin $e
        if ($pin -and $pin.kind -eq 'commit') { Say (T 'pinKept' @($e.name, $pin.short)); continue }
        # (Nor one that can no longer be downloaded.)
        $gone = Get-ForkGone $e
        if ($gone) { Say (T 'goneSkip' @($e.name, (Get-GoneShort $gone))); continue }
        $script:queue.Enqueue(@{ kind = 'tool'; title = T 'stepLs' @($e.name); exe = $script:tools.git; args = @('ls-remote', '--', $r.url, $(if ($r.branch) { $r.branch } else { 'HEAD' })); dir = $r.dir; rec = $r; name = $e.name; goneKey = $e.key
            then = {
                param($s)
                $r = $s.rec
                $theirs = "$($s.lines | Select-Object -First 1)" -split '\s+' | Select-Object -First 1
                $ours = Get-Commit $r.dir
                $r.newer = $(if ($theirs -match '^[0-9a-f]{40}$' -and $ours -and $theirs -ne $ours) { $theirs.Substring(0, 7) } else { '' })
                Say $(if ($r.newer) { T 'newerSaid' @($s.name, $r.newer) } else { T 'upToDate' @($s.name) })
                Save-Config; Show-Forks; Show-Fork
            } })
    }
}
function Use-Fork($e) {
    $r = $e.rec
    if (-not $r -or -not (Find-Program $r.dir)) { Say (T 'noProgramIn' @($(if ($r) { $r.dir }))); return $false }
    $ui.Runtime.Text = $r.dir; Use-Runtime; Save-Config
    Say (T 'forkUsed' @($e.name))
    Add-History 'fork' 'hUse' @($e.name)
    $true
}
# "Pin this version": the project is held at what is installed of it now. Of a ready-made
# version that is its release, with the file and that file's SHA-256 as the version's install
# record has them from when it was installed (launcher-install.json); of a checkout, the commit
# it is at.
function Set-Pin($e) {
    $r = $e.rec
    if (-not $r -or $r.local -or -not "$($r.dir)" -or -not (Test-Path -LiteralPath $r.dir)) { return }
    $said = ''
    if ($r.release) {
        $record = Read-InstallRecord $r.dir
        $tag = if ("$($record.tag)") { "$($record.tag)" } else { "$($r.release)" }
        $plain = Read-Pin @{ tag = $tag }
        if (-not $plain -or $plain.bad) { Say (T 'pinNoVersion' @($e.name)); return }
        # (Only a file and a checksum that are both there and both as such are written.)
        $whole = Read-Pin @{ tag = $tag; asset = "$($record.file)"; sha256 = "$($record.sha256)" }
        $has = [bool]($whole -and -not $whole.bad -and $whole.asset -and $whole.sha256)
        $r.pinTag = $tag; $r.pinAsset = $(if ($has) { $whole.asset } else { '' }); $r.pinSha256 = $(if ($has) { $whole.sha256 } else { '' }); $r.pinCommit = ''; $r.pinOff = $false
        $said = $tag
        Say $(if ($has) { T 'pinSetSha' @($e.name, $tag, $whole.asset, $whole.sha256) } else { T 'pinNoRecord' @($e.name, $tag) })
    } else {
        if (-not $script:tools) { Find-Tools }
        $commit = "$(Get-Commit $r.dir)"
        if ($commit -notmatch '^[0-9a-f]{40}$') { Say (T 'pinNoCommit' @($e.name)); return }
        $r.pinCommit = $commit.ToLowerInvariant(); $r.pinTag = ''; $r.pinAsset = ''; $r.pinSha256 = ''; $r.pinOff = $false
        $said = $commit.Substring(0, 7)
        Say (T 'pinSet' @($e.name, $said))
    }
    Save-Config
    Add-History 'fork' 'hPin' @($e.name, $said)
    Show-Forks; Show-Fork
}
# A pin is left: the owner's own is taken away, and what the launcher's list pins the project to
# is not followed any more either (kept with the project's record: the list is not the owner's
# to change). What is installed stays as it is; the next update follows the branch again, or
# the latest release.
function Clear-Pin($e) {
    $r = Get-Record $e
    $r.pinTag = ''; $r.pinAsset = ''; $r.pinSha256 = ''; $r.pinCommit = ''
    $r.pinOff = [bool]($e.known -and $e.known.pin)
    Save-Config
    Say (T 'pinGone' @($e.name)); Add-History 'fork' 'hUnpin' @($e.name)
    Show-Forks; Show-Fork
}
# A button of the project shown.
# What is passed to a project's start with one of its choices set to a value: `-Name value` put
# in place of what was there for that name, or taken out where it was that value already.
# (What is passed is taken apart and put together as it is read at a start: launcher.ps1's
# Split-Arguments and Get-Argument, so that a piece in quotes stays the piece it was.)
function Set-ArgChoice($passed, $name, $value) {
    $tokens = @(Split-Arguments $passed); $kept = @(); $was = ''
    for ($i = 0; $i -lt $tokens.Count; $i++) {
        if ($tokens[$i] -eq "-$name") { if ($i + 1 -lt $tokens.Count -and $tokens[$i + 1] -notlike '-*') { $was = $tokens[$i + 1]; $i++ }; continue }
        $kept += $tokens[$i]
    }
    if ($was -ne $value) { $kept += "-$name", $value }
    @($kept | ForEach-Object { Get-Argument $_ }) -join ' '
}
function Invoke-Fork($what) {
    $e = Get-Entry $script:pick; if (-not $e) { return }
    if ($what -match '^choice:([A-Za-z][A-Za-z0-9]*)=([A-Za-z0-9._-]+)$') {
        # (Only a choice its start has, and one of that choice's values.)
        $name = $matches[1]; $value = $matches[2]; $choice = $script:starterChoices[$name]
        if ($e.key -ne $script:forkKey -or -not $choice -or $choice.values -notcontains $value) { return }
        $r = Get-Record $e
        $r.args = Set-ArgChoice $r.args $name $value
        Save-Config; Update-Form; Show-Fork
        return
    }
    if ($what -like 'flag:*') {
        # (A switch of its start, put into or taken out of what is passed.)
        $flag = $what.Substring(5); $r = Get-Record $e
        $have = @(Split-Arguments $r.args)
        $r.args = @($(if ($have -contains $flag) { $have | Where-Object { $_ -ne $flag } } else { $have + $flag }) | ForEach-Object { Get-Argument $_ }) -join ' '
        Save-Config; Update-Form; Show-Fork
        return
    }
    # (The buttons of the part "Keyboard & mouse".)
    if ($what -like 'keys:*') { Invoke-Keys $what.Substring(5); return }
    if ($what -like 'helper:*') {
        # (Only one of the scripts found there, in a window of its own that stays open.)
        $file = $what.Substring(7)
        if (@(Get-Helpers $e.rec) -notcontains $file) { return }
        # (Named from the checkout on; run in the folder it belongs to: its own, or the one its scripts\ is in.)
        $full = Join-Path $e.rec.dir $file; $ws = Split-Path $full; if ((Split-Path $ws -Leaf) -eq 'scripts') { $ws = Split-Path $ws }
        if ($file -like '*.cmd') { Start-Process $env:ComSpec -ArgumentList '/k', "`"$full`"" -WorkingDirectory (Get-Literal $ws) }
        else { Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList '-NoExit', '-ExecutionPolicy', 'Bypass', '-File', "`"$full`"" -WorkingDirectory (Get-Literal $ws) }
        return
    }
    switch ($what) {
        'install' { Install-Fork $e }
        'download' { Install-Fork $e -DownloadOnly }
        'release' { Install-Release $e }
        # (The fetch that failed, once more; and the submodules a checkout names and does not have. Not while a step runs.)
        'retry' { if (-not $ui.Stop.IsEnabled) { Install-Release $e -Again } }
        'submodules' { if (-not $ui.Stop.IsEnabled) { Update-Submodules $e } }
        'back' { if (-not $ui.Stop.IsEnabled -and -not ((Test-Running) -and $e.key -eq $script:forkKey)) { Restore-Release $e } }
        # (A checkout set back to the commit from before its last update: under the same two conditions.)
        'before' { if (-not $ui.Stop.IsEnabled -and -not ((Test-Running) -and $e.key -eq $script:forkKey)) { Restore-Commit $e } }
        'build' { Install-Fork $e -BuildOnly }
        'use' { if (Use-Fork $e) { Show-Fork } }
        'play' { if (Use-Fork $e) { Show-Fork; Start-Title } }
        'folder' { if ($e.rec -and $e.rec.dir -and (Test-Path -LiteralPath $e.rec.dir)) { Start-Process explorer.exe -ArgumentList "`"$($e.rec.dir)`"" } }
        # (Its page where it is fetched from: GitHub, or the host its link names or its README sent it to; https alone.)
        'web' { $place = Get-ReleasePlace $e $e.rec; if ($place -and "$($place.web)" -match '^https://[A-Za-z0-9.-]+(:\d+)?/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$') { Start-Process $place.web } elseif ($e.repo -match '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$') { Start-Process "https://github.com/$($e.repo)" } }
        # (Followed to the host its README names, or kept on GitHub: by its owner's word. Not while a step runs.)
        { $_ -in 'movedoff', 'movedon' } {
            if (-not $ui.Stop.IsEnabled) {
                $r = Get-Record $e; $r.movedOff = ($what -eq 'movedoff')
                if (-not $r.moved -and $script:movedOf[$e.key]) { $r.moved = $script:movedOf[$e.key] }
                Save-Config
                $moved = Get-Moved $e $r
                if ($moved) { Say $(if ($r.movedOff) { T 'movedStay' @($e.name, $e.repo) } else { T 'movedFollow' @($e.name, $moved.url) }) }
                Show-Forks; Show-Fork
            }
        }
        'fork' { if ($e.repo -match '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$') { Start-Process "https://github.com/$($e.repo)/fork" } }
        'pin' { $r = Get-Record $e; $r.pinned = -not $r.pinned; Save-Config; Show-Forks; Show-Fork }
        # (The version it is held at: the one installed pinned, a pin left, the list's pin taken again. Not while a step runs.)
        'pinversion' { if (-not $ui.Stop.IsEnabled) { Set-Pin $e } }
        'unpin' { if (-not $ui.Stop.IsEnabled) { Clear-Pin $e } }
        'pinknown' {
            if (-not $ui.Stop.IsEnabled -and $e.known -and $e.known.pin) {
                $r = Get-Record $e; $r.pinOff = $false; Save-Config
                Say (T 'pinAgain' @($e.name, $(if ($e.known.pin.commit) { $e.known.pin.commit.Substring(0, 7) } else { $e.known.pin.tag })))
                Show-Forks; Show-Fork
            }
        }
        'reset' { $r = $e.rec; if ($r) { $r.samples = 0; $r.mean = 0.0; $r.last = 0.0; $r.lastMedian = 0.0; $r.lastLow = 0.0; $r.lastWorst = 0.0; $r.lastMore = @(); $r.runs = @{}; Save-Config; Show-Forks; Show-Fork } }
        # (Windows Firewall's block of this project's program, made or removed: only ever from these two buttons.)
        { $_ -in 'block', 'unblock' } {
            $program = if ($e.rec -and $e.rec.dir) { Find-Program $e.rec.dir } else { $null }
            if ($program) { Start-NetChange $program ($what -eq 'unblock') }
        }
        # (With a fork that is taken off the list goes the pad add-on's file the launcher laid in its folder: launcher-update.ps1.)
        # (And its keyboard and mouse bindings with its record: "Keyboard and mouse", below.)
        'remove' { if ($e.key -ne $script:forkKey) { if ($e.rec -and $e.rec.dir) { $null = Remove-PadUnder $e.rec.dir }; $bindings = Get-ControlsFile $e.key; if ($bindings) { Remove-Item -LiteralPath $bindings -Force -ErrorAction SilentlyContinue }; $config.forks.Remove($e.key); $script:pick = ''; Save-Config; Show-Forks; Show-Fork } }
        'uninstall' {
            $r = $e.rec
            # (Only a folder the launcher downloaded: a Git clone under the name it gave it.)
            $named = $e.key -replace '[^A-Za-z0-9_.-]+', '-'
            $source = $r -and $r.dir -and (Test-Path -LiteralPath (Join-Path $r.dir '.git')) -and (Split-Path $r.dir -Leaf) -eq $named
            $ready = $r -and $r.dir -and $r.release -and (Split-Path $r.dir -Leaf) -eq "$named-release"
            if (-not $r -or $r.local -or -not ($source -or $ready)) { return }
            # (A ready-made version's folder, and with it the version before that lies beside it.)
            $before = if ($ready -and (Test-Path -LiteralPath "$("$($r.dir)".TrimEnd('\')).old" -PathType Container)) { "$("$($r.dir)".TrimEnd('\')).old" } else { '' }
            if (-not (Show-Ask (T 'askUninstallTitle' @($e.name)) (T 'askUninstall' @($(if ($before) { "$($r.dir)`n$before" } else { $r.dir }), $e.name, "`n")) (T 'askUninstallYes') (T 'askNo'))) { return }
            $gone = $r.dir
            # (The pad add-on's file in it goes with the folder; the folder is remembered for it no longer.)
            $null = Remove-PadUnder $gone
            if ($e.key -eq $script:forkKey) { $ui.Runtime.Text = ''; Use-Runtime }
            # (A folder that cannot be deleted is no build that failed: what is said of those is not said of it.)
            $script:queue.Enqueue(@{ kind = 'tool'; title = T 'stepDelete' @($e.name); exe = $env:ComSpec; args = @('/c', 'rmdir', '/s', '/q', $gone); dir = $state; rec = $r; before = $before; faults = $false
                then = {
                    param($s)
                    if ($s.before -and (Test-Path -LiteralPath $s.before)) { Remove-Item -LiteralPath $s.before -Recurse -Force -ErrorAction SilentlyContinue }
                    $r = $s.rec; $r.dir = ''; $r.commit = ''; $r.built = ''; $r.newer = ''; $r.translated = ''; $r.warmed = ''; $r.release = ''; $r.releaseOld = ''; $r.commitOld = ''
                    # (With its folder goes what was written down of its program.)
                    $r.programFile = ''; $r.programSize = 0; $r.programTime = ''; $r.programSha256 = ''
                    Save-Config; Show-Forks; Show-Fork
                } })
        }
    }
}

# ---- Keyboard and mouse ----
# A fork whose program reads a file of keyboard and mouse bindings (it names <NAME>_CONTROLS_FILE:
# launcher.ps1, Find-ControlsNames; FoxHound's runtime does, and forks that took its controls)
# gets one from the launcher: a file of its own in the launcher's folder (controls\<fork>.txt:
# launcher.ps1, Get-ControlsFile), made on the fork's part "Keyboard & mouse" and handed to its
# program at the start by that variable, once there is such a file (launcher.ps1,
# Get-StartCommand). Each fork has its own; the bindings of another fork can be taken over as a
# copy. The file goes when the fork is taken off the list. The program reads it when it starts and
# again within half a second of a change.
# Its lines: `<function> <key> [<key>]` for each function of the gamepad the keyboard and the
# mouse stand in for (the keys as Windows' virtual-key codes in hexadecimal; 01, 02, 04, 05 and 06
# are the mouse's left, right, middle and side buttons; 10, 11 and 12 Shift, Ctrl and Alt on either
# side; 0 no key), and `mouse 0|1`, `sensitivity <x>` (0.05 to 20), `invert_y 0|1` and `deadzone
# <x>` (0 to 0.9). What is not in it keeps the program's default, so the launcher writes only what
# differs from the defaults, and keeps every line it does not know as it is. It is written as UTF-8
# without a mark (a program reads no UTF-16). The file is read as the program reads it
# (Read-Controls): a line it would skip is skipped here too.
# A key is taken by pressing it while the launcher's own window is in front (no hook: what is
# pressed elsewhere is not seen); a mouse button by a click inside the part. A click outside it
# leaves the key as it was.
# A fork whose program does not read such a file has no bindings of this kind: its part says so and
# shows the keys of the upstream's program, which are fixed.
# (The functions in the order the file and the program have them, with their keys by default: the
# program's FUNCTIONS. The upstream's program has the first key of each and no mouse: its
# FALLBACK_BUTTONS, with W/A/S/D, I/J/K/L, Z and C for the sticks and the triggers.)
$script:controlKeys = [ordered]@{
    menu = 0x1B, 0; view = 0x09, 0; a = 0x0D, 0x20; b = 0x08, 0; x = 0x58, 0; y = 0x59, 0
    up = 0x26, 0; down = 0x28, 0; left = 0x25, 0; right = 0x27, 0
    lb = 0x51, 0; rb = 0x45, 0; ls = 0x46, 0x10; rs = 0x48, 0x04; lt = 0x5A, 0x02; rt = 0x43, 0x01
    move_up = 0x57, 0; move_down = 0x53, 0; move_left = 0x41, 0; move_right = 0x44, 0
    look_up = 0x49, 0; look_down = 0x4B, 0; look_left = 0x4A, 0; look_right = 0x4C, 0
}
# (How many of them each heading of the part stands over: ctlGroups.)
$script:controlGroups = 6, 4, 6, 4, 4
# The key that waits to be pressed (`fn`, `slot`: 0 the first, 1 the second), and whether the
# button of the mouse that was taken is to be let go of without a click.
$script:keyCatch = $null; $script:keySwallow = $false
$script:controlsSeen = @{}
# The bindings as they are without a file.
function New-Controls {
    $keys = [ordered]@{}
    foreach ($fn in $script:controlKeys.Keys) { $keys[$fn] = @([int]$script:controlKeys[$fn][0], [int]$script:controlKeys[$fn][1]) }
    @{ keys = $keys; mouse = $true; sensitivity = 1.0; invertY = $false; deadzone = 0.2; other = @(); there = $false; wide = $false }
}
# A number of the file, as the program reads it (with a point; $null where it is none), held
# within `$low` and `$high`.
function Read-ControlNumber($word, [double]$low, [double]$high) {
    $v = 0.0
    if (-not "$word" -or -not [double]::TryParse("$word", [Globalization.NumberStyles]::Float, $inv, [ref]$v) -or [double]::IsNaN($v) -or [double]::IsInfinity($v)) { return $null }
    [math]::Min($high, [math]::Max($low, $v))
}
# A key of the file (hexadecimal); 0 where it is none.
function Read-KeyWord($word) {
    $w = "$word"; if ($w.StartsWith('+')) { $w = $w.Substring(1) }
    $n = 0
    if ($w -match '^[0-9A-Fa-f]+$' -and [int]::TryParse($w, [Globalization.NumberStyles]::HexNumber, $inv, [ref]$n) -and $n -le 255) { $n } else { 0 }
}
# The file's text read as the program reads it: what is not in it keeps its default, a line of a
# function sets both its keys, a later line wins; `other`: the lines it does not know, kept.
function Read-Controls([string]$text) {
    $c = New-Controls; $other = @()
    foreach ($line in ("$text".TrimStart([char]0xFEFF) -split "`r?`n")) {
        $words = @($line.Trim() -split '\s+' | Where-Object { $_ })
        if (-not $words.Count) { continue }
        $name = $words[0]; $next = if ($words.Count -gt 1) { $words[1] } else { $null }
        if ($name -ceq 'mouse') { $c.mouse = $next -ne '0' }
        elseif ($name -ceq 'invert_y') { $c.invertY = $next -eq '1' }
        elseif ($name -ceq 'sensitivity') { $v = Read-ControlNumber $next 0.05 20; if ($null -ne $v) { $c.sensitivity = $v } }
        elseif ($name -ceq 'deadzone') { $v = Read-ControlNumber $next 0 0.9; if ($null -ne $v) { $c.deadzone = $v } }
        elseif (@($script:controlKeys.Keys) -ccontains $name) { $c.keys[$name] = @((Read-KeyWord $next), $(if ($words.Count -gt 2) { Read-KeyWord $words[2] } else { 0 })) }
        else { $other += $line.TrimEnd() }
    }
    $c.other = $other
    $c
}
# The file's text: what differs from the defaults, then the lines kept.
function Get-ControlsText($c) {
    $d = New-Controls; $lines = @()
    foreach ($fn in $script:controlKeys.Keys) {
        $k = @([int]$c.keys[$fn][0], [int]$c.keys[$fn][1])
        if ($k[0] -eq $d.keys[$fn][0] -and $k[1] -eq $d.keys[$fn][1]) { continue }
        $lines += "$fn " + $(if ($k[1]) { '{0:X2} {1:X2}' -f $k[0], $k[1] } else { '{0:X2}' -f $k[0] })
    }
    if ($c.mouse -ne $d.mouse) { $lines += "mouse $(if ($c.mouse) { 1 } else { 0 })" }
    if ([double]$c.sensitivity -ne $d.sensitivity) { $lines += 'sensitivity ' + ([double]$c.sensitivity).ToString('0.###', $inv) }
    if ($c.invertY -ne $d.invertY) { $lines += "invert_y $(if ($c.invertY) { 1 } else { 0 })" }
    if ([double]$c.deadzone -ne $d.deadzone) { $lines += 'deadzone ' + ([double]$c.deadzone).ToString('0.###', $inv) }
    $lines += @($c.other)
    if ($lines.Count) { ($lines -join "`r`n") + "`r`n" } else { '' }
}
# The bindings of a fork's file (`there`: whether there is one; `wide`: whether it is UTF-16,
# which the program does not read), or the defaults.
function Get-Controls($file) {
    $file = "$file"
    if (-not $file -or -not (Test-Path -LiteralPath $file -PathType Leaf)) { return New-Controls }
    $wide = $false
    try {
        $bytes = [IO.File]::ReadAllBytes($file)
        $wide = $bytes.Length -ge 2 -and (($bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) -or ($bytes[0] -eq 0xFE -and $bytes[1] -eq 0xFF))
        $c = Read-Controls $(if ($wide) { [IO.File]::ReadAllText($file) } else { (New-Object Text.UTF8Encoding $false).GetString($bytes) })
    } catch { $c = New-Controls }
    $c.there = $true; $c.wide = $wide
    $c
}
# The bindings written to a fork's file. Whether that was done (a picture or a printed line
# writes nothing).
function Save-Controls($c, $file) {
    if (-not $keep -or -not "$file") { return $false }
    try {
        [void][IO.Directory]::CreateDirectory((Split-Path "$file"))
        Write-Whole "$file" (Get-ControlsText $c) -NoMark
        $true
    } catch {
        $why = $_.Exception; while ($why.InnerException) { $why = $why.InnerException }
        Say (T 'keysSaveFailed' @("$file", "$($why.Message)".Trim())); $false
    }
}
# The other forks on the list that have bindings of their own (`key`, `name`, `file`): those whose
# bindings can be taken over.
function Get-ControlsOthers($key) {
    foreach ($k in @($config.forks.Keys | Sort-Object)) {
        if ("$k" -eq "$key") { continue }
        $file = Get-ControlsFile $k
        if ($file -and (Test-Path -LiteralPath $file -PathType Leaf)) { @{ key = "$k"; name = $(if ("$($config.forks[$k].name)") { "$($config.forks[$k].name)" } else { "$k" }); file = $file } }
    }
}
# The bindings of the fork `$from` taken over by the fork chosen: its file copied (a copy, never a
# link). Where the fork chosen has bindings already, after a question.
function Copy-Controls($from) {
    $to = Get-ControlsFile $script:pick
    $other = @(Get-ControlsOthers $script:pick | Where-Object { $_.key -eq "$from" }) | Select-Object -First 1
    if (-not $to -or -not $other -or -not $keep) { return }
    $here = if ("$($config.forks[$script:pick].name)") { "$($config.forks[$script:pick].name)" } else { "$($script:pick)" }
    if ((Test-Path -LiteralPath $to -PathType Leaf) -and -not (Show-Ask (T 'askKeysFromTitle' @($other.name)) (T 'askKeysFrom' @($other.name, $here)) (T 'askKeysFromYes') (T 'askNo'))) { return }
    try { [void][IO.Directory]::CreateDirectory((Split-Path $to)); [IO.File]::Copy($other.file, $to, $true); Say (T 'keysTaken' @($other.name, $here)) }
    catch { $why = $_.Exception; while ($why.InnerException) { $why = $why.InnerException }; Say (T 'keysSaveFailed' @($to, "$($why.Message)".Trim())) }
}
# The names a program reads such a file by (Find-ControlsNames), by those it reads its folders by:
# of the program in use what Set-Runtime found; of another one looked up once, by its file, size
# and time.
function Get-ControlsNames($program) {
    if (-not "$program" -or -not (Test-Path -LiteralPath $program -PathType Leaf)) { return @() }
    if ("$program" -eq "$($script:victory)") { return @($script:controlsNames) }
    $file = New-Object IO.FileInfo "$program"; $at = "$($file.Length)|$($file.LastWriteTimeUtc.Ticks)"
    $seen = $script:controlsSeen["$program"]
    if (-not $seen -or $seen.at -ne $at) {
        $names = @()
        try { $text = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($program)); $names = @(Find-ControlsNames $text @(Get-FolderNames $program $text)); $text = $null } catch { }
        $seen = @{ at = $at; names = $names }; $script:controlsSeen["$program"] = $seen
    }
    @($seen.names)
}
# A table of a text written as key=value|key=value.
function Get-TextTable($key) {
    $table = @{}
    foreach ($pair in ((T $key) -split '\|')) { $k, $v = $pair -split '=', 2; $table[$k] = $v }
    $table
}
# A key as it is said: by its name, its sign, or Windows' name for it with its code.
function Get-KeyName([int]$vk) {
    if ($vk -le 0) { return T 'keyNone' }
    $named = Get-TextTable 'keyNames'
    $code = '{0:X2}' -f $vk
    if ($named.ContainsKey($code)) { return $named[$code] }
    if (($vk -ge 0x30 -and $vk -le 0x39) -or ($vk -ge 0x41 -and $vk -le 0x5A)) { return [string][char]$vk }
    if ($vk -ge 0x60 -and $vk -le 0x69) { return "Num $($vk - 0x60)" }
    if ($vk -ge 0x70 -and $vk -le 0x87) { return "F$($vk - 0x6F)" }
    "$([Windows.Input.KeyInterop]::KeyFromVirtualKey($vk)) ($code)"
}
# The code of a key pressed in the window (0 for what is no key of its own: what an input method
# or a dead key is busy with). Shift, Ctrl and Alt count on either side, as the defaults have them.
function Get-KeyCode([Windows.Input.Key]$key) {
    if ($key -in [Windows.Input.Key]::None, [Windows.Input.Key]::ImeProcessed, [Windows.Input.Key]::DeadCharProcessed) { return 0 }
    $vk = [Windows.Input.KeyInterop]::VirtualKeyFromKey($key)
    if ($vk -in 0xA0, 0xA1) { return 0x10 }
    if ($vk -in 0xA2, 0xA3) { return 0x11 }
    if ($vk -in 0xA4, 0xA5) { return 0x12 }
    if ($vk -lt 1 -or $vk -gt 254) { return 0 }
    $vk
}
# The part "Keyboard & mouse" of the project chosen (`$r`: its record), in `$panel`.
function Show-Controls($panel, $r) {
    $add = { param($element, $below = 6) $element.Margin = New-Edge 0 0 0 $below; [void]$panel.Children.Add($element) }
    $head = { param($key, $above = 8) $t = New-Object Windows.Controls.TextBlock; $t.Style = $window.FindResource('Head'); $t.Text = T $key; $t.Margin = New-Edge 0 $above 0 6; [void]$panel.Children.Add($t) }
    & $head 'hKeys'
    $program = if ($r -and $r.dir -and (Test-Path -LiteralPath $r.dir)) { Find-Program $r.dir } else { $null }
    if (-not $program) { $script:keyCatch = $null; & $add (New-Text (T 'keysNotHere') 12 0.8 $null -Wrap); return }
    $names = @(Get-ControlsNames $program)
    if (-not $names.Count) {
        $script:keyCatch = $null
        & $add (New-Text (T 'keysNone' @('VICTORY_CONTROLS_FILE')) 12 0.95 $null -Wrap) 6
        & $add (New-Text (T 'keysUpstream') 11.5 0.7 $null -Wrap) 4
        Add-ControlRows $panel $null
        return
    }
    $file = Get-ControlsFile $script:pick
    $c = Get-Controls $file
    & $add (New-Text (T 'keysSay' @((@($names | ForEach-Object { "$($_)_CONTROLS_FILE" }) -join ', '))) 12 0.95 $null -Wrap) 4
    & $add (New-Text $(if ($c.there) { T 'keysFile' @($file) } else { T 'keysNoFile' @($file) }) 11 0.6 $null -Wrap) 6
    if ($c.wide) { & $add (New-Text (T 'keysWide') 12 1 '#ffd166' -Wrap) 6 }
    Add-ControlRows $panel $c
    # The mouse.
    & $head 'hKeysMouse' 10
    foreach ($pair in @('mouse', 'keysMouse', $c.mouse), @('invertY', 'keysInvert', $c.invertY)) {
        $toggle = New-Object Windows.Controls.CheckBox
        $toggle.Style = $window.FindResource('Switch'); $toggle.Content = T $pair[1]; $toggle.Tag = T "$($pair[1])Tag"; $toggle.IsChecked = [bool]$pair[2]
        # (Each part of it keeps the file of the fork it was made for.)
        $toggle.Resources['name'] = $pair[0]; $toggle.Resources['file'] = $file
        $toggle.Add_Click({ param($from, $x) $null = Set-ControlValue "$($from.Resources['name'])" ([bool]$from.IsChecked) "$($from.Resources['file'])" })
        [void]$panel.Children.Add($toggle)
    }
    $fields = New-Object Windows.Controls.Grid; $fields.Margin = New-Edge 0 0 0 8
    foreach ($w in 1, 14, 1) { $col = New-Object Windows.Controls.ColumnDefinition; $col.Width = if ($w -eq 1) { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) } else { New-Object Windows.GridLength $w }; $fields.ColumnDefinitions.Add($col) }
    $at = 0
    foreach ($pair in @('sensitivity', 'keysSensitivity', $c.sensitivity), @('deadzone', 'keysDeadzone', $c.deadzone)) {
        $p = New-Object Windows.Controls.StackPanel
        [void]$p.Children.Add((New-Text (T $pair[1]) 11 0.7))
        $box = New-Object Windows.Controls.TextBox
        $box.Text = Format-ControlNumber $pair[2]; $box.Tag = $pair[0]; $box.FontSize = 12; $box.Padding = New-Edge 8 5 8 5; $box.Margin = New-Edge 0 3 0 0
        $box.Background = Get-Brush '#1a1121'; $box.Foreground = Get-Brush '#f5eef7'; $box.BorderBrush = Get-Brush '#3d2c48'; $box.ToolTip = New-Tip (T "$($pair[1])Tip")
        $box.Resources['file'] = $file
        $box.Add_LostFocus({ param($from, $x) $from.Text = Set-ControlValue ([string]$from.Tag) $from.Text "$($from.Resources['file'])" })
        $box.Add_KeyDown({ param($from, $x) if ($x.Key -eq 'Return') { $from.Text = Set-ControlValue ([string]$from.Tag) $from.Text "$($from.Resources['file'])" } })
        [void]$p.Children.Add($box)
        Add-Cell $fields $at $p; $at += 2
    }
    [void]$panel.Children.Add($fields)
    $b = New-Button (T 'keysDefaults') 'keys:defaults' (T 'keysDefaultsTip'); $b.HorizontalAlignment = 'Left'; & $add $b 4
    # (The bindings of another fork on the list that has some, taken over as a copy: one button each.)
    $others = @(Get-ControlsOthers $script:pick)
    if ($others.Count) {
        & $add (New-Text (T 'keysFrom') 11.5 0.7 $null -Wrap) 4
        $wrap = New-Object Windows.Controls.WrapPanel; $wrap.Margin = New-Edge 0 0 -6 0
        foreach ($o in $others) { [void]$wrap.Children.Add((New-Button $o.name "keys:from:$($o.key)" (T 'keysFromTip' @($o.name, $o.file)))) }
        [void]$panel.Children.Add($wrap)
    }
}
# A number as the language writes it, for a field of the part.
function Format-ControlNumber($v) { ([double]$v).ToString('0.###', $(if ($config.language -eq 'de') { [Globalization.CultureInfo]::GetCultureInfo('de-DE') } else { $inv })) }
# The rows of the functions under their headings: each with its one or two keys, to be clicked
# (`$c`: the bindings); or, without bindings, the upstream's fixed key of each, to be read.
function Add-ControlRows($panel, $c) {
    $labels = Get-TextTable 'ctlNames'; $groups = @((T 'ctlGroups') -split '\|')
    $fns = @($script:controlKeys.Keys)
    # (Which functions each key presses: a key that presses more than one is marked.)
    $uses = @{}
    if ($c) { foreach ($fn in $fns) { foreach ($k in @($c.keys[$fn])) { if ([int]$k) { $uses[[int]$k] = @(@($uses[[int]$k]) + @($fn) | Where-Object { $_ }) } } } }
    $i = -1
    for ($g = 0; $g -lt $script:controlGroups.Count; $g++) {
        $sub = New-Text $groups[$g] 11 0.6 $null -Bold; $sub.Margin = New-Edge 0 $(if ($g) { 8 } else { 2 }) 0 4; [void]$panel.Children.Add($sub)
        for ($n = 0; $n -lt $script:controlGroups[$g]; $n++) {
            $i++; $fn = $fns[$i]
            $row = New-Object Windows.Controls.Grid; $row.Margin = New-Edge 0 0 0 3
            foreach ($w in 0, 150, 6, 150) { $col = New-Object Windows.Controls.ColumnDefinition; $col.Width = if ($w) { New-Object Windows.GridLength $w } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $row.ColumnDefinitions.Add($col) }
            $label = New-Text $labels[$fn] 12 0.92; $label.ToolTip = T 'keysFunction' @($fn)
            Add-Cell $row 0 $label
            if (-not $c) { $key = New-Text (Get-KeyName ([int]$script:controlKeys[$fn][0])) 12 0.85; $key.Margin = New-Edge 9 3 0 3; Add-Cell $row 1 $key; [void]$panel.Children.Add($row); continue }
            foreach ($slot in 0, 1) {
                $vk = [int]$c.keys[$fn][$slot]
                $others = if ($vk) { @($uses[$vk] | Where-Object { $_ -ne $fn } | ForEach-Object { $labels[$_] + " ($_)" }) } else { @() }
                Add-Cell $row ($slot * 2 + 1) (New-KeyCap $fn $slot $vk ($others -join ', '))
            }
            [void]$panel.Children.Add($row)
            # (Under the key that waits: what to do, and the two ways out.)
            if ($script:keyCatch -and $script:keyCatch.fn -eq $fn) {
                $say = New-Text (T 'keysPress' @($labels[$fn], (T $(if ($script:keyCatch.slot) { 'keysSecond' } else { 'keysFirst' })))) 11.5 1 '#ffb27a' -Wrap; $say.Margin = New-Edge 0 2 0 4
                [void]$panel.Children.Add($say)
                $ways = New-Object Windows.Controls.WrapPanel; $ways.Margin = New-Edge 0 0 -6 4
                foreach ($pair in @('keysClear', 'keys:clear'), @('keysCancel', 'keys:cancel')) { [void]$ways.Children.Add((New-Button (T $pair[0]) $pair[1])) }
                [void]$panel.Children.Add($ways)
            }
        }
    }
}
# One key of a function, to be clicked: the one that waits stands out and has the keyboard's focus.
function New-KeyCap($fn, $slot, [int]$vk, $others) {
    $on = $script:keyCatch -and $script:keyCatch.fn -eq $fn -and $script:keyCatch.slot -eq $slot
    $b = New-Object Windows.Controls.Border
    $b.CornerRadius = New-Object Windows.CornerRadius 7; $b.Padding = New-Edge 8 4 8 5; $b.BorderThickness = New-Object Windows.Thickness 1; $b.Cursor = 'Hand'; $b.Tag = "$fn|$slot"
    $b.Background = if ($on) { $window.FindResource('Glow') } else { Get-Brush '#281a35' }
    $b.BorderBrush = Get-Brush $(if ($on) { '#ffb27a' } elseif ($others) { '#ffd166' } else { '#3d2c48' })
    $t = New-Text $(if ($on) { T 'keysWaiting' } else { Get-KeyName $vk }) 12 $(if ($vk -or $on) { 1 } else { 0.5 }) $(if ($others -and -not $on) { '#ffd166' }); $t.HorizontalAlignment = 'Center'
    $b.Child = $t
    $b.ToolTip = New-Tip ((T 'keysCapTip' @('{0:X2}' -f $vk)) + $(if ($others) { ' ' + (T 'keysTwice' @($others)) } else { '' }))
    $b.Add_MouseLeftButtonUp({ param($from, $x) $fn, $slot = "$($from.Tag)" -split '\|'; Start-KeyCatch $fn ([int]$slot) })
    if ($on) { $b.Focusable = $true; $b.FocusVisualStyle = $null; $b.Add_Loaded({ param($from, $x) [void]$from.Focus() }) }
    $b
}
# A key of a function clicked: it waits for the key to be pressed.
function Start-KeyCatch($fn, [int]$slot) {
    if (@($script:controlKeys.Keys) -cnotcontains $fn -or $slot -notin 0, 1) { return }
    # (With the file of the fork it is for: what is pressed goes there, whatever is chosen meanwhile.)
    $script:keyCatch = @{ fn = $fn; slot = $slot; file = (Get-ControlsFile $script:pick) }
    Show-Fork
}
# A key of a function set (and written to the fork's file $file), and nothing waits any more.
function Set-ControlKey($fn, [int]$slot, [int]$vk, $file) {
    $script:keyCatch = $null
    if (@($script:controlKeys.Keys) -ccontains $fn -and $slot -in 0, 1) {
        $c = Get-Controls $file
        $keys = @([int]$c.keys[$fn][0], [int]$c.keys[$fn][1]); $keys[$slot] = $vk; $c.keys[$fn] = $keys
        $null = Save-Controls $c $file
    }
    Show-Fork
}
# A setting of the mouse changed: the switches (with $true or $false), the two numbers (as typed:
# with a comma or a point; held within what the program takes), in the fork's file $file. What the
# field is to show then.
function Set-ControlValue($name, $value, $file) {
    $c = Get-Controls $file
    switch ($name) {
        'mouse' { if ($c.mouse -ne [bool]$value) { $c.mouse = [bool]$value; $null = Save-Controls $c $file } }
        'invertY' { if ($c.invertY -ne [bool]$value) { $c.invertY = [bool]$value; $null = Save-Controls $c $file } }
        { $_ -in 'sensitivity', 'deadzone' } {
            $v = Read-ControlNumber ("$value".Trim().Replace(',', '.')) $(if ($name -eq 'deadzone') { 0 } else { 0.05 }) $(if ($name -eq 'deadzone') { 0.9 } else { 20 })
            if ($null -ne $v -and $v -ne [double]$c[$name]) { $c[$name] = $v; $null = Save-Controls $c $file }
            return Format-ControlNumber $(if ($null -ne $v) { $v } else { $c[$name] })
        }
    }
}
# What a key pressed in the window does while a key waits: it is taken. (Only then; the key goes
# no further.)
function Receive-KeyCatch($x) {
    $catch = $script:keyCatch
    if (-not $catch) { return }
    if ($script:tab -ne 'forks' -or $script:forkTab -ne 'keys') { $script:keyCatch = $null; return }
    $vk = Get-KeyCode $(if ($x.Key -eq [Windows.Input.Key]::System) { $x.SystemKey } else { $x.Key })
    if (-not $vk) { return }
    $x.Handled = $true
    Set-ControlKey $catch.fn $catch.slot $vk $catch.file
}
# Where a click went, while a key waits: on one of the part's two buttons, into the part, or
# outside it.
function Get-ClickPlace($d) {
    while ($d) {
        if ($d -is [Windows.FrameworkElement] -and "$($d.Tag)" -like 'keys:*') { return 'button' }
        if ([object]::ReferenceEquals($d, $ui.FDetail)) { return 'part' }
        # (Up the tree that is drawn; where that ends, up the one the elements were put into.)
        $up = if ($d -is [Windows.Media.Visual] -or $d -is [Windows.Media.Media3D.Visual3D]) { [Windows.Media.VisualTreeHelper]::GetParent($d) } else { $null }
        if (-not $up) { $up = [Windows.LogicalTreeHelper]::GetParent($d) }
        $d = $up
    }
    'outside'
}
# A button of the mouse pressed while a key waits: inside the part it is taken (and the click goes
# no further); outside it nothing is taken, and the click does what it does.
function Receive-MouseCatch($x) {
    $catch = $script:keyCatch
    if (-not $catch) { return }
    if ($script:tab -ne 'forks' -or $script:forkTab -ne 'keys') { $script:keyCatch = $null; return }
    $where = Get-ClickPlace $x.OriginalSource
    if ($where -eq 'button') { return }
    if ($where -eq 'outside') { $script:keyCatch = $null; Show-Fork; return }
    $vk = switch ("$($x.ChangedButton)") { 'Left' { 1 } 'Right' { 2 } 'Middle' { 4 } 'XButton1' { 5 } 'XButton2' { 6 } default { 0 } }
    if (-not $vk) { return }
    $x.Handled = $true; $script:keySwallow = $true
    Set-ControlKey $catch.fn $catch.slot $vk $catch.file
}
# The part's buttons: no key for the one that waits, nothing taken, all of the fork chosen back to
# the defaults (after a question; lines the launcher does not know stay), and the bindings of another
# fork taken over (from:<its key>).
function Invoke-Keys($what) {
    switch ($what) {
        'clear' { if ($script:keyCatch) { Set-ControlKey $script:keyCatch.fn $script:keyCatch.slot 0 $script:keyCatch.file } }
        'cancel' { $script:keyCatch = $null; Show-Fork }
        'defaults' {
            $script:keyCatch = $null
            if (-not (Show-Ask (T 'askKeysTitle') (T 'askKeys') (T 'askKeysYes') (T 'askNo'))) { Show-Fork; return }
            $file = Get-ControlsFile $script:pick
            $c = Get-Controls $file; $d = New-Controls; $d.other = @($c.other)
            $null = Save-Controls $d $file
            Show-Fork
        }
        { "$_" -like 'from:*' } { $script:keyCatch = $null; Copy-Controls $what.Substring(5); Show-Fork }
    }
}
$window.Add_PreviewKeyDown({ param($from, $x) Receive-KeyCatch $x })
$window.Add_PreviewMouseDown({ param($from, $x) Receive-MouseCatch $x })
# (The button of the mouse that was taken is let go of without its click.)
$window.Add_PreviewMouseUp({ param($from, $x) if ($script:keySwallow) { $script:keySwallow = $false; $x.Handled = $true } })

# ---- The tab ----
function Set-ForkTexts {
    Show-UpdateAskRow
    foreach ($n in 'HForks', 'FLinkHint', 'HTools', 'HInstall') { $ui[$n].Text = T ($n.Substring(0, 1).ToLowerInvariant() + $n.Substring(1)) }
    foreach ($n in 'FReload', 'FCheck', 'FAdd', 'FAddFolder', 'FTools') { $ui[$n].Content = T ($n.Substring(0, 1).ToLowerInvariant() + $n.Substring(1)) }
    $g = New-ForkGrid; $i = 0
    foreach ($k in 'colProject', 'colState', 'colTheirs', 'colMine', 'colTime') { Add-Cell $g $i (New-Text (T $k) 10.5 0.6 $null -Bold); $i++ }
    $ui.FHead.Child = $g
    $ui.FDir.ToolTip = T 'pickInstall'
    if ($script:catalogFile -and (Test-Path -LiteralPath $script:catalogFile) -and $script:catalog.Count) { try { Read-Catalog ([IO.File]::ReadAllText($script:catalogFile)) } catch { } }
    Show-Source; Show-Tools; Show-Forks; Show-Fork
}
# The tab is shown: the list kept is read, a new one asked for if the last is a quarter of an
# hour old, the tools looked for.
function Open-Forks {
    if (-not $script:catalog.Count -and (Test-Path -LiteralPath $script:catalogFile)) { try { Read-Catalog ([IO.File]::ReadAllText($script:catalogFile)) } catch { $script:catalogError = $_.Exception.Message } }
    if (((Get-Date) - $script:fetched).TotalMinutes -ge 15) { Start-Fetch }
    if (-not $script:tools) { Find-Tools }
    $ui.FDir.Text = Get-InstallDir
    if (-not $script:pick -and $script:forkKey) { $script:pick = $script:forkKey }
    Show-Source; Show-Tools; Show-Forks; Show-Fork
}
$script:texts.de.fpsOnly = '{0:n1}'; $script:texts.en.fpsOnly = '{0:n1}'

$ui.FReload.Add_Click({ $script:fetched = [datetime]::MinValue; Start-Fetch })
# ("Check for updates" looks for the launcher's own as well, whether or not it does so at its start: launcher-update.ps1.)
$ui.FCheck.Add_Click({ Start-SelfCheck -Asked; Find-Updates })
$ui.FTools.Add_Click({ Install-Tools })
# (Settings → Game start: whether a start asks where a newer version of the fork is known.)
$ui.AskUpdate = $window.FindName('AskUpdate')
if ($ui.AskUpdate) { $ui.AskUpdate.Add_Click({ param($from, $e) $config.forkUpdateAsk = [bool]$from.IsChecked; Save-Config }); Show-UpdateAskRow }
$ui.FLink.Add_TextChanged({ $ui.FLinkHint.Visibility = $(if ($ui.FLink.Text) { 'Collapsed' } else { 'Visible' }) })
# A project of one's own by its Git link: https only, or owner/name on GitHub. It is put on the
# list (or found there) and shown.
function Add-Link($link) {
    $link = "$link".Trim().TrimEnd('/')
    $repo = ''; $url = ''
    if ($link -match '^(?:https://github\.com/)?([A-Za-z0-9_.-]+)/([A-Za-z0-9_.-]+?)(?:\.git)?$' -and -not $link.Contains('..')) { $repo = "$($matches[1])/$($matches[2])"; $url = "https://github.com/$repo.git" }
    elseif ($link -match '^https://[A-Za-z0-9.-]+(:\d+)?/[A-Za-z0-9_./~-]+$' -and -not $link.Contains('..')) { $url = $link }
    else { Say (T 'badLink'); return $false }
    $key = if ($repo) { $repo.ToLowerInvariant() } else { ($url -replace '^https://', '' -replace '\.git$', '').ToLowerInvariant() }
    if (-not (Get-Entry $key)) { $config.forks[$key] = New-Fork @{ name = ($key -split '/')[-1]; repo = $repo; url = $url; pinned = $true } }
    $script:pick = $key; Save-Config; Show-Forks; Show-Fork
    $true
}
$ui.FAdd.Add_Click({ if (Add-Link $ui.FLink.Text) { $ui.FLink.Text = '' } })
$ui.FAddFolder.Add_Click({
    $d = New-Object System.Windows.Forms.FolderBrowserDialog
    $d.Description = T 'pickFolder'; $d.ShowNewFolderButton = $false
    if ($d.ShowDialog() -ne 'OK') { return }
    $program = Find-Program $d.SelectedPath
    # (A checkout not built yet is taken too, where its source says what it builds: launcher-detect.ps1.)
    $facts = if (-not $program -and (Get-Command Get-SrcFacts -ErrorAction SilentlyContinue)) { Get-SrcFacts $d.SelectedPath } else { $null }
    if (-not $program -and -not ($facts -and $facts.kind -in 'rust', 'tool', 'cmake', 'python')) { Say (T 'noProgramIn' @($d.SelectedPath)); return }
    $root = if ($program) { Get-RuntimeRoot $program } else { "$($d.SelectedPath)".TrimEnd('\') }
    $known = $false; foreach ($key in @($config.forks.Keys)) { if ("$($config.forks[$key].dir)".TrimEnd('\') -eq $root) { $known = $true; $script:pick = $key } }
    if (-not $known) { $script:pick = 'local:' + $root.ToLowerInvariant(); $config.forks[$script:pick] = New-Fork @{ name = (Split-Path $root -Leaf); dir = $root; local = $true } }
    Save-Config; Show-Forks; Show-Fork
})
$ui.FDirPick.Add_Click({
    $d = New-Object System.Windows.Forms.FolderBrowserDialog
    $d.Description = T 'pickInstall'; $d.ShowNewFolderButton = $true
    if ($d.ShowDialog() -eq 'OK') { $ui.FDir.Text = $d.SelectedPath; $config.installDir = $d.SelectedPath; Save-Config }
})
$ui.FDir.Add_LostFocus({ $typed = $ui.FDir.Text.Trim().TrimEnd('\'); $config.installDir = $(if ($typed -eq (Join-Path $state 'forks')) { '' } else { $typed }); $ui.FDir.Text = Get-InstallDir; Save-Config })
