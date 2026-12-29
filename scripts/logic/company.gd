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
const SECTIONS: Array[String] = ["recepcion", "produccion", "acabado", "empaquetado", "expedicion"]
## Cadena obligatoria. ACABADO es opcional: no frena a nadie ni cuenta para subir la fábrica de nivel.
const CHAIN: Array[String] = ["recepcion", "produccion", "empaquetado", "expedicion"]
const SECTION_NAMES: Dictionary = {"recepcion": "Recepción", "produccion": "Producción", "acabado": "Acabado", "empaquetado": "Empaquetado", "expedicion": "Expedición",
		"atraque": "Atraque", "grua": "Grúa",
		"agujas": "Cambio de agujas", "portico": "Descarga", "vagones": "Carga de vagones", "aduana": "Aduana"}

var coins: int = 0
var gems: int = 0
var xp: int = 0
var level: int = 1
var buildings: Array[Dictionary] = []
var next_uid: int = 1
var saturation: Dictionary = {}
## Nómina: facturas de la semana, atrasos, semana en curso y cerrada, y resumen que enseña el mapa.
var bills: Dictionary = {}
var owed: int = 0
var week: Dictionary = {}
var last_week: Dictionary = {}
var week_report: Dictionary = {}
var pay_week: int = -1
## Banco central: {loans, ok, miss}.
var bank: Dictionary = {}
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
## Versión del mapa guardada (3 = distritos con parcelas; 4 = parcelas grandes de 8×6).
const MAP_VERSION: int = 4
## Versión de las reglas de nivel (2 = fábricas hasta el nivel 10).
const RULES_VERSION: int = 2
## Parcelas que solo admiten su propia instalación.
const SPECIAL: Array[String] = ["logistica", "tren", "puerto", "reciclaje", "ayuntamiento"]
## Viajes en marcha que dibuja el mapa: {kind, uid, t0, t1, in, level, back}. No se guardan.
var trips: Array[Dictionary] = []
var _trip_n: int = 0
## El jugador está en un minijuego de la terminal (el tren espera). No se guarda.
var rail_busy: bool = false
## Aviso para mostrar al cargar (p. ej. tras migrar la partida).
var pending_note: String = ""
## Lo ocurrido mientras el juego estaba cerrado (vacío si ha sido poco rato). No se guarda.
var away: Dictionary = {}
## Paso del tutorial (99 = terminado).
var tutorial: int = 0
## Contadores de por vida (misiones y logros): cajas revisadas, productos, pedidos, ventas…
var stats: Dictionary = {}
## Estado de misiones diarias, semanales y logros cobrados (ver Goals).
var goals: Dictionary = {}
## Puntos con cada cliente (Loyalty), evento corto en marcha (Events) y récords de minijuegos (Records).
var loyal: Dictionary = {}
var event: Dictionary = {}
var records: Dictionary = {}
## Cuentas por hora (Books), misiones de los personajes (Story) y pase de temporada (Pass).
var books: Dictionary = {}
var story: Dictionary = {}
var season_pass: Dictionary = {}
## Adornos ganados para el polígono y lo que llevan los camiones en el techo.
var decor: Array = []
var truck_hat: String = ""
## Obras terminadas que el mapa aún no ha enseñado: {uid, level}. No se guarda.
var premieres: Array[Dictionary] = []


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
	return unlock_all or level >= Loyalty.zone_level(self, int(zone(id).get("level", 1)))


## El edificio cabe en la parcela (las parcelas especiales solo admiten su instalación).
func fits(id: String, pl: Dictionary) -> bool:
	var kind: String = str(pl.get("kind", "grande"))
	if kind in SPECIAL:
		return id == kind
	if id in SPECIAL or bool(Catalog.item(id).get("annex", false)):
		return false
	# El barrio es para tiendas y servicios; sus tiendas propias solo van allí
	var town: bool = bool(Catalog.item(id).get("town", false))
	if kind == "barrio":
		if not (town or id == "cafeteria" or Catalog.data()["shops"].has(id)):
			return false
	elif town:
		return false
	# Las parcelas grandes se reservan para fábricas
	if (id == "cafeteria" or Catalog.data()["shops"].has(id)) and not kind in ["pequena", "barrio"]:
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
	elif str(pl.get("kind", "")) == "barrio" and Hood.hall(self).is_empty():
		out["status"] = "ayuntamiento"
	elif id in ["ayuntamiento", "solar", "escuela", "bomberos"] and buildings.any(func(b: Dictionary) -> bool: return str(b["kind"]) == id):
		out["status"] = "ya_tienes"
	elif id == "puerto" and not port().is_empty():
		out["status"] = "un_puerto"
	elif id == "reciclaje" and not Recycle.plant_building(self).is_empty():
		out["status"] = "una_planta"
	elif Catalog.data()["shops"].has(id) and Cafe.owned(self, id):
		out["status"] = "ya_tienes"
	elif id == "cafeteria" and not Cafe.building(self).is_empty():
		out["status"] = "una_cafeteria"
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
	if id == "cafeteria":
		b["cafe"] = Cafe.new_cafe()
		message.emit("¡Cafetería abierta! Ya hay gente esperando en la barra")
	if Catalog.data()["shops"].has(id):
		b["cafe"] = Cafe.new_cafe(id)
		message.emit("¡%s en marcha! Ya hay gente esperando" % Catalog.item(id)["name"])
	if id == "ayuntamiento":
		b["hall"] = Hood.new_hall(self)
		message.emit("¡Barrio fundado! Ya llegan los primeros %d vecinos" % int(b["hall"]["pop"]))
	if id == "escuela":
		b["school"] = {"level": 1}
		message.emit("¡Escuela abierta! Apunta a un empleado a su primer curso")
	if id == "bomberos":
		b["fire"] = {"level": 1, "next": now(), "calls": 0}
		message.emit("¡Bomberos de guardia! Las averías durarán la mitad")
	if id == "tren":
		b["rail"] = Railway.new_terminal(self)
		message.emit("¡Apeadero montado! El próximo tren ya parará aquí")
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
	migration_refund = 0
	var keep: Array[Dictionary] = []
	var order: Array = buildings.duplicate()
	order.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return (1 if x.has("factory") else 0) > (1 if y.has("factory") else 0))
	for b: Dictionary in order:
		var id: String = str(b["kind"])
		if id in ["carretera", "arbol", "seto", "puente"]:
			continue
		if bool(Catalog.item(id).get("annex", false)):
			# Almacén, muelle, oficina y taller van ahora en el patio de cada fábrica
			coins += int(Catalog.item(id)["cost"])
			migration_refund += int(Catalog.item(id)["cost"])
			continue
		if b.has("plot"):
			var pl0: Dictionary = plot(str(b["plot"]))
			var busy: bool = false
			for k: Dictionary in keep:
				busy = busy or str(k["plot"]) == str(b["plot"])
			if not pl0.is_empty() and not busy and fits(id, pl0):
				b["cell"] = plot_rect(pl0).position
				if b.has("port"):
					b["quay"] = face_dir(str(pl0["face"]))
				keep.append(b)
				moved += 1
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
			migration_refund += int(Catalog.item(id)["cost"])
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


