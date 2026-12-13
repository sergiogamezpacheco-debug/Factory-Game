class_name MapScreen
extends Screen
## Mapa abierto: cámara libre (arrastrar y pellizcar), catálogo y colocación de edificios.

const STATUS_TEXT: Dictionary = {
	"ok": "Se puede colocar aquí: tiene acceso por carretera",
	"ok_camino": "Se construirá la carretera hasta la principal",
	"dinero_camino": "Sin monedas para la carretera: se construirá sin acceso",
	"sin_carretera": "Sin camino posible a la carretera: los camiones no llegarán",
	"ocupado": "Ocupado",
	"fuera": "Fuera de tu terreno",
	"nivel": "Necesitas más nivel",
	"dinero": "No tienes monedas suficientes",
	"limite": "Has llegado al máximo de fábricas de tu nivel",
	"agua": "No se puede construir en el agua",
	"orilla": "El puerto tiene que tocar el agua con un lado largo (usa GIRAR)",
	"un_puerto": "Solo puedes tener un puerto",
}

var open_catalog_on_start: bool = false
var world: Node3D
var buildings_node: Node3D
var rig: OrthoRig
var cam_target: Vector3:
	get:
		return rig.target
	set(v):
		rig.target = v
var zoom: float:
	get:
		return rig.zoom
	set(v):
		rig.zoom = v
# Colocación
var placing: String = ""
var ghost: Node3D
var ghost_plate: MeshInstance3D
var ghost_path: Node3D
var ghost_cell := Vector2i.ZERO
var ghost_rot: int = 0
var _drag_ghost: bool = false
var place_bar: Control
var status_l: Label
var confirm_b: Button
var catalog_b: Button
var hint: Control
var _setup_supplier: String = ""
var waves: Array[Node3D] = []
var sailboat: Node3D
var _t: float = 0.0


func title() -> String:
	return "POLÍGONO"


func cell_size() -> float:
	return float(Catalog.data()["map"]["cell"])


func half() -> float:
	return company.map_size() * cell_size() / 2.0


func cell_to_world(c: Vector2) -> Vector3:
	return Vector3(c.x * cell_size() - half(), 0, c.y * cell_size() - half())


func world_to_cell(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x + half()) / cell_size()), floori((p.z + half()) / cell_size()))


func rect_center(r: Rect2i) -> Vector3:
	return cell_to_world(Vector2(r.position) + Vector2(r.size) / 2.0)


