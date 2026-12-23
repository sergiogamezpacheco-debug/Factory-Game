extends Node
## Estudio visual (23-12-2026): capturas «hoy» y «propuesta» de mapa, interior de fábrica, minijuego y pedidos.
## No cambia el juego: aplica la propuesta por encima de las pantallas reales.
## godot --rendering-driver opengl3 --resolution 720x1280 res://mockups/look_study.tscn

const OUT: String = "res://test_output/mockups"

var app: App
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	rng.seed = 4
	Game.reset()
	app = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(app)
	await wait(0.5)
	var c: Company = Game.company
	c.coins = 48250
	c.unlock_all = true
	c.level = 12
	c.tutorial = 99
	var types: Array = ["golosinas", "alimentacion", "jugueteria"]
	var made: Array[Dictionary] = []
	for i: int in 3:
		var b: Dictionary = c.place(types[i], c.plot_rect(c.free_plots_for(types[i])[0]).position, 0, "", "expres")
		b["factory"]["level"] = [6, 4, 7][i]
		made.append(b)
	var f: Dictionary = made[0]["factory"]
	f["stock"] = 60
	f["incoming"] = 12
	f["products"] = [9, 4, 6, 5, 3, 0, 7, 2]
	f["orders"] = [{"client": "Quiosco Pepe", "need": [6, 0, 4, 0, 0, 0, 0, 0], "unit_price": 9.0, "xp": 20, "packed": false},
			{"client": "Cine Estrella", "need": [0, 0, 0, 0, 5, 6, 0, 0], "unit_price": 11.0, "xp": 21, "packed": false},
			{"client": "Feria del pueblo", "need": [0, 0, 0, 0, 0, 0, 5, 0], "unit_price": 14.0, "xp": 15, "packed": true}]
	f["shipments"] = [{"client": "Supermercado Sol", "units": 9, "value": 88, "eta": c.now() + 900.0, "xp": 19, "bonus": 0.0}]
	for after: bool in [false, true]:
		var tag: String = "2_propuesta" if after else "1_hoy"
		app.show_map()
		await wait(1.0)
		var ms: MapScreen = app.screen
		ms.zoom = 36.0
		ms.cam_target = ms.rect_center(c.plot_rect(c.plot(str(made[0]["plot"])))) + Vector3(6, 0, 6)
		ms._update_camera()
		if after:
			_light(ms)
			_dress_map(ms, c)
		await shot("mapa_" + tag)
		app.show_factory(int(made[0]["uid"]))
		await wait(1.0)
		var fs: FactoryScreen = app.screen
		if after:
			_light(fs)
			_dress_factory(fs)
		await shot("fabrica_" + tag)
		if after:
			_orders(fs, f, c)
		else:
			fs.open_orders()
		await wait(0.5)
		await shot("pedidos_" + tag)
		app.lab_type = "golosinas"
		app.show_minigame(SpecialScreen, -1, 6)
		await wait(1.0)
		var sc: SpecialScreen = app.screen
		if after:
			_light(sc)
			_dress_minigame(sc)
		for i: int in 3:
			sc.tool = sc.job.want[i]
			sc._tap_slot(sc.sp(sc.slot_pos[i]))
		await wait(1.2)
		await shot("minijuego_" + tag)
	get_tree().quit()


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func shot(n: String) -> void:
	await wait(0.4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OUT, n])
	print("captura ", n)


## Luz: las sumas actuales pasan de 1 y queman los claros. Aquí la luz total es 1 y las sombras tienen color.
func _light(root: Node) -> void:
	if root is MapScreen:
		(root as MapScreen).life.set_process(false)
	var n: int = 0
	for l: Node in root.find_children("*", "DirectionalLight3D", true, false):
		var d := l as DirectionalLight3D
		if n == 0:
			d.light_energy = 0.8
			d.light_color = Color("ffe9c4")
			d.rotation_degrees = Vector3(-46, -28, 0) if root is SpecialScreen else Vector3(-44, -68, 0)
			d.shadow_opacity = 0.75
			d.shadow_blur = 2.2
		else:
			d.light_energy = 0.1
		n += 1
	if root is MapScreen:
		(root as MapScreen).life.sun.light_energy = 0.68
	for w: Node in root.find_children("*", "WorldEnvironment", true, false):
		var env: Environment = (w as WorldEnvironment).environment
		env.ambient_light_color = Color("b9c8ee")
		env.ambient_light_energy = 0.42
		env.glow_enabled = false
		env.adjustment_enabled = true
		env.adjustment_saturation = 1.12
		env.adjustment_contrast = 1.04


