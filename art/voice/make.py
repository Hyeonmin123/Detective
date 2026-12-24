# 대사 목소리 만들기 (AI 음성, Qwen3-TTS 1.7B, Apache 2.0). 특정한 사람의 목소리를 본뜨지 않는다.
#   design  voices.json의 설명글로 목소리 견본을 몇 개씩 만든다
#   lines   고른 견본의 목소리로 lines.json의 대사를 읽는다
# 쓰기: python make.py design|lines <모델 폴더> <나올 폴더> [이름,이름] [벌 수]
import sys, os, json, time, torch, numpy as np, soundfile as sf
torch.set_num_threads(int(os.environ.get('TH', '4')))
from qwen_tts import Qwen3TTSModel
here = os.path.dirname(os.path.abspath(__file__)); step, models, out = sys.argv[1:4]
only = sys.argv[4].split(',') if len(sys.argv) > 4 and sys.argv[4] else None; n = int(sys.argv[5]) if len(sys.argv) > 5 else 1
V = json.load(open(here + '/voices.json')); os.makedirs(out, exist_ok=True)
def load(k):
    m = Qwen3TTSModel.from_pretrained(f'{models}/Qwen3-TTS-12Hz-1.7B-{k}', device_map='cpu', dtype=torch.float32, attn_implementation='sdpa')
    return m
# 여러 개를 한꺼번에 만들면 훨씬 빠르다. 길이가 비슷한 것끼리 묶는다
def groups(jobs, size, n): jobs.sort(key=n); return [jobs[i:i + size] for i in range(0, len(jobs), size)]
B = int(os.environ.get('BATCH', '8')); C = float(os.environ.get('HEAT', '0.7'))          # 낮을수록 차분하게 읽는다
if step == 'design':
    m = load('VoiceDesign'); J = [(k, i) for i in range(n) for k in V if (not only or k in only) and not os.path.exists(f'{out}/{k}_{i}.wav')]
    for q in [J[i:i + B] for i in range(0, len(J), B)]:
        t = time.time(); torch.manual_seed(1000 + q[0][1] * 37); W, sr = m.generate_voice_design(text=[V[k]['ref'] for k, _ in q], language=['Korean'] * len(q), instruct=[V[k]['design'] for k, _ in q], max_new_tokens=300)
        for (k, i), w in zip(q, W): sf.write(f'{out}/{k}_{i}.wav', w, sr)
        print([f'{k}_{i} {len(w) / sr:.1f}' for (k, i), w in zip(q, W)], '걸린 시간', round(time.time() - t), flush=True)
else:
    L = json.load(open(here + '/lines.json')); m = load('Base'); P = {}
    J = [(l, i) for i in range(n) for l in L if (not only or l['id'] in only or l['who'] in only) and not os.path.exists(f"{out}/{l['id']}_{i}.wav")]
    for l, _ in J:
        k = l['who']
        if k not in P: P[k] = m.create_voice_clone_prompt(ref_audio=f'{here}/ref/{k}.wav', ref_text=V[k]['ref'])[0]
    say = lambda l: l.get('say', l['t'])
    # 원래는 줄마다 견본까지 통째로 소리로 푼다. 이어지는 데 필요한 끝 25칸(2초)만 함께 풀어서 시간을 아낀다
    tok = m.model.speech_tokenizer; full = tok.decode; ref_n = []; T = [0.0]
    def short(items):
        T.append(time.time()); W = []
        for c, r in zip([x['audio_codes'] for x in items], ref_n):
            k = max(0, r - 25); w, sr = full([{'audio_codes': c[k:]}]); w = w[0]; up = len(w) // max(1, c.shape[0] - k); W.append(np.concatenate([np.zeros(k * up, w.dtype), w]))
        T.append(time.time()); return W, sr
    tok.decode = short
    if os.environ.get('VERB'):
        c = [0, time.time()]
        def hook(*_):
            c[0] += 1
            if c[0] % 10 == 0: print('칸', c[0], round((time.time() - c[1]) / 10, 2), '초', flush=True); c[1] = time.time()
        m.model.talker.register_forward_hook(hook)
    for q in groups(J, B, lambda j: (j[1], len(say(j[0])))):
        ref_n[:] = [P[l['who']].ref_code.shape[0] for l, _ in q]; t = time.time(); torch.manual_seed(7 + q[0][1] * 101 + len(q[0][0]['id'])); W, sr = m.generate_voice_clone(text=[say(l) for l, _ in q], language=['Korean'] * len(q), voice_clone_prompt=[P[l['who']] for l, _ in q], max_new_tokens=int(40 + len(say(q[-1][0])) * 4), temperature=C, subtalker_temperature=C)
        for (l, i), w in zip(q, W): sf.write(f"{out}/{l['id']}_{i}.wav", w, sr)
        print([f"{l['id']}_{i} {len(w) / sr:.1f}" for (l, i), w in zip(q, W)], '걸린 시간', round(T[-2] - t), '+', round(T[-1] - T[-2]), flush=True)
