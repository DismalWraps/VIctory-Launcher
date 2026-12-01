# The launcher's tab of what was done, newest first. Read into launcher.ps1 (it uses that file's
# window, texts and question; it is not run by itself).
#
# What is kept (launcher.ps1, Add-History; %LOCALAPPDATA%\VIctory-Launcher\history.json, the last
# 400): every session with its fork, its time, its frame rate (the mean, and behind what an entry
# always held the median, the low end, the worst reading and the seconds to the first reading),
# the settings it ran with and the code it ended with by itself; every step that ended (a download, a build, the preparation),
# with its code where it failed; every check of the game's files;
# changes of the fork in use and of the save. An entry is a key of a text and what is put into
# it, so that it reads in the language shown now.
#
# The logs, packed for someone else to read ("Pack the logs"): a zip on the desktop (in the
# launcher's own folder where there is no desktop; beside the settings file where another one
# than launcher.json is used), named VIctory-logs-<time>.zip, with
#   launcher/...     the lines of the steps the launcher ran (launcher-*.out), and history.json
#   runtime/...      the lines of the session that runs or ran last (logs\session.out), the newest
#                    logs kept of the fork chosen ("Log the session"), and *.log files that fork
#                    wrote into its own data folder
#   system.txt       the launcher and the fork, Windows, processor, memory, graphics cards and
#                    their drivers (no name of the computer or its user, no serial number, no
#                    address of a network card)
#   MANIFEST.txt     each file, with how much was replaced in it
# Every file in it is text and goes through the replacements while it is written: the user's
# folder (as it is written with \, with the \\ of JSON, or with /) becomes %USERPROFILE%, the
# game's folder <game>, the user's name <user> and the computer's name <pc>; the two names only
# where they stand as words of their own, not inside a longer one; all without regard to case.
# Of a file over 200 MB only the last 200 MB go in. The zip is written as <name>.zip.partial and
# gets its name when it is whole; where that fails the part is removed and why is said. Nothing
# of the game, no save and no memory dump is taken, and nothing is sent anywhere.
# The work runs beside the window (a runspace, as the PC check's), with all it needs given to it;
# the window's timer says what came of it.

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            hHistory = 'VERLAUF'; hClear = 'Verlauf leeren'
            historyNone = 'Noch nichts. Hier steht, was du mit dem Launcher gemacht hast: Sitzungen mit Dauer und Bildrate, Downloads und Builds, Prüfungen, Wechsel von Fork und Spielstand.'
            hSessionSaid = '{0}: {1} gespielt, Ø {2:n1} fps aus {3:n0} Messwerten'; hSessionNone = '{0}: Sitzung von {1}, die Laufzeit hat keine Bildrate gemeldet'; hWithSave = 'Spielstand „{0}“'
            hStepDone = '{0}: fertig nach {1}'; hStepFailed = '{0}: mit Fehler {1} beendet'; hStepStopped = '{0}: abgebrochen'; hWithExit = 'endete mit Fehler {0}'
            hCheck_same = 'Spieldateien geprüft: alle {0:n0} Dateien ({1:n1} GB) stimmen'; hCheck_differs = 'Spieldateien geprüft: {3} verändert, {4} fehlen, {5} unlesbar (von {0:n0} Dateien)'
            hCheck_recorded = 'Stand der Spieldateien festgehalten: {0:n0} Dateien ({1:n1} GB)'; hWithList = 'Prüfsummenliste „{0}“'
            hSessionUnseen = '{0}: gestartet; die Startzeile kam sofort zurück, {1} läuft weiter. Keine Spielzeit gezählt'; hWithNoCount = 'nicht zur Spielzeit gezählt (länger als {0} am Stück)'
            hUse = 'Fork in Verwendung: {0}'; hPcApplied = 'Empfehlung des PC-Checks übernommen: {0}'
            hSaveFix = 'Spielstand in Ordnung gebracht: {0} ({1})'; hSaveExport = 'Spielstand exportiert: {0} → {1}'; hSaveImport = 'Spielstand importiert: {0} → {1}'; hSaveBack = 'Ordner des Spielstands zurückgeholt: {0} (Kopie vom {1})'
            hSaveUse = 'Spielstand gewählt: {0}'; hSaveOwn = 'Spielstand gewählt: der aktive des Forks'; hSaveNew = 'Neuer Spielstand: {0}'
            hSaveCopy = 'Spielstand kopiert: {0} → {1}'; hSaveRename = 'Spielstand umbenannt: {0} → {1}'; hSaveDelete = 'Spielstand gelöscht (verschoben): {0}'; hSaveTake = 'Spielstand übernommen: {0} → {1}'
            askClearTitle = 'Verlauf leeren?'; askClear = 'Alle Einträge des Verlaufs werden entfernt. Messwerte und Spielzeiten der Forks bleiben.'; askClearYes = 'Leeren'
            hWithGuard = 'vom Speicherwächter beendet'; hWithStall = 'vom Einfrier-Wächter beendet'
            hSaveRestore = 'Sicherung der Spielstände zurückgeholt: {0} ({1:n0} Dateien)'; hProgramTaken = 'Programm von {0} als neuer Stand übernommen'
            hPack = 'Logs packen'; hPacking = 'Logs werden gepackt …'
            hPackTip = 'Schreibt VIctory-logs-<Zeit>.zip nach {0}: die Zeilen der Schritte des Launchers, den Verlauf, die neuesten Protokolle der Laufzeit des gewählten Forks (Schalter „Sitzung protokollieren“) und eine system.txt (Windows, Prozessor, Arbeitsspeicher, Grafikkarte und Treiber). In jeder Datei werden der Pfad des Benutzerordners, der Benutzer- und der Rechnername und der Spielordner ersetzt. Spieldateien, Spielstände und Speicherabbilder kommen nicht hinein. Es wird nichts gesendet.'
            packDone = 'Log-Paket geschrieben: {0} ({1} Dateien, {2} Ersetzungen).'; packFailed = 'Das Log-Paket ließ sich nicht schreiben: {0} Die angefangene Datei wurde entfernt.'
            packNoLog = 'Im Paket ist kein Protokoll der Laufzeit. Dafür „Sitzung protokollieren“ einschalten, einmal spielen und neu packen.'
            hPackDone = 'Log-Paket geschrieben: {0} ({1} Dateien, {2} Ersetzungen)'; hPackFailed = 'Log-Paket nicht geschrieben: {0}'
        }
        en = @{
            hHistory = 'HISTORY'; hClear = 'Clear the history'
            historyNone = 'Nothing yet. This is where what you did with the launcher is kept: sessions with their time and frame rate, downloads and builds, checks, changes of fork and save.'
            hSessionSaid = '{0}: played {1}, {2:n1} fps on average of {3:n0} readings'; hSessionNone = '{0}: a session of {1}, the runtime said no frame rate'; hWithSave = 'save "{0}"'
            hStepDone = '{0}: done after {1}'; hStepFailed = '{0}: ended with error {1}'; hStepStopped = '{0}: cancelled'; hWithExit = 'ended with error {0}'
            hCheck_same = 'Game files verified: all {0:n0} files ({1:n1} GB) match'; hCheck_differs = 'Game files verified: {3} changed, {4} missing, {5} unreadable (of {0:n0} files)'
            hCheck_recorded = 'State of the game files written down: {0:n0} files ({1:n1} GB)'; hWithList = 'list of checksums "{0}"'
            hSessionUnseen = '{0}: started; the start line came back at once, {1} runs on. No time counted'; hWithNoCount = 'not added to the time played (more than {0} in one go)'
            hUse = 'Fork in use: {0}'; hPcApplied = 'The PC check''s recommendation applied: {0}'
            hSaveFix = 'Save put right: {0} ({1})'; hSaveExport = 'Save exported: {0} → {1}'; hSaveImport = 'Save imported: {0} → {1}'; hSaveBack = 'Folder of the save brought back: {0} (copy of {1})'
            hSaveUse = 'Save chosen: {0}'; hSaveOwn = 'Save chosen: the fork''s active one'; hSaveNew = 'New save: {0}'
            hSaveCopy = 'Save copied: {0} → {1}'; hSaveRename = 'Save renamed: {0} → {1}'; hSaveDelete = 'Save deleted (moved aside): {0}'; hSaveTake = 'Save taken over: {0} → {1}'
            askClearTitle = 'Clear the history?'; askClear = 'Every entry of the history is removed. The forks'' readings and times played stay.'; askClearYes = 'Clear'
            hWithGuard = 'ended by the memory guard'; hWithStall = 'ended by the freeze watch'
            hSaveRestore = 'Backup of the saves brought back: {0} ({1:n0} files)'; hProgramTaken = 'Program of {0} taken as the new state'
            hPack = 'Pack the logs'; hPacking = 'Packing the logs …'
            hPackTip = 'Writes VIctory-logs-<time>.zip to {0}: the lines of the steps the launcher ran, the history, the newest logs of the runtime of the fork chosen (switch "Log the session") and a system.txt (Windows, processor, memory, graphics card and driver). In every file the path of the user''s folder, the user''s and the computer''s name and the game''s folder are replaced. No game files, saves or memory dumps go in. Nothing is sent.'
            packDone = 'Log package written: {0} ({1} files, {2} replacements).'; packFailed = 'The log package could not be written: {0} The part begun was removed.'
            packNoLog = 'There is no log of the runtime in the package. For one, turn on "Log the session", play once and pack again.'
            hPackDone = 'Log package written: {0} ({1} files, {2} replacements)'; hPackFailed = 'Log package not written: {0}'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}
