import math
import os
import random
import wave
from array import array

SR = 22050
TAU = 2 * math.pi
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
MUSIC_DIR = os.path.join(ROOT, "assets", "audio", "music")


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12.0)


def nsamp(dur):
    return max(1, int(round(dur * SR)))


def phases(f0, f1, n, vib_hz=0.0, vib_amt=0.0):
    if f1 is None or abs(f1 - f0) < 1e-6:
        if vib_amt:
            return [TAU * f0 * i / SR + vib_amt * math.sin(TAU * vib_hz * i / SR) for i in range(n)]
        return [TAU * f0 * i / SR for i in range(n)]
    k = math.log(f1 / f0)
    d = n / SR
    return [TAU * f0 * d * (math.exp(k * i / n) - 1) / k for i in range(n)]


def lowpass(x, cutoff):
    a = 1 - math.exp(-TAU * cutoff / SR)
    y = 0.0
    out = []
    for v in x:
        y += a * (v - y)
        out.append(y)
    return out


def highpass(x, cutoff):
    lp = lowpass(x, cutoff)
    return [a - b for a, b in zip(x, lp)]


def tone(kind, f0, dur, f1=None, duty=0.5, env=None, vib=(0.0, 0.0), lp=None):
    n = nsamp(dur)
    if kind == "noise":
        rng = random.Random(int(f0 * 1000) + n)
        w = [rng.uniform(-1, 1) for _ in range(n)]
    else:
        ph = phases(f0, f1, n, vib[0], vib[1])
        if kind == "sine":
            w = [math.sin(p) for p in ph]
        elif kind == "triangle":
            w = [2 / math.pi * math.asin(math.sin(p)) for p in ph]
        elif kind == "saw":
            w = [2 * ((p / TAU) % 1.0) - 1 for p in ph]
        else:
            w = [(1.0 - duty) if (p / TAU) % 1.0 < duty else -duty for p in ph]
    if lp:
        w = lowpass(w, lp)
    if env:
        w = [a * b for a, b in zip(w, env)]
    return w


