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
		_show_coins()
		_update_badges()
		_gems.text = str(company.gems)
		_level.text = "NIVEL %d · %s" % [company.level, title()]
		_xp.value = float(company.xp) / float(company.xp_needed())
		Sfx.watch(company.level, company.coins)
		if _dot != null:
			_dot.visible = Goals.pending(company) > 0


## El contador de monedas sube poco a poco y, al cobrar, las monedas vuelan hasta él.
var _shown: int = -1
var _fly_ms: int = -10000
## De dónde salen las monedas (el sitio donde se ha cobrado).
var coin_from := Vector2(360, 700)


func _show_coins() -> void:
	var to: int = company.coins
	var from: int = _shown
	_shown = to
	if from < 0 or absi(to - from) < 5:
		_coins.text = fmt(to)
		return
	var tw := _coins.create_tween()
	tw.tween_method(func(v: float) -> void:
		if _shown == to:
			_coins.text = fmt(int(round(v))), float(from), float(to), 0.5)
	if to - from >= 10 and Time.get_ticks_msec() - _fly_ms > 700:
		_fly_ms = Time.get_ticks_msec()
		_fly_coins(clampi(3 + (to - from) / 40, 4, 10))


func _fly_coins(n: int) -> void:
	var target: Vector2 = _coins.get_global_rect().position + Vector2(-24, 6)
	for i: int in n:
		var ic: Control = Kit.icon("coin", 40)
		ic.z_index = 20
		ui.add_child(ic)
		ic.position = coin_from + Vector2(randf_range(-60, 60), randf_range(-40, 40))
		ic.pivot_offset = Vector2(20, 20)
		ic.scale = Vector2.ZERO
		var tw := ic.create_tween()
		tw.tween_property(ic, "scale", Vector2.ONE, 0.12).set_delay(i * 0.04).set_trans(Tween.TRANS_BACK)
		tw.tween_property(ic, "position", target, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(ic.queue_free)
	var chip := _coins.get_parent().get_parent() as Control
	chip.pivot_offset = chip.size / 2.0
	var pt := chip.create_tween()
	pt.tween_interval(0.5)
	pt.tween_property(chip, "scale", Vector2.ONE * 1.14, 0.08)
	pt.tween_property(chip, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)


## Números rojos del menú de abajo.
var _badges: Dictionary = {}


func _update_badges() -> void:
	if _badges.is_empty():
		return
	var n: Dictionary = {1: company.faults(), 2: company.orders_to_do()}
	for i: int in n:
		var b: Control = _badges[i]
		b.visible = int(n[i]) > 0
		b.set_meta("n", int(n[i]))
		b.queue_redraw()


func _badge() -> Control:
	var b := Control.new()
	b.custom_minimum_size = Vector2(34, 34)
	b.size = Vector2(34, 34)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.visible = false
	b.draw.connect(func() -> void:
		b.draw_circle(Vector2(17, 17), 17, Color.WHITE)
		b.draw_circle(Vector2(17, 17), 14.5, Kit.RED)
		var t: String = str(mini(99, int(b.get_meta("n", 0))))
		var w: float = Kit.font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		b.draw_string(Kit.font(), Vector2(17.0 - w / 2.0, 24), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE))
	return b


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


## Con el dedo en la pantalla se espera a que lo levante: si no, la ficha que se está tocando se
## redibuja a medias y el toque se pierde. Como mucho dos segundos (minijuegos de mantener pulsado).
func _deferred_refresh() -> void:
	var t0: int = Time.get_ticks_msec()
	while is_inside_tree() and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Time.get_ticks_msec() - t0 < 2000:
		await get_tree().process_frame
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
	var trophy := Button.new()
	trophy.name = "Goals"
	trophy.flat = true
	trophy.custom_minimum_size = Vector2(50, 52)
	trophy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ti := Kit.icon("trophy", 46)
	ti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trophy.add_child(ti)
	_dot = ColorRect.new()
	_dot.color = Color("ff3b3b")
	_dot.size = Vector2(14, 14)
	_dot.position = Vector2(36, 2)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trophy.add_child(_dot)
	trophy.pressed.connect(open_goals)
	row.add_child(trophy)
	row.add_child(gear)


var _dot: ColorRect


## Misiones diarias, cadena semanal y logros.
func open_goals(tab: String = "diarias") -> void:
	Goals.tick(company)
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Misiones y logros")
	var tabs := Kit.hbox(8)
	for t: Array in [["diarias", "Diarias"], ["semanal", "Semanal"], ["logros", "Logros"], ["fama", "Reputación"]]:
		var tb := Kit.button(str(t[1]), Kit.BLUE if t[0] == tab else Color("8d98b8"), 18, 148, 54)
		tb.name = "GoalTab_" + str(t[0])
		var tid: String = t[0]
		tb.pressed.connect(func() -> void: open_goals(tid))
		tabs.add_child(tb)
	col.add_child(tabs)
	match tab:
		"diarias":
			col.add_child(Kit.text("Se renuevan a medianoche · las 3 dan +5 💎", 18, Color("5a648c")))
			for m: Dictionary in Goals.daily(company):
				col.add_child(_goal_row(str(m["text"]), int(m["progress"]), int(m["target"]), "+%d monedas · +%d exp" % [m["coins"], m["xp"]], bool(m["done"]), bool(m["claimed"]),
						func() -> void:
							Goals.claim_daily(company, str(m["id"]))
							Sfx.play("coin")
							open_goals("diarias")))
		"semanal":
			col.add_child(Kit.text(Goals.weekly_name(company), 26, Kit.NAVY))
			var w: Dictionary = Goals.weekly(company)
			if w.is_empty():
				col.add_child(Kit.text("¡Semana completada! La próxima empieza el lunes.", 20, Kit.NAVY))
			else:
				col.add_child(Kit.text("Paso %d de %d" % [int(w["step"]) + 1, int(w["steps"])], 18, Color("5a648c")))
				var prize: String = "+%d monedas" % int(w["coins"]) + (" · +%d 💎" % int(w["gems"]) if int(w["gems"]) > 0 else "")
				col.add_child(_goal_row(str(w["text"]), int(w["progress"]), int(w["target"]), prize, bool(w["done"]), false,
						func() -> void:
							Goals.claim_weekly(company)
							Sfx.play("mission")
							open_goals("semanal")))
		"fama":
			_reputation(col)
		_:
			var sc := ScrollContainer.new()
			sc.custom_minimum_size = Vector2(620, 640)
			sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			var list := Kit.vbox(8)
			for a: Dictionary in Goals.achievements(company):
				var tiers: Array = a["tiers"]
				var cl: int = int(a["claimed"])
				var hidden: bool = bool(a["secret"]) and int(a["ready"]) == 0
				var tier_txt: String = Goals.TIER_NAMES[mini(cl, 2)] if tiers.size() > 1 else ""
				var title: String = ("??? (secreto)" if hidden else str(a["name"])) + ("  · " + tier_txt if tier_txt != "" and cl < tiers.size() else "")
				var target: int = int(tiers[mini(cl, tiers.size() - 1)])
				var desc: String = "Descúbrelo jugando" if hidden else str(a["desc"])
				var maxed: bool = cl >= tiers.size()
				list.add_child(_goal_row(title + "\n" + desc, mini(int(a["value"]), target), target, "COMPLETADO" if maxed else "+%d 💎" % Goals.TIER_GEMS[mini(cl, 2)], int(a["ready"]) > cl, maxed,
						func() -> void:
							Goals.claim_achievement(company, str(a["id"]))
							Sfx.play("achievement")
							open_goals("logros")))
			sc.add_child(list)
			col.add_child(sc)


## Reputación del polígono: de dónde sale, qué da y los clientes con sus estrellas.
func _reputation(col: VBoxContainer) -> void:
	var lims: Array = Loyalty.cfg()["rep"]
	var lv: int = Loyalty.rep_level(company)
	var pts: int = Loyalty.reputation(company)
	col.add_child(Kit.text("Nivel %d · %d puntos" % [lv, pts], 28, Kit.NAVY))
	var bar := Bar.new(560, 26, Color("ffbe1f"), true)
	bar.value = 1.0 if lv >= lims.size() else float(pts - int(lims[lv - 1])) / float(int(lims[lv]) - int(lims[lv - 1]))
	col.add_child(bar)
	col.add_child(Kit.text("Ahora: +%d %% en todos los pedidos · distritos %d nivel%s antes" % [int(round((Loyalty.rep_price(company) - 1.0) * 100.0)), lv - 1, "" if lv == 2 else "es"] if lv > 1 else "Con el nivel 2: +2 % en todos los pedidos y los distritos se abren un nivel antes", 18, Color("2a8a3a")))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 22)
	for p: Array in Loyalty.parts(company):
		var r := Kit.hbox(8)
		r.custom_minimum_size = Vector2(290, 30)
		var a := Kit.text(str(p[0]), 19, Kit.NAVY)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		r.add_child(a)
		r.add_child(Kit.text("+%d" % int(p[1]), 21, Color("c25b00")))
		g.add_child(r)
	col.add_child(g)
	col.add_child(Kit.text("Clientes: entrega a tiempo y sin roturas para ganar estrellas", 18, Color("5a648c")))
	var list := Kit.vbox(6)
	var names: Array = company.loyal.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return int(company.loyal[a]) > int(company.loyal[b]))
	if names.is_empty():
		list.add_child(Kit.text("Todavía no has entregado ningún pedido", 20, Kit.NAVY))
	for n: String in names:
		var st: int = Loyalty.stars(company, n)
		var pn := Kit.panel(Kit.WHITE, 14, 3, 8, Color("ffb400") if st == 3 else Color("d0d7e6"), 2)
		var row := Kit.hbox(8)
		row.add_child(Kit.thumb("person_%d" % (absi(hash(n)) % 6), 48))
		var nm := Kit.text(n, 20, Kit.NAVY)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(nm)
		row.add_child(Kit.text("★".repeat(st) + "☆".repeat(3 - st), 26, Color("ffb400")))
		row.add_child(Kit.text("+%d %%" % int(round(Loyalty.price_bonus(company, n) * 100.0)), 20, Color("2a8a3a")))
		pn.add_child(row)
		list.add_child(pn)
	col.add_child(Kit.scroll(list, 430.0))


