class_name Company
extends RefCounted
## Estado de la empresa: edificios en el mapa, fábricas con sus secciones, economía y progreso.
## En el modo individual el cliente calcula la economía; el comercio entre jugadores
## deberá validarse en servidor (fase 6 del GDD).

signal changed
signal message(text: String)
## Avería en una sección (sonido, vibración, aviso).
signal breakdown(section: String)
## Misión o logro completado (para el sonido y el punto rojo del trofeo).
signal goal_done(text: String)

const SAVE_VERSION: int = 2
const SECTIONS: Array[String] = ["recepcion", "produccion", "empaquetado", "expedicion"]
const SECTION_NAMES: Dictionary = {"recepcion": "Recepción", "produccion": "Producción", "empaquetado": "Empaquetado", "expedicion": "Expedición",
		"atraque": "Atraque", "grua": "Grúa"}

var coins: int = 0
var gems: int = 0
var xp: int = 0
var level: int = 1
var buildings: Array[Dictionary] = []
var next_uid: int = 1
var saturation: Dictionary = {}
var salary_debt: float = 0.0
var time_offset: float = 0.0
var rng := RandomNumberGenerator.new()


static func create() -> Company:
	var c := Company.new()
	var start: Dictionary = Catalog.data()["start"]
	c.coins = int(start["coins"])
	c.gems = int(start["gems"])
	c.rng.randomize()
	return c


func now() -> float:
	return Time.get_unix_time_from_system() + time_offset


# ---------------------------------------------------------------- nivel
func xp_needed() -> int:
	var t: Array = Catalog.data()["levels_xp"]
	return int(t[mini(level - 1, t.size() - 1)]) if level - 1 < t.size() else int(float(t[t.size() - 1]) * pow(1.25, level - t.size()))


func add_xp(n: int) -> void:
	xp += n
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		message.emit("¡Nivel %d!" % level)


## Ajustes > Desbloquear todo: sin límites de nivel, de fábricas ni de zonas del mapa.
var unlock_all: bool = false
## Último edificio construido (para la animación de obra del mapa).
var last_built: int = -1
## Paso del tutorial (99 = terminado).
var tutorial: int = 0
## Contadores de por vida (misiones y logros): cajas revisadas, productos, pedidos, ventas…
var stats: Dictionary = {}
## Estado de misiones diarias, semanales y logros cobrados (ver Goals).
var goals: Dictionary = {}


func stat(key: String, n: int = 1) -> void:
	stats[key] = int(stats.get(key, 0)) + n


func stat_value(key: String) -> int:
	return int(stats.get(key, 0))


func max_factories() -> int:
	if unlock_all:
		return 99
	var best: int = 1
	for row: Array in Catalog.data()["max_factories"]:
		if level >= int(row[0]):
			best = int(row[1])
	return best


func factories() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Dictionary in buildings:
		if b.has("factory"):
			out.append(b)
	return out


func has_factory() -> bool:
	return not factories().is_empty()


func factory_by_uid(uid: int) -> Dictionary:
	for b: Dictionary in buildings:
		if int(b["uid"]) == uid:
			return b
	return {}


# ---------------------------------------------------------------- mapa
func map_size() -> int:
	return int(Catalog.data()["map"]["size"])


## Zona abierta del mapa sin contar «Desbloquear todo» (el dibujo del mapa usa siempre esta).
func base_open_rect() -> Rect2i:
	var r: Array = Catalog.data()["map"]["open"]
	return Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3]))


## Casillas con decorado fijo de las zonas (no se puede construir encima).
func prop_cells() -> Dictionary:
	var out: Dictionary = {}
	for r: Array in Catalog.data()["map"].get("props", []):
		for y: int in range(int(r[1]), int(r[1]) + int(r[3])):
			for x: int in range(int(r[0]), int(r[0]) + int(r[2])):
				out[Vector2i(x, y)] = true
	return out


func open_rect() -> Rect2i:
	if unlock_all:
		var size: int = int(Catalog.data()["map"]["size"])
		return Rect2i(1, 1, size - 2, size - 2)
	var r: Array = Catalog.data()["map"]["open"]
	return Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3]))


func road_row() -> int:
	return int(Catalog.data()["map"]["road_row"])


var _water: Dictionary = {}


## Casillas de agua (río, desembocadura y mar).
func water() -> Dictionary:
	if _water.is_empty():
		for r: Array in Catalog.data()["map"].get("water", []):
			for y: int in range(int(r[1]), int(r[1]) + int(r[3])):
				for x: int in range(int(r[0]), int(r[0]) + int(r[2])):
					_water[Vector2i(x, y)] = true
	return _water


func is_water(c: Vector2i) -> bool:
	return water().has(c)


## Casilla de mar (el resto del agua es el canal).
func is_sea(c: Vector2i) -> bool:
	var rects: Array = Catalog.data()["map"].get("water", [])
	for i: Variant in Catalog.data()["map"].get("sea", []):
		var r: Array = rects[int(i)]
		if Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3])).has_point(c):
			return true
	return false


func rect_has_water(r: Rect2i) -> bool:
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			if is_water(Vector2i(x, y)):
				return true
	return false


## Lado largo del puerto que toca el agua (al menos 3 casillas): será el muelle. ZERO si no hay.
func port_quay(r: Rect2i) -> Vector2i:
	var best := Vector2i.ZERO
	var count: int = 2
	var sides: Array[Vector2i] = []
	if r.size.x >= r.size.y:
		sides = [Vector2i(0, -1), Vector2i(0, 1)]
	else:
		sides = [Vector2i(-1, 0), Vector2i(1, 0)]
	for side: Vector2i in sides:
		var n: int = 0
		if side.y != 0:
			var y: int = r.end.y if side.y > 0 else r.position.y - 1
			for x: int in range(r.position.x, r.end.x):
				n += 1 if is_water(Vector2i(x, y)) else 0
		else:
			var x: int = r.end.x if side.x > 0 else r.position.x - 1
			for y: int in range(r.position.y, r.end.y):
				n += 1 if is_water(Vector2i(x, y)) else 0
		if n > count:
			count = n
			best = side
	return best


