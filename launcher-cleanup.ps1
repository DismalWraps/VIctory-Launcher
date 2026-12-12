# Cleaning up the game's folder: what lies in it and is not the game's (by the checksum list that
# comes with the launcher, checksums\*.txt) is moved into a folder of the player's choice, with its
# folders kept, or deleted where they tick that. Read into launcher.ps1 after the other parts (it
# uses that file's window, texts, lists and questions; it is not run by itself).
#
# What is the game's is only what the list names, by its path: a file of the game that differs
# (changed by a mod, say) stays where it is. Without a list that fits this copy closely (nearly
# all of its files there) nothing is touched: a list of another version would call half the game
# extra. What is never touched: the launcher's own folder, the runtime's folder and the folder the
# files go to, where they lie inside the game's; and folders that are links to somewhere else.
# Nothing happens while a runtime runs or a step works. Before anything moves, a question lists
# what it is; a deletion is asked about twice.

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            cleanButton = 'Spielordner aufräumen …'
            cleanTip = 'Verschiebt, was im Spielordner liegt und nicht zum Spiel gehört (nach der Prüfsummenliste, die der Launcher mitbringt), in einen Ordner deiner Wahl – oder löscht es.'
            cleanBusy = 'Aufräumen geht erst, wenn keine Laufzeit mehr läuft und kein Schritt arbeitet.'
            cleanLooking = 'Sehe den Spielordner durch …'
            cleanNoList = 'Für dieses Exemplar bringt der Launcher keine Prüfsummenliste mit, die genau genug passt ({0} von {1} Dateien der nächsten Liste sind da; nötig sind 95 %). Ohne sie lässt sich nicht sagen, was nicht dazugehört – es wird nichts angefasst.'
            cleanNothing = 'Im Spielordner liegt nichts, was nicht zu {0} gehört.'
            cleanTitle = 'Spielordner aufräumen'
            cleanAsk = '{0} Dateien ({1}) im Spielordner stehen nicht in der Liste von {2}:{3}{4}'
            cleanMoreFiles = '… und {0} weitere'
            cleanKept = 'Bleibt liegen: {0}'
            cleanTo = 'Verschieben nach'
            cleanToTip = 'Darin legt der Launcher einen Ordner mit Datum und Uhrzeit an; die Unterordner bleiben, wie sie im Spielordner waren. So lässt sich alles wieder zurücklegen.'
            cleanPick = 'Ordner, in den die Dateien aus dem Spielordner kommen'
            cleanDelete = 'Stattdessen endgültig löschen'
            cleanDeleteTag = 'Nicht wiederherstellbar, kein Papierkorb.'
            cleanMove = 'Verschieben'
            cleanDel = 'Löschen …'
            cleanBadTarget = 'Der Zielordner darf nicht im Spielordner liegen und muss angegeben sein.'
            cleanSureTitle = 'Wirklich endgültig löschen?'
            cleanSure = '{0} Dateien ({1}) werden aus {2} gelöscht, ohne Papierkorb. Das lässt sich nicht rückgängig machen.'
            cleanSureYes = 'Endgültig löschen'
            cleanWorking = 'Räume auf … {0} von {1}'
            cleanMoved = '{0} Dateien nach {1} verschoben.'
            cleanDeleted = '{0} Dateien gelöscht.'
            cleanFailed = '{0} Dateien ließen sich nicht {1}, die erste: {2}'
            cleanFailMove = 'verschieben'; cleanFailDelete = 'löschen'
            cleanFolders = 'Leer gewordene Ordner entfernt: {0}.'
        }
        en = @{
            cleanButton = 'Clean up game folder …'
            cleanTip = 'Moves what lies in the game''s folder and is not the game''s (by the checksum list that comes with the launcher) into a folder of your choice – or deletes it.'
            cleanBusy = 'Cleaning up works once no runtime runs and no step is working.'
            cleanLooking = 'Looking through the game''s folder …'
            cleanNoList = 'The launcher has no checksum list that fits this copy closely enough ({0} of the {1} files of the nearest list are there; 95 % are needed). Without one it cannot say what does not belong – nothing is touched.'
            cleanNothing = 'Nothing lies in the game''s folder that is not {0}''s.'
            cleanTitle = 'Clean up the game folder'
            cleanAsk = '{0} files ({1}) in the game''s folder are not on the list of {2}:{3}{4}'
            cleanMoreFiles = '… and {0} more'
            cleanKept = 'Left where they are: {0}'
            cleanTo = 'Move to'
            cleanToTip = 'The launcher makes a folder with the date and time in it; the subfolders stay as they were in the game''s folder. That way everything can be put back.'
            cleanPick = 'Folder the files from the game''s folder go to'
            cleanDelete = 'Delete them for good instead'
            cleanDeleteTag = 'Cannot be undone, no recycle bin.'
            cleanMove = 'Move'
            cleanDel = 'Delete …'
            cleanBadTarget = 'The folder to move to must be given and must not lie inside the game''s folder.'
            cleanSureTitle = 'Delete them for good?'
            cleanSure = '{0} files ({1}) are deleted from {2}, without the recycle bin. This cannot be undone.'
            cleanSureYes = 'Delete for good'
            cleanWorking = 'Cleaning up … {0} of {1}'
            cleanMoved = '{0} files moved to {1}.'
            cleanDeleted = '{0} files deleted.'
            cleanFailed = '{0} files could not be {1}, the first: {2}'
            cleanFailMove = 'moved'; cleanFailDelete = 'deleted'
            cleanFolders = 'Folders left empty removed: {0}.'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}
