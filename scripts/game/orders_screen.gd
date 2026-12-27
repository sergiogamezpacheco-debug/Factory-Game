class_name OrdersScreen
extends Screen
## Pedidos de todas las fábricas: qué falta en cada uno, botón al siguiente paso, rechazar y camiones en ruta.

const FILTERS: Array = [["hacer", "Por hacer"], ["listos", "Listos"], ["ruta", "En ruta"]]
## Botón del siguiente paso: texto y color.
const STEPS: Dictionary = {
	"listo": ["CARGAR CAMIÓN", "3cbf4f"], "empaquetar": ["EMPAQUETAR", "ff9f1c"], "fabricar": ["FABRICAR LO QUE FALTA", "8b5fd6"],
	"recepcion": ["REVISAR MERCANCÍA", "2f74d8"], "comprar": ["COMPRAR MERCANCÍA", "2f74d8"],
	"puerto": ["IR AL PUERTO", "1d6fb8"], "terminal": ["IR A LA TERMINAL", "8a5a2b"],
}

var filter: String = "hacer"
var only: int = -1
var list_box: VBoxContainer
var tabs: Dictionary = {}
var _sig: String = ""
var _live: Array[Callable] = []
var _t: float = 0.0


func title() -> String:
	return "PEDIDOS"


func build() -> void:
	Kit.world(self, Color("8fb4e8"), Color("d4dcf0"))
	cam = Kit.camera(self, Vector3(0, 6, 9), Vector3(0, 1, 0), 50.0)
	var bg := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.gradient = Gradient.new()
	gt.gradient.colors = PackedColorArray([Color("4f8fe6"), Color("a9d2ff")])
	gt.fill_to = Vector2(0, 1)
	bg.texture = gt
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(bg)
	top_bar()
	if company.has_factory() and _of("hacer").is_empty() and not _of("listos").is_empty():
		filter = "listos"
	var row := Kit.hbox(8)
	for fd: Array in FILTERS:
		var b := Kit.button("", Kit.BLUE, 20, 221, 62)
		b.name = "Filter_" + str(fd[0])
		var id: String = fd[0]
		b.pressed.connect(func() -> void:
			filter = id
			_sig = ""
			refresh())
		tabs[id] = b
		row.add_child(b)
	Kit.place(ui, row, Vector2(20, 124), Vector2(680, 62))
	list_box = Kit.vbox(12)
	var sc := Kit.scroll(list_box, screen_h() - 200.0 - 122.0)
	sc.name = "List"
	Kit.place(ui, sc, Vector2(20, 200), Vector2(680, screen_h() - 200.0 - 122.0))
	nav(2, "PEDIDOS")


## Pedidos (o envíos) de cada filtro: [edificio, pedido].
func _of(id: String) -> Array:
	var out: Array = []
	for b: Dictionary in company.factories():
		if only >= 0 and int(b["uid"]) != only:
			continue
		var f: Dictionary = b["factory"]
		if id == "ruta":
			for s: Dictionary in f["shipments"]:
				out.append([b, s])
			continue
		for o: Dictionary in f["orders"]:
			if bool(o["packed"]) == (id == "listos"):
				out.append([b, o])
	return out


