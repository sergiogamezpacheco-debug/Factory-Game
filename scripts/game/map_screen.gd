class_name MapScreen
extends Screen
## Mapa por distritos (propuesta C): escenario fijo pregenerado (assets/maps/mapa.scn), cámara libre
## (arrastrar y pellizcar) y construcción en parcelas que ya dan a una calle.

const STATUS_TEXT: Dictionary = {
	"ok": "Parcela libre: se puede construir aquí",
	"ocupado": "Esta parcela ya está ocupada",
	"fuera": "Toca una parcela libre (las marcadas en verde)",
	"zona": "Distrito cerrado: se abre al subir de nivel",
	"no_cabe": "No cabe en esta parcela",
	"nivel": "Necesitas más nivel",
	"dinero": "No tienes monedas suficientes",
	"limite": "Has llegado al máximo de fábricas de tu nivel",
	"un_puerto": "Solo puedes tener un puerto",
	"una_planta": "Solo puedes tener una planta de reciclaje",
}
const WATER_Y: float = MapScenery.WATER_Y

var open_catalog_on_start: bool = false
var world: Node3D
var buildings_node: Node3D
var overlay_node: Node3D
var highlight_node: Node3D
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
var placing: String = ""
var ghost: Node3D
var ghost_cell := Vector2i(-1, -1)
var ghost_rot: int = 0
var place_bar: Control
var status_l: Label
var confirm_b: Button
var catalog_b: Button
var hint: Control
var _setup_supplier: String = ""
var life: MapLife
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
	Kit.world(self, Color("a8dcff"), Color("c9d3e6"), Vector3(-55, -50, 0))
	world = Node3D.new()
	add_child(world)
	world.add_child(MapScenery.instance())
	overlay_node = Node3D.new()
	world.add_child(overlay_node)
	highlight_node = Node3D.new()
	world.add_child(highlight_node)
	buildings_node = Node3D.new()
	world.add_child(buildings_node)
	life = MapLife.new()
	world.add_child(life)
	life.setup(self)
	rig = OrthoRig.new(self, cell_to_world(Vector2(24, 20)), 34.0)
	cam = rig.cam
	rig.zmin = 16.0
	rig.zmax = 70.0
	rig.bounds = Rect2(-half(), -half(), half() * 2.0, half() * 2.0)
	rig.on_tap = _tap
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
	if company.pending_note != "":
		toast(company.pending_note)
		company.pending_note = ""
	if open_catalog_on_start:
		open_catalog.call_deferred()


var _signature: String = "-"


func refresh() -> void:
	super.refresh()
	if buildings_node == null:
		return
	var sig: String = ""
	for bd: Dictionary in company.buildings:
		sig += "%d:%s:%d;" % [int(bd["uid"]), str(bd.get("plot", "")), int(bd["factory"]["level"]) if bd.has("factory") else 0]
	sig += str(company.has_factory()) + placing + str(company.level) + str(company.unlock_all)
	if not company.port().is_empty():
		sig += str(company.port()["port"]["state"]) + str(company.port()["port"]["boat"])
	if sig == _signature:
		return
	_signature = sig
	for c: Node in buildings_node.get_children():
		buildings_node.remove_child(c)
		c.queue_free()
	boat_node = null
	for bd: Dictionary in company.buildings:
		var n: Node3D = draw_building(buildings_node, bd)
		if bd.has("quay"):
			_draw_boat(bd, n)
		if life != null:
			life.decorate(bd, n)
	_zone_overlays()
	if hint != null:
		hint.queue_free()
		hint = null
	if not company.has_factory() and placing == "":
		hint = Kit.panel(Kit.WHITE, 20, 5, 12)
		var t := Kit.text("Tu polígono está vacío. Abre el CATÁLOGO o toca una parcela libre para construir tu primera fábrica.", 22, Kit.NAVY)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(600, 0)
		hint.add_child(t)
		Kit.place(ui, hint, Vector2(40, 172))


