class_name Harbor
extends RefCounted
## Puerto: barco contratado, ciclo de llegadas, importación y exportación.
## Estados del barco: "sin_barco" → "viaje" (llega en eta) → "esperando" (atraque) → "amarrado" (grúa) → "viaje".

const SECTIONS: Array[String] = ["atraque", "grua"]
const COLORS: Dictionary = {"alimentacion": "red", "golosinas": "purple", "jugueteria": "blue", "floristeria": "green", "limpieza": "blue", "papeleria": "orange", "textil": "purple", "quimica": "orange", "metalurgia": "red", "electronica": "green", "tecnologia": "blue", "export": "yellow"}


static func cfg() -> Dictionary:
	return Catalog.data()["port"]


static func new_port() -> Dictionary:
	var p: Dictionary = {"level": 1, "boat": "", "state": "sin_barco", "eta": 0.0, "wait": 0.0, "late_paid": false,
			"orders": [], "cargo": [], "voyages": [], "loaded": 0, "transit": [], "transit_on": true, "dock_damage": 0.0, "sections": {}}
	for s: String in SECTIONS:
		p["sections"][s] = []
	_fit_puestos(p)
	return p


static func load_port(p: Dictionary) -> void:
	p["level"] = int(p["level"])
	p["loaded"] = int(p.get("loaded", 0))
	for key: String in ["orders", "cargo"]:
		for o: Dictionary in p[key]:
			for k: String in ["uid", "boxes", "damaged", "expired"]:
				o[k] = int(o[k])
	if not p.has("transit"):
		p["transit"] = []
	for tc: Dictionary in p["transit"]:
		for k: String in ["boxes", "value", "xp"]:
			tc[k] = int(tc[k])
	for v: Dictionary in p["voyages"]:
		v["uid"] = int(v["uid"])
		v["units"] = int(v["units"])
		v["value"] = int(v["value"])
		v["xp"] = int(v["xp"])


static func puestos(p: Dictionary, s: String) -> int:
	var row: Array = cfg()["puestos"][s]
	return int(row[mini(int(p["level"]) - 1, row.size() - 1)])


static func _fit_puestos(p: Dictionary) -> void:
	for s: String in SECTIONS:
		var list: Array = p["sections"][s]
		while list.size() < puestos(p, s):
			list.append({"worker": {}, "carry": 0.0})


static func boats() -> Array:
	return cfg()["boats"]


static func boat_def(id: String) -> Dictionary:
	for b: Dictionary in boats():
		if str(b["id"]) == id:
			return b
	return {}


## Barco contratado del puerto (b es el edificio). {} si no hay.
static func boat(b: Dictionary) -> Dictionary:
	if b.is_empty() or not b.has("port"):
		return {}
	return boat_def(str(b["port"]["boat"]))


static func export_open(c: Company) -> bool:
	return not boat(c.port()).is_empty()


static func upgrade_cost(p: Dictionary) -> int:
	var costs: Array = cfg()["upgrade_costs"]
	var lv: int = int(p["level"])
	return int(costs[lv - 1]) if lv - 1 < costs.size() else -1


static func upgrade(c: Company, p: Dictionary) -> bool:
	var cost: int = upgrade_cost(p)
	if cost < 0 or c.coins < cost:
		return false
	c.coins -= cost
	Books.add(c, int(c.port().get("uid", 0)), "obras", -cost)
	p["level"] = int(p["level"]) + 1
	_fit_puestos(p)
	for bd: Dictionary in boats():
		if int(bd["port_level"]) == int(p["level"]):
			c.message.emit("Puerto nivel %d: ya puedes contratar el %s" % [p["level"], str(bd["name"]).to_lower()])
	c.changed.emit()
	return true


## Contrata (o cambia) el barco. El primero llega pronto.
static func contract(c: Company, p: Dictionary, id: String) -> String:
	var bd: Dictionary = boat_def(id)
	if bd.is_empty():
		return "Barco desconocido"
	if int(p["level"]) < int(bd["port_level"]) and not c.unlock_all:
		return "Mejora el puerto al nivel %d" % int(bd["port_level"])
	if str(p["state"]) in ["esperando", "amarrado"]:
		return "Espera a que el barco actual termine su escala"
	if c.coins < int(bd["contract"]):
		return "No tienes monedas suficientes"
	c.coins -= int(bd["contract"])
	Books.add(c, int(c.port().get("uid", 0)), "obras", -int(bd["contract"]))
	p["boat"] = id
	p["state"] = "viaje"
	p["eta"] = c.now() + float(bd["cycle"]) * 0.3
	c.message.emit("%s contratado: llega en %d s" % [bd["name"], int(float(bd["cycle"]) * 0.3)])
	c.changed.emit()
	return ""


