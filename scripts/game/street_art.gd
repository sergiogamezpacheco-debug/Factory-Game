class_name StreetArt
extends RefCounted
## Panadería y food truck: edificios del mapa y locales por dentro.


static func _box(n: Node, s: Vector3, p: Vector3, c: Color) -> MeshInstance3D:
	return Build.slab(n, s, p, c)


static func _sign(n: Node3D, t: String, at: Vector3, w: float, ink: Color, bg: Color) -> void:
	var sg := Node3D.new()
	n.add_child(sg)
	sg.position = at
	sg.rotation.x = -0.5
	_box(sg, Vector3(w, 0.95, 0.12), Vector3.ZERO, ink.darkened(0.35))
	_box(sg, Vector3(w - 0.2, 0.8, 0.14), Vector3(0, 0.075, 0), bg)
	var l := Kit.label3(sg, t, Vector3(0, 0.48, 0.09), 104, ink)
	l.outline_size = 0


## Panadería: casa de ladrillo con chimenea; crece con el nivel. La calle queda en +z.
static func bakery(n: Node3D, wd: Vector2, level: int) -> void:
	_box(n, Vector3(wd.x - 0.3, 0.08, wd.y - 0.3), Vector3.ZERO, Color("dccaa8"))
	var w: float = minf(wd.x - 1.4, 5.2 + level * 0.5)
	var d: float = 4.2
	var h: float = 2.5
	var zc: float = -wd.y / 2.0 + 0.5 + d / 2.0
	var front: float = zc + d / 2.0
	_box(n, Vector3(w, h, d), Vector3(0, 0.08, zc), Color("f3d9ae"))
	_box(n, Vector3(w + 0.08, 0.9, d + 0.08), Vector3(0, 0.08, zc), Color("b5603f"))
	var top: float = h + 0.08
	if level >= 4:
		_box(n, Vector3(w - 0.6, 1.7, d - 0.7), Vector3(0, top, zc - 0.1), Color("f8e6c4"))
		for i: int in 3:
			_box(n, Vector3(0.9, 0.95, 0.06), Vector3((i - 1) * (w - 1.6) / 2.6, top + 0.4, zc - 0.1 + (d - 0.7) / 2.0), Color("a8e4ff"))
		top += 1.7
	# Tejado a dos aguas
	for s: float in [-1.0, 1.0]:
		var r := _box(n, Vector3(w + 0.5, 0.22, d * 0.62), Vector3(0, top + 0.55, zc + s * d * 0.25), Color("9c4a30"))
		r.rotation.x = s * 0.5
	_box(n, Vector3(0.75, 1.9, 0.75), Vector3(-w * 0.32, top + 0.3, zc - 0.7), Color("b5603f"))
	_box(n, Vector3(0.95, 0.2, 0.95), Vector3(-w * 0.32, top + 2.2, zc - 0.7), Color("7a3826"))
	# Escaparate con panes, puerta y toldo
	_box(n, Vector3(w * 0.5, 1.25, 0.08), Vector3(-w * 0.18, 0.75, front), Color("a8e4ff"))
	for i: int in 3:
		Kit.m3(["loaf", "croissant", "baguette"][i], n, Vector3(-w * 0.34 + i * w * 0.16, 0.8, front + 0.12), 0.8, 0.3)
	_box(n, Vector3(1.1, 1.75, 0.1), Vector3(w * 0.3, 0.08, front), Color("7a4424"))
	_box(n, Vector3(0.8, 1.0, 0.12), Vector3(w * 0.3, 0.7, front), Color("ffe9b0"))
	CafeArt.awning(n, w + 0.1, Vector3(0, 2.3, front), Color("e0912f"), Color("fff4dc"))
	_sign(n, "PANADERÍA", Vector3(0, 2.62, front + 0.12), minf(5.0, w * 0.86), Color("9c4a1a"), Color("fff1dc"))
	var big: Node3D = Kit.m3("croissant" if level >= 2 else "loaf", n, Vector3(w * 0.2, top + 1.35, zc + 0.5), 2.6, 0.4)
	big.rotation.x = 0.5
	# Puesto en la acera
	if level >= 2:
		for i: int in (1 if level < 4 else 2):
			var x: float = -w * 0.32 + i * 2.6
			_box(n, Vector3(1.8, 0.7, 0.8), Vector3(x, 0.08, front + 1.9), Color("a8683a"))
			for j: int in 3:
				Kit.m3(["loaf", "baguette", "croissant"][(i + j) % 3], n, Vector3(x - 0.55 + j * 0.55, 0.8, front + 1.9), 0.75, 0.4)
	Kit.m3("person_%d" % (level % 6), n, Vector3(0.7, 0.08, front + 2.2), 0.9, PI)
	Kit.m3("person_%d" % ((level + 3) % 6), n, Vector3(1.6, 0.08, front + 2.8), 0.9, PI + 0.5)
	for x: float in [-wd.x / 2.0 + 0.6, wd.x / 2.0 - 0.6]:
		Kit.m3("bush", n, Vector3(x, 0.08, front + 0.9), 1.1)


