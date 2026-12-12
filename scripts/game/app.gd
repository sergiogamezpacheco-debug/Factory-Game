class_name App
extends Node
## Cambia entre pantallas. La partida vive en el autoload Game.

var screen: Screen


func _ready() -> void:
	if Game.company.has_factory():
		show_factory()
	else:
		show_map()


func _open(s: Screen) -> void:
	s.app = self
	if screen != null:
		screen.queue_free()
	screen = s
	add_child(s)


func show_map() -> void:
	_open(MapScreen.new())


func show_factory() -> void:
	_open(FactoryScreen.new())


func show_lab() -> void:
	_open(LabScreen.new())


func show_minigame(script: Script, from_factory: bool) -> void:
	var s: MinigameScreen = script.new()
	s.from_factory = from_factory
	_open(s)


func show_puzzle(puesto: int) -> void:
	var s := PuzzleScreen.new()
	s.puesto = puesto
	_open(s)
