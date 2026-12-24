#!/usr/bin/env bash
# 저장한 자리마다 '이어 하기'로 켜서 다음 저장까지 가는지 본다
#   GODOT=고도 game/dev/resume.sh 빈폴더 [자동 놀이 인자 ...]     처음부터 놀며 저장을 모두 남긴다
#   GODOT=고도 game/dev/resume.sh --each 그폴더 [몇째부터] [몇째까지]  남긴 저장마다 이어 해 본다
here="$(cd "$(dirname "$0")" && pwd)"
if [ "$1" != "--each" ]; then
  d="$1"; shift; mkdir -p "$d/all"
  LIMIT="${LIMIT:-900}" bash "$here/play.sh" "$d/all.log" "--savedir=$d/all" --keepall "$@" | tail -1
  ls "$d/all" | grep -c '^s.*dat$'
  exit
fi
d="$2"
mapfile -t f < <(ls "$d/all" | grep '^s[0-9]*_.*\.dat$' | sort -t s -k2 -n)
for ((i = ${3:-0}; i <= ${4:-$((${#f[@]} - 1))} && i < ${#f[@]}; i++)); do
  a="${f[i]%.dat}"; a="${a#*_}"; n="${f[i+1]%.dat}"; n="${n#*_}"
  s="$(mktemp -d -p "$d")"; cp "$d/all/${f[i]}" "$s/auto.dat"
  LIMIT="${LIMIT:-60}" bash "$here/play.sh" "$s/log" "--savedir=$s" --cont --title=0.2 "--to=${n:-none}" "--own=세 시" > "$s/out"
  echo "$i $a -> ${n:-끝}: $(grep "^== \|== 끝\|== 막힘" "$s/out" | tail -1 | cut -c1-120)$(grep -c 'SCRIPT ERROR' "$s/log" | sed 's/^0$//;s/^\([1-9].*\)$/  오류 \1/')"
done
