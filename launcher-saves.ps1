# The launcher's tab for the saves. Read into launcher.ps1 (it uses that file's window, texts and
# question; it is not run by itself).
#
# A save here is a whole folder the runtime keeps its data in (the title's saves, its settings,
# what it stores beside them). Without the launcher saying anything a fork uses its own folder;
# with a save of the launcher's chosen, every fork started here is told that folder
# (VICTORY_DATA_DIR, and by the name of its own that a renamed project reads instead:
# Get-PathSettings), so forks can share one, and several can be kept side by side.
#
# The launcher's saves are folders under %LOCALAPPDATA%\VIctory-Launcher\saves. A new one is
# empty (the game begins anew), a copy is a copy, and a folder a runtime already has
# (%LOCALAPPDATA%\<its name>\data, and the folders data-<something> beside it that a launcher of
# the runtime's own keeps for more profiles) can be taken over as a copy. Deleting moves a save to
# saves-deleted beside them, with the time in its name: nothing of a save is destroyed here.
#
# A click on a save's row selects it, to copy, rename or delete it; it is not in use by that. In
# use it is by "Use this one", by a double click on its row, or by its chip on the first tab; a
# save that is selected and not in use is said so under that button, in its row, and in the
# lines when a session starts. A folder put under saves\ by hand, or removed there, is seen when
# the window comes to the front again and when the tab is shown (Update-Saves).
#
# Before every start the saves of the fork chosen are kept (Invoke-Backup): what lies in a folder
# `saves` of its data folder is copied to %LOCALAPPDATA%\VIctory-Launcher\save-backups\<fork>\
# <yyyyMMdd-HHmmss>, with a manifest.json that names each file with its size and SHA-256. Nothing
# is copied where the saves are as the newest backup has them. A copy is made under another name
# (<time>.partial), read again and compared with its list, and only then given its name; one that
# does not match, or that cannot be finished, is removed and said, and the start goes on without
# it. Of each fork the newest so many are kept (ten, unless set otherwise).
#
# A backup is brought back on this tab ("Restore the backup chosen": Invoke-Restore), never by
# itself and never while a runtime runs. The question says the folder the files go to and when
# the backup was made. Then the saves as they are now are backed up in the same way (a backup
# that fails stops it there), the backup's files are copied into a folder beside each `saves`
# folder they belong in and each compared with the size and SHA-256 its manifest names, and only
# when all of them match do the folders change places: the one that was there is renamed aside,
# the new one renamed into its place (a rename each, which Windows does whole or not at all),
# and the one from before removed when all are in place. Where a step fails, each folder is put
# back where it was, and why is said (Restore-Saves). The files go to the data folder the
# launcher knows the fork by (Get-ForkData); nothing is ever written under the game's folder.

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            hSaves = 'SPIELSTÄNDE'; sNew = '+ Neuer Spielstand'; sFolder = 'Ordner öffnen'
            savesSay = 'Ein Spielstand ist hier der ganze Ordner, in dem die Laufzeit ihre Daten ablegt (Speicherstände und Einstellungen des Spiels). „Aktiver des Forks“ heißt: jeder Fork nimmt seinen eigenen. Wählst du einen Spielstand des Launchers, benutzt ihn jeder Fork, den du hier startest.'
            sUsed = '▶ in Verwendung'; sOwnSub = 'Der Launcher übergibt nichts: jeder Fork benutzt seinen eigenen Ordner.'
            sSub = '{0} · zuletzt geändert {1}'; sEmpty = 'leer (das Spiel beginnt von vorn)'; sMb = '{0:n1} MB'
            sdOwn = 'Aktiver Spielstand des Forks'; sdOwnSay = 'So ist es ohne Launcher auch: Der Fork legt seinen Spielstand dort ab, wo er es von sich aus tut. Zwei Forks teilen ihn sich nur, wenn sie denselben Ordner benutzen.'
            sdAt = 'Ordner: {0}'; sdNone = 'Wähle links einen Spielstand.'
            sdUse = 'Diesen verwenden'; sdInUse = 'Wird verwendet'; sdCopy = 'Kopieren'; sdDelete = 'Löschen'; sdOpen = 'Ordner öffnen'
            sdRename = 'Umbenennen'; sdName = 'Name'; sdBadName = 'Dieser Name geht nicht: leer, schon vergeben oder mit Zeichen, die ein Ordner nicht haben darf.'
            sdRuns = 'Während das Spiel läuft, lässt sich der verwendete Spielstand nicht umbenennen oder löschen.'
            hTake = 'VORHANDENEN SPIELSTAND ÜBERNEHMEN'; takeSay = 'Ordner, in denen eine Laufzeit auf diesem Rechner schon einen Spielstand abgelegt hat. „Übernehmen“ macht eine Kopie daraus; das Original bleibt, wie es ist.'
            takeNone = 'Auf diesem Rechner wurde kein Spielstand einer Laufzeit gefunden.'; takeDo = 'Übernehmen: {0}'; takeSub = '{0} · zuletzt geändert {1}'
            askDeleteTitle = '„{0}“ löschen?'; askDelete = 'Der Spielstand wird aus der Liste genommen und nach{1}{2}{1}verschoben. Dort lässt er sich wiederholen, bis du den Ordner selbst leerst.'; askDeleteYes = 'Löschen'
            saveMade = 'Neuer Spielstand: {0}'; saveCopied = 'Spielstand kopiert: {0}'; saveRenamed = 'Spielstand umbenannt: {0}'; saveDeleted = 'Spielstand verschoben nach {0}'; saveTaken = 'Spielstand übernommen: {0}'
            saveNow = 'Spielstand für den nächsten Start: {0}'
            sPicked = 'nur ausgewählt'
            sdNotUsed = 'Nur ausgewählt, nicht in Verwendung: Der nächste Start benutzt „{0}“. „Diesen verwenden“ oder ein Doppelklick auf die Zeile nimmt stattdessen diesen.'
            savePicked = 'Hinweis: Diese Sitzung benutzt den Spielstand „{0}“. „{1}“ ist im Tab SPIELSTÄNDE nur ausgewählt, nicht in Verwendung.'
            saveFound = 'Spielstand gefunden: {0} (noch nicht in Verwendung)'
            saveGone = 'Der Spielstand „{0}“ ist nicht mehr da (sein Ordner fehlt): Der nächste Start benutzt „{1}“.'
            hBackup = 'SICHERUNG VOR JEDEM START'; backup = 'Spielstände vor jedem Start sichern'
            backupTag = 'Bevor eine Sitzung beginnt, werden die Speicherstände des gewählten Forks nach {0} kopiert, mit einer Liste ihrer Prüfsummen (SHA-256); die Kopie wird danach noch einmal gelesen und verglichen. Sind sie seit der letzten Sicherung unverändert, wird nichts kopiert. Zurückgeholt wird eine Sicherung darunter, bei beendetem Spiel.'
            hRestore = 'SICHERUNG ZURÜCKHOLEN'
            restoreSay = 'Die Sicherungen des gewählten Forks, die neueste zuerst. Eine anklicken, dann „Gewählte Sicherung zurückholen“: Ihre Speicherstände kommen wieder in den Datenordner des Forks. Was dort jetzt liegt, wird vorher selbst gesichert.'
            restoreNone = 'Vom gewählten Fork gibt es noch keine Sicherung.'
            restoreRow = '{0}  ·  {1:n0} Dateien  ·  {2}'; restoreDo = 'Gewählte Sicherung zurückholen'
            restoreRuns = 'Eine Laufzeit läuft: Solange sie läuft, wird keine Sicherung zurückgeholt. Erst das Spiel beenden.'
            restoreNoData = 'Der Launcher kennt den Ordner noch nicht, in dem dieser Fork seine Spielstände ablegt (er lernt ihn in der ersten Sitzung): nichts zurückgeholt.'
            restoreInGame = 'Der Ordner {0} liegt im Ordner des Spiels, und dorthin schreibt der Launcher nie: nichts zurückgeholt.'
            restoreGone = 'Die Sicherung {0} ist nicht mehr da, oder ihre Liste lässt sich nicht lesen: nichts zurückgeholt.'
            askRestoreTitle = 'Sicherung vom {0} zurückholen?'
            askRestore = 'Die {0:n0} Speicherstand-Dateien dieser Sicherung ({1}) kommen zurück nach{3}{2}{3}{3}Was dort jetzt liegt, wird zuerst selbst gesichert und erst ersetzt, wenn jede Datei der Sicherung kopiert und mit ihrer Prüfsumme verglichen ist. Geht dabei etwas schief, bleibt alles, wie es ist.{4}'
            askRestoreFrom = '{1}{1}Diese Sicherung stammt aus einem anderen Ordner: {0}'; askRestoreYes = 'Zurückholen'
            restoreDone = 'Sicherung {0} zurückgeholt: {1:n0} Dateien nach {2}'
            restoreFailed = '! Die Sicherung wurde nicht zurückgeholt: {0} Die Spielstände sind, wie sie waren.'
            restoreStuck = '! Die Sicherung wurde nicht zurückgeholt: {0} Auch das Zurücklegen der bisherigen Spielstände ist nicht ganz gelungen ({1}): Sie liegen in {2}'
            restoreNoBackup = 'Die Spielstände, wie sie jetzt sind, ließen sich vorher nicht sichern ({0}).'
            restoreBad = '{0} stimmt nicht mit Größe und Prüfsumme in der Liste der Sicherung überein.'
            restoreBadPath = '„{0}“ in der Liste der Sicherung ist nicht der Pfad eines Speicherstands.'
            restoreLeft = 'Die Spielstände von vorher ließen sich danach nicht entfernen und liegen noch in {0}'
            backupKeep = 'Behalten je Fork:'; backupKeepTip = 'So viele Sicherungen eines Forks bleiben liegen, ältere werden gelöscht (1 bis 50; in launcher.json: backupKeep).'
            backupCount = 'Sicherungen des gewählten Forks bisher: {0}'; backupOpen = 'Sicherungen öffnen'
            backupMade = 'Spielstände gesichert ({0} Dateien): {1}'; backupSame = 'Spielstände seit der Sicherung {0} unverändert: nichts kopiert.'
            backupFailed = '! Die Sicherung der Spielstände ist nicht gelungen: {0} Was davon schon kopiert war, wurde entfernt. Die Sitzung startet trotzdem, ohne neue Sicherung.'
            backupDiffers = 'Die Kopie von {0} stimmt nicht mit ihrer Liste überein.'
            backupRemoved = 'Ältere Sicherungen entfernt: {0}'; backupPruneFailed = 'Ältere Sicherungen ließen sich nicht entfernen: {0}'
        }
        en = @{
            hSaves = 'SAVES'; sNew = '+ New save'; sFolder = 'Open folder'
            savesSay = 'A save here is the whole folder the runtime keeps its data in (the game''s saves and settings). "The fork''s active one" means: every fork takes its own. If you choose one of the launcher''s saves, every fork you start here uses it.'
            sUsed = '▶ in use'; sOwnSub = 'The launcher passes nothing: every fork uses its own folder.'
            sSub = '{0} · last changed {1}'; sEmpty = 'empty (the game begins anew)'; sMb = '{0:n1} MB'
            sdOwn = 'The fork''s active save'; sdOwnSay = 'As it is without the launcher: the fork keeps its save where it does by itself. Two forks share it only if they use the same folder.'
            sdAt = 'Folder: {0}'; sdNone = 'Pick a save on the left.'
            sdUse = 'Use this one'; sdInUse = 'In use'; sdCopy = 'Copy'; sdDelete = 'Delete'; sdOpen = 'Open folder'
            sdRename = 'Rename'; sdName = 'Name'; sdBadName = 'That name will not do: empty, taken already, or with signs a folder may not have.'
            sdRuns = 'While the game runs, the save in use cannot be renamed or deleted.'
            hTake = 'TAKE OVER A SAVE THAT IS THERE'; takeSay = 'Folders in which a runtime on this computer has kept a save already. "Take over" makes a copy of it; the original stays as it is.'
            takeNone = 'No runtime''s save was found on this computer.'; takeDo = 'Take over: {0}'; takeSub = '{0} · last changed {1}'
            askDeleteTitle = 'Delete "{0}"?'; askDelete = 'The save is taken off the list and moved to{1}{2}{1}From there it can be brought back until you empty that folder yourself.'; askDeleteYes = 'Delete'
            saveMade = 'New save: {0}'; saveCopied = 'Save copied: {0}'; saveRenamed = 'Save renamed: {0}'; saveDeleted = 'Save moved to {0}'; saveTaken = 'Save taken over: {0}'
            saveNow = 'Save for the next start: {0}'
            sPicked = 'selected only'
            sdNotUsed = 'Only selected, not in use: the next start uses "{0}". "Use this one", or a double click on its row, takes this one instead.'
            savePicked = 'Note: this session uses the save "{0}". "{1}" is only selected on the SAVES tab, not in use.'
            saveFound = 'Save found: {0} (not in use yet)'
            saveGone = 'The save "{0}" is not there any more (its folder is gone): the next start uses "{1}".'
            hBackup = 'BACKUP BEFORE EACH START'; backup = 'Back up the saves before each start'
            backupTag = 'Before a session begins, the save files of the fork chosen are copied to {0}, with a list of their checksums (SHA-256); the copy is then read once more and compared. If they are unchanged since the last backup, nothing is copied. A backup is brought back below, with the game closed.'
            hRestore = 'BRING A BACKUP BACK'
            restoreSay = 'The backups of the fork chosen, newest first. Click one, then "Restore the backup chosen": its save files go back into the fork''s data folder. What is there now is backed up first.'
            restoreNone = 'There is no backup of the fork chosen yet.'
            restoreRow = '{0}  ·  {1:n0} files  ·  {2}'; restoreDo = 'Restore the backup chosen'
            restoreRuns = 'A runtime is running: no backup is brought back while it runs. End the game first.'
            restoreNoData = 'The launcher does not know the folder this fork keeps its saves in yet (it learns it in the first session): nothing was brought back.'
            restoreInGame = 'The folder {0} lies in the game''s folder, and the launcher never writes there: nothing was brought back.'
            restoreGone = 'The backup {0} is not there any more, or its list cannot be read: nothing was brought back.'
            askRestoreTitle = 'Bring the backup of {0} back?'
            askRestore = 'The {0:n0} save files of this backup ({1}) go back to{3}{2}{3}{3}What is there now is backed up first, and is replaced only when every file of the backup has been copied and compared with its checksum. If anything goes wrong on the way, everything stays as it is.{4}'
            askRestoreFrom = '{1}{1}This backup was made from another folder: {0}'; askRestoreYes = 'Restore'
            restoreDone = 'Backup {0} brought back: {1:n0} files to {2}'
            restoreFailed = '! The backup was not brought back: {0} The saves are as they were.'
            restoreStuck = '! The backup was not brought back: {0} Putting the saves from before back did not wholly work either ({1}): they lie in {2}'
            restoreNoBackup = 'The saves as they are now could not be backed up first ({0}).'
            restoreBad = '{0} does not match the size and checksum in the backup''s list.'
            restoreBadPath = '"{0}" in the backup''s list is not the path of a save file.'
            restoreLeft = 'The saves from before could not be removed afterwards and still lie in {0}'
            backupKeep = 'Keep per fork:'; backupKeepTip = 'So many backups of a fork stay, older ones are deleted (1 to 50; in launcher.json: backupKeep).'
            backupCount = 'Backups of the fork chosen so far: {0}'; backupOpen = 'Open the backups'
            backupMade = 'Saves backed up ({0} files): {1}'; backupSame = 'Saves unchanged since the backup {0}: nothing copied.'
            backupFailed = '! The backup of the saves did not work: {0} What was copied of it already was removed. The session starts all the same, without a new backup.'
            backupDiffers = 'The copy of {0} does not match its list.'
            backupRemoved = 'Older backups removed: {0}'; backupPruneFailed = 'Older backups could not be removed: {0}'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}
