class_name Build
extends RefCounted
## Piezas de escenario reutilizables (suelos, muros, edificios, nave interior).


static func slab(parent: Node, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	return Kit.box3(parent, size, pos + Vector3(0, size.y / 2.0, 0), color)


static func wall(parent: Node, a: Vector2, b: Vector2, h: float = 1.3, color: Color = Color("f4e6cc"), cap: Color = Color("f39b3d")) -> void:
	var d: Vector2 = b - a
	var n := Node3D.new()
	parent.add_child(n)
	n.position = Vector3((a.x + b.x) / 2.0, 0, (a.y + b.y) / 2.0)
	n.rotation.y = -atan2(d.y, d.x)
	Kit.box3(n, Vector3(d.length() + 0.4, h, 0.4), Vector3(0, h / 2.0, 0), color)
	Kit.box3(n, Vector3(d.length() + 0.5, 0.18, 0.5), Vector3(0, h + 0.09, 0), cap)


static func ortho_camera(parent: Node, target: Vector3, size: float, yaw_deg: float, pitch_deg: float, v_offset: float = 0.0) -> Camera3D:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = size
	cam.far = 200.0
	parent.add_child(cam)
	var yaw: float = deg_to_rad(yaw_deg)
	var pitch: float = deg_to_rad(pitch_deg)
	cam.look_at_from_position(target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * 60.0, target)
	cam.v_offset = v_offset
	cam.current = true
	return cam


## Fábrica de alimentación vista desde el mapa.
static func food_building(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = pos
	slab(n, Vector3(7.6, 0.14, 6.6), Vector3.ZERO, Color("c3c9d4"))
	slab(n, Vector3(5.0, 2.2, 3.4), Vector3(-0.8, 0.14, -0.9), Color("f6ead2"))
	slab(n, Vector3(5.2, 0.2, 3.6), Vector3(-0.8, 2.34, -0.9), Color("f39b3d"))
	for i: int in 3:
		var roof := Kit.box3(n, Vector3(1.7, 0.35, 3.5), Vector3(-2.5 + i * 1.7, 2.75, -0.9), Color("e8494f"))
		roof.rotation.z = 0.32
	slab(n, Vector3(1.6, 1.4, 0.1), Vector3(-0.8, 0.14, 0.82), Color("4b5468"))
	slab(n, Vector3(0.5, 1.8, 0.5), Vector3(1.0, 2.3, -2.0), Color("9aa3b8"))
	slab(n, Vector3(0.56, 0.25, 0.56), Vector3(1.0, 3.5, -2.0), Color("e8494f"))
	var sign := Kit.label3(n, "ALIMENTACIÓN", Vector3(-0.8, 1.85, 0.86), 54)
	sign.modulate = Color("ffd21f")
	Kit.m3("station_yellow", n, Vector3(2.6, 0.14, 0.9), 0.8, 0.0)
	Kit.m3("conveyor_short", n, Vector3(1.0, 0.14, 1.6), 0.9, 0.0)
	Kit.m3("box", n, Vector3(1.0, 0.85, 1.6), 0.45)
	Kit.m3("pallet_stack", n, Vector3(-2.7, 0.14, 2.0), 0.8, 0.2)
	Kit.m3("truck", n, Vector3(2.0, 0.14, -2.4), 0.5, PI)
	Kit.m3("worker_idle", n, Vector3(-1.2, 0.14, 2.2), 0.9, 0.3)
	return n


## Interior común de los puzles.
static func hall(parent: Node3D, left: String = "red", right: String = "yellow") -> void:
	Kit.world(parent, Color("9fb4d6"), Color("d4dcf0"))
	Kit.m3("floor_tiles", parent)
	Kit.m3("back_wall", parent, Vector3(0, 0, -11))
	Kit.m3("station_" + left, parent, Vector3(-6.3, 0, -6.8), 1.0, 0.35)
	Kit.m3("station_" + right, parent, Vector3(6.3, 0, -6.8), 1.0, -0.35)
	Kit.m3("conveyor", parent, Vector3(-4.0, 0, -6.2), 1.0, -0.2)
	Kit.m3("conveyor", parent, Vector3(4.0, 0, -6.2), 1.0, 0.2)
	Kit.m3("pallet_stack", parent, Vector3(0, 0, -7.6), 1.1, 0.1)
	Kit.m3("arm_yellow", parent, Vector3(-7.4, 0, -9.0), 1.0, 2.6)
	Kit.m3("arm_red", parent, Vector3(7.4, 0, -9.0), 1.0, 0.6)
	Kit.m3("station_" + left, parent, Vector3(-8.2, 0, 0.5), 1.0, 1.4)
	Kit.m3("station_" + right, parent, Vector3(8.2, 0, 0.5), 1.0, -1.4)
	Kit.m3("worker_cheer", parent, Vector3(-5.9, 0, -2.9), 1.15, 0.5)
	Kit.m3("worker_tablet", parent, Vector3(6.0, 0, -2.6), 1.15, -0.5)
	Kit.m3("box", parent, Vector3(-6.4, 0, 6.5), 1.3, 0.5)
	Kit.m3("box", parent, Vector3(6.5, 0, 6.2), 1.3, -0.3)


## Visual de un edificio del mapa, centrado en su huella (w x d metros).
static func building(parent: Node, id: String, w: float, d: float, level: int = 3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	if Catalog.is_factory(id):
		FactoryLevels.model(n, id, w, d, level)
		return n
	match id:
		"carretera":
			slab(n, Vector3(w, 0.06, d), Vector3.ZERO, Color("6b7186"))
			slab(n, Vector3(0.25, 0.02, 0.9), Vector3(0, 0.06, 0), Color("ffffff"))
		"puente":
			slab(n, Vector3(w, 0.16, d), Vector3(0, 0.22, 0), Color("8a90a3"))
			slab(n, Vector3(0.25, 0.02, 0.9), Vector3(0, 0.38, 0), Color("ffffff"))
			for x: float in [-w / 2.0 + 0.08, w / 2.0 - 0.08]:
				slab(n, Vector3(0.1, 0.35, d), Vector3(x, 0.38, 0), Color("e8494f"))
			for z: float in [-d / 4.0, d / 4.0]:
				slab(n, Vector3(w * 0.7, 0.75, 0.3), Vector3(0, -0.5, z), Color("5d6679"))
		"puerto":
			_port(n, w, d)
		"tren":
			slab(n, Vector3(w - 0.2, 0.08, d - 0.2), Vector3.ZERO, Color("c5cdd8"))
			RailArt.track(n, -w / 2.0 + 0.2, w / 2.0 - 0.2, d / 2.0 - 1.3)
			slab(n, Vector3(3.4, 2.0, 2.2), Vector3(-w / 2.0 + 2.2, 0.08, -d / 2.0 + 1.6), Color("eef2f8"))
			slab(n, Vector3(3.8, 0.25, 2.6), Vector3(-w / 2.0 + 2.2, 2.08, -d / 2.0 + 1.6), Color("e8494f"))
			var tr: Node3D = RailArt.train(n, 3)
			tr.position = Vector3(-w / 2.0 + 2.0, 0.1, d / 2.0 - 1.3)
			for i: int in 6:
				Kit.m3(RailArt.CONT[i], n, Vector3(0.4 + (i % 3) * 2.0, 0.1 + (i / 3) * 0.84, -d / 2.0 + 1.2), 1.6)
		"arbol":
			Kit.m3("tree", n, Vector3.ZERO, 1.2, randf() * TAU)
		"seto":
			Kit.m3("bush", n, Vector3.ZERO, 1.1)
		"almacen":
			slab(n, Vector3(w - 0.2, 0.1, d - 0.2), Vector3.ZERO, Color("c3c9d4"))
			slab(n, Vector3(w - 0.8, 2.0, d - 1.0), Vector3(0, 0.1, -0.2), Color("9aa3b8"))
			slab(n, Vector3(w - 0.6, 0.2, d - 0.8), Vector3(0, 2.1, -0.2), Color("2f74d8"))
			slab(n, Vector3(1.4, 1.3, 0.08), Vector3(0, 0.1, d / 2.0 - 0.7), Color("4b5468"))
			Kit.m3("pallet_stack", n, Vector3(w / 2.0 - 0.7, 0.1, d / 2.0 - 0.5), 0.6)
		"muelle":
			slab(n, Vector3(w - 0.2, 0.9, d - 0.4), Vector3(0, 0, -0.2), Color("8a94a8"))
			Kit.m3("truck", n, Vector3(0, 0, d / 2.0 - 0.2), 0.6, 0.0)
			Kit.m3("pallet_stack", n, Vector3(-w / 2.0 + 1.0, 0.9, -0.4), 0.6)
		"oficina":
			slab(n, Vector3(w - 0.6, 3.0, d - 0.8), Vector3.ZERO, Color("f6ead2"))
			for y: float in [0.9, 2.1]:
				slab(n, Vector3(w - 0.9, 0.5, 0.06), Vector3(0, y, d / 2.0 - 0.38), Color("a8e4ff"))
			slab(n, Vector3(w - 0.4, 0.2, d - 0.6), Vector3(0, 3.0, 0), Color("ff9f1c"))
		"cafeteria":
			CafeArt.building(n, Vector2(w, d), 3)
		"panaderia":
			StreetArt.bakery(n, Vector2(w, d), 3)
		"foodtruck":
			StreetArt.foodtruck(n, Vector2(w, d), 4)
		"supermercado":
			HoodArt.market(n, Vector2(w, d), 3)
		"ropa":
			HoodArt.boutique(n, Vector2(w, d), 3)
		"ayuntamiento":
			HoodArt.hall(n, Vector2(w, d), 3)
		"escuela":
			HoodArt.school(n, Vector2(w, d), 2)
		"bomberos":
			HoodArt.fire_house(n, Vector2(w, d), 2)
		"solar":
			SiteArt.solar(n, Vector2(w, d))
		"reciclaje":
			slab(n, Vector3(w - 0.4, 2.0, d - 1.4), Vector3(0, 0, -0.4), Color("3fcf5e"))
			slab(n, Vector3(w - 0.2, 0.2, d - 1.2), Vector3(0, 2.0, -0.4), Color("25934a"))
			for i: int in 3:
				Kit.m3(["wheelie_green", "wheelie_yellow", "wheelie_blue"][i], n, Vector3(-w / 2.0 + 0.9 + i * 0.9, 0, d / 2.0 - 0.6), 0.9)
		_:
			slab(n, Vector3(w - 0.4, 2.0, d - 0.6), Vector3.ZERO, Color("d9dee8"))
			slab(n, Vector3(w - 0.2, 0.2, d - 0.4), Vector3(0, 2.0, 0), Color("8e98ae"))
	return n


## Puerto: el muelle (con grúa, bolardos y defensas) mira a -z, hacia el agua.
static func _port(n: Node3D, w: float, d: float) -> void:
	slab(n, Vector3(w, 0.35, d), Vector3(0, -0.05, 0), Color("b9bfcc"))
	slab(n, Vector3(w, 0.5, 0.25), Vector3(0, -0.5, -d / 2.0 + 0.12), Color("6f7889"))
	slab(n, Vector3(w, 0.04, 0.25), Vector3(0, 0.3, -d / 2.0 + 0.35), Color("ffc928"))
	for i: int in 6:
		var x: float = -w / 2.0 + 0.8 + i * (w - 1.6) / 5.0
		Kit.m3("bollard", n, Vector3(x, 0.3, -d / 2.0 + 0.15), 1.2)
		var tire := cyl(n, 0.22, 0.12, Vector3(x + 0.6, -0.25, -d / 2.0 - 0.02), Color("2b2e3b"), -1.0, 10)
		tire.rotation.x = PI / 2.0
	# Grúa pórtico con la pluma sobre el agua
	var gx: float = -w / 4.0
	for lx: float in [gx - 1.0, gx + 1.0]:
		for lz: float in [-d / 2.0 + 0.6, -d / 2.0 + 2.6]:
			slab(n, Vector3(0.25, 4.2, 0.25), Vector3(lx, 0.3, lz), Color("e8494f"))
	slab(n, Vector3(2.4, 0.3, 2.4), Vector3(gx, 4.5, -d / 2.0 + 1.6), Color("e8494f"))
	slab(n, Vector3(0.5, 0.35, 7.0), Vector3(gx, 4.8, -d / 2.0 - 0.6), Color("ffc928"))
	slab(n, Vector3(1.2, 0.8, 1.0), Vector3(gx, 5.15, -d / 2.0 + 2.6), Color("f6ead2"))
	slab(n, Vector3(0.7, 0.4, 0.6), Vector3(gx, 4.35, -d / 2.0 - 2.4), Color("2f74d8"))
	# Patio de contenedores
	var cols: Array[String] = ["container_red", "container_blue", "container_yellow", "container_purple", "container_green", "container_orange"]
	var k: int = 0
	for i: int in 3:
		for j: int in 2:
			for h: int in (2 if (i + j) % 2 == 0 else 1):
				Kit.m3(cols[k % cols.size()], n, Vector3(w / 2.0 - 4.2 + i * 1.3, 0.3 + h * 0.52, -d / 2.0 + 2.2 + j * 0.6), 1.0, PI / 2.0 if false else 0.0)
				k += 1
	# Nave y oficina
	slab(n, Vector3(3.6, 1.8, 1.6), Vector3(gx - 0.2, 0.3, d / 2.0 - 1.0), Color("dfe6f0"))
	slab(n, Vector3(3.8, 0.2, 1.8), Vector3(gx - 0.2, 2.1, d / 2.0 - 1.0), Color("2f74d8"))
	slab(n, Vector3(1.2, 1.2, 0.06), Vector3(gx - 0.2, 0.3, d / 2.0 - 0.18), Color("4b5468"))
	slab(n, Vector3(1.3, 2.6, 1.3), Vector3(w / 2.0 - 0.9, 0.3, d / 2.0 - 0.9), Color("f6ead2"))
	slab(n, Vector3(1.5, 0.2, 1.5), Vector3(w / 2.0 - 0.9, 2.9, d / 2.0 - 0.9), Color("e8494f"))
	_sign(n, "PUERTO", Vector3(w / 2.0 - 0.9, 2.5, d / 2.0 - 0.2), Color("2f74d8"), Color("ffffff"), 1.6)
	cyl(n, 0.06, 3.0, Vector3(w / 2.0 - 0.4, 0.3, -d / 2.0 + 0.6), Color("5d6679"))
	Kit.box3(n, Vector3(0.4, 0.15, 0.3), Vector3(w / 2.0 - 0.4, 3.35, -d / 2.0 + 0.6), Color("fff3a0"), true)


static func cyl(parent: Node, r: float, h: float, pos: Vector3, color: Color, top_r: float = -1.0, seg: int = 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r
	cm.top_radius = r if top_r < 0.0 else top_r
	cm.height = h
	cm.radial_segments = seg
	cm.rings = 1
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.6
	cm.material = m
	mi.mesh = cm
	mi.position = pos + Vector3(0, h / 2.0, 0)
	parent.add_child(mi)
	return mi


static func _sign(n: Node3D, text: String, pos: Vector3, board: Color, ink: Color, w: float) -> void:
	slab(n, Vector3(w, 0.6, 0.1), pos - Vector3(0, 0.3, 0), board)
	var l := Kit.label3(n, text, pos + Vector3(0, 0, 0.07), 52, ink)
	l.outline_modulate = board.darkened(0.5)


static func _awning(n: Node3D, x: float, z: float, w: float, a: Color, b: Color) -> void:
	var stripes: int = 6
	for i: int in stripes:
		var s := Kit.box3(n, Vector3(w / stripes, 0.08, 0.8), Vector3(x - w / 2.0 + (i + 0.5) * w / stripes, 1.75, z + 0.35), a if i % 2 == 0 else b)
		s.rotation.x = 0.35


static func _theme(id: String) -> Dictionary:
	match id:
		"alimentacion":
			return {"wall": Color("f8f3ea"), "acc": Color("e8494f"), "ink": Color("ffffff"), "decor": "drink_zumo", "glass": Color("9fdcff")}
		"golosinas":
			return {"wall": Color("ffc2dc"), "acc": Color("a65be0"), "ink": Color("ffe14a"), "decor": "lollipop", "glass": Color("ffd6f2")}
		"jugueteria":
			return {"wall": Color("bfe3ff"), "acc": Color("2f74d8"), "ink": Color("ffffff"), "decor": "toy_teddy", "glass": Color("c8f0ff")}
	if id == "floristeria":
		return {"wall": Color("dff3d8"), "acc": Color("3fae6a"), "ink": Color("ffffff"), "decor": "pot_rosa", "glass": Color("c8f0e8")}
	var t: Dictionary = Catalog.factory_type(id)
	var col := Color(str(t["color"]))
	return {"wall": col.lightened(0.55), "acc": col, "ink": Color("ffffff"), "decor": str(TradeArt.DECOR.get(id, "box")), "glass": Color("9fdcff")}


## Nv 1-2: taller pequeño de chapa con tejado a dos aguas en un solar de tierra.
static func _workshop(n: Node3D, id: String, w: float, d: float) -> void:
	var th: Dictionary = _theme(id)
	var acc: Color = th["acc"]
	slab(n, Vector3(w - 0.1, 0.1, d - 0.1), Vector3.ZERO, Color("d9c9a3"))
	var hw: float = w * 0.52
	var hd: float = d * 0.5
	var hx: float = -w * 0.17
	var hz: float = -d * 0.12
	var front: float = hz + hd / 2.0
	slab(n, Vector3(hw, 1.7, hd), Vector3(hx, 0.1, hz), Color("c9d0dc"))
	for i: int in int(hw / 0.35):
		slab(n, Vector3(0.06, 1.7, 0.03), Vector3(hx - hw / 2.0 + 0.18 + i * 0.35, 0.1, front + 0.01), Color("aab3c2"))
	for sgn: float in [-1.0, 1.0]:
		var r := Kit.box3(n, Vector3(hw + 0.3, 0.14, hd / 2.0 + 0.35), Vector3(hx, 2.15, hz + sgn * hd / 4.0), acc)
		r.rotation.x = sgn * 0.52
	slab(n, Vector3(1.5, 1.3, 0.05), Vector3(hx - 0.3, 0.1, front + 0.03), Color("8a94a8"))
	for k: int in 5:
		slab(n, Vector3(1.5, 0.03, 0.06), Vector3(hx - 0.3, 0.3 + k * 0.24, front + 0.04), Color("6b7186"))
	cyl(n, 0.12, 1.2, Vector3(hx + hw / 2.0 - 0.4, 1.9, hz - 0.3), Color("9aa3b8"))
	for px: float in [w / 2.0 - 2.4, w / 2.0 - 0.6]:
		slab(n, Vector3(0.1, 1.6, 0.1), Vector3(px, 0.1, d / 2.0 - 0.5), Color("8a5a2b"))
	slab(n, Vector3(2.1, 0.6, 0.08), Vector3(w / 2.0 - 1.5, 1.25, d / 2.0 - 0.5), acc)
	var l := Kit.label3(n, str(Catalog.factory_type(id)["name"]).to_upper(), Vector3(w / 2.0 - 1.5, 1.55, d / 2.0 - 0.45), 34, th["ink"])
	l.outline_modulate = acc.darkened(0.5)
	for i: int in int(w / 0.5):
		slab(n, Vector3(0.08, 0.6, 0.08), Vector3(-w / 2.0 + 0.2 + i * 0.5, 0.1, -d / 2.0 + 0.15), Color("b07a45"))
	slab(n, Vector3(w - 0.3, 0.07, 0.05), Vector3(0, 0.45, -d / 2.0 + 0.15), Color("b07a45"))
	Kit.m3("pallet", n, Vector3(w / 2.0 - 1.0, 0.1, -0.6), 0.6, 0.3)
	Kit.m3("pallet_stack", n, Vector3(w / 2.0 - 1.1, 0.1, 0.6), 0.45, 0.1)
	Kit.m3("barrel", n, Vector3(hx - hw / 2.0 - 0.5, 0.1, hz + 0.6), 0.5)
	Kit.m3(str(th["decor"]), n, Vector3(hx + hw / 2.0 - 0.5, 2.0, hz + 0.3), 1.0, 0.4)
	Kit.m3("worker_idle", n, Vector3(hx + 1.2, 0.1, front + 0.7), Kit.FOLK * 0.9, 0.4)


## Nv 5: planta superior acristalada, gran cartel en la azotea, bandera y un segundo muelle.
## Nv 6: además, robots en el muelle, placas solares, subestación eléctrica y furgoneta de mantenimiento.
static func _industry_upgrade(n: Node3D, id: String, w: float, d: float, robots: bool) -> void:
	var th: Dictionary = _theme(id)
	var acc: Color = th["acc"]
	var hw: float = w - 2.4
	var hd: float = d - 2.0
	var hx: float = -0.9
	var hz: float = -0.5
	var top: float = 3.05
	var gw: float = hw * 0.62
	var gd: float = hd * 0.62
	var gx: float = hx - hw * 0.12
	slab(n, Vector3(gw + 0.2, 0.15, gd + 0.2), Vector3(gx, top, hz), Color("dfe6f0"))
	slab(n, Vector3(gw, 1.25, gd), Vector3(gx, top + 0.15, hz), th["glass"])
	for i: int in 5:
		slab(n, Vector3(0.08, 1.25, gd + 0.04), Vector3(gx - gw / 2.0 + i * gw / 4.0, top + 0.15, hz), Color("ffffff"))
	slab(n, Vector3(gw + 0.3, 0.18, gd + 0.3), Vector3(gx, top + 1.4, hz), acc)
	for px: float in [gx - 1.0, gx + 1.0]:
		slab(n, Vector3(0.08, 0.7, 0.08), Vector3(px, top + 1.58, hz - 0.2), Color("5d6679"))
	slab(n, Vector3(3.0, 0.75, 0.12), Vector3(gx, top + 2.2, hz - 0.2), acc)
	var l := Kit.label3(n, str(Catalog.factory_type(id)["name"]).to_upper(), Vector3(gx, top + 2.58, hz - 0.12), 60, th["ink"])
	l.outline_modulate = acc.darkened(0.5)
	for k: int in 6:
		Kit.box3(n, Vector3(0.12, 0.12, 0.05), Vector3(gx - 1.35 + k * 0.54, top + 2.98, hz - 0.13), Color("fff3a0"), true)
	cyl(n, 0.04, 2.4, Vector3(-w / 2.0 + 0.35, 0.12, d / 2.0 - 0.35), Color("dfe6f0"))
	slab(n, Vector3(0.8, 0.5, 0.04), Vector3(-w / 2.0 + 0.77, 1.95, d / 2.0 - 0.35), acc)
	slab(n, Vector3(0.08, 1.2, 1.1), Vector3(hx + hw / 2.0 + 0.01, 0.12, hz + 0.6), Color("4b5468"))
	slab(n, Vector3(0.6, 0.12, 1.3), Vector3(hx + hw / 2.0 + 0.3, 1.3, hz + 0.6), Color("ffc928"))
	if not robots:
		Kit.m3("worker_tablet", n, Vector3(hx + 0.8, 0.12, d / 2.0 - 0.9), Kit.FOLK * 0.9, 0.2)
		return
	# --- Automatizada: placas solares, banda LED, robots, subestación y mantenimiento ---
	for sx: float in [-1.0, 1.0]:
		var p := Kit.box3(n, Vector3(gw * 0.42, 0.06, gd * 0.9), Vector3(gx + sx * (gw * 0.26), top + 1.68, hz), Color("1d3f8c"))
		p.rotation.z = sx * 0.12
	slab(n, Vector3(hw + 0.06, 0.08, hd + 0.06), Vector3(hx, 1.0, hz), Color("37d7ff"))
	Kit.m3("conveyor_short", n, Vector3(hx + hw / 2.0 + 0.6, 0.12, d / 2.0 - 0.75), 0.6, PI / 2.0)
	Kit.m3("arm_yellow", n, Vector3(hx + hw / 2.0 + 0.1, 0.12, d / 2.0 - 0.25), 0.42, 0.8)
	Kit.m3("arm_blue", n, Vector3(hx + hw / 2.0 + 1.2, 0.12, d / 2.0 - 0.3), 0.42, -0.8)
	Kit.m3("arm_red", n, Vector3(hx - 0.8, 0.12, d / 2.0 - 0.6), 0.42, 0.2)
	Kit.m3("box", n, Vector3(hx + hw / 2.0 + 0.6, 0.55, d / 2.0 - 0.75), 0.3)
	# Subestación vallada con mástil de alta tensión (delante a la derecha)
	var sx0: float = w / 2.0 - 0.6
	var sz0: float = d / 2.0 - 0.6
	slab(n, Vector3(0.95, 0.06, 0.9), Vector3(sx0, 0.12, sz0), Color("b8bfcc"))
	slab(n, Vector3(0.55, 0.6, 0.45), Vector3(sx0 + 0.1, 0.18, sz0 + 0.05), Color("7c8798"))
	for k: int in 3:
		cyl(n, 0.04, 0.3, Vector3(sx0 - 0.05 + k * 0.15, 0.78, sz0 + 0.05), Color("f2f4f8"))
	for a: Vector2 in [Vector2(-0.45, -0.42), Vector2(0.45, -0.42), Vector2(-0.45, 0.42), Vector2(0.45, 0.42)]:
		slab(n, Vector3(0.04, 0.5, 0.04), Vector3(sx0 + a.x, 0.12, sz0 + a.y), Color("ffc928"))
	var mast: Vector3 = Vector3(sx0 - 0.3, 0.12, sz0 - 0.25)
	slab(n, Vector3(0.12, 3.2, 0.12), mast, Color("8a94a8"))
	slab(n, Vector3(1.0, 0.06, 0.08), mast + Vector3(0, 2.7, 0), Color("8a94a8"))
	slab(n, Vector3(0.7, 0.06, 0.08), mast + Vector3(0, 3.1, 0), Color("8a94a8"))
	var bolt := Kit.label3(n, "⚡", mast + Vector3(0, 1.6, 0.15), 110, Color("ffd21f"))
	bolt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bolt.outline_size = 18
	bolt.outline_modulate = Color("2b2e3b")
	# Furgoneta del equipo de mantenimiento
	var van := Node3D.new()
	n.add_child(van)
	van.position = Vector3(-w / 2.0 + 0.8, 0.12, d / 2.0 - 0.5)
	slab(van, Vector3(1.1, 0.55, 0.55), Vector3(0, 0.12, 0), Color("ffffff"))
	slab(van, Vector3(1.12, 0.1, 0.57), Vector3(0, 0.35, 0), Color("ff8c1f"))
	slab(van, Vector3(0.3, 0.3, 0.5), Vector3(0.45, 0.67, 0), Color("a8e4ff"))
	for wx: float in [-0.35, 0.35]:
		for wz: float in [-0.28, 0.28]:
			var wh := cyl(van, 0.13, 0.1, Vector3(wx, 0.0, wz), Color("2b2e3b"), -1.0, 10)
			wh.rotation.x = PI / 2.0
			wh.position.y = 0.13


static func _factory(n: Node3D, id: String, w: float, d: float, robots: bool = false) -> void:
	var t: Dictionary = Catalog.factory_type(id)
	var col := Color(str(t["color"]))
	slab(n, Vector3(w - 0.1, 0.12, d - 0.1), Vector3.ZERO, Color("c3c9d4"))
	for x: float in [-w / 2.0 + 1.2, -w / 2.0 + 2.4]:
		slab(n, Vector3(0.1, 0.02, 0.9), Vector3(x, 0.12, d / 2.0 - 0.6), Color("ffffff"))
	var hw: float = w - 2.4
	var hd: float = d - 2.0
	var hx: float = -0.9
	var hz: float = -0.5
	var front: float = hz + hd / 2.0
	match id:
		"alimentacion":
			slab(n, Vector3(hw, 2.6, hd), Vector3(hx, 0.12, hz), Color("f8f3ea"))
			slab(n, Vector3(hw + 0.04, 0.35, hd + 0.04), Vector3(hx, 1.95, hz), Color("e8494f"))
			for i: int in 3:
				var roof := Kit.box3(n, Vector3(hw / 3.0, 0.32, hd), Vector3(hx - hw / 2.0 + (i + 0.5) * hw / 3.0, 3.0, hz), Color("d63b45"))
				roof.rotation.z = 0.35
				slab(n, Vector3(0.06, 0.45, hd - 0.2), Vector3(hx - hw / 2.0 + (i + 1) * hw / 3.0 - 0.05, 2.72, hz), Color("a8e4ff"))
			for z: float in [-1.4, 0.4]:
				cyl(n, 0.62, 3.4, Vector3(w / 2.0 - 0.9, 0.12, z), Color("eef1f8"))
				cyl(n, 0.66, 0.6, Vector3(w / 2.0 - 0.9, 3.52, z), Color("e8494f"), 0.05)
				cyl(n, 0.64, 0.12, Vector3(w / 2.0 - 0.9, 1.2, z), Color("e8494f"))
			Kit.m3("drink_zumo", n, Vector3(hx - hw / 2.0 + 0.7, 3.0, hz + 0.2), 2.6, 0.3)
			_awning(n, hx - 0.6, front, 2.4, Color("e8494f"), Color("ffffff"))
			_sign(n, "ALIMENTACIÓN", Vector3(hx + 0.6, 2.45, front + 0.06), Color("e8494f"), Color("ffffff"), 3.6)
		"golosinas":
			slab(n, Vector3(hw, 2.4, hd), Vector3(hx, 0.12, hz), Color("ffc2dc"))
			var roof := cyl(n, hd / 2.0, hw, Vector3.ZERO, Color("a65be0"), -1.0, 20)
			roof.rotation.z = PI / 2.0
			roof.position = Vector3(hx, 2.52, hz)
			roof.scale = Vector3(1, 1, 0.55)
			for x: float in [hx - hw / 2.0 - 0.15, w / 2.0 - 0.75]:
				for i: int in 6:
					cyl(n, 0.42, 0.55, Vector3(x, 0.12 + i * 0.55, hz - hd / 2.0 + 0.5), Color("ff4b55") if i % 2 == 0 else Color("ffffff"))
				Kit.m3("lollipop", n, Vector3(x, 3.4, hz - hd / 2.0 + 0.5), 1.8)
			for i: int in 4:
				Kit.m3(["candy_red", "candy_yellow", "candy_blue", "candy_green"][i], n, Vector3(hx - hw / 2.0 + 0.6 + i * hw / 4.0, 2.4, front + 0.2), 1.4, 0.3)
			_awning(n, hx - 0.6, front, 2.4, Color("ff8fd8"), Color("ffffff"))
			_sign(n, "GOLOSINAS", Vector3(hx + 0.8, 1.95, front + 0.06), Color("8b3fd1"), Color("ffe14a"), 2.8)
		"jugueteria":
			slab(n, Vector3(hw, 2.5, hd), Vector3(hx, 0.12, hz), Color("bfe3ff"))
			var bands: Array[Color] = [Color("ff4b55"), Color("ff9f1c"), Color("ffc928"), Color("3fcf5e"), Color("2f8cff")]
			for i: int in bands.size():
				slab(n, Vector3(hw + 0.04, 0.12, hd + 0.04), Vector3(hx, 0.5 + i * 0.12, hz), bands[i])
			slab(n, Vector3(hw + 0.1, 0.15, hd + 0.1), Vector3(hx, 2.62, hz), Color("ffc928"))
			var k: int = 0
			for i: int in int(hw / 0.6):
				for z: float in [hz - hd / 2.0, hz + hd / 2.0]:
					var bc: Color = bands[k % bands.size()]
					slab(n, Vector3(0.45, 0.4, 0.45), Vector3(hx - hw / 2.0 + 0.3 + i * 0.6, 2.77, z), bc)
					cyl(n, 0.1, 0.08, Vector3(hx - hw / 2.0 + 0.3 + i * 0.6, 3.17, z), bc.lightened(0.2))
					k += 1
			for i: int in 4:
				slab(n, Vector3(1.0, 0.9, 1.0), Vector3(w / 2.0 - 0.8, 0.12 + i * 0.9, hz - 1.0), bands[(i + 1) % bands.size()])
			Kit.m3("toy_car_red", n, Vector3(w / 2.0 - 0.8, 3.72, hz - 1.0), 1.2, 0.6)
			Kit.m3("toy_teddy", n, Vector3(hx - 0.4, 2.77, hz), 3.0, 0.2)
			_sign(n, "JUGUETERÍA", Vector3(hx + 0.6, 2.2, front + 0.06), Color("2f74d8"), Color("ffffff"), 3.0)
		_:
			slab(n, Vector3(hw, 2.4, hd), Vector3(hx, 0.12, hz), col.lightened(0.55))
			slab(n, Vector3(hw + 0.2, 0.25, hd + 0.2), Vector3(hx, 2.52, hz), col)
			slab(n, Vector3(hw + 0.04, 0.3, hd + 0.04), Vector3(hx, 0.45, hz), col)
			TradeArt.roof(n, id, hx, hz, hw, w, 2.77)
			_sign(n, str(t["name"]).to_upper(), Vector3(hx, 2.1, front + 0.06), col.darkened(0.2), Color("ffffff"), 3.6)
	slab(n, Vector3(1.6, 1.4, 0.08), Vector3(hx - 0.6, 0.12, front + 0.01), Color("4b5468"))
	for x: float in [hx + 0.9, hx + 1.9]:
		slab(n, Vector3(0.7, 0.55, 0.06), Vector3(x, 0.8, front + 0.01), Color("a8e4ff"))
	if robots:
		return
	Kit.m3("pallet_stack", n, Vector3(w / 2.0 - 0.8, 0.12, d / 2.0 - 0.7), 0.5, 0.2)
	Kit.m3("worker_idle", n, Vector3(-w / 2.0 + 0.7, 0.12, d / 2.0 - 0.5), Kit.FOLK * 0.9, 0.3)


## Aplica un material transparente de color a todo el modelo (silueta de colocación).
## Escena del dibujo de un edificio (catálogo y mapa).
static func picture_scene(root: Node3D, id: String, cell: float) -> void:
	var s: Array = Catalog.item(id)["size"]
	var w: float = float(s[0]) * cell
	var d: float = float(s[1]) * cell
	slab(root, Vector3(w + 0.6, 0.1, d + 0.6), Vector3(0, -0.1, 0), Color("8fd46f"))
	building(root, id, w, d)


static func tint(node: Node, color: Color) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = false
	for mi: Node in node.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = m
	for l: Node in node.find_children("*", "Label3D", true, false):
		(l as Label3D).visible = false
