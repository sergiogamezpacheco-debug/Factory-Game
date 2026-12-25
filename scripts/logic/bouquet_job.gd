class_name BouquetJob
extends RefCounted
## Ramos y centros según encargo: cuántas flores de cada, el papel y el lazo. Un fallo no tira el ramo, pero lo estropea.

const FLOWERS: Array[String] = ["rosa", "tulipan", "girasol", "margarita", "lavanda", "orquidea"]
const RECIPES: Dictionary = {
	"ramo_rosas": [["rosa", 5], ["margarita", 2]],
	"ramo_campo": [["margarita", 4], ["girasol", 2], ["lavanda", 2]],
	"ramo_novia": [["rosa", 3], ["orquidea", 3], ["margarita", 3]],
	"centro": [["tulipan", 3], ["orquidea", 2], ["girasol", 3]],
}

var id: String = ""
var rounds: int = 4
var round_i: int = 0
var want: Array = []
var got: Dictionary = {}
var paper: int = 0
var mistakes: int = 0
var turn: float = 0.0
var good: int = 0
var perfect: int = 0
var rng := RandomNumberGenerator.new()


func _init(seed_value: int, product_id: String, n: int) -> void:
	rng.seed = seed_value
	id = product_id
	rounds = maxi(1, n)
	begin()


## Encargo nuevo: la receta del producto con alguna flor cambiada de cantidad.
func begin() -> void:
	want = (RECIPES[id] as Array).duplicate(true)
	var a: int = rng.randi_range(0, want.size() - 1)
	want[a][1] = maxi(1, int(want[a][1]) + rng.randi_range(-1, 1))
	got = {}
	paper = rng.randi_range(0, 2)
	mistakes = 0
	turn = 0.0


func need(f: String) -> int:
	for w: Array in want:
		if str(w[0]) == f:
			return int(w[1])
	return 0


## Flores que se ofrecen: las del encargo y otras que no lleva.
func offer() -> Array[String]:
	var out: Array[String] = []
	for w: Array in want:
		out.append(str(w[0]))
	for f: String in FLOWERS:
		if out.size() < 4 and not out.has(f):
			out.append(f)
	out.sort()
	return out


func add(f: String) -> bool:
	if int(got.get(f, 0)) >= need(f):
		mistakes += 1
		return false
	got[f] = int(got.get(f, 0)) + 1
	return true


func full() -> bool:
	for w: Array in want:
		if int(got.get(w[0], 0)) < int(w[1]):
			return false
	return true


func wrap(p: int) -> bool:
	if p != paper:
		mistakes += 1
		return false
	return true


## Atar el lazo dando vueltas con el dedo. Devuelve true al terminar.
func tie(rad: float) -> bool:
	turn += absf(rad)
	return turn >= TAU * 1.6


## Cierra el ramo: "perfecto", "bien" o "mal".
func finish() -> String:
	round_i += 1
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
