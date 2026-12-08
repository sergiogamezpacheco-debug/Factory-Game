class_name PuzzleState
extends RefCounted
## Reglas del puzzle. La presentación solo llama a try_sort() y escucha señales.

signal sorted(item: int, bin: int)
signal rejected(item: int, bin: int)
signal belt_changed
signal moves_changed(moves_left: int)
signal won(stars: int)
signal lost

enum Status { PLAYING, WON, LOST }

var level: LevelData
var status: Status = Status.PLAYING
var moves_left: int = 0
var errors: int = 0
var remaining: int = 0
## Cada objeto es una instancia: su índice identifica la unidad, su valor el producto.
var items: Array[String] = []
var shelf_items: Array[int] = []
var belt_queue: Array[int] = []
var _done: Dictionary = {}


func _init(data: LevelData) -> void:
	level = data
	moves_left = data.moves
	for product_id: String in data.shelf:
		shelf_items.append(items.size())
		items.append(product_id)
	for product_id: String in data.belt:
		belt_queue.append(items.size())
		items.append(product_id)
	remaining = items.size()


func visible_belt() -> Array[int]:
	return belt_queue.slice(0, level.belt_visible)


func can_select(item: int) -> bool:
	if status != Status.PLAYING or item < 0 or item >= items.size() or _done.has(item):
		return false
	return shelf_items.has(item) or visible_belt().has(item)


func accepts(item: int, bin: int) -> bool:
	var value: String = str(level.catalog[items[item]][level.criterion])
	return value == str(level.bins[bin]["accepts"])


## Intenta clasificar. Cada intento válido consume un movimiento.
func try_sort(item: int, bin: int) -> bool:
	if not can_select(item) or bin < 0 or bin >= level.bins.size():
		return false
	moves_left -= 1
	var correct: bool = accepts(item, bin)
	if correct:
		_done[item] = true
		remaining -= 1
		var was_on_belt: bool = belt_queue.has(item)
		belt_queue.erase(item)
		shelf_items.erase(item)
		sorted.emit(item, bin)
		if was_on_belt:
			belt_changed.emit()
	else:
		errors += 1
		rejected.emit(item, bin)
	moves_changed.emit(moves_left)
	if remaining == 0:
		status = Status.WON
		won.emit(stars())
	elif moves_left <= 0:
		status = Status.LOST
		lost.emit()
	return correct


func stars() -> int:
	if errors <= level.star_errors[0]:
		return 3
	return 2 if errors <= level.star_errors[1] else 1
