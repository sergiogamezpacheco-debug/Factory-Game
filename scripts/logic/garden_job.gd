class_name GardenJob
extends RefCounted
## Cuidar plantas: cada maceta crece mientras su humedad está en la franja verde. Se secan solas, se
## encharcan si te pasas y a veces les salen bichos u hojas secas, que se quitan con un toque.

const LOW: float = 0.4
const HIGH: float = 0.82
const STAGES: int = 3

signal bloomed(i: int)
signal trouble(i: int, kind: String)

var plants: Array[Dictionary] = []
var good: int = 0
var perfect: int = 0
var rng := RandomNumberGenerator.new()


func _init(seed_value: int, n: int) -> void:
	rng.seed = seed_value
	for i: int in n:
		plants.append({"water": rng.randf_range(0.18, 0.5), "grow": 0.0, "stage": 0, "bad": "", "next": rng.randf_range(5.0, 11.0), "faults": 0, "done": false, "wet": false})


## Avanza el tiempo. `watering` es la maceta que se está regando (-1 = ninguna).
func step(dt: float, watering: int) -> void:
	for i: int in plants.size():
		var p: Dictionary = plants[i]
		if bool(p["done"]):
			continue
		var w: float = float(p["water"])
		w += dt * 0.42 if i == watering else -dt * 0.032
		p["water"] = clampf(w, 0.0, 1.05)
		if w > 0.97 and not bool(p["wet"]):
			p["wet"] = true
			p["faults"] = int(p["faults"]) + 1
			trouble.emit(i, "charco")
		elif w < HIGH:
			p["wet"] = false
		if str(p["bad"]) == "":
			if w >= LOW and w <= HIGH:
				p["grow"] = float(p["grow"]) + dt / 7.0
			elif w < 0.08:
				p["grow"] = maxf(0.0, float(p["grow"]) - dt / 14.0)
			p["next"] = float(p["next"]) - dt
			if float(p["next"]) <= 0.0:
				p["next"] = rng.randf_range(9.0, 16.0)
				p["bad"] = "bicho" if rng.randf() < 0.55 else "hoja"
				trouble.emit(i, str(p["bad"]))
		if float(p["grow"]) >= 1.0:
			p["grow"] = 0.0
			p["stage"] = int(p["stage"]) + 1
			if int(p["stage"]) >= STAGES - 1:
				p["done"] = true
				good += 1
				perfect += 1 if int(p["faults"]) == 0 else 0
			bloomed.emit(i)


## Toque sobre la maceta. Devuelve lo que ha quitado ("" = nada).
func clean(i: int) -> String:
	var b: String = str(plants[i]["bad"])
	plants[i]["bad"] = ""
	return b


func in_green(i: int) -> bool:
	return float(plants[i]["water"]) >= LOW and float(plants[i]["water"]) <= HIGH


func done() -> bool:
	return good >= plants.size()


func progress() -> float:
	var t: float = 0.0
	for p: Dictionary in plants:
		t += 1.0 if bool(p["done"]) else (float(p["stage"]) + float(p["grow"])) / float(STAGES - 1)
	return t / plants.size()


func stars() -> int:
	if good >= plants.size() and perfect * 2 >= plants.size():
		return 3
	return 2 if good * 3 >= plants.size() * 2 else 1
