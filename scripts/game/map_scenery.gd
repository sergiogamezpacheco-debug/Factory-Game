class_name MapScenery
extends RefCounted
## Escenario fijo del mapa por distritos (propuesta C): terreno, mar y muelle, calles, vías,
## parcelas vacías (8×6 las de fábrica), plaza (oficina central y feria), mercado, parque, subestación, faro, árboles,
## bosque alrededor y ciudad al fondo. Lo que no cambia nunca.
## Se «hornea» una vez con tools/bake_map.tscn en assets/maps/mapa.scn (mallas fusionadas) y el
## juego solo carga esa escena; si no existe, se construye al vuelo con build().
## Escala común: 1 casilla = 2 u · calle 2 casillas · camión 2,4 u · árbol 1,9 u.

const BAKED: String = "res://assets/maps/mapa.scn"
## Casillas de campo alrededor del mapa: más de lo que alcanza la vista desde el borde con el zoom al máximo.
const MARGIN: int = 64
## Bosque tupido cerca; más allá, árboles más grandes y separados.
const NEAR_WOOD: int = 26
## Lo que se alargan suelo y mar, en metros, a partir del campo.
const BEYOND: float = 160.0
const WATER_Y: float = -0.42
const GRASS := Color("5a9a4b")
## Parcelas vacías y setos ya horneados (tools/bake_map.tscn).
const LOTS: String = "res://assets/maps/solar_%dx%d.scn"
const HEDGE: String = "res://assets/maps/seto_%d.scn"

var root: Node3D
var m: Dictionary
var n: int
var cell: float
var sea_y: int
var road: Dictionary = {}
var rail: Dictionary = {}
var rng := RandomNumberGenerator.new()
var _trees: Array[Transform3D] = []
var _bushes: Array[Transform3D] = []


## Devuelve la escena horneada si existe; si no, la construye.
static func instance() -> Node3D:
	if ResourceLoader.exists(BAKED):
		return (load(BAKED) as PackedScene).instantiate()
	return MapScenery.new().build()


func build() -> Node3D:
	m = Catalog.data()["map"]
	n = int(m["size"])
	cell = float(m["cell"])
	sea_y = int(m["sea_y"])
	rng.seed = 7
	root = Node3D.new()
	root.name = "Scenery"
	for rd: Dictionary in m["roads"]:
		var r: Array = _extend(rd["r"])
		for y: int in range(int(r[1]), int(r[1]) + int(r[3])):
			for x: int in range(int(r[0]), int(r[0]) + int(r[2])):
				road[Vector2i(x, y)] = str(rd.get("k", "st"))
	for rl: Dictionary in m["rails"]:
		var r: Array = _extend(rl["r"])
		for y: int in range(int(r[1]), int(r[1]) + int(r[3])):
			for x: int in range(int(r[0]), int(r[0]) + int(r[2])):
				rail[Vector2i(x, y)] = true
	_ground()
	for z: Dictionary in m["zones"]:
		for r: Array in z["rects"]:
			box(root, Vector3(float(r[2]) * cell, 0.04, float(r[3]) * cell), rcenter(r) + Vector3(0, -0.02, 0), Color(str(z["color"])).lerp(GRASS, 0.6))
	_roads()
	_rails()
	for pl: Dictionary in m["plots"]:
		_pad(pl)
	for sc: Dictionary in m["scenery"]:
		var node := node_at(sc["r"], str(sc.get("face", "s")))
		var wd: Vector2 = rsize(sc["r"])
		match str(sc["t"]):
			"centro":
				SiteArt.hub(node, wd)
			"feria":
				SiteArt.fair(node, wd)
			"plaza":
				HoodArt.plaza(node, wd)
			"mercado":
				SiteArt.market(node, wd)
			"subestacion":
				SiteArt.substation(node, wd)
			"parque":
				_park(node, wd)
			"faro":
				Kit.m3("lighthouse", node, Vector3(0, WATER_Y - 0.2, 0), 1.6)
	for t: Array in m.get("trees", []):
		trees(t, 1.6, 0.9)
	var nw: int = NEAR_WOOD
	var north: int = int(m["north"])
	for side: Array in [[-nw, north - nw, nw - 1, sea_y - north + nw], [n + 1, north - nw, nw - 1, sea_y - north + nw], [-1, north - nw, n + 2, nw], [-1, int(m["north"]), 4, -int(m["north"]) - 1], [n - 3, int(m["north"]), 4, -int(m["north"]) - 1]]:
		trees(side, 2.2, 1.15, 0.9)
	var near_trees: Array[Transform3D] = _trees
	_trees = []
	# El bosque lejano va por trozos para que el móvil solo dibuje los que se ven
	for y: int in range(-MARGIN, sea_y, 21):
		for x: int in range(-MARGIN, n + MARGIN, 22):
			var r := Rect2i(x, y, 22, mini(21, sea_y - y))
			if Rect2i(-nw + 2, north - nw + 2, n + nw * 2 - 4, 200).encloses(r):
				continue
			_far(r, Rect2i(-nw, north - nw, n + nw * 2, 200))
	_trees = near_trees
	_lamps()
	_city()
	FaceFix.fix(root)
	_multi("tree", _trees)
	_multi("bush", _bushes)
	return root


