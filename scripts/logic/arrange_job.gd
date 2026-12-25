class_name ArrangeJob
extends RefCounted
## Arreglar plantas: cortar solo las hojas secas y pulverizar hasta la franja verde.

const LO: float = 0.62
const HI: float = 0.86

var rounds: int = 4
var round_i: int = 0
var leaves: Array[Dictionary] = []
var mistakes: int = 0
var mist: float = 0.0
var good: int = 0
var perfect: int = 0
var rng := RandomNumberGenerator.new()


func _init(seed_value: int, n: int) -> void:
	rng.seed = seed_value
	rounds = maxi(1, n)
	begin()


func begin() -> void:
	leaves.clear()
	mistakes = 0
	mist = 0.0
	var n: int = int(Catalog.data()["arrange"]["leaves"])
	for i: int in n:
		leaves.append({"dry": i < n / 2 + 1, "cut": false})
	for i: int in range(n - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: Dictionary = leaves[i]
		leaves[i] = leaves[j]
		leaves[j] = t


## Corta una hoja. Devuelve true si estaba seca.
func cut(i: int) -> bool:
	if bool(leaves[i]["cut"]):
		return true
	leaves[i]["cut"] = true
	if not bool(leaves[i]["dry"]):
		mistakes += 1
		return false
	return true


func dry_left() -> int:
	return leaves.filter(func(l: Dictionary) -> bool: return bool(l["dry"]) and not bool(l["cut"])).size()


func finish() -> String:
	round_i += 1
	if mist < LO or mist > HI:
		mistakes += 1
	if mistakes == 0:
		perfect += 1
		good += 1
		return "perfecto"
	if mistakes <= 2:
		good += 1
		return "bien"
	return "mal"


func done() -> bool:
	return round_i >= rounds


func stars() -> int:
	if good >= rounds and perfect * 2 >= rounds:
		return 3
	return 2 if good * 2 >= rounds else 1
