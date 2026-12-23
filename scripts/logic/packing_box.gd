class_name PackingBox
extends RefCounted
## Empaquetado: elegir la caja más pequeña que sirva y encajar las piezas del pedido.
## Piezas: productos sueltos 1x1 (tipo 0-3) y packs 2x1 (tipo 4).
## Un pedido que no cabe en la caja más grande se reparte en varias cajas (plan).

const BOXES: Array[Vector2i] = [Vector2i(2, 3), Vector2i(3, 3), Vector2i(3, 4), Vector2i(4, 4)]
const PACK: int = 4
## Productos que caben en la caja más grande.
const MAX_ROOM: int = 16
## Piezas que se colocan a mano como mucho en un pedido; si es mayor, cada pieza es un lote.
const MAX_PIECES: int = 32

var need: Array[int] = [0, 0, 0, 0, 0]
var placed: Array[int] = [0, 0, 0, 0, 0]
var size := Vector2i.ZERO
var cells := PackedInt32Array()
var mistakes: int = 0
var rng := RandomNumberGenerator.new()


func _init(seed_value: int) -> void:
	rng.seed = seed_value
	var area: int = [5, 6, 7, 8, 9, 10, 11][rng.randi_range(0, 6)]
	need[PACK] = rng.randi_range(0, 2)
	var left: int = area - need[PACK] * 2
	while left > 0:
		need[rng.randi_range(0, 3)] += 1
		left -= 1


## Reparte un pedido (unidades de cada uno de los 4 huecos) en cajas parecidas que sí caben.
## Devuelve {"unit": unidades por pieza, "boxes": [PackingBox]}.
static func plan(seed_value: int, order_need: Array) -> Dictionary:
	var total: int = 0
	for n: Variant in order_need:
		total += int(n)
	var unit: int = maxi(1, ceili(total / float(MAX_PIECES)))
	var pieces: Array[int] = []
	for k: int in mini(4, order_need.size()):
		for i: int in ceili(int(order_need[k]) / float(unit)):
			pieces.append(k)
	var count: int = maxi(1, ceili(pieces.size() / float(MAX_ROOM)))
	var boxes: Array[PackingBox] = []
	var from: int = 0
	for b: int in count:
		var to: int = pieces.size() * (b + 1) / count
		var box := PackingBox.new(seed_value + b)
		box.need = [0, 0, 0, 0, 0]
		for i: int in range(from, to):
			box.need[pieces[i]] += 1
		boxes.append(box)
		from = to
	return {"unit": unit, "boxes": boxes}


static func piece_size(kind: int, rotated: bool) -> Vector2i:
	if kind != PACK:
		return Vector2i.ONE
	return Vector2i(1, 2) if rotated else Vector2i(2, 1)


func area_needed() -> int:
	return need[0] + need[1] + need[2] + need[3] + need[PACK] * 2


func best_box() -> int:
	for i: int in BOXES.size():
		if BOXES[i].x * BOXES[i].y >= area_needed():
			return i
	return BOXES.size() - 1


## Devuelve true si es la caja óptima (si no, cuenta como fallo pero se usa).
func choose_box(i: int) -> bool:
	if BOXES[i].x * BOXES[i].y < area_needed():
		mistakes += 1
		return false
	size = BOXES[i]
	cells.resize(size.x * size.y)
	cells.fill(-1)
	var optimal: bool = i == best_box()
	if not optimal:
		mistakes += 1
	return true


func remaining(kind: int) -> int:
	return need[kind] - placed[kind]


func fits(kind: int, cell: Vector2i, rotated: bool) -> bool:
	var s: Vector2i = piece_size(kind, rotated)
	for dy: int in s.y:
		for dx: int in s.x:
			var c: Vector2i = cell + Vector2i(dx, dy)
			if c.x < 0 or c.y < 0 or c.x >= size.x or c.y >= size.y or cells[c.y * size.x + c.x] != -1:
				return false
	return true


## "ok", "no_pedido" (sobra) o "no_cabe".
func place(kind: int, cell: Vector2i, rotated: bool) -> String:
	if remaining(kind) <= 0:
		mistakes += 1
		return "no_pedido"
	if not fits(kind, cell, rotated):
		return "no_cabe"
	var s: Vector2i = piece_size(kind, rotated)
	for dy: int in s.y:
		for dx: int in s.x:
			var c: Vector2i = cell + Vector2i(dx, dy)
			cells[c.y * size.x + c.x] = kind
	placed[kind] += 1
	return "ok"


func complete() -> bool:
	for k: int in need.size():
		if remaining(k) > 0:
			return false
	return true


## Si queda un pack sin sitio, el pedido no se puede terminar: hay que vaciar.
func stuck() -> bool:
	if remaining(PACK) <= 0:
		return false
	for y: int in size.y:
		for x: int in size.x:
			if fits(PACK, Vector2i(x, y), false) or fits(PACK, Vector2i(x, y), true):
				return false
	return true


func clear() -> void:
	cells.fill(-1)
	placed = [0, 0, 0, 0, 0]
