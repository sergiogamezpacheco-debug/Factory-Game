class_name TruckLoad
extends RefCounted
## Expedición: cada caja va en la zona de su parada (la última al fondo) y el peso
## debe quedar repartido entre izquierda y derecha.

const COLS: int = 2
const ROWS: int = 6

var cells: Array = []
var queue: Array[Dictionary] = []
var mistakes: int = 0
var rng := RandomNumberGenerator.new()


func _init(seed_value: int) -> void:
	rng.seed = seed_value
	cells.resize(COLS * ROWS)
	for stop: int in [1, 2, 3]:
		var heavy: int = rng.randi_range(1, 2)
		for n: int in 4:
			queue.append({"stop": stop, "weight": 3 if n < heavy else 1})
	for i: int in range(queue.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: Dictionary = queue[i]
		queue[i] = queue[j]
		queue[j] = t


## Fila 0 = fondo del remolque (junto a la cabina); fila 5 = puerta.
static func stop_for_row(row: int) -> int:
	return 3 - row / 2


func next_box() -> Dictionary:
	return queue[0] if not queue.is_empty() else {}


## "ok", "ocupado" o "zona" (no se coloca y cuenta como fallo).
func place(cell: Vector2i) -> String:
	if queue.is_empty() or cell.x < 0 or cell.y < 0 or cell.x >= COLS or cell.y >= ROWS:
		return "ocupado"
	if cells[cell.y * COLS + cell.x] != null:
		return "ocupado"
	var b: Dictionary = queue[0]
	if stop_for_row(cell.y) != int(b["stop"]):
		mistakes += 1
		return "zona"
	cells[cell.y * COLS + cell.x] = b
	queue.pop_front()
	return "ok"


## Diferencia de peso entre lados: -1 todo a la izquierda, 1 todo a la derecha.
func balance() -> float:
	var l: int = 0
	var r: int = 0
	for i: int in cells.size():
		if cells[i] != null:
			if i % COLS == 0:
				l += int(cells[i]["weight"])
			else:
				r += int(cells[i]["weight"])
	return 0.0 if l + r == 0 else float(r - l) / float(l + r)


func done() -> bool:
	return queue.is_empty()


func finish() -> bool:
	if absf(balance()) > 0.25:
		mistakes += 1
		return false
	return true


func stars() -> int:
	if mistakes == 0:
		return 3
	return 2 if mistakes <= 2 else 1
