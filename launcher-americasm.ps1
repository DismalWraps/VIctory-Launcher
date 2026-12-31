# The tab "Servers": the public servers of AmericasM, a multiplayer for the title that is a program
# of its own (https://americasm.tech), and joining one from here. Read into launcher.ps1 after the
# other parts (it uses that file's window, texts, web and pieces; it is not run by itself).
#
#   - The list is AmericasM's public one ($script:asmList), asked for when this tab is opened (at
#     most once a minute) or "Reload" is pressed; never when the window opens, and nothing about the
#     player goes with it. It is kept in memory only.
#   - Joining hands americasm://connect/<server> to Windows, which starts the AmericasM installed
#     here; that is all. AmericasM connects and starts the game with its own settings: the fork, the
#     picture and the save chosen in this launcher do not play a part.
#   - AmericasM is not downloaded, installed or changed here. Where it is not installed, the button
#     opens its download page in the browser.
#   - What a server says of itself (name, description, tags) is written by whoever runs it: it is
#     cut to a length, freed of control characters and shown as text, never as a link; a server
#     whose number is not in AmericasM's form is left out.

$script:asmList = 'https://americasm.tech/v1/directory'
$script:asmPage = 'https://americasm.tech/download'

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            tabAmericasm = 'SERVER'; hAsm = 'AMERICASM-SERVER'; asmReload = 'Neu laden'
            asmReloadTip = 'Holt die öffentliche Serverliste von {0}. Mitgeschickt wird nichts über dich.'
            asmFind = 'Suchen: Name, Tag oder Sprache'
            asmColServer = 'SERVER'; asmColAccess = 'ZUGANG'; asmColPlayers = 'SPIELER'
            asmOpen = 'offen'; asmWhitelist = 'Whitelist'; asmFull = 'voll'
            asmLoading = 'Lade die Serverliste…'; asmFailed = 'Die Serverliste konnte nicht geladen werden: {0}'
            asmStale = 'Liste von {0}. Neu laden ging nicht: {1}'; asmNone = 'Gerade steht kein Server in der Liste.'; asmNoHit = 'Kein Server passt zu „{0}“.'
            asmCount = '{0} Server, {1} Spieler online. Stand {2}, von americasm.tech.'
            asmPick = 'Wähle links einen Server.'
            asmPlayers = '{0} von {1} Spielern'; asmVersion = 'Server-Version {0}'; asmNoText = 'Dieser Server hat keine Beschreibung.'
            asmWhitelistSay = 'Dieser Server hat eine Whitelist: Hinein kommt nur, wen der Betreiber freigeschaltet hat.'
            asmFullSay = 'Dieser Server ist gerade voll.'
            asmJoin = '▶  Beitreten'; asmJoinTip = 'Öffnet AmericasM mit diesem Server.'
            asmGet = 'AmericasM holen'; asmGetTip = 'Öffnet {0} im Browser.'
            hAsmApp = 'AMERICASM'; asmThere = 'AmericasM ist installiert.'
            asmThereSay = 'Beitreten öffnet AmericasM, und das verbindet und startet das Spiel mit seinen eigenen Einstellungen (Spielordner und Port stellst du dort ein). Fork, Bild und Spielstand aus diesem Launcher gelten dabei nicht.'
            asmNot = 'AmericasM ist nicht installiert.'
            asmNotSay = 'AmericasM ist ein eigenes Programm für den Mehrspielermodus. Dieser Launcher lädt es nicht herunter: Der Knopf öffnet die Download-Seite im Browser. Danach hier auf „Neu laden“ drücken.'
            asmOpened = 'AmericasM wurde mit „{0}“ geöffnet.'; asmBusy = 'Erst, wenn nichts mehr läuft: Das Spiel oder ein Schritt des Launchers läuft noch.'
            asmNoStart = 'AmericasM ließ sich nicht öffnen: {0}'
        }
        en = @{
            tabAmericasm = 'SERVERS'; hAsm = 'AMERICASM SERVERS'; asmReload = 'Reload'
            asmReloadTip = 'Fetches the public server list from {0}. Nothing about you goes with it.'
            asmFind = 'Search: name, tag or language'
            asmColServer = 'SERVER'; asmColAccess = 'ACCESS'; asmColPlayers = 'PLAYERS'
            asmOpen = 'open'; asmWhitelist = 'whitelist'; asmFull = 'full'
            asmLoading = 'Loading the server list…'; asmFailed = 'The server list could not be loaded: {0}'
            asmStale = 'List from {0}. Reloading failed: {1}'; asmNone = 'No server is listed right now.'; asmNoHit = 'No server matches "{0}".'
            asmCount = '{0} servers, {1} players online. As of {2}, from americasm.tech.'
            asmPick = 'Pick a server on the left.'
            asmPlayers = '{0} of {1} players'; asmVersion = 'server version {0}'; asmNoText = 'This server has no description.'
            asmWhitelistSay = 'This server has a whitelist: only players its owner has approved get in.'
            asmFullSay = 'This server is full right now.'
            asmJoin = '▶  Join'; asmJoinTip = 'Opens AmericasM on this server.'
            asmGet = 'Get AmericasM'; asmGetTip = 'Opens {0} in the browser.'
            hAsmApp = 'AMERICASM'; asmThere = 'AmericasM is installed.'
            asmThereSay = 'Join opens AmericasM, which connects and starts the game with its own settings (the game folder and the port are set there). The fork, the picture and the save chosen in this launcher do not apply.'
            asmNot = 'AmericasM is not installed.'
            asmNotSay = 'AmericasM is a program of its own for multiplayer. This launcher does not download it: the button opens its download page in the browser. Press "Reload" here afterwards.'
            asmOpened = 'AmericasM was opened on "{0}".'; asmBusy = 'Only once nothing runs: the game or a step of the launcher is still running.'
            asmNoStart = 'AmericasM could not be opened: {0}'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}

