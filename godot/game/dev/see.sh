#!/usr/bin/env bash
# 화면 찍어 보기: game/dev/see.sh 일감.json [일감.json ...]  (동시에 두 개까지)  GODOT=고도  RES=960x720
cd "$(dirname "$0")/../.." || exit 1
n=0
for j in "$@"; do
	timeout "${LIMIT:-110}" xvfb-run -a -s "-screen 0 1280x960x24" "${GODOT:-godot}" --path . --rendering-driver opengl3 --audio-driver Dummy --resolution "${RES:-960x720}" res://game/game.tscn -- "--shots=$j" --log=1 < /dev/null > "$j.log" 2>&1 &
	n=$((n + 1)); [ $((n % 2)) = 0 ] && wait
done
wait
for j in "$@"; do grep -a "ERROR\|Error\|읽기\|찍음\|Invalid" "$j.log" | sort | uniq -c | head -30; done
