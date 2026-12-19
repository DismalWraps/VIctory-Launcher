# The start settings shared with Palmline's in-game menu (F1): palmline-start.ini. Read into
# launcher.ps1 (it uses that file's settings, texts, lines and window; it is not run by itself).
# Either launcher writes and reads it whenever its runtime is a Palmline.
#
# The file lies beside launcher.json (in the launcher's own folder, or beside the file given by
# -ConfigFile) and is handed to palmline.exe by PALMLINE_START_SETTINGS, shown in the start line as
# the folders are. Before every start the launcher writes it whole (Write-StartFile):
#   [palmline-start]  format = palmline-start, version = 1, written_by = launcher, written_at (UTC)
#   [switches]        exactly the switches this start gives palmline.exe, by their names and as
#                     their values are written ($script:startKeys; a key that is not there is one
#                     the launcher sets nothing for, and the runtime's own default holds)
#   [choices]         the graphics cards to choose from (PALMLINE_D3D12_ADAPTER = a | b)
# It is written beside itself and put in its place in one step (Write-Whole, UTF-8 without a mark).
# Keys and sections the launcher does not know are kept as they were; [changed] is dropped.
# The runtime writes the file when a value is changed in its F1 menu: written_by = palmline, and
# under [changed] each key it changed (= 1). After the game has ended, and when the window opens,
# such a file is read (Read-StartFile): each key of [changed] is taken into the launcher's settings
# (Use-StartChanges), launcher.json is saved, the window shows the values, and one line says what
# was changed in the game. A value that cannot be taken is left as it was, and said. A file once
# taken over is not taken over again: its checksum is kept as startTaken in launcher.json.
#
# Two keys are the launcher's alone, not variables of the runtime: PALMLINE_CONSOLE (the start
# passes it as --console series-x or series-s) and PALMLINE_SKIP_PROLOGUE (the launcher puts the
# save after the prologue in before the start). PALMLINE_DLSS_PATH and PALMLINE_XESS_PATH are
# written where the launcher sets them, and never taken back. PALMLINE_HELPER_PRIORITY and
# PALMLINE_TITLE_PRIORITIES are one choice of the launcher's (threadPriority): written as the start
# passes them (both 1 on an Intel card with "Automatic"), taken back as on, off, or automatic where
# the key is gone. PALMLINE_SHADER_OPT is the launcher's "Native 16-bit shaders" (native16): written as
# the start passes it (1151 on, 127 off), taken back as on where its value has bit 1024 and where the
# key is gone (the runtime's own default is on).

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            startChanged = 'Im Spiel geändert: {0}.'; startIgnored = 'Aus dem Spiel nicht übernommen: {0} = „{1}“ (kein Wert, den der Launcher kennt).'
            startFailed = 'Die Starteinstellungen für das Spielmenü ließen sich nicht schreiben ({0}): {1}'; startVersion = 'palmline-start.ini hat die Version {0}, der Launcher kennt 1: nichts übernommen.'
            startUnread = 'palmline-start.ini ließ sich nicht lesen ({0}): {1}'
            startOn = 'an'; startOff = 'aus'; startDefault = 'wie die Laufzeit'; startAuto = 'automatisch'
            startName_PALMLINE_RESOLUTION = 'Auflösung'; startName_PALMLINE_WINDOW_MAX = 'Fenstergröße'; startName_PALMLINE_RENDER_SCALE = 'interne Zeichengröße'
            startName_PALMLINE_TITLE_UPSCALER = 'Hochskalierer des Spiels'; startName_PALMLINE_FRAME_RATE = 'Bildrate'; startName_PALMLINE_PERF_OVERLAY = 'Leistungsanzeige'
            startName_PALMLINE_SKIP_INTRO = 'Intro überspringen'; startName_PALMLINE_SKIP_PROLOGUE = 'Prolog überspringen'; startName_PALMLINE_CONSOLE = 'Konsole'
            startName_PALMLINE_BVH_BUILDER = 'Raytracing'; startName_PALMLINE_AMBIENT = 'Ersatzlicht'; startName_PALMLINE_AMBIENT_AIR = 'Dunst in Räumen'
            startName_PALMLINE_D3D12_ADAPTER = 'Grafikkarte'; startName_PALMLINE_SAFE = 'sicherer Modus'; startName_PALMLINE_UPSCALER = 'Hochskalierer'
            startName_PALMLINE_UPSCALER_SCALE = 'Stufe des Hochskalierers'; startName_PALMLINE_FRAME_GENERATION = 'Frame Generation'; startName_PALMLINE_FRAME_GENERATOR = 'Erzeuger der Zwischenbilder'
            startName_PALMLINE_REFLEX = 'NVIDIA Reflex'; startName_PALMLINE_DLSS_PRESET = 'DLSS-Modell'
            startName_PALMLINE_HELPER_PRIORITY = 'Thread-Prioritäten'; startName_PALMLINE_TITLE_PRIORITIES = 'Thread-Prioritäten'
            startName_PALMLINE_NO_NUDITY = 'Keine Nacktheit'; startName_PALMLINE_SHADER_OPT = 'Native 16-Bit-Shader'
        }
        en = @{
            startChanged = 'Changed in the game: {0}.'; startIgnored = 'Not taken over from the game: {0} = "{1}" (not a value the launcher knows).'
            startFailed = 'The start settings for the game''s menu could not be written ({0}): {1}'; startVersion = 'palmline-start.ini has version {0}, the launcher knows 1: nothing taken over.'
            startUnread = 'palmline-start.ini could not be read ({0}): {1}'
            startOn = 'on'; startOff = 'off'; startDefault = 'as the runtime does'; startAuto = 'automatic'
            startName_PALMLINE_RESOLUTION = 'resolution'; startName_PALMLINE_WINDOW_MAX = 'window size'; startName_PALMLINE_RENDER_SCALE = 'internal drawing size'
            startName_PALMLINE_TITLE_UPSCALER = 'the game''s upscaler'; startName_PALMLINE_FRAME_RATE = 'frame rate'; startName_PALMLINE_PERF_OVERLAY = 'performance overlay'
            startName_PALMLINE_SKIP_INTRO = 'skip intro'; startName_PALMLINE_SKIP_PROLOGUE = 'skip prologue'; startName_PALMLINE_CONSOLE = 'console'
            startName_PALMLINE_BVH_BUILDER = 'ray tracing'; startName_PALMLINE_AMBIENT = 'substitute light'; startName_PALMLINE_AMBIENT_AIR = 'haze in rooms'
            startName_PALMLINE_D3D12_ADAPTER = 'graphics card'; startName_PALMLINE_SAFE = 'safe mode'; startName_PALMLINE_UPSCALER = 'upscaler'
            startName_PALMLINE_UPSCALER_SCALE = 'upscaler mode'; startName_PALMLINE_FRAME_GENERATION = 'frame generation'; startName_PALMLINE_FRAME_GENERATOR = 'frame generator'
            startName_PALMLINE_REFLEX = 'NVIDIA Reflex'; startName_PALMLINE_DLSS_PRESET = 'DLSS model'
            startName_PALMLINE_HELPER_PRIORITY = 'thread priorities'; startName_PALMLINE_TITLE_PRIORITIES = 'thread priorities'
            startName_PALMLINE_NO_NUDITY = 'no nudity'; startName_PALMLINE_SHADER_OPT = 'native 16-bit shaders'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}

