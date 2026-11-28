# The launcher's tab for the saves. Read into launcher.ps1 (it uses that file's window, texts and
# question; it is not run by itself).
#
# A save here is a whole folder the runtime keeps its data in (the title's saves, its settings,
# what it stores beside them). Without the launcher saying anything a fork uses its own folder;
# with a save of the launcher's chosen, every fork started here is told that folder
# (VICTORY_DATA_DIR), so forks can share one, and several can be kept side by side.
#
# The launcher's saves are folders under %LOCALAPPDATA%\VIctory-Launcher\saves. A new one is
# empty (the game begins anew), a copy is a copy, and a folder a runtime already has
# (%LOCALAPPDATA%\<its name>\data) can be taken over as a copy. Deleting moves a save to
# saves-deleted beside them, with the time in its name: nothing of a save is destroyed here.

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            hSaves = 'SPIELSTÄNDE'; sNew = '+ Neuer Spielstand'; sFolder = 'Ordner öffnen'
            savesSay = 'Ein Spielstand ist hier der ganze Ordner, in dem die Laufzeit ihre Daten ablegt (Speicherstände und Einstellungen des Spiels). „Aktiver des Forks“ heißt: jeder Fork nimmt seinen eigenen. Wählst du einen Spielstand des Launchers, benutzt ihn jeder Fork, den du hier startest.'
            sUsed = '▶ in Verwendung'; sOwnSub = 'Der Launcher übergibt nichts: jeder Fork benutzt seinen eigenen Ordner.'
            sSub = '{0} · zuletzt geändert {1}'; sEmpty = 'leer (das Spiel beginnt von vorn)'; sMb = '{0:n1} MB'
            sdOwn = 'Aktiver Spielstand des Forks'; sdOwnSay = 'So ist es ohne Launcher auch: Der Fork legt seinen Spielstand dort ab, wo er es von sich aus tut. Zwei Forks teilen ihn sich nur, wenn sie denselben Ordner benutzen.'
            sdAt = 'Ordner: {0}'; sdNone = 'Wähle links einen Spielstand.'
            sdUse = 'Diesen verwenden'; sdInUse = 'Wird verwendet'; sdCopy = 'Kopieren'; sdDelete = 'Löschen'; sdOpen = 'Ordner öffnen'
            sdRename = 'Umbenennen'; sdName = 'Name'; sdBadName = 'Dieser Name geht nicht: leer, schon vergeben oder mit Zeichen, die ein Ordner nicht haben darf.'
            sdRuns = 'Während das Spiel läuft, lässt sich der verwendete Spielstand nicht umbenennen oder löschen.'
            hTake = 'VORHANDENEN SPIELSTAND ÜBERNEHMEN'; takeSay = 'Ordner, in denen eine Laufzeit auf diesem Rechner schon einen Spielstand abgelegt hat. „Übernehmen“ macht eine Kopie daraus; das Original bleibt, wie es ist.'
            takeNone = 'Auf diesem Rechner wurde kein Spielstand einer Laufzeit gefunden.'; takeDo = 'Übernehmen: {0}'; takeSub = '{0} · zuletzt geändert {1}'
            askDeleteTitle = '„{0}“ löschen?'; askDelete = 'Der Spielstand wird aus der Liste genommen und nach{1}{2}{1}verschoben. Dort lässt er sich wiederholen, bis du den Ordner selbst leerst.'; askDeleteYes = 'Löschen'
            saveMade = 'Neuer Spielstand: {0}'; saveCopied = 'Spielstand kopiert: {0}'; saveRenamed = 'Spielstand umbenannt: {0}'; saveDeleted = 'Spielstand verschoben nach {0}'; saveTaken = 'Spielstand übernommen: {0}'
            saveNow = 'Spielstand für den nächsten Start: {0}'
        }
        en = @{
            hSaves = 'SAVES'; sNew = '+ New save'; sFolder = 'Open folder'
            savesSay = 'A save here is the whole folder the runtime keeps its data in (the game''s saves and settings). "The fork''s active one" means: every fork takes its own. If you choose one of the launcher''s saves, every fork you start here uses it.'
            sUsed = '▶ in use'; sOwnSub = 'The launcher passes nothing: every fork uses its own folder.'
            sSub = '{0} · last changed {1}'; sEmpty = 'empty (the game begins anew)'; sMb = '{0:n1} MB'
            sdOwn = 'The fork''s active save'; sdOwnSay = 'As it is without the launcher: the fork keeps its save where it does by itself. Two forks share it only if they use the same folder.'
            sdAt = 'Folder: {0}'; sdNone = 'Pick a save on the left.'
            sdUse = 'Use this one'; sdInUse = 'In use'; sdCopy = 'Copy'; sdDelete = 'Delete'; sdOpen = 'Open folder'
            sdRename = 'Rename'; sdName = 'Name'; sdBadName = 'That name will not do: empty, taken already, or with signs a folder may not have.'
            sdRuns = 'While the game runs, the save in use cannot be renamed or deleted.'
            hTake = 'TAKE OVER A SAVE THAT IS THERE'; takeSay = 'Folders in which a runtime on this computer has kept a save already. "Take over" makes a copy of it; the original stays as it is.'
            takeNone = 'No runtime''s save was found on this computer.'; takeDo = 'Take over: {0}'; takeSub = '{0} · last changed {1}'
            askDeleteTitle = 'Delete "{0}"?'; askDelete = 'The save is taken off the list and moved to{1}{2}{1}From there it can be brought back until you empty that folder yourself.'; askDeleteYes = 'Delete'
            saveMade = 'New save: {0}'; saveCopied = 'Save copied: {0}'; saveRenamed = 'Save renamed: {0}'; saveDeleted = 'Save moved to {0}'; saveTaken = 'Save taken over: {0}'
            saveNow = 'Save for the next start: {0}'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}
