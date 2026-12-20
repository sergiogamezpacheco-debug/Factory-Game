class_name MapScreen
extends Screen
## Mapa abierto: cámara libre (arrastrar y pellizcar), catálogo y colocación de edificios.

const STATUS_TEXT: Dictionary = {
	"ok": "Se puede colocar aquí: tiene acceso por carretera",
	"ok_camino": "Se construirá la carretera hasta la principal",
	"dinero_camino": "Sin monedas para la carretera: se construirá sin acceso",
	"sin_carretera": "Sin camino posible a la carretera: los camiones no llegarán",
	"ocupado": "Ocupado",
	"fuera": "Fuera de tu terreno",
	"nivel": "Necesitas más nivel",
	"dinero": "No tienes monedas suficientes",
	"limite": "Has llegado al máximo de fábricas de tu nivel",
	"agua": "No se puede construir en el agua",
	"orilla": "El puerto tiene que tocar el agua con un lado largo (usa GIRAR)",
	"un_puerto": "Solo puedes tener un puerto",
}

var open_catalog_on_start: bool = false
var world: Node3D
var buildings_node: Node3D
var rig: OrthoRig
var cam_target: Vector3:
	get:
		return rig.target
	set(v):
		rig.target = v
var zoom: float:
	get:
		return rig.zoom
	set(v):
		rig.zoom = v
# Colocación
var placing: String = ""
var ghost: Node3D
var ghost_plate: MeshInstance3D
var ghost_path: Node3D
var ghost_cell := Vector2i.ZERO
var ghost_rot: int = 0
var _drag_ghost: bool = false
var place_bar: Control
var status_l: Label
var confirm_b: Button
var catalog_b: Button
var hint: Control
var _setup_supplier: String = ""
var waves: Array[Node3D] = []
var life: MapLife
var _trees: Array[Transform3D] = []
var _bushes: Array[Transform3D] = []
var sailboat: Node3D
var _t: float = 0.0


func title() -> String:
	return "POLÍGONO"


func cell_size() -> float:
	return float(Catalog.data()["map"]["cell"])


func half() -> float:
	return company.map_size() * cell_size() / 2.0


func cell_to_world(c: Vector2) -> Vector3:
	return Vector3(c.x * cell_size() - half(), 0, c.y * cell_size() - half())


func world_to_cell(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x + half()) / cell_size()), floori((p.z + half()) / cell_size()))


func rect_center(r: Rect2i) -> Vector3:
	return cell_to_world(Vector2(r.position) + Vector2(r.size) / 2.0)


func build() -> void:
	Kit.world(self, Color("a8dcff"), Color("e3ecff"), Vector3(-55, -50, 0))
	world = Node3D.new()
	add_child(world)
	var m: float = company.map_size() * cell_size()
	var o: Rect2i = company.base_open_rect()
	_terrain()
	_water(m)
	var occ0: Dictionary = company.occupied()
	for z: Dictionary in Catalog.data()["map"]["locked"]:
		var r: Array = z["rect"]
		var rect := Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3]))
		var c: Vector3 = rect_center(rect)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(r[0]) * 100 + int(r[1])
		for i: int in int(rect.get_area() / 14.0):
			var cc := Vector2(rect.position) + Vector2(rng.randf() * rect.size.x, rng.randf() * rect.size.y)
			if rect.grow(-1).has_point(Vector2i(cc)) and absi(int(cc.y) - company.road_row()) > 1 and not _near_wet(Vector2i(cc)) and not _in_props(Vector2i(cc)) and not occ0.has(Vector2i(cc)):
				var sc: float = rng.randf_range(1.0, 1.6)
				(_trees if rng.randf() < 0.7 else _bushes).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), cell_to_world(cc)))
	life = MapLife.new()
	world.add_child(life)
	life.setup(self)
	_outer_trees()
	_multi("tree", _trees)
	_multi("bush", _bushes)
	# Valla de la zona abierta
	var a: Vector3 = cell_to_world(Vector2(o.position))
	var b: Vector3 = cell_to_world(Vector2(o.end))
	for x: float in range(int(a.x), int(b.x) + 1, 2):
		for zz: float in [a.z, b.z]:
			if not _wet(world_to_cell(Vector3(x, 0, zz)) - Vector2i(0, 1 if zz == b.z else 0)) and not _wet(world_to_cell(Vector3(x, 0, zz)) - Vector2i(0, 0 if zz == b.z else 1)):
				Build.slab(world, Vector3(0.12, 0.7, 0.12), Vector3(x, 0, zz), Color("f6ead2"))
	for zz: float in range(int(a.z), int(b.z) + 1, 2):
		for x: float in [a.x, b.x]:
			if not _wet(world_to_cell(Vector3(x, 0, zz)) - Vector2i(1 if x == b.x else 0, 0)) and not _wet(world_to_cell(Vector3(x, 0, zz)) - Vector2i(0 if x == b.x else 1, 0)):
				Build.slab(world, Vector3(0.12, 0.7, 0.12), Vector3(x, 0, zz), Color("f6ead2"))
	# Carretera principal
	var row: int = company.road_row()
	var ext: float = m + MARGIN * 2.0 * cell_size()
	Build.slab(world, Vector3(ext, 0.06, cell_size()), cell_to_world(Vector2(company.map_size() / 2.0, row + 0.5)) + Vector3(0, -0.02, 0), Color("6b7186"))
	for x: int in range(-int(ext / 2.0), int(ext / 2.0), 4):
		Build.slab(world, Vector3(1.6, 0.03, 0.18), Vector3(x, 0.04, cell_to_world(Vector2(0, row + 0.5)).z), Color("ffffff"))
	Kit.m3("truck", world, cell_to_world(Vector2(8, row + 0.3)), 0.42, 0.0)
	buildings_node = Node3D.new()
	world.add_child(buildings_node)
	rig = OrthoRig.new(self, rect_center(Rect2i(o.position.x, row - 6, o.size.x, 10)), 34.0)
	cam = rig.cam
	rig.zmin = 16.0
	rig.zmax = 64.0
	rig.bounds = Rect2(-half(), -half(), half() * 2.0, half() * 2.0)
	rig.on_tap = _tap
	rig.press_hook = func(p: Vector2) -> bool:
		_drag_ghost = placing != "" and ghost != null and p.distance_to(sp(ghost.position + Vector3(0, 1, 0))) < 120.0
		return _drag_ghost
	rig.drag_hook = func(p: Vector2) -> void: _move_ghost(world_to_cell(ground_point(p)) - _ghost_half())
	rig.apply()
	top_bar()
	var t: float = company.now()
	var chip := Kit.panel(Color("d9480f"), 16, 3, 6)
	chip.add_child(Kit.text("%s · Alim. ×%.1f · Golos. ×%.1f · Jugu. ×%.1f" % [Seasons.name_at(t), Seasons.multiplier("food", t), Seasons.multiplier("candy", t), Seasons.multiplier("toys", t)], 18, Kit.WHITE, 5))
	Kit.place(ui, chip, Vector2(14, 120))
	catalog_b = Kit.button("CATÁLOGO", Kit.ORANGE, 30, 260, 88)
	catalog_b.name = "Catalog"
	catalog_b.pressed.connect(open_catalog)
	Kit.place(ui, catalog_b, Vector2(440, screen_h() - 220))
	_build_place_bar()
	nav(0)
	if open_catalog_on_start:
		open_catalog.call_deferred()


