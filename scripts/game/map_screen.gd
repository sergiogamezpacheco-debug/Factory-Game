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
	"ayuntamiento": "Primero construye el ayuntamiento",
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
var catalog_b: Control
## Los dos botones de abajo: PEDIDOS y CONSTRUIR. Se esconden con un edificio elegido.
var corners: Control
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
	var north: float = float(company.map_def()["north"]) * cell_size()
	rig.bounds = Rect2(-half(), -half() + north, half() * 2.0, half() * 2.0 - north)
	rig.on_tap = _tap
	tags = Control.new()
	tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(tags)
	rig.on_change = _layout_tags
	rig.apply()
	top_bar()
	corners = Control.new()
	corners.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(corners)
	var y: float = screen_h() - 204.0
	var ob := _orders_btn(164, Vector2(534 if Options.left_hand else 22, y))
	ob.reparent(corners)
	catalog_b = round_btn("Catalog", 164, "worker_work", Kit.GREEN, "CONSTRUIR", "", open_catalog)
	Kit.place(corners, catalog_b, Vector2(22 if Options.left_hand else 534, y))
	_build_place_bar()
	desk = TownDesk.new()
	ui.add_child(desk)
	desk.setup(self)
	var tt := Timer.new()
	tt.wait_time = 5.0
	tt.autostart = true
	tt.timeout.connect(_show_pay)
	add_child(tt)
	if company.pending_note != "":
		toast(company.pending_note)
		company.pending_note = ""
	if not company.week_report.is_empty() and not App.in_test():
		biz.week_report.call_deferred()
		company.away = {}
	elif not company.away.is_empty():
		_welcome.call_deferred(company.away)
		company.away = {}
	if open_catalog_on_start:
		open_catalog.call_deferred()


var desk: TownDesk


func _book_cards(col: VBoxContainer) -> void:
	desk.cards(col)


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
		desk.update())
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
	col.add_child(Kit.text("Está en la caja de cada edificio: tócalos para cobrar", 18, Color("5a648c")))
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
		if company.zone_open(str(pl["zone"])) and (str(pl.get("kind", "")) != "barrio" or not Hood.hall(company).is_empty()):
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
			_open_building(company.factory_by_uid(int(hit["uid"])))
			return
	var occ: Dictionary = company.occupied()
	if occ.has(cell) and int(occ[cell]) > 0:
		_open_building(company.factory_by_uid(int(occ[cell])))
		return
	var had: bool = ui.get_node_or_null("BuildingBar") != null
	Kit.close_modals(ui)
	var hb: Rect2i = world.season._hub()
	if hb.has_point(cell):
		if company.has_factory():
			if cell.x >= hb.get_center().x:
				app.show_bank()
			else:
				app.show_company()
		return
	for hr: Array in company.map_def()["homes"]:
		if Company.rect_of(hr).has_point(cell):
			var town: Dictionary = Hood.hall(company)
			if town.is_empty():
				toast("Construye el ayuntamiento para que lleguen vecinos" if company.zone_open("barrio") else "El barrio se abre en el nivel %d" % int(company.zone("barrio")["level"]))
			elif not had:
				_open_building(town)
			return
	var pl: Dictionary = company.plot_at(cell)
	if not pl.is_empty() and not had:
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
	return {"grande": "parcela grande (8×6)", "pequena": "parcela pequeña", "reciclaje": "parcela de la planta de reciclaje", "logistica": "parcela del centro logístico", "tren": "descampado junto a la vía", "puerto": "muelle del puerto", "barrio": "parcela para tiendas y servicios", "ayuntamiento": "solar del ayuntamiento"}.get(kind, kind)


func _plot_kind_text(id: String) -> String:
	if id in Company.SPECIAL:
		return "parcela propia"
	if bool(Catalog.item(id).get("town", false)):
		return "parcela del barrio"
	var s: Array = Catalog.item(id)["size"]
	return "parcela grande" if maxi(int(s[0]), int(s[1])) > 3 or mini(int(s[0]), int(s[1])) > 3 or Catalog.is_factory(id) else "parcela pequeña o grande"


