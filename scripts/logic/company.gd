class_name Company
extends RefCounted
## Estado de la empresa: edificios en el mapa, fábricas con sus secciones, economía y progreso.
## En el modo individual el cliente calcula la economía; el comercio entre jugadores
## deberá validarse en servidor (fase 6 del GDD).

signal changed
signal message(text: String)

const SAVE_VERSION: int = 2
const SECTIONS: Array[String] = ["recepcion", "produccion", "empaquetado", "expedicion"]
const SECTION_NAMES: Dictionary = {"recepcion": "Recepción", "produccion": "Producción", "empaquetado": "Empaquetado", "expedicion": "Expedición"}

var coins: int = 0
var gems: int = 0
var xp: int = 0
var level: int = 1
var buildings: Array[Dictionary] = []
var next_uid: int = 1
var saturation: Dictionary = {}
var salary_debt: float = 0.0
var time_offset: float = 0.0
var rng := RandomNumberGenerator.new()


static func create() -> Company:
	var c := Company.new()
	var start: Dictionary = Catalog.data()["start"]
	c.coins = int(start["coins"])
	c.gems = int(start["gems"])
	c.rng.randomize()
	return c


func now() -> float:
	return Time.get_unix_time_from_system() + time_offset


# ---------------------------------------------------------------- nivel
func xp_needed() -> int:
	var t: Array = Catalog.data()["levels_xp"]
	return int(t[mini(level - 1, t.size() - 1)]) if level - 1 < t.size() else int(float(t[t.size() - 1]) * pow(1.25, level - t.size()))


func add_xp(n: int) -> void:
	xp += n
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		message.emit("¡Nivel %d!" % level)


func max_factories() -> int:
	var best: int = 1
	for row: Array in Catalog.data()["max_factories"]:
		if level >= int(row[0]):
			best = int(row[1])
	return best


func factories() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Dictionary in buildings:
		if b.has("factory"):
			out.append(b)
	return out


func has_factory() -> bool:
	return not factories().is_empty()


func factory_by_uid(uid: int) -> Dictionary:
	for b: Dictionary in buildings:
		if int(b["uid"]) == uid:
			return b
	return {}


# ---------------------------------------------------------------- mapa
func map_size() -> int:
	return int(Catalog.data()["map"]["size"])


func open_rect() -> Rect2i:
	var r: Array = Catalog.data()["map"]["open"]
	return Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3]))


func road_row() -> int:
	return int(Catalog.data()["map"]["road_row"])


func footprint(id: String, cell: Vector2i, rot: int) -> Rect2i:
	var s: Array = Catalog.item(id)["size"]
	var size := Vector2i(int(s[0]), int(s[1]))
	if rot % 2 == 1:
		size = Vector2i(size.y, size.x)
	return Rect2i(cell, size)


func occupied() -> Dictionary:
	var occ: Dictionary = {}
	for x: int in map_size():
		occ[Vector2i(x, road_row())] = 0
	for b: Dictionary in buildings:
		var r: Rect2i = footprint(str(b["kind"]), b["cell"], int(b["rot"]))
		for y: int in range(r.position.y, r.end.y):
			for x: int in range(r.position.x, r.end.x):
				occ[Vector2i(x, y)] = int(b["uid"])
	return occ


## Carreteras conectadas a la carretera principal.
func connected_roads() -> Dictionary:
	var roads: Dictionary = {}
	for b: Dictionary in buildings:
		if str(b["kind"]) == "carretera":
			roads[b["cell"]] = true
	var seen: Dictionary = {}
	var stack: Array[Vector2i] = []
	for x: int in map_size():
		var c := Vector2i(x, road_row())
		seen[c] = true
		stack.append(c)
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if roads.has(n) and not seen.has(n):
				seen[n] = true
				stack.append(n)
	return seen


func touches_road(r: Rect2i, roads: Dictionary = {}) -> bool:
	if roads.is_empty():
		roads = connected_roads()
	for y: int in range(r.position.y - 1, r.end.y + 1):
		for x: int in range(r.position.x - 1, r.end.x + 1):
			var inside: bool = x >= r.position.x and x < r.end.x and y >= r.position.y and y < r.end.y
			var corner: bool = (x == r.position.x - 1 or x == r.end.x) and (y == r.position.y - 1 or y == r.end.y)
			if not inside and not corner and roads.has(Vector2i(x, y)):
				return true
	return false


