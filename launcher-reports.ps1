# Log reports: after each session the logs, packed as "Pack the logs" packs them (launcher-history.ps1,
# the same work and the same replacements: the user's folder, the user's and the computer's name,
# the game's folder and every IP address), go to the project's server; only where the player said
# yes to it. Read into launcher.ps1 after the other parts (it uses that file's window, texts,
# settings and functions; it is not run by itself).
#
# The player's choice (launcher.json, logReports): '' not asked yet, 'on', 'off'. Asked once, at the
# first start of a window where a server is named (see Get-ReportServer; without one nothing is
# asked and the question comes at a later start) (no question with -Shot, -Poke, -Start and the
# other ways of running without the player); closing the question is "no". It can be changed on
# the first tab under Settings, LOGS. Off, nothing is packed for a report and no report is sent:
# the launcher makes no call for reports at all. The choice is its own: Social need not be on.
#
# With it on, a session that ended (by itself, crashed or ended here) gets a report:
#   - a number of its own, PL- and six hexadecimal digits from Windows' random numbers (nothing
#     of the PC or the player is in it), said in the lines and in the history;
#   - the zip in reports\<number>.zip in the launcher's data folder (%LOCALAPPDATA%\VIctory-Launcher,
#     nothing elsewhere), with its state in reports\reports.json: packing, waiting, sent, refused,
#     deleted. The ten newest are kept; an older one's zip is removed with its entry.
#   - at most 1,000,000 bytes: each file at most its last 4 MB at first; where the zip is still
#     larger, the largest file is cut to half of what was taken of it (its end stays), and it is
#     packed again (ten times at most; then it is not sent, and the history says so).
# Sent to the server Social uses (VICTORY_SOCIAL_SERVER, the player's own address, the package's
# social-source.txt, else the project's server https://palmline.eu; https only, http only for this
# PC itself), which keeps a report 30 days: POST /v1/log-reports with the zip, and in headers the
# report's number, the launcher's version, the runtime's build, the graphics card, the exit code
# and the session's length. Nothing else: no account, no token, no cookie. Answered with the
# report's id and a token to delete it, both kept with the report. While no server is named or
# none answers, reports wait (one quiet line, no window) and are tried again every 10 minutes and
# at each start. A refusal by the server (too large, not a zip it takes) is kept as such and not
# tried again. "Delete report" in the history sends DELETE with that token (a report still
# waiting is only removed here).
#
# Messages of the project's team about a report (only while the choice is on): at the start of
# the window and after each session, at most every 30 minutes, each report sent in the last 30
# days that the server still has is asked for them: GET /v1/log-reports/<id>/replies with its
# token as the bearer (the same token that deletes it; nothing else goes with it). A new message
# is shown on the Play page and kept in the history, as plain text (no markup; a link only where
# it is one of the project's website, else it is taken out), then said to be read: POST
# .../replies/<reply id>/read with the same token. Messages shown are kept with the report and not
# shown again. 404: the report is gone, not asked again. No answer, an error: nothing is said.
# A message may suggest changes (rt_off, rt_on, fg_off, upscaler_off, native16_off,
# safe_mode_next, tdr_delay, pack_logs, update_package; any other is left out): each is a button
# that does nothing until it is clicked and its change is confirmed, and each is undone with the
# setting it changes.
#
# For whoever changes it (-Poke): reports=ask with -Shot renders the question to -ShotOut;
# reports=on and reports=off set the choice; reports=pack packs a report now as after a session;
# reports=send sends the waiting ones now; reports=delete:<number> deletes one; reports=list prints
# the list; reports=show (with -Shot) scrolls the part LOGS into view. Each of these waits for what
# it does (no work beside the window).

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            lrAskTitle = 'Dürfen wir uns deine Logs ansehen?'
            lrAskText = 'Nach jeder Sitzung packt der Launcher die Protokolle des Spiels und des Launchers in eine Zip-Datei. Vorher ersetzt er deinen Benutzernamen, den Namen deines PCs, deinen Spielordner und IP-Adressen durch Platzhalter. Spielstände und Dateien des Spiels sind nie dabei. Die Datei geht verschlüsselt an unseren Server, nur wir können sie dort lesen, und nach 30 Tagen wird sie gelöscht. Deine IP-Adresse speichern wir nicht. Mit der Berichtsnummer, die der Launcher dir zeigt, kannst du jederzeit die Löschung verlangen. Aus den Logs berechnete Durchschnitts-fps je Karte können anonym in der öffentlichen Übersicht auf unserer Webseite erscheinen.'
            lrAskWhere = 'Änderbar unter Einstellungen → Logs.'
            lrAskYes = 'Ja, Logs senden'; lrAskNo = 'Nein, danke'
            lrHead = 'LOGS'
            lrOn = 'Nach jeder Sitzung senden'; lrOff = 'Nicht senden'
            lrWeb = 'Deine Log-Berichte im Web'
            lrShowLast = 'Letzten Bericht ansehen'; lrShowLastTip = 'Zeigt die Zip-Datei des letzten Berichts im Explorer: {0}'
            lrWaiting = 'Berichte warten: kein Server erreichbar.'
            lrState_packing = 'Bericht {0} wird gepackt …'
            lrState_waiting = 'Bericht {0} wartet auf den Server'
            lrState_sent = 'Bericht {0} gesendet'
            lrState_refused = 'Bericht {0} vom Server abgelehnt ({1})'
            lrState_tooLarge = 'Bericht {0} nicht gesendet: auch gekürzt zu groß'
            lrState_missing = 'Bericht {0} nicht gesendet: seine Datei fehlt'
            lrState_deleted = 'Bericht {0} gelöscht'
            lrState_gone = 'Bericht {0}'
            lrDelete = 'Bericht löschen'; lrDeleteTip = 'Löscht den Bericht auf dem Server (und hier). Ein Bericht, der noch wartet, wird nur hier gelöscht.'
            lrDeleteFailed = 'Bericht {0} nicht gelöscht: {1}'
            lrPackFailed = 'Bericht nicht gepackt: {0}'
            lrExpires = 'auf dem Server bis {0}'
            replyHead = 'Nachricht vom Palmline-Team zu deinem Bericht {0}'
            hReply = 'Nachricht vom Palmline-Team zu deinem Bericht {0} ({1}): {2}'
            replyLinkGone = '[Link entfernt]'; replyLink = 'Öffnen: {0}'; replyHide = 'Ausblenden'
            replyAskTitle = 'Vorschlag des Palmline-Teams übernehmen?'; replyAskYes = 'Übernehmen'; replyAskNo = 'Abbrechen'
            replyDo_rt_off = 'Raytracing ausschalten'; replyDo_rt_on = 'Raytracing einschalten'; replyDo_fg_off = 'Frame Generation ausschalten'
            replyDo_upscaler_off = 'Hochskalierer der Laufzeit ausschalten'; replyDo_native16_off = 'Native 16-Bit-Shader ausschalten'
            replyDo_safe_mode_next = 'Nächsten Start im sicheren Modus'; replyDo_tdr_delay = 'Wartezeit der Grafikkarte (TDR) ansehen'
            replyDo_pack_logs = 'Logs packen'; replyDo_update_package = 'Nach Updates suchen'
            replyAsk_rt_off = 'Raytracing wird ausgeschaltet; das Spiel nimmt dann das Ersatzlicht. Zurück geht es unter Einstellungen mit dem Schalter „Raytracing“.'
            replyAsk_rt_on = 'Raytracing wird eingeschaltet. Zurück geht es unter Einstellungen mit dem Schalter „Raytracing“.'
            replyAsk_fg_off = 'Frame Generation wird ausgeschaltet. Zurück geht es unter Einstellungen bei „Frame Generation“.'
            replyAsk_upscaler_off = 'Der Hochskalierer der Laufzeit (DLSS, FSR, XeSS oder DittoSR) wird ausgeschaltet; das Spiel nimmt dann seinen eigenen. Zurück geht es unter Einstellungen bei „Hochskalierer“.'
            replyAsk_native16_off = 'Die nativen 16-Bit-Shader werden ausgeschaltet; beim nächsten Start baut die Laufzeit ihre Pipelines einmal neu (einige Minuten). Zurück geht es unter Einstellungen mit dem Schalter „Native 16-Bit-Shader“.'
            replyAsk_safe_mode_next = 'Der nächste Start läuft im sicheren Modus, ohne die neueren, schnelleren Wege; danach ist er wieder aus. Zurück geht es vorher unter Einstellungen mit dem Schalter „Sicherer Modus“.'
            replyAsk_tdr_delay = 'Der PC-Check öffnet sich bei der Zeile „Wartezeit der Grafikkarte“: Dort steht, was sie bedeutet, und der Knopf, der sie ändert. Von selbst wird nichts geändert.'
            replyAsk_pack_logs = 'Die Logs werden jetzt in eine Zip-Datei gepackt, wie mit „Logs packen“ im Verlauf; dein Benutzername, PC-Name, Spielordner und IP-Adressen werden dabei ersetzt. Gesendet wird nichts.'
            replyAsk_update_package = 'Der Launcher sucht jetzt nach einem Update des Pakets. Installiert wird nur, was du danach selbst bestätigst.'
            replyDone_rt_off = 'Raytracing ausgeschaltet (Vorschlag des Palmline-Teams).'; replyDone_rt_on = 'Raytracing eingeschaltet (Vorschlag des Palmline-Teams).'
            replyDone_fg_off = 'Frame Generation ausgeschaltet (Vorschlag des Palmline-Teams).'; replyDone_upscaler_off = 'Hochskalierer der Laufzeit ausgeschaltet (Vorschlag des Palmline-Teams).'
            replyDone_native16_off = 'Native 16-Bit-Shader ausgeschaltet (Vorschlag des Palmline-Teams).'; replyDone_safe_mode_next = 'Der nächste Start läuft im sicheren Modus (Vorschlag des Palmline-Teams).'
            replyTdrSaid = 'PC-Check: Die Zeile „Wartezeit der Grafikkarte“ sagt, was sie bedeutet; geändert wird sie nur mit ihrem Knopf.'
            replySafeOver = 'Sicherer Modus wieder aus: Er war nur für diesen einen Start.'
        }
        en = @{
            lrAskTitle = 'May we look at your logs?'
            lrAskText = 'After every session the launcher packs the logs of the game and of the launcher into a zip file. Before that it replaces your user name, your PC''s name, your game folder and IP addresses with placeholders. Saves and the game''s files are never in it. The file goes encrypted to our server, only we can read it there, and it is deleted after 30 days. We do not store your IP address. With the report number the launcher shows you, you can ask for it to be deleted at any time. Average fps per graphics card, calculated from the logs, may appear anonymously in the public overview on our website.'
            lrAskWhere = 'You can change this under Settings → Logs.'
            lrAskYes = 'Yes, send logs'; lrAskNo = 'No, thanks'
            lrHead = 'LOGS'
            lrOn = 'Send after every session'; lrOff = 'Do not send'
            lrWeb = 'Your log reports on the web'
            lrShowLast = 'View the last report'; lrShowLastTip = 'Shows the last report''s zip file in Explorer: {0}'
            lrWaiting = 'Reports are waiting: no server reachable.'
            lrState_packing = 'Report {0} is being packed …'
            lrState_waiting = 'Report {0} is waiting for the server'
            lrState_sent = 'Report {0} sent'
            lrState_refused = 'Report {0} refused by the server ({1})'
            lrState_tooLarge = 'Report {0} not sent: too large even when cut'
            lrState_missing = 'Report {0} not sent: its file is missing'
            lrState_deleted = 'Report {0} deleted'
            lrState_gone = 'Report {0}'
            lrDelete = 'Delete report'; lrDeleteTip = 'Deletes the report on the server (and here). A report that is still waiting is only deleted here.'
            lrDeleteFailed = 'Report {0} not deleted: {1}'
            lrPackFailed = 'Report not packed: {0}'
            lrExpires = 'on the server until {0}'
            replyHead = 'Message from the Palmline team about your report {0}'
            hReply = 'Message from the Palmline team about your report {0} ({1}): {2}'
            replyLinkGone = '[link removed]'; replyLink = 'Open: {0}'; replyHide = 'Hide'
            replyAskTitle = 'Take the Palmline team''s suggestion?'; replyAskYes = 'Take it'; replyAskNo = 'Cancel'
            replyDo_rt_off = 'Turn ray tracing off'; replyDo_rt_on = 'Turn ray tracing on'; replyDo_fg_off = 'Turn frame generation off'
            replyDo_upscaler_off = 'Turn the runtime''s upscaler off'; replyDo_native16_off = 'Turn native 16-bit shaders off'
            replyDo_safe_mode_next = 'Next start in safe mode'; replyDo_tdr_delay = 'See the graphics card''s time limit (TDR)'
            replyDo_pack_logs = 'Pack the logs'; replyDo_update_package = 'Check for updates'
            replyAsk_rt_off = 'Ray tracing is turned off; the game then takes the substitute light. To undo it, use the "Ray tracing" switch under Settings.'
            replyAsk_rt_on = 'Ray tracing is turned on. To undo it, use the "Ray tracing" switch under Settings.'
            replyAsk_fg_off = 'Frame generation is turned off. To undo it, use "Frame generation" under Settings.'
            replyAsk_upscaler_off = 'The runtime''s upscaler (DLSS, FSR, XeSS or DittoSR) is turned off; the game then takes its own. To undo it, use "Upscaler" under Settings.'
            replyAsk_native16_off = 'Native 16-bit shaders are turned off; at the next start the runtime rebuilds its pipelines once (a few minutes). To undo it, use the "Native 16-bit shaders" switch under Settings.'
            replyAsk_safe_mode_next = 'The next start runs in safe mode, without the newer, faster paths; after it, safe mode is off again. To undo it before then, use the "Safe mode" switch under Settings.'
            replyAsk_tdr_delay = 'The PC check opens at the line "graphics card time limit": it says what it means and has the button that changes it. Nothing is changed by itself.'
            replyAsk_pack_logs = 'The logs are packed into a zip file now, as "Pack the logs" in the history does; your user name, PC name, game folder and IP addresses are replaced in it. Nothing is sent.'
            replyAsk_update_package = 'The launcher checks for an update of the package now. Only what you confirm afterwards is installed.'
            replyDone_rt_off = 'Ray tracing turned off (the Palmline team''s suggestion).'; replyDone_rt_on = 'Ray tracing turned on (the Palmline team''s suggestion).'
            replyDone_fg_off = 'Frame generation turned off (the Palmline team''s suggestion).'; replyDone_upscaler_off = 'The runtime''s upscaler turned off (the Palmline team''s suggestion).'
            replyDone_native16_off = 'Native 16-bit shaders turned off (the Palmline team''s suggestion).'; replyDone_safe_mode_next = 'The next start runs in safe mode (the Palmline team''s suggestion).'
            replyTdrSaid = 'PC check: the line "graphics card time limit" says what it means; it is changed only with its button.'
            replySafeOver = 'Safe mode off again: it was for that one start only.'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}