## Monedas devueltas en la última migración por edificios que ya no caben.
var migration_refund: int = 0


func _new_factory(type_id: String, sup: String, logi: String) -> Dictionary:
	var f: Dictionary = {"type": type_id, "level": 1, "supplier": sup, "logistics": logi, "incoming": 0, "defects": 0, "expired": 0,
			"stock": 0, "products": [], "orders": [], "shipments": [], "order_timer": 0.0, "price_now": 0.0, "sections": {}, "annex": {}, "transit": [], "inbound": []}
	fit_products(f)
	for s: String in SECTIONS:
		f["sections"][s] = [_puesto()] if s != "acabado" else []
	Plant.ensure(f)
	_roll_price(f)
	f["incoming"] = 10
	f["defects"] = 1
	f["expired"] = 1 if expires(f) else 0
	while (f["orders"] as Array).size() < 2:
		(f["orders"] as Array).append(new_order(f))
	message.emit("Primer lote de %s de regalo: llega a Recepción" % supplier(f)["name"])
	return f


## Valor de una lista por producto (las partidas antiguas tenían solo 4 productos).
static func at(list: Array, k: int) -> int:
	return int(list[k]) if k < list.size() else 0


static func add_at(list: Array, k: int, n: int) -> void:
	while list.size() <= k:
		list.append(0)
	list[k] = int(list[k]) + n


## Un hueco por cada producto de su actividad.
static func fit_products(f: Dictionary) -> void:
	if not f.has("products"):
		f["products"] = []
	if not f.has("finished"):
		f["finished"] = []
	while (f["products"] as Array).size() < Catalog.products(str(f["type"])).size():
		(f["products"] as Array).append(0)
	while (f["finished"] as Array).size() < (f["products"] as Array).size():
		(f["finished"] as Array).append(0)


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


## Alta con un proveedor o una empresa de reparto: se paga una sola vez por fábrica.
func join_cost(f: Dictionary, partner: Dictionary) -> int:
	var id: String = str(partner["id"])
	if id == str(f.get("supplier", "")) or id == str(f.get("logistics", "")) or (f.get("signed", []) as Array).has(id):
		return 0
	return int(partner.get("join", 0))


