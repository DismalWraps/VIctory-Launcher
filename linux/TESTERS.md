# Testing the Linux edition / Die Linux-Ausgabe testen

*Deutsch weiter unten.*

Thank you for trying it. This edition was built on a PC without a graphics card under Linux; the first runs on real cards are the testers'. What you find out decides whether it is more than a preview. Nothing here needs personal data; where a path shows your user name, you may replace it with `<user>` before you send it.

## The first result, and what 0.2.0 changes

The first runs (Intel Arc with an integrated Radeon, Wayland, Proton Experimental, umu-launcher; a fork that is started through its scripts on Windows) showed: the window, the checks and "end it" worked; the game ran with sound but a white or black picture at 0 to 2 frames a second. That is not yet a verdict on Linux, because with 0.1.0:

- **A fork with start scripts got only the launcher's few settings.** On Windows such a fork (one with `scripts\play.ps1`, often with a `play-nvidia.ps1` beside it) is started through its scripts, which set most of its settings and decide some by the card (an Intel Arc is started as Series S and without ray tracing). 0.2.0 reads those settings out of the scripts and passes them; the Play tab shows how many, and a click lists them, with what could not be taken.
- **The program's own lines did not arrive** under umu-run: no frame rates in the window, nothing of the program in the log. 0.2.0 starts the program through Windows' `cmd` with its output in a file (`logs/program-<time>.log`) and follows that file.
- **Microsoft's `d3dcompiler_47.dll` was missing**, which the check said and the start went past. 0.2.0 asks before such a start.
- With two cards, which one the game took was not said. 0.2.0 says it and lets you choose one (PLAY › Preparation › graphics card).
- **The shaders were translated while the game ran** (the first 3D scene crawls then). 0.2.0 offers the fork's own preparation before a first start (**Translate shaders**, as its scripts' `-Prepare` does), and gives vkd3d-proton's and NVIDIA's shader caches a folder per fork, so the next start does not compile them again.
- New: defaults for the card's maker (PLAY › Defaults; on NVIDIA three are on, on AMD and Intel one is offered, off), each with its reason; a warning for a hooking DLL in the game's folder; on 32 GB or less a word on memory, and `--memory-cap <GB>` for a run in a scope with a limit. If you compare two builds, compare the second of two runs in a row.
- New: **Set up the environment** (PLAY › PREPARATION, or the PC check): a plan of what your PC and the fork need, each step with why, the exact commands, the downloads with their checksums, and how to undo it. Nothing runs without your tick and confirmation. See step 2b below.

**Please run 0.2.0 again** with the same fork, first from the terminal (step 2 below), then from the window, and send the log again. If you still have 0.1.0: the performance panel in the game (F3; `VICTORY_PANEL=1`) is the only place its figures are shown. A screenshot of it helps.

## What 0.3.1 adds

- **Palmline's in-game menu (F1) and the launcher share their settings.** Before every start the launcher writes `palmline-start.ini` into its data folder (`~/.local/share/palmline-launcher`, or `victory-launcher`) with the values it starts with, and passes its path to Palmline as `PALMLINE_START_SETTINGS` (as Windows sees it, `Z:\…`). What you change in the F1 menu is written there by Palmline; after the game, and when the window opens, the launcher takes it over into its own settings and says it in one line ("Changed in game (F1 menu): Frame rate 60, Resolution 1920x1080"). A value it does not know is left as it was and said. Keys the launcher does not know stay in the file. Frame rates other than 30 and 60 (40, 120, uncapped) and sizes the rows do not offer appear as a chip of their own.
- **Bindings changed in the F1 menu** are read back from `controls/palmline-controls.ini` after the game and when the window opens. Palmline is now given that file even before the launcher wrote one, so the F1 menu saves into it.
- **Palmline's upscalers and frame generation** (PLAY › Settings, middle card): the upscaler as one list (the game's own, the game's FidelityFX, DLSS, FSR, XeSS, DittoSR), its mode (only for DLSS, FSR, XeSS, DittoSR), frame generation (2×–4×), the generator (DLSS, FSR, MVFG, DittoSR), NVIDIA Reflex, DLSS's preset. **All off unless you choose them**: the launcher passes `PALMLINE_UPSCALER=off` otherwise. DLSS and Reflex only on an NVIDIA card. FSR needs `fsr\amd_fidelityfx_loader_dx12.dll` beside `palmline.exe` (Palmline's package has it). **nvngx_dlss.dll is not in the package** (NVIDIA's licence does not allow it in an open-source package): **Search the Steam libraries** looks for it in your games' folders and Steam's prefixes (only read), or **Choose folder …**; `nvngx_dlssg.dll` and `nvngx_dlssd.dll` come from the NVIDIA driver's Wine folder. Nothing is copied: where the DLLs lie in different folders, the launcher makes links to them in its own `dlss-links/` and passes that as `PALMLINE_DLSS_PATH`. What keeps a choice from being passed (no NVIDIA card, a DLL missing) is said at the start.
- **Controls**: Palmline's newer list (44 actions, the new group **Flying**, actions without a default key such as Walk or Horn).
- **XeSS** as Palmline's upscaler on any card: `libxess.dll` is not in the package; "Find DLSS/XeSS DLL" looks for it in the Steam libraries (only reading), or choose its folder; its folder goes to Palmline as `PALMLINE_XESS_PATH`. The XeSS choice is greyed out until one is found.
- **Thread priorities** (PLAY › Settings, left card: Automatic / On / Off): automatic turns on `PALMLINE_HELPER_PRIORITY` and `PALMLINE_TITLE_PRIORITIES` on an Intel card and passes nothing on others (on an 8-core NVIDIA PC they cost about 3 fps).

