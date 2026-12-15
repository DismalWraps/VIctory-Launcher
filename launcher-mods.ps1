# The Mods tab: the mods of a Palmline package, listed, switched on and off, installed from a zip or a
# folder, and the nine hotkey slots of the in-game mod menu. Read into launcher.ps1 after the
# other parts (it uses that file's window, texts, questions and functions; it is not run by itself).
# The functions of the first half (up to "The window") need none of that and can be tried alone.
#
# What is listed is what `palmline.exe mods list --json` says (docs/modding.md of Palmline): the
# launcher parses no manifest itself, it only puts the runtime's words into plain ones. The tab
# works for a Palmline program that has the `mods` command; for any other runtime it says so.
#
# What is written, and where: the package's mods folder (<package>\mods\, beside palmline.exe, or
# above bin\ where the program is in one) and nothing else: mods moved into or out of
# mods\.disabled\, installed mods, hotkeys.toml, legacy-confirmed.toml, quarantine.toml (an entry
# taken out), and mods\.install\ (where a zip or a folder is unpacked and looked at before it is
# kept; emptied again). Not the game's folder, not %LOCALAPPDATA%\palmline\mods, not the registry.
#   - enable/disable: the folder or file is moved into mods\.disabled\ or back; never over another.
#   - a legacy .dll/.asi (no manifest, source unknown) is loaded only after a confirmation that is
#     one line in legacy-confirmed.toml: the file's name and its SHA-256.
#   - a mod in quarantine (it faulted, crashed or hung) is let out by taking its entry out of
#     quarantine.toml, after a question.
#   - install: a zip's entries are refused whole if one has "..", an absolute path or a drive
#     letter; the zip or folder is put in mods\.install\, `palmline.exe mods check` runs on each
#     mod in it, and what will be written where is shown with the check's result before anything
#     is kept. A bare .dll/.asi is installed as a legacy file. An existing mod is never
#     overwritten without a question; the old one is then moved into mods\.disabled\, not deleted.
#   - Merge-ModsFolder: an update or a new ready-made version that brings its own mods\ keeps the
#     player's mods, .disabled\, hotkeys.toml, order.toml, quarantine.toml, legacy-confirmed.toml
#     and each mod's settings.toml and store\, and does not bring back a bundled mod the player
#     removed (launcher-edition.ps1, Copy-PackageLeft; launcher-forks.ps1, Install-Release).

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            tabMods = 'MODS'; hMods = 'MODS'
            modsSubList = 'Mods'; modsSubKeys = 'Tastenkürzel'
            modsInstallZip = 'Zip installieren …'; modsInstallDir = 'Ordner installieren …'; modsRefresh = 'Neu lesen'
            modsOpen = 'Mods-Ordner'; modsSdk = 'Mod-SDK'
            modsOnce = 'Nächster Start ohne Mods'; modsOnceTag = 'Nur für einen Start: Die Laufzeit lädt dann keinen Mod (PALMLINE_NO_MODS=1), danach ist der Schalter wieder aus. So lässt sich sehen, ob ein Problem von einem Mod kommt.'
            modsInstallZipTip = 'Installiert einen Mod aus einer .zip-Datei in den Mods-Ordner des Pakets. Vorher wird geprüft und gezeigt, was wohin geschrieben wird.'
            modsInstallDirTip = 'Installiert einen Mod aus einem Ordner (mit mod.toml) oder eine einzelne .dll/.asi in den Mods-Ordner des Pakets.'
            modsOpenTip = 'Öffnet den Mods-Ordner des Pakets im Explorer.'
            modsSdkTip = 'Öffnet den Ordner sdk\ des Pakets, wenn es einen hat.'
            modsPkg = 'Paket: {0}   ·   Mods-Ordner: {1}'
            modsNoRuntime = 'Hier ist keine Laufzeit gewählt. Wähle auf der Seite Spielen (Vorbereitung) oder bei den Forks ein Palmline-Paket, dann erscheinen hier seine Mods.'
            modsNotSupported = 'Mods gibt es nur bei Palmline. Diese Laufzeit ({0}) ist kein Palmline-Paket oder kennt den Befehl „mods“ nicht; dafür verwaltet der Launcher keine Mods.'
            modsLookFailed = 'Die Mods konnten nicht gelesen werden: {0}'
            modsNoMods = 'Keine Mods im Mods-Ordner des Pakets. „Zip installieren“ oder „Ordner installieren“ legt einen an.'
            modsNoRun = 'Hinweis: Dieser Stand von Palmline listet und prüft SDK-Mods, startet sie im Spiel aber noch nicht (sdk_mods_run = false). Alte .dll/.asi-Dateien werden nach der Bestätigung geladen.'
            modsNoModsEnv = 'PALMLINE_NO_MODS=1 ist gesetzt: Der nächste Start lädt keinen Mod.'
            modsOutside = 'Außerhalb des Pakets: diese Mods liegen in einem Ordner, den der Launcher nicht verwaltet; hier nur zur Ansicht.'
            modsRunning = 'Solange Palmline läuft, werden keine Mods geändert. Erst das Spiel beenden.'
            modsRunningTip = 'Nicht, solange Palmline läuft.'
            modsOutsideTip = 'Dieser Ordner gehört nicht zum Paket; der Launcher ändert dort nichts.'
            modState_ready = 'bereit'; modState_left_to_host = 'über Host'; modState_needs_confirmation = 'Bestätigung nötig'; modState_held_back = 'zurückgehalten'
            modState_refused = 'abgelehnt'; modState_conflict = 'Konflikt'; modState_cycle = 'Ladekreis'; modState_missing_requirement = 'Voraussetzung fehlt'
            modState_quarantined = 'Quarantäne'; modState_duplicate = 'doppelt'; modState_disabled = 'aus'
            modWhy_ready = 'Wird beim nächsten Start geladen.'
            modWhy_readyNoRun = 'Hat alle Prüfungen bestanden. Läuft im Spiel, sobald diese Palmline-Version SDK-Mods startet.'
            modWhy_left_to_host = 'Wird von {0} geladen, das daneben liegt.'
            modWhy_needs_confirmation = 'Quelle unbekannt: Wird erst geladen, wenn du die Datei hier bestätigst.'
            modWhy_held_back = 'Wird zurückgehalten, weil eine .asi daneben noch nicht bestätigt ist.'
            modWhy_refused = 'Wird nicht geladen:'
            modWhy_conflict = 'Wird nicht geladen: Konflikt mit {0}.'
            modWhy_cycle = 'Wird nicht geladen: die Ladereihenfolge bildet einen Kreis ({0}).'
            modWhy_missing_requirement = 'Wird nicht geladen: braucht {0}, und das wird nicht geladen.'
            modWhy_quarantined = 'Wird nicht geladen: Beim letzten Mal ist etwas schiefgegangen.'
            modWhy_duplicate = 'Wird nicht geladen: Es gibt ihn schon in einem früheren Ordner.'
            modWhy_disabled = 'Ausgeschaltet: liegt in mods\.disabled\ und wird nicht geladen.'
            modQuarantineReason = 'Palmline schrieb dazu: {0}'
            modKind_native = 'SDK-Mod'; modKind_lua = 'Lua-Mod'; modKind_unknown = 'unlesbar'; modKind_legacy_dll = 'alte DLL'; modKind_legacy_asi = 'ASI (ViceHook)'
            modRole_package = 'im Paket'; modRole_exe = 'neben palmline.exe'; modRole_user = 'außerhalb des Pakets'
            modNoSource = 'Quelle unbekannt'
            modBtnOff = 'Ausschalten'; modBtnOn = 'Einschalten'; modBtnConfirm = 'Bestätigen …'; modBtnRelease = 'Aus Quarantäne lassen …'
            modBtnOffTip = 'Verschiebt den Mod nach mods\.disabled\. Er wird beim nächsten Start nicht geladen.'
            modBtnOnTip = 'Verschiebt den Mod aus mods\.disabled\ zurück. Er wird beim nächsten Start geladen, wenn nichts dagegen spricht.'
            modBtnConfirmTip = 'Die Quelle dieser Datei ist unbekannt. Hier bestätigst du sie einmal; dann lädt Palmline sie.'
            modBtnReleaseTip = 'Nimmt den Mod aus quarantine.toml, damit er beim nächsten Start wieder geladen wird.'
            modProb_manifest_unreadable = 'mod.toml ist nicht lesbar.'
            modProb_manifest_syntax = 'mod.toml ist fehlerhaft geschrieben.'
            modProb_manifest_field = 'Ein Feld in mod.toml fehlt oder ist ungültig.'
            modProb_id_not_folder = 'Die id in mod.toml passt nicht zum Namen des Ordners.'
            modProb_license_missing = 'Es ist keine Lizenz angegeben.'
            modProb_license_invalid = 'Die Lizenz ist kein gültiger SPDX-Ausdruck.'
            modProb_license_not_compatible = 'Die Lizenz ist nicht mit GPL-3.0 vereinbar (oder unbekannt).'
            modProb_source_missing = 'Der Quelltext fehlt: weder eine Adresse in mod.toml noch ein Ordner src\ im Mod. Palmline lädt keinen Mod ohne Quelltext.'
            modProb_source_url_invalid = 'Die Adresse des Quelltexts ist keine gültige http(s)-Adresse.'
            modProb_kind_not_supported_yet = 'Diese Art von Mod wird noch nicht unterstützt.'
            modProb_entry_invalid = 'Der Eintrag „entry“ in mod.toml ist ungültig.'
            modProb_entry_not_found = 'Die DLL des Mods fehlt oder ist nicht lesbar.'
            modProb_entry_no_export = 'Die DLL ist kein Palmline-Mod (es fehlt der Einstieg palmline_mod_v1).'
            modProb_abi_invalid = 'Die Angabe zur Mod-ABI ist ungültig.'
            modProb_abi_major_unsupported = 'Der Mod ist für eine andere Hauptversion der Mod-ABI gebaut.'
            modProb_abi_minor_too_new = 'Der Mod braucht eine neuere Mod-ABI, als diese Palmline-Version bietet.'
            modProb_file_hash_mismatch = 'Eine Datei des Mods hat nicht die SHA-256, die mod.toml festhält (verändert oder beschädigt).'
            modProb_file_unreadable = 'Eine Datei des Mods ist nicht lesbar.'
            modProb_unknown_key = 'mod.toml enthält einen unbekannten Schlüssel (nur ein Hinweis).'
            modProb_duplicate_file = 'Dieselbe Datei liegt schon in einem früheren Ordner.'
            modProb_order_overruled = 'Deine Reihenfolge widerspricht den Regeln der Mods und wird nicht befolgt.'
            modsPlain = 'Palmline sagt: {0}'
            modMeta = 'id: {0}'; modMetaAuthors = 'von {0}'; modMetaLicense = 'Lizenz {0}'; modMetaSha = 'SHA-256 {0}…'
            modsRes_disabled = '{0} ausgeschaltet (nach mods\.disabled\ verschoben). Gilt ab dem nächsten Start.'
            modsRes_enabled = '{0} eingeschaltet (aus mods\.disabled\ zurückgeholt). Gilt ab dem nächsten Start.'
            modsRes_exists = 'Nicht verschoben: {0} gibt es am Ziel schon. Es wird nichts überschrieben.'
            modsRes_outside = 'Nicht verschoben: {0} liegt nicht im Mods-Ordner des Pakets.'
            modsRes_gone = 'Nicht verschoben: {0} ist nicht mehr da. Die Liste wird neu gelesen.'
            modsRes_failed = 'Fehlgeschlagen: {0}'
            modsRes_confirmed = '{0} bestätigt (SHA-256 in legacy-confirmed.toml eingetragen). Gilt ab dem nächsten Start.'
            modsRes_changed = '{0} hat sich seit dem Lesen der Liste geändert. Die Liste wird neu gelesen; bitte noch einmal ansehen.'
            modsRes_released = '{0} ist aus der Quarantäne (Eintrag aus quarantine.toml genommen). Gilt ab dem nächsten Start.'
            modsRes_notheld = '{0} stand nicht (mehr) in quarantine.toml.'
            modsRes_keySaved = 'Tastenkürzel gespeichert (hotkeys.toml).'
            modsRes_keyBad = 'Das ist kein Tastenname: {0}. Beispiele: Alt+Num1, Ctrl+K, F10, none.'
            modsRes_installed = '{0} installiert.'
            modsRes_installNone = 'Nichts installiert.'
            askModOffTitle = '{0} ausschalten?'
            askModConfirmTitle = '{0} bestätigen?'
            askModConfirm = 'QUELLE UNBEKANNT.{1}{0} ist eine Datei ohne Mod-Beschreibung und ohne Quelltext. Niemand hat geprüft, was sie tut; im Spiel läuft sie mit allen Rechten des Spiels, und ein Absturz kann das ganze Spiel mitnehmen.{1}{1}Palmline lädt sie nur, wenn du sie einmal bestätigst. Die Bestätigung gilt für genau diese Datei (SHA-256 {2}…); wird sie verändert, musst du sie neu bestätigen.{1}{1}Der Launcher schreibt dafür eine Zeile in {3}.'
            askModConfirmYes = 'Ich kenne die Quelle: bestätigen'
            askModReleaseTitle = '{0} aus der Quarantäne lassen?'
            askModRelease = '{0} ist beim letzten Mal abgestürzt, hängen geblieben oder hat einen Fehler gemeldet.{1}{2}{1}Palmline lädt ihn beim nächsten Start wieder. Passiert dasselbe noch einmal, kommt er wieder in Quarantäne. Der Launcher nimmt dafür den Eintrag aus {3}.'
            askModReleaseYes = 'Wieder laden lassen'
            askInstallModTitle = 'Mod installieren?'
            askInstallModNone = 'Nichts zu installieren'
            askInstallMod = 'Aus {0}:{1}{1}{2}{1}{3}'
            askInstallModYes = 'Installieren'
            modsOk = 'OK'
            modPlanTo = '  wird geschrieben nach: {0} ({1} Dateien, {2:n1} MB)'
            modPlanSdk = '• SDK-Mod {0} {1}: Prüfung „mods check“: {2}.'
            modPlanRefused = '• {0}: von der Prüfung abgelehnt, wird nicht installiert.'
            modPlanLegacy = '• {0}: alte DLL/ASI ohne Mod-Beschreibung, Quelle unbekannt. Geschrieben nach {1}. Sie wird erst nach deiner Bestätigung hier im Tab geladen.'
            modPlanReplace = '  ACHTUNG: {0} gibt es schon. Es wird nach {1} verschoben (nicht gelöscht) und durch diese Fassung ersetzt; seine settings.toml und store\ bleiben.'
            modPlanReplaceFile = '  ACHTUNG: {0} gibt es schon. Es wird nach {1} verschoben (nicht gelöscht) und durch diese Datei ersetzt.'
            modPlanNothing = 'Hier ist nichts, was sich installieren ließe.'
            modPlanTail = 'Es ist noch nichts geschrieben. Erst „Installieren“ legt die Dateien an; sie gelten ab dem nächsten Start.'
            modInstallWhy_kind = 'Das ist weder eine .zip-Datei noch ein Ordner noch eine .dll/.asi-Datei: {0}'
            modInstallWhy_zipPath = 'Die Zip-Datei wird abgelehnt: der Eintrag „{0}“ hat einen Pfad mit „..“, einen absoluten Pfad oder einen Laufwerksbuchstaben. Es wurde nichts entpackt.'
            modInstallWhy_zipBig = 'Die Zip-Datei wird abgelehnt: sie ist entpackt zu groß oder hat zu viele Einträge ({0}). Es wurde nichts entpackt.'
            modInstallWhy_zipBad = 'Die Zip-Datei ist nicht zu lesen: {0}'
            modInstallWhy_link = 'Der Ordner enthält eine Verknüpfung ({0}); so etwas wird nicht übernommen.'
            modInstallWhy_none = 'Darin ist kein Mod zu finden (keine mod.toml in einem Ordner und keine .dll/.asi).'
            modInstallWhy_nodir = 'Der Mods-Ordner des Pakets lässt sich nicht anlegen: {0}'
            modInstallWhy_check = 'Die Prüfung „palmline.exe mods check“ lief nicht: {0}'
            modInstallWhy_id = 'Die id in mod.toml ist ungültig; so kann der Mod nicht installiert werden.'
            modInstallWhy_name = 'Der Dateiname ist nicht zulässig: {0}'
            keysSay = 'Neun Plätze für Tastenkürzel: Jeder führt eine Aktion eines Mods aus, wenn die Taste im Spiel gedrückt wird (Standard: Alt+Num1 bis Alt+Num9). Zur Wahl stehen die Aktionen der Mods, die geladen werden. Geändert wird sofort in hotkeys.toml.'
            keysNone = '(nichts)'; keysSlot = 'Platz {0}'; keysDefault = 'Standard'
            keysDefaultTip = 'Setzt die Taste dieses Platzes auf {0} zurück.'
            keysUnavailable = '{0} (nicht verfügbar)'
            keysKeyTip = 'Die Taste, zum Beispiel Alt+Num1, Ctrl+Shift+K, F10 oder none. Mit Enter übernehmen.'
            keysDup = '{0} ist auch die Taste von Platz {1}.'
            keysTaken = '{0} wird schon {1} benutzt.'
            keysTakenF1 = 'vom Einstellungsmenü (F1)'; keysTakenF2 = 'vom Mod-Menü (F2)'; keysTakenF3 = 'von der Leistungsanzeige (F3)'; keysTakenF5 = 'vom Fußmodus (F5)'; keysTakenF6 = 'vom Maus-Fang (F6)'
            keysTakenF7 = 'von der Ego-Sicht (F7)'; keysTakenF8 = 'von der Fahrzeugkamera (F8)'; keysTakenF9 = 'von den Details der Leistungsanzeige (F9)'; keysTakenBr = 'von der Mausempfindlichkeit'; keysTakenAltEnter = 'vom Vollbild (Alt+Enter)'
            keysHome = 'Hinweis: Palmline liest hotkeys.toml hier aus {0}, nicht aus dem Mods-Ordner des Pakets. Der Launcher schreibt nur in den Ordner des Pakets.'
            keysNoActions = 'Keine Aktionen zur Wahl: kein geladener Mod meldet welche.'
            keysFile = 'Gespeichert wird in {0}'
            modsCarried = 'Aus dem Mods-Ordner der alten Version übernommen: {0} Einträge (deine Mods, Einstellungen und Tastenkürzel).'
        }
        en = @{
            tabMods = 'MODS'; hMods = 'MODS'
            modsSubList = 'Mods'; modsSubKeys = 'Hotkeys'
            modsInstallZip = 'Install zip …'; modsInstallDir = 'Install folder …'; modsRefresh = 'Read again'
            modsOpen = 'Mods folder'; modsSdk = 'Mod SDK'
            modsOnce = 'Next start without mods'; modsOnceTag = 'For one start only: the runtime then loads no mod (PALMLINE_NO_MODS=1), and the switch is off again afterwards. A way to see whether a problem comes from a mod.'
            modsInstallZipTip = 'Installs a mod from a .zip file into the package''s mods folder. What is written where is checked and shown first.'
            modsInstallDirTip = 'Installs a mod from a folder (with mod.toml), or a single .dll/.asi, into the package''s mods folder.'
            modsOpenTip = 'Opens the package''s mods folder in Explorer.'
            modsSdkTip = 'Opens the package''s sdk\ folder, if it has one.'
            modsPkg = 'Package: {0}   ·   mods folder: {1}'
            modsNoRuntime = 'No runtime is chosen here. Pick a Palmline package on the Play page (preparation) or under Forks, and its mods show up here.'
            modsNotSupported = 'Mods exist for Palmline only. This runtime ({0}) is no Palmline package or does not know the command "mods"; the launcher manages no mods for it.'
            modsLookFailed = 'The mods could not be read: {0}'
            modsNoMods = 'No mods in the package''s mods folder. "Install zip" or "Install folder" adds one.'
            modsNoRun = 'Note: this build of Palmline lists and checks SDK mods but does not start them in the game yet (sdk_mods_run = false). Old .dll/.asi files load after you confirm them.'
            modsNoModsEnv = 'PALMLINE_NO_MODS=1 is set: the next start loads no mod.'
            modsOutside = 'Outside the package: these mods lie in a folder the launcher does not manage; shown for information only.'
            modsRunning = 'No mods are changed while Palmline runs. End the game first.'
            modsRunningTip = 'Not while Palmline runs.'
            modsOutsideTip = 'This folder is not part of the package; the launcher changes nothing there.'
            modState_ready = 'ready'; modState_left_to_host = 'via host'; modState_needs_confirmation = 'needs confirmation'; modState_held_back = 'held back'
            modState_refused = 'refused'; modState_conflict = 'conflict'; modState_cycle = 'load cycle'; modState_missing_requirement = 'requirement missing'
            modState_quarantined = 'quarantined'; modState_duplicate = 'duplicate'; modState_disabled = 'off'
            modWhy_ready = 'Loads at the next start.'
            modWhy_readyNoRun = 'Passed every check. It runs in the game once this Palmline starts SDK mods.'
            modWhy_left_to_host = 'Loaded by {0}, which lies beside it.'
            modWhy_needs_confirmation = 'Source unknown: it loads only after you confirm the file here.'
            modWhy_held_back = 'Held back because an .asi beside it is not confirmed yet.'
            modWhy_refused = 'Does not load:'
            modWhy_conflict = 'Does not load: it conflicts with {0}.'
            modWhy_cycle = 'Does not load: its load order forms a cycle ({0}).'
            modWhy_missing_requirement = 'Does not load: it needs {0}, which does not load.'
            modWhy_quarantined = 'Does not load: something went wrong last time.'
            modWhy_duplicate = 'Does not load: the same one is in an earlier folder.'
            modWhy_disabled = 'Turned off: it lies in mods\.disabled\ and does not load.'
            modQuarantineReason = 'Palmline wrote: {0}'
            modKind_native = 'SDK mod'; modKind_lua = 'Lua mod'; modKind_unknown = 'unreadable'; modKind_legacy_dll = 'legacy DLL'; modKind_legacy_asi = 'ASI (ViceHook)'
            modRole_package = 'in the package'; modRole_exe = 'beside palmline.exe'; modRole_user = 'outside the package'
            modNoSource = 'source unknown'
            modBtnOff = 'Turn off'; modBtnOn = 'Turn on'; modBtnConfirm = 'Confirm …'; modBtnRelease = 'Let out of quarantine …'
            modBtnOffTip = 'Moves the mod into mods\.disabled\. It does not load at the next start.'
            modBtnOnTip = 'Moves the mod back out of mods\.disabled\. It loads at the next start if nothing speaks against it.'
            modBtnConfirmTip = 'The source of this file is unknown. You confirm it once here; then Palmline loads it.'
            modBtnReleaseTip = 'Takes the mod out of quarantine.toml so it loads again at the next start.'
            modProb_manifest_unreadable = 'mod.toml cannot be read.'
            modProb_manifest_syntax = 'mod.toml has a syntax error.'
            modProb_manifest_field = 'A field in mod.toml is missing or invalid.'
            modProb_id_not_folder = 'The id in mod.toml does not match the folder''s name.'
            modProb_license_missing = 'No licence is named.'
            modProb_license_invalid = 'The licence is not a valid SPDX expression.'
            modProb_license_not_compatible = 'The licence is not compatible with GPL-3.0 (or not known to be).'
            modProb_source_missing = 'The source is missing: no address in mod.toml and no src\ folder in the mod. Palmline loads no mod without its source.'
            modProb_source_url_invalid = 'The source address is not a valid http(s) address.'
            modProb_kind_not_supported_yet = 'This kind of mod is not supported yet.'
            modProb_entry_invalid = 'The "entry" in mod.toml is invalid.'
            modProb_entry_not_found = 'The mod''s DLL is missing or cannot be read.'
            modProb_entry_no_export = 'The DLL is no Palmline mod (the entry palmline_mod_v1 is missing).'
            modProb_abi_invalid = 'The mod ABI it names is invalid.'
            modProb_abi_major_unsupported = 'The mod was built for another major version of the mod ABI.'
            modProb_abi_minor_too_new = 'The mod needs a newer mod ABI than this Palmline offers.'
            modProb_file_hash_mismatch = 'A file of the mod does not have the SHA-256 that mod.toml records (changed or damaged).'
            modProb_file_unreadable = 'A file of the mod cannot be read.'
            modProb_unknown_key = 'mod.toml has a key that is not known (a note only).'
            modProb_duplicate_file = 'The same file lies in an earlier folder.'
            modProb_order_overruled = 'Your order contradicts the mods'' own rules and is not followed.'
            modsPlain = 'Palmline says: {0}'
            modMeta = 'id: {0}'; modMetaAuthors = 'by {0}'; modMetaLicense = 'licence {0}'; modMetaSha = 'SHA-256 {0}…'
            modsRes_disabled = '{0} turned off (moved to mods\.disabled\). Takes effect at the next start.'
            modsRes_enabled = '{0} turned on (moved back out of mods\.disabled\). Takes effect at the next start.'
            modsRes_exists = 'Not moved: {0} is there already at the destination. Nothing is overwritten.'
            modsRes_outside = 'Not moved: {0} is not in the package''s mods folder.'
            modsRes_gone = 'Not moved: {0} is not there any more. The list is read again.'
            modsRes_failed = 'Failed: {0}'
            modsRes_confirmed = '{0} confirmed (its SHA-256 is in legacy-confirmed.toml). Takes effect at the next start.'
            modsRes_changed = '{0} has changed since the list was read. The list is read again; please look at it once more.'
            modsRes_released = '{0} is out of quarantine (its entry was taken out of quarantine.toml). Takes effect at the next start.'
            modsRes_notheld = '{0} was not (any more) in quarantine.toml.'
            modsRes_keySaved = 'Hotkey saved (hotkeys.toml).'
            modsRes_keyBad = 'That is no key name: {0}. Examples: Alt+Num1, Ctrl+K, F10, none.'
            modsRes_installed = '{0} installed.'
            modsRes_installNone = 'Nothing installed.'
            askModOffTitle = 'Turn {0} off?'
            askModConfirmTitle = 'Confirm {0}?'
            askModConfirm = 'SOURCE UNKNOWN.{1}{0} is a file without a mod description and without source. Nobody has checked what it does; in the game it runs with all the rights of the game, and a crash in it can take the whole game down.{1}{1}Palmline loads it only if you confirm it once. The confirmation holds for exactly this file (SHA-256 {2}…); if the file changes, you have to confirm it again.{1}{1}For that the launcher writes one line into {3}.'
            askModConfirmYes = 'I know the source: confirm'
            askModReleaseTitle = 'Let {0} out of quarantine?'
            askModRelease = '{0} crashed, hung or reported a fault last time.{1}{2}{1}Palmline loads it again at the next start. If the same happens again it goes back into quarantine. For that the launcher takes its entry out of {3}.'
            askModReleaseYes = 'Let it load again'
            askInstallModTitle = 'Install this mod?'
            askInstallModNone = 'Nothing to install'
            askInstallMod = 'From {0}:{1}{1}{2}{1}{3}'
            askInstallModYes = 'Install'
            modsOk = 'OK'
            modPlanTo = '  will be written to: {0} ({1} files, {2:n1} MB)'
            modPlanSdk = '• SDK mod {0} {1}: check "mods check": {2}.'
            modPlanRefused = '• {0}: refused by the check, it is not installed.'
            modPlanLegacy = '• {0}: legacy DLL/ASI without a mod description, source unknown. Written to {1}. It loads only after you confirm it here in this tab.'
            modPlanReplace = '  CAUTION: {0} is there already. It is moved to {1} (not deleted) and replaced by this version; its settings.toml and store\ stay.'
            modPlanReplaceFile = '  CAUTION: {0} is there already. It is moved to {1} (not deleted) and replaced by this file.'
            modPlanNothing = 'There is nothing here that can be installed.'
            modPlanTail = 'Nothing is written yet. Only "Install" puts the files in place; they apply from the next start.'
            modInstallWhy_kind = 'That is neither a .zip file nor a folder nor a .dll/.asi file: {0}'
            modInstallWhy_zipPath = 'The zip is refused: the entry "{0}" has a path with "..", an absolute path or a drive letter. Nothing was unpacked.'
            modInstallWhy_zipBig = 'The zip is refused: unpacked it is too large or has too many entries ({0}). Nothing was unpacked.'
            modInstallWhy_zipBad = 'The zip cannot be read: {0}'
            modInstallWhy_link = 'The folder holds a link ({0}); such a thing is not taken over.'
            modInstallWhy_none = 'No mod can be found in it (no mod.toml in a folder and no .dll/.asi).'
            modInstallWhy_nodir = 'The package''s mods folder cannot be made: {0}'
            modInstallWhy_check = 'The check "palmline.exe mods check" did not run: {0}'
            modInstallWhy_id = 'The id in mod.toml is invalid; the mod cannot be installed like that.'
            modInstallWhy_name = 'The file name is not allowed: {0}'
            keysSay = 'Nine slots for hotkeys: each runs one action of a mod when its key is pressed in the game (default: Alt+Num1 to Alt+Num9). The actions to choose from are those of the mods that load. A change is written to hotkeys.toml at once.'
            keysNone = '(nothing)'; keysSlot = 'Slot {0}'; keysDefault = 'Default'
            keysDefaultTip = 'Puts this slot''s key back to {0}.'
            keysUnavailable = '{0} (not available)'
            keysKeyTip = 'The key, for example Alt+Num1, Ctrl+Shift+K, F10 or none. Enter takes it.'
            keysDup = '{0} is also slot {1}''s key.'
            keysTaken = '{0} is already used by {1}.'
            keysTakenF1 = 'the settings menu (F1)'; keysTakenF2 = 'the mod menu (F2)'; keysTakenF3 = 'the performance panel (F3)'; keysTakenF5 = 'the on-foot mode (F5)'; keysTakenF6 = 'the mouse capture (F6)'
            keysTakenF7 = 'first person (F7)'; keysTakenF8 = 'the vehicle camera (F8)'; keysTakenF9 = 'the performance panel''s details (F9)'; keysTakenBr = 'the mouse sensitivity'; keysTakenAltEnter = 'full screen (Alt+Enter)'
            keysHome = 'Note: Palmline reads hotkeys.toml from {0} here, not from the package''s mods folder. The launcher writes only into the package''s folder.'
            keysNoActions = 'No actions to choose from: no mod that loads names any.'
            keysFile = 'Saved in {0}'
            modsCarried = 'Taken over from the old version''s mods folder: {0} entries (your mods, settings and hotkeys).'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}

