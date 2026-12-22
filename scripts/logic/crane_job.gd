class_name CraneJob
extends RefCounted
## Grúa de contenedores: el carro va y viene por la pluma y el spreader se balancea.
## Enganchar cuando está alineado con el contenedor y soltarlo en la fila de su color
## (importación: patio de cada fábrica; tránsito: fila verde del tren; exportación: del patio amarillo al barco).

const SHIP: Array[float] = [-5.8, -4.8, -3.8, -2.8]
const ROWS: Array[float] = [2.6, 4.2, 5.8]
const ROW_COLORS: Array[String] = ["red", "purple", "blue"]
const EXPORT_ROW: float = 7.6
## Contenedores de paso que siguen viaje en tren.
const TRAIN_ROW: float = 1.0
const TRAIN_SLOT: int = 3
const PERFECT: float = 0.2
const GOOD: float = 0.45
const PMIN: float = -7.4
const PMAX: float = 8.6

## {kind: "import"|"transit"|"export", color, from: float}
var moves: Array[Dictionary] = []
var index: int = 0
var phase: String = "pick"
var mistakes: int = 0
var perfect: int = 0
var pos: float = 0.0
var dir: float = 1.0
var v: float = 3.0
var t: float = 0.0
var sway: float = 0.35
## Multiplicador de tiempo (pruebas automáticas).
var speed: float = 1.0
var ship_load: Array[int] = [0, 0, 0, 0]
var row_load: Array[int] = [0, 0, 0, 0]
var has_train: bool = false
var rng := RandomNumberGenerator.new()


## items: [{kind, color}] (color: red, purple, blue para importación; green para tránsito; yellow para exportación).
func _init(seed_value: int, items: Array, wind: float = 0.35) -> void:
	rng.seed = seed_value
	sway = wind
	var slot: int = 0
	for it: Dictionary in items:
		var m: Dictionary = {"kind": str(it["kind"]), "color": str(it["color"])}
		has_train = has_train or m["kind"] == "transit"
		if m["kind"] != "export":
			m["from"] = SHIP[slot % SHIP.size()]
			slot += 1
		else:
			m["from"] = EXPORT_ROW
		moves.append(m)
	pos = PMIN + 1.0


func current() -> Dictionary:
	return moves[index] if index < moves.size() else {}


func step(dt: float) -> void:
	dt *= speed
	t += dt
	pos += dir * v * dt
	if pos > PMAX:
		pos = PMAX
		dir = -1.0
	elif pos < PMIN:
		pos = PMIN
		dir = 1.0


## Posición real del gancho (el carro más el balanceo).
func hook() -> float:
	return pos + sway * sin(t * 2.3)


## Sitios donde se puede soltar el contenedor actual: [pos, índice].
func drop_spots() -> Array[float]:
	var m: Dictionary = current()
	if m.is_empty():
		return []
	if m["kind"] == "export":
		return SHIP
	var out: Array[float] = ROWS.duplicate()
	if has_train:
		out.append(TRAIN_ROW)
	return out


func tap() -> String:
	var m: Dictionary = current()
	if m.is_empty():
		return ""
	var h: float = hook()
	if phase == "pick":
		var d: float = absf(h - float(m["from"]))
		if d <= PERFECT:
			perfect += 1
			phase = "drop"
			return "perfecto"
		if d <= GOOD:
			phase = "drop"
			return "bien"
		mistakes += 1
		return "fallo"
	var spots: Array[float] = drop_spots()
	var best: int = -1
	var bd: float = GOOD
	for i: int in spots.size():
		var d: float = absf(h - spots[i])
		if d <= bd:
			bd = d
			best = i
	if best < 0:
		mistakes += 1
		return "fallo"
	if m["kind"] != "export":
		if ("green" if best == TRAIN_SLOT else ROW_COLORS[best]) != str(m["color"]):
			mistakes += 1
			return "fila"
		row_load[best] += 1
	else:
		ship_load[best] += 1
	m["to"] = spots[best]
	m["slot"] = best
	index += 1
	phase = "pick"
	v = minf(v * 1.05, 5.0)
	if bd <= PERFECT:
		perfect += 1
		return "perfecto"
	return "colocado"


func done() -> bool:
	return index >= moves.size()


func stars() -> int:
	if mistakes == 0:
		return 3
	return 2 if mistakes <= 2 else 1