# --------------------------------------------------------------------------- utilidades
func wpos(c: Vector2) -> Vector3:
	return Vector3((c.x - n / 2.0) * cell, 0, (c.y - n / 2.0) * cell)


func rcenter(r: Array) -> Vector3:
	return wpos(Vector2(float(r[0]) + float(r[2]) / 2.0, float(r[1]) + float(r[3]) / 2.0))


func rsize(r: Array) -> Vector2:
	return Vector2(float(r[2]) * cell, float(r[3]) * cell)


static func face_rot(face: String) -> float:
	match face:
		"n":
			return PI
		"e":
			return PI / 2.0
		"w":
			return -PI / 2.0
	return 0.0


func box(parent: Node, size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	return Build.slab(parent, size, pos, col)


func node_at(r: Array, face: String = "s") -> Node3D:
	var nd := Node3D.new()
	root.add_child(nd)
	nd.position = rcenter(r)
	nd.rotation.y = face_rot(face)
	return nd


func trees(r: Array, step: float = 1.6, s: float = 0.9, jitter: float = 0.3) -> void:
	var y: float = float(r[1]) + step / 2.0
	while y < float(r[1]) + float(r[3]):
		var x: float = float(r[0]) + step / 2.0
		while x < float(r[0]) + float(r[2]):
			var c := Vector2(x + rng.randf_range(-jitter, jitter), y + rng.randf_range(-jitter, jitter))
			var ci := Vector2i(floori(c.x), floori(c.y))
			x += step
			if road.has(ci) or rail.has(ci) or (jitter > 0.5 and rng.randf() < 0.22):
				continue
			var sc: float = s * rng.randf_range(0.85, 1.2)
			var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), wpos(c))
			(_bushes if jitter > 0.5 and rng.randf() < 0.25 else _trees).append(xf)
		y += step


func _far(r: Rect2i, near: Rect2i) -> void:
	var list: Array[Transform3D] = []
	var y: float = r.position.y + 1.7
	while y < r.end.y:
		var x: float = r.position.x + 1.7
		while x < r.end.x:
			var c := Vector2(x + rng.randf_range(-1.2, 1.2), y + rng.randf_range(-1.2, 1.2))
			var ci := Vector2i(floori(c.x), floori(c.y))
			x += 3.4
			if near.has_point(ci) or ci.y >= sea_y or road.has(ci) or rail.has(ci) or rng.randf() < 0.15:
				continue
			list.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.3, 1.9)), wpos(c)))
		y += 3.4
	_multi("tree", list)


func _multi(model: String, xf: Array[Transform3D]) -> void:
	# Por trozos de 48 m, para que el móvil solo dibuje los que se ven
	var parts: Dictionary = {}
	for t: Transform3D in xf:
		var k := Vector2i(floori(t.origin.x / 48.0), floori(t.origin.z / 48.0))
		if not parts.has(k):
			parts[k] = [] as Array[Transform3D]
		(parts[k] as Array[Transform3D]).append(t)
	for k: Vector2i in parts:
		Kit.multi(root, model, parts[k]).name = "Multi_%s_%d_%d" % [model, k.x + 9, k.y + 9]


