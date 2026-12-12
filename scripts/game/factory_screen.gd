class_name FactoryScreen
extends Screen
## Interior de una fábrica: Recepción → Producción → Empaquetado → Expedición.
## Empieza sin trabajadores; cada sección tiene sus puestos según el nivel de la fábrica.

const SPOTS: Dictionary = {
	"recepcion": Vector3(-4.4, 0, -5.2),
	"produccion": Vector3(-4.4, 0, 1.6),
	"empaquetado": Vector3(4.4, 0, 1.6),
	"expedicion": Vector3(4.4, 0, -5.2),
}
const ZONE_COLORS: Dictionary = {"recepcion": Color("b4bbc8"), "produccion": Color("f3d29a"), "empaquetado": Color("ecd7ae"), "expedicion": Color("c9ced8")}

var uid: int = -1
var open_panel: String = ""
var b: Dictionary
var f: Dictionary
var plan: Node3D
var dyn: Node3D
var cards: Control
var _anim: float = 0.0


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
	plan = Node3D.new()
	add_child(plan)
	plan.rotation.y = deg_to_rad(12.0)
	Build.slab(plan, Vector3(80, 0.3, 80), Vector3(0, -0.32, 0), Color("74bf55"))
	Build.slab(plan, Vector3(18, 0.14, 18), Vector3(0, -0.06, -1.6), Color("d9c6a0"))
	for s: String in SPOTS:
		Build.slab(plan, Vector3(7.6, 0.15, 6.0), SPOTS[s] + Vector3(0, -0.055, 0), ZONE_COLORS[s])
	# Marcas amarillas de pasillo
	Build.slab(plan, Vector3(0.18, 0.02, 16.0), Vector3(0, 0.03, -1.6), Color("ffc928"))
	Build.slab(plan, Vector3(16.0, 0.02, 0.18), Vector3(0, 0.03, -1.8), Color("ffc928"))
	# Muros, columnas y ventanales
	Build.wall(plan, Vector2(-9, -10.6), Vector2(-6.4, -10.6), 3.0, Color("f4e6cc"), col)
	Build.wall(plan, Vector2(-2.4, -10.6), Vector2(2.4, -10.6), 3.0, Color("f4e6cc"), col)
	Build.wall(plan, Vector2(6.4, -10.6), Vector2(9, -10.6), 3.0, Color("f4e6cc"), col)
	Build.wall(plan, Vector2(-9, -10.6), Vector2(-9, 7.4), 1.6, Color("f4e6cc"), col)
	Build.wall(plan, Vector2(9, -10.6), Vector2(9, 7.4), 1.2, Color("f4e6cc"), col)
	Build.wall(plan, Vector2(-9, 7.4), Vector2(9, 7.4), 0.7, Color("f4e6cc"), col)
	for x: float in [-9.0, -3.0, 3.0, 9.0]:
		Build.slab(plan, Vector3(0.5, 3.6, 0.5), Vector3(x, 0, -10.6), Color("8e98ae"))
	for x: float in [-4.4, 4.4]:
		Build.slab(plan, Vector3(3.0, 1.0, 0.1), Vector3(x, 1.8, -10.35), Color("a8e4ff"))
	for x: float in [-6.0, 0.0, 6.0]:
		for z: float in [-6.0, 1.0]:
			Build.slab(plan, Vector3(1.4, 0.12, 0.3), Vector3(x, 4.2, z), Color("fff7c2"))
	# Atrezo
	Kit.m3("truck", plan, Vector3(-4.4, 0, -13.6), 0.9, PI / 2)
	Kit.m3("truck", plan, Vector3(4.4, 0, -13.6), 0.9, PI / 2)
	Kit.m3("rack", plan, Vector3(-7.6, 0, -2.2), 0.9, PI / 2)
	Kit.m3("rack", plan, Vector3(7.6, 0, -2.2), 0.9, -PI / 2)
	Kit.m3("forklift", plan, Vector3(0.9, 0, -3.6), 0.9, -1.0)
	for x: float in [-8.4, -7.9, -7.4]:
		Build.slab(plan, Vector3(0.45, 1.6, 0.4), Vector3(x, 0, 6.6), Color("8a94a8"))
	Build.slab(plan, Vector3(0.25, 0.6, 0.25), Vector3(8.5, 0, 6.6), Color("e8494f"))
	Build.slab(plan, Vector3(0.25, 0.6, 0.25), Vector3(-8.6, 0, -9.8), Color("e8494f"))
	for p: Vector3 in [Vector3(11, 0, 4), Vector3(11.5, 0, -6), Vector3(-11, 0, 5), Vector3(-11.4, 0, -6), Vector3(3, 0, 10), Vector3(-5, 0, 9.8)]:
		Kit.m3("tree", plan, p, 1.3, p.x)
	_machines()
	dyn = Node3D.new()
	plan.add_child(dyn)
	cam = Build.ortho_camera(self, Vector3(0, 0, -1.6), 19.5, 45.0, 52.0, -0.6)
	cards = Control.new()
	cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(cards)
	top_bar()
	var head := Kit.panel(Color(str(company.ftype(f)["color"])), 16, 4, 6)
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