var _signature: String = "-"


func refresh() -> void:
	super.refresh()
	if buildings_node == null:
		return
	var sig: String = ""
	for bd: Dictionary in company.buildings:
		sig += "%d:%s:%d;" % [int(bd["uid"]), str(bd["cell"]), int(bd["rot"])]
	sig += str(company.has_factory()) + placing
	if not company.port().is_empty():
		sig += str(company.port()["port"]["state"]) + str(company.port()["port"]["boat"])
	if sig == _signature:
		return
	_signature = sig
	for c: Node in buildings_node.get_children():
		buildings_node.remove_child(c)
		c.queue_free()
	var roads: Dictionary = company.connected_roads()
	boat_node = null
	for bd: Dictionary in company.buildings:
		var id: String = str(bd["kind"])
		var r: Rect2i = company.footprint(id, bd["cell"], int(bd["rot"]))
		var s: Array = Catalog.item(id)["size"]
		var model_id: String = "puente" if id == "carretera" and company.is_water(bd["cell"]) else id
		var n: Node3D = Build.building(buildings_node, model_id, float(s[0]) * cell_size(), float(s[1]) * cell_size(), int(bd["factory"]["level"]) if bd.has("factory") else 3)
		n.position = rect_center(r)
		n.rotation.y = -int(bd["rot"]) * PI / 2.0
		if bd.has("quay"):
			n.rotation.y = face(bd["quay"])
			_draw_boat(bd, n)
		if life != null:
			life.decorate(bd, n)
		if bd.has("factory") and not company.touches_road(r, roads):
			var warn := Kit.label3(n, "¡Sin carretera!", Vector3(0, 4.5, 0), 90, Color("ff6b6b"))
			warn.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	if hint != null:
		hint.queue_free()
		hint = null
	if not company.has_factory() and placing == "":
		hint = Kit.panel(Kit.WHITE, 20, 5, 12)
		var t := Kit.text("Tu terreno está vacío. Abre el CATÁLOGO y coloca tu primera fábrica junto a la carretera.", 22, Kit.NAVY)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(600, 0)
		hint.add_child(t)
		Kit.place(ui, hint, Vector2(40, 172))


const WATER_Y: float = -0.42
## Casillas que se dibujan más allá del borde del mapa (la cámara no llega a verlas acabar).
const MARGIN: int = 60


## 0 campo, 1 terreno del polígono, 2 canal, 3 mar.
func _cell_kind(c: Vector2i, o: Rect2i) -> int:
	if _wet(c):
		return 3 if _is_sea(c) else 2
	return 1 if o.has_point(c) else 0


