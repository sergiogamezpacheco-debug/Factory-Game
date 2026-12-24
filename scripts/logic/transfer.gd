class_name Transfer
extends RefCounted
## Traslados entre fábricas propias de la misma actividad: mercancía revisada o productos terminados
## viajan en un camión propio y entran en el almacén de destino al llegar.

## Mercancía revisada (el resto de valores son el número de producto).
const GOODS: int = -1


static func cfg() -> Dictionary:
	return Catalog.data()["transfer"]


## Otras fábricas de la misma actividad: [edificio].
static func targets(c: Company, uid: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var me: Dictionary = c.factory_by_uid(uid)
	if not me.has("factory"):
		return out
	for b: Dictionary in c.factories():
		if int(b["uid"]) != uid and str(b["factory"]["type"]) == str(me["factory"]["type"]):
			out.append(b)
	return out


static func available(f: Dictionary, what: int) -> int:
	return int(f["stock"]) if what == GOODS else Company.at(f["products"], what)


static func cost(qty: int) -> int:
	return int(round(float(cfg()["base"]) + float(cfg()["per_unit"]) * qty))


## Unidades que se pueden mandar como mucho (lo que hay y lo que cabe en destino).
static func max_units(c: Company, f: Dictionary, g: Dictionary, what: int) -> int:
	return clampi(mini(available(f, what), Perks.storage(g) - Perks.stored(c, g)), 0, 100000)


## Por qué no se puede trasladar ("" si se puede).
static func block(c: Company, f: Dictionary, g: Dictionary, what: int, qty: int) -> String:
	if is_same(f, g) or str(f["type"]) != str(g["type"]):
		return "Solo entre fábricas de la misma actividad"
	if qty <= 0 or available(f, what) < qty:
		return "No hay unidades que mover"
	if what != GOODS and int(g["level"]) < Perks.product_level(str(g["type"]), what):
		return "El destino necesita nivel %d para vender este producto" % Perks.product_level(str(g["type"]), what)
	if max_units(c, f, g, what) < qty:
		return "No cabe en el almacén de destino"
	if c.coins < cost(qty):
		return "No tienes monedas suficientes"
	return ""


## Sale el camión. Devuelve {ok, reason, cost, eta}.
static func send(c: Company, from_uid: int, to_uid: int, what: int, qty: int) -> Dictionary:
	var fb: Dictionary = c.factory_by_uid(from_uid)
	var gb: Dictionary = c.factory_by_uid(to_uid)
	if not fb.has("factory") or not gb.has("factory"):
		return {"ok": false, "reason": "Esa fábrica ya no existe"}
	var f: Dictionary = fb["factory"]
	var g: Dictionary = gb["factory"]
	var why: String = block(c, f, g, what, qty)
	if why != "":
		return {"ok": false, "reason": why}
	var price: int = cost(qty)
	c.coins -= price
	var nice: int = 0
	if what == GOODS:
		f["stock"] = int(f["stock"]) - qty
	else:
		Company.fit_products(f)
		f["products"][what] = int(f["products"][what]) - qty
		# Viajan antes las que no tienen acabado; si no bastan, las acabadas lo conservan
		nice = maxi(0, int(f["finished"][what]) - int(f["products"][what]))
		f["finished"][what] = int(f["finished"][what]) - nice
	var secs: float = float(Catalog.data()["delivery"]["internal_seconds"]) * Railway.access_mult(c)
	if not g.has("inbound"):
		g["inbound"] = []
	(g["inbound"] as Array).append({"what": what, "qty": qty, "nice": nice, "eta": c.now() + secs})
	c.add_trip("traslado", to_uid, secs, true, c.factory_level(f), true, from_uid)
	c.stat("transfers")
	c.changed.emit()
	return {"ok": true, "reason": "", "cost": price, "eta": secs}


## Unidades que vienen de camino.
static func inbound(f: Dictionary) -> int:
	var n: int = 0
	for tr: Dictionary in f.get("inbound", []):
		n += int(tr["qty"])
	return n


static func what_name(type: String, what: int) -> String:
	return "Mercancía" if what == GOODS else str(Catalog.product(what, type)["name"])


static func tick(c: Company, f: Dictionary, t: float) -> bool:
	var dirty: bool = false
	for tr: Dictionary in (f.get("inbound", []) as Array).duplicate():
		if t < float(tr["eta"]):
			continue
		(f["inbound"] as Array).erase(tr)
		var what: int = int(tr["what"])
		if what == GOODS:
			f["stock"] = int(f["stock"]) + int(tr["qty"])
		else:
			Company.fit_products(f)
			f["products"][what] = int(f["products"][what]) + int(tr["qty"])
			f["finished"][what] = int(f["finished"][what]) + int(tr.get("nice", 0))
		c.message.emit("Traslado recibido en %s: %d de %s" % [c.ftype(f)["name"], int(tr["qty"]), what_name(str(f["type"]), what).to_lower()])
		dirty = true
	return dirty


static func load_inbound(f: Dictionary) -> void:
	for tr: Dictionary in f.get("inbound", []):
		tr["what"] = int(tr["what"])
		tr["qty"] = int(tr["qty"])