## Dibuja un edificio en su parcela, mirando a la calle.
func draw_building(parent: Node3D, bd: Dictionary) -> Node3D:
	var id: String = str(bd["kind"])
	var pl: Dictionary = company.plot(str(bd.get("plot", "")))
	var r: Rect2i = company.brect(bd)
	var face: String = str(pl.get("face", "s"))
	var size := Vector2(r.size) * cell_size()
	var wd := Vector2(size.y, size.x) if face in ["e", "w"] else size
	var n := Node3D.new()
	parent.add_child(n)
	n.position = rect_center(r)
	n.rotation.y = MapScenery.face_rot(face)
	match id:
		"puerto":
			SiteArt.port(n, wd)
		"tren":
			SiteArt.rail_terminal(n, wd, {"track_z": 1.0})
		"logistica":
			SiteArt.logistics(n, wd)
		_:
			var s: Array = Catalog.item(id)["size"]
			var bw: float = float(maxi(int(s[0]), int(s[1]))) * cell_size()
			var bdp: float = float(mini(int(s[0]), int(s[1]))) * cell_size()
			Build.slab(n, Vector3(wd.x - 0.3, 0.08, wd.y - 0.3), Vector3.ZERO, Color("cfd4dd"))
			var b: Node3D = Build.building(n, id, bw, bdp, int(bd["factory"]["level"]) if bd.has("factory") else 3)
			b.position = Vector3(0, 0.08, -(wd.y - bdp) / 2.0 + 0.3)
	return n


## Distritos cerrados: velo gris y cartel con el nivel que los abre.
func _zone_overlays() -> void:
	for c: Node in overlay_node.get_children():
		c.queue_free()
	for z: Dictionary in Catalog.data()["map"]["zones"]:
		if company.zone_open(str(z["id"])):
			continue
		var rects: Array = z["rects"]
		for r: Array in rects:
			var rr := Company.rect_of(r)
			Kit.box3(overlay_node, Vector3(rr.size.x * cell_size(), 0.06, rr.size.y * cell_size()), rect_center(rr) + Vector3(0, 0.12, 0), Color(0.25, 0.28, 0.38, 0.32), true)
		var r0 := Company.rect_of(rects[0])
		var l := Kit.label3(overlay_node, "%s\nSe abre en el nivel %d" % [z["name"], int(z["level"])], rect_center(r0) + Vector3(0, 5.0, 0), 130, Color("ffffff"))
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.outline_size = 26
		l.outline_modulate = Color("1d2b5e")
		l.no_depth_test = true
		l.name = "ZoneLock_" + str(z["id"])


func _process(delta: float) -> void:
	_t += delta
	if boat_node != null:
		boat_node.position.y = float(boat_node.get_meta("y", 0.0)) + sin(_t * 1.5) * 0.06
	for h: Node in highlight_node.get_children():
		(h as Node3D).position.y = 0.2 + absf(sin(_t * 3.0)) * 0.12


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
	var depth: float = float(company.brect(b).size.y) * cell_size()
	var off: float = depth / 2.0 + (2.4 if str(p["state"]) == "amarrado" else 7.0)
	var sink: float = {"boat_small": 0.18, "ferry": 0.32, "ferry_big": 0.42}.get(str(bd["model"]), 0.2)
	boat_node = Kit.m3(str(bd["model"]), buildings_node, n.position + dirw * off + Vector3(0, WATER_Y - sink, 0), 1.0, face(quay) + PI / 2.0)
	boat_node.set_meta("y", WATER_Y - sink)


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
		_select_plot(cell)
		return
	if life != null:
		var hit: Dictionary = life.icon_hit(p, rig.cam)
		if not hit.is_empty():
			Sfx.play("tap")
			app.show_factory(int(hit["uid"]), str(hit["panel"]))
			return
	var occ: Dictionary = company.occupied()
	if occ.has(cell) and int(occ[cell]) > 0:
		_open_building(company.factory_by_uid(int(occ[cell])))
		return
	var pl: Dictionary = company.plot_at(cell)
	if not pl.is_empty():
		_open_plot(pl)


## Ventana de una parcela libre: qué se puede construir en ella.
func _open_plot(pl: Dictionary) -> void:
	Kit.close_modals(ui)
	var z: Dictionary = company.zone(str(pl["zone"]))
	var col := Kit.modal(ui, "Parcela %s" % str(pl["id"]))
	col.add_child(Kit.text("%s · %s" % [z["name"], _kind_name(str(pl.get("kind", "grande")))], 20, Color("5a648c")))
	if not company.zone_open(str(pl["zone"])):
		col.add_child(Kit.text("Distrito cerrado: se abre en el nivel %d" % int(z["level"]), 22, Kit.RED))
		col.add_child(_close_button())
		return
	var list := Kit.vbox(8)
	var any: bool = false
	for it: Dictionary in Catalog.data()["factory_types"] + Catalog.data()["infra"]:
		var id: String = str(it["id"])
		if bool(it.get("hidden", false)) or not company.fits(id, pl) or (Catalog.is_factory(id) and not Catalog.playable(id)):
			continue
		any = true
		var row := Kit.hbox(10)
		row.add_child(picture(id, 70))
		var nl := Kit.text(str(it["name"]), 20, Kit.NAVY)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(nl)
		var st: String = company.placement(id, company.plot_rect(pl).position)
		var b := Kit.button(fmt(int(it["cost"])) if st == "ok" else ("Nv %d" % int(it["level"]) if st == "nivel" else "—"), Kit.GREEN if st == "ok" else Color("b8bfcc"), 18, 140, 54)
		b.name = "Build_" + id
		b.disabled = st != "ok"
		b.pressed.connect(func() -> void:
			start_placing(id)
			_select_plot(company.plot_rect(pl).position))
		row.add_child(b)
		list.add_child(row)
	if not any:
		list.add_child(Kit.text("Aquí no cabe nada de lo que tienes disponible", 18, Color("5a648c")))
	col.add_child(Kit.scroll(list, minf(700.0, screen_h() - 460.0)))
	col.add_child(_close_button())


