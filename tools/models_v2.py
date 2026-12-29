"""Modelos v2 (capturas de diseño). Uso: python3 tools/models_v2.py"""
import math, pathlib, sys
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import generate_models as g
from generate_models import Mesh, PALETTE

g.OUT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "models" / "v2"
PALETTE.update({
    "crate": "#e2463f", "crate_d": "#a52c28", "barrel": "#2f7fe6", "barrel_d": "#1b4f9e", "barrel_l": "#6aa8f2",
    "kraft": "#f2b84c", "kraft_d": "#c98a2c", "tape": "#f7e3b2", "bottle": "#3bb04f", "bottle_d": "#22793a",
    "bottle_l": "#a8f0b4", "glassb": "#3d8fe8", "glassb_d": "#215ea8", "glassb_l": "#b5dcff", "jug": "#8ccff8",
    "silver": "#d3d9e4", "steel": "#8a94a8", "steel_d": "#5d6679", "rust": "#b5603a", "pcb": "#2e9e5a",
    "black": "#2b2e3b", "purple": "#7a4fd8", "vest": "#ff8c1f", "stripe": "#eef3fa", "shirt": "#3f72d6",
    "pants": "#33405f", "helmet": "#ffc92b", "helmet_d": "#e0a612", "helmet_g": "#4ccf5a", "gold": "#f0bb2e",
    "gold_d": "#b47d10", "slate": "#4b5468", "slate_d": "#363c4d", "tile": "#b3bccd", "tile_l": "#c3cad9",
    "wallc": "#d9dee8", "beam": "#8e98ae", "screen": "#7ff0ff", "red": "#ff4b55", "red_d": "#b8303a",
    "yellow_d": "#d39a10", "green": "#3fcf5e", "green_d": "#25934a", "blue_d": "#1d5fc0", "pet": "#7fd99a",
    "pet_d": "#4aa86a", "paper": "#f4f1ea", "paper_d": "#c9c4b8", "gift": "#3fb36b", "gift_d": "#23804a",
    "rubber": "#30333f", "kraft_l": "#f8d58d", "forest": "#2f9e44", "cream2": "#fbe9c8", "carton": "#b98a5e", "carton_l": "#c99b6c", "carton_d": "#8c6440", "grey_d": "#6e7a99",
    "tile": "#a6b0c4", "tile_l": "#b6bfd0",
})

def R(rx=0.0, ry=0.0, rz=0.0):
    cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
    X = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    Z = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return Y @ X @ Z

def _add(self, other, at=(0, 0, 0), rx=0.0, ry=0.0, rz=0.0, s=1.0):
    M = R(rx, ry, rz); at = np.asarray(at, float); s = np.asarray(s, float) * np.ones(3)
    for p, n, c in zip(other.pos, other.nor, other.col):
        self.pos.append(M @ (np.asarray(p) * s) + at)
        nn = M @ (np.asarray(n) / s); self.nor.append(nn / np.linalg.norm(nn)); self.col.append(c)
    return self
Mesh.add = _add

def cyl(m, r, h, at=(0, 0, 0), color="steel", axis="y", seg=14):
    m.lathe([(0, 0), (r, 0), (r, h), (0, h)], at, color, seg, axis=axis)

def eyes(m, y, z, gap=.11, s=.045):
    for x in (-gap, gap):
        m.ball((s, s * 1.3, s * .7), (x, y, z), "dark", seg=8, rings=6)
        m.ball((s * .38,) * 3, (x + s * .3, y + s * .5, z + s * .55), "white", seg=6, rings=4)

# ---------------- productos ----------------
def crate(col="crate"):
    m = Mesh(); d = col + "_d"
    m.rbox((.72, .58, .72), (0, .31, 0), col, .04)
    for x in (-.34, .34):
        for z in (-.34, .34):
            m.rbox((.11, .64, .11), (x, .32, z), d, .03)
    for y in (.04, .6):
        for z in (-.34, .34):
            m.rbox((.8, .09, .11), (0, y, z), d, .03)
        for x in (-.34, .34):
            m.rbox((.11, .09, .8), (x, y, 0), d, .03)
    a = math.atan2(.5, .6); br = Mesh()
    for s in (1, -1):
        br.rbox((.8, .08, .04), (0, 0, 0), d, .02, rz=s * a)
    m.add(br, (0, .32, .375)); m.add(br, (.375, .32, 0), ry=math.pi / 2)
    for x in (-.12, .12):
        m.rbox((.02, .01, .66), (x, .615, 0), d, .005)
    return m

def barrel(col="barrel"):
    m = Mesh()
    m.lathe([(0, 0), (.26, 0), (.3, .06), (.33, .3), (.3, .54), (.26, .6), (0, .6)], color=col, seg=18)
    for y in (.12, .48):
        m.lathe([(.316, y - .035), (.334, y - .012), (.334, y + .012), (.316, y + .035)], color=col + "_d", seg=18)
    m.lathe([(.33, .23), (.339, .25), (.339, .35), (.33, .37)], color="white", seg=18)
    m.lathe([(.24, .607), (0, .607)], color=col + "_l", seg=18)
    cyl(m, .055, .04, (.12, .6, .06), col + "_d", seg=10)
    return m

def box(col="kraft", s=1.0):
    m = Mesh()
    m.rbox((.74, .56, .74), (0, .28, 0), col, .035)
    m.rbox((.76, .012, .014), (0, .565, 0), col + "_d", .004)
    m.rbox((.2, .02, .77), (0, .566, 0), "tape", .008)
    for z in (.377, -.377):
        m.rbox((.2, .17, .02), (0, .475, z), "tape", .006)
    m.rbox((.22, .12, .012), (-.19, .2, .373), "white", .01)
    m.rbox((.14, .02, .014), (-.19, .22, .38), "dark", .004)
    if s != 1.0:
        o = Mesh(); o.add(m, s=s); return o
    return m

def bottle_up(col):
    b = Mesh()
    b.lathe([(0, 0), (.15, 0), (.17, .03), (.17, .4), (.14, .48), (.075, .58), (.068, .7)], color=col, seg=16)
    b.lathe([(.078, .68), (.083, .7), (.083, .78), (0, .78)], color=col + "_d", seg=12)
    b.rbox((.035, .26, .02), (.08, .24, .15), col + "_l", .01)
    return b

def bottle(col="bottle"):
    m = Mesh(); m.add(bottle_up(col), (-.34, .17, .14), rz=-math.pi / 2, ry=.4); return m

def jug():
    m = Mesh()
    m.rbox((.5, .46, .42), (0, .25, 0), "jug", .13, seg=3)
    cyl(m, .09, .14, (0, .44, 0), "jug"); cyl(m, .105, .08, (0, .56, 0), "barrel")
    m.rbox((.07, .16, .22), (.2, .42, 0), "jug", .035)
    m.rbox((.36, .16, .012), (0, .24, .215), "white", .02)
    m.ball((.045, .065, .02), (0, .24, .224), "barrel", seg=8)
    return m

def gear_poly(n=10, ro=.36, ri=.28):
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n; w = math.pi / n
        for aa, r in ((a - w * .55, ri), (a - w * .32, ro), (a + w * .32, ro), (a + w * .55, ri)):
            pts.append((r * math.sin(aa), r * math.cos(aa)))
    return pts

def gear_flat(col="gold", n=10):
    f = Mesh(); f.prism(gear_poly(n), .12, color=col)
    f.lathe([(0, -.075), (.13, -.075), (.13, .075), (0, .075)], color=col + "_d", axis="z", seg=14)
    f.lathe([(.06, .08), (0, .08)], color="dark", axis="z", seg=10)
    return f

def gear():
    m = Mesh(); m.add(gear_flat(), (0, .3, 0), rx=-.65); return m

def part():
    m = Mesh()
    m.rbox((.62, .46, .54), (0, .27, 0), "red", .07)
    m.rbox((.66, .08, .58), (0, .05, 0), "red_d", .03)
    for x0 in (.3, -.38):
        cyl(m, .13, .08, (x0, .28, 0), "steel", axis="x"); cyl(m, .05, .16, (x0 - .04, .28, 0), "silver", axis="x")
    for x in (-.24, .24):
        for y in (.12, .42):
            m.ball((.03,) * 3, (x, y, .272), "silver", seg=8, rings=5)
    m.add(gear_flat("steel"), (0, .28, .3), s=.45)
    cyl(m, .12, .04, (0, .5, 0), "black")
    return m

def gift():
    m = Mesh()
    m.rbox((.66, .5, .66), (0, .25, 0), "gift", .05)
    m.rbox((.14, .52, .68), (0, .26, 0), "white", .02); m.rbox((.68, .52, .14), (0, .26, 0), "white", .02)
    for s in (1, -1):
        m.ball((.13, .07, .07), (s * .1, .55, 0), "white", seg=10)
    return m

def bomb():
    m = Mesh()
    m.ball((.3, .3, .3), (0, .32, 0), "purple", seg=18, rings=12)
    for h in (-.11, .11):
        r = math.sqrt(.09 - h * h) + .006
        m.lathe([(r, .32 + h - .035), (r, .32 + h + .035)], color="yellow", seg=18)
    cyl(m, .085, .08, (0, .58, 0), "steel")
    m.rbox((.04, .15, .04), (.05, .72, 0), "wood_d", .015, rz=-.45)
    m.ball((.08,) * 3, (.1, .8, 0), "orange"); m.ball((.045,) * 3, (.1, .8, .05), "yellow")
    m.ball((.05, .03, .02), (-.12, .42, .26), "white", seg=8)
    return m

def rainbow():
    f = Mesh(); cols = ["red", "orange", "yellow", "leaf", "blue", "purple"]
    f.lathe([(0, -.06), (.28, -.06), (.28, .06), (0, .06)], color="white", axis="z", seg=20)
    for i in range(10):
        a = 2 * math.pi * i / 10
        f.rbox((.13, .15, .13), (.31 * math.sin(a), .31 * math.cos(a), 0), cols[i % 6], .03, rz=-a)
    f.lathe([(0, -.08), (.11, -.08), (.11, .08), (0, .08)], color="purple", axis="z")
    m = Mesh(); m.add(f, (0, .33, 0), rx=-.65); return m

def magnet():
    f = Mesh()
    for i in range(9):
        a = math.pi * i / 8
        f.rbox((.13, .11, .14), (.2 * math.cos(a), -.2 * math.sin(a), 0), "red", .04, rz=-(a + math.pi / 2))
    for x in (-.2, .2):
        f.rbox((.14, .22, .14), (x, .1, 0), "red", .04); f.rbox((.15, .1, .15), (x, .26, 0), "silver", .03)
    m = Mesh(); m.add(f, (0, .33, 0), rx=-.65, ry=.5); return m

def clock():
    f = Mesh()
    f.lathe([(0, -.07), (.3, -.07), (.3, .07), (0, .07)], color="gold", axis="z", seg=22)
    f.lathe([(.25, .075), (0, .075)], color="white", axis="z", seg=22)
    f.rbox((.03, .17, .02), (0, .07, .09), "black", .01); f.rbox((.13, .03, .02), (.06, 0, .09), "black", .01)
    f.rbox((.1, .09, .08), (0, .34, 0), "gold", .03); f.rbox((.17, .05, .1), (0, .4, 0), "red", .02)
    m = Mesh(); m.add(f, (0, .33, 0), rx=-.6); return m

# ---------------- residuos ----------------
def pet():
    b = Mesh()
    b.lathe([(0, 0), (.14, 0), (.16, .05), (.12, .12), (.17, .2), (.12, .28), (.17, .36), (.13, .44), (.11, .5),
             (.06, .58), (.06, .66)], color="pet", seg=12)
    b.lathe([(.07, .64), (.07, .72), (0, .72)], color="barrel", seg=10)
    b.rbox((.03, .22, .02), (.07, .25, .13), "bottle_l", .01)
    m = Mesh(); m.add(b, (-.3, .16, .12), rz=-math.pi / 2, ry=.35, s=(1.05, 1, .85)); return m

def bundle(col="kraft"):
    m = Mesh()
    for i, ry in enumerate((0, .12, -.08)):
        sl = Mesh(); sl.rbox((.72, .09, .56), (0, 0, 0), col if i != 1 else col + "_d", .02)
        m.add(sl, (.02 * i, .05 + i * .1, -.02 * i), ry=ry)
    m.rbox((.05, .32, .6), (0, .16, 0), "cream2", .015); m.rbox((.76, .32, .05), (0, .16, 0), "cream2", .015)
    m.ball((.06, .04, .06), (0, .34, 0), "cream2", seg=8)
    return m

def scrap():
    m = Mesh()
    m.rbox((.6, .06, .4), (0, .1, 0), "steel", .02, rz=.2)
    p = Mesh(); p.rbox((.5, .05, .3), (0, 0, 0), "rust", .02); m.add(p, (.05, .2, .05), rx=.4, ry=.6)
    p2 = Mesh(); p2.rbox((.4, .05, .25), (0, 0, 0), "steel_d", .02); m.add(p2, (-.12, .26, -.05), rx=-.5, rz=.4)
    cyl(m, .07, .5, (-.25, .12, .2), "silver", axis="x")
    m.add(gear_flat("steel"), (.18, .3, .1), rx=-1.0, s=.45)
    return m

def ebox():
    m = Mesh()
    m.rbox((.62, .34, .46), (0, .19, 0), "steel", .05)
    m.rbox((.36, .2, .02), (-.08, .22, .235), "black", .02); m.rbox((.3, .14, .02), (-.08, .22, .245), "screen", .02)
    for i, c in enumerate(("red", "leaf", "yellow")):
        m.ball((.03,) * 3, (.17, .3 - i * .08, .235), c, seg=8, rings=5)
    p = Mesh(); p.rbox((.3, .02, .22), (0, 0, 0), "pcb", .01)
    for x in (-.08, .05):
        p.rbox((.06, .04, .06), (x, .03, 0), "black", .01)
    m.add(p, (.18, .42, -.05), rz=-.5)
    return m

# ---------------- empaquetado ----------------
def open_box(W=5.3, D=4.3, H=1.15):
    m = Mesh(); t = .12
    K, KL, KD = "carton", "carton_l", "carton_d"
    m.rbox((W, .1, D), (0, .05, 0), KD, .03)
    m.rbox((W, H, t), (0, H / 2, D / 2 - t / 2), K, .03); m.rbox((W, H, t), (0, H / 2, -D / 2 + t / 2), K, .03)
    m.rbox((t, H, D), (W / 2 - t / 2, H / 2, 0), K, .03); m.rbox((t, H, D), (-W / 2 + t / 2, H / 2, 0), K, .03)
    L = 1.5
    fz = Mesh(); fz.rbox((W, .07, L), (0, 0, L / 2), KL, .03)
    m.add(fz, (0, H, D / 2), rx=.75)
    bz = Mesh(); bz.rbox((W, .07, L), (0, 0, -L / 2), KL, .03)
    m.add(bz, (0, H, -D / 2), rx=1.15)
    for s in (1, -1):
        fx = Mesh(); fx.rbox((L * .9, .07, D), (s * L * .45, 0, 0), KL, .03)
        m.add(fx, (s * W / 2, H, 0), rz=s * .9)
    for i, x in enumerate((-1.6, -1.1, -.6)):
        m.rbox((.3, .3, .02), (x, .45, D / 2 + .01), KD, .03)
    return m

def tape_roll():
    m = Mesh()
    m.lathe([(.32, -.12), (.34, -.1), (.34, .1), (.32, .12)], color="tape", axis="z", seg=20)
    m.lathe([(.32, .12), (.17, .12)], color="tape", axis="z", seg=20)
    m.lathe([(.17, .12), (.17, -.12)], color="kraft_d", axis="z", seg=20)
    m.lathe([(.32, -.12), (.17, -.12)], color="tape", axis="z", seg=20)
    o = Mesh(); o.add(m, (0, .12, 0), rx=-math.pi / 2); return o