## Camión de comida con la ventana abierta, mesas y luces.
static func truck(n: Node3D, at: Vector3, s: float, level: int) -> Node3D:
	var t := Node3D.new()
	n.add_child(t)
	t.position = at
	t.scale = Vector3.ONE * s
	var red := Color("e8494f") if level > 1 else Color("c9875a")
	_box(t, Vector3(5.2, 0.35, 2.3), Vector3(0, 0.45, 0), Color("39415a"))
	_box(t, Vector3(4.3, 2.3, 2.3), Vector3(-0.45, 0.8, 0), red)
	_box(t, Vector3(4.34, 0.4, 2.34), Vector3(-0.45, 0.8, 0), Color("fff4e0"))
	_box(t, Vector3(4.4, 0.16, 2.4), Vector3(-0.45, 3.1, 0), Color("fff4e0"))
	_box(t, Vector3(1.0, 1.6, 2.2), Vector3(2.2, 0.8, 0), red.darkened(0.08))
	_box(t, Vector3(0.08, 0.8, 1.9), Vector3(2.71, 1.5, 0), Color("a8e4ff"))
	_box(t, Vector3(0.7, 0.7, 0.06), Vector3(2.2, 1.5, 1.11), Color("a8e4ff"))
	for x: float in [-1.7, 1.7]:
		for z: float in [-1.0, 1.0]:
			var wl := Build.cyl(t, 0.46, 0.3, Vector3.ZERO, Color("2b2e3b"), -1.0, 16)
			wl.rotation.x = PI / 2.0
			wl.position = Vector3(x, 0.46, z)
	# Ventana, barra y toldo
	_box(t, Vector3(2.9, 1.05, 0.06), Vector3(-0.6, 1.75, 1.15), Color("5a3024"))
	_box(t, Vector3(3.1, 0.12, 0.55), Vector3(-0.6, 1.66, 1.35), Color("fff4e0"))
	Kit.m3("barista", t, Vector3(-0.9, 0.95, 0.75), 0.95)
	for i: int in 3:
		Kit.m3(["burger", "fries", "soda"][i], t, Vector3(-0.1 + i * 0.42, 1.78, 1.35), 0.62)
	CafeArt.awning(t, 3.2, Vector3(-0.6, 3.0, 1.1), Color("ffcf2e"), Color.WHITE, 0.95)
	if level >= 2:
		var b: Node3D = Kit.m3("burger", t, Vector3(-1.75, 3.2, -0.55), 1.75)
		b.rotation.x = 0.35
	if level >= 3:
		_box(t, Vector3(0.7, 0.55, 0.7), Vector3(0.6, 3.25, -0.4), Color("cfd6e2"))
		Build.cyl(t, 0.16, 0.8, Vector3(1.2, 3.25, -0.4), Color("8a94a8"))
	return t


static func foodtruck(n: Node3D, wd: Vector2, level: int) -> void:
	_box(n, Vector3(wd.x - 0.3, 0.08, wd.y - 0.3), Vector3.ZERO, Color("b9b4a4"))
	for i: int in int(wd.x / 1.4):
		_box(n, Vector3(0.05, 0.01, wd.y - 0.6), Vector3(-wd.x / 2.0 + 1.0 + i * 1.4, 0.08, 0), Color("a8a292"))
	var front: float = -wd.y / 2.0 + 3.3
	truck(n, Vector3(0, 0.08, front - 1.3), 1.12, level)
	_sign(n, "HAMBURGUESAS", Vector3(0.55, 3.85, front - 0.1), 4.4, Color("c4303a"), Color("fff1dc"))
	var tables: int = [0, 1, 2, 2, 3][clampi(level - 1, 0, 4)]
	for i: int in tables:
		var x: float = (i - (tables - 1) / 2.0) * 2.4
		CafeArt.table(n, Vector3(x, 0.08, front + 2.8), [Color("ffcf2e"), Color("e8494f"), Color("3f9be8")][i], true)
		Kit.m3("person_%d_sit" % ((i * 2 + level) % 6), n, Vector3(x - 0.95, 0.12, front + 2.8), 0.85, PI / 2.0)
	for i: int in 3:
		Kit.m3("person_%d" % ((i * 2 + 1) % 6), n, Vector3(-1.2 + i * 0.95, 0.08, front + 0.9), 0.9, PI + (i - 1) * 0.3)
	if level >= 3:
		var z2: float = front + 1.8
		for x: float in [-wd.x / 2.0 + 0.7, wd.x / 2.0 - 0.7]:
			_box(n, Vector3(0.1, 2.9, 0.1), Vector3(x, 0.08, z2), Color("5d6679"))
		for i: int in 14:
			var t: float = i / 13.0
			Kit.box3(n, Vector3.ONE * 0.14, Vector3(lerpf(-wd.x / 2.0 + 0.7, wd.x / 2.0 - 0.7, t), 2.9 - sin(t * PI) * 0.45, z2), [Color("ffe27a"), Color("ff7a6a"), Color("8be0ff")][i % 3], true)
	Kit.m3("bin" if ResourceLoader.exists("res://assets/models/v2/bin.glb") else "wheelie_green", n, Vector3(wd.x / 2.0 - 0.8, 0.08, front + 0.6), 0.9)
	Kit.m3("tree", n, Vector3(-wd.x / 2.0 + 0.7, 0.08, front + 3.4), 0.7)


