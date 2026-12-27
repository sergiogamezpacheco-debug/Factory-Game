class_name SiteArt
extends RefCounted
## Dibujo de las instalaciones grandes del mapa por distritos (a la medida de su parcela):
## plaza con oficina central, feria de proveedores, mercado, subestación, puerto con grúas,
## terminal de tren y centro logístico. Escala común: camión 2,4 u, contenedor 1,9 u.

static var R := RandomNumberGenerator.new()


static func box(parent: Node, size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	return Build.slab(parent, size, pos, col)


static func cyl(n: Node3D, r: float, h: float, pos: Vector3, col: Color, top: float = -1.0, seg: int = 14) -> MeshInstance3D:
	return Build.cyl(n, r, h, pos, col, top, seg)


static func _truck(b: Node3D, at: Vector3, rot: float, cont: String = "") -> Node3D:
	var t: Node3D = Kit.m3("truck", b, at, 0.42, rot)
	if cont != "":
		var c: Node3D = Kit.m3(cont, b, at + Vector3(0, 0.36, 0), 1.25, rot)
		c.position += Vector3(-0.35, 0, 0).rotated(Vector3.UP, rot)
	return t


static func _car(b: Node3D, at: Vector3, rot: float, col: Color) -> void:
	var c := Node3D.new()
	b.add_child(c)
	c.position = at
	c.rotation.y = rot
	box(c, Vector3(1.5, 0.3, 0.72), Vector3(0, 0.13, 0), col)
	box(c, Vector3(0.84, 0.24, 0.64), Vector3(-0.1, 0.43, 0), Color("4d6f9c"))
	box(c, Vector3(0.7, 0.05, 0.62), Vector3(-0.1, 0.67, 0), col.lightened(0.12))
	for x: float in [-0.45, 0.45]:
		var w := cyl(c, 0.15, 0.78, Vector3(x, 0.15, 0), Color("2b2e3b"), -1.0, 10)
		w.rotation.x = PI / 2.0
		w.position.y = 0.15
	for z: float in [-0.24, 0.24]:
		box(c, Vector3(0.03, 0.1, 0.14), Vector3(0.75, 0.27, z), Color("fff3a0"))
		box(c, Vector3(0.03, 0.08, 0.14), Vector3(-0.75, 0.29, z), Color("e8494f"))


static func _containers(n: Node3D, origin: Vector3, cols: int, rows: int, max_h: int) -> void:
	var names: Array[String] = ["container_red", "container_blue", "container_yellow", "container_green", "container_orange", "container_purple"]
	for i: int in cols:
		for j: int in rows:
			var h: int = R.randi_range(1, max_h)
			for k: int in h:
				Kit.m3(names[R.randi_range(0, names.size() - 1)], n, origin + Vector3(i * 2.05, k * 0.67, j * 0.72), 1.6)



static func _gantry(parent: Node3D, at: Vector3, span: float, h: float, col: Color) -> void:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = at
	n.rotation.y = PI / 2.0
	at = Vector3.ZERO
	for sx: float in [-span / 2.0, span / 2.0]:
		for sz: float in [-0.9, 0.9]:
			box(n, Vector3(0.3, h, 0.3), at + Vector3(sx, 0, sz), col)
		box(n, Vector3(0.5, 0.3, 2.2), at + Vector3(sx, 0, 0), col.darkened(0.3))
	box(n, Vector3(span + 0.6, 0.45, 0.5), at + Vector3(0, h, -0.6), col)
	box(n, Vector3(span + 0.6, 0.45, 0.5), at + Vector3(0, h, 0.6), col)
	box(n, Vector3(1.2, 0.8, 1.6), at + Vector3(span * 0.15, h - 0.8, 0), Color("f6ead2"))



static func rail_terminal(n: Node3D, wd: Vector2, s: Dictionary) -> void:
	box(n, Vector3(wd.x, 0.06, wd.y), Vector3.ZERO, Color("c9ccd2"))
	# Tren de mercancías en la vía de carga (eje x local)
	var tz: float = float(s.get("track_z", 0.0))
	var train := Node3D.new()
	n.add_child(train)
	train.position = Vector3(-wd.x / 2.0 + 3.0, 0.2, tz)
	box(train, Vector3(3.0, 1.5, 1.3), Vector3(0, 0.2, 0), Color("e8494f"))
	box(train, Vector3(1.0, 0.6, 1.2), Vector3(-0.8, 1.7, 0), Color("2b2e3b"))
	box(train, Vector3(3.05, 0.2, 1.35), Vector3(0, 1.0, 0), Color("ffc928"))
	var cont: Array[String] = ["container_blue", "container_orange", "container_green", "container_red", "container_yellow", "container_purple"]
	for i: int in int((wd.x - 8.0) / 2.6):
		var wx: float = 2.9 + i * 2.6
		box(train, Vector3(2.4, 0.25, 1.1), Vector3(wx, 0.3, 0), Color("4b5468"))
		if i % 4 != 3:
			Kit.m3(cont[i % cont.size()], train, Vector3(wx, 0.55, 0), 1.6)
	# Grúas pórtico sobre las vías y patio de contenedores
	_gantry(n, Vector3(-wd.x * 0.1, 0, tz - 1.0), 7.5, 4.2, Color("ffc928"))
	_gantry(n, Vector3(wd.x * 0.25, 0, tz - 1.0), 7.5, 4.2, Color("ffc928"))
	_containers(n, Vector3(-wd.x / 2.0 + 2.0, 0.06, -wd.y / 2.0 + 1.0), int((wd.x - 6.0) / 2.05), 3, 3)
	# Oficina de la terminal
	box(n, Vector3(3.0, 2.0, 2.2), Vector3(wd.x / 2.0 - 2.2, 0, -wd.y / 2.0 + 1.8), Color("f6ead2"))
	box(n, Vector3(3.2, 0.25, 2.4), Vector3(wd.x / 2.0 - 2.2, 2.0, -wd.y / 2.0 + 1.8), Color("e8494f"))
	var l := Kit.label3(n, "TERMINAL FERROVIARIA", Vector3(0, 6.0, -wd.y / 2.0 + 0.6), 90, Color("ffffff"))
	l.outline_size = 22
	l.outline_modulate = Color("1d2b5e")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_truck(n, Vector3(wd.x * 0.35, 0.06, tz - 2.8), 0.0, "container_blue")
	_truck(n, Vector3(-wd.x * 0.25, 0.06, tz - 2.8), PI, "container_red")



static func port(n: Node3D, wd: Vector2) -> void:
	# Explanada del puerto; el muelle está en +z local (hacia el mar)
	box(n, Vector3(wd.x, 0.1, wd.y), Vector3.ZERO, Color("bcc2cc"))
	for i: int in 2:
		var gx: float = -wd.x * 0.25 + i * wd.x * 0.42
		var c := Node3D.new()
		n.add_child(c)
		c.position = Vector3(gx, 0, wd.y / 2.0 - 1.6)
		for sx: float in [-1.4, 1.4]:
			for sz: float in [-1.2, 1.2]:
				box(c, Vector3(0.35, 6.0, 0.35), Vector3(sx, 0, sz), Color("e8494f"))
		box(c, Vector3(3.4, 0.5, 3.0), Vector3(0, 6.0, 0), Color("e8494f"))
		box(c, Vector3(0.7, 0.5, 14.0), Vector3(0, 6.6, 3.0), Color("ffc928"))
		box(c, Vector3(1.4, 1.0, 1.4), Vector3(0, 5.2, 1.6), Color("f6ead2"))
		box(c, Vector3(0.6, 1.4, 0.6), Vector3(0, 7.1, -2.6), Color("9aa3b8"))
	_containers(n, Vector3(-wd.x / 2.0 + 1.6, 0.1, -wd.y / 2.0 + 1.0), int((wd.x - 4.0) / 2.05), 4, 3)
	for i: int in int(wd.x / 3.0):
		Kit.m3("bollard", n, Vector3(-wd.x / 2.0 + 1.0 + i * 3.0, 0.1, wd.y / 2.0 - 0.3), 1.3)
	_truck(n, Vector3(-wd.x * 0.1, 0.1, wd.y / 2.0 - 3.4), 0.0, "container_yellow")
	_truck(n, Vector3(wd.x * 0.3, 0.1, wd.y / 2.0 - 3.4), PI, "container_green")
	Kit.m3("forklift", n, Vector3(wd.x * 0.1, 0.1, 0.6), 0.55, 0.8)
	var l := Kit.label3(n, "PUERTO", Vector3(0, 8.5, 0), 110, Color("ffffff"))
	l.outline_size = 22
	l.outline_modulate = Color("1d2b5e")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED



static func ship(n: Node3D, wd: Vector2) -> void:
	# Portacontenedores amarrado (eslora en x local)
	var L: float = wd.x
	var B: float = minf(wd.y, 5.0)
	box(n, Vector3(L, 1.6, B), Vector3(0, -1.8, 0), Color("1d3f8c"))
	box(n, Vector3(L + 0.04, 0.35, B + 0.04), Vector3(0, -0.55, 0), Color("e8494f"))
	var bow := Kit.box3(n, Vector3(B * 0.72, 1.6, B * 0.72), Vector3(L / 2.0, -1.0, 0), Color("1d3f8c"))
	bow.rotation.y = PI / 4.0
	bow.scale = Vector3(1.0, 1.0, 1.0)
	box(n, Vector3(L, 0.1, B - 0.2), Vector3(0, -0.2, 0), Color("c9ced8"))
	box(n, Vector3(2.2, 2.6, B - 0.6), Vector3(-L / 2.0 + 1.6, -0.2, 0), Color("ffffff"))
	box(n, Vector3(2.4, 0.4, B - 0.4), Vector3(-L / 2.0 + 1.6, 2.4, 0), Color("1d2b5e"))
	box(n, Vector3(0.6, 1.2, 0.6), Vector3(-L / 2.0 + 1.2, 2.8, 0), Color("ffc928"))
	var names: Array[String] = ["container_red", "container_blue", "container_yellow", "container_green", "container_orange", "container_purple"]
	for i: int in int((L - 5.0) / 2.05):
		for j: int in int((B - 0.8) / 0.72):
			for k: int in R.randi_range(1, 3):
				Kit.m3(names[(i * 3 + j + k) % names.size()], n, Vector3(-L / 2.0 + 3.8 + i * 2.05, -0.1 + k * 0.67, -B / 2.0 + 0.75 + j * 0.72), 1.6)



static func solar(n: Node3D, wd: Vector2) -> void:
	box(n, Vector3(wd.x, 0.05, wd.y), Vector3.ZERO, Color("a6d987"))
	var rows: int = int(wd.y / 1.8)
	var cols: int = int(wd.x / 2.6)
	for i: int in rows:
		for j: int in cols:
			var p := Kit.box3(n, Vector3(2.3, 0.06, 1.2), Vector3(-wd.x / 2.0 + 1.4 + j * 2.6, 0.7, -wd.y / 2.0 + 0.9 + i * 1.8), Color("1d3f8c"))
			p.rotation.x = -0.45
			box(n, Vector3(0.08, 0.5, 0.08), Vector3(-wd.x / 2.0 + 1.4 + j * 2.6, 0.05, -wd.y / 2.0 + 0.9 + i * 1.8), Color("8a94a8"))



static func substation(n: Node3D, wd: Vector2) -> void:
	box(n, Vector3(wd.x - 0.4, 0.06, wd.y - 0.4), Vector3.ZERO, Color("b8bfcc"))
	for i: int in 3:
		box(n, Vector3(1.2, 1.4, 1.0), Vector3(-wd.x / 2.0 + 1.6 + i * 2.0, 0.06, -0.6), Color("7c8798"))
		for k: int in 3:
			cyl(n, 0.07, 0.6, Vector3(-wd.x / 2.0 + 1.2 + i * 2.0 + k * 0.4, 1.46, -0.6), Color("f2f4f8"))
	for a: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		box(n, Vector3(0.06, 0.9, 0.06), Vector3(a.x * (wd.x / 2.0 - 0.3), 0.06, a.y * (wd.y / 2.0 - 0.3)), Color("ffc928"))
	for side: float in [-1.0, 1.0]:
		box(n, Vector3(wd.x - 0.6, 0.06, 0.06), Vector3(0, 0.9, side * (wd.y / 2.0 - 0.3)), Color("ffc928"))
	_pylon(n, Vector3(wd.x / 2.0 - 1.0, 0, wd.y / 2.0 - 1.2))
	var l := Kit.label3(n, "⚡", Vector3(0, 3.0, 0), 160, Color("ffd21f"))
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.outline_size = 20
	l.outline_modulate = Color("2b2e3b")



static func _pylon(n: Node3D, at: Vector3) -> void:
	for a: Vector2 in [Vector2(-0.4, -0.4), Vector2(0.4, -0.4), Vector2(-0.4, 0.4), Vector2(0.4, 0.4)]:
		var leg := Kit.box3(n, Vector3(0.08, 6.0, 0.08), at + Vector3(a.x * 0.5, 3.0, a.y * 0.5), Color("8a94a8"))
		leg.rotation = Vector3(-a.y * 0.12, 0, a.x * 0.12)
	for y: float in [4.6, 5.6]:
		box(n, Vector3(2.4, 0.08, 0.1), at + Vector3(0, y, 0), Color("8a94a8"))



## Banco central: escalinata, columnas, frontón y una moneda dorada.
static func bank(n: Node3D, at: Vector3) -> void:
	var stone := Color("f4efe2")
	for i: int in 3:
		box(n, Vector3(6.2 - i * 0.35, 0.22, 4.6 - i * 0.35), at + Vector3(0, i * 0.22, 0), Color("d9d2c0"))
	var y: float = 0.66
	box(n, Vector3(4.6, 2.9, 3.0), at + Vector3(0, y, -0.3), Color("cfe3d8"))
	box(n, Vector3(1.0, 1.9, 0.08), at + Vector3(0, y, 1.22), Color("8a5a2b"))
	for x: float in [-1.55, 1.55]:
		box(n, Vector3(0.7, 1.3, 0.06), at + Vector3(x, y + 0.7, 1.21), Color("5aaef0"))
	for i: int in 5:
		cyl(n, 0.24, 2.9, at + Vector3(-2.3 + i * 1.15, y, 1.75), stone, 0.2, 12)
	for x: float in [-2.45, 2.45]:
		for z: float in [-1.5, 0.0]:
			cyl(n, 0.24, 2.9, at + Vector3(x, y, z), stone, 0.2, 12)
	box(n, Vector3(5.6, 0.45, 4.3), at + Vector3(0, y + 2.9, 0.1), stone)
	for i: int in 6:
		box(n, Vector3(5.4 - i * 0.85, 0.26, 4.0 - i * 0.12), at + Vector3(0, y + 3.35 + i * 0.26, 0.1), Color("2f8f6b") if i > 0 else stone)
	var coin := cyl(n, 0.62, 0.16, at + Vector3(0, y + 4.0, 2.2), Color("ffcf2e"), -1.0, 20)
	coin.rotation.x = PI / 2.0
	var l := Kit.label3(n, "BANCO CENTRAL", at + Vector3(0, 7.4, 0), 80, Color("ffffff"))
	l.outline_size = 20
	l.outline_modulate = Color("1d2b5e")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED


static func hub(n: Node3D, wd: Vector2) -> void:
	# Plaza con oficina central (torre), fuente, césped, árboles, bancos y banderas
	box(n, Vector3(wd.x, 0.08, wd.y), Vector3.ZERO, Color("e3d6b8"))
	for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1)]:
		var c := Vector3(q.x * wd.x * 0.25, 0.08, q.y * wd.y * 0.25)
		box(n, Vector3(wd.x * 0.36, 0.1, wd.y * 0.32), c, Color("7fcc5a"))
		box(n, Vector3(wd.x * 0.38, 0.14, 0.12), c + Vector3(0, 0, wd.y * 0.16), Color("ffffff"))
		for t: int in 3:
			Kit.m3("tree", n, c + Vector3(-wd.x * 0.12 + t * wd.x * 0.12, 0.1, -wd.y * 0.08 * (1 if t % 2 == 0 else -1)), 1.0, t * 1.3)
	var tx: float = -wd.x * 0.25
	var tz: float = -wd.y * 0.25
	box(n, Vector3(4.6, 8.5, 4.0), Vector3(tx, 0.08, tz), Color("eaf2ff"))
	for y: int in 8:
		box(n, Vector3(4.64, 0.55, 4.04), Vector3(tx, 0.6 + y * 1.0, tz), Color("5aaef0"))
	box(n, Vector3(4.8, 0.4, 4.2), Vector3(tx, 8.58, tz), Color("1d2b5e"))
	box(n, Vector3(1.6, 1.2, 0.1), Vector3(tx, 0.08, tz + 2.02), Color("4b5468"))
	var l := Kit.label3(n, "OFICINA CENTRAL", Vector3(tx, 10.0, tz), 80, Color("ffffff"))
	l.outline_size = 20
	l.outline_modulate = Color("1d2b5e")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bank(n, Vector3(wd.x * 0.27, 0.08, -wd.y * 0.24))
	cyl(n, 1.5, 0.45, Vector3(0, 0.08, 0), Color("c3c9d4"), -1.0, 20)
	cyl(n, 1.3, 0.06, Vector3(0, 0.5, 0), Color("4fc3ff"), -1.0, 20)
	cyl(n, 0.25, 1.4, Vector3(0, 0.5, 0), Color("eef1f8"), 0.1, 8)
	var flags: Array[Color] = [Color("e8494f"), Color("ffc928"), Color("2f74d8"), Color("3fcf5e")]
	for i: int in 4:
		var fx: float = -1.8 + i * 1.2
		cyl(n, 0.05, 3.2, Vector3(fx, 0.08, -2.4), Color("eef1f8"), -1.0, 6)
		box(n, Vector3(0.9, 0.55, 0.04), Vector3(fx + 0.47, 2.6, -2.4), flags[i])
	for i: int in 3:
		box(n, Vector3(1.0, 0.25, 0.35), Vector3(-1.2 + i * 1.2, 0.08, 2.0), Color("b07a45"))



