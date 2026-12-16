# The launcher's parts for every fork on PortWatch's lists: the part "All options" of a fork on the
# Forks tab (every switch its source names and every flag of its start command, each with what it
# does, its values and its default, to be set per fork), the lists of PortWatch (its Lab builds and
# its tracker), fetched only when asked for and added from on a click, and the preset "Lab test" on
# the Play tab. Read into launcher.ps1 after launcher-forks.ps1 (it uses that file's window, texts
# and functions and launcher-detect.ps1's; it is not run by itself).
#
# What is set in "All options" is kept per fork in launcher.json (its record's `options`:
# 'env:<NAME>' or 'cli:--<flag>' and the value; '+' for a flag without a value) and passed at its
# start: the switches as variables of its process (or by --set where its start takes them so), the
# flags behind its start command. What is typed on the fork's settings still has the last word.

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            dTab_options = 'Alle Optionen'
            optNoSource = 'Die Optionen werden aus dem Quelltext gelesen: erst herunterladen (oder einen Ordner mit dem Quelltext hinzufügen).'
            optHead = '{0} Optionen aus dem Quelltext · Familie: {1} · Präfix: {2}'
            optResearch = 'Dieses Projekt ist ein Werkzeug oder eine Forschungsarbeit ({0}): Es lässt sich bauen, startet das Spiel aber nicht wie ein Fork.'
            optSearch = 'Suchen (Name, Text) …'; optAll = 'alle'; optSetOnly = 'nur gesetzte'
            optMore = '{0} weitere – Suche eingrenzen oder hier mehr zeigen'
            optNone = 'Keine Option passt.'
            optSaid = 'Ein Wert hier gilt bei jedem Start dieses Forks (leer = der Fork entscheidet selbst). Gespeichert in launcher.json.'
            optFlag = 'an'; optDefault = 'Standard: {0}'; optValues = 'Werte: {0}'; optAt = 'in {0}'
            hCommon = 'SO KOMMEN DIE EINSTELLUNGEN DES FENSTERS AN'
            cOutput = 'Ausgabe'; cUpscaler = 'Hochskalierer'; cMode = 'Modus'; cRender = 'Renderskala'; cFg = 'Frame Generation'; cCap = 'Bildrate-Grenze'; cRt = 'Raytracing'; cWindow = 'Fenster'; cOverlay = 'Overlay'; cConsole = 'Konsole'
            cNot = '– (nicht in diesem Fork)'; cFlag = 'Schalter des Starts {0}'
            fLab = 'PortWatch-Listen'; fLabTip = 'Zeigt die Lab-Builds und den Tracker von PortWatch (portwatch-vi.xyz). Geladen wird erst nach einem Klick auf „Laden“.'
            labHead = 'PORTWATCH-LISTEN'; labSay = 'Die Lab-Builds und der Tracker von portwatch-vi.xyz, auf Wunsch geladen. „Hinzufügen“ nimmt ein Projekt in die Liste links auf; heruntergeladen wird erst dort.'
            labLoad = 'Laden'; labReload = 'Neu laden'; labLoading = 'Lade die Listen von PortWatch …'; labFailed = 'PortWatch nicht erreichbar: {0}'; labLoaded = 'Geladen: {0} Lab-Builds, {1} Einträge im Tracker.'
            labBuilds = 'LAB-BUILDS ({0})'; labTracker = 'TRACKER ({0})'; labAdd = 'Hinzufügen'; labAdded = 'In der Liste'; labShow = 'Zeigen'
            labNoSource = 'Kein öffentliches Repository, und PortWatch nennt keine Quelle: Der Launcher kann diesen Build nicht holen.'; labGoneNote = 'PortWatch: {0}'
            labNoRepo = 'Kein öffentliches Repository: {0}'; labMissing = 'laut Tracker nicht mehr erreichbar'; labArchived = 'archiviert'
            labStatus = 'Status: {0} · Empfehlungen: {1}'; labAddedSaid = '{0} wurde in die Liste aufgenommen.'
            pLab = 'Lab-Test'; pLabTip = 'Voreinstellung für einen Lab-Test: Ausgabe 4K (3840×2160), gezeichnet 1440p (DLSS bzw. FSR Qualität, XeSS Ultra Qualität), Frame Generation aus, Overlay an, Protokoll an.'
            labRules = 'Lab-Test eingestellt: 4K-Ausgabe, 1440p gezeichnet ({0}), Frame Generation aus, Overlay und Protokoll an. Regeln: Der Desktop steht auf 3840×2160 (DSR/VSR stellst du selbst ein), NIS und RSR im Treiber aus, Hochskalierer und Frame Generation zählen nicht als echte Bildrate.'
            labUp_dlss = 'DLSS Qualität'; labUp_fsr = 'FSR Qualität'; labUp_xess = 'XeSS Ultra Qualität'; labUp_own = 'Hochskalierer des Spiels, 2/3'
            faultGone = 'Das Repository ist nicht erreichbar (gelöscht, privat, umbenannt oder gesperrt). Es wurde nicht nach einer Anmeldung gefragt; Link prüfen oder den Eintrag entfernen.'
            planResearch = '{0}: ein Werkzeug ohne Start des Spiels; es wird gebaut, aber nicht als Fork gestartet.'
            optOwnScript = 'Über das eigene Startskript des Forks starten ({0})'
            optOwnScriptTip = 'Aus (Standard): Der Launcher startet {0} selbst und gibt jede Einstellung so weiter, wie das Fenster sie zeigt. An: Das Startskript des Forks startet; es kann Einstellungen oder Dateien auf eigene Faust ändern.'
            optOwnScriptOff = 'Gestartet wird {0} selbst, mit den Einstellungen des Fensters.'
            optOwnScriptOn = 'Gestartet wird über das Startskript des Forks; was es selbst einstellt, liegt nicht beim Launcher.'
        }
        en = @{
            dTab_options = 'All options'
            optNoSource = 'The options are read from the source: download it first (or add a folder with the source).'
            optHead = '{0} options from the source · family: {1} · prefix: {2}'
            optResearch = 'This project is a tool or research work ({0}): it can be built, but it does not start the game as a fork does.'
            optSearch = 'Search (name, text) …'; optAll = 'all'; optSetOnly = 'set only'
            optMore = '{0} more – narrow the search or show more here'
            optNone = 'No option matches.'
            optSaid = 'A value here holds for every start of this fork (empty = the fork decides itself). Kept in launcher.json.'
            optFlag = 'on'; optDefault = 'default: {0}'; optValues = 'values: {0}'; optAt = 'in {0}'
            hCommon = 'HOW THE WINDOW''S SETTINGS ARRIVE'
            cOutput = 'Output'; cUpscaler = 'Upscaler'; cMode = 'Mode'; cRender = 'Render scale'; cFg = 'Frame generation'; cCap = 'Frame cap'; cRt = 'Ray tracing'; cWindow = 'Window'; cOverlay = 'Overlay'; cConsole = 'Console'
            cNot = '– (not in this fork)'; cFlag = 'flag of the start {0}'
            fLab = 'PortWatch lists'; fLabTip = 'Shows PortWatch''s Lab builds and tracker (portwatch-vi.xyz). Nothing is fetched before a click on "Load".'
            labHead = 'PORTWATCH LISTS'; labSay = 'The Lab builds and the tracker of portwatch-vi.xyz, fetched when asked for. "Add" puts a project in the list on the left; it is downloaded only from there.'
            labLoad = 'Load'; labReload = 'Load again'; labLoading = 'Fetching PortWatch''s lists …'; labFailed = 'PortWatch could not be reached: {0}'; labLoaded = 'Loaded: {0} Lab builds, {1} tracker entries.'
            labBuilds = 'LAB BUILDS ({0})'; labTracker = 'TRACKER ({0})'; labAdd = 'Add'; labAdded = 'In the list'; labShow = 'Show'
            labNoSource = 'No public repository, and PortWatch names no source: the launcher cannot fetch this build.'; labGoneNote = 'PortWatch: {0}'
            labNoRepo = 'No public repository: {0}'; labMissing = 'no longer reachable, says the tracker'; labArchived = 'archived'
            labStatus = 'status: {0} · endorsements: {1}'; labAddedSaid = '{0} was added to the list.'
            pLab = 'Lab test'; pLabTip = 'Preset for a Lab test: output 4K (3840×2160), drawn at 1440p (DLSS or FSR Quality, XeSS Ultra Quality), frame generation off, overlay on, log on.'
            labRules = 'Lab test set: 4K output, drawn at 1440p ({0}), frame generation off, overlay and log on. Rules: the desktop is at 3840×2160 (DSR/VSR is your own step), NIS and RSR off in the driver, upscalers and frame generation never count as real frame rate.'
            labUp_dlss = 'DLSS Quality'; labUp_fsr = 'FSR Quality'; labUp_xess = 'XeSS Ultra Quality'; labUp_own = 'the game''s own upscaler, 2/3'
            faultGone = 'The repository cannot be reached (deleted, private, renamed or blocked). No sign-in was asked for; check the link or remove the entry.'
            planResearch = '{0}: a tool that does not start the game; it is built, but not started as a fork.'
            optOwnScript = 'Start through the fork''s own script ({0})'
            optOwnScriptTip = 'Off (default): the launcher starts {0} itself and passes every setting as the window shows it. On: the fork''s start script starts it; it may change settings or files on its own.'
            optOwnScriptOff = '{0} itself is started, with the window''s settings.'
            optOwnScriptOn = 'Started through the fork''s start script; what it sets by itself is not up to the launcher.'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}

