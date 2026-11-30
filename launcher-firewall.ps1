# Keeps one program off the network with Windows Firewall, or lets it on again. Run by the
# launcher when a button with a fork's settings is pressed ("Block network access", "Remove the
# block"), with an administrator's rights, which Windows asks for then; it can be run by hand
# from an administrator's PowerShell as well:
#   powershell -ExecutionPolicy Bypass -File launcher-firewall.ps1 -Exe D:\forks\some-fork\target\release\victory.exe
#   powershell -ExecutionPolicy Bypass -File launcher-firewall.ps1 -Exe D:\forks\some-fork\target\release\victory.exe -Remove
#
# What it does: it removes the rules it made before for this very file (those whose names begin
# with "VIctory-Launcher block" AND whose program is this path, compared without regard to
# case; no other rule is touched, whatever its name), and, unless -Remove is given, makes two
# new ones that block the file in every profile: "VIctory-Launcher block out" for outgoing and
# "VIctory-Launcher block in" for incoming connections.
# The rules name one file by its whole path. A build in another folder, or a program of another
# name, is not blocked by them. A fork that fetches files of its own while it runs is cut off
# from them. Windows Firewall has to be on for the rules to do anything.
# It ends with 0 when that is done, with 2 where it has no administrator's rights, with 3 where
# the path is not a program's whole path, and with 1 where Windows refused something.
# The launcher does not name this file to the PowerShell it starts with those rights: it reads
# the file once, takes it only if it is still the file it found at its own start (by its
# SHA-256), and passes the text itself in the command line (launcher.ps1, Start-NetChange). So
# everything here has to work as a block that is given -Exe and -Remove: nothing in it asks
# where it lies. The firewall's commands are taken from Windows' own modules and from nowhere
# else (PSModulePath is set to them below), so that nothing a user's folder holds is loaded
# with an administrator's rights.
# (It follows Set-WhiplashContainment.ps1 of the Whiplash Launcher, (c) 2026 JordanFromIT, MIT:
# see THIRD-PARTY-NOTICES.md.)
param([Parameter(Mandatory = $true)][string]$Exe, [switch]$Remove)
$ErrorActionPreference = 'Stop'
# (Only the modules that come with Windows PowerShell itself: not those in the user's own folders.)
$env:PSModulePath = Join-Path $PSHOME 'Modules'
# (What the launcher knows its rules by: launcher.ps1 has the same words.)
$prefix = 'VIctory-Launcher block'

# Whether a rule is one of this script's for the file `$exe`: by the beginning of its name and
# by the program it names, both.
function Test-OwnRule([string]$name, [string]$program, [string]$exe) {
    if (-not $program -or -not $exe) { return $false }
    ($name -eq $prefix -or $name.StartsWith("$prefix ", [StringComparison]::OrdinalIgnoreCase)) -and [string]::Equals([Environment]::ExpandEnvironmentVariables($program), $exe, [StringComparison]::OrdinalIgnoreCase)
}
# The rules there are of this script's for `$exe`.
function Get-OwnRules([string]$exe) {
    @(Get-NetFirewallRule -DisplayName "$prefix*" -ErrorAction SilentlyContinue | Where-Object {
            $filter = $_ | Get-NetFirewallApplicationFilter -ErrorAction SilentlyContinue
            Test-OwnRule "$($_.DisplayName)" "$($filter.Program)" $exe
        })
}

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not (New-Object Security.Principal.WindowsPrincipal $identity).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    [Console]::Error.WriteLine('Not done: the firewall''s rules can only be changed with an administrator''s rights.')
    exit 2
}
# (A whole path on a drive or a share, to a program: nothing else can be a rule's program here.)
if ($Exe -notmatch '^(?:[A-Za-z]:\\|\\\\)[^<>"|?*\x00-\x1F]+\.exe$' -or $Exe.Contains('\..\')) {
    [Console]::Error.WriteLine("Not done: '$Exe' is not the whole path of a program.")
    exit 3
}
try {
    $Exe = [IO.Path]::GetFullPath($Exe)
    # (A rule for a file that is not there would block nothing; an old one is removed all the same.)
    if (-not $Remove -and -not [IO.File]::Exists($Exe)) {
        [Console]::Error.WriteLine("Not done: there is no file $Exe.")
        exit 3
    }
    foreach ($rule in Get-OwnRules $Exe) { Remove-NetFirewallRule -InputObject $rule }
    if ($Remove) { "Removed: this launcher's rules for $Exe." }
    else {
        $about = "Made by VIctory Launcher when asked to: keeps this one program off the network. Removed again in the launcher (Forks, Settings) or here."
        $null = New-NetFirewallRule -DisplayName "$prefix out" -Description $about -Direction Outbound -Program $Exe -Action Block -Profile Any
        $null = New-NetFirewallRule -DisplayName "$prefix in" -Description $about -Direction Inbound -Program $Exe -Action Block -Profile Any
        "Blocked, in and out, in every profile: $Exe"
    }
    foreach ($one in Get-NetFirewallProfile) { "Windows Firewall, profile $($one.Name): $(if ("$($one.Enabled)" -eq 'True') { 'on' } else { 'off' })" }
    exit 0
} catch {
    [Console]::Error.WriteLine("Not done: $($_.Exception.Message)")
    exit 1
}