Please try: change the frame rate or the resolution in the F1 menu, end the game, and see whether the launcher's line and its PLAY › Settings show it; change a key in the F1 menu and look at PLAY › Controls afterwards; on NVIDIA, the Steam search and DLSS with it (the session log names `PALMLINE_UPSCALER=dlss` and `PALMLINE_DLSS_PATH`).

## What 0.3.0 adds

- **Palmline as a runtime**, and any runtime of a name of its own (larp's `bin/larp.exe`, or a program that says "Run an Xbox Series title" of itself): choose its folder like a fork's. Its settings go in by its own names (`PALMLINE_RESOLUTION`, `LARP_RESOLUTION`, …), it is told the console (`--console series-x|series-s`), the budgets and the game's language as options of `run`. A setting a runtime does not have is shown greyed out with "not in this program". Palmline writes its lines into `logs/palmline-<date>-<time>.log` beside itself; that file is followed, so frame rates and causes work from either source.
- **PLAY in parts**: Play (the save profile as a list, story completion from the newest save, play time and average FPS without the warm-up, whether all is ready), Picture, Settings (frame rate, budgets, game start, ray tracing and light, session and display on one page), Controls, Preparation, Advanced (game and runtime folders, the whole start line).
- **Game start** (in Picture): **Skip intro** (on by default) passes `PALMLINE_SKIP_INTRO=1`, or a VIctory fork's own `<NAME>_SKIP_INTRO=1` where its program has it. **Skip prologue** (off by default): on Play, before the start, where the save profile has no save or its newest save is still in the prologue (a completion below that of the save in `saves-template/after-prologue` of the package), that save is added as a new slot; a save past the prologue changes nothing. No save is ever overwritten or deleted; with every slot taken a line says so and the game starts without it. Without that folder in the package the switch is greyed out ("No prologue save in the package"). Please test: a new profile, a profile in the prologue, one past it; then load the added slot in the game.
- **Substitute light goes with ray tracing**: with ray tracing off it is always on (greyed out, ticked), with ray tracing on it is off (greyed out). Its strength starts at 0.2; an old setting of "off" is turned back on.
- **Shaders and pipelines are built by the launcher before the start** (on by default: "Prepare first on start"), with a bar "n of all" and the time still left, where the runtime has the commands (`shaders`, `warm`; it is asked once with `--help` through Proton). They get exactly the start's settings (card, cache and data folder, the runtime's switches), so the start finds what they made. `warm` can take about half an hour the first time; a second run makes only what is missing. Preparation › "Load while building": full, gentle or background. A Palmline built outside its source folder is told where its replacement shaders (`shader-replace`) are, or the window says that none were found. Palmline builds from 2026-12-06 on have `shaders` and `warm`; older packages do not, and then the window says the runtime builds them while it runs.
- **Controls to click** (Palmline): PLAY › Controls shows the actions under headings (movement, combat, vehicle, menu and map, D-pad), each with two keys or mouse buttons as key caps; in the PlayStation and Xbox views every button the game sees, with what it does and the button you press for it; below, the options (mouse sensitivity, inverted axes, swapped sticks, …). Click a binding, then press the key, mouse button or controller button (Esc or 10 s cancel); a binding that is taken asks "swap or replace". Changed bindings are marked; ↺ puts one back, "Reset all" all of the view. Nothing is typed and no file is shown. The list comes from Palmline itself (`palmline controls --list`, builds from 2026-12-06 evening on); the bindings go to it as `PALMLINE_CONTROLS_INI` and apply at the next start. With an older Palmline they are kept, not passed. The controller is read directly (`/dev/input/event*`, as the desktop allows the user).
- **Palmline Launcher**: the same window as its own AppImage (`Palmline-Launcher-<version>-x86_64.AppImage`) for a Palmline package: it takes the `palmline.exe` beside it (or a folder chosen under Advanced), has no Forks tab, no fork downloads and no self-update, and keeps its data in `~/.local/share/palmline-launcher`. Under Advanced it shows the package's version and, where the package names an update address (`update-source.txt`), looks for, installs and rolls back complete packages: downloaded, checked against the SHA-256 of the manifest, swapped as a whole beside the old one, which is kept once.
- **The Proton larp's Linux release would take** (its 1.2.6 scripts): on AMD a Proton that turns FSR 3.1 into FSR 4 first (GE-Proton from 11-16 on, recent proton-cachyos), then Proton Experimental, then GE-Proton from 11-16 on, then stable Proton. On AMD with RADV, GE-Proton 11 before 11-16 and proton-cachyos 11.0 before 20261120 are passed over (they crashed there) and named; one you choose is still taken, with a warning. `--list-protons` shows the order with a note (`fsr4`, `radv-bad`). New defaults: on NVIDIA `PROTON_FORCE_NVAPI=1` and the card's name for vkd3d-proton and DXVK; on AMD `AMD_VULKAN_ICD=RADV` and `PROTON_FSR4_UPGRADE=1` (with a Proton that has it); for Palmline the glass shader on RADV, its pipelines in its own cache, DirectStorage workers and a 128 MB staging buffer. Folders outside home (a game on `/mnt/…`) are opened to umu's container. **The screen stays on** while the game runs on GNOME and KDE (their own inhibitor, no setting changed; `--no-keep-awake` turns it off). On other X11 desktops only with the tick **PLAY › Preparation › Screen › Keep the screen on under X11** (off by default): then the X server's screensaver and power saving are off for the game's time and put back afterwards. The setup's GE-Proton is still 11-16; a GE-Proton before 11-16 no longer counts as there.