func _machines() -> void:
	var p: Vector3 = SPOTS["produccion"]
	match ptype():
		"alimentacion":
			Kit.m3("station_blue", plan, p + Vector3(-2.2, 0, -1.4), 0.9, 0.0)
			Kit.m3("conveyor", plan, p + Vector3(0.0, 0, -1.4), 0.8, 0.0)
			for n: int in 4:
				Kit.m3(product_model(n), plan, p + Vector3(-0.9 + n * 0.6, 0.62, -1.4), 0.9)
		"golosinas":
			Kit.m3("stove", plan, p + Vector3(-1.8, 0, -1.4), 0.9, 0.0)
			Kit.m3("pot", plan, p + Vector3(-1.8, 0.92, -1.4), 0.7, 0.0)
			Kit.box3(plan, Vector3(3.0, 0.85, 1.2), p + Vector3(1.2, 0.42, -1.4), Color("8a94a8"))
			Kit.m3("mold_tray", plan, p + Vector3(1.2, 0.85, -1.4), 0.7, 0.0)
			for n: int in 3:
				Kit.m3(product_model(n % 4), plan, p + Vector3(0.6 + n * 0.5, 1.0, -1.4), 0.8)
		"jugueteria":
			Kit.box3(plan, Vector3(4.0, 0.85, 1.4), p + Vector3(0, 0.42, -1.4), Color("d98f45"))
			Kit.box3(plan, Vector3(4.1, 0.08, 1.5), p + Vector3(0, 0.88, -1.4), Color("e8b98a"))
			Kit.m3("toy_car_blue", plan, p + Vector3(-1.0, 0.92, -1.4), 0.9, 0.3)
			Kit.m3("toy_teddy", plan, p + Vector3(0.4, 0.92, -1.4), 0.9, -0.2)
			Kit.m3("toy_blocks", plan, p + Vector3(1.4, 0.92, -1.4), 0.9)
	var e: Vector3 = SPOTS["empaquetado"]
	Kit.box3(plan, Vector3(3.2, 0.85, 2.0), e + Vector3(0, 0.42, -1.4), Color("8a94a8"))
	Kit.m3("open_box", plan, e + Vector3(0, 0.85, -1.4), 0.45)
	Kit.m3("tape_roll", plan, e + Vector3(1.9, 0, -0.4), 0.8)
	Kit.m3("conveyor", plan, Vector3(0.0, 0, 1.6 - 1.4), 0.7, 0.0)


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
	return sp(plan.to_global(local))


func _build_dynamic() -> void:
	var r: Vector3 = SPOTS["recepcion"]
	for i: int in clampi(int(f["incoming"]), 0, 8):
		Kit.m3("box_dent" if i < int(f["defects"]) else "box", dyn, r + Vector3(-2.6 + (i % 4) * 0.9, 0, -1.8 + (i / 4) * 0.9), 0.9, 0.2 * i)
	for i: int in clampi(int(ceil(int(f["stock"]) / 9.0)), 0, 4):
		Kit.m3("pallet_stack", dyn, r + Vector3(1.4 + (i % 2) * 1.5, 0, -1.8 + (i / 2) * 1.6), 0.7)
	var pr: Vector3 = SPOTS["produccion"]
	var shown: int = 0
	for k: int in 4:
		for n: int in mini(int(f["products"][k]), 3):
			Kit.m3(product_model(k), dyn, pr + Vector3(-2.8 + shown * 0.5, 0, 1.6), 0.9)
			shown += 1
	var ex: Vector3 = SPOTS["expedicion"]
	for i: int in company.packed_orders(f).size():
		Kit.m3("box", dyn, ex + Vector3(-1.6 + i * 1.0, 0, -0.6), 1.1, 0.2 * i)
	for s: String in Company.SECTIONS:
		var list: Array = f["sections"][s]
		for i: int in list.size():
			var spot: Vector3 = SPOTS[s] + Vector3(-1.4 + i * 1.4, 0, 1.2 if s != "produccion" else 0.2)
			if (list[i]["worker"] as Dictionary).is_empty():
				Kit.m3("slot_marker", dyn, spot + Vector3(0, 0.02, 0), 0.8)
			else:
				Kit.m3("worker_work", dyn, spot, 1.0, PI)


func _process(delta: float) -> void:
	_anim += delta
	if _anim < 1.3 or dyn == null:
		return
	_anim = 0.0
	if not (f["sections"]["produccion"][0]["worker"] as Dictionary).is_empty() and int(f["stock"]) > 0:
		var p: Vector3 = SPOTS["produccion"]
		var item: Node3D = Kit.m3(product_model(randi() % 4), plan, p + Vector3(-1.2, 0.6, -1.4), 0.8)
		var tw := item.create_tween()
		tw.tween_property(item, "position:x", p.x + 1.2, 1.1)
		tw.tween_callback(item.queue_free)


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
		var hired: int = 0
		for p: Dictionary in list:
			if not (p["worker"] as Dictionary).is_empty():
				hired += 1
		var playable: bool = company.can_play(f, s)
		var border: Color = Kit.ORANGE if playable else (Kit.GREEN if hired > 0 else Color("8d98b8"))
		var card := Kit.panel(Kit.WHITE, 16, 5, 8, border, 4)
		var col := Kit.vbox(2)
		col.add_child(Kit.text(Company.SECTION_NAMES[s].to_upper(), 18, Color("5a648c")))
		col.add_child(Kit.text(_status(s), 19, Kit.NAVY))
		col.add_child(Kit.text("Puestos %d/%d ocupados" % [hired, list.size()], 16, Color("5a648c")))
		if playable:
			col.add_child(Kit.text("▶ JUGAR", 22, Color("d97a00")))
		elif hired == 0:
			col.add_child(Kit.text("Contratar ▶", 20, Color("2f74d8")))
		card.add_child(col)
		card.name = "Card_" + s
		Kit.tappable(card, open_section.bind(s))
		cards.add_child(card)
		card.reset_size()
		var size: Vector2 = card.get_combined_minimum_size()
		var at: Vector2 = _w(SPOTS[s] + Vector3(0, 3.0, -0.4))
		card.position = Vector2(clampf(at.x - size.x / 2.0, 6.0, 714.0 - size.x), at.y - size.y)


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
