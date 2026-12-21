class_name CustomsCheck
extends RefCounted
## Aduana: comparar la declaración con lo que se ve en el contenedor (contenido del escáner, peso,
## número y precinto). Si algo no coincide se retiene; si todo cuadra, se sella.

const GOODS: Array[String] = ["Zumos", "Galletas", "Caramelos", "Chocolate", "Peluches", "Puzles", "Bloques", "Conservas"]
const COUNTRIES: Array[String] = ["Portugal", "Francia", "Italia", "Países Bajos", "Alemania", "Marruecos", "Irlanda"]
const FAULTS: Array[String] = ["contenido", "peso", "numero", "precinto"]

## {goods, seen, weight, real, number, painted, sealed, country, fault}
var items: Array[Dictionary] = []
var index: int = 0
var mistakes: int = 0
var retained: int = 0


func _init(seed_value: int, count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i: int in count:
		var g: String = GOODS[rng.randi_range(0, GOODS.size() - 1)]
		var w: int = rng.randi_range(8, 24) * 100
		var num: String = "SF%d%s" % [rng.randi_range(100, 999), "ABCDEFGH"[rng.randi_range(0, 7)]]
		var it: Dictionary = {"goods": g, "seen": g, "weight": w, "real": w, "number": num, "painted": num, "sealed": true,
				"country": COUNTRIES[rng.randi_range(0, COUNTRIES.size() - 1)], "fault": ""}
		if rng.randf() < 0.42 or (i == count - 1 and not _any_fault()):
			var k: String = FAULTS[rng.randi_range(0, FAULTS.size() - 1)]
			it["fault"] = k
			match k:
				"contenido":
					it["seen"] = GOODS[(GOODS.find(g) + rng.randi_range(1, GOODS.size() - 1)) % GOODS.size()]
				"peso":
					it["real"] = w + rng.randi_range(3, 7) * 100
				"numero":
					it["painted"] = num.substr(0, 4) + ("Z" if num.substr(4, 1) != "Z" else "Y") + num.substr(5)
				"precinto":
					it["sealed"] = false
		items.append(it)


func _any_fault() -> bool:
	for it: Dictionary in items:
		if str(it["fault"]) != "":
			return true
	return false


func current() -> Dictionary:
	return items[index] if index < items.size() else {}


## accept: sellar; si no, retener. Devuelve true si la decisión es correcta.
func decide(accept: bool) -> bool:
	var it: Dictionary = current()
	if it.is_empty():
		return false
	var ok: bool = accept == (str(it["fault"]) == "")
	if not ok:
		mistakes += 1
	elif not accept:
		retained += 1
	index += 1
	return ok


func done() -> bool:
	return index >= items.size()


func stars() -> int:
	if not done():
		return 1
	if mistakes == 0:
		return 3
	return 2 if mistakes <= 2 else 1
