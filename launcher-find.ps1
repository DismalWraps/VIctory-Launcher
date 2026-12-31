# The window's search (Ctrl+K or Ctrl+F, or the button "Search" at the bottom left): a box over
# the window that finds a setting, a switch, a button or a heading by its words, says in which tab
# it is, and leads there. Read into launcher.ps1 after the other parts (it uses that file's
# window, texts and tabs; it is not run by itself).
#
# It finds what the window holds as it is now: what a tab has not filled yet (the PC tab before
# its first look, for instance) or hides for this runtime is not found. Nothing is written.

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            findOpen = 'Suchen …   Strg+K'
            findOpenTip = 'Eine Einstellung, einen Schalter oder einen Knopf finden und hingehen (Strg+K).'
            findHint = 'Wonach suchst du? Etwa DLSS, Shader, Mods, Spielstand …'
            findNone = 'Nichts gefunden. Was ein Reiter noch nicht gezeigt hat, findet die Suche erst, wenn er einmal offen war.'
            findKeys = '↑ ↓ wählen  ·  Enter: hingehen  ·  Esc: schließen'
            findTabs = 'Die Reiter'
        }
        en = @{
            findOpen = 'Search …   Ctrl+K'
            findOpenTip = 'Find a setting, a switch or a button and go there (Ctrl+K).'
            findHint = 'What are you looking for? DLSS, shaders, mods, saves …'
            findNone = 'Nothing found. What a tab has not shown yet is found once it has been open.'
            findKeys = '↑ ↓ choose  ·  Enter: go there  ·  Esc: close'
            findTabs = 'The tabs'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}

