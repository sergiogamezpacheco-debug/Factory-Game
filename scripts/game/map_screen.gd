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
	"una_cafeteria": "Solo puedes tener una cafetería",
	"ya_tienes": "Solo puedes tener uno",
	"una_planta": "Solo puedes tener una planta de reciclaje",
}
var open_catalog_on_start: bool = false
var world: MapWorld
## Rótulos de interfaz sobre los edificios: siempre rectos y legibles; se esconden al alejar.
var tags: Control
const TAG_ZOOM: float = 46.0
var buildings_node: Node3D:
	get:
		return world.buildings_node if world != null else null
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
var life: MapLife:
	get:
		return world.life if world != null else null
var _t: float = 0.0


func title() -> String:
	return "POLÍGONO"


func cell_size() -> float:
	return world.cell_size()


func half() -> float:
	return world.half()


func cell_to_world(c: Vector2) -> Vector3:
	return world.cell_to_world(c)


func world_to_cell(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x + half()) / cell_size()), floori((p.z + half()) / cell_size()))


func rect_center(r: Rect2i) -> Vector3:
	return world.rect_center(r)


func build() -> void:
	Kit.world(self, Color("a8dcff"), Color("c9d3e6"), MapLife.SUN_DIR)
	world = MapWorld.new()
	add_child(world)
	world.setup(company, self)
	overlay_node = Node3D.new()
	world.add_child(overlay_node)
	highlight_node = Node3D.new()
	world.add_child(highlight_node)
	rig = OrthoRig.new(self, cell_to_world(Vector2(24, 20)), 34.0)
	cam = rig.cam
	rig.zmin = 16.0
	rig.zmax = 70.0
	rig.bounds = Rect2(-half(), -half(), half() * 2.0, half() * 2.0)
	rig.on_tap = _tap
	tags = Control.new()
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(tags)
	rig.on_change = _layout_tags
	rig.apply()
	top_bar()
	var t: float = company.now()
	var chip := Kit.panel(Color("d9480f"), 16, 3, 6)
	chip.add_child(Kit.text("%s · Alim. ×%.1f · Golos. ×%.1f · Jugu. ×%.1f · Flores ×%.1f" % [Seasons.name_at(t), Seasons.multiplier("food", t), Seasons.multiplier("candy", t), Seasons.multiplier("toys", t), Seasons.multiplier("flowers", t)], 18, Kit.WHITE, 5))
	Kit.place(ui, chip, Vector2(14, 120))
	catalog_b = Kit.button("CONSTRUIR", Kit.ORANGE, 30, 260, 88)
	catalog_b.name = "Catalog"
	catalog_b.pressed.connect(open_catalog)
	Kit.place(ui, catalog_b, Vector2(20 if Options.left_hand else 440, screen_h() - 220))
	event_b = Kit.button("", Color("d6336c"), 22, 250, 88)
	event_b.name = "Event"
	event_b.pressed.connect(open_event)
	Kit.place(ui, event_b, Vector2(450 if Options.left_hand else 20, screen_h() - 220), Vector2(250, 88))
	var et := Timer.new()
	et.wait_time = 1.0
	et.autostart = true
	et.timeout.connect(_event_text)
	add_child(et)
	_event_text()
	_build_place_bar()
	nav(0)
	desk = TownDesk.new()
	ui.add_child(desk)
	desk.setup(self)
	if company.pending_note != "":
		toast(company.pending_note)
		company.pending_note = ""
	if not company.away.is_empty():
		_welcome.call_deferred(company.away)
		company.away = {}
	if open_catalog_on_start:
		open_catalog.call_deferred()


var event_b: Button
var desk: TownDesk


## Botón del evento corto de la temporada: disponible, en marcha o esperando al siguiente.
func _event_text() -> void:
	var on: Dictionary = Events.active(company)
	var of: Dictionary = Events.offer(company)
	event_b.visible = placing == "" and (not on.is_empty() or not of.is_empty() or not Events.missing(company).is_empty()) and company.has_factory()
	if not on.is_empty():
		event_b.text = "%s\n%d/%d · %s" % [str(on["name"]).left(20), Events.progress(company), int(on["target"]), Plant.clock(Events.time_left(company))]
		event_b.add_theme_font_size_override("font_size", 18)
	elif Events.wait_left(company) > 0.0:
		event_b.visible = false
	else:
		event_b.text = "¡EVENTO!"
		event_b.add_theme_font_size_override("font_size", 26)


