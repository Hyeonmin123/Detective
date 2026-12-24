# 만든 목소리를 다듬어 게임에 넣는다: 앞뒤 빈 곳 자르기, 크기 맞추기, 라디오와 안내 방송은 스피커 소리로
#   python pack.py <lines로 만든 폴더>      → godot/game/voice/<id>.ogg, lines.json (글, 길이, 입 움직임)
# 여러 벌 가운데 쓸 것은 pick.json {id: 벌 번호}에 적는다. 없으면 0번
import sys, os, json, numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, resample_poly
here = os.path.dirname(os.path.abspath(__file__)); src = sys.argv[1]; dst = f'{here}/../../godot/game/voice'; os.makedirs(dst, exist_ok=True)
L = json.load(open(f'{here}/lines.json')); P = json.load(open(f'{here}/pick.json')) if os.path.exists(f'{here}/pick.json') else {}
LEVEL = {'me': -20.0, 'radio': -23.0, 'bus': -22.0}          # 말하는 동안의 평균 크기 (dBFS)
def band(x, sr, lo, hi, n=2): return sosfilt(butter(n, [lo, hi], 'bandpass', fs=sr, output='sos'), x)
def frames(x, sr, s=0.02): n = int(sr * s); k = len(x) // n; return np.sqrt((x[:k * n].reshape(k, n) ** 2).mean(1) + 1e-12)
out = {}; miss = []
for l in L:
    o = {'who': l['who'], 't': l['t']}; f = f"{src}/{l['id']}_{P.get(l['id'], 0)}.wav"
    if os.path.exists(f):
        x, sr = sf.read(f); x = x if x.ndim == 1 else x.mean(1)
        x = sosfilt(butter(2, 75, 'highpass', fs=sr, output='sos'), x); e = frames(x, sr); on = np.where(e > max(e.max() * 0.03, 0.002))[0]
        a, b = max(0, int((on[0] * 0.02 - 0.06) * sr)), min(len(x), int((on[-1] * 0.02 + 0.22) * sr)); x = x[a:b].copy()
        if l['who'] == 'radio': x = np.tanh(band(x / np.abs(x).max(), sr, 320, 3300) * 2.2)
        if l['who'] == 'bus': y = band(x, sr, 260, 4800); d = int(0.013 * sr); y[d:] += 0.28 * y[:-d]; x = y
        n1, n2 = int(0.012 * sr), int(0.06 * sr); x[:n1] *= np.linspace(0, 1, n1); x[-n2:] *= np.linspace(1, 0, n2) ** 2
        e = frames(x, sr); lv = np.sqrt((e[e > e.max() * 0.12] ** 2).mean()); x *= 10 ** (LEVEL.get(l['who'], -20.0) / 20) / lv
        top = 10 ** (-2.0 / 20); m = np.abs(x); over = m > top * 0.7; x[over] = np.sign(x[over]) * (top * 0.7 + top * 0.3 * np.tanh((m[over] - top * 0.7) / (top * 0.3)))
        env = frames(x, sr, 0.05); env = np.clip(env / (np.percentile(env, 92) + 1e-9), 0, 1)
        sf.write(f"{dst}/{l['id']}.ogg", resample_poly(x, 2, 1) if sr == 24000 else x, 48000 if sr == 24000 else sr, format='OGG', subtype='VORBIS')
        o['sec'] = round(len(x) / sr, 2); o['env'] = [int(round(v * 9)) for v in env]
    else: miss.append(l['id'])
    out[l['id']] = o
json.dump(out, open(f'{dst}/lines.json', 'w'), ensure_ascii=False, indent=0); print('넣은 것', len(L) - len(miss), '없는 것', miss)
