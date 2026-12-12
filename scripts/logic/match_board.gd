class_name MatchBoard
extends RefCounted
## Tablero de clasificación tipo "tres en raya". La fila 0 es el fondo (entrada de
## mercancía) y la fila SIZE-1 la más cercana a los contenedores; las piezas caen hacia ella.

const SIZE: int = 7
const KINDS: int = 4
const BOMB: int = 9
const EMPTY: int = -1
const NONE := Vector2i(-1, -1)

var cells := PackedInt32Array()
var rng := RandomNumberGenerator.new()


func _init(seed_value: int = 0) -> void:
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	cells.resize(SIZE * SIZE)
	fill()


func kind_at(c: Vector2i) -> int:
	return cells[c.y * SIZE + c.x]


func set_kind(c: Vector2i, k: int) -> void:
	cells[c.y * SIZE + c.x] = k


func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < SIZE and c.y < SIZE


## Rellena sin combinaciones iniciales y garantizando al menos un movimiento.
func fill() -> void:
	while true:
		for y: int in SIZE:
			for x: int in SIZE:
				var k: int = rng.randi_range(0, KINDS - 1)
				while (x >= 2 and kind_at(Vector2i(x - 1, y)) == k and kind_at(Vector2i(x - 2, y)) == k) \
						or (y >= 2 and kind_at(Vector2i(x, y - 1)) == k and kind_at(Vector2i(x, y - 2)) == k):
					k = rng.randi_range(0, KINDS - 1)
				set_kind(Vector2i(x, y), k)
		if has_move():
			return


func swap(a: Vector2i, b: Vector2i) -> void:
	var t: int = kind_at(a)
	set_kind(a, kind_at(b))
	set_kind(b, t)


## Grupos de 3 o más iguales en línea.
func find_groups() -> Array:
	var groups: Array = []
	for horizontal: bool in [true, false]:
		for line: int in SIZE:
			var i: int = 0
			while i < SIZE:
				var start := Vector2i(i, line) if horizontal else Vector2i(line, i)
				var k: int = kind_at(start)
				var e: int = i + 1
				while e < SIZE and kind_at(Vector2i(e, line) if horizontal else Vector2i(line, e)) == k:
					e += 1
				if k >= 0 and k < KINDS and e - i >= 3:
					var g: Array[Vector2i] = []
					for n: int in range(i, e):
						g.append(Vector2i(n, line) if horizontal else Vector2i(line, n))
					groups.append(g)
				i = e
	return groups


func has_move() -> bool:
	return hint().size() == 2


## Primer movimiento válido encontrado, o [] si no hay.
func hint() -> Array[Vector2i]:
	for y: int in SIZE:
		for x: int in SIZE:
			var a := Vector2i(x, y)
			if kind_at(a) == BOMB:
				var n: Vector2i = a + (Vector2i.RIGHT if x < SIZE - 1 else Vector2i.LEFT)
				return [a, n]
			for d: Vector2i in [Vector2i.RIGHT, Vector2i(0, 1)]:
				var b: Vector2i = a + d
				if not inside(b):
					continue
				if kind_at(b) == BOMB:
					return [a, b]
				swap(a, b)
				var ok: bool = not find_groups().is_empty()
				swap(a, b)
				if ok:
					return [a, b]
	return []


## Intenta intercambiar dos celdas vecinas. Devuelve la lista de pasos resueltos,
## o [] si el movimiento no es válido (el tablero queda igual).
func try_swap(a: Vector2i, b: Vector2i) -> Array:
	if not inside(a) or not inside(b) or absi(a.x - b.x) + absi(a.y - b.y) != 1:
		return []
	swap(a, b)
	var steps: Array = []
	if kind_at(a) == BOMB or kind_at(b) == BOMB:
		var centre: Vector2i = b if kind_at(b) == BOMB else a
		steps.append(_settle(_explode(centre), NONE))
	elif find_groups().is_empty():
		swap(a, b)
		return []
	steps.append_array(_cascade(b))
	if not has_move():
		fill()
		steps.append({"shuffled": true, "removed": [], "moves": [], "spawned": [], "bomb": NONE})
	return steps


func _cascade(pivot: Vector2i) -> Array:
	var steps: Array = []
	var first: bool = true
	while true:
		var groups: Array = find_groups()
		if groups.is_empty():
			break
		var marked: Dictionary = {}
		var bomb_at: Vector2i = NONE
		for g: Array in groups:
			for c: Vector2i in g:
				marked[c] = kind_at(c)
			if g.size() >= 4 and bomb_at == NONE:
				bomb_at = pivot if first and g.has(pivot) else g[g.size() / 2]
		var removed: Array = []
		for c: Vector2i in marked:
			if c != bomb_at:
				removed.append({"cell": c, "kind": marked[c]})
				set_kind(c, EMPTY)
		if bomb_at != NONE:
			set_kind(bomb_at, BOMB)
		steps.append(_settle(removed, bomb_at))
		first = false
	return steps


func _explode(centre: Vector2i) -> Array:
	var removed: Array = []
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var c: Vector2i = centre + Vector2i(dx, dy)
			if inside(c) and kind_at(c) != EMPTY:
				removed.append({"cell": c, "kind": kind_at(c)})
				set_kind(c, EMPTY)
	return removed


## Gravedad hacia la fila SIZE-1 y reposición por la fila 0.
func _settle(removed: Array, bomb_at: Vector2i) -> Dictionary:
	var moves: Array = []
	var spawned: Array = []
	for x: int in SIZE:
		var write: int = SIZE - 1
		for y: int in range(SIZE - 1, -1, -1):
			var k: int = kind_at(Vector2i(x, y))
			if k != EMPTY:
				if y != write:
					set_kind(Vector2i(x, write), k)
					set_kind(Vector2i(x, y), EMPTY)
					moves.append({"from": Vector2i(x, y), "to": Vector2i(x, write)})
				write -= 1
		var missing: int = write + 1
		for y: int in range(write, -1, -1):
			var k: int = rng.randi_range(0, KINDS - 1)
			set_kind(Vector2i(x, y), k)
			spawned.append({"cell": Vector2i(x, y), "kind": k, "from_row": y - missing})
	return {"removed": removed, "bomb": bomb_at, "moves": moves, "spawned": spawned}
