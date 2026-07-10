import math
import wave
from pathlib import Path

RATE = 44100
OUT = Path("Resources/Sounds")
OUT.mkdir(parents=True, exist_ok=True)


def write(name, samples):
    path = OUT / name
    peak = max(0.001, max(abs(s) for s in samples))
    scale = 0.92 / peak
    with wave.open(str(path), "w") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        data = bytearray()
        for s in samples:
            v = max(-1, min(1, s * scale))
            data += int(v * 32767).to_bytes(2, "little", signed=True)
        f.writeframes(data)
    print(f"saved {path}")


def env(i, n, attack=0.01, release=0.12):
    t = i / RATE
    dur = n / RATE
    a = min(1, t / attack) if attack > 0 else 1
    r = min(1, max(0, (dur - t) / release)) if release > 0 else 1
    return min(a, r)


def bgm():
    dur = 4.0
    n = int(RATE * dur)
    notes = [55, 55, 65.4, 73.4, 82.4, 73.4, 65.4, 55]
    out = []
    for i in range(n):
        t = i / RATE
        beat = int(t * 2) % len(notes)
        beat_pos = (t * 2) % 1
        base = notes[beat]
        pulse = math.sin(2 * math.pi * base * t) * (0.22 if beat_pos < 0.55 else 0.06)
        tension = math.sin(2 * math.pi * (base * 2.01) * t) * 0.035
        hat = 0
        if beat_pos < 0.045:
            noise = math.sin(2 * math.pi * 7200 * t) + math.sin(2 * math.pi * 9100 * t)
            hat = noise * (1 - beat_pos / 0.045) * 0.055
        out.append((pulse + tension + hat) * 0.45)
    return out


def fanfare():
    parts = [(523.25, 0.13), (659.25, 0.13), (783.99, 0.28)]
    out = []
    for freq, dur in parts:
        n = int(RATE * dur)
        for i in range(n):
            e = env(i, n, attack=0.005, release=0.12)
            t = i / RATE
            out.append((math.sin(2 * math.pi * freq * t) + 0.45 * math.sin(2 * math.pi * freq * 2 * t)) * e * 0.45)
        out.extend([0] * int(RATE * 0.025))
    return out


def buzz():
    n = int(RATE * 0.12)
    out = []
    for i in range(n):
        t = i / RATE
        e = env(i, n, attack=0.002, release=0.08)
        out.append((math.sin(2 * math.pi * 120 * t) + 0.5 * math.sin(2 * math.pi * 95 * t)) * e * 0.4)
    return out


write("tension.wav", bgm())
write("record.wav", fanfare())
write("wrong.wav", buzz())

