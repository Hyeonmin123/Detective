#!/usr/bin/env bash
# 자동 놀이를 영상으로 뽑는다: GODOT=고도 game/dev/film.sh 폴더 이름 [--at=.. --to=..]   → 폴더/이름.avi
cd "$(dirname "$0")/../.." || exit 1
o="$1"; t="$2"; shift 2
mkdir -p "$o"
timeout "${LIMIT:-3000}" xvfb-run -a -s "-screen 0 1280x960x24" "${GODOT:-godot}" --path . --rendering-driver opengl3 --resolution "${RES:-960x720}" --fixed-fps "${FPS:-24}" \
	--write-movie "$o/$t.avi" res://game/game.tscn -- --auto "--rl=${RL:-480}" "$@" > "$o/$t.log" 2>&1 < /dev/null
echo "$t $?"; grep -a "막힘\|끝$\|여기까지\|SCRIPT" "$o/$t.log" | head