$script:savePick = $null; $script:saveParts = @{}; $script:backupPick = ''

# How large a save is and when it last changed.
function Get-SaveInfo($dir) {
    $files = @(Get-ChildItem -LiteralPath $dir -Recurse -File -ErrorAction SilentlyContinue)
    $last = if ($files.Count) { ($files | Sort-Object LastWriteTime | Select-Object -Last 1).LastWriteTime } else { (Get-Item -LiteralPath $dir).LastWriteTime }
    @{ files = $files.Count; bytes = [double](($files | Measure-Object Length -Sum).Sum); last = $last }
}
function Get-SaveSub($dir) {
    $i = Get-SaveInfo $dir
    if (-not $i.files) { return T 'sEmpty' }
    T 'sSub' @((T 'sMb' @($i.bytes / 1MB)), $i.last.ToString((T 'date')))
}
# Whether the save in use may be changed now (not while the game has it).
function Test-SaveFree($name) { -not ((Test-Running) -and $config.save -eq $name) }
# The folders a runtime keeps a save in by itself: %LOCALAPPDATA%\<name>\data with a saves folder
# in it (one folder down, a title's). And beside that one the folders named data-<something>
# that hold the same: a launcher of the runtime's own keeps more profiles there (data-profile2,
# ...). Of each its `dir`, the runtime's `folder`, whether it is the one the runtime takes by
# `itself` (data), and a `name` to tell them apart by: the runtime's folder, with the data
# folder's name behind it where that is not `data` ("victory", "victory · data-profile2").
function Get-OtherSaves {
    $found = @()
    foreach ($folder in Get-ChildItem -LiteralPath $env:LOCALAPPDATA -Directory -ErrorAction SilentlyContinue) {
        if ($folder.FullName -eq $state) { continue }
        # (Asked for by their name: a folder there may hold thousands of others.)
        $inside = try { @([IO.Directory]::GetDirectories($folder.FullName, 'data*') | ForEach-Object { [IO.Path]::GetFileName($_) } | Where-Object { $_ -eq 'data' -or $_ -like 'data-?*' } | Sort-Object) } catch { @() }
        foreach ($name in $inside) {
            $data = Join-Path $folder.FullName $name
            if (-not (Get-ChildItem -LiteralPath $data -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'saves') } | Select-Object -First 1)) { continue }
            $itself = $name -eq 'data'
            $found += @{ name = $(if ($itself) { $folder.Name } else { "$($folder.Name) · $name" }); dir = $data; folder = $folder.Name; itself = $itself }
        }
    }
    $found
}
# The folders under saves\ looked at again: one may have been put there by hand while the window
# was open, or removed. Where they are others than those shown, the chips on the first tab and
# this tab's list are made anew, and what was found or is gone is said in the lines. A save that
# was put there is not in use by that; one in use whose folder is gone is not used any more (the
# next start takes the fork's own, and the line that will be run says so). Whether they were others.
function Update-Saves {
    $names = @(Get-Saves)
    if (($names -join '|') -ceq "$($script:savesShown)") { return $false }
    $before = @("$($script:savesShown)" -split '\|' | Where-Object { $_ })
    $used = "$($config.save)"
    Show-Saves
    foreach ($name in $names) { if ($before -notcontains $name) { Say (T 'saveFound' @($name)) } }
    if ($used -and $names -notcontains $used) { Say (T 'saveGone' @($used, (T 'saveOwn'))); Update-Form; Save-Config }
    Show-SaveList; Show-SaveDetail
    $true
}
function Get-FreeName($wanted) {
    $names = @(Get-Saves); $name = $wanted; $n = 2
    while ($names -contains $name) { $name = "$wanted $n"; $n++ }
    $name
}

