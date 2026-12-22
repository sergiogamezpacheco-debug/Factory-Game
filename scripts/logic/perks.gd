class_name Perks
extends RefCounted
## Efectos propios de cada fábrica: los de su nivel (data → "themes", con la temática de su actividad)
## y los de las instalaciones de su patio (data → "annexes"). Las claves acabadas en _mult se
## multiplican; las acabadas en _add se suman.

## Nombres de nivel para las fábricas que aún no tienen temática propia.
const NAMES: Array[String] = ["", "Taller", "Taller ampliado", "Fábrica", "Fábrica con 2.º muelle", "Planta acristalada",
	"Silos y cinta elevada", "Sede con torre de oficinas", "Fábrica verde", "Buque insignia", "Automatizada"]


# ---------------------------------------------------------------- niveles con temática
static func theme(type: String) -> Array:
	return Catalog.data()["themes"].get(type, [])


## {name, adds, text, fx} del nivel de ese tipo de fábrica.
static func level_def(type: String, level: int) -> Dictionary:
	var t: Array = theme(type)
	if t.is_empty():
		var lv: int = clampi(level, 1, NAMES.size() - 1)
		return {"name": NAMES[lv], "adds": NAMES[lv], "text": "Más capacidad", "fx": {}}
	return t[clampi(level, 1, t.size()) - 1]


static func level_name(f: Dictionary) -> String:
	return str(level_def(str(f["type"]), int(f["level"]))["name"])


## Nivel de fábrica que hace falta para fabricar un producto.
static func product_level(type: String, kind: int) -> int:
	return int(Catalog.product(kind, type).get("level", 1))


## Productos que ya sabe fabricar.
static func kinds(f: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k: int in Catalog.products(str(f["type"])).size():
		if product_level(str(f["type"]), k) <= int(f["level"]):
			out.append(k)
	return out


## Productos nuevos que trae justo ese nivel.
static func new_kinds(type: String, level: int) -> Array[int]:
	var out: Array[int] = []
	for k: int in Catalog.products(type).size():
		if level > 1 and product_level(type, k) == level:
			out.append(k)
	return out


# ---------------------------------------------------------------- instalaciones del patio
static func annexes(type: String) -> Array:
	return Catalog.data()["annexes"].get(type, [])


static func annex_def(type: String, id: String) -> Dictionary:
	for a: Dictionary in annexes(type):
		if str(a["id"]) == id:
			return a
	return {}


static func annex_level(f: Dictionary, id: String) -> int:
	return int((f.get("annex", {}) as Dictionary).get(id, 0))


static func annex_max() -> int:
	return int(Catalog.data()["annex_max_level"])


static func annex_cost(c: Company, f: Dictionary, id: String) -> int:
	var lv: int = annex_level(f, id)
	var mults: Array = Catalog.data()["annex_cost_mult"]
	if lv >= annex_max():
		return -1
	return int(round(float(annex_def(str(f["type"]), id)["cost"]) * float(mults[lv]) * float(c.ftype(f)["upgrade_factor"])))


## Por qué no se puede construir o mejorar ("" si se puede).
static func annex_block(c: Company, f: Dictionary, id: String) -> String:
	var a: Dictionary = annex_def(str(f["type"]), id)
	if a.is_empty():
		return "Esta fábrica no usa esa instalación"
	if annex_level(f, id) >= annex_max():
		return "Nivel máximo"
	var need: int = int(a["level"]) + annex_level(f, id)
	if int(f["level"]) < need and not c.unlock_all:
		return "Necesita la fábrica a nivel %d" % need
	if c.coins < annex_cost(c, f, id):
		return "No tienes monedas suficientes"
	return ""


static func build_annex(c: Company, f: Dictionary, id: String) -> bool:
	if annex_block(c, f, id) != "":
		return false
	c.coins -= annex_cost(c, f, id)
	if not f.has("annex"):
		f["annex"] = {}
	f["annex"][id] = annex_level(f, id) + 1
	c.stat("upgrades")
	c.message.emit("%s: nivel %d" % [annex_def(str(f["type"]), id)["name"], annex_level(f, id)])
	c.changed.emit()
	return true


# ---------------------------------------------------------------- suma de efectos
static func mult(f: Dictionary, key: String) -> float:
	var m: float = 1.0
	for lv: int in range(1, int(f.get("level", 1)) + 1):
		m *= float((level_def(str(f["type"]), lv)["fx"] as Dictionary).get(key, 1.0))
	var an: Dictionary = f.get("annex", {})
	for id: String in an:
		var a: Dictionary = annex_def(str(f["type"]), id)
		if not a.is_empty():
			m *= pow(float((a["fx"] as Dictionary).get(key, 1.0)), int(an[id]))
	return m


static func add(f: Dictionary, key: String) -> float:
	var t: float = 0.0
	for lv: int in range(1, int(f.get("level", 1)) + 1):
		t += float((level_def(str(f["type"]), lv)["fx"] as Dictionary).get(key, 0.0))
	var an: Dictionary = f.get("annex", {})
	for id: String in an:
		var a: Dictionary = annex_def(str(f["type"]), id)
		if not a.is_empty():
			t += float((a["fx"] as Dictionary).get(key, 0.0)) * int(an[id])
	return t


# ---------------------------------------------------------------- datos para la ficha
## Unidades que caben en el almacén de la fábrica.
static func storage(f: Dictionary) -> int:
	return int(round((float(Catalog.data()["storage_base"]) + add(f, "storage_add")) * mult(f, "storage_mult")))


## Unidades guardadas (mercancía, productos y lo que está por revisar o en camino).
static func stored(c: Company, f: Dictionary) -> int:
	var n: int = int(f["stock"]) + (int(f["incoming"]) + c.transit_boxes(f)) * c.box_units() + Transfer.inbound(f)
	for v: Variant in f["products"]:
		n += int(v)
	return n


## Producción de los puestos y robots en unidades por minuto: {now, max}.
static func production(c: Company, f: Dictionary) -> Dictionary:
	var per: float = 60.0 / c.section_seconds(f, "produccion") * Plant.speed_mult(f, "produccion")
	var hired: float = 0.0
	var list: Array = f["sections"]["produccion"]
	for p: Dictionary in list:
		if not (p["worker"] as Dictionary).is_empty():
			hired += float(p["worker"]["speed"])
	var top: float = list.size() * 1.35
	if Plant.automated(f, "produccion"):
		hired += float(Plant.cfg()["robot"]["speed"])
		top += float(Plant.cfg()["robot"]["speed"])
	var working: bool = c.work_block(f, "produccion") == ""
	return {"now": hired * per if working else 0.0, "max": maxf(top * per, 0.1)}
