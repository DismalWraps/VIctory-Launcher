# The Mods tab's entry for VISF, a third-party mod by fxceless (https://github.com/fxceless/VISF,
# GPL-3.0-or-later) for adults only. Read into launcher.ps1 after launcher-mods.ps1 (it uses that
# file's functions and the window's texts, questions and timer; it is not run by itself).
#
# Nothing of VISF comes with the launcher or with Palmline's package. The entry is shown only where
# the Palmline program chosen starts mods of the BBC mod ABI (its file names PALMLINE_BBC_MODS and
# bbc_mod_init; docs/modding.md of Palmline, "Mods of the BBC mod ABI"), or where VISF is
# installed already (so it can be taken out again). It is not installed until asked:
#   - "Install" asks first: the content is for adults only, the player confirms being of age, and
#     the DLL is native code of a third party with full access to the PC, not checked by us. Only
#     after yes is the release zip fetched from the author's own GitHub release, at the tag written
#     down here, and kept only if its size and SHA-256 are the ones written down (and the DLL in it
#     too). Its bin\bbc_mods.dll goes to mods\bbc_mods.dll, its mods\intimacy\packs\ to
#     mods\bbc\intimacy\packs\; its xinput1_4.dll and everything else for bin\ is left out. The
#     DLL's SHA-256 is written into mods\legacy-confirmed.toml (the answer is the confirmation).
#     What was installed is written down in mods\bbc\launcher-install.toml.
#   - "Enable in game" writes intimacy.enabled = 1 or 0 into mods\bbc\mods.ini, the file the mod
#     reads its switches from (its own settings menu does not appear under Palmline yet). An
#     install writes it on where the file does not set it yet; a 0 set before stays. A file that
#     does not set it counts as on (Palmline turns the mod on then).
#   - "Phone app pictures and texture patch" (off unless chosen, after a question of its own):
#     the author's two patch programs from the same release, size and SHA-256 written down, each
#     run once and only as `--patch-copy <game's file> <copy>`: they read the game's file and write
#     a changed copy to mods\G\data\ttdb\ui\ttdb_ui.ttpf and mods\G\data\ttdb\peds\ttdb_peds_1_3.ttpf,
#     which Palmline's file overrides read in place of the game's. The game's folder is not
#     written to. Off removes the two copies.
#   - "Uninstall" takes out exactly what was installed: the DLL (where it is still that file),
#     mods\bbc\, the two copies, the DLL's block in legacy-confirmed.toml, and the folders that are
#     empty then; nothing else.
#   - A later launcher that writes down another tag offers "Update" with the same question.
# Downloads and patching run beside the window (the timer); everything is staged in
# mods\.install\<id>\ first and that folder goes afterwards.

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            visfName = 'VISF (18+): Mod eines Dritten, von {0}'
            visfNone = 'Nicht installiert. Wird auf Wunsch aus dem Release {0} des Autors auf GitHub geladen; nichts davon liegt dem Launcher oder dem Paket bei. Nur für Erwachsene.'
            visfHave = 'Installiert: {0}.'
            visfOld = 'Installiert: {0}. Dieser Launcher bietet {1} an.'
            visfOff = 'Die DLL liegt in mods\.disabled\ und wird nicht geladen (in der Liste unten wieder einschalten).'
            visfGone = 'Die DLL fehlt im Mods-Ordner; „Aktualisieren“ oder „Installieren“ legt sie wieder hin.'
            visfNoAbi = 'Diese Palmline-Version startet Mods dieser Art nicht. VISF bleibt installiert, tut aber nichts.'
            visfPicsHave = 'Texturkopien vorhanden (mods\G\).'
            visfInstall = 'Installieren …'; visfUpdate = 'Auf {0} aktualisieren …'; visfRemove = 'Deinstallieren …'; visfPage = 'Seite des Autors'
            visfInstallTip = 'Fragt zuerst nach deinem Alter und deiner Zustimmung. Lädt dann das Release-Zip des Autors von GitHub, prüft seine SHA-256 und legt die DLL und ihre Animationspakete in den Mods-Ordner des Pakets.'
            visfRemoveTip = 'Entfernt genau das, was hier installiert wurde: die DLL, mods\bbc\, die Texturkopien und ihren Eintrag in legacy-confirmed.toml.'
            visfPageTip = 'Öffnet {0} im Browser.'
            visfOn = 'Im Spiel einschalten'
            visfOnTag = 'Schreibt intimacy.enabled = 1 in mods\bbc\mods.ini (aus: 0). Nach der Installation an, außer es war vorher ausgeschaltet. Das Einstellungsmenü der Mod erscheint unter Palmline noch nicht; dies ist ihr Schalter. Gilt ab dem nächsten Start.'
            visfPics = 'Bilder der Handy-Apps und Textur-Patch (etwa 1,8 GB zusätzlich auf der Platte)'
            visfPicsTag = 'Führt die zwei Patch-Programme des Autors einmal aus, nur im Kopier-Modus: Sie lesen zwei Texturdateien des Spiels und schreiben geänderte Kopien in mods\G\ des Pakets. Der Ordner des Spiels wird nicht verändert. Aus entfernt die Kopien.'
            visfFetching = 'VISF: {0} wird geladen …'
            visfFetchingBar = 'VISF wird geladen'
            visfPatching = 'VISF: Texturkopie {0} wird geschrieben ({1}/{2}) …'
            visfPatchingBar = 'VISF: Texturkopien'
            visfInstalled = 'VISF {0} installiert und im Spiel eingeschaltet („Im Spiel einschalten“); gilt ab dem nächsten Start.'
            visfInstalledOff = 'VISF {0} installiert. Im Spiel bleibt die Mod aus, wie vorher eingestellt („Im Spiel einschalten“).'
            visfUpdated = 'VISF auf {0} aktualisiert.'
            visfAside = 'Eine bbc_mods.dll, die schon da war, wurde nach {0} verschoben (nicht gelöscht).'
            visfFailed = 'VISF wurde nicht installiert: {0}'
            visfBadSize = '{0}: {1} Bytes statt {2}. Nichts davon wurde behalten.'
            visfBadSha = '{0}: SHA-256 {1} ist nicht die festgehaltene ({2}). Nichts davon wurde behalten.'
            visfBadZip = 'Das Zip hat einen Eintrag mit „..“, einem absoluten Pfad oder einem Laufwerksbuchstaben ({0}); nichts wurde entpackt.'
            visfNoDll = 'Im Zip fehlt {0}.'
            visfRemoved = 'VISF entfernt: {0}.'
            visfLeft = '{0} wurde gelassen: Es ist nicht die hier installierte Datei (andere SHA-256).'
            visfIni = 'intimacy.enabled = {0} in {1} geschrieben. Gilt ab dem nächsten Start.'
            visfPicsDone = 'Texturkopien geschrieben ({0:n2} GB in mods\G\).'
            visfPicsGone = 'Texturkopien entfernt.'
            visfPicsFailed = 'Texturkopien nicht geschrieben: {0}'
            visfNoGame = 'Kein Spielordner gewählt (Seite Spielen); die Kopien werden aus seinen Dateien gemacht.'
            visfNoSource = 'Die Datei des Spiels fehlt: {0}'
            visfNoSpace = 'Zu wenig Platz auf {0}: {1:n2} GB nötig, {2:n2} GB frei.'
            visfToolFailed = '{0} endete mit {1}: {2}'
            visfToolSlow = '{0} hat nach {1} Minuten nicht geendet und wurde beendet.'
            visfBusy = 'VISF: Es läuft schon etwas; bitte warten.'
            askVisfTitle = 'VISF (18+) installieren?'
            askVisfUpdateTitle = 'VISF auf {0} aktualisieren?'
            askVisf = 'NUR FÜR ERWACHSENE.{0}VISF enthält sexuelle Inhalte und ist nur für Erwachsene gedacht. Installiere es nur, wenn du mindestens 18 Jahre alt bist (oder in deinem Land volljährig).{0}{0}Es ist eine Mod eines Dritten ({1}, Lizenz {2}): {3}{0}Die DLL der Mod ist nativer Code und läuft mit vollem Zugriff auf diesen PC, so wie das Spiel. Sie ist nicht von uns und von uns nicht geprüft.{0}{0}Was geschieht: {4} ({5:n1} MB) wird aus dem Release {6} des Autors geladen und mit seiner SHA-256 verglichen. bbc_mods.dll kommt nach {7}, die Animationspakete nach {8}. In den Ordner des Spiels kommt nichts, xinput1_4.dll wird weggelassen. Die SHA-256 der DLL wird in legacy-confirmed.toml eingetragen: Dein Ja ist die Bestätigung dieser Datei.'
            askVisfYes = 'Ich bin volljährig: installieren'
            askVisfPicsTitle = 'Texturkopien schreiben?'
            askVisfPics = 'Die zwei Patch-Programme des Autors ({0:n1} MB) werden aus dem Release {1} geladen und mit ihren SHA-256 verglichen. Dann läuft jedes einmal mit --patch-copy: Es liest eine Datei des Spiels und schreibt eine geänderte Kopie in den Mods-Ordner des Pakets:{2}{3}{2}{2}Es sind native Programme eines Dritten, von uns nicht geprüft. Der Ordner des Spiels wird nicht verändert. Nötig sind etwa {4:n2} GB auf {5} ({6:n2} GB frei).'
            askVisfPicsYes = 'Kopien schreiben'
            askVisfRemoveTitle = 'VISF deinstallieren?'
            askVisfRemove = 'Entfernt wird genau das, was der Launcher installiert hat:{0}{1}{0}{0}Sonst wird nichts geändert.'
            askVisfRemoveYes = 'Deinstallieren'
        }
        en = @{
            visfName = 'VISF (18+): third-party mod by {0}'
            visfNone = 'Not installed. Fetched only when asked, from the author''s own release {0} on GitHub; nothing of it comes with the launcher or the package. For adults only.'
            visfHave = 'Installed: {0}.'
            visfOld = 'Installed: {0}. This launcher offers {1}.'
            visfOff = 'The DLL lies in mods\.disabled\ and does not load (turn it on again in the list below).'
            visfGone = 'The DLL is missing from the mods folder; "Update" or "Install" puts it back.'
            visfNoAbi = 'This Palmline build does not start mods of this kind. VISF stays installed but does nothing.'
            visfPicsHave = 'Texture copies are there (mods\G\).'
            visfInstall = 'Install …'; visfUpdate = 'Update to {0} …'; visfRemove = 'Uninstall …'; visfPage = 'Author''s page'
            visfInstallTip = 'Asks for your age and your consent first. Then fetches the author''s release zip from GitHub, checks its SHA-256 and puts the DLL and its animation packs into the package''s mods folder.'
            visfRemoveTip = 'Removes exactly what was installed here: the DLL, mods\bbc\, the texture copies and its entry in legacy-confirmed.toml.'
            visfPageTip = 'Opens {0} in the browser.'
            visfOn = 'Enable in game'
            visfOnTag = 'Writes intimacy.enabled = 1 into mods\bbc\mods.ini (off: 0). On after the install, unless it was turned off before. The mod''s own settings menu does not appear under Palmline yet; this is its switch. Takes effect at the next start.'
            visfPics = 'Phone app pictures and texture patch (about 1.8 GB extra disk)'
            visfPicsTag = 'Runs the author''s two patch programs once, in their copy mode only: they read two texture files of the game and write changed copies into the package''s mods\G\. The game''s folder is not changed. Off removes the copies.'
            visfFetching = 'VISF: fetching {0} …'
            visfFetchingBar = 'Fetching VISF'
            visfPatching = 'VISF: writing the texture copy {0} ({1}/{2}) …'
            visfPatchingBar = 'VISF: texture copies'
            visfInstalled = 'VISF {0} installed and on in game ("Enable in game"); takes effect at the next start.'
            visfInstalledOff = 'VISF {0} installed. It stays off in game, as set before ("Enable in game").'
            visfUpdated = 'VISF updated to {0}.'
            visfAside = 'A bbc_mods.dll that was there already was moved to {0} (not deleted).'
            visfFailed = 'VISF was not installed: {0}'
            visfBadSize = '{0}: {1} bytes instead of {2}. Nothing of it was kept.'
            visfBadSha = '{0}: SHA-256 {1} is not the one written down ({2}). Nothing of it was kept.'
            visfBadZip = 'The zip has an entry with "..", an absolute path or a drive letter ({0}); nothing was unpacked.'
            visfNoDll = '{0} is missing from the zip.'
            visfRemoved = 'VISF removed: {0}.'
            visfLeft = '{0} was left: it is not the file installed here (another SHA-256).'
            visfIni = 'intimacy.enabled = {0} written to {1}. Takes effect at the next start.'
            visfPicsDone = 'Texture copies written ({0:n2} GB in mods\G\).'
            visfPicsGone = 'Texture copies removed.'
            visfPicsFailed = 'Texture copies not written: {0}'
            visfNoGame = 'No game folder is chosen (Play page); the copies are made from its files.'
            visfNoSource = 'The game''s file is missing: {0}'
            visfNoSpace = 'Not enough room on {0}: {1:n2} GB needed, {2:n2} GB free.'
            visfToolFailed = '{0} ended with {1}: {2}'
            visfToolSlow = '{0} had not ended after {1} minutes and was stopped.'
            visfBusy = 'VISF: something is under way already; please wait.'
            askVisfTitle = 'Install VISF (18+)?'
            askVisfUpdateTitle = 'Update VISF to {0}?'
            askVisf = 'FOR ADULTS ONLY.{0}VISF contains sexual content and is meant for adults only. Install it only if you are 18 or older (or of legal age in your country).{0}{0}It is a mod by a third party ({1}, licence {2}): {3}{0}Its DLL is native code and runs with full access to this PC, as the game does. It is not made or checked by us.{0}{0}What happens: {4} ({5:n1} MB) is fetched from the author''s release {6} and compared with its SHA-256. bbc_mods.dll goes to {7}, the animation packs to {8}. Nothing goes into the game''s folder, xinput1_4.dll is left out. The DLL''s SHA-256 is written into legacy-confirmed.toml: your yes is the confirmation of that file.'
            askVisfYes = 'I am of age: install'
            askVisfPicsTitle = 'Write the texture copies?'
            askVisfPics = 'The author''s two patch programs ({0:n1} MB) are fetched from the release {1} and compared with their SHA-256. Then each runs once with --patch-copy: it reads a file of the game and writes a changed copy into the package''s mods folder:{2}{3}{2}{2}They are native programs of a third party, not checked by us. The game''s folder is not changed. About {4:n2} GB are needed on {5} ({6:n2} GB free).'
            askVisfPicsYes = 'Write the copies'
            askVisfRemoveTitle = 'Uninstall VISF?'
            askVisfRemove = 'Exactly what the launcher installed is removed:{0}{1}{0}{0}Nothing else is changed.'
            askVisfRemoveYes = 'Uninstall'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}