# The keys of [switches] the launcher sets (and takes back), in the order they are written.
$script:startKeys = @('PALMLINE_CONSOLE', 'PALMLINE_RESOLUTION', 'PALMLINE_WINDOW_MAX', 'PALMLINE_RENDER_SCALE', 'PALMLINE_TITLE_UPSCALER', 'PALMLINE_FRAME_RATE',
    'PALMLINE_PERF_OVERLAY', 'PALMLINE_SKIP_INTRO', 'PALMLINE_SKIP_PROLOGUE', 'PALMLINE_BVH_BUILDER', 'PALMLINE_AMBIENT', 'PALMLINE_AMBIENT_AIR',
    'PALMLINE_D3D12_ADAPTER', 'PALMLINE_SAFE', 'PALMLINE_UPSCALER', 'PALMLINE_UPSCALER_SCALE', 'PALMLINE_FRAME_GENERATION', 'PALMLINE_FRAME_GENERATOR',
    'PALMLINE_REFLEX', 'PALMLINE_DLSS_PRESET', 'PALMLINE_HELPER_PRIORITY', 'PALMLINE_TITLE_PRIORITIES', 'PALMLINE_DLSS_PATH', 'PALMLINE_XESS_PATH', 'PALMLINE_NO_NUDITY', 'PALMLINE_SHADER_OPT')
