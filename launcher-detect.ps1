# What the launcher reads of a project's source before anything of it is built: read into
# launcher.ps1 (and by itself by a test: it needs nothing of the window). Nothing here runs a
# project's code or writes anything; files are only read.
#
# A project is one of these kinds (`kind`):
#   rust     a Cargo workspace with a runtime in it: a program whose command line has a command
#            that runs a title (`run <exe> --execute` or `play [<exe>]`, Get-SrcVerbs)
#   tool     a Cargo workspace without such a command: a research toolkit that cannot start the game
#   cmake    a C or C++ project built with CMake (CMakeLists.txt), or with build scripts of its own
#   python   a project whose README builds with Python scripts of its own
#   release  no source to build (a README and pictures): what it publishes as a release is all
#   none     nothing of the above
# The runtime's workspace is the one whose packages make up an engine (crates named ...-hle,
# ...-gpu, ...-loader, ...-shader) with the program that runs a title in it; it need not be the
# checkout's own folder (runtime\, engine\, larp-src\ ...). The program's name is what Cargo
# names it: the [[bin]] whose path is src/main.rs, else its first [[bin]], else default-run,
# else the package's name.
# How it is built (Get-SrcRecipe): the commands of its README's sections about building, read
# line by line within their code blocks (a `cd` there moves the commands after it into that
# folder); a build script of its own named there (build.cmd, scripts\build.ps1, Build-*.ps1 ...)
# goes before cargo, since it does what cargo alone does not (patches, packages, launchers).
# A cargo line is taken without --offline (a fresh checkout has nothing vendored) and without a
# --target of another system than Windows' own (a cross build from Linux). Where the README builds
# no runtime, the runtime's workspace is built as well; where it says nothing, the runtime's
# workspace is built with the build its start script takes, else the diagnostics build where the
# project has that profile, else the release build.
# The names its switches have (Get-SrcNames): every name in its source written as PREFIX_NAME in
# quotes, by the prefixes it reads its switches by: the one most of the usual switches have
# (VICTORY_OUTPUT, DARNER_DLSS_MODE, LARP_UPSCALER, ORLA_PANEL ...), and those of its family.
# All its options (Get-SrcOptions): those names, with what its documents and its settings tables
# say of them; the flags of its start command (clap's #[arg(long)]); and its start script's
# parameters.

$script:srcSeen = @{}
$script:srcNamesSeen = @{}
$script:srcSkip = @('target', 'node_modules', '.git', '.github', '.vscode', '.idea', 'third_party', 'vendor', 'old', 'archive', 'legacy', 'backup', 'dist', 'out', 'build', 'bin', 'obj', 'fixtures', 'screenshots', 'shots', 'assets', 'images')

# A file's text ('' where it cannot be read).
function Read-SrcText($file) { try { [IO.File]::ReadAllText("$file") } catch { '' } }