function Use-Save($name) {
    if ("$name" -and @(Get-Saves) -notcontains $name) { return }
    # (The one in use is the one selected on the tab as well.)
    $config.save = "$name"; $script:savePick = "$name"
    Show-Saves; Update-Form; Save-Config
    Say (T 'saveNow' @($(if ($name) { $name } else { T 'saveOwn' })))
    Add-History 'save' $(if ($name) { 'hSaveUse' } else { 'hSaveOwn' }) @("$name")
    Show-SaveList; Show-SaveDetail
}
# What the tab's buttons do (and, for whoever changes it, -Poke saves=<what>[:<name>]).
function Invoke-Save($what, $name = '') {
    New-Item -ItemType Directory -Force $savesDir | Out-Null
    $picked = "$($script:savePick)"
    switch ($what) {
        'folder' { Start-Process explorer.exe -ArgumentList "`"$savesDir`"" }
        'backups' {
            # (The backups of the fork chosen if it has any, else the folder they all lie in.)
            New-Item -ItemType Directory -Force $backupsDir | Out-Null
            $place = Get-BackupPlace
            Start-Process explorer.exe -ArgumentList "`"$(if (Test-Path -LiteralPath $place -PathType Container) { $place } else { $backupsDir })`""
        }
        'open' { if ($picked) { Start-Process explorer.exe -ArgumentList "`"$(Join-Path $savesDir $picked)`"" } }
        # (The backup chosen in the list below, brought back: asked first, and not while a runtime runs.)
        'restore' { if ("$($script:backupPick)") { Invoke-Restore "$($script:backupPick)" } }
        'use' { Use-Save $(if ($name) { $name } else { $picked }) }
        # (A click on a save's row selects it and no more; a double click takes it into use. '' is
        # the first row, the fork's own.)
        'pick' { if (-not "$name" -or @(Get-Saves) -contains $name) { $script:savePick = "$name" }; Show-SaveList; Show-SaveDetail }
        'twice' { if ("$($config.save)" -ne "$name") { Use-Save "$name" } else { Invoke-Save 'pick' "$name" } }
        'look' { $null = Update-Saves }
        'new' {
            $n = 1; while (@(Get-Saves) -contains (T 'saveName' @($n))) { $n++ }
            $made = T 'saveName' @($n)
            New-Item -ItemType Directory -Force (Join-Path $savesDir $made) | Out-Null
            Say (T 'saveMade' @($made)); Add-History 'save' 'hSaveNew' @($made)
            $script:savePick = $made; Use-Save $made
        }
        'copy' {
            if (-not $picked) { return }
            $made = Get-FreeName (T 'saveCopyName' @($picked))
            Copy-Item -LiteralPath (Join-Path $savesDir $picked) -Destination (Join-Path $savesDir $made) -Recurse
            Say (T 'saveCopied' @($made)); Add-History 'save' 'hSaveCopy' @($picked, $made)
            $script:savePick = $made; Show-Saves; Show-SaveList; Show-SaveDetail
        }
        'rename' {
            if (-not $picked) { return }
            $to = "$(if ($name) { $name } elseif ($script:saveParts.name) { $script:saveParts.name.Text })".Trim().TrimEnd('.')
            if ($to -eq $picked) { return }
            if (-not $to -or $to.Length -gt 60 -or $to.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or @(Get-Saves) -contains $to) { Say (T 'sdBadName'); return }
            if (-not (Test-SaveFree $picked)) { Say (T 'sdRuns'); return }
            Rename-Item -LiteralPath (Join-Path $savesDir $picked) -NewName $to
            if ($config.save -eq $picked) { $config.save = $to; Save-Config; Update-Form }
            Say (T 'saveRenamed' @($to)); Add-History 'save' 'hSaveRename' @($picked, $to)
            $script:savePick = $to; Show-Saves; Show-SaveList; Show-SaveDetail
        }
        'delete' {
            if (-not $picked) { return }
            if (-not (Test-SaveFree $picked)) { Say (T 'sdRuns'); return }
            $to = Join-Path $savesGone ("$picked " + (Get-Date).ToString('yyyyMMdd-HHmmss'))
            # (A picture or a printed line asks nobody: it is a trial on saves of its own.)
            if (-not $Shot -and -not $PrintStart -and -not (Show-Ask (T 'askDeleteTitle' @($picked)) (T 'askDelete' @($picked, "`n", $savesGone)) (T 'askDeleteYes') (T 'askNo'))) { return }
            New-Item -ItemType Directory -Force $savesGone | Out-Null
            Move-Item -LiteralPath (Join-Path $savesDir $picked) -Destination $to
            if ($config.save -eq $picked) { $config.save = ''; Save-Config; Update-Form }
            Say (T 'saveDeleted' @($to)); Add-History 'save' 'hSaveDelete' @($picked)
            $script:savePick = ''; Show-Saves; Show-SaveList; Show-SaveDetail
        }
        'take' {
            $from = Get-OtherSaves | Where-Object { $_.name -eq $name } | Select-Object -First 1
            if (-not $from) { return }
            # (Named by the runtime's folder, and by its data folder too where that is one of several.)
            $made = Get-FreeName $(if ($from.itself) { $from.folder } else { "$($from.folder) $([IO.Path]::GetFileName($from.dir))" })
            Copy-Item -LiteralPath $from.dir -Destination (Join-Path $savesDir $made) -Recurse
            Say (T 'saveTaken' @($made)); Add-History 'save' 'hSaveTake' @($from.name, $made)
            $script:savePick = $made; Show-Saves; Show-SaveList; Show-SaveDetail
        }
    }
}

function Show-SaveList {
    if ($script:tab -ne 'saves') { return }
    $saves = @(Get-Saves)
    # (None selected yet, or one whose folder is gone: the one in use.)
    if ($null -eq $script:savePick -or ("$($script:savePick)" -and $saves -notcontains "$($script:savePick)")) { $script:savePick = "$($config.save)" }
    $ui.SList.Children.Clear()
    foreach ($name in @('') + $saves) {
        $row = New-Object Windows.Controls.Border
        $row.CornerRadius = 9; $row.Padding = New-Edge 12 8 12 9; $row.Margin = New-Edge 0 0 0 5; $row.BorderThickness = 1; $row.Cursor = 'Hand'; $row.Tag = $name
        $on = $name -eq "$($script:savePick)"
        $row.Background = Get-Brush $(if ($on) { '#3a2466' } else { '#1e1338' }); $row.BorderBrush = Get-Brush $(if ($on) { '#ff5ea8' } else { '#352256' })
        # (A click selects the row; the second click of a double click takes the save into use.)
        $row.Add_MouseLeftButtonUp({ param($from, $e) Invoke-Save 'pick' ([string]$from.Tag) })
        $row.Add_MouseLeftButtonDown({ param($from, $e) if ($e.ClickCount -eq 2) { Invoke-Save 'twice' ([string]$from.Tag) } })
        $g = New-Object Windows.Controls.Grid
        foreach ($w in 0, -1) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = if ($w) { [Windows.GridLength]::Auto } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($c) }
        $names = New-Object Windows.Controls.StackPanel
        [void]$names.Children.Add((New-Text $(if ($name) { $name } else { T 'saveOwn' }) 14 1 $null -Bold))
        [void]$names.Children.Add((New-Text $(if ($name) { Get-SaveSub (Join-Path $savesDir $name) } else { T 'sOwnSub' }) 11.5 0.65))
        Add-Cell $g 0 $names
        if ("$($config.save)" -eq $name) { Add-Cell $g 1 (New-Text (T 'sUsed') 12 1 '#ff8ac0' -Bold) }
        elseif ($on) { Add-Cell $g 1 (New-Text (T 'sPicked') 11.5 1 '#ffd166') }
        $row.Child = $g
        [void]$ui.SList.Children.Add($row)
    }
}
function Show-SaveDetail {
    if ($script:tab -ne 'saves') { return }
    $panel = $ui.SDetail; $panel.Children.Clear(); $script:saveParts = @{}
    $add = { param($element, $below = 6) $element.Margin = New-Edge 0 0 0 $below; [void]$panel.Children.Add($element) }
    $button = { param($text, $what, $arg = '') $b = New-Object Windows.Controls.Button; $b.Style = $window.FindResource('Quiet'); $b.Content = $text; $b.Tag = "$what|$arg"
        $b.Add_Click({ param($from, $e) $what, $arg = ([string]$from.Tag) -split '\|', 2; Invoke-Save $what $arg }); $b }
    $picked = "$($script:savePick)"
    & $add (New-Text $(if ($picked) { $picked } else { T 'sdOwn' }) 19 1 $null -Bold) 4
    $buttons = New-Object Windows.Controls.WrapPanel; $buttons.Margin = New-Edge 0 6 -6 4
    $used = "$($config.save)" -eq $picked
    $use = & $button $(if ($used) { T 'sdInUse' } else { T 'sdUse' }) 'use'; $use.IsEnabled = -not $used
    [void]$buttons.Children.Add($use)
    # (Selected and not in use: said under the button that takes it into use, with the one the
    # next start does take.)
    $notUsed = $null
    if (-not $used) { $notUsed = New-Text (T 'sdNotUsed' @($(if ($config.save) { "$($config.save)" } else { T 'saveOwn' }))) 12 1 '#ffd166' -Wrap; $notUsed.Margin = New-Edge 0 2 0 6; $script:saveParts.notUsed = $notUsed }
    if (-not $picked) {
        & $add (New-Text (T 'sdOwnSay') 12.5 0.85 $null -Wrap) 6
        [void]$panel.Children.Add($buttons)
        if ($notUsed) { [void]$panel.Children.Add($notUsed) }
    } else {
        $dir = Join-Path $savesDir $picked
        & $add (New-Text (Get-SaveSub $dir) 12.5 0.85) 3
        & $add (New-Text (T 'sdAt' @($dir)) 11.5 0.65 $null -Wrap) 6
        $free = Test-SaveFree $picked
        foreach ($pair in @((T 'sdCopy'), 'copy'), @((T 'sdDelete'), 'delete'), @((T 'sdOpen'), 'open')) { $b = & $button $pair[0] $pair[1]; if ($pair[1] -eq 'delete') { $b.IsEnabled = $free }; [void]$buttons.Children.Add($b) }
        [void]$panel.Children.Add($buttons)
        if ($notUsed) { [void]$panel.Children.Add($notUsed) }
        # Its name, to change.
        $line = New-Object Windows.Controls.DockPanel; $line.Margin = New-Edge 0 6 0 0
        $rename = & $button (T 'sdRename') 'rename'; $rename.Margin = New-Edge 8 0 0 0; $rename.IsEnabled = $free
        [Windows.Controls.DockPanel]::SetDock($rename, 'Right'); [void]$line.Children.Add($rename)
        $box = New-Object Windows.Controls.TextBox
        $box.Text = $picked; $box.FontSize = 12.5; $box.Padding = New-Edge 8 6 8 6; $box.MaxLength = 60; $box.IsEnabled = $free
        $box.Background = Get-Brush '#1a1030'; $box.Foreground = Get-Brush '#f2eaff'; $box.BorderBrush = Get-Brush '#4a2f7a'
        $box.Add_KeyDown({ param($from, $e) if ($e.Key -eq 'Return') { Invoke-Save 'rename' } })
        [void]$line.Children.Add($box); $script:saveParts.name = $box
        & $add (New-Text (T 'sdName') 11 0.7) 3
        [void]$panel.Children.Add($line)
        if (-not $free) { $note = New-Text (T 'sdRuns') 11.5 1 '#ffd166' -Wrap; $note.Margin = New-Edge 0 8 0 0; [void]$panel.Children.Add($note) }
    }
    # A save a runtime already has, to take over as a copy.
    $head = New-Object Windows.Controls.TextBlock; $head.Style = $window.FindResource('Head'); $head.Text = T 'hTake'; $head.Margin = New-Edge 0 18 0 6; [void]$panel.Children.Add($head)
    $others = @(Get-OtherSaves)
    & $add (New-Text $(if ($others.Count) { T 'takeSay' } else { T 'takeNone' }) 11.5 0.7 $null -Wrap) 8
    foreach ($o in $others) {
        $line = New-Object Windows.Controls.DockPanel; $line.Margin = New-Edge 0 0 0 6
        $b = & $button (T 'takeDo' @($o.name)) 'take' $o.name; $b.Margin = New-Edge 0 0 12 0; $b.VerticalAlignment = 'Center'
        [Windows.Controls.DockPanel]::SetDock($b, 'Left'); [void]$line.Children.Add($b)
        [void]$line.Children.Add((New-Text (Get-SaveSub $o.dir) 11.5 0.65))
        [void]$panel.Children.Add($line)
    }
    # The backup before a start: whether, how many are kept of a fork, and where they are.
    $head = New-Object Windows.Controls.TextBlock; $head.Style = $window.FindResource('Head'); $head.Text = T 'hBackup'; $head.Margin = New-Edge 0 18 0 8; [void]$panel.Children.Add($head)
    $switch = New-Object Windows.Controls.CheckBox
    $switch.Style = $window.FindResource('Switch'); $switch.Content = T 'backup'; $switch.Tag = T 'backupTag' @($backupsDir); $switch.IsChecked = [bool]$config.backup
    $switch.Add_Click({ param($from, $e) $config.backup = [bool]$from.IsChecked; Save-Config })
    [void]$panel.Children.Add($switch)
    $row = New-Object Windows.Controls.WrapPanel; $row.Margin = New-Edge 0 0 -6 2
    $label = New-Text (T 'backupKeep') 12 0.7; $label.Margin = New-Edge 0 0 8 6; [void]$row.Children.Add($label)
    # (A number written into launcher.json by hand gets a chip of its own.)
    foreach ($n in @(5, 10, 20, 50, [int]$config.backupKeep | Sort-Object -Unique)) {
        $chip = New-Object Windows.Controls.RadioButton
        $chip.Style = $window.FindResource('Chip'); $chip.GroupName = 'backupKeep'; $chip.Tag = $n; $chip.Content = "$n"; $chip.ToolTip = T 'backupKeepTip'; $chip.IsChecked = ([int]$config.backupKeep -eq $n)
        $chip.Add_Click({ param($from, $e) $config.backupKeep = [int]$from.Tag; Save-Config })
        [void]$row.Children.Add($chip)
    }
    [void]$panel.Children.Add($row)
    $line = New-Object Windows.Controls.DockPanel; $line.Margin = New-Edge 0 2 0 0
    $open = & $button (T 'backupOpen') 'backups'; $open.Margin = New-Edge 0 0 12 0; $open.VerticalAlignment = 'Center'
    [Windows.Controls.DockPanel]::SetDock($open, 'Left'); [void]$line.Children.Add($open)
    [void]$line.Children.Add((New-Text (T 'backupCount' @((Get-BackupCount))) 11.5 0.65))
    [void]$panel.Children.Add($line)
    # A backup brought back: those of the fork chosen, newest first, one of them to choose, and the
    # button that asks and does it (Invoke-Restore). Not while a runtime runs.
    $head = New-Object Windows.Controls.TextBlock; $head.Style = $window.FindResource('Head'); $head.Text = T 'hRestore'; $head.Margin = New-Edge 0 18 0 6; [void]$panel.Children.Add($head)
    $backups = @(Get-Backups (Get-BackupPlace))
    if (@($backups | Where-Object { $_.name -eq "$($script:backupPick)" }).Count -eq 0) { $script:backupPick = '' }
    & $add (New-Text $(if ($backups.Count) { T 'restoreSay' } else { T 'restoreNone' }) 11.5 0.7 $null -Wrap) 8
    $script:saveParts.backups = @()
    foreach ($b in $backups) {
        $bytes = 0.0; foreach ($f in @($b.files)) { $bytes += [double]$f.size }
        $row = New-Object Windows.Controls.Border
        $row.CornerRadius = 8; $row.Padding = New-Edge 10 5 10 6; $row.Margin = New-Edge 0 0 0 4; $row.BorderThickness = 1; $row.Cursor = 'Hand'; $row.Tag = $b.name
        $row.Child = New-Text (T 'restoreRow' @((Get-BackupDate $b), @($b.files).Count, (T 'sMb' @($bytes / 1MB)))) 12 0.95 $null -Wrap
        $row.Add_MouseLeftButtonUp({ param($from, $e) $script:backupPick = [string]$from.Tag; Show-BackupPick })
        $script:saveParts.backups += $row
        [void]$panel.Children.Add($row)
    }
    if ($backups.Count) {
        $restore = & $button (T 'restoreDo') 'restore'; $restore.HorizontalAlignment = 'Left'; $restore.Margin = New-Edge 0 4 0 0
        $script:saveParts.restore = $restore
        [void]$panel.Children.Add($restore)
        if (Test-Running) { $note = New-Text (T 'restoreRuns') 11.5 1 '#ffd166' -Wrap; $note.Margin = New-Edge 0 8 0 0; [void]$panel.Children.Add($note) }
    }
    Show-BackupPick
}
# (Which of the backups listed is chosen, and whether there is one to bring back now.)
function Show-BackupPick {
    foreach ($row in @($script:saveParts.backups)) {
        $on = [string]$row.Tag -eq "$($script:backupPick)"
        $row.Background = Get-Brush $(if ($on) { '#3a2466' } else { '#1e1338' }); $row.BorderBrush = Get-Brush $(if ($on) { '#ff5ea8' } else { '#352256' })
    }
    if ($script:saveParts.restore) { $script:saveParts.restore.IsEnabled = [bool]"$($script:backupPick)" -and -not (Test-Running) }
}

