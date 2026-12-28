class_name Plant
extends RefCounted
## Niveles de fábrica y de sección (estilo Clash of Clans), automatización con robots, desgaste,
## averías, mantenimiento y equipo de mantenimiento. Todo estático sobre el diccionario de fábrica.
## Nivel de fábrica 1-10: una sola mejora que lo sube todo (secciones, puestos y patio).
## Nivel 10 = automatizada (un robot y una persona por sección, gasta electricidad).
## Lo que añade cada nivel depende de la fábrica (ver Perks).

const MAX_LEVEL: int = 10


static func cfg() -> Dictionary:
	return Catalog.data()["plant"]


# ---------------------------------------------------------------- datos y migración
## Completa los campos nuevos (partidas antiguas: las secciones heredan el nivel de la fábrica).
static func ensure(f: Dictionary) -> void:
	if not f.has("wear"):
		f["wear"] = {}
	for s: String in Company.SECTIONS:
		if not f["wear"].has(s):
			f["wear"][s] = 0.0
	for k: String in ["fault", "mechanic", "robot_carry", "annex"]:
		if not f.has(k):
			f[k] = {}
	if not f.has("build_until"):
		f["build_until"] = 0.0
	if not f.has("transit"):
		f["transit"] = []
	if int(f.get("synced", 0)) != int(f.get("level", 1)) and f.has("sections"):
		_sync(f)


## El nivel de la fábrica lo sube todo: puestos de cada sección e instalaciones del patio.
static func _sync(f: Dictionary) -> void:
	f["synced"] = int(f.get("level", 1))
	f.erase("slevel")
	if not f["sections"].has("acabado"):
		f["sections"]["acabado"] = []
	for s: String in Company.SECTIONS:
		var list: Array = f["sections"][s]
		var want: int = puestos_for(f, s) if is_open(f, s) else 0
		while list.size() < want:
			list.append({"worker": {}, "carry": 0.0})
		while list.size() > want:
			var p: Dictionary = list.pop_back()
			f["severance"] = float(f.get("severance", 0.0)) + Payroll.due(p["worker"])
	for a: Dictionary in Perks.annexes(str(f.get("type", ""))):
		f["annex"][str(a["id"])] = Perks.annex_level(f, str(a["id"]))


## Todas las secciones están abiertas desde el principio menos Acabado.
static func is_open(f: Dictionary, s: String) -> bool:
	return s != "acabado" or int(f.get("level", 1)) >= int(Catalog.data()["finish"]["level"])


## Partidas con el máximo antiguo (6).
static func migrate_levels(f: Dictionary) -> void:
	if int(f["level"]) >= 6:
		f["level"] = MAX_LEVEL


static func section_level(f: Dictionary, _s: String) -> int:
	return int(f.get("level", 1))


static func automated(f: Dictionary, s: String) -> bool:
	return section_level(f, s) >= MAX_LEVEL


static func robots(f: Dictionary) -> int:
	var n: int = 0
	for s: String in Company.SECTIONS:
		n += 1 if automated(f, s) else 0
	return n


static func puestos_for(f: Dictionary, s: String) -> int:
	var t: Dictionary = cfg()["puestos"]
	var row: Array = t["produccion"] if s == "produccion" else t["otros"]
	return int(row[clampi(section_level(f, s) - 1, 0, row.size() - 1)])


static func speed_mult(f: Dictionary, s: String) -> float:
	var m: float = 1.0 + float(cfg()["section_speed_bonus"]) * (section_level(f, s) - 1)
	var fault: Dictionary = f.get("fault", {})
	if not fault.is_empty() and str(fault["section"]) == s and str(fault["type"]) == "leve":
		m *= 0.5
	if building(f):
		m *= 0.5
	return m


# ---------------------------------------------------------------- mejora de fábrica (con obra)
static func building(f: Dictionary) -> bool:
	return float(f.get("build_until", 0.0)) > 0.0


static func factory_cost(c: Company, f: Dictionary) -> int:
	return cost_from(c, f, c.factory_level(f))


## Subir desde el nivel `lv`: la obra y la maquinaria de las cuatro secciones.
static func cost_from(c: Company, f: Dictionary, lv: int) -> int:
	var costs: Array = cfg()["factory_costs"]
	if lv - 1 >= costs.size():
		return -1
	var secs: float = float(cfg()["section_costs"][lv - 2]) * 4.0 if lv >= 2 else 0.0
	return int(round((float(costs[lv - 1]) + secs) * float(c.ftype(f)["upgrade_factor"]) / 100.0)) * 100


