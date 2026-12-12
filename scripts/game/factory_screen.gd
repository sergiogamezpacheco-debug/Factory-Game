class_name FactoryScreen
extends Screen
## Interior de una fábrica: Recepción → Producción → Empaquetado → Expedición.
## Empieza sin trabajadores; cada sección tiene sus puestos según el nivel de la fábrica.

const SPOTS: Dictionary = {
	"recepcion": Vector3(-7.0, 0, -6.2),
	"produccion": Vector3(-6.0, 0, 4.2),
	"empaquetado": Vector3(6.0, 0, 4.2),
	"expedicion": Vector3(7.0, 0, -6.2),
}
const ZONES: Dictionary = {
	"recepcion": Rect2(-11.5, -9.6, 8.5, 6.8),
	"produccion": Rect2(-11.5, -0.6, 10.5, 8.0),
	"empaquetado": Rect2(1.0, -0.6, 10.5, 8.0),
	"expedicion": Rect2(3.0, -9.6, 8.5, 6.8),
}
const ZONE_COLORS: Dictionary = {"recepcion": Color("8fa6c9"), "produccion": Color("f0bf6e"), "empaquetado": Color("e2a96b"), "expedicion": Color("9db3d6")}
## Red de cintas: recepción baja por la izquierda, cruza por producción y empaquetado y sube a expedición.
const LINES: Dictionary = {
	"recepcion": [Vector3(-9.0, 0, -7.6), Vector3(-9.0, 0, 1.6)],
	"produccion": [Vector3(-9.0, 0, 1.6), Vector3(-0.2, 0, 1.6)],
	"empaquetado": [Vector3(-0.2, 0, 1.6), Vector3(9.0, 0, 1.6)],
	"expedicion": [Vector3(9.0, 0, 1.6), Vector3(9.0, 0, -7.6)],
}
const BELT_Y: float = 0.78

var uid: int = -1
var open_panel: String = ""
var b: Dictionary
var f: Dictionary
var rig: OrthoRig
var dyn: Node3D
var cards: Control
var movers: Array[Dictionary] = []
var spawn_t: Dictionary = {}
var forklift: Node3D
var _fork_t: float = 0.0


func title() -> String:
	return str(company.ftype(f)["name"]).to_upper() if not f.is_empty() else "FÁBRICA"


func ptype() -> String:
	return str(f["type"])


func product_model(k: int) -> String:
	return str(Catalog.product(k, ptype())["model"])


func build() -> void:
	b = company.factory_by_uid(uid)
	f = b["factory"]
	var col := Color(str(company.ftype(f)["color"]))
	Kit.world(self, Color("9fc8ef"), Color("dfe7fb"), Vector3(-55, -40, 0))
	Build.slab(self, Vector3(90, 0.3, 90), Vector3(0, -0.34, 0), Color("74bf55"))
	Build.slab(self, Vector3(28, 0.3, 8), Vector3(0, -0.33, -14.0), Color("8a90a3"))
	Build.slab(self, Vector3(24.0, 0.1, 18.2), Vector3(0, -0.1, -1.1), Color("b9c2d3"))
	for x: int in range(-11, 12, 2):
		Kit.box3(self, Vector3(0.04, 0.012, 18.2), Vector3(x, 0.004, -1.1), Color("a7b1c4"))
	for z: int in range(-10, 8, 2):
		Kit.box3(self, Vector3(24.0, 0.012, 0.04), Vector3(0, 0.004, z), Color("a7b1c4"))
	for s: String in ZONES:
		var r: Rect2 = ZONES[s]
		var c := Vector3(r.get_center().x, 0.01, r.get_center().y)
		Kit.box3(self, Vector3(r.size.x, 0.02, r.size.y), c, ZONE_COLORS[s])
		for e: Array in [[Vector3(r.size.x, 0.03, 0.14), Vector3(0, 0.02, -r.size.y / 2.0)], [Vector3(r.size.x, 0.03, 0.14), Vector3(0, 0.02, r.size.y / 2.0)], [Vector3(0.14, 0.03, r.size.y), Vector3(-r.size.x / 2.0, 0.02, 0)], [Vector3(0.14, 0.03, r.size.y), Vector3(r.size.x / 2.0, 0.02, 0)]]:
			Kit.box3(self, e[0], c + e[1], Color("ffc928"))
	_walls(col)
	_belts()
	_props()
	_machines()
	dyn = Node3D.new()
	add_child(dyn)
	rig = OrthoRig.new(self, Vector3(0.2, 0, -0.6), 29.0)
	cam = rig.cam
	cam.v_offset = 2.4
	rig.zmin = 12.0
	rig.zmax = 34.0
	rig.bounds = Rect2(-10, -10, 20, 18)
	rig.on_change = _layout_cards
	rig.on_tap = _tap
	cards = Control.new()
	cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(cards)
	top_bar()
	var head := Kit.panel(col, 16, 4, 6)
	var hr := Kit.hbox(10)
	hr.add_child(Kit.text("%s · Nivel %d" % [company.ftype(f)["name"], company.factory_level(f)], 22, Kit.WHITE, 6))
	var up := Kit.button("MEJORAR", Kit.GREEN, 18, 140, 44)
	up.name = "Upgrade"
	up.pressed.connect(open_upgrade)
	hr.add_child(up)
	head.add_child(hr)
	Kit.place(ui, head, Vector2(14, 120))
	season_chip(str(company.ftype(f)["season"]), Vector2(14, 176))
	nav(1)
	if open_panel == "orders":
		open_orders.call_deferred()


