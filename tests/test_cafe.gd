extends TestBase
## Cafetería (construir, turno con las cinco preparaciones, camarero, mejora) y pestaña de pedidos.


func _hold(cs: CafeShiftScreen, n: String, target: float) -> void:
	var c: Control = find(n)
	if c == null:
		check(false, "no encuentro " + n)
		return
	var p: Vector2 = c.get_global_rect().get_center()
	await press(p)
	await until(func() -> bool: return cs.value >= target - 0.015 or cs.pouring < 0, 12.0)
	await release(p)


var _shots: Dictionary = {}


func _once(n: String) -> void:
	if not _shots.has(n):
		_shots[n] = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots_dir, n])


func _touch_b(n: String) -> void:
	var c: Control = find(n)
	if c != null:
		await touch(c.get_global_rect().get_center())


## Prepara bien lo que tenga en la barra.
func _serve(cs: CafeShiftScreen) -> void:
	if not await until(func() -> bool: return cs.phase not in ["", "out"] or cs.finished, 8.0) or cs.finished:
		return
	await wait(0.15)
	var o: Dictionary = cs.order
	match str(o["id"]):
		"donut":
			await _once("D2_rosquilla")
			await _touch_b("Glaze%d" % int(o["glaze"]))
			await _touch_b("Top%d" % int(o["top"]))
			var c := func(a: float) -> Vector2:
				return cs.sp(CafeShiftScreen.AT + Vector3(cos(a) * 0.27, 0.28, sin(a) * 0.27) * 1.35 * CafeShiftScreen.SCALE)
			for i: int in 8:
				if cs.phase == "rub":
					await swipe(c.call(i * TAU / 8.0), c.call((i + 1.2) * TAU / 8.0), 5)
				if i == 4:
					await _once("D2_rosquilla_topping")
		"coffee":
			for s: Array in CafeShift.coffee_steps(int(o["kind"])):
				await _hold(cs, "Pour%d" % ["CAFÉ", "LECHE", "ESPUMA"].find(s[0]), float(s[1]))
			await _once("D3_cafe")
		"drink":
			for i: int in int(o["ice"]):
				await _touch_b("Ice")
			if bool(o["lemon"]):
				await _touch_b("Lemon")
			await _hold(cs, "Pour%d" % int(o["drink"]), 0.85)
			await _once("D4_bebida")
		"shake":
			await _touch_b("Fruit%d" % int(o["a"]))
			await _touch_b("Fruit%d" % int(o["b"]))
			await _hold(cs, "Blend", 0.78)
			await _once("D5_batido")
			await _touch_b("Cream%d" % (1 if bool(o["cream"]) else 0))
			await _once("D5_batido_nata")
		"slush":
			await _hold(cs, "Pour%d" % int(o["a"]), 0.5)
			await _once("D6_granizado")
			await _hold(cs, "Pour%d" % int(o["b"]), 1.1)
	await wait(0.1)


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
	var b: Dictionary = c.place("cafeteria", c.plot_rect(c.free_plots_for("cafeteria")[0]).position, 0)
	check(not b.is_empty() and b.has("cafe"), "cafetería en una parcela pequeña (%s)" % str(b.get("plot", "")))
	check(c.free_plots_for("cafeteria").all(func(p: Dictionary) -> bool: return c.placement("cafeteria", c.plot_rect(p).position) == "una_cafeteria"), "solo una cafetería")
	var k: Dictionary = b["cafe"]
	k["queue"] = 9.0
	var uid: int = int(b["uid"])
	for lv: int in [1, 3, 5]:
		k["level"] = lv
		app.show_map()
		await wait(3.5 if lv == 1 else 0.8)
		var ms: MapScreen = app.screen
		ms.cam_target = ms.rect_center(c.brect(b))
		ms.zoom = 18.0
		ms._update_camera()
		await shot("D0_mapa_nv%d" % lv)
	k["level"] = 1
	var ms2: MapScreen = app.screen
	ms2._open_building(b)
	await wait(0.4)
	await shot("D0_ficha")
	await tap_named("Enter")
	await wait(0.8)
	check(app.screen is CafeScreen, "ENTRAR abre la cafetería")
	await shot("D1_interior_nv1")
	var before: int = c.coins
	await tap_named("HireBarista")
	check((k["staff"] as Array).size() == 1 and c.coins < before, "contrata un camarero")
	await wait(0.4)
	await tap_named("UpgradeCafe")
	await wait(0.6)
	check(int(k["level"]) == 2, "mejora a nivel 2")
	k["staff"] = []
	k["level"] = 5
	k["queue"] = 12.0
	app.show_cafe(uid)
	await wait(0.6)
	await shot("D1_interior_nv5")
	await tap_named("Play")
	await wait(1.2)
	var cs: CafeShiftScreen = app.screen
	check(cs.shift.total == 9, "turno de 9 clientes")
	cs.time_left = 900.0
	cs.shift.patience = 400.0
	for s: Dictionary in cs.shift.slots:
		if not s.is_empty():
			s["patience"] = 400.0
			s["max"] = 400.0
	# Los clientes que faltan por llegar piden de todo
	var guard: int = 0
	while not cs.finished and guard < 40:
		guard += 1
		await _serve(cs)
	await wait(1.6)
	check(cs.finished and cs.shift.served == 9 and cs.shift.lost == 0, "sirve a los 9 (%d, se van %d)" % [cs.shift.served, cs.shift.lost])
	check(cs.shift.quality() > 0.85, "bien preparado (%.2f)" % cs.shift.quality())
	await shot("D7_fin_turno")
	check(int(k["earned"]) > 0 and float(k["rating"]) > 3.0, "cobra %d y sube la valoración (%.1f)" % [int(k["earned"]), float(k["rating"])])
	await tap_named("Back")
	await wait(0.6)
	check(app.screen is CafeScreen, "vuelve a la cafetería")
	# Práctica: comandas de cada tipo y cliente que se cansa
	app.lab_type = "puerto"
	app.show_lab()
	await wait(0.6)
	check(find("Lab_cafe") != null, "está en MINIJUEGOS")
	await tap_named("Lab_cafe")
	await wait(1.6)
	cs = app.screen
	for id: String in ["donut", "coffee", "drink", "shake", "slush"]:
		if not await until(func() -> bool: return cs.phase not in ["", "out"], 6.0):
			break
		var it: Dictionary = cs.shift.random_item(id)
		it["done"] = false
		it["q"] = 0.0
		cs.shift.slots[cs.slot]["items"][cs.item_i] = it
		cs._ticket(cs.slot)
		cs._start(cs.slot, cs.item_i)
		await _serve(cs)
		check(cs.q >= 0.6, "%s bien hecho (%.2f)" % [id, cs.q])
		await wait(1.0)
	await until(func() -> bool: return cs.slot >= 0, 6.0)
	cs.shift.slots[cs.slot]["patience"] = 0.1
	await wait(0.5)
	check(cs.shift.lost == 1, "un cliente se cansa y se va")
	await shot("D8_se_va")
	# Pedidos de dos fábricas
	var uids: Array[int] = []
	for t: String in ["alimentacion", "golosinas"]:
		var fb: Dictionary = c.place(t, c.plot_rect(c.free_plots_for(t)[0]).position, 0, "", "expres")
		uids.append(int(fb["uid"]))
		var f: Dictionary = fb["factory"]
		f["order_timer"] = -9999.0
		f["stock"] = 40
		f["products"] = [6, 2, 0, 0, 0, 0, 0, 0]
		f["orders"] = [{"client": "Kiosco Pepe", "need": [4, 2, 0, 0, 0, 0, 0, 0], "unit_price": 8.0, "xp": 20, "packed": false, "rush": c.now() + 200.0},
				{"client": "Supermercado Sol", "need": [8, 0, 5, 3, 0, 0, 0, 0], "unit_price": 9.0, "xp": 20, "packed": false}]
	var f1: Dictionary = c.factory_by_uid(uids[0])["factory"]
	app.show_map()
	await wait(0.6)
	check(find("Badge2").visible and c.orders_to_do() == 2, "número rojo en PEDIDOS (%d)" % c.orders_to_do())
	app.show_map()
	await tap_named("Nav2")
	await wait(0.8)
	check(app.screen is OrdersScreen, "abre PEDIDOS con todas las fábricas")
	await shot("E1_pedidos")
	await tap_named("Reject")
	await wait(0.3)
	await shot("E2_rechazar")
	await tap_named("DoReject")
	await wait(0.5)
	check((f1["orders"] as Array).size() == 1 and str(f1["orders"][0]["client"]) == "Supermercado Sol", "rechaza el pedido")
	await tap_named("Step_fabricar")
	await wait(0.8)
	check(app.screen is MinigameScreen, "FABRICAR LO QUE FALTA abre Producción")
	f1["orders"] = [{"client": "Kiosco Pepe", "need": [4, 2, 0, 0, 0, 0, 0, 0], "unit_price": 8.0, "xp": 20, "packed": false}]
	c.pack_order(f1, 0)
	app.show_orders()
	await wait(0.6)
	await tap_named("Filter_listos")
	await wait(0.5)
	check(find("Step_listo") != null, "los preparados piden CARGAR CAMIÓN")
	await shot("E3_listos")
	c.ship_packed(f1)
	await tap_named("Filter_ruta")
	await wait(0.6)
	check(find("Truck") != null, "camión en ruta")
	await shot("E4_ruta")
	c.away = {"secs": 11400.0, "coins": 1840, "products_made": 96, "orders_shipped": 7, "cafe_served": 31, "recycled": 12}
	app.show_map()
	await wait(0.8)
	check(find("WelcomeOk") != null, "resumen al volver")
	await shot("E5_mientras")
	print("CAFE: %d fallos" % failures)
	get_tree().quit(1 if failures > 0 else 0)
