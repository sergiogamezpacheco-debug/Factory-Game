extends TestBase
## v0.27: escuela de oficios y parque de bomberos.

var c: Company


func _open(b: Dictionary) -> void:
	app.show_map()
	await wait(0.3)
	(app.screen as MapScreen)._open_building(b)
	await wait(0.4)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.reset()
	c = Game.company
	c.coins = 300000
	c.level = 18
	c.tutorial = 99
	app = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(app)
	await wait(0.4)
	var u: Dictionary = {}
	for id: String in ["alimentacion", "ayuntamiento", "supermercado", "ropa", "solar"]:
		u[id] = c.place(id, c.plot_rect(c.free_plots_for(id)[0]).position, 0, "agrosol", "expres")
	var f: Dictionary = u["alimentacion"]["factory"]
	for sec: String in ["recepcion", "produccion", "empaquetado"]:
		c.hire(f, sec, 0, c.candidates(1, sec)[0])
	Hood.hall(c)["hall"]["level"] = 3
	Hood.hall(c)["hall"]["pop"] = 300.0
	for id: String in ["escuela", "bomberos"]:
		(app.screen as MapScreen).start_placing(id)
		await wait(0.3)
		await tap_named("Confirm")
		await wait(0.3)
	var sb: Dictionary = School.find(c)
	var bb: Dictionary = FireHouse.find(c)
	check(not sb.is_empty() and not bb.is_empty(), "escuela y bomberos construidos tocando")
	if sb.is_empty() or bb.is_empty():
		print("SERVICIOS: 1 fallos")
		get_tree().quit(1)
		return
	for lv: int in [1, 2, 3]:
		sb["school"]["level"] = lv
		bb["fire"]["level"] = lv
		app.show_map()
		await wait(0.3)
		for e: Array in [["escuela", sb], ["bomberos", bb]]:
			var ms := app.screen as MapScreen
			ms.cam_target = ms.rect_center(c.brect(e[1]))
			ms.zoom = 17.0
			ms._update_camera()
			await wait(0.2)
			await shot("S1_%s_%d" % [e[0], lv])
	sb["school"]["level"] = 1
	bb["fire"]["level"] = 1
	# Escuela
	await _open(sb)
	check(find("Courses") != null and find("Enter") == null and find("Crew") == null, "barra de la escuela: INFO, MEJORAR y CURSOS")
	await shot("S2_barra")
	await tap_named("Courses")
	await wait(0.3)
	check(find("Practice") == null, "sin alumnos no hay práctica")
	await tap_named("Study_0")
	await wait(0.3)
	check(School.in_class(c).size() == 1, "un empleado empieza el curso")
	await shot("S2_cursos")
	await tap_named("Practice")
	await wait(0.3)
	await _machine()
	check(School.left(c, School.in_class(c)[0]["w"]) < 260.0, "la práctica acorta el curso")
	await tap_named("Back")
	check(app.screen is MapScreen, "vuelve al mapa")
	await _open(sb)
	await tap_named("Info")
	await wait(0.3)
	await shot("S2_info")
	# Bomberos: apagan el fuego y arreglan la avería
	Plant.breakdown(c, f, "produccion", "media")
	await _open(bb)
	await shot("S3_barra")
	var m0: int = c.coins
	await tap_named("Alert")
	await wait(0.3)
	await _fire()
	check(c.coins > m0 and (f["fault"] as Dictionary).is_empty(), "el aviso se cobra y repara la avería")
	await tap_named("Back")
	await _open(bb)
	await tap_named("Alert")
	await wait(0.2)
	check(app.screen is MapScreen, "sin aviso no se sale")
	await tap_named("UpgradeSheet")
	await wait(0.3)
	await shot("S3_mejorar")
	await tap_named("DoUpgrade")
	check(int(bb["fire"]["level"]) == 2, "bomberos a nivel 2")
	print("SERVICIOS: %d fallos" % failures)
	get_tree().quit(0 if failures == 0 else 1)


func _machine() -> void:
	var s := app.screen as MachineScreen
	check(s != null, "práctica de la escuela")
	if s == null:
		return
	s.time_left = 400.0
	s.pace = 0.5
	var snap: bool = true
	while not s.finished:
		if not await until(func() -> bool: return s.finished or s.phase == "play", 12.0) or s.finished:
			break
		var r: int = s.job.round_i
		for p: int in s.job.seq.duplicate():
			await tap_named("Pad%d" % p)
			if snap:
				snap = false
				await shot("S4_practica")
		check(s.job.round_i == r + 1, "máquina %d" % (r + 1))
	check(s.job.stars() == 3, "práctica perfecta")
	await wait(1.0)
	await shot("S4_resultado")


func _fire() -> void:
	var s := app.screen as FireScreen
	check(s != null, "salida de los bomberos")
	if s == null:
		return
	s.time_left = 400.0
	var snap: int = 0
	var t0: int = Time.get_ticks_msec()
	while not s.finished and Time.get_ticks_msec() - t0 < 150000:
		if not s.live or s.job.fires.is_empty():
			await wait(0.1)
			continue
		var q: Vector2i = s.job.fires.keys()[0]
		await press(s.cam.unproject_position(s.window_at(q)))
		var k: int = 0
		while not s.finished and s.live and s.job.fires.has(q) and not s.job.dry and k < 200:
			await frames(1)
			k += 1
			if k == 6 and snap < 3 and s.job.round_i == snap:
				snap += 1
				await shot("S5_fuego_%d" % snap)
		await release(s.cam.unproject_position(s.window_at(q)))
		if s.job.dry:
			await until(func() -> bool: return not s.job.dry, 4.0)
	check(s.finished and s.job.done(), "tres edificios a salvo (%d saltos)" % s.job.spreads)
	await wait(1.0)
	await shot("S5_resultado")