# The sections the launcher writes key by key; every other one is kept line by line.
$script:startSections = @('palmline-start', 'switches', 'changed', 'choices')

# ---- The file ----
# The file's text read: its sections by their names (any case), each with its keys and values (any
# case; a value without what stands after ` ;`) and, for a section of no one's here, its lines as
# they are. What stands before the first section is passed over.
function Read-StartIni([string]$text) {
    $ini = [ordered]@{}; $at = $null
    foreach ($raw in @("$text".TrimStart([char]0xFEFF) -split "`r?`n")) {
        $line = $raw.Trim()
        if ($line -match '^\[([^\]]+)\]') {
            $name = $matches[1].Trim(); $low = $name.ToLowerInvariant()
            if (-not $ini.Contains($low)) { $ini[$low] = @{ name = $name; keys = [ordered]@{}; lines = (New-Object Collections.Generic.List[string]) } }
            $at = $ini[$low]; continue
        }
        if (-not $at -or -not $line) { continue }
        $at.lines.Add($raw.TrimEnd())
        if ($line.StartsWith(';') -or $line.StartsWith('#')) { continue }
        if ($line -notmatch '^([^=]+?)\s*=\s*(.*)$') { continue }
        $at.keys[$matches[1].Trim()] = ($matches[2] -replace '\s+;.*$', '').Trim()
    }
    $ini
}
function Get-StartSection($ini, $name) {
    if (-not $ini.Contains($name)) { $ini[$name] = @{ name = $name; keys = [ordered]@{}; lines = (New-Object Collections.Generic.List[string]) } }
    $ini[$name]
}
# The file as the launcher leaves it before a start: its head as the launcher's, the keys it sets
# under [switches] as they are now (`$switches`) and those of `$owned` it does not set taken out,
# the choices of `$choices` under [choices], no [changed]; everything else as it was.
function Update-StartIni($ini, $switches, $choices, $owned, [string]$now) {
    $out = [ordered]@{}
    # (Its head, [switches] and [choices] first, then whatever else it had, in its order.)
    foreach ($name in 'palmline-start', 'switches', 'choices') { $out[$name] = Get-StartSection $ini $name }
    foreach ($name in @($ini.Keys)) { if (-not $out.Contains($name) -and $name -ne 'changed') { $out[$name] = $ini[$name] } }
    $head = $out['palmline-start'].keys
    $head['format'] = 'palmline-start'; $head['version'] = '1'; $head['written_by'] = 'launcher'; $head['written_at'] = $now
    $sw = $out['switches'].keys
    foreach ($k in @($owned)) { $sw.Remove($k) }
    foreach ($k in @($switches.Keys)) { $sw[$k] = "$($switches[$k])" }
    $ch = $out['choices'].keys
    foreach ($k in @($owned)) { $ch.Remove($k) }
    foreach ($k in @($choices.Keys)) { $ch[$k] = "$($choices[$k])" }
    if (-not $ch.Count -and -not $ini.Contains('choices')) { $out.Remove('choices') }
    $out
}
# The text of the file: its sections in their order, the launcher's key by key, the others line by line.
function Format-StartIni($ini) {
    $lines = New-Object Collections.Generic.List[string]
    foreach ($name in @($ini.Keys)) {
        $s = $ini[$name]
        if ($lines.Count) { $lines.Add('') }
        $lines.Add("[$($s.name)]")
        if ($script:startSections -contains $name) { foreach ($k in @($s.keys.Keys)) { $lines.Add("$k = $($s.keys[$k])") } }
        else { foreach ($l in $s.lines) { $lines.Add($l) } }
    }
    ($lines -join "`r`n") + "`r`n"
}

