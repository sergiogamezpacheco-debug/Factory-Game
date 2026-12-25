class_name FactoryScreen
extends Screen
## Interior de una fábrica: Recepción → Producción → Acabado (opcional) → Empaquetado → Expedición.
## Empieza sin trabajadores; cada sección tiene sus puestos según el nivel de la fábrica.

const SPOTS: Dictionary = {
	"recepcion": Vector3(-7.0, 0, -6.2),
	"produccion": Vector3(-6.0, 0, 4.2),
	"acabado": Vector3(0, 0, 3.4),
	"empaquetado": Vector3(6.4, 0, 4.2),
	"expedicion": Vector3(7.0, 0, -6.2),
}
const ZONES: Dictionary = {
	"recepcion": Rect2(-11.5, -9.6, 8.5, 6.8),
	"produccion": Rect2(-11.5, -0.6, 9.4, 8.0),
	"acabado": Rect2(-1.9, -0.6, 3.8, 8.0),
	"empaquetado": Rect2(2.1, -0.6, 9.4, 8.0),
	"expedicion": Rect2(3.0, -9.6, 8.5, 6.8),
}
const ZONE_COLORS: Dictionary = {"recepcion": Color("5f86c4"), "produccion": Color("e3a04a"), "acabado": Color("cf6aa6"), "empaquetado": Color("c9804a"), "expedicion": Color("5fa58c")}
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
## Nave entera: se gira para que los muelles miren a la carretera real del mapa.
var root: Node3D
var world: MapWorld
var lamps: Array[OmniLight3D] = []
var road_side := Vector2i.ZERO
## Trabajadores animados: {node, carry, idle, a, b, t, dir, section}.
var walkers: Array[Dictionary] = []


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
	Kit.world(self, Color("9fc8ef"), Color("dfe7fb"), MapLife.SUN_DIR)
	root = Node3D.new()
	add_child(root)
	road_side = company.road_side(b)
	if road_side != Vector2i.ZERO:
		root.rotation.y = atan2(-float(road_side.x), -float(road_side.y))
	_outside()
	Build.slab(root, Vector3(24.0, 0.1, 18.2), Vector3(0, -0.1, -1.1), Color("8f9cb8"))
	for x: int in range(-11, 12, 2):
		Kit.box3(root, Vector3(0.04, 0.012, 18.2), Vector3(x, 0.004, -1.1), Color("8390ad"))
	for z: int in range(-10, 8, 2):
		Kit.box3(root, Vector3(24.0, 0.012, 0.04), Vector3(0, 0.004, z), Color("8390ad"))
	for s: String in ZONES:
		var r: Rect2 = ZONES[s]
		var c := Vector3(r.get_center().x, 0.01, r.get_center().y)
		Kit.box3(root, Vector3(r.size.x, 0.02, r.size.y), c, ZONE_COLORS[s] if Plant.is_open(f, s) else Color("9aa3b8"))
		for e: Array in [[Vector3(r.size.x, 0.03, 0.14), Vector3(0, 0.02, -r.size.y / 2.0)], [Vector3(r.size.x, 0.03, 0.14), Vector3(0, 0.02, r.size.y / 2.0)], [Vector3(0.14, 0.03, r.size.y), Vector3(-r.size.x / 2.0, 0.02, 0)], [Vector3(0.14, 0.03, r.size.y), Vector3(r.size.x / 2.0, 0.02, 0)]]:
			Kit.box3(root, e[0], c + e[1], Color("ffc928"))
	_walls(col)
	_belts()
	_props()
	_machines()
	_contact_shadows()
	for l: Node in root.find_children("*", "Label3D", true, false):
		(l as Label3D).billboard = BaseMaterial3D.BILLBOARD_ENABLED
	dyn = Node3D.new()
	root.add_child(dyn)
	rig = OrthoRig.new(self, root.to_global(Vector3(0.2, 0, -0.6)), 25.0)
	cam = rig.cam
	cam.v_offset = 1.6
	rig.zmin = 12.0
	rig.zmax = 36.0
	rig.bounds = Rect2(-18, -18, 36, 36)
	rig.on_change = _layout_cards
	rig.on_tap = _tap
	cards = Control.new()
	cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(cards)
	top_bar()
	var head := Kit.panel(col, 16, 4, 6)
	var hr := Kit.hbox(8)
	var lv: int = company.factory_level(f)
	var tl := Kit.vbox(0)
	tl.add_child(Kit.text("%s · Nv %d" % [company.ftype(f)["name"], lv], 21, Kit.WHITE, 6))
	var sub: String = Perks.level_name(f)
	if Plant.building(f):
		sub = "Obra → Nv %d · %s" % [lv + 1, Plant.clock(Plant.build_left(company, f))]
	if Recycle.on(company):
		sub += " · Resid. %d/%d" % [int(Recycle.waste_total(f)), int(Recycle.cfg()["factory_capacity"])]
	var subl := Kit.text(sub, 15, Color("fff3c4"), 4)
	subl.name = "TierLabel"
	tl.add_child(subl)
	hr.add_child(tl)
	var up := Kit.button("MEJORAR", Kit.GREEN, 18, 130, 44)
	up.name = "Upgrade"
	up.pressed.connect(open_upgrade)
	hr.add_child(up)
	var mt := Kit.button("EQUIPO", Color("ff8c1f"), 16, 110, 44)
	mt.name = "Crew"
	mt.pressed.connect(open_crew)
	hr.add_child(mt)
	var yd := Kit.button("PATIO", Color("8b5fd6"), 16, 96, 44)
	yd.name = "Yard"
	yd.pressed.connect(open_yard)
	hr.add_child(yd)
	head.add_child(hr)
	Kit.place(ui, head, Vector2(14, 120))
	season_chip(str(company.ftype(f)["season"]), Vector2(14, 176))
	nav(1)
	if open_panel == "partners":
		open_partners.call_deferred()
	elif open_panel == "upgrade":
		open_upgrade.call_deferred()
	elif open_panel.begins_with("section:") or open_panel.begins_with("fault:"):
		open_section.call_deferred(open_panel.get_slice(":", 1))


## Altura de una pared según mire a la cámara (baja, para ver el interior) o no (alta).
func _wall_h(normal: Vector3, tall: float) -> float:
	var n: Vector3 = root.basis * normal
	return 0.8 if n.dot(Vector3(1, 0, 1)) > 0.1 else tall


## Exterior: el mismo polígono del mapa (patio propio, calle, vecinos, vehículos y hora), a escala de la nave.
const OUTSIDE: float = 3.0
## Centro de la nave en el mapa (dentro de su parcela) y en esta pantalla.
const BODY_MAP := Vector3(-1.7, 0, -1.2)
const BODY_HERE := Vector3(0, 0, -1.1)


func _outside() -> void:
	world = MapWorld.new()
	add_child(world)
	world.setup(company, self, uid)
	world.scale = Vector3.ONE * OUTSIDE
	var r: Rect2i = company.brect(b)
	var face: String = str(company.plot(str(b.get("plot", ""))).get("face", "s"))
	var center: Vector3 = world.rect_center(r) + BODY_MAP.rotated(Vector3.UP, MapScenery.face_rot(face))
	world.position = root.basis * BODY_HERE - center * OUTSIDE + Vector3(0, -0.36, 0)
	for l: Node in world.scenery.find_children("*", "Label3D", true, false):
		(l as Label3D).visible = false
	for x: float in [-6.0, 6.0]:
		for z: float in [-5.5, 3.5]:
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(x, 4.4, z)
			lamp.omni_range = 11.0
			lamp.light_color = Color("ffe2b0")
			lamp.shadow_enabled = false
			root.add_child(lamp)
			lamps.append(lamp)
	_indoor_light()


## De noche se encienden los focos de la nave.
func _indoor_light() -> void:
	var e: float = {"dia": 0.0, "atardecer": 0.7, "noche": 2.4}[MapLife.phase()]
	for l: OmniLight3D in lamps:
		l.visible = e > 0.0
		l.light_energy = e


func _walls(col: Color) -> void:
	var wall := Color("f1e4c9")
	var back_h: float = _wall_h(Vector3(0, 0, -1), 4.0)
	var left_h: float = _wall_h(Vector3(-1, 0, 0), 3.2)
	var right_h: float = _wall_h(Vector3(1, 0, 0), 3.2)
	var front_h: float = _wall_h(Vector3(0, 0, 1), 3.2)
	# Fondo con dos muelles de carga
	Build.wall(root, Vector2(-12, -10.2), Vector2(-8.8, -10.2), back_h, wall, col)
	Build.wall(root, Vector2(-5.2, -10.2), Vector2(5.2, -10.2), back_h, wall, col)
	Build.wall(root, Vector2(8.8, -10.2), Vector2(12, -10.2), back_h, wall, col)
	for x: float in [-7.0, 7.0]:
		if back_h > 1.0:
			Build.slab(root, Vector3(3.8, 0.5, 0.5), Vector3(x, 3.5, -10.2), wall.darkened(0.08))
			for i: int in 5:
				Build.slab(root, Vector3(3.4, 0.08, 0.1), Vector3(x, 2.4 + i * 0.2, -10.15), Color("9aa3b8"))
		Build.slab(root, Vector3(3.6, 0.12, 0.6), Vector3(x, 0, -9.8), Color("ffc928"))
	Build.wall(root, Vector2(-12, -10.2), Vector2(-12, 8.0), left_h, wall, col)
	Build.wall(root, Vector2(12, -10.2), Vector2(12, 8.0), right_h, wall, col)
	Build.wall(root, Vector2(-12, 8.0), Vector2(12, 8.0), front_h, wall, col)
	if back_h > 1.0:
		for x: float in [-12.0, -5.0, 0.0, 5.0, 12.0]:
			Build.slab(root, Vector3(0.5, 4.4, 0.5), Vector3(x, 0, -10.2), Color("8e98ae"))
		for x: float in [-2.6, 2.6]:
			Build.slab(root, Vector3(3.6, 1.2, 0.08), Vector3(x, 1.9, -9.95), Color("a8e4ff"))
	for side: Array in [[left_h, -12.0, -11.75], [right_h, 12.0, 11.75]]:
		if float(side[0]) > 1.0:
			for z: float in [-5.0, 0.0, 5.0]:
				Build.slab(root, Vector3(0.5, float(side[0]) + 0.4, 0.5), Vector3(float(side[1]), 0, z), Color("8e98ae"))
			for z: float in [-7.5, -2.5, 2.5]:
				Build.slab(root, Vector3(0.08, 1.0, 3.0), Vector3(float(side[2]), 1.6, z), Color("a8e4ff"))