func has_road_access(b: Dictionary) -> bool:
	return touches_road(footprint(str(b["kind"]), b["cell"], int(b["rot"])))


func unlocked(id: String) -> bool:
	return level >= int(Catalog.item(id)["level"])


## "ok", "sin_carretera" (se puede, sin acceso de camiones), "ocupado", "fuera", "nivel", "dinero", "limite".
func placement(id: String, cell: Vector2i, rot: int) -> String:
	var it: Dictionary = Catalog.item(id)
	if not unlocked(id):
		return "nivel"
	if coins < int(it["cost"]):
		return "dinero"
	if Catalog.is_factory(id) and factories().size() >= max_factories():
		return "limite"
	var r: Rect2i = footprint(id, cell, rot)
	if not open_rect().encloses(r):
		return "fuera"
	var occ: Dictionary = occupied()
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			if occ.has(Vector2i(x, y)):
				return "ocupado"
	if id in ["arbol", "seto", "carretera"]:
		return "ok"
	return "ok" if touches_road(r) else "sin_carretera"


func place(id: String, cell: Vector2i, rot: int, supplier: String = "", logistics: String = "") -> Dictionary:
	var st: String = placement(id, cell, rot)
	if st != "ok" and st != "sin_carretera":
		return {}
	coins -= int(Catalog.item(id)["cost"])
	var b: Dictionary = {"uid": next_uid, "kind": id, "cell": cell, "rot": rot}
	next_uid += 1
	if Catalog.is_factory(id) and Catalog.playable(id):
		b["factory"] = _new_factory(id, supplier, logistics)
	buildings.append(b)
	changed.emit()
	return b


func remove_road(cell: Vector2i) -> void:
	for b: Dictionary in buildings:
		if str(b["kind"]) == "carretera" and b["cell"] == cell:
			buildings.erase(b)
			changed.emit()
			return


# ---------------------------------------------------------------- fábricas
func _new_factory(type_id: String, sup: String, logi: String) -> Dictionary:
	var f: Dictionary = {"type": type_id, "level": 1, "supplier": sup, "logistics": logi, "incoming": 0, "defects": 0,
			"stock": 0, "products": [0, 0, 0, 0], "orders": [], "shipments": [], "order_timer": 0.0, "price_now": 0.0, "sections": {}}
	for s: String in SECTIONS:
		f["sections"][s] = [_puesto()]
	_roll_price(f)
	f["incoming"] = 10
	f["defects"] = 1
	while (f["orders"] as Array).size() < 2:
		(f["orders"] as Array).append(new_order(f))
	message.emit("Primer lote de %s de regalo: llega a Recepción" % supplier(f)["name"])
	return f


func _puesto() -> Dictionary:
	return {"worker": {}, "carry": 0.0}


func ftype(f: Dictionary) -> Dictionary:
	return Catalog.factory_type(str(f["type"]))


func supplier(f: Dictionary) -> Dictionary:
	for s: Dictionary in ftype(f)["suppliers"]:
		if str(s["id"]) == str(f["supplier"]):
			return s
	return ftype(f)["suppliers"][0]


func logistics(f: Dictionary) -> Dictionary:
	var l: Dictionary = Catalog.find("logistics", str(f["logistics"]))
	return l if not l.is_empty() else Catalog.data()["logistics"][0]


func change_partners(f: Dictionary, sup: String, logi: String) -> void:
	if sup != "":
		f["supplier"] = sup
		_roll_price(f)
	if logi != "":
		f["logistics"] = logi
	changed.emit()


func box_units() -> int:
	return int(Catalog.data()["box_units"])


func _roll_price(f: Dictionary) -> void:
	var s: Dictionary = supplier(f)
	f["price_now"] = float(s["unit_price"]) * (1.0 + rng.randf_range(-float(s["variation"]), float(s["variation"])))


func lot_boxes() -> int:
	return 10


func lot_quote(f: Dictionary) -> int:
	return int(round(float(f["price_now"]) * lot_boxes() * box_units()))


