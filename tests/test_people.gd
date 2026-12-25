extends TestBase
## Temporadas reales, evento corto, trabajadores, reputación, récords, reto del día y opciones.


func _go(c: Company, date: String) -> void:
	c.time_offset += float(Time.get_unix_time_from_datetime_string(date + "T12:00:00")) - c.now()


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
	_go(c, "2026-12-20")
	var uids: Dictionary = {}
	for t: String in ["alimentacion", "golosinas", "floristeria", "jugueteria", "cafeteria"]:
		var b: Dictionary = c.place(t, c.plot_rect(c.free_plots_for(t)[0]).position, 0, "", "expres")
		uids[t] = int(b["uid"])
	c.last_built = -1
	for e: Array in [["2026-12-20", "navidad"], ["2026-10-28", "halloween"], ["2027-02-10", "valentin"], ["2027-04-20", "primavera"], ["2027-07-10", "verano"], ["2027-11-10", "otono"]]:
		_go(c, str(e[0]))
		app.show_map()
		await wait(1.0)
		var ms: MapScreen = app.screen
		check(ms.world.season.look == str(e[1]), "el %s es %s" % [e[0], e[1]])
		check(ms.world.season.walkers.size() >= 6, "gente paseando (%d)" % ms.world.season.walkers.size())
		ms.cam_target = ms.world.rect_center(Rect2i(16, 9, 8, 10))
		ms.zoom = 34.0
		ms._update_camera()
		await wait(0.4)
		await shot("G0_%s" % e[1])
	# Evento de Navidad
	c.time_offset += 0.0
	_go(c, "2027-12-20")
	app.show_map()
	await wait(0.8)
	await tap_named("Event")
	await wait(0.5)
	await shot("G1_evento")
	await tap_named("EventStart")
	await wait(0.4)
	check(str(Events.active(c).get("id", "")) == "navidad", "empieza el Taller de Navidad")
	c.stat("orders_jugueteria", 2)
	await wait(1.2)
	await shot("G1_evento_en_marcha")
	c.stat("orders_jugueteria", 3)
	await wait(0.5)
	check(bool(c.event["paid"]), "evento superado y pagado")
	# Trabajadores
	var f: Dictionary = c.factory_by_uid(uids["golosinas"])["factory"]
	f["order_timer"] = -9999.0
	app.show_factory(uids["golosinas"])
	await wait(1.0)
	var fs: FactoryScreen = app.screen
	fs.open_agency("produccion", 0)
	await wait(0.5)
	await shot("G2_agencia")
	await tap_named("Cand2")
	await wait(0.5)
	check(Staff.has_spec(f, "produccion", "jefe"), "contrata al jefe de línea")
	await tap_named("Plan_1")
	await wait(0.4)
	await tap_named("Keep_40")
	await wait(0.4)
	check(int(f["plan"]["kind"]) == 1 and int(f["plan"]["keep"]) == 40, "plan: gominolas, guardar 40")
	await shot("G2_plan")
	fs.open_agency("recepcion", 0)
	await wait(0.4)
	await tap_named("Cand2")
	await wait(0.4)
	await tap_named("Auto_30")
	await wait(0.4)
	check(Staff.autobuy(f) == 30, "el comprador pide con menos de 30")
	await shot("G2_comprador")
	Kit.close_modals(fs.ui)
	# Reputación
	c.loyal = {"Quiosco Pepe": 31, "Cine Estrella": 16, "Feria del pueblo": 6, "Hotel Miramar": 2}
	c.stats["on_time"] = 60
	fs.open_goals("fama")
	await wait(0.5)
	await shot("G3_reputacion")
	Kit.close_modals(fs.ui)
	fs.open_options()
	await wait(0.4)
	await tap_named("Q_baja")
	await wait(0.4)
	check(Options.level() == 0 and get_viewport().scaling_3d_scale < 0.8, "calidad baja")
	await tap_named("Opt_big_text")
	await tap_named("Opt_left_hand")
	await wait(0.4)
	await shot("G4_opciones")
	app.show_map()
	await wait(0.8)
	await shot("G4_baja_grande_zurdo")
	Options.big_text = false
	Options.left_hand = false
	Options.set_quality("alta")
	# Pedidos con clientes fieles
	f["orders"] = [{"client": "Quiosco Pepe", "need": [4, 2, 0, 0, 0, 0, 0, 0], "unit_price": 8.0, "xp": 20, "packed": false, "rush": c.now() + 200.0}]
	var ff: Dictionary = c.factory_by_uid(uids["floristeria"])["factory"]
	ff["orders"] = [{"client": "Boda de Marta y Luis", "need": [3, 0, 2, 0, 0, 0, 0, 0], "unit_price": 19.0, "xp": 20, "packed": false, "event": "Boda"}]
	app.show_orders()
	await wait(1.0)
	await shot("G5_pedidos")
	# Récords y reto del día
	Records.add(c, "garden", 3, 40.0)
	app.lab_type = "floristeria"
	app.show_lab()
	await wait(0.8)
	check(find("Medal") != null, "la medalla se ve en MINIJUEGOS")
	await shot("G6_minijuegos")
	await tap_named("Daily")
	await wait(1.0)
	var mg: MinigameScreen = app.screen
	check(mg.daily, "abre el reto del día (%s)" % mg.record_key())
	await shot("G6_reto")
	mg.end_game("Prueba")
	await wait(1.5)
	check(not Records.of(c, mg.record_key()).is_empty(), "apunta la partida")
	c.away = {"secs": 30000.0, "coins": 2840, "products_made": 196, "orders_shipped": 17, "cafe_served": 31, "recycled": 0}
	app.show_map()
	await wait(0.8)
	await shot("G7_mientras")
	print("GENTE: %d fallos" % failures)
	get_tree().quit(1 if failures > 0 else 0)