func _belt_segment(a: Vector3, z: Vector3) -> void:
	var d: Vector3 = z - a
	var length: float = d.length()
	var n: int = maxi(1, int(ceil(length / 3.0)))
	var yaw: float = atan2(-d.z, d.x)
	for i: int in n:
		var p: Vector3 = a + d * ((i + 0.5) / n)
		var c: Node3D = Kit.m3("conveyor", root, p, 1.0, yaw)
		c.scale = Vector3(length / n / 3.0, 1.0, 1.0)


func _belts() -> void:
	for s: String in LINES:
		var pts: Array = LINES[s]
		_belt_segment(pts[0], pts[1])
	for c: Vector3 in [Vector3(-9.0, 0, 1.6), Vector3(9.0, 0, 1.6)]:
		Build.cyl(root, 0.62, 0.8, c, Color("5d6679"), -1.0, 20)
		Build.cyl(root, 0.58, 0.05, c + Vector3(0, 0.8, 0), Color("2b2e3b"), -1.0, 20)


func _props() -> void:
	# Oficina acristalada
	Build.slab(root, Vector3(4.4, 0.1, 3.2), Vector3(0, 0, -8.2), Color("dfe6f0"))
	var glass := Kit.box3(root, Vector3(4.4, 2.2, 3.2), Vector3(0, 1.15, -8.2), Color(0.66, 0.89, 1.0, 0.35), true)
	glass.name = "Office"
	for e: Array in [[Vector3(4.5, 0.1, 0.1), Vector3(0, 2.25, -6.6)], [Vector3(4.5, 0.1, 0.1), Vector3(0, 2.25, -9.8)], [Vector3(0.1, 0.1, 3.3), Vector3(-2.2, 2.25, -8.2)], [Vector3(0.1, 0.1, 3.3), Vector3(2.2, 2.25, -8.2)]]:
		Build.slab(root, e[0], e[1], Color("5d6679"))
	Build.slab(root, Vector3(1.6, 0.75, 0.7), Vector3(-0.6, 0, -8.6), Color("d98f45"))
	Build.slab(root, Vector3(0.6, 0.4, 0.06), Vector3(-0.6, 0.75, -8.8), Color("2b2e3b"))
	Build.slab(root, Vector3(0.5, 0.32, 0.03), Vector3(-0.6, 0.79, -8.76), Color("7ff0ff"))
	Build.slab(root, Vector3(0.9, 1.6, 0.4), Vector3(1.4, 0, -9.4), Color("8a94a8"))
	Kit.m3("bush", root, Vector3(1.6, 0, -7.2), 0.6)
	# Zona de descanso: cajas para sentarse y máquina de bebidas
	for st: Vector3 in REST_SEATS:
		Kit.m3("box", root, st + Vector3(0, 0, -0.18), 0.8)
	Build.slab(root, Vector3(0.8, 1.7, 0.6), Vector3(2.9, 0, -2.4), Color("e8494f"))
	Build.slab(root, Vector3(0.6, 0.9, 0.04), Vector3(2.9, 0.6, -2.08), Color("7ff0ff"))
	Build.slab(root, Vector3(0.5, 1.1, 0.5), Vector3(-2.9, 0, -2.4), Color("dfe6f0"))
	Build.cyl(root, 0.2, 0.45, Vector3(-2.9, 1.1, -2.4), Color("8fd3ff"), -1.0, 10)
	# Estanterías y atrezo
	for z: float in [-2.0, 4.6]:
		Kit.m3("rack", root, Vector3(-11.0, 0, z), 0.95, PI / 2)
	Kit.m3("rack", root, Vector3(11.0, 0, -1.8), 0.95, -PI / 2)
	for p: Vector3 in [Vector3(-11.4, 0, -9.4), Vector3(11.4, 0, 7.2)]:
		Build.cyl(root, 0.15, 0.55, p, Color("e8494f"))
	for x: float in [-11.4, -10.9, -10.4]:
		Build.slab(root, Vector3(0.45, 1.7, 0.45), Vector3(x, 0, 7.2), Color("6f8fb8"))
	for x: float in [-6.0, 0.0, 6.0]:
		for z: float in [-5.0, 2.0]:
			Build.slab(root, Vector3(1.6, 0.1, 0.35), Vector3(x, 4.6, z), Color("fff7c2"))
	forklift = Kit.m3("forklift", root, Vector3(4.8, 0, -3.4), 1.0, 0.0)


func _machines() -> void:
	var p: Vector3 = Vector3(-4.6, 0, 1.6)
	match ptype():
		"floristeria":
			FlowerArt.machines(root)
		"alimentacion":
			Kit.m3("station_blue", root, Vector3(-6.6, 0, 1.6), 1.0, 0.0)
			Kit.m3("station_red", root, Vector3(-3.0, 0, 1.6), 1.0, 0.0)
			for x: float in [-8.6, -7.2]:
				Build.cyl(root, 0.6, 2.4, Vector3(x, 0, 5.6), Color("d3d9e4"))
				Build.cyl(root, 0.62, 0.3, Vector3(x, 2.4, 5.6), Color("8a94a8"), 0.1)
				Build.cyl(root, 0.08, 1.2, Vector3(x + 0.6, 1.2, 4.6), Color("8a94a8"))
			Kit.m3("pallet", root, Vector3(-4.6, 0, 5.4), 1.0)
			for i: int in 8:
				Kit.m3(product_model(i % 4), root, Vector3(-5.1 + (i % 4) * 0.33, 0.24, 5.2 + (i / 4) * 0.4), 0.9)
		"golosinas":
			for x: float in [-8.4, -6.0]:
				Kit.m3("stove", root, Vector3(x, 0, 5.4), 0.9, 0.0)
				Kit.m3("pot", root, Vector3(x, 0.92, 5.4), 0.7, 0.0)
			Build.cyl(root, 0.7, 2.2, Vector3(-3.6, 0, 5.6), Color("ffb3d1"))
			Build.cyl(root, 0.72, 0.3, Vector3(-3.6, 2.2, 5.6), Color("a65be0"), 0.1)
			Kit.m3("station_yellow", root, Vector3(-6.6, 0, 1.6), 1.0, 0.0)
			Kit.box3(root, Vector3(2.6, 1.2, 1.3), Vector3(-3.0, 1.15, 1.6), Color(0.6, 0.9, 1.0, 0.6), true)
			Kit.box3(root, Vector3(2.4, 0.85, 1.0), Vector3(-6.0, 0.42, 3.4), Color("8a94a8"))
			Molds.tray(root, "golosinas", 1, Vector3(-6.0, 0.85, 3.4), 0.6)
		"jugueteria":
			for x: float in [-8.2, -4.6]:
				Kit.box3(root, Vector3(2.8, 0.85, 1.3), Vector3(x, 0.42, 5.2), Color("d98f45"))
				Kit.box3(root, Vector3(2.9, 0.08, 1.4), Vector3(x, 0.88, 5.2), Color("e8b98a"))
				Kit.m3("toy_chassis", root, Vector3(x - 0.7, 0.92, 5.2), 0.8)
				Kit.m3("toy_wheel", root, Vector3(x + 0.2, 0.92, 5.0), 0.8)
				Kit.m3("toy_body_blue", root, Vector3(x + 0.8, 0.92, 5.3), 0.7)
			Kit.m3("station_blue", root, Vector3(-6.6, 0, 1.6), 1.0, 0.0)
			Kit.box3(root, Vector3(2.6, 1.8, 1.4), Vector3(-3.0, 0.9, 1.6), Color("ffc928"))
			for i: int in 3:
				Kit.m3(["wheelie_red", "wheelie_blue", "wheelie_yellow"][i], root, Vector3(-10.8, 0, 0.0 + i * 0.9), 0.8, PI / 2)
	# Empaquetado
	Kit.m3("station_yellow", root, Vector3(5.0, 0, 1.6), 1.0, 0.0)
	for x: float in [3.8, 7.6]:
		Kit.box3(root, Vector3(3.0, 0.85, 1.6), Vector3(x, 0.42, 4.8), Color("8a94a8"))
		Kit.box3(root, Vector3(3.1, 0.08, 1.7), Vector3(x, 0.88, 4.8), Color("d3d9e4"))
		Kit.m3("open_box", root, Vector3(x, 0.9, 4.8), 0.4)
		Kit.m3("tape_roll", root, Vector3(x + 1.1, 0.92, 4.5), 0.6)
	for i: int in 4:
		Build.slab(root, Vector3(1.3, 0.08, 1.0), Vector3(10.6, i * 0.09, 5.6), Color("b98a5e"))
	Build.cyl(root, 0.35, 1.2, Vector3(10.6, 0, 3.8), Color("dff4ff"))
	# Recepción: mesa de control con escáner
	Kit.box3(root, Vector3(2.2, 0.85, 1.3), Vector3(-6.6, 0.42, -4.8), Color("8a94a8"))
	Kit.box3(root, Vector3(2.3, 0.08, 1.4), Vector3(-6.6, 0.88, -4.8), Color("d3d9e4"))
	Build.slab(root, Vector3(0.3, 0.18, 0.2), Vector3(-6.0, 0.92, -4.8), Color("2b2e3b"))
	Build.slab(root, Vector3(0.22, 0.04, 0.04), Vector3(-6.0, 1.1, -4.72), Color("ff4b55"))
	# Expedición: báscula y rampa
	Build.slab(root, Vector3(1.8, 0.1, 1.8), Vector3(5.2, 0, -7.4), Color("5d6679"))


