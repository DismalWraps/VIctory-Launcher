# The runtimes' own caches: what Palmline, VIctory, larp and the forks the launcher downloaded keep
# of the title (translated shaders, built pipelines, decoded pictures, DirectStorage's files). Their
# sizes go into the PC check, a very full one is said under "Ready to play" too, and each can be
# cleared. Read into launcher.ps1 after the other parts (it uses that file's window, texts,
# questions and settings; it is not run by itself).
#
# Only the parts of a cache folder named here are measured and cleared (shaders, pipelines,
# images, dstorage); anything else in it stays, and so does the data folder beside it (the saves).
# A cache folder holds hundreds of thousands of small files: measuring and clearing run on a
# thread of their own, and nothing is cleared while a runtime runs.

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            pcRtCache = 'Laufzeit-Cache'
            rtMeasuring = 'Wird gemessen …'
            rtSaid = '{0}: {1:n1} GB'
            rtOwn = ' (gewählter Fork)'
            rtPart_shaders = 'Shader'; rtPart_pipelines = 'Pipelines'; rtPart_images = 'Bilder'; rtPart_dstorage = 'DirectStorage'; rtPartSaid = '{0} {1:n1} GB'
            rtFull = 'Sehr voll – leeren empfohlen, wenn du Platz brauchst. Danach übersetzt die Laufzeit die Shader neu (Vorbereitung, einige Minuten).'
            rtLowDisk = 'Auf dem Laufwerk sind nur noch {0:n0} GB frei – leeren empfohlen. Danach übersetzt die Laufzeit die Shader neu (Vorbereitung, einige Minuten).'
            rtClean = 'Leeren …'
            rtCleaning = 'Wird geleert …'
            rtAskTitle = 'Laufzeit-Cache leeren?'
            rtAsk = 'Aus {0} werden die Shader, Pipelines, Bilder und DirectStorage-Dateien gelöscht ({1:n1} GB).{2}Spielstände und Einstellungen bleiben, sie liegen woanders. Danach ist die Vorbereitung neu nötig: Shader übersetzen und Pipelines vorwärmen dauern einige Minuten, bis dahin ruckelt das Spiel.'
            rtYes = 'Leeren'
            rtDone = 'Laufzeit-Cache {0}: {1:n1} GB gelöscht.'
            rtFailed = '{0:n0} Dateien ließen sich nicht löschen, die erste: {1}'
            rtWarnNv = '⚠ NVIDIA-Shader-Cache {0:n1} GB: sehr voll, leeren empfohlen (PC-CHECK). Bei uns ging das mit Abstürzen nach wenigen Minuten einher.'
            rtWarnRt = '⚠ Laufzeit-Cache {0}: {1:n1} GB, leeren empfohlen (PC-CHECK).'
        }
        en = @{
            pcRtCache = 'Runtime cache'
            rtMeasuring = 'Being measured …'
            rtSaid = '{0}: {1:n1} GB'
            rtOwn = ' (chosen fork)'
            rtPart_shaders = 'shaders'; rtPart_pipelines = 'pipelines'; rtPart_images = 'pictures'; rtPart_dstorage = 'DirectStorage'; rtPartSaid = '{0} {1:n1} GB'
            rtFull = 'Very full – clearing it is recommended if you need the room. Afterwards the runtime translates the shaders again (preparation, a few minutes).'
            rtLowDisk = 'Only {0:n0} GB are free on its drive – clearing it is recommended. Afterwards the runtime translates the shaders again (preparation, a few minutes).'
            rtClean = 'Clear …'
            rtCleaning = 'Being cleared …'
            rtAskTitle = 'Clear the runtime cache?'
            rtAsk = 'The shaders, pipelines, pictures and DirectStorage files are deleted from {0} ({1:n1} GB).{2}Saves and settings stay, they lie elsewhere. Preparing is needed again afterwards: translating the shaders and warming up the pipelines take a few minutes, and the game stutters until then.'
            rtYes = 'Clear'
            rtDone = 'Runtime cache {0}: {1:n1} GB deleted.'
            rtFailed = '{0:n0} files could not be deleted, the first: {1}'
            rtWarnNv = '⚠ NVIDIA shader cache {0:n1} GB: very full, clearing it is recommended (PC CHECK). Here that went with crashes after a few minutes.'
            rtWarnRt = '⚠ Runtime cache {0}: {1:n1} GB, clearing it is recommended (PC CHECK).'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}

