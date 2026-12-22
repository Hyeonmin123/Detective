#!/usr/bin/env bash
# 문 앞의 세 사람을 다시 만든다: RB_DIR=로켓박스 폴더 BPY_DIR=bpy 위치 ./rb_make.sh [작업 폴더]
#   결과: 작업 폴더의 out/dogyeom.glb, yeom.glb, juwon.glb → godot/assets/ 에 넣는다
set -e
H=$(cd "$(dirname "$0")" && pwd); W=${1:-./rb_work}; mkdir -p "$W"/{src,tex,out}; cp "$H/yg_id.png" "$W/tex/"; cd "$W"
while read -r n c t; do [ -f "src/$t.blend" ] || python3 "$H/rb_prep.py" "$n" "$c" "$t"; done <<'L'
Business_Male_02 Professions m008
Male_Adult_10 Adults m024
Male_Adult_09 Adults m017
Construction_Male_02 Professions m101
Medical_Male_01 Professions m152
L
for w in dg mj yg; do python3 "$H/rb_paint.py" $w; python3 "$H/rb_build.py" $w; done
