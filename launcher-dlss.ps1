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

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            dlssFind = 'DLSS-/XeSS-DLL suchen'; dlssPick = 'Ordner wählen …'; dlssForget = 'Vergessen'
            dlssFindTip = 'Sucht nvngx_dlss.dll und nvngx_dlssg.dll (DLSS) und libxess.dll und libxess_fg.dll (XeSS) in den hier installierten Spielen (Steam-Bibliotheken, Epic, GOG, XboxGames), nur lesend. Von jeder Art wird die neueste genommen; ihr Ordner wird der Laufzeit genannt ({0}, {1}). Nichts wird kopiert.'
            dlssPickTip = 'Einen Ordner wählen, in dem (oder darunter) eine nvngx_dlss.dll oder libxess.dll liegt, etwa den eines Spiels.'
            dlssForgetTip = 'Die gemerkten Ordner vergessen. Danach nimmt die Laufzeit nur, was neben ihr liegt.'
            dlssNone = 'DLSS: keine nvngx_dlss.dll. NVIDIA erlaubt nicht, sie mit Palmline mitzuliefern; viele Spiele bringen sie mit. „DLSS-/XeSS-DLL suchen“ sucht sie dort (nur lesend), nichts wird kopiert.'
            dlssHave = 'DLSS: nvngx_dlss.dll {0} aus {1}.'; dlssHaveG = ' Frame Generation: nvngx_dlssg.dll {0}.'; dlssNoG = ' Keine nvngx_dlssg.dll dort: keine DLSS Frame Generation.'
            dlssLooking = 'Suche nvngx_dlss.dll und libxess.dll … {0:n0} Ordner durchgesehen.'
            dlssFound = 'DLSS: genommen wird nvngx_dlss.dll {0} aus {1} ({2} gefunden).'; dlssNothing = 'Keine nvngx_dlss.dll und keine libxess.dll gefunden ({0:n0} Ordner durchgesehen).'
            dlssNoPlaces = 'Keine Spielebibliothek gefunden (Steam, Epic, GOG, XboxGames). Mit „Ordner wählen …“ geht es von Hand.'
            dlssTimeUp = 'Die Suche wurde nach zwei Minuten beendet; genommen wird das Beste bis dahin.'; dlssFailed = 'Die Suche ging nicht: {0}'
            dlssGone = 'DLSS: der gemerkte Ordner hat keine nvngx_dlss.dll mehr ({0}).'
            xessNone = 'XeSS: keine libxess.dll. Palmline bringt sie nicht mit, viele Spiele schon; „DLSS-/XeSS-DLL suchen“ sucht sie dort (nur lesend).'
            xessHave = 'XeSS: libxess.dll {0} aus {1}.'; xessHaveG = ' Frame Generation: libxess_fg.dll {0}, mit libxell.dll.'; xessNoG = ' Für XeSS Frame Generation fehlt dort libxess_fg.dll oder libxell.dll (Spiele mit XeSS 2 Frame Generation oder Intels XeSS SDK bringen alle drei).'
            xessFound = 'XeSS: genommen wird libxess.dll {0} aus {1} ({2} gefunden).'
            xessGone = 'XeSS: der gemerkte Ordner hat keine libxess.dll mehr ({0}).'
        }
        en = @{
            dlssFind = 'Find DLSS/XeSS DLL'; dlssPick = 'Choose folder …'; dlssForget = 'Forget'
            dlssFindTip = 'Looks for nvngx_dlss.dll and nvngx_dlssg.dll (DLSS) and libxess.dll and libxess_fg.dll (XeSS) in the games installed here (Steam libraries, Epic, GOG, XboxGames), only reading. Of each kind the newest is taken; its folder is named to the runtime ({0}, {1}). Nothing is copied.'
            dlssPickTip = 'Choose a folder with an nvngx_dlss.dll or libxess.dll in it (or below it), a game''s folder for instance.'
            dlssForgetTip = 'Forget the folders kept. Then the runtime only takes what lies beside it.'
            dlssNone = 'DLSS: no nvngx_dlss.dll. NVIDIA does not allow it to be shipped with Palmline; many games bring it. "Find DLSS/XeSS DLL" looks for it there (only reading); nothing is copied.'
            dlssHave = 'DLSS: nvngx_dlss.dll {0} from {1}.'; dlssHaveG = ' Frame generation: nvngx_dlssg.dll {0}.'; dlssNoG = ' No nvngx_dlssg.dll there: no DLSS frame generation.'
            dlssLooking = 'Looking for nvngx_dlss.dll and libxess.dll … {0:n0} folders looked at.'
            dlssFound = 'DLSS: nvngx_dlss.dll {0} from {1} is taken ({2} found).'; dlssNothing = 'No nvngx_dlss.dll and no libxess.dll found ({0:n0} folders looked at).'
            dlssNoPlaces = 'No game library found (Steam, Epic, GOG, XboxGames). "Choose folder …" does it by hand.'
            dlssTimeUp = 'The search was stopped after two minutes; the best found until then is taken.'; dlssFailed = 'The search did not work: {0}'
            dlssGone = 'DLSS: the folder kept has no nvngx_dlss.dll any more ({0}).'
            xessNone = 'XeSS: no libxess.dll. Palmline does not bring it, many games do; "Find DLSS/XeSS DLL" looks for it there (only reading).'
            xessHave = 'XeSS: libxess.dll {0} from {1}.'; xessHaveG = ' Frame generation: libxess_fg.dll {0}, with libxell.dll.'; xessNoG = ' For XeSS frame generation libxess_fg.dll or libxell.dll is missing there (games with XeSS 2 frame generation, or Intel''s XeSS SDK, bring all three).'
            xessFound = 'XeSS: libxess.dll {0} from {1} is taken ({2} found).'
            xessGone = 'XeSS: the folder kept has no libxess.dll any more ({0}).'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}

