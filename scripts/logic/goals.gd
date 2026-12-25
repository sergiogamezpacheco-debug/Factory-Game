class_name Goals
extends RefCounted
## Misiones diarias (3 al día, se renuevan a medianoche), cadena semanal de 5 pasos con temática
## y logros permanentes con niveles bronce, plata y oro. Todo se mide con Company.stats.

## [id, estadística, objetivo base, texto, requisito]
const DAILY: Array = [
	["boxes", "boxes_checked", 30, "Revisa %d cajas en Recepción", ""],
	["products", "products_made", 40, "Fabrica %d productos", ""],
	["orders", "orders_shipped", 5, "Envía %d pedidos", ""],
	["perfect3", "perfect_streak3", 1, "Consigue 3 «¡Perfecto!» seguidos", ""],
	["sales", "coins_sales", 2000, "Gana %d monedas con ventas", ""],
	["hire", "hires", 1, "Contrata a un trabajador", ""],
	["export", "exports", 1, "Exporta un pedido por barco", "port"],
	["repair", "repairs", 1, "Repara una avería", "faults"],
	["recycle", "recycled", 20, "Recicla %d residuos", "recycle"],
	["flowers", "orders_floristeria", 3, "Envía %d pedidos de flores", "flowers"],
	["event", "events_won", 1, "Supera el evento de la temporada", "event"],
	["cafe", "cafe_served", 15, "Atiende a %d clientes en la cafetería", "cafe"],
]

## Temas semanales: [nombre, [[estadística, objetivo, texto], ...]]
const WEEKLY: Array = [
	["Semana dulce", [["products_made", 150, "Fabrica %d productos"], ["orders_shipped", 10, "Envía %d pedidos"], ["perfects", 10, "Consigue %d «¡Perfecto!»"], ["coins_sales", 5000, "Gana %d monedas con ventas"], ["upgrades", 1, "Haz una mejora"]]],
	["Semana logística", [["orders_shipped", 8, "Envía %d pedidos"], ["boxes_checked", 120, "Revisa %d cajas"], ["orders_shipped", 20, "Envía %d pedidos más"], ["coins_sales", 6000, "Gana %d monedas con ventas"], ["upgrades", 1, "Haz una mejora"]]],
	["Semana verde", [["recycled", 30, "Recicla %d residuos"], ["orders_shipped", 8, "Envía %d pedidos"], ["recycle_sales", 300, "Vende %d monedas de material reciclado"], ["recycled", 80, "Recicla %d residuos más"], ["upgrades", 1, "Haz una mejora"]]],
	["Semana de crecimiento", [["hires", 2, "Contrata a %d trabajadores"], ["upgrades", 1, "Haz una mejora"], ["products_made", 300, "Fabrica %d productos"], ["coins_sales", 8000, "Gana %d monedas con ventas"], ["upgrades", 2, "Haz %d mejoras"]]],
]

## [id, nombre, estadística, [bronce, plata, oro], descripción, secreto]
const ACH: Array = [
	["halcon", "Ojo de halcón", "boxes_checked", [100, 1000, 10000], "Cajas revisadas", false],
	["fabricante", "Maestro fabricante", "products_made", [500, 5000, 50000], "Productos fabricados", false],
	["empaquetado", "Rey del empaquetado", "orders_shipped", [50, 500, 5000], "Pedidos enviados", false],
	["lobo", "Lobo de mar", "exports", [10, 100, 1000], "Contenedores exportados", false],
	["poligono", "Polígono propio", "factories", [3, 6, 10], "Fábricas construidas", false],
	["jefe", "Gran jefe", "workers", [5, 20, 50], "Trabajadores contratados a la vez", false],
	["perfeccionista", "Perfeccionista", "perfects", [10, 100, 1000], "«¡Perfecto!» conseguidos", false],
	["manitas", "Manitas", "repairs", [5, 50, 500], "Averías reparadas", false],
	["comercial", "Comercial estrella", "coins_sales", [10000, 100000, 1000000], "Monedas ganadas con ventas", false],
	["arquitecto", "Arquitecto", "upgrades", [5, 25, 60], "Mejoras hechas", false],
	["verde", "Verde de verdad", "recycled", [100, 1000, 10000], "Residuos reciclados", false],
	["barista", "Maestro barista", "cafe_served", [50, 500, 5000], "Clientes atendidos en la cafetería", false],
	["panadero", "Manos en la masa", "bakery_served", [50, 500, 5000], "Clientes atendidos en la panadería", false],
	["parrilla", "Rey de la plancha", "truck_served", [50, 500, 5000], "Clientes atendidos en el food truck", false],
	["historia", "Amigo del polígono", "story_done", [3, 8, 15], "Misiones de los personajes", false],
	["florista", "Mano verde", "orders_floristeria", [20, 200, 2000], "Pedidos de flores enviados", false],
	["puntual", "Siempre a tiempo", "on_time", [25, 250, 2500], "Entregas con prima por rapidez", false],
	["fiestas", "Alma de la fiesta", "events_won", [3, 15, 50], "Eventos de temporada superados", false],
	["retos", "Rey del reto", "daily_won", [5, 30, 100], "Retos del día superados", false],
	["noctambulo", "Noctámbulo", "night_play", [1], "Juega a las 3 de la madrugada", true],
	["marinero", "Marinero", "boat_departures", [50], "Barcos que han zarpado", true],
]
const TIER_NAMES: Array[String] = ["Bronce", "Plata", "Oro"]
const TIER_GEMS: Array[int] = [2, 5, 10]


