class_name Cafe
extends RefCounted
## Cafetería: los clientes hacen cola con el tiempo y se les sirve jugando un turno o con camareros.
## Carta por nivel: 1 rosquillas y café · 2 bebidas · 3 batidos · 4 granizados · 5 tercer camarero y más precio.
## Los ingredientes salen más baratos si tienes la fábrica que los hace (leche y zumo, toppings).

const MAX_LEVEL: int = 5


## Datos del negocio: la cafetería o, si `k` es de otro (panadería, food truck), los suyos.
static func cfg(k: Dictionary = {}) -> Dictionary:
	return Catalog.data()["shops"][str(k["shop"])] if k.has("shop") else Catalog.data()["cafe"]


## Todos los negocios de calle: cafetería, panadería y food truck.
static func all(c: Company) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Dictionary in c.buildings:
		if b.has("cafe"):
			out.append(b)
	return out


static func owned(c: Company, kind: String) -> bool:
	return all(c).any(func(b: Dictionary) -> bool: return str(b["kind"]) == kind)


static func building(c: Company) -> Dictionary:
	for b: Dictionary in c.buildings:
		if b.has("cafe") and not b["cafe"].has("shop"):
			return b
	return {}


static func new_cafe(shop: String = "") -> Dictionary:
	var k: Dictionary = {"level": 1, "queue": 6.0, "rating": 3.0, "staff": [], "sold": 0, "earned": 0}
	if shop != "":
		k["shop"] = shop
	return k


static func load_cafe(k: Dictionary) -> void:
	for key: String in ["level", "sold", "earned"]:
		k[key] = int(k.get(key, 0))
	k["level"] = clampi(int(k["level"]), 1, MAX_LEVEL)


static func level_def(k: Dictionary) -> Dictionary:
	return cfg(k)["levels"][clampi(int(k["level"]), 1, MAX_LEVEL) - 1]


## Artículos de la carta abiertos a ese nivel.
static func menu(level: int, k: Dictionary = {}) -> Array[String]:
	var out: Array[String] = []
	for it: Dictionary in cfg(k)["items"]:
		if int(it["level"]) <= level:
			out.append(str(it["id"]))
	return out


static func item(id: String) -> Dictionary:
	for src: Dictionary in [Catalog.data()["cafe"]] + (Catalog.data()["shops"] as Dictionary).values():
		for it: Dictionary in src["items"]:
			if str(it["id"]) == id:
				return it
	return {}


## Especial del día: el mismo para todo el día, se paga más.
static func special(c: Company, level: int, k: Dictionary = {}) -> String:
	var m: Array[String] = menu(level, k)
	return m[absi(hash(Goals.day_key(c) + "cafe")) % m.size()]


static func price(c: Company, k: Dictionary, id: String) -> float:
	var p: float = float(item(id)["price"]) * float(level_def(k)["price_mult"])
	return p * float(cfg(k)["special_mult"]) if special(c, int(k["level"]), k) == id else p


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
	return int(cfg(k)["barista"]["hire"]) * ((k["staff"] as Array).size() + 1)


static func hire_block(c: Company, k: Dictionary) -> String:
	if (k["staff"] as Array).size() >= staff_max(k):
		return "Sin sitio para más gente" if int(k["level"]) >= MAX_LEVEL else "Otro puesto al mejorar el local"
	return "" if c.coins >= hire_cost(k) else "No tienes monedas suficientes"


static func hire(c: Company, k: Dictionary, name: String) -> bool:
	if hire_block(c, k) != "":
		return false
	c.coins -= hire_cost(k)
	var s: Dictionary = cfg(k)["barista"]
	(k["staff"] as Array).append({"name": name, "salary": float(s["salary"]), "speed": float(s["speed"]), "precision": float(s["precision"]), "carry": 0.0})
	c.stat("hires")
	c.changed.emit()
	return true


static func upgrade_cost(k: Dictionary) -> int:
	return -1 if int(k["level"]) >= MAX_LEVEL else int(cfg(k)["levels"][int(k["level"])]["cost"])


static func upgrade_block(c: Company, k: Dictionary) -> String:
	if int(k["level"]) >= MAX_LEVEL:
		return "Nivel máximo"
	var nx: Dictionary = cfg(k)["levels"][int(k["level"])]
	if c.level < int(nx["player"]) and not c.unlock_all:
		return "Necesitas nivel %d de empresa" % int(nx["player"])
	return "" if c.coins >= int(nx["cost"]) else "No tienes monedas suficientes"