func _walls(col: Color) -> void:
	var wall := Color("f1e4c9")
	# Fondo con dos muelles de carga
	Build.wall(self, Vector2(-12, -10.2), Vector2(-8.8, -10.2), 4.0, wall, col)
	Build.wall(self, Vector2(-5.2, -10.2), Vector2(5.2, -10.2), 4.0, wall, col)
	Build.wall(self, Vector2(8.8, -10.2), Vector2(12, -10.2), 4.0, wall, col)
	for x: float in [-7.0, 7.0]:
		Build.slab(self, Vector3(3.8, 0.5, 0.5), Vector3(x, 3.5, -10.2), wall.darkened(0.08))
		for i: int in 5:
			Build.slab(self, Vector3(3.4, 0.08, 0.1), Vector3(x, 2.4 + i * 0.2, -10.15), Color("9aa3b8"))
		Build.slab(self, Vector3(3.6, 0.12, 0.6), Vector3(x, 0, -9.8), Color("ffc928"))
	Build.wall(self, Vector2(-12, -10.2), Vector2(-12, 8.0), 3.2, wall, col)
	Build.wall(self, Vector2(12, -10.2), Vector2(12, 8.0), 2.4, wall, col)
	Build.wall(self, Vector2(-12, 8.0), Vector2(12, 8.0), 0.8, wall, col)
	for x: float in [-12.0, -5.0, 0.0, 5.0, 12.0]:
		Build.slab(self, Vector3(0.5, 4.4, 0.5), Vector3(x, 0, -10.2), Color("8e98ae"))
	for z: float in [-5.0, 0.0, 5.0]:
		Build.slab(self, Vector3(0.5, 3.6, 0.5), Vector3(-12.0, 0, z), Color("8e98ae"))
	for x: float in [-2.6, 2.6]:
		Build.slab(self, Vector3(3.6, 1.2, 0.08), Vector3(x, 1.9, -9.95), Color("a8e4ff"))
	for z: float in [-7.5, -2.5, 2.5]:
		Build.slab(self, Vector3(0.08, 1.0, 3.0), Vector3(-11.75, 1.6, z), Color("a8e4ff"))
	# Rótulos colgantes de cada sección
	for s: String in SPOTS:
		var r: Rect2 = ZONES[s]
		var pos := Vector3(r.get_center().x, 3.4, r.position.y + 0.6)
		Build.slab(self, Vector3(0.05, 0.9, 0.05), pos + Vector3(0, 0.6, 0), Color("5d6679"))
		Build.slab(self, Vector3(3.4, 0.7, 0.12), pos, col.darkened(0.1))
		Kit.label3(self, Company.SECTION_NAMES[s].to_upper(), pos + Vector3(0, 0.35, 0.08), 64)


func _belt_segment(a: Vector3, z: Vector3) -> void:
	var d: Vector3 = z - a
	var length: float = d.length()
	var n: int = maxi(1, int(ceil(length / 3.0)))
	var yaw: float = atan2(-d.z, d.x)
	for i: int in n:
		var p: Vector3 = a + d * ((i + 0.5) / n)
		var c: Node3D = Kit.m3("conveyor", self, p, 1.0, yaw)
		c.scale = Vector3(length / n / 3.0, 1.0, 1.0)


