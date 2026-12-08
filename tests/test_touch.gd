extends Node
## Juega la escena real con eventos táctiles sintéticos y guarda capturas.
## godot --rendering-driver opengl3 res://tests/test_touch.tscn

const SHOTS: String = "res://test_output"

var failures: int = 0
var game: Node


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SHOTS)
	game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await wait(1.0)
	await shot("01_inicio")
	check_layout()

	var item: int = game.state.shelf_items[0]
	await touch(game.board.item_screen_position(item))
	check(game.board.selected == item, "toque selecciona producto")
	await wait(0.3)
	await shot("02_seleccion")

	var wrong: int = (bin_for(item) + 1) % 4
	await touch(game.board.bin_screen_position(wrong))
	check(game.state.errors == 1 and game.state.moves_left == 19, "toque erróneo cuenta error")
	await wait(0.3)
	await shot("03_error")
	await wait(0.6)

	await sort(item)
	check(game.state.remaining == 15, "toque correcto clasifica")
	await wait(0.3)
	await shot("04_acierto")

	await sort(game.state.belt_queue[0])
	check(game.state.remaining == 14, "toque clasifica desde la cinta")
	await wait(0.8)

	while game.state.remaining > 0:
		var before: int = game.state.remaining
		await sort(game.state.shelf_items[0] if not game.state.shelf_items.is_empty() else game.state.belt_queue[0])
		await wait(0.55)
		if game.state.remaining == before:
			check(false, "partida completa por toques (atascada con %d)" % before)
			break
	await wait(1.6)
	check(game.hud.end_panel.visible, "pantalla de victoria visible")
	await shot("05_victoria")

	await touch(game.hud.end_restart_button.get_global_rect().get_center())
	await wait(0.6)
	check(game.state.remaining == 16 and game.state.moves_left == 20, "reinicio desde victoria")

	var stuck: int = game.state.shelf_items[0]
	var bad: int = (bin_for(stuck) + 1) % 4
	for i: int in 20:
		await touch(game.board.item_screen_position(stuck))
		await touch(game.board.bin_screen_position(bad))
		await wait(0.7)
	await wait(1.2)
	check(game.state.status == PuzzleState.Status.LOST and game.hud.end_panel.visible, "pantalla de derrota")
	await shot("06_derrota")

	await touch(game.hud.end_restart_button.get_global_rect().get_center())
	await wait(0.6)
	await touch(game.board.item_screen_position(game.state.shelf_items[1]))
	await touch(game.hud.restart_button.get_global_rect().get_center())
	await wait(0.6)
	check(game.board.selected == -1 and game.state.moves_left == 20, "botón reiniciar")

	print("FPS en CI (render por software, no representativo): %d" % Engine.get_frames_per_second())
	print("TACTIL: %d fallos" % failures)
	get_tree().quit(1 if failures > 0 else 0)


## Todos los objetivos tocables dentro de pantalla y sin solaparse.
func check_layout() -> void:
	var screen: Rect2 = get_viewport().get_visible_rect()
	var points: Array[Vector2] = []
	for id: int in game.board.item_nodes:
		points.append(game.board.item_screen_position(id))
	for i: int in 4:
		points.append(game.board.bin_screen_position(i))
	var inside: bool = true
	var closest: float = INF
	for a: int in points.size():
		inside = inside and screen.grow(-30).has_point(points[a])
		for b: int in range(a + 1, points.size()):
			closest = minf(closest, points[a].distance_to(points[b]))
	print("pantalla %s, separación mínima %.0f px" % [screen.size, closest])
	check(inside, "todo dentro de pantalla")
	check(closest > 80.0, "objetivos separados")


func sort(item: int) -> void:
	await touch(game.board.item_screen_position(item))
	await touch(game.board.bin_screen_position(bin_for(item)))


func bin_for(item: int) -> int:
	for i: int in 4:
		if game.state.accepts(item, i):
			return i
	return -1


func touch(point: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.pressed = pressed
		event.position = get_viewport().get_screen_transform() * point
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [SHOTS, name])


func check(condition: bool, name: String) -> void:
	print(("OK    " if condition else "FALLO ") + name)
	if not condition:
		failures += 1