# ---- The choice, the list ----
if ("$($config.logReports)" -notin 'on', 'off') { $config.logReports = '' }
$script:reportsDir = Join-Path $state 'reports'
$script:reportsFile = Join-Path $script:reportsDir 'reports.json'
# (At most 1,000,000 bytes a zip: the server takes 1 MiB, this leaves room.)
$script:reportMost = 1000000
$script:reportKept = 10
$script:reports = New-Object Collections.ArrayList
# What is running beside the window: the packing of one report, one call to the server.
$script:reportPack = $null; $script:reportNet = $null
$script:reportNextTry = 0.0; $script:reportQuietSaid = $false
function Read-Reports {
    $script:reports.Clear()
    if (-not (Test-Path -LiteralPath $script:reportsFile -PathType Leaf)) { return }
    try {
        foreach ($e in @((Get-Content -LiteralPath $script:reportsFile -Raw -Encoding UTF8 | ConvertFrom-Json))) {
            $t = ConvertTo-Table $e
            if ("$($t.number)" -match '^PL-[0-9A-F]{6}$') { [void]$script:reports.Add($t) }
        }
    } catch { }
    # (A report whose packing a closed window cut off: whole where its zip is there, else lost.)
    foreach ($r in $script:reports) {
        if ($r.state -eq 'packing') { if (Test-Path -LiteralPath (Get-ReportZip $r.number) -PathType Leaf) { $r.state = 'waiting' } else { $r.state = 'refused'; $r.why = 'missing' } }
    }
    foreach ($f in @(Get-ChildItem -LiteralPath $script:reportsDir -ErrorAction SilentlyContinue | Where-Object { $_.Name -like '*.partial' -or $_.Name -like '*-stage' })) { Remove-Item -LiteralPath $f.FullName -Recurse -Force -ErrorAction SilentlyContinue }
}
function Save-Reports {
    if (-not $keep) { return }
    # (The ten newest are kept; an older one's zip goes with it.)
    while ($script:reports.Count -gt $script:reportKept) {
        $old = $script:reports[0]; $script:reports.RemoveAt(0)
        Remove-Item -LiteralPath (Get-ReportZip $old.number) -ErrorAction SilentlyContinue
    }
    try {
        if (-not (Test-Path -LiteralPath $script:reportsDir)) { New-Item -ItemType Directory -Force $script:reportsDir | Out-Null }
        Write-Whole $script:reportsFile ((ConvertTo-Json @($script:reports) -Depth 8) + "`r`n")
    } catch { }
}
function Get-ReportZip($number) { Join-Path $script:reportsDir "$number.zip" }
function Get-Report($number) { @($script:reports | Where-Object { $_.number -eq "$number" })[0] }
# A new number: PL- and six hexadecimal digits from Windows' random numbers, none taken yet.
function New-ReportNumber {
    $rng = New-Object Security.Cryptography.RNGCryptoServiceProvider
    try {
        for (;;) {
            $b = New-Object byte[] 3; $rng.GetBytes($b)
            $n = 'PL-' + (-join @($b | ForEach-Object { $_.ToString('X2') }))
            if (-not (Get-Report $n) -and -not (Test-Path -LiteralPath (Get-ReportZip $n))) { return $n }
        }
    } finally { $rng.Dispose() }
}

