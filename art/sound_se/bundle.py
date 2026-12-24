# 「세」의 목소리와 효과음을 한꺼번에 들어 볼 수 있게 묶는다
#   python art/sound_se/bundle.py 폴더      pip install soundfile numpy
#   → 폴더/세_소리묶음/들어보기.html (이 파일 하나로 모두 들을 수 있다), 목소리/, 효과음/, 모아듣기/, 목록.txt 와 폴더/세_소리묶음.zip
import sys, os, re, json, glob, base64, html, shutil, zipfile, io, numpy as np, soundfile as sf
root = os.path.normpath(os.path.dirname(os.path.abspath(__file__)) + '/../..'); game = f'{root}/godot/game'
if len(sys.argv) < 2: sys.exit('담을 폴더를 적으세요')
out = os.path.join(sys.argv[1], '세_소리묶음'); shutil.rmtree(out, ignore_errors=True)
for d in ['목소리', '효과음', '모아듣기']: os.makedirs(f'{out}/{d}')
WHO = {'bae': '관리인', 'isul': '이설', 'taeo': '태오', 'moon': '문 씨', 'mom': '엄마', 'han': '이한', 'clerk': '점원', 'new': '새 세입자', 'radio': '라디오', 'bus': '안내 방송'}
FILE = {'day0': '이사 오는 날', 'bus': '이사 오는 날', 'night1': '첫째 밤', 'day2': '둘째 날', 'night2': '둘째 밤', 'day3': '셋째 날', 'night3': '셋째 밤', 'day4': '넷째 날', 'night4': '넷째 밤', 'day5': '다섯째 날', 'deep': '지하 보관실',
        'night5': '다섯째 밤', 'day6': '여섯째 날', 'night6': '여섯째 밤', 'day7': '일곱째 날', 'night7': '일곱째 밤', 'ending': '결말', 'home': '집', 'night': '밤마다', 'lord': '집주인', 'person': '사람 발소리', 'door': '문', 'game': '내 발소리', 'sfx': '바탕 소리', 'mirror': '거울'}
src = {os.path.basename(f)[:-3]: open(f, encoding='utf8').read() for f in glob.glob(f'{game}/*.gd')}
where = lambda k: [FILE[f] for f in FILE if f in src and re.search(r'"%s\d?"' % re.escape(k), src[f])]
def mp3(x, sr): b = io.BytesIO(); sf.write(b, x, sr, format='MP3'); return b.getvalue()
lines = json.load(open(f'{root}/art/voice/lines.json', encoding='utf8')); voice = []; none = []
for l in lines:
    if l['who'] == 'me': continue
    f = f'{game}/voice/{l["id"]}.ogg'
    if not os.path.exists(f): none.append(l); continue
    x, sr = sf.read(f); w = where(l['id']) or ['결말']; name = f'{len(voice) + 1:03d}_{WHO[l["who"]]}_{l["id"]}'.replace(' ', '')
    b = mp3(x, sr); open(f'{out}/목소리/{name}.mp3', 'wb').write(b); voice.append((name, w[0], WHO[l['who']], l['t'], b, x, sr))
doc = open(f'{root}/소리_출처.md', encoding='utf8').read(); snd = []
desc = {m[1]: m[0].strip() for m in re.findall(r'^\| ([^|]+) \| `([a-z_]+?)(?:\d.*?)?` \|', doc, re.M)}
for f in sorted(glob.glob(f'{game}/snd/*.ogg') + glob.glob(f'{game}/snd/*.wav')):
    n = os.path.basename(f).rsplit('.', 1)[0]; k = re.sub(r'\d+$', '', n); x, sr = sf.read(f)
    if x.ndim > 1: x = x.mean(1)
    top = np.abs(x).max() + 1e-9; y = x[:int(sr * 12)] * min(0.6 / top, 20)       # 게임에서는 훨씬 작게 나는 바탕 소리도 들리게 키운다
    b = mp3(y, sr); open(f'{out}/효과음/{n}.mp3', 'wb').write(b); snd.append((n, desc.get(k, k), ', '.join(where(k)) or '여러 곳', b, len(x) / sr))
for w in WHO.values():                                       # 한 사람의 대사를 이어서 듣기
    v = [q for q in voice if q[2] == w]
    if not v: continue
    sr = v[0][6]; parts = []
    for q in v:
        x = q[5]
        if q[6] != sr: x = np.interp(np.arange(0, len(x) / q[6], 1 / sr), np.arange(len(x)) / q[6], x)
        parts += [x, np.zeros(int(sr * 0.9))]
    open(f'{out}/모아듣기/{w}.mp3', 'wb').write(mp3(np.concatenate(parts), sr))
