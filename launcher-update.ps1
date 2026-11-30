# The launcher's ways to the web, and its own update. Read into launcher.ps1 (it uses that file's
# window, texts, question and steps; it is not run by itself).
#
# A text from the web is asked for without the window waiting (Start-Web, looked at on each tick
# with Step-Web): first by .NET, and where that fails by Windows' own curl.exe, which does not go
# through the proxy set for the system and does its own handshake.
#
# The update: when the window opens, the launcher looks whether its project on GitHub ($selfRepo)
# has another state than the files here, and shows a button at the top right if so. Nothing is
# changed before the question behind that button is answered with yes. The look at the start can
# be turned off (the switch on the Forks tab, `updateCheck` in launcher.json): then nothing is
# asked of the network when the window opens, and "Check for updates" on the Forks tab looks for
# the launcher's own update too when it is pressed, whatever the switch says.
#   - A folder of plain files (a download). Which state is looked at depends on what was
#     downloaded: the finished package of a release (the program, without what it is built from)
#     follows the project's latest release; the code (build.ps1 and launcher-host.cs are there)
#     follows the project's newest state, as it does where there is no release. Files that are
#     that newest state are ahead of the release and left alone. GitHub's list of that state's files is
#     fetched, with the checksum Git has of each; a file here that Git would give another
#     checksum is one to fetch, and so is a missing one that the launcher runs or reads
#     (launcher*.ps1, its list launcher-forks.json, launcher.cmd, checksums\*). What a download need not have (pictures of the README, what the
#     program is built from) is not missed. Each file is fetched, checked against that checksum,
#     and only when all of them are there and right are they put in place. A file the project no
#     longer has is left.
#   - A Git checkout (.git beside this file): its remote is asked for its newest commit, and the
#     update is `git pull --ff-only`. A checkout that is ahead of its remote needs none, and one
#     with changes of its own is left to its owner.
#   - The launcher inside a fork (scripts\ of a checkout with a Cargo.toml): nothing; it comes
#     with that fork.
# What a release says of itself (its text on GitHub) is shown with the question, the part in the
# language the window is in: a release's text has a part under "## Deutsch" and one under
# "## English"; one without such parts is shown whole.
# What is sent for it is the request itself: the project's name, nothing of this computer.
# -SelfUpdate check says what there is without a window; -SelfUpdate apply does it without asking.

