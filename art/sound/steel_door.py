#!/usr/bin/env python3
"""철문(현관 방화문) 소리를 만든다 → godot/assets/snd/*.wav

    python3 art/sound/steel_door.py

노크와 쾅쾅은 실제 철문을 반대편에서 두드린 녹음이 바탕이다(ffmpeg 필요).
  art/sound/src/freesound_637480_kyles_cc0.mp3
  "door metal knock heavy bang from other side.flac", kyles, https://freesound.org/s/637480/ (CC0 1.0)
녹음에 모자란 낮은 '쿵'만 아래의 셈으로 받쳐 준다. 손이 닿는 소리는 셈만으로 만든다.

북이나 나무판이 아니라 '속이 빈 두 겹 철판'이 떨리는 방식을 그대로 셈한다.
1. 주먹이 닿는 짧은 힘(5~9ms)이 문짝의 여러 떨림(모드)을 한꺼번에 깨운다. 때린 자리에 따라 세기가 다르다.
2. 낮은 떨림은 길게(쿵), 200~500Hz의 속 빈 울림은 중간(텅), 높은 떨림은 금세 사라진다.
3. 문은 문틀 안에서 조금 논다. 맞을 때마다 걸쇠쇠와 문틀에 부딪혀 덜컹거린다.
4. 좁은 현관과 콘크리트 계단통의 울림을 입힌다.
"""
import os
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot', 'assets', 'snd')
W, H = 0.90, 2.05                      # 문짝
rng = np.random.default_rng(402)


def band(x, lo=None, hi=None, order=2):
    if lo: x = sosfilt(butter(order, lo, 'high', fs=SR, output='sos'), x)
    if hi: x = sosfilt(butter(order, hi, 'low', fs=SR, output='sos'), x)
    return x


def modes():
    """문짝의 떨림들: (주파수, 가로 배수, 세로 배수, 사라지는 시간)"""
    out = []
    for m in range(1, 9):
        for n in range(1, 17):
            f = 58.0 * ((m / 1.0) ** 2 * 0.72 + (n * W / H) ** 2 * 1.45) ** 0.86
            if f > 5200: continue
            f *= 1 + rng.normal(0, 0.035)
            loss = 0.034 + 0.018 * (f / 1000) ** 0.7      # 속을 채운 유리솜이 떨림을 먹는다
            if 170 < f < 520: loss *= 0.62                 # 속 빈 철판의 '텅'
            out.append((f, m, n, 1 / (np.pi * f * loss)))
    return out


MODES = modes()


def strike(t_len, x, y, soft, amp):
    """(x, y) 자리를 soft초 동안 누르는 주먹 한 방"""
    N = int(t_len * SR)
    k = int(soft * SR)
    force = np.sin(np.pi * np.arange(k) / k) ** 1.6
    force = np.concatenate([force, np.zeros(64)])
    ir = np.zeros(N)
    t = np.arange(N) / SR
    for f, m, n, tau in MODES:
        w = np.sin(m * np.pi * x / W) * np.sin(n * np.pi * y / H)
        rad = 1.0 if (m % 2 and n % 2) else 0.45          # 짝수 떨림은 서로 지워져 덜 들린다
        rad *= min(1.0, f / 150.0) ** 2.0                 # 낮을수록 문 앞뒤의 공기가 서로 지워 소리가 작다
        ir += w * rad * np.exp(-t / tau) * np.sin(2 * np.pi * f * t) * (200.0 / (f + 60)) ** 0.25
    y_ = fftconvolve(ir, force)[:N] / k
    # 살과 뼈가 철판에 닿는 소리 (아주 짧고 어둡다)
    skin = band(rng.normal(0, 1, N) * np.exp(-t / 0.006), 250, 1500) * 0.05
    y_ = y_ / np.abs(y_).max()
    return amp * (y_ + skin)