# ---- Running palmline.exe ----
# One argument as Windows' command line wants it.
function Get-ModsArg($a) {
    $a = "$a"
    if ($a -ne '' -and $a -notmatch '[\s"]') { return $a }
    $s = [regex]::Replace($a, '(\\*)"', '$1$1\"')
    $s = [regex]::Replace($s, '(\\+)$', '$1$1')
    '"' + $s + '"'
}
# palmline.exe with the arguments given, its output read; `code` -1 where it did not end in time.
function Invoke-ModsExe($exe, [string[]]$arguments, [int]$wait = 30000) {
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $exe; $psi.Arguments = (@($arguments | ForEach-Object { Get-ModsArg $_ }) -join ' ')
    $psi.WorkingDirectory = Split-Path $exe
    $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [Text.Encoding]::UTF8; $psi.StandardErrorEncoding = [Text.Encoding]::UTF8
    try { $p = [Diagnostics.Process]::Start($psi) } catch { return @{ code = -1; out = ''; err = "$($_.Exception.Message)" } }
    $err = $p.StandardError.ReadToEndAsync(); $out = $p.StandardOutput.ReadToEndAsync()
    if (-not $p.WaitForExit($wait)) { try { $p.Kill() } catch { }; return @{ code = -1; out = ''; err = 'no answer in time' } }
    [void]$p.WaitForExit()
    @{ code = $p.ExitCode; out = "$($out.Result)"; err = "$($err.Result)" }
}
# The JSON a command printed (from its first brace), or $null.
function Read-ModsJson($text) {
    $i = "$text".IndexOf('{')
    if ($i -lt 0) { return $null }
    try { "$text".Substring($i) | ConvertFrom-Json } catch { $null }
}
$script:modsSupport = @{}
# Whether this palmline.exe has the command `mods list` (asked once for each file and date).
function Test-ModsSupport($exe) {
    if (-not $exe -or -not (Test-Path -LiteralPath $exe -PathType Leaf)) { return $false }
    $key = "$exe|$((Get-Item -LiteralPath $exe).LastWriteTimeUtc.Ticks)"
    if (-not $script:modsSupport.ContainsKey($key)) {
        $r = Invoke-ModsExe $exe @('mods', '--help') 15000
        $script:modsSupport[$key] = ($r.code -eq 0 -and $r.out -match '(?m)^\s+list\b')
    }
    [bool]$script:modsSupport[$key]
}
# The package a Palmline program belongs to and its mods folder: `$exe` is a palmline.exe, in the
# package's folder or in a bin\ below it. $null for any other program.
function Get-ModsTargetOf($exe) {
    if (-not "$exe" -or (Split-Path "$exe" -Leaf) -ne 'palmline.exe') { return $null }
    $dir = Split-Path "$exe"
    $pkg = if ((Split-Path $dir -Leaf) -eq 'bin' -and (Split-Path $dir)) { Split-Path $dir } else { $dir }
    @{ exe = "$exe"; pkg = $pkg; mods = (Join-Path $pkg 'mods') }
}
function Get-ModsFull($path) { [IO.Path]::GetFullPath("$path").TrimEnd('\') }
# Whether `$path` lies inside `$folder` (not the folder itself).
function Test-ModsInside($path, $folder) {
    (Get-ModsFull $path).StartsWith((Get-ModsFull $folder) + '\', [StringComparison]::OrdinalIgnoreCase)
}
# What the runtime says of the mods: the package's own folder (listed with --dir) and, from a
# second look without it, the mods of the other folders it loads from (read-only here).
# `error` says why there is nothing.
function Get-ModsData($t) {
    $r = Invoke-ModsExe $t.exe @('mods', 'list', '--json', '--dir', $t.mods)
    $data = Read-ModsJson $r.out
    if (-not $data -or $r.code -ne 0) { return @{ error = $(if ("$($r.err)".Trim()) { "$($r.err)".Trim().Split("`n")[-1].Trim() } else { "exit $($r.code)" }) } }
    $mine = Get-ModsFull $t.mods
    $mods = @(@($data.mods) | ForEach-Object { $_ | Add-Member -NotePropertyName managed -NotePropertyValue $true -Force -PassThru })
    $outside = @()
    $first = ''
    $r2 = Invoke-ModsExe $t.exe @('mods', 'list', '--json')
    $d2 = Read-ModsJson $r2.out
    if ($d2 -and $r2.code -eq 0) {
        if (@($d2.folders).Count) { $first = "$(@($d2.folders)[0].path)" }
        foreach ($m in @($d2.mods)) {
            if ("$($m.folder)" -and ((Get-ModsFull $m.folder) -ne $mine) -and -not (Test-ModsInside $m.path $t.mods)) {
                $outside += ($m | Add-Member -NotePropertyName managed -NotePropertyValue $false -Force -PassThru)
            }
        }
    }
    @{ error = ''; data = $data; mods = $mods; outside = $outside; first = $first }
}

# ---- Files the launcher writes in the mods folder ----
function Write-ModsFile($file, $text) {
    $new = "$file.$PID.new"
    try {
        [IO.File]::WriteAllText($new, $text, (New-Object Text.UTF8Encoding $false))
        if ([IO.File]::Exists($file)) { try { [IO.File]::Replace($new, $file, [NullString]::Value) } catch { [IO.File]::Copy($new, $file, $true) } }
        else { [IO.File]::Move($new, $file) }
    } finally { try { if ([IO.File]::Exists($new)) { [IO.File]::Delete($new) } } catch { } }
}
function Read-ModsFile($file) {
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { return '' }
    "$([IO.File]::ReadAllText($file))"
}
# A text cut at the lines `[[name]]`: what is before the first, and each block with its line.
function Split-ModsBlocks($text, $name) {
    $head = ''
    $blocks = New-Object Collections.Generic.List[string]
    $current = $null
    foreach ($line in ("$text" -split "`r?`n")) {
        if ($line -match "^\s*\[\[$([regex]::Escape($name))\]\]\s*$") {
            if ($null -ne $current) { $blocks.Add($current.TrimEnd()) }
            $current = $line
        } elseif ($null -ne $current) { $current += "`n" + $line }
        else { $head += $line + "`n" }
    }
    if ($null -ne $current) { $blocks.Add($current.TrimEnd()) }
    @{ head = $head; blocks = @($blocks.ToArray()) }
}
function Get-ModsBlockValue($block, $key) {
    $m = [regex]::Match("$block", "(?m)^\s*$([regex]::Escape($key))\s*=\s*""((?:[^""\\]|\\.)*)""")
    if (-not $m.Success) { return $null }
    [regex]::Replace($m.Groups[1].Value, '\\(.)', { param($x) switch ($x.Groups[1].Value) { 'n' { "`n" } 't' { "`t" } default { $x.Groups[1].Value } } })
}
function Get-ModsHash($file) { (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant() }

# Legacy files: the player's confirmation, one block for each file.
function Add-ModsConfirmation($mods, $name, $sha) {
    $file = Join-Path $mods 'legacy-confirmed.toml'
    $parts = Split-ModsBlocks (Read-ModsFile $file) 'confirmed'
    $head = $parts.head
    if (-not $head.Trim()) { $head = "# Written by the Palmline launcher.`nformat = 1`n" }
    $keep = @($parts.blocks | Where-Object { (Get-ModsBlockValue $_ 'sha256') -ne $sha -and (Get-ModsBlockValue $_ 'file') -ne $name })
    $mine = "[[confirmed]]`nfile = ""$($name.Replace('\', '\\').Replace('"', '\"'))""`nsha256 = ""$sha"""
    $text = $head.TrimEnd() + "`n"
    foreach ($b in @($keep) + @($mine)) { $text += "`n$b`n" }
    Write-ModsFile $file $text
}
# Quarantine: the entry of a mod taken out. Whether there was one. The file goes where none is left
# (as Palmline does it).
function Remove-ModsQuarantine($mods, $id) {
    $file = Join-Path $mods 'quarantine.toml'
    $text = Read-ModsFile $file
    if (-not $text) { return $false }
    $parts = Split-ModsBlocks $text 'quarantined'
    $keep = @($parts.blocks | Where-Object { (Get-ModsBlockValue $_ 'id') -ne $id })
    if ($keep.Count -eq @($parts.blocks).Count) { return $false }
    if (-not $keep.Count) { Remove-Item -LiteralPath $file -Force; return $true }
    $out = $parts.head.TrimEnd() + "`n"
    foreach ($b in $keep) { $out += "`n$b`n" }
    Write-ModsFile $file $out
    $true
}
# What Palmline wrote for a mod in quarantine: its reason ('' where none).
function Get-ModsQuarantineReason($mods, $id) {
    $parts = Split-ModsBlocks (Read-ModsFile (Join-Path $mods 'quarantine.toml')) 'quarantined'
    foreach ($b in $parts.blocks) { if ((Get-ModsBlockValue $b 'id') -eq $id) { return "$(Get-ModsBlockValue $b 'reason')" } }
    ''
}

# ---- Switching a mod on and off ----
# A mod's folder or file moved into mods\.disabled\ or back. Never over another thing.
# Returns @{ ok; code = disabled | enabled | exists | outside | gone | failed; why; name; to }.
function Set-ModEnabled($mods, $path, [bool]$enable) {
    $name = Split-Path "$path" -Leaf
    $res = @{ ok = $false; code = 'failed'; why = ''; name = $name; to = '' }
    $off = Join-Path $mods '.disabled'
    $inFolder = if ($enable) { $off } else { $mods }
    if ((Get-ModsFull (Split-Path (Get-ModsFull $path))) -ne (Get-ModsFull $inFolder) -or $name.StartsWith('.')) { $res.code = 'outside'; return $res }
    $isDir = Test-Path -LiteralPath $path -PathType Container
    if (-not $isDir -and -not (Test-Path -LiteralPath $path -PathType Leaf)) { $res.code = 'gone'; return $res }
    $to = if ($enable) { Join-Path $mods $name } else { Join-Path $off $name }
    $res.to = $to
    if (Test-Path -LiteralPath $to) { $res.code = 'exists'; return $res }
    try {
        if (-not $enable) { [void][IO.Directory]::CreateDirectory($off) }
        if ($isDir) { [IO.Directory]::Move($path, $to) } else { [IO.File]::Move($path, $to) }
        $res.ok = $true; $res.code = $(if ($enable) { 'enabled' } else { 'disabled' })
    } catch { $why = $_.Exception; while ($why.InnerException) { $why = $why.InnerException }; $res.why = "$($why.Message)".Trim() }
    $res
}
# A legacy file confirmed: its SHA-256 as it is now, to be the one the list showed.
# Returns @{ ok; code = confirmed | changed | gone | failed; sha; why }.
function Confirm-ModLegacy($mods, $path, $listedSha) {
    $res = @{ ok = $false; code = 'failed'; sha = ''; why = '' }
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { $res.code = 'gone'; return $res }
    if ((Get-ModsFull (Split-Path (Get-ModsFull $path))) -ne (Get-ModsFull $mods)) { $res.code = 'outside'; return $res }
    try {
        $sha = Get-ModsHash $path; $res.sha = $sha
        if ($listedSha -and $sha -ne "$listedSha".ToLowerInvariant()) { $res.code = 'changed'; return $res }
        Add-ModsConfirmation $mods (Split-Path $path -Leaf) $sha
        $res.ok = $true; $res.code = 'confirmed'
    } catch { $res.why = "$($_.Exception.Message)".Trim() }
    $res
}

# ---- Installing ----
# Whether a zip entry's name stays inside the folder it is unpacked into.
function Test-ModsEntryName($name) {
    $n = "$name".Replace('\', '/')
    if (-not $n -or $n.StartsWith('/') -or $n.Contains(':')) { return $false }
    if ($n -match '[<>"|?*\x00-\x1f]') { return $false }
    foreach ($part in $n.Split('/')) { if ($part -eq '..') { return $false } }
    $true
}
# Unpacks a zip into `$dest` (made new): every entry's name is looked at first, and one that
# leaves the folder refuses the whole zip. Returns @{ ok; why = '' | zipPath | zipBig | zipBad; detail }.
function Expand-ModsZip($zip, $dest, [long]$mostBytes = 1GB, [int]$mostEntries = 20000) {
    $res = @{ ok = $false; why = ''; detail = '' }
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    try { $archive = [IO.Compression.ZipFile]::OpenRead($zip) } catch { $res.why = 'zipBad'; $res.detail = "$($_.Exception.Message)"; return $res }
    try {
        $total = 0L
        if ($archive.Entries.Count -gt $mostEntries) { $res.why = 'zipBig'; $res.detail = "$($archive.Entries.Count)"; return $res }
        foreach ($e in $archive.Entries) {
            if (-not (Test-ModsEntryName $e.FullName)) { $res.why = 'zipPath'; $res.detail = $e.FullName; return $res }
            $total += $e.Length
            if ($total -gt $mostBytes) { $res.why = 'zipBig'; $res.detail = "$([math]::Round($total / 1MB)) MB"; return $res }
        }
        [void][IO.Directory]::CreateDirectory($dest)
        $root = (Get-ModsFull $dest) + '\'
        foreach ($e in $archive.Entries) {
            $target = [IO.Path]::GetFullPath((Join-Path $dest ($e.FullName.Replace('/', '\'))))
            if (-not $target.StartsWith($root, [StringComparison]::OrdinalIgnoreCase) -and $target.TrimEnd('\') -ne $root.TrimEnd('\')) { $res.why = 'zipPath'; $res.detail = $e.FullName; return $res }
            if ($e.FullName.EndsWith('/') -or $e.FullName.EndsWith('\')) { [void][IO.Directory]::CreateDirectory($target); continue }
            [void][IO.Directory]::CreateDirectory((Split-Path $target))
            [IO.Compression.ZipFileExtensions]::ExtractToFile($e, $target, $false)
        }
        $res.ok = $true
    } catch { $res.why = 'zipBad'; $res.detail = "$($_.Exception.Message)" }
    finally { $archive.Dispose() }
    $res
}
# The first reparse point (a link) under a folder, or ''.
function Find-ModsLink($folder) {
    foreach ($i in @(Get-ChildItem -LiteralPath $folder -Recurse -Force -ErrorAction SilentlyContinue)) {
        if ($i.Attributes -band [IO.FileAttributes]::ReparsePoint) { return $i.FullName }
    }
    ''
}
# The key of a text that goes with a state, kind or problem code (a hyphen is an underscore there).
function Get-ModsKey($prefix, $code) { "$($prefix)_" + ("$code" -replace '-', '_') }
function Get-ModsId($id) { "$id" -cmatch '^[a-z0-9]+(-[a-z0-9]+)*$' -and "$id".Length -le 64 }
# The mods in a folder: a folder with mod.toml (the folder itself, or one or two levels below it)
# is an SDK mod; where there is none, the .dll/.asi files at its top are legacy files.
function Find-ModsCandidates($root) {
    $found = @()
    if (Test-Path -LiteralPath (Join-Path $root 'mod.toml') -PathType Leaf) { return @(@{ kind = 'sdk'; path = $root }) }
    foreach ($d in @(Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue | Where-Object { -not $_.Name.StartsWith('.') })) {
        if (Test-Path -LiteralPath (Join-Path $d.FullName 'mod.toml') -PathType Leaf) { $found += @{ kind = 'sdk'; path = $d.FullName }; continue }
        foreach ($d2 in @(Get-ChildItem -LiteralPath $d.FullName -Directory -ErrorAction SilentlyContinue | Where-Object { -not $_.Name.StartsWith('.') })) {
            if (Test-Path -LiteralPath (Join-Path $d2.FullName 'mod.toml') -PathType Leaf) { $found += @{ kind = 'sdk'; path = $d2.FullName } }
        }
    }
    if (-not $found.Count) {
        foreach ($f in @(Get-ChildItem -LiteralPath $root -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.dll', '.asi' })) { $found += @{ kind = 'legacy'; path = $f.FullName } }
    }
    $found
}
function Get-ModsTreeSize($folder) {
    $files = @(Get-ChildItem -LiteralPath $folder -Recurse -File -Force -ErrorAction SilentlyContinue)
    @{ files = $files.Count; bytes = [long](($files | Measure-Object -Property Length -Sum).Sum) }
}
# What an install of `$source` (a .zip, a folder, or a .dll/.asi) would do, with nothing kept yet:
# it is put in mods\.install\<guid>\ and each mod in it is run through `palmline.exe mods check`.
# Returns @{ ok; why; detail; staging; items }, each item @{ kind = sdk | legacy; id; name; version;
# from; target; replaces; accepted; state; problems; files; bytes }. Remove-ModsPlan clears the staging.
function Get-ModsPlan($t, $source) {
    $plan = @{ ok = $false; why = ''; detail = ''; staging = ''; items = @(); source = "$source" }
    $source = "$source"
    $isDir = Test-Path -LiteralPath $source -PathType Container
    $isFile = Test-Path -LiteralPath $source -PathType Leaf
    $ext = if ($isFile) { [IO.Path]::GetExtension($source).ToLowerInvariant() } else { '' }
    if (-not $isDir -and -not ($isFile -and $ext -in '.zip', '.dll', '.asi')) { $plan.why = 'kind'; $plan.detail = (Split-Path $source -Leaf); return $plan }
    $stage = Join-Path (Join-Path $t.mods '.install') ([guid]::NewGuid().ToString('n'))
    try { [void][IO.Directory]::CreateDirectory($stage) } catch { $plan.why = 'nodir'; $plan.detail = "$($_.Exception.Message)"; return $plan }
    $plan.staging = $stage
    $root = $source
    if ($isDir) {
        $link = Find-ModsLink $source
        if ($link) { $plan.why = 'link'; $plan.detail = $link; return $plan }
    } elseif ($ext -eq '.zip') {
        $root = Join-Path $stage 'zip'
        $x = Expand-ModsZip $source $root
        if (-not $x.ok) { $plan.why = $x.why; $plan.detail = $x.detail; return $plan }
        $link = Find-ModsLink $root
        if ($link) { $plan.why = 'link'; $plan.detail = $link; return $plan }
    } else {
        $root = Join-Path $stage 'file'; [void][IO.Directory]::CreateDirectory($root)
        Copy-Item -LiteralPath $source -Destination $root
    }
    $cands = @(Find-ModsCandidates $root)
    if (-not $cands.Count) { $plan.why = 'none'; return $plan }
    $off = Join-Path $t.mods '.disabled'
    $n = 0
    foreach ($c in $cands) {
        $n++
        if ($c.kind -eq 'legacy') {
            $name = Split-Path $c.path -Leaf
            $item = @{ kind = 'legacy'; id = $name; name = $name; version = ''; from = $c.path; target = (Join-Path $t.mods $name); replaces = @(); accepted = $true; state = ''; problems = @(); files = 1; bytes = (Get-Item -LiteralPath $c.path).Length }
            if ($name -notmatch '^[A-Za-z0-9][A-Za-z0-9._ -]*\.(dll|asi)$') { $item.accepted = $false; $item.state = 'name' }
            foreach ($where in $item.target, (Join-Path $off $name)) { if (Test-Path -LiteralPath $where) { $item.replaces += $where } }
            $plan.items += $item
            continue
        }
        # An SDK mod: checked where it is; with a folder name that is not its id, a copy under its id is checked.
        $check = Invoke-ModsExe $t.exe @('mods', 'check', $c.path, '--json')
        $j = Read-ModsJson $check.out
        if (-not $j) { $plan.why = 'check'; $plan.detail = $(if ("$($check.err)".Trim()) { "$($check.err)".Trim().Split("`n")[-1].Trim() } else { "exit $($check.code)" }); return $plan }
        $dir = $c.path
        if (@($j.problems | Where-Object { $_.code -eq 'id-not-folder' }).Count -and (Get-ModsId $j.id)) {
            $dir = Join-Path (Join-Path $stage "id$n") "$($j.id)"
            [void][IO.Directory]::CreateDirectory((Split-Path $dir))
            Copy-Item -LiteralPath $c.path -Destination $dir -Recurse
            $check = Invoke-ModsExe $t.exe @('mods', 'check', $dir, '--json')
            $j = Read-ModsJson $check.out
            if (-not $j) { $plan.why = 'check'; $plan.detail = "exit $($check.code)"; return $plan }
        }
        $id = "$($j.id)"
        $size = Get-ModsTreeSize $dir
        $item = @{ kind = 'sdk'; id = $id; name = $(if ($j.manifest) { "$($j.manifest.name)" } else { $id }); version = $(if ($j.manifest) { "$($j.manifest.version)" } else { '' })
            from = $dir; target = (Join-Path $t.mods $id); replaces = @(); accepted = ($check.code -eq 0 -and "$($j.state)" -ne 'refused' -and (Get-ModsId $id)); state = "$($j.state)"
            problems = @($j.problems); files = $size.files; bytes = $size.bytes }
        if (-not (Get-ModsId $id)) { $item.accepted = $false }
        foreach ($where in $item.target, (Join-Path $off $id)) { if ((Get-ModsId $id) -and (Test-Path -LiteralPath $where)) { $item.replaces += $where } }
        $plan.items += $item
    }
    $plan.ok = $true
    $plan
}
function Remove-ModsPlan($t, $plan) {
    if ($plan -and $plan.staging -and (Test-Path -LiteralPath $plan.staging) -and (Test-ModsInside $plan.staging $t.mods)) {
        Remove-Item -LiteralPath $plan.staging -Recurse -Force -ErrorAction SilentlyContinue
        $parent = Split-Path $plan.staging
        if ((Test-Path -LiteralPath $parent) -and -not @(Get-ChildItem -LiteralPath $parent -Force).Count) { Remove-Item -LiteralPath $parent -Force -ErrorAction SilentlyContinue }
    }
}
# Puts the accepted items of a plan in place: what is there is moved into mods\.disabled\ under a
# new name (never deleted, never overwritten), a replaced mod keeps its settings.toml and store\.
# Returns @{ done = names; failed = @(@{ name; why }) }.
function Complete-ModsPlan($t, $plan, [string]$stamp = '') {
    $res = @{ done = @(); failed = @() }
    if (-not $stamp) { $stamp = (Get-Date).ToString('yyyyMMdd-HHmmss') }
    $off = Join-Path $t.mods '.disabled'
    foreach ($item in @($plan.items | Where-Object { $_.accepted })) {
        try {
            [void][IO.Directory]::CreateDirectory($t.mods)
            $old = $null
            foreach ($where in @($item.replaces)) {
                if (-not (Test-Path -LiteralPath $where)) { continue }
                [void][IO.Directory]::CreateDirectory($off)
                $aside = Join-Path $off ((Split-Path $where -Leaf) + ".replaced-$stamp"); $k = 2
                while (Test-Path -LiteralPath $aside) { $aside = Join-Path $off ((Split-Path $where -Leaf) + ".replaced-$stamp-$k"); $k++ }
                if (Test-Path -LiteralPath $where -PathType Container) { [IO.Directory]::Move($where, $aside) } else { [IO.File]::Move($where, $aside) }
                if ($where -eq $item.target) { $old = $aside }
            }
            if ($item.kind -eq 'legacy') { Copy-Item -LiteralPath $item.from -Destination $item.target }
            else {
                Copy-Item -LiteralPath $item.from -Destination $item.target -Recurse
                if ($old -and (Test-Path -LiteralPath $old -PathType Container)) {
                    foreach ($keep in 'settings.toml', 'store') {
                        $a = Join-Path $old $keep; $b = Join-Path $item.target $keep
                        if ((Test-Path -LiteralPath $a) -and -not (Test-Path -LiteralPath $b)) { Copy-Item -LiteralPath $a -Destination $b -Recurse }
                    }
                }
            }
            $res.done += $item.name
        } catch { $res.failed += @{ name = $item.name; why = "$($_.Exception.Message)".Trim() } }
    }
    $res
}

# ---- The update of a package ----
# Where `$new` is a package folder just unpacked and `$old` the one it replaces: the player's
# mods\ is carried over into the new one's mods\ (which holds the mods the package brings).
#   - the player's own mods, mods\.disabled\ and what lies in it come over;
#   - hotkeys.toml, order.toml, quarantine.toml and legacy-confirmed.toml are the player's: the old
#     ones replace what the package brings;
#   - of a mod in both, the new files stay but settings.toml and store\ of the old one come over;
#   - a bundled mod the player had turned off stays off (the new one is moved into .disabled\);
#   - a bundled mod the player removed is not brought back: the names a package brought are written
#     to mods\.bundled.txt, and one that was in the old list but is in neither mods\ nor
#     mods\.disabled\ of the old package is taken out of the new one.
# Returns the names that were carried over or kept out ('' list where nothing).
function Merge-ModsFolder($old, $new) {
    $o = Join-Path $old 'mods'; $n = Join-Path $new 'mods'
    $said = @()
    if (-not (Test-Path -LiteralPath $o -PathType Container)) { return @() }
    # (A package that brings no mods of its own: the old folder is simply copied over.)
    if (-not (Test-Path -LiteralPath $n)) { Copy-Item -LiteralPath $o -Destination $n -Recurse -Force; return @('mods') }
    if (-not (Test-Path -LiteralPath $n -PathType Container)) { return @() }
    $mine = @('hotkeys.toml', 'order.toml', 'quarantine.toml', 'legacy-confirmed.toml')
    $shipped = @(Get-ChildItem -LiteralPath $n -Force | Where-Object { $_.Name -ne '.bundled.txt' } | ForEach-Object { $_.Name })
    $wasShipped = @()
    $list = Join-Path $o '.bundled.txt'
    if (Test-Path -LiteralPath $list -PathType Leaf) { $wasShipped = @((Read-ModsFile $list) -split "`r?`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
    $oldNames = @(Get-ChildItem -LiteralPath $o -Force | ForEach-Object { $_.Name })
    $oldOff = @(); $offDir = Join-Path $o '.disabled'
    if (Test-Path -LiteralPath $offDir -PathType Container) { $oldOff = @(Get-ChildItem -LiteralPath $offDir -Force | ForEach-Object { $_.Name }) }
    # (What the player removed of what the last package brought: not brought back.)
    foreach ($name in $shipped) {
        if ($name -eq '.disabled') { continue }
        if (($wasShipped -contains $name) -and ($oldNames -notcontains $name) -and ($oldOff -notcontains $name)) {
            $gone = Join-Path $n $name
            if (Test-ModsInside $gone $n) { Remove-Item -LiteralPath $gone -Recurse -Force; $said += "mods\$name (removed by you, not brought back)" }
        }
    }
    foreach ($item in @(Get-ChildItem -LiteralPath $o -Force)) {
        $name = $item.Name
        if ($name -eq '.bundled.txt') { continue }
        $to = Join-Path $n $name
        if ($name -eq '.disabled' -and $item.PSIsContainer) {
            [void][IO.Directory]::CreateDirectory($to)
            foreach ($d in @(Get-ChildItem -LiteralPath $item.FullName -Force)) {
                $dto = Join-Path $to $d.Name
                if (-not (Test-Path -LiteralPath $dto)) { Copy-Item -LiteralPath $d.FullName -Destination $dto -Recurse -Force; $said += "mods\.disabled\$($d.Name)" }
                # (Turned off before and shipped again turned on: it stays off, the new one is the one kept.)
            }
            continue
        }
        if ($mine -contains $name -and -not $item.PSIsContainer) { Copy-Item -LiteralPath $item.FullName -Destination $to -Force; $said += "mods\$name"; continue }
        if (-not (Test-Path -LiteralPath $to)) { Copy-Item -LiteralPath $item.FullName -Destination $to -Recurse -Force; $said += "mods\$name"; continue }
        if ($item.PSIsContainer -and (Test-Path -LiteralPath $to -PathType Container)) {
            foreach ($keep in 'settings.toml', 'store') {
                $a = Join-Path $item.FullName $keep
                if (Test-Path -LiteralPath $a) { Copy-Item -LiteralPath $a -Destination (Join-Path $to $keep) -Recurse -Force; $said += "mods\$name\$keep" }
            }
        }
    }
    # (A bundled mod that was off before is moved into .disabled\ beside the player's.)
    foreach ($name in $oldOff) {
        $on = Join-Path $n $name
        if ($shipped -contains $name -and (Test-Path -LiteralPath $on)) {
            $dest = Join-Path (Join-Path $n '.disabled') $name
            [void][IO.Directory]::CreateDirectory((Split-Path $dest))
            if (Test-Path -LiteralPath $dest) {
                # (The version it brings replaces the one that was off; that one's own settings stay.)
                foreach ($keep in 'settings.toml', 'store') {
                    $a = Join-Path $dest $keep
                    if ((Test-Path -LiteralPath $a) -and -not (Test-Path -LiteralPath (Join-Path $on $keep))) { Copy-Item -LiteralPath $a -Destination (Join-Path $on $keep) -Recurse -Force }
                }
                Remove-Item -LiteralPath $dest -Recurse -Force
            }
            Move-Item -LiteralPath $on -Destination $dest
        }
    }
    try { Write-ModsFile (Join-Path $n '.bundled.txt') ((@($shipped | Where-Object { $_ -ne '.disabled' }) -join "`n") + "`n") } catch { }
    ,@($said)
}

# ---- The hotkeys' file ----
$script:modsKeyNames = @('Backspace', 'Tab', 'Clear', 'Enter', 'Pause', 'CapsLock', 'Esc', 'Space', 'PageUp', 'PageDown', 'End', 'Home', 'Left', 'Up', 'Right', 'Down', 'PrintScreen', 'Insert', 'Delete',
    'Num*', 'Num+', 'Num-', 'Num.', 'Num/', 'NumLock', 'ScrollLock', ';', '=', ',', '-', '.', '/', '`', '[', '\', ']', "'")
# A key as the file writes it (Ctrl+Shift+Alt+<key>), or $null where it is no key name.
function ConvertTo-ModsKey($text) {
    $s = "$text".Trim()
    if (-not $s -or $s -ieq 'none') { return 'none' }
    $mods = @{ ctrl = $false; shift = $false; alt = $false }
    $key = $s
    # (The key is what follows the last "+", except where that is the key "Num+" or "+" itself.)
    while ($true) {
        $i = $key.IndexOf('+')
        if ($i -le 0) { break }
        $word = $key.Substring(0, $i).Trim().ToLowerInvariant()
        if ($word -in 'alt', 'ctrl', 'control', 'shift') { $mods[$(if ($word -eq 'control') { 'ctrl' } else { $word })] = $true; $key = $key.Substring($i + 1).Trim() }
        else { break }
    }
    $name = $null
    if ($key -match '^[A-Za-z0-9]$') { $name = $key.ToUpperInvariant() }
    elseif ($key -match '^(?i)num([0-9])$') { $name = 'Num' + $matches[1] }
    elseif ($key -match '^(?i)f([0-9]{1,2})$' -and [int]$matches[1] -ge 1 -and [int]$matches[1] -le 24) { $name = 'F' + [int]$matches[1] }
    elseif ($key -match '^(?i)key([0-9a-f]{2})$') { $name = 'Key' + $matches[1].ToUpperInvariant() }
    else { foreach ($k in $script:modsKeyNames) { if ($k -ieq $key) { $name = $k } } }
    if (-not $name) { return $null }
    $parts = New-Object Collections.Generic.List[string]
    if ($mods.ctrl) { $parts.Add('Ctrl') }
    if ($mods.shift) { $parts.Add('Shift') }
    if ($mods.alt) { $parts.Add('Alt') }
    $parts.Add($name)
    $parts -join '+'
}
function Get-ModsDefaultKey($slot) { "Alt+Num$slot" }
# The file's slots and keys: slots[n] = '<mod id>:<action id>', keys[n] = the key where it is not the default.
function Read-ModsHotkeys($mods) {
    $h = @{ slots = @{}; keys = @{}; exists = $false }
    $file = Join-Path $mods 'hotkeys.toml'
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { return $h }
    $h.exists = $true
    $section = ''
    foreach ($line in ((Read-ModsFile $file) -split "`r?`n")) {
        if ($line -match '^\s*\[(\w+)\]\s*(#.*)?$') { $section = $matches[1]; continue }
        if ($line -match '^\s*([1-9])\s*=\s*"((?:[^"\\]|\\.)*)"\s*(#.*)?$') {
            $v = $matches[2].Replace('\"', '"').Replace('\\', '\')
            if ($section -eq 'slots') { $h.slots[[int]$matches[1]] = $v } elseif ($section -eq 'keys') { $h.keys[[int]$matches[1]] = $v }
        }
    }
    $h
}
function Test-ModsAction($s) { "$s" -cmatch '^[a-z0-9]+(-[a-z0-9]+)*:[a-z0-9_]{1,64}$' }
# The file as Palmline's menu writes it.
function Write-ModsHotkeys($mods, $h) {
    $text = "# The mod menu's nine hotkey slots (F2 -> Hotkeys), written by Palmline and`n# the launcher. [slots]: ""<mod id>:<action id>"" each slot runs. [keys]: a`n# slot's key where it is not Alt+Num<slot>, e.g. ""Ctrl+K"" or ""none"".`nformat = 1`n`n[slots]`n"
    foreach ($n in 1..9) { if ($h.slots.ContainsKey($n) -and $h.slots[$n]) { $text += "$n = ""$($h.slots[$n])""`n" } }
    $text += "`n[keys]`n"
    foreach ($n in 1..9) { if ($h.keys.ContainsKey($n) -and $h.keys[$n] -and $h.keys[$n] -ne (Get-ModsDefaultKey $n)) { $text += "$n = ""$($h.keys[$n])""`n" } }
    [void][IO.Directory]::CreateDirectory($mods)
    Write-ModsFile (Join-Path $mods 'hotkeys.toml') $text
}
# One slot's action ('' = none) or key set and the file written. Returns '' or the reason (keyBad, actionBad).
function Set-ModsHotkey($mods, [int]$slot, $action, $key) {
    if ($slot -lt 1 -or $slot -gt 9) { return 'slotBad' }
    $h = Read-ModsHotkeys $mods
    if ($null -ne $action) {
        if ("$action" -and -not (Test-ModsAction $action)) { return 'actionBad' }
        if ("$action") { $h.slots[$slot] = "$action" } else { [void]$h.slots.Remove($slot) }
    }
    if ($null -ne $key) {
        $k = ConvertTo-ModsKey $key
        if (-not $k) { return 'keyBad' }
        if ($k -eq (Get-ModsDefaultKey $slot)) { [void]$h.keys.Remove($slot) } else { $h.keys[$slot] = $k }
    }
    Write-ModsHotkeys $mods $h
    ''
}
# What each slot's key has in common with another slot's or with a key of Palmline's: slot -> keys of the texts.
$script:modsOwnKeys = [ordered]@{ 'F1' = 'keysTakenF1'; 'F2' = 'keysTakenF2'; 'F3' = 'keysTakenF3'; 'F5' = 'keysTakenF5'; 'F6' = 'keysTakenF6'; 'F7' = 'keysTakenF7'; 'F8' = 'keysTakenF8'; 'F9' = 'keysTakenF9'
    '[' = 'keysTakenBr'; ']' = 'keysTakenBr'; 'Alt+Enter' = 'keysTakenAltEnter' }
function Get-ModsKeyOf($h, [int]$slot) { if ($h.keys.ContainsKey($slot) -and $h.keys[$slot]) { ConvertTo-ModsKey $h.keys[$slot] } else { Get-ModsDefaultKey $slot } }

# ---- The window ----
$script:modsSub = 'list'
$script:modsLoading = $false
$script:modsKeyRows = @{}
$script:modsLast = $null
function Get-ModsTarget { Get-ModsTargetOf $script:victory }
function Set-ModsSay($text, $colour = '#dacfdf') {
    if (-not $ui.ModsSay) { return }
    $ui.ModsSay.Text = "$text"; $ui.ModsSay.Foreground = Get-Brush $colour
    $ui.ModsSay.Visibility = $(if ("$text") { 'Visible' } else { 'Collapsed' })
}
function Get-ModsStateColour($state) {
    switch ($state) {
        'ready' { '#7ee0a0' } 'left-to-host' { '#7ee0a0' } 'disabled' { '#a89cae' } 'duplicate' { '#a89cae' }
        'needs-confirmation' { '#ffd166' } 'held-back' { '#ffd166' } 'quarantined' { '#ffb27a' }
        default { '#ff7a8a' }
    }
}
# What a problem's code says in plain words (the runtime's English line where the code is new).
function Get-ModsProblemText($p) {
    $key = Get-ModsKey 'modProb' $p.code
    if ($script:texts.de.ContainsKey($key)) { T $key } else { "$($p.message)" }
}
# The lines under a mod's name: what becomes of it and why.
function Get-ModsWhy($m, $data, $mods) {
    $lines = @()
    $state = "$($m.state)"
    $key = Get-ModsKey 'modWhy' $state
    if ($state -eq 'ready' -and "$($m.kind)" -eq 'native' -and -not $data.sdk_mods_run) { $key = 'modWhy_readyNoRun' }
    if (-not $script:texts.de.ContainsKey($key)) { $key = 'modWhy_refused' }
    $arg = switch ($state) { 'left-to-host' { "$($m.host)" } 'conflict' { "$($m.conflicts_with)" } 'missing-requirement' { "$($m.missing)" } 'cycle' { @($m.cycle) -join ', ' } default { '' } }
    $lines += @{ text = (T $key @($arg)); colour = (Get-ModsStateColour $state) }
    $covered = @('legacy-not-confirmed', 'legacy-host-held', 'duplicate-id', 'load-cycle', 'conflict', 'missing-requirement', 'quarantined')
    foreach ($p in @($m.problems)) {
        if ($covered -contains "$($p.code)") { continue }
        $lines += @{ text = ('  · ' + (Get-ModsProblemText $p)); colour = $(if ("$($p.severity)" -eq 'error') { '#ffb0b8' } else { '#cbbdd0' }) }
    }
    if ($state -eq 'quarantined' -and $mods) {
        $why = Get-ModsQuarantineReason $mods "$($m.id)"
        if ($why) { $lines += @{ text = ('  · ' + (T 'modQuarantineReason' @($why))); colour = '#ffb27a' } }
    }
    $lines
}
function New-ModsTag($text, $colour, $tip = $null) { $b = New-Tag $text $colour $tip; $b.Margin = New-Edge 6 0 0 0; $b }
function New-ModsButton($text, $tip, $verb, $m) {
    $b = New-Object Windows.Controls.Button
    $b.Style = $window.FindResource('Quiet'); $b.Content = $text; $b.ToolTip = (New-Tip $tip); $b.Margin = New-Edge 6 0 0 0; $b.VerticalAlignment = 'Center'
    $b.Tag = @{ verb = $verb; mod = $m }
    $b.Add_Click({ param($from, $e) Invoke-ModsButton $from.Tag })
    $b
}
function New-ModsRow($m, $data, $mods, [bool]$running) {
    $row = New-Object Windows.Controls.Border
    $row.CornerRadius = 8; $row.Padding = New-Edge 12 8 12 9; $row.Margin = New-Edge 0 0 0 5; $row.Background = Get-Brush '#281a35'; $row.BorderBrush = Get-Brush '#3a2a44'; $row.BorderThickness = 1
    $g = New-Object Windows.Controls.Grid
    foreach ($w in 0, 1) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = if ($w) { [Windows.GridLength]::Auto } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($c) }
    $text = New-Object Windows.Controls.StackPanel
    $head = New-Object Windows.Controls.WrapPanel
    $name = if ($m.manifest -and "$($m.manifest.name)") { "$($m.manifest.name)" } else { "$($m.id)" }
    [void]$head.Children.Add((New-Text $name 13.5 1 $null -Bold))
    if ($m.manifest -and "$($m.manifest.version)") { $v = New-Text "$($m.manifest.version)" 12 0.65; $v.Margin = New-Edge 8 0 0 0; [void]$head.Children.Add($v) }
    $state = "$($m.state)"
    $stateText = $(if ($script:texts.de.ContainsKey((Get-ModsKey 'modState' $state))) { T (Get-ModsKey 'modState' $state) } else { $state })
    [void]$head.Children.Add((New-ModsTag $stateText (Get-ModsStateColour $state)))
    $kindText = $(if ($script:texts.de.ContainsKey((Get-ModsKey 'modKind' $m.kind))) { T (Get-ModsKey 'modKind' $m.kind) } else { "$($m.kind)" })
    [void]$head.Children.Add((New-ModsTag $kindText '#9a8aa2'))
    $roleText = $(if ($script:texts.de.ContainsKey("modRole_$($m.folder_role)")) { T "modRole_$($m.folder_role)" } else { "$($m.folder_role)" })
    if ($m.managed -and "$($m.folder_role)" -eq 'package') { } else { [void]$head.Children.Add((New-ModsTag $roleText '#7fb5ff' (New-Tip (T 'modsOutsideTip')))) }
    if (-not $m.source_known) {
        if ($script:visfPin -and "$($m.sha256)".ToLowerInvariant() -eq $script:visfPin.dll.sha) { [void]$head.Children.Add((New-ModsTag 'VISF (18+)' '#ff8fb1')) }
        else { [void]$head.Children.Add((New-ModsTag (T 'modNoSource') '#ffd166')) }
    }
    [void]$text.Children.Add($head)
    foreach ($l in @(Get-ModsWhy $m $data $(if ($m.managed) { $mods } else { $null }))) { $line = New-Text $l.text 11.5 0.95 $l.colour -Wrap; $line.Margin = New-Edge 0 2 0 0; [void]$text.Children.Add($line) }
    $meta = @((T 'modMeta' @("$($m.id)")))
    if ($m.manifest -and @($m.manifest.authors).Count) { $meta += (T 'modMetaAuthors' @((@($m.manifest.authors) -join ', '))) }
    if ($m.manifest -and "$($m.manifest.license)") { $meta += (T 'modMetaLicense' @("$($m.manifest.license)")) }
    if ("$($m.sha256)".Length -ge 12) { $meta += (T 'modMetaSha' @("$($m.sha256)".Substring(0, 12))) }
    $info = New-Text ($meta -join '   ·   ') 11 0.55 $null -Wrap; $info.Margin = New-Edge 0 3 0 0; $info.ToolTip = New-Tip "$($m.path)"
    [void]$text.Children.Add($info)
    Add-Cell $g 0 $text
    # The buttons: only for a mod of the package's own folder.
    if ($m.managed -and "$($m.folder_role)" -in 'package', 'exe', 'user') {
        $bar = New-Object Windows.Controls.StackPanel; $bar.Orientation = 'Horizontal'; $bar.VerticalAlignment = 'Center'
        if ($state -eq 'needs-confirmation') { [void]$bar.Children.Add((New-ModsButton (T 'modBtnConfirm') (T 'modBtnConfirmTip') 'confirm' $m)) }
        if ($state -eq 'quarantined') { [void]$bar.Children.Add((New-ModsButton (T 'modBtnRelease') (T 'modBtnReleaseTip') 'release' $m)) }
        if ($state -eq 'disabled') { [void]$bar.Children.Add((New-ModsButton (T 'modBtnOn') (T 'modBtnOnTip') 'enable' $m)) }
        else { [void]$bar.Children.Add((New-ModsButton (T 'modBtnOff') (T 'modBtnOffTip') 'disable' $m)) }
        if ($running) { foreach ($b in $bar.Children) { $b.IsEnabled = $false; $b.ToolTip = New-Tip (T 'modsRunningTip') } }
        Add-Cell $g 1 $bar
    }
    $row.Child = $g
    $row
}
function Show-ModsNote($key, $values = @(), $colour = '#dacfdf') {
    $n = New-Text (T $key $values) 12.5 0.85 $colour -Wrap; $n.Margin = New-Edge 0 4 0 8
    [void]$ui.ModsList.Children.Add($n)
}
# The tab as it is now: the list or the hotkeys, or what keeps it from being either.
function Show-Mods {
    if ($script:tab -ne 'mods') { return }
    $ui.ModsList.Children.Clear(); $ui.ModsKeys.Children.Clear()
    $t = Get-ModsTarget
    $ok = $false
    $script:modsLast = $null
    $ui.ModsListHost.Visibility = $(if ($script:modsSub -eq 'list' -or -not $t) { 'Visible' } else { 'Collapsed' })
    $ui.ModsKeysHost.Visibility = $(if ($script:modsSub -eq 'keys' -and $t) { 'Visible' } else { 'Collapsed' })
    $ui.ModsListPick.IsChecked = ($script:modsSub -eq 'list'); $ui.ModsKeysPick.IsChecked = ($script:modsSub -eq 'keys')
    foreach ($n in 'ModsInstallZip', 'ModsInstallDir', 'ModsOpen', 'ModsSdk', 'ModsRefresh', 'ModsListPick', 'ModsKeysPick', 'ModsOnce') { $ui[$n].IsEnabled = $false }
    $ui.ModsOnce.IsChecked = [bool]$script:modsOnce
    $ui.ModsPkg.Text = ''
    Set-ModsSay ''
    if (-not $script:victory) { Show-ModsNote 'modsNoRuntime'; return }
    if (-not $t -or -not (Test-ModsSupport $t.exe)) { Show-ModsNote 'modsNotSupported' @((Split-Path "$($script:victory)" -Leaf)) '#ffd166'; return }
    $ui.ModsPkg.Text = T 'modsPkg' @($t.pkg, $t.mods)
    foreach ($n in 'ModsInstallZip', 'ModsInstallDir', 'ModsRefresh', 'ModsListPick', 'ModsKeysPick', 'ModsOnce') { $ui[$n].IsEnabled = $true }
    $ui.ModsOpen.IsEnabled = (Test-Path -LiteralPath $t.mods -PathType Container)
    $ui.ModsSdk.IsEnabled = (Test-Path -LiteralPath (Join-Path $t.pkg 'sdk') -PathType Container)
    $window.Cursor = [Windows.Input.Cursors]::Wait
    try { $got = Get-ModsData $t } finally { $window.Cursor = $null }
    if ($got.error) { Show-ModsNote 'modsLookFailed' @($got.error) '#ff7a8a'; return }
    $script:modsLast = $got
    if ($script:modsSub -eq 'keys') { Show-ModsKeys $t $got; return }
    $running = [bool](Test-Running)
    if ($got.data.no_mods) { Show-ModsNote 'modsNoModsEnv' @() '#ffd166' }
    if (-not $got.data.sdk_mods_run) { Show-ModsNote 'modsNoRun' @() '#cbbdd0' }
    if ($running) { Show-ModsNote 'modsRunning' @() '#ffd166' }
    if (-not @($got.mods).Count -and -not @($got.outside).Count) { Show-ModsNote 'modsNoMods' }
    # (VISF, a mod of a third party offered for download, where this Palmline starts such mods: launcher-visf.ps1.)
    if (Get-Command Add-VisfEntry -ErrorAction SilentlyContinue) { Add-VisfEntry $t $running }
    foreach ($m in @($got.mods)) { [void]$ui.ModsList.Children.Add((New-ModsRow $m $got.data $t.mods $running)) }
    if (@($got.outside).Count) {
        $h = New-Text (T 'modsOutside') 11.5 0.7 $null -Wrap; $h.Margin = New-Edge 0 10 0 6
        [void]$ui.ModsList.Children.Add($h)
        foreach ($m in @($got.outside)) { [void]$ui.ModsList.Children.Add((New-ModsRow $m $got.data $null $running)) }
    }
}
# The text of a result code and its colour.
function Format-ModsResult($code, $name, $why = '') {
    if ($code -eq 'failed') { return (T 'modsRes_failed' @($why)) }
    T "modsRes_$code" @($name)
}
function Get-ModsResultColour($ok) { if ($ok) { '#7ee0a0' } else { '#ffb27a' } }
# A button of a row. The question first where it is one of consequence.
function Invoke-ModsButton($tag) {
    $t = Get-ModsTarget; if (-not $t) { return }
    $m = $tag.mod
    if (Test-Running) { Set-ModsSay (T 'modsRunning') '#ffd166'; Show-Mods; return }
    $name = if ($m.manifest -and "$($m.manifest.name)") { "$($m.manifest.name)" } else { "$($m.id)" }
    $res = $null
    switch ($tag.verb) {
        'disable' { $res = Set-ModEnabled $t.mods "$($m.path)" $false; $name = Split-Path "$($m.path)" -Leaf }
        'enable' { $res = Set-ModEnabled $t.mods "$($m.path)" $true; $name = Split-Path "$($m.path)" -Leaf }
        'confirm' {
            $sha = "$($m.sha256)"
            if (-not (Show-Ask (T 'askModConfirmTitle' @($m.id)) (T 'askModConfirm' @($m.id, "`n", $sha.Substring(0, [math]::Min(12, $sha.Length)), (Join-Path $t.mods 'legacy-confirmed.toml'))) (T 'askModConfirmYes') (T 'askNo'))) { return }
            $res = Confirm-ModLegacy $t.mods "$($m.path)" $sha; $name = "$($m.id)"
        }
        'release' {
            $why = Get-ModsQuarantineReason $t.mods "$($m.id)"
            $said = if ($why) { T 'modQuarantineReason' @($why) } else { '' }
            if (-not (Show-Ask (T 'askModReleaseTitle' @($name)) (T 'askModRelease' @($name, "`n", $said, (Join-Path $t.mods 'quarantine.toml'))) (T 'askModReleaseYes') (T 'askNo'))) { return }
            $done = Remove-ModsQuarantine $t.mods "$($m.id)"
            $res = @{ ok = $done; code = $(if ($done) { 'released' } else { 'notheld' }); why = '' }
        }
    }
    if (-not $res) { return }
    Show-Mods
    Set-ModsSay (Format-ModsResult $res.code $name $res.why) (Get-ModsResultColour $res.ok)
}
# What an install of `$source` is to do, as the question's words.
function Format-ModsPlan($t, $plan) {
    $lines = @()
    foreach ($item in @($plan.items)) {
        if ($item.kind -eq 'legacy') {
            if ($item.accepted) {
                $lines += (T 'modPlanLegacy' @($item.name, $item.target))
                foreach ($r in @($item.replaces)) { $lines += (T 'modPlanReplaceFile' @($r, (Join-Path (Join-Path $t.mods '.disabled') (Split-Path $r -Leaf)))) }
            } else { $lines += (T 'modPlanRefused' @($item.name)); $lines += ('  ' + (T 'modInstallWhy_name' @($item.name))) }
            continue
        }
        if ($item.accepted) {
            $lines += (T 'modPlanSdk' @($item.name, $item.version, (T (Get-ModsKey 'modState' $item.state))))
            $lines += (T 'modPlanTo' @($item.target, $item.files, ($item.bytes / 1MB)))
            foreach ($r in @($item.replaces)) { $lines += (T 'modPlanReplace' @($r, (Join-Path (Join-Path $t.mods '.disabled') ((Split-Path $r -Leaf) + '.replaced-…')))) }
            foreach ($p in @($item.problems | Where-Object { "$($_.severity)" -ne 'error' })) { $lines += ('  · ' + (Get-ModsProblemText $p)) }
        } else {
            $lines += (T 'modPlanRefused' @($item.name))
            foreach ($p in @($item.problems | Where-Object { "$($_.severity)" -eq 'error' })) { $lines += ('  · ' + (Get-ModsProblemText $p)) }
            if (-not (Get-ModsId $item.id)) { $lines += ('  · ' + (T 'modInstallWhy_id')) }
        }
    }
    $lines -join "`n"
}
# "Install zip", "Install folder", or the poke: the plan made, shown, and kept on a yes (`$Yes`: no question).
function Start-ModsInstall($source, [switch]$Yes) {
    $t = Get-ModsTarget; if (-not $t) { return '' }
    if (Test-Running) { Set-ModsSay (T 'modsRunning') '#ffd166'; return 'running' }
    $window.Cursor = [Windows.Input.Cursors]::Wait
    try { $plan = Get-ModsPlan $t $source } finally { $window.Cursor = $null }
    $result = ''
    try {
        if (-not $plan.ok) {
            $say = T "modInstallWhy_$($plan.why)" @($plan.detail)
            Set-ModsSay $say '#ff7a8a'; return "refused:$($plan.why)"
        }
        $any = @($plan.items | Where-Object { $_.accepted }).Count
        $body = Format-ModsPlan $t $plan
        if (-not $any) {
            if (-not $Yes) { $null = Show-Ask (T 'askInstallModNone') (T 'askInstallMod' @($source, "`n", $body, (T 'modPlanNothing'))) (T 'modsOk') (T 'askNo') }
            Set-ModsSay (T 'modsRes_installNone') '#ffb27a'; return 'nothing'
        }
        if (-not $Yes -and -not (Show-Ask (T 'askInstallModTitle') (T 'askInstallMod' @($source, "`n", $body, (T 'modPlanTail'))) (T 'askInstallModYes') (T 'askNo'))) { Set-ModsSay (T 'modsRes_installNone') '#dacfdf'; return 'declined' }
        $done = Complete-ModsPlan $t $plan
        $parts = @()
        if ($done.done.Count) { $parts += (T 'modsRes_installed' @(($done.done -join ', '))) }
        foreach ($f in $done.failed) { $parts += (T 'modsRes_failed' @("$($f.name): $($f.why)")) }
        Set-ModsSay ($parts -join '  ') $(if ($done.failed.Count) { '#ffb27a' } else { '#7ee0a0' })
        $result = $(if ($done.failed.Count) { 'failed' } else { 'installed' })
    } finally { Remove-ModsPlan $t $plan }
    Show-Mods
    $result
}
# ---- The hotkeys' page ----
function Update-ModsKeyNotes {
    $t = Get-ModsTarget; if (-not $t) { return }
    $h = Read-ModsHotkeys $t.mods
    $keys = @{}; foreach ($n in 1..9) { $keys[$n] = Get-ModsKeyOf $h $n }
    foreach ($n in 1..9) {
        $row = $script:modsKeyRows[$n]; if (-not $row) { continue }
        $notes = @()
        $k = $keys[$n]
        if ($k -ne 'none') {
            foreach ($o in 1..9) { if ($o -ne $n -and $keys[$o] -eq $k) { $notes += (T 'keysDup' @($k, $o)) } }
            if ($script:modsOwnKeys.Contains($k)) { $notes += (T 'keysTaken' @($k, (T $script:modsOwnKeys[$k]))) }
        }
        $row.note.Text = $notes -join '  '; $row.note.Visibility = $(if ($notes.Count) { 'Visible' } else { 'Collapsed' })
        if ($row.box.Text -ne $k -and -not $row.box.IsKeyboardFocused) { $row.box.Text = $k }
        $row.reset.IsEnabled = ($k -ne (Get-ModsDefaultKey $n))
    }
}
function Save-ModsSlotKey($slot, $action, $key) {
    $t = Get-ModsTarget; if (-not $t) { return }
    # (Nothing is written where nothing changed.)
    $now = Read-ModsHotkeys $t.mods
    $same = $true
    if ($null -ne $action) { $had = if ($now.slots.ContainsKey([int]$slot)) { "$($now.slots[[int]$slot])" } else { '' }; if ("$action" -ne $had) { $same = $false } }
    if ($null -ne $key) { $k = ConvertTo-ModsKey $key; if (-not $k -or $k -ne (Get-ModsKeyOf $now ([int]$slot))) { $same = $false } }
    if ($same) { Update-ModsKeyNotes; return }
    $why = Set-ModsHotkey $t.mods $slot $action $key
    if ($why -eq 'keyBad') { Set-ModsSay (T 'modsRes_keyBad' @("$key")) '#ffb27a' }
    elseif ($why) { Set-ModsSay (T 'modsRes_failed' @($why)) '#ffb27a' }
    else { Set-ModsSay (T 'modsRes_keySaved') '#7ee0a0' }
    Update-ModsKeyNotes
}
function Show-ModsKeys($t, $got) {
    $panel = $ui.ModsKeys; $panel.Children.Clear(); $script:modsKeyRows = @{}
    $script:modsLoading = $true
    try {
        $h = Read-ModsHotkeys $t.mods
        $actions = @()
        foreach ($m in @($got.mods | Where-Object { "$($_.state)" -eq 'ready' -and $_.manifest })) {
            $mname = if ("$($m.manifest.name)") { "$($m.manifest.name)" } else { "$($m.id)" }
            foreach ($a in @($m.manifest.actions)) { $actions += @{ value = "$($m.id):$($a.id)"; text = "$mname`: $($a.label)" } }
        }
        $say = New-Text (T 'keysSay') 12 0.8 $null -Wrap; $say.Margin = New-Edge 0 0 0 8; [void]$panel.Children.Add($say)
        if (-not $got.data.sdk_mods_run) { $n = New-Text (T 'modsNoRun') 11.5 0.7 '#cbbdd0' -Wrap; $n.Margin = New-Edge 0 0 0 8; [void]$panel.Children.Add($n) }
        if (-not $actions.Count) { $n = New-Text (T 'keysNoActions') 11.5 0.8 '#ffd166' -Wrap; $n.Margin = New-Edge 0 0 0 8; [void]$panel.Children.Add($n) }
        if ($got.first -and (Get-ModsFull $got.first) -ne (Get-ModsFull $t.mods)) { $n = New-Text (T 'keysHome' @($got.first)) 11.5 0.85 '#ffd166' -Wrap; $n.Margin = New-Edge 0 0 0 8; [void]$panel.Children.Add($n) }
        foreach ($n in 1..9) {
            $row = New-Object Windows.Controls.Border
            $row.CornerRadius = 8; $row.Padding = New-Edge 12 7 12 7; $row.Margin = New-Edge 0 0 0 5; $row.Background = Get-Brush '#281a35'; $row.BorderBrush = Get-Brush '#3a2a44'; $row.BorderThickness = 1
            $stack = New-Object Windows.Controls.StackPanel
            $g = New-Object Windows.Controls.Grid
            foreach ($w in 90, 170, 0, 96) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = if ($w) { New-Object Windows.GridLength $w } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($c) }
            Add-Cell $g 0 (New-Text (T 'keysSlot' @($n)) 12.5 1 $null -Bold)
            $box = New-Object Windows.Controls.TextBox
            $box.Text = Get-ModsKeyOf $h $n; $box.Tag = $n; $box.FontSize = 12.5; $box.Padding = New-Edge 8 4 8 4; $box.Margin = New-Edge 0 0 10 0; $box.VerticalAlignment = 'Center'
            $box.Background = Get-Brush '#1a1121'; $box.Foreground = Get-Brush '#f5eef7'; $box.BorderBrush = Get-Brush '#3d2c48'; $box.ToolTip = New-Tip (T 'keysKeyTip')
            $box.Add_KeyDown({ param($from, $e) if ($e.Key -eq 'Return') { Save-ModsSlotKey ([int]$from.Tag) $null $from.Text } })
            $box.Add_LostFocus({ param($from, $e) if (-not $script:modsLoading) { Save-ModsSlotKey ([int]$from.Tag) $null $from.Text } })
            Add-Cell $g 1 $box
            $combo = New-Object Windows.Controls.ComboBox
            $combo.Style = $window.FindResource('Drop'); $combo.Tag = $n; $combo.Margin = New-Edge 0 0 0 0; $combo.VerticalAlignment = 'Center'
            $none = New-Object Windows.Controls.ComboBoxItem; $none.Content = T 'keysNone'; $none.Tag = ''; [void]$combo.Items.Add($none)
            $have = if ($h.slots.ContainsKey($n)) { "$($h.slots[$n])" } else { '' }
            $pick = $none
            foreach ($a in $actions) {
                $it = New-Object Windows.Controls.ComboBoxItem; $it.Content = $a.text; $it.Tag = $a.value; [void]$combo.Items.Add($it)
                if ($a.value -eq $have) { $pick = $it }
            }
            if ($have -and $pick -eq $none) { $it = New-Object Windows.Controls.ComboBoxItem; $it.Content = (T 'keysUnavailable' @($have)); $it.Tag = $have; [void]$combo.Items.Add($it); $pick = $it }
            $combo.SelectedItem = $pick
            $combo.Add_SelectionChanged({ param($from, $e) if (-not $script:modsLoading -and $from.SelectedItem) { Save-ModsSlotKey ([int]$from.Tag) "$($from.SelectedItem.Tag)" $null } })
            Add-Cell $g 2 $combo
            $reset = New-Object Windows.Controls.Button
            $reset.Style = $window.FindResource('Quiet'); $reset.Content = T 'keysDefault'; $reset.ToolTip = New-Tip (T 'keysDefaultTip' @((Get-ModsDefaultKey $n))); $reset.Tag = $n; $reset.Margin = New-Edge 10 0 0 0; $reset.VerticalAlignment = 'Center'
            $reset.Add_Click({ param($from, $e) $s = [int]$from.Tag; Save-ModsSlotKey $s $null (Get-ModsDefaultKey $s); Show-Mods })
            Add-Cell $g 3 $reset
            [void]$stack.Children.Add($g)
            $note = New-Text '' 11.5 0.95 '#ffd166' -Wrap; $note.Margin = New-Edge 0 3 0 0; $note.Visibility = 'Collapsed'
            [void]$stack.Children.Add($note)
            $row.Child = $stack
            [void]$panel.Children.Add($row)
            $script:modsKeyRows[$n] = @{ box = $box; combo = $combo; note = $note; reset = $reset }
        }
        $f = New-Text (T 'keysFile' @((Join-Path $t.mods 'hotkeys.toml'))) 11 0.55 $null -Wrap; $f.Margin = New-Edge 0 4 0 0; [void]$panel.Children.Add($f)
    } finally { $script:modsLoading = $false }
    Update-ModsKeyNotes
}
function Set-ModsTexts {
    if (-not $ui.TabMods) { return }
    $ui.TabModsPick.Content = T 'tabMods'; $ui.HMods.Text = T 'hMods'
    $ui.ModsListPick.Content = T 'modsSubList'; $ui.ModsKeysPick.Content = T 'modsSubKeys'
    $ui.ModsOnce.Content = T 'modsOnce'; $ui.ModsOnce.Tag = T 'modsOnceTag'
    foreach ($p in @(@('ModsInstallZip', 'modsInstallZip'), @('ModsInstallDir', 'modsInstallDir'), @('ModsRefresh', 'modsRefresh'), @('ModsOpen', 'modsOpen'), @('ModsSdk', 'modsSdk'))) {
        $ui[$p[0]].Content = T $p[1]; if ($script:texts.de.ContainsKey("$($p[1])Tip")) { $ui[$p[0]].ToolTip = New-Tip (T "$($p[1])Tip") }
    }
    Show-Mods
}
$ui.ModsListPick.Add_Click({ $script:modsSub = 'list'; Show-Mods })
$ui.ModsKeysPick.Add_Click({ $script:modsSub = 'keys'; Show-Mods })
$ui.ModsRefresh.Add_Click({ Show-Mods })
# The next start without mods: on until a start, then off (launcher.ps1 passes PALMLINE_NO_MODS=1 meanwhile).
function Set-ModsOnce([bool]$on) {
    $script:modsOnce = $on
    if ($ui.ModsOnce) { $ui.ModsOnce.IsChecked = $on }
    if (Get-Command Update-Form -ErrorAction SilentlyContinue) { Update-Form }
}
$ui.ModsOnce.Add_Click({ param($from, $e) Set-ModsOnce ([bool]$from.IsChecked) })
$ui.ModsInstallZip.Add_Click({
    $d = New-Object System.Windows.Forms.OpenFileDialog
    $d.Filter = 'Zip (*.zip)|*.zip'; $d.Title = T 'modsInstallZip'
    if ($d.ShowDialog() -eq 'OK') { [void](Start-ModsInstall $d.FileName) }
})
$ui.ModsInstallDir.Add_Click({
    $d = New-Object System.Windows.Forms.FolderBrowserDialog
    $d.Description = T 'modsInstallDirTip'; $d.ShowNewFolderButton = $false
    if ($d.ShowDialog() -eq 'OK') { [void](Start-ModsInstall $d.SelectedPath) }
})
$ui.ModsOpen.Add_Click({ $t = Get-ModsTarget; if ($t -and (Test-Path -LiteralPath $t.mods -PathType Container)) { Start-Process -FilePath 'explorer.exe' -ArgumentList (Get-ModsArg $t.mods) } })
$ui.ModsSdk.Add_Click({ $t = Get-ModsTarget; if ($t -and (Test-Path -LiteralPath (Join-Path $t.pkg 'sdk') -PathType Container)) { Start-Process -FilePath 'explorer.exe' -ArgumentList (Get-ModsArg (Join-Path $t.pkg 'sdk')) } })

# -Poke 'tab=mods,mods=disable:<id>': the buttons without a question, and what they said is printed.
# disable:, enable:, confirm:, release: <id or file name>, install:<zip, folder or file>,
# sub:list, sub:keys, slot:<n>=<mod id>:<action id> (empty: none), key:<n>=<key>.
function Invoke-ModsPoke($value) {
    $verb, $arg = $value -split ':', 2
    $t = Get-ModsTarget
    if (-not $t) { throw '-Poke: mods: this runtime is no Palmline package' }
    $found = {
        param($id)
        $got = Get-ModsData $t
        if ($got.error) { throw "-Poke: mods: $($got.error)" }
        $hit = @($got.mods | Where-Object { "$($_.id)" -eq $id } | Where-Object { "$($_.state)" -ne 'duplicate' } | Select-Object -First 1)
        if (-not $hit.Count) { throw "-Poke: mods: no mod '$id'" }
        $hit[0]
    }
    switch ($verb) {
        'sub' { $script:modsSub = $arg; Show-Mods; return }
        'disable' { $m = & $found $arg; $r = Set-ModEnabled $t.mods "$($m.path)" $false; Show-Mods; Set-ModsSay (Format-ModsResult $r.code (Split-Path "$($m.path)" -Leaf) $r.why) (Get-ModsResultColour $r.ok); "$verb $arg -> $($r.code)" }
        'enable' { $m = & $found $arg; $r = Set-ModEnabled $t.mods "$($m.path)" $true; Show-Mods; Set-ModsSay (Format-ModsResult $r.code (Split-Path "$($m.path)" -Leaf) $r.why) (Get-ModsResultColour $r.ok); "$verb $arg -> $($r.code)" }
        'confirm' { $m = & $found $arg; $r = Confirm-ModLegacy $t.mods "$($m.path)" "$($m.sha256)"; Show-Mods; Set-ModsSay (Format-ModsResult $r.code $arg $r.why) (Get-ModsResultColour $r.ok); "$verb $arg -> $($r.code)" }
        'release' { $m = & $found $arg; $done = Remove-ModsQuarantine $t.mods "$($m.id)"; Show-Mods; $code = $(if ($done) { 'released' } else { 'notheld' }); Set-ModsSay (Format-ModsResult $code $arg) (Get-ModsResultColour $done); "$verb $arg -> $code" }
        'install' { $r = Start-ModsInstall $arg -Yes; "$verb $arg -> $r" }
        'slot' { $n, $a = $arg -split '=', 2; $why = Set-ModsHotkey $t.mods ([int]$n) "$a" $null; Show-Mods; "$verb $arg -> $(if ($why) { $why } else { 'saved' })" }
        'key' { $n, $k = $arg -split '=', 2; $why = Set-ModsHotkey $t.mods ([int]$n) $null "$k"; Show-Mods; "$verb $arg -> $(if ($why) { $why } else { 'saved' })" }
        default { throw "-Poke: mods: disable, enable, confirm, release, install, sub, slot or key" }
    }
}
