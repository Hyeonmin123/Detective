#!/usr/bin/env bash
# 확인용 스크린샷: ./shot.sh 출력폴더 "V2 light=off" "V5 light=off car=juwon" ...
# GODOT 환경변수로 Godot 실행 파일을 지정한다. 화면이 없는 곳에서는 xvfb-run으로 돌린다.
set -euo pipefail
cd "$(dirname "$0")"
OUT="$1"; shift
G="${GODOT:-godot}"
for job in "$@"; do
  read -ra parts <<< "$job"
  v="${parts[0]}"; args=("--view=$v"); name="$v"
  for kv in "${parts[@]:1}"; do args+=("--$kv"); name+="_${kv/=/-}"; done
  xvfb-run -a -s "-screen 0 1280x960x24" "$G" --path . --rendering-driver opengl3 res://main.tscn -- "${args[@]}" "--shot=$OUT/$name.png" >/dev/null 2>&1 || echo "failed: $job"
  echo "$OUT/$name.png"
done