# ---- Which caches there are ----
$script:rtParts = @('shaders', 'pipelines', 'images', 'dstorage')
# Every cache folder of a runtime on this PC: the one the chosen fork is given (or has by its own
# setting), the runtimes' own under %LOCALAPPDATA%, and those the launcher gives the forks it
# downloaded. Each once, and only where it is there: @{ dir; name; own }.
function Get-RuntimeCacheRoots {
    $out = New-Object Collections.ArrayList; $seen = @{}
    $add = {
        param($dir, $name, $own)
        $dir = "$dir".Trim().TrimEnd('\'); if (-not $dir) { return }
        $k = $dir.ToLowerInvariant()
        if ($seen.ContainsKey($k)) { if ($own) { $seen[$k].own = $true }; return }
        if (-not (Test-Path -LiteralPath $dir -PathType Container)) { return }
        $e = @{ dir = $dir; name = $name; own = [bool]$own }; $seen[$k] = $e; [void]$out.Add($e)
    }
    $paths = try { Get-PathSettings } catch { @{} }
    foreach ($k in @($paths.Keys)) { if ("$k" -like '*_CACHE_DIR' -and $paths[$k]) { & $add $paths[$k] (Split-Path $paths[$k] -Leaf) $true } }
    $proc = "$($script:procName)".ToLowerInvariant()
    foreach ($n in 'palmline', 'victory', 'larp') {
        $v = [Environment]::GetEnvironmentVariable("$($n.ToUpperInvariant())_CACHE_DIR")
        if ($v) { & $add $v $n ($proc -eq $n) }
        & $add (Join-Path $env:LOCALAPPDATA "$n\cache") $n ($proc -eq $n -and -not $paths.Count)
    }
    $mine = Join-Path $state 'cache'
    if (Test-Path -LiteralPath $mine) { foreach ($d in @(Get-ChildItem -LiteralPath $mine -Directory -ErrorAction SilentlyContinue)) { & $add $d.FullName $d.Name $false } }
    @($out)
}

# ---- Measuring, on a thread of its own ----
$script:rtCaches = $null    # @{ at; list }: the last measure
$script:rtJob = $null       # the measure or the clearing on its way
$script:rtFresh = [TimeSpan]::FromMinutes(10)
$script:rtWork = {
    param($roots, $parts, $clear, $job)
    $list = @()
    foreach ($r in $roots) {
        $e = @{ dir = $r.dir; name = $r.name; own = $r.own; parts = @{}; bytes = 0L; free = -1.0 }
        try { $e.free = (New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($r.dir))).AvailableFreeSpace / 1GB } catch { }
        foreach ($p in $parts) {
            $d = Join-Path $r.dir $p; $sum = 0L
            if ([IO.Directory]::Exists($d)) {
                if ($clear) {
                    # (File by file, so that one in use leaves the rest gone; then the folders.)
                    foreach ($f in (New-Object IO.DirectoryInfo $d).EnumerateFiles('*', 'AllDirectories')) {
                        try { $len = $f.Length; $f.Attributes = 'Normal'; $f.Delete(); $job.gone += $len } catch { $job.failed++; if (-not $job.first) { $job.first = "$($f.FullName): $($_.Exception.InnerException.Message)" } }
                    }
                    try { [IO.Directory]::Delete($d, $true) } catch { }
                } else {
                    try { foreach ($f in (New-Object IO.DirectoryInfo $d).EnumerateFiles('*', 'AllDirectories')) { $sum += $f.Length } } catch { }
                }
            }
            $e.parts[$p] = $sum; $e.bytes += $sum
        }
        $list += $e
    }
    $job.list = $list; $job.finished = $true
}
function Start-RuntimeCacheJob($roots, $clear) {
    if ($script:rtJob) { return }
    $job = [hashtable]::Synchronized(@{ finished = $false; list = @(); gone = 0L; failed = 0; first = '' })
    $ps = [powershell]::Create()
    [void]$ps.AddScript($script:rtWork).AddArgument(@($roots)).AddArgument($script:rtParts).AddArgument([bool]$clear).AddArgument($job)
    $script:rtJob = @{ ps = $ps; handle = $ps.BeginInvoke(); job = $job; clear = [bool]$clear; roots = @($roots) }
    $script:rtTimer.Start()
}
function Step-RuntimeCacheJob {
    $c = $script:rtJob
    if (-not $c) { $script:rtTimer.Stop(); return }
    if (-not $c.job.finished -and -not $c.handle.IsCompleted) { return }
    $script:rtTimer.Stop()
    try { $c.ps.EndInvoke($c.handle) | Out-Null } catch { }
    $c.ps.Dispose(); $script:rtJob = $null
    if ($c.clear) {
        foreach ($r in $c.roots) { Say (T 'rtDone' @($r.dir, ($c.job.gone / 1GB))) }
        if ($c.job.failed) { Say (T 'rtFailed' @($c.job.failed, $c.job.first)) }
        # (The chosen fork's own cache gone: its preparation is to be made again.)
        if (@($c.roots | Where-Object { $_.own }).Count) { $script:fork.translated = ''; $script:fork.warmed = 0; Save-Config }
        $script:rtCaches = $null
    } else { $script:rtCaches = @{ at = Get-Date; list = @($c.job.list) } }
    if ($script:tab -eq 'pc') { Show-Pc }
    Show-Ready
}
$script:rtTimer = New-Object Windows.Threading.DispatcherTimer
$script:rtTimer.Interval = [TimeSpan]::FromMilliseconds(400)
$script:rtTimer.Add_Tick({ Step-RuntimeCacheJob })
# The last measure, where it is fresh; else one begun (and $null until it is there).
function Get-RuntimeCaches {
    if ($script:rtCaches -and ((Get-Date) - $script:rtCaches.at) -lt $script:rtFresh) { return $script:rtCaches.list }
    if (-not $script:rtJob) { $roots = @(Get-RuntimeCacheRoots); if ($roots.Count) { Start-RuntimeCacheJob $roots $false } else { $script:rtCaches = @{ at = Get-Date; list = @() } } }
    if ($script:rtCaches) { $script:rtCaches.list } else { $null }
}
# When a cache counts as very full: 40 GB, or under 25 GB free on its drive (with 2 GB of it at least).
function Test-RuntimeCacheFull($e) { $e.bytes -ge 40GB -or ($e.free -ge 0 -and $e.free -lt 25 -and $e.bytes -ge 2GB) }

