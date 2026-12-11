# Renders the launcher's own artwork to PNG files for the Linux window: the backdrop (a city by
# the sea at sunset) and the symbol (a striped sun setting). Both are drawn from shapes and
# gradients by the same code as the Windows launcher's (launcher.ps1, Build-Scene; build.ps1,
# Get-Symbol): no picture of anyone's is in them. Runs on Windows (Windows PowerShell 5.1 and
# WPF, which every Windows has); the files it writes are kept in assets\ and taken from there
# by the Linux build, so the build itself needs no Windows.
#   powershell -ExecutionPolicy Bypass -File tools\render-art.ps1 [-Scale 2] [-SymbolOnly] [-Build <build.ps1>]
param([double]$Scale = 2, [switch]$SymbolOnly, [string]$Build = '')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
$inv = [Globalization.CultureInfo]::InvariantCulture
$assets = Join-Path (Split-Path $PSScriptRoot) 'assets'
New-Item -ItemType Directory -Force $assets | Out-Null

$scene = New-Object Windows.Controls.Canvas
$scene.Width = 1440; $scene.Height = 920; $scene.ClipToBounds = $true; $scene.Background = New-Object Windows.Media.SolidColorBrush ([Windows.Media.ColorConverter]::ConvertFromString('#0c0719'))