$script:selfRepo = 'DismalWraps/VIctory-Launcher'
$script:self = $null      # what the last look found: kind, files (path and checksum each), theirs, error
$script:selfAsk = $null   # the look on its way
$script:selfDone = $null  # an update a step made, to be said once that step is over
$script:selfAsked = $false  # the look on its way was asked for with a button: what it finds is said in the lines

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            selfButton = 'Launcher-Update'; selfTipFiles = 'Im neuesten Stand auf GitHub sind {0} Dateien des Launchers anders als hier. Klicken, um sie zu holen.'; selfTipGit = 'Auf GitHub liegt ein neuerer Stand des Launchers ({0}). Klicken, um ihn zu holen.'
            askSelfTitle = 'Launcher aktualisieren?'
            askSelfFiles = 'Auf GitHub ({0}) sind {1} Dateien des Launchers anders als hier:{4}{2}{4}{4}Sie werden heruntergeladen, geprüft und in {3} ersetzt; eigene Änderungen an diesen Dateien gehen dabei verloren. Einstellungen, Spielstände, Verlauf und Forks bleiben, wie sie sind.'
            askSelfNotes = '{0}{4}{4}{1}{4}{4}{2} Dateien werden heruntergeladen, geprüft und in {3} ersetzt; eigene Änderungen an ihnen gehen dabei verloren. Einstellungen, Spielstände, Verlauf und Forks bleiben, wie sie sind.'
            askSelfGit = 'Auf GitHub liegt ein neuerer Stand des Launchers ({0}). Er wird mit „git pull“ nach {1} geholt. Einstellungen, Spielstände, Verlauf und Forks bleiben, wie sie sind.'
            askSelfYes = 'Aktualisieren'; askSelfNo = 'Nicht jetzt'; selfMore = '… und {0} weitere'
            selfGet = 'Hole {0} …'; selfDone = 'Launcher aktualisiert: {0} Dateien ersetzt.'; selfFailed = 'Das Update des Launchers ist nicht gelungen: {0} Es wurde nichts verändert.'
            selfDirty = 'Der Launcher hier ist ein Git-Checkout mit eigenen Änderungen: bitte selbst mit Git aktualisieren.'; selfBusy = 'Das Update des Launchers geht erst, wenn kein Schritt und kein Spiel mehr läuft.'
            selfNoGit = 'Git wurde nicht gefunden: der Launcher hier ist ein Git-Checkout und wird mit Git aktualisiert.'
            askRestartTitle = 'Launcher neu starten?'; askRestart = 'Der neue Stand gilt ab dem nächsten Start des Launchers.'; askRestartYes = 'Jetzt neu starten'; askRestartNo = 'Später'
            stepSelf = 'Launcher aktualisieren'; hSelf = 'Launcher aktualisiert: {0} Dateien ersetzt'; hSelfGit = 'Launcher aktualisiert (git pull)'
            hUpdates = 'LAUNCHER-UPDATES'; updateCheck = 'Beim Start nach Updates sehen'
            updateCheckTag = 'Wenn das Fenster aufgeht, fragt der Launcher GitHub einmal, ob es von ihm einen neueren Stand gibt (er nennt dabei nur das Projekt). Aus: Beim Start geht nichts ins Netz; „Auf Updates prüfen“ oben sieht nach, wenn du es drückst.'
            selfNews = 'Vom Launcher gibt es auf GitHub einen neueren Stand: Der Knopf „Launcher-Update“ oben rechts holt ihn.'; selfCurrent = 'Der Launcher ist auf dem Stand von GitHub.'
            selfNotChecked = 'Ob es ein Update des Launchers gibt, ließ sich nicht prüfen: {0}'; selfInFork = 'Der Launcher liegt in einem Fork und kommt mit ihm: Er aktualisiert sich nicht selbst.'
        }
        en = @{
            selfButton = 'Launcher update'; selfTipFiles = '{0} of the launcher''s files are different in the latest state on GitHub. Click to fetch them.'; selfTipGit = 'GitHub has a newer state of the launcher ({0}). Click to fetch it.'
            askSelfTitle = 'Update the launcher?'
            askSelfFiles = 'On GitHub ({0}), {1} of the launcher''s files are different from those here:{4}{2}{4}{4}They are downloaded, checked and replaced in {3}; changes of your own to these files are lost. Settings, saves, history and forks stay as they are.'
            askSelfNotes = '{0}{4}{4}{1}{4}{4}{2} files are downloaded, checked and replaced in {3}; changes of your own to them are lost. Settings, saves, history and forks stay as they are.'
            askSelfGit = 'GitHub has a newer state of the launcher ({0}). It is fetched with "git pull" into {1}. Settings, saves, history and forks stay as they are.'
            askSelfYes = 'Update'; askSelfNo = 'Not now'; selfMore = '… and {0} more'
            selfGet = 'Fetching {0} …'; selfDone = 'Launcher updated: {0} files replaced.'; selfFailed = 'The launcher''s update did not work: {0} Nothing was changed.'
            selfDirty = 'The launcher here is a Git checkout with changes of its own: please update it with Git yourself.'; selfBusy = 'The launcher can be updated once no step and no game is running.'
            selfNoGit = 'Git was not found: the launcher here is a Git checkout and is updated with Git.'
            askRestartTitle = 'Restart the launcher?'; askRestart = 'The new state is used from the launcher''s next start.'; askRestartYes = 'Restart now'; askRestartNo = 'Later'
            stepSelf = 'Update the launcher'; hSelf = 'Launcher updated: {0} files replaced'; hSelfGit = 'Launcher updated (git pull)'
            hUpdates = 'LAUNCHER UPDATES'; updateCheck = 'Look for updates at start'
            updateCheckTag = 'When the window opens, the launcher asks GitHub once whether there is a newer state of it (naming the project and nothing else). Off: nothing goes to the network at the start; "Check for updates" above looks when you press it.'
            selfNews = 'GitHub has a newer state of the launcher: the button "Launcher update" at the top right fetches it.'; selfCurrent = 'The launcher is at the state GitHub has.'
            selfNotChecked = 'Whether there is an update of the launcher could not be looked up: {0}'; selfInFork = 'The launcher lies in a fork and comes with it: it does not update itself.'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}
