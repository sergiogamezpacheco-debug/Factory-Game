class_name Hood
extends RefCounted
## Barrio: lo funda el ayuntamiento. Los vecinos necesitan comida, ropa, trabajo y luz, que cubren las
## fábricas, tiendas y empleados del jugador. Si están contentos llegan más; si no, el barrio solo deja de crecer.
## Se guarda en el edificio: b["hall"] = {level, pop, since, earned}.

const MAX_LEVEL: int = 5
const NEEDS: Array[String] = ["comida", "ropa", "trabajo", "luz"]
const NAMES: Dictionary = {"comida": "Comida", "ropa": "Ropa", "trabajo": "Trabajo", "luz": "Luz"}


static func cfg() -> Dictionary:
	return Catalog.data()["hood"]


static func hall(c: Company) -> Dictionary:
	for b: Dictionary in c.buildings:
		if b.has("hall"):
			return b
	return {}


static func new_hall(c: Company) -> Dictionary:
	return {"level": 1, "pop": float(cfg()["start"]), "since": c.now(), "earned": 0}


static func load_hall(h: Dictionary) -> void:
	h["level"] = clampi(int(h.get("level", 1)), 1, MAX_LEVEL)
	h["earned"] = int(h.get("earned", 0))


static func level_def(h: Dictionary) -> Dictionary:
	return cfg()["levels"][clampi(int(h["level"]), 1, MAX_LEVEL) - 1]


static func pop(c: Company) -> int:
	var b: Dictionary = hall(c)
	return 0 if b.is_empty() else int(b["hall"]["pop"])


## Vecinos que caben con las casas al máximo de este nivel.
static func capacity(h: Dictionary) -> int:
	var d: Dictionary = level_def(h)
	return int(d["blocks"]) * int(cfg()["tiers"][int(d["tier"]) - 1])