function Get-Brush($colour) { $b = New-Object Windows.Media.SolidColorBrush ([Windows.Media.ColorConverter]::ConvertFromString($colour)); $b.Freeze(); $b }
function New-Fade($stops, [switch]$Across, [switch]$Round) {
    $b = if ($Round) { New-Object Windows.Media.RadialGradientBrush } else { New-Object Windows.Media.LinearGradientBrush }
    if (-not $Round) { $b.StartPoint = New-Object Windows.Point 0, 0; $b.EndPoint = if ($Across) { New-Object Windows.Point 1, 0 } else { New-Object Windows.Point 0, 1 } }
    for ($i = 0; $i -lt $stops.Count; $i += 2) {
        $stop = New-Object Windows.Media.GradientStop
        $stop.Color = [Windows.Media.ColorConverter]::ConvertFromString($stops[$i]); $stop.Offset = $stops[$i + 1]
        $b.GradientStops.Add($stop)
    }
    $b.Freeze(); $b
}
function Fmt([string]$form, [object[]]$values) { [string]::Format($inv, $form, $values) }
function Add-Shape($data, $fill, $opacity = 1.0, $stroke = $null, $thickness = 0) {
    $p = New-Object Windows.Shapes.Path
    $p.Data = [Windows.Media.Geometry]::Parse($data); $p.Opacity = $opacity
    if ($fill) { $p.Fill = $fill }
    if ($stroke) { $p.Stroke = $stroke; $p.StrokeThickness = $thickness; $p.StrokeStartLineCap = 'Round'; $p.StrokeEndLineCap = 'Round' }
    [void]$scene.Children.Add($p); $p
}
function Add-Box($x, $y, $w, $h, $fill, $opacity = 1.0, $radius = 0) {
    $r = New-Object Windows.Shapes.Rectangle
    $r.Width = $w; $r.Height = $h; $r.Fill = $fill; $r.Opacity = $opacity; $r.RadiusX = $radius; $r.RadiusY = $radius
    [Windows.Controls.Canvas]::SetLeft($r, $x); [Windows.Controls.Canvas]::SetTop($r, $y)
    [void]$scene.Children.Add($r); $r
}
function Add-Glow($shape, $colour, $radius) {
    $e = New-Object Windows.Media.Effects.DropShadowEffect
    $e.Color = [Windows.Media.ColorConverter]::ConvertFromString($colour); $e.BlurRadius = $radius; $e.ShadowDepth = 0; $e.Opacity = 1
    $shape.Effect = $e
}
function Add-Palm($x, $base, $h, $lean, $s) {
    $tx = $x + $lean; $ty = $base - $h; $w0 = 3.4 * $s; $w1 = 1.5 * $s; $mx = $x + $lean * 0.15; $my = $base - $h * 0.55
    [void]$script:palmFill.Append((Fmt 'M{0},{1} Q{2},{3} {4},{5} L{6},{5} Q{7},{3} {8},{1} z ' @(($x - $w0), $base, ($mx - $w0 * 0.8), $my, ($tx - $w1), $ty, ($tx + $w1), ($mx + $w0 * 0.8), ($x + $w0))))
    $long = 40 * $s
    foreach ($a in 205, 172, 140, 108, 72, 40, 8, -25) {
        $len = $long * (0.82 + 0.3 * $script:palmRnd.NextDouble()); $rad = $a * [math]::PI / 180
        $dx = [math]::Cos($rad); $dy = -[math]::Sin($rad)
        $cx = $tx + 0.5 * $len * $dx; $cy = $ty + 0.5 * $len * $dy - 0.22 * $len
        $ex = $tx + $len * $dx; $ey = $ty + $len * $dy + 0.45 * $len
        [void]$script:palmFill.Append((Fmt 'M{0},{1} Q{2},{3} {4},{5} Q{2},{6} {0},{1} z ' @($tx, $ty, $cx, $cy, $ex, $ey, ($cy + 0.2 * $len))))
        if ($s -gt 0.5) {
            foreach ($t in 0.3, 0.44, 0.58, 0.72, 0.86) {
                $u = 1 - $t; $px = $u * $u * $tx + 2 * $u * $t * $cx + $t * $t * $ex; $py = $u * $u * $ty + 2 * $u * $t * $cy + $t * $t * $ey
                $hang = 0.26 * $len * (1 - 0.45 * $t)
                [void]$script:palmLine.Append((Fmt 'M{0},{1} l{2},{3} ' @($px, $py, (0.3 * $dx * $hang), $hang)))
            }
        }
    }
    $nut = 2.6 * $s
    [void]$script:palmFill.Append((Fmt 'M{0},{1} a{2},{2} 0 1,0 {3},0 a{2},{2} 0 1,0 -{3},0 z ' @(($tx - $nut), $ty, $nut, (2 * $nut))))
}
# (As Build-Scene in launcher.ps1 draws it, with the same seeds: the same picture.)
function Build-Scene {
    $rnd = New-Object Random 1986; $script:palmRnd = New-Object Random 7
    $script:palmFill = New-Object Text.StringBuilder; $script:palmLine = New-Object Text.StringBuilder
    $hz = 192
    $null = Add-Box 0 0 1440 ($hz + 2) (New-Fade @('#0b0726', 0, '#22104e', 0.26, '#571c78', 0.5, '#ab2f80', 0.7, '#ee5470', 0.86, '#ffa450', 1))
    $s = New-Object Text.StringBuilder
    for ($i = 0; $i -lt 110; $i++) {
        $x = $rnd.Next(0, 1440); $y = $rnd.Next(4, 96)
        if ([math]::Abs($x - 990) -gt 175) { [void]$s.Append("M$x,$y h1.4v1.4h-1.4z ") }
    }
    $null = Add-Shape $s.ToString() (Get-Brush '#ffffff') 0.5
    $glow = New-Object Windows.Shapes.Ellipse; $glow.Width = 660; $glow.Height = 660
    $glow.Fill = New-Fade @('#a0ffd27a', 0, '#50ff7a59', 0.42, '#00ff7a59', 1) -Round
    [Windows.Controls.Canvas]::SetLeft($glow, 990 - 330); [Windows.Controls.Canvas]::SetTop($glow, 128 - 330); [void]$scene.Children.Add($glow)
    $sun = New-Object Windows.Shapes.Ellipse; $sun.Width = 208; $sun.Height = 208
    $sun.Fill = New-Fade @('#fff6a8', 0, '#ffc44f', 0.34, '#ff6f61', 0.68, '#ff3d9a', 1)
    $sun.Clip = [Windows.Media.Geometry]::Parse('M0,0h208v96h-208z M0,101h208v12h-208z M0,119h208v10h-208z M0,136h208v8h-208z M0,152h208v6h-208z')
    [Windows.Controls.Canvas]::SetLeft($sun, 886); [Windows.Controls.Canvas]::SetTop($sun, 24); [void]$scene.Children.Add($sun)
    foreach ($cloud in @(560, 66, 470, 9, 'ff9ab8', '55'), @(800, 92, 400, 6, '2a0f4d', '99'), @(1060, 52, 330, 6, 'ffd0a0', '55'), @(90, 146, 560, 8, 'ff7aa8', '40'), @(1130, 138, 340, 6, '3a1466', '88')) {
        $e = New-Object Windows.Shapes.Ellipse; $e.Width = $cloud[2]; $e.Height = $cloud[3]
        $e.Fill = New-Fade @("#00$($cloud[4])", 0, "#$($cloud[5])$($cloud[4])", 0.5, "#00$($cloud[4])", 1) -Across
        [Windows.Controls.Canvas]::SetLeft($e, $cloud[0]); [Windows.Controls.Canvas]::SetTop($e, $cloud[1]); [void]$scene.Children.Add($e)
    }
    $null = Add-Shape 'M1112,70 q4,-5 8,0 q4,-5 8,0 M1140,60 q3.5,-4.5 7,0 q3.5,-4.5 7,0 M1131,84 q3,-4 6,0 q3,-4 6,0 M846,56 q3,-4 6,0 q3,-4 6,0 M868,48 q2.5,-3 5,0 q2.5,-3 5,0' $null 0.8 (Get-Brush '#2a0f4d') 1.3
    $s = New-Object Text.StringBuilder; $x = -8
    while ($x -lt 1448) {
        $w = $rnd.Next(16, 44); $cx = $x + $w / 2
        $bump = 62 * [math]::Exp(-[math]::Pow(($cx - 655) / 175, 2)) + 48 * [math]::Exp(-[math]::Pow(($cx - 1220) / 125, 2))
        $dip = 1 - 0.7 * [math]::Exp(-[math]::Pow(($cx - 990) / 110, 2))
        $h = [int]((14 + $rnd.Next(0, 22) + $bump * (0.45 + 0.55 * $rnd.NextDouble())) * $dip); $top = $hz - $h
        [void]$s.Append("M$x,$hz V$top h$w V$hz z ")
        if ($rnd.Next(4) -eq 0) { $in = [int]($w / 4); [void]$s.Append("M$($x + $in),$top v-8 h$($w - 2 * $in) v8z ") }
        if ($rnd.Next(7) -eq 0) { [void]$s.Append("M$cx,$top v-20 h1.5 v20z ") }
        $x += $w + $rnd.Next(-2, 10)
    }
    $null = Add-Shape $s.ToString() (New-Fade @('#7d2d86', 0, '#c0457e', 1)) 0.78
    $s = New-Object Text.StringBuilder; $warm = New-Object Text.StringBuilder; $pink = New-Object Text.StringBuilder; $cyan = New-Object Text.StringBuilder
    $x = 440
    while ($x -lt 1440) {
        $w = $rnd.Next(26, 58); $cx = $x + $w / 2
        $bump = 96 * [math]::Exp(-[math]::Pow(($cx - 665) / 150, 2)) + 72 * [math]::Exp(-[math]::Pow(($cx - 1235) / 110, 2))
        $dip = 1 - 0.8 * [math]::Exp(-[math]::Pow(($cx - 990) / 115, 2))
        $h = [int]((24 + $rnd.Next(0, 30) + $bump * (0.55 + 0.45 * $rnd.NextDouble())) * $dip); $top = $hz - $h
        [void]$s.Append("M$x,$hz V$top h$w V$hz z ")
        switch ($rnd.Next(6)) {
            2 { $a = [int]($w * 0.18); $b = [int]($w * 0.34)
                [void]$s.Append("M$($x + $a),$top v-7 h$($w - 2 * $a) v7z M$($x + $b),$($top - 7) v-6 h$($w - 2 * $b) v6z M$($cx - 0.8),$($top - 13) v-14 h1.6 v14z ") }
            3 { [void]$s.Append("M$x,$top l$w,-12 v12z ") }
            4 { [void]$s.Append("M$($x + $w * 0.25),$top L$cx,$($top - 18) L$($x + $w * 0.75),$top z M$($cx - 0.7),$($top - 16) v-12 h1.4 v12z ") }
            5 { [void]$s.Append("M$x,$top v-5 h6 v5z M$($x + $w - 6),$top v-5 h6 v5z ") }
        }
        for ($wy = $top + 5; $wy -lt $hz - 6; $wy += 6) {
            for ($wx = $x + 4; $wx -lt $x + $w - 5; $wx += 5) {
                if ($rnd.Next(100) -lt 30) { $pick = $rnd.Next(100); $to = if ($pick -lt 78) { $warm } elseif ($pick -lt 90) { $pink } else { $cyan }; [void]$to.Append("M$wx,$wy h2v3h-2z ") }
            }
        }
        $x += $w + $rnd.Next(2, 24)
    }
    $null = Add-Shape $s.ToString() (New-Fade @('#22103f', 0, '#4a1a66', 1))
    $null = Add-Shape $warm.ToString() (Get-Brush '#ffd98a') 0.9
    $null = Add-Shape $pink.ToString() (Get-Brush '#ff7ac0') 0.9
    $null = Add-Shape $cyan.ToString() (Get-Brush '#8aecff') 0.9
    $null = Add-Box 0 $hz 1440 (920 - $hz) (New-Fade @('#ffa860', 0, '#e8507a', 0.02, '#8e2684', 0.07, '#40166c', 0.16, '#1c0d3a', 0.36, '#0d0720', 1))
    $null = Add-Box 0 $hz 1440 30 (New-Fade @('#702a0f4d', 0, '#002a0f4d', 1))
    $y = 194.5
    while ($y -lt 660) {
        $t = ($y - 194) / 466
        $wide = (64 + 170 * $t) * (0.5 + 0.5 * $rnd.NextDouble()); $at = 990 + ($rnd.NextDouble() - 0.5) * 26 * (1 + 2 * $t)
        $high = 1.6 + 2.6 * $t
        $null = Add-Box ($at - $wide / 2) $y $wide $high (Get-Brush $(if ($t -lt 0.25) { '#ffe08a' } else { '#ff9a7a' })) (0.07 + 0.8 * [math]::Pow(1 - $t, 1.6)) ($high / 2)
        $y += 4 + 9 * $t
    }
    $s = New-Object Text.StringBuilder
    for ($i = 0; $i -lt 60; $i++) { $x = $rnd.Next(-40, 1400); $y = $rnd.Next(199, 520); $w = $rnd.Next(30, 170); [void]$s.Append("M$x,$y h$w v1 h-$w z ") }
    $null = Add-Shape $s.ToString() (Get-Brush '#ffc4e0') 0.13
    foreach ($land in @(296, 606), @(1080, 366)) {
        $null = Add-Box $land[0] 188 $land[1] 6 (Get-Brush '#0e0620') 1 2
        $null = Add-Box ($land[0] + 2) 193.4 ($land[1] - 4) 1.2 (Get-Brush '#ffbf8a') 0.6
    }
    $s = New-Object Text.StringBuilder; $brow = New-Object Text.StringBuilder; $neonPink = New-Object Text.StringBuilder; $neonCyan = New-Object Text.StringBuilder
    $warm = New-Object Text.StringBuilder; $pink = New-Object Text.StringBuilder; $cyan = New-Object Text.StringBuilder
    $signs = @(); $x = 304; $n = 0
    while ($x -lt 1436) {
        $kind = $rnd.Next(10); $tall = $kind -ge 7 -and (($x -gt 420 -and $x -lt 800) -or $x -gt 1150)
        if ($tall) { $w = $rnd.Next(34, 48); $floors = $rnd.Next(7, 11) } else { $w = $rnd.Next(64, 116); $floors = $rnd.Next(3, 6) }
        if ($x -lt 1084 -and $x + $w -gt 898) { if ($x + 40 -le 898) { $w = 898 - $x; $tall = $false; $floors = [math]::Min($floors, 4) } else { $x = 1084; continue } }
        $h = $floors * 9 + 5; $top = 189 - $h; $cx = $x + [int]($w / 2)
        if ($n % 2) { $neon = $neonCyan; $other = $neonPink; $colour = '#4fe3ff' } else { $neon = $neonPink; $other = $neonCyan; $colour = '#ff4fa8' }
        if ($tall) {
            [void]$s.Append("M$x,189 V$top h$w V189z M$($x + 5),$top v-6 h$($w - 10) v6z M$($x + 11),$($top - 6) v-5 h$($w - 22) v5z M$($cx - 1),$($top - 11) v-13 h2 v13z ")
            [void]$neon.Append("M$($x + 5),$($top - 7) h$($w - 10) M$($x + 11),$($top - 12) h$($w - 22) ")
            $signs += , @($cx, $colour)
        } elseif ($kind -lt 4) {
            $fx = $x + [int]($w * (0.3 + 0.4 * $rnd.Next(2)))
            [void]$s.Append("M$x,189 V$top h$w V189z M$($fx - 8),$top v-6 h16 v6z M$($fx - 5),$($top - 6) v-7 h10 v7z M$($fx - 2),$($top - 13) v-9 h4 v9z ")
            [void]$neon.Append("M$fx,$($top - 20) V$($top + [int]($h * 0.6)) ")
            $signs += , @($fx, $colour)
        } else {
            [void]$s.Append("M$x,189 V$($top + 10) Q$x,$top $($x + 10),$top H$($x + $w) V189z ")
            [void]$neon.Append("M$($x + 10),$($top - 1.5) H$($x + $w) ")
            [void]$other.Append("M$($x + $w - 36),$($top - 4) v-6 h24 v6 ")
            $signs += , @(($x + $w - 24), $colour)
        }
        for ($f = 0; $f -lt $floors; $f++) {
            [void]$brow.Append("M$($x + 2),$($top + 4 + $f * 9) h$($w - 4) "); $wy = $top + 6 + $f * 9
            for ($wx = $x + 5; $wx -lt $x + $w - 7; $wx += 8) {
                if ($rnd.Next(100) -lt 55) { $pick = $rnd.Next(100); $to = if ($pick -lt 70) { $warm } elseif ($pick -lt 86) { $pink } else { $cyan }; [void]$to.Append("M$wx,$wy h4v5h-4z ") }
            }
        }
        $gap = $rnd.Next(8, 30)
        if ($gap -gt 15) { Add-Palm ($x + $w + $gap / 2) 189 ($rnd.Next(15, 24)) ($rnd.Next(-4, 5)) 0.32 }
        $x += $w + $gap; $n++
    }
    $null = Add-Shape $s.ToString() (New-Fade @('#1c0d36', 0, '#120824', 1))
    $null = Add-Shape $brow.ToString() $null 0.9 (Get-Brush '#34205c') 1
    $null = Add-Shape $warm.ToString() (Get-Brush '#ffd98a') 0.95
    $null = Add-Shape $pink.ToString() (Get-Brush '#ff7ac0') 0.95
    $null = Add-Shape $cyan.ToString() (Get-Brush '#8aecff') 0.95
    Add-Glow (Add-Shape $neonPink.ToString() $null 1 (Get-Brush '#ff5eb0') 1.6) '#ff3d9a' 9
    Add-Glow (Add-Shape $neonCyan.ToString() $null 1 (Get-Brush '#7aeaff') 1.6) '#35d6ff' 9
    foreach ($sign in $signs) { $null = Add-Box ($sign[0] - 1.5) 195 3 (26 + $rnd.Next(0, 18)) (New-Fade @("#b0$($sign[1].Substring(1))", 0, "#00$($sign[1].Substring(1))", 1)) }
    $null = Add-Shape 'M1046,200.5 h24 l-4,4.5 h-16 z M1058,199.5 v-22 l10,20 z M1056.6,199.5 v-16 l-8,14 z' (Get-Brush '#120824')
    $s = New-Object Text.StringBuilder; $lamps = New-Object Text.StringBuilder
    [void]$s.Append('M-6,183 H306 V187 H-6z ')
    for ($x = -6; $x -lt 300; $x += 31) {
        [void]$s.Append((Fmt 'M{0},186 H{1} V194 Q{2},183.5 {0},194 z M{3},186 h3 v9 h-3z ' @($x, ($x + 31), ($x + 15.5), ($x - 1.5))))
        if (($x + 6) % 62 -eq 0) { [void]$s.Append("M$($x + 15),175 h1 v8 h-1z "); [void]$lamps.Append("M$($x + 14),173.4 h3 v2.6 h-3z ") }
    }
    $null = Add-Shape $s.ToString() (Get-Brush '#140927')
    Add-Glow (Add-Shape $lamps.ToString() (Get-Brush '#fff0c0')) '#ffd27a' 7
    $null = Add-Shape 'M330,240 C380,216 430,208 480,210 C540,212 590,224 640,240 z M1150,240 C1200,218 1260,208 1330,209 C1380,210 1420,206 1446,204 V240 z' (Get-Brush '#0a0518')
    Add-Palm 410 214 100 16 0.95; Add-Palm 468 212 76 -12 0.8; Add-Palm 536 217 58 18 0.7
    Add-Palm 1304 211 124 -22 1.15; Add-Palm 1366 210 104 14 1.0; Add-Palm 1236 215 80 -26 0.8; Add-Palm 1418 208 66 8 0.75
    $null = Add-Shape $script:palmFill.ToString() (Get-Brush '#0a0518')
    $null = Add-Shape $script:palmLine.ToString() $null 1 (Get-Brush '#0a0518') 1.3
    $null = Add-Box 0 0 640 190 (New-Fade @('#780b0726', 0, '#000b0726', 1) -Across)
}
function Save-Png($visual, [int]$w, [int]$h, $file) {
    $bitmap = New-Object Windows.Media.Imaging.RenderTargetBitmap $w, $h, 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
    $bitmap.Render($visual)
    $png = New-Object Windows.Media.Imaging.PngBitmapEncoder
    $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
    $stream = [IO.File]::Create($file)
    try { $png.Save($stream) } finally { $stream.Close() }
}
# The backdrop, at so many times its size (sharp on a screen that shows two pixels for one).
if (-not $SymbolOnly) {
    Build-Scene
    $holder = New-Object Windows.Controls.Viewbox
    $holder.Width = 1440 * $Scale; $holder.Height = 920 * $Scale; $holder.Stretch = 'Fill'; $holder.Child = $scene
    $holder.Measure((New-Object Windows.Size ($holder.Width), ($holder.Height)))
    $holder.Arrange((New-Object Windows.Rect 0, 0, ($holder.Width), ($holder.Height)))
    $holder.UpdateLayout()
    Save-Png $holder ([int]$holder.Width) ([int]$holder.Height) (Join-Path $assets 'backdrop.png')
}

