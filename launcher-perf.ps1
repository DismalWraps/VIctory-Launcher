# Performance values, shared anonymously: after a session the launcher may send what the PC is and
# how fast the game ran to the project's server, which shows them only summed up with others in a
# public overview. Read into launcher.ps1 after launcher-reports.ps1 (it uses that file's server
# and that file's way of working beside the window; it is not run by itself).
#
# The player's choice (launcher.json, perfShare): off unless ticked, under Settings beside LOGS.
# It is its own: neither log reports nor Social need be on. Asked once per installation
# (perfAsked), at the first start of a window where a server is named (Get-ReportServer, as the
# log reports' question decides it; without one the question waits for a later start), never
# where it is ticked already, and not while the launcher runs for something else (-Shot, -Poke,
# -Start and the like). Where the log reports' question is asked at the same start, this one
# comes after it, as a question of its own once that one is answered (both hang on the window's
# first rendering, the log reports' first). Closing it is "no", kept as such: not asked again.
# Before it was asked (an installation without a server), once, after the first session long
# enough to count, one line says that it can be turned on (perfHinted).
#
# With it on, a session sends one sample (POST <server>/v1/perf-samples, JSON) where it
#   - ended with frame rates kept (the history's hSession, not hSessionNone or a start that did
#     not happen), ran at least 5 minutes from its first frame rate, and not in Safe Mode (the
#     one chosen here, or the runtime's own: Read-SafeLine);
#   - and a server is named (Get-ReportServer: https only, http only for this PC itself).
# No answer, an error, no server: the sample is dropped, nothing waits and nothing is said.
# What is sent, and only that (Get-PerfSample): a random number of this installation (perfInstall,
# 32 hexadecimal digits from Windows' random numbers, made once and only for this, new with
# "Reset"), the launcher's and the package's version, the runtime's build as the history names
# it, Windows' version, the graphics card the runtime drew with (its own line "gpu ... MB of its
# own memory" where it said one, else the main card without virtual and built-in ones), its
# memory, the processor, its threads, the memory of the PC, the console, the output size and
# the size drawn, the upscaler and its mode, frame generation, ray tracing, the frame-rate cap,
# the session's length and its frame-rate figures (median, low 5 % and 1 %, the mean without
# the warm-up, frames over 100 ms) and the memory peaks. No name, no save, no path, no log,
# no number of a report, no time of day.
#
# The PC check (launcher-pc.ps1, Show-Pc) shows what others with the same card got: GET
# <server>/v1/perf-overview, kept an hour in perf-overview.json in the launcher's data folder;
# without a server or an answer nothing is shown.
#
# For whoever changes it (-Poke): perf=ask with -Shot renders the question to -ShotOut (without
# -Shot it asks now); perf=on, perf=off, perf=reset set the choice and the number;
# perf=sample prints the sample the newest session of the fork chosen would send (nothing is
# sent); perf=send sends it now (whatever the choice and the length); perf=overview fetches the
# overview now and prints what the PC check says of this card; perf=show (with -Shot) scrolls the
# row into view.

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            pfTitle = 'Leistungswerte anonym teilen'
            pfText = 'Nach jeder Sitzung ab 5 Minuten schickt der Launcher Grafikkarte, Prozessor, Arbeitsspeicher, die wichtigsten Einstellungen und die gemessenen Bilder pro Sekunde an den Server von Palmline. Kein Name, keine Spielstände, keine Logs, keine IP wird gespeichert. Die Werte erscheinen nur zusammengefasst mit anderen in der Leistungsübersicht auf der Website und werden nach 180 Tagen gelöscht.'
            pfWeb = 'Übersicht ansehen'
            pfReset = 'Zurücksetzen'; pfResetTip = 'Gibt dieser Installation eine neue Zufallsnummer: Was bisher geschickt wurde, lässt sich danach nicht mehr mit dem Neuen verbinden.'
            pfResetDone = 'Neue Zufallsnummer für die Leistungswerte.'
            pfAskTitle = 'Leistungswerte anonym teilen?'
            pfAskText = 'Hilf anderen, ihre Karte einzuschätzen: Nach einer Sitzung ab 5 Minuten (nicht im sicheren Modus) schickt der Launcher deine Grafikkarte und ihren Speicher, deinen Prozessor, die Größe deines Arbeitsspeichers, die Windows-Version, die Versionen von Launcher, Paket und Laufzeit, deine Einstellungen (Konsole, Auflösung, Upscaler, Frame Generation, Raytracing, Bildratengrenze), die Länge der Sitzung, deine fps und die höchste Speicherbelegung an unseren Server, dazu eine Zufallsnummer, die nur dafür gemacht wird. Ohne Namen, ohne Logs, ohne Spielstände; deine IP-Adresse wird nicht gespeichert. Auf der Webseite erscheinen nur zusammengefasste Werte, sobald mindestens zwei Spieler mit derselben Karte und denselben Einstellungen dabei sind.'
            pfAskWhere = 'Änderbar unter Einstellungen → Leistungswerte anonym teilen.'
            pfAskYes = 'Ja, Werte teilen'; pfAskNo = 'Nein, danke'
            pfHint = 'Du kannst Leistungswerte anonym teilen: Einstellungen → Leistungswerte anonym teilen.'
            pfSent = 'Leistungswerte dieser Sitzung anonym geteilt.'
            pfOthers = 'Andere Spieler'
            pfGroup = 'Spieler mit einer {0}: meist ~{1} fps ({2}–{3}) bei {4}, {5}, RT {6}{7} – {8}'
            pfPlayers1 = '1 Spieler'; pfPlayers = '{0} Spieler'
            pfRtOn = 'an'; pfRtOff = 'aus'; pfFg = ', mit Frame Generation ({0})'
            pfNone = 'Für deine Karte gibt es noch keine Werte.'
            pfUp_dlss = 'DLSS'; pfUp_fsr = 'FSR'; pfUp_xess = 'XeSS'; pfUp_game = 'Hochskalierer des Spiels'; pfUp_off = 'ohne Hochskalierer'
            'pfMode_quality' = 'Qualität'; 'pfMode_balanced' = 'Ausgewogen'; 'pfMode_performance' = 'Leistung'; 'pfMode_ultra-performance' = 'Ultra-Leistung'; 'pfMode_native' = 'nativ'; 'pfMode_custom' = 'eigene Stufe'
        }
        en = @{
            pfTitle = 'Share performance values anonymously'
            pfText = 'After every session of 5 minutes or more the launcher sends the graphics card, processor, memory, the main settings and the measured frames per second to Palmline''s server. No name, no saves, no logs and no IP address are stored. The values only appear summed up with others in the performance overview on the website and are deleted after 180 days.'
            pfWeb = 'View the overview'
            pfReset = 'Reset'; pfResetTip = 'Gives this installation a new random number: what was sent before can then no longer be linked to what is sent next.'
            pfResetDone = 'New random number for the performance values.'
            pfAskTitle = 'Share performance values anonymously?'
            pfAskText = 'Help others judge their card: after a session of 5 minutes or more (not in safe mode) the launcher sends your graphics card and its memory, your processor, how much memory your PC has, the Windows version, the versions of the launcher, the package and the runtime, your settings (console, resolution, upscaler, frame generation, ray tracing, frame-rate cap), the session''s length, your fps and the highest memory use to our server, with a random number made only for this. No name, no logs, no saves; your IP address is not stored. The website shows only summed-up values, and only once at least two players with the same card and the same settings have sent theirs.'
            pfAskWhere = 'You can change this under Settings → Share performance values anonymously.'
            pfAskYes = 'Yes, share values'; pfAskNo = 'No, thanks'
            pfHint = 'You can share performance values anonymously: Settings → Share performance values anonymously.'
            pfSent = 'This session''s performance values shared anonymously.'
            pfOthers = 'Other players'
            pfGroup = 'Players with a {0}: mostly ~{1} fps ({2}–{3}) at {4}, {5}, RT {6}{7} – {8}'
            pfPlayers1 = '1 player'; pfPlayers = '{0} players'
            pfRtOn = 'on'; pfRtOff = 'off'; pfFg = ', with frame generation ({0})'
            pfNone = 'There are no values for your card yet.'
            pfUp_dlss = 'DLSS'; pfUp_fsr = 'FSR'; pfUp_xess = 'XeSS'; pfUp_game = 'the game''s upscaler'; pfUp_off = 'no upscaler'
            'pfMode_quality' = 'Quality'; 'pfMode_balanced' = 'Balanced'; 'pfMode_performance' = 'Performance'; 'pfMode_ultra-performance' = 'Ultra Performance'; 'pfMode_native' = 'native'; 'pfMode_custom' = 'custom'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}