# ---- What is written down ----
# The release the launcher offers: its tag, and each file with its size and SHA-256 (as GitHub
# publishes them for the release's files; the DLL's as it lies in the zip). A later launcher that
# writes down another tag offers the update.
$script:visfPin = @{
    tag = 'v0.1.10-wip'; author = 'fxceless'; licence = 'GPL-3.0-or-later'
    page = 'https://github.com/fxceless/VISF'
    release = 'https://github.com/fxceless/VISF/releases/tag/v0.1.10-wip'
    base = 'https://github.com/fxceless/VISF/releases/download/v0.1.10-wip/'
    zip = @{ name = 'VISF-v0.1.10-wip.zip'; size = 24272969; sha = '4d2a7c03ec5ddd837378d95b7977fe2e3aca027fde3e530703dea9249fc78f04' }
    dll = @{ entry = 'bin/bbc_mods.dll'; name = 'bbc_mods.dll'; size = 1357824; sha = '5790c71f5f821b32f9a8088e4bf1e01105d23e558cdabcc3a6fa7c69b9acbfcd' }
    packs = 'mods/intimacy/packs/'
    # (The patch programs, each with the game's file it reads and the copy it writes, below the mods folder.)
    tools = @(
        @{ name = 'Pester-UI-Patcher.exe'; size = 4357120; sha = 'fbf12dc8a2c2ba1130a7ac40885a185bb5c97fe7f0addefb7eeafeab968e3b22'; from = 'data\ttdb\ui\ttdb_ui.ttpf'; to = 'G\data\ttdb\ui\ttdb_ui.ttpf' }
        @{ name = 'Mandy-Areola-Patcher.exe'; size = 493568; sha = '5d337df2188b8600fdeddc22f4dfff10c1169ccf7c25aa086c8acb1f6e6c95de'; from = 'data\ttdb\peds\ttdb_peds_1_3.ttpf'; to = 'G\data\ttdb\peds\ttdb_peds_1_3.ttpf' }
    )
}
# (How long one patch program may run before it is stopped, in minutes.)
$script:visfToolMinutes = 15

