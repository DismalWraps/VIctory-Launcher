# The launcher's second tab: forks of the runtime side by side. Read into launcher.ps1 (it uses
# that file's window, texts, steps and lines; it is not run by itself).
#
# What is shown of a project chosen has three parts (the chips at its top): the overview (how
# far PortWatch says it is: the steps it has reached, its marks, what works and what does not),
# what can be done with it here (download, build, use, its state, what it ran at), and its own
# settings.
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
# (Get-BuildNeeds). What comes of the build need not be a victory.exe (Find-Program). It then
# is a fork like a folder of one's own: "Use" makes it the one the first tab prepares and starts. Git, Rust and
# the C++ build tools are looked for where their installers put them; what is missing is
# installed with winget when the owner asks (Windows asks for permission for each).
# What a fork ran at here is kept with it (launcher.ps1, Step-Session): shown in the list and,
# by the settings chosen, with the fork.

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
            hTools = 'WERKZEUGE ZUM BAUEN'; toolMsvc = 'C++-Buildtools'; fTools = 'Fehlende installieren'
            fToolsTip = 'Installiert, was fehlt, mit winget, dem Paketmanager von Windows (Windows fragt jeweils um Erlaubnis): {0}.'
            noWinget = 'winget fehlt auf diesem Rechner: bitte Git, Rust (rustup) und die „Build Tools für Visual Studio“ (Arbeitslast C++) von Hand installieren.'
            hInstall = 'INSTALLATIONSORDNER'; pickInstall = 'Der Ordner, in den Projekte heruntergeladen und in dem sie gebaut werden (mehrere GB je Projekt)'
            pickFolder = 'Der Ordner eines Forks (mit target\…\victory.exe darin, oder der Ordner mit victory.exe)'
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
            stepRelease = 'Fertige Version laden: {0}'; releaseDone = '{0}: Version {1} liegt in {2}.'; releaseBad = 'Die geladene Datei hat nicht die Prüfsumme, die GitHub für sie nennt: sie wurde nicht übernommen.'; releaseNone = 'In der geladenen Datei wurde kein Programm gefunden.'
            dRelease = 'Fertige Version {0} des Projekts (nicht hier gebaut).'; dSize = 'Belegt: {0}'; dSizeCache = 'Shader-Cache: {0}'; dSizing = 'Belegter Platz wird gezählt …'; dGb = '{0:n1} GB'; dMb = '{0:n0} MB'
            dBranch = 'Zweig {0}'; dStars = '★ {0:n0}'; dPushed = 'zuletzt geändert {0}'; dVerified = '✓ von PortWatch geprüft'; dSelf = 'Angaben des Projekts selbst'; dGpu = 'gemacht für {0}'
            dTheirs = 'PortWatch nennt {0} fps'; scores = 'lädt|startet|Menü|Welt|spielbar|Story|Bild|Stabilität'
            hMine = 'BEI DIR GEMESSEN'; mineNone = 'Noch keine Sitzung über diesen Launcher. Gemessen wird, sobald du diesen Fork hier startest.'
            mineAll = 'Ø {0:n1} fps aus {1:n0} Messwerten · zuletzt {2:n1} fps · Spielzeit {3} · zuletzt gespielt {4}'
            mineRun = 'Ø {0:n1} fps · {1}'; mineReset = 'Messwerte zurücksetzen'; mineNote = 'Jede Bildrate, die die Laufzeit meldet, zählt – auch Menüs, Videos und Ladebildschirme. Aufgeteilt nach den Einstellungen, mit denen gestartet wurde:'
            hState = 'STAND'; dAt = 'Ordner: {0}'; dCommit = 'Stand {0} · gebaut {1}'; dNotHere = 'Nicht heruntergeladen.'; dNoProgram = 'Heruntergeladen, aber noch nicht gebaut.'; dNewer = 'Neuere Fassung vorhanden ({0}).'; dProgram = 'Programm: {0}'
            hSettings = 'EINSTELLUNGEN DIESES FORKS'; sBranch = 'Zweig (leer: der des Projekts)'; sBuild = 'Build-Befehle (leer: automatisch; mehrere mit ; trennen)'; sBuildAuto = 'automatisch: {0}'
            sArgs = 'Weitere Argumente für seinen Start'; sArgsHas = 'Sein Start kennt außerdem: {0}'; sArgsNone = ''
            sSwitches = 'Zusätzliche Schalter (NAME=Wert; …)'
            bDownload = '⬇  Herunterladen'; bUpdateOnly = '⟳  Aktualisieren'
            bDownloadTip = 'Dieses Projekt liefert eine Datei getrennt von seinem Quelltext: es wird heruntergeladen, aber erst gebaut, wenn sein eigenes Skript sie bereitgestellt hat.'
            bInstall = '⬇  Herunterladen und bauen'; bUpdate = '⟳  Aktualisieren und bauen'; bBuild = 'Neu bauen'; bUse = 'Verwenden'; bPlay = '▶  Starten'
            bFolder = 'Ordner öffnen'; bWeb = 'Projektseite'; bFork = 'Auf GitHub forken'; bRemove = 'Aus der Liste nehmen'; bUninstall = 'Deinstallieren'; bPin = '☆ Merken'; bPinned = '★ Gemerkt'
            bUpdateTip = 'Holt den neuesten Stand und baut ihn. Die Kopie des Launchers wird auf diesen Stand gesetzt: eigene Änderungen darin gehen verloren (für eigene Arbeit: „Eigener Ordner“).'
            askInstallTitle = '„{0}“ herunterladen und bauen?'
            askInstall = 'Das Projekt wird von{2}{1}{2}heruntergeladen und auf diesem Rechner gebaut. Dabei und beim Starten läuft Programmcode dieses Projekts hier, mit deinen Rechten.{2}{2}Nur fortfahren, wenn du dem Projekt vertraust.'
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
        }
        en = @{
            hForks = 'FORKS AND PROJECTS'; fReload = 'Reload the list'; fCheck = 'Check for updates'
            fLinkHint = 'Git link (https://…) or owner/name on GitHub'; fAdd = '+ Add'; fAddFolder = '+ Folder of my own…'
            colProject = 'PROJECT'; colState = 'STATE'; colTheirs = 'PORTWATCH'; colMine = 'AVG FPS HERE'; colTime = 'PLAYED'
            stInstalled = '● installed'; stLocal = '● own folder'; stAvailable = '○ available'; stUpdate = '● update'; stNotBuilt = '● not built'; stUsed = '▶ in use'
            fSourceLive = 'List: PortWatch (portwatch-vi.xyz), as of {0}. The projects are their authors'' work; what is said of them is their own or PortWatch''s.'
            fSourceCached = 'List: PortWatch, kept from {0} (cannot be reached now: {1}).'
            fSourceNone = 'PortWatch''s list is not loaded ({0}). Mostly something then stands between this PC and portwatch-vi.xyz: a proxy, a security program or a filter in the network. Folders of your own and Git links work all the same.'; fSourceLoading = 'Loading PortWatch''s list …'; fNever = 'never fetched'
            hTools = 'TOOLS TO BUILD WITH'; toolMsvc = 'C++ build tools'; fTools = 'Install what is missing'
            fToolsTip = 'Installs what is missing with winget, Windows'' package manager (Windows asks for permission for each): {0}.'
            noWinget = 'There is no winget on this computer: please install Git, Rust (rustup) and the "Build Tools for Visual Studio" (C++ workload) by hand.'
            hInstall = 'INSTALL FOLDER'; pickInstall = 'The folder projects are downloaded into and built in (several GB a project)'
            pickFolder = 'The folder of a fork (with target\…\victory.exe in it, or the folder with victory.exe)'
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
            stepRelease = 'Get the ready-made version: {0}'; releaseDone = '{0}: version {1} is in {2}.'; releaseBad = 'The downloaded file does not have the checksum GitHub names for it: it was not taken.'; releaseNone = 'No program was found in the downloaded file.'
            dRelease = 'The project''s ready-made version {0} (not built here).'; dSize = 'Takes up: {0}'; dSizeCache = 'shader cache: {0}'; dSizing = 'Counting the room it takes …'; dGb = '{0:n1} GB'; dMb = '{0:n0} MB'
            dBranch = 'branch {0}'; dStars = '★ {0:n0}'; dPushed = 'last changed {0}'; dVerified = '✓ verified by PortWatch'; dSelf = 'the project''s own account'; dGpu = 'made for {0}'
            dTheirs = 'PortWatch says {0} fps'; scores = 'loads|boots|menu|world|playable|story|picture|stability'
            hMine = 'MEASURED ON YOUR PC'; mineNone = 'No session through this launcher yet. It is measured as soon as you start this fork here.'
            mineAll = '{0:n1} fps on average of {1:n0} readings · last {2:n1} fps · played {3} · last played {4}'
            mineRun = '{0:n1} fps avg · {1}'; mineReset = 'Reset the readings'; mineNote = 'Every frame rate the runtime says counts, menus, videos and loading screens too. By the settings it was started with:'
            hState = 'STATE'; dAt = 'Folder: {0}'; dCommit = 'at {0} · built {1}'; dNotHere = 'Not downloaded.'; dNoProgram = 'Downloaded, not built yet.'; dNewer = 'A newer version is there ({0}).'; dProgram = 'Program: {0}'
            hSettings = 'THIS FORK''S SETTINGS'; sBranch = 'Branch (empty: the project''s)'; sBuild = 'Build commands (empty: automatic; several with ; between)'; sBuildAuto = 'automatic: {0}'
            sArgs = 'More arguments for its start'; sArgsHas = 'Its start also has: {0}'; sArgsNone = ''
            sSwitches = 'More switches (NAME=value; …)'
            bDownload = '⬇  Download'; bUpdateOnly = '⟳  Update'
            bDownloadTip = 'This project supplies a file apart from its source: it is downloaded, but built only once its own script has made that file ready.'
            bInstall = '⬇  Download and build'; bUpdate = '⟳  Update and build'; bBuild = 'Build again'; bUse = 'Use'; bPlay = '▶  Start'
            bFolder = 'Open folder'; bWeb = 'Project page'; bFork = 'Fork on GitHub'; bRemove = 'Take off the list'; bUninstall = 'Uninstall'; bPin = '☆ Pin'; bPinned = '★ Pinned'
            bUpdateTip = 'Fetches the newest version and builds it. The launcher''s copy is set to that version: changes of your own in it are lost (for work of your own: "Folder of my own").'
            askInstallTitle = 'Download and build "{0}"?'
            askInstall = 'The project is downloaded from{2}{1}{2}and built on this computer. While that happens and when it is started, this project''s code runs here, with your rights.{2}{2}Go on only if you trust the project.'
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
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}

