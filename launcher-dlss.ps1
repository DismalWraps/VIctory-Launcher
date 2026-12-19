# The files of DLSS and XeSS for a runtime of larp's family (Palmline): found in the games installed
# here. Read into launcher.ps1 (it uses that file's window, texts, settings and timer; it is not run
# by itself).
#
# NVIDIA's nvngx_dlss.dll (the upscaler) and nvngx_dlssg.dll (its frame generation), and Intel's
# libxess.dll (XeSS) and libxess_fg.dll (its frame generation) may not be passed on with an
# open-source package, so Palmline does not bring them. Many games bring them, though. "Find
# DLSS/XeSS DLL" looks for them, only reading, in the folders games are installed in: the Steam
# libraries (libraryfolders.vdf of each Steam that Windows names), Epic's (its manifests, and Epic
# Games under Program Files), GOG's (as Windows names its games, and GOG Galaxy\Games), and
# XboxGames at the top of each fixed drive; or in a folder the player chooses. Of each kind the
# newest by its file version is taken (with the frame generation's file beside it, where two are
# equally new). Their folders are kept as dlssDir and xessDir in launcher.json and given to the
# runtime as <KIN>_DLSS_PATH and <KIN>_XESS_PATH (launcher.ps1, Get-StartSwitches): nothing is
# copied, nothing is written outside the launcher's own folder. The search runs beside the window
# (a runspace of its own), looks at most ten folders deep and stops after two minutes. DLSS is said
# only where the card is (or may be) NVIDIA's; XeSS runs on every card.
#
# Where none is found, "Download …" fetches them from their makers' own repositories on GitHub
# (NVIDIA/DLSS and intel/xess), each at one fixed version, only after a question that names the
# source, the licence, the size and the folder: see "Fetching the files from their makers" below.

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            dlssFind = 'DLSS-/XeSS-DLL suchen'; dlssPick = 'Ordner wählen …'; dlssForget = 'Vergessen'
            dlssFindTip = 'Sucht nvngx_dlss.dll und nvngx_dlssg.dll (DLSS) und libxess.dll und libxess_fg.dll (XeSS) in den hier installierten Spielen (Steam-Bibliotheken, Epic, GOG, XboxGames), nur lesend. Von jeder Art wird die neueste genommen; ihr Ordner wird der Laufzeit genannt ({0}, {1}). Nichts wird kopiert.'
            dlssPickTip = 'Einen Ordner wählen, in dem (oder darunter) eine nvngx_dlss.dll oder libxess.dll liegt, etwa den eines Spiels.'
            dlssForgetTip = 'Die gemerkten Ordner vergessen. Danach nimmt die Laufzeit nur, was neben ihr liegt.'
            dlssNone = 'DLSS: keine nvngx_dlss.dll. NVIDIA erlaubt nicht, sie mit Palmline mitzuliefern; viele Spiele bringen sie mit. „DLSS-/XeSS-DLL suchen“ sucht sie dort (nur lesend), nichts wird kopiert; „Herunterladen …“ holt sie nach Rückfrage bei NVIDIA.'
            dlssHave = 'DLSS: nvngx_dlss.dll {0} aus {1}.'; dlssHaveG = ' Frame Generation: nvngx_dlssg.dll {0}.'; dlssNoG = ' Keine nvngx_dlssg.dll dort: keine DLSS Frame Generation.'
            dlssHaveR = ' Ray Reconstruction: nvngx_dlssd.dll {0}.'; dlssNoR = ' Keine nvngx_dlssd.dll dort: keine DLSS Ray Reconstruction („Herunterladen …“ holt sie).'
            dlssLooking = 'Suche nvngx_dlss.dll und libxess.dll … {0:n0} Ordner durchgesehen.'
            dlssFound = 'DLSS: genommen wird nvngx_dlss.dll {0} aus {1} ({2} gefunden).'; dlssNothing = 'Keine nvngx_dlss.dll und keine libxess.dll gefunden ({0:n0} Ordner durchgesehen).'
            dlssNoPlaces = 'Keine Spielebibliothek gefunden (Steam, Epic, GOG, XboxGames). Mit „Ordner wählen …“ geht es von Hand.'
            dlssTimeUp = 'Die Suche wurde nach zwei Minuten beendet; genommen wird das Beste bis dahin.'; dlssFailed = 'Die Suche ging nicht: {0}'
            dlssGone = 'DLSS: der gemerkte Ordner hat keine nvngx_dlss.dll mehr ({0}).'
            xessNone = 'XeSS: keine libxess.dll. Palmline bringt sie nicht mit, viele Spiele schon; „DLSS-/XeSS-DLL suchen“ sucht sie dort (nur lesend); „Herunterladen …“ holt sie nach Rückfrage bei Intel.'
            xessHave = 'XeSS: libxess.dll {0} aus {1}.'; xessHaveG = ' Frame Generation: libxess_fg.dll {0}, mit libxell.dll.'; xessNoG = ' Für XeSS Frame Generation fehlt dort libxess_fg.dll oder libxell.dll (Spiele mit XeSS 2 Frame Generation oder Intels XeSS SDK bringen alle drei).'
            xessFound = 'XeSS: genommen wird libxess.dll {0} aus {1} ({2} gefunden).'
            xessGone = 'XeSS: der gemerkte Ordner hat keine libxess.dll mehr ({0}).'
            dllGet = 'Herunterladen …'
            dllGetTip = 'Lädt, was fehlt, aus dem offiziellen GitHub-Repository des Herstellers (NVIDIA/DLSS, intel/xess), in einer festen Version. Vorher wird gefragt; jede Datei wird nur genommen, wenn Größe und SHA-256 stimmen.'
            dllGetTitle = 'Dateien vom Hersteller laden?'
            dllGetAsk = 'Weder in deinen Spielen noch in einem gewählten Ordner liegt alles, was gebraucht wird. Der Launcher kann es direkt beim Hersteller laden:{2}{2}{0}{2}{2}Ziel: {1}{2}Jede Datei wird erst genommen, wenn ihre Größe und ihr SHA-256 mit den im Launcher festgeschriebenen übereinstimmen; sonst bleibt nichts liegen. Die Dateien gehören ihrem Hersteller und stehen unter dessen Lizenz, nicht unter der des Launchers.'
            dllGetKind = '{0} {1}: {2} ({3:n0} MB){6}Quelle: {4}{6}Lizenz: {5}'
            dllGetYes = 'Laden'
            dllMissTitle = 'DLSS-Datei fehlt'
            dllMissText = 'DLSS ist gewählt, aber es gibt noch keine nvngx_dlss.dll: weder in deinen Spielen noch in einem gewählten Ordner. NVIDIA erlaubt nicht, sie mit Palmline mitzuliefern.{0}{0}Der Launcher kann sie aus NVIDIAs offiziellem GitHub-Repository holen (vorher kommt eine Frage mit Quelle, Lizenz und Größe). Danach startet das Spiel von selbst.{0}{0}Unter „Spielen › Einstellungen“ beim Hochskalierer gibt es dafür auch die Knöpfe „DLSS-/XeSS-DLL suchen“ und „Herunterladen …“.'
            dllMissGet = 'Herunterladen …'; dllMissWithout = 'Ohne DLSS starten'
            dllMissRrTitle = 'Datei für Ray Reconstruction fehlt'
            dllMissRrText = 'DLSS Ray Reconstruction ist im Spiel eingeschaltet, aber neben der nvngx_dlss.dll in Gebrauch liegt keine nvngx_dlssd.dll. Ohne sie rechnet DLSS nur hoch, Ray Reconstruction bleibt aus. NVIDIA erlaubt nicht, sie mit Palmline mitzuliefern.{0}{0}Der Launcher kann NVIDIAs DLSS-Dateien (mit nvngx_dlssd.dll) aus NVIDIAs offiziellem GitHub-Repository holen (vorher kommt eine Frage mit Quelle, Lizenz und Größe). Danach startet das Spiel von selbst.'
            dllMissRrWithout = 'Ohne Ray Reconstruction starten'
            dllStartAfter = 'Geladen: das Spiel startet jetzt.'
            dllFetching = 'Lade {0} von {1} … {2:n1} von {3:n1} MB'
            dllFetchingBar = 'Lade {0}'
            dllGot = '{0} {1}: geladen und geprüft, in {2}.'
            dllHave = '{0} {1}: lag schon geladen und geprüft in {2}.'
            dllBad = '{0} ist nicht die erwartete Datei (SHA-256 {1}, erwartet {2}); nichts davon wird genommen.'
            dllBadSize = '{0} hat {1:n0} Bytes statt {2:n0}; nichts davon wird genommen.'
            dllFailed = '{0} {1}: nicht geladen ({2}). Nichts davon wurde behalten.'
        }
        en = @{
            dlssFind = 'Find DLSS/XeSS DLL'; dlssPick = 'Choose folder …'; dlssForget = 'Forget'
            dlssFindTip = 'Looks for nvngx_dlss.dll and nvngx_dlssg.dll (DLSS) and libxess.dll and libxess_fg.dll (XeSS) in the games installed here (Steam libraries, Epic, GOG, XboxGames), only reading. Of each kind the newest is taken; its folder is named to the runtime ({0}, {1}). Nothing is copied.'
            dlssPickTip = 'Choose a folder with an nvngx_dlss.dll or libxess.dll in it (or below it), a game''s folder for instance.'
            dlssForgetTip = 'Forget the folders kept. Then the runtime only takes what lies beside it.'
            dlssNone = 'DLSS: no nvngx_dlss.dll. NVIDIA does not allow it to be shipped with Palmline; many games bring it. "Find DLSS/XeSS DLL" looks for it there (only reading); nothing is copied. "Download …" fetches it from NVIDIA after a question.'
            dlssHave = 'DLSS: nvngx_dlss.dll {0} from {1}.'; dlssHaveG = ' Frame generation: nvngx_dlssg.dll {0}.'; dlssNoG = ' No nvngx_dlssg.dll there: no DLSS frame generation.'
            dlssHaveR = ' Ray Reconstruction: nvngx_dlssd.dll {0}.'; dlssNoR = ' No nvngx_dlssd.dll there: no DLSS Ray Reconstruction ("Download …" fetches it).'
            dlssLooking = 'Looking for nvngx_dlss.dll and libxess.dll … {0:n0} folders looked at.'
            dlssFound = 'DLSS: nvngx_dlss.dll {0} from {1} is taken ({2} found).'; dlssNothing = 'No nvngx_dlss.dll and no libxess.dll found ({0:n0} folders looked at).'
            dlssNoPlaces = 'No game library found (Steam, Epic, GOG, XboxGames). "Choose folder …" does it by hand.'
            dlssTimeUp = 'The search was stopped after two minutes; the best found until then is taken.'; dlssFailed = 'The search did not work: {0}'
            dlssGone = 'DLSS: the folder kept has no nvngx_dlss.dll any more ({0}).'
            xessNone = 'XeSS: no libxess.dll. Palmline does not bring it, many games do; "Find DLSS/XeSS DLL" looks for it there (only reading); "Download …" fetches it from Intel after a question.'
            xessHave = 'XeSS: libxess.dll {0} from {1}.'; xessHaveG = ' Frame generation: libxess_fg.dll {0}, with libxell.dll.'; xessNoG = ' For XeSS frame generation libxess_fg.dll or libxell.dll is missing there (games with XeSS 2 frame generation, or Intel''s XeSS SDK, bring all three).'
            xessFound = 'XeSS: libxess.dll {0} from {1} is taken ({2} found).'
            xessGone = 'XeSS: the folder kept has no libxess.dll any more ({0}).'
            dllGet = 'Download …'
            dllGetTip = 'Fetches what is missing from the maker''s official GitHub repository (NVIDIA/DLSS, intel/xess), at one fixed version. It asks first; each file is taken only if its size and SHA-256 are right.'
            dllGetTitle = 'Fetch the files from their maker?'
            dllGetAsk = 'Neither your games nor a folder chosen have all that is needed. The launcher can fetch it straight from its maker:{2}{2}{0}{2}{2}To: {1}{2}Each file is taken only once its size and SHA-256 match the ones written into the launcher; otherwise nothing is kept. The files belong to their maker and are under its licence, not the launcher''s.'
            dllGetKind = '{0} {1}: {2} ({3:n0} MB){6}Source: {4}{6}Licence: {5}'
            dllGetYes = 'Fetch'
            dllMissTitle = 'DLSS file missing'
            dllMissText = 'DLSS is chosen, but there is no nvngx_dlss.dll yet: neither in your games nor in a folder chosen. NVIDIA does not allow it to be shipped with Palmline.{0}{0}The launcher can fetch it from NVIDIA''s official GitHub repository (a question with the source, the licence and the size comes first). The game then starts by itself.{0}{0}Under "Play › Settings", at the upscaler, there are also the buttons "Find DLSS/XeSS DLL" and "Download …" for this.'
            dllMissGet = 'Download …'; dllMissWithout = 'Start without DLSS'
            dllMissRrTitle = 'File for Ray Reconstruction missing'
            dllMissRrText = 'DLSS Ray Reconstruction is on in the game, but there is no nvngx_dlssd.dll beside the nvngx_dlss.dll in use. Without it DLSS only upscales and Ray Reconstruction stays off. NVIDIA does not allow it to be shipped with Palmline.{0}{0}The launcher can fetch NVIDIA''s DLSS files (with nvngx_dlssd.dll) from NVIDIA''s official GitHub repository (a question with the source, the licence and the size comes first). The game then starts by itself.'
            dllMissRrWithout = 'Start without Ray Reconstruction'
            dllStartAfter = 'Fetched: the game starts now.'
            dllFetching = 'Fetching {0} from {1} … {2:n1} of {3:n1} MB'
            dllFetchingBar = 'Fetching {0}'
            dllGot = '{0} {1}: fetched and checked, in {2}.'
            dllHave = '{0} {1}: was already fetched and checked, in {2}.'
            dllBad = '{0} is not the file expected (SHA-256 {1}, expected {2}); nothing of it is taken.'
            dllBadSize = '{0} has {1:n0} bytes instead of {2:n0}; nothing of it is taken.'
            dllFailed = '{0} {1}: not fetched ({2}). Nothing of it was kept.'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}

