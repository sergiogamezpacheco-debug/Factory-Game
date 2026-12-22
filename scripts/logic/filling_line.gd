class_name FillingLine
extends RefCounted
## Producción: llenar cada envase hasta la marca (mantener y soltar) y taparlo a tiempo.

const PERFECT: float = 0.035
const GOOD: float = 0.08
const CAP_PERFECT: float = 0.12
const CAP_GOOD: float = 0.26

var target: int = 10
## Unidades buenas de cada producto.
var good: Array[int] = [0, 0, 0, 0]
## Productos que pueden salir en la línea.
var pool: Array[int] = [0, 1, 2, 3]
var perfect: int = 0
var rejects: int = 0
var used: int = 0
var index: int = 0
var kind: int = 0
var level: float = 0.0
var rate: float = 0.4
var target_level: float = 0.8
## Multiplicador de velocidad (solo para pruebas automáticas en equipos lentos).
var speed: float = 1.0
var rng := RandomNumberGenerator.new()


func _init(seed_value: int, bottles: int = 10, kinds: Array[int] = [0, 1, 2, 3]) -> void:
	rng.seed = seed_value
	pool = kinds
	target = bottles
	begin()


func begin() -> void:
	kind = pool[rng.randi_range(0, pool.size() - 1)]
	level = 0.0
	rate = rng.randf_range(0.36, 0.5) * (1.0 + index * 0.035)
	target_level = rng.randf_range(0.68, 0.86)


## Devuelve true si se ha desbordado.
func pour(dt: float) -> bool:
	level = minf(level + rate * speed * dt, 1.05)
	return level >= 1.0


func judge_fill() -> String:
	if level >= 1.0:
		return "derrame"
	var d: float = level - target_level
	if absf(d) <= PERFECT:
		return "perfecto"
	if absf(d) <= GOOD:
		return "bien"
	return "falta" if d < 0.0 else "sobra"


func judge_cap(offset: float) -> String:
	if absf(offset) <= CAP_PERFECT:
		return "perfecto"
	return "bien" if absf(offset) <= CAP_GOOD else "torcido"


## Cierra el envase actual. Devuelve true si es válido.
func finish(fill_result: String, cap_result: String) -> bool:
	used += 1
	index += 1
	var ok: bool = fill_result in ["perfecto", "bien"] and cap_result != "torcido"
	if ok:
		Company.add_at(good, kind, 1)
		if fill_result == "perfecto" and cap_result == "perfecto":
			perfect += 1
	else:
		rejects += 1
	return ok


func good_total() -> int:
	var n: int = 0
	for v: int in good:
		n += v
	return n


func done() -> bool:
	return good_total() >= target


func stars() -> int:
	if rejects == 0 and perfect >= int(target * 0.6):
		return 3
	return 2 if rejects <= 2 else 1