def scale_table():
    m = Mesh()
    m.rbox((6.2, .5, 5.2), (0, .55, 0), "steel", .12)
    m.rbox((6.0, .08, 5.0), (0, .83, 0), "silver", .04)
    for x in (-2.7, 2.7):
        for z in (-2.2, 2.2):
            m.rbox((.4, .35, .4), (x, .17, z), "slate", .1)
    m.rbox((1.2, .3, .05), (2.1, .55, 2.62), "black", .04); m.rbox((1.0, .2, .03), (2.1, .55, 2.65), "screen", .03)
    return m

# ---------------- entorno ----------------
def floor_tiles(n=7):
    m = Mesh(); m.rbox((n * 4 + 2, .2, n * 4 + 2), (0, -.11, 0), "slate", .02, seg=1)
    for i in range(-n, n + 1):
        for j in range(-n, n + 1):
            m.rbox((1.94, .04, 1.94), (i * 2, -.0, j * 2), "tile" if (i + j) % 2 else "tile_l", .03, seg=1)
    return m

def back_wall(W=30):
    m = Mesh()
    m.rbox((W, 8, .4), (0, 4, 0), "wallc", .05, seg=1)
    m.rbox((W, .8, .5), (0, .4, .05), "steel_d", .05, seg=1)
    for x in np.arange(-W / 2 + 1, W / 2, 4):
        m.rbox((.6, 8, .7), (x, 4, .2), "beam", .06, seg=1)
    m.rbox((W, .5, .8), (0, 6.6, .25), "beam", .06, seg=1)
    for x in np.arange(-W / 2 + 3, W / 2 - 1, 4):
        m.rbox((3, 1.4, .1), (x, 5.2, .24), "glassb_l", .05, seg=1)
    cyl(m, .18, W, (-W / 2, 3.4, .6), "red", axis="x", seg=12)
    cyl(m, .14, W, (-W / 2, 3.9, .55), "orange", axis="x", seg=12)
    return m

def station(col="red"):
    m = Mesh(); d = col + "_d"
    m.rbox((1.7, .25, 1.5), (0, .12, 0), "slate", .06)
    m.rbox((1.55, 1.55, 1.35), (0, 1.0, 0), col, .14)
    m.rbox((1.68, .2, 1.48), (0, 1.82, 0), d, .07)
    for s in (1, -1):
        m.rbox((.1, .72, .95), (s * .77, .72, 0), "black", .04)
        m.rbox((.14, .1, 1.05), (s * .79, 1.12, 0), "steel", .03)
    m.rbox((.72, .48, .06), (-.12, 1.15, .68), "black", .05); m.rbox((.6, .36, .04), (-.12, 1.15, .71), "screen", .04)
    for i, c in enumerate(("red", "leaf", "yellow")):
        m.ball((.06, .06, .04), (.45, 1.32 - i * .17, .68), c if c != col else "white", seg=8)
    cyl(m, .13, .1, (0, 1.92, 0), "steel"); m.lathe([(.11, 2.02), (.11, 2.16), (0, 2.22)], color="orange", seg=12)
    return m

def conveyor(L=3.0):
    m = Mesh()
    m.rbox((L, .1, .9), (0, .72, 0), "black", .04)
    for z in (-.5, .5):
        m.rbox((L + .1, .2, .12), (0, .72, z), "steel", .05)
    for x in np.arange(-L / 2 + .3, L / 2, .9):
        for z in (-.42, .42):
            m.rbox((.12, .66, .12), (x, .33, z), "steel_d", .04)
    for x in np.arange(-L / 2 + .12, L / 2, .25):
        m.rbox((.04, .012, .86), (x, .775, 0), "slate", .005, seg=1)
    return m

def robot_arm(col="yellow"):
    m = Mesh()
    cyl(m, .45, .25, (0, 0, 0), "slate", seg=16); cyl(m, .32, .32, (0, .25, 0), col, seg=16)
    s1 = Mesh(); s1.rbox((.26, 1.3, .26), (0, .65, 0), col, .1); m.add(s1, (0, .55, 0), rz=.5)
    m.ball((.21,) * 3, (0, .58, 0), "steel"); e = (-.62, 1.69)
    m.ball((.19,) * 3, (e[0], e[1], 0), "steel")
    s2 = Mesh(); s2.rbox((.22, 1.0, .22), (0, .5, 0), col, .08); m.add(s2, (e[0], e[1], 0), rz=2.2)
    t = (e[0] - .81, e[1] - .59)
    m.ball((.14,) * 3, (t[0], t[1], 0), "steel")
    for dz in (-.09, .09):
        m.rbox((.06, .26, .06), (t[0] - .04, t[1] - .18, dz), "steel_d", .02)
    return m

def pallet():
    m = Mesh()
    for z in np.linspace(-.6, .6, 5):
        m.rbox((1.5, .07, .22), (0, .2, z), "wood", .02)
    for x in (-.6, 0, .6):
        for z in (-.6, 0, .6):
            m.rbox((.22, .16, .22), (x, .08, z), "wood_d", .02)
    return m

def pallet_stack():
    m = pallet()
    for i in range(2):
        for j in range(2):
            for k in range(2):
                m.add(box(), (-.36 + i * .72, .24 + k * .58, -.36 + j * .72), ry=(i + j + k) % 2 * .05, s=.95)
    return m

def worker(pose="idle", helmet="helmet"):
    m = Mesh(); hd = "helmet_d" if helmet == "helmet" else "green_d"
    for x in (-.13, .13):
        if pose == "sit":
            # Sentado: muslos hacia delante a la altura del asiento y espinillas hasta el suelo
            m.rbox((.2, .2, .44), (x, .42, .2), "pants", .08)
            m.rbox((.2, .4, .2), (x, .22, .4), "pants", .08)
            m.rbox((.23, .14, .32), (x, .07, .46), "black", .06)
        else:
            m.rbox((.2, .38, .22), (x, .27, 0), "pants", .08); m.rbox((.23, .14, .32), (x, .07, .04), "black", .06)
    m.rbox((.58, .55, .38), (0, .73, 0), "shirt", .17, seg=3)
    m.rbox((.62, .4, .41), (0, .7, 0), "vest", .15, seg=3)
    for y in (.6, .79):
        m.rbox((.63, .05, .42), (0, y, 0), "stripe", .02)
    if pose == "cheer":
        for s in (1, -1):
            m.rbox((.15, .44, .16), (s * .42, 1.12, 0), "shirt", .07, rz=-s * .45); m.ball((.1,) * 3, (s * .53, 1.36, 0), "skin")
    elif pose == "tablet":
        for s in (1, -1):
            m.rbox((.15, .16, .4), (s * .26, .78, .2), "shirt", .07); m.ball((.09,) * 3, (s * .2, .8, .4), "skin")
        t = Mesh(); t.rbox((.44, .32, .04), (0, 0, 0), "black", .03); t.rbox((.38, .26, .02), (0, 0, .025), "screen", .02)
        m.add(t, (0, .9, .45), rx=-.7)
    elif pose == "work":
        for s in (1, -1):
            m.rbox((.15, .16, .4), (s * .3, .82, .22), "shirt", .07); m.ball((.09,) * 3, (s * .3, .82, .44), "skin")
    elif pose == "sit":
        for s in (1, -1):
            m.rbox((.15, .16, .36), (s * .3, .62, .2), "shirt", .07); m.ball((.09,) * 3, (s * .26, .56, .38), "skin")
    elif pose == "talk":
        m.rbox((.15, .42, .16), (-.38, .7, 0), "shirt", .07, rz=-.12); m.ball((.1,) * 3, (-.41, .46, 0), "skin")
        m.rbox((.15, .16, .36), (.32, .86, .16), "shirt", .07); m.rbox((.14, .34, .14), (.34, 1.0, .34), "shirt", .06)
        m.ball((.1,) * 3, (.34, 1.2, .36), "skin")
    else:
        for s in (1, -1):
            m.rbox((.15, .42, .16), (s * .38, .7, 0), "shirt", .07, rz=s * .12); m.ball((.1,) * 3, (s * .41, .46, 0), "skin")
    m.ball((.33, .31, .31), (0, 1.29, 0), "skin", seg=18, rings=12)
    m.ball((.36, .24, .35), (0, 1.45, -.01), helmet, seg=18)
    m.lathe([(0, 0), (.4, 0), (.39, .05), (0, .05)], (0, 1.41, .04), helmet, seg=20)
    m.rbox((.08, .07, .5), (0, 1.66, -.01), hd, .03)
    eyes(m, 1.31, .28)
    m.rbox((.1, .025, .02), (0, 1.19, .3), "wood_d", .008)
    for x in (-.2, .2):
        m.ball((.05, .035, .02), (x, 1.22, .28), "pink", seg=8)
    return m

def board(n=7, frame="hazard"):
    S = n * 1.0; m = Mesh()
    m.rbox((S + 1.0, 1.3, S + 1.0), (0, .65, 0), "steel_d", .12)
    m.rbox((S + .9, .25, S + .9), (0, 1.42, 0), "slate_d", .08)
    if frame == "hazard":
        k = 0
        for t in np.arange(-S / 2 - .225, S / 2 + .3, .45):
            for (x, z, sx, sz) in ((t, -S / 2 - .25, .45, .42), (t, S / 2 + .25, .45, .42), (-S / 2 - .25, t, .42, .45), (S / 2 + .25, t, .42, .45)):
                m.rbox((sx, .14, sz), (x, 1.6, z), "yellow" if k % 2 else "black", .02, seg=1)
            k += 1
    else:
        for (x, z, sx, sz) in ((0, -S / 2 - .25, S + 1, .45), (0, S / 2 + .25, S + 1, .45), (-S / 2 - .25, 0, .45, S), (S / 2 + .25, 0, .45, S)):
            m.rbox((sx, .2, sz), (x, 1.6, z), "green", .06)
    for i in range(n):
        for j in range(n):
            m.rbox((.93, .05, .93), (i - S / 2 + .5, 1.57, j - S / 2 + .5), "slate", .04, seg=1)
    return m

def bin_open(w, d, h, col, wall=.12):
    m = Mesh(); dk = col + "_d" if col + "_d" in PALETTE else "dark"
    m.rbox((w, .12, d), (0, .06, 0), dk, .04)
    m.rbox((w, h, wall), (0, h / 2, d / 2 - wall / 2), col, .05); m.rbox((w, h, wall), (0, h / 2, -d / 2 + wall / 2), col, .05)
    m.rbox((wall, h, d), (w / 2 - wall / 2, h / 2, 0), col, .05); m.rbox((wall, h, d), (-w / 2 + wall / 2, h / 2, 0), col, .05)
    for z in (d / 2, -d / 2):
        m.rbox((w + .1, .12, .18), (0, h, z), dk, .05)
    for x in (w / 2, -w / 2):
        m.rbox((.18, .12, d + .1), (x, h, 0), dk, .05)
    return m

def chute(col="red"):
    m = Mesh()
    m.add(bin_open(1.6, 1.0, .75, col), (0, .95, 0))
    belt = Mesh(); belt.rbox((1.0, .08, 1.5), (0, 0, .75), "black", .03)
    for x in (-.55, .55):
        belt.rbox((.1, .2, 1.5), (x, .05, .75), "steel", .03)
    m.add(belt, (0, .95, .45), rx=.38)
    m.add(bin_open(1.7, 1.2, .95, col), (0, 0, 2.35))
    m.rbox((1.4, .08, .95), (0, .7, 2.35), col + "_d" if col + "_d" in PALETTE else "dark", .03)
    return m

# ---------------- fábrica ----------------
def truck():
    m = Mesh()
    m.rbox((5.8, .4, 1.5), (-1.2, .55, 0), "black", .08)
    m.rbox((1.5, 1.4, 1.7), (1.1, 1.25, 0), "orange", .18)
    m.rbox((.08, .6, 1.4), (1.86, 1.55, 0), "glassb_l", .05); m.rbox((.9, .5, .06), (1.2, 1.55, .86), "glassb_l", .05)
    m.rbox((3.8, 2.0, 1.8), (-2.0, 1.75, 0), "white", .08)
    m.rbox((.06, 1.8, 1.6), (-3.92, 1.75, 0), "slate_d", .03)
    for x in (1.1, -1.0, -3.0):
        for z in (-.8, .8):
            cyl(m, .38, .28, (x, .38, z - .14), "rubber", axis="z", seg=14); cyl(m, .18, .3, (x, .38, z - .15), "silver", axis="z", seg=10)
    dz = Mesh(); dz.rbox((.06, 1.8, .85), (0, 0, .42), "white", .03)
    m.add(dz, (-3.95, 1.75, .9), ry=-1.3)
    return m

def forklift():
    m = Mesh()
    m.rbox((1.0, .6, 1.3), (0, .55, 0), "yellow", .12)
    m.rbox((1.0, .4, .4), (0, .7, -.55), "black", .08)
    for x in (-.42, .42):
        m.rbox((.06, 1.0, .06), (x, 1.35, .35), "black", .02); m.rbox((.06, 1.0, .06), (x, 1.35, -.45), "black", .02)
    m.rbox((1.0, .08, 1.0), (0, 1.87, -.05), "black", .03)
    for x in (-.3, .3):
        m.rbox((.1, 1.8, .1), (x, .95, .78), "steel", .03); m.rbox((.12, .05, .8), (x, .2, 1.15), "steel", .02)
    for z in (-.4, .4):
        for x in (-.55, .45):
            cyl(m, .25, .18, (x, .25, z), "rubber", axis="x", seg=12)
    m.rbox((.4, .25, .4), (0, 1.0, -.1), "black", .08)
    return m

def rack():
    m = Mesh()
    for x in (-1.2, 1.2):
        for z in (-.45, .45):
            m.rbox((.1, 2.5, .1), (x, 1.25, z), "blue", .03)
    for y in (.15, .95, 1.75):
        for z in (-.45, .45):
            m.rbox((2.44, .1, .14), (0, y, z), "orange", .03)
        m.rbox((2.4, .04, .9), (0, y + .05, 0), "steel_d", .01, seg=1)
        for i, x in enumerate((-.7, .05, .75)):
            if (i + int(y * 3)) % 4 != 3:
                m.add(box(), (x, y + .07, 0), ry=.1 * i, s=(.95, 1.15, 1.1))
    return m

def wheelie(col="green"):
    m = Mesh(); d = col + "_d"
    m.rbox((.7, .9, .8), (0, .5, 0), col, .08)
    m.rbox((.78, .1, .88), (0, .99, -.02), d, .04)
    for x in (-.28, .28):
        cyl(m, .1, .08, (x, .1, -.38), "rubber", axis="x")
    m.rbox((.36, .3, .02), (0, .55, .41), "white", .05)
    tri = Mesh(); tri.prism([(0, .11), (-.1, -.07), (.1, -.07)], .02, color=d)
    m.add(tri, (0, .55, .425))
    return m

def slot_marker():
    m = Mesh()
    for i in range(10):
        t = -1 + .2 * i + .1
        for (x, z) in ((t, -1), (t, 1), (-1, t), (1, t)):
            m.rbox((.14, .03, .14), (x * .8, .02, z * .8), "yellow", .01, seg=1)
    m.ball((.14, .03, .14), (0, .03, -.2), "yellow", seg=10); m.ball((.3, .03, .18), (0, .03, .2), "yellow", seg=10)
    return m

