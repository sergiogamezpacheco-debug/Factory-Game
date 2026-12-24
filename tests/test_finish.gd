extends TestBase
## Puesto ACABADO jugado con el dedo en las tres actividades, desde la fábrica y en práctica.


func _rub_piece(fs: FinishScreen, shot_name: String = "") -> void:
	var guard: int = 0
	while fs.phase != "rub" and guard < 60:
		guard += 1
		await wait(0.1)
	var i0: int = fs.job.index
	if not fs.smooth():
		await tap_named("Tool%d" % fs.job.want)
	var px := func(p: Vector2) -> Vector2:
		return fs.sp(FinishScreen.AT + Vector3(p.x * FinishScreen.K, FinishScreen.TOP, p.y * FinishScreen.K))
	if fs.smooth():
		guard = 0
		while fs.job.index == i0 and fs.phase == "rub" and not fs.job.bubbles.is_empty() and guard < 40:
			guard += 1
			var b: Vector2 = fs.job.bubbles[0]["p"] + FinishScreen.LABEL_AT
			var dx: float = 0.32 if fs.job.bubbles[0]["p"].x >= 0.0 else -0.32
			await swipe(px.call(b), px.call(b + Vector2(dx, 0)), 10)
			if guard == 2 and shot_name != "":
				await shot(shot_name)
	else:
		var y: float = -0.42
		var dir: float = 1.0
		while fs.job.index == i0 and fs.phase == "rub" and y < 0.46:
			await swipe(px.call(Vector2(-0.3 * dir, y)), px.call(Vector2(0.3 * dir, y)), 6)
			if y > -0.05 and y < 0.05 and shot_name != "":
				await press(px.call(Vector2(0.05, y)))
				await shot(shot_name)
				await release(px.call(Vector2(0.05, y)))
			y += 0.11
			dir = -dir
	if fs.job.index == i0 and fs.phase == "rub":
		await tap_named("Done")
	await wait(0.2)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.reset()
	app = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(app)
	await wait(0.5)
	var c: Company = Game.company
	c.coins = 90000
	c.unlock_all = true
	c.level = 12
	c.tutorial = 99
	var n: int = 0
	for t: String in ["golosinas", "jugueteria", "alimentacion"]:
		var b: Dictionary = c.place(t, c.plot_rect(c.free_plots_for(t)[0]).position, 0, "", "expres")
		var f: Dictionary = b["factory"]
		app.show_factory(int(b["uid"]))
		await wait(0.6)
		if n == 0:
			await shot("C0_acabado_cerrado")
			(app.screen as FactoryScreen).open_section("acabado")
			await wait(0.3)
			check(find("Play") == null and find("Block") != null, "cerrado antes del nivel 3")
		f["level"] = 3 + n
		f["orders"] = [{"client": "Kiosco Pepe", "need": [0, 6, 0, 3, 0, 0, 0, 0], "unit_price": 8.0, "xp": 20, "packed": false}]
		f["order_timer"] = -9999.0
		f["products"] = [0, 6, 0, 3, 2 + n, 0, 0, 0]
		f["finished"] = [0, 0, 0, 0, 0, 0, 0, 0]
		app.show_factory(int(b["uid"]))
		await wait(0.6)
		await shot("C1_fabrica_" + t)
		await tap_named("Card_acabado")
		await wait(0.4)
		await shot("C2_ventana_" + t)
		await tap_named("Play")
		await wait(0.6)
		check(app.screen is FinishScreen, "%s: ENTRAR abre el puesto de Acabado" % t)
		var fs: FinishScreen = app.screen
		fs.time_left = 600.0
		check(fs.plan.size() == 4, "%s: 4 piezas (%s)" % [t, str(fs.plan)])
		for i: int in 4:
			await _rub_piece(fs, "C3_%s_%d" % [t, i])
		await wait(2.0)
		check(fs.finished and fs.job.good == 4, "%s: 4 piezas acabadas (%s)" % [t, str(fs.job.log)])
		await shot("C4_fin_" + t)
		check(int(f["finished"][1]) == 6 and int(f["finished"][3]) == 3, "%s: unidades con acabado (%s)" % [t, str(f["finished"])])
		check(c.pack_order(f, 0) and c.finish_extra(f, f["orders"][0]) > 0, "%s: el pedido cobra el extra" % t)
		app.show_factory(int(b["uid"]), "orders")
		await wait(0.7)
		check(find("Finished") != null, "%s: el pedido enseña el extra" % t)
		await shot("C5_pedidos_" + t)
		n += 1
	# Formas de los productos de nivel 2 y 4, en práctica
	for t: String in ["golosinas", "jugueteria", "alimentacion"]:
		app.lab_type = t
		app.show_lab()
		await wait(0.3)
		check(find("Lab_finish") != null, "%s: Acabado está en MINIJUEGOS" % t)
		for k: int in [2, 4, 5, 6, 7]:
			app.show_minigame(FinishScreen, -1, k)
			await wait(0.9)
			await shot("C6_%s_%d" % [t, k])
	print("ACABADO: %d fallos" % failures)
	get_tree().quit(1 if failures > 0 else 0)
