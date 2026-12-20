# Third-party notices (Linux edition)

VIctory Launcher for Linux is licensed under GPL-3.0-or-later (see [LICENSE](LICENSE)). The AppImage contains the program `victory-launcher` (Rust, built from `app/`), the script `victory-proton` (from `proton/`), the launcher's own symbol, and the parts named below. No game files and no artwork of anyone else's are in it.

## What is packed into the AppImage

### Fonts: Noto Sans, Noto Sans Mono, Noto Sans Symbols, Noto Sans Symbols 2

Copyright 2010, 2012-2020 Google Inc.; 2015-2020 Google LLC. SIL Open Font License 1.1. The files are `assets/fonts/Noto*.ttf`, taken unchanged from Debian's packages `fonts-noto-core`, `fonts-noto-extra` and `fonts-noto-mono` 20201225-2; the licence's full text is `assets/fonts/OFL.txt` (in the AppImage: `usr/share/doc/victory-launcher/OFL.txt`). They are built into the program.

### Fonts: Barlow Condensed (Bold), Barlow Semi Condensed (SemiBold, Bold)

Copyright 2017 The Barlow Project Authors (https://github.com/jpt/barlow). SIL Open Font License 1.1. The files are `assets/fonts/Barlow*.ttf`, taken unchanged from the project's release; the licence's full text is `assets/fonts/OFL-Barlow.txt` (in the AppImage: `usr/share/doc/victory-launcher/OFL-Barlow.txt`). They are built into the program and draw the name, the tabs' titles, the headings and the start button, where the Windows launcher uses Bahnschrift (a Windows font that is not free to pass on).

### egui's own fonts (crate `epaint_default_fonts`)

Ubuntu-Light (Ubuntu Font Licence 1.0), Hack (MIT and Bitstream Vera licence), Noto Emoji (OFL 1.1) and emoji-icon-font (MIT / OFL 1.1), as egui ships them. They stand behind the Noto fonts for signs those do not have.

### The AppImage runtime

The first part of the AppImage file is the AppImage type 2 runtime, release `20251108` of [AppImage/type2-runtime](https://github.com/AppImage/type2-runtime) (MIT). It is statically linked with libfuse 3 (LGPL-2.1-or-later), squashfuse (BSD-2-Clause), zstd (BSD-3-Clause), zlib (Zlib) and musl (MIT); their sources are those named by that release. It mounts or unpacks the AppImage and is not part of the launcher's own code.

### Rust crates built into the program

The program is built from these crates (resolved by `app/Cargo.lock` for x86_64 Linux). Each is under the licence named; where it offers a choice, the licence taken is one compatible with GPL-3.0-or-later. The crates' own licence texts are in their sources on crates.io.

| Crate | Version | Licence |
| --- | --- | --- |
| ab_glyph | 0.2.32 | Apache-2.0 |
| ab_glyph_rasterizer | 0.1.10 | Apache-2.0 |
| adler2 | 2.0.1 | 0BSD OR MIT OR Apache-2.0 |
| ahash | 0.8.15 | MIT OR Apache-2.0 |
| arboard | 3.7.0 | MIT OR Apache-2.0 |
| arrayvec | 0.7.9 | MIT OR Apache-2.0 |
| as-raw-xcb-connection | 1.0.1 | MIT OR Apache-2.0 |
| ash | 0.38.0+1.3.281 | MIT OR Apache-2.0 |
| autocfg | 1.5.1 | Apache-2.0 OR MIT |
| base64 | 0.22.1 | MIT OR Apache-2.0 |
| bit-set | 0.8.0 | Apache-2.0 OR MIT |
| bit-vec | 0.8.0 | Apache-2.0 OR MIT |
| bitflags | 2.13.2 | MIT OR Apache-2.0 |
| blake3 | 1.8.9 | CC0-1.0 OR Apache-2.0 OR Apache-2.0 WITH LLVM-exception |
| block-buffer | 0.10.4 | MIT OR Apache-2.0 |
| bumpalo | 3.20.4 | MIT OR Apache-2.0 |
| bytemuck | 1.25.2 | Zlib OR Apache-2.0 OR MIT |
| bytemuck_derive | 1.12.1 | Zlib OR Apache-2.0 OR MIT |
| byteorder-lite | 0.1.0 | Unlicense OR MIT |
| calloop | 0.13.0 | MIT |
| calloop | 0.14.5 | MIT |
| calloop-wayland-source | 0.3.0 | MIT |
| calloop-wayland-source | 0.4.1 | MIT |
| cc | 1.12.0 | MIT OR Apache-2.0 |
| cfg-if | 1.0.5 | MIT OR Apache-2.0 |
| cfg_aliases | 0.2.2 | MIT |
| codespan-reporting | 0.11.1 | Apache-2.0 |
| constant_time_eq | 0.6.2 | CC0-1.0 OR MIT-0 OR Apache-2.0 |
| cpufeatures | 0.2.17 | MIT OR Apache-2.0 |
| cpufeatures | 0.3.2 | MIT OR Apache-2.0 |
| crc32fast | 1.5.6 | MIT OR Apache-2.0 |
| crypto-common | 0.1.7 | MIT OR Apache-2.0 |
| cursor-icon | 1.2.0 | MIT OR Apache-2.0 OR Zlib |
| digest | 0.10.7 | MIT OR Apache-2.0 |
| displaydoc | 0.2.7 | MIT OR Apache-2.0 |
| dlib | 0.5.3 | MIT |
| document-features | 0.2.12 | MIT OR Apache-2.0 |
| downcast-rs | 1.2.1 | MIT/Apache-2.0 |
| dpi | 0.1.2 | Apache-2.0 AND MIT |
| ecolor | 0.31.1 | MIT OR Apache-2.0 |
| eframe | 0.31.1 | MIT OR Apache-2.0 |
| egui | 0.31.1 | MIT OR Apache-2.0 |
| egui-wgpu | 0.31.1 | MIT OR Apache-2.0 |
| egui-winit | 0.31.1 | MIT OR Apache-2.0 |
| egui_glow | 0.31.1 | MIT OR Apache-2.0 |
| emath | 0.31.1 | MIT OR Apache-2.0 |
| epaint | 0.31.1 | MIT OR Apache-2.0 |
| epaint_default_fonts | 0.31.1 | (MIT OR Apache-2.0) AND OFL-1.1 AND Ubuntu-font-1.0 |
| equivalent | 1.0.3 | Apache-2.0 OR MIT |
| errno | 0.3.15 | MIT OR Apache-2.0 |
| fax | 0.2.7 | MIT |
| fdeflate | 0.3.7 | MIT OR Apache-2.0 |
| find-msvc-tools | 0.1.16 | MIT OR Apache-2.0 |
| flate2 | 1.1.11 | MIT OR Apache-2.0 |
| foldhash | 0.1.5 | Zlib |
| form_urlencoded | 1.2.3 | MIT OR Apache-2.0 |
| generic-array | 0.14.7 | MIT |
| gethostname | 1.1.0 | Apache-2.0 |
| getrandom | 0.2.17 | MIT OR Apache-2.0 |
| getrandom | 0.4.3 | MIT OR Apache-2.0 |
| gl_generator | 0.14.0 | Apache-2.0 |
| glow | 0.16.0 | MIT OR Apache-2.0 OR Zlib |
| glutin | 0.32.3 | Apache-2.0 |
| glutin-winit | 0.5.0 | MIT |
| glutin_egl_sys | 0.7.1 | Apache-2.0 |
| glutin_glx_sys | 0.6.1 | Apache-2.0 |
| gpu-alloc | 0.6.2 | MIT OR Apache-2.0 |
| gpu-alloc-types | 0.3.1 | MIT OR Apache-2.0 |
| gpu-descriptor | 0.3.2 | MIT OR Apache-2.0 |
| gpu-descriptor-types | 0.2.0 | MIT OR Apache-2.0 |
| half | 2.7.1 | MIT OR Apache-2.0 |
| hashbrown | 0.15.5 | MIT OR Apache-2.0 |
| hashbrown | 0.17.2 | MIT OR Apache-2.0 |
| heck | 0.5.0 | MIT OR Apache-2.0 |
| hexf-parse | 0.2.1 | CC0-1.0 |
| icu_collections | 2.4.0 | Unicode-3.0 |
| icu_locale_core | 2.4.0 | Unicode-3.0 |
| icu_normalizer | 2.4.0 | Unicode-3.0 |
| icu_normalizer_data | 2.4.0 | Unicode-3.0 |
| icu_properties | 2.4.0 | Unicode-3.0 |
| icu_properties_data | 2.4.0 | Unicode-3.0 |
| icu_provider | 2.4.0 | Unicode-3.0 |
| idna | 1.1.0 | MIT OR Apache-2.0 |
| idna_adapter | 1.2.2 | Apache-2.0 OR MIT |
| image | 0.25.10 | MIT OR Apache-2.0 |
| indexmap | 2.14.2 | Apache-2.0 OR MIT |
| itoa | 1.0.19 | MIT OR Apache-2.0 |
| jobserver | 0.1.35 | MIT OR Apache-2.0 |
| khronos-egl | 6.0.0 | MIT/Apache-2.0 |
| khronos_api | 3.1.0 | Apache-2.0 |
| libc | 0.2.191 | MIT OR Apache-2.0 |
| libloading | 0.8.9 | ISC |
| linux-raw-sys | 0.12.1 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT |
| linux-raw-sys | 0.4.15 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT |
| litemap | 0.8.3 | Unicode-3.0 |
| litrs | 1.1.0 | MIT OR Apache-2.0 |
| lock_api | 0.4.14 | MIT OR Apache-2.0 |
| log | 0.4.35 | MIT OR Apache-2.0 |
| memchr | 2.8.3 | Unlicense OR MIT |
| memmap2 | 0.9.12 | MIT OR Apache-2.0 |
| memoffset | 0.9.1 | MIT |
| miniz_oxide | 0.8.9 | MIT OR Zlib OR Apache-2.0 |
| miniz_oxide | 0.9.1 | MIT OR Zlib OR Apache-2.0 |
| moxcms | 0.8.1 | BSD-3-Clause OR Apache-2.0 |
| naga | 24.0.0 | MIT OR Apache-2.0 |
| nohash-hasher | 0.2.0 | Apache-2.0 OR MIT |
| num-traits | 0.2.19 | MIT OR Apache-2.0 |
| once_cell | 1.21.4 | MIT OR Apache-2.0 |
| ordered-float | 4.6.0 | MIT |
| owned_ttf_parser | 0.25.1 | Apache-2.0 |
| parking_lot | 0.12.5 | MIT OR Apache-2.0 |
| parking_lot_core | 0.9.12 | MIT OR Apache-2.0 |
| percent-encoding | 2.3.2 | MIT OR Apache-2.0 |
| pin-project-lite | 0.2.18 | Apache-2.0 OR MIT |
| pkg-config | 0.3.34 | MIT OR Apache-2.0 |
| png | 0.18.1 | MIT OR Apache-2.0 |
| polling | 3.11.0 | Apache-2.0 OR MIT |
| potential_utf | 0.1.6 | Unicode-3.0 |
| proc-macro2 | 1.0.107 | MIT OR Apache-2.0 |
| profiling | 1.0.18 | MIT OR Apache-2.0 |
| pxfm | 0.1.30 | BSD-3-Clause OR Apache-2.0 |
| quick-error | 2.0.1 | MIT/Apache-2.0 |
| quick-xml | 0.41.0 | MIT |
| quote | 1.0.47 | MIT OR Apache-2.0 |
| raw-window-handle | 0.6.2 | MIT OR Apache-2.0 OR Zlib |
| renderdoc-sys | 1.1.0 | MIT OR Apache-2.0 |
| ring | 0.17.14 | Apache-2.0 AND ISC |
| rustc-hash | 1.1.0 | Apache-2.0/MIT |
| rustc-hash | 2.1.3 | Apache-2.0 OR MIT |
| rustix | 0.38.44 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT |
| rustix | 1.1.6 | Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT |
| rustls | 0.23.46 | Apache-2.0 OR ISC OR MIT |
| rustls-pki-types | 1.16.0 | MIT OR Apache-2.0 |
| rustls-webpki | 0.103.17 | ISC |
| rustversion | 1.0.23 | MIT OR Apache-2.0 |
| scoped-tls | 1.0.1 | MIT/Apache-2.0 |
| scopeguard | 1.2.0 | MIT OR Apache-2.0 |
| serde | 1.0.229 | MIT OR Apache-2.0 |
| serde_core | 1.0.229 | MIT OR Apache-2.0 |
| serde_derive | 1.0.229 | MIT OR Apache-2.0 |
| serde_json | 1.0.154 | MIT OR Apache-2.0 |
| sha2 | 0.10.9 | MIT OR Apache-2.0 |
| shlex | 2.0.1 | MIT OR Apache-2.0 |
| simd-adler32 | 0.3.10 | MIT |
| slab | 0.4.12 | MIT |
| smallvec | 1.16.6 | MIT OR Apache-2.0 |
| smithay-client-toolkit | 0.19.2 | MIT |
| smithay-client-toolkit | 0.20.0 | MIT |
| smithay-clipboard | 0.7.3 | MIT |
| smol_str | 0.2.2 | MIT OR Apache-2.0 |
| spirv | 0.3.0+sdk-1.3.268.0 | Apache-2.0 |
| stable_deref_trait | 1.2.1 | MIT OR Apache-2.0 |
| static_assertions | 1.1.0 | MIT OR Apache-2.0 |
| strum | 0.26.3 | MIT |
| strum_macros | 0.26.4 | MIT |
| subtle | 2.6.1 | BSD-3-Clause |
| syn | 2.0.119 | MIT OR Apache-2.0 |
| syn | 3.0.10 | MIT OR Apache-2.0 |
| synstructure | 0.14.0 | MIT |
| termcolor | 1.4.1 | Unlicense OR MIT |
| thiserror | 1.0.69 | MIT OR Apache-2.0 |
| thiserror | 2.0.21 | MIT OR Apache-2.0 |
| thiserror-impl | 1.0.69 | MIT OR Apache-2.0 |
| thiserror-impl | 2.0.21 | MIT OR Apache-2.0 |
| tiff | 0.11.3 | MIT |
| tinystr | 0.8.5 | Unicode-3.0 |
| tracing | 0.1.44 | MIT |
| tracing-core | 0.1.36 | MIT |
| ttf-parser | 0.25.1 | MIT OR Apache-2.0 |
| type-map | 0.5.1 | MIT/Apache-2.0 |
| typenum | 1.20.1 | MIT OR Apache-2.0 |
| unicode-ident | 1.0.27 | (MIT OR Apache-2.0) AND Unicode-3.0 |
| unicode-width | 0.1.14 | MIT OR Apache-2.0 |
| unicode-xid | 0.2.6 | MIT OR Apache-2.0 |
| untrusted | 0.9.0 | ISC |
| ureq | 2.12.1 | MIT OR Apache-2.0 |
| url | 2.5.9 | MIT OR Apache-2.0 |
| utf8_iter | 1.1.0 | Apache-2.0 OR MIT |
| utf_types | 1.0.0 | Apache-2.0 OR MIT |
| version_check | 0.9.5 | MIT/Apache-2.0 |
| wayland-backend | 0.3.17 | MIT |
| wayland-client | 0.31.15 | MIT |
| wayland-csd-frame | 0.3.0 | MIT |
| wayland-cursor | 0.31.14 | MIT |
| wayland-protocols | 0.32.13 | MIT |
| wayland-protocols-experimental | 20250721.0.1 | MIT |
| wayland-protocols-misc | 0.3.12 | MIT |
| wayland-protocols-plasma | 0.3.12 | MIT |
| wayland-protocols-wlr | 0.3.12 | MIT |
| wayland-scanner | 0.31.11 | MIT |
| wayland-sys | 0.31.11 | MIT |
| web-time | 1.1.0 | MIT OR Apache-2.0 |
| webbrowser | 1.2.8 | MIT OR Apache-2.0 |
| webpki-roots | 0.26.11 | CDLA-Permissive-2.0 |
| webpki-roots | 1.0.12 | CDLA-Permissive-2.0 |
| weezl | 0.1.12 | MIT OR Apache-2.0 |
| wgpu | 24.0.5 | MIT OR Apache-2.0 |
| wgpu-core | 24.0.5 | MIT OR Apache-2.0 |
| wgpu-hal | 24.0.4 | MIT OR Apache-2.0 |
| wgpu-types | 24.0.0 | MIT OR Apache-2.0 |
| winit | 0.30.13 | Apache-2.0 |
| writeable | 0.6.4 | Unicode-3.0 |
| x11-dl | 2.21.0 | MIT |
| x11rb | 0.13.2 | MIT OR Apache-2.0 |
| x11rb-protocol | 0.13.2 | MIT OR Apache-2.0 |
| xcursor | 0.3.11 | MIT |
| xkbcommon-dl | 0.4.2 | MIT |
| xkeysym | 0.2.1 | MIT OR Apache-2.0 OR Zlib |
| xml-rs | 0.8.29 | MIT |
| yoke | 0.8.4 | Unicode-3.0 |
| yoke-derive | 0.8.4 | Unicode-3.0 |
| zerocopy | 0.8.66 | BSD-2-Clause OR Apache-2.0 OR MIT |
| zerocopy-derive | 0.8.66 | BSD-2-Clause OR Apache-2.0 OR MIT |
| zerofrom | 0.1.8 | Unicode-3.0 |
| zerofrom-derive | 0.1.8 | Unicode-3.0 |
| zeroize | 1.9.2 | Apache-2.0 OR MIT |
| zerotrie | 0.2.5 | Unicode-3.0 |
| zerovec | 0.11.9 | Unicode-3.0 |
| zerovec-derive | 0.11.7 | Unicode-3.0 |
| zip | 2.6.1 | MIT |
| zlib-rs | 0.6.9 | Zlib |
| zmij | 1.0.23 | MIT |
| zopfli | 0.8.4 | Apache-2.0 |
| zune-core | 0.5.4 | MIT OR Apache-2.0 OR Zlib |
| zune-jpeg | 0.5.15 | MIT OR Apache-2.0 OR Zlib |

## Not packed, used to build it

Rust 1.90.0 (rustup), zig 0.14.1 (as the linker for glibc 2.28), cargo-zigbuild 0.24.1, appimagetool 1.9.1 ([AppImage/appimagetool](https://github.com/AppImage/appimagetool), MIT). `build.sh` names each with its checksum. `tools/render-art.ps1` uses Windows' own WPF to draw the backdrop and the symbol.

## Not packed, fetched only by a confirmed setup step

"Set up the environment" can fetch these from their projects' own release pages, at the versions pinned in `victory-proton` and checked against the SHA-256 GitHub names for each file. They are not part of this program and keep their own licences: umu-launcher 1.4.4 ([Open-Wine-Components/umu-launcher](https://github.com/Open-Wine-Components/umu-launcher), GPL-3.0), GE-Proton11-16 ([GloriousEggroll/proton-ge-custom](https://github.com/GloriousEggroll/proton-ge-custom), the licences of Proton, Wine and its other parts, listed in the release), and from DirectXShaderCompiler v1.9.2609 ([microsoft/DirectXShaderCompiler](https://github.com/microsoft/DirectXShaderCompiler)) only `dxcompiler.dll` with its `LICENSE-LLVM.txt` (LLVM Release License, University of Illinois/NCSA); its `dxil.dll` comes under Microsoft's own licence terms (`LICENSE-MS.txt`: use "solely for use on Windows") and is not taken. On Arch and its kin umu-launcher comes from the distribution's own repository through pacman.

## Not packed, fetched only when asked in the Mods tab

VISF by fxceless ([fxceless/VISF](https://github.com/fxceless/VISF), GPL-3.0-or-later): `app/src/visf.rs` fetches its pinned release (v0.1.10-wip) from the author's own release page only after a question on age and consent is answered with yes, and takes it only if the archive and the DLL in it have the SHA-256 written there. Nothing of it is part of this program.

## Not packed, fetched only when asked in the radio's settings

For the spoken DJ, `app/src/voiceget.rs` fetches Piper and its voices on the user's own PC, from their own sources, only after a question naming the sources, licences, sizes and the folder is answered with yes; each file is taken only if its size and SHA-256 are the ones written there. Nothing of it is part of this program or its releases.

- Piper by Michael Hansen ([rhasspy/piper](https://github.com/rhasspy/piper)), release 2023.11.14-2, `piper_windows_amd64.zip`: MIT; it holds espeak-ng (GPL-3.0-or-later) and ONNX Runtime (MIT). Their licence texts are fetched beside it.
- `de_DE-mls-medium` from [rhasspy/piper-voices](https://huggingface.co/rhasspy/piper-voices) (v1.0.0, commit `375a0fe641dea077c2a47b4e9a056d6da521eed3`): CC BY 4.0, trained by the Piper project on Multilingual LibriSpeech by Vineel Pratap, Qiantong Xu, Anuroop Sriram, Gabriel Synnaeve and Ronan Collobert ([openslr.org/94](https://www.openslr.org/94/), CC BY 4.0).
- `en_US-norman-medium` from the same list: public domain, trained by Bryce Beattie on LibriVox recordings.

The Thorsten-Voice voices are not offered: their model cards name a fine-tuning from voices whose data sets are research-only or non-commercial.

## Work of others this follows

| Here | Follows |
| --- | --- |
| The whole look and behaviour of the window, the save folder's shape check and fix (`app/src/saves.rs`), the plan of settings (`app/src/plan.rs`), every text that is the same in both | the Windows VIctory Launcher (`launcher.ps1`, `launcher-saves.ps1`), the same project, GPL-3.0-or-later |
| The backdrop and the symbol (`assets/backdrop.png`, `assets/victory-launcher.png`) | drawn by `tools/render-art.ps1` with the Windows launcher's own drawing code (`Build-Scene`, `Get-Symbol`): no picture of anyone's |
| What `victory-proton` checks and says about Proton: the `umu-run` call with `GAMEID` and `PROTONPATH`, Wine's built-in `d3dcompiler_47` and why, the shader compiler crash with proton-cachyos 11.0-20261015, vkd3d-proton 3.2.0's overflowing stacks, `VK_NV_raw_access_chains`, where the program's logs lie in the prefix | `docs/linux-proton.md` of the fork VIctory-NVIDIA (trustno1-coder), GPL-3.0-or-later |
| The open-file limit of 65536 and `vm.max_map_count` of 262144 / 1048576 as the thresholds said; Linux paths as `Z:\…` for `VICTORY_DATA_DIR`, `VICTORY_CACHE_DIR` and the title | `env.sh`, `run.sh` and `tools/doctor.sh` of VIctory-xmem (lobomfz) and VIctory-xmem-nvidia (jforman96), GPL-3.0 |
| Proton's prefix made by `proton run`, the title then on that Proton's own wine with `d3d12,d3d12core,dxgi=n` | `linux/play.sh` of vicetay's fork, GPL-3.0-or-later |
| That the winetricks `d3dcompiler_47` (6.3.9600) is too old (`X3506 … cs_5_1`) and a 64-bit 10.0.x copy beside `victory.exe` is needed; that UMU-Proton crashed for one fork | `docs/linux/README.md` of KLBF Lab (PastiiJay), GPL-3.0-or-later |
| The card maker's defaults (`VKD3D_CONFIG=no_descriptor_heap`, `nvngx_update.exe=d`), the shader cache's size under 4 GiB, the memory figures and the memory cap through a systemd scope, the note on comparing builds on the second run | the README of LINUX-NVIDIA-VI (kc01-8), GPL-3.0-or-later: written anew here |
| The order in which a Proton is taken (FSR 4 first on AMD, Proton Experimental, GE-Proton from 11-16 on, stable Proton, the rest), the Protons that crash on RADV (GE-Proton 11 before 11-16, proton-cachyos 11.0 before 20261120) and how RADV is told from AMDVLK, `PROTON_FORCE_NVAPI`, the `*_FILTER_DEVICE_NAME` variables, `AMD_VULKAN_ICD=RADV`, `PROTON_FSR4_UPGRADE`, the glass shader on RADV, `pipeline_library_app_cache`, the DirectStorage workers and staging buffer, `PRESSURE_VESSEL_FILESYSTEMS_RW`, keeping the screen awake (session inhibitor, else `xset` put back afterwards), the checksum of the 2013 `d3dcompiler_47.dll` | `linux/common.sh`, `linux/run.sh` and `linux/setup.sh` of larp's Linux release 1.2.6-rc.2 (gamingwithhomie), GPL-3.0: adapted into `victory-proton` |
| The hooking DLL in the game's folder (a tester's lost third of the frame rate) | other forks' notes |
| The setup's facts: ntsync from kernel 6.14 and its use by Proton 11, `vm.max_map_count` 1048576 as several distributions now set it, the GE-Proton release that carries the Wine server's memory-view fix (from 11-15), the umu-launcher packages per distribution | the projects' own release notes and pages (umu-launcher, proton-ge-custom, the kernel, Wine's bug tracker, the distributions' announcements) |
| Building against an old glibc and checking the program's glibc needs; leaving the window's libraries to the system; keeping the AppImage's own variables away from what it starts | the CI and changelog of [VILauncher](https://github.com/dazacode/vilauncher) (dazacode), GPL-3.0-or-later: ideas, written anew here |

These are written anew in this project; no file of those projects is copied into it.