def tree():
    m = Mesh(); m.lathe([(0, 0), (.15, 0), (.11, .6), (0, .6)], color="wood_d", seg=10)
    for y, r, s in ((.9, .6, .9), (1.4, .48, 1.0), (1.8, .32, 1.1)):
        m.ball((r, r * .8, r), (0, y, 0), "leaf", seg=10, shade=s, rings=6)
    return m

def bush():
    m = Mesh()
    for (x, z, r) in ((0, 0, .4), (.35, .1, .3), (-.3, .15, .28)):
        m.ball((r, r * .8, r), (x, r * .6, z), "leaf", seg=9, rings=6)
    return m

MODELS = {
    "crate": crate, "barrel": barrel, "box": box, "bottle": bottle, "jug": jug, "part": part, "gear": gear,
    "gift": gift, "bomb": bomb, "rainbow": rainbow, "magnet": magnet, "clock": clock,
    "pet": pet, "cardboard": bundle, "paper": lambda: bundle("paper"), "glass": lambda: bottle("glassb"),
    "scrap": scrap, "ebox": ebox, "open_box": open_box, "tape_roll": tape_roll, "scale_table": scale_table,
    "floor_tiles": floor_tiles, "back_wall": back_wall, "conveyor": conveyor, "conveyor_short": lambda: conveyor(1.0),
    "pallet_stack": pallet_stack, "pallet": pallet, "board_hazard": board, "board_green": lambda: board(7, "green"),
    "truck": truck, "forklift": forklift, "rack": rack, "slot_marker": slot_marker, "tree": tree, "bush": bush,
}
MODELS["station_grey"] = lambda: station("grey")
for c in ("red", "yellow", "green", "blue"):
    MODELS[f"station_{c}"] = (lambda c=c: station(c)); MODELS[f"chute_{c}"] = (lambda c=c: chute(c))
    MODELS[f"arm_{c}"] = (lambda c=c: robot_arm(c)); MODELS[f"wheelie_{c}"] = (lambda c=c: wheelie(c))
for p in ("idle", "cheer", "tablet", "work"):
    MODELS[f"worker_{p}"] = (lambda p=p: worker(p)); MODELS[f"worker_{p}_g"] = (lambda p=p: worker(p, "helmet_g"))

# ---------------- golosinas ----------------
def jar(content="white", lid="red"):
    m = Mesh()
    m.lathe([(0, 0), (.22, 0), (.25, .04), (.25, .48), (.21, .54), (.2, .58), (0, .58)], color=content, seg=16)
    m.lathe([(.256, .12), (.256, .32)], color="white", seg=16)
    m.lathe([(0, .56), (.23, .56), (.23, .68), (.2, .7), (0, .7)], color=lid, seg=16)
    m.rbox((.03, .3, .02), (.12, .3, .23), "white", .01)
    return m

def pot():
    m = Mesh()
    m.lathe([(0, 0), (.7, 0), (.76, .05), (.76, .78), (.8, .83), (.72, .86), (.69, .12), (0, .12)], color="silver", seg=22)
    for s in (1, -1):
        m.rbox((.28, .08, .16), (s * .9, .7, 0), "black", .04)
    return m

def stove():
    m = Mesh()
    m.rbox((2.0, .9, 1.6), (0, .45, 0), "steel_d", .1)
    m.rbox((2.05, .1, 1.65), (0, .92, 0), "black", .04)
    m.lathe([(.55, .96), (.6, .98), (.55, 1.0), (.5, .98)], color="orange", seg=20)
    for i, x in enumerate((-.6, -.3, 0)):
        cyl(m, .08, .06, (x, .5, .8), ("red", "silver", "silver")[i], axis="z")
    return m

def mold_tray(n=6):
    m = Mesh()
    m.rbox((n * .62 + .2, .14, .8), (0, .07, 0), "steel", .05)
    for i in range(n):
        x = (i - (n - 1) / 2) * .62
        m.rbox((.5, .03, .5), (x, .15, 0), "slate_d", .1)
        for (dx, dz, sx, sz) in ((0, .27, .56, .06), (0, -.27, .56, .06), (.27, 0, .06, .56), (-.27, 0, .06, .56)):
            m.rbox((sx, .1, sz), (x + dx, .18, dz), "silver", .02, seg=1)
    return m

def candy(col="red"):
    m = Mesh(); d = col + "_d" if col + "_d" in PALETTE else col
    m.ball((.2, .13, .13), (0, .14, 0), col, seg=12, rings=8)
    end = Mesh(); end.lathe([(0, 0), (.1, .14), (.11, .16), (0, .17)], (0, 0, 0), d, seg=8, axis="x")
    m.add(end, (.17, .14, 0)); m.add(end, (-.17, .14, 0), ry=math.pi)
    m.ball((.06, .03, .03), (-.05, .24, .06), "white", seg=8)
    return m

# ---------------- juguetería ----------------
def crack(m, y, w=.9, z=.0):
    xs = np.linspace(-w / 2, w / 2, 6)
    for i in range(5):
        a, b = xs[i], xs[i + 1]
        dz = .08 if i % 2 else -.08
        L = math.hypot(b - a, .16)
        m.rbox((L, .025, .04), ((a + b) / 2, y, z + dz / 2), "black", .01, rz=0) if False else None
        seg = Mesh(); seg.rbox((L, .03, .04), (0, 0, 0), "black", .01)
        m.add(seg, ((a + b) / 2, y, z), ry=math.atan2(dz * 2, b - a))

def toy_chassis(cracked=False):
    m = Mesh()
    m.rbox((1.4, .12, .62), (0, .22, 0), "steel", .04)
    for x in (-.45, .45):
        cyl(m, .04, .9, (x, .2, -.45), "silver", axis="z", seg=8)
    if cracked:
        crack(m, .29, 1.0)
    return m

def toy_wheel(cracked=False):
    m = Mesh()
    cyl(m, .2, .14, (0, .2, -.07), "rubber", axis="z", seg=16)
    cyl(m, .1, .16, (0, .2, -.08), "silver", axis="z", seg=10)
    if cracked:
        m.rbox((.05, .2, .17), (.06, .27, 0), "white", .01, rz=.5)
    return m

def toy_body(col="red", cracked=False):
    m = Mesh()
    m.rbox((1.35, .32, .66), (0, .45, 0), col, .12)
    m.rbox((.72, .3, .56), (-.08, .72, 0), col, .12)
    m.rbox((.6, .2, .58), (-.08, .74, 0), "glassb_l", .08)
    m.rbox((.74, .2, .5), (-.08, .74, 0), "glassb_l", .08)
    for z in (-.22, .22):
        m.ball((.06, .05, .04), (.68, .48, z), "yellow", seg=8)
    if cracked:
        crack(m, .62, .9, .0); crack(m, .5, .9, .33)
    return m

def toy_spoiler(col="red"):
    m = Mesh()
    for z in (-.18, .18):
        m.rbox((.06, .18, .06), (0, .09, z), "black", .02)
    m.rbox((.24, .05, .66), (0, .2, 0), col, .02)
    return m

def toy_car(col="red"):
    m = Mesh()
    m.add(toy_chassis()); m.add(toy_body(col), (0, 0, 0))
    for x in (-.45, .45):
        for z in (-.38, .38):
            m.add(toy_wheel(), (x, 0, z))
    m.add(toy_spoiler(col), (-.58, .6, 0))
    return m

PALETTE.update({"sugar": "#fbfbf6", "glucose": "#f3c34f", "straw": "#ff7fa8", "mint": "#7fe0c4", "lemon": "#ffe066",
                "red_l": "#ff8f97", "candy_y": "#ffd23f"})
for c in ("red", "blue", "yellow", "green"):
    MODELS[f"candy_{c}"] = (lambda c=c: candy(c))
    MODELS[f"toy_body_{c}"] = (lambda c=c: toy_body(c))
    MODELS[f"toy_spoiler_{c}"] = (lambda c=c: toy_spoiler(c))
    MODELS[f"toy_car_{c}"] = (lambda c=c: toy_car(c))
MODELS.update({
    "jar_sugar": lambda: jar("sugar", "blue"), "jar_glucose": lambda: jar("glucose", "orange"),
    "jar_red": lambda: jar("red", "white"), "jar_blue": lambda: jar("blue", "white"), "jar_green": lambda: jar("green", "white"),
    "jar_straw": lambda: jar("straw", "red"), "jar_mint": lambda: jar("mint", "green"), "jar_lemon": lambda: jar("lemon", "yellow"),
    "pot": pot, "stove": stove, "mold_tray": mold_tray,
    "toy_chassis": toy_chassis, "toy_chassis_cracked": lambda: toy_chassis(True), "toy_wheel": toy_wheel,
    "toy_wheel_cracked": lambda: toy_wheel(True), "toy_body_red_cracked": lambda: toy_body("red", True),
    "toy_body_blue_cracked": lambda: toy_body("blue", True),
})

# ---------------- alimentación (envasados) ----------------
PALETTE.update({"zumo": "#ff9f1c", "zumo_d": "#c96e00", "zumo_l": "#ffd08a", "leche": "#f6f6f0", "leche_d": "#2f74d8", "leche_l": "#ffffff",
                "agua": "#8fd3ff", "agua_d": "#2f74d8", "agua_l": "#e0f4ff", "aceite": "#d8c22a", "aceite_d": "#3b8f2e", "aceite_l": "#f5ec9a",
                "stain": "#6f5a3c"})

def drink(col):
    m = Mesh()
    m.lathe([(0, 0), (.15, 0), (.17, .03), (.17, .42), (.14, .5), (.075, .6), (.068, .7)], color=col, seg=16)
    m.lathe([(.078, .68), (.083, .7), (.083, .78), (0, .78)], color=col + "_d", seg=12)
    m.lathe([(.176, .16), (.176, .34)], color="white", seg=16)
    m.ball((.06, .06, .02), (0, .25, .18), col + "_d", seg=8)
    m.rbox((.03, .2, .02), (.08, .38, .15), col + "_l", .01)
    return m

def pack(col):
    m = Mesh()
    for x in (-.2, .2):
        m.add(drink(col), (x, 0, 0), s=.95)
    m.rbox((.82, .3, .42), (0, .2, 0), "glassb_l", .08)
    m.rbox((.84, .06, .44), (0, .3, 0), col + "_d", .03)
    return m

def box_dent():
    m = box()
    o = Mesh(); o.add(m, (0, 0, 0), rz=.08, s=(1.0, .86, 1.0))
    for (x, y, z) in ((.2, .3, .38), (-.25, .42, .38), (.38, .25, .1)):
        o.ball((.09, .06, .03), (x, y, z), "kraft_d", seg=8)
    o.rbox((.3, .03, .3), (.2, .49, .2), "kraft_d", .05, rz=.3)
    return o

def box_wet():
    m = box()
    m.rbox((.42, .3, .012), (.12, .22, .376), "stain", .08)
    m.rbox((.38, .012, .3), (-.1, .567, .15), "stain", .08)
    return m

for k in ("zumo", "leche", "agua", "aceite"):
    MODELS[f"drink_{k}"] = (lambda k=k: drink(k))
MODELS.update({"pack_agua": lambda: pack("agua"), "box_dent": box_dent, "box_wet": box_wet})

# ---------------- golosinas y juguetes (productos) ----------------
def gummy():
    o = Mesh(); o.add(g.teddy("green"), (0, 0, 0), s=.55); return o

def lollipop():
    m = Mesh()
    cyl(m, .025, .45, (0, 0, 0), "white", seg=8)
    m.lathe([(0, -.06), (.24, -.06), (.25, 0), (.24, .06), (0, .06)], (0, .6, 0), "pink", axis="z", seg=20)
    for r in (.17, .09):
        m.lathe([(r, .065), (r - .035, .065)], (0, .6, 0), "white", axis="z", seg=20)
    return m

def gum():
    m = Mesh()
    m.rbox((.5, .14, .26), (0, .07, 0), "teal", .04)
    for i in range(4):
        m.rbox((.1, .05, .2), (-.18 + i * .12, .16, 0), "white", .02)
    return m

def toy_ball():
    m = Mesh(); m.ball((.3, .3, .3), (0, .3, 0), "red", seg=16, rings=10)
    for h in (-.1, .1):
        r = math.sqrt(.09 - h * h) + .005
        m.lathe([(r, .3 + h - .03), (r, .3 + h + .03)], color="white", seg=16)
    return m

def toy_teddy():
    o = Mesh(); o.add(g.teddy("orange"), (0, 0, 0), s=.8); return o

def toy_blocks():
    m = Mesh()
    for i, (c, x, y, z) in enumerate((("red", -.17, .14, 0), ("blue", .17, .14, 0), ("yellow", 0, .42, 0))):
        m.rbox((.3, .28, .3), (x, y, z), c, .04)
        m.ball((.06, .03, .06), (x, y + .15, z), "white", seg=8)
    return m

MODELS.update({"gummy": gummy, "lollipop": lollipop, "gum": gum, "toy_ball": toy_ball, "toy_teddy": toy_teddy, "toy_blocks": toy_blocks})

# ---------------- cajas dañadas muy visibles (v0.5) ----------------
PALETTE.update({"soak": "#8a5a26", "soak_d": "#5e3c17", "puddle": "#5fb8ff", "puddle_l": "#a9dcff", "hole": "#2a1d12"})

def box_broken():
    """Caja reventada: aplastada, con una solapa arrancada, agujero oscuro y cinta colgando."""
    m = Mesh()
    m.rbox((.78, .42, .76), (0, .21, 0), "kraft", .03, rz=.12)
    m.rbox((.8, .03, .2), (.02, .47, .2), "kraft_d", .01, rz=.12)
    # agujero en la tapa con el interior oscuro
    m.rbox((.42, .03, .34), (-.05, .455, -.08), "hole", .02, rz=.12)
    # solapa levantada y doblada
    f = Mesh(); f.rbox((.36, .025, .36), (0, 0, 0), "kraft_l", .01)
    m.add(f, (-.32, .62, -.1), rx=.3, rz=1.0)
    f2 = Mesh(); f2.rbox((.3, .025, .3), (0, 0, 0), "kraft_d", .01)
    m.add(f2, (.3, .55, -.2), rx=-.4, rz=-.7)
    # cinta suelta colgando
    t = Mesh(); t.rbox((.16, .5, .015), (0, 0, 0), "tape", .006)
    m.add(t, (.42, .3, .2), rz=.35)
    # grietas y abolladuras en el frontal
    for (x, y, r) in ((-.2, .22, .6), (.15, .16, -.5), (.05, .3, 1.2)):
        c = Mesh(); c.rbox((.3, .025, .02), (0, 0, 0), "hole", .005)
        m.add(c, (x, y, .385), rz=r)
    for (x, y, z) in ((.25, .12, .38), (-.3, .3, .38), (.39, .2, .05), (-.39, .15, -.1)):
        m.ball((.11, .08, .04), (x, y, z), "kraft_d", seg=8)
    # trozos sueltos en el suelo
    for (x, z, r) in ((.5, .3, .4), (-.48, .36, -.8), (.1, .55, 1.4)):
        q = Mesh(); q.rbox((.16, .02, .12), (0, 0, 0), "kraft_d", .005)
        m.add(q, (x, .01, z), ry=r)
    return m

def box_soaked():
    """Caja empapada: cartón oscuro y combado, goteando sobre un charco."""
    m = Mesh()
    m.lathe([(0, .005), (.62, .005), (.66, .012), (0, .012)], (0, 0, 0), "puddle", seg=20)
    m.lathe([(0, .013), (.3, .013), (.32, .017), (0, .017)], (.15, 0, .2), "puddle_l", seg=14)
    m.rbox((.74, .52, .74), (0, .27, 0), "soak", .07)
    m.rbox((.76, .26, .76), (0, .14, 0), "soak_d", .07)
    m.rbox((.2, .02, .77), (0, .535, 0), "tape", .008)
    m.ball((.28, .05, .26), (.05, .53, .05), "soak_d", seg=10)
    for (x, z, y) in ((.38, .2, .08), (-.2, .39, .12), (.39, -.25, .1), (.1, .39, .2)):
        m.ball((.035, .06, .035), (x, y, z), "puddle", seg=8, rings=6)
    for (x, z) in ((.5, .1), (-.15, .55), (.35, -.45)):
        m.ball((.03, .045, .03), (x, .14, z), "puddle_l", seg=6, rings=4)
    return m