static func build_seconds(c: Company, f: Dictionary) -> float:
	var t: Array = cfg()["factory_build_seconds"]
	return float(t[clampi(c.factory_level(f) - 1, 0, t.size() - 1)])


## Lista de requisitos para el siguiente nivel: [{text, ok}].
static func factory_reqs(c: Company, f: Dictionary) -> Array[Dictionary]:
	var lv: int = c.factory_level(f)
	var out: Array[Dictionary] = []
	if lv >= MAX_LEVEL:
		return out
	var pl: int = int(cfg()["factory_req_player_level"][lv - 1])
	if pl > 1:
		out.append({"text": "Tu nivel de empresa: %d" % pl, "ok": c.level >= pl or c.unlock_all})
	var sh: int = int(cfg()["factory_req_shipped"][lv - 1])
	if sh > 0:
		out.append({"text": "%d pedidos enviados (llevas %d)" % [sh, c.stat_value("orders_shipped")], "ok": c.stat_value("orders_shipped") >= sh or c.unlock_all})
	if lv == 7:
		out.append({"text": "Tener planta de reciclaje", "ok": not Recycle.plant_building(c).is_empty() or c.unlock_all})
	out.append({"text": "Monedas: %d" % factory_cost(c, f), "ok": c.coins >= factory_cost(c, f)})
	return out


static func factory_block(c: Company, f: Dictionary) -> String:
	if c.factory_level(f) >= MAX_LEVEL:
		return "Nivel máximo"
	if building(f):
		return "Ya hay una obra en marcha"
	for r: Dictionary in factory_reqs(c, f):
		if not bool(r["ok"]):
			return "Falta: " + str(r["text"])
	return ""


static func upgrade_factory(c: Company, f: Dictionary) -> bool:
	if factory_block(c, f) != "":
		return false
	Books.add(c, c.uid_of(f), "obras", -factory_cost(c, f))
	c.coins -= factory_cost(c, f)
	var secs: float = build_seconds(c, f)
	if secs <= 0.0:
		_finish_build(c, f)
	else:
		f["build_until"] = c.now() + secs
		c.add_trip("obra", c.uid_of(f), 20.0, true, 4, true)
		c.message.emit("Obra en marcha: la fábrica sube a nivel %d en %s (mientras, trabaja al 50 %%)" % [c.factory_level(f) + 1, clock(secs)])
	c.changed.emit()
	return true


static func _finish_build(c: Company, f: Dictionary) -> void:
	f["build_until"] = 0.0
	f["level"] = c.factory_level(f) + 1
	c.premieres.append({"uid": c.uid_of(f), "level": int(f["level"])})
	c.stat("upgrades")
	ensure(f)
	c.message.emit("¡Fábrica mejorada a nivel %d · %s!%s" % [c.factory_level(f), Perks.level_name(f), " Ya puedes usar el puesto de Acabado" if c.factory_level(f) == int(Catalog.data()["finish"]["level"]) else ""])


static func build_left(c: Company, f: Dictionary) -> float:
	return maxf(0.0, float(f.get("build_until", 0.0)) - c.now()) if building(f) else 0.0


static func speedup_gems(c: Company, f: Dictionary) -> int:
	return maxi(1, ceili(build_left(c, f) / 60.0 / float(cfg()["speedup_gem_minutes"])))


static func speedup(c: Company, f: Dictionary) -> bool:
	if not building(f) or c.gems < speedup_gems(c, f):
		return false
	c.gems -= speedup_gems(c, f)
	_finish_build(c, f)
	c.changed.emit()
	return true


static func clock(secs: float) -> String:
	var s: int = int(ceil(secs))
	if s >= 3600:
		return "%d h %02d min" % [s / 3600, (s % 3600) / 60]
	if s >= 60:
		return "%d min %02d s" % [s / 60, s % 60]
	return "%d s" % s


# ---------------------------------------------------------------- desgaste y averías
static func faults_on(c: Company) -> bool:
	return c.level >= int(cfg()["wear"]["min_player_level"])


static func fault_in(f: Dictionary, s: String) -> Dictionary:
	var fault: Dictionary = f.get("fault", {})
	return fault if not fault.is_empty() and str(fault["section"]) == s else {}


## La sección está parada por una avería media o grave.
static func blocked(f: Dictionary, s: String) -> bool:
	var fault: Dictionary = fault_in(f, s)
	return not fault.is_empty() and str(fault["type"]) != "leve"


static func wear(f: Dictionary, s: String) -> float:
	ensure(f)
	return float(f["wear"].get(s, 0.0))


