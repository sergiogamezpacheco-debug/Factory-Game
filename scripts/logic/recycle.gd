class_name Recycle
extends RefCounted
## Residuos y planta de reciclaje (GDD §15-16, propuesta 3).
## Cada unidad de trabajo de una sección deja residuos (cartón, plástico, orgánico, vidrio, metal,
## electrónico) en el contenedor de la fábrica. Sin planta, cuando se llena pasa la recogida
## municipal (cobra poco). Con planta, los camiones llevan los residuos a su almacén; allí se
## clasifican en la cinta (minijuego o clasificador contratado) y lo recuperado se vende.
## Niveles de la planta: 1 cartón/plástico/orgánico · 2 vidrio y metal · 3 calidad (+20 %) ·
## 4 electrónico · 5 tratamiento avanzado.

const MAX_LEVEL: int = 5


static func cfg() -> Dictionary:
	return Catalog.data()["recycle"]


static func types() -> Array:
	return cfg()["types"]


static func type_def(id: String) -> Dictionary:
	for t: Dictionary in types():
		if str(t["id"]) == id:
			return t
	return {}


static func on(c: Company) -> bool:
	return c.level >= int(cfg()["waste_from_level"]) or c.unlock_all


static func ensure(f: Dictionary) -> void:
	if not f.has("waste"):
		f["waste"] = {}


static func waste_total(f: Dictionary) -> float:
	var t: float = 0.0
	for v: Variant in (f.get("waste", {}) as Dictionary).values():
		t += float(v)
	return t


## Residuos que deja una unidad de trabajo de la sección.
static func add_waste(c: Company, f: Dictionary, section: String, units: float = 1.0) -> void:
	if not on(c):
		return
	ensure(f)
	var rates: Dictionary = cfg()["rates"]
	var r: Dictionary = rates.get(section, {})
	if section == "produccion":
		r = (rates["produccion"] as Dictionary).get(str(f["type"]), rates["produccion"]["_"])
	var mult: float = 0.8 if int(f.get("level", 1)) >= 8 else 1.0
	for k: String in r:
		f["waste"][k] = float(f["waste"].get(k, 0.0)) + float(r[k]) * units * mult
	if waste_total(f) >= float(cfg()["factory_capacity"]):
		_full(c, f)


static func _full(c: Company, f: Dictionary) -> void:
	var p: Dictionary = plant_building(c)
	if not p.is_empty() and transfer(c, f, p["recycle"]) > 0:
		return
	var units: int = int(waste_total(f))
	var fee: int = int(ceil(units * float(cfg()["municipal_fee"])))
	c.coins = maxi(0, c.coins - fee)
	f["waste"] = {}
	c.message.emit("Recogida municipal de residuos: -%d monedas. Con una planta de reciclaje los aprovecharías." % fee)


static func plant_building(c: Company) -> Dictionary:
	for b: Dictionary in c.buildings:
		if b.has("recycle"):
			return b
	return {}


static func new_plant() -> Dictionary:
	return {"level": 1, "store": {}, "recovered": {}, "sorter": {}, "carry": 0.0, "transfer_t": 0.0}


static func level_def(p: Dictionary) -> Dictionary:
	return cfg()["levels"][clampi(int(p["level"]) - 1, 0, MAX_LEVEL - 1)]


static func capacity(p: Dictionary) -> int:
	return int(level_def(p)["capacity"])


static func stored(p: Dictionary) -> int:
	var t: int = 0
	for v: Variant in (p["store"] as Dictionary).values():
		t += int(v)
	return t


## La planta sabe tratar este tipo de residuo (si no, va al contenedor de resto).
static func processable(p: Dictionary, type: String) -> bool:
	return int(type_def(type).get("level", 99)) <= int(p["level"])


## Lleva los residuos enteros de una fábrica al almacén de la planta. Devuelve unidades movidas.
static func transfer(c: Company, f: Dictionary, p: Dictionary) -> int:
	ensure(f)
	var room: int = capacity(p) - stored(p)
	var moved: int = 0
	for k: String in (f["waste"] as Dictionary).keys():
		var whole: int = mini(int(floor(float(f["waste"][k]))), room - moved)
		if whole <= 0:
			continue
		f["waste"][k] = float(f["waste"][k]) - whole
		p["store"][k] = int(p["store"].get(k, 0)) + whole
		moved += whole
	if moved > 0:
		c.changed.emit()
	return moved


## Siguientes residuos de la cinta, según lo que hay en el almacén (n como máximo).
static func next_items(p: Dictionary, n: int, rng: RandomNumberGenerator) -> Array[String]:
	var pool: Array[String] = []
	for k: String in (p["store"] as Dictionary).keys():
		for i: int in int(p["store"][k]):
			pool.append(k)
	var out: Array[String] = []
	for i: int in mini(n, pool.size()):
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out