def adsr(n, a, d, s, r):
    an, dn = nsamp(a), max(1, nsamp(d))
    rn = min(nsamp(r), n // 2)
    out = []
    for i in range(n):
        if i < an:
            v = (i + 1) / (an + 1)
        elif i < an + dn:
            v = 1.0 - (1.0 - s) * (i - an) / dn
        elif i >= n - rn:
            v = s * (n - i) / (rn + 1)
        else:
            v = s
        out.append(v)
    return out


def decay(n, tau):
    t = max(1.0, tau * SR)
    return [math.exp(-i / t) for i in range(n)]


def fit(samples, n):
    return samples + [0.0] * (n - len(samples)) if len(samples) < n else samples[:n]


def mixdown(length, layers):
    n = nsamp(length)
    buf = [0.0] * n
    for start, samples, gain in layers:
        s = nsamp(start)
        for i, v in enumerate(samples):
            j = s + i
            if 0 <= j < n:
                buf[j] += v * gain
    return buf


def finish(samples, peak_db):
    peak = max(1e-9, max(abs(v) for v in samples))
    g = 10 ** (peak_db / 20) / peak
    return [math.tanh(0.8 * v * g) / 0.8 for v in samples]


def write_wav(path, samples):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    data = array("h", (int(max(-1.0, min(1.0, v)) * 32767) for v in samples))
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def fade_tail(samples, dur=0.004):
    n = nsamp(dur)
    out = list(samples)
    for i in range(n):
        out[-n + i] *= (n - i) / (n + 1)
    return out


def sfx_jump():
    n = nsamp(0.16)
    e = adsr(n, 0.004, 0.06, 0.55, 0.06)
    return mixdown(0.16, [(0, tone("pulse", 300, 0.16, 640, 0.5, e), 0.8)])


def sfx_land():
    n = nsamp(0.11)
    thud = tone("sine", 150, 0.11, 55, env=decay(n, 0.035))
    n2 = nsamp(0.06)
    crunch = tone("noise", 11, 0.06, env=decay(n2, 0.015), lp=1400)
    return mixdown(0.11, [(0, thud, 0.9), (0, crunch, 0.45)])


def sfx_flash():
    n = nsamp(0.38)
    sweep = tone("sine", 900, 0.38, 2600, env=adsr(n, 0.01, 0.1, 0.5, 0.22))
    harm = tone("triangle", 1800, 0.38, 5200, env=adsr(n, 0.01, 0.08, 0.3, 0.2))
    n3 = nsamp(0.12)
    shimmer = tone("noise", 23, 0.12, env=decay(n3, 0.04))
    shimmer = highpass(shimmer, 4500)
    return mixdown(0.38, [(0, sweep, 0.7), (0, harm, 0.25), (0.02, shimmer, 0.3)])


def sfx_fizzle():
    n = nsamp(0.32)
    noise = tone("noise", 31, 0.32, lp=1800)
    sput = [1.0 if (i // 90) % 3 != 2 else 0.15 for i in range(n)]
    noise = [a * b * c for a, b, c in zip(noise, sput, decay(n, 0.2))]
    tone_l = tone("triangle", 240, 0.32, 120, env=adsr(n, 0.01, 0.2, 0.4, 0.08))
    return mixdown(0.32, [(0, noise, 0.7), (0, tone_l, 0.25)])


def sfx_firefly():
    a = tone("sine", 1320, 0.09, env=decay(nsamp(0.09), 0.03))
    b = tone("sine", 1760, 0.12, env=decay(nsamp(0.12), 0.04))
    c = tone("triangle", 2640, 0.08, env=decay(nsamp(0.08), 0.02))
    return mixdown(0.18, [(0, a, 0.6), (0.05, b, 0.6), (0.1, c, 0.25)])


def sfx_shard():
    layers = []
    for i, f in enumerate((1046.5, 1318.5, 1568.0, 2093.0)):
        d = 0.22
        layers.append((i * 0.06, tone("sine", f, d, env=decay(nsamp(d), 0.07)), 0.5))
        layers.append((i * 0.06, tone("triangle", f * 2, d, env=decay(nsamp(d), 0.04)), 0.15))
    return mixdown(0.42, layers)


def sfx_hurt():
    n = nsamp(0.24)
    sq = tone("pulse", 420, 0.24, 150, 0.3, adsr(n, 0.003, 0.08, 0.6, 0.06))
    n2 = nsamp(0.1)
    nz = tone("noise", 41, 0.1, env=decay(n2, 0.03), lp=2500)
    return mixdown(0.24, [(0, sq, 0.75), (0, nz, 0.4)])


def sfx_stomp():
    n = nsamp(0.14)
    body = tone("sine", 260, 0.14, 70, env=decay(n, 0.045))
    n2 = nsamp(0.03)
    click = tone("noise", 51, 0.03, env=decay(n2, 0.01))
    click = highpass(click, 2000)
    return mixdown(0.14, [(0, body, 0.9), (0, click, 0.35)])


def sfx_stun():
    n = nsamp(0.36)
    wob = tone("triangle", 520, 0.36, 260, env=adsr(n, 0.005, 0.15, 0.5, 0.1), vib=(13.0, 3.0))
    ring = tone("sine", 1040, 0.36, 520, env=adsr(n, 0.005, 0.1, 0.3, 0.1), vib=(13.0, 3.0))
    return mixdown(0.36, [(0, wob, 0.6), (0, ring, 0.3)])


def sfx_checkpoint():
    a = tone("triangle", 659.3, 0.22, env=adsr(nsamp(0.22), 0.005, 0.05, 0.6, 0.08))
    b = tone("triangle", 880.0, 0.34, env=adsr(nsamp(0.34), 0.005, 0.08, 0.6, 0.18))
    c = tone("sine", 1760.0, 0.34, env=adsr(nsamp(0.34), 0.01, 0.1, 0.4, 0.18))
    return mixdown(0.52, [(0, a, 0.6), (0, tone("sine", 1318.5, 0.22, env=decay(nsamp(0.22), 0.06)), 0.2), (0.16, b, 0.6), (0.16, c, 0.25)])


def sfx_gate():
    n = nsamp(0.5)
    rumble = tone("noise", 61, 0.5, env=adsr(n, 0.03, 0.2, 0.7, 0.15), lp=700)
    grind = tone("pulse", 62, 0.5, 96, 0.5, adsr(n, 0.02, 0.2, 0.6, 0.12), lp=500)
    n2 = nsamp(0.05)
    clank = tone("noise", 62, 0.05, env=decay(n2, 0.015))
    clank = highpass(clank, 1800)
    return mixdown(0.52, [(0, rumble, 0.7), (0, grind, 0.35), (0.44, clank, 0.5), (0.44, tone("triangle", 392, 0.08, env=decay(nsamp(0.08), 0.03)), 0.3)])


def sfx_beacon():
    layers = []
    for i, f in enumerate((523.3, 659.3, 784.0, 1046.5)):
        d = 0.9
        layers.append((i * 0.03, tone("sine", f, d, env=adsr(nsamp(d), 0.25, 0.2, 0.6, 0.4)), 0.4))
        layers.append((i * 0.03, tone("triangle", f, d, env=adsr(nsamp(d), 0.25, 0.2, 0.5, 0.4)), 0.15))
    n = nsamp(0.9)
    shimmer = tone("noise", 71, 0.9, env=adsr(n, 0.3, 0.2, 0.4, 0.35))
    shimmer = highpass(shimmer, 6000)
    layers.append((0.0, shimmer, 0.12))
    return mixdown(0.95, layers)


def sfx_boss_hit():
    n = nsamp(0.6)
    boom = tone("sine", 120, 0.6, 38, env=decay(n, 0.16))
    n2 = nsamp(0.14)
    burst = tone("noise", 81, 0.14, env=decay(n2, 0.05), lp=3000)
    crunch = tone("pulse", 55, 0.35, 40, 0.3, adsr(nsamp(0.35), 0.003, 0.12, 0.5, 0.1), lp=900)
    return mixdown(0.6, [(0, boom, 0.9), (0, burst, 0.7), (0, crunch, 0.4)])


def sfx_defeat():
    layers = []
    for i, f in enumerate((392.0, 329.6, 261.6, 196.0)):
        d = 0.16
        layers.append((i * 0.13, tone("pulse", f, d, f * 0.97, 0.5, adsr(nsamp(d), 0.005, 0.05, 0.6, 0.05), vib=(6.0, 0.5)), 0.5))
        layers.append((i * 0.13, tone("triangle", f / 2, d, env=adsr(nsamp(d), 0.005, 0.05, 0.6, 0.05)), 0.3))
    return mixdown(0.6, layers)


def sfx_ui_click():
    n = nsamp(0.03)
    tick = tone("pulse", 1200, 0.03, 900, 0.5, decay(n, 0.01))
    n2 = nsamp(0.012)
    click = tone("noise", 91, 0.012, env=decay(n2, 0.004))
    click = highpass(click, 3000)
    return mixdown(0.05, [(0, tick, 0.5), (0, click, 0.4)])


def sfx_heart():
    a = tone("triangle", 660, 0.12, 990, env=adsr(nsamp(0.12), 0.004, 0.04, 0.6, 0.04))
    b = tone("sine", 1320, 0.1, env=adsr(nsamp(0.1), 0.004, 0.04, 0.5, 0.05))
    return mixdown(0.22, [(0, a, 0.6), (0.07, b, 0.5), (0.07, tone("triangle", 990, 0.12, env=adsr(nsamp(0.12), 0.004, 0.04, 0.6, 0.05)), 0.4)])


def sfx_key():
    layers = []
    for i, f in enumerate((2093.0, 2637.0, 3136.0, 4186.0)):
        d = 0.26
        layers.append((i * 0.025, tone("sine", f, d, env=decay(nsamp(d), 0.08)), 0.4))
    n = nsamp(0.02)
    click = tone("noise", 101, 0.02, env=decay(n, 0.006))
    click = highpass(click, 4000)
    layers.append((0, click, 0.5))
    return mixdown(0.3, layers)


def sfx_mushroom():
    n = nsamp(0.26)
    boing = tone("sine", 180, 0.26, 900, env=adsr(n, 0.005, 0.08, 0.5, 0.08), vib=(22.0, 2.5))
    boing2 = tone("triangle", 180, 0.26, 900, env=adsr(n, 0.005, 0.08, 0.4, 0.08), vib=(22.0, 2.5))
    return mixdown(0.26, [(0, boing, 0.7), (0, boing2, 0.3)])


def sfx_splash():
    n = nsamp(0.36)
    noise = tone("noise", 111, 0.36, env=adsr(n, 0.008, 0.12, 0.3, 0.14), lp=2600)
    layers = [(0, noise, 0.8)]
    for i, t in enumerate((0.05, 0.12, 0.2)):
        layers.append((t, tone("sine", 500 + i * 150, 0.07, 900 + i * 200, env=decay(nsamp(0.07), 0.025)), 0.25))
    return mixdown(0.36, layers)


def sfx_poof():
    n = nsamp(0.22)
    noise = tone("noise", 121, 0.22, env=adsr(n, 0.02, 0.08, 0.4, 0.1), lp=1000)
    puff = tone("sine", 220, 0.22, 90, env=adsr(n, 0.01, 0.06, 0.3, 0.1))
    return mixdown(0.22, [(0, noise, 0.8), (0, puff, 0.3)])


def sfx_crumble():
    rng = random.Random(7)
    layers = []
    n = nsamp(0.45)
    layers.append((0, tone("noise", 131, 0.45, env=adsr(n, 0.01, 0.25, 0.3, 0.15), lp=400), 0.5))
    t = 0.0
    while t < 0.42:
        d = 0.03
        layers.append((t, tone("noise", rng.randrange(1000), d, env=decay(nsamp(d), 0.008), lp=2200), 0.5))
        t += rng.uniform(0.015, 0.06) * (1 + t)
    return mixdown(0.45, layers)


def sfx_jet():
    n = nsamp(0.5)
    low = tone("noise", 141, 0.5, env=adsr(n, 0.05, 0.25, 0.6, 0.15), lp=600)
    high = tone("noise", 142, 0.5, env=adsr(n, 0.12, 0.15, 0.5, 0.15))
    high = highpass(high, 2500)
    roar = tone("saw", 90, 0.5, 70, env=adsr(n, 0.05, 0.2, 0.5, 0.15), lp=500)
    return mixdown(0.5, [(0, low, 0.8), (0.03, high, 0.35), (0, roar, 0.25)])


def sfx_swoop():
    n = nsamp(0.32)
    noise = tone("noise", 151, 0.32, env=adsr(n, 0.08, 0.1, 0.5, 0.12))
    noise = highpass(noise, 800)
    pitch = tone("sine", 700, 0.32, 200, env=adsr(n, 0.06, 0.1, 0.5, 0.12))
    return mixdown(0.32, [(0, noise, 0.6), (0, pitch, 0.3)])


def sfx_icicle():
    n = nsamp(0.09)
    burst = tone("noise", 161, 0.09, env=decay(n, 0.025))
    burst = highpass(burst, 5000)
    a = tone("sine", 3200, 0.22, env=decay(nsamp(0.22), 0.07))
    b = tone("sine", 4200, 0.18, env=decay(nsamp(0.18), 0.05))
    return mixdown(0.24, [(0, burst, 0.6), (0, a, 0.4), (0.03, b, 0.3)])


def sfx_bounce():
    n = nsamp(0.18)
    a = tone("triangle", 300, 0.18, 1200, env=adsr(n, 0.004, 0.05, 0.5, 0.05), vib=(18.0, 2.0))
    b = tone("sine", 300, 0.18, 1200, env=adsr(n, 0.004, 0.05, 0.4, 0.05))
    return mixdown(0.18, [(0, a, 0.6), (0, b, 0.4)])


def sfx_unlock():
    layers = []
    for t in (0.0, 0.08):
        n = nsamp(0.025)
        c = tone("noise", 171 + int(t * 100), 0.025, env=decay(n, 0.006))
        c = highpass(c, 2500)
        layers.append((t, c, 0.6))
        layers.append((t, tone("pulse", 500, 0.03, 300, 0.5, decay(nsamp(0.03), 0.008)), 0.25))
    layers.append((0.13, tone("sine", 1568, 0.2, env=decay(nsamp(0.2), 0.07)), 0.4))
    layers.append((0.17, tone("sine", 2093, 0.2, env=decay(nsamp(0.2), 0.08)), 0.35))
    return mixdown(0.38, layers)


SFX = {name[4:]: fn for name, fn in globals().items() if name.startswith("sfx_")}


class Track:
    def __init__(self, bpm, bars, beats=4):
        self.bpm = bpm
        self.spb = 60.0 / bpm
        self.bars = bars
        self.n = int(round(bars * beats * self.spb * SR))
        self.buf = [0.0] * self.n

    def add(self, samples, beat, gain=1.0):
        s = int(round(beat * self.spb * SR))
        n = self.n
        buf = self.buf
        for i, v in enumerate(samples):
            buf[(s + i) % n] += v * gain


def lead(freq, dur, duty=0.5, vib=0.0):
    n = nsamp(dur)
    e = adsr(n, 0.006, min(0.12, dur * 0.3), 0.65, 0.05)
    return tone("pulse", freq, dur, duty=duty, env=e, vib=(5.5, vib))


def bass(freq, dur):
    n = nsamp(dur)
    e = adsr(n, 0.004, min(0.1, dur * 0.4), 0.7, 0.04)
    return tone("triangle", freq, dur, env=e)


def pump(freq, dur):
    n = nsamp(dur)
    e = adsr(n, 0.003, 0.08, 0.5, 0.03)
    return tone("pulse", freq, dur, None, 0.5, e, lp=900)


def bell(freq, dur):
    n = nsamp(dur)
    ph = phases(freq, None, n)
    d1, d2, d3 = decay(n, dur * 0.35), decay(n, dur * 0.12), decay(n, dur * 0.07)
    return [(math.sin(p) * a + 0.45 * math.sin(2.76 * p) * b + 0.25 * math.sin(5.4 * p) * c) * min(1.0, i / 40) for i, (p, a, b, c) in enumerate(zip(ph, d1, d2, d3))]


def pad(freq, dur, attack=0.3, release=0.5, cutoff=900):
    n = nsamp(dur)
    e = adsr(n, attack, 0.1, 0.85, release)
    a = tone("saw", freq * 0.995, dur, env=e, vib=(4.0, 0.4))
    b = tone("saw", freq * 1.005, dur, env=e, vib=(3.3, 0.4))
    return lowpass([(x + y) * 0.5 for x, y in zip(a, b)], cutoff)


def choir(freq, dur):
    n = nsamp(dur)
    e = adsr(n, 0.45, 0.2, 0.85, 0.7)
    a = tone("saw", freq * 0.99, dur, env=e, vib=(5.0, 0.6))
    b = tone("saw", freq * 1.01, dur, env=e, vib=(4.3, 0.6))
    c = tone("sine", freq * 2, dur, env=e)
    return lowpass([(x + y) * 0.4 + z * 0.3 for x, y, z in zip(a, b, c)], 1300)


def kick():
    n = nsamp(0.28)
    ph = phases(150, 42, n)
    e = decay(n, 0.1)
    body = [math.sin(p) * v for p, v in zip(ph, e)]
    click = fit(tone("noise", 1, 0.015, env=decay(nsamp(0.015), 0.005)), n)
    return [b * 0.9 + c * 0.3 for b, c in zip(body, click)]


def snare(seed):
    n = nsamp(0.2)
    noise = highpass(tone("noise", seed, 0.2), 1500)
    e = decay(n, 0.06)
    body = tone("triangle", 190, 0.2, env=decay(n, 0.04))
    return [a * v * 0.6 + b * 0.5 for a, v, b in zip(noise, e, body)]


def hat(seed, open_=False):
    dur = 0.2 if open_ else 0.06
    n = nsamp(dur)
    e = decay(n, 0.07 if open_ else 0.02)
    noise = highpass(tone("noise", seed, dur), 7000)
    return [a * v for a, v in zip(noise, e)]


def timpani(freq=82):
    n = nsamp(1.2)
    ph = phases(freq, freq * 0.78, n)
    e = decay(n, 0.45)
    body = [math.sin(p) * v for p, v in zip(ph, e)]
    noise = fit(lowpass(tone("noise", 7, 0.08), 500), n)
    return [b + c * 0.5 for b, c in zip(body, noise)]


def drums(tr, kick_pat="", snare_pat="", hat_pat="", kick_gain=0.5, snare_gain=0.35, hat_gain=0.12, extra=None):
    k, s, h, o = kick(), snare(3), hat(5), hat(9, True)
    for b in range(tr.bars):
        for i, ch in enumerate(kick_pat):
            if ch == "x":
                tr.add(k, b * 4 + i / 4, kick_gain)
        for i, ch in enumerate(snare_pat):
            if ch == "x":
                tr.add(s, b * 4 + i / 4, snare_gain)
        for i, ch in enumerate(hat_pat):
            if ch == "x":
                tr.add(h, b * 4 + i / 4, hat_gain)
            elif ch == "X":
                tr.add(h, b * 4 + i / 4, hat_gain * 1.8)
            elif ch == "o":
                tr.add(o, b * 4 + i / 4, hat_gain * 1.6)
        if extra:
            extra(tr, b)


def melody(tr, notes, inst, gain, bars_offset=0):
    for b, bar_notes in enumerate(notes):
        for beat, m, dur in bar_notes:
            tr.add(inst(midi(m), dur * tr.spb), (b + bars_offset) * 4 + beat, gain)


def chords(tr, progression, inst, gain, beats=4):
    for b, chord in enumerate(progression):
        for m in chord:
            tr.add(inst(midi(m), beats * tr.spb), b * 4, gain)


def echo(buf, delay, taps=(0.45, 0.22, 0.1)):
    n = len(buf)
    d = nsamp(delay)
    out = list(buf)
    for k, g in enumerate(taps, 1):
        for i in range(n):
            out[i] += buf[(i - k * d) % n] * g
    return out


def music_title():
    tr = Track(90, 8)
    chords(tr, [[48, 55, 64], [43, 50, 59], [45, 52, 60], [41, 48, 57]] * 2, lambda f, d: pad(f, d, 0.3, 0.6, 800), 0.06)
    for b, r in enumerate([48, 55, 57, 53] * 2):
        tr.add(bass(midi(r), 3.5 * tr.spb), b * 4, 0.35)
        tr.add(bass(midi(r + 7), 1.2 * tr.spb), b * 4 + 2.5, 0.22)
    melody(tr, [
        [(0, 76, 1), (1, 79, 1), (2, 81, .5), (2.5, 79, .5), (3, 76, 1)],
        [(0, 74, 1.5), (1.5, 76, .5), (2, 74, 1), (3, 71, 1)],
        [(0, 72, 1), (1, 76, 1), (2, 81, 1), (3, 79, 1)],
        [(0, 77, 2), (2, 76, 1), (3, 74, 1)],
        [(0, 76, 1), (1, 79, 1), (2, 84, 1.5), (3.5, 83, .5)],
        [(0, 81, 1), (1, 79, 1), (2, 74, 2)],
        [(0, 76, 1), (1, 77, 1), (2, 76, 1), (3, 72, 1)],
        [(0, 74, 3)],
    ], lambda f, d: lead(f, d, 0.5, 0.4), 0.22)
    drums(tr, kick_pat="x...............", hat_pat="..x...x...x...x.", kick_gain=0.3, hat_gain=0.07)
    return finish(tr.buf, -6)


def music_w1():
    tr = Track(100, 8)
    chords(tr, [[53, 57, 60], [50, 53, 57], [53, 58, 62], [52, 55, 60]] * 2, lambda f, d: pad(f, d, 0.15, 0.3, 1000), 0.05)
    for b, r in enumerate([53, 50, 58, 48] * 2):
        tr.add(bass(midi(r), 1.6 * tr.spb), b * 4, 0.4)
        tr.add(bass(midi(r + 7), 1.2 * tr.spb), b * 4 + 2, 0.3)
        tr.add(bass(midi(r + 12), 0.6 * tr.spb), b * 4 + 3.5, 0.2)
    melody(tr, [
        [(0, 69, 1), (1, 72, 1), (2, 77, 1.5), (3.5, 76, .5)],
        [(0, 74, 1), (1, 77, 1), (2, 81, 2)],
        [(0, 79, 1), (1, 77, 1), (2, 74, 1.5), (3.5, 77, .5)],
        [(0, 76, 2), (2, 79, 2)],
        [(0, 81, 1), (1, 79, 1), (2, 77, 1), (3, 72, 1)],
        [(0, 74, 1), (1, 76, 1), (2, 77, 1.5), (3.5, 81, .5)],
        [(0, 82, 1), (1, 81, 1), (2, 79, 1), (3, 77, 1)],
        [(0, 76, 2), (2, 74, 1), (3, 72, 1)],
    ], lambda f, d: lead(f, d, 0.5, 0.35), 0.24)
    drums(tr, kick_pat="x.......x.......", snare_pat="....x.......x...", hat_pat="..x...x...x...x.", kick_gain=0.4, snare_gain=0.14, hat_gain=0.09)
    return finish(tr.buf, -6)


def music_w2():
    tr = Track(72, 8)
    roots = [57, 52, 53, 55] * 2
    arp = Track(72, 8)
    for b, r in enumerate(roots):
        for i, iv in enumerate([0, 7, 12, 15, 19, 15, 12, 7]):
            arp.add(lead(midi(r + iv), 0.42 * tr.spb, 0.25), b * 4 + i * 0.5, 0.16)
    melody(arp, [
        [(0, 76, 4)],
        [(0, 74, 4)],
        [(0, 72, 2), (2, 69, 2)],
        [(0, 71, 4)],
        [(0, 76, 2), (2, 81, 2)],
        [(0, 79, 4)],
        [(0, 77, 2), (2, 76, 2)],
        [(0, 74, 4)],
    ], lambda f, d: bell(f, d), 0.3)
    wet = echo(arp.buf, 0.625)
    for i in range(tr.n):
        tr.buf[i] += wet[i]
    for b, r in enumerate(roots):
        tr.add(bass(midi(r - 12), 3.8 * tr.spb), b * 4, 0.3)
    chords(tr, [[57, 60, 64], [52, 55, 59], [53, 57, 60], [55, 59, 62]] * 2, lambda f, d: pad(f, d, 0.6, 0.8, 600), 0.05)
    for beat, m in ((5.5, 88), (13.25, 84), (21.75, 91), (27.5, 86)):
        tr.add(bell(midi(m), 0.5), beat, 0.1)
    return finish(tr.buf, -6)


def music_w3():
    tr = Track(120, 12)
    chords(tr, [[62, 66, 69], [61, 64, 69], [62, 66, 71], [59, 62, 67]] * 3, lambda f, d: pad(f, d, 0.08, 0.25, 1600), 0.06)
    for b, r in enumerate([50, 57, 47, 55] * 3):
        for i in range(8):
            m = r if i % 2 == 0 else r + 7
            tr.add(bass(midi(m), 0.45 * tr.spb), b * 4 + i * 0.5, 0.34 if i % 4 == 0 else 0.26)
    melody(tr, [
        [(0, 78, 1), (1, 81, 1), (2, 86, 2)],
        [(0, 85, 1), (1, 81, 1), (2, 76, 2)],
        [(0, 83, 1), (1, 86, 1), (2, 90, 1), (3, 86, 1)],
        [(0, 79, 1), (1, 83, 1), (2, 86, 2)],
        [(0, 81, 1), (1, 78, 1), (2, 74, 1), (3, 78, 1)],
        [(0, 76, 2), (2, 81, 2)],
        [(0, 78, 1), (1, 81, 1), (2, 83, 2)],
        [(0, 81, 1), (1, 79, 1), (2, 83, 2)],
        [(0, 86, 1.5), (1.5, 85, .5), (2, 81, 2)],
        [(0, 88, 1), (1, 85, 1), (2, 81, 2)],
        [(0, 79, 1), (1, 81, 1), (2, 83, 1), (3, 86, 1)],
        [(0, 85, 2), (2, 76, 2)],
    ], lambda f, d: bell(f, d), 0.3)
    drums(tr, kick_pat="x.......x.......", snare_pat="....x.......x...", hat_pat="x.X.x.X.x.X.x.X.", kick_gain=0.45, snare_gain=0.3, hat_gain=0.11)
    return finish(tr.buf, -6)


def music_w4():
    tr = Track(130, 12)
    prog = [(52, 3, 55), (48, 4, 52), (50, 4, 57), (52, 3, 55)]
    for b in range(12):
        r, third, fifth = prog[b % 4]
        for i in range(8):
            m = [r, r, r, r + third, r, r, fifth, r][i]
            tr.add(pump(midi(m), 0.42 * tr.spb), b * 4 + i * 0.5, 0.3 if i % 2 == 0 else 0.24)
        tr.add(pad(midi(r - 12), 4 * tr.spb, 0.05, 0.1, 350), b * 4, 0.25)
    melody(tr, [
        [(0, 76, .5), (0.5, 79, .5), (1, 76, .5), (1.5, 74, .5), (2, 71, 1), (3, 74, 1)],
        [(0, 76, .5), (0.5, 79, .5), (1, 81, .5), (1.5, 79, .5), (2, 76, 2)],
        [(0, 79, .5), (0.5, 76, .5), (1, 72, .5), (1.5, 76, .5), (2, 79, 1), (3, 81, 1)],
        [(0, 78, .5), (0.5, 74, .5), (1, 78, .5), (1.5, 81, .5), (2, 86, 2)],
        [(0, 76, .5), (0.5, 79, .5), (1, 76, .5), (1.5, 74, .5), (2, 71, 1), (3, 74, 1)],
        [(0, 76, .5), (0.5, 79, .5), (1, 81, .5), (1.5, 79, .5), (2, 76, 2)],
        [(0, 76, 1), (1, 79, 1), (2, 84, 2)],
        [(0, 86, .5), (0.5, 84, .5), (1, 81, .5), (1.5, 78, .5), (2, 74, 2)],
        [(0, 83, 1), (1, 88, 1), (2, 79, .5), (2.5, 81, .5), (3, 83, 1)],
        [(0, 84, 1), (1, 83, .5), (1.5, 81, .5), (2, 79, 2)],
        [(0, 81, 1), (1, 78, 1), (2, 74, 1), (3, 78, 1)],
        [(0, 76, .5), (0.5, 79, .5), (1, 83, .5), (1.5, 88, .5), (2, 83, 1), (3, 79, .5), (3.5, 76, .5)],
    ], lambda f, d: lead(f, d, 0.25), 0.2)

    def extra(t, b):
        if b % 4 == 3:
            t.add(kick(), b * 4 + 3.75, 0.6)
        if b % 2 == 1:
            t.add(hat(9, True), b * 4 + 3.5, 0.14)
    drums(tr, kick_pat="x...x...x...x...", snare_pat="....x.......x...", hat_pat="..X...X...X...X.", kick_gain=0.7, snare_gain=0.4, hat_gain=0.16, extra=extra)
    return finish(tr.buf, -6)


def music_w5():
    tr = Track(76, 8)
    prog = [[48, 51, 55, 60], [44, 48, 51, 56], [43, 46, 51, 55], [43, 46, 50, 58]]
    roots = [48, 44, 51, 46]
    chords(tr, prog * 2, lambda f, d: choir(f, d), 0.05)
    for b, r in enumerate(roots * 2):
        tr.add(pad(midi(r - 12), 4 * tr.spb, 0.4, 0.5, 300), b * 4, 0.3)
        if b >= 2:
            tr.add(bass(midi(r), 1.8 * tr.spb), b * 4, 0.4)
            tr.add(bass(midi(r), 1.6 * tr.spb), b * 4 + 2, 0.3)
    melody(tr, [
        [(0, 67, 2), (2, 75, 2)],
        [(0, 72, 2), (2, 68, 2)],
        [(0, 70, 1), (1, 72, 1), (2, 67, 2)],
        [(0, 65, 1), (1, 74, 1), (2, 77, 2)],
    ], lambda f, d: bell(f, d), 0.32, bars_offset=4)
    melody(tr, [
        [(0, 79, 2), (2, 82, 2)],
        [(0, 84, 3)],
    ], lambda f, d: lead(f, d, 0.125, 0.3), 0.1, bars_offset=6)

    def extra(t, b):
        if b >= 6:
            t.add(timpani(), b * 4, 0.5)
            t.add(timpani(82), b * 4 + 2, 0.35)
        elif b >= 2:
            t.add(timpani(), b * 4, 0.3)
    drums(tr, extra=extra)
    return finish(tr.buf, -6)


def music_boss():
    tr = Track(150, 16)
    table = {"Dm": (50, 3, [62, 65, 69]), "Bb": (46, 4, [58, 62, 65]), "A": (45, 4, [57, 61, 64]), "C": (48, 4, [60, 64, 67])}
    prog = ["Dm", "Dm", "Bb", "A", "Dm", "Dm", "Bb", "A", "Dm", "Dm", "Bb", "C", "Dm", "Bb", "A", "Dm"]
    for b, name in enumerate(prog):
        r, third, tri = table[name]
        for i in range(16):
            kind = [0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 2, 2, 0, 0][i]
            m = r if kind == 0 else (r + third if kind == 1 else r + 10)
            tr.add(pump(midi(m), 0.22 * tr.spb), b * 4 + i / 4, 0.3 if i % 4 == 0 else 0.22)
        for beat in (1.5, 3.5):
            for m in tri:
                tr.add(lead(midi(m), 0.3 * tr.spb, 0.125), b * 4 + beat, 0.07)
    melody(tr, [
        [(0, 74, .5), (0.5, 75, .5), (1, 74, .5), (1.5, 69, .5), (2, 74, 1), (3, 77, 1)],
        [(0, 76, .5), (0.5, 77, .5), (1, 76, .5), (1.5, 72, .5), (2, 69, 2)],
        [(0, 70, .5), (0.5, 74, .5), (1, 77, .5), (1.5, 74, .5), (2, 70, 2)],
        [(0, 73, .5), (0.5, 76, .5), (1, 81, 1), (2, 79, .5), (2.5, 76, .5), (3, 73, 1)],
    ], lambda f, d: lead(f, d, 0.25), 0.2, bars_offset=4)
    melody(tr, [
        [(0, 74, .5), (0.5, 75, .5), (1, 74, .5), (1.5, 69, .5), (2, 74, 1), (3, 77, 1)],
        [(0, 76, .5), (0.5, 77, .5), (1, 76, .5), (1.5, 72, .5), (2, 69, 2)],
        [(0, 70, .5), (0.5, 74, .5), (1, 77, .5), (1.5, 74, .5), (2, 70, 2)],
        [(0, 74, .5), (0.5, 75, .5), (1, 74, .5), (1.5, 69, .5), (2, 74, 1), (3, 77, 1)],
    ], lambda f, d: lead(f, d, 0.25), 0.2, bars_offset=12)

    def extra(t, b):
        if b in (0, 8):
            t.add(hat(9, True), b * 4, 0.25)
        t.add(kick(), b * 4 + 3.5, 0.5)
    drums(tr, kick_pat="x...x...x...x...", snare_pat="....x.......x...", hat_pat="x.X.x.X.x.X.x.X.", kick_gain=0.7, snare_gain=0.42, hat_gain=0.1, extra=extra)
    return finish(tr.buf, -6)


MUSIC = {"title": music_title, "w1": music_w1, "w2": music_w2, "w3": music_w3, "w4": music_w4, "w5": music_w5, "boss": music_boss}


def main():
    for name in sorted(SFX):
        write_wav(os.path.join(SFX_DIR, name + ".wav"), fade_tail(finish(SFX[name](), -3)))
    for name, fn in MUSIC.items():
        write_wav(os.path.join(MUSIC_DIR, name + ".wav"), fn())


if __name__ == "__main__":
    main()
