#!/usr/bin/env python3
"""말 없는 전화의 소리를 만든다 → godot/assets/snd/*.wav

    python3 art/sound/voice_call.py

전화 너머의 소리는 모두 전화선(350~3300Hz)을 거친다. 녹음은 쓰지 않고 셈만으로 만든다.
  line_room   이어진 채 조용한 방: 전화선의 잡음, 멀리서 웅웅거리는 가전제품 (되풀이)
  line_wind   이어진 채 바깥이 가까운 창고: 틈으로 새는 바람 (되풀이)
  breath      숨을 죽인 사람의 숨 두 번. 들이쉴 때는 높고 가늘게, 내쉴 때는 낮게 풀린다
  iron        멀리서 철문이 바람에 덜컹거린다
  buzz_far    전화 너머 책상 위에서 다른 휴대폰이 떤다
  hangup      끊긴 뒤의 신호음 세 번
  keys        문밖에서 가방을 열고 노트북 자판을 두드린다
"""
import os
import wave
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot', 'assets', 'snd')
rng = np.random.default_rng(643)


def band(x, lo=None, hi=None, order=2):
    if lo: x = sosfilt(butter(order, lo, 'high', fs=SR, output='sos'), x)
    if hi: x = sosfilt(butter(order, hi, 'low', fs=SR, output='sos'), x)
    return x


def noise(t):
    return rng.normal(0, 1, int(t * SR))


def phone(x):
    """전화선: 좁은 대역, 작은 스피커의 살짝 눌린 소리"""
    x = band(band(x, 350, 3300, 3), 350, 3300, 2)
    return np.tanh(x * 1.6) / 1.6


def slow(n, hz, lo, hi):
    """천천히 오르내리는 세기"""
    k = max(4, int(n / SR * hz) + 3)
    p = rng.uniform(lo, hi, k)
    x = np.linspace(0, k - 1, n)
    i = np.minimum(x.astype(int), k - 2)
    f = (1 - np.cos(np.pi * (x - i))) / 2
    return p[i] * (1 - f) + p[i + 1] * f


def seam(x, t=0.6):
    n = int(t * SR)
    k = np.linspace(0, 1, n)
    head = x[:n] * np.sqrt(k) + x[-n:] * np.sqrt(1 - k)
    return np.concatenate([head, x[n:-n]])


def room(x, t=0.35, wet=0.25):
    n = int(t * SR)
    ir = rng.normal(0, 1, n) * np.exp(-np.arange(n) / SR / (t / 5))
    ir /= np.sqrt((ir ** 2).sum())
    y = fftconvolve(x, ir)
    y[:len(x)] = y[:len(x)] * wet + x
    return y


def save(name, x, peak):
    x = x / np.abs(x).max() * peak
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((np.clip(x, -1, 1) * 32767).astype('<i2').tobytes())
    r = 20 * np.log10(np.sqrt((x ** 2).mean()) + 1e-9)
    print(f'{name:10s} {len(x) / SR:5.2f}초  꼭대기 {20 * np.log10(peak):5.1f}dB  평균 {r:5.1f}dB')


# ---------- 이어진 채 조용한 방 ----------
n = int(8.6 * SR)
t = np.arange(n) / SR
hiss = noise(8.6) * 0.5
hum = sum(a * np.sin(2 * np.pi * f * t + p) for f, a, p in [(360, .5, 0), (420, .8, 1), (480, .35, 2), (600, .25, .5), (840, .12, 1.4)])
save('line_room', seam(phone(hiss * slow(n, .7, .7, 1) + hum * slow(n, .4, .5, 1) * 0.22)), 0.16)

# ---------- 바람이 새는 창고 ----------
n = int(11.6 * SR)
w = np.zeros(n)
for f in (430, 640, 900):                                  # 문틈마다 다른 높이로 운다
    g = slow(n, .5, 0, 1) ** 2
    w += band(noise(11.6), f * .88, f * 1.12, 2) * g * (430 / f) ** .5 * 3
w += band(noise(11.6), 300, 1100) * slow(n, .6, .15, .9)
save('line_wind', seam(phone(w), 1.0), 0.26)