# ---- The server ----
# An address as reports take it: https always, http only for this PC itself. '' for anything else.
function Get-ReportUrl([string]$url) {
    $u = "$url".Trim().TrimEnd('/')
    $parsed = $null
    if (-not $u -or -not [Uri]::TryCreate($u, [UriKind]::Absolute, [ref]$parsed)) { return '' }
    if ($parsed.Scheme -eq 'https') { return $u }
    if ($parsed.Scheme -eq 'http' -and $parsed.Host -in 'localhost', '127.0.0.1', '[::1]', '::1') { return $u }
    ''
}
# The server Social uses: its own choice where launcher-social.ps1 is read (Get-SocialServer),
# else the same order without it: VICTORY_SOCIAL_SERVER, the player's address, the first line of a
# package's social-source.txt (the runtime's package, the runtime's folder and the one above, the
# launcher's folder and the one above), else the project's server ($script:projectServer).
function Get-ReportServer {
    if (Get-Command Get-SocialServer -ErrorAction SilentlyContinue) { return (Get-ReportUrl "$((Get-SocialServer).url)") }
    if ("$env:VICTORY_SOCIAL_SERVER".Trim()) { return (Get-ReportUrl "$env:VICTORY_SOCIAL_SERVER") }
    if ("$($config.socialServer)".Trim()) { return (Get-ReportUrl "$($config.socialServer)") }
    $dirs = @()
    if ($script:kinPackage) { $dirs += $script:kinPackage }
    if ($script:victory) { $d = Split-Path "$($script:victory)"; $dirs += $d; $dirs += (Split-Path $d) }
    $dirs += @($PSScriptRoot, (Split-Path $PSScriptRoot))
    foreach ($d in @($dirs | Where-Object { $_ } | Select-Object -Unique)) {
        $file = Join-Path $d 'social-source.txt'
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { continue }
        $line = @(Get-Content -LiteralPath $file -ErrorAction SilentlyContinue | ForEach-Object { "$_".Trim() } | Where-Object { $_ -and -not $_.StartsWith('#') }) | Select-Object -First 1
        if ($line) { return (Get-ReportUrl $line) }
    }
    Get-ReportUrl "$script:projectServer"
}
# The project's page for log reports (/reports/), only where reports go to the project's server.
function Get-ReportWebPage {
    $u = Get-ReportServer
    if (-not $u -or -not $script:projectServer -or $u -ne (Get-ReportUrl "$script:projectServer")) { return '' }
    "$u/reports/"
}

