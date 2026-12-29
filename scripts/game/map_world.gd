class_name MapWorld
extends Node3D
## Decorado del polígono: escenario fijo, edificios, parcelas libres y vida (vehículos, humo, tren).
## Lo usan el mapa y el interior de la fábrica, así fuera se ve siempre lo mismo y a la misma hora.

const WATER_Y: float = MapScenery.WATER_Y

var company: Company
var scenery: Node3D
var buildings_node: Node3D
var life: MapLife
var season: SeasonDecor
## Fábrica que se está viendo por dentro (-1 en el mapa): su nave no se dibuja, su patio sí.
var inside: int = -1
var _signature: String = "-"
var _t: float = 0.0


func setup(c: Company, host: Node, inside_uid: int = -1) -> void:
	company = c
	inside = inside_uid
	scenery = MapScenery.instance()
	add_child(scenery)
	buildings_node = Node3D.new()
	add_child(buildings_node)
	life = MapLife.new()
	add_child(life)
	life.setup(self, host)
	season = SeasonDecor.new()
	add_child(season)
	season.setup(self)
	var wt: String = SeasonDecor.weather(c.now(), season.look)
	if wt != "" and host is Screen:
		(host as Screen).ui.add_child(SeasonDecor.SkyFx.new(wt))


func cell_size() -> float:
	return float(Catalog.data()["map"]["cell"])


func half() -> float:
	return company.map_size() * cell_size() / 2.0


func cell_to_world(c: Vector2) -> Vector3:
	return Vector3(c.x * cell_size() - half(), 0, c.y * cell_size() - half())


func rect_center(r: Rect2i) -> Vector3:
	return cell_to_world(Vector2(r.position) + Vector2(r.size) / 2.0)


## Vuelve a dibujar los edificios si algo ha cambiado. Devuelve true si lo ha hecho.
func redraw(extra: String = "") -> bool:
	var sig: String = extra
	sig += str(Hood.tiers(Hood.hall(company).get("hall", {})))
	for bd: Dictionary in company.buildings:
		sig += "%d:%s:%s;" % [int(bd["uid"]), str(bd.get("plot", "")), _look_key(bd)]
	if not company.port().is_empty():
		sig += str(company.port()["port"]["state"]) + str(company.port()["port"]["boat"])
	if sig == _signature:
		return false
	_signature = sig
	for c: Node in buildings_node.get_children():
		buildings_node.remove_child(c)
		c.queue_free()
	boat_node = null
	for bd: Dictionary in company.buildings:
		var n: Node3D = draw_building(buildings_node, bd)
		for l: Node in n.find_children("*", "Label3D", true, false):
			if (l as Label3D).billboard == BaseMaterial3D.BILLBOARD_ENABLED:
				(l as Label3D).visible = false
		if bd.has("quay"):
			_draw_boat(bd, n)
		if int(bd["uid"]) == inside:
			(n.get_meta("body") as Node3D).visible = false
		else:
			life.decorate(bd, n)
	if Railway.terminal(company).is_empty():
		_draw_wasteland()
	_draw_lots()
	_draw_homes()
	life.apply_daytime()
	season.redraw()
	return true


func _process(delta: float) -> void:
	_t += delta
	if boat_node != null:
		boat_node.position.y = float(boat_node.get_meta("y", 0.0)) + sin(_t * 1.5) * 0.03


## Cambia cuando el edificio debe volver a dibujarse (nivel, obra o instalaciones del patio).
func _look_key(bd: Dictionary) -> String:
	if bd.has("factory"):
		return "%d%s%s%d" % [int(bd["factory"]["level"]), str(Plant.building(bd["factory"])), str(bd["factory"].get("annex", {})), parked_cars(bd["factory"])]
	if bd.has("hall"):
		return str(int(bd["hall"]["level"]))
	if bd.has("cafe"):
		return str(int(bd["cafe"]["level"]))
	for sv: String in ["school", "fire"]:
		if bd.has(sv):
			return str(int(bd[sv]["level"]))
	if bd.has("rail"):
		return "%d%s" % [int(bd["rail"]["level"]), str(Railway.building(bd["rail"]))]
	return ""


## Mientras no hay terminal, junto a la vía solo hay un descampado en venta.
func _draw_wasteland() -> void:
	var pl: Dictionary = company.plot("TREN")
	var n := Node3D.new()
	n.name = "Descampado"
	buildings_node.add_child(n)
	n.position = rect_center(company.plot_rect(pl))
	n.rotation.y = MapScenery.face_rot(str(pl["face"]))
	RailArt.wasteland(n, Vector2(company.plot_rect(pl).size) * cell_size())


