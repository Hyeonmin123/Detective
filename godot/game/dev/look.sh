#!/usr/bin/env bash
# 화면을 그리며 자동 놀이하고 몇 초마다 사진을 남긴다: GODOT=고도 game/dev/look.sh 폴더 이름표 초 [--at=.. --to=..]
cd "$(dirname "$0")/../.." || exit 1
o="$1"; t="$2"; s="$3"; shift 3
mkdir -p "$o"
timeout "${LIMIT:-170}" xvfb-run -a -s "-screen 0 1280x960x24" "${GODOT:-godot}" --path . --rendering-driver opengl3 --audio-driver Dummy --resolution "${RES:-640x480}" --fixed-fps "${FPS:-12}" \
	res://game/game.tscn -- --auto "--snap=$o,$s" "--tag=$t" --title=0 "$@" > "$o/$t.log" 2>&1 < /dev/null
echo "$t $? 사진 $(ls "$o" | grep -c "^$t.*png")"; grep -a "ERROR\|막힘\|끝\|여기까지" "$o/$t.log" | grep -v "leak\|RID\|in use\|never" | sort | uniq -c | head
