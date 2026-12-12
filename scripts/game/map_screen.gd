class_name MapScreen
extends Screen
## Mapa abierto: cámara libre (arrastrar y pellizcar), catálogo y colocación de edificios.

const STATUS_TEXT: Dictionary = {
	"ok": "Se puede colocar aquí",
	"sin_carretera": "Sin acceso por carretera: los camiones no llegarán",
	"ocupado": "Ocupado",
	"fuera": "Fuera de tu terreno",
	"nivel": "Necesitas más nivel",
	"dinero": "No tienes monedas suficientes",
	"limite": "Has llegado al máximo de fábricas de tu nivel",
}

var open_catalog_on_start: bool = false
var world: Node3D
var buildings_node: Node3D
var cam_target := Vector3.ZERO
var zoom: float = 34.0
var yaw: float = deg_to_rad(45.0)
var pitch: float = deg_to_rad(52.0)
var touches: Dictionary = {}
var _moved: float = 0.0
var _pinch: float = 0.0
# Colocación
var placing: String = ""
var ghost: Node3D
var ghost_plate: MeshInstance3D
var ghost_cell := Vector2i.ZERO
var ghost_rot: int = 0
var _drag_ghost: bool = false
var place_bar: Control
var status_l: Label
var confirm_b: Button
var catalog_b: Button
var hint: Control
var _setup_supplier: String = ""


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
	for z: Dictionary in Catalog.data()["map"]["locked"]:
		var r: Array = z["rect"]
		var rect := Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3]))
		var c: Vector3 = rect_center(rect)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(r[0]) * 100 + int(r[1])
		for i: int in int(rect.get_area() / 14.0):
			var cc := Vector2(rect.position) + Vector2(rng.randf() * rect.size.x, rng.randf() * rect.size.y)
			if rect.grow(-1).has_point(Vector2i(cc)) and absi(int(cc.y) - company.road_row()) > 1:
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
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.far = 300.0
	add_child(cam)
	cam.current = true
	cam_target = rect_center(Rect2i(o.position.x, row - 6, o.size.x, 10))
	_update_camera()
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
	if sig == _signature:
		return
	_signature = sig
	for c: Node in buildings_node.get_children():
		buildings_node.remove_child(c)
		c.queue_free()
	var roads: Dictionary = company.connected_roads()
	for bd: Dictionary in company.buildings:
		var id: String = str(bd["kind"])
		var r: Rect2i = company.footprint(id, bd["cell"], int(bd["rot"]))
		var s: Array = Catalog.item(id)["size"]
		var n: Node3D = Build.building(buildings_node, id, float(s[0]) * cell_size(), float(s[1]) * cell_size())
		n.position = rect_center(r)
		n.rotation.y = -int(bd["rot"]) * PI / 2.0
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


# ---------------------------------------------------------------- cámara
func _update_camera() -> void:
	var lim: float = half()
	cam_target.x = clampf(cam_target.x, -lim, lim)
	cam_target.z = clampf(cam_target.z, -lim, lim)
	zoom = clampf(zoom, 16.0, 80.0)
	cam.size = zoom
	cam.look_at_from_position(cam_target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * 80.0, cam_target)