## Agua fuera del mapa: continúa la del borde (el canal y el mar siguen más allá).
func _wet(c: Vector2i) -> bool:
	var n: int = company.map_size()
	return company.is_water(Vector2i(clampi(c.x, 0, n - 1), clampi(c.y, 0, n - 1)))


func _is_sea(c: Vector2i) -> bool:
	var n: int = company.map_size()
	return company.is_sea(Vector2i(clampi(c.x, 0, n - 1), clampi(c.y, 0, n - 1)))


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, normal: Vector3) -> void:
	st.set_color(col)
	st.set_normal(normal)
	for v: Vector3 in [a, b, c, a, c, d]:
		st.add_vertex(v)


func _top(st: SurfaceTool, c: Vector2i, y: float, col: Color) -> void:
	var p: Vector3 = cell_to_world(Vector2(c))
	var s: float = cell_size()
	_quad(st, p + Vector3(0, y, 0), p + Vector3(s, y, 0), p + Vector3(s, y, s), p + Vector3(0, y, s), col, Vector3.UP)


func _mesh(st: SurfaceTool, water: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.3 if water else 0.95
	if water:
		m.metallic_specular = 0.7
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	world.add_child(mi)
	return mi


## Terreno como canal industrial: el agua va por debajo del suelo, entre muros de hormigón
## con bordillo amarillo, bolardos y farolas; el mar, con escollera de rocas.
func _terrain() -> void:
	var n: int = company.map_size()
	var mg: int = MARGIN
	var o: Rect2i = company.base_open_rect()
	var s: float = cell_size()
	var land := SurfaceTool.new()
	land.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wat := SurfaceTool.new()
	wat.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rocks: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var edge_i: int = 0
	for y: int in range(-mg, n + mg):
		# Suelo y agua por tramos del mismo tipo (pocas caras aunque el mapa se dibuje muy lejos)
		var x0: int = -mg
		while x0 < n + mg:
			var c0 := Vector2i(x0, y)
			var kind: int = _cell_kind(c0, o)
			var x1: int = x0 + 1
			while x1 < n + mg and _cell_kind(Vector2i(x1, y), o) == kind:
				x1 += 1
			var a: Vector3 = cell_to_world(Vector2(x0, y))
			var b: Vector3 = cell_to_world(Vector2(x1, y + 1))
			var col: Color = [Color("3f7f35"), Color("8fd46f"), Color("1f6f8b"), Color("1b62c4")][kind]
			var yy: float = 0.0 if kind < 2 else WATER_Y
			_quad(wat if kind >= 2 else land, Vector3(a.x, yy, a.z), Vector3(b.x, yy, a.z), Vector3(b.x, yy, b.z), Vector3(a.x, yy, b.z), col, Vector3.UP)
			x0 = x1
		for x: int in range(-mg, n + mg):
			var c := Vector2i(x, y)
			if not _wet(c):
				if o.has_point(c):
					var p: Vector3 = cell_to_world(Vector2(c))
					_quad(land, p + Vector3(0, 0.006, 0), p + Vector3(0.05, 0.006, 0), p + Vector3(0.05, 0.006, s), p + Vector3(0, 0.006, s), Color("a3dd85"), Vector3.UP)
					_quad(land, p + Vector3(0, 0.006, 0), p + Vector3(s, 0.006, 0), p + Vector3(s, 0.006, 0.05), p + Vector3(0, 0.006, 0.05), Color("a3dd85"), Vector3.UP)
				continue
			var sea_cell: bool = _is_sea(c)
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if _wet(c + d):
					continue
				# Frente al terreno del polígono el mar tiene muelle de hormigón (el puerto va en primera línea)
				var sea: bool = sea_cell and not o.has_point(c + d)
				# Borde entre el agua (c) y la tierra (c + d)
				var p0: Vector3 = cell_to_world(Vector2(c) + Vector2(0.5, 0.5) + Vector2(d) * 0.5)
				var t := Vector3(-d.y, 0, d.x) * (s / 2.0)
				var out := Vector3(d.x, 0, d.y)
				_quad(land, p0 - t + Vector3(0, WATER_Y - 0.05, 0), p0 + t + Vector3(0, WATER_Y - 0.05, 0), p0 + t, p0 - t, Color("7d838c") if sea else Color("6f7889"), -out)
				var near: bool = x >= -12 and y >= -12 and x < n + 12 and y < n + 12
				if sea:
					if near:
						for k: int in 3:
							var pos: Vector3 = p0 + t * rng.randf_range(-0.9, 0.9) - out * rng.randf_range(0.15, 0.6) + Vector3(0, WATER_Y + 0.05, 0)
							var sc: float = rng.randf_range(0.45, 0.8)
							rocks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * 0.75, sc)), pos))
					continue
				# Muelle de hormigón: bordillo, línea amarilla, bolardos y farolas
				_quad(land, p0 - t + Vector3(0, 0.012, 0), p0 + t + Vector3(0, 0.012, 0), p0 + t + out * 0.45 + Vector3(0, 0.012, 0), p0 - t + out * 0.45 + Vector3(0, 0.012, 0), Color("c3c9d3"), Vector3.UP)
				_quad(land, p0 - t + Vector3(0, 0.016, 0), p0 + t + Vector3(0, 0.016, 0), p0 + t + out * 0.12 + Vector3(0, 0.016, 0), p0 - t + out * 0.12 + Vector3(0, 0.016, 0), Color("ffc928"), Vector3.UP)
				if near:
					edge_i += 1
					if edge_i % 2 == 0:
						Kit.m3("bollard", world, p0 + out * 0.25, 1.0)
					if edge_i % 5 == 0:
						var lp: Vector3 = p0 + out * 0.6 + t * 0.6
						Build.cyl(world, 0.05, 2.2, lp, Color("4b5468"), -1.0, 6)
						Kit.box3(world, Vector3(0.26, 0.1, 0.22), lp + Vector3(0, 2.2, 0) - out * 0.15, Color("fff3a0"), true)
						var halo := Kit.box3(world, Vector3(0.9, 0.04, 0.9), lp + Vector3(0, 0.03, 0) - out * 0.15, Color(1.0, 0.92, 0.5, 0.45), true)
						halo.add_to_group("night_light")
						halo.visible = false
	_mesh(land, false)
	_mesh(wat, true).name = "Water"
	_rocks(rocks)


