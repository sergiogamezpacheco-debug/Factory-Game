class_name Recycle
extends RefCounted
## Residuos y planta de reciclaje (GDD §15-16, propuesta 3).
## Cada fábrica genera un solo tipo de residuo, el de su actividad (alimentario, azucarado, restos de
## juguete…), en su contenedor. Sin planta, cuando se llena hay que pagar la retirada, con un precio
## por tipo. Con planta, un camión lo lleva gratis; allí se abre en materiales, que se
## clasifican en la cinta (minijuego o clasificador contratado), y lo recuperado se vende.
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


## Tipo de residuo que genera una fábrica (uno solo, el de su actividad).
static func waste_id(factory_type: String) -> String:
	var ws: Dictionary = cfg()["wastes"]
	for id: String in ws:
		if str(ws[id]["factory"]) == factory_type:
			return id
	return "alimentario"


static func waste_def(id: String) -> Dictionary:
	return cfg()["wastes"][id]


## Contenedor de la fábrica: {tipo: unidades}. Las partidas antiguas guardaban materiales sueltos.
static func ensure(f: Dictionary) -> void:
	var id: String = waste_id(str(f["type"]))
	var w: Dictionary = f.get("waste", {})
	if w.size() == 1 and w.has(id):
		return
	var t: float = 0.0
	for v: Variant in w.values():
		t += float(v)
	f["waste"] = {id: t}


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
	var id: String = waste_id(str(f["type"]))
	f["waste"][id] = float(f["waste"][id]) + float(cfg()["rates"].get(section, 0.0)) * units * Perks.mult(f, "waste_mult")
	if waste_total(f) >= float(cfg()["factory_capacity"]):
		_full(c, f)


## Lo que cuesta que se lleven el contenedor (0 si lo absorbe tu planta).
static func pickup_fee(f: Dictionary) -> int:
	return int(ceil(int(waste_total(f)) * float(waste_def(waste_id(str(f["type"])))["fee"])))


static func _full(c: Company, f: Dictionary) -> void:
	var pb: Dictionary = plant_building(c)
	if not pb.is_empty() and transfer(c, f, pb["recycle"]) > 0:
		return
	var id: String = waste_id(str(f["type"]))
	var fee: int = pickup_fee(f)
	c.coins = maxi(0, c.coins - fee)
	Books.add(c, c.uid_of(f), "residuos", -fee)
	f["waste"] = {id: 0.0}
	c.add_trip("residuos", c.uid_of(f), 20.0, false, 3)
	c.message.emit("Retirada de residuos (%s): -%d monedas. %s" % [str(waste_def(id)["name"]).to_lower(), fee,
			"Con una planta de reciclaje los aprovecharías." if pb.is_empty() else "Tu planta de reciclaje está llena."])


static func plant_building(c: Company) -> Dictionary:
	for b: Dictionary in c.buildings:
		if b.has("recycle"):
			return b
	return {}


static func new_plant() -> Dictionary:
	return {"level": 1, "store": {}, "recovered": {}, "sorter": {}, "carry": 0.0}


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


## Lleva los residuos enteros de una fábrica a la planta en un camión. Devuelve unidades movidas.
static func transfer(c: Company, f: Dictionary, p: Dictionary) -> int:
	ensure(f)
	var id: String = waste_id(str(f["type"]))
	var units: int = mini(int(floor(float(f["waste"][id]))), capacity(p) - stored(p))
	if units <= 0:
		return 0
	f["waste"][id] = float(f["waste"][id]) - units
	open_waste(c, p, id, units)
	c.add_trip("reciclaje", c.uid_of(f), float(Catalog.data()["delivery"]["internal_seconds"]), false, 3)
	c.changed.emit()
	return units


## Al llegar a la planta, cada residuo se abre en sus materiales según su composición.
static func open_waste(c: Company, p: Dictionary, id: String, units: int) -> void:
	var mix: Dictionary = waste_def(id)["mix"]
	var total: float = 0.0
	for k: String in mix:
		total += float(mix[k])
	for i: int in units:
		var roll: float = c.rng.randf() * total
		for k: String in mix:
			roll -= float(mix[k])
			if roll <= 0.0:
				p["store"][k] = int(p["store"].get(k, 0)) + 1
				break


# ---------------------------------------------------------------- residuos de fábricas externas (nivel 5)
static func external_open(p: Dictionary) -> bool:
	return int(p["level"]) >= int(cfg()["external"]["level"])


## Ofertas del día: [{id, company, waste, units, price, taken}]. price > 0: pagas tú; < 0: te pagan.
static func offers(c: Company, p: Dictionary) -> Array:
	var day: String = Goals.day_key(c)
	if str(p.get("offers_day", "")) == day:
		return p["offers"]
	var ex: Dictionary = cfg()["external"]
	var r := RandomNumberGenerator.new()
	r.seed = hash(day + "residuos")
	var list: Array = []
	var names: Array = (ex["companies"] as Array).duplicate()
	for i: int in int(ex["offers"]):
		var kind: String = str(ex["kinds"][r.randi_range(0, (ex["kinds"] as Array).size() - 1)])
		var units: int = r.randi_range(int(ex["units"][0]), int(ex["units"][1]))
		var hazard: bool = float(waste_def(kind)["fee"]) >= 6.0
		var price: int = -int(round(units * float(ex["hazard_pay"]))) if hazard else int(round(units * float(ex["price_per_unit"])))
		list.append({"id": i, "company": names.pop_at(r.randi_range(0, names.size() - 1)), "waste": kind, "units": units, "price": price, "taken": false})
	p["offers_day"] = day
	p["offers"] = list
	return list


static func offer_block(c: Company, p: Dictionary, o: Dictionary) -> String:
	if not external_open(p):
		return "Necesita la planta a nivel %d" % int(cfg()["external"]["level"])
	if bool(o["taken"]):
		return "Ya aceptada"
	if stored(p) + int(o["units"]) > capacity(p):
		return "No cabe: clasifica antes lo que tienes"
	if c.coins < int(o["price"]):
		return "No tienes monedas suficientes"
	return ""


static func accept_offer(c: Company, p: Dictionary, o: Dictionary) -> bool:
	if offer_block(c, p, o) != "":
		return false
	o["taken"] = true
	c.coins -= int(o["price"])
	Books.add(c, int(plant_building(c).get("uid", 0)), "ventas" if int(o["price"]) < 0 else "mercancia", -int(o["price"]))
	open_waste(c, p, str(o["waste"]), int(o["units"]))
	c.add_trip("externo", int(plant_building(c).get("uid", -1)), float(Catalog.data()["delivery"]["seconds"]), true, 6, true)
	c.stat("external_waste", int(o["units"]))
	c.message.emit("%s te envía %d residuos (%s)" % [o["company"], int(o["units"]), str(waste_def(str(o["waste"]))["name"]).to_lower()])
	c.changed.emit()
	return true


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
	Books.add(c, int(plant_building(c)["uid"]), "ventas", v)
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


## Camión de residuos a la planta cuando una fábrica llena medio contenedor, y el clasificador trabajando.
static func tick(c: Company, dt: float) -> void:
	var b: Dictionary = plant_building(c)
	if b.is_empty():
		return
	var p: Dictionary = b["recycle"]
	for fb: Dictionary in c.factories():
		if waste_total(fb["factory"]) >= float(cfg()["pickup_units"]) and capacity(p) - stored(p) >= int(cfg()["pickup_units"]):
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