static func value(c: Company, key: String) -> int:
	match key:
		"factories":
			return c.factories().size()
		"workers":
			return c.workers()
	return c.stat_value(key)


static func _date(c: Company) -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(int(c.now()) + _tz())


static func _tz() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0)) * 60


static func day_key(c: Company) -> String:
	var d: Dictionary = _date(c)
	return "%04d-%02d-%02d" % [d["year"], d["month"], d["day"]]


static func week_key(c: Company) -> int:
	return int(floor((c.now() + _tz()) / 86400.0 + 3.0) / 7.0)


static func scaled(c: Company, base: int) -> int:
	var v: float = base * (1.0 + 0.15 * (mini(c.level, 20) - 1))
	return int(round(v / 5.0)) * 5 if base >= 20 else maxi(1, int(round(v)))


static func _available(c: Company, need: String) -> bool:
	match need:
		"port":
			return not c.port().is_empty()
		"faults":
			return Plant.faults_on(c)
		"event":
			return not Events.offer(c).is_empty()
		"flowers":
			return Events.owns(c, "floristeria")
		"cafe":
			return not Cafe.building(c).is_empty()
		"recycle":
			return not Recycle.plant_building(c).is_empty()
	return true


## Renueva misiones al cambiar el día o la semana, marca la jugada nocturna y avisa de lo completado.
static func tick(c: Company) -> void:
	var g: Dictionary = c.goals
	var t: float = c.now()
	if t - float(g.get("_chk", 0.0)) < 5.0:
		return
	g["_chk"] = t
	var day: String = day_key(c)
	if str(g.get("day", "")) != day:
		_new_day(c, day)
	if int(g.get("week", -1)) != week_key(c):
		g["week"] = week_key(c)
		g["wstep"] = 0
		g["wbase"] = value(c, str(weekly_steps(c)[0][0]))
		g["wclaimed"] = false
	if int(_date(c)["hour"]) == 3 and str(g.get("night", "")) != day:
		g["night"] = day
		c.stat("night_play")
	# Avisos de completado (una vez cada uno)
	var seen: Dictionary = g.get("seen", {})
	for m: Dictionary in daily(c):
		var k: String = "d:%s:%s" % [day, m["id"]]
		if bool(m["done"]) and not bool(m["claimed"]) and not seen.has(k):
			seen[k] = true
			c.goal_done.emit("Misión completada: " + str(m["text"]))
	var w: Dictionary = weekly(c)
	if not w.is_empty() and bool(w["done"]):
		var k2: String = "w:%d:%d" % [int(g["week"]), int(g["wstep"])]
		if not seen.has(k2):
			seen[k2] = true
			c.goal_done.emit("Paso semanal completado: " + str(w["text"]))
	for a: Dictionary in achievements(c):
		if int(a["ready"]) > int(a["claimed"]):
			var k3: String = "a:%s:%d" % [a["id"], int(a["ready"])]
			if not seen.has(k3):
				seen[k3] = true
				c.goal_done.emit("¡Logro %s · %s!" % [a["name"], TIER_NAMES[int(a["ready"]) - 1] if (a["tiers"] as Array).size() > 1 else "conseguido"])
	g["seen"] = seen


static func _new_day(c: Company, day: String) -> void:
	var g: Dictionary = c.goals
	g["day"] = day
	g["day_bonus"] = false
	g["seen"] = {}
	var pool: Array = []
	for m: Array in DAILY:
		if _available(c, str(m[4])):
			pool.append(m)
	var r := RandomNumberGenerator.new()
	r.seed = hash(day)
	var list: Array = []
	while list.size() < 3 and not pool.is_empty():
		var m: Array = pool.pop_at(r.randi_range(0, pool.size() - 1))
		list.append({"id": m[0], "stat": m[1], "target": scaled(c, int(m[2])), "base": value(c, str(m[1])), "claimed": false})
	g["daily"] = list