# ---- The work beside the window ----
# Packing a report: the work of "Pack the logs" (`$packText`), again with a file cut to half of
# what was taken of it as long as the zip is larger than `$most` (ten times at most): the copy of
# the oldest session first (its end kept, as of every file), else the largest file.
# Gives back what that work gives, with `size` (the zip's bytes), `tooLarge` and the graphics
# cards' names (`card`, for the header).
$script:reportWork = {
    param($job, $packText, $most)
    $pack = [scriptblock]::Create($packText)
    $result = $null
    for ($try = 1; ; $try++) {
        $result = & $pack $job
        if ($result.error) { break }
        $size = (Get-Item -LiteralPath $job.zip).Length
        $result.size = $size
        if ($size -le $most) { break }
        $taken = @($result.files | Where-Object { [long]$_.size -gt 0 } | ForEach-Object { $n = $_.name; @{ name = $n; bytes = [math]::Min([long]$_.size, [long]$_.cap); age = [int](@($job.files | Where-Object { $_.name -eq $n })[0].age) } } | Sort-Object { $_.bytes } -Descending)
        # (The copies of older sessions are cut first, the oldest first (`age`, Get-PackJob); then the largest file.)
        $older = @($taken | Where-Object { $_.age -gt 1 -and $_.bytes -gt 4096 } | Sort-Object { $_.age } -Descending)
        if ($older.Count) { $taken = @($older[0]) + @($taken | Where-Object { $_.name -ne $older[0].name }) }
        $file = if ($taken.Count) { @($job.files | Where-Object { $_.name -eq $taken[0].name })[0] }
        if ($try -ge 10 -or -not $file -or $taken[0].bytes -le 4096) {
            [IO.File]::Delete($job.zip); $result.error = 'too_large'; $result.tooLarge = $true; break
        }
        $file.cap = [long][math]::Floor($taken[0].bytes / 2)
    }
    $result.card = ''
    try { $result.card = (@(Get-CimInstance Win32_VideoController -Property Name -ErrorAction Stop | ForEach-Object { "$($_.Name)".Trim() } | Where-Object { $_ -and $_ -notmatch 'Basic Display|Basic Render|Remote Display|Virtual' }) -join ' + ') } catch { }
    $result
}
# One call to the server: `$file` (a zip) is sent as the body, `$headers` with it, `$token` as
# the bearer. What came back: status (0: no answer), body, error.
$script:reportNetWork = {
    param($method, $url, $file, $headers, $token)
    $out = @{ status = 0; body = ''; error = '' }
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $req = [Net.HttpWebRequest]::Create($url)
        $req.Method = $method; $req.UserAgent = 'VIctory-Launcher'; $req.Timeout = 60000; $req.ReadWriteTimeout = 60000
        $req.Accept = 'application/json'; $req.KeepAlive = $false; $req.AllowAutoRedirect = $false
        if ($req.Proxy) { $req.Proxy.Credentials = [Net.CredentialCache]::DefaultCredentials }
        if ($token) { $req.Headers['Authorization'] = "Bearer $token" }
        foreach ($k in @($headers.Keys)) { if ("$($headers[$k])") { $req.Headers[$k] = "$($headers[$k])" } }
        if ($file) {
            $bytes = [IO.File]::ReadAllBytes($file)
            $req.ContentType = 'application/zip'; $req.ContentLength = $bytes.Length
            $s = $req.GetRequestStream(); try { $s.Write($bytes, 0, $bytes.Length) } finally { $s.Close() }
        } elseif ($method -eq 'POST') { $req.ContentLength = 0 }
        $resp = $null
        try { $resp = $req.GetResponse() } catch [Net.WebException] { $resp = $_.Exception.Response; if (-not $resp) { throw } }
        try {
            $out.status = [int]$resp.StatusCode
            $sr = New-Object IO.StreamReader $resp.GetResponseStream(); try { $out.body = $sr.ReadToEnd() } finally { $sr.Close() }
        } finally { $resp.Close() }
    } catch { $why = $_.Exception; while ($why.InnerException) { $why = $why.InnerException }; $out.error = "$($why.Message)".Trim() }
    $out
}
# Runs a piece of work beside the window, or here and now (`$now`: the pokes).
function Start-ReportWork($work, [object[]]$arguments, [switch]$Now) {
    if ($Now) { return @{ done = (& $work @arguments) } }
    $shell = [powershell]::Create()
    [void]$shell.AddScript($work.ToString())
    foreach ($a in $arguments) { [void]$shell.AddArgument($a) }
    @{ shell = $shell; handle = $shell.BeginInvoke() }
}
# What a piece of work gave back once it is over ($null while it runs).
function Get-ReportWorkResult($w) {
    if ($w.Contains('done')) { return @{ result = $w.done } }
    if (-not $w.handle.IsCompleted) { return $null }
    $r = $null
    try { $r = @($w.shell.EndInvoke($w.handle)) | Select-Object -Last 1 } catch { } finally { $w.shell.Dispose() }
    @{ result = $r }
}

# ---- Packing after a session ----
# A text for a header: printable ASCII, no longer than `$most`.
function Get-ReportHeader($text, $most) { $t = ("$text" -replace '[^\x20-\x7E]', '?').Trim(); if ($t.Length -gt $most) { $t = $t.Substring(0, $most) }; $t }
# The last `$bytes` of a file, copied (the lines of a session are removed when it is over).
function Copy-ReportTail($from, $to, $bytes) {
    $in = [IO.File]::Open($from, 'Open', 'Read', 'ReadWrite')
    try {
        if ($in.Length -gt $bytes) { $in.Position = $in.Length - $bytes }
        $out = [IO.File]::Create($to); try { $in.CopyTo($out) } finally { $out.Dispose() }
    } finally { $in.Dispose() }
}
# A session ended (launcher.ps1, Complete-Session, before its lines are removed): its report, where
# the player said yes. `$x`: the session; `$code`: what it ended with ('' where ended here);
# `$seconds`: its length.
function Start-SessionReport($x, $code = '', $seconds = 0, [switch]$Now) {
    if ($config.logReports -ne 'on' -or -not $keep) { return }
    $script:replyWanted = $true
    if ($script:reportPack) { return }
    $number = ''
    try {
        $number = New-ReportNumber
        if (-not (Test-Path -LiteralPath $script:reportsDir)) { New-Item -ItemType Directory -Force $script:reportsDir | Out-Null }
        $job = Get-PackJob
        $job.zip = Get-ReportZip $number; $job.cap = 4MB
        # (The copies of older sessions with less room: the one before 1 MB, the one before that 256 KB.)
        foreach ($f in @($job.files)) { if ([int]$f.age -gt 1) { $f.cap = [long](4MB / [math]::Pow(4, [int]$f.age - 1)) } }
        # (The lines of the session itself are copied first: they are removed when it is over.)
        $stage = Join-Path $script:reportsDir "$number-stage"
        $logs = Join-Path $state 'logs'
        foreach ($f in @($job.files)) {
            # (Names as the server takes them: letters, digits, . _ - space and /.)
            $f.name = "$($f.name)" -replace '[^A-Za-z0-9._/ -]', '_'
            if ((Split-Path $f.from) -eq $logs -and (Split-Path $f.from -Leaf) -like 'session.*') {
                if (-not (Test-Path -LiteralPath $stage)) { New-Item -ItemType Directory -Force $stage | Out-Null }
                $copy = Join-Path $stage (Split-Path $f.from -Leaf)
                Copy-ReportTail $f.from $copy 4MB
                $f.from = $copy
            }
        }
        $build = ''
        if ($x.program -and (Test-Path -LiteralPath $x.program -PathType Leaf)) { $build = "$(Split-Path $x.program -Leaf) $((Get-Item -LiteralPath $x.program).LastWriteTime.ToString('yyyy-MM-dd HH:mm', $inv))" }
        $entry = @{ number = $number; made = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ', $inv); state = 'packing'; id = ''; token = ''; sent = ''; expires = ''; size = 0; why = ''
            meta = @{ 'X-Report-Number' = $number; 'X-Launcher-Version' = (Get-ReportHeader $launcherVersion 32); 'X-Runtime-Build' = (Get-ReportHeader "$($x.name) $build" 64)
                'X-Exit-Code' = (Get-ReportHeader $(if ("$code") { "$code" } elseif ("$($x.stoppedBy)") { "ended:$($x.stoppedBy)" } else { 'ended' }) 16); 'X-Session-Secs' = (Get-ReportHeader "$([int]$seconds)" 16); 'X-Card' = '' } }
        [void]$script:reports.Add($entry); Save-Reports
        Add-History 'launcher' 'hReport' @($number)
        Say (T 'lrState_packing' @($number))
        $script:reportPack = Start-ReportWork $script:reportWork @($job, $script:packWork.ToString(), $script:reportMost) -Now:$Now
        $script:reportPack.number = $number; $script:reportPack.stage = $stage
    } catch {
        Say (T 'lrPackFailed' @($_.Exception.Message))
        $r = Get-Report $number; if ($r) { $r.state = 'refused'; $r.why = 'missing'; Save-Reports }
        $script:reportPack = $null
    }
    if ($Now -and $script:reportPack) { Complete-ReportPack }
}
function Complete-ReportPack {
    $p = $script:reportPack
    $done = Get-ReportWorkResult $p
    if (-not $done) { return }
    $script:reportPack = $null
    Remove-Item -LiteralPath $p.stage -Recurse -Force -ErrorAction SilentlyContinue
    $r = Get-Report $p.number
    if (-not $r) { return }
    $made = ConvertTo-Table $done.result
    if ($made.tooLarge) { $r.state = 'refused'; $r.why = 'too_large_here' }
    elseif ($made.error -or -not (Test-Path -LiteralPath (Get-ReportZip $r.number) -PathType Leaf)) { $r.state = 'refused'; $r.why = 'missing'; if ($made.error) { Say (T 'lrPackFailed' @("$($made.error)")) } }
    else {
        $r.state = 'waiting'; $r.size = [long]$made.size
        $r.meta = ConvertTo-Table $r.meta; $r.meta['X-Card'] = Get-ReportHeader "$($made.card)" 96
        $script:reportNextTry = 0.0
    }
    Save-Reports; Show-ReportRow; Show-History
}

