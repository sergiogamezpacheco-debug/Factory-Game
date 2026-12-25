class_name RecycleScreen
extends Screen
## Planta de reciclaje: nave con cinta de triaje, contenedores por material y balas recuperadas.
## Muestra el almacén de residuos, lo recuperado, y permite clasificar (minijuego), vender,
## mejorar la planta y contratar un clasificador.

var uid: int = -1
var b: Dictionary
var p: Dictionary
var root: Node3D
var dyn: Node3D
var panel_box: Control
var _t: float = 0.0
var _belt_items: Array[Node3D] = []


func title() -> String:
	return "RECICLAJE"


func build() -> void:
	b = company.factory_by_uid(uid)
	p = b["recycle"]
	Kit.world(self, Color("bfe8c9"), Color("e3f2e6"), Vector3(-55, -40, 0))
	MapLife.follow_clock(self)
	root = Node3D.new()
	add_child(root)
	Build.slab(root, Vector3(60, 0.3, 60), Vector3(0, -0.3, 0), Color("9fd17f"))
	Build.slab(root, Vector3(20, 0.12, 14), Vector3(0, 0.0, 0), Color("a3ab98"))
	# Nave abierta: muro trasero, pilares y tejado verde
	Build.slab(root, Vector3(20, 4.0, 0.3), Vector3(0, 0.1, -7), Color("b5d3bb"))
	for x: float in [-9.8, -3.3, 3.3, 9.8]:
		Build.slab(root, Vector3(0.35, 4.2, 0.35), Vector3(x, 0.1, -6.8), Color("25934a"))
	Build.slab(root, Vector3(20.6, 0.4, 0.6), Vector3(0, 4.2, -6.8), Color("25934a"))
	var sign := Kit.label3(root, "♻ PLANTA DE RECICLAJE", Vector3(0, 3.3, -6.8), 110, Color("1b6b35"))
	sign.outline_size = 16
	sign.outline_modulate = Color.WHITE
	# Cinta de triaje
	Build.slab(root, Vector3(14, 0.9, 1.4), Vector3(0, 0.1, -2.0), Color("4b5468"))
	Build.slab(root, Vector3(14, 0.06, 1.2), Vector3(0, 1.0, -2.0), Color("2b2e3b"))
	# Tolva de entrada y prensa compactadora
	Build.slab(root, Vector3(2.2, 2.6, 2.2), Vector3(-8.2, 0.1, -2.0), Color("ffc928"))
	Build.slab(root, Vector3(2.4, 2.8, 2.0), Vector3(8.3, 0.1, -2.0), Color("8a94a8"))
	Kit.label3(root, "PRENSA", Vector3(8.3, 2.0, -0.95), 70, Color("ffffff"))
	dyn = Node3D.new()
	root.add_child(dyn)
	cam = Kit.camera(self, Vector3(0, 15.0, 19.5), Vector3(0, -1.6, 3.4), 50.0)
	top_bar()
	head_card("Reciclaje · Nivel %d" % int(p["level"]), str(Recycle.level_def(p)["text"]), Color("25934a"), _open_info, open_upgrade, "UpgradePlant")
	nav(-1)
	refresh()


