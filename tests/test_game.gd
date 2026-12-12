extends TestBase
## Recorre el juego con toques simulados: mapa → construir → fábrica → puzle → pedidos.
## SF_NO_SAVE=1 godot --rendering-driver opengl3 res://tests/test_game.tscn



func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.reset()
	app = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(app)
	await wait(1.0)
	check(app.screen is MapScreen, "arranca en el mapa vacío")
	await shot("01_mapa_vacio")
	await tap_named("BuildPlot")
	await shot("02_construir")
	await tap_named("Build_alimentacion")
	await shot("03_proveedor")
	await tap_named("Pick_granja")
	await shot("04_logistica")
	await tap_named("Pick_total")
	await wait(0.8)
	var c: Company = Game.company
	check(c.has_factory() and c.supplier_id == "granja" and c.logistics_id == "total", "fábrica construida con socios elegidos")
	await shot("05_mapa_con_fabrica")
	await tap_named("EnterFactory")
	await wait(0.8)
	check(app.screen is FactoryScreen, "entra en la fábrica")
	await shot("06_fabrica")
	await tap_named("CardPuesto0")
	await shot("07_puesto")
	await tap_named("Play")
	await wait(1.0)
	check(app.screen is FillingScreen, "el puesto abre la línea de envasado")
	var fs: FillingScreen = app.screen
	var stock_before: int = c.stock
	await play_filling(fs, "08_envasado")
	await wait(1.4)
	check(fs.finished, "la partida termina")
	await shot("10_resultado")
	var sorted_total: int = c.products[0] + c.products[1] + c.products[2] + c.products[3]
	check(fs.line.good_total() > 0 and sorted_total == fs.line.good_total() and c.stock == stock_before - fs.line.used, "productos envasados (%d) y mercancía consumida" % fs.line.good_total())
	await tap_named("Back")
	await wait(0.8)
	var stock0: int = c.stock
	await tap_named("CardBuy")
	await shot("10b_recepcion_modal")
	await tap_named("Buy")
	await wait(0.4)
	check(c.stock > stock0, "compra de mercancía")
	c.products = [12, 12, 12, 12]
	c.changed.emit()
	await tap_named("Nav2")
	await shot("11_pedidos")
	await tap_named("Ship0")
	check(c.shipments.size() == 1, "envía un pedido")
	await tap_named("Close")
	await tap_named("Nav3")
	await shot("12_socios")
	await tap_named("Close")
	await tap_named("CardPuesto0")
	await tap_named("Hire")
	await wait(1.6)
	check(c.workers() == 1, "contrata trabajador")
	await shot("13_trabajador")
	await tap_named("Nav0")
	await wait(0.8)
	check(app.screen is MapScreen, "vuelve al mapa")
	await tap_named("Nav4")
	await wait(0.8)
	check(app.screen is LabScreen, "abre los minijuegos")
	print("JUEGO: %d fallos" % failures)
	get_tree().quit(1 if failures > 0 else 0)