## Sombras de contacto junto a las paredes y bajo los muebles fijos, para que nada parezca flotar.
func _contact_shadows() -> void:
	for i: int in 5:
		var a := Color(0.05, 0.08, 0.2, 0.09)
		var k: float = 0.35 * (i + 1)
		Kit.box3(root, Vector3(24, 0.004, k), Vector3(0, 0.05 + i * 0.004, -10.0 + k / 2.0), a, true)
		Kit.box3(root, Vector3(k, 0.004, 18), Vector3(-11.8 + k / 2.0, 0.05 + i * 0.004, -1.1), a, true)
	for e: Array in [[Vector2(-6.6, 1.6), Vector2(2.4, 2.4)], [Vector2(-3.0, 1.6), Vector2(2.9, 2.0)], [Vector2(5.0, 1.6), Vector2(2.4, 2.4)],
			[Vector2(3.8, 4.8), Vector2(3.2, 1.9)], [Vector2(7.6, 4.8), Vector2(3.2, 1.9)], [Vector2(-6.6, -4.8), Vector2(2.5, 1.7)],
			[Vector2(-11.0, -2.0), Vector2(1.5, 3.2)], [Vector2(-11.0, 4.6), Vector2(1.5, 3.2)], [Vector2(11.0, -1.8), Vector2(1.5, 3.2)],
			[Vector2(-8.4, 5.4), Vector2(2.0, 2.0)], [Vector2(-5.0, 5.4), Vector2(2.6, 2.0)], [Vector2(0, -8.2), Vector2(4.8, 3.6)],
			[Vector2(2.9, -2.4), Vector2(1.2, 1.0)], [Vector2(-2.9, -2.4), Vector2(0.9, 0.9)]]:
		Kit.shadow(root, Vector3(e[0].x, 0.045, e[0].y), e[1])


func refresh() -> void:
	super.refresh()
	if dyn == null:
		return
	for holder: Node in [dyn, cards]:
		for c: Node in holder.get_children():
			holder.remove_child(c)
			c.queue_free()
	world.redraw()
	_build_dynamic()
	_build_cards()


## Robots en las secciones automatizadas y baliza roja en la sección averiada.
func _plant_visuals() -> void:
	var arms: Array[String] = ["arm_yellow", "arm_blue", "arm_red", "arm_green"]
	var active: bool = false
	for i: int in Company.SECTIONS.size():
		var s: String = Company.SECTIONS[i]
		var spot: Vector3 = SPOTS[s]
		if Plant.automated(f, s):
			var arm: Node3D = Kit.m3(arms[i % arms.size()], dyn, spot + Vector3(1.4, 0, 0.9), 1.1, 0.6 + i)
			var tw := arm.create_tween().set_loops()
			tw.tween_property(arm, "rotation:y", arm.rotation.y + 1.2, 1.1).set_trans(Tween.TRANS_SINE)
			tw.tween_property(arm, "rotation:y", arm.rotation.y, 1.1).set_trans(Tween.TRANS_SINE)
			active = active or company.work_block(f, s) == ""
		elif _hired(s) > 0 and company.work_block(f, s) == "":
			active = true
		if not Plant.fault_in(f, s).is_empty():
			var beacon := Kit.box3(dyn, Vector3(0.5, 0.5, 0.5), spot + Vector3(0, 3.0, 0), Color("ff3b3b"), true)
			var bt := beacon.create_tween().set_loops()
			bt.tween_property(beacon, "scale", Vector3.ONE * 1.4, 0.35)
			bt.tween_property(beacon, "scale", Vector3.ONE * 0.8, 0.35)
			var warn := Kit.label3(dyn, "AVERÍA", spot + Vector3(0, 3.8, 0), 90, Color("ff3b3b"))
			warn.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			warn.outline_size = 18
			warn.outline_modulate = Color.WHITE
	Sfx.hum(active)


func _w(local: Vector3) -> Vector2:
	return sp(root.to_global(local))


func _hired(s: String) -> int:
	var n: int = 0
	for p: Dictionary in f["sections"][s]:
		if not (p["worker"] as Dictionary).is_empty():
			n += 1
	return n


func _build_dynamic() -> void:
	walkers.clear()
	_plant_visuals()
	var r: Rect2 = ZONES["recepcion"]
	# Cajas por revisar junto al muelle (las dañadas se ven rotas o empapadas).
	var bad_d: int = int(f["defects"])
	var bad_e: int = int(f.get("expired", 0))
	for i: int in clampi(int(f["incoming"]), 0, 12):
		var m: String = "box_broken" if i < bad_d else ("box_soaked" if i < bad_d + mini(bad_e, 1) else "box")
		Kit.m3(m, dyn, Vector3(r.position.x + 1.0 + (i % 4) * 0.85, 0.02 + (i / 8) * 0.56, r.position.y + 0.9 + (i / 4 % 2) * 0.85), 0.95, 0.12 * i)
	# Mercancía revisada: cajas apiladas en palés del almacén de recepción.
	var boxes: int = clampi(int(ceil(int(f["stock"]) / float(company.box_units()))), 0, 24)
	for pi: int in int(ceil(boxes / 12.0)):
		var base := Vector3(r.position.x + 1.4 + pi * 1.9, 0, r.end.y - 1.1)
		Kit.m3("pallet", dyn, base, 1.1)
		for j: int in mini(12, boxes - pi * 12):
			Kit.m3("box", dyn, base + Vector3(-0.38 + (j % 2) * 0.76, 0.24 + (j / 4) * 0.56, -0.38 + (j / 2 % 2) * 0.76), 0.95)
	# Producción: productos terminados en palés junto a la línea.
	var pz: Rect2 = ZONES["produccion"]
	var order: Array = range((f["products"] as Array).size())
	order.sort_custom(func(a: int, bb: int) -> bool: return int(f["products"][a]) > int(f["products"][bb]))
	order = order.slice(0, 4)
	order.sort()
	for i: int in order.size():
		var k: int = order[i]
		var n: int = mini(int(f["products"][k]), 6)
		if n <= 0:
			continue
		var base := Vector3(pz.end.x - 0.45, 0, pz.position.y + 3.4 + i * 1.05)
		Kit.m3("pallet", dyn, base, 0.85)
		for j: int in n:
			Kit.m3(product_model(k), dyn, base + Vector3(-0.3 + (j % 3) * 0.3, 0.2, -0.2 + (j / 3) * 0.4), 0.8)
	_finish_station()
	# Empaquetado: una caja abierta por pedido que ya se puede preparar.
	var ez: Rect2 = ZONES["empaquetado"]
	for i: int in mini(company.packable_orders(f).size(), 2):
		Kit.m3("box", dyn, Vector3([3.8, 7.6][i] + 0.6, 0.92, 4.6), 0.55)
	# Expedición: palés de pedidos precintados listos para cargar.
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
				_add_walker(s, i)


