class_name LevelData
extends RefCounted
## Datos de un nivel y catálogo de productos. Sin dependencias visuales.

var id: int = 0
var title: String = ""
var criterion: String = "color"
var moves: int = 0
var star_errors: Array[int] = [0, 2]
var belt_visible: int = 4
var bins: Array[Dictionary] = []
var shelf: Array[String] = []
var belt: Array[String] = []
var catalog: Dictionary = {}


static func load_level(level_path: String, catalog_path: String = "res://data/products.json") -> LevelData:
	var raw: Dictionary = _read_json(level_path)
	var products: Dictionary = _read_json(catalog_path)
	if raw.is_empty() or products.is_empty():
		return null
	var level := LevelData.new()
	for product: Dictionary in products["products"]:
		level.catalog[str(product["id"])] = product
	level.id = int(raw["id"])
	level.title = str(raw["name"])
	level.criterion = str(raw["criterion"])
	level.moves = int(raw["moves"])
	level.belt_visible = int(raw["belt_visible"])
	level.star_errors.assign([int(raw["star_errors"][0]), int(raw["star_errors"][1])])
	level.bins.assign(raw["bins"])
	level.shelf.assign(raw["shelf"])
	level.belt.assign(raw["belt"])
	return level


## Devuelve la lista de problemas del nivel; vacía si es jugable.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var accepted: Array[String] = []
	for bin: Dictionary in bins:
		accepted.append(str(bin["accepts"]))
	for product_id: String in shelf + belt:
		if not catalog.has(product_id):
			problems.append("Producto desconocido: " + product_id)
		elif not accepted.has(str(catalog[product_id][criterion])):
			problems.append("Sin contenedor para: " + product_id)
	if moves < shelf.size() + belt.size():
		problems.append("Movimientos insuficientes")
	return problems


static func _read_json(path: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text) if not text.is_empty() else null
	if parsed is Dictionary:
		return parsed
	push_error("No se pudo leer " + path)
	return {}
