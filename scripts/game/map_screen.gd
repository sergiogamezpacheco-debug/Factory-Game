class_name MapScreen
extends Screen
## Polígono industrial: parcelas para construir fábricas.

const PLOTS: Array[Vector3] = [Vector3(-5.2, 0, 8.0), Vector3(5.2, 0, 8.0), Vector3(-5.2, 0, -1.0), Vector3(5.2, 0, -1.0), Vector3(-5.2, 0, -10.0), Vector3(5.2, 0, -10.0)]
const PLOT_LEVEL: Array[int] = [1, 4, 7, 10, 14, 18]

var plan: Node3D
var _setup_type: String = ""
var _setup_supplier: String = ""


func title() -> String:
	return "POLÍGONO"


func build() -> void:
	Kit.world(self, Color("a8dcff"), Color("e3ecff"), Vector3(-55, -50, 0))
	plan = Node3D.new()
	add_child(plan)
	plan.rotation.y = deg_to_rad(15.0)
	Build.slab(plan, Vector3(90, 0.3, 90), Vector3(0, -0.3, 0), Color("74bf55"))
	Build.slab(plan, Vector3(2.6, 0.06, 40), Vector3(0, 0, -1), Color("6b7186"))
	for z: float in [3.5, -5.5]:
		Build.slab(plan, Vector3(30, 0.06, 2.0), Vector3(0, 0.005, z), Color("6b7186"))
	for z: int in range(-19, 18, 3):
		Build.slab(plan, Vector3(0.22, 0.04, 1.4), Vector3(0, 0.06, z), Color("ffffff"))
	for i: int in PLOTS.size():
		var free: bool = company.level >= PLOT_LEVEL[i]
		Build.slab(plan, Vector3(8.2, 0.12, 7.0), PLOTS[i], Color("caa06a") if free else Color("a8957a"))
		for cx: float in [-3.9, 3.9]:
			for cz: float in [-3.3, 3.3]:
				Build.slab(plan, Vector3(0.18, 0.7, 0.18), PLOTS[i] + Vector3(cx, 0, cz), Color("f6ead2"))
	if company.has_factory():
		Build.food_building(plan, PLOTS[0] + Vector3(0, 0.1, 0))
	else:
		Kit.m3("slot_marker", plan, PLOTS[0] + Vector3(0, 0.13, 0), 2.6)
	Kit.m3("truck", plan, Vector3(0.6, 0, -14.0), 0.7, PI / 2)
	Kit.m3("forklift", plan, Vector3(-9.8, 0, 3.3), 0.8, 1.2)
	for p: Vector3 in [Vector3(-11, 0, 12), Vector3(11, 0, 12.5), Vector3(-11.5, 0, 3), Vector3(11.5, 0, 2.5), Vector3(-11, 0, -6), Vector3(11.2, 0, -6.5), Vector3(-10.5, 0, -15), Vector3(10.6, 0, -15.5), Vector3(-2.5, 0, 14.5), Vector3(3, 0, 15), Vector3(0, 0, -19), Vector3(-13, 0, -1)]:
		Kit.m3("tree", plan, p, 1.3, p.x)
	for p: Vector3 in [Vector3(-12.5, 0, 8), Vector3(12.8, 0, -1), Vector3(2.8, 0, -17.5)]:
		Kit.m3("bush", plan, p, 1.3)
	Build.slab(plan, Vector3(6, 0.08, 4), Vector3(-13, 0, -12), Color("4fb3f0"))
	cam = Build.ortho_camera(self, Vector3(-2.2, 0, 1.0), 23.0, 45.0, 52.0, -1.2)
	_overlays()
	top_bar()
	nav(0)