Please try in particular: on AMD, what `--list-protons` lists first and whether the game starts with it; on any card, whether the screen stays on through a long run with a pad and is as before afterwards; a game on another drive; a Palmline package with the window (does it start, do frame rates appear, what does Advanced say of its commands), the progress bar with a fork whose scripts translate shaders, and the controller views with a real pad (is it found, does each button land where you pressed).

## What you need

- A 64-bit Linux with a desktop, and a graphics card with its Vulkan driver.
- umu-launcher (your distribution's package `umu-launcher`, or from its GitHub page) and **Proton Experimental** (Steam › Library › Tools) or GE-Proton.
- A fork's Windows package with `victory.exe` (for instance the ready-made release of VIctory-NVIDIA), and Microsoft's 64-bit `d3dcompiler_47.dll` 10.0.x beside `victory.exe` (from a Windows SDK's `Redist\D3D\x64`, or the NuGet package Microsoft.Windows.SDK.CPP, folder `c/Redist/D3D/x64`).
- Your own copy of the game (the folder with `game_scarlett_master.exe`).

## 1. The file

```sh
sha256sum -c VIctory-Launcher-0.3.1-x86_64.AppImage.sha256
chmod +x VIctory-Launcher-0.3.1-x86_64.AppImage
```

## 2. The launch layer alone, from a terminal (first)

Set two names once, with your own paths:

```sh
L=./VIctory-Launcher-0.3.1-x86_64.AppImage
FORK=~/forks/VIctory-NVIDIA      # the folder with victory.exe
GAME=~/Games/the-game            # the folder with game_scarlett_master.exe
```

Then, in this order:

```sh
$L proton --list-protons                          # a) which Protons it finds, best first
$L proton --program "$FORK" --game "$GAME" --check     # b) what it says is missing (✗) or to look at (⚠)
$L proton --program "$FORK" --game "$GAME" --print     # c) the whole command, nothing started
$L proton --program "$FORK" --game "$GAME"             # d) the start
```

For d): play a few minutes if it gets that far, then end the game normally. Then once more and press Ctrl+C in the terminal while it runs (it should end the game within a few seconds).

## 2b. Set up the environment (try this first: the plan, nothing run)

```sh
$L proton --program "$FORK" --game "$GAME" --setup --dry-run > setup-plan.txt; cat setup-plan.txt
```

This only shows the plan. Please send `setup-plan.txt` and say what in it is wrong for your PC (a step offered that you do not need, one marked ✓ that is not there, a command that would not work on your distribution). Then, if you like, in the window (**Set up the environment …**): tick **ge-proton** (no root; about 571 MB into the data folder) and **prepare**, confirm, run, and see whether the next start takes the new GE-Proton (the Proton chips and the check say which). The steps that need root (`max-map`, `nofile`, `ntsync`, `umu-system`) are optional; if you run one, say whether pkexec asked and what `~/.local/share/victory-launcher/setup/setup.log` says. **What the setup did …** lists how to undo each.

## 3. Then the window

```sh
$L
```

- PLAY: under "Advanced" choose the game and the fork's folder (or a Palmline package's), press **Check** under "Preparation", look at the start line at the bottom, press **Start game**. Do lines of the runtime appear in the box while it runs, and frame rates under the start button?
- Press **end it** while the game runs. Afterwards: `pgrep -a -f 'wine|victory|proton'`. Is anything left?
- SAVES: make a new save, use it, start once, then look whether the game kept its save there. If you have a save from Windows, import it as a zip (or put its folder under `~/.local/share/victory-launcher/saves/`) and see what the tab says of it.
- FORKS (optional, uses the network): add `trustno1-coder/VIctory-NVIDIA`, **Look for a ready-made version**, **Get it**.
- PC CHECK: is what it says of your card, driver, Resizable BAR and Vulkan right?

## What to send back

Copy this, fill it in, and attach the log:

