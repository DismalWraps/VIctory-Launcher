# The swap of a Palmline package, run by the Palmline Launcher once it has closed (launcher-edition.ps1
# copies this file into the update folder of what the launcher keeps and starts it from there: the
# package's own folder is renamed, so nothing may run from inside it). Not read into the launcher.
#
# It waits until neither the launcher (-LauncherPid) nor a palmline.exe or Palmline-Launcher.exe
# from inside the package runs (ten minutes at most), then:
#   the update:    <pkg> becomes <pkg>.old-<OldVersion> and <pkg>.new becomes <pkg>;
#   -Back -Old X:  <pkg> becomes <pkg>.new and the folder X beside it becomes <pkg>.
# A rename that fails is tried again for a while (a virus scanner may hold a file open); where the
# second one fails, the first is undone. Nothing is deleted. Then the launcher in -Launch is
# started again (Palmline-Launcher.exe there, else launcher.cmd). What it did is written to
# swap.log beside this file.
param([Parameter(Mandatory = $true)][string]$Package, [string]$OldVersion = '', [int]$LauncherPid = 0, [string]$Launch = '', [switch]$Back, [string]$Old = '')
$log = Join-Path $PSScriptRoot 'swap.log'
function Write-SwapLine($text) { try { Add-Content -LiteralPath $log -Value ('{0}  {1}' -f (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'), $text) } catch { } }
function Test-SwapInside($file, $folder) { "$file" -and "$file".StartsWith("$folder\", [StringComparison]::OrdinalIgnoreCase) }
# One folder renamed: tried again for half a minute. Whether it was.
function Move-SwapFolder($from, $to) {
    for ($i = 0; $i -lt 60; $i++) {
        try { [IO.Directory]::Move($from, $to); Write-SwapLine "renamed $from -> $to"; return $true } catch { $why = $_.Exception.Message }
        Start-Sleep -Milliseconds 500
    }
    Write-SwapLine "could not rename $from -> $($to): $why"
    $false
}
$pkg = [IO.Path]::GetFullPath($Package).TrimEnd('\')
$parent = Split-Path $pkg; $leaf = Split-Path $pkg -Leaf
$new = "$pkg.new"
Write-SwapLine "$(if ($Back) { 'back' } else { 'update' }) of $pkg"

# Wait for the launcher and for what runs from inside the package.
$until = (Get-Date).AddMinutes(10)
while ($true) {
    $busy = @()
    if ($LauncherPid -and (Get-Process -Id $LauncherPid -ErrorAction SilentlyContinue)) { $busy += "launcher $LauncherPid" }
    foreach ($p in @(Get-Process -Name 'palmline', 'Palmline-Launcher' -ErrorAction SilentlyContinue)) { $path = ''; try { $path = $p.Path } catch { }; if (Test-SwapInside $path $pkg) { $busy += "$($p.Name) $($p.Id)" } }
    if (-not $busy.Count) { break }
    if ((Get-Date) -gt $until) { Write-SwapLine "still running after ten minutes: $($busy -join ', '); nothing changed"; exit 3 }
    Start-Sleep -Milliseconds 500
}

if ($Back) {
    $from = Join-Path $parent $Old
    if (-not $Old -or $Old.Contains('\') -or -not $Old.StartsWith("$leaf.old-", [StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $from -PathType Container)) { Write-SwapLine "no previous version $Old; nothing changed"; exit 2 }
    if (Test-Path -LiteralPath $new) { Write-SwapLine "$new is there already; nothing changed"; exit 5 }
    if (-not (Move-SwapFolder $pkg $new)) { exit 4 }
    if (-not (Move-SwapFolder $from $pkg)) { [void](Move-SwapFolder $new $pkg); exit 4 }
} else {
    if (-not (Test-Path -LiteralPath $new -PathType Container)) { Write-SwapLine "$new is missing; nothing changed"; exit 2 }
    $name = if ($OldVersion -match '^\d+(\.\d+)*$') { "$leaf.old-$OldVersion" } else { "$leaf.old-unknown" }
    $aside = Join-Path $parent $name
    $n = 2
    while (Test-Path -LiteralPath $aside) { $aside = Join-Path $parent "$name-$n"; $n++ }
    if (-not (Move-SwapFolder $pkg $aside)) { exit 4 }
    if (-not (Move-SwapFolder $new $pkg)) { [void](Move-SwapFolder $aside $pkg); exit 4 }
}

# The launcher again, from where it lies now.
if ($Launch) {
    $exe = Join-Path $Launch 'Palmline-Launcher.exe'; $cmd = Join-Path $Launch 'launcher.cmd'
    try {
        if (Test-Path -LiteralPath $exe -PathType Leaf) { Start-Process -FilePath $exe -WorkingDirectory $Launch; Write-SwapLine "started $exe" }
        elseif (Test-Path -LiteralPath $cmd -PathType Leaf) { Start-Process -FilePath $cmd -WorkingDirectory $Launch -WindowStyle Hidden; Write-SwapLine "started $cmd" }
        else { Write-SwapLine "no launcher in $Launch to start" }
    } catch { Write-SwapLine "could not start the launcher: $($_.Exception.Message)" }
}
exit 0
