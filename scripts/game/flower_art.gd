class_name FlowerArt
extends RefCounted
## Flores en el mapa: de huerto al aire libre a invernadero y de ahí a vivero. 8×6 u dentro de su parcela.

const GLASS := Color(0.75, 0.95, 1.0, 0.24)
const KINDS: Array[String] = ["fl_rosa", "fl_tulipan", "fl_girasol", "fl_margarita", "fl_lavanda"]


static func _s(n: Node3D, size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	return Build.slab(n, size, pos, col)


## Bancal con una hilera de flores.
static func bed(n: Node3D, at: Vector3, w: float, kind: int, k: float = 0.75) -> void:
	_s(n, Vector3(w, 0.24, 0.72), at, Color("9a6438"))
	_s(n, Vector3(w - 0.12, 0.06, 0.6), at + Vector3(0, 0.22, 0), Color("5b3a26"))
	var xf: Array[Transform3D] = []
	var m: int = maxi(3, int(w / 0.42))
	for i: int in m:
		for r: int in 2:
			xf.append(Transform3D(Basis(Vector3.UP, i * 1.7 + r).scaled(Vector3.ONE * k), at + Vector3(-w / 2.0 + (i + 0.5) * w / m, 0.24, -0.14 + r * 0.28)))
	Kit.multi(n, KINDS[kind % KINDS.size()], xf)


## Nave de cristal con cubierta a dos aguas.
static func glasshouse(n: Node3D, at: Vector3, size: Vector3) -> void:
	var fr := Color("f2f7f4")
	_s(n, Vector3(size.x, 0.3, size.z), at, Color("c9d4cc"))
	for z: float in [-size.z / 2.0, size.z / 2.0]:
		Kit.box3(n, Vector3(size.x, size.y, 0.05), at + Vector3(0, 0.3 + size.y / 2.0, z), GLASS, true)
	for x: float in [-size.x / 2.0, size.x / 2.0]:
		Kit.box3(n, Vector3(0.05, size.y, size.z), at + Vector3(x, 0.3 + size.y / 2.0, 0), GLASS, true)
	var hh: float = size.z * 0.28
	var sl: float = Vector2(size.z / 2.0, hh).length()
	var top: float = at.y + 0.3 + size.y
	for sg: float in [-1.0, 1.0]:
		var r := Kit.box3(n, Vector3(size.x + 0.1, 0.05, sl + 0.06), Vector3(at.x, top + hh / 2.0, at.z + sg * size.z / 4.0), GLASS, true)
		r.rotation.x = sg * atan2(hh, size.z / 2.0)
	var k: int = maxi(3, int(size.x / 1.1))
	for i: int in k + 1:
		var x: float = at.x - size.x / 2.0 + size.x * i / k
		for z: float in [-size.z / 2.0, size.z / 2.0]:
			_s(n, Vector3(0.09, size.y, 0.09), Vector3(x, at.y + 0.3, at.z + z), fr)
		for sg: float in [-1.0, 1.0]:
			var b := Kit.box3(n, Vector3(0.08, 0.08, sl), Vector3(x, top + hh / 2.0, at.z + sg * size.z / 4.0), fr)
			b.rotation.x = sg * atan2(hh, size.z / 2.0)
	Kit.box3(n, Vector3(size.x + 0.1, 0.12, 0.12), Vector3(at.x, top + hh, at.z), Color("3fae6a"))
	for z: float in [-size.z / 2.0, size.z / 2.0]:
		Kit.box3(n, Vector3(size.x + 0.1, 0.1, 0.1), Vector3(at.x, top, at.z + z), fr)


static func plate(n: Node3D, t: String, at: Vector3, w: float) -> void:
	var g := Node3D.new()
	n.add_child(g)
	g.position = at
	g.rotation.x = -0.45
	_s(g, Vector3(w, 0.72, 0.1), Vector3.ZERO, Color("1f7a45"))
	_s(g, Vector3(w - 0.14, 0.58, 0.12), Vector3(0, 0.07, 0), Color("fff8e6"))
	var l := Kit.label3(g, t, Vector3(0, 0.36, 0.08), 74, Color("1f7a45"))
	l.outline_size = 0


static func building(n: Node3D, w: float, d: float, level: int) -> void:
	_s(n, Vector3(w - 0.1, 0.1, d - 0.1), Vector3.ZERO, Color("a9cf83") if level < 3 else Color("cfd9c4"))
	_s(n, Vector3(1.3, 0.03, d - 0.4), Vector3(w / 2.0 - 2.7, 0.1, 0), Color("e2cfa4"))
	# Caseta
	var hx: float = w / 2.0 - 1.1
	_s(n, Vector3(1.7, 1.3, 1.7), Vector3(hx, 0.1, -d / 2.0 + 1.2), Color("d9a05f"))
	for sg: float in [-1.0, 1.0]:
		var r := Kit.box3(n, Vector3(1.9, 0.1, 1.2), Vector3(hx, 1.72, -d / 2.0 + 1.2 + sg * 0.48), Color("3fae6a"))
		r.rotation.x = sg * 0.62
	_s(n, Vector3(0.55, 0.95, 0.06), Vector3(hx, 0.1, -d / 2.0 + 2.06), Color("7a4a24"))
	var beds: float = w - 3.7
	var bx: float = -w / 2.0 + 0.3 + beds / 2.0
	var rows: int = 4
	for i: int in rows:
		bed(n, Vector3(bx, 0.1, -d / 2.0 + 0.95 + i * 1.12), beds, i + (1 if level >= 6 else 0))
	Kit.m3("c_lola" if level < 3 else "worker_work_g", n, Vector3(w / 2.0 - 2.7, 0.12, 0.6), Kit.FOLK * 0.9, 0.6)
	if level < 3:
		plate(n, "HUERTO", Vector3(bx, 0.35, d / 2.0 - 0.55), 2.7)
		for i: int in 5:
			_s(n, Vector3(0.08, 0.5, 0.08), Vector3(-w / 2.0 + 0.3 + i * (w - 0.6) / 4.0, 0.1, -d / 2.0 + 0.2), Color("b98352"))
		_s(n, Vector3(w - 0.6, 0.07, 0.05), Vector3(0, 0.45, -d / 2.0 + 0.2), Color("b98352"))
	if level >= 2:
		# Depósito de riego y mesa de ramos
		var tk := Vector3(w / 2.0 - 0.8, 0.1, 0.3)
		for q: Vector2 in [Vector2(-0.35, -0.35), Vector2(0.35, -0.35), Vector2(-0.35, 0.35), Vector2(0.35, 0.35)]:
			_s(n, Vector3(0.1, 1.1, 0.1), tk + Vector3(q.x, 0, q.y), Color("8a94a8"))
		Build.cyl(n, 0.55, 0.9, tk + Vector3(0, 1.1, 0), Color("4ea6e0"), -1.0, 16)
		Build.cyl(n, 0.58, 0.25, tk + Vector3(0, 2.0, 0), Color("2f74d8"), 0.05, 16)
		_s(n, Vector3(1.5, 0.55, 0.6), Vector3(w / 2.0 - 1.1, 0.1, d / 2.0 - 0.7), Color("c4849c"))
		Kit.m3("p_rosas", n, Vector3(w / 2.0 - 1.5, 0.65, d / 2.0 - 0.7), 0.9)
		Kit.m3("p_margaritas", n, Vector3(w / 2.0 - 0.8, 0.65, d / 2.0 - 0.7), 0.9)
	if level >= 3:
		glasshouse(n, Vector3(bx, 0.1, -0.35), Vector3(beds + 0.3, 1.55, d - 1.3))
		plate(n, "INVERNADERO" if level < 7 else "VIVERO", Vector3(bx, 2.0, d / 2.0 - 0.95), 3.4)
	if level >= 4:
		var ar: Node3D = Kit.m3("heart_arch", n, Vector3(w / 2.0 - 2.7, 0.0, d / 2.0 - 0.35), 0.8)
		ar.position.y = 0.1
	if level >= 5:
		for i: int in 2:
			var fx: float = bx - 1.0 + i * 2.0
			var fan := Build.cyl(n, 0.36, 0.12, Vector3.ZERO, Color("dfe6f0"), -1.0, 18)
			fan.rotation.x = PI / 2.0
			fan.position = Vector3(fx, 1.35, -d / 2.0 + 0.28)
		_s(n, Vector3(0.5, 0.5, 0.5), Vector3(bx - beds / 2.0 + 0.3, 2.35, -0.35), Color("9aa3b8"))
	if level >= 6:
		glasshouse(n, Vector3(w / 2.0 - 1.1, 1.5, -d / 2.0 + 1.2), Vector3(1.9, 0.9, 1.9))
		for i: int in 3:
			Kit.m3("p_orquidea", n, Vector3(w / 2.0 - 1.6 + i * 0.5, 1.8, -d / 2.0 + 1.2), 0.9)
	if level >= 7:
		# Exposición delante, junto a la calle
		CafeArt.awning(n, 2.6, Vector3(w / 2.0 - 1.4, 1.75, d / 2.0 - 0.6), Color("3fae6a"), Color.WHITE, 0.9)
		for i: int in 5:
			Kit.m3(["pot_rosa", "pot_girasol", "p_lavanda", "pot_tulipan", "p_bonsai"][i], n, Vector3(-w / 2.0 + 0.6 + i * 0.75, 0.1, d / 2.0 - 0.35), 0.8, i)
	if level >= 8:
		for i: int in 3:
			var sp := Kit.box3(n, Vector3(1.1, 0.05, 0.9), Vector3(bx - 1.4 + i * 1.4, 2.62, 0.55), Color("2b4a9b"))
			sp.rotation.x = 0.5
		Build.cyl(n, 0.32, 0.6, Vector3(w / 2.0 - 0.6, 0.1, 1.5), Color("6fae4a"), 0.36, 12)
	if level >= 9:
		var c := Vector3(bx, 2.7, -0.6)
		for i: int in 5:
			var a: float = i / 5.0 * PI / 2.0
			Build.cyl(n, 1.5 * cos(a), 0.28, c + Vector3(0, 1.4 * sin(a), 0), GLASS, 1.5 * cos(a + PI / 10.0), 20)
		Build.cyl(n, 0.1, 1.0, c, Color("8a5a2b"), 0.07, 8)
		for i: int in 6:
			var lf := Kit.box3(n, Vector3(0.75, 0.04, 0.2), c + Vector3(cos(i * PI / 3.0) * 0.35, 1.0, sin(i * PI / 3.0) * 0.35), Color("3fae4a"))
			lf.rotation = Vector3(0, -i * PI / 3.0, -0.35)
	if level >= 10:
		Kit.m3("arm_green", n, Vector3(w / 2.0 - 2.7, 0.1, -1.6), 0.55, 1.2)
		Kit.m3("arm_green", n, Vector3(w / 2.0 - 2.7, 0.1, 1.7), 0.55, -1.2)


## Interior: bancales de cultivo y mesa de siembra junto a la cinta de Producción.
static func machines(root: Node3D) -> void:
	for i: int in 2:
		bed(root, Vector3(-6.4, 0.0, 4.8 + i * 1.3), 4.6, i, 1.0)
	Kit.box3(root, Vector3(2.4, 0.85, 1.2), Vector3(-6.6, 0.42, 1.6), Color("b98352"))
	for i: int in 4:
		Kit.m3(["pot_empty", "pot_rosa", "pot_margarita", "pot_empty"][i], root, Vector3(-7.4 + i * 0.55, 0.86, 1.6), 0.75)
	glasshouse(root, Vector3(-3.0, 0.0, 1.6), Vector3(2.6, 1.3, 1.5))
	Kit.m3("watering", root, Vector3(-4.0, 0, 3.4), 1.1, 0.4)


static func finish(dyn: Node3D) -> void:
	for x: float in [-1.0, 1.0]:
		_s(dyn, Vector3(0.14, 2.0, 1.6), Vector3(x, 0, 1.6), Color("3fae6a"))
	_s(dyn, Vector3(2.2, 0.18, 1.7), Vector3(0, 2.0, 1.6), Color("f2f7f4"))
	for i: int in 4:
		Build.cyl(dyn, 0.07, 0.3, Vector3(-0.6 + i * 0.4, 1.7, 1.6), Color("4ea6e0"), 0.03, 8)