func _flat(parent: Node, r: float, pos: Vector3, col: Color, sq: float = 0.7) -> void:
	var d: MeshInstance3D = Build.cyl(parent, r, 0.02, pos, col, -1.0, 14)
	d.scale = Vector3(1, 1, sq)
	d.rotation.y = rng.randf() * TAU


func _lamp(parent: Node, pos: Vector3) -> void:
	Build.cyl(parent, 0.07, 2.6, pos, Color("4b566e"), -1.0, 8)
	Kit.box3(parent, Vector3(0.7, 0.08, 0.14), pos + Vector3(0.25, 2.6, 0), Color("4b566e"))
	Kit.box3(parent, Vector3(0.34, 0.07, 0.2), pos + Vector3(0.5, 2.54, 0), Color("fff0a8"), true)


## Parcelas vacías con vida (hierba, matas, valla y cartel legible), farolas y tapias en las fábricas.
func _dress_map(ms: MapScreen, c: Company) -> void:
	var n := Node3D.new()
	ms.world.add_child(n)
	var md: Dictionary = Catalog.data()["map"]
	var depth: float = (int(md["sea_y"]) + 30) * ms.cell_size()
	Build.slab(n, Vector3(220, 0.02, depth), Vector3(0, 0.012, (int(md["sea_y"]) - 30) * ms.cell_size() / 2.0 - ms.half()), Color("66ad4f"))
	for pl: Dictionary in c.plots():
		var r: Rect2i = c.plot_rect(pl)
		var ce: Vector3 = ms.rect_center(r)
		var wd := Vector2(r.size) * ms.cell_size()
		var taken: bool = c.buildings.any(func(b: Dictionary) -> bool: return str(b.get("plot", "")) == str(pl["id"]))
		if str(pl.get("kind", "")) in ["puerto", "tren"]:
			continue
		for x: float in [-0.5, 0.5]:
			_lamp(n, ce + Vector3(x * (wd.x + 0.5), 0, wd.y / 2.0 + 0.35))
		if taken:
			for i: int in int(wd.x / 1.3):
				Kit.m3("bush", n, ce + Vector3(-wd.x / 2.0 + 0.7 + i * 1.3, 0, -wd.y / 2.0 + 0.3), 0.62, i)
			continue
		Build.slab(n, Vector3(wd.x - 0.5, 0.05, wd.y - 0.5), ce + Vector3(0, 0.06, 0), Color("7fbf55"))
		for i: int in 9:
			_flat(n, rng.randf_range(0.5, 1.5), ce + Vector3(rng.randf_range(-0.4, 0.4) * wd.x, 0.112 + i * 0.002, rng.randf_range(-0.38, 0.38) * wd.y), Color(["6fae48", "8fcc60", "c9a96a"][i % 3]))
		for i: int in 7:
			var p: Vector3 = ce + Vector3(rng.randf_range(-0.42, 0.42) * wd.x, 0.1, rng.randf_range(-0.4, 0.4) * wd.y)
			Kit.m3("bush" if i % 3 else "tree", n, p, rng.randf_range(0.35, 0.6) if i % 3 else 0.7, i)
		for s: float in [-1.0, 1.0]:
			for i: int in int(wd.x / 1.6):
				Build.slab(n, Vector3(0.12, 0.6, 0.12), ce + Vector3(-wd.x / 2.0 + 0.5 + i * 1.6, 0.1, s * (wd.y / 2.0 - 0.35)), Color("a8713c"))
			Build.slab(n, Vector3(wd.x - 0.8, 0.09, 0.05), ce + Vector3(0, 0.45, s * (wd.y / 2.0 - 0.35)), Color("c98b4e"))
		var sg := Kit.label3(n, "SE VENDE", ce + Vector3(0, 1.9, 0), 300, Color.WHITE)
		sg.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sg.outline_modulate = Color("c0392b")
		sg.outline_size = 110
	ms.catalog_b.text = "CONSTRUIR"