## Rectángulos que tocan el borde se alargan fuera del mapa (autovía y vías que llegan de lejos).
func _extend(r: Array) -> Array:
	var x0: int = int(r[0])
	var y0: int = int(r[1])
	var x1: int = x0 + int(r[2])
	var y1: int = y0 + int(r[3])
	if int(r[2]) >= int(r[3]):
		if x0 <= 0:
			x0 = -MARGIN
		if x1 >= n:
			x1 = n + MARGIN
	elif y0 == 0:
		y0 = -MARGIN
	return [x0, y0, x1 - x0, y1 - y0]


# --------------------------------------------------------------------------- terreno y agua
func _ground() -> void:
	var span: float = (n + MARGIN * 2) * cell
	var land_d: float = (sea_y + MARGIN) * cell + BEYOND
	var wide: float = span + BEYOND * 2.0
	var shore: float = (sea_y - n / 2.0) * cell
	box(root, Vector3(wide, 0.6, land_d), Vector3(0, -0.6, shore - land_d / 2.0), GRASS)
	var sea_d: float = (n - sea_y + MARGIN) * cell + BEYOND
	var sea := box(root, Vector3(wide, 0.1, sea_d), Vector3(0, WATER_Y - 0.1, shore + sea_d / 2.0), Color("3aa0e6"))
	sea.name = "Sea"
	var q: Vector3 = wpos(Vector2(n / 2.0, sea_y))
	box(root, Vector3(wide, 1.2, 0.6), q + Vector3(0, -1.2, -0.3), Color("9aa3b8"))
	box(root, Vector3(wide, 0.08, 0.35), q + Vector3(0, 0.03, -0.45), Color("ffc928"))
	for i: int in 24:
		Kit.m3("bollard", root, wpos(Vector2(i * 2.0 + 1.0, sea_y - 0.25)), 1.2)
	# Rompeolas con el faro
	for i: int in 16:
		var rc := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.9
		sm.height = 1.2
		sm.radial_segments = 7
		sm.rings = 3
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color("8e959f").lightened(rng.randf_range(-0.1, 0.1))
		sm.material = rm
		rc.mesh = sm
		rc.position = wpos(Vector2(0.5 + i * 0.12, sea_y + 0.4 + i * 0.1)) + Vector3(rng.randf_range(-0.6, 0.6), WATER_Y - 0.1, rng.randf_range(-0.4, 0.4))
		rc.rotation.y = rng.randf() * TAU
		root.add_child(rc)


func _roads() -> void:
	var asphalt := Color("5f6678")
	var walk := Color("d6dae3")
	for c: Vector2i in road.keys():
		var k: String = road[c]
		var center: Vector3 = wpos(Vector2(c) + Vector2(0.5, 0.5))
		box(root, Vector3(cell, 0.06, cell), center + Vector3(0, -0.01, 0), asphalt if k != "hw" else Color("525a6c"))
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if road.has(c + d):
				continue
			var off := Vector3(d.x, 0, d.y) * (cell / 2.0 - 0.2)
			box(root, Vector3(0.4 if d.x != 0 else cell, 0.16, cell if d.x != 0 else 0.4), center + off, walk)
	for rd: Dictionary in m["roads"]:
		var r: Array = _extend(rd["r"])
		var horiz: bool = int(r[2]) >= int(r[3])
		var k: String = str(rd.get("k", "st"))
		var thick: int = int(r[3]) if horiz else int(r[2])
		if thick < 2:
			continue
		var lo: int = int(r[1]) if horiz else int(r[0])
		var mid: float = lo + thick / 2.0
		var a0: int = int(r[0]) if horiz else int(r[1])
		var a1: int = a0 + (int(r[2]) if horiz else int(r[3]))
		for t: int in range(a0, a1):
			var before := Vector2i(t, lo - 1) if horiz else Vector2i(lo - 1, t)
			var after := Vector2i(t, lo + thick) if horiz else Vector2i(lo + thick, t)
			if road.has(before) or road.has(after):
				continue
			var pos: Vector3 = wpos(Vector2(t + 0.5, mid) if horiz else Vector2(mid, t + 0.5))
			if k == "hw":
				box(root, Vector3(cell if horiz else 0.3, 0.3, 0.3 if horiz else cell), pos, Color("c9ced8"))
			else:
				box(root, Vector3(1.0 if horiz else 0.14, 0.02, 0.14 if horiz else 1.0), pos + Vector3(0, 0.05, 0), Color("ffffff"))
	# Pasos de cebra a la salida de la plaza
	for c: Vector2 in [Vector2(24, 13), Vector2(24, 26), Vector2(19, 20), Vector2(29, 20)]:
		var horiz2: bool = c.x == 24.0
		for i: int in 5:
			var off2: float = -1.6 + i * 0.8
			box(root, Vector3(0.45 if horiz2 else 1.5, 0.02, 1.5 if horiz2 else 0.45), wpos(c) + (Vector3(off2, 0.05, 0) if horiz2 else Vector3(0, 0.05, off2)), Color("ffffff"))


