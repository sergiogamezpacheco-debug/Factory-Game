class_name Screen
extends Node3D
## Base de las pantallas: capa de interfaz, barra superior, navegación y ventanas comunes.

var app: App
var ui: Control
var cam: Camera3D
var company: Company
var _coins: Label
var _gems: Label
var _level: Label
var _xp: Bar
var _pending: bool = false


func _ready() -> void:
	company = Game.company
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	build()
	company.changed.connect(_on_changed)
	company.message.connect(toast)
	refresh()


func build() -> void:
	pass


func refresh() -> void:
	if _coins != null:
		_coins.text = _fmt(company.coins)
		_gems.text = str(company.gems)
		_level.text = "NIVEL %d · %s" % [company.level, title()]
		_xp.value = float(company.xp) / float(company.xp_needed())


func title() -> String:
	return ""


func screen_h() -> float:
	return get_viewport().get_visible_rect().size.y


func sp(p: Vector3) -> Vector2:
	return cam.unproject_position(p)


func toast(t: String) -> void:
	Kit.toast(ui, t)


func _on_changed() -> void:
	if not _pending:
		_pending = true
		call_deferred("_deferred_refresh")


func _deferred_refresh() -> void:
	_pending = false
	if is_inside_tree():
		refresh()


static func _fmt(n: int) -> String:
	var s: String = str(n)
	var out: String = ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out


# ---------------------------------------------------------------- barra superior y navegación
func top_bar() -> void:
	var bar := Kit.panel(Kit.BLUE, 0, 6, 8, Kit.BLUE_D, 0)
	var st: StyleBoxFlat = bar.get_theme_stylebox("panel")
	st.corner_radius_bottom_left = 26
	st.corner_radius_bottom_right = 26
	Kit.place(ui, bar, Vector2.ZERO, Vector2(720, 112))
	var row := Kit.hbox(10)
	bar.add_child(row)
	var logo := Kit.vbox(-14)
	logo.add_child(Kit.text("SORT", 38, Color("ffd21f"), 12, Color("8a1d22")))
	logo.add_child(Kit.text("FACTORY", 30, Color("ff5a3c"), 11, Kit.NAVY))
	logo.rotation_degrees = -4
	row.add_child(logo)
	var lv := Kit.vbox(6)
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level = Kit.text("", 17, Kit.WHITE, 6)
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_level.clip_text = true
	_level.custom_minimum_size = Vector2(150, 0)
	lv.add_child(_level)
	_xp = Bar.new(150, 18, Color("ffc21f"))
	lv.add_child(_xp)
	row.add_child(lv)
	_coins = _chip(row, "coin")
	_gems = _chip(row, "gem")


func _chip(row: HBoxContainer, kind: String) -> Label:
	var p := Kit.panel(Color("16306e"), 20, 0, 4)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var r := Kit.hbox(2)
	r.add_child(Kit.icon(kind, 34))
	var t := Kit.text("", 22, Kit.WHITE, 6)
	t.custom_minimum_size = Vector2(62 if kind == "coin" else 34, 0)
	r.add_child(t)
	p.add_child(r)
	row.add_child(p)
	return t


func nav(active: int) -> void:
	var bar := Kit.panel(Kit.BLUE, 0, 0, 0, Kit.BLUE_D, 0)
	Kit.place(ui, bar, Vector2(0, screen_h() - 112), Vector2(720, 112))
	var row := Kit.hbox(0)
	bar.add_child(row)
	var items: Array = [["tree", "MAPA"], ["station_red", "FÁBRICA"], ["box", "PEDIDOS"], ["truck", "SOCIOS"], ["gear", "MERCADO"]]
	for i: int in items.size():
		var cell := Kit.panel(Color("5aa0ff") if i == active else Color(0, 0, 0, 0), 0, 0, 2)
		(cell.get_theme_stylebox("panel") as StyleBoxFlat).shadow_size = 0
		cell.custom_minimum_size = Vector2(144, 112)
		var col := Kit.vbox(-2)
		col.add_child(Kit.thumb(items[i][0], 60, 0.5, 25.0))
		col.add_child(Kit.text(items[i][1], 19, Kit.WHITE, 6))
		cell.add_child(col)
		cell.name = "Nav%d" % i
		Kit.tappable(cell, _nav_pressed.bind(i))
		row.add_child(cell)