func port() -> Dictionary:
	for b: Dictionary in buildings:
		if b.has("port"):
			return b
	return {}


func footprint(id: String, cell: Vector2i, rot: int) -> Rect2i:
	var s: Array = Catalog.item(id)["size"]
	var size := Vector2i(int(s[0]), int(s[1]))
	if rot % 2 == 1:
		size = Vector2i(size.y, size.x)
	return Rect2i(cell, size)


func occupied() -> Dictionary:
	var occ: Dictionary = {}
	for x: int in map_size():
		occ[Vector2i(x, road_row())] = 0
	for b: Dictionary in buildings:
		var r: Rect2i = footprint(str(b["kind"]), b["cell"], int(b["rot"]))
		for y: int in range(r.position.y, r.end.y):
			for x: int in range(r.position.x, r.end.x):
				occ[Vector2i(x, y)] = int(b["uid"])
	return occ


## Carreteras conectadas a la carretera principal.
func connected_roads() -> Dictionary:
	var roads: Dictionary = {}
	for b: Dictionary in buildings:
		if str(b["kind"]) == "carretera":
			roads[b["cell"]] = true
	var seen: Dictionary = {}
	var stack: Array[Vector2i] = []
	for x: int in map_size():
		var c := Vector2i(x, road_row())
		seen[c] = true
		stack.append(c)
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if roads.has(n) and not seen.has(n):
				seen[n] = true
				stack.append(n)
	return seen


func touches_road(r: Rect2i, roads: Dictionary = {}) -> bool:
	if roads.is_empty():
		roads = connected_roads()
	for y: int in range(r.position.y - 1, r.end.y + 1):
		for x: int in range(r.position.x - 1, r.end.x + 1):
			var inside: bool = x >= r.position.x and x < r.end.x and y >= r.position.y and y < r.end.y
			var corner: bool = (x == r.position.x - 1 or x == r.end.x) and (y == r.position.y - 1 or y == r.end.y)
			if not inside and not corner and roads.has(Vector2i(x, y)):
				return true
	return false


func has_road_access(b: Dictionary) -> bool:
	return touches_road(footprint(str(b["kind"]), b["cell"], int(b["rot"])))


func unlocked(id: String) -> bool:
	return unlock_all or level >= int(Catalog.item(id)["level"])


func set_unlock_all(on: bool) -> void:
	unlock_all = on
	if on:
		message.emit("Todo desbloqueado: fábricas, infraestructuras, barcos y zonas del mapa")
	changed.emit()


## Necesita acceso de camiones por carretera.
static func needs_road(id: String) -> bool:
	return not id in ["arbol", "seto", "carretera"]


func road_cost() -> int:
	return int(Catalog.item("carretera")["cost"])


## Camino más corto de casillas libres desde un lado del rectángulo hasta la red de carreteras.
## [] si ya toca una carretera; [Vector2i(-1, -1)] si no hay camino posible.
func road_path(r: Rect2i, occ: Dictionary = {}, roads: Dictionary = {}) -> Array[Vector2i]:
	if roads.is_empty():
		roads = connected_roads()
	if touches_road(r, roads):
		return []
	if occ.is_empty():
		occ = occupied()
	var open: Rect2i = open_rect()
	var free := func(c: Vector2i) -> bool:
		return open.has_point(c) and not occ.has(c) and not r.has_point(c) and not is_water(c)
	var prev: Dictionary = {}
	var queue: Array[Vector2i] = []
	for y: int in range(r.position.y, r.end.y):
		for c: Vector2i in [Vector2i(r.position.x - 1, y), Vector2i(r.end.x, y)]:
			if free.call(c) and not prev.has(c):
				prev[c] = c
				queue.append(c)
	for x: int in range(r.position.x, r.end.x):
		for c: Vector2i in [Vector2i(x, r.position.y - 1), Vector2i(x, r.end.y)]:
			if free.call(c) and not prev.has(c):
				prev[c] = c
				queue.append(c)
	var head: int = 0
	var limit: int = int(Catalog.data().get("road_auto_max", 40))
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if roads.has(c + d):
				var path: Array[Vector2i] = [c]
				while prev[path[-1]] != path[-1]:
					path.append(prev[path[-1]])
				return path if path.size() <= limit else [Vector2i(-1, -1)]
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if free.call(n) and not prev.has(n):
				prev[n] = c
				queue.append(n)
	return [Vector2i(-1, -1)]


## Estado de colocación con el coste total y el tramo de carretera que se construirá.
## status: "ok", "ok_camino" (se conectará con carretera), "sin_carretera" (sin camino posible),
## "ocupado", "fuera", "nivel", "dinero", "limite".
func placement_info(id: String, cell: Vector2i, rot: int) -> Dictionary:
	var it: Dictionary = Catalog.item(id)
	var cost: int = int(it["cost"])
	var out: Dictionary = {"status": "ok", "path": [] as Array[Vector2i], "cost": cost}
	if not unlocked(id):
		out["status"] = "nivel"
		return out
	if Catalog.is_factory(id) and factories().size() >= max_factories():
		out["status"] = "limite"
		return out
	var r: Rect2i = footprint(id, cell, rot)
	if not open_rect().encloses(r):
		out["status"] = "fuera"
		return out
	var occ: Dictionary = occupied()
	var props: Dictionary = prop_cells()
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			if occ.has(Vector2i(x, y)) or props.has(Vector2i(x, y)):
				out["status"] = "ocupado"
				return out
	if id == "carretera" and is_water(cell):
		cost = int(Catalog.data()["map"].get("bridge_cost", 60))
		out["cost"] = cost
		out["bridge"] = true
	elif rect_has_water(r):
		out["status"] = "agua"
		return out
	if id == "puerto":
		if not port().is_empty():
			out["status"] = "un_puerto"
			return out
		var quay: Vector2i = port_quay(r)
		if quay == Vector2i.ZERO:
			out["status"] = "orilla"
			return out
		out["quay"] = quay
	if needs_road(id):
		var path: Array[Vector2i] = road_path(r, occ)
		if path.size() == 1 and path[0] == Vector2i(-1, -1):
			out["status"] = "sin_carretera"
		elif not path.is_empty():
			out["status"] = "ok_camino"
			out["path"] = path
			out["cost"] = cost + path.size() * road_cost()
	if coins < int(out["cost"]):
		out["status"] = "dinero" if coins < cost or out["status"] != "ok_camino" else "dinero_camino"
	return out


