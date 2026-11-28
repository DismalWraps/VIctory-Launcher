# The launcher's tab of what was done, newest first. Read into launcher.ps1 (it uses that file's
# window, texts and question; it is not run by itself).
#
# What is kept (launcher.ps1, Add-History; %LOCALAPPDATA%\VIctory-Launcher\history.json, the last
# 400): every session with its fork, its time, its frame rate and the settings it ran with; every
# step that ended (a download, a build, the preparation); every check of the game's files;
# changes of the fork in use and of the save. An entry is a key of a text and what is put into
# it, so that it reads in the language shown now.

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            hHistory = 'VERLAUF'; hClear = 'Verlauf leeren'
            historyNone = 'Noch nichts. Hier steht, was du mit dem Launcher gemacht hast: Sitzungen mit Dauer und Bildrate, Downloads und Builds, Prüfungen, Wechsel von Fork und Spielstand.'
            hSessionSaid = '{0}: {1} gespielt, Ø {2:n1} fps aus {3:n0} Messwerten'; hSessionNone = '{0}: Sitzung von {1}, die Laufzeit hat keine Bildrate gemeldet'; hWithSave = 'Spielstand „{0}“'
            hStepDone = '{0}: fertig nach {1}'; hStepFailed = '{0}: mit Fehler {1} beendet'
            hCheck_same = 'Spieldateien geprüft: alle {0:n0} Dateien ({1:n1} GB) stimmen'; hCheck_differs = 'Spieldateien geprüft: {3} verändert, {4} fehlen, {5} unlesbar (von {0:n0} Dateien)'
            hCheck_recorded = 'Stand der Spieldateien festgehalten: {0:n0} Dateien ({1:n1} GB)'; hWithList = 'Prüfsummenliste „{0}“'
            hUse = 'Fork in Verwendung: {0}'; hPcApplied = 'Empfehlung des PC-Checks übernommen: {0}'
            hSaveUse = 'Spielstand gewählt: {0}'; hSaveOwn = 'Spielstand gewählt: der aktive des Forks'; hSaveNew = 'Neuer Spielstand: {0}'
            hSaveCopy = 'Spielstand kopiert: {0} → {1}'; hSaveRename = 'Spielstand umbenannt: {0} → {1}'; hSaveDelete = 'Spielstand gelöscht (verschoben): {0}'; hSaveTake = 'Spielstand übernommen: {0} → {1}'
            askClearTitle = 'Verlauf leeren?'; askClear = 'Alle Einträge des Verlaufs werden entfernt. Messwerte und Spielzeiten der Forks bleiben.'; askClearYes = 'Leeren'
        }
        en = @{
            hHistory = 'HISTORY'; hClear = 'Clear the history'
            historyNone = 'Nothing yet. This is where what you did with the launcher is kept: sessions with their time and frame rate, downloads and builds, checks, changes of fork and save.'
            hSessionSaid = '{0}: played {1}, {2:n1} fps on average of {3:n0} readings'; hSessionNone = '{0}: a session of {1}, the runtime said no frame rate'; hWithSave = 'save "{0}"'
            hStepDone = '{0}: done after {1}'; hStepFailed = '{0}: ended with error {1}'
            hCheck_same = 'Game files verified: all {0:n0} files ({1:n1} GB) match'; hCheck_differs = 'Game files verified: {3} changed, {4} missing, {5} unreadable (of {0:n0} files)'
            hCheck_recorded = 'State of the game files written down: {0:n0} files ({1:n1} GB)'; hWithList = 'list of checksums "{0}"'
            hUse = 'Fork in use: {0}'; hPcApplied = 'The PC check''s recommendation applied: {0}'
            hSaveUse = 'Save chosen: {0}'; hSaveOwn = 'Save chosen: the fork''s active one'; hSaveNew = 'New save: {0}'
            hSaveCopy = 'Save copied: {0} → {1}'; hSaveRename = 'Save renamed: {0} → {1}'; hSaveDelete = 'Save deleted (moved aside): {0}'; hSaveTake = 'Save taken over: {0} → {1}'
            askClearTitle = 'Clear the history?'; askClear = 'Every entry of the history is removed. The forks'' readings and times played stay.'; askClearYes = 'Clear'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}
$historyColour = @{ session = '#ff8ac0'; step = '#ffb27a'; check = '#7ef0b0'; fork = '#8aecff'; save = '#c9a6ff'; pc = '#ffd166' }

# One entry as text: what happened, and a second line where there is more to say.
function Get-HistoryText($h) {
    $v = @($h.values); $more = ''
    $text = switch ($h.key) {
        'hSession' {
            $said = @()
            if ($h.set) { try { $said += Get-SummaryOf (ConvertTo-Table $h.set) } catch { } }
            if ("$($v[4])") { $said += T 'hWithSave' @("$($v[4])") }
            $more = $said -join '  ·  '
            T 'hSessionSaid' @($v[0], (Format-Time $v[1]), [double]$v[2], [int]$v[3])
        }
        'hSessionNone' { T 'hSessionNone' @($v[0], (Format-Time $v[1])) }
        'hStepDone' { T 'hStepDone' @($v[0], (Format-Time $v[1])) }
        { $_ -like 'hCheck_*' } { if ("$($v[2])") { $more = T 'hWithList' @("$($v[2])") }; T $h.key $v }
        default { if ($script:texts.de.ContainsKey("$($h.key)")) { T $h.key $v } else { "$($h.key) $($v -join ' ')" } }
    }
    @{ text = $text; more = $more }
}
function Show-History {
    if ($script:tab -ne 'history') { return }
    $panel = $ui.HList; $panel.Children.Clear()
    $ui.HClear.IsEnabled = $script:history.Count -gt 0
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
        if ($said.more) { [void]$text.Children.Add((New-Text $said.more 11.5 0.65 $null -Wrap)) }
        Add-Cell $g 0 $time; Add-Cell $g 1 $dot; Add-Cell $g 2 $text
        $row.Child = $g
        [void]$panel.Children.Add($row)
    }
}
function Set-HistoryTexts {
    $ui.HHistory.Text = T 'hHistory'; $ui.HClear.Content = T 'hClear'
    Show-History
}
$ui.HClear.Add_Click({
    if (-not (Show-Ask (T 'askClearTitle') (T 'askClear') (T 'askClearYes') (T 'askNo'))) { return }
    $script:history.Clear()
    if ($keep) { try { Set-Content -LiteralPath $historyFile -Value '[]' -Encoding utf8 } catch { } }
    Show-History
})
