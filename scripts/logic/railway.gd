class_name Railway
extends RefCounted
## Terminal de tren y puerto seco. Sin terminal, el tren pasa de largo. Con ella:
## "viaje" (llega en eta) → "agujas" (hay que desviarlo a la vía de carga) → "anden" (descarga y
## carga) → "viaje". Lo que nadie juega ni cubre con trabajadores se hace solo, más despacio.
## Nivel 1 compras a granel · 2 pedidos nacionales · 3 grúa pórtico · 4 aduana y clientes
## internacionales (puerto seco) · 5 tren propio que se puede llamar.

const SECTIONS: Array[String] = ["agujas", "portico", "vagones", "aduana"]
const MAX_LEVEL: int = 5


static func cfg() -> Dictionary:
	return Catalog.data()["rail"]


static func section_def(s: String) -> Dictionary:
	return cfg()["sections"][s]


static func new_terminal(c: Company) -> Dictionary:
	var r: Dictionary = {"level": 1, "state": "viaje", "eta": c.now() + 60.0, "stop_t": 0.0, "orders": [], "cargo": [], "voyages": [], "transit": [],
			"loaded": 0, "auto_t": 0.0, "load_ok": false, "customs_ok": false, "build_until": 0.0, "modules": {}, "sections": {}}
	for s: String in SECTIONS:
		r["sections"][s] = []
	_fit_puestos(r)
	return r


static func load_terminal(r: Dictionary) -> void:
	r["level"] = int(r["level"])
	r["loaded"] = int(r["loaded"])
	for key: String in ["orders", "cargo"]:
		for o: Dictionary in r[key]:
			for k: String in ["uid", "boxes", "damaged", "expired"]:
				o[k] = int(o[k])
	for v: Dictionary in r["voyages"]:
		for k: String in ["uid", "units", "value", "xp"]:
			v[k] = int(v[k])
	if not r.has("transit"):
		r["transit"] = []
	for tc: Dictionary in r["transit"]:
		for k: String in ["boxes", "value", "xp"]:
			tc[k] = int(tc[k])
	for m: String in r["modules"]:
		r["modules"][m] = int(r["modules"][m])
	_fit_puestos(r)


## Edificio de la terminal ({} si sigue siendo un descampado).
static func terminal(c: Company) -> Dictionary:
	for b: Dictionary in c.buildings:
		if b.has("rail"):
			return b
	return {}


static func level_def(r: Dictionary) -> Dictionary:
	return cfg()["levels"][clampi(int(r["level"]), 1, MAX_LEVEL) - 1]


static func puestos(r: Dictionary, s: String) -> int:
	return int(section_def(s)["puestos"][clampi(int(r["level"]), 1, MAX_LEVEL) - 1])


static func _fit_puestos(r: Dictionary) -> void:
	for s: String in SECTIONS:
		if not r["sections"].has(s):
			r["sections"][s] = []
		var list: Array = r["sections"][s]
		while list.size() < puestos(r, s):
			list.append({"worker": {}, "carry": 0.0})