func _partner(f: Dictionary, sup: String, logi: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s: Dictionary in ftype(f)["suppliers"]:
		if str(s["id"]) == sup:
			out.append(s)
	for l: Dictionary in Catalog.data()["logistics"]:
		if str(l["id"]) == logi:
			out.append(l)
	return out


## Cambia de proveedor o de reparto pagando el alta. Devuelve false si no llega el dinero.
func change_partners(f: Dictionary, sup: String, logi: String) -> bool:
	var cost: int = 0
	var news: Array[Dictionary] = _partner(f, sup, logi)
	for p: Dictionary in news:
		cost += join_cost(f, p)
	if cost > coins:
		return false
	var known: Array = f.get("signed", [])
	for id: String in [str(f["supplier"]), str(f["logistics"]), sup, logi]:
		if id != "" and not known.has(id):
			known.append(id)
	f["signed"] = known
	_pay_join(uid_of(f), cost)
	if sup != "":
		f["supplier"] = sup
		_roll_price(f)
	if logi != "":
		f["logistics"] = logi
	changed.emit()
	return true


func _pay_join(uid: int, cost: int) -> void:
	if cost > 0:
		coins -= cost
		Books.add(self, uid, "obras", -cost)


## Altas de una fábrica recién construida.
func sign_partners(f: Dictionary) -> int:
	var cost: int = 0
	for p: Dictionary in _partner(f, str(f["supplier"]), str(f["logistics"])):
		cost += int(p.get("join", 0))
	cost = mini(cost, coins)
	_pay_join(uid_of(f), cost)
	return cost


## Lo que cobra la empresa de reparto por llevar un pedido de este valor.
static func carrier_fee(l: Dictionary, value: int) -> int:
	return maxi(int(l["min"]), int(round(value * float(l["rate"]))))


## Coste de enviar todo lo que está preparado.
func ship_quote(f: Dictionary) -> int:
	var t: int = 0
	for o: Dictionary in f["orders"]:
		if bool(o["packed"]) and by_road(o):
			t += carrier_fee(logistics(f), order_value(f, o))
	return t


## Parte del precio que devuelve el proveedor por cada caja mala rechazada.
func refund_box(f: Dictionary) -> int:
	return int(round(float(f["price_now"]) * box_units() * float(supplier(f).get("refund", 1.0))))


func box_units() -> int:
	return int(Catalog.data()["box_units"])


func _roll_price(f: Dictionary) -> void:
	var s: Dictionary = supplier(f)
	f["price_now"] = float(s["unit_price"]) * (1.0 + rng.randf_range(-float(s["variation"]), float(s["variation"])))


## Cajas por compra (el muelle de carga admite camiones más llenos).
func lot_boxes(f: Dictionary = {}) -> int:
	return 10 + (int(Perks.add(f, "lot_add")) if not f.is_empty() else 0)


## Precio de la mercancía por unidad con los descuentos propios de la fábrica.
func goods_cost(f: Dictionary) -> float:
	var m: float = Perks.mult(f, "cost_mult")
	if not Recycle.plant_building(self).is_empty():
		m *= Perks.mult(f, "recycled_cost_mult")
	return float(f["price_now"]) * m * (1.0 - Trades.discount(self, str(f["type"])))


func lot_quote(f: Dictionary) -> int:
	return int(round(goods_cost(f) * lot_boxes(f) * box_units()))


## Por qué no se puede comprar un lote ahora ("" si se puede).
func buy_block(f: Dictionary, boxes: int = -1) -> String:
	var n: int = lot_boxes(f) if boxes < 0 else boxes
	if Perks.stored(self, f) + n * box_units() > Perks.storage(f) + box_units() * 10:
		return "Almacén lleno: envía pedidos o amplíalo en el PATIO"
	if boxes < 0 and coins < lot_quote(f):
		return "No tienes monedas suficientes"
	return ""


# ---------------------------------------------------------------- transporte
func transit_boxes(f: Dictionary) -> int:
	var n: int = 0
	for tr: Dictionary in f.get("transit", []):
		n += int(tr["boxes"])
	return n


## Mercancía en camión hacia Recepción. origin: "compra" (autovía), "puerto" o "tren".
func send_goods(f: Dictionary, boxes: int, damaged: int, expired: int, origin: String = "compra") -> float:
	var dv: Dictionary = Catalog.data()["delivery"]
	var secs: float = float(dv["seconds"]) if origin == "compra" else float(dv["internal_seconds"])
	secs *= Railway.access_mult(self)
	if not f.has("transit"):
		f["transit"] = []
	(f["transit"] as Array).append({"boxes": boxes, "damaged": damaged, "expired": expired, "eta": now() + secs, "from": origin})
	add_trip(origin, uid_of(f), secs, true, factory_level(f), true)
	return secs


## Segundos que faltan para el próximo camión (-1 si no viene ninguno).
func next_delivery(f: Dictionary) -> float:
	var best: float = -1.0
	for tr: Dictionary in f.get("transit", []):
		var left: float = maxf(0.0, float(tr["eta"]) - now())
		best = left if best < 0.0 else minf(best, left)
	return best


func uid_of(f: Dictionary) -> int:
	for b: Dictionary in buildings:
		if b.has("factory") and is_same(b["factory"], f):
			return int(b["uid"])
	return -1


## Apunta un viaje para que el mapa dibuje su vehículo. inward: hacia el edificio `uid`.
func add_trip(kind: String, uid: int, secs: float, inward: bool, lv: int = 1, back: bool = false, from: int = -1) -> void:
	_trip_n += 1
	trips.append({"id": _trip_n, "kind": kind, "uid": uid, "t0": now(), "t1": now() + secs, "in": inward, "level": lv, "back": back, "from": from})
	if trips.size() > 40:
		trips.pop_front()


func _tick_transit(f: Dictionary, t: float) -> bool:
	var dirty: bool = false
	for tr: Dictionary in (f.get("transit", []) as Array).duplicate():
		if t >= float(tr["eta"]):
			(f["transit"] as Array).erase(tr)
			f["incoming"] = int(f["incoming"]) + int(tr["boxes"])
			f["defects"] = int(f["defects"]) + int(tr["damaged"])
			f["expired"] = int(f.get("expired", 0)) + int(tr["expired"])
			message.emit("Camión descargado en %s: %d cajas" % [ftype(f)["name"], int(tr["boxes"])])
			dirty = true
	return dirty


## Los productos de esta fábrica tienen fecha de caducidad.
func expires(f: Dictionary) -> bool:
	return bool(ftype(f).get("expires", true))


## Compra un lote: sale un camión y llega a Recepción a los pocos segundos. La fiabilidad decide cuántas cajas llegan; las tasas del
## proveedor, cuántas vienen dañadas (golpeadas o mojadas) y cuántas caducadas.
func buy_lot(f: Dictionary) -> Dictionary:
	var s: Dictionary = supplier(f)
	var why: String = buy_block(f)
	if why != "":
		return {"ok": false, "reason": why}
	var boxes: int = lot_boxes(f)
	var dmg: float = float(s.get("damage_rate", 0.1)) * Perks.mult(f, "damage_mult")
	var exp_r: float = float(s.get("expired_rate", 0.05)) * Perks.mult(f, "expired_mult")
	if rng.randf() > float(s["reliability"]):
		boxes = int(round(boxes * rng.randf_range(0.6, 0.9)))
	var damaged: int = 0
	var expired: int = 0
	for i: int in boxes:
		var roll: float = rng.randf()
		if roll < dmg:
			damaged += 1
		elif expires(f) and roll < dmg + exp_r:
			expired += 1
	var cost: int = int(round(goods_cost(f) * boxes * box_units()))
	coins -= cost
	Books.add(self, uid_of(f), "mercancia", -cost)
	var secs: float = send_goods(f, boxes, damaged, expired)
	_roll_price(f)
	changed.emit()
	return {"ok": true, "boxes": boxes, "lot": lot_boxes(f), "eta": secs, "cost": cost, "defects": damaged + expired, "damaged": damaged, "expired": expired}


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
## Candidatos de la agencia. En Producción y Recepción siempre hay uno que sabe llevarlas solo.
func candidates(n: int = 3, section: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in n:
		out.append(Staff.candidate(rng, {"produccion": "jefe", "recepcion": "comprador"}.get(section, "") if i == n - 1 else ""))
	return out


func hire(f: Dictionary, section: String, i: int, cand: Dictionary) -> bool:
	var p: Dictionary = f["sections"][section][i]
	if not (p["worker"] as Dictionary).is_empty() or coins < int(cand["hire"]):
		return false
	coins -= int(cand["hire"])
	Books.add(self, uid_of(f), "obras", -int(cand["hire"]))
	p["worker"] = cand.duplicate()
	p["carry"] = 0.0
	stat("hires")
	message.emit("%s trabaja en %s" % [cand["name"], SECTION_NAMES[section]])
	changed.emit()
	return true


func fire(f: Dictionary, section: String, i: int) -> void:
	Payroll.leave(self, f["sections"][section][i]["worker"])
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
		elif b.has("rail"):
			out.append(b["rail"])
	return out


func workers() -> int:
	var n: int = 0
	for d: Dictionary in staffed():
		for s: String in d["sections"]:
			for p: Dictionary in d["sections"][s]:
				if not (p["worker"] as Dictionary).is_empty():
					n += 1
	return n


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
			if int(f["incoming"]) > 0:
				return ""
			if transit_boxes(f) > 0:
				return "El camión llega en %d s" % int(ceil(next_delivery(f)))
			return "No hay cajas por revisar: compra un lote al proveedor"
		"produccion":
			return "" if int(f["stock"]) > 0 else "Sin mercancía en el almacén: primero revisa cajas en Recepción"
		"acabado":
			if not Plant.is_open(f, section):
				return "Se abre con la fábrica en nivel %d" % int(finish_cfg()["level"])
			for k: int in (f["products"] as Array).size():
				if unfinished(f, k) > 0:
					return ""
			return "No hay productos sin acabar: fabrica más en Producción"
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
	for i: int in check.index:
		var b: Dictionary = check.boxes[i]
		var decision: String = check.log[i]
		if decision == "Correcto":
			good_boxes += 1
		elif decision == "Bien rechazada" and str(b["defect"]) != "":
			refunded += refund_box(f)
	var fine: int = check.bad_accepted() * bad_accept_fine(f)
	f["defects"] = maxi(0, int(f["defects"]) - mini(int(f["defects"]), check.damaged_seen()))
	f["expired"] = maxi(0, int(f.get("expired", 0)) - mini(int(f.get("expired", 0)), check.expired_seen()))
	f["incoming"] = maxi(0, int(f["incoming"]) - check.real_boxes_seen())
	f["stock"] = int(f["stock"]) + good_boxes * box_units()
	coins = maxi(0, coins + refunded - fine)
	stat("boxes_checked", check.index)
	Recycle.add_waste(self, f, "recepcion", check.index)
	Plant.add_wear(self, f, "recepcion", float(Plant.cfg()["wear"]["play"]))
	var bad_seen: int = check.damaged_seen() + check.expired_seen()
	var lines: Array = ["Mercancía aceptada: %d unidades" % (good_boxes * box_units()), "Cajas malas de %s: %d de %d" % [supplier(f)["name"], bad_seen, check.index]]
	if refunded > 0:
		lines.append("Te devuelve el %d %%: +%d monedas" % [int(round(float(supplier(f).get("refund", 1.0)) * 100.0)), refunded])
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
	for k: int in made.size():
		add_at(f["products"], k, made[k])
		total += made[k]
	stat("products_made", total)
	Recycle.add_waste(self, f, "produccion", maxf(1.0, used / 2.0))
	changed.emit()


## Producto que más falta para los pedidos abiertos (contando lo ya fabricado y `extra`).
func needed_kind(f: Dictionary, extra: Array[int] = [], pool: Array[int] = []) -> int:
	var best: int = -1
	var best_v: int = 0
	var short: Array[int] = shortage(f, extra)
	for k: int in short.size():
		if short[k] > best_v and (pool.is_empty() or pool.has(k)):
			best_v = short[k]
			best = k
	return best


## Unidades de cada producto que faltan para los pedidos abiertos.
func shortage(f: Dictionary, extra: Array[int] = []) -> Array[int]:
	var short: Array[int] = []
	short.resize(Catalog.products(str(f["type"])).size())
	short.fill(0)
	for o: Dictionary in f["orders"]:
		if not bool(o["packed"]):
			for k: int in (o["need"] as Array).size():
				add_at(short, k, int(o["need"][k]))
	for k: int in short.size():
		short[k] = maxi(0, short[k] - at(f["products"], k) - at(extra, k))
	return short


func packable_orders(f: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var avail: Array = (f["products"] as Array).duplicate()
	var orders: Array = f["orders"]
	for i: int in orders.size():
		var o: Dictionary = orders[i]
		if bool(o["packed"]):
			continue
		var ok: bool = true
		for k: int in (o["need"] as Array).size():
			ok = ok and at(avail, k) >= int(o["need"][k])
		if ok:
			for k: int in (o["need"] as Array).size():
				add_at(avail, k, -int(o["need"][k]))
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
		if bool(o["packed"]) or by_road(o) == false:
			continue
		var take: Array[int] = []
		var n: int = 0
		for k: int in (o["need"] as Array).size():
			take.append(mini(int(o["need"][k]), at(f["products"], k)))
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
	for k: int in (o["need"] as Array).size():
		o["need"][k] = int(o["need"][k]) - int(pt["take"][k])
	o["xp"] = maxi(1, int(o["xp"]) - int(part["xp"]))
	(f["orders"] as Array).insert(int(pt["index"]), part)
	changed.emit()
	return true


## El pedido sale en camión (los de exportación esperan al barco y los del tren, a la terminal).
static func by_road(o: Dictionary) -> bool:
	return not bool(o.get("export", false)) and not bool(o.get("rail", false))


## Pedidos empaquetados que salen en camión.
func packed_orders(f: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var orders: Array = f["orders"]
	for i: int in orders.size():
		if bool(orders[i]["packed"]) and by_road(orders[i]):
			out.append(i)
	return out


func pack_order(f: Dictionary, i: int) -> bool:
	var o: Dictionary = f["orders"][i]
	for k: int in (o["need"] as Array).size():
		if at(f["products"], k) < int(o["need"][k]):
			return false
	for k: int in (o["need"] as Array).size():
		# Primero salen las unidades con acabado
		var nice: int = mini(int(o["need"][k]), at(f.get("finished", []), k))
		if nice > 0:
			add_at(f["finished"], k, -nice)
			o["finished"] = int(o.get("finished", 0)) + nice
		add_at(f["products"], k, -int(o["need"][k]))
	o["packed"] = true
	Recycle.add_waste(self, f, "empaquetado")
	Plant.add_wear(self, f, "empaquetado", float(Plant.cfg()["wear"]["unit"]) * 2.0)
	changed.emit()
	return true


# ---------------------------------------------------------------- acabado
func finish_cfg() -> Dictionary:
	return Catalog.data()["finish"]


## Unidades fabricadas de ese producto que aún no llevan acabado.
func unfinished(f: Dictionary, k: int) -> int:
	return maxi(0, at(f["products"], k) - at(f.get("finished", []), k))


## Productos sin acabar, primero los que piden los pedidos abiertos: [[producto, unidades], …].
func finish_queue(f: Dictionary) -> Array:
	var asked: Array[int] = []
	for o: Dictionary in f["orders"]:
		if not bool(o["packed"]):
			for k: int in (o["need"] as Array).size():
				add_at(asked, k, int(o["need"][k]))
	var out: Array = []
	for k: int in (f["products"] as Array).size():
		if unfinished(f, k) > 0:
			out.append([k, unfinished(f, k), mini(unfinished(f, k), maxi(0, at(asked, k) - at(f.get("finished", []), k)))])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2] if a[2] != b[2] else a[1] > b[1])
	return out


## Apunta unidades con acabado (nunca más de las que hay). Devuelve cuántas.
func add_finished(f: Dictionary, k: int, n: int) -> int:
	var real: int = mini(n, unfinished(f, k))
	if real > 0:
		add_at(f["finished"], k, real)
		stat("products_finished", real)
	return maxi(0, real)


func finish_finishing(f: Dictionary, made: Array[int], stars: int) -> Dictionary:
	var n: int = apply_finishing(f, made)
	Plant.add_wear(self, f, "acabado", float(Plant.cfg()["wear"]["play"]))
	return _reward(stars, ["Con acabado: %d unidades, se pagan un %d %% más" % [n, int(round(float(finish_cfg()["bonus"]) * 100.0))]])


func apply_finishing(f: Dictionary, made: Array[int]) -> int:
	var n: int = 0
	for k: int in made.size():
		n += add_finished(f, k, made[k])
	Recycle.add_waste(self, f, "acabado", n)
	changed.emit()
	return n


## Monedas de más que trae el acabado en un pedido ya empaquetado.
func finish_extra(f: Dictionary, o: Dictionary) -> int:
	return int(round(int(o.get("finished", 0)) * float(finish_cfg()["bonus"]) * float(o["unit_price"]) * float(supplier(f)["quality_mult"])))


func finish_packing(stars: int) -> Dictionary:
	return _reward(stars, [])


## Prima por rapidez del último envío.
## Lo que cobró el reparto en el último envío y la confianza que suma.
var last_fee: int = 0
var last_trust: int = 0
var last_rush: int = 0


## Qué le falta a un pedido para salir. `step`: listo, empaquetar, fabricar, recepcion o comprar;
## los ya preparados por barco o tren dan "puerto" o "terminal".
func order_step(f: Dictionary, o: Dictionary) -> String:
	if bool(o["packed"]):
		if bool(o.get("export", false)):
			return "puerto"
		return "terminal" if bool(o.get("rail", false)) else "listo"
	var short: int = 0
	for k: int in (o["need"] as Array).size():
		short += maxi(0, int(o["need"][k]) - at(f["products"], k))
	if short == 0:
		return "empaquetar"
	if int(f["stock"]) > 0:
		return "fabricar"
	return "recepcion" if int(f["incoming"]) > 0 or not (f.get("transit", []) as Array).is_empty() else "comprar"


## Rechaza un pedido sin preparar. El siguiente tarda un poco más en llegar.
func reject_order(f: Dictionary, o: Dictionary) -> bool:
	if bool(o["packed"]) or not (f["orders"] as Array).has(o):
		return false
	(f["orders"] as Array).erase(o)
	f["order_timer"] = minf(float(f["order_timer"]), float(ftype(f)["order_every"]) - float(Catalog.data()["orders"]["reject_wait"]))
	changed.emit()
	return true


## Envía todos los pedidos preparados. Las estrellas de la carga reducen los daños.
func ship_packed(f: Dictionary, stars: int = 0) -> int:
	var sent: int = 0
	last_rush = 0
	last_fee = 0
	last_trust = 0
	var carrier: Dictionary = logistics(f)
	for i: int in range((f["orders"] as Array).size() - 1, -1, -1):
		var o: Dictionary = f["orders"][i]
		if bool(o["packed"]) and by_road(o):
			var value: int = order_value(f, o)
			var prime: int = int(round(value * float(Catalog.data()["rush"]["bonus"]))) if rush_left(o) > 0.0 else 0
			last_rush += prime
			# El reparto se paga al salir; si no llega el dinero, el resto se descuenta al cobrar
			var fee: int = carrier_fee(carrier, value)
			var now_paid: int = mini(coins, fee)
			coins -= now_paid
			last_fee += fee
			last_trust = int(carrier["trust"])
			(f["shipments"] as Array).append({"carrier": str(carrier["id"]), "due": fee - now_paid, "client": o["client"], "units": order_units(o), "value": value + prime,
					"eta": now() + float(logistics(f)["time"]), "from": now(), "xp": int(o["xp"]), "bonus": stars * 0.03, "rush": prime > 0})
			(f["orders"] as Array).remove_at(i)
			sent += 1
	if sent > 0:
		add_trip("pedido", uid_of(f), float(Catalog.data()["delivery"]["seconds"]), false, factory_level(f))
		stat("orders_shipped", sent)
		Pass.earn(self, "order", sent)
		Recycle.add_waste(self, f, "expedicion", sent)
		stat("orders_" + str(f["type"]), sent)
		Plant.add_wear(self, f, "expedicion", float(Plant.cfg()["wear"]["unit"]) * 2.0)
		Books.add(self, uid_of(f), "reparto", -last_fee)
		message.emit("%d pedido(s) en camino con %s · reparto −%d" % [sent, carrier["name"], last_fee] + (" · prima por rapidez +%d" % last_rush if last_rush > 0 else ""))
		changed.emit()
	return sent


func finish_loading(f: Dictionary, stars: int) -> Dictionary:
	var sent: int = ship_packed(f, stars)
	var lines: Array = ["Pedidos enviados: %d" % sent, "%s cobra %d monedas por el reparto" % [logistics(f)["name"], last_fee]]
	if last_trust > 0:
		lines.append("Buen servicio: +%d de confianza por cliente" % last_trust)
	if last_rush > 0:
		lines.append("Prima por rapidez: +%d monedas" % last_rush)
	return _reward(stars, lines)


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
	return Seasons.multiplier(str(ftype(f)["season"]), now()) * Events.rate(self, str(f["type"]))


func new_order(f: Dictionary, export: bool = false) -> Dictionary:
	var t: Dictionary = ftype(f)
	var clients: Array = Catalog.data()["clients"]["export" if export else str(t["season"])]
	var size_range: Array = t["order_size"]
	var mult: float = season_mult(f)
	var total: int = int(round(rng.randi_range(int(size_range[0]), int(size_range[1])) * (1.25 if mult >= 1.5 else 1.0) * Perks.mult(f, "size_mult")))
	var pc: Dictionary = Catalog.data()["port"]
	if export:
		total = int(round(total * float(pc["export_size"])))
	var need: Array[int] = []
	need.resize(Catalog.products(str(f["type"])).size())
	need.fill(0)
	var kinds: int = 1 if total <= 4 else (2 if total <= 10 else 3)
	var picks: Array[int] = Perks.kinds(f)
	picks.shuffle()
	var client: String = Loyalty.pick(self, clients)
	var party: Dictionary = {} if export else _flower_event(f)
	if not party.is_empty():
		client = str((party["who"] as Array)[rng.randi_range(0, (party["who"] as Array).size() - 1)])
		var chosen: Array[int] = []
		for k: Variant in party["kinds"]:
			if picks.has(int(k)):
				chosen.append(int(k))
		if chosen.is_empty():
			party = {}
		else:
			picks = chosen
			kinds = mini(kinds, picks.size())
	var st: int = Loyalty.stars(self, client)
	total = int(round(total * (1.0 + 0.08 * st)))
	for n: int in total:
		need[picks[n % kinds]] += 1
	var sat: float = float(saturation.get(str(f["type"]), 0.0))
	var price: float = float(t["base_price"]) * (1.0 + (mult - 1.0) * 0.3) * (1.0 - sat * 0.4) * rng.randf_range(0.95, 1.1) * Perks.mult(f, "price_mult")
	price *= (1.0 + Loyalty.price_bonus(self, client)) * Loyalty.rep_price(self) * Events.price(self, str(f["type"])) * (1.0 + float(party.get("price", 0.0)))
	var o: Dictionary = {"client": client, "need": need, "unit_price": price, "xp": 10 + total, "packed": false}
	if not party.is_empty():
		o["event"] = party["name"]
	if export:
		var boat: Dictionary = Harbor.boat(port())
		o["export"] = true
		o["unit_price"] = price * float(boat.get("export_bonus", 1.4))
		o["xp"] = int(round((10 + total) * float(pc["export_xp"])))
	else:
		var ru: Dictionary = Catalog.data()["rush"]
		o["rush"] = now() + float(ru["base"]) + float(ru["per_unit"]) * total
	return o


## Encargo de flores para una celebración: bodas todo el año, más en su temporada; San Valentín en febrero.
func _flower_event(f: Dictionary) -> Dictionary:
	if str(f["type"]) != "floristeria":
		return {}
	var season: String = Seasons.name_at(now())
	for e: Dictionary in Catalog.data()["flower_events"]:
		if rng.randf() < (0.45 if (e["seasons"] as Array).has(season) else float(e["chance"])):
			return e
	return {}


## Segundos que quedan para cobrar la prima por rapidez (0 = ya no hay; llegar tarde no se castiga).
func rush_left(o: Dictionary) -> float:
	return maxf(0.0, float(o.get("rush", 0.0)) - now()) if by_road(o) else 0.0


func order_units(o: Dictionary) -> int:
	var t: int = 0
	for v: Variant in o["need"]:
		t += int(v)
	return t


func order_value(f: Dictionary, o: Dictionary) -> int:
	return int(round(order_units(o) * float(o["unit_price"]) * float(supplier(f)["quality_mult"]))) + finish_extra(f, o)


func export_orders(f: Dictionary) -> int:
	var n: int = 0
	for o: Dictionary in f["orders"]:
		n += 1 if bool(o.get("export", false)) else 0
	return n


## Segundos hasta el próximo pedido.
func next_order_in(f: Dictionary) -> float:
	return maxf(0.0, (float(ftype(f)["order_every"]) - float(f["order_timer"])) / maxf(0.1, season_mult(f) * Hood.orders(self)))


## Avisos del menú: pedidos que ya se pueden empaquetar o cargar.
func orders_to_do() -> int:
	var n: int = 0
	for b: Dictionary in factories():
		for o: Dictionary in b["factory"]["orders"]:
			n += 1 if order_step(b["factory"], o) in ["listo", "empaquetar"] else 0
	return n


## Avisos del menú: puestos parados por avería.
func faults() -> int:
	var n: int = 0
	for b: Dictionary in factories():
		for s: String in SECTIONS:
			n += 1 if Plant.blocked(b["factory"], s) else 0
	return n


func max_orders(f: Dictionary) -> int:
	return 2 + factory_level(f) + int(Perks.add(f, "orders_add"))


func _deliver(f: Dictionary, s: Dictionary) -> void:
	var l: Dictionary = Catalog.find("logistics", str(s.get("carrier", f["logistics"])))
	if l.is_empty():
		l = logistics(f)
	var eff: float = minf(0.995, float(l["efficacy"]) + float(s.get("bonus", 0.0)))
	var damaged: int = 0
	for u: int in int(s["units"]):
		if rng.randf() > eff:
			damaged += 1
	var paid: int = maxi(0, int(round(float(s["value"]) * (1.0 - float(damaged) / float(s["units"])))) - int(s.get("due", 0)))
	till_add(uid_of(f), paid)
	stat("coins_sales", paid)
	add_xp(int(s["xp"]))
	var key: String = str(f["type"])
	saturation[key] = minf(0.6, float(saturation.get(key, 0.0)) + float(s["units"]) / 150.0)
	Books.add(self, uid_of(f), "ventas", paid + int(s.get("due", 0)))
	Loyalty.delivered(self, str(s["client"]), bool(s.get("rush", false)), damaged, int(l["trust"]))
	var extra: String = " (%d dañadas)" % damaged if damaged > 0 else ""
	message.emit("%s ha pagado %d monedas%s" % [s["client"], paid, extra])


# ---------------------------------------------------------------- tiempo
func tick(dt: float) -> void:
	var dirty: bool = false
	var t: float = now()
	var pace: float = Payroll.speed(self)
	var hood: float = Hood.orders(self)
	for b: Dictionary in factories():
		var f: Dictionary = b["factory"]
		var ft: Dictionary = ftype(f)
		# Pedidos nuevos según rotación y temporada.
		f["order_timer"] = float(f["order_timer"]) + dt * season_mult(f) * hood
		if float(f["order_timer"]) >= float(ft["order_every"]):
			f["order_timer"] = 0.0
			if (f["orders"] as Array).size() < max_orders(f):
				(f["orders"] as Array).append(new_order(f))
				dirty = true
		if Staff.tick_autobuy(self, f):
			dirty = true
		if Plant.tick(self, f, dt):
			dirty = true
		if _tick_transit(f, t):
			dirty = true
		if Transfer.tick(self, f, t):
			dirty = true
		var extra: float = Perks.add(f, "income_add")
		if extra > 0.0 and not till_full(b):
			f["shop"] = float(f.get("shop", 0.0)) + extra * dt / 60.0
			if float(f["shop"]) >= 1.0:
				till_add(int(b["uid"]), int(f["shop"]))
				Books.add(self, int(b["uid"]), "ventas", int(f["shop"]))
				f["shop"] = float(f["shop"]) - int(f["shop"])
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
				p["carry"] = minf(float(p["carry"]) + dt * float(wk["speed"]) * mult * pace / seconds, 1.0)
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
	if Railway.tick(self, dt):
		dirty = true
	for tr: Dictionary in trips.duplicate():
		if t > float(tr["t1"]) + (float(tr["t1"]) - float(tr["t0"]) if bool(tr["back"]) else 0.0):
			trips.erase(tr)
	for key: String in saturation:
		saturation[key] = maxf(0.0, float(saturation[key]) - dt * 0.03 / 60.0)
	Payroll.accrue(self, dt)
	if Payroll.tick(self):
		dirty = true
	Recycle.tick(self, dt)
	if Cafe.tick(self, dt):
		dirty = true
	if Hood.tick(self, dt):
		dirty = true
	if School.tick(self):
		dirty = true
	if Events.tick(self):
		dirty = true
	Goals.tick(self)
	if dirty:
		changed.emit()


# ---------------------------------------------------------------- caja de cada edificio
## Lo que gana un edificio se queda en su caja hasta que lo tocas en el mapa.
func building_of(f: Dictionary) -> Dictionary:
	return factory_by_uid(uid_of(f))


func till_cap(b: Dictionary) -> int:
	var t: Dictionary = Catalog.data()["till"]
	if (t["flat"] as Dictionary).has(str(b.get("kind", ""))):
		return int(t["flat"][str(b["kind"])])
	var lv: int = int(b["factory"]["level"]) if b.has("factory") else (int(b["cafe"]["level"]) if b.has("cafe") else 1)
	var rich: float = maxf(1.0, float(Catalog.item(str(b["kind"])).get("base_price", 0.0)) / 12.0)
	return int((int(t["base"]) + int(t["per_level"]) * lv) * rich)


func till_full(b: Dictionary) -> bool:
	return not b.is_empty() and int(b.get("till", 0)) >= till_cap(b)


func till_add(uid: int, n: int) -> void:
	var b: Dictionary = factory_by_uid(uid)
	if b.is_empty():
		coins += n
		return
	b["till"] = int(b.get("till", 0)) + n


func till_total() -> int:
	var t: int = 0
	for b: Dictionary in buildings:
		t += int(b.get("till", 0))
	return t


## ¿Hay bastante para enseñar la moneda en el mapa?
func till_ready(b: Dictionary) -> bool:
	return int(b.get("till", 0)) >= maxi(20, int(till_cap(b) * float(Catalog.data()["till"]["show"])))


## Cobra la caja de un edificio. Devuelve lo cobrado.
func collect(uid: int) -> int:
	var b: Dictionary = factory_by_uid(uid)
	var n: int = int(b.get("till", 0))
	if n <= 0:
		return 0
	b["till"] = 0
	coins += n
	stat("collected", n)
	changed.emit()
	return n


func collect_all() -> int:
	var t: int = 0
	for b: Dictionary in buildings:
		t += collect(int(b["uid"]))
	return t


## Segundos que tarda un trabajador de velocidad 1 en una unidad de trabajo de la sección.
func section_seconds(f: Dictionary, s: String) -> float:
	var w: Dictionary = Catalog.data()["worker"]
	match s:
		"recepcion":
			return float(w["recepcion_seconds"])
		"produccion":
			return float(ftype(f)["process_seconds"]) * Perks.mult(f, "process_mult")
		"acabado":
			return float(w["acabado_seconds"])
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
	Plant.add_wear(self, f, section, float(Plant.cfg()["wear"]["unit"]) * (0.6 if Staff.has_spec(f, section, "manitas") else 1.0), robot)
	if not robot and Staff.gain(wk, School.learn(self, 6 if section in ["empaquetado", "expedicion"] else 1)):
		message.emit("%s sube a nivel %d: más rápido y preciso. Cobra %d por semana" % [wk["name"], int(wk["lv"]), Payroll.weekly(float(wk["salary"]))])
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
					coins += refund_box(f)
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
				add_at(f["products"], _most_needed(f), 1)
			return true
		"acabado":
			var q: Array = finish_queue(f)
			if q.is_empty() or not Plant.is_open(f, section):
				return false
			# Si le sale mal, la unidad se queda sin el extra y vuelve a la cola
			if rng.randf() < float(wk["precision"]):
				add_finished(f, int(q[0][0]), 1)
			return true
		"empaquetado":
			split_partial(f)
			var p: Array[int] = packable_orders(f)
			return not p.is_empty() and pack_order(f, p[0])
		_:
			# Con la caja llena, los empleados esperan a que cobres
			return not till_full(building_of(f)) and ship_packed(f) > 0


func _most_needed(f: Dictionary) -> int:
	var deficit: Array[int] = []
	for o: Dictionary in f["orders"]:
		if not bool(o["packed"]):
			for k: int in (o["need"] as Array).size():
				add_at(deficit, k, int(o["need"][k]))
	var open: Array[int] = Perks.kinds(f)
	var best: int = open[rng.randi_range(0, open.size() - 1)]
	var plan: Dictionary = Staff.plan(f)
	if open.has(int(plan["kind"])):
		best = int(plan["kind"])
		if at(f["products"], best) < int(plan["keep"]):
			return best
	var gap: int = 0
	for k: int in deficit.size():
		var g: int = deficit[k] - at(f["products"], k)
		if g > gap:
			gap = g
			best = k
	return best


func catch_up(seconds: float) -> void:
	var left: float = clampf(seconds, 0.0, Staff.offline_seconds(self))
	var unit: float = 5.0 if left <= 7200.0 else 10.0
	while left > 0.0:
		var step: float = minf(left, unit)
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
			"next_uid": next_uid, "saturation": saturation, "bills": bills, "owed": owed, "week": week, "last_week": last_week, "week_report": week_report, "pay_week": pay_week, "bank": bank, "saved_at": now(), "unlock_all": unlock_all, "tutorial": tutorial, "map_v": MAP_VERSION, "rules_v": RULES_VERSION, "stats": stats, "goals": goals, "loyal": loyal, "event": event, "records": records,
			"books": books, "story": story, "season_pass": season_pass, "decor": decor, "truck_hat": truck_hat}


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
	c.bills = d.get("bills", {})
	c.owed = int(d.get("owed", 0))
	c.week = d.get("week", {})
	c.last_week = d.get("last_week", {})
	c.week_report = d.get("week_report", {})
	c.pay_week = int(d.get("pay_week", -1))
	c.bank = Bank.load_bank(d.get("bank", {}))
	c.stats = d.get("stats", {})
	c.goals = d.get("goals", {})
	c.loyal = d.get("loyal", {})
	c.event = d.get("event", {})
	c.records = d.get("records", {})
	c.books = d.get("books", {})
	c.story = d.get("story", {})
	c.season_pass = d.get("season_pass", {})
	c.decor = d.get("decor", [])
	c.truck_hat = str(d.get("truck_hat", ""))
	for raw: Dictionary in d["buildings"]:
		var b: Dictionary = raw.duplicate(true)
		b["cell"] = Vector2i(int(raw["cell"][0]), int(raw["cell"][1]))
		b["uid"] = int(b["uid"])
		b["rot"] = int(b["rot"])
		b["till"] = int(b.get("till", 0))
		if b.has("factory"):
			var f: Dictionary = b["factory"]
			f["expired"] = f.get("expired", 0)
			for k: String in ["level", "incoming", "defects", "expired", "stock"]:
				f[k] = int(f[k])
			Plant.ensure(f)
			if int(d.get("rules_v", 1)) < RULES_VERSION:
				Plant.migrate_levels(f)
			for ak: String in f["annex"]:
				f["annex"][ak] = int(f["annex"][ak])
			var prods: Array = []
			for v: Variant in f["products"]:
				prods.append(int(v))
			f["products"] = prods
			fit_products(f)
			for fk: int in (f["finished"] as Array).size():
				f["finished"][fk] = clampi(int(f["finished"][fk]), 0, int(f["products"][fk]))
			Transfer.load_inbound(f)
			for o: Dictionary in f["orders"]:
				var need: Array = []
				for v: Variant in o["need"]:
					need.append(int(v))
				o["need"] = need
		if b.has("quay"):
			b["quay"] = Vector2i(int(b["quay"][0]), int(b["quay"][1])) if b["quay"] is Array else c._parse_v2(str(b["quay"]))
		if b.has("port"):
			Harbor.load_port(b["port"])
		if b.has("hall"):
			Hood.load_hall(b["hall"])
		for sv: String in ["school", "fire"]:
			if b.has(sv):
				b[sv]["level"] = clampi(int(b[sv]["level"]), 1, 3)
		if b.has("rail"):
			Railway.load_terminal(b["rail"])
		if b.has("cafe"):
			Cafe.load_cafe(b["cafe"])
			(b["cafe"] as Dictionary).erase("busy")
		for part: String in ["factory", "port", "rail"]:
			if b.has(part):
				for sn: String in b[part].get("sections", {}):
					for pu: Dictionary in b[part]["sections"][sn]:
						Staff.ensure(pu["worker"])
		c.buildings.append(b)
	for bb: Dictionary in c.buildings:
		if str(bb["kind"]) == "reciclaje" and not bb.has("recycle"):
			bb["recycle"] = Recycle.new_plant()
		if str(bb["kind"]) == "tren" and not bb.has("rail"):
			bb["rail"] = Railway.new_terminal(c)
	if int(d.get("map_v", 1)) < MAP_VERSION and not c.buildings.is_empty():
		var moved: int = c.migrate_to_plots()
		c.pending_note = "¡Mapa nuevo con parcelas grandes! Hemos recolocado %d edificio(s)." % moved
		if c.migration_refund > 0:
			c.pending_note += " Te devolvemos %d monedas de los que ya no van en parcela." % c.migration_refund
	# Resumen de lo que ha pasado sin el jugador (lo enseña el mapa al volver)
	var gone: float = c.now() - float(d.get("saved_at", c.now()))
	var before: Dictionary = c.stats.duplicate()
	var coins0: int = c.coins + c.till_total()
	c.catch_up(gone)
	if gone >= 300.0:
		c.away = {"secs": gone, "counted": minf(gone, Staff.offline_seconds(c)), "coins": c.coins + c.till_total() - coins0, "till": c.till_total()}
		for key: String in ["products_made", "orders_shipped", "coins_sales", "boxes_checked", "cafe_served", "recycled"]:
			c.away[key] = c.stat_value(key) - int(before.get(key, 0))
	c.trips.clear()
	return c


func _parse_v2(t: String) -> Vector2i:
	var p: PackedStringArray = t.trim_prefix("(").trim_suffix(")").split(",")
	return Vector2i(int(p[0]), int(p[1])) if p.size() == 2 else Vector2i.ZERO