$historyColour.launcher = '#f6e9ff'

# ---- The web ----
function Set-WebClient($client) {
    # TLS 1.2 and nothing older beside it: the servers asked take nothing older, and a system set
    # to offer the old ones first is one thing less that can go wrong.
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $client.Headers['User-Agent'] = 'VIctory-Launcher'
    if ($client.Proxy) { $client.Proxy.Credentials = [Net.CredentialCache]::DefaultCredentials }
}
function Get-CurlLine($url, $file) {
    @('--silent', '--fail', '--location', '--max-time', '60', '--user-agent', 'VIctory-Launcher', '--output', ('"{0}"' -f $file), ('"{0}"' -f $url))
}
function Get-Curl {
    $curl = Join-Path ([Environment]::SystemDirectory) 'curl.exe'
    if (Test-Path -LiteralPath $curl) { $curl }
}
# A text asked for: what Step-Web looks at. `done` once it is there (`text`) or is not (`error`).
function Start-Web($url) {
    $w = @{ url = $url; text = $null; error = ''; done = $false }
    try {
        $client = New-Object Net.WebClient
        $client.Encoding = [Text.Encoding]::UTF8; Set-WebClient $client
        $w.client = $client; $w.task = $client.DownloadStringTaskAsync($url)
    } catch { $w.error = $_.Exception.Message; $w.client = $null; if (-not (Start-WebOther $w)) { $w.done = $true } }
    $w
}
# The second way, where the first failed. Whether it was started.
function Start-WebOther($w) {
    $curl = Get-Curl
    if (-not $curl) { return $false }
    try {
        $w.file = Join-Path $state ('web-' + [guid]::NewGuid().ToString('n') + '.tmp')
        $p = Start-Process -FilePath $curl -ArgumentList (Get-CurlLine $w.url $w.file) -WindowStyle Hidden -PassThru
        # (Asked for now, so that the exit code can be read once it has ended.)
        $null = $p.Handle
        $w.process = $p
        return $true
    } catch { return $false }
}
# Whether what was asked for with Start-Web has ended.
function Step-Web($w) {
    if ($w.done) { return $true }
    if ($w.process) {
        if (-not $w.process.HasExited) { return $false }
        # (Its failure says less than the first way's did: that one is kept.)
        if ($w.process.ExitCode -eq 0 -and (Test-Path -LiteralPath $w.file)) { try { $w.text = [IO.File]::ReadAllText($w.file); $w.error = '' } catch { $w.error = $_.Exception.Message } }
        Remove-Item -LiteralPath $w.file -ErrorAction SilentlyContinue
        $w.done = $true
        return $true
    }
    if (-not $w.task.IsCompleted) { return $false }
    if ($w.task.Status -eq 'RanToCompletion') { $w.text = $w.task.Result }
    else { $e = $w.task.Exception; while ($e.InnerException) { $e = $e.InnerException }; $w.error = "$($e.Message)" }
    $w.client.Dispose(); $w.client = $null
    if ($null -eq $w.text -and (Start-WebOther $w)) { return $false }
    $w.done = $true
    $true
}
# A file's bytes, waited for (small ones: the launcher's own).
function Get-WebBytes($url) {
    $first = ''
    try {
        $client = New-Object Net.WebClient
        try { Set-WebClient $client; return , $client.DownloadData($url) } finally { $client.Dispose() }
    } catch { $first = $_.Exception.Message; if ($_.Exception.InnerException) { $first = $_.Exception.InnerException.Message } }
    $curl = Get-Curl
    if ($curl) {
        $file = Join-Path $state ('web-' + [guid]::NewGuid().ToString('n') + '.tmp')
        try {
            $p = Start-Process -FilePath $curl -ArgumentList (Get-CurlLine $url $file) -WindowStyle Hidden -PassThru -Wait
            if ($p.ExitCode -eq 0 -and (Test-Path -LiteralPath $file)) { return , [IO.File]::ReadAllBytes($file) }
        } catch { } finally { Remove-Item -LiteralPath $file -ErrorAction SilentlyContinue }
    }
    throw $first
}

