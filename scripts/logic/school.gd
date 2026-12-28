class_name School
extends RefCounted
## Escuela de oficios: los empleados aprenden antes y pueden hacer cursos para subir de nivel sin dejar su puesto.
## El curso se guarda en el propio empleado: w["class"] = {t0, t1, played}. El edificio guarda b["school"] = {level}.

const MAX_LEVEL: int = 3


static func cfg() -> Dictionary:
	return Catalog.data()["school"]


static func find(c: Company) -> Dictionary:
	for b: Dictionary in c.buildings:
		if b.has("school"):
			return b
	return {}


static func level_def(h: Dictionary) -> Dictionary:
	return cfg()["levels"][clampi(int(h["level"]), 1, MAX_LEVEL) - 1]


## Experiencia que da un trabajo con la escuela (el resto de la división, a suertes).
static func learn(c: Company, n: int) -> int:
	var b: Dictionary = find(c)
	if b.is_empty():
		return n
	var v: float = n * float(level_def(b["school"])["learn"])
	return int(v) + (1 if c.rng.randf() < v - int(v) else 0)


## Empleados que pueden estudiar: los que tienen velocidad y precisión (todos menos el mecánico).
static func pupils(c: Company) -> Array[Dictionary]:
	return Payroll.staff(c).filter(func(e: Dictionary) -> bool: return (e["w"] as Dictionary).has("speed"))


static func lv(w: Dictionary) -> int:
	return int(w.get("lv", 1))


static func in_class(c: Company) -> Array[Dictionary]:
	return pupils(c).filter(func(e: Dictionary) -> bool: return (e["w"] as Dictionary).has("class"))


static func rooms(c: Company) -> int:
	var b: Dictionary = find(c)
	return 0 if b.is_empty() else int(level_def(b["school"])["rooms"])


static func cost(w: Dictionary) -> int:
	return int(cfg()["costs"][clampi(lv(w) - 1, 0, 3)])


static func seconds(c: Company, w: Dictionary) -> float:
	return float(cfg()["times"][clampi(lv(w) - 1, 0, 3)]) * float(level_def(find(c)["school"])["time"])


static func left(c: Company, w: Dictionary) -> float:
	return maxf(0.0, float(w["class"]["t1"]) - c.now()) if w.has("class") else 0.0


static func block(c: Company, w: Dictionary) -> String:
	if find(c).is_empty():
		return "Necesitas la escuela"
	if w.has("class"):
		return "Ya está en clase"
	if lv(w) >= Staff.MAX_LEVEL:
		return "Nivel máximo"
	if in_class(c).size() >= rooms(c):
		return "Aulas llenas"
	return "" if c.coins >= cost(w) else "No tienes monedas suficientes"


static func enroll(c: Company, w: Dictionary) -> bool:
	if block(c, w) != "":
		return false
	c.coins -= cost(w)
	w["class"] = {"t0": c.now(), "t1": c.now() + seconds(c, w), "played": false}
	c.message.emit("%s empieza un curso" % w["name"])
	c.changed.emit()
	return true


## Hay algún curso al que aún no se ha ido a la práctica.
static func can_practice(c: Company) -> bool:
	return in_class(c).any(func(e: Dictionary) -> bool: return not bool(e["w"]["class"]["played"]))


## La práctica acorta los cursos en marcha: un 20 % por estrella, una vez por curso.
static func practice(c: Company, stars: int) -> int:
	var n: int = 0
	for e: Dictionary in in_class(c):
		var k: Dictionary = e["w"]["class"]
		if bool(k["played"]) or stars <= 0:
			continue
		k["played"] = true
		k["t1"] = c.now() + left(c, e["w"]) * (1.0 - float(cfg()["practice"]) * stars)
		n += 1
	return n


static func tick(c: Company) -> bool:
	var dirty: bool = false
	for e: Dictionary in in_class(c):
		var w: Dictionary = e["w"]
		if left(c, w) > 0.0:
			continue
		w.erase("class")
		Staff.raise(w)
		c.stat("courses")
		c.message.emit("%s aprueba el curso: nivel %d" % [w["name"], lv(w)])
		dirty = true
	return dirty


static func status(c: Company) -> String:
	var l: Array[Dictionary] = in_class(c)
	if l.is_empty():
		return "Aulas vacías: apunta a alguien a un curso" if not pupils(c).is_empty() else "Contrata empleados para darles un curso"
	var first: float = INF
	for e: Dictionary in l:
		first = minf(first, left(c, e["w"]))
	return "%d en clase · el primero acaba en %s" % [l.size(), Plant.clock(first)]


static func upgrade_cost(h: Dictionary) -> int:
	return -1 if int(h["level"]) >= MAX_LEVEL else int(cfg()["levels"][int(h["level"])]["cost"])


static func upgrade_block(c: Company, h: Dictionary) -> String:
	return Hood.service_block(c, h, cfg()["levels"])


static func upgrade(c: Company, h: Dictionary) -> bool:
	return Hood.service_upgrade(c, h, cfg()["levels"])
