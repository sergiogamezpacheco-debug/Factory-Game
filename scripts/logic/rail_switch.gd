class_name RailSwitch
extends RefCounted
## Guardagujas: los vagones bajan por la vía principal y en la aguja toman la vía elegida.
## Cada vagón debe acabar en la vía de su color.

const TRACKS: int = 3
const START: float = 0.0
## Punto de la aguja y final del recorrido (en metros por la vía).
const JUNCTION: float = 9.0
const FINISH: float = 17.0

## {color: 0-2, d: float, track: -1 hasta pasar la aguja}
var wagons: Array[Dictionary] = []
var queue: Array[int] = []
var track: int = 1
var good: int = 0
var bad: int = 0
var speed: float = 2.6
var gap: float = 3.6
## Multiplicador de tiempo (pruebas automáticas).
var time_scale: float = 1.0
var total: int = 0


func _init(seed_value: int, count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	total = count
	for i: int in count:
		queue.append(rng.randi_range(0, TRACKS - 1))


func set_track(t: int) -> void:
	track = clampi(t, 0, TRACKS - 1)


## Avanza los vagones. Devuelve los sucesos: [{type: "aguja"|"fin", ok, wagon}].
func step(dt: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	dt *= time_scale
	if not queue.is_empty() and (wagons.is_empty() or float(wagons[-1]["d"]) >= gap):
		wagons.append({"color": queue.pop_front(), "d": START, "track": -1})
	for w: Dictionary in wagons.duplicate():
		w["d"] = float(w["d"]) + speed * dt
		if int(w["track"]) < 0 and float(w["d"]) >= JUNCTION:
			w["track"] = track
			var ok: bool = track == int(w["color"])
			if ok:
				good += 1
			else:
				bad += 1
			speed = minf(speed + 0.12, 5.0)
			out.append({"type": "aguja", "ok": ok, "wagon": w})
		elif float(w["d"]) >= FINISH:
			wagons.erase(w)
			out.append({"type": "fin", "ok": int(w["track"]) == int(w["color"]), "wagon": w})
	return out


## Próximo vagón que llegará a la aguja ({} si no queda).
func next_wagon() -> Dictionary:
	for w: Dictionary in wagons:
		if int(w["track"]) < 0:
			return w
	return {}


func done() -> bool:
	return good + bad >= total


func stars() -> int:
	if bad == 0 and done():
		return 3
	return 2 if bad <= 2 and done() else 1