$script:savePick = $null; $script:saveParts = @{}

# How large a save is and when it last changed.
function Get-SaveInfo($dir) {
    $files = @(Get-ChildItem -LiteralPath $dir -Recurse -File -ErrorAction SilentlyContinue)
    $last = if ($files.Count) { ($files | Sort-Object LastWriteTime | Select-Object -Last 1).LastWriteTime } else { (Get-Item -LiteralPath $dir).LastWriteTime }
    @{ files = $files.Count; bytes = [double](($files | Measure-Object Length -Sum).Sum); last = $last }
}
function Get-SaveSub($dir) {
    $i = Get-SaveInfo $dir
    if (-not $i.files) { return T 'sEmpty' }
    T 'sSub' @((T 'sMb' @($i.bytes / 1MB)), $i.last.ToString((T 'date')))
}
# Whether the save in use may be changed now (not while the game has it).
function Test-SaveFree($name) { -not ((Test-Running) -and $config.save -eq $name) }
# The folders a runtime keeps a save in by itself: %LOCALAPPDATA%\<name>\data with a saves folder in it.
function Get-OtherSaves {
    $found = @()
    foreach ($folder in Get-ChildItem -LiteralPath $env:LOCALAPPDATA -Directory -ErrorAction SilentlyContinue) {
        $data = Join-Path $folder.FullName 'data'
        if ($folder.FullName -eq $state -or -not (Test-Path -LiteralPath $data)) { continue }
        if (-not (Get-ChildItem -LiteralPath $data -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'saves') } | Select-Object -First 1)) { continue }
        $found += @{ name = $folder.Name; dir = $data }
    }
    $found
}
function Get-FreeName($wanted) {
    $names = @(Get-Saves); $name = $wanted; $n = 2
    while ($names -contains $name) { $name = "$wanted $n"; $n++ }
    $name
}

