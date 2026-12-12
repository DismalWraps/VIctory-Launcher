#!/usr/bin/env bash
# Builds VIctory Launcher for Linux as one AppImage, in one go:
#   ./build.sh            checks, tests, builds, packs: dist/VIctory-Launcher-<version>-x86_64.AppImage
#   ./build.sh --no-tests skips the tests
# Runs on any x86-64 Linux (and in WSL) with Rust (rustup), curl, tar, xz and sha256sum.
# The tools it takes beyond those are pinned by version and SHA-256 and fetched once into
# $VICTORY_BUILD_DIR (default ~/.cache/victory-launcher-build): zig (the linker for an old C
# library), cargo-zigbuild, appimagetool and the AppImage runtime. A file with another checksum
# is not taken.
#
# The program is linked against glibc 2.28 (Debian 10, Ubuntu 20.04, RHEL 8 and everything
# newer), whatever the build machine has: a program runs only where the C library is at least as
# new as the one it was linked against. The window's own libraries (OpenGL or EGL, X11 or
# Wayland, xkbcommon) are opened at run time from the system and are not packed: a launcher
# that packed its GUI libraries got white windows on some distributions.
# GPL-3.0-or-later.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
work=${VICTORY_BUILD_DIR:-$HOME/.cache/victory-launcher-build}
tools="$work/tools"
tests=1; fetch_only=0; edition=victory
while [ $# -gt 0 ]; do
  case "$1" in
    --no-tests) tests=0 ;;
    --fetch-only) fetch_only=1 ;;   # only fetch (and check) the pinned tools, build nothing
    # The edition: Palmline Launcher (only Palmline, no list of forks, no downloads of forks),
    # the same program with launcher-edition.txt beside it: dist/Palmline-Launcher-<version>-x86_64.AppImage
    --edition) [ $# -ge 2 ] || { echo "--edition needs victory or palmline" >&2; exit 64; }; edition=$2; shift ;;
    *) echo "unknown option: $1" >&2; exit 64 ;;
  esac
  shift
done
case "$edition" in victory|palmline) ;; *) echo "unknown edition: $edition (victory, palmline)" >&2; exit 64 ;; esac

RUST_VERSION=1.90.0
GLIBC=2.28
ZIG_VERSION=0.14.1
ZIG_URL=https://ziglang.org/download/0.14.1/zig-x86_64-linux-0.14.1.tar.xz
ZIG_SHA256=24aeeec8af16c381934a6cd7d95c807a8cb2cf7df9fa40d359aa884195c4716c
CARGO_ZIGBUILD_VERSION=0.24.1
APPIMAGETOOL_URL=https://github.com/AppImage/appimagetool/releases/download/1.9.1/appimagetool-x86_64.AppImage
APPIMAGETOOL_SHA256=ed4ce84f0d9caff66f50bcca6ff6f35aae54ce8135408b3fa33abfc3cb384eb0
RUNTIME_URL=https://github.com/AppImage/type2-runtime/releases/download/20251108/runtime-x86_64
RUNTIME_SHA256=2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d

say() { printf '\n== %s\n' "$*"; }
for t in curl tar xz sha256sum rustup objdump; do
  command -v "$t" >/dev/null || { echo "needed for the build and missing: $t" >&2; exit 1; }
done
mkdir -p "$tools"
fetch() {
  local url=$1 sum=$2 to=$3
  if [ -f "$to" ] && echo "$sum  $to" | sha256sum -c --status; then return; fi
  echo "fetching $url"
  curl -fL --retry 3 -sS -o "$to.part" "$url"
  if ! echo "$sum  $to.part" | sha256sum -c --status; then echo "$url is not the file expected (SHA-256)" >&2; rm -f "$to.part"; exit 1; fi
  mv "$to.part" "$to"
}

say "tools"
if ! rustup toolchain list | grep -q "^$RUST_VERSION"; then
  rustup toolchain install --no-self-update "$RUST_VERSION" --profile minimal >/dev/null
fi
cargo="cargo +$RUST_VERSION"
fetch "$ZIG_URL" "$ZIG_SHA256" "$tools/zig.tar.xz"
fetch "$APPIMAGETOOL_URL" "$APPIMAGETOOL_SHA256" "$tools/appimagetool"
fetch "$RUNTIME_URL" "$RUNTIME_SHA256" "$tools/runtime-x86_64"
if [ "$fetch_only" = 1 ]; then echo "tools fetched into $tools"; exit 0; fi
if [ ! -x "$tools/zig-$ZIG_VERSION/zig" ]; then
  mkdir -p "$tools/zig-$ZIG_VERSION"
  tar -xJf "$tools/zig.tar.xz" -C "$tools/zig-$ZIG_VERSION" --strip-components 1