## Puesto de Acabado: mesa y máquina de cada actividad sobre la cinta; cerrado, solo el sitio reservado.
func _finish_station() -> void:
	if not Plant.is_open(f, "acabado"):
		for x: float in [-1.2, 1.2]:
			Build.cyl(dyn, 0.28, 0.06, Vector3(x, 0.03, 4.6), Color("ff8c1f"), -1.0, 12)
			Build.cyl(dyn, 0.2, 0.6, Vector3(x, 0.09, 4.6), Color("ff8c1f"), 0.04, 12)
		return
	Kit.box3(dyn, Vector3(3.0, 0.85, 1.5), Vector3(0, 0.42, 5.2), Color("8a94a8"))
	Kit.box3(dyn, Vector3(3.1, 0.08, 1.6), Vector3(0, 0.88, 5.2), Color("d3d9e4"))
	Kit.shadow(dyn, Vector3(0, 0.045, 5.2), Vector2(3.2, 1.8))
	Kit.shadow(dyn, Vector3(0, 0.045, 1.6), Vector2(2.2, 2.2))
	var tools: Array = company.finish_cfg()["tools"][ptype()]
	match ptype():
		"golosinas":
			# Bombo de grageado sobre la cinta y botes de cobertura
			var drum := Build.cyl(dyn, 0.95, 1.5, Vector3(0, 1.75, 1.6), Color("ff8fc4"), 0.7, 18)
			drum.rotation.z = PI / 2.0
			drum.position = Vector3(0, 1.85, 1.6)
			if _active("acabado"):
				drum.create_tween().set_loops().tween_property(drum, "rotation:x", TAU, 2.5).from(0.0)
			for x: float in [-0.85, 0.85]:
				Build.slab(dyn, Vector3(0.16, 1.9, 1.5), Vector3(x, 0, 1.6), Color("8b3f73"))
		"floristeria":
			FlowerArt.finish(dyn)
		"jugueteria":
			# Cabina de pintura
			for x: float in [-1.0, 1.0]:
				Build.slab(dyn, Vector3(0.14, 2.2, 1.8), Vector3(x, 0, 1.6), Color("3f8cf0"))
			Build.slab(dyn, Vector3(2.2, 0.2, 1.9), Vector3(0, 2.2, 1.6), Color("ffc928"))
			for i: int in 3:
				Build.cyl(dyn, 0.12, 0.5, Vector3(-0.5 + i * 0.5, 1.7, 1.6), Color(str(tools[i][1])), 0.05, 10)
		_:
			# Etiquetadora con su bobina
			Kit.m3("station_green", dyn, Vector3(0, 0, 1.6), 1.0)
			var reel := Build.cyl(dyn, 0.55, 0.3, Vector3(0, 0, 0), Color("fff3d6"), -1.0, 18)
			reel.rotation.x = PI / 2.0
			reel.position = Vector3(0, 2.3, 1.6)
	for i: int in 3:
		var c: Color = Color(str(tools[i][1])) if i < tools.size() else [Color("fff3d6"), Color("ff9f1c"), Color("8fd3ff")][i]
		Build.cyl(dyn, 0.2, 0.42, Vector3(-1.1 + i * 0.5, 0.92, 5.5), c, -1.0, 12)
	var left: int = 0
	for k: int in (f["finished"] as Array).size():
		for j: int in mini(int(f["finished"][k]), 3):
			if left < 6:
				Kit.m3(product_model(k), dyn, Vector3(0.35 + (left % 3) * 0.42, 0.92, 4.9 + (left / 3) * 0.5), 0.8)
				left += 1


## Descanso cuando su sección no tiene trabajo: asientos (cajas) y corrillo para charlar.
const REST_SEATS: Array[Vector3] = [Vector3(-1.9, 0, -1.6), Vector3(1.9, 0, -1.6)]
const REST_CHAT: Vector3 = Vector3(0, 0, -1.9)


## Recorrido de cada trabajador: de donde coge el material (a) a donde lo deja (b).
const ROUTES: Dictionary = {
	"recepcion": [Vector3(-7.4, 0, -7.0), Vector3(-6.6, 0, -4.0)],
	"produccion": [Vector3(-9.6, 0, 2.8), Vector3(-5.0, 0, 2.8)],
	"acabado": [Vector3(-1.2, 0, 3.0), Vector3(1.2, 0, 3.0)],
	"empaquetado": [Vector3(3.0, 0, 3.6), Vector3(6.2, 0, 3.6)],
	"expedicion": [Vector3(9.6, 0, -3.6), Vector3(6.0, 0, -6.6)],
}


func _add_walker(s: String, i: int) -> void:
	var node := Node3D.new()
	node.name = "Worker_%s_%d" % [s, i]
	dyn.add_child(node)
	var models: Dictionary = {}
	for k: String in ["carry", "work", "sit", "talk"]:
		var mdl: Node3D = Kit.m3("worker_" + k, node, Vector3.ZERO, 1.05)
		mdl.visible = false
		models[k] = mdl
	var bubble := Kit.label3(node, "· · ·", Vector3(0, 2.05, 0), 90, Color("ffffff"))
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.outline_size = 14
	bubble.outline_modulate = Color("1d2b5e")
	bubble.visible = false
	var off := Vector3(0, 0, i * 0.9)
	var route: Array = ROUTES[s]
	var w: Dictionary = {"node": node, "models": models, "bubble": bubble, "a": (route[0] as Vector3) + off, "b": (route[1] as Vector3) + off,
			"t": randf(), "dir": 1.0, "section": s, "mode": "work", "ph": randf() * TAU}
	walkers.append(w)
	node.position = w["a"]
	if not _active(s):
		w["mode"] = "rest"
		w["place_now"] = true


func _show(w: Dictionary, k: String) -> void:
	for key: String in w["models"]:
		(w["models"][key] as Node3D).visible = key == k


## Sitio de descanso de cada trabajador parado: 1 → se sienta; 2 → charlan; 3 → uno sentado y
## dos charlando; 4 o más → dos sentados y el resto en corrillo.
func _rest_spots() -> Dictionary:
	var idle: Array[Dictionary] = []
	for w: Dictionary in walkers:
		if not _active(str(w["section"])):
			idle.append(w)
	var n: int = idle.size()
	var seats: int = 1 if n == 1 else (0 if n == 2 else (1 if n == 3 else 2))
	var chat: int = n - seats
	var out: Dictionary = {}
	for i: int in n:
		var w: Dictionary = idle[i]
		if i < seats:
			var st: Vector3 = REST_SEATS[i]
			out[w["node"]] = {"pos": st + Vector3(0, 0, 0.1), "face": 0.0, "pose": "sit"}
		else:
			var j: int = i - seats
			var a: float = TAU * j / maxf(1.0, chat) + 0.4
			var pos: Vector3 = REST_CHAT + Vector3(cos(a), 0, sin(a)) * (0.75 if chat > 2 else 0.55)
			var to_c: Vector3 = REST_CHAT - pos
			out[w["node"]] = {"pos": pos, "face": atan2(to_c.x, to_c.z), "pose": "talk" if j % 2 == 0 else "work"}
	return out


func _animate_walkers(delta: float) -> void:
	var spots: Dictionary = _rest_spots()
	var t: float = Time.get_ticks_msec() / 1000.0
	for w: Dictionary in walkers:
		var node: Node3D = w["node"]
		if not is_instance_valid(node):
			continue
		var a: Vector3 = w["a"]
		var bb: Vector3 = w["b"]
		var bubble: Label3D = w["bubble"]
		if not _active(str(w["section"])):
			var sp_r: Dictionary = spots.get(node, {})
			if sp_r.is_empty():
				continue
			var target: Vector3 = sp_r["pos"]
			if w.get("place_now", false):
				node.position = target
				w["place_now"] = false
			var flat := Vector3(node.position.x, 0, node.position.z)
			if flat.distance_to(target) > 0.08:
				# Camina hacia el descanso
				var dir: Vector3 = (target - flat).normalized()
				node.position = flat + dir * minf(flat.distance_to(target), delta * 1.8)
				node.position.y = absf(sin(t * 7.0)) * 0.06
				node.rotation.y = atan2(dir.x, dir.z)
				_show(w, "work")
				bubble.visible = false
			else:
				node.position = target
				node.rotation.y = float(sp_r["face"])
				_show(w, str(sp_r["pose"]))
				if str(sp_r["pose"]) == "sit":
					node.position.y = 0.0
					bubble.visible = false
				else:
					# Charlan por turnos con un pequeño balanceo
					node.position.y = absf(sin(t * 2.2 + float(w["ph"]))) * 0.03
					bubble.visible = fmod(t + float(w["ph"]), 4.0) < 1.6
			w["mode"] = "rest"
			continue
		bubble.visible = false
		if str(w["mode"]) != "work":
			# Vuelve a su puesto antes de trabajar
			var flat2 := Vector3(node.position.x, 0, node.position.z)
			if flat2.distance_to(a) > 0.1:
				var d2: Vector3 = (a - flat2).normalized()
				node.position = flat2 + d2 * minf(flat2.distance_to(a), delta * 2.4)
				node.position.y = absf(sin(t * 8.0)) * 0.06
				node.rotation.y = atan2(d2.x, d2.z)
				_show(w, "work")
				continue
			w["mode"] = "work"
			w["t"] = 0.0
			w["dir"] = 1.0
		var length: float = maxf(a.distance_to(bb), 0.1)
		w["t"] = float(w["t"]) + float(w["dir"]) * delta * 1.7 / length
		if float(w["t"]) >= 1.0:
			w["t"] = 1.0
			w["dir"] = -1.0
		elif float(w["t"]) <= 0.0:
			w["t"] = 0.0
			w["dir"] = 1.0
		var going: bool = float(w["dir"]) > 0.0
		var p: Vector3 = a.lerp(bb, float(w["t"]))
		p.y = absf(sin(t * 7.7)) * 0.08
		node.position = p
		var d: Vector3 = (bb - a) * float(w["dir"])
		node.rotation.y = atan2(d.x, d.z)
		_show(w, "carry" if going else "work")


## Una sección se mueve si tiene trabajador y material con el que trabajar.
func _active(s: String) -> bool:
	if _hired(s) == 0:
		return false
	match s:
		"recepcion":
			return int(f["incoming"]) > 0
		"produccion":
			return int(f["stock"]) > 0
		"acabado":
			return company.work_block(f, s) == ""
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
			var n: Node3D = Kit.m3(_stream_model(s), root, (pts[0] as Vector3) + Vector3(0, BELT_Y, 0), 0.75 if s != "produccion" else 1.0)
			movers.append({"node": n, "a": pts[0], "b": pts[1], "t": 0.0, "len": (pts[0] as Vector3).distance_to(pts[1])})
	for m: Dictionary in movers.duplicate():
		m["t"] = float(m["t"]) + delta * 1.6 / float(m["len"])
		var node: Node3D = m["node"]
		if float(m["t"]) >= 1.0:
			movers.erase(m)
			node.queue_free()
		else:
			node.position = (m["a"] as Vector3).lerp(m["b"], float(m["t"])) + Vector3(0, BELT_Y, 0)
	_animate_walkers(delta)
	_chip_t += delta
	if _chip_t > 0.5:
		_chip_t = 0.0
		_update_chips()
		_indoor_light()
	# Carretilla de expedición en ruta
	_fork_t += delta * (1.0 if _hired("expedicion") > 0 else 0.25)
	var k: float = (sin(_fork_t * 0.6) + 1.0) / 2.0
	forklift.position = Vector3(4.8, 0, -2.6).lerp(Vector3(5.6, 0, -6.6), k)
	forklift.rotation.y = 0.2 + (PI if cos(_fork_t * 0.6) < 0.0 else 0.0)


