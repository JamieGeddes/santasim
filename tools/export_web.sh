#!/bin/sh
# Builds the browser version into build/web. Needs Godot and its web export templates.
# Usage: tools/export_web.sh   (set GODOT to use a particular binary)
set -eu
cd "$(dirname "$0")/.."
godot="${GODOT:-godot}"
out=build/web
mkdir -p "$out"
rm -f "$out"/index.*
"$godot" --headless --path . --import
"$godot" --headless --path . --export-release Web "$out/index.html"
for file in index.html index.js index.wasm index.pck; do
	test -s "$out/$file" || { echo "Export failed: $out/$file is missing" >&2; exit 1; }
done
# The font, model and engine licences ask for their notices to travel with the game.
mkdir -p "$out/licences"
cp assets/licences/* "$out/licences/"