# ---- From the game back into the settings ----
# A value as yes or no ($null for neither).
function ConvertFrom-StartBool($v) {
    switch -regex ("$v".Trim()) { '^(1|on|true|yes)$' { return $true } '^(0|off|false|no)?$' { return $false } }
    $null
}
# Whether the shader passes of PALMLINE_SHADER_OPT (decimal or 0x hex, as the runtime reads it)
# have native 16-bit operations (bit 1024; $null for a value that is no number).
function ConvertFrom-ShaderOpt($v) {
    $t = "$v".Trim(); $n = [uint64]0
    $ok = if ($t -match '^0[xX]([0-9A-Fa-f]{1,16})$') { [uint64]::TryParse($matches[1], [Globalization.NumberStyles]::AllowHexSpecifier, [Globalization.CultureInfo]::InvariantCulture, [ref]$n) } else { $t -match '^\d{1,20}$' -and [uint64]::TryParse($t, [ref]$n) }
    if (-not $ok) { return $null }
    [bool]($n -band 1024)
}
# The keys of [changed] taken into `$cfg` (the launcher's settings) from `$switches` ([switches]),
# each by what the launcher keeps for it; a key listed there and not under [switches] is the
# default again. `$fit` gives the size the window would have with "Screen" (for PALMLINE_WINDOW_MAX
# that is that size). Back: `taken` (key, value as said, for the line), `bad` (key, value: left as
# it was).
function Use-StartChanges($cfg, $switches, $changed, [scriptblock]$fit) {
    $r = @{ taken = (New-Object Collections.ArrayList); bad = (New-Object Collections.ArrayList) }
    $nf = [Globalization.NumberStyles]::Float; $ci = [Globalization.CultureInfo]::InvariantCulture
    $num = { param($text, $least, $most) $d = 0.0; if ([double]::TryParse("$text", $nf, $ci, [ref]$d) -and $d -ge $least -and $d -le $most) { $d } else { $null } }
    # (The console first and the size next: what the window's size and the output are measured by.)
    $order = @($script:startKeys | Where-Object { @($changed) -contains $_ }) + @(@($changed) | Where-Object { $script:startKeys -notcontains $_ })
    foreach ($k in $order) {
        $there = $switches.Contains($k); $v = if ($there) { "$($switches[$k])".Trim() } else { '' }
        $set = @{}; $ok = $true
        switch ($k) {
            'PALMLINE_CONSOLE' {
                if (-not $there -or $v -ieq 'series-x') { if ($cfg.profile -eq 's') { $set.profile = 'x4k' } }
                elseif ($v -ieq 'series-s') { $set.profile = 's' } else { $ok = $false }
            }
            'PALMLINE_RESOLUTION' {
                $size = @{ '4k' = '3840x2160'; '2160p' = '3840x2160'; '1440p' = '2560x1440'; '1080p' = '1920x1080'; '936p' = '1664x936'; '720p' = '1280x720' }[$v.ToLowerInvariant()]
                if (-not $size) { $size = $v.ToLowerInvariant() }
                $own = if ($cfg.profile -eq 's') { '1920x1080' } else { '3840x2160' }
                if (-not $there -or $size -eq $own) { $set.output = '' } elseif ($modes -contains $size) { $set.output = $size } else { $ok = $false }
            }
            'PALMLINE_WINDOW_MAX' {
                if (-not $there) { $set.windowMax = 'screen' }
                elseif ($v -match '^[1-9]\d{0,4}x[1-9]\d{0,4}$') { $set.windowMax = $(if ($fit -and $v -eq "$(& $fit)") { 'screen' } else { $v.ToLowerInvariant() }) }
                else { $ok = $false }
            }
            'PALMLINE_RENDER_SCALE' { if (-not $there) { $set.renderScale = '' } else { $d = & $num $v 0.5 1; if ($null -ne $d) { $set.renderScale = $(if ($d -eq 1) { '1.0' } else { $d.ToString('0.###', $ci) }) } else { $ok = $false } } }
            'PALMLINE_TITLE_UPSCALER' { if (-not $there) { $set.upscaler = '' } elseif ($v -in '6', '7') { $set.upscaler = $v } else { $ok = $false } }
            'PALMLINE_FRAME_RATE' {
                $n = 0
                if (-not $there -or $v -eq '30') { $set.frameInterval = '' }
                elseif ($v -in '0', 'uncapped') { $set.frameInterval = '0' }
                elseif ([int]::TryParse($v, [ref]$n) -and $n -ge 1 -and $n -le 1000) { $set.frameInterval = ([math]::Round(1000.0 / $n, 3)).ToString('0.###', $ci) }
                else { $ok = $false }
            }
            'PALMLINE_PERF_OVERLAY' { $set.panel = [bool]($there -and $v -and $v -notin '0', 'off') }
            { $_ -in 'PALMLINE_SKIP_INTRO', 'PALMLINE_SKIP_PROLOGUE', 'PALMLINE_SAFE', 'PALMLINE_NO_NUDITY' } {
                $b = if ($there) { ConvertFrom-StartBool $v } else { $false }
                if ($null -eq $b) { $ok = $false } else { $set[@{ PALMLINE_SKIP_INTRO = 'skipIntro'; PALMLINE_SKIP_PROLOGUE = 'skipPrologue'; PALMLINE_SAFE = 'safe'; PALMLINE_NO_NUDITY = 'noNudity' }[$k]] = $b }
            }
            'PALMLINE_BVH_BUILDER' { $b = if ($there) { ConvertFrom-StartBool $v } else { $true }; if ($null -eq $b) { $ok = $false } else { $set.rayTracing = $b } }
            'PALMLINE_AMBIENT' { if (-not $there) { $set.ambient = '0.8' } else { $d = & $num $v 0.2 1; if ($null -ne $d) { $set.ambient = $d.ToString('0.###', $ci) } else { $ok = $false } } }
            'PALMLINE_AMBIENT_AIR' { if (-not $there) { $set.ambientAir = '1.5' } else { $d = & $num $v 0 100; if ($null -ne $d) { $set.ambientAir = $d.ToString('0.###', $ci) } else { $ok = $false } } }
            'PALMLINE_D3D12_ADAPTER' { if (-not $there -or -not $v) { $set.adapter = '' } elseif ($v.Length -le 200 -and $v -notmatch '[\x00-\x1F\x7F|]') { $set.adapter = $v } else { $ok = $false } }
            'PALMLINE_UPSCALER' {
                $u = @{ off = ''; '0' = ''; dlss = 'dlss'; '1' = 'dlss'; fsr = 'fsr'; '2' = 'fsr'; dittosr = 'dittosr'; '3' = 'dittosr'; xess = 'xess' }
                if (-not $there) { $set.hostUpscaler = '' } elseif ($u.Contains($v.ToLowerInvariant())) { $set.hostUpscaler = $u[$v.ToLowerInvariant()] } else { $ok = $false }
            }
            'PALMLINE_UPSCALER_SCALE' {
                $words = @{ native = 'dlaa'; 'ultra quality' = 'ultraquality'; ultraquality = 'ultraquality'; quality = 'quality'; balanced = 'balanced'; performance = 'performance'; 'ultra performance' = 'ultraperformance'; ultraperformance = 'ultraperformance' }
                $d = & $num $v 0.3 1
                $byNumber = if ($null -ne $d) { @{ '1' = 'dlaa'; '0.77' = 'ultraquality'; '0.667' = 'quality'; '0.67' = 'quality'; '0.58' = 'balanced'; '0.5' = 'performance'; '0.333' = 'ultraperformance'; '0.33' = 'ultraperformance' }[$d.ToString('0.###', $ci)] } else { $null }
                if (-not $there) { $set.dlss = '' } elseif ($words.Contains($v.ToLowerInvariant())) { $set.dlss = $words[$v.ToLowerInvariant()] } elseif ($byNumber) { $set.dlss = $byNumber } else { $ok = $false }
            }
            'PALMLINE_FRAME_GENERATION' {
                $f = @{ off = ''; '0' = ''; '1' = '2'; '2' = '2'; '2x' = '2'; '3' = '3'; '3x' = '3'; '4' = '4'; '4x' = '4' }
                if (-not $there) { $set.frameGen = '' } elseif ($f.Contains($v.ToLowerInvariant())) { $set.frameGen = $f[$v.ToLowerInvariant()] } else { $ok = $false }
            }
            'PALMLINE_FRAME_GENERATOR' {
                $g = @{ dlss = 'dlss'; '1' = 'dlss'; fsr = 'fsr'; '2' = 'fsr'; mvfg = 'mvfg'; '3' = 'mvfg'; ditto = 'ditto'; '4' = 'ditto' }
                if (-not $there -or -not $v) { $set.frameGenerator = '' } elseif ($g.Contains($v.ToLowerInvariant())) { $set.frameGenerator = $g[$v.ToLowerInvariant()] } else { $ok = $false }
            }
            'PALMLINE_REFLEX' { if (-not $there -or -not $v) { $set.reflex = '' } elseif ($v.ToLowerInvariant() -in 'off', 'on', 'boost') { $set.reflex = $v.ToLowerInvariant() } else { $ok = $false } }
            'PALMLINE_DLSS_PRESET' {
                $n = 0
                if (-not $there -or -not $v -or $v -eq '0') { $set.dlssPreset = '' }
                elseif ($v -match '^[A-Oa-o]$') { $set.dlssPreset = $v.ToUpperInvariant() }
                elseif ([int]::TryParse($v, [ref]$n) -and $n -ge 1 -and $n -le 15) { $set.dlssPreset = [string][char](64 + $n) }
                else { $ok = $false }
            }
            # (The folder of DLSS's files is the launcher's to say: not taken back.)
            'PALMLINE_DLSS_PATH' { }
            'PALMLINE_XESS_PATH' { }
            # (The two priorities are one choice in the launcher: on, off, or not there for automatic.)
            { $_ -in 'PALMLINE_HELPER_PRIORITY', 'PALMLINE_TITLE_PRIORITIES' } {
                if (-not $there -or -not $v) { $set.threadPriority = '' }
                else { $b = ConvertFrom-StartBool $v; if ($null -eq $b) { $ok = $false } else { $set.threadPriority = $(if ($b) { 'on' } else { 'off' }) } }
            }
            # (Native 16-bit shaders: on where the passes have bit 1024, and where the key is gone: the
            # runtime's own default is on.)
            'PALMLINE_SHADER_OPT' { $b = if ($there) { ConvertFrom-ShaderOpt $v } else { $true }; if ($null -eq $b) { $ok = $false } else { $set.native16 = $b } }
            default { $ok = $false }
        }
        if (-not $ok) { [void]$r.bad.Add(@{ key = $k; value = $v }); continue }
        $differs = $false
        foreach ($s in @($set.Keys)) { if ("$($cfg[$s])" -ne "$($set[$s])") { $differs = $true; $cfg[$s] = $set[$s] } }
        if ($differs) { [void]$r.taken.Add(@{ key = $k; value = $v; there = $there }) }
    }
    $r
}

