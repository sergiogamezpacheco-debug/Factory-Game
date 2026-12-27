class_name Books
extends RefCounted
## Cuentas de la empresa por horas y por negocio. Las obras se apuntan aparte: son inversión, no gasto de la hora.

const HOURS: int = 8
const NAMES: Dictionary = {"ventas": "Ventas", "sueldos": "Sueldos", "mercancia": "Mercancía", "reparto": "Reparto", "averias": "Averías y revisiones", "residuos": "Retirada de residuos", "luz": "Luz de los robots", "obras": "Obras y fichajes"}


static func hour(c: Company) -> int:
	return int(floor(c.now() / 3600.0))


## Apunta un movimiento: positivo entra, negativo sale.
static func add(c: Company, uid: int, cat: String, n: float) -> void:
	if n == 0.0:
		return
	if cat == "ventas":
		c.week["in"] = float(c.week.get("in", 0.0)) + n
	var h: String = str(hour(c))
	if not c.books.has(h):
		c.books[h] = {}
		for old: String in c.books.keys():
			if int(old) <= int(h) - HOURS:
				c.books.erase(old)
	var day: Dictionary = c.books[h]
	var k: String = str(uid)
	if not day.has(k):
		day[k] = {}
	day[k][cat] = float(day[k].get(cat, 0.0)) + n


## Movimientos por categoría en una hora (0 = esta, 1 = la anterior…). uid -1 = toda la empresa.
static func sums(c: Company, ago: int = 0, uid: int = -1) -> Dictionary:
	var out: Dictionary = {}
	var day: Dictionary = c.books.get(str(hour(c) - ago), {})
	for k: String in day:
		if uid >= 0 and int(k) != uid:
			continue
		for cat: String in day[k]:
			out[cat] = float(out.get(cat, 0.0)) + float(day[k][cat])
	return out


static func income(s: Dictionary) -> int:
	return int(round(float(s.get("ventas", 0.0))))


static func spent(s: Dictionary) -> int:
	var t: float = 0.0
	for cat: String in s:
		if cat not in ["ventas", "obras"]:
			t -= float(s[cat])
	return int(round(t))


static func profit(s: Dictionary) -> int:
	return income(s) - spent(s)


# ---------------------------------------------------------------- ritmo de cada puesto
## Unidades por minuto que puede sacar cada sección con la gente que tiene.
static func rates(c: Company, f: Dictionary) -> Dictionary:
	var size: Array = c.ftype(f)["order_size"]
	var per_order: float = (float(size[0]) + float(size[1])) / 2.0
	var per: Dictionary = {"recepcion": float(c.box_units()), "produccion": 1.0, "empaquetado": per_order, "expedicion": per_order}
	var out: Dictionary = {}
	for s: String in Company.CHAIN:
		var v: float = 0.0
		for p: Dictionary in f["sections"][s]:
			var w: Dictionary = p["worker"]
			if not w.is_empty():
				v += float(w["speed"])
		if Plant.automated(f, s):
			v += float(Plant.cfg()["robot"]["speed"])
		out[s] = 0.0 if Plant.blocked(f, s) else v * Plant.speed_mult(f, s) * float(per[s]) / c.section_seconds(f, s) * 60.0
	return out


## Qué frena a la fábrica: {section, text, action}. Sin freno, section = "".
static func brake(c: Company, f: Dictionary) -> Dictionary:
	if c.till_full(c.building_of(f)):
		return {"section": "expedicion", "text": "Caja llena: cóbrala en el mapa", "bad": true}
	for s: String in Company.CHAIN:
		if Plant.blocked(f, s):
			return {"section": s, "text": "Avería en %s" % Company.SECTION_NAMES[s], "bad": true}
	var r: Dictionary = rates(c, f)
	for s: String in Company.CHAIN:
		if float(r[s]) <= 0.0:
			return {"section": s, "text": "Sin nadie en %s" % Company.SECTION_NAMES[s], "bad": true}
	if int(f["stock"]) <= 0 and int(f["incoming"]) <= 0 and c.transit_boxes(f) <= 0:
		return {"section": "recepcion", "text": "Sin mercancía", "bad": true}
	var low: String = Company.CHAIN[0]
	var top: float = 0.0
	for s: String in Company.CHAIN:
		top = maxf(top, float(r[s]))
		if float(r[s]) < float(r[low]):
			low = s
	if float(r[low]) < top * 0.6:
		return {"section": low, "text": "Frena: %s" % Company.SECTION_NAMES[low], "bad": false}
	return {"section": "", "text": "Todo en marcha", "bad": false}
