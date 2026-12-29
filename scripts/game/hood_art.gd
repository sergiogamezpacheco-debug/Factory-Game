class_name HoodArt
extends RefCounted
## Dibujos del barrio: casas de cinco tamaños, plaza, ayuntamiento, supermercado y tienda de ropa.
## Las casas se hornean con tools/bake_map.tscn en assets/maps/casa_<altura>_<variante>.scn.

const HOME: String = "res://assets/maps/casa_%d_%d.scn"
const LOOKS: int = 3
const WALLS: Array[String] = ["f6e3c0", "f3c9b0", "cfe0ee", "e6d8f0", "d6ebcf", "f7d98e"]
const ROOFS: Array[String] = ["b5563c", "7a4f8c", "3f6f9f", "a8452f", "4b7a55", "c9742a"]


static func _box(n: Node, s: Vector3, p: Vector3, c: Color) -> MeshInstance3D:
	return Build.slab(n, s, p, c)


static var _merged: Dictionary = {}


## Edificio del barrio con sus piezas fundidas en una sola malla: se monta una vez y luego se copia.
static func merged(id: String, wd: Vector2, level: int) -> Node3D:
	var key: String = "%s_%s_%d" % [id, str(wd), level]
	if not _merged.has(key):
		var raw := Node3D.new()
		match id:
			"supermercado":
				market(raw, wd, level)
			"ropa":
				boutique(raw, wd, level)
			"ayuntamiento":
				hall(raw, wd, level)
			"escuela":
				school(raw, wd, level)
			"bomberos":
				fire_house(raw, wd, level)
			_:
				SiteArt.solar(raw, wd)
		FaceFix.fix(raw)
		var ps := PackedScene.new()
		var b: Node3D = MeshBaker.bake(raw)
		for c: Node in b.get_children():
			c.owner = b
		ps.pack(b)
		b.free()
		raw.free()
		_merged[key] = ps
	return (_merged[key] as PackedScene).instantiate()


## Solar de casas ya horneado; si falta el archivo, se construye al vuelo.
static func home(tier: int, look: int) -> Node3D:
	var path: String = HOME % [tier, look % LOOKS]
	if ResourceLoader.exists(path):
		return (load(path) as PackedScene).instantiate()
	return build_home(tier, look % LOOKS)


static func build_home(tier: int, look: int) -> Node3D:
	var n := Node3D.new()
	_box(n, Vector3(11.7, 0.08, 11.7), Vector3.ZERO, Color("8ecb68") if tier < 3 else Color("cfc8b8"))
	match tier:
		0:
			_empty(n)
		1:
			for i: int in 2:
				_cottage(n, Vector3(-2.9 + i * 5.8, 0.08, -1.4), look + i * 2, 4.2)
				_garden(n, -2.9 + i * 5.8, look + i)
		2:
			for i: int in 3:
				_cottage(n, Vector3(-3.7 + i * 3.7, 0.08, -1.2), look + i, 3.6, 2)
				_garden(n, -3.7 + i * 3.7, look + i)
		3:
			_block(n, Vector3(0, 0.08, -1.0), Vector2(9.4, 5.6), 3, look)
		4:
			_block(n, Vector3(-1.4, 0.08, -1.2), Vector2(7.6, 5.4), 5, look)
			_cottage(n, Vector3(4.4, 0.08, -1.6), look + 3, 2.9, 2)
		_:
			_block(n, Vector3(-2.9, 0.08, -1.6), Vector2(5.0, 5.4), 7, look)
			_block(n, Vector3(3.0, 0.08, -0.6), Vector2(4.8, 5.0), 5, look + 1)
	if tier >= 3:
		_box(n, Vector3(11.0, 0.05, 1.8), Vector3(0, 0.08, 4.6), Color("8ecb68"))
		for i: int in 5:
			Kit.m3("tree" if i % 2 == 0 else "bush", n, Vector3(-4.6 + i * 2.3, 0.1, 4.7), 1.05 if i % 2 == 0 else 0.9, i * 1.3)
		for i: int in 2:
			SiteArt._car(n, Vector3(-2.2 + i * 4.4, 0.08, 3.0), 0.0, [Color("e8494f"), Color("2f74d8"), Color("f2c12e")][(look + i) % 3])
	elif tier > 0:
		for x: float in [-5.4, 5.4]:
			Kit.m3("tree", n, Vector3(x, 0.08, -4.9), 1.1, x)
	FaceFix.fix(n)
	return n


## Solar por ocupar: hierba y un cartel de obra.
static func _empty(n: Node3D) -> void:
	for i: int in 7:
		Kit.m3("bush", n, Vector3(-4.6 + i * 1.5, 0.08, -4.8 + (i % 3) * 0.5), 0.6, i)
	Build.cyl(n, 2.6, 0.03, Vector3(1.0, 0.08, -0.4), Color("c4a566"), -1.0, 16)
	for x: float in [-1.5, 1.5]:
		_box(n, Vector3(0.18, 1.8, 0.18), Vector3(x, 0.08, 4.0), Color("a8713c"))
	_box(n, Vector3(3.8, 1.3, 0.14), Vector3(0, 1.0, 4.05), Color("fff6e0"))
	_box(n, Vector3(3.8, 0.3, 0.16), Vector3(0, 2.0, 4.05), Color("2f9e62"))
	# Casita dibujada en el cartel
	_box(n, Vector3(0.9, 0.5, 0.05), Vector3(0, 1.15, 4.14), Color("e8824f"))
	var r := _box(n, Vector3(0.55, 0.55, 0.05), Vector3(0, 1.5, 4.13), Color("b5563c"))
	r.rotation.z = PI / 4.0


