"""PS1식 후처리: 15비트 색 + 4x4 순서 디더링, 정수배 확대.
사용법: python3 post.py raw/V1_light-on.png ...  (결과는 renders/에)"""
import sys, os
import numpy as np
from PIL import Image

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], dtype=np.float32)
SCALE = 4

def ps1(img):
    a = np.asarray(img.convert('RGB'), dtype=np.float32)
    h, w, _ = a.shape
    t = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
    t = (t / 16.0 - 0.5)[..., None]                    # -0.5 ~ 0.47
    q = np.floor(a / 255.0 * 31.0 + 0.5 + t)           # 채널당 5비트
    q = np.clip(q, 0, 31)
    out = (q * 255.0 / 31.0).round().astype(np.uint8)
    return Image.fromarray(out).resize((w * SCALE, h * SCALE), Image.NEAREST)

root = os.path.dirname(os.path.abspath(__file__))
os.makedirs(os.path.join(root, 'renders'), exist_ok=True)
for p in sys.argv[1:]:
    out = os.path.join(root, 'renders', os.path.basename(p))
    ps1(Image.open(p)).save(out)
    print('saved', out)
