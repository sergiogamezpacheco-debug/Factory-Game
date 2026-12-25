class_name Cafe
extends RefCounted
## Cafetería: los clientes hacen cola con el tiempo y se les sirve jugando un turno o con camareros.
## Carta por nivel: 1 rosquillas y café · 2 bebidas · 3 batidos · 4 granizados · 5 tercer camarero y más precio.
## Los ingredientes salen más baratos si tienes la fábrica que los hace (leche y zumo, toppings).

const MAX_LEVEL: int = 5


static func cfg() -> Dictionary:
	return Catalog.data()["cafe"]


static func building(c: Company) -> Dictionary:
	for b: Dictionary in c.buildings:
		if b.has("cafe"):
			return b
	return {}


static func new_cafe() -> Dictionary:
	return {"level": 1, "queue": 6.0, "rating": 3.0, "staff": [], "sold": 0, "earned": 0}


static func load_cafe(k: Dictionary) -> void:
	for key: String in ["level", "sold", "earned"]:
		k[key] = int(k.get(key, 0))
	k["level"] = clampi(int(k["level"]), 1, MAX_LEVEL)


static func level_def(k: Dictionary) -> Dictionary:
	return cfg()["levels"][clampi(int(k["level"]), 1, MAX_LEVEL) - 1]


## Artículos de la carta abiertos a ese nivel.
static func menu(level: int) -> Array[String]:
	var out: Array[String] = []
	for it: Dictionary in cfg()["items"]:
		if int(it["level"]) <= level:
			out.append(str(it["id"]))
	return out


static func item(id: String) -> Dictionary:
	for it: Dictionary in cfg()["items"]:
		if str(it["id"]) == id:
			return it
	return {}


## Especial del día: el mismo para todo el día, se paga más.
static func special(c: Company, level: int) -> String:
	var m: Array[String] = menu(level)
	return m[absi(hash(Goals.day_key(c) + "cafe")) % m.size()]


static func price(c: Company, k: Dictionary, id: String) -> float:
	var p: float = float(item(id)["price"]) * float(level_def(k)["price_mult"])
	return p * float(cfg()["special_mult"]) if special(c, int(k["level"])) == id else p


## Coste de ingredientes de un artículo; baja si tienes la fábrica que los hace.
static func ingredient_cost(c: Company, id: String) -> float:
	var it: Dictionary = item(id)
	var v: float = float(it["cost"])
	for b: Dictionary in c.factories():
		if str(b["kind"]) == str(it.get("from", "")):
			return v * (1.0 - float(cfg()["own_discount"]))
	return v


static func queue_cap(k: Dictionary) -> int:
	return int(level_def(k)["queue"])


static func waiting(k: Dictionary) -> int:
	return int(floor(float(k["queue"])))


## Clientes nuevos por minuto: más con buena valoración.
static func arrivals_per_min(k: Dictionary) -> float:
	return float(level_def(k)["arrivals"]) * float(k.get("rush", 1.0)) * lerpf(0.6, 1.5, clampf(float(k["rating"]) / 5.0, 0.0, 1.0))


static func staff_max(k: Dictionary) -> int:
	return int(level_def(k)["staff"])


static func hire_cost(k: Dictionary) -> int:
	return int(cfg()["barista"]["hire"]) * ((k["staff"] as Array).size() + 1)


static func hire_block(c: Company, k: Dictionary) -> String:
	if (k["staff"] as Array).size() >= staff_max(k):
		return "Sin sitio en la barra" if int(k["level"]) >= MAX_LEVEL else "Otro puesto al mejorar la cafetería"
	return "" if c.coins >= hire_cost(k) else "No tienes monedas suficientes"


static func hire(c: Company, k: Dictionary, name: String) -> bool:
	if hire_block(c, k) != "":
		return false
	c.coins -= hire_cost(k)
	var s: Dictionary = cfg()["barista"]
	(k["staff"] as Array).append({"name": name, "salary": float(s["salary"]), "speed": float(s["speed"]), "precision": float(s["precision"]), "carry": 0.0})
	c.stat("hires")
	c.changed.emit()
	return true


static func upgrade_cost(k: Dictionary) -> int:
	return -1 if int(k["level"]) >= MAX_LEVEL else int(cfg()["levels"][int(k["level"])]["cost"])


