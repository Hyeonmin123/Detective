# 2단계: 연기(높낮이, 숨, 쉬는 곳)는 그대로 두고 목소리만 who/<사람>.flac으로 맞춘다. 고른 결과를 take/<id>.flac에 둔다
#   pip install chatterbox-tts      모델은 ResembleAI/chatterbox의 s3gen.safetensors (MIT). AI로 만든 소리라는 표시가 들리지 않게 들어간다
#   python same.py <모델 폴더> <사람> <나올 폴더> <파일...>
import sys, os, torch, soundfile as sf
from chatterbox.vc import ChatterboxVC
from chatterbox.models.s3gen import S3Gen
from safetensors.torch import load_file
here = os.path.dirname(os.path.abspath(__file__)); torch.set_num_threads(int(os.environ.get('TH', '4')))
s = S3Gen(); s.load_state_dict(load_file(sys.argv[1] + '/s3gen.safetensors'), strict=False); s.eval()
v = ChatterboxVC(s, 'cpu'); v.set_target_voice(f'{here}/who/{sys.argv[2]}.flac'); os.makedirs(sys.argv[3], exist_ok=True)
for f in sys.argv[4:]: torch.manual_seed(1); sf.write(f'{sys.argv[3]}/{os.path.basename(f)}', v.generate(f)[0].numpy(), v.sr); print(os.path.basename(f), flush=True)