def worker_carry():
    m = worker("work")
    m.add(box(), (0, .78, .5), s=.62)
    return m

MODELS.update({"box_broken": box_broken, "box_soaked": box_soaked, "worker_carry": worker_carry,
               "worker_sit": lambda: worker("sit"), "worker_talk": lambda: worker("talk")})

# ---------------- puerto (v0.6) ----------------
PALETTE.update({"hull_red": "#e2463f", "hull_navy": "#22356b", "hull_blue": "#2f74d8", "deck": "#e9dcc0",
                "water_l": "#bfe9ff", "rope": "#d9b26a", "sail": "#fffaf0", "cont_purple": "#9b5de5", "cont_orange": "#ff8c1f"})

def hull(L, W, H, col, at=(0, 0, 0)):
    """Casco visto desde arriba con la proa apuntando a -z."""
    poly = [(-W / 2, L / 2), (W / 2, L / 2), (W / 2, -L / 4), (W * .2, -L * .46), (0, -L / 2), (-W * .2, -L * .46), (-W / 2, -L / 4)]
    h = Mesh(); h.prism(poly, H, color=col)
    m = Mesh(); m.add(h, (at[0], at[1] + H / 2, at[2]), rx=math.pi / 2)
    return m

def windows(m, x0, x1, y, z, side, n, col="glassb_l"):
    for i in range(n):
        x = x0 + (i + .5) * (x1 - x0) / n
        m.rbox((.03, .14, (x1 - x0) / n * .6), (side, y, x) if False else (side, y, x), col, .02)

def container(col="red", lo=False):
    m = Mesh(); d = {"red": "crate_d", "blue": "blue_d", "cont_purple": "purple", "yellow": "yellow_d", "green": "green_d", "cont_orange": "rust"}[col]
    m.rbox((1.2, .52, .5), (0, .26, 0), col, .02, seg=1)
    if lo:
        for x in (-.3, .3):
            m.rbox((.04, .48, .51), (x, .26, 0), d, .005, seg=1)
        return m
    for i in range(7):
        x = -.45 + i * .15
        for z in (.252, -.252):
            m.rbox((.04, .46, .012), (x, .26, z), d, .005, seg=1)
    m.rbox((.012, .46, .44), (.601, .26, 0), d, .005, seg=1)
    for z in (-.1, .1):
        m.rbox((.014, .44, .025), (.608, .26, z), "steel", .005, seg=1)
    return m

def boat_small():
    m = hull(3.4, 1.3, .5, "hull_red")
    m.add(hull(3.2, 1.18, .06, "deck"), (0, .5, 0))
    m.rbox((1.0, .7, .9), (0, .9, 1.0), "white", .08)
    m.rbox((1.04, .2, .94), (0, 1.3, 1.0), "hull_navy", .05)
    m.rbox((.03, .18, .7), (.52, 1.0, 1.0), "glassb_l", .02); m.rbox((.03, .18, .7), (-.52, 1.0, 1.0), "glassb_l", .02)
    m.rbox((.8, .18, .03), (0, 1.0, .54), "glassb_l", .02)
    cyl(m, .07, .7, (0, 1.4, 1.2), "black", seg=8)
    for z in (-.25, -.85):
        m.add(container("yellow" if z < -.5 else "blue", True), (0, .56, z), ry=math.pi / 2, s=(.9, 1.0, .95))
    for z in (-1.3, 1.6):
        m.ball((.12, .08, .12), (.64, .4, z), "white", seg=8)
    return m

def ferry():
    m = hull(6.4, 2.1, .9, "hull_blue")
    m.rbox((2.12, .16, 4.8), (0, .2, .7), "white", .03)
    m.add(hull(6.1, 1.95, .06, "deck"), (0, .9, 0))
    for k, (w, h, z0, z1) in enumerate(((1.9, .55, .2, 3.0), (1.6, .5, .8, 2.8), (1.1, .45, 1.6, 2.6))):
        y = .93 + sum((.55, .5, .45)[:k])
        m.rbox((w, h, z1 - z0), (0, y + h / 2, (z0 + z1) / 2), "white", .06)
        for i in range(int((z1 - z0) / .35)):
            z = z0 + .2 + i * .35
            for x in (w / 2 + .005, -w / 2 - .005):
                m.rbox((.02, .16, .2), (x, y + h * .55, z), "glassb_l", .02)
    cyl(m, .22, .7, (0, 2.4, 2.2), "red", seg=12); cyl(m, .23, .15, (0, 3.0, 2.2), "black", seg=12)
    cols = ("red", "blue", "yellow", "green", "cont_purple", "cont_orange")
    for i in range(3):
        for j in range(2):
            m.add(container(cols[(i * 2 + j) % 6], True), ((j - .5) * .62, .96, -.6 - i * .9), ry=math.pi / 2, s=(.95, 1, 1.15))
    return m

def ferry_big():
    m = hull(10.0, 2.9, 1.2, "hull_navy")
    m.rbox((2.92, .22, 7.2), (0, .25, 1.1), "hull_red", .03)
    m.add(hull(9.7, 2.75, .06, "deck"), (0, 1.2, 0))
    for k, (w, h, z0, z1) in enumerate(((2.6, .6, 2.6, 4.6), (2.3, .55, 2.9, 4.5), (1.8, .5, 3.2, 4.4), (1.2, .45, 3.4, 4.3))):
        y = 1.23 + sum((.6, .55, .5, .45)[:k])
        m.rbox((w, h, z1 - z0), (0, y + h / 2, (z0 + z1) / 2), "white", .06)
        for i in range(int((z1 - z0) / .3)):
            z = z0 + .15 + i * .3
            for x in (w / 2 + .005, -w / 2 - .005):
                m.rbox((.02, .16, .18), (x, y + h * .55, z), "glassb_l", .02)
    for x in (-.45, .45):
        cyl(m, .2, .8, (x, 3.3, 3.8), "red", seg=12); cyl(m, .21, .14, (x, 4.05, 3.8), "black", seg=12)
    cols = ("red", "blue", "yellow", "green", "cont_purple", "cont_orange")
    k = 0
    for i in range(6):
        for j in range(4):
            for h in range(2 if (i + j) % 3 else 3):
                m.add(container(cols[k % 6], True), ((j - 1.5) * .62, 1.26 + h * .52, 2.0 - i * .95), ry=math.pi / 2, s=(.95, 1, 1.15))
                k += 1
    return m

def bollard():
    m = Mesh(); cyl(m, .14, .3, (0, 0, 0), "black", seg=10); m.lathe([(0, .3), (.2, .3), (.2, .36), (0, .36)], color="black", seg=12)
    return m

def buoy():
    m = Mesh()
    m.lathe([(0, 0), (.35, .05), (.38, .2), (.3, .35), (0, .4)], color="red", seg=14)
    m.lathe([(.3, .35), (.12, .9), (0, .95)], color="white", seg=10)
    m.ball((.08,) * 3, (0, 1.0, 0), "yellow", seg=8)
    return m

def lighthouse():
    m = Mesh()
    cyl(m, 1.0, .4, (0, 0, 0), "slate", seg=16)
    for i in range(5):
        m.lathe([(.6 - i * .06, .4 + i * .8), (.6 - (i + 1) * .06, .4 + (i + 1) * .8)], color="red" if i % 2 == 0 else "white", seg=16)
    cyl(m, .5, .12, (0, 4.4, 0), "black", seg=16)
    cyl(m, .32, .5, (0, 4.52, 0), "yellow", seg=14)
    m.lathe([(.4, 5.02), (0, 5.4)], color="red", seg=14)
    return m

def sailboat():
    m = hull(1.8, .7, .3, "white")
    m.rbox((.6, .03, 1.2), (0, .31, .1), "deck", .01)
    cyl(m, .03, 1.6, (0, .3, -.1), "steel_d", seg=6)
    sl = Mesh(); sl.prism([(0, 0), (0, 1.4), (.9, 0)], .02, color="sail")
    m.add(sl, (0, .4, -.05), ry=math.pi / 2)
    return m

MODELS.update({"boat_small": boat_small, "ferry": ferry, "ferry_big": ferry_big, "bollard": bollard, "buoy": buoy,
               "lighthouse": lighthouse, "sailboat": sailboat})
for c, nm in (("red", "red"), ("blue", "blue"), ("cont_purple", "purple"), ("yellow", "yellow"), ("green", "green"), ("cont_orange", "orange")):
    MODELS["container_" + nm] = (lambda c=c: container(c))

# ---------------- productos de los niveles 2 y 4 (v0.16) ----------------
PALETTE.update({"batido": "#ff9ec4", "batido_d": "#d9447f", "batido_l": "#ffe0ec", "tomate": "#e23b2e", "tomate_d": "#a3241b", "label": "#fff3d6",
                "icecup": "#bfeaf5", "icecup_d": "#3aa7c9", "vanilla": "#ffeeb8", "mintice": "#a5ecc8", "berry": "#7b4fd0", "yog": "#fdfdf8",
                "choco": "#6b3a1e", "choco_d": "#4a2612", "choco_l": "#8d5230", "foil": "#e9c04a", "liq": "#c4203a", "liq_d": "#8f1127",
                "doll_skin": "#ffd2ac", "doll_hair": "#8a4a22", "dress": "#ff6fae", "dress_d": "#d6417f", "plane": "#f2f5fa", "felt": "#2f9e63"})

def batido():
    m = Mesh()
    m.lathe([(0, 0), (.14, 0), (.16, .03), (.2, .46), (.2, .5)], color="batido", seg=16)
    m.lathe([(.187, .16), (.198, .32)], color="batido_l", seg=16)
    m.lathe([(.215, .49), (.215, .53), (.16, .62), (.05, .67), (0, .67)], color="white", seg=16)
    m.ball((.05, .05, .05), (-.05, .69, .03), "red", seg=8)
    s = Mesh(); cyl(s, .022, .42, (0, 0, 0), "batido_d", seg=8)
    m.add(s, (.05, .52, 0), rz=-.2)
    return m

def conserva():
    m = Mesh()
    m.lathe([(0, 0), (.2, 0), (.215, .02), (.215, .05), (.205, .06), (.205, .46), (.215, .47), (.215, .5), (.19, .5), (.19, .48), (0, .48)], color="silver", seg=18)
    m.lathe([(.211, .1), (.211, .42)], color="tomate", seg=18)
    m.lathe([(.214, .1), (.214, .14)], color="label", seg=18)
    m.ball((.085, .08, .03), (0, .28, .2), "label", seg=10)
    m.ball((.055, .05, .03), (0, .275, .22), "tomate_d", seg=10)
    m.rbox((.1, .02, .05), (0, .5, .05), "steel", .01)
    return m

def helado():
    m = Mesh()
    m.lathe([(0, 0), (.17, 0), (.18, .02), (.235, .32), (.25, .33), (.25, .37), (0, .37)], color="icecup", seg=18)
    m.lathe([(.195, .1), (.222, .24)], color="icecup_d", seg=18)
    m.ball((.14, .13, .14), (-.08, .44, .03), "vanilla", seg=12)
    m.ball((.14, .13, .14), (.1, .43, .05), "pink", seg=12)
    m.ball((.13, .13, .13), (.01, .53, -.04), "mintice", seg=12)
    m.rbox((.05, .26, .02), (.15, .62, -.06), "kraft", .01, rz=-.35)
    return m

def yogur():
    m = Mesh()
    m.lathe([(0, 0), (.15, 0), (.17, .03), (.18, .34), (.2, .35), (.2, .37), (0, .37)], color="yog", seg=18)
    m.lathe([(.176, .09), (.183, .27)], color="berry", seg=18)
    m.ball((.06, .055, .02), (0, .18, .18), "white", seg=10)
    m.lathe([(.205, .37), (.205, .39), (0, .4)], color="foil", seg=18)
    m.rbox((.1, .015, .1), (.2, .385, .06), "foil", .01)
    return m

def chocolatina():
    m = Mesh()
    for i in range(3):
        for j in range(2):
            m.rbox((.16, .09, .16), (-.2 + i * .17, .06, -.085 + j * .17), "choco", .03)
    m.rbox((.5, .035, .34), (-.03, .02, 0), "choco_d", .01)
    m.rbox((.34, .12, .37), (.2, .065, 0), "red", .03)
    m.rbox((.06, .125, .375), (.06, .066, 0), "foil", .02)
    m.rbox((.2, .01, .18), (.23, .128, 0), "white", .005)
    return m

def regaliz():
    m = Mesh()
    pts = 72
    for i in range(pts):
        a = i * .27; r = .055 + i * .0029
        m.ball((.045, .045, .045), (r * math.cos(a), .29 + r * math.sin(a), 0), "liq" if i % 4 < 2 else "liq_d", seg=6, rings=4)
    m.rbox((.3, .05, .16), (0, .025, 0), "white", .02)
    return m

def bombon():
    m = Mesh()
    m.rbox((.6, .1, .42), (0, .05, 0), "gift_d", .03)
    m.rbox((.54, .03, .36), (0, .1, 0), "cream2", .01)
    for i in range(3):
        for j in range(2):
            x, z = -.18 + i * .18, -.09 + j * .18
            m.lathe([(0, 0), (.075, 0), (.08, .03), (.06, .08), (0, .1)], (x, .11, z), "choco" if (i + j) % 2 else "choco_l", seg=12)
            m.ball((.02, .015, .02), (x, .215, z), "white" if (i + j) % 2 else "foil", seg=6, rings=4)
    lid = Mesh(); lid.rbox((.62, .05, .44), (0, .0, 0), "gift", .02); lid.rbox((.1, .055, .45), (0, .002, 0), "foil", .01)
    m.add(lid, (0, .28, -.3), rx=-1.25)
    return m

def huevo():
    m = Mesh()
    prof = []
    for k in range(13):
        a = -math.pi / 2 + math.pi * k / 12
        y = math.sin(a); r = math.cos(a) * (.23 - .035 * y)
        prof.append((max(r, 0), .36 + y * .3))
    m.lathe(prof, color="choco", seg=18)
    for y, r, col in ((.3, .243, "pink"), (.38, .238, "yellow"), (.46, .22, "teal")):
        m.lathe([(r, y - .022), (r + .006, y), (r - .004, y + .022)], color=col, seg=18)
    m.lathe([(0, 0), (.15, 0), (.17, .04), (.14, .12), (.12, .12)], color="foil", seg=14)
    for s in (-1, 1):
        b = Mesh(); b.ball((.09, .05, .03), (0, 0, 0), "red", seg=8); m.add(b, (s * .08, .66, .02), rz=s * .4)
    return m

def muneca():
    m = Mesh()
    m.lathe([(0, .1), (.22, .1), (.2, .16), (.09, .36), (.07, .4), (0, .4)], color="dress", seg=16)
    m.lathe([(.225, .1), (.228, .13), (.215, .14)], color="white", seg=16)
    for s in (-1, 1):
        m.rbox((.06, .12, .06), (s * .07, .06, 0), "doll_skin", .02)
        m.rbox((.08, .04, .11), (s * .07, .02, .02), "dress_d", .02)
        m.rbox((.05, .2, .05), (s * .14, .3, 0), "doll_skin", .02, rz=s * .6)
        m.ball((.07, .08, .07), (s * .18, .54, -.01), "doll_hair", seg=10)
    m.ball((.15, .145, .14), (0, .54, 0), "doll_skin", seg=14)
    m.ball((.165, .14, .145), (0, .585, -.035), "doll_hair", seg=14)
    m.ball((.05, .03, .03), (.07, .72, .02), "dress", seg=8); m.ball((.05, .03, .03), (-.03, .72, .02), "dress", seg=8)
    eyes(m, .53, .135, .055, .024)
    return m

