class_name Pass
extends RefCounted
## Pase de temporada gratis: 20 pasos con monedas, gemas y adornos para el polígono. Se avanza jugando.
## Los adornos y el gorro de los camiones son para siempre; no dan ventaja.

const STEPS: int = 20


static func cfg() -> Dictionary:
	return Catalog.data()["season_pass"]


## Pase abierto en esa fecha ({} entre temporadas).
static func season(unix: float) -> Dictionary:
	var d: Dictionary = Time.get_date_dict_from_unix_time(int(unix))
	var md: int = int(d["month"]) * 100 + int(d["day"])
	for s: Dictionary in cfg()["seasons"]:
		var a: int = _md(str(s["from"]))
		var b: int = _md(str(s["to"]))
		if (md >= a and md <= b) if a <= b else (md >= a or md <= b):
			return s
	return {}


static func _md(t: String) -> int:
	return int(t.get_slice("-", 0)) * 100 + int(t.get_slice("-", 1))


static func days_left(unix: float) -> int:
	var s: Dictionary = season(unix)
	var n: int = 0
	while n < 120 and not s.is_empty() and str(season(unix + (n + 1) * 86400.0).get("id", "")) == str(s["id"]):
		n += 1
	return n


## Clave de la edición: el pase de Navidad empieza en diciembre y acaba en enero del año siguiente.
static func key(unix: float) -> String:
	var s: Dictionary = season(unix)
	if s.is_empty():
		return ""
	var d: Dictionary = Time.get_date_dict_from_unix_time(int(unix))
	var y: int = int(d["year"]) - (1 if _md(str(s["from"])) > _md(str(s["to"])) and int(d["month"]) < 6 else 0)
	return "%s%d" % [s["id"], y]


static func _sync(c: Company) -> void:
	var k: String = key(c.now())
	if k != "" and str(c.season_pass.get("key", "")) != k:
		c.season_pass = {"key": k, "pts": 0, "claimed": 0}


## Suma puntos por algo hecho: "order", "stars3", "daily"… Devuelve true si se abre un paso nuevo.
static func earn(c: Company, what: String, n: int = 1) -> bool:
	if season(c.now()).is_empty():
		return false
	_sync(c)
	var before: int = step(c)
	c.season_pass["pts"] = int(c.season_pass["pts"]) + int(cfg()["points"][what]) * n
	return step(c) > before


static func points(c: Company) -> int:
	_sync(c)
	return int(c.season_pass.get("pts", 0))


## Pasos conseguidos (0 a 20).
static func step(c: Company) -> int:
	return mini(STEPS, points(c) / int(cfg()["step"]))


static func claimed(c: Company) -> int:
	_sync(c)
	return int(c.season_pass.get("claimed", 0))


static func waiting(c: Company) -> int:
	return maxi(0, step(c) - claimed(c)) if not season(c.now()).is_empty() else 0


## Premio de cada paso (1 a 20): {kind: coins | gems | decor | hat, n, model}.
static func reward(s: Dictionary, i: int) -> Dictionary:
	var decor: Array = s["decor"]
	match i:
		5:
			return {"kind": "decor", "model": decor[0]}
		10:
			return {"kind": "decor", "model": decor[1]}
		15:
			return {"kind": "hat", "model": s["hat"]}
		20:
			return {"kind": "decor", "model": decor[2]}
	if i % 4 == 0 or i == 18:
		return {"kind": "gems", "n": 3 + i / 5}
	return {"kind": "coins", "n": 100 + i * 30}


## Cobra el siguiente premio pendiente. Devuelve el premio ({} si no hay).
static func claim(c: Company) -> Dictionary:
	if waiting(c) <= 0:
		return {}
	var i: int = claimed(c) + 1
	var r: Dictionary = reward(season(c.now()), i)
	c.season_pass["claimed"] = i
	match str(r["kind"]):
		"coins":
			c.coins += int(r["n"])
		"gems":
			c.gems += int(r["n"])
		"hat":
			c.truck_hat = str(r["model"])
		_:
			if not c.decor.has(r["model"]):
				c.decor.append(r["model"])
	c.changed.emit()
	return r