func placement(id: String, cell: Vector2i, rot: int) -> String:
	return str(placement_info(id, cell, rot)["status"])


static func can_place(status: String) -> bool:
	return status in ["ok", "ok_camino", "sin_carretera", "dinero_camino"]


## Construye. connect: si hace falta, también el tramo de carretera hasta la red.
func place(id: String, cell: Vector2i, rot: int, supplier: String = "", logistics: String = "", connect: bool = true) -> Dictionary:
	var info: Dictionary = placement_info(id, cell, rot)
	var st: String = str(info["status"])
	if not can_place(st):
		return {}
	if st == "dinero_camino":
		connect = false
	coins -= int(Catalog.item(id)["cost"]) if not info.has("bridge") else int(info["cost"])
	var b: Dictionary = {"uid": next_uid, "kind": id, "cell": cell, "rot": rot}
	last_built = next_uid
	next_uid += 1
	if Catalog.is_factory(id) and Catalog.playable(id):
		b["factory"] = _new_factory(id, supplier, logistics)
	if id == "puerto":
		b["quay"] = info["quay"]
		b["port"] = Harbor.new_port()
		message.emit("¡Puerto construido! Entra y contrata un barco para exportar e importar")
	buildings.append(b)
	if connect and st == "ok_camino":
		_build_roads(info["path"])
	changed.emit()
	return b


func _build_roads(path: Array) -> void:
	for c: Vector2i in path:
		coins -= road_cost()
		buildings.append({"uid": next_uid, "kind": "carretera", "cell": c, "rot": 0})
		next_uid += 1


## Tramo que conectaría un edificio ya construido ([] si ya tiene acceso, [(-1,-1)] si es imposible).
func connect_path(b: Dictionary) -> Array[Vector2i]:
	var r: Rect2i = footprint(str(b["kind"]), b["cell"], int(b["rot"]))
	var occ: Dictionary = occupied()
	return road_path(r, occ)


## Conecta un edificio con la red de carreteras. Devuelve las casillas construidas o -1.
func connect_road(b: Dictionary) -> int:
	var path: Array[Vector2i] = connect_path(b)
	if path.is_empty():
		return 0
	if path[0] == Vector2i(-1, -1) or coins < path.size() * road_cost():
		return -1
	_build_roads(path)
	changed.emit()
	return path.size()


## Lado de la fábrica por el que llega la carretera (para orientar el interior):
## Vector2i(0,-1) norte, (0,1) sur, (-1,0) oeste, (1,0) este. ZERO si no hay acceso.
func road_side(b: Dictionary) -> Vector2i:
	var r: Rect2i = footprint(str(b["kind"]), b["cell"], int(b["rot"]))
	var roads: Dictionary = connected_roads()
	var best := Vector2i.ZERO
	var count: int = 0
	for side: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
		var n: int = 0
		if side.y != 0:
			var y: int = r.end.y if side.y > 0 else r.position.y - 1
			for x: int in range(r.position.x, r.end.x):
				n += 1 if roads.has(Vector2i(x, y)) else 0
		else:
			var x: int = r.end.x if side.x > 0 else r.position.x - 1
			for y: int in range(r.position.y, r.end.y):
				n += 1 if roads.has(Vector2i(x, y)) else 0
		if n > count:
			count = n
			best = side
	return best


func remove_road(cell: Vector2i) -> void:
	for b: Dictionary in buildings:
		if str(b["kind"]) == "carretera" and b["cell"] == cell:
			buildings.erase(b)
			changed.emit()
			return


# ---------------------------------------------------------------- fábricas
func _new_factory(type_id: String, sup: String, logi: String) -> Dictionary:
	var f: Dictionary = {"type": type_id, "level": 1, "supplier": sup, "logistics": logi, "incoming": 0, "defects": 0, "expired": 0,
			"stock": 0, "products": [0, 0, 0, 0], "orders": [], "shipments": [], "order_timer": 0.0, "price_now": 0.0, "sections": {}}
	for s: String in SECTIONS:
		f["sections"][s] = [_puesto()]
	Plant.ensure(f)
	_roll_price(f)
	f["incoming"] = 10
	f["defects"] = 1
	f["expired"] = 1 if expires(f) else 0
	while (f["orders"] as Array).size() < 2:
		(f["orders"] as Array).append(new_order(f))
	message.emit("Primer lote de %s de regalo: llega a Recepción" % supplier(f)["name"])
	return f


func _puesto() -> Dictionary:
	return {"worker": {}, "carry": 0.0}


func ftype(f: Dictionary) -> Dictionary:
	return Catalog.factory_type(str(f["type"]))


func supplier(f: Dictionary) -> Dictionary:
	for s: Dictionary in ftype(f)["suppliers"]:
		if str(s["id"]) == str(f["supplier"]):
			return s
	return ftype(f)["suppliers"][0]


func logistics(f: Dictionary) -> Dictionary:
	var l: Dictionary = Catalog.find("logistics", str(f["logistics"]))
	return l if not l.is_empty() else Catalog.data()["logistics"][0]


func change_partners(f: Dictionary, sup: String, logi: String) -> void:
	if sup != "":
		f["supplier"] = sup
		_roll_price(f)
	if logi != "":
		f["logistics"] = logi
	changed.emit()


func box_units() -> int:
	return int(Catalog.data()["box_units"])


func _roll_price(f: Dictionary) -> void:
	var s: Dictionary = supplier(f)
	f["price_now"] = float(s["unit_price"]) * (1.0 + rng.randf_range(-float(s["variation"]), float(s["variation"])))