# ---- Sending, deleting ----
function Get-ReportNow { $script:clock.Elapsed.TotalSeconds }
# (Each look of its timer, once a second.) What came of the work beside the window, and the next
# waiting report sent where it is time to try.
function Step-Reports {
    if ($script:reportPack) { Complete-ReportPack }
    if ($script:reportNet) { Complete-ReportNet }
    if ($script:replyNet) { Step-Replies }
    if ($script:replyWanted -and -not $script:reportPack -and -not $script:reportNet) { Start-ReplyCheck }
    if ($script:reportNet -or $config.logReports -ne 'on' -or (Get-ReportNow) -lt $script:reportNextTry) { return }
    $next = @($script:reports | Where-Object { $_.state -eq 'waiting' })[0]
    if (-not $next) { return }
    $url = Get-ReportServer
    if (-not $url) { Set-ReportQuiet; return }
    Start-ReportNet 'send' $next $url
}
# The one quiet line while reports wait (once in a window's life), and the next try in 10 minutes.
function Set-ReportQuiet {
    $script:reportNextTry = (Get-ReportNow) + 600
    if (-not $script:reportQuietSaid) { $script:reportQuietSaid = $true; Say (T 'lrWaiting') }
    Show-ReportRow
}
function Start-ReportNet($kind, $r, $url, [switch]$Now) {
    $zip = Get-ReportZip $r.number
    if ($kind -eq 'send') {
        if (-not (Test-Path -LiteralPath $zip -PathType Leaf)) { $r.state = 'refused'; $r.why = 'missing'; Save-Reports; Show-History; return }
        $w = Start-ReportWork $script:reportNetWork @('POST', "$url/v1/log-reports", $zip, (ConvertTo-Table $r.meta), '') -Now:$Now
    } else {
        $w = Start-ReportWork $script:reportNetWork @('DELETE', "$url/v1/log-reports/$([Uri]::EscapeDataString("$($r.id)"))", '', @{}, "$($r.token)") -Now:$Now
    }
    $w.kind = $kind; $w.number = $r.number; $w.url = $url
    $script:reportNet = $w
    if ($Now) { Complete-ReportNet }
}
function Complete-ReportNet {
    $w = $script:reportNet
    $done = Get-ReportWorkResult $w
    if (-not $done) { return }
    $script:reportNet = $null
    $res = ConvertTo-Table $done.result
    $r = Get-Report $w.number
    if (-not $r) { return }
    $json = $null; try { if ("$($res.body)".Trim()) { $json = ConvertFrom-Json "$($res.body)" } } catch { }
    $status = [int]$res.status
    if ($w.kind -eq 'send') {
        if ($status -eq 201 -and $json -and "$($json.id)" -and "$($json.delete_token)") {
            $r.state = 'sent'; $r.id = "$($json.id)"; $r.token = "$($json.delete_token)"; $r.expires = "$($json.expires_at)"
            $r.sent = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ', $inv)
            Say (T 'lrState_sent' @($r.number))
            $script:reportNextTry = 0.0
        }
        # (Refused for what it is: kept so, not tried again.)
        elseif ($status -in 400, 413) { $r.state = 'refused'; $r.why = $(if ($json -and "$($json.error)") { "$($json.error)" } else { "$status" }); Say (T 'lrState_refused' @($r.number, $r.why)) }
        # (No answer, too many, the server's own trouble: it waits.)
        else { Set-ReportQuiet }
    } else {
        if ($status -in 204, 404) {
            $r.state = 'deleted'; $r.token = ''
            Remove-Item -LiteralPath (Get-ReportZip $r.number) -ErrorAction SilentlyContinue
            Say (T 'lrState_deleted' @($r.number))
        } else {
            $why = if ($res.error) { "$($res.error)" } elseif ($json -and $json.message) { "$($json.message)" } else { "HTTP $status" }
            Say (T 'lrDeleteFailed' @($r.number, $why))
        }
    }
    Save-Reports; Show-ReportRow; Show-History
}
# "Delete report": on the server with its token where it was sent; a report not sent is removed here.
function Remove-Report($number, [switch]$Now) {
    $r = Get-Report $number
    if (-not $r -or $r.state -eq 'deleted' -or $script:reportNet) { return }
    if ($r.state -eq 'sent' -and $r.id -and $r.token) {
        $url = Get-ReportServer
        if (-not $url) { Say (T 'lrDeleteFailed' @($number, (T 'lrWaiting'))); return }
        Start-ReportNet 'delete' $r $url -Now:$Now
        return
    }
    if ($r.state -eq 'packing') { return }
    $r.state = 'deleted'
    Remove-Item -LiteralPath (Get-ReportZip $number) -ErrorAction SilentlyContinue
    Say (T 'lrState_deleted' @($number))
    Save-Reports; Show-ReportRow; Show-History
}