func build() -> void:
	Kit.world(self, Color("a8dcff"), Color("e3ecff"), Vector3(-55, -50, 0))
	world = Node3D.new()
	add_child(world)
	var m: float = company.map_size() * cell_size()
	Build.slab(world, Vector3(m + 40, 0.3, m + 40), Vector3(0, -0.32, 0), Color("3f7f35"))
	var o: Rect2i = company.open_rect()
	Build.slab(world, Vector3(o.size.x * cell_size(), 0.06, o.size.y * cell_size()), rect_center(o) + Vector3(0, -0.04, 0), Color("8fd46f"))
	for gx: int in range(o.position.x, o.end.x):
		Build.slab(world, Vector3(0.05, 0.01, o.size.y * cell_size()), cell_to_world(Vector2(gx, o.position.y + o.size.y / 2.0)) + Vector3(0, 0.02, 0), Color("a3dd85"))
	for gz: int in range(o.position.y, o.end.y):
		Build.slab(world, Vector3(o.size.x * cell_size(), 0.01, 0.05), cell_to_world(Vector2(o.position.x + o.size.x / 2.0, gz)) + Vector3(0, 0.02, 0), Color("a3dd85"))
	_water(m)
	for z: Dictionary in ([] if company.unlock_all else Catalog.data()["map"]["locked"]):
		var r: Array = z["rect"]
		var rect := Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3]))
		var c: Vector3 = rect_center(rect)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(r[0]) * 100 + int(r[1])
		for i: int in int(rect.get_area() / 14.0):
			var cc := Vector2(rect.position) + Vector2(rng.randf() * rect.size.x, rng.randf() * rect.size.y)
			if rect.grow(-1).has_point(Vector2i(cc)) and absi(int(cc.y) - company.road_row()) > 1 and not _near_water(Vector2i(cc)):
				Kit.m3("tree" if rng.randf() < 0.7 else "bush", world, cell_to_world(cc), rng.randf_range(1.0, 1.6), rng.randf() * TAU)
		var lbl := Kit.label3(world, "%s\nNivel %d" % [z["name"], int(z["level"])], c + Vector3(0, 3.0, 0), 160, Color("fff3c4"))
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# Valla de la zona abierta
	var a: Vector3 = cell_to_world(Vector2(o.position))
	var b: Vector3 = cell_to_world(Vector2(o.end))
	for x: float in range(int(a.x), int(b.x) + 1, 2):
		for zz: float in [a.z, b.z]:
			Build.slab(world, Vector3(0.12, 0.7, 0.12), Vector3(x, 0, zz), Color("f6ead2"))
	for zz: float in range(int(a.z), int(b.z) + 1, 2):
		for x: float in [a.x, b.x]:
			Build.slab(world, Vector3(0.12, 0.7, 0.12), Vector3(x, 0, zz), Color("f6ead2"))
	# Carretera principal
	var row: int = company.road_row()
	Build.slab(world, Vector3(m + 40, 0.06, cell_size()), cell_to_world(Vector2(company.map_size() / 2.0, row + 0.5)) + Vector3(0, -0.02, 0), Color("6b7186"))
	for x: int in range(-30, int(m / 2.0) + 30, 4):
		Build.slab(world, Vector3(1.6, 0.03, 0.18), Vector3(x, 0.04, cell_to_world(Vector2(0, row + 0.5)).z), Color("ffffff"))
	Kit.m3("truck", world, cell_to_world(Vector2(8, row + 0.5)), 1.0, 0.0)
	buildings_node = Node3D.new()
	world.add_child(buildings_node)
	rig = OrthoRig.new(self, rect_center(Rect2i(o.position.x, row - 6, o.size.x, 10)), 34.0)
	cam = rig.cam
	rig.zmin = 16.0
	rig.bounds = Rect2(-half(), -half(), half() * 2.0, half() * 2.0)
	rig.on_tap = _tap
	rig.press_hook = func(p: Vector2) -> bool:
		_drag_ghost = placing != "" and ghost != null and p.distance_to(sp(ghost.position + Vector3(0, 1, 0))) < 120.0
		return _drag_ghost
	rig.drag_hook = func(p: Vector2) -> void: _move_ghost(world_to_cell(ground_point(p)) - _ghost_half())
	rig.apply()
	top_bar()
	var t: float = company.now()
	var chip := Kit.panel(Color("d9480f"), 16, 3, 6)
	chip.add_child(Kit.text("%s · Alim. ×%.1f · Golos. ×%.1f · Jugu. ×%.1f" % [Seasons.name_at(t), Seasons.multiplier("food", t), Seasons.multiplier("candy", t), Seasons.multiplier("toys", t)], 18, Kit.WHITE, 5))
	Kit.place(ui, chip, Vector2(14, 120))
	catalog_b = Kit.button("CATÁLOGO", Kit.ORANGE, 30, 260, 88)
	catalog_b.name = "Catalog"
	catalog_b.pressed.connect(open_catalog)
	Kit.place(ui, catalog_b, Vector2(440, screen_h() - 220))
	_build_place_bar()
	nav(0)
	if open_catalog_on_start:
		open_catalog.call_deferred()


var _signature: String = "-"