func lot_boxes() -> int:
	return 10


func lot_quote(f: Dictionary) -> int:
	return int(round(float(f["price_now"]) * lot_boxes() * box_units()))


## Los productos de esta fábrica tienen fecha de caducidad.
func expires(f: Dictionary) -> bool:
	return bool(ftype(f).get("expires", true))


## Compra un lote: llega a Recepción. La fiabilidad decide cuántas cajas llegan; las tasas del
## proveedor, cuántas vienen dañadas (golpeadas o mojadas) y cuántas caducadas.
func buy_lot(f: Dictionary) -> Dictionary:
	var s: Dictionary = supplier(f)
	if coins < lot_quote(f):
		return {"ok": false, "reason": "No tienes monedas suficientes"}
	var boxes: int = lot_boxes()
	if rng.randf() > float(s["reliability"]):
		boxes = int(round(boxes * rng.randf_range(0.6, 0.9)))
	var damaged: int = 0
	var expired: int = 0
	for i: int in boxes:
		var roll: float = rng.randf()
		if roll < float(s.get("damage_rate", 0.1)):
			damaged += 1
		elif expires(f) and roll < float(s.get("damage_rate", 0.1)) + float(s.get("expired_rate", 0.05)):
			expired += 1
	var cost: int = int(round(float(f["price_now"]) * boxes * box_units()))
	coins -= cost
	f["incoming"] = int(f["incoming"]) + boxes
	f["defects"] = int(f["defects"]) + damaged
	f["expired"] = int(f.get("expired", 0)) + expired
	_roll_price(f)
	changed.emit()
	return {"ok": true, "boxes": boxes, "lot": lot_boxes(), "cost": cost, "defects": damaged + expired, "damaged": damaged, "expired": expired}


## Cajas defectuosas pendientes (dañadas + caducadas).
func bad_boxes(f: Dictionary) -> int:
	return int(f["defects"]) + int(f.get("expired", 0))


## Multa por aceptar una caja dañada o caducada.
func bad_accept_fine(f: Dictionary) -> int:
	return int(round(float(f["price_now"]) * box_units() * float(Catalog.data()["reception"].get("bad_accept_fine", 1.0))))


func factory_level(f: Dictionary) -> int:
	return int(f["level"])


func puestos_for(f: Dictionary, section: String) -> int:
	return Plant.puestos_for(f, section)


func upgrade_cost(f: Dictionary) -> int:
	return Plant.factory_cost(self, f)


## Mejora la fábrica (puede llevar una obra con tiempo; ver Plant).
func upgrade(f: Dictionary) -> bool:
	return Plant.upgrade_factory(self, f)


# ---------------------------------------------------------------- trabajadores
func candidates(n: int = 3) -> Array[Dictionary]:
	var w: Dictionary = Catalog.data()["worker"]
	var names: Array = w["names"]
	var out: Array[Dictionary] = []
	for i: int in n:
		var speed: float = snappedf(rng.randf_range(0.7, 1.35), 0.05)
		var precision: float = snappedf(rng.randf_range(0.7, 0.98), 0.01)
		var quality: float = (speed - 0.7) / 0.65 * 0.6 + (precision - 0.7) / 0.28 * 0.4
		out.append({"name": names[rng.randi_range(0, names.size() - 1)], "speed": speed, "precision": precision,
				"salary": snappedf(float(w["salary_base"]) + quality * 2.0, 0.1), "hire": int(float(w["hire_base"]) + quality * 120.0)})
	return out


func hire(f: Dictionary, section: String, i: int, cand: Dictionary) -> bool:
	var p: Dictionary = f["sections"][section][i]
	if not (p["worker"] as Dictionary).is_empty() or coins < int(cand["hire"]):
		return false
	coins -= int(cand["hire"])
	p["worker"] = cand.duplicate()
	p["carry"] = 0.0
	stat("hires")
	message.emit("%s trabaja en %s" % [cand["name"], SECTION_NAMES[section]])
	changed.emit()
	return true


func fire(f: Dictionary, section: String, i: int) -> void:
	f["sections"][section][i]["worker"] = {}
	changed.emit()


func free_puesto(f: Dictionary, section: String) -> int:
	var list: Array = f["sections"][section]
	for i: int in list.size():
		if (list[i]["worker"] as Dictionary).is_empty():
			return i
	return -1


## Datos con secciones y puestos: fábricas y puerto.
func staffed() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Dictionary in buildings:
		if b.has("factory"):
			out.append(b["factory"])
		elif b.has("port"):
			out.append(b["port"])
	return out


func workers() -> int:
	var n: int = 0
	for d: Dictionary in staffed():
		for s: String in d["sections"]:
			for p: Dictionary in d["sections"][s]:
				if not (p["worker"] as Dictionary).is_empty():
					n += 1
	return n


func salaries_per_min() -> float:
	var t: float = 0.0
	for b: Dictionary in factories():
		t += Plant.costs_per_min(b["factory"])
	for d: Dictionary in staffed():
		for s: String in d["sections"]:
			for p: Dictionary in d["sections"][s]:
				if not (p["worker"] as Dictionary).is_empty():
					t += float(p["worker"]["salary"])
	return t


# ---------------------------------------------------------------- secciones (jugador)
func can_play(f: Dictionary, section: String) -> bool:
	return play_block(f, section) == ""


## Por qué no se puede jugar o trabajar en una sección ("" si se puede). Cadena de montaje:
## cada sección necesita lo que produce la anterior.
func play_block(f: Dictionary, section: String) -> String:
	var need: String = work_block(f, section)
	if need != "":
		return need
	if free_puesto(f, section) < 0:
		return "Todos los puestos están ocupados por trabajadores"
	return ""