func ground_point(p: Vector2) -> Vector3:
	var o: Vector3 = cam.project_ray_origin(p)
	var d: Vector3 = cam.project_ray_normal(p)
	return o + d * (-o.y / d.y)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMagnifyGesture:
		zoom /= (e as InputEventMagnifyGesture).factor
		_update_camera()
		return
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom *= 0.9
			_update_camera()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom *= 1.1
			_update_camera()
		return
	var t := e as InputEventScreenTouch
	if t != null:
		if t.pressed:
			touches[t.index] = t.position
			if touches.size() == 1:
				_moved = 0.0
				_drag_ghost = placing != "" and ghost != null and t.position.distance_to(sp(ghost.position + Vector3(0, 1, 0))) < 120.0
			elif touches.size() == 2:
				_pinch = (touches.values()[0] as Vector2).distance_to(touches.values()[1])
		else:
			if touches.size() == 1 and _moved < 18.0:
				_tap(t.position)
			touches.erase(t.index)
		return
	var d := e as InputEventScreenDrag
	if d == null or not touches.has(d.index):
		return
	var prev: Vector2 = touches[d.index]
	touches[d.index] = d.position
	if touches.size() >= 2:
		var dist: float = (touches.values()[0] as Vector2).distance_to(touches.values()[1])
		if _pinch > 0.0 and dist > 0.0:
			zoom *= _pinch / dist
			_update_camera()
		_pinch = dist
		_moved = 999.0
		return
	_moved += prev.distance_to(d.position)
	if _drag_ghost:
		_move_ghost(world_to_cell(ground_point(d.position)) - _ghost_half())
	else:
		var a: Vector3 = ground_point(prev)
		var b: Vector3 = ground_point(d.position)
		cam_target -= Vector3(b.x - a.x, 0, b.z - a.z)
		_update_camera()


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
	var col := Kit.vbox(4)
	var head := Kit.hbox(10)
	var name_l := Kit.text(str(it["name"]), 26, Kit.NAVY)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(name_l)
	var s: Array = it["size"]
	head.add_child(Kit.text("%d×%d" % [int(s[0]), int(s[1])], 18, Color("5a648c")))
	col.add_child(head)
	var d := Kit.text(str(it.get("desc", "")), 18, Color("5a648c"))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(560, 0)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(d)
	if it.has("attrs"):
		var attrs: Dictionary = it["attrs"]
		for k: String in attrs:
			col.add_child(Kit.attr(k, float(attrs[k]), {"Rotación": Kit.BLUE, "Velocidad": Kit.GREEN, "Demanda": Color("ffbe1f"), "Margen": Kit.RED}[k], ""))
		var group: String = str(it["season"])
		col.add_child(Kit.text("Temporada actual: %s · demanda ×%.1f" % [Seasons.name_at(company.now()), Seasons.multiplier(group, company.now())], 18, Color("d9480f")))
	var row := Kit.hbox(10)
	if ok_level:
		var b := Kit.button("COLOCAR · %s" % fmt(int(it["cost"])), Kit.GREEN, 22, 300, 64)
		b.name = "Place_" + id
		b.disabled = company.coins < int(it["cost"]) or (Catalog.is_factory(id) and company.factories().size() >= company.max_factories())
		b.pressed.connect(func() -> void: start_placing(id))
		row.add_child(b)
	else:
		row.add_child(Kit.icon("lock", 34))
		row.add_child(Kit.text("Nivel %d" % int(it["level"]), 22, Kit.NAVY))
	col.add_child(row)
	p.add_child(col)
	return p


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
	var st: String = company.placement(placing, cell, ghost_rot)
	var col: Color = Color(0.2, 1.0, 0.3, 0.5) if st == "ok" else (Color(1.0, 0.85, 0.1, 0.55) if st == "sin_carretera" else Color(1.0, 0.2, 0.2, 0.55))
	Build.tint(ghost, col)
	status_l.text = "%s · %s monedas" % [STATUS_TEXT.get(st, st), fmt(int(Catalog.item(placing)["cost"]))]
	confirm_b.disabled = not (st == "ok" or st == "sin_carretera")


func _cancel() -> void:
	placing = ""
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
	if st != "ok" and st != "sin_carretera":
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
	var row := Kit.hbox(14)
	if b.has("factory"):
		var f: Dictionary = b["factory"]
		col.add_child(Kit.text("Fábrica de nivel %d" % company.factory_level(f), 24, Kit.NAVY))
		if not company.has_road_access(b):
			col.add_child(Kit.text("Sin acceso por carretera: los camiones no pueden entregar. Coloca carreteras hasta la principal.", 20, Kit.RED))
		var enter := Kit.button("ENTRAR", Kit.ORANGE, 28, 240, 76)
		enter.name = "Enter"
		enter.pressed.connect(func() -> void: app.show_factory(int(b["uid"])))
		row.add_child(enter)
	else:
		var d := Kit.text(str(it.get("desc", "")), 22, Kit.NAVY)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(580, 0)
		col.add_child(d)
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