func _kind_name(kind: String) -> String:
	return {"grande": "parcela grande (5×4)", "pequena": "parcela pequeña (5×3)", "logistica": "parcela del centro logístico", "tren": "terminal de tren", "puerto": "muelle del puerto"}.get(kind, kind)


func _plot_kind_text(id: String) -> String:
	if id in ["puerto", "tren", "logistica"]:
		return "parcela propia"
	var s: Array = Catalog.item(id)["size"]
	return "parcela grande" if maxi(int(s[0]), int(s[1])) > 3 or mini(int(s[0]), int(s[1])) > 3 or Catalog.is_factory(id) else "parcela pequeña o grande"


# ---------------------------------------------------------------- catálogo
func open_catalog(tab: String = "fabricas") -> void:
	if placing != "":
		_cancel()
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Catálogo")
	var tabs := Kit.hbox(8)
	for tdef: Array in [["fabricas", "Fábricas"], ["infra", "Instalaciones"]]:
		var tb := Kit.button(tdef[1], Kit.BLUE if tdef[0] == tab else Color("8d98b8"), 20, 290, 56)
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
			if str(it["cat"]) == "infra" and not bool(it.get("hidden", false)):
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
	head.add_child(Kit.text(_plot_kind_text(id), 16, Color("5a648c")))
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
		var b := Kit.button("CONSTRUIR · %s" % fmt(int(it["cost"])), Kit.GREEN, 22, 280, 64)
		b.name = "Place_" + id
		var room: bool = false
		for pl: Dictionary in company.plots():
			room = room or company.placement(id, company.plot_rect(pl).position) in ["ok", "dinero"]
		b.disabled = company.coins < int(it["cost"]) or (Catalog.is_factory(id) and company.factories().size() >= company.max_factories()) or not room
		if not room:
			col.add_child(Kit.text("No queda parcela libre para esto en tus distritos", 16, Kit.RED))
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


# ---------------------------------------------------------------- construcción en parcelas
func _build_place_bar() -> void:
	place_bar = Kit.vbox(8)
	var st := Kit.panel(Kit.WHITE, 16, 4, 8)
	status_l = Kit.text("", 22, Kit.NAVY)
	status_l.custom_minimum_size = Vector2(640, 0)
	status_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	st.add_child(status_l)
	place_bar.add_child(st)
	var row := Kit.hbox(14)
	confirm_b = Kit.button("✔ CONSTRUIR", Kit.GREEN, 26, 340, 84)
	confirm_b.name = "Confirm"
	confirm_b.pressed.connect(_confirm)
	row.add_child(confirm_b)
	var cancel := Kit.button("✖", Kit.RED, 30, 110, 84)
	cancel.name = "Cancel"
	cancel.pressed.connect(_cancel)
	row.add_child(cancel)
	place_bar.add_child(row)
	Kit.place(ui, place_bar, Vector2(40, screen_h() - 320))
	place_bar.visible = false


## Modo construir: se iluminan las parcelas donde cabe y se elige la libre más cercana al centro.
func start_placing(id: String) -> void:
	Kit.close_modals(ui)
	placing = id
	ghost_rot = 0
	ghost_cell = Vector2i(-1, -1)
	for c: Node in highlight_node.get_children():
		c.queue_free()
	var free: Array[Dictionary] = company.free_plots_for(id)
	var center: Vector2i = world_to_cell(cam_target)
	var best: Dictionary = {}
	var bd: float = INF
	for pl: Dictionary in free:
		var r: Rect2i = company.plot_rect(pl)
		var h := Kit.box3(highlight_node, Vector3(r.size.x * cell_size() - 0.5, 0.08, r.size.y * cell_size() - 0.5), rect_center(r), Color(0.25, 1.0, 0.4, 0.42), true)
		h.name = "Free_" + str(pl["id"])
		var d: float = Vector2(r.get_center()).distance_to(Vector2(center))
		if d < bd:
			bd = d
			best = pl
	place_bar.visible = true
	catalog_b.visible = false
	if hint != null:
		hint.visible = false
	if best.is_empty():
		status_l.text = "No hay parcelas libres para esto en tus distritos"
		confirm_b.disabled = true
		return
	_select_plot(company.plot_rect(best).position)
	cam_target = rect_center(company.plot_rect(best))
	_update_camera()


