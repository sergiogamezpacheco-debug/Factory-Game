class_name CafeScreen
extends Screen
## Cafetería por dentro: barra con sus máquinas, cola de clientes, mesas ocupadas, carta y mejoras.

var uid: int = -1
var b: Dictionary
var k: Dictionary
var root: Node3D
var people: Node3D
var staff_n: Node3D
var panel_box: Control
var _sig: String = ""
var _queue_l: Label
var _queue_bar: Bar
var _play: Button
var _t: float = 0.0


## "" = cafetería, "panaderia" o "foodtruck".
var kind: String = ""


func title() -> String:
	return {"panaderia": "PANADERÍA", "foodtruck": "FOOD TRUCK", "supermercado": "SUPERMERCADO", "ropa": "TIENDA DE ROPA"}.get(kind, "CAFETERÍA")


static func shift_script(shop: String) -> Script:
	match shop:
		"panaderia":
			return BakeryShiftScreen
		"foodtruck":
			return GrillShiftScreen
		"supermercado":
			return StockShiftScreen
		"ropa":
			return DressShiftScreen
	return CafeShiftScreen


func build() -> void:
	b = company.factory_by_uid(uid)
	k = b["cafe"]
	kind = str(k.get("shop", ""))
	Kit.world(self, {"panaderia": Color("f3cfa0"), "foodtruck": Color("a8dcff"), "supermercado": Color("d3ebda"), "ropa": Color("f6d9ea")}.get(kind, Color("ffd9c2")), Color("c9b4bc"), Vector3(-55, -30, 0))
	MapLife.follow_clock(self)
	root = Node3D.new()
	add_child(root)
	match kind:
		"panaderia":
			StreetArt.bakery_room(root, int(k["level"]))
		"foodtruck":
			StreetArt.truck_yard(root, int(k["level"]))
		"supermercado":
			HoodArt.market_room(root, int(k["level"]))
		"ropa":
			HoodArt.boutique_room(root, int(k["level"]))
		_:
			room(root, int(k["level"]))
	people = Node3D.new()
	root.add_child(people)
	staff_n = Node3D.new()
	root.add_child(staff_n)
	cam = Kit.camera(self, Vector3(0, 9.4, 13.0), Vector3(0, -2.6, 1.6), 46.0)
	coin_from = Vector2(360, 460)
	top_bar()
	head_card("%s · Nivel %d" % [Cafe.level_def(k)["name"], int(k["level"])], str(Cafe.level_def(k)["text"]), Color(str(Cafe.cfg(k).get("color", "e4577f"))), _open_info)
	nav(-1)
	refresh()


