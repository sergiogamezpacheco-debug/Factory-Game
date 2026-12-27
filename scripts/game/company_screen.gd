class_name CompanyScreen
extends Screen
## «Mi empresa»: lo que entra y sale cada hora, cada negocio y qué frena a cada fábrica.

var only: int = -1
var body: Control


func title() -> String:
	return "MI EMPRESA"


func build() -> void:
	gradient_bg(Color("4f8fe6") if only < 0 else Color("8d62e0"), Color("a9d2ff") if only < 0 else Color("d9c4ff"))
	top_bar()
	nav(-1, "TU EMPRESA")
	_draw()
	var t := Timer.new()
	t.wait_time = 5.0
	t.autostart = true
	t.timeout.connect(func() -> void:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _scroll() == 0:
			_draw())
	add_child(t)


func _scroll() -> int:
	for s: Node in body.find_children("*", "ScrollContainer", true, false):
		return (s as ScrollContainer).scroll_vertical
	return 0


static func signed(n: int) -> String:
	return ("+" if n >= 0 else "−") + fmt(absi(n))


func _draw() -> void:
	if body != null:
		ui.remove_child(body)
		body.queue_free()
	body = Kit.vbox(12)
	Kit.place(ui, body, Vector2(18, 126), Vector2(684, 0))
	if only < 0:
		_overview()
	else:
		_detail()


func _money(h: Control, t: String, n: int, col: Color) -> void:
	var p := Kit.panel(col.lightened(0.75), 18, 0, 10)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := Kit.vbox(0)
	b.add_child(Kit.text(t, 19, col.darkened(0.35)))
	b.add_child(Kit.text(signed(n), 32, col.darkened(0.2)))
	p.add_child(b)
	h.add_child(p)


func _overview() -> void:
	var s: Dictionary = Books.sums(company)
	var card := Kit.panel(Kit.CREAM, 28, 7, 14)
	var v := Kit.vbox(10)
	v.add_child(Kit.text("ESTA HORA", 26, Kit.NAVY))
	var h := Kit.hbox(10)
	_money(h, "Ingresos", Books.income(s), Color("3cbf4f"))
	_money(h, "Gastos", -Books.spent(s), Color("ef3b4a"))
	_money(h, "Beneficio", Books.profit(s), Color("ff9f1c"))
	v.add_child(h)
	v.add_child(_chart())
	var inv: float = -float(s.get("obras", 0.0))
	v.add_child(Kit.text("Beneficio por hora" + (" · en obras y fichajes: %s" % fmt(int(inv)) if inv > 0.0 else ""), 18, Color("5a648c")))
	card.add_child(v)
	body.add_child(card)
	var keys := Kit.hbox(10)
	for e: Array in [["Week", "PAGOS", Color("8b3fd1"), func() -> void: biz.payroll()], ["Bank", "BANCO", Color("2f8f6b"), func() -> void: app.show_bank()], ["Settings", "AJUSTES", Kit.BLUE, open_settings]]:
		var kb := Kit.button(str(e[1]), e[2], 23, 0, 66)
		kb.name = str(e[0])
		kb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kb.pressed.connect(e[3])
		keys.add_child(kb)
	body.add_child(keys)
	var list := Kit.vbox(12)
	var rows: Array = []
	for b: Dictionary in company.buildings:
		if b.has("factory") or b.has("cafe") or b.has("port") or b.has("rail") or b.has("recycle"):
			rows.append(b)
	if rows.is_empty():
		list.add_child(Kit.text("Construye tu primera fábrica para ver sus cuentas.", 22, Kit.WHITE, 7))
	for b: Dictionary in rows:
		list.add_child(_row(b))
	body.add_child(Kit.scroll(list, screen_h() - 126.0 - 124.0 - card.get_combined_minimum_size().y - 90.0 - 12.0))


func _chart() -> Control:
	var g: Array[int] = []
	var top: float = 1.0
	for i: int in Books.HOURS:
		g.append(Books.profit(Books.sums(company, Books.HOURS - 1 - i)))
		top = maxf(top, absf(g[-1]))
	var hour: int = int(Time.get_time_dict_from_system()["hour"])
	var ch := Control.new()
	ch.custom_minimum_size = Vector2(640, 214)
	ch.draw.connect(func() -> void:
		for i: int in 4:
			ch.draw_line(Vector2(0, 14 + i * 54), Vector2(640, 14 + i * 54), Color("dfe4ee"), 2)
		for i: int in g.size():
			var hh: float = maxf(4.0, absf(g[i]) / top * 140.0)
			var col: Color = Color("f08a92") if g[i] < 0 else (Kit.ORANGE if i == g.size() - 1 else Color("8fb8f0"))
			ch.draw_style_box(Kit.sb(col, int(minf(10.0, hh / 2.0)), Color.TRANSPARENT, 0, 0, 0), Rect2(12 + i * 79, 176 - hh, 60, hh))
			var font: Font = Kit.font()
			var t: String = "%dh" % posmod(hour - (g.size() - 1 - i), 24)
			ch.draw_string(font, Vector2(12 + i * 79, 204), t, HORIZONTAL_ALIGNMENT_CENTER, 60, 19, Color("5a648c"))
			if g[i] != 0:
				ch.draw_string(font, Vector2(0 + i * 79, 170 - hh), fmt(g[i]), HORIZONTAL_ALIGNMENT_CENTER, 84, 18, Kit.NAVY))
	return ch