## Parcelas libres: hierba, matas y valla (dibujo pregenerado).
func _draw_lots() -> void:
	for pl: Dictionary in vacant():
		if str(pl.get("kind", "")) in ["puerto", "tren"]:
			continue
		var n: Node3D = MapScenery.lot(_lot_size(pl))
		buildings_node.add_child(n)
		n.position = rect_center(company.plot_rect(pl))
		n.rotation.y = MapScenery.face_rot(str(pl.get("face", "s")))


## Solares de casas del barrio, a la altura de los vecinos que hay.
func _draw_homes() -> void:
	var tiers: Array[int] = Hood.tiers(Hood.hall(company).get("hall", {}))
	var homes: Array = company.map_def()["homes"]
	for i: int in homes.size():
		var n: Node3D = HoodArt.home(tiers[i], i)
		buildings_node.add_child(n)
		n.position = rect_center(Company.rect_of(homes[i]))


func _lot_size(pl: Dictionary) -> Vector2i:
	var s: Vector2i = company.plot_rect(pl).size
	return Vector2i(s.y, s.x) if str(pl.get("face", "s")) in ["e", "w"] else s


func vacant() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for pl: Dictionary in company.plots():
		if not company.buildings.any(func(b: Dictionary) -> bool: return str(b.get("plot", "")) == str(pl["id"])):
			out.append(pl)
	return out


## Dibuja un edificio en su parcela, mirando a la calle.
func draw_building(parent: Node3D, bd: Dictionary) -> Node3D:
	var id: String = str(bd["kind"])
	var pl: Dictionary = company.plot(str(bd.get("plot", "")))
	var r: Rect2i = company.brect(bd)
	var face: String = str(pl.get("face", "s"))
	var size := Vector2(r.size) * cell_size()
	var wd := Vector2(size.y, size.x) if face in ["e", "w"] else size
	var n := Node3D.new()
	parent.add_child(n)
	n.position = rect_center(r)
	n.rotation.y = MapScenery.face_rot(face)
	match id:
		"puerto":
			SiteArt.port(n, wd)
		"tren":
			RailArt.terminal(n, wd, int(bd["rail"]["level"]) if bd.has("rail") else 1)
			if bd.has("rail") and Railway.building(bd["rail"]):
				for x: float in [-6.0, 6.0]:
					Build.slab(n, Vector3(0.3, 6.0, 0.3), Vector3(x, 0, 0.5), Color("ffc928"))
					Kit.box3(n, Vector3(5.0, 0.25, 0.3), Vector3(x - 1.5, 6.0, 0.5), Color("ffc928"))
		"cafeteria":
			CafeArt.building(n, wd, int(bd["cafe"]["level"]) if bd.has("cafe") else 1)
			n.set_meta("wd", wd)
		"panaderia":
			StreetArt.bakery(n, wd, int(bd["cafe"]["level"]) if bd.has("cafe") else 1)
			n.set_meta("wd", wd)
		"foodtruck":
			StreetArt.foodtruck(n, wd, int(bd["cafe"]["level"]) if bd.has("cafe") else 1)
			n.set_meta("wd", wd)
		"supermercado":
			n.add_child(HoodArt.merged("supermercado", wd, int(bd["cafe"]["level"]) if bd.has("cafe") else 1))
			n.set_meta("wd", wd)
		"ropa":
			n.add_child(HoodArt.merged("ropa", wd, int(bd["cafe"]["level"]) if bd.has("cafe") else 1))
			n.set_meta("wd", wd)
		"ayuntamiento":
			n.add_child(HoodArt.merged("ayuntamiento", wd, int(bd["hall"]["level"]) if bd.has("hall") else 1))
			n.set_meta("wd", wd)
		"escuela":
			n.add_child(HoodArt.merged("escuela", wd, int(bd["school"]["level"]) if bd.has("school") else 1))
			n.set_meta("wd", wd)
		"bomberos":
			n.add_child(HoodArt.merged("bomberos", wd, int(bd["fire"]["level"]) if bd.has("fire") else 1))
			n.set_meta("wd", wd)
		"solar":
			n.add_child(HoodArt.merged("solar", wd - Vector2(0.6, 1.4), 1))
			n.set_meta("wd", wd)
		"logistica":
			SiteArt.logistics(n, wd)
		_:
			if Catalog.is_factory(id):
				_draw_factory(n, bd, wd)
				FaceFix.fix(n)
				return n
			var s: Array = Catalog.item(id)["size"]
			var bw: float = float(maxi(int(s[0]), int(s[1]))) * cell_size()
			var bdp: float = float(mini(int(s[0]), int(s[1]))) * cell_size()
			Build.slab(n, Vector3(wd.x - 0.3, 0.08, wd.y - 0.3), Vector3.ZERO, Color("cfd4dd"))
			var b: Node3D = Build.building(n, id, bw, bdp, 3)
			b.scale = Vector3.ONE * minf(1.35, minf((wd.x - 1.0) / bw, (wd.y - 1.0) / bdp))
			b.position = Vector3(0, 0.08, -0.4)
			n.set_meta("body", b)
			n.set_meta("wd", wd)
	FaceFix.fix(n)
	return n