## Compra un lote: llega a Recepción. La fiabilidad decide cuántas cajas llegan y cuántas defectuosas.
func buy_lot(f: Dictionary) -> Dictionary:
	var s: Dictionary = supplier(f)
	if coins < lot_quote(f):
		return {"ok": false, "reason": "No tienes monedas suficientes"}
	var boxes: int = lot_boxes()
	if rng.randf() > float(s["reliability"]):
		boxes = int(round(boxes * rng.randf_range(0.6, 0.9)))
	var defects: int = 0
	for i: int in boxes:
		if rng.randf() > float(s["reliability"]) + 0.05:
			defects += 1
	var cost: int = int(round(float(f["price_now"]) * boxes * box_units()))
	coins -= cost
	f["incoming"] = int(f["incoming"]) + boxes
	f["defects"] = int(f["defects"]) + defects
	_roll_price(f)
	changed.emit()
	return {"ok": true, "boxes": boxes, "lot": lot_boxes(), "cost": cost, "defects": defects}


func factory_level(f: Dictionary) -> int:
	return int(f["level"])


func puestos_for(f: Dictionary, section: String) -> int:
	var t: Dictionary = Catalog.data()["puestos_by_level"]
	var row: Array = t["produccion"] if section == "produccion" else t["otros"]
	return int(row[mini(factory_level(f) - 1, row.size() - 1)])


func upgrade_cost(f: Dictionary) -> int:
	var costs: Array = Catalog.data()["upgrade_costs"]
	var lv: int = factory_level(f)
	if lv - 1 >= costs.size():
		return -1
	return int(round(float(costs[lv - 1]) * float(ftype(f)["upgrade_factor"])))


func upgrade(f: Dictionary) -> bool:
	var cost: int = upgrade_cost(f)
	if cost < 0 or coins < cost:
		return false
	coins -= cost
	f["level"] = factory_level(f) + 1
	for s: String in SECTIONS:
		while (f["sections"][s] as Array).size() < puestos_for(f, s):
			(f["sections"][s] as Array).append(_puesto())
	message.emit("Fábrica mejorada a nivel %d" % factory_level(f))
	changed.emit()
	return true


# ---------------------------------------------------------------- trabajadores
func candidates(n: int = 3) -> Array[Dictionary]:
	var w: Dictionary = Catalog.data()["worker"]
	var names: Array = w["names"]
	var out: Array[Dictionary] = []
	for i: int in n:
		var speed: float = snappedf(rng.randf_range(0.7, 1.35), 0.05)
		var precision: float = snappedf(rng.randf_range(0.7, 0.98), 0.01)
		var quality: float = (speed - 0.7) / 0.65 * 0.6 + (precision - 0.7) / 0.28 * 0.4
		out.append({"name": names[rng.randi_range(0, names.size() - 1)], "speed": speed, "precision": precision,
				"salary": snappedf(float(w["salary_base"]) + quality * 2.0, 0.1), "hire": int(float(w["hire_base"]) + quality * 120.0)})
	return out


func hire(f: Dictionary, section: String, i: int, cand: Dictionary) -> bool:
	var p: Dictionary = f["sections"][section][i]
	if not (p["worker"] as Dictionary).is_empty() or coins < int(cand["hire"]):
		return false
	coins -= int(cand["hire"])
	p["worker"] = cand.duplicate()
	p["carry"] = 0.0
	message.emit("%s trabaja en %s" % [cand["name"], SECTION_NAMES[section]])
	changed.emit()
	return true


func fire(f: Dictionary, section: String, i: int) -> void:
	f["sections"][section][i]["worker"] = {}
	changed.emit()


func free_puesto(f: Dictionary, section: String) -> int:
	var list: Array = f["sections"][section]
	for i: int in list.size():
		if (list[i]["worker"] as Dictionary).is_empty():
			return i
	return -1


func workers() -> int:
	var n: int = 0
	for b: Dictionary in factories():
		for s: String in SECTIONS:
			for p: Dictionary in b["factory"]["sections"][s]:
				if not (p["worker"] as Dictionary).is_empty():
					n += 1
	return n


func salaries_per_min() -> float:
	var t: float = 0.0
	for b: Dictionary in factories():
		for s: String in SECTIONS:
			for p: Dictionary in b["factory"]["sections"][s]:
				if not (p["worker"] as Dictionary).is_empty():
					t += float(p["worker"]["salary"])
	return t