func refresh() -> void:
	super.refresh()
	if dyn == null:
		return
	for c: Node in dyn.get_children():
		c.queue_free()
	_belt_items.clear()
	var ts: Array = Recycle.types()
	var bins: Array[String] = Recycle.bins(p)
	for i: int in bins.size():
		var id: String = bins[i]
		var x: float = -7.0 + i * (14.0 / maxf(1.0, bins.size() - 1))
		var td: Dictionary = Recycle.type_def(id)
		var model: String = str(td.get("bin", "station_grey")) if id != "resto" else "station_grey"
		Kit.m3(model, dyn, Vector3(x, 0.1, 1.4), 1.1)
		var l := Kit.label3(dyn, (str(td["name"]) if id != "resto" else "Resto").to_upper(), Vector3(x, 2.4, 1.4), 60, Color(str(td.get("color", "8a94a8"))).darkened(0.3))
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.outline_size = 12
		l.outline_modulate = Color.WHITE
		# Balas recuperadas delante del contenedor
		var n: int = mini(int(p["recovered"].get(id, 0)) / 5, 6)
		for k: int in n:
			Kit.box3(dyn, Vector3(0.7, 0.5, 0.6), Vector3(x - 0.4 + (k % 2) * 0.8, 0.35 + (k / 2) * 0.52, 3.0), Color(str(td.get("color", "8a94a8"))))
	# Residuos esperando en la tolva y en la cinta
	var items: Array[String] = Recycle.next_items(p, 8, company.rng)
	for i: int in items.size():
		var it: Node3D = RecycleSortScreen.waste_node(dyn, items[i])
		it.position = Vector3(-6.0 + i * 1.6, 1.1, -2.0)
		_belt_items.append(it)
	if not (p["sorter"] as Dictionary).is_empty():
		Kit.m3("worker_work_g", dyn, Vector3(0.5, 0.1, -0.6), 1.0, PI)
	_panel()


func _process(delta: float) -> void:
	_t += delta
	for it: Node3D in _belt_items:
		if is_instance_valid(it):
			it.position.x += delta * 0.8
			if it.position.x > 7.0:
				it.position.x = -6.5


func _panel() -> void:
	if panel_box != null:
		ui.remove_child(panel_box)
		panel_box.queue_free()
	panel_box = Control.new()
	panel_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(panel_box)
	var stored: int = Recycle.stored(p)
	var full: float = float(stored) / float(Recycle.capacity(p))
	var money: int = Recycle.recovered_value(p)
	var s: Dictionary = p["sorter"]
	var sc: Dictionary = Recycle.cfg()["sorter"]
	var ext: bool = Recycle.external_open(p)
	var g := Color("25934a")
	var list: Array = [
		round_chip("Play", "pet", Kit.ORANGE if stored > 0 else Color("8d98b8"), full, str(stored) if stored > 0 else "", "CLASIFICAR", "¡Te espera!" if stored > 0 else "Sin residuos", func() -> void:
			if stored > 0:
				app.show_minigame(RecycleSortScreen, uid), stored > 0),
		round_chip("Sell", "coin", Kit.GREEN if money > 0 else Color("8d98b8"), 1.0 if money > 0 else 0.0, "", "VENDER", "+%s" % fmt(money) if money > 0 else "Nada aún", func() -> void:
			if money > 0:
				Recycle.sell(company, p)
				Sfx.play("cash")
				refresh()),
		round_chip("HireSorter", "worker_work_g" if not s.is_empty() else "person", Color("8b3fd1") if s.is_empty() else Kit.GREEN, 0.0 if s.is_empty() else 1.0, "", "OPERARIO", "Contratar · %d" % int(sc["hire"]) if s.is_empty() else str(s["name"]), func() -> void:
			if s.is_empty() and company.coins >= int(sc["hire"]):
				var names: Array = Catalog.data()["worker"]["names"]
				Recycle.hire_sorter(company, p, str(names[randi() % names.size()]))
				refresh()
			elif s.is_empty():
				toast("No tienes monedas suficientes")),
		round_chip("External", "wheelie_green", Color("1f8f7e") if ext else Color("8d98b8"), 1.0 if ext else 0.0, "", "EXTERNOS", "Ver ofertas" if ext else "Nivel %d" % int(Recycle.cfg()["external"]["level"]), func() -> void:
			if ext:
				open_external()
			else:
				_open_info()),
	]
	var y: float = screen_h() - 545.0
	for i: int in list.size():
		Kit.place(panel_box, list[i], Vector2(14 + i * 180, y))
	var row := Kit.hbox(8)
	for t: Dictionary in Recycle.types():
		var id: String = str(t["id"])
		var have: int = int(p["store"].get(id, 0))
		var rec: int = int(p["recovered"].get(id, 0))
		if have == 0 and rec == 0 and not Recycle.processable(p, id):
			continue
		var chip := Kit.panel(Color(str(t["color"])).lightened(0.6), 12, 2, 5)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := Kit.vbox(0)
		v.add_child(Kit.text(str(t["name"]), 18, Kit.NAVY))
		v.add_child(Kit.text("%d → %d" % [have, rec], 18, Kit.NAVY))
		chip.add_child(v)
		row.add_child(chip)
	foot_card("bale" if Kit.icon_texture("m_bale") != null else "wheelie_green", "Almacén de residuos", "%d de %d · sin clasificar → recuperado" % [stored, Recycle.capacity(p)], full, g if full < 0.8 else Kit.ORANGE, [], row)