## Fábrica en su parcela grande: edificio que crece con el nivel, patio con sus instalaciones
## (columna derecha), contenedor de residuos y entrada de camiones.
func _draw_factory(n: Node3D, bd: Dictionary, wd: Vector2) -> void:
	var id: String = str(bd["kind"])
	var f: Dictionary = bd.get("factory", {})
	var lv: int = int(f.get("level", 1))
	var acc: Color = Build._theme(id)["acc"]
	Build.slab(n, Vector3(wd.x - 0.3, 0.08, wd.y - 0.3), Vector3.ZERO, Color("bfae86") if lv <= 2 else Color("a9b1c1"))
	Build.slab(n, Vector3(11.0, 0.03, 1.7), Vector3(-2.0, 0.08, wd.y / 2.0 - 1.1), Color("8d95a6"))
	var body := Node3D.new()
	n.add_child(body)
	FactoryLevels.model(body, id, 8.0, 6.0, lv)
	body.scale = Vector3.ONE * (1.05 if lv <= 2 else (1.15 if lv <= 5 else 1.2))
	body.position = Vector3(-1.7, 0.08, -1.2)
	n.set_meta("body", body)
	n.set_meta("wd", wd)
	n.add_child(MapScenery.hedge(int(wd.x / cell_size()), wd.y))
	var list: Array = Perks.annexes(id)
	for i: int in list.size():
		var slot := Node3D.new()
		n.add_child(slot)
		slot.position = Vector3(6.1, 0.08, -4.3 + i * 2.75)
		var al: int = int((f.get("annex", {}) as Dictionary).get(str(list[i]["id"]), 0))
		if al > 0:
			FactoryLevels.annex(slot, str(list[i]["look"]), al, acc)
		else:
			FactoryLevels.empty_slot(slot)
	for i: int in parked_cars(f):
		SiteArt._car(n, Vector3(1.75 + i * 0.95, 0.08, 3.25), PI / 2.0, [Color("2f74d8"), Color("e8494f"), Color("d9a21f")][i])
	if not f.is_empty():
		for i: int in 4:
			Build.slab(n, Vector3(0.06, 0.02, 1.6), Vector3(1.28 + i * 0.95, 0.09, 3.25), Color.WHITE)
		var skip := Node3D.new()
		n.add_child(skip)
		skip.position = Vector3(-6.6, 0.08, wd.y / 2.0 - 1.2)
		FactoryLevels.waste_skip(skip, Color(str(Recycle.waste_def(Recycle.waste_id(id))["color"])))


## Coches aparcados: uno por trabajador contratado, hasta los que caben.
static func parked_cars(f: Dictionary) -> int:
	var n: int = 0
	for s: String in f.get("sections", {}):
		for p: Dictionary in f["sections"][s]:
			n += 0 if (p["worker"] as Dictionary).is_empty() else 1
	return mini(n, 2 if int(f.get("level", 1)) >= 9 else 3)


var boat_node: Node3D


## Rotación de un modelo para que su -z mire hacia `side` (lado de la cuadrícula).
## Lo que se hunde cada barco en el agua.
const SINK: Dictionary = {"boat_small": 0.18, "ferry": 0.32, "ferry_big": 0.42}


static func face(side: Vector2i) -> float:
	return atan2(-float(side.x), -float(side.y))


func _draw_boat(b: Dictionary, n: Node3D) -> void:
	var p: Dictionary = b["port"]
	var bd: Dictionary = Harbor.boat(b)
	if bd.is_empty() or not str(p["state"]) in ["esperando", "amarrado"]:
		return
	var quay: Vector2i = b["quay"]
	var dirw := Vector3(quay.x, 0, quay.y)
	var depth: float = float(company.brect(b).size.y) * cell_size()
	var off: float = depth / 2.0 + (2.4 if str(p["state"]) == "amarrado" else 7.0)
	var sink: float = SINK.get(str(bd["model"]), 0.2)
	boat_node = Kit.m3(str(bd["model"]), buildings_node, n.position + dirw * off + Vector3(0, WATER_Y - sink, 0), 1.0, face(quay) + PI / 2.0)
	boat_node.set_meta("y", WATER_Y - sink)
