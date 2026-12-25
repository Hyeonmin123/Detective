# 「세」의 효과음: 인터넷 아카이브의 CC0 녹음에서 쓸 곳만 잘라 godot/game/snd/*.ogg로 만든다. 새로 합성하는 소리는 없다.
#   python3 -I cut.py <녹음 폴더> [이름...]      녹음 폴더에는 list.json의 raw 이름대로 받은 wav가 있어야 한다
# list.json: {"raw": {이름: [모음, 파일]}, "cut": {이름: [raw, [[시작,끝],...], 종류, {다듬기}]}}
#   종류 one: 한 번 나는 소리(여러 번 자르면 이름0, 이름1 …)  loop: 이어지는 소리(끝을 처음과 겹쳐 잇는다)
#   다듬기 db: 가장 큰 곳(one)이나 평균(loop)의 크기, hp/lp: 낮은/높은 소리 깎기, out: 끝을 흐리는 시간, in: 처음을 흐리는 시간, pre: 앞에 더 남길 시간
#   flat: 늘 같은 높이로 우는 소리(모터, 전기)를 걷어내고 나머지만 남긴다. 깔리는 소리에는 모두 쓴다 [확정 2026-12-25: 웅웅거리는 소리를 넣지 않는다]
import json, sys, os
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfiltfilt, resample_poly, fftconvolve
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

# 오래 평균한 세기에서 둘레보다 튀어나온 높이를 둘레만큼 눌러 준다
def flat(x, n=8192):
    w = np.hanning(n); P = np.mean([np.abs(np.fft.rfft(x[i:i + n] * w)) ** 2 for i in range(0, len(x) - n, n // 2)], 0); m = np.array([np.median(P[max(0, i - 22):i + 23]) for i in range(len(P))])
    k = np.minimum(1, np.sqrt(m / (P + 1e-20))); k = np.minimum(k, np.minimum(np.roll(k, 1), np.roll(k, -1))); h = np.roll(np.fft.irfft(k, n), n // 2) * w
    return fftconvolve(x, h, 'same')

os.makedirs(OUT, exist_ok=True); n = 0
for name, (s, cuts, kind, o) in L['cut'].items():
    if only and name not in only: continue
    for i, (a, b) in enumerate(cuts):
        pre = o.get('pre', 0.012) if kind == 'one' else 0; x = src(s)[int(max(0, a - pre) * R):int(b * R)].copy(); x = filt(x, o.get('hp', 70), o.get('lp', 0))
        if o.get('flat'): x = flat(x)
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