## Suma desgaste a una sección y puede provocar una avería.
static func add_wear(c: Company, f: Dictionary, s: String, amount: float, robot: bool = false) -> void:
	if not faults_on(c):
		return
	ensure(f)
	var w: Dictionary = cfg()["wear"]
	var mult: float = 1.0
	if robot:
		mult *= float(w["robot_mult"])
		if (f["mechanic"] as Dictionary).is_empty():
			mult *= float(w["no_mech_robot_mult"])
	if not (f["mechanic"] as Dictionary).is_empty():
		mult *= float(w["mech_mult"])
	var v: float = minf(100.0, wear(f, s) + amount * mult)
	f["wear"][s] = v
	if not (f["fault"] as Dictionary).is_empty():
		return
	var from: float = float(w["risk_from"])
	if v >= 100.0 or (v > from and c.rng.randf() < (v - from) / 400.0):
		breakdown(c, f, s)


static func breakdown(c: Company, f: Dictionary, s: String, kind: String = "") -> void:
	var fl: Dictionary = cfg()["faults"]
	if kind == "":
		var roll: float = c.rng.randf()
		kind = "grave"
		var acc: float = 0.0
		for k: String in ["leve", "media", "grave"]:
			acc += float(fl[k]["weight"])
			if roll < acc:
				kind = k
				break
	f["fault"] = {"section": s, "type": kind, "since": c.now(), "tech_until": 0.0}
	var loss: float = float(fl[kind].get("stock_loss", 0.0)) * FireHouse.loss_mult(c)
	var lost: int = int(round(int(f["stock"]) * loss))
	f["stock"] = int(f["stock"]) - lost
	c.stat("breakdowns")
	c.message.emit("⚠ Avería %s en %s: %s%s" % [kind, Company.SECTION_NAMES[s], fl[kind]["what"], " · %d unidades estropeadas" % lost if lost > 0 else ""])
	c.breakdown.emit(s)
	c.changed.emit()


static func repair_cost(c: Company, f: Dictionary) -> int:
	var fault: Dictionary = f["fault"]
	if fault.is_empty():
		return 0
	return int(round(float(cfg()["faults"][str(fault["type"])]["cost"]) * float(c.ftype(f)["upgrade_factor"]) * FireHouse.price_mult(c)))


static func repair(c: Company, f: Dictionary, by_player: bool = true) -> void:
	if (f["fault"] as Dictionary).is_empty():
		return
	var s: String = str(f["fault"]["section"])
	f["fault"] = {}
	f["wear"][s] = 20.0
	c.stat("repairs")
	c.message.emit("🔧 %s reparada%s" % [Company.SECTION_NAMES[s], "" if by_player else " por el técnico"])
	c.changed.emit()


## Llama al técnico externo: cuesta monedas y tarda un rato.
static func call_technician(c: Company, f: Dictionary) -> bool:
	var fault: Dictionary = f["fault"]
	if fault.is_empty() or float(fault.get("tech_until", 0.0)) > 0.0 or c.coins < repair_cost(c, f):
		return false
	Books.add(c, c.uid_of(f), "averias", -repair_cost(c, f))
	c.coins -= repair_cost(c, f)
	var secs: float = float(cfg()["faults"][str(fault["type"])]["seconds"]) * FireHouse.time_mult(c)
	fault["tech_until"] = c.now() + secs
	c.message.emit("El técnico llega a %s: reparación en %s" % [Company.SECTION_NAMES[str(fault["section"])], clock(secs)])
	c.changed.emit()
	return true


static func maintenance_cost(c: Company, f: Dictionary, s: String) -> int:
	return int(round(float(cfg()["maintenance_cost"]) * section_level(f, s) * float(c.ftype(f)["upgrade_factor"])))


static func maintain(c: Company, f: Dictionary, s: String) -> bool:
	if c.coins < maintenance_cost(c, f, s) or wear(f, s) <= 0.0:
		return false
	Books.add(c, c.uid_of(f), "averias", -maintenance_cost(c, f, s))
	c.coins -= maintenance_cost(c, f, s)
	f["wear"][s] = 0.0
	c.message.emit("Mantenimiento hecho en %s" % Company.SECTION_NAMES[s])
	c.changed.emit()
	return true


static func hire_mechanic(c: Company, f: Dictionary, name: String) -> bool:
	var m: Dictionary = cfg()["mechanic"]
	if not (f["mechanic"] as Dictionary).is_empty() or c.coins < Payroll.hire_fee(float(m["salary"])):
		return false
	c.coins -= Payroll.hire_fee(float(m["salary"]))
	f["mechanic"] = {"name": name, "salary": float(m["salary"])}
	c.stat("hires")
	c.message.emit("%s se une al equipo de mantenimiento" % name)
	c.changed.emit()
	return true


