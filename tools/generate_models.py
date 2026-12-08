"""Genera los modelos GLB low-poly de SORT FACTORY (solo numpy, sin Blender).

Todos usan color por vértice, de modo que Godot los pinta con un único material
compartido (assets/materials/toy.tres). Uso: python3 tools/generate_models.py
"""
import json, math, struct, pathlib
import numpy as np

OUT = pathlib.Path(__file__).resolve().parent.parent / "assets" / "models"

PALETTE = {
    "red": "#ff4b55", "blue": "#2f8cff", "green": "#3fcf5e", "yellow": "#ffc928",
    "white": "#fff8ec", "cream": "#ffe3b3", "dark": "#3b4468", "grey": "#9aa7c7",
    "light": "#cfd8f0", "orange": "#ff8a2a", "wood": "#e09a52", "wood_d": "#b8743a",
    "skin": "#ffc89a", "pink": "#ff8fb3", "teal": "#27c3b6", "leaf": "#52c94a",
    "floor": "#c9d6f5", "floor_d": "#b9c8ee", "glass": "#a8e4ff",
}

def lin(name, shade=1.0):
    h = PALETTE[name].lstrip("#")
    c = np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    c = np.clip(c * shade, 0, 1)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)

class Mesh:
    def __init__(self):
        self.pos, self.nor, self.col = [], [], []

    def tri(self, p, n, color):
        a, b, c = (np.asarray(v, float) for v in p)
        face = np.cross(b - a, c - a)
        if np.linalg.norm(face) < 1e-10:
            return
        order = [0, 1, 2]
        if np.dot(face, np.sum(n, axis=0)) < 0:  # glTF: cara frontal antihoraria
            order = [0, 2, 1]
        for i in order:
            self.pos.append(p[i]); self.nor.append(n[i]); self.col.append(color)

    def grid(self, pts, nrm, color):
        for i in range(len(pts) - 1):
            for j in range(len(pts[0]) - 1):
                for a, b, c in (((i, j), (i + 1, j), (i + 1, j + 1)), ((i, j), (i + 1, j + 1), (i, j + 1))):
                    self.tri([pts[k][l] for k, l in (a, b, c)], [nrm[k][l] for k, l in (a, b, c)], color)

    def rbox(self, size, at=(0, 0, 0), color="white", r=0.06, shade=1.0, rz=0.0, seg=2):
        """Caja de aristas redondeadas."""
        half = np.array(size, float) / 2
        r = min(r, half.min())
        inner = half - r
        col = lin(color, shade)
        rot = np.array([[math.cos(rz), -math.sin(rz), 0], [math.sin(rz), math.cos(rz), 0], [0, 0, 1]])
        for axis in range(3):
            u, v = (axis + 1) % 3, (axis + 2) % 3
            def samples(k):
                arc = [math.tan(math.radians(45) * s / seg) * r for s in range(seg + 1)]
                return [-inner[k] - a for a in reversed(arc)] + [inner[k] + a for a in arc]
            for sign in (-1, 1):
                pts, nrm = [], []
                for a in samples(u):
                    rp, rn = [], []
                    for b in samples(v):
                        p = np.zeros(3); p[axis] = sign * half[axis]; p[u] = a; p[v] = b
                        core = np.clip(p, -inner, inner)
                        n = p - core; n /= np.linalg.norm(n)
                        rp.append(rot @ (core + n * r) + np.array(at)); rn.append(rot @ n)
                    pts.append(rp); nrm.append(rn)
                self.grid(pts, nrm, col)

    def lathe(self, profile, at=(0, 0, 0), color="white", seg=16, shade=1.0, axis="y"):
        """Sólido de revolución; profile = [(radio, altura), ...] de abajo arriba."""
        col = lin(color, shade)
        def orient(v):
            x, y, z = v
            if axis == "x": return np.array([y, x, z])
            if axis == "z": return np.array([x, z, y])
            return np.array([x, y, z])
        for (r0, y0), (r1, y1) in zip(profile, profile[1:]):
            n2 = np.array([y1 - y0, r0 - r1], float)
            if np.linalg.norm(n2) < 1e-9: continue
            n2 /= np.linalg.norm(n2)
            pts, nrm = [], []
            for r, y in ((r0, y0), (r1, y1)):
                rp, rn = [], []
                for s in range(seg + 1):
                    a = 2 * math.pi * s / seg
                    rp.append(orient((r * math.cos(a), y, r * math.sin(a))) + np.array(at))
                    rn.append(orient((n2[0] * math.cos(a), n2[1], n2[0] * math.sin(a))))
                pts.append(rp); nrm.append(rn)
            self.grid(pts, nrm, col)

    def ball(self, radii, at=(0, 0, 0), color="white", seg=14, shade=1.0, rings=9):
        col = lin(color, shade); radii = np.array(radii, float)
        pts, nrm = [], []
        for i in range(rings + 1):
            t = -math.pi / 2 + math.pi * i / rings
            rp, rn = [], []
            for s in range(seg + 1):
                a = 2 * math.pi * s / seg
                d = np.array([math.cos(t) * math.cos(a), math.sin(t), math.cos(t) * math.sin(a)])
                n = d / radii; n /= np.linalg.norm(n)
                rp.append(d * radii + np.array(at)); rn.append(n)
            pts.append(rp); nrm.append(rn)
        self.grid(pts, nrm, col)

    def prism(self, poly, depth, at=(0, 0, 0), color="white"):
        """Polígono (x, y) estrellado respecto al origen, extruido en Z."""
        col = lin(color); at = np.array(at, float); d = depth / 2
        for i, a in enumerate(poly):
            b = poly[(i + 1) % len(poly)]
            for z, nz in ((d, 1), (-d, -1)):
                self.tri([at + (0, 0, z), at + (a[0], a[1], z), at + (b[0], b[1], z)], [(0, 0, nz)] * 3, col)
            n = np.array([b[1] - a[1], a[0] - b[0], 0.0]); n /= np.linalg.norm(n)
            if np.dot(n[:2], (np.array(a) + np.array(b)) / 2) < 0: n = -n
            q = [at + (a[0], a[1], d), at + (b[0], b[1], d), at + (b[0], b[1], -d), at + (a[0], a[1], -d)]
            self.tri([q[0], q[1], q[2]], [n] * 3, col); self.tri([q[0], q[2], q[3]], [n] * 3, col)

    def save(self, name):
        arrays = [np.array(a, np.float32) for a in (self.pos, self.nor, self.col)]
        blob, views, accessors = b"", [], []
        for i, arr in enumerate(arrays):
            data = arr.tobytes()
            views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data), "target": 34962})
            acc = {"bufferView": i, "componentType": 5126, "count": len(arr), "type": "VEC3"}
            if i == 0:
                acc["min"] = arr.min(0).tolist(); acc["max"] = arr.max(0).tolist()
            accessors.append(acc); blob += data
        doc = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}],
               "nodes": [{"mesh": 0, "name": name}],
               "meshes": [{"name": name, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2}, "material": 0}]}],
               "materials": [{"name": "toy", "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.65}}],
               "buffers": [{"byteLength": len(blob)}], "bufferViews": views, "accessors": accessors}
        js = json.dumps(doc, separators=(",", ":")).encode()
        js += b" " * (-len(js) % 4); blob += b"\0" * (-len(blob) % 4)
        total = 12 + 8 + len(js) + 8 + len(blob)
        (OUT / f"{name}.glb").write_bytes(struct.pack("<III", 0x46546C67, 2, total)
            + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(blob), 0x004E4942) + blob)
        return len(self.pos) // 3

