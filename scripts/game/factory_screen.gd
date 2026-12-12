class_name FactoryScreen
extends Screen
## Interior de la fábrica: recepción, puestos de clasificación, almacén y expedición.

const PX: Array[float] = [-4.6, 0.2, 5.0]
const COLORS: Array[String] = ["red", "blue", "yellow"]

var plan: Node3D
var dyn: Node3D
var cards: Control
var _anim: float = 0.0


func title() -> String:
	return "ALIMENTACIÓN"


func build() -> void:
	Kit.world(self, Color("9fc8ef"), Color("dfe7fb"), Vector3(-55, -40, 0))
	plan = Node3D.new()
	add_child(plan)
	plan.rotation.y = deg_to_rad(12.0)
	Build.slab(plan, Vector3(80, 0.3, 80), Vector3(0, -0.32, 0), Color("74bf55"))
	Build.slab(plan, Vector3(17, 0.14, 19), Vector3(0, -0.06, 0), Color("e2cfa8"))
	Build.slab(plan, Vector3(7.2, 0.15, 5.6), Vector3(-4.4, -0.06, -6.4), Color("b4bbc8"))
	Build.slab(plan, Vector3(7.2, 0.15, 5.6), Vector3(4.4, -0.06, -6.4), Color("c9ced8"))
	Build.slab(plan, Vector3(16.4, 0.15, 5.2), Vector3(0, -0.055, 0), Color("ecd7ae"))
	Build.slab(plan, Vector3(16.4, 0.15, 4.4), Vector3(0, -0.055, 6.8), Color("d9c094"))
	Build.wall(plan, Vector2(-8.5, -9.5), Vector2(-6.4, -9.5), 2.6)
	Build.wall(plan, Vector2(-2.4, -9.5), Vector2(8.5, -9.5), 2.6)
	Build.wall(plan, Vector2(-8.5, -9.5), Vector2(-8.5, 9.5), 1.4)
	Build.wall(plan, Vector2(8.5, -9.5), Vector2(8.5, 9.5), 1.0)
	Build.wall(plan, Vector2(-8.5, 9.5), Vector2(1.0, 9.5), 0.8)
	Build.wall(plan, Vector2(0.0, -9.5), Vector2(0.0, -4.6), 1.2)
	Kit.m3("truck", plan, Vector3(-4.4, 0, -12.6), 0.9, PI / 2)
	Kit.m3("rack", plan, Vector3(2.6, 0, -8.6))
	Kit.m3("rack", plan, Vector3(5.8, 0, -8.6))
	Kit.m3("forklift", plan, Vector3(6.2, 0, -5.4), 0.9, -2.0)
	Kit.m3("arm_yellow", plan, Vector3(-7.4, 0, 2.0), 0.8, 1.4)
	for p: Vector3 in [Vector3(11, 0, 6), Vector3(11.5, 0, -4), Vector3(-11, 0, 8), Vector3(-11.4, 0, -3), Vector3(4, 0, 12.5), Vector3(-5, 0, 12.2)]:
		Kit.m3("tree", plan, p, 1.3, p.x)
	dyn = Node3D.new()
	plan.add_child(dyn)
	cam = Build.ortho_camera(self, Vector3(0, 0, 0.8), 19.5, 45.0, 52.0, -1.0)
	cards = Control.new()
	cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(cards)
	top_bar()
	nav(1)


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
	var pallets: int = clampi(int(ceil(company.stock / 10.0)), 0, 8)
	for i: int in pallets:
		Kit.m3("pallet_stack", dyn, Vector3(-7.0 + (i % 4) * 1.75, 0, -7.7 + (i / 4) * 1.9), 0.8, 0.1 * i)
	var shown: int = clampi(int(ceil((company.products[0] + company.products[1] + company.products[2] + company.products[3]) / 6.0)), 0, 6)
	for i: int in shown:
		Kit.m3(str(Catalog.product(i % 4)["model"]), dyn, Vector3(1.6 + (i % 3) * 1.1, 0, -6.2 + (i / 3) * 1.0), 0.8, i)
	Kit.m3("station_blue", dyn, Vector3(-4.6, 0, -0.9), 0.85, 0.0)
	Kit.m3("conveyor", dyn, Vector3(-2.6, 0, -0.9), 0.75, 0.0)
	for n: int in 3:
		Kit.m3(str(Catalog.product(n)["model"]), dyn, Vector3(-3.3 + n * 0.6, 0.58, -0.9), 0.9)
	if bool(company.puestos[0]["worker"]):
		Kit.m3("worker_work", dyn, Vector3(-2.6, 0, 0.4), 1.0, PI)
	else:
		Kit.m3("slot_marker", dyn, Vector3(-2.6, 0.02, 0.8), 0.9)
	Kit.box3(dyn, Vector3(3.2, 0.85, 2.2), Vector3(3.6, 0.42, -0.9), Color("8a94a8"))
	Kit.m3("open_box", dyn, Vector3(3.6, 0.85, -0.9), 0.45)
	Kit.m3("slot_marker", dyn, Vector3(3.6, 0.02, 0.8), 0.9)
	if not company.shipments.is_empty():
		Kit.m3("truck", dyn, Vector3(3.6, 0, 11.6), 0.9, PI / 2)
	Kit.m3("pallet_stack", dyn, Vector3(-3.0, 0, 6.8), 0.9)
	Kit.m3("worker_idle", dyn, Vector3(-1.2, 0, 6.2), 0.95, 0.4)


