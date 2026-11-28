# VIctory Launcher

A window to download, build, prepare and start [VIctory](https://github.com/Marvisak/VIctory) and its forks on Windows, and to see what each of them really runs at on your PC.

*Deutsch: [README.de.md](README.de.md)*

![The Play tab](docs/screenshots/play.png)

It needs nothing installed to run: it is a script for the Windows PowerShell that every Windows has, with a small program around it. No game files are included or downloaded. You need your own copy of the game.

## What it does

**First steps**: a page that leads you from an empty launcher to the running game: choose the game, install the tools to build with, choose a fork, check the PC, prepare, start. Each step shows whether it is done and has a button to where it is done. The launcher opens on it as long as the game or a fork is missing.

![The first start](docs/screenshots/first-steps.png)

**Play**: pick your copy's executable and a fork, choose profile, picture, light and save, and start. The line that will be run is shown at the bottom, so nothing happens behind your back.

- Only switches the chosen fork really has are offered. The launcher looks them up in the fork's program and start script: DLSS and frame generation appear with a fork that has them, the picture sizes only with one that takes them.
- **Prepare everything** translates the shaders and warms up the pipelines with the fork's own commands, with a progress bar.
- Under **Preparation** only what still has to be done or looked at is shown, or one line that everything is ready; **Details** shows every line (what is translated and warmed up, the driver cache's size, how the fork is started, the last check of the game's files).
- **Load**: how much of the computer preparing and building may take. *Full* uses every processor core; *Gentle* half of them at a lower priority; *In the background* a quarter at the lowest. It takes longer accordingly, and the computer stays usable meanwhile. The graphics card cannot be throttled from outside, but the warm-up is mostly its driver working on the processor.
- **Verify game files** reads every file of your copy and compares its SHA-256 checksum with a list that comes with the launcher. It never writes into the game's folder and repairs nothing.
- A runtime that is still running keeps the start button locked (closing the game's window does not always end its program). The launcher says so under the button, and **end it** there ends the program after a question.
- **Save**: use the fork's own save, or one the launcher keeps, which every fork you start can then share (chosen here, managed on the Saves tab).
- German and English, switchable at the top right.

**Forks**: several forks side by side.

![The Forks tab](docs/screenshots/forks.png)

- The public list of projects from [PortWatch](https://portwatch-vi.xyz), with what is said of each (frame rate, graphics cards it was made for, how far it gets). Projects without a public repository are left out.
- Projects that have DLSS or frame generation are marked, separately for NVIDIA (DLSS, DLSS frame generation) and for AMD's FSR 3 frame generation, which runs on any card. Before a project is built the marks come from what PortWatch says of it; once it is built, from its program.
- A project chosen is shown in three parts: **Overview** (how far PortWatch says it is: the steps it has reached, its marks for story, picture, stability and frame rate as bars, what works and what does not yet), **General** (what can be done with it here, its state, the room it takes, what it ran at on your PC) and **Settings** (its own).
- Add any fork by its Git link (`https://…` or `owner/name`), or a folder of your own.
- **Download and build** clones a project into the install folder you choose and builds it. Git, Rust and the C++ build tools are looked for; what is missing is installed with winget when you ask.
- **Get the ready-made version**: where a project publishes its program ready-built (a release on GitHub with an `.exe` or a `.zip`), the launcher offers to fetch that instead. No tools to build with are needed then. The file is checked against the checksum GitHub names for it, and the launcher asks first: such a program is the project's own build, not one made on your PC from the source you can read.
- **Download only** fetches a project's source without building it, to look at it before any of its code runs.
- Scripts a fork brings to make ready what is not in its source (a file it supplies apart, a card maker's DLSS files) are offered with it and run in a window of their own.
- A project whose source takes in a file that is not in its repository is recognised after the download: it is not built (the build could only fail), the launcher says which file is missing and which of the fork's scripts provides it, and offers the build once the file is there.
- **Use** makes a fork the one the Play tab prepares and starts. **Check for updates** asks the repositories for newer versions.
- **Measured on your PC**: while the game runs, the launcher reads the frame rates the runtime reports. For every fork it keeps the average, the time played, and the same again for each set of settings you played with. So you can tell which fork with which settings is fastest for you.

**Saves**: the fork's own save and those the launcher keeps, side by side.

![The Saves tab](docs/screenshots/saves.png)

- Make a new one (the game begins anew), copy, rename or delete one, and choose which the next start uses.
- Take over a save a runtime on your PC already has, as a copy; the original stays as it is.
- A deleted save is moved to a folder beside the others, not destroyed.

**PC check**: what your computer has and what it is likely to manage.

![The PC check tab](docs/screenshots/pc-check.png)

- Reads Windows, processor, memory, graphics card and its memory, and free disk space, and measures one processor core for about a second. It runs when you press **Check the PC**, in the background with a bar that says how far it is; what it found is kept and shown again next time.
- **Card for the runtime**: on a computer with more than one graphics card, which of them the runtime uses, for a fork whose program has a switch for it. For one that has none, a button opens Windows' own setting for it.
- Says what can add frames in between from outside the runtime, with any fork: the driver's own for your card (NVIDIA Smooth Motion, AMD Fluid Motion Frames) and where to turn it on, and Lossless Scaling, which the launcher can open together with the game if it is installed.
- Recommends a profile, says roughly what frame rates to expect, and sets it with one click. The estimate is derived from one set of measurements (named in the window) and says so. Once you have played, your own readings are shown in its place.

**History**: what you did with the launcher, newest first: every session with its fork, time, average frame rate and settings, downloads and builds, checks of the game's files, changes of fork and save.

![The History tab](docs/screenshots/history.png)

Questions the launcher asks (before a download, before deleting) come in its own look, not in a box of Windows'.

![A question before a download](docs/screenshots/ask.png)

## Requirements

- Windows 10 or 11, 64-bit. (Windows PowerShell 5.1 and the .NET Framework 4.x come with it.)
- Your own copy of the game.
- To build a fork from source: Git, Rust and the Visual Studio C++ build tools. The Forks tab installs what is missing on request. A build takes a few minutes and several GB of disk space.

## Get it and start it

1. Download this repository (green **Code** button, **Download ZIP**) and unpack it anywhere, or `git clone` it.
2. Double-click **`launcher.cmd`**. That is all that is needed.

To have it as a program of its own (one process, its own symbol in the taskbar, no console window), build `VIctory-Launcher.exe` once, see below. `launcher.cmd` starts the program if it is there.

### Build the program

```powershell
powershell -ExecutionPolicy Bypass -File build.ps1
```

This needs nothing but Windows: it uses the C# compiler of the .NET Framework that is already there. It writes `VIctory-Launcher.exe` (about 20 KB) and `launcher.ico` beside the scripts. The program only runs `launcher.ps1`; keep the other files beside it (the other `launcher-*.ps1` and `checksums`).

The program is not signed, so Windows SmartScreen may ask the first time ("More info", "Run anyway"). If you would rather not, use `launcher.cmd` without building.

### Virus scanners and the program

Some scanners that judge a file by its shape flag `VIctory-Launcher.exe` (a handful of the engines on VirusTotal, none naming a known threat). The reason is what it is: a very small, unsigned program whose only job is to load Windows PowerShell's engine and run the script beside it, which is also the shape of a kind of malware. Its whole source is [`launcher-host.cs`](launcher-host.cs), about eighty lines, and [`build.ps1`](build.ps1) builds it on your own PC in two seconds with the compiler Windows brings.

You do not need it. `launcher.cmd` starts the same launcher without it, and every release has a second package without the program (`…-scripts.zip`). If your scanner objects, take that one, or delete the `.exe`.

## First start, step by step

The launcher opens on the **First steps** page, which shows these steps with a button for each:

1. **Game**: on the Play tab, press **…** beside GAME and pick the executable of your own copy.
2. **Tools**: only if you want to build a fork from its source and something is missing: **Install what is missing** (Git, Rust, the C++ build tools; Windows asks for permission for each).
3. **Fork**: open the **Forks** tab.
   - No fork yet? Pick a project, press **Download and build**, confirm, and wait for the build. Choose the install folder at the bottom first if you want it on another drive.
   - Already have one? Press **+ Folder of my own…** and pick its folder (the one with `target\…\victory.exe`).
   - Then press **Use**.
4. **PC check**: open the tab, press **Check the PC**, read what it says, press **Apply the recommendation** if you agree.
5. **Prepare**: back on the Play tab, press **Prepare everything** (once per fork; the bar shows how far it is).
6. Optional: **Verify game files**.
7. **Start game**. The first other lines the runtime prints appear in the box; the frame rate and the average are shown under the start button while it runs.

## Updates

When the launcher's files differ from what this project has on GitHub, a button **Launcher update** appears at the top right. Nothing is changed until you press it and answer the question with yes. What it follows depends on what you downloaded:

- **The finished package of a release** (the ZIP with `VIctory-Launcher.exe`): follows the **latest release**.
- **The code as a ZIP** (the repository, with `build.ps1` and `launcher-host.cs`): follows the **newest state** of the repository.

In both cases the launcher compares each of its files with the checksum GitHub has of it in that state, fetches those that differ and scripts that are new, checks every one against that checksum, and only then replaces them. Changes of your own to these files are lost; settings, saves, history and forks are not touched. Files you do not have and the launcher does not run (the pictures of this page, the program's source) are not fetched, and a file the project no longer has is left where it is.

- **Cloned with Git:** the update is `git pull --ff-only`. A clone that is ahead of GitHub is left alone, and one with changes of its own is yours to update.
- **Inside a fork** (`scripts\`): the launcher comes with that fork and does not update itself.

What the release says of itself (its text on GitHub, the part in the language the window is in) is shown with the question, so you know what the update brings before you take it.

Afterwards it offers to restart. `VIctory-Launcher.exe` only runs the scripts, so it need not change; it is rebuilt on that restart where `build.ps1` and `launcher-host.cs` lie beside it.

## Use it inside a fork

The launcher can also live in a fork's repository. Copy `launcher.ps1`, the five other `launcher-*.ps1`, `launcher-host.cs`, `launcher.cmd` and the folder `checksums` into the fork's `scripts\` folder, and `build.ps1` as `scripts\build-launcher.ps1`. Started from there it takes that fork by itself, and the build writes `VIctory-Launcher.exe` into the fork's folder.

## How it works with any fork

Nothing about a fork is assumed. When you choose one, the launcher looks up:

| What | How |
| --- | --- |
| The program | `target\diag`, `target\release` or `target\debug\victory.exe` in the folder (or one folder down), or `victory.exe` itself; for a project with a program of another name, the one its `Cargo.toml` runs |
| Preparation steps | the commands `shaders` and `warm`, if `victory --help` lists them; run with the fixed switches the fork's start script sets, because a fork's shader cache can depend on them (prepared without, the game would not use what was prepared) |
| How to start | the fork's `scripts\play-nvidia.ps1` or `scripts\play.ps1` with the parameters that script has; without a script, the program's own command that runs a title (`run`, `play`, …) with what its `--help` says it takes, and the settings as environment variables |
| Which switches exist | the names (`VICTORY_OUTPUT`, `VICTORY_DLSS`, …) are searched for in the fork's program |
| DLSS and frame generation | the fork's own switches and start-script parameters (`-Dlss`, `-FrameGen`), if it has them |
| How to build | what the project's README says: the `cargo build …` it names and build scripts of its own beside it (a runtime that fetches and patches its engine with a Python script, for instance); else the build its start script takes, else `cargo build --profile diag` where the project has that profile, else `cargo build --release` |
| Its options | switches of its start script, or of its program's own command, as one-click switches with the project; a parameter that takes one of several values (a start script's `-Res` with `1440` or `4k`, say) as a row of choices |

So a project need not be a VIctory fork with a `victory.exe`: a runtime with a program and a command of its own is built, used and started as it wants to be. What a project's start offers beyond the window's switches is shown with it on the Forks tab, together with fields for more arguments, more `VICTORY_…` switches and build commands of your own.

A fork you download gets a shader cache folder of its own, so forks cannot overwrite each other's caches. A folder of your own keeps what it does by itself.

A fork may keep settings of its own and put them before what it is started with (a fork with an in-game menu that saves its choices to a file in its folder, for instance). The launcher cannot overrule that. It says so on the Play tab when it finds such a file, and it shows what a fork's start script says before the game runs (files it lacks, what it runs without) marked with `»` in the box of lines. If frame generation or DLSS do not come on although chosen, look there first.

## Checksum lists

`checksums\*.txt` holds one list per known copy of the game: a line `<sha256> <bytes> <path>` per file, and a title line. The check picks the list that fits your copy (most files with the same names and sizes). If none fits, the first check writes down the state of your copy in the launcher's own folder and later checks compare with that.

To make a list from a copy you trust:

```powershell
powershell -ExecutionPolicy Bypass -File launcher.ps1 -MakeList checksums\my-copy.txt -ListTitle "My copy 1.0"
```

## Where it keeps things

Everything is under `%LOCALAPPDATA%\VIctory-Launcher`:

| | |
| --- | --- |
| `launcher.json` | your choices, the forks you know, and what was measured |
| `forks\` | downloaded projects (unless you chose another install folder) |
| `cache\` | shader caches of downloaded forks |
| `saves\`, `saves-deleted\` | the saves the launcher keeps, and those you deleted |
| `history.json` | what was done (the last 400 entries) |
| `logs\` | session logs, if "Log the session" is on |
| `portwatch.json` | the last list of projects |

To remove the launcher completely, delete that folder and the launcher's own.

## What it does on the network

- Opening the Forks tab fetches the project list from portwatch-vi.xyz (at most every 15 minutes).
- Git and winget run when you press the buttons that need them.
- When you look at a project on the Forks tab, the launcher asks GitHub whether that project has a release with a ready-made program (one request a project, at most every six hours).
- When the window opens, the launcher asks GitHub whether this project has another state than the files on your PC (one or two requests, naming the project and nothing else). See [Updates](#updates).

Nothing else is sent or fetched. Nothing about you or your PC leaves the computer.

**Building a project runs that project's code on your PC**, with your rights, and so does starting it. The launcher asks before the first download of each project. Only build projects you trust.

## Command line

| | |
| --- | --- |
| `-Prepare` | does "Prepare everything" and closes |
| `-Verify` | does "Verify game files" and closes |
| `-Start` | starts the game with the last choices and closes when the session ends |
| `-Install <owner/name or https link>` | puts a project on the list and does "Download and build" (it asks first) |
| `-MakeList <file> [-ListTitle <text>]` | writes the checksum list of the chosen game |
| `-SelfUpdate check` | says whether the launcher's files differ from what this project has on GitHub (no window) |
| `-SelfUpdate apply` | fetches the differing files without asking (no window) |

They work with `VIctory-Launcher.exe`, `launcher.cmd` and `launcher.ps1` alike.

## For whoever changes it

The window is WPF, built from the XAML in `launcher.ps1`; `launcher-guide.ps1`, `launcher-forks.ps1`, `launcher-saves.ps1`, `launcher-pc.ps1` and `launcher-history.ps1` (one tab each) and `launcher-update.ps1` (the web and the update) are read into it. Every text is in a table by key, in both languages. These switches show nothing and start nothing, so a change can be checked from a command line:

```powershell
# the window rendered to a picture (as on a desktop of that size), after "clicking" by name
powershell -ExecutionPolicy Bypass -File launcher.ps1 -Shot -ShotOut play.png -ShotSize 1280x700 -Poke "language=en,tab=forks"
# the line "Start game" would run, and the summary
powershell -ExecutionPolicy Bypass -File launcher.ps1 -PrintStart -ConfigFile test.json -Poke "runtime=D:\forks\some-fork,dlss=quality"
```

If you publish a fork of this launcher, set `$selfRepo` at the top of `launcher-update.ps1` to your own repository: the update asks the project named there, and would otherwise offer your users this one's files.

The backdrop and the symbol are drawn from shapes and gradients in the scripts. There is no artwork, logo or picture of anyone's in this repository. You can put a picture of your own behind the window ("Own background picture…"); it stays on your PC.

## Credits

- [VIctory](https://github.com/Marvisak/VIctory) by Marvisak and its contributors, and the authors of its forks. The launcher contains none of their code; it starts their programs.
- The project list is [PortWatch](https://portwatch-vi.xyz)'s.
- Keeping several builds side by side, with average frame rate, playtime and a choice of save, is an idea taken from the [PalmVI Launcher](https://github.com/TheGameOnAddict/PalmVI_Launcher). No code of it is used here.

## License

GPL-3.0-or-later, see [LICENSE](LICENSE).