def eyes(m, y, z, gap=0.09, s=0.04):
    for x in (-gap, gap):
        m.ball((s, s * 1.25, s * 0.7), (x, y, z), "dark", seg=8, rings=6)
        m.ball((s * .35,) * 3, (x + s * .3, y + s * .45, z + s * .6), "white", seg=6, rings=4)

# ---------- Productos (base en y=0, ~0.65 de alto) ----------
def bottle(c):
    m = Mesh()
    m.lathe([(0, 0), (.19, 0), (.23, .05), (.23, .38), (.20, .45), (.10, .52), (.09, .58)], color=c)
    m.lathe([(.236, .13), (.236, .31)], color="white")
    m.ball((.07, .07, .03), (0, .22, .235), c, seg=10)
    m.lathe([(.12, .57), (.12, .66), (.09, .69), (0, .69)], color="white")
    return m

def can(c):
    m = Mesh()
    m.lathe([(0, 0), (.20, 0), (.25, .06), (.25, .46), (.20, .52), (.20, .54), (0, .52)], color=c)
    for y in (.045, .485):
        m.lathe([(.245, y - .02), (.262, y), (.235, y + .025)], color="light")
    m.lathe([(.254, .18), (.254, .34)], color="white")
    m.ball((.08, .08, .03), (0, .26, .25), c, seg=10)
    m.rbox((.10, .02, .06), (0, .535, .03), "grey", .01)
    return m