static func upgrade(c: Company, k: Dictionary) -> bool:
	if upgrade_block(c, k) != "":
		return false
	c.coins -= upgrade_cost(k)
	k["level"] = int(k["level"]) + 1
	c.stat("upgrades")
	c.message.emit("¡%s, nivel %d! %s" % [level_def(k)["name"], int(k["level"]), level_def(k)["text"]])
	c.changed.emit()
	return true


## Un turno: se lleva gente de la cola. Devuelve cuántos clientes entran.
static func shift_size(k: Dictionary) -> int:
	return mini(waiting(k), int(cfg(k)["shift"]["clients"]))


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
	Books.add(c, uid_of(c, k), "ventas", int(out["sales"]) + tips)
	Books.add(c, uid_of(c, k), "mercancia", -int(out["cost"]))
	c.stat(stat_of(k), clients)
	c.stat("coins_sales", int(out["sales"]) + tips)
	c.add_xp(clients * int(cfg(k)["xp_per_client"]))
	if clients + lost > 0:
		rate(k, quality * float(clients) / float(clients + lost), clients + lost)
	c.changed.emit()
	return out


## La valoración (0-5) se mueve despacio hacia lo que viven los clientes.
static func rate(k: Dictionary, quality: float, n: int) -> void:
	k["rating"] = clampf(lerpf(float(k["rating"]), clampf(quality, 0.0, 1.0) * 5.0, minf(0.5, n * 0.03)), 0.0, 5.0)


static func costs_per_min(c: Company) -> float:
	var t: float = 0.0
	for b: Dictionary in all(c):
		t += salaries(b["cafe"])
	return t


static func salaries(k: Dictionary) -> float:
	var t: float = 0.0
	for s: Dictionary in k["staff"]:
		t += float(s["salary"])
	return t


## Llegada de clientes y empleados atendiendo en todos los negocios. Devuelve true si algo ha cambiado.
static func tick(c: Company, dt: float) -> bool:
	var dirty: bool = false
	for b: Dictionary in all(c):
		dirty = _tick_one(c, b, dt) or dirty
	return dirty


static func _tick_one(c: Company, b: Dictionary, dt: float) -> bool:
	var k: Dictionary = b["cafe"]
	k["rush"] = Events.rate(c, str(b["kind"]))
	var before: int = waiting(k)
	k["queue"] = minf(float(queue_cap(k)), float(k["queue"]) + arrivals_per_min(k) * dt / 60.0)
	var dirty: bool = waiting(k) != before
	if bool(k.get("busy", false)):
		return dirty
	for s: Dictionary in k["staff"]:
		if waiting(k) <= 0:
			break
		s["carry"] = float(s["carry"]) + dt * float(s["speed"]) / float(cfg(k)["barista"]["seconds"])
		while float(s["carry"]) >= 1.0 and waiting(k) > 0:
			s["carry"] = float(s["carry"]) - 1.0
			k["queue"] = float(k["queue"]) - 1.0
			_serve_auto(c, k, float(s["precision"]), int(b["uid"]))
			dirty = true
		s["carry"] = minf(float(s["carry"]), 1.0)
	return dirty


static func _serve_auto(c: Company, k: Dictionary, precision: float, uid: int) -> void:
	var m: Array[String] = menu(int(k["level"]), k)
	var id: String = m[c.rng.randi_range(0, m.size() - 1)]
	var ok: bool = c.rng.randf() < precision
	var got: int = maxi(1, int(round(price(c, k, id) * (1.0 if ok else 0.6) - ingredient_cost(c, id))))
	c.coins += got
	Books.add(c, uid, "ventas", got)
	k["earned"] = int(k["earned"]) + got
	k["sold"] = int(k["sold"]) + 1
	c.stat(stat_of(k))
	c.stat("coins_sales", got)
	rate(k, 0.8 if ok else 0.4, 1)


static func uid_of(c: Company, k: Dictionary) -> int:
	for b: Dictionary in all(c):
		if is_same(b["cafe"], k):
			return int(b["uid"])
	return 0


static func stat_of(k: Dictionary) -> String:
	return {"panaderia": "bakery_served", "foodtruck": "truck_served"}.get(str(k.get("shop", "")), "cafe_served")