function Use-Save($name) {
    if ("$name" -and @(Get-Saves) -notcontains $name) { return }
    $config.save = "$name"
    Show-Saves; Update-Form; Save-Config
    Say (T 'saveNow' @($(if ($name) { $name } else { T 'saveOwn' })))
    Add-History 'save' $(if ($name) { 'hSaveUse' } else { 'hSaveOwn' }) @("$name")
    Show-SaveList; Show-SaveDetail
}
# What the tab's buttons do (and, for whoever changes it, -Poke saves=<what>[:<name>]).
function Invoke-Save($what, $name = '') {
    New-Item -ItemType Directory -Force $savesDir | Out-Null
    $picked = "$($script:savePick)"
    switch ($what) {
        'folder' { Start-Process explorer.exe -ArgumentList "`"$savesDir`"" }
        'open' { if ($picked) { Start-Process explorer.exe -ArgumentList "`"$(Join-Path $savesDir $picked)`"" } }
        'use' { Use-Save $(if ($name) { $name } else { $picked }) }
        'new' {
            $n = 1; while (@(Get-Saves) -contains (T 'saveName' @($n))) { $n++ }
            $made = T 'saveName' @($n)
            New-Item -ItemType Directory -Force (Join-Path $savesDir $made) | Out-Null
            Say (T 'saveMade' @($made)); Add-History 'save' 'hSaveNew' @($made)
            $script:savePick = $made; Use-Save $made
        }
        'copy' {
            if (-not $picked) { return }
            $made = Get-FreeName (T 'saveCopyName' @($picked))
            Copy-Item -LiteralPath (Join-Path $savesDir $picked) -Destination (Join-Path $savesDir $made) -Recurse
            Say (T 'saveCopied' @($made)); Add-History 'save' 'hSaveCopy' @($picked, $made)
            $script:savePick = $made; Show-Saves; Show-SaveList; Show-SaveDetail
        }
        'rename' {
            if (-not $picked) { return }
            $to = "$(if ($name) { $name } elseif ($script:saveParts.name) { $script:saveParts.name.Text })".Trim().TrimEnd('.')
            if ($to -eq $picked) { return }
            if (-not $to -or $to.Length -gt 60 -or $to.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or @(Get-Saves) -contains $to) { Say (T 'sdBadName'); return }
            if (-not (Test-SaveFree $picked)) { Say (T 'sdRuns'); return }
            Rename-Item -LiteralPath (Join-Path $savesDir $picked) -NewName $to
            if ($config.save -eq $picked) { $config.save = $to; Save-Config; Update-Form }
            Say (T 'saveRenamed' @($to)); Add-History 'save' 'hSaveRename' @($picked, $to)
            $script:savePick = $to; Show-Saves; Show-SaveList; Show-SaveDetail
        }
        'delete' {
            if (-not $picked) { return }
            if (-not (Test-SaveFree $picked)) { Say (T 'sdRuns'); return }
            $to = Join-Path $savesGone ("$picked " + (Get-Date).ToString('yyyyMMdd-HHmmss'))
            # (A picture or a printed line asks nobody: it is a trial on saves of its own.)
            if (-not $Shot -and -not $PrintStart -and -not (Show-Ask (T 'askDeleteTitle' @($picked)) (T 'askDelete' @($picked, "`n", $savesGone)) (T 'askDeleteYes') (T 'askNo'))) { return }
            New-Item -ItemType Directory -Force $savesGone | Out-Null
            Move-Item -LiteralPath (Join-Path $savesDir $picked) -Destination $to
            if ($config.save -eq $picked) { $config.save = ''; Save-Config; Update-Form }
            Say (T 'saveDeleted' @($to)); Add-History 'save' 'hSaveDelete' @($picked)
            $script:savePick = ''; Show-Saves; Show-SaveList; Show-SaveDetail
        }
        'take' {
            $from = Get-OtherSaves | Where-Object { $_.name -eq $name } | Select-Object -First 1
            if (-not $from) { return }
            $made = Get-FreeName $from.name
            Copy-Item -LiteralPath $from.dir -Destination (Join-Path $savesDir $made) -Recurse
            Say (T 'saveTaken' @($made)); Add-History 'save' 'hSaveTake' @($from.name, $made)
            $script:savePick = $made; Show-Saves; Show-SaveList; Show-SaveDetail
        }
    }
}

function Show-SaveList {
    if ($script:tab -ne 'saves') { return }
    if ($null -eq $script:savePick) { $script:savePick = "$($config.save)" }
    $ui.SList.Children.Clear()
    foreach ($name in @('') + @(Get-Saves)) {
        $row = New-Object Windows.Controls.Border
        $row.CornerRadius = 9; $row.Padding = New-Edge 12 8 12 9; $row.Margin = New-Edge 0 0 0 5; $row.BorderThickness = 1; $row.Cursor = 'Hand'; $row.Tag = $name
        $on = $name -eq "$($script:savePick)"
        $row.Background = Get-Brush $(if ($on) { '#3a2466' } else { '#1e1338' }); $row.BorderBrush = Get-Brush $(if ($on) { '#ff5ea8' } else { '#352256' })
        $row.Add_MouseLeftButtonUp({ param($from, $e) $script:savePick = [string]$from.Tag; Show-SaveList; Show-SaveDetail })
        $g = New-Object Windows.Controls.Grid
        foreach ($w in 0, -1) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = if ($w) { [Windows.GridLength]::Auto } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($c) }
        $names = New-Object Windows.Controls.StackPanel
        [void]$names.Children.Add((New-Text $(if ($name) { $name } else { T 'saveOwn' }) 14 1 $null -Bold))
        [void]$names.Children.Add((New-Text $(if ($name) { Get-SaveSub (Join-Path $savesDir $name) } else { T 'sOwnSub' }) 11.5 0.65))
        Add-Cell $g 0 $names
        if ($config.save -eq $name) { Add-Cell $g 1 (New-Text (T 'sUsed') 12 1 '#ff8ac0' -Bold) }
        $row.Child = $g
        [void]$ui.SList.Children.Add($row)
    }
}
function Show-SaveDetail {
    if ($script:tab -ne 'saves') { return }
    $panel = $ui.SDetail; $panel.Children.Clear(); $script:saveParts = @{}
    $add = { param($element, $below = 6) $element.Margin = New-Edge 0 0 0 $below; [void]$panel.Children.Add($element) }
    $button = { param($text, $what, $arg = '') $b = New-Object Windows.Controls.Button; $b.Style = $window.FindResource('Quiet'); $b.Content = $text; $b.Tag = "$what|$arg"
        $b.Add_Click({ param($from, $e) $what, $arg = ([string]$from.Tag) -split '\|', 2; Invoke-Save $what $arg }); $b }
    $picked = "$($script:savePick)"
    & $add (New-Text $(if ($picked) { $picked } else { T 'sdOwn' }) 19 1 $null -Bold) 4
    $buttons = New-Object Windows.Controls.WrapPanel; $buttons.Margin = New-Edge 0 6 -6 4
    $use = & $button $(if ($config.save -eq $picked) { T 'sdInUse' } else { T 'sdUse' }) 'use'; $use.IsEnabled = $config.save -ne $picked
    [void]$buttons.Children.Add($use)
    if (-not $picked) {
        & $add (New-Text (T 'sdOwnSay') 12.5 0.85 $null -Wrap) 6
        [void]$panel.Children.Add($buttons)
    } else {
        $dir = Join-Path $savesDir $picked
        & $add (New-Text (Get-SaveSub $dir) 12.5 0.85) 3
        & $add (New-Text (T 'sdAt' @($dir)) 11.5 0.65 $null -Wrap) 6
        $free = Test-SaveFree $picked
        foreach ($pair in @((T 'sdCopy'), 'copy'), @((T 'sdDelete'), 'delete'), @((T 'sdOpen'), 'open')) { $b = & $button $pair[0] $pair[1]; if ($pair[1] -eq 'delete') { $b.IsEnabled = $free }; [void]$buttons.Children.Add($b) }
        [void]$panel.Children.Add($buttons)
        # Its name, to change.
        $line = New-Object Windows.Controls.DockPanel; $line.Margin = New-Edge 0 6 0 0
        $rename = & $button (T 'sdRename') 'rename'; $rename.Margin = New-Edge 8 0 0 0; $rename.IsEnabled = $free
        [Windows.Controls.DockPanel]::SetDock($rename, 'Right'); [void]$line.Children.Add($rename)
        $box = New-Object Windows.Controls.TextBox
        $box.Text = $picked; $box.FontSize = 12.5; $box.Padding = New-Edge 8 6 8 6; $box.MaxLength = 60; $box.IsEnabled = $free
        $box.Background = Get-Brush '#1a1030'; $box.Foreground = Get-Brush '#f2eaff'; $box.BorderBrush = Get-Brush '#4a2f7a'
        $box.Add_KeyDown({ param($from, $e) if ($e.Key -eq 'Return') { Invoke-Save 'rename' } })
        [void]$line.Children.Add($box); $script:saveParts.name = $box
        & $add (New-Text (T 'sdName') 11 0.7) 3
        [void]$panel.Children.Add($line)
        if (-not $free) { $note = New-Text (T 'sdRuns') 11.5 1 '#ffd166' -Wrap; $note.Margin = New-Edge 0 8 0 0; [void]$panel.Children.Add($note) }
    }
    # A save a runtime already has, to take over as a copy.
    $head = New-Object Windows.Controls.TextBlock; $head.Style = $window.FindResource('Head'); $head.Text = T 'hTake'; $head.Margin = New-Edge 0 18 0 6; [void]$panel.Children.Add($head)
    $others = @(Get-OtherSaves)
    & $add (New-Text $(if ($others.Count) { T 'takeSay' } else { T 'takeNone' }) 11.5 0.7 $null -Wrap) 8
    foreach ($o in $others) {
        $line = New-Object Windows.Controls.DockPanel; $line.Margin = New-Edge 0 0 0 6
        $b = & $button (T 'takeDo' @($o.name)) 'take' $o.name; $b.Margin = New-Edge 0 0 12 0; $b.VerticalAlignment = 'Center'
        [Windows.Controls.DockPanel]::SetDock($b, 'Left'); [void]$line.Children.Add($b)
        [void]$line.Children.Add((New-Text (Get-SaveSub $o.dir) 11.5 0.65))
        [void]$panel.Children.Add($line)
    }
}
function Set-SaveTexts {
    $ui.HSaves.Text = T 'hSaves'; $ui.SavesSay.Text = T 'savesSay'; $ui.SNew.Content = T 'sNew'; $ui.SFolder.Content = T 'sFolder'
    Show-SaveList; Show-SaveDetail
}
$ui.SNew.Add_Click({ Invoke-Save 'new' })
$ui.SFolder.Add_Click({ Invoke-Save 'folder' })
