# 「세」의 목소리 2단계: 고른 소리(take/<id>.flac)를 다듬어 게임에 넣는다. 말로 읽는 것은 라디오와 안내 방송뿐이다 [확정 2026-12-25]
# 다른 사람은 글과 짧은 소리("s", short.py)만 나온다. 앞서 읽혀 둔 take/는 나중에 다시 쓸 수 있게 남겨 두었다
#   1. read.py  고르신 수퍼톤 목소리로 대사를 여러 번 읽는다
#   2. make.py  → godot/game/voice/<id>.ogg, lines.json (글, 길이, 입 움직임)      pip install soundfile scipy
#      make.py <id…>  그 줄의 소리만 새로 만든다.  make.py --text  글만 옮긴다. 아직 소리가 없는 줄은 자막만 나온다
import os, sys, json, numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt
here = os.path.dirname(os.path.abspath(__file__)); dst = os.path.normpath(f'{here}/../../godot/game/voice')
# 말하는 동안의 평균 크기(dBFS)
LEVEL = {'bae': -17.5, 'isul': -20.0, 'taeo': -19.0, 'clerk': -20.0, 'radio': -17.0, 'bus': -19.0, 'moon': -20.0, 'mom': -19.0, 'han': -19.0, 'new': -20.0}
# 밤 복도에서 숨죽여 하는 말은 더 작게 (dB)
QUIET = {'night1_i1': -3, 'night1_i2': -3, 'n2_i1': -4, 'n3_t2': -2, 'n3_t3': -5, 'n5_i1': -5, 'n5_i2': -4, 'n7_i1': -4}
READ = ('radio', 'bus')
def filt(x, sr, kind, f, n=2): return sosfilt(butter(n, f, kind, fs=sr, output='sos'), x)
def frames(x, sr, s=0.02): n = int(sr * s); k = len(x) // n; return np.sqrt((x[:k * n].reshape(k, n) ** 2).mean(1) + 1e-12)
def short(x, sr, most=0.5):          # 말 사이가 너무 길게 비면 줄인다. 이은 자리는 짧게 겹친다
    e = frames(x, sr); n = int(sr * 0.02); quiet = e < max(e.max() * 0.03, 0.002); a = 0; out = np.zeros(0); i = 0; h = int(most / 0.04)
    while i < len(e):
        if not quiet[i]: i += 1; continue
        j = i
        while j < len(e) and quiet[j]: j += 1
        if j - i > 2 * h and i > 0 and j < len(e): out = glue(out, x[a:(i + h) * n], n); a = (j - h) * n
        i = j
    return glue(out, x[a:], n)
def glue(a, b, n):
    if len(a) < n or len(b) < n: return np.concatenate([a, b])
    w = np.linspace(0, 1, n); return np.concatenate([a[:-n], a[-n:] * (1 - w) + b[:n] * w, b[n:]])
def finish(x, sr, who):
    x = short(filt(x, sr, 'highpass', 75), sr); e = frames(x, sr); on = np.where(e > max(e.max() * 0.03, 0.002))[0]
    x = x[max(0, int((on[0] * 0.02 - 0.06) * sr)):min(len(x), int((on[-1] * 0.02 + 0.22) * sr))].copy()
    if who == 'radio': x = np.tanh(filt(x / np.abs(x).max(), sr, 'bandpass', [320, 3300]) * 2.2)
    if who == 'bus': y = filt(x, sr, 'bandpass', [260, 4800]); d = int(0.013 * sr); y[d:] += 0.28 * y[:-d]; x = y
    a, b = int(0.012 * sr), int(0.06 * sr); x[:a] *= np.linspace(0, 1, a); x[-b:] *= np.linspace(1, 0, b) ** 2
    e = frames(x, sr); x *= 10 ** (LEVEL[who] / 20) / np.sqrt((e[e > e.max() * 0.12] ** 2).mean())
    top = 10 ** (-2 / 20); m = np.abs(x); o = m > top * 0.7; x[o] = np.sign(x[o]) * top * (0.7 + 0.3 * np.tanh((m[o] / top - 0.7) / 0.3)); return x
os.makedirs(dst, exist_ok=True); out = {}; only = sys.argv[1:]; was = json.load(open(f'{dst}/lines.json')) if only else {}
for l in json.load(open(f'{here}/lines.json')):
    i, who = l['id'], l['who']; o = {'who': who, 't': l['t']} | ({'s': l['s']} if 's' in l else {})
    if who not in READ: out[i] = o; continue
    if i in was and i not in only and 'sec' in was[i]: o['sec'], o['env'] = was[i]['sec'], was[i]['env']
    elif os.path.exists(f'{here}/take/{i}.flac') and '--text' not in only:
        x, sr = sf.read(f'{here}/take/{i}.flac'); q = len(x) / sr; x = finish(x, sr, who) * 10 ** (QUIET.get(i, 0) / 20)
        sf.write(f'{dst}/{i}.ogg', x, sr, format='OGG', subtype='VORBIS'); e = frames(x, sr, 0.05); e = np.clip(e / (np.percentile(e, 92) + 1e-9), 0, 1)
        o['sec'] = round(len(x) / sr, 2); o['env'] = [int(round(v * 9)) for v in e]; print(f'{i:12s} {q:5.2f} → {o["sec"]:5.2f}초  {l["t"]}', flush=True)
    out[i] = o
for f in os.listdir(dst):
    k = f.split('.')[0]
    if k not in ('lines', 'short') and not k.startswith('s_') and 'sec' not in out.get(k, {}): os.remove(f'{dst}/{f}')
json.dump(out, open(f'{dst}/lines.json', 'w'), ensure_ascii=False, indent=0); print(len(out), '줄 가운데 목소리', sum('sec' in o for o in out.values()))
