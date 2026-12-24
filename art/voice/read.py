# 1단계: 사람이 직접 녹음한 목소리(who/<사람>.flac)를 견본으로, act.json의 말투대로 우리 대사를 읽힌다
#   who/의 녹음은 Mozilla Common Voice 한국어(CC0)에서 가져왔다. 어느 파일인지는 소리_출처.md에 있다
#   pip install voxcpm torchaudio transformers soundfile scipy      모델은 openbmb/VoxCPM2 (Apache 2.0). CPU에서는 config.json의 dtype을 float32로 바꾸면 빠르다
#   python read.py <VoxCPM2 폴더> <한국어 CTC 폴더> <나올 폴더> <씨앗> [사람이나 id, 쉼표로]      → <id>_<씨앗>.wav.  들어 보고 고른 것을 take/<id>.flac에 둔다
# 짧은 말은 앞(a)이나 뒤(b)에 말을 붙여 읽힌 다음 쓸 말만 남긴다. 한두 마디만 읽히면 말투가 어색해진다
import sys, os, json, numpy as np, soundfile as sf, torch, torchaudio.functional as F
from math import gcd
from scipy.signal import resample_poly
torch.jit.script = getattr(torch.jit, 'script', lambda f: f)
from voxcpm import VoxCPM
from transformers import Wav2Vec2ForCTC
here = os.path.dirname(os.path.abspath(__file__)); torch.set_num_threads(int(os.environ.get('TH', '4')))
A = json.load(open(f'{here}/act.json')); L = {l['id']: l for l in json.load(open(f'{here}/lines.json'))}
vox, ctc, out, seed = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4]); only = sys.argv[5].split(',') if len(sys.argv) > 5 else None; os.makedirs(out, exist_ok=True)
m = VoxCPM(vox, enable_denoiser=False, optimize=False, device='cpu'); sr = m.tts_model.sample_rate
c = Wav2Vec2ForCTC.from_pretrained(ctc).eval(); V = json.load(open(ctc + '/vocab.json')); H = lambda t: [k for k in t if '가' <= k <= '힣' and k in V]
def times(x, t):                     # 글자마다 말하는 때(초)
    g = gcd(sr, 16000); b = np.pad(resample_poly(x, 16000 // g, sr // g).astype(np.float32), (1600, 1600)); n = (b - b.mean()) / (b.std() + 1e-7)
    with torch.no_grad(): lp = c(torch.tensor(n)[None]).logits.log_softmax(-1)
    al, sc = F.forced_align(lp, torch.tensor([[V[k] for k in H(t)]]), blank=c.config.pad_token_id); h = len(b) / lp.shape[1] / 16000
    return [(s.start * h - .1, s.end * h - .1) for s in F.merge_tokens(al[0], sc[0], blank=c.config.pad_token_id)]
def quiet(x, a, b):                  # a초와 b초 사이에서 가장 조용한 곳
    h = int(sr * .01); i0 = max(0, int(a * sr)); i1 = min(len(x) - h * 3, int(b * sr)); return min((np.sqrt((x[i:i + h * 3] ** 2).mean()), i + h) for i in range(i0, max(i0 + 1, i1), h))[1]
for w, P in A.items():
    for i, d in P['lines'].items():
        f = f'{out}/{i}_{seed}.wav'
        if (only and w not in only and i not in only) or os.path.exists(f): continue
        a, t, b = d.get('a', ''), L[i].get('say', L[i]['t']), d.get('b', ''); torch.manual_seed(seed); np.random.seed(seed)
        x = m.generate(text=f"({', '.join(q for q in (P['who'], d['how']) if q)}){a}{t}{b}", reference_wav_path=f'{here}/who/{w}.flac', cfg_value=2.0, inference_timesteps=8); T = times(x, a + t + b); p, q = 0, len(x); na, nt = len(H(a)), len(H(t))
        if a: p = quiet(x, T[na - 1][1], T[na][0])
        if b: q = quiet(x, T[na + nt - 1][1], T[na + nt][0])
        sf.write(f, x[p:q], sr); print(i, round((q - p) / sr, 2), '초', flush=True)
