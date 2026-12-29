class_name RailArt
extends RefCounted
## Dibujo de la terminal de tren según su nivel: descampado (0), apeadero (1), terminal de mercancías
## (2), intermodal (3), puerto seco (4) y puerto seco automatizado (5). La parcela mide 36×8 u; en
## local, +z es la calle y -z la vía principal. El tren en marcha lo mueve MapLife.

const CONT: Array[String] = ["container_red", "container_blue", "container_yellow", "container_green", "container_orange", "container_purple"]
## Vía de carga y segunda vía (z local).
const SIDING_Z: float = -3.0
const SIDING2_Z: float = -1.2


static func box(n: Node, size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	return Build.slab(n, size, pos, col)


static func track(n: Node3D, x0: float, x1: float, z: float) -> void:
	var length: float = x1 - x0
	var cx: float = (x0 + x1) / 2.0
	box(n, Vector3(length, 0.1, 1.4), Vector3(cx, 0.06, z), Color("b8a589"))
	for i: int in int(length / 1.0):
		box(n, Vector3(0.24, 0.06, 1.2), Vector3(x0 + 0.5 + i, 0.16, z), Color("7a5a3c"))
	for s: float in [-0.38, 0.38]:
		box(n, Vector3(length, 0.09, 0.1), Vector3(cx, 0.2, z + s), Color("8a90a3"))


static func _label(n: Node3D, t: String, pos: Vector3, size: int = 80) -> void:
	var l := Kit.label3(n, t, pos, size, Color("ffffff"))
	l.outline_size = 22
	l.outline_modulate = Color("1d2b5e")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED


## Descampado con maleza, valla rota y cartel de «En venta».
static func wasteland(n: Node3D, wd: Vector2) -> void:
	box(n, Vector3(wd.x - 0.4, 0.07, wd.y - 0.3), Vector3.ZERO, Color("c8b377"))
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for i: int in 4:
		box(n, Vector3(r.randf_range(3.0, 6.0), 0.02, r.randf_range(1.5, 3.0)), Vector3(-13.0 + i * 8.5, 0.07, r.randf_range(-1.5, 1.5)), Color("b7a85e") if i % 2 == 0 else Color("a9b86a"))
	for i: int in 9:
		Kit.m3("bush", n, Vector3(r.randf_range(-16.5, 16.5), 0.05, r.randf_range(-3.0, 3.0)), r.randf_range(0.35, 0.7), r.randf() * TAU)
	for i: int in 3:
		Kit.m3("tree", n, Vector3([-15.5, 3.5, 15.0][i], 0.05, [2.4, 2.8, 0.5][i]), 0.9, i)
	for i: int in 11:
		if i in [3, 7]:
			continue
		var x: float = -16.5 + i * 3.2
		box(n, Vector3(0.14, 0.9, 0.14), Vector3(x, 0, -3.6), Color("8b6b4a"))
		var rail := Kit.box3(n, Vector3(2.6, 0.12, 0.08), Vector3(x + 1.3, 0.6, -3.6), Color("a9835a"))
		rail.rotation.z = r.randf_range(-0.12, 0.08)
	for x: float in [-2.2, 2.2]:
		box(n, Vector3(0.2, 1.6, 0.2), Vector3(x, 0, 0), Color("8b6b4a"))
	box(n, Vector3(5.4, 1.7, 0.2), Vector3(0, 1.5, 0), Color("ffffff"))
	_label(n, "EN VENTA", Vector3(0, 2.4, 0.12), 120)


static func _containers(n: Node3D, x0: float, z0: float, cols: int, rows: int, h: int) -> void:
	for i: int in cols:
		for j: int in rows:
			for k: int in maxi(1, h - (i * 2 + j) % 3):
				Kit.m3(CONT[(i * 2 + j + k) % CONT.size()], n, Vector3(x0 + i * 2.1, 0.08 + k * 0.84, z0 + j * 0.84), 1.6)


static func _gantry(n: Node3D, x: float, col: Color) -> void:
	for sx: float in [-0.9, 0.9]:
		for z: float in [-3.9, 3.3]:
			box(n, Vector3(0.25, 4.2, 0.25), Vector3(x + sx, 0, z), col)
		box(n, Vector3(0.3, 0.4, 7.6), Vector3(x + sx, 4.2, -0.3), col)
	box(n, Vector3(1.7, 0.5, 0.9), Vector3(x, 4.1, -1.0), Color("39415a"))
	box(n, Vector3(0.1, 1.2, 0.1), Vector3(x, 2.9, -1.0), Color("39415a"))
	Kit.m3("container_orange", n, Vector3(x, 2.2, -1.0), 1.6)


static func _lamp(n: Node3D, x: float, z: float) -> void:
	box(n, Vector3(0.1, 3.0, 0.1), Vector3(x, 0, z), Color("6b748c"))
	box(n, Vector3(0.6, 0.1, 0.18), Vector3(x, 3.0, z), Color("ffe58a"))


static func terminal(n: Node3D, wd: Vector2, level: int) -> void:
	box(n, Vector3(wd.x - 0.3, 0.07, wd.y - 0.2), Vector3.ZERO, Color("d3c3a0") if level == 1 else Color("c5cdd8"))
	# Vía de carga (llega hasta la vía principal por el este del mapa, que en local es -x)
	track(n, -20.0, 16.5 if level >= 2 else 8.0, SIDING_Z)
	if level == 1:
		box(n, Vector3(14.0, 0.4, 1.0), Vector3(-4.0, 0.05, -1.7), Color("b9c0cc"))
		box(n, Vector3(3.4, 1.7, 2.4), Vector3(13.0, 0.05, 1.6), Color("f4ead2"))
		box(n, Vector3(3.9, 0.3, 2.9), Vector3(13.0, 1.75, 1.6), Color("c8553d"))
		box(n, Vector3(1.0, 0.6, 0.06), Vector3(13.0, 0.8, 0.38), Color("9fe0f5"))
		_containers(n, -2.0, 1.2, 2, 2, 1)
		Kit.m3("forklift", n, Vector3(5.0, 0.07, 0.6), 0.6, 0.8)
		SiteArt._truck(n, Vector3(-10.0, 0.07, 1.8), PI, "container_blue")
		Kit.m3("tree", n, Vector3(-15.5, 0.05, 2.6), 0.9)
		_label(n, "APEADERO", Vector3(13.0, 3.2, 1.6), 80)
		return
	if level == 2:
		box(n, Vector3(8.0, 2.4, 3.6), Vector3(12.0, 0.05, 1.7), Color("eef2f8"))
		box(n, Vector3(8.5, 0.35, 4.1), Vector3(12.0, 2.45, 1.7), Color("2f74d8"))
		for x: float in [9.8, 13.6]:
			box(n, Vector3(1.6, 1.4, 0.08), Vector3(x, 0.05, -0.12), Color("6b748c"))
		_containers(n, -2.0, 0.2, 4, 3, 2)
		var rs := Node3D.new()
		n.add_child(rs)
		rs.position = Vector3(-5.8, 0.07, 1.2)
		box(rs, Vector3(1.9, 0.9, 1.1), Vector3.ZERO, Color("ffbe1f"))
		box(rs, Vector3(0.8, 0.7, 0.9), Vector3(0.4, 0.9, 0), Color("39415a"))
		box(rs, Vector3(1.8, 0.25, 0.3), Vector3(-1.5, 1.0, 0), Color("ffbe1f"))
		SiteArt._truck(n, Vector3(-10.0, 0.07, 0.6), PI, "container_red")
		SiteArt._truck(n, Vector3(-10.0, 0.07, 2.6), PI, "container_green")
		_lamp(n, 6.5, 3.4)
		_lamp(n, -8.0, 3.4)
		_label(n, "TERMINAL", Vector3(12.0, 4.0, 1.7), 90)
		return
	# Niveles 3 a 5: segunda vía con vagones parados, grúas pórtico y patio alto
	track(n, -16.0, 16.5, SIDING2_Z)
	for i: int in [0, 4, 6][level - 3] + 3:
		var wx: float = -12.0 + i * 2.7
		box(n, Vector3(2.4, 0.25, 1.1), Vector3(wx, 0.35, SIDING2_Z), Color("4b5468"))
		if i % 3 != 1:
			Kit.m3(CONT[(i + 2) % CONT.size()], n, Vector3(wx, 0.6, SIDING2_Z), 1.6)
	_containers(n, -7.0, 0.6, 5 if level == 3 else 6, 3, level - 1)
	var crane: Color = Color("2f74d8") if level == 5 else Color("ffbe1f")
	_gantry(n, 1.0, crane)
	if level >= 4:
		_gantry(n, -5.5, crane)
	if level == 5:
		_gantry(n, -11.0, crane)
	if level == 3:
		box(n, Vector3(6.4, 3.2, 3.2), Vector3(12.6, 0.05, 1.8), Color("eef2f8"))
		for y: float in [0.8, 2.0]:
			box(n, Vector3(5.8, 0.6, 0.06), Vector3(12.6, y, 0.18), Color("9fe0f5"))
		box(n, Vector3(6.9, 0.3, 3.7), Vector3(12.6, 3.25, 1.8), Color("ff9f1c"))
		SiteArt._truck(n, Vector3(-13.0, 0.07, 1.0), PI, "container_yellow")
		SiteArt._truck(n, Vector3(-13.0, 0.07, 2.8), PI, "container_purple")
		_lamp(n, 8.4, 3.4)
		_label(n, "TERMINAL INTERMODAL", Vector3(12.6, 5.0, 1.8), 80)
		return
	box(n, Vector3(6.6, 2.6, 2.8), Vector3(12.6, 0.05, 2.0), Color("f6f1e4"))
	box(n, Vector3(7.0, 0.3, 3.2), Vector3(12.6, 2.65, 2.0), Color("3cbf4f") if level == 4 else Color("eef2f8"))
	box(n, Vector3(2.0, 1.6, 0.08), Vector3(12.6, 0.05, 0.58), Color("4b5468"))
	for x: float in [7.4, 9.0]:
		box(n, Vector3(0.7, 1.1, 0.7), Vector3(x, 0.05, 3.2), Color("ef3b4a"))
	box(n, Vector3(3.4, 0.25, 1.2), Vector3(8.2, 2.2, 3.2), Color("1d2b5e"))
	for x: float in [6.7, 9.7]:
		box(n, Vector3(0.16, 2.2, 0.16), Vector3(x, 0.05, 3.2), Color("6b748c"))
	for i: int in 3:
		box(n, Vector3(2.1, 0.95, 0.85), Vector3(-13.8, 0.07, 0.6 + i * 1.1), Color("f4fbff"))
		box(n, Vector3(2.12, 0.18, 0.87), Vector3(-13.8, 0.45, 0.6 + i * 1.1), Color("55b7f0"))
	_label(n, "ADUANA", Vector3(12.6, 3.9, 2.0), 80)
	if level == 4:
		_label(n, "PUERTO SECO", Vector3(-2.0, 6.0, 0), 100)
		SiteArt._truck(n, Vector3(4.0, 0.07, 3.3), PI, "container_red")
		return
	for i: int in 4:
		var pnl := Kit.box3(n, Vector3(1.5, 0.06, 2.6), Vector3(10.2 + i * 1.6, 3.05, 2.0), Color("1d3f8c"))
		pnl.rotation.z = 0.08
	box(n, Vector3(1.3, 5.2, 1.3), Vector3(-16.6, 0.05, 2.6), Color("eef2f8"))
	box(n, Vector3(2.3, 1.0, 2.3), Vector3(-16.6, 5.25, 2.6), Color("9fe0f5"))
	box(n, Vector3(2.6, 0.25, 2.6), Vector3(-16.6, 6.25, 2.6), Color("1d2b5e"))
	for x: float in [3.0, -1.0]:
		box(n, Vector3(2.4, 0.3, 0.85), Vector3(x, 0.07, 3.3), Color("1d2b5e"))
		Kit.m3(CONT[int(absf(x)) % CONT.size()], n, Vector3(x, 0.4, 3.3), 1.6)
	_label(n, "PUERTO SECO AUTOMATIZADO", Vector3(-3.0, 6.4, 0), 90)


## Tren que avanza hacia -x: locomotora delante y vagones detrás.
static func train(parent: Node, wagons: int, own: bool = false) -> Node3D:
	var t := Node3D.new()
	parent.add_child(t)
	var col := Color("1d2b5e") if own else Color("e8494f")
	Kit.box3(t, Vector3(3.0, 1.4, 1.2), Vector3(0, 1.0, 0), col)
	Kit.box3(t, Vector3(1.0, 0.5, 1.1), Vector3(-0.8, 1.95, 0), Color("2b2e3b"))
	Kit.box3(t, Vector3(3.05, 0.2, 1.25), Vector3(0, 1.2, 0), Color("ffc928"))
	Kit.box3(t, Vector3(0.08, 0.2, 0.8), Vector3(-1.52, 0.8, 0), Color("fff3a0"), true)
	if own:
		for s: float in [-1.0, 1.0]:
			var l := Kit.label3(t, "LOST ANARCHY", Vector3(0.3, 1.5, s * 0.62), 40, Color("ffffff"))
			l.rotation.y = 0.0 if s > 0.0 else PI
	for i: int in wagons:
		var wx: float = 2.9 + i * 2.6
		Kit.box3(t, Vector3(2.4, 0.25, 1.1), Vector3(wx, 0.45, 0), Color("4b5468"))
		if i % 4 != 2:
			Kit.m3(CONT[i % CONT.size()], t, Vector3(wx, 0.58, 0), 1.6)
	return t