$script:catalogUrl = 'https://portwatch-vi.xyz/data/tracker.json'
$script:catalogFile = Join-Path $state 'portwatch.json'
$script:catalog = @(); $script:catalogAt = ''; $script:catalogError = ''; $script:fetch = $null; $script:fetched = [datetime]::MinValue
$script:pick = ''; $script:tools = $null; $script:forkParts = @{}; $script:forkTab = 'overview'
# (Looks that run beside the window: the latest release of a project, and the room a folder takes.)
$script:releaseAsk = $null; $script:sizeAsk = $null; $script:sizes = @{}

# ---- Small pieces of the window, made here ----
function New-Text($text, $size = 12, $opacity = 1.0, $colour = $null, [switch]$Bold, [switch]$Wrap) {
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = "$text"; $t.FontSize = $size; $t.Opacity = $opacity; $t.VerticalAlignment = 'Center'
    if ($colour) { $t.Foreground = Get-Brush $colour }
    if ($Bold) { $t.FontWeight = [Windows.FontWeights]::SemiBold }
    if ($Wrap) { $t.TextWrapping = 'Wrap' } else { $t.TextTrimming = 'CharacterEllipsis' }
    $t
}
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
    $box.Background = Get-Brush '#1a1030'; $box.Foreground = Get-Brush '#f2eaff'; $box.BorderBrush = Get-Brush '#4a2f7a'
    $box.Add_LostFocus({ param($from, $e) Set-ForkField ([string]$from.Tag) $from.Text })
    [void]$p.Children.Add($box)
    $script:forkParts[$name] = $box
    $p
}

