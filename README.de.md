# VIctory Launcher

Ein Fenster, um [VIctory](https://github.com/Marvisak/VIctory) und seine Forks unter Windows herunterzuladen, zu bauen, vorzubereiten und zu starten – und um zu sehen, was jeder davon auf dem eigenen PC wirklich schafft.

*English: [README.md](README.md)*

![Der Tab „Spielen“](docs/screenshots/play.de.png)

Es muss nichts installiert sein: Der Launcher ist ein Skript für die Windows PowerShell, die jedes Windows mitbringt, mit einem kleinen Programm darum. Spieldateien sind nicht enthalten und werden nicht heruntergeladen. Man braucht sein eigenes Exemplar des Spiels.

## Was er kann

**Erste Schritte**: eine Seite, die vom leeren Launcher zum laufenden Spiel führt: Spiel wählen, Werkzeuge zum Bauen installieren, Fork wählen, PC prüfen, vorbereiten, starten. Jeder Schritt zeigt, ob er erledigt ist, und hat einen Knopf dorthin, wo er gemacht wird. Der Launcher öffnet sich auf dieser Seite, solange das Spiel oder ein Fork fehlt.

![Der erste Start](docs/screenshots/first-steps.de.png)

**Spielen**: die ausführbare Datei des eigenen Exemplars und einen Fork wählen, Profil, Bild, Licht und Spielstand einstellen, starten. Unten steht die Zeile, die ausgeführt wird – nichts passiert im Verborgenen. (Der Launcher wechselt davor nur in den Ordner des Forks und reicht danach den Exit-Code der Laufzeit weiter.)

- Unter dem Pfad des Spiels steht, was die `MicrosoftGame.config` des Spiels neben der ausführbaren Datei nennt: der Titel und seine Version, dazu wie lange dieser Titel gespielt wurde und wann zuletzt (zusammengezählt aus den Sitzungen im Tab „Verlauf“; wer den Verlauf leert, leert auch das; wie die Zeit einer Sitzung genommen wird, steht unten bei **Spielzeit**). Ist die gewählte Datei nicht die ausführbare Datei, die diese Config nennt, steht stattdessen das dort: die falsche `.exe` im Spielordner zu wählen ist ein häufiger Fehler. Die Config wird nur gelesen.
- Angeboten werden nur Schalter, die der gewählte Fork wirklich hat. Der Launcher sieht dafür im Programm und im Startskript des Forks nach: DLSS und Frame Generation erscheinen bei einem Fork, der sie hat, die Bildgrößen nur bei einem, der sie annimmt.
- **Alles vorbereiten** übersetzt die Shader und wärmt die Pipelines vor, mit den Befehlen des Forks selbst und einem Fortschrittsbalken. Vorgewärmt werden die Pipelines, die frühere Sitzungen aufgezeichnet haben, und der Launcher lässt jede Sitzung aufzeichnen (`VICTORY_PIPELINE_BOOK=1`, solange man diesen Schalter beim Fork nicht selbst setzt). Wo er sehen kann, dass noch nichts aufgezeichnet ist, sagt er das, statt ein Vorwärmen zu starten, das nichts zu tun hätte: einmal spielen, dann vorwärmen. (Sehen kann er es bei einem Fork, den er heruntergeladen hat und dessen Cache-Ordner er vorgibt, und bei einem eigenen Ordner, wenn `VICTORY_CACHE_DIR` gesetzt ist.)
- Unter **Vorbereitung** steht nur, was noch zu tun oder anzusehen ist, oder eine Zeile, dass alles bereit ist; **Einzelheiten** zeigt jede Zeile (was übersetzt und vorgewärmt ist, die Größe des Treiber-Caches, wie der Fork gestartet wird, die letzte Prüfung der Spieldateien).
- **Last**: wie viel vom Rechner das Vorbereiten und Bauen nehmen darf. *Volle Kraft* nutzt alle Prozessorkerne; *Schonend* die Hälfte bei niedrigerer Priorität; *Im Hintergrund* ein Viertel bei der niedrigsten. Es dauert entsprechend länger, dafür bleibt der Rechner währenddessen benutzbar. Die Grafikkarte lässt sich von außen nicht drosseln; beim Vorwärmen rechnet aber vor allem ihr Treiber auf dem Prozessor.
- **Spieldateien prüfen** liest jede Datei des Exemplars und vergleicht ihre SHA-256-Prüfsumme mit einer Liste, die dem Launcher beiliegt. Es wird nie in den Spielordner geschrieben und nichts repariert.
- Eine Laufzeit, die noch läuft, hält den Startknopf gesperrt (das Spielfenster zu schließen beendet ihr Programm nicht immer). Der Launcher sagt das unter dem Knopf, und **beenden** dort beendet sie nach einer Rückfrage.
- Der Launcher beendet nur, was er selbst gestartet hat. Die Programme einer Sitzung, die er gestartet hat, hält Windows zusammen (ein Job-Objekt), wie auch immer sie heißen, und sie werden in zwei Schritten beendet: Ihre Fenster werden gebeten, sich zu schließen, wie bei einem Klick auf das ×, damit das Spiel so endet wie von selbst; was nach 5 Sekunden noch läuft, wird beendet (`stopGrace` in `launcher.json`, 1 bis 30 Sekunden). Eine Laufzeit, die läuft und *nicht* von diesem Launcher-Fenster gestartet wurde (von Hand, von einem anderen Programm oder von einem inzwischen geschlossenen Launcher-Fenster), wird dabei nie mit beendet: **beenden** stellt dann eine eigene Frage, die das sagt, und beendet dieses Programm sofort, weil der Launcher es nur am Namen erkennt.
- Endet eine Sitzung von selbst mit einem Fehler, steht das im Zeilenfeld, mit der Bedeutung des Codes, wo er einer von Windows ist: `0xC0000135` (eine DLL fehlt: meist wurde das Programm der Laufzeit von der falschen Stelle gestartet, oder als Laufzeit ist die ausführbare Datei des Spiels gewählt), `0xC000007B` (eine DLL passt nicht, 32 statt 64 Bit, oder ist beschädigt), `0xC0000142` (eine DLL ließ sich nicht initialisieren), `0xC0000005` (eine Zugriffsverletzung: ein Absturz in der Laufzeit oder im Spiel). Jeder andere Code steht da, wie er ist, hexadezimal und dezimal. Scheitert ein Schritt der Vorbereitung oder ein Build, wird das genauso gesagt. Was man mit **beenden** beendet oder mit **Abbrechen** abgebrochen hat, zählt nicht als Fehler.
- Die **Spielzeit** eines Titels wird aus den Sitzungen gelesen, die der Verlauf hält, und aus nichts sonst. Die Zeit einer Sitzung läuft von der ersten Bildrate, die die Laufzeit meldet, bis zu dem Ende, das der Launcher sieht (die Zeile, die sie gestartet hat, endet, oder man schließt das Fenster des Launchers, während das Spiel läuft), gemessen mit einer eigenen Uhr der Sitzung, die ein Verstellen der Rechneruhr nicht bewegt. Sie wird einmal aufgeschrieben, an diesem Ende. Solange eine Sitzung läuft, steht sie unter dem Startknopf und ist noch in keiner Summe. Eine Sitzung, deren Ende der Launcher nie sieht (der Launcher wird beendet, der Rechner ausgeschaltet), hinterlässt keinen Eintrag und keine Zeit. Mehr als 24 Stunden in einer Sitzung werden eingetragen, aber in keine Summe gezählt. Ist das Programm eines Forks eines, auf das Windows nicht wartet, kommt die Zeile, die es gestartet hat, sofort zurück, während das Programm weiterläuft: Der Launcher sagt dann, dass er das Ende dieser Sitzung nicht sehen kann, und zählt für sie nichts. Der Verlauf hält seine letzten 400 Einträge; was aus ihm herausfällt, fällt aus der Summe.
- **Spielstand**: den eigenen des Forks benutzen oder einen, den der Launcher verwaltet – den können dann alle Forks gemeinsam nutzen (hier gewählt, im Tab „Spielstände“ verwaltet). Der Spielstand des Launchers wird dem Fork als `VICTORY_DATA_DIR` übergeben. Ein umbenanntes Projekt liest seine Ordner aus eigenen Namen (`<NAME>_DATA_DIR`, `<NAME>_CACHE_DIR`): Der Launcher findet diese Namen im Programm des Projekts und setzt sie mit, sodass der hier gewählte Spielstand auch für ein solches Projekt gilt.
- **Speicherwächter**: Während eine Sitzung läuft, liest der Launcher jede Sekunde, wie viel Arbeitsspeicher frei ist und wie viel Windows noch zusagen kann (Commit: Arbeitsspeicher und Auslagerungsdatei zusammen), und zeigt beides unten an. Unter 2 GB frei oder 3 GB Commit sagt er das einmal im Zeilenfeld, samt dem, was man schließen kann. Unter 0,6 GB frei oder 1 GB Commit, zwei Sekunden hintereinander, tut er, was unter *Anzeige und Sitzung* gewählt ist: **Nur warnen** (die Voreinstellung: eine weitere Zeile, beendet wird nichts), **Fragen** oder **Sitzung beenden**. Von sich aus beendet er nie ein Spiel, wenn man das nicht gewählt hat, und dann in denselben zwei Schritten wie **beenden**. Die vier Schwellen stehen in `launcher.json` (`guardWarnRam`, `guardWarnCommit`, `guardActRam`, `guardActCommit`, in GB; 0 schaltet eine ab).
- **Einfrier-Wächter**: Eine Laufzeit dieser Familie schreibt eine Warnung mit einer Dauer, wenn eine einzelne Übergabe an den Grafiktreiber lange braucht (`slow host submission ms=…`); mehrere lange hintereinander sind das, was ein stehender Desktop in ihren Zeilen ist. Der Launcher liest diese Zeilen mit, solange eine Sitzung läuft. Bei drei, die eine Sekunde oder mehr nennen, innerhalb von 30 Sekunden sagt er das im Zeilenfeld und tut, was für den Speicherwächter gewählt ist: **Nur warnen** (die Voreinstellung), **Fragen** oder **Sitzung beenden**. Er meldet sich einmal je Episode: Solange solche Zeilen weiter kommen, und noch eine Minute nach der letzten, hat er es gesagt. Eine Zeile ohne Dauer zählt nicht, und ein Fork, der die Warnung anders formuliert, löst ihn nie aus.
- **Programmprüfung vor dem Start**: Wenn der Launcher die fertige Version eines Forks installiert oder einen Build von ihm abschließt, hält er das Programm des Forks mit Größe, Zeit und SHA-256 fest (in `launcher.json`, nicht im Ordner des Forks). Vor jedem Start sieht er das Programm wieder an und liest es nur dann ganz, wenn Größe oder Zeit anders sind. Ein Programm, das sich geändert hat oder fehlt, wird im Zeilenfeld gesagt, bevor irgendetwas startet (ein Schutzprogramm kann es entfernt oder verändert haben, oder ein Build ist unfertig), mit einer einzigen Frage: **Trotzdem starten**, **Nicht starten** oder, bei einem geänderten Programm, **Neuen Stand übernehmen** – die Antwort nach einem Build, den man selbst außerhalb des Launchers gemacht hat. Er repariert nichts und verweigert nie einen Start ohne diese Frage. Ein eigener Ordner, den der Launcher nie gebaut hat, hat keinen solchen Vermerk und wird nicht geprüft. (Eine Änderung, die Größe und Zeit der Datei beide behält, wird nicht gesehen.)
- **PlayStation-Controller als Xbox-Controller** (im Tab „Forks“, unter der Liste; von Haus aus aus): Eine Laufzeit dieser Familie liest Controller über XInput von Windows, und das kennt nur Xbox-Controller. Eingeschaltet legt der Launcher vor jedem Start eine Datei `xinput1_4.dll` neben das Programm des Forks; sie reicht Xbox-Controller durch, wie sie sind, und zeigt DualShock 4, DualSense und DualSense Edge (USB oder Bluetooth) als Xbox-Controller. Diese Datei gehört nicht zum Launcher: Sie ist ein quelloffener Zusatz aus einem anderen Projekt (pad-bridge aus [VILauncher](https://github.com/dazacode/vilauncher), GPL-3.0-or-later, siehe [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)). Beim ersten Einschalten fragt der Launcher, holt dann einmal `pad-bridge-1.zip` von seinen eigenen Releases auf GitHub, nimmt die Datei nur an, wenn ihre SHA-256-Prüfsumme die ist, die im Launcher steht, und packt sie nach `pad-bridge\` in seinem eigenen Ordner aus; gelingt das Holen nicht, kann man das Zip von Hand wählen, und es wird genauso geprüft. Vor dem Einschalten wird nichts geholt. Die Datei kommt nur neben ein 64-Bit-Programm, das `xinput1_4.dll` nennt, nie an die Stelle einer Datei dieses Namens, die nicht diese ist, und in einen eigenen Ordner nur nach einer Frage, die für diesen Ordner einmal gestellt wird; eine Zeile im Zeilenfeld sagt bei jedem Start, was getan wurde. Ein Fork, der PlayStation-Controller selbst liest, braucht sie nicht, und der Launcher lässt ein solches Programm in Ruhe, wo er es erkennt. Tastatur und Maus sind Sache des Forks. Manche Virenscanner sehen bei einer DLL dieses Namens neben einem Programm genauer hin. Ausschalten nimmt die Datei aus jedem Ordner wieder weg, in den sie gelegt wurde; **Zusatz entfernen** löscht auch das geholte Paket.
- Deutsch und Englisch, oben rechts umschaltbar.

**Forks**: mehrere Forks nebeneinander.

![Der Tab „Forks“](docs/screenshots/forks.de.png)

- Die öffentliche Projektliste von [PortWatch](https://portwatch-vi.xyz) mit dem, was dort über jedes Projekt steht (Bildrate, Grafikkarten, für die es gemacht ist, wie weit es kommt). Projekte ohne öffentliches Repository werden weggelassen.
- Projekte mit DLSS oder Frame Generation sind markiert, getrennt für NVIDIA (DLSS, DLSS Frame Generation) und für AMDs FSR 3 Frame Generation, die auf jeder Karte läuft. Vor dem Bauen stammen die Marken aus der Beschreibung bei PortWatch, danach aus dem gebauten Programm.
- Ein gewähltes Projekt wird in drei Teilen gezeigt: **Übersicht** (wie weit es laut PortWatch ist: die erreichten Schritte, seine Noten für Story, Bild, Stabilität und Bildrate als Balken, was geht und was noch hakt), **Allgemein** (was man hier damit tun kann, sein Stand, der belegte Platz, was es auf dem eigenen PC geschafft hat) und **Einstellungen** (seine eigenen).
- Jeden Fork über seinen Git-Link hinzufügen (`https://…` oder `owner/name`) oder einen eigenen Ordner.
- **Die eigene Liste des Launchers** (`launcher-forks.json` neben den Skripten) nennt selbst Projekte, mit dem, was sie von jedem weiß: für wessen Karten es gemacht ist und was es braucht, ein Hinweis, wie es gebaut wird, und eine Version, auf die es festgelegt ist. Sie kommt leer: Von sich aus nennt der Launcher kein Projekt. Was PortWatch zu einem Projekt sagt, bleibt das, was von ihm gezeigt wird, und was man selbst für ein Projekt eingestellt hat, geht vor dem, was die Liste sagt. Fehlt die Datei oder lässt sie sich nicht lesen, sagt das die Zeile unter der Liste, und die eingebaute (leere) Liste tritt an ihre Stelle. Siehe [Die eigene Liste des Launchers](#die-eigene-liste-des-launchers).
- **Für diesen PC empfohlen**: Von den Projekten, zu denen die eigene Liste des Launchers Angaben macht, wird höchstens eines markiert, nämlich das, dessen Angaben (Hersteller der Karte, Speicher der Karte, Arbeitsspeicher, Windows-Build) alle zu dem passen, was der PC-Check gefunden hat; bei dem Projekt steht, welche Angaben das sind und was der eigene PC hat. Vor einem PC-Check und wo kein Eintrag passt, wird nichts markiert, und ein Projekt, zu dem die Liste keine solchen Angaben macht, wird nie markiert.
- **Diese Version festlegen** hält ein Projekt auf der Version, die installiert ist: eine fertige Version mit ihrem Release, ihrer Datei und deren SHA-256 (aus ihrem Installationsvermerk), einen Checkout mit seinem Commit. Die Datei eines festgelegten Release wird vor dem Entpacken mit der festgelegten SHA-256 verglichen, und eine Datei mit anderer Prüfsumme wird nicht installiert, gleich welche Prüfsumme GitHub für sie nennt. Auf einen festgelegten Commit setzt **Aktualisieren** die Kopie, und eine Kopie, die nicht auf diesem Commit steht, wird nicht gebaut. In der Zeile des Projekts und bei ihm steht, worauf es festgelegt ist; **Wieder dem Zweig folgen** (bei einem Release: **Wieder der neuesten Version folgen**) hebt die Festlegung auf. Auch die eigene Liste des Launchers kann ein Projekt festlegen: Die eigene Festlegung geht vor, und wer eine Festlegung aufhebt, hebt auch die der Liste auf.
- **Herunterladen und bauen** klont ein Projekt in den gewählten Installationsordner und baut es. Git, Rust und die C++-Buildtools werden gesucht; was fehlt, wird auf Wunsch mit winget installiert.
- **Fertige Version laden**: Veröffentlicht ein Projekt sein Programm fertig gebaut (ein Release auf GitHub mit einer `.exe` oder einem `.zip`), bietet der Launcher an, stattdessen das zu holen. Dann braucht es keine Werkzeuge zum Bauen. Die Datei wird gegen die Prüfsumme geprüft, die GitHub für sie nennt, und der Launcher fragt vorher nach: So ein Programm hat das Projekt selbst gebaut, es entsteht nicht auf dem eigenen PC aus dem einsehbaren Quelltext. Nennt GitHub für die Datei keine Prüfsumme, fragt der Launcher ein zweites Mal, bevor er etwas installiert, das er nicht prüfen kann, und nennt danach die SHA-256 der Datei. Einem Projekt, das auf ein Release festgelegt ist, wird dieses Release angeboten und kein anderes, und die festgelegte SHA-256 ist seine Prüfung (siehe **Diese Version festlegen**).
- Eine fertige Version wird neben der vorhandenen entpackt und tritt in einem Schritt an ihre Stelle; die vorige bleibt als `<Ordner>.old` liegen, und **Zur vorigen Version** tauscht die beiden (und tauscht sie wieder zurück). Scheitert ein Schritt, etwa weil das Programm noch läuft, liegt danach wieder, was installiert war, und der Launcher sagt, warum. Jede Version trägt einen kleinen Vermerk, was sie ist (`launcher-install.json`: das Release, woher die Datei kam, wann, ihre SHA-256, ob sie mit einer veröffentlichten Prüfsumme verglichen wurde, und die SHA-256, auf die das Projekt festgelegt war, falls es das war).
- **Nur herunterladen** holt den Quelltext eines Projekts, ohne ihn zu bauen – zum Ansehen, bevor irgendetwas davon läuft.
- Skripte, die ein Fork mitbringt, um bereitzustellen, was nicht in seinem Quelltext liegt (eine getrennt gelieferte Datei, die DLSS-Dateien des Kartenherstellers), werden bei ihm angeboten und laufen in einem eigenen Fenster.
- Ein Projekt, dessen Quelltext eine Datei einbindet, die nicht im Repository liegt, wird nach dem Herunterladen erkannt: Es wird nicht gebaut (der Build könnte nur scheitern), der Launcher nennt die fehlende Datei und das Skript des Forks, das sie liefert, und bietet das Bauen an, sobald sie da ist.
- **Verwenden** macht einen Fork zu dem, den der Tab „Spielen“ vorbereitet und startet. **Auf Updates prüfen** fragt die Repositories nach neueren Fassungen (nicht bei einem Projekt, das auf einen Commit festgelegt ist) und sieht auch nach dem Update des Launchers selbst, ob er das beim Start tut oder nicht (siehe [Updates](#updates)).
- **Netzwerk (freiwillig)**: Bei den Einstellungen eines Forks und in den Einzelheiten der Vorbereitung sagt der Launcher, ob die Windows-Firewall das Programm dieses Forks blockiert (das liest er nur, dafür braucht es keine Rechte). **Netzwerkzugriff sperren (Administrator)** legt zwei Firewall-Regeln an, ein- und ausgehend, für genau diesen einen Programmpfad; Windows fragt dafür nach Administratorrechten, einmal je Pfad. **Sperre aufheben** nimmt sie wieder weg. Zum Starten ist die Sperre nie nötig, und von sich aus fragt der Launcher nie nach diesen Rechten. Ein Fork, der zur Laufzeit eigene Dateien nachlädt (etwa die DLSS-Dateien des Kartenherstellers), ist dann davon abgeschnitten, und ein Build in einem anderen Ordner ist nicht erfasst. Von Hand, aus einer Administrator-PowerShell: `launcher-firewall.ps1 -Exe <Pfad> [-Remove]`. Was der Knopf mit diesen Rechten ausführt, ist der Text von `launcher-firewall.ps1`, wie der Launcher ihn gelesen hat, in der Befehlszeile übergeben, und nur, wenn die Datei noch die ist, die der Launcher bei seinem Start vorgefunden hat (an ihrer SHA-256): In den Ordner des Launchers kann man selbst schreiben, deshalb wird dem Programm mit den Rechten keine Datei daraus genannt. Wurde die Datei seitdem geändert oder ersetzt (auch durch ein Update des Launchers), sagt der Knopf das und tut nichts, bis der Launcher neu geöffnet ist.
- **Windows 10**: Die Laufzeiten brauchen ein neueres Direct3D 12, als Windows 10 mitbringt, und bringen es als `D3D12Core.dll` (Microsofts Agility SDK) in einem Ordner neben ihrem Programm mit. Unter Windows 10 sucht der Launcher diese Datei im Ordner des Programms eines Forks und eine Ebene darunter, und wo sie nicht liegt, sagt er das: beim Fork (unter STAND, mit dem eigenen Skript des Forks dafür, wenn er eines hat), im Tab „PC-Check“ und unter der Vorbereitung. Er sagt es nur. Er lädt und kopiert so eine Datei nie. Unter Windows 11 wird nichts gesagt.
- **Bei dir gemessen**: Während das Spiel läuft, liest der Launcher die Bildraten mit, die die Laufzeit meldet. Zu jedem Fork merkt er sich den Durchschnitt, die Spielzeit und dasselbe noch einmal für jede Einstellung, mit der gespielt wurde. So sieht man, welcher Fork mit welchen Einstellungen bei einem selbst am schnellsten ist. Neben dem Durchschnitt stehen die Werte der letzten Sitzung, für den Fork und für jede Einstellung: der Median, die unteren 5 % (der Mittelwert des schlechtesten Zwanzigstels der Messwerte) und der schlechteste Wert – sie sagen, wie gleichmäßig es lief, nicht nur, wie schnell.

**Spielstände**: der eigene des Forks und die des Launchers nebeneinander.

![Der Tab „Spielstände“](docs/screenshots/saves.de.png)

- Einen neuen anlegen (das Spiel beginnt von vorn), einen kopieren, umbenennen oder löschen und wählen, welchen der nächste Start benutzt.
- **Ausgewählt ist nicht in Verwendung.** Ein Klick auf eine Zeile wählt einen Spielstand nur aus, zum Kopieren, Umbenennen oder Löschen. Der nächste Start benutzt ihn nach **Diesen verwenden**, nach einem Doppelklick auf seine Zeile oder nach einem Klick auf seinen Chip im Tab „Spielen“. Solange der ausgewählte Spielstand nicht der verwendete ist, sagt der Tab das in seiner Zeile und unter diesem Knopf und nennt den, den der nächste Start nimmt; eine Sitzung, die dann gestartet wird, sagt es auch im Zeilenfeld.
- Ein Ordner, den man selbst unter `saves\` legt, ist ein Spielstand wie die anderen: Er steht in der Liste, sobald das Fenster wieder nach vorn kommt oder der Tab geöffnet wird, und ist erst in Verwendung, wenn man ihn wählt.
- **Ein falsch aufgebauter Ordner wird in Ordnung gebracht.** Das Spiel liest einen Spielstand nur unter `<Spielstand>\<Titel-ID>\saves\<Benutzer>\…`. Ein aus einem Archiv entpackter Spielstand hat oft eine Ordner-Ebene zu viel, oder ihm fehlen oben Ebenen; das Spiel findet dann nichts und beginnt von vorn – das ist der übliche Grund hinter „mein Spielstand wird nicht benutzt“. Der Launcher sieht nach, wie der Ordner jedes Spielstands aufgebaut ist, und sagt, was er findet: in der Zeile des Spielstands und unter seiner Größe. Wo er weiß, was wohin gehört, schiebt er die Ordner an ihren Platz: von selbst, wenn der Spielstand in Verwendung genommen wird, vor einem Start und nach einem Import, und mit **Beheben** bei einem, der nur ausgewählt ist. Bevor etwas verschoben wird, kommt der ganze Ordner, wie er ist, zu den Sicherungen (er steht dort, wenn der Spielstand ausgewählt ist, und lässt sich zurückholen); solange eine Laufzeit läuft, wird nichts verschoben; und scheitert ein Schritt, liegt danach alles wieder, wie es war. Bis es behoben ist, wird ein Spielstand mit einer Ebene zu viel trotzdem gefunden: Der Launcher übergibt den inneren Ordner. Was er nicht wissen kann, rät er nicht: Container, die ohne den Ordner ihrer Konfiguration im Ordner liegen, zwei Speicherstände in einem Ordner oder Speicherstände im Ordner eines anderen Benutzers als dem, den die Laufzeit liest, werden gesagt und nicht verschoben.
- **Export und Import (.zip)**: **Exportieren** packt den ausgewählten Spielstand in ein Zip, aufgebaut, wie das Spiel ihn liest (`<Titel-ID>\saves\…` an der Wurzel), und nur mit den Speicherständen: Logs, Absturzabbilder und die Bildeinstellungen des eigenen PCs bleiben draußen. **Importieren** packt ein solches Zip in einen neuen Spielstand aus, der wie die Datei heißt (nie über einen vorhandenen), sieht sich jeden Eintrag an, bevor etwas ausgepackt wird, bringt den Ordner in Ordnung, wo das nötig ist, und wählt den neuen Spielstand aus, ohne ihn in Verwendung zu nehmen.
- Beide Startknöpfe, der große und **Starten** in der Zeile eines Forks, gehen denselben Weg und nehmen den Spielstand, der **in Verwendung** ist. Der Titel lädt einen Spielstand nicht von selbst: An seinem Startbildschirm (ACCOUNT PICKER / PLAYER) wartet er auf A am Controller oder auf Enter und macht dann mit dem neuesten Speicherstand des Ordners weiter, den er bekommen hat.
- Einen Spielstand übernehmen, den eine Laufzeit auf dem PC schon hat, als Kopie; das Original bleibt, wie es ist. Weitere Profile, die der eigene Launcher einer Laufzeit daneben anlegt (`data-profile2` und so weiter), stehen ebenfalls dort, jedes mit seinem Namen.
- Ein gelöschter Spielstand wird in einen Ordner daneben verschoben, nicht vernichtet.
- **Sicherung vor jedem Start**: Bevor eine Sitzung beginnt, werden die Speicherstände des gewählten Forks (was in den Ordnern `saves` seines Datenordners liegt) nach `save-backups\<Fork>\<Datum>-<Uhrzeit>` kopiert, mit einer `manifest.json`, die jede Datei mit Größe und SHA-256 nennt. Die Kopie wird noch einmal gelesen und verglichen; stimmt sie nicht, wird sie entfernt, das Zeilenfeld sagt es, und das Spiel startet trotzdem. Speicherstände, die seit der letzten Sicherung unverändert sind, werden nicht noch einmal kopiert. Von jedem Fork bleiben die neuesten zehn Sicherungen (1 bis 50); diese Zahl und ein Schalter zum Abstellen stehen in diesem Tab, dazu ein Knopf, der den Ordner öffnet.
- **Sicherung zurückholen**: Darunter listet der Tab die Sicherungen des gewählten Forks, die neueste zuerst. Eine anklicken und **Gewählte Sicherung zurückholen** drücken. Die Frage nennt genau den Ordner, in den die Dateien kommen (den Datenordner des Forks, wie der Launcher ihn kennt), und wann die Sicherung gemacht wurde. Dann werden zuerst die Spielstände, wie sie jetzt sind, auf dieselbe Weise gesichert; die Dateien der Sicherung werden in einen Ordner neben jedem Ordner `saves` kopiert und jede mit Größe und SHA-256 aus ihrer `manifest.json` verglichen; und erst wenn alle stimmen, tauschen die Ordner die Plätze (der bisherige bleibt liegen, bis der neue an seinem Platz ist). Scheitert etwas – eine Datei, die nicht stimmt, oder ein Spielstand, den ein anderes Programm offen hat –, liegt danach alles wieder, wie es war, und der Launcher sagt, warum. Solange eine Laufzeit läuft, wird es abgelehnt, und in den Ordner des Spiels selbst wird nie geschrieben. Ein Ordner `saves`, von dem die Sicherung nichts hat, bleibt unberührt.

**PC-Check**: was der Rechner hat und was er voraussichtlich schafft.

![Der Tab „PC-Check“](docs/screenshots/pc-check.de.png)

- Liest Windows, Prozessor, Arbeitsspeicher, Grafikkarte samt ihrem Speicher und den freien Platz und misst etwa eine Sekunde lang einen Prozessorkern. Er läuft, wenn man **PC prüfen** drückt, im Hintergrund und mit einem Balken, der zeigt, wie weit er ist; das Ergebnis wird aufbewahrt und beim nächsten Mal wieder gezeigt.
- **Direct3D 12**: fragt Windows, ob sich auf der Karte, die es zuerst nimmt, ein Direct3D-12-Gerät (Funktionsebene 12_0) anlegen ließe. Für die Frage wird keines angelegt. Ist die Antwort nein, sagen es der Tab und die Vorbereitung im Tab „Spielen“: Grafiktreiber und Windows aktualisieren; die Laufzeit braucht eine Karte, die Direct3D 12 mit Mesh-Shadern kann. (Die Mesh-Shader selbst werden nicht geprüft.)
- Unter **Windows 10** sagt er anstelle des allgemeinen Hinweises, wenn beim Programm des verwendeten Forks keine `D3D12Core.dll` liegt (siehe Tab „Forks“).
- **Karte für die Laufzeit**: auf einem Rechner mit mehr als einer Grafikkarte, welche davon die Laufzeit benutzt – bei einem Fork, dessen Programm einen Schalter dafür hat. Hat er keinen, öffnet ein Knopf die Windows-eigene Einstellung dafür.
- Sagt, was von außen Zwischenbilder dazurechnen kann, bei jedem Fork: die des Treibers für die eigene Karte (NVIDIA Smooth Motion, AMD Fluid Motion Frames) samt dem Ort, wo man sie einschaltet, und Lossless Scaling, das der Launcher zusammen mit dem Spiel öffnen kann, wenn es installiert ist.
- Empfiehlt ein Profil, nennt grob die zu erwartenden Bildraten und stellt es mit einem Klick ein. Die Schätzung stammt aus einer Messreihe (im Fenster genannt) und sagt das auch. Sobald man gespielt hat, stehen an ihrer Stelle die eigenen Messwerte.

**Verlauf**: was man mit dem Launcher gemacht hat, das Neueste zuerst: jede Sitzung mit Fork, Dauer, durchschnittlicher Bildrate und Einstellungen (und dem Fehler, mit dem sie endete, wenn es einen gab), Downloads und Builds, Prüfungen der Spieldateien, Wechsel von Fork und Spielstand. Eine Sitzung hat außerdem eine Zeile mit Werten jenseits des Durchschnitts: dem Median, den unteren 5 % (dem Mittelwert des schlechtesten Zwanzigstels ihrer Messwerte, mindestens eines Messwerts), dem schlechtesten Wert und der Zeit, die die Laufzeit vom Start bis zu ihrer ersten Bildrate gebraucht hat. Sitzungen aus der Zeit davor werden gezeigt wie immer. (In `history.json` sind das der neunte bis zwölfte Wert im Eintrag einer Sitzung, hinter den acht, die er immer hatte: Ein älterer Launcher liest die Datei wie bisher und behält sie beim Schreiben.)

![Der Tab „Verlauf“](docs/screenshots/history.de.png)

**Logs packen**, im selben Tab, schreibt `VIctory-logs-<Datum>-<Uhrzeit>.zip` auf den Desktop, zum Weitergeben an jemanden, der hilft: die Zeilen der Schritte des Launchers, den Verlauf, die neuesten Protokolle der Laufzeit des gewählten Forks (Schalter „Sitzung protokollieren“; von einer Datei über 200 MB nur die letzten 200 MB), eine `system.txt` (Windows, Prozessor, Arbeitsspeicher, Grafikkarte und Treiber; kein Rechner- oder Benutzername, keine Seriennummern, keine Netzwerkadressen) und eine `MANIFEST.txt`, die sagt, wie viel in jeder Datei ersetzt wurde. In jeder Datei wird der Pfad des Benutzerordners zu `%USERPROFILE%` (geschrieben mit `\`, `\\` oder `/`), der Benutzername zu `<user>`, der Rechnername zu `<pc>` und der Spielordner zu `<game>`; die beiden Namen nur dort, wo sie als eigenes Wort stehen. Spieldateien, Spielstände und Speicherabbilder kommen nicht hinein, und gesendet wird nichts. Vor dem Weitergeben ins ZIP sehen: In einem Protokoll kann stehen, was keine Regel kennt.

Rückfragen des Launchers (vor einem Download, vor dem Löschen) kommen in seinem eigenen Aussehen, nicht als Windows-Dialog.

![Eine Rückfrage vor dem Herunterladen](docs/screenshots/ask.de.png)

## Voraussetzungen

- Windows 10 oder 11, 64 Bit. (Windows PowerShell 5.1 und das .NET Framework 4.x sind dabei.)
- Ein eigenes Exemplar des Spiels.
- Zum Bauen eines Forks aus dem Quelltext: Git, Rust und die C++-Buildtools von Visual Studio. Der Tab „Forks“ installiert auf Wunsch, was fehlt. Ein Build dauert einige Minuten und braucht mehrere GB Platz.

## Herunterladen und starten

1. Dieses Repository herunterladen (grüner Knopf **Code**, **Download ZIP**) und irgendwohin entpacken, oder mit `git clone` holen.
2. **`launcher.cmd`** doppelklicken. Mehr braucht es nicht.

Wer den Launcher als eigenes Programm haben möchte (ein Prozess, eigenes Symbol in der Taskleiste, kein Konsolenfenster), baut einmal `VIctory-Launcher.exe`, siehe unten. `launcher.cmd` startet das Programm, wenn es da ist.

### Das Programm bauen

```powershell
powershell -ExecutionPolicy Bypass -File build.ps1
```

Das braucht nichts außer Windows: Es benutzt den C#-Compiler des .NET Frameworks, der schon da ist. Es schreibt `VIctory-Launcher.exe` (etwa 20 KB) und `launcher.ico` neben die Skripte. Das Programm führt nur `launcher.ps1` aus; die anderen Dateien müssen daneben liegen bleiben (die übrigen `launcher-*.ps1`, `launcher-forks.json` und `checksums`).

Das Programm ist nicht signiert; Windows SmartScreen fragt deshalb beim ersten Mal womöglich nach („Weitere Informationen“, „Trotzdem ausführen“). Wer das nicht möchte, nimmt `launcher.cmd` ohne zu bauen.

### Virenscanner und das Programm

Manche Scanner, die eine Datei nach ihrer Form beurteilen, melden `VIctory-Launcher.exe` (eine Handvoll der Scanner bei VirusTotal; keiner nennt eine bekannte Bedrohung). Der Grund ist, was sie ist: ein sehr kleines, unsigniertes Programm, das nichts tut, als die Engine von Windows PowerShell zu laden und das Skript daneben auszuführen – so sieht auch eine Art von Schadsoftware aus. Ihr ganzer Quelltext ist [`launcher-host.cs`](launcher-host.cs), rund achtzig Zeilen, und [`build.ps1`](build.ps1) baut sie in zwei Sekunden auf dem eigenen PC, mit dem Compiler, den Windows mitbringt.

Man braucht sie nicht. `launcher.cmd` startet denselben Launcher ohne sie, und zu jedem Release gibt es ein zweites Paket ohne das Programm (`…-scripts.zip`). Wenn der eigene Scanner anschlägt: dieses nehmen, oder die `.exe` löschen.

## Erster Start, Schritt für Schritt

Der Launcher öffnet sich auf der Seite **Erste Schritte**; sie zeigt diese Schritte mit je einem Knopf:

1. **Spiel**: im Tab „Spielen“ neben SPIEL auf **…** drücken und die ausführbare Datei des eigenen Exemplars wählen. (Sie darf überall liegen: direkt auf einem Laufwerk oder in einem Ordner mit `[` oder `]` im Namen.)
2. **Werkzeuge**: nur wenn ein Fork aus dem Quelltext gebaut werden soll und etwas fehlt: **Fehlende installieren** (Git, Rust, die C++-Buildtools; Windows fragt jeweils um Erlaubnis).
3. **Fork**: den Tab **Forks** öffnen.
   - Noch kein Fork da? Ein Projekt anklicken, **Herunterladen und bauen** drücken, bestätigen und den Build abwarten. Vorher unten den Installationsordner wählen, wenn es ein anderes Laufwerk sein soll.
   - Schon einer vorhanden? **+ Eigener Ordner…** drücken und seinen Ordner wählen (den mit `target\…\victory.exe`).
   - Dann **Verwenden** drücken.
4. **PC-Check**: den Tab öffnen, **PC prüfen** drücken, lesen, und **Empfehlung übernehmen** drücken, wenn sie passt.
5. **Vorbereiten**: zurück im Tab „Spielen“ **Alles vorbereiten** drücken (einmal je Fork; der Balken zeigt, wie weit es ist).
6. Wer mag: **Spieldateien prüfen**.
7. **Spiel starten**. Die ersten sonstigen Zeilen der Laufzeit erscheinen im Kasten; unter dem Startknopf stehen währenddessen die Bildrate und der Durchschnitt.

## Updates

Weichen die Dateien des Launchers von dem ab, was dieses Projekt auf GitHub hat, erscheint oben rechts der Knopf **Launcher-Update**. Verändert wird nichts, bevor man ihn drückt und die Frage mit Ja beantwortet. Wonach er sich richtet, hängt davon ab, was man heruntergeladen hat:

- **Das fertige Paket eines Releases** (das ZIP mit `VIctory-Launcher.exe`): richtet sich nach dem **neuesten Release**.
- **Der Code als ZIP** (das Repository, mit `build.ps1` und `launcher-host.cs`): richtet sich nach dem **neuesten Stand** des Repositorys.

In beiden Fällen vergleicht der Launcher jede seiner Dateien mit der Prüfsumme, die GitHub in diesem Stand von ihr hat, holt die abweichenden und neu hinzugekommene Skripte (und die eigene Liste des Launchers, `launcher-forks.json`, wo sie fehlt), prüft jede gegen diese Prüfsumme und ersetzt sie erst dann. Eigene Änderungen an diesen Dateien gehen verloren; Einstellungen, Spielstände, Verlauf und Forks werden nicht angefasst. Dateien, die man nicht hat und die der Launcher nicht ausführt (die Bilder dieser Seite, der Quelltext des Programms), werden nicht geholt, und eine Datei, die es im Projekt nicht mehr gibt, bleibt liegen.

- **Mit Git geklont:** Das Update ist `git pull --ff-only`. Ein Klon, der GitHub voraus ist, bleibt, wie er ist, und einen mit eigenen Änderungen aktualisiert man selbst.
- **In einem Fork** (`scripts\`): Der Launcher kommt mit diesem Fork und aktualisiert sich nicht selbst.

Was das Release über sich sagt (sein Text auf GitHub, der Teil in der Sprache des Fensters), steht in der Rückfrage – so weiß man, was das Update bringt, bevor man es nimmt.

Danach bietet er einen Neustart an. `VIctory-Launcher.exe` führt nur die Skripte aus und muss sich deshalb nicht ändern; sie wird bei diesem Neustart neu gebaut, wo `build.ps1` und `launcher-host.cs` daneben liegen.

**Beim Start nach Updates sehen** (ein Schalter unten im Tab „Forks“, von Haus aus an; `updateCheck` in `launcher.json`): Ist er aus, fragt der Launcher GitHub nichts, wenn sein Fenster aufgeht. **Auf Updates prüfen** im selben Tab sieht dann nach dem Update des Launchers, wenn man es drückt, und sagt im Zeilenfeld, was es gefunden hat.

## In einem Fork benutzen

Der Launcher kann auch im Repository eines Forks liegen. Dazu `launcher.ps1`, die anderen `launcher-*.ps1`, `launcher-host.cs`, `launcher.cmd`, `launcher-forks.json` und den Ordner `checksums` in den Ordner `scripts\` des Forks kopieren, und `build.ps1` als `scripts\build-launcher.ps1`. Von dort gestartet nimmt er diesen Fork von selbst, und der Build schreibt `VIctory-Launcher.exe` in den Ordner des Forks.

## Wie er mit jedem Fork zurechtkommt

Über einen Fork wird nichts angenommen. Wählt man einen, sieht der Launcher nach:

| Was | Wie |
| --- | --- |
| Das Programm | `target\diag`, `target\release` oder `target\debug\victory.exe` im Ordner (oder einen Ordner tiefer), oder `victory.exe` selbst; bei einem Projekt mit anders benanntem Programm das, was seine `Cargo.toml` startet |
| Schritte der Vorbereitung | die Befehle `shaders` und `warm`, wenn `victory --help` sie nennt; ausgeführt mit den festen Schaltern, die das Startskript des Forks setzt, weil der Shader-Cache eines Forks davon abhängen kann (ohne sie vorbereitet, würde das Spiel das Vorbereitete nicht benutzen) |
| Wie gestartet wird | `scripts\play-nvidia.ps1` oder `scripts\play.ps1` des Forks mit den Parametern, die dieses Skript hat; ohne Skript der eigene Befehl des Programms, der ein Spiel startet, `play`, wo es den hat (der Start mit den eigenen Einstellungen des Forks), sonst `run` (dann `launch`, `start`), mit dem, was seine `--help`-Ausgabe nennt, und den Einstellungen als Umgebungsvariablen. Ein Programm, das als `<Programm> play <Spiel>` gestartet wird und in dessen Hilfe `--set <NAME=VALUE>` steht, verwirft die Variablen, die es erbt; ihm wird deshalb jeder Schalter als `--set NAME=WERT` übergeben |
| Welche Schalter es gibt | die Namen (`VICTORY_OUTPUT`, `VICTORY_DLSS`, …) werden im Programm des Forks gesucht. Die Bildrate wird in der Einheit übergeben, die das Programm kennt (`VICTORY_FRAME_INTERVAL_MS` oder dieselbe Zeit als `VICTORY_FRAME_INTERVAL_US`), und `VICTORY_FRAMEGEN_X` nur einem Programm, das es hat |
| DLSS und Frame Generation | die eigenen Schalter und Startskript-Parameter des Forks (`-Dlss`, `-FrameGen`), wenn er sie hat |
| Wie gebaut wird | was die eigene Liste des Launchers für das Projekt sagt, wenn sie es sagt; sonst was die README des Projekts sagt: das `cargo build …`, das sie nennt, und eigene Build-Skripte daneben (etwa eine Laufzeit, die ihre Engine mit einem Python-Skript holt und patcht); sonst der Build, den das Startskript von sich aus nimmt, sonst `cargo build --profile diag`, wo das Projekt dieses Profil hat, sonst `cargo build --release` |
| Seine Optionen | Schalter seines Startskripts oder des eigenen Befehls seines Programms, beim Projekt als Schalter zum Anklicken; ein Parameter, der einen von mehreren Werten nimmt (etwa `-Res` eines Startskripts mit `1440` oder `4k`), als Reihe zum Auswählen |

Ein Projekt muss also kein VIctory-Fork mit einer `victory.exe` sein: Eine Laufzeit mit eigenem Programm und eigenem Befehl wird so gebaut, verwendet und gestartet, wie sie es vorsieht. Was der Start eines Projekts über die Schalter des Fensters hinaus anbietet, steht bei ihm im Tab „Forks“, zusammen mit Feldern für weitere Argumente, weitere `VICTORY_…`-Schalter und eigene Build-Befehle.

Was als weitere Argumente eingetippt wird, wird nie als Befehl ausgeführt. Es wird so in Argumente zerlegt, wie Windows eine Befehlszeile zerlegt (Leerzeichen trennen, doppelte Anführungszeichen halten ein Argument mit Leerzeichen zusammen, `\"` ist ein Anführungszeichen darin), und jedes wird als der Text übergeben, der es ist: Ein `;`, `|`, `&`, ein Backtick oder `$(…)` darin ist nur ein Teil eines Arguments. Bei einem Fork mit Startskript bleibt ein Stück, das der Name eines Parameters ist (`-Name` oder `-Name:Wert`), einer. Die Zeile, die unten steht, ist die Zeile, die läuft.

Ein heruntergeladener Fork bekommt einen eigenen Ordner für seinen Shader-Cache, damit sich Forks ihre Caches nicht gegenseitig überschreiben. Ein eigener Ordner behält, was er von sich aus tut.

Ein Fork kann eigene Einstellungen aufbewahren und sie vor das stellen, womit er gestartet wird (etwa ein Fork mit einem Menü im Spiel, das seine Auswahl in eine Datei in seinem Ordner schreibt). Das kann der Launcher nicht übersteuern. Er sagt es im Tab „Spielen“, wenn er so eine Datei findet, und er zeigt, was das Startskript eines Forks vor dem Spiel meldet (fehlende Dateien, worauf es verzichtet), im Zeilenfeld mit `»` markiert. Wenn Frame Generation oder DLSS trotz Auswahl nicht angehen, zuerst dort nachsehen.

## Die eigene Liste des Launchers

`launcher-forks.json` liegt neben den Skripten und wird beim Start des Launchers gelesen. Sie ist die eigene Aussage des Launchers über Projekte, getrennt von der Liste von PortWatch und von dem, was man selbst hinzufügt: welche Projekte er nennt, und zu jedem, wofür es gemacht ist, was es braucht, wie es gebaut wird und auf welcher Version es gehalten wird. Sie kommt ohne Einträge und ändert von sich aus nichts; wer eine Kopie des Launchers pflegt, füllt sie.

```json
{
  "schema": 1,
  "forks": [
    {
      "repo": "owner/example",
      "name": "Example",
      "branch": "main",
      "gpu": ["nvidia"],
      "minVramGb": 8,
      "minRamGb": 16,
      "note": { "en": "A line said with the project.", "de": "Eine Zeile, die beim Projekt steht." },
      "build": "cargo build --release -p victory",
      "pin": { "tag": "v1.2.0", "asset": "example-win64.zip", "sha256": "<64 Hex-Ziffern>" }
    }
  ]
}
```

| Feld | |
| --- | --- |
| `repo` | `owner/name` auf GitHub; oder `url`, ein Git-Link mit `https://` zu einem Projekt, das nicht dort liegt. Eines von beiden ist nötig, und daran wird der Eintrag erkannt |
| `name` | wie es in der Liste heißt (sonst der Name des Repositorys) |
| `branch` | der Zweig, der heruntergeladen wird (sonst der des Projekts) |
| `gpu` | für wessen Karten es gemacht ist: `nvidia`, `amd`, `intel`, einer oder mehrere |
| `minVramGb`, `maxVramGb` | der Speicher der Karte, den es mindestens braucht, und der größte, für den es gedacht ist (ein Projekt für kleine Karten) |
| `minRamGb`, `minBuild` | der Arbeitsspeicher und der Build von Windows, die es mindestens braucht |
| `note` | eine Zeile, die beim Projekt steht: ein Text, oder einer je Sprache |
| `build` | wie es gebaut wird, wo man selbst nichts eingetragen hat: `cargo …`, oder ein eigenes `.py`, `.ps1` oder `.cmd` des Projekts in seinem Ordner; mehrere mit `;` getrennt |
| `pin` | die Version, auf der es gehalten wird: `tag`, `asset` und `sha256` eines Release, oder `commit` (alle 40 Ziffern) |

Felder, die der Launcher nicht kennt, werden übergangen. Ein Eintrag, der sich nicht so lesen lässt (kein schlichtes Repository, ein Wert anderer Art, eine Festlegung, die nicht vollständig ist), wird ausgelassen, und die Zeile unter der Liste sagt, wie viele es waren. Eine Datei, die keine solche Tabelle ist, oder die fehlt, wird gar nicht genommen: Die Zeile unter der Liste sagt es, und die eingebaute Liste, die leer ist, tritt an ihre Stelle. Nichts davon kann den Start des Launchers verhindern.

Wie die Listen zusammenkommen: Ein Projekt, das PortWatch nennt, wird mit dem gezeigt, was PortWatch dazu sagt, und die eigene Liste des Launchers gibt ihre Angaben, ihren Hinweis, ihren Build und ihre Festlegung dazu; ein Projekt, das nur die Liste des Launchers nennt, ist ein eigener Eintrag; und was man selbst für ein Projekt eingestellt hat (sein Zweig, seine Build-Befehle, seine Festlegung), geht vor dem, was eine der Listen sagt.

Welches Projekt als empfohlen markiert wird: von den Einträgen, die sagen, für wessen Karten sie sind oder wie viel Speicher der Karte sie wollen (`gpu`, `minVramGb`, `maxVramGb`), diejenigen, deren Angaben alle zu dem passen, was der PC-Check gefunden hat. Von mehreren der, der die meisten Angaben macht; von diesen der, der den meisten Speicher der Karte verlangt; von diesen der erste in der Datei. Die Speicher werden in ganzen GB verglichen, so wie der PC-Check sie zeigt.

## Prüfsummenlisten

In `checksums\*.txt` liegt je bekanntem Exemplar des Spiels eine Liste: je Datei eine Zeile `<sha256> <Bytes> <Pfad>`, dazu eine Titelzeile. Die Prüfung nimmt die Liste, die zum Exemplar passt (die meisten Dateien mit gleichen Namen und Größen). Passt keine, hält die erste Prüfung den Stand des Exemplars im Ordner des Launchers fest, und spätere Prüfungen vergleichen damit.

Eine Liste aus einem Exemplar erzeugen, dem man traut:

```powershell
powershell -ExecutionPolicy Bypass -File launcher.ps1 -MakeList checksums\mein-exemplar.txt -ListTitle "Mein Exemplar 1.0"
```

## Wo er etwas ablegt

Alles liegt unter `%LOCALAPPDATA%\VIctory-Launcher`:

| | |
| --- | --- |
| `launcher.json` | die eigenen Einstellungen, die bekannten Forks (bei einem, den der Launcher installiert oder gebaut hat, auch Größe, Zeit und SHA-256 seines Programms) und die Messwerte |
| `launcher.json.broken-<Datum>-<Uhrzeit>` | eine Einstellungsdatei, die der Launcher nicht lesen konnte: Sie wird beiseitegelegt, nicht überschrieben, und das Fenster sagt es |
| `forks\` | heruntergeladene Projekte (wenn kein anderer Installationsordner gewählt ist); eine fertige Version liegt in `<Projekt>-release`, die davor in `<Projekt>-release.old` |
| `cache\` | Shader-Caches heruntergeladener Forks |
| `saves\`, `saves-deleted\` | die Spielstände, die der Launcher verwaltet, und die gelöschten |
| `save-backups\<Fork>\<Datum>-<Uhrzeit>\` | die Sicherungen der Speicherstände eines Forks vor jedem Start, jede mit ihrer `manifest.json` |
| `history.json` | der Verlauf (die letzten 400 Einträge) |
| `history.json.broken-<Datum>-<Uhrzeit>` | ein Verlauf, den der Launcher nicht lesen konnte: beiseitegelegt wie die Einstellungsdatei, und das Fenster sagt es |
| `logs\` | Sitzungsprotokolle, wenn „Sitzung protokollieren“ an ist |
| `portwatch.json` | die zuletzt geladene Projektliste |

`launcher.json` und `history.json` werden zuerst in eine Datei daneben geschrieben und dann in einem Schritt an ihren Platz gesetzt: Ein Launcher, der beim Speichern beendet wird, oder ein volles Laufwerk hinterlässt so keine halbe Datei.

Nur das Log-Paket („Logs packen“) wird woandershin geschrieben: auf den Desktop, oder in diesen Ordner, wenn es keinen Desktop gibt.

Um den Launcher ganz zu entfernen, diesen Ordner und den des Launchers löschen.

## Was er im Netz tut

- Beim Öffnen des Tabs „Forks“ wird die Projektliste von portwatch-vi.xyz geholt (höchstens alle 15 Minuten).
- Git und winget laufen, wenn man die Knöpfe drückt, die sie brauchen.
- Sieht man sich im Tab „Forks“ ein Projekt an, fragt der Launcher GitHub, ob dieses Projekt ein Release mit einem fertigen Programm hat (eine Anfrage je Projekt, höchstens alle sechs Stunden).
- Beim Öffnen des Fensters fragt der Launcher GitHub, ob dieses Projekt einen anderen Stand hat als die Dateien auf dem eigenen PC (ein oder zwei Anfragen, die das Projekt nennen und sonst nichts) – es sei denn, man hat das mit **Beim Start nach Updates sehen** im Tab „Forks“ abgestellt: Dann geht beim Öffnen des Fensters nichts ins Netz. Siehe [Updates](#updates).

Sonst wird nichts gesendet oder geholt. Nichts über dich oder deinen PC verlässt den Rechner.

**Ein Projekt zu bauen heißt, dessen Programmcode auf dem eigenen PC auszuführen**, mit den eigenen Rechten – ebenso beim Starten. Der Launcher fragt vor dem ersten Herunterladen jedes Projekts nach. Nur Projekte bauen, denen man traut.

## Kommandozeile

| | |
| --- | --- |
| `-Prepare` | macht „Alles vorbereiten“ und schließt sich |
| `-Verify` | macht „Spieldateien prüfen“ und schließt sich |
| `-Start` | startet das Spiel mit den letzten Einstellungen und schließt sich, wenn die Sitzung endet |
| `-Install <owner/name oder https-Link>` | setzt ein Projekt auf die Liste und macht „Herunterladen und bauen“ (fragt vorher) |
| `-MakeList <Datei> [-ListTitle <Text>]` | schreibt die Prüfsummenliste des gewählten Spiels |
| `-SelfUpdate check` | sagt, ob die Dateien des Launchers von dem abweichen, was dieses Projekt auf GitHub hat (ohne Fenster) |
| `-SelfUpdate apply` | holt die abweichenden Dateien, ohne zu fragen (ohne Fenster) |

Sie gehen mit `VIctory-Launcher.exe`, `launcher.cmd` und `launcher.ps1` gleichermaßen.

## Für alle, die ihn ändern

Das Fenster ist WPF, gebaut aus dem XAML in `launcher.ps1`; `launcher-guide.ps1`, `launcher-forks.ps1`, `launcher-saves.ps1`, `launcher-pc.ps1` und `launcher-history.ps1` (je ein Tab) sowie `launcher-update.ps1` (das Netz und das Update) werden dort eingelesen; `launcher-firewall.ps1` nicht: Sein Text läuft mit Administratorrechten, wenn die Sperre verlangt wird (dieser PowerShell in der Befehlszeile übergeben, siehe **Netzwerk (freiwillig)** oben; es darf deshalb nicht fragen, wo es liegt). Wo immer der Launcher Windows PowerShell startet, nennt er das Programm mit seinem ganzen Pfad (`$PSHOME\powershell.exe`; in `launcher.cmd` `%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe`), nie mit einem Namen, der über `PATH` gesucht wird. Jeder Text steht in einer Tabelle, nach Schlüssel, in beiden Sprachen. Diese Schalter zeigen nichts an und starten nichts, sodass sich eine Änderung von der Kommandozeile prüfen lässt:

```powershell
# das Fenster als Bild (wie auf einem Desktop dieser Größe), nach „Klicks“ über Namen
powershell -ExecutionPolicy Bypass -File launcher.ps1 -Shot -ShotOut play.png -ShotSize 1280x700 -Poke "language=de,tab=forks"
# die ganze Zeile, die „Spiel starten“ PowerShell übergeben würde, und die Zusammenfassung
powershell -ExecutionPolicy Bypass -File launcher.ps1 -PrintStart -ConfigFile test.json -Poke "runtime=D:\forks\ein-fork,dlss=quality"
```

Zwei weitere für Bilder: `-Poke "windows=19045"` nimmt diese Zahl als Build von Windows (was unter Windows 10 gesagt wird), und `-Poke "ask=pinned"` mit `-Shot` rendert die Frage, bevor eine festgelegte Version geladen wird. Ebenso rendern `ask=restore`, `ask=program`, `ask=gone` und `ask=stall` die Fragen, bevor eine Sicherung zurückgeholt wird, vor einem Start mit einem Programm, das sich geändert hat oder fehlt, und die des Einfrier-Wächters; `stall=3/2.4` schreibt die Zeile des Einfrier-Wächters, `backup=<Name>` (nach `tab=saves`) wählt eine Sicherung in der Liste, `updates=off` stellt den Schalter für das Nachsehen beim Start, und `detail=end` rendert die scrollenden Teile der Tabs „Spielstände“ und „Forks“ an ihrem Ende.

Wer einen Fork dieses Launchers veröffentlicht, setzt `$selfRepo` oben in `launcher-update.ps1` auf das eigene Repository: Das Update fragt das dort genannte Projekt und würde den eigenen Nutzern sonst die Dateien von diesem hier anbieten.

Hintergrund und Symbol sind in den Skripten aus Formen und Verläufen gezeichnet. In diesem Repository gibt es kein Bild, Logo oder Artwork von irgendwem. Hinter das Fenster lässt sich ein eigenes Bild legen („Eigenes Hintergrundbild…“); es bleibt auf dem eigenen PC.

## Dank

- [VIctory](https://github.com/Marvisak/VIctory) von Marvisak und allen, die daran mitarbeiten, sowie den Autoren der Forks. Der Launcher enthält nichts von ihrem Code; er startet ihre Programme.
- Die Projektliste ist die von [PortWatch](https://portwatch-vi.xyz).
- Mehrere Builds nebeneinander zu halten, mit durchschnittlicher Bildrate, Spielzeit und Wahl des Spielstands, ist eine Idee aus dem [PalmVI Launcher](https://github.com/TheGameOnAddict/PalmVI_Launcher). Code daraus wird hier nicht verwendet.
- Die Sicherung der Spielstände vor dem Start, das Log-Paket mit seinen Ersetzungen, der Speicherwächter und die Firewall-Sperre sind Ideen aus dem Whiplash Launcher von JordanFromIT (MIT). Sie sind hier neu geschrieben; die beiden Teile zur Firewall folgen seinen Skripten eng, siehe [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
- Eine Sitzung über ein Job-Objekt zu beenden, nachdem ihre Fenster um das Schließen gebeten wurden, eine fertige Version neben der alten zu installieren, mit einem Weg zurück, die `MicrosoftGame.config` zu lesen, Schalter als `--set` an ein mit `play` gestartetes Programm zu übergeben, die eigene Liste des Launchers mit ihren Festlegungen, die Empfehlung aus den Angaben dieser Liste und der Blick nach der `D3D12Core.dll` unter Windows 10 folgen dem Launcher von [XSEmu](https://github.com/zortos293/XSEmu) (GPL-3.0-or-later), hier neu in PowerShell geschrieben; siehe [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

## Lizenz

GPL-3.0-or-later, siehe [LICENSE](LICENSE).