func _process(delta: float) -> void:
	_anim += delta
	if _anim < 1.3 or dyn == null:
		return
	_anim = 0.0
	if company.stock <= 0:
		return
	if bool(company.puestos[0]["worker"]):
		var item: Node3D = Kit.m3(str(Catalog.product(randi() % 4)["model"]), plan, Vector3(-3.6, 0.58, -0.9), 0.9)
		var tw := item.create_tween()
		tw.tween_property(item, "position:x", -1.6, 1.1)
		tw.tween_callback(item.queue_free)


func _card(at: Vector2, border: Color, build_fn: Callable, on_tap: Callable, node_name: String) -> void:
	var p := Kit.panel(Kit.WHITE, 16, 5, 8, border, 4)
	var col := Kit.vbox(2)
	build_fn.call(col)
	p.add_child(col)
	p.name = node_name
	Kit.tappable(p, on_tap)
	cards.add_child(p)
	p.reset_size()
	var s: Vector2 = p.get_combined_minimum_size()
	p.position = Vector2(clampf(at.x - s.x / 2.0, 6.0, 714.0 - s.x), at.y - s.y)


func _build_cards() -> void:
	_card(_w(Vector3(-4.4, 2.6, -6.6)), Color("8d98b8"), func(c: VBoxContainer) -> void:
		c.add_child(Kit.text("RECEPCIÓN", 18, Color("5a648c")))
		c.add_child(Kit.text("Mercancía: %d" % company.stock, 22, Kit.NAVY))
		c.add_child(Kit.text("Comprar ▶", 20, Color("d97a00"))), open_reception, "CardBuy")
	_card(_w(Vector3(4.4, 3.2, -6.6)), Color("8d98b8"), func(c: VBoxContainer) -> void:
		c.add_child(Kit.text("ALMACÉN", 18, Color("5a648c")))
		var r := Kit.hbox(2)
		for k: int in 4:
			r.add_child(Kit.thumb(str(Catalog.product(k)["model"]), 34))
			r.add_child(Kit.text(str(company.products[k]), 20, Kit.NAVY))
		c.add_child(r), open_orders, "CardStore")
	var border: Color = Kit.GREEN if bool(company.puestos[0]["worker"]) else (Kit.ORANGE if company.can_play(0) else Color("8d98b8"))
	_card(_w(Vector3(-3.4, 2.6, -0.9)), border, func(c: VBoxContainer) -> void:
		c.add_child(Kit.text("PRODUCCIÓN", 18, Color("5a648c")))
		if bool(company.puestos[0]["worker"]):
			c.add_child(Kit.text("Automático", 18, Color("2a8a3a")))
			var b := Bar.new(150, 14, Kit.GREEN)
			b.value = float(company.puestos[0]["carry"])
			c.add_child(b)
		elif company.can_play(0):
			c.add_child(Kit.text("▶ ENVASAR", 22, Color("d97a00")))
		else:
			c.add_child(Kit.text("Sin mercancía", 18, Kit.RED)), open_puesto.bind(0), "CardPuesto0")
	_card(_w(Vector3(3.6, 2.4, -0.9)), Color("8d98b8"), func(c: VBoxContainer) -> void:
		c.add_child(Kit.text("EMPAQUETADO", 18, Color("5a648c")))
		c.add_child(Kit.text("Práctica ▶", 20, Color("d97a00"))), func() -> void: app.show_minigame(PackingScreen, false), "CardPacking")
	_card(_w(Vector3(0, 2.0, 6.8)), Color("8d98b8"), func(c: VBoxContainer) -> void:
		c.add_child(Kit.text("EXPEDICIÓN", 18, Color("5a648c")))
		c.add_child(Kit.text("%d en camino · %d pedidos" % [company.shipments.size(), company.orders.size()], 20, Kit.NAVY))
		c.add_child(Kit.text("Ver pedidos ▶", 20, Color("d97a00"))), open_expedition, "CardShip")


