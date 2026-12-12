class_name Company
extends RefCounted
## Estado de la empresa del jugador y reglas económicas locales.
## Nota: en el modo individual el cliente calcula la economía; el comercio entre
## jugadores deberá validarse en servidor (fase 6 del GDD).

signal changed
signal message(text: String)

const SAVE_VERSION: int = 1
const PUESTOS: int = 3

var coins: int = 0
var gems: int = 0
var xp: int = 0
var level: int = 1
var factory_type: String = ""
var supplier_id: String = ""
var logistics_id: String = ""
var stock: int = 0
var price_now: float = 0.0
var products: Array[int] = [0, 0, 0, 0]
var puestos: Array[Dictionary] = []
var orders: Array[Dictionary] = []
var shipments: Array[Dictionary] = []
var salary_debt: float = 0.0
var time_offset: float = 0.0
var rng := RandomNumberGenerator.new()


static func create() -> Company:
	var c := Company.new()
	var start: Dictionary = Catalog.data()["start"]
	c.coins = int(start["coins"])
	c.gems = int(start["gems"])
	for i: int in PUESTOS:
		c.puestos.append({"worker": false, "carry": 0.0})
	c.rng.randomize()
	return c


func now() -> float:
	return Time.get_unix_time_from_system() + time_offset


func has_factory() -> bool:
	return factory_type != ""


func supplier() -> Dictionary:
	return Catalog.find("suppliers", supplier_id)


func logistics() -> Dictionary:
	return Catalog.find("logistics", logistics_id)


func xp_needed() -> int:
	return level * 100


# ---------------------------------------------------------------- construcción
func can_build(type_id: String) -> bool:
	var t: Dictionary = Catalog.find("factory_types", type_id)
	return not t.is_empty() and level >= int(t["level"]) and coins >= int(t["cost"]) and not has_factory()


func build_factory(type_id: String, sup: String, logi: String) -> bool:
	if not can_build(type_id) or Catalog.find("suppliers", sup).is_empty() or Catalog.find("logistics", logi).is_empty():
		return false
	coins -= int(Catalog.find("factory_types", type_id)["cost"])
	factory_type = type_id
	supplier_id = sup
	logistics_id = logi
	_roll_price()
	stock += int(supplier()["lot"])
	while orders.size() < 3:
		orders.append(new_order())
	message.emit("Primer lote de %s gratis: %d unidades" % [supplier()["name"], int(supplier()["lot"])])
	changed.emit()
	return true


func change_partners(sup: String, logi: String) -> void:
	if not Catalog.find("suppliers", sup).is_empty():
		supplier_id = sup
		_roll_price()
	if not Catalog.find("logistics", logi).is_empty():
		logistics_id = logi
	changed.emit()


# ---------------------------------------------------------------- compras
func _roll_price() -> void:
	var s: Dictionary = supplier()
	price_now = float(s["unit_price"]) * (1.0 + rng.randf_range(-float(s["variation"]), float(s["variation"])))


func lot_quote() -> int:
	return int(round(price_now * float(supplier()["lot"])))


## Compra un lote. La fiabilidad decide si llega completo; solo se paga lo que llega.
func buy_lot() -> Dictionary:
	var s: Dictionary = supplier()
	var lot: int = int(s["lot"])
	if coins < lot_quote():
		return {"ok": false, "reason": "No tienes monedas suficientes"}
	var delivered: int = lot
	if rng.randf() > float(s["reliability"]):
		delivered = int(round(lot * rng.randf_range(0.65, 0.9)))
	var cost: int = int(round(price_now * delivered))
	coins -= cost
	stock += delivered
	_roll_price()
	changed.emit()
	return {"ok": true, "delivered": delivered, "lot": lot, "cost": cost}


# ---------------------------------------------------------------- puestos
func puesto_unlock_level(i: int) -> int:
	return i + 1


func puesto_unlocked(i: int) -> bool:
	return level >= puesto_unlock_level(i)


