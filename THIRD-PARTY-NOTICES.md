# Third-party notices

VIctory Launcher is licensed under GPL-3.0-or-later (see [LICENSE](LICENSE)). The parts named below follow work of others closely, and that work's own notice is given here as its licence asks.

## Whiplash Launcher

Copyright (c) 2026 JordanFromIT. MIT License.

What follows it closely:

| Here | Follows, in the Whiplash Launcher |
| --- | --- |
| `launcher-firewall.ps1` (the whole script, with its functions `Test-OwnRule` and `Get-OwnRules`) | `Set-WhiplashContainment.ps1`: the check for an administrator's rights and for a whole path, removing one's own rules by name and program, the two `New-NetFirewallRule` calls, the list of profiles |
| `$script:netWork` in `launcher.ps1` (what the launcher reads of Windows Firewall) | `Get-ContainmentFromRules` and `Get-ContainmentState` in `lib\Machine.ps1`: which rules count as a block of a program, and whether the firewall is on for the current profiles |

Other features took their ideas from it and are written anew, with a design of their own: the backup of the saves before a start (`launcher-saves.ps1`; its `lib\Backup.ps1`), the log package and its replacements (`launcher-history.ps1`; its `lib\Bundle.ps1`), and the memory guard (`launcher.ps1`; its `lib\Run.ps1`).