$script:labView = $false; $script:labFetch = @(); $script:labData = $null; $script:labError = ''
$script:labUrls = [ordered]@{ builds = 'https://portwatch-vi.xyz/api/lab/builds'; tracker = 'https://portwatch-vi.xyz/data/tracker.json' }
$script:optSearch = ''; $script:optGroup = ''; $script:optSetOnly = $false; $script:optLimit = 60; $script:optSeen = @{}; $script:optList = $null

# ---- All options ----
# Every option of a checkout (launcher-detect.ps1, Get-SrcOptions), read once per state of it.
function Get-ForkOptions($dir) {
    if (-not (Get-Command Get-SrcOptions -ErrorAction SilentlyContinue)) { return @() }
    $f = Get-SrcFacts $dir
    if (-not $f) { return @() }
    $key = "$($f.dir)|$($f.stamp)"
    if (-not $script:optSeen.ContainsKey($key)) { $script:optSeen[$key] = @(Get-SrcOptions $dir) }
    $script:optSeen[$key]
}
function Get-OptionKey($o) { "$($o.kind):$($o.name)" }
function Set-ForkOption($key, $optKey, $value) {
    $e = Get-Entry $key; if (-not $e) { return }
    $r = Get-Record $e
    $r.options = ConvertTo-Table $r.options
    $value = "$value".Trim()
    # (Only a value Windows passes as it is: no line breaks.)
    if ($value -match '[\r\n]') { return }
    if ("$($r.options[$optKey])" -eq $value -or ($value -eq '' -and -not $r.options.ContainsKey($optKey))) { return }
    if ($value -eq '') { $r.options.Remove($optKey) } else { $r.options[$optKey] = $value }
    Save-Config
    if ($e.key -eq $script:forkKey) { Update-Form }
}
# The choice "Start through the fork's own script" (off: its program itself). The fork in use is looked at anew.
function Set-ForkOwnScript($key, [bool]$on) {
    $e = Get-Entry $key; if (-not $e) { return }
    $r = Get-Record $e
    if ([bool]$r.ownScript -eq $on) { return }
    $r.ownScript = $on
    Save-Config
    if ($e.key -eq $script:forkKey) { Use-Runtime }
    Show-Fork
}
# How the window's own settings arrive at this fork: by which switch or flag of its own, or not at all.
function Get-CommonMap($f, $n) {
    $p = if ($n -and $n.prefix) { $n.prefix } else { 'VICTORY' }
    $has = { param($name) [bool]($n -and $n.count.ContainsKey($name)) }
    $flags = @($f.flags | ForEach-Object { $_.long })
    $play = $f.verb -eq 'play' -and $flags.Count
    $larp = $n -and $n.style -eq 'larp'
    $rows = @(
        @{ k = 'cOutput'; v = 'OUTPUT'; l = 'RESOLUTION'; c = '--res' }, @{ k = 'cUpscaler'; v = 'DLSS'; l = 'UPSCALER'; c = '--dlss' }, @{ k = 'cMode'; v = 'DLSS_MODE'; l = 'UPSCALER_SCALE'; c = '--dlss' },
        @{ k = 'cRender'; v = 'RENDER_SCALE'; l = 'RENDER_SCALE'; c = '' }, @{ k = 'cFg'; v = 'FRAMEGEN'; l = 'FRAME_GENERATION'; c = '--framegen' }, @{ k = 'cCap'; v = 'FRAME_INTERVAL_MS'; l = 'FRAME_RATE'; c = '--fps' },
        @{ k = 'cRt'; v = 'BVH_BUILDER'; l = 'BVH_BUILDER'; c = '' }, @{ k = 'cWindow'; v = 'WINDOW_MAX'; l = 'DISPLAY_MODE'; c = '' }, @{ k = 'cOverlay'; v = 'PANEL'; l = 'PERF_OVERLAY'; c = '' })
    foreach ($row in $rows) {
        $name = "$($p)_$(if ($larp) { $row.l } else { $row.v })"
        $via = if ($play -and $row.c -and $flags -contains $row.c) { T 'cFlag' @("$($f.verb) $($row.c)") } elseif (& $has $name) { $name } else { '' }
        @{ label = T $row.k; via = $via }
    }
    $console = if ($flags -contains '--series-s') { "$($f.verb) --series-s" } elseif ($f.has.console) { "$($f.verb) --console series-x|series-s" } else { '' }
    @{ label = T 'cConsole'; via = $(if ($console) { T 'cFlag' @($console) } else { '' }) }
}
function Show-ForkOptions($panel, $e, $r) {
    $add = { param($element, $below = 6) $element.Margin = New-Edge 0 0 0 $below; [void]$panel.Children.Add($element) }
    $head = { param($text) $t = New-Object Windows.Controls.TextBlock; $t.Style = $window.FindResource('Head'); $t.Text = $text; $t.Margin = New-Edge 0 8 0 6; [void]$panel.Children.Add($t) }
    if (-not $r -or -not $r.dir -or -not (Test-Path -LiteralPath $r.dir) -or -not (Get-Command Get-SrcFacts -ErrorAction SilentlyContinue)) { & $add (New-Text (T 'optNoSource') 12 0.7 $null -Wrap); return }
    $f = Get-SrcFacts $r.dir
    $n = Get-SrcNames $r.dir
    $list = @(Get-ForkOptions $r.dir)
    & $add (New-Text (T 'optHead' @($list.Count, $(if ($n -and $n.family) { $n.family } else { '–' }), $(if ($n -and $n.prefix) { $n.prefix } else { '–' }))) 12 0.9 $null -Wrap) 2
    if ($f.kind -in 'tool', 'cmake', 'python') { & $add (New-Text (T 'optResearch' @($f.kind)) 12 1 '#ffd166' -Wrap) 4 }
    # How it is started: its program itself where that has a start the launcher knows; its own start
    # script only where chosen here (Set-Runtime). Offered where it has such a script.
    $own = @($f.scripts | Where-Object { $_ -match '\.ps1$' })
    if ($f.kind -eq 'rust' -and $f.verb -and $own.Count) {
        $c = New-Object Windows.Controls.CheckBox; $c.Foreground = Get-Brush '#f5eef7'; $c.Tag = $e.key
        $c.Content = New-Text (T 'optOwnScript' @(($own | Select-Object -First 2) -join ', ')) 12 1 $null -Wrap
        $c.ToolTip = T 'optOwnScriptTip' @("$($f.exe).exe $($f.verb)")
        $c.IsChecked = [bool]$r.ownScript
        $c.Add_Click({ param($from, $x) Set-ForkOwnScript "$($from.Tag)" ([bool]$from.IsChecked) })
        & $add $c 2
        & $add (New-Text $(if ($r.ownScript) { T 'optOwnScriptOn' } else { T 'optOwnScriptOff' @("$($f.exe).exe $($f.verb)") }) 11 0.6 $null -Wrap) 4
    }
    # How the window's settings arrive at it.
    if ($f.kind -eq 'rust') {
        & $head (T 'hCommon')
        foreach ($c in @(Get-CommonMap $f $n)) {
            $g = New-Object Windows.Controls.Grid; $g.Margin = New-Edge 0 0 0 1
            foreach ($w in 150, 0) { $cd = New-Object Windows.Controls.ColumnDefinition; $cd.Width = if ($w) { New-Object Windows.GridLength $w } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($cd) }
            Add-Cell $g 0 (New-Text $c.label 11.5 0.8)
            Add-Cell $g 1 (New-Text $(if ($c.via) { $c.via } else { T 'cNot' }) 11.5 $(if ($c.via) { 1 } else { 0.45 }) $(if ($c.via) { '#8aecff' }))
            [void]$panel.Children.Add($g)
        }
    }
    & $head ((T 'dTab_options').ToUpperInvariant())
    & $add (New-Text (T 'optSaid') 11 0.6 $null -Wrap) 6
    # The search, the groups, and "set only".
    $search = New-Object Windows.Controls.TextBox
    $search.Background = Get-Brush '#1a1121'; $search.Foreground = Get-Brush '#f5eef7'; $search.BorderBrush = Get-Brush '#3d2c48'; $search.Padding = New-Edge 8 5 8 5; $search.FontSize = 12
    $search.Text = $script:optSearch; $search.ToolTip = T 'optSearch'; $search.Tag = $e.key
    $search.Add_TextChanged({ param($from, $x) $script:optSearch = $from.Text; $script:optLimit = 60; Show-OptionRows })
    & $add $search 6
    $groups = @($list | ForEach-Object { $_.group } | Select-Object -Unique | Sort-Object)
    $chips = New-Object Windows.Controls.WrapPanel; $chips.Margin = New-Edge 0 0 -6 6
    foreach ($gname in @('') + $groups + @('*set')) {
        $chip = New-Object Windows.Controls.RadioButton
        $chip.Style = $window.FindResource('Chip'); $chip.GroupName = 'optGroup'; $chip.Tag = $gname
        $chip.Content = if ($gname -eq '') { T 'optAll' } elseif ($gname -eq '*set') { T 'optSetOnly' } else { $gname }
        $chip.IsChecked = ($script:optGroup -eq $gname)
        $chip.Add_Click({ param($from, $x) $script:optGroup = "$($from.Tag)"; $script:optLimit = 60; Show-OptionRows })
        [void]$chips.Children.Add($chip)
    }
    [void]$panel.Children.Add($chips)
    $script:optList = New-Object Windows.Controls.StackPanel
    $script:optFor = @{ key = $e.key; list = $list }
    [void]$panel.Children.Add($script:optList)
    Show-OptionRows
}
# The rows of the options that match, at most $script:optLimit of them (WPF stays quick so).
function Show-OptionRows {
    $box = $script:optList; if (-not $box -or -not $script:optFor) { return }
    $box.Children.Clear()
    $e = Get-Entry $script:optFor.key; if (-not $e) { return }
    $set = ConvertTo-Table $(if ($e.rec) { $e.rec.options } else { @{} })
    $words = @("$script:optSearch".Trim() -split '\s+' | Where-Object { $_ })
    $hits = @($script:optFor.list | Where-Object {
        $o = $_
        $k = Get-OptionKey $o
        if ($script:optGroup -eq '*set') { if (-not $set.ContainsKey($k)) { return $false } }
        elseif ($script:optGroup -and $o.group -ne $script:optGroup) { return $false }
        $hay = "$($o.name) $($o.label) $($o.about) $($o.values)"
        -not @($words | Where-Object { $hay.IndexOf($_, [StringComparison]::OrdinalIgnoreCase) -lt 0 }).Count
    })
    if (-not $hits.Count) { [void]$box.Children.Add((New-Text (T 'optNone') 12 0.6)); return }
    foreach ($o in @($hits | Select-Object -First $script:optLimit)) {
        $k = Get-OptionKey $o
        $g = New-Object Windows.Controls.Grid; $g.Margin = New-Edge 0 0 0 6
        foreach ($w in 0, 180) { $cd = New-Object Windows.Controls.ColumnDefinition; $cd.Width = if ($w) { New-Object Windows.GridLength $w } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($cd) }
        $text = New-Object Windows.Controls.StackPanel; $text.Margin = New-Edge 0 0 10 0
        $title = New-Text "$($o.name)$(if ($o.label) { "  ·  $($o.label)" })" 12 1 $(if ($set.ContainsKey($k)) { '#ffb27a' }) -Bold
        $title.FontFamily = New-Object Windows.Media.FontFamily 'Consolas, Segoe UI'
        [void]$text.Children.Add($title)
        $about = "$($o.about)"; if ($about.Length -gt 260) { $about = $about.Substring(0, 259) + '…' }
        if ($about) { [void]$text.Children.Add((New-Text $about 11 0.75 $null -Wrap)) }
        $facts = @($o.group) + @(if ($o.values) { T 'optValues' @((Get-Short $o.values 90)) }) + @(if ($o.default) { T 'optDefault' @((Get-Short $o.default 40)) }) + @(if ($o.at) { T 'optAt' @($o.at) })
        [void]$text.Children.Add((New-Text ($facts -join '  ·  ') 10.5 0.5 $null -Wrap))
        Add-Cell $g 0 $text
        if ($o.kind -eq 'cli' -and $o.flag) {
            $c = New-Object Windows.Controls.CheckBox; $c.Content = T 'optFlag'; $c.Foreground = Get-Brush '#f5eef7'; $c.VerticalAlignment = 'Top'
            $c.IsChecked = ("$($set[$k])" -eq '+'); $c.Tag = $k
            $c.Add_Click({ param($from, $x) Set-ForkOption $script:optFor.key "$($from.Tag)" $(if ($from.IsChecked) { '+' } else { '' }) })
            Add-Cell $g 1 $c
        } else {
            $cb = New-Object Windows.Controls.ComboBox; $cb.IsEditable = $true; $cb.Tag = $k; $cb.VerticalAlignment = 'Top'; $cb.FontSize = 12
            $values = @('') + @("$($o.values)" -split '\s*[|,/]\s*' | ForEach-Object { ($_ -replace '\s*\(.*$', '' -replace '[`*"]', '').Trim() } | Where-Object { $_ -and $_.Length -le 40 -and $_ -notmatch '\s{2,}' } | Select-Object -Unique -First 20)
            foreach ($v in $values) { [void]$cb.Items.Add($v) }
            $cb.Text = "$($set[$k])"
            $cb.Add_LostFocus({ param($from, $x) Set-ForkOption $script:optFor.key "$($from.Tag)" $from.Text })
            $cb.Add_DropDownClosed({ param($from, $x) Set-ForkOption $script:optFor.key "$($from.Tag)" $from.Text })
            $cb.Add_KeyDown({ param($from, $x) if ($x.Key -eq 'Return') { Set-ForkOption $script:optFor.key "$($from.Tag)" $from.Text } })
            Add-Cell $g 1 $cb
        }
        [void]$box.Children.Add($g)
    }
    if ($hits.Count -gt $script:optLimit) {
        $b = New-Object Windows.Controls.Button; $b.Style = $window.FindResource('Quiet'); $b.Content = T 'optMore' @($hits.Count - $script:optLimit); $b.HorizontalAlignment = 'Left'
        $b.Add_Click({ $script:optLimit += 60; Show-OptionRows })
        [void]$box.Children.Add($b)
    }
}