# ---- In the launcher ----
# (Both launchers: the VIctory one too, whenever the runtime is a Palmline. Without the file there,
# a choice made in the game's F1 menu was lost at the next start, as the start's own variables
# win over it, the upscaler's PALMLINE_UPSCALER=off among them.)
function Test-StartFileOn { [bool]($script:victory -and $script:kin -eq 'PALMLINE') }
# The file (beside launcher.json), '' where it is not used.
function Get-StartFile { if (-not (Test-StartFileOn)) { return '' }; Join-Path $kept 'palmline-start.ini' }
# The switches of [switches]: what the start gives palmline.exe of $script:startKeys, and the two of
# the launcher's own.
function Get-StartFileSwitches {
    $sw = Get-StartSwitches
    $out = [ordered]@{}
    if ($script:verbHas.console) { $out['PALMLINE_CONSOLE'] = $(if ($sw.plan.seriesS) { 'series-s' } else { 'series-x' }) }
    foreach ($k in $script:startKeys) { if ($sw.more.Contains($k)) { $out[$k] = "$($sw.more[$k])" } }
    # (Skip prologue where the package has the save after it: Show-Startup, launcher-saves.ps1.)
    $t = $null; try { $t = Get-PrologueTemplate } catch { }
    if ($t) { $out['PALMLINE_SKIP_PROLOGUE'] = $(if ($config.skipPrologue) { '1' } else { '0' }) }
    $sorted = [ordered]@{}
    foreach ($k in $script:startKeys) { if ($out.Contains($k)) { $sorted[$k] = $out[$k] } }
    $sorted
}
# [choices]: the cards the last PC check found, and the one chosen should it not be among them.
function Get-StartFileChoices {
    $choices = [ordered]@{}
    $pc = $script:pc
    if (-not $pc -and $config.pcFacts) { try { $pc = Use-PcResult $config.pcFacts } catch { } }
    $names = @(if ($pc) { @($pc.cards) | ForEach-Object { "$($_.name)".Trim() } | Where-Object { $_ -and $_ -notmatch '\|' } | Select-Object -Unique })
    if ("$($config.adapter)" -and $names -notcontains "$($config.adapter)") { $names += "$($config.adapter)" }
    if ($names.Count) { $choices['PALMLINE_D3D12_ADAPTER'] = $names -join ' | ' }
    $choices
}
# Before a start: the file written with what this start gives palmline.exe (a picture or a printed
# line writes nothing). And the folder of the controls file, which the in-game menu saves into.
function Write-StartFile {
    $file = Get-StartFile
    if (-not $file -or -not $keep) { return }
    try {
        $old = [ordered]@{}
        if (Test-Path -LiteralPath $file -PathType Leaf) { $old = Read-StartIni ([IO.File]::ReadAllText($file)) }
        $now = (Get-Date).ToUniversalTime().ToString("yyyy-MM-dd'T'HH:mm:ss'Z'", $inv)
        $ini = Update-StartIni $old (Get-StartFileSwitches) (Get-StartFileChoices) $script:startKeys $now
        [void][IO.Directory]::CreateDirectory((Split-Path $file))
        Write-Whole $file (Format-StartIni $ini) -NoMark
        if (Get-Command Get-BindingsSwitch -ErrorAction SilentlyContinue) { $b = Get-BindingsSwitch; if ($b) { [void][IO.Directory]::CreateDirectory((Split-Path $b.file)) } }
    } catch { $why = $_.Exception; while ($why.InnerException) { $why = $why.InnerException }; Say (T 'startFileFailed' @($file, "$($why.Message)".Trim())) }
}
# The window's choices shown as the settings are now (after they were taken from the game).
function Show-StartSettings {
    switch ($config.profile) { 'small' { $ui.PSmall.IsChecked = $true } 's' { $ui.PS.IsChecked = $true } 'custom' { $ui.PCustom.IsChecked = $true } default { $ui.P4k.IsChecked = $true } }
    $ui.Rt.IsChecked = [bool]$config.rayTracing; $ui.Panel.IsChecked = [bool]$config.panel; $ui.Safe.IsChecked = [bool]$config.safe
    if ($ui.NoNudity) { $ui.NoNudity.IsChecked = [bool]$config.noNudity }
    # (The upscaler's list follows the two settings by itself: Update-Form, Get-ScalerEntry.)
    foreach ($k in 'output', 'renderScale', 'frameInterval', 'windowMax', 'ambient', 'ambientAir', 'dlss', 'frameGen', 'frameGenerator', 'reflex', 'dlssPreset', 'threadPriority') { Set-Choice $k $config[$k] }
    if (Get-Command Show-PlayCard -ErrorAction SilentlyContinue) { Show-PlayCard }
    Update-Form
}
# After the game, and when the window opens: what was changed in its menu taken over.
function Read-StartFile {
    $file = Get-StartFile
    if (-not $file -or -not (Test-Path -LiteralPath $file -PathType Leaf)) { return }
    try { $bytes = [IO.File]::ReadAllBytes($file) } catch { Say (T 'startUnread' @($file, $_.Exception.Message)); return }
    $sha = [Security.Cryptography.SHA256]::Create()
    try { $sum = [BitConverter]::ToString($sha.ComputeHash($bytes)).Replace('-', '').ToLowerInvariant() } finally { $sha.Dispose() }
    if ($sum -eq "$($config.startTaken)") { return }
    $ini = Read-StartIni ((New-Object Text.UTF8Encoding $false).GetString($bytes))
    $head = if ($ini.Contains('palmline-start')) { $ini['palmline-start'].keys } else { @{} }
    if ("$($head['written_by'])".Trim() -ne 'palmline') { return }
    $config.startTaken = $sum
    if ("$($head['version'])".Trim() -ne '1') { Say (T 'startVersion' @("$($head['version'])")); Save-Config; return }
    $switches = if ($ini.Contains('switches')) { $ini['switches'].keys } else { [ordered]@{} }
    $changed = @(if ($ini.Contains('changed')) { $c = $ini['changed'].keys; @($c.Keys | Where-Object { "$($c[$_])".Trim() -notin '0', '' }) })
    # (Before: the window's choices are the settings, so nothing chosen in it is lost.)
    if ($ui.Exe) { Read-Form }
    $fit = { $was = $config.windowMax; $config.windowMax = 'screen'; try { (Get-Plan).window } finally { $config.windowMax = $was } }
    $r = Use-StartChanges $config $switches $changed $fit
    if ($r.taken.Count -and $ui.Exe) { Show-StartSettings }
    Save-Config
    if ($r.taken.Count) {
        $said = @($r.taken | ForEach-Object {
                $v = if (-not $_.there) { T 'startDefault' } elseif ($_.key -in 'PALMLINE_PERF_OVERLAY', 'PALMLINE_SKIP_INTRO', 'PALMLINE_SKIP_PROLOGUE', 'PALMLINE_SAFE', 'PALMLINE_BVH_BUILDER', 'PALMLINE_NO_NUDITY') { $(if (ConvertFrom-StartBool $_.value) { T 'startOn' } else { T 'startOff' }) } elseif ($_.key -eq 'PALMLINE_SHADER_OPT') { $(if (ConvertFrom-ShaderOpt $_.value) { T 'startOn' } else { T 'startOff' }) } else { $_.value }
                "$(T "startName_$($_.key)") $v"
            })
        Say (T 'startChanged' @($said -join ', '))
    }
    foreach ($b in $r.bad) { Say (T 'startIgnored' @($b.key, $b.value)) }
}
# For whoever changes it (launcher.ps1, -Poke): startfile=write, =read, =show.
function Invoke-StartFilePoke($what) {
    switch ("$what") {
        'write' { Write-StartFile }
        'read' { Read-StartFile }
        'show' { "startfile: on=$(Test-StartFileOn) file=$(Get-StartFile) taken=$($config.startTaken)" }
        default { throw "-Poke: startfile is write, read or show" }
    }
}