func _nav_pressed(i: int) -> void:
	match i:
		0:
			app.show_map()
		1:
			if company.has_factory():
				app.show_factory()
			else:
				toast("Primero construye tu fábrica en el mapa")
		2:
			open_orders()
		3:
			open_partners()
		4:
			toast("El mercado entre jugadores llegará en una fase posterior")


# ---------------------------------------------------------------- ventanas comunes
func open_buy() -> void:
	if not company.has_factory():
		return
	Kit.close_modals(ui)
	var s: Dictionary = company.supplier()
	var col := Kit.modal(ui, "Comprar mercancía")
	col.add_child(Kit.text("%s · calidad %s" % [s["name"], s["quality"]], 24, Kit.NAVY))
	col.add_child(Kit.text("Lote de %d unidades sin clasificar" % int(s["lot"]), 22, Kit.NAVY))
	col.add_child(Kit.text("Precio hoy: %.1f por unidad (varía ±%d %%)" % [company.price_now, int(float(s["variation"]) * 100)], 22, Kit.NAVY))
	col.add_child(Kit.text("Fiabilidad %d %%: a veces llega incompleto y solo pagas lo que llega" % int(float(s["reliability"]) * 100), 18, Color("5a648c")))
	col.add_child(Kit.text("En almacén: %d unidades" % company.stock, 22, Kit.NAVY))
	var row := Kit.hbox(14)
	var buy := Kit.button("COMPRAR · %d" % company.lot_quote(), Kit.GREEN, 28, 320)
	buy.name = "Buy"
	buy.disabled = company.coins < company.lot_quote()
	buy.pressed.connect(func() -> void:
		var r: Dictionary = company.buy_lot()
		Kit.close_modals(ui)
		if r["ok"]:
			if int(r["delivered"]) < int(r["lot"]):
				toast("Han llegado %d de %d unidades · pagas %d" % [r["delivered"], r["lot"], r["cost"]])
			else:
				toast("Lote completo: %d unidades por %d monedas" % [r["delivered"], r["cost"]])
		else:
			toast(r["reason"]))
	row.add_child(buy)
	row.add_child(_close_button())
	col.add_child(row)


func open_orders() -> void:
	if not company.has_factory():
		toast("Primero construye tu fábrica en el mapa")
		return
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Pedidos de clientes")
	col.add_child(Kit.text("Envío con %s" % company.logistics()["name"], 20, Color("5a648c")))
	for i: int in company.orders.size():
		var o: Dictionary = company.orders[i]
		var p := Kit.panel(Kit.WHITE, 18, 4, 10)
		var row := Kit.hbox(10)
		var info := Kit.vbox(2)
		var name_l := Kit.text(str(o["client"]), 22, Kit.NAVY)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		info.add_child(name_l)
		var needs := Kit.hbox(6)
		needs.alignment = BoxContainer.ALIGNMENT_BEGIN
		for k: int in 4:
			var q: int = int(o["need"][k])
			if q > 0:
				needs.add_child(Kit.thumb(str(Catalog.product(k)["model"]), 44))
				needs.add_child(Kit.text("%d/%d" % [mini(company.products[k], q), q], 20, Kit.NAVY if company.products[k] >= q else Kit.RED))
		info.add_child(needs)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var b := Kit.button("ENVIAR\n%d" % company.order_value(o), Kit.GREEN, 20, 130, 80)
		b.name = "Ship%d" % i
		b.disabled = not company.can_ship(i)
		b.pressed.connect(func() -> void:
			company.ship(i)
			open_orders())
		row.add_child(b)
		p.add_child(row)
		col.add_child(p)
	if not company.shipments.is_empty():
		for s: Dictionary in company.shipments:
			var left: int = maxi(0, int(float(s["eta"]) - company.now()))
			col.add_child(Kit.text("Camión hacia %s · llega en %d s" % [s["client"], left], 20, Kit.NAVY))
	col.add_child(Kit.text("Clasifica mercancía en los puestos para tener productos", 18, Color("5a648c")))
	var row2 := Kit.hbox(0)
	row2.add_child(_close_button())
	col.add_child(row2)