static func fire_mechanic(c: Company, f: Dictionary) -> void:
	Payroll.leave(c, f["mechanic"])
	f["mechanic"] = {}
	c.changed.emit()


## Luz de los robots por minuto. Se suma a las facturas de la semana.
static func power_per_min(f: Dictionary) -> float:
	return robots(f) * float(cfg()["robot"]["power_per_min"]) * Perks.mult(f, "power_mult")


# ---------------------------------------------------------------- paso del tiempo
## Obra, técnico, mecánico y robots. Devuelve true si cambió algo.
static func tick(c: Company, f: Dictionary, dt: float) -> bool:
	ensure(f)
	var dirty: bool = false
	if building(f) and c.now() >= float(f["build_until"]):
		_finish_build(c, f)
		dirty = true
	var fault: Dictionary = f["fault"]
	if not fault.is_empty():
		var tu: float = float(fault.get("tech_until", 0.0))
		if tu > 0.0 and c.now() >= tu:
			repair(c, f, false)
			dirty = true
		elif not (f["mechanic"] as Dictionary).is_empty():
			var auto: float = float(cfg()["mechanic"]["auto_repair_seconds"]) * (1.0 if str(fault["type"]) == "leve" else 2.0) * FireHouse.time_mult(c)
			if c.now() - float(fault["since"]) >= auto:
				repair(c, f, false)
				dirty = true
	# Robots: trabajan como un trabajador muy rápido en las secciones automatizadas
	var rb: Dictionary = cfg()["robot"]
	for s: String in Company.SECTIONS:
		if not automated(f, s) or blocked(f, s):
			continue
		var carry: float = float(f["robot_carry"].get(s, 0.0)) + dt * float(rb["speed"]) * speed_mult(f, s) / c.section_seconds(f, s)
		if carry >= 1.0:
			if c.work_unit(f, s, {"speed": float(rb["speed"]), "precision": float(rb["precision"])}, true):
				carry = 0.0
				dirty = true
			else:
				carry = 1.0
		f["robot_carry"][s] = carry
	return dirty


# ---------------------------------------------------------------- iconos del mapa
## Aviso más importante de la fábrica para la burbuja del mapa: {icon, color, panel, text} o {}.
static func map_icon(c: Company, f: Dictionary) -> Dictionary:
	ensure(f)
	if not (f["fault"] as Dictionary).is_empty():
		return {"icon": "⚠", "color": Color("ff4b55"), "panel": "fault:" + str(f["fault"]["section"]), "text": "Avería en %s" % str(Company.SECTION_NAMES[str(f["fault"]["section"])])}
	if building(f):
		return {"icon": "⏳", "color": Color("ffffff"), "panel": "upgrade", "text": Plant.clock(build_left(c, f)), "progress": 1.0 - build_left(c, f) / maxf(1.0, build_seconds_for_level(int(f["level"])))}
	var busy: Dictionary = {}
	for s: String in Company.SECTIONS:
		var hired: bool = automated(f, s)
		for p: Dictionary in f["sections"][s]:
			hired = hired or not (p["worker"] as Dictionary).is_empty()
		busy[s] = hired
	if not c.packed_orders(f).is_empty() and not bool(busy["expedicion"]):
		return {"icon": "!", "color": Color("ff8c1f"), "panel": "section:expedicion", "text": "Hay pedidos listos para enviar"}
	if int(f["incoming"]) > 0 and not bool(busy["recepcion"]):
		return {"icon": "!", "color": Color("ff8c1f"), "panel": "section:recepcion", "text": "Ha llegado mercancía: revísala"}
	for s: String in Company.CHAIN:
		if not bool(busy[s]) and c.work_block(f, s) == "":
			return {"icon": "!", "color": Color("ff8c1f"), "panel": "section:" + s, "text": "%s te espera" % Company.SECTION_NAMES[s]}
	var products: int = 0
	for v: Variant in f["products"]:
		products += int(v)
	if int(f["incoming"]) == 0 and int(f["stock"]) == 0 and products == 0 and (f["shipments"] as Array).is_empty() and c.transit_boxes(f) == 0 and Transfer.inbound(f) == 0 and c.packed_orders(f).is_empty():
		return {"icon": "!", "color": Color("ff8c1f"), "panel": "section:recepcion", "text": "Parada: compra mercancía"}
	return {}


static func build_seconds_for_level(level_now: int) -> float:
	var t: Array = cfg()["factory_build_seconds"]
	return float(t[clampi(level_now - 1, 0, t.size() - 1)])
