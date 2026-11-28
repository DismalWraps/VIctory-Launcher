# VIctory Launcher

Ein Fenster, um [VIctory](https://github.com/Marvisak/VIctory) und seine Forks unter Windows herunterzuladen, zu bauen, vorzubereiten und zu starten – und um zu sehen, was jeder davon auf dem eigenen PC wirklich schafft.

*English: [README.md](README.md)*

![Der Tab „Spielen“](docs/screenshots/play.de.png)

Es muss nichts installiert sein: Der Launcher ist ein Skript für die Windows PowerShell, die jedes Windows mitbringt, mit einem kleinen Programm darum. Spieldateien sind nicht enthalten und werden nicht heruntergeladen. Man braucht sein eigenes Exemplar des Spiels.

## Was er kann

**Erste Schritte**: eine Seite, die vom leeren Launcher zum laufenden Spiel führt: Spiel wählen, Werkzeuge zum Bauen installieren, Fork wählen, PC prüfen, vorbereiten, starten. Jeder Schritt zeigt, ob er erledigt ist, und hat einen Knopf dorthin, wo er gemacht wird. Der Launcher öffnet sich auf dieser Seite, solange das Spiel oder ein Fork fehlt.

![Der erste Start](docs/screenshots/first-steps.de.png)

**Spielen**: die ausführbare Datei des eigenen Exemplars und einen Fork wählen, Profil, Bild, Licht und Spielstand einstellen, starten. Unten steht die Zeile, die ausgeführt wird – nichts passiert im Verborgenen.

- Angeboten werden nur Schalter, die der gewählte Fork wirklich hat. Der Launcher sieht dafür im Programm und im Startskript des Forks nach: DLSS und Frame Generation erscheinen bei einem Fork, der sie hat, die Bildgrößen nur bei einem, der sie annimmt.
- **Alles vorbereiten** übersetzt die Shader und wärmt die Pipelines vor, mit den Befehlen des Forks selbst und einem Fortschrittsbalken.
- Unter **Vorbereitung** steht nur, was noch zu tun oder anzusehen ist, oder eine Zeile, dass alles bereit ist; **Einzelheiten** zeigt jede Zeile (was übersetzt und vorgewärmt ist, die Größe des Treiber-Caches, wie der Fork gestartet wird, die letzte Prüfung der Spieldateien).
- **Last**: wie viel vom Rechner das Vorbereiten und Bauen nehmen darf. *Volle Kraft* nutzt alle Prozessorkerne; *Schonend* die Hälfte bei niedrigerer Priorität; *Im Hintergrund* ein Viertel bei der niedrigsten. Es dauert entsprechend länger, dafür bleibt der Rechner währenddessen benutzbar. Die Grafikkarte lässt sich von außen nicht drosseln; beim Vorwärmen rechnet aber vor allem ihr Treiber auf dem Prozessor.
- **Spieldateien prüfen** liest jede Datei des Exemplars und vergleicht ihre SHA-256-Prüfsumme mit einer Liste, die dem Launcher beiliegt. Es wird nie in den Spielordner geschrieben und nichts repariert.
- Eine Laufzeit, die noch läuft, hält den Startknopf gesperrt (das Spielfenster zu schließen beendet ihr Programm nicht immer). Der Launcher sagt das unter dem Knopf, und **beenden** dort beendet das Programm nach einer Rückfrage.
- **Spielstand**: den eigenen des Forks benutzen oder einen, den der Launcher verwaltet – den können dann alle Forks gemeinsam nutzen (hier gewählt, im Tab „Spielstände“ verwaltet).
- Deutsch und Englisch, oben rechts umschaltbar.

**Forks**: mehrere Forks nebeneinander.

![Der Tab „Forks“](docs/screenshots/forks.de.png)

- Die öffentliche Projektliste von [PortWatch](https://portwatch-vi.xyz) mit dem, was dort über jedes Projekt steht (Bildrate, Grafikkarten, für die es gemacht ist, wie weit es kommt). Projekte ohne öffentliches Repository werden weggelassen.
- Projekte mit DLSS oder Frame Generation sind markiert, getrennt für NVIDIA (DLSS, DLSS Frame Generation) und für AMDs FSR 3 Frame Generation, die auf jeder Karte läuft. Vor dem Bauen stammen die Marken aus der Beschreibung bei PortWatch, danach aus dem gebauten Programm.
- Ein gewähltes Projekt wird in drei Teilen gezeigt: **Übersicht** (wie weit es laut PortWatch ist: die erreichten Schritte, seine Noten für Story, Bild, Stabilität und Bildrate als Balken, was geht und was noch hakt), **Allgemein** (was man hier damit tun kann, sein Stand, der belegte Platz, was es auf dem eigenen PC geschafft hat) und **Einstellungen** (seine eigenen).
- Jeden Fork über seinen Git-Link hinzufügen (`https://…` oder `owner/name`) oder einen eigenen Ordner.
- **Herunterladen und bauen** klont ein Projekt in den gewählten Installationsordner und baut es. Git, Rust und die C++-Buildtools werden gesucht; was fehlt, wird auf Wunsch mit winget installiert.
- **Fertige Version laden**: Veröffentlicht ein Projekt sein Programm fertig gebaut (ein Release auf GitHub mit einer `.exe` oder einem `.zip`), bietet der Launcher an, stattdessen das zu holen. Dann braucht es keine Werkzeuge zum Bauen. Die Datei wird gegen die Prüfsumme geprüft, die GitHub für sie nennt, und der Launcher fragt vorher nach: So ein Programm hat das Projekt selbst gebaut, es entsteht nicht auf dem eigenen PC aus dem einsehbaren Quelltext.
- **Nur herunterladen** holt den Quelltext eines Projekts, ohne ihn zu bauen – zum Ansehen, bevor irgendetwas davon läuft.
- Skripte, die ein Fork mitbringt, um bereitzustellen, was nicht in seinem Quelltext liegt (eine getrennt gelieferte Datei, die DLSS-Dateien des Kartenherstellers), werden bei ihm angeboten und laufen in einem eigenen Fenster.
- Ein Projekt, dessen Quelltext eine Datei einbindet, die nicht im Repository liegt, wird nach dem Herunterladen erkannt: Es wird nicht gebaut (der Build könnte nur scheitern), der Launcher nennt die fehlende Datei und das Skript des Forks, das sie liefert, und bietet das Bauen an, sobald sie da ist.
- **Verwenden** macht einen Fork zu dem, den der Tab „Spielen“ vorbereitet und startet. **Auf Updates prüfen** fragt die Repositories nach neueren Fassungen.
- **Bei dir gemessen**: Während das Spiel läuft, liest der Launcher die Bildraten mit, die die Laufzeit meldet. Zu jedem Fork merkt er sich den Durchschnitt, die Spielzeit und dasselbe noch einmal für jede Einstellung, mit der gespielt wurde. So sieht man, welcher Fork mit welchen Einstellungen bei einem selbst am schnellsten ist.

**Spielstände**: der eigene des Forks und die des Launchers nebeneinander.

![Der Tab „Spielstände“](docs/screenshots/saves.de.png)

- Einen neuen anlegen (das Spiel beginnt von vorn), einen kopieren, umbenennen oder löschen und wählen, welchen der nächste Start benutzt.
- Einen Spielstand übernehmen, den eine Laufzeit auf dem PC schon hat, als Kopie; das Original bleibt, wie es ist.
- Ein gelöschter Spielstand wird in einen Ordner daneben verschoben, nicht vernichtet.

**PC-Check**: was der Rechner hat und was er voraussichtlich schafft.

![Der Tab „PC-Check“](docs/screenshots/pc-check.de.png)

- Liest Windows, Prozessor, Arbeitsspeicher, Grafikkarte samt ihrem Speicher und den freien Platz und misst etwa eine Sekunde lang einen Prozessorkern. Er läuft, wenn man **PC prüfen** drückt, im Hintergrund und mit einem Balken, der zeigt, wie weit er ist; das Ergebnis wird aufbewahrt und beim nächsten Mal wieder gezeigt.
- **Karte für die Laufzeit**: auf einem Rechner mit mehr als einer Grafikkarte, welche davon die Laufzeit benutzt – bei einem Fork, dessen Programm einen Schalter dafür hat. Hat er keinen, öffnet ein Knopf die Windows-eigene Einstellung dafür.
- Sagt, was von außen Zwischenbilder dazurechnen kann, bei jedem Fork: die des Treibers für die eigene Karte (NVIDIA Smooth Motion, AMD Fluid Motion Frames) samt dem Ort, wo man sie einschaltet, und Lossless Scaling, das der Launcher zusammen mit dem Spiel öffnen kann, wenn es installiert ist.
- Empfiehlt ein Profil, nennt grob die zu erwartenden Bildraten und stellt es mit einem Klick ein. Die Schätzung stammt aus einer Messreihe (im Fenster genannt) und sagt das auch. Sobald man gespielt hat, stehen an ihrer Stelle die eigenen Messwerte.

**Verlauf**: was man mit dem Launcher gemacht hat, das Neueste zuerst: jede Sitzung mit Fork, Dauer, durchschnittlicher Bildrate und Einstellungen, Downloads und Builds, Prüfungen der Spieldateien, Wechsel von Fork und Spielstand.

![Der Tab „Verlauf“](docs/screenshots/history.de.png)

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

Das braucht nichts außer Windows: Es benutzt den C#-Compiler des .NET Frameworks, der schon da ist. Es schreibt `VIctory-Launcher.exe` (etwa 20 KB) und `launcher.ico` neben die Skripte. Das Programm führt nur `launcher.ps1` aus; die anderen Dateien müssen daneben liegen bleiben (die übrigen `launcher-*.ps1` und `checksums`).

Das Programm ist nicht signiert; Windows SmartScreen fragt deshalb beim ersten Mal womöglich nach („Weitere Informationen“, „Trotzdem ausführen“). Wer das nicht möchte, nimmt `launcher.cmd` ohne zu bauen.

### Virenscanner und das Programm

Manche Scanner, die eine Datei nach ihrer Form beurteilen, melden `VIctory-Launcher.exe` (eine Handvoll der Scanner bei VirusTotal; keiner nennt eine bekannte Bedrohung). Der Grund ist, was sie ist: ein sehr kleines, unsigniertes Programm, das nichts tut, als die Engine von Windows PowerShell zu laden und das Skript daneben auszuführen – so sieht auch eine Art von Schadsoftware aus. Ihr ganzer Quelltext ist [`launcher-host.cs`](launcher-host.cs), rund achtzig Zeilen, und [`build.ps1`](build.ps1) baut sie in zwei Sekunden auf dem eigenen PC, mit dem Compiler, den Windows mitbringt.

Man braucht sie nicht. `launcher.cmd` startet denselben Launcher ohne sie, und zu jedem Release gibt es ein zweites Paket ohne das Programm (`…-scripts.zip`). Wenn der eigene Scanner anschlägt: dieses nehmen, oder die `.exe` löschen.

## Erster Start, Schritt für Schritt

Der Launcher öffnet sich auf der Seite **Erste Schritte**; sie zeigt diese Schritte mit je einem Knopf:

1. **Spiel**: im Tab „Spielen“ neben SPIEL auf **…** drücken und die ausführbare Datei des eigenen Exemplars wählen.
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

In beiden Fällen vergleicht der Launcher jede seiner Dateien mit der Prüfsumme, die GitHub in diesem Stand von ihr hat, holt die abweichenden und neu hinzugekommene Skripte, prüft jede gegen diese Prüfsumme und ersetzt sie erst dann. Eigene Änderungen an diesen Dateien gehen verloren; Einstellungen, Spielstände, Verlauf und Forks werden nicht angefasst. Dateien, die man nicht hat und die der Launcher nicht ausführt (die Bilder dieser Seite, der Quelltext des Programms), werden nicht geholt, und eine Datei, die es im Projekt nicht mehr gibt, bleibt liegen.

- **Mit Git geklont:** Das Update ist `git pull --ff-only`. Ein Klon, der GitHub voraus ist, bleibt, wie er ist, und einen mit eigenen Änderungen aktualisiert man selbst.
- **In einem Fork** (`scripts\`): Der Launcher kommt mit diesem Fork und aktualisiert sich nicht selbst.

Was das Release über sich sagt (sein Text auf GitHub, der Teil in der Sprache des Fensters), steht in der Rückfrage – so weiß man, was das Update bringt, bevor man es nimmt.

Danach bietet er einen Neustart an. `VIctory-Launcher.exe` führt nur die Skripte aus und muss sich deshalb nicht ändern; sie wird bei diesem Neustart neu gebaut, wo `build.ps1` und `launcher-host.cs` daneben liegen.

## In einem Fork benutzen

Der Launcher kann auch im Repository eines Forks liegen. Dazu `launcher.ps1`, die fünf anderen `launcher-*.ps1`, `launcher-host.cs`, `launcher.cmd` und den Ordner `checksums` in den Ordner `scripts\` des Forks kopieren, und `build.ps1` als `scripts\build-launcher.ps1`. Von dort gestartet nimmt er diesen Fork von selbst, und der Build schreibt `VIctory-Launcher.exe` in den Ordner des Forks.

## Wie er mit jedem Fork zurechtkommt

Über einen Fork wird nichts angenommen. Wählt man einen, sieht der Launcher nach:

| Was | Wie |
| --- | --- |
| Das Programm | `target\diag`, `target\release` oder `target\debug\victory.exe` im Ordner (oder einen Ordner tiefer), oder `victory.exe` selbst; bei einem Projekt mit anders benanntem Programm das, was seine `Cargo.toml` startet |
| Schritte der Vorbereitung | die Befehle `shaders` und `warm`, wenn `victory --help` sie nennt; ausgeführt mit den festen Schaltern, die das Startskript des Forks setzt, weil der Shader-Cache eines Forks davon abhängen kann (ohne sie vorbereitet, würde das Spiel das Vorbereitete nicht benutzen) |
| Wie gestartet wird | `scripts\play-nvidia.ps1` oder `scripts\play.ps1` des Forks mit den Parametern, die dieses Skript hat; ohne Skript der eigene Befehl des Programms, der ein Spiel startet (`run`, `play`, …), mit dem, was seine `--help`-Ausgabe nennt, und den Einstellungen als Umgebungsvariablen |
| Welche Schalter es gibt | die Namen (`VICTORY_OUTPUT`, `VICTORY_DLSS`, …) werden im Programm des Forks gesucht |
| DLSS und Frame Generation | die eigenen Schalter und Startskript-Parameter des Forks (`-Dlss`, `-FrameGen`), wenn er sie hat |
| Wie gebaut wird | was die README des Projekts sagt: das `cargo build …`, das sie nennt, und eigene Build-Skripte daneben (etwa eine Laufzeit, die ihre Engine mit einem Python-Skript holt und patcht); sonst der Build, den das Startskript von sich aus nimmt, sonst `cargo build --profile diag`, wo das Projekt dieses Profil hat, sonst `cargo build --release` |
| Seine Optionen | Schalter seines Startskripts oder des eigenen Befehls seines Programms, beim Projekt als Schalter zum Anklicken; ein Parameter, der einen von mehreren Werten nimmt (etwa `-Res` eines Startskripts mit `1440` oder `4k`), als Reihe zum Auswählen |

Ein Projekt muss also kein VIctory-Fork mit einer `victory.exe` sein: Eine Laufzeit mit eigenem Programm und eigenem Befehl wird so gebaut, verwendet und gestartet, wie sie es vorsieht. Was der Start eines Projekts über die Schalter des Fensters hinaus anbietet, steht bei ihm im Tab „Forks“, zusammen mit Feldern für weitere Argumente, weitere `VICTORY_…`-Schalter und eigene Build-Befehle.

Ein heruntergeladener Fork bekommt einen eigenen Ordner für seinen Shader-Cache, damit sich Forks ihre Caches nicht gegenseitig überschreiben. Ein eigener Ordner behält, was er von sich aus tut.

Ein Fork kann eigene Einstellungen aufbewahren und sie vor das stellen, womit er gestartet wird (etwa ein Fork mit einem Menü im Spiel, das seine Auswahl in eine Datei in seinem Ordner schreibt). Das kann der Launcher nicht übersteuern. Er sagt es im Tab „Spielen“, wenn er so eine Datei findet, und er zeigt, was das Startskript eines Forks vor dem Spiel meldet (fehlende Dateien, worauf es verzichtet), im Zeilenfeld mit `»` markiert. Wenn Frame Generation oder DLSS trotz Auswahl nicht angehen, zuerst dort nachsehen.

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
| `launcher.json` | die eigenen Einstellungen, die bekannten Forks und die Messwerte |
| `forks\` | heruntergeladene Projekte (wenn kein anderer Installationsordner gewählt ist) |
| `cache\` | Shader-Caches heruntergeladener Forks |
| `saves\`, `saves-deleted\` | die Spielstände, die der Launcher verwaltet, und die gelöschten |
| `history.json` | der Verlauf (die letzten 400 Einträge) |
| `logs\` | Sitzungsprotokolle, wenn „Sitzung protokollieren“ an ist |
| `portwatch.json` | die zuletzt geladene Projektliste |

Um den Launcher ganz zu entfernen, diesen Ordner und den des Launchers löschen.

## Was er im Netz tut

- Beim Öffnen des Tabs „Forks“ wird die Projektliste von portwatch-vi.xyz geholt (höchstens alle 15 Minuten).
- Git und winget laufen, wenn man die Knöpfe drückt, die sie brauchen.
- Sieht man sich im Tab „Forks“ ein Projekt an, fragt der Launcher GitHub, ob dieses Projekt ein Release mit einem fertigen Programm hat (eine Anfrage je Projekt, höchstens alle sechs Stunden).
- Beim Öffnen des Fensters fragt der Launcher GitHub, ob dieses Projekt einen anderen Stand hat als die Dateien auf dem eigenen PC (ein oder zwei Anfragen, die das Projekt nennen und sonst nichts). Siehe [Updates](#updates).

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

Das Fenster ist WPF, gebaut aus dem XAML in `launcher.ps1`; `launcher-guide.ps1`, `launcher-forks.ps1`, `launcher-saves.ps1`, `launcher-pc.ps1` und `launcher-history.ps1` (je ein Tab) sowie `launcher-update.ps1` (das Netz und das Update) werden dort eingelesen. Jeder Text steht in einer Tabelle, nach Schlüssel, in beiden Sprachen. Diese Schalter zeigen nichts an und starten nichts, sodass sich eine Änderung von der Kommandozeile prüfen lässt:

```powershell
# das Fenster als Bild (wie auf einem Desktop dieser Größe), nach „Klicks“ über Namen
powershell -ExecutionPolicy Bypass -File launcher.ps1 -Shot -ShotOut play.png -ShotSize 1280x700 -Poke "language=de,tab=forks"
# die Zeile, die „Spiel starten“ ausführen würde, und die Zusammenfassung
powershell -ExecutionPolicy Bypass -File launcher.ps1 -PrintStart -ConfigFile test.json -Poke "runtime=D:\forks\ein-fork,dlss=quality"
```

Wer einen Fork dieses Launchers veröffentlicht, setzt `$selfRepo` oben in `launcher-update.ps1` auf das eigene Repository: Das Update fragt das dort genannte Projekt und würde den eigenen Nutzern sonst die Dateien von diesem hier anbieten.

Hintergrund und Symbol sind in den Skripten aus Formen und Verläufen gezeichnet. In diesem Repository gibt es kein Bild, Logo oder Artwork von irgendwem. Hinter das Fenster lässt sich ein eigenes Bild legen („Eigenes Hintergrundbild…“); es bleibt auf dem eigenen PC.

## Dank

- [VIctory](https://github.com/Marvisak/VIctory) von Marvisak und allen, die daran mitarbeiten, sowie den Autoren der Forks. Der Launcher enthält nichts von ihrem Code; er startet ihre Programme.
- Die Projektliste ist die von [PortWatch](https://portwatch-vi.xyz).
- Mehrere Builds nebeneinander zu halten, mit durchschnittlicher Bildrate, Spielzeit und Wahl des Spielstands, ist eine Idee aus dem [PalmVI Launcher](https://github.com/TheGameOnAddict/PalmVI_Launcher). Code daraus wird hier nicht verwendet.

## Lizenz

GPL-3.0-or-later, siehe [LICENSE](LICENSE).