def rattle(t_len, amp):
    """문이 문틀, 걸쇠, 경첩에 부딪혀 덜컹거린다"""
    N = int(t_len * SR)
    out = np.zeros(N)
    at = rng.uniform(0.011, 0.016)
    a = 1.0
    while a > 0.09 and at < 0.2:
        n = int(0.09 * SR)
        t = np.arange(n) / SR
        c = np.zeros(n)
        for f, d in ((417, .016), (683, .013), (1130, .010), (1790, .007), (2660, .005), (3900, .003)):
            c += np.sin(2 * np.pi * f * (1 + rng.normal(0, .03)) * t + rng.uniform(0, 6)) * np.exp(-t / d) * (600 / f) ** .5
        i = int(at * SR)
        out[i:i + n] += (c * a)[:max(0, min(n, N - i))]
        at += rng.uniform(0.013, 0.027)
        a *= rng.uniform(0.45, 0.7)
    return amp * out / 3.0


def reverb(x, tail=1.6):
    """현관(짧고 어두운 울림) + 문 너머 콘크리트 계단통(길고 낮은 울림)"""
    n = int(tail * SR)
    t = np.arange(n) / SR
    near = band(rng.normal(0, 1, n) * np.exp(-t / 0.05), 140, 3000)
    far = band(rng.normal(0, 1, n) * np.exp(-t / 0.33) * np.minimum(1, t / 0.03), 110, 800)
    for d, a in ((0.0057, .5), (0.0093, .38), (0.0141, .3), (0.0188, .2)):
        near[int(d * SR)] += a * 14
    x = np.concatenate([x, np.zeros(n)])
    wet = fftconvolve(x, near)[:len(x)] * 0.017 + fftconvolve(x, far)[:len(x)] * 0.0075
    return x + wet


def hits(plan, tail=1.4):
    """plan: [(때, 세기, 접촉시간, 덜컹)]"""
    end = plan[-1][0] + 0.8
    x = np.zeros(int(end * SR))
    for at, amp, soft, rt in plan:
        s = strike(0.75, W * rng.uniform(.40, .58), H * rng.uniform(.60, .66), soft, amp) + rattle(0.75, rt * amp)
        i = int(at * SR)
        x[i:i + len(s)] += s[:len(x) - i]
    return reverb(x, tail)


SRC = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'src', 'freesound_637480_kyles_cc0.mp3')


def recording(slow=1.0):
    """녹음을 읽는다. slow > 1이면 그만큼 느리고 낮게(더 무거운 문)"""
    import subprocess
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', SRC, '-ac', '1', '-ar', str(int(SR * slow)),
                          '-af', 'afftdn=nr=10:nf=-45', '-f', 's16le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.int16) / 32768.0


def onsets(x):
    """때린 순간들(초). 1ms마다의 세기가 갑자기 커지는 곳"""
    h = SR // 1000
    n = len(x) // h
    e = np.sqrt((band(x, 300)[:n * h].reshape(n, h) ** 2).mean(1))
    fast = np.convolve(e, np.ones(6) / 6)[:n]
    slow = np.concatenate([np.zeros(8), np.convolve(e, np.ones(40) / 40)[:n - 8]])
    d = fast - slow * 1.25
    out = []
    while True:
        i = int(np.argmax(d))
        if d[i] < 0.22 * fast.max(): break
        out.append(i)
        d[max(0, i - 130):i + 130] = -1
    # 앞머리가 잘리지 않게, 커지기 직전의 가장 조용한 곳까지 되돌아간다
    return [max(0, i - 40 + int(np.argmin(fast[max(0, i - 40):i])) - 6) / 1000 for i in sorted(out)]


def real_hits(plan, slow, tail=0.62):
    """plan: [(때, 세기, 몇 번째 타격)]. 타격마다 앞머리는 저마다의 것, 끝울림은 마지막 타격의 것을 잇는다"""
    x = recording(slow)
    on = onsets(x)
    n, cut, fade = int(tail * SR), int(.15 * SR), int(.05 * SR)
    last = x[int(on[-1] * SR):][:n].copy()
    last *= np.concatenate([np.ones(n - int(.2 * SR)), np.linspace(1, 0, int(.2 * SR)) ** 2])[:len(last)]
    out = np.zeros(int((plan[-1][0] + tail + .1) * SR))
    for at, amp, k in plan:
        s = last.copy()
        head = x[int(on[k] * SR):][:cut + fade]
        w = np.concatenate([np.ones(cut), np.linspace(1, 0, fade)])
        s[:cut + fade] = head * w + s[:cut + fade] * (1 - w)
        s[:44] *= np.linspace(0, 1, 44)
        i = int(at * SR)
        out[i:i + len(s)] += amp * s / np.sqrt((s[:cut] ** 2).mean())
    return out


