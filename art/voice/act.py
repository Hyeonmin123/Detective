# 1단계: act.json의 사람(who)과 줄마다 적은 연기 지시로 같은 대사를 여러 번 연기하게 한다
#   pip install qwen-tts soundfile      모델은 Qwen/Qwen3-TTS-12Hz-1.7B-VoiceDesign (Apache 2.0)
#   python act.py <모델 폴더> <나올 폴더> <몇 번째-몇 번째> [사람이나 id, 쉼표로]      → <id>_<k>.wav
import sys, os, json, time, torch, soundfile as sf
from qwen_tts import Qwen3TTSModel
here = os.path.dirname(os.path.abspath(__file__)); torch.set_num_threads(int(os.environ.get('TH', '4')))
A = json.load(open(f'{here}/act.json')); L = {l['id']: l for l in json.load(open(f'{here}/lines.json'))}
out = sys.argv[2]; a, b = map(int, sys.argv[3].split('-')); only = sys.argv[4].split(',') if len(sys.argv) > 4 else None; os.makedirs(out, exist_ok=True)
B = int(os.environ.get('BATCH', '9'))          # 한꺼번에 만드는 수. 기억 공간이 모자라면 줄인다
m = Qwen3TTSModel.from_pretrained(sys.argv[1], device_map='cpu', dtype=torch.float32, attn_implementation='sdpa'); say = lambda i: L[i].get('say', L[i]['t'])
J = [(i, w, k) for k in range(a, b + 1) for w in A for i in A[w] if i in L and (not only or w in only or i in only) and not os.path.exists(f'{out}/{i}_{k}.wav')]
J.sort(key=lambda j: (j[2] // 2, len(say(j[0]))))
for q in [J[i:i + B] for i in range(0, len(J), B)]:
    t = time.time(); torch.manual_seed(500 + q[0][2] * 37 + len(q[0][0]))
    W, sr = m.generate_voice_design(text=[say(i) for i, _, _ in q], language=['Korean'] * len(q), instruct=[A[w]['who'] + ' ' + A[w][i] for i, w, _ in q], max_new_tokens=int(50 + len(say(q[-1][0])) * 5), temperature=.95, subtalker_temperature=.95)
    for (i, w, k), x in zip(q, W): sf.write(f'{out}/{i}_{k}.wav', x, sr)
    print([f'{i}_{k} {len(x) / sr:.1f}' for (i, w, k), x in zip(q, W)], round(time.time() - t), '초', flush=True)
