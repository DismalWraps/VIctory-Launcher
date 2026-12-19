#!/usr/bin/env bash
# Tests of victory-proton with stand-in programs: a fake umu-run, wine and Proton that print
# what they were given, a fake victory.exe (a few bytes that look like a 64-bit Windows program
# and name the switches), a fake game folder, and saves' folders of every shape.
# Nothing of the real computer is used: HOME and XDG_DATA_HOME point into a folder of its own.
#   tests/run-tests.sh [path to victory-proton]
set -u
here=$(cd "$(dirname "$0")" && pwd)
layer=$(realpath "${1:-$here/../proton/victory-proton}")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export HOME="$work/home" XDG_DATA_HOME="$work/home/.local/share" LANG=C LC_ALL=C
unset PROTONPATH WINEPREFIX VK_DRIVER_FILES VK_ICD_FILENAMES AMD_VULKAN_ICD PRESSURE_VESSEL_FILESYSTEMS_RW
# (No display, desktop or Vulkan driver of the computer's: the screen is kept awake only where a
# test asks for it, and the Protons and drivers are only the stand-ins'.)
unset DISPLAY WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE GAMESCOPE_WAYLAND_DISPLAY VICTORY_PROTON_KEEP_AWAKE VICTORY_PROTON_KEEP_AWAKE_XSET LARP_LINUX_INHIBIT_IDLE PALMLINE_LINUX_INHIBIT_IDLE
export VICTORY_PROTON_SYSTEM_TOOLS='' VICTORY_PROTON_ICD_DIRS=''
mkdir -p "$HOME" "$XDG_DATA_HOME"
pass=0; failed=0
ok() { pass=$((pass + 1)); printf '  ok    %s\n' "$1"; }
bad() { failed=$((failed + 1)); printf '  FAIL  %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/        | /' | head -n 40; }
has() { if grep -q -F -- "$2" <<<"$1"; then ok "$3"; else bad "$3 (wanted: $2)" "$1"; fi; }
hasnt() { if grep -q -F -- "$2" <<<"$1"; then bad "$3 (not wanted: $2)" "$1"; else ok "$3"; fi; }
same() { if [ "$1" = "$2" ]; then ok "$3"; else bad "$3 (wanted \"$2\", got \"$1\")"; fi; }

