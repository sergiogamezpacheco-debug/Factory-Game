class_name GrillJob
extends RefCounted
## Reglas del food truck: carne que se gira y se saca en su punto, y hamburguesas que se montan capa a capa.

const ROUND: int = 3
const LO: float = 0.6
const HI: float = 0.84
const FILLINGS: Array[String] = ["lettuce", "tomato", "cheese"]

## Comandas: {layers: capas de abajo arriba sin el pan de abajo, extras: patatas y refresco}.
var tickets: Array[Dictionary] = []
var round_i: int = 0
## Carnes de esta tanda: {side, t, v, q, out}.
var patties: Array[Dictionary] = []
var ready_q: Array[float] = []
## Hamburguesa en marcha.
var ticket_i: int = 0
var layer_i: int = 0
var extras_left: Array = []
var lean: float = 0.0
var q_sum: float = 0.0
var q_n: int = 0
var served: Array = []
var qualities: Array[float] = []
var rng := RandomNumberGenerator.new()


func _init(seed_v: int, level: int, n: int) -> void:
	rng.seed = seed_v
	for i: int in n:
		tickets.append(_ticket(level, i))
	_start_round()


func _ticket(level: int, i: int) -> Dictionary:
	var fill: Array[String] = FILLINGS.duplicate()
	for k: int in 3:
		var j: int = rng.randi_range(k, 2)
		var t: String = fill[k]
		fill[k] = fill[j]
		fill[j] = t
	var layers: Array[String] = []
	var n: int = 1 if i == 0 else rng.randi_range(1, 2)
	if rng.randf() < 0.5:
		layers.append(fill[0])
		layers.append("patty")
	else:
		layers.append("patty")
		layers.append(fill[0])
	if n > 1:
		layers.append(fill[1])
	if level >= 3 and i % 2 == 1:
		layers.append("patty")
	layers.append("bun_top")
	var extras: Array[String] = []
	if level >= 2 and rng.randf() < 0.6:
		extras.append("patatas")
	if level >= 3 and rng.randf() < 0.5:
		extras.append("refresco")
	return {"layers": layers, "extras": extras}


func rounds() -> int:
	return ceili(float(tickets.size()) / ROUND)


func done() -> bool:
	return ticket_i >= tickets.size()


func _start_round() -> void:
	patties.clear()
	ready_q.clear()
	for i: int in range(round_i * ROUND, mini(tickets.size(), (round_i + 1) * ROUND)):
		for l: String in tickets[i]["layers"]:
			if l == "patty":
				patties.append({"side": 0, "t": 0.0, "v": rng.randf_range(0.17, 0.29), "q": 0.0, "out": false})
	_open_ticket()


func _open_ticket() -> void:
	layer_i = 0
	lean = 0.0
	q_sum = 0.0
	q_n = 0
	extras_left = (tickets[ticket_i]["extras"] as Array).duplicate() if not done() else []


static func side_quality(t: float) -> float:
	if t >= LO and t <= HI:
		return 1.0
	if t < LO:
		return 0.6 if t > LO - 0.14 else 0.25
	return 0.6 if t < HI + 0.09 else 0.1


## Avanza la plancha. Las carnes que se pasan del todo se giran o salen solas (quemadas).
func cook(dt: float) -> Array[int]:
	var burnt: Array[int] = []
	for i: int in patties.size():
		var p: Dictionary = patties[i]
		if bool(p["out"]):
			continue
		p["t"] = float(p["t"]) + dt * float(p["v"])
		if float(p["t"]) >= 1.0:
			turn(i)
			burnt.append(i)
	return burnt


## Gira la carne; a la segunda la saca. Devuelve la calidad de ese lado.
func turn(i: int) -> float:
	var p: Dictionary = patties[i]
	if bool(p["out"]):
		return 0.0
	var q: float = side_quality(float(p["t"]))
	p["q"] = float(p["q"]) + q / 2.0
	p["t"] = 0.0
	if int(p["side"]) == 1:
		p["out"] = true
		ready_q.append(float(p["q"]))
	p["side"] = 1
	return q


func grilled() -> bool:
	return patties.all(func(p: Dictionary) -> bool: return bool(p["out"]))


## Capa que toca ahora ("" si ya está montada).
func want() -> String:
	if done():
		return ""
	var l: Array = tickets[ticket_i]["layers"]
	return str(l[layer_i]) if layer_i < l.size() else ""


static func drop_quality(off: float) -> float:
	var e: float = absf(off)
	if e > 0.62:
		return 0.0
	return 1.0 if e < 0.14 else (0.7 if e < 0.34 else 0.4)


## Suelta la capa `id` a `off` del centro. Devuelve la calidad (0 = se cae y hay que repetir).
func drop(id: String, off: float) -> float:
	var q: float = drop_quality(off) if id == want() else 0.0
	q_sum += q
	q_n += 1
	if q <= 0.0:
		return 0.0
	if id == "patty" and not ready_q.is_empty():
		q_sum += float(ready_q.pop_front())
		q_n += 1
	lean += off
	layer_i += 1
	return q


func add_extra(id: String) -> bool:
	if not extras_left.has(id):
		q_n += 1
		return false
	extras_left.erase(id)
	return true


func ticket_ready() -> bool:
	return want() == "" and extras_left.is_empty() and not done()


## Entrega la comanda. Devuelve su calidad.
func deliver() -> float:
	var q: float = clampf(q_sum / maxf(1.0, q_n), 0.0, 1.0)
	served.append({"id": "burger", "q": q})
	for e: String in tickets[ticket_i]["extras"]:
		served.append({"id": e, "q": 1.0})
	qualities.append(q)
	ticket_i += 1
	if not done() and ticket_i % ROUND == 0:
		round_i += 1
		_start_round()
	else:
		_open_ticket()
	return q


func quality() -> float:
	var t: float = 0.0
	for q: float in qualities:
		t += q
	return t / maxf(1.0, qualities.size())