func open_event() -> void:
	Kit.close_modals(ui)
	var e: Dictionary = Events.active(company)
	var on: bool = not e.is_empty()
	if not on:
		e = Events.offer(company)
	if e.is_empty():
		e = Events.missing(company)
	if e.is_empty():
		return
	var own: bool = Events.owns(company, str(e["type"]))
	var col := Kit.modal(ui, str(e["name"]))
	var pic := CenterContainer.new()
	pic.add_child(Kit.thumb(str(e["model"]), 190))
	col.add_child(pic)
	var t := Kit.text(str(e["text"]), 22, Kit.NAVY)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(600, 0)
	col.add_child(t)
	var what: String = "Atiende a %d clientes" % int(e["target"]) if str(e["type"]) == "cafeteria" else "Envía %d pedidos de %s" % [int(e["target"]), Catalog.item(str(e["type"]))["name"]]
	col.add_child(Kit.text("%s en %d minutos" % [what, int(e["minutes"])], 24, Color("c25b00")))
	if on:
		var bar := Bar.new(560, 30, Kit.GREEN)
		bar.value = float(Events.progress(company)) / float(e["target"])
		col.add_child(bar)
		col.add_child(Kit.text("%d de %d · quedan %s" % [Events.progress(company), int(e["target"]), Plant.clock(Events.time_left(company))], 22, Kit.NAVY))
	var pr := Kit.hbox(10)
	pr.add_child(Kit.icon("coin", 46))
	pr.add_child(Kit.text("+%s" % fmt(Events.prize(company, e)), 32, Color("d97a00")))
	pr.add_child(Kit.icon("gem", 42))
	pr.add_child(Kit.text("+%d" % int(e["gems"]), 32, Color("8b3fd1")))
	col.add_child(pr)
	if on:
		return
	if not own:
		col.add_child(Kit.text("Necesitas: %s" % Catalog.item(str(e["type"]))["name"], 22, Kit.RED))
		return
	var go := Kit.button("EMPEZAR", Kit.GREEN, 30, 340, 86)
	go.name = "EventStart"
	go.pressed.connect(func() -> void:
		Events.start(company)
		Sfx.play("mission")
		Kit.close_modals(ui)
		_event_text())
	var gr := Kit.hbox(0)
	gr.add_child(go)
	col.add_child(gr)


