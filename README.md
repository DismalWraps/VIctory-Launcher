# VIctory Launcher

A window to download, build, prepare and start [VIctory](https://github.com/Marvisak/VIctory) and its forks on Windows, and to see what each of them really runs at on your PC.

*Deutsch: [README.de.md](README.de.md)*

![The Play tab](docs/screenshots/play.png)

It needs nothing installed to run: it is a script for the Windows PowerShell that every Windows has, with a small program around it. No game files are included or downloaded. You need your own copy of the game.

## What it does

**First steps**: a page that leads you from an empty launcher to the running game: choose the game, install the tools to build with, choose a fork, check the PC, prepare, start. Each step shows whether it is done and has a button to where it is done. The launcher opens on it as long as the game or a fork is missing.

![The first start](docs/screenshots/first-steps.png)

**Play**: pick your copy's executable and a fork, choose profile, picture, light and save, and start. The line that will be run is shown at the bottom, so nothing happens behind your back. (Around it the launcher only goes to the fork's folder first and passes the runtime's exit code on afterwards.)

- Under the game's path the launcher says what the title's own `MicrosoftGame.config` beside the executable names: the title and its version, and with them how long you have played that title and when last (added up from the sessions on the History tab, so clearing the history clears it too; how a session's time is taken is said under **Time played** below). If the file you chose is not the executable that config names, it says so in its place: picking the wrong `.exe` of a game's folder is a common mistake. The config is only read.
- Only switches the chosen fork really has are offered. The launcher looks them up in the fork's program and start script: DLSS and frame generation appear with a fork that has them, the picture sizes only with one that takes them.
- **Prepare everything** translates the shaders and warms up the pipelines with the fork's own commands, with a progress bar. A warm-up builds the pipelines that earlier sessions wrote down, and the launcher has every session write them down (`VICTORY_PIPELINE_BOOK=1`, unless you set that switch yourself with the fork). Where it can see that nothing is written down yet, it says so in place of running a warm-up that would have nothing to do: play once, then warm up. (It can see this for a fork it downloaded, whose cache folder it names, and for a folder of your own if `VICTORY_CACHE_DIR` is set.)
- Under **Preparation** only what still has to be done or looked at is shown, or one line that everything is ready; **Details** shows every line (what is translated and warmed up, the driver cache's size, how the fork is started, the last check of the game's files).
- **Load**: how much of the computer preparing and building may take. *Full* uses every processor core; *Gentle* half of them at a lower priority; *In the background* a quarter at the lowest. It takes longer accordingly, and the computer stays usable meanwhile. The graphics card cannot be throttled from outside, but the warm-up is mostly its driver working on the processor.
- **Verify game files** reads every file of your copy and compares its SHA-256 checksum with a list that comes with the launcher. It never writes into the game's folder and repairs nothing.
- A runtime that is still running keeps the start button locked (closing the game's window does not always end its program). The launcher says so under the button, and **end it** there ends it after a question.
- The launcher ends only what it started. The programs of a session it started are kept together by Windows (a job object), whatever their names, and are ended in two steps: their windows are asked to close, as a click on the × asks, so the game can end as it does by itself; what still runs after 5 seconds is ended (`stopGrace` in `launcher.json`, 1 to 30 seconds). A runtime that runs and was *not* started by this window of the launcher (by hand, by another program, or by a launcher window you closed since) is never ended along with it: **end it** then asks a question of its own that says so, and ends that program at once, since the launcher knows it by its name only.
- A session that ends by itself with an error is said so in the box of lines, with what the code means where it is one of Windows' own: `0xC0000135` (a DLL is missing: mostly the runtime's program was started from the wrong place, or the game's executable was chosen as the runtime), `0xC000007B` (a DLL that does not fit, 32-bit in place of 64-bit, or is damaged), `0xC0000142` (a DLL that could not be initialised), `0xC0000005` (an access violation: a crash in the runtime or the game). Any other code is given as it is, in hex and decimal. A preparation step or a build that fails is said the same way. What you ended with **end it** or cancelled with **Cancel** is not counted as a failure.
- **Time played** of a title is read from the sessions the history holds, and from nothing else. A session's time runs from the first frame rate the runtime reports to the end the launcher sees (the line that started it ends, or you close the launcher's window while the game runs), by a clock of the session's own that setting the computer's time does not move. It is written down once, at that end. While a session runs it is said under the start button and is in no total yet. A session whose end the launcher never sees (the launcher is ended, the computer switched off) leaves no entry and no time. More than 24 hours in one session is entered, but counted in no total. Where a fork's program is one Windows does not wait for, the line that started it comes back at once while the program runs on: the launcher then says that it cannot see that session's end, and counts nothing for it. The history keeps its last 400 entries; what falls out of it falls out of the total.
- **Save**: use the fork's own save, or one the launcher keeps, which every fork you start can then share (chosen here, managed on the Saves tab). The launcher's save is passed to the fork as `VICTORY_DATA_DIR`. A project that was renamed reads its folders from names of its own (`<NAME>_DATA_DIR`, `<NAME>_CACHE_DIR`): the launcher finds those names in the project's program and sets them as well, so the save chosen here holds for such a project too.
- **Memory guard**: while a session runs, the launcher reads once a second how much memory is free and how much Windows can still promise (commit: memory and page file together), and shows both at the bottom. Under 2 GB free or 3 GB of commit it says so once in the box of lines, with what to close. Under 0.6 GB free or 1 GB of commit, two seconds in a row, it does what you chose under *Display and session*: **Only warn** (the default: one more line, nothing is ended), **Ask**, or **End the session**. It never ends a game by itself unless you chose that, and then in the same two steps as **end it**. The four limits are in `launcher.json` (`guardWarnRam`, `guardWarnCommit`, `guardActRam`, `guardActCommit`, in GB; 0 turns one off).
- **Freeze watch**: a runtime of this family writes a warning with a time when one submission to the graphics driver takes long (`slow host submission ms=…`); several long ones in a row are what a desktop that stands still looks like in its lines. The launcher reads these lines while a session runs. At three that state a second or more within 30 seconds it says so in the box of lines and does what you chose for the memory guard: **Only warn** (the default), **Ask**, or **End the session**. It speaks once per episode: as long as such lines keep coming, and for a minute after the last, it has said so. A line that states no time is not counted, and a fork that words the warning differently never triggers it.
- **Program check before a start**: when the launcher installs a fork's ready-made version or finishes a build of it, it writes down the fork's program with its size, its time and its SHA-256 (in `launcher.json`, not in the fork's folder). Before each start it looks at the program again, and reads it whole only where its size or time is another. A program that changed, or is gone, is said in the box of lines before anything starts (a virus scanner may have removed or changed it, or a build is unfinished), with one question: **Start anyway**, **Do not start**, or, for a program that changed, **Take as the new state**, which is the answer after a build you made yourself outside the launcher. It repairs nothing and never refuses a start without that question. A folder of your own that the launcher never built has no such record and is not checked. (A change that keeps both the size and the time of the file is not seen.)
- **PlayStation pads as Xbox pads** (on the Forks tab, under the list; off by default): a runtime of this family reads pads through Windows' XInput, which knows Xbox pads only. Turned on, the launcher lays a file `xinput1_4.dll` beside the fork's program before each start; it passes Xbox pads through as they are and shows a DualShock 4, DualSense or DualSense Edge (USB or Bluetooth) as an Xbox pad. That file is not part of the launcher: it is an open-source add-on of another project (pad-bridge of [VILauncher](https://github.com/dazacode/vilauncher), GPL-3.0-or-later, see [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)). The first time you turn the setting on, the launcher asks, then fetches `pad-bridge-1.zip` once from its own releases on GitHub, takes it only if its SHA-256 checksum is the one the launcher has written down, and unpacks it to `pad-bridge\` in its own folder; if the fetch fails you can choose the zip by hand, and it is checked the same. Nothing is fetched before you turn it on. The file is laid only beside a 64-bit program that names `xinput1_4.dll`, never in place of a file of that name that is not this one, and in a folder of your own only after a question asked once for that folder; a line in the box says at each start what was done. A fork that reads PlayStation pads itself does not need it, and the launcher leaves such a program alone where it can tell. Keyboard and mouse are the fork's own matter. Some virus scanners look twice at a DLL of that name beside a program. Turning the setting off removes the file from every folder it was laid in; **Remove add-on** deletes the fetched package too.
- German and English, switchable at the top right.

**Forks**: several forks side by side.

![The Forks tab](docs/screenshots/forks.png)

- The public list of projects from [PortWatch](https://portwatch-vi.xyz), with what is said of each (frame rate, graphics cards it was made for, how far it gets). Projects without a public repository are left out.
- Projects that have DLSS or frame generation are marked, separately for NVIDIA (DLSS, DLSS frame generation) and for AMD's FSR 3 frame generation, which runs on any card. Before a project is built the marks come from what PortWatch says of it; once it is built, from its program.
- A project chosen is shown in three parts: **Overview** (how far PortWatch says it is: the steps it has reached, its marks for story, picture, stability and frame rate as bars, what works and what does not yet), **General** (what can be done with it here, its state, the room it takes, what it ran at on your PC) and **Settings** (its own).
- Add any fork by its Git link (`https://…` or `owner/name`), or a folder of your own.
- **The launcher's own list** (`launcher-forks.json` beside the scripts) names projects itself, with what it knows of each: whose cards it is made for and what it needs, a note, how it is built, and a version it is pinned to. It comes empty: the launcher names no project by itself. What PortWatch says of a project stays what is shown of it, and what you set for a project goes before what the list says. If the file is missing or cannot be read, the line under the list says so and the built-in (empty) list stands in. See [The launcher's own list](#the-launchers-own-list).
- **Recommended for this PC**: of the projects the launcher's own list gives hints for, at most one is marked, the one whose hints (the card's maker, the card's memory, the PC's memory, Windows' build) all fit what the PC check found; its page says which hints, with what your PC has. Nothing is marked before a PC check or where no entry fits, and a project the list gives no such hints for is never marked.
- **Pin this version** keeps a project at the version that is installed: a ready-made version by its release, its file and that file's SHA-256 (taken from its install record), a checkout by its commit. A pinned release's file is compared with the pinned SHA-256 before anything is unpacked, and a file with another checksum is not installed, whatever checksum GitHub names for it. A pinned commit is what **Update** sets the copy to, and a copy that is not at that commit is not built. The project's row and its page say what it is pinned to; **Follow the branch again** (of a release: **Follow the latest version again**) leaves the pin. The launcher's own list can pin a project too: a pin of your own goes before it, and leaving a pin leaves the list's as well.
- **Download and build** clones a project into the install folder you choose and builds it. Git, Rust and the C++ build tools are looked for; what is missing is installed with winget when you ask.
- **Get the ready-made version**: where a project publishes its program ready-built (a release on GitHub with an `.exe` or a `.zip`), the launcher offers to fetch that instead. No tools to build with are needed then. The file is checked against the checksum GitHub names for it, and the launcher asks first: such a program is the project's own build, not one made on your PC from the source you can read. Where GitHub names no checksum for the file, the launcher asks a second time before it installs something it cannot check, and says the file's SHA-256 afterwards. A project that is pinned to a release is offered that release and no other, and the pinned SHA-256 is its check (see **Pin this version**).
- A ready-made version is unpacked beside the one that is there and takes its place in one step; the one before is kept as `<folder>.old`, and **Back to the previous version** swaps the two (and swaps them back). If a step fails, for instance because the program is still running, what was installed is put back and the launcher says why. Each version carries a small record of what it is (`launcher-install.json`: the release, where the file came from, when, its SHA-256, whether it was compared with a published checksum, and the SHA-256 the project was pinned to, if it was).
- **Download only** fetches a project's source without building it, to look at it before any of its code runs.
- Scripts a fork brings to make ready what is not in its source (a file it supplies apart, a card maker's DLSS files) are offered with it and run in a window of their own.
- A project whose source takes in a file that is not in its repository is recognised after the download: it is not built (the build could only fail), the launcher says which file is missing and which of the fork's scripts provides it, and offers the build once the file is there.
- **Use** makes a fork the one the Play tab prepares and starts. **Check for updates** asks the repositories for newer versions (not of a project that is pinned to a commit), and looks for the launcher's own update as well, whether or not it does so at its start (see [Updates](#updates)).
- **Network (optional)**: with a fork's settings, and in the details of Preparation, the launcher says whether Windows Firewall blocks that fork's program (it only reads this, which needs no rights). **Block network access (administrator)** makes two firewall rules, incoming and outgoing, for exactly that one program path; Windows asks for administrator rights for it, once per path. **Remove the block** takes them away again. A start never needs the block, and the launcher never asks for those rights by itself. A fork that fetches files of its own while it runs (a card maker's DLSS files, for instance) is cut off from them, and a build in another folder is not covered. By hand, from an administrator's PowerShell: `launcher-firewall.ps1 -Exe <path> [-Remove]`. What the button runs with those rights is the text of `launcher-firewall.ps1` as the launcher read it, passed in the command line, and only if the file is still the one the launcher found when it started (by its SHA-256): the launcher's folder is one you can write to, so no file in it is named to the program that has the rights. If the file was changed or replaced since (by an update of the launcher, too), the button says so and does nothing until the launcher is opened again.
- **Windows 10**: the runtimes need a newer Direct3D 12 than Windows 10 has, and bring it as `D3D12Core.dll` (Microsoft's Agility SDK) in a folder beside their program. On Windows 10 the launcher looks for that file in the folder of a fork's program and one folder below, and where it is not there, says so: with the fork (under STATE, with the fork's own script for it if it has one), on the PC check's tab and under Preparation. It only says so. It never fetches or copies such a file. On Windows 11 nothing is said.
- **Measured on your PC**: while the game runs, the launcher reads the frame rates the runtime reports. For every fork it keeps the average, the time played, and the same again for each set of settings you played with. So you can tell which fork with which settings is fastest for you. Beside the average stand the figures of the last session, for the fork and for each set of settings: the median, the 5 % low (the mean of the worst twentieth of the readings) and the worst reading, which say how even it ran, not only how fast.

**Saves**: the fork's own save and those the launcher keeps, side by side.

![The Saves tab](docs/screenshots/saves.png)

- Make a new one (the game begins anew), copy, rename or delete one, and choose which the next start uses.
- **Selected is not in use.** A click on a row only selects a save, to copy, rename or delete it. The next start uses it after **Use this one**, after a double click on its row, or after a click on its chip on the Play tab. While the save selected is not the one in use, the tab says so in its row and under that button, and names the one the next start takes; a session started then says it in the box of lines too.
- A folder you put under `saves\` yourself is a save like the others: it is on the list when the window comes to the front again or the tab is opened, and is not in use until you choose it.
- **A folder laid out wrongly is put right.** The game reads a save only at `<save>\<title id>\saves\<user>\…`. A save unpacked from an archive often has one folder level too many, or lacks levels at the top; the game then finds nothing and begins a new one, and that is the usual reason behind "my save is not used". The launcher looks at how each save's folder is laid out and says what it finds, in the save's row and under its size. Where it can tell what belongs where, it moves the folders into place: by itself when the save is taken into use, before a start and after an import, and with **Fix** for a save that is only selected. Before anything is moved, the whole folder as it is goes to the backups (it is listed there with the save selected and can be brought back); nothing is moved while a runtime runs; and if a step fails, everything is put back. Until it is put right, a save with a level too many is still found: the launcher passes the inner folder. What it cannot know it does not guess: containers that lie in the folder without their configuration's folder, two saved games in one folder, or saves in another user's folder than the one the runtime reads are said, and not moved.
- **Export and import (.zip)**: **Export** packs the save selected into a zip laid out as the game reads it (`<title id>\saves\…` at its root), with the save files alone: logs, crash dumps and the picture settings of your PC stay out. **Import** unpacks such a zip into a new save named by the file (never over one that is there), looks at every entry before anything is unpacked, puts the folder right where that is needed, and selects the new save without taking it into use.
- Both start buttons, the large one and **Start** in a fork's row, go the same way and take the save that is **in use**. The title does not load a save by itself: at its start screen (ACCOUNT PICKER / PLAYER) it waits for A on a pad or for Enter, and then goes on with the latest save of the folder it was given.
- Take over a save a runtime on your PC already has, as a copy; the original stays as it is. Further profiles that a runtime's own launcher keeps beside it (`data-profile2` and so on) are listed too, each by its name.
- A deleted save is moved to a folder beside the others, not destroyed.
- **Backup before each start**: before a session begins, the save files of the fork chosen (what lies in the `saves` folders of its data folder) are copied to `save-backups\<fork>\<date>-<time>`, with a `manifest.json` that lists each file with its size and SHA-256. The copy is read again and compared; one that does not match is removed and said in the box of lines, and the game starts all the same. Saves that are unchanged since the last backup are not copied again. The newest ten backups of a fork are kept (1 to 50); that number and a switch to turn the backup off are on this tab, with a button that opens the folder.
- **Bring a backup back**: under it the tab lists the backups of the fork chosen, newest first. Click one and press **Restore the backup chosen**. The question names the exact folder the files go to (the fork's data folder, as the launcher knows it) and when the backup was made. Then the saves as they are now are backed up first, in the same way; the backup's files are copied into a folder beside each `saves` folder and each compared with the size and SHA-256 in its `manifest.json`; and only when all of them match do the folders change places (the one that was there is kept until the new one is in its place). If anything fails, a file that does not match or a save file that is open in another program, everything is put back as it was and the launcher says why. It is refused while a runtime runs, and nothing is ever written into the game's own folder. A `saves` folder the backup has nothing of is left alone.

**PC check**: what your computer has and what it is likely to manage.

![The PC check tab](docs/screenshots/pc-check.png)

- Reads Windows, processor, memory, graphics card and its memory, and free disk space, and measures one processor core for about a second. It runs when you press **Check the PC**, in the background with a bar that says how far it is; what it found is kept and shown again next time.
- **Direct3D 12**: asks Windows whether a Direct3D 12 device (feature level 12_0) could be made on the card Windows takes first. No device is made for the question. If the answer is no, the tab and the Play tab's Preparation say so: update the graphics driver and Windows; the runtime needs a card that can do Direct3D 12 with mesh shaders. (The mesh shaders themselves are not checked.)
- On **Windows 10** it says, in place of the general note, when the program of the fork in use has no `D3D12Core.dll` beside it (see the Forks tab).
- **Card for the runtime**: on a computer with more than one graphics card, which of them the runtime uses, for a fork whose program has a switch for it. For one that has none, a button opens Windows' own setting for it.
- Says what can add frames in between from outside the runtime, with any fork: the driver's own for your card (NVIDIA Smooth Motion, AMD Fluid Motion Frames) and where to turn it on, and Lossless Scaling, which the launcher can open together with the game if it is installed.
- Recommends a profile, says roughly what frame rates to expect, and sets it with one click. The estimate is derived from one set of measurements (named in the window) and says so. Once you have played, your own readings are shown in its place.

**History**: what you did with the launcher, newest first: every session with its fork, time, average frame rate and settings (and the error it ended with, if it did), downloads and builds, checks of the game's files, changes of fork and save. A session also has a line of figures beyond the average: the median, the 5 % low (the mean of the worst twentieth of its readings, of one reading at least), the worst reading, and how long the runtime took from the start to its first frame rate. Sessions from before these were kept are shown as they always were. (In `history.json` they are the ninth to twelfth value of a session's entry, behind the eight it always had, so an older launcher reads the file as before and keeps them when it writes it.)

![The History tab](docs/screenshots/history.png)

**Pack the logs**, on the same tab, writes `VIctory-logs-<date>-<time>.zip` to your Desktop, to hand to whoever helps you: the lines of the steps the launcher ran, the history, the newest logs of the chosen fork's runtime (switch "Log the session"; of a file over 200 MB only the last 200 MB), a `system.txt` (Windows, processor, memory, graphics card and driver; no computer or user name, no serial numbers, no network addresses) and a `MANIFEST.txt` that says how much was replaced in each file. In every file the path of your user folder becomes `%USERPROFILE%` (written with `\`, `\\` or `/`), your user name `<user>`, the computer's name `<pc>` and the game's folder `<game>`; the two names only where they stand as words of their own. No game files, saves or memory dumps go in, and nothing is sent anywhere. Look into the zip before you pass it on: a log can hold things no rule knows of.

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

This needs nothing but Windows: it uses the C# compiler of the .NET Framework that is already there. It writes `VIctory-Launcher.exe` (about 20 KB) and `launcher.ico` beside the scripts. The program only runs `launcher.ps1`; keep the other files beside it (the other `launcher-*.ps1`, `launcher-forks.json` and `checksums`).

The program is not signed, so Windows SmartScreen may ask the first time ("More info", "Run anyway"). If you would rather not, use `launcher.cmd` without building.

### Virus scanners and the program

Some scanners that judge a file by its shape flag `VIctory-Launcher.exe` (a handful of the engines on VirusTotal, none naming a known threat). The reason is what it is: a very small, unsigned program whose only job is to load Windows PowerShell's engine and run the script beside it, which is also the shape of a kind of malware. Its whole source is [`launcher-host.cs`](launcher-host.cs), about eighty lines, and [`build.ps1`](build.ps1) builds it on your own PC in two seconds with the compiler Windows brings.

You do not need it. `launcher.cmd` starts the same launcher without it, and every release has a second package without the program (`…-scripts.zip`). If your scanner objects, take that one, or delete the `.exe`.

## First start, step by step

The launcher opens on the **First steps** page, which shows these steps with a button for each:

1. **Game**: on the Play tab, press **…** beside GAME and pick the executable of your own copy. (It may lie anywhere: in a drive's root, or in a folder with `[` or `]` in its name.)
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

In both cases the launcher compares each of its files with the checksum GitHub has of it in that state, fetches those that differ and scripts that are new (and the launcher's own list, `launcher-forks.json`, where it is missing), checks every one against that checksum, and only then replaces them. Changes of your own to these files are lost; settings, saves, history and forks are not touched. Files you do not have and the launcher does not run (the pictures of this page, the program's source) are not fetched, and a file the project no longer has is left where it is.

- **Cloned with Git:** the update is `git pull --ff-only`. A clone that is ahead of GitHub is left alone, and one with changes of its own is yours to update.
- **Inside a fork** (`scripts\`): the launcher comes with that fork and does not update itself.

What the release says of itself (its text on GitHub, the part in the language the window is in) is shown with the question, so you know what the update brings before you take it.

Afterwards it offers to restart. `VIctory-Launcher.exe` only runs the scripts, so it need not change; it is rebuilt on that restart where `build.ps1` and `launcher-host.cs` lie beside it.

**Look for updates at start** (a switch at the bottom of the Forks tab, on as it comes; `updateCheck` in `launcher.json`): turned off, the launcher asks GitHub nothing when its window opens. **Check for updates** on the same tab then looks for the launcher's update when you press it, and says in the box of lines what it found.

## Use it inside a fork

The launcher can also live in a fork's repository. Copy `launcher.ps1`, the other `launcher-*.ps1`, `launcher-host.cs`, `launcher.cmd`, `launcher-forks.json` and the folder `checksums` into the fork's `scripts\` folder, and `build.ps1` as `scripts\build-launcher.ps1`. Started from there it takes that fork by itself, and the build writes `VIctory-Launcher.exe` into the fork's folder.

## How it works with any fork

Nothing about a fork is assumed. When you choose one, the launcher looks up:

| What | How |
| --- | --- |
| The program | `target\diag`, `target\release` or `target\debug\victory.exe` in the folder (or one folder down), or `victory.exe` itself; for a project with a program of another name, the one its `Cargo.toml` runs |
| Preparation steps | the commands `shaders` and `warm`, if `victory --help` lists them; run with the fixed switches the fork's start script sets, because a fork's shader cache can depend on them (prepared without, the game would not use what was prepared) |
| How to start | the fork's `scripts\play-nvidia.ps1` or `scripts\play.ps1` with the parameters that script has; without a script, the program's own command that runs a title, `play` where it has one (the start with the fork's own settings), else `run` (then `launch`, `start`), with what its `--help` says it takes, and the settings as environment variables. A program started as `<program> play <game>` whose help lists `--set <NAME=VALUE>` drops the variables it inherits, so it is given every switch as `--set NAME=VALUE` |
| Which switches exist | the names (`VICTORY_OUTPUT`, `VICTORY_DLSS`, …) are searched for in the fork's program. The frame rate is passed in the unit the program knows (`VICTORY_FRAME_INTERVAL_MS`, or the same time as `VICTORY_FRAME_INTERVAL_US`), and `VICTORY_FRAMEGEN_X` only to a program that has it |
| DLSS and frame generation | the fork's own switches and start-script parameters (`-Dlss`, `-FrameGen`), if it has them |
| How to build | what the launcher's own list says for the project, if it says so; else what the project's README says: the `cargo build …` it names and build scripts of its own beside it (a runtime that fetches and patches its engine with a Python script, for instance); else the build its start script takes, else `cargo build --profile diag` where the project has that profile, else `cargo build --release` |
| Its options | switches of its start script, or of its program's own command, as one-click switches with the project; a parameter that takes one of several values (a start script's `-Res` with `1440` or `4k`, say) as a row of choices |

So a project need not be a VIctory fork with a `victory.exe`: a runtime with a program and a command of its own is built, used and started as it wants to be. What a project's start offers beyond the window's switches is shown with it on the Forks tab, together with fields for more arguments, more `VICTORY_…` switches and build commands of your own.

What you type as more arguments is never run as a command. It is cut into arguments the way Windows cuts a command line (blanks separate, double quotes hold an argument with blanks together, `\"` is a quote inside one), and each is passed on as the text it is: a `;`, `|`, `&`, a backtick or `$(…)` in it is just part of an argument. For a fork with a start script, a piece that is a parameter's name (`-Name`, or `-Name:value`) stays one. The line shown at the bottom is the line that runs.

A fork you download gets a shader cache folder of its own, so forks cannot overwrite each other's caches. A folder of your own keeps what it does by itself.

A fork may keep settings of its own and put them before what it is started with (a fork with an in-game menu that saves its choices to a file in its folder, for instance). The launcher cannot overrule that. It says so on the Play tab when it finds such a file, and it shows what a fork's start script says before the game runs (files it lacks, what it runs without) marked with `»` in the box of lines. If frame generation or DLSS do not come on although chosen, look there first.

## The launcher's own list

`launcher-forks.json` lies beside the scripts and is read when the launcher starts. It is the launcher's own statement about projects, apart from PortWatch's list and from what you add: which projects it names, and for each what it is made for, what it needs, how it is built, and which version it is held at. It comes with no entries, so by itself it changes nothing; whoever maintains a copy of the launcher fills it.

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
      "pin": { "tag": "v1.2.0", "asset": "example-win64.zip", "sha256": "<64 hex digits>" }
    }
  ]
}
```

| Field | |
| --- | --- |
| `repo` | `owner/name` on GitHub; or `url`, an `https://` Git link of a project that is not there. One of the two is needed, and it is what the entry is known by |
| `name` | how it is called in the list (else the repository's name) |
| `branch` | the branch that is downloaded (else the project's own) |
| `gpu` | whose cards it is made for: `nvidia`, `amd`, `intel`, one or several |
| `minVramGb`, `maxVramGb` | the card's memory it needs at least, and the most it is meant for (a project made for small cards) |
| `minRamGb`, `minBuild` | the PC's memory and the build of Windows it needs at least |
| `note` | a line said with the project: one text, or one for each language |
| `build` | how it is built where you typed nothing for it: `cargo …`, or a `.py`, `.ps1` or `.cmd` of the project's own inside its folder; several with `;` between |
| `pin` | the version it is held at: `tag`, `asset` and `sha256` of a release, or `commit` (all 40 digits) |

Fields the launcher does not know are passed over. An entry that cannot be read as this (no plain repository, a value of another kind, a pin that is not whole) is left out, and the line under the list says how many were. A file that is not such a table, or is missing, is not taken at all: the line under the list says so, and the built-in list, which is empty, stands in. Nothing of this can stop the launcher from starting.

How the lists come together: a project PortWatch names is shown with what PortWatch says of it, and the launcher's own list adds its hints, its note, its build and its pin; a project only the launcher's list names is an entry of its own; and what you set for a project (its branch, its build commands, its pin) goes before what either list says.

Which project is marked as recommended: of the entries that say whose cards they are for or how much of a card's memory they want (`gpu`, `minVramGb`, `maxVramGb`), those whose every hint fits what the PC check found. Of several, the one that gives the most hints; of those, the one that asks for the most memory of the card; of those, the first in the file. The memories are compared in whole GB, as the PC check shows them.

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
| `launcher.json` | your choices, the forks you know (of one the launcher installed or built, also its program's size, time and SHA-256), and what was measured |
| `launcher.json.broken-<date>-<time>` | a settings file the launcher could not read: it is moved aside, not written over, and the window says so |
| `forks\` | downloaded projects (unless you chose another install folder); a ready-made version lies in `<project>-release`, the one before it in `<project>-release.old` |
| `cache\` | shader caches of downloaded forks |
| `saves\`, `saves-deleted\` | the saves the launcher keeps, and those you deleted |
| `save-backups\<fork>\<date>-<time>\` | the backups of a fork's save files made before each start, each with its `manifest.json` |
| `history.json` | what was done (the last 400 entries) |
| `history.json.broken-<date>-<time>` | a history the launcher could not read: moved aside like the settings file, and said |
| `logs\` | session logs, if "Log the session" is on |
| `portwatch.json` | the last list of projects |

`launcher.json` and `history.json` are written to a file beside them first and then put in their place in one step, so a launcher that is ended while it saves, or a full drive, cannot leave half a file.

The log package ("Pack the logs") is the one thing written elsewhere: to your Desktop, or into this folder if there is no Desktop.

To remove the launcher completely, delete that folder and the launcher's own.

## What it does on the network

- Opening the Forks tab fetches the project list from portwatch-vi.xyz (at most every 15 minutes).
- Git and winget run when you press the buttons that need them.
- When you look at a project on the Forks tab, the launcher asks GitHub whether that project has a release with a ready-made program (one request a project, at most every six hours).
- When the window opens, the launcher asks GitHub whether this project has another state than the files on your PC (one or two requests, naming the project and nothing else), unless you turned that off with **Look for updates at start** on the Forks tab: then nothing goes to the network when the window opens. See [Updates](#updates).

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

The window is WPF, built from the XAML in `launcher.ps1`; `launcher-guide.ps1`, `launcher-forks.ps1`, `launcher-saves.ps1`, `launcher-pc.ps1` and `launcher-history.ps1` (one tab each) and `launcher-update.ps1` (the web and the update) are read into it; `launcher-firewall.ps1` is not: its text is run with an administrator's rights when the block is asked for (passed to that PowerShell in the command line, see **Network (optional)** above, so it must not ask where it lies). Wherever the launcher starts Windows PowerShell it names the program by its whole path (`$PSHOME\powershell.exe`; in `launcher.cmd`, `%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe`), never by a name that is looked for along `PATH`. Every text is in a table by key, in both languages. These switches show nothing and start nothing, so a change can be checked from a command line:

```powershell
# the window rendered to a picture (as on a desktop of that size), after "clicking" by name
powershell -ExecutionPolicy Bypass -File launcher.ps1 -Shot -ShotOut play.png -ShotSize 1280x700 -Poke "language=en,tab=forks"
# the whole line "Start game" would give PowerShell, and the summary
powershell -ExecutionPolicy Bypass -File launcher.ps1 -PrintStart -ConfigFile test.json -Poke "runtime=D:\forks\some-fork,dlss=quality"
```

Two more for pictures: `-Poke "windows=19045"` takes that number for Windows' build (what is said under Windows 10), and `-Poke "ask=pinned"` with `-Shot` renders the question before a pinned version is fetched. Likewise `ask=restore`, `ask=program`, `ask=gone` and `ask=stall` render the questions before a backup is brought back, before a start with a program that changed or is gone, and of the freeze watch; `stall=3/2.4` writes the freeze watch's line, `backup=<name>` (after `tab=saves`) chooses a backup in the list, `updates=off` sets the switch for the look at the start, and `detail=end` renders the parts of the Saves and Forks tab that scroll at their end.

If you publish a fork of this launcher, set `$selfRepo` at the top of `launcher-update.ps1` to your own repository: the update asks the project named there, and would otherwise offer your users this one's files.

The backdrop and the symbol are drawn from shapes and gradients in the scripts. There is no artwork, logo or picture of anyone's in this repository. You can put a picture of your own behind the window ("Own background picture…"); it stays on your PC.

## Credits

- [VIctory](https://github.com/Marvisak/VIctory) by Marvisak and its contributors, and the authors of its forks. The launcher contains none of their code; it starts their programs.
- The project list is [PortWatch](https://portwatch-vi.xyz)'s.
- Keeping several builds side by side, with average frame rate, playtime and a choice of save, is an idea taken from the [PalmVI Launcher](https://github.com/TheGameOnAddict/PalmVI_Launcher). No code of it is used here.
- The backup of the saves before a start, the log package with its replacements, the memory guard and the firewall block are ideas taken from the Whiplash Launcher by JordanFromIT (MIT). They are written anew here; the two firewall pieces follow its scripts closely, see [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
- Ending a session through a job object after asking its windows to close, installing a ready-made version beside the old one with a way back, reading `MicrosoftGame.config`, passing switches as `--set` to a program started with `play`, the launcher's own list of projects with its pins, the recommendation from that list's hints, and the look for `D3D12Core.dll` under Windows 10 follow the launcher of [XSEmu](https://github.com/zortos293/XSEmu) (GPL-3.0-or-later), written anew in PowerShell; see [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

## License

GPL-3.0-or-later, see [LICENSE](LICENSE).