static func capacity(b: Dictionary) -> int:
	return int(boat(b).get("capacity", 0))


static func boxes_in(list: Array) -> int:
	var n: int = 0
	for o: Dictionary in list:
		n += int(o["boxes"])
	return n


static func import_quote(c: Company, f: Dictionary) -> int:
	var bd: Dictionary = boat(c.port())
	return int(round(c.goods_cost(f) * c.lot_boxes() * c.box_units() * (1.0 - float(bd.get("import_discount", 0.0)))))


## Por qué no se puede importar ahora ("" si se puede).
static func import_block(c: Company, f: Dictionary) -> String:
	var b: Dictionary = c.port()
	if boat(b).is_empty():
		return "Sin barco contratado"
	if boxes_in(b["port"]["orders"]) + c.lot_boxes() > capacity(b):
		return "El próximo barco ya va lleno"
	if c.buy_block(f, c.lot_boxes()) != "":
		return c.buy_block(f, c.lot_boxes())
	if c.coins < import_quote(c, f):
		return "No tienes monedas suficientes"
	return ""


## Importación: lote más barato que llega con el próximo barco (proveedor internacional).
static func buy_import(c: Company, f: Dictionary, uid: int) -> Dictionary:
	var why: String = import_block(c, f)
	if why != "":
		return {"ok": false, "reason": why}
	var p: Dictionary = c.port()["port"]
	var s: Dictionary = c.supplier(f)
	var cost: int = import_quote(c, f)
	var boxes: int = c.lot_boxes()
	var damaged: int = 0
	var expired: int = 0
	var dmg: float = float(s.get("damage_rate", 0.1)) + float(cfg()["import_damage_extra"])
	for i: int in boxes:
		var roll: float = c.rng.randf()
		if roll < dmg:
			damaged += 1
		elif c.expires(f) and roll < dmg + float(s.get("expired_rate", 0.05)):
			expired += 1
	c.coins -= cost
	Books.add(c, uid, "mercancia", -cost)
	(p["orders"] as Array).append({"uid": uid, "boxes": boxes, "damaged": damaged, "expired": expired})
	c.changed.emit()
	return {"ok": true, "cost": cost, "boxes": boxes}


## Pedidos de exportación empaquetados en todas las fábricas: [{uid, index, order}].
static func exports_ready(c: Company) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Dictionary in c.factories():
		var orders: Array = b["factory"]["orders"]
		for i: int in orders.size():
			var o: Dictionary = orders[i]
			if bool(o.get("export", false)) and bool(o["packed"]):
				out.append({"uid": int(b["uid"]), "index": i, "order": o})
	return out


static func order_boxes(o: Dictionary) -> int:
	return int(ceil(_units(o) / 3.0))


static func _units(o: Dictionary) -> int:
	var t: int = 0
	for v: Variant in o["need"]:
		t += int(v)
	return t


# ---------------------------------------------------------------- tránsito del barco al tren
## Con la terminal a nivel 3, cada barco trae contenedores de otras empresas que siguen viaje en tren.
static func transit_ready(c: Company) -> bool:
	var t: Dictionary = Railway.terminal(c)
	return not t.is_empty() and int(t["rail"]["level"]) >= int(cfg()["transit"]["rail_level"])


static func transit_on(c: Company) -> bool:
	return transit_ready(c) and bool(c.port()["port"].get("transit_on", true))


static func _new_transit(c: Company, bd: Dictionary) -> Array:
	var tc: Dictionary = cfg()["transit"]
	var lv: int = int(Railway.terminal(c)["rail"]["level"])
	var names: Array = Catalog.data()["clients"]["rail"]
	var out: Array = []
	for i: int in int(tc["count"][str(bd["id"])]):
		var pay: float = float(tc["pay"]) * (1.0 + float(tc["level_bonus"]) * (lv - int(tc["rail_level"]))) * c.rng.randf_range(0.9, 1.15)
		out.append({"client": names[c.rng.randi_range(0, names.size() - 1)], "boxes": int(tc["boxes"]), "value": int(round(pay)), "xp": int(tc["xp"]), "eta": 0.0})
	return out