## Sala: suelo de damero, pared con carta y estantes, barra con las máquinas de cada nivel.
static func room(n: Node3D, level: int) -> void:
	Build.slab(n, Vector3(40, 0.2, 40), Vector3(0, -0.32, 0), Color("e9b99a"))
	for x: int in 10:
		for z: int in 11:
			Build.slab(n, Vector3(1.3, 0.1, 1.3), Vector3(-5.85 + x * 1.3, -0.1, -4.5 + z * 1.3), Color("fff3e2") if (x + z) % 2 == 0 else Color("f3a9bf"))
	Build.slab(n, Vector3(13.4, 5.2, 0.3), Vector3(0, 0, -5.2), Color("ffe9cf"))
	Build.slab(n, Vector3(13.4, 1.4, 0.36), Vector3(0, 0, -5.2), Color("b9744a"))
	Build.slab(n, Vector3(13.6, 0.25, 0.5), Vector3(0, 5.1, -5.2), Color("e4577f"))
	# Pizarra con la carta
	Build.slab(n, Vector3(5.0, 2.3, 0.12), Vector3(0, 2.6, -4.98), Color("7a4424"))
	Build.slab(n, Vector3(4.7, 2.0, 0.14), Vector3(0, 2.75, -4.96), Color("2f4a45"))
	var items: Array[String] = Cafe.menu(level)
	var pics: Dictionary = {"donut": "donut", "coffee": "cup_coffee", "drink": "soda", "shake": "p_batido", "slush": "slush"}
	for i: int in items.size():
		var x: float = (i - (items.size() - 1) / 2.0) * 0.92
		Kit.m3(str(pics[items[i]]), n, Vector3(x, 3.3, -4.7), 1.45 if items[i] != "shake" else 1.15, 0.3)
	for side: float in [-1.0, 1.0]:
		for y: float in [2.7, 3.7]:
			Build.slab(n, Vector3(2.4, 0.1, 0.6), Vector3(side * 4.6, y, -4.8), Color("a8683a"))
			for j: int in 4:
				Kit.m3(["cup_coffee", "jar_red", "cup_coffee", "jar_lemon"][j], n, Vector3(side * 4.6 - 0.8 + j * 0.54, y + 0.1, -4.75), 0.9)
	# Encimera trasera y barra
	Build.slab(n, Vector3(9.6, 1.0, 0.9), Vector3(0, 0, -4.5), Color("8a5030"))
	Build.slab(n, Vector3(9.8, 0.1, 1.0), Vector3(0, 1.0, -4.5), Color("fff8ee"))
	CafeArt.coffee_machine(n, Vector3(-1.2, 1.1, -4.5), 0.95)
	if level >= 2:
		for i: int in 4:
			Build.cyl(n, 0.13, 0.85, Vector3(0.45 + i * 0.36, 1.1, -4.5), Color(str(Cafe.cfg()["options"]["drinks"][i][1])))
	if level >= 3:
		CafeArt.blender(n, Vector3(-2.7, 1.1, -4.5), Color("ff7fa0"))
		CafeArt.blender(n, Vector3(-3.5, 1.1, -4.5), Color("ffd84a"))
	if level >= 4:
		CafeArt.slush_machine(n, Vector3(3.2, 1.1, -4.5), 0.95)
	Build.slab(n, Vector3(9.6, 1.05, 0.9), Vector3(0, 0, -1.9), Color("e4577f"))
	for i: int in 16:
		Build.slab(n, Vector3(0.06, 0.95, 0.05), Vector3(-4.5 + i * 0.6, 0.02, -1.44), Color("ffb7cd"))
	Build.slab(n, Vector3(9.9, 0.12, 1.1), Vector3(0, 1.05, -1.9), Color("fff8ee"))
	CafeArt.showcase(n, Vector3(-3.3, 1.17, -1.9), 2.6)
	Build.slab(n, Vector3(0.8, 0.55, 0.5), Vector3(3.6, 1.17, -1.9), Color("3b4a6b"))
	Build.slab(n, Vector3(0.6, 0.3, 0.06), Vector3(3.6, 1.35, -1.64), Color("a8f0c0"))
	# Mesas
	for e: Array in [[Vector3(-4.4, 0, 2.4), "3fae6a"], [Vector3(4.4, 0, 2.4), "3f9be8"], [Vector3(-4.4, 0, 5.4), "ff9f1c"], [Vector3(4.4, 0, 5.4), "8d62e0"]]:
		CafeArt.table(n, e[0], Color(str(e[1])), false)
	Kit.m3("tree", n, Vector3(-5.9, 0, -0.6), 0.55)
	Kit.m3("tree", n, Vector3(5.9, 0, -0.6), 0.55)


func _open_info() -> void:
	var how: String = {"panaderia": "Amasa al ritmo y saca cada pan del horno en su punto. Cada tanda sirve a tres clientes.", "foodtruck": "Dale la vuelta a la carne en su punto y monta cada hamburguesa como en el ticket, sin que se tuerza.", "supermercado": "Repón los estantes con lo que trae el carro, tira lo caducado y da el cambio justo en la caja.", "ropa": "Fíjate en la foto del cliente y vístelo igual, de memoria."}.get(kind, "Prepara la comanda de cada cliente antes de que se canse.")
	info_window(str(Catalog.item(str(b["kind"]))["name"]), [["El turno", how], ["Mientras no estás", "Los clientes hacen cola solos. Contrata gente para que los atienda sin ti."],
		biz._goods_text(kind) if kind in ["supermercado", "ropa"] else ["Ingredientes", "Con tu fábrica de Alimentación te cuestan un 60 % menos." if kind != "" else "Con tus fábricas de Alimentación y Golosinas te cuestan un 60 % menos."], ["★ HOY", "El producto del día se paga un 30 % más."]])


