# The launcher's third tab: what this computer has, and what it is likely to manage. Read into
# launcher.ps1 (it uses that file's window, texts and choices; it is not run by itself).
#
# What it reads: Windows, the processor (its name, cores, whether it has AVX2, which the title's
# code uses), the memory, the graphics card and its own memory (from the registry: Windows'
# other figure stops at 4 GB), the room left on the drives the launcher writes to. It asks
# Windows whether a Direct3D 12 device of feature level 12_0 could be made on the card it takes
# first (asked with no place to put one, so none is made); the mesh shaders the runtime needs
# beyond that are not asked for. It reads whether each card's memory is reachable by the
# processor as a whole (Resizable BAR: the memory ranges Windows has given the card), and asks
# Direct3D whether it offers that memory to be written directly; of this it only says what it
# found and how the setting is turned on. It then runs one thread for about a second (copying and summing
# memory, what the runtime's own threads mostly do) to compare this processor with the one the
# figures below were measured on.
#
# What it says is an estimate from one set of measurements, and says so: Palmline 2026.12.12.4 on a
# GeForce RTX 5090 (32 GB) with a Ryzen 7 9800X3D, 2026-12-12 (house runs of 180 s). There the
# graphics card waited for the processor, so the frame rates are scaled by the processor's measure;
# the profile is chosen by the card's memory (Palmline took about 10 GB of it, with an upscaler up
# to 11.6 GB) and ray tracing by whether the card has hardware for it. Another fork runs
# differently; what a fork really ran at here is on the Forks tab and, once there are readings, is
# said here in place of the estimate.