# ---- What there is to find ----
$script:findTabs = [ordered]@{ guide = 'Guide'; play = 'Play'; forks = 'Forks'; saves = 'Saves'; mods = 'Mods'; americasm = 'Americasm'; pc = 'Pc'; history = 'History' }
# The parts a tab has of its own, each an element the tab shows one of: what leads there.
function Get-FindParts {
    $parts = [ordered]@{}
    foreach ($p in $script:playTabs.Keys) {
        $e = $ui[$script:playTabs[$p]]; $pick = $ui["$($script:playTabs[$p])Pick"]
        if ($e -and $pick -and $pick.Visibility -eq 'Visible') { $parts[$e] = @{ play = $p; mods = ''; name = "$($pick.Content)"; pick = $pick } }
    }
    if ($ui.ModsListHost -and $ui.ModsListPick) { $parts[$ui.ModsListHost] = @{ play = ''; mods = 'list'; name = "$($ui.ModsListPick.Content)"; pick = $ui.ModsListPick } }
    if ($ui.ModsKeysHost -and $ui.ModsKeysPick -and $ui.ModsKeysPick.Visibility -eq 'Visible') { $parts[$ui.ModsKeysHost] = @{ play = ''; mods = 'keys'; name = "$($ui.ModsKeysPick.Content)"; pick = $ui.ModsKeysPick } }
    $parts
}
# A text that is worth finding: some letters, not a whole paragraph.
function Test-FindText($s) { $s = "$s".Trim(); $s.Length -ge 2 -and $s.Length -le 90 -and $s -match '\p{L}' }
# Everything there is to find, in the order of the window: the tabs and their parts, then the
# headings, settings, switches and buttons in them ($only: one tab's alone).
function Get-FindItems($only = '') {
    $parts = Get-FindParts
    $rowOf = @{}
    foreach ($r in $rows.Values) { $rowOf[$r.name] = $r }
    $items = New-Object Collections.ArrayList
    foreach ($tab in $script:findTabs.Keys) {
        if ($only -and $tab -ne $only) { continue }
        $pick = $ui["Tab$($script:findTabs[$tab])Pick"]; $root = $ui["Tab$($script:findTabs[$tab])"]
        if (-not $pick -or -not $root -or $pick.Visibility -ne 'Visible') { continue }
        $tabName = "$($pick.Content)"
        if (-not $only) {
            [void]$items.Add((New-FindItem 'tab' $tabName '' (T 'findTabs') $tab $null $pick))
            foreach ($e in $parts.Keys) {
                $p = $parts[$e]
                if (($p.play -and $tab -eq 'play') -or ($p.mods -and $tab -eq 'mods')) { [void]$items.Add((New-FindItem 'tab' $p.name '' $tabName $tab $p $p.pick)) }
            }
        }
        # (Down the tree the elements were put into; what is hidden for itself is left out, with all in it:
        # the tabs and their parts are hidden only because another one is shown.)
        $stack = New-Object Collections.Stack
        $stack.Push(@($root, $null))
        while ($stack.Count) {
            $node, $part = $stack.Pop()
            if ($parts.Contains($node)) { $part = $parts[$node] }
            elseif (-not [object]::ReferenceEquals($node, $root) -and $node -is [Windows.UIElement] -and $node.Visibility -ne 'Visible') { continue }
            $where = if ($part) { "$tabName › $($part.name)" } else { $tabName }
            $item = $null
            if ($node -is [Windows.Controls.TextBlock]) {
                $row = $rowOf[$node]
                if ($row) { $item = New-FindItem 'row' $node.Text $row.say.Text $where $tab $part $node; $item.row = $row }
                elseif ($node.FontWeight.ToOpenTypeWeight() -ge 600 -or "$($node.Name)" -cmatch '^H[A-Z]') { $item = New-FindItem 'head' $node.Text '' $where $tab $part $node }
            }
            elseif ($node -is [Windows.Controls.RadioButton]) {
                # (A chip of a setting: found by its word and by its setting's name.)
                $g = "$($node.GroupName)"
                if ($g -like 'choice-*' -and $node.Content -is [string]) { $r = $rows[$g.Substring(7)]; $item = New-FindItem 'chip' $node.Content $(if ($r) { $r.name.Text } else { '' }) $where $tab $part $node }
                elseif ($g -ne 'tab' -and $node.Content -is [string]) { $item = New-FindItem 'switch' $node.Content $(if ($node.Tag -is [string]) { $node.Tag } else { '' }) $where $tab $part $node }
            }
            elseif ($node -is [Windows.Controls.CheckBox]) {
                if ($node.Content -is [string]) { $item = New-FindItem 'switch' $node.Content $(if ($node.Tag -is [string]) { $node.Tag } else { '' }) $where $tab $part $node }
            }
            elseif ($node -is [Windows.Controls.Button]) {
                if ($node.Content -is [string]) { $item = New-FindItem 'button' $node.Content $(if ($node.ToolTip -is [string]) { $node.ToolTip } else { '' }) $where $tab $part $node }
            }
            # (A tab's heading that is its name says no more than the tab itself.)
            if ($item -and $item.kind -eq 'head' -and $item.title -eq $tabName) { $item = $null }
            if ($item -and (Test-FindText $item.title)) { [void]$items.Add($item) }
            # (Children pushed last first, so that they come off in the window's order.)
            $kids = @([Windows.LogicalTreeHelper]::GetChildren($node) | Where-Object { $_ -is [Windows.DependencyObject] })
            for ($i = $kids.Count - 1; $i -ge 0; $i--) { $stack.Push(@($kids[$i], $part)) }
        }
    }
    # (The same words at the same place once.)
    $seen = @{}
    @($items | Where-Object { $k = "$($_.kind)|$($_.title)|$($_.place)"; if ($seen[$k]) { $false } else { $seen[$k] = $true; $true } })
}
function New-FindItem($kind, $title, $more, $where, $tab, $part, $el) {
    $title = ("$title" -replace '\s+', ' ').Trim(); $more = ("$more" -replace '\s+', ' ').Trim()
    @{ kind = $kind; title = $title; more = $more; place = $where; tab = $tab; play = $(if ($part) { $part.play } else { '' }); mods = $(if ($part) { $part.mods } else { '' })
        el = $el; row = $null; low = $title.ToLowerInvariant(); hay = "$title $more $where".ToLowerInvariant() }
}
# What fits the words typed, the best first: a name that begins with them, one that has them,
# one that has each word; then what says them only in its description. At most ten.
function Find-Items($items, $query) {
    $q = ("$query" -replace '\s+', ' ').Trim().ToLowerInvariant()
    if (-not $q) { return @($items | Where-Object { $_.kind -eq 'tab' }) }
    $words = @($q -split ' ')
    $hits = foreach ($it in $items) {
        $all = $true
        foreach ($w in $words) { if (-not $it.hay.Contains($w)) { $all = $false; break } }
        if (-not $all) { continue }
        $inTitle = @($words | Where-Object { -not $it.low.Contains($_) }).Count -eq 0
        $score = if ($it.low.StartsWith($q)) { 0 } elseif ($it.low.Contains($q)) { 1 } elseif ($inTitle) { 2 } else { 4 }
        if ($it.kind -eq 'chip') { $score += 1 }
        [pscustomobject]@{ it = $it; score = $score; len = $it.low.Length }
    }
    @($hits | Sort-Object score, len | Select-Object -First 10 | ForEach-Object { $_.it })
}