# ---- The choice and the number ----
if ($config.perfShare -isnot [bool]) { $config.perfShare = $false }
if ($config.perfHinted -isnot [bool]) { $config.perfHinted = $false }
if ($config.perfAsked -isnot [bool]) { $config.perfAsked = $false }
if ("$($config.perfInstall)" -notmatch '^[0-9a-f]{32}$') { $config.perfInstall = '' }
$script:perfOverviewFile = Join-Path $state 'perf-overview.json'
# What runs beside the window: one sample sent, the overview fetched.
$script:perfSend = $null; $script:perfFetch = $null; $script:perfFetchNext = 0.0
# (The session's lines are read for the card the runtime drew with: Step-Session, Read-PerfLine.)
$script:perfReads = $true

# 32 hexadecimal digits from Windows' random numbers: nothing of the PC or the player is in it.
function New-PerfInstall {
    $rng = New-Object Security.Cryptography.RNGCryptoServiceProvider
    try { $b = New-Object byte[] 16; $rng.GetBytes($b) } finally { $rng.Dispose() }
    -join @($b | ForEach-Object { $_.ToString('x2') })
}
function Set-PerfChoice([bool]$on) {
    $config.perfShare = $on
    if ($on -and "$($config.perfInstall)" -notmatch '^[0-9a-f]{32}$') { $config.perfInstall = New-PerfInstall }
    Save-Config; Show-PerfRow
}
function Reset-PerfInstall { $config.perfInstall = New-PerfInstall; Save-Config; Say (T 'pfResetDone') }
# The project's page of the overview (/performance/), only where the samples go to its server.
function Get-PerfWebPage {
    $u = Get-ReportServer
    if (-not $u -or -not $script:projectServer -or $u -ne (Get-ReportUrl "$script:projectServer")) { return '' }
    "$u/performance/"
}