$script:asm = @{ servers = @(); at = $null; asked = $null; web = $null; error = ''; pick = ''; note = ''; noteColour = ''; poke = '' }

# ---- The list, without the window ----
# A text of a server's: one line, no control characters and none that turn the direction of what
# follows, at most `$most` letters (never half of a pair).
function Get-AsmText($value, [int]$most) {
    if ($value -isnot [string]) { return '' }
    $s = ([regex]::Replace($value, '[\p{Cc}\u200E\u200F\u2028-\u202E\u2066-\u2069]+', ' ') -replace '\s+', ' ').Trim()
    if ($s.Length -le $most) { return $s }
    $s = $s.Substring(0, $most - 1)
    if ([char]::IsHighSurrogate($s[$s.Length - 1])) { $s = $s.Substring(0, $s.Length - 1) }
    $s.TrimEnd() + '…'
}
function Test-AsmId($id) { $id -is [string] -and $id -cmatch '^cta:[0-9a-f]{32}\z' }
function Get-AsmCount($value) { $n = $value -as [int]; if ($null -eq $n) { 0 } else { [math]::Min([math]::Max($n, 0), 100000) } }
# The servers in AmericasM's answer: the fullest first, then the open ones, then by name.
function Read-AsmServers([string]$text) {
    if ($text.Length -gt 4MB -or -not $text.TrimStart().StartsWith('[')) { throw 'the answer is not a server list' }
    $seen = @{}
    $all = foreach ($s in ($text | ConvertFrom-Json)) {
        if (-not $s -or -not (Test-AsmId $s.server_id) -or $seen[$s.server_id]) { continue }
        $name = Get-AsmText $s.name 80
        if (-not $name) { continue }
        $seen[$s.server_id] = $true
        [pscustomobject]@{ id = $s.server_id; name = $name; about = Get-AsmText $s.description 600; players = Get-AsmCount $s.players; most = Get-AsmCount $s.max_players
            version = Get-AsmText $s.server_version 24; whitelist = $s.whitelisted -eq $true; tags = @(@($s.tags) | ForEach-Object { Get-AsmText $_ 24 } | Where-Object { $_ } | Select-Object -First 8) }
    }
    @($all | Sort-Object @{ Expression = 'players'; Descending = $true }, whitelist, name | Select-Object -First 300)
}
# Those that have every word typed in their name, tags or description.
function Find-AsmServers($servers, [string]$query) {
    $words = @($query.Trim() -split '\s+' | Where-Object { $_ })
    @($servers | Where-Object { $hay = "$($_.name) $($_.tags -join ' ') $($_.about)"; -not @($words | Where-Object { $hay.IndexOf($_, [StringComparison]::CurrentCultureIgnoreCase) -lt 0 }).Count })
}
function Test-AsmFull($s) { $s.most -gt 0 -and $s.players -ge $s.most }
# Whether AmericasM is installed: the program that Windows starts for its links, if it is there.
function Test-AsmThere {
    if ($script:asm.poke) { return $script:asm.poke -eq 'there' }
    $key = $null
    try {
        $key = [Microsoft.Win32.Registry]::ClassesRoot.OpenSubKey('americasm\shell\open\command')
        [bool]($key -and "$($key.GetValue(''))" -match '^\s*"([^"]+)"' -and (Test-Path -LiteralPath $matches[1] -PathType Leaf))
    } catch { $false } finally { if ($key) { $key.Dispose() } }
}