func _overlays() -> void:
	for i: int in PLOTS.size():
		var p: Vector2 = sp(plan.to_global(PLOTS[i] + Vector3(0, 2.2, 0)))
		if i == 0:
			if company.has_factory():
				var card := Kit.panel(Kit.WHITE, 18, 5, 8, Kit.ORANGE, 4)
				var col := Kit.vbox(2)
				col.add_child(Kit.text("ALIMENTACIÓN", 22, Kit.NAVY))
				col.add_child(Kit.text("Entrar ▶", 20, Color("d97a00")))
				card.add_child(col)
				card.name = "EnterFactory"
				Kit.tappable(card, func() -> void: app.show_factory())
				_center(card, p + Vector2(0, -40))
			else:
				var b := Kit.button("CONSTRUIR", Kit.ORANGE, 30, 240, 80)
				b.name = "BuildPlot"
				b.pressed.connect(open_build)
				_center(b, p)
		elif company.level < PLOT_LEVEL[i]:
			var badge := Kit.panel(Color(0.1, 0.15, 0.35, 0.85), 16, 0, 6)
			var r := Kit.hbox(4)
			r.add_child(Kit.icon("lock", 30))
			r.add_child(Kit.text("Nivel %d" % PLOT_LEVEL[i], 20, Kit.WHITE, 5))
			badge.add_child(r)
			_center(badge, p)
	if not company.has_factory():
		var hint := Kit.panel(Kit.WHITE, 20, 5, 12)
		var t := Kit.text("Tu terreno está vacío. Construye tu primera fábrica en la parcela libre.", 22, Kit.NAVY)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(580, 0)
		hint.add_child(t)
		Kit.place(ui, hint, Vector2(50, 126))


func _center(c: Control, at: Vector2) -> void:
	ui.add_child(c)
	c.reset_size()
	var s: Vector2 = c.get_combined_minimum_size()
	c.position = Vector2(clampf(at.x - s.x / 2.0, 10.0, 710.0 - s.x), at.y - s.y / 2.0)


# ---------------------------------------------------------------- construir
func open_build() -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Construir fábrica")
	var list := Kit.vbox(10)
	for t: Dictionary in Catalog.data()["factory_types"]:
		var ok_level: bool = company.level >= int(t["level"])
		var p := Kit.panel(Kit.WHITE if ok_level else Color("e3e7f0"), 18, 4, 12)
		var row := Kit.hbox(12)
		var info := Kit.vbox(2)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var n := Kit.text(str(t["name"]), 26, Kit.NAVY)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		info.add_child(n)
		var d := Kit.text(str(t["desc"]), 18, Color("5a648c"))
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(380, 0)
		info.add_child(d)
		row.add_child(info)
		if ok_level:
			var b := Kit.button("CONSTRUIR\n%s" % _fmt(int(t["cost"])), Kit.GREEN, 20, 150, 80)
			b.name = "Build_" + str(t["id"])
			b.disabled = not company.can_build(str(t["id"]))
			var id: String = str(t["id"])
			b.pressed.connect(func() -> void: _pick_supplier(id))
			row.add_child(b)
		else:
			var lock := Kit.hbox(4)
			lock.add_child(Kit.icon("lock", 34))
			lock.add_child(Kit.text("Nivel %d" % int(t["level"]), 20, Kit.NAVY))
			lock.custom_minimum_size = Vector2(150, 0)
			row.add_child(lock)
		p.add_child(row)
		list.add_child(p)
	col.add_child(Kit.scroll(list, minf(820.0, screen_h() - 380.0)))
	var r2 := Kit.hbox(0)
	r2.add_child(_close_button())
	col.add_child(r2)


func _pick_supplier(type_id: String) -> void:
	_setup_type = type_id
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Paso 1 de 2 · Proveedor")
	col.add_child(Kit.text("Te venderá la mercancía sin clasificar", 20, Color("5a648c")))
	var list := Kit.vbox(12)
	for s: Dictionary in Catalog.data()["suppliers"]:
		var id: String = str(s["id"])
		list.add_child(supplier_card(s, false, func() -> void: _pick_logistics(id)))
	col.add_child(Kit.scroll(list, minf(860.0, screen_h() - 360.0)))


func _pick_logistics(sup: String) -> void:
	_setup_supplier = sup
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Paso 2 de 2 · Logística")
	col.add_child(Kit.text("Llevará tus pedidos a los clientes", 20, Color("5a648c")))
	var list := Kit.vbox(12)
	for l: Dictionary in Catalog.data()["logistics"]:
		var id: String = str(l["id"])
		list.add_child(logistics_card(l, false, func() -> void: _finish_build(id)))
	col.add_child(Kit.scroll(list, minf(860.0, screen_h() - 360.0)))


func _finish_build(logi: String) -> void:
	Kit.close_modals(ui)
	if company.build_factory(_setup_type, _setup_supplier, logi):
		Game.save()
		app.show_map()
		app.screen.toast("¡Fábrica construida! Toca la fábrica para entrar")
	else:
		toast("No se pudo construir")
