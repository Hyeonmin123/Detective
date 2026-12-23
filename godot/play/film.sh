#!/usr/bin/env bash
# 영상으로 뽑기: play/film.sh 이름 시작장면 끝장면 결과폴더     예) play/film.sh a ch7.hall empty /tmp/film
#   GODOT=고도실행파일  RES=960x720  FPS=24  RL=방의 세로 줄 수(480)  LIMIT=초
# 자동 놀이가 사람처럼 천천히 걷고 읽으며 놀고, 소리까지 결과폴더/이름.avi에 담는다
cd "$(dirname "$0")/.." || exit 1
X=(); [ -z "$DISPLAY" ] && X=(xvfb-run -a -s "-screen 0 1280x960x24")
mkdir -p "$4/$1"
timeout "${LIMIT:-900}" "${X[@]}" "${GODOT:-godot}" --path . --rendering-driver opengl3 --resolution "${RES:-960x720}" --fixed-fps "${FPS:-24}" --write-movie "$4/$1.avi" res://main.tscn -- "--rl=${RL:-480}" --play=끝까지 --fast=1 --show=1 "--at=$2" "--upto=$3" "--playout=$4/$1" "--savedir=$4/$1/save_$(date +%s)" > "$4/$1.log" 2>&1
