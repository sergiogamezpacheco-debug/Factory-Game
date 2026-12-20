extends Node
## Estudio del mapa: tres propuestas de polígono con parcelas, cada una dibujada vacía y completa.
## Uso: xvfb-run godot --rendering-driver opengl3 --resolution 1400x1100 res://mockups/map_study.tscn
## Coordenadas en casillas (x a la derecha, y hacia abajo en el plano; en pantalla (0,0) queda arriba).
## Escala común: 1 casilla = 2 u · calle 2 casillas · autovía 3 · parcela de fábrica 5x4 ·
## camión 2,4 u · contenedor 1,9 u · árbol 1,9 u · persona 0,9 u.

const OUT: String = "res://test_output/mapas/"
const N: int = 48
const CELL: float = 2.0
const MARGIN: int = 30

var root: Node3D
var cam: Camera3D
var ui: CanvasLayer
var road_cells: Dictionary = {}
var rail_cells: Dictionary = {}
var rng := RandomNumberGenerator.new()
var full: bool = false
var labels_flat: bool = false


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Kit.world(self, Color("a8dcff"), Color("c9d3e6"))
	for c: Node in get_children():
		if c is WorldEnvironment:
			var e: Environment = (c as WorldEnvironment).environment
			e.glow_enabled = false
			e.ambient_light_energy = 0.42
		elif c is DirectionalLight3D and (c as DirectionalLight3D).shadow_enabled:
			(c as DirectionalLight3D).light_energy = 0.95
	ui = CanvasLayer.new()
	add_child(ui)
	var only: String = OS.get_environment("SF_MAP")
	var modes: Array = OS.get_environment("SF_MODES").split(",") if OS.get_environment("SF_MODES") != "" else ["plano", "vacio", "completo"]
	for p: Dictionary in [layout_a(), layout_b(), layout_c()]:
		if only != "" and only != str(p["id"]):
			continue
		for mode: String in modes:
			full = mode != "vacio"
			labels_flat = mode == "plano"
			_build(p)
			_camera(mode, p)
			for i: int in 6:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "%s_%s.png" % [p["id"], mode]))
			root.queue_free()
			await get_tree().process_frame
	print("MAPAS OK")
	get_tree().quit()


func _camera(mode: String, p: Dictionary) -> void:
	if cam != null:
		cam.queue_free()
	var vs: Vector2 = get_viewport().get_visible_rect().size
	if mode == "plano":
		cam = Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.size = 100.0
		add_child(cam)
		cam.look_at_from_position(Vector3(0, 80, 0.01), Vector3.ZERO, Vector3(0, 0, -1))
	elif mode == "detalle":
		var f: Array = p["focus"]
		cam = Build.ortho_camera(self, wpos(Vector2(f[0], f[1])), 40.0, 45.0, 50.0)
	else:
		cam = Build.ortho_camera(self, Vector3(-2, 0, 6), 128.0, 45.0, 50.0)
	cam.far = 400.0
	cam.current = true


# --------------------------------------------------------------------------- utilidades
func wpos(c: Vector2) -> Vector3:
	return Vector3((c.x - N / 2.0) * CELL, 0, (c.y - N / 2.0) * CELL)


func rcenter(r: Array) -> Vector3:
	return wpos(Vector2(float(r[0]) + float(r[2]) / 2.0, float(r[1]) + float(r[3]) / 2.0))


func rsize(r: Array) -> Vector2:
	return Vector2(float(r[2]) * CELL, float(r[3]) * CELL)


func face_rot(face: String) -> float:
	match face:
		"n":
			return PI
		"e":
			return PI / 2.0
		"w":
			return -PI / 2.0
	return 0.0


