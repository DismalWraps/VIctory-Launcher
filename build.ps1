# Builds VIctory-Launcher.exe: the program that runs launcher.ps1 in itself (launcher-host.cs),
# with a symbol drawn here. Needs nothing but Windows: the C# compiler of the .NET Framework and
# Windows PowerShell's own engine, which both come with it.
#   powershell -ExecutionPolicy Bypass -File build.ps1
# Where this file lies in a fork's scripts\ (there it is scripts\build-launcher.ps1), the program
# is written to the fork's folder and the symbol to target\launcher\; where the launcher is a
# folder of its own, both are written beside this file.
# The symbol (a sun that sets, striped, on a dusk sky, and the letters VI in front of it) is drawn
# from shapes, gradients and Windows' own Segoe UI, as the launcher's backdrop is: no artwork or
# logo of anyone's. The launcher finds it for its window
# when it is started without the program.
#
# The Palmline edition (the same launcher, for the Palmline package alone):
#   powershell -ExecutionPolicy Bypass -File build.ps1 -Edition palmline -Icon <file.ico> -Out <folder>
# writes <folder>\Palmline-Launcher\ (Palmline-Launcher.exe with the symbol given, that symbol as
# launcher.ico, the launcher's scripts, launcher.cmd, checksums\, LICENSE, THIRD-PARTY-NOTICES.md
# and launcher-edition.txt, which makes the launcher the edition) and
# <folder>\Palmline-Launcher-<version>.zip with that folder in it. No symbol is drawn for it, and
# nothing is written beside this file.
param([string]$Out = '', [string]$Edition = '', [string]$Icon = '')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