func _belts() -> void:
	for s: String in LINES:
		var pts: Array = LINES[s]
		_belt_segment(pts[0], pts[1])
	for c: Vector3 in [Vector3(-9.0, 0, 1.6), Vector3(9.0, 0, 1.6)]:
		Build.cyl(self, 0.62, 0.8, c, Color("5d6679"), -1.0, 20)
		Build.cyl(self, 0.58, 0.05, c + Vector3(0, 0.8, 0), Color("2b2e3b"), -1.0, 20)


func _props() -> void:
	# Camiones en los muelles
	Kit.m3("truck", self, Vector3(-7.0, 0, -13.8), 1.0, PI / 2)
	Kit.m3("truck", self, Vector3(7.0, 0, -13.8), 1.0, PI / 2)
	# Oficina acristalada
	Build.slab(self, Vector3(4.4, 0.1, 3.2), Vector3(0, 0, -8.2), Color("dfe6f0"))
	var glass := Kit.box3(self, Vector3(4.4, 2.2, 3.2), Vector3(0, 1.15, -8.2), Color(0.66, 0.89, 1.0, 0.35), true)
	glass.name = "Office"
	for e: Array in [[Vector3(4.5, 0.1, 0.1), Vector3(0, 2.25, -6.6)], [Vector3(4.5, 0.1, 0.1), Vector3(0, 2.25, -9.8)], [Vector3(0.1, 0.1, 3.3), Vector3(-2.2, 2.25, -8.2)], [Vector3(0.1, 0.1, 3.3), Vector3(2.2, 2.25, -8.2)]]:
		Build.slab(self, e[0], e[1], Color("5d6679"))
	Kit.label3(self, "OFICINA", Vector3(0, 2.7, -6.6), 56)
	Build.slab(self, Vector3(1.6, 0.75, 0.7), Vector3(-0.6, 0, -8.6), Color("d98f45"))
	Build.slab(self, Vector3(0.6, 0.4, 0.06), Vector3(-0.6, 0.75, -8.8), Color("2b2e3b"))
	Build.slab(self, Vector3(0.5, 0.32, 0.03), Vector3(-0.6, 0.79, -8.76), Color("7ff0ff"))
	Build.slab(self, Vector3(0.9, 1.6, 0.4), Vector3(1.4, 0, -9.4), Color("8a94a8"))
	Kit.m3("bush", self, Vector3(1.6, 0, -7.2), 0.6)
	# Estanterías y atrezo
	for z: float in [-2.0, 4.6]:
		Kit.m3("rack", self, Vector3(-11.0, 0, z), 0.95, PI / 2)
	Kit.m3("rack", self, Vector3(11.0, 0, -1.8), 0.95, -PI / 2)
	for p: Vector3 in [Vector3(-11.4, 0, -9.4), Vector3(11.4, 0, 7.2), Vector3(-0.8, 0, 7.4)]:
		Build.cyl(self, 0.15, 0.55, p, Color("e8494f"))
	for x: float in [-11.4, -10.9, -10.4]:
		Build.slab(self, Vector3(0.45, 1.7, 0.45), Vector3(x, 0, 7.2), Color("6f8fb8"))
	for x: float in [-6.0, 0.0, 6.0]:
		for z: float in [-5.0, 2.0]:
			Build.slab(self, Vector3(1.6, 0.1, 0.35), Vector3(x, 4.6, z), Color("fff7c2"))
	forklift = Kit.m3("forklift", self, Vector3(4.8, 0, -3.4), 1.0, 0.0)


