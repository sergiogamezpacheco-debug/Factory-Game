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
		_level.text = "Nivel %d" % company.level
		_show_pay()
		_xp.value = float(company.xp) / float(company.xp_needed())
		Sfx.watch(company.level, company.coins)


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
	var chip := _coins.get_parent() as Control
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
	var n: Dictionary = {2: company.orders_to_do()}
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
	var who: String = ""
	var low: String = t.to_lower()
	for e: Array in [["avería", "paco"], ["repara", "paco"], ["obra", "paco"], ["mejorada", "paco"], ["robot", "paco"], ["pedido", "noa"], ["ha pagado", "noa"], ["camión", "noa"]]:
		if who == "" and low.contains(str(e[0])):
			who = str(e[1])
	Kit.toast(ui, t, "c_" + who if who != "" else "")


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
var biz: Biz:
	get:
		return Biz.of(self)
var _week_l: Label
var _week_chip: PanelContainer


## Arriba, lo mismo en todas las pantallas: tu empresa, tu dinero, tus gemas y los pagos de la semana.
func top_bar() -> void:
	var face := round_btn("Profile", 92, "c_carmen", Kit.BLUE, "", "", func() -> void: app.show_company())
	Kit.place(ui, face, Vector2(10, 8))
	var tag := Kit.panel(Color(0.09, 0.13, 0.3, 0.9), 14, 0, 3, Color.WHITE, 2)
	_level = Kit.text("", 18, Color("ffe27a"))
	tag.add_child(_level)
	tag.name = "LevelTag"
	Kit.tappable(tag, _tip_level)
	Kit.place(ui, tag, Vector2(6, 84), Vector2(100, 0))
	_xp = Bar.new(92, 12, Color("ffc21f"))
	Kit.place(ui, _xp, Vector2(10, 112), Vector2(92, 12))
	_coins = _chip("Coins", Kit.icon("coin", 50), Vector2(140, 18), 176)
	_gems = _chip("Gems", Kit.icon("gem", 48), Vector2(358, 18), 116)
	Kit.tappable(_coins.get_parent() as Control, _tip_coins)
	Kit.tappable(_gems.get_parent() as Control, _tip_gems)
	_week_l = _chip("Payroll", Kit.thumb("person_1", 52), Vector2(516, 18), 192)
	_week_chip = _week_l.get_parent() as PanelContainer
	Kit.tappable(_week_chip, func() -> void: biz.payroll())


# ---------------------------------------------------------------- explicación breve de los botones de arriba
func _tip_coins() -> void:
	var till: int = company.till_total()
	tip("Coins", "coin", "Monedas", "Para comprar mercancía, construir, mejorar y pagar sueldos. Las ganas entregando pedidos y cobrando tus edificios.",
		"Por cobrar ahora: %s" % fmt(till) if till > 0 else "")


func _tip_gems() -> void:
	tip("Gems", "gem", "Gemas", "Para terminar una obra al momento. Se consiguen con misiones, logros, retos y el pase de temporada.")


func _tip_level() -> void:
	tip("LevelTag", "trophy", "Nivel de empresa %d" % company.level, "Sube con la experiencia de cada pedido y minijuego. Abre fábricas, distritos y mejoras nuevas.",
		"Faltan %s de experiencia" % fmt(company.xp_needed() - company.xp))