## Contenedor correcto para un residuo: su tipo si la planta lo trata, si no "resto".
static func right_bin(p: Dictionary, type: String) -> String:
	return type if processable(p, type) else "resto"


## Contenedores de la cinta según el nivel de la planta.
static func bins(p: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for t: Dictionary in types():
		if int(t["level"]) <= int(p["level"]):
			out.append(str(t["id"]))
	out.append("resto")
	return out


## Clasifica un residuo del almacén en un contenedor. Devuelve true si acierta.
static func sort_item(c: Company, p: Dictionary, type: String, bin: String) -> bool:
	if int(p["store"].get(type, 0)) <= 0:
		return false
	p["store"][type] = int(p["store"][type]) - 1
	if int(p["store"][type]) <= 0:
		(p["store"] as Dictionary).erase(type)
	var ok: bool = bin == right_bin(p, type)
	if ok and bin != "resto":
		p["recovered"][type] = int(p["recovered"].get(type, 0)) + 1
		c.stat("recycled")
		c.add_xp(int(cfg()["xp_per_unit"]))
	return ok


static func price(p: Dictionary, type: String) -> float:
	return float(type_def(type)["price"]) * float(level_def(p)["price_mult"])


static func recovered_value(p: Dictionary) -> int:
	var v: float = 0.0
	for k: String in (p["recovered"] as Dictionary).keys():
		v += int(p["recovered"][k]) * price(p, k)
	return int(round(v))


static func sell(c: Company, p: Dictionary) -> int:
	var v: int = recovered_value(p)
	if v <= 0:
		return 0
	p["recovered"] = {}
	c.coins += v
	c.stat("coins_sales", v)
	c.stat("recycle_sales", v)
	c.message.emit("Material reciclado vendido: +%d monedas" % v)
	c.changed.emit()
	return v


static func upgrade_cost(p: Dictionary) -> int:
	if int(p["level"]) >= MAX_LEVEL:
		return -1
	return int(cfg()["levels"][int(p["level"])]["cost"])


static func upgrade_block(c: Company, p: Dictionary) -> String:
	if int(p["level"]) >= MAX_LEVEL:
		return "Nivel máximo"
	var nxt: Dictionary = cfg()["levels"][int(p["level"])]
	if c.level < int(nxt["player"]) and not c.unlock_all:
		return "Necesitas nivel %d de empresa" % int(nxt["player"])
	if c.coins < int(nxt["cost"]):
		return "No tienes monedas suficientes"
	return ""


static func upgrade(c: Company, p: Dictionary) -> bool:
	if upgrade_block(c, p) != "":
		return false
	c.coins -= upgrade_cost(p)
	p["level"] = int(p["level"]) + 1
	c.stat("upgrades")
	c.message.emit("Planta de reciclaje a nivel %d: %s" % [int(p["level"]), level_def(p)["text"]])
	c.changed.emit()
	return true


static func hire_sorter(c: Company, p: Dictionary, name: String) -> bool:
	var s: Dictionary = cfg()["sorter"]
	if not (p["sorter"] as Dictionary).is_empty() or c.coins < int(s["hire"]):
		return false
	c.coins -= int(s["hire"])
	p["sorter"] = {"name": name, "salary": float(s["salary"]), "speed": float(s["speed"]), "precision": float(s["precision"])}
	c.stat("hires")
	c.changed.emit()
	return true


static func costs_per_min(c: Company) -> float:
	var b: Dictionary = plant_building(c)
	if b.is_empty() or (b["recycle"]["sorter"] as Dictionary).is_empty():
		return 0.0
	return float(b["recycle"]["sorter"]["salary"])


## Camiones de residuos a la planta cada pocos segundos y el clasificador trabajando.
static func tick(c: Company, dt: float) -> void:
	var b: Dictionary = plant_building(c)
	if b.is_empty():
		return
	var p: Dictionary = b["recycle"]
	p["transfer_t"] = float(p.get("transfer_t", 0.0)) + dt
	if float(p["transfer_t"]) >= float(cfg()["transfer_seconds"]):
		p["transfer_t"] = 0.0
		for fb: Dictionary in c.factories():
			transfer(c, fb["factory"], p)
	var s: Dictionary = p["sorter"]
	if s.is_empty() or stored(p) <= 0:
		return
	p["carry"] = float(p["carry"]) + dt * float(s["speed"]) / float(cfg()["sorter"]["sort_seconds"])
	while float(p["carry"]) >= 1.0 and stored(p) > 0:
		p["carry"] = float(p["carry"]) - 1.0
		var t: String = next_items(p, 1, c.rng)[0]
		var good: bool = c.rng.randf() < float(s["precision"])
		sort_item(c, p, t, right_bin(p, t) if good else "resto" if right_bin(p, t) != "resto" else t)
