// The texts of what came with the Windows launcher 1.8.0: the sidebar and the header card, the
// search (launcher-find.ps1), finding the game, cleaning up the game's folder
// (launcher-cleanup.ps1), the shader and runtime caches (launcher-caches.ps1 and the PC check),
// and the next start without mods. In the Windows launcher's wording where it fits Linux; German
// and English. texts.rs asks here for a key it does not know (after mods_texts.rs).

pub fn pair(key: &str) -> Option<(&'static str, &'static str)> {
    Some(match key {
        // ---- The sidebar and the header card ----
        "heroSub" => ("Laufzeit-Starter  ·  {0}", "Runtime launcher  ·  {0}"),
        "heroSubBare" => ("Laufzeit-Starter", "Runtime launcher"),
        "bgPick" => ("Eigenes Hintergrundbild…", "Own background picture…"),
        "bgPickTip" => (
            "Ein eigenes Bild (etwa ein eigener Screenshot, PNG oder JPEG) als Hintergrund. Es wird in den Datenordner des Launchers kopiert und bleibt auf diesem Rechner.",
            "A picture of your own (a screenshot of yours, for instance, PNG or JPEG) as the background. It is copied to the launcher's data folder and stays on this computer.",
        ),
        "bgReset" => ("Hintergrund zurücksetzen", "Reset background"),
        "bgResetTip" => ("Das eigene Bild entfernen und wieder den gezeichneten Hintergrund zeigen.", "Remove your own picture and show the drawn background again."),
        "bgPickTitle" => ("Ein Bild für den Hintergrund wählen (PNG oder JPEG)", "Choose a picture for the background (PNG or JPEG)"),
        "bgNotTaken" => ("Das Bild {0} wurde nicht übernommen: {1}", "The picture {0} was not taken: {1}"),
        "bgUnreadable" => ("Das eigene Hintergrundbild {0} ließ sich nicht lesen: {1}", "Your own background picture {0} could not be read: {1}"),

        // ---- PLAY's first part, as the Windows launcher has it ----
        "hSave" => ("SPIELSTAND", "SAVE"),
        "hProgress" => ("FORTSCHRITT", "PROGRESS"),
        "hPlayTime" => ("SPIELZEIT", "PLAY TIME"),
        "hPlayFps" => ("DURCHSCHNITTLICHE FPS", "AVERAGE FPS"),
        "hPlayReady" => ("BEREIT ZUM SPIELEN", "READY TO PLAY"),
        "hPlayLines" => ("WAS GERADE PASSIERT", "WHAT IS HAPPENING"),
        "playPrepOpen" => ("Zur Vorbereitung ›", "To the preparation ›"),

        // ---- The search ----
        "findOpen" => ("Suchen …   Strg+K", "Search …   Ctrl+K"),
        "findOpenTip" => ("Eine Einstellung, einen Schalter oder einen Knopf finden und hingehen (Strg+K).", "Find a setting, a switch or a button and go there (Ctrl+K)."),
        "findHint" => ("Wonach suchst du? Etwa DLSS, Shader, Mods, Spielstand …", "What are you looking for? DLSS, shaders, mods, saves …"),
        "findNone" => (
            "Nichts gefunden. Was ein Reiter noch nicht gezeigt hat, findet die Suche erst, wenn er einmal offen war.",
            "Nothing found. What a tab has not shown yet is found once it has been open.",
        ),
        "findKeys" => ("↑ ↓ wählen  ·  Enter: hingehen  ·  Esc: schließen", "↑ ↓ choose  ·  Enter: go there  ·  Esc: close"),
        "findTabs" => ("Die Reiter", "The tabs"),

        // ---- Finding the game ----
        "findGameTip" => (
            "Nach dem Spiel suchen: in den eingehängten Laufwerken, den Steam-Bibliotheken und im persönlichen Ordner, nach Ordnern mit einer MicrosoftGame.config, deren ausführbare Datei daneben liegt (bis drei Ordnerebenen tief). Es wird nur gelesen.",
            "Look for the game: in the mounted drives, the Steam libraries and your home folder, for folders with a MicrosoftGame.config whose executable lies beside it (up to three folder levels deep). Only reads.",
        ),
        "findGameLooking" => ("Suche das Spiel in den Laufwerken, den Steam-Bibliotheken und im persönlichen Ordner …", "Looking for the game in the drives, the Steam libraries and your home folder …"),
        "findGameNone" => (
            "Kein Spiel gefunden (keine MicrosoftGame.config mit ihrer ausführbaren Datei, bis drei Ordnerebenen tief). Bitte mit „…“ selbst wählen.",
            "No game found (no MicrosoftGame.config with its executable, up to three folder levels deep). Please choose it yourself with \"…\".",
        ),
        "findGameTitle" => ("Gefunden ({0} von {1})", "Found ({0} of {1})"),
        "findGameYes" => ("Übernehmen", "Take it"),
        "findGameNext" => ("Nächstes", "Next"),
        "findGameSaid" => ("Spiel gewählt: {0}", "Game chosen: {0}"),
        "findGameAsk" => ("{0}{1}{2}", "{0}{1}{2}"),
        "findGameSkipped" => ("Übergangen, nicht der Ordner des Spiels: {0}", "Passed over, not the game's folder: {0}"),

        // ---- The game's folder looked at before anything is translated or started ----
        "gameBadTitle" => ("Das ist nicht der Ordner des Spiels", "This is not the game's folder"),
        "gameBadWant" => (
            "Erwartet wird der Ordner des Spiels: der mit game_scarlett_master.exe und den .rpf-Dateien des Spiels (darunter appdata0.rpf).",
            "Expected is the game's folder: the one with game_scarlett_master.exe and the game's .rpf files (appdata0.rpf among them).",
        ),
        "gameBadRuntime" => (
            "{0} ist das Programm einer Laufzeit oder eines Launchers (Palmline, ein Fork oder dieser Launcher), nicht das Spiel: {1}",
            "{0} is the program of a runtime or a launcher (Palmline, a fork or this launcher), not the game: {1}",
        ),
        "gameBadOwnLauncher" => ("{0} liegt im Ordner dieses Launchers, nicht im Ordner des Spiels: {1}", "{0} lies in this launcher's folder, not in the game's folder: {1}"),
        "gameBadOwnRuntime" => ("{0} liegt im Ordner einer Laufzeit (Palmline oder ein Fork), nicht im Ordner des Spiels: {1}", "{0} lies in the folder of a runtime (Palmline or a fork), not in the game's folder: {1}"),
        "gameNotGameTitle" => ("Diese Datei ist nicht das Spiel", "This file is not the game"),
        "gameNotGame" => ("Diese Datei ist nicht das Spiel. Bitte game_scarlett_master.exe im Spielordner wählen.", "This file is not the game. Please choose game_scarlett_master.exe in the game folder."),
        "gameNoConfig" => (
            "⚠ Neben {0} liegt keine MicrosoftGame.config: Meist ist die Datei dann nicht das Spiel, oder der Ordner des Spiels ist nicht vollständig. Bitte game_scarlett_master.exe im Spielordner wählen.",
            "⚠ There is no MicrosoftGame.config beside {0}: mostly the file is then not the game, or the game's folder is not complete. Please choose game_scarlett_master.exe in the game folder.",
        ),
        "configTitle" => ("Keine MicrosoftGame.config neben der Datei", "No MicrosoftGame.config beside the file"),
        "configAsk" => (
            "Neben der als Spiel gewählten Datei ({0}) liegt keine MicrosoftGame.config. Diese Datei liegt im Ordner des Spiels neben game_scarlett_master.exe. Fehlt sie, ist die gewählte Datei meist nicht das Spiel (etwa das Programm eines anderen Spiels), oder der Ordner des Spiels ist nicht vollständig kopiert; der Start bricht dann nach wenigen Sekunden ab.{1}Bitte game_scarlett_master.exe im Spielordner wählen. Trotzdem starten? Für diese Datei kommt die Frage danach nicht wieder.",
            "There is no MicrosoftGame.config beside the file chosen as the game ({0}). That file lies in the game's folder beside game_scarlett_master.exe. Where it is missing, the file chosen is mostly not the game (another game's program, for one), or the game's folder was not copied completely; the start then ends within a few seconds.{1}Please choose game_scarlett_master.exe in the game folder. Start anyway? For this file the question does not come again.",
        ),
        "configYes" => ("Trotzdem starten", "Start anyway"),
        "configNo" => ("Nicht starten", "Do not start"),
        "configNotStarted" => ("Nicht gestartet: Neben der als Spiel gewählten Datei liegt keine MicrosoftGame.config.", "Not started: there is no MicrosoftGame.config beside the file chosen as the game."),
        "configAnyway" => ("Gestartet, obwohl neben der als Spiel gewählten Datei keine MicrosoftGame.config liegt.", "Started although there is no MicrosoftGame.config beside the file chosen as the game."),
        "rtArcASaid" => (
            "Raytracing ist jetzt aus, einmal umgestellt für deine Intel-Arc-Karte der A-Reihe ({0}): Auf diesen Karten verliert die Laufzeit mit Raytracing in den meisten Läufen eine Befehlsliste der Karte, und das Spiel endet. Das Spiel nimmt das Ersatzlicht. Unter Einstellungen schaltet der Schalter „Raytracing“ es wieder ein; dann bleibt es an.",
            "Ray tracing is off now, switched once for your Intel Arc card of the A series ({0}): on these cards the runtime loses one of the card's command lists with ray tracing on in most runs, and the game ends. The game takes the substitute light. The \"Ray tracing\" switch under Settings turns it on again; then it stays on.",
        ),
        "hRtArcA" => ("Raytracing ausgeschaltet, einmal, für die Intel-Arc-Karte der A-Reihe ({0})", "Ray tracing turned off, once, for the Intel Arc card of the A series ({0})"),
        "causeOtherVersion" => (
            "Die als Spiel gewählte Datei ist das Spiel, aber eine andere Version als die, die Palmline unterstützt (Exit 82). Unterstützt wird nur Version 1.0.2.1: Alle Dateien des Spiels (game_scarlett_master.exe, die .rpf-Dateien und die übrigen) müssen zu genau dieser Version gehören. Bitte die Dateien von Version 1.0.2.1 zurückholen.",
            "The file chosen as the game is the game, but another version than the one Palmline supports (exit 82). Only version 1.0.2.1 is supported: all of the game's files (game_scarlett_master.exe, the .rpf files and the rest) must belong to exactly that version. Please put back the files of version 1.0.2.1.",
        ),
        "causeIntelRt" => (
            "Auf dieser Intel-Karte hat die Laufzeit mit Raytracing eine Befehlsliste der Karte verloren, gleich in den ersten Bildern mit Raytracing-Licht; auf Arc-A-Karten (etwa der A770) enden so die meisten Läufe mit Raytracing. Unter Einstellungen den Schalter „Raytracing“ ausschalten und neu starten; das Spiel nimmt dann das Ersatzlicht.",
            "On this Intel card the runtime lost one of the card's command lists with ray tracing on, right in the first frames with ray-traced light; on Arc A-series cards (the A770, for one) most runs with ray tracing end this way. Turn off the \"Ray tracing\" switch under Settings and start again; the game then takes the substitute light.",
        ),
        "causeNotGame" => (
            "Die als Spiel gewählte Datei ist nicht das Spiel, etwa dieser Launcher, palmline.exe oder das Programm eines anderen Spiels. Bitte im Tab SPIELEN unter Erweitert game_scarlett_master.exe im Spielordner wählen. Ist es schon diese Datei, gehört sie zu einer anderen Version des Spiels.",
            "The file chosen as the game is not the game: this launcher, palmline.exe or another game's program, for one. On the PLAY tab, under Advanced, please choose game_scarlett_master.exe in the game folder. If it is that file already, it belongs to another version of the game.",
        ),
        "causeNotGameRead" => (
            "Die Laufzeit durfte die als Spiel gewählte Datei nicht lesen (os error 5). Meist ist das nicht das Spiel, sondern die Datei eines anderen Programms, etwa eines anderen Spiels mit eigenem Schutz. Bitte im Tab SPIELEN unter Erweitert game_scarlett_master.exe im Spielordner wählen. Ist es schon diese Datei, die Rechte der Datei und ihres Ordners prüfen (lesbar für den eigenen Benutzer).",
            "The runtime was not allowed to read the file chosen as the game (os error 5). Mostly that is not the game but another program's file, such as another game with a protection of its own. On the PLAY tab, under Advanced, please choose game_scarlett_master.exe in the game folder. If it is that file already, check the permissions of the file and its folder (readable for your own user).",
        ),
        "causeNoDevice" => (
            "Die Grafikkarte oder ihr Treiber konnte der Laufzeit kein Direct3D-12-Gerät geben, und sie hat ohne Karte zum Zeichnen aufgehört (Exit 78). Unter Linux kommt dieses Gerät von vkd3d-proton über Vulkan: den Vulkan-Treiber (Mesa oder NVIDIA) aktualisieren und im Tab PC-CHECK nachsehen, welche Karte gewählt ist (auf Laptops die starke, nicht die eingebaute).",
            "The graphics card or its driver could not give the runtime a Direct3D 12 device, and it stopped with nothing to draw with (exit 78). On Linux that device comes from vkd3d-proton over Vulkan: update the Vulkan driver (Mesa or NVIDIA) and look on the PC CHECK tab which card is chosen (on a laptop the strong one, not the built-in one).",
        ),
        "gameBadPackage" => ("Im gewählten Ordner liegt eine Laufzeit ({1}), etwa das Paket von Palmline, aber nicht das Spiel: {0}", "The folder chosen holds a runtime ({1}), such as Palmline's own package, but not the game: {0}"),
        "gameBadNoExe" => ("Im gewählten Ordner liegt keine game_scarlett_master.exe: {0}. Darin gefunden: {1}", "There is no game_scarlett_master.exe in the folder chosen: {0}. Found in it: {1}"),
        "gameBadNoRpf" => ("Im gewählten Ordner liegt game_scarlett_master.exe, aber keine .rpf-Datei des Spiels (appdata0.rpf fehlt): {0}", "The folder chosen holds game_scarlett_master.exe, but none of the game's .rpf files (appdata0.rpf is missing): {0}"),
        "gameBadNothing" => ("nichts", "nothing"),
        "gameBadMore" => ("… und {0} weitere", "… and {0} more"),
        "gameBadPick" => ("Bitte den Ordner des Spiels wählen.", "Please choose the game's folder."),
        "gameBadNotTaken" => ("Diese Wahl übernimmt der Launcher nicht.", "The launcher does not take this choice."),
        "gameBadYes" => ("Anderen Ordner wählen …", "Choose another folder …"),
        "causeNoShaders" => (
            "Im gewählten Ordner des Spiels liegen die Shader des Spiels nicht (Exit 80): Das ist nicht der Ordner des Spiels (etwa der von Palmline), oder darin liegen die Dateien einer anderen Version. Im Tab SPIELEN unter Erweitert den Ordner mit game_scarlett_master.exe und seinen .rpf-Dateien wählen, dann erneut übersetzen.",
            "The game folder chosen does not contain the game's shaders (exit 80): it is not the game's folder (Palmline's own, for one), or it holds another version's files. On the PLAY tab, under Advanced, choose the folder with game_scarlett_master.exe and its .rpf files, then translate again.",
        ),
        "prepareNoShaders" => ("! Die Vorbereitung endete mit {0}: Im Ordner des Spiels hat die Übersetzung keinen der Shader des Spiels gefunden.", "! The preparation ended with {0}: the translation found none of the game's shaders in the game folder."),
        "findGameSlow" => ("Die Suche hat nach {0} Sekunden aufgehört; was bis dahin gefunden war, wird gezeigt.", "The search stopped after {0} seconds; what was found until then is shown."),

        // ---- Cleaning up the game's folder ----
        "cleanButton" => ("Spielordner aufräumen …", "Clean up game folder …"),
        "cleanTip" => (
            "Verschiebt, was im Spielordner liegt und nicht zum Spiel gehört (nach der Prüfsummenliste, die der Launcher mitbringt), in einen Ordner deiner Wahl – oder löscht es. Vorher wird gefragt.",
            "Moves what lies in the game's folder and is not the game's (by the checksum list that comes with the launcher) into a folder of your choice – or deletes it. You are asked first.",
        ),
        "cleanBusy" => ("Aufräumen geht erst, wenn keine Laufzeit mehr läuft und kein Schritt arbeitet.", "Cleaning up works once no runtime runs and no step is working."),
        "cleanLooking" => ("Sehe den Spielordner durch …", "Looking through the game's folder …"),
        "cleanNoList" => (
            "Für dieses Exemplar bringt der Launcher keine Prüfsummenliste mit, die genau genug passt ({0} von {1} Dateien der nächsten Liste sind da; nötig sind 95 %). Ohne sie lässt sich nicht sagen, was nicht dazugehört – es wird nichts angefasst.",
            "The launcher has no checksum list that fits this copy closely enough ({0} of the {1} files of the nearest list are there; 95 % are needed). Without one it cannot say what does not belong – nothing is touched.",
        ),
        "cleanNothing" => ("Im Spielordner liegt nichts, was nicht zu {0} gehört.", "Nothing lies in the game's folder that is not {0}'s."),
        "cleanTitle" => ("Spielordner aufräumen", "Clean up the game folder"),
        "cleanAsk" => ("{0} Dateien ({1}) im Spielordner stehen nicht in der Liste von {2}:{3}{4}", "{0} files ({1}) in the game's folder are not on the list of {2}:{3}{4}"),
        "cleanMoreFiles" => ("… und {0} weitere", "… and {0} more"),
        "cleanKept" => ("Bleibt liegen: {0}", "Left where they are: {0}"),
        "cleanTo" => ("Verschieben nach", "Move to"),
        "cleanToTip" => (
            "Darin legt der Launcher einen Ordner mit Datum und Uhrzeit an; die Unterordner bleiben, wie sie im Spielordner waren. So lässt sich alles wieder zurücklegen.",
            "The launcher makes a folder with the date and time in it; the subfolders stay as they were in the game's folder. That way everything can be put back.",
        ),
        "cleanPick" => ("Ordner, in den die Dateien aus dem Spielordner kommen", "Folder the files from the game's folder go to"),
        "cleanDelete" => ("Stattdessen endgültig löschen", "Delete them for good instead"),
        "cleanDeleteTag" => ("Nicht wiederherstellbar, kein Papierkorb.", "Cannot be undone, no trash."),
        "cleanMove" => ("Verschieben", "Move"),
        "cleanDel" => ("Löschen …", "Delete …"),
        "cleanBadTarget" => ("Der Zielordner darf nicht im Spielordner liegen und muss angegeben sein.", "The folder to move to must be given and must not lie inside the game's folder."),
        "cleanSureTitle" => ("Wirklich endgültig löschen?", "Delete them for good?"),
        "cleanSure" => (
            "{0} Dateien ({1}) werden aus {2} gelöscht, ohne Papierkorb. Das lässt sich nicht rückgängig machen.",
            "{0} files ({1}) are deleted from {2}, without the trash. This cannot be undone.",
        ),
        "cleanSureYes" => ("Endgültig löschen", "Delete for good"),
        "cleanWorking" => ("Räume auf … {0} von {1}", "Cleaning up … {0} of {1}"),
        "cleanMoved" => ("{0} Dateien nach {1} verschoben.", "{0} files moved to {1}."),
        "cleanDeleted" => ("{0} Dateien gelöscht.", "{0} files deleted."),
        "cleanFailed" => ("{0} Dateien ließen sich nicht {1}, die erste: {2}", "{0} files could not be {1}, the first: {2}"),
        "cleanFailMove" => ("verschieben", "moved"),
        "cleanFailDelete" => ("löschen", "deleted"),
        "cleanFolders" => ("Leer gewordene Ordner entfernt: {0}.", "Folders left empty removed: {0}."),

        // ---- The runtimes' own caches ----
        "pcRtCache" => ("Laufzeit-Cache", "Runtime cache"),
        "rtMeasuring" => ("Wird gemessen …", "Being measured …"),
        "rtSaid" => ("{0}: {1} GB", "{0}: {1} GB"),
        "rtOwn" => (" (gewählter Fork)", " (chosen fork)"),
        "rtPart_shaders" => ("Shader", "shaders"),
        "rtPart_pipelines" => ("Pipelines", "pipelines"),
        "rtPart_images" => ("Bilder", "pictures"),
        "rtPart_dstorage" => ("DirectStorage", "DirectStorage"),
        "rtPartSaid" => ("{0} {1} GB", "{0} {1} GB"),
        "rtFull" => (
            "Sehr voll – leeren empfohlen, wenn du Platz brauchst. Danach übersetzt die Laufzeit die Shader neu (Vorbereitung, einige Minuten).",
            "Very full – clearing it is recommended if you need the room. Afterwards the runtime translates the shaders again (preparation, a few minutes).",
        ),
        "rtLowDisk" => (
            "Auf dem Laufwerk sind nur noch {0} GB frei – leeren empfohlen. Danach übersetzt die Laufzeit die Shader neu (Vorbereitung, einige Minuten).",
            "Only {0} GB are free on its drive – clearing it is recommended. Afterwards the runtime translates the shaders again (preparation, a few minutes).",
        ),
        "rtClean" => ("Leeren …", "Clear …"),
        "rtCleaning" => ("Wird geleert …", "Being cleared …"),
        "rtAskTitle" => ("Laufzeit-Cache leeren?", "Clear the runtime cache?"),
        "rtAsk" => (
            "Aus {0} werden die Shader, Pipelines, Bilder und DirectStorage-Dateien gelöscht ({1} GB).{2}Spielstände und Einstellungen bleiben, sie liegen woanders. Danach ist die Vorbereitung neu nötig: Shader übersetzen und Pipelines vorwärmen dauern einige Minuten, bis dahin ruckelt das Spiel.",
            "The shaders, pipelines, pictures and DirectStorage files are deleted from {0} ({1} GB).{2}Saves and settings stay, they lie elsewhere. Preparing is needed again afterwards: translating the shaders and warming up the pipelines take a few minutes, and the game stutters until then.",
        ),
        "rtYes" => ("Leeren", "Clear"),
        "rtDone" => ("Laufzeit-Cache {0}: {1} GB gelöscht.", "Runtime cache {0}: {1} GB deleted."),
        "rtFailed" => ("{0} Dateien ließen sich nicht löschen, die erste: {1}", "{0} files could not be deleted, the first: {1}"),
        "rtWarnNv" => (
            "⚠ NVIDIA-Shader-Cache {0} GB: sehr voll, leeren empfohlen (PC-CHECK).",
            "⚠ NVIDIA shader cache {0} GB: very full, clearing it is recommended (PC CHECK).",
        ),
        "rtWarnRt" => ("⚠ Laufzeit-Cache {0}: {1} GB, leeren empfohlen (PC-CHECK).", "⚠ Runtime cache {0}: {1} GB, clearing it is recommended (PC CHECK)."),
        "rtBusy" => ("Geleert wird erst, wenn keine Laufzeit mehr läuft und kein Schritt arbeitet.", "Caches are cleared once no runtime runs and no step is working."),

        // ---- The drivers' shader caches ----
        "pcCache" => ("Shader-Cache", "Shader cache"),
        "cacheSaid" => ("{0}: {1} GB", "{0}: {1} GB"),
        "cache_nvidia" => ("NVIDIA", "NVIDIA"),
        "cache_mesa" => ("Mesa (AMD, Intel)", "Mesa (AMD, Intel)"),
        "cache_vkd3d" => ("vkd3d-proton", "vkd3d-proton"),
        "cache_dxvk" => ("DXVK", "DXVK"),
        "cacheOld" => (
            "Der Treiber legt für jedes Programm eigene Dateien an, jeder neue Paketordner kommt dazu. {0} GB davon sind seit 14 Tagen nicht geschrieben worden und gehören nicht zum gewählten Fork.",
            "The driver makes files of its own for every program, and every new package folder adds some. {0} GB of it have not been written for 14 days and are not the chosen fork's.",
        ),
        "cacheBig" => ("Groß, aber alles davon wurde in den letzten 14 Tagen benutzt oder gehört zum gewählten Fork.", "Large, but all of it was used in the last 14 days or is the chosen fork's."),
        "cacheMesa" => (
            "Mesa begrenzt ihn selbst (1 GB, wenn MESA_SHADER_CACHE_MAX_SIZE nichts anderes sagt).",
            "Mesa limits it itself (1 GB unless MESA_SHADER_CACHE_MAX_SIZE says otherwise).",
        ),
        "cacheVkd3d" => (
            "Die Pipelines, die vkd3d-proton für die Laufzeiten gebaut hat (ein Ordner je Fork im Datenordner des Launchers).",
            "The pipelines vkd3d-proton built for the runtimes (a folder for each fork in the launcher's data folder).",
        ),
        "cacheClean" => ("Unbenutzte entfernen …", "Remove unused …"),
        "cacheAskTitle" => ("Unbenutzte Shader-Cache-Dateien entfernen?", "Remove unused shader cache files?"),
        "cacheAsk" => (
            "{0} Dateien mit {1} GB in {2} werden gelöscht: seit 14 Tagen nicht geschrieben und nicht vom gewählten Fork.{3}Der Treiber legt sie bei Bedarf neu an; ein Spiel, dessen Dateien fehlen, braucht beim nächsten Start etwas länger, bis es ruckelfrei läuft.",
            "{0} files with {1} GB in {2} are deleted: not written for 14 days and not the chosen fork's.{3}The driver makes them again when needed; a game whose files are gone takes a little longer at its next start until it runs without stutter.",
        ),
        "cacheYes" => ("Löschen", "Delete"),
        "cacheDone" => ("Shader-Cache: {0} Dateien mit {1} GB gelöscht; {2} ließen sich nicht löschen.", "Shader cache: {0} files with {1} GB deleted; {2} could not be deleted."),
        "cacheFull" => (
            "Sehr voll – leeren empfohlen. Der Treiber legt die Dateien neu an, die ersten Minuten danach können etwas ruckeln.",
            "Very full – clearing it is recommended. The driver makes the files again; the first minutes after may stutter a little.",
        ),
        "cacheCleanAll" => ("Ganz leeren …", "Clear it all …"),
        "cacheCleanOne" => ("Leeren …", "Clear …"),
        "cacheAllTitle" => ("{0}-Shader-Cache ganz leeren?", "Clear the {0} shader cache completely?"),
        "cacheAll" => (
            "{0} Dateien mit {1} GB werden gelöscht, von allen Programmen:{2}{3}{4}Der Treiber legt sie bei Bedarf neu an; jedes Spiel braucht beim nächsten Start etwas länger, bis es ruckelfrei läuft.",
            "{0} files with {1} GB are deleted, of every program:{2}{3}{4}The driver makes them again when needed; every game takes a little longer at its next start until it runs without stutter.",
        ),
        "cacheNone" => ("Kein Shader-Cache eines Treibers gefunden.", "No driver shader cache found."),

        // ---- Mods ----
        "modsOnce" => ("Nächster Start ohne Mods", "Next start without mods"),
        "modsOnceTag" => (
            "Nur für einen Start: Die Laufzeit lädt dann keinen Mod (PALMLINE_NO_MODS=1), danach ist der Schalter wieder aus. So lässt sich sehen, ob ein Problem von einem Mod kommt.",
            "For one start only: the runtime then loads no mod (PALMLINE_NO_MODS=1), and the switch is off again afterwards. A way to see whether a problem comes from a mod.",
        ),

        // ---- A session's summary ("Last session") ----
        "lsHead" => ("LETZTE SITZUNG", "LAST SESSION"),
        "lsHeadOf" => ("SITZUNG", "SESSION"),
        "lsBuild" => ("Build {0}", "build {0}"),
        "lsBuildNone" => ("Build nicht bekannt", "build not known"),
        "lsEnded" => ("Beendet", "Ended"),
        "lsLength" => ("Dauer", "Length"),
        "lsPicture" => ("Bild und Modus", "Picture and mode"),
        "lsSave" => ("Spielstand", "Save"),
        "lsSaveOwn" => ("der eigene der Laufzeit", "the runtime's own"),
        "lsBreakdown" => ("AUFSCHLÜSSELUNG", "BREAKDOWN"),
        "lsReal" => ("Echte FPS (Median von allem, was gespielt wurde)", "Real FPS (median of all that was played)"),
        "lsRealMean" => ("Echte FPS (Mittelwert: diese Sitzung hat noch keinen Median festgehalten)", "Real FPS (the mean: this session kept no median yet)"),
        "lsSlow" => ("Langsame Momente (9 von 10 Fenstern liegen darüber)", "Slow moments (9 windows of 10 are above)"),
        "lsSlowFew" => ("zu wenige Fenster", "too few windows"),
        "lsStutter" => ("Bilder über 100 ms (Ruckler)", "Frames over 100 ms (stutters)"),
        "lsLeast" => ("mindestens {0}", "at least {0}"),
        "lsUnsaid" => ("nicht gemeldet", "not reported"),
        "lsNotKept" => ("nicht festgehalten", "not written down"),
        "lsBefore" => ("(vorher {0})", "(before {0})"),
        "lsFps" => ("{0} fps", "{0} fps"),
        "lsRealNote" => (
            "Echte FPS: die Bilder, die das Spiel zeichnet. Bildgenerierung zeigt mehr auf dem Bildschirm. Ein Fenster ist eine Messung der Laufzeit, etwa alle 5 Sekunden.",
            "Real FPS: the frames the game draws. Frame generation shows more on screen. A window is one reading of the runtime, about every 5 seconds.",
        ),
        "lsFgOn" => ("Bildgenerierung war an ({0}). Sie steckt in keiner dieser Zahlen.", "Frame generation was on ({0}). It is in none of these figures."),
        "lsErrors" => ("ERROR-Zeilen im Protokoll", "ERROR lines in the log"),
        "lsWarnings" => ("Warnungen (WARN)", "Warnings (WARN)"),
        "lsCompare" => ("VERGLICHEN MIT DER SITZUNG DAVOR ({0})", "COMPARED WITH THE SESSION BEFORE ({0})"),
        "lsCompareHead" => ("VERGLICHEN MIT DER SITZUNG DAVOR", "COMPARED WITH THE SESSION BEFORE"),
        "lsNoBefore" => ("Noch keine Sitzung davor mit {0}.", "No session before with {0} yet."),
        "lsBetter" => ("Besser als die davor: {0} FPS", "Better than the one before: {0} FPS"),
        "lsWorse" => ("Schlechter als die davor: {0} FPS", "Worse than the one before: {0} FPS"),
        "lsSame" => ("Gleich wie die davor: {0} FPS", "The same as the one before: {0} FPS"),
        "lsUnfair" => ("Die Sitzung davor lief mit anderem Bild oder Modus: {0}. Der Vergleich ist daher nicht fair.", "The session before ran with another picture or mode: {0}. So the comparison is not fair."),
        "lsOtherBuild" => ("Die Sitzung davor lief mit einem anderen Build: {0}.", "The session before ran another build: {0}."),
        "lsOtherSettings" => ("andere Einstellungen", "other settings"),
        "lsOthers" => ("ANDERE BUILDS", "OTHER BUILDS"),
        "lsOthersNone" => ("Noch keine Sitzung mit einem anderen Fork oder Build.", "No session with another fork or build yet."),
        "lsOthersNote" => (
            "Je Fork die letzte Sitzung mit gleichem Bild und Modus, sonst seine letzte überhaupt; vom selben Fork je anderem Build.",
            "Of each fork the last session with the same picture and mode, else its last at all; of the same fork, one of each other build.",
        ),
        "lsColBuild" => ("Fork und Build", "Fork and build"),
        "lsColEnded" => ("Beendet", "Ended"),
        "lsColFps" => ("Echte FPS", "Real FPS"),
        "lsColDiff" => ("Diese Sitzung", "This session"),
        "lsColLike" => ("Vergleich", "Comparison"),
        "lsLike" => ("gleiches Bild und gleicher Modus", "same picture and mode"),
        "lsUnlike" => ("nicht vergleichbar", "not like for like"),
        "lsMean" => ("{0} (Mittelwert)", "{0} (mean)"),
        "lsClose" => ("Schließen", "Close"),
        "lsPlayOpen" => ("Zusammenfassung …", "Summary …"),
        "lsPlayLine" => ("{0}  ·  {1}  ·  Echte FPS {2}", "{0}  ·  {1}  ·  Real FPS {2}"),
        "lsPlayVs" => ("davor {0}: {1} FPS", "before {0}: {1} FPS"),
        "lsHistoryTip" => ("Klicken: die Zusammenfassung dieser Sitzung.", "Click: this session's summary."),
        // ---- Projects without a release to run ----
        "repoGone" => (
            "{0} gibt es auf GitHub nicht (mehr): gelöscht, umbenannt oder privat. Hier lässt sich nichts davon holen.",
            "{0} is not on GitHub (any more): deleted, renamed or private. Nothing of it can be fetched from here.",
        ),
        "repoDmca" => (
            "{0} ist auf GitHub aus rechtlichen Gründen gesperrt (DMCA). Hier lässt sich nichts davon holen.",
            "{0} is blocked on GitHub for legal reasons (DMCA). Nothing of it can be fetched from here.",
        ),
        // ---- A fork that can no longer be downloaded (blocked or deleted) ----
        "goneTag" => ("nicht mehr verfügbar", "no longer available"),
        "stateGone_takedown" => ("✕ gesperrt", "✕ blocked"),
        "stateGone_missing" => ("✕ gelöscht", "✕ deleted"),
        "goneWhy_takedown" => ("gesperrt (DMCA, HTTP 451)", "blocked (DMCA, HTTP 451)"),
        "goneWhy_missing" => ("gelöscht, privat oder umbenannt (HTTP 404)", "deleted, private or renamed (HTTP 404)"),
        "goneRowKept" => ("deine Kopie hier bleibt nutzbar", "your copy here stays usable"),
        "goneText_takedown" => (
            "GitHub hat dieses Repository aus rechtlichen Gründen gesperrt (HTTP 451, etwa nach einer DMCA-Meldung). Herunterladen geht nicht mehr.",
            "GitHub has blocked this repository for legal reasons (HTTP 451, after a DMCA notice, for instance). It can no longer be downloaded.",
        ),
        "goneText_missing" => (
            "GitHub sagt: Dieses Repository gibt es nicht (mehr) – gelöscht, privat gestellt oder umbenannt. Herunterladen geht nicht.",
            "GitHub says this repository does not exist (any more): deleted, made private or renamed. It cannot be downloaded.",
        ),
        "goneFrom" => ("Das hat der Launcher am {0} erfahren.", "The launcher learned this on {0}."),
        "goneKeep" => (
            "Deine Kopie auf diesem PC bleibt voll nutzbar: Starten und Einstellungen gehen weiter. Nur Herunterladen geht nicht mehr.",
            "Your copy on this PC stays fully usable: starting it and its settings still work. Only downloading does not any more.",
        ),
        "goneGet" => ("⬇ Fertige Version holen – nicht mehr verfügbar", "⬇ Get the ready-made version – no longer available"),
        "goneLookAgain" => ("Noch einmal nachsehen", "Look again"),
        "goneNoFetch" => (
            "{0} ist nicht mehr verfügbar, {1}. Es wird nichts heruntergeladen. Eine Kopie auf diesem PC lässt sich weiter starten.",
            "{0} is no longer available, {1}. Nothing is downloaded. A copy on this PC can still be started.",
        ),
        "goneSaid" => (
            "{0} ist nicht mehr verfügbar, {1}. Die Liste zeigt das ab jetzt an; Herunterladen wird dafür nicht mehr angeboten.",
            "{0} is no longer available, {1}. The list shows this from now on; downloading is no longer offered for it.",
        ),
        "repoEmpty" => ("{0} ist leer: kein Release und kein Quellcode.", "{0} is empty: no release and no source."),
        "repoNothing" => (
            "{0} hat kein Release und keinen Quellcode, nur eine Beschreibung (oder Bilder). Hier lässt sich nichts davon starten.",
            "{0} has no release and no source, only a description (or pictures). Nothing of it can be started from here.",
        ),
        "repoSourceOnly" => (
            "{0} hat kein Release, nur Quellcode. Unter Linux baut der Launcher keinen Quellcode; „victory-launcher --print-build <Ordner>“ zeigt für einen geklonten Ordner, wie er gebaut würde.",
            "{0} has no release, only source. On Linux the launcher builds no source; \"victory-launcher --print-build <folder>\" shows for a cloned folder how it would be built.",
        ),
        "repoNoRelease" => ("{0} hat kein Release, das sich hier starten lässt.", "{0} has no release that can be started here."),
        "releaseMoved" => (
            "Die Seite von {0} sagt, Code und Releases liegen jetzt auf {1}: das Release wurde dort gefunden (nur https, mit denselben Prüfsummen-Regeln).",
            "The page of {0} says its code and releases now live at {1}: the release was found there (https only, with the same checksum rules).",
        ),
        "netRateLimit" => (
            "GitHub beantwortet ohne Anmeldung nur 60 Anfragen je Stunde und Adresse; sie sind für diese Stunde aufgebraucht. Später noch einmal versuchen.",
            "GitHub answers only 60 lookups an hour per address without signing in; they are used up for this hour. Try again later.",
        ),
        "labWhyNot" => ("Warum nicht?", "Why not?"),
        "labNoRepoAdd" => (
            "„{0}“ hat in der Liste kein öffentliches Repository (nur Discord, Torrent oder Ähnliches): von hier aus lässt es sich nicht holen.",
            "\"{0}\" has no public repository on the list (Discord, torrent or the like only): it cannot be fetched from here.",
        ),
        // (The game's version before a start; a crash the runtime wrote down; their causes.)
        "buildTitle" => ("Andere Version des Spiels", "Another version of the game"),
        "buildYes" => ("Trotzdem starten", "Start anyway"),
        "buildNo" => ("Nicht starten", "Do not start"),
        "buildAsk" => (
            "Die gewählte ausführbare Datei des Spiels ({0}) ist nicht die von Version {1}. Unterstützt wird nur Version {1} ({2}), und alle Dateien des Spiels (die .rpf-Dateien und die übrigen) müssen zu genau dieser Version gehören: Mit einer anderen Version bricht die Laufzeit den Start meist sofort ab, und Spieldateien, die nicht zur .exe passen, lassen das Spiel gleich nach dem Start abstürzen.{3}Die Spieldateien über den Store prüfen oder neu herunterladen, sodass alle zu Version {1} gehören. Trotzdem starten? Für diese Datei kommt die Frage danach nicht wieder.",
            "The game executable chosen ({0}) is not the one of version {1}. Only version {1} ({2}) is supported, and all of the game's files (the .rpf files and the rest) must belong to exactly that version: with another version the runtime mostly stops the start at once, and game files that do not match the .exe make the game crash right after the start.{3}Verify or download the game's files again through the store, so that all of them belong to version {1}. Start anyway? For this file the question does not come again.",
        ),
        "buildNotStarted" => ("Nicht gestartet: Die ausführbare Datei des Spiels ist nicht die von Version {0}.", "Not started: the game executable is not the one of version {0}."),
        "buildAnyway" => ("Gestartet, obwohl die ausführbare Datei des Spiels nicht die von Version {0} ist.", "Started although the game executable is not the one of version {0}."),
        "sessionCrashed" => ("Das Spiel ist abgestürzt: {0}", "The game crashed: {0}"),
        "hCrashed" => ("abgestürzt: {0}", "crashed: {0}"),
        "lsCrashed" => ("Abgestürzt", "Crashed"),
        "causeRpfDamaged" => (
            "Wahrscheinlich: Eine Datei des Spiels ist beschädigt: Die Laufzeit nennt eine .rpf-Datei, die kleiner ist als erwartet oder an ihrer erwarteten Größe Nullen enthält, wie nach einem abgebrochenen Kopieren oder Entpacken. Der Launcher prüft die Spieldateien dann gleich und nennt die beschädigten; was hilft: genau diese Dateien noch einmal vom Original kopieren oder entpacken, oder im Store „Überprüfen“ wählen.",
            "Likely: a file of the game is damaged: the runtime names an .rpf file that is smaller than expected or holds zeros at its expected size, as after an interrupted copy or extraction. The launcher then checks the game's files at once and names the damaged ones; what helps: copy or extract exactly those files again from the original, or choose \"Verify\" in the store.",
        ),
        "causeFilesDamaged" => (
            "Wahrscheinlich: Eine Datei des Spiels ist beschädigt: Die Laufzeit hat beim Laden gemeldet, dass die Dateien des Spiels beschädigt sein können, und nennt in ihrer Zeile die Datei. Der Launcher prüft die Spieldateien dann gleich und nennt die beschädigten; was hilft: genau diese Dateien noch einmal vom Original kopieren oder entpacken, oder im Store „Überprüfen“ wählen.",
            "Likely: a file of the game is damaged: while loading, the runtime said that the game's files may be damaged, and its line names the file. The launcher then checks the game's files at once and names the damaged ones; what helps: copy or extract exactly those files again from the original, or choose \"Verify\" in the store.",
        ),
        "causeMount" => (
            "Wahrscheinlich: Die Spieldateien passen nicht zur ausführbaren Datei des Spiels: Das Spiel konnte seine Pakete (die .rpf-Dateien) nicht einbinden. Meist stammen sie von einer anderen Version, fehlen, sind beschädigt oder umbenannt, oder die .exe liegt nicht im selben Ordner wie die .rpf-Dateien. Die Spieldateien über den Store prüfen oder neu herunterladen, sodass alle zur selben Version gehören wie die .exe.",
            "Likely: the game's files do not match its executable: the game could not mount its packages (the .rpf files). Mostly they are of another version, missing, damaged or renamed, or the .exe is not in the same folder as the .rpf files. Verify or download the game's files again through the store, so that all of them belong to the same version as the .exe.",
        ),
        "causeVersion" => (
            "Wahrscheinlich: Die ausführbare Datei des Spiels ist nicht die, die diese Laufzeit erwartet: eine andere Version, nachträglich verändert (etwa durch einen FPS-Patch) oder beschädigt. Die unveränderte Datei zurückkopieren, oder die Spieldateien über den Store prüfen.",
            "Likely: the game's executable is not the one this runtime expects: another version, changed afterwards (by an FPS patch, say) or damaged. Copy the unchanged file back, or verify the game's files through the store.",
        ),
        // The question before a start when a newer version of the fork in use is known.
        "updAskTitle" => ("Es gibt ein Update für {0} ({1} → {2})", "There is an update for {0} ({1} → {2})"),
        "updAskText" => (
            "Neu ist {2}, hier ist noch {1} installiert. Du kannst gleich spielen oder dir zuerst das Update holen.",
            "{2} is out, and {1} is still installed here. You can play right away or get the update first.",
        ),
        "updHow_release" => (
            "„Update holen“ lädt die neue Version wie der Bereich Forks (mit seiner Rückfrage). Danach einfach noch einmal „Spiel starten“ drücken.",
            "\"Get the update\" downloads the new version as the Forks area does (with its question). Then just press \"Start game\" again.",
        ),
        "updHow_package" => (
            "„Update holen“ lädt das neue Paket herunter und setzt es ein. Danach einfach noch einmal „Spiel starten“ drücken.",
            "\"Get the update\" downloads the new package and puts it in place. Then just press \"Start game\" again.",
        ),
        "updAskWhere" => (
            "„Nicht mehr fragen“ lässt sich unter Bild → Spielstart wieder einschalten.",
            "\"Don't ask again\" can be turned back on under Picture → Game start.",
        ),
        "updAskPlay" => ("Trotzdem spielen", "Play anyway"),
        "updAskGet" => ("Update holen", "Get the update"),
        "updAskNever" => ("Nicht mehr fragen", "Don't ask again"),
        "updSkipped" => (
            "Gestartet ohne das Update auf {1}: Für {0} {1} kommt die Frage nicht wieder, erst bei einer neueren Version.",
            "Started without the update to {1}: for {0} {1} the question does not come again, only for a newer version.",
        ),
        "updNever" => (
            "Der Launcher fragt vor dem Spielen nicht mehr nach Updates (wieder einschalten unter Bild → Spielstart).",
            "The launcher no longer asks about updates before playing (turn it back on under Picture → Game start).",
        ),
        "updQueued" => (
            "Das Update läuft; danach mit „Spiel starten“ spielen.",
            "The update is running; then play with \"Start game\".",
        ),
        "updNoFile" => (
            "Für dieses Update gibt es hier keine Datei zum Herunterladen; sieh im Forks-Bereich nach.",
            "There is no file to download for this update here; have a look in the Forks area.",
        ),
        "updSwitch" => ("Vor dem Spielen nach Updates fragen", "Ask about updates before playing"),
        "updSwitchTag" => (
            "Fragt beim Spielstart, wenn es vom gewählten Fork eine neuere Version gibt. Er geht nach der letzten Suche nach Updates; beim Start fragt er dafür nichts im Netz.",
            "Asks at the start when there is a newer version of the chosen fork. It goes by the last look for updates; nothing is asked of the network for it at the start.",
        ),
        _ => return None,
    })
}