# ---- The card the runtime drew with ----
# A line of the runtime's: "gpu   <name> (vendor 0x10de, device 0x2684), driver ..., 16376 MB of
# its own memory, ...". Kept with the session (`gpuRan`) where it says one.
function Read-PerfLine($x, $plain) {
    if ($x.gpuRan -or "$plain".IndexOf('of its own memory', [StringComparison]::Ordinal) -lt 0) { return }
    if ("$plain" -match '(?:^|[\s:])gpu\s{2,}(\S.*?)\s+\(vendor\s+0x([0-9A-Fa-f]{1,4})\b[^)]*\).*?\b(\d{1,7})\s+MB of its own memory') {
        $x.gpuRan = @{ name = $matches[1].Trim(); vendor = [Convert]::ToInt32($matches[2], 16); mb = [int]$matches[3] }
    }
}
# Whether a card is one that draws nothing of its own: a virtual display (remote desktops, streaming,
# a tablet as a screen, USB monitors) or Windows' own stand-in.
function Test-PerfVirtual([string]$name) {
    "$name" -match '(?i)virtual|parsec|remote|basic display|basic render|microsoft basic|\busb\b|mobile monitor|spacedesk|displaylink|\bidd\b|indirect display|hyper-v|vmware|virtualbox|citrix|splashtop|sunshine|moonlight|duet display|mirage|meta quest|oculus|luminon|teamviewer|anydesk|rdp'
}
function Get-PerfVendor($id, [string]$name) {
    switch ([int]$id) { 0x10de { return 'nvidia' } 0x1002 { return 'amd' } 0x1022 { return 'amd' } 0x8086 { return 'intel' } }
    if ($name -match '(?i)nvidia|geforce|rtx|gtx|quadro') { 'nvidia' } elseif ($name -match '(?i)\bamd\b|radeon') { 'amd' } elseif ($name -match '(?i)intel|\barc\b') { 'intel' } else { 'other' }
}
# The card a sample names: the runtime's own line, else (`$cards`: Direct3D's cards, the strongest
# first, VIctoryLauncher.GpuCard; `$pcCards`: the PC check's, with the memory their drivers say)
# the one chosen for the runtime, else the first that is neither virtual nor built into the
# processor (one that shares the PC's memory, Uma 'yes', only where no other is there).
# name, vendor, mb ($null where not known).
function Get-PerfCard($ran, $cards, $pcCards, [string]$chosen) {
    if ($ran -and "$($ran.name)") { return @{ name = "$($ran.name)"; vendor = (Get-PerfVendor $ran.vendor "$($ran.name)"); mb = $(if ([int]$ran.mb -gt 0) { [int]$ran.mb } else { $null }) } }
    $real = @(@($cards) | Where-Object { $_ -and "$($_.Name)".Trim() -and -not (Test-PerfVirtual "$($_.Name)") })
    $own = @($real | Where-Object { "$($_.Uma)" -ne 'yes' })
    if ($own.Count) { $real = $own }
    $pick = $null
    if ($chosen.Trim()) { $pick = @($real | Where-Object { "$($_.Name)".Trim() -eq $chosen.Trim() })[0] }
    if (-not $pick) { $pick = @($real)[0] }
    $pcReal = @(@($pcCards) | Where-Object { $_ -and "$($_.name)".Trim() -and -not (Test-PerfVirtual "$($_.name)") })
    if (-not $pick) {
        $c = @($pcReal | Sort-Object { -[double]$_.memory })[0]
        if (-not $c) { return @{ name = ''; vendor = 'other'; mb = $null } }
        return @{ name = "$($c.name)".Trim(); vendor = (Get-PerfVendor 0 "$($c.name)"); mb = $(if ([double]$c.memory -gt 0) { [int]([double]$c.memory / 1MB) } else { $null }) }
    }
    $name = "$($pick.Name)".Trim()
    # (The memory the driver says, where the PC check has the card; else Direct3D's.)
    $same = @($pcReal | Where-Object { "$($_.name)".Trim() -eq $name })[0]
    $mb = if ($same -and [double]$same.memory -gt 0) { [int]([double]$same.memory / 1MB) } elseif ([double]$pick.Memory -gt 0) { [int]([double]$pick.Memory / 1MB) } else { $null }
    @{ name = $name; vendor = (Get-PerfVendor $pick.Vendor $name); mb = $mb }
}