func refresh() -> void:
	super.refresh()
	if buildings_node == null:
		return
	var sig: String = ""
	for bd: Dictionary in company.buildings:
		sig += "%d:%s:%d;" % [int(bd["uid"]), str(bd["cell"]), int(bd["rot"])]
	sig += str(company.has_factory()) + placing
	if not company.port().is_empty():
		sig += str(company.port()["port"]["state"]) + str(company.port()["port"]["boat"])
	if sig == _signature:
		return
	_signature = sig
	for c: Node in buildings_node.get_children():
		buildings_node.remove_child(c)
		c.queue_free()
	var roads: Dictionary = company.connected_roads()
	boat_node = null
	for bd: Dictionary in company.buildings:
		var id: String = str(bd["kind"])
		var r: Rect2i = company.footprint(id, bd["cell"], int(bd["rot"]))
		var s: Array = Catalog.item(id)["size"]
		var model_id: String = "puente" if id == "carretera" and company.is_water(bd["cell"]) else id
		var n: Node3D = Build.building(buildings_node, model_id, float(s[0]) * cell_size(), float(s[1]) * cell_size())
		n.position = rect_center(r)
		n.rotation.y = -int(bd["rot"]) * PI / 2.0
		if bd.has("quay"):
			n.rotation.y = face(bd["quay"])
			_draw_boat(bd, n)
		if bd.has("factory") and not company.touches_road(r, roads):
			var warn := Kit.label3(n, "¡Sin carretera!", Vector3(0, 4.5, 0), 90, Color("ff6b6b"))
			warn.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	if hint != null:
		hint.queue_free()
		hint = null
	if not company.has_factory() and placing == "":
		hint = Kit.panel(Kit.WHITE, 20, 5, 12)
		var t := Kit.text("Tu terreno está vacío. Abre el CATÁLOGO y coloca tu primera fábrica junto a la carretera.", 22, Kit.NAVY)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(600, 0)
		hint.add_child(t)
		Kit.place(ui, hint, Vector2(40, 172))


## Río, desembocadura y mar, con playa, oleaje, boyas, faro y un velero.
func _water(m: float) -> void:
	var rects: Array = Catalog.data()["map"].get("water", [])
	for r: Array in rects:
		var rect := Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3]))
		if rect.size.x >= 8:
			Build.slab(world, Vector3((rect.size.x + 1.2) * cell_size(), 0.07, (rect.size.y + 1.2) * cell_size()), rect_center(rect) + Vector3(0, -0.045, 0), Color("f2dc9b"))
	for r: Array in rects:
		var rect := Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3]))
		var wm := Build.slab(world, Vector3(rect.size.x * cell_size(), 0.08, rect.size.y * cell_size()), rect_center(rect) + Vector3(0, -0.02, 0), Color("2b7fd6"))
		wm.name = "Water"
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var cells: Array = company.water().keys()
	for i: int in 70:
		var c: Vector2i = cells[rng.randi_range(0, cells.size() - 1)]
		var wv := Kit.box3(world, Vector3(rng.randf_range(0.6, 1.4), 0.03, 0.12), cell_to_world(Vector2(c) + Vector2(rng.randf(), rng.randf())) + Vector3(0, 0.08, 0), Color(1, 1, 1, 0.75), true)
		wv.set_meta("base", wv.position)
		wv.set_meta("ph", rng.randf() * TAU)
		waves.append(wv)
	for c: Vector2i in [Vector2i(34, 17), Vector2i(36, 19), Vector2i(31, 10)]:
		Kit.m3("buoy", world, cell_to_world(Vector2(c) + Vector2(0.5, 0.5)), 0.9)
	Kit.m3("lighthouse", world, cell_to_world(Vector2(38.5, 23.0)), 1.1)
	sailboat = Kit.m3("sailboat", world, cell_to_world(Vector2(43, 8)), 1.6)


func _near_water(c: Vector2i) -> bool:
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if company.is_water(c + Vector2i(dx, dy)):
				return true
	return false


func _process(delta: float) -> void:
	_t += delta
	for wv: Node3D in waves:
		var ph: float = float(wv.get_meta("ph"))
		wv.position = (wv.get_meta("base") as Vector3) + Vector3(sin(_t * 0.8 + ph) * 0.4, 0, 0)
		wv.scale.x = 0.6 + 0.4 * absf(sin(_t * 0.6 + ph))
	if sailboat != null:
		var a: float = _t * 0.05
		sailboat.position = cell_to_world(Vector2(43.0 + sin(a) * 3.0, 10.0 + cos(a) * 7.0))
		sailboat.rotation.y = -a + PI / 2.0
	if boat_node != null:
		boat_node.position.y = sin(_t * 1.5) * 0.06