# ---- The PC check's rows ----
function Add-RuntimeCacheFacts($fact, $facts) {
    # (An empty list comes back from a function as nothing: whether the measure is there is asked of it.)
    $null = Get-RuntimeCaches
    if (-not $script:rtCaches) { & $fact (T 'pcRtCache') (T $(if ($script:rtJob -and $script:rtJob.clear) { 'rtCleaning' } else { 'rtMeasuring' })) '…' ''; return }
    # (Another fork's cache under half a gigabyte is left out: not worth a row.)
    foreach ($e in @(@($script:rtCaches.list) | Where-Object { $_.bytes -gt 0 -and ($_.own -or $_.bytes -ge 512MB) })) {
        $full = Test-RuntimeCacheFull $e
        $parts = @($script:rtParts | Where-Object { $e.parts[$_] -ge 50MB } | ForEach-Object { T 'rtPartSaid' @((T "rtPart_$_"), ($e.parts[$_] / 1GB)) }) -join ' · '
        $why = if ($e.free -ge 0 -and $e.free -lt 25 -and $e.bytes -ge 2GB) { T 'rtLowDisk' @($e.free) } elseif ($full) { T 'rtFull' } else { '' }
        $name = "$($e.name)$(if ($e.own) { T 'rtOwn' })"
        & $fact (T 'pcRtCache') (T 'rtSaid' @($name, ($e.bytes / 1GB))) $(if ($full) { '!' } else { '✓' }) ((@($e.dir, $parts, $why) | Where-Object { $_ }) -join "`n")
        if ($e.bytes -ge 1GB) {
            $b = New-Object Windows.Controls.Button; $b.Style = $window.FindResource('Quiet'); $b.Content = T 'rtClean'; $b.Tag = $e.dir
            $b.HorizontalAlignment = 'Left'; $b.Margin = New-Edge 150 -3 0 10; $b.IsEnabled = -not $script:rtJob
            $b.Add_Click({ param($from, $x) Clear-RuntimeCache "$($from.Tag)" }); [void]$facts.Children.Add($b)
        }
    }
}
# The button's click: asked, then cleared on the thread (not while a runtime runs or a step works).
function Clear-RuntimeCache($dir) {
    if ($script:rtJob) { return }
    if ((Test-Running) -or $ui.Stop.IsEnabled) { Say (T 'stillRunning'); return }
    $e = @(@($script:rtCaches.list) | Where-Object { $_.dir -eq $dir })[0]
    if (-not $e) { return }
    if (-not (Show-Ask (T 'rtAskTitle') (T 'rtAsk' @($e.dir, ($e.bytes / 1GB), "`n`n")) (T 'rtYes') (T 'askNo'))) { return }
    if (Test-Running) { Say (T 'stillRunning'); return }
    Start-RuntimeCacheJob @(@{ dir = $e.dir; name = $e.name; own = $e.own }) $true
    if ($script:tab -eq 'pc') { Show-Pc }
}