func _rails() -> void:
	for rl: Dictionary in m["rails"]:
		var r: Array = _extend(rl["r"])
		var horiz: bool = int(r[2]) >= int(r[3])
		var tracks: int = int(r[3]) if horiz else int(r[2])
		var length: float = (float(r[2]) if horiz else float(r[3])) * cell
		for t: int in tracks:
			var c: Vector3 = wpos(Vector2(float(r[0]) + float(r[2]) / 2.0, float(r[1]) + t + 0.5)) if horiz else wpos(Vector2(float(r[0]) + t + 0.5, float(r[1]) + float(r[3]) / 2.0))
			var nd := Node3D.new()
			root.add_child(nd)
			nd.position = c
			nd.rotation.y = 0.0 if horiz else PI / 2.0
			box(nd, Vector3(length, 0.12, 1.5), Vector3.ZERO, Color("b8a589"))
			for i: int in int(length / 0.7):
				box(nd, Vector3(0.22, 0.08, 1.3), Vector3(-length / 2.0 + i * 0.7, 0.12, 0), Color("7a5a3c"))
			for sz: float in [-0.38, 0.38]:
				box(nd, Vector3(length, 0.1, 0.1), Vector3(0, 0.2, sz), Color("8a90a3"))
	# Pasos a nivel: tablero de goma y postes con aspa
	for c: Vector2i in rail.keys():
		if not road.has(c):
			continue
		box(root, Vector3(cell, 0.2, 0.62), wpos(Vector2(c) + Vector2(0.5, 0.5)), Color("4b5468"))
		for s: float in [-1.0, 1.0]:
			box(root, Vector3(cell, 0.2, 0.4), wpos(Vector2(c) + Vector2(0.5, 0.5)) + Vector3(0, 0, s * 0.75), Color("4b5468"))


## Parcela vacía: solar de grava con borde discontinuo y cartel con su código.
func _pad(pl: Dictionary) -> void:
	if str(pl.get("kind", "")) == "tren":
		return  # El descampado y la terminal los dibuja el mapa según el nivel
	var r: Array = pl["r"]
	var face: String = str(pl.get("face", "s"))
	var nd: Node3D = node_at(r, face)
	var s: Vector2 = rsize(r)
	var wd: Vector2 = Vector2(s.y, s.x) if face in ["e", "w"] else s
	var kind: String = str(pl.get("kind", "grande"))
	var col: Color = Color("bfae84") if kind in ["grande", "pequena"] else Color("bcc2cc")
	box(nd, Vector3(wd.x - 0.4, 0.06, wd.y - 0.4), Vector3.ZERO, col)
	for i: int in int(wd.x / 1.0):
		for zz: float in [-wd.y / 2.0 + 0.35, wd.y / 2.0 - 0.35]:
			box(nd, Vector3(0.5, 0.03, 0.1), Vector3(-wd.x / 2.0 + 0.6 + i * 1.0, 0.06, zz), Color("ffffff"))
	for i: int in int(wd.y / 1.0):
		for xx: float in [-wd.x / 2.0 + 0.35, wd.x / 2.0 - 0.35]:
			box(nd, Vector3(0.1, 0.03, 0.5), Vector3(xx, 0.06, -wd.y / 2.0 + 0.6 + i * 1.0), Color("ffffff"))


