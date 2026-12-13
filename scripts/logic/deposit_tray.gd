class_name DepositTray
extends RefCounted
## Depositadora de golosinas: el molde avanza bajo una boquilla fija.
## Mientras se mantiene pulsado cae almíbar: si hay un hueco debajo se llena; si no, se derrama
## sobre el molde. Cada hueco tiene que quedar en la franja verde (ni corto ni rebosando).

const CAVITIES: int = 6
const SPACING: float = 0.7
const WIDTH: float = 0.5
const PERFECT_MIN: float = 0.85
const PERFECT_MAX: float = 1.1
const GOOD_MIN: float = 0.65
const GOOD_MAX: float = 1.25

## Posición del centro del molde respecto a la boquilla (avanza hacia +x).
var tray_x: float = 0.0
var v: float = 0.6
var rate: float = 2.0
var fill: Array[float] = []
var spill: float = 0.0
var judged: int = 0
## Multiplicador de tiempo (pruebas automáticas en equipos lentos).
var speed: float = 1.0


func _init(speed_mult: float = 1.0) -> void:
	for i: int in CAVITIES:
		fill.append(0.0)
	v *= speed_mult
	tray_x = start_x()


## El primer hueco empieza 1,2 a la izquierda de la boquilla.
static func start_x() -> float:
	return -1.2 - (CAVITIES - 1) / 2.0 * SPACING


static func cavity_offset(i: int) -> float:
	return (i - (CAVITIES - 1) / 2.0) * SPACING


## Hueco que está bajo la boquilla (-1 si cae entre huecos o fuera del molde).
func cavity_under() -> int:
	for i: int in CAVITIES:
		if absf(tray_x + cavity_offset(i)) <= WIDTH / 2.0:
			return i
	return -1


## Avanza el molde. Devuelve el índice del hueco que acaba de salir de la boquilla, o -1.
func step(dt: float, pouring: bool) -> int:
	dt *= speed
	if pouring and not passed():
		var i: int = cavity_under()
		if i >= 0:
			fill[i] += rate * dt
		else:
			spill += rate * dt
	tray_x += v * dt
	var out: int = -1
	# Los huecos salen de derecha a izquierda (el de mayor índice primero).
	while judged < CAVITIES:
		var idx: int = CAVITIES - 1 - judged
		if tray_x + cavity_offset(idx) > WIDTH / 2.0:
			judged += 1
			out = idx
		else:
			break
	return out


func passed() -> bool:
	return judged >= CAVITIES


func cavity_result(i: int) -> String:
	var f: float = fill[i]
	if f >= PERFECT_MIN and f <= PERFECT_MAX:
		return "perfecto"
	if f >= GOOD_MIN and f <= GOOD_MAX:
		return "bien"
	return "falta" if f < GOOD_MIN else "rebosa"


func count(result: String) -> int:
	var n: int = 0
	for i: int in CAVITIES:
		n += 1 if cavity_result(i) == result else 0
	return n


## "perfecto", "bien" o "mal" para la bandeja completa.
func result() -> String:
	var bad: int = count("falta") + count("rebosa")
	if bad >= 2 or spill > 0.8:
		return "mal"
	if bad == 0 and count("perfecto") >= CAVITIES - 1 and spill < 0.2:
		return "perfecto"
	return "bien"