# ---- The box ----
$script:findState = $null
function Show-FindList {
    $s = $script:findState
    $s.hits = @(Find-Items $s.items $s.box.Text)
    $s.list.Children.Clear()
    $s.hint.Visibility = $(if ($s.box.Text) { 'Collapsed' } else { 'Visible' })
    if (-not $s.hits.Count) {
        $none = New-Object Windows.Controls.TextBlock; $none.Text = T 'findNone'; $none.FontSize = 12; $none.Opacity = 0.7; $none.TextWrapping = 'Wrap'; $none.Margin = New-Object Windows.Thickness 12, 10, 12, 10
        [void]$s.list.Children.Add($none); $s.sel = -1; return
    }
    $s.sel = 0
    for ($i = 0; $i -lt $s.hits.Count; $i++) {
        $h = $s.hits[$i]
        $b = New-Object Windows.Controls.Border; $b.CornerRadius = New-Object Windows.CornerRadius 10; $b.Padding = New-Object Windows.Thickness 12, 7, 12, 8; $b.Margin = New-Object Windows.Thickness 0, 0, 0, 2; $b.Cursor = 'Hand'; $b.Tag = $i
        $sp = New-Object Windows.Controls.StackPanel
        $t = New-Object Windows.Controls.TextBlock; $t.Text = $h.title; $t.FontSize = 13.5; $t.FontWeight = [Windows.FontWeights]::SemiBold; $t.TextTrimming = 'CharacterEllipsis'
        $w = New-Object Windows.Controls.TextBlock; $w.FontSize = 11; $w.Opacity = 0.68; $w.TextTrimming = 'CharacterEllipsis'; $w.Margin = New-Object Windows.Thickness 0, 2, 0, 0
        $w.Text = $(if ($h.more -and $h.kind -ne 'tab') { "$($h.place)  ·  $($h.more)" } else { $h.place })
        [void]$sp.Children.Add($t); [void]$sp.Children.Add($w); $b.Child = $sp
        $b.Add_MouseLeftButtonUp({ param($from, $e) $script:findState.sel = [int]$from.Tag; Close-Find $true })
        $b.Add_MouseEnter({ param($from, $e) $script:findState.sel = [int]$from.Tag; Show-FindSel })
        [void]$s.list.Children.Add($b)
    }
    Show-FindSel
}
function Show-FindSel {
    $s = $script:findState
    for ($i = 0; $i -lt $s.list.Children.Count; $i++) {
        $b = $s.list.Children[$i]
        if ($b -is [Windows.Controls.Border]) { $b.Background = $(if ($i -eq $s.sel) { Get-Brush '#40fd8ab4' } else { [Windows.Media.Brushes]::Transparent }) }
    }
    if ($s.sel -ge 0 -and $s.sel -lt $s.list.Children.Count) { $s.list.Children[$s.sel].BringIntoView() }
}
function Close-Find($take) {
    $s = $script:findState
    if ($take -and $s.sel -ge 0 -and $s.sel -lt $s.hits.Count) { $s.chosen = $s.hits[$s.sel] }
    try { $s.dialog.DialogResult = [bool]$take } catch { $s.dialog.Close() }
}
# The box over the window; what is chosen in it, led to. ($shot: the box with $query typed in,
# as a picture into that file, in place of the box shown.)
function Show-Find($shot = '', $query = '') {
    [xml]$form = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Search" SizeToContent="WidthAndHeight" ResizeMode="NoResize" WindowStartupLocation="CenterOwner" ShowInTaskbar="False"
        WindowStyle="None" AllowsTransparency="True" Background="Transparent" FontFamily="Segoe UI Variable Text, Segoe UI" Foreground="#f5eef7" UseLayoutRounding="True">
  <Border x:Name="Card" Margin="30" CornerRadius="16" Background="#fb1b1224" BorderBrush="#99e2cce8" BorderThickness="1" Padding="18,16,18,12" Width="640">
    <Border.Effect><DropShadowEffect Color="#fd8ab4" BlurRadius="36" ShadowDepth="0" Opacity="0.4"/></Border.Effect>
    <StackPanel>
      <Border CornerRadius="10" Background="#1a1121" BorderBrush="#fd8ab4" BorderThickness="1" Padding="12,0">
        <DockPanel>
          <TextBlock DockPanel.Dock="Left" Text="&#xE721;" FontFamily="Segoe MDL2 Assets" FontSize="15" Opacity="0.75" VerticalAlignment="Center" Margin="0,0,10,0"/>
          <Grid>
            <TextBlock x:Name="Hint" FontSize="15" Opacity="0.45" VerticalAlignment="Center" IsHitTestVisible="False" Margin="2,0,0,0"/>
            <TextBox x:Name="Box" Background="Transparent" BorderThickness="0" Foreground="#f5eef7" CaretBrush="#f5eef7" FontSize="15" Padding="0,10" VerticalContentAlignment="Center"/>
          </Grid>
        </DockPanel>
      </Border>
      <ScrollViewer MaxHeight="430" VerticalScrollBarVisibility="Hidden" Margin="0,10,0,0">
        <StackPanel x:Name="List"/>
      </ScrollViewer>
      <TextBlock x:Name="Keys" FontSize="10.5" Opacity="0.5" HorizontalAlignment="Right" Margin="0,8,2,0"/>
    </StackPanel>
  </Border>
</Window>
'@
    $box = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $form))
    $box.Title = $script:appName
    $card = $box.FindName('Card')
    $script:findState = @{ dialog = $box; box = $box.FindName('Box'); list = $box.FindName('List'); hint = $box.FindName('Hint'); items = @(Get-FindItems); hits = @(); sel = -1; chosen = $null }
    $s = $script:findState
    $s.hint.Text = T 'findHint'; $box.FindName('Keys').Text = T 'findKeys'
    $s.box.Text = "$query"
    Show-FindList
    $s.box.Add_TextChanged({ Show-FindList })
    $box.Add_PreviewKeyDown({ param($from, $e)
        $s = $script:findState
        switch ("$($e.Key)") {
            'Down' { if ($s.hits.Count) { $s.sel = ($s.sel + 1) % $s.hits.Count; Show-FindSel }; $e.Handled = $true }
            'Up' { if ($s.hits.Count) { $s.sel = ($s.sel - 1 + $s.hits.Count) % $s.hits.Count; Show-FindSel }; $e.Handled = $true }
            'Return' { Close-Find $true; $e.Handled = $true }
            'Escape' { Close-Find $false; $e.Handled = $true }
        }
    })
    if ($shot) {
        $card.Measure((New-Object Windows.Size 2000, 2000)); $card.Arrange((New-Object Windows.Rect $card.DesiredSize)); $card.UpdateLayout()
        $bmp = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]$card.DesiredSize.Width), ([int]$card.DesiredSize.Height), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
        $bmp.Render($card)
        $enc = New-Object Windows.Media.Imaging.PngBitmapEncoder; $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
        $f = [IO.File]::Create($shot); try { $enc.Save($f) } finally { $f.Close() }
        return
    }
    if ($script:scale -lt 1) { $card.LayoutTransform = New-Object Windows.Media.ScaleTransform $script:scale, $script:scale }
    # (Over the launcher's window, in its upper third: the box grows downwards as it finds more.)
    try {
        $box.Owner = $window; $box.WindowStartupLocation = 'Manual'
        $box.Left = $window.Left + ($window.ActualWidth - (640 + 60) * [math]::Min(1, $script:scale)) / 2
        $box.Top = $window.Top + $window.ActualHeight * 0.14
    } catch { $box.WindowStartupLocation = 'CenterScreen'; $box.Topmost = $true }
    $box.Add_ContentRendered({ param($from, $e) [void]$script:findState.box.Focus(); $script:findState.box.CaretIndex = $script:findState.box.Text.Length })
    $ui.Shade.Visibility = 'Visible'
    try { [void]$box.ShowDialog() } finally { $ui.Shade.Visibility = 'Collapsed' }
    if ($s.chosen) { Invoke-FindGo $s.chosen }
}
# To what was found: its tab and part shown, it brought into view, lit up a few times and, where
# it takes the keyboard, given it. (A tab that fills itself anew when shown has new elements: the
# one with the same words is taken.)
function Invoke-FindGo($hit) {
    Set-Tab $hit.tab
    if ($hit.play) { Set-PlayTab $hit.play }
    if ($hit.mods -and (Get-Command Show-Mods -ErrorAction SilentlyContinue)) { $script:modsSub = $hit.mods; Show-Mods }
    $window.UpdateLayout()
    $el = $hit.el
    if ($hit.kind -ne 'tab' -and -not [Windows.PresentationSource]::FromVisual($el)) {
        $again = @(Get-FindItems $hit.tab | Where-Object { $_.kind -eq $hit.kind -and $_.title -eq $hit.title -and $_.place -eq $hit.place })
        if (-not $again.Count) { return }
        $hit = $again[0]; $el = $hit.el
    }
    try { $el.BringIntoView() } catch { }
    if ($hit.kind -ne 'tab' -and $el.Focusable -and $el.IsEnabled) { [void]$el.Focus() }
    Show-FindFlash $el
    if ($hit.row) { Show-FindFlash $hit.row.wrap; Show-FindFlash $hit.row.say }
}
function Show-FindFlash($el) {
    if (-not ($el -is [Windows.UIElement])) { return }
    $a = New-Object Windows.Media.Animation.DoubleAnimation 0.15, 1.0, (New-Object Windows.Duration ([TimeSpan]::FromMilliseconds(450)))
    $a.RepeatBehavior = New-Object Windows.Media.Animation.RepeatBehavior 3.0
    $a.FillBehavior = 'Stop'
    $el.BeginAnimation([Windows.UIElement]::OpacityProperty, $a)
}

