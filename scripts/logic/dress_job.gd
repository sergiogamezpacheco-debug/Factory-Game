class_name DressJob
extends RefCounted
## Reglas de la tienda de ropa: recordar el conjunto de la foto y montarlo prenda a prenda.

const ROWS: Array[String] = ["cabeza", "arriba", "abajo", "pies"]
const SHAPES: Dictionary = {
	"cabeza": ["gorra", "gorro", "sombrero", "lazo"],
	"arriba": ["camiseta", "sudadera", "abrigo", "rayas"],
	"abajo": ["vaquero", "corto", "falda", "chandal"],
	"pies": ["deportivas", "botas", "zapatos", "sandalias"]}
const COLORS: Array[String] = ["e8494f", "2f74d8", "ffc21f", "3fae6a", "ff7fb0", "8d62e0", "33405f", "f4f4f4"]
const CHOICES: int = 4
const PEEK: float = 0.15

var wants: Array[String] = []
var client: int = 0
## Conjunto de la foto y opciones de cada fila: [forma, color].
var target: Dictionary = {}
var options: Dictionary = {}
var chosen: Dictionary = {}
var peeks: int = 0
var served: Array = []
var rng := RandomNumberGenerator.new()


func _init(seed_v: int, menu: Array[String], n: int) -> void:
	rng.seed = seed_v
	for i: int in n:
		wants.append(menu[rng.randi_range(0, menu.size() - 1)])
	next_look()


func done() -> bool:
	return client >= wants.size()


func next_look() -> void:
	target.clear()
	options.clear()
	peeks = 0
	for r: String in ROWS:
		var pool: Array = []
		for s: String in SHAPES[r]:
			for col: String in COLORS:
				pool.append([s, col])
		for i: int in range(pool.size() - 1, 0, -1):
			var j: int = rng.randi_range(0, i)
			var t: Array = pool[i]
			pool[i] = pool[j]
			pool[j] = t
		var list: Array = [pool[0]]
		# Una trampa comparte la forma y otra el color
		for test: Callable in [func(e: Array) -> bool: return e[0] == list[0][0] and e[1] != list[0][1], func(e: Array) -> bool: return e[0] != list[0][0] and e[1] == list[0][1], func(e: Array) -> bool: return e[0] != list[0][0] and e[1] != list[0][1]]:
			for e: Array in pool:
				if test.call(e) and not list.has(e):
					list.append(e)
					break
		target[r] = list[0]
		var at: int = rng.randi_range(0, CHOICES - 1)
		var first: Array = list.pop_front()
		list.insert(at, first)
		options[r] = list
		chosen[r] = (at + rng.randi_range(1, CHOICES - 1)) % CHOICES


func look() -> Dictionary:
	var out: Dictionary = {}
	for r: String in ROWS:
		out[r] = options[r][int(chosen[r])]
	return out


func turn(row: String, step: int) -> void:
	chosen[row] = posmod(int(chosen[row]) + step, CHOICES)


func right() -> int:
	var n: int = 0
	for r: String in ROWS:
		n += 1 if options[r][int(chosen[r])] == target[r] else 0
	return n


## Entrega el conjunto. Devuelve cuántas prendas acierta.
func deliver() -> int:
	var n: int = right()
	served.append({"id": wants[client], "q": clampf(n / 4.0 - peeks * PEEK, 0.1, 1.0)})
	client += 1
	if not done():
		next_look()
	return n


func quality() -> float:
	var t: float = 0.0
	for s: Dictionary in served:
		t += float(s["q"])
	return t / maxf(1.0, served.size())
