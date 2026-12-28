class_name Bank
extends RefCounted
## Banco central: presta según la solvencia (ventas, bienes, deuda y morosidad). Los préstamos se devuelven en
## cuotas iguales al cerrar cada semana. Si una cuota no se paga, se suma un recargo y pasa a la semana siguiente.


static func cfg() -> Dictionary:
	return Catalog.data()["bank"]


static func is_open(c: Company) -> bool:
	return c.has_factory() and (c.level >= int(cfg()["level"]) or c.unlock_all)


static func loans(c: Company) -> Array:
	return c.bank.get("loans", [])


static func debt(c: Company) -> int:
	var t: float = 0.0
	for l: Dictionary in loans(c):
		t += float(l["left"])
	return int(ceil(t))


## Suma de cuotas de esta semana.
static func quota(c: Company) -> int:
	var t: int = 0
	for l: Dictionary in loans(c):
		t += _due(l)
	return t


static func _due(l: Dictionary) -> int:
	return mini(int(l["quota"]), int(ceil(float(l["left"]) * (1.0 + float(l["rate"])))))


static func overdue(c: Company) -> bool:
	return loans(c).any(func(l: Dictionary) -> bool: return int(l["late"]) > 0)


## Valor de lo construido (lo que costó) más el dinero de la empresa.
static func assets(c: Company) -> int:
	var t: float = float(c.coins)
	for b: Dictionary in c.buildings:
		t += float(Catalog.item(str(b["kind"]))["cost"])
		if b.has("factory"):
			for lv: int in range(1, int(b["factory"]["level"])):
				t += float(Plant.cost_from(c, b["factory"], lv))
		elif b.has("school") or b.has("fire"):
			var sv: Dictionary = b["school"] if b.has("school") else b["fire"]
			for i: int in range(1, int(sv["level"])):
				t += float((School.cfg() if b.has("school") else FireHouse.cfg())["levels"][i]["cost"])
		elif b.has("hall"):
			for i: int in range(1, int(b["hall"]["level"])):
				t += float(Hood.cfg()["levels"][i]["cost"])
		elif b.has("cafe"):
			for i: int in range(1, int(b["cafe"]["level"])):
				t += float(Cafe.cfg(b["cafe"])["levels"][i]["cost"])
	return int(t)


## Ventas de una semana: la mejor entre la última cerrada y la que va en marcha.
static func weekly_sales(c: Company) -> int:
	return int(maxf(float(c.week.get("in", 0.0)), float(c.last_week.get("in", 0.0))))


## Cinco partes que suman la solvencia (0 a 100): [nombre, puntos, máximo].
static func parts(c: Company) -> Array:
	var a: int = assets(c)
	var ok: int = int(c.bank.get("ok", 0))
	var miss: int = int(c.bank.get("miss", 0))
	var ratio: float = float(debt(c)) / maxf(1.0, float(a))
	return [["Ventas de la semana", int(minf(30.0, weekly_sales(c) / 400.0)), 30], ["Lo que vale tu empresa", int(minf(25.0, a / 1600.0)), 25],
		["Poca deuda", int(20.0 * clampf(1.0 - ratio * 2.0, 0.0, 1.0)), 20], ["Pagos al día", clampi(25 + ok * 2 - miss * 12 - (15 if c.owed > 0 else 0), 0, 25), 25]]


static func score(c: Company) -> int:
	var t: int = 0
	for p: Array in parts(c):
		t += int(p[1])
	return clampi(t, 0, 100)


static func grade(c: Company) -> Dictionary:
	var s: int = score(c)
	for g: Dictionary in cfg()["grades"]:
		if s >= int(g["from"]):
			return g
	return cfg()["grades"][-1]


## Lo que aún te prestaría, en centenas.
static func limit(c: Company) -> int:
	# Ni más de la mitad de lo que vale la empresa ni más de lo que puede devolver con sus ventas
	var top: float = minf(assets(c) * 0.5, 1000.0 + weekly_sales(c) * 4.0) * (0.35 + score(c) / 100.0) - debt(c)
	return maxi(0, int(top / 100.0) * 100)


## Por qué no presta ("" si presta).
static func block(c: Company) -> String:
	if overdue(c):
		return "Tienes una cuota sin pagar: ponte al día para pedir otro"
	if loans(c).size() >= int(cfg()["max_loans"]):
		return "Ya tienes %d préstamos" % int(cfg()["max_loans"])
	if limit(c) < int(cfg()["min"]):
		return "Con tu deuda de ahora no te prestan más"
	return ""


## Condiciones: {quota, total, rate}. Cuota fija (sistema francés).
static func quote(c: Company, amount: int, weeks: int) -> Dictionary:
	var r: float = float(grade(c)["rate"])
	var q: int = int(ceil(amount * r / (1.0 - pow(1.0 + r, -weeks))))
	return {"quota": q, "total": q * weeks, "rate": r}


static func borrow(c: Company, amount: int, weeks: int) -> bool:
	if block(c) != "" or amount <= 0 or amount > limit(c) or not (cfg()["terms"] as Array).has(float(weeks)) and not (cfg()["terms"] as Array).has(weeks):
		return false
	var q: Dictionary = quote(c, amount, weeks)
	if not c.bank.has("loans"):
		c.bank["loans"] = []
	(c.bank["loans"] as Array).append({"amount": amount, "left": float(amount), "rate": q["rate"], "quota": q["quota"], "weeks": weeks, "paid": 0, "late": 0})
	c.coins += amount
	c.stat("loans")
	c.message.emit("El banco te presta %d monedas: %d cuotas de %d" % [amount, weeks, int(q["quota"])])
	c.changed.emit()
	return true


## Devolverlo todo antes de tiempo: solo se paga lo que falta, sin comisión.
static func repay(c: Company, i: int) -> bool:
	var l: Dictionary = loans(c)[i]
	var n: int = int(ceil(float(l["left"])))
	if c.coins < n:
		return false
	c.coins -= n
	loans(c).remove_at(i)
	c.bank["ok"] = int(c.bank.get("ok", 0)) + 1
	c.message.emit("Préstamo devuelto")
	c.changed.emit()
	return true


## Cobro de las cuotas al cerrar la semana: {paid, missed}.
static func settle(c: Company) -> Dictionary:
	var paid: int = 0
	var missed: int = 0
	for l: Dictionary in loans(c).duplicate():
		var q: int = _due(l)
		if c.coins < q:
			l["late"] = int(l["late"]) + 1
			l["left"] = float(l["left"]) + int(l["quota"]) * float(cfg()["surcharge"])
			c.bank["miss"] = int(c.bank.get("miss", 0)) + 1
			missed += 1
			continue
		c.coins -= q
		paid += q
		l["left"] = float(l["left"]) * (1.0 + float(l["rate"])) - q
		l["late"] = 0
		l["paid"] = int(l["paid"]) + 1
		c.bank["ok"] = int(c.bank.get("ok", 0)) + 1
		if float(l["left"]) < 1.0:
			loans(c).erase(l)
	return {"paid": paid, "missed": missed}


static func load_bank(d: Dictionary) -> Dictionary:
	for l: Dictionary in d.get("loans", []):
		for k: String in ["amount", "quota", "weeks", "paid", "late"]:
			l[k] = int(l[k])
	return d
