#!/usr/bin/env bash
# Pictures of every tab, German and English, from the built AppImage (or another program given),
# with a data folder of sample content of its own: a stand-in game folder and fork (a few bytes
# that look like a Windows program and name the switches), saves of several shapes, a history.
# Nothing of the real data folder is read or written, and nothing is started.
#   tests/shots.sh <AppImage or victory-launcher> <folder for the pictures>
set -u
prog=$(realpath "$1"); out=$(realpath -m "$2")
mkdir -p "$out"
w=$(mktemp -d)
trap 'rm -rf "$w"' EXIT
export XDG_DATA_HOME="$w/share" APPIMAGE_EXTRACT_AND_RUN=1
# (The drivers' caches of a sample home, the game looked for in the sample folders only.)
export XDG_CACHE_HOME="$w/cache" VICTORY_LAUNCHER_FIND_ROOTS="$w/Games"
unset __GL_SHADER_DISK_CACHE_PATH MESA_SHADER_CACHE_DIR
d="$XDG_DATA_HOME/victory-launcher"
mkdir -p "$d"
# (Sparse files: sizes for the pictures, next to no room on the disk.)
mkdir -p "$w/cache/nvidia/GLCache/0a1b2c" "$w/cache/mesa_shader_cache" "$d/cache/owner-VIctory-Example/shaders" "$d/cache/owner-VIctory-Example/pipelines" \
  "$d/shadercache/owner-VIctory-Example/vkd3d" "$d/shadercache/owner-VIctory-Example/nvidia"
truncate -s 11G "$w/cache/nvidia/GLCache/0a1b2c/cache.bin"; truncate -s 300M "$w/cache/mesa_shader_cache/index"
truncate -s 3G "$d/cache/owner-VIctory-Example/shaders/shaders.bin"; truncate -s 900M "$d/cache/owner-VIctory-Example/pipelines/pipelines.bin"
truncate -s 700M "$d/shadercache/owner-VIctory-Example/vkd3d/vkd3d-proton.cache"; truncate -s 1500M "$d/shadercache/owner-VIctory-Example/nvidia/GLCache.bin"
make_pe() {
  local f=$1; shift
  { printf 'MZ'; head -c 58 /dev/zero; printf '\x40\x00\x00\x00PE\x00\x00\x64\x86'; head -c 200 /dev/zero
    for s in "$@"; do printf '%s\0' "$s"; done; } >"$f"
}
game="$w/Games/Example Game"; fork="$d/forks/owner-VIctory-Example-release"
mkdir -p "$game" "$fork"
printf 'MZ' >"$game/title.exe"; printf 'MZ' >"$game/game_scarlett_master.exe"; printf 'RPF8' >"$game/appdata0.rpf"
printf '<Game><Identity Name="Example.Game" Version="1.0.2.1"/><ShellVisuals DefaultDisplayName="Example Game"/><TitleId>1A2B3C4D</TitleId><ExecutableList><Executable Name="title.exe"/></ExecutableList></Game>' >"$game/MicrosoftGame.config"
make_pe "$fork/victory.exe" VICTORY_OUTPUT VICTORY_RENDER_SCALE VICTORY_UPSCALER VICTORY_FRAME_INTERVAL_MS VICTORY_WINDOW_MAX VICTORY_PANEL \
  VICTORY_AMBIENT VICTORY_AMBIENT_AIR VICTORY_BVH_BUILDER VICTORY_SKIP_INTRO VICTORY_DATA_DIR VICTORY_CACHE_DIR NAME=VALUE d3dcompiler_47