## Secciones abiertas en el nivel actual.
static func open_sections(r: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for s: String in SECTIONS:
		if int(r["level"]) >= int(section_def(s)["level"]):
			out.append(s)
	return out


# ---------------------------------------------------------------- mejoras
static func building(r: Dictionary) -> bool:
	return float(r.get("build_until", 0.0)) > 0.0


static func upgrade_cost(r: Dictionary) -> int:
	return int(cfg()["levels"][int(r["level"])]["cost"]) if int(r["level"]) < MAX_LEVEL else -1


static func upgrade_block(c: Company, r: Dictionary) -> String:
	if int(r["level"]) >= MAX_LEVEL:
		return "Nivel máximo"
	if building(r):
		return "Ya hay una obra en marcha"
	var nxt: Dictionary = cfg()["levels"][int(r["level"])]
	if c.level < int(nxt["player"]) and not c.unlock_all:
		return "Necesitas nivel %d de empresa" % int(nxt["player"])
	if c.coins < int(nxt["cost"]):
		return "No tienes monedas suficientes"
	return ""


static func upgrade(c: Company, r: Dictionary) -> bool:
	if upgrade_block(c, r) != "":
		return false
	c.coins -= upgrade_cost(r)
	var secs: float = float(cfg()["levels"][int(r["level"])]["build"])
	r["build_until"] = c.now() + secs
	c.add_trip("obra", int(terminal(c).get("uid", -1)), 20.0, true, 4, true)
	c.message.emit("Obra en la terminal: nivel %d en %s" % [int(r["level"]) + 1, Plant.clock(secs)])
	c.changed.emit()
	return true


static func speedup_gems(c: Company, r: Dictionary) -> int:
	return maxi(1, ceili(maxf(0.0, float(r["build_until"]) - c.now()) / 60.0 / float(Plant.cfg()["speedup_gem_minutes"])))


static func speedup(c: Company, r: Dictionary) -> bool:
	if not building(r) or c.gems < speedup_gems(c, r):
		return false
	c.gems -= speedup_gems(c, r)
	_finish_build(c, r)
	return true


static func _finish_build(c: Company, r: Dictionary) -> void:
	r["build_until"] = 0.0
	r["level"] = int(r["level"]) + 1
	_fit_puestos(r)
	c.stat("upgrades")
	c.message.emit("¡%s! %s" % [level_def(r)["name"], level_def(r)["text"]])
	c.changed.emit()


# ---------------------------------------------------------------- mejoras sueltas
static func module_def(id: String) -> Dictionary:
	for m: Dictionary in cfg()["modules"]:
		if str(m["id"]) == id:
			return m
	return {}


static func module_level(r: Dictionary, id: String) -> int:
	return int((r.get("modules", {}) as Dictionary).get(id, 0))


static func module_cost(r: Dictionary, id: String) -> int:
	return int(module_def(id)["cost"]) * (module_level(r, id) + 1)


## Ninguna mejora suelta puede superar el nivel de la terminal.
static func module_block(c: Company, r: Dictionary, id: String) -> String:
	if int(r["level"]) < int(module_def(id)["level"]):
		return "Necesita la terminal a nivel %d" % int(module_def(id)["level"])
	if module_level(r, id) >= int(r["level"]):
		return "Nivel máximo" if int(r["level"]) >= MAX_LEVEL else "Primero mejora la terminal"
	if c.coins < module_cost(r, id):
		return "No tienes monedas suficientes"
	return ""


static func upgrade_module(c: Company, r: Dictionary, id: String) -> bool:
	if module_block(c, r, id) != "":
		return false
	c.coins -= module_cost(r, id)
	r["modules"][id] = module_level(r, id) + 1
	c.stat("upgrades")
	c.message.emit("%s: nivel %d" % [module_def(id)["name"], module_level(r, id)])
	c.changed.emit()
	return true


## Los accesos de camiones acortan todos los repartos.
static func access_mult(c: Company) -> float:
	var b: Dictionary = terminal(c)
	return pow(0.85, module_level(b["rail"], "accesos")) if not b.is_empty() else 1.0


static func capacity(r: Dictionary) -> int:
	return int(round(float(level_def(r)["capacity"]) * (1.0 + 0.1 * module_level(r, "vias"))))


# ---------------------------------------------------------------- compras a granel
static func import_quote(c: Company, f: Dictionary) -> int:
	var b: Dictionary = terminal(c)
	if b.is_empty():
		return 0
	return int(round(c.goods_cost(f) * 20 * c.box_units() * (1.0 - float(level_def(b["rail"])["discount"]))))


static func import_block(c: Company, f: Dictionary) -> String:
	var b: Dictionary = terminal(c)
	if b.is_empty():
		return "Sin terminal de tren"
	if Harbor.boxes_in(b["rail"]["orders"]) + 20 > capacity(b["rail"]):
		return "El próximo tren ya va lleno"
	if c.buy_block(f, 20) != "":
		return c.buy_block(f, 20)
	if c.coins < import_quote(c, f):
		return "No tienes monedas suficientes"
	return ""


## Lote doble (20 cajas) que llega con el próximo tren.
static func buy_import(c: Company, f: Dictionary, uid: int) -> Dictionary:
	var why: String = import_block(c, f)
	if why != "":
		return {"ok": false, "reason": why}
	var r: Dictionary = terminal(c)["rail"]
	var s: Dictionary = c.supplier(f)
	var cost: int = import_quote(c, f)
	var dmg: float = float(s.get("damage_rate", 0.1)) * Perks.mult(f, "damage_mult")
	var exp_r: float = float(s.get("expired_rate", 0.05)) * Perks.mult(f, "expired_mult")
	var damaged: int = 0
	var expired: int = 0
	for i: int in 20:
		var roll: float = c.rng.randf()
		if roll < dmg:
			damaged += 1
		elif c.expires(f) and roll < dmg + exp_r:
			expired += 1
	c.coins -= cost
	Books.add(c, uid, "mercancia", -cost)
	(r["orders"] as Array).append({"uid": uid, "boxes": 20, "damaged": damaged, "expired": expired})
	c.changed.emit()
	return {"ok": true, "cost": cost, "boxes": 20}


# ---------------------------------------------------------------- pedidos por tren
static func orders_open(c: Company) -> bool:
	var b: Dictionary = terminal(c)
	return not b.is_empty() and int(b["rail"]["level"]) >= 2


static func order_count(f: Dictionary) -> int:
	var n: int = 0
	for o: Dictionary in f["orders"]:
		n += 1 if bool(o.get("rail", false)) else 0
	return n


static func new_order(c: Company, f: Dictionary) -> Dictionary:
	var r: Dictionary = terminal(c)["rail"]
	var o: Dictionary = c.new_order(f)
	var size: float = float(cfg()["order_size"])
	for k: int in (o["need"] as Array).size():
		o["need"][k] = int(round(int(o["need"][k]) * size))
	var intl: bool = int(r["level"]) >= 4 and c.rng.randf() < float(cfg()["intl_share"])
	o.erase("rush")
	o["rail"] = true
	o["intl"] = intl
	o["unit_price"] = float(o["unit_price"]) * float(cfg()["intl_price"] if intl else cfg()["order_price"])
	o["xp"] = int(round(c.order_units(o) * float(cfg()["order_xp"]))) + 10
	var names: Array = Catalog.data()["clients"]["export" if intl else "rail"]
	o["client"] = names[c.rng.randi_range(0, names.size() - 1)]
	return o


## Pedidos de tren empaquetados: [{uid, order}].
static func ready_orders(c: Company) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Dictionary in c.factories():
		for o: Dictionary in b["factory"]["orders"]:
			if bool(o.get("rail", false)) and bool(o["packed"]):
				out.append({"uid": int(b["uid"]), "order": o})
	return out


## Contenedores que han venido del barco y ya esperan en la terminal al próximo tren.
static func waiting(c: Company, r: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for tc: Dictionary in r.get("transit", []):
		if float(tc["eta"]) <= c.now():
			out.append(tc)
	return out


## Contenedores por mover en el andén (mismo formato que en el puerto).
static func containers(c: Company) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var b: Dictionary = terminal(c)
	if b.is_empty() or str(b["rail"]["state"]) != "anden":
		return out
	var r: Dictionary = b["rail"]
	for lot: Dictionary in r["cargo"]:
		var fb: Dictionary = c.factory_by_uid(int(lot["uid"]))
		var t: String = str(fb["factory"]["type"]) if fb.has("factory") else "alimentacion"
		out.append({"kind": "import", "color": Harbor.COLORS.get(t, "green"), "uid": int(lot["uid"]), "label": str(Catalog.factory_type(t)["name"]), "ref": lot})
	var room: int = capacity(r) - int(r["loaded"])
	for tc: Dictionary in waiting(c, r):
		if int(tc["boxes"]) <= room:
			room -= int(tc["boxes"])
			out.append({"kind": "export", "color": "green", "uid": -1, "label": "Tránsito", "ref": tc, "transit": true})
	for e: Dictionary in ready_orders(c):
		var bx: int = Harbor.order_boxes(e["order"])
		if bx <= room:
			room -= bx
			out.append({"kind": "export", "color": "yellow", "uid": int(e["uid"]), "label": "Envío", "ref": e["order"]})
	return out


static func move_container(c: Company, item: Dictionary) -> void:
	var r: Dictionary = terminal(c)["rail"]
	if bool(item.get("transit", false)):
		var tc: Dictionary = item["ref"]
		if not (r["transit"] as Array).has(tc):
			return
		(r["transit"] as Array).erase(tc)
		r["loaded"] = int(r["loaded"]) + int(tc["boxes"])
		(r["voyages"] as Array).append({"uid": -1, "client": tc["client"], "units": int(tc["boxes"]), "value": int(tc["value"]),
				"xp": int(tc["xp"]), "intl": false, "eta": 0.0})
		c.stat("intermodal")
		c.changed.emit()
		return
	var fb: Dictionary = c.factory_by_uid(int(item["uid"]))
	if str(item["kind"]) == "import":
		var lot: Dictionary = item["ref"]
		if not (r["cargo"] as Array).has(lot):
			return
		if fb.has("factory"):
			c.send_goods(fb["factory"], int(lot["boxes"]), int(lot["damaged"]), int(lot["expired"]), "tren")
		(r["cargo"] as Array).erase(lot)
	elif fb.has("factory"):
		var o: Dictionary = item["ref"]
		if not (fb["factory"]["orders"] as Array).has(o):
			return
		(fb["factory"]["orders"] as Array).erase(o)
		c.add_trip("al_tren", int(item["uid"]), float(Catalog.data()["delivery"]["internal_seconds"]), false, 6)
		c.stat("rail_orders")
		r["loaded"] = int(r["loaded"]) + Harbor.order_boxes(o)
		(r["voyages"] as Array).append({"uid": int(item["uid"]), "client": o["client"], "units": c.order_units(o), "value": c.order_value(fb["factory"], o),
				"xp": int(o["xp"]), "intl": bool(o.get("intl", false)), "eta": 0.0})
	c.changed.emit()


# ---------------------------------------------------------------- puestos
static func work_block(c: Company, s: String) -> String:
	var r: Dictionary = terminal(c)["rail"]
	if int(r["level"]) < int(section_def(s)["level"]):
		return "Se abre con la terminal a nivel %d" % int(section_def(s)["level"])
	var st: String = str(r["state"])
	match s:
		"agujas":
			return "" if st == "agujas" else "Espera a que llegue el tren"
		"portico":
			if st != "anden":
				return "El tren tiene que estar en el andén"
			return "" if not containers(c).is_empty() else "No hay contenedores que mover"
		"vagones":
			if st != "anden":
				return "El tren tiene que estar en el andén"
			if bool(r["load_ok"]):
				return "La carga ya está repartida"
			return "" if not (r["voyages"] as Array).filter(func(v: Dictionary) -> bool: return float(v["eta"]) <= 0.0).is_empty() or not ready_orders(c).is_empty() else "No hay envíos en este tren"
		_:
			if st != "anden":
				return "El tren tiene que estar en el andén"
			if bool(r["customs_ok"]):
				return "Documentación ya revisada"
			for v: Dictionary in r["voyages"]:
				if bool(v["intl"]) and float(v["eta"]) <= 0.0:
					return ""
			for e: Dictionary in ready_orders(c):
				if bool(e["order"].get("intl", false)):
					return ""
			return "No hay envíos internacionales"


static func play_block(c: Company, s: String) -> String:
	var why: String = work_block(c, s)
	if why == "" and c.free_puesto(terminal(c)["rail"], s) < 0:
		return "Todos los puestos están ocupados por trabajadores"
	return why


## Una tarea de sección hecha (por el jugador, un trabajador o sola con el tiempo).
static func do_task(c: Company, s: String) -> void:
	var r: Dictionary = terminal(c)["rail"]
	match s:
		"agujas":
			r["state"] = "anden"
			r["stop_t"] = 0.0
			r["auto_t"] = 0.0
		"portico":
			var list: Array[Dictionary] = containers(c)
			if not list.is_empty():
				move_container(c, list[0])
		"vagones":
			r["load_ok"] = true
		"aduana":
			r["customs_ok"] = true
	c.changed.emit()


static func finish_game(c: Company, s: String, stars: int, line: String) -> Dictionary:
	if s != "portico" and work_block(c, s) == "":
		do_task(c, s)
	return c._reward(stars, [line])


# ---------------------------------------------------------------- horario
## Nivel 5: el tren propio viene cuando lo llamas.
static func call_block(c: Company, r: Dictionary) -> String:
	if int(r["level"]) < MAX_LEVEL:
		return "Necesita la terminal a nivel %d" % MAX_LEVEL
	if str(r["state"]) != "viaje" or float(r["eta"]) - c.now() <= float(cfg()["call_seconds"]):
		return "El tren ya está aquí o a punto de llegar"
	if c.coins < int(cfg()["call_cost"]):
		return "No tienes monedas suficientes"
	return ""


static func call_train(c: Company, r: Dictionary) -> bool:
	if call_block(c, r) != "":
		return false
	c.coins -= int(cfg()["call_cost"])
	r["eta"] = c.now() + float(cfg()["call_seconds"])
	c.message.emit("Tu tren sale hacia la terminal")
	c.changed.emit()
	return true


static func depart(c: Company, r: Dictionary) -> void:
	var every: float = float(level_def(r)["every"])
	for v: Dictionary in r["voyages"]:
		if float(v["eta"]) <= 0.0:
			v["eta"] = c.now() + every * 0.4
			v["damage"] = 0.0 if bool(r["load_ok"]) else float(cfg()["load_damage"])
			if bool(v["intl"]) and not bool(r["customs_ok"]):
				var risk: float = float(cfg()["customs_risk"]) * pow(0.8, module_level(r, "aduana"))
				v["fined"] = c.rng.randf() < risk
	r["state"] = "viaje"
	r["eta"] = c.now() + every
	r["loaded"] = 0
	r["load_ok"] = false
	r["customs_ok"] = false
	c.stat("train_departures")
	c.message.emit("El tren sale de la terminal. Vuelve en %s" % Plant.clock(every))
	c.changed.emit()


static func tick(c: Company, dt: float) -> bool:
	var b: Dictionary = terminal(c)
	if b.is_empty():
		return false
	var r: Dictionary = b["rail"]
	var t: float = c.now()
	var dirty: bool = false
	if building(r) and t >= float(r["build_until"]):
		_finish_build(c, r)
		dirty = true
	if orders_open(c):
		for fb: Dictionary in c.factories():
			var f: Dictionary = fb["factory"]
			f["rail_timer"] = float(f.get("rail_timer", 0.0)) + dt
			if float(f["rail_timer"]) >= float(cfg()["order_every"]):
				f["rail_timer"] = 0.0
				if order_count(f) < int(cfg()["order_max"]) + module_level(r, "patio"):
					(f["orders"] as Array).append(new_order(c, f))
					dirty = true
	# Mientras el jugador está en un minijuego de la terminal, el tren le espera
	match "pausa" if c.rail_busy else str(r["state"]):
		"viaje":
			if t >= float(r["eta"]):
				if (r["orders"] as Array).is_empty() and ready_orders(c).is_empty() and waiting(c, r).is_empty():
					r["eta"] = t + float(level_def(r)["every"])
					c.message.emit("El tren pasa de largo: no hay nada que cargar ni descargar")
				else:
					r["cargo"] = r["orders"]
					r["orders"] = []
					r["state"] = "agujas"
					r["auto_t"] = 0.0
					c.coins = maxi(0, c.coins - int(cfg()["trip_fee"]))
					Books.add(c, int(terminal(c)["uid"]), "reparto", -int(cfg()["trip_fee"]))
					c.message.emit("¡Llega el tren! Desvíalo a la vía de carga")
				dirty = true
		"agujas":
			r["auto_t"] = float(r["auto_t"]) + dt
			if float(r["auto_t"]) >= float(cfg()["auto_switch_seconds"]):
				do_task(c, "agujas")
				dirty = true
		"anden":
			r["stop_t"] = float(r["stop_t"]) + dt
			r["auto_t"] = float(r["auto_t"]) + dt * pow(1.15, module_level(r, "gruas")) * (1.6 if int(r["level"]) >= 3 else 1.0)
			if float(r["auto_t"]) >= float(cfg()["auto_unload_seconds"]):
				r["auto_t"] = 0.0
				if not containers(c).is_empty():
					do_task(c, "portico")
					dirty = true
			# Sale cuando no queda nada y ha dado tiempo a revisar la carga
			if containers(c).is_empty():
				var pending: bool = (work_block(c, "vagones") == "" or work_block(c, "aduana") == "") and float(r["stop_t"]) < float(cfg()["max_stop_seconds"])
				if not pending or not _covered_or_playing(r):
					depart(c, r)
					dirty = true
	for s: String in SECTIONS:
		for pu: Dictionary in r["sections"][s]:
			var wk: Dictionary = pu["worker"]
			if wk.is_empty():
				continue
			var speed: float = float(wk["speed"]) * (pow(1.15, module_level(r, "gruas")) if s == "portico" else 1.0)
			pu["carry"] = minf(float(pu["carry"]) + dt * speed / float(section_def(s)["seconds"]), 1.0)
			if float(pu["carry"]) >= 1.0 and work_block(c, s) == "":
				pu["carry"] = 0.0
				do_task(c, s)
				dirty = true
	for v: Dictionary in (r["voyages"] as Array).duplicate():
		if float(v["eta"]) > 0.0 and t >= float(v["eta"]):
			(r["voyages"] as Array).erase(v)
			var paid: float = float(v["value"]) * (1.0 - float(v.get("damage", 0.0)))
			var note: String = ""
			if bool(v.get("fined", false)):
				paid *= 1.0 - float(cfg()["customs_fine"])
				note = " (multa de aduana)"
			c.till_add(int(terminal(c)["uid"]), int(round(paid)))
			Books.add(c, int(terminal(c)["uid"]), "ventas", int(round(paid)))
			c.stat("coins_sales", int(round(paid)))
			c.add_xp(int(v["xp"]))
			c.message.emit("Tren: %s ha pagado %d monedas%s" % [v["client"], int(round(paid)), note])
			dirty = true
	return dirty


## El tren espera un poco si queda carga o aduana por revisar y todavía no ha pasado el minuto de cortesía.
static func _covered_or_playing(r: Dictionary) -> bool:
	if float(r["stop_t"]) < 60.0:
		return true
	for s: String in ["vagones", "aduana"]:
		for pu: Dictionary in r["sections"][s]:
			if not (pu["worker"] as Dictionary).is_empty():
				return true
	return false
