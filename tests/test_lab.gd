extends TestBase
## Juega los cuatro minijuegos de Alimentación con toques simulados.


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.reset()
	app = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(app)
	await wait(0.8)
	# Botón atrás de Android en el mapa: pregunta antes de salir del juego
	app.back()
	await wait(0.4)
	await shot("19_salir_del_juego")
	await tap_named("Stay")
	await wait(0.3)
	check(app.screen is MapScreen, "atrás en el mapa no cierra el juego")
	app.show_lab()
	await wait(0.8)
	await shot("20_minijuegos")
	# Salir de un minijuego con ✖ y con el botón atrás
	await tap_named("Lab_reception")
	await wait(0.8)
	await tap_named("Exit")
	await wait(0.3)
	var t0: float = (app.screen as MinigameScreen).time_left
	await wait(1.0)
	check((app.screen as MinigameScreen).paused and (app.screen as MinigameScreen).time_left == t0, "✖ pausa el reloj y pregunta")
	await shot("20b_salir_minijuego")
	await tap_named("ConfirmExit")
	await wait(0.8)
	check(app.screen is LabScreen, "salir del minijuego vuelve a MINIJUEGOS")
	await tap_named("Lab_packing")
	await wait(0.8)
	app.back()
	await wait(0.3)
	check((app.screen as MinigameScreen).paused, "atrás en un minijuego pregunta")
	app.back()
	await wait(0.3)
	check(not (app.screen as MinigameScreen).paused, "atrás otra vez sigue jugando")
	app.back()
	await wait(0.3)
	await tap_named("ConfirmExit")
	await wait(0.8)
	app.back()
	await wait(0.8)
	check(app.screen is MapScreen, "atrás desde MINIJUEGOS vuelve al mapa")
	app.show_lab()
	await wait(0.8)

	# Producción
	await tap_named("Lab_filling")
	await wait(0.8)
	var fs: FillingScreen = app.screen
	fs.time_left = 40.0
	await play_filling(fs, "21_envasado")
	await wait(1.4)
	check(fs.finished and fs.line.good_total() >= 1, "envasado: botellas válidas (%d buenas, %d rechazadas)" % [fs.line.good_total(), fs.line.rejects])
	await shot("22_envasado_fin")
	await tap_named("Back")
	await wait(0.6)

	# Recepción
	await tap_named("Lab_reception")
	await wait(0.8)
	var rs: ReceptionScreen = app.screen
	await play_reception(rs, "23_recepcion")
	await wait(1.4)
	check(rs.finished and rs.check.mistakes == 0, "recepción sin fallos")
	await shot("24_recepcion_fin")
	await tap_named("Back")
	await wait(0.6)

	# Empaquetado
	await tap_named("Lab_packing")
	await wait(0.8)
	var ps: PackingScreen = app.screen
	await play_packing(ps, "25_empaquetado")
	await wait(1.4)
	check(ps.finished and ps.orders_done == ps.orders_target, "empaquetado: pedidos preparados")
	await shot("26_empaquetado_fin")
	await tap_named("Back")
	await wait(0.6)

	# Expedición
	await tap_named("Lab_loading")
	await wait(0.8)
	var ls: LoadingScreen = app.screen
	await play_loading(ls, "27_expedicion")
	await wait(1.6)
	check(ls.finished and ls.load.done(), "camión cargado (fallos: %d)" % ls.load.mistakes)
	await shot("28_expedicion_fin")
	await tap_named("Back")
	await wait(0.6)

	# Golosinas: cocina y moldeado
	await tap_named("LabTab_golosinas")
	await wait(0.8)
	await shot("29_minijuegos_golosinas")
	await tap_named("Lab_craft")
	await wait(0.8)
	var cs: CraftScreen = app.screen
	cs.time_left = 60.0
	await play_filling(cs, "30_cocina")
	await wait(1.4)
	check(cs.finished and cs.line.good_total() >= 1, "golosinas: tandas buenas (%d)" % cs.line.good_total())
	await shot("31_cocina_fin")
	await tap_named("Back")
	await wait(0.6)

	# Juguetería: montaje y recepción sin caducidad
	await tap_named("LabTab_jugueteria")
	await wait(0.8)
	await tap_named("Lab_craft")
	await wait(0.8)
	var js: CraftScreen = app.screen
	js.time_left = 40.0
	await play_filling(js, "32_montaje")
	await wait(1.4)
	check(js.finished and js.line.good_total() >= 1, "juguetería: juguetes montados (%d)" % js.line.good_total())
	await shot("33_montaje_fin")
	await tap_named("Back")
	await wait(0.6)
	await tap_named("Lab_reception")
	await wait(0.8)
	var jr: ReceptionScreen = app.screen
	check(not jr.check.expires, "juguetes sin caducidad")
	await play_reception(jr, "34_recepcion_juguetes")
	await wait(1.4)
	check(jr.finished and jr.check.mistakes == 0, "recepción de juguetes sin fallos")
	app.lab_type = "alimentacion"
	print("LAB: %d fallos" % failures)
	get_tree().quit(1 if failures > 0 else 0)
