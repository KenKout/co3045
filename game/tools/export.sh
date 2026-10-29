#!/usr/bin/env bash
# Builds Windows, Linux and Web releases into ./build and zips them.
# Usage (from repo root): bash game/tools/export.sh    (needs `godot` 4.7.2 + export templates)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
G="${GODOT:-godot}"
export GODOT_SILENCE_ROOT_WARNING=1
cd "$ROOT/game"
rm -rf "$ROOT/build"
mkdir -p "$ROOT/build/windows" "$ROOT/build/linux" "$ROOT/build/web"
"$G" --headless --import >/dev/null 2>&1 || true
for preset in "Windows Desktop" "Linux" "Web"; do
  echo "exporting $preset"
  "$G" --headless --export-release "$preset" >/dev/null 2>&1
done
echo "smoke-testing the Linux build"
if "$ROOT/build/linux/Ganh.x86_64" --headless -- --solo=1 --bot --quit-after=6 2>&1 | grep -q "SCRIPT ERROR"; then
  echo "Linux build has script errors; aborting" >&2
  exit 1
fi
cp "$ROOT/README.md" "$ROOT/CREDITS.md" "$ROOT/build/windows/"
cp "$ROOT/README.md" "$ROOT/CREDITS.md" "$ROOT/build/linux/"
cd "$ROOT/build"
(cd windows && zip -qr ../Ganh-windows-x86_64.zip .)
(cd linux && zip -qr ../Ganh-linux-x86_64.zip .)
(cd web && zip -qr ../Ganh-web.zip .)
ls -lh "$ROOT/build"/*.zip