fi
export PATH="$tools/zig-$ZIG_VERSION:$tools/bin:$PATH"
if ! "$tools/bin/cargo-zigbuild" --version 2>/dev/null | grep -q "$CARGO_ZIGBUILD_VERSION"; then
  $cargo install --locked --quiet cargo-zigbuild --version "$CARGO_ZIGBUILD_VERSION" --root "$tools"
fi
chmod +x "$tools/appimagetool"

version=$(sed -n 's/^version = "\(.*\)"/\1/p' "$here/app/Cargo.toml" | head -n 1)
export CARGO_TARGET_DIR="$work/target"
cd "$here/app"

# No path of the build machine goes into the program: panic locations and file names name the
# crates' sources, which lie under cargo's and rustup's folders and this checkout. Each is
# written under a neutral name instead (/cargo, /rustup, /src, /build), in Rust's code and in
# the C that build scripts compile (ring). CARGO_ENCODED_RUSTFLAGS, as a path may hold a blank.
cargo_home=${CARGO_HOME:-$HOME/.cargo}
rustup_home=${RUSTUP_HOME:-$HOME/.rustup}
us=$'\x1f'
export CARGO_ENCODED_RUSTFLAGS="--remap-path-prefix=$cargo_home=/cargo$us--remap-path-prefix=$rustup_home=/rustup$us--remap-path-prefix=$here=/src$us--remap-path-prefix=$work=/build"
unset RUSTFLAGS
prefix_maps="-ffile-prefix-map=$cargo_home=/cargo -ffile-prefix-map=$rustup_home=/rustup -ffile-prefix-map=$work=/build"
case "$prefix_maps" in
  *" "*" "*" "*" "*) echo "cargo's or rustup's folder or the build folder has a blank in its name: C flags cannot name it; set VICTORY_BUILD_DIR, CARGO_HOME, RUSTUP_HOME to folders without one" >&2; exit 1 ;;
esac
export CFLAGS="${CFLAGS:+$CFLAGS }$prefix_maps" CXXFLAGS="${CXXFLAGS:+$CXXFLAGS }$prefix_maps"

# Whether files hold anything of the machine they were built on: the user's name, the home
# folder, a Windows drive as WSL shows it, the source folder (also as Windows writes it), the
# host's name. Taken from the environment as the build runs; any hit stops the build.
leaks() {
  local needles=() n hits=0 f
  needles+=("$HOME" "/mnt/" "$here" "$work")
  [ -n "${USER:-}" ] && needles+=("$USER")
  [ -n "${LOGNAME:-}" ] && needles+=("$LOGNAME")
  n=$(uname -n 2>/dev/null) && [ -n "$n" ] && needles+=("$n")
  if command -v wslpath >/dev/null 2>&1; then n=$(wslpath -w "$here" 2>/dev/null) && [ -n "$n" ] && needles+=("$n" "${n//\\//}"); fi
  for n in "${needles[@]}"; do
    [ -n "$n" ] || continue
    while IFS= read -r f; do
      echo "the build machine shows in $f" >&2
      hits=$((hits + 1))
    done < <(grep -r -l -a -F -- "$n" "$@" 2>/dev/null)
  done
  [ "$hits" = 0 ]
}

if [ "$tests" = 1 ]; then
  say "tests"
  if command -v shellcheck >/dev/null; then shellcheck "$here/proton/victory-proton" "$here/tests/run-tests.sh" "$here/tests/wine-test.sh" "$here/tests/proton-test.sh" "$here/tests/shots.sh" "$here/build.sh" "$here/packaging/AppRun"; else echo "(shellcheck is not installed: not run)"; fi
  bash "$here/tests/run-tests.sh" "$here/proton/victory-proton"
  bash "$here/tests/wine-test.sh" "$here/proton/victory-proton"
  $cargo test --locked
fi

say "program (glibc $GLIBC)"
$cargo zigbuild --release --locked --target "x86_64-unknown-linux-gnu.$GLIBC"
bin="$CARGO_TARGET_DIR/x86_64-unknown-linux-gnu/release/victory-launcher"
need=$(objdump -T "$bin" | grep -o 'GLIBC_[0-9][0-9.]*' | sed 's/GLIBC_//' | sort -V -u | tail -n 1)
echo "needs glibc $need"
if [ "$(printf '%s\n%s\n' "$need" "$GLIBC" | sort -V | tail -n 1)" != "$GLIBC" ]; then echo "needs a newer glibc than $GLIBC" >&2; exit 1; fi
echo "links: $(objdump -p "$bin" | awk '/NEEDED/{print $2}' | paste -sd' ' -)"

