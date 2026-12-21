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
# A runtime looks for a title's saves in <data folder>\<the title's id>\saves. A save unpacked from
# an archive often has one level too many (saves\<name>\<name>\<id>\saves), or lacks the level
# named by the id (saves\<name>\saves): the runtime then finds nothing and begins a new game in a
# save that is "in use". So the launcher looks at how a save's folder is laid out (Get-SaveShape:
# the names of its folders, a few levels down, no file is read), and says what it finds in the
# save's row and under its size. A folder with a level too many or too few is put right where
# what belongs where is certain (Get-SaveFix, Repair-SaveShape): by itself when the save is
# taken into use, before a start and after an import, and by the button "Fix" under the note.
# The whole folder is copied to the backups first and can be brought back from the list there;
# nothing is moved while a runtime runs, and a move that fails is taken back. Until it is put
# right, the folder a start is given and the backup is made of is the one further down that
# holds the title's saves (Get-SaveData). What cannot be known is said and not moved.
#
# A save goes out as an archive and comes in from one (Export-Save, Import-Save): out, the save
# files alone, laid out as a runtime reads them; in, into a new save that is selected and not in
# use, with every entry of the archive looked at before anything is unpacked. A save comes in
# from a folder as well (Import-SaveFolder): the data folder of a runtime or of another launcher,
# the title's folder in it, its `saves`, or a folder that holds one of these, copied into a new
# save laid out as a runtime reads it, with all of it looked at first; the folder itself is only
# read. Beside the runtimes' own folders, those a launcher of the family names in its settings
# (another launcher's data folder, wherever its player put it) are offered to take over, and
# taken over in the same way (Get-OtherSaves).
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
            slotSaid = '{0}  ·  {1:0.0} %  ·  {2:dd.MM.}'; slotNone = 'noch nichts gespeichert'; slotNoFolder = 'Ordner noch unbekannt'
            slotAuto = 'Automatisch gespeichert'; slotManual = 'Von Hand gespeichert'; slotFrom = '{0} am {1}'
            hStartup = 'SPIELSTART'; skipIntro = 'Intro überspringen'; skipIntroTag = 'Die Filme vor dem Hauptmenü werden übersprungen ({0}=1).'
            skipPrologue = 'Prolog überspringen'
            skipPrologueTag = 'Ohne Spielstand oder mit dem neuesten noch im Prolog kommt vor dem Start der Spielstand nach dem Prolog ({0:0.0} %) als neuer Platz dazu. Nichts wird überschrieben oder gelöscht.'
            noPrologueSave = 'Kein Prolog-Spielstand im Paket'
            noNudity = 'Keine Nacktheit'; noNudityTag = 'Der Trainer zieht deine Figur nicht aus und wieder an, wenn sie nichts mehr trägt ({0}=1). Andere Figuren und Zwischensequenzen bleiben, wie das Spiel sie zeigt. Auch im Spiel unter F1 > Anzeige > Inhalt.'
            prologueCopied = 'Prolog übersprungen: Der Spielstand nach dem Prolog ({1}, {2:0.0} %) ist als {0} dazugekommen; im Spiel unter Laden wählen.'
            prologuePast = 'Prolog: Der neueste Spielstand steht bei {0:0.0} %, nach dem Prolog ({1:0.0} %); nichts geändert.'
            prologueThere = 'Prolog: Der Spielstand nach dem Prolog ist schon da ({0}); nichts geändert.'
            prologueNoSlot = 'Prolog nicht übersprungen: Alle Spielstand-Plätze sind belegt, und keiner wird überschrieben. Das Spiel startet ohne ihn.'
            prologueNoPlace = 'Prolog nicht übersprungen: Für dieses Spielstand-Profil gibt es noch keinen Spielstand-Ordner (das Spiel legt ihn beim ersten Start an). Das Spiel startet ohne ihn.'
            prologueFailed = 'Prolog nicht übersprungen: {0}. Kein Spielstand wurde geändert; das Spiel startet ohne ihn.'
            prologueNoTemplate = 'Prolog nicht übersprungen: Im Paket liegt kein Spielstand nach dem Prolog (saves-template\after-prologue). Das Spiel startet ohne ihn.'
            progressNone = 'In diesem Spielstand ist noch nichts gespeichert: Das Spiel beginnt von vorn.'
            progressNoFolder = 'Wo dieser Fork seinen Spielstand ablegt, weiß der Launcher erst nach der ersten Sitzung mit ihm.'
            progressTip = 'Aus dem Kopf der neuesten Speicherdatei dieses Spielstands gelesen (nur gelesen, nie geschrieben).'
            savesSay = 'Ein Spielstand ist hier der ganze Ordner, in dem die Laufzeit ihre Daten ablegt (Speicherstände und Einstellungen des Spiels). „Aktiver des Forks“ heißt: jeder Fork nimmt seinen eigenen. Wählst du einen Spielstand des Launchers, benutzt ihn jeder Fork, den du hier startest.'
            sUsed = '▶ in Verwendung'; sOwnSub = 'Der Launcher übergibt nichts: jeder Fork benutzt seinen eigenen Ordner.'
            sSub = '{0} · zuletzt geändert {1}'; sEmpty = 'leer (das Spiel beginnt von vorn)'; sMb = '{0:n1} MB'
            sdOwn = 'Aktiver Spielstand des Forks'; sdOwnSay = 'So ist es ohne Launcher auch: Der Fork legt seinen Spielstand dort ab, wo er es von sich aus tut. Zwei Forks teilen ihn sich nur, wenn sie denselben Ordner benutzen.'
            sdAt = 'Ordner: {0}'; sdNone = 'Wähle links einen Spielstand.'
            sdUse = 'Diesen verwenden'; sdInUse = 'Wird verwendet'; sdCopy = 'Kopieren'; sdDelete = 'Löschen'; sdOpen = 'Ordner öffnen'
            sdRename = 'Umbenennen'; sdName = 'Name'; sdBadName = 'Dieser Name geht nicht: leer, schon vergeben oder mit Zeichen, die ein Ordner nicht haben darf.'
            sdRuns = 'Während das Spiel läuft, lässt sich der verwendete Spielstand nicht umbenennen oder löschen.'
            hTake = 'VORHANDENEN SPIELSTAND ÜBERNEHMEN'; takeSay = 'Ordner, in denen eine Laufzeit oder ein anderer Launcher auf diesem Rechner schon einen Spielstand abgelegt hat. „Übernehmen“ macht eine Kopie daraus; das Original bleibt, wie es ist. Liegt deiner woanders: „Importieren (Ordner)“.'
            takeNone = 'Auf diesem Rechner wurde kein Spielstand einer Laufzeit gefunden. Liegt deiner woanders: „Importieren (Ordner)“.'; takeDo = 'Übernehmen: {0}'; takeSub = '{0} · zuletzt geändert {1}'
            askDeleteTitle = '„{0}“ löschen?'; askDelete = 'Der Spielstand wird aus der Liste genommen und nach{1}{2}{1}verschoben. Dort lässt er sich wiederholen, bis du den Ordner selbst leerst.'; askDeleteYes = 'Löschen'
            saveMade = 'Neuer Spielstand: {0}'; saveCopied = 'Spielstand kopiert: {0}'; saveRenamed = 'Spielstand umbenannt: {0}'; saveDeleted = 'Spielstand verschoben nach {0}'; saveTaken = 'Spielstand übernommen: {0}'
            saveCopiesMoved = 'Die Kopien seines ganzen Ordners ({0:n0}) sind mit umgezogen und stehen weiter bei ihm: {1}'
            saveCopiesLeft = 'Die Kopien seines ganzen Ordners ließen sich nicht mit umbenennen ({1}): Sie liegen weiter in {0} und stehen bis dahin nicht bei ihm in der Liste.'
            saveNow = 'Spielstand für den nächsten Start: {0}'
            sPicked = 'nur ausgewählt'
            sdNotUsed = 'Nur ausgewählt, nicht in Verwendung: Der nächste Start benutzt „{0}“. „Diesen verwenden“ oder ein Doppelklick auf die Zeile nimmt stattdessen diesen.'
            savePicked = 'Hinweis: Diese Sitzung benutzt den Spielstand „{0}“. „{1}“ ist im Tab SPIELSTÄNDE nur ausgewählt, nicht in Verwendung.'
            saveFound = 'Spielstand gefunden: {0} (noch nicht in Verwendung)'
            saveGone = 'Der Spielstand „{0}“ ist nicht mehr da (sein Ordner fehlt): Der nächste Start benutzt „{1}“.'
            sDeeper = 'Speicherstände im Unterordner'; sAbove = 'Ordner-Ebene fehlt'; sNoSaves = 'kein Speicherstand gefunden'; sSeveral = 'mehrere Ordner mit Speicherständen'; sUser = 'Ordner eines anderen Benutzers'; sStray = 'noch ein Speicherstand im Ordner'
            sImport = 'Importieren (.zip)'; sImportTip = 'Einen als Zip gepackten Spielstand als neuen Spielstand auspacken. Er wird ausgewählt, nicht verwendet.'
            sdExport = 'Exportieren (.zip)'; sdFix = 'Beheben'
            sdDeeper = 'Die Speicherstände liegen hier im Unterordner „{0}“: Bis das behoben ist, übergibt der Launcher dem Spiel diesen Ordner.'
            sdAbove = 'Hier findet das Spiel keinen Speicherstand: Es erwartet „{0}\<Titel-ID>\saves\{2}\<Konfiguration>\<Container>“, und {1}'
            sdAtTitle = 'hier liegt „{0}“ direkt im Ordner.'; sdAtSaves = 'hier liegt der Ordner des Benutzers („{0}“) direkt im Ordner.'
            sdAtUser = 'hier liegt der Ordner der Konfiguration („{0}“) direkt im Ordner.'; sdAtConfig = 'hier liegen die Container („{0}“ …) direkt im Ordner.'
            sdFixCan = '„Beheben“ bringt den Ordner in Ordnung ({0}); vorher wird der ganze Ordner, wie er ist, zu den Sicherungen kopiert. Beim Verwenden und vor einem Start macht der Launcher das von selbst.'
            sdFixCannot = 'Von selbst beheben kann der Launcher das nicht: {0}'
            sdUser = 'Die Speicherstände liegen hier im Ordner eines anderen Benutzers ({0}). Die Laufzeit liest nur den Ordner „{1}“: Das Spiel findet also keinen und beginnt von vorn. Der Launcher benennt den Ordner nicht von selbst um.'
            sdStray = 'In diesem Ordner liegt noch ein Speicherstand ({0}), den das Spiel nicht liest: Es liest den im Ordner „{1}“. Der Launcher legt die beiden nicht zusammen; welcher gelten soll, entscheidest du.'
            fixMove = '{0} → {1}'; fixMore = 'und {0} weitere'
            fixWhyConfig = 'Der Ordner der Konfiguration fehlt, und wie er heißt, steht nirgends in den Containern.'
            fixWhyTitle = 'Die ID des Titels ist nicht bekannt. Wähle im Tab „Spielen“ das Spiel: Dann kennt der Launcher sie.'
            fixWhyTitleId = '(In deinem Spielstand „{1}“ heißt der Ordner „{0}“.)'
            fixWhyTitles = 'Das gewählte Spiel hat die ID {0}, in diesem Ordner liegt aber schon ein Ordner für {1}. Zu welchem Titel die Speicherstände gehören, ist damit nicht sicher.'
            fixWhyLong = '„{0}“ läge danach in einem Pfad von {1} Zeichen, mehr als Windows annimmt. Gib dem Spielstand einen kürzeren Namen.'
            fixWhyGame = 'Der Ordner liegt im Ordner des Spiels, und dort ändert der Launcher nie etwas.'
            fixWhyBig = 'Der Ordner ist mit {0:n0} Dateien ({1}) zu groß, um ihn vorher von selbst zu kopieren.'
            fixNotOk = 'Nach dem Verschieben war der Ordner nicht so aufgebaut, wie das Spiel ihn liest.'
            saveWrong = 'Spielstand „{0}“: {1}'
            fixRuns = 'Spielstand „{0}“: Sein Ordner ist nicht so aufgebaut, wie das Spiel ihn liest. Solange eine Laufzeit läuft, ändert der Launcher daran nichts; er behebt es beim nächsten Verwenden oder vor dem nächsten Start.'
            fixDone = 'Spielstand „{0}“ in Ordnung gebracht: {1}. Der Ordner, wie er vorher war, liegt als Kopie in {2}'
            fixNoCopy = '! Der Spielstand „{0}“ wurde nicht in Ordnung gebracht: Die Kopie davor ist nicht gelungen ({1}). Nichts wurde verschoben.'
            fixFailed = '! Der Spielstand „{0}“ wurde nicht in Ordnung gebracht: {1} Alles liegt wieder, wie es war.'
            fixStuck = '! Der Spielstand „{0}“ wurde nicht in Ordnung gebracht: {1} Auch das Zurücklegen ist nicht ganz gelungen ({2}). Der Ordner, wie er vorher war, liegt als Kopie in {3}'
            zipFilter = 'Zip-Archiv (*.zip)|*.zip'; exportPick = 'Spielstand exportieren'; importPick = 'Spielstand importieren'
            exportDone = 'Spielstand „{0}“ exportiert: {1:n0} Dateien ({2}) nach {3}'
            exportNone = 'Spielstand „{0}“: Es gibt nichts zu exportieren (kein Speicherstand an der Stelle, an der das Spiel ihn liest).'
            exportFailed = '! Der Spielstand „{0}“ wurde nicht exportiert: {1}'
            importDone = 'Spielstand importiert: {0} ({1:n0} Dateien, {2}). Er ist ausgewählt, nicht in Verwendung.'
            importFailed = '! „{0}“ wurde nicht importiert: {1} Nichts wurde ausgepackt.'
            importBadEntry = 'Der Eintrag „{0}“ des Archivs führt aus dem Ordner des Spielstands hinaus oder heißt, wie unter Windows keine Datei heißen darf.'
            importLong = 'Der Eintrag „{0}“ läge in einem Pfad von {1} Zeichen, mehr als Windows annimmt. Gib dem Archiv einen kürzeren Namen.'
            importBig = 'Das Archiv enthält mehr, als ein Spielstand haben kann (mehr als {0:n0} Dateien oder {1}).'
            importNone = 'Das Archiv enthält keine Dateien.'
            sImportDir = 'Importieren (Ordner)'; sImportDirTip = 'Einen Ordner mit Spielständen als neuen Spielstand kopieren: den Datenordner einer Laufzeit oder eines anderen Launchers, den Ordner des Titels darin, „saves“ oder einen Ordner, der einen davon enthält. Der Ordner selbst bleibt, wie er ist. Der neue Spielstand wird ausgewählt, nicht verwendet.'
            importDirPick = 'Wähle den Ordner mit den Spielständen: den Datenordner (mit „<Titel-ID>\saves“ darin), den Ordner des Titels, „saves“ oder einen Ordner, der einen davon enthält.'
            importDirDone = 'Spielstand importiert: {0} ({1:n0} Dateien, {2}) aus {3}. Er ist ausgewählt, nicht in Verwendung; der Ordner selbst ist, wie er war.'
            importDirFailed = '! „{0}“ wurde nicht importiert: {1} Nichts wurde kopiert, der Ordner selbst ist, wie er war.'
            importDirNone = 'In diesem Ordner liegen keine Speicherstände, wie eine Laufzeit sie ablegt („<Titel-ID>\saves\<Benutzer>\…“), auch nicht einen Ordner tiefer.'
            importDirSeveral = 'In diesem Ordner liegen mehrere Ordner mit Speicherständen ({0}): Welcher gemeint ist, kann der Launcher nicht wissen. Wähle einen davon.'
            importDirBig = 'Der Ordner enthält mehr, als ein Spielstand haben kann (mehr als {0:n0} Dateien oder {1}).'
            importDirLong = '„{0}“ läge in einem Pfad von {1} Zeichen, mehr als Windows annimmt.'
            importDirLink = '„{0}“ ist ein Verweis auf einen anderen Ordner oder eine andere Datei (eine Verknüpfung, ein Link): Dem folgt der Launcher beim Kopieren nicht.'
            importDirChanged = '„{0}“ hat sich beim Kopieren geändert. Beende das Spiel, das diesen Ordner benutzt, und versuch es noch einmal.'
            takeFailed = '! „{0}“ wurde nicht übernommen: {1} Nichts wurde kopiert, das Original ist, wie es war.'
            restoreWhole = '  ·  ganzer Ordner von „{0}“, vor dem Beheben'
            askRestoreWhole = 'Der ganze Ordner des Spielstands „{0}“ kommt zurück, wie diese Kopie ihn hat ({1:n0} Dateien, {2}):{5}{3}{5}{5}Was dort jetzt liegt, wird zuerst nach{5}{4}{5}verschoben. Ersetzt wird erst, wenn jede Datei der Kopie kopiert und mit ihrer Prüfsumme verglichen ist.'
            restoreWholeDone = 'Ordner des Spielstands „{0}“ zurückgeholt (Kopie vom {1}, {2:n0} Dateien). Was dort lag, liegt jetzt in {3}'
            sdNoSaves = 'In diesem Ordner wurde kein Speicherstand gefunden: Das Spiel beginnt darin von vorn.'
            sdSeveral = 'In diesem Ordner liegen mehrere Ordner mit Speicherständen ({0}): Welcher gemeint ist, kann der Launcher nicht wissen, und er übergibt den Ordner selbst. Darin findet das Spiel keinen Speicherstand und beginnt von vorn. Lass nur einen davon in diesem Spielstand.'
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
            slotSaid = '{0}  ·  {1:0.0}%  ·  {2:MMM d}'; slotNone = 'nothing saved yet'; slotNoFolder = 'folder not known yet'
            slotAuto = 'Saved automatically'; slotManual = 'Saved by hand'; slotFrom = '{0} on {1}'
            hStartup = 'GAME START'; skipIntro = 'Skip intro'; skipIntroTag = 'The films before the main menu are skipped ({0}=1).'
            skipPrologue = 'Skip prologue'
            skipPrologueTag = 'With no save, or the newest still in the prologue, the save after the prologue ({0:0.0} %) is added as a new slot before the start. Nothing is overwritten or deleted.'
            noPrologueSave = 'No prologue save in the package'
            noNudity = 'No nudity'; noNudityTag = 'The trainer does not undress your character, and dresses them again when they wear nothing ({0}=1). Other characters and cutscenes stay as the game shows them. Also in the game under F1 > Display > Content.'
            prologueCopied = 'Prologue skipped: the save after the prologue ({1}, {2:0.0} %) was added as {0}; choose it under Load in the game.'
            prologuePast = 'Prologue: the newest save is at {0:0.0} %, past the prologue ({1:0.0} %); nothing changed.'
            prologueThere = 'Prologue: the save after the prologue is there already ({0}); nothing changed.'
            prologueNoSlot = 'Prologue not skipped: every save slot is taken, and none is overwritten. The game starts without it.'
            prologueNoPlace = 'Prologue not skipped: this save profile has no save folder yet (the game makes it at its first start). The game starts without it.'
            prologueFailed = 'Prologue not skipped: {0}. No save was changed; the game starts without it.'
            prologueNoTemplate = 'Prologue not skipped: the package holds no save after the prologue (saves-template\after-prologue). The game starts without it.'
            progressNone = 'Nothing is saved in this save yet: the game begins anew.'
            progressNoFolder = 'Where this fork keeps its save, the launcher knows only after a first session with it.'
            progressTip = 'Read from the header of this save''s newest save file (only read, never written).'
            savesSay = 'A save here is the whole folder the runtime keeps its data in (the game''s saves and settings). "The fork''s active one" means: every fork takes its own. If you choose one of the launcher''s saves, every fork you start here uses it.'
            sUsed = '▶ in use'; sOwnSub = 'The launcher passes nothing: every fork uses its own folder.'
            sSub = '{0} · last changed {1}'; sEmpty = 'empty (the game begins anew)'; sMb = '{0:n1} MB'
            sdOwn = 'The fork''s active save'; sdOwnSay = 'As it is without the launcher: the fork keeps its save where it does by itself. Two forks share it only if they use the same folder.'
            sdAt = 'Folder: {0}'; sdNone = 'Pick a save on the left.'
            sdUse = 'Use this one'; sdInUse = 'In use'; sdCopy = 'Copy'; sdDelete = 'Delete'; sdOpen = 'Open folder'
            sdRename = 'Rename'; sdName = 'Name'; sdBadName = 'That name will not do: empty, taken already, or with signs a folder may not have.'
            sdRuns = 'While the game runs, the save in use cannot be renamed or deleted.'
            hTake = 'TAKE OVER A SAVE THAT IS THERE'; takeSay = 'Folders in which a runtime or another launcher on this computer has kept a save already. "Take over" makes a copy of it; the original stays as it is. If yours lies elsewhere: "Import (folder)".'
            takeNone = 'No runtime''s save was found on this computer. If yours lies elsewhere: "Import (folder)".'; takeDo = 'Take over: {0}'; takeSub = '{0} · last changed {1}'
            askDeleteTitle = 'Delete "{0}"?'; askDelete = 'The save is taken off the list and moved to{1}{2}{1}From there it can be brought back until you empty that folder yourself.'; askDeleteYes = 'Delete'
            saveMade = 'New save: {0}'; saveCopied = 'Save copied: {0}'; saveRenamed = 'Save renamed: {0}'; saveDeleted = 'Save moved to {0}'; saveTaken = 'Save taken over: {0}'
            saveCopiesMoved = 'The copies of its whole folder ({0:n0}) moved with it and are still listed with it: {1}'
            saveCopiesLeft = 'The copies of its whole folder could not be moved with it ({1}): they are still in {0}, and until then they are not listed with it.'
            saveNow = 'Save for the next start: {0}'
            sPicked = 'selected only'
            sdNotUsed = 'Only selected, not in use: the next start uses "{0}". "Use this one", or a double click on its row, takes this one instead.'
            savePicked = 'Note: this session uses the save "{0}". "{1}" is only selected on the SAVES tab, not in use.'
            saveFound = 'Save found: {0} (not in use yet)'
            saveGone = 'The save "{0}" is not there any more (its folder is gone): the next start uses "{1}".'
            sDeeper = 'saves in a subfolder'; sAbove = 'a folder level is missing'; sNoSaves = 'no saved game found'; sSeveral = 'several folders with saves'; sUser = 'another user''s folder'; sStray = 'one more saved game in the folder'
            sImport = 'Import (.zip)'; sImportTip = 'Unpack a save packed as a zip into a new save. It is selected, not in use.'
            sdExport = 'Export (.zip)'; sdFix = 'Fix'
            sdDeeper = 'The game''s saves lie in the subfolder "{0}" here: until that is put right, the launcher passes that folder to the game.'
            sdAbove = 'The game will find no saved game here: it expects "{0}\<title id>\saves\{2}\<configuration>\<container>", and {1}'
            sdAtTitle = 'here "{0}" lies directly in the folder.'; sdAtSaves = 'here the user''s folder ("{0}") lies directly in the folder.'
            sdAtUser = 'here the configuration''s folder ("{0}") lies directly in the folder.'; sdAtConfig = 'here the containers ("{0}" …) lie directly in the folder.'
            sdFixCan = '"Fix" puts the folder right ({0}); the whole folder as it is now is copied to the backups first. When the save is taken into use, and before a start, the launcher does this by itself.'
            sdFixCannot = 'The launcher cannot put this right by itself: {0}'
            sdUser = 'The saved games here lie in another user''s folder ({0}). The runtime reads only the folder "{1}": so the game finds none and begins a new one. The launcher does not rename the folder by itself.'
            sdStray = 'There is one more saved game in this folder ({0}) that the game does not read: it reads the one in the folder "{1}". The launcher does not put the two together; which one is to hold is yours to decide.'
            fixMove = '{0} → {1}'; fixMore = 'and {0} more'
            fixWhyConfig = 'The configuration''s folder is missing, and nothing in the containers says how it is named.'
            fixWhyTitle = 'The title''s id is not known. Choose the game on the Play tab: then the launcher knows it.'
            fixWhyTitleId = '(In your save "{1}" that folder is named "{0}".)'
            fixWhyTitles = 'The game chosen has the id {0}, but this folder already holds a folder for {1}. Which title the saved games belong to is not certain then.'
            fixWhyLong = '"{0}" would then lie in a path of {1} signs, more than Windows takes. Give the save a shorter name.'
            fixWhyGame = 'The folder lies in the game''s folder, and the launcher never changes anything there.'
            fixWhyBig = 'With {0:n0} files ({1}) the folder is too large to be copied by itself first.'
            fixNotOk = 'After the move the folder was not laid out as the game reads it.'
            saveWrong = 'Save "{0}": {1}'
            fixRuns = 'Save "{0}": its folder is not laid out as the game reads it. While a runtime runs the launcher changes nothing in it; it puts it right when the save is next taken into use, or before the next start.'
            fixDone = 'Save "{0}" put right: {1}. The folder as it was before lies as a copy in {2}'
            fixNoCopy = '! The save "{0}" was not put right: the copy before it did not work ({1}). Nothing was moved.'
            fixFailed = '! The save "{0}" was not put right: {1} Everything is as it was again.'
            fixStuck = '! The save "{0}" was not put right: {1} Putting it back did not wholly work either ({2}). The folder as it was before lies as a copy in {3}'
            zipFilter = 'Zip archive (*.zip)|*.zip'; exportPick = 'Export a save'; importPick = 'Import a save'
            exportDone = 'Save "{0}" exported: {1:n0} files ({2}) to {3}'
            exportNone = 'Save "{0}": there is nothing to export (no saved game where the game reads it).'
            exportFailed = '! The save "{0}" was not exported: {1}'
            importDone = 'Save imported: {0} ({1:n0} files, {2}). It is selected, not in use.'
            importFailed = '! "{0}" was not imported: {1} Nothing was unpacked.'
            importBadEntry = 'The archive''s entry "{0}" leads out of the save''s folder, or is named as no file may be named under Windows.'
            importLong = 'The entry "{0}" would lie in a path of {1} signs, more than Windows takes. Give the archive a shorter name.'
            importBig = 'The archive holds more than a save can (more than {0:n0} files or {1}).'
            importNone = 'The archive holds no files.'
            sImportDir = 'Import (folder)'; sImportDirTip = 'Copy a folder with saves into a new save: the data folder of a runtime or of another launcher, the title''s folder in it, "saves", or a folder that holds one of these. The folder itself stays as it is. The new save is selected, not in use.'
            importDirPick = 'Choose the folder with the saves: the data folder (with "<title id>\saves" in it), the title''s folder, "saves", or a folder that holds one of these.'
            importDirDone = 'Save imported: {0} ({1:n0} files, {2}) from {3}. It is selected, not in use; the folder itself is as it was.'
            importDirFailed = '! "{0}" was not imported: {1} Nothing was copied, the folder itself is as it was.'
            importDirNone = 'This folder holds no saved games laid out as a runtime keeps them ("<title id>\saves\<user>\…"), nor does any folder one level down.'
            importDirSeveral = 'Several folders in here hold saved games ({0}): the launcher cannot tell which one is meant. Choose one of them.'
            importDirBig = 'The folder holds more than a save can (more than {0:n0} files or {1}).'
            importDirLong = '"{0}" would lie in a path of {1} signs, more than Windows takes.'
            importDirLink = '"{0}" points to another folder or file (a shortcut, a link): the launcher does not follow it when it copies.'
            importDirChanged = '"{0}" changed while it was copied. End the game that uses this folder and try again.'
            takeFailed = '! "{0}" was not taken over: {1} Nothing was copied, the original is as it was.'
            restoreWhole = '  ·  whole folder of "{0}", before the fix'
            askRestoreWhole = 'The whole folder of the save "{0}" comes back as this copy has it ({1:n0} files, {2}):{5}{3}{5}{5}What is there now is moved to{5}{4}{5}first. It is replaced only when every file of the copy has been copied and compared with its checksum.'
            restoreWholeDone = 'Folder of the save "{0}" brought back (copy of {1}, {2:n0} files). What was there now lies in {3}'
            sdNoSaves = 'No saved game was found in this folder: the game will begin a new one in it.'
            sdSeveral = 'Several folders in here hold saved games ({0}): the launcher cannot tell which one is meant, and passes the folder itself. The game finds no saved game in it and begins a new one. Leave only one of them in this save.'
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
# ---- How a save's folder is laid out ----
# A runtime of this family keeps a title's saves in
#   <data folder>\<title id>\saves\<user>\<configuration>\<container>~<hash>\v<N>\{0, 1, ..., manifest}
# <title id> is the title's id from its MicrosoftGame.config (eight signs of 0-9 and A-F); <user>
# is one and the same in every runtime (sixteen such signs: $script:saveUser); <configuration> is
# the service configuration the title itself names (a GUID's text, or `default`); a container is
# a folder with its versions (v1, v2, ...) in it. Beside `saves` the title's folder holds what
# else the runtime keeps of the title (storage, temp, its logs).
$script:saveUser = '0009000000000001'
# The names of the folders in `$dir` (none where it cannot be read).
function Get-SubNames($dir) { try { @([IO.Directory]::GetDirectories("$dir") | ForEach-Object { [IO.Path]::GetFileName($_) }) } catch { @() } }
# The folders in `$dir` that are named as a title's id is and have a folder `saves` in them:
# their names. Where there is one, `$dir` is laid out as a runtime looks for a title's saves.
function Get-SaveTitles($dir) {
    @(Get-SubNames $dir | Where-Object { $_ -match '^[0-9A-Fa-f]{8}$' -and [IO.Directory]::Exists([IO.Path]::Combine("$dir", $_, 'saves')) } | Sort-Object)
}
# The users' folders in the folder `$saves` that hold a save (a configuration's folder with a
# container in it): their names.
function Get-SaveUsers($saves) {
    foreach ($user in @(Get-SubNames $saves | Where-Object { $_ -match '^[0-9A-Fa-f]{16}$' } | Sort-Object)) {
        $at = [IO.Path]::Combine("$saves", $user)
        foreach ($config in @(Get-SubNames $at)) {
            if (@(Get-SubNames ([IO.Path]::Combine($at, $config)) | Where-Object { $_ -notlike '*.gone' }).Count) { $user; break }
        }
    }
}
# The containers in `$dir`, as a runtime names them: folders <name>~<sixteen signs> with a version in them.
function Get-SaveContainers($dir) {
    @(Get-SubNames $dir | Where-Object { $_ -match '~[0-9A-Fa-f]{16}$' -and @(Get-SubNames ([IO.Path]::Combine("$dir", $_)) | Where-Object { $_ -match '^v[1-9][0-9]*$' }).Count } | Sort-Object)
}
# How the folder `$dir` of a save is laid out, and which folder a runtime has to be given for it.
# Its `kind`:
#   ok       it has a title's folder with `saves` in it (`titles`), where a runtime looks;
#   user     that, but the saves in it lie in another user's folder than the one a runtime reads
#            (`users`): the game finds none of them;
#   empty    no file anywhere in it (a save to begin a new game in);
#   deeper   a title's folder lies further down, at most three levels (`inner`: the way to the
#            folder it lies in): the save was unpacked with a level too many;
#   above    levels are missing at the top: the folder itself is what a title's folder is (`level`
#            'title': `saves` lies in it with a user's folder in that), or what `saves` is ('saves':
#            a user's folder with saves lies in it), or what a user's folder is ('user': a
#            configuration's folder with containers), or what a configuration's folder is
#            ('config': containers). `sign` is the folder in it that shows that, `items` what
#            belongs one level up;
#   several  more than one place in it holds saves and none of them is where a runtime looks
#            (`found`): which is meant cannot be known;
#   none     there are files in it, and it is none of these.
# A title's folder that lies where a runtime looks and holds no save yet does not count against
# a place elsewhere in the folder that does hold some: a start with a folder laid out wrongly
# makes such a one (`fresh`). Where both hold saves, the folder is `ok` (that is what the game
# reads), and the other places are named in `strays`.
# `data` is the folder to pass: for `deeper` the one further down, for every other kind `$dir`
# as it was given (so what is laid out rightly, and what holds nothing a runtime would find, is
# passed as it always was).
# Only the names of folders are looked at, never a file's contents, and of the folders further
# down no more than a few hundred: a folder someone put there by hand may hold anything, and
# this is asked each time the list is drawn.
function Get-SaveShape($dir) {
    $shape = @{ kind = 'none'; data = "$dir"; inner = ''; titles = @(); found = @(); level = ''; sign = ''; items = @(); users = @(); fresh = $false; strays = @() }
    $root = "$dir".TrimEnd('\')
    if (-not [IO.Directory]::Exists($root)) { $shape.kind = 'empty'; return $shape }
    # Where a runtime looks: the titles' folders, and the users' folders in them that hold a save.
    $titles = @(Get-SaveTitles $root)
    $users = @(foreach ($title in $titles) { Get-SaveUsers ([IO.Path]::Combine($root, $title, 'saves')) }) | Select-Object -Unique
    $users = @($users)
    if (-not $titles.Count) {
        # (Whether there is any file: the look ends at the first one, and is closed there, since a
        # folder that is still being looked through cannot be renamed. One that cannot be looked
        # for is taken as there.)
        $any = $true
        try {
            $files = [IO.Directory]::EnumerateFiles($root, '*', 'AllDirectories').GetEnumerator()
            try { $any = $files.MoveNext() } finally { $files.Dispose() }
        } catch { }
        if (-not $any) { $shape.kind = 'empty'; return $shape }
    }
    # Elsewhere in it. Further down: the folders one, two and three levels down that are laid out
    # as a runtime looks for them (what lies in such a one, and in a title's folder, is not looked at).
    $places = @(); $level = @($root); $left = 400
    for ($depth = 1; $depth -le 3 -and $level.Count -and $left -gt 0; $depth++) {
        $next = @()
        foreach ($folder in $level) {
            foreach ($name in @(Get-SubNames $folder)) {
                if ($depth -eq 1 -and $titles -contains $name) { continue }
                if ($left -le 0) { break }
                $left--
                $one = [IO.Path]::Combine($folder, $name)
                $in = @(Get-SaveTitles $one)
                if (-not $in.Count) { $next += $one; continue }
                $held = @(foreach ($title in $in) { Get-SaveUsers ([IO.Path]::Combine($one, $title, 'saves')) }) | Select-Object -Unique
                $places += @{ kind = 'deeper'; dir = $one; way = $one.Substring($root.Length + 1); titles = $in; users = @($held); holds = [bool]@($held).Count }
            }
        }
        $level = $next
    }
    # And the folder itself, where it is what lies one or more levels further down in a save.
    $in = @(Get-SubNames ([IO.Path]::Combine($root, 'saves')) | Where-Object { $_ -match '^[0-9A-Fa-f]{16}$' })
    if ($in.Count) { $places += @{ kind = 'above'; level = 'title'; way = 'saves'; items = @(); holds = [bool]@(Get-SaveUsers ([IO.Path]::Combine($root, 'saves'))).Count } }
    else {
        $held = @(Get-SaveUsers $root)
        if ($held.Count) { $places += @{ kind = 'above'; level = 'saves'; way = $held[0]; items = $held; holds = $true } }
        else {
            $configs = @(Get-SubNames $root | Where-Object { ($_ -match '^[0-9A-Fa-f]{8}(-[0-9A-Fa-f]{4}){3}-[0-9A-Fa-f]{12}$' -or $_ -eq 'default') -and @(Get-SaveContainers ([IO.Path]::Combine($root, $_))).Count } | Sort-Object)
            if ($configs.Count) { $places += @{ kind = 'above'; level = 'user'; way = $configs[0]; items = $configs; holds = $true } }
            else {
                $containers = @(Get-SaveContainers $root)
                if ($containers.Count) { $places += @{ kind = 'above'; level = 'config'; way = $containers[0]; items = $containers; holds = $true } }
            }
        }
    }
    $holders = @($places | Where-Object { $_.holds })
    if ($titles.Count -and $users.Count) {
        $shape.kind = $(if ($users -contains $script:saveUser) { 'ok' } else { 'user' })
        $shape.titles = $titles; $shape.users = $users; $shape.strays = @($holders | ForEach-Object { $_.way } | Sort-Object)
        return $shape
    }
    # (Places that hold saves go before places that only look like one.)
    $pick = @(if ($holders.Count) { $holders } elseif (-not $titles.Count) { $places })
    if ($pick.Count -gt 1) { $shape.kind = 'several'; $shape.found = @($pick | ForEach-Object { $_.way } | Sort-Object); return $shape }
    if ($pick.Count -eq 1) {
        $place = $pick[0]
        $shape.kind = $place.kind; $shape.fresh = [bool]$titles.Count; $shape.found = @($place.way)
        if ($place.kind -eq 'deeper') { $shape.data = $place.dir; $shape.inner = $place.way; $shape.titles = $place.titles; $shape.users = $place.users }
        else { $shape.level = $place.level; $shape.sign = $place.way; $shape.items = @($place.items); $shape.titles = $titles }
        return $shape
    }
    if ($titles.Count) { $shape.kind = 'ok'; $shape.titles = $titles }
    $shape
}
# The folder a runtime is given for the launcher's save `$name`: the save's own folder, or the
# one in it that holds the title's saves.
function Get-SaveData($name) { (Get-SaveShape (Join-Path $savesDir "$name")).data }
# How the folder of the save `$name` is put right, where it is `deeper` or `above` (`$shape`):
# whether that `can` be done (and `why` not), and what is moved, each way from the save's folder
# on: `aside` (a title's folder that a start made where a runtime looks, and that holds no save:
# renamed, with the time in its name, so that the one with the saves can take its place), the
# levels to `make`, the `moves` (from, to), and the `wrappers` that are removed if they are left
# empty. `text` says the moves.
# A level that is missing is built only from names that are certain: the title's id is the one of
# the game chosen (its MicrosoftGame.config), or the one a start has already made a folder of in
# this save; the user's folder is the one every runtime reads. The configuration's name is the
# title's own and is written nowhere else: containers that lie in the save's folder without it
# cannot be put right here.
function Get-SaveFix($name, $shape, [datetime]$now = (Get-Date)) {
    $fix = @{ can = $false; why = ''; aside = @(); make = ''; moves = @(); wrappers = @(); text = '' }
    $root = (Join-Path $savesDir "$name").TrimEnd('\')
    $stamp = $now.ToString('yyyyMMdd-HHmmss', $inv)
    if ($shape.kind -eq 'deeper') {
        foreach ($title in @($shape.titles)) {
            if (Test-Path -LiteralPath ([IO.Path]::Combine($root, $title))) { $fix.aside += @{ from = $title; to = "$title.before-fix-$stamp" } }
            $fix.moves += @{ from = "$($shape.inner)\$title"; to = $title }
        }
        $way = "$($shape.inner)"; while ($way) { $fix.wrappers += $way; $way = "$([IO.Path]::GetDirectoryName($way))" }
    } elseif ($shape.kind -eq 'above') {
        if ($shape.level -eq 'config') { $fix.why = T 'fixWhyConfig'; return $fix }
        $id = "$((Get-GameTitle).id)".Trim().ToUpperInvariant(); if ($id -notmatch '^[0-9A-F]{8}$') { $id = '' }
        $here = @($shape.titles)
        if ($id -and $here.Count -and $here -notcontains $id) { $fix.why = T 'fixWhyTitles' @($id, ($here -join ', ')); return $fix }
        if (-not $id -and $here.Count -eq 1) { $id = $here[0] }
        if (-not $id) {
            # (Which id the launcher's other saves have, where they have one and the same: said, not taken.)
            $ids = @(); $from = ''
            foreach ($other in @(Get-Saves | Where-Object { $_ -ne $name })) {
                foreach ($title in @((Get-SaveShape (Join-Path $savesDir $other)).titles)) { if ($ids -notcontains $title) { $ids += $title; if (-not $from) { $from = $other } } }
            }
            $fix.why = (T 'fixWhyTitle') + $(if ($ids.Count -eq 1) { ' ' + (T 'fixWhyTitleId' @($ids[0], $from)) } else { '' })
            return $fix
        }
        $fix.make = switch ($shape.level) { 'title' { $id } 'saves' { "$id\saves" } default { "$id\saves\$($script:saveUser)" } }
        $items = if ($shape.level -eq 'title') { @([IO.Directory]::GetFileSystemEntries($root) | ForEach-Object { [IO.Path]::GetFileName($_) } | Where-Object { $_ -ne $id } | Sort-Object) } else { @($shape.items) }
        if (Test-Path -LiteralPath ([IO.Path]::Combine($root, $id))) { $fix.aside += @{ from = $id; to = "$id.before-fix-$stamp" } }
        # (A path that would grow longer than Windows takes is not begun.)
        $longest = ''
        foreach ($item in $items) {
            $at = [IO.Path]::Combine($root, $item)
            foreach ($path in @($at) + @($(if ([IO.Directory]::Exists($at)) { try { [IO.Directory]::GetFileSystemEntries($at, '*', 'AllDirectories') } catch { } }))) { if ("$path".Length -gt $longest.Length) { $longest = "$path" } }
            $fix.moves += @{ from = $item; to = "$($fix.make)\$item" }
        }
        if ($longest.Length + $fix.make.Length + 1 -ge 260) { $fix.why = T 'fixWhyLong' @($longest.Substring($root.Length + 1), ($longest.Length + $fix.make.Length + 1)); return $fix }
    } else { return $fix }
    $fix.can = $true
    $said = @(@($fix.aside) + @($fix.moves) | ForEach-Object { T 'fixMove' @($_.from, $_.to) })
    $fix.text = $(if ($said.Count -gt 6) { (@($said[0..4]) -join '; ') + '; ' + (T 'fixMore' @($said.Count - 5)) } else { $said -join '; ' })
    $fix
}
# What the tab says under a save's size of how its folder is laid out ('' where it is as a
# runtime looks for it, or empty): what is wrong, which folder the game is given, and for a
# folder that can be put right (`$fix`: Get-SaveFix) that it can, else why not.
function Get-SaveNote($name, $shape, $fix = $null) {
    $said = ''
    if ($shape.kind -eq 'deeper') { $said = T 'sdDeeper' @($shape.inner) }
    elseif ($shape.kind -eq 'above') { $said = T 'sdAbove' @($name, (T "sdAt$($shape.level)" @($shape.sign)), $script:saveUser) }
    elseif ($shape.kind -eq 'none') { return T 'sdNoSaves' }
    elseif ($shape.kind -eq 'several') { return T 'sdSeveral' @(@($shape.found) -join ', ') }
    elseif ($shape.kind -eq 'user') { $said = T 'sdUser' @((@($shape.users) -join ', '), $script:saveUser) }
    if ($shape.kind -in 'ok', 'user') { return ("$said " + $(if (@($shape.strays).Count) { T 'sdStray' @((@($shape.strays) -join ', '), (@($shape.titles) -join ', ')) } else { '' })).Trim() }
    if (-not $said) { return '' }
    if (-not $fix) { $fix = Get-SaveFix $name $shape }
    "$said " + $(if ($fix.can) { T 'sdFixCan' @($fix.text) } else { T 'sdFixCannot' @($fix.why) })
}
# Every file under the folder `$data`, as paths from it on; and every folder under it.
function Get-AllFiles($data) {
    try { $data = [IO.Path]::GetFullPath("$data").TrimEnd('\') } catch { return }
    if (-not [IO.Directory]::Exists($data)) { return }
    [IO.Directory]::GetFiles($data, '*', 'AllDirectories') | ForEach-Object { $_.Substring($data.Length + 1) } | Sort-Object
}
function Get-AllFolders($data) {
    try { $data = [IO.Path]::GetFullPath("$data").TrimEnd('\') } catch { return }
    if (-not [IO.Directory]::Exists($data)) { return }
    [IO.Directory]::GetDirectories($data, '*', 'AllDirectories') | ForEach-Object { $_.Substring($data.Length + 1) } | Sort-Object
}
# Where the copies of the whole folder of the save `$name` lie (made before its folder is put
# right): among the backups, in a folder named by the save, with a few signs of its name's
# checksum behind it to tell two names apart that are written alike there.
function Get-WholePlace($name) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { $mark = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes("$name".ToLowerInvariant())), 0, 4).Replace('-', '').ToLowerInvariant() } finally { $sha.Dispose() }
    Join-Path $backupsDir ("save-" + (("$name" -replace '[^A-Za-z0-9_.-]+', '-').Trim('-')) + "-$mark")
}
# A save renamed from `$from` to `$to`: the copies of its whole folder go with it, to the place of
# the new name, so that they stay listed with it and can be brought back there. Where copies lie
# at that place already (of a save of that name from before), they stay, and each copy is moved in
# beside them, with -2, -3 behind its name where that name is taken. What came of it: `moved`
# (how many copies), `place` (where they lie now: the new place; the old one where not all could
# be moved) and `why` ('' when all went).
function Move-WholeCopies($from, $to) {
    $result = @{ moved = 0; place = ''; why = '' }
    $old = Get-WholePlace $from; $new = Get-WholePlace $to
    if ($old.Equals($new, [StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $old -PathType Container)) { return $result }
    $copies = { param($dir) @(Get-ChildItem -LiteralPath $dir -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^\d{8}-\d{6}(-\d+)?$' }).Count }
    try {
        if (-not (Test-Path -LiteralPath $new)) { [IO.Directory]::Move($old, $new); $result.moved = & $copies $new; $result.place = $new; return $result }
        foreach ($dir in @(Get-ChildItem -LiteralPath $old -Directory)) {
            # (A copy's name is its time, with -2, -3 behind it where a second had more than one.)
            $stem = $dir.Name -replace '^(\d{8}-\d{6})-\d+$', '$1'; $name = $dir.Name; $n = 1
            while (Test-Path -LiteralPath (Join-Path $new $name)) { $n++; $name = "$stem-$n" }
            [IO.Directory]::Move($dir.FullName, (Join-Path $new $name))
            if ($name -match '^\d{8}-\d{6}(-\d+)?$') { $result.moved++ }
        }
        if (-not @([IO.Directory]::GetFileSystemEntries($old)).Count) { [IO.Directory]::Delete($old) }
        $result.place = $new
    } catch {
        $why = $_.Exception; while ($why.InnerException) { $why = $why.InnerException }
        $result.why = "$($why.Message)".Trim(); $result.place = $old
    }
    $result
}
# The folder of the save `$name` put back as the copy `$backup` has it (one of Get-Backups, made
# of the whole folder): its files are copied to a folder beside the saves and each compared with
# the size and SHA-256 its manifest names; only when all match does the folder that is there now
# go to the deleted saves (with the time in its name, as a deleted save does) and the copy take
# its place. What came of it: `state` ('done' or 'failed', with `why`), how many `files`, and
# where the folder from before went (`aside`).
function Restore-SaveFolder($backup, $name, [datetime]$now = (Get-Date)) {
    $result = @{ state = 'failed'; files = 0; why = ''; aside = '' }
    $stamp = $now.ToString('yyyyMMdd-HHmmss', $inv)
    $target = Join-Path $savesDir "$name"; $stage = Join-Path $savesGone ".restoring $name $stamp"; $moved = ''
    try {
        if (-not "$name" -or "$name".IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0) { throw (T 'restoreGone' @("$($backup.name)")) }
        [void][IO.Directory]::CreateDirectory($stage)
        $unfit = [IO.Path]::GetInvalidFileNameChars()
        foreach ($f in @($backup.files)) {
            $parts = @("$($f.path)" -split '[\\/]')
            if (@($parts | Where-Object { -not "$_".Trim() -or "$_".Trim('.') -eq '' -or "$_".IndexOfAny($unfit) -ge 0 }).Count) { throw (T 'restoreBadPath' @("$($f.path)")) }
            $to = [IO.Path]::Combine($stage, ($parts -join '\'))
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($to))
            [IO.File]::Copy([IO.Path]::Combine("$($backup.dir)", ($parts -join '\')), $to)
            if ((New-Object IO.FileInfo $to).Length -ne [long]$f.size -or (Get-Sha256 $to) -ne "$($f.sha256)".ToLowerInvariant()) { throw (T 'restoreBad' @("$($f.path)")) }
        }
        foreach ($folder in @($backup.folders)) {
            $parts = @("$folder" -split '[\\/]')
            if (@($parts | Where-Object { -not "$_".Trim() -or "$_".Trim('.') -eq '' -or "$_".IndexOfAny($unfit) -ge 0 }).Count) { continue }
            [void][IO.Directory]::CreateDirectory([IO.Path]::Combine($stage, ($parts -join '\')))
        }
        if ([IO.Directory]::Exists($target)) {
            $aside = Join-Path $savesGone "$name $stamp"; $n = 1
            while (Test-Path -LiteralPath $aside) { $n++; $aside = Join-Path $savesGone "$name $stamp-$n" }
            [IO.Directory]::Move($target, $aside); $moved = $aside
        }
        [IO.Directory]::Move($stage, $target)
        $result.state = 'done'; $result.files = @($backup.files).Count; $result.aside = $moved
    } catch {
        $why = $_.Exception; while ($why.InnerException) { $why = $why.InnerException }
        $result.why = "$($why.Message)".Trim()
        try { if ($moved -and -not [IO.Directory]::Exists($target)) { [IO.Directory]::Move($moved, $target); $moved = '' } } catch { }
        $result.aside = $moved
        try { if ([IO.Directory]::Exists($stage)) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction Stop } } catch { }
    }
    $result
}
# The folder of the save `$name` put right, where it is laid out with a level too many or too
# few and that can be done (Get-SaveFix). Not while a runtime runs, never under the game's
# folder, and nothing outside the save's own folder is touched. First the whole folder as it is
# is copied to the backups (Backup-Saves, read again and compared as every backup is; it is
# listed on the tab with the save selected and can be brought back there); a copy that fails
# stops it there. Then the folders are moved, each a rename. After that the folder has to be laid
# out as a runtime reads it: if it is not, or a move fails, every move is taken back, and where
# the folder is then not as its copy has it, it is put back from the copy. One line and one entry
# in the history say what was moved.
# Of a folder that is not laid out so and cannot be put right, the line says what is wrong.
# What came of it: `state` ('nothing': nothing to do, or nothing may be written; 'fixed';
# 'cannot'; 'running'; 'failed') and the `shape` the folder has afterwards.
function Repair-SaveShape($name) {
    $dir = Join-Path $savesDir "$name"
    $shape = Get-SaveShape $dir
    $result = @{ state = 'nothing'; shape = $shape }
    # (A picture or a printed line writes nothing.)
    if (-not "$name" -or -not $keep) { return $result }
    if ($shape.kind -notin 'deeper', 'above') {
        $note = Get-SaveNote $name $shape
        if ($note) { Say (T 'saveWrong' @($name, $note)) }
        return $result
    }
    if (Test-Running) { Say (T 'fixRuns' @($name)); $result.state = 'running'; return $result }
    $fix = Get-SaveFix $name $shape
    if ($fix.can -and (Test-Within $dir (Get-Game))) { $fix.can = $false; $fix.why = T 'fixWhyGame' }
    if ($fix.can) { $info = Get-SaveInfo $dir; if ($info.files -gt 20000 -or $info.bytes -gt 2GB) { $fix.can = $false; $fix.why = T 'fixWhyBig' @($info.files, (T 'sMb' @($info.bytes / 1MB))) } }
    if (-not $fix.can) { Say (T 'saveWrong' @($name, (Get-SaveNote $name $shape $fix))); $result.state = 'cannot'; return $result }
    $root = [IO.Path]::GetFullPath($dir).TrimEnd('\'); $place = Get-WholePlace $name
    $made = Backup-Saves $root $place ([int]$config.backupKeep) '' (Get-Date) '' $name
    if ($made.state -eq 'failed') { Say (T 'fixNoCopy' @($name, $made.why)); $result.state = 'failed'; return $result }
    $backup = if ($made.name) { @(Get-Backups $place | Where-Object { $_.name -eq $made.name }) | Select-Object -First 1 } else { $null }
    $done = @(); $why = ''
    try {
        $move = { param($from, $to)
            $a = [IO.Path]::Combine($root, $from); $b = [IO.Path]::Combine($root, $to)
            if ([IO.Directory]::Exists($a)) { [IO.Directory]::Move($a, $b) } else { [IO.File]::Move($a, $b) }
            @{ what = 'move'; from = $a; to = $b } }
        foreach ($one in $fix.aside) { $done += & $move $one.from $one.to }
        $at = $root
        foreach ($part in @("$($fix.make)" -split '\\' | Where-Object { $_ })) { $at = [IO.Path]::Combine($at, $part); if (-not [IO.Directory]::Exists($at)) { [void][IO.Directory]::CreateDirectory($at); $done += @{ what = 'made'; dir = $at } } }
        foreach ($one in $fix.moves) { $done += & $move $one.from $one.to }
        foreach ($wrapper in $fix.wrappers) {
            $at = [IO.Path]::Combine($root, $wrapper)
            if ([IO.Directory]::Exists($at) -and -not @([IO.Directory]::GetFileSystemEntries($at)).Count) { [IO.Directory]::Delete($at); $done += @{ what = 'gone'; dir = $at } }
        }
        $after = Get-SaveShape $dir
        if ($after.kind -notin 'ok', 'user') { throw (T 'fixNotOk') }
        $result.shape = $after
    } catch {
        $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }
        $why = "$($e.Message)".Trim(); if (-not $why) { $why = "$e" }
    }
    if (-not $why) {
        Say (T 'fixDone' @($name, $fix.text, $(if ($backup) { $backup.dir } else { '-' })))
        Add-History 'save' 'hSaveFix' @($name, $fix.text)
        $note = Get-SaveNote $name $result.shape
        if ($note) { Say (T 'saveWrong' @($name, $note)) }
        $result.state = 'fixed'
        return $result
    }
    # The way back: every move taken back, the last one first.
    $stuck = ''
    for ($i = $done.Count - 1; $i -ge 0; $i--) {
        $one = $done[$i]
        try {
            if ($one.what -eq 'move') { if ([IO.Directory]::Exists($one.to)) { [IO.Directory]::Move($one.to, $one.from) } else { [IO.File]::Move($one.to, $one.from) } }
            elseif ($one.what -eq 'made') { if ([IO.Directory]::Exists($one.dir) -and -not @([IO.Directory]::GetFileSystemEntries($one.dir)).Count) { [IO.Directory]::Delete($one.dir) } }
            else { [void][IO.Directory]::CreateDirectory($one.dir) }
        } catch { $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }; $stuck = "$($e.Message)".Trim() }
    }
    # (Whether it is as its copy has it: the same files of the same sizes. If not, the copy is brought back whole.)
    if ($backup) {
        $now = @{}; foreach ($path in @(Get-AllFiles $root)) { $now["$path".ToLowerInvariant()] = (New-Object IO.FileInfo ([IO.Path]::Combine($root, $path))).Length }
        $same = $now.Count -eq @($backup.files).Count
        foreach ($f in @($backup.files)) { if ($now["$($f.path)".ToLowerInvariant()] -ne [long]$f.size) { $same = $false } }
        if (-not $same) { $back = Restore-SaveFolder $backup $name; $stuck = $(if ($back.state -eq 'done') { '' } else { "$($back.why)" }) }
    }
    if ($stuck) { Say (T 'fixStuck' @($name, $why, $stuck, $(if ($backup) { $backup.dir } else { '-' }))) } else { Say (T 'fixFailed' @($name, $why)) }
    $result.state = 'failed'; $result.shape = Get-SaveShape $dir
    $result
}
# ---- A save as an archive ----
# Out: the saves of the save `$name` (what lies in the `saves` folders of its titles) packed into
# the archive `$zip`, laid out as a runtime reads them, the title's folder at the archive's root
# (<title id>/saves/...). What else a runtime keeps beside them stays out: its logs, crash dumps
# and what it collects in temp can name this computer and its folders, and the title's picture
# settings are this computer's. Unfinished versions of a container and what a runtime has marked
# as deleted stay out as well. The archive is written beside its place first and renamed when it
# is whole. What came of it: `state` ('done', 'none': nothing to pack, 'failed' with `why`), how
# many `files` and `bytes`.
function Export-Save($name, $zip) {
    $result = @{ state = 'none'; files = 0; bytes = 0.0; why = '' }
    $shape = Get-SaveShape (Join-Path $savesDir "$name")
    if ($shape.kind -notin 'ok', 'user', 'deeper') { return $result }
    $part = "$zip.partial"
    try {
        Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
        $data = [IO.Path]::GetFullPath($shape.data).TrimEnd('\')
        $list = @()
        foreach ($title in @($shape.titles)) {
            $saves = [IO.Path]::Combine($data, $title, 'saves')
            foreach ($file in @([IO.Directory]::GetFiles($saves, '*', 'AllDirectories') | Sort-Object)) {
                $rest = $file.Substring($saves.Length + 1)
                if (@($rest -split '\\' | Where-Object { $_ -match '\.(new|gone)$' }).Count -or $rest -match '\.(log|dmp|tmp)$') { continue }
                $list += @{ from = $file; entry = ("$($title.ToUpperInvariant())/saves/" + $rest.Replace('\', '/')) }
            }
        }
        if (-not $list.Count) { return $result }
        if (Test-Path -LiteralPath $part) { Remove-Item -LiteralPath $part -Force -ErrorAction Stop }
        $archive = [IO.Compression.ZipFile]::Open($part, 'Create')
        try { foreach ($one in $list) { [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $one.from, $one.entry, 'Optimal'); $result.files++; $result.bytes += (New-Object IO.FileInfo $one.from).Length } } finally { $archive.Dispose() }
        if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force -ErrorAction Stop }
        [IO.File]::Move($part, $zip)
        $result.state = 'done'
    } catch {
        $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }
        $result.state = 'failed'; $result.why = "$($e.Message)".Trim()
        try { if (Test-Path -LiteralPath $part) { Remove-Item -LiteralPath $part -Force -ErrorAction Stop } } catch { }
    }
    $result
}
# In: the archive `$zip` unpacked into a new save. Its name is the archive's (what a folder may
# not be named by left out), with a number behind it where a save of that name is there: an
# archive is never unpacked over a save. Nothing of an archive is trusted: an entry that would
# leave the new folder (a path from a drive or the root on, or one with `..` in it), or that is
# named as Windows names no file, stops it before anything is unpacked, as do more files or more
# bytes than a save can be (`$mostFiles`, `$mostBytes`) and a path that would be longer than
# Windows takes; an entry that turns out larger than it said stops it while it is unpacked. It is
# unpacked beside the saves and takes its place among them only when it is whole. What came of
# it: `state` ('done' or 'failed', with `why`), the `name` of the new save, how many `files` and `bytes`.
function Import-Save($zip, $mostFiles = 20000, $mostBytes = 2GB) {
    $result = @{ state = 'failed'; name = ''; files = 0; bytes = 0.0; why = '' }
    $stage = ''
    try {
        Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
        $unfit = [IO.Path]::GetInvalidFileNameChars()
        $wanted = (-join @([IO.Path]::GetFileNameWithoutExtension("$zip").ToCharArray() | Where-Object { $unfit -notcontains $_ })).Trim().TrimEnd('.')
        if ($wanted.Length -gt 60) { $wanted = $wanted.Substring(0, 60).Trim().TrimEnd('.') }
        if (-not $wanted) { $wanted = T 'saveName' @(1) }
        $name = Get-FreeName $wanted
        $target = Join-Path $savesDir $name
        $stage = Join-Path $savesGone (".importing $name " + (Get-Date).ToString('yyyyMMdd-HHmmss', $inv))
        $archive = [IO.Compression.ZipFile]::OpenRead("$zip")
        try {
            # What it holds, looked at before anything is unpacked.
            $list = @(); $bytes = 0.0
            foreach ($entry in $archive.Entries) {
                $path = "$($entry.FullName)".Replace('\', '/')
                if (-not $path -or $path.EndsWith('/')) { continue }
                $parts = @($path -split '/')
                if ($path.StartsWith('/') -or $path.Contains(':') -or @($parts | Where-Object { -not "$_".Trim() -or "$_".Trim('.') -eq '' -or "$_" -ne "$_".TrimEnd(' ', '.') -or "$_".IndexOfAny($unfit) -ge 0 -or "$_" -match '^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\.|$)' }).Count) { throw (T 'importBadEntry' @($entry.FullName)) }
                # (As long as it may be where it is unpacked first, too.)
                $long = [math]::Max($target.Length, $stage.Length) + 1 + $path.Length
                if ($long -ge 260) { throw (T 'importLong' @($path, $long)) }
                $bytes += [double]$entry.Length
                $list += @{ entry = $entry; rest = ($parts -join '\'); size = [long]$entry.Length }
                if ($list.Count -gt $mostFiles -or $bytes -gt $mostBytes) { throw (T 'importBig' @($mostFiles, (T 'sMb' @($mostBytes / 1MB)))) }
            }
            if (-not $list.Count) { throw (T 'importNone') }
            New-Item -ItemType Directory -Force $savesDir, $savesGone | Out-Null
            $full = [IO.Path]::GetFullPath($stage).TrimEnd('\') + '\'
            $buffer = New-Object byte[] 81920
            foreach ($one in $list) {
                $to = [IO.Path]::GetFullPath([IO.Path]::Combine($stage, $one.rest))
                if (-not $to.StartsWith($full, [StringComparison]::OrdinalIgnoreCase)) { throw (T 'importBadEntry' @($one.entry.FullName)) }
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($to))
                $in = $one.entry.Open()
                try {
                    $out = [IO.File]::Open($to, 'CreateNew', 'Write', 'None')
                    try {
                        $written = 0L
                        while (($read = $in.Read($buffer, 0, $buffer.Length)) -gt 0) {
                            $written += $read
                            if ($written -gt $one.size) { throw (T 'importBadEntry' @($one.entry.FullName)) }
                            $out.Write($buffer, 0, $read)
                        }
                    } finally { $out.Dispose() }
                } finally { $in.Dispose() }
                $result.files++; $result.bytes += $written
            }
        } finally { $archive.Dispose() }
        if (Test-Path -LiteralPath $target) { throw (T 'sdBadName') }
        [IO.Directory]::Move($stage, $target); $stage = ''
        $result.state = 'done'; $result.name = $name
    } catch {
        $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }
        $result.state = 'failed'; $result.why = "$($e.Message)".Trim()
    }
    try { if ($stage -and (Test-Path -LiteralPath $stage)) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction Stop } } catch { }
    $result
}
# ---- A save from a folder ----
# What the folder `$dir` holds of a runtime's saves, for an import from it (Import-SaveFolder), by
# the names of its folders (no file is read): its `level`, the folder `dir` that was taken, the
# `parts` that are copied (each a folder `from`, and the way `to` in the new save where it goes),
# and `why` not, where it cannot be taken. The levels, as a runtime lays them out
# (<data folder>\<title id>\saves\<user>\<configuration>\<container>):
#   data    a data folder: titles' folders with saves in them, each copied whole to its name
#           (what lies loose beside them, a runtime's logs, stays out);
#   title   a title's folder (`saves`, with a user's folder that holds saves in it): to <title id>;
#   saves   a folder `saves`: to <title id>\saves;
#   user    a user's folder (configurations' folders with containers): to <title id>\saves\<user>;
#   config  a configuration's folder (containers): to <title id>\saves\<user>\<its name>.
# A name above the folder chosen is taken from the folders it lies in where they are named so
# (a title's id: eight signs of 0-9 and A-F; a user's: sixteen), else the title's id is the one of
# the game chosen and the user's the one every runtime reads. The configuration's name is written
# nowhere else: a folder of containers is taken only where it is named as a configuration is.
# Where the folder is none of these, the folders in it are looked at for a data folder, a title's
# folder or `saves` (a launcher's or a runtime's own folder, with its `data` in it): one of them
# is taken; where there are several, which is meant cannot be known, and they are named in `why`.
function Find-SaveSource($dir, [switch]$Here) {
    $src = @{ level = ''; dir = ''; parts = @(); why = '' }
    try { $root = [IO.Path]::GetFullPath("$dir").TrimEnd('\') } catch { return $src }
    if (-not [IO.Directory]::Exists($root)) { return $src }
    $src.dir = $root
    # (The names of the folder and of those it lies in, the nearest first.)
    $names = @(); $at = $root
    for ($i = 0; $i -lt 4; $i++) { $names += $(if ($at) { "$([IO.Path]::GetFileName($at))" } else { '' }); if ($at) { $at = [IO.Path]::GetDirectoryName($at) } }
    $id = "$((Get-GameTitle).id)".Trim().ToUpperInvariant(); if ($id -notmatch '^[0-9A-F]{8}$') { $id = '' }
    $cfgName = '^([0-9A-Fa-f]{8}(-[0-9A-Fa-f]{4}){3}-[0-9A-Fa-f]{12}|default)$'
    $titleOf = { param($name) if ("$name" -match '^[0-9A-Fa-f]{8}$') { "$name".ToUpperInvariant() } else { $id } }
    $userOf = { param($name) if ("$name" -match '^[0-9A-Fa-f]{16}$') { "$name" } else { $script:saveUser } }
    $titles = @(Get-SaveTitles $root | Where-Object { @(Get-SaveUsers ([IO.Path]::Combine($root, $_, 'saves'))).Count })
    if ($titles.Count) { $src.level = 'data'; $src.parts = @($titles | ForEach-Object { @{ from = [IO.Path]::Combine($root, $_); to = $_ } }); return $src }
    $title = ''; $to = ''
    if (@(Get-SaveUsers ([IO.Path]::Combine($root, 'saves'))).Count) { $src.level = 'title'; $title = & $titleOf $names[0]; $to = $title }
    elseif (@(Get-SaveUsers $root).Count) { $src.level = 'saves'; $title = & $titleOf $names[1]; $to = "$title\saves" }
    elseif (@(Get-SubNames $root | Where-Object { $_ -match $cfgName -and @(Get-SaveContainers ([IO.Path]::Combine($root, $_))).Count }).Count) {
        $src.level = 'user'; $title = & $titleOf $(if ($names[1] -eq 'saves') { $names[2] } else { '' }); $to = "$title\saves\$(& $userOf $names[0])"
    } elseif (@(Get-SaveContainers $root).Count) {
        $src.level = 'config'
        if ($names[0] -notmatch $cfgName) { $src.why = T 'fixWhyConfig'; return $src }
        $title = & $titleOf $(if ($names[2] -eq 'saves') { $names[3] } else { '' }); $to = "$title\saves\$(& $userOf $names[1])\$($names[0])"
    }
    if ($src.level) {
        if (-not $title) { $src.why = T 'fixWhyTitle'; return $src }
        $src.parts = @(@{ from = $root; to = $to })
        return $src
    }
    if ($Here) { return $src }
    $found = @()
    foreach ($name in @(Get-SubNames $root | Sort-Object | Select-Object -First 400)) {
        $one = Find-SaveSource ([IO.Path]::Combine($root, $name)) -Here
        if ($one.level -in 'data', 'title', 'saves') { $found += $one }
    }
    if ($found.Count -gt 1) { $src.why = T 'importDirSeveral' @((@($found | ForEach-Object { [IO.Path]::GetFileName($_.dir) }) -join ', ')); return $src }
    if ($found.Count -eq 1) { return $found[0] }
    $src.why = T 'importDirNone'
    $src
}
# A folder of saves copied into a new save (what Find-SaveSource finds in `$dir`), named `$wanted`
# where that is given (a save the launcher found), else by the folder: the first of it and of the
# folders it lies in that is not named as a level of the saves is ("data", "saves", an id); with a
# number behind it where a save of that name is there. As with an archive, all that is copied is
# looked at before anything is: more files or more bytes than a save can be (`$mostFiles`,
# `$mostBytes`), a path longer than Windows takes, and a link to another folder or file (a junction
# or a symbolic link, which could lead anywhere) stop it there; a file that turns out to be other
# than it was while it is copied (a runtime still writing it) stops it as well. Each file keeps the
# time it was last written (the newest save is the newest here too). It is copied beside the saves
# and takes its place among them only when it is whole. The folder itself is only read: nothing in
# it is moved or changed. What came of it: as of Import-Save, and the `level` it was found at.
function Import-SaveFolder($dir, $wanted = '', $mostFiles = 20000, $mostBytes = 2GB) {
    $result = @{ state = 'failed'; name = ''; files = 0; bytes = 0.0; why = ''; level = '' }
    $stage = ''
    try {
        $src = Find-SaveSource $dir
        if ($src.why) { throw $src.why }
        if (-not @($src.parts).Count) { throw (T 'importDirNone') }
        $result.level = $src.level
        $unfit = [IO.Path]::GetInvalidFileNameChars()
        if (-not "$wanted") {
            $at = $src.dir
            while ($at -and [IO.Path]::GetFileName($at) -match '^(data|saves|default|[0-9A-Fa-f]{8}|[0-9A-Fa-f]{16}|[0-9A-Fa-f]{8}(-[0-9A-Fa-f]{4}){3}-[0-9A-Fa-f]{12})$') { $at = [IO.Path]::GetDirectoryName($at) }
            $wanted = if ($at) { [IO.Path]::GetFileName($at) } else { '' }
        }
        $wanted = (-join @("$wanted".ToCharArray() | Where-Object { $unfit -notcontains $_ })).Trim().TrimEnd('.')
        if ($wanted.Length -gt 60) { $wanted = $wanted.Substring(0, 60).Trim().TrimEnd('.') }
        if (-not $wanted) { $wanted = T 'saveName' @(1) }
        $name = Get-FreeName $wanted
        $target = Join-Path $savesDir $name
        $stage = Join-Path $savesGone (".importing $name " + (Get-Date).ToString('yyyyMMdd-HHmmss', $inv))
        $room = [math]::Max($target.Length, $stage.Length) + 1
        # What is copied, looked at before anything is.
        $list = New-Object Collections.ArrayList; $folders = New-Object Collections.ArrayList; $bytes = 0.0
        $link = [IO.FileAttributes]::ReparsePoint
        foreach ($part in @($src.parts)) {
            $todo = New-Object Collections.Stack
            $todo.Push(@{ dir = (New-Object IO.DirectoryInfo $part.from); rest = "$($part.to)" })
            while ($todo.Count) {
                $one = $todo.Pop()
                if ($one.dir.Attributes -band $link) { throw (T 'importDirLink' @($one.dir.FullName)) }
                if ($room + $one.rest.Length -ge 260) { throw (T 'importDirLong' @($one.rest, ($room + $one.rest.Length))) }
                [void]$folders.Add($one.rest)
                if ($folders.Count -gt $mostFiles) { throw (T 'importDirBig' @($mostFiles, (T 'sMb' @($mostBytes / 1MB)))) }
                foreach ($f in $one.dir.GetFiles()) {
                    if ($f.Attributes -band $link) { throw (T 'importDirLink' @($f.FullName)) }
                    $rest = "$($one.rest)\$($f.Name)"
                    if ($room + $rest.Length -ge 260) { throw (T 'importDirLong' @($rest, ($room + $rest.Length))) }
                    $bytes += [double]$f.Length
                    [void]$list.Add(@{ from = $f.FullName; rest = $rest; size = [long]$f.Length })
                    if ($list.Count -gt $mostFiles -or $bytes -gt $mostBytes) { throw (T 'importDirBig' @($mostFiles, (T 'sMb' @($mostBytes / 1MB)))) }
                }
                foreach ($d in $one.dir.GetDirectories()) { $todo.Push(@{ dir = $d; rest = "$($one.rest)\$($d.Name)" }) }
            }
        }
        if (-not $list.Count) { throw (T 'importDirNone') }
        New-Item -ItemType Directory -Force $savesDir, $savesGone | Out-Null
        foreach ($rest in $folders) { [void][IO.Directory]::CreateDirectory([IO.Path]::Combine($stage, $rest)) }
        $buffer = New-Object byte[] 81920
        foreach ($one in $list) {
            $to = [IO.Path]::Combine($stage, $one.rest)
            # (Opened so that a runtime that has it open still can: it is only read.)
            $in = [IO.File]::Open($one.from, 'Open', 'Read', [IO.FileShare]'ReadWrite, Delete')
            try {
                $out = [IO.File]::Open($to, 'CreateNew', 'Write', 'None')
                try {
                    $written = 0L
                    while (($read = $in.Read($buffer, 0, $buffer.Length)) -gt 0) {
                        $written += $read
                        if ($written -gt $one.size) { throw (T 'importDirChanged' @($one.rest)) }
                        $out.Write($buffer, 0, $read)
                    }
                    if ($written -ne $one.size) { throw (T 'importDirChanged' @($one.rest)) }
                } finally { $out.Dispose() }
            } finally { $in.Dispose() }
            [IO.File]::SetLastWriteTimeUtc($to, [IO.File]::GetLastWriteTimeUtc($one.from))
            $result.files++; $result.bytes += $written
        }
        if (Test-Path -LiteralPath $target) { throw (T 'sdBadName') }
        [IO.Directory]::Move($stage, $target); $stage = ''
        $result.state = 'done'; $result.name = $name
    } catch {
        $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }
        $result.state = 'failed'; $result.why = "$($e.Message)".Trim()
    }
    try { if ($stage -and (Test-Path -LiteralPath $stage)) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction Stop } } catch { }
    $result
}
# Whether the save in use may be changed now (not while the game has it).
function Test-SaveFree($name) { -not ((Test-Running) -and $config.save -eq $name) }
# The folders a runtime keeps a save in by itself: %LOCALAPPDATA%\<name>\data with a saves folder
# in it (one folder down, a title's). And beside that one the folders named data-<something>
# that hold the same: a launcher of the runtime's own keeps more profiles there (data-profile2,
# ...). Of each its `dir`, the runtime's `folder`, whether it is the one the runtime takes by
# `itself` (data), and a `name` to tell them apart by: the runtime's folder, with the data
# folder's name behind it where that is not `data` ("victory", "victory · data-profile2").
# Their `kind` is 'runtime', and `copy` is what a copy of one is named.
# With -Runtime only these. Else also the data folders a launcher of the family keeps (`kind`
# 'launcher'), each where it holds a title's saves: the one its settings file launcher-config.json
# names (`paths.dataDir`, the folder its player chose, wherever that is; nothing else is read of
# it), and its folder `data` beside that file. Such a launcher keeps that file in a folder named
# by its app's id under %APPDATA% (where %LOCALAPPDATA% has one, that too), or, where it was
# unpacked to be carried about, beside itself: so also in the folders of the forks the launcher
# knows (and their bin\), where a folder `data` beside the program is looked at as well, as is
# the one in the game's folder that such a launcher takes at its first start where it finds one.
# They are named by the folder that holds them, with the data folder's name behind it where that
# is not `data`, and are copied by Import-SaveFolder (the titles' folders alone, all of it looked
# at first, within its limits): such a folder may lie anywhere and hold anything beside.
function Get-OtherSaves([switch]$Runtime) {
    $found = New-Object Collections.ArrayList; $seen = @{}
    $put = { param($entry)
        $key = try { [IO.Path]::GetFullPath("$($entry.dir)").TrimEnd('\').ToLowerInvariant() } catch { '' }
        if (-not $key -or $seen.ContainsKey($key)) { return }
        # (Never the launcher's own: its saves, its backups and what it keeps beside them.)
        if ((Test-Within $key $state) -or (Test-Within $key $savesDir) -or (Test-Within $key $savesGone) -or (Test-Within $key $backupsDir)) { return }
        $seen[$key] = $true
        $name = $entry.name; $n = 1
        while (@($found | Where-Object { $_.name -eq $name }).Count) { $n++; $name = "$($entry.name) ($n)" }
        $entry.name = $name
        [void]$found.Add($entry)
    }
    foreach ($folder in Get-ChildItem -LiteralPath $env:LOCALAPPDATA -Directory -ErrorAction SilentlyContinue) {
        if ($folder.FullName -eq $state) { continue }
        # (Asked for by their name: a folder there may hold thousands of others.)
        $inside = try { @([IO.Directory]::GetDirectories($folder.FullName, 'data*') | ForEach-Object { [IO.Path]::GetFileName($_) } | Where-Object { $_ -eq 'data' -or $_ -like 'data-?*' } | Sort-Object) } catch { @() }
        foreach ($name in $inside) {
            $data = Join-Path $folder.FullName $name
            if (-not (Get-ChildItem -LiteralPath $data -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'saves') } | Select-Object -First 1)) { continue }
            $itself = $name -eq 'data'
            & $put @{ name = $(if ($itself) { $folder.Name } else { "$($folder.Name) · $name" }); dir = $data; folder = $folder.Name; itself = $itself; kind = 'runtime'; copy = $(if ($itself) { $folder.Name } else { "$($folder.Name) $name" }) }
        }
    }
    if ($Runtime) { return @($found) }
    # The places a launcher of the family may keep its settings and its data folder in.
    $places = @()
    foreach ($root in @($env:APPDATA, $env:LOCALAPPDATA | Where-Object { "$_" } | Select-Object -Unique)) {
        foreach ($folder in Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue) {
            if ($folder.FullName -ne $state) { $places += @{ dir = $folder.FullName; label = $folder.Name; data = ($root -eq $env:APPDATA) } }
        }
    }
    foreach ($r in @($(if ($config.forks) { $config.forks.Values }))) {
        $dir = "$($r.dir)".Trim()
        if (-not $dir -or -not [IO.Directory]::Exists($dir)) { continue }
        $label = $(if ("$($r.name)") { "$($r.name)" } else { [IO.Path]::GetFileName($dir.TrimEnd('\')) })
        $places += @{ dir = $dir; label = $label; data = $true }, @{ dir = (Join-Path $dir 'bin'); label = $label; data = $true }
    }
    $game = Get-Game
    if ($game) { $places += @{ dir = $game; label = [IO.Path]::GetFileName("$game".TrimEnd('\')); data = $true; only = $true } }
    # (Where a title's saves are: a title's folder there, with a user's folder that holds saves in its `saves`.)
    $holds = { param($data) "$data" -and [IO.Directory]::Exists("$data") -and @(Get-SaveTitles $data | Where-Object { @(Get-SaveUsers ([IO.Path]::Combine("$data", $_, 'saves'))).Count }).Count }
    foreach ($p in $places) {
        $named = ''
        $file = Join-Path $p.dir 'launcher-config.json'
        if (-not $p.only -and [IO.File]::Exists($file)) {
            try {
                if ((New-Object IO.FileInfo $file).Length -le 1MB) {
                    $read = ConvertFrom-Json ([IO.File]::ReadAllText($file).TrimStart([char]0xFEFF))
                    $named = "$($read.paths.dataDir)".Trim()
                    if ($named -and -not [IO.Path]::IsPathRooted($named)) { $named = '' }
                }
            } catch { $named = '' }
        }
        foreach ($data in @($named, $(if ($p.data) { Join-Path $p.dir 'data' })) | Where-Object { $_ }) {
            if (-not (& $holds $data)) { continue }
            $leaf = [IO.Path]::GetFileName("$data".TrimEnd('\'))
            & $put @{ name = $(if ($leaf -eq 'data') { $p.label } else { "$($p.label) · $leaf" }); dir = "$data"; folder = $p.label; itself = $false; kind = 'launcher'; copy = $p.label }
        }
    }
    @($found)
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
    # (A save taken into use is looked at: a folder laid out with a level too many or too few is
    # put right, and what cannot be is said.)
    if ("$name") { $null = Repair-SaveShape "$name" }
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
        # (One marked with a plus is a copy of a save's whole folder: Invoke-RestoreWhole.)
        'restore' { if ("$($script:backupPick)".StartsWith('+')) { Invoke-RestoreWhole $picked "$($script:backupPick)".Substring(1) } elseif ("$($script:backupPick)") { Invoke-Restore "$($script:backupPick)" } }
        # (The folder of the save selected put right, where it is laid out with a level too many or too few.)
        'fix' { if ($picked) { $null = Repair-SaveShape $picked; Show-Saves; Show-SaveList; Show-SaveDetail } }
        # (The save selected packed into an archive: asked where to, unless `$name` says it.)
        'export' {
            if (-not $picked) { return }
            $zip = "$name"
            if (-not $zip) {
                $d = New-Object System.Windows.Forms.SaveFileDialog
                $d.Filter = T 'zipFilter'; $d.Title = T 'exportPick'; $d.FileName = "$picked.zip"; $d.OverwritePrompt = $true; $d.AddExtension = $true; $d.DefaultExt = 'zip'
                if ($d.ShowDialog() -ne 'OK') { return }
                $zip = $d.FileName
            }
            $did = Export-Save $picked $zip
            switch ($did.state) {
                'done' { Say (T 'exportDone' @($picked, $did.files, (T 'sMb' @($did.bytes / 1MB)), $zip)); Add-History 'save' 'hSaveExport' @($picked, [IO.Path]::GetFileName($zip)) }
                'none' { Say (T 'exportNone' @($picked)) }
                'failed' { Say (T 'exportFailed' @($picked, $did.why)) }
            }
        }
        # (An archive unpacked into a new save: asked which, unless `$name` says it. The new save
        # is selected, not taken into use; its folder is looked at and put right as one taken into use is.)
        'import' {
            $zip = "$name"
            if (-not $zip) {
                $d = New-Object System.Windows.Forms.OpenFileDialog
                $d.Filter = T 'zipFilter'; $d.Title = T 'importPick'
                if ($d.ShowDialog() -ne 'OK') { return }
                $zip = $d.FileName
            }
            $did = Import-Save $zip
            if ($did.state -ne 'done') { Say (T 'importFailed' @([IO.Path]::GetFileName($zip), $did.why)); return }
            Say (T 'importDone' @($did.name, $did.files, (T 'sMb' @($did.bytes / 1MB)))); Add-History 'save' 'hSaveImport' @([IO.Path]::GetFileName($zip), $did.name)
            $script:savePick = $did.name; Show-Saves
            $null = Repair-SaveShape $did.name
            Show-SaveList; Show-SaveDetail
        }
        # (A folder of saves copied into a new save: asked which, unless `$name` says it. As an archive's,
        # the new save is selected, not taken into use, and its folder is looked at.)
        'importdir' {
            $from = "$name"
            if (-not $from) {
                $d = New-Object System.Windows.Forms.FolderBrowserDialog
                $d.Description = T 'importDirPick'; $d.ShowNewFolderButton = $false
                if ($d.ShowDialog() -ne 'OK') { return }
                $from = $d.SelectedPath
            }
            $shown = [IO.Path]::GetFileName("$from".TrimEnd('\')); if (-not $shown) { $shown = "$from" }
            $did = Import-SaveFolder $from
            if ($did.state -ne 'done') { Say (T 'importDirFailed' @($shown, $did.why)); return }
            Say (T 'importDirDone' @($did.name, $did.files, (T 'sMb' @($did.bytes / 1MB)), $from)); Add-History 'save' 'hSaveImport' @($shown, $did.name)
            $script:savePick = $did.name; Show-Saves
            $null = Repair-SaveShape $did.name
            Show-SaveList; Show-SaveDetail
        }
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
            # (The copies of its whole folder, made before its folder was put right, go with it; where
            # that cannot be done, the line says where they are.)
            $copies = Move-WholeCopies $picked $to
            if ($copies.why) { Say (T 'saveCopiesLeft' @($copies.place, $copies.why)) } elseif ($copies.moved) { Say (T 'saveCopiesMoved' @($copies.moved, $copies.place)) }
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
            # (Another launcher's data folder: its titles' folders, copied as a folder is imported.)
            if ($from.kind -ne 'runtime') {
                $did = Import-SaveFolder $from.dir $from.copy
                if ($did.state -ne 'done') { Say (T 'takeFailed' @($from.name, $did.why)); return }
                Say (T 'saveTaken' @($did.name)); Add-History 'save' 'hSaveTake' @($from.name, $did.name)
                $script:savePick = $did.name; Show-Saves
                $null = Repair-SaveShape $did.name
                Show-SaveList; Show-SaveDetail
                return
            }
            # (Named by the runtime's folder, and by its data folder too where that is one of several.)
            $made = Get-FreeName $from.copy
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
        $row.Background = Get-Brush $(if ($on) { '#4a3054' } else { '#281a35' }); $row.BorderBrush = Get-Brush $(if ($on) { '#fd8ab4' } else { '#3a2a44' })
        # (A click selects the row; the second click of a double click takes the save into use.)
        $row.Add_MouseLeftButtonUp({ param($from, $e) Invoke-Save 'pick' ([string]$from.Tag) })
        $row.Add_MouseLeftButtonDown({ param($from, $e) if ($e.ClickCount -eq 2) { Invoke-Save 'twice' ([string]$from.Tag) } })
        $g = New-Object Windows.Controls.Grid
        foreach ($w in 0, -1) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = if ($w) { [Windows.GridLength]::Auto } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($c) }
        $names = New-Object Windows.Controls.StackPanel
        [void]$names.Children.Add((New-Text $(if ($name) { $name } else { T 'saveOwn' }) 14 1 $null -Bold))
        [void]$names.Children.Add((New-Text $(if ($name) { Get-SaveSub (Join-Path $savesDir $name) } else { T 'sOwnSub' }) 11.5 0.65))
        # (How its folder is laid out, where that is not as a runtime looks for it: in yellow where the game would find no save in it.)
        $shape = if ($name) { Get-SaveShape (Join-Path $savesDir $name) } else { @{ kind = '' } }
        if ($shape.kind -eq 'deeper') { [void]$names.Children.Add((New-Text (T 'sDeeper') 11.5 0.65)) }
        elseif ($shape.kind -in 'above', 'none', 'several', 'user') { [void]$names.Children.Add((New-Text (T (@{ above = 'sAbove'; none = 'sNoSaves'; several = 'sSeveral'; user = 'sUser' }[$shape.kind])) 11.5 1 '#ffd166')) }
        elseif ($shape.kind -eq 'ok' -and @($shape.strays).Count) { [void]$names.Children.Add((New-Text (T 'sStray') 11.5 1 '#ffd166')) }
        Add-Cell $g 0 $names
        if ("$($config.save)" -eq $name) { Add-Cell $g 1 (New-Text (T 'sUsed') 12 1 '#fd8ab4' -Bold) }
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
        # (How its folder is laid out, where that is not as a runtime looks for it: which folder in it
        # the game is given, or, in yellow, that the game would find no save in it.)
        # Where it can be put right, a button under the note does that (Repair-SaveShape).
        $shape = Get-SaveShape $dir
        $fix = if ($shape.kind -in 'deeper', 'above') { Get-SaveFix $picked $shape } else { $null }
        $says = Get-SaveNote $picked $shape $fix
        if ($says) { $script:saveParts.shape = $(if ($shape.kind -eq 'deeper') { New-Text $says 12 0.85 $null -Wrap } else { New-Text $says 12 1 '#ffd166' -Wrap }); & $add $script:saveParts.shape 4 }
        if ($fix -and $fix.can) {
            $b = & $button (T 'sdFix') 'fix'; $b.HorizontalAlignment = 'Left'; $b.IsEnabled = -not (Test-Running)
            $script:saveParts.fix = $b; & $add $b 6
        }
        & $add (New-Text (T 'sdAt' @($dir)) 11.5 0.65 $null -Wrap) 6
        $free = Test-SaveFree $picked
        foreach ($pair in @((T 'sdCopy'), 'copy'), @((T 'sdDelete'), 'delete'), @((T 'sdOpen'), 'open'), @((T 'sdExport'), 'export')) { $b = & $button $pair[0] $pair[1]; if ($pair[1] -eq 'delete') { $b.IsEnabled = $free }; [void]$buttons.Children.Add($b) }
        [void]$panel.Children.Add($buttons)
        if ($notUsed) { [void]$panel.Children.Add($notUsed) }
        # Its name, to change.
        $line = New-Object Windows.Controls.DockPanel; $line.Margin = New-Edge 0 6 0 0
        $rename = & $button (T 'sdRename') 'rename'; $rename.Margin = New-Edge 8 0 0 0; $rename.IsEnabled = $free
        [Windows.Controls.DockPanel]::SetDock($rename, 'Right'); [void]$line.Children.Add($rename)
        $box = New-Object Windows.Controls.TextBox
        $box.Text = $picked; $box.FontSize = 12.5; $box.Padding = New-Edge 8 6 8 6; $box.MaxLength = 60; $box.IsEnabled = $free
        $box.Background = Get-Brush '#1a1121'; $box.Foreground = Get-Brush '#f5eef7'; $box.BorderBrush = Get-Brush '#3d2c48'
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
        $b = & $button (T 'takeDo' @($o.name)) 'take' $o.name; $b.Margin = New-Edge 0 0 12 0; $b.VerticalAlignment = 'Center'; $b.ToolTip = $o.dir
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
    # (With them, marked: the copies of the whole folder of the save selected, made before its
    # folder was put right. One of those is chosen by its name with a plus before it.)
    $backups = @(Get-Backups (Get-BackupPlace) | ForEach-Object { $_.key = $_.name; $_ })
    if ($picked) { $backups += @(Get-Backups (Get-WholePlace $picked) | Where-Object { $_.save } | ForEach-Object { $_.key = "+$($_.name)"; $_ }) }
    if (@($backups | Where-Object { $_.key -eq "$($script:backupPick)" }).Count -eq 0) { $script:backupPick = '' }
    & $add (New-Text $(if ($backups.Count) { T 'restoreSay' } else { T 'restoreNone' }) 11.5 0.7 $null -Wrap) 8
    $script:saveParts.backups = @()
    foreach ($b in $backups) {
        $bytes = 0.0; foreach ($f in @($b.files)) { $bytes += [double]$f.size }
        $row = New-Object Windows.Controls.Border
        $row.CornerRadius = 8; $row.Padding = New-Edge 10 5 10 6; $row.Margin = New-Edge 0 0 0 4; $row.BorderThickness = 1; $row.Cursor = 'Hand'; $row.Tag = $b.key
        $row.Child = New-Text ((T 'restoreRow' @((Get-BackupDate $b), @($b.files).Count, (T 'sMb' @($bytes / 1MB)))) + $(if ($b.save) { T 'restoreWhole' @($b.save) } else { '' })) 12 0.95 $null -Wrap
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
        $row.Background = Get-Brush $(if ($on) { '#4a3054' } else { '#281a35' }); $row.BorderBrush = Get-Brush $(if ($on) { '#fd8ab4' } else { '#3a2a44' })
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
    # (A package of larp's keeps its saves in data\ beside its bin\: Get-PathSettings.)
    if ($script:kinPackage -and $script:kin) { return (Join-Path $script:kinPackage 'data') }
    ''
}
# The folder the fork chosen keeps its data in, as far as the launcher knows it ('' where it does
# not): the save chosen here (the folder in it that a start is given: Get-SaveData); else what
# the fork is told by a variable Windows has of its own
# (VICTORY_DATA_DIR, or the name its program reads: Get-DataGiven); else the folder it was seen
# to write into in a session (Find-ForkData); else, of the folders under %LOCALAPPDATA% that hold
# a runtime's saves, the one whose name its program has in it (the longest such name: a fork's
# name often begins with the upstream's). Of a runtime's folder that holds several (data, and
# data-<something> beside it), only `data` is the one a program takes by itself.
function Get-ForkData {
    if ($config.save) { return Get-SaveData $config.save }
    $given = Get-DataGiven
    if ($given) { return $given }
    if (-not $script:victory -or -not (Test-Path -LiteralPath $script:victory -PathType Leaf)) { return '' }
    $seen = "$($script:fork.data)"
    if ($seen -and (Test-Path -LiteralPath $seen -PathType Container)) { return $seen }
    $others = @(Get-OtherSaves -Runtime | Where-Object { $_.itself })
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
        $wrote = @(Get-OtherSaves -Runtime | Where-Object { Get-ChildItem -LiteralPath $_.dir -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -ge $since } | Select-Object -First 1 })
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
        # (`save` and `folders`: of a copy of a save's whole folder, the save's name and the folders in it.)
        @{ number = $number; files = $files; made = "$($read.made)"; from = "$($read.from)"; save = "$($read.save)"; folders = @($read.folders | Where-Object { "$_" } | ForEach-Object { "$_" }) }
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
        if ($said) { $found += @{ name = $dir.Name; dir = $dir.FullName; number = [int]$said.number; files = $said.files; made = $dir.CreationTimeUtc; said = "$($said.made)"; from = "$($said.from)"; save = "$($said.save)"; folders = @($said.folders) } }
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
# `$whole`: the name of a save whose whole folder `$data` is: then every file in it is kept, not
# only what lies in its `saves` folders, and the list names the save and the folders in it, so
# that the folder can be put back as it was (before its folder is put right: Repair-SaveShape).
function Backup-Saves($data, $place, [int]$most, $of = '', [datetime]$now = (Get-Date), $spare = '', $whole = '') {
    $result = @{ state = 'none'; name = ''; files = 0; removed = @(); why = ''; pruneWhy = '' }
    $paths = if ("$whole") { @(Get-AllFiles $data) } else { @(Get-SaveFiles $data) }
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
            if ("$whole") { $said.kind = 'folder'; $said.save = "$whole"; $said.folders = @(Get-AllFolders $data) }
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
# "Restore the backup chosen" for a copy of a save's whole folder (made before its folder was put
# right): the folder of the save `$save` put back as the copy `$name` has it, after a question
# that says so. Not while a runtime runs. The folder that is there now goes to the deleted saves,
# as a deleted save does (Restore-SaveFolder).
function Invoke-RestoreWhole($save, $name) {
    if (Test-Running) { Say (T 'restoreRuns'); return }
    $backup = @(Get-Backups (Get-WholePlace $save) | Where-Object { $_.name -eq "$name" -and $_.save }) | Select-Object -First 1
    if (-not $backup) { Say (T 'restoreGone' @("$name")); Show-SaveDetail; return }
    $bytes = 0.0; foreach ($f in @($backup.files)) { $bytes += [double]$f.size }
    if (-not (Show-Ask (T 'askRestoreTitle' @((Get-BackupDate $backup))) (T 'askRestoreWhole' @($save, @($backup.files).Count, (T 'sMb' @($bytes / 1MB)), (Join-Path $savesDir $save), $savesGone, "`n")) (T 'askRestoreYes') (T 'askNo'))) { return }
    if (Test-Running) { Say (T 'restoreRuns'); return }
    $did = Restore-SaveFolder $backup $save
    if ($did.state -eq 'done') {
        Say (T 'restoreWholeDone' @($save, (Get-BackupDate $backup), $did.files, $(if ($did.aside) { $did.aside } else { '-' })))
        Add-History 'save' 'hSaveBack' @($save, $(if ($backup.said) { "$($backup.said)" } else { "$($backup.name)" }))
    } else { Say (T 'restoreFailed' @($did.why)) }
    Show-Saves; Show-SaveList; Show-SaveDetail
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
# ---- How far a save is: the header of its newest save file (read, never written) ----
# The title keeps each of its slots as a container SARC00NN~<sixteen signs> in a configuration's
# folder (see Get-SaveShape): SARC0015 is the one it saves by itself, SARC0000 and on those saved
# by hand. Each version of a slot is a folder v<k>, the newest the one with the highest k, and its
# file `0` begins with a header of the title's own: "ASAV", and behind it, little-endian, at 0x20
# when it was saved (seconds since 1970, UTC), at 0x28 the slot's title in UTF-16 filled up with
# zeros (the mission, in the game's language; an automatic one has its words for that in brackets
# before it), at 0x158 the story's completion in per cent (a float) and at 0x15c 15 for the slot
# it saves by itself, 0 for one saved by hand. Only those first bytes are read, through a stream
# that lets the game go on writing; nothing is ever written. A file without such a header is no slot.
$script:slotHead = 0x160
function Read-SaveHeader($file) {
    $bytes = New-Object byte[] $script:slotHead; $got = 0
    try {
        $fs = New-Object IO.FileStream "$file", ([IO.FileMode]::Open), ([IO.FileAccess]::Read), ([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete)
        try { while ($got -lt $bytes.Length) { $n = $fs.Read($bytes, $got, $bytes.Length - $got); if ($n -le 0) { break }; $got += $n } } finally { $fs.Dispose() }
    } catch { return $null }
    if ($got -lt $bytes.Length -or [Text.Encoding]::ASCII.GetString($bytes, 0, 4) -cne 'ASAV') { return $null }
    $end = 0x28
    while ($end + 1 -lt 0x158 -and ($bytes[$end] -ne 0 -or $bytes[$end + 1] -ne 0)) { $end += 2 }
    $title = [Text.Encoding]::Unicode.GetString($bytes, 0x28, $end - 0x28).Trim()
    $part = [double][BitConverter]::ToSingle($bytes, 0x158)
    $progress = if ([double]::IsNaN($part) -or [double]::IsInfinity($part) -or $part -lt 0 -or $part -gt 100.5) { $null } else { [math]::Min(100.0, $part) }
    $seconds = [BitConverter]::ToUInt32($bytes, 0x20)
    $when = if ($seconds -gt 0) { [DateTimeOffset]::FromUnixTimeSeconds([long]$seconds).LocalDateTime } else { $null }
    $auto = [BitConverter]::ToUInt32($bytes, 0x15c) -eq 15
    # (The words in brackets before an automatic one's mission say only that it saved by itself: said apart.)
    if ($auto -and $title -match '^\([^)]*\)\s*(\S.*)$') { $title = $matches[1] }
    @{ title = $title; when = $when; progress = $progress; auto = $auto; file = "$file"; slot = -1 }
}
# The slots in the data folder `$data` (a save's, or a fork's own), each as its header says it
# (Read-SaveHeader) with its `slot` number, the newest first. Only the names of folders are looked
# at on the way down, and of each slot only the file of its newest version.
function Get-SaveSlots($data) {
    $slots = @()
    # (A save folder deep under %LOCALAPPDATA% has slot files beyond 260 signs: read by the long
    # form, Get-LongPath; each slot's `file` is said in the usual form.)
    $data = Get-LongPath "$data"
    if (-not "$data" -or -not [IO.Directory]::Exists("$data")) { return $slots }
    foreach ($title in @(Get-SaveTitles $data)) {
        $saves = [IO.Path]::Combine("$data", $title, 'saves')
        foreach ($user in @(Get-SubNames $saves | Where-Object { $_ -match '^[0-9A-Fa-f]{16}$' })) {
            foreach ($conf in @(Get-SubNames ([IO.Path]::Combine($saves, $user)) | Where-Object { $_ -notlike '*.gone' })) {
                $at = [IO.Path]::Combine($saves, $user, $conf)
                foreach ($box in @(Get-SubNames $at | Where-Object { $_ -match '^SARC\d{4}~[0-9A-Fa-f]{16}$' })) {
                    $versions = @(Get-SubNames ([IO.Path]::Combine($at, $box)) | Where-Object { $_ -match '^v[1-9][0-9]{0,8}$' } | Sort-Object { [long]$_.Substring(1) } -Descending)
                    foreach ($v in $versions) {
                        $file = [IO.Path]::Combine($at, $box, $v, '0')
                        if (-not [IO.File]::Exists($file)) { continue }
                        $head = Read-SaveHeader $file
                        if ($head) { $head.slot = [int]$box.Substring(4, 4); if ($head.slot -eq 15) { $head.auto = $true }; $head.file = Get-ShortPath $head.file; $slots += $head }
                        break
                    }
                }
            }
        }
    }
    @($slots | Sort-Object @{ Expression = { if ($_.when) { $_.when } else { [datetime]::MinValue } }; Descending = $true })
}
function Get-NewestSlot($data) { @(Get-SaveSlots $data) | Select-Object -First 1 }
# The folder the fork chosen keeps its own save in, as far as the launcher knows it: what
# Get-ForkData says with no save of the launcher's chosen. And the folder of the save `$name`
# ('' is the fork's own).
function Get-OwnData { $was = $config.save; try { $config.save = ''; Get-ForkData } finally { $config.save = $was } }
function Get-ProfileData($name) { if ("$name") { Get-SaveData "$name" } else { Get-OwnData } }
# A slot in one line, as the language writes its numbers and dates: "Company Cars · 70,3 % · 26.11.".
function Format-Slot($slot) {
    if (-not $slot) { return '' }
    $title = if ("$($slot.title)") { "$($slot.title)" } else { '?' }
    $pct = if ($null -ne $slot.progress) { [double]$slot.progress } else { 0.0 }
    T 'slotSaid' @($title, $pct, $slot.when)
}
# ---- Skipping the prologue: the package's save after it, put in as a new slot ----
# A package may hold the save after the game's prologue in saves-template\after-prologue (laid out
# as a data folder is, <title>\saves\<user>\<configuration>\SARC00NN~..., or only its container).
# With "Skip prologue" on, a start puts it in as a slot of its own where the save profile in use has
# no save, or its newest save is still in the prologue (a completion below the template's). A slot
# that is there is never written, renamed or removed; where every slot is taken nothing is done.
# The same as the Linux launcher does (saves.rs, skip_prologue).
# The folder name the runtime gives the container `$name`: the name, `~`, and the 64-bit FNV-1a
# hash of the name in 16 small hex signs (SARC0000~f3a9b4e1a0576c96).
function Get-ContainerFolder([string]$name) {
    $h = [Numerics.BigInteger]::Parse('14695981039346656037', $inv); $prime = [Numerics.BigInteger]1099511628211; $mod = [Numerics.BigInteger]::Pow(2, 64)
    foreach ($b in [Text.Encoding]::UTF8.GetBytes($name)) {
        # (The xor touches the lowest byte alone.)
        $low = [int][Numerics.BigInteger]::Remainder($h, 256)
        $h = [Numerics.BigInteger]::Remainder((($h - $low + ($low -bxor $b)) * $prime), $mod)
    }
    "$name~" + $h.ToString('x', $inv).TrimStart('0').PadLeft(16, '0')
}
# A path in the form Windows takes beyond 260 signs (\\?\C:\..., \\?\UNC\server\share\...), and
# back. A package unpacked deep in a downloads folder, and the saves under %LOCALAPPDATA%, reach
# that with a slot's folders in them. The path must be whole (it is not put right in that form).
function Get-LongPath([string]$path) {
    if (-not $path) { return '' }
    $p = $path.Replace('/', '\')
    if ($p.StartsWith('\\?\')) { return $p }
    if ($p.StartsWith('\\')) { return '\\?\UNC\' + $p.Substring(2) }
    if ($p -match '^[A-Za-z]:\\') { return '\\?\' + $p }
    $p
}
function Get-ShortPath([string]$path) {
    if ($path.StartsWith('\\?\UNC\')) { return '\\' + $path.Substring(8) }
    if ($path.StartsWith('\\?\')) { return $path.Substring(4) }
    $path
}
# The slot number of a container's folder (SARC00NN~...), -1 for none.
function Get-SlotNumber([string]$folder) { if ($folder -match '^SARC(\d{4})~') { [int]$matches[1] } else { -1 } }
# The save after the prologue in the folder `$dir`: of the slot containers found in it (eight
# levels deep at most) the newest whose newest version has its manifest and a file 0 with a header.
# `rel` is the way from `$dir` to the folder holding it where that is three levels or more (laid out
# as a data folder), else ''. Nothing is written.
function Find-PrologueTemplate($dir) {
    $best = $null
    # (Its folders may lie beyond 260 signs: everything below is read by the long form.)
    $dir = Get-LongPath "$dir"
    if (-not "$dir" -or -not [IO.Directory]::Exists("$dir")) { return $null }
    $todo = New-Object Collections.Generic.Stack[object]; $todo.Push(@("$dir", 0))
    while ($todo.Count) {
        $d, $depth = $todo.Pop()
        foreach ($n in @(Get-SubNames $d | Sort-Object)) {
            $p = [IO.Path]::Combine($d, $n)
            if ((Get-SlotNumber $n) -ge 0) {
                $v = @(Get-SubNames $p | Where-Object { $_ -match '^v[1-9][0-9]{0,8}$' } | Sort-Object { [long]$_.Substring(1) } -Descending) | Select-Object -First 1
                if (-not $v) { continue }
                $version = [IO.Path]::Combine($p, $v)
                if (-not [IO.File]::Exists([IO.Path]::Combine($version, 'manifest'))) { continue }
                $head = Read-SaveHeader ([IO.Path]::Combine($version, '0'))
                if (-not $head) { continue }
                $rel = if ($d.Length -gt "$dir".Length) { $d.Substring("$dir".TrimEnd('\').Length + 1) } else { '' }
                if (@($rel -split '\\' | Where-Object { $_ }).Count -lt 3) { $rel = '' }
                $when = if ($head.when) { $head.when } else { [datetime]::MinValue }
                if (-not $best -or $when -gt $best.when) {
                    $best = @{ rel = $rel; version = $version; container = $n; slot = (Get-SlotNumber $n); title = $head.title; when = $when; progress = $(if ($null -ne $head.progress) { [double]$head.progress } else { 0.0 }) }
                }
            } elseif ($depth -lt 8) { $todo.Push(@($p, ($depth + 1))) }
        }
    }
    $best
}
# Where a package's template is looked for: saves-template\after-prologue beside the launcher (its
# folder and the one above, the package's), then beside the runtime's program (its folder and the
# one above). The first found is taken.
function Get-PrologueTemplate {
    $places = @("$PSScriptRoot", "$(if ("$PSScriptRoot") { Split-Path "$PSScriptRoot" })", "$($script:root)", "$(if ("$($script:root)") { Split-Path "$($script:root)" })") | Where-Object { $_ } | Select-Object -Unique
    foreach ($place in $places) {
        $t = Find-PrologueTemplate ([IO.Path]::Combine($place, 'saves-template', 'after-prologue'))
        if ($t) { return $t }
    }
    $null
}
# Before a start, in the data folder `$data` of the save profile in use, with the template `$t`:
#   past     the newest save is at or past the template's completion (`percent`): nothing done;
#   there    a slot holds the template already, put in at an earlier start (`name`): nothing done;
#   copied   the template is in as the new slot `name` (`path`);
#   noSlot   every slot the player saves in is taken: nothing done;
#   noPlace  no folder for the saves is known yet: nothing done;
#   failed   it could not be put in (`why`); nothing that was there is changed.
function Add-PrologueSave($data, $t) {
    # (Read and written by the long form: Get-LongPath.)
    $data = Get-LongPath "$data"
    $slots = @(Get-SaveSlots $data)
    if ($slots.Count) {
        $newest = $slots[0]; $pct = if ($null -ne $newest.progress) { [double]$newest.progress } else { 0.0 }
        if ($pct -ge $t.progress) { return @{ state = 'past'; percent = $pct } }
    }
    # (Put in before and not played on since: not a second time. Its own time stays the template's,
    # so a newer save in the prologue would otherwise bring it in at every start.)
    foreach ($s in $slots) {
        $when = if ($s.when) { $s.when } else { [datetime]::MinValue }
        if ("$($s.title)" -eq "$($t.title)" -and $when -eq $t.when -and [math]::Abs([double]$s.progress - $t.progress) -lt 0.0001) { return @{ state = 'there'; name = ('SARC{0:0000}' -f $s.slot) } }
    }
    if (-not "$data" -or -not [IO.Directory]::Exists("$data")) { return @{ state = 'noPlace' } }
    # (Where the slots go: as the template is laid out, else beside the profile's own slots.)
    $conf = ''
    if ($t.rel) { $conf = [IO.Path]::Combine("$data", $t.rel) }
    else {
        foreach ($title in @(Get-SaveTitles $data)) {
            $saves = [IO.Path]::Combine("$data", $title, 'saves')
            foreach ($user in @(Get-SubNames $saves | Where-Object { $_ -match '^[0-9A-Fa-f]{16}$' } | Sort-Object)) {
                $c = @(Get-SubNames ([IO.Path]::Combine($saves, $user)) | Where-Object { $_ -notlike '*.gone' } | Sort-Object) | Select-Object -First 1
                if ($c -and -not $conf) { $conf = [IO.Path]::Combine($saves, $user, $c) }
            }
        }
        if (-not $conf) { return @{ state = 'noPlace' } }
    }
    $used = @(Get-SubNames $conf | ForEach-Object { Get-SlotNumber $_ } | Where-Object { $_ -ge 0 })
    # (The template's own slot where it is free; else the first free one of those the player saves
    # in, never the game's own automatic one, 15, taken for another.)
    $own = [math]::Max(0, [int]$t.slot)
    $n = @(@($(if ($own -ne 15) { $own })) + @(0..14) | Where-Object { $used -notcontains $_ }) | Select-Object -First 1
    if ($null -eq $n) { return @{ state = 'noSlot' } }
    $name = 'SARC{0:0000}' -f $n
    try { $path = Copy-PrologueSlot $conf $t $n $own } catch { return @{ state = 'failed'; why = $_.Exception.Message } }
    @{ state = 'copied'; name = $name; path = (Get-ShortPath $path) }
}
# The template's newest version written as slot `$n` (SARC00NN, v1) into the configuration's folder
# `$conf`: its files copied, the manifest's name (and display name, where it was the name) made
# the new one, and the slot number in the header's 0x15c where the template has its own there.
# Made in a folder of its own first (no `~` in its name: the runtime takes only such folders for
# containers) and then renamed into place, so the game never sees half of it.
function Copy-PrologueSlot($conf, $t, [int]$n, [int]$own) {
    $name = 'SARC{0:0000}' -f $n
    $to = [IO.Path]::Combine("$conf", (Get-ContainerFolder $name))
    if ([IO.Directory]::Exists($to) -or [IO.File]::Exists($to)) { throw "$name is taken" }
    [void][IO.Directory]::CreateDirectory("$conf")
    $stage = [IO.Path]::Combine("$conf", ".launcher-$name-$PID")
    if ([IO.Directory]::Exists($stage)) { [IO.Directory]::Delete($stage, $true) }
    $v1 = [IO.Path]::Combine($stage, 'v1')
    try {
        [void][IO.Directory]::CreateDirectory($v1)
        foreach ($f in [IO.Directory]::GetFiles($t.version)) { [IO.File]::Copy($f, [IO.Path]::Combine($v1, [IO.Path]::GetFileName($f))) }
        $m = [IO.File]::ReadAllBytes([IO.Path]::Combine($v1, 'manifest'))
        $names = New-Object Collections.Generic.List[string]; $at = 0
        while ($at + 4 -le $m.Length) {
            $len = [BitConverter]::ToUInt32($m, $at)
            if ($at + 4 + $len -gt $m.Length) { throw 'the manifest of the template cannot be read' }
            $names.Add([Text.Encoding]::UTF8.GetString($m, $at + 4, [int]$len)); $at += 4 + [int]$len
        }
        if ($names.Count -lt 2) { throw 'the manifest of the template cannot be read' }
        $old = $names[0]; $names[0] = $name
        if ($names[1] -eq $old) { $names[1] = $name }
        $out = New-Object IO.MemoryStream
        foreach ($s in $names) { $b = [Text.Encoding]::UTF8.GetBytes($s); $out.Write([BitConverter]::GetBytes([uint32]$b.Length), 0, 4); $out.Write($b, 0, $b.Length) }
        [IO.File]::WriteAllBytes([IO.Path]::Combine($v1, 'manifest'), $out.ToArray())
        # (The header's slot number, where the template's is its own slot's.)
        $file = [IO.Path]::Combine($v1, '0')
        $b = [IO.File]::ReadAllBytes($file)
        if ($n -ne $own -and $b.Length -ge 0x160 -and [BitConverter]::ToUInt32($b, 0x15c) -eq $own) {
            [Array]::Copy([BitConverter]::GetBytes([uint32]$n), 0, $b, 0x15c, 4)
            [IO.File]::WriteAllBytes($file, $b)
        }
        if ([IO.Directory]::Exists($to)) { throw "$name is taken" }
        [IO.Directory]::Move($stage, $to)
    } catch {
        if ([IO.Directory]::Exists($stage)) { try { [IO.Directory]::Delete($stage, $true) } catch { } }
        throw
    }
    $to
}
# At a start with "Skip prologue" on: the template put in where it is wanted (Add-PrologueSave),
# and what was done said in one line. Whatever comes of it, the start goes on.
function Invoke-SkipPrologue {
    try {
        $t = Get-PrologueTemplate
        if (-not $t) { Say (T 'prologueNoTemplate'); return }
        $data = Get-ForkData
        $r = Add-PrologueSave $data $t
        switch ($r.state) {
            'past' { Say (T 'prologuePast' @($r.percent, $t.progress)) }
            'there' { Say (T 'prologueThere' @($r.name)) }
            'copied' { Say (T 'prologueCopied' @($r.name, $t.title, $t.progress)) }
            'noSlot' { Say (T 'prologueNoSlot') }
            'noPlace' { Say (T 'prologueNoPlace') }
            default { Say (T 'prologueFailed' @($r.why)) }
        }
    } catch { try { Say (T 'prologueFailed' @($_.Exception.Message)) } catch { } }
}
# The settings' part "Game start": "Skip intro" (offered where the program has the switch, or none
# is chosen yet; named by the name the program reads it by) and "Skip prologue" (offered where the
# package has the save after the prologue; greyed out with that said where it has none). The
# template is looked for again at most every ten seconds, and whenever the runtime is another.
$script:prologueSeen = @{ key = $null; at = [datetime]::MinValue; t = $null }
function Show-Startup {
    if (-not $ui.SkipIntro -or -not $ui.SkipPrologue) { return }
    $ui.HStartup.Text = T 'hStartup'
    $named = if ($script:victory) { Get-SwitchName 'VICTORY_SKIP_INTRO' } elseif ($script:edition) { 'PALMLINE_SKIP_INTRO' } else { 'VICTORY_SKIP_INTRO' }
    $can = (-not $script:victory) -or [bool]$script:knows.VICTORY_SKIP_INTRO
    $ui.SkipIntro.Content = T 'skipIntro'; $ui.SkipIntro.Tag = T 'skipIntroTag' @($named)
    $ui.SkipIntro.IsChecked = [bool]$config.skipIntro; $ui.SkipIntro.IsEnabled = $can; $ui.SkipIntro.Opacity = $(if ($can) { 1 } else { 0.5 })
    $ui.SkipIntro.ToolTip = $(if ($can) { $null } else { T 'noSwitch' })
    # (No nudity: offered where no runtime is chosen yet or the one chosen reads the switch.)
    if ($ui.NoNudity) {
        $nudeCan = (-not $script:victory) -or (Test-KinHas 'VICTORY_NO_NUDITY')
        $nudeNamed = if ($script:kin) { Get-KinName 'VICTORY_NO_NUDITY' } else { 'PALMLINE_NO_NUDITY' }
        $ui.NoNudity.Content = T 'noNudity'; $ui.NoNudity.Tag = T 'noNudityTag' @($nudeNamed)
        $ui.NoNudity.IsChecked = [bool]$config.noNudity; $ui.NoNudity.IsEnabled = $nudeCan; $ui.NoNudity.Opacity = $(if ($nudeCan) { 1 } else { 0.5 })
        $ui.NoNudity.ToolTip = $(if ($nudeCan) { $null } else { T 'noSwitch' })
    }
    $key = "$PSScriptRoot|$($script:root)"
    if ($script:prologueSeen.key -ne $key -or ((Get-Date) - $script:prologueSeen.at).TotalSeconds -gt 10) {
        $script:prologueSeen = @{ key = $key; at = (Get-Date); t = $(try { Get-PrologueTemplate } catch { $null }) }
    }
    $t = $script:prologueSeen.t
    $ui.SkipPrologue.Content = T 'skipPrologue'
    if ($t) {
        $ui.SkipPrologue.Tag = T 'skipPrologueTag' @($t.progress); $ui.SkipPrologue.IsEnabled = $true; $ui.SkipPrologue.Opacity = 1
        $ui.SkipPrologue.IsChecked = [bool]$config.skipPrologue
    } else {
        $ui.SkipPrologue.Tag = T 'noPrologueSave'; $ui.SkipPrologue.IsEnabled = $false; $ui.SkipPrologue.Opacity = 0.5
        $ui.SkipPrologue.IsChecked = $false
    }
}
# The first tab's list of saves (its part "Play"): the fork's own and each one the launcher keeps,
# each with its newest slot. Choosing one does what its chip did (Use-Save): it is the save the
# next start takes. There is no choice of a slot here: the game has its own.
$script:playSaveSync = $false; $script:playSaveWanted = ''
function Show-PlaySaves {
    if (-not $ui.PlaySave) { return }
    $script:playSaveSync = $true
    try {
        $ui.PlaySave.Items.Clear()
        foreach ($name in @('') + @(Get-Saves)) {
            $data = "$(Get-ProfileData $name)"
            $slot = if ($data) { Get-NewestSlot $data } else { $null }
            $sub = if ($slot) { Format-Slot $slot } elseif (-not $data) { T 'slotNoFolder' } else { T 'slotNone' }
            $item = @{ name = $(if ($name) { $name } else { T 'saveOwn' }); sub = $sub; save = $name; slot = $slot; data = $data }
            [void]$ui.PlaySave.Items.Add($item)
            if ("$($config.save)" -eq $name) { $ui.PlaySave.SelectedItem = $item }
        }
    } finally { $script:playSaveSync = $false }
    Show-PlayProgress
}
# How far the save chosen is, over its bar: its newest slot (Format-Slot), and under it which kind
# of slot that is and when it was saved.
function Show-PlayProgress {
    $item = $ui.PlaySave.SelectedItem
    $slot = if ($item) { $item.slot } else { $null }
    $pct = 0.0
    if ($slot) {
        if ($null -ne $slot.progress) { $pct = [double]$slot.progress }
        $ui.PlayProgSay.Text = Format-Slot $slot
        $ui.PlayProgNote.Text = T 'slotFrom' @((T $(if ($slot.auto) { 'slotAuto' } else { 'slotManual' })), $(if ($slot.when) { $slot.when.ToString((T 'date')) } else { '?' }))
    } else {
        $ui.PlayProgSay.Text = T $(if ($item -and -not $item.data) { 'progressNoFolder' } else { 'progressNone' })
        $ui.PlayProgNote.Text = ''
    }
    $ui.PlayProgDone.Width = New-Object Windows.GridLength $pct, ([Windows.GridUnitType]::Star)
    $ui.PlayProgLeft.Width = New-Object Windows.GridLength (100.0 - $pct), ([Windows.GridUnitType]::Star)
    $ui.PlayProgSay.ToolTip = $(if ($slot) { T 'progressTip' } else { $null })
}
# All the part "Play" says: the saves with their slots, and the time and frame rate played.
function Show-PlayMain { Show-PlaySaves; Show-PlayStats }
function Set-SaveTexts {
    $ui.HSaves.Text = T 'hSaves'; $ui.SavesSay.Text = T 'savesSay'; $ui.SNew.Content = T 'sNew'; $ui.SFolder.Content = T 'sFolder'
    $ui.SImport.Content = T 'sImport'; $ui.SImport.ToolTip = T 'sImportTip'
    $ui.SImportDir.Content = T 'sImportDir'; $ui.SImportDir.ToolTip = T 'sImportDirTip'
    Show-SaveList; Show-SaveDetail
}
$ui.SNew.Add_Click({ Invoke-Save 'new' })
$ui.SImport.Add_Click({ Invoke-Save 'import' })
$ui.SImportDir.Add_Click({ Invoke-Save 'importdir' })
$ui.SFolder.Add_Click({ Invoke-Save 'folder' })
# (Chosen in the list: taken into use once the list has closed, as a click on its chip did.)
if ($ui.PlaySave) {
    $ui.PlaySave.Add_SelectionChanged({ param($from, $e)
            if ($script:playSaveSync -or -not $from.SelectedItem) { return }
            $script:playSaveWanted = "$($from.SelectedItem.save)"
            if ($script:playSaveWanted -ne "$($config.save)") { [void]$window.Dispatcher.BeginInvoke([Action] { Use-Save $script:playSaveWanted }, [Windows.Threading.DispatcherPriority]::Background) }
        })
    $ui.PlaySaveManage.Add_Click({ Set-Tab 'saves' })
}