# ---------------------------------------------------------------- catálogo
func open_catalog(tab: String = "fabricas") -> void:
	if placing != "":
		_cancel()
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Construir")
	var tabs := Kit.hbox(8)
	for tdef: Array in [["mejorar", "MEJORAR"], ["fabricas", "FÁBRICAS"], ["infra", "TIENDAS Y MÁS"]]:
		var tb := Kit.button(tdef[1], Kit.BLUE if tdef[0] == tab else Color("8d98b8"), 20, 200, 60)
		tb.name = "Tab_" + str(tdef[0])
		var tid: String = tdef[0]
		tb.pressed.connect(func() -> void: open_catalog(tid))
		tabs.add_child(tb)
	col.add_child(tabs)
	if tab == "mejorar":
		_upgrade_list(col)
		return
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


## Todos tus edificios con lo que cuesta subirlos; los que están en obras, arriba.
func _upgrade_list(col: VBoxContainer) -> void:
	var list := Kit.vbox(8)
	var rows: Array = []
	for b: Dictionary in company.buildings:
		if Biz.level_of(b) > 0:
			var p: Dictionary = biz.plan(b)
			rows.append([0 if float(p["left"]) > 0.0 else (1 if str(p["block"]) == "" and int(p["cost"]) >= 0 else (2 if int(p["cost"]) >= 0 else 3)), b, p])
	rows.sort_custom(func(x: Array, y: Array) -> bool: return int(x[0]) < int(y[0]) or int(x[0]) == int(y[0]) and int(x[2]["cost"]) < int(y[2]["cost"]))
	for e: Array in rows:
		var b: Dictionary = e[1]
		var p: Dictionary = e[2]
		var pn := Kit.panel(Kit.WHITE, 20, 4, 9, [Kit.ORANGE, Kit.GREEN, Color("c9d1e2"), Color("c9d1e2")][int(e[0])], 3)
		var r := Kit.hbox(12)
		r.add_child(picture(str(b["kind"]), 80))
		var v := Kit.vbox(3)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(left_text("%s · Nivel %d" % [Biz.name_of(b), Biz.level_of(b)], 23, Kit.NAVY, 0, true))
		var why: String = str(p["block"]).trim_prefix("Falta: ")
		v.add_child(left_text("En obras: %s" % Plant.clock(float(p["left"])) if int(e[0]) == 0 else ("Nivel máximo" if int(e[0]) == 3 else (why.replace("Monedas: %d" % int(p["cost"]), "Te faltan monedas") if why != "" else "Siguiente: %s" % str(p.get("name", "")))), 18, Color("5a648c"), 340))
		r.add_child(v)
		var bt := Kit.button(["VER", fmt(int(p["cost"])), fmt(int(p["cost"])), "MÁX."][int(e[0])], [Color("8b3fd1"), Kit.GREEN, Color("8d98b8"), Color("8d98b8")][int(e[0])], 23, 150, 66)
		bt.name = "Up_%d" % int(b["uid"])
		bt.disabled = int(e[0]) == 3
		bt.pressed.connect(func() -> void: biz.upgrade(b))
		r.add_child(bt)
		pn.add_child(r)
		list.add_child(pn)
	if rows.is_empty():
		list.add_child(Kit.text("Todavía no tienes nada que mejorar", 22, Kit.NAVY))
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
			var need_hall: bool = Hood.hall(company).is_empty() and bool(it.get("town", false))
			var have: bool = not Catalog.is_factory(id) and company.buildings.any(func(b2: Dictionary) -> bool: return str(b2["kind"]) == id)
			col.add_child(Kit.text("Ya lo tienes" if have else "Primero construye el ayuntamiento" if need_hall else "No queda parcela libre para esto en tus distritos", 16, Kit.RED))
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
	if not b.has("factory") and not b.has("rail") and not b.has("cafe") and not b.has("hall") and not b.has("school") and not b.has("fire"):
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
	Kit.place(ui, place_bar, Vector2(40, screen_h() - 210))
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
	corners.visible = false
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
	corners.visible = true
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