# ---- Under "Ready to play" ----
# NVIDIA's cache at 10 GB and more (read here: a few hundred files), and a runtime's cache that is
# very full by the last measure (none is begun from here).
function Get-CacheWarnings {
    $out = @()
    $nv = Join-Path $env:LOCALAPPDATA 'NVIDIA\DXCache'
    if (Test-Path -LiteralPath $nv) {
        $bytes = [double](@(Get-ChildItem -LiteralPath $nv -File -Recurse -Force -ErrorAction SilentlyContinue) | Measure-Object Length -Sum).Sum
        if ($bytes -ge 10GB) { $out += T 'rtWarnNv' @($bytes / 1GB) }
    }
    if ($script:rtCaches) { foreach ($e in @($script:rtCaches.list | Where-Object { Test-RuntimeCacheFull $_ })) { $out += T 'rtWarnRt' @($e.dir, ($e.bytes / 1GB)) } }
    $out
}
# (rtcache=look: the measure, waited for and said in the lines; rtcache=end, after tab=pc: the same,
# and the PC check's facts shown from their end, where the caches are.)
function Invoke-RuntimeCachePoke($value) {
    $null = Get-RuntimeCaches
    while ($script:rtJob -and -not $script:rtJob.job.finished) { Start-Sleep -Milliseconds 100 }
    Step-RuntimeCacheJob
    foreach ($e in @($script:rtCaches.list)) { Say "rtcache $($e.dir) own=$($e.own) $([math]::Round($e.bytes / 1GB, 2)) GB free=$([math]::Round($e.free)) shaders=$([math]::Round($e.parts.shaders / 1GB, 2)) pipelines=$([math]::Round($e.parts.pipelines / 1GB, 2)) images=$([math]::Round($e.parts.images / 1GB, 2)) dstorage=$([math]::Round($e.parts.dstorage / 1GB, 2))" }
    if ($value -like 'clear:*') {
        $e = @(@($script:rtCaches.list) | Where-Object { $_.dir -eq $value.Substring(6).TrimEnd('\') })[0]
        if (-not $e) { throw "-Poke: rtcache=clear: no such cache folder" }
        Start-RuntimeCacheJob @(@{ dir = $e.dir; name = $e.name; own = $e.own }) $true
        while (-not $script:rtJob.job.finished) { Start-Sleep -Milliseconds 100 }
        Step-RuntimeCacheJob; $null = Get-RuntimeCaches
        while ($script:rtJob -and -not $script:rtJob.job.finished) { Start-Sleep -Milliseconds 100 }
        Step-RuntimeCacheJob
        foreach ($x in @($script:rtCaches.list)) { Say "after rtcache $($x.dir) $([math]::Round($x.bytes / 1MB, 1)) MB" }
        return
    }
    if ($value -eq 'end') {
        if ($script:tab -eq 'pc') { Show-Pc }
        $sv = $ui.PcFacts; while ($sv -and -not ($sv -is [Windows.Controls.ScrollViewer])) { $sv = $sv.Parent }
        if ($sv) { $window.UpdateLayout(); $sv.ScrollToEnd(); $window.UpdateLayout() }
    }
}