static func fair(n: Node3D, wd: Vector2) -> void:
	# Feria semanal de proveedores: carpas de colores, casetas, arco de entrada y banderolas
	box(n, Vector3(wd.x, 0.08, wd.y), Vector3.ZERO, Color("f3e6c9"))
	var cols: Array[Color] = [Color("e8494f"), Color("2f74d8"), Color("3fcf5e"), Color("ff9f1c"), Color("a65be0"), Color("ffc928")]
	var big := Vector3(-wd.x * 0.18, 0.08, -wd.y * 0.12)
	box(n, Vector3(wd.x * 0.42, 1.6, wd.y * 0.42), big, Color("ffffff"))
	var roof := cyl(n, wd.x * 0.3, 2.2, big + Vector3(0, 1.6, 0), Color("e8494f"), 0.05, 4)
	roof.rotation.y = PI / 4.0
	roof.scale = Vector3(1.0, 1.0, wd.y / wd.x)
	cyl(n, 0.05, 1.2, big + Vector3(0, 3.8, 0), Color("ffffff"), -1.0, 6)
	box(n, Vector3(0.7, 0.4, 0.03), big + Vector3(0.36, 4.6, 0), Color("ffc928"))
	var k: int = 0
	for j: int in 2:
		for i: int in 3:
			var p := Vector3(wd.x * 0.12 + i * wd.x * 0.12, 0.08, -wd.y * 0.28 + j * wd.y * 0.3)
			box(n, Vector3(1.6, 1.0, 1.6), p, Color("ffffff"))
			var tr := cyl(n, 1.25, 1.0, p + Vector3(0, 1.0, 0), cols[k % cols.size()], 0.05, 4)
			tr.rotation.y = PI / 4.0
			k += 1
	for px: float in [-wd.x / 2.0 + 0.5, wd.x / 2.0 - 0.5]:
		box(n, Vector3(0.3, 3.4, 0.3), Vector3(px, 0.08, wd.y / 2.0 - 0.4), Color("e8494f"))
	box(n, Vector3(wd.x - 0.4, 0.8, 0.18), Vector3(0, 3.0, wd.y / 2.0 - 0.4), Color("ffc928"))
	var l := Kit.label3(n, "FERIA DE PROVEEDORES", Vector3(0, 3.4, wd.y / 2.0 - 0.28), 64, Color("e8494f"))
	l.outline_modulate = Color("ffffff")
	for i: int in int(wd.x / 1.2):
		var f := Kit.box3(n, Vector3(0.4, 0.4, 0.03), Vector3(-wd.x / 2.0 + 0.8 + i * 1.2, 3.0, -wd.y / 2.0 + 0.3), cols[i % cols.size()])
		f.rotation.z = PI / 4.0
	for i: int in 4:
		Kit.m3("worker_idle" if i % 2 == 0 else "worker_tablet", n, Vector3(-1.0 + i * 1.3, 0.08, wd.y * 0.25), Kit.FOLK, i * 0.9)