func _unhandled_input(e: InputEvent) -> void:
	rig.input(e)


func _tap(p: Vector2) -> void:
	var g: Vector3 = root.to_local(rig.ground(p))
	for s: String in ZONES:
		if (ZONES[s] as Rect2).has_point(Vector2(g.x, g.z)):
			open_section(s)
			return


func _status(s: String) -> String:
	var fault: Dictionary = Plant.fault_in(f, s)
	if not fault.is_empty():
		return "⚠ AVERÍA %s" % str(fault["type"]).to_upper()
	match s:
		"recepcion":
			var coming: int = company.transit_boxes(f)
			return "Por revisar: %d cajas" % int(f["incoming"]) + (" · camión +%d" % coming if coming > 0 else "") + (" · traslado" if Transfer.inbound(f) > 0 else "")
		"produccion":
			return "Mercancía: %d uds" % int(f["stock"])
		"acabado":
			var q: int = 0
			var ok: int = 0
			for k: int in (f["products"] as Array).size():
				q += company.unfinished(f, k)
				ok += int(f["finished"][k])
			return "Sin acabar: %d · con acabado: %d" % [q, ok]
		"empaquetado":
			return "Pedidos listos: %d" % company.packable_orders(f).size()
		_:
			return "Preparados: %d · en camino: %d" % [company.packed_orders(f).size(), (f["shipments"] as Array).size()]


const CHIP := Vector2(140, 178)
var _chips: Dictionary = {}
var _chip_t: float = 0.0


## Dibujo de la ficha redonda de cada sección.
func _chip_icon(s: String) -> String:
	return {"recepcion": "box", "produccion": product_model(0), "empaquetado": "open_box", "expedicion": "truck"}[s]


## [avance 0-1, número]: lo que mide el anillo y el globo de cada sección.
func _chip_data(s: String) -> Array:
	match s:
		"recepcion":
			return [Perks.stored(company, f) / maxf(1.0, float(Perks.storage(f))), str(int(f["incoming"]))]
		"produccion":
			var need: int = 0
			var short: int = 0
			for o: Dictionary in f["orders"]:
				need += 0 if bool(o["packed"]) else company.order_units(o)
			for n: int in company.shortage(f):
				short += n
			return [1.0 - short / maxf(1.0, float(need)) if need > 0 else 1.0, str(int(f["stock"]))]
		"acabado":
			var all: int = 0
			var fin: int = 0
			for k: int in (f["products"] as Array).size():
				all += int(f["products"][k])
				fin += int(f["finished"][k])
			return [fin / maxf(1.0, float(all)), str(fin)]
		"empaquetado":
			var total: int = (f["orders"] as Array).size()
			var ready: int = company.packable_orders(f).size()
			return [(ready + company.packed_orders(f).size()) / maxf(1.0, float(total)), str(ready)]
	var ships: Array = f["shipments"]
	var packed: int = company.packed_orders(f).size()
	if packed > 0 or ships.is_empty():
		return [1.0 if packed > 0 else 0.0, str(packed)]
	var left: float = maxf(0.0, float(ships[0]["eta"]) - company.now())
	return [1.0 - left / maxf(1.0, float(company.logistics(f)["time"])), Plant.clock(left)]


## Fichas redondas: dibujo, anillo de avance, número y qué se puede hacer.
func _build_cards() -> void:
	_chips.clear()
	for s: String in Company.SECTIONS:
		var list: Array = f["sections"][s]
		var hired: int = _hired(s)
		var robot: bool = Plant.automated(f, s)
		var playable: bool = company.can_play(f, s)
		var fault: bool = not Plant.fault_in(f, s).is_empty()
		var ring: Color = Kit.RED if fault else (Kit.ORANGE if playable else (Color("35b96b") if hired > 0 or robot else Color("8d98b8")))
		var card := Control.new()
		card.name = "Card_" + s
		card.custom_minimum_size = CHIP
		card.size = CHIP
		var e: Dictionary = {"node": card, "v": 0.0}
		card.draw.connect(func() -> void:
			var c := Vector2(CHIP.x / 2.0, 58)
			card.draw_circle(c + Vector2(0, 4), 52.0, Color(0.05, 0.1, 0.3, 0.35))
			card.draw_circle(c, 50.0, Color.WHITE)
			card.draw_arc(c, 44.5, 0, TAU, 48, Color("dfe5f2"), 9.0, true)
			if float(e["v"]) > 0.01:
				card.draw_arc(c, 44.5, -PI / 2.0, -PI / 2.0 + TAU * clampf(float(e["v"]), 0.0, 1.0), 48, ring, 9.0, true))
		Kit.place(card, Kit.icon("finish", 58) if s == "acabado" else Kit.thumb(_chip_icon(s), 62), Vector2(39, 27), Vector2(62, 62))
		var shut: bool = not Plant.is_open(f, s)
		if shut:
			card.modulate = Color(0.78, 0.82, 0.92, 0.9)
		var badge := Kit.panel(Kit.NAVY, 14, 0, 4)
		badge.visible = not shut
		var bl := Kit.text("", 20, Kit.WHITE)
		bl.custom_minimum_size = Vector2(24, 0)
		badge.add_child(bl)
		Kit.place(card, badge, Vector2(98, 0))
		e["label"] = bl
		if not robot and not shut:
			var crew := Kit.panel(Color("35b96b") if hired > 0 else Color("8d98b8"), 13, 0, 3)
			var cr := Kit.hbox(1)
			cr.add_child(Kit.icon("person" if hired > 0 else "person_empty", 20))
			cr.add_child(Kit.text("%d/%d" % [hired, list.size()], 18, Kit.WHITE))
			crew.add_child(cr)
			Kit.place(card, crew, Vector2(0, 0))
		var act: Array = ["NIVEL %d" % int(company.finish_cfg()["level"]), Color("6f7fa3")] if shut else ["AVERÍA", Kit.RED] if fault else (["ENTRAR", Kit.ORANGE] if playable else (["ROBOT", Color("2fa84f")] if robot else (["CONTRATAR", Kit.BLUE] if hired == 0 else ["EN MARCHA" if _active(s) else "EN ESPERA", Color("2fa84f") if _active(s) else Color("8d98b8")])))
		var pill := Kit.panel(act[1], 14, 4, 4, (act[1] as Color).darkened(0.35), 2)
		var pt := Kit.text(act[0], 18, Kit.WHITE, 5, (act[1] as Color).darkened(0.5))
		pt.custom_minimum_size = Vector2(92, 0)
		pill.add_child(pt)
		Kit.place(card, pill, Vector2.ZERO)
		var ps: Vector2 = pill.get_combined_minimum_size()
		pill.position = Vector2((CHIP.x - ps.x) / 2.0, 96)
		var nm := Kit.text(Company.SECTION_NAMES[s].to_upper(), 18, Kit.WHITE, 8)
		Kit.place(card, nm, Vector2(0, 136), Vector2(CHIP.x, 26))
		Kit.tappable(card, open_section.bind(s))
		cards.add_child(card)
		_chips[s] = e
	_update_chips()
	_layout_cards()


func _update_chips() -> void:
	for s: String in _chips:
		var e: Dictionary = _chips[s]
		var d: Array = _chip_data(s)
		e["v"] = float(d[0])
		(e["label"] as Label).text = str(d[1])
		(e["node"] as Control).queue_redraw()


## Cada ficha flota sobre el centro de su sección.
func _layout_cards() -> void:
	if cards == null or root == null:
		return
	for s: String in _chips:
		var card: Control = _chips[s]["node"]
		var c: Vector2 = (ZONES[s] as Rect2).get_center()
		var at: Vector2 = _w(Vector3(c.x, 1.2, c.y))
		card.position = Vector2(clampf(at.x - CHIP.x / 2.0, 4.0, 716.0 - CHIP.x), clampf(at.y - 70.0, 222.0, screen_h() - 116.0 - CHIP.y))


# ---------------------------------------------------------------- ventanas
static func _minigame_for(s: String, c: Company, fc: Dictionary) -> Script:
	match s:
		"recepcion":
			return ReceptionScreen
		"produccion":
			return {"filling": FillingScreen, "garden": GardenScreen}.get(str(c.ftype(fc)["production"]), CraftScreen)
		"acabado":
			return ArrangeScreen if str(fc["type"]) == "floristeria" else FinishScreen
		"empaquetado":
			return PackingScreen
		_:
			return LoadingScreen


## Abre el puesto. En Producción, `kind` es el producto elegido; sin elegir, lo que más falta.
func play_section(s: String, kind: int = -1) -> void:
	launch(app, company, uid, s, kind)