## «Mientras no estabas»: lo que ha hecho la empresa con el juego cerrado.
func _welcome(a: Dictionary) -> void:
	var rows: Array = [["products_made", "productos fabricados", "drink_zumo"], ["orders_shipped", "pedidos enviados", "truck"], ["cafe_served", "clientes en la cafetería", "cup_coffee"], ["recycled", "residuos reciclados", "wheelie_green"]]
	var any: bool = int(a["coins"]) != 0
	for r: Array in rows:
		any = any or int(a.get(r[0], 0)) > 0
	if not any or placing != "" or open_catalog_on_start:
		return
	var col := Kit.modal(ui, "Mientras no estabas")
	col.name = "Welcome"
	var secs: int = int(a["secs"])
	col.add_child(Kit.text("Has estado fuera %s" % ("%d h %d min" % [secs / 3600, secs / 60 % 60] if secs >= 3600 else "%d min" % (secs / 60)), 20, Color("5a648c")))
	for r: Array in rows:
		if int(a.get(r[0], 0)) <= 0:
			continue
		var p := Kit.panel(Kit.WHITE, 16, 3, 8)
		var row := Kit.hbox(12)
		row.add_child(Kit.thumb(str(r[2]), 56))
		var t := Kit.text(str(r[1]), 22, Kit.NAVY)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(t)
		row.add_child(Kit.text("+%s" % fmt(int(a[r[0]])), 28, Color("2a8a3a")))
		p.add_child(row)
		col.add_child(p)
	var net: int = int(a["coins"])
	var cr := Kit.hbox(10)
	cr.add_child(Kit.icon("coin", 54))
	cr.add_child(Kit.text("%s%s" % ["+" if net >= 0 else "", fmt(net)], 46, Color("d97a00") if net >= 0 else Kit.RED))
	col.add_child(cr)
	col.add_child(Kit.text("Ventas menos sueldos" if net >= 0 else "Los sueldos han costado más que las ventas", 18, Color("5a648c")))
	var lim: float = Staff.offline_seconds(company) / 3600.0
	var ln := Kit.text("Tu gente trabaja sola hasta %s h. %s" % [_dec(lim).trim_suffix(",0"), "Es el máximo." if lim >= float(Staff.cfg()["offline_max"]) else "Contrata más empleados o un turno de noche para llegar a 8 h."], 19, Color("2f74d8"))
	ln.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ln.custom_minimum_size = Vector2(600, 0)
	col.add_child(ln)
	var ok := Kit.button("¡A TRABAJAR!", Kit.GREEN, 26, 320, 80)
	ok.name = "WelcomeOk"
	ok.pressed.connect(func() -> void: Kit.close_modals(ui))
	var br := Kit.hbox(0)
	br.add_child(ok)
	col.add_child(br)


func refresh() -> void:
	super.refresh()
	if world == null:
		return
	if not world.redraw(str(company.has_factory()) + placing + str(company.level) + str(company.unlock_all)):
		return
	_zone_overlays()
	_build_tags()
	if hint != null:
		hint.queue_free()
		hint = null
	if not company.has_factory() and placing == "":
		hint = Kit.panel(Kit.WHITE, 20, 5, 12)
		var t := Kit.text("Tu polígono está vacío. Pulsa CONSTRUIR o toca una parcela libre para construir tu primera fábrica.", 22, Kit.NAVY)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(600, 0)
		hint.add_child(t)
		Kit.place(ui, hint, Vector2(40, 172))


func _build_tags() -> void:
	for c: Node in tags.get_children():
		tags.remove_child(c)
		c.queue_free()
	var toward := Vector3(1, 0, 1)
	for l: Node in world.scenery.find_children("*", "Label3D", true, false):
		var lb := l as Label3D
		if lb.text.length() > 3:
			lb.visible = false
			_add_tag(lb.text.left(1) + lb.text.substr(1).to_lower() if lb.text == lb.text.to_upper() else lb.text, lb.global_position, Color(1, 1, 1, 0.92), Kit.NAVY)
	for b: Dictionary in company.buildings:
		var t: String = str(Catalog.item(str(b["kind"]))["name"])
		if b.has("factory"):
			t += " · Nv %d" % int(b["factory"]["level"])
		elif b.has("rail"):
			t += " · Nv %d" % int(b["rail"]["level"])
		_add_tag(t, rect_center(company.brect(b)) + toward * 3.6, Color(1, 1, 1, 0.92), Kit.NAVY)
	for pl: Dictionary in world.vacant():
		if company.zone_open(str(pl["zone"])):
			var from: int = _price_from(pl)
			_add_tag("SE VENDE" + ("\ndesde %s" % fmt(from) if from > 0 else ""), rect_center(company.plot_rect(pl)), Color("d8432f"), Kit.WHITE)
	for z: Dictionary in Catalog.data()["map"]["zones"]:
		if not company.zone_open(str(z["id"])):
			var lock := _add_tag("%s\nSe abre en el nivel %d" % [z["name"], int(z["level"])], rect_center(Company.rect_of(z["rects"][0])), Color("46507a"), Kit.WHITE)
			lock.name = "ZoneLock_" + str(z["id"])
			lock.set_meta("far", true)
	_layout_tags()


