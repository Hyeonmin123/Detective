# 말할 때 문장 대신 나는 짧은 소리(숨, "음", "아")와 벽 너머 텔레비전 소리를 다듬어 게임에 넣는다
#   python3 -I short.py      short/<이름>.flac → godot/game/voice/s_<이름>.ogg, short.json (길이, 입 움직임)
#                            short/tv.flac → godot/game/snd/tv.ogg (이어지는 소리)
# 소리는 read.py와 같은 수퍼톤 목소리로 만들었다. 사람마다 목소리가 하나다 (read.py의 VOICE). 텔레비전은 게임에 나오지 않는 F4와 M3
import os, json, numpy as np, soundfile as sf
from scipy.signal import butter, sosfiltfilt
here = os.path.dirname(os.path.abspath(__file__)); game = os.path.normpath(f'{here}/../../godot/game')
# 갈래: [크기(dBFS), 처음을 흐리는 시간, 끝을 흐리는 시간, 입이 벌어지는 만큼]. 이름 뒤의 번호는 같은 갈래의 다른 소리
K = {'in': [-30, .16, .20, .6], 'out': [-32, .12, .24, .6], 'sg': [-27, .06, .28, .5], 'um': [-24, .05, .26, .35], 'hm': [-24, .04, .20, .3], 'kh': [-23, .02, .12, .4],
     'ah': [-24, .05, .24, .6], 'eo': [-24, .03, .14, .6], 'eoo': [-24, .05, .24, .6], 'eoh': [-22, .02, .14, .8], 'oh': [-24, .04, .24, .6], 'ya': [-24, .03, .18, .6],
     'ne': [-24, .02, .16, .5], 'eung': [-24, .04, .20, .3], 'ha': [-23, .02, .18, .7], 'hh': [-23, .02, .18, .5], 'lau': [-24, .03, .18, .7]}
S = {f[:-5]: K[f[:-5].split('_')[1].rstrip('23')] for f in sorted(os.listdir(f'{here}/short')) if f != 'tv.flac' and f.endswith('.flac')}
def band(x, r, lo, hi): return sosfiltfilt(butter(2, [lo, hi], 'bandpass', fs=r, output='sos'), x)
out = {}
for k, (db, a, b, mo) in S.items():
    x, r = sf.read(f'{here}/short/{k}.flac'); e = np.array([np.sqrt((x[i:i + 441] ** 2).mean()) for i in range(0, len(x) - 441, 441)]); on = np.where(e > e.max() * 10 ** (-26 / 20))[0]
    x = x[max(0, on[0] * 441 - 441):(on[-1] + 1) * 441].copy(); x = band(x, r, 90, 12000); n, m = int(min(a, len(x) / r * .4) * r), int(min(b, len(x) / r * .5) * r); x[:n] *= np.sin(np.linspace(0, np.pi / 2, n)) ** 2; x[-m:] *= np.cos(np.linspace(0, np.pi / 2, m)) ** 1.6
    e = np.array([np.sqrt((x[i:i + 2205] ** 2).mean()) for i in range(0, len(x), 2205)]); x *= 10 ** (db / 20) / np.sqrt((e[e > e.max() * .3] ** 2).mean())
    sf.write(f'{game}/voice/s_{k}.ogg', x, r, format='OGG', subtype='VORBIS'); e = e / e.max(); out[k] = {'sec': round(len(x) / r, 2), 'env': [int(round(v * 9 * mo)) for v in e]}; print(k, out[k], round(20 * np.log10(abs(x).max()), 1))
json.dump(out, open(f'{game}/voice/short.json', 'w'), ensure_ascii=False)
x, r = sf.read(f'{here}/short/tv.flac'); x = band(x, r, 230, 3200); x = np.tanh(x / np.sqrt((x ** 2).mean()) * .22) ; d = int(.021 * r); x[d:] += .22 * x[:-d]; x *= 10 ** (-24 / 20) / np.sqrt((x ** 2).mean())
with sf.SoundFile(f'{game}/snd/tv.ogg', 'w', r, 1, format='OGG', subtype='VORBIS') as g:
    for k in range(0, len(x), 65536): g.write(x[k:k + 65536].astype('float32'))
print('tv', round(len(x) / r, 1), round(20 * np.log10(abs(x).max()), 1))
