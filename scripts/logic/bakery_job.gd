class_name BakeryJob
extends RefCounted
## Reglas de la panadería: masas que se pliegan al ritmo y panes que se sacan del horno en su punto.

const FOLDS: int = 4
const BATCH: int = 3
## Franja verde del horno.
const LO: float = 0.6
const HI: float = 0.8

## Lo que pide cada cliente, en orden.
var wants: Array[String] = []
var batch: int = 0
var folds: Array[float] = []
## Panes en el horno: {id, t, v, out, q}.
var oven: Array[Dictionary] = []
## Servido: [{id, q}].
var served: Array = []
var rng := RandomNumberGenerator.new()


func _init(seed_v: int, menu: Array[String], n: int) -> void:
	rng.seed = seed_v
	for i: int in n:
		wants.append(menu[rng.randi_range(0, menu.size() - 1)])


func batches() -> int:
	return ceili(float(wants.size()) / BATCH)


func done() -> bool:
	return batch >= batches()


## Panes que salen de la masa actual.
func items() -> Array[String]:
	var out: Array[String] = []
	for i: int in range(batch * BATCH, mini(wants.size(), (batch + 1) * BATCH)):
		out.append(wants[i])
	return out


## `off` = segundos de error respecto al golpe. 1 = clavado.
static func fold_quality(off: float) -> float:
	var e: float = absf(off)
	return 1.0 if e < 0.13 else (0.7 if e < 0.27 else 0.3)


## Un pliegue. Devuelve su calidad; al cuarto la masa pasa al horno.
func fold(off: float, right_way: bool = true) -> float:
	var q: float = fold_quality(off) if right_way else 0.2
	folds.append(q)
	return q


func kneaded() -> bool:
	return folds.size() >= FOLDS


func dough_quality() -> float:
	var t: float = 0.0
	for q: float in folds:
		t += q
	return t / maxf(1.0, folds.size())


func load_oven() -> void:
	oven.clear()
	for id: String in items():
		oven.append({"id": id, "t": 0.0, "v": rng.randf_range(0.105, 0.2), "out": false, "q": 0.0})


static func bake_quality(t: float) -> float:
	if t >= LO and t <= HI:
		return 1.0
	if t < LO:
		return 0.6 if t > LO - 0.14 else 0.2
	return 0.6 if t < HI + 0.1 else 0.1


## Avanza el horno. Devuelve los panes que se acaban de quemar.
func bake(dt: float) -> Array[int]:
	var burnt: Array[int] = []
	for i: int in oven.size():
		var o: Dictionary = oven[i]
		if bool(o["out"]):
			continue
		o["t"] = float(o["t"]) + dt * float(o["v"])
		if float(o["t"]) >= 1.0:
			take(i)
			burnt.append(i)
	return burnt


## Saca un pan. Devuelve la calidad del horneado.
func take(i: int) -> float:
	var o: Dictionary = oven[i]
	if bool(o["out"]):
		return 0.0
	var b: float = bake_quality(float(o["t"]))
	o["out"] = true
	o["q"] = lerpf(dough_quality(), b, 0.6)
	served.append({"id": o["id"], "q": o["q"]})
	return b


func oven_empty() -> bool:
	return oven.all(func(o: Dictionary) -> bool: return bool(o["out"]))


func next_batch() -> void:
	batch += 1
	folds.clear()
	oven.clear()


func quality() -> float:
	var t: float = 0.0
	for s: Dictionary in served:
		t += float(s["q"])
	return t / maxf(1.0, served.size())