```
MIT License

Copyright (c) 2026 JordanFromIT

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## XSEmu

The launcher of XSEmu (https://github.com/zortos293/XSEmu, its folder `launcher\src`). GPL-3.0-or-later, the licence of this launcher too (see [LICENSE](LICENSE)). Its `LICENSE` and `README.md` name no copyright holder of their own: the copyright is its authors' (zortos293 and the contributors to XSEmu), and its README credits ivall and the XCL contributors for what XSEmu started from.

Nothing of it is copied: it is C++ with Qt, and what follows it here is written anew in PowerShell (and in the C# that PowerShell compiles for the calls to Windows), on 2026-11-30. What follows it closely (the last five rows are ideas of its design taken over, with no line of its code):

| Here | Follows, in XSEmu's launcher |
| --- | --- |
| `VIctoryLauncher.Session` (`$script:sessionText`) with `Join-Session`, `Get-SessionProcesses`, `Stop-Session` and `Stop-SessionNow` in `launcher.ps1`: a session's programs in a job object, the list of the job's processes, a close asked of the session's windows first and the job ended after a time given | `core\ProcessTree.cpp` (`ProcessTree`, `onStarted`, `killTree`, `pids`), `core\NativeWindow.cpp` (`requestClose`) and `stop` / `stopGraceMs` in `core\Runner.h`. Here the job is not ended when the launcher closes, and where there is no job the processes are found by their parents |
| `Install-Release`, `Switch-Release` and `Restore-Release` in `launcher-forks.ps1`: a version unpacked into a folder beside the installed one, the step down into an archive's one top folder, the installed one renamed to `.old`, put back where a step fails, an install record, and the way back to the version before | `RunnerInstall::finishInstall` in `core\RunnerInstall.cpp`, and the rollback it names |
| `ConvertFrom-GameConfig`, `ConvertFrom-XmlText` and `Read-GameConfig` in `launcher.ps1`: how `MicrosoftGame.config` is read (UTF-8, or UTF-16 with its mark; comments left out; a value found as text behind `Name="` in `<Tag ...>`; `ms-resource:` names not taken; which values are read) | `GameManifest::decode`, `attrs` and `findIn` in `core\GameManifest.cpp`, and `Library::readGame` in `core\Library.cpp` |
| `Test-PlayStyle` and the `--set NAME=VALUE` arguments in `Get-StartCommand` in `launcher.ps1`: that a program started with `play` drops the `VICTORY_*` variables it inherits and takes its switches that way | the description of VIctory-NVIDIA and Whiplash (NVIDIA) in `core\Runner.cpp` |
| `Get-PipelineBook` in `launcher.ps1`: that a warm-up builds from `pipelines\known-pipelines.bin` under the cache folder, and has nothing to do before a session has written it | the `precache` entries of the VIctory runners in `core\Runner.cpp` |
| `launcher-forks.json` and `Read-Known`, `Read-KnownEntry`, `Import-Known` and `Get-Entries` in `launcher-forks.ps1`: a list of projects kept as data apart from the code, each entry with its repository, its branch, whose cards it is made for, what it needs at least, a note, how it is built and the version it is pinned to; what the user added by hand kept apart from it and put together with it when the list is shown | the fields of `RunnerSpec` in `core\Runner.h` and the list built in `core\Runner.cpp` (`Runners::curated`, `applyFeed`: a JSON file that re-pins entries); `CustomRunner::victory` in `core\CustomRunner.cpp` and `RunnerManager::specs` in `core\RunnerManager.cpp` (the user's own runners beside the curated ones). There the list is compiled in and moves with the launcher; here it is a file beside the scripts that moves with the launcher's update, it comes empty, and the user's settings go before it |
| `Read-Pin`, `Get-Pin`, `Set-Pin`, `Clear-Pin` and the pinned release in `Get-ReleaseAsset` and `Install-Release` in `launcher-forks.ps1`: a release pinned by its tag, its file and that file's SHA-256, the file fetched from the release's download address, compared with the pinned SHA-256 before anything is unpacked and refused where it differs; a pin shown with the project | `releaseTag`, `assetName`, `assetSha256`, `pinnedVersion`, `isPinned` and `downloadUrl` in `core\Runner.h` and `core\Runner.cpp`; the check at the end of `RunnerInstall::download` in `core\RunnerInstall.cpp`; "pinned ..." in `RunnerUi::repoLine` in `pages\RunnerUi.cpp`. Pinning the installed version from its install record, and leaving a pin, are this launcher's own |
| The pinned commit in `Install-Fork` in `launcher-forks.ps1`: the commit fetched by its whole checksum, the checkout set to it, and nothing built where the checkout is not at it | `commit` in `core\Runner.h`; `RunnerInstall::fetchFrom` and `RunnerInstall::pinMismatch` in `core\RunnerInstall.cpp` |
| `Get-Recommended`, `Get-RecommendedText` and `Get-CardMaker` in `launcher-forks.ps1`: one entry at most marked as recommended for this PC, from hints kept with the entries (the card's maker, a window of the card's memory, the PC's memory) compared with what was read of the PC, with the reason said | `recommendFor`, `recommendMinRamBytes`, `recommendMinVramBytes`, `recommendMaxVramBytes` and `recommendWhy` in `core\Runner.h`, `Runners::recommend` there, `HardwareInfo::read` in `core\HardwareInfo.cpp`, and `RunnerUi::recommendation` and `recommendedBadge` in `pages\RunnerUi.cpp`. The order among several that fit (the most hints, then the most card memory asked for, then the file's order) is this launcher's own, and so is recommending nothing where nothing fits |
| `Get-WindowsBuild`, `Test-Windows10`, `Find-Agility` and `Get-AgilityNote` in `launcher-forks.ps1`: Windows' build read where a program's own manifest does not change it, builds below 22000 taken as Windows 10, and under Windows 10 the look for `D3D12Core.dll` beside a runtime's program, with a warning where it is missing | `Runners::windowsBuild` and `onWindows10` in `core\Runner.cpp`, `runtimeFile`, `runtimeHint` and `RunnerSpec::runtimeProblem` in `core\Runner.h` and `core\Runner.cpp`, `RunnerUi::runtimeWarning` in `pages\RunnerUi.cpp`. There the file's place is named for each runner; here it is looked for in the program's folder and one folder below, and nothing is copied (XSEmu's `copyPlacedRuntime` has no counterpart here) |

## FoxHound