# The symbol, as build.ps1 draws it: its own functions (Get-Symbol and what it calls) are read
# out of that file and run here, so the Linux symbol is always the Windows one. build.ps1 is the
# launcher's, two folders above this file (the launcher's linux\tools\); -Build names another.
# (Its New-Fade takes the place of the one above, which the backdrop is drawn with already.)
$file = if ($Build) { $Build } else { Join-Path (Split-Path (Split-Path $PSScriptRoot)) 'build.ps1' }
if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "build.ps1 not found: $file (give it with -Build)" }
$tree = [Management.Automation.Language.Parser]::ParseFile((Resolve-Path -LiteralPath $file).Path, [ref]$null, [ref]$null)
$wanted = 'Get-Colour', 'New-Fade', 'Get-Letters', 'Get-Symbol'
$found = @($tree.FindAll({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $wanted -contains $n.Name }, $false))
if (-not ($found | Where-Object { $_.Name -eq 'Get-Symbol' })) { throw "no Get-Symbol in $file" }
foreach ($f in $found) { . ([scriptblock]::Create($f.Extent.Text)) }
foreach ($size in 256, 512) {
    $name = if ($size -eq 256) { 'victory-launcher.png' } else { "victory-launcher-$size.png" }
    [IO.File]::WriteAllBytes((Join-Path $assets $name), [byte[]](Get-Symbol $size))
}
Get-ChildItem -LiteralPath $assets -Filter '*.png' | ForEach-Object { "$($_.Name)  $($_.Length) bytes" }