func _rocks(rocks: Array[Transform3D]) -> void:
	if rocks.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 0.8
	sm.radial_segments = 6
	sm.rings = 3
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color("8e959f")
	rm.roughness = 1.0
	sm.material = rm
	mm.mesh = sm
	mm.instance_count = rocks.size()
	for i: int in rocks.size():
		mm.set_instance_transform(i, rocks[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	world.add_child(mmi)


## Ondas, esclusa, barcaza amarrada, faro de la escollera, boyas y velero.
func _water(m: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var cells: Array = company.water().keys()
	for i: int in 60:
		var c: Vector2i = cells[rng.randi_range(0, cells.size() - 1)]
		var wv := Kit.box3(world, Vector3(rng.randf_range(0.5, 1.2), 0.02, 0.08), cell_to_world(Vector2(c) + Vector2(rng.randf(), rng.randf())) + Vector3(0, WATER_Y + 0.02, 0), Color(0.75, 0.9, 1.0, 0.7), true)
		wv.set_meta("base", wv.position)
		wv.set_meta("ph", rng.randf() * TAU)
		waves.append(wv)
	# Esclusa en el canal (norte): dos pares de compuertas y caseta
	var cx: float = 35.0
	for gy: float in [6.0, 9.0]:
		for sx: float in [-1.0, 1.0]:
			var g := Kit.box3(world, Vector3(2.15, 0.7, 0.22), cell_to_world(Vector2(cx + sx * 0.48, gy)) + Vector3(0, WATER_Y + 0.3, 0), Color("6b4a2b"))
			g.rotation.y = sx * 0.22
			Kit.box3(world, Vector3(2.15, 0.06, 0.3), cell_to_world(Vector2(cx + sx * 0.48, gy)) + Vector3(0, WATER_Y + 0.68, 0), Color("ffc928"))
	var hut: Vector3 = cell_to_world(Vector2(36.7, 7.5))
	Build.slab(world, Vector3(1.4, 1.2, 1.3), hut, Color("f6ead2"))
	Build.slab(world, Vector3(1.6, 0.16, 1.5), hut + Vector3(0, 1.2, 0), Color("e8494f"))
	Kit.m3("boat_small", world, cell_to_world(Vector2(cx - 0.25, 2.5)) + Vector3(0, WATER_Y - 0.2, 0), 1.0, 0.0)
	# Puente de la carretera principal sobre el canal
	var row: int = company.road_row()
	for x: int in [34, 35]:
		var bp: Vector3 = cell_to_world(Vector2(x + 0.5, row + 0.5))
		for sz: float in [-0.95, 0.95]:
			Kit.box3(world, Vector3(cell_size(), 0.3, 0.1), bp + Vector3(0, 0.2, sz), Color("e8494f"))
	Build.slab(world, Vector3(0.6, 0.5, cell_size() * 0.8), cell_to_world(Vector2(35.0, row + 0.5)) + Vector3(0, WATER_Y - 0.05, 0), Color("5d6679"))
	# Escollera con faro junto a la desembocadura del canal
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 12
	var jetty: Array[Transform3D] = []
	for i: int in 30:
		var pos: Vector3 = cell_to_world(Vector2(37.0 + rng2.randf_range(-0.45, 0.45), 34.0 + rng2.randf() * 3.4)) + Vector3(0, WATER_Y + 0.1, 0)
		var sc: float = rng2.randf_range(0.6, 1.0)
		jetty.append(Transform3D(Basis(Vector3.UP, rng2.randf() * TAU).scaled(Vector3(sc, sc * 0.8, sc)), pos))
	_rocks(jetty)
	Kit.m3("lighthouse", world, cell_to_world(Vector2(37.0, 37.5)) + Vector3(0, WATER_Y + 0.3, 0), 1.0)
	for c: Vector2 in [Vector2(30.0, 37.5), Vector2(18.0, 38.5), Vector2(42.0, 31.0)]:
		Kit.m3("buoy", world, cell_to_world(c) + Vector3(0, WATER_Y, 0), 0.9)
	sailboat = Kit.m3("sailboat", world, cell_to_world(Vector2(24, 41)) + Vector3(0, WATER_Y, 0), 1.6)


## Bosque fuera del mapa para que el borde no se vea vacío.
func _outer_trees() -> void:
	var n: int = company.map_size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var row: int = company.road_row()
	for i: int in 420:
		var c := Vector2(rng.randf_range(-26.0, n + 26.0), rng.randf_range(-26.0, n + 26.0))
		if c.x >= 0.0 and c.y >= 0.0 and c.x < n and c.y < n:
			continue
		var ci := Vector2i(floori(c.x), floori(c.y))
		if _near_wet(ci) or absi(ci.y - row) <= 1:
			continue
		var sc: float = rng.randf_range(1.1, 1.8)
		(_trees if rng.randf() < 0.75 else _bushes).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), cell_to_world(c)))