```
Distribution and version:          (cat /etc/os-release | head -2)
Kernel:                            (uname -r)
Desktop, X11 or Wayland:           (echo $XDG_SESSION_TYPE)
Graphics card and driver:          (nvidia-smi --query-gpu=name,driver_version --format=csv,noheader   or   vulkaninfo --summary | grep -E 'deviceName|driverInfo')
Proton (name and version):         (the line from --list-protons you used)
umu-launcher version:              (umu-run --version)
Fork and its version:
Did the window open?               yes / no (if no: what the terminal says when you start it from one; it names the OpenGL libraries it did not find)
--check: anything wrong or untrue?
Did the game start? How far?       (menu / loading / playing / crashed after …)
Frame rate (if it played):
Lines and frame rates in the window while it ran?   yes / no
Did "end it" / Ctrl+C end everything?               yes / no (what was left)
Saves: kept and found again?       yes / no
Setup plan: anything wrong for this PC?   (and which steps you ran, with what result)
Anything said in words you did not understand, or that was wrong:
```

The logs: `~/.local/share/victory-launcher/logs/last.log` (the newest start) and the newest `program-<time>.log` beside it (what the program itself printed; with 0.2.0 the same lines are also in last.log). With two cards, say which one you chose under PLAY › Preparation › graphics card, or "automatic". If the game crashed, also the newest file in `~/.local/share/victory-launcher/prefixes/<fork>/umu/drive_c/users/steamuser/AppData/Local/victory/logs/`. Look into them before you send them; they hold your paths, nothing else of you.

---

# Die Linux-Ausgabe testen

Danke fürs Ausprobieren. Gebaut wurde diese Ausgabe auf einem Rechner, der unter Linux keine Grafikkarte hat; die ersten Läufe auf echten Karten sind die der Tester. Was du herausfindest, entscheidet, ob sie mehr als eine Vorschau ist. Persönliche Daten braucht es dafür nicht; wo ein Pfad deinen Benutzernamen zeigt, kannst du ihn vor dem Senden durch `<user>` ersetzen.

## Das erste Ergebnis, und was 0.2.0 ändert

Die ersten Läufe (Intel Arc mit eingebauter Radeon, Wayland, Proton Experimental, umu-launcher; ein Fork, der unter Windows über seine Skripte gestartet wird) zeigten: Fenster, Prüfungen und „beenden“ gingen; das Spiel lief mit Ton, aber weißem oder schwarzem Bild bei 0 bis 2 Bildern pro Sekunde. Ein Urteil über Linux ist das noch nicht, denn mit 0.1.0:

- **Ein Fork mit Startskripten bekam nur die wenigen Einstellungen des Launchers.** Unter Windows wird so ein Fork (einer mit `scripts\play.ps1`, oft mit einer `play-nvidia.ps1` daneben) über seine Skripte gestartet; die setzen die meisten seiner Einstellungen und entscheiden manches nach der Karte (eine Intel Arc startet als Series S und ohne Raytracing). 0.2.0 liest diese Einstellungen aus den Skripten und gibt sie mit; der Tab SPIELEN zeigt, wie viele, und ein Klick listet sie auf, mit dem, was sich nicht übernehmen ließ.
- **Die eigenen Zeilen des Programms kamen unter umu-run nicht an:** keine Bildraten im Fenster, nichts vom Programm im Protokoll. 0.2.0 startet das Programm über Windows' `cmd` mit seiner Ausgabe in einer Datei (`logs/program-<Zeit>.log`) und liest diese Datei mit.
- **Microsofts `d3dcompiler_47.dll` fehlte**; die Prüfung sagte das, der Start ging darüber hinweg. 0.2.0 fragt vor so einem Start.
- Bei zwei Karten wurde nicht gesagt, welche das Spiel nahm. 0.2.0 sagt es und lässt eine wählen (SPIELEN › Vorbereitung › Grafikkarte).
- **Die Shader wurden übersetzt, während das Spiel lief** (die erste 3D-Szene stockt dann). 0.2.0 bietet vor einem ersten Start die eigene Vorbereitung des Forks an (**Shader übersetzen**, wie das `-Prepare` seiner Skripte), und gibt den Shader-Caches von vkd3d-proton und NVIDIA einen Ordner je Fork, damit der nächste Start sie nicht neu baut.
- Neu: Vorgaben für den Hersteller der Karte (SPIELEN › Vorgaben; auf NVIDIA sind drei an, auf AMD und Intel ist eine angeboten, aus), jede mit ihrem Grund; eine Warnung bei einer eingehängten DLL im Ordner des Spiels; bei 32 GB oder weniger ein Wort zum Speicher, und `--memory-cap <GB>` für einen Lauf in einem Bereich mit Grenze. Wer zwei Fassungen vergleicht, vergleicht den zweiten von zwei Läufen hintereinander.
- Neu: **Umgebung einrichten** (SPIELEN › VORBEREITUNG, oder der PC-Check): ein Plan dessen, was dein Rechner und der Fork brauchen, jeder Schritt mit dem Warum, den genauen Befehlen, den Downloads mit ihren Prüfsummen und wie er rückgängig geht. Nichts läuft ohne dein Kreuz und deine Bestätigung. Siehe Schritt 2b unten.