func _select_plot(cell: Vector2i) -> void:
	var info: Dictionary = company.placement_info(placing, cell)
	var st: String = str(info["status"])
	if ghost != null:
		ghost.queue_free()
		ghost = null
	if st == "ok":
		ghost_cell = company.plot_rect(company.plot(str(info["plot"]))).position
		var fake: Dictionary = {"uid": -1, "kind": placing, "cell": ghost_cell, "rot": 0, "plot": str(info["plot"])}
		ghost = draw_building(world, fake)
		Build.tint(ghost, Color(0.2, 1.0, 0.3, 0.55))
	var where: String = " · parcela %s" % str(info["plot"]) if str(info["plot"]) != "" else ""
	status_l.text = "%s%s · %s monedas" % [STATUS_TEXT.get(st, st), where, fmt(int(info["cost"]))]
	if st == "zona":
		status_l.text = "Distrito cerrado: se abre en el nivel %d" % int(info["zone_level"])
	confirm_b.disabled = st != "ok" or ghost == null


func _cancel() -> void:
	placing = ""
	if ghost != null:
		ghost.queue_free()
		ghost = null
	for c: Node in highlight_node.get_children():
		c.queue_free()
	place_bar.visible = false
	catalog_b.visible = true
	refresh()


func _confirm() -> void:
	if placing == "" or ghost_cell.x < 0:
		return
	var st: String = company.placement(placing, ghost_cell)
	if not Company.can_place(st):
		toast(STATUS_TEXT.get(st, st))
		return
	if Catalog.is_factory(placing):
		_pick_supplier()
		return
	company.place(placing, ghost_cell)
	Sfx.play("build")
	Sfx.vibrate(40)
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
	var b: Dictionary = company.place(placing, ghost_cell, 0, _setup_supplier, logi)
	Sfx.play("build")
	Sfx.vibrate(40)
	_cancel()
	if b.is_empty():
		toast("No se pudo construir")
		return
	Game.save()
	cam_target = rect_center(company.brect(b))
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
	col.add_child(Kit.text("Parcela %s" % str(b.get("plot", "")), 18, Color("5a648c")))
	var row := Kit.hbox(14)
	if b.has("port"):
		var bd: Dictionary = Harbor.boat(b)
		col.add_child(Kit.text("Puerto de nivel %d · %s" % [int(b["port"]["level"]), str(bd["name"]) if not bd.is_empty() else "sin barco"], 24, Kit.NAVY))
		var enter_p := Kit.button("ENTRAR", Kit.ORANGE, 28, 240, 76)
		enter_p.name = "Enter"
		enter_p.pressed.connect(func() -> void: app.show_port(int(b["uid"])))
		row.add_child(enter_p)
	elif b.has("recycle"):
		var rp: Dictionary = b["recycle"]
		col.add_child(Kit.text("Planta de nivel %d · almacén %d/%d" % [int(rp["level"]), Recycle.stored(rp), Recycle.capacity(rp)], 24, Kit.NAVY))
		var enter_r := Kit.button("ENTRAR", Kit.ORANGE, 28, 240, 76)
		enter_r.name = "Enter"
		enter_r.pressed.connect(func() -> void: app.show_recycle(int(b["uid"])))
		row.add_child(enter_r)
	elif b.has("factory"):
		var f: Dictionary = b["factory"]
		col.add_child(Kit.text("Nivel %d · %s" % [company.factory_level(f), Plant.TIER_NAMES[Plant.tier_of(company.factory_level(f))]], 24, Kit.NAVY))
		var enter := Kit.button("ENTRAR", Kit.ORANGE, 28, 240, 76)
		enter.name = "Enter"
		enter.pressed.connect(func() -> void: app.show_factory(int(b["uid"])))
		row.add_child(enter)
	else:
		var d := Kit.text(str(it.get("desc", "")), 22, Kit.NAVY)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(580, 0)
		col.add_child(d)
	row.add_child(_close_button())
	col.add_child(row)