## Lo mismo sin pasar por la pantalla de la fábrica (desde PEDIDOS).
static func launch(to: App, c: Company, at_uid: int, s: String, kind: int = -1) -> void:
	var fc: Dictionary = c.factory_by_uid(at_uid)["factory"]
	var t: String = str(fc["type"])
	if s != "produccion":
		to.show_minigame(_minigame_for(s, c, fc), at_uid)
		return
	if kind < 0:
		kind = c.needed_kind(fc, [], Perks.kinds(fc))
		if kind >= 0 and SpecialScreen.game_of(t, kind) == "":
			kind = -1
	to.show_minigame(SpecialScreen.script_for(t, kind) if kind >= 0 and SpecialScreen.game_of(t, kind) != "" else _minigame_for(s, c, fc), at_uid, kind)


func open_section(s: String) -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, Company.SECTION_NAMES[s])
	col.add_child(Kit.text(_status(s), 24, Kit.NAVY))
	var explain: Dictionary = {
		"recepcion": "Revisa las cajas que llegan del proveedor con el albarán y rechaza las defectuosas.",
		"produccion": "Convierte la mercancía revisada en productos.",
		"acabado": "Opcional: %s. Cada unidad con acabado se paga un %d %% más; las demás se venden igual." % [{"golosinas": "reboza las golosinas", "jugueteria": "pinta los juguetes", "alimentacion": "etiqueta los envases", "floristeria": "poda y pulveriza las plantas"}.get(ptype(), "remata los productos"), int(round(float(company.finish_cfg()["bonus"]) * 100.0))],
		"empaquetado": "Prepara los pedidos de los clientes con los productos fabricados.",
		"expedicion": "Carga el camión con los pedidos preparados y envíalos.",
	}
	var e := Kit.text(explain[s], 20, Color("5a648c"))
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	e.custom_minimum_size = Vector2(600, 0)
	col.add_child(e)
	if not Plant.is_open(f, s):
		var shut := Kit.text("⛔ " + company.work_block(f, s), 21, Kit.RED)
		shut.name = "Block"
		col.add_child(shut)
		return
	_section_extras(col, s)
	if s in ["produccion", "acabado", "empaquetado"]:
		if s == "produccion" and company.can_play(f, s):
			col.add_child(Kit.text("Toca un producto para fabricarlo", 18, Color("c25b00")))
		col.add_child(_product_strip(s == "produccion" and company.can_play(f, s)))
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
			row.add_child(Kit.thumb("person_%d" % int(wk.get("look", 0)), 62))
			var info := Kit.vbox(2)
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_child(Kit.text("%s · nivel %d%s" % [wk["name"], int(wk.get("lv", 1)), " · " + str(Staff.spec_of(wk).get("name", "")) if str(wk.get("spec", "")) != "" else ""], 20, Kit.NAVY))
			info.add_child(Kit.text("vel. ×%.2f · precisión %d %% · %.1f/min" % [float(wk["speed"]), int(float(wk["precision"]) * 100), float(wk["salary"])], 18, Color("5a648c")))
			var bar := Bar.new(260, 14, Color("ffbe1f"))
			bar.value = 1.0 if int(wk.get("lv", 1)) >= Staff.MAX_LEVEL else float(wk.get("exp", 0)) / Staff.exp_needed(wk)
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
	_auto_row(col, s)
	var actions := Kit.hbox(12)
	if s == "recepcion":
		var buys := Kit.hbox(10)
		col.add_child(buys)
		var buy := Kit.button("COMPRAR LOTE\n%s" % fmt(company.lot_quote(f)), Color("c98a2c"), 18, 190, 76)
		buy.name = "Buy"
		buy.disabled = company.buy_block(f) != ""
		buy.pressed.connect(_buy)
		buys.add_child(buy)
		if Harbor.export_open(company):
			var imp := Kit.button("IMPORTAR (BARCO)\n%s" % fmt(Harbor.import_quote(company, f)), Color("1d6fb8"), 16, 210, 76)
			imp.name = "Import"
			imp.disabled = Harbor.import_block(company, f) != ""
			imp.pressed.connect(func() -> void:
				var r: Dictionary = Harbor.buy_import(company, f, uid)
				Kit.close_modals(ui)
				toast("%d cajas importadas: llegan con el próximo barco · %d monedas" % [r["boxes"], r["cost"]] if r["ok"] else str(r["reason"])))
			buys.add_child(imp)
		if not Railway.terminal(company).is_empty():
			var bk := Kit.button("A GRANEL (TREN)\n%s" % fmt(Railway.import_quote(company, f)), Color("8a5a2b"), 16, 200, 76)
			bk.name = "BulkTrain"
			bk.disabled = Railway.import_block(company, f) != ""
			bk.pressed.connect(func() -> void:
				var rt: Dictionary = Railway.buy_import(company, f, uid)
				Kit.close_modals(ui)
				toast("%d cajas: llegan con el próximo tren · %d monedas" % [rt["boxes"], rt["cost"]] if rt["ok"] else str(rt["reason"])))
			buys.add_child(bk)
		var bw: String = company.buy_block(f)
		if bw != "":
			var bwl := Kit.text(bw, 17, Color("a4552a"))
			bwl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			bwl.custom_minimum_size = Vector2(600, 0)
			col.add_child(bwl)
	var why: String = company.play_block(f, s)
	if why != "":
		var wl := Kit.text("⛔ " + why, 19, Kit.RED)
		wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		wl.custom_minimum_size = Vector2(600, 0)
		wl.name = "Block"
		col.add_child(wl)
	var play := Kit.button("ENTRAR", Kit.ORANGE, 26, 180, 76)
	play.name = "Play"
	play.disabled = not company.can_play(f, s)
	play.pressed.connect(play_section.bind(s))
	actions.add_child(play)
	col.add_child(actions)
	if s == "expedicion":
		var ord := Kit.button("VER PEDIDOS", Kit.BLUE, 20, 0, 56)
		ord.name = "SeeOrders"
		ord.pressed.connect(open_orders)
		var tb := Kit.button("LLEVAR A OTRA FÁBRICA", Color("8b3fd1"), 20, 0, 56)
		tb.name = "Transfer"
		tb.pressed.connect(open_transfer.bind(-1))
		var er := Kit.hbox(12)
		er.add_child(ord)
		er.add_child(tb)
		col.add_child(er)


