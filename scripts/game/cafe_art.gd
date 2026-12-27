class_name CafeArt
extends RefCounted
## Dibujos de la cafetería: edificio del mapa, máquinas de la barra, vasos con capas y rosquillas.

const PINK := Color("ff8fb8")
const CREAM := Color("fff1dc")
const WOOD := Color("a8683a")


static func _box(n: Node, s: Vector3, p: Vector3, c: Color) -> MeshInstance3D:
	return Build.slab(n, s, p, c)


## Toldo a rayas inclinado, con el borde ondulado.
static func awning(n: Node3D, w: float, at: Vector3, a: Color, b: Color, depth: float = 1.1) -> void:
	var k: int = maxi(4, int(round(w / 0.5)))
	var s: float = w / k
	for i: int in k:
		var c: Color = a if i % 2 == 0 else b
		var x: float = at.x - w / 2.0 + s * (i + 0.5)
		var t := Kit.box3(n, Vector3(s, 0.07, depth), Vector3(x, at.y, at.z + depth / 2.0 - 0.05), c)
		t.rotation.x = 0.42
		var f := Build.cyl(n, s / 2.0, 0.06, Vector3.ZERO, c, -1.0, 12)
		f.rotation.x = PI / 2.0
		f.position = Vector3(x, at.y - depth * 0.24, at.z + depth * 0.93)