# ---------- 숨죽인 숨 ----------
def breath(dur, lo, hi, up, down, amp):
    m = int(dur * SR)
    k = np.linspace(0, 1, m)
    e = np.minimum(k / up, 1) ** 1.5 * np.minimum((1 - k) / down, 1) ** 2
    x = band(noise(dur), lo, hi) * .8 + band(noise(dur), hi * 1.1, hi * 1.9) * .35
    return x * e * (1 + .12 * slow(m, 9, -1, 1)) * amp


out = np.zeros(int(7.2 * SR))
at = 0.2
for a in (1.0, .72):
    for x, gap in ((breath(1.15, 900, 2100, .55, .3, .7 * a), .22), (breath(1.5, 450, 1250, .12, .8, a), .35)):
        i = int(at * SR); out[i:i + len(x)] += x
        at += len(x) / SR + gap
save('breath', phone(out), 0.42)

# ---------- 멀리서 덜컹거리는 철문 ----------
out = np.zeros(int(3.4 * SR))
for at, a in ((.15, .55), (.31, 1), (.38, .4), (1.5, .35), (1.62, .7), (1.7, .3)):
    m = int(1.2 * SR); tt = np.arange(m) / SR
    x = sum(np.sin(2 * np.pi * f * tt + rng.uniform(0, 6)) * np.exp(-tt / d) * g for f, d, g in
            [(388, .16, 1), (517, .12, .8), (731, .09, .55), (1090, .06, .4), (1710, .035, .3), (2480, .02, .22)])
    x += band(noise(1.2), 400, 2600) * np.exp(-tt / .02) * .7
    i = int(at * SR); out[i:i + m] += x * a
save('iron', phone(room(out, .9, .5))[:int(3.4 * SR)], 0.3)

# ---------- 전화 너머에서 떠는 휴대폰 ----------
out = np.zeros(int(2.4 * SR))
for at, d in ((0.05, .42), (.68, .42)):
    m = int(d * SR); tt = np.arange(m) / SR
    e = np.minimum(tt / .02, 1) * np.minimum((d - tt) / .03, 1)
    f0 = 158 + 3 * np.sin(2 * np.pi * 5 * tt)
    ph = 2 * np.pi * np.cumsum(f0) / SR
    x = sum(np.sin(ph * h + h) * g for h, g in [(1, .4), (2, .7), (3, 1), (4, .8), (5, .6), (6, .45), (8, .3), (10, .2)])
    rattle = band(noise(d), 900, 3000) * (np.sin(ph) > .6) * .8   # 책상 판에 닿았다 떨어졌다 한다
    i = int(at * SR); out[i:i + m] += (x * .35 + rattle) * e
save('buzz_far', phone(room(out, .5, .35))[:int(2.4 * SR)], 0.5)

# ---------- 끊김 ----------
out = np.zeros(int(1.9 * SR))
for i in range(3):
    m = int(.28 * SR); tt = np.arange(m) / SR
    e = np.minimum(tt / .006, 1) * np.minimum((.28 - tt) / .006, 1)
    j = int(i * .56 * SR); out[j:j + m] += (np.sin(2 * np.pi * 480 * tt) + np.sin(2 * np.pi * 620 * tt)) * .5 * e
save('hangup', phone(out), 0.2)

# ---------- 문밖의 가방과 자판 ----------
out = np.zeros(int(5.4 * SR))
m = int(.75 * SR); k = np.linspace(0, 1, m)
teeth = (np.sin(2 * np.pi * np.cumsum(60 + 90 * k) / SR) > .3).astype(float)
out[:m] += band(noise(.75) * teeth, 1500, 6500) * np.sin(np.pi * k) ** .6 * .5   # 지퍼
at = 1.7
while at < 5.0:
    m = int(.09 * SR); tt = np.arange(m) / SR
    a = rng.uniform(.45, 1)
    x = band(noise(.09), 1200, 5200) * np.exp(-tt / .004) + .5 * np.sin(2 * np.pi * rng.uniform(210, 290) * tt) * np.exp(-tt / .012)
    i = int(at * SR); out[i:i + m] += x[:len(out) - i] * a
    at += rng.choice([.09, .11, .14, .17, .34], p=[.25, .3, .22, .15, .08])
save('keys', room(out, .6, .3)[:int(5.4 * SR)], 0.5)