# Each kind looked for: its file, the file of its frame generation, the setting its folder is kept
# in, its folder beside the runtime's program, and the runtime's switch for it.
$script:dllKinds = [ordered]@{
    dlss = @{ file = 'nvngx_dlss.dll'; g = 'nvngx_dlssg.dll'; setting = 'dlssDir'; sub = 'dlss'; switch = 'DLSS_PATH' }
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
                        [void]$found.Add(@{ kind = $kind; dir = $dir; version = (& $ver $dll); g = $(if ($whole) { & $ver $g } else { $null }) })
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
    @($found | Where-Object { "$($_.kind)" -eq $kind -or (-not $_.kind -and $kind -eq 'dlss') } | Sort-Object $whole, @{ Expression = { if ($_.version) { $_.version } else { $zero } }; Descending = $true }, @{ Expression = { [bool]$_.g }; Descending = $true }, @{ Expression = { if ($_.g) { $_.g } else { $zero } }; Descending = $true }) | Select-Object -First 1
}
function Start-DlssSearch($roots) {
    if ($script:dlssWork) { return }
    $roots = @($roots | Where-Object { $_ })
    if (-not $roots.Count) { Say (T 'dlssNoPlaces'); return }
    $say = [hashtable]::Synchronized(@{ seen = 0; stop = $false })
    $kinds = @{}; foreach ($k in $script:dllKinds.Keys) { $kinds[$k] = @{ file = $script:dllKinds[$k].file; g = $script:dllKinds[$k].g; also = $script:dllKinds[$k].also } }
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
            return @{ dir = $d; version = (Get-DlssVersion $f); g = $(if ($whole) { Get-DlssVersion $g } else { $null }) }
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
    if ($script:dlssWork) { $ui.DlssSay.Text = T 'dlssLooking' @([int]$script:dlssWork.say.seen); return }
    $lines = @()
    if ($has.nvidia -ne $false) {
        $now = Get-DlssNow 'dlss'; $kept = "$($config.dlssDir)"
        $lines += if ($now) {
            (T 'dlssHave' @("$(if ($now.version) { $now.version } else { '?' })", $now.dir)) + $(if ($now.g) { T 'dlssHaveG' @("$($now.g)") } else { T 'dlssNoG' })
        } elseif ($kept) { (T 'dlssGone' @($kept)) + ' ' + (T 'dlssNone') } else { T 'dlssNone' }
    }
    $now = Get-DlssNow 'xess'; $kept = "$($config.xessDir)"
    $lines += if ($now) {
        (T 'xessHave' @("$(if ($now.version) { $now.version } else { '?' })", $now.dir)) + $(if ($now.g) { T 'xessHaveG' @("$($now.g)") } else { T 'xessNoG' })
    } elseif ($kept) { (T 'xessGone' @($kept)) + ' ' + (T 'xessNone') } else { T 'xessNone' }
    $ui.DlssSay.Text = $lines -join "`n"
}

# The box under the rows of the upscaler: the lines, and the three buttons.
if ($ui.RowDlss -and $ui.RowDlss.Parent -is [Windows.Controls.Panel]) {
    $box = New-Object Windows.Controls.StackPanel; $box.Margin = New-Object Windows.Thickness 0, 0, 0, 8
    $sayLine = New-Object Windows.Controls.TextBlock; $sayLine.FontSize = 11; $sayLine.Opacity = 0.75; $sayLine.TextWrapping = 'Wrap'; $sayLine.Margin = New-Object Windows.Thickness 0, 0, 0, 6
    $buttons = New-Object Windows.Controls.WrapPanel
    $ui.DlssBox = $box; $ui.DlssSay = $sayLine
    foreach ($n in 'DlssFind', 'DlssPick', 'DlssForget') {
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
    $timer.Add_Tick({ if ($script:dlssWork) { Step-DlssSearch } })
}
