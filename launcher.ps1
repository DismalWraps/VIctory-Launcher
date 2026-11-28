# VIctory Launcher: a window to prepare and start a title with a VIctory runtime, whichever fork
# of it (Windows PowerShell 5.1 and WPF, which every Windows has).
#   VIctory-Launcher.exe     made by build.ps1 beside this file (scripts\build-launcher.ps1 in a
#                            fork): a program of 20 KB that runs this file in itself, with a symbol
#                            of its own and no console
#   launcher.cmd             that program if it is there, else this file in Windows PowerShell
#
# The runtime is a fork's folder chosen in the window: a checkout with target\...\victory.exe, or a
# folder with victory.exe. If this file lies in such a folder (or in its scripts\), that one is
# taken. What the launcher can do with it is looked up, not assumed:
#   - the preparation's steps are the runtime's commands `shaders` and `warm`, if it has them
#     (`victory --help` says); the bar reads how far they are from what they print;
#   - the title is started through scripts\play-nvidia.ps1 if the fork has it (the fork this was
#     made in), else through scripts\play.ps1 with the parameters that script has, else by
#     `victory run <exe> --execute` with the settings as variables. A switch a fork does not know
#     does nothing there; the line that will be run is shown.
# The game's files are checked here (every file read and hashed, SHA-256) against a list of
# checksums beside this file (checksums\*.txt: `<sha256> <bytes> <path>` a line), or, where no
# list fits the copy, against what the first check wrote down in the launcher's own folder.
# Nothing is ever written into the game's folder, and nothing is repaired.
#
# The second tab ("Forks", launcher-forks.ps1 beside this file) holds several forks side by side:
# the public list of projects (PortWatch, fetched when the tab is opened) and folders or Git links
# of one's own; each can be downloaded into a folder chosen there, built (Git, Rust and the C++
# build tools are looked for, and installed with winget when asked), used and started. What a
# fork ran at here is kept with it: the frame rates the runtime says while the title runs, as an
# average by fork and by the settings chosen, and the time played.
# A project need not be a VIctory fork with a victory.exe. What it is, is read from the project:
# how it is built from its README (the cargo build it names, and build scripts of its own beside
# it), which program that makes (what its Cargo.toml runs), and how that program is started and
# with which options (what its own --help says). So a runtime with a program and a command of its
# own is built, used and started as it wants to be.
# What the window offers is what the fork chosen has: its program is searched for the names of the
# switches (VICTORY_OUTPUT, VICTORY_DLSS, ...), and a choice whose switch is not in it is not
# shown. So DLSS and frame generation appear with a fork that has them, and the sizes of the
# picture only with one that takes them.
# Someone new is led through it: the tab "First steps" (launcher-guide.ps1) lists what there is
# to do in order (the game, the tools to build with, a fork, the PC check, the preparation, the
# start), each with whether it is done and a button to where it is done; the launcher opens on
# it as long as the game or a fork is missing.
# The third tab ("PC check", launcher-pc.ps1) reads what the computer has, measures the processor
# for a second, and says which profile it is likely to manage, from what was measured with the
# fork this was made in; "Apply" sets it.
# Frames in between and upscaling can also come from outside the runtime, with any fork: the PC
# check says what the card's driver has (NVIDIA's Smooth Motion, AMD's Fluid Motion Frames) and
# where it is turned on, and finds Lossless Scaling if it is installed; a switch there has the
# launcher open it before the game.
# The saves have a tab of their own (launcher-saves.ps1): the fork's own and those the launcher
# keeps, to choose, make, copy, rename and delete (a deleted one is moved aside, not destroyed),
# and to take over one a runtime already has. What was done is kept and shown (tab "History",
# launcher-history.ps1): sessions with their time and frame rate, builds, checks, changes.
# The save a start uses is chosen too: the fork's own (nothing passed), or one kept by the
# launcher under %LOCALAPPDATA%\VIctory-Launcher\saves (VICTORY_DATA_DIR), a new one among them.
# How much of the computer the preparation and a build may take is chosen (full, gentle, in the
# background): the launcher starts these programs, so it gives them fewer processors and a lower
# priority itself, whichever fork they are of; what they start in turn inherits both.
# What is prepared and verified is said in one place (PREPARATION): folded, only what still has to
# be done or looked at, or one line that all is ready; "Details" shows every line.
# A runtime left running (its window closed, its program still there) keeps the start locked: the
# launcher says so under the start button and ends it there when asked to.
# The PC check runs when its button is pressed, on a thread of its own with a bar that says how
# far it is; what it found is kept and shown again without checking anew.
# Which graphics card the runtime uses is chosen on the PC check's tab where the computer has
# more than one, for a fork whose program has a switch for it.
# The launcher updates itself when asked to (launcher-update.ps1): when the window opens it looks
# whether its project on GitHub has another state than the files here (the latest release for a
# release's package, the newest state for the code), shows a button if so, and fetches that state
# after a question.
#
# Nothing but the box of lines scrolls: on a desktop too small for the window, all of it is drawn
# smaller.
# The window has no frame of Windows': its corners, its two buttons at the top right and the bar
# that says how far a step is are drawn here; it is moved by its upper part. The backdrop (a city
# by the sea at sunset) is drawn from shapes and gradients; there is no artwork, logo or picture
# of anyone's in it. Who wants a picture of their own behind it picks one in the window: it is
# copied to %LOCALAPPDATA%\VIctory-Launcher\launcher-background.jpg (or .png) and shown instead.
# What it remembers is in %LOCALAPPDATA%\VIctory-Launcher\launcher.json. Its texts are German or
# English ("Deutsch" / "English" at the top right; at first what Windows shows its own texts in):
# every text is in the table $texts below, by a key. Nothing in it is one computer's.
#
# -Prepare: does "Prepare everything" at once and closes when it is done.
# -Verify: does "Verify game files" at once and closes when it is done.
# -Start: starts the title at once with what was chosen last, and closes when that session is over
#   (its frame rates and its time are kept as of any other).
# -Install <owner/name or https link>: puts that project on the list and does the Forks tab's
#   "Download and build" at once (it asks as the button does), and closes when that is done.
# -MakeList <file> [-ListTitle <text>]: writes the list of checksums of the game chosen (for
#   whoever makes a list to go with the launcher) and closes.
# -SelfUpdate check: says whether the launcher's project on GitHub has another state than the files
#   here; -SelfUpdate apply: fetches it (without asking), and closes.
# For whoever changes it (with -Shot or -PrintStart no window is shown, nothing is started and
# launcher.json is not written):
#   -Shot -ShotOut <png>   the window laid out and rendered to a picture (-ShotSize 1280x700: as on a
#                          desktop with that much room)
#   -PrintStart            the line "Start game" would run, and the summary, printed
#   -Run 'FCheck,fork:build'   clicks buttons by name once the window is there (fork:<what>: a button of the
#                          project shown: build, install, use, pin ...), as the mouse would; what they ask,
#                          they ask; the window closes when the steps they began are done
#   -PrintBuild <folder>   what the launcher reads of a checkout there: how it is built, what it lacks,
#                          its own scripts, its program (nothing is built)
#   -PcSpeed <number>      the PC check's measure of the processor given, not taken (for pictures)
#   -ConfigFile <json>     another file than launcher.json (with it, -Shot does write it back)
#   -Poke 'PSmall,Rt,output=1920x1080'   clicks pills and switches by name and choices by key=value first
#                          (language=en or language=de sets the language; progress=0.42 shows the bar;
#                          lines=60 writes so many lines as a step would; runtime=<folder> sets the fork;
#                          ask=install with -Shot renders the question's card and not the window;
#                          self=3 shows the button of the launcher's own update, ask=self its question;
#                          part=general (after pick=) shows that part of the project chosen on the Forks tab,
#                          load=gentle sets the load of the preparation, card=<name> the graphics card,
#                          ready=open shows every line under PREPARATION (ready=folded: what needs doing),
#                          cards=<name> (after tab=pc) shows one more card than there is;
#                          saves=new, saves=copy, saves=rename:<name>, saves=delete, saves=use:<name> do that to
#                          the launcher's saves (with -ConfigFile they are the folder saves\ beside that file,
#                          and the history is history.json there);
#                          tab=forks or tab=pc shows that tab, pick=<key> one of the forks, save=<name> a save;
#                          dlss=quality and frameGen=2 are choices like the others)
param([switch]$Shot, [string]$ShotOut = '', [switch]$Prepare, [switch]$Verify, [string]$MakeList = '', [string]$ListTitle = '', [string]$PcSpeed = '', [string]$Install = '', [switch]$Start, [string]$Run = '', [string]$PrintBuild = '', [switch]$PrintStart, [string]$ConfigFile = '', [string]$Poke = '', [string]$SelfUpdate = '', [string]$ShotSize = '')
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms

# The launcher's own version: said in the window's last line and written into the program by
# build.ps1. Raised with every release (the release's tag is this with a v before it).
$launcherVersion = '1.3.0'

# What the launcher keeps is its own, whichever fork it starts.
$state = Join-Path $env:LOCALAPPDATA 'VIctory-Launcher'
New-Item -ItemType Directory -Force $state | Out-Null
# (It kept it beside one fork's state at first: taken over from there once.)
$earlier = Join-Path $env:LOCALAPPDATA 'VIctory-7900XTX'
if (-not $ConfigFile -and -not (Test-Path (Join-Path $state 'launcher.json')) -and (Test-Path (Join-Path $earlier 'launcher.json'))) {
    foreach ($f in 'launcher.json', 'launcher-background.jpg', 'launcher-background.png') {
        if (Test-Path (Join-Path $earlier $f)) { Copy-Item (Join-Path $earlier $f) $state -Force }
    }
}
$savedFile = if ($ConfigFile) { $ConfigFile } else { Join-Path $state 'launcher.json' }
$ownPictures = (Join-Path $state 'launcher-background.jpg'), (Join-Path $state 'launcher-background.png')
$inv = [Globalization.CultureInfo]::InvariantCulture
# (A picture or a printed line is not a session: what is saved stays as it is.)
$keep = -not ($PrintStart -or $PrintBuild -or $SelfUpdate -or ($Shot -and -not $ConfigFile))

