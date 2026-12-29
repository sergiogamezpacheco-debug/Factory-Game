"""Gruñidos de los vecinos (sintetizados): cuerda vocal con pulsos irregulares y dos resonancias de boca cerrada.
Uso: python3 tools/make_grunts.py -> assets/audio/sfx_grunt1..4.ogg"""
import os, numpy as np
from scipy.signal import lfilter, butter
exec(open(os.path.join(os.path.dirname(__file__), "make_audio.py")).read().split("\nCH_A =")[0])
R = np.random.default_rng(11)


def voice(f, dur, f1, f2, rough=0.05):
    """f: tono (Hz) en puntos; f1, f2: resonancias de la garganta en puntos."""
    n = int(dur * SR); t = np.linspace(0, 1, n)
    pitch = np.interp(t, np.linspace(0, 1, len(f)), f)
    jit = np.interp(np.arange(n), np.arange(0, n + 400, 400), R.normal(0, rough, n // 400 + 2)[: len(np.arange(0, n + 400, 400))])
    ph = np.cumsum(pitch * (1 + jit)) / SR
    x = (1 - 2 * (ph % 1.0)) + 0.12 * R.standard_normal(n)
    out = np.zeros(n)
    for fs, bw, g in ((f1, 90, 1.0), (f2, 160, 0.45)):
        c = float(np.mean(fs)); r = np.exp(-np.pi * bw / SR)
        out += g * lfilter([1 - r], [1, -2 * r * np.cos(2 * np.pi * c / SR), r * r], x)
    b, a = butter(2, 2200 / (SR / 2))
    out = lfilter(b, a, out)
    e = np.minimum(1, t / 0.08) * np.minimum(1, (1 - t) / 0.3)
    return out / np.max(np.abs(out)) * e * 0.8


def join(parts):
    gap = np.zeros(int(0.05 * SR)); out = []
    for p in parts:
        out += [p, gap]
    return np.concatenate(out)


SET = {
    "grunt1": voice([150, 165, 118], 0.42, [320], [900]),                                               # «hmm»
    "grunt2": join([voice([175, 150], 0.16, [420], [1050]), voice([150, 170, 110], 0.38, [360], [820])]),   # «gr-umf»
    "grunt3": voice([110, 128, 122, 92], 0.55, [300], [760], 0.14),                                     # «grrr»
    "grunt4": join([voice([235, 260, 190], 0.24, [450], [1300]), voice([205, 165], 0.26, [400], [1100])]),  # voz más aguda
}
for k, x in SET.items():
    x = np.concatenate([x, np.zeros(int(0.08 * SR))])
    save_ogg("sfx_" + k, x, None, 5)
print("grunts ok")