var boat_node: Node3D


## Rotación de un modelo para que su -z mire hacia `side` (lado de la cuadrícula).
static func face(side: Vector2i) -> float:
	return atan2(-float(side.x), -float(side.y))


func _draw_boat(b: Dictionary, n: Node3D) -> void:
	var p: Dictionary = b["port"]
	var bd: Dictionary = Harbor.boat(b)
	if bd.is_empty() or not str(p["state"]) in ["esperando", "amarrado"]:
		return
	var quay: Vector2i = b["quay"]
	var dirw := Vector3(quay.x, 0, quay.y)
	var depth: float = 3.0 * cell_size()
	var off: float = depth / 2.0 + (1.6 if str(p["state"]) == "amarrado" else 5.0)
	boat_node = Kit.m3(str(bd["model"]), buildings_node, n.position + dirw * off + Vector3(0, -0.15, 0), 1.0, face(quay) + PI / 2.0)


# ---------------------------------------------------------------- cámara
func _update_camera() -> void:
	rig.apply()


func ground_point(p: Vector2) -> Vector3:
	return rig.ground(p)


func _unhandled_input(e: InputEvent) -> void:
	rig.input(e)


func _tap(p: Vector2) -> void:
	var cell: Vector2i = world_to_cell(ground_point(p))
	if placing != "":
		if placing == "carretera" and ghost != null and cell == ghost_cell:
			_confirm()
		else:
			_move_ghost(cell - _ghost_half())
		return
	var occ: Dictionary = company.occupied()
	if occ.has(cell) and int(occ[cell]) > 0:
		_open_building(company.factory_by_uid(int(occ[cell])))


# ---------------------------------------------------------------- catálogo
func open_catalog(tab: String = "fabricas") -> void:
	if placing != "":
		_cancel()
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Catálogo")
	var tabs := Kit.hbox(8)
	for tdef: Array in [["fabricas", "Fábricas"], ["infra", "Infraestructura"], ["deco", "Decoración"]]:
		var tb := Kit.button(tdef[1], Kit.BLUE if tdef[0] == tab else Color("8d98b8"), 20, 190, 56)
		tb.name = "Tab_" + str(tdef[0])
		var tid: String = tdef[0]
		tb.pressed.connect(func() -> void: open_catalog(tid))
		tabs.add_child(tb)
	col.add_child(tabs)
	col.add_child(Kit.text("Fábricas: %d de %d permitidas en tu nivel" % [company.factories().size(), company.max_factories()], 18, Color("5a648c")))
	var list := Kit.vbox(10)
	var items: Array = []
	if tab == "fabricas":
		items = Catalog.data()["factory_types"]
	else:
		for it: Dictionary in Catalog.data()["infra"]:
			if str(it["cat"]) == tab:
				items.append(it)
	for it: Dictionary in items:
		list.add_child(_catalog_card(it))
	col.add_child(Kit.scroll(list, minf(820.0, screen_h() - 420.0)))
	var r := Kit.hbox(0)
	r.add_child(_close_button())
	col.add_child(r)