# What marks a checkout's state: its commit where Git keeps one, else when its Cargo files were
# last written.
function Get-SrcStamp($dir) {
    $head = Join-Path $dir '.git\HEAD'
    if (Test-Path -LiteralPath $head -PathType Leaf) {
        $h = (Read-SrcText $head).Trim()
        if ($h -match '^ref:\s*(\S+)') {
            $ref = Join-Path $dir (".git\" + $matches[1].Replace('/', '\'))
            if (Test-Path -LiteralPath $ref -PathType Leaf) { return (Read-SrcText $ref).Trim() }
            $packed = Read-SrcText (Join-Path $dir '.git\packed-refs')
            if ($packed -match "(?m)^([0-9a-f]{40}) $([regex]::Escape($matches[1]))\s*$") { return $matches[1] }
        }
        if ($h -match '^[0-9a-f]{40}$') { return $h }
    }
    $t = @('Cargo.toml', 'Cargo.lock', 'CMakeLists.txt', 'README.md' | ForEach-Object { Join-Path $dir $_ } | Where-Object { Test-Path -LiteralPath $_ } | ForEach-Object { (Get-Item -LiteralPath $_).LastWriteTimeUtc.Ticks })
    "t$((@($t) + 0 | Measure-Object -Maximum).Maximum)"
}

# The Cargo.toml files of a checkout, its own and those up to three folders down (not in a build's
# folders, vendored copies, old copies or test fixtures), nearest first.
function Find-SrcTomls($dir) {
    $found = @(); $level = @($dir)
    for ($depth = 0; $depth -le 3 -and $level.Count; $depth++) {
        $next = @()
        foreach ($d in $level) {
            $t = Join-Path $d 'Cargo.toml'
            if (Test-Path -LiteralPath $t -PathType Leaf) { $found += @{ toml = $t; dir = $d; depth = $depth } }
            if ($depth -lt 3) { $next += @(Get-ChildItem -LiteralPath $d -Directory -ErrorAction SilentlyContinue | Where-Object { $script:srcSkip -notcontains $_.Name.ToLowerInvariant() -and -not $_.Name.StartsWith('.') } | ForEach-Object { $_.FullName }) }
        }
        $level = $next
    }
    $found
}

# A Cargo.toml read as far as the launcher needs it: whether it is a workspace, its members, its
# package's name, default-run, and its [[bin]]s (name and path).
function Read-SrcToml($file) {
    $text = (Read-SrcText $file) -replace "`r", ''
    $t = @{ file = $file; dir = (Split-Path $file); workspace = $false; members = @(); name = ''; defaultRun = ''; bins = @(); features = @(); profiles = @() }
    $t.workspace = $text -match '(?m)^\s*\[workspace\]'
    if ($text -match '(?ms)^\s*\[workspace\][^\[]*?members\s*=\s*\[(.*?)\]') { $t.members = @([regex]::Matches($matches[1], '"([^"]+)"') | ForEach-Object { $_.Groups[1].Value }) }
    if ($text -match '(?ms)^\s*\[package\](.*?)(?=^\s*\[|\z)') {
        $pkg = $matches[1]
        if ($pkg -match '(?m)^\s*name\s*=\s*"([^"]+)"') { $t.name = $matches[1] }
        if ($pkg -match '(?m)^\s*default-run\s*=\s*"([^"]+)"') { $t.defaultRun = $matches[1] }
    }
    foreach ($m in [regex]::Matches($text, '(?ms)^\s*\[\[bin\]\](.*?)(?=^\s*\[|\z)')) {
        $b = @{ name = ''; path = '' }
        if ($m.Groups[1].Value -match '(?m)^\s*name\s*=\s*"([^"]+)"') { $b.name = $matches[1] }
        if ($m.Groups[1].Value -match '(?m)^\s*path\s*=\s*"([^"]+)"') { $b.path = $matches[1].Replace('/', '\') }
        if ($b.name) { $t.bins += $b }
    }
    if ($text -match '(?ms)^\s*\[features\](.*?)(?=^\s*\[|\z)') { $t.features = @([regex]::Matches($matches[1], '(?m)^\s*([A-Za-z0-9_-]+)\s*=') | ForEach-Object { $_.Groups[1].Value }) }
    $t.profiles = @([regex]::Matches($text, '(?m)^\s*\[profile\.([A-Za-z0-9_-]+)\]') | ForEach-Object { $_.Groups[1].Value })
    $t
}

# The packages of a workspace (its members, globs such as crates/* opened), each read.
function Get-SrcPackages($ws) {
    $list = @()
    if ($ws.name) { $list += $ws }
    foreach ($m in $ws.members) {
        $m = $m.Replace('/', '\').TrimEnd('\')
        if ($m.Contains('..')) { continue }
        $dirs = if ($m.Contains('*')) { @(Get-ChildItem -Path (Join-Path ([Management.Automation.WildcardPattern]::Escape($ws.dir)) $m) -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName }) } else { @(Join-Path $ws.dir $m) }
        foreach ($d in $dirs) { $t = Join-Path $d 'Cargo.toml'; if (Test-Path -LiteralPath $t -PathType Leaf) { $list += Read-SrcToml $t } }
    }
    # (A workspace without members named: its apps\ and crates\ by themselves.)
    if (-not $ws.members.Count) {
        foreach ($sub in 'apps', 'crates') { foreach ($d in @(Get-ChildItem -LiteralPath (Join-Path $ws.dir $sub) -Directory -ErrorAction SilentlyContinue)) { $t = Join-Path $d.FullName 'Cargo.toml'; if (Test-Path -LiteralPath $t -PathType Leaf) { $list += Read-SrcToml $t } } }
    }
    $list
}

# The program a package makes (the name of its .exe) and its main source file.
function Get-SrcBin($p) {
    # (Each [[bin]]'s file: the path it names, else src\bin\<name>.rs or src\bin\<name>\main.rs
    # where there, else src\main.rs, as Cargo finds it.)
    $files = @{}
    foreach ($b in $p.bins) {
        $files[$b.name] = if ($b.path) { $b.path } elseif (Test-Path -LiteralPath (Join-Path $p.dir "src\bin\$($b.name).rs")) { "src\bin\$($b.name).rs" } elseif (Test-Path -LiteralPath (Join-Path $p.dir "src\bin\$($b.name)\main.rs")) { "src\bin\$($b.name)\main.rs" } else { 'src\main.rs' }
    }
    # (Its default-run first; then the [[bin]] of src\main.rs; then the one Cargo makes of
    # src\main.rs by the package's name beside [[bin]]s elsewhere; then the first [[bin]].)
    $run = @($p.bins | Where-Object { $p.defaultRun -and $_.name -eq $p.defaultRun } | Select-Object -First 1)
    if ($run.Count) { return @{ name = $run[0].name; main = Join-Path $p.dir $files[$run[0].name] } }
    $main = @($p.bins | Where-Object { $files[$_.name] -eq 'src\main.rs' } | Select-Object -First 1)
    if ($main.Count) { return @{ name = $main[0].name; main = Join-Path $p.dir 'src\main.rs' } }
    if ($p.bins.Count -and (Test-Path -LiteralPath (Join-Path $p.dir 'src\main.rs') -PathType Leaf)) { return @{ name = $p.name; main = Join-Path $p.dir 'src\main.rs' } }
    if ($p.bins.Count) { return @{ name = $p.bins[0].name; main = Join-Path $p.dir $files[$p.bins[0].name] } }
    $name = if ($p.defaultRun) { $p.defaultRun } else { $p.name }
    @{ name = $name; main = Join-Path $p.dir 'src\main.rs' }
}

# The commands of a program's command line (clap's enum of them) and, of those that run a title
# (run, play, launch, start), what each takes: its title's executable, --execute, --console,
# --set NAME=VALUE, and every flag with what its doc comment says, its values and its default.
function Get-SrcVerbs($main) {
    $said = @{ verbs = @(); verb = ''; has = @{ exe = $false; execute = $false; console = $false; set = $false; consoleX = $false }; flags = @() }
    if (-not (Test-Path -LiteralPath $main -PathType Leaf)) { return $said }
    $folder = Split-Path $main
    $files = @(Get-ChildItem -LiteralPath $folder -Filter '*.rs' -File -Recurse -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch '\\(tests|benches)\\' })
    $all = (@($files | ForEach-Object { Read-SrcText $_.FullName }) -join "`n") -replace "`r", ''
    $text = (Read-SrcText $main) -replace "`r", ''
    # (Of the enums of commands, the one with a command that runs a title; the main file's first.)
    $body = $null
    foreach ($source in $text, $all) {
        foreach ($enum in [regex]::Matches($source, '(?s)#\[derive\([^)]*Subcommand[^)]*\)\]\s*(?:(?:#\[[^\n]*\]|//[^\n]*)\s*)*(?:pub(?:\([a-z]+\))?\s+)?enum\s+\w+\s*\{')) {
            $b = Get-SrcBlock $source ($enum.Index + $enum.Length - 1)
            if ($b -match '(?m)^\s*(Play|Run|Launch|Start)\s*[\(\{,]') { $body = $b; $text = $source; break }
        }
        if ($null -ne $body) { break }
    }
    if ($null -eq $body) {
        # (A command line read by hand: `[command, exe] if command == "play"`, `"run" =>`.)
        foreach ($v in 'play', 'run') {
            if ($text -match "\[\s*\w+\s*,\s*\w+\s*(,\s*\.\.)?\s*\]\s*if\s+\w+\s*==\s*`"$v`"|\(\s*Some\(`"$v`"\)\s*,\s*Some\(\w+\)") { $said.verbs = @($v); $said.verb = $v; $said.has.exe = $true; $said.has.execute = ($text -match '"--execute"'); return $said }
        }
        return $said
    }
    # (Each variant at the enum's first level, with its block or the struct it names.)
    $i = 0; $depth = 0; $variants = @()
    $lines = $body -split "`n"
    $doc = @()
    foreach ($line in $lines) {
        $trim = $line.Trim()
        if ($depth -eq 0 -and $trim -match '^///\s?(.*)$') { $doc += $matches[1]; continue }
        if ($depth -eq 0 -and $trim -match '^([A-Z][A-Za-z0-9]*)\s*(\(|\{|,|$)') { $variants += @{ name = $matches[1]; doc = ($doc -join ' ') } }
        if ($trim -notmatch '^(//|#)') { $doc = @() }
        $depth += ([regex]::Matches($line, '[\{\(]').Count - [regex]::Matches($line, '[\}\)]').Count)
        if ($depth -lt 0) { $depth = 0 }
    }
    $said.verbs = @($variants | ForEach-Object { ConvertTo-SrcKebab $_.name })
    foreach ($v in 'play', 'run', 'launch', 'start') { if ($said.verbs -contains $v) { $said.verb = $v; break } }
    if (-not $said.verb) { return $said }
    $name = ($said.verb.Substring(0, 1).ToUpperInvariant() + $said.verb.Substring(1))
    # (The variant's fields: in its own block, or in the struct it holds.)
    $fields = ''
    $m = [regex]::Match($body, "(?m)^\s*$name\s*\{")
    if ($m.Success) { $fields = Get-SrcBlock $body ($m.Index + $m.Length - 1) }
    else {
        $m = [regex]::Match($body, "(?m)^\s*$name\s*\(\s*(?:[a-z_]+::)*([A-Z][A-Za-z0-9]*)\s*\)")
        if ($m.Success) {
            $s = [regex]::Match($all, "(?s)struct\s+$($m.Groups[1].Value)\s*\{")
            if ($s.Success) { $fields = Get-SrcBlock $all ($s.Index + $s.Length - 1) }
        }
    }
    $said.flags = @(Read-SrcClapFields $fields $all)
    foreach ($f in $said.flags) {
        if (-not $f.long) { if ($f.field -match '^(exe|game|image|title|target|file|path)$' -or $f.type -match 'PathBuf') { $said.has.exe = $true }; continue }
        if ($f.long -eq '--execute') { $said.has.execute = $true }
        if ($f.long -eq '--console') { $said.has.console = $true; if (-not $f.default -and ($f.values -contains 'series-x')) { $said.has.consoleX = $true } }
        if ($f.long -eq '--set') { $said.has.set = $true }
    }
    $said
}
# The text of the block whose opening brace or parenthesis is at `$at`, without the two.
function Get-SrcBlock([string]$text, [int]$at) {
    $open = $text[$at]; $close = if ($open -eq '{') { '}' } else { ')' }
    $depth = 0
    for ($i = $at; $i -lt $text.Length; $i++) {
        $c = $text[$i]
        if ($c -eq '"') { $i++; while ($i -lt $text.Length -and $text[$i] -ne '"') { if ($text[$i] -eq '\') { $i++ }; $i++ }; continue }
        if ($c -eq '{' -or $c -eq '(') { $depth++ }
        elseif ($c -eq '}' -or $c -eq ')') { $depth--; if ($depth -eq 0) { return $text.Substring($at + 1, $i - $at - 1) } }
    }
    $text.Substring($at + 1)
}
function ConvertTo-SrcKebab($name) { ([regex]::Replace($name, '(?<=[a-z0-9])([A-Z])', '-$1')).ToLowerInvariant().Replace('_', '-') }
# The fields of a clap struct or variant: name, flag (--long, '' for a place), type, doc, values, default.
function Read-SrcClapFields([string]$fields, [string]$all) {
    $out = @(); $doc = @(); $arg = ''
    foreach ($line in ($fields -split "`n")) {
        $t = $line.Trim()
        if ($t -match '^///\s?(.*)$') { $doc += $matches[1]; continue }
        if ($t -match '^#\[(arg|clap)\((.*)\)\]\s*$') { $arg += ' ' + $matches[2]; continue }
        if ($t -match '^#\[') { continue }
        if ($t -match '^(?:pub(?:\([a-z]+\))?\s+)?([a-z_][a-z0-9_]*)\s*:\s*([^,]+),?\s*$') {
            $f = @{ field = $matches[1]; type = $matches[2].Trim(); doc = (($doc -join ' ') -replace '`', '').Trim(); long = ''; values = @(); default = '' }
            if ($arg -match '\blong\b') { $f.long = if ($arg -match 'long\s*=\s*"([^"]+)"') { "--$($matches[1])" } else { '--' + $f.field.Replace('_', '-') } }
            if ($arg -match 'default_value(?:_t)?\s*=\s*"?([^",)]+)"?') { $f.default = $matches[1].Trim() -replace '^[A-Z][A-Za-z]*::', '' ; if ($f.default -cmatch '^[A-Z][A-Za-z0-9]*$') { $f.default = ConvertTo-SrcKebab $f.default } }
            if ($arg -match 'value_parser\s*=\s*([A-Z_][A-Z0-9_]*)\b') {
                $c = [regex]::Match($all, "(?s)const\s+$($matches[1])\s*:[^=]*=\s*\[(.*?)\];")
                if ($c.Success) { $f.values = @([regex]::Matches($c.Groups[1].Value, '"([^"]*)"') | ForEach-Object { $_.Groups[1].Value }) }
            }
            if ($arg -match 'value_parser\s*=\s*\[([^\]]*)\]') { $f.values = @([regex]::Matches($matches[1], '"([^"]*)"') | ForEach-Object { $_.Groups[1].Value }) }
            if ($arg -match 'range\((\d+)\.\.=?(\d+)\)') { $f.values = @("$($matches[1])..$($matches[2])") }
            if (-not $f.values.Count -and $arg -match 'value_enum') {
                $type = $f.type -replace '^Option<(.*)>$', '$1'
                $e = [regex]::Match($all, "(?s)enum\s+$type\s*\{")
                if ($e.Success) { $f.values = @((Get-SrcBlock $all ($e.Index + $e.Length - 1)) -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -cmatch '^[A-Z][A-Za-z0-9]*\s*(,|$|=)' } | ForEach-Object { ConvertTo-SrcKebab ($_ -replace '[\s,=].*$', '') }) }
            }
            if ($f.type -eq 'bool') { $f.values = @() }
            $out += $f
            $doc = @(); $arg = ''
        }
    }
    $out
}

# What a checkout is and how it is built, as far as its files say (kept per checkout and state).
function Get-SrcFacts($dir) {
    $dir = "$dir".TrimEnd('\')
    if (-not $dir -or -not (Test-Path -LiteralPath $dir -PathType Container)) { return $null }
    $stamp = Get-SrcStamp $dir
    $seen = $script:srcSeen[$dir]
    if ($seen -and $seen.stamp -eq $stamp) { return $seen }
    $f = @{ dir = $dir; stamp = $stamp; kind = 'none'; ws = ''; package = ''; exe = ''; main = ''; profile = 'release'; profiles = @(); features = @(); recipe = @(); recipeFrom = ''; tools = @()
        verb = ''; verbs = @(); has = @{ exe = $false; execute = $false; console = $false; set = $false; consoleX = $false }; flags = @(); scripts = @(); programs = @(); note = '' }
    # The workspaces, and of them the runtime's.
    $best = $null; $bestScore = -1
    $tomls = @(Find-SrcTomls $dir)
    # (What the project's own start scripts say: a workspace they name is the one they start from.)
    $starts = (@(@(Get-ChildItem -LiteralPath $dir -File -ErrorAction SilentlyContinue) + @(Get-ChildItem -LiteralPath (Join-Path $dir 'scripts') -File -ErrorAction SilentlyContinue) | Where-Object { $_.Extension -in '.ps1', '.cmd', '.bat' -and $_.Length -lt 512KB } | ForEach-Object { Read-SrcText $_.FullName }) -join "`n").Replace('/', '\')
    foreach ($t in $tomls) {
        $ws = Read-SrcToml $t.toml
        # (A package inside a workspace higher up is looked at with that workspace.)
        if (-not $ws.workspace -and $t.depth -gt 0 -and @($tomls | Where-Object { $_.depth -lt $t.depth -and $t.dir.StartsWith("$($_.dir)\", [StringComparison]::OrdinalIgnoreCase) }).Count) { continue }
        $pkgs = @(Get-SrcPackages $ws)
        $engine = @($pkgs | Where-Object { "$($_.name)" -match '(hle|gpu|loader|shader)$' }).Count
        $runner = $null
        foreach ($p in $pkgs) {
            if ("$($p.name)" -match '(hle|gpu|loader|shader|core|formats|pe|pipeline|game|tracy|test|tests|probe|xtask)$' -and -not $p.bins.Count) { continue }
            $bin = Get-SrcBin $p
            if (-not (Test-Path -LiteralPath $bin.main -PathType Leaf)) { continue }
            $v = Get-SrcVerbs $bin.main
            if ($v.verb -and (-not $runner -or ($runner.v.verb -ne 'play' -and $v.verb -eq 'play') -or "$($p.dir)" -match '\\apps\\')) { $runner = @{ p = $p; bin = $bin; v = $v } ; if ("$($p.dir)" -match '\\apps\\') { break } }
        }
        $rel = if ($t.depth) { $t.dir.Substring($dir.Length + 1) } else { '' }
        $named = $rel -and $starts.IndexOf($rel, [StringComparison]::OrdinalIgnoreCase) -ge 0
        $score = $engine * 10 + $(if ($runner) { 100 } else { 0 }) + $(if ($named) { 50 } else { 0 }) - $t.depth
        if ($score -gt $bestScore) { $bestScore = $score; $best = @{ ws = $ws; pkgs = $pkgs; runner = $runner; engine = $engine; depth = $t.depth } }
    }
    if ($best) {
        $f.ws = $best.ws.dir; $f.profiles = $best.ws.profiles
        if ($best.runner) {
            $f.kind = 'rust'; $f.package = $best.runner.p.name; $f.exe = $best.runner.bin.name; $f.main = $best.runner.bin.main
            $f.features = $best.runner.p.features
            $f.verb = $best.runner.v.verb; $f.verbs = $best.runner.v.verbs; $f.has = $best.runner.v.has; $f.flags = $best.runner.v.flags
        } else {
            $f.kind = 'tool'
            $first = @($best.pkgs | Where-Object { "$($_.name)" -notmatch '^(xtask|.*-tests?|.*-probe)$' -and ($_.bins.Count -or (Test-Path -LiteralPath (Join-Path $_.dir 'src\main.rs'))) } | Select-Object -First 1)
            if ($first.Count) { $f.package = $first[0].name; $f.exe = (Get-SrcBin $first[0]).name }
        }
        $f.tools += 'cargo', 'msvc'
    }
    elseif (Test-Path -LiteralPath (Join-Path $dir 'CMakeLists.txt')) { $f.kind = 'cmake'; $f.tools += 'cmake', 'msvc' }
    else {
        $files = @(Get-ChildItem -LiteralPath $dir -Recurse -File -Depth 2 -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch '\\\.git\\' } | Select-Object -First 400)
        $code = @($files | Where-Object { $_.Extension -in '.rs', '.c', '.cpp', '.h', '.hpp', '.py', '.cs', '.ps1', '.bat', '.cmd' })
        if (@($code | Where-Object { $_.Extension -in '.c', '.cpp', '.h', '.hpp', '.cs' }).Count) { $f.kind = 'cmake'; $f.tools += 'msvc' }
        elseif (@($code | Where-Object { $_.Extension -eq '.py' }).Count) { $f.kind = 'python'; $f.tools += 'python' }
        elseif (-not $code.Count) { $f.kind = 'release' }
    }
    # Its start scripts (play*.ps1 and *.cmd that start a title), as the launcher offers them.
    $f.scripts = @(@(Get-ChildItem -LiteralPath $dir -File -ErrorAction SilentlyContinue) + @(Get-ChildItem -LiteralPath (Join-Path $dir 'scripts') -File -ErrorAction SilentlyContinue) | Where-Object { $_.Extension -in '.ps1', '.cmd', '.bat' -and $_.BaseName -match '(?i)^(play|start|run|launch)' } | ForEach-Object { $_.FullName.Substring($dir.Length + 1) })
    $f.recipe = @(Get-SrcRecipe $f)
    # (A toolkit's program: the package or [[bin]] its recipe builds by name, where it names one.)
    if ($f.kind -eq 'tool' -and $best -and (($f.recipe -join ' ') -match '(?:-p|--package|--bin)\s+([A-Za-z0-9_.-]+)')) {
        $want = $matches[1]
        $p = @($best.pkgs | Where-Object { $_.name -eq $want -or @($_.bins | ForEach-Object { $_.name }) -contains $want }) | Select-Object -First 1
        if ($p) { $f.package = $p.name; $f.exe = if (@($p.bins | ForEach-Object { $_.name }) -contains $want) { $want } else { (Get-SrcBin $p).name } }
    }
    # (What the recipe runs beyond cargo: so the window can say what is missing.)
    foreach ($line in $f.recipe) {
        $tool = @(Split-SrcCommand $line)[0]
        if ($line -match '^cd\s+\S+\s+&&\s+(\S+)') { $tool = $matches[1] }
        switch -Regex ($tool) {
            '^cmake$' { $f.tools += 'cmake'; if ($line -match '-G\s*"?Ninja') { $f.tools += 'ninja' } }
            '^(python3?|py)$|\.py$' { $f.tools += 'python' }
            '^pwsh$' { $f.tools += 'pwsh' }
            '^(npm|node|npx)$' { $f.tools += 'node' }
            '^dotnet$' { $f.tools += 'dotnet' }
        }
        if ($tool -match '\.(ps1|cmd|bat)$') {
            $body = Read-SrcText (Join-Path $dir ($tool -replace '^\.[\\/]', '').Replace('/', '\'))
            if ($body -match '(?im)^\s*(&\s*)?cargo(\.exe)?\s') { $f.tools += 'cargo', 'msvc' }
            if ($body -match '(?im)\bcmake\b') { $f.tools += 'cmake' }
            if ($body -match '(?im)\b(npm|npx)\b') { $f.tools += 'node' }
            if ($body -match '(?im)\bdotnet\b') { $f.tools += 'dotnet' }
            if ($body -match '(?im)\bpython3?\b|\bpy\s+-3') { $f.tools += 'python' }
        }
    }
    $f.tools = @($f.tools | Select-Object -Unique)
    # (A C/C++ project: the program its CMakeLists.txt makes, a launcher's or the project's own name first.)
    if ($f.kind -eq 'cmake') { Set-SrcCmakeProgram $f }
    $f.programs = @(Get-SrcPrograms $f)
    $script:srcSeen[$dir] = $f
    $f
}

# A command line in its pieces (what is in quotes stays one).
function Split-SrcCommand($line) { @([regex]::Matches("$line", '"([^"]*)"|''([^'']*)''|(\S+)') | ForEach-Object { if ($_.Groups[1].Success) { $_.Groups[1].Value } elseif ($_.Groups[2].Success) { $_.Groups[2].Value } else { $_.Groups[3].Value } }) }

# The code blocks of a README's sections about building or running, line by line, each with the
# folder it is run in (from the checkout on: a `cd` in the block moves the lines after it).
function Get-SrcReadmeLines($dir) {
    $readme = @('README.md', 'readme.md', 'README.MD', 'Readme.md', 'BUILD.md', 'docs\BUILD.md', 'docs\building.md') | ForEach-Object { Join-Path $dir $_ } | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
    if (-not $readme) { return @() }
    # (A command written over several lines, each but the last ending in ^, ` or \, is one line.)
    $text = (Read-SrcText $readme) -replace "`r", '' -replace '[ \t]+[\^`\\][ \t]*\n[ \t]*', ' '
    $out = @(); $fence = $false; $heading = ''; $take = $false; $at = ''
    foreach ($raw in ($text -split "`n")) {
        $line = $raw.Trim()
        if ($line -match '^(```|~~~)') { $fence = -not $fence; if ($fence) { $at = '' }; continue }
        if (-not $fence) {
            if ($raw -match '^#{1,5}\s+(.*)$') { $heading = $matches[1]; $take = $heading -match '(?i)\b(build\w*|compil\w*|from source|install\w*|how to run|quick ?start|getting started|setup|set up|usage|bauen|kompil\w*)\b|源码|编译|构建'; $at = '' }
            continue
        }
        if (-not $take) { continue }
        # (A comment at the line's end goes; so does a prompt sign before it.)
        $line = ($line -replace '\s+#\s.*$', '' -replace '^(PS [^>]*>|>|\$)\s+', '').Trim()
        if (-not $line -or $line.StartsWith('#') -or $line.StartsWith('//') -or $line.StartsWith('REM ')) { continue }
        if ($line -match '^cd\s+(?:/d\s+)?"?([^"]+?)"?\s*$') {
            $to = $matches[1].Replace('/', '\').TrimEnd('\')
            $up = if ($at) { Split-Path $at } else { '..' }
            $next = if ($to -eq '..') { $(if ($at) { $up } else { '' }) } elseif ($to -match '^\.\.\\(.+)$') { $(if ($up -and $up -ne '..') { Join-Path $up $matches[1] } elseif ($at) { $matches[1] } else { "..\$($matches[1])" }) } elseif ($at) { Join-Path $at $to } else { $to }
            # (Only a folder of the checkout: `cd <the project>` after a clone stays where it is.)
            if ($next -and -not $next.StartsWith('..') -and -not [IO.Path]::IsPathRooted($next) -and (Test-Path -LiteralPath (Join-Path $dir $next) -PathType Container)) { $at = $next } elseif ($to -eq '..' -or $next -eq '') { $at = '' }
            continue
        }
        $out += @{ line = $line; at = $at; heading = $heading }
    }
    $out
}
# A cargo line as the launcher runs it: no --offline, no --target of another system than this one.
function Repair-SrcCargo($line) {
    $p = @(Split-SrcCommand $line); $keep = @()
    for ($i = 0; $i -lt $p.Count; $i++) {
        if ($p[$i] -eq '--offline' -or $p[$i] -eq '--frozen') { if ($p[$i] -eq '--frozen' -and $keep -notcontains '--locked') { $keep += '--locked' }; continue }
        if ($p[$i] -eq '--target' -and $i + 1 -lt $p.Count) { if ($p[$i + 1] -notmatch 'windows-msvc$') { $i++; continue } }
        if ($p[$i] -match '^--target=(.+)$' -and $matches[1] -notmatch 'windows-msvc$') { continue }
        $keep += $p[$i]
    }
    $keep -join ' '
}
# How the project is built (see the head of this file), as lines of commands; a line that runs in
# a folder below the checkout begins with `cd <folder> && `.
function Get-SrcRecipe($f) {
    $dir = $f.dir
    $lines = @(); $script = $null; $cargo = @(); $python = @(); $cmake = @(); $after = @(); $shapes = @()
    foreach ($l in @(Get-SrcReadmeLines $dir)) {
        $line = $l.line
        if ($line -match '[<>|`]' -or $line -match '\$\{?[A-Za-z]' -or $line -match '\b(D|C|E):\\|/path/to|YourTitle|your[-_ ]?(game|dump|title)') { continue }
        $prefix = if ($l.at) { "cd $($l.at) && " } else { '' }
        $base = if ($l.at) { Join-Path $dir $l.at } else { $dir }
        # A build script of the project's own: by itself, or by powershell/pwsh -File, or cmd /c.
        $p = @(Split-SrcCommand $line)
        $shell = ''
        if ($p.Count -ge 2 -and $p[0] -match '^(?i)(powershell|pwsh)(\.exe)?$') {
            $shell = $p[0].ToLowerInvariant() -replace '\.exe$', ''
            $at = [array]::IndexOf(@($p | ForEach-Object { "$_".ToLowerInvariant() }), '-file')
            $p = @(if ($at -ge 0 -and $at + 1 -lt $p.Count) { $p | Select-Object -Skip ($at + 1) })
        } elseif ($p.Count -ge 3 -and $p[0] -match '^(?i)cmd(\.exe)?$' -and $p[1] -match '^(?i)/c$') { $p = @($p | Select-Object -Skip 2) }
        if ($p.Count -and $p[0] -match '^(?:\.[\\/])?([A-Za-z0-9_.\\/-]+\.(ps1|cmd|bat))$') {
            $file = $matches[1].Replace('/', '\')
            if ((Split-Path $file -Leaf) -match '(?i)(^|[-_.])build|build([-_.]|$)|^make' -and (Test-Path -LiteralPath (Join-Path $base $file) -PathType Leaf)) {
                $rest = @($p | Select-Object -Skip 1) -join ' '
                $s = "$prefix$(if ($shell -eq 'pwsh') { 'pwsh -NoProfile -File ' })$file$(if ($rest) { " $rest" })"
                # (The first build command of the README a script: it alone. One after cargo's: behind it.)
                if (-not $cargo.Count -and -not $script) { $script = $s } elseif ($cargo.Count -and $after -notcontains $s) { $after += $s }
            }
            continue
        }
        if ($line -match '^cargo\s+build(\s+[A-Za-z0-9_./\\=:,+-]+)*$') {
            # (One build per folder and package: a later section's other build of the same, the
            # upstream's in a fork's README, is not run as well.)
            $c = "$prefix$(Repair-SrcCargo $line)"
            $shape = "$prefix|" + (@([regex]::Matches($line, '(?:-p|--package|--bin)\s+([A-Za-z0-9_.-]+)') | ForEach-Object { $_.Groups[1].Value } | Sort-Object) -join ',') + "|$($line -match '--workspace')"
            if ($cargo -notcontains $c -and $shapes -notcontains $shape) { $cargo += $c; $shapes += $shape }
            continue
        }
        if ($line -match '^(python3?|py)(\s+-3)?\s+(-I\s+)?([A-Za-z0-9_./\\-]+\.py)((\s+[A-Za-z0-9_./\\=:,-]+)*)$') {
            $file = $matches[4].Replace('/', '\')
            if ((Split-Path $file -Leaf) -match '^(build|setup|install|init|prepare|bootstrap|fetch|make)' -and (Test-Path -LiteralPath (Join-Path $base $file))) { $python += "${prefix}python $file$($matches[5])" }
            continue
        }
        if ($line -match '^cmake\s' -and $line -notmatch '(?i)toolchain-clang|xwin') { $cmake += "$prefix$line" }
    }
    # (A script of its own goes before cargo: it does what cargo alone does not.)
    if ($script) { return @($script) }
    if ($f.kind -in 'rust', 'tool') {
        $wsRel = if ($f.ws -and $f.ws.Length -gt $dir.Length) { $f.ws.Substring($dir.Length + 1) } else { '' }
        # (Whether the README's lines build the runtime's workspace: one of them runs in its folder.)
        $builds = @($cargo | Where-Object { $at = if ($_ -match '^cd\s+(\S+)\s+&&') { $matches[1] } else { '' }; $at -eq $wsRel })
        if ($cargo.Count -and -not $builds.Count -and $f.kind -eq 'rust') { $cargo += "$(if ($wsRel) { "cd $wsRel && " })cargo $((Get-SrcBuildArgs $f) -join ' ')" }
        # (A runtime's workspace with a line of the README that builds the whole workspace or only
        # another package of it: the runtime's package is built as well.)
        elseif ($builds.Count -and $f.kind -eq 'rust' -and $f.package -and -not @($builds | Where-Object { $_ -match "(\s-p\s+|\s--package\s+|\s--bin\s+)($([regex]::Escape($f.package))|$([regex]::Escape($f.exe)))(\s|$)" -or $_ -notmatch '\s(-p|--package|--bin|--workspace)\s' }).Count) { $cargo += "$(if ($wsRel) { "cd $wsRel && " })cargo $((Get-SrcBuildArgs $f) -join ' ')" }
        if (-not $cargo.Count) { $cargo = @("$(if ($wsRel) { "cd $wsRel && " })cargo $((Get-SrcBuildArgs $f) -join ' ')") }
        return @(@($cargo | Select-Object -First 3) + @($after | Select-Object -First 2) + @($python | Select-Object -First 2))
    }
    if ($f.kind -eq 'cmake') {
        # (Its own build script at the top or in tools\ or scripts\, else CMake's two steps.)
        $own = @('build.cmd', 'build.bat', 'build.ps1', 'tools\build.ps1', 'tools\build.cmd', 'scripts\build.ps1', 'scripts\build.cmd', 'scripts\build-windows.bat', 'scripts\build-windows.cmd', 'src\build.bat') | Where-Object { Test-Path -LiteralPath (Join-Path $dir $_) -PathType Leaf } | Select-Object -First 1
        if ($own) { return @($own) }
        if ($cmake.Count) { return @($cmake | Select-Object -First 3) }
        if (Test-Path -LiteralPath (Join-Path $dir 'CMakeLists.txt')) { return @('cmake -S . -B build -DCMAKE_BUILD_TYPE=Release', 'cmake --build build --config Release') }
        return @()
    }
    if ($f.kind -eq 'python') { return @($python | Select-Object -First 3) }
    @()
}
# What cargo is given for the runtime's workspace where nothing says it otherwise: the build its
# start script takes (target\release or target\diag), else the diagnostics build where the project
# has that profile, else the release build; the runtime's package, and its diagnostics feature
# with the diagnostics build.
function Get-SrcBuildArgs($f) {
    $ws = $f.ws
    $profile = ''
    foreach ($name in 'play-nvidia', 'play') {
        $file = Join-Path $ws "scripts\$name.ps1"
        if (-not (Test-Path -LiteralPath $file)) { continue }
        $raw = Read-SrcText $file
        if ($raw -match '(?m)^\s*&\s*"\$PSScriptRoot\\([A-Za-z0-9_.-]+\.ps1)"\s+@args\s*$' -and (Test-Path -LiteralPath (Join-Path $ws "scripts\$($matches[1])"))) { $raw = Read-SrcText (Join-Path $ws "scripts\$($matches[1])") }
        if ($raw -match "\[string\]\s*\`$Build\s*=\s*'(diag|release)'") { $profile = $matches[1] }
        break
    }
    # (larp's family: its README and its packages take the release build.)
    if (-not $profile -and ($f.package -eq 'larp' -or (Test-Path -LiteralPath (Join-Path $ws 'apps\larp')))) { $profile = 'release' }
    if (-not $profile) { $profile = if ($f.profiles -contains 'diag') { 'diag' } else { 'release' } }
    $a = @('build')
    if ($profile -eq 'diag' -and $f.profiles -contains 'diag') { $a += '--profile', 'diag' } else { $a += '--release'; $profile = 'release' }
    if (Test-Path -LiteralPath (Join-Path $ws 'Cargo.lock')) { $a += '--locked' }
    if ($f.package) {
        $a += '-p', $f.package
        if ($profile -eq 'diag' -and $f.features -contains 'diagnostics') { $a += '--features', 'diagnostics' }
    }
    $f.profile = $profile
    $a
}
# The program of a CMake project: of the add_executable() targets of its CMakeLists.txt files (not
# tests, samples or tools), the one named like the project or a launcher, else the first; where it
# lands: the build folder of its recipe (-B), with Release\ under it for Visual Studio's generator,
# and the folder CMAKE_RUNTIME_OUTPUT_DIRECTORY names there.
function Set-SrcCmakeProgram($f) {
    $lists = @(Get-ChildItem -LiteralPath $f.dir -Filter 'CMakeLists.txt' -File -Recurse -Depth 3 -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch '\\(third_party|3rdparty|external|extern|vendor|deps|tests?|samples?|examples?|build)\\' } | Select-Object -First 40)
    $names = @(); $sub = ''
    foreach ($l in $lists) {
        $t = Read-SrcText $l.FullName
        foreach ($m in [regex]::Matches($t, '(?im)^\s*add_executable\s*\(\s*([A-Za-z0-9_.-]+)')) { $n = $m.Groups[1].Value; if ($n -notmatch '(?i)test|bench|sample|example|demo|probe|tool' -and $names -notcontains $n) { $names += $n } }
        if (-not $sub -and $t -match '(?i)CMAKE_RUNTIME_OUTPUT_DIRECTORY\s+"?\$\{(?:CMAKE_BINARY_DIR|PROJECT_BINARY_DIR|CMAKE_CURRENT_BINARY_DIR)\}/([A-Za-z0-9_./-]+)') { $sub = $matches[1].Replace('/', '\').TrimEnd('\') }
    }
    if (-not $names.Count) { return }
    $leaf = (Split-Path $f.dir -Leaf) -replace '^[^_]+_', ''
    $pick = @($names | Where-Object { $_ -match '(?i)launcher' -or $leaf -match [regex]::Escape($_) -or $_ -match [regex]::Escape($leaf) }) + $names | Select-Object -First 1
    $f.exe = $pick
    $line = ($f.recipe -join ' ; ')
    $build = if ($line -cmatch '(?:^|\s)-B\s*"?([A-Za-z0-9_.\\/-]+)') { $matches[1].Replace('/', '\').TrimEnd('\') } else { 'build' }
    $multi = $line -notmatch '-G\s*"?Ninja|-G\s*"?Unix|--preset'
    $first = (@($build, $sub, $(if ($multi) { 'Release' })) | Where-Object { $_ }) -join '\'
    $second = (@($build, $sub) | Where-Object { $_ }) -join '\'
    $f.cmakeOut = @(@((Join-Path $f.dir $first), (Join-Path $f.dir $second)) | Select-Object -Unique)
}
# Where the program will be once built, most likely first: by the recipe's profile and folders.
function Get-SrcPrograms($f) {
    if ($f.kind -eq 'cmake' -and $f.exe) { return @($f.cmakeOut | ForEach-Object { Join-Path $_ "$($f.exe).exe" }) }
    if (-not $f.exe -or $f.kind -notin 'rust', 'tool') { return @() }
    $ws = if ($f.ws) { $f.ws } else { $f.dir }
    $list = @()
    foreach ($line in $f.recipe) {
        $at = if ($line -match '^cd\s+(\S+)\s+&&\s+(.*)$') { Join-Path $f.dir $matches[1] } else { $f.dir }
        if ($line -match '(^|&&\s+)cargo\s') {
            $p = if ($line -match '--profile\s+([A-Za-z0-9_-]+)') { $matches[1] } elseif ($line -match '--release') { 'release' } else { 'debug' }
            if ($line -match '--target-dir\s+(\S+)') { $list += Join-Path (Join-Path $at $matches[1].Replace('/', '\')) "$p\$($f.exe).exe" }
            $list += Join-Path $at "target\$p\$($f.exe).exe"
        }
    }
    foreach ($p in 'release', 'diag', 'debug') { $list += Join-Path $ws "target\$p\$($f.exe).exe" }
    @($list | Where-Object { $_.StartsWith($ws, [StringComparison]::OrdinalIgnoreCase) -or $_.StartsWith($f.dir, [StringComparison]::OrdinalIgnoreCase) } | Select-Object -Unique)
}
# The program of a checkout that is there now: one of the places above, else one of the
# program's name in a build's folder anywhere in the checkout (a script that builds into a
# folder of its own: build\cargo-<cpu>\release, target\dist\dist, a package's bin\), newest first.
function Find-SrcProgram($dir) {
    $f = Get-SrcFacts $dir
    if (-not $f -or -not $f.exe) { return $null }
    # (A package a build script made, its program in bin\ beside its start scripts, goes first.)
    $made = @(Get-ChildItem -LiteralPath $dir -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName "bin\$($f.exe).exe") -PathType Leaf } | Where-Object { @('series-x.cmd', 'series-s.cmd', 'configure.cmd', 'options.ini' | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName $_) }).Count } | ForEach-Object { Join-Path $_.FullName "bin\$($f.exe).exe" })
    if ($made.Count) { return $made[0] }
    foreach ($p in $f.programs) { if (Test-Path -LiteralPath $p -PathType Leaf) { return $p } }
    $hits = @()
    foreach ($root in @(@($f.dir, $f.ws) | Where-Object { $_ } | Select-Object -Unique)) {
        foreach ($sub in 'target', 'build') {
            $base = Join-Path $root $sub
            if (-not (Test-Path -LiteralPath $base -PathType Container)) { continue }
            $hits += @(Get-ChildItem -LiteralPath $base -Filter "$($f.exe).exe" -File -Recurse -Depth 3 -ErrorAction SilentlyContinue | Where-Object { $_.Directory.Name -notin 'deps', 'build', 'examples', 'incremental' })
        }
    }
    $hit = @($hits | Sort-Object LastWriteTimeUtc -Descending | Select-Object -First 1)
    if ($hit.Count) { $hit[0].FullName } else { $null }
}

# ---- The names of its switches ----
# The usual switches by what follows the prefix: of the upstream's family and of larp's.
$script:srcCore = @('OUTPUT', 'DLSS', 'DLSS_MODE', 'FRAMEGEN', 'PANEL', 'DATA_DIR', 'CACHE_DIR', 'GAME_DIR', 'BVH_BUILDER', 'HW_RT', 'WINDOW_MAX', 'RENDER_SCALE', 'UPSCALER', 'FRAME_INTERVAL_MS', 'AMBIENT', 'LOG', 'ADAPTER',
    'RESOLUTION', 'FRAME_RATE', 'UPSCALER_SCALE', 'FRAME_GENERATION', 'PERF_OVERLAY', 'DISPLAY_MODE', 'DLSS_PATH', 'FSR_PATH', 'SKIP_INTRO', 'D3D12_ADAPTER', 'FULLSCREEN')
# Every name of the runtime's source that is a switch's (PREFIX_NAME in quotes), how often, and
# where it stands first; the prefix most of the usual switches have; and of larp's family the
# prefix its switches are read by. The source text is kept for the names' look-ups (Test-Word).
function Get-SrcNames($dir) {
    $f = Get-SrcFacts $dir
    if (-not $f -or $f.kind -in 'none', 'release') { return $null }
    $seen = $script:srcNamesSeen[$f.dir]
    if ($seen -and $seen.stamp -eq $f.stamp) { return $seen }
    # (A Rust runtime: the .rs files of its workspace. A C/C++ or Python project: its sources, where
    # only the names it reads from its environment (getenv and the like) count.)
    $rust = [bool]$f.ws
    $base = if ($rust) { $f.ws } else { $f.dir }
    $files = if ($rust) { @(foreach ($sub in 'apps', 'crates', 'src', 'runtime', 'engine') { $d = Join-Path $f.ws $sub; if (Test-Path -LiteralPath $d -PathType Container) { Get-ChildItem -LiteralPath $d -Filter '*.rs' -File -Recurse -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch '\\(target|tests|benches|examples)\\' } } }) }
        else { @(Get-ChildItem -LiteralPath $f.dir -File -Recurse -Depth 5 -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.c', '.cc', '.cpp', '.cxx', '.h', '.hpp', '.cs', '.py' -and $_.Length -lt 2MB -and $_.FullName.Substring($f.dir.Length) -notmatch '\\(\.git|build|out|third_party|3rdparty|external|extern|vendor|deps|tests?)\\' } | Select-Object -First 3000) }
    $pattern = if ($rust) { '"([A-Z][A-Z0-9]{1,15})_([A-Z0-9][A-Z0-9_]{1,48})"' } else { '(?:getenv|_wgetenv|GetEnvironmentVariable[AW]?|_dupenv_s|_wdupenv_s|getenv_s|environ\.get|environ\[|env_flag|env_int|env_str|env_bool|env_u32|env_f32)\s*\(?[^"\r\n]{0,40}L?"([A-Z][A-Z0-9]{1,15})_([A-Z0-9][A-Z0-9_]{1,48})"' }
    $sb = New-Object Text.StringBuilder
    $where = @{}; $count = @{}
    foreach ($file in $files) {
        $t = Read-SrcText $file.FullName
        if (-not $t) { continue }
        [void]$sb.Append($t).Append("`n")
        foreach ($m in [regex]::Matches($t, $pattern)) {
            $name = "$($m.Groups[1].Value)_$($m.Groups[2].Value)"
            if ($name.EndsWith('_')) { continue }
            $count[$name] = [int]$count[$name] + 1
            if (-not $where.ContainsKey($name)) { $where[$name] = $file.FullName.Substring($base.Length + 1) }
        }
    }
    $text = $sb.ToString()
    # The prefix with most of the usual switches; of a tie, the one with more names in all.
    $by = @{}
    foreach ($name in $count.Keys) { $p, $rest = $name -split '_', 2; if (-not $by.ContainsKey($p)) { $by[$p] = @{ core = 0; all = 0 } }; $by[$p].all++; if ($script:srcCore -contains $rest) { $by[$p].core++ } }
    $prefix = ''; $best = -1
    foreach ($p in $by.Keys) { $s = $by[$p].core * 1000 + $by[$p].all; if ($by[$p].core -ge 3 -and $s -gt $best) { $best = $s; $prefix = $p } }
    # (None with the usual switches, as a toolkit of its own has: the one with most names, four at least.)
    # (The one its program or package is named by goes first.)
    $own = @("$($f.exe)", "$($f.package)", (Split-Path $f.dir -Leaf) -replace '^[^_]+_', '') | Where-Object { $_ } | ForEach-Object { ($_ -replace '[^A-Za-z0-9]', '').ToUpperInvariant() }
    if (-not $prefix) { foreach ($p in $by.Keys) { if ($by[$p].all -ge 4 -and @($own | Where-Object { $_.StartsWith($p) -or $p.StartsWith($_) }).Count -and $by[$p].all -gt $best) { $best = $by[$p].all; $prefix = $p } } }
    if (-not $prefix) { foreach ($p in $by.Keys) { if ($p -notin 'CARGO', 'RUST', 'CMAKE', 'WINDOWS', 'PATH', 'HOME', 'USER', 'LOCALAPPDATA', 'APPDATA', 'PROGRAM', 'SYSTEM', 'TEMP', 'TMP', 'GITHUB', 'CI', 'RUNNER' -and $by[$p].all -ge 4 -and $by[$p].all -gt $best) { $best = $by[$p].all; $prefix = $p } } }
    # (Its style: larp's (RESOLUTION, UPSCALER_SCALE, FRAME_GENERATION ...) or the upstream's
    # (OUTPUT, DLSS_MODE, FRAMEGEN ...), by which of them its prefix has more of.)
    $larpish = @('RESOLUTION', 'UPSCALER_SCALE', 'FRAME_GENERATION', 'PERF_OVERLAY', 'FRAME_RATE', 'DISPLAY_MODE' | Where-Object { $count.ContainsKey("${prefix}_$_") }).Count
    $victoryish = @('OUTPUT', 'DLSS_MODE', 'FRAMEGEN', 'BVH_BUILDER', 'WINDOW_MAX', 'PANEL' | Where-Object { $count.ContainsKey("${prefix}_$_") }).Count
    $style = if (-not $prefix -or $by[$prefix].core -lt 3) { '' } elseif ($larpish -ge 2 -and $larpish -ge $victoryish) { 'larp' } else { 'victory' }
    # The prefixes its switches are read by: its own, and those of its family it has many names of.
    $prefixes = @($prefix) + @($by.Keys | Where-Object { $_ -ne $prefix -and $_ -in 'VICTORY', 'LARP', 'DARNER', 'PALMLINE' -and $by[$_].all -ge 8 }) | Where-Object { $_ }
    # (The family, as it is said: larp's by its switches; Darner's where its crates or its prefix
    # are Darner's or its README speaks of it often; else the upstream's.)
    $darner = $prefix -eq 'DARNER' -or (Test-Path -LiteralPath (Join-Path $base 'crates\darner-core')) -or ([regex]::Matches((Read-SrcText (Join-Path $f.dir 'README.md')), '(?i)darner').Count -ge 7)
    $family = if ($style -eq 'larp') { 'larp' } elseif ($darner) { 'darner' } elseif ($style) { 'victory' } else { '' }
    $seen = @{ stamp = $f.stamp; text = $text; count = $count; where = $where; prefix = $prefix; prefixes = @($prefixes); style = $style; family = $family }
    $script:srcNamesSeen[$f.dir] = $seen
    $seen
}

# What a project's documents say of its switches: each name's first row in a table of them
# (`NAME` | values | default | what it does), else the first line it is named in.
function Get-SrcDocs($dir, $prefixes) {
    $said = @{}
    if (-not @($prefixes).Count) { return $said }
    $pattern = '`((?:' + (@($prefixes | ForEach-Object { [regex]::Escape($_) }) -join '|') + ')_[A-Z0-9_]+)'
    $md = @(Get-ChildItem -LiteralPath $dir -Filter '*.md' -File -ErrorAction SilentlyContinue) + @(Get-ChildItem -LiteralPath (Join-Path $dir 'docs') -Filter '*.md' -File -Recurse -Depth 2 -ErrorAction SilentlyContinue)
    foreach ($file in $md) {
        foreach ($line in ((Read-SrcText $file.FullName) -split "`n")) {
            if ($line -notmatch $pattern) { continue }
            $clean = { param($s) ($s -replace '`', '' -replace '\*\*', '' -replace '(?<![\w*])\*(?=\S)([^*]+?)(?<=\S)\*(?![\w*])', '$1' -replace '\[([^\]]*)\]\([^)]*\)', '$1').Trim() }
            if ($line.TrimStart().StartsWith('|')) {
                $cells = @($line.Trim().Trim('|') -split '\s*\|\s*')
                $names = @([regex]::Matches($cells[0], $pattern) | ForEach-Object { $_.Groups[1].Value })
                foreach ($n in $names) {
                    if ($said.ContainsKey($n) -and $said[$n].table) { continue }
                    $row = @{ table = $true; values = ''; default = ''; about = '' }
                    if ($cells.Count -ge 4) { $row.values = & $clean $cells[1]; $row.default = & $clean $cells[2]; $row.about = & $clean (($cells | Select-Object -Skip 3) -join ' ') }
                    elseif ($cells.Count -eq 3) { $row.default = & $clean $cells[1]; $row.about = & $clean $cells[2] }
                    elseif ($cells.Count -eq 2) { $row.about = & $clean $cells[1] }
                    $said[$n] = $row
                }
            } else {
                foreach ($m in [regex]::Matches($line, $pattern)) {
                    $n = $m.Groups[1].Value
                    if ($said.ContainsKey($n)) { continue }
                    $about = & $clean ($line -replace '^\s*[-*>]\s*', '')
                    if ($about.Length -gt 300) { $about = $about.Substring(0, 299) + '…' }
                    $said[$n] = @{ table = $false; values = ''; default = ''; about = $about }
                }
            }
        }
    }
    $said
}
# A switch's group, by the words in its name.
function Get-SrcGroup($name) {
    $n = "$name".Substring("$name".IndexOf('_') + 1)
    switch -Regex ($n) {
        '(^|_)(DIR|PATH|FILE|HOME)$' { return 'paths' }
        'FRAMEGEN|FRAME_GEN|(^|_)FG(_|$)|MFG|STREAMLINE|REFLEX|INTERPOL' { return 'framegen' }
        'DLSS|FSR|XESS|UPSCAL|DITTO|SHARPEN|(^|_)NIS(_|$)|FFX|FIDELITY' { return 'upscaler' }
        'FPS|FRAME_RATE|FRAME_INTERVAL|FRAME_CAP|VSYNC|PACE|PACING' { return 'framerate' }
        'OUTPUT|RESOLUTION|WINDOW|DISPLAY|FULLSCREEN|BORDERLESS|HDR|REFRESH|PRESENT|HUD|RENDER_SCALE|MONITOR' { return 'display' }
        '(^|_)RT(_|$)|BVH|RAY|AMBIENT|PROBE|LIGHT|SHADOW|REFLECT|GI(_|$)' { return 'raytracing' }
        'MOUSE|PAD|KEY|CONTROL|WHEEL|SENS|DUALSENSE|DUALSHOCK|GAMEPAD|INPUT|BIND|CURSOR|VIBRAT|RUMBLE' { return 'input' }
        'AUDIO|SOUND|XMA|VOLUME|MUSIC' { return 'audio' }
        'VRAM|BUDGET|MEMORY|HEAP|RESIDENC|ALIAS|PRELOAD|STREAM|POOL|EVICT|CACHE|TRIM|_MB$|_GB$' { return 'memory' }
        'THREAD|CORE|PRIORITY|AFFINITY|CPU|JOBS|WORKER' { return 'cpu' }
        'LOG|TRACE|DEBUG|DUMP|CAPTURE|AFTERMATH|TRACY|PANEL|OVERLAY|STATS|PROFILE|TIMING|DIAG|VALIDAT|BENCH' { return 'debug' }
        'ADAPTER|D3D12|AGILITY|GPU|ASYNC|QUEUE|WAVE|DXIL|SHADER|PIPELINE|PSO|DESCRIPTOR|BARRIER|COMPUTE' { return 'gpu' }
        'LANGUAGE|SKIP|INTRO|MOVIE|SAVE|TRAINER|MOD|CHEAT' { return 'game' }
    }
    'other'
}
# The settings tables of larp's family: each setting with its switch (env: Some("NAME")), its
# label, what it does and its choices.
function Get-SrcTables($text) {
    $said = @{}
    foreach ($m in [regex]::Matches($text, '(?s)Setting\s*\{(.{0,4000}?)env:\s*Some\("([A-Z][A-Z0-9_]+)"\)')) {
        $body = $m.Groups[1].Value
        $at = $body.LastIndexOf('Setting {'); if ($at -ge 0) { $body = $body.Substring($at) }
        $row = @{ label = ''; about = ''; values = @() }
        if ($body -match 'label:\s*"((?:[^"\\]|\\.)*)"') { $row.label = $matches[1] }
        if ($body -match '(?s)about:\s*"((?:[^"\\]|\\.)*)"') { $row.about = ($matches[1] -replace '\\\r?\n\s*', ' ' -replace '\\"', '"') }
        if ($body -match '(?s)choices:\s*&\[(.*?)\]\s*,') { $row.values = @([regex]::Matches($matches[1], '\bc\("([^"]*)"') | ForEach-Object { $_.Groups[1].Value }) }
        $said[$m.Groups[2].Value] = $row
    }
    $said
}

# All its options: every switch its source names (by the prefixes it reads them by), the flags of
# its start command, and its start script's parameters; each with kind (env, cli, script), name,
# group, what it does, its values and its default where something says so.
function Get-SrcOptions($dir) {
    $f = Get-SrcFacts $dir
    if (-not $f) { return @() }
    $list = New-Object Collections.Generic.List[object]
    $n = Get-SrcNames $dir
    if ($n -and $n.prefix) {
        $docs = Get-SrcDocs $f.dir $n.prefixes
        $tables = Get-SrcTables $n.text
        foreach ($name in @($n.count.Keys | Where-Object { $p = ($_ -split '_', 2)[0]; $n.prefixes -contains $p } | Sort-Object)) {
            $d = $docs[$name]; $t = $tables[$name]
            $about = if ($t -and $t.about) { $t.about } elseif ($d) { $d.about } else { '' }
            $values = if ($t -and $t.values.Count) { $t.values -join ' | ' } elseif ($d) { $d.values } else { '' }
            $list.Add(@{ kind = 'env'; name = $name; group = Get-SrcGroup $name; label = $(if ($t) { $t.label } else { '' }); about = $about; values = $values; default = $(if ($d) { $d.default } else { '' }); at = $n.where[$name]; uses = $n.count[$name] })
        }
    }
    foreach ($fl in $f.flags) {
        if (-not $fl.long -or $fl.long -in '--help', '--version') { continue }
        $list.Add(@{ kind = 'cli'; name = $fl.long; group = 'start'; label = ''; about = $fl.doc; values = $(if ($fl.type -eq 'bool') { '' } else { $fl.values -join ' | ' }); default = $fl.default; flag = ($fl.type -eq 'bool'); at = "$($f.verb)"; uses = 1 })
    }
    $list
}

# ---- What a fork's own start script gives its program ----
# The launcher starts a fork's program itself (Set-Runtime); what the fork's start script would have
# given it besides the window's settings (the folder of NVIDIA's Streamline files, of AMD's
# FidelityFX files, a setting the script always sets) is read here from the script's text, never
# run: assignments `$env:NAME = ...`, `$settings.NAME = ...`, `$x['NAME'] = ...`, the keys of
# `@{ NAME = ... }`, `[Environment]::SetEnvironmentVariable('NAME', ...)`, and `set NAME=...` in a
# .cmd. A value is worked out from what the script writes: text, `$PSScriptRoot`, variables it sets
# so, `Join-Path`, `Split-Path`, `Resolve-Path`, `[IO.Path]::Combine`, `(…).Path`; where it picks one
# of several places (an `if`, a list it filters), each of them in turn. A place is taken only where
# it is there on this PC; a value that is no place only where the script sets it whatever it is
# started with (not inside an `if`, a loop or a function). Only names of the fork's own prefix.
$script:srcEnvReads = @{ LOCALAPPDATA = 1; APPDATA = 1; USERPROFILE = 1; ProgramData = 1; ProgramFiles = 1 }
function Get-SrcValue($n, $vars) {
    if ($null -eq $n) { return $null }
    if ($n -is [Management.Automation.Language.PipelineAst]) { if ($n.PipelineElements.Count -ne 1) { return $null }; return Get-SrcValue $n.PipelineElements[0] $vars }
    if ($n -is [Management.Automation.Language.CommandExpressionAst]) { return Get-SrcValue $n.Expression $vars }
    if ($n -is [Management.Automation.Language.ParenExpressionAst]) { return Get-SrcValue $n.Pipeline $vars }
    if ($n -is [Management.Automation.Language.SubExpressionAst]) { $s = @($n.SubExpression.Statements); if ($s.Count -ne 1) { return $null }; return Get-SrcValue $s[0] $vars }
    if ($n -is [Management.Automation.Language.ConvertExpressionAst]) { return Get-SrcValue $n.Child $vars }
    if ($n -is [Management.Automation.Language.StringConstantExpressionAst]) { return $n.Value }
    if ($n -is [Management.Automation.Language.ConstantExpressionAst]) { return "$($n.Value)" }
    if ($n -is [Management.Automation.Language.ExpandableStringExpressionAst]) {
        $text = $n.Extent.Text
        if ($text.Length -lt 2 -or $text.StartsWith('@')) { return $null }
        $text = $text.Substring(1, $text.Length - 2)
        foreach ($inner in @($n.NestedExpressions | Sort-Object { $_.Extent.StartOffset } -Descending)) {
            $v = Get-SrcValue $inner $vars
            if ($null -eq $v) { return $null }
            $at = $inner.Extent.StartOffset - $n.Extent.StartOffset - 1
            $text = $text.Substring(0, $at) + $v + $text.Substring($at + $inner.Extent.Text.Length)
        }
        return $text.Replace('`$', '$')
    }
    if ($n -is [Management.Automation.Language.VariableExpressionAst]) {
        $p = $n.VariablePath
        if ($p.IsDriveQualified) {
            if ($p.DriveName -ne 'env') { return $null }
            $name = $p.UserPath.Substring(4)
            if ($script:srcEnvReads.ContainsKey($name)) { return [Environment]::GetEnvironmentVariable($name) }
            return $null
        }
        $name = $p.UserPath
        if ($name -eq 'PSScriptRoot') { return $vars['PSScriptRoot'] }
        $c = @($vars[$name])
        if (-not $c.Count) { return $null }
        $there = @($c | Where-Object { [IO.Path]::IsPathRooted("$_") -and (Test-Path -LiteralPath "$_") })
        if ($there.Count) { return $there[0] }
        return $c[0]
    }
    if ($n -is [Management.Automation.Language.MemberExpressionAst] -and -not ($n -is [Management.Automation.Language.InvokeMemberExpressionAst]) -and -not $n.Static) {
        if ("$($n.Member)" -in 'Path', 'ProviderPath', 'FullName') { return Get-SrcValue $n.Expression $vars }
        return $null
    }
    if ($n -is [Management.Automation.Language.InvokeMemberExpressionAst] -and $n.Static -and "$($n.Expression)" -match '^\[(System\.)?IO\.Path\]$') {
        $args1 = @($n.Arguments | ForEach-Object { Get-SrcValue $_ $vars })
        if (@($args1 | Where-Object { $null -eq $_ }).Count -or -not $args1.Count) { return $null }
        if ("$($n.Member)" -eq 'Combine') { $r = $args1[0]; foreach ($x in @($args1 | Select-Object -Skip 1)) { $r = Join-SrcPath $r $x }; return $r }
        if ("$($n.Member)" -eq 'GetFullPath') { return $args1[0] }
        if ("$($n.Member)" -eq 'GetDirectoryName') { return [IO.Path]::GetDirectoryName("$($args1[0])") }
        return $null
    }
    if ($n -is [Management.Automation.Language.CommandAst]) {
        $cmd = $n.GetCommandName()
        $named = @{}; $pos = @(); $flags = @(); $want = ''
        foreach ($el in @($n.CommandElements | Select-Object -Skip 1)) {
            if ($el -is [Management.Automation.Language.CommandParameterAst]) {
                $pn = $el.ParameterName
                if ($el.Argument) { $named[$pn] = Get-SrcValue $el.Argument $vars } else { $flags += $pn; $want = $pn }
                continue
            }
            if ($want -and $want -notin 'Parent', 'Leaf', 'Resolve', 'Qualifier', 'NoQualifier', 'IsAbsolute') { $named[$want] = Get-SrcValue $el $vars; $want = ''; continue }
            $want = ''
            $pos += , (Get-SrcValue $el $vars)
        }
        $first = { param($keys) foreach ($k in $keys) { foreach ($nk in $named.Keys) { if ($k.StartsWith("$nk", [StringComparison]::OrdinalIgnoreCase)) { return $named[$nk] } } }; $null }
        if ($cmd -eq 'Join-Path') {
            $base = & $first @('Path', 'LiteralPath'); $rest = @(& $first @('ChildPath'))
            $parts = @($(if ($null -ne $base) { $base }) + @($pos) + @($rest | Where-Object { $null -ne $_ }))
            if ($null -eq $base -and $pos.Count -lt 2 -and -not $rest.Count) { return $null }
            if (@($parts | Where-Object { $null -eq $_ }).Count -or $parts.Count -lt 2) { return $null }
            $r = $parts[0]; foreach ($x in @($parts | Select-Object -Skip 1)) { $r = Join-SrcPath $r $x }; return $r
        }
        if ($cmd -eq 'Split-Path') {
            $v = & $first @('Path', 'LiteralPath'); if ($null -eq $v -and $pos.Count) { $v = $pos[0] }
            if ($null -eq $v) { return $null }
            if ($flags -contains 'Leaf') { return [IO.Path]::GetFileName("$v".TrimEnd('\', '/')) }
            return [IO.Path]::GetDirectoryName("$v".TrimEnd('\', '/'))
        }
        if ($cmd -in 'Resolve-Path', 'Convert-Path', 'Get-Item') {
            $v = & $first @('LiteralPath', 'Path'); if ($null -eq $v -and $pos.Count) { $v = $pos[0] }
            return $v
        }
        return $null
    }
    $null
}
function Join-SrcPath($a, $b) {
    if ($null -eq $a -or $null -eq $b) { return $null }
    $b = "$b".Replace('/', '\')
    if ([IO.Path]::IsPathRooted($b) -and $b -match '^[A-Za-z]:') { return $b }
    "$a".TrimEnd('\', '/') + '\' + $b.TrimStart('\')
}
# The values an assignment may give: its own where it says one, else each place written in it.
function Get-SrcCandidates($n, $vars) {
    $one = Get-SrcValue $n $vars
    if ($null -ne $one) { return , @($one) }
    $out = @()
    $kinds = { param($x) $x -is [Management.Automation.Language.CommandAst] -or $x -is [Management.Automation.Language.VariableExpressionAst] -or $x -is [Management.Automation.Language.ExpandableStringExpressionAst] -or $x -is [Management.Automation.Language.StringConstantExpressionAst] -or $x -is [Management.Automation.Language.InvokeMemberExpressionAst] }
    foreach ($x in @($n.FindAll({ param($x) & $kinds $x }, $true))) {
        # (Only the outermost of a nesting: its parts are taken with it.)
        $up = $x.Parent; $inner = $false
        while ($up -and $up -ne $n) { if (& $kinds $up) { $inner = $true; break }; $up = $up.Parent }
        if ($inner) { continue }
        $v = Get-SrcValue $x $vars
        if ($null -ne $v -and [IO.Path]::IsPathRooted("$v") -and "$v" -match '^[A-Za-z]:\\|^\\\\') { $out += [IO.Path]::GetFullPath("$v") }
    }
    , @($out | Select-Object -Unique)
}
# Whether a statement runs whatever the script is started with: not in an if, a switch, a loop,
# a try, a function or a block given to a command.
function Test-SrcAlways($n) {
    $up = $n.Parent
    while ($up) {
        if ($up -is [Management.Automation.Language.IfStatementAst] -or $up -is [Management.Automation.Language.SwitchStatementAst] -or $up -is [Management.Automation.Language.LoopStatementAst] -or $up -is [Management.Automation.Language.TryStatementAst] -or $up -is [Management.Automation.Language.FunctionDefinitionAst] -or $up -is [Management.Automation.Language.TrapStatementAst] -or $up -is [Management.Automation.Language.ScriptBlockExpressionAst] -or $up -is [Management.Automation.Language.BinaryExpressionAst]) { return $false }
        $up = $up.Parent
    }
    $true
}
# What the scripts `$files` give the program, by name: a place that is there, or a value that is no
# place and is set always. `$prefixes`: the names' prefixes taken; `$skip`: names the launcher decides.
# `$others`: the fork's other start scripts, of which only places are taken (their values are of
# other ways to start it).
function Get-SrcStartEnv($files, $prefixes, $skip = @(), $others = @()) {
    $out = [ordered]@{}
    $ok = { param($name) "$name" -cmatch '^[A-Z][A-Z0-9]*_[A-Z0-9_]+$' -and @($prefixes | Where-Object { "$name".StartsWith("$($_)_") }).Count -and $skip -notcontains "$name" }
    $placesOnly = $false
    $put = {
        param($name, $cands, $always)
        if ($out.Contains($name)) { return }
        if ($placesOnly) { $always = $false }
        $places = @($cands | Where-Object { [IO.Path]::IsPathRooted("$_") -and "$_" -match '^[A-Za-z]:\\|^\\\\' })
        $there = @($places | Where-Object { Test-Path -LiteralPath "$_" })
        if ($there.Count) { $out[$name] = "$($there[0])".TrimEnd('\'); return }
        if ($places.Count) { return }
        $plain = @($cands | Where-Object { $null -ne $_ -and "$_" -match '^[A-Za-z0-9._,:+-]{1,64}$' -and "$_" -notmatch '[\\/]' })
        if ($always -and $plain.Count -eq 1 -and @($cands).Count -eq 1) { $out[$name] = "$($plain[0])" }
    }
    $mainFiles = @($files | Where-Object { $_ })
    foreach ($file in @(@($mainFiles) + @($others | Where-Object { $_ -and $mainFiles -notcontains $_ }) | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) } | Select-Object -Unique)) {
        $placesOnly = $mainFiles -notcontains $file
        $dir = Split-Path $file
        if ($file -match '(?i)\.(cmd|bat)$') {
            # (A .cmd: `set NAME=value` and `set "NAME=value"` outside an `if`; %~dp0 is its folder.)
            foreach ($line in [IO.File]::ReadAllLines($file)) {
                if ($line -notmatch '^\s*set\s+"?([A-Z][A-Z0-9]*_[A-Z0-9_]+)=([^"]*)"?\s*$') { continue }
                $name = $matches[1]; $v = $matches[2].Trim()
                if (-not (& $ok $name)) { continue }
                $v = $v -replace '(?i)%~dp0\\?', ($dir.TrimEnd('\') + '\')
                if ($v -match '%') { continue }
                & $put $name @($(if ([IO.Path]::IsPathRooted($v) -and $v -match '^[A-Za-z]:\\') { [IO.Path]::GetFullPath($v) } else { $v })) $true
            }
            continue
        }
        $t = $null; $e = $null
        try { $ast = [Management.Automation.Language.Parser]::ParseFile($file, [ref]$t, [ref]$e) } catch { continue }
        $vars = @{ PSScriptRoot = $dir }
        foreach ($as in @($ast.FindAll({ param($x) $x -is [Management.Automation.Language.AssignmentStatementAst] }, $true))) {
            $left = $as.Left
            if ($left -is [Management.Automation.Language.ConvertExpressionAst]) { $left = $left.Child }
            $cands = @(Get-SrcCandidates $as.Right $vars)
            if ($left -is [Management.Automation.Language.VariableExpressionAst]) {
                $p = $left.VariablePath
                if ($p.IsDriveQualified -and $p.DriveName -eq 'env') { $name = $p.UserPath.Substring(4); if (& $ok $name) { & $put $name $cands (Test-SrcAlways $as) } }
                elseif (-not $p.IsDriveQualified -and $cands.Count -and -not $vars.ContainsKey($p.UserPath)) { $vars[$p.UserPath] = $cands }
                continue
            }
            $name = if ($left -is [Management.Automation.Language.MemberExpressionAst] -and $left.Member -is [Management.Automation.Language.StringConstantExpressionAst]) { $left.Member.Value }
                elseif ($left -is [Management.Automation.Language.IndexExpressionAst] -and $left.Index -is [Management.Automation.Language.StringConstantExpressionAst]) { $left.Index.Value } else { '' }
            if ($name -and (& $ok $name)) { & $put $name $cands (Test-SrcAlways $as) }
        }
        foreach ($h in @($ast.FindAll({ param($x) $x -is [Management.Automation.Language.HashtableAst] }, $true))) {
            foreach ($pair in $h.KeyValuePairs) {
                if ($pair.Item1 -isnot [Management.Automation.Language.StringConstantExpressionAst] -or -not (& $ok $pair.Item1.Value)) { continue }
                & $put $pair.Item1.Value @(Get-SrcCandidates $pair.Item2 $vars) (Test-SrcAlways $h)
            }
        }
        foreach ($c in @($ast.FindAll({ param($x) $x -is [Management.Automation.Language.InvokeMemberExpressionAst] -and "$($x.Member)" -eq 'SetEnvironmentVariable' }, $true))) {
            $a = @($c.Arguments); if ($a.Count -lt 2) { continue }
            $name = Get-SrcValue $a[0] $vars
            if ($name -and (& $ok $name)) { & $put $name @(Get-SrcCandidates $a[1] $vars) (Test-SrcAlways $c) }
        }
    }
    $out
}
# The folders of the card makers' files a checkout has, where a fork's script fetches them into it
# (Get-NVIDIA-DLSS.cmd, get-nvidia-sdks.ps1, Get-AMD-FSR.cmd, get-d3d12.ps1 ...), and the scripts that
# fetch them. Kinds: streamline (sl.interposer.dll), fidelityfx (amd_fidelityfx_*_dx12.dll), d3d12
# (D3D12Core.dll), xess (libxess.dll). Looked for in the checkout's own folders of such files (named
# sdk, vendor, third_party, deps, redist, nvidia, amd, streamline, fidelityfx, d3d12, agility ...),
# five deep at most; never in target\ or .git\.
$script:srcDllKinds = [ordered]@{
    streamline = @{ file = 'sl.interposer.dll'; names = '_STREAMLINE_(DIR|PATH)$'; helper = '(?i)nvidia|dlss|streamline' }
    fidelityfx = @{ file = 'amd_fidelityfx_*dx12.dll'; names = '_(FIDELITYFX|FFX|FSR)_(DIR|PATH)$'; helper = '(?i)amd|fsr|fidelity' }
    d3d12 = @{ file = 'D3D12Core.dll'; names = '_(D3D12|AGILITY)[A-Z0-9_]*_(DIR|PATH)$'; helper = '(?i)d3d12|agility' }
    xess = @{ file = 'libxess.dll'; names = '_XESS_(DIR|PATH)$'; helper = '(?i)xess|intel' }
}
function Get-SrcDllDirs($dir, $helpers = @()) {
    $found = [ordered]@{}
    if (-not $dir -or -not (Test-Path -LiteralPath $dir)) { return $found }
    # (Its fetching scripts, where none are given: get-..., fetch-..., download-... in its folder and its scripts\.)
    if (-not @($helpers).Count) {
        $helpers = @(foreach ($sub in '', 'scripts') { $d = if ($sub) { Join-Path $dir $sub } else { $dir }; Get-ChildItem -LiteralPath $d -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.cmd', '.ps1', '.bat' -and $_.Name -match '(?i)^(get|fetch|download)[-_.]' } | ForEach-Object { if ($sub) { "$sub\$($_.Name)" } else { $_.Name } } })
    }
    $tops =@(Get-ChildItem -LiteralPath $dir -Directory -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -notin 'target', '.git', 'node_modules', 'crates', 'src', 'apps', 'docs', 'tests' -and $_.Name -match '(?i)sdk|vendor|third.?party|deps|redist|external|nvidia|amd|intel|streamline|fidelity|d3d12|agility|dll|^bin$|^lib$' })
    foreach ($kind in $script:srcDllKinds.Keys) {
        $k = $script:srcDllKinds[$kind]
        $hit = @(foreach ($t in $tops) { Get-ChildItem -LiteralPath $t.FullName -Filter $k.file -File -Recurse -Depth 5 -ErrorAction SilentlyContinue | Select-Object -First 1 })
        $have = @($hit | Where-Object { $_ } | Select-Object -First 1)
        $found[$kind] = @{ dir = $(if ($have.Count) { $have[0].DirectoryName } else { '' }); helper = "$(@($helpers | Where-Object { [IO.Path]::GetFileName("$_") -match $k.helper -and [IO.Path]::GetFileName("$_") -match '(?i)^(get|fetch|download|setup|install)' }) | Select-Object -First 1)" }
    }
    $found
}