**Bitte 0.2.0 noch einmal laufen lassen**, mit demselben Fork, erst aus dem Terminal (Schritt 2 unten), dann aus dem Fenster, und das Protokoll wieder schicken. Wer noch 0.1.0 hat: Die Leistungsanzeige im Spiel (F3; `VICTORY_PANEL=1`) ist der einzige Ort, an dem es seine Zahlen zeigt. Ein Bildschirmfoto davon hilft.

## Was 0.3.1 dazubringt

- **Palmlines Menü im Spiel (F1) und der Launcher teilen ihre Einstellungen.** Vor jedem Start schreibt der Launcher `palmline-start.ini` in seinen Datenordner (`~/.local/share/palmline-launcher`, oder `victory-launcher`) mit den Werten, mit denen er startet, und gibt Palmline den Pfad als `PALMLINE_START_SETTINGS` mit (so, wie Windows ihn sieht, `Z:\…`). Was du im F1-Menü änderst, schreibt Palmline dort hinein; nach dem Spiel und beim Öffnen des Fensters übernimmt der Launcher es in seine eigenen Einstellungen und sagt es in einer Zeile („Im Spiel geändert (F1-Menü): Bildrate 60, Auflösung 1920x1080“). Einen Wert, den er nicht kennt, lässt er, wie er war, und sagt es. Schlüssel, die der Launcher nicht kennt, bleiben in der Datei. Bildraten außer 30 und 60 (40, 120, ohne Grenze) und Größen, die die Zeilen nicht anbieten, erscheinen als eigener Chip.
- **Im F1-Menü geänderte Belegungen** liest der Launcher nach dem Spiel und beim Öffnen des Fensters aus `controls/palmline-controls.ini` zurück. Palmline bekommt diese Datei jetzt auch, bevor der Launcher eine geschrieben hat, damit das F1-Menü dort hinein speichert.
- **Palmlines Hochskalierer und Frame Generation** (SPIELEN › Einstellungen, mittlere Karte): der Hochskalierer als eine Liste (der eigene des Spiels, das FidelityFX des Spiels, DLSS, FSR, XeSS, DittoSR), sein Modus (nur für DLSS, FSR, XeSS, DittoSR), Frame Generation (2×–4×), der Generator (DLSS, FSR, MVFG, DittoSR), NVIDIA Reflex, das Preset von DLSS. **Alles aus, bis du es wählst**: sonst gibt der Launcher `PALMLINE_UPSCALER=off` mit. DLSS und Reflex nur auf einer NVIDIA-Karte. FSR braucht `fsr\amd_fidelityfx_loader_dx12.dll` neben `palmline.exe` (Palmlines Paket hat es). **nvngx_dlss.dll ist nicht im Paket** (NVIDIAs Lizenz erlaubt das einem Open-Source-Paket nicht): **Steam-Bibliotheken durchsuchen** sucht sie in den Ordnern deiner Spiele und in Steams Präfixen (nur lesend), oder **Ordner wählen …**; `nvngx_dlssg.dll` und `nvngx_dlssd.dll` kommen aus dem Wine-Ordner des NVIDIA-Treibers. Kopiert wird nichts: Liegen die DLLs in verschiedenen Ordnern, legt der Launcher in seinem eigenen `dlss-links/` Verweise darauf an und gibt diesen als `PALMLINE_DLSS_PATH` mit. Was eine Wahl nicht durchlässt (keine NVIDIA-Karte, eine fehlende DLL), sagt er beim Start.
- **Steuerung**: Palmlines neuere Liste (44 Aktionen, die neue Gruppe **Fliegen**, Aktionen ohne Standardtaste wie Gehen oder Hupe).
- **XeSS** als Palmlines Hochskalierer auf jeder Karte: `libxess.dll` ist nicht im Paket; „DLSS-/XeSS-DLL suchen“ sucht sie in den Steam-Bibliotheken (nur lesend), oder ihren Ordner wählen; ihr Ordner geht als `PALMLINE_XESS_PATH` an Palmline. Die Wahl XeSS bleibt grau, bis eine gefunden ist.
- **Thread-Prioritäten** (SPIELEN › Einstellungen, linke Karte: Automatisch / An / Aus): Automatisch schaltet `PALMLINE_HELPER_PRIORITY` und `PALMLINE_TITLE_PRIORITIES` auf einer Intel-Karte ein und übergibt auf anderen nichts (auf einem 8-Kern-PC mit NVIDIA kosteten sie etwa 3 fps).

Bitte ausprobieren: im F1-Menü die Bildrate oder die Auflösung ändern, das Spiel beenden und schauen, ob die Zeile des Launchers und SPIELEN › Einstellungen es zeigen; eine Taste im F1-Menü ändern und danach SPIELEN › Steuerung ansehen; auf NVIDIA die Suche in Steam und DLSS damit (das Sitzungsprotokoll nennt `PALMLINE_UPSCALER=dlss` und `PALMLINE_DLSS_PATH`).

## Was 0.3.0 dazubringt