$historyColour = @{ session = '#ff8ac0'; step = '#ffb27a'; check = '#7ef0b0'; fork = '#8aecff'; save = '#c9a6ff'; pc = '#ffd166' }

# One entry as text: what happened, and a second line where there is more to say. Of a session
# whose readings were kept, a line of its `figures` too: the median, the low end, the worst
# reading and how long the runtime took to its first (the ninth to twelfth value of its entry;
# an entry from before has eight, and reads as it always did).
function Get-HistoryText($h) {
    $v = @($h.values); $more = ''; $figures = ''
    $text = switch ($h.key) {
        'hSession' {
            $said = @()
            if ($v.Count -ge 12) {
                # (Only where all four read as numbers: a file written by hand may say anything.)
                $n = @()
                foreach ($value in $v[8..11]) { $one = 0.0; if ([double]::TryParse("$value", [Globalization.NumberStyles]::Float, $inv, [ref]$one) -and $one -ge 0 -and $one -le 1e9) { $n += $one } }
                if ($n.Count -eq 4) { $figures = T 'figures' @($n[0], $n[1], $n[2], (Format-Time $n[3])) }
            }
            if ($h.set) { try { $said += Get-SummaryOf (ConvertTo-Table $h.set) } catch { } }
            if ("$($v[4])") { $said += T 'hWithSave' @("$($v[4])") }
            # (The code it ended with by itself, where that was not 0; an entry from before has none.)
            if ("$($v[5])" -and "$($v[5])" -ne '0') { $said += T 'hWithExit' @((Get-Exit $v[5]).text) }
            # (And by what it was ended here, where it was the memory guard.)
            if ("$($v[6])" -eq 'guard') { $said += T 'hWithGuard' } elseif ("$($v[6])" -eq 'stall') { $said += T 'hWithStall' }
            # (And that its time is in no total, where it is more than one session's can be.)
            $long = 0.0
            if ([double]::TryParse("$($v[1])", [Globalization.NumberStyles]::Float, $inv, [ref]$long) -and $long -gt $script:sessionMost) { $said += T 'hWithNoCount' @((Format-Time $script:sessionMost)) }
            $more = $said -join '  ·  '
            T 'hSessionSaid' @($v[0], (Format-Time $v[1]), [double]$v[2], [int]$v[3])
        }
        'hSessionNone' {
            if ("$($v[2])" -and "$($v[2])" -ne '0') { $more = T 'hWithExit' @((Get-Exit $v[2]).text) } elseif ("$($v[3])" -eq 'guard') { $more = T 'hWithGuard' } elseif ("$($v[3])" -eq 'stall') { $more = T 'hWithStall' }
            T 'hSessionNone' @($v[0], (Format-Time $v[1]))
        }
        'hStepDone' { T 'hStepDone' @($v[0], (Format-Time $v[1])) }
        # (When the backup that was brought back was made: kept as its manifest writes it, said as the language shown writes a time.)
        'hSaveRestore' { $when = try { [datetime]::ParseExact("$($v[0])", 'yyyy-MM-dd HH:mm:ss', $inv).ToString((T 'date')) } catch { "$($v[0])" }; T 'hSaveRestore' @($when, $v[1]) }
        'hStepFailed' { $code = Get-Exit $v[1]; if ($code.means) { $more = $code.text }; T 'hStepFailed' @($v[0], $code.name) }
        { $_ -like 'hCheck_*' } { if ("$($v[2])") { $more = T 'hWithList' @("$($v[2])") }; T $h.key $v }
        default { if ($script:texts.de.ContainsKey("$($h.key)")) { T $h.key $v } else { "$($h.key) $($v -join ' ')" } }
    }
    @{ text = $text; more = $more; figures = $figures }
}
function Show-History {
    if ($script:tab -ne 'history') { return }
    $panel = $ui.HList; $panel.Children.Clear()
    $ui.HClear.IsEnabled = $script:history.Count -gt 0
    # (A file of the history that could not be read and was moved aside: said here too.)
    if ($script:historyBrokenAt) { $note = New-Text (T 'historyBroken' @($script:historyBrokenAt)) 12 1 '#ffd166' -Wrap; $note.Margin = New-Edge 0 0 0 12; [void]$panel.Children.Add($note) }
    if (-not $script:history.Count) { [void]$panel.Children.Add((New-Text (T 'historyNone') 12.5 0.7 $null -Wrap)); return }
    $day = ''
    # (Newest first; the last 200 are shown.)
    for ($i = $script:history.Count - 1; $i -ge [math]::Max(0, $script:history.Count - 200); $i--) {
        $h = $script:history[$i]
        $when = try { [datetime]::ParseExact($h.at, 'yyyy-MM-dd HH:mm:ss', $inv) } catch { $null }
        $date = if ($when) { $when.ToString($(if ($config.language -eq 'de') { 'dddd, d. MMMM yyyy' } else { 'dddd, MMMM d, yyyy' }), $(if ($config.language -eq 'de') { [Globalization.CultureInfo]::GetCultureInfo('de-DE') } else { [Globalization.CultureInfo]::GetCultureInfo('en-US') })) } else { '' }
        if ($date -ne $day) {
            $day = $date
            $head = New-Text $date 11 0.6 $null -Bold; $head.Margin = New-Edge 0 $(if ($panel.Children.Count) { 12 } else { 0 }) 0 6
            [void]$panel.Children.Add($head)
        }
        $said = Get-HistoryText $h
        $row = New-Object Windows.Controls.Border
        $row.CornerRadius = 8; $row.Padding = New-Edge 12 7 12 8; $row.Margin = New-Edge 0 0 0 4; $row.Background = Get-Brush '#1e1338'; $row.BorderBrush = Get-Brush '#352256'; $row.BorderThickness = 1
        $g = New-Object Windows.Controls.Grid
        foreach ($w in 56, 20, 0) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = if ($w) { New-Object Windows.GridLength $w } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($c) }
        $time = New-Text $(if ($when) { $when.ToString('HH:mm') } else { '' }) 12 0.6; $time.VerticalAlignment = 'Top'; $time.Margin = New-Edge 0 1 0 0
        $dot = New-Object Windows.Shapes.Ellipse; $dot.Width = 9; $dot.Height = 9; $dot.Fill = Get-Brush $(if ($historyColour["$($h.kind)"]) { $historyColour["$($h.kind)"] } else { '#9d8ac7' }); $dot.VerticalAlignment = 'Top'; $dot.HorizontalAlignment = 'Left'; $dot.Margin = New-Edge 0 5 0 0
        $text = New-Object Windows.Controls.StackPanel
        [void]$text.Children.Add((New-Text $said.text 13 1 $null -Bold -Wrap))
        if ($said.figures) { [void]$text.Children.Add((New-Text $said.figures 11.5 0.95 '#ffb27a' -Wrap)) }
        if ($said.more) { [void]$text.Children.Add((New-Text $said.more 11.5 0.65 $null -Wrap)) }
        Add-Cell $g 0 $time; Add-Cell $g 1 $dot; Add-Cell $g 2 $text
        $row.Child = $g
        [void]$panel.Children.Add($row)
    }
}
function Set-HistoryTexts {
    $ui.HHistory.Text = T 'hHistory'; $ui.HClear.Content = T 'hClear'
    Show-Pack
    Show-History
}
$ui.HClear.Add_Click({
    if (-not (Show-Ask (T 'askClearTitle') (T 'askClear') (T 'askClearYes') (T 'askNo'))) { return }
    $script:history.Clear()
    Save-History
    Show-History
    # (The time played of the title is read from these entries: launcher.ps1, Get-TitlePlayed.)
    Show-Game
})