## Muchas copias de un modelo en una sola llamada de dibujo por malla.
func _multi(model: String, xf: Array[Transform3D]) -> void:
	if xf.is_empty():
		return
	var inst: Node3D = Kit.m3(model, self, Vector3.ZERO)
	for mi: Node in inst.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		var local: Transform3D = inst.global_transform.affine_inverse() * m3.global_transform
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m3.mesh
		mm.instance_count = xf.size()
		for i: int in xf.size():
			mm.set_instance_transform(i, xf[i] * local)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		if m3.material_override != null:
			mmi.material_override = m3.material_override
		world.add_child(mmi)
	inst.queue_free()


func _in_props(c: Vector2i) -> bool:
	for r: Rect2i in MapLife.prop_rects():
		if r.grow(1).has_point(c):
			return true
	return false


func _near_wet(c: Vector2i) -> bool:
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if _wet(c + Vector2i(dx, dy)):
				return true
	return false


func _near_water(c: Vector2i) -> bool:
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if company.is_water(c + Vector2i(dx, dy)):
				return true
	return false


func _process(delta: float) -> void:
	_t += delta
	for wv: Node3D in waves:
		var ph: float = float(wv.get_meta("ph"))
		wv.position = (wv.get_meta("base") as Vector3) + Vector3(sin(_t * 0.8 + ph) * 0.4, 0, 0)
		wv.scale.x = 0.6 + 0.4 * absf(sin(_t * 0.6 + ph))
	if sailboat != null:
		var a: float = _t * 0.05
		sailboat.position = cell_to_world(Vector2(24.0 + sin(a) * 12.0, 41.5 + cos(a) * 3.0)) + Vector3(0, WATER_Y, 0)
		sailboat.rotation.y = -a + PI / 2.0
	if boat_node != null:
		boat_node.position.y = float(boat_node.get_meta("y", 0.0)) + sin(_t * 1.5) * 0.06


var boat_node: Node3D


## Rotación de un modelo para que su -z mire hacia `side` (lado de la cuadrícula).
static func face(side: Vector2i) -> float:
	return atan2(-float(side.x), -float(side.y))


func _draw_boat(b: Dictionary, n: Node3D) -> void:
	var p: Dictionary = b["port"]
	var bd: Dictionary = Harbor.boat(b)
	if bd.is_empty() or not str(p["state"]) in ["esperando", "amarrado"]:
		return
	var quay: Vector2i = b["quay"]
	var dirw := Vector3(quay.x, 0, quay.y)
	var depth: float = 3.0 * cell_size()
	var off: float = depth / 2.0 + (1.6 if str(p["state"]) == "amarrado" else 5.0)
	var sink: float = {"boat_small": 0.18, "ferry": 0.32, "ferry_big": 0.42}.get(str(bd["model"]), 0.2)
	boat_node = Kit.m3(str(bd["model"]), buildings_node, n.position + dirw * off + Vector3(0, WATER_Y - sink, 0), 1.0, face(quay) + PI / 2.0)
	boat_node.set_meta("y", WATER_Y - sink)


# ---------------------------------------------------------------- cámara
func _update_camera() -> void:
	rig.apply()


func ground_point(p: Vector2) -> Vector3:
	return rig.ground(p)


func _unhandled_input(e: InputEvent) -> void:
	rig.input(e)


func _tap(p: Vector2) -> void:
	var cell: Vector2i = world_to_cell(ground_point(p))
	if placing != "":
		if placing == "carretera" and ghost != null and cell == ghost_cell:
			_confirm()
		else:
			_move_ghost(cell - _ghost_half())
		return
	if life != null:
		var hit: Dictionary = life.icon_hit(p, rig.cam)
		if not hit.is_empty():
			Sfx.play("tap")
			app.show_factory(int(hit["uid"]), str(hit["panel"]))
			return
	var occ: Dictionary = company.occupied()
	if occ.has(cell) and int(occ[cell]) > 0:
		_open_building(company.factory_by_uid(int(occ[cell])))


