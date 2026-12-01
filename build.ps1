# Builds VIctory-Launcher.exe: the program that runs launcher.ps1 in itself (launcher-host.cs),
# with a symbol drawn here. Needs nothing but Windows: the C# compiler of the .NET Framework and
# Windows PowerShell's own engine, which both come with it.
#   powershell -ExecutionPolicy Bypass -File build.ps1
# Where this file lies in a fork's scripts\ (there it is scripts\build-launcher.ps1), the program
# is written to the fork's folder and the symbol to target\launcher\; where the launcher is a
# folder of its own, both are written beside this file.
# The symbol (a sun that sets, striped, on a dusk sky) is drawn from shapes and gradients, as the
# launcher's backdrop is: no artwork or logo of anyone's. The launcher finds it for its window
# when it is started without the program.
param([string]$Out = '')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

$above = Split-Path $PSScriptRoot
if ((Split-Path $PSScriptRoot -Leaf) -eq 'scripts' -and (Test-Path -LiteralPath (Join-Path $above 'Cargo.toml'))) {
    if (-not $Out) { $Out = Join-Path $above 'VIctory-Launcher.exe' }
    $made = Join-Path $above 'target\launcher'
} else {
    if (-not $Out) { $Out = Join-Path $PSScriptRoot 'VIctory-Launcher.exe' }
    $made = $PSScriptRoot
}
New-Item -ItemType Directory -Force $made | Out-Null
$icon = Join-Path $made 'launcher.ico'

function Get-Colour($text) { [Windows.Media.ColorConverter]::ConvertFromString($text) }
function New-Fade($stops) {
    $b = New-Object Windows.Media.LinearGradientBrush
    $b.StartPoint = New-Object Windows.Point 0, 0; $b.EndPoint = New-Object Windows.Point 0, 1
    for ($i = 0; $i -lt $stops.Count; $i += 2) { $b.GradientStops.Add((New-Object Windows.Media.GradientStop (Get-Colour $stops[$i]), $stops[$i + 1])) }
    $b.Freeze(); $b
}
# The symbol at `$size` pixels, as the bytes of a PNG.
function Get-Symbol([int]$size) {
    $visual = New-Object Windows.Media.DrawingVisual
    $d = $visual.RenderOpen()
    $u = $size / 256.0
    $sky = New-Fade @('#0b0726', 0, '#3a1466', 0.38, '#ab2f80', 0.68, '#ff8a3d', 1)
    $d.DrawRoundedRectangle($sky, $null, (New-Object Windows.Rect 0, 0, $size, $size), 52 * $u, 52 * $u)
    # The sun, cut into stripes towards the horizon.
    $sun = New-Fade @('#fff6a8', 0, '#ffc44f', 0.36, '#ff6f61', 0.7, '#ff3d9a', 1)
    $stripes = New-Object Windows.Media.GeometryGroup
    foreach ($band in @(40, 88), @(134, 13), @(153, 11), @(170, 9), @(185, 7)) {
        $stripes.Children.Add((New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect 0, ($band[0] * $u), $size, ($band[1] * $u))))
    }
    $d.PushClip($stripes)
    $d.DrawEllipse($sun, $null, (New-Object Windows.Point (128 * $u), (118 * $u)), 78 * $u, 78 * $u)
    $d.Pop()
    # The water under it, and what the sun leaves on it.
    $water = New-Fade @('#40166c', 0, '#120824', 1)
    $below = New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect 0, (198 * $u), $size, (58 * $u))
    $d.PushClip((New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect 0, 0, $size, $size), (52 * $u), (52 * $u)))
    $d.DrawGeometry($water, $null, $below)
    $glint = New-Object Windows.Media.SolidColorBrush (Get-Colour '#ffb27a')
    foreach ($line in @(206, 96), @(218, 64), @(230, 36)) {
        $d.DrawRoundedRectangle($glint, $null, (New-Object Windows.Rect ((128 - $line[1] / 2) * $u), ($line[0] * $u), ($line[1] * $u), (5 * $u)), 2.5 * $u, 2.5 * $u)
    }
    $d.Pop()
    $d.Close()
    $bitmap = New-Object Windows.Media.Imaging.RenderTargetBitmap $size, $size, 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
    $bitmap.Render($visual)
    $png = New-Object Windows.Media.Imaging.PngBitmapEncoder
    $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
    $stream = New-Object IO.MemoryStream
    $png.Save($stream)
    , $stream.ToArray()
}
# An .ico of several sizes, each a PNG (what Windows since Vista reads).
$sizes = 16, 24, 32, 48, 64, 256
$pictures = foreach ($size in $sizes) { , (Get-Symbol $size) }
$file = New-Object IO.MemoryStream
$w = New-Object IO.BinaryWriter $file
$w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]$sizes.Count)
$at = 6 + 16 * $sizes.Count
for ($i = 0; $i -lt $sizes.Count; $i++) {
    $edge = if ($sizes[$i] -ge 256) { 0 } else { $sizes[$i] }
    $w.Write([byte]$edge); $w.Write([byte]$edge); $w.Write([byte]0); $w.Write([byte]0)
    $w.Write([uint16]1); $w.Write([uint16]32); $w.Write([uint32]$pictures[$i].Length); $w.Write([uint32]$at)
    $at += $pictures[$i].Length
}
foreach ($picture in $pictures) { $w.Write($picture) }
$w.Flush()
[IO.File]::WriteAllBytes($icon, $file.ToArray())

$compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path -LiteralPath $compiler)) { throw "The C# compiler of the .NET Framework was not found: $compiler" }
$engine = [psobject].Assembly.Location
# What the program says of itself (its file's properties): its name, what it is for and the
# launcher's version, read from launcher.ps1. A program file that says nothing of itself is what
# some scanners take for a reason to warn. Nothing of who built it is written into it.
$version = '0.0.0'
$script = Join-Path $PSScriptRoot 'launcher.ps1'
# (Wherever in the file that line stands: what is written above it grows with every release.)
$said = if (Test-Path -LiteralPath $script) { Select-String -LiteralPath $script -Pattern "^\`$launcherVersion = '(\d+\.\d+\.\d+)'" -CaseSensitive | Select-Object -First 1 }
if ($said) { $version = $said.Matches[0].Groups[1].Value }
$about = Join-Path $made 'launcher-about.cs'
@"
using System.Reflection;
[assembly: AssemblyTitle("VIctory Launcher")]
[assembly: AssemblyProduct("VIctory Launcher")]
[assembly: AssemblyDescription("Runs launcher.ps1 beside it in a window of its own: prepares and starts a title with a VIctory runtime. Source: launcher-host.cs, built by build.ps1.")]
[assembly: AssemblyCopyright("GPL-3.0-or-later")]
[assembly: AssemblyVersion("$version.0")]
[assembly: AssemblyFileVersion("$version.0")]
[assembly: AssemblyInformationalVersion("$version")]
"@ | Set-Content -LiteralPath $about -Encoding utf8
try {
    & $compiler /nologo /target:winexe /platform:x64 /optimize+ "/out:$Out" "/win32icon:$icon" "/reference:$engine" (Join-Path $PSScriptRoot 'launcher-host.cs') $about
    if ($LASTEXITCODE -ne 0) { throw "The compiler ended with $LASTEXITCODE" }
} finally { Remove-Item -LiteralPath $about -ErrorAction SilentlyContinue }
"built $Out ($((Get-Item -LiteralPath $Out).Length) bytes, version $version), symbol $icon"