foreach ($language in 'de', 'en') {
    $more = @{
        de = @{
            hPc = 'DIESER RECHNER'; hAdvice = 'EMPFEHLUNG'; pcAgain = 'Neu prüfen'; pcApply = 'Empfehlung übernehmen'; pcMeasuring = 'Der Prozessor wird etwa eine Sekunde lang gemessen …'
            pcWindows = 'Windows'; pcCpu = 'Prozessor'; pcRam = 'Arbeitsspeicher'; pcCard = 'Grafikkarte'; pcDisk = 'Freier Platz'; pcSpeed = 'Tempo eines Kerns'
            pcCores = '{0} Kerne, {1} Threads'; pcGb = '{0:n0} GB'; pcVram = '{0:n0} GB eigener Speicher'; pcDriver = 'Treiber {0}'
            pcSpeedSaid = '{0:n0} % des Vergleichsrechners (Ryzen 7 9800X3D)'; pcDiskSaid = '{0}  {1:n0} GB frei'
            winOldTitle = 'Windows 11 24H2 oder neuer nötig'
            winOldAsk = 'Gefunden: {0} (Build {1}). Die Laufzeit braucht Windows 11 24H2 (Build 26100) oder neuer: DirectStorage und die Grafikfunktionen von Direct3D 12, die sie nutzt, gibt es erst dort. Darum startet das Spiel auf diesem Windows nicht.{2}{2}So kommst du dahin: Einstellungen › Windows Update › Nach Updates suchen und Windows 11 24H2 oder neuer installieren. Bietet Windows Update es nicht an, hilft der Installationsassistent für Windows 11 von Microsoft (microsoft.com/software-download/windows11). Von Windows 10 aus geht das nur auf einem PC, der Windows 11 unterstützt.'
            winOldYes = 'Windows Update öffnen'; winOldNo = 'Schließen'
            winOldLine = 'Windows 11 24H2 (Build 26100) oder neuer nötig, gefunden: {0} (Build {1}). Das Spiel startet erst nach dem Update (Einstellungen › Windows Update).'
            okWindows = 'Windows 11 24H2 oder neuer, 64 Bit'; badWindows = 'Die Laufzeit braucht Windows 11 24H2 (Build 26100) oder neuer mit 64 Bit.'; noteWindows10 = 'Unter Windows 10 fehlen neuere Direct3D-12-Teile, die manche Forks nachladen müssen; Windows 11 ist der einfachere Weg.'
            okAvx2 = 'hat AVX2'; badAvx2 = 'Ohne AVX2 läuft der Code des Spiels nicht (er ist für den Prozessor der Konsole gebaut).'
            avx2Title = 'Dem Prozessor fehlt AVX2'; avx2Yes = 'Trotzdem starten'
            avx2Ask = 'Dieser Prozessor hat kein AVX2. Das Spiel ist für den Prozessor der Konsole gebaut und braucht es: Ohne AVX2 startet die Laufzeit meist gar nicht, oder das Spiel stürzt beim ersten solchen Befehl ab.{0}Trotzdem starten? Die Laufzeit wird dann angewiesen, ihre Prüfung des Prozessors zu überspringen. Für diesen Fork kommt die Frage danach nicht wieder.'
            avx2NotStarted = 'Nicht gestartet: Dem Prozessor fehlt AVX2 (Tab PC-CHECK).'; avx2Skipped = 'Ohne AVX2 gestartet, wie gewünscht: Die Laufzeit überspringt ihre Prüfung des Prozessors.'
            buildTitle = 'Andere Version des Spiels'; buildYes = 'Trotzdem starten'; buildNo = 'Nicht starten'
            buildAsk = 'Die gewählte ausführbare Datei des Spiels ({0}) ist nicht die von Version {1}. Unterstützt wird nur Version {1} ({2}), und alle Dateien des Spiels (die .rpf-Dateien und die übrigen) müssen zu genau dieser Version gehören: Mit einer anderen Version bricht die Laufzeit den Start meist sofort ab, und Spieldateien, die nicht zur .exe passen, lassen das Spiel gleich nach dem Start abstürzen.{3}„Spieldateien prüfen“ im Tab SPIELEN zeigt, welche Dateien abweichen. Trotzdem starten? Für diese Datei kommt die Frage danach nicht wieder.'
            buildNotStarted = 'Nicht gestartet: Die ausführbare Datei des Spiels ist nicht die von Version {0}.'; buildAnyway = 'Gestartet, obwohl die ausführbare Datei des Spiels nicht die von Version {0} ist.'
            noteThreads = 'Die Laufzeit verteilt ihre Arbeit auf etwa 8 bis 12 Threads; mit weniger wird es enger.'
            okRam = 'reicht'; tightRam = 'knapp: Palmline belegte rund 13 GB im Arbeitsspeicher und ließ sich bis 27 GB zusagen (Series X, 4K, Raytracing). Andere Programme schließen; die Auslagerungsdatei muss wachsen dürfen.'; badRam = 'zu wenig: Palmline allein belegte rund 13 GB im Arbeitsspeicher, dazu kommt Windows.'
            vram32 = 'reicht für Series X in 4K mit Raytracing (gemessen mit Palmline: rund 10 GB, mit einem Hochskalierer bis 11,6 GB).'; vram24 = 'reicht für Series S; Series X in 4K belegte rund 10 GB, mit Hochskalierer bis 11,6 GB. Auf Karten mit 8 bis 10 GB nimmt Palmline die Texturen von selbst eine Stufe gröber.'
            vramLow = 'unter 8 GB: Palmline nimmt die Texturen dann von selbst gröber (bis zwei Stufen), eng bleibt es trotzdem. Was nicht passt, lagert der Treiber in den Arbeitsspeicher aus, und das wird sehr langsam. Forks mit Sparmodus für kleinere Karten stehen im Tab FORKS.'
            noteAmd = 'Die Messwerte stammen von einer NVIDIA-Karte. Für AMD- und Intel-Karten gibt es eigene Forks (Tab FORKS, Spalte „gemacht für“).'
            okDisk = 'reicht für Shader-Cache und einen gebauten Fork (zusammen rund 15 GB).'; badDisk = 'knapp: Shader-Cache und ein gebauter Fork brauchen zusammen rund 15 GB.'
            adviceProfile = 'Profil: {0}'; adviceRt = 'Raytracing: {0}'; adviceOn = 'an'; adviceOff = 'aus'
            adviceFps = 'Zu erwarten, grob: {0} Bilder/s in Innenräumen, {1} draußen zu Fuß.'
            adviceFpsNote = 'Geschätzt aus den Messungen am Vergleichsrechner, umgerechnet mit dem Tempo deines Prozessors; die Grafikkarte war dort nicht die Bremse. Das Spiel selbst geht höchstens mit 30 Bildern/s.'
            adviceWhy4k = 'Deine Karte hat genug eigenen Speicher für das Bild der Konsole in voller Größe.'
            adviceWhyS = 'Deine Karte hat weniger als 12 GB eigenen Speicher: Series S rechnet ein kleineres Bild und lässt mehr Luft.'
            adviceWhyLow = 'Deine Karte hat weniger als 8 GB eigenen Speicher. Am ehesten geht Series S in kleinster Ausgabegröße ohne Raytracing – oder ein Fork mit Sparmodus (Tab FORKS).'
            adviceRtNoHw = 'Deine Karte hat keine Raytracing-Hardware: ohne Raytracing nimmt Palmline ein Ersatzlicht.'
            adviceRtArcA = 'Deine Karte ist eine Intel Arc der A-Reihe: Auf diesen Karten verliert die Laufzeit mit Raytracing in den meisten Läufen eine Befehlsliste der Karte, und das Spiel endet. Ohne Raytracing nimmt Palmline das Ersatzlicht. Unter Einstellungen lässt sich „Raytracing“ trotzdem einschalten.'
            rtArcASaid = 'Raytracing ist jetzt aus, einmal umgestellt für deine Intel-Arc-Karte der A-Reihe ({0}): Auf diesen Karten verliert die Laufzeit mit Raytracing in den meisten Läufen eine Befehlsliste der Karte, und das Spiel endet. Das Spiel nimmt das Ersatzlicht. Unter Einstellungen schaltet der Schalter „Raytracing“ es wieder ein; dann bleibt es an.'
            hRtArcA = 'Raytracing ausgeschaltet, einmal, für die Intel-Arc-Karte der A-Reihe ({0})'
            pCompact = 'Kompakt'
            adviceWhyAmd8 = 'Deine AMD-Karte hat {0} GB eigenen Speicher. Was nicht hineinpasst, lagert der Treiber in den Arbeitsspeicher aus; bei 8 GB geschieht das sofort, und das Spiel ruckelt stark oder die Karte geht verloren. Das kompakte Profil braucht am wenigsten Grafikspeicher: Series S, 1280×720, ohne Raytracing. „Empfehlung übernehmen“ setzt es, ohne Klick ändert sich nichts. Forks mit Sparmodus für kleine AMD-Karten stehen im Tab FORKS (Spalte „gemacht für“).'
            adviceRtCost = 'Raytracing beleuchtet Räume und Schatten erst richtig. Am Vergleichsrechner kostete es kaum Bildrate (37,5 statt 38,6 Bilder/s), weil dort der Prozessor bremst; auf schwächeren Karten kostet es mehr. Wird es zu langsam, zuerst das abschalten.'
            adviceMine = 'Bei dir schon gemessen ({0}):'; adviceMineRun = 'Ø {0:n1} fps · {1} · {2}'; adviceMineBest = 'Am schnellsten lief bisher: {0}'
            adviceDlss = 'Der gewählte Fork hat DLSS und Frame Generation (Tab SPIELEN, Karte BILD): das macht das Bild flüssiger, als die Schätzung oben sagt.'
            adviceOther = 'Der gewählte Fork ist nicht der, an dem gemessen wurde: die Zahlen sind für ihn nur ein Anhalt. Was er hier wirklich schafft, steht nach der ersten Sitzung im Tab FORKS.'
            pcBasis = 'Grundlage: Messungen mit Palmline 2026.12.12.4 auf GeForce RTX 5090 (32 GB) und Ryzen 7 9800X3D, 12.12.2026, je 180 s. Eine Schätzung, keine Zusage.'
            pcApplied = 'Empfehlung übernommen: {0}'
            fpsRange = '{0}–{1}'
            hOutside = 'ZWISCHENBILDER UND HOCHSKALIEREN VON AUSSEN'
            outsideSay = 'Geht mit jedem Fork, auch wenn er weder DLSS noch Frame Generation eingebaut hat: Der Treiber oder ein Programm rechnet Zwischenbilder aus dem fertigen Bild. Das wirkt flüssiger, das Spiel reagiert aber nicht schneller, und bei niedriger Grundbildrate sieht man Fehler. Mit dieser Laufzeit haben wir es nicht selbst gemessen.'
            outNvidia = 'NVIDIA Smooth Motion: Zwischenbilder des Treibers für GeForce RTX 40 und 50. Einschalten in der NVIDIA App unter Grafik → Programm {0} → Smooth Motion.'
            outAmd = 'AMD Fluid Motion Frames (AFMF): Zwischenbilder des Treibers für Radeon RX 6000 und neuer. Einschalten in AMD Software: Adrenalin unter Gaming → Grafik. Zum Hochskalieren gibt es dort Radeon Super Resolution.'
            outNoDriver = 'Für diese Karte hat der Treiber keine eigenen Zwischenbilder.'
            outLossless = 'Lossless Scaling (bei Steam, kostenpflichtig): Zwischenbilder und Hochskalieren für jedes Fenster, auf Karten aller Hersteller.'
            outLosslessNot = 'Auf diesem Rechner nicht gefunden.'
            pcStart = 'PC prüfen'; pcWorking = 'Der Rechner wird geprüft …'; pcFrom = 'Stand der Prüfung: {0}'
            pcNotYet = 'Der Rechner wurde noch nicht geprüft. „PC prüfen“ liest aus, was er hat (Windows, Prozessor, Arbeitsspeicher, Grafikkarte, freier Platz), und misst etwa eine Sekunde lang das Tempo eines Prozessorkerns. Es wird nichts verändert und nichts gesendet.'
            adviceNone = 'Nach der Prüfung steht hier, welches Profil dieser Rechner voraussichtlich schafft.'; pcFailed = 'Die Prüfung ist nicht gelungen: {0}'
            pcAt_type = 'Vorbereiten'; pcAt_windows = 'Windows'; pcAt_cpu = 'Prozessor'; pcAt_ram = 'Arbeitsspeicher'; pcAt_cards = 'Grafikkarten'; pcAt_disks = 'Laufwerke'; pcAt_speed = 'Tempo eines Prozessorkerns messen'
            cardPick = 'Karte für die Laufzeit'; cardAuto = 'Automatisch'; cardSay = 'Die Laufzeit nimmt die gewählte Karte (Schalter {0} dieses Forks). Automatisch: sie sucht sich die stärkste selbst.'
            cardNoSwitch = 'Dieser Fork hat keinen Schalter für die Wahl der Karte. Windows kann sie je Programm festlegen (Einstellungen › Anzeige › Grafik).'; cardOpen = 'Grafikeinstellungen von Windows öffnen'
            cardNoCheck = 'Welche Grafikkarten dieser Rechner hat, findet der PC-Check (Tab PC-CHECK). Bis dahin nimmt die Laufzeit die stärkste selbst.'
            cardOnlyOne = 'Dieser Rechner hat eine Grafikkarte: {0}. Es gibt nichts zu wählen.'; cardNoFork = 'Erst mit einem Fork: Ob er die Wahl der Karte kennt, sagt sein Programm.'; cardToPc = 'PC-Check ›'
            lossless = 'Lossless Scaling mit dem Spiel starten'; losslessTag = 'Der Launcher öffnet es vor dem Spiel. Skaliert wird mit seiner Tastenkombination (Standard: Strg+Alt+S), sobald das Spielfenster vorn ist, oder über ein Profil für {0} darin.'
            losslessStarted = 'Lossless Scaling geöffnet.'; outOpenNvidia = 'NVIDIA App öffnen'; outOpenAmd = 'AMD Software öffnen'
            pcD3d = 'Direct3D 12'; pcAt_d3d = 'Direct3D 12'; okD3d = 'Funktionsebene 12_0 verfügbar'; badD3d = 'Funktionsebene 12_0 nicht verfügbar ({0})'; d3dNoDll = 'd3d12.dll fehlt'
            noteD3d = 'Die Mesh-Shader, die die Laufzeit auch braucht, prüft das nicht.'
            hintD3d = 'Grafiktreiber und Windows aktualisieren. Die Laufzeit braucht eine Karte, die Direct3D 12 mit Mesh-Shadern kann.'
            d3dOpen = '✗ Direct3D 12 war beim PC-Check nicht verfügbar: Grafiktreiber und Windows aktualisieren, dann im Tab PC-CHECK neu prüfen.'
            pcCache = 'Shader-Cache'; cacheSaid = '{0}: {1:n1} GB'
            cacheOld = 'Der Treiber legt für jeden Programmpfad eigene Dateien an, jeder neue Paketordner kommt dazu. {0:n1} GB davon sind seit 14 Tagen nicht geschrieben worden und gehören nicht zum gewählten Fork.'
            cacheBig = 'Groß, aber alles davon wurde in den letzten 14 Tagen benutzt oder gehört zum gewählten Fork.'
            cacheWindows = 'Begrenzt Windows selbst; leeren über die Datenträgerbereinigung („DirectX-Shadercache“).'
            cacheClean = 'Unbenutzte entfernen …'
            cacheAskTitle = 'Unbenutzte Shader-Cache-Dateien entfernen?'
            cacheAsk = '{0:n0} Dateien mit {1:n1} GB in {2} werden gelöscht: seit 14 Tagen nicht geschrieben und nicht vom gewählten Fork.{3}Der Treiber legt sie bei Bedarf neu an; ein Spiel, dessen Dateien fehlen, braucht beim nächsten Start etwas länger, bis es ruckelfrei läuft.'
            cacheYes = 'Löschen'
            cacheDone = 'Shader-Cache: {0:n0} Dateien mit {1:n1} GB gelöscht; {2:n0} in Benutzung stehen gelassen.'
            cacheFull = 'Sehr voll – leeren empfohlen. Bei uns ging ein so voller NVIDIA-Cache mit Abstürzen nach zwei bis vier Minuten einher (0x887A0005, „device removed“); nach dem Leeren liefen dieselben Tests durch. Der Treiber legt die Dateien neu an, die ersten Minuten danach können etwas ruckeln.'
            cacheCleanAll = 'Ganz leeren …'
            cacheAllTitle = 'NVIDIA-Shader-Cache ganz leeren?'
            cacheAll = '{0:n0} Dateien mit {1:n1} GB in {2} werden gelöscht, von allen Programmen. Was gerade benutzt wird, bleibt stehen.{3}Der Treiber legt sie bei Bedarf neu an; jedes Spiel braucht beim nächsten Start etwas länger, bis es ruckelfrei läuft.'
            pcNvHeap = 'Shader-Heap (NVIDIA)'; nvHeapDefault = '512 MiB, der Standard des Treibers'; nvHeapSet = '{0:n0} MiB'
            nvHeapLow = 'Das ist der Standard des Treibers, und so soll es bleiben.'
            nvHeapOk = 'Größer als der Standard des Treibers (512 MiB). Mit 2048 MiB haben Karten der RTX-40-Reihe die Verbindung zur Grafikkarte verloren; „Zurücknehmen“ stellt den Standard wieder her. Gilt für {0}.'
            nvHeapPath = 'Der Treiber nimmt für diesen Pfad ein anderes Profil (oft eines der NVIDIA App), in dem der Wert fehlt: hier gilt der Standard des Treibers.'
            nvHeapUndo = 'Zurücknehmen …'
            nvHeapUndoTitle = 'Profil des Shader-Heaps entfernen?'
            nvHeapUndoAsk = 'Die Laufzeit ({0}) entfernt ihr eigenes Profil aus dem NVIDIA-Treiber; danach gilt wieder der Standard von 512 MiB.{1}Einen Wert, den sie in einem anderen Profil gesetzt hat (etwa einem der NVIDIA App), lässt das stehen. Windows fragt nach Administratorrechten.'
            nvHeapUndoYes = 'Entfernen'
            nvHeapDone = 'Shader-Heap: geändert. Gilt ab dem nächsten Spielstart.'; nvHeapFailed = '! Shader-Heap nicht geändert: {0}'
            pcTdr = 'GPU-Zeitlimit (TDR)'; tdrValue = '{0} s'; tdrValueDefault = '{0} s (Standard von Windows)'
            tdrSaid = 'TdrDelay {0}  ·  TdrDdiDelay {1}'
            tdrLow = 'Eine Sitzung endete, weil Windows die Karte nach diesem Zeitlimit zurückgesetzt hat. Mit {0} s hat ein langsames Bild (Laden, Shader bauen) mehr Zeit, statt die Sitzung zu beenden. Windows fragt dafür nach Administratorrechten; es gilt nach einem Neustart von Windows.'
            tdrOk = 'Genug Zeit für langsame Bilder. Geänderte Werte nimmt Windows erst nach einem Neustart.'
            tdrPlain = 'So lange darf ein Bild dauern, bevor Windows die Karte zurücksetzt. Erst nach einer Sitzung, die daran endete, bietet der Launcher an, es anzuheben.'
            tdrButton = 'Zeitlimit auf {0} s anheben …'; tdrUndo = 'Zurücknehmen …'
            tdrNote = 'Jetzt: {0}. Hebt nur an, senkt nie; gilt nach einem Neustart von Windows; „Zurücknehmen“ im Tab PC-CHECK stellt die alten Werte wieder her.'
            tdrRoomy = 'Das Zeitlimit ist schon großzügig ({0}). Wurde es eben geändert, gilt es erst nach einem Neustart von Windows.'
            tdrTitle = 'GPU-Zeitlimit anheben?'
            tdrAsk = 'Windows setzt eine Grafikkarte zurück, deren Bild länger dauert als TdrDelay, und die Laufzeit endet dann mit „device removed“. Jetzt: {0}.{2}TdrDelay und TdrDdiDelay werden auf {1} Sekunden angehoben, wo sie kleiner sind; kleiner gemacht wird nichts. Dafür startet Windows PowerShell als Administrator (Windows fragt) und schreibt die zwei Werte unter HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers.{2}Es gilt nach einem Neustart von Windows. „Zurücknehmen“ im Tab PC-CHECK stellt die Werte von jetzt wieder her. Hängt eine Karte wirklich, dauert es dann bis zu {1} s, bis Windows sie zurücksetzt.'
            tdrYes = 'Anheben'
            tdrUndoTitle = 'GPU-Zeitlimit zurücknehmen?'
            tdrUndoAsk = 'Die Werte von vor dem Anheben kommen zurück: TdrDelay {0}, TdrDdiDelay {1} (wo kein Wert stand, wird er entfernt und Windows nimmt seinen Standard).{2}Windows fragt nach Administratorrechten. Es gilt nach einem Neustart von Windows.'
            tdrUndoYes = 'Zurücknehmen'
            tdrDone = 'GPU-Zeitlimit: {0}. Gilt nach einem Neustart von Windows.'; tdrAlready = 'GPU-Zeitlimit: schon {0}. Nichts geändert.'; tdrFailed = '! GPU-Zeitlimit nicht geändert: {0}'
            tdrUnset = 'nicht gesetzt'
            pcBar = 'Resizable BAR'; pcAt_bar = 'Resizable BAR'; barSaid = '{0}  ·  Kartenspeicher direkt nutzbar (Direct3D): {1}'
            barOn = 'an'; barOff = 'aus'; barPart = 'an, aber kleiner als der Speicher der Karte'; barUnknown = 'nicht bekannt'; barYes = 'ja'; barNo = 'nein'; barOwn = 'Speicher des Rechners'
            barNone = 'Die Frage stellt sich hier nicht'; barNoneNote = 'Der Speicher dieser Karte ist der des Rechners selbst: Der Prozessor erreicht ihn ohnehin ganz.'
            barRange = 'Größter Speicherbereich der Karte: {0}.'; barMb = '{0:n0} MB'; barFor = 'Forks, die den Speicher des Spiels im Speicher der Karte halten, brauchen das.'
            barNotKnown = 'Resizable BAR ist nicht bekannt: {0}.'; barD3dNotKnown = 'Die Antwort von Direct3D ist nicht bekannt: {0}.'; barNothingKnown = 'Nicht bekannt: {0}.'
            barOthers = 'Andere Karten: {0}.'; barOtherOne = '{0}: {1}'
            barWhy_old = 'bei der letzten Prüfung wurde das noch nicht gefragt, „Neu prüfen“ fragt es'; barWhy_noCard = 'es wurde keine Grafikkarte gefunden'
            barWhy_noDevice = 'Windows führt zu dieser Karte kein Gerät, das gerade vorhanden ist'; barWhy_noRanges = 'Windows nennt zu dieser Karte keine Speicherbereiche'
            barWhy_failed = 'die Abfrage ist nicht gelungen ({0})'; barWhy_noAdapter = 'Direct3D führt diese Karte nicht'; barWhy_noDll = 'd3d12.dll fehlt'
            barWhy_noDevice12 = 'für diese Karte ließ sich kein Direct3D-12-Gerät anlegen ({0})'; barWhy_tooOld = 'dieses Windows kennt die Frage noch nicht ({0}): dafür braucht es Windows 11 24H2 oder neuer'
            barShort_off = 'auf diesem Rechner ist es aus'; barShort_part = 'hier ist es an, sein Bereich ist aber kleiner als der halbe Speicher der Karte'
            barShort_unknown = 'ob es an ist, ist nicht bekannt ({0})'; barShort_d3dNo = 'es ist an, Direct3D bietet den Speicher der Karte aber nicht direkt an'
            barShort_d3dUnknown = 'es ist an; ob Direct3D den Speicher der Karte direkt anbietet, ist nicht bekannt ({0})'; barShort_unchecked = 'der PC wurde noch nicht geprüft'
            barStart = 'Dieser Fork braucht nach der Liste des Launchers Resizable BAR: {0}. Er wird trotzdem gestartet; mehr dazu im Tab PC-CHECK.'
            barBrief = 'Resizable BAR: {0}. Forks, die den Speicher des Spiels im Speicher der Karte halten, brauchen es; mehr dazu im PC-Check.'
            barLead_off = 'Resizable BAR ist aus.'; barLead_part = 'Resizable BAR ist an, sein Bereich ({0}) ist aber kleiner als der halbe Speicher der Karte.'
            barLead_unknown = 'Ob Resizable BAR an ist, konnte der Launcher nicht feststellen: {0}.'; barLead_d3dNo = 'Resizable BAR ist an, Direct3D bietet den Speicher der Karte aber nicht direkt an.'
            barLead_d3dUnknown = 'Resizable BAR ist an; ob Direct3D den Speicher der Karte direkt anbietet, konnte der Launcher nicht feststellen: {0}.'
            barNeed = 'Es wird gebraucht: Forks, die den Speicher des Spiels im eigenen Speicher der Karte halten (der schnelle Weg, ohne ihn in jedem Bild hin und her zu kopieren), brauchen Resizable BAR. Ohne es nehmen sie den langsameren Weg, und ein Fork, der keinen anderen hat, startet nicht. Der eigene Fork dieses Launchers wird darauf gebaut.'
            barStepsHead = 'So schaltest du es ein:'; barStepsFoot = 'Der Launcher sagt das nur, er ändert nichts. Danach hier „Neu prüfen“ drücken.'
            barStep1 = 'Im Setup des Mainboards (UEFI): „Above 4G Decoding“ an, „Resizable BAR“ bzw. „Re-Size BAR Support“ an, CSM bzw. Legacy-Boot aus (Windows muss im UEFI-Modus starten).'
            barStep2 = 'Einen aktuellen Grafiktreiber installieren.'; barStep30 = 'Bei einer NVIDIA RTX 30: eine Firmware der Karte, die Resizable BAR kann (vom Hersteller der Karte).'
            barStepWindows = 'Für den Teil von Direct3D: Windows 11 24H2 oder neuer.'
            barStepsPart = 'Im Setup des Mainboards (UEFI) nachsehen, ob die Größe für Resizable BAR begrenzt ist. Der Launcher sagt das nur, er ändert nichts.'
            barStepsD3d = 'Dafür braucht es Windows 11 24H2 oder neuer und einen aktuellen Grafiktreiber. Der Launcher sagt das nur, er ändert nichts.'
            recHead = 'Palmlines Vorschlag für diesen Rechner'; recAsking = 'Palmline wird nach seinem Vorschlag gefragt …'; recWriting = 'Palmline schreibt die Empfehlung …'
            recMissing = 'Für die gewählte Laufzeit wurde keine palmline.exe gefunden, also gibt es hier keinen Vorschlag von Palmline. Angeboten wird nichts.'
            recOld = 'Die verwendete palmline.exe ({0}) ist zu alt für die empfohlenen Einstellungen: Sie kennt „recommend“ noch nicht. Ein neueres Palmline hat sie. Angeboten wird nichts.'
            recNoHelp = 'Die verwendete palmline.exe ({0}) hat nicht gesagt, welche Befehle sie kennt. Angeboten wird nichts.'
            recFailed = 'Palmlines Vorschlag ließ sich nicht lesen: {0}. Angeboten wird nichts.'; recUnread = 'in seiner Antwort stand keine der erwarteten Zeilen'; recNoAnswer = 'keine Antwort binnen {0} s'; recExit = 'Rückgabewert {0}'
            recSees = 'Palmline sieht: {0}'; recFile = 'Einstellungsdatei: {0}'
            recNoFile = 'Palmline hat keine Einstellungsdatei des Spiels gefunden: im Tab SPIELEN das Spiel wählen. Der Vorschlag ist gegen eine neue Installation gerechnet; geschrieben werden kann noch nichts.'
            recNothing = 'Nichts zu ändern: Die Einstellungen entsprechen schon der Empfehlung für diesen Rechner.'
            recLine = '{0}: {1} → {2}'; recDefault = 'Standard'; recSource = 'Quelle: {0}'
            recAlso = '„Empfehlung übernehmen“ stellt das auch im Tab SPIELEN ein, damit der Start es mitgibt: {0}.'
            recTyped = '{0} steht in den eigenen Startoptionen des Forks und geht vor: Die Zeile wird geschrieben, wirkt aber erst, wenn diese Option dort geändert oder entfernt ist.'
            recNoUpscaler = 'Modus und Frame Generation brauchen einen Hochskalierer, und keiner von {0} kann auf diesem PC laufen (seine Dateien fehlen, oder die Karte hat keinen): Die Zeile wird geschrieben, wirkt aber erst, wenn einer laufen kann.'
            recPlayTab = 'Tab SPIELEN: {0}'
            recSizeFile = 'keine eigene Ausgabegröße ({0} aus der Datei zählt; diese Größe bietet der Launcher nicht an)'
            recOnClick = 'Geschrieben wird nur mit dem Klick auf „Empfehlung übernehmen“ (palmline recommend --apply), in die Einstellungsdatei, mit der der Launcher das Spiel startet.'
            recApplied = 'Palmlines Empfehlung geschrieben: {0} Zeile(n) in {1}.'; recApplyFailed = '! Empfehlung nicht geschrieben: {0}'
            recKey_console = 'Konsole'; recKey_resolution = 'Ausgabegröße'; recKey_upscaler_mode = 'Modus des Hochskalierers'; recKey_texture_detail = 'Texturdetails'
            recKey_frame_generation = 'Frame Generation'; recKey_stream_budget = 'Streaming-Budget'; recKey_card_budget = 'VRAM-Grenze'; recKey_global_illumination_quality = 'Globale Beleuchtung'
        }
        en = @{
            hPc = 'THIS COMPUTER'; hAdvice = 'RECOMMENDATION'; pcAgain = 'Check again'; pcApply = 'Apply the recommendation'; pcMeasuring = 'Measuring the processor for about a second …'
            pcWindows = 'Windows'; pcCpu = 'Processor'; pcRam = 'Memory'; pcCard = 'Graphics card'; pcDisk = 'Room left'; pcSpeed = 'Speed of one core'
            pcCores = '{0} cores, {1} threads'; pcGb = '{0:n0} GB'; pcVram = '{0:n0} GB of its own memory'; pcDriver = 'driver {0}'
            pcSpeedSaid = '{0:n0} % of the reference computer (Ryzen 7 9800X3D)'; pcDiskSaid = '{0}  {1:n0} GB free'
            winOldTitle = 'Windows 11 24H2 or newer needed'
            winOldAsk = 'Found: {0} (build {1}). The runtime needs Windows 11 24H2 (build 26100) or newer: DirectStorage and the Direct3D 12 graphics features it uses are there only from then on. So the game does not start on this Windows.{2}{2}How to get there: Settings › Windows Update › Check for updates, and install Windows 11 24H2 or newer. If Windows Update does not offer it, Microsoft''s Windows 11 Installation Assistant helps (microsoft.com/software-download/windows11). From Windows 10 that works only on a PC that supports Windows 11.'
            winOldYes = 'Open Windows Update'; winOldNo = 'Close'
            winOldLine = 'Windows 11 24H2 (build 26100) or newer needed, found: {0} (build {1}). The game starts only after the update (Settings › Windows Update).'
            okWindows = 'Windows 11 24H2 or newer, 64-bit'; badWindows = 'The runtime needs 64-bit Windows 11 24H2 (build 26100) or newer.'; noteWindows10 = 'Windows 10 lacks newer parts of Direct3D 12 that some forks have to fetch; Windows 11 is the easier way.'
            okAvx2 = 'has AVX2'; badAvx2 = 'Without AVX2 the game''s code does not run (it is built for the console''s processor).'
            avx2Title = 'The processor lacks AVX2'; avx2Yes = 'Start anyway'
            avx2Ask = 'This processor has no AVX2. The game is built for the console''s processor and needs it: without AVX2 the runtime mostly does not start at all, or the game crashes at the first such instruction.{0}Start anyway? The runtime is then told to skip its check of the processor. For this fork the question does not come again.'
            avx2NotStarted = 'Not started: the processor lacks AVX2 (PC CHECK tab).'; avx2Skipped = 'Started without AVX2, as asked: the runtime skips its check of the processor.'
            buildTitle = 'Another version of the game'; buildYes = 'Start anyway'; buildNo = 'Do not start'
            buildAsk = 'The game executable chosen ({0}) is not the one of version {1}. Only version {1} ({2}) is supported, and all of the game''s files (the .rpf files and the rest) must belong to exactly that version: with another version the runtime mostly stops the start at once, and game files that do not match the .exe make the game crash right after the start.{3}"Verify game files" on the PLAY tab shows which files differ. Start anyway? For this file the question does not come again.'
            buildNotStarted = 'Not started: the game executable is not the one of version {0}.'; buildAnyway = 'Started although the game executable is not the one of version {0}.'
            noteThreads = 'The runtime spreads its work over about 8 to 12 threads; with fewer it gets tight.'
            okRam = 'enough'; tightRam = 'tight: Palmline held about 13 GB of the PC''s memory and had up to 27 GB committed (Series X, 4K, ray tracing). Close other programs; the page file must be allowed to grow.'; badRam = 'too little: Palmline alone held about 13 GB of the PC''s memory, and Windows needs its own.'
            vram32 = 'enough for Series X at 4K with ray tracing (measured with Palmline: about 10 GB, with an upscaler up to 11.6 GB).'; vram24 = 'enough for Series S; Series X at 4K took about 10 GB, with an upscaler up to 11.6 GB. On cards with 8 to 10 GB Palmline makes the textures one step coarser by itself.'
            vramLow = 'below 8 GB: Palmline then makes the textures coarser by itself (up to two steps), but it stays tight. What does not fit, the driver moves to the PC''s memory, and that gets very slow. Forks with a saving mode for smaller cards are on the FORKS tab.'
            noteAmd = 'The figures were measured on an NVIDIA card. There are forks of their own for AMD and Intel cards (FORKS tab, "made for").'
            okDisk = 'enough for the shader cache and one built fork (about 15 GB together).'; badDisk = 'tight: the shader cache and one built fork need about 15 GB together.'
            adviceProfile = 'Profile: {0}'; adviceRt = 'Ray tracing: {0}'; adviceOn = 'on'; adviceOff = 'off'
            adviceFps = 'To expect, roughly: {0} frames a second indoors, {1} outdoors on foot.'
            adviceFpsNote = 'Estimated from the measurements on the reference computer, scaled by your processor''s speed; the graphics card was not what held it back there. The game itself goes at 30 frames a second at most.'
            adviceWhy4k = 'Your card has enough memory of its own for the console''s picture at full size.'
            adviceWhyS = 'Your card has less than 12 GB of its own memory: Series S renders a smaller picture and leaves more room.'
            adviceWhyLow = 'Your card has less than 8 GB of its own memory. Series S at the smallest output size without ray tracing is the most likely to work, or a fork with a saving mode (FORKS tab).'
            adviceRtNoHw = 'Your card has no ray-tracing hardware: without ray tracing Palmline uses a stand-in light.'
            adviceRtArcA = 'Your card is an Intel Arc of the A series: on these cards the runtime loses one of the card''s command lists with ray tracing on in most runs, and the game ends. Without ray tracing Palmline takes the substitute light. The "Ray tracing" switch under Settings can still turn it on.'
            rtArcASaid = 'Ray tracing is off now, switched once for your Intel Arc card of the A series ({0}): on these cards the runtime loses one of the card''s command lists with ray tracing on in most runs, and the game ends. The game takes the substitute light. The "Ray tracing" switch under Settings turns it on again; then it stays on.'
            hRtArcA = 'Ray tracing turned off, once, for the Intel Arc card of the A series ({0})'
            pCompact = 'Compact'
            adviceWhyAmd8 = 'Your AMD card has {0} GB of its own memory. What does not fit, the driver moves to the PC''s memory; with 8 GB that happens at once, and the game stutters badly or the card is lost. The compact profile needs the least graphics memory: Series S, 1280×720, no ray tracing. "Apply the recommendation" sets it; nothing changes without the click. Forks with a saving mode for small AMD cards are on the FORKS tab (column "made for").'
            adviceRtCost = 'Only ray tracing lights rooms and shadows as they should be. On the reference computer it cost hardly any frame rate (37.5 instead of 38.6 frames a second), as the processor held it back there; on weaker cards it costs more. If it gets too slow, turn that off first.'
            adviceMine = 'Already measured on your PC ({0}):'; adviceMineRun = '{0:n1} fps avg · {1} · {2}'; adviceMineBest = 'The fastest so far: {0}'
            adviceDlss = 'The fork chosen has DLSS and frame generation (PLAY tab, PICTURE card): that makes the picture smoother than the estimate above says.'
            adviceOther = 'The fork chosen is not the one the measurements are of: for it the figures are only a hint. What it really manages here is on the FORKS tab after the first session.'
            pcBasis = 'Basis: measurements with Palmline 2026.12.12.4 on a GeForce RTX 5090 (32 GB) and a Ryzen 7 9800X3D, 2026-12-12, 180 s each. An estimate, not a promise.'
            pcApplied = 'Recommendation applied: {0}'
            fpsRange = '{0}–{1}'
            hOutside = 'FRAMES IN BETWEEN AND UPSCALING FROM OUTSIDE'
            outsideSay = 'Works with any fork, even one with neither DLSS nor frame generation built in: the driver or a program makes frames in between from the finished picture. It looks smoother, but the game does not react sooner, and at a low frame rate underneath the faults show. We have not measured it ourselves with this runtime.'
            outNvidia = 'NVIDIA Smooth Motion: the driver''s frames in between for GeForce RTX 40 and 50. Turned on in the NVIDIA app under Graphics → program {0} → Smooth Motion.'
            outAmd = 'AMD Fluid Motion Frames (AFMF): the driver''s frames in between for Radeon RX 6000 and newer. Turned on in AMD Software: Adrenalin under Gaming → Graphics. For upscaling there is Radeon Super Resolution there.'
            outNoDriver = 'This card''s driver has no frames in between of its own.'
            outLossless = 'Lossless Scaling (on Steam, paid): frames in between and upscaling for any window, on any maker''s cards.'
            outLosslessNot = 'Not found on this computer.'
            pcStart = 'Check the PC'; pcWorking = 'Checking the computer …'; pcFrom = 'Checked: {0}'
            pcNotYet = 'The computer has not been checked yet. "Check the PC" reads what it has (Windows, processor, memory, graphics card, free room) and measures the speed of one processor core for about a second. Nothing is changed and nothing is sent.'
            adviceNone = 'After the check, this is where the profile this computer is likely to manage is said.'; pcFailed = 'The check did not work: {0}'
            pcAt_type = 'Getting ready'; pcAt_windows = 'Windows'; pcAt_cpu = 'Processor'; pcAt_ram = 'Memory'; pcAt_cards = 'Graphics cards'; pcAt_disks = 'Drives'; pcAt_speed = 'Measuring the speed of one processor core'
            cardPick = 'Card for the runtime'; cardAuto = 'Automatic'; cardSay = 'The runtime takes the card chosen (this fork''s switch {0}). Automatic: it looks for the strongest itself.'
            cardNoSwitch = 'This fork has no switch for choosing the card. Windows can set it for each program (Settings › Display › Graphics).'; cardOpen = 'Open Windows'' graphics settings'
            cardNoCheck = 'Which graphics cards this computer has is found by the PC check (tab PC CHECK). Until then the runtime takes the strongest itself.'
            cardOnlyOne = 'This computer has one graphics card: {0}. There is nothing to choose.'; cardNoFork = 'Only with a fork: its program says whether it knows the choice of card.'; cardToPc = 'PC check ›'
            lossless = 'Start Lossless Scaling with the game'; losslessTag = 'The launcher opens it before the game. It scales with its key combination (Ctrl+Alt+S by default) once the game''s window is in front, or through a profile for {0} in it.'
            losslessStarted = 'Lossless Scaling opened.'; outOpenNvidia = 'Open the NVIDIA app'; outOpenAmd = 'Open AMD Software'
            pcD3d = 'Direct3D 12'; pcAt_d3d = 'Direct3D 12'; okD3d = 'feature level 12_0 available'; badD3d = 'feature level 12_0 not available ({0})'; d3dNoDll = 'd3d12.dll is missing'
            noteD3d = 'The mesh shaders the runtime needs as well are not checked by this.'
            hintD3d = 'Update the graphics driver and Windows. The runtime needs a card that can do Direct3D 12 with mesh shaders.'
            d3dOpen = '✗ Direct3D 12 was not available in the PC check: update the graphics driver and Windows, then check again on the PC CHECK tab.'
            pcCache = 'Shader cache'; cacheSaid = '{0}: {1:n1} GB'
            cacheOld = 'The driver makes files of its own for every program path, and every new package folder adds some. {0:n1} GB of it have not been written for 14 days and are not the chosen fork''s.'
            cacheBig = 'Large, but all of it was used in the last 14 days or is the chosen fork''s.'
            cacheWindows = 'Windows limits it itself; cleared with Disk Cleanup ("DirectX Shader Cache").'
            cacheClean = 'Remove unused …'
            cacheAskTitle = 'Remove unused shader cache files?'
            cacheAsk = '{0:n0} files with {1:n1} GB in {2} are deleted: not written for 14 days and not the chosen fork''s.{3}The driver makes them again when needed; a game whose files are gone takes a little longer at its next start until it runs without stutter.'
            cacheYes = 'Delete'
            cacheDone = 'Shader cache: {0:n0} files with {1:n1} GB deleted; {2:n0} in use left where they are.'
            cacheFull = 'Very full – clearing it is recommended. Here an NVIDIA cache this full went with crashes after two to four minutes (0x887A0005, "device removed"); after clearing it the same tests ran through. The driver makes the files again; the first minutes after may stutter a little.'
            cacheCleanAll = 'Clear it all …'
            cacheAllTitle = 'Clear NVIDIA''s shader cache completely?'
            cacheAll = '{0:n0} files with {1:n1} GB in {2} are deleted, of every program. What is in use right now stays.{3}The driver makes them again when needed; every game takes a little longer at its next start until it runs without stutter.'
            pcNvHeap = 'Shader heap (NVIDIA)'; nvHeapDefault = '512 MiB, the driver''s default'; nvHeapSet = '{0:n0} MiB'
            nvHeapLow = 'This is the driver''s default, and it should stay so.'
            nvHeapOk = 'Larger than the driver''s default (512 MiB). With 2048 MiB, cards of the RTX 40 series lost the connection to the graphics card; "Take back" restores the default. Applies to {0}.'
            nvHeapPath = 'For this path the driver takes another profile (often one of the NVIDIA app) that lacks the value: the driver''s default applies here.'
            nvHeapUndo = 'Take back …'
            nvHeapUndoTitle = 'Remove the shader heap''s profile?'
            nvHeapUndoAsk = 'The runtime ({0}) removes its own profile from the NVIDIA driver; the default of 512 MiB applies again.{1}A value it set in another profile (such as one of the NVIDIA app) stays. Windows asks for administrator rights.'
            nvHeapUndoYes = 'Remove'
            nvHeapDone = 'Shader heap: changed. It applies from the next start of the game.'; nvHeapFailed = '! Shader heap not changed: {0}'
            pcTdr = 'GPU timeout (TDR)'; tdrValue = '{0} s'; tdrValueDefault = '{0} s (Windows'' default)'
            tdrSaid = 'TdrDelay {0}  ·  TdrDdiDelay {1}'
            tdrLow = 'A session ended because Windows reset the card after this time limit. With {0} s a slow frame (loading, making shaders) gets more time instead of ending the session. Windows asks for administrator rights for it; it applies after a restart of Windows.'
            tdrOk = 'Enough time for slow frames. Windows takes changed values only after a restart.'
            tdrPlain = 'How long a frame may take before Windows resets the card. Only after a session that ended on it does the launcher offer to raise it.'
            tdrButton = 'Raise the time limit to {0} s …'; tdrUndo = 'Take back …'
            tdrNote = 'Now: {0}. Only raises, never lowers; applies after a restart of Windows; "Take back" on the PC CHECK tab restores the old values.'
            tdrRoomy = 'The time limit is generous already ({0}). If it was just changed, it applies only after a restart of Windows.'
            tdrTitle = 'Raise the GPU time limit?'
            tdrAsk = 'Windows resets a graphics card whose frame takes longer than TdrDelay, and the runtime then ends with "device removed". Now: {0}.{2}TdrDelay and TdrDdiDelay are raised to {1} seconds where they are lower; nothing is made lower. For this Windows starts PowerShell as an administrator (Windows asks) and writes the two values under HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers.{2}It applies after a restart of Windows. "Take back" on the PC CHECK tab restores the values of now. If a card really hangs, it then takes up to {1} s until Windows resets it.'
            tdrYes = 'Raise'
            tdrUndoTitle = 'Take back the GPU time limit?'
            tdrUndoAsk = 'The values from before the raise come back: TdrDelay {0}, TdrDdiDelay {1} (where there was no value, it is removed and Windows takes its default).{2}Windows asks for administrator rights. It applies after a restart of Windows.'
            tdrUndoYes = 'Take back'
            tdrDone = 'GPU time limit: {0}. It applies after a restart of Windows.'; tdrAlready = 'GPU time limit: already {0}. Nothing changed.'; tdrFailed = '! GPU time limit not changed: {0}'
            tdrUnset = 'not set'
            pcBar = 'Resizable BAR'; pcAt_bar = 'Resizable BAR'; barSaid = '{0}  ·  card memory usable directly (Direct3D): {1}'
            barOn = 'on'; barOff = 'off'; barPart = 'on, but smaller than the card''s memory'; barUnknown = 'not known'; barYes = 'yes'; barNo = 'no'; barOwn = 'the computer''s memory'
            barNone = 'The question does not arise here'; barNoneNote = 'This card''s memory is the computer''s own: the processor reaches all of it anyway.'
            barRange = 'The card''s largest memory range: {0}.'; barMb = '{0:n0} MB'; barFor = 'Forks that keep the game''s memory in the card''s memory need this.'
            barNotKnown = 'Resizable BAR is not known: {0}.'; barD3dNotKnown = 'Direct3D''s answer is not known: {0}.'; barNothingKnown = 'Not known: {0}.'
            barOthers = 'Other cards: {0}.'; barOtherOne = '{0}: {1}'
            barWhy_old = 'the last check did not ask this yet, "Check again" asks it'; barWhy_noCard = 'no graphics card was found'
            barWhy_noDevice = 'Windows lists no device for this card that is present now'; barWhy_noRanges = 'Windows names no memory ranges for this card'
            barWhy_failed = 'the question did not work ({0})'; barWhy_noAdapter = 'Direct3D does not list this card'; barWhy_noDll = 'd3d12.dll is missing'
            barWhy_noDevice12 = 'no Direct3D 12 device could be made for this card ({0})'; barWhy_tooOld = 'this Windows does not know the question yet ({0}): it takes Windows 11 24H2 or newer'
            barShort_off = 'on this computer it is off'; barShort_part = 'here it is on, but its range is smaller than half the card''s memory'
            barShort_unknown = 'whether it is on is not known ({0})'; barShort_d3dNo = 'it is on, but Direct3D does not offer the card''s memory directly'
            barShort_d3dUnknown = 'it is on; whether Direct3D offers the card''s memory directly is not known ({0})'; barShort_unchecked = 'the PC has not been checked yet'
            barStart = 'By the launcher''s list this fork needs Resizable BAR: {0}. It is started all the same; more on the PC CHECK tab.'
            barBrief = 'Resizable BAR: {0}. Forks that keep the game''s memory in the card''s memory need it; more in the PC check.'
            barLead_off = 'Resizable BAR is off.'; barLead_part = 'Resizable BAR is on, but its range ({0}) is smaller than half the card''s memory.'
            barLead_unknown = 'The launcher could not find out whether Resizable BAR is on: {0}.'; barLead_d3dNo = 'Resizable BAR is on, but Direct3D does not offer the card''s memory directly.'
            barLead_d3dUnknown = 'Resizable BAR is on; the launcher could not find out whether Direct3D offers the card''s memory directly: {0}.'
            barNeed = 'It is needed: forks that keep the game''s memory in the card''s own memory (the fast way, without copying it back and forth every frame) need Resizable BAR. Without it they take the slower way, and a fork that has no other does not start. This launcher''s own fork is being built to use it.'
            barStepsHead = 'How to turn it on:'; barStepsFoot = 'The launcher only says this, it changes nothing. Then press "Check again" here.'
            barStep1 = 'In the mainboard''s setup (UEFI): "Above 4G Decoding" on, "Resizable BAR" or "Re-Size BAR Support" on, CSM or legacy boot off (Windows has to start in UEFI mode).'
            barStep2 = 'Install a current graphics driver.'; barStep30 = 'With an NVIDIA RTX 30: a firmware of the card that can do Resizable BAR (from the card''s maker).'
            barStepWindows = 'For Direct3D''s part: Windows 11 24H2 or newer.'
            barStepsPart = 'Look in the mainboard''s setup (UEFI) whether the size for Resizable BAR is limited. The launcher only says this, it changes nothing.'
            barStepsD3d = 'That takes Windows 11 24H2 or newer and a current graphics driver. The launcher only says this, it changes nothing.'
            recHead = 'Palmline''s proposal for this PC'; recAsking = 'Palmline is asked for its proposal …'; recWriting = 'Palmline writes the recommendation …'
            recMissing = 'No palmline.exe was found for the runtime chosen, so there is no proposal of Palmline''s here. Nothing is offered.'
            recOld = 'The palmline.exe in use ({0}) is too old for the recommended settings: it does not know "recommend" yet. A newer Palmline has them. Nothing is offered.'
            recNoHelp = 'The palmline.exe in use ({0}) did not say which commands it knows. Nothing is offered.'
            recFailed = 'Palmline''s proposal could not be read: {0}. Nothing is offered.'; recUnread = 'its answer had none of the lines expected'; recNoAnswer = 'no answer within {0} s'; recExit = 'exit code {0}'
            recSees = 'Palmline sees: {0}'; recFile = 'Settings file: {0}'
            recNoFile = 'Palmline found no settings file of the game: choose the game on the PLAY tab. The proposal is reckoned against a new install; nothing can be written yet.'
            recNothing = 'Nothing to change: the settings match the recommendation for this PC already.'
            recLine = '{0}: {1} → {2}'; recDefault = 'default'; recSource = 'Source: {0}'
            recAlso = '"Apply the recommendation" also sets this on the PLAY tab, so that the start passes it: {0}.'
            recTyped = '{0} is among the fork''s own start options and goes first: the line is written, but takes effect only once that option is changed or taken out there.'
            recNoUpscaler = 'The mode and frame generation need an upscaler, and none of {0}''s can run on this PC (its files are missing, or the card has none): the line is written, but takes effect only once one can.'
            recPlayTab = 'PLAY tab: {0}'
            recSizeFile = 'no output size of its own ({0} from the file counts; the launcher does not offer that size)'
            recOnClick = 'Written only with the click on "Apply the recommendation" (palmline recommend --apply), into the settings file the launcher starts the game with.'
            recApplied = 'Palmline''s recommendation written: {0} line(s) in {1}.'; recApplyFailed = '! Recommendation not written: {0}'
            recKey_console = 'Console'; recKey_resolution = 'Output size'; recKey_upscaler_mode = 'Upscaler mode'; recKey_texture_detail = 'Texture detail'
            recKey_frame_generation = 'Frame generation'; recKey_stream_budget = 'Stream budget'; recKey_card_budget = 'VRAM limit'; recKey_global_illumination_quality = 'Global illumination'
        }
    }
    foreach ($k in $more[$language].Keys) { $script:texts[$language][$k] = $more[$language][$k] }
}