# ---------------------------------------------------------------- catálogo
func open_catalog(tab: String = "fabricas") -> void:
	if placing != "":
		_cancel()
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Catálogo")
	var tabs := Kit.hbox(8)
	for tdef: Array in [["fabricas", "Fábricas"], ["infra", "Infraestructura"], ["deco", "Decoración"]]:
		var tb := Kit.button(tdef[1], Kit.BLUE if tdef[0] == tab else Color("8d98b8"), 20, 190, 56)
		tb.name = "Tab_" + str(tdef[0])
		var tid: String = tdef[0]
		tb.pressed.connect(func() -> void: open_catalog(tid))
		tabs.add_child(tb)
	col.add_child(tabs)
	col.add_child(Kit.text("Fábricas: %d de %d permitidas en tu nivel" % [company.factories().size(), company.max_factories()], 18, Color("5a648c")))
	var list := Kit.vbox(10)
	var items: Array = []
	if tab == "fabricas":
		items = Catalog.data()["factory_types"]
	else:
		for it: Dictionary in Catalog.data()["infra"]:
			if str(it["cat"]) == tab:
				items.append(it)
	for it: Dictionary in items:
		list.add_child(_catalog_card(it))
	col.add_child(Kit.scroll(list, minf(820.0, screen_h() - 420.0)))
	var r := Kit.hbox(0)
	r.add_child(_close_button())
	col.add_child(r)


