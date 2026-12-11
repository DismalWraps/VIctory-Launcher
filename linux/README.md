# VIctory Launcher for Linux (preview)

The Linux edition of the [VIctory Launcher](../README.md): a window to choose your own copy of the game, a fork of [VIctory](https://github.com/Marvisak/VIctory), its settings and a save, and to start the fork's **unchanged Windows program under Proton**. It looks and works as the Windows launcher does, as far as this first edition goes; what is in it and what follows is listed below.

*Deutsch: [README.de.md](README.de.md)*

![The Play tab](docs/screenshots/play.png)

It is one file, an AppImage: nothing is installed to run it, and no game files are included or downloaded. You need your own copy of the game.

**This is a preview.** The forks are written for Windows. That their Windows programs run under Proton is known from a few PCs and short runs (see the forks' own notes, for instance `docs/linux-proton.md` of VIctory-NVIDIA). The window and the launch layer have been tested only with stand-in programs, not with the game on a real graphics card: see [What is not tested yet](#what-is-not-tested-yet). Testers: [TESTERS.md](TESTERS.md).

## Two parts

**`victory-proton`**, the launch layer: one bash script that starts a fork's `victory.exe` under Proton. It can be used by itself from a terminal; the window uses it for every start, and the line it runs is shown at the bottom of the window.

- It takes a **runner** in this order and says which: `umu-run` ([umu-launcher](https://github.com/Open-Wine-Components/umu-launcher)) with a Proton it finds or is given; else Steam's Proton by itself (`PROTONPATH`, or one it finds); else plain `wine`, which it calls the last resort. A Proton is looked for in Steam's libraries, in `compatibilitytools.d` (Steam's, Flatpak's, the system's) and in the data folder, and taken in the order larp's Linux release takes it (below): on AMD a Proton that turns FSR 3.1 into FSR 4 first; then Proton Experimental; then GE-Proton from 11-16 on; then Steam's stable Proton by version; then older GE-Protons and proton-cachyos. One chosen (PLAY › Proton, `--proton`, `PROTONPATH`) is always taken as chosen.
- **One Wine prefix per fork** (and runner), in its data folder: forks cannot disturb each other.
- The settings go to the program as `VICTORY_*` variables, or as `play --set NAME=VALUE` to a program that takes them so (it would drop the variables); which, it reads from the program. The saves' folder (`VICTORY_DATA_DIR`), the cache (`VICTORY_CACHE_DIR`), the key bindings (`VICTORY_CONTROLS_FILE`) and the title's executable are given as Windows paths (`Z:\home\…`: Wine shows the Linux file system as drive Z:). A path Windows cannot take (with `\ : * ? " < > |` in a name) is said, not passed.
- **Before a start it checks and says what is missing**, in plain words, with the way to it: a 64-bit prefix, a Vulkan driver for the graphics card the kernel names, vkd3d-proton in the Proton chosen, `d3dcompiler_47.dll` (Microsoft's 64-bit 10.0.x beside `victory.exe`; Wine's own refuses several of the runtime's helper shaders, the one of winetricks is too old) and the DXC files (`dxcompiler.dll`, `dxil.dll`) where the program uses them, the open-file limit, `vm.max_map_count`, the game folder, and how the saves' folder is laid out (the same kinds and words as the Windows launcher's Saves tab). For a start it **installs nothing, fetches nothing and changes no setting of the system**: it says what to do. umu-launcher is kept off the network too (`UMU_RUNTIME_UPDATE=0`, and no Proton fetched unasked), unless you allow it. The one exception is **Set up the environment** (below), and only for the steps you tick and confirm.
- **A fork that is started through its scripts on Windows** (`scripts/play.ps1`, often with a wrapper such as `play-nvidia.ps1`) gets those scripts' settings: the window reads them out of the scripts' text (the settings tables, `$settings.NAME = 'value'`, and the simple conditions on the scripts' switches, the card's maker and memory and the processors), works the conditions out from what is chosen and found here, and passes them. What it cannot work out it lists as not taken, with its condition, to be added by hand. Its own switches have the last word. Where a script decides for the card (an Intel Arc is started as Series S and without ray tracing), the window does the same and says the script's sentence. Started alone, `victory-proton` asks the window's program beside it for the same.
- **The program's own lines** (the runtimes write them, the frame rates among them, to stderr) come through a file: the program is started through Windows' `cmd` with both its streams in `logs/program-<time>.log`, which `victory-proton` follows into the window and the session log. Under umu-run they did not come back otherwise. `--direct-stdio` starts it as it is.
- **Two cards:** the PC check says which one the game takes, and PLAY › Preparation › graphics card chooses one (a runtime of a name of its own is also told its name, as `<NAME>_D3D12_ADAPTER`): the launcher then passes `MESA_VK_DEVICE_SELECT=<vendor:device>!` (only that card in Vulkan's list) and, where `vulkaninfo` names it, `VKD3D_FILTER_DEVICE_NAME` and `DXVK_FILTER_DEVICE_NAME`.
- `--print` shows the whole command and every variable it sets, and starts nothing. Every start is written to a log in its data folder (the newest 20 are kept), and the program's exit code is handed back.

**The window** (`victory-launcher`, Rust with [egui](https://github.com/emilk/egui)): the Windows launcher 1.7.0's tabs, cards, chips and colours, its backdrop and symbol, German and English.

## Set up the environment

**PLAY › PREPARATION › Set up the environment …** (or the same button on the PC check, or `victory-proton --setup` in a terminal) lists what this PC and the fork need for the best result, as a plan of steps. Each step says why it helps here, the exact commands, what it downloads (address, size, SHA-256 and where that checksum comes from), where it writes, whether it needs root, and how to undo it. ✓ marks what is there already, ⓘ what is only said. **Nothing runs without your tick and the confirmation under the list**; in a terminal each step is asked (`[y/N/a/q]`).

![Set up the environment](docs/screenshots/setup.png)

| Step | What it does | Root |
| --- | --- | --- |
| `umu` | umu-launcher 1.4.4, the project's own zipapp (needs Python 3.10 or newer), unpacked into `tools/umu/` of the data folder | no |
| `umu-system` | umu-launcher as a package: on Arch and its kin `pacman -S --needed --noconfirm umu-launcher` (multilib); on Debian 12/13, Ubuntu 24.04/26.04 and Fedora 43/44 the project's own `.deb`/`.rpm` of release 1.4.4, installed with `apt-get`/`dnf`. Elsewhere (openSUSE and others) only said | yes |
| `ge-proton` | GE-Proton11-16 (about 571 MB), unpacked into `tools/protons/` of the data folder, where `victory-proton` finds it. From 11-15 on it carries the fix for the Wine server's slow handling of tens of thousands of memory views; from 11-16 on its vkd3d-proton also translates the title's shaders that older ones turn into SPIR-V a driver can crash on, and on AMD it turns FSR 3.1 into FSR 4. A GE-Proton before 11-16 does not count as there | no |
| `dxc` | DXC's `dxcompiler.dll` from Microsoft's DirectXShaderCompiler release v1.9.2609 (`dxc_2026_09_29.zip`, about 31 MB; LLVM/NCSA licence, kept beside it) into `tools/dxc/` of the data folder, named with `VICTORY_DXC` at every start; `dxil.dll` is left out (Microsoft's terms: Windows only) | no |
| `max-map` | `vm.max_map_count` to 1048576 (now and in `/etc/sysctl.d/80-victory-launcher.conf`), where it is under 262144 | yes |
| `nofile` | the open-file limit's hard limit to 524288 for new sessions (`/etc/systemd/{system,user}.conf.d/80-victory-launcher.conf`), where it is lower | yes |
| `ntsync` | the kernel's ntsync module loaded now and at every start (`/etc/modules-load.d/ntsync.conf`), on kernel 6.14 or newer that has it; Proton 11 then uses it | yes |
| `prepare` | the fork's own preparation (translating the shaders), the same as **Translate shaders** | no |
| `vkd3d`, `d3dcompiler`, `card`, `wineserver`, `caches` | advice only: no vkd3d-proton release newer than the 3.2.0 in today's Protons is published; Microsoft's `d3dcompiler_47.dll` comes under Microsoft's licence terms, which the launcher does not accept for you (where to get it is said); the card is chosen on the Play tab; the Wine server fix comes with GE-Proton; the shader caches are given at every start already | – |

What it fetches comes only from the projects' own release pages on GitHub, at the versions written in `victory-proton`, checked against the SHA-256 GitHub names for each file; a file with another checksum is deleted and the step fails. Nothing goes into the game's folder or the fork's. A step that needs root runs one command at a time through `pkexec` (from the window; your desktop asks for the password) or `sudo` (in a terminal); the launcher itself never runs as root (`victory-proton` refuses to). What ran is in `setup/setup.log`. **What the setup did …** lists what it put into the data folder (and removes it when asked) and the commands that revert what it changed in the system, for you to run.

## What is in this first Linux edition

| | |
| --- | --- |
| **Runtimes** | a VIctory fork's `victory.exe`, **Palmline**'s `palmline.exe`, larp's `bin/larp.exe`, or any program that says "Run an Xbox Series title" of itself. A runtime of a name of its own gets the settings by its own names (`PALMLINE_RESOLUTION`, `LARP_RESOLUTION`, … as the Windows launcher 1.6.0 converts them, which 1.7.0 keeps; a fork that renamed its switches is found by its `<NAME>_DATA_DIR` the same way), the console as `--console series-x|series-s`, the budgets and the game's language as options of `run`; a setting it does not have is shown greyed out ("not in this program"). Its own log beside it (`logs/<name>-<date>-<time>.log`) is followed where its lines do not come through the batch file |
| **Play** | in six parts: **Play** (the save profile as a list, each with its newest save's mission, story completion and day; the story completion as a bar; play time and average FPS without the warm-up for this fork and profile; whether shaders and pipelines are ready), **Picture**, **Settings** (frame rate, memory, game start, ray tracing and light, session and display; for Palmline also its upscaler (DLSS on NVIDIA with your own `nvngx_dlss.dll`, found by a read-only search in the Steam libraries or by a folder you choose; FSR from its package; XeSS on any card with your own `libxess.dll`, found the same way), frame generation, Reflex, the DLSS model and the thread priorities (automatic: on with an Intel card), all off unless chosen; what Palmline's in-game menu (F1) changes comes back into these settings; the substitute light is always on with ray tracing off and off with it; **Skip intro**, on by default, passes `PALMLINE_SKIP_INTRO=1` or the fork's own `<NAME>_SKIP_INTRO=1`; **Skip prologue**, off by default, adds the package's save after the prologue, `saves-template/after-prologue`, as a new slot before the start where the save profile has no save or its newest is still in the prologue, never over a save, and is greyed out where the package has none; **No nudity**, off by default, Palmline only, passes `PALMLINE_NO_NUDITY=1`: the trainer does not undress your own character and dresses them again when they wear nothing, as under F1 > Display > Content in the game), **Controls** (for Palmline, from its own list: every action under its heading with two keys or mouse buttons as key caps; for the controller every button the game sees, with what it does and the button pressed for it, in PlayStation's or Xbox's signs; the options such as mouse sensitivity or swapped sticks; click and press; swap or replace where the binding is taken; reset one or all; nothing to type, no file to edit; given to Palmline as `PALMLINE_CONTROLS_INI` at the start), **Preparation** (shaders and pipelines built by the launcher before the title starts, with a bar "n of all", on by default; the load they may take: full, gentle, background; the graphics card; the screen under X11; the check, Proton and the card maker's defaults), **Advanced** (the game and the runtime, the game's language, the whole start line). Also: the game (with what its `MicrosoftGame.config` says: name, version, time played), the fork in use, the four profiles (Series X 4K, smaller, Series S, custom), the picture's rows the fork's program has (output size, internal size, upscaler, frame rate, window size, DLSS, frame generation), ray tracing and the substitute light, the performance overlay, the save in use; PREPARATION shows what `victory-proton --check` says, folded to what needs looking at; the Proton to take; the visible start line; the session's lines live; **end it** (asked to end, then ended after the grace time); frame rates read while it runs |
| **Forks** | add a project by GitHub `owner/name` or link, or a folder of your own; fetch its ready-made version (the release's `.exe` or `.zip`, compared with the SHA-256 GitHub names, after a question; the one before kept as `.old`); use, start, open its folder, take it off the list; its own arguments and `VICTORY_…` switches; started as automatic / `play` / `run`; what it ran at here; **PortWatch lists** (a button, nothing is fetched before **Load**: the Lab builds from `portwatch-vi.xyz/api/lab/builds` and the tracker from `portwatch-vi.xyz/data/tracker.json`, each with **Add**, which only puts the project in the list); a release that has `SHA256SUMS.txt` or `<file>.sha256` beside the file is compared with that list too (a file it names with another SHA-256 is refused); a folder with only source or a tool is said to be one ("cannot start the game"); **PLAY › Play › Lab test**, the preset of 4K output drawn at 1440p (DLSS or FSR Quality), frame generation off, overlay on |
| **Saves** | the fork's own and the launcher's saves: new, use, copy, rename, delete (moved aside), the shape check with the Windows launcher's words, the **automatic fix with a copy of the whole folder kept first** (before a start, when a save is taken into use, and with **Fix**), zip export and import, take over a save a runtime has in a prefix, backup before each start (with checksums, read again and compared) and bringing one back |
| **Mods** | Palmline's mods, as the Windows launcher 1.7.0's Mods tab has them: the list of the package's `mods/` folder (what `palmline.exe mods list --json --dir <package>/mods` says, asked through the runner, `victory-proton --ask-mods`; where Palmline cannot be asked, the folder and the `mod.toml` files are read directly and the window says so) with each mod's state, kind, source, licence and the reason it loads or not; **Turn off / Turn on** (the mod's folder or file is moved into `mods/.disabled/` and back, never over another); a legacy `.dll`/`.asi` without a manifest loads only after you confirm it once (one block with its SHA-256 in `legacy-confirmed.toml`, after a question); a mod in quarantine is let out by taking its entry out of `quarantine.toml`, after a question; **Install zip / Install folder** (a zip with `..`, an absolute path or a drive letter is refused whole before anything is unpacked, nothing with a link is taken, the mod is checked with `mods check --json`, what is written where is shown and asked, an existing mod is moved into `mods/.disabled/`, never deleted, and keeps its `settings.toml` and `store/`); the nine **hotkey slots** of the in-game mod menu in `hotkeys.toml` (key names checked, clashes with Palmline's own keys said). Only the package's `mods/` folder is written; nothing while the game runs. An update or a new ready-made version of a package keeps your mods, `hotkeys.toml`, `order.toml`, `quarantine.toml`, `legacy-confirmed.toml` and each mod's settings, and does not bring back a bundled mod you removed (`mods/.bundled.txt`) |
| **PC check** | system, kernel, processor, memory, graphics cards with their driver (and memory, where the kernel or `nvidia-smi` says it), Resizable BAR where Linux can tell, Vulkan devices (with `vulkaninfo`), `vm.max_map_count`, the open-file limit, the Protons found, and what the start needs |
| **History** | sessions with their time and figures (mean, median, 5 % low, worst), and a likely cause in plain words after a session that failed; forks added and installed; changes to saves |
| **First steps** | the five steps from an empty launcher to the running game, each with whether it is done |
| **Update check** | asks github.com for the launcher's latest release (the address `releases/latest` answers with, not the API) when you press **Check for updates**, or at each start if you turn that on (off as it comes); nothing is fetched |

### What follows

Building a fork from source (and its tools); verifying the game's files against the checksum lists; Palmline's own check of the bindings' file (`palmline controls`) shown in the window; pinning a version and going back to the one before; the memory guard and the freeze watch; the memory peaks; packing the logs; the launcher's own list (`launcher-forks.json`) and its recommendation; a background picture of your own. [HANDOVER.md](HANDOVER.md) says where each would go.

### Left out on purpose

What exists only on Windows: the firewall block, the PlayStation pad add-on (an `xinput1_4.dll`; under Proton, Steam Input or the kernel already does this), Lossless Scaling, and the look for `D3D12Core.dll` under Windows 10.

## Requirements

- A 64-bit (x86-64) Linux with glibc 2.28 or newer (Debian 10, Ubuntu 20.04, Fedora, Arch, SteamOS and newer) and a desktop with OpenGL (X11 or Wayland; libEGL or libGL, which every desktop installation has: Mesa's or the graphics driver's). Nothing else for the window. Without them it says so and names the packages; `victory-proton` needs none of them.
- To play: the graphics card's Vulkan driver (NVIDIA's driver; Mesa's RADV or ANV for AMD and Intel), umu-launcher (from your distribution's packages, or through **Set up the environment**) and Proton Experimental (Steam › Library › Tools) or GE-Proton (the setup can fetch GE-Proton11-16); a fork's Windows program (`victory.exe`); your own copy of the game; and for most forks Microsoft's 64-bit `d3dcompiler_47.dll` 10.0.x beside `victory.exe` (from a Windows SDK's `Redist\D3D\x64`, or the NuGet package Microsoft.Windows.SDK.CPP).

## Get it and start it

```sh
chmod +x VIctory-Launcher-0.2.0-x86_64.AppImage
./VIctory-Launcher-0.2.0-x86_64.AppImage
```

Compare its SHA-256 with the `.sha256` file beside it first (`sha256sum -c VIctory-Launcher-0.2.0-x86_64.AppImage.sha256`). The AppImage's runtime needs no libfuse2. Where FUSE cannot be used at all, start it with `--appimage-extract-and-run`.

The launch layer from the same file, without the window:

```sh
./VIctory-Launcher-0.2.0-x86_64.AppImage proton --program ~/forks/some-fork/victory.exe --game ~/Games/the-game --print
./VIctory-Launcher-0.2.0-x86_64.AppImage proton --program ~/forks/some-fork --game ~/Games/the-game --set VICTORY_OUTPUT=2560x1440
./VIctory-Launcher-0.2.0-x86_64.AppImage proton --program ~/forks/some-fork --game ~/Games/the-game --setup --dry-run
```

`victory-proton --help` lists every option: `--profile s` (Series S), `--set NAME=VALUE`, `--data` (the saves' folder), `--cache`, `--runner auto|umu|proton|wine`, `--proton <folder>`, `--verb auto|play|run`, `--check`, `--print`, `--list-protons`, `--prepare <verb>`, `--setup [--dry-run] [--only ids] [--yes-all]`, `--setup-undo`, `--default ID=on|off`, `--card-kind nvidia|amd|arc`, `--no-keep-awake`, `--lang de|en`, and after `--` more arguments for the program. Its exit code is the program's own; 64 for a wrong call, 65 when something the start needs is missing, 66 when the prefix could not be made.

## Where it keeps things

Everything is under `$XDG_DATA_HOME/victory-launcher` (`~/.local/share/victory-launcher`):

| | |
| --- | --- |
| `launcher.json`, `history.json` | your choices and the forks you know; what was done (the last 400 entries). Written beside their place first, then put there in one step; one that cannot be read is moved aside (`.broken-<time>`) and that is said |
| `prefixes/<fork>/<runner>/` | the Wine prefix of each fork and runner |
| `cache/<fork>/` | each fork's cache (`VICTORY_CACHE_DIR`) |
| `logs/` | `session-<date>-<time>.log` and `last.log`: what `victory-proton` said and what the program printed |
| `forks/` | ready-made versions fetched here (unless you chose another install folder); the one before in `<fork>-release.old` |
| `saves/`, `saves-deleted/` | the saves the launcher keeps, and those you deleted |
| `save-backups/<fork>/<date>-<time>/` | backups of a fork's save files before each start, each with its `manifest.json`; copies of a whole save's folder before it is put right in `save-backups/save-<name>-<mark>/` |
| `controls/bindings.json`, `controls/palmline-controls.ini` | the bindings of **Controls** that differ from the defaults, and the file Palmline is given (`PALMLINE_CONTROLS_INI`); Palmline's F1 menu saves into that file, and the launcher reads it back after the game and when its window opens |
| `palmline-start.ini` | the start settings shared with Palmline's in-game menu (F1): written whole before every start with the values the start passes (`[switches]`), its path given as `PALMLINE_START_SETTINGS` (`Z:\…`); what the F1 menu changed (`written_by = palmline`, `[changed]`) is taken into `launcher.json` after the game and when the window opens, with one line saying what. Keys and sections the launcher does not know stay as they are |
| `dlss-links/` | only where NVIDIA's DLLs lie in different folders (your own `nvngx_dlss.dll`, the driver's `nvngx_dlssg.dll`): links to them, passed as `PALMLINE_DLSS_PATH`. Nothing is copied; `dlss/` there is where you may put your own `nvngx_dlss.dll`, `xess/` your own `libxess.dll` (Intel's XeSS, passed as `PALMLINE_XESS_PATH`; the same read-only search finds it in the Steam libraries) |
| `<package>/mods/` | **not** in this folder: the Palmline package's own `mods/` folder, the one place the Mods tab writes (mods, `.disabled/`, `hotkeys.toml`, `legacy-confirmed.toml`, `quarantine.toml`, `.install/` while an install is looked at) |
| `controls/<fork>.txt` | a fork's key bindings in its own format, if there are any (handed over as `VICTORY_CONTROLS_FILE`) |
| `shadercache/<fork>/` | vkd3d-proton's and NVIDIA's compiled pipelines between runs |
| `tools/`, `setup/setup.log` | what **Set up the environment** fetched (`tools/umu/`, `tools/protons/`, the downloads in `tools/downloads/`), and what it ran |
| `bin/` | copies of `victory-proton` and the reader the AppImage starts from a terminal (so a run goes on when the AppImage is replaced) |

The program's own logs are in its prefix, under `drive_c/users/steamuser/AppData/Local/victory/logs`. Nothing is ever written under the game's folder. To remove the launcher, delete that folder and the AppImage.

## What it does on the network

Only when a button asks for it: **Look for a ready-made version** asks GitHub's API for that project's latest release; **Get the ready-made version** fetches its file; **Check for updates** asks github.com where the launcher's latest release is; **PortWatch lists › Load** fetches the two lists named above; getting a ready-made version also fetches the release's list of checksums where it has one. With **Look for updates at start** turned on (it comes off), that last question is asked once when the window opens. **Set up the environment** fetches the files of the steps you tick, from the addresses it lists. Nothing else is sent or fetched, and nothing about you or your PC. `victory-proton` goes to the network only for those steps.

**Starting a fork runs that fork's code on your PC**, with your rights. Only start forks you trust.

## Build it

```sh
./build.sh
```

On any x86-64 Linux (or in WSL) with rustup, curl, tar, xz, sha256sum and objdump. It runs the tests (the launch layer's with stand-in programs, the window's own), builds the program against glibc 2.28 with zig and cargo-zigbuild, and packs it with appimagetool; every tool it fetches is pinned by version and SHA-256. The result is `dist/VIctory-Launcher-<version>-x86_64.AppImage`, its `.sha256` and `BUILD-INFO.txt`.

## Known points from the forks' notes (things to try, not defaults)

From `docs/linux-proton.md` of the fork VIctory-NVIDIA (GPL-3.0-or-later), measured there on NVIDIA cards; give them as a fork's own switches (FORKS › Switches of its own), or before `victory-proton` in a terminal:

- **Seven compute shaders never became pipelines** with the vkd3d-proton of Proton Experimental (3.2.0): `thread 'victory-pipelines-N' has overflowed its stack`, and people had no heads, many surfaces no texture. vkd3d-proton master (its `d3d12.dll` and `d3d12core.dll`, beside `victory.exe`) made all of them.
- **A GPU fault in one cut scene** (`Xid 31`, RTX 4090) stopped with `VKD3D_CONFIG=no_descriptor_heap`.
- **GPU hangs** (`Xid 13`, `Xid 109`) stopped with `VKD3D_DISABLE_EXTENSIONS=VK_NV_raw_access_chains`.
- **The shader compiler of NVIDIA's driver crashed** (`0xc000001d`) with proton-cachyos 11.0-20261015; Proton Experimental 11.0-20261123b went on.
- **Pipelines are compiled again at every start** unless vkd3d-proton's and the driver's caches have a writable folder: `victory-proton` gives both one per fork (`shadercache/<fork>/` in the data folder: `VKD3D_SHADER_CACHE_PATH`, and `__GL_SHADER_DISK_CACHE*` with a size under 4 GiB), unless you set them yourself.
- **The picture is soft** unless the window is borderless: `VICTORY_FULLSCREEN=1`.

From LINUX-NVIDIA-VI (kc01-8, GPL-3.0-or-later; its README, 185 recorded runs on an RTX 3080 Ti):

- **Defaults for the card's maker.** On NVIDIA `victory-proton` sets, unless you turn them off (PLAY › Defaults, or `--default ID=off`): `VKD3D_CONFIG=no_descriptor_heap` (without it some 2,500 pipelines were built again at every start; one Xid 109 was seen with it), `VKD3D_DISABLE_EXTENSIONS=VK_NV_raw_access_chains` (card hangs, Xid 13 and 109, stopped without it in VIctory-NVIDIA's runs) and `nvngx_update.exe=d` in `WINEDLLOVERRIDES` (Streamline starts NVIDIA's updater whatever it is told). On Mesa (AMD, Intel) `no_descriptor_heap` is offered, off: worth trying if surfaces look wrong. Each is said with its reason in the check, in `--print` and in the window; a variable you set yourself is left as it is.
- **DXC.** The forks compile helper shaders at run time; Wine's compiler refuses many, and then indirect draws are dropped and the depth planes, the upload check and the tiles' look stay off. The forks take Microsoft's DXC for them (`dxcompiler.dll` and `dxil.dll`, named by `VICTORY_DXC` or beside the program), else Microsoft's `d3dcompiler_47.dll`. The check looks for DXC with every fork; the setup can put `dxcompiler.dll` (LLVM/NCSA licence) into the data folder and the start then names it with `VICTORY_DXC`. `dxil.dll` is left to you: Microsoft's licence terms for it limit its use to Windows.
- **Wine's server and the title's memory views.** Proton builds whose wineserver has upstream Wine's commit 3217449b (the views kept in a tree, Wine bug 60868) ran this title's memory much faster in one fork's measurement (19 against 14 fps); GE-Proton carries it from 11-15 on, Valve's Proton not yet. Another fork used Proton-CachyOS with ntsync. Which wineserver a Proton has cannot be seen from outside, so the check does not say it.
- **Memory.** One fork measured a run committing about 30 GB. On a PC with 32 GB or less the check says so before the start, with the swap (and zram) there is. `--memory-cap <GB>` runs the game in a scope of your systemd with `MemoryMax`, so that the game is stopped rather than the desktop (off by default; only where `systemd-run` is there).
- **The game's folder.** A `winmm.dll`, `dxgi.dll`, `version.dll`, `dinput8.dll`, `d3d12.dll` or `d3d11.dll` in it is not one of the title's files but hooks between game and system (one fork's tester lost a third of the frame rate to a `winmm.dll` another mod left there), and an old runtime program there is not what is started: both are said, nothing is removed.
- **Comparing two builds:** fair only on the second of two runs in a row. After a run of another program, or another vkd3d-proton setup, the driver rejects its pipeline library and that run saves a nearly empty one.

From larp's Linux release (1.2.6-rc.2, GPL-3.0; its `linux/common.sh`, `linux/run.sh` and `linux/setup.sh`), so that a start through this launcher gets the Proton and the environment larp's own scripts would give:

- **Which Proton.** On AMD a Proton whose `proton` script reads `PROTON_FSR4_UPGRADE` and whose `amdxc64.dll` has FSR's frame generation (GE-Proton 11 from 11-16 on, recent proton-cachyos) comes first: it turns the title's FSR 3.1 into FSR 4; Proton Experimental runs FSR 3.1 only. Then Proton Experimental, then GE-Proton from 11-16 on (older GE-Protons and Steam's stable Proton 11.0 have a vkd3d-proton that makes SPIR-V a driver can crash on for some of the title's shaders), then stable Proton, then the rest. `--list-protons` (and PLAY › Proton) shows that order, with a note on the FSR 4 ones.
- **Protons that crash RADV.** On AMD with Mesa's RADV, GE-Proton 11 before 11-16 crashed in the driver once ray tracing started, and proton-cachyos 11.0 builds before 20261120 at the first frame. They are passed over and named; one you choose yourself is still taken, with a warning. With AMDVLK or AMDGPU-PRO (`AMD_VULKAN_ICD`, `VK_DRIVER_FILES`, or only their driver files installed) nothing is passed over.
- **Defaults.** On NVIDIA also `PROTON_FORCE_NVAPI=1` (DLSS and Reflex need NVAPI, which Proton hides otherwise) and `VKD3D_FILTER_DEVICE_NAME` / `DXVK_FILTER_DEVICE_NAME=NVIDIA` (a processor's graphics beside the card is not taken by mistake). On AMD `AMD_VULKAN_ICD=RADV`, `PROTON_FSR4_UPGRADE=1` with a Proton that has it, and `RADV_EXPERIMENTAL=transfer_queue` offered, off. For a runtime of larp's line (Palmline, larp), by its own names and only where its program names them: `<NAME>_AMD_GLASS_PREPASS=1` on RADV (its Windows path leaves the breakable-glass shader out for AMD's own compiler), `VKD3D_CONFIG=pipeline_library_app_cache` unless `<NAME>_PIPELINE_BLOBS=0`, `<NAME>_DSTORAGE_WORKERS` (two thirds of the processors, 4 to 16, here also no more than the runtime's own default for the memory installed) and `<NAME>_DSTORAGE_STAGING_MB=128`. Each can be turned off; a value you give is kept.
- **Folders outside home.** umu-run's container shows the game the home folder and a few of the system's only. The folders of the fork, the game, the saves, the caches and the prefix that lie elsewhere (`/mnt`, `/media`, `/srv`, …), and where links among them point, are named in `PRESSURE_VESSEL_FILESYSTEMS_RW`; one you named there stays.
- **The screen stays on while the game runs.** Pad input does not count as activity for the desktop, and Wine's power requests do nothing. On GNOME and KDE the session's own inhibitor is held (`gnome-session-inhibit`, `kde-inhibit`), which changes no setting. On X11 without one, the X server's screensaver and DPMS are switched off with `xset` and put back to what they were when the game ends (and at the next start, should a start be killed), but only where you ask for it, since that changes the system's settings: **PLAY › Preparation › Screen › Keep the screen on under X11** (off by default; `--keep-awake-xset` in a terminal). Without it the start says in one line that the screen may go dark during cutscenes, and where to tick it. `--no-keep-awake`, `VICTORY_PROTON_KEEP_AWAKE=0` or larp's own `LARP_LINUX_INHIBIT_IDLE=0` (also as `PALMLINE_…`) leaves it alone.
- **The `d3dcompiler_47.dll` of 2013** that winetricks puts into a prefix does not know shader model 5.1. Where it lies in the fork's prefix the check says so (known by its checksum); larp's setup replaces it, this launcher fetches nothing.

Left out of larp's: the frame rate of 60 its script asks for (the window's choice decides), its upscaler and DLSS/FSR file choices (later, with upscalers and frame generation), the fetch of `d3dcompiler_47.dll` and of FSR files, its disk-cache size switch (Palmline has none); the view-heap and `amdxc64` rules of 1.2.6 are inside its program and need nothing from the launcher.

## What is not tested yet

- **The game itself under Proton through this launcher**: built and tested on a PC where Linux runs in WSL2 without a graphics card's Vulkan (stand-in programs, and Wine 10 starting a small Windows test program). The first tester's runs with 0.1.0 (Intel Arc, Proton Experimental, umu-launcher) started the game with sound but a white or black picture at 0 to 2 frames a second; 0.2.0 adds what was missing then (the scripts' settings, the program's lines, the question about `d3dcompiler_47.dll`, the preparation, the shader caches) and the setup. Whether that is enough is for the next runs to show.
- **Set up the environment** on real distributions: its plan is tested with stand-in `os-release` files for Arch, Debian 13, Ubuntu 24.04, Linux Mint, Fedora 44 and openSUSE, with stand-ins for `curl` and `pkexec`; the root steps have not run on a real system, and the downloads only as far as their checksums were read from the release pages.
- umu-launcher and Steam's Proton for real: whether the prefix is made as expected, whether **end it** ends everything under umu-run's container, whether the runtime's lines (and so its frame rates) reach the window under umu-run (one fork notes that they did not reach the terminal for one command).
- The AppImage on distributions other than Debian 13 in WSL, on Wayland desktops, on the Steam Deck.
- Fetching a ready-made version from GitHub (the code is there; it has not been run against a real release).

## For whoever changes it

```sh
victory-launcher --shot play.png --poke tab=play,language=en   # the window drawn to a picture, then closed
victory-launcher --print-start                                 # the start line from launcher.json
victory-launcher --save-shape <folder>                         # how a saves' folder is laid out
victory-proton --save-shape <folder>                           # the same, from the launch layer (they must agree)
```

`tools/render-art.ps1` (on Windows) draws the backdrop and the symbol into `assets/` with the Windows launcher's own drawing code. Texts are in `app/src/texts.rs` by key, both languages; a test fails where a key has no text.

## Credits

See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md): what the launch layer says about Proton comes from the forks' own Linux notes (VIctory-NVIDIA, VIctory-xmem, vicetay's fork, KLBF Lab) and larp's Linux release, and building against an old glibc from VILauncher's experience.

## License

GPL-3.0-or-later, see [LICENSE](LICENSE).
