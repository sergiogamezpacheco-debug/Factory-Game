class_name SpecialJob
extends RefCounted
## Producción de los productos de nivel 2 y 4. Cada uno tiene su propia mecánica:
## balance (mantener dentro de una franja), spin (girar a buen ritmo), stack (soltar piezas centradas),
## layers (dos capas exactas), recipe (copiar la ficha) y jigsaw (encajar piezas giradas).
## Cada tanda acaba en "perfecto", "bien" o "mal"; las malas gastan mercancía y no dan producto.

const GAMES: Array[String] = ["balance", "spin", "stack", "layers", "recipe", "jigsaw"]

var game: String = "balance"
var rounds: int = 4
var index: int = 0
var good: int = 0
var perfect: int = 0
var rejects: int = 0
var mistakes: int = 0
## Multiplicador de velocidad (pruebas automáticas).
var speed: float = 1.0
var rng := RandomNumberGenerator.new()

# balance
const BALANCE_TIME: float = 7.0
const BAND: float = 0.13
var v: float = 0.0
var vel: float = 0.0
var center: float = 0.55
var t: float = 0.0
var inside: float = 0.0
var counted: float = 0.0
var _phase: float = 0.0

# spin
const TURNS: float = 6.0
const SPIN_MIN: float = 0.55
const SPIN_MAX: float = 1.9
var turned: float = 0.0
var steady: float = 0.0
var pace: float = 0.0

# stack
const DROPS: int = 3
const DROP_PERFECT: float = 0.14
const DROP_GOOD: float = 0.36
var drops: Array[float] = []

# layers
const LAYER_PERFECT: float = 0.035
const LAYER_GOOD: float = 0.085
var marks: Array[float] = [0.35, 0.8]
var levels: Array[float] = [0.0, 0.0]
var layer: int = 0

# recipe
var want: Array[int] = []
var got: Array[int] = []
var tools: int = 3

# jigsaw
var turns: Array[int] = []
var fitted: Array[bool] = []


func _init(seed_value: int, game_id: String, rounds_n: int = 4, slots: int = 6, tools_n: int = 3) -> void:
	rng.seed = seed_value
	game = game_id
	rounds = maxi(1, rounds_n)
	tools = tools_n
	want.resize(slots)
	turns.resize(slots)
	begin()


func begin() -> void:
	mistakes = 0
	v = 0.0
	vel = 0.0
	t = 0.0
	inside = 0.0
	counted = 0.0
	_phase = rng.randf() * TAU
	turned = 0.0
	steady = 0.0
	pace = 0.0
	drops = []
	marks = [rng.randf_range(0.28, 0.42), rng.randf_range(0.74, 0.9)]
	levels = [0.0, 0.0]
	layer = 0
	got = []
	fitted = []
	for i: int in want.size():
		want[i] = rng.randi_range(0, tools - 1)
		got.append(-1)
		turns[i] = rng.randi_range(0, 3)
		fitted.append(false)
	if want.size() > 1 and want.count(want[0]) == want.size():
		want[0] = (want[0] + 1) % tools


# ---------------------------------------------------------------- mantener en la franja
func balance_step(dt: float, holding: bool) -> void:
	dt *= speed
	t += dt
	vel += (1.5 if holding else -1.15) * dt
	vel = clampf(vel, -0.62, 0.62)
	v += vel * dt
	if v <= 0.0 or v >= 1.0:
		v = clampf(v, 0.0, 1.0)
		vel = 0.0
	center = 0.58 + 0.17 * sin(_phase + t * 0.8)
	# El primer segundo y medio es para llegar a la franja
	if t > 1.5:
		counted += dt
		if in_band():
			inside += dt


func in_band() -> bool:
	return absf(v - center) <= BAND


func balance_done() -> bool:
	return t >= BALANCE_TIME


# ---------------------------------------------------------------- girar a buen ritmo
## angle: giro del dedo en radianes (en cualquier sentido).
func spin_step(dt: float, angle: float) -> void:
	var a: float = absf(angle) / TAU
	turned += a
	if dt > 0.0:
		pace = lerpf(pace, a / dt, minf(1.0, dt * 6.0))
	if pace >= SPIN_MIN and pace <= SPIN_MAX:
		steady += a