# ---- PortWatch's lists, on a click ----
function Start-LabFetch {
    if ($script:labFetch.Count -or $script:edition) { return }
    $script:labError = ''
    $script:labFetch = @(foreach ($k in $script:labUrls.Keys) { $w = Start-Web $script:labUrls[$k]; $w.key = $k; $w })
    Show-Fork
}
# (Each look of the window's timer: Step-Forks.)
function Step-Lab {
    if (-not $script:labFetch.Count) { return }
    foreach ($w in $script:labFetch) { if (-not (Step-Web $w)) { return } }
    $data = @{ builds = @(); tracker = @(); at = (Get-Date).ToString((T 'date')) }
    $errors = @()
    foreach ($w in $script:labFetch) {
        if ($null -eq $w.text) { $errors += "$($w.url): $($w.error)"; continue }
        try {
            $j = "$($w.text)" | ConvertFrom-Json
            if ($w.key -eq 'builds') { $data.builds = @($j.builds) } else { $data.tracker = @($j.efforts) }
        } catch { $errors += "$($w.url): $($_.Exception.Message)" }
    }
    $script:labFetch = @(); $script:labData = $data; $script:labError = $errors -join '  ·  '
    Show-Fork
}
function Test-RepoName($repo) { [bool](Get-LabRepo $repo) }
# What a list names as a project's repository, read: owner/name on GitHub (or its link there), or
# the https link of a repository on another host (Gitea, Forgejo, Codeberg, GitLab: launcher-forks.ps1,
# Get-RepoPlace). `key` as the launcher's list keys it, `repo` (GitHub's owner/name, else ''),
# `url` (what Git fetches); nothing for anything else.
function Get-LabRepo($repo) {
    $text = "$repo".Trim() -replace '^https://(?:www\.)?github\.com/', '' -replace '\.git$', '' -replace '/+$', ''
    if ($text -match '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$' -and -not $text.Contains('..') -and -not $text.StartsWith('-')) { return @{ key = $text.ToLowerInvariant(); repo = $text; url = "https://github.com/$text.git" } }
    if ($text -match '^https://' -and (Get-Command Get-RepoPlace -ErrorAction SilentlyContinue)) {
        $p = Get-RepoPlace $text
        if ($p -and $p.kind -ne 'github') { return @{ key = ($p.git -replace '^https://', '' -replace '\.git$', '').ToLowerInvariant(); repo = ''; url = $p.git } }
    }
    $null
}
# A project of the lists taken into the launcher's list (not downloaded: that is done from there).
function Add-LabEntry($repo, $branch, $name) {
    $l = Get-LabRepo $repo
    if (-not $l) { return }
    $key = $l.key
    if (-not (Get-Entry $key)) {
        $config.forks[$key] = New-Fork @{ name = $(if ($name) { "$name" } else { ($key -split '/')[-1] }); repo = $l.repo; url = $l.url; pinned = $true }
        if ("$branch" -match '^[A-Za-z0-9_][A-Za-z0-9_./-]*$' -and -not "$branch".Contains('..')) { $config.forks[$key].branch = "$branch" }
        Save-Config
        Say (T 'labAddedSaid' @($repo))
    }
    Show-Forks; Show-Fork
}
function Show-LabLists($panel) {
    $add = { param($element, $below = 6) $element.Margin = New-Edge 0 0 0 $below; [void]$panel.Children.Add($element) }
    $head = { param($text) $t = New-Object Windows.Controls.TextBlock; $t.Style = $window.FindResource('Head'); $t.Text = $text; $t.Margin = New-Edge 0 8 0 6; [void]$panel.Children.Add($t) }
    & $head (T 'labHead')
    & $add (New-Text (T 'labSay') 11.5 0.7 $null -Wrap) 6
    $b = New-Object Windows.Controls.Button; $b.Style = $window.FindResource('Quiet'); $b.HorizontalAlignment = 'Left'
    $b.Content = T $(if ($script:labData) { 'labReload' } else { 'labLoad' }); $b.IsEnabled = -not $script:labFetch.Count
    $b.Add_Click({ Start-LabFetch })
    & $add $b 6
    if ($script:labFetch.Count) { & $add (New-Text (T 'labLoading') 12 0.8) 6 }
    if ($script:labError) { & $add (New-Text (T 'labFailed' @($script:labError)) 12 1 '#ff6a8a' -Wrap) 6 }
    $d = $script:labData
    if (-not $d) { return }
    & $add (New-Text (T 'labLoaded' @($d.builds.Count, $d.tracker.Count)) 11.5 0.7) 4
    # Whether a project of the lists can no longer be downloaded (launcher-forks.ps1, Get-ForkGone:
    # what the look at it, a failed download of it, PortWatch's list or the launcher's own list
    # said; nothing is asked of the network for this); of one on the tracker, also what the tracker
    # itself says (taken down, or missing). Nothing where it is not known to be gone.
    $goneOf = {
        param($repo, $x)
        $l = Get-LabRepo $repo
        $g = if ($l -and (Get-Command Get-ForkGone -ErrorAction SilentlyContinue)) { Get-ForkGone @{ key = $l.key; repo = $l.repo; url = $l.url; rec = $config.forks[$l.key]; known = $script:knownOf[$l.key] } } else { $null }
        if (-not $g -and $x -and ($x.nuked -or ($x.stats -and $x.stats.missing))) { $g = @{ why = (Get-NoteGone "$($x.nuked.note)"); from = 'portwatch'; at = '' } }
        $g
    }
    $row = {
        param($title, $sub, $repo, $branch, $name, $gone = $null)
        $g = New-Object Windows.Controls.Grid; $g.Margin = New-Edge 0 0 0 5
        foreach ($w in 0, 120) { $cd = New-Object Windows.Controls.ColumnDefinition; $cd.Width = if ($w) { New-Object Windows.GridLength $w } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($cd) }
        $t = New-Object Windows.Controls.StackPanel
        [void]$t.Children.Add((New-Text $title 12.5 1 $null -Bold))
        if ($sub) { [void]$t.Children.Add((New-Text $sub 11 0.65 $null -Wrap)) }
        # (That it can no longer be downloaded, and why: its whole reason for whoever points at it.)
        if ($gone) { $said = New-Text "✕ $(T 'tagGone') · $(Get-GoneShort $gone)" 11 1 '#ff6a8a' -Bold -Wrap; $said.ToolTip = New-Tip "$(Get-GoneText $gone) $(Get-GoneFrom $gone)"; [void]$t.Children.Add($said) }
        Add-Cell $g 0 $t
        $l = Get-LabRepo $repo
        if ($l) {
            $there = [bool](Get-Entry $l.key)
            $btn = New-Object Windows.Controls.Button; $btn.Style = $window.FindResource('Quiet'); $btn.VerticalAlignment = 'Top'
            $btn.Content = T $(if ($there) { 'labShow' } else { 'labAdd' }); $btn.Tag = "$repo|$branch|$name"
            $btn.Add_Click({ param($from, $x) $p = "$($from.Tag)" -split '\|', 3; $l = Get-LabRepo $p[0]; if (-not $l) { return }; if (Get-Entry $l.key) { $script:labView = $false; Select-Fork $l.key } else { Add-LabEntry $p[0] $p[1] $p[2] } })
            Add-Cell $g 1 $btn
        }
        [void]$panel.Children.Add($g)
    }
    & $head (T 'labBuilds' @($d.builds.Count))
    foreach ($x in $d.builds) {
        $repo = "$($x.repo)".Trim()
        $l = Get-LabRepo $repo
        # (A build without a repository: where PortWatch says it is shared (a chat server, a torrent),
        # in its own words and whole; that there is nothing to fetch from here, where it says nothing.)
        $source = ("$($x.source)" -replace '\s+', ' ').Trim()
        $sub = @($(if ($l) { $(if ($l.repo) { $l.repo } else { $l.url -replace '^https://', '' -replace '\.git$', '' }) } elseif ($source) { T 'labNoRepo' @((Get-Short $source 600)) } else { T 'labNoSource' })) + @(T 'labStatus' @("$($x.status)", "$($x.endorsements)"))
        & $row "$($x.name)" ($sub -join '  ·  ') $repo '' "$($x.name)" (& $goneOf $repo $null)
    }
    & $head (T 'labTracker' @($d.tracker.Count))
    foreach ($x in $d.tracker) {
        $flags = @(if ($x.stats -and $x.stats.missing) { T 'labMissing' }) + @(if ($x.stats -and $x.stats.archived) { T 'labArchived' })
        # (What PortWatch says of one that was taken down, or of one without a repository: its own note.)
        if ($x.nuked -and "$($x.nuked.note)") { $flags += T 'labGoneNote' @((Get-Short ("$($x.nuked.note)" -replace '\s+', ' ').Trim() 300)) }
        $place = if ("$($x.repo)") { "$($x.repo)$(if ($x.branch) { " @ $($x.branch)" })" } elseif ("$($x.byline)") { T 'labNoRepo' @((Get-Short "$($x.byline)" 200)) } else { T 'labNoSource' }
        $sub = @($place) + @("$($x.tier)") + @($(if ($x.gpu) { @($x.gpu) -join ', ' })) + $flags | Where-Object { $_ }
        & $row "$($x.name)" ($sub -join '  ·  ') "$($x.repo)" "$($x.branch)" "$($x.name)" (& $goneOf "$($x.repo)" $x)
    }
}