# (A start script of the kind some forks have, with a setting that cannot be worked out here.)
mkdir -p "$fork/scripts"
cat >"$fork/scripts/play.ps1" <<'EOF'
param([Parameter(Mandatory)][string]$Exe, [switch]$Safe, [switch]$RayTracing, [switch]$Prepare, [hashtable]$More = @{})
$cores = [Environment]::ProcessorCount
$settings = @{
    VICTORY_PANEL = '1'; VICTORY_AMBIENT = '0.8'
    VICTORY_TEXTURE_NO_WAIT = '1'
}
if ($Safe) { $settings.VICTORY_UNDER_WIDE = '0' } else { $settings.VICTORY_THIN = '1' }
if ($RayTracing) { $settings.VICTORY_BVH_BUILDER = '1' }
if ($cores -ge 16) { $settings.VICTORY_LAND_THREADS = '6' }
if ($env:EXAMPLE_TUNING) { $settings.VICTORY_EXAMPLE = $env:EXAMPLE_TUNING }
foreach ($k in $More.Keys) { $settings[$k] = $More[$k] }
if ($Prepare) { & $victory shaders (Split-Path -Parent $Exe) }
& $victory run $Exe --execute
EOF
# (What an earlier setup did, for the picture of "What the setup did".)
mkdir -p "$d/setup" "$d/tools/protons/GE-Proton11-16-x86_64"
printf '%s\n' "2026-12-01 20:10:02 added $d/tools/protons/GE-Proton11-16-x86_64" \
  "2026-12-01 20:11:40 system max-map revert: rm /etc/sysctl.d/80-victory-launcher.conf" \
  "2026-12-01 20:11:40 system max-map revert: sysctl -w vm.max_map_count=65530" >"$d/setup/setup.log"
cat >"$d/launcher.json" <<EOF
{
  "exe": "$game/title.exe",
  "runtime": "$fork",
  "profile": "x4k",
  "save": "Save 1",
  "forks": {
    "owner/VIctory-Example": { "name": "VIctory-Example", "repo": "owner/VIctory-Example", "dir": "$fork", "release": "v2026.11.30.03", "samples": 1260, "mean": 23.4, "seconds": 8880 },
    "owner/Other-Fork": { "name": "Other-Fork", "repo": "owner/Other-Fork" }
  }
}
EOF
u=0009000000000001; c="Slot~0123456789ABCDEF/v1"
for p in "Save 1/1A2B3C4D/saves/$u/default/$c" "From Windows/From Windows/1A2B3C4D/saves/$u/default/$c" "Old copy/$u/default/$c"; do
  mkdir -p "$d/saves/$p"; printf 'save' >"$d/saves/$p/0"
