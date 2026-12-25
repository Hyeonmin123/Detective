# 「세」의 효과음: 인터넷 아카이브의 CC0 녹음에서 쓸 곳만 잘라 godot/game/snd/*.ogg로 만든다. 새로 합성하는 소리는 없다.
#   python3 -I cut.py <녹음 폴더> [이름...]      녹음 폴더에는 list.json의 raw 이름대로 받은 wav가 있어야 한다
# list.json: {"raw": {이름: [모음, 파일]}, "cut": {이름: [raw, [[시작,끝],...], 종류, {다듬기}]}}
#   종류 one: 한 번 나는 소리(여러 번 자르면 이름0, 이름1 …)  loop: 이어지는 소리(끝을 처음과 겹쳐 잇는다)
#   다듬기 db: 가장 큰 곳(one)이나 평균(loop)의 크기, hp/lp: 낮은/높은 소리 깎기, out: 끝을 흐리는 시간, in: 처음을 흐리는 시간, pre: 앞에 더 남길 시간
#   tone: 늘 같은 높이로 우는 소리만 남기고 사이의 잡음을 이만큼(dB) 줄인다 (형광등)
import json, sys, os
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfiltfilt, resample_poly
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, '../../godot/game/snd'); R = 44100
L = json.load(open(os.path.join(HERE, 'list.json'))); raw = sys.argv[1]; only = sys.argv[2:]; cache = {}

def src(n):
    if n not in cache:
        x, r = sf.read(os.path.join(raw, n + '.wav'), always_2d=True); x = x.mean(1)
        cache[n] = resample_poly(x, R, r) if r != R else x
    return cache[n]

def filt(x, hp, lp):
    if hp: x = sosfiltfilt(butter(2, hp, 'hp', fs=R, output='sos'), x)
    if lp: x = sosfiltfilt(butter(2, lp, 'lp', fs=R, output='sos'), x)
    return x

os.makedirs(OUT, exist_ok=True); n = 0
for name, (s, cuts, kind, o) in L['cut'].items():
    if only and name not in only: continue
    for i, (a, b) in enumerate(cuts):
        pre = o.get('pre', 0.012) if kind == 'one' else 0; x = src(s)[int(max(0, a - pre) * R):int(b * R)].copy(); x = filt(x, o.get('hp', 70), o.get('lp', 0))
        if o.get('tone'):
            X = np.fft.rfft(x); m = 20 * np.log10(np.abs(X) + 1e-9); w = max(3, int(60 * len(x) / R)); k = np.array([np.percentile(m[i:i + w], 60) for i in range(0, len(m), w)]); base = np.interp(np.arange(len(m)), np.arange(len(k)) * w + w / 2, k)
            keep = np.convolve((m > base + 17).astype(float), np.ones(9), 'same') > 0; x = np.fft.irfft(X * np.where(keep, 1, 10 ** (-o['tone'] / 20)), len(x))
        if kind == 'one':
            fi = int(o.get('in', 0.004) * R); fo = min(len(x) // 2, int(o.get('out', 0.05) * R)); x[:fi] *= np.linspace(0, 1, fi); x[-fo:] *= np.cos(np.linspace(0, np.pi / 2, fo)) ** 2
            x *= 10 ** (o.get('db', -3) / 20) / (np.abs(x).max() + 1e-9)
        else:
            f = int(min(1.5, (b - a) * .2) * R); t = np.linspace(0, np.pi / 2, f); y = x[:-f].copy(); y[:f] = x[:f] * np.sin(t) + x[-f:] * np.cos(t); x = y
            x *= 10 ** (o.get('db', -24) / 20) / (np.sqrt((x ** 2).mean()) + 1e-9); x = np.tanh(x * 1.0) if np.abs(x).max() > .98 else x
        fn = name + (str(i) if len(cuts) > 1 else '') + '.ogg'
        with sf.SoundFile(os.path.join(OUT, fn), 'w', R, 1, format='OGG', subtype='VORBIS') as g:
            for k in range(0, len(x), 65536): g.write(x[k:k + 65536].astype('float32'))
        n += 1
print(n, '개', sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT) if f.endswith('.ogg')) // 1024, 'KB')