func _open_info() -> void:
	info_window("La planta de reciclaje", [["Cómo funciona", "Un camión recoge gratis la basura de tus fábricas. La clasificas en la cinta (o la clasifica un operario) y vendes el material recuperado."],
		["Nivel %d" % int(Recycle.cfg()["external"]["level"]), "Compra residuos a fábricas externas. Los peligrosos te los pagan a ti."]])


func open_upgrade() -> void:
	Kit.close_modals(ui)
	var cost: int = Recycle.upgrade_cost(p)
	var col := Kit.modal(ui, "Mejorar la planta" if cost >= 0 else "Nivel máximo")
	if cost < 0:
		return
	var nx: Dictionary = Recycle.cfg()["levels"][int(p["level"])]
	col.add_child(left_text("Nivel %d: %s" % [int(p["level"]) + 1, nx["text"]], 23, Kit.NAVY, 610))
	var why: String = Recycle.upgrade_block(company, p)
	if why != "":
		col.add_child(left_text(why, 20, Color("a4552a"), 610))
	var b2 := Kit.button("MEJORAR · %s" % fmt(cost), Kit.GREEN, 26, 380, 84)
	b2.name = "ConfirmUpgrade"
	b2.disabled = why != ""
	b2.pressed.connect(func() -> void:
		Recycle.upgrade(company, p)
		Sfx.play("build")
		app.show_recycle(uid))
	var hb := Kit.hbox(0)
	hb.add_child(b2)
	col.add_child(hb)


## Ofertas diarias de fábricas externas: las normales se compran; las peligrosas te las pagan.
func open_external() -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Residuos de otras fábricas")
	col.add_child(Kit.text("Ofertas de hoy · hueco libre: %d" % (Recycle.capacity(p) - Recycle.stored(p)), 19, Color("5a648c")))
	for o: Dictionary in Recycle.offers(company, p):
		var w: Dictionary = Recycle.waste_def(str(o["waste"]))
		var pn := Kit.panel(Kit.WHITE, 16, 4, 10, Color(str(w["color"])), 3)
		var row := Kit.hbox(10)
		var v := Kit.vbox(2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(Kit.text(str(o["company"]), 22, Kit.NAVY))
		v.add_child(Kit.text("%d de %s" % [int(o["units"]), str(w["name"]).to_lower()], 18, Color("5a648c")))
		var why: String = Recycle.offer_block(company, p, o)
		if why != "":
			v.add_child(Kit.text(why, 15, Color("a4552a")))
		row.add_child(v)
		var price: int = int(o["price"])
		var bt := Kit.button("COMPRAR\n%s" % fmt(price) if price >= 0 else "TE PAGAN\n+%s" % fmt(-price), Color("c98a2c") if price >= 0 else Kit.GREEN, 18, 160, 76)
		bt.name = "Offer%d" % int(o["id"])
		bt.disabled = why != ""
		bt.pressed.connect(func() -> void:
			Recycle.accept_offer(company, p, o)
			open_external())
		row.add_child(bt)
		pn.add_child(row)
		col.add_child(pn)
	col.add_child(Kit.text("Residuos de jugadores: disponible con el modo online", 17, Color("5a648c")))
