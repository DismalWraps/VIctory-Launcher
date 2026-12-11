# VIctory Launcher für Linux (Vorschau)

Die Linux-Ausgabe des [VIctory Launchers](../README.de.md): ein Fenster, in dem du dein eigenes Exemplar des Spiels, einen Fork von [VIctory](https://github.com/Marvisak/VIctory), seine Einstellungen und einen Spielstand wählst und das **unveränderte Windows-Programm des Forks unter Proton** startest. Es sieht aus und arbeitet wie der Windows-Launcher, so weit diese erste Ausgabe reicht; was darin ist und was folgt, steht unten.

*English: [README.md](README.md)*

![Der Tab Spielen](docs/screenshots/play.de.png)

Es ist eine einzige Datei, ein AppImage: Zum Starten wird nichts installiert, und es sind keine Spieldateien enthalten oder werden heruntergeladen. Du brauchst dein eigenes Exemplar des Spiels.

**Das ist eine Vorschau.** Die Forks sind für Windows geschrieben. Dass ihre Windows-Programme unter Proton laufen, weiß man von wenigen Rechnern und kurzen Läufen (siehe die eigenen Notizen der Forks, etwa `docs/linux-proton.md` von VIctory-NVIDIA). Das Fenster und die Startschicht sind nur mit Stellvertreter-Programmen geprüft, nicht mit dem Spiel auf einer echten Grafikkarte: siehe [Was noch nicht geprüft ist](#was-noch-nicht-geprüft-ist). Für Tester: [TESTERS.md](TESTERS.md).

## Zwei Teile

**`victory-proton`**, die Startschicht: ein bash-Skript, das die `victory.exe` eines Forks unter Proton startet. Es lässt sich allein aus einem Terminal benutzen; das Fenster benutzt es für jeden Start, und die Zeile, die es ausführt, steht unten im Fenster.

- Es nimmt einen **Läufer** in dieser Reihenfolge und sagt, welchen: `umu-run` ([umu-launcher](https://github.com/Open-Wine-Components/umu-launcher)) mit einem Proton, das es findet oder das ihm genannt wird; sonst Steams Proton für sich (`PROTONPATH`, oder eines, das es findet); sonst einfaches `wine`, das es den letzten Ausweg nennt. Ein Proton wird in Steams Bibliotheken, in `compatibilitytools.d` (Steams, Flatpaks, des Systems) und im Datenordner gesucht und in der Reihenfolge genommen, in der larps Linux-Ausgabe es nimmt (unten): auf AMD zuerst ein Proton, das FSR 3.1 zu FSR 4 macht; dann Proton Experimental; dann GE-Proton ab 11-16; dann Steams stabiles Proton nach Version; dann ältere GE-Protons und proton-cachyos. Ein gewähltes (SPIELEN › Proton, `--proton`, `PROTONPATH`) wird immer so genommen, wie es gewählt ist.
- **Ein Wine-Präfix je Fork** (und Läufer), in seinem Datenordner: Forks können einander nicht stören.
- Die Einstellungen gehen als `VICTORY_*`-Variablen ans Programm, oder als `play --set NAME=WERT` an eines, das sie so nimmt (die Variablen ließe es fallen); welches, liest es aus dem Programm. Der Ordner des Spielstands (`VICTORY_DATA_DIR`), der Cache (`VICTORY_CACHE_DIR`), die Tastenbelegung (`VICTORY_CONTROLS_FILE`) und die ausführbare Datei des Titels werden als Windows-Pfade übergeben (`Z:\home\…`: Wine zeigt das Linux-Dateisystem als Laufwerk Z:). Ein Pfad, den Windows nicht nehmen kann (mit `\ : * ? " < > |` in einem Namen), wird gesagt, nicht übergeben.
- **Vor einem Start prüft es und sagt in klaren Worten, was fehlt**, mit dem Weg dorthin: ein 64-Bit-Präfix, ein Vulkan-Treiber für die Grafikkarte, die der Kernel nennt, vkd3d-proton im gewählten Proton, `d3dcompiler_47.dll` (Microsofts 64-Bit-Version 10.0.x neben `victory.exe`; Wines eigene lehnt mehrere Hilfs-Shader der Laufzeit ab, die von winetricks ist zu alt) und die DXC-Dateien (`dxcompiler.dll`, `dxil.dll`), wo das Programm sie benutzt, die Grenze offener Dateien, `vm.max_map_count`, den Ordner des Spiels und wie der Ordner des Spielstands aufgebaut ist (dieselben Arten und Worte wie im Tab Spielstände des Windows-Launchers). Für einen Start **installiert es nichts, holt nichts und ändert keine Einstellung des Systems**: Es sagt, was zu tun ist. Auch umu-launcher bleibt aus dem Netz (`UMU_RUNTIME_UPDATE=0`, und kein Proton wird ungefragt geholt), außer du erlaubst es. Die eine Ausnahme ist **Umgebung einrichten** (unten), und nur für die Schritte, die du ankreuzt und bestätigst.
- **Ein Fork, der unter Windows über seine Skripte gestartet wird** (`scripts/play.ps1`, oft mit einem Vorschalt-Skript wie `play-nvidia.ps1`), bekommt deren Einstellungen: Das Fenster liest sie aus dem Text der Skripte (die Tabellen der Einstellungen, `$settings.NAME = 'wert'` und die einfachen Bedingungen auf die Schalter der Skripte, Hersteller und Speicher der Karte und die Prozessoren), bestimmt die Bedingungen nach dem, was hier gewählt und gefunden ist, und gibt sie mit. Was es nicht bestimmen kann, listet es als nicht übernommen auf, mit seiner Bedingung, zum Eintragen von Hand. Seine eigenen Schalter haben das letzte Wort. Wo ein Skript für die Karte entscheidet (eine Intel Arc startet als Series S und ohne Raytracing), tut das Fenster dasselbe und sagt den Satz des Skripts. Allein gestartet, fragt `victory-proton` das Programm des Fensters neben sich dasselbe.
- **Die eigenen Zeilen des Programms** (die Laufzeiten schreiben sie, die Bildraten darunter, nach stderr) kommen über eine Datei: Das Programm wird über Windows' `cmd` gestartet, beide Ausgaben nach `logs/program-<Zeit>.log`, und `victory-proton` liest diese Datei ins Fenster und ins Protokoll der Sitzung mit. Unter umu-run kamen sie sonst nicht zurück. `--direct-stdio` startet es, wie es ist.
- **Zwei Karten:** Der PC-Check sagt, welche das Spiel nimmt, und SPIELEN › Vorbereitung › Grafikkarte wählt eine (einer Laufzeit eigenen Namens wird auch ihr Name gesagt, als `<NAME>_D3D12_ADAPTER`): Der Launcher gibt dann `MESA_VK_DEVICE_SELECT=<Hersteller:Gerät>!` mit (nur diese Karte in Vulkans Liste) und, wo `vulkaninfo` sie nennt, `VKD3D_FILTER_DEVICE_NAME` und `DXVK_FILTER_DEVICE_NAME`.
- `--print` zeigt den ganzen Befehl und jede Variable, die es setzt, und startet nichts. Jeder Start wird in ein Protokoll in seinem Datenordner geschrieben (die neuesten 20 bleiben), und der Rückgabewert des Programms wird weitergegeben.

**Das Fenster** (`victory-launcher`, Rust mit [egui](https://github.com/emilk/egui)): die Tabs, Karten, Chips und Farben des Windows-Launchers, sein Hintergrund und sein Symbol, Deutsch und Englisch.

## Umgebung einrichten

**SPIELEN › VORBEREITUNG › Umgebung einrichten …** (oder derselbe Knopf im PC-Check, oder `victory-proton --setup` in einem Terminal) listet, was dieser Rechner und der Fork für das beste Ergebnis brauchen, als Plan von Schritten. Jeder Schritt sagt, warum er hier hilft, die genauen Befehle, was er holt (Adresse, Größe, SHA-256 und woher diese Prüfsumme stammt), wohin er schreibt, ob er root braucht und wie er rückgängig geht. ✓ steht bei dem, was schon da ist, ⓘ bei dem, was nur gesagt wird. **Nichts läuft ohne dein Kreuz und die Bestätigung unter der Liste**; in einem Terminal wird jeder Schritt gefragt (`[y/N/a/q]`).

![Umgebung einrichten](docs/screenshots/setup.de.png)

| Schritt | Was er tut | root |
| --- | --- | --- |
| `umu` | umu-launcher 1.4.4, die eigene Zipapp des Projekts (braucht Python 3.10 oder neuer), entpackt nach `tools/umu/` im Datenordner | nein |
| `umu-system` | umu-launcher als Paket: auf Arch und Verwandten `pacman -S --needed --noconfirm umu-launcher` (multilib); auf Debian 12/13, Ubuntu 24.04/26.04 und Fedora 43/44 die eigene `.deb`/`.rpm` des Projekts aus Release 1.4.4, installiert mit `apt-get`/`dnf`. Anderswo (openSUSE und andere) nur gesagt | ja |
| `ge-proton` | GE-Proton11-16 (etwa 571 MB), entpackt nach `tools/protons/` im Datenordner, wo `victory-proton` es findet. Ab 11-15 enthält es die Korrektur für den langsamen Umgang des Wine-Servers mit Zehntausenden Speicheransichten; ab 11-16 übersetzt sein vkd3d-proton auch die Shader des Titels, aus denen ältere SPIR-V machen, über das ein Treiber abstürzen kann, und auf AMD macht es FSR 3.1 zu FSR 4. Ein GE-Proton vor 11-16 zählt nicht als vorhanden | nein |
| `dxc` | `dxcompiler.dll` von DXC aus Microsofts Release DirectXShaderCompiler v1.9.2609 (`dxc_2026_09_29.zip`, etwa 31 MB; LLVM-/NCSA-Lizenz, wird mit abgelegt) nach `tools/dxc/` im Datenordner, bei jedem Start mit `VICTORY_DXC` genannt; `dxil.dll` bleibt weg (Microsofts Bedingungen: nur Windows) | nein |
| `max-map` | `vm.max_map_count` auf 1048576 (sofort und in `/etc/sysctl.d/80-victory-launcher.conf`), wo es unter 262144 liegt | ja |
| `nofile` | die harte Grenze offener Dateien auf 524288 für neue Sitzungen (`/etc/systemd/{system,user}.conf.d/80-victory-launcher.conf`), wo sie niedriger ist | ja |
| `ntsync` | das Kernel-Modul ntsync geladen, sofort und bei jedem Start (`/etc/modules-load.d/ntsync.conf`), auf Kernel 6.14 oder neuer, der es hat; Proton 11 nutzt es dann | ja |
| `prepare` | die eigene Vorbereitung des Forks (die Shader übersetzen), dasselbe wie **Shader übersetzen** | nein |
| `vkd3d`, `d3dcompiler`, `card`, `wineserver`, `caches` | nur Hinweise: Ein vkd3d-proton-Release, das neuer ist als das 3.2.0 in den heutigen Protons, gibt es nicht; Microsofts `d3dcompiler_47.dll` steht unter Microsofts Lizenzbedingungen, die der Launcher nicht für dich annimmt (woher, wird gesagt); die Karte wird im Tab Spielen gewählt; die Korrektur des Wine-Servers kommt mit GE-Proton; die Shader-Caches gibt es schon bei jedem Start | – |

Geholt wird nur von den Release-Seiten der Projekte auf GitHub, in den Versionen, die in `victory-proton` stehen, geprüft gegen die SHA-256, die GitHub für jede Datei nennt; eine Datei mit anderer Prüfsumme wird gelöscht, und der Schritt schlägt fehl. Nichts kommt in den Ordner des Spiels oder des Forks. Ein Schritt mit root führt einen Befehl nach dem anderen über `pkexec` aus (aus dem Fenster; dein Desktop fragt nach dem Passwort) oder über `sudo` (im Terminal); der Launcher selbst läuft nie als root (`victory-proton` weigert sich). Was lief, steht in `setup/setup.log`. **Was die Einrichtung tat …** listet, was sie in den Datenordner legte (und entfernt es auf Wunsch), und die Befehle, die ihre Änderungen am System zurücknehmen, zum Ausführen durch dich.

## Was in dieser ersten Linux-Ausgabe ist

| | |
| --- | --- |
| **Laufzeiten** | die `victory.exe` eines VIctory-Forks, **Palmlines** `palmline.exe`, larps `bin/larp.exe` oder jedes Programm, das „Run an Xbox Series title“ von sich sagt. Eine Laufzeit eigenen Namens bekommt die Einstellungen unter ihren eigenen Namen (`PALMLINE_RESOLUTION`, `LARP_RESOLUTION`, … so umgesetzt wie im Windows-Launcher 1.6.0, was 1.7.0 beibehält; ein Fork mit umbenannten Schaltern wird über sein `<NAME>_DATA_DIR` genauso erkannt), die Konsole als `--console series-x|series-s`, die Speichergrenzen und die Sprache des Spiels als Optionen von `run`; eine Einstellung, die sie nicht hat, steht ausgegraut da („nicht in diesem Programm“). Ihr eigenes Protokoll neben ihr (`logs/<Name>-<Datum>-<Zeit>.log`) wird mitgelesen, wo ihre Zeilen nicht über die Batchdatei kommen |
| **Spielen** | in sechs Teilen: **Spielen** (das Spielstand-Profil als Liste, jedes mit Mission, Fortschritt und Tag seines neuesten Spielstands; der Fortschritt der Geschichte als Balken; Spielzeit und durchschnittliche FPS ohne die Aufwärmzeit für diesen Fork und dieses Profil; ob Shader und Pipelines bereit sind), **Bild**, **Einstellungen** (Bildrate, Speicher, Spielstart, Raytracing und Licht, Sitzung und Anzeige; für Palmline auch sein Hochskalierer (DLSS auf NVIDIA mit deiner eigenen `nvngx_dlss.dll`, gefunden durch eine nur lesende Suche in den Steam-Bibliotheken oder in einem Ordner, den du wählst; FSR aus seinem Paket; XeSS auf jeder Karte mit deiner eigenen `libxess.dll`, ebenso gefunden), Frame Generation, Reflex, das DLSS-Modell und die Thread-Prioritäten (Automatisch: an mit einer Intel-Karte), alles aus, solange nicht gewählt; was Palmlines Menü im Spiel (F1) ändert, kommt in diese Einstellungen zurück; das Ersatzlicht ist bei RT aus immer an und bei RT an aus; **Intro überspringen**, ab Werk an, gibt `PALMLINE_SKIP_INTRO=1` oder das eigene `<NAME>_SKIP_INTRO=1` des Forks mit; **Prolog überspringen**, ab Werk aus, legt vor dem Start den Spielstand nach dem Prolog aus dem Paket, `saves-template/after-prologue`, als neuen Platz dazu, wo das Spielstand-Profil keinen Spielstand hat oder der neueste noch im Prolog steht, nie über einen Spielstand, und ist grau, wo das Paket keinen hat; **Keine Nacktheit**, ab Werk aus, nur für Palmline, gibt `PALMLINE_NO_NUDITY=1` mit: Der Trainer zieht die eigene Figur nicht aus und wieder an, wenn sie nichts mehr trägt, wie im Spiel unter F1 > Anzeige > Inhalt), **Steuerung** (für Palmline, aus seiner eigenen Liste: jede Aktion unter ihrer Überschrift mit zwei Tasten oder Maustasten als Tastenkappen; für den Controller jeder Knopf, den das Spiel bekommt, mit dem, was er tut, und dem Knopf, der dafür gedrückt wird, in den Zeichen von PlayStation oder Xbox; die Optionen wie Mausempfindlichkeit oder getauschte Sticks; anklicken und drücken; Tauschen oder Ersetzen, wo die Belegung vergeben ist; eine oder alle zurücksetzen; nichts zu tippen, keine Datei zu bearbeiten; an Palmline beim Start als `PALMLINE_CONTROLS_INI`), **Vorbereitung** (Shader und Pipelines baut der Launcher vor dem Start des Spiels, mit einem Balken „n von allen“, von Haus aus an; die Last, die sie nehmen dürfen: voll, schonend, Hintergrund; die Grafikkarte; der Bildschirm unter X11; die Prüfung, Proton und die Vorgaben für den Kartenhersteller), **Erweitert** (Spiel und Laufzeit, die Sprache des Spiels, die ganze Startzeile). Dazu: das Spiel (mit dem, was seine `MicrosoftGame.config` sagt: Name, Version, Spielzeit), der Fork in Verwendung, die vier Profile (Series X 4K, kleiner, Series S, eigen), die Zeilen des Bilds, die das Programm des Forks hat (Ausgabegröße, interne Größe, Hochskalierer, Bildrate, Fenstergröße, DLSS, Frame Generation), Raytracing und Ersatzlicht, die Leistungsanzeige, der Spielstand in Verwendung; VORBEREITUNG zeigt, was `victory-proton --check` sagt, gefaltet auf das, was anzusehen ist; das Proton, das genommen wird; die sichtbare Startzeile; die Zeilen der Sitzung, während sie läuft; **beenden** (erst gebeten, nach der Frist beendet); die Bildraten, während das Spiel läuft |
| **Forks** | ein Projekt per GitHub-`owner/name` oder Link hinzufügen, oder einen eigenen Ordner; seine fertige Version holen (die `.exe` oder `.zip` des Releases, mit der SHA-256 verglichen, die GitHub nennt, nach einer Frage; die vorige bleibt als `.old`); verwenden, starten, Ordner öffnen, von der Liste nehmen; eigene Argumente und `VICTORY_…`-Schalter; gestartet als automatisch / `play` / `run`; was er hier erreicht hat |
| **Spielstände** | der eigene des Forks und die des Launchers: neu, verwenden, kopieren, umbenennen, löschen (beiseitegelegt), die Prüfung des Aufbaus mit den Worten des Windows-Launchers, das **Beheben von selbst mit einer Kopie des ganzen Ordners vorher** (vor einem Start, beim Verwenden und mit **Beheben**), Export und Import als Zip, einen Spielstand übernehmen, den eine Laufzeit in einem Präfix hat, Sicherung vor jedem Start (mit Prüfsummen, danach noch einmal gelesen und verglichen) und das Zurückholen einer Sicherung |
| **Mods** | Palmlines Mods, wie der Mods-Tab des Windows-Launchers 1.7.0 sie hat: die Liste des Ordners `mods/` im Paket (was `palmline.exe mods list --json --dir <Paket>/mods` sagt, über den Läufer gefragt, `victory-proton --ask-mods`; wo Palmline sich nicht fragen lässt, werden der Ordner und die `mod.toml`-Dateien direkt gelesen, und das Fenster sagt es) mit Zustand, Art, Quelle, Lizenz jedes Mods und dem Grund, warum er geladen wird oder nicht; **Ausschalten / Einschalten** (der Ordner oder die Datei des Mods wird nach `mods/.disabled/` verschoben und zurück, nie über etwas anderes); eine alte `.dll`/`.asi` ohne Manifest wird erst geladen, wenn du sie einmal bestätigst (ein Block mit ihrer SHA-256 in `legacy-confirmed.toml`, nach einer Frage); ein Mod in Quarantäne wird freigelassen, indem sein Eintrag aus `quarantine.toml` genommen wird, nach einer Frage; **Zip installieren / Ordner installieren** (eine Zip-Datei mit `..`, einem absoluten Pfad oder einem Laufwerksbuchstaben wird ganz abgelehnt, bevor etwas entpackt wird, nichts mit einer Verknüpfung wird übernommen, der Mod wird mit `mods check --json` geprüft, was wohin geschrieben wird, wird gezeigt und gefragt, ein vorhandener Mod wird nach `mods/.disabled/` verschoben, nie gelöscht, und behält seine `settings.toml` und `store/`); die neun **Tastenkürzel-Plätze** des Mod-Menüs im Spiel in `hotkeys.toml` (Tastennamen geprüft, Überschneidungen mit Palmlines eigenen Tasten werden gesagt). Geschrieben wird nur in den Ordner `mods/` des Pakets; nichts, während das Spiel läuft. Ein Update oder eine neue fertige Version des Pakets behält deine Mods, `hotkeys.toml`, `order.toml`, `quarantine.toml`, `legacy-confirmed.toml` und die Einstellungen jedes Mods und bringt einen mitgelieferten Mod, den du entfernt hast, nicht zurück (`mods/.bundled.txt`) |
| **PC-Check** | System, Kernel, Prozessor, Arbeitsspeicher, Grafikkarten mit Treiber (und Speicher, wo Kernel oder `nvidia-smi` ihn nennen), Resizable BAR, wo Linux es sagen kann, Vulkan-Geräte (mit `vulkaninfo`), `vm.max_map_count`, die Grenze offener Dateien, die gefundenen Protons und was der Start braucht |
| **Verlauf** | Sitzungen mit Zeit und Kennzahlen (Mittel, Median, untere 5 %, schlechtester Wert), nach einer Sitzung, die mit Fehler endete, eine wahrscheinliche Ursache in klaren Worten; hinzugefügte und installierte Forks; Änderungen an Spielständen |
| **Erste Schritte** | die fünf Schritte vom leeren Launcher zum laufenden Spiel, jeder mit dem Stand, ob er erledigt ist |
| **Update-Prüfung** | fragt github.com nach der neuesten Version des Launchers (die Adresse, mit der `releases/latest` antwortet, nicht die API), wenn du **Auf Updates prüfen** drückst, oder bei jedem Start, wenn du das einschaltest (so kommt es: aus); geholt wird nichts |

### Was folgt

Forks aus dem Quelltext bauen (mit ihren Werkzeugen); die Spieldateien mit den Prüfsummenlisten prüfen; Palmlines eigene Prüfung der Belegungsdatei (`palmline controls`) im Fenster zeigen; eine Version festlegen und zur vorigen zurück; der Speicherwächter und der Einfrier-Wächter; die Speicherspitzen; das Packen der Protokolle; die eigene Liste des Launchers (`launcher-forks.json`) und ihre Empfehlung; ein eigenes Hintergrundbild. [HANDOVER.md](HANDOVER.md) sagt, wohin jedes gehört.

### Mit Absicht weggelassen

Was es nur unter Windows gibt: die Firewall-Sperre, das Add-on für PlayStation-Pads (eine `xinput1_4.dll`; unter Proton tun das Steam Input oder der Kernel schon), Lossless Scaling und die Suche nach `D3D12Core.dll` unter Windows 10.

## Voraussetzungen

- Ein 64-Bit-Linux (x86-64) mit glibc 2.28 oder neuer (Debian 10, Ubuntu 20.04, Fedora, Arch, SteamOS und neuer) und ein Desktop mit OpenGL (X11 oder Wayland; libEGL oder libGL, die jede Desktop-Installation hat: die von Mesa oder vom Grafiktreiber). Für das Fenster sonst nichts. Fehlen sie, sagt es das und nennt die Pakete; `victory-proton` braucht keine davon.
- Zum Spielen: der Vulkan-Treiber der Grafikkarte (der Treiber von NVIDIA; Mesas RADV oder ANV für AMD und Intel), umu-launcher (aus den Paketen deiner Distribution, oder über **Umgebung einrichten**) und Proton Experimental (Steam › Bibliothek › Werkzeuge) oder GE-Proton (die Einrichtung kann GE-Proton11-16 holen); das Windows-Programm eines Forks (`victory.exe`); dein eigenes Exemplar des Spiels; und für die meisten Forks Microsofts 64-Bit-`d3dcompiler_47.dll` 10.0.x neben `victory.exe` (aus dem `Redist\D3D\x64` eines Windows SDK, oder aus dem NuGet-Paket Microsoft.Windows.SDK.CPP).

## Holen und starten

```sh
chmod +x VIctory-Launcher-0.2.0-x86_64.AppImage
./VIctory-Launcher-0.2.0-x86_64.AppImage
```

Vorher seine SHA-256 mit der `.sha256`-Datei daneben vergleichen (`sha256sum -c VIctory-Launcher-0.2.0-x86_64.AppImage.sha256`). Die Laufzeit des AppImage braucht kein libfuse2. Wo FUSE gar nicht geht, mit `--appimage-extract-and-run` starten.

Die Startschicht aus derselben Datei, ohne Fenster:

```sh
./VIctory-Launcher-0.2.0-x86_64.AppImage proton --program ~/forks/ein-fork/victory.exe --game ~/Games/das-spiel --print
./VIctory-Launcher-0.2.0-x86_64.AppImage proton --program ~/forks/ein-fork --game ~/Games/das-spiel --set VICTORY_OUTPUT=2560x1440
./VIctory-Launcher-0.2.0-x86_64.AppImage proton --program ~/forks/ein-fork --game ~/Games/das-spiel --setup --dry-run
```

`victory-proton --help` nennt jede Option: `--profile s` (Series S), `--set NAME=WERT`, `--data` (Ordner des Spielstands), `--cache`, `--runner auto|umu|proton|wine`, `--proton <Ordner>`, `--verb auto|play|run`, `--check`, `--print`, `--list-protons`, `--prepare <Befehl>`, `--setup [--dry-run] [--only ids] [--yes-all]`, `--setup-undo`, `--default ID=on|off`, `--card-kind nvidia|amd|arc`, `--no-keep-awake`, `--lang de|en`, und nach `--` weitere Argumente für das Programm. Sein Rückgabewert ist der des Programms; 64 bei einem falschen Aufruf, 65, wenn etwas fehlt, das der Start braucht, 66, wenn sich der Präfix nicht anlegen ließ.

## Wo er was ablegt

Alles liegt unter `$XDG_DATA_HOME/victory-launcher` (`~/.local/share/victory-launcher`):

| | |
| --- | --- |
| `launcher.json`, `history.json` | deine Auswahl und die Forks, die du kennst; was getan wurde (die letzten 400 Einträge). Erst daneben geschrieben, dann in einem Schritt an ihren Platz gesetzt; eine, die sich nicht lesen lässt, wird beiseitegelegt (`.broken-<Zeit>`), und das wird gesagt |
| `prefixes/<fork>/<läufer>/` | der Wine-Präfix jedes Forks und Läufers |
| `cache/<fork>/` | der Cache jedes Forks (`VICTORY_CACHE_DIR`) |
| `logs/` | `session-<Datum>-<Zeit>.log` und `last.log`: was `victory-proton` gesagt und was das Programm ausgegeben hat |
| `forks/` | hierher geholte fertige Versionen (außer du hast einen anderen Installationsordner gewählt); die vorige in `<fork>-release.old` |
| `saves/`, `saves-deleted/` | die Spielstände des Launchers, und die gelöschten |
| `save-backups/<fork>/<Datum>-<Zeit>/` | Sicherungen der Spielstand-Dateien eines Forks vor jedem Start, jede mit ihrer `manifest.json`; Kopien des ganzen Ordners eines Spielstands, bevor er in Ordnung gebracht wird, in `save-backups/save-<name>-<zeichen>/` |
| `controls/bindings.json`, `controls/palmline-controls.ini` | die Belegungen der **Steuerung**, die vom Standard abweichen, und die Datei, die Palmline bekommt (`PALMLINE_CONTROLS_INI`); Palmlines F1-Menü speichert in diese Datei, und der Launcher liest sie nach dem Spiel und beim Öffnen seines Fensters zurück |
| `palmline-start.ini` | die Start-Einstellungen, die er mit Palmlines Menü im Spiel (F1) teilt: vor jedem Start ganz geschrieben, mit den Werten, die der Start mitgibt (`[switches]`), ihr Pfad als `PALMLINE_START_SETTINGS` (`Z:\…`); was das F1-Menü geändert hat (`written_by = palmline`, `[changed]`), übernimmt er nach dem Spiel und beim Öffnen des Fensters in `launcher.json` und sagt in einer Zeile, was. Schlüssel und Abschnitte, die er nicht kennt, bleiben, wie sie sind |
| `dlss-links/` | nur, wo NVIDIAs DLLs in verschiedenen Ordnern liegen (deine eigene `nvngx_dlss.dll`, die `nvngx_dlssg.dll` des Treibers): Verweise darauf, mitgegeben als `PALMLINE_DLSS_PATH`. Kopiert wird nichts; in `dlss/` dort darfst du deine eigene `nvngx_dlss.dll` legen, in `xess/` deine eigene `libxess.dll` (Intels XeSS, mitgegeben als `PALMLINE_XESS_PATH`; dieselbe nur lesende Suche findet sie in den Steam-Bibliotheken) |
| `controls/<fork>.txt` | die Tastenbelegung eines Forks in seinem eigenen Format, falls es eine gibt (übergeben als `VICTORY_CONTROLS_FILE`) |
| `shadercache/<fork>/` | die gebauten Pipelines von vkd3d-proton und NVIDIA zwischen den Läufen |
| `tools/`, `setup/setup.log` | was **Umgebung einrichten** geholt hat (`tools/umu/`, `tools/protons/`, die Downloads in `tools/downloads/`), und was es ausführte |
| `bin/` | Kopien von `victory-proton` und des Lesers, die das AppImage aus einem Terminal startet (damit ein Lauf weitergeht, wenn das AppImage ersetzt wird) |

Die eigenen Protokolle des Programms liegen in seinem Präfix, unter `drive_c/users/steamuser/AppData/Local/victory/logs`. In den Ordner des Spiels wird nie etwas geschrieben. Um den Launcher zu entfernen, diesen Ordner und das AppImage löschen.

## Was er im Netz tut

Nur, wenn ein Knopf es verlangt: **Fertige Version suchen** fragt GitHubs API nach dem neuesten Release dieses Projekts; **Fertige Version holen** holt seine Datei; **Auf Updates prüfen** fragt github.com, wo das neueste Release des Launchers ist; **PortWatch-Listen › Laden** holt die beiden Listen (portwatch-vi.xyz); beim Holen einer fertigen Version wird auch die Prüfsummenliste des Releases geholt, wo es eine hat. Mit **Beim Start nach Updates sehen** eingeschaltet (es kommt ausgeschaltet) wird diese letzte Frage einmal gestellt, wenn das Fenster aufgeht. **Umgebung einrichten** holt die Dateien der Schritte, die du ankreuzt, von den Adressen, die es auflistet. Sonst wird nichts gesendet oder geholt, und nichts über dich oder deinen Rechner. `victory-proton` geht nur für diese Schritte ins Netz.

**Einen Fork zu starten führt den Code dieses Forks auf deinem Rechner aus**, mit deinen Rechten. Starte nur Forks, denen du vertraust.

## Bauen

```sh
./build.sh
```

Auf jedem x86-64-Linux (oder in WSL) mit rustup, curl, tar, xz, sha256sum und objdump. Es führt die Tests aus (die der Startschicht mit Stellvertreter-Programmen, die eigenen des Fensters), baut das Programm gegen glibc 2.28 mit zig und cargo-zigbuild und packt es mit appimagetool; jedes Werkzeug, das es holt, ist nach Version und SHA-256 festgelegt. Heraus kommen `dist/VIctory-Launcher-<Version>-x86_64.AppImage`, seine `.sha256` und `BUILD-INFO.txt`.

## Bekannte Punkte aus den Notizen der Forks (zum Ausprobieren, nicht voreingestellt)

Aus `docs/linux-proton.md` des Forks VIctory-NVIDIA (GPL-3.0-or-later), dort auf Karten von NVIDIA gemessen; als eigene Schalter des Forks angeben (FORKS › Eigene Schalter), oder in einem Terminal vor `victory-proton`:

- **Sieben Compute-Shader wurden nie zu Pipelines** mit dem vkd3d-proton von Proton Experimental (3.2.0): `thread 'victory-pipelines-N' has overflowed its stack`, und Leute hatten keine Köpfe, viele Flächen keine Textur. vkd3d-proton master (seine `d3d12.dll` und `d3d12core.dll`, neben `victory.exe`) baute alle.
- **Ein Fehler der Grafikkarte in einer Zwischensequenz** (`Xid 31`, RTX 4090) blieb aus mit `VKD3D_CONFIG=no_descriptor_heap`.
- **Hänger der Grafikkarte** (`Xid 13`, `Xid 109`) blieben aus mit `VKD3D_DISABLE_EXTENSIONS=VK_NV_raw_access_chains`.
- **Der Shader-Compiler des NVIDIA-Treibers stürzte ab** (`0xc000001d`) mit proton-cachyos 11.0-20261015; Proton Experimental 11.0-20261123b lief weiter.
- **Pipelines werden bei jedem Start neu gebaut**, wenn die Caches von vkd3d-proton und des Treibers keinen beschreibbaren Ordner haben: `victory-proton` gibt beiden einen je Fork (`shadercache/<fork>/` im Datenordner: `VKD3D_SHADER_CACHE_PATH` und `__GL_SHADER_DISK_CACHE*` mit einer Größe unter 4 GiB), außer du setzt sie selbst.
- **Das Bild ist weich**, außer das Fenster ist randlos: `VICTORY_FULLSCREEN=1`.

Aus LINUX-NVIDIA-VI (kc01-8, GPL-3.0-or-later; seine README, 185 aufgezeichnete Läufe auf einer RTX 3080 Ti):

- **Vorgaben für den Hersteller der Karte.** Auf NVIDIA setzt `victory-proton`, außer du schaltest sie ab (SPIELEN › Vorgaben, oder `--default ID=off`): `VKD3D_CONFIG=no_descriptor_heap` (ohne das wurden bei jedem Start etwa 2.500 Pipelines neu gebaut; einmal wurde damit ein Xid 109 gesehen), `VKD3D_DISABLE_EXTENSIONS=VK_NV_raw_access_chains` (Hänger der Karte, Xid 13 und 109, blieben ohne sie in den Läufen von VIctory-NVIDIA aus) und `nvngx_update.exe=d` in `WINEDLLOVERRIDES` (Streamline startet NVIDIAs Updater, was man ihm auch sagt). Auf Mesa (AMD, Intel) wird `no_descriptor_heap` angeboten, aus: einen Versuch wert, wenn Flächen falsch aussehen. Jede wird mit ihrem Grund gesagt, in der Prüfung, in `--print` und im Fenster; eine Variable, die du selbst setzt, bleibt, wie sie ist.
- **DXC.** Die Forks übersetzen Hilfs-Shader, während sie laufen; Wines Compiler lehnt viele ab, und dann fallen indirekte Zeichenbefehle weg, und die Tiefenebenen, die Prüfung beim Hochladen und das Aussehen der Kacheln bleiben aus. Die Forks nehmen dafür Microsofts DXC (`dxcompiler.dll` und `dxil.dll`, genannt mit `VICTORY_DXC` oder neben dem Programm), sonst Microsofts `d3dcompiler_47.dll`. Die Prüfung sucht DXC bei jedem Fork; die Einrichtung kann `dxcompiler.dll` (LLVM-/NCSA-Lizenz) in den Datenordner legen, und der Start nennt ihn dann mit `VICTORY_DXC`. `dxil.dll` bleibt dir überlassen: Microsofts Lizenzbedingungen dafür beschränken ihre Nutzung auf Windows.
- **Wines Server und die Speicheransichten des Titels.** Proton-Fassungen, deren wineserver den Commit 3217449b von Wine enthält (die Ansichten in einem Baum, Wine-Fehler 60868), ließen den Speicher dieses Titels in der Messung eines Forks viel schneller laufen (19 statt 14 Bilder pro Sekunde); GE-Proton enthält ihn ab 11-15, Valves Proton noch nicht. Ein anderer Fork nahm Proton-CachyOS mit ntsync. Welchen wineserver ein Proton hat, lässt sich von außen nicht sehen; die Prüfung sagt es deshalb nicht.
- **Arbeitsspeicher.** Ein Fork maß einen Lauf, der etwa 30 GB belegte. Auf einem Rechner mit 32 GB oder weniger sagt die Prüfung das vor dem Start, mit der Auslagerung (und zram), die es gibt. `--memory-cap <GB>` lässt das Spiel in einem Bereich deines systemd mit `MemoryMax` laufen, damit das Spiel angehalten wird und nicht der Desktop (so kommt es: aus; nur, wo es `systemd-run` gibt).
- **Der Ordner des Spiels.** Eine `winmm.dll`, `dxgi.dll`, `version.dll`, `dinput8.dll`, `d3d12.dll` oder `d3d11.dll` darin ist keine Datei des Titels, sondern hängt sich zwischen Spiel und System (ein Tester eines Forks verlor durch eine `winmm.dll`, die ein anderer Mod dort ließ, ein Drittel der Bildrate), und ein altes Laufzeit-Programm dort ist nicht das, was gestartet wird: Beides wird gesagt, nichts entfernt.
- **Zwei Fassungen vergleichen:** fair nur beim zweiten von zwei Läufen hintereinander. Nach einem Lauf eines anderen Programms oder einer anderen vkd3d-proton-Einstellung verwirft der Treiber seine Pipeline-Bibliothek, und dieser Lauf speichert eine fast leere.

Aus larps Linux-Ausgabe (1.2.6-rc.2, GPL-3.0; ihre `linux/common.sh`, `linux/run.sh` und `linux/setup.sh`), damit ein Start über diesen Launcher das Proton und die Umgebung bekommt, die larps eigene Skripte gäben:

- **Welches Proton.** Auf AMD kommt ein Proton zuerst, dessen Skript `proton` `PROTON_FSR4_UPGRADE` liest und dessen `amdxc64.dll` die Frame Generation von FSR hat (GE-Proton 11 ab 11-16, neuere proton-cachyos): Es macht das FSR 3.1 des Titels zu FSR 4; Proton Experimental kann nur FSR 3.1. Dann Proton Experimental, dann GE-Proton ab 11-16 (ältere GE-Protons und Steams stabiles Proton 11.0 haben ein vkd3d-proton, das aus einigen Shadern des Titels SPIR-V macht, über das ein Treiber abstürzen kann), dann stabiles Proton, dann der Rest. `--list-protons` (und SPIELEN › Proton) zeigt diese Reihenfolge, mit einem Hinweis an denen mit FSR 4.
- **Protons, die RADV abstürzen lassen.** Auf AMD mit Mesas RADV stürzte GE-Proton 11 vor 11-16 im Treiber ab, sobald das Raytracing begann, proton-cachyos 11.0 vor 20261120 im ersten Bild. Sie werden übergangen und genannt; ein selbst gewähltes wird trotzdem genommen, mit einer Warnung. Mit AMDVLK oder AMDGPU-PRO (`AMD_VULKAN_ICD`, `VK_DRIVER_FILES` oder nur deren Treiberdateien installiert) wird nichts übergangen.
- **Voreinstellungen.** Auf NVIDIA außerdem `PROTON_FORCE_NVAPI=1` (DLSS und Reflex brauchen NVAPI, die Proton sonst verbirgt) und `VKD3D_FILTER_DEVICE_NAME` / `DXVK_FILTER_DEVICE_NAME=NVIDIA` (eine Grafik im Prozessor neben der Karte wird nicht aus Versehen genommen). Auf AMD `AMD_VULKAN_ICD=RADV`, `PROTON_FSR4_UPGRADE=1` mit einem Proton, das es kann, und `RADV_EXPERIMENTAL=transfer_queue` angeboten, aus. Für eine Laufzeit aus larps Linie (Palmline, larp), unter ihren eigenen Namen und nur, wo ihr Programm sie nennt: `<NAME>_AMD_GLASS_PREPASS=1` auf RADV (ihr Windows-Weg lässt den Shader für zerbrechendes Glas wegen AMDs eigenem Compiler aus), `VKD3D_CONFIG=pipeline_library_app_cache`, außer bei `<NAME>_PIPELINE_BLOBS=0`, `<NAME>_DSTORAGE_WORKERS` (zwei Drittel der Prozessoren, 4 bis 16, hier außerdem nicht mehr als die eigene Vorgabe der Laufzeit für den eingebauten Speicher) und `<NAME>_DSTORAGE_STAGING_MB=128`. Jede lässt sich ausschalten; ein gegebener Wert bleibt.
- **Ordner außerhalb von Home.** Der Container von umu-run zeigt dem Spiel nur den Home-Ordner und einige des Systems. Die Ordner des Forks, des Spiels, des Spielstands, der Caches und des Präfixes, die woanders liegen (`/mnt`, `/media`, `/srv`, …), und wohin Verknüpfungen unter ihnen zeigen, werden in `PRESSURE_VESSEL_FILESYSTEMS_RW` genannt; einer, den Sie dort genannt haben, bleibt.
- **Der Bildschirm bleibt an, solange das Spiel läuft.** Eingaben am Controller zählen für den Desktop nicht als Aktivität, und Wines Energie-Anfragen bewirken nichts. Unter GNOME und KDE wird die eigene Sperre der Sitzung gehalten (`gnome-session-inhibit`, `kde-inhibit`), die keine Einstellung ändert. Unter X11 ohne eine werden Bildschirmschoner und DPMS des X-Servers mit `xset` ausgeschaltet und beim Ende des Spiels wieder so gestellt, wie sie waren (und beim nächsten Start, falls ein Start abgebrochen wurde), aber nur, wenn Sie es wünschen, denn das ändert Einstellungen des Systems: **SPIELEN › Vorbereitung › Bildschirm › Bildschirm unter X11 anlassen** (ab Werk aus; `--keep-awake-xset` im Terminal). Ohne den Haken sagt der Start in einer Zeile, dass der Bildschirm in Zwischensequenzen dunkel werden kann, und wo man ihn setzt. `--no-keep-awake`, `VICTORY_PROTON_KEEP_AWAKE=0` oder larps eigenes `LARP_LINUX_INHIBIT_IDLE=0` (auch als `PALMLINE_…`) lässt es in Ruhe.
- **Die `d3dcompiler_47.dll` von 2013**, die winetricks in einen Präfix legt, kennt Shader-Modell 5.1 nicht. Wo sie im Präfix des Forks liegt, sagt es die Prüfung (an ihrer Prüfsumme erkannt); larps Setup ersetzt sie, dieser Launcher holt nichts.

Aus larps nicht übernommen: die 60 Bilder pro Sekunde, um die sein Skript bittet (die Wahl im Fenster entscheidet), seine Wahl von Upscaler und DLSS-/FSR-Dateien (später, mit Upscalern und Frame Generation), das Holen von `d3dcompiler_47.dll` und von FSR-Dateien, sein Schalter für die Größe des Platten-Caches (Palmline hat keinen); die Regeln zu View-Heap und `amdxc64` aus 1.2.6 liegen in seinem Programm und brauchen nichts vom Launcher.

## Was noch nicht geprüft ist

- **Das Spiel selbst unter Proton über diesen Launcher**: gebaut und geprüft auf einem Rechner, auf dem Linux in WSL2 ohne Vulkan einer Grafikkarte läuft (Stellvertreter-Programme, und Wine 10 mit einem kleinen Windows-Testprogramm). Die ersten Läufe eines Testers mit 0.1.0 (Intel Arc, Proton Experimental, umu-launcher) starteten das Spiel mit Ton, aber weißem oder schwarzem Bild bei 0 bis 2 Bildern pro Sekunde; 0.2.0 bringt, was damals fehlte (die Einstellungen der Skripte, die Zeilen des Programms, die Frage nach `d3dcompiler_47.dll`, die Vorbereitung, die Shader-Caches), und die Einrichtung. Ob das reicht, zeigen die nächsten Läufe.
- **Umgebung einrichten** auf echten Distributionen: Ihr Plan ist mit Stellvertreter-`os-release`-Dateien für Arch, Debian 13, Ubuntu 24.04, Linux Mint, Fedora 44 und openSUSE geprüft, mit Stellvertretern für `curl` und `pkexec`; die Schritte mit root liefen noch auf keinem echten System, und von den Downloads sind nur die Prüfsummen von den Release-Seiten gelesen.
- umu-launcher und Steams Proton in echt: ob der Präfix wie erwartet entsteht, ob **beenden** unter dem Container von umu-run alles beendet, ob die Zeilen der Laufzeit (und damit ihre Bildraten) unter umu-run beim Fenster ankommen (ein Fork notiert, dass sie bei einem Befehl nicht im Terminal ankamen).
- Das AppImage auf anderen Distributionen als Debian 13 in WSL, auf Wayland-Desktops, auf dem Steam Deck.
- Das Holen einer fertigen Version von GitHub (der Code ist da; gegen ein echtes Release lief er noch nicht).

## Für wen ihn ändert

```sh
victory-launcher --shot play.png --poke tab=play,language=de   # das Fenster als Bild, dann geschlossen
victory-launcher --print-start                                 # die Startzeile aus launcher.json
victory-launcher --save-shape <Ordner>                         # wie ein Spielstand-Ordner aufgebaut ist
victory-proton --save-shape <Ordner>                           # dasselbe aus der Startschicht (beide müssen übereinstimmen)
```

`tools/render-art.ps1` (unter Windows) zeichnet den Hintergrund und das Symbol mit dem eigenen Zeichencode des Windows-Launchers nach `assets/`. Die Texte stehen in `app/src/texts.rs` nach Schlüssel, in beiden Sprachen; ein Test schlägt fehl, wo ein Schlüssel keinen Text hat.

## Dank

Siehe [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md): Was die Startschicht über Proton sagt, stammt aus den eigenen Linux-Notizen der Forks (VIctory-NVIDIA, VIctory-xmem, der Fork von vicetay, KLBF Lab) und aus larps Linux-Ausgabe, das Bauen gegen eine alte glibc aus der Erfahrung von VILauncher.

## Lizenz

GPL-3.0-or-later, siehe [LICENSE](LICENSE).