func _catalog_card(it: Dictionary) -> Control:
	var id: String = str(it["id"])
	var ok_level: bool = company.unlocked(id)
	var p := Kit.panel(Kit.WHITE if ok_level else Color("e3e7f0"), 18, 4, 12)
	var outer := Kit.hbox(10)
	outer.alignment = BoxContainer.ALIGNMENT_BEGIN
	var s: Array = it["size"]
	var pic := picture(id, 150)
	if not ok_level:
		pic.modulate = Color(0.55, 0.55, 0.6)
	outer.add_child(pic)
	var col := Kit.vbox(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.add_child(col)
	var head := Kit.hbox(10)
	var name_l := Kit.text(str(it["name"]), 26, Kit.NAVY)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(name_l)
	head.add_child(Kit.text("%d×%d" % [int(s[0]), int(s[1])], 18, Color("5a648c")))
	col.add_child(head)
	var d := Kit.text(str(it.get("desc", "")), 18, Color("5a648c"))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(400, 0)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(d)
	if it.has("attrs"):
		var attrs: Dictionary = it["attrs"]
		for k: String in attrs:
			col.add_child(Kit.attr(k, float(attrs[k]), {"Rotación": Kit.BLUE, "Velocidad": Kit.GREEN, "Demanda": Color("ffbe1f"), "Margen": Kit.RED}[k], "", 110, 200, 0))
		var group: String = str(it["season"])
		col.add_child(Kit.text("Temporada actual: %s · demanda ×%.1f" % [Seasons.name_at(company.now()), Seasons.multiplier(group, company.now())], 18, Color("d9480f")))
	var row := Kit.hbox(10)
	if Catalog.is_factory(id) and not Catalog.playable(id):
		row.add_child(Kit.icon("lock", 34))
		row.add_child(Kit.text("Próximamente" if company.unlock_all else "Nivel %d · próximamente" % int(it["level"]), 22, Kit.NAVY))
	elif ok_level:
		var b := Kit.button("COLOCAR · %s" % fmt(int(it["cost"])), Kit.GREEN, 22, 280, 64)
		b.name = "Place_" + id
		b.disabled = company.coins < int(it["cost"]) or (Catalog.is_factory(id) and company.factories().size() >= company.max_factories())
		b.pressed.connect(func() -> void: start_placing(id))
		row.add_child(b)
	else:
		row.add_child(Kit.icon("lock", 34))
		row.add_child(Kit.text("Nivel %d" % int(it["level"]), 22, Kit.NAVY))
	col.add_child(row)
	p.add_child(outer)
	return p


## Dibujo del edificio (el mismo que se ve en el mapa).
func picture(id: String, px: float) -> TextureRect:
	var tex: Texture2D = Kit.icon_texture("b_" + id)
	if tex != null:
		return Kit._icon_rect(px, tex)
	var c: float = cell_size()
	return Kit.thumb_build(func(root: Node3D) -> void: Build.picture_scene(root, id, c), px, -0.7, 34.0)


# ---------------------------------------------------------------- colocación
func _build_place_bar() -> void:
	place_bar = Kit.vbox(8)
	var st := Kit.panel(Kit.WHITE, 16, 4, 8)
	status_l = Kit.text("", 22, Kit.NAVY)
	status_l.custom_minimum_size = Vector2(640, 0)
	status_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	st.add_child(status_l)
	place_bar.add_child(st)
	var row := Kit.hbox(14)
	var rot := Kit.button("GIRAR", Kit.BLUE, 24, 180, 80)
	rot.name = "Rotate"
	rot.pressed.connect(func() -> void:
		ghost_rot = (ghost_rot + 1) % 4
		Sfx.play("rotate")
		_rebuild_ghost())
	row.add_child(rot)
	confirm_b = Kit.button("✔ CONSTRUIR", Kit.GREEN, 24, 240, 80)
	confirm_b.name = "Confirm"
	confirm_b.pressed.connect(_confirm)
	row.add_child(confirm_b)
	var cancel := Kit.button("✖", Kit.RED, 30, 100, 80)
	cancel.name = "Cancel"
	cancel.pressed.connect(_cancel)
	row.add_child(cancel)
	place_bar.add_child(row)
	Kit.place(ui, place_bar, Vector2(40, screen_h() - 320))
	place_bar.visible = false


func start_placing(id: String) -> void:
	Kit.close_modals(ui)
	placing = id
	ghost_rot = 0
	var c: Vector2i = world_to_cell(cam_target)
	ghost_cell = c - _ghost_half()
	# Empieza en el sitio libre más cercano al centro de la pantalla
	if not company.placement(id, ghost_cell, 0).begins_with("ok"):
		var best: Vector2i = ghost_cell
		var bd: int = 1 << 30
		for y: int in range(ghost_cell.y - 8, ghost_cell.y + 9):
			for x: int in range(ghost_cell.x - 8, ghost_cell.x + 9):
				var d: int = (x - ghost_cell.x) * (x - ghost_cell.x) + (y - ghost_cell.y) * (y - ghost_cell.y)
				if d < bd and company.placement(id, Vector2i(x, y), 0).begins_with("ok"):
					bd = d
					best = Vector2i(x, y)
		ghost_cell = best
	_rebuild_ghost()
	place_bar.visible = true
	catalog_b.visible = false
	if hint != null:
		hint.visible = false
	confirm_b.text = "✔ COLOCAR" if id == "carretera" else "✔ CONSTRUIR"


func _ghost_half() -> Vector2i:
	if placing == "":
		return Vector2i.ZERO
	var r: Rect2i = company.footprint(placing, Vector2i.ZERO, ghost_rot)
	return r.size / 2


func _rebuild_ghost() -> void:
	if ghost != null:
		ghost.queue_free()
	var s: Array = Catalog.item(placing)["size"]
	ghost = Build.building(world, placing, float(s[0]) * cell_size(), float(s[1]) * cell_size())
	ghost.rotation.y = -ghost_rot * PI / 2.0
	ghost_plate = Kit.box3(ghost, Vector3(float(s[0]) * cell_size(), 0.1, float(s[1]) * cell_size()), Vector3(0, 0.08, 0), Color.WHITE, true)
	_move_ghost(ghost_cell)


func _move_ghost(cell: Vector2i) -> void:
	ghost_cell = cell
	var r: Rect2i = company.footprint(placing, cell, ghost_rot)
	ghost.position = rect_center(r)
	var info: Dictionary = company.placement_info(placing, cell, ghost_rot)
	var st: String = str(info["status"])
	if placing == "puerto":
		ghost.rotation.y = face(info["quay"]) if info.has("quay") else -ghost_rot * PI / 2.0
	var col: Color = Color(0.2, 1.0, 0.3, 0.5) if st in ["ok", "ok_camino"] else (Color(1.0, 0.85, 0.1, 0.55) if Company.can_place(st) else Color(1.0, 0.2, 0.2, 0.55))
	Build.tint(ghost, col)
	_show_path(info["path"] if st == "ok_camino" else [])
	var extra: String = ""
	if st == "ok_camino":
		extra = " (%d tramos)" % (info["path"] as Array).size()
	status_l.text = "%s%s · %s monedas" % [STATUS_TEXT.get(st, st), extra, fmt(int(info["cost"]))]
	confirm_b.disabled = not Company.can_place(st)


## Vista previa del tramo de carretera que se construirá con el edificio.
func _show_path(path: Array) -> void:
	if ghost_path != null:
		ghost_path.queue_free()
		ghost_path = null
	if path.is_empty():
		return
	ghost_path = Node3D.new()
	world.add_child(ghost_path)
	for c: Vector2i in path:
		var tile := Kit.box3(ghost_path, Vector3(cell_size() * 0.96, 0.08, cell_size() * 0.96), cell_to_world(Vector2(c) + Vector2(0.5, 0.5)) + Vector3(0, 0.05, 0), Color(0.35, 0.37, 0.45, 0.75), true)
		tile.name = "PathTile"
		var line := Kit.box3(ghost_path, Vector3(0.5, 0.02, 0.12), cell_to_world(Vector2(c) + Vector2(0.5, 0.5)) + Vector3(0, 0.1, 0), Color(1, 1, 1, 0.8), true)
		line.name = "PathLine"


func _cancel() -> void:
	placing = ""
	_show_path([])
	if ghost != null:
		ghost.queue_free()
		ghost = null
	place_bar.visible = false
	catalog_b.visible = true
	refresh()


func _confirm() -> void:
	if placing == "":
		return
	var st: String = company.placement(placing, ghost_cell, ghost_rot)
	if not Company.can_place(st):
		toast(STATUS_TEXT.get(st, st))
		return
	if Catalog.is_factory(placing):
		_pick_supplier()
		return
	company.place(placing, ghost_cell, ghost_rot)
	Sfx.play("build")
	if placing == "carretera":
		_move_ghost(ghost_cell + (Vector2i.RIGHT if ghost_rot % 2 == 0 else Vector2i.DOWN))
		refresh()
	else:
		_cancel()


func _pick_supplier() -> void:
	Kit.close_modals(ui)
	var t: Dictionary = Catalog.factory_type(placing)
	var col := Kit.modal(ui, "Paso 1 de 2 · Proveedor")
	col.add_child(Kit.text("Te venderá la mercancía de %s" % str(t["name"]).to_lower(), 20, Color("5a648c")))
	var list := Kit.vbox(12)
	for s: Dictionary in t["suppliers"]:
		var id: String = str(s["id"])
		list.add_child(supplier_card(s, false, func() -> void: _pick_logistics(id)))
	col.add_child(Kit.scroll(list, minf(860.0, screen_h() - 360.0)))


func _pick_logistics(sup: String) -> void:
	_setup_supplier = sup
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Paso 2 de 2 · Logística")
	col.add_child(Kit.text("Llevará tus pedidos a los clientes", 20, Color("5a648c")))
	var list := Kit.vbox(12)
	for l: Dictionary in Catalog.data()["logistics"]:
		var id: String = str(l["id"])
		list.add_child(logistics_card(l, false, func() -> void: _finish_build(id)))
	col.add_child(Kit.scroll(list, minf(860.0, screen_h() - 360.0)))


func _finish_build(logi: String) -> void:
	Kit.close_modals(ui)
	var b: Dictionary = company.place(placing, ghost_cell, ghost_rot, _setup_supplier, logi)
	Sfx.play("build")
	_cancel()
	if b.is_empty():
		toast("No se pudo construir")
		return
	Game.save()
	cam_target = rect_center(company.footprint(str(b["kind"]), b["cell"], int(b["rot"])))
	zoom = 30.0
	_update_camera()
	toast("¡Fábrica construida! Tócala para entrar")


func _open_building(b: Dictionary) -> void:
	if b.is_empty():
		return
	Kit.close_modals(ui)
	var id: String = str(b["kind"])
	var it: Dictionary = Catalog.item(id)
	var col := Kit.modal(ui, str(it["name"]))
	var pr := Kit.hbox(0)
	pr.add_child(picture(id, 260))
	col.add_child(pr)
	var row := Kit.hbox(14)
	if b.has("port"):
		var bd: Dictionary = Harbor.boat(b)
		col.add_child(Kit.text("Puerto de nivel %d · %s" % [int(b["port"]["level"]), str(bd["name"]) if not bd.is_empty() else "sin barco"], 24, Kit.NAVY))
		var enter_p := Kit.button("ENTRAR", Kit.ORANGE, 28, 240, 76)
		enter_p.name = "Enter"
		enter_p.pressed.connect(func() -> void: app.show_port(int(b["uid"])))
		row.add_child(enter_p)
	elif b.has("factory"):
		var f: Dictionary = b["factory"]
		col.add_child(Kit.text("Fábrica de nivel %d" % company.factory_level(f), 24, Kit.NAVY))
		if not company.has_road_access(b):
			col.add_child(Kit.text("Sin acceso por carretera: los camiones no pueden entregar.", 20, Kit.RED))
			_connect_button(b, col)
		var enter := Kit.button("ENTRAR", Kit.ORANGE, 28, 240, 76)
		enter.name = "Enter"
		enter.pressed.connect(func() -> void: app.show_factory(int(b["uid"])))
		row.add_child(enter)
	else:
		var d := Kit.text(str(it.get("desc", "")), 22, Kit.NAVY)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(580, 0)
		col.add_child(d)
		if Company.needs_road(id) and not company.has_road_access(b):
			col.add_child(Kit.text("Sin acceso por carretera.", 20, Kit.RED))
			_connect_button(b, col)
		if id in ["carretera", "arbol", "seto"]:
			var rm := Kit.button("QUITAR", Kit.RED, 24, 200, 64)
			rm.name = "Remove"
			rm.pressed.connect(func() -> void:
				company.buildings.erase(b)
				company.changed.emit()
				Kit.close_modals(ui))
			row.add_child(rm)
	row.add_child(_close_button())
	col.add_child(row)


func _connect_button(b: Dictionary, col: VBoxContainer) -> void:
	var path: Array[Vector2i] = company.connect_path(b)
	if path.size() == 1 and path[0] == Vector2i(-1, -1):
		col.add_child(Kit.text("No hay camino libre hasta la carretera: quita algo o colócalas a mano.", 18, Kit.NAVY))
		return
	var cost: int = path.size() * company.road_cost()
	var cb := Kit.button("CONECTAR CARRETERA · %s" % fmt(cost), Kit.BLUE, 22, 0, 64)
	cb.name = "ConnectRoad"
	cb.disabled = company.coins < cost
	cb.pressed.connect(func() -> void:
		var n: int = company.connect_road(b)
		Kit.close_modals(ui)
		if n > 0:
			Game.save()
			toast("Carretera conectada: %d tramos" % n)
		else:
			toast("No se pudo conectar"))
	col.add_child(cb)
