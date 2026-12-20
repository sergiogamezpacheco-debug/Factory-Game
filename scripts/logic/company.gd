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
## Versión del mapa guardada (3 = distritos con parcelas).
const MAP_VERSION: int = 3
## Aviso para mostrar al cargar (p. ej. tras migrar la partida).
var pending_note: String = ""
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


# ---------------------------------------------------------------- mapa (distritos con parcelas)
## El mapa es fijo (calles, vías, puerto, plaza): se construye en parcelas que ya dan a una calle.
## Cada parcela es de un distrito que se desbloquea por nivel. Ver data/economy.json → "map".
func map_def() -> Dictionary:
	return Catalog.data()["map"]


func map_size() -> int:
	return int(map_def()["size"])


func sea_y() -> int:
	return int(map_def()["sea_y"])


static func rect_of(r: Array) -> Rect2i:
	return Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3]))


func plots() -> Array:
	return map_def()["plots"]


func plot(id: String) -> Dictionary:
	for pl: Dictionary in plots():
		if str(pl["id"]) == id:
			return pl
	return {}


func plot_rect(pl: Dictionary) -> Rect2i:
	return rect_of(pl["r"])


## Parcela que contiene la casilla ({} si no hay).
func plot_at(c: Vector2i) -> Dictionary:
	for pl: Dictionary in plots():
		if plot_rect(pl).has_point(c):
			return pl
	return {}


## Edificio construido en la parcela ({} si está libre).
func building_on(plot_id: String) -> Dictionary:
	for b: Dictionary in buildings:
		if str(b.get("plot", "")) == plot_id:
			return b
	return {}


func zone(id: String) -> Dictionary:
	for z: Dictionary in map_def()["zones"]:
		if str(z["id"]) == id:
			return z
	return {}


func zone_open(id: String) -> bool:
	return unlock_all or level >= int(zone(id).get("level", 1))


## El edificio cabe en la parcela (las parcelas especiales solo admiten su instalación).
func fits(id: String, pl: Dictionary) -> bool:
	var kind: String = str(pl.get("kind", "grande"))
	if kind in ["logistica", "tren", "puerto"]:
		return id == kind
	if id in ["logistica", "tren", "puerto"]:
		return false
	if Catalog.is_factory(id) and kind != "grande":
		return false
	var s: Array = Catalog.item(id)["size"]
	var r: Rect2i = plot_rect(pl)
	var a := Vector2i(int(s[0]), int(s[1]))
	return maxi(a.x, a.y) <= maxi(r.size.x, r.size.y) and mini(a.x, a.y) <= mini(r.size.x, r.size.y)


## Rectángulo que ocupa un edificio (su parcela).
func brect(b: Dictionary) -> Rect2i:
	if b.has("plot"):
		return plot_rect(plot(str(b["plot"])))
	return footprint(str(b["kind"]), b["cell"], int(b["rot"]))


## Lado de la parcela que da a la calle: (0,1) sur, (0,-1) norte, (1,0) este, (-1,0) oeste.
static func face_dir(face: String) -> Vector2i:
	match face:
		"n":
			return Vector2i(0, -1)
		"e":
			return Vector2i(1, 0)
		"w":
			return Vector2i(-1, 0)
	return Vector2i(0, 1)


var _water: Dictionary = {}


func water() -> Dictionary:
	if _water.is_empty():
		for r: Array in map_def().get("water", []):
			for y: int in range(int(r[1]), int(r[1]) + int(r[3])):
				for x: int in range(int(r[0]), int(r[0]) + int(r[2])):
					_water[Vector2i(x, y)] = true
	return _water


func is_water(c: Vector2i) -> bool:
	return water().has(c)


func is_sea(c: Vector2i) -> bool:
	return c.y >= sea_y()


var _roads: Dictionary = {}


