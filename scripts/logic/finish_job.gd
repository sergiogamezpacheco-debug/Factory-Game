class_name FinishJob
extends RefCounted
## Puesto ACABADO: cubrir una pieza frotando con el dedo (azucarar, pintar) o alisar su etiqueta.
## Coordenadas de la silueta del producto (ver Shapes): cabe en 0,56 × 0,84 y su centro es (0, 0).

const CELL: float = 0.03
const BRUSH: float = 0.1
const PERFECT: float = 0.95
const GOOD: float = 0.85
## Segundos quieto en un sitio antes de que se amontone o chorree.
const STILL: float = 0.7
## Recorrido permitido fuera de la pieza al pintar.
const SPILL: float = 0.9
## Velocidad (unidades por segundo) a partir de la que la etiqueta se arruga.
const FAST: float = 3.0
const LABEL := Vector2(0.23, 0.2)

var mode: String = "cover"
var rounds: int = 4
var index: int = 0
var good: int = 0
var perfect: int = 0
var mistakes: int = 0
var tools: int = 3
var want: int = 0
var spills: bool = false
var shape := PackedVector2Array()
## Celdas de la pieza y cuáles están cubiertas.
var cells: Array[Vector2] = []
var covered: Array[bool] = []
var _done_cells: int = 0
var _still: float = 0.0
var _spill: float = 0.0
## Burbujas bajo la etiqueta: {p, r}.
var bubbles: Array[Dictionary] = []
var bubbles0: int = 0
var _wrinkle_t: float = 0.0
var log: Array[String] = []
var rng := RandomNumberGenerator.new()


func _init(seed_value: int, mode_id: String, rounds_n: int, tools_n: int = 3, can_spill: bool = false) -> void:
	rng.seed = seed_value
	mode = mode_id
	rounds = maxi(1, rounds_n)
	tools = maxi(1, tools_n)
	spills = can_spill


## Prepara la siguiente pieza con su silueta.
func begin(pts: PackedVector2Array) -> void:
	shape = pts
	mistakes = 0
	_still = 0.0
	_spill = 0.0
	_wrinkle_t = 0.0
	_done_cells = 0
	want = rng.randi_range(0, tools - 1)
	cells.clear()
	covered.clear()
	bubbles.clear()
	if mode == "cover":
		for y: int in range(-15, 16):
			for x: int in range(-12, 13):
				var p := Vector2(x, y) * CELL
				if Geometry2D.is_point_in_polygon(p, shape):
					cells.append(p)
					covered.append(false)
		return
	var guard: int = 0
	while bubbles.size() < 6 and guard < 200:
		guard += 1
		var p := Vector2(rng.randf_range(-0.8, 0.8) * LABEL.x, rng.randf_range(-0.8, 0.8) * LABEL.y)
		if bubbles.all(func(b: Dictionary) -> bool: return (b["p"] as Vector2).distance_to(p) > 0.09):
			bubbles.append({"p": p, "r": rng.randf_range(0.024, 0.044)})
	bubbles0 = bubbles.size()


## Mueve el dedo de `a` a `b` en `dt` segundos.
## Devuelve "" o el fallo: "pegote" (parado), "fuera" (pintura fuera) o "arruga" (demasiado rápido).
func rub(a: Vector2, b: Vector2, dt: float) -> String:
	if mode == "smooth":
		return _smooth(a, b, dt)
	for i: int in cells.size():
		if not covered[i] and Geometry2D.get_closest_point_to_segment(cells[i], a, b).distance_to(cells[i]) <= BRUSH:
			covered[i] = true
			_done_cells += 1
	var inside: bool = Geometry2D.is_point_in_polygon(b, shape)
	if a.distance_to(b) < 0.012 and inside:
		_still += dt
		if _still >= STILL:
			_still = -0.8
			mistakes += 1
			return "pegote"
	else:
		_still = maxf(0.0, _still - dt * 3.0)
	if spills and not inside and _far(b):
		_spill += a.distance_to(b)
		if _spill >= SPILL:
			_spill = 0.0
			mistakes += 1
			return "fuera"
	return ""


## El borde perdona: solo cuenta como fuera si el chorro ya no toca la pieza.
func _far(p: Vector2) -> bool:
	for i: int in shape.size():
		if Geometry2D.get_closest_point_to_segment(p, shape[i], shape[(i + 1) % shape.size()]).distance_to(p) < BRUSH * 0.7:
			return false
	return true


func _smooth(a: Vector2, b: Vector2, dt: float) -> String:
	_wrinkle_t = maxf(0.0, _wrinkle_t - dt)
	var step: Vector2 = b - a
	var touched: bool = false
	for bu: Dictionary in bubbles.duplicate():
		var p: Vector2 = bu["p"]
		if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) > float(bu["r"]) + 0.05:
			continue
		touched = true
		bu["p"] = p + step
		if absf((bu["p"] as Vector2).x) > LABEL.x or absf((bu["p"] as Vector2).y) > LABEL.y:
			bubbles.erase(bu)
	if touched and dt > 0.0 and step.length() / dt > FAST and _wrinkle_t <= 0.0:
		_wrinkle_t = 0.8
		mistakes += 1
		return "arruga"
	return ""


## Parte hecha de la pieza, de 0 a 1.
func progress() -> float:
	if mode == "smooth":
		return 1.0 - float(bubbles.size()) / maxf(1.0, float(bubbles0))
	return float(_done_cells) / maxf(1.0, float(cells.size()))


## Ya no queda nada por hacer en la pieza.
func complete() -> bool:
	return progress() >= 0.995


func judge() -> String:
	var v: float = progress()
	if v >= PERFECT and mistakes == 0:
		return "perfecto"
	return "bien" if v >= (0.8 if mode == "smooth" else GOOD) and mistakes <= 2 else "mal"


func finish() -> String:
	var r: String = judge()
	log.append(r)
	index += 1
	if r != "mal":
		good += 1
		perfect += 1 if r == "perfecto" else 0
	return r


func done() -> bool:
	return index >= rounds


func stars() -> int:
	if good >= rounds and perfect * 2 >= rounds:
		return 3
	return 2 if good * 3 >= rounds * 2 else 1
