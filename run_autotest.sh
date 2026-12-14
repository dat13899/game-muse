#!/bin/bash
set -u
GODOT=/home/hatch/workspace/tools/godot/Godot_v4.3-stable_linux.x86_64
PROJ=/home/hatch/workspace/millbrook-hero
OUT=${1:-/home/hatch/workspace/millbrook-hero-v12-playable.png}
pkill -f "Xvfb :98" 2>/dev/null || true
sleep 1
Xvfb :98 -screen 0 1280x720x24 >/tmp/xvfb_hero.log 2>&1 &
XVFB_PID=$!
sleep 2
DISPLAY=:98 HERO_AUTOTEST=1 HERO_OUT="$OUT" timeout 280 "$GODOT" --path "$PROJ" --resolution 1280x720
echo "godot exit: $?"
kill "$XVFB_PID" 2>/dev/null || true
ls -lh "$OUT"