FoxHound (https://github.com/readmet3xt-lab/foxhound), a runtime of this family. GPL-3.0-or-later, the licence of this launcher too (see [LICENSE](LICENSE)). The copyright is its authors'.

No line of its code is used: the launcher writes a file that its runtime reads. So that it reads it, the launcher follows that file's format as the runtime defines it in `crates\victory-hle\src\modules\gameinput.rs` (`FUNCTIONS`, `Controls` and `Controls::parse`): the 24 names of the pad's functions in their order with their default keys, the lines `<function> <key> [<key>]` with the keys as virtual-key codes in hexadecimal, `mouse`, `sensitivity`, `invert_y` and `deadzone` with their ranges, and the variable `VICTORY_CONTROLS_FILE` that names the file. Here that is `$script:controlKeys`, `Read-Controls`, `Get-ControlsText` and the other functions of the section "Keyboard and mouse" in `launcher-forks.ps1`, and `Find-ControlsNames` in `launcher.ps1`, written on 2026-12-01. The pane that sets the keys is this launcher's own.

## pad-bridge (VILauncher)

The pad bridge of VILauncher (https://github.com/dazacode/vilauncher, its folder `pad-bridge`), at commit `675ef36936f6c86e3267d2bd0080bf116eb8d4f5`. GPL-3.0-or-later, the licence of this launcher too (see [LICENSE](LICENSE)). The copyright is its authors'.

It is no part of the launcher's files and is not in this repository: it is an add-on that the launcher fetches on request, when "PlayStation pads as Xbox pads" is turned on for the first time and the question then is answered with yes. What is fetched is `pad-bridge-2.zip`, which hangs on this launcher's releases: `xinput1_4.dll`, built from that source unchanged, with its `LICENSE`, a `NOTICE.txt` and the source it was built from (`source/pad-bridge`). The launcher takes the archive only if its SHA-256 is `3E3EF7E370F02D49564F614C370177BFFD73B0AC6B2E14FBE66E5F690E930289`, and the DLL in it only if its SHA-256 is `E4DE88CC7112462DCB1FC2F914C70710C35C9EFE3A7A4D7E56057DE930BA319F`.

The DLL is built with two libraries, whose notices are in the package:

| Library | Version | Licence |
| --- | --- | --- |
| hidapi (the Rust crate, with the HIDAPI library it wraps) | 2.6.7 | MIT (the crate); HIDAPI itself under its BSD-style licence, one of the three it offers |
| windows-sys | 0.59 | MIT or Apache-2.0 |

(With them cfg-if and libc, MIT or Apache-2.0; the exact versions and checksums of all of them are in the package's `source/pad-bridge/Cargo.lock`.)

What the launcher does with it is written anew here (`launcher-update.ps1`: the fetch, the checks, where the file is laid and when it is removed); no line of VILauncher's own launcher is used.

One idea of VILauncher's own launcher is followed, with no line of its code: that the lines a game wrote are looked through, after it stopped, for wording that names a known problem (`from_log_ids` in `src-tauri\src\diagnose.rs`). Here that is the table `$script:causes` with `Get-SessionCause` in `launcher-history.ps1`, written on 2026-12-01. Its patterns are taken from the runtimes' own sources and from Windows' texts (the comment over each row says from where); that a program which cannot be read as one says "malformed image" was looked up in a runtime's sources after VILauncher's table named it. There a finding offers a fix that the launcher then makes; here a cause is only said, and nothing is changed because of a line.

A second idea of it is followed the same way, with no line of its code: that the lines of a build that failed are looked through for a known cause, and what to do about it is said in place of the bare failure (`build_failure_hint` in `src-tauri\src\launcher.rs`), and that a project's submodules are fetched with `git submodule update --init --recursive` where it has a `.gitmodules` (`init_submodules` there). Here that is the table `$script:faults` with `Get-BuildFault` and `Get-SubmodulesMissing` in `launcher-forks.ps1`, written on 2026-12-01. Its rows are others than VILauncher's, and their patterns are the wording of git, cargo, rustc, rustup, cmake, curl and Windows as those tools write it (the comment over each row says which). There the submodules are fetched as part of every install and a toolchain is repaired by the launcher; here the submodules are fetched only when the button is pressed, and a cause is only said.

## NVIDIA DLSS and Intel XeSS (fetched on request, not part of the launcher)

Neither is in this repository or in the launcher's files. Where no game on the computer brings them, the button "Download …" under the upscaler (`launcher-dlss.ps1`, `linux/app/src/dllget.rs`) fetches them from their makers' own repositories on GitHub, only after a question that names the source, the licence, the size and the folder is answered with yes:

- NVIDIA DLSS SDK (https://github.com/NVIDIA/DLSS), v310.9.16 at commit `9981c6350dc58c0ce21f024fd65e31e851c31689`: `nvngx_dlss.dll`, `nvngx_dlssg.dll`, `nvngx_dlssd.dll` and its `LICENSE.txt` (the NVIDIA RTX SDKs licence). The copyright is NVIDIA's.
- Intel XeSS SDK (https://github.com/intel/xess), v3.0.2 at commit `8fe81bdbbaf00b3c1b733fd0d830c333dc84e6f0`: `libxess.dll`, `libxess_fg.dll`, `libxell.dll` and its `LICENSE.txt` (Intel Simplified Software License). The copyright is Intel's.

Each file is taken only if its size and SHA-256 are the ones written into the launcher; the files stay under their makers' licences, which are placed beside them.

## Piper and its voices for the spoken DJ (fetched on request, not part of the launcher)

None of it is in this repository or in the launcher's files, and none of it is handed on by the launcher's releases: each file is downloaded on the user's own PC, from its own source, at the user's request. Where the spoken DJ is chosen and Piper or a voice for the chosen language is missing, the radio's settings (`launcher-radio.ps1`, `linux/app/src/voiceget.rs`) offer to fetch them, only after a question that names the sources, the licences, the sizes and the folder is answered with yes. They go into `_voice` in the radio folder, where the radio runtime looks by itself; "Remove Piper and voices" takes them away again. The Linux launcher fetches the same Windows build, which the runtime starts under Proton.

- Piper (https://github.com/rhasspy/piper) by Michael Hansen, release 2023.11.14-2: `piper_windows_amd64.zip`, MIT; it holds espeak-ng (GPL-3.0-or-later) and ONNX Runtime (MIT). Beside it go Piper's `LICENSE.md` (commit `38917ffd8c0e219c6581d73e07b30ef1d572fce1`) as `LICENSE-piper.md`, espeak-ng's `COPYING` (commit `2e9a5fccbb0095e87b2769e9249ea1f821918ecd`) as `COPYING-espeak-ng.txt` and ONNX Runtime's `LICENSE` (commit `c57cf374b67f72575546d7b4c69a1af4972e2b54`) as `LICENSE-onnxruntime.txt`.
- Piper's voices (https://huggingface.co/rhasspy/piper-voices), v1.0.0 at commit `375a0fe641dea077c2a47b4e9a056d6da521eed3`, each its `.onnx`, its `.onnx.json` and its `MODEL_CARD`; only the voices for the chosen language:
  - `de_DE-mls-medium`: CC BY 4.0. Trained from scratch by the Piper project on the German part of Multilingual LibriSpeech (MLS) by Vineel Pratap, Qiantong Xu, Anuroop Sriram, Gabriel Synnaeve and Ronan Collobert (https://www.openslr.org/94/), licensed CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/); MLS is drawn from LibriVox recordings. 236 speakers; the runtime uses the first.
  - `en_US-norman-medium`: public domain. Trained from scratch by Bryce Beattie (https://brycebeattie.com/files/tts/) on recordings from LibriVox (public domain).

Each file is taken only if its size and SHA-256 are the ones written into the launcher; the files stay under their makers' licences, which are placed beside them.

Voices not offered: the Thorsten-Voice voices (`de_DE-thorsten-high`, `de_DE-thorsten_emotional-medium` and the other thorsten ones) rest on a CC0 data set, but their model cards say they were fine-tuned from the `en_US-lessac` voice (or from `en_US-ryan`), whose data sets are under a research-only licence (Blizzard 2013 Lessac) or CC BY-NC-SA 4.0. Until that is cleared they are not fetched. Anyone may still put a voice of their own choice into the voices folder by hand; its licence is then theirs to keep.

## VISF (fetched on request, not part of the launcher)

VISF is a mod by fxceless (https://github.com/fxceless/VISF), GPL-3.0-or-later. Nothing of it is in this repository or in the launcher's files: the Mods tab (`launcher-visf.ps1`, `linux/app/src/visf.rs`) only offers to fetch it from the author's own release on GitHub, after a question on age and consent is answered with yes. The release is pinned (v0.1.10-wip); its archive, the DLL in it and the two programs that make the optional texture copies are taken only if their size and SHA-256 are the ones written into the launcher. The copyright is the author's.