## Farolas en la acera de cada parcela; de noche se enciende la bombilla y su charco de luz.
func _lamps() -> void:
	var at: Array[Vector3] = []
	for pl: Dictionary in m["plots"]:
		if str(pl.get("kind", "")) in ["puerto", "tren"]:
			continue
		var r: Array = pl["r"]
		var face: String = str(pl.get("face", "s"))
		var s: Vector2 = rsize(r)
		var wd: Vector2 = Vector2(s.y, s.x) if face in ["e", "w"] else s
		for x: float in [-wd.x / 2.0, wd.x / 2.0]:
			var p: Vector3 = rcenter(r) + Vector3(x, 0, wd.y / 2.0 + 0.2).rotated(Vector3.UP, face_rot(face))
			if at.all(func(q: Vector3) -> bool: return q.distance_to(p) > 1.5):
				at.append(p)
	var bulbs: Array[Transform3D] = []
	var pools: Array[Transform3D] = []
	for p: Vector3 in at:
		Build.cyl(root, 0.08, 2.6, p, Color("4b566e"), -1.0, 6)
		box(root, Vector3(0.9, 0.1, 0.16), p + Vector3(0, 2.6, 0), Color("4b566e"))
		for sx: float in [-0.35, 0.35]:
			box(root, Vector3(0.3, 0.08, 0.2), p + Vector3(sx, 2.52, 0), Color("e9edf5"))
			bulbs.append(Transform3D(Basis(), p + Vector3(sx, 2.54, 0)))
		pools.append(Transform3D(Basis(), p + Vector3(0, 0.2, 0)))
	var bm := BoxMesh.new()
	bm.size = Vector3(0.34, 0.12, 0.24)
	var on := StandardMaterial3D.new()
	on.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	on.albedo_color = Color("ffe9a0")
	var pm := PlaneMesh.new()
	pm.size = Vector2(5.0, 5.0)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var gt := GradientTexture2D.new()
	gt.width = 64
	gt.height = 64
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.gradient = Gradient.new()
	gt.gradient.colors = PackedColorArray([Color(1.0, 0.82, 0.45, 0.55), Color(1.0, 0.82, 0.45, 0.0)])
	glow.albedo_texture = gt
	for e: Array in [[bm, bulbs, on], [pm, pools, glow]]:
		var mi: MultiMeshInstance3D = Kit.multi_mesh(root, e[0], e[1], e[2])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		mi.add_to_group("night_light", true)


## Parcela vacía ya dibujada (tamaño en casillas, con la calle delante).
static func lot(s: Vector2i) -> Node3D:
	var path: String = LOTS % [s.x, s.y]
	return (load(path) as PackedScene).instantiate() if ResourceLoader.exists(path) else build_lot(s)


## Seto del fondo de una parcela ocupada.
static func hedge(w: int, depth: float) -> Node3D:
	var path: String = HEDGE % w
	var n: Node3D = (load(path) as PackedScene).instantiate() if ResourceLoader.exists(path) else build_hedge(w)
	n.position.z = -depth / 2.0 + 0.4
	return n


static func build_hedge(w: int) -> Node3D:
	var n := Node3D.new()
	var wd: float = w * float(Catalog.data()["map"]["cell"])
	for i: int in int(wd / 1.1):
		Kit.m3("bush", n, Vector3(-wd / 2.0 + 0.8 + i * 1.1, 0.05, 0), 0.6, i * 1.7)
	return n