## Lo más barato que se puede levantar en una parcela (sin contar la decoración).
func _price_from(pl: Dictionary) -> int:
	var best: int = 0
	for it: Dictionary in Catalog.data()["factory_types"] + Catalog.data()["infra"]:
		if int(it["cost"]) >= 100 and company.unlocked(str(it["id"])) and company.fits(str(it["id"]), pl) and (best == 0 or int(it["cost"]) < best):
			best = int(it["cost"])
	return best


func _add_tag(t: String, at: Vector3, bg: Color, ink: Color) -> Control:
	var p := Kit.panel(bg, 12, 3, 5)
	p.add_child(Kit.text(t, 18, ink))
	p.set_meta("at", at)
	tags.add_child(p)
	return p


func _layout_tags() -> void:
	if tags == null:
		return
	for c: Node in tags.get_children():
		var p := c as Control
		p.visible = zoom <= TAG_ZOOM or p.has_meta("far")
		var s: Vector2 = p.get_combined_minimum_size()
		p.size = s
		p.position = sp(p.get_meta("at")) - s / 2.0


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
			Kit.box3(overlay_node, Vector3(rr.size.x * cell_size(), 0.06, rr.size.y * cell_size()), rect_center(rr) + Vector3(0, 0.22, 0), Color(0.25, 0.28, 0.38, 0.32), true)


func _process(delta: float) -> void:
	_t += delta
	for h: Node in highlight_node.get_children():
		(h as Node3D).position.y = 0.2 + absf(sin(_t * 3.0)) * 0.12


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
	var wild: bool = str(pl.get("kind", "")) == "tren"
	var col := Kit.modal(ui, "Descampado en venta" if wild else "Parcela %s" % str(pl["id"]))
	if wild:
		var wt := Kit.text("El tren pasa de largo. Monta aquí una terminal para que pare: comprarás a granel más barato y, al mejorarla hasta puerto seco, venderás a todo el país y al extranjero.", 20, Kit.NAVY)
		wt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		wt.custom_minimum_size = Vector2(600, 0)
		col.add_child(wt)
	col.add_child(Kit.text("%s · %s" % [z["name"], _kind_name(str(pl.get("kind", "grande")))], 20, Color("5a648c")))
	if not company.zone_open(str(pl["zone"])):
		col.add_child(Kit.text("Distrito cerrado: se abre en el nivel %d" % int(z["level"]), 22, Kit.RED))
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
	col.add_child(Kit.scroll(list, minf(minf(700.0, screen_h() - 460.0), list.get_child_count() * 82.0 + 4.0)))


func _kind_name(kind: String) -> String:
	return {"grande": "parcela grande (8×6)", "pequena": "parcela pequeña", "reciclaje": "parcela de la planta de reciclaje", "logistica": "parcela del centro logístico", "tren": "descampado junto a la vía", "puerto": "muelle del puerto"}.get(kind, kind)


func _plot_kind_text(id: String) -> String:
	if id in Company.SPECIAL:
		return "parcela propia"
	var s: Array = Catalog.item(id)["size"]
	return "parcela grande" if maxi(int(s[0]), int(s[1])) > 3 or mini(int(s[0]), int(s[1])) > 3 or Catalog.is_factory(id) else "parcela pequeña o grande"


# ---------------------------------------------------------------- catálogo
func open_catalog(tab: String = "fabricas") -> void:
	if placing != "":
		_cancel()
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Construir")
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


## Dibujo del edificio tal como está en el mapa: nivel e instalaciones del patio. Se pinta una vez.
func picture_of(b: Dictionary, px: float) -> TextureRect:
	if not b.has("factory") and not b.has("rail") and not b.has("cafe"):
		return picture(str(b["kind"]), px)
	var builder := func(root: Node3D) -> void:
		var n: Node3D = world.draw_building(root, b)
		n.position = Vector3.ZERO
		n.rotation = Vector3.ZERO
	var tr: TextureRect = Kit.thumb_build(builder, px, -0.6, 36.0, 0.98 if b.has("factory") else 1.2)
	tr.name = "Picture"
	var vp := tr.get_child(0) as SubViewport
	get_tree().create_timer(0.5).timeout.connect(func() -> void:
		if is_instance_valid(vp):
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED)
	return tr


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
		ghost = world.draw_building(world, fake)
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


