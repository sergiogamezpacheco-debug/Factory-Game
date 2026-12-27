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


## Sube solo con el nivel de la fábrica, desde el nivel en que se abre.
static func annex_level(f: Dictionary, id: String) -> int:
	var a: Dictionary = annex_def(str(f["type"]), id)
	var auto: int = clampi(int(f.get("level", 1)) - int(a["level"]) + 1, 0, annex_max()) if not a.is_empty() else 0
	return maxi(auto, int((f.get("annex", {}) as Dictionary).get(id, 0)))


static func annex_max() -> int:
	return int(Catalog.data()["annex_max_level"])


# ---------------------------------------------------------------- suma de efectos
static func mult(f: Dictionary, key: String) -> float:
	var m: float = 1.0
	for lv: int in range(1, int(f.get("level", 1)) + 1):
		m *= float((level_def(str(f["type"]), lv)["fx"] as Dictionary).get(key, 1.0))
	for a: Dictionary in annexes(str(f["type"])):
		m *= pow(float((a["fx"] as Dictionary).get(key, 1.0)), annex_level(f, str(a["id"])))
	return m


static func add(f: Dictionary, key: String) -> float:
	var t: float = 0.0
	for lv: int in range(1, int(f.get("level", 1)) + 1):
		t += float((level_def(str(f["type"]), lv)["fx"] as Dictionary).get(key, 0.0))
	for a: Dictionary in annexes(str(f["type"])):
		t += float((a["fx"] as Dictionary).get(key, 0.0)) * annex_level(f, str(a["id"]))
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
