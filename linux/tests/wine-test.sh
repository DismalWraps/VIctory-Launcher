#!/usr/bin/env bash
# victory-proton with a real Wine (the system's `wine`, the last-resort runner) and a stand-in
# Windows program (tests/probe.c): the Windows paths it is given must be folders that are
# there, a file written to the data folder must appear in the Linux folder, its lines on stdout
# and on stderr (the frame rates among them) must come through the file it is started with
# (cmd and a batch file), the exit code must come back, and a TERM must end it. Needs wine and
# x86_64-w64-mingw32-gcc; uses a data folder of its own (no prefix of the real one is touched).
#   tests/wine-test.sh [path to victory-proton]
set -u
here=$(cd "$(dirname "$0")" && pwd)
layer=$(realpath "${1:-$here/../proton/victory-proton}")
command -v wine >/dev/null || { echo "wine is not installed: test not run"; exit 0; }
command -v x86_64-w64-mingw32-gcc >/dev/null || { echo "x86_64-w64-mingw32-gcc is not installed: test not run"; exit 0; }
work=$(mktemp -d)
trap 'WINEPREFIX="$work/data/victory-launcher/prefixes/probe/wine" wineserver -k 2>/dev/null; rm -rf "$work"' EXIT
mkdir -p "$work/fork with blank" "$work/game folder" "$work/saves/my ü save"
x86_64-w64-mingw32-gcc -O2 -o "$work/fork with blank/victory.exe" "$here/probe.c" || exit 1
printf 'MZ' >"$work/game folder/game_scarlett_master.exe"; printf 'RPF8' >"$work/game folder/appdata0.rpf"
printf '<Game><TitleId>1A2B3C4D</TitleId></Game>' >"$work/game folder/MicrosoftGame.config"
export XDG_DATA_HOME="$work/data" WINEDEBUG=-all
fail=0
check() { if grep -q -F -- "$2" <<<"$1"; then echo "  ok    $3"; else echo "  FAIL  $3 (wanted: $2)"; fail=1; fi; }
wpath="$(dirname "$(command -v wine)"):/usr/bin:/bin"
echo "victory-proton with $(wine --version)"
out=$(PATH="$wpath" "$layer" --runner wine --fork probe --program "$work/fork with blank" --game "$work/game folder" \
      --data "$work/saves/my ü save" --set VICTORY_OUTPUT=1920x1080 --set VICTORY_PROBE_EXIT=3 -- '50% more' 2>&1)
rc=$?
printf '%s\n' "$out" | sed 's/^/        | /' | grep -v 'Vulkan device' | head -n 70
check "$out" 'probe: VICTORY_DATA_DIR is a folder that is there' 'the saves folder (with ü) as Z:\… is a folder under Wine'
check "$out" 'probe: VICTORY_CACHE_DIR is a folder that is there' 'the cache folder too'
check "$out" 'probe: the title Z:' 'the title passed as Z:\…'
check "$out" 'game_scarlett_master.exe is there' 'and found under Wine'
check "$out" 'probe: VICTORY_OUTPUT = 1920x1080' 'a setting arrives'
check "$out" 'probe: arg 4 = 50% more' 'an argument with a blank and a % arrives whole through cmd'
check "$out" 'probe: a line on stdout' 'the program'"'"'s stdout comes through its file'
check "$out" 'probe: a line on stderr' 'its stderr too'
check "$out" '26.5 fps, 40.0 ms/frame' 'the frame rates (on stderr) reach the output'
if [ -f "$work/saves/my ü save/probe.txt" ]; then echo "  ok    the file written in Wine is in the Linux folder"; else echo "  FAIL  the file written in Wine is not in the Linux folder"; fail=1; fi
if [ "$rc" = 3 ]; then echo "  ok    the exit code 3 came back through cmd"; else echo "  FAIL  exit code $rc, not 3"; fail=1; fi
if grep -q '^#arch=win64' "$work/data/victory-launcher/prefixes/probe/wine/system.reg"; then echo "  ok    the prefix is 64-bit"; else echo "  FAIL  the prefix is not 64-bit"; fail=1; fi
log=$(readlink -f "$XDG_DATA_HOME/victory-launcher/logs/last.log")
check "$(cat "$log")" '26.5 fps, 40.0 ms/frame' 'the frame rates are in the session log'

