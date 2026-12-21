class_name FactoryLevels
extends RefCounted
## Aspecto de la fábrica en sus 10 niveles. Cada nivel añade algo visible sobre el anterior, al estilo
## del ayuntamiento de Clash of Clans, y Alimentación, Golosinas y Juguetería suman lo propio de su
## actividad (ver _themed y data → "themes"). El edificio ocupa 8x6 u dentro de su parcela de 16x12.
##  1 Taller · 2 Taller ampliado · 3 Fábrica · 4 Fábrica con 2.º muelle · 5 Planta acristalada
##  6 Silos y cinta elevada · 7 Sede con torre de oficinas · 8 Fábrica verde (solar y cubierta vegetal)
##  9 Buque insignia (escultura gigante y fachada LED) · 10 Automatizada (robots, subestación, mantenimiento)

const NAMES: Array[String] = ["", "Taller", "Taller ampliado", "Fábrica", "Fábrica con 2.º muelle", "Planta acristalada",
	"Silos y cinta elevada", "Sede con torre de oficinas", "Fábrica verde", "Buque insignia", "Automatizada"]


static func slab(n: Node3D, size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	return Build.slab(n, size, pos, col)


static func cyl(n: Node3D, r: float, h: float, pos: Vector3, col: Color, top: float = -1.0, seg: int = 14) -> MeshInstance3D:
	return Build.cyl(n, r, h, pos, col, top, seg)


static func model(n: Node3D, id: String, w: float, d: float, level: int) -> void:
	var th: Dictionary = Build._theme(id)
	var acc: Color = th["acc"]
	if level <= 2:
		Build._workshop(n, id, w, d)
		if level == 2:
			_lean_to(n, w, d, acc)
			_themed(n, id, w, d, level)
		return
	Build._factory(n, id, w, d, level >= 10)
	if level >= 4:
		_second_dock(n, w, d, acc)
	if level >= 5 and level < 10:
		Build._industry_upgrade(n, id, w, d, false)
	if level >= 6:
		_silos(n, w, d, acc)
	if level >= 7:
		_tower(n, w, d, th)
	if level >= 8:
		_green(n, w, d)
	if level >= 9:
		_flagship(n, w, d, th)
	if level >= 10:
		Build._industry_upgrade(n, id, w, d, true)
	_themed(n, id, w, d, level)


## Nv 2: cobertizo lateral, solera de hormigón, carretilla y cartel con bombillas.
static func _lean_to(n: Node3D, w: float, d: float, acc: Color) -> void:
	slab(n, Vector3(w * 0.42, 0.04, d * 0.5), Vector3(w * 0.2, 0.1, -d * 0.12), Color("c9cdd6"))
	for x: float in [w * 0.05, w * 0.38]:
		for z: float in [-d * 0.32, d * 0.08]:
			slab(n, Vector3(0.1, 1.5, 0.1), Vector3(x, 0.1, z), Color("8a94a8"))
	var r := Kit.box3(n, Vector3(w * 0.4, 0.1, d * 0.5), Vector3(w * 0.21, 1.7, -d * 0.12), acc.lightened(0.15))
	r.rotation.x = 0.12
	Kit.m3("forklift", n, Vector3(w * 0.25, 0.1, -d * 0.05), 0.5, 0.6)
	Kit.m3("pallet_stack", n, Vector3(w * 0.12, 0.1, -d * 0.25), 0.45, 0.0)
	for k: int in 5:
		Kit.box3(n, Vector3(0.1, 0.1, 0.05), Vector3(w / 2.0 - 2.4 + k * 0.45, 1.62, d / 2.0 - 0.44), Color("fff3a0"), true)


## Nv 4: segundo muelle con marquesina amarilla, camión, rejillas en el tejado y franja pintada.
static func _second_dock(n: Node3D, w: float, d: float, acc: Color) -> void:
	var hx: float = -0.9
	var hw: float = w - 2.4
	var hz: float = -0.5
	var hd: float = d - 2.0
	slab(n, Vector3(hw + 0.06, 0.18, hd + 0.06), Vector3(hx, 0.55, hz), acc)
	for i: int in 3:
		cyl(n, 0.22, 0.35, Vector3(hx - hw / 3.0 + i * hw / 3.0, 3.25, hz - hd / 4.0), Color("c3c9d4"), 0.15, 10)
	Kit.m3("worker_carry", n, Vector3(w / 2.0 - 1.4, 0.12, d / 2.0 - 0.4), 0.7, -0.6)


## Nv 6: dos silos altos detrás con pasarela y cinta elevada hasta la nave.
static func _silos(n: Node3D, w: float, d: float, acc: Color) -> void:
	var x0: float = -w / 2.0 - 0.55
	for i: int in 2:
		var p := Vector3(x0, 0.0, -d / 2.0 + 0.6 + i * 1.25)
		cyl(n, 0.55, 4.6, p, Color("eef1f8"), -1.0, 16)
		cyl(n, 0.58, 0.5, p + Vector3(0, 4.6, 0), acc, 0.1, 16)
		cyl(n, 0.57, 0.12, p + Vector3(0, 2.0, 0), acc, -1.0, 16)
	slab(n, Vector3(0.25, 0.25, 1.4), Vector3(x0, 4.3, -d / 2.0 + 1.22), Color("8a94a8"))
	var belt := Kit.box3(n, Vector3(2.2, 0.18, 0.4), Vector3(x0 + 1.2, 3.75, -d / 2.0 + 1.22), Color("4b5468"))
	belt.rotation.z = -0.35
	for k: int in 3:
		slab(n, Vector3(0.08, 3.3 - k * 0.35, 0.08), Vector3(x0 + 0.5 + k * 0.6, 0.0, -d / 2.0 + 1.22), Color("8a94a8"))


## Nv 7: torre de oficinas acristalada de 4 plantas en la esquina delantera izquierda y aparcamiento.
static func _tower(n: Node3D, w: float, d: float, th: Dictionary) -> void:
	var p := Vector3(-w / 2.0 - 0.15, 0.0, d / 2.0 + 0.5)
	slab(n, Vector3(1.6, 5.6, 1.5), p, Color("eaf2ff"))
	for y: int in 5:
		slab(n, Vector3(1.74, 0.55, 1.64), p + Vector3(0, 0.6 + y * 1.0, 0), th["glass"])
	slab(n, Vector3(1.9, 0.3, 1.8), p + Vector3(0, 5.6, 0), (th["acc"] as Color).darkened(0.2))
	cyl(n, 0.04, 1.0, p + Vector3(0.5, 5.9, 0.4), Color("dfe6f0"), -1.0, 6)
	for i: int in 3:
		slab(n, Vector3(0.06, 0.02, 1.0), Vector3(w / 2.0 - 2.9 + i * 0.85, 0.12, d / 2.0 + 0.55), Color("ffffff"))
	var cols: Array[Color] = [Color("2f74d8"), Color("ffffff"), Color("e8494f")]
	for i: int in 2:
		var car := Node3D.new()
		n.add_child(car)
		car.position = Vector3(w / 2.0 - 2.5 + i * 0.85, 0.12, d / 2.0 + 0.55)
		car.rotation.y = PI / 2.0
		slab(car, Vector3(1.2, 0.3, 0.6), Vector3.ZERO, cols[i])
		slab(car, Vector3(0.65, 0.26, 0.54), Vector3(-0.08, 0.3, 0), Color("a8e4ff"))


## Nv 8: placas solares en la nave, cubierta vegetal con arbustos y cargador de coches eléctricos.
static func _green(n: Node3D, w: float, d: float) -> void:
	var hx: float = -0.9
	var hw: float = w - 2.4
	var hz: float = -0.5
	var hd: float = d - 2.0
	for i: int in 3:
		var pnl := Kit.box3(n, Vector3(hw / 3.0 - 0.3, 0.06, 1.0), Vector3(hx - hw / 3.0 + i * hw / 3.0, 3.55, hz + hd / 2.0 - 0.6), Color("1d3f8c"))
		pnl.rotation.x = -0.3
	slab(n, Vector3(hw * 0.5, 0.12, 0.9), Vector3(hx + hw * 0.15, 3.35, hz - hd / 2.0 + 0.6), Color("6fbf4a"))
	for i: int in 4:
		Kit.m3("bush", n, Vector3(hx - hw * 0.05 + i * hw * 0.12, 3.45, hz - hd / 2.0 + 0.6), 0.45, i)
	slab(n, Vector3(0.3, 0.9, 0.25), Vector3(w / 2.0 + 0.55, 0.12, d / 2.0 + 0.5), Color("3fcf5e"))
	Kit.box3(n, Vector3(0.2, 0.2, 0.05), Vector3(w / 2.0 + 0.55, 0.8, d / 2.0 + 0.64), Color("7dff9b"), true)


## Nv 9: escultura gigante del producto sobre un pedestal y fachada con luces LED.
static func _flagship(n: Node3D, w: float, d: float, th: Dictionary) -> void:
	var p := Vector3(w / 2.0 + 0.1, 0.0, d / 2.0 + 0.75)
	cyl(n, 0.75, 0.5, p, Color("eef1f8"), -1.0, 16)
	cyl(n, 0.8, 0.1, p + Vector3(0, 0.5, 0), Color("ffd21f"), -1.0, 16)
	match str(th["decor"]):
		"lollipop":
			_candy_wheel(n, p + Vector3(0, 0.6, 0))
		"toy_teddy":
			_toy_robot(n, p + Vector3(0, 0.6, 0))
		_:
			Kit.m3(str(th["decor"]), n, p + Vector3(0, 0.6, 0), 3.6, -0.5)
	var hx: float = -0.9
	var hw: float = w - 2.4
	var front: float = -0.5 + (d - 2.0) / 2.0
	for k: int in 9:
		var c: Color = [Color("ff4b55"), Color("ffd21f"), Color("3fcf5e"), Color("2f8cff"), Color("b07cff")][k % 5]
		Kit.box3(n, Vector3(0.38, 0.1, 0.05), Vector3(hx - hw / 2.0 + 0.4 + k * (hw - 0.8) / 8.0, 2.35, front + 0.08), c, true)


## Lo propio de cada fábrica: lo que añade su nivel según su actividad.
static func _themed(n: Node3D, id: String, w: float, d: float, level: int) -> void:
	var front: float = d / 2.0 + 0.75
	match id:
		"alimentacion":
			if level == 2:
				for i: int in 2:
					var p := Vector3(-0.2 + i * 1.0, 0.1, d / 2.0 - 0.9)
					cyl(n, 0.42, 1.5, p, Color("eef1f8"))
					cyl(n, 0.43, 0.25, p + Vector3(0, 0.6, 0), Color("55b7f0"))
					cyl(n, 0.42, 0.3, p + Vector3(0, 1.5, 0), Color("c3c9d4"), 0.1)
			if level >= 4:
				# Cámara frigorífica
				slab(n, Vector3(2.2, 1.5, 1.3), Vector3(-1.9, 0.1, front), Color("f4fbff"))
				slab(n, Vector3(2.24, 0.25, 1.34), Vector3(-1.9, 0.75, front), Color("55b7f0"))
				slab(n, Vector3(0.6, 0.35, 0.6), Vector3(-1.9, 1.6, front), Color("9aa3b8"))
				_tag(n, "FRÍO", Vector3(-1.9, 1.2, front + 0.7), Color("1d6fb8"))
			if level >= 5:
				slab(n, Vector3(1.5, 1.1, 1.2), Vector3(0.3, 0.1, front), Color("b9f0e6"))
				slab(n, Vector3(1.6, 0.12, 1.3), Vector3(0.3, 1.2, front), Color("ffffff"))
				_tag(n, "LAB", Vector3(0.3, 0.8, front + 0.65), Color("1f8f7e"))
			if level >= 7:
				var t: Node3D = Kit.m3("truck", n, Vector3(0.6, 0.1, d / 2.0 + 2.1), 0.42, 0.0)
				slab(t, Vector3(3.4, 0.3, 1.9), Vector3(-0.8, 2.6, 0), Color("55b7f0"))
			if level >= 8:
				slab(n, Vector3(2.4, 0.8, 1.0), Vector3(-1.2, 4.75, -1.4), Color("c9f5d2"))
				for i: int in 3:
					Kit.m3("bush", n, Vector3(-2.0 + i * 0.8, 4.8, -1.4), 0.4, i)
		"golosinas":
			if level == 2:
				for i: int in 2:
					var p := Vector3(-0.2 + i * 1.1, 0.1, d / 2.0 - 0.9)
					cyl(n, 0.5, 0.75, p, Color("c9743a"), 0.42)
					cyl(n, 0.4, 0.06, p + Vector3(0, 0.75, 0), Color("ff8fd8"))
			if level >= 4:
				# Fuente de chocolate
				var c := Vector3(-1.9, 0.1, front)
				cyl(n, 0.95, 0.35, c, Color("ffe1c2"), -1.0, 18)
				cyl(n, 0.82, 0.06, c + Vector3(0, 0.35, 0), Color("6b3a1e"), -1.0, 18)
				for i: int in 3:
					cyl(n, 0.62 - i * 0.18, 0.12, c + Vector3(0, 0.7 + i * 0.45, 0), Color("7d4524"), -1.0, 16)
					cyl(n, 0.5 - i * 0.16, 0.45, c + Vector3(0, 0.35 + i * 0.45, 0), Color("5a2f17"), 0.1, 12)
			if level >= 5:
				slab(n, Vector3(1.9, 0.95, 0.9), Vector3(0.4, 0.1, front), Color("d8f3ff"))
				slab(n, Vector3(2.2, 0.35, 0.5), Vector3(0.4, 0.1, front), Color("4b5468"))
				_tag(n, "ENFRIADO", Vector3(0.4, 0.8, front + 0.5), Color("a65be0"))
			if level >= 7:
				var q := Vector3(0.2, 0.1, d / 2.0 + 2.0)
				slab(n, Vector3(2.0, 1.2, 1.0), q, Color("fff1f8"))
				Build._awning(n, q.x, q.z + 0.5, 2.2, Color("ff8fd8"), Color("ffffff"))
				_tag(n, "TIENDA", q + Vector3(0, 0.65, 0.55), Color("8b3fd1"))
			if level >= 8:
				for i: int in 2:
					cyl(n, 0.4, 1.2, Vector3(-2.2 + i * 1.1, 4.7, -1.4), Color("7ed58a"))
		"jugueteria":
			if level == 2:
				slab(n, Vector3(1.8, 0.7, 0.7), Vector3(0.3, 0.1, d / 2.0 - 0.9), Color("d98f45"))
				Kit.m3("toy_teddy", n, Vector3(0.0, 0.8, d / 2.0 - 0.9), 0.9, 0.3)
				slab(n, Vector3(0.4, 0.4, 0.25), Vector3(0.8, 0.8, d / 2.0 - 0.9), Color("2b2e3b"))
			if level >= 4:
				# Inyectora de plástico
				slab(n, Vector3(2.2, 0.8, 1.0), Vector3(-1.9, 0.1, front), Color("ffc928"))
				slab(n, Vector3(0.7, 1.3, 0.9), Vector3(-2.6, 0.1, front), Color("2f74d8"))
				cyl(n, 0.18, 0.7, Vector3(-1.4, 0.9, front), Color("ff4b55"), 0.45, 10)
				Kit.m3("toy_body_blue", n, Vector3(-0.6, 0.12, front + 0.2), 0.7)
			if level >= 5:
				# Pista de pruebas
				slab(n, Vector3(2.4, 0.06, 1.2), Vector3(0.9, 0.1, front), Color("5f6678"))
				slab(n, Vector3(2.0, 0.03, 0.08), Vector3(0.9, 0.16, front), Color("ffffff"))
				Kit.m3("toy_car_red", n, Vector3(0.4, 0.16, front - 0.3), 0.9, 0.0)
				Kit.m3("toy_car_green", n, Vector3(1.4, 0.16, front + 0.3), 0.9, PI)
			if level >= 7:
				Kit.m3("toy_blocks", n, Vector3(-w / 2.0 - 0.15, 6.0, d / 2.0 + 0.5), 1.4, 0.4)
			if level >= 8:
				cyl(n, 0.25, 0.9, Vector3(-1.6, 4.7, -1.4), Color("3fcf5e"), 0.75, 12)
				_tag(n, "♻", Vector3(-1.6, 5.5, -0.7), Color("1f8f4e"))


static func _tag(n: Node3D, t: String, pos: Vector3, col: Color) -> void:
	var l := Kit.label3(n, t, pos, 44, Color("ffffff"))
	l.outline_modulate = col


## Nv 9 de Golosinas: noria de caramelos.
static func _candy_wheel(n: Node3D, at: Vector3) -> void:
	for s: float in [-0.35, 0.35]:
		var leg := Kit.box3(n, Vector3(0.12, 2.4, 0.12), at + Vector3(s, 1.1, 0), Color("ffffff"))
		leg.rotation.z = s * 0.7
	var wheel := Node3D.new()
	n.add_child(wheel)
	wheel.position = at + Vector3(0, 2.2, 0.2)
	wheel.rotation.y = -0.4
	var cols: Array[String] = ["candy_red", "candy_yellow", "candy_blue", "candy_green"]
	for i: int in 8:
		var a: float = TAU * i / 8.0
		var spoke := Kit.box3(wheel, Vector3(1.5, 0.07, 0.07), Vector3(cos(a), sin(a), 0) * 0.75, Color("ff8fd8") if i % 2 == 0 else Color("ffffff"))
		spoke.rotation.z = a
		Kit.m3(cols[i % 4], wheel, Vector3(cos(a), sin(a), 0) * 1.5 + Vector3(0, -0.15, 0), 1.3)


## Nv 9 de Juguetería: robot gigante de juguete.
static func _toy_robot(n: Node3D, at: Vector3) -> void:
	var r := Node3D.new()
	n.add_child(r)
	r.position = at
	r.rotation.y = -0.4
	for s: float in [-0.3, 0.3]:
		slab(r, Vector3(0.4, 0.8, 0.45), Vector3(s, 0, 0), Color("2f74d8"))
		slab(r, Vector3(0.28, 1.0, 0.35), Vector3(s * 2.6, 0.9, 0), Color("ffc928"))
	slab(r, Vector3(1.2, 1.2, 0.7), Vector3(0, 0.8, 0), Color("ff4b55"))
	slab(r, Vector3(0.6, 0.35, 0.05), Vector3(0, 1.3, 0.36), Color("ffffff"))
	slab(r, Vector3(0.85, 0.7, 0.65), Vector3(0, 2.05, 0), Color("c3c9d4"))
	for s: float in [-0.2, 0.2]:
		Kit.box3(r, Vector3(0.18, 0.18, 0.05), Vector3(s, 2.45, 0.34), Color("7ff0ff"), true)
	cyl(r, 0.05, 0.4, Vector3(0, 2.75, 0), Color("6b748c"))
	Kit.box3(r, Vector3(0.2, 0.2, 0.2), Vector3(0, 3.2, 0), Color("ff4b55"), true)


# ---------------------------------------------------------------- instalaciones del patio
## Edificio de una instalación (3 × 2,5 u), más alto y completo con cada nivel (1-3).
static func annex(n: Node3D, look: String, level: int, acc: Color) -> void:
	var h: float = 1.1 + level * 0.45
	slab(n, Vector3(3.1, 0.06, 2.5), Vector3.ZERO, Color("c3c9d4"))
	match look:
		"store":
			slab(n, Vector3(2.8, h, 1.9), Vector3(0, 0.06, -0.2), Color("dfe6f0"))
			slab(n, Vector3(3.0, 0.16, 2.1), Vector3(0, h + 0.06, -0.2), acc)
			slab(n, Vector3(1.1, 0.95, 0.06), Vector3(-0.5, 0.06, 0.77), Color("4b5468"))
			for i: int in level:
				Kit.m3("pallet_stack", n, Vector3(1.1 - i * 0.7, 0.06, 0.95), 0.36, 0.2 * i)
		"dock":
			slab(n, Vector3(2.8, 0.55, 1.6), Vector3(0, 0.06, -0.4), Color("8a94a8"))
			slab(n, Vector3(2.8, 0.1, 0.1), Vector3(0, 0.6, 0.4), Color("ffc928"))
			slab(n, Vector3(3.0, 0.12, 1.4), Vector3(0, 1.7, -0.5), acc)
			for x: float in [-1.3, 1.3]:
				slab(n, Vector3(0.12, 1.7, 0.12), Vector3(x, 0.06, 0.1), Color("6b748c"))
			for i: int in level:
				Kit.m3("box", n, Vector3(-0.9 + i * 0.8, 0.62, -0.4), 0.8, 0.2 * i)
			Kit.m3("truck", n, Vector3(0, 0.06, 0.95), 0.32, 0.0)
		"cold":
			slab(n, Vector3(2.8, h, 1.9), Vector3(0, 0.06, -0.2), Color("f4fbff"))
			slab(n, Vector3(2.84, 0.3, 1.94), Vector3(0, h * 0.55, -0.2), Color("55b7f0"))
			for i: int in level:
				slab(n, Vector3(0.6, 0.35, 0.6), Vector3(-0.9 + i * 0.9, h + 0.06, -0.3), Color("9aa3b8"))
			slab(n, Vector3(0.9, 0.95, 0.06), Vector3(0, 0.06, 0.77), Color("2f8cff"))
		"office":
			slab(n, Vector3(2.0, h + 0.6, 1.7), Vector3(-0.3, 0.06, -0.2), Color("f6ead2"))
			for i: int in level + 1:
				slab(n, Vector3(1.7, 0.32, 0.05), Vector3(-0.3, 0.5 + i * 0.52, 0.66), Color("9fe0f5"))
			slab(n, Vector3(2.2, 0.14, 1.9), Vector3(-0.3, h + 0.66, -0.2), acc)
			Kit.m3("bush", n, Vector3(1.1, 0.06, 0.6), 0.5)
		"workshop":
			slab(n, Vector3(2.8, h, 1.8), Vector3(0, 0.06, -0.3), acc.lightened(0.55))
			for i: int in 3:
				var rf := Kit.box3(n, Vector3(0.95, 0.12, 1.9), Vector3(-0.93 + i * 0.93, h + 0.22, -0.3), acc)
				rf.rotation.z = 0.35
			slab(n, Vector3(0.9, 0.9, 0.06), Vector3(-0.6, 0.06, 0.62), Color("4b5468"))
			for i: int in level:
				Kit.m3("barrel", n, Vector3(1.2 - i * 0.5, 0.06, 0.95), 0.35)
		"dry":
			slab(n, Vector3(2.8, h, 1.9), Vector3(0, 0.06, -0.2), Color("fff1f8"))
			slab(n, Vector3(3.0, 0.16, 2.1), Vector3(0, h + 0.06, -0.2), acc)
			for i: int in level:
				cyl(n, 0.28, 0.35, Vector3(-0.9 + i * 0.9, h + 0.2, -0.2), Color("c3c9d4"), -1.0, 12)
				Kit.m3("mold_tray", n, Vector3(-0.8 + i * 0.8, 0.1, 0.95), 0.35)
		_:
			slab(n, Vector3(2.8, h, 1.9), Vector3(0, 0.06, -0.2), Color("b9f0e6"))
			for i: int in 4:
				slab(n, Vector3(0.08, h, 1.94), Vector3(-1.35 + i * 0.9, 0.06, -0.2), Color("ffffff"))
			slab(n, Vector3(3.0, 0.14, 2.1), Vector3(0, h + 0.06, -0.2), Color("ffffff"))
			for i: int in level:
				Kit.m3("toy_ball", n, Vector3(-0.8 + i * 0.8, 0.1, 0.95), 0.5)


## Hueco libre para una instalación.
static func empty_slot(n: Node3D) -> void:
	slab(n, Vector3(3.0, 0.03, 2.4), Vector3.ZERO, Color("bcae88"))
	for x: float in [-1.4, 1.4]:
		slab(n, Vector3(0.08, 0.03, 2.2), Vector3(x, 0.03, 0), Color("ffffff"))
	for z: float in [-1.1, 1.1]:
		slab(n, Vector3(2.8, 0.03, 0.08), Vector3(0, 0.03, z), Color("ffffff"))


## Contenedor de residuos del color de su tipo.
static func waste_skip(n: Node3D, col: Color) -> void:
	slab(n, Vector3(1.7, 0.7, 0.95), Vector3.ZERO, col)
	slab(n, Vector3(1.85, 0.12, 1.1), Vector3(0, 0.7, 0), col.darkened(0.3))
	slab(n, Vector3(1.5, 0.1, 0.75), Vector3(0, 0.76, 0), Color("4b3a2a"))