func _machines() -> void:
	var p: Vector3 = Vector3(-4.6, 0, 1.6)
	match ptype():
		"alimentacion":
			Kit.m3("station_blue", self, Vector3(-6.6, 0, 1.6), 1.0, 0.0)
			Kit.m3("station_red", self, Vector3(-3.0, 0, 1.6), 1.0, 0.0)
			for x: float in [-8.6, -7.2]:
				Build.cyl(self, 0.6, 2.4, Vector3(x, 0, 5.6), Color("d3d9e4"))
				Build.cyl(self, 0.62, 0.3, Vector3(x, 2.4, 5.6), Color("8a94a8"), 0.1)
				Build.cyl(self, 0.08, 1.2, Vector3(x + 0.6, 1.2, 4.6), Color("8a94a8"))
			Kit.m3("pallet", self, Vector3(-4.6, 0, 5.4), 1.0)
			for i: int in 8:
				Kit.m3(product_model(i % 4), self, Vector3(-5.1 + (i % 4) * 0.33, 0.24, 5.2 + (i / 4) * 0.4), 0.9)
		"golosinas":
			for x: float in [-8.4, -6.0]:
				Kit.m3("stove", self, Vector3(x, 0, 5.4), 0.9, 0.0)
				Kit.m3("pot", self, Vector3(x, 0.92, 5.4), 0.7, 0.0)
			Build.cyl(self, 0.7, 2.2, Vector3(-3.6, 0, 5.6), Color("ffb3d1"))
			Build.cyl(self, 0.72, 0.3, Vector3(-3.6, 2.2, 5.6), Color("a65be0"), 0.1)
			Kit.m3("station_yellow", self, Vector3(-6.6, 0, 1.6), 1.0, 0.0)
			Kit.box3(self, Vector3(2.6, 1.2, 1.3), Vector3(-3.0, 1.15, 1.6), Color(0.6, 0.9, 1.0, 0.6), true)
			Kit.label3(self, "ENFRIADO", Vector3(-3.0, 1.9, 2.3), 48)
			Kit.box3(self, Vector3(2.4, 0.85, 1.0), Vector3(-6.0, 0.42, 3.4), Color("8a94a8"))
			Kit.m3("mold_tray", self, Vector3(-6.0, 0.85, 3.4), 0.6, 0.0)
		"jugueteria":
			for x: float in [-8.2, -4.6]:
				Kit.box3(self, Vector3(2.8, 0.85, 1.3), Vector3(x, 0.42, 5.2), Color("d98f45"))
				Kit.box3(self, Vector3(2.9, 0.08, 1.4), Vector3(x, 0.88, 5.2), Color("e8b98a"))
				Kit.m3("toy_chassis", self, Vector3(x - 0.7, 0.92, 5.2), 0.8)
				Kit.m3("toy_wheel", self, Vector3(x + 0.2, 0.92, 5.0), 0.8)
				Kit.m3("toy_body_blue", self, Vector3(x + 0.8, 0.92, 5.3), 0.7)
			Kit.m3("station_blue", self, Vector3(-6.6, 0, 1.6), 1.0, 0.0)
			Kit.box3(self, Vector3(2.6, 1.8, 1.4), Vector3(-3.0, 0.9, 1.6), Color("ffc928"))
			Kit.label3(self, "PINTURA", Vector3(-3.0, 2.1, 2.35), 48)
			for i: int in 3:
				Kit.m3(["wheelie_red", "wheelie_blue", "wheelie_yellow"][i], self, Vector3(-10.8, 0, 0.0 + i * 0.9), 0.8, PI / 2)
	# Empaquetado
	Kit.m3("station_yellow", self, Vector3(5.0, 0, 1.6), 1.0, 0.0)
	for x: float in [3.2, 7.6]:
		Kit.box3(self, Vector3(3.0, 0.85, 1.6), Vector3(x, 0.42, 4.8), Color("8a94a8"))
		Kit.box3(self, Vector3(3.1, 0.08, 1.7), Vector3(x, 0.88, 4.8), Color("d3d9e4"))
		Kit.m3("open_box", self, Vector3(x, 0.9, 4.8), 0.4)
		Kit.m3("tape_roll", self, Vector3(x + 1.1, 0.92, 4.5), 0.6)
	for i: int in 4:
		Build.slab(self, Vector3(1.3, 0.08, 1.0), Vector3(10.6, i * 0.09, 5.6), Color("b98a5e"))
	Build.cyl(self, 0.35, 1.2, Vector3(10.6, 0, 3.8), Color("dff4ff"))
	# Recepción: mesa de control con escáner
	Kit.box3(self, Vector3(2.2, 0.85, 1.3), Vector3(-6.6, 0.42, -4.8), Color("8a94a8"))
	Kit.box3(self, Vector3(2.3, 0.08, 1.4), Vector3(-6.6, 0.88, -4.8), Color("d3d9e4"))
	Build.slab(self, Vector3(0.3, 0.18, 0.2), Vector3(-6.0, 0.92, -4.8), Color("2b2e3b"))
	Build.slab(self, Vector3(0.22, 0.04, 0.04), Vector3(-6.0, 1.1, -4.72), Color("ff4b55"))
	# Expedición: báscula y rampa
	Build.slab(self, Vector3(1.8, 0.1, 1.8), Vector3(5.2, 0, -7.4), Color("5d6679"))


func refresh() -> void:
	super.refresh()
	if dyn == null:
		return
	for holder: Node in [dyn, cards]:
		for c: Node in holder.get_children():
			holder.remove_child(c)
			c.queue_free()
	_build_dynamic()
	_build_cards()


