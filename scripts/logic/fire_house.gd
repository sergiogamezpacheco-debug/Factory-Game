class_name FireHouse
extends RefCounted
## Parque de bomberos: averías más cortas y baratas, y avisos del barrio que se atienden con un minijuego.
## b["fire"] = {level, next, calls}. Un aviso sin atender espera: no se pierde nada.

const MAX_LEVEL: int = 3


static func cfg() -> Dictionary:
	return Catalog.data()["fire"]


static func find(c: Company) -> Dictionary:
	for b: Dictionary in c.buildings:
		if b.has("fire"):
			return b
	return {}


static func level_def(h: Dictionary) -> Dictionary:
	return cfg()["levels"][clampi(int(h["level"]), 1, MAX_LEVEL) - 1]


static func _mult(c: Company, k: String) -> float:
	var b: Dictionary = find(c)
	return 1.0 if b.is_empty() else float(level_def(b["fire"])[k])


## Lo que tarda una reparación.
static func time_mult(c: Company) -> float:
	return _mult(c, "time")


static func price_mult(c: Company) -> float:
	return _mult(c, "price")


## Mercancía que se estropea en una avería grave.
static func loss_mult(c: Company) -> float:
	return _mult(c, "loss")


static func wait(c: Company) -> float:
	var b: Dictionary = find(c)
	return 0.0 if b.is_empty() else maxf(0.0, float(b["fire"]["next"]) - c.now())


static func faults(c: Company) -> int:
	var n: int = 0
	for b: Dictionary in c.factories():
		n += 0 if (b["factory"].get("fault", {}) as Dictionary).is_empty() else 1
	return n


static func ready(c: Company) -> bool:
	return not find(c).is_empty() and wait(c) <= 0.0


static func pay(c: Company) -> int:
	return int(cfg()["pay"]) + int(Hood.pop(c) * float(cfg()["pay_per_pop"]))


## Fin de una salida: paga según las estrellas y repara las averías que haya.
static func finish(c: Company, stars: int) -> Dictionary:
	if not ready(c) or stars <= 0:
		return {"coins": 0, "fixed": 0}
	var h: Dictionary = find(c)["fire"]
	h["next"] = c.now() + float(cfg()["every"])
	h["calls"] = int(h["calls"]) + 1
	var n: int = int(round(pay(c) * stars / 3.0))
	c.coins += n
	Books.add(c, int(find(c)["uid"]), "ventas", n)
	c.add_xp(int(round(float(cfg()["xp"]) * stars / 3.0)))
	c.stat("fire_calls")
	var fixed: int = 0
	for b: Dictionary in c.factories():
		if not (b["factory"].get("fault", {}) as Dictionary).is_empty():
			Plant.repair(c, b["factory"])
			fixed += 1
	c.changed.emit()
	return {"coins": n, "fixed": fixed}


static func status(c: Company) -> String:
	if ready(c):
		return "¡Aviso en el barrio! Pagan hasta %d" % pay(c)
	return "Todo en calma · próximo aviso en %s" % Plant.clock(wait(c))


static func upgrade_cost(h: Dictionary) -> int:
	return -1 if int(h["level"]) >= MAX_LEVEL else int(cfg()["levels"][int(h["level"])]["cost"])


static func upgrade_block(c: Company, h: Dictionary) -> String:
	return Hood.service_block(c, h, cfg()["levels"])


static func upgrade(c: Company, h: Dictionary) -> bool:
	return Hood.service_upgrade(c, h, cfg()["levels"])