# ---------------------------------------------------------------- por dentro
static func bakery_room(n: Node3D, level: int) -> void:
	_box(n, Vector3(40, 0.2, 40), Vector3(0, -0.32, 0), Color("b98a5f"))
	for x: int in 10:
		for z: int in 11:
			_box(n, Vector3(1.3, 0.1, 1.3), Vector3(-5.85 + x * 1.3, -0.1, -4.5 + z * 1.3), Color("ecd3a6") if (x + z) % 2 == 0 else Color("d9a56c"))
	_box(n, Vector3(13.4, 5.2, 0.3), Vector3(0, 0, -5.2), Color("e9c793"))
	_box(n, Vector3(13.4, 1.3, 0.36), Vector3(0, 0, -5.2), Color("9c5836"))
	# Horno de ladrillo
	_box(n, Vector3(4.6, 3.6, 1.2), Vector3(0, 0, -4.7), Color("b5603f"))
	for r: int in 5:
		for x: int in 6:
			_box(n, Vector3(0.66, 0.5, 0.05), Vector3(-1.85 + x * 0.74 + (0.12 if r % 2 == 0 else 0.0), 0.1 + r * 0.66, -4.09), Color("cf7a56") if (x + r) % 3 != 0 else Color("a35236"))
	for i: int in (1 if level < 3 else 2):
		var ox: float = 0.0 if level < 3 else (-1.1 + i * 2.2)
		_box(n, Vector3(1.9, 1.1, 0.08), Vector3(ox, 1.4, -4.05), Color("3a1a12"))
		Kit.box3(n, Vector3(1.7, 0.28, 0.08), Vector3(ox, 1.56, -4.0), Color("ff8a2f"), true)
		Kit.m3("loaf", n, Vector3(ox, 1.55, -3.95), 0.9)
	for side: float in [-1.0, 1.0]:
		for y: float in [1.7, 2.7, 3.7]:
			_box(n, Vector3(2.7, 0.1, 0.7), Vector3(side * 4.4, y, -4.75), Color("8a5030"))
			for j: int in 4:
				Kit.m3(["loaf", "baguette", "croissant", "loaf"][(j + int(y)) % 4], n, Vector3(side * 4.4 - 0.95 + j * 0.62, y + 0.1, -4.65), 0.85, 0.3)
	_counter(n, Color("a8683a"), Color("e7c79a"))
	for j: int in 6:
		Kit.m3(["croissant", "loaf", "baguette"][j % 3] if j < 4 or level < 4 else "cake", n, Vector3(-3.9 + j * 1.05, 1.17, -1.9), 0.95, 0.3)
	_register(n)
	for e: Array in [[Vector3(-4.6, 0, 3.4), "e0912f"], [Vector3(4.6, 0, 3.4), "b5603f"]]:
		CafeArt.table(n, e[0], Color(str(e[1])), false)
	for x: float in [-5.8, 5.8]:
		Kit.m3("crate", n, Vector3(x, 0, 0.4), 0.8, 0.3)


static func _counter(n: Node3D, col: Color, topc: Color) -> void:
	_box(n, Vector3(9.6, 1.05, 0.9), Vector3(0, 0, -1.9), col)
	for i: int in 16:
		_box(n, Vector3(0.06, 0.95, 0.05), Vector3(-4.5 + i * 0.6, 0.02, -1.44), col.lightened(0.25))
	_box(n, Vector3(9.9, 0.12, 1.1), Vector3(0, 1.05, -1.9), topc)


static func _register(n: Node3D) -> void:
	_box(n, Vector3(0.8, 0.55, 0.5), Vector3(3.6, 1.17, -1.9), Color("3b4a6b"))
	_box(n, Vector3(0.6, 0.3, 0.06), Vector3(3.6, 1.35, -1.64), Color("a8f0c0"))


static func truck_yard(n: Node3D, level: int) -> void:
	_box(n, Vector3(60, 0.2, 60), Vector3(0, -0.32, 0), Color("7fb45f"))
	_box(n, Vector3(16, 0.1, 16), Vector3(0, -0.1, 1.5), Color("a9a593"))
	for i: int in 11:
		_box(n, Vector3(0.05, 0.02, 16), Vector3(-7.5 + i * 1.5, 0.0, 1.5), Color("989480"))
	truck(n, Vector3(0.5, 0, -3.6), 1.75, level)
	for e: Array in [[Vector3(-4.6, 0, 3.0), "ffcf2e"], [Vector3(4.6, 0, 3.0), "e8494f"], [Vector3(-4.6, 0, 5.6), "3f9be8"], [Vector3(4.6, 0, 5.6), "3fae6a"]]:
		CafeArt.table(n, e[0], Color(str(e[1])), true)
	for x: float in [-6.8, 6.8]:
		Kit.m3("tree", n, Vector3(x, 0, -3.0), 1.2)
		Kit.m3("bush", n, Vector3(x, 0, 0.5), 1.3)