func refresh() -> void:
	super.refresh()
	if list_box == null:
		return
	var sig: String = filter + str(only)
	for b: Dictionary in company.factories():
		var f: Dictionary = b["factory"]
		sig += "|%s%s%s%d%d" % [str(f["products"]), str((f["orders"] as Array).map(func(o: Dictionary) -> Array: return [o["client"], o["need"], o["packed"]])),
				(f["shipments"] as Array).size(), mini(1, int(f["stock"])), mini(1, int(f["incoming"]))]
	if sig == _sig:
		return
	_sig = sig
	for fd: Array in FILTERS:
		var tb: Button = tabs[fd[0]]
		tb.text = "%s · %d" % [fd[1], _of(str(fd[0])).size()]
		var bg: Color = Kit.NAVY if fd[0] == filter else Color("6f9fe0")
		for st: String in ["normal", "hover", "focus", "pressed"]:
			tb.add_theme_stylebox_override(st, Kit.sb(bg, 22, bg.darkened(0.35), 3, 6, 8))
	_live.clear()
	for c: Node in list_box.get_children():
		list_box.remove_child(c)
		c.queue_free()
	var any: bool = false
	for b: Dictionary in company.factories():
		if only >= 0 and int(b["uid"]) != only:
			continue
		var rows: Array = _of(filter).filter(func(e: Array) -> bool: return int(e[0]["uid"]) == int(b["uid"]))
		list_box.add_child(_head(b, rows.size()))
		for i: int in rows.size():
			any = true
			list_box.add_child(_truck(b["factory"], rows[i][1]) if filter == "ruta" else _card(b, rows[i][1]))
		if rows.is_empty():
			list_box.add_child(_empty(b["factory"]))
	if only >= 0 and company.factories().size() > 1:
		var all := Kit.button("VER TODAS LAS FÁBRICAS", Kit.BLUE, 20, 0, 60)
		all.name = "All"
		all.pressed.connect(func() -> void:
			only = -1
			_sig = ""
			refresh())
		list_box.add_child(all)
	if any:
		_sweep()


## Las fichas entran una detrás de otra.
func _sweep() -> void:
	var n: int = 0
	for c: Control in list_box.get_children():
		c.modulate.a = 0.0
		var tw := c.create_tween()
		tw.tween_interval(minf(0.4, n * 0.05))
		tw.tween_property(c, "modulate:a", 1.0, 0.18)
		n += 1


func _process(delta: float) -> void:
	_t += delta
	if _t < 0.2:
		return
	_t = 0.0
	for c: Callable in _live:
		c.call()


func _head(b: Dictionary, n: int) -> Control:
	var f: Dictionary = b["factory"]
	var p := Kit.panel(Color(str(company.ftype(f)["color"])), 18, 4, 8)
	var row := Kit.hbox(10)
	var tex: Texture2D = Kit.icon_texture("b_" + str(b["kind"]))
	if tex != null:
		row.add_child(Kit._icon_rect(58, tex))
	var v := Kit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := Kit.text("%s · Nv %d" % [company.ftype(f)["name"], company.factory_level(f)], 25, Kit.WHITE, 7)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(t)
	var s := Kit.text("%d de %d pedidos · temporada ×%s" % [(f["orders"] as Array).size(), company.max_orders(f), ("%.1f" % company.season_mult(f)).replace(".", ",")], 18, Color("fff3c4"), 5)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(s)
	row.add_child(v)
	var uid: int = int(b["uid"])
	var sb := Kit.button("PROVEEDORES", Kit.BLUE, 16, 140, 54)
	sb.name = "Partners%d" % uid
	sb.pressed.connect(func() -> void: app.show_factory(uid, "partners"))
	row.add_child(sb)
	var pb := Kit.button("ENTRAR", Kit.ORANGE, 18, 120, 54)
	pb.name = "Go%d" % uid
	pb.pressed.connect(func() -> void: app.show_factory(uid))
	row.add_child(pb)
	p.add_child(row)
	return p


func _empty(f: Dictionary) -> Control:
	var p := Kit.panel(Color(1, 1, 1, 0.75), 16, 0, 12)
	var l := Kit.text("", 20, Kit.NAVY)
	var upd := func() -> void:
		match filter:
			"ruta":
				l.text = "Ningún camión en ruta"
			"listos":
				l.text = "Nada preparado todavía"
			_:
				l.text = "Sin pedidos pendientes · el siguiente en %s" % Plant.clock(company.next_order_in(f))
	upd.call()
	_live.append(upd)
	p.add_child(l)
	return p