if (-not $config.ContainsKey('cleanupDir')) { $config.cleanupDir = '' }

# ---- What is extra ----
function Format-CleanSize($bytes) { if ([double]$bytes -ge 1GB) { '{0:0.##} GB' -f ([double]$bytes / 1GB) } elseif ([double]$bytes -ge 1MB) { '{0:0.#} MB' -f ([double]$bytes / 1MB) } else { '{0:0.#} KB' -f ([double]$bytes / 1KB) } }
# Whether $path is $dir or lies under it.
function Test-CleanUnder($path, $dir) {
    if (-not $dir) { return $false }
    $d = "$dir".TrimEnd('\')
    $path.Equals($d, [StringComparison]::OrdinalIgnoreCase) -or $path.StartsWith($d + '\', [StringComparison]::OrdinalIgnoreCase)
}
# Every file under $game with its path from there ('/' between folders, as in the lists) and its
# size; folders that are links to somewhere else are not gone into (and are named in $links).
function Get-CleanFiles($game, $links) {
    $names = New-Object Collections.Generic.List[string]; $sizes = New-Object Collections.Generic.List[long]
    $root = "$game".TrimEnd('\'); $dirs = New-Object Collections.Stack; $dirs.Push((New-Object IO.DirectoryInfo $root))
    while ($dirs.Count) {
        $d = $dirs.Pop()
        try { $entries = $d.GetFileSystemInfos() } catch { continue }
        foreach ($e in $entries) {
            if ($e -is [IO.DirectoryInfo]) {
                if ($e.Attributes -band [IO.FileAttributes]::ReparsePoint) { [void]$links.Add($e.FullName) } else { $dirs.Push($e) }
            } else { $names.Add($e.FullName.Substring($root.Length + 1).Replace('\', '/')); $sizes.Add($e.Length) }
        }
    }
    @{ Names = $names.ToArray(); Sizes = $sizes.ToArray() }
}
# What the clean-up would do: the list it goes by, the files not on it (and their bytes), what
# stays though not on it, and why there is nothing to do where there is not.
function Get-CleanPlan($game) {
    $links = New-Object Collections.ArrayList
    $all = Get-CleanFiles $game $links
    $list = Find-List $all
    $plan = @{ game = "$game".TrimEnd('\'); list = $list; extra = @(); bytes = 0.0; kept = @($links); present = 0; listed = 0 }
    if (-not $list) {
        # (For the line: how close the nearest list comes.)
        $folder = Join-Path $PSScriptRoot 'checksums'; $there = @{}; foreach ($n in $all.Names) { $there[$n] = $true }
        foreach ($file in @(Get-ChildItem -LiteralPath $folder -Filter '*.txt' -ErrorAction SilentlyContinue)) {
            $l = try { Read-List $file.FullName } catch { continue }
            $n = @($l.files.Keys | Where-Object { $there[$_] }).Count
            if ($n -ge $plan.present) { $plan.present = $n; $plan.listed = $l.files.Count }
        }
        return $plan
    }
    $plan.listed = $list.files.Count
    $keep = @($PSScriptRoot, "$($script:root)", "$($config.cleanupDir)") | Where-Object { $_ -and (Test-CleanUnder "$_".TrimEnd('\') $plan.game) }
    $extra = New-Object Collections.ArrayList
    for ($i = 0; $i -lt $all.Names.Count; $i++) {
        $name = $all.Names[$i]
        if ($list.files.ContainsKey($name)) { $plan.present++; continue }
        $full = Join-Path $plan.game ($name.Replace('/', '\'))
        $mine = @($keep | Where-Object { Test-CleanUnder $full "$_".TrimEnd('\') })
        if ($mine.Count) { if ($plan.kept -notcontains $mine[0]) { $plan.kept += $mine[0] }; continue }
        [void]$extra.Add(@{ name = $name; size = $all.Sizes[$i] }); $plan.bytes += $all.Sizes[$i]
    }
    # (A list of another version, or of a copy half gone: nothing is called extra by it.)
    if ($plan.present -lt [math]::Ceiling($plan.listed * 0.95)) { $plan.list = $null; return $plan }
    $plan.extra = @($extra | Sort-Object { $_.name })
    $plan
}

# ---- The question ----
# What is extra, where it goes, and whether it is deleted instead: @{ target; delete }, or $null
# when cancelled. ($shot: the card as a picture into that file.)
function Show-CleanAsk($plan, $shot = '') {
    [xml]$form = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Clean up" SizeToContent="WidthAndHeight" ResizeMode="NoResize" WindowStartupLocation="CenterOwner" ShowInTaskbar="False"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" FontFamily="Segoe UI Variable Text, Segoe UI" Foreground="#f5eef7" UseLayoutRounding="True">
  <Border x:Name="Card" Margin="30" CornerRadius="16" Background="#fb1b1224" BorderBrush="#99e2cce8" BorderThickness="1" Padding="26,22,26,20" Width="640">
    <Border.Effect><DropShadowEffect Color="#fd8ab4" BlurRadius="36" ShadowDepth="0" Opacity="0.4"/></Border.Effect>
    <StackPanel>
      <TextBlock x:Name="Head" FontSize="18" FontWeight="Bold" TextWrapping="Wrap" Margin="0,0,0,8"/>
      <TextBlock x:Name="Body" FontSize="12.5" TextWrapping="Wrap" LineHeight="18" Opacity="0.92"/>
      <TextBlock x:Name="ToSay" FontSize="12.5" FontWeight="SemiBold" Margin="0,16,0,6"/>
      <DockPanel x:Name="ToRow">
        <Button x:Name="ToPick" DockPanel.Dock="Right" Content="…" Margin="8,0,0,0" MinWidth="40"/>
        <TextBox x:Name="To" Background="#1a1121" Foreground="#f5eef7" BorderBrush="#3d2c48" CaretBrush="#f5eef7" Padding="8,6" FontSize="12" VerticalContentAlignment="Center"/>
      </DockPanel>
      <CheckBox x:Name="Delete" Margin="0,14,0,0"/>
      <TextBlock x:Name="Bad" FontSize="12" Foreground="#ffb27a" TextWrapping="Wrap" Margin="0,8,0,0" Visibility="Collapsed"/>
      <StackPanel x:Name="Buttons" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,20,0,0"/>
    </StackPanel>
  </Border>
</Window>
'@
    $box = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $form))
    $box.Title = $script:appName
    $card = $box.FindName('Card'); $box.FindName('Head').Text = T 'cleanTitle'
    $shown = @($plan.extra | Select-Object -First 12 | ForEach-Object { "  $($_.name.Replace('/', '\'))  ($(Format-CleanSize $_.size))" })
    if ($plan.extra.Count -gt 12) { $shown += '  ' + (T 'cleanMoreFiles' @($plan.extra.Count - 12)) }
    $text = T 'cleanAsk' @($plan.extra.Count, (Format-CleanSize $plan.bytes), $plan.list.title, "`n", ($shown -join "`n"))
    if ($plan.kept.Count) { $text += "`n`n" + (T 'cleanKept' @(($plan.kept | Select-Object -First 4) -join ', ')) }
    $box.FindName('Body').Text = $text
    $to = $box.FindName('To'); $toSay = $box.FindName('ToSay'); $toSay.Text = T 'cleanTo'; $to.ToolTip = T 'cleanToTip'
    $to.Text = $(if ($config.cleanupDir) { "$($config.cleanupDir)" } else { Join-Path (Split-Path $plan.game) ((Split-Path $plan.game -Leaf) + ' extras') })
    $pick = $box.FindName('ToPick'); $pick.Style = $window.FindResource('Quiet')
    $del = $box.FindName('Delete'); $del.Style = $window.FindResource('Switch'); $del.Content = T 'cleanDelete'; $del.Tag = T 'cleanDeleteTag'
    $bad = $box.FindName('Bad'); $bad.Text = T 'cleanBadTarget'
    $refuse = New-Object Windows.Controls.Button
    $refuse.Style = $window.FindResource('Quiet'); $refuse.Content = T 'askNo'; $refuse.IsCancel = $true; $refuse.FontSize = 13; $refuse.MinWidth = 110; $refuse.Margin = New-Object Windows.Thickness 0, 0, 10, 0; $refuse.VerticalAlignment = 'Center'
    $accept = New-Object Windows.Controls.Button
    $accept.Style = $window.FindResource('Go'); $accept.Content = T 'cleanMove'; $accept.FontSize = 13.5; $accept.VerticalAlignment = 'Center'
    [void]$box.FindName('Buttons').Children.Add($refuse); [void]$box.FindName('Buttons').Children.Add($accept)
    $script:cleanAsk = @{ box = $box; to = $to; del = $del; bad = $bad; accept = $accept; game = $plan.game; answer = $null }
    $del.Add_Click({
        $a = $script:cleanAsk; $on = [bool]$a.del.IsChecked
        $a.accept.Content = T $(if ($on) { 'cleanDel' } else { 'cleanMove' }); $a.to.IsEnabled = -not $on; $a.bad.Visibility = 'Collapsed'
    })
    $pick.Add_Click({
        $a = $script:cleanAsk
        $d = New-Object System.Windows.Forms.FolderBrowserDialog
        $d.Description = T 'cleanPick'; $d.ShowNewFolderButton = $true
        $near = "$($a.to.Text)".Trim(); while ($near -and -not (Test-Path -LiteralPath $near)) { $near = Split-Path $near }
        if ($near) { $d.SelectedPath = $near }
        if ($d.ShowDialog() -eq 'OK') { $a.to.Text = $d.SelectedPath }
    })
    $accept.Add_Click({
        $a = $script:cleanAsk; $t = "$($a.to.Text)".Trim().TrimEnd('\')
        if (-not $a.del.IsChecked) {
            $ok = $t -and [IO.Path]::IsPathRooted($t) -and -not (Test-CleanUnder $t $a.game)
            if (-not $ok) { $a.bad.Visibility = 'Visible'; return }
        }
        $a.answer = @{ target = $t; delete = [bool]$a.del.IsChecked }
        $a.box.DialogResult = $true
    })
    $card.Add_MouseLeftButtonDown({ param($from, $e) try { [Windows.Window]::GetWindow($from).DragMove() } catch { } })
    if ($shot) {
        $card.Measure((New-Object Windows.Size 2000, 2000)); $card.Arrange((New-Object Windows.Rect $card.DesiredSize)); $card.UpdateLayout()
        $bmp = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]$card.DesiredSize.Width), ([int]$card.DesiredSize.Height), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
        $bmp.Render($card)
        $enc = New-Object Windows.Media.Imaging.PngBitmapEncoder; $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
        $f = [IO.File]::Create($shot); try { $enc.Save($f) } finally { $f.Close() }
        return $null
    }
    if ($script:scale -lt 1) { $card.LayoutTransform = New-Object Windows.Media.ScaleTransform $script:scale, $script:scale }
    try { $box.Owner = $window } catch { $box.WindowStartupLocation = 'CenterScreen'; $box.Topmost = $true }
    $ui.Shade.Visibility = 'Visible'
    try { [void]$box.ShowDialog() } finally { $ui.Shade.Visibility = 'Collapsed' }
    $script:cleanAsk.answer
}

# ---- Moving or deleting (on a thread of its own: a move to another drive copies) ----
$script:cleanJob = $null
function Start-Clean($plan, $answer) {
    $dest = ''
    if (-not $answer.delete) {
        $dest = Join-Path $answer.target ('{0} {1}' -f (Split-Path $plan.game -Leaf), (Get-Date).ToString('yyyy-MM-dd HHmmss', $inv))
        $config.cleanupDir = $answer.target; Save-Config
    }
    # (The folders the list has files in stay, even where they are left empty.)
    $listed = @{}
    foreach ($n in $plan.list.files.Keys) { $p = $n; while ($p.Contains('/')) { $p = $p.Substring(0, $p.LastIndexOf('/')); $listed[$p.ToLowerInvariant()] = $true } }
    $job = [hashtable]::Synchronized(@{ done = 0; failed = 0; first = ''; folders = 0; finished = $false; total = $plan.extra.Count })
    $ps = [powershell]::Create()
    [void]$ps.AddScript({
        param($game, $names, $dest, $listed, $job)
        foreach ($n in $names) {
            $from = Join-Path $game ($n.Replace('/', '\'))
            try {
                if (-not $dest) { [IO.File]::SetAttributes($from, [IO.FileAttributes]::Normal); [IO.File]::Delete($from) }
                else {
                    $to = Join-Path $dest ($n.Replace('/', '\'))
                    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($to))
                    [IO.File]::Move($from, $to)
                }
                $job.done++
            } catch { $job.failed++; if (-not $job.first) { $job.first = "$($n.Replace('/', '\')): $($_.Exception.InnerException.Message)" } }
        }
        # (Folders the files leave empty and the list has nothing in: gone too, the deepest first.)
        $dirs = @(foreach ($n in $names) { $p = $n; while ($p.Contains('/')) { $p = $p.Substring(0, $p.LastIndexOf('/')); $p } }) | Sort-Object -Unique | Sort-Object { $_.Length } -Descending
        foreach ($d in $dirs) {
            if ($listed[$d.ToLowerInvariant()]) { continue }
            $full = Join-Path $game ($d.Replace('/', '\'))
            try { if ((Test-Path -LiteralPath $full) -and -not [IO.Directory]::EnumerateFileSystemEntries($full).GetEnumerator().MoveNext()) { [IO.Directory]::Delete($full); $job.folders++ } } catch { }
        }
        $job.finished = $true
    }).AddArgument($plan.game).AddArgument([string[]]@($plan.extra | ForEach-Object { $_.name })).AddArgument($dest).AddArgument($listed).AddArgument($job)
    $script:cleanJob = @{ ps = $ps; handle = $ps.BeginInvoke(); job = $job; dest = $dest }
    $script:cleanButton.IsEnabled = $false
    $script:cleanTimer.Start()
}
function Step-Clean {
    $c = $script:cleanJob
    if (-not $c) { $script:cleanTimer.Stop(); return }
    $j = $c.job
    $script:cleanButton.Content = T 'cleanWorking' @(($j.done + $j.failed), $j.total)
    if (-not $j.finished -and -not $c.handle.IsCompleted) { return }
    $script:cleanTimer.Stop()
    try { $c.ps.EndInvoke($c.handle) | Out-Null } catch { }
    $c.ps.Dispose(); $script:cleanJob = $null
    if ($c.dest) { Say (T 'cleanMoved' @($j.done, $c.dest)) } else { Say (T 'cleanDeleted' @($j.done)) }
    if ($j.failed) { Say (T 'cleanFailed' @($j.failed, (T $(if ($c.dest) { 'cleanFailMove' } else { 'cleanFailDelete' })), $j.first)) }
    if ($j.folders) { Say (T 'cleanFolders' @($j.folders)) }
    $script:cleanButton.Content = T 'cleanButton'; $script:cleanButton.IsEnabled = $true
}
$script:cleanTimer = New-Object Windows.Threading.DispatcherTimer
$script:cleanTimer.Interval = [TimeSpan]::FromMilliseconds(300)
$script:cleanTimer.Add_Tick({ Step-Clean })

# The button's click: look, ask, and do what was answered.
function Invoke-Clean {
    if ($script:cleanJob) { return }
    Read-Form
    if (-not (Test-Game)) { return }
    if ((Test-Running) -or $ui.Stop.IsEnabled) { Say (T 'cleanBusy'); return }
    Say (T 'cleanLooking')
    $plan = Get-CleanPlan (Get-Game)
    if (-not $plan.list) { Say (T 'cleanNoList' @($plan.present, $plan.listed)); return }
    if (-not $plan.extra.Count) { Say (T 'cleanNothing' @($plan.list.title)); return }
    $answer = Show-CleanAsk $plan
    if (-not $answer) { return }
    if ($answer.delete -and -not (Show-Ask (T 'cleanSureTitle') (T 'cleanSure' @($plan.extra.Count, (Format-CleanSize $plan.bytes), $plan.game)) (T 'cleanSureYes') (T 'askNo'))) { return }
    # (Looked at again just before: a runtime may have been started meanwhile.)
    if (Test-Running) { Say (T 'cleanBusy'); return }
    Start-Clean $plan $answer
}

# ---- The window: a button after "Verify game files" ----
$script:cleanButton = New-Object Windows.Controls.Button
$script:cleanButton.Style = $window.FindResource('Quiet')
$script:cleanButton.Add_Click({ Invoke-Clean })
$at = $ui.Verify.Parent.Children.IndexOf($ui.Verify)
$ui.Verify.Parent.Children.Insert($at + 1, $script:cleanButton)
function Set-CleanTexts { if (-not $script:cleanJob) { $script:cleanButton.Content = T 'cleanButton' }; $script:cleanButton.ToolTip = T 'cleanTip' }
# (clean=look: what the clean-up would do, in the lines; clean=ask with -Shot: its question as a
# picture in place of the window; clean=move:<folder> or clean=delete: done without the question.)
function Invoke-CleanPoke($value) {
    $plan = Get-CleanPlan (Get-Game)
    if ($value -eq 'look') {
        if (-not $plan.list) { Say (T 'cleanNoList' @($plan.present, $plan.listed)); return }
        Say "list $($plan.list.title): $($plan.present) of $($plan.listed) there; extra $($plan.extra.Count) ($(Format-CleanSize $plan.bytes)); kept: $($plan.kept -join ', ')"
        foreach ($e in $plan.extra) { Say "  extra $($e.name)" }
        return
    }
    if ($value -eq 'ask') { $null = Show-CleanAsk $plan $ShotOut; exit 0 }
    if (-not $plan.list -or -not $plan.extra.Count) { Say 'clean: nothing to do'; return }
    $answer = if ($value -eq 'delete') { @{ target = ''; delete = $true } } elseif ($value -like 'move:*') { @{ target = $value.Substring(5); delete = $false } } else { throw "-Poke: clean is look, ask, move:<folder> or delete" }
    Start-Clean $plan $answer
    while (-not $script:cleanJob.job.finished -and -not $script:cleanJob.handle.IsCompleted) { Start-Sleep -Milliseconds 100 }
    Step-Clean
}