tag = lambda b: '<audio controls preload="none" src="data:audio/mpeg;base64,' + base64.b64encode(b).decode() + '"></audio>'
e = html.escape; h = ['''<!doctype html><html lang="ko"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>「세」 소리 들어보기</title>
<style>body{font:16px/1.5 sans-serif;max-width:760px;margin:0 auto;padding:16px;background:#f6f4ee;color:#222}h2{margin:32px 0 8px;border-bottom:2px solid #a33}h3{margin:20px 0 4px}.r{padding:10px 0;border-bottom:1px solid #ddd}.r small{color:#777}audio{width:100%;height:36px;margin-top:4px}</style>
<h1>「세」 소리 들어보기</h1><p>마음에 안 드는 것은 이름(예: taeo_t1)이나 번호로 말씀해 주세요. 효과음은 듣기 좋게 크기를 맞춰 두어서 게임에서는 더 작게 납니다.</p><h2>한 사람씩 이어 듣기</h2>''']
for w in WHO.values():
    f = f'{out}/모아듣기/{w}.mp3'
    if os.path.exists(f): h.append(f'<div class="r"><b>{w}</b>{tag(open(f, "rb").read())}</div>')
T = {l['id']: l['t'] for l in lines}; alt = []                  # 게임에 안 넣은 다른 목소리 후보 (art/voice/alt)
for f in sorted(glob.glob(f'{root}/art/voice/alt/*.flac'), key=lambda f: re.search(r'alt(\d)', f)[1]):
    i, k = re.match(r'(.+)_alt(\d)', os.path.basename(f)).groups(); x, sr = sf.read(f); n = f'태오후보{k}_{i}'; b = mp3(x, sr); alt.append((n, T[i], b))
    os.makedirs(f'{out}/태오 다른 목소리', exist_ok=True); open(f'{out}/태오 다른 목소리/{n}.mp3', 'wb').write(b)
if alt: h.append('<h2>태오의 다른 목소리 후보</h2><p>게임에는 들어 있지 않습니다. 지금 목소리보다 나으면 번호를 말씀해 주세요.</p>' + ''.join(f'<div class="r"><b>{n.split("_")[0]}</b> {e(t)}{tag(b)}</div>' for n, t, b in alt))
h.append(f'<h2>목소리 {len(voice)}줄</h2>'); was = ''
for n, w, who, t, b, *_ in voice:
    if w != was: h.append(f'<h3>{e(w)}</h3>'); was = w
    h.append(f'<div class="r"><b>{who}</b> {e(t)} <small>{n}</small>{tag(b)}</div>')
h.append(f'<h2>효과음 {len(snd)}개</h2>')
for n, d, w, b, s in snd: h.append(f'<div class="r"><b>{e(d)}</b> <small>{n}, {s:.1f}초, 쓰는 곳: {e(w)}</small>{tag(b)}</div>')
open(f'{out}/들어보기.html', 'w', encoding='utf8').write('\n'.join(h))
with open(f'{out}/목록.txt', 'w', encoding='utf8') as f:
    f.write('목소리\n' + '\n'.join(f'{n}  [{w}] {who}: {t}' for n, w, who, t, *_ in voice) + '\n\n효과음\n' + '\n'.join(f'{n}  {d}  ({w})' for n, d, w, *_ in snd) + '\n')
    if none: f.write('\n아직 목소리가 없는 줄 (자막만 나옴)\n' + '\n'.join(f'{l["id"]}  {WHO[l["who"]]}: {l["t"]}' for l in none) + '\n')
z = f'{out}.zip'
with zipfile.ZipFile(z, 'w', zipfile.ZIP_DEFLATED) as q:
    for d, _, fs in os.walk(out):
        for f in sorted(fs): q.write(f'{d}/{f}', os.path.relpath(f'{d}/{f}', os.path.dirname(out)))
print(f'목소리 {len(voice)}줄, 없는 줄 {len(none)}, 효과음 {len(snd)}개'); print(f'{z}  {os.path.getsize(z) / 1e6:.1f} MB, 들어보기.html {os.path.getsize(out + "/들어보기.html") / 1e6:.1f} MB')