def puzle():
    m = Mesh()
    cols = ("red", "yellow", "blue", "green")
    for i, (x, z) in enumerate(((-.16, -.16), (.16, -.16), (-.16, .16), (.16, .16))):
        dx, dz, dy, rot = (0, 0, 0, 0) if i < 3 else (.09, .07, .05, .25)
        pc = Mesh(); pc.rbox((.31, .1, .31), (0, .05, 0), cols[i], .02)
        if i == 0:
            cyl(pc, .06, .1, (.18, 0, 0), cols[i], seg=12)
        if i == 1:
            cyl(pc, .06, .1, (0, 0, .18), cols[i], seg=12)
        if i == 2:
            cyl(pc, .06, .1, (0, 0, -.18), cols[i], seg=12)
        if i == 3:
            cyl(pc, .06, .1, (-.18, 0, 0), cols[i], seg=12)
        m.add(pc, (x + dx, dy + (.001 * i), z + dz), ry=rot)
    return m

def maqueta():
    m = Mesh()
    cyl(m, .02, .24, (0, .04, 0), "steel_d", seg=8)
    m.rbox((.3, .05, .22), (0, .025, 0), "slate", .02)
    b = Mesh()
    b.lathe([(0, -.36), (.03, -.35), (.075, -.12), (.085, .12), (.06, .28), (0, .31)], color="plane", axis="z", seg=14)
    b.rbox((.86, .03, .17), (0, 0, .05), "red", .012)
    b.rbox((.34, .025, .1), (0, .02, -.3), "red", .01)
    b.rbox((.025, .15, .1), (0, .09, -.31), "red", .01)
    b.ball((.05, .05, .09), (0, .075, .07), "glassb_l", seg=10)
    b.rbox((.3, .03, .015), (0, 0, .325), "steel_d", .006, rz=.5)
    b.ball((.03, .03, .03), (0, 0, .32), "yellow", seg=8)
    m.add(b, (0, .36, 0), rx=-.12, ry=.0)
    return m

def juego_mesa():
    m = Mesh()
    m.rbox((.62, .06, .62), (0, .03, 0), "crate_d", .02)
    for i in range(4):
        for j in range(4):
            m.rbox((.135, .02, .135), (-.21 + i * .14, .068, -.21 + j * .14), "felt" if (i + j) % 2 else "cream2", .004, seg=1)
    for x, z, c in ((-.21, -.07, "red"), (.07, .21, "blue"), (.21, -.21, "yellow")):
        m.lathe([(0, 0), (.055, 0), (.05, .03), (.022, .1), (0, .1)], (x, .078, z), c, seg=12)
        m.ball((.038, .038, .038), (x, .2, z), c, seg=10)
    d = Mesh(); d.rbox((.13, .13, .13), (0, .065, 0), "white", .025)
    d.ball((.018, .008, .018), (0, .13, 0), "dark", seg=6, rings=4)
    for q in (-.03, .03):
        d.ball((.016, .016, .008), (q, .065 + q, .066), "dark", seg=6, rings=4)
    m.add(d, (-.05, .078, .06), ry=.5)
    return m

NEW_PRODUCTS = {"batido": batido, "conserva": conserva, "helado": helado, "yogur": yogur, "chocolatina": chocolatina, "regaliz": regaliz,
                "bombon": bombon, "huevo": huevo, "muneca": muneca, "puzle": puzle, "maqueta": maqueta, "juego_mesa": juego_mesa}
MODELS.update({"p_" + k: v for k, v in NEW_PRODUCTS.items()})

# ---------------- cafetería ----------------
PALETTE.update({"jean": "#3b5b92", "khaki": "#c9a56b", "tee_r": "#ef5a5a", "tee_g": "#3fae6a", "tee_y": "#ffc63a", "tee_v": "#8d62e0", "tee_o": "#ff8a3a", "tee_b": "#3f9be8",
                "hair_br": "#6b3f22", "hair_bk": "#2a2230", "hair_bl": "#f0c25a", "hair_rd": "#c65a2a", "hair_gr": "#c9ccd6", "skin_d": "#b9774a", "skin_m": "#e2a878",
                "apron": "#2f8f6a", "apron_d": "#1f6b4e", "blouse": "#fff6e8", "dough": "#d2a06a", "dough_d": "#b07c48", "dough_l": "#e8c79a", "glz": "#ff7fb0", "saucer": "#eef2f8", "coffee": "#5a3018", "crema": "#d9a873"})

def person(top, legs, hair, skin="skin", style="short", pose="idle", apron=False):
    m = Mesh()
    for x in (-.13, .13):
        if pose == "sit":
            m.rbox((.2, .2, .44), (x, .42, .2), legs, .08); m.rbox((.2, .4, .2), (x, .22, .4), legs, .08); m.rbox((.23, .14, .32), (x, .07, .46), "white", .06)
        else:
            m.rbox((.2, .38, .22), (x, .27, 0), legs, .08); m.rbox((.23, .14, .32), (x, .07, .04), "white", .06)
    m.rbox((.56, .56, .37), (0, .73, 0), top, .17, seg=3)
    if apron:
        m.rbox((.46, .52, .06), (0, .66, .18), "apron", .04); m.rbox((.2, .12, .03), (0, .62, .215), "apron_d", .02)
        for x in (-.14, .14):
            m.rbox((.05, .2, .05), (x, .95, .15), "apron", .02)
    if pose in ("work", "sit"):
        y = .82 if pose == "work" else .62
        for s in (1, -1):
            m.rbox((.15, .16, .38), (s * .3, y, .2), top, .07); m.ball((.09,) * 3, (s * .28, y, .42), skin)
    elif pose == "cheer":
        for s in (1, -1):
            m.rbox((.15, .44, .16), (s * .42, 1.12, 0), top, .07, rz=-s * .45); m.ball((.1,) * 3, (s * .53, 1.36, 0), skin)
    else:
        for s in (1, -1):
            m.rbox((.15, .42, .16), (s * .37, .7, 0), top, .07, rz=s * .12); m.ball((.1,) * 3, (s * .4, .46, 0), skin)
    m.ball((.33, .31, .31), (0, 1.29, 0), skin, seg=18, rings=12)
    m.ball((.355, .25, .34), (0, 1.44, -.04), hair, seg=18)
    if style == "long":
        m.rbox((.62, .5, .2), (0, 1.2, -.24), hair, .09, seg=3)
        for x in (-.3, .3):
            m.rbox((.12, .42, .2), (x, 1.2, -.06), hair, .05)
    elif style == "bun":
        m.ball((.16, .16, .16), (0, 1.72, -.08), hair, seg=12)
    elif style == "curly":
        for a in range(9):
            t = a * 2 * math.pi / 9
            m.ball((.14, .14, .14), (math.cos(t) * .27, 1.47 + .05 * math.sin(3 * t), -.04 + math.sin(t) * .24), hair, seg=8, rings=6)
        m.ball((.2, .16, .2), (0, 1.62, -.04), hair, seg=10)
    elif style == "cap":
        m.ball((.36, .22, .35), (0, 1.48, -.02), top, seg=18); m.rbox((.44, .05, .26), (0, 1.42, .3), top, .03)
    elif style == "beard":
        m.ball((.27, .15, .14), (0, 1.13, .2), hair, seg=12)
    m.rbox((.5, .08, .06), (0, 1.47, .28), hair if style != "cap" else top, .03)
    eyes(m, 1.31, .28)
    m.rbox((.1, .025, .02), (0, 1.19, .34 if style == "beard" else .3), "wood_d", .008)
    for x in (-.2, .2):
        m.ball((.05, .035, .02), (x, 1.22, .28), "pink", seg=8)
    return m

PEOPLE = [("tee_r", "jean", "hair_br", "skin", "long"), ("tee_g", "khaki", "hair_bk", "skin_d", "curly"), ("tee_y", "jean", "hair_bl", "skin", "bun"),
          ("tee_v", "pants", "hair_gr", "skin_m", "beard"), ("tee_o", "jean", "hair_rd", "skin", "short"), ("tee_b", "khaki", "hair_bk", "skin_m", "cap")]
for i, a in enumerate(PEOPLE):
    MODELS["person_%d" % i] = lambda a=a: person(a[0], a[1], a[2], a[3], a[4])
    MODELS["person_%d_sit" % i] = lambda a=a: person(a[0], a[1], a[2], a[3], a[4], "sit")
    MODELS["person_%d_cheer" % i] = lambda a=a: person(a[0], a[1], a[2], a[3], a[4], "cheer")
MODELS["barista"] = lambda: person("blouse", "pants", "hair_br", "skin", "bun", "work", True)
MODELS["barista_b"] = lambda: person("blouse", "pants", "hair_bk", "skin_m", "beard", "work", True)

def ring(m, R0, r, at, color, seg=22, sides=10, sy=1.0, half=False):
    pts, nrm = [], []
    n = sides // 2 if half else sides
    for i in range(seg + 1):
        a = 2 * math.pi * i / seg; row, rn = [], []
        for j in range(n + 1):
            b = (math.pi if half else 2 * math.pi) * j / n
            nn = np.array([math.cos(b) * math.cos(a), math.sin(b), math.cos(b) * math.sin(a)])
            row.append(np.array([(R0 + r * math.cos(b)) * math.cos(a), r * sy * math.sin(b), (R0 + r * math.cos(b)) * math.sin(a)]) + np.asarray(at)); rn.append(nn)
        pts.append(row); nrm.append(rn)
    for i in range(seg):
        for j in range(n):
            q = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]
            for t in ((0, 1, 2), (0, 2, 3)):
                P = [pts[q[k][0]][q[k][1]] for k in t]; N = [nrm[q[k][0]][q[k][1]] for k in t]
                if np.dot(np.cross(P[1] - P[0], P[2] - P[0]), N[0]) < 0:
                    P[1], P[2] = P[2], P[1]; N[1], N[2] = N[2], N[1]
                for p, nn in zip(P, N):
                    m.pos.append(p); m.nor.append(nn); m.col.append(g.lin(color))

def donut(glazed=True):
    m = Mesh(); ring(m, .27, .145, (0, .13, 0), "dough", sy=.9); ring(m, .27, .149, (0, .11, 0), "dough_l", sy=.12)
    if glazed:
        ring(m, .27, .152, (0, .145, 0), "glz", sy=.92, half=True)
        cols = ["white", "yellow", "glassb", "green", "red"]
        for i in range(26):
            a = i * 2.4; rr = .27 + .09 * math.sin(i * 1.7)
            s = Mesh(); s.rbox((.055, .018, .018), (0, 0, 0), cols[i % 5], .006)
            m.add(s, (rr * math.cos(a), .275 - .05 * abs(math.sin(i * 1.7)), rr * math.sin(a)), ry=i * 1.1)
    return m

def cup_coffee():
    m = Mesh()
    m.lathe([(0, 0), (.24, 0), (.32, .04), (.32, .06), (0, .05)], color="saucer", seg=22)
    m.lathe([(0, .05), (.13, .05), (.16, .09), (.21, .33), (.225, .34), (.2, .34), (.18, .29), (0, .29)], color="white", seg=20)
    m.lathe([(0, .3), (.185, .3)], color="coffee", seg=20); m.ball((.09, .012, .09), (0, .3, 0), "crema", seg=12)
    h = Mesh(); ring(h, .08, .025, (0, 0, 0), "white", seg=14, sides=8)
    m.add(h, (.24, .2, 0), rx=math.pi / 2)
    return m

def soda():
    m = Mesh()
    m.lathe([(0, 0), (.14, 0), (.15, .02), (.19, .5), (.19, .52)], color="glassb_l", seg=18)
    m.lathe([(0, .02), (.145, .02), (.182, .44), (0, .44)], color="zumo", seg=18)
    for p in ((-.06, .45, .04), (.07, .46, -.04)):
        m.rbox((.11, .1, .11), p, "agua_l", .02, rz=.4)
    s = Mesh(); cyl(s, .018, .5, (0, 0, 0), "red", seg=8); m.add(s, (.05, .2, 0), rz=-.2)
    m.lathe([(0, -.012), (.1, -.012), (.1, .012), (0, .012)], (-.16, .52, .05), "yellow", 16, axis="z")
    return m

def slush():
    m = Mesh()
    m.lathe([(0, 0), (.13, 0), (.15, .02), (.17, .24)], color="glassb", seg=18)
    m.lathe([(.17, .24), (.2, .48), (.21, .5)], color="red", seg=18)
    m.ball((.2, .17, .2), (0, .5, 0), "red", seg=16); m.ball((.11, .1, .11), (.03, .62, .02), "pink", seg=10)
    s = Mesh(); cyl(s, .022, .42, (0, 0, 0), "yellow", seg=8); m.add(s, (.05, .45, 0), rz=-.25)
    return m

MODELS.update({"donut": donut, "donut_plain": lambda: donut(False), "cup_coffee": cup_coffee, "soda": soda, "slush": slush})

# ---------------- personajes fijos, flores, calle y temporadas (v0.21) ----------------
PALETTE.update({"blazer": "#2b4a9b", "blazer_l": "#4c72cf", "overall": "#2f6fc0", "tee_w": "#f4f1ea", "cap_o": "#ff8a1f", "jacket": "#e2383f", "apron_v": "#7a4bc2", "florist": "#ff9ec4", "hoodie": "#22b0a0",
                "stem": "#7cc065", "leaf": "#8fd873", "leaf_d": "#69b356", "rose": "#e8304f", "rose_d": "#b81c3a", "tulip": "#ffb01f", "tulip_v": "#a259e0", "petal": "#fffdf6", "sunf": "#ffc81f", "sunf_d": "#6b3f1c",
                "lav": "#9a6be8", "clay": "#e8a07c", "clay_d": "#c97d58", "soil": "#5b3a26", "wrap": "#ffd9e6", "wrap_k": "#d9b07a", "ribbon": "#ff5f8f", "cactus": "#3fa36a", "orq": "#ff8ad0", "tin": "#7fc4e8", "tin_d": "#4e97c4",
                "bun": "#e2a04c", "bun_l": "#f7dca0", "patty": "#6b3a22", "cheese": "#ffc62e", "lettuce": "#7fcf3f", "tomato": "#e8402f", "crumb": "#fbe8c4", "bread": "#cf8a3c", "bread_d": "#a8662a", "pump": "#ff8a1f", "pump_d": "#d9660f", "snow": "#f4f9ff", "carrot": "#ff8a2a", "pine": "#2f8f4a", "pine_l": "#3fae5c"})

def _glasses(m):
    for x in (-.115, .115):
        g2 = Mesh(); ring(g2, .085, .016, (0, 0, 0), "dark", seg=14, sides=6)
        m.add(g2, (x, 1.32, .33), rx=math.pi / 2)
    m.rbox((.06, .018, .018), (0, 1.33, .34), "dark", .006)

def carmen(pose="talk"):
    m = person("blazer", "pants", "hair_bk", "skin_m", "bun", "idle" if pose == "talk" else pose)
    m.rbox((.2, .34, .05), (0, .82, .175), "white", .04); m.rbox((.07, .26, .05), (0, .8, .2), "gold", .02)
    _glasses(m)
    if pose == "talk":
        t = Mesh(); t.rbox((.34, .44, .04), (0, 0, 0), "wood", .03); t.rbox((.28, .36, .02), (0, -.01, .03), "white", .02)
        m.add(t, (.42, .62, .16), rx=-.2)
    return m