- **Palmline als Laufzeit**, und jede Laufzeit eigenen Namens (larps `bin/larp.exe`, oder ein Programm, das „Run an Xbox Series title“ von sich sagt): ihren Ordner wählen wie den eines Forks. Ihre Einstellungen gehen unter ihren eigenen Namen hinein (`PALMLINE_RESOLUTION`, `LARP_RESOLUTION`, …), sie bekommt die Konsole gesagt (`--console series-x|series-s`), die Speichergrenzen und die Sprache des Spiels als Optionen von `run`. Eine Einstellung, die eine Laufzeit nicht hat, steht ausgegraut da, mit „nicht in diesem Programm“. Palmline schreibt seine Zeilen in `logs/palmline-<Datum>-<Zeit>.log` neben sich; diese Datei wird mitgelesen, so kommen Bildraten und Ursachen aus beiden Quellen.
- **SPIELEN in Teilen**: Spielen (das Spielstand-Profil als Liste, der Fortschritt der Geschichte aus dem neuesten Spielstand, Spielzeit und durchschnittliche FPS ohne die Aufwärmzeit, ob alles bereit ist), Bild, Einstellungen (Bildrate, Speicher, Spielstart, Raytracing und Licht, Sitzung und Anzeige auf einer Seite), Steuerung, Vorbereitung, Erweitert (Ordner von Spiel und Laufzeit, die ganze Startzeile).
- **Spielstart** (in Bild): **Intro überspringen** (an ab Werk) gibt `PALMLINE_SKIP_INTRO=1` mit, bei einem VIctory-Fork dessen eigenes `<NAME>_SKIP_INTRO=1`, wo sein Programm es kennt. **Prolog überspringen** (aus ab Werk): Beim Spielen kommt vor dem Start der Spielstand aus `saves-template/after-prologue` des Pakets als neuer Platz dazu, wenn das Spielstand-Profil keinen Spielstand hat oder der neueste noch im Prolog steht (weniger Fortschritt als dieser); ein Spielstand nach dem Prolog ändert nichts. Kein Spielstand wird je überschrieben oder gelöscht; sind alle Plätze belegt, sagt das eine Zeile, und das Spiel startet ohne ihn. Fehlt der Ordner im Paket, ist der Schalter grau („Kein Prolog-Spielstand im Paket“). Bitte testen: ein neues Profil, eines im Prolog, eines danach; dann den neuen Platz im Spiel laden.
- **Ersatzlicht hängt am Raytracing**: bei RT aus immer an (ausgegraut, angehakt), bei RT an aus (ausgegraut). Die Stärke beginnt bei 0,2; eine alte Einstellung „aus“ wird wieder eingeschaltet.
- **Shader und Pipelines baut der Launcher vor dem Start** (von Haus aus an: „Beim Start zuerst vorbereiten“), mit einem Balken „n von allen“ und der Zeit, die es noch dauert, wo die Laufzeit die Befehle dafür hat (`shaders`, `warm`; sie wird einmal mit `--help` über Proton gefragt). Sie bekommen genau die Einstellungen des Starts (Karte, Cache- und Datenordner, die Schalter der Laufzeit), damit der Start findet, was sie gebaut haben. `warm` kann beim ersten Mal etwa eine halbe Stunde dauern; ein zweiter Lauf baut nur, was fehlt. Vorbereitung › „Last beim Bauen“: voll, schonend oder Hintergrund. Einem Palmline, das außerhalb seines Quellordners gebaut ist, wird genannt, wo seine Ersatz-Shader (`shader-replace`) liegen, oder das Fenster sagt, dass keine gefunden wurden. Palmline-Builds ab dem 6.12.2026 haben `shaders` und `warm`; ältere Pakete nicht, dann sagt das Fenster, dass die Laufzeit sie baut, während sie läuft.
- **Steuerung zum Anklicken** (Palmline): SPIELEN › Steuerung zeigt die Aktionen unter Überschriften (Bewegung, Kampf, Fahrzeug, Menü & Karte, D-Pad), jede mit zwei Tasten oder Maustasten als Tastenkappen; in den Ansichten PlayStation und Xbox jeden Knopf, den das Spiel bekommt, mit dem, was er tut, und dem Knopf, den du dafür drückst; darunter die Optionen (Mausempfindlichkeit, umgekehrte Achsen, getauschte Sticks, …). Eine Belegung anklicken, dann Taste, Maustaste oder Knopf drücken (Esc oder 10 s brechen ab); ist die Belegung vergeben, kommt die Frage „Tauschen oder Ersetzen“. Geänderte Belegungen sind markiert; ↺ setzt eine zurück, „Alle zurücksetzen“ die ganze Ansicht. Nichts wird getippt, keine Datei gezeigt. Die Liste kommt von Palmline selbst (`palmline controls --list`, Builds ab dem Abend des 6.12.2026); die Belegung geht als `PALMLINE_CONTROLS_INI` an Palmline und gilt ab dem nächsten Start. Mit einem älteren Palmline wird sie aufgehoben, nicht übergeben. Der Controller wird direkt gelesen (`/dev/input/event*`, soweit der Desktop es dem Benutzer erlaubt).
- **Palmline Launcher**: dasselbe Fenster als eigenes AppImage (`Palmline-Launcher-<Version>-x86_64.AppImage`) für ein Palmline-Paket: Er nimmt das `palmline.exe` neben sich (oder einen unter Erweitert gewählten Ordner), hat keinen Forks-Tab, keine Fork-Downloads und kein Selbst-Update und legt seine Daten in `~/.local/share/palmline-launcher` ab. Unter Erweitert zeigt er die Version des Pakets und, wo das Paket eine Update-Adresse nennt (`update-source.txt`), sucht, installiert und nimmt ganze Pakete zurück: geholt, gegen die SHA-256 des Manifests geprüft, als Ganzes neben dem alten ausgetauscht, das einmal aufgehoben wird.
- **Das Proton, das larps Linux-Ausgabe nähme** (ihre Skripte von 1.2.6): auf AMD zuerst ein Proton, das FSR 3.1 zu FSR 4 macht (GE-Proton ab 11-16, neuere proton-cachyos), dann Proton Experimental, dann GE-Proton ab 11-16, dann stabiles Proton. Auf AMD mit RADV werden GE-Proton 11 vor 11-16 und proton-cachyos 11.0 vor 20261120 übergangen (sie stürzten dort ab) und genannt; ein selbst gewähltes wird trotzdem genommen, mit einer Warnung. `--list-protons` zeigt die Reihenfolge mit einem Hinweis (`fsr4`, `radv-bad`). Neue Voreinstellungen: auf NVIDIA `PROTON_FORCE_NVAPI=1` und der Name der Karte für vkd3d-proton und DXVK; auf AMD `AMD_VULKAN_ICD=RADV` und `PROTON_FSR4_UPGRADE=1` (mit einem Proton, das es kann); für Palmline der Glas-Shader auf RADV, seine Pipelines im eigenen Cache, Threads für DirectStorage und ein Puffer von 128 MB. Ordner außerhalb von Home (ein Spiel auf `/mnt/…`) werden für den Container von umu freigegeben. **Der Bildschirm bleibt an**, solange das Spiel läuft, unter GNOME und KDE (deren eigene Sperre, keine Einstellung geändert; `--no-keep-awake` schaltet es ab). Auf anderen X11-Desktops nur mit dem Haken **SPIELEN › Vorbereitung › Bildschirm › Bildschirm unter X11 anlassen** (ab Werk aus): dann sind Bildschirmschoner und Energiesparen des X-Servers für die Zeit des Spiels aus und danach wieder wie vorher. Das GE-Proton der Einrichtung bleibt 11-16; ein GE-Proton vor 11-16 zählt nicht mehr als vorhanden.