func _card(b: Dictionary, o: Dictionary) -> Control:
	var f: Dictionary = b["factory"]
	var uid: int = int(b["uid"])
	var step: String = company.order_step(f, o)
	var ready: bool = bool(o["packed"])
	var p := Kit.panel(Kit.WHITE, 20, 5, 12, Kit.GREEN if ready else Color("d0d7e6"), 4)
	p.name = "Order"
	var c := Kit.vbox(8)
	var h := Kit.hbox(8)
	var cl := Kit.text(str(o["client"]), 25, Kit.NAVY)
	cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	cl.clip_text = true
	h.add_child(cl)
	var fans: int = Loyalty.stars(company, str(o["client"]))
	if fans > 0:
		h.add_child(Kit.text("★".repeat(fans), 24, Color("ffb400")))
	h.add_child(Kit.icon("coin", 32))
	h.add_child(Kit.text(fmt(company.order_value(f, o)), 26, Color("c25b00")))
	c.add_child(h)
	var tags := Kit.hbox(8)
	tags.alignment = BoxContainer.ALIGNMENT_BEGIN
	if o.has("event"):
		tags.add_child(_tag("♥ %s" % o["event"], Color("d6336c")))
	if company.rush_left(o) > 0.0:
		tags.add_child(_rush(o))
	if int(o.get("finished", 0)) > 0:
		var ft: Control = _tag("★ %d con acabado +%d" % [int(o["finished"]), company.finish_extra(f, o)], Color("b8337f"))
		ft.name = "Finished"
		tags.add_child(ft)
	if bool(o.get("export", false)):
		tags.add_child(_tag("Sale en barco", Color("1d6fb8")))
	elif bool(o.get("rail", false)):
		tags.add_child(_tag("Sale en tren", Color("8a5a2b")))
	elif bool(o.get("partial", false)):
		tags.add_child(_tag("Envío parcial", Color("c9741f")))
	if tags.get_child_count() > 0:
		c.add_child(tags)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 6)
	for k: int in (o["need"] as Array).size():
		var q: int = int(o["need"][k])
		if q > 0:
			g.add_child(_need(str(Catalog.product(k, str(f["type"]))["model"]), q if ready else mini(q, company.at(f["products"], k)), q))
	c.add_child(g)
	var row := Kit.hbox(10)
	var st: Array = STEPS[step]
	var go := Kit.button(st[0], Color(str(st[1])), 22, 0, 68)
	go.name = "Step_" + step
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.pressed.connect(func() -> void: _go(uid, step))
	row.add_child(go)
	if not ready:
		var no := Kit.button("RECHAZAR", Color("c9546a"), 17, 130, 68)
		no.name = "Reject"
		no.pressed.connect(func() -> void: _ask_reject(b, o))
		row.add_child(no)
	c.add_child(row)
	p.add_child(c)
	return p


func _tag(t: String, col: Color) -> Control:
	var p := Kit.panel(col.lightened(0.78), 12, 0, 5)
	(p.get_theme_stylebox("panel") as StyleBoxFlat).shadow_size = 0
	p.add_child(Kit.text(t, 18, col.darkened(0.15)))
	return p


func _rush(o: Dictionary) -> Control:
	var p: PanelContainer = _tag("", Color("1f8f4e"))
	p.name = "Rush"
	var l := p.get_child(0) as Label
	var upd := func() -> void:
		if not is_instance_valid(l):
			return
		var left: float = company.rush_left(o)
		l.text = "⏱ +%d %% si sale antes de %s" % [int(float(Catalog.data()["rush"]["bonus"]) * 100.0), Plant.clock(left)] if left > 0.0 else "Sin prima"
	upd.call()
	_live.append(upd)
	return p


## Producto con su barra «tienes / hace falta».
func _need(model: String, have: int, need: int) -> Control:
	var row := Kit.hbox(6)
	row.custom_minimum_size = Vector2(306, 46)
	row.add_child(Kit.thumb(model, 46))
	var box := Control.new()
	box.custom_minimum_size = Vector2(212, 30)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bar := Bar.new(212, 30, Kit.GREEN if have >= need else Kit.ORANGE)
	bar.value = float(have) / float(need)
	bar.size = Vector2(212, 30)
	box.add_child(bar)
	var t := Kit.text("%d / %d" % [have, need], 19, Kit.WHITE, 6)
	Kit.place(box, t, Vector2.ZERO, Vector2(212, 30))
	row.add_child(box)
	if have >= need:
		row.add_child(Kit.text("✔", 24, Color("2a8a3a")))
	return row


