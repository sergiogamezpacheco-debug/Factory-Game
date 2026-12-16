class_name Screen
extends Node3D
## Base de las pantallas: capa de interfaz, barra superior, navegación y fichas comunes.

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
		_coins.text = fmt(company.coins)
		_gems.text = str(company.gems)
		_level.text = "NIVEL %d · %s" % [company.level, title()]
		_xp.value = float(company.xp) / float(company.xp_needed())
		Sfx.watch(company.level, company.coins)


func title() -> String:
	return ""


func screen_h() -> float:
	return get_viewport().get_visible_rect().size.y


func sp(p: Vector3) -> Vector2:
	return cam.unproject_position(p)


func toast(t: String) -> void:
	Sfx.play("notify")
	Kit.toast(ui, t)


func _on_changed() -> void:
	if not _pending:
		_pending = true
		call_deferred("_deferred_refresh")


func _deferred_refresh() -> void:
	_pending = false
	if is_inside_tree():
		refresh()


static func fmt(n: int) -> String:
	var s: String = str(absi(n))
	var out: String = ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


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
	_level.custom_minimum_size = Vector2(110, 0)
	lv.add_child(_level)
	_xp = Bar.new(110, 18, Color("ffc21f"))
	lv.add_child(_xp)
	row.add_child(lv)
	_coins = _chip(row, "coin")
	_gems = _chip(row, "gem")
	var gear := Button.new()
	gear.name = "Settings"
	gear.flat = true
	gear.custom_minimum_size = Vector2(52, 52)
	gear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gi := Kit.icon("gear", 46)
	gi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gear.add_child(gi)
	gear.pressed.connect(open_settings)
	row.add_child(gear)


## Ajustes: modo pruebas para desbloquear todo y conseguir monedas.
func open_settings() -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Ajustes")
	var d := Kit.text("Desbloquea todas las fábricas, infraestructuras, barcos y zonas del mapa sin esperar a subir de nivel.", 19, Color("5a648c"))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(600, 0)
	col.add_child(d)
	var on: bool = company.unlock_all
	var ub := Kit.button("DESBLOQUEADO TODO ✔ (QUITAR)" if on else "DESBLOQUEAR TODO", Kit.GREEN if not on else Color("8d98b8"), 22, 520, 74)
	ub.name = "UnlockAll"
	ub.pressed.connect(func() -> void:
		company.set_unlock_all(not company.unlock_all)
		Game.save()
		Kit.close_modals(ui)
		app.show_map())
	col.add_child(ub)
	col.add_child(Kit.text("Sonido", 24, Kit.NAVY))
	var tr := Kit.hbox(8)
	for td: Array in Sfx.TRACKS + [["off", "Sin música"]]:
		var tid: String = td[0]
		var on_t: bool = Sfx.track == tid
		var tb := Kit.button(td[1], Kit.BLUE if on_t else Color("8d98b8"), 17, 0, 60)
		tb.name = "Track_" + tid
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(func() -> void:
			Sfx.set_track(tid)
			open_settings())
		tr.add_child(tb)
	col.add_child(tr)
	var sb := Kit.button("EFECTOS DE SONIDO: %s" % ("SÍ" if Sfx.sfx_on else "NO"), Kit.GREEN if Sfx.sfx_on else Color("8d98b8"), 20, 520, 60)
	sb.name = "SfxToggle"
	sb.pressed.connect(func() -> void:
		Sfx.set_sfx(not Sfx.sfx_on)
		open_settings())
	col.add_child(sb)
	var vb := Kit.button("VIBRAR CON EL MÓVIL EN SILENCIO: %s" % ("SÍ" if Sfx.vibrate_on else "NO"), Kit.GREEN if Sfx.vibrate_on else Color("8d98b8"), 18, 520, 60)
	vb.name = "VibToggle"
	vb.pressed.connect(func() -> void:
		Sfx.set_vibrate(not Sfx.vibrate_on)
		open_settings())
	col.add_child(vb)
	var tb2 := Kit.button("REPETIR TUTORIAL", Kit.BLUE, 18, 520, 56)
	tb2.name = "TutorialRestart"
	tb2.pressed.connect(func() -> void:
		company.tutorial = 0
		Kit.close_modals(ui)
		app.show_map())
	col.add_child(tb2)
	col.add_child(Kit.text("Modo pruebas", 24, Kit.NAVY))
	var mb := Kit.button("+50.000 MONEDAS", Kit.ORANGE, 22, 520, 74)
	mb.name = "AddCoins"
	mb.pressed.connect(func() -> void:
		company.coins += 50000
		company.changed.emit()
		Game.save()
		toast("+50.000 monedas"))
	col.add_child(mb)
	var r := Kit.hbox(0)
	r.add_child(_close_button())
	col.add_child(r)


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
	var items: Array = [["tree", "MAPA"], ["station_red", "FÁBRICA"], ["box", "PEDIDOS"], ["rack", "CATÁLOGO"], ["drink_zumo", "MINIJUEGOS"]]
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
		1, 2:
			if company.has_factory():
				app.show_factory(app.factory_uid, "orders" if i == 2 else "")
			else:
				toast("Primero coloca una fábrica desde el CATÁLOGO del mapa")
		3:
			app.show_map(true)
		4:
			app.show_lab()