## Producción automática: con jefe de línea eliges qué fabrican y cuánto guardar; con comprador, cuándo compra.
func _auto_row(col: VBoxContainer, s: String) -> void:
	if s not in ["produccion", "recepcion"]:
		return
	var spec: String = "jefe" if s == "produccion" else "comprador"
	var p := Kit.panel(Color("f1e8fb"), 14, 3, 8)
	var v := Kit.vbox(6)
	p.add_child(v)
	col.add_child(p)
	if not Staff.has_spec(f, s, spec):
		var l := Kit.text("Contrata un %s: %s" % [Staff.specs()[spec]["name"], "elegirás qué fabrican solos y cuánto guardar." if s == "produccion" else "comprará mercancía cuando quede poca."], 18, Color("6b3fa0"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(590, 0)
		v.add_child(l)
		return
	var row := Kit.hbox(6)
	if s == "recepcion":
		v.add_child(Kit.text("El comprador pide otro lote si quedan menos de…", 18, Color("6b3fa0")))
		for q: int in [0, 15, 30, 60]:
			var on: bool = Staff.autobuy(f) == q
			var b := Kit.button("NO" if q == 0 else "%d uds" % q, Color("8b3fd1") if on else Color("a9a3bf"), 19, 138, 54)
			b.name = "Auto_%d" % q
			b.pressed.connect(func() -> void:
				f["autobuy"] = q
				company.changed.emit()
				open_section(s))
			row.add_child(b)
		v.add_child(row)
		return
	var plan: Dictionary = Staff.plan(f)
	v.add_child(Kit.text("El jefe de línea fabrica primero…", 18, Color("6b3fa0")))
	for k: int in [-1] + Perks.kinds(f):
		var on: bool = int(plan["kind"]) == k
		var c := Kit.panel(Color("8b3fd1") if on else Kit.WHITE, 12, 3, 4, Color("8b3fd1"), 2)
		c.name = "Plan_%d" % k
		var inner: Control = Kit.text("LO QUE\nFALTE", 18, Kit.WHITE if on else Color("6b3fa0")) if k < 0 else Kit.thumb(product_model(k), 50)
		c.add_child(inner)
		Kit.tappable(c, func() -> void:
			f["plan"] = {"kind": k, "keep": int(plan["keep"]) if int(plan["keep"]) > 0 else 20}
			company.changed.emit()
			open_section(s))
		row.add_child(c)
	v.add_child(row)
	if int(plan["kind"]) >= 0:
		var r2 := Kit.hbox(6)
		r2.add_child(Kit.text("Guardar", 18, Color("6b3fa0")))
		for q: int in [10, 20, 40, 80]:
			var on2: bool = int(plan["keep"]) == q
			var b2 := Kit.button("%d" % q, Color("8b3fd1") if on2 else Color("a9a3bf"), 19, 110, 50)
			b2.name = "Keep_%d" % q
			b2.pressed.connect(func() -> void:
				f["plan"] = {"kind": int(plan["kind"]), "keep": q}
				company.changed.emit()
				open_section(s))
			r2.add_child(b2)
		v.add_child(r2)


## Productos terminados que hay en el almacén y los que llegan con los próximos niveles.
func _product_strip(pick: bool = false) -> Control:
	var box := Kit.panel(Color("fff8e6"), 14, 3, 8)
	box.name = "Products"
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 4)
	var short: Array[int] = company.shortage(f)
	for k: int in Catalog.products(ptype()).size():
		var need: int = Perks.product_level(ptype(), k)
		var open: bool = need <= int(f["level"])
		var cell := Kit.hbox(6)
		cell.custom_minimum_size = Vector2(138, 0)
		var th := Kit.thumb(product_model(k), 46)
		th.modulate = Color.WHITE if open else Color(0.35, 0.4, 0.55, 0.55)
		cell.add_child(th)
		var v := Kit.vbox(0)
		v.add_child(Kit.text(str(Catalog.product(k, ptype())["name"]).get_slice(" ", 0), 14, Color("5a648c")))
		v.add_child(Kit.text(str(Company.at(f["products"], k)) if open else "Nivel %d" % need, 20 if open else 15, Kit.NAVY if open else Color("a4552a")))
		if open and short[k] > 0:
			v.add_child(Kit.text("Faltan %d" % short[k], 14, Kit.RED))
		if open and Company.at(f["finished"], k) > 0:
			v.add_child(Kit.text("★ %d" % Company.at(f["finished"], k), 14, Color("b8337f")))
		cell.add_child(v)
		if not (pick and open):
			g.add_child(cell)
			continue
		var pb := Kit.panel(Kit.WHITE, 12, 4, 4, Kit.RED if short[k] > 0 else Kit.ORANGE, 2)
		pb.name = "Make_%d" % k
		for c: Node in [cell, th, v] + v.get_children():
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		pb.add_child(cell)
		Kit.tappable(pb, play_section.bind("produccion", k))
		g.add_child(pb)
	box.add_child(g)
	return box


## Traslado de mercancía o productos a otra fábrica propia de la misma actividad.
func open_transfer(to_uid: int = -1) -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Llevar a otra fábrica")
	var list: Array[Dictionary] = Transfer.targets(company, uid)
	var note := Kit.text("Tu camión lleva lo que elijas a otra fábrica tuya de %s." % str(company.ftype(f)["name"]) if not list.is_empty()
			else "Necesitas otra fábrica de %s: cada una trabaja con sus propios productos." % str(company.ftype(f)["name"]), 19, Color("5a648c"))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(600, 0)
	col.add_child(note)
	if list.is_empty():
		return
	var dest: Dictionary = list[0]
	for t: Dictionary in list:
		if int(t["uid"]) == to_uid:
			dest = t
	var g: Dictionary = dest["factory"]
	var dr := Kit.hbox(8)
	for t: Dictionary in list:
		var on: bool = int(t["uid"]) == int(dest["uid"])
		var db := Kit.button("Parcela %s\nNivel %d" % [t["plot"], int(t["factory"]["level"])], Kit.BLUE if on else Color("8d98b8"), 17, 146, 62)
		db.name = "Dest_%d" % int(t["uid"])
		db.pressed.connect(open_transfer.bind(int(t["uid"])))
		dr.add_child(db)
	col.add_child(dr)
	col.add_child(Kit.text("Almacén de destino: %d de %d" % [Perks.stored(company, g), Perks.storage(g)], 18, Kit.NAVY))
	var whats: Array[int] = [Transfer.GOODS]
	whats.append_array(Perks.kinds(f))
	var some: bool = false
	for w: int in whats:
		var have: int = Transfer.available(f, w)
		if have <= 0:
			continue
		some = true
		var pn := Kit.panel(Kit.WHITE, 14, 3, 6)
		var row := Kit.hbox(8)
		row.add_child(Kit.thumb("box" if w == Transfer.GOODS else product_model(w), 48))
		var l := Kit.text("%s: %d" % [Transfer.what_name(ptype(), w), have], 20, Kit.NAVY)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(l)
		var lot: int = mini(have, int(Transfer.cfg()["lot"]))
		var top: int = maxi(1, Transfer.max_units(company, f, g, w))
		for q: int in ([lot, top] if top > lot else [lot]):
			var qb := Kit.button("%d uds\n%s" % [q, fmt(Transfer.cost(q))], Kit.GREEN, 16, 118, 58)
			qb.name = "Send_%d_%s" % [w, "lot" if q == lot else "max"]
			var why: String = Transfer.block(company, f, g, w, q)
			qb.disabled = why != ""
			qb.tooltip_text = why
			qb.pressed.connect(func() -> void:
				var r: Dictionary = Transfer.send(company, uid, int(dest["uid"]), w, q)
				toast("Camión en camino: llega en %d s · %d monedas" % [int(r["eta"]), int(r["cost"])] if bool(r["ok"]) else str(r["reason"]))
				open_transfer(int(dest["uid"])))
			row.add_child(qb)
		pn.add_child(row)
		col.add_child(pn)
		var bw: String = Transfer.block(company, f, g, w, lot)
		if bw != "":
			col.add_child(Kit.text(bw, 15, Color("a4552a")))
	if not some:
		col.add_child(Kit.text("Ahora no hay mercancía revisada ni productos que mover", 19, Kit.NAVY))


func _buy() -> void:
	var r: Dictionary = company.buy_lot(f)
	Kit.close_modals(ui)
	if r["ok"]:
		toast("Camión en camino con %d cajas: llega en %d s · %d monedas" % [r["boxes"], int(r["eta"]), r["cost"]])
	else:
		toast(r["reason"])


func open_agency(s: String, i: int) -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Agencia de empleo")
	col.add_child(Kit.text("Puesto %d de %s" % [i + 1, Company.SECTION_NAMES[s]], 22, Color("5a648c")))
	var cands: Array[Dictionary] = company.candidates(3, s)
	for n: int in cands.size():
		var c: Dictionary = cands[n]
		var p := Kit.panel(Kit.WHITE, 16, 4, 10)
		var row := Kit.hbox(10)
		row.add_child(Kit.thumb("person_%d" % int(c["look"]), 92))
		var info := Kit.vbox(2)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nm := Kit.text(str(c["name"]), 24, Kit.NAVY)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		info.add_child(nm)
		var sd: Dictionary = Staff.spec_of(c)
		var sl := Kit.text("★ %s: %s" % [sd["name"], str(sd["text"])], 18, Color("8b3fd1"))
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.custom_minimum_size = Vector2(330, 0)
		info.add_child(sl)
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


## Los pedidos de esta fábrica se ven en la pestaña PEDIDOS.
func open_orders() -> void:
	app.show_orders(uid)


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


func open_upgrade() -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Mejorar fábrica")
	var lv: int = company.factory_level(f)
	col.add_child(Kit.text("Nivel %d · %s" % [lv, Perks.level_name(f)], 26, Kit.NAVY))
	if Plant.building(f):
		col.add_child(Kit.text("Obra en marcha: nivel %d en %s" % [lv + 1, Plant.clock(Plant.build_left(company, f))], 22, Color("c25b00")))
		col.add_child(Kit.text("Mientras dura la obra la fábrica trabaja al 50 %.", 18, Color("5a648c")))
		var row0 := Kit.hbox(12)
		var sp := Kit.button("ACELERAR · %d 💎" % Plant.speedup_gems(company, f), Color("8b3fd1"), 22, 300, 70)
		sp.name = "SpeedUp"
		sp.disabled = company.gems < Plant.speedup_gems(company, f)
		sp.pressed.connect(func() -> void:
			Plant.speedup(company, f)
			Sfx.play("build")
			app.show_factory(uid))
		row0.add_child(sp)
		col.add_child(row0)
		return
	if lv >= Plant.MAX_LEVEL:
		col.add_child(Kit.text("Nivel máximo: fábrica automatizada", 22, Kit.NAVY))
		return
	var next: int = lv + 1
	var nx: Dictionary = Perks.level_def(str(f["type"]), next)
	var gains: Array[String] = ["%s: %s" % [nx["name"], str(nx["adds"]).to_lower()], str(nx["text"]), "Las secciones podrán subir a nivel %d" % next, "Un pedido más a la vez"]
	if next == Plant.MAX_LEVEL:
		gains.append("Automatización: cada sección a nivel 10 lleva un robot (necesita electricidad y equipo de mantenimiento, y menos personal)")
	var fresh: Array[int] = Perks.new_kinds(ptype(), next)
	if not fresh.is_empty():
		var pr := Kit.hbox(14)
		pr.name = "NewProducts"
		for k: int in fresh:
			pr.add_child(Kit.thumb(product_model(k), 84))
			pr.add_child(Kit.text("Nuevo:\n%s" % Catalog.product(k, ptype())["name"], 18, Color("c25b00")))
		col.add_child(pr)
	var secs: float = Plant.build_seconds(company, f)
	gains.append("Obra: %s" % ("al momento" if secs <= 0.0 else Plant.clock(secs)))
	for g: String in gains:
		var l := Kit.text("• " + g, 19, Kit.NAVY)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(600, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(l)
	col.add_child(Kit.text("Requisitos", 22, Color("5a648c")))
	for r: Dictionary in Plant.factory_reqs(company, f):
		var rl := Kit.text(("✔ " if bool(r["ok"]) else "✖ ") + str(r["text"]), 19, Color("1f8f4e") if bool(r["ok"]) else Kit.RED)
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rl.custom_minimum_size = Vector2(600, 0)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(rl)
	var row := Kit.hbox(12)
	var cost: int = Plant.factory_cost(company, f)
	var up := Kit.button("MEJORAR · %s" % fmt(cost), Kit.GREEN, 24, 300, 70)
	up.name = "DoUpgrade"
	up.disabled = Plant.factory_block(company, f) != ""
	up.pressed.connect(func() -> void:
		company.upgrade(f)
		Sfx.play("build")
		Sfx.vibrate(40)
		app.show_factory(uid))
	row.add_child(up)
	col.add_child(row)


## Nivel de la sección, desgaste, mantenimiento y avería (dentro de la ventana de la sección).
func _section_extras(col: VBoxContainer, s: String) -> void:
	var lvs: int = Plant.section_level(f, s)
	var box := Kit.panel(Color("eef3fb"), 14, 3, 8)
	var v := Kit.vbox(6)
	var r1 := Kit.hbox(10)
	var bonus: int = int(round((Plant.speed_mult(f, s) - 1.0) * 100.0)) if not Plant.building(f) and Plant.fault_in(f, s).is_empty() else int(round(float(Plant.cfg()["section_speed_bonus"]) * (lvs - 1) * 100.0))
	var lt := Kit.text("Nivel %d/%d%s · velocidad +%d %%" % [lvs, Plant.MAX_LEVEL, " · ROBOT" if Plant.automated(f, s) else "", bonus], 19, Kit.NAVY)
	lt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	r1.add_child(lt)
	var why: String = Plant.section_block(company, f, s)
	var cost: int = Plant.section_cost(company, f, s)
	if cost >= 0:
		var su := Kit.button("SUBIR · %s" % fmt(cost), Kit.GREEN, 16, 170, 50)
		su.name = "SectionUp"
		su.disabled = why != ""
		su.pressed.connect(func() -> void:
			if Plant.upgrade_section(company, f, s):
				Sfx.play("build")
			open_section(s))
		r1.add_child(su)
	v.add_child(r1)
	if why != "" and cost >= 0:
		var wl := Kit.text(why, 16, Color("8d6a2b"))
		wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(wl)
	if lvs == Plant.MAX_LEVEL - 1 and cost >= 0:
		var auto := Kit.text("En el nivel 10 la sección se automatiza: un robot trabaja solo, gasta %.0f monedas/min de luz y queda 1 puesto de persona." % float(Plant.cfg()["robot"]["power_per_min"]), 15, Color("5a648c"))
		auto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		auto.custom_minimum_size = Vector2(580, 0)
		v.add_child(auto)
	if Plant.faults_on(company):
		var r2 := Kit.hbox(10)
		var wv: float = Plant.wear(f, s)
		var wl2 := Kit.text("Desgaste", 17, Kit.NAVY)
		r2.add_child(wl2)
		var bar := Bar.new(230, 14, Kit.RED if wv >= 80.0 else (Kit.ORANGE if wv >= 50.0 else Kit.GREEN))
		bar.value = wv / 100.0
		r2.add_child(bar)
		r2.add_child(Kit.text("%d %%" % int(wv), 16, Kit.NAVY))
		var mb := Kit.button("REVISIÓN · %s" % fmt(Plant.maintenance_cost(company, f, s)), Color("ff8c1f"), 15, 170, 46)
		mb.name = "Maintain"
		mb.disabled = wv <= 0.0 or company.coins < Plant.maintenance_cost(company, f, s)
		mb.pressed.connect(func() -> void:
			if Plant.maintain(company, f, s):
				Sfx.play("repaired")
			open_section(s))
		r2.add_child(mb)
		v.add_child(r2)
	box.add_child(v)
	col.add_child(box)
	var fault: Dictionary = Plant.fault_in(f, s)
	if fault.is_empty():
		return
	var fp := Kit.panel(Color("ffe3e3"), 14, 3, 8, Kit.RED, 3)
	var fv := Kit.vbox(6)
	var fd: Dictionary = Plant.cfg()["faults"][str(fault["type"])]
	fv.add_child(Kit.text("⚠ Avería %s: %s" % [fault["type"], fd["what"]], 21, Kit.RED))
	fv.add_child(Kit.text("La sección va al 50 %" if str(fault["type"]) == "leve" else "La sección está parada", 17, Kit.NAVY))
	var fr := Kit.hbox(10)
	var tu: float = float(fault.get("tech_until", 0.0))
	if tu > 0.0:
		fr.add_child(Kit.text("El técnico termina en %s" % Plant.clock(tu - company.now()), 18, Kit.NAVY))
	else:
		var rp := Kit.button("REPARAR (MINIJUEGO)", Kit.GREEN, 17, 250, 56)
		rp.name = "Repair"
		rp.pressed.connect(open_repair)
		fr.add_child(rp)
		var tc := Kit.button("TÉCNICO · %s" % fmt(Plant.repair_cost(company, f)), Kit.BLUE, 16, 220, 56)
		tc.name = "Tech"
		tc.disabled = company.coins < Plant.repair_cost(company, f)
		tc.pressed.connect(func() -> void:
			Plant.call_technician(company, f)
			open_section(s))
		fr.add_child(tc)
	fv.add_child(fr)
	fp.add_child(fv)
	col.add_child(fp)


## Patio: instalaciones propias de la actividad de esta fábrica (se ven en el mapa).
func open_yard() -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Patio de la fábrica")
	var intro := Kit.text("Cada fábrica monta en su parcela lo que necesita su actividad. Almacén: %d de %d unidades." % [Perks.stored(company, f), Perks.storage(f)], 18, Color("5a648c"))
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size = Vector2(600, 0)
	col.add_child(intro)
	for a: Dictionary in Perks.annexes(ptype()):
		var id: String = str(a["id"])
		var al: int = Perks.annex_level(f, id)
		var why: String = Perks.annex_block(company, f, id)
		var p := Kit.panel(Kit.WHITE if al > 0 else Color("f1f3f8"), 16, 4, 10, Kit.GREEN if al > 0 else Color("d0d7e6"), 3)
		var row := Kit.hbox(10)
		var v := Kit.vbox(2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for ln: Array in [["%s%s" % [a["name"], " · Nv %d/%d" % [al, Perks.annex_max()] if al > 0 else ""], 22, Kit.NAVY], [str(a["text"]), 17, Color("1f8f4e")], [str(a["desc"]), 15, Color("5a648c")], [why, 15, Color("a4552a")]]:
			if str(ln[0]) == "":
				continue
			var l := Kit.text(str(ln[0]), int(ln[1]), ln[2])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(410, 0)
			v.add_child(l)
		row.add_child(v)
		var cost: int = Perks.annex_cost(company, f, id)
		var ab := Kit.button("MÁX." if cost < 0 else "%s\n%s" % ["MONTAR" if al == 0 else "SUBIR", fmt(cost)], Kit.GREEN, 18, 150, 76)
		ab.name = "Annex_" + id
		ab.disabled = why != ""
		ab.pressed.connect(func() -> void:
			if Perks.build_annex(company, f, id):
				Sfx.play("build")
				Sfx.vibrate(40)
			open_yard())
		row.add_child(ab)
		p.add_child(row)
		col.add_child(p)


## Equipo de mantenimiento (mecánico) y gastos de robots.
func open_crew() -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Equipo de mantenimiento")
	var mc: Dictionary = Plant.cfg()["mechanic"]
	var info := Kit.text("Revisa las máquinas, gasta menos desgaste y repara solo las averías (leves en %d s, el resto en el doble). Imprescindible con robots: sin él se estropean el doble." % int(mc["auto_repair_seconds"]), 18, Color("5a648c"))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(600, 0)
	col.add_child(info)
	var m: Dictionary = f["mechanic"]
	var row := Kit.hbox(10)
	if m.is_empty():
		row.add_child(Kit.thumb("worker_tablet", 56))
		var l := Kit.text("Sin mecánico · sueldo %.0f monedas/min" % float(mc["salary"]), 19, Kit.NAVY)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var h := Kit.button("CONTRATAR\n%d" % int(mc["hire"]), Kit.GREEN, 17, 150, 70)
		h.name = "HireMechanic"
		h.disabled = company.coins < int(mc["hire"])
		h.pressed.connect(func() -> void:
			var names: Array = Catalog.data()["worker"]["names"]
			Plant.hire_mechanic(company, f, str(names[randi() % names.size()]))
			open_crew())
		row.add_child(h)
	else:
		row.add_child(Kit.thumb("worker_tablet", 56))
		var l2 := Kit.text("%s · mecánico · %.0f monedas/min" % [m["name"], float(m["salary"])], 19, Kit.NAVY)
		l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l2)
		var fb := Kit.button("DESPEDIR", Kit.RED, 16, 130, 50)
		fb.name = "FireMechanic"
		fb.pressed.connect(func() -> void:
			Plant.fire_mechanic(company, f)
			open_crew())
		row.add_child(fb)
	col.add_child(row)
	var rb: int = Plant.robots(f)
	col.add_child(Kit.text("Robots: %d · electricidad %.0f monedas/min" % [rb, rb * float(Plant.cfg()["robot"]["power_per_min"])], 19, Kit.NAVY))
	if not Plant.faults_on(company):
		col.add_child(Kit.text("Las averías empiezan en el nivel %d de empresa." % int(Plant.cfg()["wear"]["min_player_level"]), 17, Color("5a648c")))


func open_repair() -> void:
	Kit.close_modals(ui)
	var g := RepairGame.new()
	g.kind = str(f["fault"].get("type", "leve")) if not (f["fault"] as Dictionary).is_empty() else "leve"
	g.done.connect(func(ok: bool) -> void:
		if ok:
			var s: String = str(f["fault"]["section"])
			Plant.repair(company, f)
			Sfx.play("repaired")
			toast("¡Reparado! %s vuelve a funcionar" % Company.SECTION_NAMES[s])
		else:
			toast("No ha salido: inténtalo otra vez o llama al técnico")
		refresh())
	ui.add_child(g)
