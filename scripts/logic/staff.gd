class_name Staff
extends RefCounted
## Trabajadores con atributos, especialidad y experiencia. El sueldo sale de lo que valen (velocidad,
## precisión, especialidad y nivel), así que sube cuando aprenden.
## Dos especialidades abren la producción automática: jefe de línea (qué fabricar) y comprador (mercancía).

const MAX_LEVEL: int = 5


static func cfg() -> Dictionary:
	return Catalog.data()["worker"]


static func specs() -> Dictionary:
	return cfg()["specs"]


static func spec_of(w: Dictionary) -> Dictionary:
	return specs().get(str(w.get("spec", "")), {})


static func salary(w: Dictionary) -> float:
	var q: float = (float(w["speed"]) - 0.7) / 0.65 * 1.3 + (float(w["precision"]) - 0.7) / 0.28 * 0.9
	return snappedf(maxf(1.0, float(cfg()["salary_base"]) + q + float(spec_of(w).get("salary", 0.0))), 0.1)


static func hire_cost(w: Dictionary) -> int:
	return Payroll.hire_fee(salary(w))


## Candidato al azar. `want` obliga a una especialidad.
static func candidate(rng: RandomNumberGenerator, want: String = "") -> Dictionary:
	var names: Array = cfg()["names"]
	var keys: Array = specs().keys()
	var sp: String = want if want != "" else str(keys[rng.randi_range(0, keys.size() - 1)])
	var w: Dictionary = {"name": names[rng.randi_range(0, names.size() - 1)], "speed": snappedf(rng.randf_range(0.7, 1.25), 0.05),
			"precision": snappedf(rng.randf_range(0.7, 0.93), 0.01), "spec": sp, "lv": 1, "exp": 0}
	w["look"] = look_of(str(w["name"]))
	w["speed"] = float(w["speed"]) + float(specs()[sp].get("speed", 0.0))
	w["precision"] = minf(0.98, float(w["precision"]) + float(specs()[sp].get("precision", 0.0)))
	w["salary"] = salary(w)
	w["hire"] = hire_cost(w)
	return w


## Trabajadores de partidas anteriores: sin especialidad, nivel 1.
static func ensure(w: Dictionary) -> void:
	if w.is_empty() or w.has("robot"):
		return
	w["spec"] = str(w.get("spec", ""))
	w["lv"] = clampi(int(w.get("lv", 1)), 1, MAX_LEVEL)
	w["exp"] = int(w.get("exp", 0))
	w["look"] = int(w.get("look", look_of(str(w.get("name", "")))))


## Retrato fijo para cada nombre.
static func look_of(name: String) -> int:
	return absi(hash(name)) % 3 + (0 if (cfg()["women"] as Array).has(name) else 3)


static func exp_needed(w: Dictionary) -> int:
	var l: Array = cfg()["levels"]
	return int(l[mini(int(w.get("lv", 1)) - 1, l.size() - 1)])


## Suma experiencia por trabajo hecho. Devuelve true si sube de nivel.
static func gain(w: Dictionary, n: int = 1) -> bool:
	if not w.has("lv") or int(w["lv"]) >= MAX_LEVEL:
		return false
	w["exp"] = int(w["exp"]) + n
	if int(w["exp"]) < exp_needed(w):
		return false
	raise(w)
	return true


## Sube un nivel. Los de tiendas y reciclaje no tienen especialidad: su sueldo sube un 6 %.
static func raise(w: Dictionary) -> void:
	w["exp"] = 0
	w["lv"] = mini(MAX_LEVEL, int(w.get("lv", 1)) + 1)
	w["speed"] = float(w["speed"]) + 0.05
	w["precision"] = minf(0.99, float(w["precision"]) + 0.015)
	w["salary"] = salary(w) if w.has("spec") else snappedf(float(w["salary"]) * 1.06, 0.1)


## ¿Hay alguien con esa especialidad en la sección?
static func has_spec(f: Dictionary, section: String, spec: String) -> bool:
	for p: Dictionary in f["sections"].get(section, []):
		if str((p["worker"] as Dictionary).get("spec", "")) == spec:
			return true
	return false


# ---------------------------------------------------------------- producción automática
## Plan de producción: {"kind": producto (-1 = lo que falte), "keep": unidades a guardar}. Lo lleva el jefe de línea.
static func plan(f: Dictionary) -> Dictionary:
	return f.get("plan", {"kind": -1, "keep": 0}) if has_spec(f, "produccion", "jefe") else {"kind": -1, "keep": 0}


## Mercancía mínima antes de comprar otro lote (0 = no compra). Lo lleva el comprador.
static func autobuy(f: Dictionary) -> int:
	return int(f.get("autobuy", 0)) if has_spec(f, "recepcion", "comprador") else 0


static func tick_autobuy(c: Company, f: Dictionary) -> bool:
	var low: int = autobuy(f)
	if low <= 0 or int(f["stock"]) + (int(f["incoming"]) + c.transit_boxes(f)) * c.box_units() >= low:
		return false
	if c.buy_block(f) != "":
		return false
	c.buy_lot(f)
	return true


# ---------------------------------------------------------------- trabajo con el juego cerrado
## Segundos que la empresa trabaja sin el jugador: dos horas, media más por empleado y dos por cada turno de noche.
static func offline_seconds(c: Company) -> float:
	var h: float = float(Catalog.data()["offline_cap_seconds"]) / 3600.0
	for f: Dictionary in c.staffed():
		for s: String in f["sections"]:
			for p: Dictionary in f["sections"][s]:
				var w: Dictionary = p["worker"]
				if not w.is_empty():
					h += float(cfg()["offline_each"])
					h += float(cfg()["offline_night"]) if str(w.get("spec", "")) == "nocturno" else 0.0
	for k: Dictionary in Cafe.all(c):
		h += float(cfg()["offline_each"]) * (k["cafe"]["staff"] as Array).size()
	return minf(h, float(cfg()["offline_max"])) * 3600.0