def under(x, plan, share):
    """녹음 밑에 셈한 문짝의 낮은 울림을 받친다. share: 녹음에 견준 크기"""
    low = band(hits(plan), None, 420, 3)
    n = max(len(x), len(low))
    x, low = np.pad(x, (0, n - len(x))), np.pad(low, (0, n - len(low)))
    k = int(.15 * SR)
    return x + low * share * np.sqrt((x[:k] ** 2).mean() / (low[:k] ** 2).mean())


def save(name, x, peak_db, lead=0.0):
    import wave
    x = band(x, 34)
    x = np.tanh(x / np.abs(x).max() * 1.35)                # 큰 소리가 눌리는 느낌
    x = x / np.abs(x).max() * 10 ** (peak_db / 20)
    k = int(0.08 * SR)
    x[-k:] *= np.linspace(1, 0, k)
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767 + rng.uniform(-.5, .5, len(x))).astype(np.int16).tobytes())
    return x


if __name__ == '__main__':
    # 도겸의 노크: 느리고 무겁게 쿵, 쿵, 쿵
    at = (0, .46, .93)
    x = real_hits([(at[0], .86, -4), (at[1], .95, -2), (at[2], 1.0, -1)], 1.16)
    save('knock3', under(x, [(t + .012, a, .0042, .3) for t, a in zip(at, (.86, .95, 1.0))], 1.25), -1.0)
    # 형사의 노크: 짧고 분명하게 쿵쿵
    x = real_hits([(0, .95, -3), (.27, 1.0, -1)], 1.04)
    save('knock2', under(x, [(.012, .95, .0036, .3), (.282, 1.0, .0036, .3)], .95), -1.5)
    # 문을 열어 주지 않을 때: 녹음 끝의 연타를 그대로. 쾅쾅쾅쾅쾅!
    x = recording(1.06)
    on = onsets(x)[-5:]
    x = x[int(on[0] * SR):int((on[-1] + .75) * SR)].copy()
    x[-int(.25 * SR):] *= np.linspace(1, 0, int(.25 * SR)) ** 2
    print('쾅쾅 때:', [round(t - on[0], 2) for t in on])
    save('pound', under(x, [(t - on[0] + .012, 1.0, .003, .6) for t in on], .95), -0.3)
    # 손바닥이 문에 닿는다 (아주 작게)
    p = hits([(0, 1.0, .011, .0), (.19, .5, .014, .0)], .6)
    save('press', p, -9.0)
    # 복도 두꺼비집: 얇은 철 뚜껑이 열리는 소리와, 차단기를 내리는 '탁' (울림은 게임이 입힌다)
    n = int(.9 * SR); t = np.arange(n) / SR; lid = np.zeros(n)
    for f, d in ((233, .07), (391, .09), (612, .06), (947, .05), (1480, .03), (2210, .02)):
        for at, a in ((0, .5), (.17, .22), (.23, .12)):
            i = int(at * SR); lid[i:] += a * np.sin(2 * np.pi * f * t[:n - i] + f) * np.exp(-t[:n - i] / d) * (300 / f) ** .4
    save('lid', lid, -8.0)
    n = int(.5 * SR); t = np.arange(n) / SR; cut = np.zeros(n)
    for f, d in ((118, .035), (205, .03), (430, .02), (860, .014), (1700, .008), (3100, .005)):
        for at, a in ((0, .35), (.014, 1.0)):
            i = int(at * SR); cut[i:] += a * np.sin(2 * np.pi * f * t[:n - i] + f) * np.exp(-t[:n - i] / d) * (300 / f) ** .3
    save('cut', cut, -3.0)