func _w(local: Vector3) -> Vector2:
	return sp(local)


func _hired(s: String) -> int:
	var n: int = 0
	for p: Dictionary in f["sections"][s]:
		if not (p["worker"] as Dictionary).is_empty():
			n += 1
	return n


func _build_dynamic() -> void:
	var r: Rect2 = ZONES["recepcion"]
	for i: int in clampi(int(f["incoming"]), 0, 10):
		Kit.m3("box_dent" if i < int(f["defects"]) else "box", dyn, Vector3(r.position.x + 1.2 + (i % 5) * 0.85, 0.02, r.position.y + 1.0 + (i / 5) * 0.9), 0.95, 0.15 * i)
	for i: int in clampi(int(ceil(int(f["stock"]) / 9.0)), 0, 4):
		Kit.m3("pallet_stack", dyn, Vector3(r.position.x + 1.3 + i * 1.6, 0, r.end.y - 0.9), 0.75)
	var shown: int = 0
	for k: int in 4:
		for n: int in mini(int(f["products"][k]), 4):
			Kit.m3(product_model(k), dyn, Vector3(-1.6 - (shown % 8) * 0.45, 0, 3.4 + (shown / 8) * 0.5), 0.9)
			shown += 1
	var e: Rect2 = ZONES["expedicion"]
	for i: int in company.packed_orders(f).size():
		Kit.m3("pallet_stack", dyn, Vector3(e.position.x + 1.4 + (i % 3) * 1.6, 0, e.position.y + 1.4 + (i / 3) * 1.6), 0.75, 0.2 * i)
	for s: String in Company.SECTIONS:
		var list: Array = f["sections"][s]
		for i: int in list.size():
			var spot: Vector3 = SPOTS[s] + Vector3(-1.4 + i * 1.4, 0, 0)
			if (list[i]["worker"] as Dictionary).is_empty():
				Kit.m3("slot_marker", dyn, spot + Vector3(0, 0.03, 0), 0.8)
				var plus := Kit.label3(dyn, "+", spot + Vector3(0, 1.0, 0), 160, Color("ffd21f"))
				plus.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			else:
				var wk: Node3D = Kit.m3("worker_work", dyn, spot, 1.05, PI)
				var tw := wk.create_tween().set_loops()
				tw.tween_property(wk, "position:y", 0.08, 0.35 + i * 0.05).set_trans(Tween.TRANS_SINE)
				tw.tween_property(wk, "position:y", 0.0, 0.35 + i * 0.05).set_trans(Tween.TRANS_SINE)


## Una sección se mueve si tiene trabajador y material con el que trabajar.
func _active(s: String) -> bool:
	if _hired(s) == 0:
		return false
	match s:
		"recepcion":
			return int(f["incoming"]) > 0
		"produccion":
			return int(f["stock"]) > 0
		"empaquetado":
			return not company.packable_orders(f).is_empty()
		_:
			return not company.packed_orders(f).is_empty()


func _stream_model(s: String) -> String:
	match s:
		"recepcion":
			return "box"
		"produccion":
			return product_model(randi() % 4)
		_:
			return "box"


func _process(delta: float) -> void:
	if dyn == null:
		return
	for s: String in LINES:
		spawn_t[s] = float(spawn_t.get(s, 0.0)) + delta
		if _active(s) and float(spawn_t[s]) > 1.4:
			spawn_t[s] = 0.0
			var pts: Array = LINES[s]
			var n: Node3D = Kit.m3(_stream_model(s), self, (pts[0] as Vector3) + Vector3(0, BELT_Y, 0), 0.75 if s != "produccion" else 1.0)
			movers.append({"node": n, "a": pts[0], "b": pts[1], "t": 0.0, "len": (pts[0] as Vector3).distance_to(pts[1])})
	for m: Dictionary in movers.duplicate():
		m["t"] = float(m["t"]) + delta * 1.6 / float(m["len"])
		var node: Node3D = m["node"]
		if float(m["t"]) >= 1.0:
			movers.erase(m)
			node.queue_free()
		else:
			node.position = (m["a"] as Vector3).lerp(m["b"], float(m["t"])) + Vector3(0, BELT_Y, 0)
	# Carretilla de expedición en ruta
	_fork_t += delta * (1.0 if _hired("expedicion") > 0 else 0.25)
	var k: float = (sin(_fork_t * 0.6) + 1.0) / 2.0
	forklift.position = Vector3(4.8, 0, -2.6).lerp(Vector3(5.6, 0, -6.6), k)
	forklift.rotation.y = 0.2 + (PI if cos(_fork_t * 0.6) < 0.0 else 0.0)