## Tocar un edificio: cobra su caja y saca su barra, siempre con los mismos botones y en el mismo orden.
func _open_building(b: Dictionary) -> void:
	if b.is_empty():
		return
	Kit.close_modals(ui)
	var got: bool = company.till_ready(b) and _collect(b)
	if b.has("factory") and Plant.building(b["factory"]) and not got:
		desk.works(b, func() -> void: biz.info(b))
		return
	var o := Control.new()
	o.name = "BuildingBar"
	o.add_to_group("modal")
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	o.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(o)
	corners.visible = false
	tags.visible = false
	o.tree_exiting.connect(func() -> void:
		corners.visible = placing == ""
		tags.visible = true)
	var h: float = screen_h()
	var lv: int = Biz.level_of(b)
	Kit.place(o, Kit.text(Biz.name_of(b) + (" · Nivel %d" % lv if lv > 0 else ""), 36, Kit.WHITE, 12), Vector2(0, h - 312.0), Vector2(720, 44))
	var st := Kit.text(biz.status(b), 23, Color("ffe27a"), 9)
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	st.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	Kit.place(o, st, Vector2(40, h - 268.0), Vector2(640, 32))
	var list: Array = [["Info", "=i", Kit.BLUE, "INFO", func() -> void: biz.info(b)]]
	if lv > 0:
		var p: Dictionary = biz.plan(b)
		list.append(["UpgradeSheet", "=▲", Kit.GREEN if str(p["block"]) == "" and int(p["cost"]) >= 0 else Color("8d98b8"), "MEJORAR", func() -> void: biz.upgrade(b), "MÁX." if int(p["cost"]) < 0 else fmt(int(p["cost"]))])
	if b.has("school"):
		list.append(["Courses", "b_escuela", Kit.ORANGE, "CURSOS", func() -> void: biz.courses(b)])
	elif b.has("fire"):
		list.append(["Alert", "b_bomberos", Kit.RED if FireHouse.ready(company) else Color("8d98b8"), "SALIR", func() -> void: biz.alert(b)])
	elif lv > 0 and not b.has("hall"):
		list.append(["Crew", "worker_idle", Color("8b3fd1"), "EQUIPO", func() -> void: biz.team(b)])
		list.append(["Enter", "b_" + str(b["kind"]), Kit.ORANGE, "ENTRAR", func() -> void: biz.enter(b)])
	var d: float = 146.0
	var gap: float = 22.0
	var x: float = (720.0 - list.size() * d - (list.size() - 1) * gap) / 2.0
	for i: int in list.size():
		var e: Array = list[i]
		var bt := round_btn(str(e[0]), d, str(e[1]), e[2], str(e[3]), "", e[4])
		Kit.place(o, bt, Vector2(x + i * (d + gap), h + 30.0))
		bt.create_tween().tween_property(bt, "position:y", h - 186.0, 0.22).set_delay(i * 0.03).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if e.size() > 5:
			var cp := Kit.panel(Color("16224d"), 14, 0, 4)
			var ch := Kit.hbox(4)
			if str(e[5]) != "MÁX.":
				ch.add_child(Kit.icon("coin", 24))
			ch.add_child(Kit.text(str(e[5]), 20, Kit.WHITE))
			cp.add_child(ch)
			Kit.place(bt, cp, Vector2(10, -18), Vector2(126, 0))
			_through(cp)


## Cobra la caja: las monedas salen del edificio y vuelan hasta el contador.
func _collect(b: Dictionary) -> bool:
	coin_from = sp(rect_center(company.brect(b)) + Vector3(0, 3.0, 0))
	var n: int = company.collect(int(b["uid"]))
	if n <= 0:
		return false
	Sfx.play("cash")
	Sfx.vibrate(25)
	var l := Kit.text("+%s" % fmt(n), 44, Color("ffd21f"), 12)
	l.z_index = 30
	Kit.place(ui, l, coin_from - Vector2(120, 60), Vector2(240, 54))
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 90.0, 0.9)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.6)
	tw.tween_callback(l.queue_free)
	if life != null:
		life._update_icon(int(b["uid"]))
	return true


static func _dec(v: float) -> String:
	return Biz.dec(v)
