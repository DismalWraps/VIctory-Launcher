# Palmline Social: the part without a window. Read by launcher-social.ps1 (into the launcher and
# into each of its background runspaces), and by a test on its own. It talks to the social
# server's API, solves the sign-up's proof of work, reads and writes what the sync moves (save
# slots, settings files, achievements), and serves the local control channel the game's overlay
# talks to. Nothing here runs by itself: every function is called.

# ---- The server's address ----
# A server's address as the launcher takes it: https always, http only for this PC itself
# (localhost, 127.0.0.1, [::1]: local tests). '' for anything else. No trailing slash.
function Get-SocialUrl([string]$url) {
    $u = "$url".Trim().TrimEnd('/')
    if (-not $u) { return '' }
    $parsed = $null
    if (-not [Uri]::TryCreate($u, [UriKind]::Absolute, [ref]$parsed)) { return '' }
    if ($parsed.Scheme -eq 'https') { return $u }
    if ($parsed.Scheme -eq 'http' -and $parsed.Host -in 'localhost', '127.0.0.1', '[::1]', '::1') { return $u }
    ''
}
# The server's host (and port) as a file name part: every sign outside A-Z a-z 0-9 . - is _.
function Get-SocialHostKey([string]$url) {
    $parsed = $null
    if (-not [Uri]::TryCreate("$url", [UriKind]::Absolute, [ref]$parsed)) { return 'server' }
    $h = $parsed.Host; if (-not $parsed.IsDefaultPort) { $h += ":$($parsed.Port)" }
    $h -replace '[^A-Za-z0-9.-]', '_'
}
# What a package's social-source.txt names: its first line that is not empty and no note (#).
function Read-SocialSource([string]$dir) {
    if (-not $dir) { return '' }
    $file = Join-Path $dir 'social-source.txt'
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { return '' }
    $line = @(Get-Content -LiteralPath $file -ErrorAction SilentlyContinue | ForEach-Object { "$_".Trim() } | Where-Object { $_ -and -not $_.StartsWith('#') }) | Select-Object -First 1
    "$line"
}

# ---- HTTP ----
# One request. `$body`: an object sent as JSON, or bytes (`$raw`) with their content type. The
# answer: status (0 = no answer), json (parsed where it was JSON), bytes, headers, error and
# message (the API's own, or what went wrong on the way).
function Invoke-SocialHttp([string]$method, [string]$url, $body = $null, [string]$token = '', [byte[]]$raw = $null, [string]$type = 'application/json', [int]$seconds = 30) {
    $out = @{ status = 0; json = $null; bytes = $null; headers = @{}; error = ''; message = '' }
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $req = [Net.HttpWebRequest]::Create($url)
        $req.Method = $method; $req.UserAgent = 'VIctory-Launcher'; $req.Timeout = $seconds * 1000; $req.ReadWriteTimeout = $seconds * 1000
        $req.Accept = 'application/json'; $req.KeepAlive = $false
        if ($req.Proxy) { $req.Proxy.Credentials = [Net.CredentialCache]::DefaultCredentials }
        if ($token) { $req.Headers['Authorization'] = "Bearer $token" }
        $send = $null
        if ($null -ne $raw) { $send = $raw; $req.ContentType = $type }
        elseif ($null -ne $body) { $send = [Text.Encoding]::UTF8.GetBytes((ConvertTo-SocialJson $body)); $req.ContentType = 'application/json' }
        elseif ($method -in 'POST', 'PUT', 'PATCH') { $send = [byte[]]@() }
        if ($null -ne $send) { $req.ContentLength = $send.Length; if ($send.Length) { $s = $req.GetRequestStream(); try { $s.Write($send, 0, $send.Length) } finally { $s.Close() } } }
        $resp = $null
        try { $resp = $req.GetResponse() } catch [Net.WebException] { $resp = $_.Exception.Response; if (-not $resp) { throw } }
        try {
            $out.status = [int]$resp.StatusCode
            foreach ($k in $resp.Headers.AllKeys) { $out.headers[$k.ToLowerInvariant()] = $resp.Headers[$k] }
            $ms = New-Object IO.MemoryStream
            $rs = $resp.GetResponseStream(); try { $rs.CopyTo($ms) } finally { $rs.Close() }
            $out.bytes = $ms.ToArray()
        } finally { $resp.Close() }
        if ("$($out.headers['content-type'])" -like 'application/json*' -and $out.bytes.Length) {
            $out.json = [Text.Encoding]::UTF8.GetString($out.bytes) | ConvertFrom-Json
            if ($out.status -ge 400 -and $out.json.error) { $out.error = "$($out.json.error)"; $out.message = "$($out.json.message)" }
        }
        if ($out.status -ge 400 -and -not $out.error) { $out.error = "http_$($out.status)"; $out.message = "HTTP $($out.status)" }
    } catch {
        $out.status = 0; $out.error = 'offline'; $out.message = $_.Exception.Message
    }
    $out
}
# JSON for the server: compact, deep enough for an emblem.
function ConvertTo-SocialJson($value) { ConvertTo-Json -InputObject $value -Depth 20 -Compress }
# An API call: `$base` is the server's address (without /v1), `$path` begins with /.
function Invoke-SocialApi([string]$base, [string]$method, [string]$path, $body = $null, [string]$token = '', [int]$seconds = 30) {
    Invoke-SocialHttp $method "$base/v1$path" $body $token -seconds $seconds
}
# A text for a query string.
function Get-SocialQuery([string]$text) { [Uri]::EscapeDataString("$text") }