# ---------------------------------------------------------------- secciones (jugador)
func can_play(f: Dictionary, section: String) -> bool:
	if free_puesto(f, section) < 0:
		return false
	match section:
		"recepcion":
			return int(f["incoming"]) > 0
		"produccion":
			return int(f["stock"]) > 0 and str(ftype(f)["production"]) != ""
		"empaquetado":
			return not packable_orders(f).is_empty()
		_:
			return not packed_orders(f).is_empty()


func finish_reception(f: Dictionary, check: ReceptionCheck, stars: int) -> Dictionary:
	var good_boxes: int = 0
	var refunded: int = 0
	var lost: int = 0
	var unit_cost: float = float(f["price_now"]) * box_units()
	for i: int in check.index:
		var b: Dictionary = check.boxes[i]
		var decision: String = check.log[i]
		if decision == "Correcto":
			good_boxes += 1
		elif decision == "Bien rechazada" and str(b["defect"]) != "":
			refunded += int(round(unit_cost))
		elif decision.begins_with("¡Caja") or decision == "¡Estaba caducada!":
			lost += 1
	var processed_defects: int = mini(int(f["defects"]), check.defect_count_seen())
	f["defects"] = maxi(0, int(f["defects"]) - processed_defects)
	f["incoming"] = maxi(0, int(f["incoming"]) - check.real_boxes_seen())
	f["stock"] = int(f["stock"]) + good_boxes * box_units()
	coins += refunded
	return _reward(stars, ["Mercancía aceptada: %d unidades" % (good_boxes * box_units()), "Devolución al proveedor: %d monedas" % refunded])


func finish_production(f: Dictionary, used: int, made: Array[int], stars: int) -> Dictionary:
	f["stock"] = maxi(0, int(f["stock"]) - used)
	for k: int in 4:
		f["products"][k] = int(f["products"][k]) + made[k]
	return _reward(stars, [])