say "AppImage"
app="$work/AppDir"
rm -rf "$app"
# (The edition's name for the desktop, its icon and the file it is packed into.)
if [ "$edition" = palmline ]; then id=palmline-launcher; product=Palmline-Launcher; else id=victory-launcher; product=VIctory-Launcher; fi
mkdir -p "$app/usr/bin" "$app/usr/share/applications" "$app/usr/share/icons/hicolor/256x256/apps" "$app/usr/share/metainfo" "$app/usr/share/doc/$id"
install -m 755 "$bin" "$app/usr/bin/victory-launcher"
install -m 755 "$here/proton/victory-proton" "$app/usr/bin/victory-proton"
[ "$edition" = palmline ] && printf 'palmline\n' >"$app/usr/bin/launcher-edition.txt"
install -m 755 "$here/packaging/AppRun" "$app/AppRun"
install -m 644 "$here/packaging/$id.desktop" "$app/$id.desktop"
install -m 644 "$here/packaging/$id.desktop" "$app/usr/share/applications/$id.desktop"
install -m 644 "$here/assets/$id.png" "$app/$id.png"
install -m 644 "$here/assets/$id.png" "$app/usr/share/icons/hicolor/256x256/apps/$id.png"
if [ -f "$here/assets/$id-512.png" ]; then
  mkdir -p "$app/usr/share/icons/hicolor/512x512/apps"
  install -m 644 "$here/assets/$id-512.png" "$app/usr/share/icons/hicolor/512x512/apps/$id.png"
fi
install -m 644 "$here/packaging/$id.appdata.xml" "$app/usr/share/metainfo/$id.appdata.xml"
install -m 644 "$here/LICENSE" "$here/THIRD-PARTY-NOTICES.md" "$here/assets/fonts/OFL.txt" "$here/assets/fonts/OFL-Barlow.txt" "$app/usr/share/doc/$id/"
[ "$edition" = victory ] && install -m 644 "$here/README.md" "$here/README.de.md" "$app/usr/share/doc/$id/"
# (The save after the prologue, for "Skip prologue", where the tree has one: saves-template/after-prologue.)
if [ -d "$here/saves-template/after-prologue" ]; then
  mkdir -p "$app/usr/share/$id/saves-template"
  cp -r "$here/saves-template/after-prologue" "$app/usr/share/$id/saves-template/"
  echo "save after the prologue packed: saves-template/after-prologue"
fi
ln -s "$id.png" "$app/.DirIcon"
if ! leaks "$app"; then echo "not packed: files above hold names or paths of this machine" >&2; exit 1; fi
echo "no name or path of this machine in the files packed"
# (The same times on every file: the same input gives the same image.)
export SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-$(stat -c %Y "$here/app/Cargo.toml")}
find "$app" -exec touch -h -d "@$SOURCE_DATE_EPOCH" {} +
mkdir -p "$here/dist"
out="$here/dist/$product-$version-x86_64.AppImage"
rm -f "$out"
APPIMAGE_EXTRACT_AND_RUN=1 ARCH=x86_64 "$tools/appimagetool" --no-appstream --runtime-file "$tools/runtime-x86_64" "$app" "$out"
(cd "$here/dist" && sha256sum "$(basename "$out")" >"$(basename "$out").sha256")
{
  echo "${product//-/ } for Linux $version"
  echo "built: $(date -u -d "@$SOURCE_DATE_EPOCH" '+%Y-%m-%d %H:%M UTC') (SOURCE_DATE_EPOCH)"
  echo "rustc: $(rustc "+$RUST_VERSION" --version)"
  echo "zig: $ZIG_VERSION ($ZIG_SHA256)"
  echo "cargo-zigbuild: $CARGO_ZIGBUILD_VERSION"
  echo "appimagetool: 1.9.1 ($APPIMAGETOOL_SHA256)"
  echo "AppImage runtime: type2-runtime 20251108 ($RUNTIME_SHA256)"
  echo "target: x86_64-unknown-linux-gnu, glibc $GLIBC (the program needs $need)"
  echo "program: $(stat -c %s "$bin") bytes, AppImage: $(stat -c %s "$out") bytes"
  cat "$out.sha256"
} >"$here/dist/BUILD-INFO-$product.txt"
cat "$here/dist/BUILD-INFO-$product.txt"
