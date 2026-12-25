class_name CafeShift
extends RefCounted
## Un turno en la barra: clientes con comanda y paciencia, preparación de cada artículo y propinas.
## La pantalla (CafeShiftScreen) dibuja y traduce los gestos a estas llamadas.

signal arrived(slot: int)
signal left(slot: int, angry: bool)

var level: int = 1
var slots: Array[Dictionary] = []
var total: int = 0
var come: int = 0
var served: int = 0
var lost: int = 0
var items: Array[Dictionary] = []
var tips: float = 0.0
var combo: int = 0
var best_combo: int = 0
var patience: float = 45.0
var _gap: float = 0.0
var rng := RandomNumberGenerator.new()


func _init(seed_value: int, cafe_level: int, clients: int) -> void:
	rng.seed = seed_value
	level = cafe_level
	total = clients
	var sh: Dictionary = Cafe.cfg()["shift"]
	patience = float(sh["patience"])
	for i: int in (2 if level < 3 else 3):
		slots.append({})


# ---------------------------------------------------------------- comandas
## Un artículo pedido, con todos sus detalles.
func random_item(id: String) -> Dictionary:
	var o: Dictionary = Cafe.cfg()["options"]
	match id:
		"donut":
			return {"id": id, "glaze": rng.randi_range(0, (o["glazes"] as Array).size() - 1), "top": rng.randi_range(0, (o["tops"] as Array).size() - 1)}
		"coffee":
			return {"id": id, "kind": rng.randi_range(0, (o["coffees"] as Array).size() - 1)}
		"drink":
			return {"id": id, "drink": rng.randi_range(0, (o["drinks"] as Array).size() - 1), "ice": rng.randi_range(0, 3), "lemon": rng.randf() < 0.5}
		"shake":
			var n: int = (o["fruits"] as Array).size()
			var a: int = rng.randi_range(0, n - 1)
			return {"id": id, "a": a, "b": (a + rng.randi_range(1, n - 1)) % n, "cream": rng.randf() < 0.5}
	var m: int = (o["slush"] as Array).size()
	var s: int = rng.randi_range(0, m - 1)
	return {"id": "slush", "a": s, "b": (s + rng.randi_range(1, m - 1)) % m}


func _client() -> Dictionary:
	var m: Array[String] = Cafe.menu(level)
	var n: int = rng.randi_range(1, 2 if level < 4 else 3)
	# Los dos primeros piden una sola cosa: sirven para coger el ritmo
	if come < 2:
		n = 1
	var list: Array = []
	for i: int in n:
		var it: Dictionary = random_item(m[rng.randi_range(0, m.size() - 1)])
		it["done"] = false
		it["q"] = 0.0
		list.append(it)
	var pat: float = patience + 12.0 * (n - 1)
	# Que no haya dos iguales a la vez
	var look: int = rng.randi_range(0, 5)
	while slots.any(func(s: Dictionary) -> bool: return not s.is_empty() and int(s["look"]) == look):
		look = (look + 1) % 6
	return {"items": list, "patience": pat, "max": pat, "look": look}


func tick(dt: float, working: int = -1) -> void:
	_gap = maxf(0.0, _gap - dt)
	for i: int in slots.size():
		var s: Dictionary = slots[i]
		if s.is_empty():
			if come < total and _gap <= 0.0:
				slots[i] = _client()
				come += 1
				_gap = 1.4
				arrived.emit(i)
			continue
		# Al que estás atendiendo se le hace más corta la espera
		s["patience"] = float(s["patience"]) - dt * (0.45 if i == working else 1.0)
		if float(s["patience"]) <= 0.0:
			slots[i] = {}
			lost += 1
			combo = 0
			left.emit(i, true)


func mood(i: int) -> float:
	if slots[i].is_empty():
		return 0.0
	return clampf(float(slots[i]["patience"]) / float(slots[i]["max"]), 0.0, 1.0)


## Siguiente artículo sin servir del cliente (-1 = ninguno).
func next_item(i: int) -> int:
	if slots[i].is_empty():
		return -1
	for k: int in (slots[i]["items"] as Array).size():
		if not bool(slots[i]["items"][k]["done"]):
			return k
	return -1


## Entrega un artículo con calidad q (0-1). Devuelve la propina si el cliente ya lo tiene todo, o -1.
func serve(i: int, k: int, q: float) -> float:
	if slots[i].is_empty():
		return -1.0
	var it: Dictionary = slots[i]["items"][k]
	it["done"] = true
	it["q"] = clampf(q, 0.0, 1.0)
	items.append({"id": it["id"], "q": it["q"]})
	combo = combo + 1 if q >= 0.95 else 0
	best_combo = maxi(best_combo, combo)
	if next_item(i) >= 0:
		return -1.0
	var base: float = 0.0
	var avg: float = 0.0
	for x: Dictionary in slots[i]["items"]:
		base += float(Cafe.item(str(x["id"]))["price"])
		avg += float(x["q"])
	avg /= float((slots[i]["items"] as Array).size())
	var tip: float = base * float(Cafe.cfg()["shift"]["tip"]) * avg * mood(i) * (1.0 + minf(0.5, combo * 0.1))
	tips += tip
	served += 1
	slots[i] = {}
	_gap = maxf(_gap, 0.8)
	left.emit(i, false)
	return tip


func done() -> bool:
	return come >= total and slots.all(func(s: Dictionary) -> bool: return s.is_empty())


func quality() -> float:
	var t: float = 0.0
	for x: Dictionary in items:
		t += float(x["q"])
	return t / maxf(1.0, items.size())


func stars() -> int:
	var rate: float = float(served) / maxf(1.0, float(served + lost + (total - come)))
	if rate >= 0.85 and quality() >= 0.8:
		return 3
	return 2 if rate >= 0.6 and quality() >= 0.55 else 1


# ---------------------------------------------------------------- calidad de cada artículo
## Niveles de la taza a los que hay que parar cada ingrediente: [[ingrediente, nivel], …].
static func coffee_steps(kind: int) -> Array:
	var out: Array = []
	var acc: float = 0.0
	for s: Array in Cafe.cfg()["options"]["coffees"][kind]["mix"]:
		acc += float(s[1])
		out.append([str(s[0]), acc])
	return out


## Penalización por pasarse o quedarse corto en un nivel (0 = clavado).
static func pour_penalty(v: float, target: float) -> float:
	var d: float = absf(v - target)
	return 0.0 if d <= 0.05 else (0.12 if d <= 0.1 else 0.35)


## Granizado: capas [[sabor, cantidad], …] contra las dos mitades pedidas.
static func slush_quality(layers: Array, a: int, b: int) -> float:
	if layers.is_empty():
		return 0.0
	var amt: Dictionary = {}
	for l: Array in layers:
		amt[int(l[0])] = float(amt.get(int(l[0]), 0.0)) + float(l[1])
	var q: float = 1.0
	q -= 1.6 * maxf(0.0, absf(float(amt.get(a, 0.0)) - 0.5) - 0.08)
	q -= 1.6 * maxf(0.0, absf(float(amt.get(b, 0.0)) - 0.5) - 0.08)
	if int(layers[0][0]) != a:
		q -= 0.25
	return clampf(q, 0.0, 1.0)


## Bebida: hielos y limón pedidos.
static func drink_quality(o: Dictionary, ice: int, lemon: bool, wrong: int) -> float:
	return clampf(1.0 - absi(int(o["ice"]) - ice) * 0.2 - (0.25 if lemon != bool(o["lemon"]) else 0.0) - wrong * 0.25, 0.0, 1.0)