func packable_orders(f: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var avail: Array = (f["products"] as Array).duplicate()
	var orders: Array = f["orders"]
	for i: int in orders.size():
		var o: Dictionary = orders[i]
		if bool(o["packed"]):
			continue
		var ok: bool = true
		for k: int in 4:
			ok = ok and int(avail[k]) >= int(o["need"][k])
		if ok:
			for k: int in 4:
				avail[k] = int(avail[k]) - int(o["need"][k])
			out.append(i)
	return out


func packed_orders(f: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var orders: Array = f["orders"]
	for i: int in orders.size():
		if bool(orders[i]["packed"]):
			out.append(i)
	return out


func pack_order(f: Dictionary, i: int) -> bool:
	var o: Dictionary = f["orders"][i]
	for k: int in 4:
		if int(f["products"][k]) < int(o["need"][k]):
			return false
	for k: int in 4:
		f["products"][k] = int(f["products"][k]) - int(o["need"][k])
	o["packed"] = true
	changed.emit()
	return true


func finish_packing(stars: int) -> Dictionary:
	return _reward(stars, [])


## Envía todos los pedidos preparados. Las estrellas de la carga reducen los daños.
func ship_packed(f: Dictionary, stars: int = 0) -> int:
	var sent: int = 0
	for i: int in range((f["orders"] as Array).size() - 1, -1, -1):
		var o: Dictionary = f["orders"][i]
		if bool(o["packed"]):
			(f["shipments"] as Array).append({"client": o["client"], "units": order_units(o), "value": order_value(f, o),
					"eta": now() + float(logistics(f)["time"]), "xp": int(o["xp"]), "bonus": stars * 0.03})
			(f["orders"] as Array).remove_at(i)
			sent += 1
	if sent > 0:
		message.emit("%d pedido(s) en camino con %s" % [sent, logistics(f)["name"]])
		changed.emit()
	return sent


func finish_loading(f: Dictionary, stars: int) -> Dictionary:
	var sent: int = ship_packed(f, stars)
	return _reward(stars, ["Pedidos enviados: %d" % sent])


func _reward(stars: int, lines: Array) -> Dictionary:
	var gained_xp: int = 10 + stars * 10
	var gained_coins: int = stars * 5
	coins += gained_coins
	add_xp(gained_xp)
	changed.emit()
	var out: Array[String] = []
	for l: Variant in lines:
		out.append(str(l))
	out.append("+%d exp · +%d monedas" % [gained_xp, gained_coins])
	return {"xp": gained_xp, "coins": gained_coins, "lines": out}


# ---------------------------------------------------------------- pedidos y demanda
func season_mult(f: Dictionary) -> float:
	return Seasons.multiplier(str(ftype(f)["season"]), now())


func new_order(f: Dictionary) -> Dictionary:
	var t: Dictionary = ftype(f)
	var clients: Array = Catalog.data()["clients"][str(t["season"])]
	var size_range: Array = t["order_size"]
	var mult: float = season_mult(f)
	var total: int = int(round(rng.randi_range(int(size_range[0]), int(size_range[1])) * (1.25 if mult >= 1.5 else 1.0)))
	var need: Array[int] = [0, 0, 0, 0]
	var kinds: int = 1 if total <= 4 else (2 if total <= 10 else 3)
	var picks: Array[int] = [0, 1, 2, 3]
	picks.shuffle()
	for n: int in total:
		need[picks[n % kinds]] += 1
	var sat: float = float(saturation.get(str(f["type"]), 0.0))
	var price: float = float(t["base_price"]) * (1.0 + (mult - 1.0) * 0.3) * (1.0 - sat * 0.4) * rng.randf_range(0.95, 1.1)
	return {"client": clients[rng.randi_range(0, clients.size() - 1)], "need": need, "unit_price": price, "xp": 10 + total, "packed": false}


func order_units(o: Dictionary) -> int:
	var t: int = 0
	for v: Variant in o["need"]:
		t += int(v)
	return t


func order_value(f: Dictionary, o: Dictionary) -> int:
	return int(round(order_units(o) * float(o["unit_price"]) * float(supplier(f)["quality_mult"])))


func max_orders(f: Dictionary) -> int:
	return 2 + factory_level(f)


func _deliver(f: Dictionary, s: Dictionary) -> void:
	var l: Dictionary = logistics(f)
	var eff: float = minf(0.995, float(l["efficacy"]) + float(s.get("bonus", 0.0)))
	var damaged: int = 0
	for u: int in int(s["units"]):
		if rng.randf() > eff:
			damaged += 1
	var paid: int = maxi(0, int(round(float(s["value"]) * (1.0 - float(damaged) / float(s["units"])))) - int(l["fee"]))
	coins += paid
	add_xp(int(s["xp"]))
	var key: String = str(f["type"])
	saturation[key] = minf(0.6, float(saturation.get(key, 0.0)) + float(s["units"]) / 150.0)
	var extra: String = " (%d dañadas)" % damaged if damaged > 0 else ""
	message.emit("%s ha pagado %d monedas%s" % [s["client"], paid, extra])


# ---------------------------------------------------------------- tiempo
func tick(dt: float) -> void:
	var dirty: bool = false
	var w: Dictionary = Catalog.data()["worker"]
	var t: float = now()
	for b: Dictionary in factories():
		var f: Dictionary = b["factory"]
		var ft: Dictionary = ftype(f)
		# Pedidos nuevos según rotación y temporada.
		f["order_timer"] = float(f["order_timer"]) + dt * season_mult(f)
		if float(f["order_timer"]) >= float(ft["order_every"]):
			f["order_timer"] = 0.0
			if (f["orders"] as Array).size() < max_orders(f):
				(f["orders"] as Array).append(new_order(f))
				dirty = true
		for s: String in SECTIONS:
			for p: Dictionary in f["sections"][s]:
				var wk: Dictionary = p["worker"]
				if wk.is_empty():
					continue
				var seconds: float
				match s:
					"recepcion":
						seconds = float(w["recepcion_seconds"])
					"produccion":
						seconds = float(ft["process_seconds"])
					"empaquetado":
						seconds = float(w["empaquetado_seconds"])
					_:
						seconds = float(w["expedicion_seconds"])
				p["carry"] = minf(float(p["carry"]) + dt * float(wk["speed"]) / seconds, 1.0)
				if float(p["carry"]) >= 1.0 and _work(f, s, wk):
					p["carry"] = 0.0
					dirty = true
		for sh: Dictionary in (f["shipments"] as Array).duplicate():
			if t >= float(sh["eta"]):
				(f["shipments"] as Array).erase(sh)
				_deliver(f, sh)
				dirty = true
	for key: String in saturation:
		saturation[key] = maxf(0.0, float(saturation[key]) - dt * 0.03 / 60.0)
	salary_debt += dt / 60.0 * salaries_per_min()
	while salary_debt >= 1.0:
		salary_debt -= 1.0
		coins = maxi(0, coins - 1)
		dirty = true
	if dirty:
		changed.emit()


## Una unidad de trabajo automático. Devuelve false si no había nada que hacer.
func _work(f: Dictionary, section: String, wk: Dictionary) -> bool:
	match section:
		"recepcion":
			if int(f["incoming"]) <= 0:
				return false
			var defective: bool = int(f["defects"]) > 0 and rng.randf() < float(f["defects"]) / float(f["incoming"])
			f["incoming"] = int(f["incoming"]) - 1
			if defective:
				f["defects"] = int(f["defects"]) - 1
				if rng.randf() < float(wk["precision"]):
					coins += int(round(float(f["price_now"]) * box_units()))
			else:
				f["stock"] = int(f["stock"]) + box_units()
			return true
		"produccion":
			if int(f["stock"]) <= 0:
				return false
			f["stock"] = int(f["stock"]) - 1
			if rng.randf() < float(wk["precision"]) + 0.05:
				f["products"][_most_needed(f)] = int(f["products"][_most_needed(f)]) + 1
			return true
		"empaquetado":
			var p: Array[int] = packable_orders(f)
			return not p.is_empty() and pack_order(f, p[0])
		_:
			return ship_packed(f) > 0


func _most_needed(f: Dictionary) -> int:
	var deficit: Array[int] = [0, 0, 0, 0]
	for o: Dictionary in f["orders"]:
		if not bool(o["packed"]):
			for k: int in 4:
				deficit[k] += int(o["need"][k])
	var best: int = rng.randi_range(0, 3)
	var gap: int = 0
	for k: int in 4:
		var g: int = deficit[k] - int(f["products"][k])
		if g > gap:
			gap = g
			best = k
	return best


func catch_up(seconds: float) -> void:
	var left: float = clampf(seconds, 0.0, float(Catalog.data()["offline_cap_seconds"]))
	while left > 0.0:
		var step: float = minf(left, 5.0)
		tick(step)
		left -= step


# ---------------------------------------------------------------- guardado
func to_dict() -> Dictionary:
	var bs: Array = []
	for b: Dictionary in buildings:
		var d: Dictionary = b.duplicate(true)
		d["cell"] = [b["cell"].x, b["cell"].y]
		bs.append(d)
	return {"version": SAVE_VERSION, "coins": coins, "gems": gems, "xp": xp, "level": level, "buildings": bs,
			"next_uid": next_uid, "saturation": saturation, "salary_debt": salary_debt, "saved_at": now()}


static func from_dict(d: Dictionary) -> Company:
	var c := Company.create()
	if int(d.get("version", 0)) != SAVE_VERSION:
		return c
	c.coins = int(d["coins"])
	c.gems = int(d["gems"])
	c.xp = int(d["xp"])
	c.level = int(d["level"])
	c.next_uid = int(d["next_uid"])
	c.saturation = d.get("saturation", {})
	c.salary_debt = float(d.get("salary_debt", 0.0))
	for raw: Dictionary in d["buildings"]:
		var b: Dictionary = raw.duplicate(true)
		b["cell"] = Vector2i(int(raw["cell"][0]), int(raw["cell"][1]))
		b["uid"] = int(b["uid"])
		b["rot"] = int(b["rot"])
		if b.has("factory"):
			var f: Dictionary = b["factory"]
			for k: String in ["level", "incoming", "defects", "stock"]:
				f[k] = int(f[k])
			var prods: Array = []
			for v: Variant in f["products"]:
				prods.append(int(v))
			f["products"] = prods
			for o: Dictionary in f["orders"]:
				var need: Array = []
				for v: Variant in o["need"]:
					need.append(int(v))
				o["need"] = need
		c.buildings.append(b)
	c.catch_up(c.now() - float(d.get("saved_at", c.now())))
	return c