## Ficha del edificio (estilo Clash of Clans): datos en barras, ENTRAR, MEJORAR e icono de información.
func _open_building(b: Dictionary) -> void:
	if b.is_empty():
		return
	Kit.close_modals(ui)
	var id: String = str(b["kind"])
	var uid: int = int(b["uid"])
	if b.has("factory") and Plant.building(b["factory"]):
		desk.works(b, func() -> void: _open_info(b))
		return
	var it: Dictionary = Catalog.item(id)
	var name_t: String = str(it["name"])
	var sub: String = str(company.zone(str(company.plot(str(b.get("plot", ""))).get("zone", "")))["name"])
	var bars: Array = []
	var enter: Callable
	var up: Callable
	var up_text: String = ""
	var up_block: String = ""
	if b.has("factory"):
		var f: Dictionary = b["factory"]
		Plant.ensure(f)
		sub = "Nivel %d · %s" % [int(f["level"]), Perks.level_name(f)]
		var pr: Dictionary = Perks.production(company, f)
		bars.append(["Producción", float(pr["now"]) / float(pr["max"]), "%s / %s uds/min" % [_dec(float(pr["now"])), _dec(float(pr["max"]))], Color("ffbe1f")])
		bars.append(["Almacén", float(Perks.stored(company, f)) / float(Perks.storage(f)), "%d / %d" % [Perks.stored(company, f), Perks.storage(f)], Color("6db7f2")])
		var staff: Array[int] = _staff(f)
		bars.append(["Personal", float(staff[0]) / maxf(1.0, staff[1]), "%d / %d puestos" % [staff[0], staff[1]], Color("7ed58a")])
		bars.append(["Pedidos", float((f["orders"] as Array).size()) / float(company.max_orders(f)), "%d / %d" % [(f["orders"] as Array).size(), company.max_orders(f)], Color("c9a5f0")])
		Recycle.ensure(f)
		bars.append(["Residuos", Recycle.waste_total(f) / float(Recycle.cfg()["factory_capacity"]), "%d / %d %s" % [int(Recycle.waste_total(f)), int(Recycle.cfg()["factory_capacity"]), str(Recycle.waste_def(Recycle.waste_id(id))["name"]).to_lower()], Color("c79a68")])
		enter = func() -> void: app.show_factory(uid)
		up = func() -> void: app.show_factory(uid, "upgrade")
		if Plant.building(f):
			up_text = "obra: %s" % Plant.clock(Plant.build_left(company, f))
		elif int(f["level"]) < Plant.MAX_LEVEL:
			var secs: float = Plant.build_seconds(company, f)
			up_text = "%s · %s" % [fmt(Plant.factory_cost(company, f)), "al momento" if secs <= 0.0 else Plant.clock(secs)]
			up_block = Plant.factory_block(company, f)
		else:
			up_text = "nivel máximo"
	elif b.has("recycle"):
		var p: Dictionary = b["recycle"]
		sub = "Nivel %d · %s" % [int(p["level"]), Recycle.level_def(p)["text"]]
		bars.append(["Almacén", float(Recycle.stored(p)) / float(Recycle.capacity(p)), "%d / %d residuos" % [Recycle.stored(p), Recycle.capacity(p)], Color("c79a68")])
		bars.append(["Por vender", minf(1.0, Recycle.recovered_value(p) / 1000.0), "%s monedas" % fmt(Recycle.recovered_value(p)), Color("7ed58a")])
		enter = func() -> void: app.show_recycle(uid)
		up = enter
		up_text = fmt(Recycle.upgrade_cost(p)) if Recycle.upgrade_cost(p) >= 0 else "nivel máximo"
		up_block = Recycle.upgrade_block(company, p) if Recycle.upgrade_cost(p) >= 0 else ""
	elif b.has("cafe"):
		var k: Dictionary = b["cafe"]
		sub = "Nivel %d · %s" % [int(k["level"]), Cafe.level_def(k)["name"]]
		bars.append(["Clientes", float(Cafe.waiting(k)) / float(Cafe.queue_cap(k)), "%d / %d esperando" % [Cafe.waiting(k), Cafe.queue_cap(k)], Color("ffbe1f")])
		bars.append(["Valoración", float(k["rating"]) / 5.0, "%s de 5" % _dec(float(k["rating"])), Color("ff8fb8")])
		bars.append([str(Cafe.cfg(k).get("worker", "Camareros")), float((k["staff"] as Array).size()) / float(Cafe.staff_max(k)), "%d / %d" % [(k["staff"] as Array).size(), Cafe.staff_max(k)], Color("7ed58a")])
		enter = func() -> void: app.show_cafe(uid)
		up = enter
		up_text = fmt(Cafe.upgrade_cost(k)) if Cafe.upgrade_cost(k) >= 0 else "nivel máximo"
		up_block = Cafe.upgrade_block(company, k) if Cafe.upgrade_cost(k) >= 0 else ""
	elif b.has("port"):
		var hb: Dictionary = Harbor.boat(b)
		sub = "Nivel %d · %s" % [int(b["port"]["level"]), str(hb["name"]) if not hb.is_empty() else "sin barco"]
		if not hb.is_empty():
			bars.append(["Próximo barco", float(Harbor.boxes_in(b["port"]["orders"])) / float(hb["capacity"]), "%d / %d cajas" % [Harbor.boxes_in(b["port"]["orders"]), int(hb["capacity"])], Color("6db7f2")])
		bars.append(["En ruta", minf(1.0, (b["port"]["voyages"] as Array).size() / 6.0), "%d envíos" % (b["port"]["voyages"] as Array).size(), Color("ffbe1f")])
		enter = func() -> void: app.show_port(uid)
		up = func() -> void: app.show_port(uid, "upgrade")
		up_text = fmt(Harbor.upgrade_cost(b["port"])) if Harbor.upgrade_cost(b["port"]) >= 0 else "nivel máximo"
	elif b.has("rail"):
		var r: Dictionary = b["rail"]
		name_t = str(Railway.level_def(r)["name"])
		sub = "Nivel %d · %s" % [int(r["level"]), Railway.level_def(r)["text"]]
		bars.append(["Próximo tren", 1.0 - clampf((float(r["eta"]) - company.now()) / float(Railway.level_def(r)["every"]), 0.0, 1.0) if str(r["state"]) == "viaje" else 1.0,
				"llega en %s" % Plant.clock(maxf(0.0, float(r["eta"]) - company.now())) if str(r["state"]) == "viaje" else "en la terminal", Color("ffbe1f")])
		bars.append(["Importación", float(Harbor.boxes_in(r["orders"])) / float(Railway.capacity(r)), "%d / %d cajas" % [Harbor.boxes_in(r["orders"]), Railway.capacity(r)], Color("6db7f2")])
		bars.append(["Envíos listos", minf(1.0, Railway.ready_orders(company).size() / 6.0), "%d" % Railway.ready_orders(company).size(), Color("c9a5f0")])
		enter = func() -> void: app.show_rail(uid)
		up = func() -> void: app.show_rail(uid, "upgrade")
		if Railway.building(r):
			up_text = "obra: %s" % Plant.clock(maxf(0.0, float(r["build_until"]) - company.now()))
		elif Railway.upgrade_cost(r) >= 0:
			up_text = "%s · %s" % [fmt(Railway.upgrade_cost(r)), Plant.clock(float(Railway.cfg()["levels"][int(r["level"])]["build"]))]
			up_block = Railway.upgrade_block(company, r)
		else:
			up_text = "nivel máximo"
	var col: VBoxContainer = _sheet(name_t, sub, func() -> void: _open_info(b))
	var pic := Kit.hbox(0)
	pic.add_child(picture_of(b, 350))
	col.add_child(pic)
	for br: Array in bars:
		col.add_child(_stat_bar(str(br[0]), float(br[1]), str(br[2]), br[3]))
	if bars.is_empty():
		col.add_child(_para(str(it.get("desc", ""))))
	if up_block != "":
		var bl := _para("Para mejorar · " + up_block.trim_prefix("Falta: "))
		bl.label_settings.font_color = Color("a4552a")
		bl.label_settings.font_size = 18
		col.add_child(bl)
	if not enter.is_valid():
		return
	var row := Kit.hbox(14)
	var eb := Kit.button("ENTRAR", Kit.ORANGE, 28, 290, 88)
	eb.name = "Enter"
	eb.pressed.connect(enter)
	row.add_child(eb)
	var ub := Kit.button("MEJORAR\n%s" % up_text, Kit.GREEN if up_block == "" else Color("8d98b8"), 20, 290, 88)
	ub.name = "UpgradeSheet"
	ub.disabled = up_text == "nivel máximo"
	ub.pressed.connect(up)
	row.add_child(ub)
	col.add_child(row)


