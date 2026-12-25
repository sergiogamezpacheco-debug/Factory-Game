class_name Story
extends RefCounted
## Misiones de los personajes, una detrás de otra. Las presenta quien las pide y se cobran al hablar con él.


static func list() -> Array:
	return Catalog.data()["story"]


static func person(id: String) -> Dictionary:
	return Catalog.data()["cast"][id]


## Personaje que hay detrás de un cliente ("" si es un cliente normal).
static func client_of(name: String) -> String:
	return str(Catalog.data()["cast_clients"].get(name, ""))


## Misión actual ({} si no quedan o falta nivel).
static func current(c: Company) -> Dictionary:
	var i: int = int(c.story.get("i", 0))
	if i >= list().size():
		return {}
	var m: Dictionary = list()[i]
	return m if c.level >= int(m["level"]) or c.unlock_all or accepted(c) else {}


static func accepted(c: Company) -> bool:
	return bool(c.story.get("on", false))


static func accept(c: Company) -> void:
	var m: Dictionary = current(c)
	if m.is_empty() or accepted(c):
		return
	c.story["on"] = true
	c.story["base"] = c.stat_value(str(m["stat"]))
	c.changed.emit()


static func progress(c: Company) -> int:
	var m: Dictionary = current(c)
	return 0 if m.is_empty() or not accepted(c) else clampi(c.stat_value(str(m["stat"])) - int(c.story.get("base", 0)), 0, int(m["target"]))


static func ready(c: Company) -> bool:
	var m: Dictionary = current(c)
	return not m.is_empty() and accepted(c) and progress(c) >= int(m["target"])


static func claim(c: Company) -> bool:
	if not ready(c):
		return false
	var m: Dictionary = current(c)
	c.coins += int(m["coins"])
	c.gems += int(m["gems"])
	c.story = {"i": int(c.story.get("i", 0)) + 1, "on": false}
	c.stat("story_done")
	Pass.earn(c, "story")
	c.changed.emit()
	return true