# ---- The list: PortWatch's, and what the owner has ----
function Read-Catalog($text) {
    $data = $text | ConvertFrom-Json
    $list = @()
    foreach ($e in @($data.efforts)) {
        $repo = "$($e.repo)"
        if ($repo -notmatch '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$' -or $repo.StartsWith('-') -or $repo.Contains('..')) { continue }
        if ($e.nuked -or ($e.stats -and ($e.stats.missing -or $e.stats.archived))) { continue }
        # (What it says of how far a project is lies under a field named after the title: the one
        # with a frame rate in it.)
        $scores = $null
        foreach ($p in $e.PSObject.Properties) { if ($p.Name -ne 'stats' -and $p.Value -is [Management.Automation.PSCustomObject] -and $null -ne $p.Value.fps) { $scores = $p.Value; break } }
        $branch = "$($e.branch)"; if ($branch -notmatch '^[A-Za-z0-9_][A-Za-z0-9_./-]*$' -or $branch.Contains('..')) { $branch = '' }
        $number = { param($v) if ($v -is [ValueType] -and $v -isnot [bool]) { [double]$v } else { $null } }
        $list += @{ key = $repo.ToLowerInvariant(); name = "$($e.name)"; repo = $repo; url = "https://github.com/$repo.git"; branch = $branch
            gpu = @($e.gpu | Where-Object { $_ } | ForEach-Object { "$_" }); approach = "$($e.approach)"; summary = "$($e.summary)"
            highlights = @($e.highlights | Where-Object { $_ } | ForEach-Object { "$_" }); blockers = @($e.blockers | Where-Object { $_ } | ForEach-Object { "$_" })
            verified = ("$($e.verification)" -eq 'portwatch'); scores = $scores; fps = $(if ($scores) { & $number $scores.fps }); render = $(if ($scores) { & $number $scores.render })
            stars = $(if ($e.stats) { $e.stats.stars }); pushed = $(if ($e.stats) { "$($e.stats.pushedAt)" } else { '' })
            basedOn = @($e.basedOn | Where-Object { $_ } | ForEach-Object { "$_" }); assessed = "$($e.assessedAt)"
            forks = $(if ($e.stats) { $e.stats.forks }); issues = $(if ($e.stats) { $e.stats.openIssues }); commits = $(if ($e.stats) { $e.stats.commits7d }) }
    }
    $script:catalog = $list
    $script:catalogAt = try { ([datetime]$data.updated).ToLocalTime().ToString((T 'date')) } catch { "$($data.updated)" }
}
function Start-Fetch {
    # (Not for a picture or a printed line: those show what is kept.)
    if ($script:fetch -or -not $keep -or $Shot) { return }
    $script:fetched = Get-Date
    $script:fetch = Start-Web $script:catalogUrl
    Show-Source
}
# (Each look of the window's timer.)
function Step-Forks {
    Step-Release; Step-Size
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
    $ui.FSource.Text = if ($script:fetch) { T 'fSourceLoading' }
        elseif ($script:catalog.Count -and $script:catalogError) { T 'fSourceCached' @($script:catalogAt, $script:catalogError) }
        elseif ($script:catalog.Count) { T 'fSourceLive' @($script:catalogAt) }
        else { T 'fSourceNone' @($(if ($script:catalogError) { $script:catalogError } else { T 'fNever' })) }
}
# Every entry: PortWatch's with what is known of them here, then the owner's own. First what is
# here (pinned, downloaded, a folder), then the others by what PortWatch says of them.
function Get-Entries {
    $seen = @{}; $mine = @(); $others = @()
    foreach ($c in $script:catalog) {
        $e = @{}; foreach ($k in $c.Keys) { $e[$k] = $c[$k] }
        $e.rec = $config.forks[$c.key]; $seen[$c.key] = $true
        if ($e.rec -and ($e.rec.dir -or $e.rec.pinned)) { $mine += $e } else { $others += $e }
    }
    foreach ($key in @($config.forks.Keys)) {
        if ($seen[$key]) { continue }
        $r = $config.forks[$key]
        $mine += @{ key = $key; name = "$($r.name)"; repo = "$($r.repo)"; url = "$($r.url)"; branch = "$($r.branch)"; gpu = @(); approach = ''; summary = ''; highlights = @(); blockers = @()
            verified = $false; scores = $null; fps = $null; render = $null; stars = $null; pushed = ''; rec = $r; own = $true }
    }
    $rank = { param($e) $(if ($e.key -eq $script:forkKey) { 0 } elseif ($e.rec.pinned) { 1 } else { 2 }) }
    $score = { param($e) [double]$e.render * 10 + [double]$e.fps + $(if ($e.verified) { 5 } else { 0 }) }
    @($mine | Sort-Object @{ Expression = { & $rank $_ } }, @{ Expression = { $_.name } }) + @($others | Sort-Object @{ Expression = { & $score $_ }; Descending = $true }, @{ Expression = { $_.name } })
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
$stateColour = @{ Available = '#9d8ac7'; Used = '#ff8ac0'; NotBuilt = '#ffb27a'; Prep = '#ffd166'; Update = '#ffd166'; Local = '#7ef0b0'; Installed = '#7ef0b0' }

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
        $sub = @($(if ($e.repo) { $e.repo } elseif ($e.rec) { $e.rec.dir })) + @($(if ($e.gpu.Count) { $e.gpu -join ', ' })) + @($e.approach) | Where-Object { $_ }
        # (What it can do about upscaling and frames in between stands before where it is from.)
        $second = New-Object Windows.Controls.DockPanel; $second.Margin = New-Edge 0 1 8 0
        foreach ($mark in $has.marks) { $m = New-Mark $mark $has.sure; $m.Margin = New-Edge 0 0 6 0; [Windows.Controls.DockPanel]::SetDock($m, 'Left'); [void]$second.Children.Add($m) }
        [void]$second.Children.Add((New-Text ($sub -join '  ·  ') 11 0.62))
        [void]$names.Children.Add($second)
        Add-Cell $g 0 $names
        $st = Get-State $e
        Add-Cell $g 1 (New-Text (T "st$st") 12 1 $stateColour[$st])
        Add-Cell $g 2 (New-Text $(if ($null -ne $e.fps) { "$(Format-Decimal $e.fps) fps$(if ($e.verified) { ' ✓' })" } else { '–' }) 12 0.85)
        $r = $e.rec
        Add-Cell $g 3 (New-Text $(if ($r -and [int]$r.samples) { (T 'fpsOnly' @([double]$r.mean)) } else { '–' }) 13 1 $(if ($r -and [int]$r.samples) { '#ffb27a' }) -Bold)
        Add-Cell $g 4 (New-Text $(if ($r -and [int]$r.seconds) { Format-Time $r.seconds } else { '–' }) 12 0.85)
        $row.Child = $g
        [void]$ui.FList.Children.Add($row)
    }
    Show-Picked
}
function Show-Picked {
    foreach ($row in $ui.FList.Children) {
        $on = [string]$row.Tag -eq $script:pick
        $row.Background = Get-Brush $(if ($on) { '#3a2466' } else { '#1e1338' }); $row.BorderBrush = Get-Brush $(if ($on) { '#ff5ea8' } else { '#352256' })
    }
}
function Select-Fork($key) { $script:pick = $key; Show-Picked; Show-Fork }

