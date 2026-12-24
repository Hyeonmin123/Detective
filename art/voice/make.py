# 「세」의 목소리: lines.json의 글을 소리로 만들어 게임에 넣는다. 내 말(me)은 소리가 없다
#   pip install supertonic soundfile scipy      모델은 Supertone/supertonic-3 (OpenRAIL-M)
#   python make.py <모델 폴더> [id...]           → godot/game/voice/<id>.ogg, lines.json (글, 길이, 입 움직임)
# 한 사람은 늘 정해진 목소리 하나로 읽어서 줄마다 달라지지 않는다. 어색한 줄은 TAKE에 다른 번호를 적는다
import sys, os, json, zlib, numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt
from supertonic import TTS
here = os.path.dirname(os.path.abspath(__file__)); dst = os.path.normpath(f'{here}/../../godot/game/voice'); only = sys.argv[2:]
# 사람: 목소리, 말 빠르기(쉬는 곳을 뺀 1초의 글자 수), 말하는 동안의 평균 크기(dBFS)
CAST = {'bae': ('M3', 6.6, -17.5), 'isul': ('F1', 5.2, -20.0), 'taeo': ('M1', 6.8, -19.0), 'clerk': ('F2', 6.0, -20.0), 'radio': ('F4', 7.2, -17.0), 'bus': ('F3', 6.2, -19.0)}
TAKE = {}
def filt(x, sr, kind, f, n=2): return sosfilt(butter(n, f, kind, fs=sr, output='sos'), x)
def frames(x, sr, s=0.02): n = int(sr * s); k = len(x) // n; return np.sqrt((x[:k * n].reshape(k, n) ** 2).mean(1) + 1e-12)
def pace(x, sr, t):          # 쉬는 곳(0.12초 넘게 조용한 곳)을 빼고 1초에 몇 글자를 말하나
    e = frames(x, sr); on = np.where(e > e.max() * 0.05)[0]; q = 0; gap = 0
    for v in e[on[0]:on[-1]] > e.max() * 0.05:
        if v: q += gap if gap > 6 else 0; gap = 0
        else: gap += 1
    return sum('가' <= c <= '힣' for c in t) / ((on[-1] - on[0] + 1 - q) * 0.02)
def finish(x, sr, who, lv):
    x = filt(x, sr, 'highpass', 75); e = frames(x, sr); on = np.where(e > max(e.max() * 0.03, 0.002))[0]
    x = x[max(0, int((on[0] * 0.02 - 0.06) * sr)):min(len(x), int((on[-1] * 0.02 + 0.22) * sr))].copy()
    if who == 'radio': x = np.tanh(filt(x / np.abs(x).max(), sr, 'bandpass', [320, 3300]) * 2.2)
    if who == 'bus': y = filt(x, sr, 'bandpass', [260, 4800]); d = int(0.013 * sr); y[d:] += 0.28 * y[:-d]; x = y
    if who == 'bae': x = x + 0.45 * filt(x, sr, 'bandpass', [1800, 4500], 1)          # 또렷하고 힘 있게
    a, b = int(0.012 * sr), int(0.06 * sr); x[:a] *= np.linspace(0, 1, a); x[-b:] *= np.linspace(1, 0, b) ** 2
    e = frames(x, sr); x *= 10 ** (lv / 20) / np.sqrt((e[e > e.max() * 0.12] ** 2).mean())
    top = 10 ** (-2 / 20); m = np.abs(x); o = m > top * 0.7; x[o] = np.sign(x[o]) * top * (0.7 + 0.3 * np.tanh((m[o] / top - 0.7) / 0.3)); return x
L = json.load(open(f'{here}/lines.json')); t = TTS(model_dir=sys.argv[1], auto_download=False, intra_op_num_threads=int(os.environ.get('TH', '3'))); sr = t.sample_rate
os.makedirs(dst, exist_ok=True); was = json.load(open(f'{dst}/lines.json')) if only else {}; out = {}
for l in L:
    i, who = l['id'], l['who']; o = {'who': who, 't': l['t']}
    if who != 'me' and only and i not in only: o = was[i]
    elif who != 'me':
        v, want, lv = CAST[who]; say = l.get('say', l['t']); sp = 1.0
        for k in range(4):          # 줄마다 말 빠르기가 들쭉날쭉하지 않게 맞춘다
            np.random.seed(zlib.crc32(i.encode()) + TAKE.get(i, 0)); w, _ = t.synthesize(say, voice_style=t.get_voice_style(v), lang='ko', total_steps=12, speed=sp)
            w = np.asarray(w, float).reshape(-1); p = pace(w, sr, say)
            if abs(p / want - 1) < 0.06 or k == 3 or len(say) < 6: break
            sp = float(np.clip(sp * (want / p) ** 0.9, 0.76, 1.2))
        x = finish(w, sr, who, lv)
        sf.write(f'{dst}/{i}.ogg', x, sr, format='OGG', subtype='VORBIS'); e = frames(x, sr, 0.05); e = np.clip(e / (np.percentile(e, 92) + 1e-9), 0, 1)
        o['sec'] = round(len(x) / sr, 2); o['env'] = [int(round(q * 9)) for q in e]; print(f'{i:12s} {o["sec"]:5.2f}초 빠르기 {p:.1f} (맞춘 값 {sp:.2f})', flush=True)
    out[i] = o
for f in os.listdir(dst):
    k = f.split('.')[0]
    if k != 'lines' and 'sec' not in out.get(k, {}): os.remove(f'{dst}/{f}')
json.dump(out, open(f'{dst}/lines.json', 'w'), ensure_ascii=False, indent=0); print(len(out), '줄 가운데 목소리', sum('sec' in o for o in out.values()))