func open_reception() -> void:
	open_buy()
	var col: Node = ui.find_child("Buy", true, false).get_parent().get_parent()
	var b := Kit.button("CONTROL DE ENTRADA (práctica)", Kit.BLUE, 20, 0, 64)
	b.name = "PracticeReception"
	b.pressed.connect(func() -> void: app.show_minigame(ReceptionScreen, false))
	col.add_child(b)


func open_expedition() -> void:
	open_orders()
	var col: Node = ui.find_child("Close", true, false).get_parent().get_parent()
	var b := Kit.button("CARGAR CAMIÓN (práctica)", Kit.BLUE, 20, 0, 64)
	b.name = "PracticeLoading"
	b.pressed.connect(func() -> void: app.show_minigame(LoadingScreen, false))
	col.add_child(b)


func open_puesto(i: int) -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Producción · Línea de envasado")
	var w: Dictionary = Catalog.data()["worker"]
	var row := Kit.hbox(14)
	if not company.puesto_unlocked(i):
		col.add_child(Kit.text("Se desbloquea en el nivel %d" % company.puesto_unlock_level(i), 24, Kit.NAVY))
	elif bool(company.puestos[i]["worker"]):
		var t := Kit.text("Un trabajador clasifica 1 unidad cada %d s mientras haya mercancía. Sueldo: %d monedas por minuto." % [int(w["seconds_per_unit"]), int(w["salary_per_min"])], 22, Kit.NAVY)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(600, 0)
		col.add_child(t)
		var f := Kit.button("DESPEDIR", Kit.RED, 24, 200, 64)
		f.name = "Fire"
		f.pressed.connect(func() -> void:
			company.fire(i)
			Kit.close_modals(ui))
		row.add_child(f)
	else:
		var t := Kit.text("Juega tú: envasa la mercancía en 1-2 minutos (1 unidad por botella). Ganas productos, experiencia y monedas.", 22, Kit.NAVY)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(600, 0)
		col.add_child(t)
		if company.stock < 1:
			col.add_child(Kit.text("Necesitas mercancía: cómprala en Recepción", 20, Kit.RED))
		var play := Kit.button("JUGAR", Kit.ORANGE, 30, 220, 76)
		play.name = "Play"
		play.disabled = not company.can_play(i)
		play.pressed.connect(func() -> void: app.show_minigame(FillingScreen, true))
		row.add_child(play)
		var hire := Kit.button("CONTRATAR\n%d" % int(w["hire"]), Kit.GREEN, 20, 170, 76)
		hire.name = "Hire"
		hire.disabled = company.coins < int(w["hire"])
		hire.pressed.connect(func() -> void:
			company.hire(i)
			Kit.close_modals(ui)
			toast("Trabajador contratado en el puesto %d" % (i + 1)))
		row.add_child(hire)
	row.add_child(_close_button())
	col.add_child(row)