## Estado de un negocio: [texto, color, ¿hay algo que arreglar?, llenado].
func _state(b: Dictionary) -> Array:
	if b.has("factory"):
		var f: Dictionary = b["factory"]
		var br: Dictionary = Books.brake(company, f)
		var pr: Dictionary = Perks.production(company, f)
		var v: float = float(pr["now"]) / maxf(0.1, float(pr["max"]))
		if Plant.building(f):
			return ["En obras: %s" % Plant.clock(Plant.build_left(company, f)), Kit.ORANGE, false, v]
		return [str(br["text"]), Kit.RED if bool(br["bad"]) else (Kit.ORANGE if str(br["section"]) != "" else Kit.GREEN), str(br["section"]) != "", v]
	if b.has("cafe"):
		var k: Dictionary = b["cafe"]
		var full: float = float(Cafe.waiting(k)) / float(Cafe.queue_cap(k))
		if (k["staff"] as Array).is_empty():
			return ["Contrata a alguien para la barra", Kit.BLUE, false, full]
		return ["%d clientes esperando" % Cafe.waiting(k), Kit.GREEN if full < 0.9 else Kit.ORANGE, false, full]
	if b.has("recycle"):
		var p: Dictionary = b["recycle"]
		var r: float = float(Recycle.stored(p)) / float(Recycle.capacity(p))
		return ["%d residuos por clasificar" % Recycle.stored(p), Kit.GREEN if r < 0.8 else Kit.ORANGE, false, r]
	if b.has("port"):
		var bd: Dictionary = Harbor.boat(b)
		return ["Sin barco" if bd.is_empty() else "%d envíos en ruta" % (b["port"]["voyages"] as Array).size(), Kit.BLUE, false, 0.0 if bd.is_empty() else float(Harbor.boxes_in(b["port"]["orders"])) / float(bd["capacity"])]
	var rl: Dictionary = b["rail"]
	return ["%d envíos en ruta" % (rl["voyages"] as Array).size(), Kit.BLUE, false, float(Harbor.boxes_in(rl["orders"])) / float(Railway.capacity(rl))]


func _enter(b: Dictionary, panel: String = "") -> void:
	var uid: int = int(b["uid"])
	if b.has("factory"):
		app.show_factory(uid, panel)
	elif b.has("cafe"):
		app.show_cafe(uid)
	elif b.has("recycle"):
		app.show_recycle(uid)
	elif b.has("port"):
		app.show_port(uid)
	else:
		app.show_rail(uid)


func _pic(b: Dictionary, px: float) -> Control:
	var tex: Texture2D = Kit.icon_texture("b_" + str(b["kind"]))
	return Kit._icon_rect(px, tex) if tex != null else Kit.thumb("crate", px)


func _row(b: Dictionary) -> Control:
	var uid: int = int(b["uid"])
	var st: Array = _state(b)
	var col: Color = st[1]
	var p := Kit.panel(Kit.WHITE, 22, 6, 10, col, 4)
	p.name = "Biz_%d" % uid
	var r := Kit.hbox(12)
	r.add_child(_pic(b, 92))
	var c := Kit.vbox(4)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_child(left_text(str(Catalog.item(str(b["kind"]))["name"]), 25, Kit.NAVY, 0, true))
	var bar := Bar.new(300, 20, col)
	bar.value = float(st[3])
	c.add_child(bar)
	c.add_child(left_text(str(st[0]), 20, col.darkened(0.3), 0, true))
	r.add_child(c)
	var m := Kit.vbox(4)
	var pf: int = Books.profit(Books.sums(company, 0, uid))
	m.add_child(Kit.text(signed(pf), 28, Color("2a8a3a") if pf >= 0 else Color("d0303f")))
	var fix: bool = bool(st[2])
	var bt := Kit.button("ARREGLAR" if fix else ("VER" if b.has("factory") else "ENTRAR"), Kit.ORANGE if fix else Kit.BLUE, 19, 150, 54)
	bt.name = "Go_%d" % uid
	bt.pressed.connect(func() -> void:
		if b.has("factory"):
			app.show_company(uid)
		else:
			_enter(b))
	m.add_child(bt)
	r.add_child(m)
	p.add_child(r)
	return p


