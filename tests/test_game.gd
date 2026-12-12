extends Node
## Recorre el juego con toques simulados: mapa → construir → fábrica → puzle → pedidos.
## SF_NO_SAVE=1 godot --rendering-driver opengl3 res://tests/test_game.tscn

const SHOTS: String = "res://test_output/game"

var failures: int = 0
var app: App


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SHOTS)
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
	check(app.screen is PuzzleScreen, "abre el puzle")
	var pz: PuzzleScreen = app.screen
	await shot("08_puzle")
	var moves0: int = pz.session.moves_left
	var h: Array[Vector2i] = pz.session.board.hint()
	await swipe(pz.sp(pz.cell_pos(h[0]) + Vector3(0, 0.25, 0)), pz.sp(pz.cell_pos(h[1]) + Vector3(0, 0.25, 0)))
	await wait(0.3)
	await shot("09_jugada")
	await wait(1.6)
	check(pz.session.moves_left == moves0 - 1 and pz.session.total_sorted() >= 3, "el deslizamiento clasifica")
	var guard: int = 0
	while not pz.ended and guard < 40:
		guard += 1
		var hh: Array[Vector2i] = pz.session.board.hint()
		var a: Vector2 = pz.sp(pz.cell_pos(hh[0]) + Vector3(0, 0.25, 0))
		var b: Vector2 = pz.sp(pz.cell_pos(hh[1]) + Vector3(0, 0.25, 0))
		await touch(a)
		await touch(b)
		var t: int = 0
		while pz.busy and t < 100:
			await get_tree().process_frame
			t += 1
		await wait(0.1)
	await wait(1.2)
	check(pz.ended, "la partida termina")
	await shot("10_resultado")
	var sorted_total: int = c.products[0] + c.products[1] + c.products[2] + c.products[3]
	check(sorted_total > 0 and c.xp + (c.level - 1) * 100 > 0, "productos y experiencia ganados")
	await tap_named("Back")
	await wait(0.8)
	var stock0: int = c.stock
	await tap_named("CardBuy")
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
	print("JUEGO: %d fallos" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func find(n: String) -> Control:
	return app.screen.ui.find_child(n, true, false) as Control


func tap_named(n: String) -> void:
	await wait(0.4)
	var c: Control = find(n)
	if c == null or not c.is_visible_in_tree():
		check(false, "no encuentro " + n)
		return
	if c is Button and (c as Button).disabled:
		check(false, n + " desactivado")
		return
	await touch(c.get_global_rect().get_center())
	await wait(0.3)


func touch(p: Vector2) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.pressed = pressed
		e.position = get_viewport().get_screen_transform() * p
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func swipe(a: Vector2, b: Vector2) -> void:
	var st: Transform2D = get_viewport().get_screen_transform()
	var e := InputEventScreenTouch.new()
	e.pressed = true
	e.position = st * a
	Input.parse_input_event(e)
	await get_tree().process_frame
	for i: int in range(1, 6):
		var d := InputEventScreenDrag.new()
		d.position = st * a.lerp(b, i / 5.0)
		d.relative = st.basis_xform((b - a) / 5.0)
		Input.parse_input_event(d)
		await get_tree().process_frame
	var u := InputEventScreenTouch.new()
	u.pressed = false
	u.position = st * b
	Input.parse_input_event(u)
	await get_tree().process_frame


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func shot(n: String) -> void:
	await wait(0.4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [SHOTS, n])


func check(ok: bool, n: String) -> void:
	print(("OK    " if ok else "FALLO ") + n)
	if not ok:
		failures += 1