# Each kind looked for: its file, the file of its frame generation, the setting its folder is kept
# in, its folder beside the runtime's program, and the runtime's switch for it.
$script:dllKinds = [ordered]@{
    dlss = @{ file = 'nvngx_dlss.dll'; g = 'nvngx_dlssg.dll'; rr = 'nvngx_dlssd.dll'; setting = 'dlssDir'; sub = 'dlss'; switch = 'DLSS_PATH' }
    xess = @{ file = 'libxess.dll'; g = 'libxess_fg.dll'; also = 'libxell.dll'; setting = 'xessDir'; sub = 'xess'; switch = 'XESS_PATH' }
}
$script:dlssWork = $null
# A file's version as Windows reads it (a [version], $null where it has none).
function Get-DlssVersion($file) {
    try {
        $v = [Diagnostics.FileVersionInfo]::GetVersionInfo("$file")
        if ($v.FileMajorPart -or $v.FileMinorPart -or $v.FileBuildPart -or $v.FilePrivatePart) { return New-Object Version $v.FileMajorPart, $v.FileMinorPart, $v.FileBuildPart, $v.FilePrivatePart }
    } catch { }
    $null
}
# The folders games are installed in, as this computer has them (those that are there).
function Get-DlssRoots {
    $roots = New-Object Collections.Generic.List[string]
    $add = { param($p) if ("$p".Trim() -and (Test-Path -LiteralPath "$p".Trim() -PathType Container)) { $roots.Add([IO.Path]::GetFullPath("$p".Trim()).TrimEnd('\')) } }
    # Steam: each Steam Windows names, and every library in its libraryfolders.vdf.
    $steams = @()
    foreach ($k in @(@('HKCU:\Software\Valve\Steam', 'SteamPath'), @('HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'InstallPath'), @('HKLM:\SOFTWARE\Valve\Steam', 'InstallPath'))) {
        try { $p = (Get-ItemProperty -LiteralPath $k[0] -ErrorAction Stop).($k[1]); if ($p) { $steams += "$p".Replace('/', '\') } } catch { }
    }
    foreach ($s in @($steams | Select-Object -Unique)) {
        & $add (Join-Path $s 'steamapps\common')
        $vdf = Join-Path $s 'steamapps\libraryfolders.vdf'
        if (Test-Path -LiteralPath $vdf -PathType Leaf) {
            try { foreach ($m in [regex]::Matches([IO.File]::ReadAllText($vdf), '"path"\s+"([^"]+)"')) { & $add (Join-Path ($m.Groups[1].Value.Replace('\\', '\')) 'steamapps\common') } } catch { }
        }
    }
    # Epic: where its manifests say a game lies, and its usual folder.
    $manifests = Join-Path "$env:ProgramData" 'Epic\EpicGamesLauncher\Data\Manifests'
    if ($env:ProgramData -and (Test-Path -LiteralPath $manifests)) {
        foreach ($f in @(Get-ChildItem -LiteralPath $manifests -Filter '*.item' -File -ErrorAction SilentlyContinue)) { try { & $add ((Get-Content -LiteralPath $f.FullName -Raw | ConvertFrom-Json).InstallLocation) } catch { } }
    }
    foreach ($pf in @($env:ProgramFiles, ${env:ProgramFiles(x86)}) | Where-Object { $_ }) { & $add (Join-Path $pf 'Epic Games'); & $add (Join-Path $pf 'GOG Galaxy\Games') }
    # GOG: as Windows names its games.
    foreach ($key in 'HKLM:\SOFTWARE\WOW6432Node\GOG.com\Games', 'HKLM:\SOFTWARE\GOG.com\Games') {
        try { foreach ($g in @(Get-ChildItem -LiteralPath $key -ErrorAction Stop)) { try { & $add (Get-ItemProperty -LiteralPath $g.PSPath -ErrorAction Stop).path } catch { } } } catch { }
    }
    # Xbox: XboxGames at the top of each fixed drive.
    foreach ($d in @([IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady })) { & $add (Join-Path $d.RootDirectory.FullName 'XboxGames') }
    # (A folder inside another one already there is looked at with it.)
    $all = @($roots | Select-Object -Unique | Sort-Object Length)
    @($all | Where-Object { $r = $_; -not @($all | Where-Object { $_ -ne $r -and $r.StartsWith("$_\", [StringComparison]::OrdinalIgnoreCase) }).Count })
}
# The search itself, in a runspace of its own: every folder under `$roots` (ten deep at most, no
# links followed) with one of the kinds' files in it, with its kind, its version and that of the
# frame generation's file beside it. `$say.seen` counts the folders looked at; `$say.stop` ends it.
$script:dlssSearch = {
    param($roots, $say, $kinds)
    $found = New-Object Collections.ArrayList
    $ver = { param($f) try { $v = [Diagnostics.FileVersionInfo]::GetVersionInfo($f); New-Object Version $v.FileMajorPart, $v.FileMinorPart, $v.FileBuildPart, $v.FilePrivatePart } catch { $null } }
    foreach ($root in $roots) {
        $stack = New-Object Collections.Stack; $stack.Push(@($root, 0))
        while ($stack.Count -and -not $say.stop) {
            $item = $stack.Pop(); $dir = $item[0]; $depth = $item[1]
            $say.seen++
            try {
                foreach ($kind in $kinds.Keys) {
                    $dll = [IO.Path]::Combine($dir, $kinds[$kind].file)
                    if ([IO.File]::Exists($dll)) {
                        $g = [IO.Path]::Combine($dir, $kinds[$kind].g)
                        # (XeSS's frame generation needs Intel's latency library beside it too: without it, none.)
                        $whole = [IO.File]::Exists($g) -and (-not $kinds[$kind].also -or [IO.File]::Exists([IO.Path]::Combine($dir, $kinds[$kind].also)))
                        $rr = $kinds[$kind].rr -and [IO.File]::Exists([IO.Path]::Combine($dir, $kinds[$kind].rr))
                        [void]$found.Add(@{ kind = $kind; dir = $dir; version = (& $ver $dll); g = $(if ($whole) { & $ver $g } else { $null }); rr = $rr })
                    }
                }
                if ($depth -ge 10) { continue }
                foreach ($sub in [IO.Directory]::EnumerateDirectories($dir)) {
                    try { if (([IO.File]::GetAttributes($sub) -band [IO.FileAttributes]::ReparsePoint) -eq 0) { $stack.Push(@($sub, ($depth + 1))) } } catch { }
                }
            } catch { }
        }
    }
    , $found.ToArray()
}
# The best of what was found of one kind: the newest file, of two equally new the one with its frame
# generation's file beside it, then the one whose frame generation's file is newer. XeSS: a folder with
# its frame generation whole (libxess_fg.dll and libxell.dll) first, then the newest.
function Select-DlssBest($found, $kind = 'dlss') {
    $zero = New-Object Version 0, 0, 0, 0
    $whole = @{ Expression = { if ($kind -eq 'xess') { [bool]$_.g } else { $true } }; Descending = $true }
    @($found | Where-Object { "$($_.kind)" -eq $kind -or (-not $_.kind -and $kind -eq 'dlss') } | Sort-Object $whole, @{ Expression = { if ($_.version) { $_.version } else { $zero } }; Descending = $true }, @{ Expression = { [bool]$_.g }; Descending = $true }, @{ Expression = { [bool]$_.rr }; Descending = $true }, @{ Expression = { if ($_.g) { $_.g } else { $zero } }; Descending = $true }) | Select-Object -First 1
}
function Start-DlssSearch($roots) {
    if ($script:dlssWork) { return }
    $roots = @($roots | Where-Object { $_ })
    if (-not $roots.Count) { Say (T 'dlssNoPlaces'); return }
    $say = [hashtable]::Synchronized(@{ seen = 0; stop = $false })
    $kinds = @{}; foreach ($k in $script:dllKinds.Keys) { $kinds[$k] = @{ file = $script:dllKinds[$k].file; g = $script:dllKinds[$k].g; also = $script:dllKinds[$k].also; rr = $script:dllKinds[$k].rr } }
    $shell = [PowerShell]::Create()
    [void]$shell.AddScript($script:dlssSearch).AddArgument($roots).AddArgument($say).AddArgument($kinds)
    $script:dlssWork = @{ shell = $shell; handle = $shell.BeginInvoke(); say = $say; began = $script:clock.Elapsed.TotalSeconds; timeUp = $false }
    Show-Dlss
}
# (Each look of the window's timer.)
function Step-DlssSearch {
    $w = $script:dlssWork
    if (-not $w) { return }
    if (-not $w.handle.IsCompleted) {
        if ($script:clock.Elapsed.TotalSeconds - $w.began -gt 120 -and -not $w.say.stop) { $w.say.stop = $true; $w.timeUp = $true }
        if ($ui.DlssSay) { $ui.DlssSay.Text = T 'dlssLooking' @([int]$w.say.seen) }
        return
    }
    $script:dlssWork = $null
    try {
        $found = @($w.shell.EndInvoke($w.handle) | ForEach-Object { $_ } | Where-Object { $_ -is [Collections.IDictionary] })
        if ($w.timeUp) { Say (T 'dlssTimeUp') }
        $any = $false
        foreach ($kind in $script:dllKinds.Keys) {
            $best = Select-DlssBest $found $kind
            if (-not $best) { continue }
            $any = $true
            $config[$script:dllKinds[$kind].setting] = "$($best.dir)"
            Say (T "$($kind)Found" @("$($best.version)", $best.dir, @($found | Where-Object { $_.kind -eq $kind }).Count))
        }
        if ($any) { Save-Config; Update-Form } else { Say (T 'dlssNothing' @([int]$w.say.seen)) }
    } catch { Say (T 'dlssFailed' @($_.Exception.Message)) } finally { $w.shell.Dispose() }
    Show-Dlss
}
# The file of a kind the runtime takes now: the folder kept, else its folder beside the runtime's
# program, else the program's own folder ($null where there is none).
function Get-DlssNow($kind = 'dlss') {
    if (-not $script:victory) { return $null }
    $k = $script:dllKinds[$kind]
    $beside = Split-Path "$($script:victory)"
    foreach ($d in @("$($config[$k.setting])", (Join-Path $beside $k.sub), $beside) | Where-Object { $_ }) {
        $f = Join-Path $d $k.file
        if (Test-Path -LiteralPath $f -PathType Leaf) {
            $g = Join-Path $d $k.g
            $whole = (Test-Path -LiteralPath $g -PathType Leaf) -and (-not $k.also -or (Test-Path -LiteralPath (Join-Path $d $k.also) -PathType Leaf))
            $rr = $null; if ($k.rr) { $r = Join-Path $d $k.rr; if (Test-Path -LiteralPath $r -PathType Leaf) { $rr = Get-DlssVersion $r; if (-not $rr) { $rr = '?' } } }
            return @{ dir = $d; version = (Get-DlssVersion $f); g = $(if ($whole) { Get-DlssVersion $g } else { $null }); rr = $rr }
        }
    }
    $null
}
# The lines and the buttons under the runtime's upscaler: shown with a runtime of larp's family that
# has it. The DLSS line only where the card is not known to be another maker's.
function Show-Dlss {
    if (-not $ui.DlssBox) { return }
    $has = Get-UpscaleHas
    $on = [bool]($script:kin -and (Test-Row 'hostUpscaler'))
    $ui.DlssBox.Visibility = $(if ($on) { 'Visible' } else { 'Collapsed' })
    if (-not $on) { return }
    $ui.DlssFind.Content = T 'dlssFind'; $ui.DlssFind.ToolTip = T 'dlssFindTip' @("$($script:kin)_DLSS_PATH", "$($script:kin)_XESS_PATH"); $ui.DlssFind.IsEnabled = -not $script:dlssWork
    $ui.DlssPick.Content = T 'dlssPick'; $ui.DlssPick.ToolTip = T 'dlssPickTip'; $ui.DlssPick.IsEnabled = -not $script:dlssWork
    $ui.DlssForget.Content = T 'dlssForget'; $ui.DlssForget.ToolTip = T 'dlssForgetTip'; $ui.DlssForget.Visibility = $(if ("$($config.dlssDir)$($config.xessDir)") { 'Visible' } else { 'Collapsed' })
    $ui.DlssGet.Content = T 'dllGet'; $ui.DlssGet.ToolTip = T 'dllGetTip'
    $ui.DlssGet.Visibility = $(if ($script:dllFetch -or @(Get-DllWanted).Count) { 'Visible' } else { 'Collapsed' })
    $ui.DlssGet.IsEnabled = -not ($script:dlssWork -or $script:dllFetch)
    foreach ($n in 'DlssFind', 'DlssPick', 'DlssForget') { $ui[$n].IsEnabled = -not ($script:dlssWork -or $script:dllFetch) }
    if ($script:dlssWork) { $ui.DlssSay.Text = T 'dlssLooking' @([int]$script:dlssWork.say.seen); return }
    if ($script:dllFetch) { return }
    $lines = @()
    if ($has.nvidia -ne $false) {
        $now = Get-DlssNow 'dlss'; $kept = "$($config.dlssDir)"
        $lines += if ($now) {
            (T 'dlssHave' @("$(if ($now.version) { $now.version } else { '?' })", $now.dir)) + $(if ($now.g) { T 'dlssHaveG' @("$($now.g)") } else { T 'dlssNoG' }) + $(if ($now.rr) { T 'dlssHaveR' @("$($now.rr)") } else { T 'dlssNoR' })
        } elseif ($kept) { (T 'dlssGone' @($kept)) + ' ' + (T 'dlssNone') } else { T 'dlssNone' }
    }
    $now = Get-DlssNow 'xess'; $kept = "$($config.xessDir)"
    $lines += if ($now) {
        (T 'xessHave' @("$(if ($now.version) { $now.version } else { '?' })", $now.dir)) + $(if ($now.g) { T 'xessHaveG' @("$($now.g)") } else { T 'xessNoG' })
    } elseif ($kept) { (T 'xessGone' @($kept)) + ' ' + (T 'xessNone') } else { T 'xessNone' }
    $ui.DlssSay.Text = $lines -join "`n"
}

# ---- Fetching the files from their makers, when asked ----
# Where neither the games here nor a folder chosen have them, "Download …" fetches the files from
# their makers' own repositories on GitHub: NVIDIA's DLSS SDK (NVIDIA/DLSS) and Intel's XeSS SDK
# (intel/xess), each at one fixed commit, every file with its size and SHA-256 written down here
# (and the maker's licence beside them). Only what is missing is offered (DLSS only where the card
# is or may be NVIDIA's), and nothing is fetched before the question, which names the source, the
# licence, the size and the folder, is answered with yes. A file is fetched under another name and
# taken only if its size and SHA-256 are the ones written down; if one of a kind is not, nothing of
# that kind is kept. They go to dll\<kind>-<version> in the launcher's own folder (%LOCALAPPDATA%,
# so an update of the launcher or of the runtime leaves them), and that folder is kept as dlssDir or
# xessDir, as a folder found would be. With DLSS comes nvngx_dlssd.dll, which DLSS Ray Reconstruction
# needs. Of a kind fetched before, only the files missing or not as written down are fetched again.
$script:dllGet = [ordered]@{
    dlss = @{ who = 'NVIDIA DLSS'; version = '310.9.16'; page = 'https://github.com/NVIDIA/DLSS/tree/v310.9.16'; licence = 'https://github.com/NVIDIA/DLSS/blob/v310.9.16/LICENSE.txt'
        base = 'https://raw.githubusercontent.com/NVIDIA/DLSS/9981c6350dc58c0ce21f024fd65e31e851c31689/'
        files = @(
            @{ path = 'lib/Windows_x86_64/rel/nvngx_dlss.dll'; size = 58956912; sha = 'd00b5b0ab29c3ca101b70c3a5ecb3a01b7ef33766a3383a28a18623083e6123e' }
            @{ path = 'lib/Windows_x86_64/rel/nvngx_dlssg.dll'; size = 7506544; sha = '8d59d49b36410dd6b62fef2503a5871d347415bd85d943fa0848563a95dd50c7' }
            @{ path = 'lib/Windows_x86_64/rel/nvngx_dlssd.dll'; size = 48343664; sha = 'b49435ae346f227feafe7bbe937d88277ea0ee7323975ec06488f377fdb46cee' }
            @{ path = 'LICENSE.txt'; size = 26620; sha = 'd4216e39ebef5f9b50a6712ebb37beeb5379862a67733a9999c651f21592aaf0' }
        ) }
    xess = @{ who = 'Intel XeSS'; version = '3.0.2'; page = 'https://github.com/intel/xess/tree/v3.0.2'; licence = 'https://github.com/intel/xess/blob/v3.0.2/LICENSE.txt'
        base = 'https://raw.githubusercontent.com/intel/xess/8fe81bdbbaf00b3c1b733fd0d830c333dc84e6f0/'
        files = @(
            @{ path = 'bin/libxess.dll'; size = 77795704; sha = '251659dd84a3e84de67c886a4186e01f3eca49b00641906fe38bb6b807e5d5b7' }
            @{ path = 'bin/libxess_fg.dll'; size = 22957432; sha = 'ec5e0c65e075570c6ede72618bb666d0be0c2e10b2ea9762c0fe8cb8e375ab27' }
            @{ path = 'bin/libxell.dll'; size = 415368; sha = 'd2030dcd694fda8f2ec7e044b13e6db8f0b56d4ba9113a5efad334e3f3ded8c7' }
            @{ path = 'LICENSE.txt'; size = 4194; sha = '784be42c39a4a4d03cf85d88e15e59d75828fca773ce45b8dbfffbd7eaf208df' }
        ) }
}
$script:dllFetch = $null
function Get-DllGetDir($kind) { Join-Path $state "dll\$kind-$($script:dllGet[$kind].version)" }
function Get-FileSha256($file) {
    $sha = [Security.Cryptography.SHA256]::Create(); $in = [IO.File]::OpenRead($file)
    try { [BitConverter]::ToString($sha.ComputeHash($in)).Replace('-', '').ToLowerInvariant() } finally { $in.Dispose(); $sha.Dispose() }
}
# '' if `$file` is the one written down (its size, then its SHA-256), else why not.
function Test-DllFile($file, $want) {
    $name = Split-Path -Leaf $want.path
    try {
        $size = (New-Object IO.FileInfo $file).Length
        if ($size -ne $want.size) { return T 'dllBadSize' @($name, $size, $want.size) }
        $has = Get-FileSha256 $file
        if ($has -ne $want.sha) { return T 'dllBad' @($name, $has, $want.sha) }
        ''
    } catch { "$($_.Exception.Message)" }
}
# Whether a kind lies fetched already, whole and as written down.
function Test-DllGot($kind) {
    $dir = Get-DllGetDir $kind
    -not @($script:dllGet[$kind].files | Where-Object { Test-DllFile (Join-Path $dir (Split-Path -Leaf $_.path)) $_ }).Count
}
# The kinds that are missing, or whole without their frame generation (DLSS: or without ray
# reconstruction's file): what "Download …" offers.
function Get-DllWanted {
    if (-not $script:victory -or -not $script:kin) { return @() }
    $has = Get-UpscaleHas
    @(foreach ($kind in $script:dllGet.Keys) {
            if ($kind -eq 'dlss' -and $has.nvidia -eq $false) { continue }
            $now = Get-DlssNow $kind
            if (-not $now -or -not $now.g -or ($script:dllKinds[$kind].rr -and -not $now.rr)) { $kind }
        })
}
# The button pressed: what is missing and lies fetched already is taken; for the rest the question,
# then the fetch, beside the window (Step-DllFetch, by the timer).
function Request-DllGet {
    if ($script:dllFetch -or $script:dlssWork -or $Shot -or $PrintStart) { return }
    $kinds = @(Get-DllWanted)
    $left = @()
    foreach ($kind in $kinds) {
        if (Test-DllGot $kind) {
            $config[$script:dllKinds[$kind].setting] = Get-DllGetDir $kind
            Say (T 'dllHave' @($script:dllGet[$kind].who, $script:dllGet[$kind].version, (Get-DllGetDir $kind)))
        } else { $left += $kind }
    }
    if ($kinds.Count -ne $left.Count) { Save-Config; Update-Form }
    if (-not $left.Count) { Show-Dlss; return }
    if (-not (Show-Ask (T 'dllGetTitle') (Get-DllAskText $left) (T 'dllGetYes') (T 'askNo'))) { return }
    $jobs = foreach ($kind in $left) {
        $have = Get-DllGetDir $kind
        foreach ($f in $script:dllGet[$kind].files) {
            if (Test-DllFile (Join-Path $have (Split-Path -Leaf $f.path)) $f) { @{ kind = $kind; want = $f; url = $script:dllGet[$kind].base + $f.path; name = (Split-Path -Leaf $f.path) } }
        }
    }
    $script:dllFetch = @{ jobs = @($jobs); at = -1; bad = @{}; began = Get-Date; total = [double](@($jobs | ForEach-Object { $_.want.size }) | Measure-Object -Sum).Sum; done = 0.0 }
    Start-DllNext
    Show-Dlss
}
# The question's text: each kind with its source, licence and size, and the folder.
function Get-DllAskText($kinds) {
    $parts = foreach ($kind in $kinds) {
        $g = $script:dllGet[$kind]
        $names = (@($g.files | Where-Object { $_.path -like '*.dll' } | ForEach-Object { Split-Path -Leaf $_.path }) -join ', ')
        $have = Get-DllGetDir $kind
        $mb = 0.0; foreach ($x in $g.files) { if (Test-DllFile (Join-Path $have (Split-Path -Leaf $x.path)) $x) { $mb += $x.size } }; $mb /= 1MB
        T 'dllGetKind' @($g.who, $g.version, $names, $mb, $g.page, $g.licence, "`n")
    }
    T 'dllGetAsk' @(($parts -join "`n`n"), (Join-Path $state 'dll'), "`n")
}
# (A kind's files are fetched into <folder>.new-<this process> first; it becomes the folder once all are there.)
function Get-DllStage($kind) { "$(Get-DllGetDir $kind).new-$PID" }
# The next file asked for, first by .NET, then (where that fails) by Windows' curl.exe.
function Start-DllNext {
    $f = $script:dllFetch
    $f.at++
    while ($f.at -lt $f.jobs.Count -and $f.bad.Contains($f.jobs[$f.at].kind)) { $f.done += $f.jobs[$f.at].want.size; $f.at++ }
    if ($f.at -ge $f.jobs.Count) { Complete-DllFetch; return }
    $j = $f.jobs[$f.at]
    $stage = Get-DllStage $j.kind
    try {
        if ($f.at -eq 0 -or $f.jobs[$f.at - 1].kind -ne $j.kind) {
            foreach ($old in @(Get-ChildItem -LiteralPath (Split-Path $stage) -Directory -Filter "$(Split-Path -Leaf (Get-DllGetDir $j.kind)).new-*" -ErrorAction SilentlyContinue)) { Remove-Item -LiteralPath $old.FullName -Recurse -Force -ErrorAction SilentlyContinue }
            [void][IO.Directory]::CreateDirectory($stage)
            # (The kind's files fetched before and as written down go into the new folder as they are.)
            $have = Get-DllGetDir $j.kind
            foreach ($w in $script:dllGet[$j.kind].files) {
                $leaf = Split-Path -Leaf $w.path
                if (-not @($f.jobs | Where-Object { $_.kind -eq $j.kind -and $_.name -eq $leaf }).Count) { Copy-Item -LiteralPath (Join-Path $have $leaf) -Destination (Join-Path $stage $leaf) -Force -ErrorAction Stop }
            }
        }
        $j.part = Join-Path $stage "$($j.name).part"
        if (Test-Path -LiteralPath $j.part) { Remove-Item -LiteralPath $j.part -Force -ErrorAction Stop }
        $client = New-Object Net.WebClient; Set-WebClient $client
        $j.client = $client; $j.task = $client.DownloadFileTaskAsync([Uri]$j.url, $j.part)
    } catch { $j.client = $null; $j.why = "$($_.Exception.Message)"; if (-not (Start-DllCurl $j)) { Stop-DllKind $j $j.why } }
}
function Start-DllCurl($j) {
    $curl = Get-Curl
    if (-not $curl -or $j.curled) { return $false }
    $j.curled = $true
    try {
        if (Test-Path -LiteralPath $j.part) { Remove-Item -LiteralPath $j.part -Force -ErrorAction Stop }
        $line = @('--silent', '--fail', '--location', '--max-time', '1800', '--user-agent', 'VIctory-Launcher', '--output', ('"{0}"' -f (Split-Path -Leaf $j.part)), ('"{0}"' -f $j.url))
        $p = Start-Process -FilePath $curl -ArgumentList $line -WorkingDirectory (Get-Literal (Split-Path $j.part)) -WindowStyle Hidden -PassThru
        $null = $p.Handle
        $j.process = $p
        $true
    } catch { $false }
}
# A kind given up: its folder being filled goes, the rest of its files are not asked for.
function Stop-DllKind($j, $why) {
    $f = $script:dllFetch
    $f.bad[$j.kind] = $true
    $g = $script:dllGet[$j.kind]
    Say (T 'dllFailed' @($g.who, $g.version, "$why".Trim()))
    try { $stage = Get-DllStage $j.kind; if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction Stop } } catch { }
    $f.done += $j.want.size
    Start-DllNext
}
# (Each look of the window's timer.)
function Step-DllFetch {
    $f = $script:dllFetch
    if (-not $f -or $f.at -lt 0 -or $f.at -ge $f.jobs.Count) { return }
    $j = $f.jobs[$f.at]
    $ended = if ($j.process) { $j.process.HasExited } elseif ($j.task) { $j.task.IsCompleted } else { $true }
    if (-not $ended) {
        $now = 0.0; try { if (Test-Path -LiteralPath $j.part) { $now = [double](New-Object IO.FileInfo $j.part).Length } } catch { }
        if ($ui.DlssSay) { $ui.DlssSay.Text = T 'dllFetching' @($j.name, $script:dllGet[$j.kind].who, ($now / 1MB), ($j.want.size / 1MB)) }
        if ($null -eq $script:step -and -not $script:queue.Count) { Show-Progress (T 'dllFetchingBar' @($script:dllGet[$j.kind].who)) ([int](($f.done + $now) / 1MB)) ([int]($f.total / 1MB)) ((Get-Date) - $f.began).TotalSeconds 'MB' }
        return
    }
    $why = ''
    if ($j.process) { if ($j.process.ExitCode -ne 0) { $why = "curl $($j.process.ExitCode)" } }
    elseif ($j.task) {
        if ($j.task.Status -ne 'RanToCompletion') { $e = $j.task.Exception; while ($e -and $e.InnerException) { $e = $e.InnerException }; $why = if ($e) { "$($e.Message)" } else { 'canceled' } }
        try { $j.client.Dispose() } catch { }
        $j.client = $null; $j.task = $null
        if ($why -and (Start-DllCurl $j)) { return }
    }
    if (-not $why) { $why = Test-DllFile $j.part $j.want }
    if (-not $why) {
        try {
            $to = Join-Path (Split-Path $j.part) $j.name
            if (Test-Path -LiteralPath $to) { Remove-Item -LiteralPath $to -Force -ErrorAction Stop }
            [IO.File]::Move($j.part, $to)
        } catch { $why = "$($_.Exception.Message)" }
    }
    if ($why) { Stop-DllKind $j $why; return }
    $f.done += $j.want.size
    # (The kind's last file: its folder becomes the one kept.)
    if ($f.at + 1 -ge $f.jobs.Count -or $f.jobs[$f.at + 1].kind -ne $j.kind) { Complete-DllKind $j.kind }
    Start-DllNext
}
function Complete-DllKind($kind) {
    $final = Get-DllGetDir $kind; $stage = Get-DllStage $kind; $g = $script:dllGet[$kind]
    try {
        if (Test-Path -LiteralPath $final) { Remove-Item -LiteralPath $final -Recurse -Force -ErrorAction Stop }
        [IO.Directory]::Move($stage, $final)
        $config[$script:dllKinds[$kind].setting] = $final
        Save-Config
        Say (T 'dllGot' @($g.who, $g.version, $final))
    } catch { $script:dllFetch.bad[$kind] = $true; Say (T 'dllFailed' @($g.who, $g.version, "$($_.Exception.Message)".Trim())) }
}
function Complete-DllFetch {
    $bad = $script:dllFetch -and @($script:dllFetch.bad.Keys).Count
    $script:dllFetch = $null
    # (Asked for by Play's question about the missing DLSS file: the start follows once all came.)
    $after = $script:startAfterDll; $script:startAfterDll = $false
    if ($null -eq $script:step -and -not $script:queue.Count) { Hide-Progress }
    Update-Form
    Show-Dlss
    if ($after -and -not $bad -and (Get-DlssNow 'dlss')) { Say (T 'dllStartAfter'); [void]$window.Dispatcher.BeginInvoke([Action] { Start-Title }, [Windows.Threading.DispatcherPriority]::Background) }
}

# The box under the rows of the upscaler: the lines, and the four buttons.
if ($ui.RowDlss -and $ui.RowDlss.Parent -is [Windows.Controls.Panel]) {
    $box = New-Object Windows.Controls.StackPanel; $box.Margin = New-Object Windows.Thickness 0, 0, 0, 8
    $sayLine = New-Object Windows.Controls.TextBlock; $sayLine.FontSize = 11; $sayLine.Opacity = 0.75; $sayLine.TextWrapping = 'Wrap'; $sayLine.Margin = New-Object Windows.Thickness 0, 0, 0, 6
    $buttons = New-Object Windows.Controls.WrapPanel
    $ui.DlssBox = $box; $ui.DlssSay = $sayLine
    foreach ($n in 'DlssFind', 'DlssPick', 'DlssGet', 'DlssForget') {
        $b = New-Object Windows.Controls.Button; $b.Style = $window.FindResource('Quiet'); $b.FontSize = 11.5
        $ui[$n] = $b; [void]$buttons.Children.Add($b)
    }
    [void]$box.Children.Add($sayLine); [void]$box.Children.Add($buttons)
    $parent = $ui.RowDlss.Parent
    $parent.Children.Insert($parent.Children.IndexOf($ui.RowDlss) + 1, $box)
    $ui.DlssFind.Add_Click({ Start-DlssSearch @(Get-DlssRoots) })
    $ui.DlssPick.Add_Click({
            $d = New-Object Windows.Forms.FolderBrowserDialog
            $d.Description = T 'dlssPickTip'
            if ($d.ShowDialog() -eq 'OK') { Start-DlssSearch @($d.SelectedPath) }
        })
    $ui.DlssForget.Add_Click({ $config.dlssDir = ''; $config.xessDir = ''; Save-Config; Update-Form; Show-Dlss })
    $ui.DlssGet.Add_Click({ Request-DllGet })
    $timer.Add_Tick({ if ($script:dlssWork) { Step-DlssSearch }; if ($script:dllFetch) { Step-DllFetch } })
}