static func _garden(n: Node3D, x: float, v: int) -> void:
	_box(n, Vector3(0.9, 0.04, 3.4), Vector3(x, 0.08, 3.9), Color("e8d9b5"))
	for s: float in [-1.0, 1.0]:
		Kit.m3("bush", n, Vector3(x + s * 1.25, 0.08, 2.4), 0.7, v)
		for i: int in 2:
			Kit.m3(["fl_tulipan", "fl_margarita", "fl_rosa"][(v + i) % 3], n, Vector3(x + s * (0.75 + i * 0.5), 0.08, 3.7), 1.0)
		_box(n, Vector3(1.15, 0.5, 0.1), Vector3(x + s * 1.1, 0.08, 5.5), Color("fffaf0"))


## Franja de ventanas que solo se ve de noche.
static func _night(n: Node3D, s: Vector3, p: Vector3) -> void:
	var w := Kit.box3(n, s, p, Color("ffe08a"), true)
	w.visible = false
	w.add_to_group("night_window", true)


static func _window(n: Node3D, p: Vector3, s: Vector2, side: bool = false) -> void:
	_box(n, Vector3(0.06 if side else s.x + 0.16, s.y + 0.16, s.x + 0.16 if side else 0.06), p, Color("ffffff"))
	_box(n, Vector3(0.1 if side else s.x, s.y, s.x if side else 0.1), p + Vector3(0, 0.08, 0), Color("8fd0f2"))