static func upgrade_block(c: Company, k: Dictionary) -> String:
	if int(k["level"]) >= MAX_LEVEL:
		return "Nivel máximo"
	var nx: Dictionary = cfg()["levels"][int(k["level"])]
	if c.level < int(nx["player"]) and not c.unlock_all:
		return "Necesitas nivel %d de empresa" % int(nx["player"])
	return "" if c.coins >= int(nx["cost"]) else "No tienes monedas suficientes"


static func upgrade(c: Company, k: Dictionary) -> bool:
	if upgrade_block(c, k) != "":
		return false
	c.coins -= upgrade_cost(k)
	k["level"] = int(k["level"]) + 1
	c.stat("upgrades")
	c.message.emit("¡Cafetería a nivel %d! %s" % [int(k["level"]), level_def(k)["text"]])
	c.changed.emit()
	return true


## Un turno: se lleva gente de la cola. Devuelve cuántos clientes entran.
static func shift_size(k: Dictionary) -> int:
	return mini(waiting(k), int(cfg()["shift"]["clients"]))


## Cobra un turno jugado. `served` = [{id, q}] artículos servidos; `tips` monedas de propina.
static func finish_shift(c: Company, k: Dictionary, clients: int, lost: int, served: Array, tips: int, quality: float) -> Dictionary:
	k["queue"] = maxf(0.0, float(k["queue"]) - clients - lost)
	var sales: float = 0.0
	var cost: float = 0.0
	for s: Dictionary in served:
		sales += price(c, k, str(s["id"])) * lerpf(0.5, 1.0, float(s["q"]))
		cost += ingredient_cost(c, str(s["id"]))
	var out: Dictionary = {"sales": int(round(sales)), "cost": int(round(cost)), "tips": tips}
	out["net"] = int(out["sales"]) + tips - int(out["cost"])
	c.coins = maxi(0, c.coins + int(out["net"]))
	k["earned"] = int(k["earned"]) + int(out["net"])
	k["sold"] = int(k["sold"]) + served.size()
	c.stat("cafe_served", clients)
	c.stat("coins_sales", int(out["sales"]) + tips)
	c.add_xp(clients * int(cfg()["xp_per_client"]))
	if clients + lost > 0:
		rate(k, quality * float(clients) / float(clients + lost), clients + lost)
	c.changed.emit()
	return out


## La valoración (0-5) se mueve despacio hacia lo que viven los clientes.
static func rate(k: Dictionary, quality: float, n: int) -> void:
	k["rating"] = clampf(lerpf(float(k["rating"]), clampf(quality, 0.0, 1.0) * 5.0, minf(0.5, n * 0.03)), 0.0, 5.0)


static func costs_per_min(c: Company) -> float:
	var t: float = 0.0
	var b: Dictionary = building(c)
	if not b.is_empty():
		for s: Dictionary in b["cafe"]["staff"]:
			t += float(s["salary"])
	return t


## Llegada de clientes y camareros atendiendo. Devuelve true si algo ha cambiado.
static func tick(c: Company, dt: float) -> bool:
	var b: Dictionary = building(c)
	if b.is_empty():
		return false
	var k: Dictionary = b["cafe"]
	k["rush"] = Events.rate(c, "cafeteria")
	var before: int = waiting(k)
	k["queue"] = minf(float(queue_cap(k)), float(k["queue"]) + arrivals_per_min(k) * dt / 60.0)
	var dirty: bool = waiting(k) != before
	if bool(k.get("busy", false)):
		return dirty
	for s: Dictionary in k["staff"]:
		if waiting(k) <= 0:
			break
		s["carry"] = float(s["carry"]) + dt * float(s["speed"]) / float(cfg()["barista"]["seconds"])
		while float(s["carry"]) >= 1.0 and waiting(k) > 0:
			s["carry"] = float(s["carry"]) - 1.0
			k["queue"] = float(k["queue"]) - 1.0
			_serve_auto(c, k, float(s["precision"]))
			dirty = true
		s["carry"] = minf(float(s["carry"]), 1.0)
	return dirty


static func _serve_auto(c: Company, k: Dictionary, precision: float) -> void:
	var m: Array[String] = menu(int(k["level"]))
	var id: String = m[c.rng.randi_range(0, m.size() - 1)]
	var ok: bool = c.rng.randf() < precision
	var got: int = maxi(1, int(round(price(c, k, id) * (1.0 if ok else 0.6) - ingredient_cost(c, id))))
	c.coins += got
	k["earned"] = int(k["earned"]) + got
	k["sold"] = int(k["sold"]) + 1
	c.stat("cafe_served")
	c.stat("coins_sales", got)
	rate(k, 0.8 if ok else 0.4, 1)