## Bocadillo bajo el botón `from`. Se cierra tocando en cualquier sitio o solo, a los pocos segundos.
func tip(from: String, icon: String, title: String, body: String, extra: String = "") -> void:
	var old: Node = ui.get_node_or_null("Tip")
	if old != null:
		ui.remove_child(old)
		old.queue_free()
	var o := Control.new()
	o.name = "Tip"
	o.set_anchors_preset(Control.PRESET_FULL_RECT)
	o.add_to_group("modal")
	ui.add_child(o)
	o.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed:
			o.queue_free())
	var b := ui.get_node(from) as Control
	var mid: float = b.position.x + b.size.x / 2.0
	var y: float = b.position.y + b.size.y + 26.0
	var w: float = 470.0
	var x: float = clampf(mid - w / 2.0, 14.0, 706.0 - w)
	var arrow := Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(mid - 18, y + 4), Vector2(mid + 18, y + 4), Vector2(mid, y - 20)])
	arrow.color = Kit.ORANGE
	o.add_child(arrow)
	var p := Kit.panel(Kit.CREAM, 22, 7, 14, Kit.ORANGE, 4)
	var v := Kit.vbox(6)
	var h := Kit.hbox(10)
	h.add_child(Kit.icon(icon, 42))
	h.add_child(Kit.text(title, 26, Kit.NAVY))
	v.add_child(h)
	v.add_child(left_text(body, 20, Color("4a5478"), int(w) - 40))
	if extra != "":
		v.add_child(left_text(extra, 20, Color("c25b00"), int(w) - 40))
	p.add_child(v)
	Kit.place(o, p, Vector2(x, y), Vector2(w, 0))
	p.pivot_offset = Vector2(mid - x, 0)
	p.scale = Vector2.ONE * 0.5
	p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tm := o.create_tween()
	tm.tween_interval(7.0)
	tm.tween_callback(o.queue_free)


func _chip(n: String, pic: Control, at: Vector2, w: float) -> Label:
	var p := Kit.panel(Color(0.09, 0.13, 0.3, 0.9), 24, 0, 6, Color.WHITE, 2)
	p.name = n
	var t := Kit.text("", 24, Kit.WHITE, 5)
	p.add_child(t)
	Kit.place(ui, p, at, Vector2(w, 48))
	Kit.place(ui, pic, at + Vector2(-20, -2), pic.custom_minimum_size)
	_through(pic)
	return t