func task_size() -> int:
	return int(Catalog.data()["puesto"]["target_per_kind"]) * MatchBoard.KINDS


func can_play(i: int) -> bool:
	return has_factory() and puesto_unlocked(i) and not bool(puestos[i]["worker"]) and stock >= 1


## Resultado de un minijuego de sección: consume mercancía y suma productos.
func finish_section(used: int, made: Array[int], stars: int) -> Dictionary:
	stock = maxi(0, stock - used)
	for k: int in mini(made.size(), products.size()):
		products[k] += made[k]
	var gained_xp: int = 10 + stars * 10
	var gained_coins: int = stars * 5
	coins += gained_coins
	add_xp(gained_xp)
	changed.emit()
	return {"xp": gained_xp, "coins": gained_coins}


func new_session(seed_value: int = 0) -> PuzzleSession:
	var p: Dictionary = Catalog.data()["puesto"]
	return PuzzleSession.new(int(p["target_per_kind"]), int(p["moves"]), float(p["time"]), stock, seed_value)


func finish_puzzle(session: PuzzleSession) -> Dictionary:
	var units: int = mini(session.total_credited(), stock)
	for k: int in MatchBoard.KINDS:
		products[k] += session.credited(k)
	stock = maxi(0, stock - units)
	var won: bool = session.targets_met()
	var stars: int = session.stars()
	var gained_xp: int = (10 + stars * 10) if won else 5
	var gained_coins: int = stars * 5
	coins += gained_coins
	add_xp(gained_xp)
	changed.emit()
	return {"units": units, "xp": gained_xp, "coins": gained_coins, "stars": stars, "won": won}


func hire(i: int) -> bool:
	var cost: int = int(Catalog.data()["worker"]["hire"])
	if not puesto_unlocked(i) or bool(puestos[i]["worker"]) or coins < cost:
		return false
	coins -= cost
	puestos[i]["worker"] = true
	puestos[i]["carry"] = 0.0
	changed.emit()
	return true


func fire(i: int) -> void:
	puestos[i]["worker"] = false
	changed.emit()


func workers() -> int:
	var n: int = 0
	for p: Dictionary in puestos:
		if bool(p["worker"]):
			n += 1
	return n


# ---------------------------------------------------------------- pedidos y envíos
func new_order() -> Dictionary:
	var clients: Array = Catalog.data()["clients"]
	var need: Array[int] = [0, 0, 0, 0]
	var a: int = rng.randi_range(0, 3)
	var b: int = (a + rng.randi_range(1, 3)) % 4
	var top: int = mini(4 + level * 2, 12)
	need[a] = rng.randi_range(3, top)
	need[b] = rng.randi_range(2, top - 1)
	return {"client": clients[rng.randi_range(0, clients.size() - 1)], "need": need,
			"unit_price": float(Catalog.data()["base_price"]) * rng.randf_range(0.95, 1.2), "xp": 15}


func order_units(o: Dictionary) -> int:
	var t: int = 0
	for v: int in o["need"]:
		t += v
	return t


func order_value(o: Dictionary) -> int:
	return int(round(order_units(o) * float(o["unit_price"]) * float(supplier()["quality_mult"])))


func can_ship(i: int) -> bool:
	var need: Array = orders[i]["need"]
	for k: int in 4:
		if products[k] < int(need[k]):
			return false
	return true


func ship(i: int) -> bool:
	if i < 0 or i >= orders.size() or not can_ship(i):
		return false
	var o: Dictionary = orders[i]
	for k: int in 4:
		products[k] -= int(o["need"][k])
	shipments.append({"client": o["client"], "units": order_units(o), "value": order_value(o),
			"eta": now() + float(logistics()["time"]), "xp": int(o["xp"])})
	orders[i] = new_order()
	message.emit("Pedido enviado con %s" % logistics()["name"])
	changed.emit()
	return true