$above = Split-Path $PSScriptRoot
if ($Edition) {
    if ($Edition -ne 'palmline') { throw "There is no edition '$Edition' (there is: palmline)." }
    if (-not $Icon) { throw '-Edition palmline needs -Icon <file.ico>: the symbol of the edition.' }
    if (-not $Out) { throw '-Edition palmline needs -Out <folder>: where its folder and its zip are written.' }
    $Icon = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Icon)
    if (-not (Test-Path -LiteralPath $Icon -PathType Leaf)) { throw "The symbol was not found: $Icon" }
    $head = [IO.File]::ReadAllBytes($Icon)
    if ([IO.Path]::GetExtension($Icon) -ne '.ico' -or $head.Length -lt 6 -or $head[0] -ne 0 -or $head[1] -ne 0 -or $head[2] -ne 1 -or $head[3] -ne 0) { throw "That is no .ico file: $Icon" }
    $into = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Out).TrimEnd('\')
    $made = Join-Path $into 'Palmline-Launcher'
    # (Not into the source: what is built there is no part of it.)
    if ("$made\".StartsWith("$($PSScriptRoot.TrimEnd('\'))\", [StringComparison]::OrdinalIgnoreCase)) { throw "-Out lies in the launcher's source: $into" }
    if (Test-Path -LiteralPath $made) {
        if (-not (Test-Path -LiteralPath (Join-Path $made 'launcher-edition.txt'))) { throw "$made is there and is no edition built before: it is left as it is." }
        Remove-Item -LiteralPath $made -Recurse -Force
    }
    New-Item -ItemType Directory -Force $made | Out-Null
    foreach ($f in @(Get-ChildItem -LiteralPath $PSScriptRoot -File | Where-Object { $_.Name -like 'launcher*.ps1' -or $_.Name -in 'launcher.cmd', 'LICENSE', 'THIRD-PARTY-NOTICES.md' })) { Copy-Item -LiteralPath $f.FullName -Destination $made }
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'checksums') -Destination $made -Recurse
    [IO.File]::WriteAllText((Join-Path $made 'launcher-edition.txt'), "palmline`r`n")
    Copy-Item -LiteralPath $Icon -Destination (Join-Path $made 'launcher.ico')
    $Out = Join-Path $made 'Palmline-Launcher.exe'
    $icon = $Icon
} elseif ((Split-Path $PSScriptRoot -Leaf) -eq 'scripts' -and (Test-Path -LiteralPath (Join-Path $above 'Cargo.toml'))) {
    if (-not $Out) { $Out = Join-Path $above 'VIctory-Launcher.exe' }
    $made = Join-Path $above 'target\launcher'
} else {
    if (-not $Out) { $Out = Join-Path $PSScriptRoot 'VIctory-Launcher.exe' }
    $made = $PSScriptRoot
}
New-Item -ItemType Directory -Force $made | Out-Null
if (-not $Edition) { $icon = Join-Path $made 'launcher.ico' }

function Get-Colour($text) { [Windows.Media.ColorConverter]::ConvertFromString($text) }
function New-Fade($stops) {
    $b = New-Object Windows.Media.LinearGradientBrush
    $b.StartPoint = New-Object Windows.Point 0, 0; $b.EndPoint = New-Object Windows.Point 0, 1
    for ($i = 0; $i -lt $stops.Count; $i += 2) { $b.GradientStops.Add((New-Object Windows.Media.GradientStop (Get-Colour $stops[$i]), $stops[$i + 1])) }
    $b.Freeze(); $b
}
# The letters VI in Segoe UI Black as a shape, fitted into the box `$x`, `$y`, `$w`, `$h`.
function Get-Letters($x, $y, $w, $h) {
    $face = New-Object Windows.Media.Typeface (New-Object Windows.Media.FontFamily 'Segoe UI'), ([Windows.FontStyles]::Normal), ([Windows.FontWeights]::Black), ([Windows.FontStretches]::Normal)
    $text = New-Object Windows.Media.FormattedText 'VI', ([Globalization.CultureInfo]::InvariantCulture), ([Windows.FlowDirection]::LeftToRight), $face, 100.0, ([Windows.Media.Brushes]::White)
    $shape = $text.BuildGeometry((New-Object Windows.Point 0, 0))
    $at = $shape.Bounds
    $scale = [math]::Min($w / $at.Width, $h / $at.Height)
    $move = New-Object Windows.Media.TransformGroup
    $move.Children.Add((New-Object Windows.Media.TranslateTransform (-$at.X), (-$at.Y)))
    $move.Children.Add((New-Object Windows.Media.ScaleTransform $scale, $scale))
    $move.Children.Add((New-Object Windows.Media.TranslateTransform ($x + ($w - $at.Width * $scale) / 2), ($y + $h - $at.Height * $scale)))
    $shape = $shape.Clone(); $shape.Transform = $move
    $shape.GetFlattenedPathGeometry()
}
# The symbol at `$size` pixels, as the bytes of a PNG: the launcher's striped sun on a dusk sky,
# and in front of it, low over the stripes, the letters VI with a dark outline and a pink glow.
function Get-Symbol([int]$size) {
    $visual = New-Object Windows.Media.DrawingVisual
    $d = $visual.RenderOpen()
    $u = $size / 256.0
    $square = New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect 0, 0, $size, $size), (52 * $u), (52 * $u)
    $d.PushClip($square)
    $sky = New-Fade @('#0b0726', 0, '#26104f', 0.4, '#4f1a78', 0.75, '#7a2489', 1)
    $d.DrawRectangle($sky, $null, (New-Object Windows.Rect 0, 0, $size, $size))
    # The sun, cut into stripes that thin towards the horizon.
    $sun = New-Fade @('#fff6a8', 0, '#ffc44f', 0.36, '#ff6f61', 0.7, '#ff3d9a', 1)
    $stripes = New-Object Windows.Media.GeometryGroup
    foreach ($band in @(0, 104), @(110, 10), @(125, 8), @(138, 7), @(150, 5), @(160, 4), @(169, 3)) {
        $stripes.Children.Add((New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect 0, ($band[0] * $u), $size, ($band[1] * $u))))
    }
    $d.PushClip($stripes)
    $d.DrawEllipse($sun, $null, (New-Object Windows.Point (128 * $u), (104 * $u)), 84 * $u, 84 * $u)
    $d.Pop()
    # The letters: a pink glow of wider strokes that fade outwards, a deep purple outline, and the
    # letters themselves white to pale pink.
    $letters = Get-Letters (48 * $u) (118 * $u) (160 * $u) (114 * $u)
    foreach ($glow in @(40, 0.08), @(30, 0.13), @(22, 0.2)) {
        $pen = New-Object Windows.Media.Pen (New-Object Windows.Media.SolidColorBrush (Get-Colour '#ff3d9a')), ($glow[0] * $u)
        $pen.LineJoin = 'Round'
        $d.PushOpacity($glow[1]); $d.DrawGeometry($null, $pen, $letters); $d.Pop()
    }
    $edge = New-Object Windows.Media.Pen (New-Object Windows.Media.SolidColorBrush (Get-Colour '#140a2e')), ([math]::Max(1.6, 13 * $u))
    $edge.LineJoin = 'Round'
    $d.DrawGeometry($null, $edge, $letters)
    $d.DrawGeometry((New-Fade @('#ffffff', 0, '#ffe4f2', 0.5, '#ffc8e4', 1)), $null, $letters)
    $d.Pop()
    # The border (a whole pixel at least, inside the square).
    $t = [math]::Max(1.0, 8 * $u)
    $rim = New-Object Windows.Media.Pen (New-Object Windows.Media.SolidColorBrush (Get-Colour '#4a2f7a')), $t
    $d.DrawRoundedRectangle($null, $rim, (New-Object Windows.Rect ($t / 2), ($t / 2), ($size - $t), ($size - $t)), (52 * $u - $t / 2), (52 * $u - $t / 2))
    $d.Close()
    $bitmap = New-Object Windows.Media.Imaging.RenderTargetBitmap $size, $size, 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
    $bitmap.Render($visual)
    $png = New-Object Windows.Media.Imaging.PngBitmapEncoder
    $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
    $stream = New-Object IO.MemoryStream
    $png.Save($stream)
    , $stream.ToArray()
}
# An .ico of several sizes, each a PNG (what Windows since Vista reads). (The edition brings its own.)
if (-not $Edition) {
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
}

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
$name = 'VIctory Launcher'; $runtime = 'a VIctory runtime'; $define = @()
if ($Edition) { $name = 'Palmline Launcher'; $runtime = 'Palmline'; $define = @('/define:PALMLINE') }
@"
using System.Reflection;
[assembly: AssemblyTitle("$name")]
[assembly: AssemblyProduct("$name")]
[assembly: AssemblyDescription("Runs launcher.ps1 beside it in a window of its own: prepares and starts a title with $runtime. Source: launcher-host.cs, built by build.ps1.")]
[assembly: AssemblyCopyright("GPL-3.0-or-later")]
[assembly: AssemblyVersion("$version.0")]
[assembly: AssemblyFileVersion("$version.0")]
[assembly: AssemblyInformationalVersion("$version")]
"@ | Set-Content -LiteralPath $about -Encoding utf8
try {
    & $compiler /nologo /target:winexe /platform:x64 /optimize+ @define "/out:$Out" "/win32icon:$icon" "/reference:$engine" (Join-Path $PSScriptRoot 'launcher-host.cs') $about
    if ($LASTEXITCODE -ne 0) { throw "The compiler ended with $LASTEXITCODE" }
} finally { Remove-Item -LiteralPath $about -ErrorAction SilentlyContinue }
"built $Out ($((Get-Item -LiteralPath $Out).Length) bytes, version $version), symbol $icon"
if ($Edition) {
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    $zip = Join-Path $into "Palmline-Launcher-$version.zip"
    if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
    # (Entry by entry, with / between the folders, as every unpacker reads them.)
    $archive = [IO.Compression.ZipFile]::Open($zip, [IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($f in @(Get-ChildItem -LiteralPath $made -Recurse -File)) {
            $entry = 'Palmline-Launcher/' + $f.FullName.Substring($made.Length + 1).Replace('\', '/')
            $null = [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $f.FullName, $entry, [IO.Compression.CompressionLevel]::Optimal)
        }
    } finally { $archive.Dispose() }
    "built $zip ($((Get-Item -LiteralPath $zip).Length) bytes)"
    foreach ($f in $Out, $zip) { "SHA-256 $((Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash.ToLowerInvariant())  $(Split-Path $f -Leaf)" }
}