func _unhandled_input(e: InputEvent) -> void:
	rig.input(e)


func _tap(p: Vector2) -> void:
	var g: Vector3 = rig.ground(p)
	for s: String in ZONES:
		if (ZONES[s] as Rect2).has_point(Vector2(g.x, g.z)):
			open_section(s)
			return


func _status(s: String) -> String:
	match s:
		"recepcion":
			return "Por revisar: %d cajas" % int(f["incoming"])
		"produccion":
			return "Mercancía: %d uds" % int(f["stock"])
		"empaquetado":
			return "Pedidos listos: %d" % company.packable_orders(f).size()
		_:
			return "Preparados: %d · en camino: %d" % [company.packed_orders(f).size(), (f["shipments"] as Array).size()]


func _build_cards() -> void:
	for s: String in Company.SECTIONS:
		var list: Array = f["sections"][s]
		var hired: int = _hired(s)
		var playable: bool = company.can_play(f, s)
		var border: Color = Kit.ORANGE if playable else (Kit.GREEN if hired > 0 else Color("8d98b8"))
		var card := Kit.panel(Color(1, 1, 1, 0.94), 14, 4, 5, border, 3)
		var col := Kit.vbox(0)
		var head := Kit.hbox(6)
		head.add_child(Kit.text(Company.SECTION_NAMES[s].to_upper(), 16, Color("5a648c")))
		head.add_child(Kit.icon("person" if hired > 0 else "person_empty", 22))
		head.add_child(Kit.text("%d/%d" % [hired, list.size()], 15, Color("5a648c")))
		col.add_child(head)
		col.add_child(Kit.text(_status(s), 17, Kit.NAVY))
		if playable:
			col.add_child(Kit.text("▶ JUGAR", 19, Color("d97a00")))
		elif hired == 0:
			col.add_child(Kit.text("Contratar ▶", 17, Color("2f74d8")))
		card.add_child(col)
		card.name = "Card_" + s
		Kit.tappable(card, open_section.bind(s))
		cards.add_child(card)
	_layout_cards()


func _layout_cards() -> void:
	if cards == null:
		return
	for c: Node in cards.get_children():
		var card := c as Control
		var s: String = str(card.name).trim_prefix("Card_")
		if not SPOTS.has(s):
			continue
		card.reset_size()
		var size: Vector2 = card.get_combined_minimum_size()
		var z: Rect2 = ZONES[s]
		var anchor := Vector3(z.get_center().x, 0, z.end.y - 0.4) if s in ["produccion", "empaquetado"] else Vector3(z.get_center().x, 0, z.position.y + 0.8)
		var at: Vector2 = _w(anchor)
		if s in ["produccion", "empaquetado"]:
			at.y += size.y + 6.0
		card.position = Vector2(clampf(at.x - size.x / 2.0, 6.0, 714.0 - size.x), clampf(at.y - size.y, 230.0, screen_h() - 120.0 - size.y))


# ---------------------------------------------------------------- ventanas
func _minigame_for(s: String) -> Script:
	match s:
		"recepcion":
			return ReceptionScreen
		"produccion":
			return FillingScreen
		"empaquetado":
			return PackingScreen
		_:
			return LoadingScreen


