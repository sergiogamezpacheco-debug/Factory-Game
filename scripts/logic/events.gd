class_name Events
extends RefCounted
## Eventos cortos según la temporada real: Navidad en Juguetería, Halloween en Golosinas, San Valentín en Flores…
## Los empieza el jugador, duran unos minutos y traen más pedidos y mejor pagados de ese negocio.


static func list() -> Array:
	return Catalog.data()["events"]


static func find(id: String) -> Dictionary:
	for e: Dictionary in list():
		if str(e["id"]) == id:
			return e
	return {}


static func owns(c: Company, type: String) -> bool:
	if type == "cafeteria" or Catalog.data()["shops"].has(type):
		return Cafe.owned(c, type)
	for b: Dictionary in c.factories():
		if str(b["kind"]) == type:
			return true
	return false


## Evento de la temporada ({} si no hay ninguno para lo que tienes construido).
static func offer(c: Company) -> Dictionary:
	var s: String = Seasons.name_at(c.now())
	var any: Dictionary = {}
	for e: Dictionary in list():
		if not owns(c, str(e["type"])):
			continue
		if (e["seasons"] as Array).has(s):
			return e
		if (e["seasons"] as Array).is_empty() and any.is_empty():
			any = e
	return any


## Evento de la temporada aunque falte el negocio, para enseñar qué hay que construir.
static func missing(c: Company) -> Dictionary:
	var s: String = Seasons.name_at(c.now())
	for e: Dictionary in list():
		if (e["seasons"] as Array).has(s) and not owns(c, str(e["type"])):
			return e
	return {}


static func active(c: Company) -> Dictionary:
	return find(str(c.event.get("id", ""))) if c.now() < float(c.event.get("t1", 0.0)) else {}


static func time_left(c: Company) -> float:
	return maxf(0.0, float(c.event.get("t1", 0.0)) - c.now())


static func wait_left(c: Company) -> float:
	return maxf(0.0, float(c.event.get("next", 0.0)) - c.now())


static func progress(c: Company) -> int:
	var e: Dictionary = find(str(c.event.get("id", "")))
	return 0 if e.is_empty() else clampi(c.stat_value(str(e["stat"])) - int(c.event.get("base", 0)), 0, int(e["target"]))


static func start(c: Company) -> bool:
	var e: Dictionary = offer(c)
	if e.is_empty() or not active(c).is_empty() or wait_left(c) > 0.0:
		return false
	c.event = {"id": e["id"], "t1": c.now() + float(e["minutes"]) * 60.0, "base": c.stat_value(str(e["stat"])),
			"next": c.now() + float(Catalog.data()["event_wait"]), "paid": false}
	c.message.emit("¡Empieza %s!" % e["name"])
	c.changed.emit()
	return true


## Pedidos (o clientes) más rápidos y mejor pagados mientras dura.
static func rate(c: Company, type: String) -> float:
	var e: Dictionary = active(c)
	return float(e["rate"]) if not e.is_empty() and str(e["type"]) == type else 1.0


static func price(c: Company, type: String) -> float:
	var e: Dictionary = active(c)
	return 1.0 + float(e["price"]) if not e.is_empty() and str(e["type"]) == type else 1.0


## Paga el premio al llegar al objetivo; si acaba el tiempo, paga la parte conseguida.
static func tick(c: Company) -> bool:
	if c.event.is_empty() or bool(c.event.get("paid", true)):
		return false
	var e: Dictionary = find(str(c.event["id"]))
	if e.is_empty():
		c.event["paid"] = true
		return false
	var p: int = progress(c)
	var full: bool = p >= int(e["target"])
	if not full and time_left(c) > 0.0:
		return false
	c.event["paid"] = true
	var k: float = float(p) / float(e["target"])
	var got: int = int(round(prize(c, e) * k))
	c.coins += got
	if full:
		c.gems += int(e["gems"])
		c.stat("events_won")
		Pass.earn(c, "event")
		c.goal_done.emit("¡%s superado! +%d monedas · +%d gemas" % [e["name"], got, int(e["gems"])])
	elif got > 0:
		c.goal_done.emit("%s terminado: +%d monedas" % [e["name"], got])
	return true


static func prize(c: Company, e: Dictionary) -> int:
	return int(e["coins"]) + 40 * c.level