done
# (A save slot as the game writes its header: "ASAV", the time, the mission, the story's percent.)
le32() { local h; h=$(printf '%08x' "$1"); printf '%b' "\\x${h:6:2}\\x${h:4:2}\\x${h:2:2}\\x${h:0:2}"; }
slot() { # file, title, Unix time, percent as the f32's hex, autosave (15) or not (0)
  local t; t=$(printf '%s' "$2" | iconv -f UTF-8 -t UTF-16LE | od -An -v -tx1 | tr -s ' \n' ' ')
  mkdir -p "$(dirname "$1")"
  { printf 'ASAV'; head -c 28 /dev/zero; le32 "$3"; head -c 4 /dev/zero
    for b in $t; do printf '%b' "\\x$b"; done; head -c $((0x130 - ${#2} * 2)) /dev/zero
    le32 "$4"; le32 "$5"; head -c 64 /dev/zero; } >"$1"
}
slot "$d/saves/Save 1/1A2B3C4D/saves/$u/default/SARC0015~0123456789ABCDEF/v3/0" "Company Cars" 1764158400 $((0x428C999A)) 15
slot "$d/saves/Save 1/1A2B3C4D/saves/$u/default/SARC0001~0123456789ABCDEF/v1/0" "Pier Pressure" 1763900000 $((0x42200000)) 0
mkdir -p "$d/prefixes/owner-VIctory-Example/umu/drive_c/users/steamuser/AppData/Local/victory/data/1A2B3C4D/saves/$u/default/$c"
printf 'save' >"$d/prefixes/owner-VIctory-Example/umu/drive_c/users/steamuser/AppData/Local/victory/data/1A2B3C4D/saves/$u/default/$c/0"
cat >"$d/history.json" <<'EOF'
[
  { "at": "2026-11-30 18:02:11", "kind": "fork", "key": "hForkAdd", "values": ["owner/VIctory-Example"] },
  { "at": "2026-11-30 18:04:40", "kind": "fork", "key": "hInstalled", "values": ["VIctory-Example", "v2026.11.30.03", "3f5c…"] },
  { "at": "2026-11-30 19:41:05", "kind": "session", "key": "histSession", "values": ["VIctory-Example", "5520", "23.9", "5400", "0", "", "24.1", "17.2", "11.0", "1A2B3C4D", "Save 1", "24.6", "owner/VIctory-Example"] },
  { "at": "2026-11-30 21:10:33", "kind": "session", "key": "histSession", "values": ["VIctory-Example", "3360", "22.6", "3300", "5", "causeCompiler", "22.9", "15.8", "9.4", "1A2B3C4D", "Save 1", "23.1", "owner/VIctory-Example", "18.2", "41", "count", "3", "17", "v2026.11.30.03", "x4k|3840x2160|||33.3||rt|false|||", "Series X  ·  3840×2160  ·  ray tracing on", ""] },
  { "at": "2026-12-01 09:12:00", "kind": "save", "key": "hSaveFix", "values": ["Save 1", "inner/1A2B3C4D → 1A2B3C4D"] },
  { "at": "2026-12-01 22:05:10", "kind": "session", "key": "histSession", "values": ["Other-Fork", "2400", "26.0", "2350", "ended", "", "26.4", "19.0", "12.0", "1A2B3C4D", "Save 1", "26.2", "owner/Other-Fork", "21.5", "12", "least", "0", "4", "v1.4.0", "x4k|3840x2160|||33.3||rt|false|||", "Series X  ·  3840×2160  ·  ray tracing on", ""] },
  { "at": "2026-12-02 20:41:00", "kind": "session", "key": "histSession", "values": ["VIctory-Example", "4210", "24.3", "4150", "ended", "", "24.8", "17.9", "10.1", "1A2B3C4D", "Save 1", "25.0", "owner/VIctory-Example", "20.4", "9", "count", "0", "6", "v2026.11.30.03", "x4k|3840x2160|||33.3||rt|false|||", "Series X  ·  3840×2160  ·  ray tracing on", ""] }
]
EOF
n=0
# (SHOTS_LANGS="de" or "en" takes the pictures of one language only.)
for lang in ${SHOTS_LANGS:-de en}; do
  for tab in guide play forks saves pc history; do
    extra=""
    [ "$tab" = play ] && extra=",check=1"
    [ "$tab" = forks ] && extra=",pick=owner/VIctory-Example"
    [ "$tab" = saves ] && extra=",save=From Windows"
    if timeout 90 "$prog" --shot "$out/$tab.$lang.png" --poke "tab=$tab,language=$lang$extra" >/dev/null 2>"$w/err.txt"; then
      n=$((n + 1)); echo "  $tab.$lang.png"
    else
      echo "  $tab.$lang.png: no picture ($(tail -n 3 "$w/err.txt" | tr '\n' ' '))"
    fi
  done
  # The parts of PLAY.
  for sub in picture settings controls preparation advanced; do
    if timeout 90 "$prog" --shot "$out/play-$sub.$lang.png" --poke "tab=play,language=$lang,sub=$sub,check=1" >/dev/null 2>"$w/err.txt"; then
      n=$((n + 1)); echo "  play-$sub.$lang.png"
    else
      echo "  play-$sub.$lang.png: no picture ($(tail -n 3 "$w/err.txt" | tr '\n' ' '))"
    fi
  done
  # The dialogs: the setup's plan, what the setup did, the scripts' list, the question before a
  # start without d3dcompiler_47.dll, and the choice of two cards (with example cards).
  # The bindings of CONTROLS: a changed one, the controller in both signs, the capture, a clash.
  for shot in "setup:setup=open" "setup-ticked:setup=ticked" "setup-undo:setup=undo" "scripts:scripts=open" "d3dc:ask=d3dc" "cards:sub=preparation,cards=sample" \
              "controls-changed:sub=controls,bind=jump:G" "controls-ps:sub=controls,ctlview=ps,bind=rt:lb" "controls-xbox:sub=controls,ctlview=xbox" \
              "controls-capture:sub=controls,capture=jump" "controls-clash:sub=controls,clash=jump:W" "controls-clash-pad:sub=controls,ctlview=xbox,clash=a:rb"; do
    name=${shot%%:*}
    if timeout 90 "$prog" --shot "$out/$name.$lang.png" --poke "tab=play,language=$lang,${shot#*:}" >/dev/null 2>"$w/err.txt"; then
      n=$((n + 1)); echo "  $name.$lang.png"
    else
      echo "  $name.$lang.png: no picture ($(tail -n 3 "$w/err.txt" | tr '\n' ' '))"
    fi
  done
  # SETTINGS with a save after the prologue beside the fork's program ("Skip prologue" can be chosen).
  tp="$fork/saves-template/after-prologue/7952987A/saves/$u/00000000-0000-0000-0000-00007952987a/SARC0000~f3a9b4e1a0576c96/v1"
  slot "$tp/0" "Prologue end" 1764000000 $((0x40600000)) 0
  printf 'data' >"$tp/1"
  { for s in SARC0000 SARC0000 "Save Game Data" "Save Game Header"; do le32 "${#s}"; printf '%s' "$s"; done; } >"$tp/manifest"
  if timeout 90 "$prog" --shot "$out/settings-prologue.$lang.png" --poke "tab=play,language=$lang,sub=picture,check=1" >/dev/null 2>"$w/err.txt"; then
    n=$((n + 1)); echo "  settings-prologue.$lang.png"
  else
    echo "  settings-prologue.$lang.png: no picture ($(tail -n 3 "$w/err.txt" | tr '\n' ' '))"
  fi
  rm -rf "$fork/saves-template"
  # The MODS tab and the PortWatch lists: a stand-in Palmline package with a mods folder of its own
  # (a data folder of its own too; the list is read from the folder, nothing is started).
  pk="$w/Palmline-Example"; m="$pk/mods"
  mkdir -p "$pk/bin" "$m/hello/src" "$m/closed-tool" "$m/.disabled/old-one"
  make_pe "$pk/bin/palmline.exe" PALMLINE_PANEL
  printf '[mod]\nid = "hello"\nname = "Hello"\nversion = "1.0.0"\nauthors = ["Example"]\nlicense = "MIT"\nsource = "https://example.org/hello"\nkind = "sdk"\nentry = "hello.dll"\nabi = 1\n[actions]\nwave = "Wave"\n' >"$m/hello/mod.toml"
  printf 'print("hello")\n' >"$m/hello/src/hello.lua"; printf 'MZ' >"$m/hello/hello.dll"
  printf '[mod]\nid = "closed-tool"\nname = "Closed tool"\nversion = "0.3.0"\nlicense = "Proprietary"\nkind = "native"\nentry = "tool.dll"\nabi = 1\n' >"$m/closed-tool/mod.toml"
  printf 'MZ' >"$m/closed-tool/tool.dll"
  printf '[mod]\nid = "old-one"\nname = "Old one"\nversion = "0.1.0"\nkind = "script"\nentry = "a.lua"\nabi = 1\n' >"$m/.disabled/old-one/mod.toml"
  printf 'MZ-overlay' >"$m/fps-overlay.dll"
  printf '[[quarantined]]\nid = "crashy"\nsha256 = "00"\nreason = "crashed twice"\n' >"$m/quarantine.toml"
  mkdir -p "$m/crashy"; printf '[mod]\nid = "crashy"\nname = "Crashy"\nversion = "2.0.0"\nkind = "script"\nentry = "c.lua"\nabi = 1\n' >"$m/crashy/mod.toml"
  d2="$w/share2/victory-launcher"; mkdir -p "$d2"
  printf '{ "runtime": "%s", "profile": "x4k" }\n' "$pk" >"$d2/launcher.json"
  for shot in "mods:tab=mods" "mods-keys:tab=mods,mods=keys" "mods-once:tab=mods,mods=once" "lab:tab=forks,lab=sample"; do
    name=${shot%%:*}
    if XDG_DATA_HOME="$w/share2" timeout 90 "$prog" --shot "$out/$name.$lang.png" --poke "language=$lang,${shot#*:}" >/dev/null 2>"$w/err.txt"; then
      n=$((n + 1)); echo "  $name.$lang.png"
    else
      echo "  $name.$lang.png: no picture ($(tail -n 3 "$w/err.txt" | tr '\n' ' '))"
    fi
  done
  # The search (the box, and a hit lit up where it is), the caches at the end of the PC check,
  # the magnifier's question for a second copy of the game.
  copy2="$w/Games/Second copy"
  mkdir -p "$copy2"; cp "$game/title.exe" "$game/game_scarlett_master.exe" "$game/appdata0.rpf" "$game/MicrosoftGame.config" "$copy2/"
  for shot in "summary:tab=play,summary=last" "history-summary:tab=history,summary=3" "search:tab=play,findbox=shader" "search-hit:tab=play,find=prepare first" "caches:rtcache=end" "findgame:tab=play,sub=advanced,findgame=ask"; do
    name=${shot%%:*}
    if timeout 90 "$prog" --shot "$out/$name.$lang.png" --poke "language=$lang,${shot#*:}" >/dev/null 2>"$w/err.txt"; then
      n=$((n + 1)); echo "  $name.$lang.png"
    else
      echo "  $name.$lang.png: no picture ($(tail -n 3 "$w/err.txt" | tr '\n' ' '))"
    fi
  done
  rm -rf "$copy2"
  # The clean-up of the game folder: a folder with every file of the checksum list (sparse, of
  # the listed sizes) and a few that do not belong, a data folder of its own.
  full="$w/Full Game"
  if [ ! -d "$full" ]; then
    tr -d '\r' <"$(dirname "$0")/../assets/checksums/xbox-1.0.2.1.txt" | grep -v '^#' | while read -r _ size path; do
      [ -n "$path" ] || continue
      mkdir -p "$full/$(dirname "$path")"; truncate -s "$size" "$full/$path"
    done
    mkdir -p "$full/mods" "$full/screenshots"
    printf 'MZ' >"$full/dxgi.dll"; printf '[GENERAL]\n' >"$full/ReShade.ini"
    truncate -s 2M "$full/mods/old-trainer.asi"; truncate -s 5M "$full/screenshots/shot-0001.png"
  fi
  d3="$w/share3/victory-launcher"; mkdir -p "$d3"
  printf '{ "exe": "%s", "runtime": "%s", "profile": "x4k" }\n' "$full/title.exe" "$fork" >"$d3/launcher.json"
  for shot in "clean:tab=play,sub=preparation,clean=ask" "clean-delete:tab=play,sub=preparation,clean=delete"; do
    name=${shot%%:*}
    if XDG_DATA_HOME="$w/share3" timeout 90 "$prog" --shot "$out/$name.$lang.png" --poke "language=$lang,${shot#*:}" >/dev/null 2>"$w/err.txt"; then
      n=$((n + 1)); echo "  $name.$lang.png"
    else
      echo "  $name.$lang.png: no picture ($(tail -n 3 "$w/err.txt" | tr '\n' ' '))"
    fi
  done
  # (Folders that are not the game's: Palmline's own package, its program as the title, a folder
  # with other things in it; each looked at as a start, a choice and the game's field would.)
  pp="$w/Games/Palmline"; mkdir -p "$pp/shader-replace" "$pp/D3D12"; make_pe "$pp/palmline.exe" PALMLINE_PANEL
  printf 'x' >"$pp/README.txt"; printf 'x' >"$pp/NOTICE.md"
  nest="$w/Games/Downloads"; mkdir -p "$nest/Palmline" "$nest/Other tool"; printf 'x' >"$nest/notes.txt"
  for g in "runtime:$pp/palmline.exe" "package:$pp" "nested:$nest"; do
    gn=${g%%:*}; gd="$w/share-$gn/victory-launcher"; mkdir -p "$gd"
    printf '{ "exe": "%s", "runtime": "%s", "profile": "x4k" }\n' "${g#*:}" "$fork" >"$gd/launcher.json"
  done
  for shot in "gamefolder-runtime:runtime:tab=play,gamefolder=ask" "gamefolder-package:package:tab=play,sub=advanced" "gamefolder-chosen:nested:tab=play,sub=advanced,gamefolder=chosen" \
              "gamefolder-noshaders:runtime:tab=play,gamefolder=noshaders"; do
    name=${shot%%:*}; rest=${shot#*:}; gn=${rest%%:*}
    if XDG_DATA_HOME="$w/share-$gn" timeout 90 "$prog" --shot "$out/$name.$lang.png" --poke "language=$lang,${rest#*:}" >/dev/null 2>"$w/err.txt"; then
      n=$((n + 1)); echo "  $name.$lang.png"
    else
      echo "  $name.$lang.png: no picture ($(tail -n 3 "$w/err.txt" | tr '\n' ' '))"
    fi
  done
done
echo "$n pictures in $out"