func refresh() -> void:
	super.refresh()
	if people == null:
		return
	var w: int = Cafe.waiting(k)
	var sig: String = "%d|%d|%d|%.1f" % [w, (k["staff"] as Array).size(), int(k["level"]), float(k["rating"])]
	if sig == _sig and panel_box != null:
		return
	_sig = sig
	_people(w)
	_panel()


## Cola en la barra (hasta 10) y mesas ocupadas según la valoración.
func _people(w: int) -> void:
	for c: Node in people.get_children() + staff_n.get_children():
		c.queue_free()
	for i: int in mini(w, 10):
		var row: int = i / 4
		var x: float = -2.1 + (i % 4) * 1.4 + (0.35 if row % 2 == 1 else 0.0)
		var p: Node3D = Kit.m3("person_%d" % ((i * 5 + uid) % 6), people, Vector3(x, 0, -0.7 + row * 1.25), 1.12, PI + sin(i * 3.1) * 0.3)
		p.set_meta("t", i * 1.3)
	var seats: Array = [[Vector3(-5.35, 0, 2.4), PI / 2.0], [Vector3(5.35, 0, 2.4), -PI / 2.0], [Vector3(-3.45, 0, 2.4), -PI / 2.0], [Vector3(3.45, 0, 5.4), PI / 2.0], [Vector3(-5.35, 0, 5.4), PI / 2.0], [Vector3(5.35, 0, 5.4), -PI / 2.0]]
	for i: int in mini(seats.size(), 1 + int(k["rating"])):
		Kit.m3("person_%d_sit" % ((i * 5 + 2) % 6), people, seats[i][0], 1.05, float(seats[i][1]))
	var st: Array = k["staff"]
	for i: int in st.size():
		if kind == "foodtruck" and i > 0:
			break
		var s: Node3D = Kit.m3("barista" if i % 2 == 0 else "barista_b", staff_n, Vector3(-0.9 + i * 1.7, 0, -3.1), 1.15, 0.0)
		s.set_meta("x", s.position.x)
		s.set_meta("t", i * 2.0)
		var l := Kit.label3(staff_n, str(st[i]["name"]), Vector3(-0.9 + i * 1.7, 2.5, -3.1), 40, Color("7a1d44"))
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.outline_size = 14
		l.outline_modulate = Color.WHITE


func _process(delta: float) -> void:
	_t += delta
	for p: Node in people.get_children():
		if p.has_meta("t"):
			(p as Node3D).position.y = absf(sin(_t * 2.2 + float(p.get_meta("t")))) * 0.06
	for s: Node in staff_n.get_children():
		if s.has_meta("x"):
			(s as Node3D).position.x = float(s.get_meta("x")) + sin(_t * 0.9 + float(s.get_meta("t"))) * 0.5