# ---- Sign-up ----
# The proof of work: the smallest decimal nonce such that SHA-256(challenge 0 login 0 nonce)
# begins with `bits` zero bits (the bits are in the challenge too; the server's word counts).
function Find-SocialPow([string]$challenge, [string]$login, [int]$bits) {
    $sha = [Security.Cryptography.SHA256]::Create()
    $head = [Text.Encoding]::UTF8.GetBytes("$challenge`0$($login.ToLowerInvariant())`0")
    $buf = New-Object byte[] ($head.Length + 24); [Array]::Copy($head, $buf, $head.Length)
    $full = [int][math]::Floor($bits / 8); $rest = $bits % 8; $mask = if ($rest) { [byte](0xFF -shl (8 - $rest) -band 0xFF) } else { 0 }
    for ([long]$n = 0; $n -lt [long]::MaxValue; $n++) {
        $d = [Text.Encoding]::ASCII.GetBytes([string]$n)
        [Array]::Copy($d, 0, $buf, $head.Length, $d.Length)
        $h = $sha.ComputeHash($buf, 0, $head.Length + $d.Length)
        $ok = $true
        for ($i = 0; $i -lt $full; $i++) { if ($h[$i] -ne 0) { $ok = $false; break } }
        if ($ok -and $rest -and ($h[$full] -band $mask)) { $ok = $false }
        if ($ok) { return [string]$n }
    }
    ''
}
# Sign-up up to the recovery codes: challenge, work, register. The answer of /auth/register
# (account, recovery_codes, confirm_token, confirm_index, confirm_number) or its error.
function Invoke-SocialRegister([string]$base, [string]$login, [string]$password, [string]$name, [string]$device) {
    $c = Invoke-SocialApi $base 'GET' '/auth/register/challenge'
    if ($c.status -ne 200) { return $c }
    $nonce = Find-SocialPow "$($c.json.challenge)" $login ([int]$c.json.bits)
    Invoke-SocialApi $base 'POST' '/auth/register' @{ login_id = $login; password = $password; display_name = $name; pow = @{ challenge = "$($c.json.challenge)"; nonce = $nonce }; device_label = $device }
}
# What the launcher checks before it sends: '' or the text key of what is wrong.
function Test-SocialLogin([string]$login) { if ($login -cmatch '^[A-Za-z0-9._-]{3,32}$') { '' } else { 'socBadLogin' } }
function Test-SocialName([string]$name) { if ($name -match '^[\p{L}\p{Nd}_.-]{3,16}$') { '' } else { 'socBadName' } }
function Test-SocialPassword([string]$password) { if ($password.Length -ge 10 -and $password.Length -le 128) { '' } else { 'socBadPassword' } }

# ---- Tokens kept on this PC ("Stay signed in") ----
# Windows' own protection for the current user (DPAPI): only this user on this PC can read it back.
function Protect-SocialToken([string]$text) {
    Add-Type -AssemblyName System.Security
    [Security.Cryptography.ProtectedData]::Protect([Text.Encoding]::UTF8.GetBytes($text), [Text.Encoding]::UTF8.GetBytes('palmline-social'), 'CurrentUser')
}
function Unprotect-SocialToken([byte[]]$bytes) {
    Add-Type -AssemblyName System.Security
    try { [Text.Encoding]::UTF8.GetString([Security.Cryptography.ProtectedData]::Unprotect($bytes, [Text.Encoding]::UTF8.GetBytes('palmline-social'), 'CurrentUser')) } catch { '' }
}