def duck(c):
    m = Mesh()
    m.ball((.30, .22, .28), (0, .22, 0), c)
    m.ball((.20, .19, .19), (0, .50, .04), c)
    m.ball((.12, .045, .10), (0, .46, .23), "orange")
    for x in (-.28, .28):
        m.ball((.07, .11, .17), (x, .24, -.01), c, shade=.9)
    m.ball((.09, .09, .12), (0, .31, -.27), c)
    eyes(m, .54, .205)
    return m

def teddy(c):
    m = Mesh()
    m.ball((.22, .21, .19), (0, .22, 0), c)
    m.ball((.13, .13, .06), (0, .21, .16), "cream")
    m.ball((.22, .19, .19), (0, .52, 0), c)
    for x in (-.17, .17):
        m.ball((.09, .09, .06), (x, .68, 0), c); m.ball((.05, .05, .03), (x, .68, .05), "cream")
        m.ball((.09, .09, .11), (x * .95, .07, .12), c, shade=.9)
        m.ball((.07, .11, .08), (x * 1.35, .28, .03), c, shade=.9)
    m.ball((.10, .075, .07), (0, .47, .16), "cream")
    m.ball((.035, .028, .025), (0, .495, .228), "dark")
    eyes(m, .56, .172)
    return m

def mug(c):
    m = Mesh()
    m.lathe([(0, 0), (.20, 0), (.24, .04), (.26, .45), (.245, .48), (.21, .45), (.20, .12), (0, .12)], color=c)
    m.lathe([(0, .40), (.215, .40)], color="wood_d")
    for k in range(9):
        a = -math.pi / 2 + math.pi * k / 8
        m.ball((.045,) * 3, (.25 + .15 * math.cos(a), .25 + .15 * math.sin(a), 0), c, seg=8, rings=6)
    m.ball((.09, .09, .03), (0, .24, .248), "white", seg=10)
    return m

# ---------- Símbolos de contenedor (centrados, miran a +Z) ----------
def symbol(kind):
    m = Mesh()
    if kind == "circle":
        m.lathe([(0, -.04), (.20, -.04), (.22, 0), (.20, .04), (0, .04)], color="white", axis="z", seg=20)
    else:
        if kind == "star":
            poly = [((.25 if i % 2 == 0 else .115) * math.sin(i * math.pi / 5),
                     (.25 if i % 2 == 0 else .115) * math.cos(i * math.pi / 5)) for i in range(10)]
        elif kind == "triangle":
            poly = [(0, .25), (-.23, -.17), (.23, -.17)]
        else:
            poly = [(-.19, .19), (-.19, -.19), (.19, -.19), (.19, .19)]
        m.prism(poly, .07, color="white")
    return m

