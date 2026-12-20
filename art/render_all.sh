#!/usr/bin/env bash
# light: on(불 켬) | off(불 끔) | blue(05:30) | dawn(06:30) | morning(06:50)
# 게임에 들어갈 장면 전체를 다시 렌더한다: raw/ (320x240) → renders/ (PS1 처리, 1280x960)
# 사용법: ./render_all.sh            (전체)
#         ./render_all.sh V5 C3      (이름이 그 시점으로 시작하는 작업만)
set -euo pipefail
cd "$(dirname "$0")"
JOBS=(
  # V1 현관 (도어가드 걸림/안 걸림, 문 틈)
  V1:light=on,latch=off V1:light=on,latch=on V1:light=off,latch=off V1:light=off,latch=on
  V1:light=on,latch=on,door=crack V1:light=off,latch=on,door=crack
  # V2 현관에서 본 방 전체
  V2:light=on V2:light=off V2:light=blue V2:light=dawn V2:light=morning
  # V3 부엌, V4 책상
  V3:light=on V3:light=off
  V4:light=on V4:light=off V4:light=dawn V4:light=morning
  # V5 창밖 (평소, 주원의 차, 경찰차)
  V5:light=off V5:light=blue V5:light=dawn V5:light=morning V5:light=off,car=juwon V5:light=off,car=police V5:light=dawn,car=police
  # V6 욕실, V7 침대와 옷장, V7G 옷장 틈
  V6:light=on V6:light=off
  V7:light=on V7:light=off V7:light=dawn V7:light=morning V7:light=on,closet=open
  V7G:light=off V7G:light=on
  # 클로즈업
  C1:light=on C2:light=on,latch=on
  C3:light=on,intercom=empty C3:light=on,intercom=tall C3:light=on,intercom=suit C3:light=on,intercom=police
  C4:light=on C5:light=on C6:side=front C6:side=back C7:light=on C8:light=on C9:light=off
)
SEL=()
for j in "${JOBS[@]}"; do
  if [ $# -eq 0 ]; then SEL+=("$j"); else for f in "$@"; do [[ "${j%%:*}" == "$f" ]] && SEL+=("$j"); done; fi
done
node render.mjs "${SEL[@]}"
files=()
for j in "${SEL[@]}"; do
  v="${j%%:*}"; o="${j#*:}"; [ "$o" = "$j" ] && o=""
  n="$v"; IFS=',' read -ra kv <<< "$o"; for p in "${kv[@]}"; do n+="_${p/=/-}"; done
  files+=("raw/$n.png")
done
python3 post.py "${files[@]}"
