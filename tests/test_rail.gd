extends TestBase
## Mapa nuevo, ficha con información, patio, camiones, terminal de tren y sus minijuegos.


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.reset()
	var c: Company = Game.company
	c.tutorial = 99
	c.unlock_all = true
	c.coins = 5000000
	c.level = 20
	var fa: Dictionary = c.place("alimentacion", Vector2i(5, 5), 0, "agro", "expres")
	var fg: Dictionary = c.place("golosinas", Vector2i(12, 5), 0, "dulcemix", "expres")
	var fj: Dictionary = c.place("jugueteria", Vector2i(32, 15), 0, "toyimport", "expres")
	app = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(app)
	await wait(1.0)
	var ms: MapScreen = app.screen
	ms.zoom = 70.0
	ms.cam_target = ms.cell_to_world(Vector2(24, 24))
	ms._update_camera()
	await wait(0.3)
	await shot("60_mapa_entero")
	ms.zoom = 34.0
	ms.cam_target = ms.cell_to_world(Vector2(37, 35))
	ms._update_camera()
	ms.life._t = 31.5
	await wait(0.3)
	await shot("61_descampado_tren")
	check(ms.buildings_node.get_node_or_null("Descampado") != null, "descampado en venta junto a la vía")
	await touch(ms.sp(ms.cell_to_world(Vector2(39, 35))))
	await wait(0.5)
	await shot("62_ficha_descampado")
	check(find("Build_tren") != null, "el descampado ofrece montar la terminal")
	Kit.close_modals(ms.ui)
	# Camión de una compra
	var f: Dictionary = fa["factory"]
	check(ms.life.trucks.is_empty(), "sin compras ni pedidos no hay camiones")
	check(c.buy_lot(f)["ok"], "compra un lote")
	ms.zoom = 40.0
	ms.cam_target = ms.cell_to_world(Vector2(12, 7))
	ms._update_camera()
	await wait(1.0)
	c.time_offset += 13.0
	await wait(0.4)
	check(ms.life.trucks.size() == 1, "sale un camión hacia la fábrica")
	await shot("63_camion_compra")
	# Ficha e información
	ms._open_building(fa)
	await wait(0.5)
	await shot("64_ficha_fabrica")
	check(find("Enter") != null and find("UpgradeSheet") != null and find("Info") != null, "ficha con ENTRAR, MEJORAR e información")
	await tap_named("Info")
	await wait(0.4)
	await shot("65_info_fabrica")
	check(find("InfoBack") != null, "la i explica qué hace la fábrica")
	await tap_named("InfoBack")
	await tap_named("Enter")
	await wait(1.0)
	await tap_named("Yard")
	await wait(0.4)
	await shot("66_patio")
	await tap_named("Annex_almacen")
	await wait(0.3)
	check(Perks.annex_level(f, "almacen") == 1, "monta el almacén en el patio")
	# Aspecto de los niveles en el mapa
	var lv: int = 0
	for set_lv: Array in [[2, 2, 2], [4, 5, 5], [7, 7, 7], [9, 9, 9], [10, 10, 10]]:
		for i: int in 3:
			var ff: Dictionary = [fa, fg, fj][i]["factory"]
			ff["level"] = set_lv[i]
			for a: Dictionary in Perks.annexes(str(ff["type"])):
				ff["annex"][str(a["id"])] = clampi(int(set_lv[i]) / 3, 0, 3)
		app.show_map()
		await wait(0.8)
		ms = app.screen
		ms.zoom = 26.0
		for i: int in 3:
			ms.cam_target = ms.rect_center(c.brect([fa, fg, fj][i])) + Vector3(0, 0, 1.0)
			ms._update_camera()
			await wait(0.1)
			await shot("67_nivel_%02d_%s" % [set_lv[0], ["alimentacion", "golosinas", "jugueteria"][i]])
		lv += 1
	check(lv == 5, "niveles dibujados")
	# Terminal por niveles
	var tb: Dictionary = c.place("tren", Vector2i(35, 34), 0)
	check(not tb.is_empty(), "terminal montada")
	var r: Dictionary = tb["rail"]
	for tl: int in range(1, 6):
		r["level"] = tl
		Railway._fit_puestos(r)
		app.show_map()
		await wait(4.0 if tl == 1 else 0.8)
		ms = app.screen
		ms.zoom = 40.0
		ms.cam_target = ms.cell_to_world(Vector2(39, 35))
		ms._update_camera()
		await wait(0.2)
		await shot("68_terminal_%d" % tl)
	ms._open_building(tb)
	await wait(0.4)
	await shot("69_ficha_terminal")
	r["level"] = 4
	check(Railway.buy_import(c, fj["factory"], int(fj["uid"]))["ok"], "compra a granel")
	r["eta"] = c.now()
	c.tick(0.1)
	app.show_rail(int(tb["uid"]))
	await wait(1.2)
	check(app.screen is RailScreen, "entra en la terminal")
	await shot("70_terminal_tren_espera")
	await tap_named("Modules")
	await wait(0.4)
	await shot("71_equipar")
	await tap_named("Close")
	await tap_named("Card_agujas")
	await tap_named("Play")
	await wait(1.0)
	var ss := app.screen as SwitchScreen
	check(ss != null and ss.from_rail, "minijuego de agujas")
	var g: int = 0
	var shot_ok: bool = false
	while not ss.finished and g < 4000:
		g += 1
		var nw: Dictionary = ss.sw.next_wagon()
		if not nw.is_empty() and ss.sw.track != int(nw["color"]):
			ss.set_track(int(nw["color"]))
		if not shot_ok and ss.sw.good == 2:
			shot_ok = true
			await shot("72_agujas")
		await frames(1)
	check(ss.sw.bad == 0 and str(r["state"]) == "anden", "todos los vagones en su vía: el tren entra (%d fallos)" % ss.sw.bad)
	await wait(1.4)
	await tap_named("Back")
	await wait(1.0)
	await shot("73_terminal_anden")
	r["auto_t"] = -9999.0
	app.show_rail(int(tb["uid"]))
	await wait(1.0)
	await tap_named("Card_portico")
	await tap_named("Play")
	await wait(1.0)
	check(app.screen is PorticoScreen, "minijuego de la grúa pórtico")
	await shot("74_portico")
	await tap_named("Exit")
	await tap_named("ConfirmExit")
	await wait(0.8)
	app.show_minigame(CustomsScreen, -1)
	await wait(1.0)
	var cs := app.screen as CustomsScreen
	await shot("75_aduana")
	var n: int = 0
	while not cs.finished and n < 40:
		n += 1
		if not cs.busy and not cs.chk.done():
			cs.decide(str(cs.chk.current()["fault"]) == "")
		await wait(0.2)
	check(cs.chk.mistakes == 0 and cs.finished, "aduana sin fallos")
	await wait(1.2)
	app.show_minigame(WagonScreen, -1)
	await wait(1.0)
	check(app.screen is WagonScreen, "carga de vagones")
	await shot("76_vagones")
	app.lab_type = "puerto"
	app.show_lab()
	await wait(0.8)
	await shot("77_minijuegos_otros")
	app.lab_type = "alimentacion"
	# Residuos externos
	var rb: Dictionary = c.place("reciclaje", Vector2i(3, 22), 0)
	rb["recycle"]["level"] = 5
	app.show_recycle(int(rb["uid"]))
	await wait(0.8)
	await tap_named("External")
	await wait(0.4)
	await shot("78_residuos_externos")
	print("TREN: %d fallos" % failures)
	get_tree().quit(1 if failures > 0 else 0)