# ---- The preset "Lab test" (Play tab) ----
# 4K output drawn at 1440p: with DLSS on NVIDIA, FSR on AMD, XeSS on Intel, each in the mode that
# draws 2/3 of the output (XeSS's Ultra Quality is 1.5×, the same); where the fork has none of its
# own, the game's own upscaler, which draws 2/3 by itself. Frame generation off, overlay and log on.
function Set-LabPreset {
    $maker = Get-CardMaker (Get-CardInUse)
    $ui.P4k.IsChecked = $true
    Set-Choice 'output' ''; Set-Choice 'renderScale' ''; $config.upscaler = ''; $config.hostUpscaler = ''
    $used = 'own'
    if (Test-Row 'hostUpscaler') {
        $hostUp = if ($maker -eq 'nvidia') { 'dlss' } elseif ($maker -eq 'intel' -and ($script:kinXess -or $script:palmline)) { 'xess' } else { 'fsr' }
        $config.hostUpscaler = $hostUp; Set-Choice 'dlss' 'quality'; $used = $hostUp
    } elseif ((Test-Row 'dlss') -and $maker -eq 'nvidia') { Set-Choice 'dlss' 'quality'; $used = 'dlss' }
    else { Set-Choice 'dlss' '' }
    foreach ($k in 'frameGen', 'frameGenerator') { if ($rows[$k]) { Set-Choice $k '' } }
    $ui.Panel.IsChecked = $true; $ui.Log.IsChecked = $true
    Read-Form; Save-Config; Update-Form
    Say (T 'labRules' @((T "labUp_$used")))
}
function Set-LabTexts {
    if ($ui.FLab) { $ui.FLab.Content = T 'fLab'; $ui.FLab.ToolTip = T 'fLabTip' }
    if ($ui.PLab) { $ui.PLab.Content = T 'pLab'; $ui.PLab.ToolTip = T 'pLabTip' }
}
if ($ui.FLab) { $ui.FLab.Add_Click({ $script:labView = $true; $script:pick = ''; Show-Picked; Show-Fork }) }
if ($ui.PLab) { $ui.PLab.Add_Click({ Set-LabPreset }) }
if ($script:edition) { foreach ($n in 'FLab', 'PLab') { if ($ui[$n]) { $ui[$n].Visibility = 'Collapsed' } } }
Set-LabTexts

