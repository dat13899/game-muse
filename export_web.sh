#!/bin/bash
# Export Web that tu chinh scene v12 playable nay (khong dung canh web moi).
# Staging toi thieu: chi file runtime dung that. Model/texture goc dong goi
# duoi duoi .dat + include_filter de loader buffer trong main.gd doc duoc
# trong pck (export khong dong goi .glb/.png goc). Tat thread support nen
# host tinh thuong la du, khong can COOP/COEP.
# Dung: ./export_web.sh [output-dir]  (mac dinh ../millbrook-hero-web-build/web)
set -euo pipefail
PROJ="$(cd "$(dirname "$0")" && pwd)"
OUT="${1:-$PROJ/../millbrook-hero-web-build/web}"
GODOT="${GODOT:-$HOME/workspace/tools/godot/Godot_v4.3-stable_linux.x86_64}"
STAGE="$(mktemp -d /tmp/millbrook-hero-web-stage.XXXXXX)"
trap 'rm -rf "$STAGE"' EXIT
mkdir -p "$STAGE/models" "$STAGE/textures_v12" "$STAGE/textures_v2" "$OUT"
cp "$PROJ/project.godot" "$PROJ/main.tscn" "$PROJ/main.gd" "$PROJ/icon.svg" \
   "$PROJ/export_presets.cfg" "$PROJ/grass_tuft.gdshader" \
   "$PROJ/waterfall_flow.gdshader" "$PROJ/tilt_shift.gdshader" "$STAGE/"
cp "$PROJ/models/hero12.glb" "$STAGE/models/hero12.glb.dat"
cp "$PROJ/textures_v12/tuft_blades.png" "$STAGE/textures_v12/tuft_blades.png.dat"
cp "$PROJ/textures_v12/waterfall.png" "$STAGE/textures_v12/waterfall.png.dat"
cp "$PROJ/textures_v2/character.png" "$STAGE/textures_v2/character.png.dat"
"$GODOT" --headless --path "$STAGE" --export-release "Web" "$OUT/index.html"
echo "Web build xong: $OUT/index.html"
ls -lh "$OUT"