# ---- Asking for it ----
# (Not for a picture. An answer younger than a minute is taken as it is, unless "Reload" was pressed.)
function Start-Asm([switch]$Asked) {
    if ($script:asm.web -or $Shot) { return }
    if (-not $Asked -and $script:asm.asked -and ((Get-Date) - $script:asm.asked).TotalSeconds -lt 60) { return }
    $script:asm.asked = Get-Date
    $script:asm.web = Start-Web $script:asmList -most 20
}
# (Each look of the window's timer.)
function Step-Asm {
    $w = $script:asm.web
    if (-not $w -or -not (Step-Web $w)) { return }
    $script:asm.web = $null
    if ($null -ne $w.text) { Set-AsmServers $w.text } else { $script:asm.error = "$($w.error)" }
    Show-Americasm
}
function Set-AsmServers([string]$text) {
    try { $script:asm.servers = @(Read-AsmServers $text); $script:asm.at = Get-Date; $script:asm.error = '' } catch { $script:asm.error = $_.Exception.Message }
}

# ---- The tab ----
function New-AsmGrid {
    $g = New-Object Windows.Controls.Grid
    foreach ($w in 0, 104, 84) {
        $c = New-Object Windows.Controls.ColumnDefinition
        $c.Width = if ($w) { New-Object Windows.GridLength $w } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }
        $g.ColumnDefinitions.Add($c)
    }
    $g
}
# A grid of rows: 'auto' as high as what is in it, '*' the rest, a number so many pixels.
function New-AsmRows($heights) {
    $g = New-Object Windows.Controls.Grid
    foreach ($h in $heights) {
        $r = New-Object Windows.Controls.RowDefinition
        $r.Height = if ($h -eq 'auto') { [Windows.GridLength]::Auto } elseif ($h -eq '*') { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) } else { New-Object Windows.GridLength $h }
        $g.RowDefinitions.Add($r)
    }
    $g
}
function Add-AsmRow($grid, $row, $element) { [Windows.Controls.Grid]::SetRow($element, $row); [void]$grid.Children.Add($element) }
function New-AsmHead { $h = New-Object Windows.Controls.TextBlock; $h.Style = $window.FindResource('Head'); $h.VerticalAlignment = 'Center'; $h }
function New-AsmCard($child) { $c = New-Object Windows.Controls.Border; $c.Style = $window.FindResource('Card'); $c.Child = $child; $c }
function New-AsmScroll($child) {
    $s = New-Object Windows.Controls.ScrollViewer; $s.VerticalScrollBarVisibility = 'Auto'; $s.HorizontalScrollBarVisibility = 'Disabled'; $s.Focusable = $false
    $child.Margin = New-Edge 0 0 12 0; $s.Content = $child; $s
}
# The tab, put into the window beside "Social", else beside "Mods" (in a function: its names stay its own).
function Add-AsmTab {
    if (-not $ui.TabModsPick -or -not $ui.TabMods) { return }
    $pick = New-Object Windows.Controls.RadioButton
    $pick.GroupName = 'tab'; $pick.Style = $window.FindResource('Tab'); $pick.Tag = 'M12,3 A9,9 0 1 0 12,21 A9,9 0 1 0 12,3 M3,12 H21 M12,3 C8,7 8,17 12,21 M12,3 C16,7 16,17 12,21'
    $pick.Add_Click({ Set-Tab 'americasm' })
    $pick.Add_Checked({ $ui.HeroTitle.Text = "$($ui.TabAmericasmPick.Content)".ToUpper() })
    $beside = if ($ui.TabSocialPick) { $ui.TabSocialPick } else { $ui.TabModsPick }
    $beside.Parent.Children.Insert($beside.Parent.Children.IndexOf($beside) + 1, $pick)

    $tab = New-Object Windows.Controls.Grid; $tab.Visibility = 'Collapsed'; $tab.Margin = $ui.TabMods.Margin
    foreach ($w in 800, 0, 576) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = if ($w) { New-Object Windows.GridLength $w, ([Windows.GridUnitType]::Star) } else { New-Object Windows.GridLength 16 }; $tab.ColumnDefinitions.Add($c) }

    # On the left the list: its heading and "Reload", the search, the columns' names, the servers,
    # and what is to be said of the list.
    $left = New-AsmRows 'auto', 'auto', 'auto', '*', 'auto'
    $top = New-Object Windows.Controls.DockPanel
    $ui.AsmReload = New-Button '' ''; $ui.AsmReload.Margin = New-Edge 6 0 0 6; [Windows.Controls.DockPanel]::SetDock($ui.AsmReload, 'Right')
    $ui.AsmReload.Add_Click({ $script:asm.note = ''; Start-Asm -Asked; Show-Americasm })
    $ui.HAsm = New-AsmHead
    [void]$top.Children.Add($ui.AsmReload); [void]$top.Children.Add($ui.HAsm)
    $search = New-Object Windows.Controls.Grid; $search.Margin = New-Edge 0 0 0 10
    $box = New-Object Windows.Controls.TextBox
    $box.Background = Get-Brush '#1a1121'; $box.Foreground = Get-Brush '#f5eef7'; $box.CaretBrush = $box.Foreground; $box.BorderBrush = Get-Brush '#3d2c48'
    $box.Padding = New-Edge 8 6 8 6; $box.FontSize = 12; $box.MaxLength = 60; $box.VerticalContentAlignment = 'Center'
    $hint = New-Text '' 12 0.45; $hint.IsHitTestVisible = $false; $hint.Margin = New-Edge 11 0 0 0
    $box.Add_TextChanged({ $ui.AsmFindHint.Visibility = $(if ($ui.AsmFind.Text) { 'Collapsed' } else { 'Visible' }); Show-AsmList })
    [void]$search.Children.Add($box); [void]$search.Children.Add($hint)
    $ui.AsmFind = $box; $ui.AsmFindHint = $hint
    $ui.AsmHead = New-Object Windows.Controls.Border; $ui.AsmHead.Padding = New-Edge 11 0 23 4
    $ui.AsmList = New-Object Windows.Controls.StackPanel
    $scroll = New-AsmScroll $ui.AsmList
    # (The columns' names stay over the columns, with the bar beside the list and without it.)
    $scroll.Add_ScrollChanged({ param($from, $e) $ui.AsmHead.Padding = New-Edge 11 0 $(if ($from.ComputedVerticalScrollBarVisibility -eq 'Visible') { 35 } else { 23 }) 4 })
    $ui.AsmSay = New-Text '' 11 0.6 $null -Wrap; $ui.AsmSay.Margin = New-Edge 0 8 0 0
    Add-AsmRow $left 0 $top; Add-AsmRow $left 1 $search; Add-AsmRow $left 2 $ui.AsmHead; Add-AsmRow $left 3 $scroll; Add-AsmRow $left 4 $ui.AsmSay
    Add-Cell $tab 0 (New-AsmCard $left)

    # On the right the server chosen with its button, and under it AmericasM itself.
    $right = New-AsmRows '*', 12, 'auto'
    $server = New-AsmRows '*', 'auto', 'auto'
    $ui.AsmDetail = New-Object Windows.Controls.StackPanel
    $ui.AsmGo = New-Object Windows.Controls.Button; $ui.AsmGo.Style = $window.FindResource('Go'); $ui.AsmGo.FontSize = 16; $ui.AsmGo.HorizontalAlignment = 'Left'; $ui.AsmGo.Margin = New-Edge 0 12 0 6
    $ui.AsmGo.Add_Click({ Invoke-AsmGo })
    $ui.AsmNote = New-Text '' 12 1 $null -Wrap; $ui.AsmNote.Margin = New-Edge 0 4 0 0
    Add-AsmRow $server 0 (New-AsmScroll $ui.AsmDetail); Add-AsmRow $server 1 $ui.AsmGo; Add-AsmRow $server 2 $ui.AsmNote
    $app = New-Object Windows.Controls.StackPanel
    $ui.HAsmApp = New-AsmHead; $ui.AsmApp = New-Text '' 13 1 $null -Bold; $ui.AsmAppSay = New-Text '' 11.5 0.75 $null -Wrap; $ui.AsmAppSay.Margin = New-Edge 0 3 0 0
    foreach ($e in $ui.HAsmApp, $ui.AsmApp, $ui.AsmAppSay) { [void]$app.Children.Add($e) }
    Add-AsmRow $right 0 (New-AsmCard $server); Add-AsmRow $right 2 (New-AsmCard $app)
    Add-Cell $tab 2 $right

    [Windows.Controls.Grid]::SetRow($tab, [Windows.Controls.Grid]::GetRow($ui.TabMods))
    [void]$ui.TabMods.Parent.Children.Add($tab)
    $ui.TabAmericasm = $tab; $ui.TabAmericasmPick = $pick
}
# (The Palmline Launcher is for Palmline's package alone: no tab there.)
if (-not $script:edition) { Add-AsmTab }