# (-Poke for whoever changes this part: lab=view, the lists' panel; lab=files:<folder>, the lists read from
# lab_builds.json and tracker.json kept in that folder in place of fetched ones; lab=search:<words>, the
# search of "All options"; lab=preset, the preset "Lab test" as a click sets it.)
function Invoke-LabPoke($value) {
    if ($value -eq 'view') { $script:labView = $true; Set-Tab 'forks'; Show-Fork; return }
    if ($value -eq 'preset') { Set-LabPreset; return }
    if ($value -like 'search:*') { $script:optSearch = $value.Substring(7); Show-Fork; return }
    if ($value -like 'files:*') {
        $dir = $value.Substring(6)
        $data = @{ builds = @(); tracker = @(); at = (Get-Date).ToString((T 'date')) }
        $b = Join-Path $dir 'lab_builds.json'; $t = Join-Path $dir 'tracker.json'
        if (Test-Path -LiteralPath $b) { $data.builds = @(([IO.File]::ReadAllText($b) | ConvertFrom-Json).builds) }
        if (Test-Path -LiteralPath $t) { $data.tracker = @(([IO.File]::ReadAllText($t) | ConvertFrom-Json).efforts) }
        $script:labData = $data; $script:labView = $true; Set-Tab 'forks'; Show-Fork; return
    }
    throw "-Poke: lab is view, preset, search:<words> or files:<folder>"
}