func box(parent: Node, size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	return Build.slab(parent, size, pos, col)


func node_at(r: Array, face: String = "s") -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	n.position = rcenter(r)
	n.rotation.y = face_rot(face)
	return n


## Ancho y fondo locales de un rectángulo según hacia dónde mira.
func local_wd(r: Array, face: String) -> Vector2:
	var s: Vector2 = rsize(r)
	return Vector2(s.y, s.x) if face == "e" or face == "w" else s


func label(text: String, c: Vector2, size: int = 150, col: Color = Kit.NAVY) -> void:
	var l := Kit.label3(root, text, wpos(c) + Vector3(0, 6.0, 0), size, col)
	l.pixel_size = 0.028
	l.outline_size = 30
	l.outline_modulate = Color.WHITE
	l.no_depth_test = true
	if labels_flat:
		l.rotation.x = -PI / 2.0
		l.position.y = 12.0
	else:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED


func trees(r: Array, step: float = 1.6, s: float = 0.9, jitter: float = 0.3) -> void:
	var y: float = float(r[1]) + step / 2.0
	while y < float(r[1]) + float(r[3]):
		var x: float = float(r[0]) + step / 2.0
		while x < float(r[0]) + float(r[2]):
			var c := Vector2(x + rng.randf_range(-jitter, jitter), y + rng.randf_range(-jitter, jitter))
			if jitter > 0.5 and rng.randf() < 0.25:
				x += step
				continue
			var ci := Vector2i(floori(c.x), floori(c.y))
			if not road_cells.has(ci) and not rail_cells.has(ci):
				Kit.m3("tree", root, wpos(c), s * rng.randf_range(0.85, 1.15), rng.randf() * TAU)
			x += step
		y += step


# --------------------------------------------------------------------------- dibujo
func _build(p: Dictionary) -> void:
	rng.seed = 7
	root = Node3D.new()
	add_child(root)
	road_cells.clear()
	rail_cells.clear()
	for rd: Dictionary in p["roads"]:
		var r: Array = _extend(rd["r"])
		for y: int in range(int(r[1]), int(r[1]) + int(r[3])):
			for x: int in range(int(r[0]), int(r[0]) + int(r[2])):
				road_cells[Vector2i(x, y)] = str(rd.get("k", "st"))
	for rl: Dictionary in p["rails"]:
		var r: Array = _extend(rl["r"])
		for y: int in range(int(r[1]), int(r[1]) + int(r[3])):
			for x: int in range(int(r[0]), int(r[0]) + int(r[2])):
				rail_cells[Vector2i(x, y)] = true
	_ground(p)
	for z: Dictionary in p["zones"]:
		_zone(z)
	_roads(p)
	_rails(p)
	for pl: Dictionary in p["plots"]:
		_plot(pl)
	for t: Array in p.get("trees", []):
		trees(t)
	if full:
		for b: Dictionary in p["build"]:
			_structure(b)
		_traffic(p)
	if labels_flat:
		for lb: Array in p["labels"]:
			label(str(lb[2]), Vector2(lb[0], lb[1]), int(lb[3]) if lb.size() > 3 else 150)


## Los rectángulos que tocan el borde se alargan fuera del mapa (carreteras y vías que llegan de lejos).
func _extend(r: Array) -> Array:
	var x0: int = int(r[0])
	var y0: int = int(r[1])
	var x1: int = x0 + int(r[2])
	var y1: int = y0 + int(r[3])
	var horiz: bool = int(r[2]) >= int(r[3])
	if horiz:
		if x0 <= 0:
			x0 = -MARGIN
		if x1 >= N:
			x1 = N + MARGIN
	else:
		if y0 <= 0:
			y0 = -MARGIN
		if y1 >= 41 and y1 >= N:
			y1 = N + MARGIN
	return [x0, y0, x1 - x0, y1 - y0]


func _ground(p: Dictionary) -> void:
	var sea_y: int = int(p["sea_y"])
	var span: float = (N + MARGIN * 2) * CELL
	box(root, Vector3(span, 0.4, (sea_y + MARGIN) * CELL), Vector3(0, -0.4, (-MARGIN + sea_y) * CELL / 2.0 - N / 2.0 * CELL + 0.0), Color("88cf62"))
	# Mar
	var sea := box(root, Vector3(span, 0.1, (N - sea_y + MARGIN) * CELL), Vector3(0, -1.0, ((sea_y + N + MARGIN) / 2.0 - N / 2.0) * CELL), Color("3aa0e6"))
	sea.position.y = -0.95
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("3aa0e6")
	m.roughness = 0.75
	sea.material_override = m
	# Muro de muelle a lo largo de la costa
	box(root, Vector3(span, 1.0, 0.5), wpos(Vector2(N / 2.0, sea_y)) + Vector3(0, -1.0, -0.25), Color("9aa3b8"))
	box(root, Vector3(span, 0.06, 0.3), wpos(Vector2(N / 2.0, sea_y)) + Vector3(0, -0.02, -0.4), Color("ffc928"))
	for i: int in 6:
		Kit.m3("buoy", root, wpos(Vector2(rng.randf_range(0.0, 48.0), rng.randf_range(sea_y + 6.0, sea_y + 12.0))) + Vector3(0, -0.95, 0), 0.8)
	# Bosque fuera del mapa (marco)
	for side: Array in [[-MARGIN, -MARGIN, MARGIN - 1, sea_y + MARGIN], [N + 1, -MARGIN, MARGIN - 1, sea_y + MARGIN], [-1, -MARGIN, N + 2, MARGIN - 4]]:
		trees(side, 2.0, 1.1, 0.9)


func _zone(z: Dictionary) -> void:
	var r: Array = z["r"]
	var col := Color(str(z.get("color", "9fd96f")))
	box(root, Vector3(float(r[2]) * CELL, 0.04, float(r[3]) * CELL), rcenter(r) + Vector3(0, -0.02, 0), col)
	if not full and z.has("lock"):
		var t := Kit.label3(root, "🔒 %s · Nv %d" % [z["name"], int(z["lock"])], rcenter(r) + Vector3(0, 5.0, 0), 150, Color("ffffff"))
		t.pixel_size = 0.03
		t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		t.outline_size = 30
		t.outline_modulate = Color("1d2b5e")
		t.no_depth_test = true


func _roads(p: Dictionary) -> void:
	var asphalt := Color("5f6678")
	var walk := Color("d6dae3")
	for c: Vector2i in road_cells.keys():
		var k: String = road_cells[c]
		var center: Vector3 = wpos(Vector2(c) + Vector2(0.5, 0.5))
		box(root, Vector3(CELL, 0.06, CELL), center + Vector3(0, -0.01, 0), asphalt if k != "hw" else Color("525a6c"))
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if road_cells.has(c + d):
				continue
			var off := Vector3(d.x, 0, d.y) * (CELL / 2.0 - 0.2)
			var sz := Vector3(0.4 if d.x != 0 else CELL, 0.16, CELL if d.x != 0 else 0.4)
			box(root, sz, center + off, walk)
	# Líneas: discontinua en el eje de cada tramo, fuera de los cruces
	for rd: Dictionary in p["roads"]:
		var r: Array = _extend(rd["r"])
		var horiz: bool = int(r[2]) >= int(r[3])
		var k: String = str(rd.get("k", "st"))
		var thick: int = int(r[3]) if horiz else int(r[2])
		if thick < 2:
			continue
		var lo: int = int(r[1]) if horiz else int(r[0])
		var mid: float = lo + thick / 2.0
		var a0: int = int(r[0]) if horiz else int(r[1])
		var a1: int = a0 + (int(r[2]) if horiz else int(r[3]))
		for t: int in range(a0, a1):
			var before := Vector2i(t, lo - 1) if horiz else Vector2i(lo - 1, t)
			var after := Vector2i(t, lo + thick) if horiz else Vector2i(lo + thick, t)
			if road_cells.has(before) or road_cells.has(after):
				continue
			var pos: Vector3 = wpos(Vector2(t + 0.5, mid) if horiz else Vector2(mid, t + 0.5))
			if k == "hw":
				box(root, Vector3(CELL if horiz else 0.3, 0.3, 0.3 if horiz else CELL), pos, Color("c9ced8"))
			elif k == "av" and thick >= 4:
				box(root, Vector3(CELL if horiz else 1.2, 0.2, 1.2 if horiz else CELL), pos, Color("8fd46f"))
			else:
				box(root, Vector3(1.0 if horiz else 0.14, 0.02, 0.14 if horiz else 1.0), pos + Vector3(0, 0.05, 0), Color("ffffff"))


func _rails(p: Dictionary) -> void:
	for rl: Dictionary in p["rails"]:
		var r: Array = _extend(rl["r"])
		var horiz: bool = int(r[2]) >= int(r[3])
		var tracks: int = int(r[3]) if horiz else int(r[2])
		var length: float = (float(r[2]) if horiz else float(r[3])) * CELL
		for t: int in tracks:
			var c: Vector3
			if horiz:
				c = wpos(Vector2(float(r[0]) + float(r[2]) / 2.0, float(r[1]) + t + 0.5))
			else:
				c = wpos(Vector2(float(r[0]) + t + 0.5, float(r[1]) + float(r[3]) / 2.0))
			var n := Node3D.new()
			root.add_child(n)
			n.position = c
			n.rotation.y = 0.0 if horiz else PI / 2.0
			box(n, Vector3(length, 0.12, 1.5), Vector3(0, 0, 0), Color("b8a589"))
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			var bm := BoxMesh.new()
			bm.size = Vector3(0.22, 0.08, 1.3)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color("7a5a3c")
			bm.material = mat
			mm.mesh = bm
			mm.instance_count = int(length / 0.7)
			for i: int in mm.instance_count:
				mm.set_instance_transform(i, Transform3D(Basis(), Vector3(-length / 2.0 + i * 0.7, 0.16, 0)))
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			n.add_child(mmi)
			for sz: float in [-0.38, 0.38]:
				box(n, Vector3(length, 0.1, 0.1), Vector3(0, 0.2, sz), Color("8a90a3"))


func _plot(pl: Dictionary) -> void:
	var r: Array = pl["r"]
	var face: String = str(pl.get("face", "s"))
	var n: Node3D = node_at(r, face)
	var wd: Vector2 = local_wd(r, face)
	if full and pl.has("use"):
		var use: String = str(pl["use"])
		box(n, Vector3(wd.x - 0.2, 0.08, wd.y - 0.2), Vector3.ZERO, Color("cfd4dd"))
		var b := Node3D.new()
		n.add_child(b)
		b.position = Vector3(0, 0, -(wd.y - 6.0) / 2.0 + 0.0)
		if Catalog.is_factory(use):
			Build.building(b, use, 8.0, 6.0, int(pl.get("lvl", 3)))
		else:
			_small_building(b, use, wd)
		return
	# Parcela libre: solar de grava con borde blanco discontinuo y número
	box(n, Vector3(wd.x - 0.3, 0.06, wd.y - 0.3), Vector3.ZERO, Color("bfae84") if not pl.has("lock") else Color("a9b98a"))
	for i: int in int(wd.x / 1.0):
		for zz: float in [-wd.y / 2.0 + 0.35, wd.y / 2.0 - 0.35]:
			box(n, Vector3(0.5, 0.03, 0.1), Vector3(-wd.x / 2.0 + 0.6 + i * 1.0, 0.06, zz), Color("ffffff"))
	for i: int in int(wd.y / 1.0):
		for xx: float in [-wd.x / 2.0 + 0.35, wd.x / 2.0 - 0.35]:
			box(n, Vector3(0.1, 0.03, 0.5), Vector3(xx, 0.06, -wd.y / 2.0 + 0.6 + i * 1.0), Color("ffffff"))
	var sign := Node3D.new()
	n.add_child(sign)
	sign.position = Vector3(wd.x / 2.0 - 0.9, 0, wd.y / 2.0 - 0.6)
	box(sign, Vector3(0.08, 1.2, 0.08), Vector3.ZERO, Color("8a5a2b"))
	box(sign, Vector3(1.1, 0.7, 0.06), Vector3(0, 1.0, 0), Color("ffffff") if not pl.has("lock") else Color("ffd6d6"))
	var t := Kit.label3(sign, str(pl.get("n", "")), Vector3(0, 1.35, 0.05), 60, Color("1d2b5e"))
	t.outline_size = 0


# --------------------------------------------------------------------------- edificios pequeños
func _small_building(b: Node3D, use: String, wd: Vector2) -> void:
	match use:
		"almacen":
			box(b, Vector3(7.0, 2.4, 5.2), Vector3(0, 0, 0), Color("c3cad6"))
			box(b, Vector3(7.2, 0.25, 5.4), Vector3(0, 2.4, 0), Color("2f74d8"))
			for i: int in 3:
				box(b, Vector3(1.2, 1.5, 0.08), Vector3(-2.2 + i * 2.2, 0, 2.62), Color("4b5468"))
			_truck(b, Vector3(-2.2, 0, 4.1), PI / 2.0)
			Kit.m3("pallet_stack", b, Vector3(3.2, 0, 3.6), 0.55)
			Kit.label3(b, "ALMACÉN", Vector3(0, 2.0, 2.66), 60, Color("1d2b5e"))
		"taller_mant":
			box(b, Vector3(6.0, 2.2, 4.6), Vector3(-0.6, 0, -0.2), Color("ffe1c2"))
			box(b, Vector3(6.2, 0.25, 4.8), Vector3(-0.6, 2.2, -0.2), Color("ff8c1f"))
			for i: int in 2:
				box(b, Vector3(1.6, 1.6, 0.08), Vector3(-2.2 + i * 2.6, 0, 2.12), Color("4b5468"))
			_van(b, Vector3(3.4, 0, 1.6), 0.0)
			_van(b, Vector3(3.4, 0, 0.2), 0.0)
			var l := Kit.label3(b, "MANTENIMIENTO", Vector3(-0.6, 1.95, 2.16), 46, Color("ffffff"))
			l.outline_modulate = Color("c25b00")
		"oficina":
			box(b, Vector3(4.0, 5.0, 3.6), Vector3(-1.5, 0, -0.4), Color("eaf2ff"))
			for y: int in 5:
				box(b, Vector3(4.04, 0.45, 3.64), Vector3(-1.5, 0.5 + y * 0.95, -0.4), Color("7fc8ff"))
			box(b, Vector3(4.2, 0.3, 3.8), Vector3(-1.5, 5.0, -0.4), Color("1d2b5e"))
			_parking(b, Vector3(2.6, 0, 0), Vector2(3.0, 5.0))
		"parking":
			_parking(b, Vector3.ZERO, Vector2(wd.x - 1.0, wd.y - 1.0))
		_:
			box(b, Vector3(6.0, 2.0, 4.0), Vector3.ZERO, Color("d9dee8"))


func _parking(b: Node3D, at: Vector3, size: Vector2) -> void:
	box(b, Vector3(size.x, 0.05, size.y), at, Color("6b7186"))
	var cols: Array[Color] = [Color("e8494f"), Color("2f74d8"), Color("ffc928"), Color("ffffff"), Color("3fcf5e"), Color("8b3fd1")]
	var rows: int = int(size.y / 1.4)
	for i: int in rows:
		box(b, Vector3(size.x * 0.9, 0.02, 0.06), at + Vector3(0, 0.05, -size.y / 2.0 + (i + 1) * size.y / rows - 0.05), Color("ffffff"))
		if rng.randf() < 0.75:
			_car(b, at + Vector3(rng.randf_range(-0.3, 0.3), 0, -size.y / 2.0 + (i + 0.5) * size.y / rows), PI / 2.0, cols[i % cols.size()])


func _car(b: Node3D, at: Vector3, rot: float, col: Color) -> void:
	var c := Node3D.new()
	b.add_child(c)
	c.position = at
	c.rotation.y = rot
	box(c, Vector3(1.5, 0.35, 0.72), Vector3(0, 0.12, 0), col)
	box(c, Vector3(0.8, 0.3, 0.64), Vector3(-0.1, 0.47, 0), col.lightened(0.2))
	box(c, Vector3(0.82, 0.18, 0.66), Vector3(-0.1, 0.55, 0), Color("a8e4ff"))


func _van(b: Node3D, at: Vector3, rot: float) -> void:
	var c := Node3D.new()
	b.add_child(c)
	c.position = at
	c.rotation.y = rot
	box(c, Vector3(1.7, 0.75, 0.8), Vector3(0, 0.15, 0), Color("ffffff"))
	box(c, Vector3(1.72, 0.14, 0.82), Vector3(0, 0.45, 0), Color("ff8c1f"))
	box(c, Vector3(0.4, 0.4, 0.74), Vector3(0.66, 0.55, 0), Color("a8e4ff"))


func _truck(b: Node3D, at: Vector3, rot: float, cont: String = "") -> void:
	Kit.m3("truck", b, at, 0.42, rot)
	if cont != "":
		var t: Node3D = Kit.m3(cont, b, at + Vector3(0, 0.36, 0).rotated(Vector3.UP, rot), 1.25, rot)
		t.position += Vector3(-0.35, 0, 0).rotated(Vector3.UP, rot)


# --------------------------------------------------------------------------- estructuras grandes
func _structure(s: Dictionary) -> void:
	var r: Array = s["r"]
	var face: String = str(s.get("face", "s"))
	var n: Node3D = node_at(r, face)
	var wd: Vector2 = local_wd(r, face)
	match str(s["t"]):
		"terminal_tren":
			_rail_terminal(n, wd, s)
		"puerto":
			_port(n, wd)
		"barco":
			_ship(n, wd)
		"reciclaje":
			_recycling(n, wd)
		"solar":
			_solar(n, wd)
		"subestacion":
			_substation(n, wd)
		"centro":
			_hub(n, wd)
		"feria":
			_fair(n, wd)
		"mercado":
			_market(n, wd)
		"logistica":
			_logistics(n, wd)
		"parque":
			_park(n, wd)
		"rotonda":
			_roundabout(n, wd)
		"faro":
			Kit.m3("lighthouse", n, Vector3(0, -0.5, 0), 1.6)
		"estacion":
			_station(n, wd)


func _containers(n: Node3D, origin: Vector3, cols: int, rows: int, max_h: int) -> void:
	var names: Array[String] = ["container_red", "container_blue", "container_yellow", "container_green", "container_orange", "container_purple"]
	for i: int in cols:
		for j: int in rows:
			var h: int = rng.randi_range(1, max_h)
			for k: int in h:
				Kit.m3(names[rng.randi_range(0, names.size() - 1)], n, origin + Vector3(i * 2.05, k * 0.67, j * 0.72), 1.6)


func _gantry(parent: Node3D, at: Vector3, span: float, h: float, col: Color) -> void:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = at
	n.rotation.y = PI / 2.0
	at = Vector3.ZERO
	for sx: float in [-span / 2.0, span / 2.0]:
		for sz: float in [-0.9, 0.9]:
			box(n, Vector3(0.3, h, 0.3), at + Vector3(sx, 0, sz), col)
		box(n, Vector3(0.5, 0.3, 2.2), at + Vector3(sx, 0, 0), col.darkened(0.3))
	box(n, Vector3(span + 0.6, 0.45, 0.5), at + Vector3(0, h, -0.6), col)
	box(n, Vector3(span + 0.6, 0.45, 0.5), at + Vector3(0, h, 0.6), col)
	box(n, Vector3(1.2, 0.8, 1.6), at + Vector3(span * 0.15, h - 0.8, 0), Color("f6ead2"))


func _rail_terminal(n: Node3D, wd: Vector2, s: Dictionary) -> void:
	box(n, Vector3(wd.x, 0.06, wd.y), Vector3.ZERO, Color("c9ccd2"))
	# Tren de mercancías en la vía de carga (eje x local)
	var tz: float = float(s.get("track_z", 0.0))
	var train := Node3D.new()
	n.add_child(train)
	train.position = Vector3(-wd.x / 2.0 + 3.0, 0.2, tz)
	box(train, Vector3(3.0, 1.5, 1.3), Vector3(0, 0.2, 0), Color("e8494f"))
	box(train, Vector3(1.0, 0.6, 1.2), Vector3(-0.8, 1.7, 0), Color("2b2e3b"))
	box(train, Vector3(3.05, 0.2, 1.35), Vector3(0, 1.0, 0), Color("ffc928"))
	var cont: Array[String] = ["container_blue", "container_orange", "container_green", "container_red", "container_yellow", "container_purple"]
	for i: int in int((wd.x - 8.0) / 2.6):
		var wx: float = 2.9 + i * 2.6
		box(train, Vector3(2.4, 0.25, 1.1), Vector3(wx, 0.3, 0), Color("4b5468"))
		if i % 4 != 3:
			Kit.m3(cont[i % cont.size()], train, Vector3(wx, 0.55, 0), 1.6)
	# Grúas pórtico sobre las vías y patio de contenedores
	_gantry(n, Vector3(-wd.x * 0.1, 0, tz - 1.0), 7.5, 4.2, Color("ffc928"))
	_gantry(n, Vector3(wd.x * 0.25, 0, tz - 1.0), 7.5, 4.2, Color("ffc928"))
	_containers(n, Vector3(-wd.x / 2.0 + 2.0, 0.06, -wd.y / 2.0 + 1.0), int((wd.x - 6.0) / 2.05), 3, 3)
	# Oficina de la terminal
	box(n, Vector3(3.0, 2.0, 2.2), Vector3(wd.x / 2.0 - 2.2, 0, -wd.y / 2.0 + 1.8), Color("f6ead2"))
	box(n, Vector3(3.2, 0.25, 2.4), Vector3(wd.x / 2.0 - 2.2, 2.0, -wd.y / 2.0 + 1.8), Color("e8494f"))
	var l := Kit.label3(n, "TERMINAL FERROVIARIA", Vector3(0, 6.0, -wd.y / 2.0 + 0.6), 90, Color("ffffff"))
	l.outline_size = 22
	l.outline_modulate = Color("1d2b5e")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_truck(n, Vector3(wd.x * 0.35, 0.06, tz - 2.8), 0.0, "container_blue")
	_truck(n, Vector3(-wd.x * 0.25, 0.06, tz - 2.8), PI, "container_red")


func _port(n: Node3D, wd: Vector2) -> void:
	# Explanada del puerto; el muelle está en +z local (hacia el mar)
	box(n, Vector3(wd.x, 0.1, wd.y), Vector3.ZERO, Color("bcc2cc"))
	for i: int in 2:
		var gx: float = -wd.x * 0.25 + i * wd.x * 0.42
		var c := Node3D.new()
		n.add_child(c)
		c.position = Vector3(gx, 0, wd.y / 2.0 - 1.6)
		for sx: float in [-1.4, 1.4]:
			for sz: float in [-1.2, 1.2]:
				box(c, Vector3(0.35, 6.0, 0.35), Vector3(sx, 0, sz), Color("e8494f"))
		box(c, Vector3(3.4, 0.5, 3.0), Vector3(0, 6.0, 0), Color("e8494f"))
		box(c, Vector3(0.7, 0.5, 14.0), Vector3(0, 6.6, 3.0), Color("ffc928"))
		box(c, Vector3(1.4, 1.0, 1.4), Vector3(0, 5.2, 1.6), Color("f6ead2"))
		box(c, Vector3(0.6, 1.4, 0.6), Vector3(0, 7.1, -2.6), Color("9aa3b8"))
	_containers(n, Vector3(-wd.x / 2.0 + 1.6, 0.1, -wd.y / 2.0 + 1.0), int((wd.x - 4.0) / 2.05), 4, 3)
	for i: int in int(wd.x / 3.0):
		Kit.m3("bollard", n, Vector3(-wd.x / 2.0 + 1.0 + i * 3.0, 0.1, wd.y / 2.0 - 0.3), 1.3)
	_truck(n, Vector3(-wd.x * 0.1, 0.1, wd.y / 2.0 - 3.4), 0.0, "container_yellow")
	_truck(n, Vector3(wd.x * 0.3, 0.1, wd.y / 2.0 - 3.4), PI, "container_green")
	Kit.m3("forklift", n, Vector3(wd.x * 0.1, 0.1, 0.6), 0.55, 0.8)
	var l := Kit.label3(n, "PUERTO", Vector3(0, 8.5, 0), 110, Color("ffffff"))
	l.outline_size = 22
	l.outline_modulate = Color("1d2b5e")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED


func _ship(n: Node3D, wd: Vector2) -> void:
	# Portacontenedores amarrado (eslora en x local)
	var L: float = wd.x
	var B: float = minf(wd.y, 5.0)
	box(n, Vector3(L, 1.6, B), Vector3(0, -1.8, 0), Color("1d3f8c"))
	box(n, Vector3(L + 0.04, 0.35, B + 0.04), Vector3(0, -0.55, 0), Color("e8494f"))
	var bow := Kit.box3(n, Vector3(B * 0.72, 1.6, B * 0.72), Vector3(L / 2.0, -1.0, 0), Color("1d3f8c"))
	bow.rotation.y = PI / 4.0
	bow.scale = Vector3(1.0, 1.0, 1.0)
	box(n, Vector3(L, 0.1, B - 0.2), Vector3(0, -0.2, 0), Color("c9ced8"))
	box(n, Vector3(2.2, 2.6, B - 0.6), Vector3(-L / 2.0 + 1.6, -0.2, 0), Color("ffffff"))
	box(n, Vector3(2.4, 0.4, B - 0.4), Vector3(-L / 2.0 + 1.6, 2.4, 0), Color("1d2b5e"))
	box(n, Vector3(0.6, 1.2, 0.6), Vector3(-L / 2.0 + 1.2, 2.8, 0), Color("ffc928"))
	var names: Array[String] = ["container_red", "container_blue", "container_yellow", "container_green", "container_orange", "container_purple"]
	for i: int in int((L - 5.0) / 2.05):
		for j: int in int((B - 0.8) / 0.72):
			for k: int in rng.randi_range(1, 3):
				Kit.m3(names[(i * 3 + j + k) % names.size()], n, Vector3(-L / 2.0 + 3.8 + i * 2.05, -0.1 + k * 0.67, -B / 2.0 + 0.75 + j * 0.72), 1.6)


func _recycling(n: Node3D, wd: Vector2) -> void:
	box(n, Vector3(wd.x, 0.08, wd.y), Vector3.ZERO, Color("cfd8c4"))
	box(n, Vector3(wd.x * 0.5, 2.6, wd.y * 0.5), Vector3(-wd.x * 0.2, 0.08, -wd.y * 0.15), Color("bdf0c8"))
	box(n, Vector3(wd.x * 0.52, 0.3, wd.y * 0.52), Vector3(-wd.x * 0.2, 2.68, -wd.y * 0.15), Color("25934a"))
	var l := Kit.label3(n, "♻ RECICLAJE", Vector3(-wd.x * 0.2, 2.2, -wd.y * 0.15 + wd.y * 0.25 + 0.05), 70, Color("ffffff"))
	l.outline_modulate = Color("1b6b35")
	cyl(n, 0.9, 4.0, Vector3(wd.x * 0.3, 0.08, -wd.y * 0.3), Color("3fcf5e"))
	cyl(n, 0.9, 4.0, Vector3(wd.x * 0.3, 0.08, -wd.y * 0.05), Color("2f8cff"))
	for i: int in 4:
		Kit.m3(["wheelie_green", "wheelie_yellow", "wheelie_blue", "wheelie_red"][i], n, Vector3(-wd.x * 0.4 + i * 1.0, 0.08, wd.y * 0.32), 0.8)
	for i: int in 3:
		var pile := cyl(n, 1.2, 1.0, Vector3(wd.x * 0.1 + i * 2.2, 0.08, wd.y * 0.25), [Color("c9a46a"), Color("8fb3d9"), Color("9a8f7a")][i], 0.1, 10)
		pile.scale = Vector3(1, 1, 0.8)
	_truck(n, Vector3(wd.x * 0.3, 0.08, wd.y * 0.4 - 0.8), 0.0)


func cyl(n: Node3D, r: float, h: float, pos: Vector3, col: Color, top: float = -1.0, seg: int = 14) -> MeshInstance3D:
	return Build.cyl(n, r, h, pos, col, top, seg)


func _solar(n: Node3D, wd: Vector2) -> void:
	box(n, Vector3(wd.x, 0.05, wd.y), Vector3.ZERO, Color("a6d987"))
	var rows: int = int(wd.y / 1.8)
	var cols: int = int(wd.x / 2.6)
	for i: int in rows:
		for j: int in cols:
			var p := Kit.box3(n, Vector3(2.3, 0.06, 1.2), Vector3(-wd.x / 2.0 + 1.4 + j * 2.6, 0.7, -wd.y / 2.0 + 0.9 + i * 1.8), Color("1d3f8c"))
			p.rotation.x = -0.45
			box(n, Vector3(0.08, 0.5, 0.08), Vector3(-wd.x / 2.0 + 1.4 + j * 2.6, 0.05, -wd.y / 2.0 + 0.9 + i * 1.8), Color("8a94a8"))


func _substation(n: Node3D, wd: Vector2) -> void:
	box(n, Vector3(wd.x - 0.4, 0.06, wd.y - 0.4), Vector3.ZERO, Color("b8bfcc"))
	for i: int in 3:
		box(n, Vector3(1.2, 1.4, 1.0), Vector3(-wd.x / 2.0 + 1.6 + i * 2.0, 0.06, -0.6), Color("7c8798"))
		for k: int in 3:
			cyl(n, 0.07, 0.6, Vector3(-wd.x / 2.0 + 1.2 + i * 2.0 + k * 0.4, 1.46, -0.6), Color("f2f4f8"))
	for a: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		box(n, Vector3(0.06, 0.9, 0.06), Vector3(a.x * (wd.x / 2.0 - 0.3), 0.06, a.y * (wd.y / 2.0 - 0.3)), Color("ffc928"))
	for side: float in [-1.0, 1.0]:
		box(n, Vector3(wd.x - 0.6, 0.06, 0.06), Vector3(0, 0.9, side * (wd.y / 2.0 - 0.3)), Color("ffc928"))
	_pylon(n, Vector3(wd.x / 2.0 - 1.0, 0, wd.y / 2.0 - 1.2))
	var l := Kit.label3(n, "⚡", Vector3(0, 3.0, 0), 160, Color("ffd21f"))
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.outline_size = 20
	l.outline_modulate = Color("2b2e3b")


func _pylon(n: Node3D, at: Vector3) -> void:
	for a: Vector2 in [Vector2(-0.4, -0.4), Vector2(0.4, -0.4), Vector2(-0.4, 0.4), Vector2(0.4, 0.4)]:
		var leg := Kit.box3(n, Vector3(0.08, 6.0, 0.08), at + Vector3(a.x * 0.5, 3.0, a.y * 0.5), Color("8a94a8"))
		leg.rotation = Vector3(-a.y * 0.12, 0, a.x * 0.12)
	for y: float in [4.6, 5.6]:
		box(n, Vector3(2.4, 0.08, 0.1), at + Vector3(0, y, 0), Color("8a94a8"))


func _hub(n: Node3D, wd: Vector2) -> void:
	# Plaza con oficina central (torre), fuente, césped, árboles, bancos y banderas
	box(n, Vector3(wd.x, 0.08, wd.y), Vector3.ZERO, Color("e3d6b8"))
	for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		var c := Vector3(q.x * wd.x * 0.25, 0.08, q.y * wd.y * 0.25)
		box(n, Vector3(wd.x * 0.36, 0.1, wd.y * 0.32), c, Color("7fcc5a"))
		box(n, Vector3(wd.x * 0.38, 0.14, 0.12), c + Vector3(0, 0, wd.y * 0.16), Color("ffffff"))
		for t: int in 3:
			Kit.m3("tree", n, c + Vector3(-wd.x * 0.12 + t * wd.x * 0.12, 0.1, -wd.y * 0.08 * (1 if t % 2 == 0 else -1)), 1.0, t * 1.3)
	var tx: float = -wd.x * 0.25
	var tz: float = -wd.y * 0.25
	box(n, Vector3(4.6, 8.5, 4.0), Vector3(tx, 0.08, tz), Color("eaf2ff"))
	for y: int in 8:
		box(n, Vector3(4.64, 0.55, 4.04), Vector3(tx, 0.6 + y * 1.0, tz), Color("5aaef0"))
	box(n, Vector3(4.8, 0.4, 4.2), Vector3(tx, 8.58, tz), Color("1d2b5e"))
	box(n, Vector3(1.6, 1.2, 0.1), Vector3(tx, 0.08, tz + 2.02), Color("4b5468"))
	var l := Kit.label3(n, "OFICINA CENTRAL", Vector3(tx, 10.0, tz), 80, Color("ffffff"))
	l.outline_size = 20
	l.outline_modulate = Color("1d2b5e")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	cyl(n, 1.5, 0.45, Vector3(0, 0.08, 0), Color("c3c9d4"), -1.0, 20)
	cyl(n, 1.3, 0.06, Vector3(0, 0.5, 0), Color("4fc3ff"), -1.0, 20)
	cyl(n, 0.25, 1.4, Vector3(0, 0.5, 0), Color("eef1f8"), 0.1, 8)
	var flags: Array[Color] = [Color("e8494f"), Color("ffc928"), Color("2f74d8"), Color("3fcf5e")]
	for i: int in 4:
		var fx: float = -1.8 + i * 1.2
		cyl(n, 0.05, 3.2, Vector3(fx, 0.08, -2.4), Color("eef1f8"), -1.0, 6)
		box(n, Vector3(0.9, 0.55, 0.04), Vector3(fx + 0.47, 2.6, -2.4), flags[i])
	for i: int in 3:
		box(n, Vector3(1.0, 0.25, 0.35), Vector3(-1.2 + i * 1.2, 0.08, 2.0), Color("b07a45"))


func _fair(n: Node3D, wd: Vector2) -> void:
	# Feria semanal de proveedores: carpas de colores, casetas, arco de entrada y banderolas
	box(n, Vector3(wd.x, 0.08, wd.y), Vector3.ZERO, Color("f3e6c9"))
	var cols: Array[Color] = [Color("e8494f"), Color("2f74d8"), Color("3fcf5e"), Color("ff9f1c"), Color("a65be0"), Color("ffc928")]
	var big := Vector3(-wd.x * 0.18, 0.08, -wd.y * 0.12)
	box(n, Vector3(wd.x * 0.42, 1.6, wd.y * 0.42), big, Color("ffffff"))
	var roof := cyl(n, wd.x * 0.3, 2.2, big + Vector3(0, 1.6, 0), Color("e8494f"), 0.05, 4)
	roof.rotation.y = PI / 4.0
	roof.scale = Vector3(1.0, 1.0, wd.y / wd.x)
	cyl(n, 0.05, 1.2, big + Vector3(0, 3.8, 0), Color("ffffff"), -1.0, 6)
	box(n, Vector3(0.7, 0.4, 0.03), big + Vector3(0.36, 4.6, 0), Color("ffc928"))
	var k: int = 0
	for j: int in 2:
		for i: int in 3:
			var p := Vector3(wd.x * 0.12 + i * wd.x * 0.12, 0.08, -wd.y * 0.28 + j * wd.y * 0.3)
			box(n, Vector3(1.6, 1.0, 1.6), p, Color("ffffff"))
			var tr := cyl(n, 1.25, 1.0, p + Vector3(0, 1.0, 0), cols[k % cols.size()], 0.05, 4)
			tr.rotation.y = PI / 4.0
			k += 1
	for px: float in [-wd.x / 2.0 + 0.5, wd.x / 2.0 - 0.5]:
		box(n, Vector3(0.3, 3.4, 0.3), Vector3(px, 0.08, wd.y / 2.0 - 0.4), Color("e8494f"))
	box(n, Vector3(wd.x - 0.4, 0.8, 0.18), Vector3(0, 3.0, wd.y / 2.0 - 0.4), Color("ffc928"))
	var l := Kit.label3(n, "FERIA DE PROVEEDORES", Vector3(0, 3.4, wd.y / 2.0 - 0.28), 64, Color("e8494f"))
	l.outline_modulate = Color("ffffff")
	for i: int in int(wd.x / 1.2):
		var f := Kit.box3(n, Vector3(0.4, 0.4, 0.03), Vector3(-wd.x / 2.0 + 0.8 + i * 1.2, 3.0, -wd.y / 2.0 + 0.3), cols[i % cols.size()])
		f.rotation.z = PI / 4.0
	for i: int in 4:
		Kit.m3("worker_idle" if i % 2 == 0 else "worker_tablet", n, Vector3(-1.0 + i * 1.3, 0.08, wd.y * 0.25), 0.8, i * 0.9)


func _market(n: Node3D, wd: Vector2) -> void:
	box(n, Vector3(wd.x, 0.08, wd.y), Vector3.ZERO, Color("eadfc8"))
	box(n, Vector3(wd.x - 1.6, 2.2, wd.y - 2.2), Vector3(0, 0.08, -0.5), Color("ffe9c7"))
	for sgn: float in [-1.0, 1.0]:
		var r := Kit.box3(n, Vector3(wd.x - 1.2, 0.2, (wd.y - 2.0) / 2.0 + 0.4), Vector3(0, 2.75, -0.5 + sgn * (wd.y - 2.0) / 4.0), Color("2f9e8f"))
		r.rotation.x = sgn * 0.42
	var l := Kit.label3(n, "MERCADO · JUGADORES", Vector3(0, 1.9, wd.y / 2.0 - 1.58), 50, Color("ffffff"))
	l.outline_modulate = Color("1f6e64")
	for i: int in 4:
		_car(n, Vector3(-wd.x / 2.0 + 1.4 + i * 1.6, 0.08, wd.y / 2.0 - 0.6), PI / 2.0, [Color("e8494f"), Color("ffffff"), Color("2f74d8"), Color("ffc928")][i])


func _logistics(n: Node3D, wd: Vector2) -> void:
	box(n, Vector3(wd.x, 0.08, wd.y), Vector3.ZERO, Color("c9ccd2"))
	box(n, Vector3(wd.x - 1.0, 2.8, wd.y * 0.55), Vector3(0, 0.08, -wd.y * 0.2), Color("dfe6f0"))
	box(n, Vector3(wd.x - 0.8, 0.3, wd.y * 0.55 + 0.2), Vector3(0, 2.88, -wd.y * 0.2), Color("ff8c1f"))
	var docks: int = int((wd.x - 2.0) / 1.6)
	for i: int in docks:
		var x: float = -wd.x / 2.0 + 1.6 + i * 1.6
		box(n, Vector3(1.1, 1.4, 0.08), Vector3(x, 0.08, -wd.y * 0.2 + wd.y * 0.275 + 0.02), Color("4b5468"))
		if i % 2 == 0:
			_truck(n, Vector3(x, 0.08, -wd.y * 0.2 + wd.y * 0.275 + 1.4), -PI / 2.0)
	var l := Kit.label3(n, "CENTRO LOGÍSTICO", Vector3(0, 2.3, -wd.y * 0.2 + wd.y * 0.275 + 0.06), 60, Color("ffffff"))
	l.outline_modulate = Color("b35a00")


func _park(n: Node3D, wd: Vector2) -> void:
	box(n, Vector3(wd.x, 0.05, wd.y), Vector3.ZERO, Color("7fcc5a"))
	box(n, Vector3(wd.x, 0.06, 0.8), Vector3.ZERO, Color("e8d9b5"))
	box(n, Vector3(0.8, 0.06, wd.y), Vector3.ZERO, Color("e8d9b5"))
	for i: int in int(wd.x * wd.y / 14.0):
		var p := Vector3(rng.randf_range(-wd.x / 2.0 + 0.8, wd.x / 2.0 - 0.8), 0.05, rng.randf_range(-wd.y / 2.0 + 0.8, wd.y / 2.0 - 0.8))
		if absf(p.x) > 0.9 and absf(p.z) > 0.9:
			Kit.m3("tree", n, p, rng.randf_range(0.8, 1.1), rng.randf() * TAU)


func _roundabout(n: Node3D, wd: Vector2) -> void:
	cyl(n, wd.x * 0.32, 0.3, Vector3.ZERO, Color("7fcc5a"), -1.0, 24)
	cyl(n, wd.x * 0.34, 0.25, Vector3.ZERO, Color("d6dae3"), -1.0, 24)
	Kit.m3("tree", n, Vector3(0, 0.3, 0), 1.3)


func _station(n: Node3D, wd: Vector2) -> void:
	box(n, Vector3(wd.x, 0.5, wd.y * 0.4), Vector3(0, 0, wd.y * 0.25), Color("c3c9d4"))
	box(n, Vector3(wd.x * 0.6, 2.6, wd.y * 0.45), Vector3(0, 0, -wd.y * 0.22), Color("f6ead2"))
	box(n, Vector3(wd.x * 0.64, 0.35, wd.y * 0.5), Vector3(0, 2.6, -wd.y * 0.22), Color("e8494f"))


func _traffic(p: Dictionary) -> void:
	for v: Array in p.get("trucks", []):
		var c := Vector2(v[0], v[1])
		var rot: float = float(v[2]) * PI / 2.0
		var cont: String = str(v[3]) if v.size() > 3 else ""
		_truck(root, wpos(c), rot, cont)
	for v: Array in p.get("cars", []):
		_car(root, wpos(Vector2(v[0], v[1])), float(v[2]) * PI / 2.0, Color(str(v[3])) if v.size() > 3 else Color("e8494f"))


# =========================================================================== PROPUESTAS
## A · Polígono en cuadrícula: manzanas de 10x8 con 4 parcelas cada una, autovía arriba,
## avenida del puerto, centro de negocios en el cruce central, terminal de tren y puerto.
func layout_a() -> Dictionary:
	var roads: Array = [
		{"r": [0, 0, 48, 3], "k": "hw"},
		{"r": [0, 3, 48, 2]}, {"r": [0, 13, 38, 2]}, {"r": [0, 23, 48, 2]}, {"r": [0, 33, 48, 2]},
		{"r": [0, 3, 2, 37]}, {"r": [12, 0, 2, 40]}, {"r": [24, 3, 2, 37]}, {"r": [36, 0, 2, 40]},
	]
	var plots: Array = []
	var n: int = 1
	var blocks: Array = [[2, 5], [14, 5], [26, 5], [2, 25], [14, 25], [26, 25], [38, 25]]
	var uses: Array = ["alimentacion", "golosinas", "jugueteria", "almacen", "alimentacion", "limpieza", "papeleria", "textil",
		"golosinas", "almacen", "quimica", "metalurgia", "jugueteria", "taller_mant", "parking", "electronica",
		"alimentacion", "golosinas", "oficina", "almacen", "jugueteria", "textil", "almacen", "parking",
		"papeleria", "limpieza", "golosinas", "alimentacion", "almacen", "taller_mant", "parking", "jugueteria"]
	var lvls: Array = [6, 5, 3, 1, 4, 2, 3, 1, 3, 1, 2, 1, 5, 1, 1, 1, 2, 4, 1, 1, 6, 3, 1, 1, 2, 1, 3, 5, 1, 1, 1, 2]
	for bi: int in blocks.size():
		var b: Array = blocks[bi]
		for k: int in 4:
			var x: int = int(b[0]) + (k % 2) * 5
			var y: int = int(b[1]) + (k / 2) * 4
			var idx: int = bi * 4 + k
			var pl: Dictionary = {"r": [x, y, 5, 4], "face": "n" if k < 2 else "s", "n": n, "use": uses[idx], "lvl": lvls[idx]}
			if bi <= 3:
				pl["lock"] = true
			plots.append(pl)
			n += 1
	return {
		"id": "A", "sea_y": 41, "focus": [25, 24],
		"zones": [
			{"r": [14, 15, 22, 18], "color": "9fd96f"},
			{"r": [2, 5, 34, 8], "color": "a9d77f", "name": "Zona Norte", "lock": 8},
			{"r": [2, 15, 10, 18], "color": "a9d77f", "name": "Zona Oeste", "lock": 12},
			{"r": [38, 5, 10, 18], "color": "b4c79a", "name": "Terminal", "lock": 15},
			{"r": [2, 35, 46, 6], "color": "b9c2c9", "name": "Puerto", "lock": 10},
		],
		"roads": roads,
		"rails": [{"r": [41, 0, 2, 23]}, {"r": [44, 0, 2, 23]}],
		"plots": plots,
		"trees": [[2, 35, 10, 5], [14, 16, 1, 6], [38, 23, 10, 1]],
		"build": [
			{"t": "centro", "r": [14, 15, 10, 8]},
			{"t": "feria", "r": [26, 15, 10, 8]},
			{"t": "terminal_tren", "r": [38, 5, 10, 18], "face": "e", "track_z": -1.0},
			{"t": "parque", "r": [26, 35, 0, 0]},
			{"t": "puerto", "r": [14, 35, 34, 6]},
			{"t": "barco", "r": [20, 42, 22, 3]},
			{"t": "reciclaje", "r": [2, 35, 10, 6]},
			{"t": "solar", "r": [2, 15, 10, 4]},
			{"t": "subestacion", "r": [2, 19, 5, 4]},
			{"t": "parque", "r": [7, 19, 5, 4]},
		],
		"trucks": [[12.5, 8, 1], [13.5, 18, 3, "container_red"], [20, 13.5, 0], [30, 14.5, 2], [24.5, 29, 1, "container_blue"],
			[25.5, 36, 3], [36.5, 10, 1], [5, 3.5, 0], [40, 1, 2, "container_green"], [8, 2, 0], [30, 34, 0, "container_orange"]],
		"cars": [[16, 23.5, 0, "ffffff"], [33, 24.5, 2, "2f74d8"], [0.5, 30, 1, "ffc928"], [37.5, 30, 3, "e8494f"]],
		"labels": [[24, 1.5, "AUTOVÍA (llegan los proveedores)", 110], [19, 19, "CENTRO DE\nNEGOCIOS"], [31, 19, "FERIA"], [43, 14, "TERMINAL\nTREN"],
			[30, 38, "PUERTO"], [7, 38, "RECICLAJE"], [7, 17, "ENERGÍA"], [19, 9, "Zona Norte · Nv 8", 110], [7, 29, "Oeste\nNv 12", 110],
			[31, 29, "Fábricas · Nv 1", 110], [25, 31, "Av.\npuerto", 90]],
	}


## B · Corredor logístico: una espina (bulevar) de la autovía al puerto. Entrada arriba (feria y
## almacenes), producción en medio, salida abajo (terminal intermodal tren-barco-camión).
func layout_b() -> Dictionary:
	var roads: Array = [
		{"r": [0, 0, 48, 3], "k": "hw"},
		{"r": [22, 3, 4, 37], "k": "av"},
		{"r": [26, 8, 22, 2]}, {"r": [26, 18, 22, 2]}, {"r": [26, 28, 22, 2]},
		{"r": [2, 13, 20, 2]}, {"r": [2, 23, 20, 2]},
		{"r": [0, 3, 2, 37]},
		{"r": [2, 35, 20, 2]},
	]
	var plots: Array = []
	var n: int = 1
	var uses_r: Array = ["alimentacion", "golosinas", "jugueteria", "limpieza", "alimentacion", "papeleria", "textil", "golosinas",
		"jugueteria", "almacen", "alimentacion", "quimica", "golosinas", "metalurgia", "taller_mant", "electronica",
		"almacen", "jugueteria", "parking", "papeleria"]
	var lv_r: Array = [6, 5, 4, 2, 3, 1, 2, 3, 5, 1, 2, 1, 3, 1, 1, 1, 1, 6, 1, 2]
	var k: int = 0
	for row: Array in [[10, "n"], [14, "s"], [20, "n"], [24, "s"], [30, "n"]]:
		for i: int in 4:
			var pl: Dictionary = {"r": [27 + i * 5, int(row[0]), 5, 4], "face": row[1], "n": n, "use": uses_r[k], "lvl": lv_r[k]}
			if int(row[0]) >= 24:
				pl["lock"] = true
			plots.append(pl)
			n += 1
			k += 1
	for row: Array in [[15, "n"], [19, "s"]]:
		for i: int in 3:
			plots.append({"r": [2 + i * 5, int(row[0]), 5, 4], "face": row[1], "n": n, "use": ["almacen", "golosinas", "jugueteria", "alimentacion", "taller_mant", "parking"][n % 6], "lvl": 1 + n % 5, "lock": true})
			n += 1
	return {
		"id": "B", "sea_y": 41, "focus": [24, 18],
		"zones": [
			{"r": [26, 3, 22, 5], "color": "e8d9a8"},
			{"r": [2, 3, 20, 10], "color": "e8d9a8"},
			{"r": [26, 10, 22, 18], "color": "9fd96f"},
			{"r": [2, 15, 20, 8], "color": "a9d77f", "name": "Oeste", "lock": 8},
			{"r": [26, 30, 22, 4], "color": "a9d77f", "name": "Sur", "lock": 12},
			{"r": [2, 25, 20, 16], "color": "b9c2c9", "name": "Intermodal", "lock": 15},
			{"r": [26, 34, 22, 7], "color": "b9c2c9", "name": "Puerto", "lock": 10},
		],
		"roads": roads,
		"rails": [{"r": [18, 0, 2, 31]}, {"r": [6, 27, 12, 1]}, {"r": [6, 30, 12, 1]}],
		"plots": plots,
		"trees": [[23.6, 4, 0.8, 35], [2, 37, 20, 4]],
		"build": [
			{"t": "feria", "r": [27, 3, 10, 5]},
			{"t": "mercado", "r": [37, 3, 10, 5]},
			{"t": "centro", "r": [8, 3, 10, 10]},
			{"t": "solar", "r": [2, 3, 6, 6]},
			{"t": "subestacion", "r": [2, 9, 6, 4]},
			{"t": "terminal_tren", "r": [4, 25, 14, 10], "track_z": 1.0},
			{"t": "reciclaje", "r": [2, 37, 10, 4]},
			{"t": "logistica", "r": [12, 37, 10, 4]},
			{"t": "puerto", "r": [26, 34, 22, 7]},
			{"t": "barco", "r": [24, 42, 22, 3]},
		],
		"trucks": [[22.5, 6, 1], [25.5, 20, 3, "container_blue"], [23, 32, 1, "container_red"], [30, 8.5, 0], [40, 19.5, 2],
			[35, 29.5, 0, "container_yellow"], [10, 1, 0], [30, 2, 2], [12, 13.5, 2], [12, 36, 0, "container_green"]],
		"cars": [[24.5, 12, 3, "ffffff"], [22.5, 26, 1, "2f74d8"], [44, 9, 2, "ffc928"]],
		"labels": [[24, 1.5, "AUTOVÍA", 110], [32, 5.5, "FERIA", 120], [42, 5.5, "MERCADO", 120], [13, 9, "NEGOCIOS", 120],
			[5, 11, "ENERGÍA", 90], [36, 16, "PRODUCCIÓN · Nv 1"], [12, 19, "Oeste · Nv 8", 110], [12, 30, "TERMINAL\nINTERMODAL"],
			[37, 37, "PUERTO"], [24, 22, "BULEVAR", 100], [7, 39, "RECICLAJE", 100], [17, 39, "LOGÍSTICA", 100]],
	}


## C · Distritos con plaza central: rotonda y plaza (oficina central, feria y mercado) en el centro;
## cuatro avenidas a cuatro distritos temáticos que se desbloquean por nivel.
func layout_c() -> Dictionary:
	var roads: Array = [
		{"r": [0, 0, 48, 3], "k": "hw"},
		{"r": [18, 13, 12, 2]}, {"r": [18, 25, 12, 2]}, {"r": [18, 13, 2, 14]}, {"r": [28, 13, 2, 14]},
		{"r": [23, 3, 2, 10], "k": "av"}, {"r": [23, 27, 2, 13], "k": "av"},
		{"r": [0, 19, 18, 2], "k": "av"}, {"r": [30, 19, 18, 2], "k": "av"},
		{"r": [3, 8, 20, 2]}, {"r": [25, 8, 20, 2]},
		{"r": [25, 32, 21, 2]},
	]
	var plots: Array = []
	var n: int = 1
	var nw: Array = ["alimentacion", "golosinas", "alimentacion", "golosinas", "almacen", "jugueteria", "alimentacion", "golosinas"]
	var lv: Array = [6, 5, 3, 2, 1, 4, 1, 3]
	for i: int in 4:
		plots.append({"r": [3 + i * 5, 4, 5, 4], "face": "s", "n": n, "use": nw[i], "lvl": lv[i]})
		n += 1
		plots.append({"r": [3 + i * 5, 10, 5, 3], "face": "n", "n": n, "use": "parking" if i == 3 else "almacen", "lvl": 1})
		n += 1
	var ne: Array = ["quimica", "metalurgia", "electronica", "tecnologia"]
	for i: int in 4:
		plots.append({"r": [25 + i * 5, 4, 5, 4], "face": "s", "n": n, "use": ne[i], "lvl": 1, "lock": true})
		n += 1
		plots.append({"r": [25 + i * 5, 10, 5, 3], "face": "n", "n": n, "use": "almacen", "lvl": 1, "lock": true})
		n += 1
	var w: Array = ["jugueteria", "papeleria", "textil"]
	for i: int in 3:
		plots.append({"r": [2 + i * 5, 15, 5, 4], "face": "s", "n": n, "use": w[i], "lvl": [4, 2, 1][i]})
		n += 1
		plots.append({"r": [31 + i * 5, 15, 5, 4], "face": "s", "n": n, "use": ["limpieza", "jugueteria", "taller_mant"][i], "lvl": [2, 6, 1][i]})
		n += 1
		plots.append({"r": [31 + i * 5, 21, 5, 4], "face": "n", "n": n, "use": ["almacen", "parking", "oficina"][i], "lvl": 1})
		n += 1
	return {
		"id": "C", "sea_y": 41, "focus": [24, 20],
		"zones": [
			{"r": [3, 3, 20, 10], "color": "f4c8b8", "name": "Distrito Alimentario"},
			{"r": [25, 3, 20, 10], "color": "c9c3e8", "name": "Distrito Industrial", "lock": 15},
			{"r": [2, 15, 16, 4], "color": "bfe0f5"},
			{"r": [30, 15, 16, 10], "color": "bfe0f5"},
			{"r": [2, 21, 16, 20], "color": "a7e08a", "name": "Distrito Verde", "lock": 8},
			{"r": [30, 25, 18, 16], "color": "b9c2c9", "name": "Distrito Logístico", "lock": 10},
			{"r": [20, 15, 8, 10], "color": "eadfc8"},
		],
		"roads": roads,
		"rails": [{"r": [30, 35, 18, 2]}, {"r": [36, 37, 12, 1]}],
		"plots": plots,
		"trees": [[2, 34, 16, 6], [20, 27, 3, 12], [25, 27, 3, 5]],
		"build": [
			{"t": "centro", "r": [20, 15, 8, 5]},
			{"t": "feria", "r": [20, 20, 8, 5]},
			{"t": "reciclaje", "r": [2, 21, 9, 6]},
			{"t": "solar", "r": [11, 21, 7, 6]},
			{"t": "subestacion", "r": [2, 27, 6, 4]},
			{"t": "parque", "r": [8, 27, 10, 7]},
			{"t": "mercado", "r": [30, 27, 8, 5]},
			{"t": "logistica", "r": [38, 27, 10, 5]},
			{"t": "terminal_tren", "r": [30, 34, 18, 4], "track_z": 1.0},
			{"t": "puerto", "r": [25, 38, 23, 3]},
			{"t": "barco", "r": [27, 42, 20, 3]},
			{"t": "faro", "r": [2, 42, 1, 1]},
		],
		"trucks": [[23.5, 6, 1], [24.5, 33, 3, "container_blue"], [12, 19.5, 0], [38, 20.5, 2, "container_red"], [19, 13.5, 0],
			[29, 20, 1], [10, 8.5, 0], [40, 32.5, 2, "container_yellow"], [30, 1, 2], [6, 2, 0]],
		"cars": [[18.5, 22, 1, "ffffff"], [29.5, 16, 3, "2f74d8"], [26, 25.5, 0, "ffc928"]],
		"labels": [[24, 1.5, "AUTOVÍA", 110], [13, 6, "ALIMENTARIO\nNv 1"], [35, 6, "INDUSTRIAL\nNv 15"], [24, 20, "PLAZA", 120],
			[10, 30, "VERDE\nNv 8"], [39, 30, "LOGÍSTICO\nNv 10"], [10, 17, "Ligera", 100], [38, 17, "Ligera", 100], [39, 36, "TREN", 100], [36, 39.5, "PUERTO", 100]],
	}
