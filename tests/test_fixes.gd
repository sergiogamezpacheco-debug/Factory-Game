extends TestBase
## v0.28: ticket del food truck, carretilla, bordes del mapa, barcos, costes de socios, INFO con dibujo,
## explicaciones de arriba y deseos de los vecinos.

var c: Company


func _look(cell: Vector2, z: float) -> void:
	var ms := app.screen as MapScreen
	ms.cam_target = ms.cell_to_world(cell)
	ms.zoom = z
	ms._update_camera()


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.reset()
	c = Game.company
	c.coins = 1000
	c.tutorial = 99
	app = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(app)
	await wait(0.5)
	await _partners()
	await _tips_and_info()
	await _forklift()
	await _ticket()
	await _edges()
	await _boats()
	await _wishes()
	_levels_drawn()
	print("ARREGLOS: %d fallos" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _partners() -> void:
	var ms := app.screen as MapScreen
	ms.start_placing("alimentacion")
	await wait(0.3)
	await tap_named("Confirm")
	await wait(0.4)
	await shot("X1_proveedores")
	await tap_named("Pick_premium")
	await wait(0.4)
	await shot("X1_reparto")
	var cost: int = int(Catalog.item("alimentacion")["cost"])
	await tap_named("Pick_expres")
	await wait(0.4)
	var b: Dictionary = c.factories()[0]
	check(c.coins == 1000 - cost - 120 - 200, "construir con los mejores socios cobra sus altas (%d)" % c.coins)
	c.coins = 50000
	app.show_factory(int(b["uid"]))
	await wait(0.4)
	var f: Dictionary = b["factory"]
	(f["orders"] as Array).clear()
	f["orders"].append(c.new_order(f))
	f["orders"][0]["packed"] = true
	(app.screen as FactoryScreen).open_section("expedicion")
	await wait(0.4)
	check(find("ShipCost") != null, "Expedición dice lo que cobrará el reparto")
	await shot("X1_expedicion")
	var fee: int = c.ship_quote(f)
	var m0: int = c.coins
	c.ship_packed(f)
	await wait(0.3)
	check(fee > 0 and c.coins == m0 - fee, "enviar cobra el reparto (%d)" % fee)
	(app.screen as FactoryScreen).open_partners()
	await wait(0.4)
	await shot("X1_cambiar")
	Kit.close_modals(app.screen.ui)


func _tips_and_info() -> void:
	app.show_map()
	await wait(0.5)
	for n: String in ["Coins", "Gems", "LevelTag"]:
		await tap_named(n)
		await wait(0.4)
		check(find("Tip") != null, "tocar %s lo explica" % n)
		await shot("X2_ayuda_%s" % n.to_lower())
		(app.screen as Screen).ui.get_node("Tip").queue_free()
		await wait(0.2)
	var b: Dictionary = c.factories()[0]
	b["factory"]["level"] = 6
	(app.screen as MapScreen).biz.info(b)
	await wait(0.4)
	var pic := find("Picture") as TextureRect
	check(pic != null and pic.texture is CompressedTexture2D and pic.texture.resource_path.ends_with("n_alimentacion_6.png"), "INFO enseña el dibujo de la fábrica en su nivel")
	await shot("X2_info")
	Kit.close_modals(app.screen.ui)


func _forklift() -> void:
	var b: Dictionary = c.factories()[0]
	var f: Dictionary = b["factory"]
	(f["orders"] as Array).clear()
	app.show_factory(int(b["uid"]))
	await wait(0.6)
	var fs := app.screen as FactoryScreen
	var p0: Vector3 = fs.forklift.position
	await wait(1.0)
	check(fs.forklift.position == p0 and not fs.driver.visible, "sin nadie en Expedición la carretilla está aparcada")
	f["sections"]["expedicion"][0]["worker"] = Staff.candidate(c.rng)
	var straight: bool = true
	var last: Vector3 = FactoryScreen.fork_pose(0.0)[0]
	for i: int in range(1, 260):
		var ps: Array = FactoryScreen.fork_pose(i * 0.05)
		var d: Vector3 = (ps[0] as Vector3) - last
		last = ps[0]
		if d.length() > 0.001:
			straight = straight and d.normalized().dot(Vector3(sin(float(ps[1])), 0, cos(float(ps[1])))) > 0.999
	check(straight, "la carretilla avanza siempre de frente y en línea recta")
	await wait(1.8)
	check(fs.driver.visible and fs.forklift.position.distance_to(p0) > 0.3, "con empleado la conduce")
	fs.rig.target = fs.root.to_global(Vector3(4.6, 0, -4.5))
	fs.rig.zoom = 15.0
	fs.rig.apply()
	await shot("X3_carretilla")
	await wait(3.4)
	await shot("X3_carretilla_giro")


func _ticket() -> void:
	c.level = 12
	var ft: Dictionary = c.place("foodtruck", c.plot_rect(c.free_plots_for("foodtruck")[0]).position)
	ft["cafe"]["level"] = 3
	app.show_minigame(GrillShiftScreen, int(ft["uid"]))
	await wait(0.6)
	for tm: int in 3:
		if find("Start") != null:
			await tap_named("Start")
			await wait(0.4)
	var s := app.screen as GrillShiftScreen
	s.job.tickets[0]["extras"] = ["patatas"]
	for p: Dictionary in s.job.patties:
		p["out"] = true
		s.job.ready_q.append(1.0)
	s.job.extras_left = ["patatas"]
	s._build()
	await wait(0.4)
	check(find("BurgerTicket") != null, "sale el ticket")
	var ok: bool = true
	for l: String in s.job.tickets[0]["layers"]:
		var row: Node = find("BurgerTicket").find_child("Row_" + l, true, false)
		var pics: Array = row.find_children("*", "TextureRect", true, false) if row != null else []
		ok = ok and not pics.is_empty() and (pics[0] as TextureRect).texture is CompressedTexture2D
	check(ok, "cada capa del ticket con su dibujo y su nombre")
	await shot("X4_ticket")
	var first: String = s.job.want()
	await tap_named("Add_" + first)
	await wait(0.3)
	check(s.falling != null, "el ingrediente marcado sirve")
	s.falling.position.x = s.last_x
	s._drop()
	await wait(0.7)
	check(s.job.layer_i == 1, "y pasa al siguiente")
	await shot("X4_ticket_2")


func _edges() -> void:
	c.coins = 9000000
	c.unlock_all = true
	c.level = 25
	app.show_map()
	await wait(0.5)
	var ms := app.screen as MapScreen
	ms.ui.visible = false
	var env: Environment = ms.world.life.env
	env.background_color = Color(1, 0, 1)
	var n: int = 0
	for e: Array in [["no", Vector3(-999, 0, -999)], ["ne", Vector3(999, 0, -999)], ["so", Vector3(-999, 0, 999)], ["se", Vector3(999, 0, 999)]]:
		ms.rig.target = e[1]
		ms.rig.zoom = 999.0
		ms.rig.apply()
		await wait(0.3)
		await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image()
		for y: int in range(0, img.get_height(), 8):
			for x: int in range(0, img.get_width(), 8):
				var k: Color = img.get_pixel(x, y)
				n += 1 if k.r > 0.8 and k.g < 0.25 and k.b > 0.8 else 0
		await shot("X5_borde_%s" % e[0])
	check(n == 0, "no se ve el final del mapa en ninguna esquina (%d)" % n)
	ms.ui.visible = true


func _boats() -> void:
	var b: Dictionary = c.place("puerto", c.plot_rect(c.free_plots_for("puerto")[0]).position)
	var p: Dictionary = b["port"]
	p["boat"] = str(Catalog.data()["port"]["boats"][1]["id"])
	p["state"] = "viaje"
	p["level"] = 3
	p["eta"] = c.now() + 16.0
	app.show_map()
	await wait(0.6)
	var life: MapLife = (app.screen as MapScreen).world.life
	_look(Vector2(26, 43), 44.0)
	var ok: bool = life.travel_boat != null and life.travel_boat.visible
	check(ok, "el barco llega")
	var last: Vector3 = life.travel_boat.position
	var z0: float = last.z
	var moved: int = 0
	for i: int in 40:
		await get_tree().process_frame
		var d: Vector3 = life.travel_boat.position - last
		last = life.travel_boat.position
		d.y = 0.0
		if d.length() > 0.0005:
			moved += 1
			ok = ok and d.normalized().dot(-life.travel_boat.global_basis.z.normalized()) > 0.99
	check(ok and moved > 30 and absf(last.z - z0) < 0.01, "en línea recta, de proa y sin saltos (%d de 40)" % moved)
	await wait(5.0)
	(app.screen as MapScreen).rig.target = life.travel_boat.global_position + Vector3(6, 0, -6)
	(app.screen as MapScreen).rig.apply()
	await shot("X6_barco")
	var at: Array = MapLife.lap(0.0, 4.0, 40.0, 47.5, 0.9)
	for i: int in range(1, 900):
		var nx: Array = MapLife.lap(i * 0.1, 4.0, 40.0, 47.5, 0.9)
		ok = ok and ((nx[0] as Vector2) - (at[0] as Vector2)).normalized().dot(nx[1]) > 0.98
		at = nx
	check(ok, "los pesqueros van rectos y giran de proa")


func _wishes() -> void:
	var h: Dictionary = c.place("ayuntamiento", c.plot_rect(c.free_plots_for("ayuntamiento")[0]).position)
	h["hall"]["pop"] = 60.0
	app.show_map()
	await wait(0.5)
	var ms := app.screen as MapScreen
	var sd: SeasonDecor = ms.world.season
	_look(Vector2(24, -4), 34.0)
	sd._wish_t = 0.0
	for i: int in 30:
		if sd.wish.is_empty():
			await get_tree().process_frame
	check(not sd.wish.is_empty(), "alguien pide algo por su cuenta")
	await wait(0.4)
	await shot("X7_deseo")
	if not sd.wish.is_empty():
		check(sd.wish_hit(ms.rig.cam.unproject_position((sd.wish["holder"] as Node3D).global_position), ms.rig.cam) != "", "al tocarlo dice lo que quiere")
	await wait(4.5)
	check(sd.wish.is_empty() and sd._wish_t > 3.0, "se le pasa y tarda en volver")
	var need: int = 0
	for i: int in 60:
		var w: Dictionary = sd.wish_for(true)
		need += 1 if bool(w["need"]) else 0
		check_quiet(Kit.icon_texture("m_" + str(w["icon"])) != null, "falta el dibujo " + str(w["icon"]))
	check(need > 20, "los del barrio piden sobre todo lo que falta (%d de 60)" % need)
	for i: int in 4:
		check_quiet(ResourceLoader.exists("res://assets/audio/sfx_grunt%d.ogg" % (i + 1)), "falta el gruñido %d" % (i + 1))


func check_quiet(ok: bool, n: String) -> void:
	if not ok:
		check(false, n)


func _levels_drawn() -> void:
	var miss: Array = []
	for t: Dictionary in Catalog.data()["factory_types"]:
		for lv: int in range(1, 11):
			if Kit.icon_texture("n_%s_%d" % [t["id"], lv]) == null:
				miss.append("%s %d" % [t["id"], lv])
	for id: String in ["cafeteria", "panaderia", "foodtruck", "supermercado", "ropa", "ayuntamiento"]:
		for lv: int in range(1, 6):
			if Kit.icon_texture("n_%s_%d" % [id, lv]) == null:
				miss.append("%s %d" % [id, lv])
	check(miss.is_empty(), "todos los edificios tienen dibujo por nivel %s" % str(miss))