# ---------------------------------------------------------------- una fábrica
func _detail() -> void:
	var b: Dictionary = company.factory_by_uid(only)
	var f: Dictionary = b["factory"]
	var s: Dictionary = Books.sums(company, 0, only)
	var card := Kit.panel(Kit.CREAM, 28, 7, 14)
	var w := Kit.vbox(12)
	var h := Kit.hbox(12)
	h.add_child(_pic(b, 104))
	var tt := Kit.vbox(0)
	tt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tt.add_child(Kit.text("%s · Nv %d" % [Catalog.item(str(b["kind"]))["name"], int(f["level"])], 30, Kit.NAVY))
	var pf: int = Books.profit(s)
	tt.add_child(Kit.text("%s esta hora" % signed(pf), 25, Color("2a8a3a") if pf >= 0 else Color("d0303f")))
	h.add_child(tt)
	h.add_child(Kit.close_x(func() -> void: app.show_company()))
	w.add_child(h)
	w.add_child(Kit.text("Lo que puede hacer cada puesto por minuto", 21, Color("5a648c")))
	var rt: Dictionary = Books.rates(company, f)
	var br: Dictionary = Books.brake(company, f)
	var top: float = 0.1
	for k: String in rt:
		top = maxf(top, float(rt[k]))
	for sec: String in rt:
		var slow: bool = str(br["section"]) == sec
		var col: Color = (Kit.RED if bool(br["bad"]) else Kit.ORANGE) if slow else Kit.GREEN
		var pn := Kit.panel(Color("ffe9e2") if slow else Kit.WHITE, 18, 4, 10, col, 5 if slow else 2)
		pn.name = "Sec_" + sec
		var pv := Kit.vbox(6)
		var pr := Kit.hbox(10)
		var nm := left_text(str(Company.SECTION_NAMES[sec]), 23, Kit.NAVY)
		nm.custom_minimum_size = Vector2(180, 0)
		pr.add_child(nm)
		var bar := Bar.new(330, 28, col)
		bar.value = float(rt[sec]) / top
		pr.add_child(bar)
		var n := Kit.text(("%.1f" % float(rt[sec])).replace(".", ","), 26, col.darkened(0.25))
		n.custom_minimum_size = Vector2(80, 0)
		pr.add_child(n)
		pv.add_child(pr)
		if slow:
			pv.add_child(Kit.text("%s · FRENA A TODA LA FÁBRICA" % str(br["text"]).trim_prefix("Frena: "), 19, Color("b81c3a")))
			var bs := Kit.hbox(10)
			for e: Array in [["FixHire", "CONTRATAR", Color("8b3fd1"), "section:" + sec], ["FixUpgrade", "MEJORAR", Kit.GREEN, "section:" + sec], ["FixEnter", "ENTRAR", Kit.ORANGE, ""]]:
				if e[0] == "FixHire" and not _free_spot(f, sec):
					continue
				var panel: String = e[3]
				var bt := Kit.button(str(e[1]), e[2], 20, 196, 62)
				bt.name = str(e[0])
				bt.pressed.connect(func() -> void: _enter(b, panel))
				bs.add_child(bt)
			pv.add_child(bs)
		pn.add_child(pv)
		w.add_child(pn)
	if str(br["section"]) == "":
		var ok := Kit.button("ENTRAR", Kit.ORANGE, 26, 300, 72)
		ok.name = "FixEnter"
		ok.pressed.connect(func() -> void: _enter(b))
		var hb := Kit.hbox(0)
		hb.add_child(ok)
		w.add_child(hb)
	w.add_child(Kit.text("El dinero de esta hora", 21, Color("5a648c")))
	var any: bool = false
	for cat: String in Books.NAMES:
		if int(round(float(s.get(cat, 0.0)))) == 0:
			continue
		any = true
		var r := Kit.hbox(10)
		var a := left_text(str(Books.NAMES[cat]), 21, Kit.NAVY)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(a)
		var v: int = int(round(float(s[cat])))
		r.add_child(Kit.text(signed(v), 23, Color("2a8a3a") if v >= 0 else Color("d0303f")))
		w.add_child(r)
	if not any:
		w.add_child(Kit.text("Sin movimientos todavía", 20, Kit.NAVY))
	card.add_child(w)
	body.add_child(Kit.scroll(card, screen_h() - 126.0 - 124.0))


static func _free_spot(f: Dictionary, sec: String) -> bool:
	return (f["sections"][sec] as Array).any(func(p: Dictionary) -> bool: return (p["worker"] as Dictionary).is_empty())