static func build_lot(s: Vector2i) -> Node3D:
	var n := Node3D.new()
	var r := RandomNumberGenerator.new()
	r.seed = s.x * 31 + s.y
	var wd := Vector2(s) * float(Catalog.data()["map"]["cell"])
	Build.slab(n, Vector3(wd.x - 0.3, 0.05, wd.y - 0.3), Vector3(0, 0.06, 0), Color("6ea650"))
	for i: int in int(wd.x * wd.y / 20.0):
		var d: MeshInstance3D = Build.cyl(n, r.randf_range(0.5, 1.4), 0.02, Vector3(r.randf_range(-0.4, 0.4) * wd.x, 0.105 + (i % 6) * 0.002, r.randf_range(-0.36, 0.36) * wd.y), [Color("5f9742"), Color("7cb457"), Color("c4a566")][i % 3], -1.0, 14)
		d.scale = Vector3(1, 1, 0.7)
		d.rotation.y = r.randf() * TAU
	for i: int in int(wd.x * wd.y / 16.0):
		var p := Vector3(r.randf_range(-0.42, 0.42) * wd.x, 0.1, r.randf_range(-0.4, 0.4) * wd.y)
		Kit.m3("bush" if i % 4 else "tree", n, p, r.randf_range(0.35, 0.6) if i % 4 else 0.7, i)
	# Valla de madera con la entrada abierta hacia la calle
	var step: float = 1.6
	for side: Array in [[Vector3(0, 0, -wd.y / 2.0 + 0.35), wd.x, 0.0, false], [Vector3(0, 0, wd.y / 2.0 - 0.35), wd.x, 0.0, true], [Vector3(-wd.x / 2.0 + 0.35, 0, 0), wd.y, PI / 2.0, false], [Vector3(wd.x / 2.0 - 0.35, 0, 0), wd.y, PI / 2.0, false]]:
		var f := Node3D.new()
		n.add_child(f)
		f.position = side[0]
		f.rotation.y = side[2]
		var length: float = float(side[1]) - 0.7
		var k: int = int(length / step)
		for i: int in k + 1:
			var x: float = -length / 2.0 + i * length / k
			var gate: bool = bool(side[3]) and absf(x + length / k / 2.0) < 1.3
			Build.slab(f, Vector3(0.12, 0.65, 0.12), Vector3(x, 0.08, 0), Color("a8713c"))
			if i < k and not gate:
				for y: float in [0.3, 0.54]:
					Build.slab(f, Vector3(length / k, 0.08, 0.05), Vector3(x + length / k / 2.0, y, 0), Color("c98b4e"))
	return n


func _park(nd: Node3D, wd: Vector2) -> void:
	box(nd, Vector3(wd.x, 0.05, wd.y), Vector3.ZERO, Color("7fcc5a"))
	box(nd, Vector3(wd.x, 0.06, 0.8), Vector3.ZERO, Color("e8d9b5"))
	box(nd, Vector3(0.8, 0.06, wd.y), Vector3.ZERO, Color("e8d9b5"))
	Build.cyl(nd, 1.2, 0.3, Vector3.ZERO, Color("c3c9d4"), -1.0, 16)
	Build.cyl(nd, 1.0, 0.05, Vector3(0, 0.3, 0), Color("4fc3ff"), -1.0, 16)
	for i: int in int(wd.x * wd.y / 12.0):
		var p := Vector3(rng.randf_range(-wd.x / 2.0 + 0.8, wd.x / 2.0 - 0.8), 0.05, rng.randf_range(-wd.y / 2.0 + 0.8, wd.y / 2.0 - 0.8))
		if absf(p.x) > 1.4 and absf(p.z) > 1.4:
			_trees.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.1)), nd.transform * p))
	for i: int in 4:
		box(nd, Vector3(1.0, 0.25, 0.35), Vector3(-2.4 + i * 1.6, 0.05, 0.9), Color("b07a45"))


## Ciudad al fondo (detrás de la autovía); las ventanas se encienden de noche.
func _city() -> void:
	var cols: Array[Color] = [Color("f6ead2"), Color("dfe6f0"), Color("ffd6c2"), Color("cfe3ff"), Color("e6d8ff")]
	for i: int in 34:
		var c := Vector2(rng.randf_range(-26.0, -6.0), rng.randf_range(-20.0, 36.0)) if i < 18 else Vector2(rng.randf_range(-6.0, 50.0), rng.randf_range(-29.0, -21.0))
		var h: float = rng.randf_range(5.0, 15.0)
		var w: float = rng.randf_range(3.5, 6.0)
		var col: Color = cols[i % cols.size()]
		box(root, Vector3(w, h, w), wpos(c), col)
		box(root, Vector3(w + 0.2, 0.3, w + 0.2), wpos(c) + Vector3(0, h, 0), col.darkened(0.25))
		for k: int in int(h / 1.6):
			var win := Kit.box3(root, Vector3(w + 0.04, 0.35, w + 0.04), wpos(c) + Vector3(0, 1.0 + k * 1.6, 0), Color("ffe9a0"), true)
			win.visible = false
			win.add_to_group("night_window", true)