# ---- The sample ----
# A text as the server takes it: printable, one line, no longer than `$most`.
function Get-PerfText($text, $most) { $t = ("$text" -replace '[\x00-\x1F\x7F]', ' ' -replace '\s+', ' ').Trim(); if ($t.Length -gt $most) { $t = $t.Substring(0, $most).Trim() }; $t }
# A number of an entry's values ($null where there is none).
function Get-PerfNumber($values, $i) {
    $v = @($values)
    if ($v.Count -le $i -or "$($v[$i])".Trim() -eq '') { return $null }
    $n = 0.0
    if ([double]::TryParse("$($v[$i])", [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$n) -and -not [double]::IsNaN($n) -and -not [double]::IsInfinity($n) -and $n -ge 0) { return $n }
    $null
}
# The scale of an upscaler's mode, and the mode of a scale.
$script:perfModeScale = @{ dlaa = 1.0; ultraquality = 0.77; quality = 2.0 / 3; balanced = 0.58; performance = 0.5; ultraperformance = 1.0 / 3 }
$script:perfModeName = @{ dlaa = 'native'; ultraquality = 'custom'; quality = 'quality'; balanced = 'balanced'; performance = 'performance'; ultraperformance = 'ultra-performance' }
function Get-PerfModeOf([double]$scale) {
    foreach ($m in @(@(1.0, 'native'), @((2.0 / 3), 'quality'), @(0.58, 'balanced'), @(0.5, 'performance'), @((1.0 / 3), 'ultra-performance'))) { if ([math]::Abs($scale - $m[0]) -lt 0.02) { return $m[1] } }
    'custom'
}
# The sample of a session as it is sent. `$values`: its hSession entry's values (launcher.ps1,
# Complete-Session: 0 fork, 1 seconds, 8 median, 9 low 5 %, 15 low 1 %, 17 memory peak MB,
# 18 graphics memory peak MB, 20 mean without the warm-up, 22 frames over 100 ms, 26 build);
# `$set`: its settings; `$plan`: Get-Plan with those settings (Get-PerfPlan); `$hw`: card (name,
# vendor, mb), cpu, threads, ramGb, osBuild, os; `$about`: launcher, package. $null where the
# session is not one to send (too short, no figures, Safe Mode, an upscaler the server does not
# know). Nothing of the player is in it: not the save (value 4), not the title, not a time.
function Get-PerfSample($values, $set, $plan, $hw, $about, [string]$install) {
    $v = @($values)
    $s = ConvertTo-Table $set
    $secs = Get-PerfNumber $v 1; $median = Get-PerfNumber $v 8; $low = Get-PerfNumber $v 9
    if ($null -eq $secs -or $secs -lt 300 -or $null -eq $median -or $null -eq $low) { return $null }
    $safe = [bool]$s.safe -or "$($s.safeBy)" -eq 'runtime'
    if ($safe) { return $null }
    if ($install -notmatch '^[0-9a-f]{32}$') { return $null }
    $output = "$($plan.output)"; $drawn = "$($plan.drawn)"
    $upscaler = ''; $mode = $null
    if ("$($plan.host)") {
        $upscaler = @{ dlss = 'dlss'; fsr = 'fsr'; xess = 'xess' }["$($plan.host)"]
        if (-not $upscaler) { return $null }
        $m = "$($plan.dlss)"
        if ($m -and $script:perfModeName[$m]) {
            $mode = $script:perfModeName[$m]
            if ($output -match '^(\d+)x(\d+)$') { $f = $script:perfModeScale[$m]; $drawn = '{0}x{1}' -f [int][math]::Round([int]$matches[1] * $f), [int][math]::Round([int]$matches[2] * $f) }
        }
    } elseif ("$($plan.dlss)" -and -not $plan.kin) {
        $upscaler = 'dlss'; $m = "$($plan.dlss)"; if ($script:perfModeName[$m]) { $mode = $script:perfModeName[$m] }
    } elseif ($drawn -eq $output) { $upscaler = 'off' }
    else {
        $upscaler = if ([int]$plan.upscaler -eq 7) { 'fsr' } else { 'game' }
        if ($output -match '^([1-9]\d*)x\d+$' -and $drawn -match '^(\d+)x\d+$') { $mode = Get-PerfModeOf ([int]($drawn -split 'x')[0] / [double][int]($output -split 'x')[0]) }
    }
    $fg = if ("$($plan.frameGen)" -match '^[234]$' -and -not $s.fgOff) { "$($plan.frameGen)x" } else { 'off' }
    $cap = 0
    $ms = 0.0
    if ("$($s.frameInterval)" -and [double]::TryParse("$($s.frameInterval)", [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$ms) -and $ms -gt 0) { $cap = [int][math]::Round(1000 / $ms) }
    $build = Get-PerfText ((@("$($v[0])", $(if ($v.Count -gt 26) { "$($v[26])" })) | Where-Object { "$_".Trim() } | ForEach-Object { @("$_" -split '\s+' | Where-Object { $_ -notmatch '[\\/]' }) -join ' ' }) -join ' · ') 80
    $r1 = { param($n) if ($null -eq $n) { $null } else { [math]::Round([double]$n, 1) } }
    $i0 = { param($n) if ($null -eq $n) { $null } else { [int][math]::Round([double]$n) } }
    $over = Get-PerfNumber $v 22
    $sample = [ordered]@{
        v = 1; install = $install
        launcher = (Get-PerfText $about.launcher 32)
        package = $(if ("$($about.package)".Trim()) { Get-PerfText $about.package 32 } else { $null })
        build = $build
        os = $(if ("$($hw.os)") { "$($hw.os)" } else { 'windows' }); os_build = (Get-PerfText $hw.osBuild 32)
        gpu = (Get-PerfText $hw.card.name 120); gpu_vendor = $(if ("$($hw.card.vendor)" -in 'nvidia', 'amd', 'intel') { "$($hw.card.vendor)" } else { 'other' })
        vram_mb = $(if ($hw.card.mb) { [int]$hw.card.mb } else { $null })
        cpu = (Get-PerfText $hw.cpu 120); cpu_threads = [int]$hw.threads; ram_gb = [int]$hw.ramGb
        console = $(if ($plan.seriesS) { 'series-s' } else { 'series-x' })
        output = $output; drawn = $drawn
        upscaler = $upscaler; upscaler_mode = $mode
        frame_gen = $fg; rt = [bool]$plan.rayTracing; safe_mode = $safe; fps_cap = $cap
        session_secs = [int][math]::Floor($secs)
        fps_median = (& $r1 $median); fps_low5 = (& $r1 $low)
        fps_low1 = (& $r1 (Get-PerfNumber $v 15)); fps_steady = (& $r1 (Get-PerfNumber $v 20))
        frames_over_100ms = $(if ($null -eq $over) { 0 } else { [int]$over })
        ram_peak_mb = (& $i0 (Get-PerfNumber $v 17)); vram_peak_mb = (& $i0 (Get-PerfNumber $v 18))
    }
    $sample
}
# Get-Plan with a session's settings (as Get-SummaryOf takes them): what ran, by the fork chosen.
function Get-PerfPlan($set) {
    $now = @{}
    $s = ConvertTo-Table $set
    foreach ($k in @($s.Keys)) { if ($k -notin 'switches', 'safeBy', 'safeWhy', 'fgOff', 'shader32') { $now[$k] = $config[$k]; $config[$k] = $s[$k] } }
    try { $plan = Get-Plan } finally { foreach ($k in $now.Keys) { $config[$k] = $now[$k] } }
    $plan.kin = [bool]$script:kin
    $plan
}
# What the PC is: the card (Get-PerfCard), the processor and the memory as the PC check found
# them ('' and 0 where it has not run: asked of Windows beside the window, Send-PerfSample).
function Get-PerfHardware($x) {
    $pc = if ($script:pc) { $script:pc } elseif ($config.pcFacts) { ConvertTo-Table $config.pcFacts } else { $null }
    $pcCards = if ($pc) { @($pc.cards | ForEach-Object { ConvertTo-Table $_ }) } else { @() }
    $v = [Environment]::OSVersion.Version
    @{ card = (Get-PerfCard $(if ($x) { $x.gpuRan }) $script:gpuCards $pcCards "$($config.adapter)")
        cpu = $(if ($pc) { "$($pc.cpu)" } else { '' }); threads = $(if ($pc) { [int]$pc.threads } else { 0 })
        ramGb = $(if ($pc -and [double]$pc.ram -gt 0) { [int][math]::Round([double]$pc.ram / 1GB) } else { 0 })
        os = 'windows'; osBuild = '{0}.{1}.{2}' -f $v.Major, $v.Minor, $v.Build }
}
function Get-PerfAbout { @{ launcher = "$launcherVersion"; package = $(if ($script:package -and "$($script:package.version)") { "$($script:package.version)" } else { '' }) } }

# ---- Beside the window ----
# One call: `$sample` (an ordered table) sent as JSON where given, its processor and memory asked
# of Windows first where they are missing. What came back: status (0: no answer), body, error.
$script:perfNetWork = {
    param($method, $url, $sample)
    $out = @{ status = 0; body = ''; error = '' }
    try {
        $body = $null
        if ($sample) {
            if (-not "$($sample.cpu)") { try { $c = @(Get-CimInstance Win32_Processor -ErrorAction Stop); $sample.cpu = ("$($c[0].Name)".Trim() -replace '\s+', ' '); $sample.cpu_threads = [int](($c | Measure-Object NumberOfLogicalProcessors -Sum).Sum) } catch { } }
            if (-not [int]$sample.ram_gb) { try { $sample.ram_gb = [int][math]::Round([double](Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).TotalPhysicalMemory / 1GB) } catch { } }
            $body = [Text.Encoding]::UTF8.GetBytes((ConvertTo-Json $sample -Compress -Depth 3))
        }
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $req = [Net.HttpWebRequest]::Create($url)
        $req.Method = $method; $req.UserAgent = 'VIctory-Launcher'; $req.Timeout = 30000; $req.ReadWriteTimeout = 30000
        $req.Accept = 'application/json'; $req.KeepAlive = $false; $req.AllowAutoRedirect = $false
        if ($req.Proxy) { $req.Proxy.Credentials = [Net.CredentialCache]::DefaultCredentials }
        if ($body) {
            $req.ContentType = 'application/json'; $req.ContentLength = $body.Length
            $s = $req.GetRequestStream(); try { $s.Write($body, 0, $body.Length) } finally { $s.Close() }
        }
        $resp = $null
        try { $resp = $req.GetResponse() } catch [Net.WebException] { $resp = $_.Exception.Response; if (-not $resp) { throw } }
        try {
            $out.status = [int]$resp.StatusCode
            $sr = New-Object IO.StreamReader $resp.GetResponseStream(); try { $out.body = $sr.ReadToEnd() } finally { $sr.Close() }
        } finally { $resp.Close() }
    } catch { $why = $_.Exception; while ($why.InnerException) { $why = $why.InnerException }; $out.error = "$($why.Message)".Trim() }
    $out
}
$script:perfTimer = New-Object Windows.Threading.DispatcherTimer
$script:perfTimer.Interval = [TimeSpan]::FromMilliseconds(500)
$script:perfTimer.Add_Tick({ try { Step-Perf } catch { } })
function Start-PerfWork([object[]]$arguments, [switch]$Now) {
    $w = Start-ReportWork $script:perfNetWork $arguments -Now:$Now
    if (-not $Now) { $script:perfTimer.Start() }
    $w
}
function Step-Perf {
    if ($script:perfSend) { $d = Get-ReportWorkResult $script:perfSend; if ($d) { $script:perfSend = $null; Complete-PerfSend $d.result } }
    if ($script:perfFetch) { $d = Get-ReportWorkResult $script:perfFetch; if ($d) { $script:perfFetch = $null; Complete-PerfFetch $d.result } }
    if (-not $script:perfSend -and -not $script:perfFetch) { $script:perfTimer.Stop() }
}

# ---- After a session ----
# (launcher.ps1, Complete-Session, after the session's entry: its values and settings.) Sent where
# the player ticked it and the session is one to send; else, once, the line that it can be.
function Send-PerfSample($x, $values, $set, [switch]$Now) {
    if (-not $keep -and -not $Now) { return }
    $long = (Get-PerfNumber $values 1) -ge 300
    if (-not $config.perfShare) {
        if ($long -and -not $config.perfHinted -and -not $config.perfAsked) { $config.perfHinted = $true; Save-Config; Say (T 'pfHint') }
        return
    }
    if ($script:perfSend) { return }
    if ("$($config.perfInstall)" -notmatch '^[0-9a-f]{32}$') { $config.perfInstall = New-PerfInstall; Save-Config }
    $sample = Get-PerfSample $values $set (Get-PerfPlan $set) (Get-PerfHardware $x) (Get-PerfAbout) "$($config.perfInstall)"
    if (-not $sample) { return }
    $url = Get-ReportServer
    if (-not $url) { return }
    $script:perfSend = Start-PerfWork @('POST', "$url/v1/perf-samples", $sample) -Now:$Now
    if ($Now) { $d = Get-ReportWorkResult $script:perfSend; $script:perfSend = $null; Complete-PerfSend $d.result }
}
function Complete-PerfSend($res) {
    $r = ConvertTo-Table $res
    if ([int]$r.status -ge 200 -and [int]$r.status -lt 300) { Say (T 'pfSent') }
    $script:perfLast = $r
}

# ---- The overview, in the PC check ----
# A card's name as the overview compares it: without ™ ® (TM) (R), one blank between words.
function Get-PerfCardKey([string]$name) { ("$name" -replace '(?i)\((?:tm|r)\)|[™®]', ' ' -replace '\s+', ' ').Trim().ToLowerInvariant() }
# A card's name as a player says it: without the maker's words before the model.
function Get-PerfCardShort([string]$name) {
    $n = ("$name" -replace '(?i)\((?:tm|r)\)|[™®]', ' ' -replace '\s+', ' ').Trim()
    $n = $n -replace '^(?i)(?:NVIDIA\s+)?(?:GeForce\s+)?', '' -replace '^(?i)AMD\s+(?=Radeon)', '' -replace '^(?i)Intel\s+(?=Arc)', ''
    if ($n) { $n } else { "$name" }
}
function Get-PerfSize([string]$size) {
    if ($size -notmatch '^(\d+)x(\d+)$') { return $size }
    $h = [int]$matches[2]
    if ($h -eq 2160) { '4K' } else { "${h}p" }
}
# The overview's groups of a card (`$card`: its name): the 1 to 3 with the most players.
function Get-PerfGroups($overview, [string]$card) {
    $key = Get-PerfCardKey $card
    if (-not $overview -or -not $key) { return @() }
    @(@($overview.groups) | Where-Object { $_ -and (Get-PerfCardKey "$($_.gpu)") -eq $key } | Sort-Object @{ Expression = { [int]$_.installs }; Descending = $true }, @{ Expression = { [int]$_.sessions }; Descending = $true } | Select-Object -First 3)
}
# One group, as the PC check says it.
function Get-PerfGroupText($g, [string]$card) {
    $n = { param($v) [int][math]::Round([double]$v) }
    $up = T "pfUp_$($g.upscaler)"; if (-not $up -or $up -eq "pfUp_$($g.upscaler)") { $up = "$($g.upscaler)" }
    if ("$($g.upscaler_mode)" -and "$($g.upscaler)" -ne 'off') { $m = T "pfMode_$($g.upscaler_mode)"; if ($m -and $m -ne "pfMode_$($g.upscaler_mode)") { $up += " $m" } }
    $fg = if ("$($g.frame_gen)" -and "$($g.frame_gen)" -ne 'off') { T 'pfFg' @("$($g.frame_gen)") } else { '' }
    $players = if ([int]$g.installs -eq 1) { T 'pfPlayers1' } else { T 'pfPlayers' @([int]$g.installs) }
    T 'pfGroup' @((Get-PerfCardShort $card), (& $n $g.fps_median), (& $n $g.fps_p25), (& $n $g.fps_p75), (Get-PerfSize "$($g.output)"), $up, $(if ($g.rt) { T 'pfRtOn' } else { T 'pfRtOff' }), $fg, $players)
}
# The overview kept here: the last answer and when it came ($null where none or unreadable).
function Read-PerfOverview {
    if (-not (Test-Path -LiteralPath $script:perfOverviewFile -PathType Leaf)) { return $null }
    try { Get-Content -LiteralPath $script:perfOverviewFile -Raw -Encoding UTF8 | ConvertFrom-Json } catch { $null }
}
function Start-PerfFetch([switch]$Now) {
    if ($script:perfFetch -or (-not $Now -and $script:clock.Elapsed.TotalSeconds -lt $script:perfFetchNext)) { return }
    $url = Get-ReportServer
    if (-not $url) { return }
    $script:perfFetchNext = $script:clock.Elapsed.TotalSeconds + 600
    $script:perfFetch = Start-PerfWork @('GET', "$url/v1/perf-overview", $null) -Now:$Now
    if ($Now) { $d = Get-ReportWorkResult $script:perfFetch; $script:perfFetch = $null; Complete-PerfFetch $d.result }
}
function Complete-PerfFetch($res) {
    $r = ConvertTo-Table $res
    if ([int]$r.status -ne 200) { return }
    $o = $null; try { $o = ConvertFrom-Json "$($r.body)" } catch { }
    if (-not $o -or $null -eq $o.groups) { return }
    if ($keep) {
        try {
            if (-not (Test-Path -LiteralPath $state)) { New-Item -ItemType Directory -Force $state | Out-Null }
            Write-Whole $script:perfOverviewFile ((ConvertTo-Json @{ fetched = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ', $inv); overview = $o } -Depth 6 -Compress) + "`r`n")
        } catch { }
    }
    $script:perfOverview = $o
    if ($script:tab -eq 'pc' -and (Get-Command Show-Pc -ErrorAction SilentlyContinue)) { Show-Pc }
}
# The overview as it is now: kept an hour; an older one is fetched again (beside the window), and
# shown until the new one is there.
function Get-PerfOverview {
    if (-not $script:perfOverview) {
        $kept = Read-PerfOverview
        if ($kept -and $kept.overview) {
            $script:perfOverview = $kept.overview
            try { $script:perfOverviewAt = [datetime]::Parse("$($kept.fetched)", $inv, [Globalization.DateTimeStyles]::RoundtripKind) } catch { $script:perfOverviewAt = [datetime]::MinValue }
        }
    }
    $fresh = $script:perfOverview -and $script:perfOverviewAt -and ((Get-Date).ToUniversalTime() - $script:perfOverviewAt.ToUniversalTime()).TotalHours -lt 1
    if (-not $fresh -and -not $Shot) { Start-PerfFetch }
    $script:perfOverview
}
# (launcher-pc.ps1, Show-Pc, after the card.) What others with this card got: nothing without a
# server or an answer; a line where there are no values for it yet.
function Add-PerfFacts($fact, $pc) {
    if (-not (Get-ReportServer)) { return }
    $o = Get-PerfOverview
    if (-not $o) { return }
    $card = (Get-PerfHardware $null).card.name
    if (-not $card) { return }
    $groups = @(Get-PerfGroups $o $card)
    $lines = @($groups | ForEach-Object { Get-PerfGroupText $_ $card })
    if ($lines.Count) { & $fact (T 'pfOthers') $lines[0] '·' (@($lines | Select-Object -Skip 1) -join "`n") }
    else { & $fact (T 'pfOthers') (T 'pfNone') '·' '' }
    $web = Get-PerfWebPage
    if ($web) {
        $go = New-Object Windows.Controls.Button
        $go.Style = $window.FindResource('Quiet'); $go.Content = T 'pfWeb'; $go.FontSize = 11.5; $go.HorizontalAlignment = 'Left'; $go.Margin = New-Edge 150 -3 0 10
        $go.Tag = $web; $go.ToolTip = $web
        $go.Add_Click({ param($from, $e) try { Start-Process -FilePath "$($from.Tag)" } catch { } })
        [void]$ui.PcFacts.Children.Add($go)
    }
}

# ---- The row under Settings (launcher.ps1: RowPerf) ----
$ui.RowPerf = $window.FindName('RowPerf')
function Show-PerfRow {
    $p = $ui.RowPerf
    if (-not $p) { return }
    $p.Children.Clear(); $p.Visibility = 'Visible'
    $box = New-Object Windows.Controls.CheckBox
    $box.Style = $window.FindResource('Switch'); $box.Content = T 'pfTitle'; $box.Tag = T 'pfText'; $box.IsChecked = [bool]$config.perfShare; $box.Margin = New-Edge 0 12 0 0
    $box.Add_Click({ param($from, $e) Set-PerfChoice ([bool]$from.IsChecked) })
    [void]$p.Children.Add($box)
    $row = New-Object Windows.Controls.WrapPanel; $row.Margin = New-Edge 0 4 0 0
    $web = Get-PerfWebPage
    if ($web) {
        $go = New-Object Windows.Controls.Button
        $go.Style = $window.FindResource('Quiet'); $go.Content = T 'pfWeb'; $go.FontSize = 11.5; $go.Margin = New-Edge 0 0 12 0
        $go.Tag = $web; $go.ToolTip = $web
        $go.Add_Click({ param($from, $e) try { Start-Process -FilePath "$($from.Tag)" } catch { } })
        [void]$row.Children.Add($go)
    }
    $again = New-Object Windows.Controls.Button
    $again.Style = $window.FindResource('Quiet'); $again.Content = T 'pfReset'; $again.ToolTip = T 'pfResetTip'; $again.FontSize = 11.5
    $again.Add_Click({ Reset-PerfInstall })
    [void]$row.Children.Add($again)
    [void]$p.Children.Add($row)
}
function Set-PerfTexts { Show-PerfRow }
# The question, once: closing it is "no" (kept as asked before it is shown); yes ticks the row.
function Show-PerfAsk([string]$shot = '') {
    if (-not $shot) { $config.perfAsked = $true; Save-Config }
    $yes = Show-Ask (T 'pfAskTitle') ((T 'pfAskText') + "`n`n" + (T 'pfAskWhere')) (T 'pfAskYes') (T 'pfAskNo') $shot
    if ($shot) { return }
    if ($yes -eq $true) { Set-PerfChoice $true } else { Show-PerfRow }
}

# -Poke perf=... (see the head of this file).
function Get-PerfNewest {
    $fork = if ($script:fork -and "$($script:fork.name)") { "$($script:fork.name)" } else { 'victory' }
    for ($k = $script:history.Count - 1; $k -ge 0; $k--) { $h = $script:history[$k]; if ($h.key -eq 'hSession' -and "$(@($h.values)[0])" -eq $fork) { return $h } }
    $null
}
function Invoke-PerfPoke($value) {
    switch ("$value") {
        'ask' { if ($Shot -and $ShotOut) { Show-PerfAsk $ShotOut; exit 0 } else { Show-PerfAsk; "perf: asked, $(if ($config.perfShare) { 'on' } else { 'off' })" } }
        'on' { Set-PerfChoice $true; "perf: on, install $($config.perfInstall)" }
        'off' { Set-PerfChoice $false; 'perf: off' }
        'reset' { Reset-PerfInstall; "perf: install $($config.perfInstall)" }
        'sample' {
            $h = Get-PerfNewest
            if (-not $h) { 'perf: no session of this fork'; return }
            $install = if ("$($config.perfInstall)" -match '^[0-9a-f]{32}$') { "$($config.perfInstall)" } else { '0' * 32 }
            $s = Get-PerfSample $h.values $h.set (Get-PerfPlan $h.set) (Get-PerfHardware $null) (Get-PerfAbout) $install
            if ($s) { ConvertTo-Json $s -Compress -Depth 3 } else { 'perf: this session is not one to send (shorter than 5 minutes, no figures, or Safe Mode)' }
        }
        'send' {
            $h = Get-PerfNewest
            if (-not $h) { 'perf: no session of this fork'; return }
            $was = $config.perfShare; $config.perfShare = $true
            try { Send-PerfSample $null $h.values $h.set -Now } finally { $config.perfShare = $was }
            if ($script:perfLast) { "perf: sent, HTTP $($script:perfLast.status) $($script:perfLast.error)" } else { 'perf: nothing sent (no server, or not a session to send)' }
        }
        'overview' {
            Start-PerfFetch -Now
            $card = (Get-PerfHardware $null).card.name
            "card: $card"
            if (-not $script:perfOverview) { 'perf: no overview'; return }
            $g = @(Get-PerfGroups $script:perfOverview $card)
            if ($g.Count) { foreach ($one in $g) { Get-PerfGroupText $one $card } } else { T 'pfNone' }
        }
        'show' {
            Set-Tab 'play'; Set-PlayTab 'settings'
            $size = New-Object Windows.Size $ui.Root.Width, $ui.Root.Height
            $ui.Root.Measure($size); $ui.Root.Arrange((New-Object Windows.Rect $size)); $ui.Root.UpdateLayout()
            $window.FindName('PlaySettings').ScrollToEnd(); $ui.Root.UpdateLayout()
        }
        default { throw '-Poke: perf is ask, on, off, reset, sample, send, overview or show' }
    }
}

Show-PerfRow
if (-not ($Shot -or $PrintStart -or $PrintBuild -or $SelfUpdate)) {
    $window.Add_Closing({ $script:perfTimer.Stop(); foreach ($w in @($script:perfSend, $script:perfFetch)) { if ($w -and $w.shell) { try { $w.shell.Stop(); $w.shell.Dispose() } catch { } } } })
    # (Asked once, when the window is there: after the log reports' question where that one is
    # asked too, as their handler was added first and its question waits for its answer; only
    # where a server is named, as for that question.)
    if (-not $config.perfShare -and -not $config.perfAsked -and -not ($Poke -or $Prepare -or $Verify -or $MakeList -or $Install -or $Run -or $Start)) {
        $window.Add_ContentRendered({ if ($script:perfAskDone) { return }; $script:perfAskDone = $true; if (-not $config.perfShare -and -not $config.perfAsked -and (Get-ReportServer)) { Show-PerfAsk } })
    }
}