func open_partners() -> void:
	if not company.has_factory():
		toast("Elegirás proveedor y logística al construir la fábrica")
		return
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Proveedor y logística")
	var list := Kit.vbox(12)
	list.add_child(Kit.text("Proveedor de mercancía", 26, Kit.NAVY))
	for s: Dictionary in Catalog.data()["suppliers"]:
		list.add_child(supplier_card(s, str(s["id"]) == company.supplier_id, func() -> void:
			company.change_partners(str(s["id"]), "")
			open_partners()))
	list.add_child(Kit.text("Empresa de logística", 26, Kit.NAVY))
	for l: Dictionary in Catalog.data()["logistics"]:
		list.add_child(logistics_card(l, str(l["id"]) == company.logistics_id, func() -> void:
			company.change_partners("", str(l["id"]))
			open_partners()))
	col.add_child(Kit.scroll(list, minf(860.0, screen_h() - 360.0)))
	var row := Kit.hbox(0)
	row.add_child(_close_button())
	col.add_child(row)


func supplier_card(s: Dictionary, selected: bool, on_pick: Callable) -> Control:
	var p := Kit.panel(Kit.WHITE, 18, 4, 12, Kit.GREEN if selected else Color("d0d7e6"), 4)
	var col := Kit.vbox(6)
	var head := Kit.hbox(10)
	head.add_child(Kit.text(str(s["name"]), 26, Kit.NAVY))
	var badge := Kit.panel(Color("ffbe1f") if s["quality"] != "Normal" else Color("9aa7c7"), 12, 0, 4)
	badge.add_child(Kit.text("Calidad " + str(s["quality"]), 18, Kit.WHITE, 5))
	head.add_child(badge)
	col.add_child(head)
	col.add_child(Kit.attr("Calidad", (float(s["quality_mult"]) - 0.8) / 0.8, Color("ffbe1f"), "x%.1f venta" % float(s["quality_mult"])))
	col.add_child(Kit.attr("Precio", float(s["unit_price"]) / 9.0, Kit.RED, "%.1f/ud" % float(s["unit_price"])))
	col.add_child(Kit.attr("Estabilidad", 1.0 - float(s["variation"]) / 0.3, Kit.BLUE, "±%d %%" % int(float(s["variation"]) * 100)))
	col.add_child(Kit.attr("Fiabilidad", float(s["reliability"]), Kit.GREEN, "%d %%" % int(float(s["reliability"]) * 100)))
	if selected:
		col.add_child(Kit.text("✔ Elegido", 22, Color("2a8a3a")))
	else:
		var b := Kit.button("ELEGIR", Kit.ORANGE, 22, 200, 60)
		b.name = "Pick_" + str(s["id"])
		b.pressed.connect(on_pick)
		var r := Kit.hbox(0)
		r.add_child(b)
		col.add_child(r)
	p.add_child(col)
	return p


func logistics_card(l: Dictionary, selected: bool, on_pick: Callable) -> Control:
	var p := Kit.panel(Kit.WHITE, 18, 4, 12, Kit.GREEN if selected else Color("d0d7e6"), 4)
	var col := Kit.vbox(6)
	col.add_child(Kit.text(str(l["name"]), 26, Kit.NAVY))
	col.add_child(Kit.attr("Rapidez", 1.0 - float(l["time"]) / 180.0, Kit.BLUE, "%d s" % int(l["time"])))
	col.add_child(Kit.attr("Eficacia", float(l["efficacy"]), Kit.GREEN, "%d %% intacto" % int(float(l["efficacy"]) * 100)))
	col.add_child(Kit.attr("Tarifa", float(l["fee"]) / 20.0, Kit.RED, "%d/envío" % int(l["fee"])))
	if selected:
		col.add_child(Kit.text("✔ Elegida", 22, Color("2a8a3a")))
	else:
		var b := Kit.button("ELEGIR", Kit.ORANGE, 22, 200, 60)
		b.name = "Pick_" + str(l["id"])
		b.pressed.connect(on_pick)
		var r := Kit.hbox(0)
		r.add_child(b)
		col.add_child(r)
	p.add_child(col)
	return p


func _close_button() -> Button:
	var b := Kit.button("CERRAR", Kit.BLUE, 24, 200, 64)
	b.name = "Close"
	b.pressed.connect(func() -> void: Kit.close_modals(ui))
	return b
