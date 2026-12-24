extends TestBase
## El interior de la fábrica y el mapa enseñan lo mismo (hora, vehículos, coches) y los moldes
## tienen la forma de cada producto.


func _light(host: Node) -> Array:
	for c: Node in host.get_children():
		if c is WorldEnvironment:
			var e: Environment = (c as WorldEnvironment).environment
			return [e.background_color, e.ambient_light_energy]
	return []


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
	var made: Array[Dictionary] = []
	for t: String in ["golosinas", "alimentacion", "jugueteria"]:
		var b: Dictionary = c.place(t, c.plot_rect(c.free_plots_for(t)[0]).position, 0, "", "expres")
		b["factory"]["level"] = [6, 4, 7][made.size()]
		made.append(b)
	var south: Dictionary = made[0]
	var f: Dictionary = south["factory"]
	f["stock"] = 60
	for i: int in 2:
		f["sections"][["recepcion", "produccion"][i]][0]["worker"] = {"name": "Ana", "speed": 1.0, "precision": 0.9, "salary": 1.0}
	var uid: int = int(south["uid"])
	for h: String in ["23", "20", "12"]:
		OS.set_environment("SF_HOUR", h)
		app.show_map()
		await wait(0.6)
		var ms: MapScreen = app.screen
		ms.zoom = 30.0
		ms.cam_target = ms.rect_center(c.brect(south))
		ms._update_camera()
		var out: Array = _light(ms)
		await shot("B0_mapa_%sh" % h)
		app.show_factory(uid)
		await wait(0.6)
		check(_light(app.screen) == out, "a las %s h la fábrica tiene la luz del mapa" % h)
		await shot("B0_fabrica_%sh" % h)
	# Sin viajes no hay camiones en ninguna de las dos pantallas
	var fs: FactoryScreen = app.screen
	check(fs.world.life.trucks.is_empty(), "sin viajes no hay camiones en los muelles")
	check(MapWorld.parked_cars(f) == 2, "un coche aparcado por trabajador")
	c.add_trip("compra", uid, 80.0, true, 1, true)
	c.trips[-1]["t0"] = c.now() - 79.0
	c.trips[-1]["t1"] = c.now() + 1.0
	c.add_trip("pedido", uid, 20.0, false, 6)
	c.trips[-1]["t0"] = c.now() + 8.0
	c.trips[-1]["t1"] = c.now() + 28.0
	await wait(2.2)
	check(fs.world.life.trucks.size() == 2, "los dos viajes se ven desde dentro")
	await shot("B1_fabrica_muelles")
	var at: Dictionary = {}
	for id: int in fs.world.life.trucks:
		at[id] = (fs.world.life.trucks[id]["node"] as Node3D).position
	app.show_map()
	await wait(0.4)
	var ms2: MapScreen = app.screen
	ms2.zoom = 22.0
	ms2.cam_target = ms2.rect_center(c.brect(south))
	ms2._update_camera()
	check(ms2.life.trucks.size() == 2, "los mismos dos camiones están en el mapa")
	for id: int in at:
		if ms2.life.trucks.has(id):
			check((ms2.life.trucks[id]["node"] as Node3D).position.distance_to(at[id]) < 2.6, "camión %d en el mismo sitio" % id)
	await shot("B1_mapa_muelles")
	# Parcela que da a la calle por el norte
	c.trips.clear()
	var north: Dictionary = {}
	for b: Dictionary in made:
		if c.road_side(b) == Vector2i(0, -1):
			north = b
	if north.is_empty():
		north = c.place("golosinas", c.plot_rect(c.plot("E3")).position, 0, "", "expres")
	check(not north.is_empty(), "hay una fábrica que mira al norte")
	if not north.is_empty():
		app.show_factory(int(north["uid"]))
		await wait(0.8)
		await shot("B2_fabrica_norte")
	app.show_map()
	# Moldes
	var seen: Dictionary = {}
	for t: String in ["golosinas", "jugueteria"]:
		for k: int in 4:
			var pts: PackedVector2Array = Molds.shape(t, k)
			seen[str(pts)] = true
			check(not Geometry2D.triangulate_polygon(pts).is_empty(), "silueta válida %s %d" % [t, k])
	check(seen.size() >= 7, "cada producto tiene su molde")
	for t: String in ["golosinas", "jugueteria", "alimentacion"]:
		for k: int in 4:
			app.lab_type = t
			app.show_minigame(load("res://scripts/game/%s_screen.gd" % ("filling" if t == "alimentacion" else "craft")), -1, k)
			await wait(1.2)
			var cs: FillingScreen = app.screen
			cs.line.level = cs.line.target_level
			cs._set_level(cs.line.level)
			if t == "golosinas":
				cs._release()
				await wait(0.7)
				var cr: CraftScreen = cs
				for i: int in DepositTray.CAVITIES:
					cr.tray.fill[i] = 0.95 if i > 2 else 0.0
				cr.tray.tray_x = -0.1
				await wait(0.2)
			await shot("B3_molde_%s_%d" % [t, k])
			if t == "golosinas":
				var cr2: CraftScreen = cs
				cr2.tray.fill.fill(0.95)
				cr2.tray.tray_x = 3.0
				await wait(0.25)
				await shot("B4_desmoldado_%d" % k)
	print("MUNDO: %d fallos" % failures)
	get_tree().quit(1 if failures > 0 else 0)
