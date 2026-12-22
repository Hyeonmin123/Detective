#!/bin/bash
# 염기준 형사: 두 자세(신분증 들기, 손 내리기)를 동시에 만들어 yeom.glb 하나로 합친다. 약 3분
# 먼저 MH_DIR, MH_TARGETS, OUT_DIR, BPY_DIR를 정한다 (README.md). 얼굴 그림은 fc1.py가 OUT_DIR에 만들어 둔 것을 쓴다
set -e; cd "$(dirname "$0")"; export WHO=yg; A=$OUT_DIR; B=$OUT_DIR/down; mkdir -p "$B"; cp "$A"/yg_face.png "$A"/yg_eye.png "$B"/
one() { rm -f "$OUT_DIR/pt.json"; PART=pt python3 yg_sim.py > "$OUT_DIR/pt.txt" 2>&1 & PART=jk python3 yg_sim.py > "$OUT_DIR/jk.txt" 2>&1; wait
 python3 yg_hand.py > "$OUT_DIR/hand.txt" 2>&1; python3 yg_detail.py 1536 > "$OUT_DIR/detail.txt" 2>&1; }
(export OUT_DIR=$B POSE=down; one; python3 yg_export.py) & (export OUT_DIR=$A; one) & wait
OUT2=$B python3 yg_export.py; ls -la "$A/yeom.glb"