# What was measured on the reference computer with Palmline 2026.12.12.4 (runs pc2-*, 2026-12-12, 180 s
# each): frames a second indoors (the house of the free-roam save) and outdoors on foot, each as the
# slowest 5-s window and the mean without the first; the card's memory in GB; `speed`: what the
# measure below came to there. `need`: the card memory in GB from which a profile is advised.
$pcReference = @{
    speed = 10100.0
    x4k = @{ scenes = 20.6, 37.5; world = 19.0, 44.0; memory = 10; need = 12 }
    s = @{ scenes = 33.7, 39.1; world = 19.0, 44.0; memory = 10; need = 8 }
    rtCost = 0.97   # without ray tracing: frame rates divided by this (38.6 against 37.5)
}
# Whether a card has hardware for ray tracing, by its name: NVIDIA RTX, AMD Radeon RX 6000 and newer,
# Intel Arc; $null where its name does not tell.
function Test-RtCard($name) {
    $n = "$name"
    if (-not $n) { return $null }
    if ($n -match '\bRTX\b') { return $true }
    if ($n -match '\bGTX\b|\bGT\s?\d|\bMX\s?\d|Quadro (?!RTX)') { return $false }
    if ($n -match 'Radeon.*\bRX\s*(\d)\d{3}') { return [int]$matches[1] -ge 6 }
    if ($n -match 'Radeon.*(\bRX\s*[45]\d0\b|Vega|\bR[79]\b|\bHD\b)') { return $false }
    if ($n -match '\bArc\b') { return $true }
    if ($n -match 'UHD Graphics|Iris|HD Graphics') { return $false }
    $null
}
# Whether a card is an Intel Arc of the A series (Alchemist), by its name: the cards of their own
# A310 to A770, the mobile ones (A370M ...) and Arc Pro A; not the B series (B570, B580) and not
# the Arc graphics of Intel's processors (Arc 140V, Arc 140T, "Arc Graphics"). With ray tracing on,
# most runs on such cards lose a host command list in the first frames with ray-traced light
# (causeIntelRt, launcher-history.ps1): ray tracing is off there unless the player turns it on.
function Test-ArcACard($name) { "$name" -match '\bArc(?:\(TM\)|\u2122)?\s+(?:Pro\s+)?A\d{2,3}M?\b' }
# Once on a PC whose card in use is such a card (`$cfg.rtArcA`, kept in the settings): ray tracing
# off, where it is on. What came of it: '' nothing (another card, or done before), 'kept' (it was
# off already), 'said' (turned off in settings kept from before: said and written into the
# history), 'quiet' (turned off in new settings, where it was only the default). Turned on again
# afterwards, it stays on. `$hadSaved`: whether settings were read at the start.
function Get-RtArcAStep($cfg, $name, $hadSaved) {
    if (-not (Test-ArcACard $name) -or $cfg.rtArcA -eq $true) { return '' }
    $cfg.rtArcA = $true
    if (-not $cfg.rayTracing) { return 'kept' }
    $cfg.rayTracing = $false
    if ($hadSaved) { 'said' } else { 'quiet' }
}
# (launcher.ps1, as the window opens.) Get-RtArcAStep on the card in use, its switch set to it,
# and the settings saved.
function Update-RtArcA {
    $name = Get-CardInUse
    $step = Get-RtArcAStep $config $name $script:hadSaved
    if (-not $step) { return }
    $ui.Rt.IsChecked = [bool]$config.rayTracing
    if ($step -eq 'said') { Say (T 'rtArcASaid' @($name)); Add-History 'pc' 'hRtArcA' @($name) }
    Update-Form; Save-Config
}
$script:pc = $null; $script:pcAdvice = $null; $script:losslessAt = $null