static func _dec(v: float) -> String:
	return ("%.1f" % v).replace(".", ",")


## [cubiertos, total] contando los robots como puesto cubierto.
func _staff(f: Dictionary) -> Array[int]:
	var on: int = 0
	var total: int = 0
	for s: String in Company.SECTIONS:
		for p: Dictionary in f["sections"][s]:
			total += 1
			on += 0 if (p["worker"] as Dictionary).is_empty() else 1
	return [on, total]


## Ventana con título, subtítulo y botones redondos de información y cerrar arriba a la derecha.
func _sheet(title_t: String, sub: String, info_cb: Callable = Callable()) -> VBoxContainer:
	var col := Kit.modal(ui, "")
	var head := Kit.hbox(12)
	var tv := Kit.vbox(0)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tl := Kit.text(title_t, 34, Kit.NAVY)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.custom_minimum_size = Vector2(430, 0)
	tv.add_child(tl)
	var sl := Kit.text(sub, 19, Color("5a648c"))
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sl.custom_minimum_size = Vector2(430, 0)
	tv.add_child(sl)
	head.add_child(tv)
	if info_cb.is_valid():
		var ib := Kit.button("i", Kit.BLUE, 32, 64, 64)
		ib.name = "Info"
		ib.pressed.connect(info_cb)
		head.add_child(ib)
	head.add_child(Kit.close_x(func() -> void: Kit.close_modals(ui)))
	col.add_child(head)
	return col


