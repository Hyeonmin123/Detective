# 1단계: 고르신 수퍼톤(Supertonic 3) 목소리로 lines.json의 대사를 읽는다. 한 줄을 씨앗만 바꿔 여러 번 읽고, 고른 것을 take/<id>.flac에 둔다
#   pip install supertonic soundfile numpy      모델은 처음 부를 때 저절로 받는다 (OpenRAIL-M, 판매하는 게임에 써도 된다)
#   python read.py <나올 폴더> <씨앗,씨앗…> [사람이나 id, 쉼표로]      → <id>__<목소리>__<씨앗>.wav
# "F1_F5_50"은 F1과 F5를 수퍼톤 안에서 반씩 섞은 목소리다. 만든 뒤에 높낮이, 음색, 빠르기는 손대지 않는다
import sys, os, json, re, numpy as np, soundfile as sf
from supertonic import TTS
from supertonic.core import Style
VOICE = {'isul': 'F1_F5_50', 'taeo': 'M1_M4_65', 'bae': 'M2_M5_35', 'moon': 'M5', 'mom': 'F3_F5_50', 'han': 'M3_M4_65', 'new': 'F2_F4_35', 'clerk': 'F1_F2_65', 'radio': 'M2_M3_65', 'bus': 'F2_F3_50'}
SPEED = {'moon': 0.95, 'bus': 1.0, 'isul': 1.0}      # 읽는 빠르기. 적지 않은 사람은 수퍼톤의 기본값 1.05
here = os.path.dirname(os.path.abspath(__file__)); out, seeds = sys.argv[1], [int(s) for s in sys.argv[2].split(',')]; only = sys.argv[3].split(',') if len(sys.argv) > 3 else None
os.makedirs(out, exist_ok=True); tts = TTS()
def style(n):
    p = n.split('_'); a = tts.get_voice_style(voice_name=p[0])
    if len(p) == 1: return a
    b = tts.get_voice_style(voice_name=p[1]); k = int(p[2]) / 100
    return Style((a.ttl * (1 - k) + b.ttl * k).astype(np.float32), (a.dp * (1 - k) + b.dp * k).astype(np.float32))
def spell(t):                        # 방 번호와 숫자는 읽는 대로 적어 준다
    D = '영일이삼사오육칠팔구'; t = re.sub(r'(\d)0(\d)호', lambda m: D[int(m[1])] + '백' + D[int(m[2])] + '호', t); return t.replace('5만', '오만').replace('4층', '사층')
for l in json.load(open(f'{here}/lines.json')):
    w, i = l['who'], l['id']
    if w == 'me' or (only and w not in only and i not in only): continue
    for s in seeds:
        np.random.seed(s); x, _ = tts.synthesize(spell(l.get('say', l['t'])), voice_style=style(VOICE[w]), lang='ko', total_steps=12, speed=SPEED.get(w, 1.05))
        x = np.asarray(x).squeeze(); sf.write(f'{out}/{i}__{VOICE[w]}__{s}.wav', x / np.abs(x).max() * 0.7, 44100); print(i, s, flush=True)
