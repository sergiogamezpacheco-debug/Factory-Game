class_name PuzzleSession
extends RefCounted
## Una partida de un puesto: objetivos por tipo, movimientos y tiempo.

var board: MatchBoard
var targets: Array[int] = []
var sorted: Array[int] = [0, 0, 0, 0]
var moves_left: int
var time_left: float
var stock_limit: int
var hints: int = 2
var shuffles: int = 1
var cascades: int = 0


func _init(target_per_kind: int, moves: int, seconds: float, stock: int, seed_value: int = 0) -> void:
	board = MatchBoard.new(seed_value)
	for i: int in MatchBoard.KINDS:
		targets.append(target_per_kind)
	moves_left = moves
	time_left = seconds
	stock_limit = stock


func total_sorted() -> int:
	var t: int = 0
	for v: int in sorted:
		t += v
	return t


## Suma lo retirado a los contenedores.
func apply(step: Dictionary) -> void:
	for r: Dictionary in step["removed"]:
		var k: int = r["kind"]
		if k < MatchBoard.KINDS:
			sorted[k] += 1


## Unidades que cuentan para el puesto: lo que supera el objetivo vuelve a la cinta.
func credited(kind: int) -> int:
	return mini(sorted[kind], targets[kind])


func total_credited() -> int:
	var t: int = 0
	for k: int in targets.size():
		t += credited(k)
	return t


func targets_met() -> bool:
	for i: int in targets.size():
		if sorted[i] < targets[i]:
			return false
	return true


func is_over() -> bool:
	return targets_met() or moves_left <= 0 or time_left <= 0.0


func stars() -> int:
	if not targets_met():
		return 0
	if moves_left >= 8:
		return 3
	return 2 if moves_left >= 4 else 1
