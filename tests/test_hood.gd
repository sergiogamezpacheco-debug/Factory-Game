extends TestBase
## v0.26: barrio con ayuntamiento, casas que crecen, supermercado, tienda de ropa y central solar.

var c: Company


func _build(id: String) -> Dictionary:
	var ms := app.screen as MapScreen
	ms.start_placing(id)
	await wait(0.3)
	await tap_named("Confirm")
	await wait(0.3)
	for b: Dictionary in c.buildings:
		if str(b["kind"]) == id:
			return b
	return {}


func _look(cell: Vector2, z: float) -> void:
	var ms := app.screen as MapScreen
	ms.cam_target = ms.cell_to_world(cell)
	ms.zoom = z
	ms._update_camera()


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.reset()
	c = Game.company
	c.coins = 300000
	c.level = 12
	c.tutorial = 99
	app = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(app)
	await wait(0.5)
	_look(Vector2(24, -8), 58.0)
	await wait(0.4)
	await shot("H1_barrio_vacio")
	var hall: Dictionary = await _build("ayuntamiento")
	check(hall.has("hall") and str(hall["plot"]) == "AYTO", "ayuntamiento construido tocando")
	var sm: Dictionary = await _build("supermercado")
	var ro: Dictionary = await _build("ropa")
	check(str(sm.get("plot", "")).begins_with("B") and str(ro.get("plot", "")).begins_with("B"), "tiendas en el barrio")
	check(not (await _build("solar")).is_empty(), "central solar en el barrio")
	await wait(2.5)
	for lv: int in [1, 3, 5]:
		hall["hall"]["level"] = lv
		hall["hall"]["pop"] = Hood.capacity(hall["hall"]) * 0.95
		for b: Dictionary in [sm, ro]:
			b["cafe"]["level"] = lv
		app.show_map()
		await wait(0.4)
		_look(Vector2(24, -8), 58.0)
		await wait(0.3)
		await shot("H2_barrio_%d" % lv)
		_look(Vector2(13, -7), 30.0)
		await wait(0.2)
		await shot("H3_calle_%d" % lv)
	# Tocar una casa abre el ayuntamiento
	hall["hall"]["level"] = 1
	hall["hall"]["pop"] = 60.0
	app.show_map()
	await wait(0.4)
	_look(Vector2(20, -12), 30.0)
	await wait(0.2)
	await touch((app.screen as MapScreen).sp((app.screen as MapScreen).cell_to_world(Vector2(20, -11))))
	await wait(0.5)
	check(find("Info") != null and find("UpgradeSheet") != null and find("Enter") == null, "tocar una casa abre el ayuntamiento: INFO y MEJORAR")
	await shot("H4_ayuntamiento")
	await tap_named("Info")
	await wait(0.4)
	await shot("H4_info")
	await tap_named("InfoBack")
	await wait(0.4)
	await tap_named("UpgradeSheet")
	await tap_named("DoUpgrade")
	check(int(hall["hall"]["level"]) == 2, "ayuntamiento a nivel 2")
	hall["hall"]["since"] = c.now() - 400000.0
	app.screen.biz.payroll()
	await wait(0.3)
	await shot("H4_pagos")
	# Turnos jugados con toques
	for b: Dictionary in [sm, ro]:
		b["cafe"]["queue"] = 9.0
		b["cafe"]["level"] = 5
	app.show_cafe(int(sm["uid"]))
	await wait(0.4)
	await shot("H5_super")
	var m0: int = c.coins
	await tap_named("Play")
	await _stock()
	check(c.coins > m0 and c.stat_value("market_served") == 9, "el turno del súper se cobra")
	await tap_named("Back")
	app.show_cafe(int(ro["uid"]))
	await wait(0.4)
	await shot("H5_ropa")
	m0 = c.coins
	await tap_named("Play")
	await _dress()
	check(c.coins > m0 and c.stat_value("fashion_served") == 5, "el turno de la tienda de ropa se cobra")
	await tap_named("Back")
	check(app.screen is CafeScreen, "vuelve a la tienda")
	await tap_named("HireBarista")
	check((ro["cafe"]["staff"] as Array).size() == 1, "dependiente contratado")
	print("BARRIO: %d fallos" % failures)
	get_tree().quit(0 if failures == 0 else 1)


func _stock() -> void:
	var s := app.screen as StockShiftScreen
	check(s != null and s.job.batches() == 3, "tres carros y nueve clientes")
	if s == null:
		return
	s.time_left = 400.0
	var first: bool = true
	while not s.finished:
		if not await until(func() -> bool: return s.finished or s.phase in ["stock", "till"], 6.0) or s.finished:
			break
		if s.phase == "stock":
			if first:
				await wait(0.2)
				await shot("H6_estantes")
			for i: int in s.job.cart.size():
				var e: Dictionary = s.job.cart[i]
				var to: Vector2 = StockShiftScreen.BIN.get_center() if bool(e["old"]) else s.shelf_rect(s.job.menu.find(str(e["id"]))).get_center()
				var from: Vector2 = s.items[i].position + s.items[i].size / 2.0
				await press(from)
				await move(from, to)
				await release(to)
				await wait(0.05)
			check(s.job.bad == 0 and s.job.stocked(), "carro %d bien colocado" % (s.job.batch + 1))
			await until(func() -> bool: return s.phase == "till", 4.0)
		else:
			await wait(0.15)
			var left: int = s.job.change()
			for v: int in [10, 5, 2, 1]:
				while left >= v:
					await tap_named("Coin%d" % v)
					left -= v
			if first:
				await shot("H6_caja")
				first = false
			await tap_named("Give")
	check(s.finished and s.job.quality() > 0.95, "turno del súper perfecto (%d %%)" % int(s.job.quality() * 100.0))
	await wait(1.0)
	await shot("H6_resultado")


func _dress() -> void:
	var s := app.screen as DressShiftScreen
	check(s != null, "turno de la tienda de ropa")
	if s == null:
		return
	s.time_left = 400.0
	await wait(0.3)
	await shot("H7_foto")
	while not s.finished:
		if s.phase == "photo":
			s.show_t = minf(s.show_t, 0.1)
		if not await until(func() -> bool: return s.finished or s.phase == "dress", 6.0) or s.finished:
			break
		await wait(0.1)
		if s.job.client == 0:
			await shot("H7_vestir")
		for r: String in DressJob.ROWS:
			while s.job.look()[r] != s.job.target[r]:
				await tap_named("Next_" + r)
		await tap_named("Ready")
		await until(func() -> bool: return s.phase != "dress", 2.0)
	check(s.finished and s.job.quality() > 0.95, "conjuntos idénticos (%d %%)" % int(s.job.quality() * 100.0))
	await wait(1.0)
	await shot("H7_resultado")