# ---- What there is ----
# How the launcher lies here: 'fork' (a part of a fork), 'git' (a checkout of its own) or 'files'.
function Get-SelfKind {
    $above = Split-Path $PSScriptRoot
    if ((Split-Path $PSScriptRoot -Leaf) -eq 'scripts' -and (Test-Path -LiteralPath (Join-Path $above 'Cargo.toml'))) { return 'fork' }
    if (Test-Path -LiteralPath (Join-Path $PSScriptRoot '.git')) { return 'git' }
    'files'
}
# Whether the files here are the code (what the program is built from is there), not the finished
# package of a release.
function Test-SelfSource { -not (@('build.ps1', 'launcher-host.cs') | Where-Object { -not (Test-Path -LiteralPath (Join-Path $PSScriptRoot $_) -PathType Leaf) }) }
function Get-SelfGit {
    if ($script:tools -and $script:tools.git) { return $script:tools.git }
    $c = Get-Command 'git.exe' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($c) { return $c.Source }
    foreach ($p in "$env:ProgramFiles\Git\cmd\git.exe", "${env:ProgramFiles(x86)}\Git\cmd\git.exe", "$env:LOCALAPPDATA\Programs\Git\cmd\git.exe") { if (Test-Path -LiteralPath $p -PathType Leaf) { return $p } }
}
# The checksum Git has of a file with these bytes.
function Get-BlobId([byte[]]$bytes) {
    $head = [Text.Encoding]::ASCII.GetBytes("blob $($bytes.Length)`0")
    $sha = [Security.Cryptography.SHA1]::Create()
    try {
        [void]$sha.TransformBlock($head, 0, $head.Length, $null, 0)
        [void]$sha.TransformFinalBlock($bytes, 0, $bytes.Length)
        -join ($sha.Hash | ForEach-Object { $_.ToString('x2') })
    } finally { $sha.Dispose() }
}
# Which of the project's files (GitHub's list of them, as it answers) are not here as they are there.
function Compare-Self($json) {
    $tree = ConvertFrom-Json $json
    if ($null -eq $tree.tree) { throw 'GitHub''s answer is not a list of files.' }
    if ($tree.truncated) { throw 'GitHub''s list of files came cut off.' }
    $differs = @()
    foreach ($e in @($tree.tree)) {
        if ($e.type -ne 'blob') { continue }
        $path = "$($e.path)"
        # (Plain paths inside the launcher's folder only.)
        if ($path -notmatch '^[A-Za-z0-9_.][A-Za-z0-9_. /-]*$' -or $path.Contains('..') -or $path -match '(^|/)\.git(/|$)' -or "$($e.sha)" -notmatch '^[0-9a-f]{40}$') { continue }
        $file = Join-Path $PSScriptRoot ($path -replace '/', '\')
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) {
            # (Missing: fetched if the launcher runs or reads it; a download need not have the rest.)
            if ($path -match '^launcher[^/]*\.ps1$|^launcher-forks\.json$|^launcher\.cmd$|^checksums/[^/]+$') { $differs += @{ path = $path; sha = "$($e.sha)" } }
            continue
        }
        $same = $false
        try { $same = (Get-BlobId ([IO.File]::ReadAllBytes($file))) -eq "$($e.sha)" } catch { }
        if (-not $same) { $differs += @{ path = $path; sha = "$($e.sha)" } }
    }
    $differs
}
function Get-SelfTreeUrl($ref) { "https://api.github.com/repos/$($script:selfRepo)/git/trees/$($ref)?recursive=1" }
function Get-SelfReleaseUrl { "https://api.github.com/repos/$($script:selfRepo)/releases/latest" }
# The state to look at, from GitHub's answer about the latest release: its tag, or the newest
# state of all (HEAD) where there is no release or no answer.
# What the latest release says of itself, from the same answer ('' if nothing).
function Read-SelfNotes($json) { try { "$((ConvertFrom-Json $json).body)" } catch { '' } }
# A release's text for the question: the part in the language shown (under "## Deutsch" or
# "## English"; all of it where it has no such parts), as plain lines, and not more than fits.
function Format-SelfNotes($body) {
    $text = "$body" -replace "`r", ''
    if (-not $text.Trim()) { return '' }
    $parts = [ordered]@{}; $name = ''
    foreach ($line in $text -split "`n") {
        if ($line -match '^\s*##\s+([^#].*?)\s*$') { $name = $matches[1] }
        elseif ($parts.Contains($name)) { $parts[$name] += , $line }
        else { $parts[$name] = @($line) }
        if (-not $parts.Contains($name)) { $parts[$name] = @() }
    }
    $want = if ($config.language -eq 'de') { '^(deutsch|german)\b' } else { '^(english|englisch)\b' }
    $pick = @($parts.Keys | Where-Object { $_ -match $want }) | Select-Object -First 1
    $lines = if ($pick) { @($parts[$pick]) } else { @($parts.Keys | ForEach-Object { $parts[$_] }) }
    $out = New-Object Collections.Generic.List[string]
    foreach ($line in $lines) {
        $plain = "$line" -replace '\*\*', '' -replace '`', '' -replace '^\s*#+\s*', '' -replace '^\s*[-*]\s+', '• ' -replace '\[([^\]]+)\]\([^)]+\)', '$1'
        $plain = $plain.TrimEnd()
        # (No two empty lines one after the other, none at the start.)
        if (-not $plain -and (-not $out.Count -or -not $out[$out.Count - 1])) { continue }
        $out.Add($plain)
    }
    while ($out.Count -and -not $out[$out.Count - 1]) { $out.RemoveAt($out.Count - 1) }
    $cut = $false
    while ($out.Count -gt 14) { $out.RemoveAt($out.Count - 1); $cut = $true }
    $said = $out -join "`n"
    if ($said.Length -gt 1100) { $said = $said.Substring(0, 1100).TrimEnd(); $cut = $true }
    if ($cut) { $said += "`n…" }
    $said
}
function Read-SelfRelease($json) {
    try { $tag = "$((ConvertFrom-Json $json).tag_name)" } catch { $tag = '' }
    if ($tag -match '^[A-Za-z0-9][A-Za-z0-9._-]*$' -and -not $tag.Contains('..')) { $tag } else { 'HEAD' }
}
# A Git checkout against its remote's newest commit (`$theirs`): '' if there is nothing to fetch.
function Compare-SelfGit($git, $theirs) {
    if ($theirs -notmatch '^[0-9a-f]{40}$') { return '' }
    $ours = "$(& $git -C $PSScriptRoot rev-parse HEAD 2>$null)".Trim()
    if (-not $ours -or $ours -eq $theirs) { return '' }
    # (A checkout that already has that commit behind it is ahead, not behind.)
    & $git -C $PSScriptRoot merge-base --is-ancestor $theirs HEAD 2>$null
    if ($LASTEXITCODE -eq 0) { return '' }
    $theirs.Substring(0, 7)
}
# The look. When the window opens: not for a picture, a printed line or a run that closes by
# itself, and not where it is turned off (`updateCheck` in launcher.json, the switch on the Forks
# tab): nothing is asked of the network then. With -Asked ("Check for updates" was pressed) it
# looks whatever that switch says, and what it finds is said in the lines as well (Step-Self).
function Start-SelfCheck([switch]$Asked) {
    if (-not $keep -or $Shot) { return }
    # (A look that is on its way already is the one whose answer is said.)
    if ($script:selfAsk) { if ($Asked) { $script:selfAsked = $true }; return }
    if (-not $Asked -and (-not $config.updateCheck -or $Prepare -or $Verify -or $MakeList -or $Start -or $Install -or $Run)) { return }
    $kind = Get-SelfKind
    if ($Asked -and $kind -eq 'fork') { Say (T 'selfInFork'); return }
    if ($Asked -and $kind -eq 'git' -and -not (Get-SelfGit)) { Say (T 'selfNoGit'); return }
    if ($kind -eq 'files') {
        # (The code follows the newest state; a release's package is first asked which release is the latest.)
        $script:selfAsk = if (Test-SelfSource) { @{ kind = 'files'; ref = 'HEAD'; web = Start-Web (Get-SelfTreeUrl 'HEAD') } } else { @{ kind = 'files'; ref = ''; web = Start-Web (Get-SelfReleaseUrl) } }
    }
    elseif ($kind -eq 'git') {
        $git = Get-SelfGit
        if (-not $git) { return }
        try {
            $out = Join-Path $state ('web-' + [guid]::NewGuid().ToString('n') + '.tmp')
            $p = Start-Process -FilePath $git -ArgumentList '-C', ('"{0}"' -f (Get-Quotable $PSScriptRoot)), 'ls-remote', 'origin', 'HEAD' -WindowStyle Hidden -PassThru -RedirectStandardOutput $out -RedirectStandardError "$out.err"
            $null = $p.Handle
            $script:selfAsk = @{ kind = 'git'; git = $git; process = $p; out = $out }
        } catch { }
    }
    $script:selfAsked = [bool]$Asked -and [bool]$script:selfAsk
}
# (Each look of the window's timer.)
function Step-Self {
    # (What a step that updated has to ask is asked once that step is over: the question waits
    # for its answer while the timer goes on looking.)
    if ($script:selfDone -and -not $script:step) { $d = $script:selfDone; $script:selfDone = $null; Complete-Self $d.key $d.values; return }
    $a = $script:selfAsk
    if (-not $a) { return }
    if ($a.kind -eq 'files') {
        if (-not (Step-Web $a.web)) { return }
        # (First which state, then that state's files.)
        if (-not $a.ref) { $a.ref = Read-SelfRelease "$($a.web.text)"; $a.notes = Read-SelfNotes "$($a.web.text)"; $a.web = Start-Web (Get-SelfTreeUrl $a.ref); return }
        if ($a.found) {
            # (The files here differ from the release: if they are the project's newest state,
            # they are ahead of that release, and there is nothing to fetch.)
            if ($null -ne $a.web.text) { try { if (-not @(Compare-Self $a.web.text).Count) { $a.found.files = @() } } catch { } }
            $script:selfAsk = $null; $script:self = $a.found
        } else {
            $found = @{ kind = 'files'; files = @(); theirs = ''; error = $a.web.error; ref = $a.ref; notes = "$($a.notes)" }
            if ($null -ne $a.web.text) { try { $found.files = @(Compare-Self $a.web.text) } catch { $found.error = $_.Exception.Message } }
            if ($found.files.Count -and $a.ref -ne 'HEAD') { $a.found = $found; $a.web = Start-Web (Get-SelfTreeUrl 'HEAD'); return }
            $script:selfAsk = $null; $script:self = $found
        }
    } else {
        if (-not $a.process.HasExited) { return }
        $script:selfAsk = $null
        $found = @{ kind = 'git'; files = @(); theirs = ''; error = ''; git = $a.git }
        try { if ($a.process.ExitCode -eq 0) { $found.theirs = Compare-SelfGit $a.git ("$(Get-Content -LiteralPath $a.out -TotalCount 1)" -split '\s+')[0] } } catch { $found.error = $_.Exception.Message }
        Remove-Item -LiteralPath $a.out, "$($a.out).err" -ErrorAction SilentlyContinue
        $script:self = $found
    }
    Show-Self
    # (Asked for with a button: what came of it is said, also where that is nothing new.)
    if ($script:selfAsked) {
        $script:selfAsked = $false
        Say $(if (Test-SelfNews) { T 'selfNews' } elseif ($script:self.error) { T 'selfNotChecked' @($script:self.error) } else { T 'selfCurrent' })
    }
}
# (The switch on the Forks tab: whether the launcher looks for its own update when the window opens.)
function Show-UpdateCheck {
    $ui.HUpdates.Text = T 'hUpdates'
    $ui.UpdateCheck.Content = T 'updateCheck'; $ui.UpdateCheck.Tag = T 'updateCheckTag'; $ui.UpdateCheck.IsChecked = [bool]$config.updateCheck
}
function Test-SelfNews { $script:self -and ($script:self.files.Count -or $script:self.theirs) }
function Show-Self {
    $b = $ui.SelfUpdate
    if (-not (Test-SelfNews)) { $b.Visibility = 'Collapsed'; return }
    $b.Content = T 'selfButton'
    $b.ToolTip = if ($script:self.kind -eq 'git') { T 'selfTipGit' @($script:self.theirs) } else { T 'selfTipFiles' @($script:self.files.Count) }
    $b.Visibility = 'Visible'
}