## Falta de material en la cadena ("" si hay con qué trabajar).
func work_block(f: Dictionary, section: String) -> String:
	if f.has("fault") and Plant.blocked(f, section):
		return "⚠ Avería en %s: repárala para seguir" % SECTION_NAMES[section]
	match section:
		"recepcion":
			return "" if int(f["incoming"]) > 0 else "No hay cajas por revisar: compra un lote al proveedor"
		"produccion":
			return "" if int(f["stock"]) > 0 else "Sin mercancía en el almacén: primero revisa cajas en Recepción"
		"empaquetado":
			if not packable_orders(f).is_empty() or not partial_take(f).is_empty():
				return ""
			var total: int = 0
			for v: Variant in f["products"]:
				total += int(v)
			if total == 0:
				return "No hay productos fabricados: pasa antes por Producción"
			return "Faltan productos para completar algún pedido: fabrica más en Producción"
		_:
			return "" if not packed_orders(f).is_empty() else "No hay pedidos empaquetados: prepáralos en Empaquetado"


func finish_reception(f: Dictionary, check: ReceptionCheck, stars: int) -> Dictionary:
	var good_boxes: int = 0
	var refunded: int = 0
	var unit_cost: float = float(f["price_now"]) * box_units()
	for i: int in check.index:
		var b: Dictionary = check.boxes[i]
		var decision: String = check.log[i]
		if decision == "Correcto":
			good_boxes += 1
		elif decision == "Bien rechazada" and str(b["defect"]) != "":
			refunded += int(round(unit_cost))
	var fine: int = check.bad_accepted() * bad_accept_fine(f)
	f["defects"] = maxi(0, int(f["defects"]) - mini(int(f["defects"]), check.damaged_seen()))
	f["expired"] = maxi(0, int(f.get("expired", 0)) - mini(int(f.get("expired", 0)), check.expired_seen()))
	f["incoming"] = maxi(0, int(f["incoming"]) - check.real_boxes_seen())
	f["stock"] = int(f["stock"]) + good_boxes * box_units()
	coins = maxi(0, coins + refunded - fine)
	stat("boxes_checked", check.index)
	Plant.add_wear(self, f, "recepcion", float(Plant.cfg()["wear"]["play"]))
	var lines: Array = ["Mercancía aceptada: %d unidades" % (good_boxes * box_units()), "Devolución al proveedor: %d monedas" % refunded]
	if fine > 0:
		lines.append("Multa por aceptar cajas en mal estado: -%d monedas" % fine)
	return _reward(stars, lines)


func finish_production(f: Dictionary, used: int, made: Array[int], stars: int) -> Dictionary:
	apply_production(f, used, made)
	Plant.add_wear(self, f, "produccion", float(Plant.cfg()["wear"]["play"]))
	return _reward(stars, [])


## Solo mercancía y productos (al salir de un minijuego de producción a medias, sin recompensa).
func apply_production(f: Dictionary, used: int, made: Array[int]) -> void:
	f["stock"] = maxi(0, int(f["stock"]) - used)
	var total: int = 0
	for k: int in 4:
		f["products"][k] = int(f["products"][k]) + made[k]
		total += made[k]
	stat("products_made", total)
	changed.emit()


## Producto que más falta para los pedidos abiertos (contando lo ya fabricado y `extra`).
func needed_kind(f: Dictionary, extra: Array[int] = [0, 0, 0, 0]) -> int:
	var short: Array[int] = [0, 0, 0, 0]
	for o: Dictionary in f["orders"]:
		if not bool(o["packed"]):
			for k: int in 4:
				short[k] += int(o["need"][k])
	var best: int = -1
	var best_v: int = 0
	for k: int in 4:
		var v: int = short[k] - int(f["products"][k]) - extra[k]
		if v > best_v:
			best_v = v
			best = k
	return best


