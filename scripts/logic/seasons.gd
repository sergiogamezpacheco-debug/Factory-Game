class_name Seasons
extends RefCounted
## Temporadas por calendario real. Devuelve multiplicadores de demanda por grupo (food/candy/toys).


static func _md(date: Dictionary) -> int:
	return int(date["month"]) * 100 + int(date["day"])


static func _parse(s: String) -> int:
	var p: PackedStringArray = s.split("-")
	return int(p[0]) * 100 + int(p[1])


static func period(unix: float) -> Dictionary:
	var md: int = _md(Time.get_date_dict_from_unix_time(int(unix)))
	for p: Dictionary in Catalog.data()["seasons"]:
		if md >= _parse(str(p["from"])) and md <= _parse(str(p["to"])):
			return p
	return {}


static func multiplier(group: String, unix: float) -> float:
	var p: Dictionary = period(unix)
	var m: float = float(p.get(group, 1.0))
	var weekday: int = int(Time.get_date_dict_from_unix_time(int(unix))["weekday"])
	if weekday == 0 or weekday == 6:
		m *= float(Catalog.data()["weekend"].get(group, 1.0))
	return m


static func name_at(unix: float) -> String:
	var p: Dictionary = period(unix)
	return str(p.get("name", "Temporada normal"))


## Próxima temporada distinta en los próximos 30 días: {"name", "days"}.
static func next_change(unix: float) -> Dictionary:
	var current: String = name_at(unix)
	for d: int in range(1, 31):
		var n: String = name_at(unix + d * 86400.0)
		if n != current:
			return {"name": n, "days": d}
	return {}
