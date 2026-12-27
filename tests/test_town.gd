extends TestBase
## v0.22: portada, misiones de los personajes, obras y estreno, «Mi empresa», pase, panadería y food truck.

var c: Company


func _go(uid: int, z: float) -> void:
	var ms := app.screen as MapScreen
	ms.cam_target = ms.rect_center(c.brect(c.factory_by_uid(uid)))
	ms.zoom = z
	ms._update_camera()


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.reset()
	c = Game.company
	c.coins = 90000
	c.gems = 60
	c.level = 14
	c.unlock_all = true
	c.tutorial = 99
	OS.set_environment("SF_SPLASH", "1")
	app = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(app)
	# Portada
	check(not app.screen.ui.visible, "la portada tapa la interfaz")
	var find_play := func() -> Button: return app.screen.find_child("PlayGame", true, false) as Button
	check(await until(func() -> bool: return find_play.call() != null and (find_play.call() as Button).visible, 40.0), "carga y aparece JUGAR")
	await wait(0.6)
	await shot("T1_portada")
	await touch((find_play.call() as Button).get_global_rect().get_center())
	check(await until(func() -> bool: return app.screen.ui.visible, 4.0), "JUGAR abre el mapa")
	OS.set_environment("SF_SPLASH", "")
	# Construir
	var u: Dictionary = {}
	for t: String in ["golosinas", "panaderia", "foodtruck", "cafeteria"]:
		var fp: Array = c.free_plots_for(t)
		check(not fp.is_empty(), "hay parcela para " + t)
		u[t] = int(c.place(t, c.plot_rect(fp[0]).position, 0, "", "expres")["uid"])
	# Misión de Carmen
	app.show_map()
	await wait(0.4)
	await tap_named("Goals")
	await tap_named("Story")
	await wait(1.4)
	await shot("T2_mision")
	await tap_named("StoryGo")
	check(Story.accepted(c) and app.screen.ui.find_child("Dialog", true, false) == null, "misión aceptada")
	c.stat("orders_shipped", 3)
	await wait(1.2)
	var m0: int = c.coins
	await tap_named("Goals")
	await tap_named("Story")
	await wait(0.4)
	await shot("T2_mision_hecha")
	await tap_named("StoryGo")
	check(c.coins >= m0 + 100 and str(Story.current(c)["who"]) == "noa", "Carmen paga y ahora habla Noa")
	# Solo salen solos fuera de las pruebas
	OS.set_environment("SF_STORY", "1")
	TownDesk._shown = -1
	app.show_map()
	await wait(0.6)
	check(find("StoryGo") != null, "la misión nueva se presenta sola")
	await tap_named("StoryLater")
	OS.set_environment("SF_STORY", "")
	# Obra y estreno
	var b: Dictionary = c.factory_by_uid(int(u["golosinas"]))
	b["factory"]["build_until"] = c.now() + 200.0
	app.show_map()
	await wait(0.4)
	var life: MapLife = (app.screen as MapScreen).world.life
	var sign_l: Label3D = life.icons[int(u["golosinas"])]["label"]
	check(sign_l != null and sign_l.fixed_size and sign_l.text != "", "cartel de obra legible a cualquier distancia (%s)" % sign_l.text)
	# La gente anda de verdad: piernas en movimiento y a escala de los edificios
	var w0: Dictionary = (app.screen as MapScreen).world.season.walkers[0]
	w0["wait"] = 0.0
	w0["t"] = 0.4
	await wait(0.6)
	var body: Node3D = (w0["node"] as Node3D).get_child(0)
	check(body.scale.x < 0.6 and (body.get_node("Gait") as Gait)._walk > 0.5, "los peatones andan y miden menos que una puerta")
	(app.screen as MapScreen)._open_building(b)
	await wait(0.8)
	await shot("T3_obras")
	await tap_named("FinishNow")
	check(int(b["factory"]["level"]) == 2, "terminar ya con gemas")
	await wait(1.0)
	await shot("T3_estreno")
	await tap_named("PremiereEnter")
	check(app.screen is FactoryScreen and c.premieres.is_empty(), "entrar a ver el estreno")
	# Mi empresa
	app.show_map()
	await tap_named("Profile")
	check(app.screen is CompanyScreen, "panel Mi empresa")
	await shot("T4_empresa")
	await tap_named("Go_%d" % int(u["golosinas"]))
	check(find("Sec_empaquetado") != null, "detalle de la fábrica con sus puestos")
	await shot("T4_empresa_fabrica")
	await tap_named("FixHire")
	check(app.screen is FactoryScreen, "CONTRATAR lleva al puesto que frena")
	# Pase
	if not Pass.season(c.now()).is_empty():
		c.season_pass = {"key": Pass.key(c.now()), "pts": 510, "claimed": 4}
		app.show_map()
		await tap_named("Goals")
		await tap_named("Pass")
		await wait(0.3)
		await shot("T5_pase")
		await tap_named("ClaimStep5")
		check(c.decor.size() == 1, "premio recogido: adorno en la plaza")
	app.show_people()
	await shot("T5_gente")
	# Panadería
	for t: String in ["panaderia", "foodtruck"]:
		c.factory_by_uid(int(u[t]))["cafe"]["queue"] = 6.0
		c.factory_by_uid(int(u[t]))["cafe"]["level"] = 4
		app.show_map()
		await wait(0.3)
		_go(int(u[t]), 17.0)
		await shot("T6_mapa_" + t)
		app.show_cafe(int(u[t]))
		await wait(0.3)
		await shot("T6_" + t)
	app.show_cafe(int(u["panaderia"]))
	await tap_named("Play")
	await _bakery()
	await tap_named("Back")
	check(app.screen is CafeScreen, "vuelve a la panadería")
	app.show_cafe(int(u["foodtruck"]))
	await tap_named("Play")
	await _grill()
	await tap_named("Back")
	await tap_named("HireBarista")
	check((c.factory_by_uid(int(u["foodtruck"]))["cafe"]["staff"] as Array).size() == 1, "cocinero contratado")
	print("PUEBLO: %d fallos" % failures)
	get_tree().quit(0 if failures == 0 else 1)