static func _gable(n: Node3D, at: Vector3, w: float, d: float, col: Color, wall: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var r := _box(n, Vector3(w + 0.4, 0.2, d * 0.64), at + Vector3(0, 0.52, s * d * 0.26), col)
		r.rotation.x = s * 0.56
	_box(n, Vector3(w - 0.1, 0.55, d * 0.5), at, wall)
	_box(n, Vector3(w - 0.1, 0.5, d * 0.22), at + Vector3(0, 0.5, 0), wall)


static func _cottage(n: Node3D, at: Vector3, v: int, w: float, floors: int = 1) -> void:
	var wall := Color(WALLS[v % WALLS.size()])
	var d: float = 4.4
	var h: float = 2.1 * floors
	_box(n, Vector3(w, h, d), at, wall)
	_box(n, Vector3(w + 0.08, 0.35, d + 0.08), at, wall.darkened(0.25))
	_gable(n, at + Vector3(0, h, 0), w, d, Color(ROOFS[(v * 5 + 1) % ROOFS.size()]), wall)
	_box(n, Vector3(0.5, 1.3, 0.5), at + Vector3(w * 0.28, h + 0.5, -0.8), Color("b5603f"))
	var f: float = d / 2.0
	_box(n, Vector3(0.9, 1.45, 0.1), at + Vector3(-w * 0.22, 0, f), Color("7a4424"))
	_window(n, at + Vector3(w * 0.22, 0.85, f), Vector2(0.95, 0.75))
	for z: float in [-1.0, 1.0]:
		_window(n, at + Vector3(w / 2.0, 0.85, z), Vector2(0.8, 0.75), true)
	if floors > 1:
		for x: float in [-0.22, 0.22]:
			_window(n, at + Vector3(w * x, 2.75, f), Vector2(0.85, 0.75))
		for z: float in [-1.0, 1.0]:
			_window(n, at + Vector3(w / 2.0, 2.75, z), Vector2(0.8, 0.75), true)
	_night(n, Vector3(0.95, 0.75, 0.04), at + Vector3(w * 0.22, 0.93 + 0.375, f + 0.08))
	_night(n, Vector3(0.04, 0.75, 0.8), at + Vector3(w / 2.0 + 0.08, 0.93 + 0.375 + (1.9 if floors > 1 else 0.0), 1.0))


## Bloque de pisos con portal, balcones y azotea.
static func _block(n: Node3D, at: Vector3, s: Vector2, floors: int, v: int) -> void:
	var wall := Color(WALLS[v % WALLS.size()])
	var fh: float = 1.75
	var h: float = floors * fh
	_box(n, Vector3(s.x, h, s.y), at, wall)
	_box(n, Vector3(s.x + 0.1, fh - 0.15, s.y + 0.1), at, wall.darkened(0.22))
	_box(n, Vector3(s.x + 0.3, 0.3, s.y + 0.3), at + Vector3(0, h, 0), Color(ROOFS[v % ROOFS.size()]))
	var f: float = s.y / 2.0
	var cols: int = maxi(3, int(s.x / 1.7))
	for y: int in range(1, floors):
		for i: int in cols:
			var x: float = (i - (cols - 1) / 2.0) * (s.x - 0.8) / cols
			_window(n, at + Vector3(x, y * fh + 0.4, f), Vector2(0.8, 0.85))
			if i % 2 == (y + v) % 2:
				_box(n, Vector3(1.25, 0.1, 0.7), at + Vector3(x, y * fh + 0.1, f + 0.35), Color("ffffff"))
				_box(n, Vector3(1.25, 0.45, 0.06), at + Vector3(x, y * fh + 0.2, f + 0.68), Color(ROOFS[v % ROOFS.size()]))
		for z: float in [-1.0, 1.0]:
			_window(n, at + Vector3(s.x / 2.0, y * fh + 0.4, z * s.y * 0.25), Vector2(0.85, 0.85), true)
	for y: int in range(1, floors, 2):
		var x2: float = (((y + v) % cols) - (cols - 1) / 2.0) * (s.x - 0.8) / cols
		_night(n, Vector3(0.8, 0.85, 0.04), at + Vector3(x2, y * fh + 0.905, f + 0.08))
		_night(n, Vector3(0.04, 0.85, 0.85), at + Vector3(s.x / 2.0 + 0.08, y * fh + 0.905, (1.0 if y % 4 == 1 else -1.0) * s.y * 0.25))
	_box(n, Vector3(1.5, 1.4, 0.1), at + Vector3(0, 0, f + 0.04), Color("7a4424"))
	_box(n, Vector3(1.1, 1.1, 0.14), at + Vector3(0, 0.1, f + 0.04), Color("a8e4ff"))
	_box(n, Vector3(2.2, 0.14, 0.9), at + Vector3(0, 1.5, f + 0.4), Color(ROOFS[(v + 2) % ROOFS.size()]))
	for x: float in [-s.x * 0.36, s.x * 0.36]:
		_window(n, at + Vector3(x, 0.4, f + 0.05), Vector2(1.0, 0.8))
	# Azotea: caseta, depósito y tendedero
	_box(n, Vector3(1.5, 1.0, 1.4), at + Vector3(-s.x * 0.22, h + 0.3, -s.y * 0.18), wall.lightened(0.2))
	Build.cyl(n, 0.45, 0.9, at + Vector3(s.x * 0.28, h + 0.3, -s.y * 0.2), Color("9fb4c8"), -1.0, 12)
	for i: int in 3:
		_box(n, Vector3(0.4, 0.45, 0.04), at + Vector3(-0.3 + i * 0.55, h + 0.75, s.y * 0.25), Color(["ffffff", "ff8fa0", "8ec6ff"][i]))
	_box(n, Vector3(1.9, 0.04, 0.04), at + Vector3(0.25, h + 1.2, s.y * 0.25), Color("5d6679"))
	for x: float in [-0.7, 1.2]:
		_box(n, Vector3(0.06, 0.95, 0.06), at + Vector3(x, h + 0.3, s.y * 0.25), Color("5d6679"))


## Plaza: fuente, parque infantil, bancos y quiosco.
static func plaza(n: Node3D, wd: Vector2) -> void:
	_box(n, Vector3(wd.x, 0.08, wd.y), Vector3.ZERO, Color("e9d8b4"))
	for x: float in [-1.0, 1.0]:
		_box(n, Vector3(2.4, 0.1, 3.0), Vector3(x * 3.4, 0.08, -3.1), Color("86cf60"))
		Kit.m3("tree", n, Vector3(x * 3.9, 0.15, -3.8), 1.15, x)
		Kit.m3("tree", n, Vector3(x * 2.8, 0.15, -2.6), 0.95, x * 2.0)
	Build.cyl(n, 1.7, 0.45, Vector3(0, 0.08, -0.6), Color("d3cabb"), -1.0, 22)
	Build.cyl(n, 1.45, 0.06, Vector3(0, 0.5, -0.6), Color("4fc3ff"), -1.0, 22)
	Build.cyl(n, 0.3, 1.2, Vector3(0, 0.5, -0.6), Color("eee6d8"), 0.2, 10)
	Build.cyl(n, 0.75, 0.16, Vector3(0, 1.6, -0.6), Color("eee6d8"), -1.0, 16)
	Build.cyl(n, 0.6, 0.05, Vector3(0, 1.76, -0.6), Color("8fdcff"), -1.0, 16)
	for a: Array in [[-2.7, -0.6, PI / 2.0], [2.7, -0.6, PI / 2.0], [0.0, 2.0, 0.0]]:
		var b := Node3D.new()
		n.add_child(b)
		b.position = Vector3(a[0], 0.08, a[1])
		b.rotation.y = a[2]
		_box(b, Vector3(1.5, 0.12, 0.45), Vector3(0, 0.32, 0), Color("b07a45"))
		for x: float in [-0.55, 0.55]:
			_box(b, Vector3(0.12, 0.32, 0.4), Vector3(x, 0, 0), Color("5d6679"))
	# Tobogán y columpio
	_box(n, Vector3(3.4, 0.05, 2.6), Vector3(-3.0, 0.08, 3.4), Color("f7b57a"))
	_box(n, Vector3(0.8, 1.3, 0.8), Vector3(-4.0, 0.1, 3.4), Color("ffc21f"))
	var sl := _box(n, Vector3(1.9, 0.1, 0.6), Vector3(-2.8, 0.7, 3.4), Color("e8494f"))
	sl.rotation.z = -0.62
	# Quiosco
	Build.cyl(n, 1.1, 1.5, Vector3(3.2, 0.08, 3.2), Color("2f9e62"), -1.0, 8)
	Build.cyl(n, 1.5, 0.9, Vector3(3.2, 1.55, 3.2), Color("f6ead2"), 0.12, 8)
	_box(n, Vector3(1.0, 0.6, 0.1), Vector3(3.2, 0.7, 4.25), Color("fff6e0"))


## Ayuntamiento: fachada con columnas y balcón; sube con reloj, alas y cúpula.
static func hall(n: Node3D, wd: Vector2, level: int) -> void:
	_box(n, Vector3(wd.x - 0.3, 0.08, wd.y - 0.3), Vector3.ZERO, Color("e0d6c2"))
	var stone := Color("f7ecd4")
	var trim := Color("c9a877")
	var roof := Color("a8452f")
	var zc: float = -1.7
	var w: float = 5.6 if level < 2 else 6.4
	var h: float = 3.2 if level < 3 else 4.4
	var d: float = 4.4
	var f: float = zc + d / 2.0
	if level >= 4:
		for s: float in [-1.0, 1.0]:
			_box(n, Vector3(2.9, h - 1.0, d - 0.8), Vector3(s * (w / 2.0 + 1.35), 0.08, zc), stone.darkened(0.04))
			_box(n, Vector3(3.1, 0.25, d - 0.6), Vector3(s * (w / 2.0 + 1.35), h - 0.92, zc), roof)
			for y: float in [0.7, 2.2]:
				if y < h - 1.8:
					for x: float in [-0.7, 0.7]:
						_window(n, Vector3(s * (w / 2.0 + 1.35) + x, y, zc + d / 2.0 - 0.4), Vector2(0.7, 0.9))
	_box(n, Vector3(w, h, d), Vector3(0, 0.08, zc), stone)
	_box(n, Vector3(w + 0.2, 0.5, d + 0.2), Vector3(0, 0.08, zc), trim)
	_box(n, Vector3(w + 0.3, 0.3, d + 0.3), Vector3(0, h + 0.08, zc), trim)
	# Escalinata, columnas y frontón
	for i: int in 3:
		_box(n, Vector3(4.0 - i * 0.3, 0.16, 1.9 - i * 0.35), Vector3(0, 0.08 + i * 0.16, f + 0.75 - i * 0.1), Color("d9cfbb").lightened(i * 0.05))
	for i: int in 4:
		Build.cyl(n, 0.19, h - 1.0, Vector3(-1.5 + i * 1.0, 0.56, f + 0.8), Color("ffffff"), 0.16, 10)
	_box(n, Vector3(3.8, 0.35, 1.3), Vector3(0, h - 0.45, f + 0.5), stone.lightened(0.2))
	for s: float in [-1.0, 1.0]:
		var p := _box(n, Vector3(2.15, 0.18, 1.4), Vector3(s * 0.95, h + 0.32, f + 0.5), roof)
		p.rotation.z = -s * 0.4
	_box(n, Vector3(2.2, 0.45, 1.1), Vector3(0, h - 0.1, f + 0.5), stone.lightened(0.2))
	_box(n, Vector3(1.2, 1.7, 0.1), Vector3(0, 0.56, f + 0.02), Color("7a4424"))
	for s: float in [-1.0, 1.0]:
		for y: float in [0.8] if h < 4.0 else [0.8, 2.6]:
			_window(n, Vector3(s * (w / 2.0 - 0.6), y, f), Vector2(0.65, 1.0))
	for y: float in [0.8] if h < 4.0 else [0.8, 2.6]:
		for z: float in [-1.2, 0.0, 1.2]:
			if level < 4:
				_window(n, Vector3(w / 2.0, y, zc + z), Vector2(0.7, 1.0), true)
	var top: float = h + 0.38
	if level >= 2:
		# Torre del reloj
		var th: float = 1.9 if level < 3 else 2.7
		_box(n, Vector3(1.7, th, 1.7), Vector3(0, top, zc), stone)
		_box(n, Vector3(1.9, 0.2, 1.9), Vector3(0, top + th, zc), trim)
		if level >= 3:
			for r: Array in [[Vector3(0, top + th - 0.85, zc + 0.87), 0.0], [Vector3(0.87, top + th - 0.85, zc), PI / 2.0]]:
				var ck := Node3D.new()
				n.add_child(ck)
				ck.position = r[0]
				ck.rotation.y = r[1]
				var face := Build.cyl(ck, 0.58, 0.08, Vector3.ZERO, Color("ffffff"), -1.0, 20)
				face.rotation.x = PI / 2.0
				_box(ck, Vector3(0.07, 0.42, 0.06), Vector3(0, 0, 0.06), Kit.NAVY)
				_box(ck, Vector3(0.32, 0.07, 0.06), Vector3(0.14, -0.03, 0.06), Kit.NAVY)
		if level >= 5:
			var dm := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 1.05
			sm.height = 2.1
			sm.radial_segments = 16
			sm.rings = 8
			var mt := StandardMaterial3D.new()
			mt.albedo_color = Color("d9a21f")
			sm.material = mt
			dm.mesh = sm
			dm.position = Vector3(0, top + th + 0.2, zc)
			n.add_child(dm)
			Build.cyl(n, 0.07, 1.2, Vector3(0, top + th + 1.2, zc), Color("eef1f8"), -1.0, 6)
		else:
			Build.cyl(n, 1.35, 1.2, Vector3(0, top + th + 0.2, zc), roof, 0.05, 4).rotation.y = PI / 4.0
	else:
		Build.cyl(n, 0.06, 1.9, Vector3(0, top, zc), Color("eef1f8"), -1.0, 6)
		_box(n, Vector3(1.0, 0.6, 0.05), Vector3(0.52, top + 1.2, zc), Color("2f9e62"))
	# Jardín y banderas
	for s: float in [-1.0, 1.0]:
		_box(n, Vector3(3.2, 0.1, 2.0), Vector3(s * (wd.x / 2.0 - 2.1), 0.08, wd.y / 2.0 - 1.5), Color("86cf60"))
		Kit.m3("tree", n, Vector3(s * (wd.x / 2.0 - 1.2), 0.15, wd.y / 2.0 - 1.5), 0.85, s)
		Kit.m3("bush", n, Vector3(s * (wd.x / 2.0 - 2.9), 0.15, wd.y / 2.0 - 1.5), 0.8, s)
		Build.cyl(n, 0.05, 3.0, Vector3(s * 2.6, 0.08, wd.y / 2.0 - 1.2), Color("eef1f8"), -1.0, 6)
		_box(n, Vector3(0.9, 0.55, 0.04), Vector3(s * 2.6 + 0.47, 2.5, wd.y / 2.0 - 1.2), Color("e8494f") if s < 0.0 else Color("ffc928"))


## Supermercado: nave baja con escaparate, carros y cajas de fruta.
static func market(n: Node3D, wd: Vector2, level: int) -> void:
	_box(n, Vector3(wd.x - 0.3, 0.08, wd.y - 0.3), Vector3.ZERO, Color("b7bdc9"))
	var w: float = minf(wd.x - 1.2, 6.4 + level * 0.55)
	var d: float = 5.0
	var h: float = 2.8
	var zc: float = -wd.y / 2.0 + 0.5 + d / 2.0
	var f: float = zc + d / 2.0
	var green := Color("2f9e62")
	_box(n, Vector3(w, h, d), Vector3(0, 0.08, zc), Color("f5f1e6"))
	_box(n, Vector3(w + 0.1, 0.55, d + 0.1), Vector3(0, 0.08, zc), green)
	_box(n, Vector3(w + 0.3, 0.3, d + 0.3), Vector3(0, h + 0.08, zc), green.darkened(0.25))
	var top: float = h + 0.38
	if level >= 5:
		_box(n, Vector3(w * 0.62, 1.9, d - 1.4), Vector3(-w * 0.12, top, zc - 0.3), Color("f5f1e6"))
		_box(n, Vector3(w * 0.5, 0.9, 0.08), Vector3(-w * 0.12, top + 0.5, zc - 0.3 + (d - 1.4) / 2.0), Color("8fd0f2"))
		_box(n, Vector3(w * 0.62 + 0.2, 0.2, d - 1.2), Vector3(-w * 0.12, top + 1.9, zc - 0.3), green)
	elif level >= 3:
		for i: int in 2:
			_box(n, Vector3(1.1, 0.7, 1.1), Vector3(-1.6 + i * 2.6, top, zc - 0.6), Color("cfd6e2"))
	# Escaparate con estantes y puerta corredera
	_box(n, Vector3(w * 0.56, 1.55, 0.1), Vector3(-w * 0.18, 0.7, f), Color("a8e4ff"))
	for i: int in 5:
		Kit.m3(["drink_leche", "p_conserva", "drink_zumo", "p_detergente", "loaf"][i], n, Vector3(-w * 0.4 + i * w * 0.11, 0.72, f + 0.14), 0.75, 0.3)
	_box(n, Vector3(w * 0.26, 1.85, 0.1), Vector3(w * 0.3, 0.08, f), Color("33405f"))
	_box(n, Vector3(w * 0.23, 1.7, 0.14), Vector3(w * 0.3, 0.1, f), Color("bfeaff"))
	CafeArt.awning(n, w + 0.1, Vector3(0, 2.45, f), green, Color("ffffff"), 0.9)
	StreetArt._sign(n, "SÚPER", Vector3(-w * 0.12, 2.95, f + 0.1), 3.8, green.darkened(0.2), Color("fff8e0"))
	# Carro de la compra gigante en el tejado
	var ct := Node3D.new()
	n.add_child(ct)
	ct.position = Vector3(w * 0.33, top, zc + 1.2)
	ct.rotation.y = 0.35
	_box(ct, Vector3(1.9, 0.14, 1.1), Vector3(0, 0.45, 0), Color("ffc21f"))
	for z: float in [-0.55, 0.55]:
		_box(ct, Vector3(1.9, 0.8, 0.1), Vector3(0, 0.55, z), Color("ffc21f"))
		for x: float in [-0.65, 0.65]:
			Build.cyl(ct, 0.2, 0.3, Vector3(x, 0.05, z), Color("33405f"), -1.0, 10)
	for x: float in [-0.95, 0.95]:
		_box(ct, Vector3(0.1, 0.8, 1.1), Vector3(x, 0.55, 0), Color("ffc21f"))
	_box(ct, Vector3(0.12, 0.12, 1.2), Vector3(-1.25, 1.5, 0), Color("e8494f"))
	Kit.m3("drink_leche", ct, Vector3(-0.45, 0.6, 0), 1.9)
	Kit.m3("loaf", ct, Vector3(0.4, 1.0, 0.1), 2.0, 0.4)
	# Fruta en la acera y carros
	for i: int in mini(3, 1 + level / 2):
		var x: float = -w * 0.36 + i * 1.7
		_box(n, Vector3(1.4, 0.6, 0.8), Vector3(x, 0.08, f + 1.5), Color("a8713c"))
		for j: int in 6:
			Kit.m3(["tomato", "lettuce", "p_huevo"][i], n, Vector3(x - 0.45 + (j % 3) * 0.45, 0.66, f + 1.32 + (j / 3) * 0.36), 0.8)
	for i: int in 3:
		var cx: float = w * 0.3 + i * 0.35
		_box(n, Vector3(0.7, 0.4, 0.5), Vector3(cx, 0.45, f + 1.6 + i * 0.12), Color("c3cad8"))
		_box(n, Vector3(0.06, 0.4, 0.5), Vector3(cx + 0.38, 0.75, f + 1.6 + i * 0.12), Color("e8494f"))
	if level >= 4:
		for i: int in 2:
			SiteArt._car(n, Vector3(-wd.x / 2.0 + 1.7 + i * 3.1, 0.08, wd.y / 2.0 - 1.0), 0.0, [Color("e8494f"), Color("2f74d8")][i])


## Tienda de ropa: fachada de color, maniquíes en el escaparate y percha en el tejado.
static func boutique(n: Node3D, wd: Vector2, level: int) -> void:
	_box(n, Vector3(wd.x - 0.3, 0.08, wd.y - 0.3), Vector3.ZERO, Color("e6cfe0"))
	var w: float = minf(wd.x - 1.4, 5.8 + level * 0.5)
	var d: float = 4.6
	var h: float = 3.0
	var zc: float = -wd.y / 2.0 + 0.5 + d / 2.0
	var f: float = zc + d / 2.0
	var pink := Color("b0479b")
	_box(n, Vector3(w, h, d), Vector3(0, 0.08, zc), Color("fbe6f2"))
	_box(n, Vector3(w + 0.1, 0.5, d + 0.1), Vector3(0, 0.08, zc), pink)
	var top: float = h + 0.08
	if level >= 3:
		_box(n, Vector3(w, 2.1, d), Vector3(0, top, zc), Color("f3cfe4"))
		for i: int in 3:
			_window(n, Vector3((i - 1) * w * 0.3, top + 0.5, f), Vector2(1.1, 1.1))
			_window(n, Vector3(w / 2.0, top + 0.5, zc - 1.4 + i * 1.4), Vector2(0.9, 1.1), true)
		top += 2.1
	_box(n, Vector3(w + 0.3, 0.3, d + 0.3), Vector3(0, top, zc), pink.darkened(0.2))
	top += 0.3
	var panes: int = 1 if level < 4 else 2
	for i: int in panes:
		var x: float = -w * 0.2 if panes == 1 else (-w * 0.32 + i * w * 0.64)
		var pw: float = w * 0.5 if panes == 1 else w * 0.29
		_box(n, Vector3(pw, 1.75, 0.1), Vector3(x, 0.6, f), Color("bfe6ff"))
		for j: int in 2:
			mannequin(n, Vector3(x + (j - 0.5) * pw * 0.5, 0.6, f + 0.2), 0.62, Color(["e8494f", "2f74d8", "ffc21f", "3fae6a"][(i * 2 + j) % 4]), Color(["33405f", "8a5a2b", "33405f", "7a4f8c"][(i + j) % 4]))
	_box(n, Vector3(1.2, 1.95, 0.1), Vector3(w * 0.32 if panes == 1 else 0.0, 0.08, f), Color("7a2f6b"))
	_box(n, Vector3(0.85, 1.35, 0.14), Vector3(w * 0.32 if panes == 1 else 0.0, 0.5, f), Color("ffe3f3"))
	CafeArt.awning(n, w + 0.1, Vector3(0, 2.55, f), pink, Color("ffe9f6"), 0.9)
	StreetArt._sign(n, "MODA", Vector3(0, 3.35, f + 0.25), 3.6, pink.darkened(0.15), Color("fff4fb"))
	var big: Node3D = Kit.m3("p_camiseta", n, Vector3(w * 0.05, top + 0.1, zc + 0.4), 3.2, 0.2)
	big.name = "Emblem"
	# Percheros en la calle
	for i: int in mini(2, level):
		var rx: float = -w * 0.3 + i * 3.4
		for x: float in [-0.8, 0.8]:
			_box(n, Vector3(0.07, 1.2, 0.07), Vector3(rx + x, 0.08, f + 1.7), Color("5d6679"))
		_box(n, Vector3(1.7, 0.07, 0.07), Vector3(rx, 1.25, f + 1.7), Color("5d6679"))
		for j: int in 5:
			_box(n, Vector3(0.14, 0.75, 0.5), Vector3(rx - 0.6 + j * 0.3, 0.46, f + 1.7), Color(["e8494f", "ffc21f", "3f9be8", "3fae6a", "ff8fb8"][(j + i) % 5]))
	Kit.m3("person_%d" % ((level + 2) % 6), n, Vector3(1.9, 0.08, f + 2.4), Kit.FOLK, PI)


static func mannequin(n: Node3D, at: Vector3, s: float, top: Color, low: Color) -> void:
	var m := Node3D.new()
	n.add_child(m)
	m.position = at
	m.scale = Vector3.ONE * s
	Build.cyl(m, 0.4, 0.08, Vector3.ZERO, Color("8d98b8"), -1.0, 12)
	Build.cyl(m, 0.26, 0.9, Vector3(0, 0.08, 0), low, 0.3, 10)
	Build.cyl(m, 0.36, 0.85, Vector3(0, 0.95, 0), top, 0.28, 10)
	for x: float in [-1.0, 1.0]:
		var a := _box(m, Vector3(0.2, 0.75, 0.2), Vector3(x * 0.45, 1.0, 0), top.darkened(0.08))
		a.rotation.z = x * 0.2
	Build.cyl(m, 0.1, 0.2, Vector3(0, 1.78, 0), Color("f1dcc6"), -1.0, 8)
	Build.cyl(m, 0.22, 0.45, Vector3(0, 1.95, 0), Color("f1dcc6"), 0.18, 10)


# ---------------------------------------------------------------- por dentro
static func _room(n: Node3D, a: Color, b: Color, wall: Color, low: Color) -> void:
	_box(n, Vector3(40, 0.2, 40), Vector3(0, -0.32, 0), a.darkened(0.12))
	for x: int in 10:
		for z: int in 11:
			_box(n, Vector3(1.3, 0.1, 1.3), Vector3(-5.85 + x * 1.3, -0.1, -4.5 + z * 1.3), a if (x + z) % 2 == 0 else b)
	_box(n, Vector3(13.4, 5.2, 0.3), Vector3(0, 0, -5.2), wall)
	_box(n, Vector3(13.4, 1.2, 0.36), Vector3(0, 0, -5.2), low)


static func market_room(n: Node3D, level: int) -> void:
	_room(n, Color("f2f5f8"), Color("d5e6dc"), Color("e4f3e8"), Color("2f9e62"))
	var goods: Array[String] = ["drink_leche", "loaf", "p_conserva", "drink_zumo", "p_detergente", "p_yogur", "drink_aceite", "p_huevo"]
	for r: int in 3 + (1 if level >= 3 else 0):
		_box(n, Vector3(11.0, 0.1, 0.8), Vector3(0, 0.9 + r * 1.0, -4.75), Color("9aa8bd"))
		for j: int in 15:
			Kit.m3(goods[(j / 2 + r * 2) % goods.size()], n, Vector3(-5.1 + j * 0.73, 1.0 + r * 1.0, -4.65), 0.95, 0.3)
	# Neveras a los lados
	for s: float in [-1.0, 1.0]:
		if level >= (2 if s < 0.0 else 4):
			_box(n, Vector3(1.5, 2.7, 3.0), Vector3(s * 5.7, 0, -1.9), Color("e8eef6"))
			_box(n, Vector3(0.08, 2.2, 2.7), Vector3(s * 4.93, 0.3, -1.9), Color("a8dcf5"))
			for i: int in 6:
				Kit.m3("p_helado" if s > 0.0 else "p_yogur", n, Vector3(s * 4.8, 0.6 + (i / 3) * 0.95, -2.8 + (i % 3) * 0.9), 0.9)
	StreetArt._counter(n, Color("2f9e62"), Color("eef3f8"))
	_box(n, Vector3(4.6, 0.04, 0.7), Vector3(-1.4, 1.17, -1.9), Color("33405f"))
	for j: int in 4:
		Kit.m3(goods[j], n, Vector3(-3.1 + j * 1.0, 1.21, -1.9), 0.95, 0.3)
	StreetArt._register(n)
	for e: Array in [[Vector3(-4.6, 0, 3.4), "tomato"], [Vector3(4.6, 0, 3.4), "lettuce"]]:
		_box(n, Vector3(2.0, 0.9, 1.4), e[0], Color("a8713c"))
		for j: int in 12:
			Kit.m3(str(e[1]), n, (e[0] as Vector3) + Vector3(-0.72 + (j % 4) * 0.48, 0.88, -0.45 + (j / 4) * 0.45), 1.1)


static func boutique_room(n: Node3D, level: int) -> void:
	_room(n, Color("fff3fa"), Color("f3d3e6"), Color("fbe0ef"), Color("b0479b"))
	var cols: Array[String] = ["e8494f", "ffc21f", "3f9be8", "3fae6a", "ff8fb8", "7a4f8c", "f2f2f2", "33405f"]
	for s: float in [-1.0, 1.0]:
		for y: float in ([3.1] if level < 3 else [1.6, 3.4]):
			_box(n, Vector3(4.0, 0.08, 0.08), Vector3(s * 3.9, y, -4.6), Color("8d98b8"))
			for j: int in 9:
				_box(n, Vector3(0.16, 1.1, 0.7), Vector3(s * 3.9 - 1.7 + j * 0.42, y - 1.15, -4.6), Color(cols[(j + int(y)) % cols.size()]))
	# Espejo
	_box(n, Vector3(2.2, 3.2, 0.14), Vector3(0, 0.6, -4.98), Color("d9a21f"))
	_box(n, Vector3(1.9, 2.9, 0.16), Vector3(0, 0.75, -4.97), Color("cfeaf8"))
	StreetArt._counter(n, Color("b0479b"), Color("fff0f8"))
	for j: int in 4:
		Kit.m3(["p_camiseta", "p_gorra", "p_vaquero", "p_sudadera"][j], n, Vector3(-3.8 + j * 1.5, 1.17, -1.9), 1.25, 0.3)
	StreetArt._register(n)
	for i: int in 2 + (2 if level >= 4 else 0):
		mannequin(n, Vector3((-1.0 if i % 2 == 0 else 1.0) * 4.9, 0, 2.6 + (i / 2) * 2.6), 1.25, Color(cols[i]), Color(cols[7 - i]))


## Escuela de oficios: aulario amarillo, patio con prácticas y un engranaje en el tejado.
static func school(n: Node3D, wd: Vector2, level: int) -> void:
	_box(n, Vector3(wd.x - 0.3, 0.08, wd.y - 0.3), Vector3.ZERO, Color("dccfb4"))
	var blue := Color("2f74d8")
	var w: float = 7.4 + (0.8 if level >= 2 else 0.0)
	var d: float = 4.2
	var fh: float = 2.0
	var floors: int = 1 if level < 2 else 2
	var h: float = fh * floors + 0.7
	var zc: float = -wd.y / 2.0 + 0.5 + d / 2.0
	var f: float = zc + d / 2.0
	_box(n, Vector3(w, h, d), Vector3(0, 0.08, zc), Color("ffdf8f"))
	_box(n, Vector3(w + 0.1, 0.45, d + 0.1), Vector3(0, 0.08, zc), blue)
	_box(n, Vector3(w + 0.3, 0.28, d + 0.3), Vector3(0, h + 0.08, zc), blue)
	for y: int in floors:
		for i: int in 5:
			if y > 0 or i != 2:
				_window(n, Vector3((i - 2) * w * 0.19, 0.75 + y * fh, f), Vector2(1.0, 0.9))
		for z: float in [-1.0, 1.0]:
			_window(n, Vector3(w / 2.0, 0.75 + y * fh, zc + z), Vector2(1.0, 0.9), true)
	_box(n, Vector3(1.5, 1.6, 0.12), Vector3(0, 0.08, f + 0.02), Color("7a4424"))
	_box(n, Vector3(2.3, 0.16, 1.0), Vector3(0, 1.75, f + 0.45), blue)
	StreetArt._sign(n, "ESCUELA", Vector3(0, h - 0.4, f + 0.14), 4.2, blue.darkened(0.15), Color("fff8e0"))
	# Engranaje de pie en el tejado
	var top: float = h + 0.36
	var at := Vector3(w * 0.26, top + 1.35, zc)
	_box(n, Vector3(0.5, 0.6, 0.4), Vector3(at.x, top, zc), Color("8d98b8"))
	for e: Array in [[0.85, 0.35, "c3cad8", 18], [0.34, 0.42, "ff9f1c", 14]]:
		var disc := Build.cyl(n, e[0], e[1], Vector3.ZERO, Color(str(e[2])), -1.0, int(e[3]))
		disc.rotation.x = PI / 2.0
		disc.position = at
	for i: int in 8:
		_box(n, Vector3(0.36, 0.36, 0.35), at + Vector3(cos(i * PI / 4.0) * 0.95, sin(i * PI / 4.0) * 0.95 - 0.18, 0), Color("c3cad8"))
	if level >= 3:
		# Nave taller con portón
		var tc := Vector3(wd.x / 2.0 - 2.0, 0.08, 2.6)
		_box(n, Vector3(3.2, 2.6, 3.4), tc, Color("f3c9b0"))
		_box(n, Vector3(3.4, 0.25, 3.6), tc + Vector3(0, 2.6, 0), Color("e8824f"))
		_box(n, Vector3(2.2, 1.9, 0.1), tc + Vector3(0, 0, 1.72), Color("8d98b8"))
	# Patio: banco de trabajo, alumnos y árboles
	_box(n, Vector3(2.4, 0.14, 1.0), Vector3(-2.6, 0.85, 2.4), Color("b07a45"))
	for x: float in [-3.6, -1.6]:
		_box(n, Vector3(0.16, 0.8, 0.8), Vector3(x, 0.08, 2.4), Color("5d6679"))
	Kit.m3("box", n, Vector3(-3.1, 0.99, 2.4), 0.6)
	_box(n, Vector3(0.7, 0.35, 0.4), Vector3(-2.0, 0.99, 2.4), Color("e8494f"))
	for x: float in [-wd.x / 2.0 + 0.9, 0.9]:
		Kit.m3("tree", n, Vector3(x, 0.08, wd.y / 2.0 - 1.0), 0.85, x)
	for i: int in 3:
		Kit.m3("person_%d" % ((i * 2 + 1) % 6), n, Vector3(-3.4 + i * 1.1, 0.08, 3.6), Kit.FOLK, PI + i * 0.4)


## Parque de bomberos: cocheras rojas, camión y torre de prácticas.
static func fire_house(n: Node3D, wd: Vector2, level: int) -> void:
	_box(n, Vector3(wd.x - 0.3, 0.08, wd.y - 0.3), Vector3.ZERO, Color("b7bdc9"))
	var red := Color("d8343f")
	var white := Color("f5f1e6")
	var bays: int = mini(3, level + 1)
	var bw: float = 2.1
	var w: float = bays * bw + 0.6
	var d: float = 4.4
	var h: float = 3.1
	var zc: float = -wd.y / 2.0 + 0.5 + d / 2.0
	var f: float = zc + d / 2.0
	var xc: float = -wd.x / 2.0 + 0.5 + w / 2.0
	_box(n, Vector3(w, h, d), Vector3(xc, 0.08, zc), red)
	_box(n, Vector3(w + 0.1, 0.35, d + 0.1), Vector3(xc, 0.08, zc), white)
	_box(n, Vector3(w + 0.25, 0.3, d + 0.25), Vector3(xc, h + 0.08, zc), white)
	for i: int in bays:
		var x: float = xc + (i - (bays - 1) / 2.0) * bw
		_box(n, Vector3(1.75, 2.0, 0.1), Vector3(x, 0.08, f), white)
		for j: int in 4:
			_box(n, Vector3(1.55, 0.4, 0.14), Vector3(x, 0.14 + j * 0.46, f), Color("c3cad8"))
	var top: float = h + 0.38
	if level >= 2:
		_box(n, Vector3(w * 0.66, 1.8, d - 1.0), Vector3(xc - w * 0.14, top, zc - 0.2), red.lightened(0.12))
		_box(n, Vector3(w * 0.66 + 0.2, 0.22, d - 0.8), Vector3(xc - w * 0.14, top + 1.8, zc - 0.2), white)
		for i: int in 3:
			_window(n, Vector3(xc - w * 0.14 + (i - 1) * w * 0.2, top + 0.45, zc - 0.2 + (d - 1.0) / 2.0), Vector2(0.85, 0.85))
	StreetArt._sign(n, "BOMBEROS", Vector3(xc, 2.65, f + 0.14), 4.0, white, red.darkened(0.15))
	# Torre
	var th: float = 4.4 + level * 0.9
	var tx: float = wd.x / 2.0 - 1.35
	_box(n, Vector3(1.7, th, 1.7), Vector3(tx, 0.08, zc - 0.7), Color("e8d9c0"))
	_box(n, Vector3(1.95, 0.3, 1.95), Vector3(tx, th + 0.08, zc - 0.7), red)
	for y: int in int(th / 1.4):
		_window(n, Vector3(tx, 0.7 + y * 1.35, zc + 0.15), Vector2(0.7, 0.75))
		_window(n, Vector3(tx + 0.85, 0.7 + y * 1.35, zc - 0.7), Vector2(0.7, 0.75), true)
	Build.cyl(n, 0.28, 0.4, Vector3(tx, th + 0.38, zc - 0.7), Color("3f9be8"), 0.2, 12)
	engine(n, Vector3(xc - 0.2, 0.08, f + 1.9), 0.0, 0.8)
	if level >= 3:
		engine(n, Vector3(xc + 0.6, 0.08, f + 3.6), 0.0, 0.66)
	Kit.m3("person_4", n, Vector3(tx - 0.2, 0.08, f + 1.6), Kit.FOLK, 0.4)


## Camión de bomberos con escalera.
static func engine(n: Node3D, at: Vector3, rot: float, s: float) -> void:
	var t := Node3D.new()
	n.add_child(t)
	t.position = at
	t.rotation.y = rot
	t.scale = Vector3.ONE * s
	var red := Color("e02f3a")
	_box(t, Vector3(4.2, 0.35, 1.5), Vector3(0, 0.35, 0), Color("33405f"))
	_box(t, Vector3(2.8, 1.1, 1.5), Vector3(-0.7, 0.7, 0), red)
	_box(t, Vector3(2.82, 0.16, 1.54), Vector3(-0.7, 1.05, 0), Color("ffffff"))
	_box(t, Vector3(1.3, 1.35, 1.5), Vector3(1.45, 0.7, 0), red)
	_box(t, Vector3(0.8, 0.6, 1.54), Vector3(1.65, 1.3, 0), Color("a8dcf5"))
	_box(t, Vector3(0.06, 0.6, 1.2), Vector3(2.1, 1.3, 0), Color("a8dcf5"))
	_box(t, Vector3(0.35, 0.2, 0.9), Vector3(1.35, 2.05, 0), Color("3f9be8"))
	for z: float in [-0.3, 0.3]:
		_box(t, Vector3(3.3, 0.1, 0.1), Vector3(-0.5, 1.95, z), Color("eef1f8"))
	for i: int in 7:
		_box(t, Vector3(0.08, 0.08, 0.6), Vector3(-1.95 + i * 0.48, 1.95, 0), Color("eef1f8"))
	for x: float in [-1.4, 1.3]:
		for z: float in [-0.75, 0.75]:
			var wh := Build.cyl(t, 0.42, 0.25, Vector3.ZERO, Color("22283a"), -1.0, 14)
			wh.rotation.x = PI / 2.0
			wh.position = Vector3(x, 0.42, z)