# ---- The window ----
function Set-FindTexts {
    if ($ui.FindOpen) { $ui.FindOpen.Content = T 'findOpen'; $ui.FindOpen.ToolTip = T 'findOpenTip' }
}
if ($ui.FindOpen) { $ui.FindOpen.Visibility = 'Visible'; $ui.FindOpen.Add_Click({ Show-Find }) }
# (Ctrl+K or Ctrl+F anywhere in the window; not while a key is waiting to be taken: that one is
# handled before and goes no further.)
$window.Add_PreviewKeyDown({ param($from, $x)
    if ([Windows.Input.Keyboard]::Modifiers -ne [Windows.Input.ModifierKeys]::Control) { return }
    if ($x.Key -eq [Windows.Input.Key]::K -or $x.Key -eq [Windows.Input.Key]::F) { $x.Handled = $true; Show-Find }
})
# (find=<words> with -Shot: led to what the search finds first, as if it were chosen;
# findbox=<words>: the box with those words typed, as a picture in place of the window.)
function Invoke-FindPoke($key, $value) {
    if ($key -eq 'findbox') { Show-Find $ShotOut $value; exit 0 }
    $hits = @(Find-Items @(Get-FindItems) $value)
    if (-not $hits.Count) { throw "-Poke: find found nothing for '$value'" }
    Invoke-FindGo $hits[0]
}
