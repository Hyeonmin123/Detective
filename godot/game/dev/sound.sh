#!/usr/bin/env bash
# 화면 없이 소리만 뽑는다 (몇 초면 끝난다): GODOT=고도 game/dev/sound.sh 폴더 이름 [--at=.. --to=..]   → 폴더/이름.wav
# film.sh와 때가 같아서, 소리만 고쳤을 때 영상의 소리를 바꿔 끼울 수 있다
cd "$(dirname "$0")/../.." || exit 1
o="$1"; t="$2"; shift 2
mkdir -p "$o"
timeout "${LIMIT:-110}" "${GODOT:-godot}" --headless --path . --fixed-fps "${FPS:-24}" --write-movie "$o/$t.avi" res://game/game.tscn -- --auto "$@" 2>&1 < /dev/null | grep -a "^\[\|^==\|SCRIPT" > "$o/$t.log"
ffmpeg -v error -y -i "$o/$t.avi" -vn "$o/$t.wav" && rm "$o/$t.avi"
tail -1 "$o/$t.log"