static func daily(c: Company) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m: Dictionary in c.goals.get("daily", []):
		var def: Array = []
		for d: Array in DAILY:
			if str(d[0]) == str(m["id"]):
				def = d
		var prog: int = value(c, str(m["stat"])) - int(m["base"])
		var target: int = int(m["target"])
		var text: String = str(def[3]) % target if str(def[3]).contains("%d") else str(def[3])
		out.append({"id": m["id"], "text": text, "progress": mini(prog, target), "target": target, "done": prog >= target, "claimed": bool(m["claimed"]),
				"coins": 80 + 40 * c.level, "xp": 30 + 10 * c.level})
	return out


static func claim_daily(c: Company, id: String) -> bool:
	for i: int in (c.goals.get("daily", []) as Array).size():
		var m: Dictionary = c.goals["daily"][i]
		var info: Dictionary = daily(c)[i]
		if str(m["id"]) == id and bool(info["done"]) and not bool(m["claimed"]):
			m["claimed"] = true
			c.coins += int(info["coins"])
			c.add_xp(int(info["xp"]))
			Pass.earn(c, "daily")
			var all: bool = true
			for x: Dictionary in c.goals["daily"]:
				all = all and bool(x["claimed"])
			if all and not bool(c.goals.get("day_bonus", false)):
				c.goals["day_bonus"] = true
				c.gems += 5
				c.message.emit("¡Las 3 misiones de hoy completadas! +5 💎")
			c.changed.emit()
			return true
	return false


static func weekly_steps(c: Company) -> Array:
	return WEEKLY[posmod(week_key(c), WEEKLY.size())][1]


static func weekly_name(c: Company) -> String:
	return str(WEEKLY[posmod(week_key(c), WEEKLY.size())][0])


## Paso actual de la cadena semanal ({} si está terminada y cobrada).
static func weekly(c: Company) -> Dictionary:
	var g: Dictionary = c.goals
	if not g.has("wstep"):
		return {}
	var step: int = int(g["wstep"])
	var steps: Array = weekly_steps(c)
	if step >= steps.size():
		return {}
	var st: Array = steps[step]
	var prog: int = value(c, str(st[0])) - int(g["wbase"])
	var target: int = int(st[1])
	var text: String = str(st[2]) % target if str(st[2]).contains("%d") else str(st[2])
	return {"step": step, "steps": steps.size(), "text": text, "progress": clampi(prog, 0, target), "target": target, "done": prog >= target,
			"coins": 300 * (step + 1), "gems": 25 if step == steps.size() - 1 else 0}


static func claim_weekly(c: Company) -> bool:
	var w: Dictionary = weekly(c)
	if w.is_empty() or not bool(w["done"]):
		return false
	c.coins += int(w["coins"])
	c.gems += int(w["gems"])
	c.goals["wstep"] = int(w["step"]) + 1
	var steps: Array = weekly_steps(c)
	if int(c.goals["wstep"]) < steps.size():
		c.goals["wbase"] = value(c, str(steps[int(c.goals["wstep"])][0]))
	else:
		c.message.emit("¡%s completada! +%d 💎" % [weekly_name(c), int(w["gems"])])
	c.changed.emit()
	return true


static func achievements(c: Company) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var claimed: Dictionary = c.goals.get("ach", {})
	for a: Array in ACH:
		var v: int = value(c, str(a[2]))
		var tiers: Array = a[3]
		var ready: int = 0
		for i: int in tiers.size():
			if v >= int(tiers[i]):
				ready = i + 1
		var cl: int = int(claimed.get(str(a[0]), 0))
		var next: int = int(tiers[mini(cl, tiers.size() - 1)])
		out.append({"id": a[0], "name": a[1], "desc": a[4], "value": v, "tiers": tiers, "ready": ready, "claimed": cl, "next": next, "secret": bool(a[5])})
	return out


static func claim_achievement(c: Company, id: String) -> bool:
	for a: Dictionary in achievements(c):
		if str(a["id"]) == id and int(a["ready"]) > int(a["claimed"]):
			var tier: int = int(a["claimed"])
			var ach: Dictionary = c.goals.get("ach", {})
			ach[id] = tier + 1
			c.goals["ach"] = ach
			c.gems += TIER_GEMS[mini(tier, 2)]
			c.changed.emit()
			return true
	return false


## Premios por recoger (para el punto rojo del trofeo).
static func pending(c: Company) -> int:
	var n: int = 0
	for m: Dictionary in daily(c):
		n += 1 if bool(m["done"]) and not bool(m["claimed"]) else 0
	var w: Dictionary = weekly(c)
	n += 1 if not w.is_empty() and bool(w["done"]) else 0
	for a: Dictionary in achievements(c):
		n += int(a["ready"]) - int(a["claimed"])
	return n
