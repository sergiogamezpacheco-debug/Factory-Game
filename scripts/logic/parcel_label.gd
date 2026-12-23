class_name ParcelLabel
extends RefCounted
## Etiqueta de envío: cliente, destino, trato que necesita el contenido y número de caja.
## Para sellar bien la caja hay que elegir la correcta entre tres casi iguales.

const CITIES: Array[String] = ["Málaga", "Sevilla", "Granada", "Madrid", "Valencia", "Bilbao", "Zaragoza", "Murcia"]
const CARE_NAMES: Dictionary = {"frio": "FRÍO", "fragil": "FRÁGIL", "normal": "NORMAL"}
const CARE_COLORS: Dictionary = {"frio": Color("2f8fe0"), "fragil": Color("e8494f"), "normal": Color("7a869f")}


## Destino fijo de cada cliente (los de barco y tren salen por el puerto o la terminal).
static func city(order: Dictionary) -> String:
	if bool(order.get("export", false)):
		return "Puerto"
	if bool(order.get("rail", false)):
		return "Terminal"
	return CITIES[absi(str(order["client"]).hash()) % CITIES.size()]


## Trato del contenido: si algo va en frío, manda el frío; después, lo frágil.
static func care(type: String, kinds: Array) -> String:
	var out: String = "normal"
	for k: int in kinds:
		var c: String = str(Catalog.product(k, type).get("care", "normal"))
		if c == "frio":
			return "frio"
		if c == "fragil":
			out = c
	return out


## Tres etiquetas mezcladas; solo una coincide en todo: [{client, city, care, box, boxes, ok}].
static func options(rng: RandomNumberGenerator, good: Dictionary, clients: Array) -> Array[Dictionary]:
	var ways: Array[String] = ["city", "care", "client"]
	if int(good["boxes"]) > 1:
		ways.append("box")
	for i: int in range(ways.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: String = ways[i]
		ways[i] = ways[j]
		ways[j] = t
	var out: Array[Dictionary] = []
	var right: Dictionary = good.duplicate()
	right["ok"] = true
	out.append(right)
	for i: int in 2:
		var bad: Dictionary = good.duplicate()
		bad["ok"] = false
		match ways[i]:
			"city":
				bad["city"] = _other(rng, CITIES, str(good["city"]))
			"care":
				bad["care"] = _other(rng, CARE_NAMES.keys(), str(good["care"]))
			"client":
				bad["client"] = _other(rng, clients, str(good["client"]))
			"box":
				bad["box"] = int(good["box"]) % int(good["boxes"]) + 1
		out.append(bad)
	out.insert(rng.randi_range(0, 2), out.pop_front())
	return out


static func _other(rng: RandomNumberGenerator, list: Array, no: String) -> String:
	var rest: Array = list.filter(func(v: Variant) -> bool: return str(v) != no)
	return str(rest[rng.randi_range(0, rest.size() - 1)])
