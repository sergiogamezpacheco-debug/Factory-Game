extends SceneTree
## godot --headless -s tests/test_logic.gd

var failures: int = 0


func _initialize() -> void:
	var level: LevelData = LevelData.load_level("res://data/levels/level_001.json")
	check(level != null, "carga del nivel")
	check(level.validate().is_empty(), "nivel válido")

	var state := PuzzleState.new(level)
	var hidden: int = state.belt_queue[level.belt_visible]
	check(not state.can_select(hidden), "objeto en cola no seleccionable")
	var item: int = state.shelf_items[0]
	var wrong: int = (bin_for(state, item) + 1) % level.bins.size()
	check(not state.try_sort(item, wrong), "rechaza contenedor erróneo")
	check(state.moves_left == level.moves - 1 and state.errors == 1, "error gasta movimiento")
	check(state.try_sort(item, bin_for(state, item)), "acepta contenedor correcto")
	check(not state.try_sort(item, bin_for(state, item)), "no se clasifica dos veces")
	check(state.moves_left == level.moves - 2, "intento no válido no gasta")
	check(state.try_sort(state.belt_queue[0], bin_for(state, state.belt_queue[0])), "clasifica de la cinta")
	check(state.can_select(hidden), "la cinta avanza")

	var perfect := PuzzleState.new(level)
	while perfect.remaining > 0:
		var next: int = perfect.shelf_items[0] if not perfect.shelf_items.is_empty() else perfect.belt_queue[0]
		perfect.try_sort(next, bin_for(perfect, next))
	check(perfect.status == PuzzleState.Status.WON and perfect.stars() == 3, "victoria con 3 estrellas")

	var bad := PuzzleState.new(level)
	var target: int = bad.shelf_items[0]
	for i: int in level.moves:
		bad.try_sort(target, (bin_for(bad, target) + 1) % level.bins.size())
	check(bad.status == PuzzleState.Status.LOST, "derrota sin movimientos")
	check(not bad.can_select(target), "bloqueado tras derrota")

	print("LOGICA: %d fallos" % failures)
	quit(1 if failures > 0 else 0)


func bin_for(state: PuzzleState, item: int) -> int:
	for i: int in state.level.bins.size():
		if state.accepts(item, i):
			return i
	return -1


func check(condition: bool, name: String) -> void:
	print(("OK    " if condition else "FALLO ") + name)
	if not condition:
		failures += 1