# Lossless Scaling, where Steam put it ('' if it is not there). Looked for once.
function Find-Lossless {
    if ($null -ne $script:losslessAt) { return $script:losslessAt }
    $script:losslessAt = ''
    $roots = @()
    foreach ($key in 'HKCU:\Software\Valve\Steam', 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam') {
        try { $p = Get-ItemProperty -LiteralPath $key -ErrorAction Stop; foreach ($n in 'SteamPath', 'InstallPath') { if ($p.$n) { $roots += "$($p.$n)".Replace('/', '\') } } } catch { }
    }
    $libraries = @()
    foreach ($root in $roots | Select-Object -Unique) {
        $libraries += $root
        $list = Join-Path $root 'steamapps\libraryfolders.vdf'
        if (Test-Path -LiteralPath $list) { foreach ($m in [regex]::Matches((Get-Content -LiteralPath $list -Raw), '"path"\s+"([^"]+)"')) { $libraries += $m.Groups[1].Value.Replace('\\', '\') } }
    }
    foreach ($library in $libraries | Select-Object -Unique) {
        $program = Join-Path $library 'steamapps\common\Lossless Scaling\LosslessScaling.exe'
        if (Test-Path -LiteralPath $program -PathType Leaf) { $script:losslessAt = $program; break }
    }
    $script:losslessAt
}

# The check's work: what the computer has, and the measure of one core. It runs on a thread of its
# own (a runspace: nothing of the window is touched in it) and says how far it is in `$say`, which
# the window's timer reads. `$folders`: where the launcher writes; `$typeText`: the type above.
$script:pcWork = {
    param($say, $folders, $typeText, $speed)
    $at = { param($part, $what) $say.part = $part; $say.at = $what }
    & $at 0.04 'type'
    if (-not ('VIctoryLauncher.Pc' -as [type])) { Add-Type -TypeDefinition $typeText }
    $pc = @{ cards = @(); disks = @() }
    & $at 0.18 'windows'
    try { $os = Get-CimInstance Win32_OperatingSystem; $pc.os = "$($os.Caption) ($($os.Version))".Replace('Microsoft ', ''); $pc.build = [int]$os.BuildNumber } catch { $pc.os = [Environment]::OSVersion.VersionString; $pc.build = [Environment]::OSVersion.Version.Build }
    $pc.x64 = [Environment]::Is64BitOperatingSystem
    & $at 0.34 'cpu'
    try {
        $cpus = @(Get-CimInstance Win32_Processor)
        $pc.cpu = "$($cpus[0].Name)".Trim() -replace '\s+', ' '
        $pc.cores = ($cpus | Measure-Object NumberOfCores -Sum).Sum; $pc.threads = ($cpus | Measure-Object NumberOfLogicalProcessors -Sum).Sum
    } catch { $pc.cpu = "$env:PROCESSOR_IDENTIFIER"; $pc.cores = [Environment]::ProcessorCount; $pc.threads = [Environment]::ProcessorCount }
    $pc.avx2 = try { [VIctoryLauncher.Pc]::Has(40) } catch { $true }
    & $at 0.5 'ram'
    try { $pc.ram = [double](Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory } catch { $pc.ram = 0.0 }
    & $at 0.6 'cards'
    # The cards, with the memory their drivers say (64 bits of it).
    try {
        foreach ($k in Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}' -ErrorAction SilentlyContinue) {
            $p = Get-ItemProperty -LiteralPath $k.PSPath -ErrorAction SilentlyContinue
            # (`key`: the name of its entry there, by which Windows' device of it is known below.)
            if ($p -and $p.DriverDesc -and $null -ne $p.'HardwareInformation.qwMemorySize') { $pc.cards += @{ name = "$($p.DriverDesc)"; memory = [double]$p.'HardwareInformation.qwMemorySize'; driver = "$($p.DriverVersion)"; key = "$($k.PSChildName)" } }
        }
    } catch { }
    if (-not $pc.cards.Count) { try { foreach ($v in Get-CimInstance Win32_VideoController) { $pc.cards += @{ name = "$($v.Name)"; memory = [double]$v.AdapterRAM; driver = "$($v.DriverVersion)"; key = '' } } } catch { } }
    # The main card: the strongest, which a runtime takes with "Automatic" (VIctoryLauncher.Gpu,
    # launcher.ps1); the one with the most memory where that is not known. (The one chosen for the
    # runtime goes first where the result is taken: Use-PcResult, Get-PcCard.)
    $pc.card = $null
    try { $first = @([VIctoryLauncher.Gpu]::Cards())[0]; if ($first) { $pc.card = $pc.cards | Where-Object { "$($_.name)".Trim() -eq "$($first.Name)".Trim() } | Select-Object -First 1 } } catch { }
    if (-not $pc.card) { $pc.card = $pc.cards | Sort-Object { -$_.memory } | Select-Object -First 1 }
    & $at 0.63 'bar'
    # Resizable BAR, as it is read (Add-BarFacts puts it with the cards afterwards). `barDevices`:
    # the display adapters Windows has now, each with the sizes of the memory ranges given to it
    # (the largest is the window the processor reaches the card's memory through). `barAdapters`:
    # what Direct3D says of each card: whether its memory is the computer's own (`uma`), and
    # whether it offers the card's memory to be written directly (`upload`); for that a device is
    # made on the card, asked and released at once. A question that fails leaves why, never a guess.
    $pc.barDevices = @(); $pc.barDevicesWhy = ''; $pc.barAdapters = @(); $pc.barAdaptersWhy = ''
    $why = { param($e) $x = $e.Exception; while ($x.InnerException) { $x = $x.InnerException }; $m = "$($x.Message)".Trim(); if ($m) { $m } else { $x.GetType().Name } }
    try { foreach ($d in [VIctoryLauncher.Bar]::Devices()) { $pc.barDevices += @{ id = "$($d.Id)"; driver = "$($d.Driver)"; name = "$($d.Name)"; ranges = @($d.Ranges); why = "$($d.Why)" } } } catch { $pc.barDevicesWhy = & $why $_ }
    try { foreach ($a in [VIctoryLauncher.Bar]::Adapters()) { $pc.barAdapters += @{ name = "$($a.Name)"; vendor = [int]$a.Vendor; device = [int]$a.Device; uma = "$($a.Uma)"; upload = "$($a.Upload)"; why = "$($a.Why)" } } } catch { $pc.barAdaptersWhy = & $why $_ }
    & $at 0.66 'd3d'
    # Direct3D 12 on the card Windows takes first: 'yes', or 'no' with Windows' number for why
    # (none where there is no d3d12.dll to ask); '' where it could not be asked at all. Only
    # asked: no device is made.
    $pc.d3d12 = ''; $pc.d3d12Why = ''
    try { $answer = [VIctoryLauncher.Pc]::Direct3D12(); if ($answer -ge 0) { $pc.d3d12 = 'yes' } else { $pc.d3d12 = 'no'; $pc.d3d12Why = '0x' + $answer.ToString('X8') } }
    catch { $why = $_.Exception; if ($why.InnerException) { $why = $why.InnerException }; if ($why -is [DllNotFoundException] -or $why -is [EntryPointNotFoundException]) { $pc.d3d12 = 'no' } }
    & $at 0.7 'disks'
    # The drives the launcher writes to: its own folder (caches, saves) and where forks are built.
    $seen = @{}
    foreach ($folder in $folders) {
        try { $root = [IO.Path]::GetPathRoot([IO.Path]::GetFullPath($folder)); if (-not $seen[$root]) { $seen[$root] = $true; $pc.disks += @{ root = $root; free = [double](New-Object IO.DriveInfo $root).AvailableFreeSpace } } } catch { }
    }
    & $at 0.78 'speed'
    # (For a picture the measure is given, and nothing is run.)
    if ($speed) { $pc.speed = [double]$speed }
    else {
        [VIctoryLauncher.Pc]::Measure()
        while (-not [VIctoryLauncher.Pc]::Done) { Start-Sleep -Milliseconds 40 }
        $pc.speed = [VIctoryLauncher.Pc]::Score
    }
    $pc.at = (Get-Date).ToString('yyyy-MM-dd HH:mm', [Globalization.CultureInfo]::InvariantCulture)
    & $at 1.0 'speed'
    $pc
}

# What it comes to: the profile by the card's memory, the frame rates by the processor's measure.
function Get-PcAdvice($pc) {
    $gb = if ($pc.card) { $pc.card.memory / 1GB } else { 0 }
    $a = @{ profile = 'x4k'; rayTracing = $true; output = ''; why = 'adviceWhy4k'; memory = 'vram32'; rtWhy = '' }
    if ($gb -lt $pcReference.x4k.need) { $a.profile = 's'; $a.why = 'adviceWhyS'; $a.memory = 'vram24' }
    if ($gb -lt $pcReference.s.need) { $a.rayTracing = $false; $a.output = '1280x720'; $a.why = 'adviceWhyLow'; $a.memory = 'vramLow' }
    if ($pc.card -and (Test-RtCard $pc.card.name) -eq $false) { $a.rayTracing = $false; $a.rtWhy = 'adviceRtNoHw' }
    elseif ($pc.card -and (Test-ArcACard $pc.card.name)) { $a.rayTracing = $false; $a.rtWhy = 'adviceRtArcA' }
    # (An AMD card with 8 GB or less: the same smallest settings, offered by that name and with why
    # in its own words. AMD by its PCI vendor number 1002 where Windows names it, else by its name.)
    $a.compact = $false
    if ($pc.card -and $gb -gt 0 -and $gb -le 8.5) {
        $name = "$($pc.card.name)".Trim(); $vendor = $script:cardVendors[$name]
        if ($(if ($vendor) { $vendor -eq '1002' } else { $name -match '\bAMD\b|Radeon' })) { $a.compact = $true; $a.why = 'adviceWhyAmd8'; $a.gb = $gb }
    }
    $ref = $pcReference[$a.profile]
    $part = if ($pc.speed) { [math]::Max(0.3, [math]::Min(1.15, $pc.speed / $pcReference.speed)) } else { 1.0 }
    if (-not $a.rayTracing) { $part /= $pcReference.rtCost }
    $range = { param($pair) $lo = [int][math]::Round([math]::Min(30, $pair[0] * $part)); $hi = [int][math]::Round([math]::Min(30, $pair[1] * $part)); if ($lo -eq $hi) { "$hi" } else { T 'fpsRange' @($lo, $hi) } }
    $a.scenes = & $range $ref.scenes; $a.world = & $range $ref.world
    $a.label = "$(if ($a.compact) { (T 'pCompact') + ' · ' })$(if ($a.profile -eq 's') { T 'pS' } else { T 'p4k' })$(if ($a.output) { ' · ' + $a.output.Replace('x', '×') })"
    $a
}

# ---- Palmline's recommended settings (`palmline.exe recommend`) ----
# Palmline proposes the settings that players with the same kind of hardware report as working
# best (its docs/recommended-settings.md): `recommend [<game exe>]` prints each line with what is
# set now, what it proposes and why, and changes nothing; `recommend --apply` writes those lines
# into settings.ini and the menu's file beside it. For a runtime of Palmline's (the edition's, one
# named PALMLINE, or one of larp's family whose --help names `recommend`), the RECOMMENDATION card
# shows that proposal in place of the launcher's own profile, and its one button writes it. It is
# asked with the game chosen and the data folder a start is given (Get-PathSettings), so it reads
# and writes the very settings file the game is started with. Nothing is written without the click.
#
# Palmline has no machine-readable form of it: its printed lines are read, as it prints them
#   this PC        <card, memory, ...>          settings       <path> | not found (...); ...
#   Recommended (now -> recommended):  or  Nothing to change: ...
#     <key> : <now> -> <proposed>
#         <reason>
#         [<source>]
#   <heading of the advice>
#     - <advice>
#   <n> written to <path> and the menu's file beside it. ...      (with --apply)
# by their shape, not by the words between them (the reasons and the advice are in the language
# asked for with --lang). An answer with none of these lines is said not to be readable.
$script:rec = @{ state = ''; key = ''; proc = $null; answer = $null; why = ''; again = $false; applyAfter = $false }
# How the card asks: '' (not a runtime of Palmline's: the launcher's own profile, as ever), 'ask',
# 'missing' (no program), 'old' (its --help does not name `recommend`), 'noHelp' (no --help to read).
function Get-RecMode {
    $palmline = [bool]$script:edition -or "$($script:kin)" -eq 'PALMLINE'
    if (-not $palmline -and -not $script:kin) { return '' }
    $exe = "$($script:victory)"
    if (-not $exe -or -not (Test-Path -LiteralPath $exe -PathType Leaf)) { return $(if ($palmline) { 'missing' } else { '' }) }
    $help = Get-RecHelp
    if ($help -match '(?m)^\s+recommend\s') { return 'ask' }
    if (-not $palmline) { return '' }
    if (-not "$help".Trim()) { return 'noHelp' }
    'old'
}
# The program's --help (the one the part CONTROLS asked, where that part is there).
$script:recHelp = @{}
function Get-RecHelp {
    if (Get-Command Get-BindHelp -ErrorAction SilentlyContinue) { return "$(Get-BindHelp)" }
    $exe = "$($script:victory)"; $f = New-Object IO.FileInfo $exe; $key = "$exe|$($f.Length)|$($f.LastWriteTimeUtc.Ticks)"
    if (-not $script:recHelp.Contains($key)) {
        $script:recHelp[$key] = ''
        try {
            $p = Start-RecProcess @('--help')
            $out = $p.StandardOutput.ReadToEndAsync(); $null = $p.StandardError.ReadToEndAsync()
            if ($p.WaitForExit(8000)) { $p.WaitForExit(); $script:recHelp[$key] = "$($out.Result)" } else { try { $p.Kill() } catch { } }
            $p.Dispose()
        } catch { }
    }
    $script:recHelp[$key]
}
# One argument as Windows' programs read their command line: in quotes where it has a space or
# a quote, a quote escaped, backslashes before a quote doubled.
function ConvertTo-RecArg([string]$text) {
    if ($text -and $text -notmatch '[\s"]') { return $text }
    '"' + ([regex]::Replace($text, '(\\*)("|$)', [Text.RegularExpressions.MatchEvaluator] { param($m) $m.Groups[1].Value + $m.Groups[1].Value + $(if ($m.Groups[2].Value) { '\"' } else { '' }) })) + '"'
}
# The runtime's program, started hidden with `$arguments`, its lines read as UTF-8, with the data
# and cache folders a start is given (the rest of the environment is this window's).
function Start-RecProcess([string[]]$arguments) {
    $exe = "$($script:victory)"
    $info = New-Object Diagnostics.ProcessStartInfo $exe
    $info.Arguments = (@($arguments | ForEach-Object { ConvertTo-RecArg $_ }) -join ' ')
    $info.UseShellExecute = $false; $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true; $info.RedirectStandardError = $true
    $info.StandardOutputEncoding = New-Object Text.UTF8Encoding $false; $info.StandardErrorEncoding = New-Object Text.UTF8Encoding $false
    $info.WorkingDirectory = Split-Path $exe
    $paths = Get-PathSettings
    foreach ($k in @($paths.Keys | Where-Object { "$_" -like '*_DATA_DIR' -or "$_" -like '*_CACHE_DIR' })) { $info.EnvironmentVariables["$k"] = "$($paths[$k])" }
    [Diagnostics.Process]::Start($info)
}
# What the proposal depends on: the program, the game chosen, the data folder and the language.
function Get-RecKey {
    $exe = "$($script:victory)"; $f = if ($exe) { New-Object IO.FileInfo $exe } else { $null }
    $paths = Get-PathSettings
    $data = @($paths.Keys | Where-Object { "$_" -like '*_DATA_DIR' } | ForEach-Object { "$_=$($paths[$_])" }) -join ';'
    "$exe|$(if ($f -and $f.Exists) { "$($f.Length)|$($f.LastWriteTimeUtc.Ticks)" })|$($config.exe)|$data|$($config.language)"
}
# Palmline is asked (with -Apply: told to write), on a process of its own; Step-Recommend takes
# the answer. Asked again where what it depends on changed, or where `$Again` says so.
function Start-Recommend([switch]$Apply, [switch]$Again) {
    $r = $script:rec
    # (While it answers: asked once more after, where that is wanted or what it depends on changed.)
    if ($r.proc) { if (-not $Apply -and ($Again -or (Get-RecKey) -ne $r.key)) { $r.again = $true }; return }
    $key = Get-RecKey
    if (-not $Apply -and -not $Again -and $key -eq $r.key -and $r.state) { return }
    $r.key = $key; $r.why = ''
    $mode = Get-RecMode
    if ($mode -ne 'ask') { $r.state = $(if ($mode) { $mode } else { 'none' }); $r.answer = $null; return }
    $list = @('recommend')
    if ("$($config.exe)".Trim()) { $list += "$($config.exe)".Trim() }
    $list += '--lang', "$($config.language)"
    if ($Apply) { $list += '--apply' }
    try {
        $p = Start-RecProcess $list
        $r.proc = $p; $r.out = $p.StandardOutput.ReadToEndAsync(); $r.err = $p.StandardError.ReadToEndAsync()
        $r.began = Get-Date; $r.apply = [bool]$Apply; $r.again = $false
        $r.state = $(if ($Apply) { 'writing' } else { 'asking' })
    } catch { $r.proc = $null; $r.state = 'failed'; $r.why = $_.Exception.Message }
    # (For a picture it is waited for here: no window's timer takes it. The card is drawn by
    # whoever asked, not from in here: this may be in the middle of drawing it.)
    if ($Shot -and $r.proc) { [void]$r.proc.WaitForExit(30000); [void]$r.out.Wait(5000); [void]$r.err.Wait(5000); Step-Recommend -Quiet }
}
# Palmline's printed proposal, read by the shape of its lines (see above).
function Read-Recommend([string]$text) {
    $a = @{ hardware = ''; settings = ''; found = $false; lines = @(); advice = @(); adviceHead = ''; read = $false; written = -1; writtenTo = '' }
    $last = $null; $head = ''
    foreach ($l in ($text -split "`r?`n")) {
        if ($l -match '^this PC\s{2,}(\S.*)$') { $a.hardware = $matches[1].Trim(); $a.read = $true; $last = $null; continue }
        if ($l -match '^settings\s{2,}(\S.*)$') {
            $v = $matches[1].Trim(); $a.read = $true; $last = $null
            if ($v -match '^not found\b') { $a.found = $false } else { $a.found = $true; $a.settings = $v }
            continue
        }
        if ($l -match '^ {2}- (\S.*)$') { if (-not $a.advice.Count) { $a.adviceHead = $head }; $a.advice += $matches[1].Trim(); $last = $null; continue }
        if ($l -match '^ {2}([A-Za-z0-9_.]+) : (.*?) -> (.*)$') { $last = @{ key = $matches[1]; from = $matches[2].Trim(); to = $matches[3].Trim(); why = ''; source = '' }; $a.lines += $last; continue }
        if ($last -and $l -match '^ {4,}(\S.*)$') {
            $t = $matches[1].Trim()
            if ($t -match '^\[(.*)\]$') { $last.source = $matches[1] }
            elseif ($t -match '^\(.*\)$') { }
            elseif ($last.why) { $last.why += ' ' + $t } else { $last.why = $t }
            continue
        }
        if ($l -match '^(\d+) written to (.+?) and the menu') { $a.written = [int]$matches[1]; $a.writtenTo = $matches[2]; $a.read = $true; continue }
        if ($l -match '^(Recommended \(|Nothing to change)') { $a.read = $true; $last = $null; continue }
        # (Another line at the left edge: a fact of the head (a name, two spaces, its value), the
        # closing note, or the heading of the advice that follows.)
        if ($l -match '^\S') { $last = $null; if ($l -notmatch '^\S+( \S+)?\s{2,}' -and $l -notmatch '^Nothing was changed') { $head = $l.Trim() } }
    }
    $a
}
# (Each look of the window's timer, through Step-Pc. -Quiet: the card is not drawn anew.)
function Step-Recommend([switch]$Quiet) {
    $r = $script:rec; $p = $r.proc
    if (-not $p) { return }
    if (-not $p.HasExited) {
        if (((Get-Date) - $r.began).TotalSeconds -lt 60) { return }
        try { $p.Kill() } catch { }
        $r.proc = $null; $r.state = 'failed'; $r.why = T 'recNoAnswer' @(60); try { $p.Dispose() } catch { }
        if ($r.apply) { Say (T 'recApplyFailed' @($r.why)) }
        if (-not $Quiet) { Show-Pc }; return
    }
    if (-not ($r.out.IsCompleted -and $r.err.IsCompleted)) { return }
    $p.WaitForExit()
    $code = $p.ExitCode; $out = "$($r.out.Result)"; $err = "$($r.err.Result)"
    $r.proc = $null; try { $p.Dispose() } catch { }
    $a = Read-Recommend $out
    # (What went wrong, as the program says it: its last line that begins with "Error:".)
    $said = @($err -split "`r?`n" | Where-Object { $_ -match '^Error:\s*(.+)$' } | ForEach-Object { $_ -replace '^Error:\s*', '' }) | Select-Object -Last 1
    if ($r.apply) {
        if ($code -eq 0 -and $a.written -ge 0) {
            $done = @($r.answer.lines | ForEach-Object { "$(Get-RecLabel $_.key) $(Format-RecValue $_.to)" }) -join ', '
            Say (T 'recApplied' @($a.written, $a.writtenTo))
            # (What the launcher's own start passes of it follows: the PLAY tab's choices are set to
            # the lines written, so that the next start passes them and not its own: Use-RecPlan.)
            $also = Use-RecPlan (Get-RecPlan $r.answer.lines)
            if ($also.Count) { Say (T 'recAlso' @($also -join ', ')) }
            Add-History 'pc' 'hPcApplied' @("Palmline: $done$(if ($also.Count) { ' · ' + (T 'recPlayTab' @($also -join ', ')) })")
        } else {
            Say (T 'recApplyFailed' @($(if ($said) { $said } else { T 'recExit' @($code) })))
        }
        # (What is set now, asked anew.)
        $r.state = ''; Start-Recommend -Again
        if (-not $Quiet) { Show-Pc }; return
    }
    if ($code -ne 0 -or -not $a.read) { $r.state = 'failed'; $r.why = $(if ($said) { $said } elseif ($code -ne 0) { T 'recExit' @($code) } else { T 'recUnread' }); $r.answer = $null }
    else { $r.state = 'done'; $r.answer = $a }
    if ($r.again -or $r.key -ne (Get-RecKey)) { Start-Recommend -Again }
    # (A click that came while Palmline was being asked (-Run): carried out on its answer.)
    elseif ($r.applyAfter) {
        $r.applyAfter = $false
        if ($a.read -and $a.found -and $a.lines.Count) { Start-Recommend -Apply; Say (T 'recWriting') }
    }
    if (-not $Quiet) { Show-Pc }
}
# A key of Palmline's (`upscaler_mode`) by its name in the launcher's words, else as it is.
function Get-RecLabel($key) { $t = $script:texts[$config.language]["recKey_$key"]; if ($t) { $t } else { "$key" } }
# A value as the card shows it.
function Format-RecValue($value) {
    switch ("$value") { 'default' { T 'recDefault' } 'series-s' { 'Xbox Series S' } 'series-x' { 'Xbox Series X' } default { "$value" -replace '^(\d+)x(\d+)$', '$1×$2' } }
}
# What the launcher's own start passes of the options Palmline proposes goes before settings.ini
# (Palmline: "a variable or launcher option that sets the same thing still goes first"). So the
# lines are said to the launcher's choices too, by the variables a start passes them by: the
# launcher takes them by those names as it takes back what Palmline's menu changed in the start
# file (Use-StartChanges, launcher-startfile.ps1). The option of Palmline's `run` for the budgets,
# which the launcher passes only where it is typed among the fork's own start options.
$script:recVars = @{ console = 'PALMLINE_CONSOLE'; resolution = 'PALMLINE_RESOLUTION'; upscaler_mode = 'PALMLINE_UPSCALER_SCALE'; frame_generation = 'PALMLINE_FRAME_GENERATION'; texture_detail = 'PALMLINE_TEXTURE_DETAIL' }
$script:recFlags = @{ stream_budget = '--stream-budget'; card_budget = '--card-budget' }
# The fork's own start options that set what line `$key` proposes, as they are typed ('' none): a
# switch (NAME = value, in "All options" or the switches), or an option of its command (in "All
# options" or the arguments typed). These go after everything the launcher sets, so it cannot follow.
function Get-RecTyped($key) {
    $kin = if ($script:kin) { "$($script:kin)" } else { 'PALMLINE' }
    $names = @(); if ($script:recVars[$key]) { $names += $script:recVars[$key] -replace '^PALMLINE_', "$($kin)_" }
    $sw = try { Get-Switches } catch { @{} }
    foreach ($n in $names) { if ($sw.Contains($n)) { return "$n = $($sw[$n])" } }
    # (The upscaler typed off: the mode and frame generation need one.)
    $n = "$($kin)_UPSCALER"
    if ($key -in 'upscaler_mode', 'frame_generation' -and $sw.Contains($n) -and "$($sw[$n])".Trim() -in 'off', '0', '') { return "$n = $($sw[$n])" }
    $flag = $script:recFlags[$key]
    if (-not $flag) { return '' }
    $opts = try { ConvertTo-Table $script:fork.options } catch { @{} }
    if ($opts -and "$($opts["cli:$flag"])".Trim()) { return "$flag $("$($opts["cli:$flag"])".Trim())" }
    $typed = @(try { Split-Arguments "$($script:fork.args)" } catch { })
    for ($i = 0; $i -lt $typed.Count; $i++) {
        if ("$($typed[$i])" -eq $flag) { return "$flag $(if ($i + 1 -lt $typed.Count) { $typed[$i + 1] })".Trim() }
        if ("$($typed[$i])" -like "$flag=*") { return "$($typed[$i])" }
    }
    ''
}
# What following Palmline's lines comes to in the launcher's choices: by line, what the PLAY tab
# then shows differently (`notes.<key>.also`, its words) or why the launcher cannot follow
# (`notes.<key>.why`), and the variables with their values to take (`sw`, `changed`). Nothing is
# set here: the choices are worked on a copy. A size the launcher does not offer is taken as none
# of its own, so that the file's counts. The mode and frame generation need one of the runtime's
# upscalers: where none is chosen or the one chosen cannot run here, the first that can, by the
# card's maker (DLSS on NVIDIA, XeSS on Intel, else FSR).
function Get-RecPlan($lines) {
    $p = @{ sw = [ordered]@{}; changed = @(); notes = @{}; order = @() }
    $follow = ((-not $script:kin) -or "$($script:kin)" -eq 'PALMLINE') -and [bool](Get-Command Use-StartChanges -ErrorAction SilentlyContinue)
    $copy = @{}; foreach ($k in @($config.Keys)) { $copy[$k] = $config[$k] }
    $fit = { $was = $config.windowMax; $config.windowMax = 'screen'; try { (Get-Plan).window } finally { $config.windowMax = $was } }
    $take = {
        param($n, $var, $value, $there)
        $sw = [ordered]@{}; if ($there) { $sw[$var] = $value }
        $r = Use-StartChanges $copy $sw @($var) $fit
        if ($there) { $p.sw[$var] = $value }
        $p.changed += $var
        foreach ($t in $r.taken) { $n.also += "$(T "startName_$var") $(if ($t.there) { Format-RecValue $t.value } elseif ($var -eq 'PALMLINE_RESOLUTION' -and $value -ne 'default') { T 'recSizeFile' @((Format-RecValue $value)) } else { T 'recDefault' })" }
    }
    $needs = ''
    # (The console first: the output size is measured by it.)
    foreach ($l in @(@($lines | Where-Object { $_.key -eq 'console' }) + @($lines | Where-Object { $_.key -ne 'console' }))) {
        $n = @{ also = @(); why = '' }; $p.notes[$l.key] = $n; $p.order += $l.key
        $to = "$($l.to)".Trim()
        $typed = Get-RecTyped $l.key
        if ($typed) { $n.why = T 'recTyped' @($typed); continue }
        if (-not $follow) { continue }
        switch ("$($l.key)") {
            'console' { if ($script:verbHas.console -or $script:verbHas.consoleX) { & $take $n 'PALMLINE_CONSOLE' $to $true } }
            'resolution' { if (Test-Row 'output') { & $take $n 'PALMLINE_RESOLUTION' $to ($to -in $modes) } }
            'upscaler_mode' { if (Test-Row 'dlss') { & $take $n 'PALMLINE_UPSCALER_SCALE' $to ($to -ne 'default'); if ($to -ne 'default' -and -not $needs) { $needs = $l.key } } }
            'frame_generation' { if (Test-Row 'frameGen') { & $take $n 'PALMLINE_FRAME_GENERATION' $to ($to -ne 'default'); if ($to -notin 'default', 'off' -and -not $needs) { $needs = $l.key } } }
        }
    }
    if ($needs -and (Test-Row 'hostUpscaler')) {
        $has = Get-UpscaleHas
        if (-not ("$($copy.hostUpscaler)" -and -not (Get-UpscaleWhy $has 'host' "$($copy.hostUpscaler)"))) {
            $maker = try { Get-CardMaker (Get-CardInUse) } catch { '' }
            $order = if ($maker -eq 'nvidia') { 'dlss', 'fsr', 'dittosr', 'xess' } elseif ($maker -eq 'intel') { 'xess', 'fsr', 'dittosr' } else { 'fsr', 'dittosr', 'xess' }
            $pick = @($order | Where-Object { ($_ -ne 'xess' -or $script:kinXess -or $script:palmline) -and -not (Get-UpscaleWhy $has 'host' $_) }) | Select-Object -First 1
            $n = $p.notes[$needs]
            if ($pick) { $was = $n.also; $n.also = @(); & $take $n 'PALMLINE_UPSCALER' $pick $true; $n.also = @($n.also | ForEach-Object { "$(T 'startName_PALMLINE_UPSCALER') $(Get-Label 'hostUpscaler' $pick)" }) + @($was) }
            else { $n.why = T 'recNoUpscaler' @([IO.Path]::GetFileName("$($script:victory)")) }
        }
    }
    $p
}
# The plan taken into the launcher's choices (after Palmline wrote the lines), the PLAY tab shown
# anew and kept. Back: what it shows differently now, in its words.
function Use-RecPlan($plan) {
    $also = @(foreach ($k in @($plan.order)) { $plan.notes[$k].also })
    if (-not @($plan.changed).Count) { return @() }
    if ($ui.Exe) { Read-Form }
    $fit = { $was = $config.windowMax; $config.windowMax = 'screen'; try { (Get-Plan).window } finally { $config.windowMax = $was } }
    $r = Use-StartChanges $config $plan.sw @($plan.changed) $fit
    if ($r.taken.Count -and $ui.Exe) { Show-StartSettings }
    Save-Config
    @($also | Where-Object { $_ })
}
# The card's part of it}
# The card's part of it, at its top: Palmline's lines, each with why and its source, what the
# launcher's start does to it, the advice, the file. Whether the button writes anything: returned.
function Show-Recommend($panel) {
    $r = $script:rec
    $put = { param($text, $size = 12, $opacity = 0.9, $colour = $null, $below = 6, [switch]$Bold) $t = New-Text $text $size $opacity $colour -Wrap -Bold:$Bold; $t.Margin = New-Edge 0 0 0 $below; [void]$panel.Children.Add($t) }
    & $put (T 'recHead') 15 1 '#ffb27a' 8 -Bold
    $program = "$($script:victory)"
    switch ($r.state) {
        'missing' { & $put (T 'recMissing') 12 0.95 '#ffd166' 12; return $false }
        'old' { & $put (T 'recOld' @($program)) 12 0.95 '#ffd166' 12; return $false }
        'noHelp' { & $put (T 'recNoHelp' @($program)) 12 0.95 '#ffd166' 12; return $false }
        'failed' { & $put (T 'recFailed' @($r.why)) 12 0.95 '#ffd166' 12; return $false }
        'writing' { & $put (T 'recWriting') 12 0.8 $null 12; return $false }
        'done' { }
        default { & $put (T 'recAsking') 12 0.8 $null 12; return $false }
    }
    $a = $r.answer
    if ($a.hardware) { & $put (T 'recSees' @($a.hardware)) 11 0.6 $null 8 }
    $plan = Get-RecPlan $a.lines
    if (-not $a.lines.Count) { & $put (T 'recNothing') 12.5 1 '#9df0c0' 10 }
    foreach ($l in $a.lines) {
        $from = $l.from
        # (The console as the launcher names it at its start, where it does.)
        if ($l.key -eq 'console' -and ($script:verbHas.console -or $script:verbHas.consoleX)) { $from = $(if ($config.profile -eq 's') { 'series-s' } else { 'series-x' }) }
        $n = $plan.notes[$l.key]
        & $put (T 'recLine' @((Get-RecLabel $l.key), (Format-RecValue $from), (Format-RecValue $l.to))) 13 1 $null 2 -Bold
        if ($l.why) { & $put $l.why 11.5 0.85 $null 2 }
        # (What "Apply the recommendation" also sets on the PLAY tab, and why the launcher cannot follow.)
        if ($n -and @($n.also).Count) { & $put (T 'recAlso' @((@($n.also) -join ', '))) 11.5 0.9 '#9df0c0' 2 }
        if ($n -and $n.why) { & $put $n.why 11.5 0.95 '#ffd166' 2 }
        if ($l.source) { & $put (T 'recSource' @($l.source)) 10.5 0.5 $null 2 }
        $panel.Children[$panel.Children.Count - 1].Margin = New-Edge 0 0 0 10
    }
    if ($a.advice.Count) {
        if ($a.adviceHead) { & $put $a.adviceHead 12 0.95 $null 4 -Bold }
        foreach ($x in $a.advice) { & $put "•  $x" 11.5 0.85 $null 4 }
        $panel.Children[$panel.Children.Count - 1].Margin = New-Edge 0 0 0 10
    }
    if (-not $a.found) { & $put (T 'recNoFile') 11.5 0.95 '#ffd166' 6 }
    else { & $put (T 'recFile' @($a.settings)) 10.5 0.55 $null 4 }
    $can = $a.found -and $a.lines.Count -gt 0
    if ($can) { & $put (T 'recOnClick') 10.5 0.55 $null 12 }
    $can
}

# ---- Resizable BAR: whether the processor reaches a card's memory as a whole ----
# What the check read of it (`barDevices`: the display adapters Windows has, each with the sizes
# of the memory ranges given to it; `barAdapters`: what Direct3D said of each card; and why
# either list could not be had), put with the cards it is of and then dropped from `$pc`. A card
# gets `bar` (its largest range in bytes; 0: none read, and `barWhy` says why: 'noDevice',
# 'noRanges', 'failed:<what>'), `uma` and `upload` ('yes', 'no', or '' with `uploadWhy`:
# 'noAdapter', 'noDll', 'noDevice:<number>', 'tooOld:<number>', 'failed:<what>').
function Add-BarFacts($pc) {
    $devices = @($pc.barDevices | Where-Object { $null -ne $_ } | ForEach-Object { ConvertTo-Table $_ })
    $adapters = @($pc.barAdapters | Where-Object { $null -ne $_ } | ForEach-Object { ConvertTo-Table $_ })
    $devicesWhy = "$($pc.barDevicesWhy)"; $adaptersWhy = "$($pc.barAdaptersWhy)"
    foreach ($name in 'barDevices', 'barDevicesWhy', 'barAdapters', 'barAdaptersWhy') { $pc.Remove($name) }
    foreach ($card in @($pc.cards)) {
        $card.bar = 0.0; $card.barWhy = ''; $card.uma = ''; $card.upload = ''; $card.uploadWhy = ''
        # Its device: the one whose driver is the card's entry in the registry; of a card read
        # without that entry, the first of its name. Each device is one card's.
        $device = $null
        foreach ($d in $devices) {
            if ($d.taken) { continue }
            $is = if ("$($card.key)") { "$($d.driver)".EndsWith("\$($card.key)", [StringComparison]::OrdinalIgnoreCase) } else { "$($d.name)" -eq "$($card.name)" }
            if ($is) { $device = $d; $d.taken = $true; break }
        }
        if ($devicesWhy) { $card.barWhy = "failed:$devicesWhy" }
        elseif (-not $device) { $card.barWhy = 'noDevice' }
        else {
            $ranges = @($device.ranges | Where-Object { $null -ne $_ } | ForEach-Object { [double]$_ })
            if ($ranges.Count) { $card.bar = [double]($ranges | Measure-Object -Maximum).Maximum }
            elseif ("$($device.why)") { $card.barWhy = "failed:$($device.why)" }
            else { $card.barWhy = 'noRanges' }
        }
        # What Direct3D said of it: the card of the device's maker and model (the numbers in the
        # device's name); without a device, the first of the card's name.
        $adapter = $null
        $numbers = if ($device -and "$($device.id)" -match 'VEN_([0-9A-Fa-f]{4})&DEV_([0-9A-Fa-f]{4})') { @([Convert]::ToInt32($matches[1], 16), [Convert]::ToInt32($matches[2], 16)) } else { $null }
        foreach ($a in $adapters) {
            if ($a.taken) { continue }
            $is = if ($numbers) { [int]$a.vendor -eq $numbers[0] -and [int]$a.device -eq $numbers[1] } else { "$($a.name)" -eq "$($card.name)" }
            if ($is) { $adapter = $a; $a.taken = $true; break }
        }
        if ($adaptersWhy) { $card.uploadWhy = "failed:$adaptersWhy" }
        elseif (-not $adapter) { $card.uploadWhy = 'noAdapter' }
        else {
            if ("$($adapter.uma)" -in 'yes', 'no') { $card.uma = "$($adapter.uma)" }
            if ("$($adapter.upload)" -in 'yes', 'no') { $card.upload = "$($adapter.upload)" }
            else { $card.uploadWhy = $(if ("$($adapter.why)") { "$($adapter.why)" } else { 'failed:?' }) }
        }
    }
}
# What a card's largest memory range (`$largest`, bytes) says beside the card's own memory
# (`$memory`, bytes; 0: not known). Without Resizable BAR a card gets a window of 256 MiB (it has
# to fit below 4 GB), whatever its memory. With it the window is a power of two that holds the
# memory: 4 GiB for 4 GB, 8 for 8, 16 for 12 and 16, 32 for 24 and 32. So:
#   'on'    a range of at least half the card's memory (half, since the driver's figure for the
#           memory may lie a little above the round one), or one of 8 GiB and more;
#   'off'   otherwise one of 256 MiB or less;
#   'part'  otherwise: more than 256 MiB, and less than half the memory and than 8 GiB (a
#           mainboard that limits the size). With the memory not known that is 'on'.
function Get-BarKind($largest, $memory) {
    $largest = [double]$largest; $memory = [double]$memory
    if ($largest -ge 8GB -or ($memory -gt 0 -and $largest -ge $memory / 2)) { return 'on' }
    if ($largest -le 256MB) { return 'off' }
    if ($memory -le 0) { return 'on' }
    'part'
}
# A reason as it is kept with a card ('noDevice', 'failed:<what>'...), said.
function Get-BarWhy($code) {
    $name, $more = "$code" -split ':', 2
    if ($name -eq 'noDevice' -and "$more") { $name = 'noDevice12' }
    if ($name -notin 'old', 'noCard', 'noDevice', 'noRanges', 'noAdapter', 'noDll', 'noDevice12', 'tooOld') { $name = 'failed'; if (-not "$more") { $more = "$code" } }
    T "barWhy_$name" @("$more")
}
# The card the PC check's advice and checks are about, the one the runtime uses: the one chosen for
# it, else the strongest (the first of VIctoryLauncher.Gpu's order the check found), else the one
# with the most memory.
function Get-PcCard($pc) {
    if (-not $pc) { return $null }
    $cards = @($pc.cards)
    if ("$($config.adapter)".Trim()) { foreach ($c in $cards) { if ("$($c.name)".Trim() -eq "$($config.adapter)".Trim()) { return $c } } }
    foreach ($g in @($script:gpuCards)) { foreach ($c in $cards) { if ("$($c.name)".Trim() -eq "$($g.Name)".Trim()) { return $c } } }
    $cards | Sort-Object { -[double]$_.memory } | Select-Object -First 1
}
# After the card chosen changed: the window's head names it, and the PC check's advice is of it.
function Update-CardInUse {
    if ($ui -and $ui.Sub) { $ui.Sub.Text = T 'sub' @(Get-CardInUse) }
    if ($script:pc) { $script:pc.card = Get-PcCard $script:pc }
}
# The card the question is about: the one chosen for the runtime, else the strongest, which a
# runtime takes by itself.
function Get-BarCard($pc) {
    if (-not $pc) { return $null }
    if ("$($config.adapter)") { foreach ($c in @($pc.cards)) { if ("$($c.name)" -eq "$($config.adapter)") { return $c } } }
    $pc.card
}
# What is known of one card. `bar`: 'on', 'off', 'part' or 'unknown' (as Get-BarKind reads its
# largest range, `size`), `upload`: 'yes', 'no' or 'unknown' (Direct3D's answer); both 'none' for
# a card whose memory is the computer's own, where the question does not arise. `barWhy` and
# `uploadWhy`: why one is not known, as a text. `verdict`, what it comes to for a fork that wants
# the card's memory written directly, which is Direct3D's to offer: 'ok', 'off', 'part',
# 'unknown' (of the range, where Direct3D does not say yes), 'd3dNo' and 'd3dUnknown' (the range
# is there, Direct3D's part is not, or is not known); `why`: the reason that goes with it.
function Get-BarState($card) {
    $s = @{ bar = 'unknown'; upload = 'unknown'; barWhy = ''; uploadWhy = ''; size = 0.0; verdict = ''; why = '' }
    if (-not $card) { $s.barWhy = Get-BarWhy 'noCard'; $s.uploadWhy = $s.barWhy }
    elseif (-not $card.ContainsKey('bar')) { $s.barWhy = Get-BarWhy 'old'; $s.uploadWhy = $s.barWhy }
    elseif ("$($card.uma)" -eq 'yes') { $s.bar = 'none'; $s.upload = 'none' }
    else {
        if ([double]$card.bar -gt 0) { $s.size = [double]$card.bar; $s.bar = Get-BarKind $s.size $card.memory }
        else { $s.barWhy = Get-BarWhy $(if ("$($card.barWhy)") { "$($card.barWhy)" } else { 'noRanges' }) }
        if ("$($card.upload)" -in 'yes', 'no') { $s.upload = "$($card.upload)" }
        else { $s.uploadWhy = Get-BarWhy $(if ("$($card.uploadWhy)") { "$($card.uploadWhy)" } else { 'failed:?' }) }
    }
    if ($s.bar -eq 'none' -or $s.upload -eq 'yes') { $s.verdict = 'ok' }
    elseif ($s.bar -ne 'on') { $s.verdict = $s.bar; if ($s.bar -eq 'unknown') { $s.why = $s.barWhy } }
    elseif ($s.upload -eq 'no') { $s.verdict = 'd3dNo' }
    else { $s.verdict = 'd3dUnknown'; $s.why = $s.uploadWhy }
    $s
}
# A size as the tab says one: whole GB from 1 GiB, else MB.
function Format-BarSize($bytes) { if ([double]$bytes -ge 1GB) { T 'pcGb' @([math]::Round([double]$bytes / 1GB)) } else { T 'barMb' @([math]::Round([double]$bytes / 1MB)) } }
# How it is turned on, for what was found: the steps in the mainboard's setup and after it where
# the range is not there or not known; where only Direct3D's part is missing, or the range is a
# small one, what that takes. Only said: the launcher has nothing that changes any of it.
function Get-BarSteps($verdict, $card) {
    if ($verdict -eq 'part') { return T 'barStepsPart' }
    if ($verdict -in 'd3dNo', 'd3dUnknown') { return T 'barStepsD3d' }
    $steps = @((T 'barStep1'), (T 'barStep2'))
    if ("$($card.name)" -match 'RTX\s*30\d\d') { $steps += T 'barStep30' }
    $steps += T 'barStepWindows'
    $lines = @((T 'barStepsHead'))
    for ($i = 0; $i -lt $steps.Count; $i++) { $lines += "$($i + 1). $($steps[$i])" }
    ($lines + @((T 'barStepsFoot'))) -join "`n"
}
# The tab's row of it, for the card the runtime takes: `has` (the two answers), `mark`, `note`
# (the size of the range or why it is not known, what it is for, and the other cards in short),
# and `need`: where it is not as a fork wants it, the texts of the note that says so, what it is
# needed for and how it is turned on (none where all is well).
function Get-BarSaid($pc) {
    $card = Get-BarCard $pc; $s = Get-BarState $card
    $word = { param($state) switch ($state.bar) { 'on' { T 'barOn' } 'off' { T 'barOff' } 'part' { T 'barPart' } 'none' { T 'barOwn' } default { T 'barUnknown' } } }
    $said = @{ state = $s; mark = $(if ($s.verdict -eq 'ok') { '✓' } else { '!' }); has = ''; note = ''; need = @() }
    $notes = @()
    if ($s.bar -eq 'none') { $said.has = T 'barNone'; $notes += T 'barNoneNote' }
    else {
        $said.has = T 'barSaid' @((& $word $s), $(switch ($s.upload) { 'yes' { T 'barYes' } 'no' { T 'barNo' } default { T 'barUnknown' } }))
        if ($s.bar -eq 'unknown' -and $s.upload -eq 'unknown' -and $s.barWhy -eq $s.uploadWhy) { $notes += T 'barNothingKnown' @($s.barWhy) }
        else {
            if ($s.size) { $notes += T 'barRange' @((Format-BarSize $s.size)) } else { $notes += T 'barNotKnown' @($s.barWhy) }
            if ($s.upload -eq 'unknown') { $notes += T 'barD3dNotKnown' @($s.uploadWhy) }
        }
        if ($s.verdict -eq 'ok') { $notes += T 'barFor' }
    }
    # (The other cards, each once by its name.)
    $others = @(); $seen = @{}
    if ($card) { $seen["$($card.name)"] = $true }
    foreach ($c in @($pc.cards)) {
        if (-not $c -or $seen["$($c.name)"]) { continue }
        $seen["$($c.name)"] = $true; $others += T 'barOtherOne' @("$($c.name)", (& $word (Get-BarState $c)))
    }
    if ($others.Count) { $notes += T 'barOthers' @($others -join '; ') }
    $said.note = $notes -join ' '
    if ($s.verdict -ne 'ok') {
        $lead = T "barLead_$($s.verdict)" @($(if ($s.verdict -eq 'part') { Format-BarSize $s.size } else { $s.why }))
        $said.need = @("$lead $(T 'barNeed')", (Get-BarSteps $s.verdict $card))
    }
    $said
}
# For the first steps: one line where the last PC check found Resizable BAR not as a fork wants
# it, or could not find out; nothing where all is well, and nothing before the first check.
function Get-BarBrief {
    $pc = Get-PcFacts
    if (-not $pc) { return '' }
    $s = Get-BarState (Get-BarCard $pc)
    if ($s.verdict -eq 'ok') { return '' }
    T 'barBrief' @((T "barShort_$($s.verdict)" @($s.why)))
}
# Before a start: one line where the fork about to be started names a need for Resizable BAR in
# the launcher's list (`needs` with "rebar", launcher-forks.ps1) and the PC check found it not as
# such a fork wants it, could not find out, or was never made; nothing otherwise. Whether a fork
# needs it is only ever taken from that list: no program says so of itself in a way that could be
# relied on. The line is only said: the start goes on whatever it is.
function Get-BarStartLine {
    $known = Get-KnownOf $script:fork
    if (-not $known -or @($known.needs) -notcontains 'rebar') { return '' }
    $pc = Get-PcFacts
    if (-not $pc) { return "⚠ $(T 'barStart' @((T 'barShort_unchecked')))" }
    $s = Get-BarState (Get-BarCard $pc)
    if ($s.verdict -eq 'ok') { return '' }
    "⚠ $(T 'barStart' @((T "barShort_$($s.verdict)" @($s.why))))"
}
# For a picture or a test (-Poke rebar=<what>, after tab=pc): the card the runtime takes, as the
# check would have found it. `off`: the ranges of a card without Resizable BAR (256 MiB the
# largest), and Direct3D's no; `on`: a range that holds its memory, and Direct3D's yes; `part`: a
# range of 1 GiB; `d3d`: the range there, Direct3D's no; `unknown`: both questions failed; `own`:
# a card whose memory is the computer's. Put with the card as the check's own findings are.
function Set-BarStandIn($what) {
    $card = Get-BarCard $script:pc
    if (-not $card) { return }
    if ($what -notin 'on', 'off', 'part', 'd3d', 'unknown', 'own') { throw '-Poke: rebar is on, off, part, d3d, unknown or own' }
    $whole = [math]::Pow(2, [math]::Ceiling([math]::Log([math]::Max([double]$card.memory, 512MB), 2)))
    $largest = switch ($what) { 'off' { 256MB } 'own' { 256MB } 'part' { 1GB } default { $whole } }
    $one = @{ cards = @($card); barDevicesWhy = ''; barAdaptersWhy = ''
        barDevices = @(@{ id = 'PCI\VEN_0000&DEV_0000'; driver = "{4d36e968-e325-11ce-bfc1-08002be10318}\$($card.key)"; name = "$($card.name)"; ranges = @([double]16MB, [double]$largest, [double]32MB); why = '' })
        barAdapters = @(@{ name = "$($card.name)"; vendor = 0; device = 0; uma = $(if ($what -eq 'own') { 'yes' } else { 'no' }); upload = $(if ($what -in 'on', 'own') { 'yes' } else { 'no' }); why = '' }) }
    if ($what -eq 'unknown') { $one.barDevices[0].ranges = @(); $one.barDevices[0].why = 'CM_Get_First_Log_Conf 31'; $one.barAdapters[0].upload = ''; $one.barAdapters[0].why = 'tooOld:0x80070057' }
    Add-BarFacts $one
}

# The file name of the runtime's program in use, as a driver's or Lossless Scaling's profile
# names it: victory.exe where none is chosen yet.
function Get-RuntimeFileName { if ("$($script:victory)") { Split-Path "$($script:victory)" -Leaf } else { 'victory.exe' } }
# ---- The shader caches on the system drive: how large, and NVIDIA's unused files removed ----
# NVIDIA's driver keeps files per program path (the 4 + 11 hex digits of their names; the 11 are the
# path's, as `Find-DriverId` reads them), so every new package folder adds some and the folder only
# grows (91 GB were seen on one PC). Unused: not written for 14 days and not the chosen fork's.
function Get-ShaderCaches {
    $out = @()
    $list = @(
        @{ kind = 'nvidia'; name = 'NVIDIA'; dir = (Join-Path $env:LOCALAPPDATA 'NVIDIA\DXCache') },
        @{ kind = 'amd'; name = 'AMD'; dir = (Join-Path $env:LOCALAPPDATA 'AMD\DxCache') },
        @{ kind = 'windows'; name = 'Direct3D (Windows)'; dir = (Join-Path $env:LOCALAPPDATA 'D3DSCache') })
    foreach ($c in $list) {
        if (-not (Test-Path -LiteralPath $c.dir -PathType Container)) { continue }
        $files = @(Get-ChildItem -LiteralPath $c.dir -File -Recurse -Force -ErrorAction SilentlyContinue)
        $bytes = [long]($files | Measure-Object Length -Sum).Sum
        $old = if ($c.kind -eq 'nvidia') { @(Get-UnusedDriverFiles $files) } else { @() }
        $out += @{ kind = $c.kind; name = $c.name; dir = $c.dir; bytes = $bytes; old = $old; oldBytes = [long]($old | Measure-Object Length -Sum).Sum }
    }
    $out
}
function Get-UnusedDriverFiles($files) {
    $since = (Get-Date).AddDays(-14)
    $own = "$($script:fork.driverCache)"
    @($files | Where-Object { $_.Extension -eq '.nvph' -and $_.LastWriteTime -lt $since -and -not ($own -and $_.Name -match ('^[0-9a-f]{4}' + [regex]::Escape($own))) })
}
function Clear-UnusedDriverFiles {
    $c = @(Get-ShaderCaches | Where-Object { $_.kind -eq 'nvidia' })[0]
    if (-not $c -or -not @($c.old).Count) { return }
    if (-not (Show-Ask (T 'cacheAskTitle') (T 'cacheAsk' @(@($c.old).Count, ($c.oldBytes / 1GB), $c.dir, "`n`n")) (T 'cacheYes') (T 'askNo'))) { return }
    $n = 0; $gone = 0L; $kept = 0
    foreach ($f in $c.old) { try { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop; $n++; $gone += $f.Length } catch { $kept++ } }
    Say (T 'cacheDone' @($n, ($gone / 1GB), $kept))
    Show-Pc
}
# NVIDIA's whole cache, of every program, where it is very full (what is in use stays). Not while a
# runtime runs; the fork's warm-up counts as not made afterwards, as with "Clear driver cache".
function Clear-AllDriverFiles {
    $c = @(Get-ShaderCaches | Where-Object { $_.kind -eq 'nvidia' })[0]
    if (-not $c) { return }
    if (Test-Running) { Say (T 'stillRunning'); return }
    $files = @(Get-ChildItem -LiteralPath $c.dir -File -Recurse -Force -ErrorAction SilentlyContinue)
    if (-not $files.Count) { return }
    if (-not (Show-Ask (T 'cacheAllTitle') (T 'cacheAll' @($files.Count, ($c.bytes / 1GB), $c.dir, "`n`n")) (T 'cacheYes') (T 'askNo'))) { return }
    $n = 0; $gone = 0L; $kept = 0
    foreach ($f in $files) { try { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop; $n++; $gone += $f.Length } catch { $kept++ } }
    Say (T 'cacheDone' @($n, ($gone / 1GB), $kept))
    $script:fork.warmed = 0; Save-Config
    Show-Pc; Show-Ready
}
# ---- NVIDIA's shader heap: a setting of the driver per program, read and set by the runtime ----
# A runtime of Palmline's kind has `nv-profile`: without arguments it says, per program, which of the
# driver's profiles it is in and how large the shader heap is there (it only reads); `--mb 2048` sets
# it, `--remove` takes its own profile away (both as an administrator). The first line that names
# the shader heap is read; a program without the command says no such line, and nothing is shown.
# The answer is kept per program file and its time, so the tab asks once. 512 MiB, the driver's
# default, is shown as fine: a larger value is offered as an experiment (it helped some players
# and not others), never asked for before a start.
function Get-NvHeap {
    $exe = "$($script:victory)"
    if (-not $exe -or -not (Test-Path -LiteralPath $exe -PathType Leaf)) { return $null }
    if ($null -eq $script:nvHeap) { $script:nvHeap = @{} }
    $stamp = try { (Get-Item -LiteralPath $exe).LastWriteTimeUtc.Ticks } catch { 0 }
    $key = "$exe|$stamp"
    if ($script:nvHeap.ContainsKey($key)) { return $script:nvHeap[$key] }
    # (Only a program that has that command is asked: one without it could take the word for something
    # else, or start the game. Its file is read once for the command's words.)
    $has = $false
    try { $text = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($exe)); $has = $text.Contains('nv-profile') -and $text.Contains('shader heap') } catch { }
    $text = $null
    if (-not $has) { $script:nvHeap[$key] = $null; return $null }
    $said = $null
    try {
        $info = New-Object Diagnostics.ProcessStartInfo
        $info.FileName = $exe; $info.Arguments = 'nv-profile'; $info.WorkingDirectory = Split-Path -LiteralPath $exe
        $info.UseShellExecute = $false; $info.CreateNoWindow = $true; $info.RedirectStandardOutput = $true; $info.RedirectStandardError = $true
        $run = [Diagnostics.Process]::Start($info)
        $out = $run.StandardOutput.ReadToEndAsync(); $err = $run.StandardError.ReadToEndAsync()
        if ($run.WaitForExit(8000)) {
            $lines = @("$($out.Result)" -split "`r?`n") + @("$($err.Result)" -split "`r?`n")
            $first = $lines | Where-Object { $_ -match 'shader heap' } | Select-Object -First 1
            $mb = if ("$first" -match 'shader heap (\d+) MiB') { [int]$matches[1] } elseif ("$first" -match 'shader heap not set') { 0 } else { -1 }
            if ($mb -ge 0) { $said = @{ mb = $mb; path = [bool]($lines | Where-Object { $_ -match 'profile made for this path' }) } }
        } else { try { $run.Kill() } catch { } }
    } catch { }
    $script:nvHeap[$key] = $said
    $said
}
# The runtime's own profile taken away (the shader heap back at the driver's default): after the
# question, as an administrator (Windows asks), then read again. Setting it larger is no longer
# offered: with 2048 MiB an RTX 4080 lost the card in every run (2026-12-14), an RTX 4070 crashed
# in the session after it was set (2026-12-16).
function Remove-NvHeap {
    $exe = "$($script:victory)"; if (-not $exe) { return }
    $leaf = Split-Path -Leaf $exe
    $yes = Show-Ask (T 'nvHeapUndoTitle') (T 'nvHeapUndoAsk' @($leaf, "`n`n")) (T 'nvHeapUndoYes') (T 'askNo')
    if (-not $yes) { return }
    try {
        $run = Start-Process -FilePath $exe -ArgumentList 'nv-profile --remove' -WorkingDirectory (Split-Path -LiteralPath $exe) -Verb RunAs -WindowStyle Hidden -Wait -PassThru -ErrorAction Stop
        if ($run.ExitCode -eq 0) { Say (T 'nvHeapDone') } else { Say (T 'nvHeapFailed' @("exit $($run.ExitCode)")) }
    } catch { Say (T 'nvHeapFailed' @($_.Exception.Message)) }
    $script:nvHeap = @{}
    Show-Pc
}
# ---- Windows' time limit for a card that does not answer (TDR) ----
# Windows resets a card whose frame takes longer than TdrDelay seconds (2 where it is not set;
# TdrDdiDelay, 5, for a call into the driver), and the runtime ends with "device removed". A slow
# frame (a world loaded, shaders made) is then a crash, not a stutter. The values are read here
# (reading needs no rights); they are changed only by the button, after the question, by a
# Windows PowerShell started as an administrator (Windows asks): both raised to `$script:tdrRoomy`
# where they are lower, never lowered (as Palmline's own `palmline tdr --delay 10`). Windows takes
# them at its next start. What they were before is kept (`tdrBefore`: each value, or - where none
# was set), and "Take back" puts exactly that back. The button is offered only after a session
# that ended on such a reset (causeTdr, launcher-history.ps1).
$script:tdrKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers'
$script:tdrRoomy = 10
# The values as the registry has them ($null: not set), and those Windows goes by; `low`: one of
# them is under `$script:tdrRoomy`.
function Get-TdrRoom {
    $t = @{ delay = $null; ddi = $null }
    try {
        $p = Get-ItemProperty -LiteralPath $script:tdrKey -ErrorAction Stop
        foreach ($pair in @('delay', 'TdrDelay'), @('ddi', 'TdrDdiDelay')) { $v = $p.PSObject.Properties[$pair[1]]; if ($v -and $v.Value -is [int] -and $v.Value -ge 0) { $t[$pair[0]] = [int]$v.Value } }
    } catch { }
    $t.delayIs = if ($null -ne $t.delay) { $t.delay } else { 2 }
    $t.ddiIs = if ($null -ne $t.ddi) { $t.ddi } else { 5 }
    $t.low = $t.delayIs -lt $script:tdrRoomy -or $t.ddiIs -lt $script:tdrRoomy
    $t
}
function Get-TdrText($room) {
    $one = { param($set, $is) if ($null -ne $set) { T 'tdrValue' @($set) } else { T 'tdrValueDefault' @($is) } }
    T 'tdrSaid' @((& $one $room.delay $room.delayIs), (& $one $room.ddi $room.ddiIs))
}
# Whether one of the last sessions in the history ended on such a reset.
function Test-TdrSeen {
    for ($k = $script:history.Count - 1; $k -ge [math]::Max(0, $script:history.Count - 40); $k--) {
        $h = $script:history[$k]; $v = @($h.values)
        if (($h.key -eq 'hSession' -and $v.Count -gt 12 -and "$($v[12])" -ceq 'causeTdr') -or ($h.key -eq 'hSessionNone' -and $v.Count -gt 4 -and "$($v[4])" -ceq 'causeTdr')) { return $true }
    }
    $false
}
# Raised, or (`$undo`) put back as it was: after the question, as an administrator, then read again.
function Set-Tdr($undo) {
    $room = Get-TdrRoom
    $lines = @()
    if ($undo) {
        if ("$($config.tdrBefore)" -notmatch '^(-|\d{1,6}),(-|\d{1,6})$') { return }
        $was = @($matches[1], $matches[2])
        $said = @($was | ForEach-Object { if ($_ -eq '-') { T 'tdrUnset' } else { T 'tdrValue' @($_) } })
        if (-not (Show-Ask (T 'tdrUndoTitle') (T 'tdrUndoAsk' @($said[0], $said[1], "`n`n")) (T 'tdrUndoYes') (T 'askNo'))) { return }
        foreach ($pair in @('TdrDelay', $was[0]), @('TdrDdiDelay', $was[1])) {
            $lines += if ($pair[1] -eq '-') { "Remove-ItemProperty -LiteralPath `$k -Name $($pair[0]) -ErrorAction SilentlyContinue" } else { "Set-ItemProperty -LiteralPath `$k -Name $($pair[0]) -Value $([int]$pair[1]) -Type DWord" }
        }
    } else {
        if (-not $room.low) { Say (T 'tdrAlready' @((Get-TdrText $room))); Show-Pc; return }
        if (-not (Show-Ask (T 'tdrTitle') (T 'tdrAsk' @((Get-TdrText $room), $script:tdrRoomy, "`n`n")) (T 'tdrYes') (T 'askNo'))) { return }
        if ($room.delayIs -lt $script:tdrRoomy) { $lines += "Set-ItemProperty -LiteralPath `$k -Name TdrDelay -Value $($script:tdrRoomy) -Type DWord" }
        if ($room.ddiIs -lt $script:tdrRoomy) { $lines += "Set-ItemProperty -LiteralPath `$k -Name TdrDdiDelay -Value $($script:tdrRoomy) -Type DWord" }
    }
    # (The command goes to the new PowerShell as -EncodedCommand: no quoting of it can go wrong.)
    $command = "`$ErrorActionPreference = 'Stop'; `$k = '$($script:tdrKey)'; try { $($lines -join '; '); exit 0 } catch { exit 1 }"
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command))
    try {
        $run = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-EncodedCommand', $encoded -Verb RunAs -WindowStyle Hidden -Wait -PassThru -ErrorAction Stop
        if ($run.ExitCode -eq 0) {
            # (What there was before the first raise is kept until it is taken back: a second raise does not replace it.)
            if ($undo) { $config.tdrBefore = '' }
            elseif (-not "$($config.tdrBefore)") { $config.tdrBefore = "$(if ($null -ne $room.delay) { $room.delay } else { '-' }),$(if ($null -ne $room.ddi) { $room.ddi } else { '-' })" }
            Save-Config
            Say (T 'tdrDone' @((Get-TdrText (Get-TdrRoom))))
        } else { Say (T 'tdrFailed' @("exit $($run.ExitCode)")) }
    } catch { Say (T 'tdrFailed' @($_.Exception.Message)) }
    Show-Pc
}
function Show-Pc {
    if ($script:tab -ne 'pc') { return }
    $facts = $ui.PcFacts; $facts.Children.Clear(); $advice = $ui.PcAdvice; $advice.Children.Clear()
    $pc = $script:pc
    $ui.PcAgain.Content = T $(if ($pc) { 'pcAgain' } else { 'pcStart' }); $ui.PcAgain.IsEnabled = -not $script:pcWorking
    $script:pcBar = $null
    if (-not $ui.PcWhen) { $ui.PcWhen = $window.FindName('PcWhen') }
    $ui.PcWhen.Text = ''
    # (For a runtime of Palmline's, its own proposal heads the card, whether or not this PC was
    # checked here: Palmline looks at the PC itself. Its button writes that, and only that.)
    Start-Recommend
    $palmline = $script:rec.state -ne 'none'
    $script:recCan = $false
    if ($palmline) { $script:recCan = [bool](Show-Recommend $advice) }
    if ($script:pcWorking) {
        # How far the check is: what it looks at, and a bar (Step-Pc moves it).
        $what = New-Text (T 'pcWorking') 13 1 $null -Bold; $what.Margin = New-Edge 0 4 0 4
        $stage = New-Text '' 11.5 0.72
        $track = New-Object Windows.Controls.Border; $track.Height = 8; $track.CornerRadius = New-Object Windows.CornerRadius 4; $track.Background = Get-Brush '#2e2038'; $track.Margin = New-Edge 0 8 0 0
        $fill = New-Object Windows.Controls.Border; $fill.CornerRadius = New-Object Windows.CornerRadius 4; $fill.Background = $window.FindResource('Glow'); $fill.HorizontalAlignment = 'Left'; $fill.Width = 0
        $track.Child = $fill
        foreach ($e in $what, $stage, $track) { [void]$facts.Children.Add($e) }
        $script:pcBar = @{ track = $track; fill = $fill; stage = $stage; shown = -1.0 }
        Show-PcProgress
        if (-not $palmline) { [void]$advice.Children.Add((New-Text (T 'adviceNone') 12.5 0.7 $null -Wrap)) }
        $ui.PcApply.IsEnabled = $script:recCan
        return
    }
    if (-not $pc) {
        [void]$facts.Children.Add((New-Text $(if ($script:pcFailed) { T 'pcFailed' @($script:pcFailed) } else { T 'pcNotYet' }) 12.5 0.85 $null -Wrap))
        if (-not $palmline) { [void]$advice.Children.Add((New-Text (T 'adviceNone') 12.5 0.7 $null -Wrap)) }
        $ui.PcApply.IsEnabled = $script:recCan
        return
    }
    # One fact: what it is, what this computer has, and what that means (✓, !, ✗).
    $fact = {
        param($name, $has, $mark, $note)
        $g = New-Object Windows.Controls.Grid; $g.Margin = New-Edge 0 0 0 9
        foreach ($w in 26, 124, 0) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = if ($w) { New-Object Windows.GridLength $w } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($c) }
        $sign = New-Text $mark 15 1 $(switch ($mark) { '✓' { '#7ef0b0' } '✗' { '#ff6a8a' } default { '#ffd166' } }) -Bold; $sign.VerticalAlignment = 'Top'
        $label = New-Text $name 12 0.7; $label.VerticalAlignment = 'Top'; $label.Margin = New-Edge 0 2 0 0
        $text = New-Object Windows.Controls.StackPanel
        [void]$text.Children.Add((New-Text $has 13 1 $null -Bold -Wrap))
        if ($note) { [void]$text.Children.Add((New-Text $note 11.5 0.72 $null -Wrap)) }
        Add-Cell $g 0 $sign; Add-Cell $g 1 $label; Add-Cell $g 2 $text
        [void]$facts.Children.Add($g)
    }
    # (Windows' build as a start reads it, launcher-forks.ps1's Get-WindowsBuild, which -Poke
    # windows=<build> stands in for; the check's own where that could not be read. Below Windows 11
    # 24H2 no start is made: Confirm-WindowsBuild.)
    $build = Get-WindowsBuild; if ($build -le 0) { $build = [int]$pc.build }
    $windows = $pc.x64 -and $build -ge 10240
    $old = $windows -and $build -lt $script:windowsNeeded
    $has = if ($build -eq [int]$pc.build) { $pc.os } else { "$(Get-WindowsLabel) (Build $build)" }
    & $fact (T 'pcWindows') $has $(if (-not $windows -or $old) { '✗' } else { '✓' }) $(if (-not $windows) { T 'badWindows' } elseif ($old) { T 'winOldLine' @((Get-WindowsLabel), $build) } else { T 'okWindows' })
    $cpuNote = @($(if ($pc.avx2) { T 'okAvx2' } else { T 'badAvx2' })) + @($(if ($pc.threads -lt 8) { T 'noteThreads' })) | Where-Object { $_ }
    & $fact (T 'pcCpu') "$($pc.cpu)  ·  $(T 'pcCores' @($pc.cores, $pc.threads))" $(if (-not $pc.avx2) { '✗' } elseif ($pc.threads -lt 8) { '!' } else { '✓' }) ($cpuNote -join ' ')
    & $fact (T 'pcSpeed') $(if ($pc.speed) { T 'pcSpeedSaid' @(100 * [double]$pc.speed / $pcReference.speed) } else { T 'pcMeasuring' }) $(if (-not $pc.speed) { '…' } elseif ($pc.speed / $pcReference.speed -lt 0.6) { '!' } else { '✓' }) ''
    $ram = $pc.ram / 1GB
    & $fact (T 'pcRam') (T 'pcGb' @([math]::Round($ram))) $(if ($ram -ge 31) { '✓' } elseif ($ram -ge 15) { '!' } else { '✗' }) $(if ($ram -ge 31) { T 'okRam' } elseif ($ram -ge 15) { T 'tightRam' } else { T 'badRam' })
    $a = Get-PcAdvice $pc; $script:pcAdvice = $a
    if ($pc.card) {
        $gb = $pc.card.memory / 1GB
        $note = @((T $a.memory)) + @($(if ($pc.card.name -notmatch 'NVIDIA|GeForce|RTX|Quadro') { T 'noteAmd' })) | Where-Object { $_ }
        & $fact (T 'pcCard') "$($pc.card.name)  ·  $(T 'pcVram' @([math]::Round($gb)))$(if ($pc.card.driver) { '  ·  ' + (T 'pcDriver' @($pc.card.driver)) })" $(if ($gb -ge 30) { '✓' } elseif ($gb -ge 22) { '!' } else { '✗' }) ($note -join ' ')
    }
    # What other players with this card got (launcher-perf.ps1): nothing without a server.
    if ($script:perfReads) { try { Add-PerfFacts $fact $pc } catch { } }
    # NVIDIA's shader heap of the runtime's program, where the card is one of NVIDIA's and the runtime
    # can say it (Get-NvHeap), with the button that takes a larger value back. A larger value the
    # driver takes is marked: it lost the card on RTX 40 cards.
    if ($pc.card -and "$($pc.card.name)" -match 'NVIDIA|GeForce|RTX|Quadro') {
        $heap = Get-NvHeap
        if ($heap) {
            $leaf = Split-Path -Leaf "$($script:victory)"
            & $fact (T 'pcNvHeap') $(if ($heap.mb) { T 'nvHeapSet' @($heap.mb) } else { T 'nvHeapDefault' }) $(if ($heap.mb -gt 512 -and -not $heap.path) { '!' } else { '✓' }) $(if ($heap.path) { T 'nvHeapPath' } elseif ($heap.mb -gt 512) { T 'nvHeapOk' @($leaf) } else { T 'nvHeapLow' @($leaf) })
            $buttons = New-Object Windows.Controls.WrapPanel; $buttons.Margin = New-Edge 150 -3 0 10
            if ($heap.mb) {
                $undo = New-Object Windows.Controls.Button; $undo.Style = $window.FindResource('Quiet'); $undo.Content = T 'nvHeapUndo'
                $undo.Add_Click({ Remove-NvHeap }); [void]$buttons.Children.Add($undo)
            }
            if ($buttons.Children.Count) { [void]$facts.Children.Add($buttons) }
        }
    }
    # Windows' time limit for a card (Get-TdrRoom), on every card: where a session ended on it, or
    # where the launcher changed it; with the button that raises it and the one that takes it back.
    $tdrSeen = Test-TdrSeen
    if ($tdrSeen -or "$($config.tdrBefore)") {
        $room = Get-TdrRoom
        & $fact (T 'pcTdr') (Get-TdrText $room) $(if ($room.low -and $tdrSeen) { '!' } else { '✓' }) $(if (-not $room.low) { T 'tdrOk' } elseif ($tdrSeen) { T 'tdrLow' @($script:tdrRoomy) } else { T 'tdrPlain' })
        $buttons = New-Object Windows.Controls.WrapPanel; $buttons.Margin = New-Edge 150 -3 0 10
        if ($room.low -and $tdrSeen) {
            $set = New-Object Windows.Controls.Button; $set.Style = $window.FindResource('Quiet'); $set.Content = T 'tdrButton' @($script:tdrRoomy); $set.Margin = New-Edge 0 0 6 0
            $set.ToolTip = New-Tip (T 'tdrNote' @((Get-TdrText $room)))
            $set.Add_Click({ Set-Tdr $false }); [void]$buttons.Children.Add($set)
        }
        if ("$($config.tdrBefore)") {
            $undo = New-Object Windows.Controls.Button; $undo.Style = $window.FindResource('Quiet'); $undo.Content = T 'tdrUndo'
            $undo.Add_Click({ Set-Tdr $true }); [void]$buttons.Children.Add($undo)
        }
        if ($buttons.Children.Count) { [void]$facts.Children.Add($buttons) }
    }
    # Which card the runtime uses, where there is more than one to choose from.
    if (@($pc.cards).Count -gt 1 -and $script:victory) {
        $g = New-Object Windows.Controls.Grid; $g.Margin = New-Edge 0 0 0 9
        foreach ($w in 26, 124, 0) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = if ($w) { New-Object Windows.GridLength $w } else { New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star) }; $g.ColumnDefinitions.Add($c) }
        $label = New-Text (T 'cardPick') 12 0.7; $label.VerticalAlignment = 'Top'; $label.Margin = New-Edge 0 6 0 0
        $side = New-Object Windows.Controls.StackPanel
        $switch = Get-AdapterSwitch
        if ($switch) {
            $wrap = New-Object Windows.Controls.WrapPanel
            foreach ($name in @('') + @($pc.cards | ForEach-Object { "$($_.name)" } | Select-Object -Unique)) {
                $chip = New-Object Windows.Controls.RadioButton
                $chip.Style = $window.FindResource('Chip'); $chip.GroupName = 'card'; $chip.Tag = $name; $chip.Content = $(if ($name) { $name } else { T 'cardAuto' })
                $chip.IsChecked = ("$($config.adapter)" -eq $name); $chip.ToolTip = T 'cardSay' @(Get-SwitchName $switch)
                $chip.Add_Click({ param($from, $e) $config.adapter = "$($from.Tag)"; Update-CardInUse; Update-Form; Save-Config; [void]$window.Dispatcher.BeginInvoke([Action] { Show-Pc }, [Windows.Threading.DispatcherPriority]::Background) })
                [void]$wrap.Children.Add($chip)
            }
            [void]$side.Children.Add($wrap)
            # (Shown as a list: the names of cards are long. The chips stay what is chosen: Add-ChipDrop.)
            $null = Add-ChipDrop $wrap
        } else {
            # (Why it is only this button is said when the mouse is over it: the tab has no room to spare.)
            $open = New-Object Windows.Controls.Button
            $open.Style = $window.FindResource('Quiet'); $open.Content = T 'cardOpen'; $open.HorizontalAlignment = 'Left'; $open.Margin = New-Edge 0 0 0 0; $open.ToolTip = T 'cardNoSwitch'
            $open.Add_Click({ try { Start-Process 'ms-settings:display-advancedgraphics' } catch { Say "! $($_.Exception.Message)" } })
            [void]$side.Children.Add($open)
        }
        Add-Cell $g 1 $label; Add-Cell $g 2 $side
        [void]$facts.Children.Add($g)
    }
    # Direct3D 12, as the check asked Windows (a result kept from before it asked says nothing of it).
    if ("$($pc.d3d12)") {
        $can = "$($pc.d3d12)" -eq 'yes'
        & $fact (T 'pcD3d') $(if ($can) { T 'okD3d' } else { T 'badD3d' @($(if ("$($pc.d3d12Why)") { "$($pc.d3d12Why)" } else { T 'd3dNoDll' })) }) $(if ($can) { '✓' } else { '✗' }) $(if ($can) { T 'noteD3d' } else { T 'hintD3d' })
    }
    # Resizable BAR, of the card the runtime takes: whether the processor reaches its memory as a
    # whole, and whether Direct3D offers it to be written directly. (What to do where it is not
    # so stands with the recommendation, below.)
    $bar = Get-BarSaid $pc
    & $fact (T 'pcBar') $bar.has $bar.mark $bar.note
    foreach ($d in $pc.disks) { $free = $d.free / 1GB; & $fact (T 'pcDisk') (T 'pcDiskSaid' @($d.root, $free)) $(if ($free -ge 25) { '✓' } else { '!' }) $(if ($free -ge 25) { T 'okDisk' } else { T 'badDisk' }) }
    # The shader caches on the system drive (Get-ShaderCaches), read now: they grow between checks.
    # (NVIDIA's at 10 GB and more: clearing it whole is recommended, see cacheFull.)
    foreach ($c in @(Get-ShaderCaches)) {
        $big = $c.bytes -ge 20GB
        $full = $c.kind -eq 'nvidia' -and $c.bytes -ge 10GB
        $note = if ($c.kind -eq 'windows') { T 'cacheWindows' } elseif ($full) { T 'cacheFull' } elseif ($c.oldBytes -ge 1GB) { T 'cacheOld' @($c.oldBytes / 1GB) } elseif ($big) { T 'cacheBig' } else { '' }
        & $fact (T 'pcCache') (T 'cacheSaid' @($c.name, ($c.bytes / 1GB))) $(if ($full -or $big -or $c.oldBytes -ge 5GB) { '!' } else { '✓' }) $note
        if ($full -or $c.oldBytes -ge 1GB) {
            $row = New-Object Windows.Controls.StackPanel; $row.Orientation = 'Horizontal'; $row.Margin = New-Edge 150 -3 0 10
            if ($full) {
                $all = New-Object Windows.Controls.Button; $all.Style = $window.FindResource('Quiet'); $all.Content = T 'cacheCleanAll'; $all.Margin = New-Edge 0 0 8 0
                $all.Add_Click({ Clear-AllDriverFiles }); [void]$row.Children.Add($all)
            }
            if ($c.oldBytes -ge 1GB) {
                $clean = New-Object Windows.Controls.Button; $clean.Style = $window.FindResource('Quiet'); $clean.Content = T 'cacheClean'
                $clean.Add_Click({ Clear-UnusedDriverFiles }); [void]$row.Children.Add($clean)
            }
            [void]$facts.Children.Add($row)
        }
    }
    # The runtimes' own caches (launcher-caches.ps1), measured on a thread of their own.
    if (Get-Command Add-RuntimeCacheFacts -ErrorAction SilentlyContinue) { Add-RuntimeCacheFacts $fact $facts }
    if ($pc.at) { $ui.PcWhen.Text = T 'pcFrom' @($(try { [datetime]::ParseExact("$($pc.at)", 'yyyy-MM-dd HH:mm', $inv).ToString((T 'date')) } catch { "$($pc.at)" })) }
    # Frames in between from outside the runtime: what this card's driver has, and Lossless Scaling.
    $below = { param($element, $gap = 6) $element.Margin = New-Edge 0 0 0 $gap; [void]$facts.Children.Add($element) }
    $title = New-Object Windows.Controls.TextBlock; $title.Style = $window.FindResource('Head'); $title.Text = T 'hOutside'; $title.Margin = New-Edge 0 10 0 6; [void]$facts.Children.Add($title)
    & $below (New-Text (T 'outsideSay') 11.5 0.72 $null -Wrap) 8
    $name = if ($pc.card) { "$($pc.card.name)" } else { '' }
    $driver = if ($name -match 'RTX\s*[45]0\d\d') { 'Nvidia' } elseif ($name -match 'Radeon.*RX\s*(6|7|9)\d{3}') { 'Amd' } else { '' }
    & $below (New-Text $(if ($driver) { T "out$driver" @(Get-RuntimeFileName) } else { T 'outNoDriver' }) 12 0.95 $null -Wrap)
    $app = if ($driver -eq 'Nvidia') { Join-Path $env:ProgramFiles 'NVIDIA Corporation\NVIDIA app\CEF\NVIDIA app.exe' } elseif ($driver -eq 'Amd') { Join-Path $env:ProgramFiles 'AMD\CNext\CNext\RadeonSoftware.exe' } else { '' }
    if ($app -and (Test-Path -LiteralPath $app)) {
        $open = New-Object Windows.Controls.Button
        $open.Style = $window.FindResource('Quiet'); $open.Content = T "outOpen$driver"; $open.Tag = $app; $open.HorizontalAlignment = 'Left'
        $open.Add_Click({ param($from, $e) try { Start-Process -FilePath ([string]$from.Tag) } catch { Say "! $($_.Exception.Message)" } })
        & $below $open 8
    }
    $lossless = Find-Lossless
    & $below (New-Text "$(T 'outLossless')$(if (-not $lossless) { ' ' + (T 'outLosslessNot') })" 12 0.95 $null -Wrap)
    if ($lossless) {
        $switch = New-Object Windows.Controls.CheckBox
        $switch.Style = $window.FindResource('Switch'); $switch.Content = T 'lossless'; $switch.Tag = T 'losslessTag' @(Get-RuntimeFileName);$switch.IsChecked = [bool]$config.lossless
        $switch.Add_Click({ param($from, $e) $config.lossless = [bool]$from.IsChecked; Update-Form; Save-Config })
        & $below $switch 0
    }

    $say = { param($text, $size = 12.5, $opacity = 0.95, $colour = $null, $below = 8, [switch]$Bold) $t = New-Text $text $size $opacity $colour -Wrap -Bold:$Bold; $t.Margin = New-Edge 0 0 0 $below; [void]$advice.Children.Add($t) }
    # (The launcher's own profile, where Palmline's proposal does not stand in its place.)
    if (-not $palmline) {
        & $say (T 'adviceProfile' @($a.label)) 20 1 $null 2 -Bold
        & $say (T 'adviceRt' @($(if ($a.rayTracing) { T 'adviceOn' } else { T 'adviceOff' }))) 15 1 '#ffb27a' 10 -Bold
    }
    if ($a.rtWhy) { & $say (T $a.rtWhy) 12.5 0.95 }
    if (-not $palmline) { & $say (T $a.why @($(if ($a.compact) { [math]::Round($a.gb) } else { 0 }))) 12.5 $(if ($a.compact) { 1 } else { 0.95 }) $(if ($a.compact) { '#ffd166' }) }
    if ($pc.speed) { & $say (T 'adviceFps' @($a.scenes, $a.world)) 13.5 1 $null 4 -Bold; & $say (T 'adviceFpsNote') 11.5 0.7 }
    if ($a.rayTracing) { & $say (T 'adviceRtCost') 12 0.85 }
    if (-not $script:edition -and ((Test-Row 'dlss') -or (Test-Row 'frameGen'))) { & $say (T 'adviceDlss') 12 1 '#9df0c0' }
    # (The Palmline Launcher's own advice on upscalers and frame generation, by the card: launcher-edition.ps1.)
    if ($script:edition -and (Get-Command Get-PcUpscaleAdvice -ErrorAction SilentlyContinue)) {
        foreach ($l in @(Get-PcUpscaleAdvice $pc)) { & $say $l.text 12 $(if ($l.colour) { 1 } else { 0.85 }) $l.colour 6 }
    }
    # (The figures are Palmline's: another runtime gets the note that they are only a hint for it; the
    # Palmline Launcher its own note, that they are of one computer.)
    if ($script:victory -and ($script:edition -or $script:kin -ne 'PALMLINE')) { & $say (T 'adviceOther') 12 1 '#ffd166' }
    # (Resizable BAR off, or not known: that it is needed and for what, then how it is turned on.)
    for ($i = 0; $i -lt @($bar.need).Count; $i++) { & $say $bar.need[$i] 12 1 '#ffd166' $(if ($i + 1 -lt @($bar.need).Count) { 4 } else { 8 }) }
    # What was really measured here goes before any estimate.
    $f = $script:fork
    $runs = @($f.runs.Keys | Where-Object { [int]$f.runs[$_].samples -ge 6 } | Sort-Object { -[double]$f.runs[$_].mean })
    if ($runs.Count) {
        & $say (T 'adviceMine' @($(if ($f.name) { $f.name } else { $script:root }))) 12.5 1 '#fd8ab4' 4 -Bold
        foreach ($k in $runs | Select-Object -First 4) { $run = $f.runs[$k]; & $say (T 'adviceMineRun' @([double]$run.mean, (Format-Time $run.seconds), $(try { Get-SummaryOf $run.set } catch { $k }))) 11.5 0.9 $null 3 }
    }
    $ui.PcApply.IsEnabled = $(if ($palmline) { $script:recCan } else { [bool]$pc.card })
}
function Set-PcTexts {
    foreach ($n in 'HPc', 'HAdvice', 'PcBasis') { $ui[$n].Text = T ($n.Substring(0, 1).ToLowerInvariant() + $n.Substring(1)) }
    $ui.PcApply.Content = T 'pcApply'
    Show-Pc
}
# The measure of one core, the look for a processor feature, the question about Direct3D 12 and
# what is read and asked of Resizable BAR, as types of their own. Their text is kept, since the
# check adds it on a thread of its own.
$script:pcTypeText = @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Threading;

namespace VIctoryLauncher
{
    public static class Pc
    {
        [DllImport("kernel32.dll")] static extern bool IsProcessorFeaturePresent(uint feature);
        public static bool Has(uint feature) { return IsProcessorFeaturePresent(feature); }

        // Whether a Direct3D 12 device of feature level 12_0 could be made on the card Windows takes
        // first: asked with no place to put the device, so none is made. 0 or more says yes (1 is
        // what Windows answers then), less than 0 is its number for why not.
        [DllImport("d3d12.dll", ExactSpelling = true)] static extern int D3D12CreateDevice(IntPtr card, int level, ref Guid kind, IntPtr device);
        public static int Direct3D12()
        {
            Guid device = new Guid("189819f1-1db6-4b57-be54-1821339b85f7");
            return D3D12CreateDevice(IntPtr.Zero, 0xc000, ref device, IntPtr.Zero);
        }
        public static volatile bool Done;
        public static double Score;

        // MB a second through one core: copied between two blocks larger than its caches, then summed.
        public static void Measure()
        {
            Done = false;
            Thread thread = new Thread(delegate ()
            {
                const int size = 64 << 20;
                byte[] a = new byte[size], b = new byte[size];
                for (int i = 0; i < size; i += 4096) a[i] = (byte)i;
                double best = 0;
                for (int round = 0; round < 4; round++)
                {
                    Stopwatch watch = Stopwatch.StartNew();
                    Buffer.BlockCopy(a, 0, b, 0, size);
                    Buffer.BlockCopy(b, 0, a, 0, size);
                    ulong sum = 1469598103934665603UL;
                    for (int i = 0; i < size; i += 8) sum = (sum ^ BitConverter.ToUInt64(b, i)) * 1099511628211UL;
                    a[0] = (byte)sum;
                    double took = watch.Elapsed.TotalSeconds;
                    if (took > 0) best = Math.Max(best, 3.0 * (size >> 20) / took);
                }
                Score = best;
                Done = true;
            });
            thread.IsBackground = true;
            thread.Priority = ThreadPriority.AboveNormal;
            thread.Start();
        }
    }

    // A display adapter as Windows has it now: its device, the entry of its driver in the registry
    // ("{class}\0001"), its name, and the sizes in bytes of the memory ranges given to it; Why: what
    // could not be read of it.
    public class BarDevice { public string Id = "", Driver = "", Name = "", Why = ""; public double[] Ranges = new double[0]; }
    // A card as Direct3D has it: Uma and Upload are "yes", "no", or "" where that could not be
    // asked, and Why then says at which step ("noDll", "noDevice:<number>", "tooOld:<number>",
    // "failed:<what>").
    public class BarAdapter { public string Name = "", Uma = "", Upload = "", Why = ""; public uint Vendor, Device; }

    // Resizable BAR, read and asked; nothing is changed, and nothing is kept open.
    public static class Bar
    {
        [DllImport("cfgmgr32.dll", CharSet = CharSet.Unicode)] static extern int CM_Get_Device_ID_List_SizeW(out uint length, string filter, uint flags);
        [DllImport("cfgmgr32.dll", CharSet = CharSet.Unicode)] static extern int CM_Get_Device_ID_ListW(string filter, [Out] char[] buffer, uint length, uint flags);
        [DllImport("cfgmgr32.dll", CharSet = CharSet.Unicode)] static extern int CM_Locate_DevNodeW(out uint node, string id, uint flags);
        [DllImport("cfgmgr32.dll", CharSet = CharSet.Unicode)] static extern int CM_Get_DevNode_Registry_PropertyW(uint node, uint property, out uint kind, [Out] byte[] buffer, ref uint length, uint flags);
        [DllImport("cfgmgr32.dll")] static extern int CM_Get_First_Log_Conf(out IntPtr conf, uint node, uint flags);
        [DllImport("cfgmgr32.dll")] static extern int CM_Free_Log_Conf_Handle(IntPtr conf);
        [DllImport("cfgmgr32.dll")] static extern int CM_Get_Next_Res_Des(out IntPtr next, IntPtr from, uint wanted, out uint kind, uint flags);
        [DllImport("cfgmgr32.dll")] static extern int CM_Free_Res_Des_Handle(IntPtr res);
        [DllImport("cfgmgr32.dll")] static extern int CM_Get_Res_Des_Data_Size(out uint size, IntPtr res, uint flags);
        [DllImport("cfgmgr32.dll")] static extern int CM_Get_Res_Des_Data(IntPtr res, [Out] byte[] buffer, uint size, uint flags);

        static string Property(uint node, uint property)
        {
            uint kind, length = 1024; byte[] buffer = new byte[1024];
            if (CM_Get_DevNode_Registry_PropertyW(node, property, out kind, buffer, ref length, 0) != 0 || length < 2) return "";
            return System.Text.Encoding.Unicode.GetString(buffer, 0, (int)length).Split('\0')[0];
        }

        // The display adapters that are present, each with the memory ranges of the resources
        // Windows has allocated to it (its list of them, as the Device Manager shows it). Ranges
        // of 4 GB and more are of a kind of their own there (7 beside 1), which is why this is
        // read here and not from Win32_DeviceMemoryAddress, which leaves those out.
        public static BarDevice[] Devices()
        {
            const string display = "{4d36e968-e325-11ce-bfc1-08002be10318}";
            List<BarDevice> found = new List<BarDevice>();
            uint length;
            // (0x300: the devices of that class which are present.)
            int answer = CM_Get_Device_ID_List_SizeW(out length, display, 0x300);
            if (answer != 0) throw new InvalidOperationException("CM_Get_Device_ID_List_Size " + answer);
            char[] names = new char[length];
            answer = CM_Get_Device_ID_ListW(display, names, length, 0x300);
            if (answer != 0) throw new InvalidOperationException("CM_Get_Device_ID_List " + answer);
            foreach (string id in new string(names).Split(new char[] { '\0' }, StringSplitOptions.RemoveEmptyEntries))
            {
                BarDevice d = new BarDevice(); d.Id = id; found.Add(d);
                uint node;
                answer = CM_Locate_DevNodeW(out node, id, 0);
                if (answer != 0) { d.Why = "CM_Locate_DevNode " + answer; continue; }
                d.Driver = Property(node, 0x0A); d.Name = Property(node, 0x01);
                IntPtr conf;
                // (2: what is allocated to it now.)
                answer = CM_Get_First_Log_Conf(out conf, node, 2);
                if (answer != 0) { d.Why = "CM_Get_First_Log_Conf " + answer; continue; }
                List<double> ranges = new List<double>();
                IntPtr at = conf; bool first = true;
                while (true)
                {
                    IntPtr next; uint kind;
                    answer = CM_Get_Next_Res_Des(out next, at, 0, out kind, 0);
                    if (!first) CM_Free_Res_Des_Handle(at);
                    first = false;
                    // (15: there are no more.)
                    if (answer != 0) { if (answer != 15) d.Why = "CM_Get_Next_Res_Des " + answer; break; }
                    at = next;
                    if (kind != 1 && kind != 7) continue;
                    uint size;
                    if (CM_Get_Res_Des_Data_Size(out size, at, 0) != 0 || size < 24) { d.Why = "CM_Get_Res_Des_Data_Size"; continue; }
                    byte[] data = new byte[size];
                    if (CM_Get_Res_Des_Data(at, data, size, 0) != 0) { d.Why = "CM_Get_Res_Des_Data"; continue; }
                    // (Both kinds begin alike: a count, a type, then the first and the last address.)
                    ulong from = BitConverter.ToUInt64(data, 8), to = BitConverter.ToUInt64(data, 16);
                    if (to >= from) ranges.Add((double)(to - from) + 1.0);
                }
                CM_Free_Log_Conf_Handle(conf);
                d.Ranges = ranges.ToArray();
            }
            return found.ToArray();
        }

        [DllImport("dxgi.dll", ExactSpelling = true)] static extern int CreateDXGIFactory1(ref Guid kind, out IntPtr factory);
        [DllImport("d3d12.dll", ExactSpelling = true, EntryPoint = "D3D12CreateDevice")] static extern int MakeDevice(IntPtr card, int level, ref Guid kind, out IntPtr device);
        [UnmanagedFunctionPointer(CallingConvention.StdCall)] delegate int EnumAdapters1(IntPtr self, uint index, out IntPtr adapter);
        [UnmanagedFunctionPointer(CallingConvention.StdCall)] delegate int GetDesc1(IntPtr self, IntPtr desc);
        [UnmanagedFunctionPointer(CallingConvention.StdCall)] delegate int CheckFeatureSupport(IntPtr self, int feature, IntPtr data, uint size);

        // (The method at place `slot` of an object of Windows' own.)
        static Delegate Method(IntPtr self, int slot, Type kind)
        {
            return Marshal.GetDelegateForFunctionPointer(Marshal.ReadIntPtr(Marshal.ReadIntPtr(self), slot * IntPtr.Size), kind);
        }

        // The cards Direct3D lists (not the one that is only software), each asked on a device
        // made for the question at feature level 11_0 and released at once: whether its memory is
        // the computer's own (D3D12_FEATURE_ARCHITECTURE: UMA), and whether it offers the card's
        // memory to be written directly (D3D12_FEATURE_D3D12_OPTIONS16: GPUUploadHeapSupported). A
        // Windows that does not know the second question yet refuses it as a wrong argument: that
        // is said, not guessed.
        public static BarAdapter[] Adapters()
        {
            List<BarAdapter> found = new List<BarAdapter>();
            Guid factoryKind = new Guid("770aae78-f26f-4dba-a829-253c83d1b387"), deviceKind = new Guid("189819f1-1db6-4b57-be54-1821339b85f7");
            IntPtr factory;
            int answer = CreateDXGIFactory1(ref factoryKind, out factory);
            if (answer < 0) throw new InvalidOperationException("CreateDXGIFactory1 0x" + answer.ToString("X8"));
            IntPtr block = Marshal.AllocHGlobal(512);
            try
            {
                EnumAdapters1 list = (EnumAdapters1)Method(factory, 12, typeof(EnumAdapters1));
                for (uint i = 0; i < 16; i++)
                {
                    IntPtr adapter;
                    if (list(factory, i, out adapter) < 0) break;
                    try
                    {
                        BarAdapter a = new BarAdapter();
                        answer = ((GetDesc1)Method(adapter, 10, typeof(GetDesc1)))(adapter, block);
                        if (answer < 0) { a.Why = "failed:GetDesc1 0x" + answer.ToString("X8"); found.Add(a); continue; }
                        // (Its description: 128 signs of name, four numbers, three sizes, an id of 8 bytes, flags; 2 there: software.)
                        if ((Marshal.ReadInt32(block, 272 + 3 * IntPtr.Size + 8) & 2) != 0) continue;
                        found.Add(a);
                        a.Name = Marshal.PtrToStringUni(block, 128); int end = a.Name.IndexOf('\0'); if (end >= 0) a.Name = a.Name.Substring(0, end);
                        a.Vendor = (uint)Marshal.ReadInt32(block, 256); a.Device = (uint)Marshal.ReadInt32(block, 260);
                        IntPtr device;
                        try { answer = MakeDevice(adapter, 0xb000, ref deviceKind, out device); }
                        catch (DllNotFoundException) { a.Why = "noDll"; continue; }
                        catch (EntryPointNotFoundException) { a.Why = "noDll"; continue; }
                        if (answer < 0 || device == IntPtr.Zero) { a.Why = "noDevice:0x" + answer.ToString("X8"); continue; }
                        try
                        {
                            CheckFeatureSupport ask = (CheckFeatureSupport)Method(device, 13, typeof(CheckFeatureSupport));
                            for (int k = 0; k < 16; k += 4) Marshal.WriteInt32(block, k, 0);
                            if (ask(device, 1, block, 16) >= 0) a.Uma = Marshal.ReadInt32(block, 8) != 0 ? "yes" : "no";
                            Marshal.WriteInt32(block, 0, 0); Marshal.WriteInt32(block, 4, 0);
                            answer = ask(device, 45, block, 8);
                            if (answer >= 0) a.Upload = Marshal.ReadInt32(block, 4) != 0 ? "yes" : "no";
                            else a.Why = (answer == unchecked((int)0x80070057) ? "tooOld:0x" : "failed:CheckFeatureSupport 0x") + answer.ToString("X8");
                        }
                        finally { Marshal.Release(device); }
                    }
                    finally { Marshal.Release(adapter); }
                }
            }
            finally { Marshal.FreeHGlobal(block); Marshal.Release(factory); }
            return found.ToArray();
        }
    }
}
'@
function Add-PcType { if (-not ('VIctoryLauncher.Pc' -as [type])) { Add-Type -TypeDefinition $script:pcTypeText } }
# Whether the processor has AVX2: what the PC check found (now or kept from before), else asked of
# Windows at once. $true where it cannot be told: nobody is asked about what is not known.
$script:avx2Now = $null
function Test-Avx2 {
    if ($null -ne $script:avx2Now) { return $script:avx2Now }
    $has = $null
    if ($script:pc -and $null -ne $script:pc.avx2) { $has = [bool]$script:pc.avx2 }
    elseif ($config.pcFacts -and $null -ne $config.pcFacts.avx2) { $has = [bool]$config.pcFacts.avx2 }
    else { try { Add-PcType; $has = [bool][VIctoryLauncher.Pc]::Has(40) } catch { $has = $true } }
    $script:avx2Now = $has
    $has
}
# Before a start (Start-Play, Start-Title): on a processor without AVX2 the runtimes refuse to
# start, or the game ends at its first such instruction. Asked once a fork; "Start anyway" is kept
# with the fork (`cpuAnyway`) and starts it past the runtimes' own check (Get-CpuSkip). $true: go on.
# ---- Windows 11 24H2 or newer, before a start ----
# Below build 26100 (launcher-forks.ps1, Test-WindowsTooOld) no step or start is made: a message
# names the Windows found and how to update, with a button that opens Windows Update. There is no
# "start anyway". With `$shot`, the message rendered to that file.
function Get-WindowsOldLine { T 'winOldLine' @((Get-WindowsLabel), (Get-WindowsBuild)) }
function Confirm-WindowsBuild([string]$shot = '') {
    if (-not $shot -and -not (Test-WindowsTooOld)) { return $true }
    if (-not $shot) { Say "✗ $(Get-WindowsOldLine)" }
    $open = Show-Ask (T 'winOldTitle') (T 'winOldAsk' @((Get-WindowsLabel), (Get-WindowsBuild), "`n")) (T 'winOldYes') (T 'winOldNo') $shot
    if (-not $shot -and $open -eq $true) { try { Start-Process 'ms-settings:windowsupdate' } catch { } }
    $false
}
function Confirm-CpuStart {
    if (Test-Avx2) { return $true }
    if ($script:fork -and $script:fork.cpuAnyway) { return $true }
    if (-not (Show-Ask (T 'avx2Title') (T 'avx2Ask' @("`n`n")) (T 'avx2Yes') (T 'askNo'))) { Say (T 'avx2NotStarted'); return $false }
    if ($script:fork) { $script:fork.cpuAnyway = $true; Save-Config }
    $true
}
# ---- The game's version, before a start ----
# The runtimes are made for one version of the game: the lists of checksums that come with the
# launcher (checksums\*.txt, Read-List in launcher.ps1) name its executable, a file of the game's
# folder itself that ends with .exe, with its size and SHA-256 (the runtime itself knows the build
# by another hash of the same file, "build Xbox Series master (<blake3>)"). Before a start the
# executable chosen is compared with them: its size first (another size is another version), then
# its SHA-256, reckoned once a file and kept with its size and time (gameBuildSeen; no path). Where
# it is another: a question that says which version is supported and that the game's files must
# all be of it, with "Start anyway", kept for that file (gameBuildAnyway) so that it is not asked
# at every start. No list, no executable, a file that cannot be read: nothing is asked.
function Get-SupportedExes {
    $out = @()
    foreach ($file in @(Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot 'checksums') -Filter '*.txt' -ErrorAction SilentlyContinue)) {
        $list = $null
        try { $list = Read-List $file.FullName } catch { }
        if (-not $list) { continue }
        $version = if ("$($list.title)" -match '(\d+(?:\.\d+)+)') { $matches[1] } else { "$($list.title)" }
        foreach ($name in @($list.files.Keys)) { if ("$name" -match '^[^\\/]+\.exe$') { $out += @{ name = "$name"; sha = "$($list.files[$name][0])".ToLowerInvariant(); size = [long]$list.files[$name][1]; version = $version } } }
    }
    $out
}
# Whether `$exe` is one of `$known` (Get-SupportedExes): ok, and `id`, the file as it is now.
function Test-GameBuild([string]$exe, $known) {
    $f = Get-Item -LiteralPath $exe
    $id = '{0}|{1}' -f $f.Length, $f.LastWriteTimeUtc.Ticks
    $same = @(@($known) | Where-Object { [long]$_.size -eq [long]$f.Length })
    if (-not $same.Count) { return @{ ok = $false; id = $id } }
    $seen = "$($config.gameBuildSeen)"
    $sha = if ($seen.StartsWith("$id|")) { $seen.Substring($id.Length + 1) } else { '' }
    if (-not $sha) {
        $h = [Security.Cryptography.SHA256]::Create()
        try { $s = [IO.File]::Open($exe, 'Open', 'Read', 'ReadWrite'); try { $sha = -join @($h.ComputeHash($s) | ForEach-Object { $_.ToString('x2') }) } finally { $s.Dispose() } }
        catch { return @{ ok = $true; id = $id } } finally { $h.Dispose() }
        $config.gameBuildSeen = "$id|$sha"; Save-Config
    }
    @{ ok = [bool]@($same | Where-Object { $_.sha -eq $sha }).Count; id = $id }
}
# Before a start (Start-Play, Start-Title). $true: go on.
function Confirm-GameBuild([string]$shot = '') {
    $exe = "$($config.exe)".Trim()
    if (-not $shot -and (-not $exe -or -not (Test-Path -LiteralPath $exe -PathType Leaf))) { return $true }
    $known = @(Get-SupportedExes)
    if (-not $known.Count) { return $true }
    $found = if ($shot) { @{ ok = $false; id = '' } } else { try { Test-GameBuild $exe $known } catch { @{ ok = $true; id = '' } } }
    if ($found.ok -or ($found.id -and "$($config.gameBuildAnyway)" -eq $found.id)) { return $true }
    $name = if ($exe) { Split-Path $exe -Leaf } else { $known[0].name }
    $yes = Show-Ask (T 'buildTitle') (T 'buildAsk' @($name, $known[0].version, $known[0].name, "`n`n")) (T 'buildYes') (T 'buildNo') $shot
    if ($shot) { return $false }
    if ($yes -ne $true) { Say (T 'buildNotStarted' @($known[0].version)); return $false }
    $config.gameBuildAnyway = $found.id; Save-Config
    Say (T 'buildAnyway' @($known[0].version))
    $true
}
# -Poke build=look (what the check says of the executable chosen), build=ask (with -Shot: the
# question rendered to -ShotOut).
function Invoke-BuildPoke($value) {
    switch ("$value") {
        'look' {
            $known = @(Get-SupportedExes)
            $exe = "$($config.exe)".Trim()
            "supported: $(@($known | ForEach-Object { "$($_.name) $($_.size) $($_.version)" }) -join ', ')"
            if (-not $exe -or -not (Test-Path -LiteralPath $exe -PathType Leaf)) { 'build: no executable chosen'; return }
            $r = Test-GameBuild $exe $known
            "build: $(if ($r.ok) { 'supported' } else { 'another version' }) ($($r.id))"
        }
        'ask' { if ($Shot -and $ShotOut) { [void](Confirm-GameBuild $ShotOut); exit 0 } else { "build: asked, $(Confirm-GameBuild)" } }
        default { throw '-Poke: build is look or ask' }
    }
}
# The switches past the runtimes' check of the processor, for a start the player said yes to
# without AVX2: by the upstream's name, Palmline's, larp's and the fork's own (Get-KinName). Empty
# where the processor has AVX2 or nobody said so.
function Get-CpuSkip {
    $skip = @{}
    if ((Test-Avx2) -or -not ($script:fork -and $script:fork.cpuAnyway)) { return $skip }
    foreach ($n in 'VICTORY_SKIP_CPU_CHECK', 'PALMLINE_SKIP_CPU_CHECK', 'LARP_SKIP_CPU_CHECK') { $skip[$n] = '1' }
    if ($script:kin -and (Get-Command Get-KinName -ErrorAction SilentlyContinue)) { try { $own = Get-KinName 'VICTORY_SKIP_CPU_CHECK'; if ($own) { $skip["$own"] = '1' } } catch { } }
    $skip
}
# The check is begun: on a thread of its own, so that the window goes on answering.
function Start-PcCheck {
    if ($script:pcWorking) { return }
    $say = [hashtable]::Synchronized(@{ part = 0.0; at = 'type' })
    $folders = @($state, (Get-InstallDir))
    $script:pcFailed = ''
    # (For a picture it is done here and at once: the measure is given, no window waits.)
    if ($PcSpeed) { Add-PcType; $script:pc = Use-PcResult (& $script:pcWork $say $folders $script:pcTypeText ([double]::Parse($PcSpeed, $inv))); Show-Pc; return }
    try {
        $shell = [powershell]::Create()
        [void]$shell.AddScript($script:pcWork.ToString()).AddArgument($say).AddArgument($folders).AddArgument($script:pcTypeText).AddArgument($null)
        $script:pcWorking = @{ shell = $shell; handle = $shell.BeginInvoke(); say = $say }
        $script:pcMeasuring = $true
    } catch { $script:pcFailed = $_.Exception.Message; $script:pcWorking = $null }
    Show-Pc
}
# What the check gave back, as the tab reads it (a table; from the file it is kept in, an object).
function Use-PcResult($result) {
    $pc = ConvertTo-Table $result
    if (-not $pc.Count -or $null -eq $pc.cards) { return $null }
    $pc.cards = @($pc.cards | ForEach-Object { ConvertTo-Table $_ }); $pc.disks = @($pc.disks | ForEach-Object { ConvertTo-Table $_ })
    foreach ($c in $pc.cards) { $c.memory = [double]$c.memory }
    $pc.card = Get-PcCard $pc
    # (What the check read of Resizable BAR is put with the cards it is of, once: as the check gives it back.)
    if ($pc.ContainsKey('barDevices')) { Add-BarFacts $pc }
    foreach ($c in $pc.cards) { if ($c.ContainsKey('bar')) { $c.bar = [double]$c.bar } }
    foreach ($d in $pc.disks) { $d.free = [double]$d.free }
    $pc.ram = [double]$pc.ram; $pc.speed = [double]$pc.speed; $pc.build = [int]$pc.build
    $pc
}
# The bar of the check, moved to where the check says it is.
function Show-PcProgress {
    $bar = $script:pcBar; $w = $script:pcWorking
    if (-not $bar -or -not $w) { return }
    $part = [double]$w.say.part
    $bar.stage.Text = T "pcAt_$($w.say.at)"
    if ($part -eq $bar.shown -or $bar.track.ActualWidth -le 0) { return }
    $bar.shown = $part
    $move = New-Object Windows.Media.Animation.DoubleAnimation
    $move.To = $bar.track.ActualWidth * $part; $move.Duration = New-Object Windows.Duration ([TimeSpan]::FromMilliseconds(350))
    $bar.fill.BeginAnimation([Windows.FrameworkElement]::WidthProperty, $move)
}
# (Each look of the window's timer.)
function Step-Pc {
    Step-Recommend
    $w = $script:pcWorking
    if (-not $w) { return }
    if (-not $w.handle.IsCompleted) { Show-PcProgress; return }
    $script:pcWorking = $null; $script:pcMeasuring = $false
    try {
        $found = Use-PcResult (@($w.shell.EndInvoke($w.handle)) | Select-Object -Last 1)
        # (PREPARATION says it too where Direct3D 12 is not to be had: its lines are made anew.)
        if ($found) { $script:pc = $found; $config.pcFacts = $found; Save-Config; Show-Ready }
        elseif ($w.shell.Streams.Error.Count) { $script:pcFailed = "$($w.shell.Streams.Error[0])" }
    } catch { $script:pcFailed = $_.Exception.Message } finally { $w.shell.Dispose() }
    Show-Pc
}
# The same choice of card on the first tab (its part PERFORMANCE), as a list: Automatic and the
# cards the last PC check found (and the one chosen, should it not be among them). Chosen there it
# is `$config.adapter`, as a chip of this tab sets it. Where it cannot be chosen, the note says why.
$script:cardSync = $false
function Show-PlayCard {
    if (-not $ui.PlayCard) { return }
    $pc = $script:pc
    if (-not $pc -and $config.pcFacts) { $pc = Use-PcResult $config.pcFacts; $script:pc = $pc }
    $names = @(if ($pc) { @($pc.cards) | ForEach-Object { "$($_.name)" } | Where-Object { $_ } | Select-Object -Unique })
    if ("$($config.adapter)" -and $names -notcontains "$($config.adapter)") { $names += "$($config.adapter)" }
    $switch = Get-AdapterSwitch
    $script:cardSync = $true
    try {
        $ui.PlayCard.Items.Clear()
        foreach ($name in @('') + $names) {
            $item = New-Object Windows.Controls.ComboBoxItem
            $item.Content = $(if ($name) { $name } else { T 'cardAuto' }); $item.Tag = $name
            [void]$ui.PlayCard.Items.Add($item)
            if ("$($config.adapter)" -eq $name) { $ui.PlayCard.SelectedItem = $item }
        }
    } finally { $script:cardSync = $false }
    $ui.PlayCard.IsEnabled = [bool]($switch -and $names.Count -gt 1) -or [bool]("$($config.adapter)" -and $switch)
    Update-CardInUse
    $ui.PlayCardNote.Text = if (-not $script:victory) { T 'cardNoFork' } elseif (-not $switch) { T 'cardNoSwitch' } elseif (-not $pc) { T 'cardNoCheck' } elseif (@($pc.cards).Count -le 1) { T 'cardOnlyOne' @(@($names)[0]) } else { T 'cardSay' @(Get-SwitchName $switch) }
}
if ($ui.PlayCard) {
    $ui.PlayCard.Add_SelectionChanged({ param($from, $e)
            if ($script:cardSync -or -not $from.SelectedItem) { return }
            $name = "$($from.SelectedItem.Tag)"
            if ($name -ne "$($config.adapter)") { $config.adapter = $name; Update-CardInUse; Update-Form; Save-Config }
        })
}
# The tab is shown: what the last check found, if there was one. Nothing is checked by itself.
function Open-Pc {
    if (-not $script:pc -and $config.pcFacts) { $script:pc = Use-PcResult $config.pcFacts }
    # (For a picture the check is made, with the measure given.)
    if (-not $script:pc -and $PcSpeed) { Start-PcCheck; return }
    # (Palmline's proposal is asked anew each time the tab is shown: the game's own menu may have
    # changed the settings since.)
    Start-Recommend -Again
    Show-Pc
}
$ui.PcAgain.Add_Click({ Start-Recommend -Again; Start-PcCheck })
# The recommendation: Palmline's written by Palmline (Start-Recommend -Apply; Step-Recommend says
# what came of it); else the launcher's own, set as the mouse would set it on the first tab.
$ui.PcApply.Add_Click({
    if ($script:rec.state -ne 'none') {
        if ($script:rec.state -eq 'done' -and $script:recCan) { Start-Recommend -Apply; Say (T 'recWriting'); Show-Pc }
        elseif ($script:rec.state -eq 'asking') { $script:rec.applyAfter = $true }
        return
    }
    $a = $script:pcAdvice; if (-not $a) { return }
    $click = New-Object Windows.RoutedEventArgs -ArgumentList ([Windows.Controls.Primitives.ButtonBase]::ClickEvent)
    $pill = if ($a.profile -eq 's') { $ui.PS } else { $ui.P4k }
    $pill.IsChecked = $true; $pill.RaiseEvent($click)
    if ($a.output -and (Test-Row 'output')) { Set-Choice 'output' $a.output }
    $ui.Rt.IsChecked = [bool]$a.rayTracing
    Update-Form; Save-Config
    Add-History 'pc' 'hPcApplied' @("$($a.label) · $(T 'adviceRt' @($(if ($a.rayTracing) { T 'adviceOn' } else { T 'adviceOff' })))")
    Say (T 'pcApplied' @("$($a.label) · $(T 'adviceRt' @($(if ($a.rayTracing) { T 'adviceOn' } else { T 'adviceOff' })))"))
    Set-Tab 'play'; Set-PlayTab 'picture'
})
