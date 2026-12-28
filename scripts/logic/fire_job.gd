class_name FireJob
extends RefCounted
## Reglas del incendio: ventanas con fuego que crece y salta a las de al lado, y un depósito de agua que se vacía.

const COLS: int = 5
const ROWS: int = 4
const START: Array[int] = [3, 4, 5]
const COOL: float = 0.85
const GROW: float = 0.045
const LEAP: float = 4.0

## Fuego por ventana: Vector2i(columna, fila) -> {heat, t}.
var fires: Dictionary = {}
var round_i: int = 0
var spreads: int = 0
var out: int = 0
var tank: float = 1.0
var dry: bool = false
var rng := RandomNumberGenerator.new()


func _init(seed_v: int) -> void:
	rng.seed = seed_v
	light()


func rounds() -> int:
	return START.size()


func done() -> bool:
	return round_i >= rounds()


func light() -> void:
	fires.clear()
	while fires.size() < START[round_i]:
		fires[Vector2i(rng.randi_range(0, COLS - 1), rng.randi_range(0, ROWS - 1))] = {"heat": rng.randf_range(0.5, 0.8), "t": 0.0}


## Avanza dt segundos echando agua a `aim` (o a ninguna). Devuelve las ventanas que se apagan.
func step(dt: float, aim: Vector2i, spraying: bool) -> Array[Vector2i]:
	var gone: Array[Vector2i] = []
	if spraying and tank > 0.0 and not dry:
		tank = maxf(0.0, tank - dt * 0.13)
		dry = tank <= 0.0
	else:
		spraying = false
		tank = minf(1.0, tank + dt * 0.3)
		dry = dry and tank < 0.3
	for q: Vector2i in fires.keys():
		var e: Dictionary = fires[q]
		if spraying and q == aim:
			e["heat"] = float(e["heat"]) - COOL * dt
			e["t"] = 0.0
			if float(e["heat"]) <= 0.0:
				gone.append(q)
				fires.erase(q)
				out += 1
			continue
		e["heat"] = minf(1.0, float(e["heat"]) + GROW * dt)
		if float(e["heat"]) >= 1.0:
			e["t"] = float(e["t"]) + dt
			if float(e["t"]) >= LEAP:
				e["t"] = 0.0
				_leap(q)
	return gone


func _leap(q: Vector2i) -> void:
	var free: Array[Vector2i] = []
	for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
		var n: Vector2i = q + d
		if n.x >= 0 and n.x < COLS and n.y >= 0 and n.y < ROWS and not fires.has(n):
			free.append(n)
	if not free.is_empty():
		fires[free[rng.randi_range(0, free.size() - 1)]] = {"heat": 0.35, "t": 0.0}
		spreads += 1


func clear() -> bool:
	return fires.is_empty()


func next_round() -> void:
	round_i += 1
	tank = 1.0
	dry = false
	if not done():
		light()


func stars() -> int:
	if done():
		return 3 if spreads <= 2 else 2
	return 1 if round_i >= 1 else 0