func spin_done() -> bool:
	return turned >= TURNS


# ---------------------------------------------------------------- soltar centrado
func drop(offset: float) -> String:
	drops.append(offset)
	return "perfecto" if absf(offset) <= DROP_PERFECT else ("bien" if absf(offset) <= DROP_GOOD else "mal")


func stack_done() -> bool:
	return drops.size() >= DROPS or (not drops.is_empty() and absf(drops[-1]) > DROP_GOOD)


# ---------------------------------------------------------------- dos capas
## Llena la capa actual; true si se desborda.
func layer_pour(dt: float) -> bool:
	levels[layer] = minf(levels[layer] + 0.34 * speed * dt, 1.0)
	return levels[layer] >= 1.0


func layer_result(i: int) -> String:
	var d: float = absf(levels[i] - marks[i])
	return "perfecto" if d <= LAYER_PERFECT else ("bien" if d <= LAYER_GOOD else "mal")


## Cierra la capa y pasa a la siguiente (que empieza donde acabó la anterior).
func layer_next() -> String:
	var r: String = layer_result(layer)
	layer += 1
	if layer < 2:
		levels[layer] = levels[layer - 1]
	return r


func layers_done() -> bool:
	return layer >= 2


# ---------------------------------------------------------------- copiar la ficha
func put(slot: int, tool: int) -> bool:
	if got[slot] != -1:
		return true
	if want[slot] != tool:
		mistakes += 1
		return false
	got[slot] = tool
	return true


func recipe_done() -> bool:
	return not got.has(-1)


# ---------------------------------------------------------------- encajar piezas
func turn(i: int) -> void:
	turns[i] = (turns[i] + 1) % 4


## near: la pieza está sobre su sitio. sym: cada cuántos cuartos de vuelta queda igual (4 = ninguno).
## "ok", "gira" o "sitio".
func fit(i: int, near: bool, sym: int = 4) -> String:
	if not near:
		mistakes += 1
		return "sitio"
	if turns[i] % sym != 0:
		return "gira"
	fitted[i] = true
	return "ok"


func jigsaw_done() -> bool:
	return not fitted.has(false)


# ---------------------------------------------------------------- resultado
func round_done() -> bool:
	match game:
		"balance":
			return balance_done()
		"spin":
			return spin_done()
		"stack":
			return stack_done()
		"layers":
			return layers_done()
		"recipe":
			return recipe_done()
	return jigsaw_done()


func judge() -> String:
	match game:
		"balance":
			return _by(inside / maxf(counted, 0.01), 0.75, 0.45)
		"spin":
			return _by(steady / maxf(turned, 0.01), 0.75, 0.4)
		"stack":
			if drops.size() < DROPS or absf(drops[-1]) > DROP_GOOD:
				return "mal"
			var worst: float = 0.0
			for d: float in drops:
				worst = maxf(worst, absf(d))
			return "perfecto" if worst <= DROP_PERFECT * 1.4 else "bien"
		"layers":
			var a: String = layer_result(0)
			var b: String = layer_result(1)
			if a == "mal" or b == "mal":
				return "mal"
			return "perfecto" if a == "perfecto" and b == "perfecto" else "bien"
	return "perfecto" if mistakes == 0 else ("bien" if mistakes <= 3 else "mal")


static func _by(q: float, p: float, g: float) -> String:
	return "perfecto" if q >= p else ("bien" if q >= g else "mal")


## Cierra la tanda y prepara la siguiente.
func finish() -> String:
	var r: String = judge()
	index += 1
	if r == "mal":
		rejects += 1
	else:
		good += 1
		perfect += 1 if r == "perfecto" else 0
	if not done():
		begin()
	return r


func done() -> bool:
	return index >= rounds


func stars() -> int:
	if good >= rounds and perfect * 2 >= rounds:
		return 3
	return 2 if good * 3 >= rounds * 2 else 1