# ---- One project: what it is, what it ran at here, its settings, what can be done ----
function Show-Fork {
    if ($script:tab -ne 'forks') { return }
    $panel = $ui.FDetail; $panel.Children.Clear(); $script:forkParts = @{}
    $e = if ($script:pick) { Get-Entry $script:pick } else { $null }
    if (-not $e) { [void]$panel.Children.Add((New-Text (T 'dNone') 12.5 0.7)); return }
    $r = $e.rec
    $add = { param($element, $below = 6) $element.Margin = New-Edge 0 0 0 $below; [void]$panel.Children.Add($element) }
    $head = { param($key) $t = New-Object Windows.Controls.TextBlock; $t.Style = $window.FindResource('Head'); $t.Text = T $key; $t.Margin = New-Edge 0 8 0 6; [void]$panel.Children.Add($t) }
    & $add (New-Text $e.name 19 1 $null -Bold) 2
    $facts = @($(if ($e.repo) { $e.repo })) + @($(if ($e.branch -or ($r -and $r.branch)) { T 'dBranch' @($(if ($r -and $r.branch) { $r.branch } else { $e.branch })) }))
    if ($null -ne $e.stars) { $facts += T 'dStars' @([int]$e.stars) }
    if ($e.pushed) { $facts += T 'dPushed' @($(try { ([datetime]$e.pushed).ToLocalTime().ToString((T 'date')) } catch { $e.pushed })) }
    & $add (New-Text (($facts | Where-Object { $_ }) -join '  ·  ') 11.5 0.7 $null -Wrap)
    # Its three parts.
    $tabs = New-Object Windows.Controls.WrapPanel; $tabs.Margin = New-Edge 0 2 0 8
    foreach ($name in 'overview', 'general', 'settings') {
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
    $sayOverview = {
        # How far PortWatch says it is.
        if ($e.own -or -not $e.scores) { & $add (New-Text (T 'ovNone') 12 0.7 $null -Wrap) 8; & $sayMarks; return }
        $badges = @($(if ($e.verified) { T 'dVerified' } else { T 'dSelf' })) + @($(if ($e.gpu.Count) { T 'dGpu' @($e.gpu -join ', ') })) + @($e.approach) | Where-Object { $_ }
        & $add (New-Text ($badges -join '  ·  ') 11.5 1 '#ff8ac0' -Wrap)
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
            $box.Background = Get-Brush $(if ($done) { '#173d2c' } elseif ($part) { '#3d3317' } else { '#1e1338' })
            $box.BorderBrush = Get-Brush $(if ($done) { '#3f9f74' } elseif ($part) { '#a8893a' } else { '#352256' })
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
            $back = New-Object Windows.Controls.Border; $back.CornerRadius = New-Object Windows.CornerRadius 4; $back.Background = Get-Brush '#2a1b4a'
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
            & $add (New-Text (T 'mineNote') 11 0.6 $null -Wrap) 4
            foreach ($k in @($r.runs.Keys | Sort-Object { -[double]$r.runs[$_].mean })) {
                $run = $r.runs[$k]
                if (-not [int]$run.samples) { continue }
                $label = try { Get-SummaryOf $run.set } catch { $k }
                & $add (New-Text ("$(T 'mineRun' @([double]$run.mean, (Format-Time $run.seconds)))   $label") 11.5 0.9 $null -Wrap) 3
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
            if ($program -and (Split-Path $program -Leaf) -ne 'victory.exe') { & $add (New-Text (T 'dOther') 11.5 1 '#8aecff' -Wrap) 3 }
            $needs = @(Get-BuildNeeds $r)
            if ($needs.Count) { & $add (New-Text "$(T 'dNeeds' @($needs -join ', '))$(if (@(Get-Helpers $r).Count) { ' ' + (T 'dNeedsHelp') })" 12 1 '#ffd166' -Wrap) 3 }
            if ($r.release) { & $add (New-Text (T 'dRelease' @($r.release)) 11.5 1 '#8aecff' -Wrap) 3 }
            if ($r.commit) { & $add (New-Text (T 'dCommit' @($r.commit, $r.built)) 11.5 0.8) 3 }
            $room = Get-ForkSize $e $r
            & $add (New-Text $room 11.5 0.8 $null -Wrap) 3
            if ($r.newer) { & $add (New-Text (T 'dNewer' @($r.newer)) 12 1 '#ffd166') 3 }
        }
    }
    $saySettings = {
        # Its own settings.
        & $head 'hSettings'
        if (-not ($r -and $r.local)) { & $add (New-Field (T 'sBranch') $(if ($r) { $r.branch } else { $e.branch }) 'branch') 0 }
        $auto = if ($r -and $r.dir -and (Test-Path -LiteralPath $r.dir)) { @(Get-BuildRecipe $r -Automatic) -join '  ;  ' } else { '' }
        & $add (New-Field $(if ($auto) { "$(T 'sBuild')  ·  $(T 'sBuildAuto' @($auto))" } else { T 'sBuild' }) $(if ($r) { $r.build }) 'build') 0
        & $add (New-Field (T 'sArgs') $(if ($r) { $r.args }) 'args') 0
        if ($e.key -eq $script:forkKey) { & $add (New-Text $(if ($script:starterNotes.Count) { T 'sArgsHas' @($script:starterNotes -join '   ') } elseif ($script:starter -eq 'direct') { T 'sArgsNone' } else { '' }) 11 0.6 $null -Wrap) 6 }
        # (What its start takes as plain switches: one click each.)
        if ($e.key -eq $script:forkKey -and $script:starterFlags.Count) {
            $flags = New-Object Windows.Controls.WrapPanel; $flags.Margin = New-Edge 0 0 -6 6
            $have = @("$($r.args)" -split '\s+' | Where-Object { $_ })
            foreach ($flag in $script:starterFlags) { [void]$flags.Children.Add((New-Button $(if ($have -contains $flag) { "✓ $flag" } else { $flag }) "flag:$flag" (T 'flagTip'))) }
            [void]$panel.Children.Add($flags)
        }
        # (What its start takes as one of several values: a row of them each.)
        if ($e.key -eq $script:forkKey -and $script:starterChoices.Count) {
            $tokens = @("$($r.args)" -split '\s+' | Where-Object { $_ })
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
            $b = New-Button (T 'bRelease' @($asset.tag)) 'release' (T 'bReleaseTip' @($asset.name, ($asset.size / 1MB))); $script:forkParts['b:release'] = $b; [void]$buttons.Children.Add($b)
        }
    }
        if ($st -ne 'Available') {
            if (-not $r.release) { & $put 'bBuild' 'build' }
            if (Find-Program $r.dir) { & $put 'bUse' 'use'; & $put 'bPlay' 'play' }
            & $put 'bFolder' 'folder'
        }
        if ($e.repo) { & $put 'bWeb' 'web'; & $put 'bFork' 'fork' }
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
    switch ($script:forkTab) {
        'general' { & $sayButtons; & $sayHelpers; & $sayState; & $sayMine }
        'settings' { & $saySettings }
        default { & $sayOverview }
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
    $found = @(Get-ChildItem -LiteralPath $ws -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.cmd', '.ps1' -and ($_.Name -match $named -or $_.BaseName -match '^(setup|install|init|bootstrap)$') } | Sort-Object Name | ForEach-Object { $_.Name })
    if (Test-Path -LiteralPath (Join-Path $ws 'scripts')) { $found += @(Get-ChildItem -LiteralPath (Join-Path $ws 'scripts') -Filter '*.ps1' -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match $named } | Sort-Object Name | ForEach-Object { "scripts\$($_.Name)" }) }
    @($found | Select-Object -First 10)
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
            foreach ($hit in @(Get-ChildItem -Path $folders -Recurse -Filter '*.rs' -File -ErrorAction SilentlyContinue | Select-String -Pattern 'include_(?:bytes|str)!\(\s*"([^"]+)"\s*\)' -AllMatches -ErrorAction SilentlyContinue)) {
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
# While a step runs (or the title), nothing that would start another or take a fork away.
function Show-ForkButtons {
    $busy = $ui.Stop.IsEnabled
    $runs = (Test-Running)
    foreach ($tag in 'install', 'download', 'release', 'build', 'uninstall', 'use') { $b = $script:forkParts["b:$tag"]; if ($b) { $b.IsEnabled = -not $busy -and -not ($runs -and $script:pick -eq $script:forkKey) } }
    # (A checkout that lacks a file its source takes in is not built: only once the file is there.)
    $e = if ($script:pick) { Get-Entry $script:pick } else { $null }
    $b = $script:forkParts['b:build']
    if ($b -and $e -and $e.rec -and @(Get-BuildNeeds $e.rec).Count) { $b.IsEnabled = $false; $b.ToolTip = T 'needsTip' }
    $b = $script:forkParts['b:play']; if ($b) { $b.IsEnabled = -not $busy -and -not $runs }
    $b = $script:forkParts['b:remove']; if ($b) { $b.IsEnabled = $script:pick -ne $script:forkKey; if (-not $b.IsEnabled) { $b.ToolTip = T 'inUse' } }
    $b = $script:forkParts['b:uninstall']; if ($b -and $script:pick -eq $script:forkKey -and $runs) { $b.IsEnabled = $false }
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
    $script:tools = @{ git = $git; cargo = $cargo; msvc = $msvc; winget = $winget; python = $python }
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
function Install-Tools {
    Find-Tools
    if (-not $script:tools.winget) { Say (T 'noWinget'); return }
    $steps = @(Get-ToolSteps)
    for ($i = 0; $i -lt $steps.Count; $i++) {
        $step = @{ kind = 'tool'; title = T 'stepWinget' @($steps[$i][0]); exe = $script:tools.winget; args = $steps[$i][1]; dir = $state }
        if ($i -eq $steps.Count - 1) { $step.then = { Find-Tools; Show-Tools; Say (T 'toolsAgain') } }
        $script:queue.Enqueue($step)
    }
}

# ---- Download, build, update ----
function Get-InstallDir { if ($config.installDir) { $config.installDir } else { Join-Path $state 'forks' } }
# The folder of a checkout its Cargo.toml is in (its own, or one folder down).
function Get-Workspace($dir) {
    if (-not $dir -or -not (Test-Path -LiteralPath $dir)) { return $dir }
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
    $package = 'apps\victory', 'crates\victory', 'victory' | Where-Object { Test-Path -LiteralPath (Join-Path $ws "$_\Cargo.toml") } | Select-Object -First 1
    $profile = ''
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
        $a += '-p', 'victory'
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
    if ($typed -and -not $Automatic) {
        return @($typed -split '\s*;\s*' | Where-Object { $_ } | ForEach-Object { if ($_ -match '^(cargo|python3?|py|powershell|pwsh)\s|^\.?[\\/]?[A-Za-z0-9_.\\/-]+\.(ps1|cmd|py)(\s|$)') { $_ } else { "cargo $_" } })
    }
    if (-not $r.dir -or -not (Test-Path -LiteralPath $r.dir)) { return @() }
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
            if (@($recipe | Where-Object { $_ -match '^(python3?|py)\s' }).Count -and -not $script:tools.python) {
                $script:needPython = $true; Show-Tools
                & $stop (T 'toolsMissing' @('Python')); return
            }
            Say (T 'planSaid' @($recipe -join '   →   '))
            $ws = Get-Workspace $r.dir
            for ($i = 0; $i -lt $recipe.Count; $i++) {
                $tokens = @(Split-Command $recipe[$i]); $tool = $tokens[0]; $rest = @($tokens | Select-Object -Skip 1)
                $exe = $tool
                if ($tool -eq 'cargo') { $exe = $script:tools.cargo }
                elseif ($tool -match '^(python3?|py)$') { $exe = $script:tools.python }
                elseif ($tool -match '\.ps1$') { $exe = 'powershell.exe'; $rest = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $ws $tool)) + $rest }
                elseif ($tool -match '\.cmd$') { $exe = $env:ComSpec; $rest = @('/c', (Join-Path $ws $tool)) + $rest }
                elseif ($tool -match '\.py$') { $exe = $script:tools.python; $rest = @((Join-Path $ws $tool)) + $rest }
                $step = @{ kind = 'tool'; title = "$(T 'stepBuild' @($s.name))$(if ($recipe.Count -gt 1) { "  ·  $($recipe[$i])" })"; exe = $exe; args = $rest; dir = $ws; rec = $r; key = $s.key; name = $s.name
                    # (A build that fails may want something the fork makes ready with a script of its own.)
                    fail = { param($s) $helpers = @(Get-Helpers $s.rec); if ($helpers.Count) { Say (T 'buildHint' @($helpers -join ', ')) }; Show-Fork } }
                if ($i -eq $recipe.Count - 1) {
                    $step.then = {
                        param($s)
                        $r = $s.rec
                        $commit = Get-Commit $r.dir
                        $r.commit = $(if ($commit) { $commit.Substring(0, [math]::Min(7, $commit.Length)) } else { '' }); $r.built = (Get-Date).ToString((T 'date')); $r.newer = ''
                        $program = Find-Program $r.dir
                        Say $(if (-not $program) { T 'builtNot' @($s.name) } elseif ((Split-Path $program -Leaf) -ne 'victory.exe') { T 'builtOther' @($s.name, $program) } else { T 'builtSaid' @($s.name, $program) })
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
    Find-Tools; Show-Tools
    $need = @(Get-Missing)
    if ($BuildOnly) { $need = @($need | Where-Object { $_ -ne 'Git' }) }
    # (To fetch the source only Git is needed.)
    if ($DownloadOnly) { $need = @($need | Where-Object { $_ -eq 'Git' }) }
    if ($need.Count) { Say (T 'toolsMissing' @($need -join ', ')); return }
    $r = Get-Record $e
    if (-not $r.local -and -not $BuildOnly) {
        if (-not $r.url -or $r.url -notmatch '^https://[A-Za-z0-9.-]+(:\d+)?/[A-Za-z0-9_./~-]+$') { Say (T 'badLink'); return }
        # (A ready-made version had before: the source goes beside it, and is what is used from now on.)
        if ($r.release -and $r.sourceDir -and (Test-Path -LiteralPath (Join-Path $r.sourceDir '.git'))) { $r.dir = $r.sourceDir }
        $there = $r.dir -and (Test-Path -LiteralPath (Join-Path $r.dir '.git'))
        if ($r.release -and -not $there) { $r.dir = '' }
        if (-not $there) {
            if (-not (Show-Ask (T 'askInstallTitle' @($e.name)) (T 'askInstall' @($e.name, $r.url, "`n")) (T 'askInstallYes') (T 'askNo'))) { return }
            $r.dir = Join-Path (Get-InstallDir) ($e.key -replace '[^A-Za-z0-9_.-]+', '-')
            if ((Test-Path -LiteralPath $r.dir) -and @(Get-ChildItem -LiteralPath $r.dir -Force | Select-Object -First 1).Count) { Say (T 'folderThere' @($r.dir)); $r.dir = ''; return }
            New-Item -ItemType Directory -Force (Get-InstallDir) | Out-Null
            $a = @('clone', '--depth', '1', '--progress'); if ($r.branch) { $a += '--branch', $r.branch }; $a += '--', $r.url, $r.dir
            $script:queue.Enqueue(@{ kind = 'tool'; title = T 'stepClone' @($e.name); exe = $script:tools.git; args = $a; dir = (Get-InstallDir) })
        } else {
            $script:queue.Enqueue(@{ kind = 'tool'; title = T 'stepFetch' @($e.name); exe = $script:tools.git; args = @('fetch', '--depth', '1', '--progress', 'origin', $(if ($r.branch) { $r.branch } else { 'HEAD' })); dir = $r.dir })
            $script:queue.Enqueue(@{ kind = 'tool'; title = T 'stepReset' @($e.name); exe = $script:tools.git; args = @('reset', '--hard', 'FETCH_HEAD'); dir = $r.dir })
        }
    }
    $r.release = ''
    if ($DownloadOnly) {
        # (Nothing is built: once it is here, the lists say so.)
        $script:queue.Enqueue(@{ kind = 'plan'; title = $e.name; make = { param($s) Show-Forks; Show-Fork } })
    } else { Add-Build $e $r }
    Save-Config
}

# ---- A program the project publishes ready-made ----
# What a project's latest release on GitHub has that can be run here: an .exe, or a .zip for
# Windows. Asked of GitHub when the project is looked at (at most every six hours for each), and
# kept with it.
function Read-Release($json) {
    try { $release = ConvertFrom-Json $json } catch { return @{ at = (Get-Date).ToString('o') } }
    $found = @{ at = (Get-Date).ToString('o'); tag = "$($release.tag_name)" }
    if ($found.tag -notmatch '^[A-Za-z0-9][A-Za-z0-9._+-]*$') { return @{ at = $found.at } }
    $assets = @($release.assets | Where-Object { "$($_.browser_download_url)" -match '^https://github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/releases/download/[^\s"<>]+$' -and "$($_.name)" -match '^[A-Za-z0-9][A-Za-z0-9 ._+()-]*\.(exe|zip)$' })
    # (A program before an archive; an archive that names Windows before one that does not; never an installer.)
    $pick = @($assets | Where-Object { $_.name -match '\.exe$' -and $_.name -notmatch '(?i)setup|install' } | Select-Object -First 1)
    if (-not $pick.Count) { $pick = @($assets | Where-Object { $_.name -match '\.zip$' -and $_.name -match '(?i)win|x64|x86_64' -and $_.name -notmatch '(?i)linux|mac|darwin|arm|symbols|pdb|source' } | Select-Object -First 1) }
    if (-not $pick.Count) { $zips = @($assets | Where-Object { $_.name -match '\.zip$' -and $_.name -notmatch '(?i)linux|mac|darwin|arm|symbols|pdb|source' }); if ($zips.Count -eq 1) { $pick = $zips } }
    if ($pick.Count) {
        $found.name = "$($pick[0].name)"; $found.url = "$($pick[0].browser_download_url)"; $found.size = [double]$pick[0].size
        $found.digest = $(if ("$($pick[0].digest)" -match '^sha256:([0-9a-fA-F]{64})$') { $matches[1].ToLowerInvariant() } else { '' })
    }
    $found
}
# What is known of a project's latest release (see Read-Release); asks for it where that is old.
function Get-ReleaseAsset($e, $r) {
    if (-not $e.repo -or $e.repo -notmatch '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$' -or ($r -and $r.local)) { return $null }
    $seen = if ($r) { ConvertTo-Table $r.releaseSeen } else { ConvertTo-Table $script:releaseOf[$e.key] }
    $old = $true
    if ($seen.at) { try { $old = ((Get-Date) - [datetime]$seen.at).TotalHours -ge 6 } catch { } }
    if ($old -and -not $script:releaseAsk -and $keep -and -not $Shot) {
        $script:releaseAsk = @{ key = $e.key; web = Start-Web "https://api.github.com/repos/$($e.repo)/releases/latest" }
    }
    if ($seen.url) { $seen } else { $null }
}
$script:releaseOf = @{}
# (Each look of the window's timer.)
function Step-Release {
    $a = $script:releaseAsk
    if (-not $a -or -not (Step-Web $a.web)) { return }
    $script:releaseAsk = $null
    # (No release at all is an answer too: not asked again for six hours.)
    $found = if ($null -ne $a.web.text) { Read-Release $a.web.text } else { @{ at = (Get-Date).ToString('o') } }
    $r = $config.forks[$a.key]
    if ($r) {
        $r.releaseSeen = $found
        # (A ready-made version that is here and is no longer the latest.)
        if ($r.release -and $found.tag -and $found.url -and $r.release -ne $found.tag) { $r.newer = $found.tag }
        Save-Config
    } else { $script:releaseOf[$a.key] = $found }
    if ($script:pick -eq $a.key -and $found.url) { Show-Fork }
}
# The ready-made version is fetched (after a question), checked and put into a folder of its own.
function Install-Release($e) {
    $r = Get-Record $e
    $asset = Get-ReleaseAsset $e $r
    if (-not $asset) { return }
    if (-not (Show-Ask (T 'askReleaseTitle' @($e.name)) (T 'askRelease' @($e.name, $asset.name, ($asset.size / 1MB), $asset.url, "`n")) (T 'askReleaseYes') (T 'askNo'))) { return }
    $curl = Get-Curl
    $folder = Join-Path (Get-InstallDir) (($e.key -replace '[^A-Za-z0-9_.-]+', '-') + '-release')
    New-Item -ItemType Directory -Force (Get-InstallDir) | Out-Null
    $file = Join-Path (Get-InstallDir) ('release-' + [guid]::NewGuid().ToString('n') + $(if ($asset.name -match '\.zip$') { '.zip' } else { '.exe' }))
    $done = {
        param($s)
        $r = $s.rec; $asset = $s.asset
        try {
            if ($asset.digest -and (Get-FileHash -LiteralPath $s.file -Algorithm SHA256).Hash.ToLowerInvariant() -ne $asset.digest) { Say (T 'releaseBad'); return }
            $new = "$($s.folder).new"
            Remove-Item -LiteralPath $new -Recurse -Force -ErrorAction SilentlyContinue
            New-Item -ItemType Directory -Force $new | Out-Null
            if ($s.file -match '\.zip$') { Expand-Archive -LiteralPath $s.file -DestinationPath $new -Force } else { Copy-Item -LiteralPath $s.file -Destination (Join-Path $new $asset.name) }
            if (-not (Find-Program $new)) { Say (T 'releaseNone'); Remove-Item -LiteralPath $new -Recurse -Force -ErrorAction SilentlyContinue; return }
            # (What was there of an earlier version goes; what the runtime keeps lies elsewhere.)
            if (Test-Path -LiteralPath $s.folder) { Remove-Item -LiteralPath $s.folder -Recurse -Force -ErrorAction Stop }
            Rename-Item -LiteralPath $new -NewName (Split-Path $s.folder -Leaf) -ErrorAction Stop
            if ($r.dir -and $r.dir -ne $s.folder -and (Test-Path -LiteralPath (Join-Path $r.dir '.git'))) { $r.sourceDir = $r.dir }
            $r.dir = $s.folder; $r.release = $asset.tag; $r.commit = ''; $r.newer = ''; $r.built = (Get-Date).ToString('yyyy-MM-dd HH:mm', $inv); $r.translated = ''; $r.warmed = ''
            Save-Config
            Say (T 'releaseDone' @($s.name, $asset.tag, $s.folder))
            if ($s.key -eq $script:forkKey) { Use-Runtime }
        } catch { Say "! $($_.Exception.Message)" } finally { Remove-Item -LiteralPath $s.file -ErrorAction SilentlyContinue; Show-Forks; Show-Fork }
    }
    $step = @{ kind = 'tool'; title = T 'stepRelease' @($e.name); dir = (Get-InstallDir); rec = $r; asset = $asset; file = $file; folder = $folder; name = $e.name; key = $e.key; then = $done
        fail = { param($s) Remove-Item -LiteralPath $s.file -ErrorAction SilentlyContinue } }
    if ($curl) { $step.exe = $curl; $step.args = @('--silent', '--show-error', '--fail', '--location', '--max-time', '1800', '--user-agent', 'VIctory-Launcher', '--output', $file, $asset.url) }
    else {
        # (No curl on this Windows: fetched here, with the window waiting.)
        try { [IO.File]::WriteAllBytes($file, (Get-WebBytes $asset.url)) } catch { Say "! $($_.Exception.Message)"; return }
        $step.exe = $env:ComSpec; $step.args = @('/c', 'rem')
    }
    $script:queue.Enqueue($step)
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
    Find-Tools
    if (-not $script:tools.git) { Say (T 'toolsMissing' @('Git')); return }
    foreach ($e in Get-Entries) {
        $r = $e.rec
        if (-not $r -or $r.local -or -not $r.url -or -not $r.dir -or -not (Test-Path -LiteralPath (Join-Path $r.dir '.git'))) { continue }
        $script:queue.Enqueue(@{ kind = 'tool'; title = T 'stepLs' @($e.name); exe = $script:tools.git; args = @('ls-remote', '--', $r.url, $(if ($r.branch) { $r.branch } else { 'HEAD' })); dir = $r.dir; rec = $r; name = $e.name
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
# A button of the project shown.
# What is passed to a project's start with one of its choices set to a value: `-Name value` put
# in place of what was there for that name, or taken out where it was that value already.
function Set-ArgChoice($passed, $name, $value) {
    $tokens = @("$passed" -split '\s+' | Where-Object { $_ }); $kept = @(); $was = ''
    for ($i = 0; $i -lt $tokens.Count; $i++) {
        if ($tokens[$i] -eq "-$name") { if ($i + 1 -lt $tokens.Count -and $tokens[$i + 1] -notlike '-*') { $was = $tokens[$i + 1]; $i++ }; continue }
        $kept += $tokens[$i]
    }
    if ($was -ne $value) { $kept += "-$name", $value }
    $kept -join ' '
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
        $have = @("$($r.args)" -split '\s+' | Where-Object { $_ })
        $r.args = $(if ($have -contains $flag) { @($have | Where-Object { $_ -ne $flag }) } else { $have + $flag }) -join ' '
        Save-Config; Update-Form; Show-Fork
        return
    }
    if ($what -like 'helper:*') {
        # (Only one of the scripts found there, in a window of its own that stays open.)
        $file = $what.Substring(7)
        if (@(Get-Helpers $e.rec) -notcontains $file) { return }
        $ws = Get-Workspace $e.rec.dir; $full = Join-Path $ws $file
        if ($file -like '*.cmd') { Start-Process $env:ComSpec -ArgumentList '/k', "`"$full`"" -WorkingDirectory $ws }
        else { Start-Process powershell -ArgumentList '-NoExit', '-ExecutionPolicy', 'Bypass', '-File', "`"$full`"" -WorkingDirectory $ws }
        return
    }
    switch ($what) {
        'install' { Install-Fork $e }
        'download' { Install-Fork $e -DownloadOnly }
        'release' { Install-Release $e }
        'build' { Install-Fork $e -BuildOnly }
        'use' { if (Use-Fork $e) { Show-Fork } }
        'play' { if (Use-Fork $e) { Show-Fork; Start-Title } }
        'folder' { if ($e.rec -and $e.rec.dir -and (Test-Path -LiteralPath $e.rec.dir)) { Start-Process explorer.exe -ArgumentList "`"$($e.rec.dir)`"" } }
        'web' { if ($e.repo -match '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$') { Start-Process "https://github.com/$($e.repo)" } }
        'fork' { if ($e.repo -match '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$') { Start-Process "https://github.com/$($e.repo)/fork" } }
        'pin' { $r = Get-Record $e; $r.pinned = -not $r.pinned; Save-Config; Show-Forks; Show-Fork }
        'reset' { $r = $e.rec; if ($r) { $r.samples = 0; $r.mean = 0.0; $r.last = 0.0; $r.runs = @{}; Save-Config; Show-Forks; Show-Fork } }
        'remove' { if ($e.key -ne $script:forkKey) { $config.forks.Remove($e.key); $script:pick = ''; Save-Config; Show-Forks; Show-Fork } }
        'uninstall' {
            $r = $e.rec
            # (Only a folder the launcher downloaded: a Git clone under the name it gave it.)
            $named = $e.key -replace '[^A-Za-z0-9_.-]+', '-'
            $source = $r -and $r.dir -and (Test-Path -LiteralPath (Join-Path $r.dir '.git')) -and (Split-Path $r.dir -Leaf) -eq $named
            $ready = $r -and $r.dir -and $r.release -and (Split-Path $r.dir -Leaf) -eq "$named-release"
            if (-not $r -or $r.local -or -not ($source -or $ready)) { return }
            if (-not (Show-Ask (T 'askUninstallTitle' @($e.name)) (T 'askUninstall' @($r.dir, $e.name, "`n")) (T 'askUninstallYes') (T 'askNo'))) { return }
            $gone = $r.dir
            if ($e.key -eq $script:forkKey) { $ui.Runtime.Text = ''; Use-Runtime }
            $script:queue.Enqueue(@{ kind = 'tool'; title = T 'stepDelete' @($e.name); exe = $env:ComSpec; args = @('/c', 'rmdir', '/s', '/q', $gone); dir = $state; rec = $r
                then = { param($s) $r = $s.rec; $r.dir = ''; $r.commit = ''; $r.built = ''; $r.newer = ''; $r.translated = ''; $r.warmed = ''; $r.release = ''; Save-Config; Show-Forks; Show-Fork } })
        }
    }
}

# ---- The tab ----
function Set-ForkTexts {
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
$ui.FCheck.Add_Click({ Find-Updates })
$ui.FTools.Add_Click({ Install-Tools })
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
    if (-not $program) { Say (T 'noProgramIn' @($d.SelectedPath)); return }
    $root = if ($program -match '^(.+)\\target\\[^\\]+\\victory\.exe$') { $matches[1] } else { Split-Path $program }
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