func _stat_bar(label: String, v: float, note: String, color: Color) -> Control:
	var row := Kit.hbox(10)
	var l := Kit.text(label, 20, Kit.NAVY)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size = Vector2(150, 0)
	row.add_child(l)
	var box := Control.new()
	box.custom_minimum_size = Vector2(440, 34)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := Kit.panel(Color("ddd6c6"), 17, 0, 0)
	(back.get_theme_stylebox("panel") as StyleBoxFlat).shadow_size = 0
	Kit.place(box, back, Vector2.ZERO, Vector2(440, 34))
	if v > 0.02:
		var fl := Kit.panel(color, 17, 0, 0)
		(fl.get_theme_stylebox("panel") as StyleBoxFlat).shadow_size = 0
		Kit.place(box, fl, Vector2.ZERO, Vector2(maxf(34.0, 440.0 * clampf(v, 0.0, 1.0)), 34))
	var t := Kit.text(note, 18, Kit.NAVY)
	Kit.place(box, t, Vector2.ZERO, Vector2(440, 34))
	row.add_child(box)
	return row


func _para(t: String, size: int = 20) -> Label:
	var l := Kit.text(t, size, Kit.NAVY)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(600, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


## Icono «i»: para qué sirve, cómo funciona, residuos y qué gana con el siguiente nivel.
func _open_info(b: Dictionary) -> void:
	Kit.close_modals(ui)
	var id: String = str(b["kind"])
	var it: Dictionary = Catalog.item(id)
	var col: VBoxContainer = _sheet("¿Qué hace?", str(it["name"]))
	var parts: Array = [["Para qué sirve", str(it.get("desc", ""))]]
	if b.has("factory"):
		var f: Dictionary = b["factory"]
		parts = [["Para qué sirve", "%s. %s" % [", ".join(Perks.kinds(f).map(func(k: int) -> String: return str(Catalog.product(k, id)["name"]))), it["desc"]]],
			["Cómo funciona", "1. Compras mercancía y llega un camión.\n2. Pasa por Recepción, Producción, Empaquetado y Expedición.\n3. Otro camión lleva el pedido y cobras.\nCada puesto lo juegas tú o lo cubre un trabajador."],
			["Residuos", "%s. %s" % [Recycle.waste_def(Recycle.waste_id(id))["name"], "Tu planta de reciclaje los recoge gratis." if not Recycle.plant_building(company).is_empty() else "Al llenarse el contenedor pagas la retirada: %s monedas por unidad." % _dec(float(Recycle.waste_def(Recycle.waste_id(id))["fee"]))]]]
		var lv: int = int(f["level"])
		if lv < Plant.MAX_LEVEL:
			var nx: Dictionary = Perks.level_def(id, lv + 1)
			parts.append(["Al subir a nivel %d · %s" % [lv + 1, nx["name"]], "%s.\n%s." % [nx["adds"], nx["text"]]])
		var ax: Array[String] = []
		for a: Dictionary in Perks.annexes(id):
			ax.append("%s (%s)" % [a["name"], "nivel %d" % Perks.annex_level(f, str(a["id"])) if Perks.annex_level(f, str(a["id"])) > 0 else "sin montar"])
		parts.append(["Patio", ", ".join(ax)])
	elif b.has("recycle"):
		parts.append(["Cómo funciona", "Un camión recoge gratis la basura de tus fábricas. La clasificas en la cinta (o la clasifica un trabajador) y vendes el material recuperado."])
		parts.append(["Nivel 5", "Compra residuos a fábricas externas. Los peligrosos te los pagan a ti."])
	elif b.has("cafe"):
		parts.append(["Cómo funciona", "Los clientes hacen cola solos. Atiéndelos tú en un turno (cobras propinas) o contrata gente para que sirva mientras no estás."])
		parts.append(["Ingredientes", "Con tu fábrica de Alimentación, la harina, la carne y las verduras te cuestan un 60 % menos."] if b["cafe"].has("shop") else ["Ingredientes", "Con tu fábrica de Alimentación, la leche y el zumo te cuestan un 60 % menos. Con la de Golosinas, los toppings y los granizados."])
		if int(b["cafe"]["level"]) < Cafe.MAX_LEVEL:
			parts.append(["Siguiente nivel · %s" % Cafe.cfg(b["cafe"])["levels"][int(b["cafe"]["level"])]["name"], str(Cafe.cfg(b["cafe"])["levels"][int(b["cafe"]["level"])]["text"])])
	elif b.has("port"):
		parts.append(["Cómo funciona", "Contrata un barco. Trae mercancía más barata y se lleva los pedidos de exportación, que pagan más."])
		parts.append(["Del barco al tren", "Con la terminal a nivel 3, cada barco trae además contenedores de otras empresas. Pásalos con la grúa a la fila «Al tren» y cobras cuando el tren los entrega."])
	elif b.has("rail"):
		parts.append(["Cómo funciona", "1. Compra a granel desde Recepción (20 cajas).\n2. Cuando llegue el tren, desvíalo a la vía de carga.\n3. Descarga y carga los contenedores: los camiones hacen el resto."])
		if int(b["rail"]["level"]) < Railway.MAX_LEVEL:
			var nl: Dictionary = Railway.cfg()["levels"][int(b["rail"]["level"])]
			parts.append(["Siguiente nivel · %s" % nl["name"], str(nl["text"])])
	var list := Kit.vbox(8)
	for p: Array in parts:
		var h := Kit.text(str(p[0]), 23, Color("c25b00"))
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		list.add_child(h)
		list.add_child(_para(str(p[1]), 19))
	col.add_child(list)
	var back := Kit.button("VOLVER", Kit.BLUE, 22, 220, 64)
	back.name = "InfoBack"
	back.pressed.connect(func() -> void: _open_building(b))
	var r := Kit.hbox(0)
	r.add_child(back)
	col.add_child(r)
