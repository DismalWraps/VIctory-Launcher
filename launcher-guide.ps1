# The launcher's first tab for someone new: the steps from an empty launcher to the running game,
# in order, each with whether it is done and a button that leads to where it is done. Read into
# launcher.ps1 (it uses that file's window and texts and the other tabs' functions; it is not
# run by itself).
#
# The launcher opens on it by itself as long as the game or a fork is missing; after that it
# opens on the Play tab, and this one stays to come back to.

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            tabGuide = 'ERSTE SCHRITTE'; hGuide = 'ERSTE SCHRITTE'
            guideIntro = 'In dieser Reihenfolge kommst du vom leeren Launcher zum laufenden Spiel. Jeder Schritt zeigt, ob er erledigt ist; der Knopf daneben führt dorthin, wo er gemacht wird.'
            guideNote = 'Diese Seite erscheint von selbst, solange das Spiel oder ein Fork fehlt. Über den Tab kommst du jederzeit hierher zurück.'
            gGame = 'Dein Spiel wählen'; gGameSay = 'Die ausführbare Datei (.exe) deines eigenen Exemplars. Der Launcher lädt keine Spieldateien herunter.'; gGameDo = 'Datei wählen…'
            gTools = 'Werkzeuge zum Bauen'; gToolsOk = 'Git, Rust und die C++-Buildtools sind vorhanden.'
            gToolsNeed = 'Es fehlt: {0}. Das braucht es, um einen Fork aus dem Quelltext zu bauen. Der Launcher installiert nichts selbst: er zeigt die winget-Befehle dafür und legt sie in die Zwischenablage.'
            gToolsLater = 'Es fehlt: {0}. Nur nötig, wenn du einen weiteren Fork aus dem Quelltext bauen willst.'; gToolsDo = 'Befehle zeigen'
            gFork = 'Einen Fork wählen'; gForkSay = 'Einen Fork aus der Liste herunterladen und bauen (einige Minuten) oder den Ordner eines vorhandenen angeben. Danach dort „Verwenden“ drücken.'; gForkDo = 'Zum Tab FORKS'
            gPc = 'Den PC prüfen'; gPcSay = 'Zeigt, was dein Rechner hat, und empfiehlt Profil und Raytracing. Mit einem Klick übernommen.'; gPcDo = 'PC-Check öffnen'
            gPrep = 'Vorbereiten'; gPrepSay = 'Shader übersetzen und Pipelines vorwärmen: einmal je Fork, einige Minuten. Ohne das ruckelt die erste Sitzung stark.'
            gPrepNone = 'Dieser Fork hat keine eigenen Befehle zum Vorbereiten: hier ist nichts zu tun.'; gPrepDone = 'Shader und Pipelines sind bereit.'; gPrepDo = 'Alles vorbereiten'
            gStart = 'Spielen'; gStartSay = 'Startet das Spiel mit dem gewählten Fork und den Einstellungen im Tab SPIELEN. Bildrate und Spielzeit werden dabei mitgeschrieben.'; gStartDo = '▶  Spiel starten'
        }
        en = @{
            tabGuide = 'FIRST STEPS'; hGuide = 'FIRST STEPS'
            guideIntro = 'In this order you get from an empty launcher to the running game. Each step shows whether it is done; the button beside it leads to where it is done.'
            guideNote = 'This page comes up by itself as long as the game or a fork is missing. The tab brings you back here at any time.'
            gGame = 'Choose your game'; gGameSay = 'The executable (.exe) of your own copy. The launcher downloads no game files.'; gGameDo = 'Choose the file…'
            gTools = 'Tools to build with'; gToolsOk = 'Git, Rust and the C++ build tools are there.'
            gToolsNeed = 'Missing: {0}. It takes these to build a fork from its source. The launcher installs nothing itself: it shows the winget commands for them and puts them on the clipboard.'
            gToolsLater = 'Missing: {0}. Only needed if you want to build another fork from its source.'; gToolsDo = 'Show the commands'
            gFork = 'Choose a fork'; gForkSay = 'Download and build a fork from the list (a few minutes), or give the folder of one you have. Then press "Use" there.'; gForkDo = 'To the FORKS tab'
            gPc = 'Check the PC'; gPcSay = 'Shows what your computer has and recommends a profile and ray tracing. Applied with one click.'; gPcDo = 'Open the PC check'
            gPrep = 'Prepare'; gPrepSay = 'Translate the shaders and warm up the pipelines: once per fork, a few minutes. Without it the first session stutters badly.'
            gPrepNone = 'This fork has no commands of its own to prepare with: nothing to do here.'; gPrepDone = 'Shaders and pipelines are ready.'; gPrepDo = 'Prepare everything'
            gStart = 'Play'; gStartSay = 'Starts the game with the fork chosen and the settings on the PLAY tab. Frame rate and time played are written down as it runs.'; gStartDo = '▶  Start game'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}
