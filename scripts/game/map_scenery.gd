class_name MapScenery
extends RefCounted
## Escenario fijo del mapa por distritos (propuesta C): terreno, mar y muelle, calles, vías,
## parcelas vacías (8×6 las de fábrica), plaza (oficina central y feria), mercado, parque, subestación, faro, árboles,
## bosque alrededor y ciudad al fondo. Lo que no cambia nunca.
## Se «hornea» una vez con tools/bake_map.tscn en assets/maps/mapa.scn (mallas fusionadas) y el
## juego solo carga esa escena; si no existe, se construye al vuelo con build().
## Escala común: 1 casilla = 2 u · calle 2 casillas · camión 2,4 u · árbol 1,9 u.

const BAKED: String = "res://assets/maps/mapa.scn"
const MARGIN: int = 30
const WATER_Y: float = -0.42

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
			box(root, Vector3(float(r[2]) * cell, 0.04, float(r[3]) * cell), rcenter(r) + Vector3(0, -0.02, 0), Color(str(z["color"])))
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
	for side: Array in [[-MARGIN, -MARGIN, MARGIN - 1, sea_y + MARGIN], [n + 1, -MARGIN, MARGIN - 1, sea_y + MARGIN], [-1, -MARGIN, n + 2, MARGIN - 5]]:
		trees(side, 2.2, 1.15, 0.9)
	_city()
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


func _multi(model: String, xf: Array[Transform3D]) -> void:
	if xf.is_empty():
		return
	var src: Node3D = (load("res://assets/models/v2/%s.glb" % model) as PackedScene).instantiate()
	var mesh: Mesh = MeshBaker.model_mesh(src)
	src.free()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i: int in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Multi_" + model
	mi.multimesh = mm
	mi.material_override = Kit.mat()
	root.add_child(mi)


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
	elif y0 <= 0:
		y0 = -MARGIN
	return [x0, y0, x1 - x0, y1 - y0]


# --------------------------------------------------------------------------- terreno y agua
func _ground() -> void:
	var span: float = (n + MARGIN * 2) * cell
	var land_d: float = (sea_y + MARGIN) * cell
	box(root, Vector3(span, 0.6, land_d), Vector3(0, -0.6, (sea_y - MARGIN) * cell / 2.0 - n / 2.0 * cell), Color("88cf62"))
	var sea_d: float = (n - sea_y + MARGIN) * cell
	var sea := box(root, Vector3(span, 0.1, sea_d), Vector3(0, WATER_Y - 0.1, ((sea_y + n + MARGIN) / 2.0 - n / 2.0) * cell), Color("3aa0e6"))
	sea.name = "Sea"
	# Fondo más oscuro mar adentro
	box(root, Vector3(span, 0.1, sea_d), Vector3(0, -2.6, ((sea_y + n + MARGIN) / 2.0 - n / 2.0) * cell), Color("1f6fb3"))
	var q: Vector3 = wpos(Vector2(n / 2.0, sea_y))
	box(root, Vector3(span, 1.2, 0.6), q + Vector3(0, -1.2, -0.3), Color("9aa3b8"))
	box(root, Vector3(span, 0.08, 0.35), q + Vector3(0, -0.02, -0.45), Color("ffc928"))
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
	box(nd, Vector3(wd.x - 0.3, 0.06, wd.y - 0.3), Vector3.ZERO, col)
	for i: int in int(wd.x / 1.0):
		for zz: float in [-wd.y / 2.0 + 0.35, wd.y / 2.0 - 0.35]:
			box(nd, Vector3(0.5, 0.03, 0.1), Vector3(-wd.x / 2.0 + 0.6 + i * 1.0, 0.06, zz), Color("ffffff"))
	for i: int in int(wd.y / 1.0):
		for xx: float in [-wd.x / 2.0 + 0.35, wd.x / 2.0 - 0.35]:
			box(nd, Vector3(0.1, 0.03, 0.5), Vector3(xx, 0.06, -wd.y / 2.0 + 0.6 + i * 1.0), Color("ffffff"))
	var sign := Node3D.new()
	nd.add_child(sign)
	sign.position = Vector3(wd.x / 2.0 - 0.9, 0, wd.y / 2.0 - 0.6)
	box(sign, Vector3(0.08, 1.2, 0.08), Vector3.ZERO, Color("8a5a2b"))
	box(sign, Vector3(1.1, 0.7, 0.06), Vector3(0, 1.0, 0), Color("ffffff"))
	var t := Kit.label3(sign, str(pl["id"]), Vector3(0, 1.35, 0.05), 60, Color("1d2b5e"))
	t.outline_size = 0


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
		var c := Vector2(rng.randf_range(-26.0, -6.0), rng.randf_range(-20.0, 36.0)) if i < 18 else Vector2(rng.randf_range(-6.0, 50.0), rng.randf_range(-26.0, -9.0))
		var h: float = rng.randf_range(5.0, 15.0)
		var w: float = rng.randf_range(3.5, 6.0)
		var col: Color = cols[i % cols.size()]
		box(root, Vector3(w, h, w), wpos(c), col)
		box(root, Vector3(w + 0.2, 0.3, w + 0.2), wpos(c) + Vector3(0, h, 0), col.darkened(0.25))
		for k: int in int(h / 1.6):
			var win := Kit.box3(root, Vector3(w + 0.04, 0.35, w + 0.04), wpos(c) + Vector3(0, 1.0 + k * 1.6, 0), Color("ffe9a0"), true)
			win.visible = false
			win.add_to_group("night_window", true)
