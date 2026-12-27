"""生成《慢半拍》音效：短促清脆的擦弹提示音。"""

import math
import os
import random
import struct
import wave

OUT = r"E:/Dev/slowmo/audio"
SR = 44100


def write_wav(name, samples):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name)
    with wave.open(path, "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        frames = b"".join(
            struct.pack("<h", max(-32767, min(32767, int(s * 32767)))) for s in samples
        )
        w.writeframes(frames)
    print("saved", path, len(samples), "samples")


def ping(freq=1046.5, dur=0.20):
    """快速起音 + 指数衰减，叠两次泛音做出金属感。"""
    out = []
    n = int(SR * dur)
    for i in range(n):
        t = i / SR
        attack = 1.0 - math.exp(-t * 900.0)
        decay = math.exp(-t * 26.0)
        s = math.sin(2 * math.pi * freq * t) * 0.62
        s += math.sin(2 * math.pi * freq * 2.0 * t) * 0.22
        s += math.sin(2 * math.pi * freq * 3.0 * t) * 0.08
        out.append(s * attack * decay * 0.9)
    return out


def hit(dur=0.28):
    """低频下滑 + 噪声冲击，做成"被撞"的闷响。"""
    rng = random.Random(7)
    out = []
    n = int(SR * dur)
    phase = 0.0
    for i in range(n):
        t = i / SR
        freq = 60.0 + 200.0 * math.exp(-t * 7.0)
        phase += 2.0 * math.pi * freq / SR
        tone = math.sin(phase) * 0.55
        noise = rng.uniform(-1.0, 1.0) * math.exp(-t * 38.0) * 0.45
        out.append((tone + noise) * math.exp(-t * 10.0))
    peak = max(abs(v) for v in out)
    return [v / peak * 0.85 for v in out]


def slowmo(dur=0.45):
    """高频下滑 + 缓慢衰减，做出"时间被拉长"的感觉。"""
    out = []
    n = int(SR * dur)
    phase = 0.0
    for i in range(n):
        t = i / SR
        freq = 220.0 + 680.0 * math.exp(-t * 5.0)
        phase += 2.0 * math.pi * freq / SR
        env = (1.0 - math.exp(-t * 60.0)) * math.exp(-t * 5.5)
        s = math.sin(phase) * 0.5 + math.sin(phase * 2.01) * 0.15
        out.append(s * env)
    peak = max(abs(v) for v in out)
    return [v / peak * 0.8 for v in out]


def pickup(dur=0.20):
    """两段式上行音，像拾取金币。"""
    out = []
    n = int(SR * dur)
    phase = 0.0
    for i in range(n):
        t = i / SR
        freq = 988.0 if t < 0.055 else 1318.5
        phase += 2.0 * math.pi * freq / SR
        env = min(1.0, t / 0.004) * math.exp(-t * 11.0)
        s = math.sin(phase) * 0.6 + math.sin(phase * 2.0) * 0.12
        out.append(s * env)
    peak = max(abs(v) for v in out)
    return [v / peak * 0.8 for v in out]


def over(dur=0.95):
    """缓慢下行，带低八度垫底，收尾沉下去。"""
    out = []
    n = int(SR * dur)
    phase = 0.0
    for i in range(n):
        t = i / SR
        freq = 110.0 + 330.0 * math.exp(-t * 2.2)
        phase += 2.0 * math.pi * freq / SR
        env = min(1.0, t / 0.02) * math.exp(-t * 1.9)
        s = math.sin(phase) * 0.5 + math.sin(phase * 0.5) * 0.22
        out.append(s * env)
    peak = max(abs(v) for v in out)
    return [v / peak * 0.82 for v in out]


def click(dur=0.06):
    """极短的界面点击音。"""
    rng = random.Random(3)
    out = []
    n = int(SR * dur)
    phase = 0.0
    for i in range(n):
        t = i / SR
        phase += 2.0 * math.pi * 1500.0 / SR
        env = math.exp(-t * 70.0)
        s = math.sin(phase) * 0.35 + rng.uniform(-1.0, 1.0) * 0.3 * math.exp(-t * 120.0)
        out.append(s * env)
    peak = max(abs(v) for v in out)
    return [v / peak * 0.7 for v in out]


def dash(dur=0.18):
    """噪声过可变低通 + 低频推力，做出短促的「嗖」。"""
    rng = random.Random(11)
    out = []
    n = int(SR * dur)
    low = 0.0
    phase = 0.0
    for i in range(n):
        t = i / SR
        alpha = 0.65 - 0.53 * (t / dur)
        low += alpha * (rng.uniform(-1.0, 1.0) - low)
        freq = 120.0 + 380.0 * math.exp(-t * 9.0)
        phase += 2.0 * math.pi * freq / SR
        env = min(1.0, t / 0.01) * math.exp(-t * 18.0)
        out.append((low * 1.1 + math.sin(phase) * 0.25) * env)
    peak = max(abs(v) for v in out)
    return [v / peak * 0.8 for v in out]


if __name__ == "__main__":
    write_wav("sfx_graze.wav", ping())
    write_wav("sfx_hit.wav", hit())
    write_wav("sfx_slowmo.wav", slowmo())
    write_wav("sfx_pickup.wav", pickup())
    write_wav("sfx_over.wav", over())
    write_wav("sfx_click.wav", click())
    write_wav("sfx_dash.wav", dash())