# ---- Stand-ins ----
# A file that looks like a Windows program: MZ, the offset of its PE header, the header with the
# machine (64 86 = x86-64), and texts the real program would have in it.
make_pe() {
  local f=$1 machine=$2; shift 2
  { printf 'MZ'; head -c 58 /dev/zero; printf '\x40\x00\x00\x00'; printf 'PE\x00\x00'; printf '%b' "$machine"; head -c 200 /dev/zero
    for s in "$@"; do printf '%s\0' "$s"; done; } >"$f"
}
utf16() { printf '%s' "$1" | iconv -f UTF-8 -t UTF-16LE; }
bin="$work/bin"; mkdir -p "$bin"
fake_runner() {
  cat >"$1" <<'EOF'
#!/usr/bin/env bash
echo "FAKE $(basename "$0") $*"
for v in WINEPREFIX PROTONPATH GAMEID UMU_RUNTIME_UPDATE WINEDLLOVERRIDES WINEARCH STEAM_COMPAT_DATA_PATH; do echo "ENV $v=${!v-<unset>}"; done
env | grep '^VICTORY_' | sort | sed 's/^/ENV /'
echo "LIMIT $(ulimit -Sn)"
# (As Windows' cmd with a batch file: the program's lines go to the file the batch file names,
# and none to this runner's own output, as under umu-run, where they did not come back.)
if [ "${1:-}" = cmd ] && [ "${2:-}" = /c ]; then
  bat=${3#Z:}; bat=${bat//\\//}
  target=$(grep -o '1>"[^"]*"' "$bat" | head -n 1 | sed 's/^1>"//; s/"$//; s/^Z://; s/\\/\//g')
  { echo "FAKE PROGRAM on stdout"; echo "FAKE PROGRAM on stderr"; echo "2026-12-01T12:00:00Z INFO frame: 26.5 fps, 40.0 ms/frame"; } >"$target"
  code=$(grep -o '^>"[^"]*"' "$bat" | head -n 1 | sed 's/^>"//; s/"$//; s/^Z://; s/\\/\//g')
  if [ -n "${FAKE_EARLY:-}" ]; then
    # (As Proton's steam.exe did in a test: back at once with 0, the program going on; its
    # code written by the batch file when it ends.)
    nohup bash -c 'sleep "$1"; printf "FAKE LATE LINE\n" >>"$2"; printf "%s\r\n" "$3" >"$4"' victory.exe "$FAKE_EARLY" "$target" "${FAKE_CODE:-7}" "$code" >/dev/null 2>&1 &
    exit 0
  fi
fi
if [ -n "${FAKE_SLEEP:-}" ]; then trap 'echo FAKE-GOT-TERM; exit 143' TERM; sleep "$FAKE_SLEEP" & wait; fi
if [ "${1:-}" = run ] && [ -n "${STEAM_COMPAT_DATA_PATH:-}" ]; then mkdir -p "$STEAM_COMPAT_DATA_PATH/pfx"; printf 'WINE REGISTRY Version 2\n#arch=win64\n' >"$STEAM_COMPAT_DATA_PATH/pfx/system.reg"; fi
exit "${FAKE_EXIT:-0}"
EOF
  chmod +x "$1"
}
fake_runner "$bin/umu-run"
wbin="$work/winebin"; mkdir -p "$wbin"; fake_runner "$wbin/wine"
proton="$HOME/.local/share/Steam/steamapps/common/Proton - Experimental"
mkdir -p "$proton/files/bin" "$proton/files/lib/wine/vkd3d-proton/x86_64-windows"
fake_runner "$proton/proton"; fake_runner "$proton/files/bin/wine"; fake_runner "$proton/files/bin/wineserver"
printf '1764000000 proton-11.0-20261123b\n' >"$proton/version"
make_pe "$proton/files/lib/wine/vkd3d-proton/x86_64-windows/d3d12.dll" '\x64\x86' vkd3d-proton
# (vkd3d-proton keeps its version as a text just before its build line.)
make_pe "$proton/files/lib/wine/vkd3d-proton/x86_64-windows/d3d12core.dll" '\x64\x86' 'Skipped adapter' 3.2.0 'vkd3d-proton - applicationVersion: %d.%d.%d.' 'vkd3d-proton - build: %015llx+ (%s).'
ge="$HOME/.local/share/Steam/compatibilitytools.d/GE-Proton11-14"
mkdir -p "$ge/files/bin"; fake_runner "$ge/proton"; printf 'GE-Proton11-14\n' >"$ge/version"
mkdir -p "$XDG_DATA_HOME/umu/steamrt3"; : >"$XDG_DATA_HOME/umu/steamrt3/marker"

fork_a="$work/forks/fork a"; fork_b="$work/forks/other/fork a"
mkdir -p "$fork_a" "$fork_b"
make_pe "$fork_a/victory.exe" '\x64\x86' VICTORY_OUTPUT NAME=VALUE d3dcompiler_47 VICTORY_DXC VICTORY_DATA_DIR VICTORY_CACHE_DIR
make_pe "$fork_b/victory.exe" '\x64\x86' VICTORY_OUTPUT
make_pe "$work/forks/old.exe" '\x4c\x01'
printf 'not a program\n' >"$work/forks/text.exe"
game="$work/My Games/the game"
mkdir -p "$game"; printf 'MZ' >"$game/game_scarlett_master.exe"; printf 'RPF8' >"$game/appdata0.rpf"
printf '<Game><Identity Name="X" Version="1.0.0.0"/><TitleId>1A2B3C4D</TitleId></Game>' >"$game/MicrosoftGame.config"

run_layer() { PATH="$bin:$wbin:/usr/bin:/bin" "$layer" "$@" 2>&1; }

echo "victory-proton: $layer"
echo "-- paths as Windows sees them"
same "$(run_layer --windows-path /home/a/b)" 'Z:\home\a\b' 'plain path'
same "$(run_layer --windows-path '/home/a b/c d/')" 'Z:\home\a b\c d' 'blanks and a slash at the end'
same "$(run_layer --windows-path /)" "Z:\\" 'the root'
same "$(run_layer --windows-path /home/ü/ß)" 'Z:\home\ü\ß' 'letters beyond ASCII'
same "$(cd "$work" && run_layer --windows-path 'rel/x')" "Z:${work//\//\\}\\rel\\x" 'a relative path'
run_layer --windows-path '/home/a:b' >/dev/null; same "$?" 1 'a colon cannot be passed'
run_layer --windows-path '/home/a\b' >/dev/null; same "$?" 1 'a backslash in a name cannot be passed'
run_layer --windows-path '/home/a?b' >/dev/null; same "$?" 1 'a question mark cannot be passed'

echo "-- Protons found"
out=$(run_layer --list-protons)
has "$out" "proton-11.0-20261123b	$proton" 'Proton Experimental listed with its version'
same "$(printf '%s\n' "$out" | head -n 1 | cut -f2)" "$proton" 'Proton Experimental first'
has "$out" "GE-Proton11-14	$ge" 'GE-Proton listed'
has "$out" "proton-11.0-20261123b	$proton	3.2.0" 'each with the version of its vkd3d-proton'

echo "-- --print with umu-run"
out=$(run_layer --program "$fork_a" --game "$game" --data "$work/saves/one" --set VICTORY_OUTPUT=2560x1440 --profile s --print -- --extra 'a b')
has "$out" "Runner: umu-run ($bin/umu-run) with proton-11.0-20261123b" 'says which runner, with which Proton'
has "$out" "WINEPREFIX=$XDG_DATA_HOME/victory-launcher/prefixes/fork-a-" 'prefix in the data folder, by fork'
has "$out" 'PROTONPATH=' 'PROTONPATH set'
has "$out" 'UMU_RUNTIME_UPDATE=0' 'umu is kept off the network'
has "$out" 'GAMEID=umu-default' 'GAMEID set'
has "$out" "VICTORY_DATA_DIR=Z:${work//\//\\}\\saves\\one" 'saves folder as a Windows path'
has "$out" 'VICTORY_CACHE_DIR=Z:' 'cache folder as a Windows path'
has "$out" "play 'Z:${game//\//\\}\\game_scarlett_master.exe'" 'play with the title as a Windows path'
has "$out" "--series-s --set VICTORY_OUTPUT=2560x1440 --extra 'a b'" 'play style: --series-s and --set'
has "$out" "'a b'" 'more arguments passed whole'
has "$out" 'd3dcompiler_47.dll' 'says what is said of d3dcompiler_47'
has "$out" 'DirectXShaderCompiler' 'offers the documented way to DXC'
has "$out" 'nothing is started' 'print starts nothing'
if [ ! -d "$XDG_DATA_HOME/victory-launcher/logs" ]; then ok 'print writes no log'; else bad 'print writes no log'; fi

echo "-- run style and Series S"
out=$(run_layer --program "$fork_b/victory.exe" --game "$game/game_scarlett_master.exe" --profile s --set VICTORY_OUTPUT=1920x1080 --print)
has "$out" "game_scarlett_master.exe' --execute --console series-s" 'run <exe> --execute --console series-s'
has "$out" 'VICTORY_OUTPUT=1920x1080' 'settings as variables'
hasnt "$out" '--set' 'no --set for a run-style program'
hasnt "$out" 'd3dcompiler_47.dll' 'nothing said of a compiler the program does not name'

echo "-- a session's ticket and Social's channel: in the environment only, never shown"
out=$(run_layer --program "$fork_a" --game "$game" --set PALMLINE_MP=hub --set PALMLINE_MP_TICKET=pb1.secretticket --set PALMLINE_SOCIAL_ADDR=127.0.0.1:41234 --set PALMLINE_SOCIAL_KEY=0123abcd --print)
hasnt "$out" 'pb1.secretticket' 'the ticket is not shown'
hasnt "$out" '0123abcd' "the channel's key is not shown"
hasnt "$out" '127.0.0.1:41234' "the channel's address is not shown"
hasnt "$out" '--set PALMLINE_SOCIAL_KEY' 'the key not given with --set (it would be in the batch file)'
has "$out" 'PALMLINE_SOCIAL_KEY=…' 'the key in the environment, its value hidden'
has "$out" '--set PALMLINE_MP=hub' 'other settings still with --set'

echo "-- one prefix per fork"
pa=$(run_layer --program "$fork_a" --game "$game" --print | grep -o 'WINEPREFIX=[^ ]*' | head -n 1)
pb=$(run_layer --program "$fork_b" --game "$game" --print | grep -o 'WINEPREFIX=[^ ]*' | head -n 1)
if [ -n "$pa" ] && [ "$pa" != "$pb" ]; then ok 'two forks of the same name in two places: two prefixes'; else bad 'two prefixes' "$pa / $pb"; fi
pk=$(run_layer --program "$fork_a" --game "$game" --fork owner/name --print | grep -o 'WINEPREFIX=[^ ]*' | head -n 1)
has "$pk" '/prefixes/owner-name/umu' 'a fork key given names the prefix'

echo "-- the start: exit code, log, environment"
VICTORY_LEFT_OVER=1 FAKE_EXIT=3 run_layer --program "$fork_a" --game "$game" --data "$work/saves/one" --set VICTORY_OUTPUT=2560x1440 >"$work/out.txt"
rc=$?; out=$(cat "$work/out.txt")
same "$rc" 3 'the exit code is handed back'
has "$out" 'FAKE umu-run' 'the runner was started'
has "$out" "ENV WINEPREFIX=$XDG_DATA_HOME/victory-launcher/prefixes/" 'runner got the prefix'
has "$out" 'ENV VICTORY_DATA_DIR=Z:' 'runner got the saves folder'
hasnt "$out" 'ENV VICTORY_LEFT_OVER' 'an inherited VICTORY_* is not passed'
has "$out" 'are not passed on: VICTORY_LEFT_OVER' 'and that is said'
has "$out" 'The program ended with 3.' 'the end is said'
log=$(readlink -f "$XDG_DATA_HOME/victory-launcher/logs/last.log")
if [ -f "$log" ]; then ok 'last.log points at the log'; else bad 'last.log'; fi
has "$(cat "$log")" 'FAKE umu-run' 'the program lines are in the log'
has "$(cat "$log")" 'command: ' 'the command is in the log'
if [ -d "$work/saves/one" ]; then ok 'the saves folder is made for the start'; else bad 'saves folder made'; fi
FAKE_EXIT=0 run_layer --program "$fork_a" --game "$game" --via-cmd >"$work/out.txt"; out=$(cat "$work/out.txt")
log=$(readlink -f "$XDG_DATA_HOME/victory-launcher/logs/last.log")
has "$out" 'FAKE PROGRAM on stderr' '--via-cmd: the program'"'"'s lines come through its file although the runner passes none'
has "$out" '26.5 fps, 40.0 ms/frame' 'its frame rates too'
has "$(cat "$log")" 'FAKE PROGRAM on stdout' 'and they are in the session log'
batf=$(find "$XDG_DATA_HOME/victory-launcher/logs" -name 'start-*.cmd' | head -n 1)
has "$(cat "$batf")" "exit /b %VICTORY_PROTON_RC%" 'the batch file hands the exit code on'
has "$(cat "$batf")" 'echo %VICTORY_PROTON_RC%' 'and writes it into a file'
out=$(FAKE_EARLY=2 FAKE_CODE=7 run_layer --program "$fork_a" --game "$game" 2>&1); rc=$?
has "$out" 'came back while the program still runs' 'a runner that comes back before the program ends: said'
has "$out" 'FAKE LATE LINE' 'and the program'"'"'s later lines still come'
same "$rc" 7 'its own exit code, from the file the batch file writes'
has "$out" "The program's own exit code: 7" 'which is said beside the runner'"'"'s'
has "$(cat "$batf")" ' 2>&1' 'and puts both streams in the file'
has "$(cat "$batf")" "\"Z:${game//\//\\}\\game_scarlett_master.exe\"" 'the title with blanks, in double quotes'
if grep -q $'\r$' "$batf"; then ok 'the batch file has Windows line ends'; else bad 'CRLF in the batch file'; fi
out=$(run_layer --program "$fork_a" --game "$game" --via-cmd --print -- '50% more')
has "$out" "In it, through" '--via-cmd: print shows the program'"'"'s own command'
out=$(run_layer --program "$fork_a" --game "$game" --print)
has "$out" "In it, through" 'by default it is started through cmd'
out=$(run_layer --program "$fork_a" --game "$game" --direct-stdio --print)
hasnt "$out" "In it, through" '--direct-stdio starts it as it is'
FAKE_EXIT=0 run_layer --program "$fork_a" --game "$game" --via-cmd -- '50% more' >/dev/null
has "$(cat "$batf")" '"50%% more"' 'a % is doubled for cmd'
out=$(run_layer --program "$fork_a" --game "$game" --via-cmd --print -- 'say "hi"')
has "$out" 'cannot be given to cmd' 'an argument with a double quote: said, and started directly'

echo "-- vkd3d-proton's version"
out=$(run_layer --program "$fork_a" --game "$game" --print)
has "$out" '(version 3.2.0)' 'the version of the Proton'"'"'s vkd3d-proton is said'
has "$out" "another fork's Linux notes (VIctory-NVIDIA, docs/linux-proton.md) report" 'and the known point of 3.2.0, as reported'
make_pe "$fork_a/d3d12.dll" '\x64\x86' x
make_pe "$fork_a/d3d12core.dll" '\x64\x86' 3.3.1-12-gabcdef0 'vkd3d-proton - build: %015llx+ (%s).'
out=$(run_layer --program "$fork_a" --game "$game" --print)
has "$out" 'vkd3d-proton 3.3.1-12-gabcdef0 beside the program' 'a pair beside the program, with its version, is used instead'
hasnt "$out" "another fork's Linux notes" 'and the known point of 3.2.0 is not said then'
rm -f "$fork_a/d3d12.dll" "$fork_a/d3d12core.dll"

echo "-- the layer's own file lost while the program runs"
# (bash reads a script as it goes: the layer is one function read whole at the start, so a file
# taken away under it changes nothing.)
lost="$work/lost"; mkdir -p "$lost"; cp "$layer" "$lost/victory-proton"
FAKE_SLEEP=3 FAKE_EXIT=0 PATH="$bin:/usr/bin:/bin" "$lost/victory-proton" --program "$fork_a" --game "$game" --direct-stdio >"$work/lost.txt" 2>&1 &
lp=$!
for _ in $(seq 1 100); do grep -q 'LIMIT' "$work/lost.txt" 2>/dev/null && break; sleep 0.1; done
: >"$lost/victory-proton"; chmod 000 "$lost/victory-proton"
wait "$lp"; rc=$?
out=$(cat "$work/lost.txt")
has "$out" 'The program ended with' 'it ends as it should'
hasnt "$out" 'read error' 'no read error'
same "$rc" 0 'with the program'"'"'s code'

echo "-- a terminal: the program's lines into the log, not past it"
# (A stand-in runner that writes to the terminal when it has one, as Wine's console does, and
# else to stderr. Run in a pseudo-terminal, as from a terminal.)
tty_bin="$work/ttybin"; mkdir -p "$tty_bin"
cat >"$tty_bin/umu-run" <<'EOF'
#!/usr/bin/env bash
if [ -t 0 ] && { : >/dev/tty; } 2>/dev/null; then echo "RUNTIME LINE 24.5 fps, 40.0 ms/frame (to the terminal)" >/dev/tty
else echo "RUNTIME LINE 24.5 fps, 40.0 ms/frame (to stderr)" >&2; fi
EOF
chmod +x "$tty_bin/umu-run"
# (First what it does by itself in a terminal: the line goes to the terminal, not into a pipe.)
script -qec "bash -c '\"$tty_bin/umu-run\" >\"$work/pipe.txt\" 2>&1'" "$work/typescript.txt" >/dev/null 2>&1
if grep -q 'to the terminal' "$work/typescript.txt" && ! grep -q RUNTIME "$work/pipe.txt"; then ok 'reproduced: with a terminal the line goes past the pipe'; else bad 'the stand-in did not reproduce the terminal case' "$(cat "$work/pipe.txt" "$work/typescript.txt")"; fi
script -qec "env PATH=\"$tty_bin:/usr/bin:/bin\" \"$layer\" --program \"$fork_a\" --game \"$game\"" "$work/typescript2.txt" >/dev/null 2>&1
log=$(readlink -f "$XDG_DATA_HOME/victory-launcher/logs/last.log")
has "$(cat "$log")" 'RUNTIME LINE 24.5 fps' 'started from a terminal, the program'"'"'s line is in the session log'
has "$(cat "$log")" '(to stderr)' 'as the program has no terminal'

echo "-- preparing, and the shader caches"
out=$(run_layer --program "$fork_a" --game "$game" --prepare shaders --print)
has "$out" "shaders 'Z:${game//\//\\}'" 'the preparation: shaders <game folder as Z:\…>'
has "$out" "VKD3D_SHADER_CACHE_PATH=$XDG_DATA_HOME/victory-launcher/shadercache/" 'vkd3d-proton'"'"'s cache gets a folder'
has "$out" '__GL_SHADER_DISK_CACHE_SIZE=4294967295' 'and NVIDIA'"'"'s, under 4 GiB'
out=$(VKD3D_SHADER_CACHE_PATH=/elsewhere run_layer --program "$fork_a" --game "$game" --print)
hasnt "$out" "VKD3D_SHADER_CACHE_PATH=$XDG_DATA_HOME" 'a cache folder set already is left as it is'
touch -d @1700000000.5 "$fork_a/victory.exe"
size=$(stat -c %s "$fork_a/victory.exe")
want=$(printf 'shaders-prepared-%x-%x.txt' "$size" $((1700000000500000000 / 100 + 621355968000000000)))
FAKE_EXIT=1 run_layer --program "$fork_a" --game "$game" --prepare shaders >/dev/null
if [ -z "$(find "$XDG_DATA_HOME/victory-launcher/cache" -name 'shaders-prepared-*')" ]; then ok 'a preparation that failed is not marked'; else bad 'marked after a failure'; fi
FAKE_EXIT=0 run_layer --program "$fork_a" --game "$game" --prepare shaders >"$work/out.txt"
has "$(cat "$work/out.txt")" 'FAKE umu-run' 'the preparation runs through the runner'
found=$(find "$XDG_DATA_HOME/victory-launcher/cache" -name 'shaders-prepared-*' -printf '%f\n')
same "$found" "$want" 'the mark file is named as the fork'"'"'s scripts name it'
out=$(FAKE_EXIT=0 run_layer --program "$fork_a" --game "$game" --prepare shaders)
has "$out" 'prepared with this cache folder already' 'a second time: said, not run'
hasnt "$out" 'FAKE umu-run' 'and nothing started'
out=$(FAKE_EXIT=0 run_layer --program "$fork_a" --game "$game" --prepare shaders --again)
has "$out" 'FAKE umu-run' '--again runs it anyway'
hasnt "$(find "$game" -newer "$game/MicrosoftGame.config" -print)" "$game/" 'nothing written under the game folder'

echo "-- runner order"
out=$(PATH="$wbin:/usr/bin:/bin" "$layer" --program "$fork_a" --game "$game" --print 2>&1)
has "$out" "Runner: Steam's Proton without umu-launcher: proton-11.0-20261123b" 'no umu-run: Steam'"'"'s Proton'
has "$out" "$proton/files/bin/wine" 'Proton'"'"'s wine runs the program'
has "$out" 'WINEDLLOVERRIDES=d3d12,d3d12core,dxgi=n' 'native vkd3d-proton and dxgi'
has "$out" "STEAM_COMPAT_DATA_PATH=$XDG_DATA_HOME/victory-launcher/prefixes/" 'the prefix is made by Proton first'
FAKE_EXIT=0 PATH="$wbin:/usr/bin:/bin" "$layer" --program "$fork_a" --game "$game" >"$work/out.txt" 2>&1
out=$(cat "$work/out.txt")
has "$out" 'The fork'"'"'s prefix is being made' 'the prefix is made at the first start'
has "$(cat "$(readlink -f "$XDG_DATA_HOME/victory-launcher/logs/last.log")")" 'FAKE proton run cmd /c exit' 'by proton run (its lines in the log)'
has "$out" 'FAKE wine ' 'then the program on Proton'"'"'s wine'
mv "$HOME/.local/share/Steam" "$HOME/.local/share/Steam.off"
out=$(PATH="$wbin:/usr/bin:/bin" "$layer" --program "$fork_a" --game "$game" --print 2>&1)
has "$out" 'This is the last resort' 'only wine: said to be the last resort'
has "$out" 'WINEARCH=win64' 'a 64-bit prefix is asked for'
has "$out" 'setup_vkd3d_proton.sh' 'vkd3d-proton is offered, not installed'
out=$(PATH="$bin:/usr/bin:/bin" "$layer" --program "$fork_a" --game "$game" --print 2>&1)
has "$out" 'umu-run would download one itself' 'umu-run without a Proton: said, not let fetch'
out=$(PATH="$bin:/usr/bin:/bin" PROTONPATH=GE-Proton "$layer" --program "$fork_a" --game "$game" --print 2>&1)
has "$out" 'PROTONPATH=GE-Proton: umu-run fetches' 'PROTONPATH named: allowed, and said'
# (A PATH with the system's tools but no wine and no umu-run, whatever this computer has.)
sys="$work/sysbin"; mkdir -p "$sys"
for f in /usr/bin/* /bin/*; do case "${f##*/}" in wine*|umu*) ;; *) [ -e "$sys/${f##*/}" ] || ln -s "$f" "$sys/${f##*/}" ;; esac; done
out=$(PATH="$sys" "$layer" --program "$fork_a" --game "$game" --check 2>&1); rc=$?
has "$out" 'No runner found' 'no runner at all: said'
same "$rc" 65 'and the check ends with 65'
mv "$HOME/.local/share/Steam.off" "$HOME/.local/share/Steam"
mv "$XDG_DATA_HOME/umu" "$XDG_DATA_HOME/umu.off"
out=$(run_layer --program "$fork_a" --game "$game"); rc=$?
has "$out" 'has not fetched its runtime' 'umu without its runtime: said'
same "$rc" 65 'and nothing started'
out=$(run_layer --program "$fork_a" --game "$game" --let-umu-fetch --print)
hasnt "$out" 'UMU_RUNTIME_UPDATE=0' '--let-umu-fetch lets it'
mv "$XDG_DATA_HOME/umu.off" "$XDG_DATA_HOME/umu"

echo "-- checks"
out=$(run_layer --program "$work/forks/old.exe" --game "$game" --check)
has "$out" 'not a 64-bit Windows program' '32-bit program refused'
out=$(run_layer --program "$work/forks/text.exe" --game "$game" --check)
has "$out" 'not a Windows program' 'not a program refused'
out=$(run_layer --program "$fork_a" --game "$work" --check)
has "$out" 'There is no game_scarlett_master.exe' 'game folder without the title'
# (The folder of Palmline's own package given as the game's, its program as the title, and the
# game's program without the archives of its files: each said, and none starts.)
pack="$work/Palmline package"; mkdir -p "$pack"; make_pe "$pack/palmline.exe" '\x64\x86' PALMLINE_PANEL
out=$(run_layer --program "$fork_a" --game "$pack" --check); rc=$?
has "$out" "The folder holds a runtime (palmline.exe), such as Palmline's own package, but not the game: $pack" "Palmline's package as the game's folder refused"
has "$out" 'the one with game_scarlett_master.exe and the game' 'and what is expected is said'
same "$rc" 65 'and that blocks the start'
out=$(run_layer --program "$fork_a" --game "$pack/palmline.exe" --check); rc=$?
has "$out" 'palmline.exe is the program of a runtime (Palmline or a fork), not the game' 'palmline.exe as the title refused'
hasnt "$out" 'Game: ' 'and it is not said to be the game'
same "$rc" 65 'and that blocks the start'
both="$work/game and runtime"; mkdir -p "$both"; printf 'MZ' >"$both/game_scarlett_master.exe"; printf 'RPF8' >"$both/AppData0.RPF"; cp "$pack/palmline.exe" "$both/"
out=$(run_layer --program "$fork_a" --game "$both/palmline.exe" --check)
has "$out" 'palmline.exe is the program of a runtime' 'palmline.exe beside the game is not the title either'
out=$(run_layer --program "$fork_a" --game "$both" --check); rc=$?
has "$out" "Game: $both/game_scarlett_master.exe" 'the game beside a runtime is taken (its archive whatever its case)'
same "$rc" 0 'and starts'
norpf="$work/no archives"; mkdir -p "$norpf"; printf 'MZ' >"$norpf/game_scarlett_master.exe"
out=$(run_layer --program "$fork_a" --game "$norpf" --check); rc=$?
has "$out" "none of the game's .rpf files (appdata0.rpf is missing): $norpf" 'the game without appdata0.rpf refused'
same "$rc" 65 'and that blocks the start'
printf 'x' >"$pack/README.txt"
out=$(run_layer --program "$fork_a" --game "$pack/README.txt" --check)
has "$out" "such as Palmline's own package, but not the game" 'another file of the package as the title: the package is said'
out=$(run_layer --program "$fork_a" --game "$pack/palmline.exe" --lang de --check)
has "$out" 'ist das Programm einer Laufzeit (Palmline oder ein Fork), nicht das des Spiels' 'said in German too'
out=$(run_layer --program "$fork_a" --game "$game" --data "$game/saves" --check); rc=$?
has "$out" "lies in the game's folder, and nothing is ever written there" 'saves folder in the game folder refused'
same "$rc" 65 'and that blocks the start'
out=$(run_layer --program "$fork_a" --game "$game" --data "$work/a:b" --print)
has "$out" 'cannot be handed to a Windows program' 'a path Windows cannot take is said'
out=$(run_layer --program "$fork_a" --game "$game" --check); rc=$?
same "$rc" 0 'all there: --check ends with 0'
has "$out" 'vkd3d-proton comes with this Proton' 'vkd3d-proton found in the Proton'
pfx=$(printf '%s' "$(run_layer --program "$fork_a" --game "$game" --print)" | grep -o "WINEPREFIX=[^ ]*" | head -n 1 | cut -d= -f2-)
mkdir -p "$pfx"; printf 'WINE REGISTRY Version 2\n#arch=win32\n' >"$pfx/system.reg"
out=$(run_layer --program "$fork_a" --game "$game" --check)
has "$out" 'is a 32-bit prefix' 'a 32-bit prefix is said'
printf 'WINE REGISTRY Version 2\n#arch=win64\n' >"$pfx/system.reg"
out=$(run_layer --program "$fork_a" --game "$game" --check)
has "$out" '(64-bit)' 'a 64-bit prefix is fine'
{ printf 'MZ'; head -c 58 /dev/zero; printf '\x40\x00\x00\x00PE\x00\x00\x64\x86'; head -c 100 /dev/zero; utf16 'FileVersion'; printf '\0\0'; utf16 '10.0.26100.1'; } >"$fork_a/d3dcompiler_47.dll"
out=$(run_layer --program "$fork_a" --game "$game" --print)
has "$out" 'd3dcompiler_47.dll beside the program' 'a d3dcompiler_47.dll beside it is found'
has "$out" '10.0.26100.1' 'with its version'
has "$out" 'WINEDLLOVERRIDES=d3dcompiler_47=n,b' 'and preferred to Wine'"'"'s own'
{ printf 'MZ'; head -c 58 /dev/zero; printf '\x40\x00\x00\x00PE\x00\x00\x64\x86'; head -c 100 /dev/zero; utf16 'FileVersion'; printf '\0\0'; utf16 '6.3.9600.16384'; } >"$fork_a/d3dcompiler_47.dll"
out=$(run_layer --program "$fork_a" --game "$game" --print)
has "$out" "is version 6.3.9600.16384: winetricks' one" 'the winetricks one is said to be too old'
rm "$fork_a/d3dcompiler_47.dll"
: >"$fork_a/dxil.dll"
out=$(run_layer --program "$fork_a" --game "$game" --print)
has "$out" 'Of DXC only dxil.dll lies beside the program' 'half of DXC is said'
: >"$fork_a/dxcompiler.dll"
out=$(run_layer --program "$fork_a" --game "$game" --print)
has "$out" 'DXC (dxcompiler.dll and dxil.dll):' 'DXC beside the program'
rm "$fork_a/dxil.dll" "$fork_a/dxcompiler.dll"
fsys="$work/fakesys"; mkdir -p "$fsys/class/drm/card0" "$fsys/bus/pci/drivers/nvidia" "$fsys/devices/0000:01:00.0"
ln -s "$fsys/bus/pci/drivers/nvidia" "$fsys/devices/0000:01:00.0/driver"; printf '0x030000\n' >"$fsys/devices/0000:01:00.0/class"
printf '0x10de\n' >"$fsys/devices/0000:01:00.0/vendor"; printf '0x2684\n' >"$fsys/devices/0000:01:00.0/device"
ln -s "$fsys/devices/0000:01:00.0" "$fsys/class/drm/card0/device"
mkdir -p "$work/icd"; : >"$work/icd/radeon_icd.x86_64.json"; : >"$work/icd/lvp_icd.x86_64.json"
out=$(VICTORY_PROTON_SYS="$fsys" VK_DRIVER_FILES="$work/icd/radeon_icd.x86_64.json:$work/icd/lvp_icd.x86_64.json" run_layer --program "$fork_a" --game "$game" --print)
has "$out" '(kernel driver nvidia) no Vulkan driver was found (expected: nvidia_icd)' 'an NVIDIA card without its Vulkan driver is said'
: >"$work/icd/nvidia_icd.json"
out=$(VICTORY_PROTON_SYS="$fsys" VK_DRIVER_FILES="$work/icd/nvidia_icd.json" run_layer --program "$fork_a" --game "$game" --print)
has "$out" '(kernel driver nvidia), Vulkan driver: nvidia_icd' 'an NVIDIA card with its Vulkan driver'
out=$(VICTORY_PROTON_SYS="$work/nosys" run_layer --program "$fork_a" --game "$game" --print)
has "$out" 'The kernel names no graphics card' 'no card: said'
out=$(run_layer --program "$fork_a" --game "$game" --check --lang de)
has "$out" 'Präfix des Forks' 'German texts'

echo "-- defaults for the card's maker"
out=$(VICTORY_PROTON_SYS="$fsys" run_layer --program "$fork_a" --game "$game" --print)
has "$out" 'VKD3D_CONFIG=no_descriptor_heap' 'NVIDIA: vkd3d-proton'"'"'s older descriptor path, by default'
has "$out" 'VKD3D_DISABLE_EXTENSIONS=VK_NV_raw_access_chains' 'and without raw access chains'
has "$out" 'nvngx_update.exe=d' 'and NVIDIA'"'"'s updater kept from starting'
has "$out" "another fork's Linux notes" 'each with its reason and source'
out=$(VICTORY_PROTON_SYS="$fsys" run_layer --program "$fork_a" --game "$game" --print --default no-descriptor-heap=off)
hasnt "$out" '  VKD3D_CONFIG=no_descriptor_heap' 'one turned off is not set'
has "$out" 'Offered for this card, off (no-descriptor-heap' 'and said to be off'
out=$(VICTORY_PROTON_SYS="$fsys" VKD3D_CONFIG=dxr11 run_layer --program "$fork_a" --game "$game" --print)
has "$out" 'VKD3D_CONFIG is dxr11 already' 'a variable set already is left as it is'
out=$(run_layer --program "$fork_a" --game "$game" --defaults --card-kind arc)
same "$out" $'default\tno-descriptor-heap\tVKD3D_CONFIG\tno_descriptor_heap\toff\tWorth trying if surfaces look wrong: on NVIDIA it kept the pipelines between starts and ended a device fault; not tried on Mesa (other forks\' Linux notes)' 'Mesa: offered, off (for the window, one a line)'
out=$(run_layer --program "$fork_a" --game "$game" --defaults --card-kind nvidia)
same "$(grep -c $'\ton\t' <<<"$out")" 6 'NVIDIA: six, on'
has "$out" $'default\tforce-nvapi\tPROTON_FORCE_NVAPI\t1\ton' 'NVIDIA: NVAPI passed to the game'
has "$out" $'default\tvkd3d-nvidia\tVKD3D_FILTER_DEVICE_NAME\tNVIDIA\ton' 'NVIDIA: vkd3d-proton kept to the NVIDIA card'

echo "-- the game's folder, memory, DXC from the data folder"
: >"$game/winmm.dll"; : >"$game/Victory.exe"
out=$(run_layer --program "$fork_a" --game "$game" --check)
has "$out" 'There is winmm.dll in the game'"'"'s folder' 'a DLL that hooks into the game: said'
has "$out" 'runtime program in the game'"'"'s folder (Victory.exe)' 'and a runtime program there'
if [ -f "$game/winmm.dll" ]; then ok 'nothing removed'; else bad 'removed'; fi
rm -f "$game/winmm.dll" "$game/Victory.exe"
fproc="$work/fproc"; mkdir -p "$fproc/sys/vm"; echo 1048576 >"$fproc/sys/vm/max_map_count"
printf 'MemTotal:       32768000 kB\nMemAvailable:   30000000 kB\n' >"$fproc/meminfo"
printf 'Filename\tType\tSize\tUsed\tPriority\n/dev/zram0 partition\t8388604\t0\t100\n' >"$fproc/swaps"
out=$(VICTORY_PROTON_PROC="$fproc" run_layer --program "$fork_a" --game "$game" --check)
has "$out" 'one fork measured a run committing about 30 GB' '32 GB: said before the start'
has "$out" 'Swap: 8.0 GB (zram 8.0 GB)' 'with the swap there is'
out=$(run_layer --program "$fork_a" --game "$game" --print --memory-cap 18)
if command -v systemd-run >/dev/null; then has "$out" 'systemd-run --user --scope --quiet -p MemoryMax=18G' '--memory-cap: the game in a scope with a limit'
else has "$out" 'no systemd-run here' '--memory-cap without systemd-run: said'; fi
out=$(run_layer --program "$fork_a" --game "$game" --print)
hasnt "$out" 'MemoryMax' 'without it, no cap'
mkdir -p "$XDG_DATA_HOME/victory-launcher/tools/dxc"; : >"$XDG_DATA_HOME/victory-launcher/tools/dxc/dxcompiler.dll"
out=$(run_layer --program "$fork_a" --game "$game" --print)
has "$out" 'VICTORY_DXC=Z:' 'DXC put into the data folder is named for the program'
has "$out" 'without dxil.dll' 'and that it has no dxil.dll is said'
rm -rf "$XDG_DATA_HOME/victory-launcher/tools/dxc"

echo "-- a fork's start scripts and the card"
out=$(run_layer --program "$fork_b" --game "$game" --scripts 'scripts/play-nvidia.ps1, scripts/play.ps1' \
      --script-set VICTORY_RELAY=2 --script-set VICTORY_OUTPUT=9x9 --set VICTORY_OUTPUT=1920x1080 \
      --env MESA_VK_DEVICE_SELECT=8086:e20b! --print)
has "$out" "From the fork's start scripts (scripts/play-nvidia.ps1, scripts/play.ps1): 1 settings." 'the scripts'"'"' settings are said'
has "$out" 'VICTORY_RELAY=2' 'a setting of the scripts is passed'
hasnt "$out" 'VICTORY_OUTPUT=9x9' 'what --set gives wins over the scripts'
has "$out" 'VICTORY_OUTPUT=1920x1080' 'and is passed'
has "$out" "MESA_VK_DEVICE_SELECT=8086:e20b!" 'a variable for the runner (--env) is passed'
run_layer --program "$fork_b" --game "$game" --env 'bad name=1' --print >/dev/null; same "$?" 64 'a bad --env is refused'
# (Used alone, the layer asks the window's reader beside it; without one it says so.)
alone="$work/alone"; mkdir -p "$alone" "$fork_b/scripts"; cp "$layer" "$alone/victory-proton"
# shellcheck disable=SC2016 # PowerShell's text, as it is
printf '$settings = @{ VICTORY_RELAY = %s }\n' "'2'" >"$fork_b/scripts/play.ps1"
out=$(PATH="$bin:/usr/bin:/bin" "$alone/victory-proton" --program "$fork_b" --game "$game" --print 2>&1)
has "$out" 'They are read by the launcher'"'"'s window (victory-launcher beside this program), which is not here' 'no reader beside it: said'
cat >"$alone/victory-launcher" <<'EOF'
#!/usr/bin/env bash
echo "scripts scripts/play.ps1"
echo "profile s"
echo "said Example: started as Series S."
echo "set VICTORY_RELAY=2"
echo "nottaken VICTORY_X (scripts/play.ps1:9: \$unknown)"
printf 'args %s\n' "$*" >&2
EOF
chmod +x "$alone/victory-launcher"
out=$(PATH="$bin:/usr/bin:/bin" "$alone/victory-proton" --program "$fork_b" --game "$game" --ray-tracing --print 2>&1)
has "$out" 'Example: started as Series S.' 'the reader beside it is asked, and what the script says is said'
has "$out" '--console series-s' 'a script'"'"'s Series S for the card is taken'
has "$out" 'VICTORY_RELAY=2' 'the reader'"'"'s settings are passed'
has "$out" 'Not taken from the scripts' 'what it cannot take is said'
out=$(PATH="$bin:/usr/bin:/bin" "$alone/victory-proton" --program "$fork_b" --game "$game" --no-scripts --print 2>&1)
hasnt "$out" 'VICTORY_RELAY=2' '--no-scripts reads nothing'
rm -rf "$fork_b/scripts"

echo "-- setting up the environment: the plan for each kind of system"
find "$XDG_DATA_HOME/victory-launcher/cache" -name 'shaders-prepared-*' -delete
osr="$work/os"; mkdir -p "$osr"
printf 'ID=cachyos\nID_LIKE=arch\n' >"$osr/arch"
printf 'ID=debian\nVERSION_ID="13"\nVERSION_CODENAME=trixie\n' >"$osr/debian13"
printf 'ID=ubuntu\nID_LIKE=debian\nVERSION_ID="24.04"\nVERSION_CODENAME=noble\n' >"$osr/noble"
printf 'ID=linuxmint\nID_LIKE="ubuntu debian"\nVERSION_ID="22"\nUBUNTU_CODENAME=noble\n' >"$osr/mint"
printf 'ID=fedora\nVERSION_ID=44\n' >"$osr/fedora44"
printf 'ID="opensuse-tumbleweed"\nID_LIKE="opensuse suse"\n' >"$osr/suse"
plan() { PATH="$sys" VICTORY_PROTON_OS_RELEASE="$osr/$1" "$layer" --program "$fork_a" --game "$game" --setup --plan-lines "${@:2}" 2>&1; }
out=$(plan arch)
has "$out" $'step\tumu\ttodo\t0' 'no umu-run: its own release into the data folder, without root'
has "$out" $'get\tumu\thttps://github.com/Open-Wine-Components/umu-launcher/releases/download/1.4.4/umu-launcher-1.4.4-zipapp.tar\t430080\teb590691841f7fad3fc3ad8fd5db4ccb87849fe7948e62b28ece7a4ee48cc851' 'with its URL, size and SHA-256'
has "$out" $'cmd\tumu-system\troot: pacman -S --needed --noconfirm umu-launcher' 'Arch and its kin: the package from multilib'
out=$(plan debian13)
has "$out" 'python3-umu-launcher_1.4.4-1_amd64_debian-13.deb	360664	602c4ac7210a54b835530f927b10c2781e51e294b1cf46448006e48fae66f232' 'Debian 13: the project'"'"'s .deb, pinned'
has "$out" 'root: apt-get install -y ' 'installed with apt-get, as root'
out=$(plan noble); has "$out" 'umu-launcher_1.4.4-1_all_ubuntu-noble.deb' 'Ubuntu 24.04: its .deb'
out=$(plan mint); has "$out" 'umu-launcher_1.4.4-1_all_ubuntu-noble.deb' 'a Mint on noble: the Ubuntu one'
out=$(plan fedora44); has "$out" 'root: dnf install -y ' 'Fedora 44: the project'"'"'s rpm with dnf'
has "$out" 'umu-launcher-1.4.4.fc44.x86_64.rpm	415430	f38dfe05c109a0ebeaecacad2ebe2e60fddc1fb2e50f7755023553ad256f8b32' 'pinned'
out=$(plan suse); has "$out" $'step\tumu-system\tadvice\t1' 'openSUSE: no package, said, not offered'
out=$(PATH="$bin:/usr/bin:/bin" VICTORY_PROTON_OS_RELEASE="$osr/arch" "$layer" --program "$fork_a" --game "$game" --setup --plan-lines 2>&1)
has "$out" $'step\tumu\tdone' 'umu-run there: done, not offered'
has "$out" $'step\tge-proton\ttodo\t0' 'no GE-Proton from 11-15 on: offered'
has "$out" $'get\tge-proton\thttps://github.com/GloriousEggroll/proton-ge-custom/releases/download/GE-Proton11-16/GE-Proton11-16-x86_64.tar.gz\t598727793\tdc417e33fe61216e69bae03bea13cc0dba6296909c4ebfd8b165ce62f01cdf6d' 'GE-Proton11-16, pinned'
has "$out" $'step\tvkd3d\tadvice' 'vkd3d-proton 3.2.0: advice only'
has "$out" $'step\td3dcompiler\tadvice' 'd3dcompiler_47.dll missing: advice only'
has "$out" $'step\tcaches\tdone' 'the caches: done by the layer itself'
has "$out" $'get\tdxc\thttps://github.com/microsoft/DirectXShaderCompiler/releases/download/v1.9.2609/dxc_2026_09_29.zip\t32287592\tad31b1fc8443175d204f77a611fdb3ef2ec42759bdc2f1167368de24a4a7e7f1' 'DXC: Microsoft'"'"'s release, pinned'
has "$out" "dxcompiler.dll\",\"dxcompiler.dll\")" 'only dxcompiler.dll is taken out of it'
mkdir -p "$XDG_DATA_HOME/victory-launcher/tools/protons/GE-Proton11-15"; fake_runner "$XDG_DATA_HOME/victory-launcher/tools/protons/GE-Proton11-15/proton"
out=$(PATH="$bin:/usr/bin:/bin" VICTORY_PROTON_OS_RELEASE="$osr/arch" "$layer" --program "$fork_a" --game "$game" --setup --plan-lines 2>&1)
has "$out" $'step\tge-proton\ttodo' 'a GE-Proton before 11-16 (without the shader fix): still offered'
rm -rf "$XDG_DATA_HOME/victory-launcher/tools/protons"
mkdir -p "$XDG_DATA_HOME/victory-launcher/tools/protons/GE-Proton11-16-x86_64"; fake_runner "$XDG_DATA_HOME/victory-launcher/tools/protons/GE-Proton11-16-x86_64/proton"
out=$(PATH="$bin:/usr/bin:/bin" VICTORY_PROTON_OS_RELEASE="$osr/arch" "$layer" --program "$fork_a" --game "$game" --setup --plan-lines 2>&1)
has "$out" $'step\tge-proton\tdone' 'a GE-Proton in the data folder: done'
rm -rf "$XDG_DATA_HOME/victory-launcher/tools/protons"
proc="$work/proc"; mkdir -p "$proc/sys/vm"; echo 65530 >"$proc/sys/vm/max_map_count"
mods="$work/mods"; mkdir -p "$mods/kernel/drivers/misc"; : >"$mods/kernel/drivers/misc/ntsync.ko.zst"; devs="$work/dev"; mkdir -p "$devs"
out=$(VICTORY_PROTON_PROC="$proc" VICTORY_PROTON_KERNEL=6.14.2-arch1 VICTORY_PROTON_MODULES="$mods" VICTORY_PROTON_DEV="$devs" plan arch)
has "$out" $'step\tmax-map\ttodo\t1' 'vm.max_map_count 65530: offered, as root'
has "$out" $'cmd\tmax-map\troot: sysctl -w vm.max_map_count=1048576' 'with the exact command'
has "$out" $'undo\tmax-map\tsysctl -w vm.max_map_count=65530' 'and how to undo it'
has "$out" $'step\tntsync\ttodo\t1' 'kernel 6.14 with the module, not loaded: offered'
: >"$devs/ntsync"
out=$(VICTORY_PROTON_PROC="$proc" VICTORY_PROTON_KERNEL=6.14.2-arch1 VICTORY_PROTON_MODULES="$mods" VICTORY_PROTON_DEV="$devs" plan arch)
has "$out" $'step\tntsync\tdone' '/dev/ntsync there: done'
out=$(VICTORY_PROTON_KERNEL=6.6.87 VICTORY_PROTON_MODULES="$work/none" VICTORY_PROTON_DEV="$work/none" plan arch)
has "$out" $'step\tntsync\tadvice' 'an older kernel: advice (fsync)'
out=$(plan arch --script-prepare shaders)
has "$out" $'cmd\tprepare\tself: --prepare shaders' 'the fork'"'"'s preparation, through this program'
out=$(PATH="$sys" VICTORY_PROTON_OS_RELEASE="$osr/arch" "$layer" --program "$fork_a" --game "$game" --setup --dry-run 2>&1)
has "$out" 'The plan only (--dry-run): nothing run.' '--dry-run: the plan, nothing run'
has "$out" '[ ] umu: umu-launcher, its own release' 'readable, with a box for what is to do'
has "$out" 'needs root' 'a root step is said to be one'

echo "-- setting up: running steps"
fakes="$work/fakes"; mkdir -p "$fakes"
cat >"$fakes/curl" <<'EOF'
#!/usr/bin/env bash
# A stand-in that fetches a file that is not the one asked for.
while [ $# -gt 0 ]; do case "$1" in -o) out=$2; shift 2 ;; *) shift ;; esac; done
printf 'not the file\n' >"$out"
EOF
cat >"$fakes/pkexec" <<'EOF'
#!/usr/bin/env bash
{ printf 'pkexec'; printf ' %s' "$@"; printf '\n'; if [ ! -t 0 ]; then sed 's/^/  input: /'; fi; } >>"$FAKE_ROOT_LOG"
EOF
chmod +x "$fakes/curl" "$fakes/pkexec"
out=$(PATH="$fakes:$sys" VICTORY_PROTON_OS_RELEASE="$osr/arch" "$layer" --program "$fork_a" --game "$game" --setup --only umu --yes-all 2>&1)
has "$out" 'does not have the SHA-256 written here' 'a file with another checksum is refused'
if [ ! -e "$XDG_DATA_HOME/victory-launcher/tools/umu" ] && [ -z "$(find "$XDG_DATA_HOME/victory-launcher/tools/downloads" -type f 2>/dev/null)" ]; then ok 'and nothing of it is kept'; else bad 'something of a refused file is kept'; fi
out=$(PATH="$fakes:$sys" VICTORY_PROTON_OS_RELEASE="$osr/arch" "$layer" --program "$fork_a" --game "$game" --setup 2>&1 </dev/null)
has "$out" 'not confirmed' 'without a terminal and without --yes-all nothing runs'
export FAKE_ROOT_LOG="$work/root.log"; : >"$FAKE_ROOT_LOG"
out=$(PATH="$fakes:$sys" VICTORY_PROTON_PROC="$proc" VICTORY_PROTON_OS_RELEASE="$osr/arch" "$layer" --program "$fork_a" --game "$game" --setup --only max-map --yes-all 2>&1 </dev/null)
has "$(cat "$FAKE_ROOT_LOG")" 'pkexec sysctl -w vm.max_map_count=1048576' 'a root step runs its exact command through pkexec'
has "$(cat "$FAKE_ROOT_LOG")" 'pkexec tee /etc/sysctl.d/80-victory-launcher.conf' 'one command at a time, no shell'
has "$(cat "$FAKE_ROOT_LOG")" 'input: vm.max_map_count = 1048576' 'with the line for the file as its input'
slog="$XDG_DATA_HOME/victory-launcher/setup/setup.log"
has "$(cat "$slog")" 'system max-map revert: rm /etc/sysctl.d/80-victory-launcher.conf' 'the setup log names how to revert it'
out=$(FAKE_EXIT=0 PATH="$bin:/usr/bin:/bin" VICTORY_PROTON_OS_RELEASE="$osr/arch" "$layer" --program "$fork_a" --game "$game" --script-prepare shaders --setup --only prepare --yes-all 2>&1)
has "$out" 'Step prepare done.' 'the preparation runs as a step'
out=$(PATH="$bin:/usr/bin:/bin" "$layer" --program "$fork_a" --game "$game" --setup-undo --dry-run 2>&1)
has "$out" 'shaders-prepared-' 'undo lists what the setup put into the data folder'
has "$out" 'sudo rm /etc/sysctl.d/80-victory-launcher.conf' 'and the commands that revert the system'
out=$(PATH="$bin:/usr/bin:/bin" "$layer" --program "$fork_a" --game "$game" --setup-undo --dry-run --plan-lines 2>&1)
has "$out" $'file\t'"$XDG_DATA_HOME/victory-launcher/cache/" 'for the window: the files, one a line'
has "$out" $'revert\trm /etc/sysctl.d/80-victory-launcher.conf' 'and the reverts'
out=$(PATH="$bin:/usr/bin:/bin" "$layer" --program "$fork_a" --game "$game" --setup-undo --yes-all 2>&1)
has "$out" 'Removed: 1.' 'and removes what lies in the data folder'
if [ -z "$(find "$XDG_DATA_HOME/victory-launcher/cache" -name 'shaders-prepared-*')" ]; then ok 'it is gone'; else bad 'still there'; fi

echo "-- Palmline, larp and other runtimes of a name of their own"
# (A program without a console: subsystem 2 at 92 behind its PE header.)
make_pe_gui() {
  local f=$1; shift
  { printf 'MZ'; head -c 58 /dev/zero; printf '\x40\x00\x00\x00PE\x00\x00\x64\x86'; head -c 86 /dev/zero; printf '\x02\x00'; head -c 112 /dev/zero
    for s in "$@"; do printf '%s\0' "$s"; done; } >"$f"
}
pl="$work/forks/Palmline-2026-12-06"; mkdir -p "$pl/D3D12" "$pl/shader-replace" "$pl/logs"
make_pe_gui "$pl/palmline.exe" 'Run an Xbox Series title' PALMLINE_DATA_DIR PALMLINE_CACHE_DIR PALMLINE_RESOLUTION --stream-budget
out=$(run_layer --program "$pl" --game "$game" --names PALMLINE --set PALMLINE_RESOLUTION=2560x1440 --print -- --stream-budget 2048)
has "$out" "$pl/palmline.exe" 'a package'"'"'s palmline.exe is found in its folder'
has "$out" "game_scarlett_master.exe' --execute --console series-x" 'run <exe> --execute, and the console is said: series-x'
has "$out" 'PALMLINE_RESOLUTION=2560x1440' 'its settings by its own names'
has "$out" 'PALMLINE_CACHE_DIR=Z:' 'its cache folder by its name'
hasnt "$out" 'PALMLINE_DATA_DIR' 'no data folder without a save chosen'
has "$out" '--console series-x --stream-budget 2048' 'the options of run after it'
has "$out" 'without a console' 'a program without a console: said'
has "$out" "$pl/logs" 'and where it keeps its own logs'
out=$(run_layer --program "$pl" --game "$game" --print)
has "$out" 'PALMLINE_CACHE_DIR=' 'used alone, Palmline is known by its text'
out=$(run_layer --program "$pl" --game "$game" --data "$work/saves/two" --profile s --print)
has "$out" 'PALMLINE_DATA_DIR=Z:' 'a save chosen: its data folder by its name'
has "$out" '--console series-s' 'Series S'
# The preparation: shaders with the game folder, warm without; the load it may take.
out=$(run_layer --program "$pl" --game "$game" --prepare shaders --print)
has "$out" "shaders 'Z:${game//\//\\}'" 'palmline.exe shaders <game folder>'
out=$(run_layer --program "$pl" --game "$game" --prepare warm --prepare-arg --used --load background --print)
has "$out" 'palmline.exe warm --used' 'palmline.exe warm --used'
hasnt "$out" "warm 'Z:" 'warm takes no game folder'
has "$out" 'nice -n 19' 'background: last in line'
has "$out" 'Load of the preparation: background' 'and that is said'
out=$(run_layer --program "$pl" --game "$game" --prepare warm --load gentle --print)
has "$out" 'nice -n 10' 'gentle: behind the desktop'
out=$(run_layer --program "$pl" --game "$game" --print --load gentle)
hasnt "$out" 'nice -n' 'a start of play takes the whole PC'
run_layer --program "$pl" --game "$game" --prepare warm --prepare-arg ';rm' --print >/dev/null; same "$?" 64 'an argument of the preparation that is not a word is refused'
run_layer --program "$pl" --game "$game" --load all --print >/dev/null; same "$?" 64 'a load of another name is refused'
# Asked for its commands: <program> --help, through the runner, with no game.
out=$(FAKE_EXIT=0 run_layer --program "$pl" --ask-help)
has "$out" 'The program is asked for its commands (palmline.exe --help' 'asked for its commands'
has "$out" 'FAKE umu-run cmd /c' 'through the runner and the batch file'
batf=$(find "$XDG_DATA_HOME/victory-launcher/logs" -name 'start-*.cmd' -printf '%T@ %p\n' | sort -rn | head -n 1 | cut -d' ' -f2-)
has "$(cat "$batf")" 'palmline.exe" "--help"' 'the batch file runs <program> --help'
hasnt "$out" "The game's folder is missing" 'no game is asked for'
# Its own log, where it is handed no output: followed as it grows.
FAKE_SLEEP=5 FAKE_EXIT=0 PATH="$bin:/usr/bin:/bin" "$layer" --program "$pl" --game "$game" --direct-stdio >"$work/own.txt" 2>&1 &
lp=$!
for _ in $(seq 1 100); do grep -q 'LIMIT' "$work/own.txt" 2>/dev/null && break; sleep 0.1; done
sleep 0.3
printf '2026-12-06T10:00:00.1Z  INFO palmline::present: 30.0 fps, 33.3 ms/frame (cpu 9.1 ms, gpu 30.0 ms)\n' >"$pl/logs/palmline-20261206-100000.log"
wait "$lp"
out=$(cat "$work/own.txt")
has "$out" 'writes into its own log; it is read as it grows' 'a log of its own beside the program is followed'
has "$out" '30.0 fps, 33.3 ms/frame' 'its frame rates come from there'
if [ -z "$(find "$pl" -newer "$pl/logs/palmline-20261206-100000.log" -type f)" ]; then ok 'nothing written beside the program'; else bad 'something written beside the program' "$(find "$pl" -newer "$pl/logs/palmline-20261206-100000.log")"; fi
# larp's package: bin/larp.exe, the package's root above it.
lr="$work/forks/larp-rt"; mkdir -p "$lr/bin"; : >"$lr/configure.cmd"; : >"$lr/options.ini"
make_pe "$lr/bin/larp.exe" '\x64\x86' LARP_DATA_DIR LARP_CACHE_DIR LARP_RESOLUTION
out=$(run_layer --program "$lr" --game "$game" --print)
has "$out" "$lr/bin/larp.exe" 'larp: bin/larp.exe in its package'
has "$out" 'LARP_CACHE_DIR=Z:' 'its cache folder by its name'
has "$out" '--console series-x' 'and the console said'
has "$out" '/prefixes/larp-rt-' 'its prefix named by the package, not by bin/'
# One of another name: found by what it says of itself.
ot="$work/forks/sunset"; mkdir -p "$ot/bin"; make_pe "$ot/bin/sunset.exe" '\x64\x86' 'Run an Xbox Series title' SUNSET_DATA_DIR
out=$(run_layer --program "$ot" --game "$game" --names SUNSET --print)
has "$out" "$ot/bin/sunset.exe" 'a runtime of another name, by its text'
has "$out" 'SUNSET_CACHE_DIR=Z:' 'with its names'
# Palmline's replacement shaders: beside it, nothing to say; a build in its source's target/
# release is told target/shader-replace, the start and its preparation alike.
make_pe_gui "$pl/palmline.exe" 'Run an Xbox Series title' PALMLINE_DATA_DIR PALMLINE_CACHE_DIR PALMLINE_SHADER_REPLACE
out=$(run_layer --program "$pl" --game "$game" --print)
hasnt "$out" 'PALMLINE_SHADER_REPLACE' 'shader-replace beside the program: not named'
ps="$work/forks/palmline-src"; mkdir -p "$ps/target/release" "$ps/target/shader-replace"
make_pe_gui "$ps/target/release/palmline.exe" 'Run an Xbox Series title' PALMLINE_DATA_DIR PALMLINE_CACHE_DIR PALMLINE_SHADER_REPLACE PALMLINE_D3D12_ADAPTER
want="PALMLINE_SHADER_REPLACE=Z:${ps//\//\\}\\target\\shader-replace"
out=$(run_layer --program "$ps" --game "$game" --set 'PALMLINE_D3D12_ADAPTER=Example Card' --print)
has "$out" "$want" 'a build in target/release is told its source'"'"'s target/shader-replace'
for verb in shaders warm; do
  out=$(run_layer --program "$ps" --game "$game" --set 'PALMLINE_D3D12_ADAPTER=Example Card' --prepare "$verb" --print)
  has "$out" "$want" "and $verb gets the same"
  has "$out" 'PALMLINE_D3D12_ADAPTER=Example Card' "and the same card for $verb"
  has "$out" 'PALMLINE_CACHE_DIR=Z:' "and the same cache folder for $verb"
done
pb="$work/build/palmline-target/release"; mkdir -p "$pb"; cp "$ps/target/release/palmline.exe" "$pb/"
out=$(run_layer --program "$pb/palmline.exe" --game "$game" --print)
has "$out" 'No replacement shaders (shader-replace) found' 'a build away from its source without them: said'
out=$(run_layer --program "$pb/palmline.exe" --game "$game" --set "PALMLINE_SHADER_REPLACE=$ps/target/shader-replace" --print)
has "$out" "$want" 'a Linux path typed for it is handed over as Windows sees it'
hasnt "$out" 'No replacement shaders' 'and nothing is missed'
# The bindings of the window's CONTROLS: their file handed over as Windows sees it; Palmline
# asked for its list of them.
out=$(run_layer --program "$pl" --game "$game" --set "PALMLINE_CONTROLS_INI=$work/data/controls/palmline-controls.ini" --print)
has "$out" "PALMLINE_CONTROLS_INI=Z:${work//\//\\}\\data\\controls\\palmline-controls.ini" 'the file of the bindings as Windows sees it'
out=$(run_layer --program "$pl" --game "$game" --set 'PALMLINE_CONTROLS=pad' --print)
has "$out" 'PALMLINE_CONTROLS=pad' 'a word stays a word'
# The start settings shared with Palmline's F1 menu, and the folder of NVIDIA's DLSS files (with
# links in it): handed over as Windows sees them.
out=$(run_layer --program "$pl" --game "$game" --set "PALMLINE_START_SETTINGS=$work/data/palmline-start.ini" --print)
has "$out" "PALMLINE_START_SETTINGS=Z:${work//\//\\}\\data\\palmline-start.ini" 'the start settings file as Windows sees it'
mkdir -p "$work/dlss-copy" "$work/data/dlss-links"
: >"$work/dlss-copy/nvngx_dlss.dll"
ln -sf "$work/dlss-copy/nvngx_dlss.dll" "$work/data/dlss-links/nvngx_dlss.dll"
out=$(run_layer --program "$pl" --game "$game" --set "PALMLINE_DLSS_PATH=$work/data/dlss-links" --print)
has "$out" "PALMLINE_DLSS_PATH=Z:${work//\//\\}\\data\\dlss-links" 'the DLSS folder as Windows sees it'
out=$(run_layer --program "$pl" --game "$game" --set 'PALMLINE_DLSS_PATH=C:\dlss' --print)
has "$out" 'PALMLINE_DLSS_PATH=C:\dlss' 'a Windows path stays as it is'
mkdir -p "$work/xess-copy"
out=$(run_layer --program "$pl" --game "$game" --set "PALMLINE_XESS_PATH=$work/xess-copy" --print)
has "$out" "PALMLINE_XESS_PATH=Z:${work//\//\\}\\xess-copy" 'the XeSS folder as Windows sees it'
out=$(FAKE_EXIT=0 run_layer --program "$pl" --ask-controls)
has "$out" 'FAKE umu-run cmd /c' 'its list of controls through the runner'
batf=$(find "$XDG_DATA_HOME/victory-launcher/logs" -name 'start-*.cmd' -printf '%T@ %p\n' | sort -rn | head -n 1 | cut -d' ' -f2-)
has "$(cat "$batf")" 'palmline.exe" "controls" "--list"' 'the batch file runs <program> controls --list'
hasnt "$out" "The game's folder is missing" 'no game is asked for it'
# Its recommended settings for this PC: <program> recommend <game> --lang L, through the runner;
# written only with -- --apply (the window's click), and no other word after --.
mkdir -p "$work/recdata"
out=$(FAKE_EXIT=0 run_layer --program "$pl" --game "$game" --data "$work/recdata" --ask-recommend)
has "$out" 'asked for its recommended settings for this PC (palmline.exe recommend' 'asked for its recommended settings'
has "$out" 'FAKE umu-run cmd /c' 'through the runner and the batch file'
batf=$(find "$XDG_DATA_HOME/victory-launcher/logs" -name 'start-*.cmd' -printf '%T@ %p\n' | sort -rn | head -n 1 | cut -d' ' -f2-)
has "$(cat "$batf")" 'palmline.exe" "recommend" "Z:' 'the batch file runs <program> recommend <game exe>'
has "$(cat "$batf")" '"--lang" "en"' 'in the language of the window'
hasnt "$(cat "$batf")" '"--apply"' 'and writes nothing'
has "$out" 'ENV VICTORY_DATA_DIR=Z:' 'with the data folder a start is given'
out=$(FAKE_EXIT=0 run_layer --program "$pl" --game "$game" --lang de --ask-recommend -- --apply)
batf=$(find "$XDG_DATA_HOME/victory-launcher/logs" -name 'start-*.cmd' -printf '%T@ %p\n' | sort -rn | head -n 1 | cut -d' ' -f2-)
has "$(cat "$batf")" '"--lang" "de" "--apply"' 'the click adds --apply'
run_layer --program "$pl" --game "$game" --ask-recommend -- --list >/dev/null 2>&1; same "$?" 64 'no other word after -- is taken'

echo "-- the Proton larp's Linux release would take, by the card's maker"
# (A home of its own with every kind of Proton: Valve's, GE-Proton with and without the shader
# fix, proton-cachyos before and after its RADV fix; and Vulkan driver files of RADV and AMDVLK.)
h2="$work/home2"; c2="$h2/.local/share/Steam/compatibilitytools.d"; s2="$h2/.local/share/Steam/steamapps/common"
mk_proton() { # folder version [fsr4]
  mkdir -p "$1/files/lib/wine/x86_64-windows"; fake_runner "$1/proton"; printf '%s\n' "$2" >"$1/version"
  if [ "${3:-}" = fsr4 ]; then
    printf '# reads PROTON_FSR4_UPGRADE\n' >>"$1/proton"
    printf 'MZ\0UpdateFfxApiProviderEx\0' >"$1/files/lib/wine/x86_64-windows/amdxc64.dll"
  fi
}
mk_proton "$s2/Proton - Experimental" '1764000000 proton-11.0-20261123b'
mk_proton "$s2/Proton 11.0" '1760000000 proton-11.0-5'
mk_proton "$s2/Proton 9.0" '1700000000 proton-9.0-4'
mk_proton "$c2/GE-Proton11-16" 'GE-Proton11-16' fsr4
mk_proton "$c2/GE-Proton11-3" 'GE-Proton11-3' fsr4
mk_proton "$c2/proton-cachyos-11.0-20261001-slr" '1 cachyos-11.0-20261001-slr' fsr4
mk_proton "$c2/proton-cachyos-11.0-20261125-slr" '1 cachyos-11.0-20261125-slr' fsr4
icd2="$work/icd2"; mkdir -p "$icd2/radv" "$icd2/amdvlk"
printf '{"ICD":{"library_path":"libvulkan_radeon.so"}}\n' >"$icd2/radv/radeon_icd.x86_64.json"
printf '{"ICD":{"library_path":"/usr/lib/amdvlk64.so"}}\n' >"$icd2/amdvlk/amd_icd64.json"
in2() { HOME="$h2" XDG_DATA_HOME="$h2/.local/share" VICTORY_PROTON_ICD_DIRS="${ICD2:-$icd2/radv}" run_layer "$@"; }
order() { cut -f2 <<<"$1" | xargs -d '\n' -n 1 basename | paste -sd '|'; }
out=$(in2 --list-protons --card-kind amd)
same "$(order "$out")" 'GE-Proton11-16|proton-cachyos-11.0-20261125-slr|Proton - Experimental|Proton 11.0|Proton 9.0|proton-cachyos-11.0-20261001-slr|GE-Proton11-3' 'AMD with RADV: FSR 4 first (the fixed GE-Proton before the others), then Experimental, then stable; the ones that crash RADV last'
has "$out" $'GE-Proton11-16\t'"$c2/GE-Proton11-16"$'\t\tfsr4' 'the list says fsr4'
has "$out" $'GE-Proton11-3\t'"$c2/GE-Proton11-3"$'\t\tradv-bad' 'and radv-bad'
out=$(in2 --list-protons --card-kind nvidia)
same "$(order "$out" | cut -d '|' -f 1-4)" 'Proton - Experimental|GE-Proton11-16|Proton 11.0|Proton 9.0' 'NVIDIA: Experimental, then a GE-Proton with the shader fix, then stable Proton by version'
hasnt "$out" 'fsr4' 'no FSR 4 note off AMD'
hasnt "$out" 'radv-bad' 'nor a RADV one'
out=$(ICD2="$icd2/amdvlk" in2 --list-protons --card-kind amd)
hasnt "$out" 'radv-bad' 'AMD with AMDVLK only: nothing passed over for RADV'
same "$(order "$out" | cut -d '|' -f 1)" 'GE-Proton11-16' 'and FSR 4 still first'
out=$(VK_DRIVER_FILES="$icd2/amdvlk/amd_icd64.json" in2 --list-protons --card-kind amd)
hasnt "$out" 'radv-bad' 'VK_DRIVER_FILES naming AMDVLK: not RADV'
out=$(AMD_VULKAN_ICD=AMDVLK in2 --list-protons --card-kind amd)
hasnt "$out" 'radv-bad' 'AMD_VULKAN_ICD=AMDVLK: not RADV'
fsa="$work/fakesys-amd"; mkdir -p "$fsa/class/drm/card0/device"; printf '0x1002\n' >"$fsa/class/drm/card0/device/vendor"
out=$(VICTORY_PROTON_SYS="$fsa" in2 --list-protons)
same "$(order "$out" | cut -d '|' -f 1)" 'GE-Proton11-16' 'an AMD card found by the kernel: the same order'
out=$(in2 --program "$fork_a" --game "$game" --card-kind amd --print)
has "$out" 'with GE-Proton11-16' 'AMD: the FSR 4 Proton taken'
has "$out" 'GE-Proton11-16 is chosen because on AMD it turns the game' 'and why'
line=$(grep 'Passed over on AMD with RADV' <<<"$out")
has "$line" 'GE-Proton11-3' 'a GE-Proton 11 before 11-16: passed over, and said'
has "$line" 'proton-cachyos-11.0-20261001-slr' 'a proton-cachyos 11.0 before 20261120 too'
hasnt "$line" '20261125' 'a later one not'
has "$out" 'AMD_VULKAN_ICD=RADV' 'AMD: RADV asked for'
has "$out" 'PROTON_FSR4_UPGRADE=1' 'with an FSR 4 Proton: FSR 4 asked for'
hasnt "$out" '  RADV_EXPERIMENTAL=' 'the transfer queue offered, off'
out=$(in2 --program "$fork_a" --game "$game" --card-kind amd --proton "$c2/GE-Proton11-3" --print)
has "$out" 'with GE-Proton11-3' 'one chosen is taken, also where it crashes RADV'
has "$out" 'GE-Proton11-3 crashes on AMD with RADV' 'and that is said'
out=$(in2 --program "$fork_a" --game "$game" --card-kind amd --proton "$s2/Proton - Experimental" --print)
hasnt "$out" 'PROTON_FSR4_UPGRADE' 'a Proton without FSR 4: not asked for'
out=$(in2 --program "$fork_a" --game "$game" --card-kind nvidia --print)
has "$out" 'with proton-11.0-20261123b' 'NVIDIA: Proton Experimental taken'
hasnt "$out" 'is chosen because' 'without a word on FSR 4'
has "$out" 'PROTON_FORCE_NVAPI=1' 'NVIDIA: NVAPI'
has "$out" 'VKD3D_FILTER_DEVICE_NAME=NVIDIA' 'NVIDIA: the card for vkd3d-proton'
has "$out" 'DXVK_FILTER_DEVICE_NAME=NVIDIA' 'and for DXVK'
# A runtime of larp's line: its own defaults where its program names them.
lp="$work/forks/kin-line"; mkdir -p "$lp"
make_pe_gui "$lp/palmline.exe" 'Run an Xbox Series title' PALMLINE_DATA_DIR PALMLINE_CACHE_DIR PALMLINE_AMD_GLASS_PREPASS PALMLINE_PIPELINE_BLOBS PALMLINE_DSTORAGE_WORKERS PALMLINE_DSTORAGE_STAGING_MB
fp16="$work/fproc16"; mkdir -p "$fp16"; printf 'MemTotal:       16000000 kB\nMemAvailable:   15000000 kB\n' >"$fp16/meminfo"
out=$(VICTORY_PROTON_PROC="$fp16" in2 --program "$lp" --game "$game" --card-kind amd --print)
has "$out" 'PALMLINE_AMD_GLASS_PREPASS=1' 'AMD with RADV: the glass shader kept'
has "$out" 'VKD3D_CONFIG=pipeline_library_app_cache' 'its pipelines in its own cache'
has "$out" 'PALMLINE_DSTORAGE_WORKERS=4' 'DirectStorage workers, no more than its own default for 16 GB'
has "$out" 'PALMLINE_DSTORAGE_STAGING_MB=128' 'and a staging buffer of 128 MB'
out=$(ICD2="$icd2/amdvlk" in2 --program "$lp" --game "$game" --card-kind amd --print)
hasnt "$out" 'GLASS_PREPASS=1' 'AMD with AMDVLK: the glass shader left to the runtime'
out=$(in2 --program "$lp" --game "$game" --card-kind nvidia --set PALMLINE_PIPELINE_BLOBS=0 --set PALMLINE_DSTORAGE_WORKERS=10 --print)
hasnt "$out" 'pipeline_library_app_cache' 'PIPELINE_BLOBS=0: no app cache'
has "$out" 'PALMLINE_DSTORAGE_WORKERS is 10 already' 'a number given is kept'
out=$(in2 --program "$lp" --game "$game" --card-kind nvidia --print)
has "$out" 'VKD3D_CONFIG=no_descriptor_heap,pipeline_library_app_cache' 'two defaults for VKD3D_CONFIG go in together'
hasnt "$out" 'GLASS_PREPASS=1' 'off AMD: no glass shader setting'

echo "-- folders umu's container is to reach"
out=$(PRESSURE_VESSEL_FILESYSTEMS_RW='/srv/games:/home/x:/usr/lib' run_layer --program "$fork_a" --game "$game" --print)
has "$out" 'PRESSURE_VESSEL_FILESYSTEMS_RW=/srv/games' 'a folder named there already stays'
hasnt "$out" '/srv/games:/home/x' 'the home folder and the system'"'"'s are not named (the container has them)'
has "$out" 'Opened to umu' 'and it is said'
out=$(run_layer --program "$fork_a" --game "$game" --print)
hasnt "$out" 'PRESSURE_VESSEL_FILESYSTEMS_RW' 'all in the container already: nothing named'
out=$(run_layer --program "$fork_a" --game "$game" --runner proton --print)
hasnt "$out" 'PRESSURE_VESSEL_FILESYSTEMS_RW=' 'Proton without umu: none'

echo "-- the screen kept awake while the game runs"
xb="$work/xbin"; mkdir -p "$xb" "$work/xrun"
# shellcheck disable=SC2016 # (the stand-in's own lines)
{ printf '#!/usr/bin/env bash\necho "$*" >>"$XSET_LOG"\n'
  printf 'if [ "$1" = q ]; then printf %s "  timeout:  600    cycle:  600" "  DPMS is Enabled"; fi\n' "'%s\\n'"; } >"$xb/xset"
# shellcheck disable=SC2016 # (the stand-in's own lines)
{ printf '#!/usr/bin/env bash\necho "$*" >"$INHIBIT_LOG"\n'
  printf 'while [ $# -gt 0 ]; do case "$1" in --inhibit | --reason) shift 2 ;; *) break ;; esac; done\nexec "$@"\n'; } >"$xb/gnome-session-inhibit"
chmod +x "$xb/xset" "$xb/gnome-session-inhibit"
awake() { DISPLAY=:9 XDG_RUNTIME_DIR="$work/xrun" XSET_LOG="$work/xset.log" INHIBIT_LOG="$work/inhibit.log" FAKE_EXIT=0 PATH="$xb:$bin:$wbin:/usr/bin:/bin" "$layer" --program "$fork_a" --game "$game" --direct-stdio "$@" 2>&1; }
rm -f "$work/xset.log"; out=$(awake)
same "$(cat "$work/xset.log" 2>/dev/null)" '' 'X11 without a desktop, not asked: the X server'"'"'s settings left alone'
has "$out" 'The screen may go dark during cutscenes' 'and what may happen is said'
has "$out" 'PLAY › Preparation › Screen › "Keep the screen on under X11" (or --keep-awake-xset)' 'with how to ask for it'
rm -f "$work/xset.log"; out=$(awake --keep-awake-xset)
has "$out" 'The screen stays on while the game runs (xset' '--keep-awake-xset: the screensaver and DPMS off'
same "$(paste -sd '|' "$work/xset.log")" 'q|s off|-dpms|s 600 600|+dpms' 'and put back as they were'
same "$(ls -A "$work/xrun")" '' 'nothing left behind'
hasnt "$out" 'may go dark' 'and no warning'
rm -f "$work/xset.log"; out=$(VICTORY_PROTON_KEEP_AWAKE_XSET=1 awake)
same "$(paste -sd '|' "$work/xset.log")" 'q|s off|-dpms|s 600 600|+dpms' 'VICTORY_PROTON_KEEP_AWAKE_XSET=1: the same'
rm -f "$work/xset.log"; out=$(awake --no-keep-awake --keep-awake-xset)
same "$(cat "$work/xset.log" 2>/dev/null)" '' '--no-keep-awake: left alone'
hasnt "$out" 'may go dark' 'and nothing said'
rm -f "$work/xset.log"; out=$(VICTORY_PROTON_KEEP_AWAKE=0 awake --keep-awake-xset)
same "$(cat "$work/xset.log" 2>/dev/null)" '' 'VICTORY_PROTON_KEEP_AWAKE=0: left alone'
rm -f "$work/xset.log"; out=$(LARP_LINUX_INHIBIT_IDLE=Off awake --keep-awake-xset)
same "$(cat "$work/xset.log" 2>/dev/null)" '' 'larp'"'"'s own switch for it (LARP_LINUX_INHIBIT_IDLE=off): left alone'
printf '99999999 - :9 300 300 1\n' >"$work/xrun/victory-proton-xset-_9"
rm -f "$work/xset.log"; out=$(awake --no-keep-awake)
same "$(paste -sd '|' "$work/xset.log")" 's 300 300|+dpms' 'what a killed start changed is put back at the next'
same "$(ls -A "$work/xrun")" '' 'and its note removed'
rm -f "$work/xset.log" "$work/inhibit.log"; out=$(XDG_CURRENT_DESKTOP=ubuntu:GNOME awake)
has "$out" 'The screen stays on while the game runs (gnome-session-inhibit' 'GNOME: its inhibitor'
has "$(cat "$work/inhibit.log" 2>/dev/null)" '--inhibit idle' 'asked to keep the session from idling'
hasnt "$(cat "$work/xset.log" 2>/dev/null)" 's off' 'and the X server left alone'
hasnt "$out" 'may go dark' 'and no warning'
rm -f "$work/xset.log"; out=$(XDG_CURRENT_DESKTOP=ubuntu:GNOME awake --keep-awake-xset)
hasnt "$(cat "$work/xset.log" 2>/dev/null)" 's off' 'GNOME with --keep-awake-xset: the inhibitor, not xset'
for _ in 1 2 3 4 5; do pgrep -f 'while kill -0' >/dev/null || break; sleep 1; done
if pgrep -f 'while kill -0' >/dev/null; then bad 'the inhibitor outlasts the game'; else ok 'the inhibitor ends with the game'; fi
out=$(XDG_CURRENT_DESKTOP=KDE awake)
has "$out" 'kde-inhibit is not installed' 'KDE without kde-inhibit: said'
has "$out" 'The screen may go dark during cutscenes' 'and on X11 the box to tick'
out=$(awake --lang de)
has "$out" 'SPIELEN › Vorbereitung › Bildschirm › „Bildschirm unter X11 anlassen“' 'in German, by the window'"'"'s names'

echo "-- Palmline Launcher (LAUNCHER_EDITION=palmline)"
both="$work/forks/both"; mkdir -p "$both"
make_pe "$both/victory.exe" '\x64\x86' VICTORY_DATA_DIR
make_pe_gui "$both/palmline.exe" 'Run an Xbox Series title' PALMLINE_DATA_DIR PALMLINE_CACHE_DIR
out=$(run_layer --program "$both" --game "$game" --print)
has "$out" "$both/victory.exe" 'VIctory Launcher takes victory.exe first'
out=$(LAUNCHER_EDITION=palmline run_layer --program "$both" --game "$game" --print)
has "$out" "$both/palmline.exe" 'Palmline Launcher takes only palmline.exe'
hasnt "$out" 'victory.exe' 'and names no victory.exe'
hasnt "$out" 'VIctory' 'and no VIctory'
has "$out" '/palmline-launcher/' 'its own data folder'
hasnt "$out" '/victory-launcher/' 'not VIctory Launcher'"'"'s'
onlyv="$work/forks/only-victory"; mkdir -p "$onlyv"; make_pe "$onlyv/victory.exe" '\x64\x86' VICTORY_DATA_DIR
out=$(LAUNCHER_EDITION=palmline run_layer --program "$onlyv" --game "$game" --print)
has "$out" "The fork's program is not there: $onlyv" 'a folder without palmline.exe is not taken'
hasnt "$out" "$onlyv/victory.exe" 'its victory.exe neither'
for k in nvidia amd; do
  out=$(LAUNCHER_EDITION=palmline in2 --program "$lp" --game "$game" --card-kind "$k" --print)
  hasnt "$out" 'VIctory' "$k: the lines name no VIctory"
  hasnt "$out" 'larp' "$k: and no larp"
  out=$(LAUNCHER_EDITION=palmline in2 --program "$lp" --game "$game" --card-kind "$k" --defaults)
  hasnt "$out" 'VIctory' "$k: the defaults' reasons name no VIctory"
  hasnt "$out" 'larp' "$k: and no larp"
done

echo "-- stop"
FAKE_SLEEP=30 PATH="$bin:/usr/bin:/bin" VICTORY_PROTON_GRACE=2 "$layer" --program "$fork_a" --game "$game" >"$work/stop.txt" 2>&1 &
lp=$!
for _ in $(seq 1 100); do grep -q 'LIMIT' "$work/stop.txt" 2>/dev/null && break; sleep 0.1; done
kill -TERM "$lp"; wait "$lp"; echo "rc=$?" >>"$work/stop.txt"
out=$(cat "$work/stop.txt")
has "$out" 'Asked to end' 'a TERM is said'
has "$out" 'FAKE-GOT-TERM' 'and passed to the program'
has "$out" 'rc=143' 'the code is the program'"'"'s'
# (The launcher gone while a step runs, as the launcher starts one: its mark in the environment,
# and TERM when its parent goes. The step ends what it started, and nothing with the mark is left.)
if setpriv --help 2>&1 | grep -q -- '--pdeathsig'; then
  mark="test-$$-gone"
  bash -c 'VICTORY_PROTON_LAUNCHER_MARK="$1" FAKE_SLEEP=30 PATH="$2" VICTORY_PROTON_GRACE=2 setpriv --pdeathsig TERM "$3" --program "$4" --game "$5" --prepare shaders >"$6" 2>&1 & exec sleep 30' \
    _ "$mark" "$bin:/usr/bin:/bin" "$layer" "$fork_a" "$game" "$work/gone.txt" &
  starter=$!
  for _ in $(seq 1 100); do grep -q 'LIMIT' "$work/gone.txt" 2>/dev/null && break; sleep 0.1; done
  kill -KILL "$starter"; wait "$starter" 2>/dev/null
  for _ in $(seq 1 100); do grep -q -s -z -x -F "VICTORY_PROTON_LAUNCHER_MARK=$mark" /proc/[0-9]*/environ || break; sleep 0.1; done
  out=$(cat "$work/gone.txt")
  has "$out" "ENV VICTORY_PROTON_LAUNCHER_MARK=$mark" "the launcher's mark reaches the runner"
  has "$out" 'FAKE-GOT-TERM' 'the launcher gone: the step is told to end, and passes it on'
  same "$(grep -l -s -z -x -F "VICTORY_PROTON_LAUNCHER_MARK=$mark" /proc/[0-9]*/environ)" '' 'and nothing with its mark runs on'
else
  echo "  (setpriv without --pdeathsig: the launcher gone not tried)"
fi

echo "-- the saves' folder: every shape"
s="$work/shapes"; u=0009000000000001
# (A container's version holds files, as a real save's does.)
mk() { mkdir -p "$s/$1"; case "$1" in */v1) printf 'save' >"$s/$1/0" ;; esac; }
cont='Slot~0123456789ABCDEF/v1'
mk "ok/1A2B3C4D/saves/$u/default/$cont"
mk "user/1A2B3C4D/saves/0009000000000002/default/$cont"
mk empty
mk "deeper/inner/1A2B3C4D/saves/$u/default/$cont"
mk "above-title/saves/$u/default/$cont"
mk "above-saves/$u/default/$cont"
mk "above-user/default/$cont"
mk "above-config/$cont"
mk "several/a/1A2B3C4D/saves/$u/default/$cont"; mk "several/b/1A2B3C4D/saves/$u/default/$cont"
mk none; : >"$s/none/readme.txt"
mk "stray/1A2B3C4D/saves/$u/default/$cont"; mk "stray/old/1A2B3C4D/saves/$u/default/$cont"
mk "fresh/1A2B3C4D/saves"; mk "fresh/x/1A2B3C4D/saves/$u/default/$cont"
want=(ok:'ok||||' user:'user||||' empty:'empty||||' deeper:'deeper|/inner||inner|' above-title:'above||title|saves|'
      above-saves:"above||saves|$u|" above-user:'above||user|default|' above-config:'above||config|Slot~0123456789ABCDEF|'
      several:'several|||a, b|' none:'none||||' stray:'ok||||old' fresh:'deeper|/x||x|')
for w in "${want[@]}"; do
  name=${w%%:*}; expect=${w#*:}
  same "$(run_layer --save-shape "$s/$name")" "$expect" "shape: $name"
done
out=$(run_layer --program "$fork_a" --game "$game" --data "$s/deeper" --print)
has "$out" 'The game'"'"'s saves lie in the subfolder "inner" here' 'deeper: the Windows words'
has "$out" "VICTORY_DATA_DIR=Z:${s//\//\\}\\deeper\\inner" 'deeper: the inner folder is passed'
out=$(run_layer --program "$fork_a" --game "$game" --data "$s/above-saves" --print)
has "$out" 'The game will find no saved game here: it expects "above-saves\<title id>\saves\0009000000000001\<configuration>\<container>", and here the user'"'"'s folder ("0009000000000001") lies directly in the folder.' 'above: the Windows words'
out=$(run_layer --program "$fork_a" --game "$game" --data "$s/several" --print)
has "$out" 'Several folders in here hold saved games (a, b)' 'several: the Windows words'
out=$(run_layer --program "$fork_a" --game "$game" --data "$s/user" --print)
has "$out" "another user's folder (0009000000000002)" 'user: the Windows words'
out=$(run_layer --program "$fork_a" --game "$game" --data "$s/stray" --print)
has "$out" 'There is one more saved game in this folder (old)' 'stray: the Windows words'
out=$(run_layer --program "$fork_a" --game "$game" --data "$s/none" --print)
has "$out" 'No saved game was found in this folder' 'none: the Windows words'

echo
echo "passed $pass, failed $failed"
[ "$failed" = 0 ]