echo "-- through cmd and a file (--via-cmd)"
out=$(PATH="$wpath" "$layer" --runner wine --fork probe --via-cmd --program "$work/fork with blank" --game "$work/game folder" \
      --data "$work/saves/my ü save" --set VICTORY_PROBE_EXIT=3 -- '50% more' 2>&1)
rc=$?
check "$out" 'probe: a line on stderr' 'its stderr through the file'
check "$out" 'probe: a line on stdout' 'its stdout through the file'
check "$out" 'probe: arg 4 = 50% more' 'an argument with a blank and a % arrives whole through cmd'
check "$out" 'probe: VICTORY_DATA_DIR is a folder that is there' 'the folder with ü through cmd'
if [ "$rc" = 3 ]; then echo "  ok    the exit code 3 came back through cmd"; else echo "  FAIL  exit code $rc through cmd, not 3"; fail=1; fi
plog=$(find "$XDG_DATA_HOME/victory-launcher/logs" -name 'program-*.log' | head -n 1)
check "$(cat "$plog")" '26.5 fps' 'the program'"'"'s file is complete at the end'

echo "-- from a terminal (a pseudo-terminal)"
# (Wine by itself, with the terminal as stdin and its output into a file: where do the
# program's lines go?)
script -qec "env WINEPREFIX=\"$work/data/victory-launcher/prefixes/probe/wine\" wine \"$work/fork with blank/victory.exe\" >\"$work/pipe.txt\" 2>&1" "$work/tty.txt" >/dev/null 2>&1
if grep -q 'a line on stderr' "$work/pipe.txt"; then where='into the pipe'; else where='not into the pipe'; fi
if grep -q 'a line on stderr' "$work/tty.txt"; then where="$where; to the terminal"; fi
echo "  info  Wine $(wine --version) with a terminal as stdin: the program's stderr goes $where"
script -qec "env PATH=\"$wpath\" XDG_DATA_HOME=\"$XDG_DATA_HOME\" \"$layer\" --runner wine --fork probe --program \"$work/fork with blank\" --game \"$work/game folder\"" "$work/tty2.txt" >/dev/null 2>&1
log=$(readlink -f "$XDG_DATA_HOME/victory-launcher/logs/last.log")
check "$(cat "$log")" 'probe: a line on stderr' 'started from a terminal: the stderr lines are in the session log'
check "$(cat "$log")" '26.5 fps' 'and the frame rates'

# A TERM while it runs: asked to end, then ended with its prefix (wineserver -k).
PATH="$wpath" VICTORY_PROTON_GRACE=2 "$layer" --runner wine --fork probe --program "$work/fork with blank" --game "$work/game folder" \
  --set VICTORY_PROBE_SECONDS=60 >"$work/stop.txt" 2>&1 &
lp=$!
for _ in $(seq 1 150); do grep -q 'a line on stderr' "$work/stop.txt" 2>/dev/null && break; sleep 0.2; done
check "$(cat "$work/stop.txt")" 'a line on stderr' 'a running program'"'"'s lines arrive while it runs'
kill -TERM "$lp"; wait "$lp"; echo "rc=$?" >>"$work/stop.txt"
sleep 1
check "$(cat "$work/stop.txt")" 'Asked to end' 'a TERM is said'
if pgrep -f 'fork with blank/victory.exe|victory.exe' >/dev/null; then echo "  FAIL  the program still runs after the TERM"; fail=1; else echo "  ok    nothing of it runs after the TERM"; fi
exit "$fail"