static func torus(n: Node, r: float, tube: float, at: Vector3, col: Color, unshaded: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = r - tube
	t.outer_radius = r + tube
	t.rings = 28
	t.ring_segments = 12
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.35
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	t.material = m
	mi.mesh = t
	mi.position = at
	n.add_child(mi)
	return mi


## Edificio con terraza. `wd` = ancho y fondo de la parcela; la calle queda en +z.
static func building(n: Node3D, wd: Vector2, level: int) -> void:
	_box(n, Vector3(wd.x - 0.3, 0.08, wd.y - 0.3), Vector3.ZERO, Color("ead9bd"))
	for i: int in int(wd.x / 1.2):
		_box(n, Vector3(0.04, 0.01, wd.y - 0.5), Vector3(-wd.x / 2.0 + 0.9 + i * 1.2, 0.08, 0), Color("d8c4a2"))
	var w: float = minf(wd.x - 1.0, 7.4)
	var d: float = 4.2
	var h: float = 2.5
	var zc: float = -wd.y / 2.0 + 0.5 + d / 2.0
	var front: float = zc + d / 2.0
	_box(n, Vector3(w, h, d), Vector3(0, 0.08, zc), CREAM)
	_box(n, Vector3(w + 0.06, 0.55, d + 0.06), Vector3(0, 0.08, zc), WOOD)
	var top: float = h + 0.08
	if level >= 5:
		_box(n, Vector3(w - 1.0, 1.9, d - 0.8), Vector3(0, top, zc - 0.2), Color("ffe3ee"))
		for i: int in 4:
			_box(n, Vector3((w - 1.8) / 4.0, 1.1, 0.06), Vector3(-(w - 1.4) / 2.0 + (i + 0.5) * (w - 1.4) / 4.0, top + 0.4, zc - 0.2 + (d - 0.8) / 2.0), Color("a8e4ff"))
		for x: float in [-w / 2.0 + 0.1, w / 2.0 - 0.1]:
			_box(n, Vector3(0.06, 0.5, 0.8), Vector3(x, top, front - 0.4), Color("8a5a3a"))
		_box(n, Vector3(w, 0.06, 0.06), Vector3(0, top + 0.5, front - 0.05), Color("8a5a3a"))
		top += 1.9
	_box(n, Vector3((w - 0.8) if level >= 5 else (w + 0.2), 0.2, (d - 0.6) if level >= 5 else (d + 0.2)), Vector3(0, top, zc - (0.2 if level >= 5 else 0.0)), Color("e4577f"))
	# Escaparate, puerta y toldo
	_box(n, Vector3(w * 0.52, 1.25, 0.08), Vector3(-w * 0.18, 0.75, front), Color("a8e4ff"))
	for x: float in [-w * 0.44, -w * 0.18, w * 0.08]:
		_box(n, Vector3(0.1, 1.3, 0.12), Vector3(x, 0.72, front), Color.WHITE)
	_box(n, Vector3(1.1, 1.75, 0.1), Vector3(w * 0.3, 0.08, front), Color("7a4424"))
	_box(n, Vector3(0.8, 1.0, 0.12), Vector3(w * 0.3, 0.7, front), Color("ffe9b0"))
	awning(n, w + 0.1, Vector3(0, 2.3, front), PINK, Color.WHITE)
	# Rótulo de pie sobre el toldo, inclinado hacia arriba para leerse desde el mapa
	var sg := Node3D.new()
	n.add_child(sg)
	sg.position = Vector3(0, 2.62, front + 0.12)
	sg.rotation.x = -0.5
	_box(sg, Vector3(minf(5.0, w * 0.8), 0.95, 0.12), Vector3.ZERO, Color("8a1d4a"))
	_box(sg, Vector3(minf(4.8, w * 0.77), 0.8, 0.14), Vector3(0, 0.075, 0), Color("fff1dc"))
	var l := Kit.label3(sg, "CAFETERÍA", Vector3(0, 0.48, 0.09), 104, Color("c22a63"))
	l.outline_size = 0
	# Rosquilla gigante en el tejado
	var dn: Node3D = Kit.m3("donut", n, Vector3(-w * 0.2 if level >= 4 else 0.0, top + 1.15, zc + 0.6), 3.3)
	dn.rotation = Vector3(PI / 2.0 - 0.15, 0, 0)
	_box(n, Vector3(0.18, 0.5, 0.18), Vector3(dn.position.x, top + 0.1, zc + 0.2), Color("8a94a8"))
	if level >= 4:
		Kit.m3("slush", n, Vector3(w * 0.28, top + 0.15, zc + 0.5), 2.7)
	# Terraza
	var tables: int = 0 if level < 2 else (2 if level < 4 else 3)
	for i: int in tables:
		var x: float = (i - (tables - 1) / 2.0) * (wd.x - 1.6) / maxf(2.0, tables)
		terrace(n, Vector3(x, 0.08, front + 2.2 + (0.7 if i % 2 == 1 else 0.0)), [Color("e4577f"), Color("3fae6a"), Color("3f9be8")][i], (i * 2 + level) % 6)
	for x: float in [-wd.x / 2.0 + 0.6, wd.x / 2.0 - 0.6]:
		Kit.m3("bush", n, Vector3(x, 0.08, front + 0.9), 1.1)
	if level < 2:
		Kit.m3("person_1", n, Vector3(-0.9, 0.08, front + 1.8), Kit.FOLK, PI)
		Kit.m3("person_4", n, Vector3(0.6, 0.08, front + 2.3), Kit.FOLK, PI + 0.5)
	if level >= 3:
		var z2: float = front + 1.3
		for i: int in 12:
			var t: float = i / 11.0
			Kit.box3(n, Vector3.ONE * 0.13, Vector3(lerpf(-w / 2.0, w / 2.0, t), 2.75 - sin(t * PI) * 0.35, z2), [Color("ffe27a"), Color("ff8fb8"), Color("8be0ff")][i % 3], true)
		for x: float in [-w / 2.0, w / 2.0]:
			_box(n, Vector3(0.09, 2.75, 0.09), Vector3(x, 0.08, z2), Color("7a4424"))


## Mesa de terraza del mapa con un cliente, a la escala de la gente.
static func terrace(n: Node3D, at: Vector3, col: Color, look: int) -> void:
	var t := Node3D.new()
	n.add_child(t)
	t.position = at
	t.scale = Vector3.ONE * Kit.FOLK * 1.15
	table(t, Vector3.ZERO, col, true)
	Kit.m3("person_%d_sit" % look, t, Vector3(-0.95, 0.04, 0), 0.9, PI / 2.0)


static func table(n: Node3D, at: Vector3, col: Color, parasol: bool) -> void:
	Build.cyl(n, 0.4, 0.05, at, Color("8a94a8"))
	Build.cyl(n, 0.06, 0.75, at, Color("8a94a8"))
	Build.cyl(n, 0.62, 0.07, at + Vector3(0, 0.75, 0), Color("ffffff"), -1.0, 22)
	Kit.m3("cup_coffee", n, at + Vector3(-0.2, 0.82, 0.1), 0.8)
	for x: float in [-0.95, 0.95]:
		Build.cyl(n, 0.26, 0.42, at + Vector3(x, 0, 0), col.darkened(0.15), -1.0, 14)
	if parasol:
		Build.cyl(n, 0.045, 2.3, at, Color("ffffff"))
		Build.cyl(n, 1.35, 0.5, at + Vector3(0, 1.95, 0), col, 0.05, 10)


# ---------------------------------------------------------------- barra
static func coffee_machine(n: Node3D, at: Vector3, s: float = 1.0) -> Node3D:
	var m := Node3D.new()
	n.add_child(m)
	m.position = at
	m.scale = Vector3.ONE * s
	_box(m, Vector3(1.7, 0.14, 0.9), Vector3.ZERO, Color("c3cad8"))
	_box(m, Vector3(1.6, 0.95, 0.4), Vector3(0, 0.14, -0.22), Color("e8494f"))
	_box(m, Vector3(1.7, 0.3, 0.86), Vector3(0, 0.85, 0), Color("e8494f"))
	_box(m, Vector3(1.72, 0.08, 0.88), Vector3(0, 1.13, 0), Color("dfe5ef"))
	for x: float in [-0.42, 0.42]:
		Build.cyl(m, 0.13, 0.16, Vector3(x, 0.7, 0.2), Color("8a94a8"))
		_box(m, Vector3(0.08, 0.06, 0.4), Vector3(x, 0.72, 0.45), Color("2b2e3b"))
		Kit.m3("cup_coffee", m, Vector3(x, 0.14, 0.2), 0.75)
	for i: int in 4:
		Kit.m3("cup_coffee", m, Vector3(-0.55 + i * 0.36, 1.2, 0), 0.6)
	return m


static func slush_machine(n: Node3D, at: Vector3, s: float = 1.0) -> void:
	var m := Node3D.new()
	n.add_child(m)
	m.position = at
	m.scale = Vector3.ONE * s
	_box(m, Vector3(1.8, 0.5, 0.8), Vector3.ZERO, Color("dfe5ef"))
	var fl: Array = Cafe.cfg()["options"]["slush"]
	for i: int in 3:
		var x: float = -0.58 + i * 0.58
		_box(m, Vector3(0.5, 0.75, 0.7), Vector3(x, 0.52, 0), Color(str(fl[i][1])))
		_box(m, Vector3(0.54, 0.1, 0.74), Vector3(x, 1.27, 0), Color.WHITE)
		_box(m, Vector3(0.1, 0.22, 0.1), Vector3(x, 0.4, 0.42), Color("2b2e3b"))


static func blender(n: Node3D, at: Vector3, col: Color, s: float = 1.0) -> void:
	var m := Node3D.new()
	n.add_child(m)
	m.position = at
	m.scale = Vector3.ONE * s
	Build.cyl(m, 0.3, 0.35, Vector3.ZERO, Color("2b2e3b"), 0.22)
	Build.cyl(m, 0.2, 0.6, Vector3(0, 0.36, 0), col, 0.29)
	Build.cyl(m, 0.3, 0.08, Vector3(0, 0.98, 0), Color("2b2e3b"))


## Vitrina con rosquillas.
static func showcase(n: Node3D, at: Vector3, w: float) -> void:
	var gl: Array = Cafe.cfg()["options"]["glazes"]
	_box(n, Vector3(w, 0.06, 0.8), at, Color.WHITE)
	_box(n, Vector3(w, 0.06, 0.8), at + Vector3(0, 0.62, 0), Color.WHITE)
	for x: float in [-w / 2.0 + 0.03, w / 2.0 - 0.03]:
		_box(n, Vector3(0.06, 0.62, 0.8), at + Vector3(x, 0, 0), Color("dfe5ef"))
	var k: int = int(w / 0.55)
	for r: int in 2:
		for i: int in k:
			var p := at + Vector3(-w / 2.0 + (i + 0.5) * w / k, 0.07 + r * 0.61, 0.05)
			donut(n, p, 0.52, Color(str(gl[(i + r) % gl.size()][1])))


## Rosquilla con su glaseado (transparente = sin glasear).
static func donut(n: Node, at: Vector3, s: float, glaze: Color) -> Node3D:
	var d: Node3D = Kit.m3("donut_plain", n, at, s)
	if glaze.a > 0.0:
		var t := torus(d, 0.27, 0.143, Vector3(0, 0.168, 0), glaze)
		t.scale.y = 0.86
	return d


# ---------------------------------------------------------------- vasos con capas
## Vaso transparente cuyo contenido se pinta por capas con `fill`.
class Glass:
	extends Node3D
	var r: float = 0.3
	var h: float = 1.0
	var layers: Array[MeshInstance3D] = []

	func _init(radius: float, height: float) -> void:
		r = radius
		h = height
		var g := Build.cyl(self, r, h + 0.06, Vector3.ZERO, Color(0.85, 0.95, 1.0, 0.28), r * 1.12, 26)
		var m := (g.mesh as CylinderMesh).material as StandardMaterial3D
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.1
		CafeArt.torus(self, r * 1.12, 0.018, Vector3(0, h + 0.06, 0), Color(1, 1, 1))
		Build.cyl(self, r * 0.98, 0.04, Vector3.ZERO, Color("dfeaf6"), -1.0, 26)

	## Radio interior a una altura (0-1).
	func rad(v: float) -> float:
		return r * lerpf(0.93, 1.04, v)

	## list = [[color, cantidad 0-1], …] de abajo arriba.
	func fill(list: Array) -> void:
		while layers.size() < list.size():
			layers.append(Build.cyl(self, r, 0.1, Vector3.ZERO, Color.WHITE, -1.0, 26))
		var y: float = 0.0
		for i: int in layers.size():
			var mi: MeshInstance3D = layers[i]
			mi.visible = i < list.size() and float(list[i][1]) > 0.004
			if not mi.visible:
				continue
			var a: float = float(list[i][1])
			var c := mi.mesh as CylinderMesh
			c.bottom_radius = rad(y)
			c.top_radius = rad(y + a)
			c.height = a * h
			(c.material as StandardMaterial3D).albedo_color = list[i][0]
			mi.position.y = 0.04 + (y + a / 2.0) * h
			y += a

	## Línea de llenado.
	func mark(v: float, col: Color) -> MeshInstance3D:
		var t := CafeArt.torus(self, r * lerpf(1.0, 1.12, v) + 0.012, 0.016, Vector3(0, 0.04 + v * h, 0), col, true)
		return t