## Contenedores que la grúa tiene que mover en esta escala:
## {kind: "import"|"transit"|"export", color, uid, label, ref}. Las exportaciones caben según la capacidad.
static func containers(c: Company) -> Array[Dictionary]:
	var b: Dictionary = c.port()
	var out: Array[Dictionary] = []
	if b.is_empty() or str(b["port"]["state"]) != "amarrado":
		return out
	var p: Dictionary = b["port"]
	for lot: Dictionary in p["cargo"]:
		var fb: Dictionary = c.factory_by_uid(int(lot["uid"]))
		var t: String = str(fb["factory"]["type"]) if fb.has("factory") else "alimentacion"
		out.append({"kind": "import", "color": COLORS.get(t, "green"), "uid": int(lot["uid"]), "label": str(Catalog.factory_type(t)["name"]), "ref": lot})
	for tc: Dictionary in p.get("transit", []):
		out.append({"kind": "transit", "color": "green", "uid": -1, "label": "Al tren", "ref": tc})
	var room: int = capacity(b) - int(p["loaded"])
	for e: Dictionary in exports_ready(c):
		var bx: int = order_boxes(e["order"])
		if bx > room:
			continue
		room -= bx
		out.append({"kind": "export", "color": COLORS["export"], "uid": int(e["uid"]), "label": "Exportación", "ref": e["order"]})
	return out


## Mueve un contenedor: la importación va a la Recepción de su fábrica; la exportación sube al barco.
static func move_container(c: Company, item: Dictionary) -> void:
	var b: Dictionary = c.port()
	var p: Dictionary = b["port"]
	if str(item["kind"]) == "import":
		var lot: Dictionary = item["ref"]
		var fb: Dictionary = c.factory_by_uid(int(lot["uid"]))
		if fb.has("factory"):
			var f: Dictionary = fb["factory"]
			var extra_dmg: int = int(round(int(lot["boxes"]) * float(p.get("dock_damage", 0.0))))
			c.send_goods(f, int(lot["boxes"]), mini(int(lot["boxes"]), int(lot["damaged"]) + extra_dmg), int(lot["expired"]), "puerto")
		(p["cargo"] as Array).erase(lot)
	elif str(item["kind"]) == "transit":
		var tc: Dictionary = item["ref"]
		(p["transit"] as Array).erase(tc)
		var tb: Dictionary = Railway.terminal(c)
		if not tb.is_empty():
			var secs: float = float(Catalog.data()["delivery"]["internal_seconds"]) * Railway.access_mult(c)
			tc["eta"] = c.now() + secs
			(tb["rail"]["transit"] as Array).append(tc)
			c.add_trip("puerto_tren", int(tb["uid"]), secs, true, 6, true)
	else:
		var o: Dictionary = item["ref"]
		var fb: Dictionary = c.factory_by_uid(int(item["uid"]))
		if fb.has("factory"):
			var f: Dictionary = fb["factory"]
			var bd: Dictionary = boat(b)
			(f["orders"] as Array).erase(o)
			c.stat("exports")
			p["loaded"] = int(p["loaded"]) + order_boxes(o)
			(p["voyages"] as Array).append({"uid": int(item["uid"]), "client": o["client"], "units": _units(o),
					"value": c.order_value(f, o), "xp": int(o["xp"]), "eta": c.now() + float(bd["cycle"]) * 0.6})
	c.changed.emit()


## Se puede jugar o trabajar en una sección del puerto ("" si sí).
static func work_block(c: Company, s: String) -> String:
	var b: Dictionary = c.port()
	var p: Dictionary = b["port"]
	if boat(b).is_empty():
		return "Contrata un barco"
	match s:
		"atraque":
			return "" if str(p["state"]) == "esperando" else "No hay ningún barco esperando para atracar"
		_:
			if str(p["state"]) != "amarrado":
				return "El barco tiene que estar amarrado"
			return "" if not containers(c).is_empty() else "No hay contenedores que mover"


static func play_block(c: Company, s: String) -> String:
	var why: String = work_block(c, s)
	if why != "":
		return why
	if c.free_puesto(c.port()["port"], s) < 0:
		return "Todos los puestos están ocupados por trabajadores"
	return ""


## Atraque terminado. hit: golpeó el muelle (parte de la carga llega dañada).
static func dock(c: Company, hit: bool) -> void:
	var p: Dictionary = c.port()["port"]
	p["state"] = "amarrado"
	p["dock_damage"] = float(cfg()["dock_hit_damage"]) if hit else 0.0
	c.changed.emit()


## El barco zarpa si ya no queda nada que mover.
static func try_depart(c: Company) -> bool:
	var b: Dictionary = c.port()
	var p: Dictionary = b["port"]
	if str(p["state"]) != "amarrado" or not (p["cargo"] as Array).is_empty() or not containers(c).is_empty():
		return false
	_depart(c, p)
	return true


