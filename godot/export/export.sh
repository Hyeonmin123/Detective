#!/usr/bin/env bash
# 실행 파일 만들기: export/export.sh   → 저장소 맨 위 build/에 압축 파일이 생긴다
#   GODOT=고도실행파일  TPL=내보내기 틀 폴더(templates)
# 처음 한 번: Godot 4.3-stable export templates를 받아 풀고, art/에서 npm install (윈도우 아이콘용)
set -e
cd "$(dirname "$0")/.."
G=${GODOT:-godot}; B=$PWD/../build; T=$HOME/.local/share/godot/export_templates/4.3.stable
mkdir -p "$T"; rm -rf "$B"; mkdir -p "$B"/{windows,macos,linux}
[ -n "$TPL" ] && cp "$TPL"/{linux_release.x86_64,macos.zip,windows_release_x86_64_console.exe,version.txt} "$T/"
SRC=${TPL:-$T}/windows_release_x86_64.exe
[ -n "$TPL" ] && node ../art/exe_icon.mjs "$SRC" export/icon.ico "$T/windows_release_x86_64.exe"
for f in data/*.json; do python3 -m json.tool "$f" >/dev/null; done
"$G" --headless --path . --import >/dev/null 2>&1 || true
"$G" --headless --path . --export-release windows "$B/windows/1.exe"
"$G" --headless --path . --export-release macos "$B/macos/1.zip"
"$G" --headless --path . --export-release linux "$B/linux/1.x86_64"
(cd "$B/macos" && unzip -q 1.zip && rm 1.zip)
for p in windows macos linux; do
	cp export/읽어보세요.txt "$B/$p/"; mkdir "$B/$p/사용조건"
	cp export/Godot_*.txt "$B/$p/사용조건/"; cp export/Rocketbox_LICENSE.txt "$B/$p/사용조건/Rocketbox_MIT.txt"; cp fonts/OFL_IBMPlex.txt "$B/$p/사용조건/IBMPlexSansKR_OFL.txt"; cp fonts/OFL_HiMelody.txt "$B/$p/사용조건/HiMelody_OFL.txt"
	python3 - "$B/$p" "$B/1_$p.zip" <<'PY'
# zip 명령은 한글 이름에 UTF-8 표시를 안 남겨 윈도우에서 깨진다. 파이썬은 남긴다 (실행 권한도 지킨다)
import os, sys, zipfile
src, out = sys.argv[1:]
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for d, _, fs in os.walk(src):
        for f in sorted(fs):
            q = os.path.join(d, f)
            z.write(q, os.path.relpath(q, src))
PY
done
ls -la "$B"/*.zip