Bitte besonders ausprobieren: auf AMD, was `--list-protons` zuerst nennt und ob das Spiel damit startet; auf jeder Karte, ob der Bildschirm bei einem langen Lauf mit Pad anbleibt und danach wie vorher ist; ein Spiel auf einem anderen Laufwerk; ein Palmline-Paket mit dem Fenster (startet es, kommen Bildraten, was sagt „Erweitert“ zu seinen Befehlen), den Fortschrittsbalken mit einem Fork, dessen Skripte Shader übersetzen, und die Controller-Ansichten mit einem echten Pad (wird es gefunden, kommt jeder Knopf dort an, wo du gedrückt hast).

## Was du brauchst

- Ein 64-Bit-Linux mit Desktop und eine Grafikkarte mit ihrem Vulkan-Treiber.
- umu-launcher (das Paket `umu-launcher` deiner Distribution, oder von seiner GitHub-Seite) und **Proton Experimental** (Steam › Bibliothek › Werkzeuge) oder GE-Proton.
- Das Windows-Paket eines Forks mit `victory.exe` (etwa das fertige Release von VIctory-NVIDIA) und Microsofts 64-Bit-`d3dcompiler_47.dll` 10.0.x neben `victory.exe` (aus dem `Redist\D3D\x64` eines Windows SDK, oder aus dem NuGet-Paket Microsoft.Windows.SDK.CPP, Ordner `c/Redist/D3D/x64`).
- Dein eigenes Exemplar des Spiels (der Ordner mit `game_scarlett_master.exe`).

## 1. Die Datei

```sh
sha256sum -c VIctory-Launcher-0.3.1-x86_64.AppImage.sha256
chmod +x VIctory-Launcher-0.3.1-x86_64.AppImage
```

## 2. Zuerst die Startschicht allein, aus einem Terminal

Einmal zwei Namen setzen, mit deinen Pfaden:

```sh
L=./VIctory-Launcher-0.3.1-x86_64.AppImage
FORK=~/forks/VIctory-NVIDIA      # der Ordner mit victory.exe
GAME=~/Games/das-spiel           # der Ordner mit game_scarlett_master.exe
```

Dann, in dieser Reihenfolge:

```sh
$L proton --list-protons                          # a) welche Protons es findet, das beste zuerst
$L proton --program "$FORK" --game "$GAME" --check     # b) was laut ihm fehlt (✗) oder anzusehen ist (⚠)
$L proton --program "$FORK" --game "$GAME" --print     # c) der ganze Befehl, nichts wird gestartet
$L proton --program "$FORK" --game "$GAME"             # d) der Start
```

Zu d): ein paar Minuten spielen, wenn es so weit kommt, dann das Spiel normal beenden. Danach noch einmal, und während es läuft im Terminal Strg+C drücken (es sollte das Spiel in wenigen Sekunden beenden).

## 2b. Umgebung einrichten (das zuerst: der Plan, nichts wird ausgeführt)

```sh
$L proton --program "$FORK" --game "$GAME" --setup --dry-run --lang de > setup-plan.txt; cat setup-plan.txt
```

Das zeigt nur den Plan. Bitte `setup-plan.txt` schicken und sagen, was darin für deinen Rechner nicht stimmt (ein angebotener Schritt, den du nicht brauchst, einer mit ✓, der nicht da ist, ein Befehl, der auf deiner Distribution nicht ginge). Danach, wenn du magst, im Fenster (**Umgebung einrichten …**): **ge-proton** ankreuzen (ohne root; etwa 571 MB in den Datenordner) und **prepare**, bestätigen, ausführen, und sehen, ob der nächste Start das neue GE-Proton nimmt (die Proton-Chips und die Prüfung sagen, welches). Die Schritte mit root (`max-map`, `nofile`, `ntsync`, `umu-system`) sind freiwillig; wenn du einen ausführst, sag, ob pkexec gefragt hat und was `~/.local/share/victory-launcher/setup/setup.log` sagt. **Was die Einrichtung tat …** listet, wie jeder rückgängig geht.

## 3. Dann das Fenster

```sh
$L
```

- SPIELEN: unter „Erweitert“ das Spiel und den Ordner des Forks (oder eines Palmline-Pakets) wählen, unter „Vorbereitung“ **Prüfen** drücken, die Startzeile unten ansehen, **Spiel starten** drücken. Erscheinen Zeilen der Laufzeit im Kasten, während es läuft, und Bildraten unter dem Startknopf?
- **beenden** drücken, während das Spiel läuft. Danach: `pgrep -a -f 'wine|victory|proton'`. Läuft noch etwas?
- SPIELSTÄNDE: einen neuen Spielstand anlegen, verwenden, einmal starten, dann sehen, ob das Spiel seinen Stand dort behalten hat. Wenn du einen Spielstand von Windows hast: als Zip importieren (oder seinen Ordner nach `~/.local/share/victory-launcher/saves/` legen) und sehen, was der Tab dazu sagt.
- FORKS (wahlweise, geht ins Netz): `trustno1-coder/VIctory-NVIDIA` hinzufügen, **Fertige Version suchen**, **holen**.
- PC-CHECK: Stimmt, was er über Karte, Treiber, Resizable BAR und Vulkan sagt?

## Was du zurückschickst

Kopieren, ausfüllen und das Protokoll anhängen:

```
Distribution und Version:          (cat /etc/os-release | head -2)
Kernel:                            (uname -r)
Desktop, X11 oder Wayland:         (echo $XDG_SESSION_TYPE)
Grafikkarte und Treiber:           (nvidia-smi --query-gpu=name,driver_version --format=csv,noheader   oder   vulkaninfo --summary | grep -E 'deviceName|driverInfo')
Proton (Name und Version):         (die Zeile aus --list-protons, die du benutzt hast)
umu-launcher-Version:              (umu-run --version)
Fork und seine Version:
Ging das Fenster auf?              ja / nein (wenn nein: was das Terminal sagt, wenn du es aus einem startest; es nennt die OpenGL-Bibliotheken, die es nicht fand)
--check: etwas falsch oder unwahr?
Startete das Spiel? Wie weit?      (Menü / Laden / Spielen / Absturz nach …)
Bildrate (falls es lief):
Zeilen und Bildraten im Fenster, während es lief?   ja / nein
Haben „beenden“ / Strg+C alles beendet?             ja / nein (was übrig blieb)
Spielstände: behalten und wiedergefunden?           ja / nein
Plan der Einrichtung: etwas falsch für diesen Rechner?   (und welche Schritte du ausgeführt hast, mit welchem Ergebnis)
Etwas in Worten gesagt, das du nicht verstanden hast, oder das falsch war:
```

Die Protokolle: `~/.local/share/victory-launcher/logs/last.log` (der neueste Start) und die neueste `program-<Zeit>.log` daneben (was das Programm selbst ausgegeben hat; mit 0.2.0 stehen dieselben Zeilen auch in last.log). Bei zwei Karten dazu, welche du unter SPIELEN › Vorbereitung › Grafikkarte gewählt hast, oder „automatisch“. Ist das Spiel abgestürzt, dazu die neueste Datei in `~/.local/share/victory-launcher/prefixes/<fork>/umu/drive_c/users/steamuser/AppData/Local/victory/logs/`. Vor dem Senden hineinsehen; sie enthalten deine Pfade, sonst nichts von dir.