## Altura de cada solar de casas (0 = vacío). Crecen de uno en uno, primero los más céntricos.
static func tiers(h: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var d: Dictionary = level_def(h) if not h.is_empty() else {"blocks": 0, "tier": 0}
	var caps: Array = cfg()["tiers"]
	for i: int in (Catalog.data()["map"]["homes"] as Array).size():
		out.append(0)
	var room: int = 0
	for t: int in range(1, int(d["tier"]) + 1):
		for i: int in int(d["blocks"]):
			if t > 1 and float(h["pop"]) < room + 0.5:
				return out
			if t == 1 and room > 0 and float(h["pop"]) < room + 0.5:
				return out
			out[i] = t
			room += int(caps[t - 1]) - (int(caps[t - 2]) if t > 1 else 0)
	return out


# ---------------------------------------------------------------- necesidades
## Vecinos a los que llega cada cosa con lo que tiene la empresa.
static func supply(c: Company, need: String) -> int:
	var k: Dictionary = cfg()
	var t: int = 0
	match need:
		"comida", "ropa":
			var src: Dictionary = k["food"] if need == "comida" else k["clothes"]
			for b: Dictionary in c.buildings:
				if src.has(str(b["kind"])):
					t += int(src[str(b["kind"])]) * maxi(1, _level(b))
		"trabajo":
			t = Payroll.staff(c).size() * int(k["work"]["person"])
			for b: Dictionary in c.buildings:
				t += _level(b) * int(k["work"]["level"])
		"luz":
			t = int(k["light"]["base"])
			if has_solar(c):
				t += int(k["light"]["solar"])
	return t


static func _level(b: Dictionary) -> int:
	for k: String in ["factory", "cafe", "port", "rail", "recycle"]:
		if b.has(k):
			return int(b[k]["level"])
	return 0


static func has_solar(c: Company) -> bool:
	return c.buildings.any(func(b: Dictionary) -> bool: return str(b["kind"]) == "solar")


static func cover(c: Company, need: String) -> float:
	return clampf(float(supply(c, need)) / maxf(1.0, float(pop(c))), 0.0, 1.0)


## Ánimo del barrio (0-1): la media de las cuatro necesidades.
static func mood(c: Company) -> float:
	var t: float = 0.0
	for n: String in NEEDS:
		t += cover(c, n)
	return t / NEEDS.size()


static func worst(c: Company) -> String:
	var out: String = NEEDS[0]
	for n: String in NEEDS:
		if cover(c, n) < cover(c, out):
			out = n
	return out


## Con qué se cubre lo que falta.
static func advice(need: String) -> String:
	return {"comida": "abre o mejora el supermercado, la panadería o la fábrica de Alimentación",
		"ropa": "abre o mejora la tienda de ropa o la fábrica Textil",
		"trabajo": "contrata más empleados o mejora tus edificios",
		"luz": "construye la central solar en una parcela del barrio"}[need]


static func grows(c: Company) -> bool:
	var b: Dictionary = hall(c)
	return not b.is_empty() and pop(c) < capacity(b["hall"]) and mood(c) > float(cfg()["need"])


## Frase corta de cómo va.
static func status(c: Company) -> String:
	var b: Dictionary = hall(c)
	if b.is_empty():
		return "Sin ayuntamiento no hay vecinos"
	if pop(c) >= capacity(b["hall"]):
		return "Barrio lleno: %d vecinos" % pop(c) + ("" if int(b["hall"]["level"]) >= MAX_LEVEL else ". Mejora el ayuntamiento para que crezca")
	var w: String = worst(c)
	if cover(c, w) < 0.995:
		return "%d de %d vecinos · Falta %s" % [pop(c), capacity(b["hall"]), str(NAMES[w]).to_lower()]
	return "%d de %d vecinos · Contentos: siguen llegando" % [pop(c), capacity(b["hall"])]


# ---------------------------------------------------------------- lo que aporta
## Más clientes en todas las tiendas.
static func crowd(c: Company) -> float:
	return minf(float(cfg()["crowd_max"]), 1.0 + pop(c) * float(cfg()["crowd"]) * mood(c)) if pop(c) > 0 else 1.0


## Los pedidos de las fábricas llegan antes.
static func orders(c: Company) -> float:
	return minf(float(cfg()["orders_max"]), 1.0 + pop(c) * float(cfg()["orders"]) * mood(c)) if pop(c) > 0 else 1.0


static func candidates(c: Company) -> int:
	return 4 if pop(c) >= int(cfg()["extra_candidate"]) else 3


## Contrato municipal de una semana completa.
static func weekly(c: Company) -> int:
	return int(round(pop(c) * float(cfg()["pay"]) * mood(c) / 10.0)) * 10


## Lo que tocaría cobrar si la semana cerrase ahora.
static func due(c: Company) -> int:
	var b: Dictionary = hall(c)
	if b.is_empty():
		return 0
	return int(weekly(c) * clampf((c.now() - float(b["hall"]["since"])) / 604800.0, 0.0, 1.0))


static func settle(c: Company) -> int:
	var n: int = due(c)
	var b: Dictionary = hall(c)
	if b.is_empty():
		return 0
	b["hall"]["since"] = c.now()
	b["hall"]["earned"] = int(b["hall"]["earned"]) + n
	c.coins += n
	Books.add(c, int(b["uid"]), "ventas", n)
	return n


# ---------------------------------------------------------------- crecer y mejorar
static func tick(c: Company, dt: float) -> bool:
	var b: Dictionary = hall(c)
	if b.is_empty() or not grows(c):
		return false
	var h: Dictionary = b["hall"]
	var t0: Array[int] = tiers(h)
	var p0: int = int(h["pop"])
	var cap: int = capacity(h)
	h["pop"] = minf(float(cap), float(h["pop"]) + cap * mood(c) * dt / 60.0 / float(cfg()["fill_minutes"]))
	if tiers(h) != t0:
		c.message.emit("¡El barrio crece! Ya sois %d vecinos" % int(h["pop"]))
		return true
	return int(h["pop"]) != p0


static func upgrade_cost(h: Dictionary) -> int:
	return -1 if int(h["level"]) >= MAX_LEVEL else int(cfg()["levels"][int(h["level"])]["cost"])


static func upgrade_block(c: Company, h: Dictionary) -> String:
	if int(h["level"]) >= MAX_LEVEL:
		return "Nivel máximo"
	var nx: Dictionary = cfg()["levels"][int(h["level"])]
	if c.level < int(nx["player"]) and not c.unlock_all:
		return "Necesitas nivel %d de empresa" % int(nx["player"])
	var want: int = int(capacity(h) * float(cfg()["full"]))
	if int(h["pop"]) < want:
		return "Necesitas %d vecinos (hay %d)" % [want, int(h["pop"])]
	return "" if c.coins >= int(nx["cost"]) else "No tienes monedas suficientes"


static func upgrade(c: Company, h: Dictionary) -> bool:
	if upgrade_block(c, h) != "":
		return false
	c.coins -= upgrade_cost(h)
	h["level"] = int(h["level"]) + 1
	c.stat("upgrades")
	c.message.emit("¡%s! %s" % [level_def(h)["name"], level_def(h)["text"]])
	c.changed.emit()
	return true


# ---------------------------------------------------------------- servicios (escuela y bomberos)
static func service_block(c: Company, h: Dictionary, levels: Array) -> String:
	if int(h["level"]) >= levels.size():
		return "Nivel máximo"
	var nx: Dictionary = levels[int(h["level"])]
	if c.level < int(nx["player"]) and not c.unlock_all:
		return "Necesitas nivel %d de empresa" % int(nx["player"])
	return "" if c.coins >= int(nx["cost"]) else "No tienes monedas suficientes"


static func service_upgrade(c: Company, h: Dictionary, levels: Array) -> bool:
	if service_block(c, h, levels) != "":
		return false
	var nx: Dictionary = levels[int(h["level"])]
	c.coins -= int(nx["cost"])
	h["level"] = int(h["level"]) + 1
	c.stat("upgrades")
	c.message.emit("¡%s! %s" % [nx["name"], nx["text"]])
	c.changed.emit()
	return true
