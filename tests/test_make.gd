extends TestBase
## Fabrica cada producto de nivel 2 y 4 con su minijuego y empaqueta un pedido que no cabe en una caja.


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.reset()
	app = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(app)
	await wait(0.6)
	var c: Company = Game.company
	c.coins = 900000
	c.unlock_all = true
	for t: String in ["alimentacion", "golosinas", "jugueteria"]:
		app.lab_type = t
		app.show_lab()
		await wait(0.6)
		await shot("A0_minijuegos_%s" % t)
		for k: int in Catalog.products(t).size():
			if SpecialScreen.game_of(t, k) == "":
				continue
			app.show_minigame(SpecialScreen, -1, k)
			await wait(0.8)
			var s: SpecialScreen = app.screen
			s.job.rounds = 1
			await play_special(s, "A1_%s_%s" % [t, s.id])
			await wait(1.3)
			check(s.finished and s.job.good >= 1, "%s: %d de %d tandas" % [s.id, s.job.good, s.job.rounds])
			if s.id == "bombon":
				await shot("A2_fin_bombon")
	# En la fábrica: elegir producto
	var fb: Dictionary = c.place("golosinas", c.plot_rect(c.free_plots_for("golosinas")[0]).position, 0, "dulcemix", "expres")
	var f: Dictionary = fb["factory"]
	f["level"] = 4
	f["stock"] = 25
	f["products"] = [40, 9, 0, 9, 0, 0, 0, 0]
	f["orders"] = [{"client": "Quiosco Pepe", "need": [30, 7, 0, 8, 0, 0, 0, 0], "unit_price": 9.0, "xp": 10, "packed": false},
			{"client": "Cine Estrella", "need": [0, 0, 0, 0, 0, 0, 12, 0], "unit_price": 9.0, "xp": 10, "packed": false}]
	app.show_factory(int(fb["uid"]))
	await wait(1.0)
	await tap_named("Card_produccion")
	await wait(0.4)
	await shot("A3_elegir_producto")
	await tap_named("Play")
	await wait(0.8)
	check(app.screen is SpecialScreen and (app.screen as SpecialScreen).id == "bombon", "ENTRAR abre lo que más falta (bombones)")
	await play_special(app.screen as SpecialScreen, "")
	await wait(1.4)
	check(int(f["products"][6]) >= 10 and int(f["stock"]) == 0, "bombones al almacén: %d (mercancía %d)" % [int(f["products"][6]), int(f["stock"])])
	app.show_factory(int(fb["uid"]))
	await wait(0.6)
	f["stock"] = 20
	(app.screen as FactoryScreen).open_section("produccion")
	await wait(0.4)
	await tap_named("Make_0")
	await wait(0.6)
	check(app.screen is CraftScreen and (app.screen as CraftScreen).line.kind == 0, "elegir caramelos abre la cocina con caramelos")
	# Pedido de 45 unidades: 23 piezas de 2 en dos cajas
	app.show_minigame(PackingScreen, int(fb["uid"]))
	await wait(0.8)
	var pk: PackingScreen = app.screen
	check(pk.boxes.size() == 2 and pk.unit == 2, "45 unidades: %d cajas, piezas de %d" % [pk.boxes.size(), pk.unit])
	pk.orders_target = 1
	await play_packing(pk, "A4_pedido_grande")
	await wait(1.4)
	check(bool(f["orders"][0]["packed"]) and int(f["products"][0]) == 10, "pedido grande empaquetado en dos cajas")
	check(pk._mistakes_total == 0, "sin fallos (%d)" % pk._mistakes_total)
	await shot("A5_pedido_grande_fin")
	print("FABRICAR: %d fallos" % failures)
	get_tree().quit(1 if failures > 0 else 0)