def paco(pose="idle"):
    m = person("tee_w", "overall", "hair_br", "skin", "short", pose)
    m.rbox((.44, .46, .06), (0, .66, .175), "overall", .04); m.rbox((.6, .3, .4), (0, .52, 0), "overall", .12)
    for x in (-.17, .17):
        m.rbox((.07, .34, .4), (x, .9, 0), "overall", .03)
    m.rbox((.2, .13, .04), (0, .68, .21), "blazer", .02)
    m.ball((.36, .22, .35), (0, 1.48, -.02), "cap_o", seg=18); m.rbox((.44, .05, .28), (0, 1.43, .3), "cap_o", .03)
    m.rbox((.24, .07, .06), (0, 1.215, .31), "hair_br", .03)
    w = Mesh(); w.rbox((.07, .5, .05), (0, 0, 0), "steel", .02); w.rbox((.2, .14, .05), (0, .28, 0), "steel", .03); w.rbox((.08, .12, .07), (0, .33, 0), "tee_w", .01)
    m.add(w, (.44, .55, .1), rz=-.2)
    return m

def noa(pose="idle"):
    m = person("jacket", "jean", "hair_rd", "skin", "long", pose)
    m.rbox((.05, .5, .03), (0, .73, .185), "white", .01); m.rbox((.57, .06, .38), (0, .62, 0), "yellow", .02)
    m.ball((.36, .22, .35), (0, 1.48, -.02), "jacket", seg=18); m.rbox((.44, .05, .28), (0, 1.43, .3), "jacket", .03)
    if pose == "idle":
        m.add(box(), (0, .5, .36), s=.5)
    return m

def julio(pose="idle"):
    m = person("tee_g", "khaki", "hair_gr", "skin", "beard", pose, True); _glasses(m); return m

def lola(pose="idle"):
    m = person("florist", "jean", "hair_bk", "skin_d", "curly", pose, True)
    for a in range(5):
        t = a * 2 * math.pi / 5
        m.ball((.05, .05, .03), (.24 + .06 * math.cos(t), 1.6 + .06 * math.sin(t), .2), "sunf", seg=8, rings=6)
    m.ball((.04, .04, .04), (.24, 1.6, .22), "sunf_d", seg=8, rings=6)
    return m

def nico(pose="idle"):
    m = person("hoodie", "pants", "hair_bl", "skin_m", "short", pose)
    m.ball((.2, .1, .14), (0, 1.0, .1), "hoodie", seg=12)
    h = Mesh(); ring(h, .36, .03, (0, 0, 0), "dark", seg=18, sides=6)
    m.add(h, (0, 1.34, -.02), rx=math.pi / 2)
    for x in (-.35, .35):
        m.ball((.07, .11, .11), (x, 1.3, .0), "red", seg=10)
    return m

for nm, f in {"carmen": carmen, "paco": paco, "noa": noa, "julio": julio, "lola": lola, "nico": nico}.items():
    MODELS["c_" + nm] = f
    MODELS["c_%s_cheer" % nm] = lambda f=f: f("cheer")

# Flores sueltas: tallo de 1 de alto y la corola arriba
def _stem(m, h=.8, leaves=2):
    cyl(m, .025, h, (0, 0, 0), "stem", seg=8)
    for k in range(leaves):
        l = Mesh(); l.ball((.13, .02, .055), (.12, 0, 0), "leaf", seg=8, rings=6)
        m.add(l, (0, .25 + k * .2, 0), ry=k * 2.6 + .4, rz=.5)

def flower(kind, leaves=2):
    m = Mesh(); _stem(m, leaves=leaves); y = .84
    if kind == "rosa":
        m.ball((.15, .13, .15), (0, y, 0), "rose", seg=14)
        for k in range(5):
            t = k * 2 * math.pi / 5; m.ball((.09, .1, .05), (math.cos(t) * .11, y + .01, math.sin(t) * .11), "rose_d" if k % 2 else "rose", seg=8, rings=6)
        m.ball((.07, .05, .07), (0, y + .12, 0), "rose_d", seg=8, rings=6)
    elif kind in ("tulipan", "tulipan_v"):
        c = "tulip" if kind == "tulipan" else "tulip_v"
        m.lathe([(0, 0), (.1, .02), (.14, .12), (.11, .26), (.06, .25), (0, .12)], (0, y - .06, 0), c, 14)
        for k in range(3):
            t = k * 2 * math.pi / 3; m.ball((.07, .13, .05), (math.cos(t) * .08, y + .1, math.sin(t) * .08), c, seg=8, rings=6)
    elif kind in ("girasol", "margarita"):
        big = kind == "girasol"; n = 12 if big else 9; r = .2 if big else .14
        d = Mesh()
        for k in range(n):
            t = k * 2 * math.pi / n; p2 = Mesh(); p2.ball((.09 if big else .07, .02, .045), (r, 0, 0), "sunf" if big else "petal", seg=8, rings=5)
            d.add(p2, (0, 0, 0), ry=t)
        d.ball((.14 if big else .07, .05, .14 if big else .07), (0, .02, 0), "sunf_d" if big else "sunf", seg=12)
        m.add(d, (0, y + .04, .03), rx=.5)
    elif kind == "lavanda":
        for k in range(7):
            m.ball((.05 - k * .004,) * 3, (0, .55 + k * .07, 0), "lav", seg=8, rings=5)
    elif kind == "orquidea":
        for k in range(3):
            yy = .55 + k * .16; xx = .07 * (k % 2 * 2 - 1)
            for j in range(5):
                t = j * 2 * math.pi / 5 + .3; m.ball((.065, .05, .025), (xx + math.cos(t) * .07, yy + math.sin(t) * .07, .05), "orq", seg=8, rings=5)
            m.ball((.03, .03, .03), (xx, yy, .08), "yellow", seg=6, rings=5)
    return m

FLOWERS = ["rosa", "tulipan", "tulipan_v", "girasol", "margarita", "lavanda", "orquidea"]
for f in FLOWERS:
    MODELS["fl_" + f] = lambda f=f: flower(f)

def pot_empty():
    m = Mesh()
    m.lathe([(0, 0), (.2, 0), (.27, .3), (.31, .3), (.31, .38), (.26, .38), (.26, .34), (0, .34)], color="clay", seg=20)
    cyl(m, .255, .05, (0, .31, 0), "soil", seg=18)
    return m

def potted(kind, n=3):
    m = pot_empty()
    for k in range(n):
        t = k * 2 * math.pi / n + .4; r = .1 if n > 1 else 0
        m.add(flower(kind), (math.cos(t) * r, .33, math.sin(t) * r), rx=.2 * math.sin(t), rz=-.2 * math.cos(t), s=.95 if n < 5 else .8)
    return m

def bouquet(kinds, wrap="wrap"):
    m = Mesh(); n = len(kinds)
    for k, f in enumerate(kinds):
        t = k * 2.4; a = .1 + .16 * math.sqrt(k); r = -math.sin(a) * .39
        m.add(flower(f, 0), (math.cos(t) * r, -.12, math.sin(t) * r), rx=a * math.sin(t), rz=-a * math.cos(t), s=1.12)
    for k in range(9):
        t = k * 2 * math.pi / 9; l = Mesh(); l.ball((.13, .02, .08), (0, 0, 0), "leaf_d" if k % 2 else "leaf", seg=8, rings=5)
        m.add(l, (math.cos(t) * .36, .7, math.sin(t) * .36), ry=-t, rz=.15)
    m.lathe([(.06, 0), (.1, .3), (.4, .72), (.37, .72), (.07, .3), (.03, 0)], color=wrap, seg=14)
    ring(m, .1, .03, (0, .27, 0), "ribbon", seg=12, sides=6)
    for x in (-.1, .1):
        m.ball((.09, .05, .03), (x, .29, .12), "ribbon", seg=8, rings=5)
    return m

def centro():
    m = Mesh(); m.lathe([(0, 0), (.34, 0), (.42, .22), (.38, .22), (0, .16)], color="wrap_k", seg=20)
    for k in range(11):
        t = k * 2.4; r = .1 * math.sqrt(k)
        m.add(flower(["rosa", "margarita", "orquidea", "tulipan"][k % 4]), (math.cos(t) * r, .02, math.sin(t) * r), rx=1.5 * r * math.sin(t), rz=-1.5 * r * math.cos(t), s=.7 - r * .3)
    return m

def cactus():
    m = pot_empty(); m.ball((.15, .3, .15), (0, .58, 0), "cactus", seg=12); m.ball((.08, .15, .08), (.19, .6, 0), "cactus", seg=10); m.ball((.06, .06, .06), (0, .9, 0), "orq", seg=8, rings=6)
    return m

def bonsai():
    m = Mesh(); m.rbox((.8, .16, .5), (0, .1, 0), "blazer", .05); m.rbox((.7, .05, .42), (0, .18, 0), "soil", .02)
    t = Mesh(); cyl(t, .06, .5, (0, 0, 0), "bread_d", seg=8); m.add(t, (0, .16, 0), rz=.35); 
    for e in ((-.2, .66, 0, .26), (.12, .62, .05, .2), (-.02, .84, -.02, .22)):
        m.ball((e[3], e[3] * .55, e[3] * .9), e[:3], "leaf_d", seg=12)
    return m

def sprout(n):
    m = Mesh()
    for k in range(2 + n):
        l = Mesh(); l.ball((.08 + n * .03, .02, .05), (.08 + n * .03, 0, 0), "leaf", seg=8, rings=5); m.add(l, (0, .06 + k * .07, 0), ry=k * 2.2, rz=.6)
    cyl(m, .02, .12 + n * .1, (0, 0, 0), "stem", seg=6)
    return m

def watering():
    m = Mesh(); m.lathe([(0, 0), (.24, 0), (.24, .4), (.2, .42), (0, .4)], color="tin", seg=18)
    s2 = Mesh(); cyl(s2, .045, .5, (0, 0, 0), "tin_d", seg=8); m.add(s2, (.18, .12, 0), rz=-.9)
    r2 = Mesh(); r2.lathe([(0, 0), (.04, 0), (.11, .07), (0, .07)], color="tin_d", seg=12); m.add(r2, (.56, .42, 0), rz=-.9)
    h = Mesh(); ring(h, .17, .028, (0, 0, 0), "tin_d", seg=14, sides=6); m.add(h, (-.22, .28, 0), rx=math.pi / 2)
    return m

MODELS.update({"pot_empty": pot_empty, "p_lavanda": lambda: potted("lavanda", 5), "p_cactus": cactus, "p_bonsai": bonsai, "p_orquidea": lambda: potted("orquidea", 2),
               "p_rosas": lambda: bouquet(["rosa"] * 9), "p_tulipanes": lambda: bouquet(["tulipan", "tulipan_v"] * 5), "p_girasoles": lambda: bouquet(["girasol"] * 7, "wrap_k"),
               "p_margaritas": lambda: bouquet(["margarita"] * 11, "tin"), "p_novia": lambda: bouquet(["rosa", "margarita", "margarita", "rosa", "margarita", "tulipan_v", "margarita", "rosa", "margarita", "margarita", "tulipan_v"], "white"),
               "p_centro": centro, "sprout_1": lambda: sprout(0), "sprout_2": lambda: sprout(2), "watering": watering})
for f in ("rosa", "tulipan", "girasol", "margarita"):
    MODELS["pot_" + f] = lambda f=f: potted(f)

# Panadería y food truck
def bun_top():
    m = Mesh(); m.lathe([(0, 0), (.42, 0), (.46, .08), (.4, .24), (.2, .34), (0, .36)], color="bun", seg=24)
    for k in range(16):
        t = k * 2.4; r = .07 * math.sqrt(k); y = .37 - r * r * 1.1; m.ball((.03, .014, .018), (math.cos(t) * r, y, math.sin(t) * r), "bun_l", seg=6, rings=4)
    return m

def disc(r, h, c, wavy=False):
    m = Mesh()
    if wavy:
        for k in range(14):
            t = k * 2 * math.pi / 14; m.ball((.13, .035, .11), (math.cos(t) * r * .82, .04 + .025 * (k % 2), math.sin(t) * r * .82), c, seg=8, rings=5)
    m.lathe([(0, 0), (r, 0), (r + .02, h / 2), (r, h), (0, h)], color=c, seg=22)
    return m

def cheese():
    m = Mesh(); m.rbox((.8, .04, .8), (0, .02, 0), "cheese", .01)
    for x, z in ((-.38, -.38), (.38, .38), (.38, -.38), (-.38, .38)):
        m.ball((.07, .06, .07), (x, -.01, z), "cheese", seg=8, rings=5)
    return m