func _catalog_card(it: Dictionary) -> Control:
	var id: String = str(it["id"])
	var ok_level: bool = company.unlocked(id)
	var p := Kit.panel(Kit.WHITE if ok_level else Color("e3e7f0"), 18, 4, 12)
	var outer := Kit.hbox(10)
	outer.alignment = BoxContainer.ALIGNMENT_BEGIN
	var s: Array = it["size"]
	var pic := picture(id, 150)
	if not ok_level:
		pic.modulate = Color(0.55, 0.55, 0.6)
	outer.add_child(pic)
	var col := Kit.vbox(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_child(col)
	var head := Kit.hbox(10)
	var name_l := Kit.text(str(it["name"]), 26, Kit.NAVY)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(name_l)
	head.add_child(Kit.text("%d×%d" % [int(s[0]), int(s[1])], 18, Color("5a648c")))
	col.add_child(head)
	var d := Kit.text(str(it.get("desc", "")), 18, Color("5a648c"))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(400, 0)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(d)
	if it.has("attrs"):
		var attrs: Dictionary = it["attrs"]
		for k: String in attrs:
			col.add_child(Kit.attr(k, float(attrs[k]), {"Rotación": Kit.BLUE, "Velocidad": Kit.GREEN, "Demanda": Color("ffbe1f"), "Margen": Kit.RED}[k], "", 110, 200, 0))
		var group: String = str(it["season"])
		col.add_child(Kit.text("Temporada actual: %s · demanda ×%.1f" % [Seasons.name_at(company.now()), Seasons.multiplier(group, company.now())], 18, Color("d9480f")))
	var row := Kit.hbox(10)
	if Catalog.is_factory(id) and not Catalog.playable(id):
		row.add_child(Kit.icon("lock", 34))
		row.add_child(Kit.text("Próximamente" if company.unlock_all else "Nivel %d · próximamente" % int(it["level"]), 22, Kit.NAVY))
	elif ok_level:
		var b := Kit.button("COLOCAR · %s" % fmt(int(it["cost"])), Kit.GREEN, 22, 280, 64)
		b.name = "Place_" + id
		b.disabled = company.coins < int(it["cost"]) or (Catalog.is_factory(id) and company.factories().size() >= company.max_factories())
		b.pressed.connect(func() -> void: start_placing(id))
		row.add_child(b)
	else:
		row.add_child(Kit.icon("lock", 34))
		row.add_child(Kit.text("Nivel %d" % int(it["level"]), 22, Kit.NAVY))
	col.add_child(row)
	p.add_child(outer)
	return p


## Dibujo del edificio (el mismo que se ve en el mapa).
func picture(id: String, px: float) -> TextureRect:
	var tex: Texture2D = Kit.icon_texture("b_" + id)
	if tex != null:
		return Kit._icon_rect(px, tex)
	var c: float = cell_size()
	return Kit.thumb_build(func(root: Node3D) -> void: Build.picture_scene(root, id, c), px, -0.7, 34.0)


# ---------------------------------------------------------------- colocación
func _build_place_bar() -> void:
	place_bar = Kit.vbox(8)
	var st := Kit.panel(Kit.WHITE, 16, 4, 8)
	status_l = Kit.text("", 22, Kit.NAVY)
	status_l.custom_minimum_size = Vector2(640, 0)
	status_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	st.add_child(status_l)
	place_bar.add_child(st)
	var row := Kit.hbox(14)
	var rot := Kit.button("GIRAR", Kit.BLUE, 24, 180, 80)
	rot.name = "Rotate"
	rot.pressed.connect(func() -> void:
		ghost_rot = (ghost_rot + 1) % 4
		_rebuild_ghost())
	row.add_child(rot)
	confirm_b = Kit.button("✔ CONSTRUIR", Kit.GREEN, 24, 240, 80)
	confirm_b.name = "Confirm"
	confirm_b.pressed.connect(_confirm)
	row.add_child(confirm_b)
	var cancel := Kit.button("✖", Kit.RED, 30, 100, 80)
	cancel.name = "Cancel"
	cancel.pressed.connect(_cancel)
	row.add_child(cancel)
	place_bar.add_child(row)
	Kit.place(ui, place_bar, Vector2(40, screen_h() - 320))
	place_bar.visible = false


func start_placing(id: String) -> void:
	Kit.close_modals(ui)
	placing = id
	ghost_rot = 0
	var c: Vector2i = world_to_cell(cam_target)
	ghost_cell = c - _ghost_half()
	_rebuild_ghost()
	place_bar.visible = true
	catalog_b.visible = false
	if hint != null:
		hint.visible = false
	confirm_b.text = "✔ COLOCAR" if id == "carretera" else "✔ CONSTRUIR"


func _ghost_half() -> Vector2i:
	if placing == "":
		return Vector2i.ZERO
	var r: Rect2i = company.footprint(placing, Vector2i.ZERO, ghost_rot)
	return r.size / 2


func _rebuild_ghost() -> void:
	if ghost != null:
		ghost.queue_free()
	var s: Array = Catalog.item(placing)["size"]
	ghost = Build.building(world, placing, float(s[0]) * cell_size(), float(s[1]) * cell_size())
	ghost.rotation.y = -ghost_rot * PI / 2.0
	ghost_plate = Kit.box3(ghost, Vector3(float(s[0]) * cell_size(), 0.1, float(s[1]) * cell_size()), Vector3(0, 0.08, 0), Color.WHITE, true)
	_move_ghost(ghost_cell)


func _move_ghost(cell: Vector2i) -> void:
	ghost_cell = cell
	var r: Rect2i = company.footprint(placing, cell, ghost_rot)
	ghost.position = rect_center(r)
	var info: Dictionary = company.placement_info(placing, cell, ghost_rot)
	var st: String = str(info["status"])
	if placing == "puerto":
		ghost.rotation.y = face(info["quay"]) if info.has("quay") else -ghost_rot * PI / 2.0
	var col: Color = Color(0.2, 1.0, 0.3, 0.5) if st in ["ok", "ok_camino"] else (Color(1.0, 0.85, 0.1, 0.55) if Company.can_place(st) else Color(1.0, 0.2, 0.2, 0.55))
	Build.tint(ghost, col)
	_show_path(info["path"] if st == "ok_camino" else [])
	var extra: String = ""
	if st == "ok_camino":
		extra = " (%d tramos)" % (info["path"] as Array).size()
	status_l.text = "%s%s · %s monedas" % [STATUS_TEXT.get(st, st), extra, fmt(int(info["cost"]))]
	confirm_b.disabled = not Company.can_place(st)


## Vista previa del tramo de carretera que se construirá con el edificio.
func _show_path(path: Array) -> void:
	if ghost_path != null:
		ghost_path.queue_free()
		ghost_path = null
	if path.is_empty():
		return
	ghost_path = Node3D.new()
	world.add_child(ghost_path)
	for c: Vector2i in path:
		var tile := Kit.box3(ghost_path, Vector3(cell_size() * 0.96, 0.08, cell_size() * 0.96), cell_to_world(Vector2(c) + Vector2(0.5, 0.5)) + Vector3(0, 0.05, 0), Color(0.35, 0.37, 0.45, 0.75), true)
		tile.name = "PathTile"
		var line := Kit.box3(ghost_path, Vector3(0.5, 0.02, 0.12), cell_to_world(Vector2(c) + Vector2(0.5, 0.5)) + Vector3(0, 0.1, 0), Color(1, 1, 1, 0.8), true)
		line.name = "PathLine"


func _cancel() -> void:
	placing = ""
	_show_path([])
	if ghost != null:
		ghost.queue_free()
		ghost = null
	place_bar.visible = false
	catalog_b.visible = true
	refresh()


func _confirm() -> void:
	if placing == "":
		return
	var st: String = company.placement(placing, ghost_cell, ghost_rot)
	if not Company.can_place(st):
		toast(STATUS_TEXT.get(st, st))
		return
	if Catalog.is_factory(placing):
		_pick_supplier()
		return
	company.place(placing, ghost_cell, ghost_rot)
	if placing == "carretera":
		_move_ghost(ghost_cell + (Vector2i.RIGHT if ghost_rot % 2 == 0 else Vector2i.DOWN))
		refresh()
	else:
		_cancel()


func _pick_supplier() -> void:
	Kit.close_modals(ui)
	var t: Dictionary = Catalog.factory_type(placing)
	var col := Kit.modal(ui, "Paso 1 de 2 · Proveedor")
	col.add_child(Kit.text("Te venderá la mercancía de %s" % str(t["name"]).to_lower(), 20, Color("5a648c")))
	var list := Kit.vbox(12)
	for s: Dictionary in t["suppliers"]:
		var id: String = str(s["id"])
		list.add_child(supplier_card(s, false, func() -> void: _pick_logistics(id)))
	col.add_child(Kit.scroll(list, minf(860.0, screen_h() - 360.0)))


func _pick_logistics(sup: String) -> void:
	_setup_supplier = sup
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Paso 2 de 2 · Logística")
	col.add_child(Kit.text("Llevará tus pedidos a los clientes", 20, Color("5a648c")))
	var list := Kit.vbox(12)
	for l: Dictionary in Catalog.data()["logistics"]:
		var id: String = str(l["id"])
		list.add_child(logistics_card(l, false, func() -> void: _finish_build(id)))
	col.add_child(Kit.scroll(list, minf(860.0, screen_h() - 360.0)))


func _finish_build(logi: String) -> void:
	Kit.close_modals(ui)
	var b: Dictionary = company.place(placing, ghost_cell, ghost_rot, _setup_supplier, logi)
	_cancel()
	if b.is_empty():
		toast("No se pudo construir")
		return
	Game.save()
	cam_target = rect_center(company.footprint(str(b["kind"]), b["cell"], int(b["rot"])))
	zoom = 30.0
	_update_camera()
	toast("¡Fábrica construida! Tócala para entrar")


func _open_building(b: Dictionary) -> void:
	if b.is_empty():
		return
	Kit.close_modals(ui)
	var id: String = str(b["kind"])
	var it: Dictionary = Catalog.item(id)
	var col := Kit.modal(ui, str(it["name"]))
	var pr := Kit.hbox(0)
	pr.add_child(picture(id, 260))
	col.add_child(pr)
	var row := Kit.hbox(14)
	if b.has("port"):
		var bd: Dictionary = Harbor.boat(b)
		col.add_child(Kit.text("Puerto de nivel %d · %s" % [int(b["port"]["level"]), str(bd["name"]) if not bd.is_empty() else "sin barco"], 24, Kit.NAVY))
		var enter_p := Kit.button("ENTRAR", Kit.ORANGE, 28, 240, 76)
		enter_p.name = "Enter"
		enter_p.pressed.connect(func() -> void: app.show_port(int(b["uid"])))
		row.add_child(enter_p)
	elif b.has("factory"):
		var f: Dictionary = b["factory"]
		col.add_child(Kit.text("Fábrica de nivel %d" % company.factory_level(f), 24, Kit.NAVY))
		if not company.has_road_access(b):
			col.add_child(Kit.text("Sin acceso por carretera: los camiones no pueden entregar.", 20, Kit.RED))
			_connect_button(b, col)
		var enter := Kit.button("ENTRAR", Kit.ORANGE, 28, 240, 76)
		enter.name = "Enter"
		enter.pressed.connect(func() -> void: app.show_factory(int(b["uid"])))
		row.add_child(enter)
	else:
		var d := Kit.text(str(it.get("desc", "")), 22, Kit.NAVY)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(580, 0)
		col.add_child(d)
		if Company.needs_road(id) and not company.has_road_access(b):
			col.add_child(Kit.text("Sin acceso por carretera.", 20, Kit.RED))
			_connect_button(b, col)
		if id in ["carretera", "arbol", "seto"]:
			var rm := Kit.button("QUITAR", Kit.RED, 24, 200, 64)
			rm.name = "Remove"
			rm.pressed.connect(func() -> void:
				company.buildings.erase(b)
				company.changed.emit()
				Kit.close_modals(ui))
			row.add_child(rm)
	row.add_child(_close_button())
	col.add_child(row)


func _connect_button(b: Dictionary, col: VBoxContainer) -> void:
	var path: Array[Vector2i] = company.connect_path(b)
	if path.size() == 1 and path[0] == Vector2i(-1, -1):
		col.add_child(Kit.text("No hay camino libre hasta la carretera: quita algo o colócalas a mano.", 18, Kit.NAVY))
		return
	var cost: int = path.size() * company.road_cost()
	var cb := Kit.button("CONECTAR CARRETERA · %s" % fmt(cost), Kit.BLUE, 22, 0, 64)
	cb.name = "ConnectRoad"
	cb.disabled = company.coins < cost
	cb.pressed.connect(func() -> void:
		var n: int = company.connect_road(b)
		Kit.close_modals(ui)
		if n > 0:
			Game.save()
			toast("Carretera conectada: %d tramos" % n)
		else:
			toast("No se pudo conectar"))
	col.add_child(cb)