func open_section(s: String) -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, Company.SECTION_NAMES[s])
	col.add_child(Kit.text(_status(s), 24, Kit.NAVY))
	var explain: Dictionary = {
		"recepcion": "Revisa las cajas que llegan del proveedor con el albarán y rechaza las defectuosas.",
		"produccion": "Convierte la mercancía revisada en productos.",
		"empaquetado": "Prepara los pedidos de los clientes con los productos fabricados.",
		"expedicion": "Carga el camión con los pedidos preparados y envíalos.",
	}
	var e := Kit.text(explain[s], 20, Color("5a648c"))
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	e.custom_minimum_size = Vector2(600, 0)
	col.add_child(e)
	var list: Array = f["sections"][s]
	for i: int in list.size():
		var wk: Dictionary = list[i]["worker"]
		var p := Kit.panel(Color("f3f6fb"), 14, 3, 8)
		var row := Kit.hbox(10)
		if wk.is_empty():
			row.add_child(Kit.icon("person_empty", 40))
			var l := Kit.text("Puesto %d libre" % (i + 1), 20, Kit.NAVY)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l)
			var h := Kit.button("CONTRATAR", Kit.GREEN, 18, 160, 54)
			h.name = "Hire_%s_%d" % [s, i]
			h.pressed.connect(open_agency.bind(s, i))
			row.add_child(h)
		else:
			row.add_child(Kit.icon("person", 40))
			var info := Kit.vbox(2)
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_child(Kit.text("%s · vel. ×%.2f · precisión %d %%" % [wk["name"], float(wk["speed"]), int(float(wk["precision"]) * 100)], 18, Kit.NAVY))
			var bar := Bar.new(260, 14, Kit.GREEN)
			bar.value = float(list[i]["carry"])
			info.add_child(bar)
			row.add_child(info)
			var fire := Kit.button("DESPEDIR", Kit.RED, 16, 130, 50)
			fire.name = "Fire_%s_%d" % [s, i]
			var idx: int = i
			fire.pressed.connect(func() -> void:
				company.fire(f, s, idx)
				open_section(s))
			row.add_child(fire)
		p.add_child(row)
		col.add_child(p)
	var actions := Kit.hbox(12)
	if s == "recepcion":
		var buy := Kit.button("COMPRAR LOTE\n%s" % fmt(company.lot_quote(f)), Color("c98a2c"), 18, 190, 76)
		buy.name = "Buy"
		buy.disabled = company.coins < company.lot_quote(f)
		buy.pressed.connect(_buy)
		actions.add_child(buy)
	if s == "produccion" and str(company.ftype(f)["production"]) == "":
		var soon := Kit.text("El minijuego de producción de esta fábrica está en desarrollo: contrata a un trabajador.", 18, Kit.RED)
		soon.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		soon.custom_minimum_size = Vector2(600, 0)
		col.add_child(soon)
	var play := Kit.button("JUGAR", Kit.ORANGE, 26, 180, 76)
	play.name = "Play"
	play.disabled = not company.can_play(f, s)
	play.pressed.connect(func() -> void: app.show_minigame(_minigame_for(s), uid))
	actions.add_child(play)
	actions.add_child(_close_button())
	col.add_child(actions)
	if s == "expedicion":
		var ord := Kit.button("VER PEDIDOS", Kit.BLUE, 20, 0, 56)
		ord.name = "SeeOrders"
		ord.pressed.connect(open_orders)
		col.add_child(ord)


func _buy() -> void:
	var r: Dictionary = company.buy_lot(f)
	Kit.close_modals(ui)
	if r["ok"]:
		toast("Llegan %d de %d cajas (%d defectuosas) · %d monedas" % [r["boxes"], r["lot"], r["defects"], r["cost"]])
	else:
		toast(r["reason"])


func open_agency(s: String, i: int) -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Agencia de empleo")
	col.add_child(Kit.text("Puesto %d de %s" % [i + 1, Company.SECTION_NAMES[s]], 22, Color("5a648c")))
	var cands: Array[Dictionary] = company.candidates()
	for n: int in cands.size():
		var c: Dictionary = cands[n]
		var p := Kit.panel(Kit.WHITE, 16, 4, 10)
		var row := Kit.hbox(10)
		row.add_child(Kit.thumb("worker_idle", 56))
		var info := Kit.vbox(2)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nm := Kit.text(str(c["name"]), 24, Kit.NAVY)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		info.add_child(nm)
		info.add_child(Kit.attr("Velocidad", (float(c["speed"]) - 0.6) / 0.8, Kit.BLUE, "×%.2f" % float(c["speed"]), 110, 130, 70))
		info.add_child(Kit.attr("Precisión", float(c["precision"]), Kit.GREEN, "%d %%" % int(float(c["precision"]) * 100), 110, 130, 70))
		info.add_child(Kit.text("Sueldo %.1f monedas/min" % float(c["salary"]), 18, Kit.NAVY))
		row.add_child(info)
		var h := Kit.button("CONTRATAR\n%d" % int(c["hire"]), Kit.GREEN, 18, 140, 76)
		h.name = "Cand%d" % n
		h.disabled = company.coins < int(c["hire"])
		h.pressed.connect(func() -> void:
			company.hire(f, s, i, c)
			open_section(s))
		row.add_child(h)
		p.add_child(row)
		col.add_child(p)
	var r := Kit.hbox(0)
	r.add_child(_close_button())
	col.add_child(r)