## Interior: suelo de resina, letreros fuera, exterior con aparcamiento y seto, y fichas redondas.
func _dress_factory(fs: FactoryScreen) -> void:
	var r: Node3D = fs.root
	for l: Node in r.find_children("*", "Label3D", true, false):
		(l as Label3D).visible = false
	Build.slab(r, Vector3(24.0, 0.02, 18.2), Vector3(0, 0.0, -1.1), Color("8f9cb8"))
	for x: int in range(-10, 12, 4):
		for z: int in range(-9, 8, 4):
			if (x + z) % 8 == 0:
				Build.slab(r, Vector3(4.0, 0.004, 4.0), Vector3(x, 0.02, z), Color("97a4bf"))
	for s: String in FactoryScreen.ZONES:
		var z: Rect2 = FactoryScreen.ZONES[s]
		Build.slab(r, Vector3(z.size.x - 0.3, 0.03, z.size.y - 0.3), Vector3(z.get_center().x, 0.02, z.get_center().y), {"recepcion": Color("5f86c4"), "produccion": Color("e3a04a"), "empaquetado": Color("c9804a"), "expedicion": Color("5fa58c")}[s])
	# Sombra de contacto junto a las paredes
	for i: int in 5:
		var a := Color(0.05, 0.08, 0.2, 0.09)
		for w: Array in [[Vector3(24, 0.004, 0.35 * (i + 1)), Vector3(0, 0.06 + i * 0.004, -10.0 + 0.17 * (i + 1))], [Vector3(0.35 * (i + 1), 0.004, 18), Vector3(-11.8 + 0.17 * (i + 1), 0.06 + i * 0.004, -1.1)]]:
			var q := Kit.box3(r, w[0], w[1], a, true)
			(q.mesh.surface_get_material(0) as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Exterior
	Build.slab(r, Vector3(30, 0.05, 25), Vector3(0, -0.16, -0.5), Color("b9c0cd"))
	for x: float in [-15.6, 15.6]:
		for i: int in 11:
			Kit.m3("bush", r, Vector3(x, -0.05, -10.5 + i * 2.0), 1.05, i)
	for i: int in 15:
		Kit.m3("bush", r, Vector3(-14.0 + i * 2.0, -0.05, 12.4), 1.05, i)
	for i: int in 9:
		for s: float in [-1.0, 1.0]:
			Kit.m3("tree", r, Vector3(s * (19.0 + (i % 3) * 3.0), 0, -9.0 + i * 3.1), 1.5 + (i % 2) * 0.5, i)
		Kit.m3("tree", r, Vector3(-14.0 + i * 3.6, 0, 16.0 + (i % 3) * 2.5), 1.7, i)
	for i: int in 4:
		Build.slab(r, Vector3(0.1, 0.02, 2.4), Vector3(-9.0 + i * 1.7, -0.1, 10.0), Color.WHITE)
	for i: int in 3:
		Kit.m3("toy_car_" + ["red", "blue", "green"][i], r, Vector3(-8.15 + i * 1.7, -0.1, 10.0), 1.5, 0.0)
	for p: Array in [["worker_tablet", Vector3(-6.2, 0, -5.0)], ["worker_carry", Vector3(-1.6, 0, 3.6)], ["worker_work", Vector3(4.4, 0, 3.4)], ["worker_idle", Vector3(8.2, 0, -3.8)]]:
		Kit.m3(p[0], r, p[1], 1.35, 0.8)
	# Fichas redondas: icono, avance y aviso
	fs.cards.visible = false
	var defs: Array = [["recepcion", "box", 0.8, "12", Kit.ORANGE, true], ["produccion", "candy_red", 0.55, "60", Kit.ORANGE, true], ["empaquetado", "open_box", 1.0, "1", Kit.ORANGE, true], ["expedicion", "truck", 0.35, "0:34", Color("35b96b"), false]]
	for d: Array in defs:
		var z: Rect2 = FactoryScreen.ZONES[d[0]]
		var at: Vector2 = fs.sp(r.to_global(Vector3(z.get_center().x, 1.4, z.get_center().y)))
		var k := Control.new()
		k.size = Vector2(120, 120)
		k.position = at - Vector2(60, 90)
		fs.ui.add_child(k)
		k.draw.connect(func() -> void:
			k.draw_circle(Vector2(60, 64), 50.0, Color(0.05, 0.1, 0.3, 0.35))
			k.draw_circle(Vector2(60, 60), 48.0, Color.WHITE)
			k.draw_arc(Vector2(60, 60), 43.0, 0, TAU, 48, Color("dfe5f2"), 9.0, true)
			k.draw_arc(Vector2(60, 60), 43.0, -PI / 2.0, -PI / 2.0 + TAU * float(d[2]), 48, d[4], 9.0, true))
		Kit.place(k, Kit.thumb(d[1], 62), Vector2(29, 28), Vector2(62, 62))
		var bd := Kit.panel(Kit.NAVY, 14, 0, 4)
		bd.add_child(Kit.text(d[3], 19, Kit.WHITE))
		Kit.place(k, bd, Vector2(84, 4))
		if d[5]:
			var en := Kit.panel(Kit.ORANGE, 14, 4, 5, Color("b35c00"), 2)
			en.add_child(Kit.text("ENTRAR", 19, Kit.WHITE, 5, Color("8a4500")))
			Kit.place(k, en, Vector2(17, 100))


## Pestaña de pedidos a pantalla completa.
func _orders(fs: FactoryScreen, f: Dictionary, c: Company) -> void:
	var bg := ColorRect.new()
	bg.color = Color("dbe6fa")
	Kit.place(fs.ui, bg, Vector2(0, 112), Vector2(720, 1056))
	var tabs := Kit.hbox(8)
	for t: Array in [["TODOS 4", true], ["POR HACER 2", false], ["LISTOS 1", false], ["EN RUTA 1", false]]:
		tabs.add_child(Kit.button(t[0], Kit.BLUE if t[1] else Color("93a1c4"), 18, 166, 56))
	Kit.place(fs.ui, tabs, Vector2(14, 128))
	var col := Kit.vbox(12)
	var i: int = 0
	var cols: Array = ["ff8c1f", "8b5fd6", "2fa84f"]
	for o: Dictionary in f["orders"]:
		var done: bool = bool(o["packed"])
		var short: int = 0
		var p := Kit.panel(Kit.WHITE, 20, 6, 12, Color("35b96b") if done else Color("c6d2ea"), 3)
		var v := Kit.vbox(8)
		var h := Kit.hbox(12)
		var av := Kit.panel(Color(cols[i]), 34, 0, 0)
		av.custom_minimum_size = Vector2(68, 68)
		av.add_child(Kit.text(str(o["client"]).left(1), 36, Kit.WHITE, 6))
		h.add_child(av)
		var nm := Kit.vbox(0)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var t1 := Kit.text(str(o["client"]), 25, Kit.NAVY)
		t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		nm.add_child(t1)
		var kinds: Array = []
		for k: int in 8:
			if int(o["need"][k]) > 0:
				kinds.append(k)
		var t2 := Kit.text("%s · %s · fiel ★★" % [ParcelLabel.city(o), str(ParcelLabel.CARE_NAMES[ParcelLabel.care("golosinas", kinds)]).capitalize()], 18, Color("5a648c"))
		t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		nm.add_child(t2)
		h.add_child(nm)
		var pay := Kit.vbox(0)
		var mr := Kit.hbox(4)
		mr.add_child(Kit.icon("coin", 30))
		mr.add_child(Kit.text(str(c.order_value(f, o)), 27, Color("c25b00")))
		pay.add_child(mr)
		pay.add_child(Kit.text("+20 % si sale antes\nde 3:40" if not done else "sale en el camión", 14, Color("5a648c")))
		h.add_child(pay)
		v.add_child(h)
		for k: int in kinds:
			var need: int = int(o["need"][k])
			var have: int = mini(int(f["products"][k]), need)
			short += need - have
			var r := Kit.hbox(10)
			r.add_child(Kit.thumb(str(Catalog.product(k, "golosinas")["model"]), 46))
			var l := Kit.text(str(Catalog.product(k, "golosinas")["name"]), 20, Kit.NAVY)
			l.custom_minimum_size = Vector2(130, 0)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			r.add_child(l)
			var b := Bar.new(300, 22, Color("35b96b") if have >= need else Kit.ORANGE, false)
			b.value = have / float(need)
			r.add_child(b)
			r.add_child(Kit.text("%d/%d" % [have, need], 21, Color("1f8f4e") if have >= need else Kit.RED))
			v.add_child(r)
		if done:
			v.add_child(Kit.text("Empaquetado y etiquetado", 20, Color("1f8f4e")))
		else:
			v.add_child(Kit.button("FABRICAR LO QUE FALTA · %d" % short if short > 0 else "EMPAQUETAR", Kit.ORANGE if short > 0 else Kit.GREEN, 23, 640, 62))
		p.add_child(v)
		col.add_child(p)
		i += 1
	var tp := Kit.panel(Color("eaf6ff"), 20, 6, 12, Color("8fc4f0"), 3)
	var tr := Kit.hbox(12)
	tr.add_child(Kit.thumb("truck", 76))
	var tv := Kit.vbox(4)
	tv.add_child(Kit.text("Supermercado Sol · llega en 0:34", 21, Kit.NAVY))
	var tb := Bar.new(420, 20, Kit.BLUE, false)
	tb.value = 0.45
	tv.add_child(tb)
	tr.add_child(tv)
	tr.add_child(Kit.text("+88", 25, Color("c25b00")))
	tp.add_child(tr)
	col.add_child(tp)
	Kit.place(fs.ui, col, Vector2(14, 200), Vector2(692, 0))


## Minijuego: cocina con azulejo, mesa de mármol y menos suelo vacío.
func _dress_minigame(s: SpecialScreen) -> void:
	Build.slab(s, Vector3(30, 0.02, 24), Vector3(0, 0.03, 0), Color("c98f63"))
	for x: int in range(-12, 13):
		Build.slab(s, Vector3(0.04, 0.01, 24), Vector3(x * 1.2, 0.05, 0), Color("a8714a"))
	Build.slab(s, Vector3(5.9, 0.06, 5.3), Vector3(0, 0.94, 0.7), Color("e9e4ee"))
	Build.slab(s, Vector3(30, 5.5, 0.3), Vector3(0, 0, -5.2), Color("f3c6d8"))
	Build.slab(s, Vector3(30, 1.6, 0.34), Vector3(0, 0, -5.2), Color("b86a92"))
	for x: float in [-3.6, 0.0, 3.6]:
		Build.slab(s, Vector3(3.0, 0.14, 0.9), Vector3(x, 2.5, -4.7), Color("a8713c"))
		for i: int in 4:
			Kit.m3(["jar_red", "jar_blue", "jar_lemon", "jar_mint"][i], s, Vector3(x - 1.05 + i * 0.7, 2.64, -4.7), 0.85)
	for t: Array in [["p_bombon", Vector3(-2.2, 0.98, 2.3), 1.5], ["jar_red", Vector3(2.2, 0.98, 2.4), 0.9], ["jar_lemon", Vector3(1.5, 0.98, 2.7), 0.9]]:
		Kit.m3(t[0], s, t[1], t[2], 0.3)
