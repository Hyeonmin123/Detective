#!/usr/bin/env bash
# 자동 놀이: play/run.sh [끝까지 딴짓 이어하기 누움]   (이름이 없으면 전부, 동시에 돌린다)
#   GODOT=고도실행파일  OUT=결과 폴더(기본 /tmp/detective-play)  RES=640x480  RL=방의 세로 줄 수(기본 120, 게임은 480)
#   AT=ch6.unni 그 장면부터   FAST=6 빠르기   SNAP=1 말마다 찍기   LIMIT=초
# 결과: OUT/<이름>.log(대본과 실패), 화면은 OUT/<이름>/*.png. 하나라도 실패하면 1로 끝난다.
cd "$(dirname "$0")/.." || exit 1
G=${GODOT:-godot}; OUT=${OUT:-/tmp/detective-play}
X=(); [ -z "$DISPLAY" ] && X=(xvfb-run -a -s "-screen 0 1280x960x24")
for f in data/*.json; do python3 -m json.tool "$f" >/dev/null || { echo "JSON이 깨졌다: $f"; exit 1; }; done
names=("$@"); [ $# = 0 ] && names=(끝까지 딴짓 이어하기 누움)
stamp=$(date +%s)
one() {
	mkdir -p "$OUT/$1"
	# 저장은 돌릴 때마다 새 폴더에 한다 (앞선 점검의 저장과 섞이지 않게)
	timeout "${LIMIT:-600}" "${X[@]}" "$G" --path . --rendering-driver opengl3 --audio-driver Dummy --resolution "${RES:-640x480}" res://main.tscn -- "--rl=${RL:-120}" "--play=$1" "--playout=$OUT/$1" "--savedir=$OUT/$1/save_$stamp" "--fast=${FAST:-6}" ${AT:+--at=$AT} ${SNAP:+--snap=1} > "$OUT/$1.log" 2>&1
	local rc=$?
	grep -a "SCRIPT ERROR\|Parse Error" "$OUT/$1.log" | sort | uniq -c | head -5
	grep -a "play\] \(!!\|??\|=====\)" "$OUT/$1.log"
	grep -aq "SCRIPT ERROR\|Parse Error" "$OUT/$1.log" && rc=1
	return $rc
}
bad=0; pids=()
for n in "${names[@]}"; do one "$n" & pids+=($!); done
for p in "${pids[@]}"; do wait "$p" || bad=1; done
exit $bad