func packable_orders(f: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var avail: Array = (f["products"] as Array).duplicate()
	var orders: Array = f["orders"]
	for i: int in orders.size():
		var o: Dictionary = orders[i]
		if bool(o["packed"]):
			continue
		var ok: bool = true
		for k: int in 4:
			ok = ok and int(avail[k]) >= int(o["need"][k])
		if ok:
			for k: int in 4:
				avail[k] = int(avail[k]) - int(o["need"][k])
			out.append(i)
	return out


const PARTIAL_MIN: int = 4


## Envío parcial: si ningún pedido se puede completar, la parte que sí hay del pedido que más se
## acerca (al menos PARTIAL_MIN unidades). {} si no hay. Devuelve {index, take: Array[int], units}.
func partial_take(f: Dictionary) -> Dictionary:
	if not packable_orders(f).is_empty():
		return {}
	var best: Dictionary = {}
	var orders: Array = f["orders"]
	for i: int in orders.size():
		var o: Dictionary = orders[i]
		if bool(o["packed"]) or bool(o.get("export", false)):
			continue
		var take: Array[int] = [0, 0, 0, 0]
		var n: int = 0
		for k: int in 4:
			take[k] = mini(int(o["need"][k]), int(f["products"][k]))
			n += take[k]
		if n >= PARTIAL_MIN and n < order_units(o) and n > int(best.get("units", 0)):
			best = {"index": i, "take": take, "units": n}
	return best


## Separa la parte disponible de un pedido en un pedido propio (marcado como parcial) que ya se puede
## empaquetar y enviar; el resto del pedido sigue abierto. Devuelve true si separó algo.
func split_partial(f: Dictionary) -> bool:
	var pt: Dictionary = partial_take(f)
	if pt.is_empty():
		return false
	var o: Dictionary = f["orders"][int(pt["index"])]
	var total: int = order_units(o)
	var part: Dictionary = o.duplicate(true)
	part["need"] = pt["take"]
	part["partial"] = true
	part["xp"] = maxi(1, int(round(float(o["xp"]) * float(pt["units"]) / float(total))))
	for k: int in 4:
		o["need"][k] = int(o["need"][k]) - int(pt["take"][k])
	o["xp"] = maxi(1, int(o["xp"]) - int(part["xp"]))
	(f["orders"] as Array).insert(int(pt["index"]), part)
	changed.emit()
	return true


## Pedidos empaquetados que salen en camión (los de exportación esperan al barco en el puerto).
func packed_orders(f: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var orders: Array = f["orders"]
	for i: int in orders.size():
		if bool(orders[i]["packed"]) and not bool(orders[i].get("export", false)):
			out.append(i)
	return out


func pack_order(f: Dictionary, i: int) -> bool:
	var o: Dictionary = f["orders"][i]
	for k: int in 4:
		if int(f["products"][k]) < int(o["need"][k]):
			return false
	for k: int in 4:
		f["products"][k] = int(f["products"][k]) - int(o["need"][k])
	o["packed"] = true
	Plant.add_wear(self, f, "empaquetado", float(Plant.cfg()["wear"]["unit"]) * 2.0)
	changed.emit()
	return true


func finish_packing(stars: int) -> Dictionary:
	return _reward(stars, [])


## Envía todos los pedidos preparados. Las estrellas de la carga reducen los daños.
func ship_packed(f: Dictionary, stars: int = 0) -> int:
	var sent: int = 0
	for i: int in range((f["orders"] as Array).size() - 1, -1, -1):
		var o: Dictionary = f["orders"][i]
		if bool(o["packed"]) and not bool(o.get("export", false)):
			(f["shipments"] as Array).append({"client": o["client"], "units": order_units(o), "value": order_value(f, o),
					"eta": now() + float(logistics(f)["time"]), "xp": int(o["xp"]), "bonus": stars * 0.03})
			(f["orders"] as Array).remove_at(i)
			sent += 1
	if sent > 0:
		stat("orders_shipped", sent)
		stat("orders_" + str(f["type"]), sent)
		Plant.add_wear(self, f, "expedicion", float(Plant.cfg()["wear"]["unit"]) * 2.0)
		message.emit("%d pedido(s) en camino con %s" % [sent, logistics(f)["name"]])
		changed.emit()
	return sent


func finish_loading(f: Dictionary, stars: int) -> Dictionary:
	var sent: int = ship_packed(f, stars)
	return _reward(stars, ["Pedidos enviados: %d" % sent])


func _reward(stars: int, lines: Array) -> Dictionary:
	var gained_xp: int = 10 + stars * 10
	var gained_coins: int = stars * 5
	coins += gained_coins
	add_xp(gained_xp)
	changed.emit()
	var out: Array[String] = []
	for l: Variant in lines:
		out.append(str(l))
	out.append("+%d exp · +%d monedas" % [gained_xp, gained_coins])
	return {"xp": gained_xp, "coins": gained_coins, "lines": out}


# ---------------------------------------------------------------- pedidos y demanda
func season_mult(f: Dictionary) -> float:
	return Seasons.multiplier(str(ftype(f)["season"]), now())


func new_order(f: Dictionary, export: bool = false) -> Dictionary:
	var t: Dictionary = ftype(f)
	var clients: Array = Catalog.data()["clients"]["export" if export else str(t["season"])]
	var size_range: Array = t["order_size"]
	var mult: float = season_mult(f)
	var total: int = int(round(rng.randi_range(int(size_range[0]), int(size_range[1])) * (1.25 if mult >= 1.5 else 1.0)))
	var pc: Dictionary = Catalog.data()["port"]
	if export:
		total = int(round(total * float(pc["export_size"])))
	var need: Array[int] = [0, 0, 0, 0]
	var kinds: int = 1 if total <= 4 else (2 if total <= 10 else 3)
	var picks: Array[int] = [0, 1, 2, 3]
	picks.shuffle()
	for n: int in total:
		need[picks[n % kinds]] += 1
	var sat: float = float(saturation.get(str(f["type"]), 0.0))
	var price: float = float(t["base_price"]) * (1.0 + (mult - 1.0) * 0.3) * (1.0 - sat * 0.4) * rng.randf_range(0.95, 1.1)
	var o: Dictionary = {"client": clients[rng.randi_range(0, clients.size() - 1)], "need": need, "unit_price": price, "xp": 10 + total, "packed": false}
	if export:
		var boat: Dictionary = Harbor.boat(port())
		o["export"] = true
		o["unit_price"] = price * float(boat.get("export_bonus", 1.4))
		o["xp"] = int(round((10 + total) * float(pc["export_xp"])))
	return o


func order_units(o: Dictionary) -> int:
	var t: int = 0
	for v: Variant in o["need"]:
		t += int(v)
	return t


func order_value(f: Dictionary, o: Dictionary) -> int:
	return int(round(order_units(o) * float(o["unit_price"]) * float(supplier(f)["quality_mult"])))


func export_orders(f: Dictionary) -> int:
	var n: int = 0
	for o: Dictionary in f["orders"]:
		n += 1 if bool(o.get("export", false)) else 0
	return n


func max_orders(f: Dictionary) -> int:
	return 2 + factory_level(f)


func _deliver(f: Dictionary, s: Dictionary) -> void:
	var l: Dictionary = logistics(f)
	var eff: float = minf(0.995, float(l["efficacy"]) + float(s.get("bonus", 0.0)))
	var damaged: int = 0
	for u: int in int(s["units"]):
		if rng.randf() > eff:
			damaged += 1
	var paid: int = maxi(0, int(round(float(s["value"]) * (1.0 - float(damaged) / float(s["units"])))) - int(l["fee"]))
	coins += paid
	stat("coins_sales", paid)
	add_xp(int(s["xp"]))
	var key: String = str(f["type"])
	saturation[key] = minf(0.6, float(saturation.get(key, 0.0)) + float(s["units"]) / 150.0)
	var extra: String = " (%d dañadas)" % damaged if damaged > 0 else ""
	message.emit("%s ha pagado %d monedas%s" % [s["client"], paid, extra])


# ---------------------------------------------------------------- tiempo
func tick(dt: float) -> void:
	var dirty: bool = false
	var t: float = now()
	for b: Dictionary in factories():
		var f: Dictionary = b["factory"]
		var ft: Dictionary = ftype(f)
		# Pedidos nuevos según rotación y temporada.
		f["order_timer"] = float(f["order_timer"]) + dt * season_mult(f)
		if float(f["order_timer"]) >= float(ft["order_every"]):
			f["order_timer"] = 0.0
			if (f["orders"] as Array).size() < max_orders(f):
				(f["orders"] as Array).append(new_order(f))
				dirty = true
		if Plant.tick(self, f, dt):
			dirty = true
		for s: String in SECTIONS:
			if Plant.blocked(f, s):
				continue
			var seconds: float = section_seconds(f, s)
			var mult: float = Plant.speed_mult(f, s)
			for p: Dictionary in f["sections"][s]:
				var wk: Dictionary = p["worker"]
				if wk.is_empty():
					continue
				p["carry"] = minf(float(p["carry"]) + dt * float(wk["speed"]) * mult / seconds, 1.0)
				if float(p["carry"]) >= 1.0 and work_unit(f, s, wk):
					p["carry"] = 0.0
					dirty = true
		# Pedidos de exportación cuando hay barco contratado.
		if Harbor.export_open(self):
			f["export_timer"] = float(f.get("export_timer", 0.0)) + dt
			if float(f["export_timer"]) >= float(Catalog.data()["port"]["export_every"]):
				f["export_timer"] = 0.0
				if export_orders(f) < int(Catalog.data()["port"]["export_max"]):
					(f["orders"] as Array).append(new_order(f, true))
					dirty = true
		for sh: Dictionary in (f["shipments"] as Array).duplicate():
			if t >= float(sh["eta"]):
				(f["shipments"] as Array).erase(sh)
				_deliver(f, sh)
				dirty = true
	if Harbor.tick(self, dt):
		dirty = true
	for key: String in saturation:
		saturation[key] = maxf(0.0, float(saturation[key]) - dt * 0.03 / 60.0)
	salary_debt += dt / 60.0 * salaries_per_min()
	Goals.tick(self)
	while salary_debt >= 1.0:
		salary_debt -= 1.0
		coins = maxi(0, coins - 1)
		dirty = true
	if dirty:
		changed.emit()


## Segundos que tarda un trabajador de velocidad 1 en una unidad de trabajo de la sección.
func section_seconds(f: Dictionary, s: String) -> float:
	var w: Dictionary = Catalog.data()["worker"]
	match s:
		"recepcion":
			return float(w["recepcion_seconds"])
		"produccion":
			return float(ftype(f)["process_seconds"])
		"empaquetado":
			return float(w["empaquetado_seconds"])
	return float(w["expedicion_seconds"])


## Una unidad de trabajo de un trabajador o un robot, con su desgaste y estadísticas.
func work_unit(f: Dictionary, section: String, wk: Dictionary, robot: bool = false) -> bool:
	var stock0: int = int(f["incoming"])
	var prod0: int = 0
	for v: Variant in f["products"]:
		prod0 += int(v)
	var ok: bool = _work(f, section, wk)
	if not ok:
		return false
	if section == "recepcion" and int(f["incoming"]) < stock0:
		stat("boxes_checked")
	elif section == "produccion":
		var prod1: int = 0
		for v: Variant in f["products"]:
			prod1 += int(v)
		stat("products_made", maxi(0, prod1 - prod0))
	Plant.add_wear(self, f, section, float(Plant.cfg()["wear"]["unit"]), robot)
	return true


## Una unidad de trabajo automático. Devuelve false si no había nada que hacer.
func _work(f: Dictionary, section: String, wk: Dictionary) -> bool:
	match section:
		"recepcion":
			if int(f["incoming"]) <= 0:
				return false
			var bad: int = bad_boxes(f)
			var defective: bool = bad > 0 and rng.randf() < float(bad) / float(f["incoming"])
			f["incoming"] = int(f["incoming"]) - 1
			if defective:
				if int(f.get("expired", 0)) > 0 and rng.randf() < float(f["expired"]) / float(bad):
					f["expired"] = int(f["expired"]) - 1
				else:
					f["defects"] = maxi(0, int(f["defects"]) - 1)
				if rng.randf() < float(wk["precision"]):
					coins += int(round(float(f["price_now"]) * box_units()))
				else:
					coins = maxi(0, coins - bad_accept_fine(f))
			else:
				f["stock"] = int(f["stock"]) + box_units()
			return true
		"produccion":
			if int(f["stock"]) <= 0:
				return false
			f["stock"] = int(f["stock"]) - 1
			if rng.randf() < float(wk["precision"]) + 0.05:
				f["products"][_most_needed(f)] = int(f["products"][_most_needed(f)]) + 1
			return true
		"empaquetado":
			split_partial(f)
			var p: Array[int] = packable_orders(f)
			return not p.is_empty() and pack_order(f, p[0])
		_:
			return ship_packed(f) > 0


func _most_needed(f: Dictionary) -> int:
	var deficit: Array[int] = [0, 0, 0, 0]
	for o: Dictionary in f["orders"]:
		if not bool(o["packed"]):
			for k: int in 4:
				deficit[k] += int(o["need"][k])
	var best: int = rng.randi_range(0, 3)
	var gap: int = 0
	for k: int in 4:
		var g: int = deficit[k] - int(f["products"][k])
		if g > gap:
			gap = g
			best = k
	return best


func catch_up(seconds: float) -> void:
	var left: float = clampf(seconds, 0.0, float(Catalog.data()["offline_cap_seconds"]))
	while left > 0.0:
		var step: float = minf(left, 5.0)
		tick(step)
		left -= step


# ---------------------------------------------------------------- guardado
func to_dict() -> Dictionary:
	var bs: Array = []
	for b: Dictionary in buildings:
		var d: Dictionary = b.duplicate(true)
		d["cell"] = [b["cell"].x, b["cell"].y]
		if b.has("quay"):
			d["quay"] = [b["quay"].x, b["quay"].y]
		bs.append(d)
	return {"version": SAVE_VERSION, "coins": coins, "gems": gems, "xp": xp, "level": level, "buildings": bs,
			"next_uid": next_uid, "saturation": saturation, "salary_debt": salary_debt, "saved_at": now(), "unlock_all": unlock_all, "tutorial": tutorial, "stats": stats, "goals": goals}


static func from_dict(d: Dictionary) -> Company:
	var c := Company.create()
	if int(d.get("version", 0)) != SAVE_VERSION:
		return c
	c.coins = int(d["coins"])
	c.gems = int(d["gems"])
	c.xp = int(d["xp"])
	c.level = int(d["level"])
	c.unlock_all = bool(d.get("unlock_all", false))
	c.tutorial = int(d.get("tutorial", 99 if (d["buildings"] as Array).size() > 0 else 0))
	c.next_uid = int(d["next_uid"])
	c.saturation = d.get("saturation", {})
	c.salary_debt = float(d.get("salary_debt", 0.0))
	c.stats = d.get("stats", {})
	c.goals = d.get("goals", {})
	for raw: Dictionary in d["buildings"]:
		var b: Dictionary = raw.duplicate(true)
		b["cell"] = Vector2i(int(raw["cell"][0]), int(raw["cell"][1]))
		b["uid"] = int(b["uid"])
		b["rot"] = int(b["rot"])
		if b.has("factory"):
			var f: Dictionary = b["factory"]
			f["expired"] = f.get("expired", 0)
			for k: String in ["level", "incoming", "defects", "expired", "stock"]:
				f[k] = int(f[k])
			Plant.ensure(f)
			for sk: String in SECTIONS:
				f["slevel"][sk] = int(f["slevel"][sk])
			var prods: Array = []
			for v: Variant in f["products"]:
				prods.append(int(v))
			f["products"] = prods
			for o: Dictionary in f["orders"]:
				var need: Array = []
				for v: Variant in o["need"]:
					need.append(int(v))
				o["need"] = need
		if b.has("quay"):
			b["quay"] = Vector2i(int(b["quay"][0]), int(b["quay"][1])) if b["quay"] is Array else c._parse_v2(str(b["quay"]))
		if b.has("port"):
			Harbor.load_port(b["port"])
		c.buildings.append(b)
	c.relocate_off_water()
	c.relocate_port_to_shore()
	c.catch_up(c.now() - float(d.get("saved_at", c.now())))
	return c


func _parse_v2(t: String) -> Vector2i:
	var p: PackedStringArray = t.trim_prefix("(").trim_suffix(")").split(",")
	return Vector2i(int(p[0]), int(p[1])) if p.size() == 2 else Vector2i.ZERO


## Partidas anteriores al río: los edificios que quedan sobre el agua se mueven al sitio libre más cercano
## (las carreteras sobre el agua pasan a ser puentes).
func relocate_off_water() -> int:
	var moved: int = 0
	for b: Dictionary in buildings:
		var id: String = str(b["kind"])
		if id == "carretera":
			continue
		var r: Rect2i = footprint(id, b["cell"], int(b["rot"]))
		if not rect_has_water(r):
			continue
		var others: Array[Dictionary] = buildings.duplicate()
		others.erase(b)
		var saved: Array[Dictionary] = buildings
		buildings = others
		var occ: Dictionary = occupied()
		var best := Vector2i(-1, -1)
		var best_d: float = INF
		var open: Rect2i = open_rect()
		for y: int in range(open.position.y, open.end.y - r.size.y + 1):
			for x: int in range(open.position.x, open.end.x - r.size.x + 1):
				var nr := Rect2i(Vector2i(x, y), r.size)
				if rect_has_water(nr):
					continue
				var ok: bool = true
				for yy: int in range(nr.position.y, nr.end.y):
					for xx: int in range(nr.position.x, nr.end.x):
						if occ.has(Vector2i(xx, yy)):
							ok = false
				var dd: float = Vector2(x, y).distance_to(Vector2(r.position))
				if ok and dd < best_d:
					best_d = dd
					best = Vector2i(x, y)
		buildings = saved
		if best.x >= 0:
			b["cell"] = best
			moved += 1
	if moved > 0:
		message.emit("El río ha llegado al polígono: hemos movido %d edificio(s) a tierra firme" % moved)
	return moved


## Si el puerto ya no toca el agua (cambio del mapa), se mueve a la orilla libre más cercana,
## con su carretera, sin coste.
func relocate_port_to_shore() -> bool:
	var b: Dictionary = port()
	if b.is_empty():
		return false
	if port_quay(footprint("puerto", b["cell"], int(b["rot"]))) != Vector2i.ZERO:
		return false
	var others: Array[Dictionary] = buildings.duplicate()
	others.erase(b)
	var saved: Array[Dictionary] = buildings
	buildings = others
	var occ: Dictionary = occupied()
	var open: Rect2i = open_rect()
	var best_d: float = INF
	var best_cell := Vector2i(-1, -1)
	var best_rot: int = 0
	for rot: int in [0, 1]:
		var size: Vector2i = footprint("puerto", Vector2i.ZERO, rot).size
		for y: int in range(open.position.y, open.end.y - size.y + 1):
			for x: int in range(open.position.x, open.end.x - size.x + 1):
				var r := Rect2i(Vector2i(x, y), size)
				if rect_has_water(r) or port_quay(r) == Vector2i.ZERO:
					continue
				var ok: bool = true
				for yy: int in range(r.position.y, r.end.y):
					for xx: int in range(r.position.x, r.end.x):
						if occ.has(Vector2i(xx, yy)):
							ok = false
				var dd: float = Vector2(x, y).distance_to(Vector2(b["cell"]))
				if ok and dd < best_d:
					best_d = dd
					best_cell = Vector2i(x, y)
					best_rot = rot
	buildings = saved
	if best_cell.x < 0:
		return false
	b["cell"] = best_cell
	b["rot"] = best_rot
	b["quay"] = port_quay(footprint("puerto", best_cell, best_rot))
	var p: Dictionary = b["port"]
	if str(p["state"]) in ["esperando", "amarrado"]:
		p["state"] = "viaje"
		p["eta"] = now() + 20.0
	var path: Array[Vector2i] = connect_path(b)
	if not path.is_empty() and path[0] != Vector2i(-1, -1):
		coins += path.size() * road_cost()
		_build_roads(path)
	message.emit("El mar está ahora al sur: hemos movido tu puerto a la costa")
	return true