func _goal_row(text: String, prog: int, target: int, prize: String, done: bool, claimed: bool, claim: Callable) -> Control:
	var p := Kit.panel(Color("f3f6fb") if not done or claimed else Color("e6f9e8"), 14, 3, 8)
	var row := Kit.hbox(10)
	var info := Kit.vbox(4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := Kit.text(text, 18, Kit.NAVY)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(380, 0)
	info.add_child(t)
	var bar := Bar.new(300, 14, Kit.GREEN)
	bar.value = float(prog) / maxf(1.0, float(target))
	info.add_child(bar)
	info.add_child(Kit.text("%s / %s · %s" % [fmt(prog), fmt(target), prize], 15, Color("5a648c")))
	row.add_child(info)
	var b := Kit.button("HECHO" if claimed else "COBRAR", Kit.GREEN if done and not claimed else Color("b8bfcc"), 17, 130, 56)
	b.name = "Claim"
	b.disabled = not done or claimed
	b.pressed.connect(claim)
	row.add_child(b)
	p.add_child(row)
	return p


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
	var ob := Kit.button("GRÁFICOS Y ACCESIBILIDAD", Color("8b3fd1"), 22, 520, 70)
	ob.name = "Options"
	ob.pressed.connect(open_options)
	col.add_child(ob)
	col.add_child(Kit.text("Sonido", 24, Kit.NAVY))
	var tr := Kit.hbox(8)
	for td: Array in [["auto", "Según el sitio"]] + Sfx.TRACKS + [["off", "Sin música"]]:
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


func open_options() -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Gráficos y accesibilidad")
	col.add_child(Kit.text("Calidad gráfica", 24, Kit.NAVY))
	var q := Kit.hbox(8)
	for k: String in ["auto", "baja", "media", "alta"]:
		var b := Kit.button(str(Options.LEVEL_NAMES[k]), Kit.BLUE if Options.quality == k else Color("8d98b8"), 18, 0, 60)
		b.name = "Q_" + k
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			Options.set_quality(k)
			open_options())
		q.add_child(b)
	col.add_child(q)
	col.add_child(Kit.text("Ahora: %s. En automático baja sola si el móvil va lento." % str(Options.LEVELS[Options.level()]), 18, Color("5a648c")))
	for e: Array in [["big_text", "TEXTO GRANDE"], ["symbols", "LETRAS EN LOS COLORES"], ["left_hand", "MODO ZURDO"], ["show_fps", "VER FOTOGRAMAS POR SEGUNDO"]]:
		var on: bool = bool(Options.get(str(e[0])))
		var b := Kit.button("%s: %s" % [e[1], "SÍ" if on else "NO"], Kit.GREEN if on else Color("8d98b8"), 20, 520, 62)
		b.name = "Opt_" + str(e[0])
		b.pressed.connect(func() -> void:
			Options.set(str(e[0]), not on)
			Options.save()
			open_options())
		col.add_child(b)
	col.add_child(Kit.text("El texto y el modo zurdo se aplican al cambiar de pantalla.", 18, Color("5a648c")))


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
	var items: Array = [["tree", "MAPA"], ["station_red", "FÁBRICA"], ["box", "PEDIDOS"], ["rack", "CONSTRUIR"], ["drink_zumo", "MINIJUEGOS"]]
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
		if i in [1, 2]:
			var bd: Control = _badge()
			bd.name = "Badge%d" % i
			Kit.place(ui, bd, Vector2(144.0 * i + 92.0, screen_h() - 110.0))
			_badges[i] = bd


func _nav_pressed(i: int) -> void:
	match i:
		0:
			app.show_map()
		1, 2:
			if company.has_factory():
				if i == 2:
					app.show_orders()
				else:
					app.show_factory(app.factory_uid)
			else:
				toast("Primero coloca una fábrica con CONSTRUIR, en el mapa")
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
