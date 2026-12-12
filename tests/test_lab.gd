extends TestBase
## Juega los cuatro minijuegos de Alimentación con toques simulados.


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.reset()
	app = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(app)
	await wait(0.8)
	app.show_lab()
	await wait(0.8)
	await shot("20_minijuegos")

	# Producción
	await tap_named("Lab_filling")
	await wait(0.8)
	var fs: FillingScreen = app.screen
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
	print("LAB: %d fallos" % failures)
	get_tree().quit(1 if failures > 0 else 0)
