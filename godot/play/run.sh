#!/usr/bin/env bash
# 클릭 점검: play/run.sh [대본 이름 ...]   (이름이 없으면 전부, 동시에 돌린다)
#   GODOT=고도실행파일  OUT=결과 폴더(기본 /tmp/detective-play)  RES=1280x960  RL=방의 세로 줄 수(기본 240, 게임은 480)
# 결과: OUT/<이름>.log, 화면은 OUT/<이름>/*.png. 하나라도 실패하면 1로 끝난다.
cd "$(dirname "$0")/.." || exit 1
G=${GODOT:-godot}; OUT=${OUT:-/tmp/detective-play}
X=(); [ -z "$DISPLAY" ] && X=(xvfb-run -a -s "-screen 0 1280x960x24")
for f in data/*.json; do python3 -m json.tool "$f" >/dev/null || { echo "JSON이 깨졌다: $f"; exit 1; }; done
names=("$@"); [ $# = 0 ] && for f in play/*.txt; do names+=("$(basename "$f" .txt)"); done
one() {
	mkdir -p "$OUT/$1"
	rm -rf "$OUT/$1/save"   # 앞선 점검의 저장
	timeout 600 "${X[@]}" "$G" --path . --rendering-driver opengl3 --audio-driver Dummy --resolution "${RES:-640x480}" -- "--rl=${RL:-240}" "--play=play/$1.txt" "--playout=$OUT/$1" "--savedir=$OUT/$1/save" > "$OUT/$1.log" 2>&1
	local rc=$?
	grep -a "SCRIPT ERROR\|Parse Error" "$OUT/$1.log" | sort | uniq -c | head -5
	grep -a "play\] \(실패\|살필\|=====\)" "$OUT/$1.log"
	grep -aq "SCRIPT ERROR\|Parse Error" "$OUT/$1.log" && rc=1
	return $rc
}
bad=0; pids=()
for n in "${names[@]}"; do one "$n" & pids+=($!); done
for p in "${pids[@]}"; do wait "$p" || bad=1; done
exit $bad