static func market(n: Node3D, wd: Vector2) -> void:
	box(n, Vector3(wd.x, 0.08, wd.y), Vector3.ZERO, Color("eadfc8"))
	box(n, Vector3(wd.x - 1.6, 2.2, wd.y - 2.2), Vector3(0, 0.08, -0.5), Color("ffe9c7"))
	for sgn: float in [-1.0, 1.0]:
		var r := Kit.box3(n, Vector3(wd.x - 1.2, 0.2, (wd.y - 2.0) / 2.0 + 0.4), Vector3(0, 2.75, -0.5 + sgn * (wd.y - 2.0) / 4.0), Color("2f9e8f"))
		r.rotation.x = sgn * 0.42
	var l := Kit.label3(n, "MERCADO · JUGADORES", Vector3(0, 1.9, wd.y / 2.0 - 1.58), 50, Color("ffffff"))
	l.outline_modulate = Color("1f6e64")
	for i: int in 4:
		_car(n, Vector3(-wd.x / 2.0 + 1.4 + i * 1.6, 0.08, wd.y / 2.0 - 0.6), PI / 2.0, [Color("e8494f"), Color("ffffff"), Color("2f74d8"), Color("ffc928")][i])



static func logistics(n: Node3D, wd: Vector2) -> void:
	box(n, Vector3(wd.x, 0.08, wd.y), Vector3.ZERO, Color("c9ccd2"))
	box(n, Vector3(wd.x - 1.0, 2.8, wd.y * 0.55), Vector3(0, 0.08, -wd.y * 0.2), Color("dfe6f0"))
	box(n, Vector3(wd.x - 0.8, 0.3, wd.y * 0.55 + 0.2), Vector3(0, 2.88, -wd.y * 0.2), Color("ff8c1f"))
	var docks: int = int((wd.x - 2.0) / 1.6)
	for i: int in docks:
		var x: float = -wd.x / 2.0 + 1.6 + i * 1.6
		box(n, Vector3(1.1, 1.4, 0.08), Vector3(x, 0.08, -wd.y * 0.2 + wd.y * 0.275 + 0.02), Color("4b5468"))
		if i % 2 == 0:
			_truck(n, Vector3(x, 0.08, -wd.y * 0.2 + wd.y * 0.275 + 1.4), -PI / 2.0)
	var l := Kit.label3(n, "CENTRO LOGÍSTICO", Vector3(0, 2.3, -wd.y * 0.2 + wd.y * 0.275 + 0.06), 60, Color("ffffff"))
	l.outline_modulate = Color("b35a00")