func open_orders() -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Pedidos · %s" % company.ftype(f)["name"])
	col.add_child(Kit.text("Logística: %s · temporada ×%.1f" % [company.logistics(f)["name"], company.season_mult(f)], 18, Color("5a648c")))
	var orders: Array = f["orders"]
	if orders.is_empty():
		col.add_child(Kit.text("Sin pedidos ahora. Llegan más con el tiempo.", 22, Kit.NAVY))
	for o: Dictionary in orders:
		var p := Kit.panel(Kit.WHITE, 16, 4, 10, Kit.GREEN if bool(o["packed"]) else Color("d0d7e6"), 3)
		var c := Kit.vbox(2)
		var h := Kit.hbox(10)
		var cl := Kit.text(str(o["client"]), 22, Kit.NAVY)
		cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		h.add_child(cl)
		h.add_child(Kit.text("≈ %d monedas" % company.order_value(f, o), 20, Color("d97a00")))
		c.add_child(h)
		var needs := Kit.hbox(6)
		needs.alignment = BoxContainer.ALIGNMENT_BEGIN
		for k: int in 4:
			var q: int = int(o["need"][k])
			if q > 0:
				needs.add_child(Kit.thumb(product_model(k), 40))
				needs.add_child(Kit.text("×%d" % q, 20, Kit.NAVY))
		needs.add_child(Kit.text("  ✔ Preparado" if bool(o["packed"]) else "", 18, Color("2a8a3a")))
		c.add_child(needs)
		p.add_child(c)
		col.add_child(p)
	for s: Dictionary in f["shipments"]:
		col.add_child(Kit.text("Camión hacia %s · llega en %d s" % [s["client"], maxi(0, int(float(s["eta"]) - company.now()))], 20, Kit.NAVY))
	var row := Kit.hbox(12)
	var partners := Kit.button("PROVEEDOR Y LOGÍSTICA", Kit.BLUE, 18, 300, 60)
	partners.name = "Partners"
	partners.pressed.connect(open_partners)
	row.add_child(partners)
	row.add_child(_close_button())
	col.add_child(row)


func open_partners() -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Proveedor y logística")
	var list := Kit.vbox(12)
	list.add_child(Kit.text("Proveedor", 26, Kit.NAVY))
	for s: Dictionary in company.ftype(f)["suppliers"]:
		list.add_child(supplier_card(s, str(s["id"]) == str(f["supplier"]), func() -> void:
			company.change_partners(f, str(s["id"]), "")
			open_partners()))
	list.add_child(Kit.text("Logística", 26, Kit.NAVY))
	for l: Dictionary in Catalog.data()["logistics"]:
		list.add_child(logistics_card(l, str(l["id"]) == str(f["logistics"]), func() -> void:
			company.change_partners(f, "", str(l["id"]))
			open_partners()))
	col.add_child(Kit.scroll(list, minf(860.0, screen_h() - 360.0)))
	var r := Kit.hbox(0)
	r.add_child(_close_button())
	col.add_child(r)


func open_upgrade() -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Mejorar fábrica")
	var lv: int = company.factory_level(f)
	col.add_child(Kit.text("Nivel actual: %d" % lv, 24, Kit.NAVY))
	var cost: int = company.upgrade_cost(f)
	if cost < 0:
		col.add_child(Kit.text("Nivel máximo alcanzado", 22, Kit.NAVY))
	else:
		var gains: Array[String] = []
		for s: String in Company.SECTIONS:
			var now_p: int = company.puestos_for(f, s)
			f["level"] = lv + 1
			var next_p: int = company.puestos_for(f, s)
			f["level"] = lv
			if next_p > now_p:
				gains.append("+1 puesto en %s" % Company.SECTION_NAMES[s])
		var locked: Array = company.ftype(f)["locked_products"]
		gains.append("Productos nuevos (próximamente): " + ", ".join(locked.slice(0, 2)))
		for g: String in gains:
			var l := Kit.text("• " + g, 20, Kit.NAVY)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(600, 0)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			col.add_child(l)
	var row := Kit.hbox(12)
	if cost >= 0:
		var up := Kit.button("MEJORAR · %s" % fmt(cost), Kit.GREEN, 24, 300, 70)
		up.name = "DoUpgrade"
		up.disabled = company.coins < cost
		up.pressed.connect(func() -> void:
			company.upgrade(f)
			app.show_factory(uid))
		row.add_child(up)
	row.add_child(_close_button())
	col.add_child(row)
