#!/usr/bin/env bash
# 화면 없이 자동 놀이: GODOT=고도 game/dev/play.sh 기록파일 [--at=office --to=stairs ...]
cd "$(dirname "$0")/../.." || exit 1
o="$1"; shift
timeout "${LIMIT:-110}" "${GODOT:-godot}" --headless --path . --fixed-fps "${FPS:-12}" res://game/game.tscn -- --auto "$@" > "$o" 2>&1 < /dev/null
grep -v "읽기\|leak\|RID\|never freed\|in use\|mesh_get_surf\|Parameter \"m\"\|core/object\|core/io\|Godot Engine\|^$" "$o"