# ---- Save slots ----
# The slots of a data folder: each container folder <data>\<TITLE>\saves\<user>\<conf>\SARCnnnn~<hash>
# with a version in it. `id` is the slot's name on the server (<TITLE>~<user>~<conf>~<container>).
function Get-SocialSlots([string]$data) {
    $out = @()
    if (-not $data -or -not [IO.Directory]::Exists($data)) { return $out }
    foreach ($title in @([IO.Directory]::GetDirectories($data) | ForEach-Object { [IO.Path]::GetFileName($_) } | Where-Object { $_ -match '^[0-9A-Fa-f]{8}$' })) {
        $saves = [IO.Path]::Combine($data, $title, 'saves')
        if (-not [IO.Directory]::Exists($saves)) { continue }
        foreach ($user in @([IO.Directory]::GetDirectories($saves) | ForEach-Object { [IO.Path]::GetFileName($_) } | Where-Object { $_ -match '^[0-9A-Fa-f]{16}$' })) {
            foreach ($conf in @([IO.Directory]::GetDirectories([IO.Path]::Combine($saves, $user)) | ForEach-Object { [IO.Path]::GetFileName($_) } | Where-Object { $_ -match '^[A-Za-z0-9-]{1,40}$' })) {
                $at = [IO.Path]::Combine($saves, $user, $conf)
                foreach ($box in @([IO.Directory]::GetDirectories($at) | ForEach-Object { [IO.Path]::GetFileName($_) } | Where-Object { $_ -match '^SARC\d{4}~[0-9A-Fa-f]{16}$' })) {
                    $dir = [IO.Path]::Combine($at, $box)
                    if (-not @([IO.Directory]::GetDirectories($dir) | Where-Object { [IO.Path]::GetFileName($_) -match '^v[1-9]\d{0,8}$' }).Count) { continue }
                    $out += @{ id = "$title~$user~$conf~$box"; dir = $dir; title = $title; user = $user; conf = $conf; box = $box; number = [int]$box.Substring(4, 4) }
                }
            }
        }
    }
    $out
}
# The files of a folder, as paths from it with /, sorted as the server's peers sort them (ordinal).
function Get-SocialFiles([string]$dir) {
    $root = [IO.Path]::GetFullPath($dir).TrimEnd('\')
    $list = New-Object 'Collections.Generic.List[string]'
    foreach ($f in [IO.Directory]::GetFiles($root, '*', 'AllDirectories')) { $list.Add($f.Substring($root.Length + 1).Replace('\', '/')) }
    $arr = $list.ToArray(); [Array]::Sort($arr, [StringComparer]::Ordinal); $arr
}
function Get-SocialSha256Hex([byte[]]$bytes) {
    $sha = [Security.Cryptography.SHA256]::Create()
    (-join ($sha.ComputeHash($bytes) | ForEach-Object { $_.ToString('x2') }))
}
# A slot's content hash (both launchers alike): SHA-256 over "<path>\0<size>\0<sha256 of the file>\n"
# of each file, sorted by path.
function Get-SocialSlotHash([string]$dir) {
    $text = New-Object Text.StringBuilder
    foreach ($rel in @(Get-SocialFiles $dir)) {
        $bytes = [IO.File]::ReadAllBytes((Join-Path $dir $rel))
        [void]$text.Append("$rel`0$($bytes.Length)`0$(Get-SocialSha256Hex $bytes)`n")
    }
    Get-SocialSha256Hex ([Text.Encoding]::UTF8.GetBytes($text.ToString()))
}
# A slot as one zip (deflate), its files by their paths from the slot's folder.
function New-SocialSlotZip([string]$dir) {
    Add-Type -AssemblyName System.IO.Compression
    $ms = New-Object IO.MemoryStream
    $zip = New-Object IO.Compression.ZipArchive($ms, [IO.Compression.ZipArchiveMode]::Create, $true)
    try {
        foreach ($rel in @(Get-SocialFiles $dir)) {
            $e = $zip.CreateEntry($rel, [IO.Compression.CompressionLevel]::Optimal)
            $w = $e.Open(); try { $b = [IO.File]::ReadAllBytes((Join-Path $dir $rel)); $w.Write($b, 0, $b.Length) } finally { $w.Close() }
        }
    } finally { $zip.Dispose() }
    $ms.ToArray()
}
# A zip of a slot laid out into `$dir` (made new; what was there must have been moved away first).
# Only plain paths inside the folder are taken.
function Expand-SocialSlotZip([byte[]]$bytes, [string]$dir) {
    Add-Type -AssemblyName System.IO.Compression
    $root = [IO.Path]::GetFullPath($dir).TrimEnd('\')
    [void][IO.Directory]::CreateDirectory($root)
    $zip = New-Object IO.Compression.ZipArchive((New-Object IO.MemoryStream (, $bytes)), [IO.Compression.ZipArchiveMode]::Read)
    try {
        foreach ($e in $zip.Entries) {
            if (-not $e.Name) { continue }
            if ($e.FullName -notmatch '^[A-Za-z0-9_.~ -]+(/[A-Za-z0-9_.~ -]+)*$' -or $e.FullName -match '(^|/)\.\.?(/|$)') { throw "unexpected entry in a save: $($e.FullName)" }
            $to = [IO.Path]::GetFullPath((Join-Path $root ($e.FullName.Replace('/', '\'))))
            if (-not $to.StartsWith("$root\", [StringComparison]::OrdinalIgnoreCase)) { throw "unexpected entry in a save: $($e.FullName)" }
            [void][IO.Directory]::CreateDirectory((Split-Path $to))
            $r = $e.Open(); $f = [IO.File]::Create($to)
            try { $r.CopyTo($f) } finally { $f.Close(); $r.Close() }
        }
    } finally { $zip.Dispose() }
}
# The header of a slot's newest version (v<k>\0): title, unix time, progress, autosave.
function Read-SocialSlotHead([string]$dir) {
    $v = @([IO.Directory]::GetDirectories($dir) | ForEach-Object { [IO.Path]::GetFileName($_) } | Where-Object { $_ -match '^v[1-9]\d{0,8}$' } | Sort-Object { [long]$_.Substring(1) } -Descending) | Select-Object -First 1
    $out = @{ title = ''; saved_at = 0; progress = $null; autosave = $false }
    if (-not $v) { return $out }
    $file = [IO.Path]::Combine($dir, $v, '0')
    try {
        $fs = [IO.File]::Open($file, 'Open', 'Read', 'ReadWrite')
        try { $b = New-Object byte[] 0x160; $got = $fs.Read($b, 0, $b.Length) } finally { $fs.Close() }
    } catch { return $out }
    if ($got -lt 0x160 -or [Text.Encoding]::ASCII.GetString($b, 0, 4) -cne 'ASAV') { return $out }
    $end = 0x28; while ($end + 1 -lt 0x158 -and ($b[$end] -ne 0 -or $b[$end + 1] -ne 0)) { $end += 2 }
    $out.title = [Text.Encoding]::Unicode.GetString($b, 0x28, $end - 0x28).Trim()
    $out.saved_at = [long][BitConverter]::ToUInt32($b, 0x20)
    $p = [double][BitConverter]::ToSingle($b, 0x158)
    if (-not [double]::IsNaN($p) -and -not [double]::IsInfinity($p) -and $p -ge 0 -and $p -le 100.5) { $out.progress = [math]::Min(100.0, $p) }
    $out.autosave = [BitConverter]::ToUInt32($b, 0x15c) -eq 15
    $out
}
# The server's name of a save profile: default for the runtime's own data, else the name with every
# sign outside A-Z a-z 0-9 _ . - ~ space as _.
function Get-SocialProfileName([string]$name) { if (-not $name) { 'default' } else { $n = ($name -replace '[^A-Za-z0-9_.~ -]', '_'); if ($n.Length -gt 128) { $n.Substring(0, 128) } else { $n } } }
# The folder name the runtime gives container `$name`: the name, ~, and its 64-bit FNV-1a hash.
function Get-SocialContainerName([string]$name) {
    $h = [Numerics.BigInteger]::Parse('14695981039346656037'); $prime = [Numerics.BigInteger]::Parse('1099511628211'); $mod = [Numerics.BigInteger]::Pow(2, 64)
    foreach ($c in [Text.Encoding]::UTF8.GetBytes($name)) {
        $low = [int][Numerics.BigInteger]::Remainder($h, 256)
        $h = $h - $low + ($low -bxor $c)
        $h = [Numerics.BigInteger]::Remainder($h * $prime, $mod)
    }
    '{0}~{1}' -f $name, ([uint64]$h).ToString('x16')
}

# ---- Settings files (flat `key = value`; sections and comments kept) ----
$script:socialF1Keys = @('language', 'hud_placement', 'hud_scale', 'gps_line', 'gps_line_strength', 'gps_line_colour', 'depth_of_field', 'exposure', 'first_person', 'weather_fix', 'motion_blur', 'motion_blur_limit', 'motion_blur_scale', 'gamma')
function Read-SocialIni([string]$file) {
    $out = [ordered]@{}
    if (-not $file -or -not (Test-Path -LiteralPath $file -PathType Leaf)) { return $out }
    foreach ($line in [IO.File]::ReadAllLines($file)) {
        $t = $line.Trim().TrimStart([char]0xFEFF)
        if (-not $t -or $t.StartsWith(';') -or $t.StartsWith('#') -or $t.StartsWith('[')) { continue }
        $i = $t.IndexOf('='); if ($i -le 0) { continue }
        $k = $t.Substring(0, $i).Trim(); $v = ($t.Substring($i + 1) -split '[;#]', 2)[0].Trim()
        if (-not $out.Contains($k)) { $out[$k] = $v }
    }
    $out
}
# Sets keys of a settings file: the value of an existing line (its inline comment kept), a key it
# lacks appended at the end. The file is written whole (beside it first, then put in its place).
function Set-SocialIni([string]$file, $values) {
    $lines = New-Object 'Collections.Generic.List[string]'
    if (Test-Path -LiteralPath $file -PathType Leaf) { foreach ($l in [IO.File]::ReadAllLines($file)) { $lines.Add($l) } }
    $left = [ordered]@{}; foreach ($k in $values.Keys) { $left[$k] = "$($values[$k])" }
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $l = $lines[$i]; $t = $l.Trim().TrimStart([char]0xFEFF)
        if (-not $t -or $t.StartsWith(';') -or $t.StartsWith('#') -or $t.StartsWith('[')) { continue }
        $eq = $l.IndexOf('='); if ($eq -le 0) { continue }
        $k = $l.Substring(0, $eq).Trim().TrimStart([char]0xFEFF)
        if (-not $left.Contains($k)) { continue }
        $after = $l.Substring($eq + 1); $c = $after.IndexOfAny([char[]]';#')
        $comment = if ($c -ge 0) { ' ' + $after.Substring($c).TrimEnd() } else { '' }
        $lines[$i] = $l.Substring(0, $eq).TrimEnd() + ' = ' + $left[$k] + $comment
        $left.Remove($k)
    }
    foreach ($k in $left.Keys) { $lines.Add("$k = $($left[$k])") }
    $new = "$file.$PID.new"
    [IO.File]::WriteAllText($new, (($lines -join "`r`n") + "`r`n"), (New-Object Text.UTF8Encoding $false))
    if (Test-Path -LiteralPath $file) { [IO.File]::Replace($new, $file, [NullString]::Value) } else { [IO.File]::Move($new, $file) }
}
# The keys of controls.ini that are synced: all but device-bound ones.
function Test-SocialControlKey([string]$key) { $key -cmatch '^[A-Za-z0-9_.-]{1,128}$' -and $key -notmatch 'device|guid|pad_id' }

# ---- Settings sync: what changed here, what to take ----
# `$local` and `$snapshot`: tables "scope:key" -> value. Local changes are values that differ from
# the last synced ones; remote entries for keys not changed here are taken. On the first sync (no
# snapshot) a key the server has is not a change here: where it differs it is to be taken (the
# launcher shows those first and the player decides), and only keys the server lacks go up.
function Get-SocialSettingsPlan($local, $snapshot, $remote) {
    $changes = @(); $take = [ordered]@{}
    $first = $snapshot.Count -eq 0
    $known = @{}; foreach ($e in @($remote)) { if ($e) { $known["$($e.scope):$($e.key)"] = $true } }
    foreach ($k in $local.Keys) {
        if ($first) { if (-not $known.ContainsKey($k)) { $changes += $k } }
        elseif (-not $snapshot.Contains($k) -or "$($snapshot[$k])" -cne "$($local[$k])") { $changes += $k }
    }
    foreach ($e in @($remote)) {
        $k = "$($e.scope):$($e.key)"
        if ($changes -contains $k) { continue }
        if (-not $local.Contains($k) -or "$($local[$k])" -cne "$($e.value)") { $take[$k] = "$($e.value)" }
    }
    @{ changes = $changes; take = $take }
}

# ---- Achievements of the story (achievements.txt beside the saves) ----
function Read-SocialAchievements([string]$file) {
    $out = [ordered]@{}
    if (-not $file -or -not (Test-Path -LiteralPath $file -PathType Leaf)) { return $out }
    foreach ($line in [IO.File]::ReadAllLines($file)) {
        $t = $line.Trim().TrimStart([char]0xFEFF); if (-not $t -or $t.StartsWith('#')) { continue }
        $f = $t -split '\s+'
        $id = 0L; $pct = 0; $when = 0L
        if ($f.Count -lt 2 -or -not [long]::TryParse($f[0], [ref]$id) -or -not [int]::TryParse($f[1], [ref]$pct)) { continue }
        if ($f.Count -ge 3) { [void][long]::TryParse($f[2], [ref]$when) }
        $out["$id"] = @{ percent = [math]::Min(100, $pct); when = $when }
    }
    $out
}
# The entries as the API takes them.
function Get-SocialAchievementEntries($kept) {
    @(foreach ($id in $kept.Keys) {
            $w = $kept[$id].when
            @{ id = "$id"; percent = [double]$kept[$id].percent; unlocked_at = $(if ($w -gt 0) { [DateTimeOffset]::FromUnixTimeSeconds($w).UtcDateTime.ToString('yyyy-MM-ddTHH:mm:ssZ') } else { $null }) }
        })
}
# The server's story entries merged into the file: only what the file lacks or has lower. Whether it wrote.
function Merge-SocialAchievements([string]$file, $remote) {
    $kept = Read-SocialAchievements $file; $changed = $false
    foreach ($e in @($remote)) {
        $id = "$($e.id)"; if ($id -notmatch '^\d{1,10}$') { continue }
        $pct = [int][math]::Floor([double]$e.percent); $when = 0L
        if ($e.unlocked_at) { try { $when = [DateTimeOffset]::Parse("$($e.unlocked_at)", [Globalization.CultureInfo]::InvariantCulture).ToUnixTimeSeconds() } catch { } }
        if (-not $kept.Contains($id) -or $kept[$id].percent -lt $pct) { $kept[$id] = @{ percent = $pct; when = $(if ($pct -ge 100) { $when } else { 0 }) }; $changed = $true }
    }
    if (-not $changed) { return $false }
    $text = "# achievements: id, percent, unix time of 100 %`n" + (-join @($kept.Keys | Sort-Object { [long]$_ } | ForEach-Object { "$_`t$($kept[$_].percent)`t$($kept[$_].when)`n" }))
    [void][IO.Directory]::CreateDirectory((Split-Path $file))
    $new = "$file.$PID.new"; [IO.File]::WriteAllText($new, $text, (New-Object Text.UTF8Encoding $false))
    if (Test-Path -LiteralPath $file) { [IO.File]::Replace($new, $file, [NullString]::Value) } else { [IO.File]::Move($new, $file) }
    $true
}

# ---- The local control channel (design §8.5) ----
# The pipe's side: a background runspace that waits for the game, reads its lines into `inbox`
# and writes what lands in `outbox`; the launcher's thread answers (Step-SocialChannel). The pipe
# is the current user's alone, and its name is new each launcher start.
function New-SocialChannel {
    $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
    $b = New-Object byte[] 16; $rng.GetBytes($b); $name = 'palmline-social-' + (-join ($b | ForEach-Object { $_.ToString('x2') }))
    $k = New-Object byte[] 32; $rng.GetBytes($k); $key = -join ($k | ForEach-Object { $_.ToString('x2') })
    $shared = [hashtable]::Synchronized(@{ name = $name; stop = $false; inbox = (New-Object 'Collections.Concurrent.ConcurrentQueue[object]'); outbox = (New-Object 'Collections.Concurrent.ConcurrentQueue[string]'); conn = 0; closeConn = 0; error = '' })
    @{ name = $name; key = $key; shared = $shared; ps = $null; badKeys = 0; conns = @{}; queue = (New-Object Collections.ArrayList); busy = 0; n = 0; notes = (New-Object Collections.ArrayList); closed = $false }
}
$script:socialPipeCode = {
    param($shared)
    Add-Type -AssemblyName System.Core
    $me = [Security.Principal.WindowsIdentity]::GetCurrent().User
    $sec = New-Object IO.Pipes.PipeSecurity
    $sec.AddAccessRule((New-Object IO.Pipes.PipeAccessRule($me, [IO.Pipes.PipeAccessRights]::FullControl, [Security.AccessControl.AccessControlType]::Allow)))
    $id = 0
    while (-not $shared.stop) {
        try {
            $server = New-Object IO.Pipes.NamedPipeServerStream($shared.name, [IO.Pipes.PipeDirection]::InOut, 1, [IO.Pipes.PipeTransmissionMode]::Byte, [IO.Pipes.PipeOptions]::Asynchronous, 16384, 16384, $sec)
        } catch { $shared.error = $_.Exception.Message; return }
        try {
            $wait = $server.WaitForConnectionAsync()
            while (-not $wait.IsCompleted -and -not $shared.stop) { Start-Sleep -Milliseconds 50 }
            if ($shared.stop) { break }
            $id++; $shared.conn = $id
            $reader = New-Object IO.StreamReader($server, (New-Object Text.UTF8Encoding $false), $false, 4096, $true)
            $writer = New-Object IO.StreamWriter($server, (New-Object Text.UTF8Encoding $false), 4096, $true); $writer.NewLine = "`n"
            $shared.inbox.Enqueue(@{ conn = $id; kind = 'open' })
            $read = $reader.ReadLineAsync()
            while (-not $shared.stop -and $server.IsConnected -and $shared.closeConn -ne $id) {
                $line = $null
                while ($shared.outbox.TryDequeue([ref]$line)) { $writer.WriteLine($line) }
                try { $writer.Flush() } catch { break }
                if ($read.IsCompleted) {
                    if ($read.IsFaulted -or $null -eq $read.Result) { break }
                    $text = $read.Result
                    if ($text.Length -gt 16384) { break }
                    $shared.inbox.Enqueue(@{ conn = $id; kind = 'line'; text = $text })
                    $read = $reader.ReadLineAsync()
                } else { Start-Sleep -Milliseconds 15 }
            }
            # (What is still to be said goes out before the end.)
            $line = $null; try { while ($shared.outbox.TryDequeue([ref]$line)) { $writer.WriteLine($line) }; $writer.Flush() } catch { }
        } catch { } finally {
            $shared.inbox.Enqueue(@{ conn = $id; kind = 'close' })
            $shared.conn = 0
            try { $server.Dispose() } catch { }
        }
    }
}
function Start-SocialChannel($channel) {
    $ps = [PowerShell]::Create()
    [void]$ps.AddScript($script:socialPipeCode.ToString()).AddArgument($channel.shared)
    $channel.handle = $ps.BeginInvoke(); $channel.ps = $ps
    $channel
}
function Stop-SocialChannel($channel) {
    if (-not $channel -or -not $channel.ps) { return }
    $channel.shared.stop = $true
    # (A wait for the game that is still open ends with a connection of our own.)
    try { $c = New-Object IO.Pipes.NamedPipeClientStream('.', $channel.name, [IO.Pipes.PipeDirection]::InOut); $c.Connect(200); $c.Dispose() } catch { }
    try { [void]$channel.handle.AsyncWaitHandle.WaitOne(2000) } catch { }
    try { $channel.ps.Dispose() } catch { }
    $channel.ps = $null
}
# A line to the game (once it said hello).
function Send-SocialChannel($channel, $object) {
    if (-not $channel -or -not $channel.shared.conn) { return }
    $c = $channel.conns[[int]$channel.shared.conn]
    if (-not $c -or -not $c.ready) { return }
    $channel.shared.outbox.Enqueue((ConvertTo-SocialJson $object))
}
# The answer to a request handed to the server (`$reply` from Step-SocialChannel).
function Complete-SocialChannel($reply, $data, [string]$code = '', [string]$message = '') {
    $reply.channel.busy = [math]::Max(0, $reply.channel.busy - 1)
    Send-SocialAnswer $reply.channel $reply.id $data $code $message
}
function Send-SocialAnswer($channel, $id, $data, [string]$code = '', [string]$message = '') {
    $o = if ($code) { [ordered]@{ id = $id; ok = $false; error = $code; message = $message } } else { [ordered]@{ id = $id; ok = $true; data = $data } }
    $channel.shared.outbox.Enqueue((ConvertTo-SocialJson $o))
}
# A notification: kept (the last 100) and pushed.
function Push-SocialNote($channel, [string]$kind, [string]$text, $data) {
    if (-not $channel) { return }
    $channel.n++
    $note = [ordered]@{ push = $kind; n = $channel.n; at = [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ'); text = $text; data = $data }
    [void]$channel.notes.Add($note); while ($channel.notes.Count -gt 100) { $channel.notes.RemoveAt(0) }
    Send-SocialChannel $channel $note
}
# The limits of one connection (§8.5): `true` where the request may go on.
function Test-SocialChannelRate($c, [string]$op, [double]$now) {
    $c.times = @($c.times | Where-Object { $_ -gt $now - 60 })
    if (@($c.times | Where-Object { $_ -gt $now - 1 }).Count -ge 10 -or $c.times.Count -ge 300) { return $false }
    if ($op -eq 'crew_send') {
        $c.sends = @($c.sends | Where-Object { $_ -gt $now - 60 })
        if (@($c.sends | Where-Object { $_ -gt $now - 2 }).Count -or $c.sends.Count -ge 20) { return $false }
        $c.sends += $now
    }
    if ($op -eq 'invite_accept') { if ($c.lastAccept -gt $now - 5) { return $false }; $c.lastAccept = $now }
    $c.times += $now
    $true
}
# One pass: the lines that came, answered. `$api` is called for what needs the server:
# & $api <op> <request> <reply>; the answer is given later by Complete-SocialChannel <reply> ...
# `$account` is what hello answers with ($null: not signed in, so the game hears it is offline).
function Step-SocialChannel($channel, $api, $account, [double]$now) {
    if (-not $channel) { return }
    $item = $null
    while ($channel.shared.inbox.TryDequeue([ref]$item)) {
        $cid = [int]$item.conn
        if ($item.kind -eq 'open') { $channel.conns[$cid] = @{ ready = $false; since = $now; times = @(); sends = @(); lastAccept = -100.0 }; continue }
        if ($item.kind -eq 'close') { $channel.conns.Remove($cid); continue }
        $c = $channel.conns[$cid]; if (-not $c) { continue }
        $req = $null; try { $req = $item.text | ConvertFrom-Json } catch { }
        $id = if ($req -and $null -ne $req.id) { $req.id } else { $null }
        if (-not $req -or -not $req.op) { Send-SocialAnswer $channel $id $null 'bad_request' 'one JSON object with op per line'; continue }
        $op = "$($req.op)"
        if (-not $c.ready) {
            if ($op -ne 'hello') { Send-SocialAnswer $channel $id $null 'not_ready' 'hello first'; continue }
            if ("$($req.key)" -cne $channel.key) {
                $channel.badKeys++
                Send-SocialAnswer $channel $id $null 'bad_key' 'wrong key'
                $channel.shared.closeConn = $cid
                if ($channel.badKeys -ge 5) { $channel.closed = $true; $channel.shared.stop = $true }
                continue
            }
            if (-not $account) { Send-SocialAnswer $channel $id $null 'offline' 'Social is off or not signed in'; $channel.shared.closeConn = $cid; continue }
            $c.ready = $true
            Send-SocialAnswer $channel $id ([ordered]@{ proto = 1; social = 'on'; account = $account })
            continue
        }
        if (-not (Test-SocialChannelRate $c $op $now)) { Send-SocialAnswer $channel $id $null 'rate_limited' 'too many requests'; continue }
        switch ($op) {
            'bye' { $channel.shared.closeConn = $cid; continue }
            'notifications' {
                $after = 0; [void][int]::TryParse("$($req.after)", [ref]$after)
                Send-SocialAnswer $channel $id ([ordered]@{ notifications = @($channel.notes | Where-Object { $_.n -gt $after }); next = $channel.n }); continue
            }
            { $_ -in 'friends', 'invites', 'invite_accept', 'invite_decline', 'crew_messages', 'crew_send', 'set_state' } {
                if ($op -in 'invite_accept', 'invite_decline' -and "$($req.invite)" -notmatch '^\d{1,20}$') { Send-SocialAnswer $channel $id $null 'bad_request' 'invite is an invite id'; continue }
                if ($op -eq 'crew_send' -and ("$($req.body)".Trim().Length -eq 0 -or "$($req.body)".Length -gt 500)) { Send-SocialAnswer $channel $id $null 'bad_request' 'body is 1 to 500 characters'; continue }
                if ($op -eq 'set_state' -and "$($req.state)" -notin 'story', 'mp') { Send-SocialAnswer $channel $id $null 'bad_request' 'state is story or mp'; continue }
                # (4 at once go to the server, 20 more wait: the background calls' pool holds 4.)
                if ($channel.busy -ge 24) { Send-SocialAnswer $channel $id $null 'rate_limited' 'the launcher is busy'; continue }
                $channel.busy++
                & $api $op $req @{ channel = $channel; id = $id }
                continue
            }
            default { Send-SocialAnswer $channel $id $null 'unknown_op' "no op $op" }
        }
    }
    # (A connection that said no hello within 5 s is closed.)
    foreach ($cid in @($channel.conns.Keys)) { $c = $channel.conns[$cid]; if (-not $c.ready -and $now - $c.since -gt 5) { $channel.shared.closeConn = $cid } }
}
