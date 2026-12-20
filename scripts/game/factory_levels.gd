class_name FactoryLevels
extends RefCounted
## PROPUESTA (pendiente de aprobar): aspecto de la fábrica en sus 10 niveles. Cada nivel añade algo
## visible sobre el anterior, al estilo del ayuntamiento de Clash of Clans. El edificio ocupa 8x6 u
## dentro de su parcela de 10x8 (los niveles altos aprovechan el margen).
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
	Kit.m3(str(th["decor"]), n, p + Vector3(0, 0.6, 0), 3.6, -0.5)
	var hx: float = -0.9
	var hw: float = w - 2.4
	var front: float = -0.5 + (d - 2.0) / 2.0
	for k: int in 9:
		var c: Color = [Color("ff4b55"), Color("ffd21f"), Color("3fcf5e"), Color("2f8cff"), Color("b07cff")][k % 5]
		Kit.box3(n, Vector3(0.38, 0.1, 0.05), Vector3(hx - hw / 2.0 + 0.4 + k * (hw - 0.8) / 8.0, 2.35, front + 0.08), c, true)
