# VIctory Launcher: a window to prepare and start a title with a VIctory runtime, whichever fork
# of it (Windows PowerShell 5.1 and WPF, which every Windows has).
#   VIctory-Launcher.exe     made by build.ps1 beside this file (scripts\build-launcher.ps1 in a
#                            fork): a program of about 40 KB that runs this file in itself, with a symbol
#                            of its own and no console
#   launcher.cmd             that program if it is there, else this file in Windows PowerShell
#
# The runtime is a fork's folder chosen in the window: a checkout with target\...\victory.exe, or a
# folder with victory.exe. If this file lies in such a folder (or in its scripts\), that one is
# taken. A Palmline folder is one too: a package with palmline.exe in it (beside D3D12\ and
# shader-replace\), or a checkout with target\...\palmline.exe. What the launcher can do with it
# is looked up, not assumed:
#   - the preparation's steps are the runtime's commands `shaders` and `warm`, if it has them
#     (`victory --help` says); the bar reads how far they are from what they print;
#   - the title is started through scripts\play-nvidia.ps1 if the fork has it (the fork this was
#     made in), else through scripts\play.ps1 with the parameters that script has, else by the
#     program's own command that runs a title: `play` where it has that one (the start with the
#     fork's own settings), else `victory run <exe> --execute`, with the settings as variables.
#     A switch a fork does not know does nothing there; the line that will be run is shown.
# The game's files are checked here (every file read and hashed, SHA-256) against a list of
# checksums beside this file (checksums\*.txt: `<sha256> <bytes> <path>` a line), or, where no
# list fits the copy, against what the first check wrote down in the launcher's own folder.
# Nothing is ever written into the game's folder, and nothing is repaired.
#
# The second tab ("Forks", launcher-forks.ps1 beside this file) holds several forks side by side:
# the public list of projects (PortWatch, fetched when the tab is opened) and folders or Git links
# of one's own; each can be downloaded into a folder chosen there, built (Git, Rust and the C++
# build tools are looked for; for what is missing the exact winget commands are shown, the launcher
# installs nothing itself), used and started. What a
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
# picture only with one that takes them. A runtime of larp's family (its program reads
# <NAME>_DATA_DIR and names <NAME>_RESOLUTION ...) is given each choice by its own name for it
# (<NAME>_RESOLUTION for VICTORY_OUTPUT, ...; else <NAME>_ and the rest of the upstream's name),
# where its program names it; Palmline is shown every choice: $kinAs, Convert-Switches.
# A program without a console (Palmline's) is started so that the line waits for it and passes
# its code on; where it writes its lines into a log of its own beside itself
# (logs\<name>-<date>-<time>.log) instead of to the launcher, the newest one begun since the
# start is read as its lines would be (Read-OwnLog).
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
# Of such a save the folder passed is the one that holds the title's saves: the save's own, or
# one further down in it where it was unpacked with a level too many; a save in which a runtime
# would find none is said so on the Saves tab (launcher-saves.ps1, Get-SaveShape).
# A project that was renamed reads its folders from names of its own (<NAME>_DATA_DIR,
# <NAME>_CACHE_DIR): which, is read from its program, and those are set beside the upstream's
# (Find-FolderNames, Get-PathSettings).
# How much of the computer the preparation and a build may take is chosen (full, gentle, in the
# background): the launcher starts these programs, so it gives them fewer processors and a lower
# priority itself, whichever fork they are of; what they start in turn inherits both.
# What is prepared and verified is said in one place (PREPARATION): folded, only what still has to
# be done or looked at, or one line that all is ready; "Details" shows every line.
# A runtime left running (its window closed, its program still there) keeps the start locked: the
# launcher says so under the start button and ends it there when asked to.
# The launcher ends only what it started: a session's programs are kept in a job object of
# Windows' (by their parents where Windows gives none), and are ended in two steps: their windows
# are asked to close, and what still runs after a few seconds (stopGrace in launcher.json: 5, 1
# to 30) is ended. A runtime found running that this window did not start is ended only by a
# question of its own that says so (Stop-Session, Stop-Runtime).
# What is typed as more arguments of a fork's start is never read as a command: it is cut into
# pieces as Windows cuts a command line, and each piece is passed as the text it is
# (Get-StartCommand). A program that is started as `<program> play <game>` and takes switches as
# `--set NAME=VALUE` is given them that way, since it drops the variables it is started with.
# Beside the game's path stands what the title's own MicrosoftGame.config says of it (its name
# and version; and if the file chosen is not the executable it names), with the time played of
# that title and when last, both read from the sessions the history holds (Show-Game). A
# session's time is taken by a clock of its own, which setting the computer's time does not move,
# from the first frame rate the runtime says to the end the launcher sees (the start line's, or
# this window's closing while the session runs); it is written down once, when that end is seen.
# A session that runs is said under the start button and is in no total yet. One whose end is
# never seen (the launcher ended, the computer switched off) leaves no entry and no time. More
# than a day in one session is not counted, and where the start line comes back at once while
# its program runs on, the launcher says that it cannot see that session's end and counts nothing.
# The launcher's own list of projects, the pins and what is recommended for this PC are the
# second tab's (launcher-forks.ps1).
# A fork's ready-made version is put in its place in one step, with the one before it kept
# beside it and a way back to it (launcher-forks.ps1, Install-Release).
# A session that ends by itself with another code than 0 is said so, with what the code means
# where it is one of Windows' own (a DLL that is missing or does not fit, a crash): the line that
# starts the title passes the runtime's code on. A step that fails is said the same way. What the
# launcher ended itself (the runtime when asked to, a step that was cancelled) did not fail.
# Before a start the saves of the fork chosen are copied (launcher-saves.ps1) to
# %LOCALAPPDATA%\VIctory-Launcher\save-backups\<fork>\<time>, with a list of them and their
# checksums, unless they are as the newest copy has them. The copy is read again and compared; one
# that does not match is removed, and that is said. The start goes on either way. The newest ten
# of a fork are kept (how many, and whether at all, is set on the Saves tab). A copy is brought
# back on that tab, after a question that names the folder and the copy's date, and never while a
# runtime runs (launcher-saves.ps1, Restore-Saves).
# While a session runs the launcher looks once a second at the memory that is free and at what is
# left of the commit limit (Step-Guard). Under the first pair of limits it says so, once; under
# the second it does what is chosen under DISPLAY AND SESSION: it says so (the default), it asks,
# or it ends the session. It ends nothing by itself unless that was chosen.
# The same choice holds for the freeze watch beside it (Step-Stall): a runtime of this family
# writes a warning with a time when a submission to the graphics driver takes long ("slow host
# submission"), and several long ones in a row are what a desktop that stands still looks like in
# its lines. Three of a second or more within thirty seconds are said, once an episode.
# Of a session the frame rates the runtime said are kept while it runs, and with its entry in the
# history stand, beside the mean: the median, the low end (the mean of the worst twentieth of the
# readings), the worst reading, and how long the runtime took to say its first (Get-SessionFigures).
# Behind those, counted without the session's warm-up (its first 150 seconds from the first
# reading): the 1 % low and the lowest frame rate held for 5 seconds (Get-SteadyFigures); and the
# most memory the session's programs had taken at one time, of the PC's and of the graphics
# card's, the latter as the runtime's own lines or Windows' counter said it (Get-SessionPeaks).
# Whether Windows Firewall keeps the fork's program off the network is read (that needs no
# rights) and said under PREPARATION. The block itself is made only when its button with the
# fork's settings is pressed, by launcher-firewall.ps1 with an administrator's rights; a start
# never needs it and never asks for them. What then runs with those rights is the text of that
# file as the launcher read it, and only if it is still the file the launcher found at its own
# start (by its SHA-256): the text is passed in the command line, and no file that could be
# changed meanwhile is named to the program that has the rights (Start-NetChange).
# Every start of Windows PowerShell from here names its program whole (in $PSHOME), not by a
# name that is looked for along PATH.
# A fork's program the launcher installed or built is written down with its size, its time and
# its SHA-256, and looked at again before each start: one that is gone or is another file by now
# is said before the start, with a question (launcher-forks.ps1, Confirm-Program). Nothing is
# repaired, and a start is never refused without that question.
# The logs can be packed for someone else to read (History tab, launcher-history.ps1): a zip on
# the desktop with the launcher's and the runtime's lines, in which the user's folder and name,
# the computer's name, the game's folder and IP addresses are replaced. Where the player said yes
# to it (asked once; Settings, LOGS), the same zip goes to the project's server after each session
# as a log report with a number of its own (launcher-reports.ps1).
# The PC check runs when its button is pressed, on a thread of its own with a bar that says how
# far it is; what it found is kept and shown again without checking anew. It asks Windows too
# whether Direct3D 12 is to be had on the card it takes first (no device is made for that); if
# it is not, PREPARATION says so as well.
# Which graphics card the runtime uses is chosen on the PC check's tab where the computer has
# more than one, for a fork whose program has a switch for it.
# The launcher updates itself when asked to (launcher-update.ps1): when the window opens it looks
# whether its project on GitHub has another state than the files here (the latest release for a
# release's package, the newest state for the code), shows a button if so, and fetches that state
# after a question. That look at the start can be turned off (the Forks tab, `updateCheck` in
# launcher.json): nothing then goes to the network when the window opens, and "Check for updates"
# on that tab looks when it is pressed.
#
# Nothing but the box of lines scrolls: on a desktop too small for the window, all of it is drawn
# smaller.
# The window has no frame of Windows': its corners, its two buttons at the top right and the bar
# that says how far a step is are drawn here; it is moved by its upper part. The backdrop (a city
# by the sea at sunset) is drawn from shapes and gradients; there is no artwork, logo or picture
# of anyone's in it. Who wants a picture of their own behind it picks one in the window: it is
# copied to %LOCALAPPDATA%\VIctory-Launcher\launcher-background.jpg (or .png) and shown instead.
# What it remembers is in %LOCALAPPDATA%\VIctory-Launcher\launcher.json (written beside itself
# first and put in its place in one step; a file there that cannot be read is not written over
# but moved aside as launcher.json.broken-<time>, and the window says so; history.json is written
# and kept the same way). Its texts are German or English ("Deutsch" / "English" at the top right;
# at first what Windows shows its own texts in): every text is in the table $texts below, by a
# key. Nothing in it is one computer's.
# Folders are taken as they are written: one may have [ and ] in its name, and the game may lie
# in a drive's root.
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
#   -PrintStart            the line "Start game" would run, and the summary, printed (of a checkout not
#                          built yet: the line it will be, read from its source, marked planned)
#   -Run 'FCheck,fork:build'   clicks buttons by name once the window is there (fork:<what>: a button of the
#                          project shown: build, install, use, pin ...), as the mouse would; what they ask,
#                          they ask; the window closes when the steps they began are done
#   -PrintBuild <folder>   what the launcher reads of a checkout there: how it is built, what it lacks,
#                          its own scripts, its program (nothing is built), and what its source says:
#                          kind, workspace, program, start command, family, prefix, tools (launcher-detect.ps1)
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
#                          windows=19045 takes that for Windows' build (what is said under Windows 10;
#                          below 26100, Windows 11 24H2, no start is made); windowsgate=look prints whether
#                          a start is refused for it, windowsgate=ask with -Shot renders the message;
#                          saves=new, saves=copy, saves=rename:<name>, saves=delete, saves=use:<name> do that to
#                          the launcher's saves (with -ConfigFile they are the folder saves\ beside that file,
#                          and the history is history.json there); saves=pick:<name> is a click on a save's
#                          row (it is selected, not used), saves=twice:<name> a double click (it is used),
#                          saves=take:<name> takes a runtime's own save over (or another launcher's),
#                          saves=import:<zip> and saves=importdir:<folder> import one, saves=look looks whether the
#                          folders under saves\ are others by now, as the window does when it comes to the front;
#                          tab=forks or tab=pc shows that tab, pick=<key> one of the forks, save=<name> a save;
#                          guard=ask sets what the memory guard does (warn, ask, end), ask=guard with -Shot
#                          renders its question, memory=1.4/2.6 shows its two readings as a session would;
#                          ask=end, ask=endother and ask=unverified render the questions before a session is
#                          ended, before a runtime not started here is, and before a version without a checksum;
#                          ask=pinned renders the one before a pinned ready-made version is fetched;
#                          ask=dllget renders the one before DLSS and XeSS are fetched from their makers (launcher-dlss.ps1);
#                          ask=restore, ask=program, ask=gone and ask=stall render the questions before a
#                          backup of the saves is brought back, before a start with a program that changed
#                          or is gone, and of the freeze watch; stall=3/2.4 writes the freeze watch's line
#                          (so many long submissions, the longest of so many seconds), figures=28.4/21/14.2/41
#                          a session's line of figures (median, low end, worst, seconds to the first reading),
#                          more=150/2300/18.2/20.1/14500/7943/runtime the two lines behind it (the warm-up's
#                          seconds, the readings after it, the 1 % low, the frame rate held, the peaks of RAM
#                          and VRAM in MB, and who said the latter: runtime or windows; a place may be empty),
#                          cause=causeDevice/-2005270523 the lines of a session that ended with that code and
#                          for that cause (a key of the table in launcher-history.ps1; the code may be left out);
#                          backup=<name> (after tab=saves) chooses one of the backups listed there;
#                          detail=end with -Shot renders the parts of the Saves and Forks tab that scroll at their end;
#                          updates=off sets the look for updates at the start (on, off);
#                          part=options (after pick=) shows "All options", lab=search:<words> its search,
#                          lab=view PortWatch's lists, lab=files:<folder> those lists read from lab_builds.json
#                          and tracker.json in that folder, lab=preset the preset "Lab test" (launcher-lab.ps1);
#                          dlss=quality and frameGen=2 are choices like the others;
#                          summary=last with -Shot renders the card of the last session's summary (of the
#                          fork chosen; summary=2 the second newest session of all, and so on);
#                          reports=ask with -Shot renders the question of the log reports, reports=on/off sets
#                          the choice, reports=pack, send, delete:<number> and list do that to the reports and
#                          wait for it (launcher-reports.ps1))
param([switch]$Shot, [string]$ShotOut = '', [switch]$Prepare, [switch]$Verify, [string]$MakeList = '', [string]$ListTitle = '', [string]$PcSpeed = '', [string]$Install = '', [switch]$Start, [string]$Run = '', [string]$PrintBuild = '', [switch]$PrintStart, [string]$ConfigFile = '', [string]$Poke = '', [string]$SelfUpdate = '', [string]$ShotSize = '')
# A Windows PowerShell in Constrained Language Mode (a PC whose rules, AppLocker or Windows
# Defender Application Control, give full PowerShell only to approved scripts) cannot run the
# launcher: its window (WPF) and its own parts in C# are refused there. That is said in a few
# words, in both languages (no language is read yet), instead of a cascade of errors: in the
# program's box where the launcher runs as its program (the error below), else in Notepad from a
# text file in the user's temporary folder. With -Shot, -PrintStart and the like only the error.
if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') {
    $said = "Der Launcher kann hier nicht laufen: Windows PowerShell ist auf diesem PC eingeschränkt (Constrained Language Mode, durch AppLocker oder Windows Defender Application Control). Darin lassen sich das Fenster des Launchers und seine eigenen Teile nicht laden. Abhilfe: den Launcher in einen Ordner legen, den die Regeln des PCs erlauben, oder den fragen, der den PC verwaltet.`r`n`r`nThe launcher cannot run here: Windows PowerShell is restricted on this PC (Constrained Language Mode, set by AppLocker or Windows Defender Application Control). In it, the launcher's window and its own parts cannot be loaded. What helps: put the launcher in a folder the PC's rules allow, or ask whoever manages the PC."
    if (-not ($Shot -or $PrintStart -or $PrintBuild -or $MakeList -or $Poke) -and $Host.Name -eq 'ConsoleHost') {
        try {
            $file = Join-Path $env:TEMP 'launcher-language-mode.txt'
            Set-Content -LiteralPath $file -Value $said -Encoding UTF8
            Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\notepad.exe') -ArgumentList ('"' + $file + '"')
        } catch { }
    }
    Write-Error $said
    exit 3
}
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms
# What is read of a project's source before it is built: its workspace, its program, how it is
# built and started, the names of its switches (launcher-detect.ps1, which needs nothing else).
if (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'launcher-detect.ps1')) { . (Join-Path $PSScriptRoot 'launcher-detect.ps1') }
# Git, as this launcher runs it (a download, an update, a look into a checkout), never asks for a
# sign-in: not in a console, not in a window of a credential helper, not in a browser. A project
# whose repository was deleted, made private or moved asks for one: that ends the step at once,
# and the lines say why (launcher-forks.ps1, "Why a build or a download failed"). (Only this
# window's own environment and the programs it starts: nothing of Git's settings is changed.)
$env:GIT_TERMINAL_PROMPT = '0'; $env:GCM_INTERACTIVE = 'never'; $env:GIT_ASKPASS = $null; $env:SSH_ASKPASS = $null
$script:gitQuiet = @('-c', 'credential.helper=', '-c', 'core.askPass=', '-c', 'credential.interactive=false')

# The launcher's own version: said in the window's last line and written into the program by
# build.ps1. Raised with every release (the release's tag is this with a v before it).
$launcherVersion = '1.10.6'

# The project's server for Palmline Social and the log reports, taken where nothing names another.
# Another one (one's own, or one for tests) is named, first to last: VICTORY_SOCIAL_SERVER in the
# environment, the address saved in the tab Social, the first line of a package's social-source.txt
# (launcher-social.ps1, Get-SocialServer; launcher-reports.ps1, Get-ReportServer). Its web pages:
# /account/ (the account) and /reports/ (log reports), shown only for this server.
$script:projectServer = 'https://palmline.eu'

# The edition: a file launcher-edition.txt beside the scripts whose first word is `palmline` makes
# this the Palmline Launcher, which goes with a Palmline package (build.ps1 -Edition palmline
# writes it). It knows that one runtime only: the palmline.exe in its own folder or the one
# above. It has no list of forks, no downloads, builds or updates of forks or of itself, and looks
# for no other runtime; the rest is the same. Its name is Palmline Launcher, and it keeps what it
# keeps apart from this launcher's.
$script:edition = ''
$editionFile = Join-Path $PSScriptRoot 'launcher-edition.txt'
if (Test-Path -LiteralPath $editionFile -PathType Leaf) {
    $word = @("$(Get-Content -LiteralPath $editionFile -TotalCount 1 -ErrorAction SilentlyContinue)".Trim().ToLowerInvariant() -split '\s+')[0]
    if ($word -eq 'palmline') { $script:edition = 'palmline' }
}
$script:appName = if ($script:edition) { 'Palmline Launcher' } else { 'VIctory' }
$script:stateName = if ($script:edition) { 'Palmline-Launcher' } else { 'VIctory-Launcher' }

# What the launcher keeps is its own, whichever fork it starts.
$state = Join-Path $env:LOCALAPPDATA $script:stateName
New-Item -ItemType Directory -Force $state | Out-Null
# (It kept it beside one fork's state at first: taken over from there once.)
$earlier = Join-Path $env:LOCALAPPDATA 'VIctory-7900XTX'
if (-not $script:edition -and -not $ConfigFile -and -not (Test-Path -LiteralPath (Join-Path $state 'launcher.json')) -and (Test-Path -LiteralPath (Join-Path $earlier 'launcher.json'))) {
    foreach ($f in 'launcher.json', 'launcher-background.jpg', 'launcher-background.png') {
        if (Test-Path -LiteralPath (Join-Path $earlier $f)) { Copy-Item -LiteralPath (Join-Path $earlier $f) -Destination $state -Force }
    }
}
# (Another file is named whole here, from the folder PowerShell is in: it is written without PowerShell.)
$savedFile = if ($ConfigFile) { $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($ConfigFile) } else { Join-Path $state 'launcher.json' }
$ownPictures = (Join-Path $state 'launcher-background.jpg'), (Join-Path $state 'launcher-background.png')
$inv = [Globalization.CultureInfo]::InvariantCulture
# (A picture or a printed line is not a session: what is saved stays as it is.)
$keep = -not ($PrintStart -or $PrintBuild -or $SelfUpdate -or ($Shot -and -not $ConfigFile))
# (A clock that setting the computer's time does not move, for what is looked at every so often.)
$script:clock = [Diagnostics.Stopwatch]::StartNew()

# What is chosen. The picture's values are the runtime's own spellings ('' = not passed at all).
$config = @{
    exe = ''; runtime = ''
    profile = 'x4k'; rayTracing = $true; panel = $true; log = $false; safe = $false
    output = ''; renderScale = ''; upscaler = ''; frameInterval = ''; windowMax = 'screen'; dlss = ''; frameGen = ''; hostUpscaler = ''
    # (A runtime of larp's family: what makes the frames in between, NVIDIA Reflex and the DLSS
    # model; '' leaves each to the runtime.)
    frameGenerator = ''; reflex = ''; dlssPreset = ''
    # (A runtime of larp's family: its threads' priorities, 'on', 'off', or '' for automatic: on
    # with an Intel card, else not passed. Get-Plan.)
    threadPriority = ''
    # (The folder of a game installed here whose nvngx_dlss.dll a runtime of larp's family is pointed
    # at, found or chosen: launcher-dlss.ps1.)
    dlssDir = ''
    # (So XeSS's libxess.dll: launcher-dlss.ps1.)
    xessDir = ''
    ambient = '0.8'; ambientAir = '1.5'
    # (The checksum of the last palmline-start.ini whose changes from the game were taken over:
    # launcher-startfile.ps1.)
    startTaken = ''
    # (The game's start: the intro films skipped, and the package's save after the prologue put in
    # as a new slot where the save in use is still before it: Get-Plan, Invoke-SkipPrologue.)
    skipIntro = $true; skipPrologue = $false
    # (Palmline's "no nudity": the trainer keeps the player dressed (PALMLINE_NO_NUDITY; Show-Startup).)
    noNudity = $false
    # (Palmline's native 16-bit shader operations (PALMLINE_SHADER_OPT=1151): on unless turned
    # off, also in settings from before it was on by default; off passes 127, the passes without
    # them, as the runtime's own default is 1151 now. Test-Native16, Get-StartSwitches.)
    native16 = $true
    language = ''; installDir = ''; save = ''; forks = @{}; pcSeen = $false; pcFacts = $null; readyOpen = $false; lossless = $false; load = 'full'; adapter = ''
    # (Whether Start makes what is missing of the preparation first: Start-Play.)
    prepareFirst = $true
    backup = $true; backupKeep = 10
    guard = 'warn'; guardWarnRam = 2.0; guardWarnCommit = 3.0; guardActRam = 0.6; guardActCommit = 1.0
    stopGrace = 5; updateCheck = $true
    # (Whether a start asks where a newer version of the fork in use is known: on unless "Don't ask
    # again" or the switch under Settings turned it off. launcher-forks.ps1, Confirm-ForkUpdate.)
    forkUpdateAsk = $true
    # (The add-on for PlayStation pads: whether it is on, the folders its file was laid in, and the
    # folders of the user's own it was asked about, with yes or no. launcher-update.ps1.)
    pad = $false; padDirs = @(); padAsked = @(); padNot = @()
    verified = ''; verifiedState = ''; verifiedDir = ''; verifiedFiles = 0; verifiedBytes = 0; verifiedBad = ''; verifiedList = ''
    # (The sample check of the game's files: the folder and list of samples last checked whole
    # ("<folder>|<list>"), the folder and list what was found of each file is kept for, that as
    # "<path>|<size>|<time>|<result>", and the folder of a session that ended on a damaged file,
    # checked before the next start. launcher-gamefiles.ps1.)
    gameSampled = ''; gameSampleDir = ''; gameSampleSeen = @(); gameFilesCrash = ''
    # (The file chosen as the game that "Start anyway" was said for although no MicrosoftGame.config
    # lies beside it, "<path>|<size>|<time>": Confirm-GameConfig.)
    gameConfigAnyway = ''
    # (Windows' time limit for a card as it was before the launcher raised it, "<TdrDelay>,<TdrDdiDelay>"
    # with - for a value that was not set; '' where it did not raise it. launcher-pc.ps1, Set-Tdr.)
    tdrBefore = ''
    # (Whether ray tracing was turned off once for an Intel Arc card of the A series: launcher-pc.ps1,
    # Get-RtArcAStep.)
    rtArcA = $false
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
# A folder as it can stand in quotes in a command line: a backslash at its end would take the
# closing quote with it (`"D:\"`), so it goes; a drive's root, which is nothing without it, gets
# a point behind it (`D:\.` is the same folder).
function Get-Quotable($folder) {
    $f = "$folder".TrimEnd('\')
    if ($f.Length -lt "$folder".Length -and ($f -eq '' -or $f.EndsWith(':'))) { return "$f\." }
    $f
}
# A folder as Start-Process takes it for the folder to work in: it reads [ and ] in a name as a
# pattern there, and then finds no folder.
function Get-Literal($folder) { [Management.Automation.WildcardPattern]::Escape("$folder") }
# What is typed as more arguments of a start, in pieces, as Windows cuts a command line: blanks
# (and line ends) part them, double quotes hold a piece with blanks in it together, and a
# backslash before a quote makes that quote a sign of the piece (two backslashes before a quote
# are one backslash). Nothing else in it means anything: no ; | & ` $( ) is ever read as more
# than itself. A quote that is not closed holds to the end; "" is a piece with nothing in it.
function Split-Arguments($text) {
    $pieces = New-Object Collections.Generic.List[string]
    $piece = New-Object Text.StringBuilder; $open = $false; $any = $false; $slashes = 0
    $typed = "$text"
    for ($i = 0; $i -lt $typed.Length; $i++) {
        $c = $typed[$i]
        if ($c -eq [char]92) { $slashes++; continue }
        if ($c -eq [char]34) {
            [void]$piece.Append([char]92, [int][math]::Floor($slashes / 2))
            if ($slashes % 2) { [void]$piece.Append([char]34) }
            # (A quote right behind the closing one is a quote of the piece, as Windows has it.)
            elseif ($open -and $i + 1 -lt $typed.Length -and $typed[$i + 1] -eq [char]34) { [void]$piece.Append([char]34); $i++; $open = $false }
            else { $open = -not $open }
            $slashes = 0; $any = $true; continue
        }
        if ($slashes) { [void]$piece.Append([char]92, $slashes); $slashes = 0; $any = $true }
        if (-not $open -and [char]::IsWhiteSpace($c)) {
            if ($any) { $pieces.Add($piece.ToString()); $piece.Length = 0; $any = $false }
            continue
        }
        [void]$piece.Append($c); $any = $true
    }
    if ($slashes) { [void]$piece.Append([char]92, $slashes); $any = $true }
    if ($any) { $pieces.Add($piece.ToString()) }
    $pieces.ToArray()
}
# One argument as it stands in a Windows command line so that the program started gets it as it
# is: in double quotes where it has a blank or a quote in it or is empty, a quote in it with a
# backslash before it, and the backslashes before a quote (the closing one too) doubled.
function Get-Argument($text) {
    $t = "$text"
    if ($t -ne '' -and $t -notmatch '[\s"]') { return $t }
    $made = New-Object Text.StringBuilder; [void]$made.Append([char]34); $slashes = 0
    foreach ($c in $t.ToCharArray()) {
        if ($c -eq [char]92) { $slashes++; continue }
        if ($c -eq [char]34) { [void]$made.Append([char]92, 2 * $slashes + 1) } else { [void]$made.Append([char]92, $slashes) }
        [void]$made.Append($c); $slashes = 0
    }
    [void]$made.Append([char]92, 2 * $slashes).Append([char]34)
    $made.ToString()
}
# A text as PowerShell reads it for what it is and nothing else: in single quotes, with every
# single quote in it doubled. (The curled ones too: PowerShell takes each of them for a single
# quote, and one left alone would end the text there.)
function Get-Quoted($text) { "'" + ("$text" -replace "(['\u2018\u2019\u201A\u201B])", '$1$1') + "'" }
# The pieces typed, as they are passed to a start script of PowerShell's: a piece that is the
# name of a parameter (-Name, or -Name:value) stays one, so that the script takes it for that;
# every other piece, and what stands behind such a colon, is passed as the text it is.
# (-Name:$true and -Name:$false stay what they are: a switch set or not.)
function Get-ScriptArguments($pieces) {
    @(foreach ($piece in @($pieces)) {
            if ($piece -cmatch '^-[A-Za-z_][A-Za-z0-9_]*$') { $piece }
            elseif ($piece -cmatch '(?s)^(-[A-Za-z_][A-Za-z0-9_]*):(.*)$') { "$($matches[1]):$(if ($matches[2] -in '$true', '$false') { $matches[2].ToLowerInvariant() } else { Get-Quoted $matches[2] })" }
            else { Get-Quoted $piece }
        }) -join ' '
}
# A file of the launcher's own (its settings, what was done) written whole: beside itself first
# and then put in its place in one step. A launcher that is ended while it writes, or a drive
# that is full, leaves the file as it was and not a part of it. (UTF-8 with its mark at the
# start, as these files always were; with -NoMark without it, for a file another program reads.)
# What goes wrong is the caller's to say.
function Write-Whole($file, $text, [switch]$NoMark) {
    $new = "$file.$PID.new"
    try {
        [IO.File]::WriteAllText($new, $text, (New-Object Text.UTF8Encoding (-not $NoMark)))
        if ([IO.File]::Exists($file)) {
            # ([NullString]: no copy of the old file is asked for; a plain $null would be taken for a name.
            # A drive that cannot swap two files gets the new one copied over the old.)
            try { [IO.File]::Replace($new, $file, [NullString]::Value) } catch { [IO.File]::Copy($new, $file, $true) }
        } else { [IO.File]::Move($new, $file) }
    } finally { try { if ([IO.File]::Exists($new)) { [IO.File]::Delete($new) } } catch { } }
}
# Such a file that cannot be read as what it is, is not written over later: it is moved aside,
# beside itself, with the time in its name. Where it is now ('' if it could not even be copied).
function Move-Aside($file) {
    $aside = "$file.broken-$((Get-Date).ToString('yyyyMMdd-HHmmss', $inv))"
    try { [IO.File]::Move($file, $aside); return $aside } catch { }
    try { [IO.File]::Copy($file, $aside, $true); return $aside } catch { }
    ''
}
# The settings file as it is read: nothing where there is none, or an empty one. A file that
# cannot be read is moved aside (Move-Aside), and where it is now is kept for the window to say
# (Show-Broken).
$script:brokenAt = ''; $script:brokenAnew = $false; $script:brokenSaid = $false; $script:saveFailed = $false
function Read-Saved {
    if (-not (Test-Path -LiteralPath $savedFile)) { return $null }
    try {
        $text = "$(Get-Content -LiteralPath $savedFile -Raw -ErrorAction Stop)"
        if (-not $text.Trim()) { return $null }
        $read = ConvertFrom-Json $text
        if ($read -isnot [Management.Automation.PSCustomObject]) { throw 'not a table of settings' }
        return $read
    } catch {
        # (A picture or a printed line writes nothing, so it moves nothing either.)
        if ($keep) { $aside = Move-Aside $savedFile; if ($aside) { $script:brokenAt = $aside; $script:brokenSaid = $false } }
    }
    $null
}
$saved = Read-Saved
# (Whether there were settings to read: launcher-pc.ps1, Update-RtArcA.)
$script:hadSaved = [bool]$saved
# (Read at the start, such a file leaves nothing chosen: said with it.)
$script:brokenAnew = [bool]$script:brokenAt
if ($saved) {
    try {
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
$config.dlss = "$($config.dlss)"; $config.frameGen = "$($config.frameGen)"; $config.hostUpscaler = "$($config.hostUpscaler)"
# (The two ultra modes are offered with a runtime of larp's family: kept too.)
if ($config.dlss -notin 'dlaa', 'ultraquality', 'quality', 'balanced', 'performance', 'ultraperformance') { $config.dlss = '' }
if ($config.frameGen -notin '2', '3', '4') { $config.frameGen = '' }
if ($config.hostUpscaler -notin 'dlss', 'fsr', 'dittosr', 'xess') { $config.hostUpscaler = '' }
$config.dlssDir = "$($config.dlssDir)".Trim(); $config.xessDir = "$($config.xessDir)".Trim()
$config.frameGenerator = "$($config.frameGenerator)"; $config.reflex = "$($config.reflex)"; $config.dlssPreset = "$($config.dlssPreset)".ToUpperInvariant(); $config.startTaken = "$($config.startTaken)"
if ($config.frameGenerator -notin 'dlss', 'fsr', 'mvfg', 'ditto', 'xess') { $config.frameGenerator = '' }
if ($config.reflex -notin 'off', 'on', 'boost') { $config.reflex = '' }
if ($config.dlssPreset -cnotmatch '^[A-O]$') { $config.dlssPreset = '' }
if ("$($config.threadPriority)" -notin 'on', 'off') { $config.threadPriority = '' }
if (-not (Test-Number $config.frameInterval 0 1000)) { $config.frameInterval = '' }
if ($config.windowMax -ne 'screen' -and $config.windowMax -notmatch '^[1-9]\d*x[1-9]\d*$') { $config.windowMax = 'screen' }
# (The substitute light goes with ray tracing: it runs whenever ray tracing does not, and never
# below 0.2. A setting from before that turned it off, 0, or out of 0.2 to 1, is the default again.)
if (-not (Test-Number $config.ambient 0.2 1)) { $config.ambient = '0.8' }
if (-not (Test-Number $config.ambientAir 0 100)) { $config.ambientAir = '1.5' }
if ("$($config.load)" -notin 'full', 'gentle', 'background') { $config.load = 'full' }
if ($config.prepareFirst -isnot [bool]) { $config.prepareFirst = $true }
if ($config.skipIntro -isnot [bool]) { $config.skipIntro = $true }
if ($config.skipPrologue -isnot [bool]) { $config.skipPrologue = $false }
if ($config.noNudity -isnot [bool]) { $config.noNudity = $false }
if ($config.native16 -isnot [bool]) { $config.native16 = $true }
if ($config.rtArcA -isnot [bool]) { $config.rtArcA = $false }
$config.adapter = "$($config.adapter)"
$config.tdrBefore = "$($config.tdrBefore)"; if ($config.tdrBefore -notmatch '^(?:-|\d{1,6}),(?:-|\d{1,6})$') { $config.tdrBefore = '' }
# (The saves' backup: on unless turned off; so many copies a fork, 1 to 50.)
if ($config.backup -isnot [bool]) { $config.backup = $true }
$n = 0
$config.backupKeep = if ([int]::TryParse("$($config.backupKeep)", [ref]$n)) { [math]::Max(1, [math]::Min(50, $n)) } else { 10 }
# (The memory guard: what it does, and its four limits in GB; a first limit is never under its second.)
if ("$($config.guard)" -notin 'warn', 'ask', 'end') { $config.guard = 'warn' }
foreach ($pair in @('guardWarnRam', 2.0), @('guardWarnCommit', 3.0), @('guardActRam', 0.6), @('guardActCommit', 1.0)) {
    $was = "$($config[$pair[0]])"
    $config[$pair[0]] = if (Test-Number $was 0 4096) { [double]::Parse($was, [Globalization.NumberStyles]::Float, $inv) } else { $pair[1] }
}
foreach ($k in 'Ram', 'Commit') { if ($config["guardWarn$k"] -lt $config["guardAct$k"]) { $config["guardWarn$k"] = $config["guardAct$k"] } }
# (How long a session that is asked to end is given to close by itself, in seconds: 1 to 30.)
$n = 0
$config.stopGrace = if ([int]::TryParse("$($config.stopGrace)", [ref]$n)) { [math]::Max(1, [math]::Min(30, $n)) } else { 5 }
# (The look for the launcher's own update when the window opens: on unless turned off.)
if ($config.updateCheck -isnot [bool]) { $config.updateCheck = $true }
if ($config.forkUpdateAsk -isnot [bool]) { $config.forkUpdateAsk = $true }
if ("$($config.language)" -notin 'de', 'en') { $config.language = if ([Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName -eq 'de') { 'de' } else { 'en' } }
# What is known of each fork, by a key (`owner/name` of a repository, `local:<folder>` of a folder
# of one's own): where it is, what was built and prepared of it, and what it ran at here (all
# readings, and `runs`: the same by the settings chosen); `data`: the folder it was seen to keep
# its own data in (launcher-saves.ps1); `pinTag`, `pinAsset` and `pinSha256`, or `pinCommit`: the
# version its owner holds it at, and `pinOff`: that the pin of the launcher's own list was left
# (launcher-forks.ps1, Get-Pin); `commitOld`: the commit its checkout was at before the last
# update, or before the last way back to that one (launcher-forks.ps1, "A safety net when a
# checkout is updated": as `releaseOld` is the ready-made version before the one installed);
# `programFile`, `programSize`, `programTime` and `programSha256`:
# its program as it was when the launcher installed or built it (launcher-forks.ps1,
# Set-ProgramRecord); `lastMedian`, `lastLow` and `lastWorst`: the figures of its last session
# (and of each of its `runs`, of the last session with those settings); `lastMore`: that
# session's figures without its warm-up and its peaks of memory, the seven values as its entry
# in the history has them (Get-SessionMore); `gone` and `goneAt`: that a download of it failed
# because its repository cannot be read ('takedown' or 'missing'), and when (launcher-forks.ps1,
# "A project that can no longer be downloaded"); `updateSkipped`: the newer version a start was
# asked about and "Play anyway" said for (launcher-forks.ps1, Confirm-ForkUpdate).
function ConvertTo-Table($o) {
    $t = @{}
    if ($o -is [Collections.IDictionary]) { foreach ($k in @($o.Keys)) { $t["$k"] = $o[$k] } }
    elseif ($null -ne $o) { foreach ($p in $o.PSObject.Properties) { $t[$p.Name] = $p.Value } }
    $t
}
function New-Fork($from = @{}) {
    $f = @{ name = ''; repo = ''; url = ''; branch = ''; dir = ''; local = $false; pinned = $false; commit = ''; commitOld = ''; built = ''; newer = ''; build = ''; switches = ''; args = ''; has = ''; hasAt = ''; needs = $false
        pinTag = ''; pinAsset = ''; pinSha256 = ''; pinCommit = ''; pinOff = $false
        programFile = ''; programSize = 0; programTime = ''; programSha256 = ''; lastMedian = 0.0; lastLow = 0.0; lastWorst = 0.0; lastMore = @()
        translated = ''; warmed = ''; prepared = ''; release = ''; releaseOld = ''; releaseSeen = $null; sourceDir = ''; shaderCount = 0; driverCache = ''; data = ''; samples = 0; mean = 0.0; last = 0.0; seconds = 0; played = ''; runs = @{}
        # (That a download of it failed because its repository cannot be read, and when: launcher-forks.ps1, Set-ForkGone.)
        gone = ''; goneAt = ''
        # (The newer version "Play anyway" was said for, so that the question of it does not come
        # again: launcher-forks.ps1, Confirm-ForkUpdate.)
        updateSkipped = ''
        # (Its options set in "All options": 'env:<NAME>' or 'cli:--<flag>' and the value. launcher-lab.ps1.)
        options = @{}
        # (Started through the fork's own start script although its program has a start the launcher
        # knows: off unless chosen in its details, "All options". Set-Runtime.)
        ownScript = $false }
    foreach ($k in @($from.Keys)) { $f[$k] = $from[$k] }
    $f.options = ConvertTo-Table $f.options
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
$script:savedAt = if (Test-Path -LiteralPath $savedFile) { (Get-Item -LiteralPath $savedFile).LastWriteTimeUtc } else { [datetime]::MinValue }
function Save-Config {
    if (-not $keep) { return }
    if ((Test-Path -LiteralPath $savedFile) -and (Get-Item -LiteralPath $savedFile).LastWriteTimeUtc -gt $script:savedAt) {
        $there = Read-Saved
        if ($there) {
            try {
                foreach ($k in 'verified', 'verifiedState', 'verifiedDir', 'verifiedFiles', 'verifiedBytes', 'verifiedBad', 'verifiedList') { if ($null -ne $there.$k) { $config[$k] = $there.$k } }
                $theirs = ConvertTo-Table $there.forks
                foreach ($key in $theirs.Keys) {
                    $their = ConvertTo-Table $theirs[$key]
                    if (-not $config.forks[$key]) { $config.forks[$key] = New-Fork $their }
                    else { foreach ($k in 'translated', 'warmed', 'driverCache', 'shaderCount') { if ($null -ne $their[$k]) { $config.forks[$key][$k] = $their[$k] } } }
                }
            } catch { }
        }
    }
    # (Written beside itself first and then put in its place in one step: Write-Whole.)
    try { Write-Whole $savedFile (($config | ConvertTo-Json -Depth 6) + "`r`n"); $script:saveFailed = $false }
    catch {
        # (Said once, not with every click that saves.)
        $why = $_.Exception; if ($why.InnerException) { $why = $why.InnerException }
        if (-not $script:saveFailed) { $script:saveFailed = $true; try { Say (T 'saveFailed' @($savedFile, $why.Message)) } catch { } }
    }
    if (Test-Path -LiteralPath $savedFile) { $script:savedAt = (Get-Item -LiteralPath $savedFile).LastWriteTimeUtc }
    Show-Broken
}
# A settings file that was moved aside is said once in the lines (and on the first tab, as long
# as this window is open: launcher-guide.ps1).
function Get-BrokenText { T $(if ($script:brokenAnew) { 'savedBrokenAnew' } else { 'savedBroken' }) @($script:brokenAt) }
function Show-Broken {
    if (-not $ui -or -not $ui.Out) { return }
    if ($script:brokenAt -and -not $script:brokenSaid) { $script:brokenSaid = $true; Say (Get-BrokenText) }
    # (The file of what was done, where that was the one: Read-History.)
    if ($script:historyBrokenAt -and -not $script:historyBrokenSaid) { $script:historyBrokenSaid = $true; Say (T 'historyBroken' @($script:historyBrokenAt)) }
}

# The check of a game's files: every file under a folder read and hashed (SHA-256, the system's own,
# which uses the processor's instructions for it), several files at once, on threads of its own.
# The window's timer looks at how far it is. Nothing is written.
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Threading;

namespace VIctoryLauncher
{
    // The launcher's end. A worker started with [PowerShell]::Create() keeps a runspace whose
    // thread is not a background thread: where one is left open, the process would live on
    // without a window once the script is done; and a worker stuck in a call of its own would hold
    // up a close that waits for it. Armed once the window closes and its settings are saved: the
    // process is ended after so many milliseconds, whatever still runs.
    public static class End
    {
        public static void After(int milliseconds)
        {
            Thread watch = new Thread(() =>
            {
                Thread.Sleep(milliseconds);
                try { System.Diagnostics.Process.GetCurrentProcess().Kill(); } catch { Environment.Exit(0); }
            });
            watch.IsBackground = true;
            watch.Start();
        }
    }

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
                worker.Priority = ThreadPriority.BelowNormal;
                worker.Start();
            }
        }

        // (Its threads read in the system's background mode, at a low priority for the disk too,
        // so that what else runs is not slowed by it.)
        [DllImport("kernel32.dll")] static extern IntPtr GetCurrentThread();
        [DllImport("kernel32.dll")] static extern bool SetThreadPriority(IntPtr thread, int priority);

        void Work()
        {
            try { SetThreadPriority(GetCurrentThread(), 0x00010000); } catch { }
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

    public class GpuCard { public string Name = ""; public uint Vendor; public double Memory; public string Uma = ""; }

    // The cards in the order a runtime of larp's family takes them by itself (Palmline since
    // 2026-12-15), the strongest first, and the order the launcher names the strongest by: a card
    // with memory of its own before one that shares the computer's (built into the processor), then
    // the one with more memory of its own, then Direct3D's list with the fastest first
    // (IDXGIFactory6; where Windows is too old for that order, its plain list). Windows' own first
    // card is not simply taken: a Windows set to prefer the processor's graphics lists that one
    // first. The one that is only software is left out. Whether a card shares the computer's memory
    // (Uma: "yes", "no", or "" where it could not be asked) is asked only where there are two cards
    // or more, on a device made for the question at feature level 11_0 and released at once
    // (D3D12_FEATURE_ARCHITECTURE: UMA). No other device is made.
    public static class Gpu
    {
        [System.Runtime.InteropServices.DllImport("dxgi.dll", ExactSpelling = true)] static extern int CreateDXGIFactory1(ref Guid kind, out IntPtr factory);
        [System.Runtime.InteropServices.DllImport("d3d12.dll", ExactSpelling = true, EntryPoint = "D3D12CreateDevice")] static extern int MakeDevice(IntPtr card, int level, ref Guid kind, out IntPtr device);
        [System.Runtime.InteropServices.UnmanagedFunctionPointer(System.Runtime.InteropServices.CallingConvention.StdCall)] delegate int QueryInterface(IntPtr self, ref Guid kind, out IntPtr found);
        [System.Runtime.InteropServices.UnmanagedFunctionPointer(System.Runtime.InteropServices.CallingConvention.StdCall)] delegate int EnumAdapters1(IntPtr self, uint index, out IntPtr adapter);
        [System.Runtime.InteropServices.UnmanagedFunctionPointer(System.Runtime.InteropServices.CallingConvention.StdCall)] delegate int EnumByPreference(IntPtr self, uint index, int preference, ref Guid kind, out IntPtr adapter);
        [System.Runtime.InteropServices.UnmanagedFunctionPointer(System.Runtime.InteropServices.CallingConvention.StdCall)] delegate int GetDesc1(IntPtr self, IntPtr desc);
        [System.Runtime.InteropServices.UnmanagedFunctionPointer(System.Runtime.InteropServices.CallingConvention.StdCall)] delegate int CheckFeatureSupport(IntPtr self, int feature, IntPtr data, uint size);

        static Delegate Method(IntPtr self, int slot, Type kind)
        {
            return System.Runtime.InteropServices.Marshal.GetDelegateForFunctionPointer(System.Runtime.InteropServices.Marshal.ReadIntPtr(System.Runtime.InteropServices.Marshal.ReadIntPtr(self), slot * IntPtr.Size), kind);
        }

        // The places of the cards, the strongest first: one that does not share the computer's
        // memory before one that does, then more memory of its own, then the order given.
        public static int[] Rank(bool[] shares, double[] memory)
        {
            List<int> at = new List<int>();
            for (int i = 0; i < memory.Length; i++) at.Add(i);
            at.Sort(delegate (int a, int b)
            {
                int c = shares[a].CompareTo(shares[b]);
                if (c == 0) c = memory[b].CompareTo(memory[a]);
                return c != 0 ? c : a.CompareTo(b);
            });
            return at.ToArray();
        }

        // Whether the card shares the computer's memory: "yes", "no", or "" where it could not be asked.
        static string Uma(IntPtr adapter, IntPtr block)
        {
            Guid deviceKind = new Guid("189819f1-1db6-4b57-be54-1821339b85f7");
            IntPtr device;
            try { if (MakeDevice(adapter, 0xb000, ref deviceKind, out device) < 0 || device == IntPtr.Zero) return ""; }
            catch (DllNotFoundException) { return ""; }
            catch (EntryPointNotFoundException) { return ""; }
            try
            {
                CheckFeatureSupport ask = (CheckFeatureSupport)Method(device, 13, typeof(CheckFeatureSupport));
                for (int k = 0; k < 16; k += 4) System.Runtime.InteropServices.Marshal.WriteInt32(block, k, 0);
                if (ask(device, 1, block, 16) < 0) return "";
                return System.Runtime.InteropServices.Marshal.ReadInt32(block, 8) != 0 ? "yes" : "no";
            }
            finally { System.Runtime.InteropServices.Marshal.Release(device); }
        }

        public static GpuCard[] Cards()
        {
            List<GpuCard> found = new List<GpuCard>();
            List<IntPtr> adapters = new List<IntPtr>();
            Guid factoryKind = new Guid("770aae78-f26f-4dba-a829-253c83d1b387"), sixKind = new Guid("c1b6694f-ff09-44a9-b03c-77900a0a1d17"), adapterKind = new Guid("29038f61-3839-4626-91fd-086879011a05");
            IntPtr factory, six = IntPtr.Zero;
            if (CreateDXGIFactory1(ref factoryKind, out factory) < 0 || factory == IntPtr.Zero) return found.ToArray();
            IntPtr block = System.Runtime.InteropServices.Marshal.AllocHGlobal(512);
            try
            {
                if (((QueryInterface)Method(factory, 0, typeof(QueryInterface)))(factory, ref sixKind, out six) < 0) six = IntPtr.Zero;
                EnumByPreference byPreference = six != IntPtr.Zero ? (EnumByPreference)Method(six, 29, typeof(EnumByPreference)) : null;
                EnumAdapters1 plain = (EnumAdapters1)Method(factory, 12, typeof(EnumAdapters1));
                for (uint i = 0; i < 16; i++)
                {
                    IntPtr adapter;
                    // (Preference 1: the fastest first.)
                    int answer = byPreference != null ? byPreference(six, i, 1, ref adapterKind, out adapter) : plain(factory, i, out adapter);
                    if (answer < 0 || adapter == IntPtr.Zero) break;
                    bool kept = false;
                    try
                    {
                        if (((GetDesc1)Method(adapter, 10, typeof(GetDesc1)))(adapter, block) < 0) continue;
                        // (Its description: 128 signs of name, four numbers, three sizes, an id of 8 bytes, flags; 2 there: software.)
                        if ((System.Runtime.InteropServices.Marshal.ReadInt32(block, 272 + 3 * IntPtr.Size + 8) & 2) != 0) continue;
                        GpuCard c = new GpuCard();
                        c.Name = System.Runtime.InteropServices.Marshal.PtrToStringUni(block, 128); int end = c.Name.IndexOf('\0'); if (end >= 0) c.Name = c.Name.Substring(0, end);
                        c.Name = c.Name.Trim();
                        c.Vendor = (uint)System.Runtime.InteropServices.Marshal.ReadInt32(block, 256);
                        c.Memory = IntPtr.Size == 8 ? (double)(ulong)System.Runtime.InteropServices.Marshal.ReadInt64(block, 272) : (double)(uint)System.Runtime.InteropServices.Marshal.ReadInt32(block, 272);
                        found.Add(c); adapters.Add(adapter); kept = true;
                    }
                    finally { if (!kept) System.Runtime.InteropServices.Marshal.Release(adapter); }
                }
                if (found.Count >= 2) for (int i = 0; i < found.Count; i++) found[i].Uma = Uma(adapters[i], block);
            }
            finally
            {
                foreach (IntPtr a in adapters) System.Runtime.InteropServices.Marshal.Release(a);
                System.Runtime.InteropServices.Marshal.FreeHGlobal(block);
                if (six != IntPtr.Zero) System.Runtime.InteropServices.Marshal.Release(six);
                System.Runtime.InteropServices.Marshal.Release(factory);
            }
            if (found.Count < 2) return found.ToArray();
            bool[] shares = new bool[found.Count]; double[] memory = new double[found.Count];
            for (int i = 0; i < found.Count; i++) { shares[i] = found[i].Uma == "yes"; memory[i] = found[i].Memory; }
            int[] order = Rank(shares, memory);
            GpuCard[] ranked = new GpuCard[found.Count];
            for (int i = 0; i < order.Length; i++) ranked[i] = found[order[i]];
            return ranked;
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
        bgReset = 'Hintergrund zurücksetzen'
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
        sessionTooLong = 'Diese Sitzung lief länger als {0} am Stück: ihre Zeit wird nicht zur Spielzeit gezählt.'
        sessionUnseen = 'Die Startzeile kam sofort zurück, während ihr Programm weiterläuft ({0}): der Launcher sieht das Ende dieser Sitzung nicht und zählt für sie keine Spielzeit.'
        safe = 'Sicherer Modus'; safeTag = 'Ohne die neueren, schnelleren Wege. Das Erste, was man probiert, wenn etwas falsch aussieht.'
        native16 = 'Native 16-Bit-Shader'
        native16Tag = 'Das Bild kommt dem der Konsole näher: Die übersetzten Shader rechnen mit nativen 16-Bit-Operationen (Shader Model 6.2). Beim ersten Start nach dem Umschalten baut die Laufzeit ihre Pipelines einmal neu (einige Minuten). Karten ohne native 16-Bit-Unterstützung nehmen von selbst den bisherigen Weg. Für Karten von NVIDIA, AMD und Intel.'
        start = '▶  Spiel starten'; running = 'Die Laufzeit läuft gerade.'
        'output.title' = 'Ausgabegröße'
        'output.text' = 'Die Größe, in der das Spiel sein fertiges Bild rendert (VICTORY_OUTPUT). Kleiner ist schneller und weicher.'
        'renderScale.title' = 'Interne Zeichengröße'
        'renderScale.text' = 'Wie groß das Spiel zeichnet, bevor sein eigener Hochskalierer vergrößert (VICTORY_RENDER_SCALE). 100 % ist am schärfsten und viel schwerer, 50 % am leichtesten.'
        'scaler.title' = 'Hochskalierer'
        'scaler.text' = 'Was das Bild vergrößert: einer der beiden Hochskalierer des Spiels (VICTORY_UPSCALER: sein eigener, den Series X nimmt, oder das eingebaute AMD FidelityFX, das Series S nimmt) oder ein Hochskalierer der Laufzeit an ihrer Stelle: DLSS (NVIDIA RTX), FSR (jede Karte), XeSS (jede Karte; bei Palmline immer, sonst nur, wo das Programm es nennt), DittoSR.'
        'frameInterval.title' = 'Bildrate'
        'frameInterval.text' = 'Das Spiel taktet auf 30 Bilder in der Sekunde. Die anderen Werte erlauben ihm 60 oder 120 (VICTORY_FRAME_INTERVAL_MS=16.667 oder 8.333) oder nehmen die Grenze weg (0): Menüs und Videos erreichen das, die Spielwelt mit dem heutigen Build nicht unbedingt.'
        'upscaleMode.title' = 'Stufe des Hochskalierers'
        'upscaleMode.text' = 'Wie groß gerechnet wird, bevor DLSS, FSR, XeSS oder DittoSR vergrößert: nativ (100 %) bis Ultra Performance (33 %). Nur, wenn darüber einer davon gewählt ist.'
        'windowMax.title' = 'Fenstergröße'
        'windowMax.text' = 'Wie groß das Fenster auf dem Desktop höchstens wird (VICTORY_WINDOW_MAX). Das Bild wird hineinskaliert; die Rendergröße ändert das nicht.'
        'ambient.title' = 'Stärke des Ersatzlichts'
        'ambient.text' = 'Stärke des Ersatzes der Laufzeit für das indirekte Licht (VICTORY_AMBIENT), 0,2 bis 1. Es läuft immer, wenn Raytracing aus ist, und nie neben ihm.'
        lit = 'Ersatzlicht'; litTagOn = 'Bei Raytracing aus immer an.'; litTagOff = 'Nur bei Raytracing aus.'
        'ambientAir.title' = 'Dunst in Räumen'
        'ambientAir.text' = 'Begrenzt, was die Luft in Räumen streut, auf ein Vielfaches des Lichts ringsum (VICTORY_AMBIENT_AIR). Kleiner: weniger Schleier. Aus: er bleibt.'
        console = 'Konsole'; gameScale = 'Spiel (⅔)'; scalerGame = 'Spiel (eigener)'; scalerFidelity = 'Spiel (FidelityFX)'
        pace30 = '30 (Takt des Spiels)'; upTo60 = 'Bis 60'; upTo120 = 'Bis 120'; uncapped = 'Ohne Grenze'; sumUncapped = 'Bildrate ohne Grenze'; sumHost = 'Hochskalierer {0}'; modeDefault = 'Wie die Laufzeit'; noteWindowFit = 'in der Form der Ausgabe: {0}'; noteRtNotHere = 'Raytracing hat dieser Fork nicht: es läuft das Ersatzlicht'; dlssUltraQuality = 'Ultra Quality (77 %)'; dlssUltraPerformance = 'Ultra Performance (33 %)'; screenSize = 'Bildschirm ({0})'; off = 'Aus'
        drawn = 'gezeichnet {0}'; sumUpscaler = 'Hochskalierer des Spiels'; sumUpTo = 'bis {0} Bilder/s'; sum30 = '30 Bilder/s'; sumWindow = 'Fenster bis {0}'
        sumRtOn = 'Raytracing an'; sumRtOffDark = 'Raytracing aus, kein Ersatzlicht'; sumRtOff = 'Raytracing aus, Ersatzlicht {0}'
        sumNoPanel = 'ohne Leistungsanzeige'; sumSafe = 'sicherer Modus'; sumNative16 = 'native 16-Bit-Shader'; sumShader32 = 'ohne native 16-Bit-Shader'; sumLog = 'mit Protokoll'
        sumSafeRuntime = 'sicherer Modus durch die Laufzeit'; sumFgOffSafe = 'Frame Generation aus (sicherer Modus der Laufzeit)'
        sessionNotStarted = 'Das Spiel wurde nicht gestartet: Die Startzeile lief, aber kein Programm wurde ausgeführt.'
        safeByRuntime = 'Die Laufzeit hat diese Sitzung von sich aus im sicheren Modus gestartet. Grund: {0}'
        safeByRuntimeFg = 'Die Laufzeit hat diese Sitzung von sich aus im sicheren Modus gestartet, Frame Generation war dabei aus. Grund: {0}'
        noteConsole = 'die der Konsole: {0}'; noteXOnly = 'nur Series X  ·  {0}'; noteNotFidelity = 'nicht mit FidelityFX  ·  {0}'
        noteFidelityS = '⚠ als Series S nur bei 1920×1080: sonst endet das Spiel beim Laden der Welt'; noteAsBefore = 'wie bisher'; noteNoRt = 'nur ohne Raytracing'
        noBuildFound = '● Keine Laufzeit gefunden: bitte unter „Vorbereitung“ den Ordner eines VIctory-Forks wählen (darin target\…\victory.exe, oder victory.exe selbst). Ein Palmline-Ordner oder ein larp-Paket geht auch (palmline.exe, target\…\palmline.exe oder bin\larp.exe darin).'
        readyAll = '✓ Alles bereit.'; readyMore = 'Einzelheiten ▾'; readyLess = 'Weniger ▴'
        endRuntime = 'beenden'; askEndTitle = 'Laufzeit beenden?'; askEndYes = 'Beenden'; ended = '{0} (Nummer {1}) wurde beendet.'
        askEndOwn = 'Diese Sitzung hat der Launcher gestartet.{1}{0}Ihr Fenster wird gebeten, sich zu schließen, wie bei einem Klick auf sein ×. Läuft die Laufzeit nach {2} s noch, wird sie beendet; was das Spiel bis dahin nicht gesichert hat, geht dann verloren.'
        askEndForeignTitle = 'Laufzeit beenden, die nicht von hier gestartet wurde?'
        askEndForeign = 'Diese Laufzeit hat der Launcher nicht gestartet (sondern jemand von Hand, ein anderes Programm oder ein Launcher-Fenster, das inzwischen geschlossen ist):{1}{0}{1}{1}Der Launcher kennt deshalb nur ihren Namen und kann ihr Fenster nicht um das Schließen bitten. Der Prozess wird sofort beendet. Was das Spiel seit dem letzten Speichern nicht gesichert hat, geht verloren.'
        runningStops = 'wird beendet …'
        stopAsked = 'Die Fenster der Sitzung wurden gebeten, sich zu schließen. Was in {0} s noch läuft, wird beendet.'
        stopEnded = 'Die Prozesse der Sitzung wurden beendet.'
        warmNothing = 'ⓘ Pipelines: noch nichts aufgezeichnet. Einmal mit diesem Fork spielen, danach vorwärmen.'
        gameVersion = 'Version {0}'; gamePlayed = 'gespielt {0}'; gameLast = 'zuletzt {0}'
        gameOtherExe = '⚠ Laut MicrosoftGame.config ist die ausführbare Datei des Spiels {0}, nicht {1}.'
        gameFolder = '⚠ Das ist ein Ordner. Bitte die ausführbare Datei darin wählen: {0}'
        gameBadTitle = 'Das ist nicht der Ordner des Spiels'
        gameBadWant = 'Erwartet wird der Ordner des Spiels: der mit game_scarlett_master.exe und den .rpf-Dateien des Spiels (darunter appdata0.rpf).'
        gameBadRuntime = '{0} ist das Programm einer Laufzeit oder eines Launchers (Palmline, ein Fork oder dieser Launcher), nicht das Spiel: {1}'
        gameBadOwnLauncher = '{0} liegt im Ordner dieses Launchers, nicht im Ordner des Spiels: {1}'
        gameBadOwnRuntime = '{0} liegt im Ordner einer Laufzeit (Palmline oder ein Fork), nicht im Ordner des Spiels: {1}'
        gameNotGameTitle = 'Diese Datei ist nicht das Spiel'
        gameNotGame = 'Diese Datei ist nicht das Spiel. Bitte game_scarlett_master.exe im Spielordner wählen.'
        gameNoConfig = '⚠ Neben {0} liegt keine MicrosoftGame.config: Meist ist die Datei dann nicht das Spiel, oder der Ordner des Spiels ist nicht vollständig. Bitte game_scarlett_master.exe im Spielordner wählen.'
        configTitle = 'Keine MicrosoftGame.config neben der Datei'; configYes = 'Trotzdem starten'; configNo = 'Nicht starten'
        configAsk = 'Neben der als Spiel gewählten Datei ({0}) liegt keine MicrosoftGame.config. Diese Datei liegt im Ordner des Spiels neben game_scarlett_master.exe. Fehlt sie, ist die gewählte Datei meist nicht das Spiel (etwa das Programm eines anderen Spiels), oder der Ordner des Spiels ist nicht vollständig kopiert; der Start bricht dann nach wenigen Sekunden ab.{1}Bitte game_scarlett_master.exe im Spielordner wählen. Trotzdem starten? Für diese Datei kommt die Frage danach nicht wieder.'
        configNotStarted = 'Nicht gestartet: Neben der als Spiel gewählten Datei liegt keine MicrosoftGame.config.'; configAnyway = 'Gestartet, obwohl neben der als Spiel gewählten Datei keine MicrosoftGame.config liegt.'
        gameBadPackage = 'Im gewählten Ordner liegt eine Laufzeit ({1}), etwa das Paket von Palmline, aber nicht das Spiel: {0}'
        gameBadNoExe = 'Im gewählten Ordner liegt keine game_scarlett_master.exe: {0}. Darin gefunden: {1}'
        gameBadNoRpf = 'Im gewählten Ordner liegt game_scarlett_master.exe, aber keine .rpf-Datei des Spiels (appdata0.rpf fehlt): {0}'
        gameBadNothing = 'nichts'; gameBadMore = '… und {0} weitere'
        gameBadPick = 'Bitte den Ordner des Spiels wählen.'; gameBadNotTaken = 'Diese Wahl übernimmt der Launcher nicht.'
        gameBadYes = 'Anderen Ordner wählen …'
        findGameSkipped = 'Übergangen, nicht der Ordner des Spiels: {0}'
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
        done = 'fertig nach {0} s'; failed = 'beendet mit Fehler {0} Siehe {1}.err'; cancelled = 'abgebrochen'
        sessionFailed = 'Die Sitzung endete von selbst mit Fehler {0}'
        sessionCrashed = 'Das Spiel ist abgestürzt: {0}'
        exitKnown = '{0}: {1}'; exitHigh = '{0} (dezimal {1}).'; exitLow = '{0} ({1}).'
        exitC0000135 = 'eine DLL fehlt. Meist wurde das Programm der Laufzeit von der falschen Stelle gestartet (ohne die Dateien, die neben ihm liegen), oder als Laufzeit ist die ausführbare Datei des Spiels gewählt.'
        exitC000007B = 'eine DLL passt nicht (32 statt 64 Bit) oder ist beschädigt.'
        exitC0000142 = 'eine DLL ließ sich nicht initialisieren.'
        exitC0000005 = 'Zugriffsverletzung: ein Absturz in der Laufzeit oder im Spiel.'
        exitC0000409 = 'die Laufzeit hat sich bei einem Fehler sofort selbst beendet (fail-fast): ein Absturz.'
        exitC00000FD = 'Stapelüberlauf: ein Absturz in der Laufzeit oder im Spiel.'
        exitC0000374 = 'der Speicher des Programms war beschädigt: ein Absturz.'
        exitC000001D = 'der Prozessor kennt einen Befehl nicht (meist fehlt AVX2).'
        exit80000003 = 'Haltepunkt: die Laufzeit hat bei einem Fehler angehalten.'
        exit887A0005 = 'die Grafikkarte ging verloren (device removed).'
        exit887A0006 = 'die Grafikkarte hat nicht mehr geantwortet (device hung).'
        exit887A0007 = 'die Grafikkarte wurde zurückgesetzt (device reset).'
        exit0000004E = 'bei Palmline und larp: keine Grafikkarte, auf der die Laufzeit laufen kann (kein nutzbares Direct3D-12-Gerät, oder der Karte fehlt eine nötige Fähigkeit).'
        exit0000004F = 'bei Palmline: Dem Prozessor fehlt ein Befehlssatz, den dieser Build der Laufzeit nutzt (etwa AVX2).'
        exit00000050 = 'bei Palmline: Im Ordner des Spiels hat die Übersetzung keinen der Shader des Spiels gefunden.'
        exit00000051 = 'bei Palmline: Die als Spiel gewählte Datei ist nicht das Spiel.'
        savedBroken = 'Die Einstellungsdatei ließ sich nicht lesen. Sie wurde nicht überschrieben, sondern beiseitegelegt: {0}'
        savedBrokenAnew = 'Die Einstellungsdatei ließ sich nicht lesen; der Launcher beginnt deshalb mit den Voreinstellungen. Sie wurde nicht überschrieben, sondern beiseitegelegt: {0}'
        saveFailed = 'Die Einstellungen ließen sich nicht speichern ({0}): {1}'
        historyBroken = 'Der Verlauf ließ sich nicht lesen. Er wurde nicht überschrieben, sondern beiseitegelegt: {0}'
        historyFailed = 'Der Verlauf ließ sich nicht speichern ({0}): {1}'
        guardSay = 'Speicherwächter:'; guardWarn = 'Nur warnen'; guardAsk = 'Fragen'; guardEnd = 'Sitzung beenden'
        guardSayTip = 'Während einer Sitzung sieht der Launcher jede Sekunde nach, wie viel Arbeitsspeicher frei ist und wie viel Windows noch zusagen kann (Commit: Arbeitsspeicher und Auslagerungsdatei zusammen). Unter {0} GB frei oder {1} GB Commit sagt er das einmal in den Zeilen. Unter {2} GB frei oder {3} GB Commit, zwei Sekunden hintereinander, gilt die Wahl hier. Die vier Schwellen stehen in launcher.json (guardWarnRam, guardWarnCommit, guardActRam, guardActCommit; 0 schaltet eine ab).'
        guardWarnTip = 'Unter der zweiten Schwelle nur eine weitere Zeile schreiben. Der Launcher beendet nichts (Voreinstellung).'
        guardAskTip = 'Unter der zweiten Schwelle fragen, ob die Sitzung beendet werden soll. Ohne Antwort läuft das Spiel weiter.'
        guardEndTip = 'Unter der zweiten Schwelle die Sitzung ohne Rückfrage beenden, bevor Windows selbst Programme abbricht: Ihr Fenster wird gebeten, sich zu schließen, und was nach der Frist (stopGrace in launcher.json, sonst 5 s) noch läuft, wird beendet. Was das Spiel nicht gespeichert hat, geht verloren.'
        guardLowRam = '⚠ Der Arbeitsspeicher wird knapp: noch {0:n1} GB frei (Schwelle {1:n1} GB). Andere Programme schließen: Browser, Aufnahme- und Chatprogramme, weitere Spiele.'
        guardLowCommit = '⚠ Windows kann kaum noch Speicher zusagen: noch {0:n1} GB Commit (Schwelle {1:n1} GB). Andere Programme schließen oder Windows die Auslagerungsdatei vergrößern lassen.'
        guardAct = '⚠ Der Speicher ist fast aufgebraucht: {0:n1} GB frei, {1:n1} GB Commit. Windows kann jetzt Programme von sich aus abbrechen: im Spiel speichern und andere Programme schließen. Der Launcher beendet nichts (Speicherwächter: „Nur warnen“).'
        guardEnds = '⚠ Der Speicherwächter beendet die Sitzung: nur noch {0:n1} GB frei, {1:n1} GB Commit (Schwellen: {2:n1} GB frei, {3:n1} GB Commit).'
        guardKept = 'Speicherwächter: Die Sitzung läuft weiter ({0:n1} GB frei, {1:n1} GB Commit).'
        askGuardTitle = 'Der Speicher ist fast aufgebraucht. Sitzung beenden?'
        askGuard = 'Frei sind noch {0:n1} GB Arbeitsspeicher und {1:n1} GB Commit. Wird es weniger, bricht Windows Programme von sich aus ab.{2}{2}„Beenden“ bittet das Fenster der Sitzung, sich zu schließen, und beendet die Laufzeit, wenn sie nach {3} s noch läuft: Was das Spiel bis dahin nicht gesichert hat, geht verloren.{2}„Weiterspielen“ lässt sie laufen: dann gleich im Spiel speichern und andere Programme schließen.'
        askGuardYes = 'Beenden'; askGuardNo = 'Weiterspielen'
        guardStallTip = 'Dieselbe Wahl gilt für den Einfrier-Wächter: Meldet die Laufzeit innerhalb von {1} s {0} Übergaben an den Grafiktreiber, die eine Sekunde oder länger gedauert haben („slow host submission“), sagt der Launcher das in den Zeilen und tut, was hier gewählt ist.'
        stallWarn = '⚠ Einfrier-Wächter: Die Laufzeit meldet {0} lange Übergaben an den Grafiktreiber innerhalb von {1} s, die längste {2:n1} s. Mehrere hintereinander können den ganzen Desktop anhalten: jetzt im Spiel speichern. Bleibt das Bild stehen, beendet „beenden“ unter dem Startknopf die Sitzung. Der Launcher beendet nichts (Speicherwächter: „Nur warnen“).'
        stallEnds = '⚠ Der Einfrier-Wächter beendet die Sitzung: {0} lange Übergaben an den Grafiktreiber innerhalb von {1} s, die längste {2:n1} s.'
        stallKept = 'Einfrier-Wächter: Die Sitzung läuft weiter.'
        askStallTitle = 'Der Grafiktreiber stockt. Sitzung beenden?'
        askStall = 'Die Laufzeit meldet {0} Übergaben an den Grafiktreiber, die eine Sekunde oder länger gedauert haben, innerhalb von {1} s; die längste {2:n1} s. Mehrere hintereinander können den ganzen Desktop anhalten.{3}{3}„Beenden“ bittet das Fenster der Sitzung, sich zu schließen, und beendet die Laufzeit, wenn sie nach {4} s noch läuft: Was das Spiel bis dahin nicht gesichert hat, geht verloren.{3}„Weiterspielen“ lässt sie laufen: dann gleich im Spiel speichern.'
        figures = 'Median {0:n1} fps  ·  untere 5 % {1:n1}  ·  schlechtester Wert {2:n1}  ·  erste Bildrate nach {3}'
        steadyHead = 'Ohne Aufwärmphase (erste {0:n0} s)'; steadyShort = 'Sitzung zu kurz'
        steadyLow = 'untere 1 % {0:n1}'; steadyLowFew = 'untere 1 %: zu wenige Messwerte ({0:n0} von {1:n0})'
        steadyHeld = '{0:n0} s gehalten {1:n1}'; steadyHeldNone = '{0:n0} s gehalten: zu wenige Messwerte'
        peakHead = 'Spitze'; peakRam = 'RAM {0}'; peakRamNone = 'RAM nicht gemessen'; peakVram = 'VRAM {0} ({1})'; peakVramNone = 'VRAM nicht gemeldet'
        peakBy_runtime = 'laut Laufzeit'; peakBy_windows = 'laut Windows'; memGb = '{0:n1} GB'; memMb = '{0:n0} MB'
        figuresTipAll = 'Median: der mittlere aller Messwerte der Sitzung. Untere 5 %: der Mittelwert des schlechtesten Zwanzigstels aller Messwerte. Schlechtester Wert: der niedrigste Messwert. Diese drei zählen jeden Messwert der Sitzung, auch die der Aufwärmphase.'
        figuresTipSteady = 'Ohne Aufwärmphase: Die ersten {0:n0} Sekunden nach der ersten gemeldeten Bildrate zählen nicht mit; in dieser Zeit lädt das Spiel, und die Laufzeit baut Shader und Pipelines. Untere 1 %: der Mittelwert des schlechtesten Hundertstels der Messwerte danach (dafür braucht es mindestens {1:n0}). {2:n0} s gehalten: die niedrigste Bildrate, über die die Sitzung {2:n0} Sekunden am Stück nicht hinauskam. Von jeder Folge von Messwerten, die {2:n0} Sekunden umspannt, zählt der beste, und von diesen der schlechteste: Ein einzelner Ruckler zählt hier nicht, ein Einbruch von {2:n0} Sekunden schon. Endet die Sitzung vor der Aufwärmphase, steht dort „Sitzung zu kurz“.'
        figuresTipPeaks = 'Spitze RAM: so viel Speicher hatten alle Programme der Sitzung zusammen höchstens belegt (zugesicherter Speicher, „private Bytes“: auch was davon ausgelagert war), wie Windows es für die Sitzung mitzählt. Spitze VRAM: so viel vom eigenen Speicher der Grafikkarte hatte die Sitzung höchstens belegt. „laut Laufzeit“: der höchste Stand, den die Laufzeit in ihren Zeilen genannt hat (manche Forks nennen ihn nur beim Start und wenn Windows das Budget ändert; die wahre Spitze kann dann höher liegen). „laut Windows“: der höchste Stand, den der Zähler „GPU Process Memory“ von Windows (dedizierter Grafikspeicher, wie im Task-Manager) für die Programme der Sitzung zeigte, einmal pro Sekunde gelesen. „nicht gemeldet“: Keine der beiden Quellen hat etwas gesagt.'
        footMemory = 'frei {0:n1} GB  ·  Commit {1:n1} GB'; footMemoryTip = 'Freier Arbeitsspeicher und was Windows noch zusagen kann (Commit), jede Sekunde gelesen, solange die Sitzung läuft.'
        netBlocked = '✓ Netzwerk: Das Programm dieses Forks ist durch die Windows-Firewall blockiert (ein- und ausgehend).'
        netOff = '⚠ Netzwerk: Die Sperrregeln für das Programm dieses Forks sind da, aber die Windows-Firewall ist für das aktuelle Netzwerk ausgeschaltet: blockiert ist nichts.'
        netHalf = '⚠ Netzwerk: Durch die Windows-Firewall ist nur {0} blockiert, nicht beide Richtungen.'; netIn = 'eingehend'; netOut = 'ausgehend'
        netOpen = 'ⓘ Netzwerk: nicht blockiert (die Sperre ist freiwillig: Tab FORKS › Einstellungen).'
        netUnknown = 'ⓘ Netzwerk: Die Windows-Firewall ließ sich nicht lesen ({0}).'
        netAsked = 'Windows fragt jetzt nach Administratorrechten, um die Firewall-Regeln für {0} zu ändern …'
        netRefused = 'Die Firewall-Regeln wurden nicht geändert: {0}'
        netFailed = 'Die Firewall-Regeln ließen sich nicht ändern (launcher-firewall.ps1 endete mit {0}).'
        netChanged = 'Die Firewall-Regeln wurden nicht geändert: {0} ist nicht mehr die Datei, die der Launcher bei seinem Start vorgefunden hat (seitdem geändert oder ersetzt). Mit Administratorrechten läuft nur, was der Launcher selbst geprüft hat. Nach einer eigenen Änderung oder einem Update des Launchers: den Launcher schließen und neu öffnen.'
        notFound = 'Nicht gefunden: {0}'; noBuild = 'Kein Build: {0}'
        stepNothing = 'Für diesen Schritt gibt es hier nichts zu tun (kein Programm oder kein Projekt, das sich bauen lässt).'
        stepClear = 'Treiber-Cache der Laufzeit leeren'; stepShaders = 'Shader übersetzen'; stepWarm = 'Pipelines vorwärmen'
        pickExeFilter = 'Programme (*.exe)|*.exe'; pickExe = 'Die ausführbare Datei deines eigenen Exemplars'
        findGameTip = 'Auf allen Laufwerken nach dem Spiel suchen: Ordner mit einer MicrosoftGame.config, deren ausführbare Datei daneben liegt (bis drei Ordnerebenen tief).'
        findGameNone = 'Kein Spiel gefunden (keine MicrosoftGame.config mit ihrer ausführbaren Datei, bis drei Ordnerebenen tief). Bitte mit „…“ selbst wählen.'
        findGameTitle = 'Gefunden ({0} von {1})'; findGameYes = 'Übernehmen'; findGameNext = 'Nächstes'; findGameSaid = 'Spiel gewählt: {0}'
        findGameAsk = '{0}{1}{2}'; findGameSlow = 'Die Suche hat nach {0} Sekunden aufgehört; was bis dahin gefunden war, wird gezeigt.'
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
        hRuntime = 'LAUFZEIT (VIctory-Fork oder Palmline)'; pickRuntime = 'Der Ordner eines VIctory-Forks (mit target\…\victory.exe darin) oder der Ordner mit victory.exe; ein Palmline-Ordner (mit palmline.exe oder target\…\palmline.exe darin) geht auch'
        startVia = 'ⓘ Start über {0}.'; startDirect = '{0} direkt (dieses Projekt hat kein Startskript; Schalter, die sein Programm nicht kennt, bleiben ohne Wirkung)'
        startDirectOwn = '{0} direkt; das eigene Startskript des Forks ({1}) wird nicht benutzt (wählbar in seinen Details unter „Alle Optionen“)'
        startResearch = '⚠ Kann das Spiel nicht starten: Dieses Projekt ist ein Werkzeug oder eine Forschungsarbeit ({0}), sein Start ist keiner, den der Launcher kennt. Wie es benutzt wird, steht in seiner eigenen Anleitung.'
        sumStart = 'Start: {0}'; sumResearch = 'startet das Spiel nicht (Werkzeug)'
        dllKind_streamline = 'NVIDIA DLSS (Streamline)'; dllKind_fidelityfx = 'AMD FSR (FidelityFX)'; dllKind_xess = 'Intel XeSS'; dllKind_d3d12 = 'Direct3D 12 Agility'
        dllMissing = '⚠ {0} ist gewählt, aber die Dateien dafür fehlen in diesem Fork; ohne sie läuft das Spiel ohne diesen Hochskalierer. Sein Skript {1} holt sie (einmal, vom Hersteller). Beim Start wird gefragt.'
        dllAskTitle = 'Dateien für {0} fehlen'
        dllAsk = 'Gewählt ist {0}, aber dieser Fork hat die Dateien dafür nicht (er sucht sie über {2}).{3}{3}Sein eigenes Skript {1} holt sie vom Hersteller; es läuft in einem eigenen Fenster und sagt dort, was es tut. Danach erneut starten.{3}{3}Ohne sie startet das Spiel ohne diesen Hochskalierer.'
        dllRun = '{0} ausführen'; dllWithout = 'Ohne starten'; dllUseFound = 'Gefundene DLSS-DLL nehmen'; dllFind = 'DLSS-DLL suchen'
        dllRunning = '{0} läuft in einem eigenen Fenster. Wenn es fertig ist, erneut starten.'
        dllWithoutSaid = 'Gestartet ohne {0}: Die Dateien fehlen.'
        dllMissingDoc = '⚠ {0} ist gewählt, aber der Ordner mit den Dateien dafür wurde nicht gefunden (der Fork liest ihn aus {1}); ohne sie läuft das Spiel ohne diesen Hochskalierer. Wie man sie bekommt, steht in der Anleitung des Forks.'
        dllAskDoc = 'Gewählt ist {0}, aber der Ordner mit den Dateien dafür wurde nicht gefunden (der Fork liest ihn aus {1}).{2}{2}Dieser Fork hat kein Skript, das sie holt; wie man sie bekommt, steht in seiner Anleitung. Ohne sie startet das Spiel ohne diesen Hochskalierer.'
        startPlay = 'scripts\play.ps1 dieses Forks (Schalter, die er nicht kennt, bleiben ohne Wirkung)'; startNvidia = 'scripts\play-nvidia.ps1'
        noCommand = 'Die Laufzeit dieses Forks kennt den Befehl „{0}“ nicht.'; noSwitch = 'Dieser Fork kennt diesen Schalter nicht.'
        verDiffers = '✗ Spieldateien am {0} geprüft: {1}. Einzelheiten stehen in der Ausgabe der Prüfung.'
        verNote = '{0:n0} Dateien, {1:n1} GB'; verBad = '{0} verändert, {1} fehlen, {2} nicht lesbar'
        noExe = '● Bitte oben die ausführbare Datei (.exe) des eigenen Spiel-Exemplars wählen.'
        clearNone = 'Auf diesem Rechner gibt es keinen Treiber-Cache von NVIDIA: nichts zu leeren.'
        progCount = '{0}  ·  {1:n0} von {2:n0}{3}'; progSome = '{0}  ·  {1:n0}'; progNote = '{0:0} %  ·  noch etwa {1}'; progPct = '{0:0} %'
        play_main = 'Spielen'; play_picture = 'Bild'; play_settings = 'Einstellungen'; play_prep = 'Vorbereitung'; play_controls = 'Steuerung'
        hProgress = 'FORTSCHRITT'; hPlayReady = 'BEREIT ZUM SPIELEN'; hPlayLines = 'WAS GERADE PASSIERT'; hPerf = 'BILDRATE UND HOCHSKALIERUNG'; hCard = 'GRAFIKKARTE'; hSteps = 'SCHRITTE'
        playPrepOpen = 'Zur Vorbereitung ›'; playReadyAll = '✓ Alles bereit: Start startet das Spiel sofort.'
        playReadyFirst = '● Noch nicht vorbereitet: {0}. Start baut das zuerst und startet das Spiel danach von selbst.'
        playReadyOff = '⚠ Noch nicht vorbereitet: {0}. Start startet trotzdem sofort; was fehlt, baut die Laufzeit dann im Spiel (das ruckelt).'
        prep_shaders = 'die Übersetzung der Shader'; prep_warm = 'die Pipelines'; prepAnd = ' und '
        prepFirst = 'Vor dem Start vorbereiten'; prepFirstTag = 'Fehlen Übersetzung oder Pipelines, baut Start sie zuerst und startet das Spiel, sobald alles fertig ist: So wird keine Pipeline im Spielfenster gebaut. Aus: Start startet sofort.'
        prepFirstQueued = 'Vor dem Start: {0}. Danach startet das Spiel von selbst.'; prepFirstDone = 'Vorbereitet. Das Spiel startet jetzt.'
        prepFirstFailed = '✗ „{0}“ ist mit einem Fehler beendet. Das Spiel wird nicht gestartet, sonst baute es die fehlenden Pipelines im Spielfenster. Warum, steht in den Zeilen darüber.'
        prepFirstStopped = '„{0}“ wurde abgebrochen. Das Spiel wird nicht gestartet.'
        secs = '{0} s'; mins = '{0} min'; stepOf = '{0}  ({1}/{2})'
        'frameGenerator.title' = 'Erzeuger der Zwischenbilder'
        'frameGenerator.text' = 'Was die Zwischenbilder rechnet (VICTORY_FRAME_GENERATOR): DLSS (nur NVIDIA), FSR (jede Karte), MVFG (der eigene der Laufzeit, jede Karte), DittoSR oder XeSS (jede Karte, nur 2×; braucht libxess.dll, libxess_fg.dll und libxell.dll in einem Ordner, siehe „DLSS-/XeSS-DLL suchen“). „Wie die Laufzeit“: sie wählt selbst. Nur mit Frame Generation und DLSS, FSR, XeSS oder DittoSR als Hochskalierer.'
        'reflex.title' = 'NVIDIA Reflex'
        'reflex.text' = 'Weniger Verzögerung zwischen Eingabe und Bild (VICTORY_REFLEX). Boost hält die Karte zusätzlich auf ihrem höchsten Takt. Nur auf NVIDIA-Karten; „Wie die Laufzeit“ ist an.'
        'dlssPreset.title' = 'DLSS-Modell'
        'dlssPreset.text' = 'Welches Modell DLSS nimmt (VICTORY_DLSS_PRESET): J bis M sind die neueren Transformer-Modelle und brauchen eine neuere nvngx_dlss.dll. Nur mit DLSS; „Wie die Laufzeit“ ist M.'
        reflexOn = 'An'; reflexBoost = 'Boost'
        'threadPriority.title' = 'Thread-Prioritäten'
        'threadPriority.text' = 'Hebt die Threads der Laufzeit, auf die ein Bild wartet, und die untersten Threads des Spiels an (VICTORY_HELPER_PRIORITY, VICTORY_TITLE_PRIORITIES). Hilft auf Intel-Karten und Prozessoren mit wenigen Kernen; auf dem 8-Kern-Rechner mit NVIDIA-Karte kostete es etwa 3 Bilder/s. „Automatisch“: an mit einer Intel-Karte, sonst aus.'
        prioAuto = 'Automatisch'; prioOn = 'An'; prioHereOn = 'hier: an (Intel-Karte)'; prioHereOff = 'hier: aus (keine Intel-Karte)'
        upNoNvidia = 'nur mit einer NVIDIA-Karte'; upNoDlss = 'nvngx_dlss.dll fehlt. Klicken: suchen oder bei NVIDIA herunterladen (oder darunter „DLSS-/XeSS-DLL suchen“)'; upNoDlssg = 'nvngx_dlssg.dll fehlt. Klicken: suchen oder bei NVIDIA herunterladen (oder darunter „DLSS-/XeSS-DLL suchen“)'
        upNoFsr = 'amd_fidelityfx_loader_dx12.dll fehlt (Ordner fsr\ neben {0})'; upNoDitto = 'amd_fidelityfx_dx12.dll fehlt (Ordner dittosr\ neben {0})'
        upNoXess = 'libxess.dll fehlt (darunter: „DLSS-/XeSS-DLL suchen“)'
        upNoXessFg = 'libxess.dll, libxess_fg.dll und libxell.dll müssen in einem Ordner liegen (darunter: „DLSS-/XeSS-DLL suchen“)'
        upChosenNot = '⚠ {0}: {1}. Gestartet wird ohne.'; upFgNeedsHost = 'nur mit DLSS, FSR, XeSS oder DittoSR als Hochskalierer'; upPresetNeedsDlss = 'nur mit DLSS als Hochskalierer'
    }
    en = @{
        sub = 'Runtime launcher  ·  {0}'
        bgPick = 'Own background picture…'
        bgPickTip = 'A picture of your own (a screenshot of yours, for instance) as the background. It is copied to %LOCALAPPDATA%\VIctory-Launcher and stays on this computer.'
        bgReset = 'Reset background'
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
        sessionTooLong = 'This session ran for more than {0} in one go: its time is not added to the time played.'
        sessionUnseen = 'The start line came back at once while its program runs on ({0}): the launcher cannot see this session''s end and counts no time played for it.'
        safe = 'Safe mode'; safeTag = 'Without the newer, faster paths. The first thing to try when something looks wrong.'
        native16 = 'Native 16-bit shaders'
        native16Tag = 'The picture comes closer to the console''s: the translated shaders compute with native 16-bit operations (Shader Model 6.2). The first start after switching it rebuilds the runtime''s pipelines once (a few minutes). Cards without native 16-bit support take the previous way by themselves. For cards by NVIDIA, AMD and Intel.'
        start = '▶  Start game'; running = 'The runtime is running.'
        'output.title' = 'Output size'
        'output.text' = 'The size at which the game renders its finished picture (VICTORY_OUTPUT). Smaller is faster and softer.'
        'renderScale.title' = 'Internal drawing size'
        'renderScale.text' = 'How large the game draws before its own upscaler enlarges the picture (VICTORY_RENDER_SCALE). 100 % is the sharpest and much heavier, 50 % the lightest.'
        'scaler.title' = 'Upscaler'
        'scaler.text' = 'What enlarges the picture: one of the game''s two upscalers (VICTORY_UPSCALER: its own, which Series X takes, or the built-in AMD FidelityFX, which Series S takes), or an upscaler of the runtime in their place: DLSS (NVIDIA RTX), FSR (any card), XeSS (any card; always with Palmline, else only where the program names it), DittoSR.'
        'frameInterval.title' = 'Frame rate'
        'frameInterval.text' = 'The game paces itself at 30 frames a second. The other values allow it 60 or 120 (VICTORY_FRAME_INTERVAL_MS=16.667 or 8.333) or take the cap away (0): menus and videos reach that, the game world not necessarily with today''s build.'
        'upscaleMode.title' = 'Upscaler mode'
        'upscaleMode.text' = 'How large the picture is rendered before DLSS, FSR, XeSS or DittoSR enlarges it: native (100 %) to ultra performance (33 %). Only with one of them chosen above.'
        'windowMax.title' = 'Window size'
        'windowMax.text' = 'How large the window gets on the desktop at most (VICTORY_WINDOW_MAX). The picture is scaled into it; this does not change the render size.'
        'ambient.title' = 'Strength of the substitute light'
        'ambient.text' = 'Strength of the runtime''s substitute for the indirect light (VICTORY_AMBIENT), 0.2 to 1. It always runs when ray tracing is off, and never beside it.'
        lit = 'Substitute light'; litTagOn = 'Always on with ray tracing off.'; litTagOff = 'Only with ray tracing off.'
        'ambientAir.title' = 'Haze in rooms'
        'ambientAir.text' = 'Limits what the air in rooms scatters to a multiple of the light around it (VICTORY_AMBIENT_AIR). Smaller: less haze. Off: it stays.'
        console = 'Console'; gameScale = 'Game (⅔)'; scalerGame = 'Game (its own)'; scalerFidelity = 'Game (FidelityFX)'
        pace30 = '30 (the game''s pace)'; upTo60 = 'Up to 60'; upTo120 = 'Up to 120'; uncapped = 'Uncapped'; sumUncapped = 'frame rate uncapped'; sumHost = 'upscaler {0}'; modeDefault = 'As the runtime does'; noteWindowFit = 'in the output''s shape: {0}'; noteRtNotHere = 'this fork has no ray tracing: the substitute light runs'; dlssUltraQuality = 'Ultra quality (77 %)'; dlssUltraPerformance = 'Ultra performance (33 %)'; screenSize = 'Screen ({0})'; off = 'Off'
        drawn = 'drawn {0}'; sumUpscaler = 'the game''s upscaler'; sumUpTo = 'up to {0} frames/s'; sum30 = '30 frames/s'; sumWindow = 'window up to {0}'
        sumRtOn = 'ray tracing on'; sumRtOffDark = 'ray tracing off, no substitute light'; sumRtOff = 'ray tracing off, substitute light {0}'
        sumNoPanel = 'no performance overlay'; sumSafe = 'safe mode'; sumNative16 = 'native 16-bit shaders'; sumShader32 = 'without native 16-bit shaders'; sumLog = 'with log'
        sumSafeRuntime = 'safe mode by the runtime'; sumFgOffSafe = 'frame generation off (the runtime''s safe mode)'
        sessionNotStarted = 'The game was not started: the start line ran, but no program was run.'
        safeByRuntime = 'The runtime started this session in its safe mode by itself. Reason: {0}'
        safeByRuntimeFg = 'The runtime started this session in its safe mode by itself, with frame generation off. Reason: {0}'
        noteConsole = 'the console''s: {0}'; noteXOnly = 'Series X only  ·  {0}'; noteNotFidelity = 'not with FidelityFX  ·  {0}'
        noteFidelityS = '⚠ as Series S only at 1920×1080: else the game ends when it loads the world'; noteAsBefore = 'as before'; noteNoRt = 'only without ray tracing'
        noBuildFound = '● No runtime found: please pick the folder of a VIctory fork under “Preparation” (with target\…\victory.exe in it, or victory.exe itself). A Palmline folder or a larp package works too (palmline.exe, target\…\palmline.exe or bin\larp.exe in it).'
        readyAll = '✓ Everything is ready.'; readyMore = 'Details ▾'; readyLess = 'Less ▴'
        endRuntime = 'end it'; askEndTitle = 'End the runtime?'; askEndYes = 'End it'; ended = '{0} (number {1}) was ended.'
        askEndOwn = 'The launcher started this session.{1}{0}Its window is asked to close, as a click on its × asks. If the runtime still runs after {2} s, it is ended; what the game has not saved by then is lost.'
        askEndForeignTitle = 'End a runtime that was not started from here?'
        askEndForeign = 'The launcher did not start this runtime (someone did by hand, or another program, or a window of the launcher that is closed by now):{1}{0}{1}{1}So the launcher knows it only by its name and cannot ask its window to close. The process is ended at once. What the game has not saved since its last save is lost.'
        runningStops = 'being ended …'
        stopAsked = 'The session''s windows were asked to close. What still runs in {0} s is ended.'
        stopEnded = 'The session''s processes were ended.'
        warmNothing = 'ⓘ Pipelines: nothing written down yet. Play once with this fork, then warm up.'
        gameVersion = 'version {0}'; gamePlayed = 'played {0}'; gameLast = 'last {0}'
        gameOtherExe = '⚠ MicrosoftGame.config names {0} as the game''s executable, not {1}.'
        gameFolder = '⚠ This is a folder. Please pick the executable in it: {0}'
        gameBadTitle = 'This is not the game''s folder'
        gameBadWant = 'Expected is the game''s folder: the one with game_scarlett_master.exe and the game''s .rpf files (appdata0.rpf among them).'
        gameBadRuntime = '{0} is the program of a runtime or a launcher (Palmline, a fork or this launcher), not the game: {1}'
        gameBadOwnLauncher = '{0} lies in this launcher''s folder, not in the game''s folder: {1}'
        gameBadOwnRuntime = '{0} lies in the folder of a runtime (Palmline or a fork), not in the game''s folder: {1}'
        gameNotGameTitle = 'This file is not the game'
        gameNotGame = 'This file is not the game. Please choose game_scarlett_master.exe in the game folder.'
        gameNoConfig = '⚠ There is no MicrosoftGame.config beside {0}: mostly the file is then not the game, or the game''s folder is not complete. Please choose game_scarlett_master.exe in the game folder.'
        configTitle = 'No MicrosoftGame.config beside the file'; configYes = 'Start anyway'; configNo = 'Do not start'
        configAsk = 'There is no MicrosoftGame.config beside the file chosen as the game ({0}). That file lies in the game''s folder beside game_scarlett_master.exe. Where it is missing, the file chosen is mostly not the game (another game''s program, for one), or the game''s folder was not copied completely; the start then ends within a few seconds.{1}Please choose game_scarlett_master.exe in the game folder. Start anyway? For this file the question does not come again.'
        configNotStarted = 'Not started: there is no MicrosoftGame.config beside the file chosen as the game.'; configAnyway = 'Started although there is no MicrosoftGame.config beside the file chosen as the game.'
        gameBadPackage = 'The folder chosen holds a runtime ({1}), such as Palmline''s own package, but not the game: {0}'
        gameBadNoExe = 'There is no game_scarlett_master.exe in the folder chosen: {0}. Found in it: {1}'
        gameBadNoRpf = 'The folder chosen holds game_scarlett_master.exe, but none of the game''s .rpf files (appdata0.rpf is missing): {0}'
        gameBadNothing = 'nothing'; gameBadMore = '… and {0} more'
        gameBadPick = 'Please choose the game''s folder.'; gameBadNotTaken = 'The launcher does not take this choice.'
        gameBadYes = 'Choose another folder …'
        findGameSkipped = 'Passed over, not the game''s folder: {0}'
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
        done = 'done after {0} s'; failed = 'ended with error {0} See {1}.err'; cancelled = 'cancelled'
        sessionFailed = 'The session ended by itself with error {0}'
        sessionCrashed = 'The game crashed: {0}'
        exitKnown = '{0}: {1}'; exitHigh = '{0} (decimal {1}).'; exitLow = '{0} ({1}).'
        exitC0000135 = 'a DLL is missing. Mostly the runtime''s program was started from the wrong place (without the files that lie beside it), or the game''s executable was chosen as the runtime.'
        exitC000007B = 'a DLL does not fit (32-bit in place of 64-bit) or is damaged.'
        exitC0000142 = 'a DLL could not be initialised.'
        exitC0000005 = 'access violation: a crash in the runtime or in the game.'
        exitC0000409 = 'the runtime ended itself at once on a fault (fail-fast): a crash.'
        exitC00000FD = 'stack overflow: a crash in the runtime or in the game.'
        exitC0000374 = 'the program''s memory was damaged: a crash.'
        exitC000001D = 'the processor does not know an instruction (mostly AVX2 is missing).'
        exit80000003 = 'breakpoint: the runtime stopped on a fault.'
        exit887A0005 = 'the graphics card was lost (device removed).'
        exit887A0006 = 'the graphics card stopped answering (device hung).'
        exit887A0007 = 'the graphics card was reset (device reset).'
        exit0000004E = 'with Palmline and larp: no graphics card the runtime can run on (no usable Direct3D 12 device, or the card lacks something it needs).'
        exit0000004F = 'with Palmline: the processor lacks an instruction set this build of the runtime uses (AVX2, for one).'
        exit00000050 = 'with Palmline: the translation found none of the game''s shaders in the game folder.'
        exit00000051 = 'with Palmline: the file chosen as the game is not the game.'
        savedBroken = 'The settings file could not be read. It was not written over but moved aside: {0}'
        savedBrokenAnew = 'The settings file could not be read, so the launcher starts from its defaults. It was not written over but moved aside: {0}'
        saveFailed = 'The settings could not be saved ({0}): {1}'
        historyBroken = 'The history could not be read. It was not written over but moved aside: {0}'
        historyFailed = 'The history could not be saved ({0}): {1}'
        guardSay = 'Memory guard:'; guardWarn = 'Only warn'; guardAsk = 'Ask'; guardEnd = 'End the session'
        guardSayTip = 'While a session runs, the launcher looks once a second at how much memory is free and how much Windows can still promise (commit: memory and page file together). Under {0} GB free or {1} GB of commit it says so once in the lines. Under {2} GB free or {3} GB of commit, two seconds in a row, the choice here applies. The four limits are in launcher.json (guardWarnRam, guardWarnCommit, guardActRam, guardActCommit; 0 turns one off).'
        guardWarnTip = 'Under the second limit, only write one more line. The launcher ends nothing (the default).'
        guardAskTip = 'Under the second limit, ask whether the session is to be ended. Without an answer the game goes on.'
        guardEndTip = 'Under the second limit, end the session without asking, before Windows ends programs itself: its window is asked to close, and what still runs after the time given (stopGrace in launcher.json, else 5 s) is ended. What the game has not saved is lost.'
        guardLowRam = '⚠ Memory is running low: {0:n1} GB still free (limit {1:n1} GB). Close other programs: browsers, recording and chat programs, other games.'
        guardLowCommit = '⚠ Windows can promise hardly any more memory: {0:n1} GB of commit left (limit {1:n1} GB). Close other programs, or let Windows enlarge its page file.'
        guardAct = '⚠ Memory is almost used up: {0:n1} GB free, {1:n1} GB of commit. Windows may now end programs by itself: save in the game and close other programs. The launcher ends nothing (memory guard: "Only warn").'
        guardEnds = '⚠ The memory guard ends the session: only {0:n1} GB free, {1:n1} GB of commit (limits: {2:n1} GB free, {3:n1} GB of commit).'
        guardKept = 'Memory guard: the session goes on ({0:n1} GB free, {1:n1} GB of commit).'
        askGuardTitle = 'Memory is almost used up. End the session?'
        askGuard = '{0:n1} GB of memory are still free, and {1:n1} GB of commit. With less, Windows ends programs by itself.{2}{2}"End it" asks the session''s window to close, and ends the runtime if it still runs after {3} s: what the game has not saved by then is lost.{2}"Keep playing" lets it run: then save in the game right away and close other programs.'
        askGuardYes = 'End it'; askGuardNo = 'Keep playing'
        guardStallTip = 'The same choice applies to the freeze watch: when the runtime reports {0} submissions to the graphics driver that took a second or more within {1} s ("slow host submission"), the launcher says so in the lines and does what is chosen here.'
        stallWarn = '⚠ Freeze watch: the runtime reports {0} long submissions to the graphics driver within {1} s, the longest {2:n1} s. Several in a row can bring the whole desktop to a halt: save in the game now. If the picture stands still, "end it" under the start button ends the session. The launcher ends nothing (memory guard: "Only warn").'
        stallEnds = '⚠ The freeze watch ends the session: {0} long submissions to the graphics driver within {1} s, the longest {2:n1} s.'
        stallKept = 'Freeze watch: the session goes on.'
        askStallTitle = 'The graphics driver is stalling. End the session?'
        askStall = 'The runtime reports {0} submissions to the graphics driver that took a second or more within {1} s, the longest {2:n1} s. Several in a row can bring the whole desktop to a halt.{3}{3}"End it" asks the session''s window to close, and ends the runtime if it still runs after {4} s: what the game has not saved by then is lost.{3}"Keep playing" lets it run: then save in the game right away.'
        figures = 'median {0:n1} fps  ·  5 % low {1:n1}  ·  worst {2:n1}  ·  first frame rate after {3}'
        steadyHead = 'without the warm-up (first {0:n0} s)'; steadyShort = 'session too short'
        steadyLow = '1 % low {0:n1}'; steadyLowFew = '1 % low: too few readings ({0:n0} of {1:n0})'
        steadyHeld = 'held {0:n0} s {1:n1}'; steadyHeldNone = 'held {0:n0} s: too few readings'
        peakHead = 'peak'; peakRam = 'RAM {0}'; peakRamNone = 'RAM not measured'; peakVram = 'VRAM {0} ({1})'; peakVramNone = 'VRAM not reported'
        peakBy_runtime = 'runtime''s own report'; peakBy_windows = 'Windows'' counter'; memGb = '{0:n1} GB'; memMb = '{0:n0} MB'
        figuresTipAll = 'Median: the one in the middle of all the session''s readings. 5 % low: the mean of the worst twentieth of all readings. Worst: the lowest reading. These three count every reading of the session, those of the warm-up too.'
        figuresTipSteady = 'Without the warm-up: the first {0:n0} seconds after the first frame rate said do not count; in that time the game loads and the runtime makes shaders and pipelines. 1 % low: the mean of the worst hundredth of the readings after that (it takes at least {1:n0} of them). Held {2:n0} s: the lowest frame rate the session did not get above for {2:n0} seconds on end. Of every run of readings that spans {2:n0} seconds the best one is taken, and of these the worst: a single hitch does not count here, a dip of {2:n0} seconds does. Where the session ends before the warm-up does, it says "session too short".'
        figuresTipPeaks = 'Peak RAM: the most memory all the session''s programs together had taken at one time (committed memory, "private bytes": also what of it was paged out), as Windows counts it for the session. Peak VRAM: the most of the graphics card''s own memory the session had in use. "runtime''s own report": the highest figure the runtime named in its lines (some forks name it only at the start and when Windows changes the budget; the true peak may then be higher). "Windows'' counter": the highest figure Windows'' counter "GPU Process Memory" (dedicated usage, as in Task Manager) showed for the session''s programs, read once a second. "not reported": neither source said anything.'
        footMemory = 'free {0:n1} GB  ·  commit {1:n1} GB'; footMemoryTip = 'Free memory and what Windows can still promise (commit), read once a second while the session runs.'
        netBlocked = '✓ Network: this fork''s program is blocked by Windows Firewall (in and out).'
        netOff = '⚠ Network: the block rules for this fork''s program are there, but Windows Firewall is off for the current network: nothing is blocked.'
        netHalf = '⚠ Network: Windows Firewall blocks only {0}, not both directions.'; netIn = 'incoming'; netOut = 'outgoing'
        netOpen = 'ⓘ Network: not blocked (the block is optional: FORKS tab › Settings).'
        netUnknown = 'ⓘ Network: Windows Firewall could not be read ({0}).'
        netAsked = 'Windows now asks for an administrator''s rights to change the firewall rules for {0} …'
        netRefused = 'The firewall rules were not changed: {0}'
        netFailed = 'The firewall rules could not be changed (launcher-firewall.ps1 ended with {0}).'
        netChanged = 'The firewall rules were not changed: {0} is no longer the file the launcher found when it started (changed or replaced since). Only what the launcher checked itself is run with an administrator''s rights. After a change of your own, or an update of the launcher: close the launcher and open it again.'
        notFound = 'Not found: {0}'; noBuild = 'No build: {0}'
        stepNothing = 'There is nothing to do for this step here (no program, or no project that can be built).'
        stepClear = 'Clear the runtime''s driver cache'; stepShaders = 'Translate shaders'; stepWarm = 'Warm up pipelines'
        pickExeFilter = 'Programs (*.exe)|*.exe'; pickExe = 'The executable of your own copy'
        findGameTip = 'Look for the game on every drive: folders with a MicrosoftGame.config whose executable lies beside it (up to three folder levels deep).'
        findGameNone = 'No game found (no MicrosoftGame.config with its executable, up to three folder levels deep). Please choose it yourself with "…".'
        findGameTitle = 'Found ({0} of {1})'; findGameYes = 'Take it'; findGameNext = 'Next'; findGameSaid = 'Game chosen: {0}'
        findGameAsk = '{0}{1}{2}'; findGameSlow = 'The search stopped after {0} seconds; what was found until then is shown.'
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
        hRuntime = 'RUNTIME (VIctory fork or Palmline)'; pickRuntime = 'The folder of a VIctory fork (with target\…\victory.exe in it) or the folder with victory.exe; a Palmline folder (with palmline.exe or target\…\palmline.exe in it) works too'
        startVia = 'ⓘ Started through {0}.'; startDirect = '{0} itself (this project has no start script; a switch its program does not know does nothing)'
        startDirectOwn = '{0} itself; the fork''s own start script ({1}) is not used (it can be chosen in its details under "All options")'
        startResearch = '⚠ Cannot start the game: this project is a tool or research work ({0}); its start is not one the launcher knows. Its own instructions say how it is used.'
        sumStart = 'start: {0}'; sumResearch = 'cannot start the game (tool)'
        dllKind_streamline = 'NVIDIA DLSS (Streamline)'; dllKind_fidelityfx = 'AMD FSR (FidelityFX)'; dllKind_xess = 'Intel XeSS'; dllKind_d3d12 = 'Direct3D 12 Agility'
        dllMissing = '⚠ {0} is chosen, but this fork lacks its files; without them the game runs without that upscaler. Its script {1} fetches them (once, from the maker). The start asks.'
        dllAskTitle = 'Files for {0} missing'
        dllAsk = '{0} is chosen, but this fork does not have its files (it looks for them by {2}).{3}{3}Its own script {1} fetches them from the maker; it runs in a window of its own and says there what it does. Start again afterwards.{3}{3}Without them the game starts without that upscaler.'
        dllRun = 'Run {0}'; dllWithout = 'Start without'; dllUseFound = 'Use the DLSS DLL found'; dllFind = 'Find DLSS DLL'
        dllRunning = '{0} runs in a window of its own. Start again when it is done.'
        dllWithoutSaid = 'Started without {0}: its files are missing.'
        dllMissingDoc = '⚠ {0} is chosen, but the folder of its files was not found (the fork reads it from {1}); without them the game runs without that upscaler. The fork''s own instructions say how to get them.'
        dllAskDoc = '{0} is chosen, but the folder of its files was not found (the fork reads it from {1}).{2}{2}This fork has no script that fetches them; its own instructions say how to get them. Without them the game starts without that upscaler.'
        startPlay = 'this fork''s scripts\play.ps1 (a switch it does not know does nothing)'; startNvidia = 'scripts\play-nvidia.ps1'
        noCommand = 'This fork''s runtime has no command "{0}".'; noSwitch = 'This fork does not have this switch.'
        verDiffers = '✗ Game files verified on {0}: {1}. The details are in the check''s output.'
        verNote = '{0:n0} files, {1:n1} GB'; verBad = '{0} changed, {1} missing, {2} unreadable'
        noExe = '● Please pick the executable (.exe) of your own copy of the game above.'
        clearNone = 'There is no NVIDIA driver cache on this computer: nothing to clear.'
        progCount = '{0}  ·  {1:n0} of {2:n0}{3}'; progSome = '{0}  ·  {1:n0}'; progNote = '{0:0} %  ·  about {1} left'; progPct = '{0:0} %'
        play_main = 'Play'; play_picture = 'Picture'; play_settings = 'Settings'; play_prep = 'Preparation'; play_controls = 'Controls'
        hProgress = 'PROGRESS'; hPlayReady = 'READY TO PLAY'; hPlayLines = 'WHAT IS HAPPENING'; hPerf = 'FRAME RATE AND UPSCALING'; hCard = 'GRAPHICS CARD'; hSteps = 'STEPS'
        playPrepOpen = 'To the preparation ›'; playReadyAll = '✓ Everything is ready: Start starts the game at once.'
        playReadyFirst = '● Not prepared yet: {0}. Start builds that first and then starts the game by itself.'
        playReadyOff = '⚠ Not prepared yet: {0}. Start starts at once all the same; what is missing the runtime then builds in the game (that stutters).'
        prep_shaders = 'the translation of the shaders'; prep_warm = 'the pipelines'; prepAnd = ' and '
        prepFirst = 'Prepare before starting'; prepFirstTag = 'Where the translation or the pipelines are missing, Start builds them first and starts the game once all is done: no pipeline is built in the game''s window. Off: Start starts at once.'
        prepFirstQueued = 'Before the start: {0}. The game starts by itself afterwards.'; prepFirstDone = 'Prepared. The game starts now.'
        prepFirstFailed = '✗ "{0}" ended with an error. The game is not started; it would build the missing pipelines in its window. Why is in the lines above.'
        prepFirstStopped = '"{0}" was cancelled. The game is not started.'
        secs = '{0} s'; mins = '{0} min'; stepOf = '{0}  ({1}/{2})'
        'frameGenerator.title' = 'Frame generator'
        'frameGenerator.text' = 'What makes the frames in between (VICTORY_FRAME_GENERATOR): DLSS (NVIDIA only), FSR (any card), MVFG (the runtime''s own, any card), DittoSR or XeSS (any card, 2× only; needs libxess.dll, libxess_fg.dll and libxell.dll in one folder, see "Find DLSS/XeSS DLL"). "As the runtime does": it picks by itself. Only with frame generation and DLSS, FSR, XeSS or DittoSR as the upscaler.'
        'reflex.title' = 'NVIDIA Reflex'
        'reflex.text' = 'Less delay between input and picture (VICTORY_REFLEX). Boost also holds the card at its highest clock. NVIDIA cards only; "As the runtime does" is on.'
        'dlssPreset.title' = 'DLSS model'
        'dlssPreset.text' = 'Which model DLSS takes (VICTORY_DLSS_PRESET): J to M are the newer transformer models and need a newer nvngx_dlss.dll. DLSS only; "As the runtime does" is M.'
        reflexOn = 'On'; reflexBoost = 'Boost'
        'threadPriority.title' = 'Thread priorities'
        'threadPriority.text' = 'Raises the runtime''s threads a frame waits for, and the game''s lowest threads (VICTORY_HELPER_PRIORITY, VICTORY_TITLE_PRIORITIES). Helps on Intel cards and processors with few cores; on the 8-core computer with an NVIDIA card it cost about 3 frames a second. "Automatic": on with an Intel card, else off.'
        prioAuto = 'Automatic'; prioOn = 'On'; prioHereOn = 'here: on (Intel card)'; prioHereOff = 'here: off (no Intel card)'
        upNoNvidia = 'NVIDIA cards only'; upNoDlss = 'nvngx_dlss.dll is missing. Click: find it or download it from NVIDIA (or below: "Find DLSS/XeSS DLL")'; upNoDlssg = 'nvngx_dlssg.dll is missing. Click: find it or download it from NVIDIA (or below: "Find DLSS/XeSS DLL")'
        upNoFsr = 'amd_fidelityfx_loader_dx12.dll is missing (folder fsr\ beside {0})'; upNoDitto = 'amd_fidelityfx_dx12.dll is missing (folder dittosr\ beside {0})'
        upNoXess = 'libxess.dll is missing (below: "Find DLSS/XeSS DLL")'
        upNoXessFg = 'libxess.dll, libxess_fg.dll and libxell.dll must lie in one folder (below: "Find DLSS/XeSS DLL")'
        upChosenNot = '⚠ {0}: {1}. Started without it.'; upFgNeedsHost = 'only with DLSS, FSR, XeSS or DittoSR as the upscaler'; upPresetNeedsDlss = 'only with DLSS as the upscaler'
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
# The code a program ended with, to be said: `name` as it is looked up (Windows' own codes, which
# are large, in sixteens), `means` what it means where Windows has a meaning for it (a program
# that could not begin, or crashed: the texts exit<code>), and `text` both, or the number both ways.
function Get-Exit($code) {
    $n = 0L
    if (-not [long]::TryParse("$code", [ref]$n) -or $n -gt [uint32]::MaxValue -or $n -lt [int]::MinValue) { return @{ name = "$code"; means = ''; text = "$code." } }
    if ($n -gt [int]::MaxValue) { $n -= 4294967296 }
    $hex = ([int]$n).ToString('X8')
    $means = if ($script:texts.de.ContainsKey("exit$hex")) { T "exit$hex" } else { '' }
    # (A small code of a program's own, such as 78, by its number; Windows' own in sixteens.)
    if ($means) { $name = if ($n -ge 0 -and $n -lt 65536) { "$n" } else { "0x$hex" }; @{ name = $name; means = $means; text = (T 'exitKnown' @($name, $means)) } }
    elseif ($n -lt 0) { @{ name = "0x$hex"; means = ''; text = (T 'exitHigh' @("0x$hex", "$n")) } }
    else { @{ name = "$n"; means = ''; text = (T 'exitLow' @("$n", ('0x' + ([int]$n).ToString('X')))) } }
}

# The translator's version: a change of it means everything is translated and made again.
# The runtime: a fork's folder with its program in it (a checkout's build, the one with
# diagnostics first as the forks' scripts start it, or the program itself). Then Palmline's: a
# checkout's release build first (the one its README builds and its packages hold), or a
# package's palmline.exe.
function Find-Program($folder, [switch]$Here) {
    if (-not "$folder" -or -not (Test-Path -LiteralPath $folder -PathType Container)) { return $null }
    # (The Palmline Launcher knows palmline.exe alone.)
    if ($script:edition -eq 'palmline') {
        foreach ($p in 'palmline.exe', 'bin\palmline.exe', 'target\release\palmline.exe', 'target\diag\palmline.exe') { $file = Join-Path $folder $p; if (Test-Path -LiteralPath $file -PathType Leaf) { return $file } }
        return $null
    }
    # A checkout: the program its source builds (launcher-detect.ps1: the runtime's [[bin]] or
    # package, in its workspace however far down, or in the package a build script made of it).
    if (-not $Here -and (Get-Command Find-SrcProgram -ErrorAction SilentlyContinue)) { $src = Find-SrcProgram $folder; if ($src) { return $src } }
    # (A checkout whose workspace lies one folder down is looked into as well.)
    $places = @($folder)
    if (-not $Here) { $places += @(Get-ChildItem -LiteralPath $folder -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'Cargo.toml') } | ForEach-Object { $_.FullName }) }
    foreach ($place in $places) {
        $known = @('target\diag\victory.exe', 'target\release\victory.exe', 'target\debug\victory.exe', 'victory.exe')
        foreach ($n in 'palmline', 'larp') { $known += "target\release\$n.exe", "target\diag\$n.exe", "target\debug\$n.exe", "$n.exe", "bin\$n.exe" }
        foreach ($p in $known) {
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
        # (A workspace: the packages of its programs under apps\, as larp's has its one.)
        foreach ($t in @(Get-ChildItem -LiteralPath (Join-Path $place 'apps') -Filter 'Cargo.toml' -Recurse -Depth 1 -File -ErrorAction SilentlyContinue)) {
            if ((Get-Content -LiteralPath $t.FullName -Raw) -match '(?ms)^\[package\].*?^\s*name\s*=\s*"([A-Za-z0-9_.-]+)"') { $names += $matches[1] }
        }
        foreach ($name in $names) {
            foreach ($profile in 'release', 'diag', 'debug') {
                $file = Join-Path $place "target\$profile\$name.exe"
                if (Test-Path -LiteralPath $file -PathType Leaf) { return $file }
            }
        }
    }
    # Else a program there (in the folder, its bin\, its target\release or target\diag, and in each
    # folder one down and its bin\: a release that keeps its runtime in a folder of its own beside a
    # launcher of its own) that says of itself what such a runtime says. "Run an Xbox Series title"
    # is the runtime's own line and goes before a command run with --execute and folders by
    # <NAME>_DATA_DIR alone (a project's own launcher may say that much of the runtime it starts);
    # of those alike, one whose name is not that of a launcher, setup, installer or updater, then
    # the one nearer the top, then by name. (Only in a folder chosen: not in those the launcher
    # looks into by itself at its start.)
    if ($Here) { return $null }
    $dirs = @()
    foreach ($place in $places) { foreach ($sub in '', 'bin', 'target\release', 'target\diag') { $dirs += , @($(if ($sub) { Join-Path $place $sub } else { $place }), 0) } }
    # (One folder down only in a folder that is no checkout: a release's, or one of the owner's own.)
    $checkout = (Test-Path -LiteralPath (Join-Path $folder '.git')) -or (Test-Path -LiteralPath (Join-Path $folder 'Cargo.toml') -PathType Leaf)
    foreach ($down in @(if (-not $checkout) { Get-ChildItem -LiteralPath $folder -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -notin 'target', 'node_modules', 'src', 'crates', 'docs' -and $places -notcontains $_.FullName } })) {
        $dirs += , @($down.FullName, 1); $dirs += , @((Join-Path $down.FullName 'bin'), 1)
    }
    $best = $null
    foreach ($d in $dirs) {
        foreach ($f in @(Get-ChildItem -LiteralPath $d[0] -Filter '*.exe' -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -lt 400MB } | Sort-Object Name)) {
            $says = Get-ProgramSays $f
            if (-not $says) { continue }
            $helper = $f.BaseName -match '(?i)launcher|setup|install|update|uninst'
            $rank = [int]($says -eq 'runtime') * 4 + [int](-not $helper) * 2 + [int]($d[1] -eq 0)
            # (The runtime's own line, in a program not named as a helper, in the folder itself: none goes before it.)
            if ($rank -eq 7) { return $f.FullName }
            if (-not $best -or $rank -gt $best.rank) { $best = @{ rank = $rank; file = $f.FullName } }
        }
    }
    if ($best) { $best.file } else { $null }
}
# What a program says of itself: 'runtime' ("Run an Xbox Series title"), 'command' (--execute and
# <NAME>_DATA_DIR) or ''. Read once per file, its size and its time (Find-Program looks often).
$script:programSays = @{}
function Get-ProgramSays($f) {
    $key = "$($f.FullName)|$($f.Length)|$($f.LastWriteTimeUtc.Ticks)"
    if ($script:programSays.ContainsKey($key)) { return $script:programSays[$key] }
    $says = ''
    try {
        $text = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($f.FullName))
        $says = if ($text.Contains('Run an Xbox Series title')) { 'runtime' } elseif ($text.Contains('--execute') -and $text.Contains('_DATA_DIR')) { 'command' } else { '' }
        $text = $null
    } catch { return '' }
    $script:programSays[$key] = $says
    $says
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
$switchNames = 'VICTORY_D3D12_ADAPTER', 'VICTORY_ADAPTER', 'VICTORY_OUTPUT', 'VICTORY_RENDER_SCALE', 'VICTORY_UPSCALER', 'VICTORY_FRAME_INTERVAL_MS', 'VICTORY_FRAME_INTERVAL_US', 'VICTORY_WINDOW_MAX', 'VICTORY_PANEL', 'VICTORY_AMBIENT', 'VICTORY_AMBIENT_AIR',
    'VICTORY_BVH_BUILDER', 'VICTORY_DLSS', 'VICTORY_FRAMEGEN', 'VICTORY_FRAMEGEN_X', 'VICTORY_FSR_FRAMEGEN', 'VICTORY_PIPELINE_BOOK', 'VICTORY_SKIP_INTRO',
    'VICTORY_FRAME_GENERATOR', 'VICTORY_REFLEX', 'VICTORY_DLSS_PRESET', 'VICTORY_HELPER_PRIORITY', 'VICTORY_TITLE_PRIORITIES'
# Runtimes of larp's family (larp, and Palmline, which is larp renamed, and forks of them): a
# program that reads its folders from <NAME>_DATA_DIR and has switches by that name as larp has
# them (<NAME>_RESOLUTION, <NAME>_UPSCALER, <NAME>_PERF_OVERLAY: Set-Runtime, $script:kin). Such
# a program is given every choice of the window by its own name for it (Convert-Switches): where
# larp has a switch of the same meaning under a name of its own (its docs\environment-variables.md
# and the settings of its F10 menu), <NAME>_ and that name, with the value written as it reads it;
# every other one as <NAME>_ and what follows VICTORY_ in the upstream's name. Palmline is given
# them all (it reads the names it lacks yet from 1.6.0's time on); any other only those whose
# names its program has, and the window says of the others that they are not in it. Not given:
# VICTORY_PIPELINE_BOOK (larp always keeps its list of pipelines), VICTORY_FRAME_INTERVAL_US and
# VICTORY_ADAPTER (said by FRAME_RATE and D3D12_ADAPTER already), VICTORY_FSR_FRAMEGEN (only
# looked for).
$kinAs = [ordered]@{
    VICTORY_OUTPUT = 'RESOLUTION'                 # WxH, the same
    VICTORY_DLSS = 'UPSCALER'                     # dlss (VICTORY_HOST_UPSCALER: dlss, fsr, dittosr, xess, off)
    VICTORY_HOST_UPSCALER = 'UPSCALER'
    VICTORY_DLSS_MODE = 'UPSCALER_SCALE'          # $kinScale
    VICTORY_FRAMEGEN = 'FRAME_GENERATION'         # 2x, 3x, 4x (VICTORY_FRAMEGEN_X)
    VICTORY_FRAME_INTERVAL_MS = 'FRAME_RATE'      # frames a second: 16.667 ms is 60, 8.333 is 120, 0 (no wait) is 0
    VICTORY_PANEL = 'PERF_OVERLAY'                # 1 or 0, the same
    VICTORY_UPSCALER = 'TITLE_UPSCALER'           # 6 or 7, and <NAME>_UPSCALER=off: the title's own
}
$kinScale = @{ dlaa = '1'; ultraquality = '0.77'; quality = '0.667'; balanced = '0.58'; performance = '0.5'; ultraperformance = '0.333' }
# Whether `$word` stands in `$text` as a name of its own: not as the beginning of a longer one
# (PALMLINE_DLSS in PALMLINE_DLSS_PATH), but where the next one begins right behind it, as names
# do in a program ("PALMLINE_UPSCALERPALMLINE_UPSCALER_SCALE").
function Test-Word([string]$text, [string]$word) {
    $at = 0
    while (($at = $text.IndexOf($word, $at, [StringComparison]::Ordinal)) -ge 0) {
        $at += $word.Length
        if ($at -ge $text.Length) { return $true }
        $next = $text[$at]
        # (A small letter begins another text: in a program the texts follow one another without a gap.)
        if (-not ([char]::IsUpper($next) -or [char]::IsDigit($next) -or $next -eq '_')) { return $true }
        if ([char]::IsUpper($next) -and $text.Substring($at, [math]::Min(26, $text.Length - $at)) -cmatch '^[A-Z][A-Z0-9]{1,23}_') { return $true }
    }
    $false
}
# The name a runtime of larp's family reads the switch `$name` by ('' for none of those).
function Get-KinName($name) {
    if (-not $script:kin -or "$name" -notlike 'VICTORY_*') { return '' }
    if ($kinAs.Contains("$name")) { return "$($script:kin)_$($kinAs["$name"])" }
    if ("$name" -in 'VICTORY_PIPELINE_BOOK', 'VICTORY_FRAME_INTERVAL_US', 'VICTORY_FSR_FRAMEGEN', 'VICTORY_FRAMEGEN_X', 'VICTORY_CONFIG', 'VICTORY_GAME_DIR', 'VICTORY_CACHE_DIR', 'VICTORY_DATA_DIR') { return '' }
    if ("$name" -eq 'VICTORY_ADAPTER') { return "$($script:kin)_D3D12_ADAPTER" }
    "$($script:kin)_" + "$name".Substring(8)
}
# Whether the runtime of larp's family reads the switch `$name` (Palmline: every one).
function Test-KinHas($name) {
    $as = Get-KinName $name
    [bool]$as -and ($script:kin -eq 'PALMLINE' -or [bool]$script:kinHas[$as])
}
# Whether "Native 16-bit shaders" is offered: Palmline started by itself, whose program has the
# switch of its shader passes and the pass's own check of the card (PALMLINE_SHADER_OPT and
# PALMLINE_HOST_NATIVE16 in its text). A program from before that pass is given nothing.
function Test-Native16 { [bool]($script:victory -and $script:kin -eq 'PALMLINE' -and $script:starter -eq 'direct' -and $script:kinHas['PALMLINE_SHADER_OPT'] -and $script:kinHas['PALMLINE_HOST_NATIVE16']) }
# The value of PALMLINE_SHADER_OPT with it on: the runtime's default passes (127) and bit 1024;
# with it off the passes without that bit, passed as such (the runtime's own default is 1151).
$native16Value = '1151'; $native16OffValue = '127'
# The names a program reads its folders from, as what stands before _DATA_DIR in it: VICTORY in a
# fork that kept the upstream's names, a name of its own in a project that was renamed (its cache
# folder is then <NAME>_CACHE_DIR). In a program one name follows the other without a gap
# ("VICTORY_CACHE_DIRVICTORY_DATA_DIRVICTORY_GAME_DIR"), so what stands before _DATA_DIR is not
# the name yet. Of its endings (3 to 24 capital letters, digits or underscores, a letter first)
# the one is taken that most often begins a word in the program with an underscore behind it, as
# VICTORY_ does before every switch (of two that do so equally often, the longer); one that never
# does is no name. DATA_DIRS and DATA_DIRECTORY are other words.
function Find-FolderNames([string]$text) {
    $found = @(); $words = @{}; $at = 0
    while (($at = $text.IndexOf('_DATA_DIR', $at, [StringComparison]::Ordinal)) -ge 0) {
        $from = [math]::Max(0, $at - 64)
        $before = [regex]::Match($text.Substring($from, $at - $from), '[A-Z0-9_]+\z').Value
        $after = $text.Substring($at + 9, [math]::Min(6, $text.Length - $at - 9))
        $at += 9
        if ($before -cnotmatch '[A-Z0-9_]{2}[A-Z0-9]$' -or $after -cmatch '^(S([^A-Z0-9_]|$)|ECTOR)') { continue }
        $end = $before.Substring($before.Length - 3)
        if (-not $words.ContainsKey($end)) {
            # (Every word of the program that ends so and has an underscore behind it, with how often it stands there.)
            $words[$end] = @{}; $i = 0
            while (($i = $text.IndexOf("${end}_", $i, [StringComparison]::Ordinal)) -ge 0) {
                $start = [math]::Max(0, $i - 22)
                $word = [regex]::Match($text.Substring($start, $i + 3 - $start), '[^A-Z0-9_]([A-Z][A-Z0-9_]*)\z').Groups[1].Value
                if ($word) { $words[$end][$word] = [int]$words[$end][$word] + 1 }
                $i++
            }
        }
        $name = ''; $most = 0
        for ($n = [math]::Min(24, $before.Length); $n -ge 3; $n--) {
            $times = [int]$words[$end][$before.Substring($before.Length - $n)]
            if ($times -gt $most) { $name = $before.Substring($before.Length - $n); $most = $times }
        }
        if ($name -and $found -notcontains $name) { $found += $name }
    }
    $found
}
# (Kept by the program's file, its size and its time: a program is looked through once.)
$script:folderSeen = @{}
function Get-FolderNames($program, [string]$text) {
    $file = New-Object IO.FileInfo "$program"
    $at = "$($file.Length)|$($file.LastWriteTimeUtc.Ticks)"
    $seen = $script:folderSeen["$program"]
    if (-not $seen -or $seen.at -ne $at) { $seen = @{ at = $at; names = @(Find-FolderNames $text) }; $script:folderSeen["$program"] = $seen }
    $seen.names
}
# Of the names a program reads its folders from (`$names`, with the upstream's VICTORY), those it
# also reads a file of keyboard and mouse bindings from: <NAME>_CONTROLS_FILE stands in it.
# (launcher-forks.ps1, "Keyboard and mouse".)
function Find-ControlsNames([string]$text, $names) {
    @(@('VICTORY') + @($names) | Where-Object { $_ } | Select-Object -Unique | Where-Object { $text.Contains("$($_)_CONTROLS_FILE") })
}
# The names the program of the fork chosen has (Set-Runtime), and what the variables of its cache
# folder were when the launcher first looked at them ($null: not there): a preparation sets them
# in this process, and they are put back afterwards.
$script:folderNames = @(); $script:folderWas = @{}
# Whether `$file` is a program without a console (subsystem 2 in its header: Palmline's). Run by
# PowerShell's & such a program does not pass its code on ($LASTEXITCODE stays 0), so its start
# line starts it in another way (Get-StartCommand); and it may write its lines into a log of its
# own (Read-OwnLog).
function Test-WindowsProgram($file) {
    try {
        $fs = [IO.File]::Open("$file", 'Open', 'Read', 'ReadWrite')
        try {
            $r = New-Object IO.BinaryReader $fs
            if ($fs.Length -lt 64 -or $r.ReadUInt16() -ne 0x5A4D) { return $false }
            $fs.Position = 0x3C; $pe = [long]$r.ReadInt32()
            if ($pe -lt 0 -or $pe + 94 -gt $fs.Length) { return $false }
            $fs.Position = $pe; if ($r.ReadUInt32() -ne 0x4550) { return $false }
            # (Behind the signature the file header, 20 bytes; in the optional header behind it the
            # subsystem stands at 68, in both of its forms.)
            $fs.Position = $pe + 92
            $r.ReadUInt16() -eq 2
        } finally { $fs.Dispose() }
    } catch { $false }
}
# The folder of a package of larp's whose program `$program` is ('' if it is none): its program in
# bin\, and one folder up its start scripts or options.ini.
function Get-PackageRoot($program) {
    $bin = Split-Path "$program"; $up = Split-Path $bin
    if ((Split-Path $bin -Leaf) -ne 'bin' -or -not $up) { return '' }
    if (@('series-x.cmd', 'series-s.cmd', 'configure.cmd', 'options.ini' | Where-Object { Test-Path -LiteralPath (Join-Path $up $_) -PathType Leaf }).Count) { $up } else { '' }
}
# The folder a runtime whose program is `$program` is: a checkout's (the one its target\ is in), a
# package's of larp's (Get-PackageRoot), else the program's own.
function Get-RuntimeRoot($program) {
    if ("$program" -match '^(.+)\\target\\[^\\]+\\[^\\]+\.exe$') { return $matches[1] }
    $package = Get-PackageRoot $program
    if ($package) { $package } else { Split-Path "$program" }
}
# Takes `$folder` for the runtime's and looks up what it has: the program, the translator's
# version (a change of it means everything is translated and made again; without the source the
# program's own date stands for it), the commands of the preparation, and how the title is started.
function Set-Runtime($folder, [switch]$Planned) {
    $script:root = "$folder".Trim().TrimEnd('\')
    $script:victory = Find-Program $script:root
    # (A checkout not built yet, with -Planned: what its source says stands for its program, at the
    # place its build will put it (launcher-detect.ps1). Nothing of it is run; -PrintStart alone asks so.)
    $script:planned = ''; $script:prefix = ''; $script:verbFlags = @(); $src = $null; $script:research = ''; $script:starterSkipped = ''
    $script:startEnv = [ordered]@{}; $script:dllDirs = [ordered]@{}; $script:dllRoot = ''; $script:dllPathName = ''
    # (A research toolkit, a project of C/C++, Python or Rust without a start the launcher knows: its
    # program, built or not, is not taken for a start of the title. Said where the start would be.)
    if ($script:root -and (Get-Command Get-SrcFacts -ErrorAction SilentlyContinue)) {
        $facts = Get-SrcFacts $script:root
        # (Only a checkout: a package or a game folder with scripts beside is none.)
        $checkout = @('.git', 'Cargo.toml', 'CMakeLists.txt' | Where-Object { Test-Path -LiteralPath (Join-Path $script:root $_) }).Count
        if ($facts -and $checkout -and $facts.kind -in 'tool', 'cmake', 'python') { $script:research = $facts.kind }
    }
    if (-not $script:victory -and $Planned -and -not $script:research -and (Get-Command Get-SrcFacts -ErrorAction SilentlyContinue)) {
        $src = Get-SrcFacts $script:root
        if ($src -and $src.kind -eq 'rust' -and @($src.programs).Count) { $script:victory = @($src.programs)[0]; $script:planned = $script:victory } else { $src = $null }
    }
    if (-not $script:planned -and $script:victory -and (Get-Command Get-SrcFacts -ErrorAction SilentlyContinue)) {
        $src = Get-SrcFacts $script:root; if (-not $src -or $src.kind -ne 'rust') { $src = $null }
    }
    $script:version = ''
    $script:can = @{ shaders = $false; warm = $false }
    $script:starter = 'direct'; $script:starterHas = @(); $script:starterNotes = @(); $script:starterFlags = @(); $script:starterChoices = [ordered]@{}; $script:starterBuild = ''; $script:ours = $false
    $script:knows = @{}; $script:kind = 'victory'; $script:procName = 'victory'; $script:keepsBook = $false; $script:folderNames = @(); $script:controlsNames = @()
    $script:verb = ''; $script:verbHas = @{ exe = $false; execute = $false; console = $false; set = $false; consoleX = $false }
    $script:palmline = $false; $script:windowed = $false; $script:kin = ''; $script:kinHas = @{}; $script:kinXess = $false; $script:kinPackage = ''
    $script:forkKey = ''; $script:fork = New-Fork
    if (-not $script:victory) { return }
    $script:windowed = Test-WindowsProgram $script:victory
    # The switches its program has: their names are in it as they are written.
    # (Its own program, and those it starts that lie beside it: a runtime of another name may keep
    # its engine in a program of its own.)
    $script:procName = [IO.Path]::GetFileNameWithoutExtension($script:victory)
    if ($script:procName -ne 'victory') { $script:kind = 'other' }
    $beside = Split-Path $script:victory
    $programs = @($script:victory) + @(if (-not $script:planned) { Get-ChildItem -LiteralPath @($beside, (Join-Path $beside 'native') | Where-Object { Test-Path -LiteralPath $_ }) -Filter '*.exe' -File -ErrorAction SilentlyContinue | Where-Object { $_.FullName -ne $script:victory } | Select-Object -First 6 | ForEach-Object { $_.FullName } })
    # (A program not built yet is looked at in its source: the names stand there in quotes.)
    $srcNames = if ($src -and (Get-Command Get-SrcNames -ErrorAction SilentlyContinue)) { Get-SrcNames $src.dir } else { $null }
    foreach ($program in $programs) {
        try {
            $text = if ($script:planned) { "$($srcNames.text)" } else { [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($program)) }
            foreach ($name in $switchNames) { if ($text.Contains($name)) { $script:knows[$name] = $true } }
            # (And whether it keeps the file a warm-up builds from: Get-PipelineBook.)
            if ($text.Contains('known-pipelines.bin')) { $script:keepsBook = $true }
            # (And the names it reads its folders from: Get-PathSettings sets those too.)
            $named = if ($script:planned) { @($srcNames.count.Keys | Where-Object { $_ -match '^([A-Z][A-Z0-9]{1,23})_DATA_DIR$' } | ForEach-Object { $matches[1] } | Sort-Object) } else { @(Get-FolderNames $program $text) }
            foreach ($name in $named) { if ($script:folderNames -notcontains $name) { $script:folderNames += $name } }
            # (And whether it is of larp's family, by which name; and which of the names such a
            # runtime reads the window's switches by it has: $kinAs.)
            # (Where it has the names of more than one, as Palmline has larp's beside its own, the
            # one its program is named by first.)
            if (-not $script:kin) { foreach ($name in @(@($script:folderNames | Where-Object { $_ -eq $script:procName.ToUpperInvariant() }) + @($script:folderNames | Where-Object { $_ -ne 'VICTORY' -and $_ -ne $script:procName.ToUpperInvariant() }))) { if (-not $script:kin -and @('RESOLUTION', 'UPSCALER', 'PERF_OVERLAY' | Where-Object { Test-Word $text "${name}_$_" }).Count -ge 2) { $script:kin = $name } } }
            if ($script:kin) {
                foreach ($k in @($switchNames) + @('VICTORY_HOST_UPSCALER', 'VICTORY_DLSS_MODE', 'VICTORY_SAFE', 'VICTORY_DLSS_PATH', 'VICTORY_FSR_PATH', 'VICTORY_XESS_PATH', 'VICTORY_SHADER_OPT', 'VICTORY_HOST_NATIVE16', 'VICTORY_RADIO_IN_MENU', 'VICTORY_RADIO_DJ_VOICE')) { $as = Get-KinName $k; if ($as -and -not $script:kinHas[$as] -and (Test-Word $text $as)) { $script:kinHas[$as] = $true } }
                if (-not $script:kinXess -and $text.IndexOf('xess', [StringComparison]::OrdinalIgnoreCase) -ge 0) { $script:kinXess = $true }
            }
            # (A fork of the upstream's kind that renamed its switches, DARNER_OUTPUT for VICTORY_OUTPUT:
            # the prefix more of the window's switches have in it than VICTORY_. Convert-Switches.)
            if (-not $script:kin -and $program -eq $script:victory) {
                $cands = @(@($script:folderNames) + @(if ($srcNames -and $srcNames.prefix) { $srcNames.prefix }) | Where-Object { $_ -and $_ -ne 'VICTORY' } | Select-Object -Unique)
                $most = @($script:knows.Keys).Count
                foreach ($p in $cands) {
                    $hasP = @($switchNames | Where-Object { Test-Word $text "$($p)_$($_.Substring(8))" })
                    if ($hasP.Count -gt $most -and $hasP.Count -ge 3) { $most = $hasP.Count; $script:prefix = $p; $script:knows = @{}; foreach ($n in $hasP) { $script:knows[$n] = $true } }
                }
            }
            # (And whether it reads a file of keyboard and mouse bindings, by which of those names: Get-StartCommand.)
            foreach ($name in @(Find-ControlsNames $text $script:folderNames)) { if ($script:controlsNames -notcontains $name) { $script:controlsNames += $name } }
            $text = $null
        } catch { }
    }
    foreach ($name in $script:folderNames) { if ($name -ne 'VICTORY' -and -not $script:folderWas.ContainsKey("${name}_CACHE_DIR")) { $script:folderWas["${name}_CACHE_DIR"] = [Environment]::GetEnvironmentVariable("${name}_CACHE_DIR") } }
    # (A runtime of larp's family is given the window's choices by its own names: $kinAs,
    # Convert-Switches. Palmline every one; another one those its program has. The upstream's names
    # it has too are not taken for its own.)
    if ($script:kin) {
        $script:palmline = $script:kin -eq 'PALMLINE'
        $script:knows = @{}
        foreach ($name in $switchNames) { if ($name -notin 'VICTORY_ADAPTER', 'VICTORY_FRAMEGEN_X') { $script:knows[$name] = Test-KinHas $name } }
        $script:knows.VICTORY_FRAMEGEN_X = $script:knows.VICTORY_FRAMEGEN
    }
    # (A package of larp's: its program in bin\, its start scripts and options.ini one folder up,
    # where it keeps its saves (data\) and its cache (cache\) as its start scripts give them.)
    $script:kinPackage = ''
    if ($script:kin) { $script:kinPackage = Get-PackageRoot $script:victory }
    # (The folder its scripts and its victory.toml are in: the one the build is under.)
    $script:root = Get-RuntimeRoot $script:victory
    $script:fork = Get-ForkOf $script:root
    $lib = Join-Path $script:root 'crates\victory-shader\src\lib.rs'
    if ((Test-Path -LiteralPath $lib) -and ((Get-Content -LiteralPath $lib -Raw) -match 'TRANSLATOR_VERSION: u32 = (\d+)')) { $script:version = $matches[1] }
    elseif ($script:planned) { $script:version = 'planned' }
    else { $script:version = (Get-Item -LiteralPath $script:victory).LastWriteTimeUtc.ToString('yyyyMMdd-HHmm') }
    # What the program says of itself: the commands of the preparation, and the command that runs
    # a title with what it takes (the title's executable, --execute, --console, options of its own).
    $options = @()
    # (A program not built yet: what its source's command line says (launcher-detect.ps1); nothing is run.)
    if ($script:planned) {
        $script:can.shaders = @($src.verbs) -contains 'shaders'; $script:can.warm = @($src.verbs) -contains 'warm'
        $script:verb = "$($src.verb)"
        if ($script:verb) { $script:verbHas = @{ exe = [bool]$src.has.exe; execute = [bool]$src.has.execute; console = [bool]$src.has.console; set = [bool]$src.has.set; consoleX = [bool]$src.has.consoleX } }
        $options = @($src.flags | Where-Object { $_.long -and $_.long -notin '--help', '--version', '--console', '--execute' } | ForEach-Object { @{ name = $_.long; value = $(if ($_.type -eq 'bool') { '' } else { 'value' }) } })
    }
    else { try {
        $help = (& $script:victory --help 2>$null | Out-String)
        $script:can.shaders = $help -match '(?m)^\s+shaders\s'
        $script:can.warm = $help -match '(?m)^\s+warm\s'
        # (`play` before `run` where a program has both: `play` is the start with the fork's own
        # settings, as a double-click on the program is; `run` is the bare one.)
        foreach ($v in 'play', 'run', 'launch', 'start') { if ($help -match "(?m)^\s+$v\s") { $script:verb = $v; break } }
        if ($script:verb) {
            $said = (& $script:victory $script:verb --help 2>$null | Out-String)
            # (The title's executable: a place it has to be given at, or one it may be: `[EXE]`.)
            $script:verbHas.exe = $said -match '(?m)^\s*Usage:.*(<[A-Za-z_]+>|\[(EXE|GAME|IMAGE|TITLE|TARGET|FILE)\])'
            $script:verbHas.execute = $said -match '--execute\b'; $script:verbHas.console = $said -match '--console\b'
            # (A console it takes by name and has no default for, Series X among them: Palmline's
            # takes the one of its own settings menu then. It is told Series X as well, so that what
            # runs is what the window says.)
            $script:verbHas.consoleX = $said -match '(?m)^\s+--console\b(?![^\r\n]*\[default:)[^\r\n]*series-x'
            # (`--set <NAME=VALUE>`: how a program that drops the switches it inherits is given them, see Get-StartCommand.)
            $script:verbHas.set = $said -match '(?m)^\s+(?:-\w,\s+)?--set[ =]<'
            $options = @([regex]::Matches($said, '(?m)^\s+(?:-\w,\s+)?(--[a-z][a-z0-9-]+)(?:[ =]<([^>]+)>)?') | ForEach-Object { @{ name = $_.Groups[1].Value; value = $_.Groups[2].Value } } | Where-Object { $_.name -notin '--help', '--version', '--console', '--execute' })
        }
    } catch { } }
    # (A built program that names a start of its own is no research toolkit, whatever its source looked like.)
    if ($script:research -and $script:verb -and -not $script:planned) { $script:research = '' }
    # (The flags its start command has, by name: Get-StartCommand gives a `play` its own flags for
    # the output, the upscaler, frame generation and the frame cap where it has them.)
    $script:verbFlags = @($options | ForEach-Object { $_.name })
    if ($script:planned -or -not $script:verbFlags.Count) { $script:verbFlags = @(@($script:verbFlags) + @(if ($src -and $src.verb -eq $script:verb) { $src.flags | ForEach-Object { $_.long } }) | Where-Object { $_ } | Select-Object -Unique) }
    # (A victory.exe that does not say: as upstream's is run.)
    if (-not $script:verb -and $script:kind -eq 'victory') { $script:verb = 'run'; $script:verbHas = @{ exe = $true; execute = $true; console = $true; set = $false } }
    # The fork's own start script: scripts\play-nvidia.ps1 or scripts\play.ps1 (the upstream's), else
    # one of its own named play... or start... in its folder or its scripts\ (also the checkout's,
    # where the runtime's workspace lies further down) that takes the title's executable or its
    # folder by a parameter (-Exe, -Game, -GameDir, -GameDirectory, -Executable ...).
    $script:starterExeParam = 'Exe'; $script:starterExeFolder = $false; $script:starterVia = ''; $script:starterSources = @()
    $exeParams ='Exe', 'Executable', 'TitleExe', 'GameExe', 'GameDir', 'GameDirectory', 'GameFolder', 'GamePath', 'Game'
    $candidates = @('play-nvidia', 'play' | ForEach-Object { Join-Path $script:root "scripts\$_.ps1" })
    $bases = @(@($script:root, $(if ($src) { $src.dir })) | Where-Object { $_ } | Select-Object -Unique)
    foreach ($b in $bases) { foreach ($sub in '', 'scripts') { $d = if ($sub) { Join-Path $b $sub } else { $b }; $candidates += @(Get-ChildItem -LiteralPath $d -Filter '*.ps1' -File -ErrorAction SilentlyContinue | Where-Object { $_.BaseName -match '(?i)^(play|start)([-_]|$)' -and $_.Length -lt 512KB } | Sort-Object Name | ForEach-Object { $_.FullName }) } }
    foreach ($file in @($candidates | Select-Object -Unique)) {
        if (-not (Test-Path -LiteralPath $file)) { continue }
        # (A script that only passes everything on to another one of the fork's is followed to it.)
        $raw = Get-Content -LiteralPath $file -Raw
        $first = $file
        if ($raw -match '(?m)^\s*&\s*"\$PSScriptRoot\\([A-Za-z0-9_.-]+\.ps1)"\s+@args\s*$' -and (Test-Path -LiteralPath (Join-Path (Split-Path $file) $matches[1]))) { $file = Join-Path (Split-Path $file) $matches[1] }
        try {
            $command = Get-Command -Name $file -ErrorAction Stop
            $exeParam = @($exeParams | Where-Object { $command.Parameters.ContainsKey($_) } | Select-Object -First 1)
            if (-not $exeParam.Count) { continue }
            $script:starterExeParam = $exeParam[0]; $script:starterExeFolder = $exeParam[0] -match 'Dir|Folder|^Game$|GamePath'
            if ($first -ne $file) { $script:starterVia = [IO.Path]::GetFileNameWithoutExtension($first) }
            $script:starter = [IO.Path]::GetFileNameWithoutExtension($file); $script:starterFile = $file
            $script:starterHas = @($command.Parameters.Keys)
            # What it has beyond what the window sets: said with the fork, to be typed there.
            foreach ($p in $command.ScriptBlock.Ast.ParamBlock.Parameters) {
                $n = $p.Name.VariablePath.UserPath
                if ($n -eq 'Build' -and $p.DefaultValue) { $script:starterBuild = "$($p.DefaultValue.Extent.Text)".Trim("'", '"') }
                if ($n -eq $script:starterExeParam -or $n -in 'Exe', 'RayTracing', 'SeriesS', 'Console', 'Safe', 'More', 'Dlss', 'FrameGen', 'FrameGenX', 'Log', 'Build') { continue }
                $set = $p.Attributes | Where-Object { $_.TypeName.Name -eq 'ValidateSet' } | Select-Object -First 1
                if (-not $set -and $p.StaticType -eq [switch]) { $script:starterFlags += "-$n"; continue }
                # (A parameter with a set of values is a choice: one click each with the project.)
                if ($set) { $script:starterChoices[$n] = @{ values = @($set.PositionalArguments | ForEach-Object { "$($_.Extent.Text)".Trim("'", '"') }); usual = $(if ($p.DefaultValue) { "$($p.DefaultValue.Extent.Text)".Trim("'", '"') } else { '' }) } }
                $script:starterNotes += $(if ($set) { "-$n <$(@($set.PositionalArguments | ForEach-Object { "$($_.Extent.Text)".Trim("'", '"') }) -join '|')>" } elseif ($p.StaticType -eq [switch]) { "-$n" } else { "-$n <$($p.StaticType.Name.ToLowerInvariant())>" })
            }
            # (The script of the fork this was made in has values of its own for the window, the panel
            # and the substitute light: only what differs is passed to it.)
            $script:ours = ($script:starter -eq 'play-nvidia') -and ($script:starterHas -contains 'Smaller') -and ($script:starterHas -contains 'More')
            $script:starterSources = @(@($first, $file) | Select-Object -Unique)
            break
        } catch { }
    }
    # The program is started itself where it has a start the launcher knows (`play`, `run`, the
    # renamed forks' the same): so every choice of the window reaches it as the launcher gives it, and
    # no script of the fork's changes settings or files on its own. The fork's script only where the
    # program has no such start, or where it was chosen in the fork's details ($fork.ownScript).
    if ($script:starter -ne 'direct' -and $script:verb -and -not $script:fork.ownScript) {
        $script:starterSkipped = $(if ($script:starterVia) { $script:starterVia } else { $script:starter })
        $script:starter = 'direct'; $script:starterFile = ''; $script:starterHas = @(); $script:starterNotes = @(); $script:starterFlags = @(); $script:starterChoices = [ordered]@{}
        $script:starterBuild = ''; $script:ours = $false; $script:starterExeParam = 'Exe'; $script:starterExeFolder = $false; $script:starterVia = ''
    }
    # What the fork's own start script would have given its program besides the window's settings,
    # where that script is not used (launcher-detect.ps1, Get-SrcStartEnv): the folders of the card
    # makers' files it points the program to, and the values it always sets. Below the window's
    # settings and "All options" (Get-StartCommand). And the folders of those files its fetching
    # scripts make in the checkout (Get-SrcDllDirs), by the names its source reads them by.
    if ($script:starter -eq 'direct' -and (Get-Command Get-SrcStartEnv -ErrorAction SilentlyContinue)) {
        $pfx = @(@($script:kin, $script:prefix, $(if ($script:kind -eq 'victory' -or -not ($script:kin -or $script:prefix)) { 'VICTORY' })) | Where-Object { $_ } | Select-Object -Unique)
        $mine = @('HOST_UPSCALER', 'DLSS_MODE', 'SAFE', 'DATA_DIR', 'CACHE_DIR', 'LOG', 'CONFIG', 'GAME_DIR') + @($switchNames | ForEach-Object { $_.Substring(8) })
        $skip = @(foreach ($p in $pfx) { foreach ($m in $mine) { "$($p)_$m" } })
        $others = @($candidates | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique)
        try { $script:startEnv = Get-SrcStartEnv $script:starterSources $pfx $skip $others } catch { $script:startEnv = [ordered]@{} }
        $checkout = if ($src -and $src.dir) { $src.dir } else { $script:root }
        try { $script:dllDirs = Get-SrcDllDirs $checkout } catch { $script:dllDirs = [ordered]@{} }
        $script:dllRoot = $checkout
        $known = if (Get-Command Get-SrcNames -ErrorAction SilentlyContinue) { $n = Get-SrcNames $checkout; if ($n) { @($n.count.Keys) } else { @() } } else { @() }
        # (A switch for the folder of nvngx_dlss.dll alone: there the DLSS DLL the launcher finds on this PC can stand in. launcher-dlss.ps1.)
        $script:dllPathName = "$(@($known | Where-Object { $nm = "$_"; @($pfx | Where-Object { $nm -ceq "$($_)_DLSS_PATH" }).Count }) | Select-Object -First 1)"
        # (Palmline as a package, without its source to read: it reads PALMLINE_DLSS_PATH.)
        if (-not $script:dllPathName -and $script:palmline) { $script:dllPathName = 'PALMLINE_DLSS_PATH' }
        foreach ($kind in @($script:dllDirs.Keys)) {
            $d = $script:dllDirs[$kind]
            $names = @($known | Where-Object { $nm = "$_"; @($pfx | Where-Object { $nm.StartsWith("$($_)_") }).Count -and $nm -cmatch $script:srcDllKinds[$kind].names })
            $d.names = $names
            if ($d.dir) { foreach ($nm in $names) { if (-not $script:startEnv.Contains($nm)) { $script:startEnv[$nm] = $d.dir } } }
            # (Already given by the script's own reading: its folder is there.)
            if (-not $d.dir -and @($names | Where-Object { $script:startEnv.Contains($_) }).Count) { $d.dir = "$($script:startEnv[@($names | Where-Object { $script:startEnv.Contains($_) })[0]])" }
        }
    }
    # (Without a script of the fork's, the options are those of the program's own command.)
    if ($script:starter -eq 'direct') {
        foreach ($o in $options) { if ($o.value) { $script:starterNotes += "$($o.name) <$($o.value.ToLowerInvariant())>" } else { $script:starterFlags += $o.name } }
    }
}
# Whether a runtime is running: the one started here, or a program of the name in use, or a
# victory.exe or palmline.exe (two runtimes of the one title at once take each other's card).
function Test-Running {
    if ($script:session) { return $true }
    # (Not the palmline.exe the PC check asks for its recommended settings: launcher-pc.ps1.)
    $asked = if ($script:rec -and $script:rec.proc) { try { $script:rec.proc.Id } catch { -1 } } else { -1 }
    [bool](Get-Process -Name @(@('victory', 'palmline', 'larp', "$($script:procName)") | Where-Object { $_ } | Select-Object -Unique) -ErrorAction SilentlyContinue | Where-Object { $_.Id -ne $asked })
}
# The folder chosen, else the one this file lies in or under.
# (Only these folders themselves: a fork that happens to lie beside the launcher is not taken.)
$found = @("$($config.runtime)", $PSScriptRoot, (Split-Path $PSScriptRoot)) | Where-Object { $_ -and (Find-Program $_ -Here:($_ -ne "$($config.runtime)")) } | Select-Object -First 1
# (The Palmline Launcher: the palmline.exe in its own folder, else in the one above; no other.)
function Get-EditionRuntime {
    $found = @($PSScriptRoot, (Split-Path $PSScriptRoot)) | Where-Object { $_ -and (Find-Program $_ -Here) } | Select-Object -First 1
    if ($found) { "$found" } else { "$PSScriptRoot" }
}
if ($script:edition) { $found = Get-EditionRuntime }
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
# The keyboard and mouse bindings made on the Forks tab: a file for each fork, in controls\, named
# by the fork's key as its cache folder is (owner-name.txt). A folder of one's own has its whole
# path for a key: that file is named by the fork's name, with a few signs of the key's checksum
# behind it, as its backups are. '' where there is no fork. (launcher-forks.ps1, "Keyboard and
# mouse". A controls.txt beside it, of the one file there was before, is neither read nor touched.)
$script:controlsDir = Join-Path $kept 'controls'
function Get-ControlsFile($key) {
    if (-not "$key" -or -not "$($script:controlsDir)") { return '' }
    $r = $config.forks["$key"]; $name = "$key"
    if ($name.StartsWith('local:') -or ($r -and $r.local)) {
        $sha = [Security.Cryptography.SHA256]::Create()
        try { $mark = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($name)), 0, 4).Replace('-', '').ToLowerInvariant() } finally { $sha.Dispose() }
        $name = "$(if ($r -and "$($r.name)") { $r.name } else { 'fork' })-$mark"
    }
    Join-Path $script:controlsDir ((($name -replace '[^A-Za-z0-9_.-]+', '-').Trim('-')) + '.txt')
}
# What was done, oldest first: when, what kind of thing, and a text by its key with what is put in.
$script:history = New-Object Collections.ArrayList
# Its file is kept as the settings' is: one that cannot be read as a list of such entries is not
# written over by the next entry but moved aside (Move-Aside), and the window says so
# (Show-Broken, and the History tab); it is written whole or not at all (Write-Whole).
$script:historyBrokenAt = ''; $script:historyBrokenSaid = $false; $script:historyFailed = $false
function Read-History {
    $script:history.Clear()
    if (-not (Test-Path -LiteralPath $historyFile)) { return }
    try {
        $text = "$(Get-Content -LiteralPath $historyFile -Raw -ErrorAction Stop)"
        if (-not $text.Trim()) { return }
        $were = ConvertFrom-Json $text
        if ($were -isnot [array]) { throw 'not a list of entries' }
        foreach ($h in @($were)) { if ($h -isnot [Management.Automation.PSCustomObject]) { throw 'not a list of entries' } }
        foreach ($h in @($were)) { if ($h.at -and $h.key) { [void]$script:history.Add(@{ at = "$($h.at)"; kind = "$($h.kind)"; key = "$($h.key)"; values = @($h.values); set = $h.set }) } }
    } catch {
        $script:history.Clear()
        # (A picture or a printed line writes nothing, so it moves nothing either.)
        if ($keep) { $aside = Move-Aside $historyFile; if ($aside) { $script:historyBrokenAt = $aside; $script:historyBrokenSaid = $false } }
    }
}
Read-History
function Save-History {
    if (-not $keep) { return }
    try { Write-Whole $historyFile ((ConvertTo-Json -InputObject @($script:history) -Depth 5) + "`r`n"); $script:historyFailed = $false }
    catch {
        # (Said once, not with every entry.)
        $why = $_.Exception; if ($why.InnerException) { $why = $why.InnerException }
        if (-not $script:historyFailed) { $script:historyFailed = $true; try { Say (T 'historyFailed' @($historyFile, $why.Message)) } catch { } }
    }
}
function Add-History($kind, $key, [object[]]$values = @(), $set = $null) {
    [void]$script:history.Add(@{ at = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss', $inv); kind = $kind; key = $key; values = @($values); set = $set })
    while ($script:history.Count -gt 400) { $script:history.RemoveAt(0) }
    Save-History
    Show-History
}
function Get-PathSettings {
    $paths = [ordered]@{}
    $cache = if ($script:forkKey -and -not $script:fork.local) { Join-Path $state ('cache\' + ($script:forkKey -replace '[^A-Za-z0-9_.-]+', '-')) } else { '' }
    # (Of the save chosen the folder that holds the title's saves: the save's own, or one further
    # down in it where it was unpacked with a level too many. Get-SaveData, launcher-saves.ps1.)
    $data = if ($config.save) { Get-SaveData $config.save } else { '' }
    # (A package of larp's keeps its saves and its cache in data\ and cache\ beside its bin\, as its
    # start scripts give them: so here too, unless the launcher gives its own or Windows has one.)
    if ($script:kinPackage -and $script:kin) {
        if (-not $data -and -not [Environment]::GetEnvironmentVariable("$($script:kin)_DATA_DIR")) { $data = Join-Path $script:kinPackage 'data' }
        if (-not $cache -and -not [Environment]::GetEnvironmentVariable("$($script:kin)_CACHE_DIR")) { $cache = Join-Path $script:kinPackage 'cache' }
    }
    # (By the upstream's names first, then by those the fork's own program has: a project that was
    # renamed reads <NAME>_DATA_DIR and <NAME>_CACHE_DIR, and takes no notice of VICTORY_*. Where
    # no program is there to read yet, the upstream's alone.)
    # (The Palmline Launcher by Palmline's names alone.)
    # (A runtime of larp's family by its own name alone: not a mod menu's RAXU_MENU_DATA_DIR,
    # which Palmline points into its own data folder.)
    $names = if ($script:edition) { @($(if ($script:kin) { $script:kin } else { 'PALMLINE' })) } elseif ($script:kin) { @('VICTORY', $script:kin) } else { @('VICTORY') + @($script:folderNames | Where-Object { $_ -and $_ -ne 'VICTORY' }) }
    foreach ($name in $names) {
        if ($cache) { $paths["${name}_CACHE_DIR"] = $cache }
        if ($data) { $paths["${name}_DATA_DIR"] = $data }
    }
    $paths
}
# The fork's own switches, as typed (NAME=value; ...).
function Get-Switches {
    $more = [ordered]@{}
    # (First the switches set in "All options", by the names the fork reads them by; what is typed has the last word.)
    $set = ConvertTo-Table $script:fork.options
    foreach ($k in @($set.Keys | Sort-Object)) { if ("$k" -match '^env:([A-Za-z_][A-Za-z0-9_]*)$' -and "$($set[$k])".Trim() -ne '') { $more[$matches[1].ToUpperInvariant()] = "$($set[$k])".Trim() } }
    foreach ($item in ("$($script:fork.switches)" -split '[;\r\n]+')) {
        if ($item -match '^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*?)\s*$') { $more[$matches[1].ToUpperInvariant()] = $matches[2] }
    }
    $more
}
$card = ''
# (And each card's maker by its PCI vendor number, by the card's name: 8086 is Intel. Test-IntelCard.)
$script:cardVendors = @{}
try {
    $largest = -1.0
    foreach ($k in Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}' -ErrorAction SilentlyContinue) {
        $p = Get-ItemProperty -LiteralPath $k.PSPath -ErrorAction SilentlyContinue
        if ($p -and $p.DriverDesc -and "$($p.MatchingDeviceId)" -match 'ven_([0-9a-f]{4})') { $script:cardVendors["$($p.DriverDesc)".Trim()] = $matches[1].ToLowerInvariant() }
        if ($p -and $p.DriverDesc -and $null -ne $p.'HardwareInformation.qwMemorySize' -and [double]$p.'HardwareInformation.qwMemorySize' -gt $largest) { $largest = [double]$p.'HardwareInformation.qwMemorySize'; $card = "$($p.DriverDesc)" }
    }
} catch { }
# The strongest card, which a runtime takes with "Automatic" (VIctoryLauncher.Gpu: one with memory
# of its own before the processor's graphics, then the most memory of its own, then Direct3D's
# order; not simply the first Windows lists, which may be the processor's graphics): where it can
# be asked, that one. `$script:gpuCards`: Direct3D's cards in that order (name, maker's number,
# own memory, whether it shares the computer's memory).
$script:gpuCards = @()
try { $script:gpuCards = @([VIctoryLauncher.Gpu]::Cards() | Where-Object { $_.Name }) } catch { }
if ($script:gpuCards.Count) { $card = "$($script:gpuCards[0].Name)" }
# The name of the card the runtime uses: the one chosen ("Card for the runtime"), else the strongest.
function Get-CardInUse { if ("$($config.adapter)".Trim()) { "$($config.adapter)".Trim() } else { "$card" } }
foreach ($g in $script:gpuCards) { if (-not $script:cardVendors["$($g.Name)"] -and $g.Vendor) { $script:cardVendors["$($g.Name)"] = '{0:x4}' -f [int]$g.Vendor } }

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="VIctory" SizeToContent="WidthAndHeight" ResizeMode="CanMinimize" WindowStartupLocation="Manual"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" FontFamily="Segoe UI Variable Text, Segoe UI" Foreground="#f5eef7" UseLayoutRounding="True">
  <Window.Resources>
    <LinearGradientBrush x:Key="Glow" StartPoint="0,0" EndPoint="1,0">
      <GradientStop Color="#fd8ab4" Offset="0"/><GradientStop Color="#ffb38a" Offset="1"/>
    </LinearGradientBrush>
    <SolidColorBrush x:Key="Sel" Color="#613d68"/>
    <Style x:Key="BarThumb" TargetType="Thumb">
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Thumb"><Border CornerRadius="4" Background="#6e4c78" Margin="2"/></ControlTemplate></Setter.Value></Setter>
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
      <Setter Property="CornerRadius" Value="16"/><Setter Property="Background" Value="#f01e1428"/>
      <Setter Property="BorderBrush" Value="#1affffff"/><Setter Property="BorderThickness" Value="1"/><Setter Property="Padding" Value="18,14,18,12"/>
    </Style>
    <Style x:Key="Head" TargetType="TextBlock">
      <Setter Property="FontFamily" Value="Bahnschrift"/><Setter Property="FontStretch" Value="SemiCondensed"/>
      <Setter Property="FontSize" Value="13"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Foreground" Value="#fd8ab4"/><Setter Property="Margin" Value="0,0,0,6"/>
    </Style>
    <Style x:Key="Pill" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#cbbcd0"/><Setter Property="Margin" Value="0,0,8,8"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="b" CornerRadius="10" Background="#281a35" BorderBrush="#3d2c48" BorderThickness="1" Padding="13,8">
          <StackPanel><TextBlock x:Name="t" Text="{TemplateBinding Content}" FontWeight="SemiBold" FontSize="13.5"/>
            <TextBlock Text="{TemplateBinding Tag}" FontSize="11" Opacity="0.75" Margin="0,2,0,0"/></StackPanel>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#fd8ab4"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="{StaticResource Sel}"/>
            <Setter TargetName="b" Property="BorderBrush" Value="#fd8ab4"/><Setter Property="Foreground" Value="#ffffff"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Chip" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#dacfdf"/><Setter Property="Margin" Value="0,0,6,6"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FontSize" Value="12"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="b" CornerRadius="8" Background="#281a35" BorderBrush="#3d2c48" BorderThickness="1" Padding="8,4,8,5">
          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#fd8ab4"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="{StaticResource Sel}"/>
            <Setter TargetName="b" Property="BorderBrush" Value="#fd8ab4"/><Setter Property="Foreground" Value="#ffffff"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.4"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Switch" TargetType="CheckBox">
      <Setter Property="Foreground" Value="#f5eef7"/><Setter Property="Margin" Value="0,0,0,10"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
        <Grid><Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
          <Border x:Name="track" Width="42" Height="22" CornerRadius="11" Background="#2e2038" BorderBrush="#3d2c48" BorderThickness="1" VerticalAlignment="Top" Margin="0,2,12,0">
            <Ellipse x:Name="thumb" Width="14" Height="14" Fill="#9a8aa2" HorizontalAlignment="Left" Margin="3,0,3,0"/></Border>
          <StackPanel Grid.Column="1"><TextBlock Text="{TemplateBinding Content}" FontSize="13.5" FontWeight="SemiBold"/>
            <TextBlock Text="{TemplateBinding Tag}" FontSize="11" Opacity="0.7" TextWrapping="Wrap" Margin="0,2,0,0"/></StackPanel></Grid>
        <ControlTemplate.Triggers>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="track" Property="Background" Value="#fd8ab4"/>
            <Setter TargetName="thumb" Property="HorizontalAlignment" Value="Right"/><Setter TargetName="thumb" Property="Fill" Value="#ffffff"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Tab" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#b9aabf"/><Setter Property="Margin" Value="0,0,0,4"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FontFamily" Value="Bahnschrift"/><Setter Property="FontStretch" Value="SemiCondensed"/><Setter Property="FontSize" Value="15"/><Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Grid>
          <Border x:Name="b" CornerRadius="10" Background="Transparent" Padding="14,0" Height="44">
            <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
              <Path x:Name="i" Width="19" Height="19" Stretch="Uniform" Data="{Binding Tag, RelativeSource={RelativeSource TemplatedParent}}" Stroke="#8f7f96" StrokeThickness="1.7"
                    StrokeLineJoin="Round" StrokeStartLineCap="Round" StrokeEndLineCap="Round" Margin="0,0,14,0" VerticalAlignment="Center"/>
              <ContentPresenter VerticalAlignment="Center"/>
            </StackPanel>
          </Border>
          <Rectangle x:Name="tick" Width="3" Height="20" RadiusX="1.5" RadiusY="1.5" HorizontalAlignment="Left" Fill="#fd8ab4" Visibility="Hidden"/>
        </Grid>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#12ffffff"/><Setter Property="Foreground" Value="#f5eef7"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="#a6613d68"/><Setter Property="Foreground" Value="#ffffff"/>
            <Setter TargetName="tick" Property="Visibility" Value="Visible"/><Setter TargetName="i" Property="Stroke" Value="#fd8ab4"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Quiet" TargetType="Button">
      <Setter Property="Foreground" Value="#f5eef7"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,6,6"/><Setter Property="FontSize" Value="12"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" CornerRadius="9" Background="#281a35" BorderBrush="#3d2c48" BorderThickness="1" Padding="11,7">
          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#fd8ab4"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.45"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Ghost" TargetType="Button">
      <Setter Property="Foreground" Value="#f6eef8"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="6,0,0,0"/><Setter Property="FontSize" Value="11.5"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" CornerRadius="8" Background="#99150d1c" BorderBrush="#55ffffff" BorderThickness="1" Padding="10,5">
          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#fd8ab4"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.45"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Go" TargetType="Button">
      <Setter Property="Foreground" Value="#ffffff"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FontSize" Value="19"/><Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="FontFamily" Value="Bahnschrift"/><Setter Property="FontStretch" Value="SemiCondensed"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" CornerRadius="28" Background="{StaticResource Glow}" Padding="42,14">
          <Border.Effect><DropShadowEffect Color="#fd8ab4" BlurRadius="24" ShadowDepth="0" Opacity="0.45"/></Border.Effect>
          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Opacity" Value="0.9"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.4"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
    <!-- The parts of the first tab, picked as the tabs are, a size smaller (Set-PlayTab). -->
    <Style x:Key="SubTab" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#dacfdf"/><Setter Property="Margin" Value="0,0,6,0"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FontSize" Value="12.5"/><Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="b" CornerRadius="9" Background="#1e1428" BorderBrush="#3d2c48" BorderThickness="1" Padding="15,6,15,7">
          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#fd8ab4"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="#613d68"/>
            <Setter TargetName="b" Property="BorderBrush" Value="#fd8ab4"/><Setter Property="Foreground" Value="#ffffff"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
    <!-- A list to choose from, in the window's own colours (a choice with more values than a row of chips holds). -->
    <Style x:Key="DropItem" TargetType="ComboBoxItem">
      <Setter Property="Foreground" Value="#dacfdf"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBoxItem">
        <Border x:Name="b" CornerRadius="6" Background="Transparent" Padding="10,5,10,6" Margin="0,1">
          <ContentPresenter/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsHighlighted" Value="True"><Setter TargetName="b" Property="Background" Value="#3a2844"/></Trigger>
          <Trigger Property="IsSelected" Value="True"><Setter TargetName="b" Property="Background" Value="{StaticResource Sel}"/><Setter Property="Foreground" Value="#ffffff"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.4"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Drop" TargetType="ComboBox">
      <Setter Property="Foreground" Value="#f5eef7"/><Setter Property="FontSize" Value="12.5"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,0,8"/>
      <Setter Property="MaxDropDownHeight" Value="340"/><Setter Property="ItemContainerStyle" Value="{StaticResource DropItem}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBox">
        <Grid>
          <ToggleButton Focusable="False" ClickMode="Press" IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}">
            <ToggleButton.Template><ControlTemplate TargetType="ToggleButton">
              <Border x:Name="b" CornerRadius="8" Background="#281a35" BorderBrush="#3d2c48" BorderThickness="1">
                <Path HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,12,0" Data="M0,0 L4.5,4.5 L9,0" Stroke="#cbbcd0" StrokeThickness="1.6" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/></Border>
              <ControlTemplate.Triggers>
                <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#fd8ab4"/></Trigger>
                <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#fd8ab4"/></Trigger>
              </ControlTemplate.Triggers></ControlTemplate></ToggleButton.Template>
          </ToggleButton>
          <ContentPresenter IsHitTestVisible="False" Margin="11,6,34,7" VerticalAlignment="Center" HorizontalAlignment="Left"
                            Content="{TemplateBinding SelectionBoxItem}" ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}"/>
          <Popup x:Name="PART_Popup" Placement="Bottom" AllowsTransparency="True" Focusable="False" PopupAnimation="Fade"
                 IsOpen="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}">
            <Border CornerRadius="8" Background="#fa1b1224" BorderBrush="#7a5a84" BorderThickness="1" Padding="3" Margin="0,3,0,0"
                    MinWidth="{Binding ActualWidth, RelativeSource={RelativeSource TemplatedParent}}" MaxHeight="{TemplateBinding MaxDropDownHeight}">
              <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled"><ItemsPresenter/></ScrollViewer>
            </Border>
          </Popup>
        </Grid>
        <ControlTemplate.Triggers><Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.45"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <!-- An entry of the list of saves: its name, and under it its newest slot. -->
    <DataTemplate x:Key="SaveItem">
      <StackPanel Margin="0,1,0,1"><TextBlock Text="{Binding [name]}" FontWeight="SemiBold" FontSize="13"/>
        <TextBlock Text="{Binding [sub]}" FontSize="11.5" Opacity="0.75" Margin="0,1,0,0"/></StackPanel>
    </DataTemplate>
    <!-- The window's own two buttons (it has no frame of Windows'). -->
    <Style x:Key="Frame" TargetType="Button">
      <Setter Property="Width" Value="38"/><Setter Property="Height" Value="28"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Focusable" Value="False"/>
      <Setter Property="Tag" Value="#33ffffff"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" CornerRadius="8" Background="#66150d1c">
          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="{Binding Tag, RelativeSource={RelativeSource TemplatedParent}}"/></Trigger>
        </ControlTemplate.Triggers></ControlTemplate></Setter.Value></Setter>
    </Style>
  </Window.Resources>
  <Grid x:Name="Root" Width="1440" Height="960" Background="#150d1c" ClipToBounds="True">
    <Grid.RowDefinitions><RowDefinition Height="222"/><RowDefinition Height="*"/><RowDefinition Height="96"/></Grid.RowDefinitions>
    <!-- The ground: plum, with a faint light from the top right. -->
    <Rectangle Grid.RowSpan="3" IsHitTestVisible="False">
      <Rectangle.Fill><RadialGradientBrush Center="0.9,0.05" GradientOrigin="0.9,0.05" RadiusX="0.85" RadiusY="0.95">
        <GradientStop Color="#33613d68" Offset="0"/><GradientStop Color="#00150d1c" Offset="1"/></RadialGradientBrush></Rectangle.Fill>
    </Rectangle>
    <!-- (Under the controls once; kept for whoever looks for it.) -->
    <Rectangle x:Name="Dim" Visibility="Collapsed"/>
    <!-- The sidebar's ground. -->
    <Border Grid.RowSpan="3" Width="232" HorizontalAlignment="Left" Background="#100a16" BorderBrush="#14ffffff" BorderThickness="0,0,1,0"/>
    <!-- The hero card: the backdrop (the drawn one, or a picture of the owner's own) with the tab's name over it. -->
    <Grid x:Name="Hero" Margin="256,18,24,10">
      <Viewbox x:Name="SceneBox" Stretch="UniformToFill" VerticalAlignment="Top">
        <Canvas x:Name="Scene" Width="1440" Height="920" ClipToBounds="True"/>
      </Viewbox>
      <Image x:Name="Photo" Stretch="UniformToFill" Visibility="Collapsed"/>
      <Rectangle x:Name="PhotoShade" Visibility="Collapsed">
        <Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
          <GradientStop Color="#b0120a16" Offset="0"/><GradientStop Color="#50120a16" Offset="0.3"/><GradientStop Color="#00120a16" Offset="0.55"/>
        </LinearGradientBrush></Rectangle.Fill>
      </Rectangle>
      <Rectangle IsHitTestVisible="False">
        <Rectangle.Fill><LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
          <GradientStop Color="#e0120a16" Offset="0"/><GradientStop Color="#80120a16" Offset="0.38"/><GradientStop Color="#00120a16" Offset="0.62"/>
        </LinearGradientBrush></Rectangle.Fill>
      </Rectangle>
      <Border CornerRadius="16" BorderBrush="#1fffffff" BorderThickness="1" IsHitTestVisible="False"/>
      <StackPanel VerticalAlignment="Bottom" HorizontalAlignment="Left" Margin="30,0,0,22" IsHitTestVisible="False">
        <TextBlock x:Name="HeroTitle" FontFamily="Bahnschrift" FontStretch="Condensed" FontWeight="Bold" FontSize="48" Foreground="#ffffff">
          <TextBlock.Effect><DropShadowEffect Color="#120a16" BlurRadius="14" ShadowDepth="0" Opacity="0.8"/></TextBlock.Effect></TextBlock>
        <TextBlock x:Name="Sub" FontSize="14" Foreground="#f3dff0" Margin="2,0,0,0">
          <TextBlock.Effect><DropShadowEffect Color="#120a16" BlurRadius="6" ShadowDepth="0" Opacity="0.9"/></TextBlock.Effect></TextBlock>
      </StackPanel>
    </Grid>
    <!-- The sidebar: the name, the tabs, and at its foot the language and the backdrop. -->
    <DockPanel Grid.RowSpan="3" Width="232" HorizontalAlignment="Left">
      <StackPanel DockPanel.Dock="Top" Margin="26,30,16,0">
        <TextBlock x:Name="Brand" Text="VIctory" FontFamily="Bahnschrift" FontStretch="Condensed" FontWeight="Bold" FontSize="40" Foreground="#ffffff" TextWrapping="Wrap" Width="190" HorizontalAlignment="Left" LineStackingStrategy="BlockLineHeight" LineHeight="40">
          <TextBlock.Effect><DropShadowEffect Color="#fd8ab4" BlurRadius="18" ShadowDepth="0" Opacity="0.55"/></TextBlock.Effect></TextBlock>
        <Rectangle Height="3" Width="38" RadiusX="1.5" RadiusY="1.5" Fill="{StaticResource Glow}" HorizontalAlignment="Left" Margin="2,6,0,0"/>
      </StackPanel>
      <StackPanel DockPanel.Dock="Bottom" Margin="16,0,16,20">
        <Button x:Name="SelfUpdate" Style="{StaticResource Ghost}" Visibility="Collapsed" Foreground="#ffd166" FontWeight="Bold" Margin="0,0,0,10"/>
        <Button x:Name="FindOpen" Style="{StaticResource Ghost}" Visibility="Collapsed" Margin="0,0,0,10"/>
        <UniformGrid Columns="2" Margin="0,0,0,6">
          <Button x:Name="LangDe" Style="{StaticResource Ghost}" Content="Deutsch" Margin="0,0,3,0"/>
          <Button x:Name="LangEn" Style="{StaticResource Ghost}" Content="English" Margin="3,0,0,0"/>
        </UniformGrid>
        <Button x:Name="BgPick" Style="{StaticResource Ghost}" Margin="0,0,0,6"/>
        <Button x:Name="BgReset" Style="{StaticResource Ghost}" Margin="0"/>
      </StackPanel>
      <StackPanel Margin="12,40,12,0">
        <RadioButton x:Name="TabGuidePick" GroupName="tab" Style="{StaticResource Tab}" Tag="M5,21 V4 M5,4.5 H17 L14.5,8.5 L17,12.5 H5"/>
        <RadioButton x:Name="TabPlayPick" GroupName="tab" Style="{StaticResource Tab}" Tag="M8,5 L19,12 L8,19 Z" IsChecked="True"/>
        <RadioButton x:Name="TabForksPick" GroupName="tab" Style="{StaticResource Tab}" Tag="M7,3 V21 M7,15 C7,10 17,12.5 17,7 M17,3 V7"/>
        <RadioButton x:Name="TabSavesPick" GroupName="tab" Style="{StaticResource Tab}" Tag="M4,6 H10 L12,8 H20 V19 H4 Z"/>
        <RadioButton x:Name="TabModsPick" GroupName="tab" Style="{StaticResource Tab}" Tag="M12,3 L20,7.5 V16.5 L12,21 L4,16.5 V7.5 Z M4,7.5 L12,12 L20,7.5 M12,12 V21"/>
        <RadioButton x:Name="TabPcPick" GroupName="tab" Style="{StaticResource Tab}" Tag="M3,5 H21 V16 H3 Z M9,20 H15 M12,16 V20"/>
        <RadioButton x:Name="TabHistoryPick" GroupName="tab" Style="{StaticResource Tab}" Tag="M12,3 A9,9 0 1 1 3,12 M3,12 A9,9 0 0 1 12,3 M12,7.5 V12 L15.5,14"/>
      </StackPanel>
    </DockPanel>
    <!-- The window's own two buttons (it has no frame of Windows'), on the hero card. -->
    <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Top" Margin="0,30,38,0">
        <Button x:Name="WinMin" Style="{StaticResource Frame}">
          <Path Data="M0,0 H12" Stroke="#f6eef8" StrokeThickness="1.6" StrokeStartLineCap="Round" StrokeEndLineCap="Round" Margin="0,8,0,0"/></Button>
        <Button x:Name="WinClose" Style="{StaticResource Frame}" Tag="#f0ff3d6a" Margin="4,0,0,0">
          <Path Data="M0,0 L10,10 M10,0 L0,10" Stroke="#f6eef8" StrokeThickness="1.6" StrokeStartLineCap="Round" StrokeEndLineCap="Round"/></Button>
    </StackPanel>
    <!-- The first tab: its parts side by side as tabs of their own (Set-PlayTab), the first about
         playing and each other one a group of settings. (No bar of its own: each part is as high
         as the room it has, and the boxes of lines take what the rest leaves.) -->
    <Grid x:Name="TabPlay" Grid.Row="1" Margin="256,0,24,4">
      <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
      <StackPanel Orientation="Horizontal" Margin="4,0,0,8">
        <RadioButton x:Name="PlayMainPick" GroupName="playTab" Style="{StaticResource SubTab}" Tag="main" IsChecked="True"/>
        <RadioButton x:Name="PlayPicturePick" GroupName="playTab" Style="{StaticResource SubTab}" Tag="picture"/>
        <RadioButton x:Name="PlaySettingsPick" GroupName="playTab" Style="{StaticResource SubTab}" Tag="settings"/>
        <RadioButton x:Name="PlayPrepPick" GroupName="playTab" Style="{StaticResource SubTab}" Tag="prep"/>
        <RadioButton x:Name="PlayControlsPick" GroupName="playTab" Style="{StaticResource SubTab}" Tag="controls"/>
      </StackPanel>
      <!-- Playing: the save and how far it is, the time played and the frame rate in it; and what a
           start does now, with the lines of what happens. -->
      <Grid x:Name="PlayMain" Grid.Row="1">
        <Grid.ColumnDefinitions><ColumnDefinition Width="780*"/><ColumnDefinition Width="16"/><ColumnDefinition Width="596*"/></Grid.ColumnDefinitions>
        <Border Style="{StaticResource Card}" Padding="22,16,22,14">
          <StackPanel>
            <!-- Messages of the project's team about a log report (launcher-reports.ps1, Show-Replies). -->
            <StackPanel x:Name="PlayReplies" Visibility="Collapsed" Margin="0,0,0,10"/>
            <DockPanel Margin="0,0,0,8">
              <Button x:Name="PlaySaveManage" DockPanel.Dock="Right" Style="{StaticResource Quiet}" FontSize="11.5" Margin="8,0,0,0"/>
              <TextBlock x:Name="HSave" Style="{StaticResource Head}" VerticalAlignment="Center" Margin="0"/>
            </DockPanel>
            <ComboBox x:Name="PlaySave" Style="{StaticResource Drop}" ItemTemplate="{StaticResource SaveItem}" Margin="0,0,0,6"/>
            <TextBlock x:Name="SaveNote" FontSize="11" Opacity="0.7" TextWrapping="Wrap" Margin="2,0,0,0"/>
            <!-- (The save's chips of before: the list above is their place now. Kept, not shown.) -->
            <WrapPanel x:Name="Saves" Visibility="Collapsed"/>
            <TextBlock x:Name="HProgress" Style="{StaticResource Head}" Margin="0,24,0,8"/>
            <TextBlock x:Name="PlayProgSay" FontSize="16" FontWeight="SemiBold" TextTrimming="CharacterEllipsis" Margin="0,0,0,8"/>
            <Border Height="18" CornerRadius="9" Background="#1a1121" BorderBrush="#3d2c48" BorderThickness="1" ClipToBounds="True">
              <Grid><Grid.ColumnDefinitions><ColumnDefinition x:Name="PlayProgDone" Width="0*"/><ColumnDefinition x:Name="PlayProgLeft" Width="100*"/></Grid.ColumnDefinitions>
                <Border CornerRadius="8" Background="{StaticResource Glow}"/></Grid>
            </Border>
            <TextBlock x:Name="PlayProgNote" FontSize="11" Opacity="0.7" TextWrapping="Wrap" Margin="2,6,0,0"/>
            <Grid Margin="0,26,0,0">
              <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="14"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
              <Border CornerRadius="12" Background="#cc281a35" BorderBrush="#3d2c48" BorderThickness="1" Padding="18,12,18,14">
                <StackPanel><TextBlock x:Name="HPlayTime" Style="{StaticResource Head}" Margin="0,0,0,2"/>
                  <TextBlock x:Name="PlayTime" FontSize="30" FontWeight="Bold" Foreground="#ffffff"/>
                  <TextBlock x:Name="PlayTimeNote" FontSize="11" Opacity="0.7" TextWrapping="Wrap" Margin="0,2,0,0"/></StackPanel>
              </Border>
              <Border Grid.Column="2" CornerRadius="12" Background="#cc281a35" BorderBrush="#3d2c48" BorderThickness="1" Padding="18,12,18,14">
                <StackPanel><TextBlock x:Name="HPlayFps" Style="{StaticResource Head}" Margin="0,0,0,2"/>
                  <TextBlock x:Name="PlayFps" FontSize="30" FontWeight="Bold" Foreground="#ffffff"/>
                  <TextBlock x:Name="PlayFpsNote" FontSize="11" Opacity="0.7" TextWrapping="Wrap" Margin="0,2,0,0"/></StackPanel>
              </Border>
            </Grid>
            <!-- The fork's last session in one line, and its summary behind the button (launcher-history.ps1, Show-PlayLast). -->
            <Border x:Name="PlayLastBox" CornerRadius="12" Background="#cc281a35" BorderBrush="#3d2c48" BorderThickness="1" Padding="18,12,18,14" Margin="0,14,0,0">
              <DockPanel>
                <Button x:Name="PlayLastOpen" DockPanel.Dock="Right" Style="{StaticResource Quiet}" FontSize="11.5" VerticalAlignment="Center" Margin="12,0,0,0"/>
                <StackPanel><TextBlock x:Name="HPlayLast" Style="{StaticResource Head}" Margin="0,0,0,4"/>
                  <TextBlock x:Name="PlayLast" FontSize="15" FontWeight="SemiBold" Foreground="#ffffff" TextTrimming="CharacterEllipsis"/>
                  <TextBlock x:Name="PlayLastNote" FontSize="11.5" TextWrapping="Wrap" Margin="0,3,0,0"/></StackPanel>
              </DockPanel>
            </Border>
          </StackPanel>
        </Border>
        <Border Grid.Column="2" Style="{StaticResource Card}">
          <Grid>
            <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
            <TextBlock x:Name="HPlayReady" Style="{StaticResource Head}"/>
            <TextBlock x:Name="PlayPrepOpen" HorizontalAlignment="Right" VerticalAlignment="Top" FontSize="11" Foreground="#e2cce8" Cursor="Hand"/>
            <TextBlock x:Name="PlayReady" Grid.Row="1" FontSize="12" TextWrapping="Wrap" Margin="0,0,0,10" Opacity="0.92"/>
            <StackPanel x:Name="Prog3" Grid.Row="2" Margin="0,0,0,8" Visibility="Collapsed">
              <DockPanel Margin="0,0,0,5">
                <TextBlock x:Name="ProgNote3" DockPanel.Dock="Right" FontSize="11.5" Foreground="#ffb27a" Margin="10,0,0,0"/>
                <TextBlock x:Name="ProgText3" FontSize="12" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
              </DockPanel>
              <Border Height="12" CornerRadius="6" Background="#1a1121" BorderBrush="#3d2c48" BorderThickness="1" ClipToBounds="True">
                <Grid x:Name="ProgTrack3" ClipToBounds="True">
                  <Border x:Name="ProgFill3" HorizontalAlignment="Left" Width="0" CornerRadius="5" Background="{StaticResource Glow}">
                    <Border.RenderTransform><TranslateTransform/></Border.RenderTransform>
                  </Border>
                </Grid>
              </Border>
            </StackPanel>
            <TextBlock x:Name="HPlayLines" Grid.Row="3" Style="{StaticResource Head}" Margin="0,4,0,6"/>
            <Border Grid.Row="4" CornerRadius="10" Background="#150d1c" BorderBrush="#2c2034" BorderThickness="1">
              <Canvas x:Name="OutRoom3" MinHeight="40" ClipToBounds="True">
                <TextBox x:Name="Out3" Width="{Binding ActualWidth, ElementName=OutRoom3}" Height="{Binding ActualHeight, ElementName=OutRoom3}"
                         Background="Transparent" Foreground="#bfb2c6" BorderThickness="0" FontFamily="Consolas" FontSize="11.5" IsReadOnly="True"
                         TextWrapping="NoWrap" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Auto" Padding="10">
                  <TextBox.Resources><SolidColorBrush x:Key="{x:Static SystemColors.ControlBrushKey}" Color="Transparent"/></TextBox.Resources>
                </TextBox></Canvas></Border>
          </Grid>
        </Border>
      </Grid>
      <!-- The picture: the profile, the sizes, and how it is drawn. -->
      <Grid x:Name="PlayPicture" Grid.Row="1" Visibility="Collapsed">
        <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="16"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
        <Border Style="{StaticResource Card}">
          <StackPanel>
            <TextBlock x:Name="HProfile" Style="{StaticResource Head}"/>
            <UniformGrid Columns="2" Margin="0,0,-8,10">
              <RadioButton x:Name="P4k" GroupName="p" Style="{StaticResource Pill}"/>
              <RadioButton x:Name="PSmall" GroupName="p" Style="{StaticResource Pill}"/>
              <RadioButton x:Name="PS" GroupName="p" Style="{StaticResource Pill}"/>
              <RadioButton x:Name="PCustom" GroupName="p" Style="{StaticResource Pill}"/>
            </UniformGrid>
            <Button x:Name="PLab" Style="{StaticResource Quiet}" HorizontalAlignment="Left" Margin="0,-4,0,10"/>
            <StackPanel x:Name="RowOutput"/>
            <StackPanel x:Name="RowWindow"/>
          </StackPanel>
        </Border>
        <Border Grid.Column="2" Style="{StaticResource Card}">
          <StackPanel>
            <TextBlock x:Name="HPicture" Style="{StaticResource Head}"/>
            <StackPanel x:Name="RowScale"/>
          </StackPanel>
        </Border>
      </Grid>
      <!-- Settings: in one part, each group under its own heading and a line. On the left the
           performance (the frame rate's cap, the upscalers and generated frames) and the graphics
           card; on the right ray tracing and the light without it, and the session (what is shown
           during it, how it is run, and what the memory guard does). It scrolls only where the
           window is smaller than the launcher's own size. -->
      <ScrollViewer x:Name="PlaySettings" Grid.Row="1" Visibility="Collapsed" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
        <Grid>
          <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="16"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
          <Border Style="{StaticResource Card}">
            <StackPanel>
              <TextBlock x:Name="HPerf" Style="{StaticResource Head}"/>
              <StackPanel x:Name="RowRate"/>
              <StackPanel x:Name="RowDlss"/>
              <StackPanel x:Name="RowFg"/>
              <TextBlock x:Name="NoDlss" FontSize="11" Opacity="0.6" TextWrapping="Wrap" Margin="0,2,0,0"/>
              <Border Height="1" Background="#3d2c48" Margin="0,16,0,16"/>
              <TextBlock x:Name="HCard" Style="{StaticResource Head}"/>
              <TextBlock x:Name="PlayCardSay" FontSize="13.5" FontWeight="SemiBold" Margin="0,0,0,6"/>
              <ComboBox x:Name="PlayCard" Style="{StaticResource Drop}"/>
              <TextBlock x:Name="PlayCardNote" FontSize="11" Opacity="0.7" TextWrapping="Wrap"/>
              <Button x:Name="PlayCardPc" Style="{StaticResource Quiet}" HorizontalAlignment="Left" FontSize="11.5" Margin="0,10,0,0"/>
              <StackPanel x:Name="RowPrio" Margin="0,14,0,0"/>
              <Border Height="1" Background="#3d2c48" Margin="0,16,0,16"/>
              <!-- The game's start: the intro films, and the package's save after the prologue (Show-Startup). -->
              <TextBlock x:Name="HStartup" Style="{StaticResource Head}" Margin="0,0,0,8"/>
              <CheckBox x:Name="SkipIntro" Style="{StaticResource Switch}"/>
              <CheckBox x:Name="SkipPrologue" Style="{StaticResource Switch}"/>
              <CheckBox x:Name="NoNudity" Style="{StaticResource Switch}"/>
              <!-- Whether a start asks where a newer version of the fork is known (launcher-forks.ps1, Show-UpdateAskRow). -->
              <CheckBox x:Name="AskUpdate" Style="{StaticResource Switch}"/>
            </StackPanel>
          </Border>
          <Border Grid.Column="2" Style="{StaticResource Card}">
            <StackPanel>
              <TextBlock x:Name="HLight" Style="{StaticResource Head}"/>
              <CheckBox x:Name="Rt" Style="{StaticResource Switch}"/>
              <CheckBox x:Name="Lit" Style="{StaticResource Switch}" IsEnabled="False" Cursor="Arrow"/>
              <StackPanel x:Name="RowAmbient"/>
              <StackPanel x:Name="RowAir"/>
              <Border Height="1" Background="#3d2c48" Margin="0,16,0,16"/>
              <TextBlock x:Name="HSession" Style="{StaticResource Head}" Margin="0,0,0,8"/>
              <CheckBox x:Name="Panel" Style="{StaticResource Switch}"/>
              <CheckBox x:Name="Log" Style="{StaticResource Switch}"/>
              <CheckBox x:Name="Safe" Style="{StaticResource Switch}"/>
              <!-- Palmline's native 16-bit shader operations: shown only where its program has them (Test-Native16). -->
              <CheckBox x:Name="Native16" Style="{StaticResource Switch}" Visibility="Collapsed"/>
              <!-- What the memory guard does when memory runs out during a session (Step-Guard). -->
              <WrapPanel Margin="0,4,-6,0">
                <TextBlock x:Name="GuardSay" FontSize="12" Opacity="0.7" VerticalAlignment="Center" Margin="0,0,8,6"/>
                <RadioButton x:Name="GuardWarn" GroupName="guard" Style="{StaticResource Chip}" Tag="warn"/>
                <RadioButton x:Name="GuardAsk" GroupName="guard" Style="{StaticResource Chip}" Tag="ask"/>
                <RadioButton x:Name="GuardEnd" GroupName="guard" Style="{StaticResource Chip}" Tag="end"/>
              </WrapPanel>
              <!-- The log reports after each session, by the player's choice (launcher-reports.ps1 fills it). -->
              <StackPanel x:Name="RowLogs" Visibility="Collapsed"/>
              <!-- Performance values shared anonymously, by the player's choice (launcher-perf.ps1 fills it). -->
              <StackPanel x:Name="RowPerf" Visibility="Collapsed"/>
            </StackPanel>
          </Border>
        </Grid>
      </ScrollViewer>
      <!-- Preparation: the game and the fork, the steps that get a fork ready, and their lines. -->
      <Grid x:Name="PlayPrep" Grid.Row="1" Visibility="Collapsed">
        <Grid.ColumnDefinitions><ColumnDefinition Width="660*"/><ColumnDefinition Width="16"/><ColumnDefinition Width="716*"/></Grid.ColumnDefinitions>
        <Border Style="{StaticResource Card}">
          <StackPanel>
            <TextBlock x:Name="HGame" Style="{StaticResource Head}"/>
            <Grid Margin="0,0,0,8"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
              <TextBox x:Name="Exe" Background="#1a1121" Foreground="#f5eef7" BorderBrush="#3d2c48" Padding="8,6" FontSize="12" VerticalContentAlignment="Center"/>
              <Button x:Name="FindGame" Grid.Column="1" Style="{StaticResource Quiet}" Margin="8,0,0,0" Width="44"><TextBlock FontFamily="Segoe MDL2 Assets" Text="&#xE721;" FontSize="13"/></Button>
              <Button x:Name="Browse" Grid.Column="2" Style="{StaticResource Quiet}" Content="…" Margin="6,0,0,0" Width="44"/></Grid>
            <!-- What MicrosoftGame.config beside the executable says of the title, and the time played of it (Show-Game). -->
            <TextBlock x:Name="GameSay" FontSize="11" Opacity="0.75" TextTrimming="CharacterEllipsis" Margin="0,-4,0,8" Visibility="Collapsed"/>
            <TextBlock x:Name="GameWarn" FontSize="11" Foreground="#ffd166" TextWrapping="Wrap" Margin="0,-4,0,8" Visibility="Collapsed"/>
            <TextBlock x:Name="HRuntime" Style="{StaticResource Head}"/>
            <Grid Margin="0,0,0,14"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
              <TextBox x:Name="Runtime" Background="#1a1121" Foreground="#f5eef7" BorderBrush="#3d2c48" Padding="8,6" FontSize="12" VerticalContentAlignment="Center"/>
              <Button x:Name="BrowseRuntime" Grid.Column="1" Style="{StaticResource Quiet}" Content="…" Margin="8,0,0,0" Width="44"/></Grid>
            <!-- The Palmline Launcher's package: its version, and its update when asked (launcher-edition.ps1). -->
            <StackPanel x:Name="PkgBox" Margin="0,-6,0,12" Visibility="Collapsed">
              <TextBlock x:Name="PkgSay" FontSize="12" TextWrapping="Wrap" Opacity="0.92" Margin="0,0,0,6"/>
              <WrapPanel Margin="0,0,-6,0">
                <Button x:Name="PkgCheck" Style="{StaticResource Quiet}"/>
                <Button x:Name="PkgApply" Style="{StaticResource Quiet}" Visibility="Collapsed"/>
                <Button x:Name="PkgBack" Style="{StaticResource Quiet}" Visibility="Collapsed"/>
                <CheckBox x:Name="PkgAtStart" Style="{StaticResource Switch}" VerticalAlignment="Center" Margin="4,0,0,0"/>
              </WrapPanel>
            </StackPanel>
            <Grid>
              <TextBlock x:Name="HPrep" Style="{StaticResource Head}"/>
              <TextBlock x:Name="ReadyMore" HorizontalAlignment="Right" VerticalAlignment="Center" FontSize="11" Foreground="#e2cce8" Cursor="Hand"/>
            </Grid>
            <TextBlock x:Name="Ready" FontSize="12" TextWrapping="Wrap" Margin="0,0,0,10" Opacity="0.92"/>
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
            <!-- What Start does while the preparation is not complete (Start-Play). -->
            <CheckBox x:Name="PrepFirst" Style="{StaticResource Switch}" Margin="0,10,0,0"/>
          </StackPanel>
        </Border>
        <Border Grid.Column="2" Style="{StaticResource Card}">
          <Grid>
            <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
            <TextBlock x:Name="HSteps" Style="{StaticResource Head}"/>
            <!-- How far the step that runs is: what it is and how much of it, and the bar. -->
            <StackPanel x:Name="Prog" Grid.Row="1" Margin="0,2,0,10" Visibility="Collapsed">
              <DockPanel Margin="0,0,0,6">
                <TextBlock x:Name="ProgNote" DockPanel.Dock="Right" FontSize="12" FontWeight="SemiBold" Foreground="#ffb27a" Margin="10,0,0,0" VerticalAlignment="Bottom"/>
                <TextBlock x:Name="ProgText" FontSize="13.5" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
              </DockPanel>
              <Border Height="18" CornerRadius="9" Background="#1a1121" BorderBrush="#3d2c48" BorderThickness="1" ClipToBounds="True">
                <Grid x:Name="ProgTrack" ClipToBounds="True">
                  <Border x:Name="ProgFill" HorizontalAlignment="Left" Width="0" CornerRadius="8" Background="{StaticResource Glow}">
                    <Border.RenderTransform><TranslateTransform/></Border.RenderTransform>
                  </Border>
                </Grid>
              </Border>
            </StackPanel>
            <!-- The lines of the steps. They take the room that is left and never ask for more (a
                 canvas asks for none, the box is as large as the canvas): however many lines there
                 are, only the box scrolls, not the settings around it. -->
            <Border Grid.Row="2" CornerRadius="10" Background="#150d1c" BorderBrush="#2c2034" BorderThickness="1">
              <Canvas x:Name="OutRoom" MinHeight="40" ClipToBounds="True">
                <TextBox x:Name="Out" Width="{Binding ActualWidth, ElementName=OutRoom}" Height="{Binding ActualHeight, ElementName=OutRoom}"
                         Background="Transparent" Foreground="#bfb2c6" BorderThickness="0" FontFamily="Consolas" FontSize="11.5" IsReadOnly="True"
                         TextWrapping="NoWrap" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Auto" Padding="10">
                  <!-- (The corner between its two bars is not Windows' grey.) -->
                  <TextBox.Resources><SolidColorBrush x:Key="{x:Static SystemColors.ControlBrushKey}" Color="Transparent"/></TextBox.Resources>
                </TextBox></Canvas></Border>
          </Grid>
        </Border>
      </Grid>
      <!-- Controls: the keys and pad buttons (launcher-bindings.ps1 fills ControlsHost, when it is there). -->
      <ScrollViewer x:Name="PlayControls" Grid.Row="1" Visibility="Collapsed" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
        <StackPanel x:Name="ControlsHost"/>
      </ScrollViewer>
    </Grid>
    <!-- The saves: the fork's own and those the launcher keeps (launcher-saves.ps1 fills it). -->
    <Grid x:Name="TabSaves" Grid.Row="1" Margin="256,6,24,4" Visibility="Collapsed">
      <Grid.ColumnDefinitions><ColumnDefinition Width="740*" MinWidth="380"/><ColumnDefinition Width="16"/><ColumnDefinition Width="636*" MinWidth="340"/></Grid.ColumnDefinitions>
      <Border Style="{StaticResource Card}">
        <DockPanel>
          <DockPanel DockPanel.Dock="Top">
            <StackPanel DockPanel.Dock="Right" Orientation="Horizontal">
              <Button x:Name="SNew" Style="{StaticResource Quiet}" Margin="6,0,0,6"/>
              <Button x:Name="SImport" Style="{StaticResource Quiet}" Margin="6,0,0,6"/>
              <Button x:Name="SImportDir" Style="{StaticResource Quiet}" Margin="6,0,0,6"/>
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
    <Grid x:Name="TabHistory" Grid.Row="1" Margin="256,6,24,4" Visibility="Collapsed">
      <Border Style="{StaticResource Card}">
        <DockPanel>
          <DockPanel DockPanel.Dock="Top" Margin="0,0,0,6">
            <Button x:Name="HClear" DockPanel.Dock="Right" Style="{StaticResource Quiet}" Margin="6,0,0,0"/>
            <Button x:Name="HPack" DockPanel.Dock="Right" Style="{StaticResource Quiet}" Margin="6,0,0,0"/>
            <TextBlock x:Name="HHistory" Style="{StaticResource Head}" VerticalAlignment="Center"/>
          </DockPanel>
          <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Focusable="False">
            <StackPanel x:Name="HList" Margin="0,0,12,0"/>
          </ScrollViewer>
        </DockPanel>
      </Border>
    </Grid>
    <!-- The mods of a Palmline package and the hotkey slots of its mod menu (launcher-mods.ps1 fills it). -->
    <Grid x:Name="TabMods" Grid.Row="1" Margin="256,6,24,4" Visibility="Collapsed">
      <Border Style="{StaticResource Card}">
        <DockPanel>
          <TextBlock x:Name="HMods" DockPanel.Dock="Top" Style="{StaticResource Head}"/>
          <TextBlock x:Name="ModsPkg" DockPanel.Dock="Top" FontSize="11.5" Opacity="0.65" TextWrapping="Wrap" Margin="0,0,0,8"/>
          <DockPanel DockPanel.Dock="Top" Margin="0,0,0,8">
            <StackPanel DockPanel.Dock="Right" Orientation="Horizontal">
              <Button x:Name="ModsInstallZip" Style="{StaticResource Quiet}" Margin="6,0,0,0"/>
              <Button x:Name="ModsInstallDir" Style="{StaticResource Quiet}" Margin="6,0,0,0"/>
              <Button x:Name="ModsRefresh" Style="{StaticResource Quiet}" Margin="6,0,0,0"/>
              <Button x:Name="ModsOpen" Style="{StaticResource Quiet}" Margin="6,0,0,0"/>
              <Button x:Name="ModsSdk" Style="{StaticResource Quiet}" Margin="6,0,0,0"/>
            </StackPanel>
            <StackPanel Orientation="Horizontal">
              <RadioButton x:Name="ModsListPick" GroupName="modsTab" Style="{StaticResource SubTab}" IsChecked="True"/>
              <RadioButton x:Name="ModsKeysPick" GroupName="modsTab" Style="{StaticResource SubTab}"/>
            </StackPanel>
          </DockPanel>
          <CheckBox x:Name="ModsOnce" DockPanel.Dock="Top" Style="{StaticResource Switch}" Margin="0,0,0,8"/>
          <TextBlock x:Name="ModsSay" DockPanel.Dock="Bottom" FontSize="12" TextWrapping="Wrap" Margin="0,8,0,0" Visibility="Collapsed"/>
          <Grid>
            <ScrollViewer x:Name="ModsListHost" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Focusable="False">
              <StackPanel x:Name="ModsList" Margin="0,0,12,0"/>
            </ScrollViewer>
            <ScrollViewer x:Name="ModsKeysHost" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Focusable="False" Visibility="Collapsed">
              <StackPanel x:Name="ModsKeys" Margin="0,0,12,0"/>
            </ScrollViewer>
          </Grid>
        </DockPanel>
      </Border>
    </Grid>
    <!-- For someone new: the steps to the running game, in order (launcher-guide.ps1 fills it). -->
    <Grid x:Name="TabGuide" Grid.Row="1" Margin="256,6,24,4" Visibility="Collapsed">
      <Border Style="{StaticResource Card}" HorizontalAlignment="Left" MaxWidth="1000" Padding="28,20,28,18">
        <DockPanel>
          <TextBlock x:Name="HGuide" DockPanel.Dock="Top" Style="{StaticResource Head}"/>
          <TextBlock x:Name="GuideIntro" DockPanel.Dock="Top" FontSize="13" TextWrapping="Wrap" Opacity="0.9" Margin="0,0,0,16"/>
          <TextBlock x:Name="GuideNote" DockPanel.Dock="Bottom" FontSize="11" Opacity="0.6" TextWrapping="Wrap" Margin="0,10,0,0"/>
          <StackPanel x:Name="GuideSteps"/>
        </DockPanel>
      </Border>
    </Grid>
    <!-- The third tab: what this computer has and what it is likely to manage (launcher-pc.ps1 fills it). -->
    <Grid x:Name="TabPc" Grid.Row="1" Margin="256,6,24,4" Visibility="Collapsed">
      <Grid.ColumnDefinitions><ColumnDefinition Width="640*" MinWidth="360"/><ColumnDefinition Width="16"/><ColumnDefinition Width="736*" MinWidth="380"/></Grid.ColumnDefinitions>
      <Border Style="{StaticResource Card}">
        <DockPanel>
          <TextBlock x:Name="HPc" DockPanel.Dock="Top" Style="{StaticResource Head}"/>
          <StackPanel DockPanel.Dock="Bottom" Orientation="Horizontal" Margin="0,8,0,0">
            <Button x:Name="PcAgain" Style="{StaticResource Quiet}" Margin="0"/>
            <TextBlock x:Name="PcWhen" VerticalAlignment="Center" Margin="12,0,0,0" FontSize="11" Opacity="0.55"/>
          </StackPanel>
          <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Focusable="False">
            <StackPanel x:Name="PcFacts"/>
          </ScrollViewer>
        </DockPanel>
      </Border>
      <Border Grid.Column="2" Style="{StaticResource Card}">
        <DockPanel>
          <TextBlock x:Name="HAdvice" DockPanel.Dock="Top" Style="{StaticResource Head}"/>
          <TextBlock x:Name="PcBasis" DockPanel.Dock="Bottom" FontSize="11" Opacity="0.6" TextWrapping="Wrap" Margin="0,10,0,0"/>
          <Button x:Name="PcApply" DockPanel.Dock="Bottom" Style="{StaticResource Go}" HorizontalAlignment="Left" FontSize="14" Margin="0,12,0,0"/>
          <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" Focusable="False">
            <StackPanel x:Name="PcAdvice"/>
          </ScrollViewer>
        </DockPanel>
      </Border>
    </Grid>
    <!-- The second tab: the forks (launcher-forks.ps1 fills it). -->
    <Grid x:Name="TabForks" Grid.Row="1" Margin="256,6,24,4" Visibility="Collapsed">
      <Grid.ColumnDefinitions><ColumnDefinition Width="800*" MinWidth="400"/><ColumnDefinition Width="16"/><ColumnDefinition Width="576*" MinWidth="320"/></Grid.ColumnDefinitions>
      <Border Style="{StaticResource Card}">
        <Grid>
          <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
          <DockPanel>
            <StackPanel DockPanel.Dock="Right" Orientation="Horizontal">
              <Button x:Name="FLab" Style="{StaticResource Quiet}" Margin="6,0,0,6"/>
              <Button x:Name="FReload" Style="{StaticResource Quiet}" Margin="6,0,0,6"/>
              <Button x:Name="FCheck" Style="{StaticResource Quiet}" Margin="6,0,0,6"/>
            </StackPanel>
            <TextBlock x:Name="HForks" Style="{StaticResource Head}" VerticalAlignment="Center"/>
          </DockPanel>
          <Grid Grid.Row="1" Margin="0,0,0,10"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBox x:Name="FLink" Background="#1a1121" Foreground="#f5eef7" BorderBrush="#3d2c48" Padding="8,6" FontSize="12" VerticalContentAlignment="Center"/>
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
            <TextBox x:Name="FDir" Background="#1a1121" Foreground="#f5eef7" BorderBrush="#3d2c48" Padding="8,6" FontSize="12" VerticalContentAlignment="Center"/>
          </DockPanel>
          <!-- Whether the launcher looks for its own update when the window opens (launcher-update.ps1). -->
          <DockPanel Grid.Row="7" Margin="0,10,0,0">
            <TextBlock x:Name="HUpdates" Style="{StaticResource Head}" VerticalAlignment="Top" Margin="0,5,12,0" MinWidth="150"/>
            <CheckBox x:Name="UpdateCheck" Style="{StaticResource Switch}" Margin="0"/>
          </DockPanel>
          <!-- PlayStation pads shown as Xbox pads by an add-on that is fetched on request and laid
               beside a fork's program (launcher-update.ps1). (Here, where the forks are: the Play
               tab has no room to spare.) -->
          <DockPanel Grid.Row="8" Margin="0,6,0,0">
            <TextBlock x:Name="HPad" Style="{StaticResource Head}" VerticalAlignment="Top" Margin="0,5,12,0" MinWidth="150"/>
            <Button x:Name="PadRemove" DockPanel.Dock="Right" Style="{StaticResource Quiet}" VerticalAlignment="Top" FontSize="11.5" Margin="8,0,0,0" Visibility="Collapsed"/>
            <CheckBox x:Name="Pad" Style="{StaticResource Switch}" Margin="0"/>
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
              <Border Height="10" CornerRadius="5" Background="#1a1121" BorderBrush="#3d2c48" BorderThickness="1" ClipToBounds="True">
                <Grid x:Name="ProgTrack2" ClipToBounds="True">
                  <Border x:Name="ProgFill2" HorizontalAlignment="Left" Width="0" CornerRadius="4" Background="{StaticResource Glow}">
                    <Border.RenderTransform><TranslateTransform/></Border.RenderTransform>
                  </Border>
                </Grid>
              </Border>
            </StackPanel>
            <DockPanel>
              <Button x:Name="Stop2" DockPanel.Dock="Right" Style="{StaticResource Quiet}" VerticalAlignment="Top" Margin="8,0,0,0" IsEnabled="False"/>
              <Border CornerRadius="10" Background="#150d1c" BorderBrush="#2c2034" BorderThickness="1" Height="112">
                <TextBox x:Name="Out2" Background="Transparent" Foreground="#bfb2c6" BorderThickness="0" FontFamily="Consolas" FontSize="11.5" IsReadOnly="True"
                         TextWrapping="NoWrap" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Auto" Padding="10">
                  <TextBox.Resources><SolidColorBrush x:Key="{x:Static SystemColors.ControlBrushKey}" Color="Transparent"/></TextBox.Resources>
                </TextBox></Border>
            </DockPanel>
          </StackPanel>
        </Border>
      </Grid>
    </Grid>
    <Grid Grid.Row="2" Margin="256,6,28,14">
      <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
      <StackPanel VerticalAlignment="Center" Margin="0,0,24,0">
        <TextBlock x:Name="Summary" FontSize="13.5" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"/>
        <TextBlock x:Name="Cmd" FontFamily="Consolas" FontSize="11" Foreground="#cbbcd0" TextWrapping="Wrap" MaxHeight="28" TextTrimming="CharacterEllipsis" Margin="0,3,0,3"/>
        <!-- (At its end, while a session runs: the two readings of the memory guard.) -->
        <DockPanel>
          <TextBlock x:Name="FootMemory" DockPanel.Dock="Right" FontSize="11" Opacity="0.75" Foreground="#ffb27a" Margin="16,0,0,0"/>
          <TextBlock x:Name="Foot" FontSize="11" Opacity="0.6" TextTrimming="CharacterEllipsis"/>
        </DockPanel>
      </StackPanel>
      <StackPanel Grid.Column="1" VerticalAlignment="Center">
        <Button x:Name="Start" Style="{StaticResource Go}"/>
        <StackPanel Orientation="Horizontal" HorizontalAlignment="Center" Margin="0,4,0,0">
          <TextBlock x:Name="Running" FontSize="11" Opacity="0.75" VerticalAlignment="Center" Visibility="Collapsed"/>
          <TextBlock x:Name="EndRuntime" FontSize="11" Foreground="#fd8ab4" Cursor="Hand" TextDecorations="Underline" VerticalAlignment="Center" Margin="8,0,0,0" Visibility="Collapsed"/>
        </StackPanel>
      </StackPanel>
    </Grid>
    <!-- Over everything while a question is asked (Show-Ask). -->
    <Rectangle x:Name="Shade" Grid.RowSpan="3" Fill="#b80c0710" Visibility="Collapsed"/>
    <!-- The window's edge. -->
    <Border Grid.RowSpan="3" CornerRadius="16" BorderBrush="#2affffff" BorderThickness="1" IsHitTestVisible="False"/>
  </Grid>
</Window>
'@
$window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$ui = @{}
foreach ($n in 'TabModsPick', 'TabMods', 'HMods', 'ModsPkg', 'ModsListPick', 'ModsKeysPick', 'ModsInstallZip', 'ModsInstallDir', 'ModsRefresh', 'ModsOpen', 'ModsSdk', 'ModsSay', 'ModsListHost', 'ModsKeysHost', 'ModsList', 'ModsKeys', 'ModsOnce') { $ui[$n] = $window.FindName($n) }
foreach ($n in 'TabSavesPick', 'TabSaves', 'HSaves', 'SNew', 'SImport', 'SImportDir', 'SFolder','SavesSay', 'SList', 'SDetail', 'TabHistoryPick', 'TabHistory', 'HHistory', 'HClear', 'HPack', 'HList', 'Shade', 'GuardSay', 'GuardWarn', 'GuardAsk', 'GuardEnd', 'FootMemory', 'TabGuidePick', 'TabGuide', 'HGuide', 'GuideIntro', 'GuideNote', 'GuideSteps', 'TabPcPick', 'TabPc', 'HPc', 'PcAgain', 'PcFacts', 'HAdvice', 'PcBasis', 'PcApply', 'PcAdvice', 'RowDlss', 'RowFg', 'RowPrio','TabPlayPick', 'TabForksPick', 'TabPlay', 'TabForks', 'HSave', 'Saves', 'SaveNote', 'FLab', 'PLab', 'FReload', 'FCheck', 'HForks', 'FLink', 'FLinkHint', 'FAdd', 'FAddFolder', 'FHead', 'FScroll', 'FList', 'FSource',
    'HTools', 'FTools', 'FToolsText', 'HInstall', 'FDirPick', 'FDir', 'HUpdates', 'UpdateCheck', 'FDetail', 'Prog2', 'ProgNote2', 'ProgText2', 'ProgTrack2', 'ProgFill2', 'Stop2', 'Out2',
    'HRuntime', 'Runtime', 'BrowseRuntime', 'Verify', 'Accept', 'WinMin', 'WinClose', 'Prog', 'ProgNote', 'ProgText', 'ProgTrack', 'ProgFill', 'LangDe', 'LangEn', 'HGame', 'HProfile', 'HPrep', 'HPicture', 'HLight', 'HSession', 'NoDlss', 'Root', 'SceneBox', 'Scene', 'Photo', 'PhotoShade', 'Sub', 'BgPick', 'BgReset', 'FindOpen', 'Exe', 'Browse', 'FindGame', 'P4k', 'PSmall', 'PS', 'PCustom', 'Ready', 'All', 'Shaders', 'Warm', 'Clear', 'Stop', 'Out',
    'RowOutput', 'RowScale', 'RowRate', 'RowWindow', 'Rt', 'Lit', 'RowAmbient', 'RowAir', 'Panel', 'Log', 'Safe', 'Summary', 'Cmd', 'Foot', 'Start', 'Running', 'GameSay', 'GameWarn') { $ui[$n] = $window.FindName($n) }
# (The parts of the first tab, and what its part "Play" and the third box of lines have.)
foreach ($n in 'PlayMainPick', 'PlayPicturePick', 'PlaySettingsPick', 'PlayPrepPick', 'PlayControlsPick', 'PlayMain', 'PlayPicture', 'PlaySettings', 'PlayPrep', 'PlayControls', 'ControlsHost',
    'PlaySaveManage', 'PlaySave', 'HProgress', 'PlayProgSay', 'PlayProgDone', 'PlayProgLeft', 'PlayProgNote', 'HPlayTime', 'PlayTime', 'PlayTimeNote', 'HPlayFps', 'PlayFps', 'PlayFpsNote',
    'PlayLastBox', 'HPlayLast', 'PlayLast', 'PlayLastNote', 'PlayLastOpen',
    'HPlayReady', 'PlayPrepOpen', 'PlayReady', 'Prog3', 'ProgNote3', 'ProgText3', 'ProgTrack3', 'ProgFill3', 'HPlayLines', 'Out3', 'HPerf', 'HCard', 'PlayCardSay', 'PlayCard', 'PlayCardNote', 'PlayCardPc',
    'HSteps', 'PrepFirst', 'HStartup', 'SkipIntro', 'SkipPrologue', 'NoNudity', 'Native16') { $ui[$n] = $window.FindName($n) }
# (The Palmline Launcher: its own name, no Forks tab, and the runtime is the package's: shown, not chosen.)
if ($script:edition) {
    $window.Title = $script:appName
    $ui.Brand = $window.FindName('Brand'); $ui.Brand.Text = $script:appName; $ui.Brand.FontSize = 40
    $ui.TabForksPick.Visibility = 'Collapsed'
    $ui.BrowseRuntime.Visibility = 'Collapsed'; $ui.Runtime.IsReadOnly = $true; $ui.Runtime.Opacity = 0.8
}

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
# The hero card's round corners, and its title: the name of the tab shown.
$ui.Hero = $window.FindName('Hero'); $ui.HeroTitle = $window.FindName('HeroTitle')
$ui.Hero.Clip = New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect 0, 0, ($ui.Root.Width - 256 - 24), (222 - 18 - 10)), 16, 16
function Update-HeroTitle {
    foreach ($n in 'TabGuidePick', 'TabPlayPick', 'TabForksPick', 'TabSavesPick', 'TabModsPick', 'TabPcPick', 'TabHistoryPick') {
        $b = $window.FindName($n)
        if ($b -and $b.IsChecked -and $b.Visibility -eq 'Visible') { $ui.HeroTitle.Text = "$($b.Content)".ToUpper(); return }
    }
}
foreach ($n in 'TabGuidePick', 'TabPlayPick', 'TabForksPick', 'TabSavesPick', 'TabModsPick', 'TabPcPick', 'TabHistoryPick') {
    $b = $window.FindName($n); if ($b) { $b.Add_Checked({ Update-HeroTitle }) }
}
$window.Add_Loaded({ Update-HeroTitle })
$ui.Root.Add_MouseLeftButtonDown({ param($from, $e) if ($e.GetPosition($ui.Root).Y -lt 222) { try { $window.DragMove() } catch { } } })
# (An error in what the window calls, a click or the timer, is written to its lines: run by the
# program and not by PowerShell's own window, it would end the program otherwise.)
$window.Dispatcher.add_UnhandledException({ param($from, $e) $e.Handled = $true; try { Say "! $($e.Exception.Message)" } catch { } })
$ui.WinMin.Add_Click({ $window.WindowState = 'Minimized' })
# (Back in the window, from a script of a fork's that ran in its own for instance: what the Forks
# tab says of the projects is looked up anew.)
$window.Add_Activated({
    if ($script:tab -eq 'forks' -and -not $ui.Stop.IsEnabled -and -not $ui.FDetail.IsKeyboardFocusWithin) { Show-Forks; Show-Fork }
    # (And the saves: a folder put under saves\ by hand meanwhile, or one removed, is seen now.)
    $null = Update-Saves
    # (And what Windows Firewall says of the fork's program, where that is old: it may have been changed outside.)
    if ($script:victory) { $null = Get-Net $script:victory }
    # (And how far the save is: a game played meanwhile may have saved. Not while its list is open.)
    if ($script:tab -eq 'play' -and $script:playTab -eq 'main' -and -not $ui.PlaySave.IsDropDownOpen) { Show-PlayMain }
})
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
    $file = $ownPictures | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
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
    # (It takes away the own picture alone, so it is there only while one is set: a greyed button
    # read as resetting the launcher or the game.)
    $ui.BgReset.Visibility = $(if ($file) { 'Visible' } else { 'Collapsed' })
    $ui.BgPick.Margin = New-Object Windows.Thickness 0, 0, 0, $(if ($file) { 6 } else { 0 })
}
# The owner's own picture: copied beside launcher.json (never into the repository).
function Set-OwnBackdrop($from) {
    try {
        $stream = [IO.File]::OpenRead($from)
        try { $frame = [Windows.Media.Imaging.BitmapDecoder]::Create($stream, [Windows.Media.Imaging.BitmapCreateOptions]::None, [Windows.Media.Imaging.BitmapCacheOption]::OnLoad).Frames[0] } finally { $stream.Close() }
        Remove-Item -LiteralPath $ownPictures -Force -ErrorAction SilentlyContinue
        $kind = [IO.Path]::GetExtension($from).ToLowerInvariant()
        if ($kind -in '.jpg', '.jpeg') { Copy-Item -LiteralPath $from -Destination $ownPictures[0] -Force }
        elseif ($kind -eq '.png') { Copy-Item -LiteralPath $from -Destination $ownPictures[1] -Force }
        else {
            $png = New-Object Windows.Media.Imaging.PngBitmapEncoder; $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($frame))
            $to = [IO.File]::Create($ownPictures[1]); try { $png.Save($to) } finally { $to.Close() }
        }
    } catch { Say (T 'notTaken' $from, $_.Exception.Message) }
    Show-Backdrop
}
function Clear-OwnBackdrop { Remove-Item -LiteralPath $ownPictures -Force -ErrorAction SilentlyContinue; Show-Backdrop }

# ---- The choices of PICTURE and LIGHT: a title, what it really does, one chip a value. ----
# The chips that say a word and not their value: the key of the word.
$chipText = @{ 'output|' = 'console'; 'renderScale|' = 'gameScale'; 'scaler|game' = 'scalerGame'; 'scaler|fidelity' = 'scalerFidelity'
    'frameInterval|' = 'pace30'; 'frameInterval|16.667' = 'upTo60'; 'frameInterval|8.333' = 'upTo120'; 'frameInterval|0' = 'uncapped'; 'hostUpscaler|' = 'off'; 'dlss|ultraquality' = 'dlssUltraQuality'; 'dlss|ultraperformance' = 'dlssUltraPerformance'; 'windowMax|screen' = 'screenSize'; 'ambient|0' = 'off'; 'ambientAir|0' = 'off'
    'dlss|' = 'off'; 'dlss|dlaa' = 'dlssDlaa'; 'dlss|quality' = 'dlssQuality'; 'dlss|balanced' = 'dlssBalanced'; 'dlss|performance' = 'dlssPerformance'; 'frameGen|' = 'off'
    'frameGenerator|' = 'modeDefault'; 'reflex|' = 'modeDefault'; 'reflex|off' = 'off'; 'reflex|on' = 'reflexOn'; 'reflex|boost' = 'reflexBoost'; 'dlssPreset|' = 'modeDefault'
    'threadPriority|' = 'prioAuto'; 'threadPriority|on' = 'prioOn'; 'threadPriority|off' = 'off' }
$rows = @{}
$chipStyle = $window.FindResource('Chip')
function Get-ChipLabel($key, $value) {
    $word = $chipText["$key|$value"]
    if ($word) { T $word @($screen.Replace('x', '×')) } else { Get-Label $key "$value" }
}
function Add-Chip($row, $value) {
    $c = New-Object Windows.Controls.RadioButton
    $c.Style = $chipStyle; $c.GroupName = "choice-$($row.key)"; $c.Content = Get-ChipLabel $row.key $value; $c.Tag = "$value"
    # (A chip of NVIDIA's DLSS that only lacks its file (Show-UpscaleOffer marks it) offers the file:
    # the download's own question, which names the source, or, where it lies fetched, takes it.)
    $c.Add_Click({ Update-Form; if ("$($this.Uid)" -eq 'needsDll' -and (Get-Command Request-DllGet -ErrorAction SilentlyContinue)) { Request-DllGet } })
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
        { $_ -in 'hostUpscaler', 'scaler' } { $(@{ dlss = 'DLSS'; fsr = 'FSR'; dittosr = 'DittoSR'; xess = 'XeSS' }["$value"]) }
        'frameGenerator' { $n = @{ dlss = 'DLSS'; fsr = 'FSR'; mvfg = 'MVFG'; ditto = 'DittoSR'; xess = 'XeSS' }["$value"]; if ($n) { $n } else { "$value" } }
        'dlssPreset' { "$value" }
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
Add-Choice 'RowRate' 'frameInterval' @('', '16.667', '8.333', '0')
Add-Choice 'RowWindow' 'windowMax' @('screen', '3840x2160', '2560x1440', '1920x1080', '1280x720')
Add-Choice 'RowAmbient' 'ambient' @('0.2', '0.4', '0.6', '0.8', '1')
Add-Choice 'RowAir' 'ambientAir' @('0', '1', '1.5', '2', '3')
# (The upscaler: one list of the game's own two and the runtime's. What it holds is kept as the two
# settings before it, `upscaler` and `hostUpscaler`: Get-ScalerEntry, Read-Form.)
Add-Choice 'RowDlss' 'scaler' @('game', 'fidelity', 'dlss', 'fsr', 'xess', 'dittosr')
Add-Choice 'RowDlss' 'dlss' @('', 'dlaa', 'ultraquality', 'quality', 'balanced', 'performance', 'ultraperformance')
Add-Choice 'RowDlss' 'dlssPreset' @('', 'J', 'K', 'L', 'M')
Add-Choice 'RowFg' 'frameGen' @('', '2', '3', '4')
Add-Choice 'RowFg' 'frameGenerator' @('', 'dlss', 'fsr', 'mvfg', 'ditto', 'xess')
Add-Choice 'RowFg' 'reflex' @('', 'off', 'on', 'boost')
Add-Choice 'RowPrio' 'threadPriority' @('', 'on', 'off')
# A row of chips with more values than a line of the card holds, shown as a list in the window's
# own look (the style Drop) in the row's place. The chips stay where they are, unseen, and are
# what is chosen: whatever sets, reads or hides a chip (Set-Choice, Get-Choice, Show-Rows, a click
# by -Poke) does so as before, and the list follows them. The list is seen where the row is and as
# far as it can be chosen (bound to the row's own Visibility and IsEnabled); a value chosen in it
# checks its chip and is a click on that chip. Its entries are the chips that are shown, by their
# own words (bound to them: another language changes them too).
$script:dropSync = $false
function Update-ChipDrop($box) {
    $wrap = $box.Tag
    $script:dropSync = $true
    try {
        $box.Items.Clear()
        foreach ($c in @($wrap.Children | Where-Object { $_ -is [Windows.Controls.Primitives.ToggleButton] })) {
            $item = New-Object Windows.Controls.ComboBoxItem
            $item.Tag = $c; $item.ToolTip = $c.ToolTip
            foreach ($pair in @([Windows.Controls.ContentControl]::ContentProperty, 'Content'), @([Windows.UIElement]::VisibilityProperty, 'Visibility')) {
                $bind = New-Object Windows.Data.Binding $pair[1]; $bind.Source = $c; [void]$item.SetBinding($pair[0], $bind)
            }
            [void]$box.Items.Add($item)
            if ($c.IsChecked) { $box.SelectedItem = $item }
        }
    } finally { $script:dropSync = $false }
}
function Add-ChipDrop($wrap) {
    $box = New-Object Windows.Controls.ComboBox
    $box.Style = $window.FindResource('Drop'); $box.HorizontalAlignment = 'Left'; $box.MinWidth = 240; $box.Tag = $wrap
    $box.Margin = New-Object Windows.Thickness 0, 0, 0, 10
    foreach ($pair in @([Windows.UIElement]::VisibilityProperty, 'Visibility'), @([Windows.UIElement]::IsEnabledProperty, 'IsEnabled')) {
        $bind = New-Object Windows.Data.Binding $pair[1]; $bind.Source = $wrap; [void]$box.SetBinding($pair[0], $bind)
    }
    # (The chips: no room of their own, and not reached by the Tab key.)
    $wrap.MaxHeight = 0; $wrap.Margin = New-Object Windows.Thickness 0; $wrap.ClipToBounds = $true; $wrap.Focusable = $false
    [Windows.Input.KeyboardNavigation]::SetTabNavigation($wrap, [Windows.Input.KeyboardNavigationMode]::None)
    $wrap.Tag = $box
    $box.Add_DropDownOpened({ param($from, $e) Update-ChipDrop $from })
    $box.Add_SelectionChanged({ param($from, $e)
            if ($script:dropSync -or -not $from.SelectedItem) { return }
            $chip = $from.SelectedItem.Tag
            if ($chip.IsChecked) { return }
            $chip.IsChecked = $true
            $chip.RaiseEvent((New-Object Windows.RoutedEventArgs -ArgumentList ([Windows.Controls.Primitives.ButtonBase]::ClickEvent)))
        })
    # (A chip checked by anything else: the list shows it; one it does not have yet, it is made anew for.)
    $wrap.AddHandler([Windows.Controls.Primitives.ToggleButton]::CheckedEvent, [Windows.RoutedEventHandler] { param($from, $e)
            $box = $from.Tag
            if ($script:dropSync -or -not $box) { return }
            $item = @($box.Items | Where-Object { $_.Tag -eq $e.OriginalSource }) | Select-Object -First 1
            if ($item) { $script:dropSync = $true; try { $box.SelectedItem = $item } finally { $script:dropSync = $false } } else { Update-ChipDrop $box }
        })
    $parent = $wrap.Parent
    if ($parent -is [Windows.Controls.Panel]) { $parent.Children.Insert($parent.Children.IndexOf($wrap) + 1, $box) }
    Update-ChipDrop $box
    $box
}
# (The sizes: the title's own list of modes, and the largest window, are longer than a row.)
foreach ($k in 'output', 'windowMax') { $rows[$k].drop = Add-ChipDrop $rows[$k].wrap }
# A row is there if the fork in use has its switch (all of the usual ones while there is no fork).
# Where more rows are shown than the card has room for, what a row does is said when the mouse
# rests on its name.
$rowSwitch = [ordered]@{ output = 'VICTORY_OUTPUT'; renderScale = 'VICTORY_RENDER_SCALE'; scaler = 'VICTORY_UPSCALER'; frameInterval = 'VICTORY_FRAME_INTERVAL_MS'; windowMax = 'VICTORY_WINDOW_MAX'
    dlss = 'VICTORY_DLSS'; dlssPreset = 'VICTORY_DLSS_PRESET'; frameGen = 'VICTORY_FRAMEGEN'; frameGenerator = 'VICTORY_FRAME_GENERATOR'; reflex = 'VICTORY_REFLEX'
    threadPriority = 'VICTORY_HELPER_PRIORITY'; ambient ='VICTORY_AMBIENT'; ambientAir = 'VICTORY_AMBIENT_AIR' }
# (Rows a runtime of larp's family alone has, shown only where its program has their switch.)
$kinRows = 'frameGenerator', 'reflex', 'dlssPreset', 'threadPriority'
function Test-Row($key) {
    if (-not $script:victory) { return $key -notin 'dlss', 'frameGen', 'frameGenerator', 'reflex', 'dlssPreset', 'threadPriority' }
    if ($key -in 'frameGenerator', 'reflex', 'dlssPreset', 'threadPriority') { return [bool]($script:kin -and $script:knows[$rowSwitch[$key]]) }
    # (The time between frames: a program may take it in milliseconds or in microseconds.)
    # (The runtime's own upscalers: a runtime of larp's family that has the switch. The game's own
    # two: a program that has VICTORY_UPSCALER. The one list of the upscaler: either of them.)
    if ($key -eq 'hostUpscaler') { return [bool]($script:kin -and (Test-KinHas 'VICTORY_HOST_UPSCALER')) }
    if ($key -eq 'upscaler') { return [bool]$script:knows.VICTORY_UPSCALER }
    if ($key -eq 'scaler') { return (Test-Row 'upscaler') -or (Test-Row 'hostUpscaler') }
    if ($key -eq 'frameInterval') { return [bool]($script:knows.VICTORY_FRAME_INTERVAL_MS -or $script:knows.VICTORY_FRAME_INTERVAL_US) }
    if ($key -eq 'frameGen') { return [bool]($script:knows.VICTORY_FRAMEGEN -or $script:knows.VICTORY_FSR_FRAMEGEN -or $script:starterHas -contains 'FrameGen') }
    if ($key -eq 'dlss') { return [bool]($script:knows.VICTORY_DLSS -or $script:starterHas -contains 'Dlss') }
    [bool]$script:knows[$rowSwitch[$key]]
}
function Show-Rows {
    $picture = @($rowSwitch.Keys | Where-Object { $_ -notin 'ambient', 'ambientAir' -and (Test-Row $_) }).Count
    # (With a runtime of larp's family the DLSS row is the mode of the upscaler chosen above it, with
    # the two ultra modes; XeSS only where its program names it.)
    $mode = [bool]$script:kin
    $rows.dlss.name.Text = T $(if ($mode) { 'upscaleMode.title' } else { 'dlss.title' }); $rows.dlss.say.Text = T $(if ($mode) { 'upscaleMode.text' } else { 'dlss.text' })
    foreach ($c in $rows.dlss.wrap.Children) {
        if ("$($c.Tag)" -in 'ultraquality', 'ultraperformance') { $c.Visibility = $(if ($mode) { 'Visible' } else { 'Collapsed' }) }
        if ("$($c.Tag)" -eq '') { $c.Content = T $(if ($mode) { 'modeDefault' } else { 'off' }) }
    }
    # (The upscaler's list: the game's own always, its FidelityFX where the program has the game's
    # switch, the runtime's where it has those, XeSS of them only where its program names it.)
    $title = Test-Row 'upscaler'; $hostHas = Test-Row 'hostUpscaler'
    foreach ($c in $rows.scaler.wrap.Children) {
        $t = "$($c.Tag)"
        $see = if ($t -eq 'game') { $true } elseif ($t -eq 'fidelity') { $title } elseif ($t -eq 'xess') { $hostHas -and ($script:kinXess -or $script:palmline) } else { $hostHas }
        $c.Visibility = $(if ($see) { 'Visible' } else { 'Collapsed' })
    }
    foreach ($key in $rowSwitch.Keys) {
        $row = $rows[$key]; $row.shown = Test-Row $key
        $light = $key -in 'ambient', 'ambientAir'
        # (The light's two rows stay, greyed: they say why they are not to be had. So does every
        # row with a runtime of larp's family whose program lacks its switch: not in this program.)
        $there = $row.shown -or $light -or ($script:kin -and $key -notin $kinRows)
        if ($script:kin -and -not $row.shown -and -not $light -and $key -notin $kinRows) { Set-Row $key $false (T 'noteNotInFork') }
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
    $ui.Sub.Text = T 'sub' @(Get-CardInUse)
    $ui.BgPick.Content = T 'bgPick'; $ui.BgPick.ToolTip = T 'bgPickTip'; $ui.BgReset.Content = T 'bgReset'; $ui.BgReset.ToolTip = T 'bgResetTip'
    if ($ui.FindGame) { $ui.FindGame.ToolTip = T 'findGameTip' }
    foreach ($n in 'HGame', 'HRuntime', 'HProfile', 'HPrep', 'HPicture', 'HLight', 'HSession', 'HSave', 'NoDlss', 'Running') { $ui[$n].Text = T ($n.Substring(0, 1).ToLowerInvariant() + $n.Substring(1)) }
    # (The link "end it" beside the line that says a runtime runs: in the language chosen, too.)
    $end = $window.FindName('EndRuntime'); if ($end) { $end.Text = T 'endRuntime' }
    foreach ($n in 'P4k', 'PSmall', 'PS', 'PCustom', 'Rt', 'Panel', 'Log', 'Safe', 'Native16') {
        $key = $n.Substring(0, 1).ToLowerInvariant() + $n.Substring(1)
        $ui[$n].Content = T $key; $ui[$n].Tag = T "${key}Tag"
    }
    foreach ($n in 'All', 'Shaders', 'Warm', 'Clear', 'Verify', 'Accept', 'Stop', 'Start') { $ui[$n].Content = T $n.ToLowerInvariant() }
    $ui.Verify.ToolTip = T 'verifyTip'; $ui.Accept.ToolTip = T 'acceptTip'
    if (-not (Test-Path -LiteralPath $driverCache)) { $ui.Clear.ToolTip = T 'clearNone' }
    foreach ($row in $rows.Values) {
        $row.name.Text = T "$($row.key).title"; $row.say.Text = T "$($row.key).text"
        foreach ($c in $row.wrap.Children) { $c.Content = Get-ChipLabel $row.key $c.Tag }
    }
    $ui.LangDe.Opacity = $(if ($config.language -eq 'de') { 1 } else { 0.55 }); $ui.LangEn.Opacity = $(if ($config.language -eq 'en') { 1 } else { 0.55 })
    $ui.WinMin.ToolTip = T 'winMin'; $ui.WinClose.ToolTip = T 'winClose'
    if ($ui.SelfUpdate) { Show-Self; Show-UpdateCheck; Show-Pad }
    if ($ui.LoadSay) { Show-Load }
    if ($ui.PkgBox) { Show-Package }
    Show-Guard; $ui.FootMemory.ToolTip = T 'footMemoryTip'
    $ui.TabPlayPick.Content = T 'tabPlay'; $ui.TabForksPick.Content = T 'tabForks'; $ui.TabPcPick.Content = T 'tabPc'; $ui.Stop2.Content = T 'stop'
    $ui.TabSavesPick.Content = T 'tabSaves'; $ui.TabHistoryPick.Content = T 'tabHistory'
    Show-Saves
    if ($ui.PlayMainPick) { Set-PlayTexts }
    Set-ForkTexts
    Set-PcTexts
    Set-GuideTexts
    if (Get-Command Set-LabTexts -ErrorAction SilentlyContinue) { Set-LabTexts }
    Set-SaveTexts
    Set-HistoryTexts
    if (Get-Command Set-ModsTexts -ErrorAction SilentlyContinue) { Set-ModsTexts }
    if (Get-Command Set-RadioTexts -ErrorAction SilentlyContinue) { Set-RadioTexts }
    if (Get-Command Set-SocialTexts -ErrorAction SilentlyContinue) { Set-SocialTexts }
    if (Get-Command Set-AsmTexts -ErrorAction SilentlyContinue) { Set-AsmTexts }
    if (Get-Command Set-FindTexts -ErrorAction SilentlyContinue) { Set-FindTexts }
    if (Get-Command Set-CleanTexts -ErrorAction SilentlyContinue) { Set-CleanTexts }
    if (Get-Command Set-ReportTexts -ErrorAction SilentlyContinue) { Set-ReportTexts }
    if (Get-Command Set-PerfTexts -ErrorAction SilentlyContinue) { Set-PerfTexts }
}
# The saves: the fork's own, and those the launcher keeps (folders under saves\, each what the
# runtime is told to keep its data in).
function Get-Saves { if (Test-Path -LiteralPath $savesDir) { @(Get-ChildItem -LiteralPath $savesDir -Directory | Sort-Object Name | ForEach-Object { $_.Name }) } else { @() } }
function Show-Saves {
    $ui.Saves.Children.Clear()
    $names = @(Get-Saves)
    # (Which folders are shown, for the look whether they are others by now: Update-Saves.)
    $script:savesShown = $names -join '|'
    if ($config.save -and $names -notcontains $config.save) { $config.save = '' }
    foreach ($name in @('') + $names) {
        $chip = New-Object Windows.Controls.RadioButton
        $chip.Style = $window.FindResource('Chip'); $chip.GroupName = 'save'; $chip.Tag = $name
        # (Its tooltip names the folder a start hands over: the save's own, or the one further down
        # in it that holds the title's saves. Get-SaveData, launcher-saves.ps1.)
        $chip.Content = $(if ($name) { $name } else { T 'saveOwn' }); $chip.ToolTip = $(if ($name) { Get-SaveData $name } else { T 'saveOwnTip' })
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
    # (And the list of the first tab's part "Play", with what it says of the save chosen: launcher-saves.ps1.)
    if ($ui.PlaySave) { Show-PlayMain }
}
# The parts of the first tab, each a tab of its own: 'main' (playing), 'picture', 'settings'
# (performance and the graphics card, ray tracing and light, the session) and 'prep'. Kept while
# the window is open; it opens on 'main'.
$script:playTab = 'main'; $script:playFor = ''
$script:playTabs = [ordered]@{ main = 'PlayMain'; picture = 'PlayPicture'; settings = 'PlaySettings'; prep = 'PlayPrep'; controls = 'PlayControls' }
function Set-PlayTab($part) {
    if (-not $script:playTabs.Contains("$part")) { $part = 'main' }
    $script:playTab = "$part"
    foreach ($name in $script:playTabs.Keys) {
        $ui[$script:playTabs[$name]].Visibility = $(if ($name -eq $part) { 'Visible' } else { 'Collapsed' }); $ui["$($script:playTabs[$name])Pick"].IsChecked = ($name -eq $part)
    }
    # (A bar of a step that runs begins its sweep anew where it is shown now, as with the tabs.)
    if ($script:barMode -eq 'sweep') { $script:barMode = '' }
    if ($part -eq 'main') { Show-PlayMain }
    if ($part -eq 'settings') { Show-PlayCard }
    if ($part -eq 'radio' -and (Get-Command Show-Radio -ErrorAction SilentlyContinue)) { Show-Radio }
}
function Set-PlayTexts {
    foreach ($name in $script:playTabs.Keys) { $ui["$($script:playTabs[$name])Pick"].Content = T "play_$name" }
    foreach ($n in 'HProgress', 'HPlayTime', 'HPlayFps', 'HPlayReady', 'HPlayLines', 'HPerf', 'HCard', 'HSteps') { $ui[$n].Text = T ($n.Substring(0, 1).ToLowerInvariant() + $n.Substring(1)) }
    $ui.PlaySaveManage.Content = T 'saveManage'; $ui.PlaySaveManage.ToolTip = T 'saveManageTip'
    $ui.PlayPrepOpen.Text = T 'playPrepOpen'; $ui.PlayCardPc.Content = T 'cardToPc'; $ui.PlayCardSay.Text = T 'cardPick'
    $ui.PrepFirst.Content = T 'prepFirst'; $ui.PrepFirst.Tag = T 'prepFirstTag'; $ui.PrepFirst.IsChecked = [bool]$config.prepareFirst
    Show-PlayCard
    # (The game's start: launcher-saves.ps1.)
    Show-Startup
}
# What the first tab's part "Play" says of a start: ready, or what is still to be made and what
# Start does about it (`$need`: what PREPARATION has open, Show-Ready).
function Show-PlayReady($need) {
    $missing = @(Get-PrepMissing)
    $first = if ($missing.Count) { T $(if ($config.prepareFirst) { 'playReadyFirst' } else { 'playReadyOff' }) @((@($missing | ForEach-Object { T "prep_$_" }) -join (T 'prepAnd'))) } else { '' }
    # (PREPARATION's own lines of those two say it once more: left out where the line above says it.)
    $said = if ($missing.Count) { @((T 'shadersOpen' @($script:version)), (T 'warmOpen')) } else { @() }
    $other = @($need | Where-Object { $said -notcontains "$_" })
    $lines = @(@($first) + $other | Where-Object { $_ })
    $ui.PlayReady.Text = if ($lines.Count) { $lines -join "`n" } else { T 'playReadyAll' }
}
function Set-Tab($tab) {
    if ($tab -notin 'forks', 'pc', 'guide', 'saves', 'history', 'mods', 'social', 'americasm') { $tab = 'play' }
    # (The tab "Social" is there where launcher-social.ps1 is.)
    if ($tab -eq 'social' -and -not $ui.TabSocial) { $tab = 'play' }
    # (And "Servers" where launcher-americasm.ps1 is.)
    if ($tab -eq 'americasm' -and -not $ui.TabAmericasm) { $tab = 'play' }
    # (The Palmline Launcher has no Forks tab: what would lead there leads to the first tab.)
    if ($script:edition -and $tab -eq 'forks') { $tab = 'play' }
    $script:tab = $tab
    foreach ($name in 'play', 'forks', 'pc', 'guide', 'saves', 'history', 'mods', 'social', 'americasm') {
        $part = $name.Substring(0, 1).ToUpperInvariant() + $name.Substring(1)
        if (-not $ui["Tab$part"]) { continue }
        $ui["Tab$part"].Visibility = $(if ($tab -eq $name) { 'Visible' } else { 'Collapsed' }); $ui["Tab${part}Pick"].IsChecked = ($tab -eq $name)
    }
    if ($script:barMode -eq 'sweep') { $script:barMode = '' }
    if ($tab -eq 'forks') { Open-Forks }
    if ($tab -eq 'pc') { Open-Pc; if (-not $config.pcSeen) { $config.pcSeen = $true; Save-Config } }
    if ($tab -eq 'guide') { Show-Guide }
    # (The folders under saves\ are looked at anew: one put there by hand is on the list at once.)
    if ($tab -eq 'saves') { if (-not (Update-Saves)) { Show-SaveList; Show-SaveDetail } }
    if ($tab -eq 'history') { Show-History }
    if ($tab -eq 'mods' -and (Get-Command Show-Mods -ErrorAction SilentlyContinue)) { Show-Mods }
    if ($tab -eq 'social' -and (Get-Command Show-Social -ErrorAction SilentlyContinue)) { Show-Social }
    if ($tab -eq 'americasm') { Start-Asm; Show-Americasm }
}
function Set-Language($language) {
    $config.language = $language
    Set-Texts; Update-Form; Show-Ready; Save-Config
}

$ui.Exe.Text = $config.exe
$ui.Runtime.Text = $script:root
switch ($config.profile) { 'small' { $ui.PSmall.IsChecked = $true } 's' { $ui.PS.IsChecked = $true } 'custom' { $ui.PCustom.IsChecked = $true } default { $ui.P4k.IsChecked = $true } }
$ui.Rt.IsChecked = [bool]$config.rayTracing; $ui.Panel.IsChecked = [bool]$config.panel; $ui.Log.IsChecked = [bool]$config.log; $ui.Safe.IsChecked = [bool]$config.safe
foreach ($k in 'output', 'renderScale', 'frameInterval', 'windowMax', 'ambient', 'ambientAir', 'dlss', 'frameGen', 'frameGenerator', 'reflex', 'dlssPreset', 'threadPriority') { Set-Choice $k $config[$k] }

# The upscaler's one list ('scaler') is kept as the two settings that were before it, so that an
# older launcher reads the same choice: `upscaler` (the game's own two: '' the game's pick, which is
# FidelityFX as Series S at 1920x1080 and its own else, 6 its own, 7 FidelityFX) and `hostUpscaler`
# (the runtime's: '' none, dlss, fsr, xess, dittosr). Which entry of the list they come to: the
# runtime's where one is set and the program has them; else FidelityFX or the game's own, as the
# game will take it.
function Test-TitleFidelity($value) {
    if ("$value") { return "$value" -eq '7' }
    [bool]($config.profile -eq 's' -and ((-not $config.output) -or $config.output -eq '1920x1080'))
}
function Get-ScalerEntry {
    if ("$($config.hostUpscaler)" -and (Test-Row 'hostUpscaler')) { return "$($config.hostUpscaler)" }
    if ((Test-Row 'upscaler') -and (Test-TitleFidelity $config.upscaler)) { 'fidelity' } else { 'game' }
}
# (The entry the list shows now; $null until it has shown one.)
$script:scalerShown = $null

function Read-Form {
    $config.exe = $ui.Exe.Text.Trim(); $config.runtime = $ui.Runtime.Text.Trim()
    $config.profile = if ($ui.PS.IsChecked) { 's' } elseif ($ui.PSmall.IsChecked) { 'small' } elseif ($ui.PCustom.IsChecked) { 'custom' } else { 'x4k' }
    $config.rayTracing = [bool]$ui.Rt.IsChecked; $config.panel = [bool]$ui.Panel.IsChecked
    $config.log = [bool]$ui.Log.IsChecked; $config.safe = [bool]$ui.Safe.IsChecked
    foreach ($k in 'output', 'renderScale', 'frameInterval', 'windowMax', 'ambient', 'ambientAir', 'dlss', 'frameGen', 'frameGenerator', 'reflex', 'dlssPreset', 'threadPriority') { $config[$k] = Get-Choice $k }
    # (The upscaler: only an entry chosen other than the one shown changes the two settings. One of
    # the runtime's sets it, and the game's pick; one of the game's sets the runtime's off, and the
    # game's pick where that is not the game's own way already: so a change of the console or the
    # output size later still leaves the game's pick to the game, as before.)
    $pick = Get-Choice 'scaler'
    if ($null -ne $script:scalerShown -and $pick -and $pick -ne $script:scalerShown) {
        if ($pick -in 'game', 'fidelity') {
            $fidelity = $pick -eq 'fidelity'
            $config.hostUpscaler = ''
            $config.upscaler = if ((Test-TitleFidelity '') -eq $fidelity) { '' } elseif ($fidelity) { '7' } else { '6' }
        } else { $config.hostUpscaler = $pick; $config.upscaler = '' }
        $script:scalerShown = $pick
    }
}

# What a runtime of larp's family can do of its upscalers and generated frames: whether the card
# that runs it is NVIDIA's (the one chosen, else the largest; $null where none is known), and
# whether the files they need lie where it looks for them (its folder named by <KIN>_DLSS_PATH,
# _FSR_PATH or _DITTOSR_PATH, else dlss\, fsr\ or dittosr\ beside its program, and for DLSS its
# program's own folder). For any other runtime everything (nothing is checked).
function Get-UpscaleHas {
    $h = @{ nvidia = $null; dlss = $true; dlssg = $true; fsr = $true; ditto = $true; xess = $true; xessfg = $true }
    if (-not $script:victory -or -not $script:kin) { return $h }
    $name = Get-CardInUse
    if ($name) { $h.nvidia = $name -match 'NVIDIA|GeForce|Quadro|TITAN|\bRTX\b' }
    $beside = Split-Path "$($script:victory)"
    $look = {
        param($var, $sub, $file)
        $dirs = @(); $set = [Environment]::GetEnvironmentVariable("$($script:kin)_$var"); if ($set) { $dirs += $set }
        # (DLSS's: also the folder its files were found in, in a game installed here: launcher-dlss.ps1.)
        if ($sub -eq 'dlss' -and "$($config.dlssDir)") { $dirs += "$($config.dlssDir)" }
        if ($sub -eq 'xess' -and "$($config.xessDir)") { $dirs += "$($config.xessDir)" }
        $dirs += Join-Path $beside $sub; if ($sub -in 'dlss', 'xess') { $dirs += $beside }
        # (Several files: all of them in one of the folders.)
        [bool]@($dirs | Where-Object { $d = $_; -not @(@($file) | Where-Object { -not (Test-Path -LiteralPath (Join-Path $d $_) -PathType Leaf) }).Count }).Count
    }
    $h.dlss = & $look 'DLSS_PATH' 'dlss' 'nvngx_dlss.dll'
    $h.dlssg = & $look 'DLSS_PATH' 'dlss' 'nvngx_dlssg.dll'
    $h.fsr = & $look 'FSR_PATH' 'fsr' 'amd_fidelityfx_loader_dx12.dll'
    $h.ditto = & $look 'DITTOSR_PATH' 'dittosr' 'amd_fidelityfx_dx12.dll'
    $h.xess = & $look 'XESS_PATH' 'xess' 'libxess.dll'
    # (XeSS's frame generation: Intel's three files side by side, where XESS_PATH points.)
    $h.xessfg = & $look 'XESS_PATH' 'xess' @('libxess.dll', 'libxess_fg.dll', 'libxell.dll')
    $h
}
# Whether the card the runtime draws with is Intel's: the one chosen (PALMLINE_D3D12_ADAPTER),
# else the one the PC check took as the main card, else the largest Windows lists. Intel by its
# PCI vendor number 8086 where Windows names it, else by "Intel" or "Arc" in its name.
function Test-IntelCard {
    $name = "$($config.adapter)".Trim()
    if (-not $name -and $script:pc -and $script:pc.card) { $name = "$($script:pc.card.name)".Trim() }
    if (-not $name) { $name = "$card".Trim() }
    if (-not $name) { return $false }
    $vendor = $script:cardVendors[$name]
    if ($vendor) { return $vendor -eq '8086' }
    [bool]($name -match '\bIntel\b|\bArc\b')
}
# Why `$value` of the upscaler ('host'), the frame generator ('fg') or Reflex ('reflex') does
# nothing here: the key of the text that says so, '' where it can run. NVIDIA's DLSS, its frame
# generation and Reflex only on an NVIDIA card; FSR and the rest on every card.
function Get-UpscaleWhy($has, $kind, $value) {
    $nv = ($has.nvidia -eq $false)
    switch ("$kind|$value") {
        'host|dlss' { if ($nv) { 'upNoNvidia' } elseif (-not $has.dlss) { 'upNoDlss' } else { '' } }
        'host|fsr' { if (-not $has.fsr) { 'upNoFsr' } else { '' } }
        'host|dittosr' { if (-not $has.ditto) { 'upNoDitto' } else { '' } }
        'host|xess' { if (-not $has.xess) { 'upNoXess' } else { '' } }
        'fg|dlss' { if ($nv) { 'upNoNvidia' } elseif (-not $has.dlssg) { 'upNoDlssg' } else { '' } }
        'fg|fsr' { if (-not $has.fsr) { 'upNoFsr' } else { '' } }
        'fg|ditto' { if (-not $has.ditto) { 'upNoDitto' } else { '' } }
        'fg|xess' { if (-not $has.xessfg) { 'upNoXessFg' } else { '' } }
        { "$_" -like 'reflex|*' } { if ($nv -and "$value" -ne 'off') { 'upNoNvidia' } else { '' } }
        default { '' }
    }
}
# The rows of the runtime's upscalers as its card and files allow: a chip that would do nothing is
# greyed, with why on it; a choice that cannot run says so in its row.
function Show-UpscaleOffer($plan) {
    $has = Get-UpscaleHas
    $exe = [IO.Path]::GetFileName("$($script:victory)")
    $why = { param($kind, $value) $k = Get-UpscaleWhy $has $kind $value; if ($k) { T $k @($exe) } else { '' } }
    foreach ($pair in @('scaler', 'host'), @('frameGenerator', 'fg'), @('reflex', 'reflex')) {
        foreach ($c in $rows[$pair[0]].wrap.Children) {
            $w = if ($script:kin -and "$($c.Tag)") { & $why $pair[1] "$($c.Tag)" } else { '' }
            # (Only the file missing, on a card that is or may be NVIDIA's: clickable, it offers the file.)
            $fileOnly = $w -and $pair[1] -in 'host', 'fg' -and "$($c.Tag)" -eq 'dlss' -and (Get-UpscaleWhy $has $pair[1] 'dlss') -in 'upNoDlss', 'upNoDlssg'
            $c.IsEnabled = -not $w -or $fileOnly; $c.Uid = $(if ($fileOnly) { 'needsDll' } else { '' }); $c.ToolTip = $(if ($w) { $w } else { $null })
        }
    }
    if (-not $script:kin) { return }
    $chosen = { param($key, $kind) $v = "$($config[$key])"; if ($v) { $w = & $why $kind $v; if ($w) { T 'upChosenNot' @((Get-ChipLabel $key $v), $w) } else { '' } } else { '' } }
    # (One of the runtime's upscalers chosen: the list says where it cannot run; the mode below it is
    # for those alone.)
    $hostChosen = [bool]("$($config.hostUpscaler)" -and (Test-Row 'hostUpscaler'))
    if ($hostChosen) { Set-Row 'scaler' $true (& $chosen 'hostUpscaler' 'host') }
    Set-Row 'dlss' $hostChosen $(if ($hostChosen) { '' } else { T 'upFgNeedsHost' })
    Set-Row 'frameGen' $true $(if ($config.frameGen -and -not $plan.host) { T 'upFgNeedsHost' } else { '' })
    Set-Row 'frameGenerator' ([bool]$config.frameGen) (& $chosen 'frameGenerator' 'fg')
    Set-Row 'reflex' ($has.nvidia -ne $false) $(if ($has.nvidia -eq $false) { T 'upNoNvidia' } else { '' })
    Set-Row 'dlssPreset' ($plan.host -eq 'dlss') $(if ($plan.host -ne 'dlss') { T 'upPresetNeedsDlss' } else { '' })
    # (Which nvngx_dlss.dll is taken, and the search for one: launcher-dlss.ps1.)
    if (Get-Command Show-Dlss -ErrorAction SilentlyContinue) { Show-Dlss }
}
# What the choices come to: the sizes in effect, and the settings passed. A switch the fork's
# program does not have is not passed; the script of the fork this was made in is given only
# what differs from what it does by itself.
function Get-Plan {
    $seriesS = $config.profile -eq 's'
    $own = if ($seriesS) { '1920x1080' } else { '3840x2160' }
    $output = if ($config.output) { $config.output } else { $own }
    # (As Series S the game takes FidelityFX, whose tables in it are for 1920x1080 alone: with
    # another output size it gives the game nothing to divide by, and the game stops on entering
    # the world. So there its own upscaler is taken unless one is chosen, and said to the fork.)
    $ownForS = $seriesS -and $output -ne '1920x1080' -and -not $config.upscaler
    $upscaler = if ($config.upscaler) { [int]$config.upscaler } elseif ($seriesS -and -not $ownForS) { 7 } else { 6 }
    # (The scale is the title's own upscaler's, 2/3; FidelityFX's is 1 as Series X and 2/3 as
    # Series S: crates\victory-loader\src\resolution.rs.)
    $scaled = (-not $seriesS) -and $upscaler -eq 6
    $scale = 2.0 / 3
    if ($scaled -and $config.renderScale) { $scale = [double]::Parse($config.renderScale, $inv) } elseif ($upscaler -eq 7 -and -not $seriesS) { $scale = 1.0 }
    $w, $h = $output -split 'x'
    $limit = if ($config.windowMax -eq 'screen') { $screen } else { $config.windowMax }
    # (The window is kept to the output's shape and never larger than the output: a window wider
    # or taller than it stretched the picture. The largest one of the output's shape in the size
    # chosen, at most the output itself.)
    $chosen = $limit
    if ("$limit" -match '^(\d+)x(\d+)$' -and [int]$w -gt 0 -and [int]$h -gt 0) {
        $f = [math]::Min(1.0, [math]::Min([int]$matches[1] / [double][int]$w, [int]$matches[2] / [double][int]$h))
        $limit = '{0}x{1}' -f [int][math]::Floor([int]$w * $f), [int][math]::Floor([int]$h * $f)
    }
    # (Ray tracing as it will run: chosen, and the fork has it. Without it the substitute light.)
    $rt = [bool]$config.rayTracing -and ((-not $script:victory) -or ($script:starterHas -contains 'RayTracing') -or [bool]$script:knows.VICTORY_BVH_BUILDER)
    $more = [ordered]@{}
    $put = { param($name, $value) if ($script:knows[$name]) { $more[$name] = $value } }
    if ($output -ne $own) { & $put 'VICTORY_OUTPUT' $output }
    if ($scaled -and $config.renderScale) { & $put 'VICTORY_RENDER_SCALE' $config.renderScale }
    # (The runtime's upscaler, where one is chosen and can run here (Get-UpscaleWhy): the game does
    # not scale then, and neither of the game's own two is said.)
    $has = Get-UpscaleHas
    $hostPick = if (Test-Row 'hostUpscaler') { "$($config.hostUpscaler)" } else { '' }
    if ($hostPick -and (Get-UpscaleWhy $has 'host' $hostPick)) { $hostPick = '' }
    if (-not $hostPick) { if ($config.upscaler) { & $put 'VICTORY_UPSCALER' $config.upscaler } elseif ($ownForS) { & $put 'VICTORY_UPSCALER' '6' } }
    if ($config.frameInterval) {
        # (To a program that takes the time between frames in microseconds, the same time in those;
        # to one that has both switches, both.)
        & $put 'VICTORY_FRAME_INTERVAL_MS' $config.frameInterval
        # (No wait at all, 0 ms, is in microseconds the shortest such a program takes: 1000.)
        & $put 'VICTORY_FRAME_INTERVAL_US' ([long][math]::Max(1000, [math]::Round([double]::Parse($config.frameInterval, $inv) * 1000))).ToString($inv)
    }
    $ours = $script:ours
    if (-not $ours -or $limit -ne '2560x1440') { & $put 'VICTORY_WINDOW_MAX' $limit }
    if (-not $ours) { & $put 'VICTORY_PANEL' $(if ($config.panel) { '1' } else { '0' }) } elseif (-not $config.panel) { & $put 'VICTORY_PANEL' '0' }
    # (The intro films: skipped where chosen (PALMLINE_SKIP_INTRO, or the fork's name for it); else
    # nothing is said, and the program does as it does by itself.)
    if ($config.skipIntro) { & $put 'VICTORY_SKIP_INTRO' '1' }
    # (The substitute light runs whenever ray tracing does not, and is always said, never 0; with ray
    # tracing neither of its switches is given.)
    if (-not $rt) {
        $amb = $config.ambient; if (-not (Test-Number $amb 0.2 1)) { $amb = '0.8' }
        & $put 'VICTORY_AMBIENT' $amb
        if (-not $ours -or -not (Test-Same $config.ambientAir '1.5')) { & $put 'VICTORY_AMBIENT_AIR' $config.ambientAir }
    }
    # (The runtime's upscaler, what makes the frames in between, Reflex and the DLSS model: only
    # what its card and the files beside its program can do. What cannot is not passed, and its row
    # says why: Get-UpscaleWhy. Its frame generation needs one of its upscalers: without one it is
    # not passed, and the choice stays for when one is chosen.)
    $fgBy = if ((Test-Row 'frameGenerator') -and $config.frameGenerator -and -not (Get-UpscaleWhy $has 'fg' $config.frameGenerator)) { "$($config.frameGenerator)" } else { '' }
    $reflex = if ((Test-Row 'reflex') -and $config.reflex -and -not (Get-UpscaleWhy $has 'reflex' $config.reflex)) { "$($config.reflex)" } else { '' }
    $preset = if ((Test-Row 'dlssPreset') -and $config.dlssPreset -and $hostPick -eq 'dlss') { "$($config.dlssPreset)" } else { '' }
    # (Its threads' priorities: '1' on, '0' off, '' not passed. Automatic is on with an Intel card,
    # where they help; elsewhere they cost frames, and nothing is passed.)
    $prio = if (-not (Test-Row 'threadPriority')) { '' } elseif ($config.threadPriority -eq 'on') { '1' } elseif ($config.threadPriority -eq 'off') { '0' } elseif (Test-IntelCard) { '1' } else { '' }
    @{ seriesS = $seriesS; own = $own; output = $output; upscaler = $upscaler; scaled = $scaled; window = $limit; windowChosen = $chosen; more = $more
        sizes = (-not $script:victory) -or [bool]$script:knows.VICTORY_OUTPUT
        console = (-not $script:victory) -or ($script:starterHas -contains 'SeriesS') -or ($script:starterHas -contains 'Console') -or ($script:starter -eq 'direct' -and $script:verbHas.console)
        host = $hostPick; dlss = $(if ((Test-Row 'dlss') -and ($script:kin -or $config.dlss -notin 'ultraquality', 'ultraperformance')) { $config.dlss } else { '' }); frameGen = $(if ((Test-Row 'frameGen') -and -not ((Test-Row 'hostUpscaler') -and -not $hostPick)) { $config.frameGen } else { '' })
        fgBy = $fgBy; reflex = $reflex; preset = $preset; prio = $prio
        native16 = [bool]$config.native16 -and (Test-Native16)
        native16Off = (-not $config.native16) -and (Test-Native16)
        rayTracing = $rt
        drawn = ('{0}x{1}' -f [int][math]::Round([int]$w * $scale), [int][math]::Round([int]$h * $scale)) }
}
# Whether the fork's program is started in the way of `<program> play <game>` and takes its
# switches as `--set NAME=VALUE` (what its own `play --help` says: Set-Runtime). Such a program
# drops every VICTORY_* variable it is started with but those of its folders, and begins from a
# set of its own: a switch that is only a variable never arrives.
function Test-PlayStyle { $script:starter -eq 'direct' -and $script:verb -eq 'play' -and [bool]$script:verbHas.set }
# The switches `$more` (by the upstream's names) as the runtime chosen is given them: to one of
# larp's family by its own names, with the values it reads ($kinAs), and only those it has (all
# of them to Palmline: Test-KinHas); to any other unchanged. A name that is not the upstream's (the
# fork's own switches, a controls file) stays as it is.
function Convert-Switches($more) {
    # (A fork of the upstream's kind that renamed its switches (DARNER_, CTAVI_, LEILA_ ...: Set-Runtime,
    # $script:prefix) is given them by its own prefix, with the upstream's values.)
    if (-not $script:kin -and $script:prefix) {
        $as = [ordered]@{}
        foreach ($k in @($more.Keys)) { if ("$k" -clike 'VICTORY_*') { $as["$($script:prefix)_$("$k".Substring(8))"] = $more[$k] } else { $as[$k] = $more[$k] } }
        return $as
    }
    if (-not $script:kin) { return $more }
    $as = [ordered]@{}; $made = @{}
    $put = { param($name, $value) $n = Get-KinName $name; if ($n -and (Test-KinHas $name)) { $as[$n] = "$value" }; if ($n) { $made[$n] = $true } }
    $on = { param($name) $more.Contains($name) -and "$($more[$name])" -ne '0' -and "$($more[$name])" -ne 'off' -and "$($more[$name])" -ne '' }
    foreach ($k in @($more.Keys)) {
        $v = "$($more[$k])"
        switch ("$k") {
            { $_ -in 'VICTORY_DLSS', 'VICTORY_HOST_UPSCALER', 'VICTORY_UPSCALER' } {
                # (What upscales: DLSS, another upscaler of the runtime's, or off; off too where one
                # of the title's own two upscalers is chosen and none of the runtime's.)
                $what = if (& $on 'VICTORY_DLSS') { 'dlss' } elseif (& $on 'VICTORY_HOST_UPSCALER') { "$($more['VICTORY_HOST_UPSCALER'])" } elseif ($more.Contains('VICTORY_HOST_UPSCALER') -or $more.Contains('VICTORY_UPSCALER')) { 'off' } else { '' }
                if ($what -and -not $made.Contains((Get-KinName 'VICTORY_HOST_UPSCALER'))) { & $put 'VICTORY_HOST_UPSCALER' $what }
                if ($k -eq 'VICTORY_UPSCALER') { & $put 'VICTORY_UPSCALER' $v }
            }
            'VICTORY_DLSS_MODE' { $s = $kinScale[$v.ToLowerInvariant().Replace(' ', '')]; if ($s) { & $put 'VICTORY_DLSS_MODE' $s } }
            { $_ -in 'VICTORY_FRAMEGEN', 'VICTORY_FRAMEGEN_X' } {
                if ((& $on 'VICTORY_FRAMEGEN') -and -not $made.Contains((Get-KinName 'VICTORY_FRAMEGEN'))) {
                    $x = "$($more['VICTORY_FRAMEGEN_X'])"; if ($x -notmatch '^[234]$') { $x = '2' }
                    & $put 'VICTORY_FRAMEGEN' "${x}x"
                }
            }
            'VICTORY_FRAME_INTERVAL_MS' {
                $ms = 0.0
                if ([double]::TryParse($v, [Globalization.NumberStyles]::Float, $inv, [ref]$ms) -and $ms -ge 0) { & $put 'VICTORY_FRAME_INTERVAL_MS' $(if ($ms -eq 0) { '0' } else { ([int][math]::Round(1000 / $ms)).ToString($inv) }) }
            }
            'VICTORY_ADAPTER' { if (-not $more.Contains('VICTORY_D3D12_ADAPTER')) { & $put 'VICTORY_ADAPTER' $v } }
            default {
                if ("$k" -clike 'VICTORY_*' -and "$k" -notin 'VICTORY_CONFIG', 'VICTORY_GAME_DIR', 'VICTORY_CACHE_DIR', 'VICTORY_DATA_DIR') { if (Get-KinName $k) { & $put $k $v } }
                else { $as[$k] = $more[$k] }
            }
        }
    }
    $as
}
# The name the runtime chosen reads the switch `$name` by (shown where a switch is named).
function Get-SwitchName($name) { $k = Get-KinName $name; if ($k) { $k } elseif ($script:prefix -and "$name" -clike 'VICTORY_*') { "$($script:prefix)_$("$name".Substring(8))" } else { "$name" } }
# The line that starts the title, as PowerShell runs it: through the fork's own script where it
# has one (with the parameters that script has), else the runtime itself with the settings as
# variables of its process, or as `--set NAME=VALUE` behind its command where it is started in
# that way (Test-PlayStyle).
# What is typed as more arguments is never read as PowerShell: it is cut into pieces as Windows
# cuts a command line (Split-Arguments) and each piece is passed as the text it is (to a script,
# a piece that is a parameter's name stays that: Get-ScriptArguments). Every other text that
# goes into the line is put in single quotes the same way (Get-Quoted).
# The switches a start gives the runtime (`more`, by the names its program reads them by, the
# fork's own as typed last), what is said to its start script (`said`), and what is set before
# the script (`pre`). A preparation step of a runtime of larp's family is given the same switches
# (Get-StepSettings): it keeps what it makes under keys of them, and a start with other ones would
# look in vain.
function Get-StartSwitches {
    $plan = Get-Plan
    $more = [ordered]@{}; foreach ($k in $plan.more.Keys) { $more[$k] = $plan.more[$k] }
    $extra = Get-Switches
    $has = { param($name) $script:starterHas -contains $name }
    $script = $script:starter -ne 'direct'
    $pre = ''
    # (The runtime's lines are read here while it runs, for the frame rates: no script is asked to
    # put them in a file of its own.)
    $said = ''
    if ($plan.rayTracing) { if ($script -and (& $has 'RayTracing')) { $said += ' -RayTracing' } else { $more.VICTORY_BVH_BUILDER = '1' } }
    # (Palmline traces rays unless told not to: it is told so when ray tracing is not chosen.)
    elseif ($script:kin -and -not $script) { $more.VICTORY_BVH_BUILDER = '0' }
    if ($script -and (& $has 'Dlss')) { $said += " -Dlss $(if ($plan.dlss) { $plan.dlss } else { 'off' })" }
    # (A runtime of larp's family has several upscalers of its own and takes one by itself unless
    # told: it is always told, off where none is chosen. The mode is the DLSS row's.)
    elseif ($script:kin -and -not $script) { $more.VICTORY_HOST_UPSCALER = $(if ($plan.host) { $plan.host } else { 'off' }); if ($plan.host -and $plan.dlss) { $more.VICTORY_DLSS_MODE = $plan.dlss } }
    elseif ($plan.dlss) { $more.VICTORY_DLSS = '1'; $more.VICTORY_DLSS_MODE = $plan.dlss }
    # (Of larp's family: what makes the frames in between, Reflex and the DLSS model, where chosen
    # and to be had: Get-Plan. Nothing chosen passes nothing: the runtime's own.)
    if ($script:kin -and -not $script) {
        # (XeSS's frame generation is a switch of its own, 2x only, in place of the runtime's own.)
        if ($plan.frameGen -and $plan.fgBy -eq 'xess') { $more.VICTORY_XESS_FG = '2' }
        elseif ($plan.frameGen -and $plan.fgBy) { $more.VICTORY_FRAME_GENERATOR = $plan.fgBy }
        if ($plan.reflex) { $more.VICTORY_REFLEX = $plan.reflex }
        if ($plan.preset) { $more.VICTORY_DLSS_PRESET = $plan.preset }
        if ($plan.prio) { $more.VICTORY_HELPER_PRIORITY = $plan.prio; $more.VICTORY_TITLE_PRIORITIES = $plan.prio }
        # (Native 16-bit shader operations: Palmline's shader passes with bit 1024 where on, without
        # it where turned off (said, as the runtime's own default has it), where its program has them
        # (Test-Native16). Its preparation is given the same (Get-StepSettings): the value is part of
        # the key its pipelines are kept under.)
        if ($plan.native16) { $more.VICTORY_SHADER_OPT = $native16Value } elseif ($plan.native16Off) { $more.VICTORY_SHADER_OPT = $native16OffValue }
    }
    if ($plan.frameGen -and -not ($script:kin -and -not $script -and $plan.fgBy -eq 'xess')) {
        if ($script -and (& $has 'FrameGen')) { $said += ' -FrameGen'; if (& $has 'FrameGenX') { $said += " -FrameGenX $($plan.frameGen)" } }
        else {
            $more.VICTORY_FRAMEGEN = '1'
            # (How many frames for one: only to a program that has that switch.)
            if ($script:knows.VICTORY_FRAMEGEN_X) { $more.VICTORY_FRAMEGEN_X = $plan.frameGen }
        }
    }
    $cardSwitch = Get-AdapterSwitch; $cardName = Get-AdapterValue
    if ($cardSwitch -and $cardName) { $more[$cardSwitch] = $cardName }
    # (The pipelines the title makes are written down while it is played: a warm-up builds what
    # was written down. Asked of a program that has a warm-up or knows the switch, unless its own
    # start script sets it already; the fork's own switches below have the last word.)
    # (Not to Palmline, which has no such switch: it always keeps its list of pipelines.)
    if (($script:can.warm -or $script:knows.VICTORY_PIPELINE_BOOK) -and -not $script:kin -and -not (Get-StarterSettings).Contains('VICTORY_PIPELINE_BOOK')) { $more.VICTORY_PIPELINE_BOOK = '1' }
    # (Palmline has no start script with -Safe: it is asked by a switch.)
    if ($config.safe -and $script:kin -and -not $script) { $more.VICTORY_SAFE = '1' }
    # (No nudity: said only where it is on, and only to a runtime that reads it (Palmline: PALMLINE_NO_NUDITY).)
    if ($config.noNudity -and $script:kin -and -not $script) { $more.VICTORY_NO_NUDITY = '1' }
    # (A runtime of larp's family is pointed by its start scripts at the files of DLSS and FSR in
    # dlss\ and fsr\ beside its program: given so here too, where those folders are, its program
    # has the name, and the variable is not set already.)
    if ($script:kin) {
        foreach ($p in 'DLSS', 'FSR', 'XESS') {
            $dir = Join-Path (Split-Path $script:victory) $p.ToLowerInvariant(); $n = "$($script:kin)_$($p)_PATH"
            # (DLSS's and XeSS's files are not in the package: the folder of a game installed here
            # that has them, found or chosen for it, where it still has nvngx_dlss.dll or
            # libxess.dll. launcher-dlss.ps1.)
            if ($p -eq 'DLSS' -and "$($config.dlssDir)" -and (Test-Path -LiteralPath (Join-Path "$($config.dlssDir)" 'nvngx_dlss.dll') -PathType Leaf)) { $dir = "$($config.dlssDir)" }
            if ($p -eq 'XESS' -and "$($config.xessDir)" -and (Test-Path -LiteralPath (Join-Path "$($config.xessDir)" 'libxess.dll') -PathType Leaf)) { $dir = "$($config.xessDir)" }
            # (A Windows variable of that name counts only where its folder has the file; else the folder
            # found here is given in its place.)
            $key = @{ DLSS = 'nvngx_dlss.dll'; FSR = 'amd_fidelityfx_loader_dx12.dll'; XESS = 'libxess.dll' }[$p]
            $set = [Environment]::GetEnvironmentVariable($n)
            $setHas = $set -and (Test-Path -LiteralPath (Join-Path $set $key) -PathType Leaf)
            if (($script:palmline -or $script:kinHas[$n]) -and (Test-Path -LiteralPath $dir -PathType Container) -and -not $setHas -and (-not $set -or (Test-Path -LiteralPath (Join-Path $dir $key) -PathType Leaf))) { $more[$n] = $dir }
        }
    }
    # (The fork's keyboard and mouse bindings made on the Forks tab, once it has any: only to a
    # program that reads such a file, by each name it reads it by (Set-Runtime). A fork's own script
    # gets it as it gets the folders; the program itself as it gets the switches. What the fork's
    # own switches say of it has the last word. launcher-forks.ps1, "Keyboard and mouse". A file
    # whose name cannot be made is none.)
    $controls = [ordered]@{}
    $bindings = try { "$(Get-ControlsFile $script:forkKey)" } catch { '' }
    if ($bindings -and (Test-Path -LiteralPath $bindings -PathType Leaf)) { foreach ($name in @($script:controlsNames | Where-Object { $_ })) { $controls["$($name)_CONTROLS_FILE"] = $bindings } }
    # (And the file of the part "Controls" of the first tab, once the player changed something there: by
    # PALMLINE_CONTROLS_INI, or <KIN>_CONTROLS_INI. launcher-bindings.ps1, Get-BindingsSwitch.)
    if (Get-Command Get-BindingsSwitch -ErrorAction SilentlyContinue) { $ini = Get-BindingsSwitch; if ($ini) { $controls[$ini.name] = $ini.file } }
    # (And the car radio's settings of the part "Radio", each only where it is not the runtime's default:
    # launcher-radio.ps1, Get-RadioSwitches.)
    if (Get-Command Get-RadioSwitches -ErrorAction SilentlyContinue) { $radio = Get-RadioSwitches; foreach ($k in $radio.Keys) { $controls[$k] = $radio[$k] } }
    foreach ($k in $controls.Keys) { if ($script) { if (-not $extra.Contains($k)) { $pre += "`$env:$k = $(Get-Quoted $controls[$k]); " } } else { $more[$k] = $controls[$k] } }
    # (To Palmline by its own names: Convert-Switches. What the fork's own switches say stays as typed.)
    $more = Convert-Switches $more
    # (Frame generation is said off too where none is chosen, as the upscaler is: a runtime of larp's
    # family never takes it by itself then.)
    if ($script:kin -and -not $script -and -not $plan.frameGen -and (Test-KinHas 'VICTORY_FRAMEGEN')) { $more[(Get-KinName 'VICTORY_FRAMEGEN')] = 'off' }
    foreach ($k in $extra.Keys) { $more[$k] = $extra[$k] }
    @{ plan = $plan; more = $more; said = $said; pre = $pre }
}
function Get-StartCommand {
    if (-not $script:victory) { return '' }
    $sw = Get-StartSwitches
    $plan = $sw.plan; $more = $sw.more; $said = $sw.said
    $table = { param($m) '@{ ' + (@($m.Keys | ForEach-Object { "$_ = $(Get-Quoted $m[$_])" }) -join '; ') + ' }' }
    $has = { param($name) $script:starterHas -contains $name }
    $paths = Get-PathSettings
    # (And the file of the start settings shared with Palmline's in-game menu, as a folder is: by
    # its variable, whichever way the switches go. launcher-startfile.ps1.)
    if (Get-Command Get-StartFile -ErrorAction SilentlyContinue) { $shared = Get-StartFile; if ($shared) { $paths['PALMLINE_START_SETTINGS'] = $shared } }
    # (One start without mods, where that switch on the Mods tab is on: launcher-mods.ps1, Set-ModsOnce.)
    if ($script:modsOnce -and (Get-Command Get-ModsTarget -ErrorAction SilentlyContinue) -and (Get-ModsTarget)) { $paths['PALMLINE_NO_MODS'] = '1' }
    $a = (@($paths.Keys | ForEach-Object { "`$env:$_ = $(Get-Quoted $paths[$_])" }) -join '; ')
    if ($a) { $a += '; ' }
    $a += $sw.pre
    $script = $script:starter -ne 'direct'
    $typed = @(Split-Arguments $script:fork.args)
    if ($script) {
        # (The title's executable, or its folder where the script takes that; the switches as variables
        # of the process where it has no -More to be given them by.)
        if ($more.Count -and -not (& $has 'More')) { foreach ($k in $more.Keys) { $a += "`$env:$k = $(Get-Quoted $more[$k]); " } }
        $exeGiven = if ($script:starterExeFolder -and "$($config.exe)") { Split-Path "$($config.exe)" } else { "$($config.exe)" }
        $a += "& $(Get-Quoted $script:starterFile) -$($script:starterExeParam) $(Get-Quoted $exeGiven)"
        # (The build that is there, where the script would take another by itself.)
        if ((& $has 'Build') -and $script:victory -match '\\target\\(diag|release)\\[^\\]+\.exe$') { $a += " -Build $($matches[1])" }
        if ($plan.seriesS) { if (& $has 'SeriesS') { $a += ' -SeriesS' } elseif (& $has 'Console') { $a += ' -Console series-s' } }
        if ($config.safe -and (& $has 'Safe')) { $a += ' -Safe' }
        $a += $said
        if ($typed.Count) { $a += ' ' + (Get-ScriptArguments $typed) }
        if ($more.Count -and (& $has 'More')) { $a += ' -More ' + (& $table $more) }
    } else {
        # What the program is given, piece by piece (`$list`), and each piece as it stands in the
        # line (`$shown`: the launcher's own words bare, every other text in single quotes).
        # (What the fork's own start script would have given it besides, below everything set here: Set-Runtime.)
        foreach ($k in @($script:startEnv.Keys)) { if (-not $more.Contains($k) -and -not $paths.Contains($k)) { $more[$k] = $script:startEnv[$k] } }
        $list = New-Object Collections.Generic.List[string]; $shown = New-Object Collections.Generic.List[string]
        $own = { param($word) $list.Add("$word"); $shown.Add("$word") }
        $text = { param($word) $list.Add("$word"); $shown.Add((Get-Quoted $word)) }
        if ($script:verb) { & $own $script:verb }
        if (-not $script:verb -or $script:verbHas.exe) { & $text $config.exe }
        if ($script:verbHas.execute) { & $own '--execute' }
        if ($plan.seriesS -and $script:verbHas.console) { & $own '--console'; & $own 'series-s' }
        elseif ($script:verbHas.consoleX) { & $own '--console'; & $own 'series-x' }
        # (A `play` that has flags of its own for what the window sets (the output, DLSS, frame
        # generation, the frame cap, Series S: the upstream's NVIDIA line and its forks) is given
        # those, and the same switches are not passed besides.)
        if ($script:verb -eq 'play' -and @($script:verbFlags).Count) {
            $fl = @($script:verbFlags); $drop = @()
            $res = @{ '3840x2160' = '4k'; '2560x1440' = '1440' }["$($plan.output)"]
            if ($fl -contains '--series-s' -and $plan.seriesS -and -not $script:verbHas.console) { & $own '--series-s' }
            if ($fl -contains '--res' -and $res -and -not $plan.seriesS) { & $own '--res'; & $own $res; $drop += 'OUTPUT' }
            if ($fl -contains '--dlss' -and $plan.dlss -and -not $script:kin) { & $own '--dlss'; & $own "$($plan.dlss)"; $drop += 'DLSS', 'DLSS_MODE' }
            if ($fl -contains '--framegen' -and $plan.frameGen -and -not $script:kin) { & $own '--framegen'; & $own "$($plan.frameGen)"; $drop += 'FRAMEGEN', 'FRAMEGEN_X' }
            $ms = 0.0
            if ($fl -contains '--fps' -and "$($config.frameInterval)" -ne '' -and [double]::TryParse("$($config.frameInterval)", [Globalization.NumberStyles]::Float, $inv, [ref]$ms)) {
                & $own '--fps'; & $own $(if ($ms -gt 0) { ([int][math]::Max(1, [math]::Round(1000 / $ms))).ToString($inv) } else { '1000' }); $drop += 'FRAME_INTERVAL_MS', 'FRAME_INTERVAL_US'
            }
            if ($drop.Count) {
                $gone = @($more.Keys | Where-Object { $n = "$_"; @($drop | Where-Object { $n -cmatch "^[A-Z][A-Z0-9]*_$($_)$" }).Count -and -not (Get-Switches).Contains($n) })
                foreach ($k in $gone) { $more.Remove($k) }
            }
        }
        # (The flags set in "All options" for its start command: a flag alone ('+'), else with its value.)
        $opts = ConvertTo-Table $script:fork.options
        foreach ($k in @($opts.Keys | Sort-Object)) {
            if ("$k" -notmatch '^cli:(--?[A-Za-z0-9][A-Za-z0-9-]*)$' -or "$($opts[$k])".Trim() -eq '') { continue }
            & $own $matches[1]; if ("$($opts[$k])".Trim() -ne '+') { & $text "$($opts[$k])".Trim() }
        }
        if (Test-PlayStyle) { foreach ($k in $more.Keys) { & $own '--set'; & $text "$k=$($more[$k])" } }
        else { foreach ($k in $more.Keys) { $a += "`$env:$k = $(Get-Quoted $more[$k]); " } }
        foreach ($piece in $typed) { & $text $piece }
        $a += "Set-Location -LiteralPath $(Get-Quoted $script:root); "
        # (Windows PowerShell passes a piece on wrongly that is empty, has a double quote in it, or
        # has a blank in it and a backslash at its end: with such a piece the program is started
        # with its command line written out here, by Windows' own rules: Get-Argument. A program
        # without a console is started so too: run by & it would not pass its code on.)
        # (Started by Start-Process, given that line as one text, which Windows PowerShell passes on
        # as it is; waited for by its process, and its code passed on. Only cmdlets and properties
        # are used: the line also runs in a PowerShell in Constrained Language Mode (AppLocker,
        # Windows Defender Application Control), which refuses New-Object and the methods of
        # .NET's types. Its working folder is given as Start-Process reads one: Get-Literal.)
        if ($script:windowed -or @($list | Where-Object { $_ -eq '' -or $_.Contains('"') -or ($_ -match '\s' -and $_.EndsWith('\')) }).Count) {
            $line = @($list | ForEach-Object { Get-Argument $_ }) -join ' '
            $a += "`$p = Start-Process -FilePath $(Get-Quoted $script:victory)$(if ($line) { " -ArgumentList $(Get-Quoted $line)" }) -WorkingDirectory $(Get-Quoted (Get-Literal $script:root)) -NoNewWindow -PassThru; if (`$p) { `$null = `$p.Handle; Wait-Process -InputObject `$p; `$global:LASTEXITCODE = `$p.ExitCode }"
        } else { $a += "& $(Get-Quoted $script:victory) $($shown -join ' ')".TrimEnd() }
    }
    $a
}
# The whole line as powershell.exe is given it for a start. It is given an end that passes on
# the code its last program ended with, the runtime's: PowerShell itself would say no more of it
# than 0 or 1. And a beginning that goes to the fork's folder: started in a folder with [ or ] in
# its name, PowerShell goes to its own instead.
# A start in which no program ran at all (PowerShell refused the line, or a start script returned
# before it ran one) leaves no code: $LASTEXITCODE, emptied first, is still empty then, and the
# line ends with a code of its own, $script:notStartedCode (the letters LNST), not with 0, which
# would read as a session that went well. Complete-Session says it as a start that did not happen.
$script:notStartedCode = 1280201556
function Get-StartLine($a) { "Set-Location -LiteralPath $(Get-Quoted $script:root); `$global:LASTEXITCODE = `$null; $a; if (`$null -eq `$global:LASTEXITCODE) { exit $($script:notStartedCode) }; exit `$LASTEXITCODE" }
# The settings a session's frame rates are kept by: those that change what the title has to do.
function Get-RunSet {
    $set = @{}
    foreach ($k in 'profile', 'output', 'renderScale', 'upscaler', 'frameInterval', 'windowMax', 'rayTracing', 'panel', 'safe', 'ambient', 'ambientAir', 'hostUpscaler', 'dlss', 'frameGen', 'frameGenerator', 'reflex', 'dlssPreset', 'threadPriority', 'lossless', 'adapter') { $set[$k] = $config[$k] }
    # (Native 16-bit shaders as they ran: chosen, and the program had them; `shader32` where the
    # program had them and they were turned off.)
    $set.native16 = [bool]$config.native16 -and (Test-Native16)
    if ((-not $config.native16) -and (Test-Native16)) { $set.shader32 = $true }
    $opts = ConvertTo-Table $script:fork.options
    $optText = (@($opts.Keys | Sort-Object | Where-Object { "$($opts[$_])".Trim() -ne '' } | ForEach-Object { "$($_ -replace '^(env|cli):', '')=$($opts[$_])" }) -join ' ')
    $set.switches = (@("$($script:fork.args)".Trim(), "$($script:fork.switches)".Trim(), $optText) | Where-Object { $_ }) -join '  '; $set.log = $false
    $set
}
function Get-RunKey($set) {
    $lit = if ($set.rayTracing) { 'rt' } else { "$($set.ambient)/$($set.ambientAir)" }
    $key = @($set.profile, $set.output, $set.renderScale, $set.upscaler, $set.frameInterval, $lit, $(if ($set.safe) { 'safe' } else { '' }), $(if ($set.hostUpscaler) { "$($set.hostUpscaler):$($set.dlss)" } else { $set.dlss }), $set.frameGen, $set.switches) -join '|'
    # (The frame generator, Reflex and the DLSS model only where one is chosen: the keys of runs
    # from before them stay what they were.)
    if ("$($set.frameGenerator)$($set.reflex)$($set.dlssPreset)") { $key += "|$($set.frameGenerator)/$($set.reflex)/$($set.dlssPreset)" }
    if ("$($set.threadPriority)") { $key += "|prio:$($set.threadPriority)" }
    # (Native 16-bit shaders: '|n16' where on, '|f32' where the program had them and they were turned
    # off; runs of programs without them keep the keys they had.)
    if ($set.native16 -eq $true) { $key += '|n16' } elseif ($set.shader32 -eq $true) { $key += '|f32' }
    $key
}
# The summary of settings kept with a run, in the language shown now.
# (What the runtime changed by itself, kept with a session: its own Safe Mode, and frame generation
# it turned off in it (Complete-Session, Read-SafeLine). Said by Get-Summary through
# $script:ranAs, never put into the settings.)
$script:ranAs = $null
function Get-SummaryOf($set) {
    $now = @{}
    foreach ($k in @($set.Keys)) { if ($k -notin 'switches', 'safeBy', 'safeWhy', 'fgOff', 'shader32') { $now[$k] = $config[$k]; $config[$k] = $set[$k] } }
    # (A run from before native 16-bit shaders ran without them.)
    if (@($set.Keys) -notcontains 'native16') { $now.native16 = $config.native16; $config.native16 = $false }
    $script:ranAs = if ("$($set.safeBy)" -eq 'runtime') { @{ safeBy = 'runtime'; fgOff = [bool]$set.fgOff } }
    try { $text = Get-Summary } finally { foreach ($k in $now.Keys) { $config[$k] = $now[$k] }; $script:ranAs = $null }
    if ($set.switches) { $text += "  ·  $($set.switches)" }
    $text
}
function Get-Summary {
    # (A research toolkit is not started from here: nothing else is said of a start.)
    if ($script:research) { return "⚠ $(T 'sumResearch')" }
    $plan = Get-Plan; $x = { param($size) $size.Replace('x', '×') }
    # (The console is said where the project can be told one.)
    $parts = @($(if ($plan.seriesS -and $plan.console) { 'Series S' } elseif ($script:victory -and $script:kind -ne 'victory' -and -not $plan.console) { "$($script:procName).exe" } else { 'Series X' }))
    # (The sizes are said of a fork that takes them from here; another one has its own.)
    if ($plan.sizes) {
        $parts += (& $x $plan.output), (T 'drawn' @(& $x $plan.drawn))
        # (One upscaler is said: the game's own where none of the runtime's (or DLSS) takes its place.)
        if (-not $plan.host -and -not ($plan.dlss -and -not $script:kin)) { $parts += $(if ($plan.upscaler -eq 7) { 'FidelityFX' } else { T 'sumUpscaler' }) }
    }
    if ($plan.host) { $parts += T 'sumHost' @(((@((Get-ChipLabel 'hostUpscaler' $plan.host)) + @(if ($plan.dlss) { Get-ChipLabel 'dlss' $plan.dlss })) -join ' ')) }
    elseif ($plan.dlss -and -not $script:kin) { $parts += T 'sumDlss' @((Get-ChipLabel 'dlss' $plan.dlss)) }
    if ($plan.frameGen) { $parts += $(if ($script:ranAs -and $script:ranAs.fgOff) { T 'sumFgOffSafe' } else { T 'sumFg' @($plan.frameGen) }) }
    if ($config.lossless) { $parts += 'Lossless Scaling' }
    if ($config.pad) { $parts += T 'sumPad' }
    # (The title's own pace is said of the fork this was made in; another one may set its own.)
    if ($config.frameInterval -and ((-not $script:victory) -or (Test-Row 'frameInterval')) -and (Test-Same $config.frameInterval '0')) { $parts += T 'sumUncapped' }
    elseif ($config.frameInterval -and ((-not $script:victory) -or (Test-Row 'frameInterval'))) { $parts += T 'sumUpTo' @([int][math]::Round(1000 / [math]::Max(1.0, [double]::Parse($config.frameInterval, $inv)))) }
    elseif ((-not $script:victory) -or $script:ours) { $parts += T 'sum30' }
    if ((-not $script:victory) -or $script:knows.VICTORY_WINDOW_MAX) { $parts += T 'sumWindow' @(& $x $plan.window) }
    # (The light is said of a project that can be told about it.)
    if ($plan.rayTracing) { $parts += T 'sumRtOn' }
    elseif ((-not $script:victory) -or $script:knows.VICTORY_AMBIENT -or $script:knows.VICTORY_BVH_BUILDER -or ($script:starterHas -contains 'RayTracing')) {
        $parts += $(if ($script:victory -and -not $script:knows.VICTORY_AMBIENT) { T 'sumRtOffPlain' } elseif (Test-Same $config.ambient '0') { T 'sumRtOffDark' } else { T 'sumRtOff' @(Format-Decimal $config.ambient) })
    }
    if ($config.adapter -and ((-not $script:victory) -or (Get-AdapterSwitch))) { $parts += T 'sumCard' @("$($config.adapter)") }
    if (-not $config.panel) { $parts += T 'sumNoPanel' }
    if ($config.safe) { $parts += T 'sumSafe' } elseif ($script:ranAs -and $script:ranAs.safeBy -eq 'runtime') { $parts += T 'sumSafeRuntime' }
    if ($plan.native16) { $parts += T 'sumNative16' } elseif ($plan.native16Off) { $parts += T 'sumShader32' }
    if ($config.log) { $parts += T 'sumLog' }
    # (Which start is used: the program itself or the fork's own script; a research toolkit none.)
    if ($script:victory) { $parts += T 'sumStart' @($(if ($script:starter -ne 'direct') { Get-StarterName } else { "$($script:procName).exe $($script:verb)".Trim() })) }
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
    # (The upscaler's list shows the entry the two settings come to: the game's pick as the game will
    # take it, which follows the console and the output size where nothing else is chosen.)
    $script:scalerShown = Get-ScalerEntry; Set-Choice 'scaler' $script:scalerShown
    Set-Row 'scaler' $true $(if ($script:scalerShown -eq 'fidelity' -and $config.upscaler -eq '7' -and $plan.seriesS -and $plan.output -ne '1920x1080') { T 'noteFidelityS' } else { '' })
    Set-Row 'frameInterval' $true ''
    Set-Row 'windowMax' $true $(if ($plan.window -ne $plan.windowChosen) { T 'noteWindowFit' @(& $x $plan.window) } else { '' })
    Set-Row 'dlss' $true ''
    Set-Row 'frameGen' $true ''
    foreach ($k in 'frameGenerator', 'reflex', 'dlssPreset') { Set-Row $k $true '' }
    # (What the card and the runtime's files allow of its upscalers and generated frames.)
    Show-UpscaleOffer $plan
    # (The threads' priorities: what "Automatic" comes to here.)
    Set-Row 'threadPriority' $true $(if ($config.threadPriority) { '' } elseif ($plan.prio) { T 'prioHereOn' } else { T 'prioHereOff' })
    # (The light's rows say what runs: with ray tracing chosen but not to be had in this fork, the
    # substitute light does, and they can be set.)
    $lit = -not $plan.rayTracing
    # (The box only says it: on without ray tracing, off with it; neither can be chosen.)
    if ($ui.Lit) { $ui.Lit.IsChecked = $lit; $ui.Lit.IsEnabled = $false; $ui.Lit.Opacity = 0.75; $ui.Lit.Content = T 'lit'; $ui.Lit.Tag = $(if ($lit) { T 'litTagOn' } else { T 'litTagOff' }) }
    Set-Row 'ambient' $lit $(if (-not $lit) { T 'noteNoRt' } elseif ($config.rayTracing) { T 'noteRtNotHere' } elseif (Test-Same $config.ambient '0.8') { T 'noteAsBefore' } else { '' })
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
    $can = @{ Safe = ($script:starterHas -contains 'Safe') -or ($script:kin -and $script:starter -eq 'direct' -and (Test-KinHas 'VICTORY_SAFE')); Rt = (($script:starterHas -contains 'RayTracing') -or [bool]$script:knows.VICTORY_BVH_BUILDER); Panel = [bool]$script:knows.VICTORY_PANEL }
    foreach ($n in $can.Keys) {
        $on = $can[$n] -or -not $script:victory
        $ui[$n].IsEnabled = $on; $ui[$n].Opacity = $(if ($on) { 1 } else { 0.5 }); $ui[$n].ToolTip = $(if ($on) { $null } else { T 'noSwitch' })
    }
    # (Native 16-bit shaders: only with Palmline whose program has them; else not shown at all.)
    if ($ui.Native16) { $ui.Native16.Visibility = $(if (Test-Native16) { 'Visible' } else { 'Collapsed' }); $ui.Native16.IsChecked = [bool]$config.native16 }
    # (The game's start, as the runtime chosen has it: launcher-saves.ps1, read in after this.)
    if ($ui.SkipIntro -and (Get-Command Show-Startup -ErrorAction SilentlyContinue)) { Show-Startup }
}

# The runtime's files of the driver's shader cache: those a warm-up wrote (their names share the
# digits the driver gives the executable).
$driverCache = Join-Path $env:LOCALAPPDATA 'NVIDIA\DXCache'
function Get-DriverFiles {
    if (-not $script:fork.driverCache -or -not (Test-Path -LiteralPath $driverCache)) { return @() }
    @(Get-ChildItem -LiteralPath $driverCache -File -Filter '*.nvph' | Where-Object { $_.Name -match ('^[0-9a-f]{4}' + [regex]::Escape($script:fork.driverCache)) })
}
function Find-DriverId([datetime]$since) {
    if (-not (Test-Path -LiteralPath $driverCache)) { return }
    $ids = Get-ChildItem -LiteralPath $driverCache -File -Filter '*.nvph' | Where-Object { $_.LastWriteTime -ge $since -and $_.Name -match '^[0-9a-f]{4}([0-9a-f]{11})[0-9a-f]\.nvph$' } |
        ForEach-Object { $_.Name.Substring(4, 11) } | Group-Object | Sort-Object Count -Descending
    if ($ids) { $script:fork.driverCache = $ids[0].Name; Save-Config }
}

# The folder of the game chosen ('' while there is none).
function Get-Game {
    $exe = "$($ui.Exe.Text)".Trim()
    if ($exe -and (Test-Path -LiteralPath $exe -PathType Leaf)) { Split-Path -LiteralPath $exe } else { '' }
}
# Whether there is a game to work on (said in the lines if not). A folder that is not the game's
# (Get-GameFolderCheck) is said too, and where a person uses the window, asked about: another
# folder can be chosen, and nothing is translated or started with this one.
function Test-Game {
    if (-not (Get-Game)) { Say (T 'notFound' @("$($ui.Exe.Text)".Trim())); return $false }
    $c = Get-GameFolderCheck $ui.Exe.Text
    if ($c.ok) { return $true }
    Say "✗ $(Get-GameFolderText $c) $(Get-GameFolderWant $c)"
    if (-not ($Prepare -or $Verify -or $MakeList -or $Start -or $Run -or $Poke -or $Shot -or $Install)) { $null = Show-GameFolderAsk $c }
    $false
}
# ---- Whether the folder chosen is the game's ----
# The game's folder holds its program, game_scarlett_master.exe (the executable the lists of
# checksums name, checksums\*.txt, and the one the game-version check hashes: launcher-pc.ps1),
# and its packages, the .rpf files, appdata0.rpf among them (the first a start mounts). Players
# gave the folder of Palmline's own package in its place (unpacked as the game's folder, or in a
# folder beside another program), and palmline.exe itself as the title: the translation then
# found none of the game's shaders. Such a folder is refused where it is chosen or found, said
# where it was typed, and refused again before a step of the preparation or a start. Players also
# chose the launcher's own program as the game, and the program of another game: such a file is
# refused by its name (a runtime's or a launcher's, Get-RuntimeNames), and any file other than
# the game's program that lies in the launcher's own folder or a runtime's (Get-OwnFolders). What
# comes back: `ok`, or `why` not (runtime: a runtime's or a launcher's program chosen as the
# title; own: another file of the launcher's folder or a runtime's, `own` saying which; package: a
# folder with a runtime's program and without the game's; noExe: without the game's program;
# noRpf: with it, but without its packages), the `folder`, the `file` chosen, the `runtime` found
# and what else was `found` in the folder (its first names). Only names are looked at; nothing is
# read or written. A folder that cannot be looked into is not refused.
$script:gameProgram = 'game_scarlett_master.exe'; $script:gameArchive = 'appdata0.rpf'
$script:runtimePrograms = @('palmline.exe', 'victory.exe', 'larp.exe', 'VIctory-Launcher.exe', 'Palmline-Launcher.exe')
# The names of the programs that are never the game: those above, and the programs of the forks
# this launcher knows (each fork's record keeps its program's path) and of the one in use.
function Get-RuntimeNames {
    $files = @("$($script:victory)") + @(try { @($config.forks.Values) | ForEach-Object { "$($_.programFile)" } } catch { })
    @($script:runtimePrograms) + @($files | Where-Object { $_ } | ForEach-Object { [IO.Path]::GetFileName($_) } | Where-Object { $_ -and $_ -ine $script:gameProgram }) | Select-Object -Unique
}
# The folders that are never the game's: the launcher's own (`what` launcher) and each runtime's
# this launcher knows (`what` runtime: the fork's folder, and the folder of its program).
function Get-OwnFolders {
    $out = @(@{ dir = "$PSScriptRoot"; what = 'launcher' })
    $dirs = @("$($script:root)") + @(if ("$($script:victory)") { Split-Path "$($script:victory)" })
    foreach ($f in @(try { @($config.forks.Values) } catch { })) { $dirs += "$($f.dir)"; if ("$($f.programFile)") { $dirs += Split-Path "$($f.programFile)" } }
    foreach ($d in $dirs) { if ("$d".Trim()) { $out += @{ dir = "$d".Trim(); what = 'runtime' } } }
    $out
}
function Get-GameFolderCheck([string]$path) {
    $c = @{ ok = $false; why = 'none'; folder = ''; file = ''; runtime = ''; own = ''; found = @(); more = 0 }
    $path = "$path".Trim()
    try {
        if (-not $path) { return $c }
        if (Test-Path -LiteralPath $path -PathType Leaf) { $c.folder = Split-Path -LiteralPath $path; $c.file = [IO.Path]::GetFileName($path) }
        elseif (Test-Path -LiteralPath $path -PathType Container) { $c.folder = $path }
        else { return $c }
        $has = { param($name) [IO.File]::Exists((Join-Path $c.folder $name)) }
        $here = $c.folder.TrimEnd('\')
        $own = if ($c.file -and $c.file -ine $script:gameProgram) { @(Get-OwnFolders | Where-Object { [string]::Equals($_.dir.TrimEnd('\'), $here, [StringComparison]::OrdinalIgnoreCase) }) | Select-Object -First 1 }
        if ($c.file -and @(Get-RuntimeNames | Where-Object { $_ -ieq $c.file }).Count) { $c.why = 'runtime'; $c.runtime = $c.file }
        elseif ($own) { $c.why = 'own'; $c.own = $own.what }
        elseif (-not (& $has $script:gameProgram)) {
            $c.runtime = "$(@($script:runtimePrograms | Where-Object { & $has $_ }) | Select-Object -First 1)"
            $c.why = if ($c.runtime) { 'package' } else { 'noExe' }
        }
        elseif (-not (& $has $script:gameArchive)) { $c.why = 'noRpf' }
        else { $c.ok = $true; $c.why = '' }
        if (-not $c.ok -and $c.why -notin 'runtime', 'own') {
            # (What lies there, folders with a \ behind them: the first eight by name.)
            $names = @(Get-ChildItem -LiteralPath $c.folder -Force -ErrorAction SilentlyContinue | Select-Object -First 400 | Sort-Object Name | ForEach-Object { if ($_.PSIsContainer) { "$($_.Name)\" } else { $_.Name } })
            $c.found = @($names | Select-Object -First 8); $c.more = [math]::Max(0, $names.Count - 8)
        }
    } catch { $c.ok = $true; $c.why = '' }
    $c
}
# What a check that refused the folder found, in a sentence.
function Get-GameFolderText($c) {
    switch ("$($c.why)") {
        'runtime' { T 'gameBadRuntime' @($c.file, (Join-Path $c.folder $c.file)) }
        'own' { T $(if ($c.own -eq 'launcher') { 'gameBadOwnLauncher' } else { 'gameBadOwnRuntime' }) @($c.file, $c.folder) }
        'package' { T 'gameBadPackage' @($c.folder, $c.runtime) }
        'noExe' { T 'gameBadNoExe' @($c.folder, $(if (@($c.found).Count) { (@($c.found) -join ', ') + $(if ($c.more) { ' ' + (T 'gameBadMore' @($c.more)) }) } else { T 'gameBadNothing' })) }
        'noRpf' { T 'gameBadNoRpf' @($c.folder) }
        default { T 'notFound' @($(if ($c.file) { Join-Path $c.folder $c.file } else { "$($c.folder)" })) }
    }
}
# What is expected in its place: of a file that is not the game, that file of the game's folder;
# else the game's folder.
function Test-GameNotFile($c) { "$($c.why)" -in 'runtime', 'own' }
function Get-GameFolderWant($c) { if (Test-GameNotFile $c) { T 'gameNotGame' } else { T 'gameBadWant' } }
# The question where a folder was refused: what was found and what is expected; "Choose another
# folder" opens the choice of the game (Select-GameFile). There is no "start anyway". `$chosen`:
# asked as the choice is made (it is not taken). With `$shot`, rendered to that file.
function Show-GameFolderAsk($c, [switch]$Chosen, [string]$shot = '') {
    $text = "$(Get-GameFolderText $c)`n`n$(Get-GameFolderWant $c)$(if ($Chosen) { ' ' + (T 'gameBadNotTaken') })"
    $answer = Show-Ask $(if (Test-GameNotFile $c) { T 'gameNotGameTitle' } else { T 'gameBadTitle' }) $text (T 'gameBadYes') (T 'askNo') $shot
    if (-not $shot -and $answer -eq $true -and -not $Chosen) { $null = Select-GameFile }
    $answer -eq $true
}
# The game's executable chosen in Windows' file dialog: taken where its folder is the game's, else
# said and asked about, and the dialog opened again where another one is to be chosen.
function Select-GameFile {
    $from = "$($ui.Exe.Text)".Trim()
    while ($true) {
        $d = New-Object System.Windows.Forms.OpenFileDialog
        $d.Filter = T 'pickExeFilter'; $d.Title = T 'pickExe'; $d.FileName = $script:gameProgram
        $dir = try { if ($from -and (Test-Path -LiteralPath $from -PathType Leaf)) { Split-Path -LiteralPath $from } elseif ($from -and (Test-Path -LiteralPath $from -PathType Container)) { $from } else { '' } } catch { '' }
        if ($dir) { $d.InitialDirectory = $dir }
        if ($d.ShowDialog() -ne 'OK') { return }
        $c = Get-GameFolderCheck $d.FileName
        if ($c.ok) { $ui.Exe.Text = $d.FileName; Update-Form; Save-Config; return }
        Say "✗ $(Get-GameFolderText $c) $(Get-GameFolderWant $c) $(T 'gameBadNotTaken')"
        if (-not (Show-GameFolderAsk $c -Chosen)) { return }
        $from = $d.FileName
    }
}
# ---- MicrosoftGame.config beside the file chosen, before a start ----
# The game's folder holds MicrosoftGame.config beside its program (the list of checksums names
# it); the runtime reads the title's id from it. Where none lies beside the file chosen, that file
# is mostly not the game (another game's program, or the game's program without its folder), and
# the start ends within seconds: said under the game's path (Show-Game) and asked about before a
# start, with "Start anyway", which is kept for that file (gameConfigAnyway: its path, size and
# time) so that it is not asked again. The quick check of the game's files then leaves that file
# out (launcher-gamefiles.ps1, Confirm-GameFiles): it was asked about here.
function Test-GameConfigNone([string]$exe) {
    try { (Test-Path -LiteralPath $exe -PathType Leaf) -and -not [IO.File]::Exists((Join-Path (Split-Path -LiteralPath $exe) 'MicrosoftGame.config')) } catch { $false }
}
function Get-GameFileId([string]$exe) { $f = Get-Item -LiteralPath $exe; '{0}|{1}|{2}' -f $f.FullName.ToLowerInvariant(), $f.Length, $f.LastWriteTimeUtc.Ticks }
# Before a start (Start-Play, Start-Title). $true: go on. With `$shot`, the question rendered to that file.
function Confirm-GameConfig([string]$shot = '') {
    $exe = "$($config.exe)".Trim()
    $id = ''
    if (-not $shot) {
        if (-not (Test-GameConfigNone $exe)) { return $true }
        $id = try { Get-GameFileId $exe } catch { '' }
        if (-not $id -or "$($config.gameConfigAnyway)" -eq $id) { return $true }
    }
    $name = if ($exe) { Split-Path $exe -Leaf } else { $script:gameProgram }
    $yes = Show-Ask (T 'configTitle') (T 'configAsk' @($name, "`n`n")) (T 'configYes') (T 'configNo') $shot
    if ($shot) { return $false }
    if ($yes -ne $true) { Say (T 'configNotStarted'); return $false }
    $config.gameConfigAnyway = $id; Save-Config
    Say (T 'configAnyway')
    $true
}
# ---- The title, as its own MicrosoftGame.config names it ----
# That file lies beside the game's executable and is only ever read: UTF-8, or UTF-16 where it
# begins with that mark. What is read of it: the name the title is shown by (ShellVisuals
# DefaultDisplayName; the Identity's Name where that is none or only points at a resource), its
# version (Identity Version), its id (TitleId; the Identity's Name where there is none) and the
# executables it names (every Executable Name). Comments are left out first; a value is the text
# between the quotes behind `Name="` in `<Tag ...>`, found as text, with XML's own references
# put back, which is how the runtimes read the file themselves.
# (This way of reading it follows XSEmu's launcher, core\GameManifest.cpp and core\Library.cpp:
# see THIRD-PARTY-NOTICES.md.)
function ConvertFrom-XmlText($value) {
    [regex]::Replace("$value", '&(amp|lt|gt|quot|apos|#x[0-9A-Fa-f]{1,6}|#[0-9]{1,7});', {
            param($found)
            $name = $found.Groups[1].Value
            switch -CaseSensitive ($name) { 'amp' { return '&' } 'lt' { return '<' } 'gt' { return '>' } 'quot' { return '"' } 'apos' { return "'" } }
            $n = if ($name.StartsWith('#x')) { [Convert]::ToInt32($name.Substring(2), 16) } else { [int]$name.Substring(1) }
            if ($n -gt 0 -and $n -le 0x10FFFF -and -not ($n -ge 0xD800 -and $n -le 0xDFFF)) { [char]::ConvertFromUtf32($n) } else { $found.Value }
        })
}
# The file's bytes as what they say ($null where they are not such a text).
function ConvertFrom-GameConfig([byte[]]$bytes) {
    $text = $null
    try {
        if ($bytes.Count -ge 2 -and (($bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) -or ($bytes[0] -eq 0xFE -and $bytes[1] -eq 0xFF))) {
            if ($bytes.Count % 2) { return $null }
            $text = (New-Object Text.UnicodeEncoding ($bytes[0] -eq 0xFE), $false, $true).GetString($bytes, 2, $bytes.Count - 2)
        } else {
            $skip = if ($bytes.Count -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) { 3 } else { 0 }
            $text = (New-Object Text.UTF8Encoding $false, $true).GetString($bytes, $skip, $bytes.Count - $skip)
        }
    } catch { return $null }
    $text = [regex]::Replace($text, '(?s)<!--.*?(?:-->|$)', '')
    # (`<Executable` is not `<ExecutableList`, and `Name=` not `DisplayName=`.)
    $values = {
        param($tag, $name)
        foreach ($one in [regex]::Matches($text, '<' + [regex]::Escape($tag) + '(?=[\s/>])([^>]*)>')) {
            $found = [regex]::Match($one.Groups[1].Value, '(?:^|\s)' + [regex]::Escape($name) + '="([^"]*)"')
            if ($found.Success) { ConvertFrom-XmlText $found.Groups[1].Value }
        }
    }
    $first = { param($tag, $name) "$(@(& $values $tag $name) | Select-Object -First 1)".Trim() }
    $identity = & $first 'Identity' 'Name'
    $shown = & $first 'ShellVisuals' 'DefaultDisplayName'
    if ($shown -like 'ms-resource:*') { $shown = '' }
    $id = [regex]::Match($text, '<TitleId(?:\s[^>]*)?>\s*([^<]*?)\s*</TitleId>').Groups[1].Value
    @{ id = $(if ($id) { ConvertFrom-XmlText $id } else { $identity }); name = $(if ($shown) { $shown } else { $identity }); version = (& $first 'Identity' 'Version')
        executables = @(& $values 'Executable' 'Name' | ForEach-Object { "$_".Trim() } | Where-Object { $_ }) }
}
# What the file in `$folder` says ($null where there is none or it cannot be read). Read once
# per file and its last change.
$script:gameConfig = @{ file = ''; at = [datetime]::MinValue; read = $null }
function Read-GameConfig($folder) {
    try {
        if (-not "$folder" -or -not (Test-Path -LiteralPath $folder -PathType Container)) { return $null }
        $file = Join-Path $folder 'MicrosoftGame.config'
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { return $null }
        $item = Get-Item -LiteralPath $file -Force
        if ($script:gameConfig.file -eq $file -and $script:gameConfig.at -eq $item.LastWriteTimeUtc) { return $script:gameConfig.read }
        # (Such a file is a few thousand signs: one far larger is something else.)
        $read = if ($item.Length -le 4MB) { ConvertFrom-GameConfig ([IO.File]::ReadAllBytes($file)) } else { $null }
        $script:gameConfig = @{ file = $file; at = $item.LastWriteTimeUtc; read = $read }
        $read
    } catch { $null }
}
# What is known of the game chosen (the executable, or a folder typed in its place): its
# `folder`, the `file` chosen, and from MicrosoftGame.config there (`known`) the title's `id`,
# `name` and `version`, the executables it `names`, and whether the file chosen `fits` them.
function Get-GameTitle {
    $t = @{ folder = ''; file = ''; isFolder = $false; known = $false; id = ''; name = ''; version = ''; names = @(); fits = $true }
    $typed = "$($ui.Exe.Text)".Trim()
    try {
        if (-not $typed) { return $t }
        if (Test-Path -LiteralPath $typed -PathType Leaf) { $t.folder = Split-Path -LiteralPath $typed; $t.file = [IO.Path]::GetFileName($typed) }
        elseif (Test-Path -LiteralPath $typed -PathType Container) { $t.folder = $typed; $t.isFolder = $true }
        else { return $t }
    } catch { return $t }
    $read = Read-GameConfig $t.folder
    if (-not $read) { return $t }
    $t.known = $true; $t.id = "$($read.id)"; $t.name = "$($read.name)"; $t.version = "$($read.version)"; $t.names = @($read.executables)
    if ($t.file -and $t.names.Count) { $t.fits = [bool]@($t.names | Where-Object { [string]::Equals("$_".Replace('/', '\').TrimStart('\'), $t.file, [StringComparison]::OrdinalIgnoreCase) }).Count }
    $t
}
# The time played of the title `$id` and when it was played last, from the sessions the history
# holds (each is kept with the title it played: Complete-Session). Nothing is kept of it apart: read
# again, the same entries give the same time, and a session that still runs is not among them.
function Get-TitlePlayed($id) {
    $played = @{ seconds = 0; last = '' }
    if (-not "$id") { return $played }
    foreach ($h in $script:history) {
        $v = @($h.values)
        if ($h.key -ne 'hSession' -or $v.Count -lt 8 -or "$($v[7])" -ne "$id") { continue }
        if ("$($h.at)" -gt $played.last) { $played.last = "$($h.at)" }
        # (Only a time that can be one session's: a file written by hand, or by a launcher from
        # before, may say anything.)
        if (Test-SessionTime $v[1]) { $played.seconds += [int][double]::Parse("$($v[1])", [Globalization.NumberStyles]::Float, $inv) }
    }
    $played
}
# Under the game's path: the title and its version, the time played of it and when last; or,
# in another colour and in its place, that the file chosen is not the one the title's own file names.
function Show-Game {
    if (-not $ui.GameSay) { return }
    $t = Get-GameTitle
    $said = ''; $warn = ''
    if ($t.known) {
        $parts = @(@($t.name, $(if ($t.version) { T 'gameVersion' @($t.version) })) | Where-Object { $_ })
        $played = Get-TitlePlayed $t.id
        if ($played.seconds -gt 0) {
            $parts += T 'gamePlayed' @((Format-Time $played.seconds))
            $when = try { [datetime]::ParseExact($played.last, 'yyyy-MM-dd HH:mm:ss', $inv).ToString((T 'date')) } catch { '' }
            if ($when) { $parts += T 'gameLast' @($when) }
        }
        $said = $parts -join '  ·  '
        if ($t.isFolder) { if ($t.names.Count) { $warn = T 'gameFolder' @($t.names[0]) } }
        elseif (-not $t.fits) { $warn = T 'gameOtherExe' @(($t.names -join ', '), $t.file) }
    }
    # (A file chosen without MicrosoftGame.config beside it: mostly not the game. Asked about before
    # a start, Confirm-GameConfig.)
    if (-not $t.known -and $t.file -and (Test-GameConfigNone (Join-Path $t.folder $t.file))) { $warn = T 'gameNoConfig' @($t.file) }
    # (A folder that is not the game's, typed or kept from before: said before all else.)
    if ($t.folder) { $c = Get-GameFolderCheck $ui.Exe.Text; if (-not $c.ok) { $warn = "⚠ $(Get-GameFolderText $c) $(Get-GameFolderWant $c)" } }
    # (The card has little room: while there is something to put right, that alone is said; the
    # title is then what the mouse is told when it rests there.)
    $ui.GameSay.Text = $said; $ui.GameSay.ToolTip = $(if ($said) { $said } else { $null }); $ui.GameSay.Visibility = $(if ($said -and -not $warn) { 'Visible' } else { 'Collapsed' })
    $ui.GameWarn.Text = $warn; $ui.GameWarn.ToolTip = $(if ($warn -and $said) { $said } else { $null }); $ui.GameWarn.Visibility = $(if ($warn) { 'Visible' } else { 'Collapsed' })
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
# The file the fork's program writes the pipelines down in that a title makes while it is played
# (known-pipelines.bin, with VICTORY_PIPELINE_BOOK=1), and which its `warm --used` builds from:
# in pipelines\ under its cache folder. Known only of a program that has that file's name in it
# (Set-Runtime), and only where the launcher knows the cache folder: the one it gives a fork it
# downloaded, or the one named by VICTORY_CACHE_DIR when the launcher was started. A folder of
# the owner's own keeps its cache where its program does by itself: '' then. Of Palmline ''
# too, so that its warm-up is taken to have work: it brings a map of pipelines of its own and
# always keeps its list, so its warm-up always has some.
function Get-PipelineBook {
    if (-not $script:victory -or -not $script:keepsBook -or $script:kin) { return '' }
    $cache = "$((Get-PathSettings).VICTORY_CACHE_DIR)"
    # (A program of another name is told its cache folder by a name of its own: that one first.)
    foreach ($name in @($script:folderNames | Where-Object { $_ -and $_ -ne 'VICTORY' })) { if (-not $cache) { $cache = "$($script:folderWas["${name}_CACHE_DIR"])".Trim() } }
    if (-not $cache) { $cache = "$($script:cacheWas)" }
    if (-not $cache) { return '' }
    Join-Path $cache 'pipelines\known-pipelines.bin'
}
# Whether a session has written pipelines down yet ($null where the launcher cannot know).
function Test-PipelineBook {
    $file = Get-PipelineBook
    if (-not $file) { return $null }
    try { (Test-Path -LiteralPath $file -PathType Leaf) -and (Get-Item -LiteralPath $file -Force).Length -gt 0 } catch { $null }
}
# (What a preparation was made with, as one text: kept with the fork, so that a preparation made
# with other switches counts as not made.)
# (Native 16-bit shaders change the shaders Palmline translates: a preparation with them on
# ('|native16') is not one with them off ('|f32'), and the other way round. With a program without
# them the key is what it was before the setting.)
function Get-PreparedKey {
    $s = Get-StarterSettings; $key = @($s.Keys | Sort-Object | ForEach-Object { "$_=$($s[$_])" }) -join ';'
    if (Test-Native16) { $key += $(if ([bool]$config.native16) { '|native16' } else { '|f32' }) }
    $key
}
# Files in the fork's folder that hold settings of its own (lines `VICTORY_X = value`): a fork
# with a menu of its own may keep there what was chosen in it, and take that over what it is
# started with.
function Get-OwnSettings {
    if (-not $script:root -or -not (Test-Path -LiteralPath $script:root)) { return @() }
    @(Get-ChildItem -LiteralPath $script:root -File -Filter '*.txt' -ErrorAction SilentlyContinue | Where-Object { $_.Length -lt 262144 } | Where-Object {
        try { [bool](Select-String -LiteralPath $_.FullName -Pattern '^\s*VICTORY_[A-Z0-9_]+\s*=' -List -ErrorAction Stop) } catch { $false }
    } | ForEach-Object { $_.Name })
}
# ---- The network: whether Windows Firewall keeps a fork's program off it ----
# Only read here, which needs no rights (the firewall's own object, HNetCfg.FwPolicy2). A program
# counts as blocked if there is a rule for incoming and one for outgoing connections that is on,
# blocks, holds in every profile, is not narrowed to some ports, addresses or kinds of
# connection, and names this very file (compared without regard to case); and if the firewall is
# on for the networks the computer is in. `ours`: how many rules on that file are this
# launcher's own, by what their names begin with. Those are made and removed by
# launcher-firewall.ps1, with an administrator's rights, when a button with the fork's settings
# is pressed (Start-NetChange): nothing here asks for those rights by itself, and a start never
# needs the block.
# The look runs beside the window (a runspace: the firewall's list is long), once a program and
# again when it is two minutes old. `$policy` stands in for the firewall where the look is tried.
# (Which rules count follows the Whiplash Launcher's lib\Machine.ps1, (c) 2026 JordanFromIT, MIT:
# see THIRD-PARTY-NOTICES.md.)
$script:netPrefix = 'VIctory-Launcher block'
$script:netWork = {
    param($exe, $prefix, $policy)
    $found = @{ exe = "$exe"; in = $false; out = $false; on = $true; ours = 0; error = '' }
    try {
        # (The file as Windows writes its path whole, which is how a rule names it.)
        try { $exe = [IO.Path]::GetFullPath("$exe") } catch { }
        if ($null -eq $policy) { $policy = New-Object -ComObject HNetCfg.FwPolicy2 }
        $any = { param($value) "$value".Trim() -in '', '*' }
        # (PowerShell gives nothing where asking for the list fails, as with the firewall's service
        # stopped: it is then asked for once more in a way that says why.)
        $rules = $policy.Rules
        if ($null -eq $rules) { $rules = $policy.GetType().InvokeMember('Rules', [Reflection.BindingFlags]::GetProperty, $null, $policy, $null) }
        if ($null -eq $rules) { throw 'HNetCfg.FwPolicy2.Rules' }
        foreach ($rule in $rules) {
            $program = "$($rule.ApplicationName)"
            if (-not $program -or -not [string]::Equals([Environment]::ExpandEnvironmentVariables($program), "$exe", [StringComparison]::OrdinalIgnoreCase)) { continue }
            # (As launcher-firewall.ps1 knows its own: the words alone, or the words and more behind a blank.)
            if ("$($rule.Name)" -eq "$prefix" -or "$($rule.Name)".StartsWith("$prefix ", [StringComparison]::OrdinalIgnoreCase)) { $found.ours++ }
            # (0: it blocks. 7: the three profiles, domain, private and public. 256: every protocol.)
            if (-not $rule.Enabled -or [int]$rule.Action -ne 0 -or ([int]$rule.Profiles -band 7) -ne 7) { continue }
            if ($null -ne $rule.Protocol -and [int]$rule.Protocol -ne 256) { continue }
            if (-not ((& $any $rule.LocalPorts) -and (& $any $rule.RemotePorts) -and (& $any $rule.LocalAddresses) -and (& $any $rule.RemoteAddresses))) { continue }
            if ("$($rule.InterfaceTypes)" -notin '', 'All' -or "$($rule.serviceName)") { continue }
            if ([int]$rule.Direction -eq 1) { $found.in = $true } elseif ([int]$rule.Direction -eq 2) { $found.out = $true }
        }
        $current = [int]$policy.CurrentProfileTypes
        foreach ($bit in 1, 2, 4) { if (($current -band $bit) -and -not $policy.FirewallEnabled($bit)) { $found.on = $false } }
    } catch {
        $why = $_.Exception; while ($why.InnerException) { $why = $why.InnerException }
        $found.error = "$($why.Message)".Trim()
    }
    $found
}
$script:net = @{}; $script:netLook = $null; $script:netChange = $null; $script:netSay = ''
# What is known of the program `$exe` ($null while nothing is yet). A look is begun where there
# was none, or where the last one is old.
function Get-Net($exe) {
    if (-not "$exe") { return $null }
    $key = "$exe".ToLowerInvariant()
    $known = $script:net[$key]
    if ((-not $known -or $script:clock.Elapsed.TotalSeconds - $known.at -ge 120) -and -not $script:netLook) {
        # (For a picture it is read here and at once: no timer runs that would take it up.)
        if ($Shot) { $known = @{ at = $script:clock.Elapsed.TotalSeconds; found = (& $script:netWork "$exe" $script:netPrefix $null) }; $script:net[$key] = $known }
        # (A printed line is gone before a look would be over.)
        elseif ($keep) {
            try {
                $shell = [powershell]::Create()
                [void]$shell.AddScript($script:netWork.ToString()).AddArgument("$exe").AddArgument($script:netPrefix).AddArgument($null)
                $script:netLook = @{ key = $key; exe = "$exe"; shell = $shell; handle = $shell.BeginInvoke() }
            } catch { }
        }
    }
    if ($known) { $known.found } else { $null }
}
# What a look found, as one line (✓ blocked; ⚠ what looks like a block and is none; ⓘ not blocked).
function Get-NetLine($found) {
    if ($found.error) { return T 'netUnknown' @($found.error) }
    if ($found.in -and $found.out) { return T $(if ($found.on) { 'netBlocked' } else { 'netOff' }) }
    if ($found.in -or $found.out) { return T 'netHalf' @((T $(if ($found.in) { 'netIn' } else { 'netOut' }))) }
    T 'netOpen'
}
# A script of the launcher's own that is run with an administrator's rights, read once: its text
# and the SHA-256 of its bytes. (The text as Windows PowerShell reads such a file: UTF-8 where it
# begins with that mark, else in the system's own code page.)
function Read-OwnScript($name) {
    $bytes = [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot $name))
    $sha = [Security.Cryptography.SHA256]::Create()
    try { $sum = [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-', '').ToLowerInvariant() } finally { $sha.Dispose() }
    $marked = $bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF
    @{ sha256 = $sum; text = $(if ($marked) { (New-Object Text.UTF8Encoding $false).GetString($bytes, 3, $bytes.Length - 3) } else { [Text.Encoding]::Default.GetString($bytes) }) }
}
# What such a script is at the launcher's own start, by its SHA-256 (nothing where it is not
# there or cannot be read): the launcher's folder is one its owner can write to, so a file there
# may be another one by the time a button is pressed. Only what is still the file found here is
# ever run with those rights.
$script:ownSha = @{}
foreach ($name in @('launcher-firewall.ps1')) { try { $script:ownSha[$name] = (Read-OwnScript $name).sha256 } catch { } }
# The text of such a script, to be run with those rights: read once, now, and given only if these
# very bytes have the SHA-256 taken at the start. Else `text` is nothing and `why` says so.
function Get-OwnScript($name) {
    $file = Join-Path $PSScriptRoot $name
    if (-not $script:ownSha[$name]) { return @{ text = ''; why = (T 'notFound' @($file)) } }
    try { $read = Read-OwnScript $name } catch { return @{ text = ''; why = (T 'notFound' @($file)) } }
    if ($read.sha256 -ne $script:ownSha[$name] -or -not "$($read.text)".Trim()) { return @{ text = ''; why = (T 'netChanged' @($name)) } }
    @{ text = $read.text; why = '' }
}
# What is started with an administrator's rights for the block: Windows PowerShell by its whole
# path (`file`), and what it is given (`arguments`). The script's text itself is in the command
# (`command`, passed as -EncodedCommand), run as a block that is given the program's path as a
# text and nothing else: no file's name is passed that could be another file by the time the
# program with the rights reads it. (An `exit` in the text ends that PowerShell with its code.)
function Get-NetStart($text, $exe, [bool]$remove) {
    $command = "& {`r`n$text`r`n} -Exe $(Get-Quoted $exe)$(if ($remove) { ' -Remove' })"
    @{ file = (Join-Path $PSHOME 'powershell.exe'); command = $command
        arguments = '-NoProfile -ExecutionPolicy Bypass -EncodedCommand ' + [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command)) }
}
# The block made or removed (`$remove`): the text of launcher-firewall.ps1 beside this file, run
# with an administrator's rights. Windows asks for them; said no to, nothing is changed. Only
# ever called by the two buttons with a fork's settings. A file that is not the one the launcher
# found at its start is not run, and that is said.
function Start-NetChange($exe, [bool]$remove) {
    if ($script:netChange -or -not "$exe") { return }
    $own = Get-OwnScript 'launcher-firewall.ps1'
    if (-not $own.text) { Say $own.why; return }
    $start = Get-NetStart $own.text "$exe" $remove
    Say (T 'netAsked' @("$exe"))
    try {
        $process = Start-Process -FilePath $start.file -ArgumentList $start.arguments -Verb RunAs -WindowStyle Hidden -PassThru -ErrorAction Stop
        try { $null = $process.Handle } catch { }
        $script:netChange = @{ process = $process; exe = "$exe"; key = "$exe".ToLowerInvariant(); since = $script:clock.Elapsed.TotalSeconds }
    } catch { Say (T 'netRefused' @($_.Exception.Message)) }
    Show-Fork
}
# (Each look of the window's timer.) A change that is over: what holds now is read anew and said.
# A look that is over: kept, and shown where it differs from what was known.
function Step-Net {
    $c = $script:netChange
    if ($c) {
        $over = $true
        try { $over = $c.process.HasExited } catch { }
        # (A program that never says it ended is not waited for longer than two minutes.)
        if ($over -or $script:clock.Elapsed.TotalSeconds - $c.since -gt 120) {
            $script:netChange = $null
            $code = $null
            if ($over) { try { $code = $c.process.ExitCode } catch { } }
            if ($null -ne $code -and $code -ne 0) { Say (T 'netFailed' @($code)) }
            $script:net.Remove($c.key); $script:netSay = $c.key
            $null = Get-Net $c.exe
            Show-Fork
        }
    }
    $l = $script:netLook
    if (-not $l -or -not $l.handle.IsCompleted) { return }
    $script:netLook = $null
    $found = $null
    try { $found = ConvertTo-Table (@($l.shell.EndInvoke($l.handle)) | Select-Object -Last 1) } catch { } finally { $l.shell.Dispose() }
    if (-not $found -or -not $found.ContainsKey('ours')) { $found = @{ exe = $l.exe; in = $false; out = $false; on = $true; ours = 0; error = '?' } }
    $was = $script:net[$l.key]
    $script:net[$l.key] = @{ at = $script:clock.Elapsed.TotalSeconds; found = $found }
    if ($script:netSay -eq $l.key) { $script:netSay = ''; Say (Get-NetLine $found) }
    if (-not $was -or (Get-NetLine $was.found) -ne (Get-NetLine $found) -or [int]$was.found.ours -ne [int]$found.ours) {
        Show-Ready
        if (-not $ui.FDetail.IsKeyboardFocusWithin) { Show-Fork }
    }
}
# (The fork's start script in use, as it lies in its folder: scripts\play-nvidia.ps1.)
function Get-StarterName {
    $file = "$($script:starterFile)"
    if ($file -and $script:root -and $file.StartsWith("$($script:root)\", [StringComparison]::OrdinalIgnoreCase)) { return $file.Substring($script:root.Length + 1) }
    if ($file) { return (Split-Path $file -Leaf) }
    "scripts\$($script:starter).ps1"
}
# The card makers' files the window's choice wants (DLSS: NVIDIA's Streamline; FSR: AMD's FidelityFX;
# XeSS: Intel's) that the fork's checkout does not have, where the fork reads their folder by a switch
# and has a script of its own that fetches them (Set-Runtime, $script:dllDirs). Started without them,
# the title would run without that upscaler.
# Whether DLSS Ray Reconstruction is on in the game's F1 menu: `ray_reconstruction` of the settings.ini
# in the data folder of the save in use (in any section; on, 1, true or yes).
function Test-RayReconstructionOn {
    $data = ''
    try { $data = "$(Get-ProfileData $config.save)" } catch { }
    if (-not $data -or -not [IO.Directory]::Exists($data)) { return $false }
    foreach ($dir in @([IO.Directory]::GetDirectories($data) | Where-Object { [IO.Path]::GetFileName($_) -match '^[0-9A-Fa-f]{8}$' })) {
        $file = Join-Path $dir 'settings.ini'
        if (-not [IO.File]::Exists($file)) { continue }
        try { $lines = [IO.File]::ReadAllLines($file) } catch { continue }
        foreach ($line in $lines) {
            if ($line -match '^\s*ray_reconstruction\s*=\s*([^;#\s]*)') { if ($matches[1].ToLowerInvariant() -in 'on', '1', 'true', 'yes') { return $true } }
        }
    }
    $false
}
function Get-DllMissing {
    if (-not $script:victory -or $script:starter -ne 'direct' -or (-not $script:dllDirs.Count -and -not ($script:kin -and $script:dllPathName))) { return @() }
    $plan = Get-Plan
    $want = @()
    # (DLSS chosen as the upscaler counts even where its file is missing: the plan leaves out an upscaler
    # that cannot run, and so the question below would never come.)
    $dlssWanted = ($plan.dlss -and "$($plan.dlss)" -ne 'off') -or "$($plan.host)" -eq 'dlss' -or "$($config.hostUpscaler)" -eq 'dlss' -or "$($config.frameGenerator)" -eq 'dlss'
    # (A runtime of larp's family takes DLSS through NVIDIA's NGX with the folder of nvngx_dlss.dll alone
    # ($script:dllPathName): Streamline's files are not needed for it, only that DLL, which the launcher
    # finds in games or fetches from NVIDIA (launcher-dlss.ps1). Asked as kind 'dlss' where none is there.)
    $ngx = $script:kin -and $script:dllPathName -and (Get-Command Get-DlssNow -ErrorAction SilentlyContinue)
    $extra = @(if ($dlssWanted -and $ngx) {
            $now = Get-DlssNow 'dlss'
            if (-not $now) { @{ kind = 'dlss'; helper = ''; names = @($script:dllPathName) } }
            # (DLSS Ray Reconstruction turned on in the game's F1 menu needs nvngx_dlssd.dll beside
            # nvngx_dlss.dll; a folder found in a game often has only the upscaler's.)
            elseif (-not $now.rr -and (Test-RayReconstructionOn)) { @{ kind = 'dlss'; helper = ''; names = @('nvngx_dlssd.dll'); rr = $true } }
        })
    if ($dlssWanted -and -not $ngx) { $want += 'streamline' }
    if ("$($plan.host)" -eq 'fsr' -or "$($config.frameGenerator)" -match 'fsr') { $want += 'fidelityfx' }
    if ("$($plan.host)" -eq 'xess') { $want += 'xess' }
    @(foreach ($k in $want) {
        $d = $script:dllDirs[$k]
        if (-not $d -or $d.dir -or -not @($d.names).Count) { continue }
        # (A folder named by Windows' own variable of that name counts as there.)
        if (@($d.names | Where-Object { $v = [Environment]::GetEnvironmentVariable("$_"); $v -and (Test-Path -LiteralPath $v) }).Count) { continue }
        @{ kind = $k; helper = $d.helper; names = $d.names }
    }) + $extra
}
# A fetching script of the fork's, in a window of its own that stays open, in the folder it belongs to.
function Invoke-ForkHelper($root, $file) {
    $full = Join-Path $root $file
    if (-not (Test-Path -LiteralPath $full -PathType Leaf)) { return }
    $ws = Split-Path $full; if ((Split-Path $ws -Leaf) -eq 'scripts') { $ws = Split-Path $ws }
    if ($file -match '(?i)\.(cmd|bat)$') { Start-Process $env:ComSpec -ArgumentList '/k', "`"$full`"" -WorkingDirectory $ws }
    else { Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList '-NoExit', '-ExecutionPolicy', 'Bypass', '-File', "`"$full`"" -WorkingDirectory $ws }
}
function Show-Ready {
    $built = [bool]$script:victory
    $lines = @()
    # (Windows older than 11 24H2: no start is made. launcher-pc.ps1, Confirm-WindowsBuild.)
    if ((Get-Command Get-WindowsOldLine -ErrorAction SilentlyContinue) -and (Test-WindowsTooOld)) { $lines += "✗ $(Get-WindowsOldLine)" }
    # (What the PC check found of Direct3D 12, where it found that it is not to be had.)
    $checked = if ($script:pc) { $script:pc } else { ConvertTo-Table $config.pcFacts }
    if ("$($checked.d3d12)" -eq 'no') { $lines += T 'd3dOpen' }
    # (A research toolkit: no start of the title from here, built or not. Set-Runtime.)
    if ($script:research) { $lines += T 'startResearch' @($script:research) }
    if (-not $built) { if (-not $script:research) { $lines += T 'noBuildFound' } }
    else {
        # (Under Windows 10: the newer Direct3D 12 the runtime needs is not beside its program. Only said.)
        if (Get-AgilityNote $script:victory) { $lines += "⚠ $(T 'w10Open')" }
        # (A preparation made with other switches than the start script sets now is not this one's.)
        $fits = "$($script:fork.prepared)" -eq (Get-PreparedKey)
        if ($script:can.shaders) { $lines += $(if ($fits -and "$($script:fork.translated)" -eq $script:version) { T 'shadersDone' @($script:version) } else { T 'shadersOpen' @($script:version) }) }
        # (A warm-up builds what sessions wrote down: with nothing written down yet there is nothing to warm up.)
        if ($script:can.warm) { $lines += $(if ((Test-PipelineBook) -eq $false) { T 'warmNothing' } elseif ($fits -and "$($script:fork.warmed)" -eq $script:version) { T 'warmDone' } else { T 'warmOpen' }) }
        $files = Get-DriverFiles
        if ($files.Count) { $lines += T 'cacheSize' @(($files | Measure-Object Length -Sum).Sum / 1GB) }
        # (A cache that is very full: said here too, launcher-caches.ps1.)
        if (Get-Command Get-CacheWarnings -ErrorAction SilentlyContinue) { $lines += @(Get-CacheWarnings) }
        $what = "$($script:procName).exe $($script:verb)".Trim()
        if ($script:research) { }
        elseif ($script:starter -ne 'direct') { $lines += T 'startVia' @((Get-StarterName)) }
        elseif ($script:starterSkipped) { $lines += T 'startVia' @((T 'startDirectOwn' @($what, "$($script:starterSkipped).ps1"))) }
        else { $lines += T 'startVia' @((T 'startDirect' @($what))) }
        foreach ($m in @(Get-DllMissing)) { $lines += $(if ($m.helper) { T 'dllMissing' @((T "dllKind_$($m.kind)"), $m.helper) } else { T 'dllMissingDoc' @((T "dllKind_$($m.kind)"), (@($m.names) -join ', ')) }) }
        # (Whether Windows Firewall keeps its program off the network, once that is read.)
        $net = Get-Net $script:victory
        if ($net) { $lines += Get-NetLine $net }
        $own = @(Get-OwnSettings)
        if ($own.Count) { $lines += T 'ownSettings' @($own -join ', ') }
    }
    # The game's files: what the last check of this folder found.
    $game = Get-Game
    $differs = $false
    $gameCheck = if ($game) { Get-GameFolderCheck $ui.Exe.Text } else { $null }
    if (-not $game) { $lines += T 'noExe' }
    elseif (-not $gameCheck.ok) { $lines += "✗ $(Get-GameFolderText $gameCheck) $(T 'gameBadPick')" }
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
    # (The first tab's part "Play" says it too, with what Start does about it; and where the fork in
    # use is another one now, what it says of the saves and of playing is read anew.)
    if ($ui.PlayReady) {
        Show-PlayReady $need
        $for = "$($script:forkKey)|$($script:root)"
        if ($for -ne "$($script:playFor)") { $script:playFor = $for; Show-PlayMain }
    }
    if ($ui.ReadyMore) { $ui.ReadyMore.Text = T $(if ($config.readyOpen) { 'readyLess' } else { 'readyMore' }) }
    Show-Game
    Show-Guide
    $ui.Foot.Text = T 'foot' @($(if ($built) { (Get-Item -LiteralPath $script:victory).LastWriteTime.ToString((T 'date')) } else { T 'missing' }), $script:version, $script:root, $launcherVersion)
    # (The Palmline Launcher says its package's version too: launcher-edition.ps1.)
    if ($script:edition -and $script:package) { $ui.Foot.Text += T 'footPkg' @($(if ($script:package.version) { $script:package.version } else { T 'pkgUnknown' })) }
}
# (Only one runtime at a time: while one runs there is nothing to start.)
function Show-Start {
    $runs = (Test-Running)
    $ui.Start.IsEnabled = -not $ui.Stop.IsEnabled -and -not $runs -and [bool]$script:victory -and -not $script:research
    $ui.Running.Visibility = $(if ($runs) { 'Visible' } else { 'Collapsed' })
    if ($ui.EndRuntime) { $ui.EndRuntime.Text = T 'endRuntime'; $ui.EndRuntime.Visibility = $ui.Running.Visibility }
    $x = $script:session
    $ui.Running.Text = if (-not $x) { T 'running' } elseif ($x.stopping) { T 'runningStops' } elseif ($x.samples) { T 'runningNow' @($x.last, ($x.sum / $x.samples), (Format-Time (Get-SessionSeconds $x))) } else { T 'runningWait' }
}
# ---- A session's own processes, and its end ----
# The launcher ends only what it started. The program it starts a session with (PowerShell, which
# runs the line) is put into a job object of Windows' right after its start, and all that program
# starts in turn is in that job with it: the job's list is the session's processes, whatever
# their names, and no other program's of the same name is ever among them. Where Windows does
# not take the program into a job, the session's processes are that program and what it started,
# and what those started (by the number of each one's parent, and only what began after its
# parent did: a number is given anew once its program is gone). Never by a name.
# A session is ended in two steps: every window of its processes that is shown is asked to
# close, as a click on its × asks (WM_CLOSE), so that the title can end as it does by itself;
# what is still there after the time in launcher.json (stopGrace: 5 seconds, 1 to 30) is ended.
# Windows is asked through a type of its own, made when it is first needed. Without it there are
# no windows to ask: the session's first program and what it started are then ended at once.
# (The job, the list of its processes, and a window's close asked before the end, follow XSEmu's
# launcher, core\ProcessTree.cpp and core\Runner.h: see THIRD-PARTY-NOTICES.md.)
$script:sessionText = @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

namespace VIctoryLauncher
{
    public static class Session
    {
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        struct Entry
        {
            public uint Size, Usage;
            public int Id;
            public IntPtr Heap;
            public uint Module, Threads;
            public int Parent, Priority;
            public uint Flags;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)] public string File;
        }

        delegate bool EachWindow(IntPtr window, IntPtr more);

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern IntPtr CreateJobObjectW(IntPtr attributes, string name);
        [DllImport("kernel32.dll", SetLastError = true)]
        [return: MarshalAs(UnmanagedType.Bool)]
        static extern bool AssignProcessToJobObject(IntPtr job, IntPtr process);
        [DllImport("kernel32.dll", SetLastError = true)]
        [return: MarshalAs(UnmanagedType.Bool)]
        static extern bool QueryInformationJobObject(IntPtr job, int kind, IntPtr list, int length, IntPtr needed);
        [DllImport("kernel32.dll", SetLastError = true)]
        [return: MarshalAs(UnmanagedType.Bool)]
        static extern bool SetInformationJobObject(IntPtr job, int kind, IntPtr info, int length);
        [DllImport("kernel32.dll", SetLastError = true)]
        [return: MarshalAs(UnmanagedType.Bool)]
        static extern bool TerminateJobObject(IntPtr job, uint code);
        [DllImport("kernel32.dll", SetLastError = true)]
        [return: MarshalAs(UnmanagedType.Bool)]
        static extern bool CloseHandle(IntPtr handle);
        [DllImport("kernel32.dll", SetLastError = true)]
        static extern IntPtr OpenProcess(uint access, [MarshalAs(UnmanagedType.Bool)] bool inherit, int id);
        [DllImport("kernel32.dll", SetLastError = true)]
        [return: MarshalAs(UnmanagedType.Bool)]
        static extern bool TerminateProcess(IntPtr process, uint code);
        [DllImport("kernel32.dll", SetLastError = true)]
        [return: MarshalAs(UnmanagedType.Bool)]
        static extern bool GetProcessTimes(IntPtr process, out long began, out long ended, out long kernel, out long user);
        [DllImport("kernel32.dll", SetLastError = true)]
        static extern IntPtr CreateToolhelp32Snapshot(uint what, int id);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
        [return: MarshalAs(UnmanagedType.Bool)]
        static extern bool Process32FirstW(IntPtr snapshot, ref Entry entry);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
        [return: MarshalAs(UnmanagedType.Bool)]
        static extern bool Process32NextW(IntPtr snapshot, ref Entry entry);
        [DllImport("user32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        static extern bool EnumWindows(EachWindow each, IntPtr more);
        [DllImport("user32.dll")]
        static extern uint GetWindowThreadProcessId(IntPtr window, out int id);
        [DllImport("user32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        static extern bool IsWindowVisible(IntPtr window);
        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        [return: MarshalAs(UnmanagedType.Bool)]
        static extern bool PostMessageW(IntPtr window, uint message, IntPtr first, IntPtr second);

        // A job with `process` in it (what that process starts from now on is in it too);
        // nothing where Windows makes none or does not take the process into it.
        public static IntPtr Join(IntPtr process)
        {
            IntPtr job = CreateJobObjectW(IntPtr.Zero, null);
            if (job == IntPtr.Zero) return IntPtr.Zero;
            if (AssignProcessToJobObject(job, process)) return job;
            CloseHandle(job);
            return IntPtr.Zero;
        }

        // The same for a step of the launcher's (a preparation, a download, a build), with one
        // limit more: Windows ends every process of the job once its last handle is closed
        // (JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE, in JobObjectExtendedLimitInformation). That handle
        // is the launcher's own, which Windows closes when the launcher ends, however it ends:
        // no step goes on without it.
        public static IntPtr JoinEnding(IntPtr process)
        {
            IntPtr job = CreateJobObjectW(IntPtr.Zero, null);
            if (job == IntPtr.Zero) return IntPtr.Zero;
            // (The structure has 144 bytes in a program of 64 bits and 112 in one of 32; LimitFlags
            // stands behind the two times its first part begins with.)
            int length = IntPtr.Size == 8 ? 144 : 112;
            IntPtr info = Marshal.AllocHGlobal(length);
            try
            {
                for (int i = 0; i < length; i++) Marshal.WriteByte(info, i, 0);
                Marshal.WriteInt32(info, 16, 0x2000);
                SetInformationJobObject(job, 9, info, length);
            }
            finally { Marshal.FreeHGlobal(info); }
            if (AssignProcessToJobObject(job, process)) return job;
            CloseHandle(job);
            return IntPtr.Zero;
        }

        // The numbers of the processes in the job that run (JobObjectBasicProcessIdList).
        public static int[] Processes(IntPtr job)
        {
            if (job == IntPtr.Zero) return new int[0];
            for (int room = 256; room <= 65536; room *= 4)
            {
                int length = 8 + room * IntPtr.Size;
                IntPtr list = Marshal.AllocHGlobal(length);
                try
                {
                    if (QueryInformationJobObject(job, 3, list, length, IntPtr.Zero))
                    {
                        int count = Marshal.ReadInt32(list, 4);
                        int[] ids = new int[count];
                        for (int i = 0; i < count; i++) ids[i] = (int)(long)Marshal.ReadIntPtr(list, 8 + i * IntPtr.Size);
                        return ids;
                    }
                    // (234: the list is longer than the room given.)
                    if (Marshal.GetLastWin32Error() != 234) return new int[0];
                }
                finally { Marshal.FreeHGlobal(list); }
            }
            return new int[0];
        }

        // Every process of the job ended at once.
        public static bool End(IntPtr job) { return job != IntPtr.Zero && TerminateJobObject(job, 1); }

        public static void Close(IntPtr job) { if (job != IntPtr.Zero) CloseHandle(job); }

        // The most memory all processes of the job together had committed at one time, in bytes
        // (PeakJobMemoryUsed, the last value of JobObjectExtendedLimitInformation: Windows counts
        // it for a job with or without a limit, and still says it when the processes are gone);
        // 0 where Windows does not say.
        public static long Peak(IntPtr job)
        {
            if (job == IntPtr.Zero) return 0;
            // (The structure has 144 bytes in a program of 64 bits and 112 in one of 32.)
            int length = IntPtr.Size == 8 ? 144 : 112;
            IntPtr info = Marshal.AllocHGlobal(length);
            try { return QueryInformationJobObject(job, 9, info, length, IntPtr.Zero) ? (long)Marshal.ReadIntPtr(info, length - IntPtr.Size) : 0; }
            finally { Marshal.FreeHGlobal(info); }
        }

        // When a process began (0 where Windows does not say), read through `handle`.
        static long Began(IntPtr handle)
        {
            long began, ended, kernel, user;
            return GetProcessTimes(handle, out began, out ended, out kernel, out user) ? began : 0;
        }

        // The process `root` and what it started, and what those started: each opened (to be
        // asked when it began, and with `end` to be ended), and taken only if it began no earlier
        // than its parent. The handles, to be closed by the caller, and their numbers in `ids`.
        static List<IntPtr> Open(int root, bool end, List<int> ids)
        {
            List<IntPtr> handles = new List<IntPtr>();
            List<long> times = new List<long>();
            List<int> all = new List<int>(), parents = new List<int>();
            IntPtr snapshot = CreateToolhelp32Snapshot(2, 0);
            if (snapshot != IntPtr.Zero && snapshot != new IntPtr(-1))
            {
                try
                {
                    Entry entry = new Entry();
                    entry.Size = (uint)Marshal.SizeOf(typeof(Entry));
                    for (bool more = Process32FirstW(snapshot, ref entry); more; more = Process32NextW(snapshot, ref entry))
                    {
                        all.Add(entry.Id); parents.Add(entry.Parent);
                    }
                }
                finally { CloseHandle(snapshot); }
            }
            // (0x1000: to ask when it began. 0x0001: to end it.)
            uint access = end ? 0x1001u : 0x1000u;
            IntPtr first = OpenProcess(access, false, root);
            if (first == IntPtr.Zero) return handles;
            ids.Add(root); handles.Add(first); times.Add(Began(first));
            for (int at = 0; at < ids.Count; at++)
            {
                for (int i = 0; i < all.Count; i++)
                {
                    if (parents[i] != ids[at] || all[i] == 0 || ids.Contains(all[i])) continue;
                    IntPtr child = OpenProcess(access, false, all[i]);
                    if (child == IntPtr.Zero) continue;
                    long began = Began(child);
                    if (began == 0 || times[at] == 0 || began < times[at]) { CloseHandle(child); continue; }
                    ids.Add(all[i]); handles.Add(child); times.Add(began);
                }
            }
            return handles;
        }

        // The numbers of `root` and of all it started, directly or through others.
        public static int[] Tree(int root)
        {
            List<int> ids = new List<int>();
            foreach (IntPtr handle in Open(root, false, ids)) CloseHandle(handle);
            return ids.ToArray();
        }

        // Those ended, the last started first; how many.
        public static int EndTree(int root)
        {
            List<int> ids = new List<int>();
            List<IntPtr> handles = Open(root, true, ids);
            int ended = 0;
            for (int i = handles.Count - 1; i >= 0; i--)
            {
                if (TerminateProcess(handles[i], 1)) ended++;
                CloseHandle(handles[i]);
            }
            return ended;
        }

        // Every top-level window that is shown and belongs to one of the processes `ids` is
        // asked to close (WM_CLOSE, posted: the window answers when it gets to it). How many.
        public static int AskToClose(int[] ids)
        {
            int asked = 0;
            EachWindow each = delegate(IntPtr window, IntPtr more)
            {
                int id;
                GetWindowThreadProcessId(window, out id);
                if (id != 0 && Array.IndexOf(ids, id) >= 0 && IsWindowVisible(window) && PostMessageW(window, 0x0010, IntPtr.Zero, IntPtr.Zero)) asked++;
                return true;
            };
            EnumWindows(each, IntPtr.Zero);
            GC.KeepAlive(each);
            return asked;
        }
    }
}
'@
$script:sessionType = $null
function Test-SessionType {
    if ($null -eq $script:sessionType) {
        $script:sessionType = $false
        try { if (-not ('VIctoryLauncher.Session' -as [type])) { Add-Type -TypeDefinition $script:sessionText -ErrorAction Stop }; $script:sessionType = $true } catch { }
    }
    $script:sessionType
}
# The job the session's first program `$process` is put into, right after its start (0 where
# there is none: the session's processes are then found by their parents, Get-SessionProcesses).
function Join-Session($process) {
    if (-not (Test-SessionType)) { return [IntPtr]::Zero }
    try { [VIctoryLauncher.Session]::Join($process.Handle) } catch { [IntPtr]::Zero }
}
# The numbers of the session's own processes that run now.
function Get-SessionProcesses($x) {
    if (-not $x -or -not (Test-SessionType)) { return @() }
    try {
        if ($x.job -is [IntPtr] -and $x.job -ne [IntPtr]::Zero) { @([VIctoryLauncher.Session]::Processes($x.job)) }
        elseif (-not $x.process.HasExited) { @([VIctoryLauncher.Session]::Tree($x.process.Id)) }
        else { @() }
    } catch { @() }
}
# The session is asked to end: its windows are asked to close, and it is given the time of
# stopGrace for that (Step-Session ends then what is still there: Stop-SessionNow). With no
# window to ask it is ended at once. A runtime the session did not start is not touched. The
# session then counts as ended here (`$why`: by what; '' by the owner), not as failed.
function Stop-Session($x, $why) {
    if (-not $x -or $x.stopping -or $x.process.HasExited) { return }
    $x.stopped = $true; $x.stoppedBy = "$why"
    $asked = 0
    if (Test-SessionType) { try { $asked = [VIctoryLauncher.Session]::AskToClose([int[]]@(Get-SessionProcesses $x)) } catch { } }
    if (-not $asked) { Stop-SessionNow $x; return }
    $x.stopping = @{ until = $x.watch.ElapsedMilliseconds + 1000 * [int]$config.stopGrace }
    Say (T 'stopAsked' @([int]$config.stopGrace))
    Show-Start
}
# What is left of the session is ended: the job with every process in it; without a job, the
# session's first program and what it started, by their parents; without the type that asks
# Windows, the same through taskkill.
function Stop-SessionNow($x) {
    if (-not $x) { return }
    $x.stopping = $null
    if ($x.process.HasExited) { return }
    $x.stopped = $true
    $ended = $false
    if (Test-SessionType) {
        try { $ended = if ($x.job -is [IntPtr] -and $x.job -ne [IntPtr]::Zero) { [VIctoryLauncher.Session]::End($x.job) } else { [VIctoryLauncher.Session]::EndTree($x.process.Id) -gt 0 } } catch { }
    }
    if (-not $ended) { try { & taskkill /PID $x.process.Id /T /F 2>$null | Out-Null } catch { } }
    try { if (-not $x.process.WaitForExit(2000)) { $x.process.Kill() } } catch { }
    Say (T 'stopEnded')
}
# "end it" under the start button. The session started here is ended as Stop-Session does it,
# after a question that says so. A runtime that runs and was not started here (found by the
# fork's own name, victory.exe and palmline.exe: started by hand, or left by a window of the launcher that is
# closed) is not the launcher's: it is ended only by this question, which says that it is not,
# and at once, since the launcher has no session of it to ask.
function Stop-Runtime {
    $x = $script:session
    if ($x) {
        if ($x.stopping) { return }
        $own = @(Get-SessionProcesses $x | Where-Object { $_ -ne $x.process.Id })
        $found = @(if ($own.Count) { Get-Process -Id $own -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -ne 'conhost' } })
        $said = @($found | ForEach-Object { T 'endOne' @("$($_.ProcessName).exe", $_.Id, $(try { $_.StartTime.ToString((T 'date')) } catch { '?' }), ($_.WorkingSet64 / 1GB)) }) -join "`n"
        if (-not (Show-Ask (T 'askEndTitle') (T 'askEndOwn' @($(if ($said) { "$said`n`n" } else { '' }), "`n", [int]$config.stopGrace)) (T 'askEndYes') (T 'askNo'))) { return }
        # (It may have ended by itself while the question waited.)
        if ([object]::ReferenceEquals($script:session, $x)) { Stop-Session $x '' }
        Show-Start
        return
    }
    $names = @(@('victory', 'palmline', 'larp', "$($script:procName)") | Where-Object { $_ } | Select-Object -Unique)
    $found = @(Get-Process -Name $names -ErrorAction SilentlyContinue | ForEach-Object { @{ name = "$($_.ProcessName)"; id = $_.Id; began = $(try { $_.StartTime } catch { $null }); memory = $_.WorkingSet64 } })
    if (-not $found.Count) { Show-Start; return }
    $said = @($found | ForEach-Object { T 'endOne' @("$($_.name).exe", $_.id, $(if ($_.began) { $_.began.ToString((T 'date')) } else { '?' }), ($_.memory / 1GB)) }) -join "`n"
    if (-not (Show-Ask (T 'askEndForeignTitle') (T 'askEndForeign' @($said, "`n")) (T 'askEndYes') (T 'askNo'))) { return }
    # (A session begun while the question waited is not what was asked about.)
    if ($script:session) { Show-Start; return }
    foreach ($one in $found) {
        # (Only the program the question named: one that ended meanwhile may have left its number to another.)
        $now = Get-Process -Id $one.id -ErrorAction SilentlyContinue
        if (-not $now -or "$($now.ProcessName)" -ne $one.name -or ($one.began -and $(try { $now.StartTime } catch { $null }) -ne $one.began)) { continue }
        try { Stop-Process -Id $one.id -Force -ErrorAction Stop; Say (T 'ended' @("$($one.name).exe", $one.id)) } catch { Say "! $($_.Exception.Message)" }
    }
    Show-Start
}
# The seconds of a session since the runtime first said a frame rate (nothing before that), by
# the session's own clock: it began with the session, and setting the computer's time, forwards
# or back, does not move it.
function Get-SessionSeconds($x) {
    if ($x -and $null -ne $x.firstAt) { [int][math]::Floor([math]::Max(0.0, [double]$x.watch.Elapsed.TotalSeconds - [double]$x.firstAt)) }
}
# Whether so many seconds can be the time of one session that is counted as played: more than
# none, and not more than a day (86400). What is longer was a computer left on, or asleep with
# the title open, not a session played; what is no number, or below 0, was never measured here.
$script:sessionMost = 86400
function Test-SessionTime($seconds) {
    $n = 0.0
    [double]::TryParse("$seconds", [Globalization.NumberStyles]::Float, $inv, [ref]$n) -and $n -gt 0 -and $n -le $script:sessionMost
}
function Format-Time($seconds) {
    $seconds = [int]$seconds
    if ($seconds -lt 60) { T 'secs' @($seconds) } elseif ($seconds -lt 3600) { T 'mins' @([int][math]::Floor($seconds / 60)) }
    else { T 'hours' @([int][math]::Floor($seconds / 3600), [int][math]::Floor(($seconds % 3600) / 60)) }
}
# What a session's readings come to beyond their mean ($null where there are none): the `median`
# (the one in the middle; of an even number, the mean of the two in the middle), the `low` end
# (the mean of the worst twentieth of the readings, of one reading at least) and the `worst`
# reading, each to one decimal. (No more than `$script:readingsMost` readings are kept of a
# session; what it says beyond those still counts in its mean.)
$script:readingsMost = 1000000
function Get-SessionFigures($readings) {
    if ($null -eq $readings) { return $null }
    $sorted = if ($readings -is [Collections.Generic.List[double]]) { $readings.ToArray() } else { [double[]]@($readings) }
    $n = $sorted.Count
    if (-not $n) { return $null }
    [array]::Sort($sorted)
    $half = [int][math]::Floor($n / 2)
    $median = if ($n % 2) { $sorted[$half] } else { ($sorted[$half - 1] + $sorted[$half]) / 2 }
    $few = [math]::Max(1, [int][math]::Floor($n * 0.05)); $sum = 0.0
    for ($i = 0; $i -lt $few; $i++) { $sum += $sorted[$i] }
    @{ median = [math]::Round($median, 1); low = [math]::Round($sum / $few, 1); worst = [math]::Round($sorted[0], 1); count = $n }
}
# ---- A session's figures without its warm-up ----
# The figures above count every reading, and the first part of a session is not how the title
# runs: the game loads, and the runtime makes its shaders and pipelines. In the two logs of real
# sessions looked at for this (two forks of this family on two PCs, 2026-11-30, nine and twelve
# minutes long) the runtime bound 1,813 and 2,187 pipelines for the first time between 60 and 90
# seconds after its first frame rate and some 650 more in the minute after that; from 150 seconds
# on it was between none and some three hundred in any half minute. The frame rates of those 150
# seconds went from 0.9 to 30 and back. So the warm-up is a fixed span: the `$script:warmSeconds`
# after the first reading, by the session's clock, and a reading counts from then on. (Not "until
# the frame rate first held near the session's median": one of the two sessions began with a
# minute of videos at a steady 30, before any of that.)
# Of the readings after it:
#   the 1 % low     the mean of the worst hundredth of them, where there are `$script:steadyNeed`
#                   or more (of fewer, a hundredth is no reading);
#   held 5 s        the lowest frame rate the session did not get above for `$script:heldSeconds`
#                   seconds on end: of every run of readings from one to the first that was read
#                   that much later, the best is taken, and of these the worst. One bad reading
#                   between good ones is not in it; a dip that lasts is.
# These runtimes say a frame rate every five seconds, each time that of the last second
# (crates/victory-gpu/src/host.rs: the meter counts by the second and writes its lines when five
# have passed), so a run is two readings here, and a hundred readings are some nine minutes; a
# fork that says one every second gives runs of six. When a reading was read is kept beside it
# (`times`, Step-Session: the window's timer looks four times a second).
# `warm`: the span; `count`: the readings after it (0: the session was over before it was);
# `low1` and `held`: the two, each to one decimal, $null where there are too few readings for it.
# ($null where no readings or no times were kept.)
$script:warmSeconds = 150; $script:steadyNeed = 100; $script:heldSeconds = 5
function Get-SteadyFigures($readings, $times) {
    if ($null -eq $readings -or $null -eq $times) { return $null }
    $all = if ($readings -is [Collections.Generic.List[double]]) { $readings.ToArray() } else { [double[]]@($readings) }
    $at = if ($times -is [Collections.Generic.List[double]]) { $times.ToArray() } else { [double[]]@($times) }
    $n = [math]::Min($all.Count, $at.Count)
    if (-not $n) { return $null }
    $from = 0; $end = $at[0] + $script:warmSeconds
    while ($from -lt $n -and $at[$from] -lt $end) { $from++ }
    $steady = @{ warm = [int]$script:warmSeconds; count = $n - $from; low1 = $null; held = $null }
    if ($steady.count -ge $script:steadyNeed) {
        $sorted = New-Object double[] $steady.count
        [array]::Copy($all, $from, $sorted, 0, $steady.count); [array]::Sort($sorted)
        $few = [int][math]::Floor($steady.count / 100); $sum = 0.0
        for ($i = 0; $i -lt $few; $i++) { $sum += $sorted[$i] }
        $steady.low1 = [math]::Round($sum / $few, 1)
    }
    # (`$to`: the first reading read `$script:heldSeconds` or more after reading `$i`. It never goes back.)
    $to = $from; $least = $null
    for ($i = $from; $i -lt $n; $i++) {
        if ($to -lt $i) { $to = $i }
        while ($to -lt $n -and $at[$to] - $at[$i] -lt $script:heldSeconds) { $to++ }
        if ($to -ge $n) { break }
        $best = $all[$i]
        for ($k = $i + 1; $k -le $to; $k++) { if ($all[$k] -gt $best) { $best = $all[$k] } }
        if ($null -eq $least -or $best -lt $least) { $least = $best }
    }
    if ($null -ne $least) { $steady.held = [math]::Round($least, 1) }
    $steady
}
# The mean frame rate of the readings after that same warm-up, to one decimal ($null where none
# was read after it, or where no readings or no times were kept). Kept with the session as the
# twenty-first value of its entry: the first tab's average of the save played (launcher-history.ps1,
# Get-PlayFigures) is that of the steady part.
function Get-SteadyMean($readings, $times) {
    if ($null -eq $readings -or $null -eq $times) { return $null }
    $all = if ($readings -is [Collections.Generic.List[double]]) { $readings.ToArray() } else { [double[]]@($readings) }
    $at = if ($times -is [Collections.Generic.List[double]]) { $times.ToArray() } else { [double[]]@($times) }
    $n = [math]::Min($all.Count, $at.Count)
    if (-not $n) { return $null }
    $end = $at[0] + $script:warmSeconds; $sum = 0.0; $count = 0
    for ($i = 0; $i -lt $n; $i++) { if ($at[$i] -ge $end) { $sum += $all[$i]; $count++ } }
    if (-not $count) { return $null }
    [math]::Round($sum / $count, 1)
}
# ---- A session's peaks of memory ----
# Of the PC's memory: what all the session's processes together had committed at most ("private
# bytes": what Windows has promised them, in memory or paged out; the runtime's own panel calls
# the same its RAM). Windows counts that for the session's job by itself, between any two looks
# too, and the job is asked once, at the session's end (VIctoryLauncher.Session, Peak). Only
# where the session has no job is it read from its processes, summed, with each look of the
# memory guard (once a second: Step-Peaks).
# Of the graphics card's memory: only what somebody says, never a guess. A runtime of this family
# names in its own lines how much of the card's own memory the system counts as in use by it
# (DXGI's QueryVideoMemoryInfo): `$script:videoSaid` has the wording of each such line and where
# it is from, and Step-Session keeps the highest figure of them (`said`, MB). VIctory-RT writes
# such a line only at its start and when the system changes the budget, so that alone may be
# well under the true peak. Beside it Windows keeps a counter of each process's dedicated video
# memory, the one Task Manager shows ("GPU Process Memory", "Dedicated Usage"; no rights are
# needed for it), and the guard's look reads it for the session's processes (`seen`, bytes).
# Tried on a PC with a runtime at work: read through .NET's PerformanceCounterCategory a look
# took 0.3 to 0.7 ms and moved with the runtime, 17 GB of the 20 GB the card had in use in all;
# but the first look of a process took 0.5, 2 and near 7 seconds, so that one is made beside the
# window (`$script:gpuWork`, a runspace as the firewall look's), and the guard reads once it is
# there. (Get-Counter took a second every time: not used.) The figure said is the higher of the
# two, with who said it; where neither said anything there is none.
$script:videoSaid = @(
    # crates/victory-gpu/src/host.rs, log_video_memory (VIctory-RT, foxhound, VIctory-NVIDIA):
    # "video memory as the system counts it, <when>: the card's own: budget <n> MB, in use <n> MB, ..."
    @{ words = 'video memory as the system counts it'; pattern = 'the card''s own: budget \d{1,9} MB, in use (\d{1,9}) MB' }
    # The same file, video_memory (the same three): "the system changed the budget of the card's
    # memory from <n> MB to <n> MB (frame <n>); at the last look <n> MB of the card's and <n> MB
    # of the PC's shared memory were in use"
    @{ words = 'changed the budget of the card''s memory'; pattern = 'at the last look (\d{1,9}) MB of the card''s' }
    # The same file, beside the frame-rate line (foxhound, VIctory-NVIDIA; every five seconds):
    # "the texture queue's room: <n> MB in use - <n> MB free in texture blocks + ..."
    @{ words = 'the texture queue''s room'; pattern = 'the texture queue''s room: (\d{1,9}) MB in use' }
)
# The MB of the card's own memory in use that a line of the runtime names; $null where it names none.
function Get-VideoMemorySaid($line) {
    $text = "$line"
    foreach ($form in $script:videoSaid) {
        if ($text.IndexOf($form.words, [StringComparison]::OrdinalIgnoreCase) -ge 0 -and $text -match $form.pattern) { return [double]::Parse($matches[1], $inv) }
    }
    $null
}
# Windows' counter, made beside the window when a session first needs it, and once in a window's
# life: $null while it is not there yet, and for good where Windows has none or does not answer.
$script:gpuWork = {
    try { $counter = New-Object Diagnostics.PerformanceCounterCategory 'GPU Process Memory'; [void]$counter.ReadCategory(); $counter } catch { }
}
$script:gpuCounter = $null; $script:gpuLook = $null; $script:gpuTried = $false
function Get-GpuCounter {
    if ($script:gpuCounter) { return $script:gpuCounter }
    $l = $script:gpuLook
    if ($l) {
        if (-not $l.handle.IsCompleted) { return $null }
        $script:gpuLook = $null
        try { $script:gpuCounter = @($l.shell.EndInvoke($l.handle)) | Where-Object { $_ -is [Diagnostics.PerformanceCounterCategory] } | Select-Object -Last 1 } catch { } finally { $l.shell.Dispose() }
        return $script:gpuCounter
    }
    if ($script:gpuTried) { return $null }
    $script:gpuTried = $true
    try {
        $shell = [powershell]::Create()
        [void]$shell.AddScript($script:gpuWork.ToString())
        $script:gpuLook = @{ shell = $shell; handle = $shell.BeginInvoke() }
    } catch { }
    $null
}
# The bytes of dedicated video memory the counter shows now for the processes `$ids`, on all
# cards together; $null where it shows none of them. (A process is there once for each card it
# uses: "pid_<number>_luid_<card>_phys_0".)
function Get-GpuDedicated($counter, $ids) {
    try {
        $all = $counter.ReadCategory()['Dedicated Usage']
        if (-not $all) { return $null }
        $sum = 0.0; $any = $false
        foreach ($name in @($all.Keys)) {
            if ("$name" -match '^pid_(\d{1,9})_' -and $ids -contains [int]$matches[1]) { $sum += [double]$all[$name].RawValue; $any = $true }
        }
        if ($any) { $sum } else { $null }
    } catch { $null }
}
# What the processes `$ids` have committed now, in bytes, summed.
function Get-PrivateBytes($ids) {
    $sum = 0.0
    foreach ($id in $ids) { try { $one = [Diagnostics.Process]::GetProcessById([int]$id); $sum += [double]$one.PrivateMemorySize64; $one.Dispose() } catch { } }
    $sum
}
# One look at what the session's processes hold (each look of the memory guard, once a second):
# the highest so far is kept with the session (`peak`).
function Step-Peaks($x) {
    $counter = Get-GpuCounter
    $job = $x.job -is [IntPtr] -and $x.job -ne [IntPtr]::Zero
    if ($job -and -not $counter) { return }
    $ids = @(Get-SessionProcesses $x)
    if (-not $ids.Count) { return }
    if (-not $job) { $now = Get-PrivateBytes $ids; if ($now -gt [double]$x.peak.ram) { $x.peak.ram = $now } }
    if ($counter) { $now = Get-GpuDedicated $counter $ids; if ($null -ne $now -and $now -gt [double]$x.peak.seen) { $x.peak.seen = $now } }
}
# The session's two peaks at its end, in whole MB: `ram` and `vram` ($null where there is no
# figure: never 0), and who said the latter (`source`: 'runtime', 'windows' or '').
function Get-SessionPeaks($x) {
    $ram = [double]$x.peak.ram
    if ($x.job -is [IntPtr] -and $x.job -ne [IntPtr]::Zero -and (Test-SessionType)) { try { $ram = [math]::Max($ram, [double][VIctoryLauncher.Session]::Peak($x.job)) } catch { } }
    $said = [double]$x.peak.said * 1MB; $seen = [double]$x.peak.seen
    $vram = [math]::Max($said, $seen)
    $whole = { param($bytes) if ($bytes -gt 0) { [math]::Max(1, [int][math]::Round($bytes / 1MB)) } }
    @{ ram = (& $whole $ram); vram = (& $whole $vram); source = $(if ($vram -le 0) { '' } elseif ($said -ge $seen) { 'runtime' } else { 'windows' }) }
}
# What a session's entry in the history holds behind its cause, seven values: the warm-up's
# seconds, the readings after it, the 1 % low and the frame rate held (Get-SteadyFigures), the
# peaks of RAM and VRAM in MB and who said the latter (`$peaks`: Get-SessionPeaks). A place is
# '' where there is no figure for it.
function Get-SessionMore($x, $peaks) {
    $steady = Get-SteadyFigures $x.readings $x.times
    $or = { param($value) if ($null -ne $value) { $value } else { '' } }
    $more = if ($steady) { @($steady.warm, $steady.count, (& $or $steady.low1), (& $or $steady.held)) } else { @('', '', '', '') }
    $more + @((& $or $peaks.ram), (& $or $peaks.vram), "$($peaks.source)")
}
# How each of a session's figures is counted, for whoever points at them: three paragraphs.
function Get-FiguresTip { @((T 'figuresTipAll'), (T 'figuresTipSteady' @($script:warmSeconds, $script:steadyNeed, $script:heldSeconds)), (T 'figuresTipPeaks')) -join "`n`n" }
# So many MB as they are said: in GB from 1,000 on.
function Format-Memory($mb) { if ([double]$mb -ge 1000) { T 'memGb' @([double]$mb / 1024) } else { T 'memMb' @([double]$mb) } }
# Those seven values as two lines: `steady` (the figures without the warm-up, or that the session
# was too short for them) and `peaks`; each '' where the values say nothing of it. Read with
# care: a file written by hand, or by a launcher that keeps more, may hold anything there.
function Get-FiguresMore($values) {
    $v = @($values); $said = @{ steady = ''; peaks = '' }
    if ($v.Count -lt 7) { return $said }
    $number = { param($value, $most) $one = 0.0; if ("$value" -and [double]::TryParse("$value", [Globalization.NumberStyles]::Float, $inv, [ref]$one) -and $one -ge 0 -and $one -le $most) { $one } }
    $warm = & $number $v[0] 86400; $count = & $number $v[1] 1e9
    if ($warm -gt 0 -and $null -ne $count) {
        $low = & $number $v[2] 1e9; $held = & $number $v[3] 1e9
        $said.steady = (T 'steadyHead' @($warm)) + ': ' + $(if ($count -lt 1) { T 'steadyShort' } else {
            $(if ($null -ne $low) { T 'steadyLow' @($low) } else { T 'steadyLowFew' @($count, $script:steadyNeed) }) + '  ·  ' + $(if ($null -ne $held) { T 'steadyHeld' @($script:heldSeconds, $held) } else { T 'steadyHeldNone' @($script:heldSeconds) }) })
    }
    $ram = & $number $v[4] 1e9; $vram = & $number $v[5] 1e9
    $by = if ("$($v[6])" -cin 'runtime', 'windows') { "$($v[6])" } else { '' }
    $video = $vram -gt 0 -and $by
    if ($said.steady -or $ram -gt 0 -or $video) {
        $said.peaks = (T 'peakHead') + ': ' + $(if ($ram -gt 0) { T 'peakRam' @((Format-Memory $ram)) } else { T 'peakRamNone' }) + '  ·  ' + $(if ($video) { T 'peakVram' @((Format-Memory $vram), (T "peakBy_$by")) } else { T 'peakVramNone' })
    }
    $said
}
# The title, started with the fork and the settings chosen. Its lines go to two files that are
# read while it runs: every frame rate the runtime says is a reading of this fork with these
# settings. Of its other lines the last `$script:tailMost` are kept while it runs (no more signs
# of a line than `$script:tailWide`): at its end they are looked through for why it ended
# (launcher-history.ps1, Get-SessionCause).
$script:tailMost = 200; $script:tailWide = 2000
$script:session = $null
function Start-Title {
    Update-Form; Save-Config
    if (-not (Test-Game)) { return }
    # (Windows older than 11 24H2 (build 26100): not started, and said why. launcher-pc.ps1, Confirm-WindowsBuild.)
    if ((Get-Command Confirm-WindowsBuild -ErrorAction SilentlyContinue) -and -not (Confirm-WindowsBuild)) { return }
    if (-not $script:victory) { Say (T 'noBuildFound'); return }
    if ($script:research) { Say (T 'startResearch' @($script:research)); return }
    if (Test-Running) { Say (T 'running'); return }
    # (A processor without AVX2: asked once a fork whether to start all the same. launcher-pc.ps1, Confirm-CpuStart.)
    if ((Get-Command Confirm-CpuStart -ErrorAction SilentlyContinue) -and -not (Confirm-CpuStart)) { return }
    # (No MicrosoftGame.config beside the file chosen as the game: asked whether to start all the same.)
    if (-not (Confirm-GameConfig)) { return }
    # (An executable of another version of the game than the runtimes are made for: asked whether to
    # start all the same. launcher-pc.ps1, Confirm-GameBuild.)
    if ((Get-Command Confirm-GameBuild -ErrorAction SilentlyContinue) -and -not (Confirm-GameBuild)) { return }
    # (The game's files: each there with its size, and where due their samples, which are a step of
    # their own after which the start goes on. Asked about by name where one is not right.
    # launcher-gamefiles.ps1, Confirm-GameFiles.)
    if ((Get-Command Confirm-GameFiles -ErrorAction SilentlyContinue) -and -not (Confirm-GameFiles)) { return }
    # (A newer version of the fork known: asked whether to play anyway, get the update first, or not
    # be asked again. launcher-forks.ps1, Confirm-ForkUpdate.)
    if ((Get-Command Confirm-ForkUpdate -ErrorAction SilentlyContinue) -and -not (Confirm-ForkUpdate)) { return }
    # (Palmline Social's sync, where it is on: settings and saves before the start; the start follows
    # it by itself. launcher-social.ps1, Invoke-SocialBeforeStart.)
    if ((Get-Command Invoke-SocialBeforeStart -ErrorAction SilentlyContinue) -and -not (Invoke-SocialBeforeStart)) { return }
    # (The upscaler's files are not there: their script fetches them, or the start goes on without them;
    # where the fork takes nvngx_dlss.dll's folder by a switch, the one found on this PC can stand in.)
    foreach ($m in @(Get-DllMissing)) {
        # (No nvngx_dlss.dll for a runtime of larp's family: fetch it from NVIDIA (its own question names
        # source, licence and size; the start follows the fetch), start without DLSS, or not at all.)
        if ($m.kind -eq 'dlss') {
            $answer = if ($m.rr) { Show-Ask (T 'dllMissRrTitle') (T 'dllMissRrText' @("`n")) (T 'dllMissGet') (T 'askNo') '' (T 'dllMissRrWithout') } else { Show-Ask (T 'dllMissTitle') (T 'dllMissText' @("`n")) (T 'dllMissGet') (T 'askNo') '' (T 'dllMissWithout') }
            if ($answer -eq $true) { $script:startAfterDll = $true; Request-DllGet; if (-not $script:dllFetch) { $script:startAfterDll = $false; $now = Get-DlssNow 'dlss'; if ($now -and ($now.rr -or -not $m.rr)) { continue } }; return }
            if ("$answer" -eq 'other') { Say (T 'dllWithoutSaid' @($(if ($m.rr) { 'DLSS Ray Reconstruction' } else { 'DLSS' }))); continue }
            return
        }
        $alt = ''
        if ($m.kind -eq 'streamline' -and $script:dllPathName) { $alt = if ("$($config.dlssDir)" -and (Test-Path -LiteralPath "$($config.dlssDir)")) { T 'dllUseFound' } else { T 'dllFind' } }
        # (Without a script of the fork's that fetches them: only said, and the start goes on or not.)
        if (-not $m.helper) {
            $answer = Show-Ask (T 'dllAskTitle' @((T "dllKind_$($m.kind)"))) (T 'dllAskDoc' @((T "dllKind_$($m.kind)"), (@($m.names) -join ', '), "`n")) (T 'dllWithout') (T 'askNo') '' $alt
            if ("$answer" -ne 'other') { if ($answer -eq $true) { Say (T 'dllWithoutSaid' @((T "dllKind_$($m.kind)"))); continue }; return }
            if ("$($config.dlssDir)" -and (Test-Path -LiteralPath "$($config.dlssDir)")) { $script:startEnv[$script:dllPathName] = "$($config.dlssDir)"; continue }
            if (Get-Command Start-DlssSearch -ErrorAction SilentlyContinue) { Start-DlssSearch (Get-DlssRoots) }
            return
        }
        $answer = Show-Ask (T 'dllAskTitle' @((T "dllKind_$($m.kind)"))) (T 'dllAsk' @((T "dllKind_$($m.kind)"), $m.helper, (@($m.names) -join ', '), "`n")) (T 'dllRun' @($m.helper)) (T 'dllWithout') '' $alt
        if ("$answer" -eq 'other') {
            if ("$($config.dlssDir)" -and (Test-Path -LiteralPath "$($config.dlssDir)")) { $script:startEnv[$script:dllPathName] = "$($config.dlssDir)"; continue }
            if (Get-Command Start-DlssSearch -ErrorAction SilentlyContinue) { Start-DlssSearch (Get-DlssRoots) }
            return
        }
        if ($answer -eq $true) { Invoke-ForkHelper $script:dllRoot $m.helper; Say (T 'dllRunning' @($m.helper)); return }
        Say (T 'dllWithoutSaid' @((T "dllKind_$($m.kind)")))
    }
    # (Its program, where the launcher installed or built it: still the file it was then? If not,
    # that is said and asked about first: launcher-forks.ps1.)
    if (-not (Confirm-Program)) { return }
    # (A fork whose entry in the launcher's list names a need for Resizable BAR: where the PC check
    # found that off, or could not find out, one line says so. Only said: the start goes on
    # whatever it is. launcher-pc.ps1.)
    if ($script:knownOf.Count) { $line = Get-BarStartLine; if ($line) { Say $line } }
    # (The add-on for PlayStation pads, if it is turned on: laid beside that program where that is
    # right, and said in one line. Whatever comes of it, the start goes on. launcher-update.ps1.)
    if ($config.pad) { Set-Pad }
    # (The saves as they are before this session are kept first, launcher-saves.ps1. Whatever
    # comes of that, the start goes on.)
    Invoke-Backup
    # (The folder of the save in use is looked at: one laid out with a level too many or too few is
    # put right before the runtime is given it, and what cannot be is said. launcher-saves.ps1.)
    if ($config.save) { $null = Repair-SaveShape $config.save }
    # (With "Skip prologue" on: the package's save after the prologue put in as a new slot where the
    # save in use is still before it, after the backup above; one line says what was done. Whatever
    # comes of it, the start goes on. launcher-saves.ps1.)
    if ($config.skipPrologue) { Invoke-SkipPrologue }
    # (The start settings shared with Palmline's in-game menu: written with what this start gives
    # it. Whatever comes of it, the start goes on. launcher-startfile.ps1.)
    if (Get-Command Write-StartFile -ErrorAction SilentlyContinue) { Write-StartFile }
    $a = Get-StartCommand
    # (Lossless Scaling, if asked for: opened before the game, which it then finds as a window.)
    if ($config.lossless) {
        $program = Find-Lossless
        if ($program -and -not (Get-Process LosslessScaling -ErrorAction SilentlyContinue)) { try { Start-Process -FilePath $program -WorkingDirectory (Get-Literal (Split-Path $program)); Say (T 'losslessStarted') } catch { Say "! $($_.Exception.Message)" } }
    }
    New-Item -ItemType Directory -Force (Join-Path $state 'logs') -ErrorAction SilentlyContinue | Out-Null
    $log = Join-Path $state 'logs\session.out'
    Remove-Item -LiteralPath $log, "$log.err" -ErrorAction SilentlyContinue
    $paths = Get-PathSettings
    foreach ($k in $paths.Keys) { New-Item -ItemType Directory -Force $paths[$k] -ErrorAction SilentlyContinue | Out-Null }
    Say "— Start: $($a.Replace($script:root, '.')) —"
    # (A save that is only selected on the Saves tab is not the one this session takes: said here,
    # with the one it does take, so that nobody plays in another save than they think.)
    if ($null -ne $script:savePick -and "$($script:savePick)" -ne "$($config.save)") { Say (T 'savePicked' @($(if ($config.save) { "$($config.save)" } else { T 'saveOwn' }), $(if ("$($script:savePick)") { "$($script:savePick)" } else { T 'saveOwn' }))) }
    # (Settings left over in this process are not the title's: only what the line says.)
    Get-ChildItem Env:VICTORY_* | Where-Object { $_.Name -notin 'VICTORY_CONFIG', 'VICTORY_GAME_DIR', 'VICTORY_CACHE_DIR', 'VICTORY_DATA_DIR' } | ForEach-Object { Remove-Item "Env:$($_.Name)" }
    if ($null -ne $script:cacheWas) { $env:VICTORY_CACHE_DIR = $script:cacheWas } else { Remove-Item Env:VICTORY_CACHE_DIR -ErrorAction SilentlyContinue }
    # (The same for a cache folder a preparation named in this process by a renamed project's own name.)
    foreach ($name in @($script:folderWas.Keys | Where-Object { $_ })) { if ($null -ne $script:folderWas[$name]) { Set-Item "Env:$name" $script:folderWas[$name] } else { Remove-Item "Env:$name" -ErrorAction SilentlyContinue } }
    # (Its window is not shown: a script that asks something is answered with nothing, and goes on.)
    $nothing = Join-Path $state 'logs\session.in'; Set-Content -LiteralPath $nothing -Value '' -NoNewline
    # (Palmline Social's variables (a session's ticket, the in-game channel's pipe and key) go to the
    # started process's environment alone, never into the line shown or said: launcher-social.ps1,
    # Get-SocialSwitches.)
    $socialEnv = if (Get-Command Get-SocialSwitches -ErrorAction SilentlyContinue) { Get-SocialSwitches } else { @{} }
    # (And where the player said to start without AVX2 all the same: the runtimes' own switch past
    # their check of the processor, for the started process alone too. launcher-pc.ps1, Get-CpuSkip.)
    if (Get-Command Get-CpuSkip -ErrorAction SilentlyContinue) {
        $skip = Get-CpuSkip
        if ($skip.Count) { $both = @{}; foreach ($k in @($socialEnv.Keys)) { $both[$k] = $socialEnv[$k] }; foreach ($k in $skip.Keys) { $both[$k] = $skip[$k] }; $socialEnv = $both; Say (T 'avx2Skipped') }
    }
    foreach ($k in @($socialEnv.Keys)) { Set-Item "Env:$k" "$($socialEnv[$k])" }
    # (The whole line, Get-StartLine, is one argument of powershell.exe, written as Windows' command
    # line takes one: a double quote in it would otherwise end it there.)
    $process = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -Command ' + (Get-Argument (Get-StartLine $a))) -WorkingDirectory (Get-Literal $script:root) -WindowStyle Hidden -PassThru -RedirectStandardInput $nothing -RedirectStandardOutput $log -RedirectStandardError "$log.err"
    foreach ($k in @($socialEnv.Keys)) { Remove-Item "Env:$k" -ErrorAction SilentlyContinue }
    # (Windows PowerShell forgets a process's exit code unless its handle was asked for while it ran.)
    $null = $process.Handle
    # (Into its job at once, before it has started anything: what it starts is then in the job too.)
    $job = Join-Session $process
    $set = Get-RunSet
    if ($script:modsOnce -and (Get-Command Set-ModsOnce -ErrorAction SilentlyContinue)) { Set-ModsOnce $false }
    $script:session = @{ process = $process; fork = $script:fork; name = $(if ($script:fork.name) { $script:fork.name } else { 'victory' }); set = $set; run = Get-RunKey $set
        # (Its own processes, for ending them and no others. And the title it plays, for the time played of it.)
        job = $job; stopping = $null; title = "$((Get-GameTitle).id)"
        began = Get-Date; first = $null; firstAt = $null; log = $log; at = @{ seen = 0; rest = '' }; atErr = @{ seen = 0; rest = '' }; said = 0; told = 0; runtimeSpoke = $false; samples = 0; sum = 0.0; last = 0.0; keep = [bool]$config.log; stopped = $false
        # (For the memory guard: its clock, what it read last and what it said; and by what the session was ended here.)
        watch = [Diagnostics.Stopwatch]::StartNew(); guardAt = 0; guard = @{ ram = $false; commit = $false; low = 0; acted = $false }; memory = $null; stoppedBy = ''; own = (-not $config.save)
        # (Every frame rate it says, for the figures beyond the mean; and for the freeze watch the
        # lines it is to look at, the times of the long submissions, and until when it has spoken.)
        readings = (New-Object Collections.Generic.List[double]); heard = @(); stall = @{ times = @(); until = 0.0 }
        # (When each of those frame rates was read, for the figures without the warm-up. And the most
        # memory seen of it: `ram` and `seen` in bytes, by the guard's looks; `said` in MB, by its own lines.)
        times = (New-Object Collections.Generic.List[double]); peak = @{ ram = 0.0; said = 0.0; seen = 0.0 }
        # (What its summary counts of its lines: launcher-history.ps1, Read-SessionLine.)
        lines = @{ errors = 0; warnings = 0; exact = 0; counted = $false; least = 0; bounded = $false; build = '' }
        # (The runtime's own Safe Mode, where it chose it by itself: Read-SafeLine, launcher-history.ps1.
        # And the first line a start that did not happen wrote to its errors: Complete-Session.)
        safe = @{ on = $false; open = $false; why = ''; fgOff = $false }; errFirst = ''
        # (The sizes of the runtime's crashes.log files now, to find what a crash adds to them: launcher-history.ps1, Get-CrashNew.)
        crashes = $(try { Get-CrashSizes } catch { @{} })
        # (For what is said of its end: its last lines, and its program where that is there now.)
        tail = (New-Object Collections.Generic.Queue[string]); program = $(if ("$($script:victory)" -and (Test-Path -LiteralPath $script:victory -PathType Leaf)) { "$($script:victory)" } else { '' })
        # (Of a program without a console: where a log of its own would be, Read-OwnLog.)
        ownLog = $(if ($script:windowed -and "$($script:victory)") { @{ dir = (Join-Path (Split-Path $script:victory) 'logs'); name = "$($script:procName)-"; file = ''; at = @{ seen = 0; rest = '' }; lookedAt = -10.0 } }) }
    Show-Start
}
# The lines a program without a console wrote into a log of its own since the last look: Palmline
# writes logs\palmline-<date>-<time>.log beside itself where it is handed no place for its output.
# The newest such log begun since the session's start is the session's. It is looked for every two
# seconds until there is one, and once more at the end; a program that writes to the launcher
# makes none, so nothing is read twice.
function Read-OwnLog($x, [bool]$ended) {
    $o = $x.ownLog
    if (-not $o) { return @() }
    if (-not $o.file) {
        $now = [double]$x.watch.Elapsed.TotalSeconds
        if (-not $ended -and $now - [double]$o.lookedAt -lt 2) { return @() }
        $o.lookedAt = $now
        $since = $x.began.ToUniversalTime().AddSeconds(-2)
        $found = @(Get-ChildItem -LiteralPath $o.dir -File -Filter "$($o.name)*.log" -ErrorAction SilentlyContinue | Where-Object { $_.CreationTimeUtc -ge $since } | Sort-Object CreationTimeUtc -Descending) | Select-Object -First 1
        if (-not $found) { return @() }
        $o.file = $found.FullName
    }
    @(Read-Lines $o.file $o.at)
}
# One look at what the title said: frame rates to the readings, its first other lines to the box.
function Step-Session {
    $x = $script:session
    if (-not $x) { return }
    $ended = $x.process.HasExited
    # (And what a program without a console wrote into a log of its own: Read-OwnLog.)
    $own = @(if ($x.ownLog) { Read-OwnLog $x $ended })
    foreach ($line in @(Read-Lines $x.log $x.at) + @(Read-Lines "$($x.log).err" $x.atErr) + $own) {
        if ($line -match '(\d+(?:\.\d+)?) fps, \d+(?:\.\d+)? ms/frame') {
            $fps = [double]::Parse($matches[1], $inv)
            if ($null -eq $x.firstAt) { $x.firstAt = [double]$x.watch.Elapsed.TotalSeconds; $x.first = Get-Date }
            $x.samples++; $x.sum += $fps; $x.last = $fps
            # (Kept for the session's figures, Get-SessionFigures: no more of them than a session of days says.)
            # (And when it was read, by the session's clock: Get-SteadyFigures.)
            if ($null -ne $x.readings -and $x.readings.Count -lt $script:readingsMost) { $x.readings.Add($fps); if ($null -ne $x.times) { $x.times.Add([double]$x.watch.Elapsed.TotalSeconds) } }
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
            # (What the session's summary counts of its lines: its ERROR lines and warnings, its frames
            # over 100 ms and the build it names. launcher-history.ps1, Read-SessionLine.)
            Read-SessionLine $x $plain
            Read-SafeLine $x $plain
            # (A line of the runtime's that puts the end down to a damaged file of the game: its
            # files are checked when the session is over. launcher-gamefiles.ps1.)
            if ($script:gameFilesOn -and -not $x.filesHint -and (Test-GameFilesLine $plain)) { $x.filesHint = $true }
            # (The card the runtime drew with, for the performance values: launcher-perf.ps1.)
            if ($script:perfReads) { Read-PerfLine $x $plain }
            # (A line of a submission that took long is the freeze watch's to look at: Step-Stall.)
            if ($plain.IndexOf('slow host submission', [StringComparison]::OrdinalIgnoreCase) -ge 0) { $x.heard = @($x.heard) + $plain }
            # (A line that names how much of the card's memory is in use: the most so far is kept.)
            if ($null -ne $x.peak) { $named = Get-VideoMemorySaid $plain; if ($null -ne $named -and $named -gt [double]$x.peak.said) { $x.peak.said = $named } }
            # (And every line is kept for a while, for what is said of the session's end.)
            if ($null -ne $x.tail) { $x.tail.Enqueue($plain.Substring(0, [math]::Min($script:tailWide, $plain.Length))); if ($x.tail.Count -gt $script:tailMost) { [void]$x.tail.Dequeue() } }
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
    # (Asked to end, and still there when its time is over: ended.)
    elseif ($x.stopping) { if ($x.watch.ElapsedMilliseconds -ge $x.stopping.until) { Stop-SessionNow $x } }
    else { Step-Guard $x }
}
# The session is over (or the window closes while it runs): its time is added, its lines kept if
# asked. This is the one place a session is written down, and it is written once: a session
# whose end is never seen here leaves nothing, and the time of one the window closes on is what
# was seen of it until then.
function Complete-Session {
    $x = $script:session
    if (-not $x) { return }
    # (The window closes on a session that was asked to end: it is given the rest of its time, and
    # what is still there then is ended, as it would have been with the window open.)
    if ($x.stopping -and -not $x.process.HasExited) {
        try { [void]$x.process.WaitForExit([int][math]::Max(0, $x.stopping.until - $x.watch.ElapsedMilliseconds)) } catch { }
        Stop-SessionNow $x
    }
    $script:session = $null
    # What the start line left running, where it came back by itself and the runtime had said no
    # frame rate: a program Windows does not wait for (one without a console) runs on while the
    # line that started it is over. Its end cannot be seen here, so no time is counted for it.
    $unseen = @()
    if ($x.process.HasExited -and -not $x.stopped -and $null -eq $x.firstAt) {
        $left = @(Get-SessionProcesses $x | Where-Object { $_ -ne $x.process.Id })
        if ($left.Count) { $unseen = @(Get-Process -Id $left -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -ne 'conhost' } | ForEach-Object { "$($_.ProcessName).exe" } | Select-Object -Unique) }
    }
    # (The most memory it had taken, asked of the job while it is still held: Get-SessionPeaks.)
    $peaks = if ($null -ne $x.peak) { Get-SessionPeaks $x }
    # (The job is let go of: what still runs in it, runs on.)
    if ($x.job -is [IntPtr] -and $x.job -ne [IntPtr]::Zero) { try { [VIctoryLauncher.Session]::Close($x.job) } catch { }; $x.job = [IntPtr]::Zero }
    # (By the session's own clock, not the computer's time.)
    $whole = [int][math]::Floor([double]$x.watch.Elapsed.TotalSeconds)
    # What it ended with, where it ended by itself ('' where the window closes on it, or where its
    # runtime was ended here): kept with the session, and said if it is not 0.
    $code = ''
    if ($x.process.HasExited -and -not $x.stopped) { try { $code = [int]$x.process.ExitCode } catch { } }
    # (The start line's own code where no program ran in it (Get-StartLine): a start that did not
    # happen, said as such with its cause and the first line it wrote to its errors, with no code
    # of a program. Where the runtime spoke after all, a start script started it in a way that
    # gives no code back: no code then, and nothing more.)
    $notStarted = "$code" -ne '' -and "$code" -eq "$($script:notStartedCode)"
    if ("$code" -eq "$($script:notStartedCode)" -and ($x.runtimeSpoke -or $null -ne $x.firstAt)) { $notStarted = $false; $code = '' }
    # Why it ended, where its last lines, its code or its end here say something known
    # (launcher-history.ps1, Get-SessionCause): kept with the session as the last value of its
    # entry, and said in one line under its code. It is only said: nothing is done about it.
    # (Not of a session whose program runs on unseen: that one has not ended.)
    # (What the runtime wrote down of a crash in this session, launcher-history.ps1, Get-CrashNew: its
    # lines are looked at with the last lines for the cause, and its first line is said below.)
    $crash = $null
    if ($null -ne $x.crashes -and $x.process.HasExited -and -not $unseen.Count) { try { $crash = Get-CrashNew $x.crashes $x.began } catch { } }
    $cause = $null
    if ($null -ne $x.tail -and -not $unseen.Count) {
        $gone = [bool]("$($x.program)" -and -not (Test-Path -LiteralPath $x.program -PathType Leaf))
        # (Windows' own record of a card it reset by its time limit while the session ran, event
        # 4101 of "Display" in the System log ("Display driver ... stopped responding and has
        # successfully recovered"), on every card: asked only of a session that ended with an
        # error, and put among its last lines in a line of the launcher's for causeTdr. Only read.)
        $tail = @($x.tail.ToArray())
        if ($crash) { $tail += @($crash.lines) }
        if ("$code" -and $code -ne 0 -and -not $notStarted) {
            try { if (@(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Display'; Id = 4101; StartTime = $x.began } -MaxEvents 1 -ErrorAction Stop).Count) { $tail += 'launcher: Windows reset the display driver during the session (System log, Display 4101)' } } catch { }
        }
        $cause = Get-SessionCause $tail $code "$($x.stoppedBy)" ($null -ne $x.firstAt) $gone
    }
    if ($notStarted) {
        $code = ''
        if (-not $cause) { $cause = @($script:causes | Where-Object { $_.key -eq 'causeNotStarted' })[0] }
        $x.errFirst = Get-Short "$(@(Read-Lines "$($x.log).err" @{ seen = 0; rest = '' }) + @(Read-Lines $x.log @{ seen = 0; rest = '' }) | ForEach-Object { "$_".Trim() } | Where-Object { $_ } | Select-Object -First 1)" 300
    }
    # (The runtime's own Safe Mode, where it chose it by itself (not asked for here): kept with the
    # session's settings, a copy of them, so that the run they are counted with stays as it was.)
    $setKept = $x.set
    if ($x.safe -and $x.safe.on -and -not $x.set.safe) {
        $setKept = @{}; foreach ($k in @($x.set.Keys)) { $setKept[$k] = $x.set[$k] }
        $setKept.safeBy = 'runtime'; $setKept.safeWhy = "$($x.safe.why)"; if ($x.safe.fgOff) { $setKept.fgOff = $true }
    }
    if ($null -ne $x.firstAt) {
        # (The time counts from the first frame rate said: what comes before is start-up. A time of
        # more than a day is said and kept with the entry, but added to no total: Test-SessionTime.)
        $seconds = [int](Get-SessionSeconds $x); $now = (Get-Date).ToString('yyyy-MM-dd HH:mm', $inv)
        $counts = $seconds -le $script:sessionMost
        if ($counts) { $x.fork.seconds = [int]$x.fork.seconds + $seconds }
        $x.fork.played = $now
        $run = $x.fork.runs[$x.run]; if ($run) { if ($counts) { $run.seconds = [int]$run.seconds + $seconds }; $run.played = $now }
        Say (T 'sessionEnd' @((Format-Time $seconds), ($x.sum / $x.samples), $x.samples))
        if (-not $counts) { Say (T 'sessionTooLong' @((Format-Time $script:sessionMost))) }
        # (The eighth value: the title it played, as MicrosoftGame.config names it. The time played of a
        # title, and when it was played last, are read from these entries: Get-TitlePlayed.)
        $values = @($x.name, $seconds, [math]::Round($x.sum / $x.samples, 1), $x.samples, "$($config.save)", $code, "$($x.stoppedBy)", "$($x.title)")
        # (Behind it, where the readings were kept: the median, the low end, the worst reading, and
        # the seconds from the start to the first reading. They stand at the end, so that a
        # launcher from before, which reads the first eight by their places, finds what it knows
        # where it was and keeps the rest as it is.)
        $figures = Get-SessionFigures $x.readings
        if ($figures) {
            $values += $figures.median, $figures.low, $figures.worst, [math]::Round([double]$x.firstAt, 1)
            Say (T 'figures' @($figures.median, $figures.low, $figures.worst, (Format-Time $x.firstAt)))
            # (With the fork and with these settings: those of the session played last.)
            foreach ($kept in @($x.fork, $run)) { if ($kept) { $kept.lastMedian = $figures.median; $kept.lastLow = $figures.low; $kept.lastWorst = $figures.worst } }
        }
        # (Under that line two more: the low figures without the warm-up, and the peaks of memory.
        # Kept with the fork too, as those of the session played last.)
        $more = @(if ($peaks) { Get-SessionMore $x $peaks })
        if ($more.Count) {
            $two = Get-FiguresMore $more
            foreach ($line in $two.steady, $two.peaks) { if ($line) { Say $line } }
            $x.fork.lastMore = $more
        }
        # (The cause's key is the thirteenth value, wherever there is one: the four places of the
        # figures stay empty before it where no readings were kept, so that no value moves.)
        if ($cause) { while ($values.Count -lt 12) { $values += '' }; $values += "$($cause.key)" }
        # (And behind the cause's place stand those seven values, the fourteenth to the twentieth:
        # the places before them stay empty where there is no cause or no figure, in the same way.)
        if ($more.Count) { while ($values.Count -lt 13) { $values += '' }; $values += $more }
        # (The twenty-first: the mean frame rate without the warm-up, Get-SteadyMean, where there is
        # one; the places before it stay empty where there is nothing for them, as above.)
        $calm = Get-SteadyMean $x.readings $x.times
        if ($null -ne $calm) { while ($values.Count -lt 20) { $values += '' }; $values += $calm }
        # (The twenty-second to the twenty-seventh: what the session's summary says beyond all that,
        # launcher-history.ps1, Get-SessionLast; the places before them stay empty as above.)
        while ($values.Count -lt 21) { $values += '' }; $values += @(Get-SessionLast $x)
        Add-History 'session' 'hSession' $values $setKept
        # (Its performance values, shared anonymously where the player ticked it: launcher-perf.ps1.)
        if ($script:perfReads) { try { Send-PerfSample $x $values $setKept } catch { } }
    }
    elseif ($unseen.Count) { Say (T 'sessionUnseen' @($unseen -join ', ')); Add-History 'session' 'hSessionUnseen' @($x.name, ($unseen -join ', '), "$($x.title)") }
    # (Of a session that said no frame rate the cause's key is the fifth value.)
    # (A start in which no program ran: an entry of its own, with its cause and the first line of its errors.)
    elseif ($notStarted) { Say (T 'sessionNotStarted'); Add-History 'session' 'hStartFailed' @($x.name, "$(if ($cause) { $cause.key })", "$($x.errFirst)") }
    else { Say (T 'sessionEndNone' @((Format-Time $whole))); Add-History 'session' 'hSessionNone' (@($x.name, $whole, $code, "$($x.stoppedBy)") + @(if ($cause) { "$($cause.key)" })) $(if (-not [object]::ReferenceEquals($setKept, $x.set)) { $setKept }) }
    Show-Memory; Show-Game
    # (Where the fork kept its own data in this session is remembered for the saves' backup.)
    if ($x.own) { Find-ForkData $x.fork $x.began }
    # (The first tab's part "Play": the time and the frame rate with this session, and how far the save is now.)
    if ($ui.PlaySave) { Show-PlayMain }
    if ("$code" -and $code -ne 0) { Say (T 'sessionFailed' @((Get-Exit $code).text)) }
    if ($cause) { Say "⚠ $(T $cause.key)" }
    # (Of a cause that `show`s it, the runtime's own line that fits, whole: it names what the card refused.)
    if ($cause -and $cause.show) { $own = Get-CauseLine $tail $cause.pattern; if ($own) { Say "   $own" } }
    if ($notStarted -and $x.errFirst) { Say "   $($x.errFirst)" }
    # (A crash the runtime wrote down: its first line, through the replacements of "Pack the logs",
    # in the lines and as an entry of the history beside the session's.)
    if ($crash -and $crash.first) {
        $first = Get-Short (Get-HiddenLine $crash.first) 300
        Say "⚠ $(T 'sessionCrashed' @($first))"
        Add-History 'session' 'hCrash' @($x.name, $first)
    }
    if ($setKept.safeBy -eq 'runtime') { Say (T $(if ($setKept.fgOff) { 'safeByRuntimeFg' } else { 'safeByRuntime' }) @($(if ($setKept.safeWhy) { $setKept.safeWhy } else { '-' }))) }
    if ($x.keep -and $x.process.HasExited) {
        try {
            $kept = Join-Path $state ('logs\{0}-{1}.log' -f ($x.name -replace '[^A-Za-z0-9_.-]+', '-'), $x.began.ToString('yyyyMMdd-HHmm'))
            Get-Content -LiteralPath (@("$($x.log).err", $x.log) + @(if ($x.ownLog -and $x.ownLog.file) { $x.ownLog.file })) -ErrorAction SilentlyContinue | Set-Content -LiteralPath $kept -Encoding utf8
            Say (T 'sessionLog' @($kept))
        } catch { }
    }
    # (A log report of the session, where the player said yes to them, packed before its lines are
    # removed: launcher-reports.ps1. Not of a session whose program runs on unseen.)
    # (Safe Mode for that one start, a suggestion of a message about a report: off again.)
    if ($config.safeOnce -and (Get-Command Reset-SafeOnce -ErrorAction SilentlyContinue)) { Reset-SafeOnce }
    if ($x.process.HasExited -and -not $unseen.Count -and (Get-Command Start-SessionReport -ErrorAction SilentlyContinue)) { Start-SessionReport $x $(if ($notStarted) { 'not-started' } else { $code }) $whole }
    # (The session's own copy of its lines, whatever "Log the session" says, after the report, which
    # takes the copies of the sessions before it: launcher-history.ps1, Save-SessionCopy.)
    if ($x.process.HasExited -and $keep) { try { [void](Save-SessionCopy $x) } catch { } }
    # (The two files the lines went to are of this session only.)
    if ($x.process.HasExited) { Remove-Item -LiteralPath $x.log, "$($x.log).err", (Join-Path (Split-Path $x.log) 'session.in') -ErrorAction SilentlyContinue }
    # (What was changed in Palmline's in-game menu: its start settings taken over, and its controls
    # read again. launcher-startfile.ps1, launcher-bindings.ps1.)
    if ($x.process.HasExited) {
        if (Get-Command Read-StartFile -ErrorAction SilentlyContinue) { Read-StartFile }
        if (Get-Command Reset-BindRead -ErrorAction SilentlyContinue) { Reset-BindRead }
    }
    # (A session that ended on a damaged file of the game, as its runtime says: the files are
    # checked at once and asked about by name. launcher-gamefiles.ps1.)
    if ($script:gameFilesOn -and $x.process.HasExited -and -not $unseen.Count) {
        try { Invoke-GameFilesAfterSession $x @(if ($null -ne $x.tail) { $x.tail.ToArray() }) $crash } catch { }
    }
    Save-Config
    Show-Forks; Show-Fork
    # (Palmline Social: the sync after the game, or the start into the session the game asked for.
    # launcher-social.ps1, Invoke-SocialAfterGame.)
    if (Get-Command Invoke-SocialAfterGame -ErrorAction SilentlyContinue) { Invoke-SocialAfterGame }
}

# ---- The memory guard ----
# While a session runs, once a second: how much physical memory is free, and how much is left of
# the commit limit (what Windows can still promise: memory and page file together). A title that
# asks for more than there is, is ended by Windows without a word; so the launcher says before
# that it is getting close. Under the first pair of limits it says so, once a session for each of
# the two. Under the second pair, at two readings in a row (one dip alone ends no game), it does
# what is chosen under DISPLAY AND SESSION (`guard`): one more line and nothing else ('warn', the
# default), a question ('ask'), or the session's end ('end'). The limits are launcher.json's, in
# GB (0: that one is not looked at).
# Windows is asked through a type of its own, made when it is first needed. Where that cannot be
# made, or Windows does not answer, there is no reading, and the guard does nothing.
$script:memoryText = @'
using System;
using System.Runtime.InteropServices;

namespace VIctoryLauncher
{
    public static class Memory
    {
        [StructLayout(LayoutKind.Sequential)]
        struct Status
        {
            public uint Length, Load;
            public ulong TotalPhys, AvailPhys, TotalPageFile, AvailPageFile, TotalVirtual, AvailVirtual, AvailExtendedVirtual;
        }

        [DllImport("kernel32.dll", SetLastError = true)]
        [return: MarshalAs(UnmanagedType.Bool)]
        static extern bool GlobalMemoryStatusEx(ref Status status);

        // The bytes of physical memory that are free, and of the commit limit that are left
        // (ullAvailPhys, ullAvailPageFile); nothing where Windows does not say.
        public static double[] Read()
        {
            Status status = new Status();
            status.Length = (uint)Marshal.SizeOf(typeof(Status));
            if (!GlobalMemoryStatusEx(ref status)) return null;
            return new double[] { status.AvailPhys, status.AvailPageFile };
        }
    }
}
'@
$script:memoryType = $null
# The reading, in GB (`ram`, `commit`); $null where there is none.
function Get-Memory {
    if ($null -eq $script:memoryType) {
        $script:memoryType = $false
        try { if (-not ('VIctoryLauncher.Memory' -as [type])) { Add-Type -TypeDefinition $script:memoryText -ErrorAction Stop }; $script:memoryType = $true } catch { }
    }
    if (-not $script:memoryType) { return $null }
    try {
        $read = [VIctoryLauncher.Memory]::Read()
        if ($null -eq $read -or $read.Count -lt 2) { return $null }
        @{ ram = [double]$read[0] / 1GB; commit = [double]$read[1] / 1GB }
    } catch { $null }
}
function Get-GuardLimits { @{ warnRam = [double]$config.guardWarnRam; warnCommit = [double]$config.guardWarnCommit; actRam = [double]$config.guardActRam; actCommit = [double]$config.guardActCommit } }
# What one reading comes to, as the steps to take: 'warnRam' and 'warnCommit' (each once a
# session), and 'act' (once a session, at the second reading in a row under a limit of the second
# pair). `$seen` is what the session remembers of it.
function Get-GuardSteps($seen, $ram, $commit, $limits) {
    $under = { param($value, $limit) [double]$limit -gt 0 -and [double]$value -lt [double]$limit }
    $steps = @()
    if ((& $under $ram $limits.warnRam) -and -not $seen.ram) { $seen.ram = $true; $steps += 'warnRam' }
    if ((& $under $commit $limits.warnCommit) -and -not $seen.commit) { $seen.commit = $true; $steps += 'warnCommit' }
    if ((& $under $ram $limits.actRam) -or (& $under $commit $limits.actCommit)) { $seen.low = [int]$seen.low + 1 } else { $seen.low = 0 }
    if ($seen.low -ge 2 -and -not $seen.acted) { $seen.acted = $true; $steps += 'act' }
    $steps
}
# (Beside the window's last line while a session runs: the guard's two readings.)
function Show-Memory {
    $x = $script:session
    $ui.FootMemory.Text = if ($x -and $x.memory) { T 'footMemory' @($x.memory.ram, $x.memory.commit) } else { '' }
}
# The second pair of limits is passed: what is chosen is done. (Where that is the session's end,
# it is ended as "end it" ends it: Stop-Session, its windows asked first.)
function Invoke-Guard($x, $now) {
    $limits = Get-GuardLimits
    switch ("$($config.guard)") {
        'end' { Say (T 'guardEnds' @($now.ram, $now.commit, $limits.actRam, $limits.actCommit)); Stop-Session $x 'guard' }
        'ask' {
            # (The question is put where it is seen; the timer goes on looking while it waits, and a
            # session that ended by itself meanwhile is not this one any more.)
            try { if ($window.WindowState -eq 'Minimized') { $window.WindowState = 'Normal' }; [void]$window.Activate() } catch { }
            if (Show-Ask (T 'askGuardTitle') (T 'askGuard' @($now.ram, $now.commit, "`n", [int]$config.stopGrace)) (T 'askGuardYes') (T 'askGuardNo')) {
                if ([object]::ReferenceEquals($script:session, $x)) { Say (T 'guardEnds' @($now.ram, $now.commit, $limits.actRam, $limits.actCommit)); Stop-Session $x 'guard' }
            } else { Say (T 'guardKept' @($now.ram, $now.commit)) }
        }
        default { Say (T 'guardAct' @($now.ram, $now.commit)) }
    }
}
# ---- The freeze watch ----
# A runtime of this family writes a warning when one submission to the graphics driver took
# long: a line with the words "slow host submission" and how long it took, as its logger writes
# a line's fields (`ms=1234` behind the words; `"ms":1234` where its lines are JSON). Several
# long ones in a row are a driver that stalls, and with it the whole desktop. The launcher only
# reads these lines (Step-Session notes them, each look of the timer brings them here): at
# `$script:stallNeed` lines that state `$script:stallLong` seconds or more within
# `$script:stallSpan` seconds it says so and does what is chosen for the memory guard (a line
# and nothing else, a question, or the session's end). It speaks once an episode: as long as
# such lines keep coming, and for `$script:stallRest` seconds after the last, it has said so.
# A line that states no time is not counted, and a fork that words it differently never
# brings the watch to speak.
$script:stallLong = 1.0; $script:stallNeed = 3; $script:stallSpan = 30.0; $script:stallRest = 60.0
# The seconds such a line states; $null where it is no such line or states no time. Read with
# care: a time as a field in milliseconds or in seconds (ms=, elapsed_ms=, "ms":, secs=), looked
# for behind the words first and then before them; or, behind the words only, a time written out
# with its unit (1234 ms, 1.2s). (Not before them: a line may begin with the time it was written at.)
function Get-StallSeconds($line) {
    $text = "$line"
    $at = $text.IndexOf('slow host submission', [StringComparison]::OrdinalIgnoreCase)
    if ($at -lt 0) { return $null }
    $number = '(\d{1,9}(?:\.\d{1,9})?)'
    $behind = $text.Substring($at + 'slow host submission'.Length)
    foreach ($part in $behind, $text.Substring(0, $at)) {
        if ($part -match ('(?i)(?<![A-Za-z])(?:[a-z]+_)?(?:ms|millis|milliseconds)"?\s*[=:]\s*"?' + $number + '(?![\d.])')) { return [double]::Parse($matches[1], $inv) / 1000 }
        if ($part -match ('(?i)(?<![A-Za-z])(?:[a-z]+_)?(?:s|secs?|seconds)"?\s*[=:]\s*"?' + $number + '(?![\d.])')) { return [double]::Parse($matches[1], $inv) }
    }
    if ($behind -match ('(?i)(?<![\w.])' + $number + '\s?(ms|milliseconds?|s|secs?|seconds?)(?![A-Za-z])')) {
        $took = [double]::Parse($matches[1], $inv)
        if ($matches[2] -like 'm*') { $took /= 1000 }
        return $took
    }
    $null
}
# One such line that states `$seconds`, read at the session's time `$now`: what the watch is to
# speak of now (`count` lines within the span, the `longest` of them), or nothing. `$seen` is
# what the session remembers of it: `times` (the long ones of the last seconds: `at` and `took`
# each) and `until` (it has spoken, and is quiet up to then).
function Get-StallStep($seen, $seconds, [double]$now) {
    if ($null -eq $seconds -or [double]$seconds -lt $script:stallLong) { return $null }
    if ($now -lt [double]$seen.until) { $seen.until = $now + $script:stallRest; return $null }
    $seen.times = @(@($seen.times) | Where-Object { $now - [double]$_.at -le $script:stallSpan }) + @{ at = $now; took = [double]$seconds }
    if ($seen.times.Count -lt $script:stallNeed) { return $null }
    $longest = 0.0; foreach ($one in $seen.times) { if ($one.took -gt $longest) { $longest = $one.took } }
    $step = @{ count = $seen.times.Count; longest = $longest }
    $seen.times = @(); $seen.until = $now + $script:stallRest
    $step
}
# The watch speaks: what is chosen for the memory guard is done. (Where that is the session's
# end, it is ended as "end it" ends it: Stop-Session, its windows asked first.)
function Invoke-Stall($x, $step) {
    $said = @($step.count, [int]$script:stallSpan, $step.longest)
    switch ("$($config.guard)") {
        'end' { Say (T 'stallEnds' $said); Stop-Session $x 'stall' }
        'ask' {
            try { if ($window.WindowState -eq 'Minimized') { $window.WindowState = 'Normal' }; [void]$window.Activate() } catch { }
            if (Show-Ask (T 'askStallTitle') (T 'askStall' @($step.count, [int]$script:stallSpan, $step.longest, "`n", [int]$config.stopGrace)) (T 'askGuardYes') (T 'askGuardNo')) {
                if ([object]::ReferenceEquals($script:session, $x)) { Say (T 'stallEnds' $said); Stop-Session $x 'stall' }
            } else { Say (T 'stallKept') }
        }
        default { Say (T 'stallWarn' $said) }
    }
}
# (Each look of the window's timer, by way of Step-Guard.) The lines Step-Session noted since
# the last look, each counted at the session's time now.
function Step-Stall($x) {
    $lines = @($x.heard)
    if (-not $lines.Count) { return }
    $x.heard = @()
    $now = [double]$x.watch.Elapsed.TotalSeconds
    foreach ($line in $lines) {
        $step = Get-StallStep $x.stall (Get-StallSeconds $line) $now
        if ($step) { Invoke-Stall $x $step }
    }
}
# One look of the guard (each look of the window's timer comes by here; it reads once a second).
# (The freeze watch first: it has lines to look at or it has not, whatever the memory is.)
function Step-Guard($x) {
    Step-Stall $x
    if ($x.watch.ElapsedMilliseconds -lt $x.guardAt) { return }
    $x.guardAt = $x.watch.ElapsedMilliseconds + 1000
    # (With the same look: what the session's own processes hold, for its peaks.)
    if ($null -ne $x.peak) { Step-Peaks $x }
    $now = Get-Memory
    if (-not $now) { return }
    $x.memory = $now
    Show-Memory
    $limits = Get-GuardLimits
    foreach ($step in @(Get-GuardSteps $x.guard $now.ram $now.commit $limits)) {
        switch ($step) {
            'warnRam' { Say (T 'guardLowRam' @($now.ram, $limits.warnRam)) }
            'warnCommit' { Say (T 'guardLowCommit' @($now.commit, $limits.warnCommit)) }
            'act' { Invoke-Guard $x $now }
        }
    }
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
# (Three bars show it: under PREPARATION, on the Forks tab, and on the first tab's part "Play".)
function Get-BarTabs { @('', '2', '3') | Where-Object { $ui["ProgFill$_"] } }
function Set-BarNow {
    # (Without animation: for a picture of the window, which has no frames.)
    foreach ($tab in Get-BarTabs) {
        $fill = $ui["ProgFill$tab"]; $wide = [math]::Max(0.0, $ui["ProgTrack$tab"].ActualWidth)
        $fill.BeginAnimation([Windows.FrameworkElement]::WidthProperty, $null); $fill.RenderTransform.BeginAnimation([Windows.Media.TranslateTransform]::XProperty, $null)
        if ($script:barMode -eq 'sweep') { $fill.Width = $wide * 0.3; $fill.RenderTransform.X = $wide * 0.35 } else { $fill.Width = $wide * $script:barPart; $fill.RenderTransform.X = 0 }
    }
}
function Set-BarPart($part) {
    $script:barPart = $part
    $glide = $script:barMode -eq 'part'
    foreach ($tab in Get-BarTabs) {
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
    foreach ($tab in Get-BarTabs) {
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
    foreach ($tab in Get-BarTabs) { $ui["Prog$tab"].Visibility = 'Visible' }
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
    foreach ($tab in Get-BarTabs) { $ui["ProgText$tab"].Text = $text; $ui["ProgNote$tab"].Text = $note }
}
function Hide-Progress {
    foreach ($tab in Get-BarTabs) { $ui["Prog$tab"].Visibility = 'Collapsed' }
    $script:barMode = ''; $script:barPart = 0.0
    foreach ($tab in Get-BarTabs) {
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
function Say($text) { foreach ($box in @($ui.Out, $ui.Out2, $ui.Out3) | Where-Object { $_ }) { $box.AppendText("$text`r`n"); $box.ScrollToEnd() } }
# A question, asked in the window's own look and not in a box of Windows': a card over the
# window, which is dimmed meanwhile and waits. `$yes` and `$no` are what its two buttons say
# (Esc is no). True if the answer is yes. With `$shot`, the card is rendered to that file and
# nothing is asked (for whoever changes its look). With `$other`, a third button of that name
# stands between the two: pressed, the answer is the text 'other' (to be compared as a text:
# "$answer" -eq 'other'), and a question without it answers as it always did.
function Show-Ask($title, $text, $yes, $no, $shot = '', $other = '') {
    [xml]$form = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="VIctory" SizeToContent="WidthAndHeight" ResizeMode="NoResize" WindowStartupLocation="CenterOwner" ShowInTaskbar="False"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" FontFamily="Segoe UI Variable Text, Segoe UI" Foreground="#f5eef7" UseLayoutRounding="True">
  <Border x:Name="Card" Margin="30" CornerRadius="16" Background="#fb1b1224" BorderBrush="#99e2cce8" BorderThickness="1" Padding="26,22,26,20" Width="560">
    <Border.Effect><DropShadowEffect Color="#fd8ab4" BlurRadius="36" ShadowDepth="0" Opacity="0.4"/></Border.Effect>
    <StackPanel>
      <Grid>
        <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
        <Border Width="38" Height="38" CornerRadius="19" VerticalAlignment="Top" Margin="0,2,16,0">
          <Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#fd8ab4" Offset="0"/><GradientStop Color="#ffb38a" Offset="1"/></LinearGradientBrush></Border.Background>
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
    $box.Title = $script:appName
    $card = $box.FindName('Card'); $box.FindName('Head').Text = "$title"; $box.FindName('Body').Text = "$text"
    $refuse = New-Object Windows.Controls.Button
    $refuse.Style = $window.FindResource('Quiet'); $refuse.Content = "$no"; $refuse.IsCancel = $true; $refuse.FontSize = 13; $refuse.MinWidth = 110; $refuse.Margin = New-Object Windows.Thickness 0, 0, 10, 0; $refuse.VerticalAlignment = 'Center'
    $accept = New-Object Windows.Controls.Button
    $accept.Style = $window.FindResource('Go'); $accept.Content = "$yes"; $accept.FontSize = 13.5; $accept.VerticalAlignment = 'Center'
    $accept.Add_Click({ param($from, $e) [Windows.Window]::GetWindow($from).DialogResult = $true })
    # (A question with one answer only, no `$no`: its button is the one Escape gives too.)
    if ("$no") { [void]$box.FindName('Buttons').Children.Add($refuse) } else { $accept.IsCancel = $true }
    if ("$other") {
        $third = New-Object Windows.Controls.Button
        $third.Style = $window.FindResource('Quiet'); $third.Content = "$other"; $third.FontSize = 13; $third.MinWidth = 110; $third.Margin = New-Object Windows.Thickness 0, 0, 10, 0; $third.VerticalAlignment = 'Center'
        $third.Add_Click({ param($from, $e) $asked = [Windows.Window]::GetWindow($from); $asked.Tag = 'other'; $asked.DialogResult = $false })
        [void]$box.FindName('Buttons').Children.Add($third)
    }
    [void]$box.FindName('Buttons').Children.Add($accept)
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
    try {
        $answer = [bool]$box.ShowDialog()
        if (-not $answer -and "$($box.Tag)" -eq 'other') { 'other' } else { $answer }
    } finally { $ui.Shade.Visibility = 'Collapsed' }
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
    if (-not $script:victory -or $script:research) { $ui.Start.IsEnabled = $false }
    # (The driver's cache this clears is NVIDIA's: without one there is nothing to clear.)
    if (-not (Test-Path -LiteralPath $driverCache)) { $ui.Clear.IsEnabled = $false }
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
            $n = 0; foreach ($f in $files) { try { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop; $n++ } catch { } }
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
        # (The sample check of the game's files: launcher-gamefiles.ps1.)
        if ($step.samples) { $step.check = Start-GameSamples $step.samples; return }
        $step.check = New-Object VIctoryLauncher.FileCheck
        $step.check.Start($step.game, [math]::Min(8, (Get-Load).cores))
        return
    }
    $out = Join-Path $state "launcher-$($step.kind).out"
    Remove-Item -LiteralPath $out, "$out.err" -ErrorAction SilentlyContinue
    $step.out = $out; $step.at = @{ seen = 0; rest = '' }; $step.atErr = @{ seen = 0; rest = '' }; $step.lines = New-Object Collections.Generic.List[string]
    # (Of a download's or a build's lines the last are kept, as a session's are: a step that fails
    # is looked at for what they say. launcher-forks.ps1, "Why a build or a download failed".)
    $step.tail = New-Object Collections.Generic.Queue[string]; $step.fault = $null; $step.errorLines = @()
    if ($step.kind -eq 'tool') {
        # A program other than the runtime (git, cargo, winget), in a folder of its own. What it is
        # called with may be known only now (a build's, once the download is there).
        # (A step may say first that it cannot be done yet, and why: then nothing is run.)
        if ($step.ready -is [scriptblock] -and -not (& $step.ready $step)) { $script:queue.Clear(); $script:step = $null; return }
        $list = @(if ($step.args -is [scriptblock]) { & $step.args $step } else { $step.args })
        # (Git never asks for a sign-in here: see $script:gitQuiet.)
        if ([IO.Path]::GetFileName("$($step.exe)") -ieq 'git.exe' -and $list.Count -and $script:gitQuiet) { $list = @($script:gitQuiet) + $list }
        $dir = if ($step.dir -is [scriptblock]) { & $step.dir $step } else { $step.dir }
        if (-not $dir -or -not (Test-Path -LiteralPath $dir -PathType Container)) { $dir = $state }
        if (-not $list.Count -or -not $step.exe) { Say (T 'stepNothing'); $script:queue.Clear(); $script:step = $null; return }
        $line = @($list | ForEach-Object { if ("$_" -match '[\s"]') { '"' + "$_".TrimEnd('\').Replace('"', '\"') + '"' } else { "$_" } }) -join ' '
        Say "> $([IO.Path]::GetFileNameWithoutExtension($step.exe)) $line"
        try {
            $step.process = Start-Process -FilePath $step.exe -ArgumentList $line -WorkingDirectory (Get-Literal $dir) -WindowStyle Hidden -PassThru -RedirectStandardOutput $out -RedirectStandardError "$out.err" -ErrorAction Stop
            $null = $step.process.Handle
            $step.job = Join-Step $step.process
            Set-StepLoad $step.process
        } catch { Say "! $($_.Exception.Message)"; $script:queue.Clear(); $script:step = $null }
        return
    }
    # (The fork's own cache folder, if the launcher gives it one: see Get-PathSettings.)
    $paths = Get-PathSettings
    $cache = $paths.VICTORY_CACHE_DIR
    if ($cache) { $env:VICTORY_CACHE_DIR = $cache } elseif ($null -ne $script:cacheWas) { $env:VICTORY_CACHE_DIR = $script:cacheWas } else { Remove-Item Env:VICTORY_CACHE_DIR -ErrorAction SilentlyContinue }
    # (By the names a renamed project's program reads it from as well; and a name that is another
    # fork's is put back to what it was.)
    foreach ($name in @($script:folderWas.Keys)) {
        $value = if ($paths.Contains($name)) { $paths[$name] } else { $script:folderWas[$name] }
        if ($null -ne $value) { Set-Item "Env:$name" $value } else { Remove-Item "Env:$name" -ErrorAction SilentlyContinue }
    }
    Get-ChildItem Env:VICTORY_* | Where-Object { $_.Name -notin 'VICTORY_CONFIG', 'VICTORY_GAME_DIR', 'VICTORY_CACHE_DIR', 'VICTORY_DATA_DIR' } | ForEach-Object { Remove-Item "Env:$($_.Name)" }
    # (A switch by another name than the upstream's (Palmline's) is set for the step alone and put
    # back at once, as its data folder below: no VICTORY_* sweep takes it away again, and a start
    # afterwards would inherit it.)
    # (A runtime of larp's family: the switches of a start as they are now, when the step begins.)
    if ($script:kin -and $step.kind -in 'shaders', 'warm') { $step.env = Get-StepSettings @{} }
    $was = @{}
    foreach ($k in $step.env.Keys) { if ("$k" -notlike 'VICTORY_*') { $was["$k"] = [Environment]::GetEnvironmentVariable("$k") }; Set-Item "Env:$k" $step.env[$k] }
    $step.began = Get-Date; $step.said = $step.began
    $fixed = Get-StarterSettings
    if ($fixed.Count -and $step.kind -in 'shaders', 'warm') { Say (T 'preparedWith' @($fixed.Count, "scripts\$($script:starter).ps1")) }
    # (How many shaders there are is what the last translation counted, if there was one.)
    if ($step.kind -eq 'shaders') { $step.total = [int]$script:fork.shaderCount }
    # (Palmline's preparation reads its data folder too, its settings.ini, which may name another
    # folder for its pipelines: given the one a start is given, for the step alone, and in this
    # process put back as it was at once.)
    if ($script:kin) { foreach ($k in @($paths.Keys | Where-Object { "$_" -like '*_DATA_DIR' })) { if (-not $was.ContainsKey("$k")) { $was["$k"] = [Environment]::GetEnvironmentVariable("$k") }; [Environment]::SetEnvironmentVariable("$k", "$($paths[$k])") } }
    try { $step.process = Start-Process -FilePath $script:victory -ArgumentList $step.args -WorkingDirectory (Get-Literal $script:root) -WindowStyle Hidden -PassThru -RedirectStandardOutput $out -RedirectStandardError "$out.err" }
    finally { foreach ($k in $was.Keys) { [Environment]::SetEnvironmentVariable($k, $was[$k]) } }
    # (Windows PowerShell forgets a process's exit code unless its handle was asked for while it ran.)
    $null = $step.process.Handle
    $step.job = Join-Step $step.process
    Set-StepLoad $step.process
}
# ---- A step's own processes, and their end ----
# A step's program (the runtime's shaders or warm, git, cargo, ...) is put into a job of its own
# right after its start, as a session's is (Join-Session), and all it starts is in that job too:
# the runtime's warm-up builds the pipelines in processes of its own. That job is one Windows
# ends with everything in it when the launcher's handle to it is closed (JoinEnding): when the
# step is cancelled, when the window is closed while it runs, and when the launcher ends in any
# other way. A step that went on after its window was closed ran beside the next attempt, and
# both took far longer. Only what the launcher started is ended: the step's job and its tree.
function Join-Step($process) {
    if (-not $process -or -not (Test-SessionType)) { return [IntPtr]::Zero }
    try { [VIctoryLauncher.Session]::JoinEnding($process.Handle) } catch { [IntPtr]::Zero }
}
# The step's program and all it started, ended: first by their parents (what began before it was
# put into its job is among them), then the job with what is still in it; without the type that
# asks Windows, through taskkill. Waited for a moment, so that its files are let go.
function Stop-StepNow($s) {
    if (-not $s -or -not $s.process) { return }
    $s.stopped = $true
    if (Test-SessionType) {
        try { if (-not $s.process.HasExited) { [void][VIctoryLauncher.Session]::EndTree($s.process.Id) } } catch { }
        try { if ($s.job -is [IntPtr] -and $s.job -ne [IntPtr]::Zero) { [void][VIctoryLauncher.Session]::End($s.job) } } catch { }
    } else {
        try { if (-not $s.process.HasExited) { & taskkill /PID $s.process.Id /T /F 2>$null | Out-Null } } catch { }
    }
    try { [void]$s.process.WaitForExit(3000) } catch { }
}
# The launcher's handle to a step's job let go once the step is over (what it left running ends with it).
function Close-StepJob($s) {
    if ($s -and $s.job -is [IntPtr] -and $s.job -ne [IntPtr]::Zero) { try { [VIctoryLauncher.Session]::Close($s.job) } catch { }; $s.job = [IntPtr]::Zero }
}
# The window closes: nothing more is queued, and a step that runs is ended with all it started
# (a check of the game's files, which runs in the launcher itself, is told to stop). Kept in the
# history as cancelled.
function Stop-StepAtClose {
    $script:queue.Clear()
    $s = $script:step
    if (-not $s) { return }
    $script:step = $null
    if ($s.check) { $s.check.Stop = $true; return }
    if ($s.process -and -not $s.process.HasExited) {
        Stop-StepNow $s
        try { Add-History 'step' 'hStepStopped' @($s.title, $(try { $s.process.ExitCode } catch { '' })) } catch { }
    }
    Close-StepJob $s
}
# A preparation step's settings: what the start script sets whatever is chosen, the card chosen,
# then the step's own.
function Get-StepSettings($own) {
    # (A runtime of larp's family keeps the shaders and pipelines it makes under keys of its
    # switches, the card's among them: its steps are given exactly those a start is given now, the
    # fork's own as typed included, else a start would look for them in vain. Its folders and the
    # program, working folder and shader-replace\ beside it are the same anyway: Start-Step.)
    if ($script:kin -and $script:starter -eq 'direct') {
        $all = [ordered]@{}; $m = (Get-StartSwitches).more
        foreach ($k in $m.Keys) { $all[$k] = $m[$k] }
        return $all
    }
    $all = @{}; $fixed = Get-StarterSettings
    foreach ($k in $fixed.Keys) { $all[$k] = $fixed[$k] }
    $cardSwitch = Get-AdapterSwitch; $cardName = Get-AdapterValue
    if ($cardSwitch -and $cardName) { $all[$cardSwitch] = $cardName }
    foreach ($k in $own.Keys) { $all[$k] = $own[$k] }
    # (To Palmline by its own names, as at the start; not VICTORY_PIPELINE_BOOK of the warm-up, as
    # it always keeps its list of pipelines: Convert-Switches.)
    Convert-Switches $all
}
# The switch the fork's program has for which graphics card it uses ('' if it has none).
function Get-AdapterSwitch { foreach ($name in 'VICTORY_D3D12_ADAPTER', 'VICTORY_ADAPTER') { if ($script:knows[$name]) { return $name } }; '' }
# The card the runtime is given by that switch, at every start and every step of the preparation:
# the one chosen; with "Automatic", where there are two cards or more, the strongest by its name
# (VIctoryLauncher.Gpu), so that a runtime that would take Windows' first card by itself (one of
# before 2026-12-15, larp, VIctory) takes it too; '' with one card.
function Get-AdapterValue {
    if ("$($config.adapter)".Trim()) { return "$($config.adapter)".Trim() }
    if (@($script:gpuCards).Count -ge 2) { return "$($script:gpuCards[0].Name)".Trim() }
    ''
}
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
# (The memory guard's choice under DISPLAY AND SESSION; what each does is said when the mouse rests on it.)
function Show-Guard {
    $ui.GuardSay.Text = T 'guardSay'
    $ui.GuardSay.ToolTip = (T 'guardSayTip' @((Format-Decimal $config.guardWarnRam), (Format-Decimal $config.guardWarnCommit), (Format-Decimal $config.guardActRam), (Format-Decimal $config.guardActCommit))) + ' ' + (T 'guardStallTip' @([int]$script:stallNeed, [int]$script:stallSpan))
    foreach ($n in 'GuardWarn', 'GuardAsk', 'GuardEnd') {
        $key = $n.Substring(0, 1).ToLowerInvariant() + $n.Substring(1)
        $ui[$n].Content = T $key; $ui[$n].ToolTip = T "${key}Tip"
        $ui[$n].IsChecked = ("$($ui[$n].Tag)" -eq "$($config.guard)")
    }
}
function Add-Step($kind) {
    $game = Split-Path $ui.Exe.Text.Trim()
    switch ($kind) {
        'clear' { $script:queue.Enqueue(@{ kind = 'clear'; title = T 'stepClear' }) }
        'shaders' { $script:queue.Enqueue(@{ kind = 'shaders'; title = T 'stepShaders'; args = @('shaders', "`"$(Get-Quotable $game)`""); env = (Get-StepSettings @{}); prepared = (Get-PreparedKey) }) }
        'warm' {
            # (With no pipelines written down yet the step would have nothing to build: said, not run.)
            if ((Test-PipelineBook) -eq $false) { Say (T 'warmNothing') }
            # (A runtime of larp's family makes only what is missing unless told --again: a warm-up
            # cut short goes on where it ended. It knows the pipelines without an earlier run.)
            else { $script:queue.Enqueue(@{ kind = 'warm'; title = T 'stepWarm'; args = $(if ($script:kin) { @('warm') } else { @('warm', '--used', '--again') }); env = (Get-StepSettings @{ VICTORY_PIPELINE_BOOK = '1' }); prepared = (Get-PreparedKey) }) }
        }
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
        # (A list of samples beside the lists, <list>.samples.txt, is not one: it names no files
        # here. launcher-gamefiles.ps1 reads it.)
        if ($line.StartsWith('# VIctory launcher samples')) { $list.files = @{}; break }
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
    # (The sample check of the game's files: launcher-gamefiles.ps1.)
    if ($s.samples) { Complete-GameSamples $s; return }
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
    # (Against a list that comes with the launcher and names the game's program: the files it
    # found asked about by name, as the quick check's are (launcher-gamefiles.ps1); that all are
    # right too, where the check was begun from that question.)
    if ($list -and $script:gameFilesOn -and -not ($Verify -or $Shot -or $Poke)) {
        $mine = try { Get-GameFilesList } catch { $null }
        if ($mine -and $mine.list.title -eq $list.title -and $mine.game -eq $s.game) {
            $full = Compare-GameFilesFull $c $list
            if (@($full.bad).Count -or $s.popup) {
                Request-GameFilesAsk @{ kind = 'full'; bad = @($full.bad); facts = @{ gb = (Get-GameFilesBytes $list) / 1GB; game = $s.game; files = $full.files; bytes = $full.bytes; list = $list.title } }
            }
            # (All are right: what the sample check or a crash kept of them is over.)
            if (-not @($full.bad).Count -and "$($config.gameFilesCrash)" -eq $s.game) { $config.gameFilesCrash = ''; Save-Config }
        }
    }
}
# What a preparation step said since the last look (`$lines`, of its output): how far it is goes
# to the bar, and every thousandth to the lines. Palmline may say it on its error output, as lines
# of its log (a time, a level and where from before the words): of Palmline those are read too,
# and the words behind such a beginning.
# What is said of a preparation that failed, where its cause is known (Get-PrepCause): the cause,
# and under it its line; of a game folder without the game's shaders, every "error:" line the
# step said, as it said them, 150 signs at most. What was found comes back.
function Show-PrepCause($s, $code) {
    $why = Get-PrepCause $s $code
    if (-not $why) { return $null }
    $own = @(if ("$($why.row.key)" -ceq 'causeNoShaders') { @($s.errorLines | Where-Object { $_ }) })
    Say "⚠ $(T $why.row.key)"
    if ($own.Count) { foreach ($l in $own) { Say "   $($l.Substring(0, [math]::Min(150, $l.Length)))" } } elseif ($why.line) { Say "   $($why.line)" }
    $why
}
function Read-StepLines($s, $lines) {
    if ($script:kin) { $lines = @($lines) + @(Read-Lines "$($s.out).err" $s.atErr) }
    foreach ($line in $lines) {
        $quiet = $false
        $said = if ($script:kin) { $line -replace '^\d{4}-\d\d-\d\dT[\d:.]+Z?\s+[A-Z]+\s+[\w:]+:\s+', '' } else { $line }
        # (A runtime that finds no card to run on says why in one line, then ends with 78: the line
        # is kept whole for what is said of the step's end, Get-PrepCause.)
        if ($said -match '^\s*host\s+device:\s+(?:no\s+usable|the\s+D3D12\s+device\s+was\s+made|unsupported)') { $s.gpuLines = @($s.gpuLines) + $said.Substring(0, [math]::Min($script:tailWide, $said.Length)) }
        # (A translation that found none of the game's shaders says why in lines of its own that
        # begin with "error:", then ends with 80: the first few are kept for what is said of the
        # step's end, Get-PrepCause, and said under it.)
        if ($said -cmatch '^\s*error:\s' -and @($s.errorLines).Count -lt 8) { $s.errorLines = @($s.errorLines) + $said.Trim().Substring(0, [math]::Min(300, $said.Trim().Length)) }
        if ($said -match '^\s*\d+ pipelines known.*; (\d+) to make') { $s.total = [int]$matches[1]; Set-Done $s 0 }
        elseif ($said -match '^\s*(\d+) of (\d+), ') { $s.total = [int]$matches[2]; Set-Done $s ([int]$matches[1]); $quiet = ([int]$matches[1] % 1000) -ne 0 }
        elseif ($said -match '^\s*(\d+) made in ') { Set-Done $s ([int]$matches[1]); $s.total = $s.done }
        elseif ($said -match '^\s*(\d+) shaders in the cache(, \d+ do not translate)?') {
            Set-Done $s ([int]$matches[1])
            if ($matches[2]) { $s.total = $s.done; $script:fork.shaderCount = $s.done }
            elseif ($s.done -gt $s.total) { $s.total = 0 }
            else { $quiet = ($s.done % 5000) -ne 0 }
        }
        if (-not $quiet) { Say ($said.Substring(0, [math]::Min(150, $said.Length))) }
    }
}
$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(250)
$timer.Add_Tick({
    Step-Session
    if ($Start -and $script:startedHere -and -not $script:session) { $window.Close(); return }
    Step-Forks
    Step-Self
    $null = Step-PadFetch
    Step-Pc
    Step-Net
    Step-Pack
    $s = $script:step
    if ($null -eq $s) {
        if ($script:queue.Count) {
            if (-not $ui.Stop.IsEnabled) { $script:stepNo = 0; $script:stepsAll = 0 }
            Set-Busy $true; $script:stepNo++; $script:stepsAll = [math]::Max($script:stepsAll, $script:stepNo + $script:queue.Count - 1)
            Start-Step $script:queue.Dequeue()
        }
        elseif ($ui.Stop.IsEnabled) { Set-Busy $false; Hide-Progress; Show-Ready; if ($Prepare -or $Verify -or $MakeList -or $Install -or $Run) { $window.Close() } }
        # (Buttons clicked from the command line that began no step: done once the PC check's measure is.)
        elseif ($Run -and -not $script:pcMeasuring -and -not $script:rec.proc -and -not $script:rec.applyAfter) { if ($script:pc) { Say "speed $([int]$script:pc.speed)" }; $window.Close() }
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
            $s.tail.Enqueue($line.Substring(0, [math]::Min($script:tailWide, $line.Length))); if ($s.tail.Count -gt $script:tailMost) { [void]$s.tail.Dequeue() }
            $quiet = $false
            # git says how far a download is, cargo each package it builds; what is written over
            # and over (a bar of signs) is not a line.
            if ($line -match '(Receiving objects|Resolving deltas|Updating files):\s+(\d+)%') { $s.total = 100; Set-Done $s ([int]$matches[2]); $s.unit = '%'; $quiet = $true }
            elseif ($line -match '^\s*(Compiling|Checking)\s') { $s.total = 0; Set-Done $s ($s.done + 1); $quiet = ($s.done % 20) -ne 0 }
            elseif ($line -match '^\s*(Counting|Compressing) objects|^remote: (Counting|Compressing|Enumerating)') { $quiet = $true }
            elseif ($line -match '^[\s\-\\|/█▒░0-9.,%KMGTiB]+$') { $quiet = $true }
            if (-not $quiet) { Say ($line.Substring(0, [math]::Min(170, $line.Length))) }
        }
    } else { Read-StepLines $s $lines }
    # The bar, between two sayings as far as the step's speed takes it.
    $shown = $s.done + [math]::Min([double]$s.pace, $s.rate * ((Get-Date) - $s.said).TotalSeconds)
    Show-Progress $title ([int]$shown) $s.total ((Get-Date) - $s.began).TotalSeconds $s.unit
    if ($ended) {
        $ok = $s.process.ExitCode -eq 0
        # (A step that was cancelled has said so already: the code it then ends with is not its failure.)
        $stopped = $s.stopped -and -not $ok
        if (-not $stopped) { Say $(if ($ok) { T 'done' @([int]((Get-Date) - $s.began).TotalSeconds) } else { T 'failed' @((Get-Exit $s.process.ExitCode).text, $s.out) }) }
        # (What a failed download or build probably is, where its last lines say something known:
        # one line under its code, and the row's key with its entry. It is only said.)
        if (-not $ok -and -not $stopped -and $s.kind -eq 'tool') { $s.fault = Get-StepFault $s; if ($s.fault) { Say "⚠ $(Get-BuildFaultText $s.fault)" } }
        # (A step that fetches from a project's repository and found it cannot be read: kept with the
        # project, so that its lists mark it as no longer available; one that went through clears that.
        # launcher-forks.ps1, Set-ForkGone.)
        if ("$($s.goneKey)" -and (Get-Command Set-ForkGone -ErrorAction SilentlyContinue)) {
            if ($ok) { Clear-ForkGone $s } elseif (-not $stopped -and $s.fault -and "$($s.fault.key)" -ceq 'faultGone') { Set-ForkGone $s }
        }
        # (A preparation the runtime ended for want of a card to run on: why in plain words, and its line.)
        if (-not $ok -and -not $stopped -and $s.kind -in 'shaders', 'warm') { $why = Show-PrepCause $s $s.process.ExitCode; if ($why) { $s.fault = $why.row } }
        # (A translation made with other switches than the last one starts the preparation anew.)
        if ($ok -and $s.kind -eq 'shaders') { if ("$($script:fork.prepared)" -ne "$($s.prepared)") { $script:fork.warmed = '' }; $script:fork.translated = $script:version; $script:fork.prepared = "$($s.prepared)"; Save-Config }
        if ($ok -and $s.kind -eq 'warm') { $script:fork.warmed = $script:version; Find-DriverId $s.began; Save-Config }
        Add-History 'step' $(if ($ok) { 'hStepDone' } elseif ($stopped) { 'hStepStopped' } else { 'hStepFailed' }) (@($s.title, $(if ($ok) { [int]((Get-Date) - $s.began).TotalSeconds } else { $s.process.ExitCode })) + @(if ($s.fault) { "$($s.fault.key)" }))
        if ($ok -and $s.then) { & $s.then $s }
        if (-not $ok -and $s.fail) { & $s.fail $s }
        if (-not $ok) { $script:queue.Clear(); Hide-Progress }
        Close-StepJob $s
        $script:step = $null
    }
})

$ui.Browse.Add_Click({ Select-GameFile })
# The game looked for on every fixed drive: folders up to three levels below a drive's root with a
# MicrosoftGame.config whose executable (Read-GameConfig) lies beside it (an Xbox app's Content folder
# is the third). Folders of Windows and of
# programs are passed over; the search stops after 40 seconds and offers what it found by then.
function Find-GameCopies {
    $skip = '^(windows|program files.*|programdata|\$recycle\.bin|system volume information|recovery|appdata|node_modules|\.git|target|\$windows\..*|msocache|perflogs)$'
    $found = New-Object Collections.Generic.List[string]
    $watch = [Diagnostics.Stopwatch]::StartNew()
    $script:findSlow = $false
    foreach ($drive in @([IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady })) {
        $level = @($drive.RootDirectory.FullName)
        for ($depth = 0; $depth -le 3 -and $level.Count; $depth++) {
            $next = New-Object Collections.Generic.List[string]
            foreach ($dir in $level) {
                if ($watch.Elapsed.TotalSeconds -gt 40) { $script:findSlow = $true; return @($found) }
                if ([IO.File]::Exists((Join-Path $dir 'MicrosoftGame.config'))) {
                    $read = Read-GameConfig $dir
                    foreach ($name in @($read.executables)) {
                        $exe = Join-Path $dir $name
                        if ([IO.File]::Exists($exe) -and -not $found.Contains($exe)) { $found.Add($exe) }
                    }
                }
                if ($depth -lt 3) {
                    try { foreach ($sub in [IO.Directory]::EnumerateDirectories($dir)) { if ((Split-Path -Leaf $sub) -notmatch $skip) { $next.Add($sub) } } } catch { }
                }
            }
            $level = @($next)
        }
    }
    @($found)
}
$ui.FindGame.Add_Click({
    $window.Cursor = [Windows.Input.Cursors]::Wait
    try { $all = @(Find-GameCopies) } finally { $window.Cursor = $null }
    if ($script:findSlow) { Say (T 'findGameSlow' @(40)) }
    # (Only a copy whose folder is the game's is offered: Get-GameFolderCheck.)
    $all = @(foreach ($one in $all) { if ((Get-GameFolderCheck $one).ok) { $one } else { Say (T 'findGameSkipped' @($one)) } })
    if (-not $all.Count) { Say (T 'findGameNone'); return }
    for ($i = 0; $i -lt $all.Count; $i++) {
        $read = Read-GameConfig (Split-Path -LiteralPath $all[$i])
        $said = (@("$($read.name)", "$($read.version)") | Where-Object { $_ }) -join '  ·  '
        $answer = Show-Ask (T 'findGameTitle' @(($i + 1), $all.Count)) (T 'findGameAsk' @($said, "`n`n", $all[$i])) (T 'findGameYes') (T 'askNo') '' $(if ($i + 1 -lt $all.Count) { T 'findGameNext' } else { '' })
        if ("$answer" -eq 'other') { continue }
        if ($answer -eq $true) { $ui.Exe.Text = $all[$i]; Update-Form; Save-Config; Say (T 'findGameSaid' @($all[$i])) }
        return
    }
})
# Another fork: what it has is looked up anew.
function Use-Runtime {
    # (The Palmline Launcher takes no other folder: its package's palmline.exe is looked for anew.)
    if ($script:edition) { $ui.Runtime.Text = Get-EditionRuntime }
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
$ui.P4k.Add_Click({ Set-Choice 'output' ''; Set-Choice 'renderScale' ''; $config.upscaler = ''; Update-Form })
$ui.PSmall.Add_Click({ Set-Choice 'output' '2560x1440'; Set-Choice 'renderScale' '0.75'; $config.upscaler = ''; Update-Form })
$ui.PS.Add_Click({ Set-Choice 'output' ''; Set-Choice 'renderScale' ''; $config.upscaler = ''; Update-Form })
$ui.PCustom.Add_Click({ Update-Form })
foreach ($n in 'Rt', 'Panel', 'Log', 'Safe') { $ui[$n].Add_Click({ Update-Form }) }
$ui.Exe.Add_TextChanged({ Update-Form; Show-Ready })
$ui.Shaders.Add_Click({ Read-Form; Save-Config; if (Test-Game) { Add-Step 'shaders' } })
# (The warm-up needs no game chosen; but not one whose folder is not the game's: Test-Game.)
$ui.Warm.Add_Click({ Read-Form; Save-Config; if (-not (Get-Game) -or (Test-Game)) { Add-Step 'warm' } })
$ui.Clear.Add_Click({ Add-Step 'clear' })
# Everything the runtime's fork has a command for; the driver's cache first if the translator changed.
function Add-All {
    # (A warm-up that has nothing to build yet is not one that is still to be made.)
    if ("$($script:fork.translated)" -ne $script:version -or ("$($script:fork.warmed)" -ne $script:version -and (Test-PipelineBook) -ne $false)) { Add-Step 'clear' }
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
        # (Its own helpers too: a warm-up runs the pipelines in processes of its own. Stop-StepNow.)
        Stop-StepNow $script:step
        Say (T 'cancelled')
    }
    Hide-Progress
})
# What of the preparation is still to be made for the fork in use, as PREPARATION says it
# (Show-Ready): 'shaders' where its program has that command and the translation was not made for
# this version of the translator with the switches its start script sets now; 'warm' where it has
# that command, sessions wrote pipelines down, and those were not built in the same way. (The
# driver's cache is no part of it: a start never clears anything.)
function Get-PrepMissing {
    if (-not $script:victory) { return @() }
    $fits = "$($script:fork.prepared)" -eq (Get-PreparedKey)
    $missing = @()
    if ($script:can.shaders -and -not ($fits -and "$($script:fork.translated)" -eq $script:version)) { $missing += 'shaders' }
    if ($script:can.warm -and (Test-PipelineBook) -ne $false -and -not ($fits -and "$($script:fork.warmed)" -eq $script:version)) { $missing += 'warm' }
    $missing
}
# Start, as the button does it. With "Prepare before starting" on (`$config.prepareFirst`, on
# unless turned off) and something of the preparation missing, that is queued first, as its own
# buttons queue it, and the title is started once the last step has ended without a fault: no
# pipeline is then built in the game's window. A step that fails or is cancelled stops it there;
# the title is not started, and that is said. With everything ready, or the switch off, the title
# starts at once (Start-Title). Nothing is removed or changed for it: only the steps are run.
function Start-Play {
    Update-Form; Save-Config
    $script:gameFilesAnyway = ''
    # (Windows older than 11 24H2: no preparation and no start. launcher-pc.ps1, Confirm-WindowsBuild.)
    if ((Get-Command Confirm-WindowsBuild -ErrorAction SilentlyContinue) -and -not (Confirm-WindowsBuild)) { return }
    if (-not $config.prepareFirst -or $script:step -or $script:queue.Count) { Start-Title; return }
    $missing = @(Get-PrepMissing)
    if (-not $missing.Count) { Start-Title; return }
    if (-not (Test-Game)) { return }
    if (Test-Running) { Say (T 'running'); return }
    # (Asked before the preparation too, which takes long, not only after it: Confirm-CpuStart.)
    if ((Get-Command Confirm-CpuStart -ErrorAction SilentlyContinue) -and -not (Confirm-CpuStart)) { return }
    if (-not (Confirm-GameConfig)) { return }
    if ((Get-Command Confirm-GameBuild -ErrorAction SilentlyContinue) -and -not (Confirm-GameBuild)) { return }
    # (Before the preparation too: an update would want it anew.)
    if ((Get-Command Confirm-ForkUpdate -ErrorAction SilentlyContinue) -and -not (Confirm-ForkUpdate)) { return }
    # (The quick check of the game's files too, before the preparation: launcher-gamefiles.ps1.)
    if ((Get-Command Confirm-GameFiles -ErrorAction SilentlyContinue) -and -not (Confirm-GameFiles -Quick)) { return }
    foreach ($kind in $missing) { Add-Step $kind }
    $steps = @($script:queue.ToArray())
    if (-not $steps.Count) { Start-Title; return }
    foreach ($s in $steps) { $s.fail = { param($s) Say (T $(if ($s.stopped) { 'prepFirstStopped' } else { 'prepFirstFailed' }) @($s.title)) } }
    # (Started once the step has been put away: after this look of the timer, not within it.)
    $steps[-1].then = { param($s) Say (T 'prepFirstDone'); [void]$window.Dispatcher.BeginInvoke([Action] { Start-Title }, [Windows.Threading.DispatcherPriority]::Background) }
    Say (T 'prepFirstQueued' @((@($steps | ForEach-Object { $_.title }) -join ', ')))
}
$ui.Start.Add_Click({ Start-Play })
$ui.Stop2.Add_Click({ $ui.Stop.RaiseEvent((New-Object Windows.RoutedEventArgs -ArgumentList ([Windows.Controls.Primitives.ButtonBase]::ClickEvent))) })
foreach ($n in 'LoadSay', 'LoadFull', 'LoadGentle', 'LoadBackground', 'ReadyMore', 'EndRuntime') { $ui[$n] = $window.FindName($n) }
$ui.ReadyMore.Add_MouseLeftButtonUp({ $config.readyOpen = -not [bool]$config.readyOpen; Show-Ready; Save-Config })
$ui.EndRuntime.Add_MouseLeftButtonUp({ Stop-Runtime })
foreach ($n in 'LoadFull', 'LoadGentle', 'LoadBackground') { $ui[$n].Add_Click({ param($from, $e) $config.load = "$($from.Tag)"; Save-Config }) }
foreach ($n in 'GuardWarn', 'GuardAsk', 'GuardEnd') { $ui[$n].Add_Click({ param($from, $e) $config.guard = "$($from.Tag)"; Save-Config }) }
$ui.TabPlayPick.Add_Click({ Set-Tab 'play' })
$ui.TabForksPick.Add_Click({ Set-Tab 'forks' })
$ui.TabPcPick.Add_Click({ Set-Tab 'pc' })
$ui.TabSavesPick.Add_Click({ Set-Tab 'saves' })
$ui.TabHistoryPick.Add_Click({ Set-Tab 'history' })
$ui.TabModsPick.Add_Click({ Set-Tab 'mods' })
foreach ($n in $script:playTabs.Values) { $ui["${n}Pick"].Add_Click({ param($from, $e) Set-PlayTab "$($from.Tag)" }) }
$ui.PlayPrepOpen.Add_MouseLeftButtonUp({ Set-PlayTab 'prep' })
$ui.PlayCardPc.Add_Click({ Set-Tab 'pc' })
$ui.PrepFirst.Add_Click({ $config.prepareFirst = [bool]$ui.PrepFirst.IsChecked; Save-Config; Show-Ready })
$ui.SkipIntro.Add_Click({ $config.skipIntro = [bool]$ui.SkipIntro.IsChecked; Save-Config; Update-Form })
$ui.SkipPrologue.Add_Click({ $config.skipPrologue = [bool]$ui.SkipPrologue.IsChecked; Save-Config })
if ($ui.NoNudity) { $ui.NoNudity.Add_Click({ $config.noNudity = [bool]$ui.NoNudity.IsChecked; Save-Config; Update-Form }) }
if ($ui.Native16) { $ui.Native16.Add_Click({ $config.native16 = [bool]$ui.Native16.IsChecked; Save-Config; Update-Form; Show-Ready }) }
# (Once the settings are saved the end is armed, also where something before it failed: what
# the other parts stop at the close may not hold the process up for more than a few seconds.)
$window.Add_Closing({ try { $timer.Stop(); Stop-StepAtClose; Read-Form; Complete-Session; Stop-Pack; Save-Config } finally { if (-not $Shot) { [VIctoryLauncher.End]::After(8000) } } })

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
# The log reports after each session, by the player's choice, when that file is there.
if (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'launcher-reports.ps1')) { . (Join-Path $PSScriptRoot 'launcher-reports.ps1') }
# Performance values shared anonymously, by the player's choice (it uses the reports' server and work).
if ((Get-Command Get-ReportServer -ErrorAction SilentlyContinue) -and (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'launcher-perf.ps1'))) { . (Join-Path $PSScriptRoot 'launcher-perf.ps1') }
# The Palmline edition's own part: its texts, and the update of its package.
. (Join-Path $PSScriptRoot 'launcher-edition.ps1')
# The keys and pad buttons (the part "Controls" of the first tab), when that file is there.
if (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'launcher-bindings.ps1')) { . (Join-Path $PSScriptRoot 'launcher-bindings.ps1') }
# (Without it the part is not offered.)
else { $ui.PlayControlsPick.Visibility = 'Collapsed' }
# The start settings shared with Palmline's in-game menu (F1), when that file is there.
if (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'launcher-startfile.ps1')) { . (Join-Path $PSScriptRoot 'launcher-startfile.ps1') }
# DLSS's files found in the games installed here, when that file is there.
if (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'launcher-dlss.ps1')) { . (Join-Path $PSScriptRoot 'launcher-dlss.ps1') }
# Every fork's options, PortWatch's lists and the preset "Lab test", when that file is there.
if (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'launcher-lab.ps1')) { . (Join-Path $PSScriptRoot 'launcher-lab.ps1') }
# The mods of a Palmline package, when that file is there.
if (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'launcher-mods.ps1')) { . (Join-Path $PSScriptRoot 'launcher-mods.ps1') }
# The Mods tab's entry for VISF (a mod of a third party, fetched only when asked), when that file and the Mods tab are there.
if ((Get-Command Show-Mods -ErrorAction SilentlyContinue) -and (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'launcher-visf.ps1'))) { . (Join-Path $PSScriptRoot 'launcher-visf.ps1') }
# The car radio of a Palmline runtime (the part "Radio" of the first tab), when that file is there.
if (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'launcher-radio.ps1')) { . (Join-Path $PSScriptRoot 'launcher-radio.ps1') }
# Palmline Social (the tab "Social" and the game's local channel), when that file is there. It
# stays off until the player turns it on (launcher-social.ps1); without the file there is no tab,
# no question at the start, no sync, no channel and no switch for the game: every hook below asks
# for that file's functions first.
if (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'launcher-social.ps1')) { . (Join-Path $PSScriptRoot 'launcher-social.ps1') }
# The public servers of AmericasM (the tab "Servers"), when that file is there.
if (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'launcher-americasm.ps1')) { . (Join-Path $PSScriptRoot 'launcher-americasm.ps1') }
# The runtimes' own caches: their sizes in the PC check, and clearing them, when that file is there.
if (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'launcher-caches.ps1')) { . (Join-Path $PSScriptRoot 'launcher-caches.ps1') }
# Cleaning up the game's folder, when that file is there.
if (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'launcher-cleanup.ps1')) { . (Join-Path $PSScriptRoot 'launcher-cleanup.ps1') }
# The window's search (Ctrl+K), when that file is there.
if (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'launcher-find.ps1')) { . (Join-Path $PSScriptRoot 'launcher-find.ps1') }
# The game's files before a start and after a crash (each there with its size, and samples of
# them), when that file is there.
if (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'launcher-gamefiles.ps1')) { . (Join-Path $PSScriptRoot 'launcher-gamefiles.ps1') }
# (In the Palmline Launcher every text is said in its words: once all the tables are read.)
if ($script:edition) { Use-EditionTexts }

Set-Texts
Show-Backdrop
Update-Form
Show-Ready
if (-not $script:fork.driverCache -and (Test-Path -LiteralPath $driverCache)) { Find-DriverId ((Get-Date).AddYears(-1)) ; Show-Ready }
Set-Busy $false
Show-Start
Show-Broken
# (Ray tracing off once on an Intel Arc card of the A series: launcher-pc.ps1.)
if (Get-Command Update-RtArcA -ErrorAction SilentlyContinue) { Update-RtArcA }
# (Opened on the steps as long as the game or a fork is missing.)
Set-Tab $(if (Test-Ready) { 'play' } else { 'guide' })
if ($SelfUpdate) { if ($script:edition) { 'not updated: the Palmline Launcher comes with its package and is updated with it' } else { Invoke-SelfLine $SelfUpdate }; exit 0 }
Start-SelfCheck
Start-PackageAtStart
# (What was changed in Palmline's in-game menu since the launcher last saw it: taken over as the
# window opens. Not for a printed line.)
if (-not ($PrintStart -or $PrintBuild) -and (Get-Command Read-StartFile -ErrorAction SilentlyContinue)) { Read-StartFile }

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
        # (gamefiles=look, ask, crash or full: the checks of the game's files and their questions,
        # launcher-gamefiles.ps1, Invoke-GameFilesPoke.)
        if ($key -eq 'gamefiles') { if (Get-Command Invoke-GameFilesPoke -ErrorAction SilentlyContinue) { Invoke-GameFilesPoke $value } else { 'gamefiles: not in this launcher' }; continue }
        # (pkgnews=<version>: as if a look had found that newer version of the package; nothing is fetched.)
        if ($key -eq 'pkgnews') { $script:pkgFound = @{ version = $value; url = ''; sha256 = ''; size = 0; notes = '' }; Show-Package; continue }
        # (playtab=main, picture, settings or prep: which part of the first tab is shown.)
        if ($key -eq 'playtab') { if ($script:playTabs.Contains($value)) { Set-Tab 'play'; Set-PlayTab $value } else { throw "-Poke: playtab is one of $(@($script:playTabs.Keys) -join ', ')" }; continue }
        # (prepfirst=on or off: "Prepare before starting".)
        if ($key -eq 'prepfirst') { $config.prepareFirst = ($value -ne 'off'); Set-PlayTexts; Show-Ready; continue }
        # (prologue=1 with -Shot: what a start does first with "Skip prologue" on, and the line it says,
        # without starting anything. Only for a picture of a package and saves set up for it.)
        if ($key -eq 'prologue' -and $Shot) { Invoke-SkipPrologue; Show-PlayMain; continue }
        # (ask=install or ask=uninstall with -Shot: the question's card as a picture, in place of the window.)
        if ($key -eq 'ask' -and $Shot) {
            if ($value -eq 'self') {
                $sample = "## Deutsch`n**Neu in 1.3.0**`n- **Ein Beispiel.** So steht hier, was ein Release an Neuem bringt.`n- Und ein zweiter Punkt.`n## English`n**New in 1.3.0**`n- **An example.** This is where what a release brings is said.`n- And a second item."
                $null = Show-Ask (T 'askSelfTitle') (T 'askSelfNotes' @("github.com/$($script:selfRepo), v1.3.0", (Format-SelfNotes $sample), 3, 'D:\VIctory-Launcher', "`n")) (T 'askSelfYes') (T 'askSelfNo') $ShotOut
            }
            elseif ($value -eq 'uninstall') { $null = Show-Ask (T 'askUninstallTitle' @('Example')) (T 'askUninstall' @('D:\forks\owner-example', 'Example', "`n")) (T 'askUninstallYes') (T 'askNo') $ShotOut }
            elseif ($value -eq 'guard') { $null = Show-Ask (T 'askGuardTitle') (T 'askGuard' @(0.5, 0.9, "`n", [int]$config.stopGrace)) (T 'askGuardYes') (T 'askGuardNo') $ShotOut }
            # (ask=end: the question before a session started here is ended; ask=endother: before a runtime that was not; ask=unverified: before a ready-made version without a checksum.)
            elseif ($value -eq 'end') { $null = Show-Ask (T 'askEndTitle') (T 'askEndOwn' @(((T 'endOne' @('example.exe', 4242, (Get-Date).ToString((T 'date')), 6.4)) + "`n`n"), "`n", [int]$config.stopGrace)) (T 'askEndYes') (T 'askNo') $ShotOut }
            elseif ($value -eq 'endother') { $null = Show-Ask (T 'askEndForeignTitle') (T 'askEndForeign' @((T 'endOne' @('example.exe', 4242, (Get-Date).ToString((T 'date')), 6.4)), "`n")) (T 'askEndYes') (T 'askNo') $ShotOut }
            elseif ($value -eq 'unverified') { $null = Show-Ask (T 'askUnverifiedTitle' @('Example')) (T 'askUnverified' @('example-win64.zip', "`n")) (T 'askUnverifiedYes') (T 'askNo') $ShotOut }
            # (ask=pinned: before a ready-made version the project is pinned to is fetched.)
            # (ask=restore: before a backup of the saves is brought back; ask=program and ask=gone: before a start
            # with a program that is another file than the one written down, or is gone; ask=stall: the freeze watch's.)
            elseif ($value -eq 'restore') { $null = Show-Ask (T 'askRestoreTitle' @((Get-Date -Year 2026 -Month 11 -Day 30 -Hour 10 -Minute 0 -Second 0).ToString((T 'date')))) (T 'askRestore' @(3, (T 'sMb' @(1.2)), 'D:\Example\data', "`n", (T 'askRestoreFrom' @('D:\Example-old\data', "`n")))) (T 'askRestoreYes') (T 'askNo') $ShotOut }
            elseif ($value -eq 'program') { $null = Show-Ask (T 'askProgramTitle' @('Example')) (T 'askProgram' @('D:\forks\owner-example\target\release\example.exe', "`n")) (T 'askProgramYes') (T 'askProgramNo') $ShotOut (T 'askProgramTake') }
            elseif ($value -eq 'gone') { $null = Show-Ask (T 'askGoneTitle' @('Example')) (T 'askGone' @('D:\forks\owner-example\target\release\example.exe', "`n")) (T 'askProgramYes') (T 'askProgramNo') $ShotOut }
            # (ask=pkg, ask=pkgolder, ask=pkgback: the Palmline Launcher's questions of its package's update.)
            elseif ($value -eq 'pkg') { $null = Show-Ask (T 'askPkgTitle' @('2026.12.07')) (T 'askPkg' @('2026.12.07', '2026.12.06', (T 'askPkgSize' @(412.5)), 'https://…/palmline-2026.12.07.zip', (T 'askPkgNotes' @('An example of what a version says of itself.', "`n")), '%LOCALAPPDATA%\Palmline-Launcher\update', "`n", 'Palmline.old-2026.12.06', '')) (T 'askPkgYes') (T 'askNo') $ShotOut }
            elseif ($value -eq 'pkgolder') { $null = Show-Ask (T 'askPkgOlderTitle') (T 'askPkgOlder' @('2026.12.06', '  Palmline.old-2026.12.01', "`n")) (T 'askPkgOlderYes') (T 'askPkgOlderNo') $ShotOut }
            elseif ($value -eq 'pkgback') { $null = Show-Ask (T 'askBackTitle' @('2026.12.06')) (T 'askBack' @('2026.12.06', 'D:\Palmline', 'Palmline.new', 'Palmline.old-2026.12.06', "`n")) (T 'askBackYes') (T 'askNo') $ShotOut }
            # (ask=modconfirm, ask=modrelease: the Mods tab's questions, launcher-mods.ps1.)
            elseif ($value -eq 'modconfirm') { $null = Show-Ask (T 'askModConfirmTitle' @('legacy-tool.dll')) (T 'askModConfirm' @('legacy-tool.dll', "`n", 'c3aca7cf9f25', 'mods\legacy-confirmed.toml')) (T 'askModConfirmYes') (T 'askNo') $ShotOut }
            elseif ($value -eq 'modrelease') { $null = Show-Ask (T 'askModReleaseTitle' @('Crashy')) (T 'askModRelease' @('Crashy', "`n", (T 'modQuarantineReason' @('its tick has blocked the game for 6.2 s')), 'mods\quarantine.toml')) (T 'askModReleaseYes') (T 'askNo') $ShotOut }
            elseif ($value -eq 'stall') { $null = Show-Ask (T 'askStallTitle') (T 'askStall' @(3, [int]$script:stallSpan, 2.4, "`n", [int]$config.stopGrace)) (T 'askGuardYes') (T 'askGuardNo') $ShotOut }
            # (ask=before: before a checkout is set back to the commit it was at before its last update.)
            elseif ($value -eq 'before') { $null = Show-Ask (T 'askBeforeTitle' @('Example')) (T 'askBefore' @('Example', '4f2a9c1', 'Fix the menu''s flicker', '9d03b7e', 'Faster shader cache', "`n")) (T 'askBeforeYes') (T 'askNo') $ShotOut }
            elseif ($value -eq 'dllget') { $null = Show-Ask (T 'dllGetTitle') (Get-DllAskText @('dlss', 'xess')) (T 'dllGetYes') (T 'askNo') $ShotOut }
            elseif ($value -eq 'dllmiss') { $null = Show-Ask (T 'dllMissTitle') (T 'dllMissText' @("`n")) (T 'dllMissGet') (T 'askNo') $ShotOut (T 'dllMissWithout') }
            elseif ($value -eq 'pinned') { $null = Show-Ask (T 'askReleaseTitle' @('Example')) (T 'askReleasePin' @('Example', 'example-win64.zip', 'v1.2.0', 'https://github.com/owner/example/releases/download/v1.2.0/example-win64.zip', "`n", (T 'askPinChecked' @('0123456789abcdef')))) (T 'askReleaseYes') (T 'askNo') $ShotOut }
            else { $null = Show-Ask (T 'askInstallTitle' @('Example')) (T 'askInstall' @('Example', 'https://github.com/owner/example.git', "`n")) (T 'askInstallYes') (T 'askNo') $ShotOut }
            exit 0
        }
        # (summary=last or summary=<n>: a session's summary, launcher-history.ps1; with -Shot its card is
        # rendered in place of the window, else it is shown.)
        if ($key -eq 'summary') {
            $h = Get-SummaryPoke $value
            if (-not $h) { throw "-Poke: no session in the history for summary=$value" }
            if ($Shot) { Show-SessionSummary $h $ShotOut; exit 0 }
            Show-SessionSummary $h; continue
        }
        if ($key -eq 'pick') { Select-Fork $value; continue }
        # (rtcache=look: the runtimes' caches measured and said in the lines, launcher-caches.ps1.)
        if ($key -eq 'rtcache' -and (Get-Command Invoke-RuntimeCachePoke -ErrorAction SilentlyContinue)) { Invoke-RuntimeCachePoke $value; continue }
        # (clean=look, ask, move:<folder>, delete: the game folder's clean-up, launcher-cleanup.ps1, Invoke-CleanPoke.)
        if ($key -eq 'clean' -and (Get-Command Invoke-CleanPoke -ErrorAction SilentlyContinue)) { Invoke-CleanPoke $value; continue }
        # (find=<words>, findbox=<words>: the window's search, launcher-find.ps1, Invoke-FindPoke.)
        if (($key -eq 'find' -or $key -eq 'findbox') -and (Get-Command Invoke-FindPoke -ErrorAction SilentlyContinue)) { Invoke-FindPoke $key $value; continue }
        # (mods=disable:<id>, enable:, confirm:, release:, install:<path>, sub:keys, slot:<n>=<id:action>, key:<n>=<key>: launcher-mods.ps1, Invoke-ModsPoke.)
        if ($key -eq 'mods' -and (Get-Command Invoke-ModsPoke -ErrorAction SilentlyContinue)) { Invoke-ModsPoke $value; continue }
        # (visf=state, install, remove, on, off, pictures, nopictures, ask, askpictures, askremove: launcher-visf.ps1, Invoke-VisfPoke.)
        if ($key -eq 'visf' -and (Get-Command Invoke-VisfPoke -ErrorAction SilentlyContinue)) { Invoke-VisfPoke $value; continue }
        # (radio=dir:<folder>, new:<name>, list, switches: launcher-radio.ps1, Invoke-RadioPoke; playtab=radio shows the part.)
        if ($key -eq 'radio' -and (Get-Command Invoke-RadioPoke -ErrorAction SilentlyContinue)) { Invoke-RadioPoke $value; continue }
        # (social=fake:<file>, tab:<part>, server:<url>, ask, codes, conflict, preview, report, emblem, channel, meta, resume: launcher-social.ps1, Invoke-SocialPoke.)
        if ($key -eq 'social' -and (Get-Command Invoke-SocialPoke -ErrorAction SilentlyContinue)) { Invoke-SocialPoke $value; continue }
        if ($key -eq 'social') { throw '-Poke: social needs launcher-social.ps1 beside the launcher' }
        # (americasm=file:<json>, there, gone, search:<words>, pick:<number>, link: launcher-americasm.ps1, Invoke-AsmPoke.)
        if ($key -eq 'americasm' -and (Get-Command Invoke-AsmPoke -ErrorAction SilentlyContinue)) { Invoke-AsmPoke $value; continue }
        # (reports=ask, on, off, pack, send, delete:<number>, list: launcher-reports.ps1, Invoke-ReportsPoke.)
        if ($key -eq 'reports' -and (Get-Command Invoke-ReportsPoke -ErrorAction SilentlyContinue)) { Invoke-ReportsPoke $value; continue }
        # (perf=ask, on, off, reset, sample, send, overview, show: launcher-perf.ps1, Invoke-PerfPoke.)
        if ($key -eq 'perf' -and (Get-Command Invoke-PerfPoke -ErrorAction SilentlyContinue)) { Invoke-PerfPoke $value; continue }
        # (gamefolder=look: what the check of the game's folder says of the one chosen; gamefolder=ask
        # or askchosen with -Shot: its question before a step or a start, or as the choice is made,
        # rendered to -ShotOut; gamefolder=say: its line, as a step or a start says it. Nothing runs.)
        if ($key -eq 'gamefolder') {
            $c = Get-GameFolderCheck $ui.Exe.Text
            switch ("$value") {
                'look' { "gamefolder: $(if ($c.ok) { 'ok' } else { $c.why }) folder=$($c.folder) file=$($c.file) runtime=$($c.runtime) own=$($c.own) found=$(@($c.found) -join '|')$(if ($c.more) { "|+$($c.more)" }) config=$(if (Test-GameConfigNone $ui.Exe.Text) { 'none' } else { 'there' })" }
                'ask' { if ($Shot -and $ShotOut) { $null = Show-GameFolderAsk $c -shot $ShotOut; exit 0 } }
                # (config: the question before a start where no MicrosoftGame.config lies beside the
                # file chosen, rendered to -ShotOut.)
                'config' { if ($Shot -and $ShotOut) { $null = Confirm-GameConfig $ShotOut; exit 0 } }
                'askchosen' { if ($Shot -and $ShotOut) { $null = Show-GameFolderAsk $c -Chosen -shot $ShotOut; exit 0 } }
                'say' { $null = Test-Game }
                # (noshaders: what a translation that found none of the game's shaders says, read and
                # said as a step's lines are, and what is said of its end with 80.)
                'noshaders' {
                    $s = @{ gpuLines = @(); errorLines = @(); total = 0; done = 0; out = '' }
                    Read-StepLines $s @("error: no shader of the game was found in $env:SystemDrive\Games\Palmline, $env:SystemDrive\Games\Palmline\shader-replace", 'error: choose the game folder with game_scarlett_master.exe and its .rpf files, of the supported version', "error: not Palmline's own folder, and not another version's files")
                    Say (T 'failed' @((Get-Exit 80).text, "%LOCALAPPDATA%\$($script:stateName)\launcher-shaders.out"))
                    $null = Show-PrepCause $s 80
                }
                default { throw '-Poke: gamefolder is look, ask, askchosen, config, say or noshaders' }
            }
            continue
        }
        # (build=look, ask: the game's version before a start, launcher-pc.ps1, Invoke-BuildPoke.)
        if ($key -eq 'build' -and (Get-Command Invoke-BuildPoke -ErrorAction SilentlyContinue)) { Invoke-BuildPoke $value; continue }
        # (forkupdate=look, ask, on, off, show: a newer version of the fork in use before a start, launcher-forks.ps1, Invoke-ForkUpdatePoke.)
        if ($key -eq 'forkupdate' -and (Get-Command Invoke-ForkUpdatePoke -ErrorAction SilentlyContinue)) { Invoke-ForkUpdatePoke $value; continue }
        # (lab=view, lab=files:<folder>, lab=search:<words>, lab=preset: launcher-lab.ps1, Invoke-LabPoke.)
        if ($key -eq 'lab' -and (Get-Command Invoke-LabPoke -ErrorAction SilentlyContinue)) { Invoke-LabPoke $value; continue }
        # (part=overview, part=general or part=settings: which part of the project chosen is shown.)
        if ($key -eq 'part') { $script:forkTab = $value; Show-Fork; continue }
        # (keys=rt/1, after pick=<project>: its part "Keyboard & mouse" with that key waiting to be pressed.)
        if ($key -eq 'keys') { $fn, $slot = $value -split '/', 2; $script:forkTab = 'keys'; Start-KeyCatch $fn ([int]$slot); continue }
        # (bindview=, bindcatch=, bindset=, bindask=, bindstate: the part "Controls" of the first tab, launcher-bindings.ps1.)
        if ($key -like 'bind*' -and (Get-Command Invoke-BindingsPoke -ErrorAction SilentlyContinue)) { Invoke-BindingsPoke $key $value; continue }
        # (startfile=write or startfile=read: palmline-start.ini written as before a start, or read as
        # after one, without starting anything; startfile=show, a line of what it is. launcher-startfile.ps1.)
        if ($key -eq 'startfile' -and (Get-Command Invoke-StartFilePoke -ErrorAction SilentlyContinue)) { Invoke-StartFilePoke $value; continue }
        # (load=gentle or load=background: the choice under PREPARATION; card=<name>: the graphics card.)
        if ($key -eq 'load') { $config.load = $value; Show-Load; continue }
        # (ready=open or ready=folded: the lines under PREPARATION.)
        if ($key -eq 'ready') { $config.readyOpen = ($value -eq 'open'); Show-Ready; continue }
        if ($key -eq 'card') { $config.adapter = $value; Update-CardInUse; Update-Form; Show-Pc; continue }
        # (guard=warn, guard=ask or guard=end: what the memory guard does; memory=1.4/2.6: its two readings, as while a session runs.)
        if ($key -eq 'guard') { if ($value -in 'warn', 'ask', 'end') { $config.guard = $value; Show-Guard } else { throw "-Poke: guard is warn, ask or end" }; continue }
        if ($key -eq 'memory') { $ram, $commit = $value -split '/', 2; $ui.FootMemory.Text = T 'footMemory' @([double]::Parse($ram, $inv), [double]::Parse($commit, $inv)); continue }
        # (stall=3/2.4: the freeze watch's line, as with so many long submissions and the longest of so many seconds;
        # figures=28.4/21/14.2/41: a session's line of figures, as at its end.)
        if ($key -eq 'stall') { $count, $longest = $value -split '/', 2; Say (T 'stallWarn' @([int]$count, [int]$script:stallSpan, [double]::Parse($longest, $inv))); continue }
        if ($key -eq 'figures') { $f = @($value -split '/' | ForEach-Object { [double]::Parse($_, $inv) }); Say (T 'figures' @($f[0], $f[1], $f[2], (Format-Time $f[3]))); continue }
        # (more=150/2300/18.2/20.1/14500/7943/runtime: the two lines under that one, from the seven values a session keeps.)
        if ($key -eq 'more') { $two = Get-FiguresMore @($value -split '/'); foreach ($line in $two.steady, $two.peaks) { if ($line) { Say $line } }; continue }
        # (cause=causeDevice/-2005270523: the two lines of a session that ended with that code and for that cause;
        # cause=causeGuard: the line of the cause alone.)
        if ($key -eq 'cause') {
            $name, $code = $value -split '/', 2
            $known = @($script:causes | ForEach-Object { $_.key } | Select-Object -Unique)
            if ($known -cnotcontains $name) { throw "-Poke: cause is one of $($known -join ', ')" }
            if ("$code") { Say (T 'sessionFailed' @((Get-Exit $code).text)) }
            Say "⚠ $(T $name)"; continue
        }
        # (fault=faultNetwork/128: the two lines of a download or a build that failed with that code and for that
        # reason; fetch=failed, after pick=<project>: the last fetch of its ready-made version as one that failed.)
        if ($key -eq 'fault') {
            $name, $code = $value -split '/', 2
            $known = @($script:faults | ForEach-Object { $_.key } | Select-Object -Unique)
            if ($known -cnotcontains $name) { throw "-Poke: fault is one of $($known -join ', ')" }
            if ("$code") { Say (T 'failed' @((Get-Exit $code).text, "%LOCALAPPDATA%\$($script:stateName)\launcher-tool.out")) }
            Say "⚠ $(Get-BuildFaultText ($script:faults | Where-Object { $_.key -ceq $name } | Select-Object -First 1))"; continue
        }
        if ($key -eq 'fetch') { $e = Get-Entry $script:pick; if ($e -and $value -eq 'failed') { Set-FetchFailed $e.key (Get-ReleaseAsset $e $e.rec); Show-Fork }; continue }
        # (backup=<name>, after tab=saves: that one of the backups listed there chosen; updates=off: the look at the start.)
        if ($key -eq 'backup') { $script:backupPick = $value; Show-SaveDetail; continue }
        # (detail=end, with -Shot: the parts of the Saves and the Forks tab that scroll are rendered at their end.)
        if ($key -eq 'detail') { $script:shotEnd = ($value -eq 'end'); continue }
        if ($key -eq 'updates') { $config.updateCheck = ($value -ne 'off'); Show-UpdateCheck; continue }
        # (padfetch=on: the pad add-on's switch and the bar as while its package is fetched; nothing is fetched.)
        if ($key -eq 'padfetch') { $script:padFetch = @{ urls = @(Get-PadUrls); at = 0; why = ''; web = @{ done = $false }; began = (Get-Date).AddSeconds(-3) }; Show-Pad; Show-Progress (T 'padFetchingBar' @($script:padPack.file)) 0 0 3; continue }
        # (cards=<name>, after tab=pc: one more card than this computer has, to see the choice of card.)
        if ($key -eq 'cards') { if ($script:pc) { $script:pc.cards = @($script:pc.cards) + @(@{ name = $value; memory = [double]2GB; driver = '' }); Show-Pc }; continue }
        # (rebar=off, after tab=pc: the card as the check would have found it with Resizable BAR off, a stand-in for its
        # list of memory ranges; also on, part, d3d, unknown and own: launcher-pc.ps1, Set-BarStandIn.)
        if ($key -eq 'rebar') { Set-BarStandIn $value; Show-Pc; Show-Guide; continue }
        # (windows=19045: that for Windows' build, to see what is said of a fork under Windows 10.)
        if ($key -eq 'windows') { $script:windowsBuild = [int]$value; $script:windowsBuildPoked = $true; Show-Ready; Show-Forks; Show-Fork; Show-Pc; Show-Guide; continue }
        # (windowsgate=look: whether a start is refused for Windows' build, which windows=<build> stands
        # in for; windowsgate=ask with -Shot: the message of the refusal, rendered to -ShotOut. Nothing runs.)
        if ($key -eq 'windowsgate') {
            switch ("$value") {
                'look' { "windowsgate: $(if (Test-WindowsTooOld) { 'refused' } else { 'ok' }) build=$(Get-WindowsBuild) needed=$($script:windowsNeeded) label=$(Get-WindowsLabel)" }
                'ask' { if ($Shot -and $ShotOut) { $null = Confirm-WindowsBuild $ShotOut; exit 0 } }
                default { throw '-Poke: windowsgate is look or ask' }
            }
            continue
        }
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
    # (A checkout not built yet: the line its start will be once it is, read from its source; said so on a line of its own.)
    if (-not $script:victory -and $script:root -and -not $script:edition) { Set-Runtime $script:root -Planned }
    # (The whole line as powershell.exe is given it: what runs, and nothing shortened.)
    # (A research toolkit has no start line: the line says so in its place.)
    $(if ($script:research) { "research: $($script:research) (cannot start the game from here)" } elseif ($script:victory) { Get-StartLine (Get-StartCommand) } else { '' }); Get-Summary
    if ($script:planned) { "planned: $($script:planned) (not built yet)" }
    "runtime: kind=$($script:kind) verb=$($script:verb) kin=$($script:kin) prefix=$($script:prefix) starter=$($script:starter) via=$($script:starterVia) exeparam=$($script:starterExeParam) skipped=$($script:starterSkipped) research=$($script:research) flags=$(@($script:verbFlags) -join ' ')"
    "from the fork's script: $(@($script:starterSources | Where-Object { $_ } | ForEach-Object { Split-Path $_ -Leaf }) -join ', ') -> $(@($script:startEnv.Keys) -join ' ')"
    foreach ($k in @($script:dllDirs.Keys)) { $d = $script:dllDirs[$k]; if ($d.dir -or $d.helper -or @($d.names).Count) { "files $($k): dir=$($d.dir) helper=$($d.helper) names=$(@($d.names) -join ',')" } }
    foreach ($m in @(Get-DllMissing)) { "missing: $($m.kind) (fetched by $(if ($m.helper) { $m.helper } else { 'none: the fork''s instructions' }))" }
    if ($script:forkKey) { foreach ($line in @(Get-BuildRecipe $script:fork)) { "build: $line" }; "options: $(@($script:starterFlags) + @($script:starterNotes) -join '   ')"; "choices: $(@($script:starterChoices.Keys | ForEach-Object { "-$_ [$($script:starterChoices[$_].values -join '|')] usual $($script:starterChoices[$_].usual)" }) -join '   ')"; "prepared with: $(@((Get-StarterSettings).Keys) -join ' ')"; "own settings: $(@(Get-OwnSettings) -join ', ')" }
    exit 0
}
if ($PrintBuild) {
    Find-Tools
    $r = New-Fork @{ dir = $PrintBuild.TrimEnd('\'); name = (Split-Path $PrintBuild -Leaf) }
    foreach ($line in @(Get-BuildRecipe $r)) { "build: $line" }
    "missing: $(@(Get-BuildNeeds $r) -join ', ')"; "scripts: $(@(Get-Helpers $r) -join ', ')"; "program: $(Find-Program $r.dir)"
    # (What the source says beside: launcher-detect.ps1.)
    if (Get-Command Get-SrcFacts -ErrorAction SilentlyContinue) {
        $f = Get-SrcFacts $r.dir
        if ($f) {
            $n = Get-SrcNames $r.dir
            "kind: $($f.kind)"; "workspace: $($f.ws)"; "exe: $($f.exe)"; "planned: $(@($f.programs) | Select-Object -First 1)"
            "start: $($f.verb)$(if ($f.has.exe) { ' <exe>' })$(if ($f.has.execute) { ' --execute' })$(if ($f.has.console) { ' --console' })$(if ($f.has.set) { ' --set' })"
            "family: $(if ($n) { $n.family }); prefix: $(if ($n) { $n.prefix }); prefixes: $(if ($n) { @($n.prefixes) -join ' ' })"
            "tools: $(@($f.tools) -join ', '); lacking: $(@(Get-ToolsLacking $f.tools) -join ', ')"
            "options: $(@(Get-SrcOptions $r.dir).Count)"
        }
    }
    exit 0
}
if ($Shot) {
    # A picture of the window for whoever changes its look: laid out and rendered, never shown.
    Update-HeroTitle
    $size = New-Object Windows.Size $ui.Root.Width, $ui.Root.Height
    $ui.Root.Measure($size); $ui.Root.Arrange((New-Object Windows.Rect $size)); $ui.Root.UpdateLayout()
    # (What is bound to a size that the layout made is set only now: once more.)
    $window.Dispatcher.Invoke([Action] { }, [Windows.Threading.DispatcherPriority]::ContextIdle); $ui.Root.UpdateLayout()
    if ($script:barMode) { Set-BarNow; $ui.Root.UpdateLayout() }
    if ($script:shotEnd) { foreach ($n in 'SDetail', 'FDetail') { if ($ui[$n].Parent -is [Windows.Controls.ScrollViewer]) { $ui[$n].Parent.ScrollToEnd() } }; $ui.Root.UpdateLayout() }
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
if ($Prepare -and (Test-Game)) { Read-Form; Save-Config; Add-All; if (-not $script:queue.Count) { exit 0 } }
$timer.Start()
[void]$window.ShowDialog()
# The window is closed, and what it had to keep is saved (Closing). What still runs in the
# background (a worker's runspace, Social's pipe, a download) ends with the process, now, and not
# only when it would end by itself: without a window nothing is left to wait for it.
[Environment]::Exit(0)