## Zarpa aunque queden exportaciones (las coge el siguiente barco).
static func depart_now(c: Company) -> void:
	var p: Dictionary = c.port()["port"]
	if str(p["state"]) == "amarrado" and (p["cargo"] as Array).is_empty():
		_depart(c, p)


static func _depart(c: Company, p: Dictionary) -> void:
	var bd: Dictionary = boat_def(str(p["boat"]))
	p["state"] = "viaje"
	p["eta"] = c.now() + float(bd["cycle"])
	p["loaded"] = 0
	p["transit"] = []
	p["wait"] = 0.0
	p["late_paid"] = false
	p["dock_damage"] = 0.0
	c.stat("boat_departures")
	c.message.emit("%s zarpa. Vuelve en %d s" % [bd["name"], int(bd["cycle"])])
	c.changed.emit()


static func finish_docking(c: Company, stars: int, hit: bool) -> Dictionary:
	dock(c, hit)
	var lines: Array = ["Barco amarrado" + (" · golpe: parte de la carga llega dañada" if hit else "")]
	return c._reward(stars, lines)


static func finish_crane(c: Company, moved: int, stars: int) -> Dictionary:
	var lines: Array = ["Contenedores movidos: %d" % moved]
	if try_depart(c):
		lines.append("El barco zarpa con la carga")
	return c._reward(stars, lines)


## Avanza el puerto. Devuelve true si cambió algo.
static func tick(c: Company, dt: float) -> bool:
	var b: Dictionary = c.port()
	if b.is_empty():
		return false
	var p: Dictionary = b["port"]
	var bd: Dictionary = boat(b)
	var dirty: bool = false
	var t: float = c.now()
	if not bd.is_empty():
		match str(p["state"]):
			"viaje":
				if t >= float(p["eta"]):
					if (p["orders"] as Array).is_empty() and exports_ready(c).is_empty() and not transit_on(c):
						p["eta"] = t + float(bd["cycle"]) * 0.5
						c.message.emit("%s pasa de largo: no hay carga" % bd["name"])
					else:
						p["cargo"] = p["orders"]
						p["orders"] = []
						p["transit"] = _new_transit(c, bd) if transit_on(c) else []
						p["state"] = "esperando"
						p["wait"] = 0.0
						c.coins = maxi(0, c.coins - int(bd["trip_fee"]))
						Books.add(c, int(b["uid"]), "reparto", -int(bd["trip_fee"]))
						c.message.emit("¡%s en el puerto! Necesita atraque" % bd["name"])
					dirty = true
			"esperando", "amarrado":
				p["wait"] = float(p["wait"]) + dt
				if bd.has("wait_limit") and float(p["wait"]) > float(bd["wait_limit"]) and not bool(p["late_paid"]):
					p["late_paid"] = true
					c.coins = maxi(0, c.coins - int(bd["late_fee"]))
					Books.add(c, int(b["uid"]), "reparto", -int(bd["late_fee"]))
					c.message.emit("Penalización por escala larga: -%d monedas" % int(bd["late_fee"]))
					dirty = true
	# Trabajadores del puerto
	for s: String in SECTIONS:
		for pu: Dictionary in p["sections"][s]:
			var wk: Dictionary = pu["worker"]
			if wk.is_empty():
				continue
			var secs: float = float(cfg()["atraque_seconds"] if s == "atraque" else cfg()["grua_seconds"])
			pu["carry"] = minf(float(pu["carry"]) + dt * float(wk["speed"]) / secs, 1.0)
			if float(pu["carry"]) >= 1.0 and work_block(c, s) == "":
				pu["carry"] = 0.0
				if s == "atraque":
					dock(c, c.rng.randf() > float(wk["precision"]))
				else:
					var list: Array[Dictionary] = containers(c)
					move_container(c, list[0])
					try_depart(c)
				dirty = true
	# Exportaciones que llegan a destino
	for v: Dictionary in (p["voyages"] as Array).duplicate():
		if t >= float(v["eta"]):
			(p["voyages"] as Array).erase(v)
			var eff: float = 1.0 - float(bd.get("risk", 0.05))
			var damaged: int = 0
			for u: int in int(v["units"]):
				if c.rng.randf() > eff:
					damaged += 1
			var paid: int = int(round(float(v["value"]) * (1.0 - float(damaged) / maxf(1.0, float(v["units"])))))
			c.till_add(int(b["uid"]), paid)
			Books.add(c, int(b["uid"]), "ventas", paid)
			c.add_xp(int(v["xp"]))
			c.message.emit("Exportación: %s ha pagado %d monedas" % [v["client"], paid])
			dirty = true
	return dirty