func _panel() -> void:
	if panel_box != null:
		panel_box.queue_free()
	var card := Kit.panel(Color(1, 1, 1, 0.97), 24, 5, 12)
	var col := Kit.vbox(10)
	# Clientes y valoración
	var r0 := Kit.hbox(12)
	var v := Kit.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ql := Kit.text("Clientes esperando: %d de %d" % [Cafe.waiting(k), Cafe.queue_cap(k)], 22, Kit.NAVY)
	ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(ql)
	var bar := Bar.new(400, 18, Color("ffbe1f"))
	bar.value = float(Cafe.waiting(k)) / float(Cafe.queue_cap(k))
	v.add_child(bar)
	r0.add_child(v)
	var rv := Kit.vbox(0)
	var stars := Kit.hbox(0)
	for i: int in 5:
		stars.add_child(Kit.text("★", 28, Color("ffb400") if float(k["rating"]) >= i + 0.5 else Color("cfd5e3")))
	rv.add_child(stars)
	rv.add_child(Kit.text("%s · vienen %s/min" % [_dec(float(k["rating"])), _dec(Cafe.arrivals_per_min(k))], 17, Color("5a648c")))
	r0.add_child(rv)
	col.add_child(r0)
	# Carta con precios
	var menu := Kit.hbox(8)
	var sp_id: String = Cafe.special(company, int(k["level"]), k)
	for it: Dictionary in Cafe.cfg(k)["items"]:
		var id: String = str(it["id"])
		var open: bool = int(it["level"]) <= int(k["level"])
		var p := Kit.panel(Color("fff3c4") if id == sp_id and open else (Color("fdf6ee") if open else Color("dfe3ec")), 14, 3, 5, Color("ffb400") if id == sp_id and open else Color("ecd9c4"), 3)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var c := Kit.vbox(0)
		var ic := Kit.hbox(0)
		var th := Kit.thumb(str(it["model"]), 58)
		th.modulate = Color.WHITE if open else Color(0.4, 0.42, 0.5, 0.55)
		ic.add_child(th)
		c.add_child(ic)
		c.add_child(Kit.text(str(it["name"]), 18, Kit.NAVY))
		c.add_child(Kit.text("%d" % int(round(Cafe.price(company, k, id))) if open else "Nivel %d" % int(it["level"]), 18, Color("c25b00") if open else Color("5a648c")))
		if id == sp_id and open:
			c.add_child(Kit.text("★ HOY", 18, Color("c25b00")))
		p.add_child(c)
		menu.add_child(p)
	col.add_child(menu)
	_play = Kit.button("ABRIR TURNO · %d CLIENTES" % Cafe.shift_size(k), Kit.ORANGE, 27, 0, 82)
	_play.name = "Play"
	_play.disabled = Cafe.shift_size(k) < 3
	if _play.disabled:
		_play.text = "ESPERANDO CLIENTES…"
	_play.pressed.connect(func() -> void: app.show_minigame(shift_script(kind), uid))
	col.add_child(_play)
	var r2 := Kit.hbox(10)
	var cost: int = Cafe.upgrade_cost(k)
	var ub_why: String = Cafe.upgrade_block(company, k)
	var up := Kit.button("MEJORAR · %s" % fmt(cost) if cost >= 0 else "NIVEL MÁXIMO", Kit.GREEN, 19, 325, 66)
	up.name = "UpgradeCafe"
	up.disabled = ub_why != ""
	up.pressed.connect(func() -> void:
		Cafe.upgrade(company, k)
		Sfx.play("build")
		app.show_cafe(uid))
	r2.add_child(up)
	var hw: String = Cafe.hire_block(company, k)
	var full: bool = (k["staff"] as Array).size() >= Cafe.staff_max(k)
	var hire := Kit.button("%s %d / %d" % [str(Cafe.cfg(k).get("worker", "Camareros")).to_upper(), (k["staff"] as Array).size(), Cafe.staff_max(k)] if full else "CONTRATAR · %s" % fmt(Cafe.hire_cost(k)), Color("8b3fd1"), 19, 325, 66)
	hire.name = "HireBarista"
	hire.disabled = hw != ""
	hire.pressed.connect(func() -> void:
		var names: Array = Catalog.data()["worker"]["names"]
		Cafe.hire(company, k, str(names[randi() % names.size()]))
		refresh())
	r2.add_child(hire)
	col.add_child(r2)
	var note: String = ""
	if cost >= 0:
		var nx: Dictionary = Cafe.cfg(k)["levels"][int(k["level"])]
		note = "Nivel %d: %s" % [int(k["level"]) + 1, nx["text"]] + (" · " + ub_why if ub_why != "" else "")
	else:
		note = "Ganado hasta ahora: %s monedas" % fmt(int(k["earned"]))
	var nl := Kit.text(note, 18, Color("5a648c"))
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nl.custom_minimum_size = Vector2(640, 0)
	col.add_child(nl)
	card.add_child(col)
	panel_box = card
	Kit.place(ui, card, Vector2(18, 0), Vector2(684, 0))
	card.reset_size()
	card.size.x = 684
	card.position.y = screen_h() - 124.0 - card.get_combined_minimum_size().y
	if ui.get_node_or_null("Toasts") != null:
		ui.get_node("Toasts").move_to_front()


static func _dec(v: float) -> String:
	return ("%.1f" % v).replace(".", ",")