func _bakery() -> void:
	var s := app.screen as BakeryShiftScreen
	check(s != null and s.job.batches() == 2, "turno de panadería con dos masas")
	if s == null:
		return
	var n: int = 0
	while not s.finished and n < 40:
		n += 1
		if not await until(func() -> bool: return s.finished or (s.phase == "fold" and not s._done_fold) or s.phase == "bake", 5.0) or s.finished:
			break
		if s.phase == "fold":
			await until(func() -> bool: return s.beat_t < 0.12, 3.0)
			if n == 2:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/T7_amasar.png" % shots_dir)
				await until(func() -> bool: return s._done_fold, 2.0)
				continue
			var p := Vector2(360, 700)
			await swipe(p, p + BakeryShiftScreen.DIRS[s.dir_i] * 160.0, 3)
			continue
		var shot_done: bool = n > 8
		while s.phase == "bake" and not s.finished:
			for i: int in s.job.oven.size():
				if not bool(s.job.oven[i]["out"]) and float(s.job.oven[i]["t"]) > 0.64:
					if not shot_done:
						shot_done = true
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png("%s/T7_horno.png" % shots_dir)
					var l := s.bars[i].get_child(0) as Control
					await touch(l.get_global_rect().get_center() + Vector2(0, 20))
			await frames(1)
	check(await until(func() -> bool: return find("Back") != null, 5.0), "fin del turno")
	await wait(0.5)
	await shot("T7_fin")
	check(s.job.served.size() == 6 and s.job.quality() > 0.7, "seis clientes servidos (calidad %.2f)" % s.job.quality())


func _grill() -> void:
	var s := app.screen as GrillShiftScreen
	check(s != null and s.job.tickets.size() == 6, "turno de food truck con seis comandas")
	if s == null:
		return
	var shots: Dictionary = {}
	var guard: int = 0
	# Con pocos fotogramas por segundo el dedo automático llega tarde: todo más despacio
	s.swing_v = 0.3
	s.time_left = 600.0
	var slow: int = -1
	while not s.finished and guard < 20000:
		guard += 1
		await frames(1)
		if s.phase == "grill":
			if slow != s.job.round_i:
				slow = s.job.round_i
				for p: Dictionary in s.job.patties:
					p["v"] = float(p["v"]) * 0.4
			for i: int in s.job.patties.size():
				if s.phase == "grill" and not bool(s.job.patties[i]["out"]) and float(s.job.patties[i]["t"]) > 0.66:
					if not shots.has("a"):
						shots["a"] = true
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png("%s/T8_plancha.png" % shots_dir)
					await touch(s.sp(s.meats[i].get_meta("at")))
		elif s.phase == "build" and s.falling == null:
			var id: String = s.job.want()
			if id == "":
				id = str(s.job.extras_left[0])
			if id == "bun_top" and not shots.has("b") and s.job.ticket_i > 0:
				shots["b"] = true
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/T8_montar.png" % shots_dir)
			var bt: Control = find("Add_" + id)
			if bt != null:
				await touch(bt.get_global_rect().get_center())
		elif s.phase == "build":
			if absf(s.falling.position.x - s.last_x) < 0.3:
				_ev(true, Vector2(420, 620))
				_ev(false, Vector2(420, 620))
				await frames(2)
	check(await until(func() -> bool: return find("Back") != null, 5.0), "fin del turno")
	await wait(0.5)
	await shot("T8_fin")
	check(s.job.qualities.size() == 6 and s.job.quality() > 0.5, "seis comandas servidas (calidad %.2f)" % s.job.quality())