# ---- The logs, packed for someone else to read ----
# The work, as it runs beside the window. `$job`: `zip` (the file to make), `files` (each `name`,
# as it is called in the zip, and `from`, the file it is read from), `hide` (what is replaced:
# `home`, `game`, `user`, `pc`), `system` (the lines system.txt begins with), `made` (when),
# `cap` (of one file, no more than its last so many bytes) and `block` (so many signs are read
# at a time). What it gives back: `zip`, `error` ('' if the zip is there), and of each file its
# `name`, its `bytes` as written, whether it was `cut`, the `counts` of what was replaced in it,
# and `failed` (why it is not, or not all, in the zip).
$script:packWork = {
    param($job)
    # What is replaced, as one pattern that goes through a text once: at each place the first of
    # these that fits is taken, the longer folder before the shorter, then the longer name before
    # the shorter. A folder fits however its parts are held together (\, the \\ and \\\\ of JSON,
    # or /) and not where its last part goes on (C:\Users\Max does not hide C:\Users\Maxine); a
    # name fits only where no letter or digit stands before or behind it. `hold`: no more signs
    # than that can be one replacement together with the sign behind it.
    function New-Hiding($hide) {
        # (A sign that is not plain ASCII may have been written in another code page than the one
        # it is read in: any one or two such signs stand for it.)
        $plain = { param($text) -join @("$text".ToCharArray() | ForEach-Object { if ([int]$_ -lt 128) { [regex]::Escape("$_") } else { '[^\x00-\x7F]{1,2}' } }) }
        $folders = @(); $names = @()
        foreach ($pair in @('home', '%USERPROFILE%'), @('game', '<game>')) {
            $parts = @("$($hide[$pair[0]])".Trim().TrimEnd('\', '/') -split '[\\/]+' | Where-Object { $_ })
            # (A drive alone is nobody's folder: a game in D:\ gives nothing to replace.)
            if ($parts.Count -lt 2) { continue }
            $folders += @{ key = $pair[0]; with = $pair[1]; long = ($parts -join '\').Length; most = 2 * ($parts -join '').Length + 4 * ($parts.Count - 1)
                pattern = (@($parts | ForEach-Object { & $plain $_ }) -join '(?:\\{1,4}|/)') + '(?![\p{L}\p{N}])' }
        }
        foreach ($pair in @('user', '<user>'), @('pc', '<pc>')) {
            $name = "$($hide[$pair[0]])".Trim()
            if (-not $name) { continue }
            $names += @{ key = $pair[0]; with = $pair[1]; long = $name.Length; most = 2 * $name.Length; pattern = '(?<![\p{L}\p{N}])' + (& $plain $name) + '(?![\p{L}\p{N}])' }
        }
        if ($folders.Count -eq 2 -and $folders[1].long -gt $folders[0].long) { $folders = @($folders[1], $folders[0]) }
        if ($names.Count -eq 2 -and $names[1].long -gt $names[0].long) { $names = @($names[1], $names[0]) }
        $rules = @($folders) + @($names)
        $hiding = @{ keys = @($rules | ForEach-Object { $_.key }); with = @{}; hold = 2; regex = $null }
        foreach ($rule in $rules) { $hiding.with[$rule.key] = $rule.with; $hiding.hold = [math]::Max($hiding.hold, $rule.most + 2) }
        if ($rules.Count) {
            $hiding.regex = New-Object Text.RegularExpressions.Regex ((@($rules | ForEach-Object { "(?<$($_.key)>$($_.pattern))" }) -join '|'), ([Text.RegularExpressions.RegexOptions]'IgnoreCase, CultureInvariant, Compiled'))
        }
        $hiding
    }
    # A piece of `$text` with the replacements made, counted by kind in `$counts`. The piece
    # begins at `$from` (what stands before it is only looked back at) and no replacement begins
    # at `$upTo` or behind it. What was made of it, and where in `$text` it ended.
    function Hide-Text($hiding, $text, $from, $upTo, $counts) {
        $made = New-Object Text.StringBuilder
        $at = $from
        if ($hiding.regex) {
            $found = $hiding.regex.Match($text, $from)
            while ($found.Success -and $found.Index -lt $upTo) {
                [void]$made.Append($text, $at, $found.Index - $at)
                foreach ($key in $hiding.keys) { if ($found.Groups[$key].Success) { [void]$made.Append($hiding.with[$key]); $counts[$key] = [int]$counts[$key] + 1; break } }
                $at = $found.Index + $found.Length
                $found = $found.NextMatch()
            }
        }
        $end = [math]::Max($at, [math]::Min($upTo, $text.Length))
        [void]$made.Append($text, $at, $end - $at)
        @{ text = $made.ToString(); end = $end }
    }
    # A text through the replacements, from `$reader` to `$writer`, a block at a time. No
    # replacement is cut in two where one block ends: of what is read, the end that could still
    # be the beginning of one is held back and looked at again with the next block, and one sign
    # stays before it to be looked back at. The bytes written.
    function Copy-Hidden($reader, $writer, $hiding, $counts, $block) {
        $buffer = New-Object char[] ([math]::Max(1, [int]$block))
        $text = ''; $from = 0; $bytes = [long]0
        for (;;) {
            $read = $reader.Read($buffer, 0, $buffer.Length)
            $last = $read -le 0
            if (-not $last) { $text += [string]::new($buffer, 0, $read) }
            $upTo = if ($last) { $text.Length } else { $text.Length - $hiding.hold }
            if ($upTo -gt $from) {
                $made = Hide-Text $hiding $text $from $upTo $counts
                $writer.Write($made.text); $bytes += [Text.Encoding]::UTF8.GetByteCount($made.text)
                $kept = [math]::Max(0, $made.end - 1)
                $text = $text.Substring($kept); $from = $made.end - $kept
            }
            if ($last) { break }
        }
        $writer.Flush()
        $bytes
    }
    # One file into the zip (its last `$cap` bytes, from the first whole line of them). It is
    # opened as a log that is still being written can be, and read as its mark says it is written
    # (UTF-8 where it has none).
    function Add-Hidden($zip, $name, $file, $hiding, $cap, $block) {
        $said = @{ name = "$name"; bytes = [long]0; cut = $false; counts = @{ home = 0; game = 0; user = 0; pc = 0 }; failed = '' }
        $from = [IO.File]::Open($file, 'Open', 'Read', 'ReadWrite')
        try {
            $mark = New-Object byte[] 2
            $two = $from.Read($mark, 0, 2) -eq 2; $from.Position = 0
            $wide = $two -and (($mark[0] -eq 0xFF -and $mark[1] -eq 0xFE) -or ($mark[0] -eq 0xFE -and $mark[1] -eq 0xFF))
            $code = if (-not $wide) { New-Object Text.UTF8Encoding $false } elseif ($mark[0] -eq 0xFF) { [Text.Encoding]::Unicode } else { [Text.Encoding]::BigEndianUnicode }
            $said.cut = $from.Length -gt $cap
            if ($said.cut) { $skip = $from.Length - $cap; if ($wide) { $skip -= $skip % 2 }; $from.Position = $skip }
            $reader = New-Object IO.StreamReader $from, $code, (-not $said.cut), 65536
            if ($said.cut) { [void]$reader.ReadLine() }
            $to = $zip.CreateEntry("$name", [IO.Compression.CompressionLevel]::Optimal).Open()
            try {
                $writer = New-Object IO.StreamWriter $to, (New-Object Text.UTF8Encoding $false), 65536
                $said.bytes = Copy-Hidden $reader $writer $hiding $said.counts $block
            } finally { $to.Dispose() }
        } finally { $from.Dispose() }
        $said
    }
    # A text made here (system.txt, MANIFEST.txt) into the zip, through the same replacements.
    function Add-HiddenText($zip, $name, $text, $hiding, $block) {
        $said = @{ name = "$name"; bytes = [long]0; cut = $false; counts = @{ home = 0; game = 0; user = 0; pc = 0 }; failed = '' }
        $to = $zip.CreateEntry("$name", [IO.Compression.CompressionLevel]::Optimal).Open()
        try {
            $writer = New-Object IO.StreamWriter $to, (New-Object Text.UTF8Encoding $false), 65536
            $said.bytes = Copy-Hidden (New-Object IO.StringReader "$text") $writer $hiding $said.counts $block
        } finally { $to.Dispose() }
        $said
    }
    # What the computer is, as far as it matters to whoever reads the logs: read from Windows,
    # and only this of it (no name of the computer or its user, no serial number, no address).
    function Get-SystemText($before) {
        $inv = [Globalization.CultureInfo]::InvariantCulture
        $lines = @($before)
        try {
            $os = Get-CimInstance Win32_OperatingSystem -Property Caption, Version, OSArchitecture, TotalVirtualMemorySize -ErrorAction Stop
            $lines += "Windows: $("$($os.Caption)".Replace('Microsoft ', '').Trim()), $($os.OSArchitecture), version $($os.Version)"
            $lines += [string]::Format($inv, 'Commit limit: {0:0.0} GB', [double]$os.TotalVirtualMemorySize / 1MB)
        } catch { $lines += "Windows: $([Environment]::OSVersion.VersionString)" }
        try { foreach ($cpu in @(Get-CimInstance Win32_Processor -Property Name, NumberOfCores, NumberOfLogicalProcessors -ErrorAction Stop)) { $lines += "Processor: $("$($cpu.Name)".Trim() -replace '\s+', ' '), $($cpu.NumberOfCores) cores, $($cpu.NumberOfLogicalProcessors) threads" } } catch { $lines += 'Processor: not read' }
        try { $lines += [string]::Format($inv, 'Memory: {0:0.0} GB', [double](Get-CimInstance Win32_ComputerSystem -Property TotalPhysicalMemory -ErrorAction Stop).TotalPhysicalMemory / 1GB) } catch { $lines += 'Memory: not read' }
        try { foreach ($card in @(Get-CimInstance Win32_VideoController -Property Name, DriverVersion -ErrorAction Stop)) { $lines += "Graphics card: $($card.Name), driver $($card.DriverVersion)" } } catch { $lines += 'Graphics card: not read' }
        ($lines -join "`r`n") + "`r`n"
    }
    $partial = "$($job.zip).partial"
    $result = @{ zip = "$($job.zip)"; error = ''; files = @() }
    try {
        Add-Type -AssemblyName System.IO.Compression
        $hiding = New-Hiding $job.hide
        $file = [IO.File]::Open($partial, 'Create', 'ReadWrite', 'None')
        try {
            $zip = New-Object IO.Compression.ZipArchive $file, ([IO.Compression.ZipArchiveMode]::Create), $true
            try {
                foreach ($f in @($job.files)) {
                    # (A log that cannot be read is said so in the list; the others still go in.)
                    try { $result.files += Add-Hidden $zip $f.name $f.from $hiding $job.cap $job.block }
                    catch {
                        $why = $_.Exception; if ($why.InnerException) { $why = $why.InnerException }
                        $result.files += @{ name = "$($f.name)"; bytes = [long]0; cut = $false; counts = @{ home = 0; game = 0; user = 0; pc = 0 }; failed = "$($why.Message)".Trim() }
                    }
                }
                $result.files += Add-HiddenText $zip 'system.txt' (Get-SystemText $job.system) $hiding $job.block
                $names = @{ home = 'the user''s folder -> %USERPROFILE%'; game = 'the game''s folder -> <game>'; user = 'the user''s name -> <user>'; pc = 'the computer''s name -> <pc>' }
                $list = @('VIctory Launcher log package', "Made: $($job.made)",
                    "Replaced in every file, without regard to case: $(@($hiding.keys | ForEach-Object { $names[$_] }) -join '; ') (a name only where it stands as a word of its own).",
                    'Not in it: files of the game, saves, memory dumps.', '',
                    ('{0,-44} {1,13} {2,7} {3,6} {4,6} {5,6}  {6}' -f 'file', 'bytes', 'folder', 'game', 'user', 'pc', 'note'))
                foreach ($f in $result.files) {
                    $note = @($(if ($f.cut) { "only its last $([int]($job.cap / 1MB)) MB" }), $(if ($f.failed) { "not read whole: $($f.failed)" })) | Where-Object { $_ }
                    $list += '{0,-44} {1,13} {2,7} {3,6} {4,6} {5,6}  {6}' -f $f.name, $f.bytes, $f.counts.home, $f.counts.game, $f.counts.user, $f.counts.pc, ($note -join '; ')
                }
                $list += '', 'MANIFEST.txt (this list) went through the same replacements and is not counted here.'
                $result.files += Add-HiddenText $zip 'MANIFEST.txt' (($list -join "`r`n") + "`r`n") $hiding $job.block
            } finally { $zip.Dispose() }
        } finally { $file.Dispose() }
        if ([IO.File]::Exists($job.zip)) { [IO.File]::Delete($job.zip) }
        [IO.File]::Move($partial, $job.zip)
    } catch {
        $why = $_.Exception; if ($why.InnerException) { $why = $why.InnerException }
        $result.error = "$($why.Message)".Trim()
        try { if ([IO.File]::Exists($partial)) { [IO.File]::Delete($partial) } } catch { }
    }
    $result
}
$script:pack = $null
# Where the zip goes: the desktop; the folder of what the launcher keeps where there is none, or
# where another settings file than launcher.json is in use (a trial leaves the desktop alone).
function Get-PackPlace {
    $desk = [Environment]::GetFolderPath('Desktop')
    if ($ConfigFile -or -not $desk -or -not (Test-Path -LiteralPath $desk -PathType Container)) { Split-Path $historyFile } else { $desk }
}
# What goes into the package now: where it is written, the files that are there, what is replaced.
function Get-PackJob {
    $to = Get-PackPlace
    $now = Get-Date
    $files = @()
    $take = { param($name, $file) if ((Test-Path -LiteralPath $file -PathType Leaf) -and (Get-Item -LiteralPath $file).Length -gt 0) { @{ name = $name; from = "$file" } } }
    # The launcher's own: what its steps said, and what was done.
    foreach ($f in @(Get-ChildItem -LiteralPath $state -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^launcher-[A-Za-z]+\.out(\.err)?$' } | Sort-Object Name)) { $files += & $take "launcher/$($f.Name)" $f.FullName }
    $files += & $take 'launcher/history.json' $historyFile
    # The runtime's: the session that runs or ran last, the newest logs kept of the fork chosen
    # (named as Complete-Session names them), and the logs that fork wrote beside its own data.
    $logs = Join-Path $state 'logs'
    foreach ($name in 'session.out', 'session.out.err') { $files += & $take "runtime/$name" (Join-Path $logs $name) }
    $named = "$(if ($script:fork.name) { $script:fork.name } else { 'victory' })" -replace '[^A-Za-z0-9_.-]+', '-'
    if (Test-Path -LiteralPath $logs) {
        foreach ($f in @(Get-ChildItem -LiteralPath $logs -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match ('^' + [regex]::Escape($named) + '-\d{8}-\d{4}\.log$') } | Sort-Object LastWriteTime -Descending | Select-Object -First 3)) { $files += & $take "runtime/$($f.Name)" $f.FullName }
    }
    $data = Get-ForkData
    if ($data -and (Test-Path -LiteralPath $data -PathType Container)) {
        $near = @(Get-ChildItem -LiteralPath $data -File -Filter '*.log' -ErrorAction SilentlyContinue) + @(Get-ChildItem -LiteralPath $data -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'saves' } | ForEach-Object { Get-ChildItem -LiteralPath $_.FullName -File -Filter '*.log' -ErrorAction SilentlyContinue })
        foreach ($f in @($near | Where-Object { $_.Extension -eq '.log' } | Sort-Object LastWriteTime -Descending | Select-Object -First 3)) { $files += & $take ('runtime/data/' + $f.FullName.Substring($data.TrimEnd('\').Length + 1).Replace('\', '/')) $f.FullName }
    }
    # What system.txt begins with: the launcher, and the fork with what is chosen (said in English, as the rest of that file).
    $system = @("VIctory Launcher $launcherVersion", "Made: $($now.ToString('yyyy-MM-dd HH:mm:ss', $inv))")
    if ($script:victory) {
        $system += "Fork: $(if ($script:fork.name) { $script:fork.name } else { Split-Path $script:root -Leaf }) ($(Split-Path $script:victory -Leaf) of $((Get-Item -LiteralPath $script:victory).LastWriteTime.ToString('yyyy-MM-dd HH:mm', $inv)), translator $($script:version))"
        $system += "Started through: $(if ($script:starter -eq 'direct') { "$($script:procName).exe $($script:verb)".Trim() } else { "scripts\$($script:starter).ps1" })"
        $shown = $config.language
        try { $config.language = 'en'; $system += "Settings: $(Get-Summary)" } catch { } finally { $config.language = $shown }
    }
    @{ zip = (Join-Path $to "VIctory-logs-$($now.ToString('yyyyMMdd-HHmmss', $inv)).zip"); files = @($files | Where-Object { $_ }); cap = 200MB; block = 1MB
        hide = @{ home = "$env:USERPROFILE"; game = (Get-Game); user = "$env:USERNAME"; pc = "$env:COMPUTERNAME" }; system = $system; made = $now.ToString('yyyy-MM-dd HH:mm:ss', $inv) }
}
# The button is pressed: the work is begun beside the window.
function Start-Pack {
    if ($script:pack) { return }
    try {
        $job = Get-PackJob
        $shell = [powershell]::Create()
        [void]$shell.AddScript($script:packWork.ToString()).AddArgument($job)
        $script:pack = @{ shell = $shell; handle = $shell.BeginInvoke(); zip = "$($job.zip)" }
    } catch { $script:pack = $null; Say (T 'packFailed' @($_.Exception.Message)); Add-History 'launcher' 'hPackFailed' @($_.Exception.Message) }
    Show-Pack
}
# (The window closes while the logs are packed: the work is stopped, and its part removed.)
function Stop-Pack {
    $p = $script:pack
    if (-not $p) { return }
    $script:pack = $null
    try { $p.shell.Stop() } catch { }
    try { $p.shell.Dispose() } catch { }
    try { if ([IO.File]::Exists("$($p.zip).partial")) { [IO.File]::Delete("$($p.zip).partial") } } catch { }
}
# (Each look of the window's timer.) The work is over: what came of it is said, in the lines and
# as an entry here.
function Step-Pack {
    $p = $script:pack
    if (-not $p -or -not $p.handle.IsCompleted) { return }
    $script:pack = $null
    $made = @{}; $why = ''
    try {
        $made = ConvertTo-Table (@($p.shell.EndInvoke($p.handle)) | Select-Object -Last 1)
        if (-not $made.zip -and $p.shell.Streams.Error.Count) { $why = "$($p.shell.Streams.Error[0])" }
    } catch { $why = $_.Exception.Message } finally { $p.shell.Dispose() }
    if ($made.error) { $why = "$($made.error)" }
    if ($made.zip -and -not $why) {
        $files = @($made.files | ForEach-Object { ConvertTo-Table $_ })
        $replaced = 0
        foreach ($f in $files) { foreach ($n in @((ConvertTo-Table $f.counts).Values)) { $replaced += [int]$n } }
        Say (T 'packDone' @("$($made.zip)", $files.Count, $replaced))
        if (-not @($files | Where-Object { "$($_.name)" -like 'runtime/*' }).Count) { Say (T 'packNoLog') }
        Add-History 'launcher' 'hPackDone' @("$($made.zip)", $files.Count, $replaced)
    } else {
        if (-not $why) { $why = '?' }
        Say (T 'packFailed' @($why)); Add-History 'launcher' 'hPackFailed' @($why)
    }
    Show-Pack
}
function Show-Pack {
    $ui.HPack.Content = T $(if ($script:pack) { 'hPacking' } else { 'hPack' }); $ui.HPack.IsEnabled = -not $script:pack
    $ui.HPack.ToolTip = T 'hPackTip' @((Get-PackPlace))
}
$ui.HPack.Add_Click({ Start-Pack })