function Set-AsmTexts {
    if (-not $ui.TabAmericasm) { return }
    $ui.TabAmericasmPick.Content = T 'tabAmericasm'; if ($ui.TabAmericasmPick.IsChecked) { $ui.HeroTitle.Text = "$($ui.TabAmericasmPick.Content)".ToUpper() }
    $ui.HAsm.Text = T 'hAsm'; $ui.HAsmApp.Text = T 'hAsmApp'; $ui.AsmFindHint.Text = T 'asmFind'
    $ui.AsmReload.Content = T 'asmReload'; $ui.AsmReload.ToolTip = New-Tip (T 'asmReloadTip' @($script:asmList))
    $g = New-AsmGrid; $i = 0
    foreach ($k in 'asmColServer', 'asmColAccess', 'asmColPlayers') { Add-Cell $g $i (New-Text (T $k) 10.5 0.6); $i++ }
    $ui.AsmHead.Child = $g
    $script:asm.note = ''
    Show-Americasm
}
function Get-AsmPicked { $script:asm.servers | Where-Object { $_.id -eq $script:asm.pick } | Select-Object -First 1 }
# The tab as it is now (only while it is shown).
function Show-Americasm {
    if (-not $ui.TabAmericasm -or $script:tab -ne 'americasm') { return }
    $a = $script:asm
    $ui.AsmReload.IsEnabled = -not $a.web
    $time = if ($a.at) { $a.at.ToString('HH:mm') } else { '' }
    $online = ($a.servers | Measure-Object players -Sum).Sum
    $ui.AsmSay.Text = if ($a.web) { T 'asmLoading' } elseif ($a.error -and $a.at) { T 'asmStale' @($time, $a.error) } elseif ($a.error) { T 'asmFailed' @($a.error) } elseif ($a.at -and $a.servers.Count) { T 'asmCount' @($a.servers.Count, [int]$online, $time) } else { '' }
    $script:asm.there = Test-AsmThere
    $ui.AsmApp.Text = T $(if ($a.there) { 'asmThere' } else { 'asmNot' }); $ui.AsmAppSay.Text = T $(if ($a.there) { 'asmThereSay' } else { 'asmNotSay' })
    Show-AsmList
}
function Show-AsmList {
    if (-not $ui.AsmList) { return }
    $a = $script:asm; $list = $ui.AsmList; $list.Children.Clear()
    $hits = @(Find-AsmServers $a.servers $ui.AsmFind.Text)
    # (The one chosen stays chosen while it is in the list; else the first.)
    if ($hits.Count -and @($hits | Where-Object { $_.id -eq $a.pick }).Count -eq 0) { $a.pick = $hits[0].id }
    if (-not $hits.Count -and $a.at) { $a.pick = ''; [void]$list.Children.Add((New-Text $(if ($a.servers.Count) { T 'asmNoHit' @($ui.AsmFind.Text.Trim()) } else { T 'asmNone' }) 12.5 0.7 $null -Wrap)) }
    foreach ($s in $hits) {
        $row = New-Object Windows.Controls.Border
        $row.CornerRadius = 9; $row.Padding = New-Edge 10 6 10 7; $row.Margin = New-Edge 0 0 0 4; $row.BorderThickness = 1; $row.Cursor = 'Hand'; $row.Tag = $s.id
        $row.Add_MouseLeftButtonUp({ param($from, $x) $script:asm.pick = "$($from.Tag)"; $script:asm.note = ''; Show-AsmPicked })
        $g = New-AsmGrid
        $names = New-Object Windows.Controls.StackPanel; $names.Margin = New-Edge 0 0 10 0
        [void]$names.Children.Add((New-Text $s.name 13.5 1 $null -Bold))
        $sub = New-Text $(if ($s.tags.Count) { $s.tags -join '  ·  ' } else { '–' }) 11 0.62; $sub.Margin = New-Edge 0 1 0 0; [void]$names.Children.Add($sub)
        Add-Cell $g 0 $names
        $key, $colour = if (Test-AsmFull $s) { 'asmFull', '#ff7a8a' } elseif ($s.whitelist) { 'asmWhitelist', '#ffd166' } else { 'asmOpen', '#7ee0a0' }
        Add-Cell $g 1 (New-Text (T $key) 12 1 $colour)
        Add-Cell $g 2 (New-Text "$($s.players) / $($s.most)" 13 $(if ($s.players) { 1 } else { 0.6 }) $(if ($s.players) { '#ffb27a' }) -Bold)
        $row.Child = $g
        [void]$list.Children.Add($row)
    }
    Show-AsmPicked
}
# The server chosen: marked in the list, and on the right what it says of itself and its button.
function Show-AsmPicked {
    foreach ($row in $ui.AsmList.Children) {
        if ($row -isnot [Windows.Controls.Border]) { continue }
        $on = "$($row.Tag)" -eq $script:asm.pick
        $row.Background = Get-Brush $(if ($on) { '#4a3054' } else { '#281a35' }); $row.BorderBrush = Get-Brush $(if ($on) { '#fd8ab4' } else { '#3a2a44' })
    }
    $panel = $ui.AsmDetail; $panel.Children.Clear()
    $s = Get-AsmPicked; $there = $script:asm.there
    $ui.AsmNote.Text = $script:asm.note; $ui.AsmNote.Visibility = $(if ($script:asm.note) { 'Visible' } else { 'Collapsed' })
    if ($script:asm.noteColour) { $ui.AsmNote.Foreground = Get-Brush $script:asm.noteColour }
    $ui.AsmGo.Content = T $(if ($there) { 'asmJoin' } else { 'asmGet' }); $ui.AsmGo.ToolTip = New-Tip $(if ($there) { T 'asmJoinTip' } else { T 'asmGetTip' @($script:asmPage) })
    $ui.AsmGo.Visibility = $(if ($s -or -not $there) { 'Visible' } else { 'Collapsed' })
    if (-not $s) { [void]$panel.Children.Add((New-Text $(if ($script:asm.web) { T 'asmLoading' } else { T 'asmPick' }) 12.5 0.7)); return }
    $add = { param($element, $below = 8) $element.Margin = New-Edge 0 0 0 $below; [void]$panel.Children.Add($element) }
    & $add (New-Text $s.name 19 1 $null -Bold -Wrap) 2
    & $add (New-Text (@((T 'asmPlayers' @($s.players, $s.most)); if ($s.version) { T 'asmVersion' @($s.version) }) -join '  ·  ') 11.5 0.7 $null -Wrap)
    if ($s.tags.Count) {
        $tags = New-Object Windows.Controls.WrapPanel
        foreach ($t in $s.tags) { $tag = New-Tag $t '#cbbcd0'; $tag.Margin = New-Edge 0 0 6 6; [void]$tags.Children.Add($tag) }
        & $add $tags 6
    }
    if (Test-AsmFull $s) { & $add (New-Text (T 'asmFullSay') 12 1 '#ff7a8a' -Wrap) }
    if ($s.whitelist) { & $add (New-Text (T 'asmWhitelistSay') 12 1 '#ffd166' -Wrap) }
    & $add $(if ($s.about) { New-Text $s.about 12.5 0.9 $null -Wrap } else { New-Text (T 'asmNoText') 12.5 0.6 $null -Wrap })
}
# The link to the server, '' where its number is not in AmericasM's form.
function Get-AsmLink($s) { if ($s -and (Test-AsmId $s.id)) { "americasm://connect/$($s.id)" } else { '' } }
function Invoke-AsmGo {
    $there = Test-AsmThere
    # (Installed or removed since the tab was drawn: shown first, so that the button does what it says.)
    if ($there -ne $script:asm.there) { Show-Americasm; return }
    $s = Get-AsmPicked; $script:asm.note = ''; $script:asm.noteColour = '#ffd166'
    # (Two runtimes of the one title at once take each other's card, as at "Start game".)
    if ($there -and ($ui.Stop.IsEnabled -or (Test-Running))) { $script:asm.note = T 'asmBusy' }
    else {
        $go = if ($there) { Get-AsmLink $s } else { $script:asmPage }
        if ($go) {
            try { Start-Process -FilePath $go -ErrorAction Stop; if ($there) { $script:asm.note = T 'asmOpened' @($s.name); $script:asm.noteColour = '#7ee0a0' } }
            catch { $script:asm.note = T 'asmNoStart' @($_.Exception.Message); $script:asm.noteColour = '#ff7a8a' }
        }
    }
    Show-AsmPicked
}
$timer.Add_Tick({ if ($script:asm.web) { Step-Asm } })

# For whoever changes it (-Poke americasm=...): file:<json> takes the list from that file, there and
# gone take AmericasM as installed or not, search:<words> searches, pick:<number> chooses the server
# at that place, link prints what "Join" would open. Nothing is fetched and nothing is opened.
function Invoke-AsmPoke($value) {
    $what, $arg = "$value" -split ':', 2
    Set-Tab 'americasm'
    switch ($what) {
        'file' { Set-AsmServers ([IO.File]::ReadAllText($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($arg))) }
        'there' { $script:asm.poke = 'there' }
        'gone' { $script:asm.poke = 'gone' }
        'search' { $ui.AsmFind.Text = "$arg" }
        'pick' { $row = @($ui.AsmList.Children)[[int]$arg - 1]; if ($row) { $script:asm.pick = "$($row.Tag)" } }
        'link' { "americasm: $(Get-AsmLink (Get-AsmPicked))" }
        default { throw '-Poke: americasm is file:<json>, there, gone, search:<words>, pick:<number> or link' }
    }
    Show-Americasm
}
