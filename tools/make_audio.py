"""Música ambiente y efectos de SORT FACTORY sintetizados (sin samples de terceros).
Uso: python3 tools/make_audio.py  -> assets/audio/*.ogg"""
import numpy as np, subprocess, os, tempfile, wave
from scipy.signal import lfilter, butter

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
os.makedirs(OUT, exist_ok=True)
NOTE = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}


def hz(name):
    n, o = name[:-1], int(name[-1])
    return 440.0 * 2 ** ((NOTE[n] + 12 * (o + 1) - 69) / 12)


def env(n, a, d, s=0.0, r=0.0, total=None):
    t = np.arange(n) / SR
    e = np.where(t < a, t / max(a, 1e-4), np.exp(-(t - a) / max(d, 1e-4)) * (1 - s) + s)
    if r > 0:
        rel = np.clip((t - (n / SR - r)) / r, 0, 1)
        e *= 1 - rel
    return e


def lowpass(x, fc, order=2):
    b, a = butter(order, fc / (SR / 2))
    return lfilter(b, a, x)


def kalimba(f, dur, vel=1.0):
    n = int(dur * SR); t = np.arange(n) / SR
    x = np.sin(2 * np.pi * f * t) * env(n, 0.002, 0.9)
    x += 0.35 * np.sin(2 * np.pi * f * 5.95 * t) * env(n, 0.001, 0.07)
    x += 0.15 * np.sin(2 * np.pi * f * 2.0 * t) * env(n, 0.002, 0.3)
    return x * vel


def marimba(f, dur, vel=1.0):
    n = int(dur * SR); t = np.arange(n) / SR
    x = np.sin(2 * np.pi * f * t) * env(n, 0.002, 0.45)
    x += 0.4 * np.sin(2 * np.pi * f * 3.93 * t) * env(n, 0.001, 0.06)
    x += 0.2 * np.sin(2 * np.pi * f * 9.2 * t) * env(n, 0.001, 0.02)
    return x * vel


def epiano(f, dur, vel=1.0):
    n = int(dur * SR); t = np.arange(n) / SR
    trem = 1 + 0.12 * np.sin(2 * np.pi * 4.2 * t)
    x = (np.sin(2 * np.pi * f * t + 0.6 * np.sin(2 * np.pi * f * t) * env(n, 0.001, 0.25))) * env(n, 0.004, 1.6, 0.0, 0.2)
    x += 0.22 * np.sin(2 * np.pi * f * 7.0 * t) * env(n, 0.001, 0.05)
    return x * trem * vel


def pad(freqs, dur, vol=0.12):
    n = int(dur * SR); t = np.arange(n) / SR
    x = np.zeros(n)
    for f in freqs:
        for det in (-0.12, 0.12):
            ff = f * 2 ** (det / 12)
            x += np.sin(2 * np.pi * ff * t) + 0.3 * np.sin(2 * np.pi * 2 * ff * t) + 0.12 * np.sin(2 * np.pi * 3 * ff * t)
    x *= env(n, dur * 0.35, 10.0, 1.0, dur * 0.35)
    return lowpass(x, 1800) * vol / len(freqs)


def bass(f, dur, vol=0.35):
    n = int(dur * SR); t = np.arange(n) / SR
    return (np.sin(2 * np.pi * f * t) + 0.15 * np.sin(4 * np.pi * f * t)) * env(n, 0.01, 0.7, 0.2, 0.1) * vol


def noise_hit(dur, fc, vol):
    n = int(dur * SR)
    x = np.random.default_rng(1).standard_normal(n)
    b, a = butter(2, [fc * 0.6 / (SR / 2), min(fc * 1.6, SR / 2 - 100) / (SR / 2)], btype="band")
    return lfilter(b, a, x) * env(n, 0.002, dur / 4) * vol


def reverb(x, wet=0.28, size=1.0):
    out = np.zeros_like(x)
    for d, g in ((1557, .84), (1617, .83), (1491, .82), (1422, .81), (1277, .8), (1356, .8)):
        dd = int(d * size)
        a = np.zeros(dd + 1); a[0] = 1; a[-1] = -g
        out += lfilter([1], a, x)
    for d in (225, 556, 441):
        b = np.zeros(d + 1); b[0] = -0.5; b[-1] = 1
        a = np.zeros(d + 1); a[0] = 1; a[-1] = -0.5
        out = lfilter(b, a, out)
    return x * (1 - wet) + lowpass(out, 5000) * wet / 6


def place(buf, x, at):
    i = int(at * SR)
    j = min(len(buf), i + len(x))
    buf[i:j] += x[: j - i]


