#!/usr/bin/env bash
# victory-proton with a real Proton, started as umu-run starts it: `proton waitforexitandrun
# <program>`, which runs the program through Proton's steam.exe (here without umu's container).
# The stand-in Windows program (tests/probe.c) writes to stdout and stderr; its lines must come
# through the file it is started with (cmd and a batch file). With --direct-stdio it is said
# whether they come at all. Where an X display and xwininfo are there, the windows open while
# it runs are listed (a console window of Wine's should not stay).
#   tests/proton-test.sh <Proton folder> [path to victory-proton]
set -u
here=$(cd "$(dirname "$0")" && pwd)
proton=$(realpath "${1:?the folder of a Proton}")
layer=$(realpath "${2:-$here/../proton/victory-proton}")
[ -f "$proton/proton" ] || { echo "not a Proton folder: $proton"; exit 1; }
command -v x86_64-w64-mingw32-gcc >/dev/null || { echo "x86_64-w64-mingw32-gcc is not installed: test not run"; exit 0; }
work=$(mktemp -d)
trap '"$proton/files/bin/wineserver" -k 2>/dev/null; rm -rf "$work"' EXIT
mkdir -p "$work/fork" "$work/game" "$work/bin"
x86_64-w64-mingw32-gcc -O2 -o "$work/fork/victory.exe" "$here/probe.c" || exit 1
printf 'MZ' >"$work/game/game_scarlett_master.exe"; printf 'RPF8' >"$work/game/appdata0.rpf"
cat >"$work/bin/umu-run" <<'EOF'
#!/usr/bin/env bash
# As umu-run calls Proton (without its container).
mkdir -p "$WINEPREFIX"
export STEAM_COMPAT_DATA_PATH="$WINEPREFIX" STEAM_COMPAT_CLIENT_INSTALL_PATH="$WINEPREFIX"
# (A game id for GE-Proton's fixes: without one they take the last number in the prefix's path,
# and a path without one stops them. umu-run gives UMU_ID, but with it GE-Proton expects umu's
# container, with its 32-bit loader, which this test does not have.)
export SteamAppId=0
exec python3 "$PROTONPATH/proton" waitforexitandrun "$@"
EOF
chmod +x "$work/bin/umu-run"
mkdir -p "$work/data/umu/x"
export XDG_DATA_HOME="$work/data" PROTONPATH="$proton"
fail=0
check() { if grep -q -F -- "$2" <<<"$1"; then echo "  ok    $3"; else echo "  FAIL  $3 (wanted: $2)"; fail=1; fi; }
echo "victory-proton with $(proton_v=$(cat "$proton/version"); echo "$proton_v") through steam.exe"
windows() { if [ -n "${DISPLAY:-}" ] && command -v xwininfo >/dev/null; then xwininfo -root -tree 2>/dev/null | grep -E '^\s+0x' | grep -v -E '"(has no name)"|^\s+0x[0-9a-f]+ \(has no name\)' | sed 's/^ */        | window: /' | head -10; fi; }
t0=$(date +%s.%N)
PATH="$work/bin:/usr/bin:/bin" "$layer" --fork probe --program "$work/fork" --game "$work/game" --set VICTORY_PROBE_EXIT=3 --set VICTORY_PROBE_SECONDS=4 >"$work/out.txt" 2>&1 &
lp=$!
for _ in $(seq 1 300); do grep -q 'a line on stderr' "$work/out.txt" 2>/dev/null && break; kill -0 "$lp" 2>/dev/null || break; sleep 0.2; done
echo "  info  windows open while the program runs:"; windows
wait "$lp"; rc=$?
# (When the start ended, and whether the program still ran then: a runner that comes back
# before the program has ended leaves its lines and its code behind.)
t1=$(date +%s.%N)
still=$(pgrep -f 'fork.victory\.exe' | wc -l)
for _ in $(seq 1 100); do pgrep -f 'fork.victory\.exe' >/dev/null || break; sleep 0.2; done
t2=$(date +%s.%N)
plog=$(find "$work/data/victory-launcher/logs" -name 'program-*.log' 2>/dev/null | head -n 1)
tl=$(stat -c %.Y "$plog" 2>/dev/null || echo "$t0")
awk -v t0="$t0" -v t1="$t1" -v t2="$t2" -v tl="$tl" -v s="$still" 'BEGIN { printf "  info  the start took %.1f s; the program still ran then: %s process(es); it ended %.1f s later; its file was last written %.1f s after the start began\n", t1 - t0, s, t2 - t1, tl - t0 }'
out=$(cat "$work/out.txt")
printf '%s\n' "$out" | grep -E 'probe:|fps|Runner|ended' | sed 's/^/        | /' | head -30
check "$out" 'probe: a line on stdout' 'through steam.exe: the program'"'"'s stdout comes through its file'
check "$out" 'probe: a line on stderr' 'and its stderr'
check "$out" '26.5 fps, 40.0 ms/frame' 'and the frame rates'
if [ "$rc" = 3 ]; then echo "  ok    the exit code 3 came back through Proton and cmd"; else echo "  info  exit code $rc came back through Proton and cmd (the program's was 3)"; fi
if [ "$fail" = 1 ]; then
  # (What there is to look at: the layer's output, the batch file, the program's file, the log.)
  echo "  info  the layer said:"; tail -n 40 "$work/out.txt" | sed 's/^/        | /'
  for f in "$work"/data/victory-launcher/logs/start-*.cmd "$work"/data/victory-launcher/logs/program-*.log; do
    [ -f "$f" ] && { echo "  info  ${f##*/}:"; head -c 2000 "$f" | sed 's/^/        | /'; }
  done
  echo "  info  the session log's last lines:"; tail -n 25 "$work/data/victory-launcher/logs/last.log" 2>/dev/null | sed 's/^/        | /'
fi
sleep 2
echo "  info  windows open after it ended:"; windows
out=$(PATH="$work/bin:/usr/bin:/bin" "$layer" --fork probe --direct-stdio --program "$work/fork" --game "$work/game" 2>&1)
if grep -q 'a line on stderr' <<<"$out"; then echo "  info  --direct-stdio through steam.exe: the program's stderr comes into the pipe here"; else echo "  info  --direct-stdio through steam.exe: the program's stderr does NOT come into the pipe here"; fi
if grep -q 'a line on stdout' <<<"$out"; then echo "  info  --direct-stdio through steam.exe: its stdout comes into the pipe here"; else echo "  info  --direct-stdio through steam.exe: its stdout does NOT come into the pipe here"; fi
exit "$fail"