def bin_model(c):
    m = Mesh()
    m.rbox((1.30, .16, 1.10), (0, .08, 0), c, .07, .75)
    for x in (-.60, .60):
        m.rbox((.14, .82, 1.10), (x, .52, 0), c, .06, .92)
    for z in (-.49, .49):
        m.rbox((1.24, .82, .13), (0, .52, z), c, .05)
    for x in (-.62, .62):
        m.rbox((.20, .13, 1.24), (x, .97, 0), c, .06, 1.12)
    for z in (-.53, .53):
        m.rbox((1.42, .13, .19), (0, .97, z), c, .06, 1.12)
    m.rbox((1.06, .02, .84), (0, .17, 0), "dark", .005)
    return m

def shelf():
    """Expositor de dos alturas: balda delantera a y=0.45, trasera a y=1.25."""
    m = Mesh()
    m.rbox((6.0, .14, .90), (0, .38, .45), "wood", .06)
    m.rbox((6.0, .14, .90), (0, 1.18, -.45), "wood", .06)
    m.rbox((5.9, .70, .10), (0, .80, -.02), "wood_d", .04)
    m.rbox((5.9, 1.00, .10), (0, 1.55, -.92), "cream", .05)
    for x in (-3.0, 3.0):
        m.rbox((.20, .50, 1.0), (x, .25, .45), "blue", .07)
        m.rbox((.20, 2.15, .95), (x, 1.07, -.45), "blue", .07)
        m.ball((.14, .14, .14), (x, 2.17, -.45), "yellow")
    for x in (-1.5, 0, 1.5):
        m.rbox((.07, .22, .08), (x, .52, .86), "orange", .03)
    return m

def conveyor():
    """Bastidor de la cinta, a lo largo de X; la superficie queda en y=0.62."""
    m = Mesh()
    m.rbox((7.4, .22, .95), (0, .46, 0), "dark", .08)
    for z in (-.55, .55):
        m.rbox((7.5, .20, .16), (0, .62, z), "yellow", .07)
    for x in (-3.3, -1.1, 1.1, 3.3):
        for z in (-.42, .42):
            m.rbox((.20, .45, .18), (x, .22, z), "grey", .06)
    for x in (-3.72, 3.72):
        m.lathe([(0, -.50), (.20, -.50), (.20, .50), (0, .50)], (x, .46, 0), "grey", axis="z")
    return m

def slat():
    m = Mesh(); m.rbox((.16, .05, .92), (0, .0, 0), "grey", .02); return m

def machine():
    """Máquina de entrada por la que salen los productos a la cinta."""
    m = Mesh()
    for z in (-.78, .78):
        m.rbox((1.35, 1.70, .36), (0, .85, z), "teal", .12)
    m.rbox((1.45, .75, 1.95), (0, 1.98, 0), "teal", .20)
    m.rbox((1.50, .16, 2.00), (0, 1.58, 0), "orange", .07)
    m.rbox((.70, .42, .08), (.05, 2.00, .98), "glass", .08)
    for x, c in ((-.45, "red"), (.50, "leaf")):
        m.ball((.10, .10, .08), (x, 2.0, .98), c)
    m.lathe([(0, 0), (.24, 0), (.24, .55), (.30, .58), (.30, .70), (0, .70)], (-.30, 2.3, -.35), "red")
    m.lathe([(0, 0), (.16, 0), (.16, .40), (.21, .42), (.21, .50), (0, .50)], (.35, 2.3, -.45), "white")
    return m