def save_ogg(name, x, stereo=None, q=4):
    if stereo is None:
        x = x / max(1e-6, np.max(np.abs(x))) * 0.89
        st = np.stack([x, x], 1)
    else:
        st = stereo / max(1e-6, np.max(np.abs(stereo))) * 0.89
    tmp = tempfile.mktemp(suffix=".wav")
    with wave.open(tmp, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(st, -1, 1) * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", str(q), os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(tmp)


def loop_track(name, bpm, chords, inst, melody, extra=None, wet=0.3):
    beat = 60.0 / bpm
    bars = len(chords)
    length = bars * 4 * beat
    tail = 4.0
    L = np.zeros(int((length + tail) * SR)); R = np.zeros_like(L)
    rng = np.random.default_rng(7)
    for i, ch in enumerate(chords):
        t0 = i * 4 * beat
        p = pad([hz(n) for n in ch], 4 * beat + 0.6)
        place(L, p, t0); place(R, p, t0)
        b = bass(hz(ch[0][:-1] + "2"), beat * 1.8)
        place(L, b, t0); place(R, b, t0)
        place(L, b * 0.8, t0 + 2.5 * beat); place(R, b * 0.8, t0 + 2.5 * beat)
    for (beat_pos, note, vel) in melody:
        x = inst(hz(note), 2.5, vel)
        pan = 0.5 + 0.35 * np.sin(beat_pos * 1.7)
        place(L, x * (1 - pan) * 2, beat_pos * beat); place(R, x * pan * 2, beat_pos * beat)
    if extra:
        extra(L, R, beat, bars)
    L = reverb(L, wet); R = reverb(R, wet, 1.07)
    # Bucle sin cortes: la cola del final se suma al principio
    n = int(length * SR)
    for ch in (L, R):
        ch[: len(ch) - n] += ch[n:]
    save_ogg(name, None, np.stack([L[:n], R[:n]], 1))


def arp_melody(chords, pattern, octave_shift=0, vel=0.55, seed=3, rests=0.18):
    rng = np.random.default_rng(seed)
    mel = []
    for i, ch in enumerate(chords):
        notes = [n[:-1] + str(int(n[-1]) + 1 + octave_shift) for n in ch]
        for k, pos in enumerate(pattern):
            if rng.random() < rests:
                continue
            mel.append((i * 4 + pos, notes[(k + i) % len(notes)], vel * rng.uniform(0.7, 1.0)))
    return mel


def soft_hats(L, R, beat, bars):
    for b in range(bars * 4):
        h = noise_hit(0.05, 8000, 0.05)
        place(L, h, (b + 0.5) * beat); place(R, h * 0.8, (b + 0.5) * beat)


def shaker(L, R, beat, bars):
    for b in range(bars * 8):
        h = noise_hit(0.04, 6500, 0.035 if b % 2 else 0.05)
        place(L, h * 0.7, b * beat / 2); place(R, h, b * beat / 2)


# --- Propuesta A: kalimba lo-fi (por defecto)
CH_A = [["F3", "A3", "C4", "E4"], ["E3", "G3", "B3", "D4"], ["D3", "F3", "A3", "C4"], ["C3", "E3", "G3", "B3"]] * 4
loop_track("music_kalimba", 78, CH_A, kalimba, arp_melody(CH_A, [0, 1, 1.5, 2.5, 3, 3.5], 0, 0.5), soft_hats, 0.32)
# --- Propuesta B: piano eléctrico suave
CH_B = [["C3", "E3", "G3", "B3", "D4"], ["A2", "C3", "E3", "G3", "B3"], ["F2", "A2", "C3", "E3", "G3"], ["G2", "B2", "D3", "E3", "A3"]] * 3
loop_track("music_piano", 68, CH_B, epiano, arp_melody(CH_B, [0, 1.5, 2, 3], 0, 0.55, 5, 0.1), None, 0.38)
# --- Propuesta C: marimba alegre
CH_C = [["C3", "E3", "G3", "A3"], ["A2", "C3", "E3", "G3"], ["D3", "F3", "A3", "C4"], ["G2", "B2", "D3", "F3"]] * 4
loop_track("music_marimba", 92, CH_C, marimba, arp_melody(CH_C, [0, 0.5, 1, 2, 2.5, 3, 3.5], 0, 0.45, 9, 0.22), shaker, 0.26)


# --- Efectos
def sfx(name, x):
    x = reverb(np.concatenate([x, np.zeros(int(0.25 * SR))]), 0.18)
    save_ogg(name, x, None, 5)


def seq(parts):
    total = max(at + len(x) / SR for at, x in parts)
    buf = np.zeros(int(total * SR) + 1)
    for at, x in parts:
        place(buf, x, at)
    return buf


n = int(0.07 * SR); t = np.arange(n) / SR
tap = np.sin(2 * np.pi * (900 - 2500 * t) * t) * env(n, 0.001, 0.018)
sfx("sfx_tap", tap * 0.8)
sfx("sfx_confirm", seq([(0, marimba(hz("C6"), 0.5, 0.8)), (0.08, marimba(hz("G6"), 0.6, 0.8))]))
sfx("sfx_good", seq([(0, kalimba(hz("E6"), 0.6, 0.9)), (0.06, kalimba(hz("B6"), 0.6, 0.5))]))
sfx("sfx_perfect", seq([(i * 0.06, kalimba(hz(nm), 0.7, 0.8)) for i, nm in enumerate(["C6", "E6", "G6", "C7"])]))
sfx("sfx_bad", seq([(0, marimba(hz("D#4"), 0.4, 0.7) * 0.6), (0.11, marimba(hz("B3"), 0.5, 0.7) * 0.6)]))
sfx("sfx_coin", seq([(0, kalimba(hz("B6"), 0.4, 0.7)), (0.07, kalimba(hz("E7"), 0.5, 0.7))]))
nn = int(0.25 * SR); tt = np.arange(nn) / SR
thump = np.sin(2 * np.pi * (140 - 200 * tt) * tt) * env(nn, 0.002, 0.07)
sfx("sfx_build", seq([(0, thump), (0.05, noise_hit(0.15, 1200, 0.3)), (0.12, marimba(hz("G5"), 0.6, 0.6)), (0.2, marimba(hz("C6"), 0.7, 0.6)), (0.28, marimba(hz("E6"), 0.8, 0.6))]))
sfx("sfx_stars", seq([(i * 0.11, kalimba(hz(nm), 0.9, 0.8)) for i, nm in enumerate(["G5", "C6", "E6", "G6", "C7"])]))
sfx("sfx_levelup", seq([(i * 0.09, marimba(hz(nm), 1.0, 0.7)) for i, nm in enumerate(["C5", "E5", "G5", "C6", "E6", "G6"])] + [(0.6, pad([hz("C4"), hz("E4"), hz("G4"), hz("C5")], 1.4, 0.6))]))
sfx("sfx_notify", seq([(0, kalimba(hz("A5"), 0.6, 0.6)), (0.1, kalimba(hz("D6"), 0.6, 0.5))]))
nl = int(1.0 * SR)
liq = np.random.default_rng(3).standard_normal(nl)
b, a = butter(2, [300 / (SR / 2), 1400 / (SR / 2)], btype="band")
liq = lfilter(b, a, liq) * (0.7 + 0.3 * np.sin(2 * np.pi * 6 * np.arange(nl) / SR))
liq[: int(0.05 * SR)] *= np.linspace(0, 1, int(0.05 * SR)); liq[-int(0.05 * SR):] *= np.linspace(1, 0, int(0.05 * SR))
save_ogg("sfx_pour", np.tile(liq, 2) * 0.6, None, 5)
# Murmullo de cafetería: voces filtradas que suben y bajan, tazas y algún vapor de la máquina
nc = 14 * SR; r = np.random.default_rng(12); tc = np.arange(nc) / SR
cafe = np.zeros(nc)
for v in range(9):
    f0 = r.uniform(160, 420); bb, aa = butter(2, [f0 / (SR / 2), f0 * 3.2 / (SR / 2)], btype="band")
    syll = np.interp(tc, np.arange(0, 14.2, .14), np.clip(r.normal(.35, .4, len(np.arange(0, 14.2, .14))), 0, 1))
    talk = np.interp(tc, np.linspace(0, 14, 9), r.uniform(.1, 1, 9))
    cafe += lfilter(bb, aa, r.standard_normal(nc)) * syll * talk * .5
for k in range(12):
    c = marimba(hz(["E7", "G7", "B7"][k % 3]), .35, .12); at = int(r.uniform(0, 13) * SR); cafe[at:at + len(c)] += c[: nc - at]
fade = int(.6 * SR); w = np.linspace(0, 1, fade)
cafe[:fade] = cafe[:fade] * w + cafe[-fade:] * (1 - w)
save_ogg("amb_cafe", cafe[:-fade] / np.abs(cafe).max() * .7, None, 3)
print("audio ok:", sorted(os.listdir(OUT)))