func _deliver(s: Dictionary) -> void:
	var l: Dictionary = logistics()
	var damaged: int = 0
	for u: int in int(s["units"]):
		if rng.randf() > float(l["efficacy"]):
			damaged += 1
	var paid: int = maxi(0, int(round(float(s["value"]) * (1.0 - float(damaged) / float(s["units"])))) - int(l["fee"]))
	coins += paid
	add_xp(int(s["xp"]))
	var extra: String = " (%d dañadas)" % damaged if damaged > 0 else ""
	message.emit("%s ha pagado %d monedas%s" % [s["client"], paid, extra])


# ---------------------------------------------------------------- tiempo
func add_xp(n: int) -> void:
	xp += n
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		message.emit("¡Nivel %d!" % level)


func tick(dt: float) -> void:
	var dirty: bool = false
	var w: Dictionary = Catalog.data()["worker"]
	for p: Dictionary in puestos:
		if not bool(p["worker"]):
			continue
		p["carry"] = float(p["carry"]) + dt / float(w["seconds_per_unit"])
		while float(p["carry"]) >= 1.0 and stock > 0:
			p["carry"] = float(p["carry"]) - 1.0
			stock -= 1
			products[rng.randi_range(0, 3)] += 1
			dirty = true
		if stock == 0:
			p["carry"] = minf(float(p["carry"]), 1.0)
	salary_debt += dt / 60.0 * float(w["salary_per_min"]) * workers()
	while salary_debt >= 1.0:
		salary_debt -= 1.0
		coins = maxi(0, coins - 1)
		dirty = true
	var t: float = now()
	for s: Dictionary in shipments.duplicate():
		if t >= float(s["eta"]):
			shipments.erase(s)
			_deliver(s)
			dirty = true
	if dirty:
		changed.emit()


## Progreso mientras la aplicación estaba cerrada, con tope.
func catch_up(seconds: float) -> void:
	var left: float = clampf(seconds, 0.0, float(Catalog.data()["offline_cap_seconds"]))
	while left > 0.0:
		var step: float = minf(left, 5.0)
		tick(step)
		left -= step


# ---------------------------------------------------------------- guardado
func to_dict() -> Dictionary:
	return {"version": SAVE_VERSION, "coins": coins, "gems": gems, "xp": xp, "level": level,
			"factory_type": factory_type, "supplier_id": supplier_id, "logistics_id": logistics_id,
			"stock": stock, "price_now": price_now, "products": products, "puestos": puestos,
			"orders": orders, "shipments": shipments, "salary_debt": salary_debt, "saved_at": now()}


static func from_dict(d: Dictionary) -> Company:
	var c := Company.create()
	if int(d.get("version", 0)) != SAVE_VERSION:
		return c
	c.coins = int(d["coins"])
	c.gems = int(d["gems"])
	c.xp = int(d["xp"])
	c.level = int(d["level"])
	c.factory_type = str(d["factory_type"])
	c.supplier_id = str(d["supplier_id"])
	c.logistics_id = str(d["logistics_id"])
	c.stock = int(d["stock"])
	c.price_now = float(d["price_now"])
	c.salary_debt = float(d["salary_debt"])
	for k: int in 4:
		c.products[k] = int(d["products"][k])
	for i: int in mini(PUESTOS, (d["puestos"] as Array).size()):
		c.puestos[i] = {"worker": bool(d["puestos"][i]["worker"]), "carry": float(d["puestos"][i]["carry"])}
	for o: Dictionary in d["orders"]:
		var need: Array[int] = []
		for v: Variant in o["need"]:
			need.append(int(v))
		c.orders.append({"client": str(o["client"]), "need": need, "unit_price": float(o["unit_price"]), "xp": int(o["xp"])})
	for s: Dictionary in d["shipments"]:
		c.shipments.append({"client": str(s["client"]), "units": int(s["units"]), "value": int(s["value"]), "eta": float(s["eta"]), "xp": int(s["xp"])})
	if c.has_factory():
		c.catch_up(c.now() - float(d.get("saved_at", c.now())))
	return c
