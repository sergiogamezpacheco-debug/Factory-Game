class_name Records
extends RefCounted
## Récord y medalla de cada minijuego, y reto del día: el mismo minijuego y la misma partida para todos.


static func score(stars: int, time_left: float) -> int:
	return stars * 100 + int(time_left)


## Apunta una partida. Devuelve true si es récord.
static func add(c: Company, key: String, stars: int, time_left: float) -> bool:
	var s: int = score(stars, time_left)
	var old: Dictionary = c.records.get(key, {})
	var best: bool = s > int(old.get("score", 0))
	c.records[key] = {"score": maxi(s, int(old.get("score", 0))), "stars": maxi(stars, int(old.get("stars", 0))), "n": int(old.get("n", 0)) + 1}
	if stars >= 2:
		Pass.earn(c, "stars3" if stars == 3 else "stars2")
	return best and not old.is_empty()


static func of(c: Company, key: String) -> Dictionary:
	return c.records.get(key, {})


static func medals(c: Company) -> Array[int]:
	var out: Array[int] = [0, 0, 0]
	for k: String in c.records:
		var s: int = int(c.records[k]["stars"])
		if s >= 1:
			out[s - 1] += 1
	return out


## Reto de hoy: {type, game (posición en la lista), seed}.
static func daily(c: Company, pool: Array) -> Dictionary:
	var h: int = absi(hash("reto" + Goals.day_key(c)))
	var e: Array = pool[h % pool.size()]
	return {"type": e[0], "id": e[1], "seed": h, "done": str(c.goals.get("reto", "")) == Goals.day_key(c)}


static func finish_daily(c: Company, stars: int) -> bool:
	if stars < 3 or str(c.goals.get("reto", "")) == Goals.day_key(c):
		return false
	c.goals["reto"] = Goals.day_key(c)
	c.gems += 3
	c.coins += 150 + 30 * c.level
	c.stat("daily_won")
	Pass.earn(c, "reto")
	c.goal_done.emit("¡Reto del día superado! +3 gemas · +%d monedas" % (150 + 30 * c.level))
	c.changed.emit()
	return true