def worker():
    m = Mesh()
    for x in (-.14, .14):
        m.rbox((.20, .34, .22), (x, .20, 0), "dark", .08)
        m.rbox((.23, .12, .32), (x, .06, .04), "wood_d", .06)
    m.rbox((.62, .58, .40), (0, .66, 0), "blue", .20, seg=3)
    m.rbox((.66, .40, .43), (0, .72, 0), "orange", .17, seg=3)
    m.rbox((.67, .07, .45), (0, .66, 0), "white", .03)
    for x in (-.40, .40):
        m.rbox((.17, .44, .19), (x, .68, 0), "blue", .08, rz=x * .8)
        m.ball((.10, .10, .10), (x * 1.22, .44, 0), "skin")
    m.ball((.36, .33, .33), (0, 1.22, 0), "skin", seg=18, rings=12)
    m.ball((.39, .24, .37), (0, 1.44, -.02), "yellow", seg=18)
    m.lathe([(0, 0), (.44, 0), (.42, .06), (0, .06)], (0, 1.42, 0), "yellow", seg=20)
    m.rbox((.09, .08, .56), (0, 1.66, -.02), "white", .035)
    eyes(m, 1.24, .30, .12, .05)
    for x in (-.22, .22):
        m.ball((.06, .04, .02), (x, 1.14, .28), "pink", seg=8)
    m.ball((.07, .025, .02), (0, 1.10, .31), "wood_d", seg=8)
    return m

def crate():
    m = Mesh()
    m.rbox((.80, .66, .80), (0, .33, 0), "wood", .08)
    for y in (.08, .58):
        m.rbox((.86, .10, .86), (0, y, 0), "wood_d", .04)
    m.rbox((.14, .62, .84), (0, .33, 0), "cream", .04)
    return m

def tree():
    m = Mesh()
    m.lathe([(0, 0), (.14, 0), (.10, .55), (0, .55)], color="wood_d", seg=10)
    for y, r, s in ((.80, .52, .92), (1.22, .40, 1.05), (1.55, .26, 1.18)):
        m.ball((r, r * .75, r), (0, y, 0), "leaf", seg=9, shade=s, rings=6)
    return m

def wall():
    m = Mesh()
    m.rbox((12, 3.2, .35), (0, 1.6, 0), "cream", .08)
    m.rbox((12.1, .45, .45), (0, .22, 0), "orange", .08)
    m.rbox((12.1, .30, .50), (0, 3.28, 0), "red", .10)
    for x in (-2.7, 0, 2.7):
        m.rbox((1.75, 1.35, .14), (x, 2.0, .18), "blue", .12)
        m.rbox((1.45, 1.05, .08), (x, 2.0, .25), "glass", .08)
        m.rbox((.10, 1.05, .08), (x, 2.0, .28), "white", .03)
    return m

def floor():
    m = Mesh()
    m.rbox((16, .30, 22), (0, -.16, 0), "floor", .04)
    for i in range(-4, 4):
        for j in range(-6, 6):
            if (i + j) % 2 == 0:
                m.rbox((1.95, .02, 1.95), (i * 2 + 1, -.004, j * 2 + 1), "floor_d", .008)
    return m

def hazard():
    m = Mesh()
    for i in range(24):
        m.rbox((.30, .02, .22), (-3.45 + i * .30, .014, 0), "yellow" if i % 2 == 0 else "dark", .008)
    return m

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    total = {}
    for color in ("red", "blue", "green", "yellow"):
        for kind, fn in (("bottle", bottle), ("can", can), ("duck", duck), ("teddy", teddy), ("mug", mug)):
            total[f"{kind}_{color}"] = fn(color).save(f"{kind}_{color}")
        total[f"bin_{color}"] = bin_model(color).save(f"bin_{color}")
    for kind in ("star", "circle", "triangle", "square"):
        total[f"symbol_{kind}"] = symbol(kind).save(f"symbol_{kind}")
    for fn in (shelf, conveyor, slat, machine, worker, crate, tree, wall, floor, hazard):
        total[fn.__name__] = fn().save(fn.__name__)
    print(len(total), "modelos;", "triángulos máx:", max(total.items(), key=lambda t: t[1]))