# ---- The update ----
# The files named are fetched and checked, and only then put in place. How many.
function Update-SelfFiles($files, $ref, $say = $null) {
    $new = Join-Path $state 'update'
    Remove-Item -LiteralPath $new -Recurse -Force -ErrorAction SilentlyContinue
    try {
        foreach ($f in $files) {
            if ($say) { & $say $f.path }
            $bytes = Get-WebBytes ("https://raw.githubusercontent.com/$($script:selfRepo)/$ref/" + [Uri]::EscapeUriString($f.path))
            if ((Get-BlobId $bytes) -ne $f.sha) { throw "$($f.path) came other than GitHub's list says (the project may just have changed: try again)." }
            $to = Join-Path $new ($f.path -replace '/', '\')
            New-Item -ItemType Directory -Force (Split-Path $to) | Out-Null
            [IO.File]::WriteAllBytes($to, $bytes)
        }
        foreach ($f in $files) {
            $to = Join-Path $PSScriptRoot ($f.path -replace '/', '\')
            New-Item -ItemType Directory -Force (Split-Path $to) | Out-Null
            [IO.File]::Copy((Join-Path $new ($f.path -replace '/', '\')), $to, $true)
        }
    } finally { Remove-Item -LiteralPath $new -Recurse -Force -ErrorAction SilentlyContinue }
    @($files).Count
}
# The launcher again, once this one has closed: its program is made anew first if there is one
# and what it is built from (it cannot be while it runs), then launcher.cmd opens what there is.
function Restart-Self {
    $root = $PSScriptRoot -replace "'", "''"
    $do = "Wait-Process -Id $PID -ErrorAction SilentlyContinue; "
    if (-not (@('VIctory-Launcher.exe', 'build.ps1', 'launcher-host.cs') | Where-Object { -not (Test-Path -LiteralPath (Join-Path $PSScriptRoot $_)) })) { $do += "try { & '$root\build.ps1' | Out-Null } catch { }; " }
    $do += "Start-Process -FilePath '$root\launcher.cmd' -WindowStyle Hidden"
    Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -Command `"$do`"" -WindowStyle Hidden
    $window.Close()
}
function Complete-Self($key, $values) {
    $script:self = $null; Show-Self
    Add-History 'launcher' $key $values
    if (Show-Ask (T 'askRestartTitle') (T 'askRestart') (T 'askRestartYes') (T 'askRestartNo')) { Restart-Self }
}
# The button: asks, and does it.
function Invoke-SelfUpdate {
    if (-not (Test-SelfNews)) { return }
    if ($script:session -or $script:step -or $script:queue.Count) { Say (T 'selfBusy'); return }
    $s = $script:self
    $where = "github.com/$($script:selfRepo)"
    if ($s.ref -and $s.ref -ne 'HEAD') { $where += ", $($s.ref)" }
    if ($s.kind -eq 'git') {
        if ("$(& $s.git -C $PSScriptRoot status --porcelain --untracked-files=no 2>$null)".Trim()) { Say (T 'selfDirty'); return }
        if (-not (Show-Ask (T 'askSelfTitle') (T 'askSelfGit' @($s.theirs, $PSScriptRoot)) (T 'askSelfYes') (T 'askSelfNo'))) { return }
        $script:queue.Enqueue(@{ kind = 'tool'; title = T 'stepSelf'; exe = $s.git; args = @('pull', '--ff-only', '--progress'); dir = $PSScriptRoot; then = { param($step) $script:selfDone = @{ key = 'hSelfGit'; values = @() } } })
        return
    }
    $names = @($s.files | Select-Object -First 8 | ForEach-Object { "  $($_.path)" })
    if ($s.files.Count -gt 8) { $names += '  ' + (T 'selfMore' @($s.files.Count - 8)) }
    # (With what the release says of itself, if it says something: that is why to update.)
    $notes = Format-SelfNotes $s.notes
    $asked = if ($notes) { T 'askSelfNotes' @($where, $notes, $s.files.Count, $PSScriptRoot, "`n") } else { T 'askSelfFiles' @($where, $s.files.Count, ($names -join "`n"), $PSScriptRoot, "`n") }
    if (-not (Show-Ask (T 'askSelfTitle') $asked (T 'askSelfYes') (T 'askSelfNo'))) { return }
    $window.Cursor = [Windows.Input.Cursors]::Wait
    try {
        $n = Update-SelfFiles $s.files $s.ref { param($path) Say (T 'selfGet' @($path)); $window.Dispatcher.Invoke([Action] { }, [Windows.Threading.DispatcherPriority]::Background) }
        Say (T 'selfDone' @($n))
    } catch { Say (T 'selfFailed' @($_.Exception.Message)); return } finally { $window.Cursor = $null }
    Complete-Self 'hSelf' @($n)
}
# -SelfUpdate check | apply: the same without a window, said in lines.
function Invoke-SelfLine($what) {
    $kind = Get-SelfKind
    if ($kind -eq 'fork') { 'part of a fork: it is updated with that fork'; return }
    if ($kind -eq 'git') {
        $git = Get-SelfGit
        if (-not $git) { 'a Git checkout, and Git was not found'; return }
        $theirs = Compare-SelfGit $git ("$(& $git -C $PSScriptRoot ls-remote origin HEAD 2>$null | Select-Object -First 1)" -split '\s+')[0]
        if (-not $theirs) { 'up to date (a Git checkout)'; return }
        "newer on the remote: $theirs"
        if ($what -ne 'apply') { return }
        if ("$(& $git -C $PSScriptRoot status --porcelain --untracked-files=no 2>$null)".Trim()) { 'not updated: the checkout has changes of its own'; return }
        & $git -C $PSScriptRoot pull --ff-only 2>&1 | ForEach-Object { "$_" }
        return
    }
    $source = Test-SelfSource
    $release = if ($source) { '' } else { try { [Text.Encoding]::UTF8.GetString((Get-WebBytes (Get-SelfReleaseUrl))) } catch { '' } }
    $ref = if ($release) { Read-SelfRelease $release } else { 'HEAD' }
    "the files here are $(if ($source) { 'the code: they follow the newest state' } else { 'the package of a release: they follow the latest release' })"
    $where = "github.com/$($script:selfRepo), $(if ($ref -eq 'HEAD') { 'its newest state' } else { "release $ref" })"
    try { $files = @(Compare-Self ([Text.Encoding]::UTF8.GetString((Get-WebBytes (Get-SelfTreeUrl $ref))))) } catch { "not checked: $($_.Exception.Message)"; return }
    if (-not $files.Count) { "up to date with $where"; return }
    if ($ref -ne 'HEAD') {
        $newest = try { @(Compare-Self ([Text.Encoding]::UTF8.GetString((Get-WebBytes (Get-SelfTreeUrl 'HEAD'))))) } catch { @(1) }
        if (-not $newest.Count) { "ahead of $($where): the files here are the project's newest state"; return }
    }
    "against $where"
    foreach ($f in $files) { "differs: $($f.path)" }
    foreach ($line in ((Format-SelfNotes (Read-SelfNotes $release)) -split "`n")) { if ($line) { "says: $line" } }
    if ($what -ne 'apply') { return }
    try { "replaced $(Update-SelfFiles $files $ref) files" } catch { "not updated, nothing changed: $($_.Exception.Message)" }
}

$ui.SelfUpdate = $window.FindName('SelfUpdate')
$ui.SelfUpdate.Add_Click({ Invoke-SelfUpdate })
$ui.UpdateCheck.Add_Click({ param($from, $e) $config.updateCheck = [bool]$from.IsChecked; Save-Config })
