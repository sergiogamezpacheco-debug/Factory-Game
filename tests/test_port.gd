extends TestBase
## Puerto: construir el puerto en el muelle, contratar barco,
## importar y exportar, y jugar Atraque y Grúa con toques simulados.


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.reset()
	var c: Company = Game.company
	c.coins = 60000
	var xp10: int = 0
	for i: int in 9:
		xp10 += int(Catalog.data()["levels_xp"][i])
	c.add_xp(xp10)
	var fb: Dictionary = c.place("golosinas", Vector2i(32, 17), 0, "dulcemix", "expres")
	var f: Dictionary = fb["factory"]
	app = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(app)
	await wait(0.8)
	var ms: MapScreen = app.screen
	ms.rig.target = ms.cell_to_world(Vector2(34, 36))
	ms.rig.zoom = 40.0
	ms.rig.apply()
	await wait(0.4)
	await shot("40_mapa_rio_mar")
	# Colocar el puerto
	ms.start_placing("puerto")
	await wait(0.3)
	check(c.placement("puerto", Vector2i(32, 17), 0) == "ocupado" and c.placement("puerto", Vector2i(5, 5), 0) == "no_cabe", "el puerto solo va en el muelle")
	ms._select_plot(Vector2i(5, 5))
	check((ms.confirm_b as Button).disabled, "fuera del muelle: no deja construir")
	ms._select_plot(Vector2i(30, 39))
	await wait(0.4)
	await shot("41_puerto_fantasma")
	check(c.plot_at(ms.ghost_cell)["id"] == "PUERTO" and not (ms.confirm_b as Button).disabled, "en el muelle: se puede construir")
	await tap_named("Confirm")
	await wait(0.8)
	var pb: Dictionary = c.port()
	check(not pb.is_empty(), "puerto construido")
	await shot("42_mapa_con_puerto")
	# Entrar y contratar el barco
	app.show_port(int(pb["uid"]))
	await wait(1.2)
	await shot("43_puerto_sin_barco")
	await tap_named("Boats")
	await wait(0.5)
	await shot("44_barcos")
	await tap_named("Contract_pequeno")
	await wait(0.5)
	check(Harbor.export_open(c), "barco contratado: exportación abierta")
	# Importación desde la fábrica y un pedido de exportación empaquetado
	check(Harbor.buy_import(c, f, int(fb["uid"]))["ok"], "importa un lote por barco")
	f["export_timer"] = 999.0
	c.tick(0.1)
	for o: Dictionary in f["orders"]:
		if bool(o.get("export", false)):
			o["packed"] = true
	c.time_offset += 200.0
	c.tick(0.1)
	check(str(pb["port"]["state"]) == "esperando", "el barco llega y espera atraque")
	app.show_port(int(pb["uid"]))
	await wait(1.0)
	await shot("45_puerto_barco_esperando")
	# Atraque
	await tap_named("Card_atraque")
	await tap_named("Play")
	await wait(0.8)
	var ds: DockingScreen = app.screen
	ds.time_left = 60.0
	ds.sim.speed = 1.0
	var shot_taken: bool = false
	while ds.phase == "sail" and not ds.finished:
		var sim: DockingSim = ds.sim
		var err: float = sim.berth_x - sim.x
		var want: float = clampf(err * 1.2 - sim.vx * 0.9 - sim.current * 0.5, -1.0, 1.0)
		ds.steer = want
		ds.braking = sim.z < 9.0 and sim.vz > 0.7
		if not shot_taken and sim.z < 20.0:
			shot_taken = true
			await shot("46_atraque")
		await frames(1)
	check(ds.sim.docked and not ds.sim.hit, "atraque suave (v=%.2f)" % ds.sim.contact_speed)
	ds.rope_speed = 0.15
	for k: int in 2:
		var bollard_x: float = ds.sim.berth_x + (-1.2 if ds.sim.ropes.is_empty() else 1.2)
		await until(func() -> bool: return absf(ds.rope_ring.position.x - bollard_x) < 0.08, 20.0)
		var rp: Vector2 = ds.rope_b.get_global_rect().get_center()
		_ev(true, rp)
		_ev(false, rp)
		await wait(0.3)
		if k == 0:
			await shot("47_amarras")
	await wait(1.4)
	check(ds.finished and str(pb["port"]["state"]) == "amarrado", "barco amarrado")
	await shot("48_atraque_fin")
	await tap_named("Back")
	await wait(1.0)
	await shot("49_puerto_amarrado")
	# Grúa
	await tap_named("Card_grua")
	await tap_named("Play")
	await wait(0.8)
	var cs: CraneScreen = app.screen
	cs.time_left = 80.0
	cs.job.speed = 0.5
	cs.job.sway = 0.0
	var n: int = 0
	while not cs.job.done() and not cs.finished and n < 40:
		n += 1
		var target: float
		var m: Dictionary = cs.job.current()
		if cs.job.phase == "pick":
			target = float(m["from"])
		elif str(m["kind"]) == "import":
			target = CraneJob.ROWS[CraneJob.ROW_COLORS.find(str(m["color"]))]
		else:
			target = CraneJob.SHIP[0]
		await until(func() -> bool: return absf(cs.job.hook() - target) < 0.3, 45.0)
		var ap: Vector2 = cs.act_b.get_global_rect().get_center()
		_ev(true, ap)
		_ev(false, ap)
		await wait(0.3)
		if n == 2:
			await shot("50_grua")
	await wait(1.4)
	check(cs.finished and cs.job.mistakes == 0, "grúa sin fallos (%d movidos)" % cs.moved)
	check(str(pb["port"]["state"]) == "viaje" and int(f["incoming"]) >= 10 and (pb["port"]["voyages"] as Array).size() == 1, "importación en recepción y exportación navegando")
	await shot("51_grua_fin")
	await tap_named("Back")
	await wait(0.8)
	# Golosinas: salir tras 2 moldes conserva lo fabricado y deja seguir la cadena
	f["stock"] = 30
	f["products"] = [0, 0, 0, 0]
	for o: Dictionary in f["orders"]:
		o["packed"] = false
	var gp := CraftScreen
	app.show_minigame(gp, int(fb["uid"]))
	await wait(1.0)
	var cs2: CraftScreen = app.screen
	cs2.time_left = 90.0
	await play_filling(cs2, "", 2)
	await until(func() -> bool: return cs2.phase != "pour", 10.0)
	await wait(1.2)
	await tap_named("Exit")
	await wait(0.4)
	await tap_named("ConfirmExit")
	await wait(0.8)
	var made2: int = int(f["products"][0]) + int(f["products"][1]) + int(f["products"][2]) + int(f["products"][3])
	check(made2 >= 6 and int(f["stock"]) <= 18, "2 moldes: %d golosinas guardadas al salir (mercancía %d)" % [made2, int(f["stock"])])
	check(c.play_block(f, "empaquetado") == "", "con 2 moldes ya se puede empaquetar (%s)" % c.play_block(f, "empaquetado"))
	# Ajustes > Desbloquear todo
	app.show_company()
	await tap_named("Settings")
	await wait(0.5)
	await shot("52_ajustes")
	check(c.placement("laboratorio", Vector2i(26, 6), 0) == "zona", "distrito industrial cerrado antes")
	await tap_named("UnlockAll")
	await wait(1.0)
	check(c.unlock_all and c.unlocked("tren") and c.max_factories() > 10, "todo desbloqueado")
	check(Company.can_place(c.placement("laboratorio", Vector2i(26, 6), 0)), "se puede construir en el distrito industrial")
	check(Harbor.contract(c, pb["port"], "ferry_grande") == "" or str(pb["port"]["state"]) != "viaje", "barcos grandes sin mejorar el puerto")
	await shot("53_mapa_desbloqueado")
	# Planta de reciclaje: construir, entrar y clasificar en la cinta
	Kit.close_modals(app.screen.ui)
	var rb: Dictionary = c.place("reciclaje", Vector2i(3, 22), 0)
	check(not rb.is_empty() and rb["plot"] == "V1", "planta de reciclaje en el distrito verde")
	rb["recycle"]["store"] = {"carton": 5, "plastico": 5, "organico": 3, "vidrio": 2}
	app.show_recycle(int(rb["uid"]))
	await wait(1.0)
	check(app.screen is RecycleScreen, "entra en la planta")
	await shot("54_planta_reciclaje")
	await tap_named("Play")
	await wait(1.0)
	var rs := app.screen as RecycleSortScreen
	check(rs != null and rs.from_plant and rs.bins.has("resto"), "minijuego de triaje desde la planta")
	await wait(2.5)
	await shot("55_triaje")
	var good: int = 0
	for k: int in 6:
		if rs.items.is_empty():
			await wait(1.5)
		if rs.items.is_empty():
			break
		var it: Dictionary = rs.items[0]
		var right: String = Recycle.right_bin(rs.p, str(it["type"]))
		rs._drop(it, Vector3(float(rs.bin_x[right]), 0, RecycleSortScreen.BIN_Z))
		good += 1
		await wait(0.3)
	check(good > 0 and rs.ok_n == good and Recycle.recovered_value(rb["recycle"]) > 0, "triaje correcto recupera material (%d)" % rs.ok_n)
	await shot("56_triaje_aciertos")
	print("PUERTO: %d fallos" % failures)
	get_tree().quit(1 if failures > 0 else 0)
