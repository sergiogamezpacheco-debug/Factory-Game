class_name Payroll
extends RefCounted
## Nómina semanal. Cada empleado va acumulando su sueldo mientras trabaja y se paga al cerrar la semana
## (domingo a medianoche), junto con la luz, la retirada de residuos y las cuotas del banco.
## Una semana completa son `full_hours` horas de trabajo: por encima ya no cuesta más.


static func cfg() -> Dictionary:
	return Catalog.data()["payroll"]


## Sueldo de una semana completa a partir del sueldo por minuto.
static func weekly(salary: float) -> int:
	return int(round(salary * 60.0 * float(cfg()["full_hours"]) / 10.0)) * 10


## Lo que cuesta fichar: alta y una parte de la primera semana.
static func hire_fee(salary: float) -> int:
	return int(round((float(cfg()["register"]) + weekly(salary) * float(cfg()["advance"])) / 5.0)) * 5


## Todos los empleados: [{w, uid, where}].
static func staff(c: Company) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Dictionary in c.buildings:
		var uid: int = int(b["uid"])
		if b.has("cafe"):
			for w: Dictionary in b["cafe"]["staff"]:
				out.append({"w": w, "uid": uid, "where": "Mostrador"})
		if b.has("recycle") and not (b["recycle"]["sorter"] as Dictionary).is_empty():
			out.append({"w": b["recycle"]["sorter"], "uid": uid, "where": "Clasificación"})
		for part: String in ["factory", "port", "rail"]:
			if not b.has(part):
				continue
			for s: String in b[part]["sections"]:
				for p: Dictionary in b[part]["sections"][s]:
					if not (p["worker"] as Dictionary).is_empty():
						out.append({"w": p["worker"], "uid": uid, "where": str(Company.SECTION_NAMES.get(s, s))})
			if part == "factory" and not (b[part].get("mechanic", {}) as Dictionary).is_empty():
				out.append({"w": b[part]["mechanic"], "uid": uid, "where": "Mantenimiento"})
	return out


static func due(w: Dictionary) -> float:
	return float(w.get("due", 0.0))


static func bill(c: Company, what: String, n: float) -> void:
	c.bills[what] = float(c.bills.get(what, 0.0)) + n


## Pasa el tiempo: cada empleado suma su parte y los robots, su luz.
static func accrue(c: Company, dt: float) -> void:
	for e: Dictionary in staff(c):
		var w: Dictionary = e["w"]
		var n: float = minf(float(w["salary"]) * dt / 60.0, float(weekly(float(w["salary"]))) - due(w))
		if n <= 0.0:
			continue
		w["due"] = due(w) + n
		Books.add(c, int(e["uid"]), "sueldos", -n)
	for b: Dictionary in c.factories():
		var f: Dictionary = b["factory"]
		if float(f.get("severance", 0.0)) > 0.0:
			bill(c, "sueldos", float(f["severance"]))
			f["severance"] = 0.0
		var p: float = Plant.power_per_min(f) * dt / 60.0
		if Hood.has_solar(c):
			p *= 0.5
		if p > 0.0:
			bill(c, "luz", p)
			Books.add(c, int(b["uid"]), "luz", -p)


## Despedir: se le paga lo trabajado con la próxima nómina.
static func leave(c: Company, w: Dictionary) -> void:
	if due(w) > 0.0:
		bill(c, "sueldos", due(w))


## Lo que se pagará al cerrar la semana: {sueldos, luz, residuos, banco, total}.
static func pending(c: Company) -> Dictionary:
	var wages: float = float(c.bills.get("sueldos", 0.0))
	for e: Dictionary in staff(c):
		wages += due(e["w"])
	var out: Dictionary = {"sueldos": int(ceil(wages)), "luz": int(ceil(float(c.bills.get("luz", 0.0)))),
			"residuos": int(ceil(float(c.bills.get("residuos", 0.0)))), "banco": Bank.quota(c)}
	out["total"] = int(out["sueldos"]) + int(out["luz"]) + int(out["residuos"]) + int(out["banco"])
	return out


## Lo máximo que puede costar la semana con la gente de ahora (sin luz ni residuos).
static func ceiling(c: Company) -> int:
	var t: int = 0
	for e: Dictionary in staff(c):
		t += weekly(float((e["w"] as Dictionary)["salary"]))
	return t


## Segundos que faltan para el cierre.
static func seconds_left(c: Company) -> float:
	var d: Dictionary = Time.get_datetime_dict_from_unix_time(int(c.now()) + Goals._tz())
	var from_monday: int = posmod(int(d["weekday"]) - 1, 7)
	return 604800.0 - (from_monday * 86400.0 + int(d["hour"]) * 3600.0 + int(d["minute"]) * 60.0 + int(d["second"]))


static func when(c: Company) -> String:
	var s: float = seconds_left(c)
	if s >= 172800.0:
		return "en %d días" % int(s / 86400.0)
	return "mañana" if s >= 86400.0 else "hoy a medianoche"


## Cierra la semana si toca. Tras una ausencia larga solo se cierra una.
static func tick(c: Company) -> bool:
	var k: int = Goals.week_key(c)
	if c.pay_week < 0:
		c.pay_week = k
	if c.pay_week == k:
		return false
	c.pay_week = k
	settle(c)
	return true


static func settle(c: Company) -> void:
	c.collect_all()
	var town: int = Hood.settle(c)
	var p: Dictionary = pending(c)
	var must: int = int(p["sueldos"]) + int(p["luz"]) + int(p["residuos"])
	var pay: int = mini(c.coins, must)
	c.coins -= pay
	c.owed += must - pay
	for e: Dictionary in staff(c):
		(e["w"] as Dictionary)["due"] = 0.0
	c.bills = {}
	var bank: Dictionary = Bank.settle(c)
	c.week_report = {"in": int(c.week.get("in", 0.0)) - town, "sueldos": p["sueldos"], "luz": p["luz"], "residuos": p["residuos"], "banco": bank["paid"], "missed": bank["missed"], "owed": must - pay, "barrio": town}
	c.last_week = {"in": c.week.get("in", 0.0), "out": must + int(bank["paid"])}
	c.week = {}
	c.stat("payrolls")
	c.changed.emit()


static func speed(c: Company) -> float:
	return float(cfg()["arrears_speed"]) if c.owed > 0 else 1.0


static func pay_owed(c: Company) -> bool:
	if c.owed <= 0 or c.coins < c.owed:
		return false
	c.coins -= c.owed
	c.owed = 0
	c.message.emit("Atrasos pagados: tu gente vuelve a trabajar a su ritmo")
	c.changed.emit()
	return true