## Casillas de calle del mapa: casilla -> tipo ("hw" autovía, "av" avenida, "st" calle).
func road_cells() -> Dictionary:
	if _roads.is_empty():
		for rd: Dictionary in map_def()["roads"]:
			var r: Rect2i = rect_of(rd["r"])
			for y: int in range(r.position.y, r.end.y):
				for x: int in range(r.position.x, r.end.x):
					_roads[Vector2i(x, y)] = str(rd.get("k", "st"))
	return _roads


func connected_roads() -> Dictionary:
	return road_cells()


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


## Casillas ocupadas por edificios: casilla -> uid.
func occupied() -> Dictionary:
	var occ: Dictionary = {}
	for b: Dictionary in buildings:
		var r: Rect2i = brect(b)
		for y: int in range(r.position.y, r.end.y):
			for x: int in range(r.position.x, r.end.x):
				occ[Vector2i(x, y)] = int(b["uid"])
	return occ


## Todas las parcelas dan a una calle.
func touches_road(_r: Rect2i, _roads: Dictionary = {}) -> bool:
	return true


func has_road_access(_b: Dictionary) -> bool:
	return true


func unlocked(id: String) -> bool:
	return unlock_all or level >= int(Catalog.item(id)["level"])


func set_unlock_all(on: bool) -> void:
	unlock_all = on
	if on:
		message.emit("Todo desbloqueado: fábricas, infraestructuras, barcos y distritos del mapa")
	changed.emit()


static func needs_road(_id: String) -> bool:
	return true


## Estado de construcción en la parcela que contiene `cell`.
## status: "ok", "fuera" (no hay parcela), "ocupado", "zona" (distrito cerrado), "no_cabe",
## "nivel", "dinero", "limite", "un_puerto".
func placement_info(id: String, cell: Vector2i, _rot: int = 0) -> Dictionary:
	var it: Dictionary = Catalog.item(id)
	var out: Dictionary = {"status": "ok", "cost": int(it["cost"]), "plot": ""}
	var pl: Dictionary = plot_at(cell)
	if pl.is_empty():
		out["status"] = "fuera"
		return out
	out["plot"] = str(pl["id"])
	if not unlocked(id):
		out["status"] = "nivel"
	elif Catalog.is_factory(id) and factories().size() >= max_factories():
		out["status"] = "limite"
	elif not building_on(str(pl["id"])).is_empty():
		out["status"] = "ocupado"
	elif not zone_open(str(pl["zone"])):
		out["status"] = "zona"
		out["zone_level"] = int(zone(str(pl["zone"]))["level"])
	elif not fits(id, pl):
		out["status"] = "no_cabe"
	elif id == "puerto" and not port().is_empty():
		out["status"] = "un_puerto"
	elif id == "reciclaje" and not Recycle.plant_building(self).is_empty():
		out["status"] = "una_planta"
	elif coins < int(it["cost"]):
		out["status"] = "dinero"
	return out


func placement(id: String, cell: Vector2i, rot: int = 0) -> String:
	return str(placement_info(id, cell, rot)["status"])


static func can_place(status: String) -> bool:
	return status == "ok"