## Lo que toca pagar esta semana y cuándo.
func _show_pay() -> void:
	if _week_l == null:
		return
	var p: Dictionary = Payroll.pending(company)
	var red: bool = company.owed > 0 or int(p["total"]) > company.coins + company.till_total()
	var days: int = int(ceil(Payroll.seconds_left(company) / 86400.0))
	_week_l.text = "ATRASOS" if company.owed > 0 else "%s%s · %d d" % ["−" if int(p["total"]) > 0 else "", short(int(p["total"])), days]
	(_week_chip.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color("c4283a") if red else Color(0.09, 0.13, 0.3, 0.9)


static func short(n: int) -> String:
	return fmt(n) if n < 100000 else "%d mil" % (n / 1000)


## Botón redondo: dibujo (o «=texto»), nombre debajo y número rojo si hay algo pendiente.
func round_btn(n: String, d: float, pic: String, col: Color, t: String, num: String, cb: Callable) -> Control:
	var h := Control.new()
	h.name = n
	h.custom_minimum_size = Vector2(d, d)
	h.size = Vector2(d, d)
	h.draw.connect(func() -> void:
		var m := Vector2(d, d) / 2.0
		h.draw_circle(m + Vector2(0, d * 0.05), d / 2.0, Color(0, 0, 0, 0.3))
		h.draw_circle(m, d / 2.0, Color.WHITE)
		h.draw_circle(m, d / 2.0 - d * 0.05, col)
		h.draw_circle(m - Vector2(0, d * 0.06), d / 2.0 - d * 0.1, col.lightened(0.28)))
	var s: float = d * 0.62
	if pic.begins_with("="):
		Kit.place(h, Kit.text(pic.substr(1), int(d * 0.5), Kit.WHITE, 8, col.darkened(0.5)), Vector2(0, d * 0.14), Vector2(d, d * 0.62))
	else:
		var tex: Texture2D = Kit.icon_texture(pic) if pic.begins_with("b_") else null
		Kit.place(h, Kit._icon_rect(s, tex) if tex != null else (Kit.icon(pic, s) if pic in ["coin", "gem", "gear", "trophy", "timer", "person"] else Kit.thumb(pic, s)), Vector2((d - s) / 2.0, d * 0.13), Vector2(s, s))
	if t != "":
		Kit.place(h, Kit.text(t, 23 if d > 120.0 else 19, Kit.WHITE, 9), Vector2(-50, d - 24), Vector2(d + 100, 28))
	if num != "":
		var b := Kit.panel(Kit.RED, 18, 0, 5, Color.WHITE, 3)
		var l := Kit.text(num, 20, Kit.WHITE)
		l.custom_minimum_size = Vector2(24, 0)
		b.add_child(l)
		Kit.place(h, b, Vector2(d - 34, -6))
	_through(h)
	Kit.tappable(h, cb)
	return h


## Tarjetas de encima de las misiones de hoy (las pone el mapa).
func _book_cards(_col: VBoxContainer) -> void:
	pass


## Misiones diarias, cadena semanal y logros.
func open_goals(tab: String = "diarias") -> void:
	Goals.tick(company)
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Misiones")
	var tabs := Kit.hbox(8)
	for t: Array in [["diarias", "HOY"], ["semanal", "SEMANA"], ["logros", "LOGROS"], ["fama", "FAMA"]]:
		var tb := Kit.button(str(t[1]), Kit.BLUE if t[0] == tab else Color("8d98b8"), 18, 148, 54)
		tb.name = "GoalTab_" + str(t[0])
		var tid: String = t[0]
		tb.pressed.connect(func() -> void: open_goals(tid))
		tabs.add_child(tb)
	col.add_child(tabs)
	match tab:
		"diarias":
			_book_cards(col)
			col.add_child(Kit.text("Cambian a medianoche · las tres dan 5 gemas", 18, Color("5a648c")))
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
		var who: String = Story.client_of(n)
		row.add_child(Kit.thumb("c_" + who if who != "" else "person_%d" % (absi(hash(n)) % 6), 56))
		var nm := Kit.text(n, 20, Kit.NAVY)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(nm)
		row.add_child(Kit.text("★".repeat(st) + "☆".repeat(3 - st), 26, Color("ffb400")))
		row.add_child(Kit.text("+%d %%" % int(round(Loyalty.price_bonus(company, n) * 100.0)), 20, Color("2a8a3a")))
		pn.add_child(row)
		list.add_child(pn)
	col.add_child(Kit.scroll(list, 370.0))
	var pb := Kit.button("LA GENTE DEL POLÍGONO", Kit.BLUE, 22, 380, 62)
	pb.name = "People"
	pb.pressed.connect(func() -> void: app.show_people())
	var pr := Kit.hbox(0)
	pr.add_child(pb)
	col.add_child(pr)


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
	var wb := Kit.button("CERRAR LA SEMANA AHORA", Kit.ORANGE, 22, 520, 66)
	wb.name = "EndWeek"
	wb.pressed.connect(func() -> void:
		Payroll.settle(company)
		Game.save()
		biz.week_report())
	col.add_child(wb)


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


## Abajo a la izquierda, volver al MAPA; en el centro, dónde estás. `orders`: atajo a PEDIDOS a la derecha.
func nav(_active: int, t: String = "", orders: bool = false) -> void:
	var y: float = screen_h() - 116.0
	Kit.place(ui, round_btn("Nav0", 94, "tree", Kit.BLUE, "MAPA", "", _nav_pressed.bind(0)), Vector2(606 if Options.left_hand else 20, y))
	if t != "":
		Kit.place(ui, Kit.text(t, 34, Kit.WHITE, 12), Vector2(130, y + 24), Vector2(460, 50))
	if orders:
		_orders_btn(94, Vector2(20 if Options.left_hand else 606, y))


func _orders_btn(d: float, at: Vector2) -> Control:
	var b := round_btn("Nav2", d, "truck", Kit.ORANGE, "PEDIDOS", "", _nav_pressed.bind(2))
	Kit.place(ui, b, at)
	var bd: Control = _badge()
	bd.name = "Badge2"
	Kit.place(b, bd, Vector2(d - 34.0, -4))
	_badges[2] = bd
	return b


func _nav_pressed(i: int) -> void:
	if i == 0:
		app.show_map()
	elif company.has_factory():
		app.show_orders()
	else:
		toast("Primero construye una fábrica")


# ---------------------------------------------------------------- fichas comunes
## join: alta que falta por pagar; budget: monedas que quedan para pagarla.
func supplier_card(s: Dictionary, selected: bool, on_pick: Callable, join: int = 0, budget: int = 0) -> Control:
	var p := Kit.panel(Kit.WHITE, 18, 4, 12, Kit.GREEN if selected else Color("d0d7e6"), 4)
	var col := Kit.vbox(6)
	_partner_head(col, str(s["name"]), str(s["quality"]))
	var bad: float = float(s["damage_rate"]) + float(s["expired_rate"])
	var lot: int = int(round(float(s["unit_price"]) * company.box_units() * 10.0))
	var top: float = float(company_top_price(s)) * company.box_units() * 10.0
	col.add_child(Kit.attr("Precio del lote", lot / maxf(1.0, top), Kit.RED, "%s monedas" % fmt(lot), 180.0, 200.0, 170.0))
	col.add_child(Kit.attr("Cajas malas", bad / 0.4, Color("8a1d22"), "%d de cada 100" % int(round(bad * 100.0)), 180.0, 200.0, 170.0))
	col.add_child(Kit.attr("Te devuelve", float(s["refund"]), Color("2f74d8"), "%d %% por mala" % int(round(float(s["refund"]) * 100.0)), 180.0, 200.0, 170.0))
	col.add_child(Kit.attr("Cumple", float(s["reliability"]), Kit.GREEN, "%d %% de lotes" % int(round(float(s["reliability"]) * 100.0)), 180.0, 200.0, 170.0))
	col.add_child(Kit.attr("Vendes a", (float(s["quality_mult"]) - 0.8) / 0.7, Color("ffbe1f"), "×%s de precio" % Biz.dec(float(s["quality_mult"])), 180.0, 200.0, 170.0))
	_pick_row(col, selected, "Pick_" + str(s["id"]), on_pick, join, budget)
	p.add_child(col)
	return p


## Precio por unidad más caro entre los proveedores del mismo grupo (para la barra).
func company_top_price(s: Dictionary) -> float:
	for t: Dictionary in Catalog.data()["factory_types"]:
		if (t["suppliers"] as Array).any(func(o: Dictionary) -> bool: return str(o["id"]) == str(s["id"])):
			return (t["suppliers"] as Array).reduce(func(m: float, o: Dictionary) -> float: return maxf(m, float(o["unit_price"])), 0.0)
	return float(s["unit_price"])


func logistics_card(l: Dictionary, selected: bool, on_pick: Callable, join: int = 0, budget: int = 0) -> Control:
	var p := Kit.panel(Kit.WHITE, 18, 4, 12, Kit.GREEN if selected else Color("d0d7e6"), 4)
	var col := Kit.vbox(6)
	_partner_head(col, str(l["name"]), str(l["grade"]))
	col.add_child(Kit.attr("Por pedido", float(l["rate"]) / 0.14, Kit.RED, "%d %% · mín. %d" % [int(round(float(l["rate"]) * 100.0)), int(l["min"])], 180.0, 200.0, 170.0))
	var tr: int = int(l["trust"])
	col.add_child(Kit.attr("Confianza", tr / 2.0, Color("ffbe1f"), "+%d por entrega" % tr if tr > 0 else "no suma", 180.0, 200.0, 170.0))
	col.add_child(Kit.attr("Llega intacto", (float(l["efficacy"]) - 0.8) / 0.2, Kit.GREEN, "%d %%" % int(round(float(l["efficacy"]) * 100.0)), 180.0, 200.0, 170.0))
	col.add_child(Kit.attr("Rapidez", 1.0 - float(l["time"]) / 180.0, Kit.BLUE, "%d s" % int(l["time"]), 180.0, 200.0, 170.0))
	_pick_row(col, selected, "Pick_" + str(l["id"]), on_pick, join, budget)
	p.add_child(col)
	return p


func _partner_head(col: VBoxContainer, n: String, grade: String) -> void:
	var head := Kit.hbox(10)
	head.add_child(Kit.text(n, 26, Kit.NAVY))
	var badge := Kit.panel({"Excelente": Color("ffbe1f"), "Buena": Color("3f8ae0")}.get(grade, Color("9aa7c7")), 12, 0, 4)
	badge.add_child(Kit.text(grade, 18, Kit.WHITE, 5))
	head.add_child(badge)
	col.add_child(head)


func _pick_row(col: VBoxContainer, selected: bool, node_name: String, on_pick: Callable, join: int = 0, budget: int = 0) -> void:
	if selected:
		col.add_child(Kit.text("✔ Elegido", 22, Color("2a8a3a")))
		return
	var b := Kit.button("ELEGIR", Kit.ORANGE, 22, 200, 60)
	b.name = node_name
	b.disabled = join > budget
	b.pressed.connect(on_pick)
	var r := Kit.hbox(14)
	if join > 0:
		var ci := Kit.icon("coin", 34)
		ci.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(ci)
		r.add_child(Kit.text("%s · alta, una vez" % fmt(join), 20, Kit.RED if join > budget else Kit.NAVY))
	else:
		r.add_child(Kit.text("Sin coste de alta", 20, Color("5a648c")))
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


# ---------------------------------------------------------------- estilo común de puerto, terminal, reciclaje y tiendas
var head_sub: Label
var foot_title: Label
var foot_sub: Label
var foot_bar: Bar


## Ficha de cabecera: nombre y nivel, estado, información y mejorar.
func head_card(t: String, sub: String, col: Color, info_cb: Callable, up_cb: Callable = Callable(), up_name: String = "Upgrade") -> Control:
	var p := Kit.panel(Kit.CREAM, 24, 6, 10, col, 4)
	p.name = "HeadCard"
	var h := Kit.hbox(12)
	var v := Kit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(left_text(t, 27, Kit.NAVY, 0, true))
	head_sub = left_text(sub, 19, Color("5a648c"), 0, true)
	v.add_child(head_sub)
	h.add_child(v)
	if info_cb.is_valid():
		var ib := Kit.button("i", Kit.BLUE, 28, 62, 62)
		ib.name = "Info"
		ib.pressed.connect(info_cb)
		h.add_child(ib)
	if up_cb.is_valid():
		var ub := Kit.button("MEJORAR", Kit.GREEN, 22, 170, 62)
		ub.name = up_name
		ub.pressed.connect(up_cb)
		h.add_child(ub)
	p.add_child(h)
	Kit.place(ui, p, Vector2(18, 122), Vector2(684, 0))
	return p


## Texto alineado a la izquierda. Con `w` > 0 parte líneas; con `clip` recorta lo que no cabe.
func left_text(t: String, size: int, col: Color, w: float = 0.0, clip: bool = false) -> Label:
	var l := Kit.text(t, size, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if w > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(w, 0)
	if clip:
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


## Ficha redonda sobre una zona: dibujo, anillo de avance, número y estado.
func round_chip(n: String, model: String, col: Color, v: float, num: String, t: String, sub: String, cb: Callable, alert: bool = false) -> Control:
	var c := Control.new()
	c.name = n
	c.custom_minimum_size = Vector2(150, 180)
	c.size = Vector2(150, 180)
	var m := Vector2(75, 56)
	c.draw.connect(func() -> void:
		c.draw_circle(m + Vector2(0, 5), 56, Color(0, 0, 0, 0.25))
		c.draw_circle(m, 56, Color.WHITE)
		c.draw_arc(m, 49, 0, TAU, 48, Color("d8deea"), 10, true)
		if v > 0.01:
			c.draw_arc(m, 49, -PI / 2.0, -PI / 2.0 + TAU * clampf(v, 0.0, 1.0), 48, col, 10, true)
		c.draw_circle(m, 41, col.lightened(0.72)))
	Kit.place(c, Kit.icon(model, 58) if model in ["person", "coin", "gem", "gear"] else Kit.thumb(model, 66), m - Vector2(33, 33), Vector2(66, 66))
	if num != "":
		var b := Kit.panel(Kit.RED if alert else Kit.NAVY, 18, 0, 5, Color.WHITE, 3)
		var bl := Kit.text(num, 20, Kit.WHITE)
		bl.custom_minimum_size = Vector2(24, 0)
		b.add_child(bl)
		Kit.place(c, b, Vector2(100, -6))
	var l := Kit.panel(Color(1, 1, 1, 0.96), 16, 4, 6)
	var lv := Kit.vbox(0)
	lv.add_child(Kit.text(t, 20, Kit.NAVY))
	lv.add_child(Kit.text(sub, 18, Color("c25b00") if alert else col.darkened(0.35)))
	l.add_child(lv)
	c.add_child(l)
	l.reset_size()
	l.position = Vector2(75.0 - l.get_combined_minimum_size().x / 2.0, 114)
	for k: Node in c.get_children():
		if k is Control:
			_through(k as Control)
	Kit.tappable(c, cb)
	return c


func _through(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: Node in c.get_children():
		if k is Control:
			_through(k as Control)


## Aparta las fichas redondas que se pisan.
func spread_chips(box: Control, y0: float, y1: float) -> void:
	for pass_i: int in 6:
		for i: int in box.get_child_count():
			for j: int in range(i + 1, box.get_child_count()):
				var a := box.get_child(i) as Control
				var b := box.get_child(j) as Control
				var d: Vector2 = b.position - a.position
				if absf(d.x) >= 156.0 or absf(d.y) >= 186.0:
					continue
				var px: float = 156.0 - absf(d.x)
				var py: float = 186.0 - absf(d.y)
				if px < py:
					var k: float = px / 2.0 * (1.0 if d.x >= 0.0 else -1.0)
					a.position.x = clampf(a.position.x - k, 4.0, 566.0)
					b.position.x = clampf(b.position.x + k, 4.0, 566.0)
				else:
					var k2: float = py / 2.0 * (1.0 if d.y >= 0.0 else -1.0)
					a.position.y = clampf(a.position.y - k2, y0, y1)
					b.position.y = clampf(b.position.y + k2, y0, y1)


## Ficha de abajo: lo que está en marcha y sus botones ([nombre, texto, color, acción, activo]).
func foot_card(model: String, t: String, sub: String, v: float, col: Color, btns: Array, extra: Control = null) -> Control:
	var old: Node = ui.get_node_or_null("FootCard")
	if old != null:
		ui.remove_child(old)
		old.queue_free()
	var p := Kit.panel(Color(1, 1, 1, 0.97), 24, 6, 12)
	p.name = "FootCard"
	var col_v := Kit.vbox(10)
	var h := Kit.hbox(14)
	if model != "":
		h.add_child(Kit.thumb(model, 88))
	var vb := Kit.vbox(5)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_title = left_text(t, 24, Kit.NAVY, 0, true)
	vb.add_child(foot_title)
	foot_bar = Bar.new(330, 24, col)
	foot_bar.value = v
	vb.add_child(foot_bar)
	foot_sub = left_text(sub, 19, Color("5a648c"), 500 if model != "" else 620)
	vb.add_child(foot_sub)
	h.add_child(vb)
	col_v.add_child(h)
	if extra != null:
		col_v.add_child(extra)
	if not btns.is_empty():
		var r := Kit.hbox(10)
		var w: float = (650.0 - 10.0 * (btns.size() - 1)) / btns.size()
		for e: Array in btns:
			var b := Kit.button(str(e[1]), e[2], 22 if btns.size() < 3 else 18, w, 72)
			b.name = str(e[0])
			b.disabled = not bool(e[4])
			b.pressed.connect(e[3])
			r.add_child(b)
		col_v.add_child(r)
	p.add_child(col_v)
	Kit.place(ui, p, Vector2(18, 0), Vector2(684, 0))
	p.reset_size()
	p.size.x = 684
	p.position.y = screen_h() - 124.0 - p.get_combined_minimum_size().y
	for nm: String in ["Modal", "Toasts"]:
		if ui.get_node_or_null(nm) != null:
			ui.get_node(nm).move_to_front()
	return p


## Ventana de información: [título, texto]…
func info_window(t: String, parts: Array) -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, t)
	for e: Array in parts:
		col.add_child(left_text(str(e[0]), 23, Color("c25b00")))
		col.add_child(left_text(str(e[1]), 20, Kit.NAVY, 610))


## Fondo de degradado para las pantallas sin escenario.
func gradient_bg(a: Color, b: Color) -> void:
	var bg := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([a, b])
	g.fill_to = Vector2(0, 1)
	bg.texture = g
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bg)
	ui.move_child(bg, 0)


func ribbon(t: String, y: float, col: Color, w: float = 560.0, size: int = 36) -> Control:
	var p := Kit.panel(col, 24, 8, 8, Color.WHITE, 4)
	p.add_child(Kit.text(t, size, Kit.WHITE, 9, col.darkened(0.5)))
	return Kit.place(ui, p, Vector2(360.0 - w / 2.0, y), Vector2(w, 0))