$script:guideButtons = @{}

# Whether there is nothing left to do before the game can be started (the tab the launcher opens on).
function Test-Ready { [bool](Get-Game) -and (Get-GameFolderCheck $ui.Exe.Text).ok -and [bool]$script:victory }

function Show-Guide {
    if ($script:tab -ne 'guide') { return }
    # (The Palmline Launcher builds nothing and has no forks to choose: no tools, no step "Fork".)
    if (-not $script:tools -and -not $script:edition) { Find-Tools }
    $panel = $ui.GuideSteps; $panel.Children.Clear(); $script:guideButtons = @{}
    # (A settings file that could not be read and was moved aside: said here too, where the launcher then opens.)
    if ($script:brokenAt) { $note = New-Text (Get-BrokenText) 12 1 '#ffd166' -Wrap; $note.Margin = New-Edge 0 0 0 14; [void]$panel.Children.Add($note) }
    # (Windows older than 11 24H2: the game does not start there, whatever the steps say. launcher-pc.ps1, Confirm-WindowsBuild.)
    if ((Get-Command Get-WindowsOldLine -ErrorAction SilentlyContinue) -and (Test-WindowsTooOld)) { $note = New-Text "✗ $(Get-WindowsOldLine)" 12.5 1 '#ff6a8a' -Wrap; $note.Margin = New-Edge 0 0 0 14; [void]$panel.Children.Add($note) }
    # (A folder that is not the game's is no game chosen: said in the step, launcher.ps1's Get-GameFolderCheck.)
    $gameCheck = if (Get-Game) { Get-GameFolderCheck $ui.Exe.Text } else { $null }
    $game = [bool]$gameCheck -and $gameCheck.ok; $fork = [bool]$script:victory
    $need = if ($script:edition) { @() } else { @(Get-Missing) }
    $can = $fork -and ($script:can.shaders -or $script:can.warm)
    # (A warm-up with nothing to build yet, launcher.ps1's Test-PipelineBook, is not a step that is still open.)
    $prepared = $fork -and (-not $script:can.shaders -or "$($script:fork.translated)" -eq $script:version) -and (-not $script:can.warm -or "$($script:fork.warmed)" -eq $script:version -or (Test-PipelineBook) -eq $false)
    $steps = @(
        @{ key = 'Game'; done = $game; say = $(if ($game) { $ui.Exe.Text.Trim() } elseif ($gameCheck) { "⚠ $(Get-GameFolderText $gameCheck) $(T 'gameBadWant')" } else { T 'gGameSay' }); show = $true }
        # (With a fork already there, tools are for a later one: not a step that is in the way.)
        @{ key = 'Tools'; done = -not $need.Count; later = $fork; say = $(if (-not $need.Count) { T 'gToolsOk' } elseif ($fork) { T 'gToolsLater' @($need -join ', ') } else { T 'gToolsNeed' @($need -join ', ') }); show = [bool]$need.Count }
        @{ key = 'Fork'; done = $fork; say = $(if ($fork) { "$(if ($script:fork.name) { $script:fork.name } else { Split-Path $script:root -Leaf })  ·  $($script:root)" } else { T 'gForkSay' }); show = $true }
        # (Where the PC check found Resizable BAR off, or could not find out: said here in short. launcher-pc.ps1.)
        @{ key = 'Pc'; done = [bool]$config.pcSeen; say = (@((T 'gPcSay'), (Get-BarBrief)) | Where-Object { $_ }) -join ' '; show = $true }
        @{ key = 'Prep'; done = $prepared; say = $(if ($fork -and -not $can) { T 'gPrepNone' } elseif ($prepared) { T 'gPrepDone' } else { T 'gPrepSay' }); show = $game -and $can -and -not $prepared }
        @{ key = 'Start'; done = $false; say = T 'gStartSay'; show = $game -and $fork }
    )
    if ($script:edition) { $steps = @($steps | Where-Object { $_.key -notin 'Tools', 'Fork' }) }
    # The step to do next: the first one not done (tools that can wait are passed over).
    $next = ''
    foreach ($s in $steps) { if (-not $s.done -and -not $s.later) { $next = $s.key; break } }
    $number = 0
    foreach ($s in $steps) {
        $number++
        $g = New-Object Windows.Controls.Grid; $g.Margin = New-Edge 0 0 0 8
        foreach ($w in 46, 0, -1) {
            $c = New-Object Windows.Controls.ColumnDefinition
            $c.Width = if ($w -gt 0) { New-Object Windows.GridLength $w } elseif ($w -eq 0) { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) } else { [Windows.GridLength]::Auto }
            $g.ColumnDefinitions.Add($c)
        }
        $here = $s.key -eq $next
        $mark = New-Object Windows.Controls.Border
        $mark.Width = 30; $mark.Height = 30; $mark.CornerRadius = 15; $mark.VerticalAlignment = 'Top'; $mark.HorizontalAlignment = 'Left'; $mark.BorderThickness = 1
        $mark.Background = Get-Brush $(if ($s.done -and $s.key -ne 'Start') { '#1f6b47' } elseif ($here) { '#fd8ab4' } else { '#281a35' })
        $mark.BorderBrush = Get-Brush $(if ($s.done -and $s.key -ne 'Start') { '#7ef0b0' } elseif ($here) { '#ffb27a' } else { '#3d2c48' })
        $sign = New-Text $(if ($s.done -and $s.key -ne 'Start') { '✓' } else { "$number" }) 13.5 1 '#ffffff' -Bold; $sign.HorizontalAlignment = 'Center'
        $mark.Child = $sign
        $text = New-Object Windows.Controls.StackPanel; $text.Margin = New-Edge 0 0 16 0; $text.VerticalAlignment = 'Center'
        [void]$text.Children.Add((New-Text (T "g$($s.key)") 15 $(if ($s.done -or $here -or $s.key -eq 'Start') { 1 } else { 0.75 }) $null -Bold))
        [void]$text.Children.Add((New-Text $s.say 12 0.75 $null -Wrap))
        Add-Cell $g 0 $mark; Add-Cell $g 1 $text
        if ($s.show) {
            $b = New-Object Windows.Controls.Button
            $b.Style = $window.FindResource($(if ($s.key -eq 'Start') { 'Go' } else { 'Quiet' })); $b.Content = T "g$($s.key)Do"; $b.Tag = $s.key; $b.VerticalAlignment = 'Center'; $b.Margin = New-Edge 0 0 0 0
            if ($s.key -eq 'Start') { $b.FontSize = 14 } else { $b.FontSize = 12.5; $b.MinWidth = 170 }
            $b.Add_Click({ param($from, $e) Invoke-Guide ([string]$from.Tag) })
            Add-Cell $g 2 $b
            $script:guideButtons[$s.key] = $b
        }
        [void]$panel.Children.Add($g)
    }
    Show-GuideButtons
}
# (While a step or the game runs, nothing that would begin another.)
function Show-GuideButtons {
    $busy = $ui.Stop.IsEnabled
    $runs = (Test-Running)
    foreach ($key in 'Tools', 'Prep') { $b = $script:guideButtons[$key]; if ($b -and $b.ToolTip -eq $null) { $b.IsEnabled = -not $busy } }
    $b = $script:guideButtons.Start; if ($b) { $b.IsEnabled = -not $busy -and -not $runs }
}
function Invoke-Guide($key) {
    $click = New-Object Windows.RoutedEventArgs -ArgumentList ([Windows.Controls.Primitives.ButtonBase]::ClickEvent)
    switch ($key) {
        'Game' { $ui.Browse.RaiseEvent($click); Show-Guide }
        # (What winget says goes to the lines, which the Forks tab shows.)
        'Tools' { Set-Tab 'forks'; Install-Tools }
        'Fork' { Set-Tab 'forks' }
        'Pc' { Set-Tab 'pc' }
        'Prep' { Set-Tab 'play'; Set-PlayTab 'prep'; $ui.All.RaiseEvent($click) }
        'Start' { Set-Tab 'play'; Set-PlayTab 'main'; Start-Play }
    }
}
function Set-GuideTexts {
    $ui.TabGuidePick.Content = T 'tabGuide'
    foreach ($n in 'HGuide', 'GuideIntro', 'GuideNote') { $ui[$n].Text = T ($n.Substring(0, 1).ToLowerInvariant() + $n.Substring(1)) }
    Show-Guide
}
$ui.TabGuidePick.Add_Click({ Set-Tab 'guide' })
