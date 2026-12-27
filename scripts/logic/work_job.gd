class_name WorkJob
extends RefCounted
## Rondas de los minijuegos de Limpieza, Papelería, Textil, Química, Metalurgia, Electrónica y Alta tecnología,
## y sus reglas sin dibujo: juicio de cada pieza, tablas, circuitos, costura y reactor.

var rounds: int = 4
var round_i: int = 0
var good: int = 0
var perfect: int = 0
var rejects: int = 0


func _init(n: int) -> void:
	rounds = maxi(1, n)


func finish(res: String) -> void:
	round_i += 1
	match res:
		"perfecto":
			perfect += 1
			good += 1
		"bien":
			good += 1
		_:
			rejects += 1


func done() -> bool:
	return round_i >= rounds


func stars() -> int:
	if good >= rounds and perfect * 2 >= rounds:
		return 3
	return 2 if good * 2 >= rounds else 1


## Cuanto más pequeño el error, mejor.
static func judge(err: float, perfect_to: float, good_to: float) -> String:
	return "perfecto" if err <= perfect_to else ("bien" if err <= good_to else "mal")


## Junta varias notas de una misma pieza: perfecta solo si todas lo son; mal si falla la mitad o más.
static func merge(notes: Array) -> String:
	var bad: int = notes.count("mal")
	if bad * 2 >= notes.size():
		return "mal"
	return "perfecto" if notes.count("perfecto") == notes.size() else "bien"


# ---------------------------------------------------------------- mezcla de colores
## Cuánto de cada grifo (suman 0,8 de la cuba).
static func recipe(rng: RandomNumberGenerator) -> Array[float]:
	var a: float = rng.randf_range(0.18, 0.42)
	var b: float = rng.randf_range(0.12, 0.62 - a)
	return [a, b, 0.8 - a - b]


static func blend(cols: Array[Color], amount: Array[float]) -> Color:
	var t: float = 0.0
	var c := Vector3.ZERO
	for i: int in cols.size():
		t += amount[i]
		c += Vector3(cols[i].r, cols[i].g, cols[i].b) * amount[i]
	return Color(c.x / t, c.y / t, c.z / t) if t > 0.0 else Color("e8f6f6")


## Parecido a la muestra (0 a 1): cuánto se aparta cada grifo de su medida.
static func likeness(want: Array[float], got: Array[float]) -> float:
	var e: float = 0.0
	for i: int in want.size():
		e += absf(want[i] - got[i])
	return clampf(1.0 - e / 0.8, 0.0, 1.0)


# ---------------------------------------------------------------- costura
## Dibujo de la costura: a qué lado está la línea en cada punto (−1 a 1).
static func seam(t: float, seed_value: int) -> float:
	var k: float = seed_value % 7
	return clampf((sin(t * 0.9 + k) + 0.55 * sin(t * 1.7 + k * 2.3)) * 0.62, -1.0, 1.0) * clampf(t / 1.5, 0.0, 1.0)


# ---------------------------------------------------------------- patrones
## Parte una tela de w×h casillas en `n` piezas pegadas. Devuelve [[Vector2i…], …] con casillas desde (0, 0).
static func cut_cloth(rng: RandomNumberGenerator, w: int, h: int, n: int) -> Array:
	for attempt: int in 80:
		var owner: Dictionary = {}
		var parts: Array = []
		for i: int in n:
			var c := Vector2i(rng.randi_range(0, w - 1), rng.randi_range(0, h - 1))
			while owner.has(c):
				c = Vector2i(rng.randi_range(0, w - 1), rng.randi_range(0, h - 1))
			owner[c] = i
			parts.append([c])
		while owner.size() < w * h:
			var best: Array = []
			# Crece primero la pieza más pequeña que pueda
			var order: Array = range(n)
			order.sort_custom(func(a: int, b: int) -> bool: return (parts[a] as Array).size() < (parts[b] as Array).size())
			for i: int in order:
				var free: Array = []
				for c: Vector2i in parts[i]:
					for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
						var q: Vector2i = c + d
						if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h and not owner.has(q):
							free.append(q)
				if not free.is_empty():
					best = [i, free[rng.randi_range(0, free.size() - 1)]]
					break
			owner[best[1]] = best[0]
			(parts[best[0]] as Array).append(best[1])
		if parts.all(func(p: Array) -> bool: return p.size() >= 2 and p.size() <= 6):
			return parts
	return [range(h).map(func(y: int) -> Vector2i: return Vector2i(0, y))] + range(1, w).map(func(x: int) -> Array: return range(h).map(func(y: int) -> Vector2i: return Vector2i(x, y)))


## Casillas de una pieza llevadas a su esquina.
static func normal(p: Array) -> Array:
	var m := Vector2i(99, 99)
	for c: Vector2i in p:
		m = m.min(c)
	return p.map(func(c: Vector2i) -> Vector2i: return c - m)


# ---------------------------------------------------------------- circuitos
## Tablero n×n con `pairs` cables que caben sin cruzarse. Devuelve los caminos: [[Vector2i…], …].
static func circuit(rng: RandomNumberGenerator, n: int, pairs: int) -> Array:
	while true:
		var used: Dictionary = {}
		var out: Array = []
		for i: int in pairs:
			for attempt: int in 30:
				var c := Vector2i(rng.randi_range(0, n - 1), rng.randi_range(0, n - 1))
				if used.has(c):
					continue
				var path: Array = [c]
				var want: int = rng.randi_range(4, 7)
				while path.size() < want:
					var last: Vector2i = path[-1]
					var opts: Array = []
					for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
						var q: Vector2i = last + d
						if q.x < 0 or q.y < 0 or q.x >= n or q.y >= n or used.has(q) or path.has(q):
							continue
						# No se pega a su propio camino: así el cable no tiene atajos
						var near: int = 0
						for e: Vector2i in path:
							near += 1 if absi(e.x - q.x) + absi(e.y - q.y) == 1 else 0
						if near == 1:
							opts.append(q)
					if opts.is_empty():
						break
					path.append(opts[rng.randi_range(0, opts.size() - 1)])
				if path.size() >= 4:
					out.append(path)
					for q: Vector2i in path:
						used[q] = i
					break
		if out.size() == pairs:
			return out
	return []


# ---------------------------------------------------------------- reactor
## Calor y presión suben solos (0 a 1). Con las válvulas abiertas bajan. Cuenta el tiempo con las dos agujas en verde.
class Reactor:
	const LO: float = 0.42
	const HI: float = 0.72
	const RED: float = 0.92
	const NEED: float = 7.0
	var heat: float = 0.2
	var press: float = 0.25
	var green: float = 0.0
	var alarms: int = 0
	var time: float = 0.0
	var _hot: bool = false

	func step(dt: float, cool: bool, vent: bool) -> void:
		time += dt
		heat = clampf(heat + dt * (-0.24 if cool else 0.115), 0.0, 1.0)
		press = clampf(press + dt * (-0.3 if vent else 0.075 + heat * 0.11), 0.0, 1.0)
		if ok(heat) and ok(press):
			green += dt
		var red: bool = heat >= RED or press >= RED
		if red and not _hot:
			alarms += 1
		_hot = red

	static func ok(v: float) -> bool:
		return v >= LO and v <= HI

	func done() -> bool:
		return green >= NEED

	func judge() -> String:
		return "mal" if alarms >= 3 else ("perfecto" if alarms == 0 and time <= NEED + 7.0 else "bien")