func _go(uid: int, step: String) -> void:
	match step:
		"puerto":
			app.show_port(int(company.port()["uid"]))
		"terminal":
			app.show_rail(int(Railway.terminal(company)["uid"]))
		_:
			var s: String = {"listo": "expedicion", "empaquetar": "empaquetado", "fabricar": "produccion"}.get(step, "recepcion")
			var f: Dictionary = company.factory_by_uid(uid)["factory"]
			# Directo al puesto si se puede jugar; si está averiado u ocupado, a su ventana, que lo explica
			var direct: bool = s != "recepcion" and company.can_play(f, s) and company.play_block(f, s) == ""
			if direct:
				FactoryScreen.launch(app, company, uid, s)
			else:
				app.show_factory(uid, "section:" + s)


func _ask_reject(b: Dictionary, o: Dictionary) -> void:
	var f: Dictionary = b["factory"]
	var col := Kit.modal(ui, "¿Rechazar el pedido?", 660.0, false)
	var t := Kit.text("%s se irá sin comprar: pierdes %s monedas. Queda hueco para otro pedido, que tarda al menos %d s en llegar." % [o["client"], fmt(company.order_value(f, o)), int(Catalog.data()["orders"]["reject_wait"])], 21, Kit.NAVY)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(580, 0)
	col.add_child(t)
	var row := Kit.hbox(14)
	var keep := Kit.button("QUEDÁRMELO", Kit.GREEN, 22, 260, 74)
	keep.name = "Keep"
	keep.pressed.connect(func() -> void: Kit.close_modals(ui))
	row.add_child(keep)
	var no := Kit.button("RECHAZAR", Kit.RED, 22, 240, 74)
	no.name = "DoReject"
	no.pressed.connect(func() -> void:
		company.reject_order(f, o)
		Kit.close_modals(ui)
		refresh())
	row.add_child(no)
	col.add_child(row)


## Camión en ruta: avanza por su carretera hasta el cliente.
func _truck(_f: Dictionary, s: Dictionary) -> Control:
	var p := Kit.panel(Kit.WHITE, 20, 5, 12, Color("d0d7e6"), 4)
	p.name = "Truck"
	var c := Kit.vbox(6)
	var h := Kit.hbox(8)
	var cl := Kit.text(str(s["client"]), 24, Kit.NAVY)
	cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	h.add_child(cl)
	h.add_child(Kit.icon("coin", 30))
	h.add_child(Kit.text(fmt(int(s["value"])), 24, Color("c25b00")))
	c.add_child(h)
	var road := Control.new()
	road.custom_minimum_size = Vector2(630, 72)
	road.draw.connect(func() -> void:
		road.draw_style_box(Kit.sb(Color("5b6377"), 12, Color.TRANSPARENT, 0, 0, 0), Rect2(0, 40, 630, 26))
		for i: int in 20:
			road.draw_rect(Rect2(14 + i * 31, 51, 16, 4), Color("f4f6fb")))
	var tr := Kit.thumb("truck", 66, 1.4, 14.0)
	road.add_child(tr)
	tr.size = Vector2(66, 66)
	c.add_child(road)
	var l := Kit.text("", 19, Color("5a648c"))
	c.add_child(l)
	var upd := func() -> void:
		if not is_instance_valid(tr):
			return
		var left: float = maxf(0.0, float(s["eta"]) - company.now())
		var total: float = maxf(1.0, float(s["eta"]) - float(s.get("from", float(s["eta"]) - 60.0)))
		tr.position = Vector2(lerpf(0.0, 564.0, clampf(1.0 - left / total, 0.0, 1.0)), -4)
		l.text = "Llega en %s" % Plant.clock(left) if left > 0.0 else "Entregando…"
	upd.call()
	_live.append(upd)
	p.add_child(c)
	return p