# ---- What is shown ----
# A report's line, as it stands now (the history's row of it: launcher-history.ps1, Get-HistoryText).
function Get-ReportText($number) {
    $r = Get-Report $number
    if (-not $r) { return (T 'lrState_gone' @($number)) }
    switch ("$($r.state)") {
        'refused' { if ($r.why -eq 'too_large_here') { T 'lrState_tooLarge' @($number) } elseif ($r.why -eq 'missing') { T 'lrState_missing' @($number) } else { T 'lrState_refused' @($number, "$($r.why)") } }
        'sent' {
            $until = ''; try { $until = ([datetime]::Parse("$($r.expires)", $inv, [Globalization.DateTimeStyles]::RoundtripKind)).ToLocalTime().ToString((T 'date')) } catch { }
            (T 'lrState_sent' @($number)) + $(if ($until) { ' · ' + (T 'lrExpires' @($until)) })
        }
        { $_ -in 'packing', 'waiting', 'deleted' } { T "lrState_$_" @($number) }
        default { T 'lrState_gone' @($number) }
    }
}
# The history row's button (Show-History): "Delete report", where there is something to delete.
function Add-ReportButton($panel, $number) {
    $r = Get-Report $number
    if (-not $r -or $r.state -notin 'sent', 'waiting') { return }
    $b = New-Object Windows.Controls.Button
    $b.Style = $window.FindResource('Quiet'); $b.Content = T 'lrDelete'; $b.ToolTip = T 'lrDeleteTip'; $b.FontSize = 11.5
    $b.HorizontalAlignment = 'Left'; $b.Margin = New-Edge 0 6 0 0; $b.Tag = "$number"; $b.IsEnabled = -not $script:reportNet
    $b.Add_Click({ param($from, $e) Remove-Report "$($from.Tag)" })
    [void]$panel.Children.Add($b)
}
# The part LOGS under the first tab's Settings (launcher.ps1: RowLogs).
$ui.RowLogs = $window.FindName('RowLogs')
function Show-ReportRow {
    $p = $ui.RowLogs
    if (-not $p) { return }
    $p.Children.Clear(); $p.Visibility = 'Visible'
    $line = New-Object Windows.Controls.Border; $line.Height = 1; $line.Background = Get-Brush '#3d2c48'; $line.Margin = New-Edge 0 16 0 16
    [void]$p.Children.Add($line)
    $head = New-Object Windows.Controls.TextBlock; $head.Style = $window.FindResource('Head'); $head.Text = T 'lrHead'; $head.Margin = New-Edge 0 0 0 8
    [void]$p.Children.Add($head)
    $chips = New-Object Windows.Controls.WrapPanel; $chips.Margin = New-Edge 0 0 -6 0
    foreach ($c in @(@{ tag = 'on'; text = 'lrOn' }, @{ tag = 'off'; text = 'lrOff' })) {
        $chip = New-Object Windows.Controls.RadioButton
        $chip.Style = $window.FindResource('Chip'); $chip.GroupName = 'logReports'; $chip.Tag = $c.tag; $chip.Content = T $c.text
        $chip.IsChecked = ($config.logReports -eq $c.tag) -or ($c.tag -eq 'off' -and $config.logReports -ne 'on')
        $chip.Add_Click({ param($from, $e) Set-ReportChoice "$($from.Tag)" })
        [void]$chips.Children.Add($chip)
    }
    [void]$p.Children.Add($chips)
    $say = New-Text (T 'lrAskText') 11 0.7 $null -Wrap; $say.Margin = New-Edge 0 4 0 0
    [void]$p.Children.Add($say)
    if ($config.logReports -eq 'on' -and @($script:reports | Where-Object { $_.state -eq 'waiting' }).Count -and $script:reportNextTry -gt (Get-ReportNow)) {
        $wait = New-Text (T 'lrWaiting') 11.5 0.9 '#ffd166' -Wrap; $wait.Margin = New-Edge 0 6 0 0; [void]$p.Children.Add($wait)
    }
    $last = @($script:reports | Where-Object { $_.state -ne 'deleted' -and (Test-Path -LiteralPath (Get-ReportZip $_.number) -PathType Leaf) }) | Select-Object -Last 1
    if ($last) { $now = New-Text (Get-ReportText $last.number) 11.5 0.85 $null -Wrap; $now.Margin = New-Edge 0 6 0 0; [void]$p.Children.Add($now) }
    $open = New-Object Windows.Controls.Button
    $open.Style = $window.FindResource('Quiet'); $open.Content = T 'lrShowLast'; $open.FontSize = 11.5; $open.HorizontalAlignment = 'Left'; $open.Margin = New-Edge 0 10 0 0
    $open.IsEnabled = [bool]$last
    if ($last) { $open.Tag = Get-ReportZip $last.number; $open.ToolTip = T 'lrShowLastTip' @($open.Tag) }
    $open.Add_Click({ param($from, $e) try { Start-Process explorer.exe -ArgumentList "/select,`"$($from.Tag)`"" } catch { } })
    [void]$p.Children.Add($open)
    # (The project's page about log reports, where they go to its server.)
    $web = Get-ReportWebPage
    if ($web) {
        $go = New-Object Windows.Controls.Button
        $go.Style = $window.FindResource('Quiet'); $go.Content = T 'lrWeb'; $go.FontSize = 11.5; $go.HorizontalAlignment = 'Left'; $go.Margin = New-Edge 0 6 0 0
        $go.Tag = $web; $go.ToolTip = $web
        $go.Add_Click({ param($from, $e) try { Start-Process -FilePath "$($from.Tag)" } catch { } })
        [void]$p.Children.Add($go)
    }
}
function Set-ReportChoice($choice) {
    if ($choice -notin 'on', 'off') { return }
    $config.logReports = $choice; Save-Config
    $script:reportNextTry = 0.0
    Show-ReportRow
}
function Set-ReportTexts { Show-ReportRow }
# The question, once: closing it is "no" (the choice is kept as off before it is shown).
function Show-ReportAsk([string]$shot = '') {
    if (-not $shot) { $config.logReports = 'off'; Save-Config }
    $yes = Show-Ask (T 'lrAskTitle') ((T 'lrAskText') + "`n`n" + (T 'lrAskWhere')) (T 'lrAskYes') (T 'lrAskNo') $shot
    if ($shot) { return }
    if ($yes -eq $true) { Set-ReportChoice 'on' } else { Show-ReportRow }
}

# ---- Messages of the project's team about a report ----
# The suggestions a message may make, in the order their buttons stand.
$script:replyActions = @('rt_off', 'rt_on', 'fg_off', 'upscaler_off', 'native16_off', 'safe_mode_next', 'tdr_delay', 'pack_logs', 'update_package')
$script:replyNet = $null; $script:replyQueue = New-Object Collections.ArrayList; $script:replyWanted = $false
# The host of the project's website: the one links in a message may go to.
function Get-ReplyHost { $u = $null; if ([Uri]::TryCreate("$script:projectServer", [UriKind]::Absolute, [ref]$u)) { $u.Host.ToLowerInvariant() } else { '' } }
# A message's text as it is shown: plain text, no markup, no control characters, at most 2,000
# characters, every link that is not one of the website's (`$site`, or a name under it) taken
# out. `links`: the website's links in it, for their buttons.
function Get-ReplyText([string]$text, [string]$site) {
    $t = "$text" -replace '<[^>]*>', ' ' -replace "\r\n?", "`n" -replace '[\x00-\x09\x0B-\x1F\x7F]', ' '
    $links = New-Object Collections.ArrayList
    $t = [regex]::Replace($t, '(?i)\b(?:https?|ftp|file|javascript|data)://[^\s<>"'']+|\bwww\.[^\s<>"'']+', {
            param($m)
            $u = $null; $s = $m.Value.TrimEnd('.', ',', ';', ':', ')', '!', '?')
            if ($site -and [Uri]::TryCreate($s, [UriKind]::Absolute, [ref]$u) -and $u.Scheme -eq 'https' -and ($u.Host.ToLowerInvariant() -eq $site -or $u.Host.ToLowerInvariant().EndsWith(".$site")) -and -not $u.UserInfo) { [void]$links.Add($u.AbsoluteUri); return $m.Value }
            T 'replyLinkGone'
        })
    $t = ($t -replace '[ \t]+', ' ' -replace "\n{3,}", "`n`n").Trim()
    if ($t.Length -gt 2000) { $t = $t.Substring(0, 1999) + '…' }
    @{ text = $t; links = @($links | Select-Object -Unique | Select-Object -First 3) }
}
# The suggestions of a message this launcher knows, each once, in their own order; any other is left out.
function Get-ReplyActions($list) { $have = @(@($list) | ForEach-Object { "$_".Trim().ToLowerInvariant() }); @($script:replyActions | Where-Object { $have -contains $_ }) }
# Whether a report is asked for messages: sent, with its id and token, in the last 30 days, and
# not gone from the server.
function Test-ReplyAsked($r) {
    if ($r.state -ne 'sent' -or -not "$($r.id)" -or -not "$($r.token)" -or $r.repliesDone) { return $false }
    try { $sent = [datetime]::Parse("$($r.sent)", $inv, [Globalization.DateTimeStyles]::RoundtripKind) } catch { return $false }
    ((Get-Date).ToUniversalTime() - $sent.ToUniversalTime()).TotalDays -le 30
}
# Asks the server (beside the window): where the choice is on, a server is named and the last
# time is 30 minutes ago (`$Now`: whatever the time).
function Start-ReplyCheck([switch]$Now) {
    $script:replyWanted = $false
    if ($config.logReports -ne 'on' -or $script:replyNet -or $script:replyQueue.Count) { return }
    if (-not $Now) {
        $last = $null; try { $last = [datetime]::Parse("$($config.reportRepliesAt)", $inv, [Globalization.DateTimeStyles]::RoundtripKind) } catch { }
        if ($last -and ((Get-Date).ToUniversalTime() - $last.ToUniversalTime()).TotalMinutes -lt 30) { return }
    }
    $url = Get-ReportServer
    if (-not $url) { return }
    $asked = @($script:reports | Where-Object { Test-ReplyAsked $_ })
    if (-not $asked.Count) { return }
    $config.reportRepliesAt = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ', $inv); Save-Config
    foreach ($r in $asked) { [void]$script:replyQueue.Add(@{ kind = 'ask'; number = $r.number; url = $url }) }
    Step-Replies -Now:$Now
}
# The next call of the queue, and what came of the one before.
function Step-Replies([switch]$Now) {
    for (;;) {
        if ($script:replyNet) {
            $done = Get-ReportWorkResult $script:replyNet
            if (-not $done) { return }
            $w = $script:replyNet; $script:replyNet = $null
            $res = ConvertTo-Table $done.result
            if ($w.kind -eq 'ask') { $r = Get-Report $w.number; if ($r) { [void](Use-ReplyAnswer $r ([int]$res.status) "$($res.body)" $w.url) } }
        }
        if (-not $script:replyQueue.Count) { return }
        $next = $script:replyQueue[0]; $script:replyQueue.RemoveAt(0)
        $r = Get-Report $next.number
        if (-not $r -or -not "$($r.token)") { continue }
        $id = [Uri]::EscapeDataString("$($r.id)")
        if ($next.kind -eq 'ask') { $script:replyNet = Start-ReportWork $script:reportNetWork @('GET', "$($next.url)/v1/log-reports/$id/replies", '', @{}, "$($r.token)") -Now:$Now }
        else { $script:replyNet = Start-ReportWork $script:reportNetWork @('POST', "$($next.url)/v1/log-reports/$id/replies/$([Uri]::EscapeDataString("$($next.reply)"))/read", '', @{}, "$($r.token)") -Now:$Now }
        $script:replyNet.kind = $next.kind; $script:replyNet.number = $next.number; $script:replyNet.url = $next.url
        if (-not $Now) { return }
    }
}
# What the server said of a report's messages (`$status`, `$body`): 404, it is gone and not asked
# again; 200, each message not shown yet is kept with it, shown, put in the history and said to
# be read. Anything else: nothing. Gives back the messages new here.
function Use-ReplyAnswer($r, [int]$status, [string]$body, [string]$url) {
    if ($status -eq 404) { $r.repliesDone = $true; Save-Reports; return @() }
    if ($status -ne 200) { return @() }
    $json = $null; try { $json = ConvertFrom-Json $body } catch { return @() }
    if (-not $json -or $null -eq $json.replies) { return @() }
    $seen = @($r.seen | Where-Object { $_ })
    $kept = @($r.replies | Where-Object { $_ } | ForEach-Object { ConvertTo-Table $_ })
    $new = @()
    foreach ($one in @($json.replies)) {
        $id = "$($one.id)"
        if ($id -notmatch '^[A-Za-z0-9-]{1,64}$' -or $seen -contains $id) { continue }
        $shown = Get-ReplyText "$($one.text)" (Get-ReplyHost)
        if (-not $shown.text) { continue }
        $at = ''; try { $at = ([datetime]::Parse("$($one.at)", $inv, [Globalization.DateTimeStyles]::RoundtripKind)).ToLocalTime().ToString((T 'date')) } catch { }
        $m = @{ id = $id; at = $at; text = $shown.text; links = @($shown.links); actions = @(Get-ReplyActions $one.actions); hidden = $false }
        $new += $m; $kept += $m; $seen += $id
        Add-History 'launcher' 'hReply' @("$($r.number)", $at, $shown.text)
        if ($url) { [void]$script:replyQueue.Add(@{ kind = 'read'; number = $r.number; url = $url; reply = $id }) }
    }
    if ($new.Count) {
        $r.seen = $seen; $r.replies = $kept
        Save-Reports; Show-Replies; Show-History
        Say (T 'replyHead' @("$($r.number)"))
    }
    $new
}
# The Play page's bar of messages not hidden yet (launcher.ps1: PlayReplies).
$ui.PlayReplies = $window.FindName('PlayReplies')
function Show-Replies {
    $p = $ui.PlayReplies
    if (-not $p) { return }
    $p.Children.Clear()
    $open = @(foreach ($r in $script:reports) { foreach ($m in @($r.replies | Where-Object { $_ })) { $t = ConvertTo-Table $m; if (-not $t.hidden) { @{ r = $r; m = $t } } } })
    $p.Visibility = $(if ($open.Count) { 'Visible' } else { 'Collapsed' })
    foreach ($o in $open) {
        $box = New-Object Windows.Controls.Border; $box.CornerRadius = New-Object Windows.CornerRadius 10; $box.Background = Get-Brush '#2a1f33'; $box.BorderBrush = Get-Brush '#ffd166'; $box.BorderThickness = New-Edge 1 1 1 1; $box.Padding = New-Edge 14 10 14 10; $box.Margin = New-Edge 0 0 0 8
        $in = New-Object Windows.Controls.StackPanel
        $head = New-Text (T 'replyHead' @("$($o.r.number)")) 13 1 '#ffd166' -Bold -Wrap
        [void]$in.Children.Add($head)
        if ($o.m.at) { $when = New-Text "$($o.m.at)" 11 0.7; [void]$in.Children.Add($when) }
        $body = New-Object Windows.Controls.TextBox; $body.Text = "$($o.m.text)"; $body.IsReadOnly = $true; $body.TextWrapping = 'Wrap'; $body.Background = Get-Brush '#00000000'; $body.BorderThickness = New-Edge 0 0 0 0; $body.Foreground = Get-Brush '#f2e9f5'; $body.FontSize = 12.5; $body.Margin = New-Edge 0 6 0 4
        [void]$in.Children.Add($body)
        $row = New-Object Windows.Controls.WrapPanel
        foreach ($a in @(Get-ReplyActions $o.m.actions)) {
            if ($a -eq 'update_package' -and -not (Get-Command Start-PackageCheck -ErrorAction SilentlyContinue)) { continue }
            if ($a -eq 'native16_off' -and -not (Test-Native16)) { continue }
            $b = New-Object Windows.Controls.Button; $b.Style = $window.FindResource('Quiet'); $b.Content = T "replyDo_$a"; $b.FontSize = 11.5; $b.Margin = New-Edge 0 4 10 0; $b.Tag = $a
            $b.Add_Click({ param($from, $e) Invoke-ReplyAction "$($from.Tag)" })
            [void]$row.Children.Add($b)
        }
        foreach ($l in @($o.m.links)) {
            $b = New-Object Windows.Controls.Button; $b.Style = $window.FindResource('Quiet'); $b.Content = T 'replyLink' @("$l"); $b.FontSize = 11.5; $b.Margin = New-Edge 0 4 10 0; $b.Tag = "$l"; $b.ToolTip = "$l"
            $b.Add_Click({ param($from, $e) try { Start-Process -FilePath "$($from.Tag)" } catch { } })
            [void]$row.Children.Add($b)
        }
        $hide = New-Object Windows.Controls.Button; $hide.Style = $window.FindResource('Quiet'); $hide.Content = T 'replyHide'; $hide.FontSize = 11.5; $hide.Margin = New-Edge 0 4 0 0; $hide.Tag = "$($o.r.number)|$($o.m.id)"
        $hide.Add_Click({ param($from, $e) Hide-Reply "$($from.Tag)" })
        [void]$row.Children.Add($hide)
        [void]$in.Children.Add($row)
        $box.Child = $in
        [void]$p.Children.Add($box)
    }
}
function Hide-Reply([string]$tag) {
    $number, $id = $tag -split '\|', 2
    $r = Get-Report $number
    if (-not $r) { return }
    $r.replies = @(@($r.replies | Where-Object { $_ }) | ForEach-Object { $t = ConvertTo-Table $_; if ("$($t.id)" -eq $id) { $t.hidden = $true }; $t })
    Save-Reports; Show-Replies
}
# A suggestion, after its change is confirmed: each changes one setting, which undoes it again.
# `$Title` and `$Done`: the keys of the question's title and of what is said after it, where it
# is not the team's suggestion (a cause's `action` in a session's summary, launcher-history.ps1).
function Invoke-ReplyAction([string]$a, [switch]$Yes, [string]$Title = 'replyAskTitle', [string]$Done = '') {
    if ($script:replyActions -notcontains $a) { return $false }
    if (-not $Yes) {
        $ok = Show-Ask (T $Title) (T "replyAsk_$a") (T 'replyAskYes') (T 'replyAskNo')
        if ($ok -ne $true) { return $false }
    }
    switch ($a) {
        'rt_off' { $ui.Rt.IsChecked = $false; Update-Form; Save-Config }
        'rt_on' { $ui.Rt.IsChecked = $true; Update-Form; Save-Config }
        'fg_off' { Set-Choice 'frameGen' ''; Update-Form; Save-Config }
        'upscaler_off' { $config.hostUpscaler = ''; Update-Form; Save-Config }
        'native16_off' { $config.native16 = $false; if ($ui.Native16) { $ui.Native16.IsChecked = $false }; Update-Form; Save-Config }
        'safe_mode_next' { $ui.Safe.IsChecked = $true; $config.safeOnce = $true; Update-Form; Save-Config }
        'tdr_delay' { Set-Tab 'pc'; Say (T 'replyTdrSaid') }
        'pack_logs' { Start-Pack }
        'update_package' { if (Get-Command Start-PackageCheck -ErrorAction SilentlyContinue) { Start-PackageCheck -Asked } }
    }
    if ($a -notin 'tdr_delay', 'pack_logs', 'update_package') { Say (T $(if ($Done) { $Done } else { "replyDone_$a" })) }
    if (Get-Command Show-Ready -ErrorAction SilentlyContinue) { try { Show-Ready } catch { } }
    $true
}
# (launcher.ps1, Complete-Session.) Safe Mode for the next start alone: off again after it.
function Reset-SafeOnce {
    if (-not $config.safeOnce) { return }
    $config.safeOnce = $false
    if ($config.safe) { $ui.Safe.IsChecked = $false; Update-Form; Say (T 'replySafeOver') }
    Save-Config
}
# (Safe Mode set by hand: it is the player's again, not for the next start alone.)
$ui.Safe.Add_Click({ if ($config.safeOnce) { $config.safeOnce = $false; Save-Config } })

# -Poke reports=... (see the head of this file).
function Invoke-ReportsPoke($value) {
    $verb, $arg = "$value" -split ':', 2
    switch ($verb) {
        'ask' { if ($Shot -and $ShotOut) { Show-ReportAsk $ShotOut; exit 0 } else { Show-ReportAsk } }
        'on' { Set-ReportChoice 'on' }
        'off' { Set-ReportChoice 'off' }
        'pack' {
            $fake = @{ name = $(if ($script:fork.name) { "$($script:fork.name)" } else { 'victory' }); program = "$($script:victory)"; stoppedBy = '' }
            Start-SessionReport $fake '0' 60 -Now
            $r = $script:reports | Select-Object -Last 1
            if ($r) { "report $($r.number): $($r.state) $($r.why) $($r.size) bytes" } else { 'report: none (the choice is not on)' }
        }
        'send' {
            if ($config.logReports -ne 'on') { 'reports: the choice is not on, nothing is sent'; return }
            $url = Get-ReportServer
            if (-not $url) { 'reports: no server' }
            foreach ($r in @($script:reports | Where-Object { $_.state -eq 'waiting' })) { if ($url) { Start-ReportNet 'send' $r $url -Now; "report $($r.number): $($r.state) $($r.id) $($r.why)" } }
        }
        'delete' { Remove-Report "$arg" -Now; $r = Get-Report "$arg"; if ($r) { "report $($r.number): $($r.state)" } else { "report ${arg}: none" } }
        # (For a picture: the part LOGS, scrolled into view under Settings.)
        'show' {
            Set-Tab 'play'; Set-PlayTab 'settings'
            $size = New-Object Windows.Size $ui.Root.Width, $ui.Root.Height
            $ui.Root.Measure($size); $ui.Root.Arrange((New-Object Windows.Rect $size)); $ui.Root.UpdateLayout()
            $window.FindName('PlaySettings').ScrollToEnd(); $ui.Root.UpdateLayout()
        }
        'list' { foreach ($r in $script:reports) { "report $($r.number): $($r.state) id=$($r.id) size=$($r.size) why=$($r.why) made=$($r.made) replies=$(@($r.replies | Where-Object { $_ }).Count)$(if ($r.repliesDone) { ' gone' })" } }
        # (replies: asks the server now for the messages of the reports sent; replyshow with -Shot:
        # the Play page with the messages kept; replydo:<action> does a suggestion without asking.)
        'replies' { if ($config.logReports -ne 'on') { 'reports: the choice is not on, nothing is asked'; return }; Start-ReplyCheck -Now; foreach ($r in $script:reports) { foreach ($m in @($r.replies | Where-Object { $_ })) { "reply $($r.number) $($m.id): $($m.text) [$(@($m.actions) -join ',')]" } } }
        'replyshow' { Set-Tab 'play'; Set-PlayTab 'main'; Show-Replies }
        'replydo' { "reply action ${arg}: $(Invoke-ReplyAction "$arg" -Yes)" }
        default { throw '-Poke: reports is ask, on, off, pack, send, delete:<number>, list, replies, replyshow, replydo:<action> or show' }
    }
}

# ---- The window ----
Read-Reports
Show-Replies
$script:reportTimer = New-Object Windows.Threading.DispatcherTimer
$script:reportTimer.Interval = [TimeSpan]::FromSeconds(1)
$script:reportTimer.Add_Tick({ try { Step-Reports } catch { } })
if (-not ($Shot -or $PrintStart -or $PrintBuild -or $SelfUpdate)) {
    $script:reportTimer.Start()
    # (The messages about reports sent, asked for once the window is there.)
    if (-not ($Poke -or $Prepare -or $Verify -or $MakeList -or $Install -or $Run -or $Start)) { $window.Add_ContentRendered({ $script:replyWanted = $true }) }
    # (Asked once, when the window is there, and not while the launcher runs for something else;
    # only where a server is named: without one the question waits for a later start.)
    if ($config.logReports -eq '' -and -not ($Poke -or $Prepare -or $Verify -or $MakeList -or $Install -or $Run -or $Start)) {
        $window.Add_ContentRendered({ if ($script:reportAsked) { return }; $script:reportAsked = $true; if (Get-ReportServer) { Show-ReportAsk } })
    }
    # (The window closes while a report is packed or sent: the work is stopped; a part of a zip is
    # removed at the next start, and the report waits.)
    $window.Add_Closing({
            $script:reportTimer.Stop()
            foreach ($w in @($script:reportPack, $script:reportNet, $script:replyNet)) { if ($w -and $w.shell) { try { $w.shell.Stop(); $w.shell.Dispose() } catch { } } }
        })
}
