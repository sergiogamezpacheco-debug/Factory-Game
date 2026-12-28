class_name MachineJob
extends RefCounted
## Práctica de la escuela: el maestro enseña el orden de los mandos de una máquina y hay que repetirlo.

const PADS: int = 4
const LENGTHS: Array[int] = [3, 4, 5, 6]

var round_i: int = 0
var seq: Array[int] = []
var at: int = 0
var errors: int = 0
var rng := RandomNumberGenerator.new()


func _init(seed_v: int) -> void:
	rng.seed = seed_v
	_make()


func _make() -> void:
	seq.clear()
	at = 0
	while seq.size() < LENGTHS[round_i]:
		var n: int = rng.randi_range(0, PADS - 1)
		# Nunca tres veces seguidas el mismo
		if seq.size() >= 2 and seq[-1] == n and seq[-2] == n:
			continue
		seq.append(n)


func done() -> bool:
	return round_i >= LENGTHS.size()


## Toca un mando: "mal" (vuelve a empezar la serie), "bien" o "serie" (completada).
func press(pad: int) -> String:
	if pad != seq[at]:
		errors += 1
		at = 0
		return "mal"
	at += 1
	if at < seq.size():
		return "bien"
	round_i += 1
	if not done():
		_make()
	return "serie"


func stars() -> int:
	if done():
		return 3 if errors <= 1 else 2
	return 1 if round_i >= 2 else 0