# ---------------------------------------------------------------- fichas comunes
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
	col.add_child(Kit.attr("Precio", float(s["unit_price"]) / 16.0, Kit.RED, "%.1f/ud" % float(s["unit_price"])))
	col.add_child(Kit.attr("Estabilidad", 1.0 - float(s["variation"]) / 0.35, Kit.BLUE, "±%d %%" % int(float(s["variation"]) * 100)))
	col.add_child(Kit.attr("Fiabilidad", float(s["reliability"]), Kit.GREEN, "%d %%" % int(float(s["reliability"]) * 100)))
	col.add_child(Kit.attr("Cajas dañadas", float(s.get("damage_rate", 0.0)) / 0.2, Color("c98a2c"), "%d %%" % int(round(float(s.get("damage_rate", 0.0)) * 100))))
	if float(s.get("expired_rate", 0.0)) > 0.0:
		col.add_child(Kit.attr("Caducadas", float(s.get("expired_rate", 0.0)) / 0.2, Color("8a1d22"), "%d %%" % int(round(float(s.get("expired_rate", 0.0)) * 100))))
	_pick_row(col, selected, "Pick_" + str(s["id"]), on_pick)
	p.add_child(col)
	return p


func logistics_card(l: Dictionary, selected: bool, on_pick: Callable) -> Control:
	var p := Kit.panel(Kit.WHITE, 18, 4, 12, Kit.GREEN if selected else Color("d0d7e6"), 4)
	var col := Kit.vbox(6)
	col.add_child(Kit.text(str(l["name"]), 26, Kit.NAVY))
	col.add_child(Kit.attr("Rapidez", 1.0 - float(l["time"]) / 180.0, Kit.BLUE, "%d s" % int(l["time"])))
	col.add_child(Kit.attr("Eficacia", float(l["efficacy"]), Kit.GREEN, "%d %% intacto" % int(float(l["efficacy"]) * 100)))
	col.add_child(Kit.attr("Tarifa", float(l["fee"]) / 20.0, Kit.RED, "%d/envío" % int(l["fee"])))
	_pick_row(col, selected, "Pick_" + str(l["id"]), on_pick)
	p.add_child(col)
	return p


func _pick_row(col: VBoxContainer, selected: bool, node_name: String, on_pick: Callable) -> void:
	if selected:
		col.add_child(Kit.text("✔ Elegido", 22, Color("2a8a3a")))
	else:
		var b := Kit.button("ELEGIR", Kit.ORANGE, 22, 200, 60)
		b.name = node_name
		b.pressed.connect(on_pick)
		var r := Kit.hbox(0)
		r.add_child(b)
		col.add_child(r)


func season_chip(group: String, pos: Vector2) -> Control:
	var t: float = company.now()
	var m: float = Seasons.multiplier(group, t)
	var p := Kit.panel(Color("16306e") if m <= 1.05 else Color("d9480f"), 16, 3, 6)
	var label: String = "%s · demanda ×%.1f" % [Seasons.name_at(t), m]
	p.add_child(Kit.text(label, 18, Kit.WHITE, 5))
	Kit.place(ui, p, pos)
	return p


func _close_button() -> Button:
	var b := Kit.button("CERRAR", Kit.BLUE, 24, 200, 64)
	b.name = "Close"
	b.pressed.connect(func() -> void: Kit.close_modals(ui))
	return b
