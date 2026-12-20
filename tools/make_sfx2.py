"""Efectos de la v0.9 (sintetizados): interfaz, mapa, fábrica, minijuegos, progreso y averías.
Uso: python3 tools/make_sfx2.py -> assets/audio/sfx_*.ogg y amb_*.ogg"""
import os, numpy as np
from scipy.signal import lfilter, butter
SRC = open(os.path.join(os.path.dirname(__file__), "make_audio.py")).read().split("\nCH_A =")[0]
exec(SRC)
exec(open(os.path.join(os.path.dirname(__file__), "make_audio.py")).read().split("# --- Efectos")[1].split("\nn = int(0.07")[0])
R = np.random.default_rng(7)


def tone(f0, f1, dur, a=0.002, d=0.1, shape="sin"):
    n = int(dur * SR); t = np.arange(n) / SR
    f = np.linspace(f0, f1, n)
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) if shape == "sin" else np.sign(np.sin(ph)) * 0.5 + 0.5 * np.sin(ph)
    return x * env(n, a, d)


def band(dur, lo, hi, vol=1.0, a=0.002, d=None):
    n = int(dur * SR)
    x = R.standard_normal(n)
    b, aa = butter(2, [lo / (SR / 2), min(hi, SR / 2 - 100) / (SR / 2)], btype="band")
    return lfilter(b, aa, x) * env(n, a, d if d else dur / 3) * vol


def fade(x, fi=0.05, fo=0.05):
    x = x.copy(); a = int(fi * SR); b = int(fo * SR)
    x[:a] *= np.linspace(0, 1, a); x[-b:] *= np.linspace(1, 0, b)
    return x


# Interfaz
sfx("sfx_whoosh", band(0.28, 400, 3000, 0.6, 0.08, 0.12) * np.linspace(0.3, 1, int(0.28 * SR)))
sfx("sfx_rotate", seq([(0, band(0.03, 2000, 6000, 0.7, 0.001, 0.01)), (0.05, band(0.03, 1500, 5000, 0.5, 0.001, 0.01))]))
# Mapa
horn = sum(tone(f, f, 0.32, 0.01, 0.5) for f in (370, 466)) * env(int(0.32 * SR), 0.01, 0.3, 0.6, 0.06)
sfx("sfx_horn", seq([(0, horn * 0.5), (0.4, horn * 0.5)]))
sh = sum(tone(f, f * 0.99, 1.4, 0.08, 2.0) for f in (98, 147)) * env(int(1.4 * SR), 0.08, 1.2, 0.7, 0.3)
sfx("sfx_ship", lowpass(sh, 900) * 0.8)
gull = seq([(i * 0.22, tone(1400, 900, 0.18, 0.01, 0.08) * 0.5) for i in range(3)])
L = int(8.0 * SR); amb = band(8.0, 200, 900, 0.25, 1.0, 50.0) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.18 * np.arange(L) / SR))
place(amb, gull * 0.6, 2.0); place(amb, gull * 0.4, 5.6)
save_ogg("amb_sea", fade(amb, 0.5, 0.5), None, 4)
crick = np.zeros(int(6.0 * SR))
for i in range(40):
    place(crick, tone(4300, 4300, 0.03, 0.002, 0.01) * 0.3, R.uniform(0, 5.8))
save_ogg("amb_night", fade(crick + band(6.0, 100, 400, 0.05, 1, 40), 0.4, 0.4), None, 4)
birds = np.zeros(int(6.0 * SR))
for i in range(10):
    s = R.uniform(0, 5.4); f = R.uniform(2200, 3600)
    place(birds, seq([(k * 0.08, tone(f, f * 1.25, 0.06, 0.005, 0.03) * 0.25) for k in range(3)]), s)
save_ogg("amb_day", fade(birds + band(6.0, 150, 600, 0.04, 1, 40), 0.4, 0.4), None, 4)
# Fábrica
hum = (np.sin(2 * np.pi * 110 * np.arange(int(2 * SR)) / SR) * 0.3 + band(2.0, 300, 900, 0.3, 0.01, 99)) * (1 + 0.15 * np.sin(2 * np.pi * 8 * np.arange(int(2 * SR)) / SR))
save_ogg("sfx_belt", fade(hum, 0.02, 0.02) * 0.5, None, 4)
sfx("sfx_box", seq([(0, tone(220, 120, 0.12, 0.002, 0.05)), (0.0, band(0.06, 300, 1200, 0.5, 0.001, 0.02))]))
sfx("sfx_tape", band(0.5, 1500, 5000, 0.5, 0.01, 0.4) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 30 * np.arange(int(0.5 * SR)) / SR))))
sfx("sfx_truck", seq([(0, band(0.12, 200, 800, 0.8, 0.002, 0.05)), (0.15, lowpass(band(0.9, 60, 300, 0.9, 0.2, 0.6), 400))]))
sfx("sfx_cash", seq([(0, band(0.05, 3000, 7000, 0.5, 0.001, 0.02)), (0.06, kalimba(hz("E7"), 0.5, 0.8)), (0.12, kalimba(hz("B7"), 0.6, 0.7))]))
# Minijuegos
sfx("sfx_tick", tone(2600, 2400, 0.04, 0.001, 0.012))
sfx("sfx_plop", tone(500, 140, 0.16, 0.002, 0.06))
sfx("sfx_ratchet", seq([(i * 0.045, band(0.02, 2500, 7000, 0.6, 0.001, 0.008)) for i in range(6)]))
sfx("sfx_bubble", seq([(i * 0.07, tone(400 + i * 120, 900 + i * 150, 0.06, 0.002, 0.03) * 0.5) for i in range(4)]))
for k, notes in enumerate([["C6", "E6", "G6"], ["D6", "F#6", "A6"], ["E6", "G#6", "B6"]]):
    sfx("sfx_combo%d" % (k + 1), seq([(i * 0.05, marimba(hz(nm), 0.4, 0.7)) for i, nm in enumerate(notes)]))
# Progreso
sfx("sfx_achievement", seq([(i * 0.045, kalimba(hz(nm), 1.2, 0.6)) for i, nm in enumerate(["C6", "D6", "E6", "G6", "A6", "C7", "D7", "E7"])]))
sfx("sfx_mission", seq([(0, kalimba(hz("G6"), 0.6, 0.8)), (0.09, kalimba(hz("G6"), 0.6, 0.6)), (0.18, kalimba(hz("D7"), 0.9, 0.8))]))
# Averías
spark = seq([(R.uniform(0, 0.25), band(0.04, 2500, 9000, 0.9, 0.0005, 0.01)) for _ in range(9)])
sfx("sfx_breakdown", seq([(0, spark), (0.25, tone(180, 60, 0.6, 0.01, 0.3, "sq") * 0.5)]))
sfx("sfx_repaired", seq([(0, band(0.03, 3000, 8000, 0.6, 0.001, 0.01)), (0.08, band(0.03, 3000, 8000, 0.6, 0.001, 0.01)), (0.2, marimba(hz("C6"), 0.5, 0.8)), (0.28, marimba(hz("G6"), 0.7, 0.8))]))
print("sfx2 ok")