## Parcelas libres donde se puede construir el edificio ahora mismo.
func free_plots_for(id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for pl: Dictionary in plots():
		if can_place(placement(id, plot_rect(pl).position)):
			out.append(pl)
	return out


## Construye en la parcela que contiene `cell`.
func place(id: String, cell: Vector2i, _rot: int = 0, supplier: String = "", logistics: String = "", _connect: bool = true) -> Dictionary:
	var info: Dictionary = placement_info(id, cell)
	if not can_place(str(info["status"])):
		return {}
	var pl: Dictionary = plot(str(info["plot"]))
	coins -= int(Catalog.item(id)["cost"])
	var b: Dictionary = {"uid": next_uid, "kind": id, "cell": plot_rect(pl).position, "rot": 0, "plot": str(pl["id"])}
	last_built = next_uid
	next_uid += 1
	if Catalog.is_factory(id) and Catalog.playable(id):
		b["factory"] = _new_factory(id, supplier, logistics)
	if id == "reciclaje":
		b["recycle"] = Recycle.new_plant()
		message.emit("¡Planta de reciclaje construida! Los residuos de tus fábricas vendrán aquí")
	if id == "puerto":
		b["quay"] = face_dir(str(pl["face"]))
		b["port"] = Harbor.new_port()
		message.emit("¡Puerto construido! Entra y contrata un barco para exportar e importar")
	buildings.append(b)
	changed.emit()
	return b


## Lado por el que llega la calle (para orientar el interior de la fábrica).
func road_side(b: Dictionary) -> Vector2i:
	if b.has("plot"):
		return face_dir(str(plot(str(b["plot"])).get("face", "s")))
	return Vector2i(0, 1)


## Partidas del mapa antiguo (colocación libre): cada edificio pasa a una parcela compatible,
## primero de los distritos abiertos; carreteras, árboles y setos desaparecen. Devuelve los movidos.
func migrate_to_plots() -> int:
	var moved: int = 0
	var keep: Array[Dictionary] = []
	var order: Array = buildings.duplicate()
	order.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return (1 if x.has("factory") else 0) > (1 if y.has("factory") else 0))
	for b: Dictionary in order:
		var id: String = str(b["kind"])
		if id in ["carretera", "arbol", "seto", "puente"]:
			continue
		if b.has("plot") and not plot(str(b["plot"])).is_empty():
			keep.append(b)
			continue
		var best: Dictionary = {}
		for pass_open: bool in [true, false]:
			for pl: Dictionary in plots():
				if not best.is_empty():
					break
				var taken: bool = false
				for k: Dictionary in keep:
					taken = taken or str(k["plot"]) == str(pl["id"])
				if taken or not fits(id, pl) or (pass_open and not zone_open(str(pl["zone"]))):
					continue
				best = pl
			if not best.is_empty():
				break
		if best.is_empty():
			coins += int(Catalog.item(id)["cost"])
			continue
		b["plot"] = str(best["id"])
		b["cell"] = plot_rect(best).position
		b["rot"] = 0
		if b.has("port"):
			b["quay"] = face_dir(str(best["face"]))
		keep.append(b)
		moved += 1
	buildings.clear()
	for k: Dictionary in keep:
		buildings.append(k)
	return moved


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
	t += Recycle.costs_per_min(self)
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
	Recycle.add_waste(self, f, "recepcion", check.index)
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
	Recycle.add_waste(self, f, "produccion", maxf(1.0, used / 2.0))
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
	Recycle.add_waste(self, f, "empaquetado")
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
		Recycle.add_waste(self, f, "expedicion", sent)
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
	Recycle.tick(self, dt)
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
	if section in ["recepcion", "produccion"]:
		Recycle.add_waste(self, f, section)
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
			"next_uid": next_uid, "saturation": saturation, "salary_debt": salary_debt, "saved_at": now(), "unlock_all": unlock_all, "tutorial": tutorial, "map_v": MAP_VERSION, "stats": stats, "goals": goals}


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
	for bb: Dictionary in c.buildings:
		if str(bb["kind"]) == "reciclaje" and not bb.has("recycle"):
			bb["recycle"] = Recycle.new_plant()
	if int(d.get("map_v", 1)) < MAP_VERSION and not c.buildings.is_empty():
		var moved: int = c.migrate_to_plots()
		c.pending_note = "¡Nuevo mapa por distritos! Hemos llevado tus %d edificios a parcelas con calle." % moved
	c.catch_up(c.now() - float(d.get("saved_at", c.now())))
	return c


func _parse_v2(t: String) -> Vector2i:
	var p: PackedStringArray = t.trim_prefix("(").trim_suffix(")").split(",")
	return Vector2i(int(p[0]), int(p[1])) if p.size() == 2 else Vector2i.ZERO
