class_name Loyalty
extends RefCounted
## Clientes fieles: cada entrega a tiempo y sin roturas suma puntos con ese cliente. Con más estrellas
## paga mejor, vuelve más y pide más. Llegar tarde no resta; llegar tarde y con roturas, sí.
## La reputación del polígono suma a todos los clientes, la cafetería, el reciclaje y los logros.

const NAMES: Array[String] = ["Nuevo", "Conocido", "Habitual", "Fiel"]


static func cfg() -> Dictionary:
	return Catalog.data()["loyalty"]


static func points(c: Company, client: String) -> int:
	return int(c.loyal.get(client, 0))


static func stars_for(p: int) -> int:
	var n: int = 0
	for lim: Variant in cfg()["stars"]:
		n += 1 if p >= int(lim) else 0
	return n


static func stars(c: Company, client: String) -> int:
	return stars_for(points(c, client))


static func price_bonus(c: Company, client: String) -> float:
	return float(cfg()["bonus"]) * stars(c, client)


## Cliente del siguiente pedido: los que más te quieren vuelven más.
static func pick(c: Company, clients: Array) -> String:
	var total: float = 0.0
	for n: String in clients:
		total += 1.0 + stars(c, n) * 0.6
	var r: float = c.rng.randf() * total
	for n: String in clients:
		r -= 1.0 + stars(c, n) * 0.6
		if r <= 0.0:
			return n
	return str(clients[-1])


## Entrega hecha. Una buena empresa de reparto suma `trust` puntos más si algo salió bien. Devuelve los puntos ganados o perdidos.
static func delivered(c: Company, client: String, on_time: bool, damaged: int, trust: int = 0) -> int:
	var d: int = (1 if on_time else 0) + (1 if damaged == 0 else 0)
	d = -1 if d == 0 else d + trust
	var before: int = stars(c, client)
	c.loyal[client] = maxi(0, points(c, client) + d)
	c.stat("on_time", 1 if on_time else 0)
	var after: int = stars(c, client)
	if after > before:
		c.message.emit("%s ya es cliente %s %s" % [client, NAMES[after].to_lower(), "★".repeat(after)])
	elif after < before:
		c.message.emit("%s baja a %s: llegó tarde y con roturas" % [client, "★".repeat(after) if after > 0 else "cliente nuevo"])
	return d


# ---------------------------------------------------------------- reputación
## De dónde sale la reputación: [texto, puntos].
static func parts(c: Company) -> Array:
	var st: int = 0
	for n: String in c.loyal:
		st += stars(c, n)
	var ach: int = 0
	for v: Variant in (c.goals.get("ach", {}) as Dictionary).values():
		ach += int(v)
	var out: Array = [["Clientes fieles", st * 8], ["Entregas a tiempo", mini(80, c.stat_value("on_time") / 2)], ["Logros", ach * 6]]
	var street: float = 0.0
	for b: Dictionary in Cafe.all(c):
		street += float(b["cafe"]["rating"]) * 6.0
	out.append(["Cafetería y tiendas", int(street)])
	out.append(["Reciclaje", mini(50, c.stat_value("recycled") / 20)])
	return out


static func reputation(c: Company) -> int:
	var t: int = 0
	for p: Array in parts(c):
		t += int(p[1])
	return t


static func rep_level(c: Company) -> int:
	var r: int = reputation(c)
	var l: int = 0
	for lim: Variant in cfg()["rep"]:
		l += 1 if r >= int(lim) else 0
	return l


## Los distritos se abren antes con buena reputación: un nivel de empresa menos por cada nivel de reputación.
static func zone_level(c: Company, need: int) -> int:
	return maxi(1, need - maxi(0, rep_level(c) - 1)) if need > 1 else need


static func rep_price(c: Company) -> float:
	return 1.0 + float(cfg()["rep_price"]) * maxi(0, rep_level(c) - 1)