def fries():
    m = Mesh(); m.rbox((.4, .34, .2), (0, .17, 0), "red", .04)
    for k in range(9):
        m.rbox((.05, .4, .05), (-.16 + (k % 5) * .08, .38 + .04 * (k % 3), -.04 + .08 * (k // 5)), "cheese", .01, rz=.08 * ((k % 3) - 1))
    return m

def loaf():
    m = Mesh(); m.ball((.52, .24, .3), (0, .2, 0), "bread", seg=18)
    for x in (-.24, 0, .24):
        c = Mesh(); c.rbox((.06, .03, .36), (0, 0, 0), "crumb", .012); m.add(c, (x, .42 - abs(x) * .16, 0), ry=.4)
    return m

def croissant():
    m = Mesh()
    for k in range(7):
        t = -1.15 + k * 2.3 / 6; r = .17 - abs(k - 3) * .032
        m.ball((r * .8, r, r), (math.sin(t) * .36, .15, .2 - math.cos(t) * .3), "bun" if k % 2 else "bread", seg=10)
    return m

def baguette():
    m = Mesh(); m.ball((.16, .12, .7), (0, .12, 0), "bread", seg=14)
    for z in (-.4, -.15, .1, .35):
        c = Mesh(); c.rbox((.2, .02, .06), (0, 0, 0), "crumb", .008); m.add(c, (0, .235, z), ry=.5)
    return m

MODELS.update({"bun_top": bun_top, "bun_bottom": lambda: disc(.43, .12, "bun"), "patty": lambda: disc(.44, .13, "patty"), "patty_raw": lambda: disc(.42, .12, "pink"), "cheese": cheese, "lettuce": lambda: disc(.4, .05, "lettuce", True),
               "tomato": lambda: disc(.36, .06, "tomato"), "fries": fries, "loaf": loaf, "croissant": croissant, "baguette": baguette, "dough_ball": lambda: (lambda m: (m.ball((.4, .26, .4), (0, .22, 0), "crumb", seg=18), m)[1])(Mesh())})

# Decoración de temporada
def xmas_tree():
    m = Mesh(); cyl(m, .12, .5, (0, 0, 0), "wood_d", seg=8)
    for k in range(4):
        y = .35 + k * .45; r = .85 - k * .19; m.lathe([(0, 0), (r, 0), (r * .45, .5), (0, .62)], (0, y, 0), "pine" if k % 2 else "pine_l", 14)
        for j in range(5):
            t = j * 2 * math.pi / 5 + k; m.ball((.07,) * 3, (math.cos(t) * r * .92, y + .05, math.sin(t) * r * .92), ["red", "gold", "tin"][(j + k) % 3], seg=8, rings=6)
    m.ball((.14, .14, .06), (0, 2.38, 0), "gold", seg=10)
    return m

def snowman():
    m = Mesh(); m.ball((.42, .38, .42), (0, .36, 0), "snow", seg=16); m.ball((.3, .28, .3), (0, .9, 0), "snow", seg=14); m.ball((.22, .21, .22), (0, 1.32, 0), "snow", seg=14)
    ring(m, .2, .06, (0, 1.14, 0), "red", seg=14, sides=6); eyes(m, 1.38, .19, .08, .03)
    n = Mesh(); n.lathe([(0, 0), (.04, 0), (0, .2)], color="carrot", seg=8); m.add(n, (0, 1.31, .2), rx=math.pi / 2)
    cyl(m, .24, .03, (0, 1.48, 0), "dark", seg=14); cyl(m, .16, .24, (0, 1.5, 0), "dark", seg=14)
    return m

def pumpkin():
    m = Mesh()
    for k in range(8):
        t = k * 2 * math.pi / 8; m.ball((.2, .3, .2), (math.cos(t) * .2, .3, math.sin(t) * .2), "pump" if k % 2 else "pump_d", seg=10)
    cyl(m, .05, .18, (0, .54, 0), "stem", seg=6)
    for x in (-.14, .14):
        m.rbox((.1, .1, .04), (x, .38, .39), "cheese", .02)
    m.rbox((.3, .07, .04), (0, .2, .39), "cheese", .02)
    return m

def heart_arch():
    m = Mesh(); n = 34
    for k in range(n):
        t = 2 * math.pi * k / n; x = .075 * 16 * math.sin(t) ** 3; y = .075 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
        m.ball((.17,) * 3, (x, y + 1.4, .05 * (k % 2)), ["rose", "ribbon", "petal"][k % 3], seg=8, rings=6)
    return m

MODELS.update({"xmas_tree": xmas_tree, "snowman": snowman, "pumpkin": pumpkin, "heart_arch": heart_arch})

def dog():
    m = Mesh(); m.rbox((.24, .26, .52), (0, .34, 0), "wood", .1); m.ball((.17, .16, .17), (0, .56, .3), "wood", seg=12); m.rbox((.13, .1, .16), (0, .5, .46), "crumb", .04)
    m.ball((.03, .03, .03), (0, .54, .55), "dark", seg=6, rings=5); eyes(m, .6, .43, .07, .025)
    for x in (-.14, .14):
        m.ball((.05, .12, .08), (x, .56, .26), "bread_d", seg=8)
    for x in (-.08, .08):
        for z in (-.18, .18):
            m.rbox((.08, .24, .08), (x, .12, z), "wood", .03)
    m.rbox((.06, .22, .06), (0, .5, -.3), "wood", .02, rx=.5) if False else m.ball((.04, .13, .04), (0, .52, -.27), "wood", seg=6)
    return m
MODELS["dog"] = dog

def burger():
    m = Mesh(); y = 0
    for f, h in ((lambda: disc(.43, .12, "bun"), .11), (lambda: disc(.4, .05, "lettuce", True), .07), (lambda: disc(.44, .13, "patty"), .12), (cheese, .05), (lambda: disc(.36, .06, "tomato"), .06), (bun_top, 0)):
        m.add(f(), (0, y, 0)); y += h
    return m
def cake():
    m = Mesh(); m.lathe([(0, 0), (.46, 0), (.46, .3), (0, .3)], color="bun_l", seg=26); m.lathe([(.47, .12), (.47, .18)], color="rose", seg=26)
    m.lathe([(0, .3), (.48, .3), (.48, .38), (0, .4)], color="ribbon", seg=26)
    for k in range(8):
        t = k * math.pi / 4; m.ball((.07, .06, .07), (math.cos(t) * .36, .42, math.sin(t) * .36), "white", seg=8, rings=5)
    m.ball((.09, .08, .09), (0, .46, 0), "rose", seg=10)
    return m
MODELS.update({"burger": burger, "cake": cake, "trophy": lambda: (lambda m: (m.lathe([(0, 0), (.22, 0), (.2, .08), (.05, .12), (.05, .3), (.2, .4), (.28, .72), (.24, .72), (0, .5)], color="gold", seg=20), m)[1])(Mesh())})

# Las plantas y los ramos, al tamaño de los demás productos
def small(f, k):
    def g2():
        m = Mesh(); m.add(f(), (0, 0, 0), s=k); return m
    return g2
for nm in ("pot_rosa", "pot_tulipan", "pot_girasol", "pot_margarita", "p_rosas", "p_tulipanes", "p_girasoles", "p_margaritas", "p_novia", "p_centro", "p_lavanda", "p_orquidea", "p_cactus"):
    MODELS[nm] = small(MODELS[nm], .66)

# ---------------- productos de Limpieza, Papelería, Textil, Química, Metalurgia, Electrónica y Alta tecnología (v0.25) ----------------
PALETTE.update({"lilac": "#9a6bf0", "lilac_d": "#6d43c0", "sky": "#4ac8ff", "sky_d": "#2796c9", "mint": "#7fe0c8", "mint_d": "#4fb89d", "denim": "#3f63b8", "denim_d": "#2c4788",
    "copper": "#e08a3c", "copper_d": "#a85c1f", "coat": "#c25b32", "coat_d": "#8a3a1c", "navy": "#1d2b5e", "solar": "#2447a8", "solar_l": "#5d86e8", "amber": "#ffb02e", "amber_d": "#c97a12", "lime": "#a6e23c", "alu": "#b8c2d6", "alu_d": "#8390a8", "soap": "#ff9fc6", "soap_d": "#d66a98", "ink_v": "#8b5fd6", "led": "#ffe27a"})

def pod(body, cap, label="white", w=.23, h=.5, handle=False, neck=.1):
    m = Mesh(); m.rbox((w * 2, h, .3), (0, h / 2, 0), body, .09); m.rbox((w * 2 - .08, h * .44, .02), (0, h * .46, .152), label, .02)
    m.rbox((w * 1.1, .05, .18), (0, h + .02, 0), body, .02); cyl(m, neck, .15, (0, h + .03, 0), cap, seg=12)
    if handle:
        ring(m, .13, .045, (w + .03, h * .62, 0), body, seg=14, sides=8) if False else (m.rbox((.05, .3, .1), (w + .09, h * .6, 0), body, .02), m.rbox((.12, .05, .1), (w + .04, h * .74, 0), body, .02), m.rbox((.12, .05, .1), (w + .04, h * .46, 0), body, .02))
    return m
def p_detergente():
    m = pod("blue", "white", "white", .24, .56, True); m.ball((.07, .07, .02), (-.04, .27, .165), "sky", seg=10); m.ball((.045, .045, .02), (.08, .33, .165), "sky", seg=8); return m
def p_jabon():
    m = Mesh(); m.rbox((.62, .24, .4), (0, .12, 0), "soap", .1); m.rbox((.4, .03, .22), (0, .245, 0), "soap_d", .015); m.rbox((.34, .03, .16), (0, .252, 0), "soap", .015)
    for a in ((-.26, .34, .1, .09), (.22, .32, -.1, .07), (-.12, .33, -.14, .05)): m.ball((a[3],) * 3, a[:3], "white", seg=10)
    return m
def p_lavavajillas():
    m = Mesh(); m.lathe([(0, 0), (.17, 0), (.19, .1), (.14, .32), (.18, .5), (.08, .62), (0, .62)], color="green", seg=18); cyl(m, .07, .1, (0, .6, 0), "white", seg=10); cyl(m, .03, .1, (0, .69, 0), "white", seg=8); m.rbox((.2, .16, .02), (0, .2, .165), "led", .01); return m
def p_lejia():
    m = pod("yellow", "blue", "white", .25, .58, True); m.rbox((.24, .06, .02), (0, .3, .165), "red", .01); return m
def p_suavizante():
    m = pod("lilac", "white", "ribbon", .21, .56); m.ball((.07, .07, .02), (0, .27, .165), "white", seg=10); return m
def p_champu():
    m = Mesh(); m.lathe([(0, 0), (.2, 0), (.22, .05), (.22, .46), (.14, .56), (0, .56)], color="orange", seg=20); m.rbox((.26, .2, .02), (0, .26, .215), "white", .01); cyl(m, .06, .1, (0, .55, 0), "white", seg=10); cyl(m, .025, .1, (0, .64, 0), "white", seg=8); m.rbox((.24, .05, .08), (.06, .74, 0), "white", .02); return m
def p_pastillas():
    m = Mesh(); m.rbox((.6, .5, .32), (0, .25, 0), "sky", .03); m.rbox((.46, .3, .02), (0, .24, .165), "white", .01)
    for x in (-.11, .11): m.rbox((.16, .16, .04), (x, .24, .18), "blue", .03); m.ball((.05, .05, .03), (x, .24, .205), "red", seg=8)
    return m
def p_ambientador():
    m = Mesh(); cyl(m, .18, .5, color="rose" if "rose" in PALETTE else "pink", seg=18); m.lathe([(.185, .12), (.185, .36)], color="white", seg=18); m.lathe([(0, .5), (.17, .5), (.12, .58), (0, .58)], color="silver", seg=18); cyl(m, .1, .16, (0, .58, 0), "white", seg=14); m.ball((.06, .06, .02), (0, .24, .185), "green", seg=8); return m
def _book(col, d, w=.5, h=.66, t=.12, spiral=False):
    m = Mesh(); m.rbox((w, h, t), (0, h / 2, 0), col, .02); m.rbox((w - .03, h - .05, t - .05), (.03, h / 2, 0), "paper", .01); m.rbox((.05, h, t + .01), (-w / 2 + .02, h / 2, 0), d, .02)
    if spiral:
        for k in range(8): ring(m, .05, .014, (-w / 2, .07 + k * h / 8, 0), "silver", seg=10, sides=5)
    return m
def p_cuaderno():
    m = _book("blue", "blue_d", spiral=True); m.rbox((.28, .16, .02), (.02, .46, .062), "white", .01); return m
def p_folios():
    m = Mesh(); m.rbox((.56, .34, .72), (0, .17, 0), "paper", .02); m.rbox((.58, .22, .4), (0, .17, 0), "blue", .02); m.rbox((.3, .02, .22), (0, .29, 0), "white", .01)
    for y in (.05, .3): m.rbox((.57, .01, .725), (0, y, 0), "paper_d", .004)
    return m
def p_lapices():
    m = Mesh(); cyl(m, .22, .4, color="navy", seg=18); m.lathe([(.225, .1), (.225, .2)], color="yellow", seg=18)
    for k, c in enumerate(("yellow", "red", "green", "blue", "orange")):
        t = k * 2 * math.pi / 5; n = Mesh(); cyl(n, .045, .34, color=c, seg=6); n.lathe([(.045, .34), (.012, .42), (0, .43)], color="cream", seg=6); n.ball((.014,) * 3, (0, .43, 0), c, seg=6, rings=4); m.add(n, (math.cos(t) * .1, .3, math.sin(t) * .1), rx=.2 * math.sin(t), rz=-.2 * math.cos(t))
    return m
def p_carpeta():
    m = Mesh(); m.rbox((.54, .68, .2), (0, .34, 0), "red", .03); m.rbox((.5, .62, .14), (.05, .34, 0), "paper", .01); m.rbox((.06, .68, .22), (-.25, .34, 0), "red_d", .02); m.rbox((.24, .12, .02), (0, .48, .105), "white", .01); return m
def p_agenda():
    m = _book("teal", "forest", .44, .58, .14); m.rbox((.05, .6, .16), (.13, .3, 0), "yellow", .01); m.rbox((.18, .18, .02), (-.05, .36, .073), "white", .02); return m
def p_rotuladores():
    m = Mesh(); m.rbox((.62, .1, .3), (0, .05, 0), "white", .03); m.rbox((.62, .3, .06), (0, .2, -.13), "ink_v", .02)
    for k, c in enumerate(("red", "orange", "yellow", "green", "blue", "lilac")): n = Mesh(); cyl(n, .042, .3, color=c, seg=8); cyl(n, .046, .14, (0, .3, 0), "white", seg=8); n.lathe([(.046, .44), (.02, .47), (0, .47)], color=c, seg=8); m.add(n, (-.25 + k * .1, .08, .02))
    return m
def p_libro():
    m = Mesh(); m.add(_book("ink_v", "lilac_d", .56, .7, .12), (0, .0, -.1)); m.add(_book("orange", "coat", .5, .6, .1), (.03, 0, .06)); m.ball((.09, .09, .02), (.04, .36, .115), "yellow", seg=12); return m
def p_tarjetas():
    m = Mesh(); m.rbox((.5, .6, .03), (.05, .34, -.08), "sky", .02, rz=-.18); m.rbox((.5, .6, .03), (0, .32, 0), "white", .02, rz=.06)
    for x in (-.055, .055): m.ball((.08, .08, .03), (x, .38, .02), "red", seg=12)
    m.lathe([(0, -.13), (.115, .0), (0, .03)], (0, .33, .02), "red", seg=4) ; return m
def _tee(col, d, sleeves=.2, neck="white"):
    m = Mesh(); m.rbox((.46, .56, .16), (0, .3, 0), col, .05)
    for s in (-1, 1): m.rbox((.24, sleeves, .15), (s * .28, .5 - sleeves * .18, 0), col, .05, rz=s * -.55)
    m.ball((.12, .05, .09), (0, .585, .0), neck, seg=12); m.rbox((.47, .04, .17), (0, .05, 0), d, .02); return m
def p_camiseta():
    m = _tee("sky", "sky_d"); m.ball((.1, .1, .02), (0, .33, .085), "yellow", seg=5); return m
def p_gorra():
    m = Mesh(); m.lathe([(0, .02), (.3, .02), (.3, .12), (.24, .28), (.1, .37), (0, .38)], color="red", seg=20); m.rbox((.46, .05, .36), (0, .05, .3), "red_d", .025); m.ball((.04, .03, .04), (0, .385, 0), "red_d", seg=8); m.ball((.09, .09, .03), (0, .2, .27), "white", seg=12); return m
def p_toalla():
    m = Mesh()
    for k, c in enumerate(("mint", "ribbon", "white")):
        n = Mesh(); cyl(n, .16, .56, (0, 0, -.28), c, axis="z", seg=16); cyl(n, .09, .57, (0, 0, -.285), "mint_d" if k == 0 else "paper_d", axis="z", seg=12); m.add(n, ((-.17, .16, 0), (.17, .16, 0), (0, .44, 0))[k])
    return m
def p_vaquero():
    m = Mesh(); m.rbox((.56, .12, .5), (0, .06, 0), "denim_d", .05); m.rbox((.54, .12, .48), (0, .17, 0), "denim", .05); m.rbox((.5, .1, .44), (0, .27, 0), "denim", .04); m.rbox((.16, .02, .16), (.12, .325, .08), "denim_d", .01); m.rbox((.1, .02, .06), (-.12, .325, .14), "coat", .01); m.ball((.025, .015, .025), (0, .325, .2), "gold", seg=8); return m
def p_calcetines():
    m = Mesh()
    for x, c in ((-.14, "orange"), (.14, "sky")): m.rbox((.2, .46, .18), (x, .36, -.06), c, .07); m.rbox((.2, .2, .4), (x, .1, .08), c, .09); m.rbox((.215, .09, .195), (x, .55, -.06), "white", .03); m.rbox((.205, .05, .185), (x, .42, -.06), "white", .01)
    return m
def p_sudadera():
    m = _tee("ink_v", "lilac_d", .44, "lilac_d"); m.ball((.19, .12, .1), (0, .62, -.04), "ink_v", seg=12); m.rbox((.28, .15, .03), (0, .18, .085), "lilac_d", .02)
    for x in (-.05, .05): cyl(m, .012, .16, (x, .4, .09), "white", seg=5)
    return m
def p_abrigo():
    m = Mesh(); m.rbox((.5, .66, .2), (0, .34, 0), "coat", .06)
    for s in (-1, 1): m.rbox((.16, .54, .17), (s * .3, .36, 0), "coat", .06, rz=s * -.16); m.rbox((.13, .2, .03), (s * .08, .56, .105), "cream2", .02, rz=s * .4)
    m.rbox((.02, .5, .02), (0, .28, .105), "coat_d", .005)
    for y in (.18, .32, .46): m.ball((.028, .028, .02), (.05, y, .11), "gold", seg=8)
    return m
def p_mochila():
    m = Mesh(); m.rbox((.5, .6, .28), (0, .31, 0), "green", .12); m.rbox((.36, .24, .12), (0, .2, .17), "green_d", .05); m.rbox((.3, .02, .01), (0, .27, .235), "yellow", .005); m.rbox((.44, .03, .29), (0, .47, 0), "green_d", .01); ring(m, .07, .022, (0, .63, 0), "green_d", seg=12, sides=6)
    return m
def p_botella():
    m = Mesh(); m.lathe([(0, 0), (.18, 0), (.2, .05), (.2, .2), (.17, .26), (.2, .32), (.2, .5), (.08, .64), (.08, .7), (0, .7)], color="glassb_l", seg=20); m.lathe([(.206, .33), (.206, .48)], color="blue", seg=20); cyl(m, .09, .09, (0, .69, 0), "blue", seg=12); return m
def p_bolsa():
    m = Mesh(); m.rbox((.52, .54, .24), (0, .27, 0), "green", .05); m.rbox((.3, .2, .02), (0, .27, .125), "white", .01)
    for z in (-.08, .08): n = Mesh(); ring(n, .12, .025, (0, 0, 0), "green_d", seg=16, sides=6); m.add(n, (0, .56, z), rx=math.pi / 2)
    return m
def p_pintura():
    m = Mesh(); m.lathe([(0, 0), (.25, 0), (.28, .46), (0, .46)], color="silver", seg=22); m.lathe([(.258, .1), (.274, .36)], color="red", seg=22); m.lathe([(.28, .46), (.3, .48), (.28, .5), (.2, .48), (0, .48)], color="red", seg=22); m.ball((.05, .1, .03), (.1, .42, .27), "red", seg=8); return m
def p_resina():
    m = Mesh(); cyl(m, .23, .4, color="amber", seg=20); m.lathe([(.235, .1), (.235, .3)], color="white", seg=20); cyl(m, .25, .12, (0, .4, 0), "slate", seg=20); m.ball((.07, .09, .02), (0, .19, .235), "amber_d", seg=6); return m
def p_pegamento():
    m = Mesh(); m.lathe([(0, 0), (.16, 0), (.17, .04), (.16, .4), (.06, .5), (0, .5)], color="yellow", seg=18); m.rbox((.22, .2, .02), (0, .2, .155), "white", .01); m.lathe([(0, .48), (.07, .48), (.02, .7), (0, .7)], color="red", seg=12); return m
def p_abono():
    m = Mesh(); m.rbox((.5, .58, .28), (0, .3, 0), "kraft_l", .1); m.rbox((.42, .06, .18), (0, .6, 0), "kraft_d", .03); m.rbox((.3, .28, .02), (0, .3, .142), "forest", .02); m.ball((.04, .08, .02), (-.04, .33, .155), "lime", seg=8); m.ball((.04, .08, .02), (.05, .3, .155), "lime", seg=8); return m
def p_fibra():
    m = Mesh()
    for y in (0, .5): cyl(m, .27, .06, (0, y, 0), "alu", seg=22)
    cyl(m, .2, .46, (0, .05, 0), "black", seg=22)
    for k in range(6): m.lathe([(.202, .09 + k * .07), (.21, .105 + k * .07), (.202, .12 + k * .07)], color="slate", seg=22)
    return m
def p_espuma():
    m = Mesh()
    for k, c in enumerate(("pink", "yellow", "sky")): m.rbox((.6 - k * .06, .17, .44 - k * .04), (0, .085 + k * .18, 0), c, .05)
    return m
def p_tornillos():
    m = Mesh()
    for at, rz, s in (((-.14, 0, .06), 0, 1.0), ((.14, .0, -.04), 0, .82)):
        n = Mesh(); n.lathe([(0, 0), (.04, .0), (.075, .08), (.075, .46), (0, .46)], color="alu", seg=12); cyl(n, .16, .13, (0, .45, 0), "steel", seg=6)
        for k in range(6): n.lathe([(.07, .08 + k * .055), (.092, .1 + k * .055), (.07, .122 + k * .055)], color="alu_d", seg=12)
        m.add(n, at, rz=rz, s=s)
    return m
def p_chapa():
    m = Mesh()
    for k in range(5): m.rbox((.66, .05, .56), (.012 * (-1) ** k, .03 + k * .065, .01 * (-1) ** (k + 1)), "alu" if k % 2 else "silver", .01)
    for x in (-.18, .18): m.rbox((.05, .36, .58), (x, .17, 0), "blue", .01)
    return m
def p_tubo():
    m = Mesh()
    for x, y in ((-.18, .12), (.06, .12), (.3, .12), (-.06, .33), (.18, .33), (.06, .54)):
        n = Mesh(); n.lathe([(.07, -.36), (.115, -.36), (.115, .36), (.07, .36)], color="copper", seg=14, axis="z"); cyl(n, .07, .7, (0, 0, -.35), "copper_d", axis="z", seg=12); m.add(n, (x - .06, y, 0))
    return m
def p_cable():
    m = Mesh()
    for y in (0, .42): cyl(m, .3, .06, (0, y, 0), "wood", seg=22)
    cyl(m, .13, .4, (0, .04, 0), "wood_d", seg=14)
    for k in range(5): ring(m, .19, .04, (0, .1 + k * .07, 0), "copper", seg=22, sides=8)
    return m
def p_lata():
    m = Mesh(); m.lathe([(0, 0), (.15, 0), (.19, .05), (.19, .52), (.15, .58), (0, .56)], color="alu", seg=20); m.lathe([(.193, .08), (.193, .49)], color="red", seg=20); m.lathe([(.196, .22), (.196, .32)], color="white", seg=20); m.rbox((.1, .02, .05), (0, .575, .02), "steel", .008); return m
def p_herramientas():
    m = Mesh(); m.rbox((.66, .3, .34), (0, .15, 0), "yellow", .04); m.rbox((.67, .07, .35), (0, .3, 0), "slate", .03); m.rbox((.3, .05, .07), (0, .47, 0), "slate", .02)
    for x in (-.14, .14): m.rbox((.05, .14, .07), (x, .4, 0), "slate", .02)
    m.rbox((.09, .1, .03), (0, .25, .175), "silver", .01); return m
def p_viga():
    m = Mesh()
    for y in (.05, .43): m.rbox((.34, .08, .74), (0, y, 0), "coat", .015)
    m.rbox((.08, .34, .74), (0, .24, 0), "coat_d", .01)
    for z in (-.22, .0, .22): m.ball((.05, .04, .04), (.0, .24, z), "coat", seg=8)
    return m
def p_engranaje():
    m = Mesh(); m.add(gear(), (0, .05, 0)); return m
def p_placa():
    m = Mesh(); m.rbox((.68, .05, .56), (0, .05, 0), "pcb", .02); m.rbox((.2, .06, .2), (-.04, .1, .02), "black", .01)
    for x, z, c in ((.22, .16, "blue"), (.22, -.14, "red"), (-.24, -.16, "orange")): cyl(m, .06, .16, (x, .07, z), c, seg=12)
    for k in range(5): m.rbox((.03, .02, .1), (-.24 + k * .06, .085, .2), "gold", .005)
    return m
def p_bateria():
    m = Mesh()
    for x, c in ((-.15, "orange"), (.15, "green")): cyl(m, .13, .46, (x, 0, 0), "black", seg=16); m.lathe([(.133, .2), (.133, .46)], (x, 0, 0), c, seg=16); cyl(m, .05, .06, (x, .46, 0), "silver", seg=10)
    return m
def p_sensor():
    m = Mesh(); m.rbox((.44, .3, .3), (0, .15, 0), "white", .06); m.ball((.13, .13, .08), (0, .17, .14), "navy", seg=16); m.ball((.07, .07, .05), (0, .17, .2), "sky", seg=12); cyl(m, .02, .2, (.14, .29, 0), "slate", seg=6); m.ball((.04,) * 3, (.14, .5, 0), "red", seg=8); return m
def p_altavoz():
    m = Mesh(); m.rbox((.42, .66, .34), (0, .33, 0), "slate", .05)
    for y, r in ((.21, .15), (.5, .08)): n = Mesh(); n.lathe([(0, 0), (r, 0), (r, .03), (r * .8, .04), (r * .3, .015), (0, .02)], color="silver", seg=18, axis="z"); m.add(n, (0, y, .165)); m.ball((r * .35, r * .35, .03), (0, y, .19), "orange", seg=10)
    return m
def p_led():
    m = Mesh(); cyl(m, .11, .2, color="alu", seg=14)
    for k in range(3): ring(m, .11, .018, (0, .05 + k * .055, 0), "alu_d", seg=14, sides=5)
    m.lathe([(0, .2), (.13, .2), (.24, .42), (.22, .56), (.12, .66), (0, .68)], color="led", seg=20); return m
def p_mando():
    m = Mesh(); m.rbox((.6, .16, .32), (0, .16, 0), "ink_v", .08)
    for s in (-1, 1): m.ball((.13, .1, .2), (s * .24, .12, .12), "ink_v", seg=12)
    for x, z in ((-.13, .02), (.13, .06)): cyl(m, .05, .09, (x, .22, z), "navy", seg=10)
    for x, z, c in ((.2, -.06, "red"), (.27, .0, "yellow"), (.2, .0, "green")): m.ball((.03, .02, .03), (x, .245, z), c, seg=8)
    m.rbox((.1, .02, .03), (-.22, .245, -.04), "white", .005); m.rbox((.03, .02, .1), (-.22, .246, -.04), "white", .005); return m
def p_chip():
    m = Mesh(); m.rbox((.5, .1, .5), (0, .1, 0), "navy", .02); m.rbox((.28, .02, .28), (0, .155, 0), "sky", .01)
    for k in range(5):
        for s in (-1, 1): m.rbox((.1, .04, .05), (s * .29, .07, -.2 + k * .1), "gold", .008); m.rbox((.05, .04, .1), (-.2 + k * .1, .07, s * .29), "gold", .008)
    return m
def p_pantalla():
    m = Mesh(); m.rbox((.72, .46, .06), (0, .4, 0), "black", .03); m.rbox((.64, .38, .02), (0, .4, .032), "sky", .01); m.rbox((.2, .1, .01), (-.16, .47, .045), "white", .004); m.rbox((.08, .16, .05), (0, .12, 0), "steel", .01); m.rbox((.34, .04, .2), (0, .02, 0), "steel", .015); return m
def p_movil():
    m = Mesh(); n = Mesh(); n.rbox((.36, .68, .06), (0, .34, 0), "navy", .05); n.rbox((.31, .6, .02), (0, .34, .031), "sky", .02)
    for k, c in enumerate(("red", "yellow", "green", "white", "orange", "lilac")): n.rbox((.07, .07, .012), (-.09 + (k % 3) * .09, .44 - (k // 3) * .1, .045), c, .012)
    m.add(n, (0, .02, 0), rx=-.12); return m
def p_dron():
    m = Mesh(); m.rbox((.26, .13, .34), (0, .2, 0), "white", .05); m.rbox((.16, .05, .2), (0, .28, 0), "orange", .02); m.ball((.05,) * 3, (0, .15, .17), "navy", seg=10)
    for x in (-1, 1):
        for z in (-1, 1): n = Mesh(); n.rbox((.3, .04, .05), (.15, 0, 0), "slate", .015); m.add(n, (x * .1, .2, z * .1), ry=-math.atan2(z, x)); cyl(m, .035, .1, (x * .28, .18, z * .28), "slate", seg=8); cyl(m, .16, .015, (x * .28, .28, z * .28), "orange", seg=16)
    for x in (-.1, .1): m.rbox((.02, .13, .26), (x, .07, 0), "slate", .008)
    return m
def p_aspirador():
    m = Mesh(); m.lathe([(0, .03), (.34, .03), (.36, .07), (.35, .17), (.3, .2), (0, .2)], color="white", seg=26); m.lathe([(0, .2), (.12, .2), (.11, .25), (0, .25)], color="green", seg=18); m.rbox((.3, .06, .06), (0, .11, .32), "slate", .02); m.ball((.03, .015, .03), (.2, .205, .05), "green", seg=8); return m
def p_solar():
    m = Mesh(); n = Mesh(); n.rbox((.7, .04, .54), (0, 0, 0), "alu", .01)
    for i in range(4):
        for k in range(3): n.rbox((.15, .02, .15), (-.25 + i * .167, .022, -.167 + k * .167), "solar" if (i + k) % 2 else "solar_l", .005)
    m.add(n, (0, .3, 0), rx=.5); m.rbox((.05, .3, .05), (0, .13, -.08), "steel", .01); m.rbox((.3, .03, .24), (0, .015, -.04), "steel", .01); return m
def p_reloj():
    m = Mesh(); m.rbox((.18, .72, .05), (0, .36, -.03), "ribbon", .02); m.rbox((.3, .34, .1), (0, .36, 0), "navy", .07); m.rbox((.23, .26, .02), (0, .36, .052), "sky", .03); m.rbox((.02, .1, .01), (0, .4, .066), "white", .003); m.rbox((.08, .02, .01), (.035, .355, .066), "white", .003); cyl(m, .02, .04, (.15, .36, 0), "gold", axis="x", seg=8); return m
def p_gafas():
    m = Mesh(); m.rbox((.6, .3, .26), (0, .22, .06), "ink_v", .1); m.rbox((.5, .2, .03), (0, .22, .19), "navy", .03); n = Mesh(); ring(n, .27, .035, (0, 0, 0), "slate", seg=22, sides=6); m.add(n, (0, .24, -.12)); m.ball((.03, .03, .02), (.18, .3, .205), "sky", seg=8); return m
def p_patinete():
    m = Mesh(); m.rbox((.2, .05, .62), (0, .13, -.02), "teal", .02)
    for z in (-.3, .32): cyl(m, .1, .07, (-.035, .1, z), "black", axis="x", seg=16); cyl(m, .045, .08, (-.04, .1, z), "silver", axis="x", seg=10)
    m.rbox((.05, .66, .05), (0, .46, .3), "slate", .015); m.rbox((.38, .05, .05), (0, .79, .3), "slate", .02)
    for x in (-.17, .17): m.rbox((.09, .065, .065), (x, .79, .3), "red", .02)
    return m
def p_robot():
    m = Mesh(); m.rbox((.36, .32, .24), (0, .34, 0), "red", .06); m.rbox((.34, .24, .24), (0, .64, 0), "white", .08); m.rbox((.26, .12, .02), (0, .64, .12), "navy", .03)
    for x in (-.06, .06): m.ball((.03, .035, .015), (x, .64, .135), "screen", seg=8)
    for s in (-1, 1): m.rbox((.09, .26, .1), (s * .24, .34, 0), "silver", .04); m.rbox((.13, .18, .16), (s * .09, .09, .01), "slate", .04)
    cyl(m, .012, .08, (0, .75, 0), "steel", seg=6); m.ball((.03,) * 3, (0, .85, 0), "yellow", seg=8); m.ball((.05, .05, .02), (0, .36, .125), "yellow", seg=10); return m
MODELS.update({k: v for k, v in list(globals().items()) if k.startswith("p_") and callable(v)})

if __name__ == "__main__":
    g.OUT.mkdir(parents=True, exist_ok=True)
    only = sys.argv[1:]
    tris = {k: f().save(k) for k, f in MODELS.items() if not only or any(k.startswith(o) for o in only)}
    print(len(tris), "modelos; máx", max(tris.items(), key=lambda t: t[1]))
