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


static func product(kind: int) -> Dictionary:
	return data()["products"][kind]
