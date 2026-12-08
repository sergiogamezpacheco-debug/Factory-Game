extends Node
## Une estado, escenario, tablero e interfaz. Reiniciar reconstruye la partida.

var state: PuzzleState
var stage: FactoryStage
var board: PuzzleBoard
var hud: Hud


func _ready() -> void:
	start()


func start() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	state = GameManager.new_game()
	stage = FactoryStage.new()
	add_child(stage)
	board = PuzzleBoard.new()
	add_child(board)
	board.setup(state, stage)
	hud = Hud.new()
	add_child(hud)
	hud.set_moves(state.moves_left)
	hud.set_progress(state.remaining, state.stars())
	hud.set_hint("Toca un producto")
	hud.restart_requested.connect(start, CONNECT_DEFERRED)
	board.selection_changed.connect(_on_selection)
	state.moves_changed.connect(_on_moves)
	state.rejected.connect(func(_item: int, _bin: int) -> void: hud.set_hint("¡Ese no es su color!"))
	state.sorted.connect(func(_item: int, _bin: int) -> void: hud.set_hint("¡Muy bien!"))
	state.won.connect(_on_end.bind(true))
	state.lost.connect(func() -> void: _on_end(0, false))


func _on_selection(item: int) -> void:
	if item >= 0:
		var product: Dictionary = state.level.catalog[state.items[item]]
		hud.set_hint("%s: elige contenedor" % str(product["name"]))


func _on_moves(moves_left: int) -> void:
	hud.set_moves(moves_left)
	hud.set_progress(state.remaining, state.stars())


func _on_end(star_count: int, victory: bool) -> void:
	var current: Hud = hud
	await get_tree().create_timer(0.9).timeout
	# Si se reinició durante la espera, ese HUD ya no existe.
	if is_instance_valid(current) and current == hud:
		var detail: String = "Errores: %d" % state.errors if victory else "Quedaban %d productos" % state.remaining
		current.show_end(victory, star_count, detail)
