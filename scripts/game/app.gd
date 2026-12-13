class_name App
extends Node
## Cambia entre pantallas. La partida vive en el autoload Game.

var screen: Screen
var factory_uid: int = -1
## Fábrica cuyos minijuegos se practican en la pantalla MINIJUEGOS.
var lab_type: String = "alimentacion"


func _ready() -> void:
	show_map()


func _open(s: Screen) -> void:
	s.app = self
	if screen != null:
		screen.queue_free()
	screen = s
	add_child(s)


func show_map(open_catalog: bool = false) -> void:
	var s := MapScreen.new()
	s.open_catalog_on_start = open_catalog
	_open(s)


func show_factory(uid: int = -1, panel: String = "") -> void:
	var c: Company = Game.company
	if c.factory_by_uid(uid).is_empty():
		var list: Array[Dictionary] = c.factories()
		if list.is_empty():
			show_map()
			return
		uid = int(list[0]["uid"])
	factory_uid = uid
	var s := FactoryScreen.new()
	s.uid = uid
	s.open_panel = panel
	_open(s)


func show_port(uid: int) -> void:
	var s := PortScreen.new()
	s.uid = uid
	_open(s)


func show_lab() -> void:
	_open(LabScreen.new())


## uid < 0: modo práctica (sin efecto en la economía).
func show_minigame(script: Script, uid: int = -1) -> void:
	var s: MinigameScreen = script.new()
	s.uid = uid
	_open(s)