# What is chosen. The picture's values are the runtime's own spellings ('' = not passed at all).
$config = @{
    exe = ''; runtime = ''
    profile = 'x4k'; rayTracing = $true; panel = $true; log = $false; safe = $false
    output = ''; renderScale = ''; upscaler = ''; frameInterval = ''; windowMax = 'screen'; dlss = ''; frameGen = ''
    ambient = '0.8'; ambientAir = '1.5'
    language = ''; installDir = ''; save = ''; forks = @{}; pcSeen = $false; pcFacts = $null; readyOpen = $false; lossless = $false; load = 'full'; adapter = ''
    verified = ''; verifiedState = ''; verifiedDir = ''; verifiedFiles = 0; verifiedBytes = 0; verifiedBad = ''; verifiedList = ''
}
$modes = '3840x2160', '2560x1440', '1920x1080', '1664x936', '1280x720'   # the title's own list
function Test-Number($text, $least, $most) {
    $v = 0.0
    [double]::TryParse("$text", [Globalization.NumberStyles]::Float, $inv, [ref]$v) -and $v -ge $least -and $v -le $most
}
function Test-Same($a, $b) {
    if ("$a" -eq "$b") { return $true }
    $x = 0.0; $y = 0.0
    [double]::TryParse("$a", [Globalization.NumberStyles]::Float, $inv, [ref]$x) -and [double]::TryParse("$b", [Globalization.NumberStyles]::Float, $inv, [ref]$y) -and $x -eq $y
}
if (Test-Path $savedFile) {
    try {
        $saved = Get-Content $savedFile -Raw | ConvertFrom-Json
        foreach ($p in $saved.PSObject.Properties) { $config[$p.Name] = $p.Value }
        # (A file from before the picture's settings: "smaller" was play-nvidia.ps1 -Smaller.)
        if ($config.profile -eq 'small' -and -not ($saved.PSObject.Properties.Name -contains 'output')) { $config.output = '2560x1440'; $config.renderScale = '0.75' }
    } catch { }
}
foreach ($k in 'output', 'renderScale', 'upscaler', 'frameInterval', 'windowMax', 'ambient', 'ambientAir', 'profile') { $config[$k] = "$($config[$k])".Trim() }
if ($config.profile -notin 'x4k', 'small', 'custom', 's') { $config.profile = 'x4k' }
if ($config.output -notin $modes) { $config.output = '' }
if (-not (Test-Number $config.renderScale 0.5 1)) { $config.renderScale = '' }
if ($config.upscaler -notin '6', '7') { $config.upscaler = '' }
$config.dlss = "$($config.dlss)"; $config.frameGen = "$($config.frameGen)"
if ($config.dlss -notin 'dlaa', 'quality', 'balanced', 'performance') { $config.dlss = '' }
if ($config.frameGen -notin '2', '3', '4') { $config.frameGen = '' }
if (-not (Test-Number $config.frameInterval 0 1000)) { $config.frameInterval = '' }
if ($config.windowMax -ne 'screen' -and $config.windowMax -notmatch '^[1-9]\d*x[1-9]\d*$') { $config.windowMax = 'screen' }
if (-not (Test-Number $config.ambient 0 100)) { $config.ambient = '0.8' }
if (-not (Test-Number $config.ambientAir 0 100)) { $config.ambientAir = '1.5' }
if ("$($config.load)" -notin 'full', 'gentle', 'background') { $config.load = 'full' }
$config.adapter = "$($config.adapter)"
if ("$($config.language)" -notin 'de', 'en') { $config.language = if ([Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName -eq 'de') { 'de' } else { 'en' } }
# What is known of each fork, by a key (`owner/name` of a repository, `local:<folder>` of a folder
# of one's own): where it is, what was built and prepared of it, and what it ran at here (all
# readings, and `runs`: the same by the settings chosen).
function ConvertTo-Table($o) {
    $t = @{}
    if ($o -is [Collections.IDictionary]) { foreach ($k in @($o.Keys)) { $t["$k"] = $o[$k] } }
    elseif ($null -ne $o) { foreach ($p in $o.PSObject.Properties) { $t[$p.Name] = $p.Value } }
    $t
}
function New-Fork($from = @{}) {
    $f = @{ name = ''; repo = ''; url = ''; branch = ''; dir = ''; local = $false; pinned = $false; commit = ''; built = ''; newer = ''; build = ''; switches = ''; args = ''; has = ''; hasAt = ''; needs = $false
        translated = ''; warmed = ''; prepared = ''; release = ''; releaseSeen = $null; sourceDir = ''; shaderCount = 0; driverCache = ''; samples = 0; mean = 0.0; last = 0.0; seconds = 0; played = ''; runs = @{} }
    foreach ($k in @($from.Keys)) { $f[$k] = $from[$k] }
    $runs = @{}; $were = ConvertTo-Table $f.runs
    foreach ($k in $were.Keys) { $run = ConvertTo-Table $were[$k]; $run.set = ConvertTo-Table $run.set; $runs[$k] = $run }
    $f.runs = $runs
    $f
}
$were = ConvertTo-Table $config.forks; $config.forks = @{}
foreach ($k in $were.Keys) { $config.forks[$k] = New-Fork (ConvertTo-Table $were[$k]) }
$config.save = "$($config.save)"; $config.installDir = "$($config.installDir)".Trim()
# What was prepared is taken from the file again if another window wrote it since this one last
# read or wrote it (two launchers open, or a preparation made from a command line): a window that
# was open meanwhile does not put the older state back when it closes.
$script:savedAt = if (Test-Path $savedFile) { (Get-Item $savedFile).LastWriteTimeUtc } else { [datetime]::MinValue }
function Save-Config {
    if (-not $keep) { return }
    if ((Test-Path $savedFile) -and (Get-Item $savedFile).LastWriteTimeUtc -gt $script:savedAt) {
        try {
            $there = Get-Content $savedFile -Raw | ConvertFrom-Json
            foreach ($k in 'verified', 'verifiedState', 'verifiedDir', 'verifiedFiles', 'verifiedBytes', 'verifiedBad', 'verifiedList') { if ($null -ne $there.$k) { $config[$k] = $there.$k } }
            $theirs = ConvertTo-Table $there.forks
            foreach ($key in $theirs.Keys) {
                $their = ConvertTo-Table $theirs[$key]
                if (-not $config.forks[$key]) { $config.forks[$key] = New-Fork $their }
                else { foreach ($k in 'translated', 'warmed', 'driverCache', 'shaderCount') { if ($null -ne $their[$k]) { $config.forks[$key][$k] = $their[$k] } } }
            }
        } catch { }
    }
    $config | ConvertTo-Json -Depth 6 | Set-Content $savedFile -Encoding utf8
    $script:savedAt = (Get-Item $savedFile).LastWriteTimeUtc
}

# The check of a game's files: every file under a folder read and hashed (SHA-256, the system's own,
# which uses the processor's instructions for it), several files at once, on threads of its own.
# The window's timer looks at how far it is. Nothing is written.
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using System.Threading;

namespace VIctoryLauncher
{
    public class FileCheck
    {
        public string[] Names = new string[0];
        public long[] Sizes = new long[0];
        public string[] Hashes = new string[0];
        public string[] Errors = new string[0];
        public long Total, Done;
        public int FilesDone;
        public volatile bool Stop, Finished;
        public string Failed;
        string root;
        int next = -1, running;

        public void Start(string folder, int threads)
        {
            try
            {
                root = Path.GetFullPath(folder).TrimEnd('\\') + "\\";
                List<string> all = new List<string>(Directory.GetFiles(root, "*", SearchOption.AllDirectories));
                all.Sort(StringComparer.Ordinal);
                Names = new string[all.Count]; Sizes = new long[all.Count]; Hashes = new string[all.Count]; Errors = new string[all.Count];
                for (int i = 0; i < all.Count; i++)
                {
                    Names[i] = all[i].Substring(root.Length).Replace('\\', '/');
                    try { Sizes[i] = new FileInfo(all[i]).Length; } catch { Sizes[i] = 0; }
                    Total += Sizes[i];
                }
            }
            catch (Exception e) { Failed = e.Message; Finished = true; return; }
            if (Names.Length == 0) { Finished = true; return; }
            running = Math.Max(1, Math.Min(threads, Names.Length));
            for (int t = running; t > 0; t--)
            {
                Thread worker = new Thread(Work);
                worker.IsBackground = true;
                worker.Start();
            }
        }

        void Work()
        {
            byte[] piece = new byte[4 << 20];
            for (;;)
            {
                int i = Interlocked.Increment(ref next);
                if (i >= Names.Length || Stop) break;
                try
                {
                    using (SHA256 sha = new SHA256Cng())
                    using (FileStream file = new FileStream(root + Names[i].Replace('/', '\\'), FileMode.Open, FileAccess.Read, FileShare.Read, 1 << 16, FileOptions.SequentialScan))
                    {
                        long read = 0;
                        for (;;)
                        {
                            int n = file.Read(piece, 0, piece.Length);
                            if (n <= 0 || Stop) break;
                            sha.TransformBlock(piece, 0, n, null, 0);
                            read += n;
                            Interlocked.Add(ref Done, n);
                        }
                        if (Stop) break;
                        sha.TransformFinalBlock(piece, 0, 0);
                        StringBuilder hex = new StringBuilder(64);
                        foreach (byte b in sha.Hash) hex.Append(b.ToString("x2"));
                        Hashes[i] = hex.ToString();
                        Sizes[i] = read;
                    }
                }
                catch (Exception e) { Errors[i] = e.Message; }
                Interlocked.Increment(ref FilesDone);
            }
            if (Interlocked.Decrement(ref running) == 0) Finished = true;
        }
    }
}
'@

# Every text the window shows, by key, in both languages ({0}, {1}: what is put in).
$script:texts = @{
    de = @{
        sub = 'Laufzeit-Starter  ·  {0}'
        bgPick = 'Eigenes Hintergrundbild…'
        bgPickTip = 'Ein eigenes Bild (etwa ein eigener Screenshot) als Hintergrund. Es wird nach %LOCALAPPDATA%\VIctory-Launcher kopiert und bleibt auf diesem Rechner.'
        bgReset = 'Zurücksetzen'
        bgResetTip = 'Das eigene Bild entfernen und wieder den gezeichneten Hintergrund zeigen.'
        hGame = 'SPIEL'; hProfile = 'PROFIL'; hPrep = 'VORBEREITUNG'; hPicture = 'BILD'; hLight = 'LICHT'; hSession = 'ANZEIGE UND SITZUNG'
        p4k = 'Series X · 4K'; p4kTag = 'wie das Spiel selbst: 3840×2160'
        pSmall = 'Series X · kleiner'; pSmallTag = '2560×1440 aus 1920×1080'
        pS = 'Series S'; pSTag = '1920×1080, weniger Speicher'
        pCustom = 'Series X · eigen'; pCustomTag = 'eigene Werte unter BILD'
        all = 'Alles vorbereiten'; shaders = 'Shader übersetzen'; warm = 'Pipelines vorwärmen'; clear = 'Treiber-Cache leeren'; stop = 'Abbrechen'
        noDlss = 'DLSS und Zwischenbildberechnung (Frame Generation) hat dieser Fork nicht eingebaut. Deshalb gibt es hier keinen Schalter dafür. Forks, die beides haben, sind im Tab FORKS markiert; Zwischenbilder von außen (Treiber, Lossless Scaling) stehen im Tab PC-CHECK.'
        'dlss.title' = 'DLSS'; 'dlss.text' = 'NVIDIAs Hochskalierer anstelle des spieleigenen (VICTORY_DLSS). Braucht eine RTX-Karte und NVIDIAs Dateien, die der Fork selbst nachlädt.'
        'frameGen.title' = 'Frame Generation'; 'frameGen.text' = 'Zwischenbilder (VICTORY_FRAMEGEN): so viele gezeigte Bilder je gerechnetem. Mehr als 2× braucht eine RTX 50; macht die Anzeige flüssiger, das Spiel reagiert nicht schneller.'
        dlssDlaa = 'DLAA (100 %)'; dlssQuality = 'Qualität'; dlssBalanced = 'Ausgewogen'; dlssPerformance = 'Leistung'; times = '{0}×'
        sumDlss = 'DLSS {0}'; sumFg = 'Frame Generation {0}×'; noteNotInFork = 'kennt dieser Fork nicht'
        tabPc = 'PC-CHECK'
        rt = 'Raytracing'; rtTag = 'Das strahlverfolgte indirekte Licht des Spiels. Räume und Schatten werden richtig beleuchtet; kostet Bildrate.'
        panel = 'Leistungsanzeige'; panelTag = 'Die kleine Karte mit Bildrate, Karten- und Prozessorzeit oben links (F3 blendet sie ein und aus).'
        log = 'Sitzung protokollieren'; logTag = 'Die Zeilen der Laufzeit bleiben nach der Sitzung als Datei unter %LOCALAPPDATA%\VIctory-Launcher\logs, zum späteren Auswerten.'
        tabPlay = 'SPIELEN'; tabForks = 'FORKS'; sumRtOffPlain = 'Raytracing aus'
        hSave = 'SPIELSTAND'; saveOwn = 'Aktiver des Forks'; saveOwnTip = 'Der Spielstand, den dieser Fork von sich aus benutzt (es wird nichts übergeben).'
        saveManage = 'Verwalten…'; saveManageTip = 'Zum Tab SPIELSTÄNDE: neu anlegen, kopieren, umbenennen, löschen, vorhandenen übernehmen.'
        tabSaves = 'SPIELSTÄNDE'; tabHistory = 'VERLAUF'
        saveName = 'Spielstand {0}'; saveCopyName = '{0} Kopie'
        saveNoteOwn = 'Jeder Fork benutzt seinen eigenen Spielstand.'; saveNoteNamed = '„{0}“ gilt für jeden Fork, den du hier startest.'
        runningNow = 'läuft: {0:n1} fps · Ø {1:n1} · {2}'; runningWait = 'läuft, noch keine Bildrate gemeldet'
        sessionEnd = 'Sitzung beendet: {0}, Ø {1:n1} fps aus {2:n0} Messwerten.'; sessionEndNone = 'Sitzung beendet nach {0}; die Laufzeit hat keine Bildrate gemeldet.'
        sessionLog = 'Protokoll: {0}'; sessionMore = '… weitere Zeilen der Laufzeit stehen nur im Protokoll (Schalter „Sitzung protokollieren“).'
        hours = '{0} h {1} min'
        safe = 'Sicherer Modus'; safeTag = 'Ohne die neueren, schnelleren Wege. Das Erste, was man probiert, wenn etwas falsch aussieht.'
        start = '▶  Spiel starten'; running = 'Die Laufzeit läuft gerade.'
        'output.title' = 'Ausgabegröße'
        'output.text' = 'Die Größe, in der das Spiel sein fertiges Bild rendert (VICTORY_OUTPUT). Kleiner ist schneller und weicher.'
        'renderScale.title' = 'Interne Zeichengröße'
        'renderScale.text' = 'Wie groß das Spiel zeichnet, bevor sein eigener Hochskalierer vergrößert (VICTORY_RENDER_SCALE). 100 % ist am schärfsten und viel schwerer, 50 % am leichtesten.'
        'upscaler.title' = 'Hochskalierer'
        'upscaler.text' = 'Welcher der beiden Hochskalierer des Spiels das Bild vergrößert (VICTORY_UPSCALER): sein eigener (Series X nimmt ihn von sich aus) oder das eingebaute AMD FidelityFX (Series S).'
        'frameInterval.title' = 'Bildrate'
        'frameInterval.text' = 'Das Spiel taktet auf 30 Bilder in der Sekunde. Der zweite Wert (VICTORY_FRAME_INTERVAL_MS=16.667) erlaubt ihm 60: Menüs und Videos erreichen sie, die Spielwelt mit dem heutigen Build nicht.'
        'windowMax.title' = 'Fenstergröße'
        'windowMax.text' = 'Wie groß das Fenster auf dem Desktop höchstens wird (VICTORY_WINDOW_MAX). Das Bild wird hineinskaliert; die Rendergröße ändert das nicht.'
        'ambient.title' = 'Ersatzlicht'
        'ambient.text' = 'Stärke des Ersatzes der Laufzeit für das indirekte Licht (VICTORY_AMBIENT). Aus: Räume ohne Lampe werden fast schwarz.'
        'ambientAir.title' = 'Dunst in Räumen'
        'ambientAir.text' = 'Begrenzt, was die Luft in Räumen streut, auf ein Vielfaches des Lichts ringsum (VICTORY_AMBIENT_AIR). Kleiner: weniger Schleier. Aus: er bleibt.'
        console = 'Konsole'; gameScale = 'Spiel (⅔)'; gameChoice = 'Wahl des Spiels'; gameOwn = 'Eigener des Spiels'; fidelity = 'AMD FidelityFX'
        pace30 = '30 (Takt des Spiels)'; upTo60 = 'Bis 60'; screenSize = 'Bildschirm ({0})'; off = 'Aus'
        drawn = 'gezeichnet {0}'; sumUpscaler = 'Hochskalierer des Spiels'; sumUpTo = 'bis {0} Bilder/s'; sum30 = '30 Bilder/s'; sumWindow = 'Fenster bis {0}'
        sumRtOn = 'Raytracing an'; sumRtOffDark = 'Raytracing aus, kein Ersatzlicht'; sumRtOff = 'Raytracing aus, Ersatzlicht {0}'
        sumNoPanel = 'ohne Leistungsanzeige'; sumSafe = 'sicherer Modus'; sumLog = 'mit Protokoll'
        noteConsole = 'die der Konsole: {0}'; noteXOnly = 'nur Series X  ·  {0}'; noteNotFidelity = 'nicht mit FidelityFX  ·  {0}'
        noteHereFidelity = 'hier: AMD FidelityFX'; noteHereOwn = 'hier: der eigene'; noteAsBefore = 'wie bisher'; noteNoRt = 'nur ohne Raytracing'
        noBuildFound = '● Keine Laufzeit gefunden: bitte oben den Ordner eines VIctory-Forks wählen (darin target\…\victory.exe, oder victory.exe selbst).'
        readyAll = '✓ Alles bereit.'; readyMore = 'Einzelheiten ▾'; readyLess = 'Weniger ▴'
        endRuntime = 'beenden'; askEndTitle = 'Laufzeit beenden?'; askEndYes = 'Beenden'; ended = '{0} (Nummer {1}) wurde beendet.'
        askEnd = 'Es läuft:{1}{0}{1}{1}Der Prozess wird sofort beendet. Was das Spiel seit dem letzten Speichern nicht gesichert hat, geht verloren.'
        endOne = '  {0}  ·  Nummer {1}  ·  gestartet {2}  ·  {3:n1} GB Arbeitsspeicher'
        loadSay = 'Last:'; loadFull = 'Volle Kraft'; loadGentle = 'Schonend'; loadBackground = 'Im Hintergrund'
        loadFullTip = 'Vorbereiten und Bauen mit allen Prozessorkernen und normaler Priorität: am schnellsten, der Rechner ist währenddessen träge.'
        loadGentleTip = 'Vorbereiten und Bauen mit {0} von {1} Prozessorkernen und niedrigerer Priorität: dauert etwa doppelt so lang, der Rechner bleibt gut bedienbar.'
        loadBackgroundTip = 'Vorbereiten und Bauen mit {0} von {1} Prozessorkernen und der niedrigsten Priorität: dauert am längsten und stört kaum. Die Grafikkarte lässt sich von außen nicht drosseln; beim Vorwärmen rechnet aber vor allem ihr Treiber auf dem Prozessor.'
        loadSaid = 'Mit begrenzter Last: {0} von {1} Prozessorkernen, niedrige Priorität (Auswahl „{2}“).'; sumCard = 'Karte: {0}'
        preparedWith = 'Vorbereitet wird mit den {0} festen Schaltern aus {1}, damit der Cache zu dem passt, was beim Spielen läuft.'
        ownSettings = '⚠ Dieser Fork hat eigene gespeicherte Einstellungen ({0}). Sie können vor der Auswahl hier gelten: weicht das Spiel davon ab, diese Datei im Ordner des Forks ansehen oder löschen.'
        starterSays = '» {0}: {1}'
        shadersDone = '✓ Shader sind für Übersetzer {0} übersetzt.'; shadersOpen = '● Shader für Übersetzer {0} noch nicht übersetzt (einmal, etwa 1½ Minuten).'
        warmDone = '✓ Pipelines sind vorgewärmt.'; warmOpen = '● Pipelines noch nicht vorgewärmt (einmal, etwa 5 Minuten; sonst ruckelt die erste Sitzung).'
        cacheSize = 'Treiber-Cache der Laufzeit: {0:n1} GB.'
        foot = 'Build: {0}   ·   Übersetzer {1}   ·   {2}   ·   Launcher {3}'; missing = 'fehlt'; date = 'dd.MM.yyyy HH:mm'
        ownUnreadable = 'Das eigene Hintergrundbild ließ sich nicht lesen ({0}): {1}'; notTaken = 'Das Bild ließ sich nicht übernehmen ({0}): {1}'
        stillRunning = 'Die Laufzeit läuft noch: nichts gelöscht.'; nothingToDelete = 'Nichts zu löschen (noch kein Vorwärmen von hier aus, oder schon leer).'
        deleted = '{0} von {1} Dateien gelöscht. Danach einmal vorwärmen.'
        done = 'fertig nach {0} s'; failed = 'beendet mit Fehler {0}; siehe {1}.err'; cancelled = 'abgebrochen'
        notFound = 'Nicht gefunden: {0}'; noBuild = 'Kein Build: {0}'
        stepNothing = 'Für diesen Schritt gibt es hier nichts zu tun (kein Programm oder kein Projekt, das sich bauen lässt).'
        stepClear = 'Treiber-Cache der Laufzeit leeren'; stepShaders = 'Shader übersetzen'; stepWarm = 'Pipelines vorwärmen'
        pickExeFilter = 'Programme (*.exe)|*.exe'; pickExe = 'Die ausführbare Datei deines eigenen Exemplars'
        pickPictureFilter = 'Bilder (*.jpg;*.jpeg;*.png;*.bmp)|*.jpg;*.jpeg;*.png;*.bmp'; pickPicture = 'Ein eigenes Bild als Hintergrund (zum Beispiel ein eigener Screenshot)'
        winMin = 'Minimieren'; winClose = 'Schließen'
        verify = 'Spieldateien prüfen'; accept = 'Als neuen Stand übernehmen'
        verifyTip = 'Liest jede Datei des Spielordners und vergleicht ihre Prüfsumme mit der mitgelieferten Liste (ohne passende Liste: mit dem Stand der ersten Prüfung). Es wird nichts verändert und nichts repariert.'
        acceptTip = 'Nach einer gewollten Änderung am Spiel (etwa einem Update): den jetzigen Stand der Dateien neu festhalten.'
        stepVerify = 'Spieldateien prüfen'; stepRecord = 'Stand der Spieldateien festhalten'; unitMb = ' MB'
        verNever = '● Spieldateien noch nicht geprüft.'
        verRecorded = '✓ Stand der Spieldateien am {0} festgehalten ({1}). Die nächste Prüfung vergleicht damit.'
        verSame = '✓ Spieldateien am {0} geprüft: unverändert ({1}).'
        verListSame = '✓ Spieldateien am {0} geprüft: stimmen mit der Prüfsummenliste „{2}“ überein ({1}).'
        verListDiffers = '✗ Spieldateien am {0} geprüft: weichen von der Prüfsummenliste „{2}“ ab ({1}). Einzelheiten stehen in der Ausgabe der Prüfung.'
        chkList = 'Prüfsummenliste „{0}“ ({1:n0} Dateien)'; chkNoList = 'Keine mitgelieferte Prüfsummenliste passt zu diesem Exemplar: Vergleich mit dem Stand der ersten Prüfung.'
        chkChanged = 'verändert   {0}'; chkMissing = 'fehlt       {0}'; chkUnreadable = 'unlesbar    {0}  ({1})'; chkExtra = 'zusätzlich  {0}'; chkMore = '… und {0} weitere'
        chkSame = '{0:n0} Dateien ({1:n1} GB) in {2} s geprüft: alle stimmen.'; chkDiffers = '{0:n0} Dateien ({1:n1} GB) in {2} s geprüft: {3}.'
        chkRecorded = '{0:n0} Dateien ({1:n1} GB) in {2} s gelesen; ihr Stand ist festgehalten ({3}).'; chkWrote = 'Prüfsummenliste geschrieben: {0}'
        chkFailed = 'Der Ordner ließ sich nicht lesen: {0}'
        hRuntime = 'LAUFZEIT (VIctory-Fork)'; pickRuntime = 'Der Ordner eines VIctory-Forks (mit target\…\victory.exe darin) oder der Ordner mit victory.exe'
        startVia = 'ⓘ Start über {0}.'; startDirect = '{0} direkt (dieses Projekt hat kein Startskript; Schalter, die sein Programm nicht kennt, bleiben ohne Wirkung)'
        startPlay = 'scripts\play.ps1 dieses Forks (Schalter, die er nicht kennt, bleiben ohne Wirkung)'; startNvidia = 'scripts\play-nvidia.ps1'
        noCommand = 'Die Laufzeit dieses Forks kennt den Befehl „{0}“ nicht.'; noSwitch = 'Dieser Fork kennt diesen Schalter nicht.'
        verDiffers = '✗ Spieldateien am {0} geprüft: {1}. Einzelheiten stehen in der Ausgabe der Prüfung.'
        verNote = '{0:n0} Dateien, {1:n1} GB'; verBad = '{0} verändert, {1} fehlen, {2} nicht lesbar'
        noExe = '● Bitte oben die ausführbare Datei (.exe) des eigenen Spiel-Exemplars wählen.'
        clearNone = 'Auf diesem Rechner gibt es keinen Treiber-Cache von NVIDIA: nichts zu leeren.'
        progCount = '{0}  ·  {1:n0} von {2:n0}{3}'; progSome = '{0}  ·  {1:n0}'; progNote = '{0:0} %  ·  noch etwa {1}'; progPct = '{0:0} %'
        secs = '{0} s'; mins = '{0} min'; stepOf = '{0}  ({1}/{2})'
    }
    en = @{
        sub = 'Runtime launcher  ·  {0}'
        bgPick = 'Own background picture…'
        bgPickTip = 'A picture of your own (a screenshot of yours, for instance) as the background. It is copied to %LOCALAPPDATA%\VIctory-Launcher and stays on this computer.'
        bgReset = 'Reset'
        bgResetTip = 'Remove your own picture and show the drawn background again.'
        hGame = 'GAME'; hProfile = 'PROFILE'; hPrep = 'PREPARATION'; hPicture = 'PICTURE'; hLight = 'LIGHT'; hSession = 'DISPLAY AND SESSION'
        p4k = 'Series X · 4K'; p4kTag = 'as the game itself: 3840×2160'
        pSmall = 'Series X · smaller'; pSmallTag = '2560×1440 from 1920×1080'
        pS = 'Series S'; pSTag = '1920×1080, less memory'
        pCustom = 'Series X · custom'; pCustomTag = 'your own values under PICTURE'
        all = 'Prepare everything'; shaders = 'Translate shaders'; warm = 'Warm up pipelines'; clear = 'Clear driver cache'; stop = 'Cancel'
        noDlss = 'This fork has no DLSS and no frame generation built in. That is why there is no switch for them here. Forks that have both are marked on the FORKS tab; frames in between from outside (driver, Lossless Scaling) are on the PC CHECK tab.'
        'dlss.title' = 'DLSS'; 'dlss.text' = 'NVIDIA''s upscaler in place of the game''s own (VICTORY_DLSS). Needs an RTX card and NVIDIA''s files, which the fork fetches itself.'
        'frameGen.title' = 'Frame generation'; 'frameGen.text' = 'Frames in between (VICTORY_FRAMEGEN): so many shown for each one rendered. More than 2× needs an RTX 50; it makes the picture smoother, the game does not react sooner.'
        dlssDlaa = 'DLAA (100 %)'; dlssQuality = 'Quality'; dlssBalanced = 'Balanced'; dlssPerformance = 'Performance'; times = '{0}×'
        sumDlss = 'DLSS {0}'; sumFg = 'frame generation {0}×'; noteNotInFork = 'not in this fork'
        tabPc = 'PC CHECK'
        rt = 'Ray tracing'; rtTag = 'The game''s ray-traced indirect light. Rooms and shadows are lit correctly; costs frame rate.'
        panel = 'Performance overlay'; panelTag = 'The small card with frame rate, GPU and CPU time at the top left (F3 shows and hides it).'
        log = 'Log the session'; logTag = 'The runtime''s lines stay as a file under %LOCALAPPDATA%\VIctory-Launcher\logs after the session, to look at later.'
        tabPlay = 'PLAY'; tabForks = 'FORKS'; sumRtOffPlain = 'ray tracing off'
        hSave = 'SAVE'; saveOwn = 'The fork''s active one'; saveOwnTip = 'The save this fork uses by itself (nothing is passed).'
        saveManage = 'Manage…'; saveManageTip = 'To the SAVES tab: make a new one, copy, rename, delete, take over one that is there.'
        tabSaves = 'SAVES'; tabHistory = 'HISTORY'
        saveName = 'Save {0}'; saveCopyName = '{0} copy'
        saveNoteOwn = 'Every fork uses its own save.'; saveNoteNamed = '"{0}" is used by every fork you start here.'
        runningNow = 'running: {0:n1} fps · avg {1:n1} · {2}'; runningWait = 'running, no frame rate said yet'
        sessionEnd = 'Session over: {0}, {1:n1} fps on average of {2:n0} readings.'; sessionEndNone = 'Session over after {0}; the runtime said no frame rate.'
        sessionLog = 'Log: {0}'; sessionMore = '… more lines of the runtime are in the log only (switch "Log the session").'
        hours = '{0} h {1} min'
        safe = 'Safe mode'; safeTag = 'Without the newer, faster paths. The first thing to try when something looks wrong.'
        start = '▶  Start game'; running = 'The runtime is running.'
        'output.title' = 'Output size'
        'output.text' = 'The size at which the game renders its finished picture (VICTORY_OUTPUT). Smaller is faster and softer.'
        'renderScale.title' = 'Internal drawing size'
        'renderScale.text' = 'How large the game draws before its own upscaler enlarges the picture (VICTORY_RENDER_SCALE). 100 % is the sharpest and much heavier, 50 % the lightest.'
        'upscaler.title' = 'Upscaler'
        'upscaler.text' = 'Which of the game''s two upscalers enlarges the picture (VICTORY_UPSCALER): its own (Series X takes it by itself) or the built-in AMD FidelityFX (Series S).'
        'frameInterval.title' = 'Frame rate'
        'frameInterval.text' = 'The game paces itself at 30 frames a second. The second value (VICTORY_FRAME_INTERVAL_MS=16.667) allows it 60: menus and videos reach that, the game world does not with today''s build.'
        'windowMax.title' = 'Window size'
        'windowMax.text' = 'How large the window gets on the desktop at most (VICTORY_WINDOW_MAX). The picture is scaled into it; this does not change the render size.'
        'ambient.title' = 'Substitute light'
        'ambient.text' = 'Strength of the runtime''s substitute for the indirect light (VICTORY_AMBIENT). Off: rooms without a lamp become almost black.'
        'ambientAir.title' = 'Haze in rooms'
        'ambientAir.text' = 'Limits what the air in rooms scatters to a multiple of the light around it (VICTORY_AMBIENT_AIR). Smaller: less haze. Off: it stays.'
        console = 'Console'; gameScale = 'Game (⅔)'; gameChoice = 'Game''s choice'; gameOwn = 'The game''s own'; fidelity = 'AMD FidelityFX'
        pace30 = '30 (the game''s pace)'; upTo60 = 'Up to 60'; screenSize = 'Screen ({0})'; off = 'Off'
        drawn = 'drawn {0}'; sumUpscaler = 'the game''s upscaler'; sumUpTo = 'up to {0} frames/s'; sum30 = '30 frames/s'; sumWindow = 'window up to {0}'
        sumRtOn = 'ray tracing on'; sumRtOffDark = 'ray tracing off, no substitute light'; sumRtOff = 'ray tracing off, substitute light {0}'
        sumNoPanel = 'no performance overlay'; sumSafe = 'safe mode'; sumLog = 'with log'
        noteConsole = 'the console''s: {0}'; noteXOnly = 'Series X only  ·  {0}'; noteNotFidelity = 'not with FidelityFX  ·  {0}'
        noteHereFidelity = 'here: AMD FidelityFX'; noteHereOwn = 'here: its own'; noteAsBefore = 'as before'; noteNoRt = 'only without ray tracing'
        noBuildFound = '● No runtime found: please pick the folder of a VIctory fork above (with target\…\victory.exe in it, or victory.exe itself).'
        readyAll = '✓ Everything is ready.'; readyMore = 'Details ▾'; readyLess = 'Less ▴'
        endRuntime = 'end it'; askEndTitle = 'End the runtime?'; askEndYes = 'End it'; ended = '{0} (number {1}) was ended.'
        askEnd = 'Running:{1}{0}{1}{1}The process is ended at once. What the game has not saved since its last save is lost.'
        endOne = '  {0}  ·  number {1}  ·  started {2}  ·  {3:n1} GB of memory'
        loadSay = 'Load:'; loadFull = 'Full'; loadGentle = 'Gentle'; loadBackground = 'In the background'
        loadFullTip = 'Preparing and building with every processor core at normal priority: the fastest, and the computer is sluggish meanwhile.'
        loadGentleTip = 'Preparing and building with {0} of {1} processor cores at a lower priority: takes about twice as long, and the computer stays good to use.'
        loadBackgroundTip = 'Preparing and building with {0} of {1} processor cores at the lowest priority: takes the longest and hardly disturbs. The graphics card cannot be throttled from outside; but in the warm-up it is mostly its driver that works, on the processor.'
        loadSaid = 'With limited load: {0} of {1} processor cores, low priority (choice "{2}").'; sumCard = 'card: {0}'
        preparedWith = 'Prepared with the {0} fixed switches of {1}, so that the cache fits what runs when you play.'
        ownSettings = '⚠ This fork has saved settings of its own ({0}). They may come before what is chosen here: if the game differs from it, look at that file in the fork''s folder, or delete it.'
        starterSays = '» {0}: {1}'
        shadersDone = '✓ Shaders are translated for translator {0}.'; shadersOpen = '● Shaders not translated for translator {0} yet (once, about 1½ minutes).'
        warmDone = '✓ Pipelines are warmed up.'; warmOpen = '● Pipelines not warmed up yet (once, about 5 minutes; otherwise the first session stutters).'
        cacheSize = 'The runtime''s driver cache: {0:n1} GB.'
        foot = 'Build: {0}   ·   translator {1}   ·   {2}   ·   launcher {3}'; missing = 'missing'; date = 'yyyy-MM-dd HH:mm'
        ownUnreadable = 'Your own background picture could not be read ({0}): {1}'; notTaken = 'The picture could not be taken over ({0}): {1}'
        stillRunning = 'The runtime is still running: nothing deleted.'; nothingToDelete = 'Nothing to delete (no warm-up from here yet, or already empty).'
        deleted = '{0} of {1} files deleted. Warm up once afterwards.'
        done = 'done after {0} s'; failed = 'ended with error {0}; see {1}.err'; cancelled = 'cancelled'
        notFound = 'Not found: {0}'; noBuild = 'No build: {0}'
        stepNothing = 'There is nothing to do for this step here (no program, or no project that can be built).'
        stepClear = 'Clear the runtime''s driver cache'; stepShaders = 'Translate shaders'; stepWarm = 'Warm up pipelines'
        pickExeFilter = 'Programs (*.exe)|*.exe'; pickExe = 'The executable of your own copy'
        pickPictureFilter = 'Pictures (*.jpg;*.jpeg;*.png;*.bmp)|*.jpg;*.jpeg;*.png;*.bmp'; pickPicture = 'A picture of your own as the background (a screenshot of yours, for instance)'
        winMin = 'Minimize'; winClose = 'Close'
        verify = 'Verify game files'; accept = 'Accept as the new state'
        verifyTip = 'Reads every file of the game''s folder and compares its checksum with the list that comes with the launcher (without a list that fits: with the state of the first check). Nothing is changed and nothing is repaired.'
        acceptTip = 'After a change to the game that you made yourself (an update, for instance): write the present state of the files down anew.'
        stepVerify = 'Verify game files'; stepRecord = 'Write down the state of the game files'; unitMb = ' MB'
        verNever = '● Game files not verified yet.'
        verRecorded = '✓ State of the game files written down on {0} ({1}). The next check compares with it.'
        verSame = '✓ Game files verified on {0}: unchanged ({1}).'
        verListSame = '✓ Game files verified on {0}: they match the list of checksums "{2}" ({1}).'
        verListDiffers = '✗ Game files verified on {0}: they differ from the list of checksums "{2}" ({1}). The details are in the check''s output.'
        chkList = 'List of checksums "{0}" ({1:n0} files)'; chkNoList = 'No list of checksums that comes with the launcher fits this copy: compared with the state of the first check.'
        chkChanged = 'changed     {0}'; chkMissing = 'missing     {0}'; chkUnreadable = 'unreadable  {0}  ({1})'; chkExtra = 'extra       {0}'; chkMore = '… and {0} more'
        chkSame = '{0:n0} files ({1:n1} GB) checked in {2} s: all of them match.'; chkDiffers = '{0:n0} files ({1:n1} GB) checked in {2} s: {3}.'
        chkRecorded = '{0:n0} files ({1:n1} GB) read in {2} s; their state is written down ({3}).'; chkWrote = 'List of checksums written: {0}'
        chkFailed = 'The folder could not be read: {0}'
        hRuntime = 'RUNTIME (VIctory fork)'; pickRuntime = 'The folder of a VIctory fork (with target\…\victory.exe in it) or the folder with victory.exe'
        startVia = 'ⓘ Started through {0}.'; startDirect = '{0} itself (this project has no start script; a switch its program does not know does nothing)'
        startPlay = 'this fork''s scripts\play.ps1 (a switch it does not know does nothing)'; startNvidia = 'scripts\play-nvidia.ps1'
        noCommand = 'This fork''s runtime has no command "{0}".'; noSwitch = 'This fork does not have this switch.'
        verDiffers = '✗ Game files verified on {0}: {1}. The details are in the check''s output.'
        verNote = '{0:n0} files, {1:n1} GB'; verBad = '{0} changed, {1} missing, {2} unreadable'
        noExe = '● Please pick the executable (.exe) of your own copy of the game above.'
        clearNone = 'There is no NVIDIA driver cache on this computer: nothing to clear.'
        progCount = '{0}  ·  {1:n0} of {2:n0}{3}'; progSome = '{0}  ·  {1:n0}'; progNote = '{0:0} %  ·  about {1} left'; progPct = '{0:0} %'
        secs = '{0} s'; mins = '{0} min'; stepOf = '{0}  ({1}/{2})'
    }
}
# The text of `$key` in the language chosen, with `$values` put in.
function T($key, [object[]]$values = @()) {
    $form = $script:texts[$config.language][$key]
    if ($null -eq $form) { $form = $script:texts.de[$key] }
    if ($values.Count) { [string]::Format($(if ($config.language -eq 'de') { [Globalization.CultureInfo]::GetCultureInfo('de-DE') } else { $inv }), $form, $values) } else { $form }
}
# A number as the language writes it (a comma in German).
function Format-Decimal($value) { if ($config.language -eq 'de') { "$value".Replace('.', ',') } else { "$value" } }

# The translator's version: a change of it means everything is translated and made again.
# The runtime: a fork's folder with its program in it (a checkout's build, the one with
# diagnostics first as the forks' scripts start it, or the program itself).
function Find-Program($folder, [switch]$Here) {
    if (-not "$folder" -or -not (Test-Path -LiteralPath $folder -PathType Container)) { return $null }
    # (A checkout whose workspace lies one folder down is looked into as well.)
    $places = @($folder)
    if (-not $Here) { $places += @(Get-ChildItem -LiteralPath $folder -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'Cargo.toml') } | ForEach-Object { $_.FullName }) }
    foreach ($place in $places) {
        foreach ($p in 'target\diag\victory.exe', 'target\release\victory.exe', 'target\debug\victory.exe', 'victory.exe') {
            $file = Join-Path $place $p
            if (Test-Path -LiteralPath $file -PathType Leaf) { return $file }
        }
    }
    # A project with a program of another name: the one its Cargo.toml runs by default, else the
    # one named as its package.
    foreach ($place in $places) {
        $toml = Join-Path $place 'Cargo.toml'
        if (-not (Test-Path -LiteralPath $toml -PathType Leaf)) { continue }
        $text = Get-Content -LiteralPath $toml -Raw
        $names = @()
        if ($text -match '(?m)^\s*default-run\s*=\s*"([A-Za-z0-9_.-]+)"') { $names += $matches[1] }
        if ($text -match '(?ms)^\[package\].*?^\s*name\s*=\s*"([A-Za-z0-9_.-]+)"') { $names += $matches[1] }
        foreach ($name in $names) {
            foreach ($profile in 'release', 'diag', 'debug') {
                $file = Join-Path $place "target\$profile\$name.exe"
                if (Test-Path -LiteralPath $file -PathType Leaf) { return $file }
            }
        }
    }
    $null
}
# The record of the fork whose folder `$root` is (or lies in); a folder not known yet is one of
# the owner's own.
function Get-ForkOf($root) {
    foreach ($key in @($config.forks.Keys)) {
        $dir = "$($config.forks[$key].dir)".TrimEnd('\')
        if ($dir -and ($root -eq $dir -or $root.StartsWith("$dir\", [StringComparison]::OrdinalIgnoreCase))) { $script:forkKey = $key; return $config.forks[$key] }
    }
    $script:forkKey = 'local:' + $root.ToLowerInvariant()
    $config.forks[$script:forkKey] = New-Fork @{ name = (Split-Path $root -Leaf); dir = $root; local = $true }
    $config.forks[$script:forkKey]
}
# The switches the window sets, by name: a fork's program that does not have one is not given it.
$switchNames = 'VICTORY_D3D12_ADAPTER', 'VICTORY_ADAPTER', 'VICTORY_OUTPUT', 'VICTORY_RENDER_SCALE', 'VICTORY_UPSCALER', 'VICTORY_FRAME_INTERVAL_MS', 'VICTORY_WINDOW_MAX', 'VICTORY_PANEL', 'VICTORY_AMBIENT', 'VICTORY_AMBIENT_AIR',
    'VICTORY_BVH_BUILDER', 'VICTORY_DLSS', 'VICTORY_FRAMEGEN', 'VICTORY_FSR_FRAMEGEN'
# Takes `$folder` for the runtime's and looks up what it has: the program, the translator's
# version (a change of it means everything is translated and made again; without the source the
# program's own date stands for it), the commands of the preparation, and how the title is started.
function Set-Runtime($folder) {
    $script:root = "$folder".Trim().TrimEnd('\')
    $script:victory = Find-Program $script:root
    $script:version = ''
    $script:can = @{ shaders = $false; warm = $false }
    $script:starter = 'direct'; $script:starterHas = @(); $script:starterNotes = @(); $script:starterFlags = @(); $script:starterChoices = [ordered]@{}; $script:starterBuild = ''; $script:ours = $false
    $script:knows = @{}; $script:kind = 'victory'; $script:procName = 'victory'
    $script:verb = ''; $script:verbHas = @{ exe = $false; execute = $false; console = $false }
    $script:forkKey = ''; $script:fork = New-Fork
    if (-not $script:victory) { return }
    # The switches its program has: their names are in it as they are written.
    # (Its own program, and those it starts that lie beside it: a runtime of another name may keep
    # its engine in a program of its own.)
    $script:procName = [IO.Path]::GetFileNameWithoutExtension($script:victory)
    if ($script:procName -ne 'victory') { $script:kind = 'other' }
    $beside = Split-Path $script:victory
    $programs = @($script:victory) + @(Get-ChildItem -Path @($beside, (Join-Path $beside 'native') | Where-Object { Test-Path -LiteralPath $_ }) -Filter '*.exe' -File -ErrorAction SilentlyContinue | Where-Object { $_.FullName -ne $script:victory } | Select-Object -First 6 | ForEach-Object { $_.FullName })
    foreach ($program in $programs) {
        try {
            $text = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($program))
            foreach ($name in $switchNames) { if ($text.Contains($name)) { $script:knows[$name] = $true } }
            $text = $null
        } catch { }
    }
    # (The folder its scripts and its victory.toml are in: the one the build is under.)
    if ($script:victory -match '^(.+)\\target\\[^\\]+\\[^\\]+\.exe$') { $script:root = $matches[1] } else { $script:root = Split-Path $script:victory }
    $script:fork = Get-ForkOf $script:root
    $lib = Join-Path $script:root 'crates\victory-shader\src\lib.rs'
    if ((Test-Path -LiteralPath $lib) -and ((Get-Content -LiteralPath $lib -Raw) -match 'TRANSLATOR_VERSION: u32 = (\d+)')) { $script:version = $matches[1] }
    else { $script:version = (Get-Item -LiteralPath $script:victory).LastWriteTimeUtc.ToString('yyyyMMdd-HHmm') }
    # What the program says of itself: the commands of the preparation, and the command that runs
    # a title with what it takes (the title's executable, --execute, --console, options of its own).
    $options = @()
    try {
        $help = (& $script:victory --help 2>$null | Out-String)
        $script:can.shaders = $help -match '(?m)^\s+shaders\s'
        $script:can.warm = $help -match '(?m)^\s+warm\s'
        foreach ($v in 'run', 'play', 'launch', 'start') { if ($help -match "(?m)^\s+$v\s") { $script:verb = $v; break } }
        if ($script:verb) {
            $said = (& $script:victory $script:verb --help 2>$null | Out-String)
            $script:verbHas.exe = $said -match '(?m)^\s*Usage:.*<[A-Za-z_]+>'
            $script:verbHas.execute = $said -match '--execute\b'; $script:verbHas.console = $said -match '--console\b'
            $options = @([regex]::Matches($said, '(?m)^\s+(?:-\w,\s+)?(--[a-z][a-z0-9-]+)(?:[ =]<([^>]+)>)?') | ForEach-Object { @{ name = $_.Groups[1].Value; value = $_.Groups[2].Value } } | Where-Object { $_.name -notin '--help', '--version', '--console', '--execute' })
        }
    } catch { }
    # (A victory.exe that does not say: as upstream's is run.)
    if (-not $script:verb -and $script:kind -eq 'victory') { $script:verb = 'run'; $script:verbHas = @{ exe = $true; execute = $true; console = $true } }
    foreach ($name in 'play-nvidia', 'play') {
        $file = Join-Path $script:root "scripts\$name.ps1"
        if (-not (Test-Path -LiteralPath $file)) { continue }
        # (A script that only passes everything on to another one of the fork's is followed to it.)
        $raw = Get-Content -LiteralPath $file -Raw
        if ($raw -match '(?m)^\s*&\s*"\$PSScriptRoot\\([A-Za-z0-9_.-]+\.ps1)"\s+@args\s*$' -and (Test-Path -LiteralPath (Join-Path $script:root "scripts\$($matches[1])"))) { $file = Join-Path $script:root "scripts\$($matches[1])" }
        try {
            $command = Get-Command -Name $file -ErrorAction Stop
            if (-not $command.Parameters.ContainsKey('Exe')) { continue }
            $script:starter = [IO.Path]::GetFileNameWithoutExtension($file); $script:starterFile = $file
            $script:starterHas = @($command.Parameters.Keys)
            # What it has beyond what the window sets: said with the fork, to be typed there.
            foreach ($p in $command.ScriptBlock.Ast.ParamBlock.Parameters) {
                $n = $p.Name.VariablePath.UserPath
                if ($n -eq 'Build' -and $p.DefaultValue) { $script:starterBuild = "$($p.DefaultValue.Extent.Text)".Trim("'", '"') }
                if ($n -in 'Exe', 'RayTracing', 'SeriesS', 'Console', 'Safe', 'More', 'Dlss', 'FrameGen', 'FrameGenX', 'Log', 'Build') { continue }
                $set = $p.Attributes | Where-Object { $_.TypeName.Name -eq 'ValidateSet' } | Select-Object -First 1
                if (-not $set -and $p.StaticType -eq [switch]) { $script:starterFlags += "-$n"; continue }
                # (A parameter with a set of values is a choice: one click each with the project.)
                if ($set) { $script:starterChoices[$n] = @{ values = @($set.PositionalArguments | ForEach-Object { "$($_.Extent.Text)".Trim("'", '"') }); usual = $(if ($p.DefaultValue) { "$($p.DefaultValue.Extent.Text)".Trim("'", '"') } else { '' }) } }
                $script:starterNotes += $(if ($set) { "-$n <$(@($set.PositionalArguments | ForEach-Object { "$($_.Extent.Text)".Trim("'", '"') }) -join '|')>" } elseif ($p.StaticType -eq [switch]) { "-$n" } else { "-$n <$($p.StaticType.Name.ToLowerInvariant())>" })
            }
            # (The script of the fork this was made in has values of its own for the window, the panel
            # and the substitute light: only what differs is passed to it.)
            $script:ours = ($script:starter -eq 'play-nvidia') -and ($script:starterHas -contains 'Smaller') -and ($script:starterHas -contains 'More')
            break
        } catch { }
    }
    # (Without a script of the fork's, the options are those of the program's own command.)
    if ($script:starter -eq 'direct') {
        foreach ($o in $options) { if ($o.value) { $script:starterNotes += "$($o.name) <$($o.value.ToLowerInvariant())>" } else { $script:starterFlags += $o.name } }
    }
}
# Whether a runtime is running: the one started here, or a program of the name in use.
function Test-Running {
    if ($script:session) { return $true }
    [bool](Get-Process -Name @(@('victory', "$($script:procName)") | Where-Object { $_ } | Select-Object -Unique) -ErrorAction SilentlyContinue)
}
# The folder chosen, else the one this file lies in or under.
# (Only these folders themselves: a fork that happens to lie beside the launcher is not taken.)
$found = @("$($config.runtime)", $PSScriptRoot, (Split-Path $PSScriptRoot)) | Where-Object { $_ -and (Find-Program $_ -Here:($_ -ne "$($config.runtime)")) } | Select-Object -First 1
Set-Runtime $(if ($found) { $found } else { "$($config.runtime)" })
# (A file from before there were several forks: what was prepared was the one fork's.)
if ($config.ContainsKey('translated')) {
    foreach ($k in 'translated', 'warmed', 'shaderCount', 'driverCache') {
        if ($script:forkKey -and $config[$k] -and -not $script:fork[$k]) { $script:fork[$k] = $config[$k] }
        $config.Remove($k)
    }
}
# The folders a fork's files are in, where the launcher says so: a cache of its own for a fork it
# downloaded (forks that keep the upstream's folder would overwrite each other's), and the save
# chosen. A folder of the owner's own keeps what it does by itself.
# (With another file than launcher.json, the saves and the history are those beside that file:
# nothing a trial does touches the owner's.)
$kept = if ($ConfigFile) { Split-Path ([IO.Path]::GetFullPath($ConfigFile)) } else { $state }
$savesDir = Join-Path $kept 'saves'; $savesGone = Join-Path $kept 'saves-deleted'; $historyFile = Join-Path $kept 'history.json'
# What was done, oldest first: when, what kind of thing, and a text by its key with what is put in.
$script:history = New-Object Collections.ArrayList
if (Test-Path -LiteralPath $historyFile) {
    try {
        $were = Get-Content -LiteralPath $historyFile -Raw | ConvertFrom-Json
        foreach ($h in $were) { if ($h.at -and $h.key) { [void]$script:history.Add(@{ at = "$($h.at)"; kind = "$($h.kind)"; key = "$($h.key)"; values = @($h.values); set = $h.set }) } }
    } catch { }
}
function Add-History($kind, $key, [object[]]$values = @(), $set = $null) {
    [void]$script:history.Add(@{ at = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss', $inv); kind = $kind; key = $key; values = @($values); set = $set })
    while ($script:history.Count -gt 400) { $script:history.RemoveAt(0) }
    if ($keep) { try { ConvertTo-Json -InputObject @($script:history) -Depth 5 | Set-Content -LiteralPath $historyFile -Encoding utf8 } catch { } }
    Show-History
}
function Get-PathSettings {
    $paths = [ordered]@{}
    if ($script:forkKey -and -not $script:fork.local) { $paths.VICTORY_CACHE_DIR = Join-Path $state ('cache\' + ($script:forkKey -replace '[^A-Za-z0-9_.-]+', '-')) }
    if ($config.save) { $paths.VICTORY_DATA_DIR = Join-Path $savesDir $config.save }
    $paths
}
# The fork's own switches, as typed (NAME=value; ...).
function Get-Switches {
    $more = [ordered]@{}
    foreach ($item in ("$($script:fork.switches)" -split '[;\r\n]+')) {
        if ($item -match '^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*?)\s*$') { $more[$matches[1].ToUpperInvariant()] = $matches[2] }
    }
    $more
}
$card = ''
try {
    $largest = -1.0
    foreach ($k in Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}' -ErrorAction SilentlyContinue) {
        $p = Get-ItemProperty -LiteralPath $k.PSPath -ErrorAction SilentlyContinue
        if ($p -and $p.DriverDesc -and $null -ne $p.'HardwareInformation.qwMemorySize' -and [double]$p.'HardwareInformation.qwMemorySize' -gt $largest) { $largest = [double]$p.'HardwareInformation.qwMemorySize'; $card = "$($p.DriverDesc)" }
    }
} catch { }

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="VIctory" SizeToContent="WidthAndHeight" ResizeMode="CanMinimize" WindowStartupLocation="Manual"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" FontFamily="Segoe UI" Foreground="#f2eaff" UseLayoutRounding="True">
  <Window.Resources>
    <LinearGradientBrush x:Key="Glow" StartPoint="0,0" EndPoint="1,0">
      <GradientStop Color="#ff3d9a" Offset="0"/><GradientStop Color="#ff8a3d" Offset="1"/>
    </LinearGradientBrush>
    <Style x:Key="BarThumb" TargetType="Thumb">
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Thumb"><Border CornerRadius="4" Background="#6a4aa6" Margin="2"/></ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="BarPage" TargetType="RepeatButton">
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RepeatButton"><Border Background="Transparent"/></ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="12"/><Setter Property="MinWidth" Value="12"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ScrollBar">
        <Border Background="#1cffffff" CornerRadius="6">
          <Track x:Name="PART_Track" IsDirectionReversed="True">
            <Track.DecreaseRepeatButton><RepeatButton Style="{StaticResource BarPage}" Command="ScrollBar.PageUpCommand"/></Track.DecreaseRepeatButton>
            <Track.Thumb><Thumb Style="{StaticResource BarThumb}"/></Track.Thumb>
            <Track.IncreaseRepeatButton><RepeatButton Style="{StaticResource BarPage}" Command="ScrollBar.PageDownCommand"/></Track.IncreaseRepeatButton>
          </Track></Border></ControlTemplate></Setter.Value></Setter>
      <Style.Triggers>
        <Trigger Property="Orientation" Value="Horizontal">
          <Setter Property="Width" Value="Auto"/><Setter Property="MinWidth" Value="0"/><Setter Property="Height" Value="12"/><Setter Property="MinHeight" Value="12"/>
          <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ScrollBar">
            <Border Background="#1cffffff" CornerRadius="6">
              <Track x:Name="PART_Track">
                <Track.DecreaseRepeatButton><RepeatButton Style="{StaticResource BarPage}" Command="ScrollBar.PageLeftCommand"/></Track.DecreaseRepeatButton>
                <Track.Thumb><Thumb Style="{StaticResource BarThumb}"/></Track.Thumb>
                <Track.IncreaseRepeatButton><RepeatButton Style="{StaticResource BarPage}" Command="ScrollBar.PageRightCommand"/></Track.IncreaseRepeatButton>
              </Track></Border></ControlTemplate></Setter.Value></Setter>
        </Trigger>
      </Style.Triggers>
    </Style>
    <Style x:Key="Card" TargetType="Border">
      <Setter Property="CornerRadius" Value="14"/><Setter Property="Background" Value="#e6120a26"/>
      <Setter Property="BorderBrush" Value="#44c9a6ff"/><Setter Property="BorderThickness" Value="1"/><Setter Property="Padding" Value="18,14,18,12"/>
    </Style>
    <Style x:Key="Head" TargetType="TextBlock">
      <Setter Property="FontSize" Value="11"/><Setter Property="FontWeight" Value="Bold"/><Setter Property="Foreground" Value="#ff8ac0"/><Setter Property="Margin" Value="0,0,0,6"/>
    </Style>
    <Style x:Key="Pill" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#cdbdf0"/><Setter Property="Margin" Value="0,0,8,8"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="b" CornerRadius="10" Background="#1e1338" BorderBrush="#4a2f7a" BorderThickness="1" Padding="13,8">
          <StackPanel><TextBlock x:Name="t" Text="{TemplateBinding Content}" FontWeight="SemiBold" FontSize="13.5"/>
            <TextBlock Text="{TemplateBinding Tag}" FontSize="11" Opacity="0.75" Margin="0,2,0,0"/></StackPanel>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#ff5ea8"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="{StaticResource Glow}"/>
            <Setter TargetName="b" Property="BorderBrush" Value="#ffb27a"/><Setter Property="Foreground" Value="#ffffff"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Chip" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#d8caf5"/><Setter Property="Margin" Value="0,0,6,6"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FontSize" Value="12"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="b" CornerRadius="8" Background="#241643" BorderBrush="#4a2f7a" BorderThickness="1" Padding="8,4,8,5">
          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#ff5ea8"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="{StaticResource Glow}"/>
            <Setter TargetName="b" Property="BorderBrush" Value="#ffb27a"/><Setter Property="Foreground" Value="#ffffff"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.4"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Switch" TargetType="CheckBox">
      <Setter Property="Foreground" Value="#f2eaff"/><Setter Property="Margin" Value="0,0,0,10"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
        <Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
          <Border x:Name="track" Width="42" Height="22" CornerRadius="11" Background="#2a1b4d" BorderBrush="#4a2f7a" BorderThickness="1" VerticalAlignment="Top" Margin="0,2,12,0">
            <Ellipse x:Name="thumb" Width="14" Height="14" Fill="#9d8ac7" HorizontalAlignment="Left" Margin="3,0,3,0"/></Border>
          <StackPanel Grid.Column="1"><TextBlock Text="{TemplateBinding Content}" FontSize="13.5" FontWeight="SemiBold"/>
            <TextBlock Text="{TemplateBinding Tag}" FontSize="11" Opacity="0.7" TextWrapping="Wrap" Margin="0,2,0,0"/></StackPanel></Grid>
        <ControlTemplate.Triggers>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="track" Property="Background" Value="{StaticResource Glow}"/>
            <Setter TargetName="thumb" Property="HorizontalAlignment" Value="Right"/><Setter TargetName="thumb" Property="Fill" Value="#ffffff"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Tab" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#e6dcff"/><Setter Property="Margin" Value="0,0,8,0"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FontSize" Value="13"/><Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="b" CornerRadius="10" Background="#c00c0719" BorderBrush="#55ffffff" BorderThickness="1" Padding="20,8">
          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#ff8ac0"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="{StaticResource Glow}"/>
            <Setter TargetName="b" Property="BorderBrush" Value="#ffb27a"/><Setter Property="Foreground" Value="#ffffff"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Quiet" TargetType="Button">
      <Setter Property="Foreground" Value="#f2eaff"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,6,6"/><Setter Property="FontSize" Value="12"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" CornerRadius="9" Background="#1e1338" BorderBrush="#4a2f7a" BorderThickness="1" Padding="11,7">
          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#ff5ea8"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.45"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Ghost" TargetType="Button">
      <Setter Property="Foreground" Value="#f6e9ff"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="6,0,0,0"/><Setter Property="FontSize" Value="11.5"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" CornerRadius="8" Background="#990c0719" BorderBrush="#55ffffff" BorderThickness="1" Padding="10,5">
          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#ff8ac0"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.45"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Go" TargetType="Button">
      <Setter Property="Foreground" Value="#ffffff"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FontSize" Value="17"/><Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" CornerRadius="12" Background="{StaticResource Glow}" Padding="34,13">
          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.88"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.4"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
    <!-- The window's own two buttons (it has no frame of Windows'). -->
    <Style x:Key="Frame" TargetType="Button">
      <Setter Property="Width" Value="38"/><Setter Property="Height" Value="28"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Focusable" Value="False"/>
      <Setter Property="Tag" Value="#33ffffff"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" CornerRadius="8" Background="#660c0719">
          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="{Binding Tag, RelativeSource={RelativeSource TemplatedParent}}"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
  </Window.Resources>
  <Grid x:Name="Root" Width="1440" Height="960" Background="#0c0719" ClipToBounds="True">
    <Grid.RowDefinitions><RowDefinition Height="222"/><RowDefinition Height="*"/><RowDefinition Height="96"/></Grid.RowDefinitions>
    <!-- The backdrop: the drawn one (filled in below), or a picture of the owner's own. -->
    <Viewbox x:Name="SceneBox" Grid.RowSpan="3" Stretch="UniformToFill" VerticalAlignment="Top">
      <Canvas x:Name="Scene" Width="1440" Height="920" ClipToBounds="True"/>
    </Viewbox>
    <Image x:Name="Photo" Grid.RowSpan="3" Stretch="UniformToFill" Visibility="Collapsed"/>
    <Rectangle x:Name="PhotoShade" Visibility="Collapsed">
      <Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
        <GradientStop Color="#b00b0726" Offset="0"/><GradientStop Color="#500b0726" Offset="0.3"/><GradientStop Color="#000b0726" Offset="0.55"/>
      </LinearGradientBrush></Rectangle.Fill>
    </Rectangle>
    <!-- What is under the controls is dimmed, so that they read. -->
    <Rectangle x:Name="Dim" Grid.Row="1" Grid.RowSpan="2">
      <Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
        <GradientStop Color="#000c0719" Offset="0"/><GradientStop Color="#990c0719" Offset="0.1"/><GradientStop Color="#d00c0719" Offset="0.5"/><GradientStop Color="#f00c0719" Offset="1"/>
      </LinearGradientBrush></Rectangle.Fill>
    </Rectangle>
    <Grid>
      <TextBlock Margin="40,34,0,0" Text="VIctory" FontSize="58" FontWeight="Black" Foreground="#ffffff" HorizontalAlignment="Left" VerticalAlignment="Top">
        <TextBlock.Effect><DropShadowEffect Color="#ff3d9a" BlurRadius="26" ShadowDepth="0" Opacity="0.9"/></TextBlock.Effect></TextBlock>
      <TextBlock x:Name="Sub" Margin="44,110,0,0" FontSize="14" Foreground="#f6d7ff" HorizontalAlignment="Left" VerticalAlignment="Top">
        <TextBlock.Effect><DropShadowEffect Color="#0b0726" BlurRadius="6" ShadowDepth="0" Opacity="0.9"/></TextBlock.Effect></TextBlock>
      <!-- The two tabs: the title's settings and start, and the forks side by side. -->
      <StackPanel Orientation="Horizontal" HorizontalAlignment="Left" VerticalAlignment="Bottom" Margin="42,0,0,12">
        <RadioButton x:Name="TabGuidePick" GroupName="tab" Style="{StaticResource Tab}"/>
        <RadioButton x:Name="TabPlayPick" GroupName="tab" Style="{StaticResource Tab}" IsChecked="True"/>
        <RadioButton x:Name="TabForksPick" GroupName="tab" Style="{StaticResource Tab}"/>
        <RadioButton x:Name="TabSavesPick" GroupName="tab" Style="{StaticResource Tab}"/>
        <RadioButton x:Name="TabPcPick" GroupName="tab" Style="{StaticResource Tab}"/>
        <RadioButton x:Name="TabHistoryPick" GroupName="tab" Style="{StaticResource Tab}"/>
      </StackPanel>
      <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,12,14,0">
        <Button x:Name="SelfUpdate" Style="{StaticResource Ghost}" Visibility="Collapsed" Foreground="#ffd166" FontWeight="Bold" Margin="0,0,14,0"/>
        <Button x:Name="LangDe" Style="{StaticResource Ghost}" Content="Deutsch"/>
        <Button x:Name="LangEn" Style="{StaticResource Ghost}" Content="English" Margin="6,0,14,0"/>
        <Button x:Name="BgPick" Style="{StaticResource Ghost}"/>
        <Button x:Name="BgReset" Style="{StaticResource Ghost}"/>
        <Button x:Name="WinMin" Style="{StaticResource Frame}" Margin="18,0,0,0">
          <Path Data="M0,0 H12" Stroke="#f6e9ff" StrokeThickness="1.6" StrokeStartLineCap="Round" StrokeEndLineCap="Round" Margin="0,8,0,0"/></Button>
        <Button x:Name="WinClose" Style="{StaticResource Frame}" Tag="#f0ff3d6a" Margin="4,0,0,0">
          <Path Data="M0,0 L10,10 M10,0 L0,10" Stroke="#f6e9ff" StrokeThickness="1.6" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/></Button>
      </StackPanel>
    </Grid>
    <!-- (No bar of its own: its content is as high as the room it has, and the box of lines takes
         what the settings leave.) -->
    <ScrollViewer x:Name="TabPlay" Grid.Row="1" Margin="24,6,24,4" VerticalScrollBarVisibility="Disabled" HorizontalScrollBarVisibility="Disabled" Focusable="False">
      <Grid>
        <Grid.ColumnDefinitions><ColumnDefinition Width="440*" MinWidth="330"/><ColumnDefinition Width="16"/><ColumnDefinition Width="524*" MinWidth="400"/><ColumnDefinition Width="16"/><ColumnDefinition Width="396*" MinWidth="300"/></Grid.ColumnDefinitions>
        <Border Style="{StaticResource Card}">
          <Grid>
            <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/>
              <RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
            <TextBlock x:Name="HGame" Style="{StaticResource Head}"/>
            <StackPanel Grid.Row="1" Margin="0,0,0,10">
              <Grid Margin="0,0,0,8"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                <TextBox x:Name="Exe" Background="#1a1030" Foreground="#f2eaff" BorderBrush="#4a2f7a" Padding="8,6" FontSize="12" VerticalContentAlignment="Center"/>
                <Button x:Name="Browse" Grid.Column="1" Style="{StaticResource Quiet}" Content="…" Margin="8,0,0,0" Width="44"/></Grid>
              <TextBlock x:Name="HRuntime" Style="{StaticResource Head}"/>
              <Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                <TextBox x:Name="Runtime" Background="#1a1030" Foreground="#f2eaff" BorderBrush="#4a2f7a" Padding="8,6" FontSize="12" VerticalContentAlignment="Center"/>
                <Button x:Name="BrowseRuntime" Grid.Column="1" Style="{StaticResource Quiet}" Content="…" Margin="8,0,0,0" Width="44"/></Grid>
            </StackPanel>
            <TextBlock x:Name="HProfile" Grid.Row="2" Style="{StaticResource Head}"/>
            <UniformGrid Grid.Row="3" Columns="2" Margin="0,0,-8,6">
              <RadioButton x:Name="P4k" GroupName="p" Style="{StaticResource Pill}"/>
              <RadioButton x:Name="PSmall" GroupName="p" Style="{StaticResource Pill}"/>
              <RadioButton x:Name="PS" GroupName="p" Style="{StaticResource Pill}"/>
              <RadioButton x:Name="PCustom" GroupName="p" Style="{StaticResource Pill}"/>
            </UniformGrid>
            <TextBlock x:Name="HPrep" Grid.Row="4" Style="{StaticResource Head}"/>
            <TextBlock x:Name="ReadyMore" Grid.Row="4" HorizontalAlignment="Right" VerticalAlignment="Center" FontSize="11" Foreground="#c9a6ff" Cursor="Hand"/>
            <TextBlock x:Name="Ready" Grid.Row="5" FontSize="12" TextWrapping="Wrap" Margin="0,0,0,10" Opacity="0.92"/>
            <StackPanel Grid.Row="6">
            <StackPanel Orientation="Horizontal" Margin="0,0,0,8">
              <TextBlock x:Name="LoadSay" FontSize="12" Opacity="0.7" VerticalAlignment="Center" Margin="0,0,8,0"/>
              <RadioButton x:Name="LoadFull" GroupName="load" Style="{StaticResource Chip}" Tag="full"/>
              <RadioButton x:Name="LoadGentle" GroupName="load" Style="{StaticResource Chip}" Tag="gentle"/>
              <RadioButton x:Name="LoadBackground" GroupName="load" Style="{StaticResource Chip}" Tag="background"/>
            </StackPanel>
            <WrapPanel Margin="0,0,-6,0">
              <Button x:Name="All" Style="{StaticResource Quiet}"/>
              <Button x:Name="Shaders" Style="{StaticResource Quiet}"/>
              <Button x:Name="Warm" Style="{StaticResource Quiet}"/>
              <Button x:Name="Clear" Style="{StaticResource Quiet}"/>
              <Button x:Name="Verify" Style="{StaticResource Quiet}"/>
              <Button x:Name="Accept" Style="{StaticResource Quiet}" Visibility="Collapsed"/>
              <Button x:Name="Stop" Style="{StaticResource Quiet}" IsEnabled="False"/>
            </WrapPanel>
            </StackPanel>
            <!-- How far the step that runs is: what it is and how much of it, and the bar. -->
            <StackPanel x:Name="Prog" Grid.Row="7" Margin="0,4,0,6" Visibility="Collapsed">
              <DockPanel Margin="0,0,0,5">
                <TextBlock x:Name="ProgNote" DockPanel.Dock="Right" FontSize="11.5" Foreground="#ffb27a" Margin="10,0,0,0"/>
                <TextBlock x:Name="ProgText" FontSize="12" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
              </DockPanel>
              <Border Height="10" CornerRadius="5" Background="#1a1030" BorderBrush="#4a2f7a" BorderThickness="1" ClipToBounds="True">
                <Grid x:Name="ProgTrack" ClipToBounds="True">
                  <Border x:Name="ProgFill" HorizontalAlignment="Left" Width="0" CornerRadius="4" Background="{StaticResource Glow}">
                    <Border.RenderTransform><TranslateTransform/></Border.RenderTransform>
                  </Border>
                </Grid>
              </Border>
            </StackPanel>
            <!-- The lines of the steps. They take the room that is left and never ask for more (a
                 canvas asks for none, the box is as large as the canvas): however many lines there
                 are, only the box scrolls, not the settings around it. -->
            <Border Grid.Row="8" CornerRadius="10" Background="#0c0719" BorderBrush="#2f1f52" BorderThickness="1" Margin="0,4,0,0">
              <Canvas x:Name="OutRoom" MinHeight="40" ClipToBounds="True">
                <TextBox x:Name="Out" Width="{Binding ActualWidth, ElementName=OutRoom}" Height="{Binding ActualHeight, ElementName=OutRoom}"
                         Background="Transparent" Foreground="#bfb0e6" BorderThickness="0" FontFamily="Consolas" FontSize="11.5" IsReadOnly="True"
                         TextWrapping="NoWrap" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Auto" Padding="10">
                  <!-- (The corner between its two bars is not Windows' grey.) -->
                  <TextBox.Resources><SolidColorBrush x:Key="{x:Static SystemColors.ControlBrushKey}" Color="Transparent"/></TextBox.Resources>
                </TextBox></Canvas></Border>
          </Grid>
        </Border>
        <Border Grid.Column="2" Style="{StaticResource Card}">
          <StackPanel>
            <TextBlock x:Name="HPicture" Style="{StaticResource Head}"/>
            <StackPanel x:Name="RowOutput"/>
            <StackPanel x:Name="RowScale"/>
            <StackPanel x:Name="RowUpscaler"/>
            <StackPanel x:Name="RowRate"/>
            <StackPanel x:Name="RowWindow"/>
            <StackPanel x:Name="RowDlss"/>
            <StackPanel x:Name="RowFg"/>
            <TextBlock x:Name="NoDlss" FontSize="11" Opacity="0.6" TextWrapping="Wrap" Margin="0,2,0,0"/>
          </StackPanel>
        </Border>
        <Border Grid.Column="4" Style="{StaticResource Card}">
          <StackPanel>
            <TextBlock x:Name="HLight" Style="{StaticResource Head}"/>
            <CheckBox x:Name="Rt" Style="{StaticResource Switch}"/>
            <StackPanel x:Name="RowAmbient"/>
            <StackPanel x:Name="RowAir"/>
            <TextBlock x:Name="HSession" Style="{StaticResource Head}" Margin="0,8,0,8"/>
            <CheckBox x:Name="Panel" Style="{StaticResource Switch}"/>
            <CheckBox x:Name="Log" Style="{StaticResource Switch}"/>
            <CheckBox x:Name="Safe" Style="{StaticResource Switch}"/>
            <TextBlock x:Name="HSave" Style="{StaticResource Head}" Margin="0,4,0,8"/>
            <WrapPanel x:Name="Saves"/>
            <TextBlock x:Name="SaveNote" FontSize="11" Opacity="0.7" TextWrapping="Wrap"/>
          </StackPanel>
        </Border>
      </Grid>
    </ScrollViewer>
    <!-- The saves: the fork's own and those the launcher keeps (launcher-saves.ps1 fills it). -->
    <Grid x:Name="TabSaves" Grid.Row="1" Margin="24,6,24,4" Visibility="Collapsed">
      <Grid.ColumnDefinitions><ColumnDefinition Width="740*" MinWidth="380"/><ColumnDefinition Width="16"/><ColumnDefinition Width="636*" MinWidth="340"/></Grid.ColumnDefinitions>
      <Border Style="{StaticResource Card}">
        <DockPanel>
          <DockPanel DockPanel.Dock="Top">
            <StackPanel DockPanel.Dock="Right" Orientation="Horizontal">
              <Button x:Name="SNew" Style="{StaticResource Quiet}" Margin="6,0,0,6"/>
              <Button x:Name="SFolder" Style="{StaticResource Quiet}" Margin="6,0,0,6"/>
            </StackPanel>
            <TextBlock x:Name="HSaves" Style="{StaticResource Head}" VerticalAlignment="Center"/>
          </DockPanel>
          <TextBlock x:Name="SavesSay" DockPanel.Dock="Top" FontSize="12" Opacity="0.75" TextWrapping="Wrap" Margin="0,0,0,12"/>
          <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Focusable="False">
            <StackPanel x:Name="SList" Margin="0,0,12,0"/>
          </ScrollViewer>
        </DockPanel>
      </Border>
      <Border Grid.Column="2" Style="{StaticResource Card}">
        <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Focusable="False">
          <StackPanel x:Name="SDetail" Margin="0,0,12,0"/>
        </ScrollViewer>
      </Border>
    </Grid>
    <!-- What was done, newest first (launcher-history.ps1 fills it). -->
    <Grid x:Name="TabHistory" Grid.Row="1" Margin="24,6,24,4" Visibility="Collapsed">
      <Border Style="{StaticResource Card}" MaxWidth="1120">
        <DockPanel>
          <DockPanel DockPanel.Dock="Top" Margin="0,0,0,6">
            <Button x:Name="HClear" DockPanel.Dock="Right" Style="{StaticResource Quiet}" Margin="6,0,0,0"/>
            <TextBlock x:Name="HHistory" Style="{StaticResource Head}" VerticalAlignment="Center"/>
          </DockPanel>
          <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Focusable="False">
            <StackPanel x:Name="HList" Margin="0,0,12,0"/>
          </ScrollViewer>
        </DockPanel>
      </Border>
    </Grid>
    <!-- For someone new: the steps to the running game, in order (launcher-guide.ps1 fills it). -->
    <Grid x:Name="TabGuide" Grid.Row="1" Margin="24,6,24,4" Visibility="Collapsed">
      <Border Style="{StaticResource Card}" MaxWidth="1000" Padding="28,20,28,18">
        <DockPanel>
          <TextBlock x:Name="HGuide" DockPanel.Dock="Top" Style="{StaticResource Head}"/>
          <TextBlock x:Name="GuideIntro" DockPanel.Dock="Top" FontSize="13" TextWrapping="Wrap" Opacity="0.9" Margin="0,0,0,16"/>
          <TextBlock x:Name="GuideNote" DockPanel.Dock="Bottom" FontSize="11" Opacity="0.6" TextWrapping="Wrap" Margin="0,10,0,0"/>
          <StackPanel x:Name="GuideSteps"/>
        </DockPanel>
      </Border>
    </Grid>
    <!-- The third tab: what this computer has and what it is likely to manage (launcher-pc.ps1 fills it). -->
    <Grid x:Name="TabPc" Grid.Row="1" Margin="24,6,24,4" Visibility="Collapsed">
      <Grid.ColumnDefinitions><ColumnDefinition Width="640*" MinWidth="360"/><ColumnDefinition Width="16"/><ColumnDefinition Width="736*" MinWidth="380"/></Grid.ColumnDefinitions>
      <Border Style="{StaticResource Card}">
        <DockPanel>
          <TextBlock x:Name="HPc" DockPanel.Dock="Top" Style="{StaticResource Head}"/>
          <StackPanel DockPanel.Dock="Bottom" Orientation="Horizontal" Margin="0,8,0,0">
            <Button x:Name="PcAgain" Style="{StaticResource Quiet}" Margin="0"/>
            <TextBlock x:Name="PcWhen" VerticalAlignment="Center" Margin="12,0,0,0" FontSize="11" Opacity="0.55"/>
          </StackPanel>
          <StackPanel x:Name="PcFacts"/>
        </DockPanel>
      </Border>
      <Border Grid.Column="2" Style="{StaticResource Card}">
        <DockPanel>
          <TextBlock x:Name="HAdvice" DockPanel.Dock="Top" Style="{StaticResource Head}"/>
          <TextBlock x:Name="PcBasis" DockPanel.Dock="Bottom" FontSize="11" Opacity="0.6" TextWrapping="Wrap" Margin="0,10,0,0"/>
          <Button x:Name="PcApply" DockPanel.Dock="Bottom" Style="{StaticResource Go}" HorizontalAlignment="Left" FontSize="14" Margin="0,12,0,0"/>
          <StackPanel x:Name="PcAdvice"/>
        </DockPanel>
      </Border>
    </Grid>
    <!-- The second tab: the forks (launcher-forks.ps1 fills it). -->
    <Grid x:Name="TabForks" Grid.Row="1" Margin="24,6,24,4" Visibility="Collapsed">
      <Grid.ColumnDefinitions><ColumnDefinition Width="800*" MinWidth="400"/><ColumnDefinition Width="16"/><ColumnDefinition Width="576*" MinWidth="320"/></Grid.ColumnDefinitions>
      <Border Style="{StaticResource Card}">
        <Grid>
          <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
          <DockPanel>
            <StackPanel DockPanel.Dock="Right" Orientation="Horizontal">
              <Button x:Name="FReload" Style="{StaticResource Quiet}" Margin="6,0,0,6"/>
              <Button x:Name="FCheck" Style="{StaticResource Quiet}" Margin="6,0,0,6"/>
            </StackPanel>
            <TextBlock x:Name="HForks" Style="{StaticResource Head}" VerticalAlignment="Center"/>
          </DockPanel>
          <Grid Grid.Row="1" Margin="0,0,0,10"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBox x:Name="FLink" Background="#1a1030" Foreground="#f2eaff" BorderBrush="#4a2f7a" Padding="8,6" FontSize="12" VerticalContentAlignment="Center"/>
            <TextBlock x:Name="FLinkHint" IsHitTestVisible="False" Margin="11,0,0,0" VerticalAlignment="Center" FontSize="12" Opacity="0.45"/>
            <Button x:Name="FAdd" Grid.Column="1" Style="{StaticResource Quiet}" Margin="8,0,0,0"/>
            <Button x:Name="FAddFolder" Grid.Column="2" Style="{StaticResource Quiet}" Margin="6,0,0,0"/>
          </Grid>
          <Border x:Name="FHead" Grid.Row="2" Padding="11,0,23,4"/>
          <ScrollViewer x:Name="FScroll" Grid.Row="3" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Focusable="False">
            <StackPanel x:Name="FList" Margin="0,0,12,0"/>
          </ScrollViewer>
          <TextBlock x:Name="FSource" Grid.Row="4" FontSize="11" Opacity="0.6" TextWrapping="Wrap" Margin="0,8,0,8"/>
          <DockPanel Grid.Row="5" Margin="0,0,0,8">
            <TextBlock x:Name="HTools" Style="{StaticResource Head}" VerticalAlignment="Center" Margin="0,0,12,0" MinWidth="150"/>
            <Button x:Name="FTools" DockPanel.Dock="Right" Style="{StaticResource Quiet}" Margin="8,0,0,0" Visibility="Collapsed"/>
            <TextBlock x:Name="FToolsText" FontSize="12" TextWrapping="Wrap" VerticalAlignment="Center"/>
          </DockPanel>
          <DockPanel Grid.Row="6">
            <TextBlock x:Name="HInstall" Style="{StaticResource Head}" VerticalAlignment="Center" Margin="0,0,12,0" MinWidth="150"/>
            <Button x:Name="FDirPick" DockPanel.Dock="Right" Style="{StaticResource Quiet}" Content="…" Margin="8,0,0,0" Width="44"/>
            <TextBox x:Name="FDir" Background="#1a1030" Foreground="#f2eaff" BorderBrush="#4a2f7a" Padding="8,6" FontSize="12" VerticalContentAlignment="Center"/>
          </DockPanel>
        </Grid>
      </Border>
      <Grid Grid.Column="2">
        <Grid.RowDefinitions><RowDefinition Height="*"/><RowDefinition Height="12"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
        <Border Style="{StaticResource Card}">
          <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Focusable="False">
            <StackPanel x:Name="FDetail" Margin="0,0,12,0"/>
          </ScrollViewer>
        </Border>
        <Border Grid.Row="2" Style="{StaticResource Card}" Padding="14,10,14,10">
          <StackPanel>
            <StackPanel x:Name="Prog2" Margin="0,0,0,8" Visibility="Collapsed">
              <DockPanel Margin="0,0,0,5">
                <TextBlock x:Name="ProgNote2" DockPanel.Dock="Right" FontSize="11.5" Foreground="#ffb27a" Margin="10,0,0,0"/>
                <TextBlock x:Name="ProgText2" FontSize="12" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
              </DockPanel>
              <Border Height="10" CornerRadius="5" Background="#1a1030" BorderBrush="#4a2f7a" BorderThickness="1" ClipToBounds="True">
                <Grid x:Name="ProgTrack2" ClipToBounds="True">
                  <Border x:Name="ProgFill2" HorizontalAlignment="Left" Width="0" CornerRadius="4" Background="{StaticResource Glow}">
                    <Border.RenderTransform><TranslateTransform/></Border.RenderTransform>
                  </Border>
                </Grid>
              </Border>
            </StackPanel>
            <DockPanel>
              <Button x:Name="Stop2" DockPanel.Dock="Right" Style="{StaticResource Quiet}" VerticalAlignment="Top" Margin="8,0,0,0" IsEnabled="False"/>
              <Border CornerRadius="10" Background="#0c0719" BorderBrush="#2f1f52" BorderThickness="1" Height="112">
                <TextBox x:Name="Out2" Background="Transparent" Foreground="#bfb0e6" BorderThickness="0" FontFamily="Consolas" FontSize="11.5" IsReadOnly="True"
                         TextWrapping="NoWrap" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Auto" Padding="10">
                  <TextBox.Resources><SolidColorBrush x:Key="{x:Static SystemColors.ControlBrushKey}" Color="Transparent"/></TextBox.Resources>
                </TextBox></Border>
            </DockPanel>
          </StackPanel>
        </Border>
      </Grid>
    </Grid>
    <Grid Grid.Row="2" Margin="28,6,28,14">
      <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
      <StackPanel VerticalAlignment="Center" Margin="0,0,24,0">
        <TextBlock x:Name="Summary" FontSize="13.5" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
        <TextBlock x:Name="Cmd" FontFamily="Consolas" FontSize="11" Foreground="#cdbdf0" TextWrapping="Wrap" MaxHeight="28" TextTrimming="CharacterEllipsis" Margin="0,3,0,3"/>
        <TextBlock x:Name="Foot" FontSize="11" Opacity="0.6" TextTrimming="CharacterEllipsis"/>
      </StackPanel>
      <StackPanel Grid.Column="1" VerticalAlignment="Center">
        <Button x:Name="Start" Style="{StaticResource Go}"/>
        <StackPanel Orientation="Horizontal" HorizontalAlignment="Center" Margin="0,4,0,0">
          <TextBlock x:Name="Running" FontSize="11" Opacity="0.75" VerticalAlignment="Center" Visibility="Collapsed"/>
          <TextBlock x:Name="EndRuntime" FontSize="11" Foreground="#ff8ac0" Cursor="Hand" TextDecorations="Underline" VerticalAlignment="Center" Margin="8,0,0,0" Visibility="Collapsed"/>
        </StackPanel>
      </StackPanel>
    </Grid>
    <!-- Over everything while a question is asked (Show-Ask). -->
    <Rectangle x:Name="Shade" Grid.RowSpan="3" Fill="#b8080412" Visibility="Collapsed"/>
    <!-- The window's edge. -->
    <Border Grid.RowSpan="3" CornerRadius="16" BorderBrush="#66c9a6ff" BorderThickness="1" IsHitTestVisible="False"/>
  </Grid>
</Window>
'@
$window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$ui = @{}
foreach ($n in 'TabSavesPick', 'TabSaves', 'HSaves', 'SNew', 'SFolder', 'SavesSay', 'SList', 'SDetail', 'TabHistoryPick', 'TabHistory', 'HHistory', 'HClear', 'HList', 'Shade', 'TabGuidePick', 'TabGuide', 'HGuide', 'GuideIntro', 'GuideNote', 'GuideSteps', 'TabPcPick', 'TabPc', 'HPc', 'PcAgain', 'PcFacts', 'HAdvice', 'PcBasis', 'PcApply', 'PcAdvice', 'RowDlss', 'RowFg', 'TabPlayPick', 'TabForksPick', 'TabPlay', 'TabForks', 'HSave', 'Saves', 'SaveNote', 'FReload', 'FCheck', 'HForks', 'FLink', 'FLinkHint', 'FAdd', 'FAddFolder', 'FHead', 'FScroll', 'FList', 'FSource',
    'HTools', 'FTools', 'FToolsText', 'HInstall', 'FDirPick', 'FDir', 'FDetail', 'Prog2', 'ProgNote2', 'ProgText2', 'ProgTrack2', 'ProgFill2', 'Stop2', 'Out2',
    'HRuntime', 'Runtime', 'BrowseRuntime', 'Verify', 'Accept', 'WinMin', 'WinClose', 'Prog', 'ProgNote', 'ProgText', 'ProgTrack', 'ProgFill', 'LangDe', 'LangEn', 'HGame', 'HProfile', 'HPrep', 'HPicture', 'HLight', 'HSession', 'NoDlss', 'Root', 'SceneBox', 'Scene', 'Photo', 'PhotoShade', 'Sub', 'BgPick', 'BgReset', 'Exe', 'Browse', 'P4k', 'PSmall', 'PS', 'PCustom', 'Ready', 'All', 'Shaders', 'Warm', 'Clear', 'Stop', 'Out',
    'RowOutput', 'RowScale', 'RowUpscaler', 'RowRate', 'RowWindow', 'Rt', 'RowAmbient', 'RowAir', 'Panel', 'Log', 'Safe', 'Summary', 'Cmd', 'Foot', 'Start', 'Running') { $ui[$n] = $window.FindName($n) }

# The window is as large as its content and stands in the middle of the primary screen's free
# area (a little room is left around it); on a desktop with less room the content is made
# smaller and the settings scroll.
$area = [Windows.SystemParameters]::WorkArea
$room = if ($ShotSize -match '^(\d+)x(\d+)$') { [double]$matches[1], [double]$matches[2] } else { ($area.Width - 16), ($area.Height - 40) }
# (Where there is less room than it is large, all of it is drawn smaller: nothing is cut off and
# nothing but the box of lines scrolls.)
$script:scale = [math]::Min(1.0, [math]::Min($room[0] / $ui.Root.Width, $room[1] / $ui.Root.Height))
if ($script:scale -lt 1 -and -not $Shot) { $ui.Root.LayoutTransform = New-Object Windows.Media.ScaleTransform $script:scale, $script:scale }
$window.Left = $area.Left + [math]::Max(0, [math]::Floor(($area.Width - $ui.Root.Width * $script:scale) / 2))
$window.Top = $area.Top + [math]::Max(0, [math]::Floor(($area.Height - $ui.Root.Height * $script:scale) / 2))
# Its own frame: round corners, moved by the part above the cards, its two buttons; the symbol of
# the program that runs it, if that was built (build.ps1).
$ui.Root.Clip = New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect 0, 0, $ui.Root.Width, $ui.Root.Height), 16, 16
$ui.Root.Add_MouseLeftButtonDown({ param($from, $e) if ($e.GetPosition($ui.Root).Y -lt 222) { try { $window.DragMove() } catch { } } })
# (An error in what the window calls, a click or the timer, is written to its lines: run by the
# program and not by PowerShell's own window, it would end the program otherwise.)
$window.Dispatcher.add_UnhandledException({ param($from, $e) $e.Handled = $true; try { Say "! $($e.Exception.Message)" } catch { } })
$ui.WinMin.Add_Click({ $window.WindowState = 'Minimized' })
# (Back in the window, from a script of a fork's that ran in its own for instance: what the Forks
# tab says of the projects is looked up anew.)
$window.Add_Activated({ if ($script:tab -eq 'forks' -and -not $ui.Stop.IsEnabled -and -not $ui.FDetail.IsKeyboardFocusWithin) { Show-Forks; Show-Fork } })
$ui.WinClose.Add_Click({ $window.Close() })
$symbol = @((Join-Path $PSScriptRoot 'launcher.ico'), (Join-Path (Split-Path $PSScriptRoot) 'target\launcher\launcher.ico')) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if ($symbol) { try { $window.Icon = [Windows.Media.Imaging.BitmapFrame]::Create((New-Object Uri $symbol)) } catch { } }

# The primary screen in its own pixels, for "Screen" (the runtime's window is fitted to it).
$screen = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds; $screen = "$($screen.Width)x$($screen.Height)"

# ---- The backdrop: a city by the sea at sunset, drawn (nothing loaded, nothing of anyone's). ----
function Get-Brush($colour) { $b = New-Object Windows.Media.SolidColorBrush ([Windows.Media.ColorConverter]::ConvertFromString($colour)); $b.Freeze(); $b }
function New-Fade($stops, [switch]$Across, [switch]$Round) {
    $b = if ($Round) { New-Object Windows.Media.RadialGradientBrush } else { New-Object Windows.Media.LinearGradientBrush }
    if (-not $Round) { $b.StartPoint = New-Object Windows.Point 0, 0; $b.EndPoint = if ($Across) { New-Object Windows.Point 1, 0 } else { New-Object Windows.Point 0, 1 } }
    for ($i = 0; $i -lt $stops.Count; $i += 2) {
        $stop = New-Object Windows.Media.GradientStop
        $stop.Color = [Windows.Media.ColorConverter]::ConvertFromString($stops[$i]); $stop.Offset = $stops[$i + 1]
        $b.GradientStops.Add($stop)
    }
    $b.Freeze(); $b
}
function Fmt([string]$form, [object[]]$values) { [string]::Format($inv, $form, $values) }
function Add-Shape($data, $fill, $opacity = 1.0, $stroke = $null, $thickness = 0) {
    $p = New-Object Windows.Shapes.Path
    $p.Data = [Windows.Media.Geometry]::Parse($data); $p.Opacity = $opacity
    if ($fill) { $p.Fill = $fill }
    if ($stroke) { $p.Stroke = $stroke; $p.StrokeThickness = $thickness; $p.StrokeStartLineCap = 'Round'; $p.StrokeEndLineCap = 'Round' }
    [void]$ui.Scene.Children.Add($p); $p
}
function Add-Box($x, $y, $w, $h, $fill, $opacity = 1.0, $radius = 0) {
    $r = New-Object Windows.Shapes.Rectangle
    $r.Width = $w; $r.Height = $h; $r.Fill = $fill; $r.Opacity = $opacity; $r.RadiusX = $radius; $r.RadiusY = $radius
    [Windows.Controls.Canvas]::SetLeft($r, $x); [Windows.Controls.Canvas]::SetTop($r, $y)
    [void]$ui.Scene.Children.Add($r); $r
}
function Add-Glow($shape, $colour, $radius) {
    $e = New-Object Windows.Media.Effects.DropShadowEffect
    $e.Color = [Windows.Media.ColorConverter]::ConvertFromString($colour); $e.BlurRadius = $radius; $e.ShadowDepth = 0; $e.Opacity = 1
    $shape.Effect = $e
}
# A palm: a trunk that leans, fronds that droop, their leaflets hanging (into the two lists of all palms).
function Add-Palm($x, $base, $h, $lean, $s) {
    $tx = $x + $lean; $ty = $base - $h; $w0 = 3.4 * $s; $w1 = 1.5 * $s; $mx = $x + $lean * 0.15; $my = $base - $h * 0.55
    [void]$script:palmFill.Append((Fmt 'M{0},{1} Q{2},{3} {4},{5} L{6},{5} Q{7},{3} {8},{1} z ' @(($x - $w0), $base, ($mx - $w0 * 0.8), $my, ($tx - $w1), $ty, ($tx + $w1), ($mx + $w0 * 0.8), ($x + $w0))))
    $long = 40 * $s
    foreach ($a in 205, 172, 140, 108, 72, 40, 8, -25) {
        $len = $long * (0.82 + 0.3 * $script:palmRnd.NextDouble()); $rad = $a * [math]::PI / 180
        $dx = [math]::Cos($rad); $dy = -[math]::Sin($rad)
        $cx = $tx + 0.5 * $len * $dx; $cy = $ty + 0.5 * $len * $dy - 0.22 * $len
        $ex = $tx + $len * $dx; $ey = $ty + $len * $dy + 0.45 * $len
        [void]$script:palmFill.Append((Fmt 'M{0},{1} Q{2},{3} {4},{5} Q{2},{6} {0},{1} z ' @($tx, $ty, $cx, $cy, $ex, $ey, ($cy + 0.2 * $len))))
        if ($s -gt 0.5) {
            foreach ($t in 0.3, 0.44, 0.58, 0.72, 0.86) {
                $u = 1 - $t; $px = $u * $u * $tx + 2 * $u * $t * $cx + $t * $t * $ex; $py = $u * $u * $ty + 2 * $u * $t * $cy + $t * $t * $ey
                $hang = 0.26 * $len * (1 - 0.45 * $t)
                [void]$script:palmLine.Append((Fmt 'M{0},{1} l{2},{3} ' @($px, $py, (0.3 * $dx * $hang), $hang)))
            }
        }
    }
    $nut = 2.6 * $s
    [void]$script:palmFill.Append((Fmt 'M{0},{1} a{2},{2} 0 1,0 {3},0 a{2},{2} 0 1,0 -{3},0 z ' @(($tx - $nut), $ty, $nut, (2 * $nut))))
}
function Build-Scene {
    $rnd = New-Object Random 1986; $script:palmRnd = New-Object Random 7
    $script:palmFill = New-Object Text.StringBuilder; $script:palmLine = New-Object Text.StringBuilder
    $hz = 192   # the horizon
    # The sky at dusk, a few stars, thin clouds.
    $null = Add-Box 0 0 1440 ($hz + 2) (New-Fade @('#0b0726', 0, '#22104e', 0.26, '#571c78', 0.5, '#ab2f80', 0.7, '#ee5470', 0.86, '#ffa450', 1))
    $s = New-Object Text.StringBuilder
    for ($i = 0; $i -lt 110; $i++) {
        $x = $rnd.Next(0, 1440); $y = $rnd.Next(4, 96)
        if ([math]::Abs($x - 990) -gt 175) { [void]$s.Append("M$x,$y h1.4v1.4h-1.4z ") }
    }
    $null = Add-Shape $s.ToString() (Get-Brush '#ffffff') 0.5
    # The sun, half set, striped.
    $glow = New-Object Windows.Shapes.Ellipse; $glow.Width = 660; $glow.Height = 660
    $glow.Fill = New-Fade @('#a0ffd27a', 0, '#50ff7a59', 0.42, '#00ff7a59', 1) -Round
    [Windows.Controls.Canvas]::SetLeft($glow, 990 - 330); [Windows.Controls.Canvas]::SetTop($glow, 128 - 330); [void]$ui.Scene.Children.Add($glow)
    $sun = New-Object Windows.Shapes.Ellipse; $sun.Width = 208; $sun.Height = 208
    $sun.Fill = New-Fade @('#fff6a8', 0, '#ffc44f', 0.34, '#ff6f61', 0.68, '#ff3d9a', 1)
    $sun.Clip = [Windows.Media.Geometry]::Parse('M0,0h208v96h-208z M0,101h208v12h-208z M0,119h208v10h-208z M0,136h208v8h-208z M0,152h208v6h-208z')
    [Windows.Controls.Canvas]::SetLeft($sun, 886); [Windows.Controls.Canvas]::SetTop($sun, 24); [void]$ui.Scene.Children.Add($sun)
    foreach ($cloud in @(560, 66, 470, 9, 'ff9ab8', '55'), @(800, 92, 400, 6, '2a0f4d', '99'), @(1060, 52, 330, 6, 'ffd0a0', '55'), @(90, 146, 560, 8, 'ff7aa8', '40'), @(1130, 138, 340, 6, '3a1466', '88')) {
        $e = New-Object Windows.Shapes.Ellipse; $e.Width = $cloud[2]; $e.Height = $cloud[3]
        $e.Fill = New-Fade @("#00$($cloud[4])", 0, "#$($cloud[5])$($cloud[4])", 0.5, "#00$($cloud[4])", 1) -Across
        [Windows.Controls.Canvas]::SetLeft($e, $cloud[0]); [Windows.Controls.Canvas]::SetTop($e, $cloud[1]); [void]$ui.Scene.Children.Add($e)
    }
    $null = Add-Shape 'M1112,70 q4,-5 8,0 q4,-5 8,0 M1140,60 q3.5,-4.5 7,0 q3.5,-4.5 7,0 M1131,84 q3,-4 6,0 q3,-4 6,0 M846,56 q3,-4 6,0 q3,-4 6,0 M868,48 q2.5,-3 5,0 q2.5,-3 5,0' $null 0.8 (Get-Brush '#2a0f4d') 1.3
    # The far shore: a haze of towers.
    $s = New-Object Text.StringBuilder; $x = -8
    while ($x -lt 1448) {
        $w = $rnd.Next(16, 44); $cx = $x + $w / 2
        $bump = 62 * [math]::Exp(-[math]::Pow(($cx - 655) / 175, 2)) + 48 * [math]::Exp(-[math]::Pow(($cx - 1220) / 125, 2))
        $dip = 1 - 0.7 * [math]::Exp(-[math]::Pow(($cx - 990) / 110, 2))
        $h = [int]((14 + $rnd.Next(0, 22) + $bump * (0.45 + 0.55 * $rnd.NextDouble())) * $dip); $top = $hz - $h
        [void]$s.Append("M$x,$hz V$top h$w V$hz z ")
        if ($rnd.Next(4) -eq 0) { $in = [int]($w / 4); [void]$s.Append("M$($x + $in),$top v-8 h$($w - 2 * $in) v8z ") }
        if ($rnd.Next(7) -eq 0) { [void]$s.Append("M$cx,$top v-20 h1.5 v20z ") }
        $x += $w + $rnd.Next(-2, 10)
    }
    $null = Add-Shape $s.ToString() (New-Fade @('#7d2d86', 0, '#c0457e', 1)) 0.78
    # Downtown: towers with stepped crowns, spires and lit windows, lower where the sun is.
    $s = New-Object Text.StringBuilder; $warm = New-Object Text.StringBuilder; $pink = New-Object Text.StringBuilder; $cyan = New-Object Text.StringBuilder
    $x = 440
    while ($x -lt 1440) {
        $w = $rnd.Next(26, 58); $cx = $x + $w / 2
        $bump = 96 * [math]::Exp(-[math]::Pow(($cx - 665) / 150, 2)) + 72 * [math]::Exp(-[math]::Pow(($cx - 1235) / 110, 2))
        $dip = 1 - 0.8 * [math]::Exp(-[math]::Pow(($cx - 990) / 115, 2))
        $h = [int]((24 + $rnd.Next(0, 30) + $bump * (0.55 + 0.45 * $rnd.NextDouble())) * $dip); $top = $hz - $h
        [void]$s.Append("M$x,$hz V$top h$w V$hz z ")
        switch ($rnd.Next(6)) {
            2 { $a = [int]($w * 0.18); $b = [int]($w * 0.34)
                [void]$s.Append("M$($x + $a),$top v-7 h$($w - 2 * $a) v7z M$($x + $b),$($top - 7) v-6 h$($w - 2 * $b) v6z M$($cx - 0.8),$($top - 13) v-14 h1.6 v14z ") }
            3 { [void]$s.Append("M$x,$top l$w,-12 v12z ") }
            4 { [void]$s.Append("M$($x + $w * 0.25),$top L$cx,$($top - 18) L$($x + $w * 0.75),$top z M$($cx - 0.7),$($top - 16) v-12 h1.4 v12z ") }
            5 { [void]$s.Append("M$x,$top v-5 h6 v5z M$($x + $w - 6),$top v-5 h6 v5z ") }
        }
        for ($wy = $top + 5; $wy -lt $hz - 6; $wy += 6) {
            for ($wx = $x + 4; $wx -lt $x + $w - 5; $wx += 5) {
                if ($rnd.Next(100) -lt 30) { $pick = $rnd.Next(100); $to = if ($pick -lt 78) { $warm } elseif ($pick -lt 90) { $pink } else { $cyan }; [void]$to.Append("M$wx,$wy h2v3h-2z ") }
            }
        }
        $x += $w + $rnd.Next(2, 24)
    }
    $null = Add-Shape $s.ToString() (New-Fade @('#22103f', 0, '#4a1a66', 1))
    $null = Add-Shape $warm.ToString() (Get-Brush '#ffd98a') 0.9
    $null = Add-Shape $pink.ToString() (Get-Brush '#ff7ac0') 0.9
    $null = Add-Shape $cyan.ToString() (Get-Brush '#8aecff') 0.9
    # The water, what the towers and the sun leave on it, and ripples.
    $null = Add-Box 0 $hz 1440 (920 - $hz) (New-Fade @('#ffa860', 0, '#e8507a', 0.02, '#8e2684', 0.07, '#40166c', 0.16, '#1c0d3a', 0.36, '#0d0720', 1))
    $null = Add-Box 0 $hz 1440 30 (New-Fade @('#702a0f4d', 0, '#002a0f4d', 1))
    $y = 194.5
    while ($y -lt 660) {
        $t = ($y - 194) / 466
        $wide = (64 + 170 * $t) * (0.5 + 0.5 * $rnd.NextDouble()); $at = 990 + ($rnd.NextDouble() - 0.5) * 26 * (1 + 2 * $t)
        $high = 1.6 + 2.6 * $t
        $null = Add-Box ($at - $wide / 2) $y $wide $high (Get-Brush $(if ($t -lt 0.25) { '#ffe08a' } else { '#ff9a7a' })) (0.07 + 0.8 * [math]::Pow(1 - $t, 1.6)) ($high / 2)
        $y += 4 + 9 * $t
    }
    $s = New-Object Text.StringBuilder
    for ($i = 0; $i -lt 60; $i++) { $x = $rnd.Next(-40, 1400); $y = $rnd.Next(199, 520); $w = $rnd.Next(30, 170); [void]$s.Append("M$x,$y h$w v1 h-$w z ") }
    $null = Add-Shape $s.ToString() (Get-Brush '#ffc4e0') 0.13
    # The near shore: a strip of beach, low hotels with fins, round corners and eyebrows, taller
    # stepped ones, neon along roofs and fins, small palms between them.
    foreach ($land in @(296, 606), @(1080, 366)) {
        $null = Add-Box $land[0] 188 $land[1] 6 (Get-Brush '#0e0620') 1 2
        $null = Add-Box ($land[0] + 2) 193.4 ($land[1] - 4) 1.2 (Get-Brush '#ffbf8a') 0.6
    }
    $s = New-Object Text.StringBuilder; $brow = New-Object Text.StringBuilder; $neonPink = New-Object Text.StringBuilder; $neonCyan = New-Object Text.StringBuilder
    $warm = New-Object Text.StringBuilder; $pink = New-Object Text.StringBuilder; $cyan = New-Object Text.StringBuilder
    $signs = @(); $x = 304; $n = 0
    while ($x -lt 1436) {
        $kind = $rnd.Next(10); $tall = $kind -ge 7 -and (($x -gt 420 -and $x -lt 800) -or $x -gt 1150)
        if ($tall) { $w = $rnd.Next(34, 48); $floors = $rnd.Next(7, 11) } else { $w = $rnd.Next(64, 116); $floors = $rnd.Next(3, 6) }
        # (Where the sun sets the shore leaves an inlet.)
        if ($x -lt 1084 -and $x + $w -gt 898) { if ($x + 40 -le 898) { $w = 898 - $x; $tall = $false; $floors = [math]::Min($floors, 4) } else { $x = 1084; continue } }
        $h = $floors * 9 + 5; $top = 189 - $h; $cx = $x + [int]($w / 2)
        if ($n % 2) { $neon = $neonCyan; $other = $neonPink; $colour = '#4fe3ff' } else { $neon = $neonPink; $other = $neonCyan; $colour = '#ff4fa8' }
        if ($tall) {
            [void]$s.Append("M$x,189 V$top h$w V189z M$($x + 5),$top v-6 h$($w - 10) v6z M$($x + 11),$($top - 6) v-5 h$($w - 22) v5z M$($cx - 1),$($top - 11) v-13 h2 v13z ")
            [void]$neon.Append("M$($x + 5),$($top - 7) h$($w - 10) M$($x + 11),$($top - 12) h$($w - 22) ")
            $signs += , @($cx, $colour)
        } elseif ($kind -lt 4) {
            $fx = $x + [int]($w * (0.3 + 0.4 * $rnd.Next(2)))
            [void]$s.Append("M$x,189 V$top h$w V189z M$($fx - 8),$top v-6 h16 v6z M$($fx - 5),$($top - 6) v-7 h10 v7z M$($fx - 2),$($top - 13) v-9 h4 v9z ")
            [void]$neon.Append("M$fx,$($top - 20) V$($top + [int]($h * 0.6)) ")
            $signs += , @($fx, $colour)
        } else {
            [void]$s.Append("M$x,189 V$($top + 10) Q$x,$top $($x + 10),$top H$($x + $w) V189z ")
            [void]$neon.Append("M$($x + 10),$($top - 1.5) H$($x + $w) ")
            [void]$other.Append("M$($x + $w - 36),$($top - 4) v-6 h24 v6 ")
            $signs += , @(($x + $w - 24), $colour)
        }
        for ($f = 0; $f -lt $floors; $f++) {
            [void]$brow.Append("M$($x + 2),$($top + 4 + $f * 9) h$($w - 4) "); $wy = $top + 6 + $f * 9
            for ($wx = $x + 5; $wx -lt $x + $w - 7; $wx += 8) {
                if ($rnd.Next(100) -lt 55) { $pick = $rnd.Next(100); $to = if ($pick -lt 70) { $warm } elseif ($pick -lt 86) { $pink } else { $cyan }; [void]$to.Append("M$wx,$wy h4v5h-4z ") }
            }
        }
        $gap = $rnd.Next(8, 30)
        if ($gap -gt 15) { Add-Palm ($x + $w + $gap / 2) 189 ($rnd.Next(15, 24)) ($rnd.Next(-4, 5)) 0.32 }
        $x += $w + $gap; $n++
    }
    $null = Add-Shape $s.ToString() (New-Fade @('#1c0d36', 0, '#120824', 1))
    $null = Add-Shape $brow.ToString() $null 0.9 (Get-Brush '#34205c') 1
    $null = Add-Shape $warm.ToString() (Get-Brush '#ffd98a') 0.95
    $null = Add-Shape $pink.ToString() (Get-Brush '#ff7ac0') 0.95
    $null = Add-Shape $cyan.ToString() (Get-Brush '#8aecff') 0.95
    Add-Glow (Add-Shape $neonPink.ToString() $null 1 (Get-Brush '#ff5eb0') 1.6) '#ff3d9a' 9
    Add-Glow (Add-Shape $neonCyan.ToString() $null 1 (Get-Brush '#7aeaff') 1.6) '#35d6ff' 9
    foreach ($sign in $signs) { $null = Add-Box ($sign[0] - 1.5) 195 3 (26 + $rnd.Next(0, 18)) (New-Fade @("#b0$($sign[1].Substring(1))", 0, "#00$($sign[1].Substring(1))", 1)) }
    $null = Add-Shape 'M1046,200.5 h24 l-4,4.5 h-16 z M1058,199.5 v-22 l10,20 z M1056.6,199.5 v-16 l-8,14 z' (Get-Brush '#120824')
    # A causeway to the left, with arches and lamps.
    $s = New-Object Text.StringBuilder; $lamps = New-Object Text.StringBuilder
    [void]$s.Append('M-6,183 H306 V187 H-6z ')
    for ($x = -6; $x -lt 300; $x += 31) {
        [void]$s.Append((Fmt 'M{0},186 H{1} V194 Q{2},183.5 {0},194 z M{3},186 h3 v9 h-3z ' @($x, ($x + 31), ($x + 15.5), ($x - 1.5))))
        if (($x + 6) % 62 -eq 0) { [void]$s.Append("M$($x + 15),175 h1 v8 h-1z "); [void]$lamps.Append("M$($x + 14),173.4 h3 v2.6 h-3z ") }
    }
    $null = Add-Shape $s.ToString() (Get-Brush '#140927')
    Add-Glow (Add-Shape $lamps.ToString() (Get-Brush '#fff0c0')) '#ffd27a' 7
    # In front: two spits of sand with palms.
    $null = Add-Shape 'M330,240 C380,216 430,208 480,210 C540,212 590,224 640,240 z M1150,240 C1200,218 1260,208 1330,209 C1380,210 1420,206 1446,204 V240 z' (Get-Brush '#0a0518')
    Add-Palm 410 214 100 16 0.95; Add-Palm 468 212 76 -12 0.8; Add-Palm 536 217 58 18 0.7
    Add-Palm 1304 211 124 -22 1.15; Add-Palm 1366 210 104 14 1.0; Add-Palm 1236 215 80 -26 0.8; Add-Palm 1418 208 66 8 0.75
    $null = Add-Shape $script:palmFill.ToString() (Get-Brush '#0a0518')
    $null = Add-Shape $script:palmLine.ToString() $null 1 (Get-Brush '#0a0518') 1.3
    # (Behind the title the sky is a little darker.)
    $null = Add-Box 0 0 640 190 (New-Fade @('#780b0726', 0, '#000b0726', 1) -Across)
}
Build-Scene

function Show-Backdrop {
    $file = $ownPictures | Where-Object { Test-Path $_ } | Select-Object -First 1
    $shown = $false
    if ($file) {
        try {
            # (Read whole and let go of, so that the file can be replaced or removed while it shows.)
            $picture = New-Object Windows.Media.Imaging.BitmapImage
            $stream = [IO.File]::OpenRead($file)
            try { $picture.BeginInit(); $picture.CacheOption = [Windows.Media.Imaging.BitmapCacheOption]::OnLoad; $picture.StreamSource = $stream; $picture.EndInit() } finally { $stream.Close() }
            $picture.Freeze(); $ui.Photo.Source = $picture; $shown = $true
        } catch { Say (T 'ownUnreadable' $file, $_.Exception.Message) }
    }
    if (-not $shown) { $ui.Photo.Source = $null }
    $ui.Photo.Visibility = $ui.PhotoShade.Visibility = $(if ($shown) { 'Visible' } else { 'Collapsed' })
    $ui.SceneBox.Visibility = $(if ($shown) { 'Collapsed' } else { 'Visible' })
    $ui.BgReset.IsEnabled = [bool]$file
}
# The owner's own picture: copied beside launcher.json (never into the repository).
function Set-OwnBackdrop($from) {
    try {
        $stream = [IO.File]::OpenRead($from)
        try { $frame = [Windows.Media.Imaging.BitmapDecoder]::Create($stream, [Windows.Media.Imaging.BitmapCreateOptions]::None, [Windows.Media.Imaging.BitmapCacheOption]::OnLoad).Frames[0] } finally { $stream.Close() }
        Remove-Item $ownPictures -Force -ErrorAction SilentlyContinue
        $kind = [IO.Path]::GetExtension($from).ToLowerInvariant()
        if ($kind -in '.jpg', '.jpeg') { Copy-Item -LiteralPath $from $ownPictures[0] -Force }
        elseif ($kind -eq '.png') { Copy-Item -LiteralPath $from $ownPictures[1] -Force }
        else {
            $png = New-Object Windows.Media.Imaging.PngBitmapEncoder; $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($frame))
            $to = [IO.File]::Create($ownPictures[1]); try { $png.Save($to) } finally { $to.Close() }
        }
    } catch { Say (T 'notTaken' $from, $_.Exception.Message) }
    Show-Backdrop
}
function Clear-OwnBackdrop { Remove-Item $ownPictures -Force -ErrorAction SilentlyContinue; Show-Backdrop }

# ---- The choices of PICTURE and LIGHT: a title, what it really does, one chip a value. ----
# The chips that say a word and not their value: the key of the word.
$chipText = @{ 'output|' = 'console'; 'renderScale|' = 'gameScale'; 'upscaler|' = 'gameChoice'; 'upscaler|6' = 'gameOwn'; 'upscaler|7' = 'fidelity'
    'frameInterval|' = 'pace30'; 'frameInterval|16.667' = 'upTo60'; 'windowMax|screen' = 'screenSize'; 'ambient|0' = 'off'; 'ambientAir|0' = 'off'
    'dlss|' = 'off'; 'dlss|dlaa' = 'dlssDlaa'; 'dlss|quality' = 'dlssQuality'; 'dlss|balanced' = 'dlssBalanced'; 'dlss|performance' = 'dlssPerformance'; 'frameGen|' = 'off' }
$rows = @{}
$chipStyle = $window.FindResource('Chip')
function Get-ChipLabel($key, $value) {
    $word = $chipText["$key|$value"]
    if ($word) { T $word @($screen.Replace('x', '×')) } else { Get-Label $key "$value" }
}
function Add-Chip($row, $value) {
    $c = New-Object Windows.Controls.RadioButton
    $c.Style = $chipStyle; $c.GroupName = "choice-$($row.key)"; $c.Content = Get-ChipLabel $row.key $value; $c.Tag = "$value"
    $c.Add_Click({ Update-Form })
    [void]$row.wrap.Children.Add($c); $c
}
function Add-Choice($place, $key, $options) {
    $head = New-Object Windows.Controls.DockPanel
    $note = New-Object Windows.Controls.TextBlock; $note.FontSize = 11.5; $note.Foreground = Get-Brush '#ffb27a'; $note.VerticalAlignment = 'Bottom'
    [Windows.Controls.DockPanel]::SetDock($note, 'Right')
    $name = New-Object Windows.Controls.TextBlock; $name.Text = T "$key.title"; $name.FontSize = 13.5; $name.FontWeight = [Windows.FontWeights]::SemiBold
    [void]$head.Children.Add($note); [void]$head.Children.Add($name)
    $say = New-Object Windows.Controls.TextBlock; $say.Text = T "$key.text"; $say.FontSize = 11; $say.Opacity = 0.7; $say.TextWrapping = 'Wrap'; $say.Margin = New-Object Windows.Thickness 0, 2, 0, 6
    $wrap = New-Object Windows.Controls.WrapPanel; $wrap.Margin = New-Object Windows.Thickness 0, 0, -6, 5
    $row = @{ key = $key; name = $name; note = $note; say = $say; wrap = $wrap; head = $head; place = $place; shown = $true }
    $rows[$key] = $row
    foreach ($o in $options) { $null = Add-Chip $row $o }
    foreach ($e in $head, $say, $wrap) { [void]$ui[$place].Children.Add($e) }
}
function Get-Label($key, $value) {
    switch ($key) {
        'renderScale' { '{0:0.#} %' -f ([double]::Parse($value, $inv) * 100) }
        'frameGen' { T 'times' @($value) }
        'frameInterval' { "$(Format-Decimal $value) ms" }
        { $_ -in 'output', 'windowMax' } { $value.Replace('x', '×') }
        { $_ -in 'ambient', 'ambientAir' } { Format-Decimal ([double]::Parse($value, $inv).ToString('0.0', $inv)) }
        default { Format-Decimal $value }
    }
}
function Set-Choice($key, $value) {
    foreach ($c in $rows[$key].wrap.Children) { if (Test-Same $c.Tag $value) { $c.IsChecked = $true; return } }
    # (A value written into launcher.json by hand gets a chip of its own.)
    (Add-Chip $rows[$key] $value).IsChecked = $true
}
function Get-Choice($key) { foreach ($c in $rows[$key].wrap.Children) { if ($c.IsChecked) { return [string]$c.Tag } }; '' }
function Set-Row($key, [bool]$on, $note) {
    $row = $rows[$key]; $row.wrap.IsEnabled = $on; $row.note.Text = $note
    $row.name.Opacity = $(if ($on) { 1 } else { 0.5 }); $row.say.Opacity = $(if ($on) { 0.7 } else { 0.4 })
}
Add-Choice 'RowOutput' 'output' (@('') + $modes)
Add-Choice 'RowScale' 'renderScale' @('', '0.5', '0.6', '0.75', '0.85', '1.0')
Add-Choice 'RowUpscaler' 'upscaler' @('', '6', '7')
Add-Choice 'RowRate' 'frameInterval' @('', '16.667')
Add-Choice 'RowWindow' 'windowMax' @('screen', '3840x2160', '2560x1440', '1920x1080', '1280x720')
Add-Choice 'RowAmbient' 'ambient' @('0', '0.4', '0.6', '0.8', '1')
Add-Choice 'RowAir' 'ambientAir' @('0', '1', '1.5', '2', '3')
Add-Choice 'RowDlss' 'dlss' @('', 'dlaa', 'quality', 'balanced', 'performance')
Add-Choice 'RowFg' 'frameGen' @('', '2', '3', '4')
# A row is there if the fork in use has its switch (all of the usual ones while there is no fork).
# Where more rows are shown than the card has room for, what a row does is said when the mouse
# rests on its name.
$rowSwitch = [ordered]@{ output = 'VICTORY_OUTPUT'; renderScale = 'VICTORY_RENDER_SCALE'; upscaler = 'VICTORY_UPSCALER'; frameInterval = 'VICTORY_FRAME_INTERVAL_MS'; windowMax = 'VICTORY_WINDOW_MAX'
    dlss = 'VICTORY_DLSS'; frameGen = 'VICTORY_FRAMEGEN'; ambient = 'VICTORY_AMBIENT'; ambientAir = 'VICTORY_AMBIENT_AIR' }
function Test-Row($key) {
    if (-not $script:victory) { return $key -notin 'dlss', 'frameGen' }
    if ($key -eq 'frameGen') { return [bool]($script:knows.VICTORY_FRAMEGEN -or $script:knows.VICTORY_FSR_FRAMEGEN -or $script:starterHas -contains 'FrameGen') }
    if ($key -eq 'dlss') { return [bool]($script:knows.VICTORY_DLSS -or $script:starterHas -contains 'Dlss') }
    [bool]$script:knows[$rowSwitch[$key]]
}
function Show-Rows {
    $picture = @($rowSwitch.Keys | Where-Object { $_ -notin 'ambient', 'ambientAir' -and (Test-Row $_) }).Count
    foreach ($key in $rowSwitch.Keys) {
        $row = $rows[$key]; $row.shown = Test-Row $key
        $light = $key -in 'ambient', 'ambientAir'
        # (The light's two rows stay, greyed: they say why they are not to be had.)
        $there = $row.shown -or $light
        foreach ($e in $row.head, $row.wrap) { $e.Visibility = $(if ($there) { 'Visible' } else { 'Collapsed' }) }
        $row.say.Visibility = $(if ($there -and ($light -or $picture -le 5)) { 'Visible' } else { 'Collapsed' })
        $row.name.ToolTip = $row.say.Text
        if ($light -and -not $row.shown) { Set-Row $key $false (T 'noteNotInFork') }
    }
    $ui.NoDlss.Visibility = $(if ((Test-Row 'dlss') -or (Test-Row 'frameGen')) { 'Collapsed' } else { 'Visible' })
}

# Every text of the window in the language chosen (the lines that change with the choices are
# Update-Form's and Show-Ready's).
function Set-Texts {
    $ui.Sub.Text = T 'sub' @($card)
    $ui.BgPick.Content = T 'bgPick'; $ui.BgPick.ToolTip = T 'bgPickTip'; $ui.BgReset.Content = T 'bgReset'; $ui.BgReset.ToolTip = T 'bgResetTip'
    foreach ($n in 'HGame', 'HRuntime', 'HProfile', 'HPrep', 'HPicture', 'HLight', 'HSession', 'HSave', 'NoDlss', 'Running') { $ui[$n].Text = T ($n.Substring(0, 1).ToLowerInvariant() + $n.Substring(1)) }
    foreach ($n in 'P4k', 'PSmall', 'PS', 'PCustom', 'Rt', 'Panel', 'Log', 'Safe') {
        $key = $n.Substring(0, 1).ToLowerInvariant() + $n.Substring(1)
        $ui[$n].Content = T $key; $ui[$n].Tag = T "${key}Tag"
    }
    foreach ($n in 'All', 'Shaders', 'Warm', 'Clear', 'Verify', 'Accept', 'Stop', 'Start') { $ui[$n].Content = T $n.ToLowerInvariant() }
    $ui.Verify.ToolTip = T 'verifyTip'; $ui.Accept.ToolTip = T 'acceptTip'
    if (-not (Test-Path $driverCache)) { $ui.Clear.ToolTip = T 'clearNone' }
    foreach ($row in $rows.Values) {
        $row.name.Text = T "$($row.key).title"; $row.say.Text = T "$($row.key).text"
        foreach ($c in $row.wrap.Children) { $c.Content = Get-ChipLabel $row.key $c.Tag }
    }
    $ui.LangDe.Opacity = $(if ($config.language -eq 'de') { 1 } else { 0.55 }); $ui.LangEn.Opacity = $(if ($config.language -eq 'en') { 1 } else { 0.55 })
    $ui.WinMin.ToolTip = T 'winMin'; $ui.WinClose.ToolTip = T 'winClose'
    if ($ui.SelfUpdate) { Show-Self }
    if ($ui.LoadSay) { Show-Load }
    $ui.TabPlayPick.Content = T 'tabPlay'; $ui.TabForksPick.Content = T 'tabForks'; $ui.TabPcPick.Content = T 'tabPc'; $ui.Stop2.Content = T 'stop'
    $ui.TabSavesPick.Content = T 'tabSaves'; $ui.TabHistoryPick.Content = T 'tabHistory'
    Show-Saves
    Set-ForkTexts
    Set-PcTexts
    Set-GuideTexts
    Set-SaveTexts
    Set-HistoryTexts
}
# The saves: the fork's own, and those the launcher keeps (folders under saves\, each what the
# runtime is told to keep its data in).
function Get-Saves { if (Test-Path -LiteralPath $savesDir) { @(Get-ChildItem -LiteralPath $savesDir -Directory | Sort-Object Name | ForEach-Object { $_.Name }) } else { @() } }
function Show-Saves {
    $ui.Saves.Children.Clear()
    $names = @(Get-Saves)
    if ($config.save -and $names -notcontains $config.save) { $config.save = '' }
    foreach ($name in @('') + $names) {
        $chip = New-Object Windows.Controls.RadioButton
        $chip.Style = $window.FindResource('Chip'); $chip.GroupName = 'save'; $chip.Tag = $name
        $chip.Content = $(if ($name) { $name } else { T 'saveOwn' }); $chip.ToolTip = $(if ($name) { Join-Path $savesDir $name } else { T 'saveOwnTip' })
        $chip.IsChecked = ($config.save -eq $name)
        $chip.Add_Click({ param($from, $e) Use-Save ([string]$from.Tag) })
        [void]$ui.Saves.Children.Add($chip)
    }
    # (Making, copying, renaming and deleting them is the Saves tab's.)
    $b = New-Object Windows.Controls.Button
    $b.Style = $window.FindResource('Quiet'); $b.Content = T 'saveManage'; $b.ToolTip = T 'saveManageTip'; $b.FontSize = 11.5
    $b.Add_Click({ Set-Tab 'saves' })
    [void]$ui.Saves.Children.Add($b)
    $ui.SaveNote.Text = $(if ($config.save) { T 'saveNoteNamed' @($config.save) } else { T 'saveNoteOwn' })
}
function Set-Tab($tab) {
    if ($tab -notin 'forks', 'pc', 'guide', 'saves', 'history') { $tab = 'play' }
    $script:tab = $tab
    foreach ($name in 'play', 'forks', 'pc', 'guide', 'saves', 'history') {
        $part = $name.Substring(0, 1).ToUpperInvariant() + $name.Substring(1)
        $ui["Tab$part"].Visibility = $(if ($tab -eq $name) { 'Visible' } else { 'Collapsed' }); $ui["Tab${part}Pick"].IsChecked = ($tab -eq $name)
    }
    if ($script:barMode -eq 'sweep') { $script:barMode = '' }
    if ($tab -eq 'forks') { Open-Forks }
    if ($tab -eq 'pc') { Open-Pc; if (-not $config.pcSeen) { $config.pcSeen = $true; Save-Config } }
    if ($tab -eq 'guide') { Show-Guide }
    if ($tab -eq 'saves') { Show-SaveList; Show-SaveDetail }
    if ($tab -eq 'history') { Show-History }
}
function Set-Language($language) {
    $config.language = $language
    Set-Texts; Update-Form; Show-Ready; Save-Config
}

$ui.Exe.Text = $config.exe
$ui.Runtime.Text = $script:root
switch ($config.profile) { 'small' { $ui.PSmall.IsChecked = $true } 's' { $ui.PS.IsChecked = $true } 'custom' { $ui.PCustom.IsChecked = $true } default { $ui.P4k.IsChecked = $true } }
$ui.Rt.IsChecked = [bool]$config.rayTracing; $ui.Panel.IsChecked = [bool]$config.panel; $ui.Log.IsChecked = [bool]$config.log; $ui.Safe.IsChecked = [bool]$config.safe
foreach ($k in 'output', 'renderScale', 'upscaler', 'frameInterval', 'windowMax', 'ambient', 'ambientAir', 'dlss', 'frameGen') { Set-Choice $k $config[$k] }

function Read-Form {
    $config.exe = $ui.Exe.Text.Trim(); $config.runtime = $ui.Runtime.Text.Trim()
    $config.profile = if ($ui.PS.IsChecked) { 's' } elseif ($ui.PSmall.IsChecked) { 'small' } elseif ($ui.PCustom.IsChecked) { 'custom' } else { 'x4k' }
    $config.rayTracing = [bool]$ui.Rt.IsChecked; $config.panel = [bool]$ui.Panel.IsChecked
    $config.log = [bool]$ui.Log.IsChecked; $config.safe = [bool]$ui.Safe.IsChecked
    foreach ($k in 'output', 'renderScale', 'upscaler', 'frameInterval', 'windowMax', 'ambient', 'ambientAir', 'dlss', 'frameGen') { $config[$k] = Get-Choice $k }
}

# What the choices come to: the sizes in effect, and the settings passed. A switch the fork's
# program does not have is not passed; the script of the fork this was made in is given only
# what differs from what it does by itself.
function Get-Plan {
    $seriesS = $config.profile -eq 's'
    $own = if ($seriesS) { '1920x1080' } else { '3840x2160' }
    $output = if ($config.output) { $config.output } else { $own }
    $upscaler = if ($config.upscaler) { [int]$config.upscaler } elseif ($seriesS) { 7 } else { 6 }
    # (The scale is the title's own upscaler's, 2/3; FidelityFX's is 1 as Series X and 2/3 as
    # Series S: crates\victory-loader\src\resolution.rs.)
    $scaled = (-not $seriesS) -and $upscaler -eq 6
    $scale = 2.0 / 3
    if ($scaled -and $config.renderScale) { $scale = [double]::Parse($config.renderScale, $inv) } elseif ($upscaler -eq 7 -and -not $seriesS) { $scale = 1.0 }
    $w, $h = $output -split 'x'
    $limit = if ($config.windowMax -eq 'screen') { $screen } else { $config.windowMax }
    $more = [ordered]@{}
    $put = { param($name, $value) if ($script:knows[$name]) { $more[$name] = $value } }
    if ($output -ne $own) { & $put 'VICTORY_OUTPUT' $output }
    if ($scaled -and $config.renderScale) { & $put 'VICTORY_RENDER_SCALE' $config.renderScale }
    if ($config.upscaler) { & $put 'VICTORY_UPSCALER' $config.upscaler }
    if ($config.frameInterval) { & $put 'VICTORY_FRAME_INTERVAL_MS' $config.frameInterval }
    $ours = $script:ours
    if (-not $ours -or $limit -ne '2560x1440') { & $put 'VICTORY_WINDOW_MAX' $limit }
    if (-not $ours) { & $put 'VICTORY_PANEL' $(if ($config.panel) { '1' } else { '0' }) } elseif (-not $config.panel) { & $put 'VICTORY_PANEL' '0' }
    if (-not $config.rayTracing) {
        if (-not $ours -or -not (Test-Same $config.ambient '0.8')) { & $put 'VICTORY_AMBIENT' $config.ambient }
        if (-not $ours -or -not (Test-Same $config.ambientAir '1.5')) { & $put 'VICTORY_AMBIENT_AIR' $config.ambientAir }
    }
    @{ seriesS = $seriesS; own = $own; output = $output; upscaler = $upscaler; scaled = $scaled; window = $limit; more = $more
        sizes = (-not $script:victory) -or [bool]$script:knows.VICTORY_OUTPUT
        console = (-not $script:victory) -or ($script:starterHas -contains 'SeriesS') -or ($script:starterHas -contains 'Console') -or ($script:starter -eq 'direct' -and $script:verbHas.console)
        dlss = $(if (Test-Row 'dlss') { $config.dlss } else { '' }); frameGen = $(if (Test-Row 'frameGen') { $config.frameGen } else { '' })
        rayTracing = [bool]$config.rayTracing -and ((-not $script:victory) -or ($script:starterHas -contains 'RayTracing') -or [bool]$script:knows.VICTORY_BVH_BUILDER)
        drawn = ('{0}x{1}' -f [int][math]::Round([int]$w * $scale), [int][math]::Round([int]$h * $scale)) }
}
# The line that starts the title, as PowerShell runs it: through the fork's own script where it
# has one (with the parameters that script has), else the runtime itself with the settings as
# variables of its process.
function Get-StartCommand {
    if (-not $script:victory) { return '' }
    $plan = Get-Plan
    $q = { param($t) "'" + "$t".Replace("'", "''") + "'" }
    $more = [ordered]@{}; foreach ($k in $plan.more.Keys) { $more[$k] = $plan.more[$k] }
    $extra = Get-Switches
    $table = { param($m) '@{ ' + (@($m.Keys | ForEach-Object { "$_ = $(& $q $m[$_])" }) -join '; ') + ' }' }
    $has = { param($name) $script:starterHas -contains $name }
    $paths = Get-PathSettings
    $a = (@($paths.Keys | ForEach-Object { "`$env:$_ = $(& $q $paths[$_])" }) -join '; ')
    if ($a) { $a += '; ' }
    $script = $script:starter -ne 'direct'
    # (The runtime's lines are read here while it runs, for the frame rates: no script is asked to
    # put them in a file of its own.)
    $said = ''
    if ($plan.rayTracing) { if ($script -and (& $has 'RayTracing')) { $said += ' -RayTracing' } else { $more.VICTORY_BVH_BUILDER = '1' } }
    if ($script -and (& $has 'Dlss')) { $said += " -Dlss $(if ($plan.dlss) { $plan.dlss } else { 'off' })" }
    elseif ($plan.dlss) { $more.VICTORY_DLSS = '1'; $more.VICTORY_DLSS_MODE = $plan.dlss }
    if ($plan.frameGen) {
        if ($script -and (& $has 'FrameGen')) { $said += ' -FrameGen'; if (& $has 'FrameGenX') { $said += " -FrameGenX $($plan.frameGen)" } }
        else { $more.VICTORY_FRAMEGEN = '1'; $more.VICTORY_FRAMEGEN_X = $plan.frameGen }
    }
    $cardSwitch = Get-AdapterSwitch
    if ($cardSwitch -and $config.adapter) { $more[$cardSwitch] = "$($config.adapter)" }
    foreach ($k in $extra.Keys) { $more[$k] = $extra[$k] }
    if ($script) {
        $a += "& $(& $q $script:starterFile) -Exe $(& $q $config.exe)"
        # (The build that is there, where the script would take another by itself.)
        if ((& $has 'Build') -and $script:victory -match '\\target\\(diag|release)\\victory\.exe$') { $a += " -Build $($matches[1])" }
        if ($plan.seriesS) { if (& $has 'SeriesS') { $a += ' -SeriesS' } elseif (& $has 'Console') { $a += ' -Console series-s' } }
        if ($config.safe -and (& $has 'Safe')) { $a += ' -Safe' }
        $a += $said
        if ("$($script:fork.args)".Trim()) { $a += " $("$($script:fork.args)".Trim())" }
        if ($more.Count -and (& $has 'More')) { $a += ' -More ' + (& $table $more) }
    } else {
        foreach ($k in $more.Keys) { $a += "`$env:$k = $(& $q $more[$k]); " }
        $a += "Set-Location $(& $q $script:root); & $(& $q $script:victory)"
        if ($script:verb) { $a += " $($script:verb)" }
        if (-not $script:verb -or $script:verbHas.exe) { $a += " $(& $q $config.exe)" }
        if ($script:verbHas.execute) { $a += ' --execute' }
        if ($plan.seriesS -and $script:verbHas.console) { $a += ' --console series-s' }
        if ("$($script:fork.args)".Trim()) { $a += " $("$($script:fork.args)".Trim())" }
    }
    $a
}
# The settings a session's frame rates are kept by: those that change what the title has to do.
function Get-RunSet {
    $set = @{}
    foreach ($k in 'profile', 'output', 'renderScale', 'upscaler', 'frameInterval', 'windowMax', 'rayTracing', 'panel', 'safe', 'ambient', 'ambientAir', 'dlss', 'frameGen', 'lossless', 'adapter') { $set[$k] = $config[$k] }
    $set.switches = (@("$($script:fork.args)".Trim(), "$($script:fork.switches)".Trim()) | Where-Object { $_ }) -join '  '; $set.log = $false
    $set
}
function Get-RunKey($set) {
    $lit = if ($set.rayTracing) { 'rt' } else { "$($set.ambient)/$($set.ambientAir)" }
    @($set.profile, $set.output, $set.renderScale, $set.upscaler, $set.frameInterval, $lit, $(if ($set.safe) { 'safe' } else { '' }), $set.dlss, $set.frameGen, $set.switches) -join '|'
}
# The summary of settings kept with a run, in the language shown now.
function Get-SummaryOf($set) {
    $now = @{}
    foreach ($k in @($set.Keys)) { if ($k -ne 'switches') { $now[$k] = $config[$k]; $config[$k] = $set[$k] } }
    try { $text = Get-Summary } finally { foreach ($k in $now.Keys) { $config[$k] = $now[$k] } }
    if ($set.switches) { $text += "  ·  $($set.switches)" }
    $text
}
function Get-Summary {
    $plan = Get-Plan; $x = { param($size) $size.Replace('x', '×') }
    # (The console is said where the project can be told one.)
    $parts = @($(if ($plan.seriesS -and $plan.console) { 'Series S' } elseif ($script:victory -and $script:kind -ne 'victory' -and -not $plan.console) { "$($script:procName).exe" } else { 'Series X' }))
    # (The sizes are said of a fork that takes them from here; another one has its own.)
    if ($plan.sizes) {
        $parts += (& $x $plan.output), (T 'drawn' @(& $x $plan.drawn))
        $parts += $(if ($plan.upscaler -eq 7) { 'FidelityFX' } else { T 'sumUpscaler' })
    }
    if ($plan.dlss) { $parts += T 'sumDlss' @((Get-ChipLabel 'dlss' $plan.dlss)) }
    if ($plan.frameGen) { $parts += T 'sumFg' @($plan.frameGen) }
    if ($config.lossless) { $parts += 'Lossless Scaling' }
    # (The title's own pace is said of the fork this was made in; another one may set its own.)
    if ($config.frameInterval -and ((-not $script:victory) -or $script:knows.VICTORY_FRAME_INTERVAL_MS)) { $parts += T 'sumUpTo' @([int][math]::Round(1000 / [math]::Max(1.0, [double]::Parse($config.frameInterval, $inv)))) }
    elseif ((-not $script:victory) -or $script:ours) { $parts += T 'sum30' }
    if ((-not $script:victory) -or $script:knows.VICTORY_WINDOW_MAX) { $parts += T 'sumWindow' @(& $x $plan.window) }
    # (The light is said of a project that can be told about it.)
    if ($plan.rayTracing) { $parts += T 'sumRtOn' }
    elseif ((-not $script:victory) -or $script:knows.VICTORY_AMBIENT -or $script:knows.VICTORY_BVH_BUILDER -or ($script:starterHas -contains 'RayTracing')) {
        $parts += $(if ($script:victory -and -not $script:knows.VICTORY_AMBIENT) { T 'sumRtOffPlain' } elseif (Test-Same $config.ambient '0') { T 'sumRtOffDark' } else { T 'sumRtOff' @(Format-Decimal $config.ambient) })
    }
    if ($config.adapter -and ((-not $script:victory) -or (Get-AdapterSwitch))) { $parts += T 'sumCard' @("$($config.adapter)") }
    if (-not $config.panel) { $parts += T 'sumNoPanel' }
    if ($config.safe) { $parts += T 'sumSafe' }
    if ($config.log) { $parts += T 'sumLog' }
    $parts -join '  ·  '
}
# After every change: what goes together, which profile that is, and what will be started.
function Update-Form {
    Read-Form
    if ($config.profile -ne 's') {
        $own = (-not $config.output) -or $config.output -eq '3840x2160'
        $config.profile = if ($own -and -not $config.renderScale -and -not $config.upscaler) { 'x4k' }
            elseif ($config.output -eq '2560x1440' -and (Test-Same $config.renderScale '0.75') -and -not $config.upscaler) { 'small' } else { 'custom' }
        switch ($config.profile) { 'small' { $ui.PSmall.IsChecked = $true } 'custom' { $ui.PCustom.IsChecked = $true } default { $ui.P4k.IsChecked = $true } }
    }
    $plan = Get-Plan; $x = { param($size) $size.Replace('x', '×') }
    Set-Row 'output' $true $(if ($plan.output -eq $plan.own) { T 'noteConsole' @(& $x $plan.own) } else { '' })
    $drawn = T 'drawn' @(& $x $plan.drawn)
    if ($plan.seriesS) { Set-Row 'renderScale' $false (T 'noteXOnly' @($drawn)) }
    elseif (-not $plan.scaled) { Set-Row 'renderScale' $false (T 'noteNotFidelity' @($drawn)) }
    else { Set-Row 'renderScale' $true $drawn }
    Set-Row 'upscaler' $true $(if ($config.upscaler) { '' } elseif ($plan.upscaler -eq 7) { T 'noteHereFidelity' } else { T 'noteHereOwn' })
    Set-Row 'frameInterval' $true ''
    Set-Row 'windowMax' $true ''
    Set-Row 'dlss' $true ''
    Set-Row 'frameGen' $true ''
    $lit = -not $config.rayTracing
    Set-Row 'ambient' $lit $(if (-not $lit) { T 'noteNoRt' } elseif (Test-Same $config.ambient '0.8') { T 'noteAsBefore' } else { '' })
    Set-Row 'ambientAir' $lit $(if (-not $lit) { T 'noteNoRt' } elseif (Test-Same $config.ambientAir '1.5') { T 'noteAsBefore' } else { '' })
    $ui.Summary.Text = Get-Summary
    $line = Get-StartCommand
    if ($script:root) { $line = $line.Replace($script:root, '.') }
    if (-not $line) { $line = T 'noBuildFound' }
    $ui.Cmd.Text = $line; $ui.Cmd.ToolTip = $line
    Show-Rows
    # (The two profiles that are sizes of the picture are for a fork that takes sizes.)
    foreach ($n in 'PSmall', 'PCustom') { $ui[$n].IsEnabled = Test-Row 'output'; $ui[$n].Opacity = $(if ($ui[$n].IsEnabled) { 1 } else { 0.45 }) }
    $ui.PS.IsEnabled = [bool]$plan.console; $ui.PS.Opacity = $(if ($plan.console) { 1 } else { 0.45 })
    # (A switch the fork does not have is not offered.)
    $can = @{ Safe = ($script:starterHas -contains 'Safe'); Rt = (($script:starterHas -contains 'RayTracing') -or [bool]$script:knows.VICTORY_BVH_BUILDER); Panel = [bool]$script:knows.VICTORY_PANEL }
    foreach ($n in $can.Keys) {
        $on = $can[$n] -or -not $script:victory
        $ui[$n].IsEnabled = $on; $ui[$n].Opacity = $(if ($on) { 1 } else { 0.5 }); $ui[$n].ToolTip = $(if ($on) { $null } else { T 'noSwitch' })
    }
}

# The runtime's files of the driver's shader cache: those a warm-up wrote (their names share the
# digits the driver gives the executable).
$driverCache = Join-Path $env:LOCALAPPDATA 'NVIDIA\DXCache'
function Get-DriverFiles {
    if (-not $script:fork.driverCache -or -not (Test-Path $driverCache)) { return @() }
    @(Get-ChildItem $driverCache -File -Filter '*.nvph' | Where-Object { $_.Name -match ('^[0-9a-f]{4}' + [regex]::Escape($script:fork.driverCache)) })
}
function Find-DriverId([datetime]$since) {
    if (-not (Test-Path $driverCache)) { return }
    $ids = Get-ChildItem $driverCache -File -Filter '*.nvph' | Where-Object { $_.LastWriteTime -ge $since -and $_.Name -match '^[0-9a-f]{4}([0-9a-f]{11})[0-9a-f]\.nvph$' } |
        ForEach-Object { $_.Name.Substring(4, 11) } | Group-Object | Sort-Object Count -Descending
    if ($ids) { $script:fork.driverCache = $ids[0].Name; Save-Config }
}

# The folder of the game chosen ('' while there is none).
function Get-Game {
    $exe = "$($ui.Exe.Text)".Trim()
    if ($exe -and (Test-Path -LiteralPath $exe -PathType Leaf)) { Split-Path -LiteralPath $exe } else { '' }
}
# Whether there is a game to work on (said in the lines if not).
function Test-Game {
    if (Get-Game) { return $true }
    Say (T 'notFound' @("$($ui.Exe.Text)".Trim())); $false
}
# The switches a fork's start script sets whatever is chosen: `VICTORY_X = 'value'` in the tables
# its body assigns at its top (what it sets under a condition is not among them). A fork's
# translations and pipelines depend on some of them, so the preparation is run with them: made
# without, it fills a cache the game then does not use. Read once per script and its last change.
$script:starterSets = @{ file = ''; at = [datetime]::MinValue; set = [ordered]@{} }
function Get-StarterSettings {
    $file = "$($script:starterFile)"
    if ($script:starter -eq 'direct' -or -not $file -or -not (Test-Path -LiteralPath $file)) { return [ordered]@{} }
    $changed = (Get-Item -LiteralPath $file).LastWriteTimeUtc
    if ($script:starterSets.file -eq $file -and $script:starterSets.at -eq $changed) { return $script:starterSets.set }
    $set = [ordered]@{}
    try {
        $ast = [Management.Automation.Language.Parser]::ParseFile($file, [ref]$null, [ref]$null)
        $tables = $ast.FindAll({ param($n) $n -is [Management.Automation.Language.HashtableAst] }, $false)
        foreach ($table in $tables) {
            # (Only a table the script's body assigns: not one inside a condition, a loop or a function.)
            $holder = $table.Parent; while ($holder -and $holder -isnot [Management.Automation.Language.AssignmentStatementAst] -and $holder -isnot [Management.Automation.Language.StatementBlockAst]) { $holder = $holder.Parent }
            if ($holder -isnot [Management.Automation.Language.AssignmentStatementAst] -or $holder.Parent -isnot [Management.Automation.Language.NamedBlockAst] -or $holder.Parent.Parent -ne $ast) { continue }
            foreach ($pair in $table.KeyValuePairs) {
                $name = "$($pair.Item1.Extent.Text)".Trim("'", '"')
                $value = $pair.Item2.Find({ param($n) $n -is [Management.Automation.Language.StringConstantExpressionAst] -or $n -is [Management.Automation.Language.ConstantExpressionAst] }, $false)
                if ($name -cnotmatch '^VICTORY_[A-Z0-9_]+$' -or $name -like 'VICTORY_MENU_*' -or $name -in 'VICTORY_CONFIG', 'VICTORY_GAME_DIR', 'VICTORY_CACHE_DIR', 'VICTORY_DATA_DIR') { continue }
                # (A plain value only: what is worked out when the script runs is not known here.)
                if (-not $value -or "$($pair.Item2.Extent.Text)".Trim() -ne "$($value.Extent.Text)".Trim()) { continue }
                $set[$name] = "$($value.Value)"
            }
        }
    } catch { }
    $script:starterSets = @{ file = $file; at = $changed; set = $set }
    $set
}
# (What a preparation was made with, as one text: kept with the fork, so that a preparation made
# with other switches counts as not made.)
function Get-PreparedKey { $s = Get-StarterSettings; @($s.Keys | Sort-Object | ForEach-Object { "$_=$($s[$_])" }) -join ';' }
# Files in the fork's folder that hold settings of its own (lines `VICTORY_X = value`): a fork
# with a menu of its own may keep there what was chosen in it, and take that over what it is
# started with.
function Get-OwnSettings {
    if (-not $script:root -or -not (Test-Path -LiteralPath $script:root)) { return @() }
    @(Get-ChildItem -LiteralPath $script:root -File -Filter '*.txt' -ErrorAction SilentlyContinue | Where-Object { $_.Length -lt 262144 } | Where-Object {
        try { [bool](Select-String -LiteralPath $_.FullName -Pattern '^\s*VICTORY_[A-Z0-9_]+\s*=' -List -ErrorAction Stop) } catch { $false }
    } | ForEach-Object { $_.Name })
}
function Show-Ready {
    $built = [bool]$script:victory
    $lines = @()
    if (-not $built) { $lines += T 'noBuildFound' }
    else {
        # (A preparation made with other switches than the start script sets now is not this one's.)
        $fits = "$($script:fork.prepared)" -eq (Get-PreparedKey)
        if ($script:can.shaders) { $lines += $(if ($fits -and "$($script:fork.translated)" -eq $script:version) { T 'shadersDone' @($script:version) } else { T 'shadersOpen' @($script:version) }) }
        if ($script:can.warm) { $lines += $(if ($fits -and "$($script:fork.warmed)" -eq $script:version) { T 'warmDone' } else { T 'warmOpen' }) }
        $files = Get-DriverFiles
        if ($files.Count) { $lines += T 'cacheSize' @(($files | Measure-Object Length -Sum).Sum / 1GB) }
        $lines += T 'startVia' @($(if ($script:starter -eq 'direct') { T 'startDirect' @("$($script:procName).exe $($script:verb)".Trim()) } else { "scripts\$($script:starter).ps1" }))
        $own = @(Get-OwnSettings)
        if ($own.Count) { $lines += T 'ownSettings' @($own -join ', ') }
    }
    # The game's files: what the last check of this folder found.
    $game = Get-Game
    $differs = $false
    if (-not $game) { $lines += T 'noExe' }
    elseif (-not $config.verified -or "$($config.verifiedDir)" -ne $game) { $lines += T 'verNever' }
    else {
        $when = try { [datetime]::ParseExact("$($config.verified)", 'yyyy-MM-dd HH:mm', $inv).ToString((T 'date')) } catch { "$($config.verified)" }
        $note = T 'verNote' @([int]$config.verifiedFiles, ([double]$config.verifiedBytes / 1GB))
        $bad = T 'verBad' @("$($config.verifiedBad)" -split ',')
        $list = "$($config.verifiedList)"
        $lines += switch ("$($config.verifiedState)") {
            'recorded' { T 'verRecorded' @($when, $note) }
            'same' { if ($list) { T 'verListSame' @($when, $note, $list) } else { T 'verSame' @($when, $note) } }
            default { if ($list) { T 'verListDiffers' @($when, $bad, $list) } else { $differs = $true; T 'verDiffers' @($when, $bad) } }
        }
    }
    # (What a list of checksums says is not for the owner to accept: only a state of their own.)
    $ui.Accept.Visibility = $(if ($differs) { 'Visible' } else { 'Collapsed' })
    # Folded: only what is still to be done or looked at (●, ⚠, ✗), or that all is ready.
    $need = @($lines | Where-Object { "$_" -match '^[●⚠✗]' })
    $ui.Ready.Text = if ($config.readyOpen) { $lines -join "`n" } elseif ($need.Count) { $need -join "`n" } else { T 'readyAll' }
    if ($ui.ReadyMore) { $ui.ReadyMore.Text = T $(if ($config.readyOpen) { 'readyLess' } else { 'readyMore' }) }
    Show-Guide
    $ui.Foot.Text = T 'foot' @($(if ($built) { (Get-Item -LiteralPath $script:victory).LastWriteTime.ToString((T 'date')) } else { T 'missing' }), $script:version, $script:root, $launcherVersion)
}
# (Only one runtime at a time: while one runs there is nothing to start.)
function Show-Start {
    $runs = (Test-Running)
    $ui.Start.IsEnabled = -not $ui.Stop.IsEnabled -and -not $runs -and [bool]$script:victory
    $ui.Running.Visibility = $(if ($runs) { 'Visible' } else { 'Collapsed' })
    if ($ui.EndRuntime) { $ui.EndRuntime.Text = T 'endRuntime'; $ui.EndRuntime.Visibility = $ui.Running.Visibility }
    $x = $script:session
    $ui.Running.Text = if (-not $x) { T 'running' } elseif ($x.samples) { T 'runningNow' @($x.last, ($x.sum / $x.samples), (Format-Time ((Get-Date) - $x.first).TotalSeconds)) } else { T 'runningWait' }
}
# The runtime's programs that run (the fork's own name and victory.exe), ended when the question
# is answered with yes: for a runtime whose window is gone and whose program is still there.
function Stop-Runtime {
    $names = @(@('victory', "$($script:procName)") | Where-Object { $_ } | Select-Object -Unique)
    $found = @(Get-Process -Name $names -ErrorAction SilentlyContinue)
    if (-not $found.Count) { Show-Start; return }
    $said = @($found | ForEach-Object { T 'endOne' @("$($_.ProcessName).exe", $_.Id, $(try { $_.StartTime.ToString((T 'date')) } catch { '?' }), ($_.WorkingSet64 / 1GB)) }) -join "`n"
    if (-not (Show-Ask (T 'askEndTitle') (T 'askEnd' @($said, "`n")) (T 'askEndYes') (T 'askNo'))) { return }
    foreach ($one in $found) {
        try { Stop-Process -Id $one.Id -Force -ErrorAction Stop; Say (T 'ended' @("$($one.ProcessName).exe", $one.Id)) } catch { Say "! $($_.Exception.Message)" }
    }
    Show-Start
}
function Format-Time($seconds) {
    $seconds = [int]$seconds
    if ($seconds -lt 60) { T 'secs' @($seconds) } elseif ($seconds -lt 3600) { T 'mins' @([int][math]::Floor($seconds / 60)) }
    else { T 'hours' @([int][math]::Floor($seconds / 3600), [int][math]::Floor(($seconds % 3600) / 60)) }
}
# The title, started with the fork and the settings chosen. Its lines go to two files that are
# read while it runs: every frame rate the runtime says is a reading of this fork with these
# settings.
$script:session = $null
function Start-Title {
    Update-Form; Save-Config
    if (-not (Test-Game)) { return }
    if (-not $script:victory) { Say (T 'noBuildFound'); return }
    if (Test-Running) { Say (T 'running'); return }
    $a = Get-StartCommand
    # (Lossless Scaling, if asked for: opened before the game, which it then finds as a window.)
    if ($config.lossless) {
        $program = Find-Lossless
        if ($program -and -not (Get-Process LosslessScaling -ErrorAction SilentlyContinue)) { try { Start-Process -FilePath $program -WorkingDirectory (Split-Path $program); Say (T 'losslessStarted') } catch { Say "! $($_.Exception.Message)" } }
    }
    New-Item -ItemType Directory -Force (Join-Path $state 'logs') -ErrorAction SilentlyContinue | Out-Null
    $log = Join-Path $state 'logs\session.out'
    Remove-Item $log, "$log.err" -ErrorAction SilentlyContinue
    $paths = Get-PathSettings
    foreach ($k in $paths.Keys) { New-Item -ItemType Directory -Force $paths[$k] -ErrorAction SilentlyContinue | Out-Null }
    Say "— Start: $($a.Replace($script:root, '.')) —"
    # (Settings left over in this process are not the title's: only what the line says.)
    Get-ChildItem Env:VICTORY_* | Where-Object { $_.Name -notin 'VICTORY_CONFIG', 'VICTORY_GAME_DIR', 'VICTORY_CACHE_DIR', 'VICTORY_DATA_DIR' } | ForEach-Object { Remove-Item "Env:$($_.Name)" }
    if ($null -ne $script:cacheWas) { $env:VICTORY_CACHE_DIR = $script:cacheWas } else { Remove-Item Env:VICTORY_CACHE_DIR -ErrorAction SilentlyContinue }
    # (Its window is not shown: a script that asks something is answered with nothing, and goes on.)
    $nothing = Join-Path $state 'logs\session.in'; Set-Content -LiteralPath $nothing -Value '' -NoNewline
    $process = Start-Process powershell -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', $a -WorkingDirectory $script:root -WindowStyle Hidden -PassThru -RedirectStandardInput $nothing -RedirectStandardOutput $log -RedirectStandardError "$log.err"
    $set = Get-RunSet
    $script:session = @{ process = $process; fork = $script:fork; name = $(if ($script:fork.name) { $script:fork.name } else { 'victory' }); set = $set; run = Get-RunKey $set
        began = Get-Date; first = $null; log = $log; at = @{ seen = 0; rest = '' }; atErr = @{ seen = 0; rest = '' }; said = 0; told = 0; runtimeSpoke = $false; samples = 0; sum = 0.0; last = 0.0; keep = [bool]$config.log }
    Show-Start
}
# One look at what the title said: frame rates to the readings, its first other lines to the box.
function Step-Session {
    $x = $script:session
    if (-not $x) { return }
    $ended = $x.process.HasExited
    foreach ($line in @(Read-Lines $x.log $x.at) + @(Read-Lines "$($x.log).err" $x.atErr)) {
        if ($line -match '(\d+(?:\.\d+)?) fps, \d+(?:\.\d+)? ms/frame') {
            $fps = [double]::Parse($matches[1], $inv)
            if (-not $x.first) { $x.first = Get-Date }
            $x.samples++; $x.sum += $fps; $x.last = $fps
            $f = $x.fork
            $f.samples = [int]$f.samples + 1; $f.mean = [double]$f.mean + ($fps - [double]$f.mean) / $f.samples; $f.last = $fps
            $run = $f.runs[$x.run]
            if (-not $run) { $run = @{ set = $x.set; samples = 0; mean = 0.0; seconds = 0; played = '' }; $f.runs[$x.run] = $run }
            $run.samples = [int]$run.samples + 1; $run.mean = [double]$run.mean + ($fps - [double]$run.mean) / $run.samples
        } else {
            $plain = $line -replace ([char]27 + '\[[0-9;]*m'), ''
            # (The runtime's own lines begin with their time; before the first of them the start
            # script speaks: what it could not find, what it runs without.)
            if ($plain -match '^\s*\d{4}-\d\d-\d\dT\d\d:') { $x.runtimeSpoke = $true }
            if (-not $x.runtimeSpoke -and $script:starter -ne 'direct' -and $plain.Trim() -and $x.told -lt 12) {
                $x.told++
                Say (T 'starterSays' @("scripts\$($script:starter).ps1", $plain.Trim().Substring(0, [math]::Min(220, $plain.Trim().Length))))
            } elseif ($x.said -lt 40) {
                $x.said++
                Say $(if ($x.said -eq 40) { T 'sessionMore' } else { $plain.Substring(0, [math]::Min(170, $plain.Length)) })
            }
        }
    }
    if ($ended) { Complete-Session }
}
# The session is over (or the window closes while it runs): its time is added, its lines kept if asked.
function Complete-Session {
    $x = $script:session
    if (-not $x) { return }
    $script:session = $null
    $whole = [int]((Get-Date) - $x.began).TotalSeconds
    if ($x.first) {
        # (The time counts from the first frame rate said: what comes before is start-up.)
        $seconds = [int]((Get-Date) - $x.first).TotalSeconds; $now = (Get-Date).ToString('yyyy-MM-dd HH:mm', $inv)
        $x.fork.seconds = [int]$x.fork.seconds + $seconds; $x.fork.played = $now
        $run = $x.fork.runs[$x.run]; if ($run) { $run.seconds = [int]$run.seconds + $seconds; $run.played = $now }
        Say (T 'sessionEnd' @((Format-Time $seconds), ($x.sum / $x.samples), $x.samples))
        Add-History 'session' 'hSession' @($x.name, $seconds, [math]::Round($x.sum / $x.samples, 1), $x.samples, "$($config.save)") $x.set
    } else { Say (T 'sessionEndNone' @((Format-Time $whole))); Add-History 'session' 'hSessionNone' @($x.name, $whole) }
    if ($x.keep -and $x.process.HasExited) {
        try {
            $kept = Join-Path $state ('logs\{0}-{1}.log' -f ($x.name -replace '[^A-Za-z0-9_.-]+', '-'), $x.began.ToString('yyyyMMdd-HHmm'))
            Get-Content "$($x.log).err", $x.log -ErrorAction SilentlyContinue | Set-Content $kept -Encoding utf8
            Say (T 'sessionLog' @($kept))
        } catch { }
    }
    # (The two files the lines went to are of this session only.)
    if ($x.process.HasExited) { Remove-Item $x.log, "$($x.log).err", (Join-Path (Split-Path $x.log) 'session.in') -ErrorAction SilentlyContinue }
    Save-Config
    Show-Forks; Show-Fork
}

# One step at a time, its lines read from a file by a timer of the window's own thread.
$script:queue = New-Object System.Collections.Queue
$script:cacheWas = $env:VICTORY_CACHE_DIR
$script:step = $null
$script:stepNo = 0; $script:stepsAll = 0

# The bar: `$done` of `$total` (a total of 0: not known, a piece of the bar runs through it).
# It is moved by the window's own animation, every frame the screen shows: the timer only says
# where it is to go (the part done, a few times a second), and the bar glides there; the piece
# of a step of unknown length runs through evenly without the timer.
$script:barMode = ''; $script:barPart = 0.0
function Set-BarNow {
    # (Without animation: for a picture of the window, which has no frames.)
    foreach ($tab in '', '2') {
        $fill = $ui["ProgFill$tab"]; $wide = [math]::Max(0.0, $ui["ProgTrack$tab"].ActualWidth)
        $fill.BeginAnimation([Windows.FrameworkElement]::WidthProperty, $null); $fill.RenderTransform.BeginAnimation([Windows.Media.TranslateTransform]::XProperty, $null)
        if ($script:barMode -eq 'sweep') { $fill.Width = $wide * 0.3; $fill.RenderTransform.X = $wide * 0.35 } else { $fill.Width = $wide * $script:barPart; $fill.RenderTransform.X = 0 }
    }
}
function Set-BarPart($part) {
    $script:barPart = $part
    $glide = $script:barMode -eq 'part'
    foreach ($tab in '', '2') {
        $fill = $ui["ProgFill$tab"]; $wide = [math]::Max(0.0, $ui["ProgTrack$tab"].ActualWidth)
        if (-not $glide) { $fill.RenderTransform.BeginAnimation([Windows.Media.TranslateTransform]::XProperty, $null); $fill.RenderTransform.X = 0 }
        $move = New-Object Windows.Media.Animation.DoubleAnimation
        $move.To = $wide * $part; $move.Duration = [TimeSpan]::FromMilliseconds($(if ($glide) { 480 } else { 200 }))
        $fill.BeginAnimation([Windows.FrameworkElement]::WidthProperty, $move)
    }
    $script:barMode = 'part'
}
function Set-BarSweep {
    if ($script:barMode -eq 'sweep') { return }
    $started = $true
    foreach ($tab in '', '2') {
        $fill = $ui["ProgFill$tab"]; $wide = [math]::Max(0.0, $ui["ProgTrack$tab"].ActualWidth)
        # (A bar that is not laid out yet, on the tab not shown, begins at the next look.)
        if ($wide -le 0) { if ($ui["Prog$tab"].IsVisible) { $started = $false }; continue }
        $fill.BeginAnimation([Windows.FrameworkElement]::WidthProperty, $null); $fill.Width = $wide * 0.3
        $run = New-Object Windows.Media.Animation.DoubleAnimation
        $run.From = -$wide * 0.3; $run.To = $wide; $run.Duration = [TimeSpan]::FromMilliseconds(1300); $run.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever
        $fill.RenderTransform.BeginAnimation([Windows.Media.TranslateTransform]::XProperty, $run)
    }
    if ($started) { $script:barMode = 'sweep' }
}
function Show-Progress($title, $done, $total, $seconds, $unit = '') {
    $ui.Prog.Visibility = 'Visible'; $ui.Prog2.Visibility = 'Visible'
    $note = ''
    if ($total -gt 0) {
        $part = [math]::Max(0.0, [math]::Min(1.0, $done / $total))
        Set-BarPart $part
        $text = T 'progCount' @($title, [math]::Min($done, $total), $total, $unit)
        # (How long it still takes: by how long it took so far.)
        $left = if ($part -gt 0.02 -and $part -lt 1 -and $seconds -gt 3) { $seconds * (1 - $part) / $part } else { 0 }
        $note = if ($left -ge 90) { T 'progNote' @(($part * 100), (T 'mins' @([int][math]::Round($left / 60)))) }
            elseif ($left -ge 1) { T 'progNote' @(($part * 100), (T 'secs' @([int]([math]::Ceiling($left / 5) * 5)))) }
            else { T 'progPct' @(($part * 100)) }
    } else {
        Set-BarSweep
        $text = if ($done -gt 0) { T 'progSome' @($title, $done) } else { $title }
    }
    $ui.ProgText.Text = $text; $ui.ProgText2.Text = $text; $ui.ProgNote.Text = $note; $ui.ProgNote2.Text = $note
}
function Hide-Progress {
    $ui.Prog.Visibility = 'Collapsed'; $ui.Prog2.Visibility = 'Collapsed'
    $script:barMode = ''; $script:barPart = 0.0
    foreach ($tab in '', '2') {
        $ui["ProgFill$tab"].BeginAnimation([Windows.FrameworkElement]::WidthProperty, $null); $ui["ProgFill$tab"].Width = 0
        $ui["ProgFill$tab"].RenderTransform.BeginAnimation([Windows.Media.TranslateTransform]::XProperty, $null)
    }
}
# A step said it has `$n` done.
function Set-Done($s, $n) {
    $now = Get-Date; $since = ($now - $s.said).TotalSeconds
    if ($n -gt $s.done -and $since -gt 0.2) { $s.rate = ($n - $s.done) / $since; $s.pace = $n - $s.done }
    $s.done = $n; $s.said = $now
}
function Say($text) { foreach ($box in $ui.Out, $ui.Out2) { $box.AppendText("$text`r`n"); $box.ScrollToEnd() } }
# A question, asked in the window's own look and not in a box of Windows': a card over the
# window, which is dimmed meanwhile and waits. `$yes` and `$no` are what its two buttons say
# (Esc is no). True if the answer is yes. With `$shot`, the card is rendered to that file and
# nothing is asked (for whoever changes its look).
function Show-Ask($title, $text, $yes, $no, $shot = '') {
    [xml]$form = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="VIctory" SizeToContent="WidthAndHeight" ResizeMode="NoResize" WindowStartupLocation="CenterOwner" ShowInTaskbar="False"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" FontFamily="Segoe UI" Foreground="#f2eaff" UseLayoutRounding="True">
  <Border x:Name="Card" Margin="30" CornerRadius="16" Background="#fb140b2a" BorderBrush="#99c9a6ff" BorderThickness="1" Padding="26,22,26,20" Width="560">
    <Border.Effect><DropShadowEffect Color="#ff3d9a" BlurRadius="36" ShadowDepth="0" Opacity="0.4"/></Border.Effect>
    <StackPanel>
      <Grid>
        <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
        <Border Width="38" Height="38" CornerRadius="19" VerticalAlignment="Top" Margin="0,2,16,0">
          <Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#ff3d9a" Offset="0"/><GradientStop Color="#ff8a3d" Offset="1"/></LinearGradientBrush></Border.Background>
          <TextBlock Text="!" FontSize="22" FontWeight="Black" Foreground="#ffffff" HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Border>
        <StackPanel Grid.Column="1">
          <TextBlock x:Name="Head" FontSize="18" FontWeight="Bold" TextWrapping="Wrap" Margin="0,0,0,8"/>
          <TextBlock x:Name="Body" FontSize="13" TextWrapping="Wrap" LineHeight="19" Opacity="0.92"/>
        </StackPanel>
      </Grid>
      <StackPanel x:Name="Buttons" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,22,0,0"/>
    </StackPanel>
  </Border>
</Window>
'@
    $box = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $form))
    $card = $box.FindName('Card'); $box.FindName('Head').Text = "$title"; $box.FindName('Body').Text = "$text"
    $refuse = New-Object Windows.Controls.Button
    $refuse.Style = $window.FindResource('Quiet'); $refuse.Content = "$no"; $refuse.IsCancel = $true; $refuse.FontSize = 13; $refuse.MinWidth = 110; $refuse.Margin = New-Object Windows.Thickness 0, 0, 10, 0; $refuse.VerticalAlignment = 'Center'
    $accept = New-Object Windows.Controls.Button
    $accept.Style = $window.FindResource('Go'); $accept.Content = "$yes"; $accept.FontSize = 13.5; $accept.VerticalAlignment = 'Center'
    $accept.Add_Click({ param($from, $e) [Windows.Window]::GetWindow($from).DialogResult = $true })
    [void]$box.FindName('Buttons').Children.Add($refuse); [void]$box.FindName('Buttons').Children.Add($accept)
    # (Moved by its card, as the window is by its upper part.)
    $card.Add_MouseLeftButtonDown({ param($from, $e) try { [Windows.Window]::GetWindow($from).DragMove() } catch { } })
    if ($shot) {
        $card.Measure((New-Object Windows.Size 2000, 2000)); $card.Arrange((New-Object Windows.Rect $card.DesiredSize)); $card.UpdateLayout()
        $bmp = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]$card.DesiredSize.Width), ([int]$card.DesiredSize.Height), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
        $bmp.Render($card)
        $enc = New-Object Windows.Media.Imaging.PngBitmapEncoder; $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
        $f = [IO.File]::Create($shot); try { $enc.Save($f) } finally { $f.Close() }
        return $false
    }
    if ($script:scale -lt 1) { $card.LayoutTransform = New-Object Windows.Media.ScaleTransform $script:scale, $script:scale }
    # (Over the launcher's window if that is there already; else in the screen's middle.)
    try { $box.Owner = $window } catch { $box.WindowStartupLocation = 'CenterScreen'; $box.Topmost = $true }
    $ui.Shade.Visibility = 'Visible'
    try { [bool]$box.ShowDialog() } finally { $ui.Shade.Visibility = 'Collapsed' }
}
# What a file got since the last look, as whole lines (`$at.seen`: where the look ended;
# `$at.rest`: the piece of a line not finished yet). A line may end with a return alone, as the
# lines a program writes over and over do.
function Read-Lines($file, $at) {
    if (-not (Test-Path -LiteralPath $file)) { return @() }
    try {
        $fs = [IO.File]::Open($file, 'Open', 'Read', 'ReadWrite'); $fs.Position = [long]$at.seen
        $sr = New-Object IO.StreamReader($fs); $text = "$($at.rest)" + $sr.ReadToEnd(); $at.seen = $fs.Position; $sr.Close()
    } catch { return @() }
    $parts = $text -split "`r`n|`n|`r"
    $at.rest = $parts[-1]
    if ($parts.Count -gt 1) { @($parts[0..($parts.Count - 2)] | Where-Object { $_.Trim() }) } else { @() }
}
function Set-Busy([bool]$busy) {
    foreach ($n in 'All', 'Shaders', 'Warm', 'Clear', 'Verify', 'Accept', 'Start') { $ui[$n].IsEnabled = -not $busy }
    # (A step is a command of the runtime: a fork's that does not have it has no such step.)
    if (-not $script:can.shaders) { $ui.Shaders.IsEnabled = $false; $ui.Shaders.ToolTip = T 'noCommand' @('shaders') } else { $ui.Shaders.ToolTip = $null }
    if (-not $script:can.warm) { $ui.Warm.IsEnabled = $false; $ui.Warm.ToolTip = T 'noCommand' @('warm') } else { $ui.Warm.ToolTip = $null }
    if (-not ($script:can.shaders -or $script:can.warm)) { $ui.All.IsEnabled = $false }
    if (-not $script:victory) { $ui.Start.IsEnabled = $false }
    # (The driver's cache this clears is NVIDIA's: without one there is nothing to clear.)
    if (-not (Test-Path $driverCache)) { $ui.Clear.IsEnabled = $false }
    $ui.Stop.IsEnabled = $busy; $ui.Stop2.IsEnabled = $busy
    Show-ForkButtons
    Show-Guide
}
function Start-Step($step) {
    $script:step = $step
    Say "— $($step.title) —"
    if ($step.kind -eq 'clear') {
        $files = Get-DriverFiles
        if (Test-Running) { Say (T 'stillRunning') }
        elseif (-not $files.Count) { Say (T 'nothingToDelete') }
        else {
            $n = 0; foreach ($f in $files) { try { Remove-Item $f.FullName -Force -ErrorAction Stop; $n++ } catch { } }
            Say (T 'deleted' @($n, $files.Count))
            $script:fork.warmed = 0; Save-Config
        }
        $script:step = $null; return
    }
    # (A step that only says which steps come next: a build's, once the download is there to read.)
    if ($step.kind -eq 'plan') { & $step.make $step; $script:step = $null; return }
    $step.began = Get-Date; $step.done = 0; $step.total = 0; $step.said = $step.began; $step.rate = 0.0; $step.pace = 0; $step.unit = ''; $step.result = $null
    if ($step.kind -eq 'check') {
        # (On threads of its own; the timer looks at how far it is.)
        $step.unit = T 'unitMb'
        $step.check = New-Object VIctoryLauncher.FileCheck
        $step.check.Start($step.game, [math]::Min(8, (Get-Load).cores))
        return
    }
    $out = Join-Path $state "launcher-$($step.kind).out"
    Remove-Item $out, "$out.err" -ErrorAction SilentlyContinue
    $step.out = $out; $step.at = @{ seen = 0; rest = '' }; $step.atErr = @{ seen = 0; rest = '' }; $step.lines = New-Object Collections.Generic.List[string]
    if ($step.kind -eq 'tool') {
        # A program other than the runtime (git, cargo, winget), in a folder of its own. What it is
        # called with may be known only now (a build's, once the download is there).
        # (A step may say first that it cannot be done yet, and why: then nothing is run.)
        if ($step.ready -is [scriptblock] -and -not (& $step.ready $step)) { $script:queue.Clear(); $script:step = $null; return }
        $list = @(if ($step.args -is [scriptblock]) { & $step.args $step } else { $step.args })
        $dir = if ($step.dir -is [scriptblock]) { & $step.dir $step } else { $step.dir }
        if (-not $dir -or -not (Test-Path -LiteralPath $dir -PathType Container)) { $dir = $state }
        if (-not $list.Count -or -not $step.exe) { Say (T 'stepNothing'); $script:queue.Clear(); $script:step = $null; return }
        $line = @($list | ForEach-Object { if ("$_" -match '[\s"]') { '"' + "$_".TrimEnd('\').Replace('"', '\"') + '"' } else { "$_" } }) -join ' '
        Say "> $([IO.Path]::GetFileNameWithoutExtension($step.exe)) $line"
        try {
            $step.process = Start-Process -FilePath $step.exe -ArgumentList $line -WorkingDirectory $dir -WindowStyle Hidden -PassThru -RedirectStandardOutput $out -RedirectStandardError "$out.err" -ErrorAction Stop
            $null = $step.process.Handle
            Set-StepLoad $step.process
        } catch { Say "! $($_.Exception.Message)"; $script:queue.Clear(); $script:step = $null }
        return
    }
    # (The fork's own cache folder, if the launcher gives it one: see Get-PathSettings.)
    $cache = (Get-PathSettings).VICTORY_CACHE_DIR
    if ($cache) { $env:VICTORY_CACHE_DIR = $cache } elseif ($null -ne $script:cacheWas) { $env:VICTORY_CACHE_DIR = $script:cacheWas } else { Remove-Item Env:VICTORY_CACHE_DIR -ErrorAction SilentlyContinue }
    Get-ChildItem Env:VICTORY_* | Where-Object { $_.Name -notin 'VICTORY_CONFIG', 'VICTORY_GAME_DIR', 'VICTORY_CACHE_DIR', 'VICTORY_DATA_DIR' } | ForEach-Object { Remove-Item "Env:$($_.Name)" }
    foreach ($k in $step.env.Keys) { Set-Item "Env:$k" $step.env[$k] }
    $step.began = Get-Date; $step.said = $step.began
    $fixed = Get-StarterSettings
    if ($fixed.Count -and $step.kind -in 'shaders', 'warm') { Say (T 'preparedWith' @($fixed.Count, "scripts\$($script:starter).ps1")) }
    # (How many shaders there are is what the last translation counted, if there was one.)
    if ($step.kind -eq 'shaders') { $step.total = [int]$script:fork.shaderCount }
    $step.process = Start-Process -FilePath $script:victory -ArgumentList $step.args -WorkingDirectory $script:root -WindowStyle Hidden -PassThru -RedirectStandardOutput $out -RedirectStandardError "$out.err"
    # (Windows PowerShell forgets a process's exit code unless its handle was asked for while it ran.)
    $null = $step.process.Handle
    Set-StepLoad $step.process
}
# A preparation step's settings: what the start script sets whatever is chosen, the card chosen,
# then the step's own.
function Get-StepSettings($own) {
    $all = @{}; $fixed = Get-StarterSettings
    foreach ($k in $fixed.Keys) { $all[$k] = $fixed[$k] }
    $cardSwitch = Get-AdapterSwitch
    if ($cardSwitch -and $config.adapter) { $all[$cardSwitch] = "$($config.adapter)" }
    foreach ($k in $own.Keys) { $all[$k] = $own[$k] }
    $all
}
# The switch the fork's program has for which graphics card it uses ('' if it has none).
function Get-AdapterSwitch { foreach ($name in 'VICTORY_D3D12_ADAPTER', 'VICTORY_ADAPTER') { if ($script:knows[$name]) { return $name } }; '' }
# How much of the computer a step may take (what is chosen under PREPARATION): so many of the
# processors, and a priority.
function Get-Load {
    $all = [Environment]::ProcessorCount
    switch ("$($config.load)") {
        'gentle' { @{ cores = [math]::Max(1, [int][math]::Floor($all / 2)); priority = 'BelowNormal'; all = $all; name = 'loadGentle' } }
        'background' { @{ cores = [math]::Max(1, [int][math]::Floor($all / 4)); priority = 'Idle'; all = $all; name = 'loadBackground' } }
        default { @{ cores = $all; priority = 'Normal'; all = $all; name = 'loadFull' } }
    }
}
# A step's program is given that: the last so many processors (the first are where the rest of
# the computer's work tends to be) and the priority. What it starts in turn (a build's compilers)
# inherits both.
function Set-StepLoad($process) {
    $l = Get-Load
    if (-not $process -or $l.cores -ge $l.all) { return }
    try {
        $process.PriorityClass = $l.priority
        if ($l.all -le 64) {
            $mask = [uint64]0
            for ($i = $l.all - $l.cores; $i -lt $l.all; $i++) { $mask = $mask -bor ([uint64]1 -shl $i) }
            $process.ProcessorAffinity = [IntPtr][long]$mask
        }
        Say (T 'loadSaid' @($l.cores, $l.all, (T $l.name)))
    } catch { }
}
function Show-Load {
    $ui.LoadSay.Text = T 'loadSay'
    $all = [Environment]::ProcessorCount
    foreach ($n in 'LoadFull', 'LoadGentle', 'LoadBackground') {
        $key = $n.Substring(0, 1).ToLowerInvariant() + $n.Substring(1)
        $ui[$n].Content = T $key
        $ui[$n].IsChecked = ("$($ui[$n].Tag)" -eq $(if ("$($config.load)" -in 'gentle', 'background') { "$($config.load)" } else { 'full' }))
    }
    $ui.LoadFull.ToolTip = T 'loadFullTip'
    $ui.LoadGentle.ToolTip = T 'loadGentleTip' @([math]::Max(1, [int][math]::Floor($all / 2)), $all)
    $ui.LoadBackground.ToolTip = T 'loadBackgroundTip' @([math]::Max(1, [int][math]::Floor($all / 4)), $all)
}
function Add-Step($kind) {
    $game = Split-Path $ui.Exe.Text.Trim()
    switch ($kind) {
        'clear' { $script:queue.Enqueue(@{ kind = 'clear'; title = T 'stepClear' }) }
        'shaders' { $script:queue.Enqueue(@{ kind = 'shaders'; title = T 'stepShaders'; args = @('shaders', "`"$game`""); env = (Get-StepSettings @{}); prepared = (Get-PreparedKey) }) }
        'warm' { $script:queue.Enqueue(@{ kind = 'warm'; title = T 'stepWarm'; args = @('warm', '--used', '--again'); env = (Get-StepSettings @{ VICTORY_PIPELINE_BOOK = '1' }); prepared = (Get-PreparedKey) }) }
        # (The check of the game's files is the launcher's own: see FileCheck above.)
        'verify' { $script:queue.Enqueue(@{ kind = 'check'; title = T 'stepVerify'; game = $game; record = $false }) }
        'record' { $script:queue.Enqueue(@{ kind = 'check'; title = T 'stepRecord'; game = $game; record = $true }) }
        'list' { $script:queue.Enqueue(@{ kind = 'check'; title = T 'stepRecord'; game = $game; record = $false; list = $MakeList }) }
    }
}

# ---- The check of the game's files against a list of checksums ----
# A list: lines of `<sha256> <bytes> <path>`, and before them lines that begin with # (`# title: `
# its name, `# folder: ` the folder a state of one's own was written down of).
function Read-List($file) {
    $list = @{ title = [IO.Path]::GetFileNameWithoutExtension($file); folder = ''; files = @{} }
    foreach ($line in [IO.File]::ReadAllLines($file)) {
        if ($line.StartsWith('#')) {
            if ($line -match '^# title: (.+)$') { $list.title = $matches[1].Trim() }
            elseif ($line -match '^# folder: (.+)$') { $list.folder = $matches[1].Trim() }
            continue
        }
        $parts = $line.Split(' ', 3)
        if ($parts.Count -eq 3) { $list.files[$parts[2]] = @($parts[0], [long]$parts[1]) }
    }
    $list
}
function Write-List($file, $title, $folder, $check) {
    $lines = New-Object Collections.Generic.List[string]
    $lines.Add('# VIctory launcher checksums 1'); $lines.Add("# title: $title")
    if ($folder) { $lines.Add("# folder: $folder") }
    for ($i = 0; $i -lt $check.Names.Count; $i++) { if ($check.Hashes[$i]) { $lines.Add("$($check.Hashes[$i]) $($check.Sizes[$i]) $($check.Names[$i])") } }
    New-Item -ItemType Directory -Force (Split-Path $file) -ErrorAction SilentlyContinue | Out-Null
    [IO.File]::WriteAllLines($file, $lines)
}
# The list that comes with the launcher and is of this copy: the one most of whose files are
# there with their sizes (half of them at least), else none.
function Find-List($check) {
    $folder = Join-Path $PSScriptRoot 'checksums'
    if (-not (Test-Path -LiteralPath $folder)) { return $null }
    $sizes = @{}; for ($i = 0; $i -lt $check.Names.Count; $i++) { $sizes[$check.Names[$i]] = $check.Sizes[$i] }
    $best = $null; $most = 0
    foreach ($file in Get-ChildItem -LiteralPath $folder -Filter '*.txt') {
        $list = try { Read-List $file.FullName } catch { continue }
        $same = 0; foreach ($name in $list.files.Keys) { if ($sizes.ContainsKey($name) -and $sizes[$name] -eq $list.files[$name][1]) { $same++ } }
        if ($same -gt $most -and $same * 2 -ge $list.files.Count) { $best = $list; $most = $same }
    }
    $best
}
# The check has read everything: what it found, said in the lines and kept.
function Complete-Check($s) {
    $c = $s.check; $seconds = [int]((Get-Date) - $s.began).TotalSeconds
    if ($c.Failed) { Say (T 'chkFailed' @($c.Failed)); return }
    $bytes = 0.0; $unreadable = @()
    for ($i = 0; $i -lt $c.Names.Count; $i++) { if ($c.Hashes[$i]) { $bytes += $c.Sizes[$i] } else { $unreadable += $i } }
    $read = $c.Names.Count - $unreadable.Count
    foreach ($i in $unreadable | Select-Object -First 20) { Say (T 'chkUnreadable' @($c.Names[$i], $c.Errors[$i])) }
    if ($s.list) {
        # (For whoever makes a list to go with the launcher.)
        Write-List $s.list $(if ($ListTitle) { $ListTitle } else { Split-Path $s.game -Leaf }) '' $c
        Say (T 'chkWrote' @($s.list)); return
    }
    $own = Join-Path $state 'game-files.txt'
    $list = if ($s.record) { $null } else { Find-List $c }
    $kept = $null
    if (-not $list -and -not $s.record -and (Test-Path -LiteralPath $own)) {
        $kept = try { Read-List $own } catch { $null }
        if ($kept -and $kept.folder -ne $s.game) { $kept = $null }
    }
    $state1 = 'same'; $changed = 0; $missing = 0; $name1 = ''
    if ($list -or $kept) {
        $against = if ($list) { $list } else { $kept }
        if ($list) { $name1 = $list.title; Say (T 'chkList' @($list.title, $list.files.Count)) } else { Say (T 'chkNoList') }
        $said = 0; $there = @{}
        for ($i = 0; $i -lt $c.Names.Count; $i++) {
            $there[$c.Names[$i]] = $true
            if (-not $c.Hashes[$i]) { continue }
            $was = $against.files[$c.Names[$i]]
            if (-not $was) { if ($said -lt 40) { Say (T 'chkExtra' @($c.Names[$i])) }; $said++ }
            elseif ($was[0] -ne $c.Hashes[$i]) { $changed++; if ($said -lt 40) { Say (T 'chkChanged' @($c.Names[$i])) }; $said++ }
        }
        foreach ($name in $against.files.Keys) { if (-not $there[$name]) { $missing++; if ($said -lt 40) { Say (T 'chkMissing' @($name)) }; $said++ } }
        if ($said -gt 40) { Say (T 'chkMore' @($said - 40)) }
        if ($changed -or $missing -or $unreadable.Count) {
            $state1 = 'differs'; Say (T 'chkDiffers' @($read, ($bytes / 1GB), $seconds, (T 'verBad' @($changed, $missing, $unreadable.Count))))
        } else { Say (T 'chkSame' @($read, ($bytes / 1GB), $seconds)) }
    } else {
        # No list of this copy, and no state of it yet (or a new one is asked for): written down.
        if (-not $s.record) { Say (T 'chkNoList') }
        Write-List $own (Split-Path $s.game -Leaf) $s.game $c
        $state1 = if ($unreadable.Count) { 'differs' } else { 'recorded' }
        Say (T 'chkRecorded' @($read, ($bytes / 1GB), $seconds, $own))
    }
    $config.verified = (Get-Date).ToString('yyyy-MM-dd HH:mm', $inv); $config.verifiedDir = $s.game; $config.verifiedState = $state1
    $config.verifiedFiles = $read; $config.verifiedBytes = $bytes; $config.verifiedBad = "$changed,$missing,$($unreadable.Count)"; $config.verifiedList = $name1
    Save-Config
    Add-History 'check' "hCheck_$state1" @($read, [math]::Round($bytes / 1GB, 1), $name1, $changed, $missing, $unreadable.Count)
}
$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(250)
$timer.Add_Tick({
    Step-Session
    if ($Start -and $script:startedHere -and -not $script:session) { $window.Close(); return }
    Step-Forks
    Step-Self
    Step-Pc
    $s = $script:step
    if ($null -eq $s) {
        if ($script:queue.Count) {
            if (-not $ui.Stop.IsEnabled) { $script:stepNo = 0; $script:stepsAll = 0 }
            Set-Busy $true; $script:stepNo++; $script:stepsAll = [math]::Max($script:stepsAll, $script:stepNo + $script:queue.Count - 1)
            Start-Step $script:queue.Dequeue()
        }
        elseif ($ui.Stop.IsEnabled) { Set-Busy $false; Hide-Progress; Show-Ready; if ($Prepare -or $Verify -or $MakeList -or $Install -or $Run) { $window.Close() } }
        # (Buttons clicked from the command line that began no step: done once the PC check's measure is.)
        elseif ($Run -and -not $script:pcMeasuring) { if ($script:pc) { Say "speed $([int]$script:pc.speed)" }; $window.Close() }
        Show-Start
        return
    }
    $title = if ($script:stepsAll -gt 1) { T 'stepOf' @($s.title, $script:stepNo, $script:stepsAll) } else { $s.title }
    if ($s.kind -eq 'check') {
        Show-Progress $title ([int]($s.check.Done / 1MB)) ([int]($s.check.Total / 1MB)) ((Get-Date) - $s.began).TotalSeconds $s.unit
        if ($s.check.Finished) { Complete-Check $s; $script:step = $null }
        return
    }
    # What it said since the last look (looked at once more after it ended, for its last lines).
    $ended = $s.process.HasExited
    $lines = @(Read-Lines $s.out $s.at)
    if ($s.kind -eq 'tool') {
        foreach ($line in $lines) { $s.lines.Add($line) }
        foreach ($line in $lines + @(Read-Lines "$($s.out).err" $s.atErr)) {
            $quiet = $false
            # git says how far a download is, cargo each package it builds; what is written over
            # and over (a bar of signs) is not a line.
            if ($line -match '(Receiving objects|Resolving deltas|Updating files):\s+(\d+)%') { $s.total = 100; Set-Done $s ([int]$matches[2]); $s.unit = '%'; $quiet = $true }
            elseif ($line -match '^\s*(Compiling|Checking)\s') { $s.total = 0; Set-Done $s ($s.done + 1); $quiet = ($s.done % 20) -ne 0 }
            elseif ($line -match '^\s*(Counting|Compressing) objects|^remote: (Counting|Compressing|Enumerating)') { $quiet = $true }
            elseif ($line -match '^[\s\-\\|/█▒░0-9.,%KMGTiB]+$') { $quiet = $true }
            if (-not $quiet) { Say ($line.Substring(0, [math]::Min(170, $line.Length))) }
        }
    } else {
        foreach ($line in $lines) {
            # What the step says of how far it is goes to the bar (and every thousandth to the lines).
            $quiet = $false
            if ($line -match '^\s*\d+ pipelines known.*; (\d+) to make') { $s.total = [int]$matches[1]; Set-Done $s 0 }
            elseif ($line -match '^\s*(\d+) of (\d+), ') { $s.total = [int]$matches[2]; Set-Done $s ([int]$matches[1]); $quiet = ([int]$matches[1] % 1000) -ne 0 }
            elseif ($line -match '^\s*(\d+) made in ') { Set-Done $s ([int]$matches[1]); $s.total = $s.done }
            elseif ($line -match '^\s*(\d+) shaders in the cache(, \d+ do not translate)?') {
                Set-Done $s ([int]$matches[1])
                if ($matches[2]) { $s.total = $s.done; $script:fork.shaderCount = $s.done }
                elseif ($s.done -gt $s.total) { $s.total = 0 }
                else { $quiet = ($s.done % 5000) -ne 0 }
            }
            if (-not $quiet) { Say ($line.Substring(0, [math]::Min(150, $line.Length))) }
        }
    }
    # The bar, between two sayings as far as the step's speed takes it.
    $shown = $s.done + [math]::Min([double]$s.pace, $s.rate * ((Get-Date) - $s.said).TotalSeconds)
    Show-Progress $title ([int]$shown) $s.total ((Get-Date) - $s.began).TotalSeconds $s.unit
    if ($ended) {
        $ok = $s.process.ExitCode -eq 0
        Say $(if ($ok) { T 'done' @([int]((Get-Date) - $s.began).TotalSeconds) } else { T 'failed' @($s.process.ExitCode, $s.out) })
        # (A translation made with other switches than the last one starts the preparation anew.)
        if ($ok -and $s.kind -eq 'shaders') { if ("$($script:fork.prepared)" -ne "$($s.prepared)") { $script:fork.warmed = '' }; $script:fork.translated = $script:version; $script:fork.prepared = "$($s.prepared)"; Save-Config }
        if ($ok -and $s.kind -eq 'warm') { $script:fork.warmed = $script:version; Find-DriverId $s.began; Save-Config }
        Add-History 'step' $(if ($ok) { 'hStepDone' } else { 'hStepFailed' }) @($s.title, $(if ($ok) { [int]((Get-Date) - $s.began).TotalSeconds } else { $s.process.ExitCode }))
        if ($ok -and $s.then) { & $s.then $s }
        if (-not $ok -and $s.fail) { & $s.fail $s }
        if (-not $ok) { $script:queue.Clear(); Hide-Progress }
        $script:step = $null
    }
})

$ui.Browse.Add_Click({
    $d = New-Object System.Windows.Forms.OpenFileDialog
    $d.Filter = T 'pickExeFilter'; $d.Title = T 'pickExe'
    if ($d.ShowDialog() -eq 'OK') { $ui.Exe.Text = $d.FileName; Update-Form; Save-Config }
})
# Another fork: what it has is looked up anew.
function Use-Runtime {
    Set-Runtime $ui.Runtime.Text
    if ($script:victory) { $ui.Runtime.Text = $script:root }
    Update-Form; Show-Ready; if (-not $ui.Stop.IsEnabled) { Set-Busy $false }; Show-Start
    Show-Forks
}
$ui.BrowseRuntime.Add_Click({
    $d = New-Object System.Windows.Forms.FolderBrowserDialog
    $d.Description = T 'pickRuntime'; $d.ShowNewFolderButton = $false
    if ($script:root -and (Test-Path -LiteralPath $script:root)) { $d.SelectedPath = $script:root }
    if ($d.ShowDialog() -eq 'OK') { $ui.Runtime.Text = $d.SelectedPath; Use-Runtime; Save-Config }
})
$ui.Runtime.Add_LostFocus({ if ($ui.Runtime.Text.Trim().TrimEnd('\') -ne $script:root) { Use-Runtime } })
$ui.Runtime.Add_KeyDown({ param($from, $e) if ($e.Key -eq 'Return') { Use-Runtime } })
$ui.BgPick.Add_Click({
    $d = New-Object System.Windows.Forms.OpenFileDialog
    $d.Filter = T 'pickPictureFilter'; $d.Title = T 'pickPicture'
    if ($d.ShowDialog() -eq 'OK') { Set-OwnBackdrop $d.FileName }
})
$ui.BgReset.Add_Click({ Clear-OwnBackdrop })
$ui.LangDe.Add_Click({ Set-Language 'de' })
$ui.LangEn.Add_Click({ Set-Language 'en' })
# The profiles are quick ways to set the picture's fields ("smaller" is what play-nvidia.ps1 -Smaller is).
$ui.P4k.Add_Click({ Set-Choice 'output' ''; Set-Choice 'renderScale' ''; Set-Choice 'upscaler' ''; Update-Form })
$ui.PSmall.Add_Click({ Set-Choice 'output' '2560x1440'; Set-Choice 'renderScale' '0.75'; Set-Choice 'upscaler' ''; Update-Form })
$ui.PS.Add_Click({ Set-Choice 'output' ''; Set-Choice 'renderScale' ''; Set-Choice 'upscaler' ''; Update-Form })
$ui.PCustom.Add_Click({ Update-Form })
foreach ($n in 'Rt', 'Panel', 'Log', 'Safe') { $ui[$n].Add_Click({ Update-Form }) }
$ui.Exe.Add_TextChanged({ Update-Form; Show-Ready })
$ui.Shaders.Add_Click({ Read-Form; Save-Config; if (Test-Game) { Add-Step 'shaders' } })
$ui.Warm.Add_Click({ Read-Form; Save-Config; Add-Step 'warm' })
$ui.Clear.Add_Click({ Add-Step 'clear' })
# Everything the runtime's fork has a command for; the driver's cache first if the translator changed.
function Add-All {
    if ("$($script:fork.translated)" -ne $script:version -or "$($script:fork.warmed)" -ne $script:version) { Add-Step 'clear' }
    if ($script:can.shaders) { Add-Step 'shaders' }
    if ($script:can.warm) { Add-Step 'warm' }
}
$ui.All.Add_Click({ Read-Form; Save-Config; if (Test-Game) { Add-All } })
$ui.Verify.Add_Click({ Read-Form; Save-Config; if (Test-Game) { Add-Step 'verify' } })
$ui.Accept.Add_Click({ Read-Form; Save-Config; if (Test-Game) { Add-Step 'record' } })
$ui.Stop.Add_Click({
    $script:queue.Clear()
    if ($script:step -and $script:step.check) { $script:step.check.Stop = $true; $script:step = $null; Say (T 'cancelled') }
    if ($script:step -and $script:step.process -and -not $script:step.process.HasExited) {
        # (Its own helpers too: a warm-up runs the pipelines in processes of its own.)
        & taskkill /PID $script:step.process.Id /T /F | Out-Null
        Say (T 'cancelled')
    }
    Hide-Progress
})
$ui.Start.Add_Click({ Start-Title })
$ui.Stop2.Add_Click({ $ui.Stop.RaiseEvent((New-Object Windows.RoutedEventArgs -ArgumentList ([Windows.Controls.Primitives.ButtonBase]::ClickEvent))) })
foreach ($n in 'LoadSay', 'LoadFull', 'LoadGentle', 'LoadBackground', 'ReadyMore', 'EndRuntime') { $ui[$n] = $window.FindName($n) }
$ui.ReadyMore.Add_MouseLeftButtonUp({ $config.readyOpen = -not [bool]$config.readyOpen; Show-Ready; Save-Config })
$ui.EndRuntime.Add_MouseLeftButtonUp({ Stop-Runtime })
foreach ($n in 'LoadFull', 'LoadGentle', 'LoadBackground') { $ui[$n].Add_Click({ param($from, $e) $config.load = "$($from.Tag)"; Save-Config }) }
$ui.TabPlayPick.Add_Click({ Set-Tab 'play' })
$ui.TabForksPick.Add_Click({ Set-Tab 'forks' })
$ui.TabPcPick.Add_Click({ Set-Tab 'pc' })
$ui.TabSavesPick.Add_Click({ Set-Tab 'saves' })
$ui.TabHistoryPick.Add_Click({ Set-Tab 'history' })
$window.Add_Closing({ $timer.Stop(); Read-Form; Complete-Session; Save-Config })

# The second tab's part of the launcher.
. (Join-Path $PSScriptRoot 'launcher-forks.ps1')
# The third tab's.
. (Join-Path $PSScriptRoot 'launcher-pc.ps1')
# The steps for someone new.
. (Join-Path $PSScriptRoot 'launcher-guide.ps1')
# The saves' tab, and what was done.
. (Join-Path $PSScriptRoot 'launcher-saves.ps1')
. (Join-Path $PSScriptRoot 'launcher-history.ps1')
# The web, and the launcher's own update.
. (Join-Path $PSScriptRoot 'launcher-update.ps1')

Set-Texts
Show-Backdrop
Update-Form
Show-Ready
if (-not $script:fork.driverCache -and (Test-Path $driverCache)) { Find-DriverId ((Get-Date).AddYears(-1)) ; Show-Ready }
Set-Busy $false
Show-Start
# (Opened on the steps as long as the game or a fork is missing.)
Set-Tab $(if (Test-Ready) { 'play' } else { 'guide' })
if ($SelfUpdate) { Invoke-SelfLine $SelfUpdate; exit 0 }
Start-SelfCheck

# For whoever changes it: clicks by name, as the mouse would make them (pills and switches, and
# choices as key=value; background=<file> takes a picture, background= removes it). Nothing that
# starts or prepares can be clicked this way.
if ($Poke) {
    foreach ($item in ($Poke -split ',')) {
        $item = $item.Trim(); if (-not $item) { continue }
        $click = New-Object Windows.RoutedEventArgs -ArgumentList ([Windows.Controls.Primitives.ButtonBase]::ClickEvent)
        $key, $value = $item -split '=', 2
        if ($key -eq 'background') { if ($value) { Set-OwnBackdrop $value } else { Clear-OwnBackdrop }; continue }
        if ($key -eq 'runtime') { $ui.Runtime.Text = $value; Use-Runtime; continue }
        if ($key -eq 'tab') { Set-Tab $value; continue }
        # (ask=install or ask=uninstall with -Shot: the question's card as a picture, in place of the window.)
        if ($key -eq 'ask' -and $Shot) {
            if ($value -eq 'self') {
                $sample = "## Deutsch`n**Neu in 1.3.0**`n- **Ein Beispiel.** So steht hier, was ein Release an Neuem bringt.`n- Und ein zweiter Punkt.`n## English`n**New in 1.3.0**`n- **An example.** This is where what a release brings is said.`n- And a second item."
                $null = Show-Ask (T 'askSelfTitle') (T 'askSelfNotes' @("github.com/$($script:selfRepo), v1.3.0", (Format-SelfNotes $sample), 3, 'D:\VIctory-Launcher', "`n")) (T 'askSelfYes') (T 'askSelfNo') $ShotOut
            }
            elseif ($value -eq 'uninstall') { $null = Show-Ask (T 'askUninstallTitle' @('Example')) (T 'askUninstall' @('D:\forks\owner-example', 'Example', "`n")) (T 'askUninstallYes') (T 'askNo') $ShotOut }
            else { $null = Show-Ask (T 'askInstallTitle' @('Example')) (T 'askInstall' @('Example', 'https://github.com/owner/example.git', "`n")) (T 'askInstallYes') (T 'askNo') $ShotOut }
            exit 0
        }
        if ($key -eq 'pick') { Select-Fork $value; continue }
        # (part=overview, part=general or part=settings: which part of the project chosen is shown.)
        if ($key -eq 'part') { $script:forkTab = $value; Show-Fork; continue }
        # (load=gentle or load=background: the choice under PREPARATION; card=<name>: the graphics card.)
        if ($key -eq 'load') { $config.load = $value; Show-Load; continue }
        # (ready=open or ready=folded: the lines under PREPARATION.)
        if ($key -eq 'ready') { $config.readyOpen = ($value -eq 'open'); Show-Ready; continue }
        if ($key -eq 'card') { $config.adapter = $value; Update-Form; Show-Pc; continue }
        # (cards=<name>, after tab=pc: one more card than this computer has, to see the choice of card.)
        if ($key -eq 'cards') { if ($script:pc) { $script:pc.cards = @($script:pc.cards) + @(@{ name = $value; memory = [double]2GB; driver = '' }); Show-Pc }; continue }
        # (self=3: the button of the launcher's own update, as with so many files differing.)
        if ($key -eq 'self') { $script:self = @{ kind = 'files'; theirs = ''; error = ''; files = @(1..[int]$value | ForEach-Object { @{ path = "file-$_"; sha = '' } }) }; Show-Self; continue }
        if ($key -eq 'save') { $config.save = $value; Show-Saves; Update-Form; continue }
        if ($key -eq 'saves') { $what, $name = $value -split ':', 2; if ($what -eq 'use') { Use-Save "$name" } else { Invoke-Save $what $name }; continue }
        if ($key -eq 'language') { if ($value -in 'de', 'en') { Set-Language $value } else { throw "-Poke: language is de or en" }; continue }
        # (progress=0.42: the bar as a warm-up at that part would show it; progress=?: as a step of unknown length.)
        if ($key -eq 'lines') { 1..([int]$value) | ForEach-Object { Say "line $_ of the steps, as long as such a line may be when a step says what it does" }; continue }
        if ($key -eq 'progress') {
            if ($value -eq '?') { $script:barMode = 'sweep'; Show-Progress (T 'stepShaders') 7000 0 20 }
            else { Show-Progress (T 'stepOf' @((T 'stepWarm'), 3, 3)) ([int](4191 * [double]::Parse($value, $inv))) 4191 120 }
            continue
        }
        if ($null -ne $value) {
            if (-not $rows[$key]) { throw "-Poke: no choice '$key'" }
            $hit = $null; foreach ($c in $rows[$key].wrap.Children) { if (Test-Same $c.Tag $value) { $hit = $c } }
            if (-not $hit) { throw "-Poke: '$key' has no '$value'" }
        } else {
            $hit = $ui[$key]
            if ($hit -isnot [Windows.Controls.Primitives.ToggleButton]) { throw "-Poke: '$key' is not a pill or a switch" }
        }
        $hit.IsChecked = if ($hit -is [Windows.Controls.RadioButton]) { $true } else { -not $hit.IsChecked }
        $hit.RaiseEvent($click)
    }
}
if ($PrintStart) {
    Get-StartCommand; Get-Summary
    if ($script:forkKey) { foreach ($line in @(Get-BuildRecipe $script:fork)) { "build: $line" }; "options: $(@($script:starterFlags) + @($script:starterNotes) -join '   ')"; "choices: $(@($script:starterChoices.Keys | ForEach-Object { "-$_ [$($script:starterChoices[$_].values -join '|')] usual $($script:starterChoices[$_].usual)" }) -join '   ')"; "prepared with: $(@((Get-StarterSettings).Keys) -join ' ')"; "own settings: $(@(Get-OwnSettings) -join ', ')" }
    exit 0
}
if ($PrintBuild) {
    Find-Tools
    $r = New-Fork @{ dir = $PrintBuild.TrimEnd('\'); name = (Split-Path $PrintBuild -Leaf) }
    foreach ($line in @(Get-BuildRecipe $r)) { "build: $line" }
    "missing: $(@(Get-BuildNeeds $r) -join ', ')"; "scripts: $(@(Get-Helpers $r) -join ', ')"; "program: $(Find-Program $r.dir)"
    exit 0
}
if ($Shot) {
    # A picture of the window for whoever changes its look: laid out and rendered, never shown.
    $size = New-Object Windows.Size $ui.Root.Width, $ui.Root.Height
    $ui.Root.Measure($size); $ui.Root.Arrange((New-Object Windows.Rect $size)); $ui.Root.UpdateLayout()
    # (What is bound to a size that the layout made is set only now: once more.)
    $window.Dispatcher.Invoke([Action] { }, [Windows.Threading.DispatcherPriority]::ContextIdle); $ui.Root.UpdateLayout()
    if ($script:barMode) { Set-BarNow; $ui.Root.UpdateLayout() }
    # (As large as the window would be on that desktop.)
    $bmp = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]($size.Width * $script:scale)), ([int]($size.Height * $script:scale)), (96 * $script:scale), (96 * $script:scale), ([Windows.Media.PixelFormats]::Pbgra32)
    $bmp.Render($ui.Root)
    $enc = New-Object Windows.Media.Imaging.PngBitmapEncoder; $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
    $f = [IO.File]::Create($ShotOut); try { $enc.Save($f) } finally { $f.Close() }
    Read-Form; Save-Config
    exit 0
}
if ($Start) { Start-Title; $script:startedHere = [bool]$script:session; if (-not $script:startedHere) { exit 1 } }
if ($Install) { Set-Tab 'forks'; if (Add-Link $Install) { Install-Fork (Get-Entry $script:pick) } }
foreach ($item in ($Run -split ',')) {
    $item = $item.Trim(); if (-not $item) { continue }
    if ($item -match '^fork:(\w+)$') { Invoke-Fork $matches[1] }
    elseif ($ui[$item] -is [Windows.Controls.Primitives.ButtonBase]) { $ui[$item].RaiseEvent((New-Object Windows.RoutedEventArgs -ArgumentList ([Windows.Controls.Primitives.ButtonBase]::ClickEvent))) }
    else { throw "-Run: no button '$item'" }
}
if ($MakeList -and (Test-Game)) { Add-Step 'list' }
if ($Verify -and (Test-Game)) { Add-Step 'verify' }
if ($Prepare -and (Test-Game)) { Read-Form; Save-Config; Add-All }
$timer.Start()
[void]$window.ShowDialog()
