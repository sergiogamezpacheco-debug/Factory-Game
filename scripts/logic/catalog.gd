class_name Catalog
extends RefCounted
## Datos de economía (data/economy.json). Solo lectura.

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/economy.json"))
		assert(parsed is Dictionary, "economy.json inválido")
		_data = parsed
	return _data


static func find(list_name: String, id: String) -> Dictionary:
	for entry: Dictionary in data()[list_name]:
		if str(entry["id"]) == id:
			return entry
	return {}


static func factory_type(id: String) -> Dictionary:
	return find("factory_types", id)


## Edificio del catálogo (fábrica o infraestructura).
static func item(id: String) -> Dictionary:
	var f: Dictionary = factory_type(id)
	return f if not f.is_empty() else find("infra", id)


static func is_factory(id: String) -> bool:
	return not factory_type(id).is_empty()


static func products(type_id: String) -> Array:
	return factory_type(type_id).get("products", [])


static func product(kind: int, type_id: String = "alimentacion") -> Dictionary:
	return products(type_id)[kind]


static func playable(type_id: String) -> bool:
	return factory_type(type_id).has("products")