# ---- The backup of the saves before a start ----
# (Beside what the launcher keeps: with another settings file than launcher.json, beside that one.)
$backupsDir = Join-Path $kept 'save-backups'
$script:dataOf = @{ program = ''; at = ''; dir = '' }
# The data folder a variable Windows has of its own names to the fork chosen ('' where none
# does): by the names its program reads its folders from (one of its own before the upstream's;
# VICTORY_DATA_DIR where its program was not read or has none).
function Get-DataGiven {
    $names = @($script:folderNames | Where-Object { $_ })
    foreach ($name in @($names | Where-Object { $_ -ne 'VICTORY' }) + @($(if (-not $names.Count -or $names -contains 'VICTORY') { 'VICTORY' }))) {
        $value = "$([Environment]::GetEnvironmentVariable("${name}_DATA_DIR"))".Trim()
        if ($value) { return $value }
    }
    ''
}
# The folder the fork chosen keeps its data in, as far as the launcher knows it ('' where it does
# not): the save chosen here; else what the fork is told by a variable Windows has of its own
# (VICTORY_DATA_DIR, or the name its program reads: Get-DataGiven); else the folder it was seen
# to write into in a session (Find-ForkData); else, of the folders under %LOCALAPPDATA% that hold
# a runtime's saves, the one whose name its program has in it (the longest such name: a fork's
# name often begins with the upstream's). Of a runtime's folder that holds several (data, and
# data-<something> beside it), only `data` is the one a program takes by itself.
function Get-ForkData {
    if ($config.save) { return Join-Path $savesDir $config.save }
    $given = Get-DataGiven
    if ($given) { return $given }
    if (-not $script:victory -or -not (Test-Path -LiteralPath $script:victory -PathType Leaf)) { return '' }
    $seen = "$($script:fork.data)"
    if ($seen -and (Test-Path -LiteralPath $seen -PathType Container)) { return $seen }
    $others = @(Get-OtherSaves | Where-Object { $_.itself })
    $file = Get-Item -LiteralPath $script:victory
    $at = "$($file.LastWriteTimeUtc.Ticks)|$($file.Length)|" + (@($others | ForEach-Object { $_.folder }) -join '|')
    # (Its program is read once, and again when it or the folders there are others.)
    if ($script:dataOf.program -ne $script:victory -or $script:dataOf.at -ne $at) {
        $dir = ''
        if ($others.Count) {
            try {
                $text = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($script:victory))
                $long = 3
                foreach ($o in $others) { if ($o.folder.Length -gt $long -and $text.Contains($o.folder)) { $dir = $o.dir; $long = $o.folder.Length } }
                $text = $null
            } catch { }
        }
        $script:dataOf = @{ program = $script:victory; at = $at; dir = $dir }
    }
    $script:dataOf.dir
}
# After a session in which the fork used its own save: where it kept it. Of the folders that hold
# a runtime's saves (a runtime's further profiles among them), the one in which something was
# written since the session began, if it is one alone; kept with the fork.
function Find-ForkData($fork, [datetime]$since) {
    if (-not $fork -or (Get-DataGiven)) { return }
    try {
        $wrote = @(Get-OtherSaves | Where-Object { Get-ChildItem -LiteralPath $_.dir -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -ge $since } | Select-Object -First 1 })
        if ($wrote.Count -eq 1) { $fork.data = $wrote[0].dir }
    } catch { }
}
# The save files under a data folder: all that lies in a folder `saves`, in the data folder itself
# or one folder down (a title's), as paths from the data folder on. What else a runtime keeps
# there (its settings, its logs) is not a save.
function Get-SaveFiles($data) {
    # (The folder as Windows writes it whole, so that what lies in it can be named from it on.)
    try { $data = [IO.Path]::GetFullPath("$data").TrimEnd('\') } catch { return }
    if (-not (Test-Path -LiteralPath $data -PathType Container)) { return }
    $found = @()
    foreach ($place in @($data) + @(Get-ChildItem -LiteralPath $data -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'saves' } | ForEach-Object { $_.FullName })) {
        $saves = Join-Path $place 'saves'
        if (-not (Test-Path -LiteralPath $saves -PathType Container)) { continue }
        foreach ($file in [IO.Directory]::GetFiles($saves, '*', 'AllDirectories')) { $found += $file.Substring($data.Length + 1) }
    }
    $found | Sort-Object
}
function Get-Sha256($file) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        # (Opened as a file that another program has open can still be read.)
        $from = [IO.File]::Open($file, 'Open', 'Read', 'ReadWrite')
        try { [BitConverter]::ToString($sha.ComputeHash($from)).Replace('-', '').ToLowerInvariant() } finally { $from.Dispose() }
    } finally { $sha.Dispose() }
}
# The list of files under `$root`: of each its path from there, its size and its SHA-256.
function Get-SaveList($root, $paths) {
    foreach ($path in $paths) {
        $file = [IO.Path]::Combine("$root", "$path")
        @{ path = "$path"; size = [long](New-Object IO.FileInfo $file).Length; sha256 = (Get-Sha256 $file) }
    }
}
# Whether two such lists are of the same files (a path without regard to case, as Windows takes it).
function Test-SameList($one, $other) {
    $one = @($one); $other = @($other)
    if ($one.Count -ne $other.Count) { return $false }
    $of = @{}
    foreach ($f in $one) { $of["$($f.path)".ToLowerInvariant()] = "$([long]$f.size)|$("$($f.sha256)".ToLowerInvariant())" }
    foreach ($f in $other) { if ($of["$($f.path)".ToLowerInvariant()] -ne "$([long]$f.size)|$("$($f.sha256)".ToLowerInvariant())") { return $false } }
    $of.Count -eq $other.Count
}
# What a backup's manifest.json says: its `number` and its `files` (path, size and sha256 of
# each), and when and of which folder it says it was `made` and `from` ('' where it does not);
# $null where there is none, or none that reads as that.
function Read-Backup($dir) {
    $file = Join-Path $dir 'manifest.json'
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { return $null }
    try {
        $read = ConvertFrom-Json ([IO.File]::ReadAllText($file))
        if ($read -isnot [Management.Automation.PSCustomObject] -or $null -eq $read.PSObject.Properties['files']) { return $null }
        $files = @($read.files)
        foreach ($f in $files) { if ($null -eq $f -or -not "$($f.path)" -or "$($f.sha256)" -notmatch '^[0-9a-fA-F]{64}$' -or "$($f.size)" -notmatch '^\d+$') { return $null } }
        $number = 0; [void][int]::TryParse("$($read.number)", [ref]$number)
        @{ number = $number; files = $files; made = "$($read.made)"; from = "$($read.from)" }
    } catch { $null }
}
# The backups in `$place`, the newest first: the folders named <yyyyMMdd-HHmmss> (with -2, -3
# where a second had more than one) that hold a manifest.json which can be read. Anything else
# there is no backup and is left alone. The newest is the one made last, and that is not always
# the one with the latest name: a computer's clock can be set back. So each backup carries a
# number, one more than the highest there was when it was made, and they are put in order by
# that; where two have the same (or none), by their names, then by when their folders were made.
function Get-Backups($place) {
    if (-not (Test-Path -LiteralPath $place -PathType Container)) { return }
    $found = @()
    foreach ($dir in Get-ChildItem -LiteralPath $place -Directory -ErrorAction SilentlyContinue) {
        if ($dir.Name -notmatch '^\d{8}-\d{6}(-\d+)?$') { continue }
        $said = Read-Backup $dir.FullName
        if ($said) { $found += @{ name = $dir.Name; dir = $dir.FullName; number = [int]$said.number; files = $said.files; made = $dir.CreationTimeUtc; said = "$($said.made)"; from = "$($said.from)" } }
    }
    $found | Sort-Object @{ Expression = { $_.number }; Descending = $true }, @{ Expression = { $_.name }; Descending = $true }, @{ Expression = { $_.made }; Descending = $true }
}
# All but the newest `$most` backups in `$place` removed. `$protect` (by name: the one just made,
# or the one the saves are still as; several where one more is to stay, as the one that is about
# to be brought back) is never removed, and is one of those kept. The names removed.
function Remove-OldBackups($place, [int]$most, $protect = '') {
    $all = @(Get-Backups $place)
    $room = [math]::Max(1, $most)
    $stay = @(@($protect) | Where-Object { "$_" } | ForEach-Object { "$_" })
    $room -= @($all | Where-Object { $stay -contains $_.name }).Count
    foreach ($b in $all) {
        if ($stay -contains $b.name) { continue }
        if ($room -gt 0) { $room--; continue }
        Remove-Item -LiteralPath $b.dir -Recurse -Force -ErrorAction Stop
        $b.name
    }
}
# The saves under `$data` kept in `$place`. What came of it: `state` ('none': there are no saves;
# 'same': they are as the newest backup has them; 'made'; 'failed', with `why`), the backup's
# `name`, how many `files`, the names of older ones `removed`, and `pruneWhy` where those could
# not be removed. A backup that cannot be finished, or whose copies do not read as its list
# says, is removed again. `$of`: the fork's name, for the list; `$now`: the time it is named by;
# `$spare`: a backup (by name) that is not removed as an older one, whatever its age.
function Backup-Saves($data, $place, [int]$most, $of = '', [datetime]$now = (Get-Date), $spare = '') {
    $result = @{ state = 'none'; name = ''; files = 0; removed = @(); why = ''; pruneWhy = '' }
    $paths = @(Get-SaveFiles $data)
    if (-not $paths.Count) { return $result }
    $data = [IO.Path]::GetFullPath("$data").TrimEnd('\')
    $part = ''
    try {
        $list = @(Get-SaveList $data $paths)
        $all = @(Get-Backups $place)
        if ($all.Count -and (Test-SameList $all[0].files $list)) { $result.state = 'same'; $result.name = $all[0].name }
        else {
            [void][IO.Directory]::CreateDirectory($place)
            # (What a launcher that was ended while it copied left there.)
            foreach ($old in @(Get-ChildItem -LiteralPath $place -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^\d{8}-\d{6}(-\d+)?\.partial$' })) { try { Remove-Item -LiteralPath $old.FullName -Recurse -Force -ErrorAction Stop } catch { } }
            $number = 1
            foreach ($b in $all) { if ($b.number -ge $number) { $number = $b.number + 1 } }
            $stamp = $now.ToString('yyyyMMdd-HHmmss', $inv); $name = $stamp; $n = 1
            while (Test-Path -LiteralPath (Join-Path $place $name)) { $n++; $name = "$stamp-$n" }
            $part = Join-Path $place "$name.partial"
            foreach ($f in $list) {
                $to = [IO.Path]::Combine($part, $f.path)
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($to))
                [IO.File]::Copy([IO.Path]::Combine($data, $f.path), $to)
            }
            $said = [ordered]@{ fork = "$of"; from = $data; made = $now.ToString('yyyy-MM-dd HH:mm:ss', $inv); number = $number; files = @($list) }
            [IO.File]::WriteAllText((Join-Path $part 'manifest.json'), (ConvertTo-Json -InputObject $said -Depth 4) + "`r`n", (New-Object Text.UTF8Encoding $false))
            # The copy as it now lies there, against the list as it now lies there.
            $back = Read-Backup $part
            if (-not $back -or -not (Test-SameList $back.files $list)) { throw (T 'backupDiffers' @('manifest.json')) }
            foreach ($f in $back.files) {
                $copy = [IO.Path]::Combine($part, "$($f.path)")
                if ((New-Object IO.FileInfo $copy).Length -ne [long]$f.size -or (Get-Sha256 $copy) -ne "$($f.sha256)".ToLowerInvariant()) { throw (T 'backupDiffers' @("$($f.path)")) }
            }
            [IO.Directory]::Move($part, (Join-Path $place $name))
            $part = ''
            $result.state = 'made'; $result.name = $name; $result.files = $list.Count
        }
    } catch {
        $why = $_.Exception; if ($why.InnerException) { $why = $why.InnerException }
        $result.state = 'failed'; $result.why = "$($why.Message)".Trim()
        if ($part -and (Test-Path -LiteralPath $part)) { try { Remove-Item -LiteralPath $part -Recurse -Force -ErrorAction Stop } catch { $result.why += " ($($_.Exception.Message))" } }
        return $result
    }
    try { $result.removed = @(Remove-OldBackups $place $most @($result.name, "$spare")) } catch { $result.pruneWhy = "$($_.Exception.Message)".Trim() }
    $result
}
# ---- A backup brought back ----
# The save files of the backup `$backup` (one of Get-Backups: its `dir` and the `files` of its
# manifest) put back under the data folder `$data`. A backup holds what lay in the folders `saves`
# of a data folder (in it, or one folder down), so each such folder is brought back whole: its
# files are copied into a folder beside it and each compared with the size and SHA-256 the
# manifest names; then, for every such folder, the one that is there is renamed aside and the new
# one renamed into its place; and when all are in place, those from before are removed. A file
# that does not match stops it before anything is renamed. A rename that fails (a file there is
# open in another program) stops it too, and each folder already changed is put back. A `saves`
# folder the backup has nothing of is not touched.
# What came of it: `state` ('done' or 'failed', with `why`), how many `files`, `stuck` (why the
# way back failed, where it did) and `left` (folders with the saves from before that are still
# there: after a way back that failed, or where they could not be removed at the end).
function Restore-Saves($backup, $data, [datetime]$now = (Get-Date)) {
    $result = @{ state = 'failed'; files = 0; why = ''; stuck = ''; left = @() }
    $folders = @()
    try {
        $data = [IO.Path]::GetFullPath("$data").TrimEnd('\')
        $files = @($backup.files)
        if (-not $files.Count) { throw (T 'restoreGone' @("$($backup.name)")) }
        # Which `saves` folders the files belong in. (Only what a backup can hold is taken: a path
        # from the data folder on, through `saves` or `<folder>\saves`, with nothing in it that
        # leads elsewhere.)
        $of = [ordered]@{}; $unfit = [IO.Path]::GetInvalidFileNameChars()
        foreach ($f in $files) {
            $parts = @("$($f.path)" -split '[\\/]')
            $at = if ($parts[0] -eq 'saves') { 0 } elseif ($parts.Count -gt 1 -and $parts[1] -eq 'saves' -and $parts[0] -ne 'saves') { 1 } else { -1 }
            if ($at -lt 0 -or $parts.Count -lt $at + 2 -or @($parts | Where-Object { -not "$_".Trim() -or "$_".Trim('.') -eq '' -or "$_".IndexOfAny($unfit) -ge 0 }).Count) { throw (T 'restoreBadPath' @("$($f.path)")) }
            $root = ($parts[0..$at] -join '\')
            if (-not $of.Contains($root.ToLowerInvariant())) { $of[$root.ToLowerInvariant()] = @{ root = $root; files = @() } }
            $of[$root.ToLowerInvariant()].files += @{ from = ($parts -join '\'); rest = ($parts[($at + 1)..($parts.Count - 1)] -join '\'); size = [long]$f.size; sha256 = "$($f.sha256)".ToLowerInvariant() }
        }
        # Beside each of them a folder with the backup's files, read again once they lie there.
        $stamp = $now.ToString('yyyyMMdd-HHmmss', $inv)
        foreach ($one in $of.Values) {
            $target = [IO.Path]::Combine($data, $one.root)
            $n = 1; $mark = $stamp
            while ((Test-Path -LiteralPath "$target.restoring-$mark") -or (Test-Path -LiteralPath "$target.before-$mark")) { $n++; $mark = "$stamp-$n" }
            $folder = @{ target = $target; new = "$target.restoring-$mark"; before = "$target.before-$mark"; moved = $false; placed = $false }
            $folders += $folder
            [void][IO.Directory]::CreateDirectory($folder.new)
            foreach ($f in $one.files) {
                $to = [IO.Path]::Combine($folder.new, $f.rest)
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($to))
                [IO.File]::Copy([IO.Path]::Combine("$($backup.dir)", $f.from), $to)
                if ((New-Object IO.FileInfo $to).Length -ne $f.size -or (Get-Sha256 $to) -ne $f.sha256) { throw (T 'restoreBad' @($f.from)) }
            }
        }
        # All of them match: the folders change places.
        foreach ($folder in $folders) {
            if ([IO.Directory]::Exists($folder.target)) { [IO.Directory]::Move($folder.target, $folder.before); $folder.moved = $true }
            [IO.Directory]::Move($folder.new, $folder.target); $folder.placed = $true
        }
    } catch {
        $why = $_.Exception; while ($why.InnerException) { $why = $why.InnerException }
        $result.why = "$($why.Message)".Trim()
        # The way back, the last one changed first; then what was copied goes.
        for ($i = $folders.Count - 1; $i -ge 0; $i--) {
            $folder = $folders[$i]
            try {
                if ($folder.placed) { [IO.Directory]::Move($folder.target, $folder.new); $folder.placed = $false }
                if ($folder.moved) { [IO.Directory]::Move($folder.before, $folder.target); $folder.moved = $false }
            } catch {
                $back = $_.Exception; while ($back.InnerException) { $back = $back.InnerException }
                $result.stuck = "$($back.Message)".Trim(); $result.left += $folder.before
            }
        }
        foreach ($folder in $folders) { if (-not $folder.placed -and (Test-Path -LiteralPath $folder.new)) { try { Remove-Item -LiteralPath $folder.new -Recurse -Force -ErrorAction Stop } catch { } } }
        return $result
    }
    $result.state = 'done'; $result.files = $files.Count
    foreach ($folder in $folders) { if ($folder.moved) { try { Remove-Item -LiteralPath $folder.before -Recurse -Force -ErrorAction Stop } catch { $result.left += $folder.before } } }
    $result
}
# Whether the folder `$inner` is the folder `$outer` or lies in it.
function Test-Within($inner, $outer) {
    if (-not "$inner" -or -not "$outer") { return $false }
    try { $in = [IO.Path]::GetFullPath("$inner").TrimEnd('\'); $out = [IO.Path]::GetFullPath("$outer").TrimEnd('\') } catch { return $false }
    $in.Equals($out, [StringComparison]::OrdinalIgnoreCase) -or $in.StartsWith("$out\", [StringComparison]::OrdinalIgnoreCase)
}
# When a backup was made, as the language shown writes a time: what its manifest says, else what
# its folder is named by.
function Get-BackupDate($backup) {
    foreach ($pair in @("$($backup.said)", 'yyyy-MM-dd HH:mm:ss'), @(("$($backup.name)" -replace '-\d+$', ''), 'yyyyMMdd-HHmmss')) {
        try { return [datetime]::ParseExact($pair[0], $pair[1], $inv).ToString((T 'date')) } catch { }
    }
    "$($backup.name)"
}
# "Restore the backup chosen": the backup `$name` of the fork chosen, brought back after a
# question. Not while a runtime runs (asked before the question and again after it: a game may
# have been started while it waited), not without a data folder the launcher knows, and never
# into the game's folder. The saves as they are now are backed up first, as before a start but
# whether or not that is turned on, and with the backup that is to be brought back spared from
# the removal of older ones; where that backup fails, nothing is brought back.
function Invoke-Restore($name) {
    if (Test-Running) { Say (T 'restoreRuns'); return }
    $data = Get-ForkData
    if (-not $data) { Say (T 'restoreNoData'); return }
    if (Test-Within $data (Get-Game)) { Say (T 'restoreInGame' @($data)); return }
    $place = Get-BackupPlace
    $backup = @(Get-Backups $place | Where-Object { $_.name -eq "$name" }) | Select-Object -First 1
    if (-not $backup) { Say (T 'restoreGone' @("$name")); Show-SaveDetail; return }
    $bytes = 0.0; foreach ($f in @($backup.files)) { $bytes += [double]$f.size }
    # (Where the backup says it was made of another folder than the one its files now go to, the question says so.)
    $same = (Test-Within $backup.from $data) -and (Test-Within $data $backup.from)
    $other = if ($backup.from -and -not $same) { T 'askRestoreFrom' @($backup.from, "`n") } else { '' }
    if (-not (Show-Ask (T 'askRestoreTitle' @((Get-BackupDate $backup))) (T 'askRestore' @(@($backup.files).Count, (T 'sMb' @($bytes / 1MB)), $data, "`n", $other)) (T 'askRestoreYes') (T 'askNo'))) { return }
    if (Test-Running) { Say (T 'restoreRuns'); return }
    $made = Backup-Saves $data $place ([int]$config.backupKeep) $(if ($script:fork.name) { $script:fork.name } else { Split-Path $script:root -Leaf }) (Get-Date) $backup.name
    switch ($made.state) {
        'made' { Say (T 'backupMade' @($made.files, (Join-Path $place $made.name))) }
        'same' { Say (T 'backupSame' @($made.name)) }
        'failed' { Say (T 'restoreFailed' @((T 'restoreNoBackup' @($made.why)))); Show-SaveDetail; return }
    }
    if (@($made.removed).Count) { Say (T 'backupRemoved' @(@($made.removed) -join ', ')) }
    if ($made.pruneWhy) { Say (T 'backupPruneFailed' @($made.pruneWhy)) }
    $did = Restore-Saves $backup $data
    if ($did.state -eq 'done') {
        Say (T 'restoreDone' @((Get-BackupDate $backup), $did.files, $data))
        foreach ($left in @($did.left)) { Say (T 'restoreLeft' @($left)) }
        Add-History 'save' 'hSaveRestore' @($(if ($backup.said) { "$($backup.said)" } else { "$($backup.name)" }), $did.files)
    }
    elseif (@($did.left).Count) { Say (T 'restoreStuck' @($did.why, $did.stuck, (@($did.left) -join ', '))) }
    else { Say (T 'restoreFailed' @($did.why)) }
    Show-SaveList; Show-SaveDetail
}
# The folder the backups of the fork chosen lie in: named by its key, as its cache folder is. A
# folder of one's own has its whole path for a key, which is too long to name a folder by: that
# one is named by the fork's name, with a few signs of the key's checksum behind it to tell two
# of the same name apart.
function Get-BackupPlace {
    $name = "$($script:forkKey)"
    if (-not $name -or $script:fork.local) {
        $sha = [Security.Cryptography.SHA256]::Create()
        try { $mark = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($name)), 0, 4).Replace('-', '').ToLowerInvariant() } finally { $sha.Dispose() }
        $name = "$(if ($script:fork.name) { $script:fork.name } else { 'fork' })-$mark"
    }
    Join-Path $backupsDir ($name -replace '[^A-Za-z0-9_.-]+', '-')
}
function Get-BackupCount {
    $place = Get-BackupPlace
    if (-not (Test-Path -LiteralPath $place -PathType Container)) { return 0 }
    @(Get-ChildItem -LiteralPath $place -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^\d{8}-\d{6}(-\d+)?$' -and (Test-Path -LiteralPath (Join-Path $_.FullName 'manifest.json') -PathType Leaf) }).Count
}
# Before a start (Start-Title): the saves of the fork chosen, kept, if that is not turned off.
# Where there are none yet, nothing happens and nothing is said. Whatever goes wrong is said in
# the lines and stops nothing: the session starts all the same.
function Invoke-Backup {
    if (-not $config.backup) { return }
    try {
        $data = Get-ForkData
        if (-not $data) { return }
        $place = Get-BackupPlace
        $made = Backup-Saves $data $place ([int]$config.backupKeep) $(if ($script:fork.name) { $script:fork.name } else { Split-Path $script:root -Leaf })
        switch ($made.state) {
            'made' { Say (T 'backupMade' @($made.files, (Join-Path $place $made.name))) }
            'same' { Say (T 'backupSame' @($made.name)) }
            'failed' { Say (T 'backupFailed' @($made.why)) }
        }
        if (@($made.removed).Count) { Say (T 'backupRemoved' @(@($made.removed) -join ', ')) }
        if ($made.pruneWhy) { Say (T 'backupPruneFailed' @($made.pruneWhy)) }
    } catch { try { Say (T 'backupFailed' @($_.Exception.Message)) } catch { } }
    Show-SaveDetail
}
function Set-SaveTexts {
    $ui.HSaves.Text = T 'hSaves'; $ui.SavesSay.Text = T 'savesSay'; $ui.SNew.Content = T 'sNew'; $ui.SFolder.Content = T 'sFolder'
    Show-SaveList; Show-SaveDetail
}
$ui.SNew.Add_Click({ Invoke-Save 'new' })
$ui.SFolder.Add_Click({ Invoke-Save 'folder' })
