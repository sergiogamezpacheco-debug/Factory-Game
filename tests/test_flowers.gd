extends TestBase
## Fábrica de flores: aspecto por nivel, cuidar plantas, ramos y arreglo, con toques reales.


func garden(g: GardenScreen, n: String) -> void:
	var guard: int = 0
	g.time_left = 400.0
	while not g.finished and guard < 400:
		guard += 1
		var worst: int = -1
		for i: int in g.pots.size():
			var p: Dictionary = g.job.plants[i]
			if bool(p["done"]):
				continue
			if str(p["bad"]) != "":
				if n != "" and guard > 6:
					await shot(n + "_b")
					n = ""
				await touch(g.sp(g.pots[i].position + Vector3(0, 0.5, 0)))
			elif worst < 0 or float(p["water"]) < float(g.job.plants[worst]["water"]):
				worst = i
		if worst >= 0 and float(g.job.plants[worst]["water"]) < 0.55:
			var at: Vector2 = g.sp(g.pots[worst].position + Vector3(0, 0.5, 0))
			await press(at)
			await until(func() -> bool: return float(g.job.plants[worst]["water"]) > 0.72 or str(g.job.plants[worst]["bad"]) != "", 4.0)
			if guard == 2 and n != "":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s_a.png" % [shots_dir, n])
			await release(at)
		else:
			await wait(0.15)


func bouquets(b: BouquetScreen, n: String) -> void:
	b.time_left = 300.0
	while not b.finished:
		if not await until(func() -> bool: return b.phase == "flowers" or b.finished, 5.0) or b.finished:
			break
		await wait(0.1)
		for w: Array in b.job.want.duplicate(true):
			for i: int in int(w[1]):
				await tap_named("Flower_" + str(w[0]))
		if n != "":
			await wait(0.3)
			await shot(n + "_a")
		await tap_named("Paper_%d" % b.job.paper)
		await wait(0.2)
		var c: Vector2 = b.tie_center()
		await press(c + Vector2(130, 0))
		var prev: Vector2 = c + Vector2(130, 0)
		for i: int in 60:
			if b.phase != "tie":
				break
			var q: Vector2 = c + Vector2.from_angle(0.25 * (i + 1)) * 130.0
			await move(prev, q)
			prev = q
			if i == 14 and n != "":
				await shot(n + "_b")
		await release(prev)
		if n != "":
			await wait(0.15)
			await shot(n + "_c")
		n = ""


func arrange(a: ArrangeScreen, n: String) -> void:
	a.time_left = 300.0
	while not a.finished:
		if not await until(func() -> bool: return a.phase == "cut" or a.finished, 5.0) or a.finished:
			break
		await wait(0.5)
		if n != "":
			await shot(n + "_a")
		for i: int in a.leaf_n.size():
			if bool(a.job.leaves[i]["dry"]):
				var p: Vector2 = a.sp(a.leaf_n[i].global_position)
				await swipe(p + Vector2(0, -14), p + Vector2(0, 14), 2)
		await press(find("Spray").get_global_rect().get_center())
		await until(func() -> bool: return a.job.mist >= 0.7, 6.0)
		if n != "":
			await shot(n + "_b")
		await release(find("Spray").get_global_rect().get_center())
		n = ""


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.reset()
	app = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(app)
	await wait(0.5)
	var c: Company = Game.company
	c.coins = 200000
	c.unlock_all = true
	c.level = 12
	c.tutorial = 99
	var b: Dictionary = c.place("floristeria", c.plot_rect(c.free_plots_for("floristeria")[0]).position, 0, "viveros", "expres")
	check(not b.is_empty(), "construye la fábrica de flores")
	var f: Dictionary = b["factory"]
	for lv: int in [1, 2, 3, 4, 6, 7, 9, 10]:
		f["level"] = lv
		app.show_map()
		await wait(3.2 if lv == 1 else 0.7)
		var ms: MapScreen = app.screen
		ms.cam_target = ms.rect_center(c.brect(b))
		ms.zoom = 18.0
		ms._update_camera()
		await shot("F0_mapa_nv%02d" % lv)
	app.lab_type = "floristeria"
	app.show_lab()
	await wait(0.6)
	await shot("F1_minijuegos")
	await tap_named("Lab_garden")
	await wait(1.0)
	var g: GardenScreen = app.screen
	await garden(g, "F2_huerto")
	await wait(1.4)
	check(g.finished and g.job.good == 6, "florecen las 6 (%d)" % g.job.good)
	await shot("F2_huerto_fin")
	app.show_lab()
	await wait(0.6)
	await tap_named("Lab_arrange")
	await wait(1.0)
	var a: ArrangeScreen = app.screen
	await arrange(a, "F3_arreglo")
	await wait(1.4)
	check(a.finished and a.job.good == a.job.rounds, "arregla todas (%d de %d)" % [a.job.good, a.job.rounds])
	f["level"] = 4
	# Al pasar por el nivel 10, los robots pueden haber dejado algo hecho
	(f["products"] as Array).fill(0)
	(f["finished"] as Array).fill(0)
	f["stock"] = 30
	f["order_timer"] = -9999.0
	f["orders"] = [{"client": "Boda de Marta y Luis", "need": [0, 0, 0, 0, 0, 0, 6, 2], "unit_price": 20.0, "xp": 10, "packed": false, "event": "Boda"}]
	app.show_factory(int(b["uid"]))
	await wait(1.2)
	await shot("F4_interior")
	(app.screen as FactoryScreen).play_section("produccion")
	await wait(1.0)
	check(app.screen is BouquetScreen and (app.screen as BouquetScreen).job.id == "ramo_novia", "falta ramo de novia: abre los ramos")
	var bq: BouquetScreen = app.screen
	await bouquets(bq, "F5_ramo")
	await wait(1.4)
	check(int(f["products"][6]) == 8 and int(f["stock"]) == 22, "ramos de novia al almacén (%d)" % int(f["products"][6]))
	await shot("F5_ramo_fin")
	app.show_factory(int(b["uid"]))
	await wait(0.6)
	(app.screen as FactoryScreen).play_section("produccion", 1)
	await wait(1.0)
	check(app.screen is GardenScreen and (app.screen as GardenScreen).pot_kind.all(func(k: int) -> bool: return k == 1), "elegir tulipanes abre el cultivo de tulipanes")
	await garden(app.screen, "")
	await wait(1.4)
	check(int(f["products"][1]) >= 15, "tulipanes al almacén (%d)" % int(f["products"][1]))
	for s: Script in [ReceptionScreen, PackingScreen]:
		f["incoming"] = 20
		app.show_minigame(s, int(b["uid"]))
		await wait(1.0)
		await shot("F6_%s" % ("recepcion" if s == ReceptionScreen else "empaquetado"))
	app.show_orders()
	await wait(0.6)
	await shot("F7_pedidos")
	print("FLORES: %d fallos" % failures)
	get_tree().quit(1 if failures > 0 else 0)