# Whether a palmline.exe starts mods of the BBC mod ABI: its file names the switch of that start and
# the export it calls (looked at once for each file, date and size).
$script:modsBbc = @{}
function Test-ModsBbc($exe) {
    if (-not "$exe" -or -not (Test-Path -LiteralPath $exe -PathType Leaf)) { return $false }
    $item = Get-Item -LiteralPath $exe
    $key = "$exe|$($item.LastWriteTimeUtc.Ticks)|$($item.Length)"
    if (-not $script:modsBbc.ContainsKey($key)) {
        $found = $false
        try {
            $text = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($exe))
            $found = ($text.IndexOf('PALMLINE_BBC_MODS', [StringComparison]::Ordinal) -ge 0) -and ($text.IndexOf('bbc_mod_init', [StringComparison]::Ordinal) -ge 0)
        } catch { }
        $script:modsBbc[$key] = $found
    }
    [bool]$script:modsBbc[$key]
}

# ---- The files in the mods folder ----
function Get-VisfData($mods) { Join-Path $mods 'bbc' }
function Get-VisfRecordFile($mods) { Join-Path (Get-VisfData $mods) 'launcher-install.toml' }
# What the launcher wrote down of its install ($null where it installed nothing here):
# tag, dll, dllSha, packs (names), copies (paths below the mods folder), copiesBy (the programs' SHA-256).
function Read-VisfRecord($mods) {
    $file = Get-VisfRecordFile $mods
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { return $null }
    $text = Read-ModsFile $file
    $list = { param($key) @("$(Get-ModsBlockValue $text $key)".Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
    @{ tag = "$(Get-ModsBlockValue $text 'tag')"; dll = "$(Get-ModsBlockValue $text 'dll')"; dllSha = "$(Get-ModsBlockValue $text 'dll_sha256')".ToLowerInvariant()
        packs = @(& $list 'packs'); copies = @(& $list 'copies' | ForEach-Object { $_.Replace('/', '\') }); copiesBy = @(& $list 'copies_by') }
}
function Write-VisfRecord($mods, $r) {
    $q = { param($v) '"' + "$v".Replace('\', '/').Replace('"', '') + '"' }
    $text = "# Written by the launcher: what it installed here for VISF. Its ""Uninstall"" takes out exactly this.`nformat = 1`n" +
        "tag = $(& $q $r.tag)`ndll = $(& $q $r.dll)`ndll_sha256 = $(& $q $r.dllSha)`npacks = $(& $q (@($r.packs) -join ','))`n" +
        "copies = $(& $q (@($r.copies) -join ','))`ncopies_by = $(& $q (@($r.copiesBy) -join ','))`n"
    [void][IO.Directory]::CreateDirectory((Get-VisfData $mods))
    Write-ModsFile (Get-VisfRecordFile $mods) $text
}
# The mod's switch in mods\bbc\mods.ini (the mod's own format: `key = 1`, `;` and `#` begin a remark).
function Get-VisfIniFile($mods) { Join-Path (Get-VisfData $mods) 'mods.ini' }
# The switch as the file sets it ($null where it does not).
function Read-VisfEnabled($mods) {
    foreach ($line in ((Read-ModsFile (Get-VisfIniFile $mods)) -split "`r?`n")) {
        $l = $line.Trim()
        if ($l.StartsWith(';') -or $l.StartsWith('#')) { continue }
        $i = $l.IndexOf('=')
        if ($i -gt 0 -and $l.Substring(0, $i).Trim() -eq 'intimacy.enabled') { $v = $l.Substring($i + 1).Trim(); return ($v -eq '1' -or $v -ieq 'on' -or $v -ieq 'true') }
    }
    $null
}
# On unless the file says off: Palmline turns the mod on where the file does not set it.
function Get-VisfEnabled($mods) { $v = Read-VisfEnabled $mods; ($null -eq $v) -or [bool]$v }
# The line written (replacing the one there, or added); every other line stays as it is.
function Set-VisfEnabled($mods, [bool]$on) {
    $file = Get-VisfIniFile $mods
    $value = $(if ($on) { '1' } else { '0' })
    $text = Read-ModsFile $file
    $lines = New-Object Collections.Generic.List[string]
    $done = $false
    if ($text) {
        foreach ($line in ($text -split "`r?`n")) {
            $l = $line.Trim(); $i = $l.IndexOf('=')
            if (-not $done -and -not $l.StartsWith(';') -and -not $l.StartsWith('#') -and $i -gt 0 -and $l.Substring(0, $i).Trim() -eq 'intimacy.enabled') { $lines.Add("intimacy.enabled = $value"); $done = $true }
            else { $lines.Add($line) }
        }
        while ($lines.Count -and -not $lines[$lines.Count - 1]) { $lines.RemoveAt($lines.Count - 1) }
    } else { $lines.Add('; Mod Settings. 1 = on, 0 = off. Written by the game and by the launcher.') }
    if (-not $done) { $lines.Add("intimacy.enabled = $value") }
    [void][IO.Directory]::CreateDirectory((Get-VisfData $mods))
    Write-ModsFile $file (($lines -join "`n") + "`n")
    $file
}
# A legacy file's confirmation taken out of legacy-confirmed.toml by its SHA-256; the file goes
# where no confirmation is left in it. Whether there was one.
function Remove-ModsConfirmation($mods, $sha) {
    $file = Join-Path $mods 'legacy-confirmed.toml'
    $text = Read-ModsFile $file
    if (-not $text) { return $false }
    $parts = Split-ModsBlocks $text 'confirmed'
    $keep = @($parts.blocks | Where-Object { "$(Get-ModsBlockValue $_ 'sha256')".ToLowerInvariant() -ne "$sha".ToLowerInvariant() })
    if ($keep.Count -eq @($parts.blocks).Count) { return $false }
    if (-not $keep.Count) { Remove-Item -LiteralPath $file -Force; return $true }
    $out = $parts.head.TrimEnd() + "`n"
    foreach ($b in $keep) { $out += "`n$b`n" }
    Write-ModsFile $file $out
    $true
}
# The folders from `$dir` up to (not including) `$top` taken away while they are empty.
function Remove-VisfEmpty($dir, $top) {
    $d = "$dir"
    while ($d -and (Test-ModsInside $d $top) -and (Test-Path -LiteralPath $d -PathType Container) -and -not @([IO.Directory]::GetFileSystemEntries($d)).Count) {
        [IO.Directory]::Delete($d); $d = Split-Path $d
    }
}
# Where the DLL lies: in the mods folder, in its .disabled\, or '' where it is in neither.
function Find-VisfDll($mods, $name) {
    foreach ($p in (Join-Path $mods $name), (Join-Path (Join-Path $mods '.disabled') $name)) { if (Test-Path -LiteralPath $p -PathType Leaf) { return $p } }
    ''
}
# What the entry says: installed, which tag, the DLL turned off or gone, an update, the copies, the switch.
function Get-VisfState($t) {
    $r = Read-VisfRecord $t.mods
    $s = @{ installed = [bool]$r; record = $r; tag = ''; update = $false; dll = ''; off = $false; pictures = $false; enabled = $false }
    if (-not $r) { return $s }
    $s.tag = $r.tag
    $s.update = ($r.tag -ne $script:visfPin.tag)
    $s.dll = Find-VisfDll $t.mods $(if ($r.dll) { $r.dll } else { $script:visfPin.dll.name })
    $s.off = ($s.dll -and (Split-Path (Split-Path $s.dll) -Leaf) -eq '.disabled')
    $s.pictures = [bool]@($r.copies | Where-Object { Test-Path -LiteralPath (Join-Path $t.mods $_) -PathType Leaf }).Count
    $s.enabled = Get-VisfEnabled $t.mods
    $s
}

# ---- Installing and taking out ----
# The staging folder of one job: mods\.install\<id>\ (Remove-VisfStage takes it and an empty .install\ away).
function New-VisfStage($mods) {
    $stage = Join-Path (Join-Path $mods '.install') ('visf-' + [guid]::NewGuid().ToString('n'))
    [void][IO.Directory]::CreateDirectory($stage)
    $stage
}
function Remove-VisfStage($mods, $stage) {
    if ($stage -and (Test-Path -LiteralPath $stage) -and (Test-ModsInside $stage $mods)) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }
    if ($stage) { Remove-VisfEmpty (Split-Path $stage) $mods }
}
# '' where `$file` is the one written down (its size, then its SHA-256), else why not.
function Test-VisfFile($file, $want) {
    try {
        $size = (New-Object IO.FileInfo $file).Length
        if ($size -ne $want.size) { return T 'visfBadSize' @($want.name, $size, $want.size) }
        $has = Get-ModsHash $file
        if ($has -ne $want.sha) { return T 'visfBadSha' @($want.name, $has, $want.sha) }
        ''
    } catch { "$($_.Exception.Message)".Trim() }
}
# What is taken from the release zip, unpacked into `$stage`: the DLL (stage\bbc_mods.dll) and the
# packs (stage\packs\<pack>\...). Every entry's name is looked at first: one that would leave the
# folder refuses the whole zip. Returns @{ why; dll; packs (names); packsDir }.
function Expand-VisfZip($zip, $stage) {
    $res = @{ why = ''; dll = ''; packs = @(); packsDir = (Join-Path $stage 'packs') }
    $pin = $script:visfPin
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    try { $archive = [IO.Compression.ZipFile]::OpenRead($zip) } catch { $res.why = "$($_.Exception.Message)".Trim(); return $res }
    try {
        if ($archive.Entries.Count -gt 20000) { $res.why = T 'visfBadZip' @("$($archive.Entries.Count)"); return $res }
        $take = @(); $total = 0L
        foreach ($e in $archive.Entries) {
            if (-not (Test-ModsEntryName $e.FullName)) { $res.why = T 'visfBadZip' @($e.FullName); return $res }
            $n = $e.FullName.Replace('\', '/')
            if ($n -ceq $pin.dll.entry) { $take += @{ e = $e; to = (Join-Path $stage $pin.dll.name) }; $total += $e.Length; continue }
            if ($n.StartsWith($pin.packs, [StringComparison]::Ordinal) -and -not $n.EndsWith('/')) {
                $rest = $n.Substring($pin.packs.Length)
                $pack = $rest.Split('/')[0]
                if ($pack -notmatch '^[A-Za-z0-9][A-Za-z0-9._ -]*$' -or $rest -notmatch '/') { $res.why = T 'visfBadZip' @($e.FullName); return $res }
                $take += @{ e = $e; to = (Join-Path $res.packsDir $rest.Replace('/', '\')); pack = $pack }; $total += $e.Length
            }
        }
        if ($total -gt 1GB) { $res.why = T 'visfBadZip' @("$([math]::Round($total / 1MB)) MB"); return $res }
        if (-not @($take | Where-Object { -not $_.pack }).Count) { $res.why = T 'visfNoDll' @($pin.dll.entry); return $res }
        $root = (Get-ModsFull $stage) + '\'
        foreach ($x in $take) {
            $to = [IO.Path]::GetFullPath($x.to)
            if (-not $to.StartsWith($root, [StringComparison]::OrdinalIgnoreCase)) { $res.why = T 'visfBadZip' @($x.e.FullName); return $res }
            [void][IO.Directory]::CreateDirectory((Split-Path $to))
            [IO.Compression.ZipFileExtensions]::ExtractToFile($x.e, $to, $true)
        }
        $res.dll = Join-Path $stage $pin.dll.name
        $res.packs = @($take | Where-Object { $_.pack } | ForEach-Object { $_.pack } | Select-Object -Unique)
    } catch { $res.why = "$($_.Exception.Message)".Trim() }
    finally { $archive.Dispose() }
    if (-not $res.why) {
        $why = Test-VisfFile $res.dll $script:visfPin.dll
        if ($why) { $res.why = $why }
        elseif (Find-ModsLink $stage) { $res.why = T 'visfBadZip' @((Find-ModsLink $stage)) }
    }
    $res
}
# The checked release zip put in place. An install there before (by the record) is replaced: its DLL
# (where it is still that file), its packs, its confirmation; mods.ini, the keys and the copies stay.
# A bbc_mods.dll there that the launcher did not put there is moved into .disabled\, not deleted.
# The switch is written on where mods.ini does not set it; a 0 set before stays.
# Returns @{ ok; why; aside; update; on }.
function Install-VisfZip($t, $zip, $stage) {
    $res = @{ ok = $false; why = ''; aside = ''; update = $false; on = $true }
    $pin = $script:visfPin
    $x = Expand-VisfZip $zip (Join-Path $stage 'x')
    if ($x.why) { $res.why = $x.why; return $res }
    try {
        $old = Read-VisfRecord $t.mods
        $res.update = [bool]$old
        $name = $pin.dll.name
        $off = Join-Path $t.mods '.disabled'
        # (The new DLL goes where the old one was: into .disabled\ if the player had turned it off.)
        $into = $t.mods
        foreach ($p in (Join-Path $t.mods $name), (Join-Path $off $name)) {
            if (-not (Test-Path -LiteralPath $p -PathType Leaf)) { continue }
            $sha = Get-ModsHash $p
            $mine = ($sha -eq $pin.dll.sha) -or ($old -and $sha -eq $old.dllSha)
            if ($mine) { if ((Split-Path $p) -eq $off) { $into = $off }; Remove-Item -LiteralPath $p -Force; continue }
            if ((Split-Path $p) -eq $off) { continue }
            [void][IO.Directory]::CreateDirectory($off)
            $aside = Join-Path $off "$name.replaced-$((Get-Date).ToString('yyyyMMdd-HHmmss'))"; $k = 2
            while (Test-Path -LiteralPath $aside) { $aside = Join-Path $off "$name.replaced-$((Get-Date).ToString('yyyyMMdd-HHmmss'))-$k"; $k++ }
            [IO.File]::Move($p, $aside); $res.aside = $aside
        }
        if ($old -and $old.dllSha -and $old.dllSha -ne $pin.dll.sha) { [void](Remove-ModsConfirmation $t.mods $old.dllSha) }
        $packs = Join-Path (Get-VisfData $t.mods) 'intimacy\packs'
        [void][IO.Directory]::CreateDirectory($packs)
        foreach ($p in @(@($old.packs) + @($x.packs) | Where-Object { $_ } | Select-Object -Unique)) {
            $d = Join-Path $packs $p
            if ((Test-ModsInside $d $packs) -and (Test-Path -LiteralPath $d)) { Remove-Item -LiteralPath $d -Recurse -Force }
        }
        foreach ($p in $x.packs) { [IO.Directory]::Move((Join-Path $x.packsDir $p), (Join-Path $packs $p)) }
        [void][IO.Directory]::CreateDirectory($into)
        [IO.File]::Move($x.dll, (Join-Path $into $name))
        Add-ModsConfirmation $t.mods $name $pin.dll.sha
        $copies = @(); $by = @()
        if ($old) { $copies = @($old.copies); $by = @($old.copiesBy) }
        Write-VisfRecord $t.mods @{ tag = $pin.tag; dll = $name; dllSha = $pin.dll.sha; packs = $x.packs; copies = $copies; copiesBy = $by }
        $set = Read-VisfEnabled $t.mods
        if ($null -eq $set) { [void](Set-VisfEnabled $t.mods $true) } else { $res.on = [bool]$set }
        $res.ok = $true
    } catch { $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }; $res.why = "$($e.Message)".Trim() }
    $res
}
# The two copies taken away (those the record names, below the mods folder only), and the folders
# that are empty then. The record says no copies afterwards.
function Remove-VisfCopies($t) {
    $r = Read-VisfRecord $t.mods
    $gone = @()
    foreach ($c in @($(if ($r) { $r.copies } else { @() }))) {
        $p = Join-Path $t.mods $c
        if (-not (Test-ModsInside $p $t.mods)) { continue }
        foreach ($f in $p, "$p.part") { if (Test-Path -LiteralPath $f -PathType Leaf) { Remove-Item -LiteralPath $f -Force; $gone += $c } }
        Remove-VisfEmpty (Split-Path $p) $t.mods
    }
    if ($r) { $r.copies = @(); $r.copiesBy = @(); Write-VisfRecord $t.mods $r }
    @($gone | Select-Object -Unique)
}
# What "Uninstall" takes away, as lines for the question.
function Get-VisfRemoveList($t) {
    $r = Read-VisfRecord $t.mods
    $lines = @()
    if (-not $r) { return $lines }
    $dll = Find-VisfDll $t.mods $r.dll
    if ($dll) { $lines += "  $dll" }
    $lines += "  $(Get-VisfData $t.mods)\"
    foreach ($c in $r.copies) { $p = Join-Path $t.mods $c; if (Test-Path -LiteralPath $p) { $lines += "  $p" } }
    $lines += "  $(Join-Path $t.mods 'legacy-confirmed.toml') ($($r.dll), SHA-256 $("$($r.dllSha)".Substring(0, [math]::Min(12, "$($r.dllSha)".Length)))…)"
    $lines
}
# Everything the record names taken out, and mods\bbc\. Returns @{ gone = names; left = names; why }.
function Uninstall-Visf($t) {
    $res = @{ gone = @(); left = @(); why = '' }
    $r = Read-VisfRecord $t.mods
    if (-not $r) { return $res }
    try {
        $res.gone += @(Remove-VisfCopies $t)
        $name = $(if ($r.dll) { $r.dll } else { $script:visfPin.dll.name })
        foreach ($p in (Join-Path $t.mods $name), (Join-Path (Join-Path $t.mods '.disabled') $name)) {
            if (-not (Test-Path -LiteralPath $p -PathType Leaf)) { continue }
            $sha = Get-ModsHash $p
            if ($sha -eq $r.dllSha -or $sha -eq $script:visfPin.dll.sha) { Remove-Item -LiteralPath $p -Force; $res.gone += $name; Remove-VisfEmpty (Split-Path $p) $t.mods }
            else { $res.left += $p }
        }
        if ($r.dllSha -and (Remove-ModsConfirmation $t.mods $r.dllSha)) { $res.gone += 'legacy-confirmed.toml' }
        $data = Get-VisfData $t.mods
        if ((Test-ModsInside $data $t.mods) -and (Test-Path -LiteralPath $data)) { Remove-Item -LiteralPath $data -Recurse -Force; $res.gone += 'bbc\' }
    } catch { $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }; $res.why = "$($e.Message)".Trim() }
    $res
}
# The texture copies: the game's files they are made from (a .bbc-orig beside one, as the author's
# own patch leaves the original, is that original), the room they need and the room there is.
# Returns @{ why; jobs = @(@{ tool; from; to }); need; free; drive }.
function Get-VisfPicturesPlan($t, $game) {
    $res = @{ why = ''; jobs = @(); need = 0L; free = 0L; drive = '' }
    if (-not "$game" -or -not (Test-Path -LiteralPath $game -PathType Container)) { $res.why = T 'visfNoGame'; return $res }
    foreach ($tool in $script:visfPin.tools) {
        $from = Join-Path $game $tool.from
        if (Test-Path -LiteralPath "$from.bbc-orig" -PathType Leaf) { $from = "$from.bbc-orig" }
        if (-not (Test-Path -LiteralPath $from -PathType Leaf)) { $res.why = T 'visfNoSource' @((Join-Path $game $tool.from)); return $res }
        $res.need += (New-Object IO.FileInfo $from).Length
        $res.jobs += @{ tool = $tool; from = $from; to = (Join-Path $t.mods $tool.to) }
    }
    $res.need += 64MB
    try {
        $drive = New-Object IO.DriveInfo ([IO.Path]::GetPathRoot((Get-ModsFull $t.mods)))
        $res.drive = $drive.Name; $res.free = $drive.AvailableFreeSpace
        if ($res.free -lt $res.need) { $res.why = T 'visfNoSpace' @($drive.Name, ($res.need / 1e9), ($res.free / 1e9)) }
    } catch { }
    $res
}

# ---- Fetching ----
# One file fetched into `$part`, first by .NET and where that fails by Windows' curl.exe (as the
# DLSS files are, launcher-dlss.ps1). Step-VisfGet says when it has ended (`why` '' or why not).
function Start-VisfGet($url, $part) {
    $g = @{ url = $url; part = $part; why = ''; client = $null; task = $null; process = $null; curled = $false; done = $false }
    try {
        if (Test-Path -LiteralPath $part) { Remove-Item -LiteralPath $part -Force -ErrorAction Stop }
        $client = New-Object Net.WebClient; Set-WebClient $client
        $g.client = $client; $g.task = $client.DownloadFileTaskAsync([Uri]$url, $part)
    } catch { $g.why = "$($_.Exception.Message)"; if (-not (Start-VisfCurl $g)) { $g.done = $true } }
    $g
}
function Start-VisfCurl($g) {
    $curl = Get-Curl
    if (-not $curl -or $g.curled) { return $false }
    $g.curled = $true
    try {
        if (Test-Path -LiteralPath $g.part) { Remove-Item -LiteralPath $g.part -Force -ErrorAction Stop }
        $line = @('--silent', '--fail', '--location', '--max-time', '1800', '--user-agent', 'VIctory-Launcher', '--output', ('"{0}"' -f (Split-Path -Leaf $g.part)), ('"{0}"' -f $g.url))
        $p = Start-Process -FilePath $curl -ArgumentList $line -WorkingDirectory (Get-Literal (Split-Path $g.part)) -WindowStyle Hidden -PassThru
        $null = $p.Handle
        $g.process = $p; $g.why = ''
        $true
    } catch { $false }
}
function Step-VisfGet($g) {
    if ($g.done) { return $true }
    if ($g.process) {
        if (-not $g.process.HasExited) { return $false }
        if ($g.process.ExitCode -ne 0) { $g.why = "curl $($g.process.ExitCode)" }
        $g.done = $true; return $true
    }
    if (-not $g.task.IsCompleted) { return $false }
    if ($g.task.Status -ne 'RanToCompletion') { $e = $g.task.Exception; while ($e -and $e.InnerException) { $e = $e.InnerException }; $g.why = $(if ($e) { "$($e.Message)" } else { 'canceled' }) }
    try { $g.client.Dispose() } catch { }
    $g.client = $null; $g.task = $null
    if ($g.why -and (Start-VisfCurl $g)) { return $false }
    $g.done = $true
    $true
}
function Get-VisfPartSize($g) { try { if ($g -and (Test-Path -LiteralPath $g.part)) { return [double](New-Object IO.FileInfo $g.part).Length } } catch { }; 0.0 }

# ---- The jobs beside the window ----
# $script:visfJob: @{ kind = install | pictures; t; stage; files (to fetch: @{ want; url; part; to }); at;
# get; runs (patch jobs); run; began; say }. Step-VisfJob moves it on (the timer, or a poke's loop).
$script:visfJob = $null
function Start-VisfInstall($t) {
    if ($script:visfJob) { Set-ModsSay (T 'visfBusy') '#ffd166'; return }
    $stage = New-VisfStage $t.mods
    $pin = $script:visfPin
    $script:visfJob = @{ kind = 'install'; t = $t; stage = $stage; began = Get-Date; at = -1; get = $null; runs = @(); run = $null
        files = @(@{ want = $pin.zip; url = ($pin.base + $pin.zip.name); part = (Join-Path $stage "$($pin.zip.name).part"); to = (Join-Path $stage $pin.zip.name) }) }
    Step-VisfNextFile
    Show-Mods
}
function Start-VisfPictures($t, $plan) {
    if ($script:visfJob) { Set-ModsSay (T 'visfBusy') '#ffd166'; return }
    $stage = New-VisfStage $t.mods
    $pin = $script:visfPin
    $files = @(foreach ($tool in $pin.tools) { @{ want = $tool; url = ($pin.base + $tool.name); part = (Join-Path $stage "$($tool.name).part"); to = (Join-Path $stage $tool.name) } })
    $runs = @(foreach ($j in $plan.jobs) { @{ exe = (Join-Path $stage $j.tool.name); from = $j.from; to = $j.to; rel = $j.tool.to; name = $j.tool.name } })
    $script:visfJob = @{ kind = 'pictures'; t = $t; stage = $stage; began = Get-Date; at = -1; get = $null; files = $files; runs = $runs; run = $null; made = @() }
    Step-VisfNextFile
    Show-Mods
}
function Step-VisfNextFile {
    $j = $script:visfJob
    $j.at++
    if ($j.at -lt $j.files.Count) { $f = $j.files[$j.at]; $j.get = Start-VisfGet $f.url $f.part; Set-ModsSay (T 'visfFetching' @($f.want.name)) '#dacfdf' }
    else { $j.get = $null }
}
# The job ended: '' or why not. What it made is kept or taken away, its staging folder goes.
function Complete-VisfJob($why, $said = '') {
    $j = $script:visfJob; $script:visfJob = $null
    if ($j.run -and $j.run.process -and -not $j.run.process.HasExited) { try { $j.run.process.Kill() } catch { } }
    if ($j.kind -eq 'pictures') {
        if ($why) { foreach ($m in @($j.made)) { foreach ($f in $m, "$m.part") { if (Test-Path -LiteralPath $f) { Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue } }; Remove-VisfEmpty (Split-Path $m) $j.t.mods }
            foreach ($r in @($j.runs)) { if (Test-Path -LiteralPath "$($r.to).part") { Remove-Item -LiteralPath "$($r.to).part" -Force -ErrorAction SilentlyContinue }; Remove-VisfEmpty (Split-Path $r.to) $j.t.mods } }
    }
    Remove-VisfStage $j.t.mods $j.stage
    if (Get-Command Hide-Progress -ErrorAction SilentlyContinue) { if ($null -eq $script:step -and -not $script:queue.Count) { Hide-Progress } }
    Show-Mods
    if ($why) { Set-ModsSay $(if ($j.kind -eq 'pictures') { T 'visfPicsFailed' @($why) } else { T 'visfFailed' @($why) }) '#ffb27a' }
    elseif ($said) { Set-ModsSay $said '#7ee0a0' }
    $why
}
# (Each look of the window's timer.)
function Step-VisfJob {
    $j = $script:visfJob
    if (-not $j) { return }
    try {
        if ($j.get) {
            $f = $j.files[$j.at]
            if (-not (Step-VisfGet $j.get)) {
                $now = Get-VisfPartSize $j.get
                if ($null -eq $script:step -and -not $script:queue.Count -and (Get-Command Show-Progress -ErrorAction SilentlyContinue)) { Show-Progress (T 'visfFetchingBar') ([int]($now / 1MB)) ([int][math]::Ceiling($f.want.size / 1MB)) ((Get-Date) - $j.began).TotalSeconds 'MB' }
                return
            }
            $why = $j.get.why
            if (-not $why) { $why = Test-VisfFile $f.part $f.want }
            if ($why) { [void](Complete-VisfJob $why); return }
            [IO.File]::Move($f.part, $f.to)
            Step-VisfNextFile
            if ($j.get) { return }
        }
        if ($j.kind -eq 'install') {
            $r = Install-VisfZip $j.t $j.files[0].to $j.stage
            if (-not $r.ok) { [void](Complete-VisfJob $r.why); return }
            $said = $(if ($r.update) { T 'visfUpdated' @($script:visfPin.tag) } elseif ($r.on) { T 'visfInstalled' @($script:visfPin.tag) } else { T 'visfInstalledOff' @($script:visfPin.tag) })
            if ($r.aside) { $said += '  ' + (T 'visfAside' @($r.aside)) }
            # (An update where copies were made by other programs than these: they are made anew.)
            $rec = Read-VisfRecord $j.t.mods
            $by = @($script:visfPin.tools | ForEach-Object { $_.sha })
            $redo = $rec -and @($rec.copies).Count -and ((@($rec.copiesBy) -join ',') -ne ($by -join ','))
            $t = $j.t
            [void](Complete-VisfJob '' $said)
            if ($redo) { $plan = Get-VisfPicturesPlan $t (Get-Game); if (-not $plan.why) { Start-VisfPictures $t $plan } else { Set-ModsSay (T 'visfPicsFailed' @($plan.why)) '#ffb27a' } }
            return
        }
        # The patch programs, one after the other.
        if ($j.run) {
            $p = $j.run.process
            if (-not $p.HasExited) {
                if (((Get-Date) - $j.run.began).TotalMinutes -gt $script:visfToolMinutes) { try { $p.Kill() } catch { }; [void](Complete-VisfJob (T 'visfToolSlow' @($j.run.name, $script:visfToolMinutes))); return }
                $now = 0.0; try { if (Test-Path -LiteralPath "$($j.run.to).part") { $now = [double](New-Object IO.FileInfo "$($j.run.to).part").Length } } catch { }
                if ($null -eq $script:step -and -not $script:queue.Count -and (Get-Command Show-Progress -ErrorAction SilentlyContinue)) { Show-Progress (T 'visfPatchingBar') ([int]($now / 1MB)) ([int]($j.run.size / 1MB)) ((Get-Date) - $j.run.began).TotalSeconds 'MB' }
                return
            }
            $code = $p.ExitCode
            $part = "$($j.run.to).part"
            if ($code -ne 0 -or -not (Test-Path -LiteralPath $part -PathType Leaf) -or (New-Object IO.FileInfo $part).Length -lt ($j.run.size / 2)) {
                $said = "$(try { $j.run.errText.Result } catch { '' })`n$(try { $j.run.outText.Result } catch { '' })"
                $err = @($said -split "`r?`n" | Where-Object { "$_".Trim() })
                [void](Complete-VisfJob (T 'visfToolFailed' @($j.run.name, $code, $(if ($err.Count) { "$($err[0])".Trim() } else { '-' }))))
                return
            }
            if (Test-Path -LiteralPath $j.run.to) { Remove-Item -LiteralPath $j.run.to -Force }
            [IO.File]::Move($part, $j.run.to)
            $j.made += $j.run.to
            $j.run = $null
        }
        $next = @($j.runs | Where-Object { -not $_.started } | Select-Object -First 1)
        if ($next.Count) {
            $r = $next[0]; $r.started = $true
            $n = @($j.runs).IndexOf($r) + 1
            [void][IO.Directory]::CreateDirectory((Split-Path $r.to))
            $r.size = (New-Object IO.FileInfo $r.from).Length
            # (Only the copy mode: the game's file is read, the copy written under another name first.)
            $psi = New-Object Diagnostics.ProcessStartInfo
            $psi.FileName = $r.exe; $psi.Arguments = (@('--patch-copy', $r.from, "$($r.to).part") | ForEach-Object { Get-ModsArg $_ }) -join ' '
            $psi.WorkingDirectory = $j.stage
            $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
            $r.process = [Diagnostics.Process]::Start($psi)
            $r.outText = $r.process.StandardOutput.ReadToEndAsync(); $r.errText = $r.process.StandardError.ReadToEndAsync()
            $r.began = Get-Date
            $j.run = $r
            Set-ModsSay (T 'visfPatching' @($r.rel, $n, @($j.runs).Count)) '#dacfdf'
            return
        }
        # All copies there: written down.
        $rec = Read-VisfRecord $j.t.mods
        if ($rec) {
            $rec.copies = @($j.runs | ForEach-Object { $_.rel }); $rec.copiesBy = @($script:visfPin.tools | ForEach-Object { $_.sha })
            Write-VisfRecord $j.t.mods $rec
        }
        $bytes = 0.0; foreach ($m in $j.made) { $bytes += (New-Object IO.FileInfo $m).Length }
        $j.made = @()
        [void](Complete-VisfJob '' (T 'visfPicsDone' @(($bytes / 1e9))))
    } catch {
        $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }
        if ($script:visfJob) { [void](Complete-VisfJob "$($e.Message)".Trim()) }
    }
}

# ---- The questions ----
function Get-VisfAskText($t) {
    $pin = $script:visfPin
    T 'askVisf' @("`n", $pin.author, $pin.licence, $pin.page, $pin.zip.name, ($pin.zip.size / 1MB), $pin.tag, (Join-Path $t.mods $pin.dll.name), (Join-Path (Get-VisfData $t.mods) 'intimacy\packs\'))
}
function Get-VisfPicturesAskText($t, $plan) {
    $pin = $script:visfPin
    $mb = 0.0; foreach ($x in $pin.tools) { $mb += $x.size }; $mb /= 1MB
    $lines = @($plan.jobs | ForEach-Object { "  $($_.from)`n    -> $($_.to)" }) -join "`n"
    T 'askVisfPics' @($mb, $pin.tag, "`n", $lines, ($plan.need / 1e9), $plan.drive, ($plan.free / 1e9))
}
# The buttons and switches of the entry.
function Invoke-VisfButton($verb) {
    $t = Get-ModsTarget; if (-not $t) { return }
    if (Test-Running) { Set-ModsSay (T 'modsRunning') '#ffd166'; Show-Mods; return }
    if ($script:visfJob) { Set-ModsSay (T 'visfBusy') '#ffd166'; return }
    $s = Get-VisfState $t
    switch ($verb) {
        'install' {
            $title = $(if ($s.installed) { T 'askVisfUpdateTitle' @($script:visfPin.tag) } else { T 'askVisfTitle' })
            if (-not (Show-Ask $title (Get-VisfAskText $t) (T 'askVisfYes') (T 'askNo'))) { return }
            Start-VisfInstall $t
        }
        'remove' {
            if (-not (Show-Ask (T 'askVisfRemoveTitle') (T 'askVisfRemove' @("`n", ((Get-VisfRemoveList $t) -join "`n"))) (T 'askVisfRemoveYes') (T 'askNo'))) { return }
            $r = Uninstall-Visf $t
            Show-Mods
            if ($r.why) { Set-ModsSay (T 'modsRes_failed' @($r.why)) '#ffb27a' }
            else {
                $said = T 'visfRemoved' @((@($r.gone) -join ', '))
                foreach ($l in $r.left) { $said += '  ' + (T 'visfLeft' @($l)) }
                Set-ModsSay $said $(if ($r.left.Count) { '#ffb27a' } else { '#7ee0a0' })
            }
        }
        'page' { Start-Process -FilePath $script:visfPin.page }
        'on' { $f = Set-VisfEnabled $t.mods $true; Show-Mods; Set-ModsSay (T 'visfIni' @(1, $f)) '#7ee0a0' }
        'off' { $f = Set-VisfEnabled $t.mods $false; Show-Mods; Set-ModsSay (T 'visfIni' @(0, $f)) '#7ee0a0' }
        'pictures' {
            $plan = Get-VisfPicturesPlan $t (Get-Game)
            if ($plan.why) { Show-Mods; Set-ModsSay (T 'visfPicsFailed' @($plan.why)) '#ffb27a'; return }
            if (-not (Show-Ask (T 'askVisfPicsTitle') (Get-VisfPicturesAskText $t $plan) (T 'askVisfPicsYes') (T 'askNo'))) { Show-Mods; return }
            Start-VisfPictures $t $plan
        }
        'nopictures' { $gone = @(Remove-VisfCopies $t); Show-Mods; Set-ModsSay (T 'visfPicsGone') '#7ee0a0'; $null = $gone }
    }
}

# ---- The entry (Show-Mods puts it above the list) ----
function New-VisfButton($text, $tip, $verb, [bool]$on) {
    $b = New-Object Windows.Controls.Button
    $b.Style = $window.FindResource('Quiet'); $b.Content = $text; $b.ToolTip = (New-Tip $tip); $b.Margin = New-Edge 6 0 0 0; $b.VerticalAlignment = 'Center'
    $b.Tag = $verb; $b.IsEnabled = $on
    $b.Add_Click({ param($from, $e) Invoke-VisfButton "$($from.Tag)" })
    $b
}
function New-VisfSwitch($title, $tag, [bool]$on, [bool]$enabled, $onVerb, $offVerb) {
    $s = New-Object Windows.Controls.CheckBox
    $s.Style = $window.FindResource('Switch'); $s.Content = $title; $s.Tag = $tag; $s.IsChecked = $on; $s.IsEnabled = $enabled; $s.Margin = New-Edge 0 8 0 0
    $s.DataContext = @($onVerb, $offVerb)
    $s.Add_Click({ param($from, $e) Invoke-VisfButton $(if ($from.IsChecked) { "$($from.DataContext[0])" } else { "$($from.DataContext[1])" }) })
    $s
}
function Add-VisfEntry($t, [bool]$running) {
    $s = Get-VisfState $t
    if (-not $s.installed -and -not (Test-ModsBbc $t.exe)) { return }
    $pin = $script:visfPin
    $busy = [bool]$script:visfJob
    $row = New-Object Windows.Controls.Border
    $row.CornerRadius = 8; $row.Padding = New-Edge 12 8 12 9; $row.Margin = New-Edge 0 0 0 10; $row.Background = Get-Brush '#2a1a33'; $row.BorderBrush = Get-Brush '#6a3a5a'; $row.BorderThickness = 1
    $g = New-Object Windows.Controls.Grid
    foreach ($w in 0, 1) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = if ($w) { [Windows.GridLength]::Auto } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($c) }
    $text = New-Object Windows.Controls.StackPanel
    $head = New-Object Windows.Controls.WrapPanel
    [void]$head.Children.Add((New-Text (T 'visfName' @($pin.author)) 13.5 1 $null -Bold))
    if ($s.installed) { $v = New-Text $s.tag 12 0.65; $v.Margin = New-Edge 8 0 0 0; [void]$head.Children.Add($v) }
    [void]$head.Children.Add((New-ModsTag '18+' '#ff7a8a'))
    [void]$head.Children.Add((New-ModsTag $pin.licence '#9a8aa2'))
    [void]$text.Children.Add($head)
    $lines = @()
    if (-not $s.installed) { $lines += @{ text = (T 'visfNone' @($pin.tag)); colour = '#cbbdd0' } }
    elseif ($s.update) { $lines += @{ text = (T 'visfOld' @($s.tag, $pin.tag)); colour = '#ffd166' } }
    else { $lines += @{ text = (T 'visfHave' @($s.tag)); colour = '#7ee0a0' } }
    if ($s.installed -and -not $s.dll) { $lines += @{ text = (T 'visfGone'); colour = '#ffb27a' } }
    elseif ($s.off) { $lines += @{ text = (T 'visfOff'); colour = '#a89cae' } }
    if ($s.installed -and -not (Test-ModsBbc $t.exe)) { $lines += @{ text = (T 'visfNoAbi'); colour = '#ffd166' } }
    foreach ($l in $lines) { $line = New-Text $l.text 11.5 0.95 $l.colour -Wrap; $line.Margin = New-Edge 0 2 0 0; [void]$text.Children.Add($line) }
    $free = -not $running -and -not $busy
    if ($s.installed) {
        [void]$text.Children.Add((New-VisfSwitch (T 'visfOn') (T 'visfOnTag') $s.enabled $free 'on' 'off'))
        [void]$text.Children.Add((New-VisfSwitch (T 'visfPics') (T 'visfPicsTag') $s.pictures $free 'pictures' 'nopictures'))
    }
    Add-Cell $g 0 $text
    $bar = New-Object Windows.Controls.StackPanel; $bar.Orientation = 'Horizontal'; $bar.VerticalAlignment = 'Top'; $bar.Margin = New-Edge 0 2 0 0
    [void]$bar.Children.Add((New-VisfButton (T 'visfPage') (T 'visfPageTip' @($pin.page)) 'page' $true))
    if (-not $s.installed) { [void]$bar.Children.Add((New-VisfButton (T 'visfInstall') (T 'visfInstallTip') 'install' $free)) }
    else {
        if ($s.update -or -not $s.dll) { [void]$bar.Children.Add((New-VisfButton (T 'visfUpdate' @($pin.tag)) (T 'visfInstallTip') 'install' $free)) }
        [void]$bar.Children.Add((New-VisfButton (T 'visfRemove') (T 'visfRemoveTip') 'remove' $free))
    }
    if ($running) { foreach ($b in $bar.Children) { if ("$($b.Tag)" -ne 'page') { $b.ToolTip = New-Tip (T 'modsRunningTip') } } }
    Add-Cell $g 1 $bar
    $row.Child = $g
    [void]$ui.ModsList.Children.Add($row)
}
$timer.Add_Tick({ if ($script:visfJob) { Step-VisfJob } })

# -Poke 'tab=mods,visf=install': install, update, remove, on, off, pictures, nopictures without a
# question, each waited for; state prints what the entry says; ask, askpictures and askremove with
# -Shot render the questions' cards.
function Invoke-VisfPoke($value) {
    $t = Get-ModsTarget
    if (-not $t) { throw '-Poke: visf: this runtime is no Palmline package' }
    $wait = { while ($script:visfJob) { Step-VisfJob; Start-Sleep -Milliseconds 100 } }
    switch ($value) {
        'state' { $s = Get-VisfState $t; "visf: abi=$(Test-ModsBbc $t.exe) installed=$($s.installed) tag=$($s.tag) update=$($s.update) dll=$($s.dll) off=$($s.off) pictures=$($s.pictures) enabled=$($s.enabled)" }
        'install' { Start-VisfInstall $t; & $wait; "visf install -> $("$($ui.ModsSay.Text)")" }
        'remove' { $r = Uninstall-Visf $t; Show-Mods; "visf remove -> gone: $(@($r.gone) -join ', ') left: $(@($r.left) -join ', ') $($r.why)" }
        'on' { $f = Set-VisfEnabled $t.mods $true; Show-Mods; "visf on -> $f" }
        'off' { $f = Set-VisfEnabled $t.mods $false; Show-Mods; "visf off -> $f" }
        'pictures' { $plan = Get-VisfPicturesPlan $t (Get-Game); if ($plan.why) { "visf pictures -> $($plan.why)" } else { Start-VisfPictures $t $plan; & $wait; "visf pictures -> $("$($ui.ModsSay.Text)")" } }
        'nopictures' { $gone = @(Remove-VisfCopies $t); Show-Mods; "visf nopictures -> $($gone -join ', ')" }
        'ask' { if ($Shot) { $null = Show-Ask (T 'askVisfTitle') (Get-VisfAskText $t) (T 'askVisfYes') (T 'askNo') $ShotOut; exit 0 } }
        'askpictures' { $plan = Get-VisfPicturesPlan $t (Get-Game); if ($Shot) { $null = Show-Ask (T 'askVisfPicsTitle') (Get-VisfPicturesAskText $t $plan) (T 'askVisfPicsYes') (T 'askNo') $ShotOut; exit 0 } }
        'askremove' { if ($Shot) { $null = Show-Ask (T 'askVisfRemoveTitle') (T 'askVisfRemove' @("`n", ((Get-VisfRemoveList $t) -join "`n"))) (T 'askVisfRemoveYes') (T 'askNo') $ShotOut; exit 0 } }
        default { throw '-Poke: visf: state, install, remove, on, off, pictures, nopictures, ask, askpictures or askremove' }
    }
}
