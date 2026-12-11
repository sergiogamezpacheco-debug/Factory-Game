extends Node
## Genera las capturas de diseño: godot --rendering-driver opengl3 res://mockups/shots.tscn
## Variable de entorno SHOT=nombre para generar solo una.

const OUT: String = "res://test_output/mockups"
const SHOTS: Array[String] = ["clasificacion", "reciclaje", "empaquetado", "fabrica", "puestos"]

var cam: Camera3D
var ui: Control
var plates: Array = []


func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	DirAccess.make_dir_recursive_absolute(OUT)
	var only: String = OS.get_environment("SHOT")
	for shot: String in SHOTS:
		if only != "" and not only.split(",").has(shot):
			continue
		var root := Node3D.new()
		add_child(root)
		var layer := CanvasLayer.new()
		root.add_child(layer)
		ui = Control.new()
		ui.size = Vector2(720, 1280)
		ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(ui)
		call("build_" + shot, root)
		for i: int in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OUT, shot])
		print("captura ", shot)
		root.queue_free()
		await get_tree().process_frame
	get_tree().quit()


func sp(p: Vector3) -> Vector2:
	return cam.unproject_position(p)


# ---------------------------------------------------------------- interior común
func hall(root: Node3D, left: String, right: String) -> void:
	Kit.world(root, Color("9fb4d6"), Color("d4dcf0"))
	Kit.m3("floor_tiles", root)
	Kit.m3("back_wall", root, Vector3(0, 0, -11))
	Kit.m3("station_" + left, root, Vector3(-6.3, 0, -6.8), 1.0, 0.35)
	Kit.m3("station_" + right, root, Vector3(6.3, 0, -6.8), 1.0, -0.35)
	Kit.m3("conveyor", root, Vector3(-4.0, 0, -6.2), 1.0, -0.2)
	Kit.m3("conveyor", root, Vector3(4.0, 0, -6.2), 1.0, 0.2)
	for x: float in [-4.6, -3.6, 3.6, 4.6]:
		Kit.m3("box", root, Vector3(x, 0.78, -6.2 + (x * 0.05)), 0.7, 0.2)
	Kit.m3("pallet_stack", root, Vector3(0, 0, -7.6), 1.1, 0.1)
	Kit.m3("arm_yellow", root, Vector3(-7.4, 0, -9.0), 1.0, 2.6)
	Kit.m3("arm_red", root, Vector3(7.4, 0, -9.0), 1.0, 0.6)
	Kit.m3("station_" + left, root, Vector3(-8.2, 0, 0.5), 1.0, 1.4)
	Kit.m3("station_" + right, root, Vector3(8.2, 0, 0.5), 1.0, -1.4)
	Kit.m3("worker_cheer", root, Vector3(-5.9, 0, -2.9), 1.15, 0.5)
	Kit.m3("worker_tablet", root, Vector3(6.0, 0, -2.6), 1.15, -0.5)
	Kit.m3("worker_work", root, Vector3(-4.2, 0, -7.5), 1.0, 0.0)
	Kit.m3("box", root, Vector3(-6.4, 0, 6.5), 1.3, 0.5)
	Kit.m3("box", root, Vector3(6.5, 0, 6.2), 1.3, -0.3)
	Kit.m3("box", root, Vector3(-6.6, 0, 4.6), 1.0, 0.2)


func board_items(root: Node3D, rows: Array[String], keys: Dictionary, glow: Array[Vector2i], lifted: Vector2i, item_scale: float = 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for j: int in rows.size():
		for i: int in rows[j].length():
			var cell := Vector2i(i, j)
			var lift: float = 0.45 if cell == lifted else 0.0
			var pos := Vector3(i - 3, 1.6 + lift, j - 3)
			if cell == lifted:
				pos.x -= 0.18
			var hot: bool = glow.has(cell) or cell == lifted
			Kit.m3(keys[rows[j][i]], root, pos, item_scale * (1.08 if hot else 1.0), rng.randf_range(-0.2, 0.2), hot)
			if hot:
				Kit.box3(root, Vector3(0.96, 0.03, 0.96), Vector3(i - 3, 1.61, j - 3), Color(0.55, 1.0, 0.35, 0.75), true)
	if not glow.is_empty():
		var a: Vector2i = glow[0]
		var b: Vector2i = glow[glow.size() - 1]
		Kit.box3(root, Vector3(b.x - a.x + 0.4, 0.06, 0.18), Vector3((a.x + b.x) / 2.0 - 3, 1.95, a.y - 3), Color(0.8, 1.0, 0.5, 0.8), true)


func chutes(root: Node3D, data: Array) -> void:
	for k: int in data.size():
		var x: float = -2.7 + k * 1.8
		Kit.m3("chute_" + data[k][0], root, Vector3(x, 0, 4.55))
		for n: int in 2:
			Kit.m3(data[k][1], root, Vector3(x - 0.3 + n * 0.55, 1.15, 4.55 + n * 0.1), 0.5, n * 0.7)
		for n: int in 4:
			Kit.m3(data[k][1], root, Vector3(x - 0.45 + (n % 2) * 0.8, 0.75 + (n / 2) * 0.22, 6.75 + (n / 2) * 0.3), 0.55, n * 0.9)
		if data[k].size() > 2:
			plates.append([data[k][2], Vector3(x, 1.0, 5.1), data[k][3]])


func puzzle_camera(root: Node3D) -> void:
	cam = Kit.camera(root, Vector3(0, 15.5, 10.2), Vector3(0, 0.6, 1.25), 37.0)
	for p: Array in plates:
		Kit.plate(ui, p[0], sp(p[1]), p[2])
	plates.clear()


# ---------------------------------------------------------------- 1 clasificación
func build_clasificacion(root: Node3D) -> void:
	hall(root, "red", "yellow")
	Kit.m3("board_hazard", root)
	var keys := {"C": "crate", "P": "part", "B": "barrel", "J": "jug", "Y": "box", "G": "bottle", "X": "bomb", "R": "rainbow", "T": "clock"}
	var rows: Array[String] = ["CPBGYYC", "BXPYRGG", "YGJCBJP", "CYYYBJC", "GBGJPYC", "BCYPJGB", "PJCTYGP"]
	board_items(root, rows, keys, [Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)], Vector2i(4, 3))
	chutes(root, [["red", "crate"], ["blue", "barrel"], ["yellow", "box"], ["green", "bottle"]])
	puzzle_camera(root)
	Kit.top_bar(ui, "NIVEL 12 - CLASIFICACIÓN", 0.62)
	Kit.objective(ui, "Objetivo: clasificar por color y tipo (32/45)", 0.7, "01:14")
	Kit.counters(ui, "Turnos:", "15", [["crate", "12/15"], ["barrel", "8/10"], ["box", "12/15"]])
	Kit.sparkles(ui, sp(Vector3(-1, 2.0, 0)), 150.0, 4)
	Kit.combo(ui, "¡COMBO x4!", "+150", Vector2(430, 372), -9.0)
	Kit.toolbar(ui, [["undo", "Deshacer", "3"], ["hammer", "Martillo", "2"], ["shuffle", "Reorganizar", "1"], ["bulb", "Pista", ""]])
	Kit.bottom_nav(ui, 1)


# ---------------------------------------------------------------- 2 reciclaje
func build_reciclaje(root: Node3D) -> void:
	hall(root, "green", "green")
	Kit.m3("board_green", root)
	var keys := {"L": "pet", "K": "cardboard", "N": "paper", "V": "glass", "S": "scrap", "E": "ebox", "W": "gear", "X": "bomb", "R": "rainbow", "Q": "magnet"}
	var rows: Array[String] = ["LNVSKEL", "KXSLQVN", "EWNKVLS", "VLLLKEW", "KSEVNSK", "LXWELNV", "NVKQSRL"]
	board_items(root, rows, keys, [Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)], Vector2i(4, 3), 1.15)
	chutes(root, [["green", "pet", "PLÁSTICO", Kit.GREEN], ["yellow", "cardboard", "CARTÓN", Color("e0a10f")], ["blue", "glass", "VIDRIO", Kit.BLUE], ["red", "scrap", "METALES", Kit.RED]])
	puzzle_camera(root)
	Kit.top_bar(ui, "NIVEL 5 - PLANTA DE RECICLAJE", 0.55)
	Kit.objective(ui, "Objetivo: separar y compactar residuos (42/60)", 0.7, "01:15")
	Kit.counters(ui, "Turnos:", "18", [["cardboard", "12/15"], ["glass", "10/15"], ["scrap", "6/10"]])
	Kit.sparkles(ui, sp(Vector3(-1, 2.0, 0)), 150.0, 9)
	Kit.combo(ui, "¡RECICLAJE COMBO!", "+200 eco-bonus", Vector2(300, 370), -9.0, 38)
	Kit.toolbar(ui, [["undo", "Deshacer", "3"], ["shredder", "Trituradora", "2"], ["shuffle", "Reorganizar", "1"], ["bulb", "Pista", ""]])
	Kit.bottom_nav(ui, 4)


# ---------------------------------------------------------------- 3 empaquetado
func build_empaquetado(root: Node3D) -> void:
	hall(root, "red", "yellow")
	Kit.m3("scale_table", root, Vector3(0, 0, 0.3))
	Kit.m3("open_box", root, Vector3(0, 0.87, 0.3))
	var keys := {"C": "crate", "P": "part", "B": "barrel", "Y": "box", "G": "gift"}
	var grid: Array[String] = ["CBBYP", "PBB.Y", "PYG.G", "CYGG."]
	for r: int in grid.size():
		for c: int in grid[r].length():
			var k: String = grid[r][c]
			var p := Vector3(c - 2.0, 0.97, r - 1.2)
			if k == ".":
				Kit.box3(root, Vector3(0.9, 0.04, 0.9), p + Vector3(0, 0.03, 0), Color(1, 0.92, 0.2, 0.9), true)
				for e: Array in [[Vector3(0.94, 0.05, 0.07), Vector3(0, 0.06, 0.45)], [Vector3(0.94, 0.05, 0.07), Vector3(0, 0.06, -0.45)], [Vector3(0.07, 0.05, 0.94), Vector3(0.45, 0.06, 0)], [Vector3(0.07, 0.05, 0.94), Vector3(-0.45, 0.06, 0)]]:
					Kit.box3(root, e[0] + Vector3(0.04, 0.12, 0.04), p + e[1] + Vector3(0, 0.06, 0), Color(1.0, 1.0, 0.75), true)
			else:
				Kit.m3(keys[k], root, p, 0.98, (r + c) * 0.03)
	Kit.m3("box", root, Vector3(1.0, 2.3, -0.2), 1.08, 0.15, true)
	Kit.box3(root, Vector3(1.0, 0.03, 1.0), Vector3(1.0, 1.06, -0.2), Color(1, 1, 0.5, 0.95), true)
	for x: float in [-4.5, -1.5, 1.5, 4.5]:
		Kit.m3("conveyor", root, Vector3(x, 0, 5.3))
	var belt := ["crate", "box", "barrel", "gift"]
	for i: int in belt.size():
		Kit.m3(belt[i], root, Vector3(-2.7 + i * 1.8, 0.78, 5.3), 0.95, 0.3)
	Kit.m3("tape_roll", root, Vector3(-4.6, 0, 1.6), 1.2)
	Kit.m3("arm_yellow", root, Vector3(4.6, 0, 2.2), 1.1, 0.0)
	puzzle_camera(root)
	Kit.top_bar(ui, "NIVEL 5 - EMPAQUETADO", 0.6)
	Kit.objective(ui, "Objetivo: llenar y sellar pedido NPC (14/20)", 0.7, "01:28")
	Kit.counters(ui, "Pedido:", "Tienda Central", [["crate", "4/4"], ["barrel", "3/4"], ["box", "4/5"], ["gift", "3/4"]])
	for i: int in belt.size():
		var p: Vector2 = sp(Vector3(-2.7 + i * 1.8 + 0.55, 0.9, 5.7))
		Kit.place(ui, Kit.icon("rotate", 40), p - Vector2(20, 20))
	Kit.sparkles(ui, sp(Vector3(1, 2.2, -0.1)), 130.0, 5)
	Kit.combo(ui, "¡ENCAJE PERFECTO!", "+250 combo", Vector2(310, 380), -9.0, 38)
	var b1 := Kit.pill_button("EMPAQUETAR", Kit.ORANGE, 28, "box", 270)
	var b2 := Kit.pill_button("ENVIAR", Kit.GREEN, 28, "truck", 270)
	Kit.place(ui, b1, Vector2(70, 950))
	Kit.place(ui, b2, Vector2(380, 950))
	Kit.toolbar(ui, [["undo", "Deshacer", "3"], ["rotate", "Rotar", "∞"], ["shuffle", "Reorganizar", "1"], ["bulb", "Pista", ""]], 1046)
	Kit.bottom_nav(ui, 2)


# ---------------------------------------------------------------- 4 fábrica
func slab(root: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	Kit.box3(root, size, pos + Vector3(0, size.y / 2.0, 0), color)


func wall(root: Node3D, a: Vector2, b: Vector2, h: float = 1.3) -> void:
	var d: Vector2 = b - a
	var n := Node3D.new()
	root.add_child(n)
	n.position = Vector3((a.x + b.x) / 2.0, 0, (a.y + b.y) / 2.0)
	n.rotation.y = -atan2(d.y, d.x)
	Kit.box3(n, Vector3(d.length() + 0.4, h, 0.4), Vector3(0, h / 2.0, 0), Color("f4e6cc"))
	Kit.box3(n, Vector3(d.length() + 0.5, 0.18, 0.5), Vector3(0, h + 0.09, 0), Color("f39b3d"))


func line(root: Node3D, from: Vector3, count: int, step: Vector3, items: Array, ry: float = 0.0) -> void:
	for i: int in count:
		var p: Vector3 = from + step * i
		Kit.m3("conveyor_short", root, p, 1.0, ry)
		if i % 2 == 0:
			Kit.m3(items[i / 2 % items.size()], root, p + Vector3(0, 0.78, 0), 0.42, ry)


func build_fabrica(root: Node3D) -> void:
	Kit.world(root, Color("a8dcff"), Color("e3ecff"), Vector3(-55, -60, 0))
	slab(root, Vector3(90, 0.3, 90), Vector3(0, -0.32, 0), Color("74bf55"))
	slab(root, Vector3(5, 0.1, 60), Vector3(-20, -0.05, 0), Color("6b7186"))
	for z: float in range(-28, 28, 4):
		slab(root, Vector3(0.25, 0.04, 1.8), Vector3(-20, 0.04, z), Color("ffffff"))
	slab(root, Vector3(8, 0.12, 14), Vector3(-14, -0.06, -2), Color("c8ccd6"))
	slab(root, Vector3(20.4, 0.12, 20.4), Vector3(0, -0.06, 2), Color("d9bd8a"))
	slab(root, Vector3(8, 0.13, 12.6), Vector3(-6, -0.055, -1.6), Color("e2c896"))
	slab(root, Vector3(10, 0.13, 6), Vector3(5, -0.055, 2.2), Color("e8bf7c"))
	slab(root, Vector3(12, 0.14, 7), Vector3(4, -0.06, -4.6), Color("a9b0bf"))
	slab(root, Vector3(10, 0.14, 7), Vector3(-5, -0.05, 8.6), Color("b6dca8"))
	# muros
	wall(root, Vector2(-10, -8), Vector2(10, -8), 2.4)
	wall(root, Vector2(-10, -8), Vector2(-10, 0.8))
	wall(root, Vector2(-10, 3.2), Vector2(-10, 12))
	wall(root, Vector2(10, -8), Vector2(10, 12), 0.9)
	wall(root, Vector2(-10, 12), Vector2(10, 12), 0.9)
	wall(root, Vector2(-2, -8), Vector2(-2, -3.5), 2.0)
	wall(root, Vector2(-2, -1.1), Vector2(10, -1.1), 1.3)
	wall(root, Vector2(-10, 5.1), Vector2(-4, 5.1))
	wall(root, Vector2(0, 5.1), Vector2(0, 12))
	# recepción
	Kit.m3("truck", root, Vector3(-14.4, 0, -4.2), 1.0, PI)
	for p: Vector3 in [Vector3(-12.2, 0, 0.3), Vector3(-13.6, 0, 1.6), Vector3(-11.6, 0, -6.8)]:
		Kit.m3("pallet_stack", root, p, 0.9, 0.3)
	for i: int in 6:
		Kit.m3(["crate", "barrel", "box", "bottle", "jug", "gift"][i], root, Vector3(-12.2 + (i % 3) * 0.6, 0, -1.6 + (i / 3) * 0.6), 0.5, i)
	Kit.m3("worker_idle", root, Vector3(-11.8, 0, -3.0), 0.9, 1.2)
	Kit.m3("forklift", root, Vector3(-15.5, 0, 2.5), 1.0, 0.4)
	line(root, Vector3(-12.5, 0, 2.0), 6, Vector3(1, 0, 0), ["crate", "box", "barrel"])
	# almacén
	for x: float in [0.4, 3.1, 5.8, 8.5]:
		Kit.m3("rack", root, Vector3(x, 0, -7.2))
	for x: float in [1.0, 4.5]:
		Kit.m3("rack", root, Vector3(x, 0, -4.4))
	Kit.m3("forklift", root, Vector3(7.6, 0, -3.6), 1.0, -1.2)
	Kit.m3("forklift", root, Vector3(-0.6, 0, -2.4), 1.0, 2.0)
	Kit.m3("pallet_stack", root, Vector3(8.6, 0, -2.2), 0.9)
	Kit.m3("worker_idle", root, Vector3(2.6, 0, -2.3), 0.9, 0.4)
	# clasificadora
	Kit.m3("station_red", root, Vector3(-8.2, 0, -5.8), 0.9, 0.0)
	Kit.m3("station_red", root, Vector3(-4.6, 0, -5.8), 0.9, 0.0)
	line(root, Vector3(-9.2, 0, -3.5), 7, Vector3(1, 0, 0), ["crate", "part", "crate"])
	line(root, Vector3(-9.2, 0, 0.0), 7, Vector3(1, 0, 0), ["barrel", "jug", "barrel"])
	line(root, Vector3(-9.2, 0, 3.5), 5, Vector3(1, 0, 0), ["box", "bottle", "box"])
	Kit.m3("station_blue", root, Vector3(-2.6, 0, 0.0), 0.9, PI / 2)
	Kit.m3("arm_yellow", root, Vector3(-4.0, 0, -1.8), 0.9, 1.0)
	Kit.m3("arm_red", root, Vector3(-7.0, 0, 1.8), 0.9, 2.2)
	Kit.m3("worker_work", root, Vector3(-6.0, 0, -4.6), 0.9, 0.0)
	Kit.m3("worker_work", root, Vector3(-8.0, 0, -1.4), 0.9, PI)
	Kit.m3("slot_marker", root, Vector3(-4.8, 0, 1.6), 0.9)
	Kit.m3("slot_marker", root, Vector3(-2.6, 0, 2.4), 0.9)
	# empaquetado
	Kit.m3("station_yellow", root, Vector3(5.0, 0, 2.0), 1.0, PI / 2)
	line(root, Vector3(1.0, 0, 2.0), 3, Vector3(1, 0, 0), ["box", "crate"])
	line(root, Vector3(6.4, 0, 2.0), 4, Vector3(1, 0, 0), ["box", "box"])
	line(root, Vector3(9.2, 0, 3.0), 4, Vector3(0, 0, 1), ["box", "box"], PI / 2)
	Kit.m3("pallet_stack", root, Vector3(8.2, 0, 7.2), 1.0, 0.2)
	Kit.m3("pallet_stack", root, Vector3(6.4, 0, 7.6), 1.0, -0.2)
	Kit.m3("tape_roll", root, Vector3(3.2, 0, 3.4), 0.9)
	Kit.m3("worker_work", root, Vector3(3.6, 0, 0.8), 0.9, 0.0)
	Kit.m3("worker_work", root, Vector3(6.6, 0, 0.8), 0.9, 0.0)
	Kit.m3("slot_marker", root, Vector3(2.6, 0, 5.0), 0.9)
	Kit.m3("slot_marker", root, Vector3(4.8, 0, 5.0), 0.9)
	# reciclaje
	for i: int in 4:
		Kit.m3(["wheelie_green", "wheelie_yellow", "wheelie_blue", "wheelie_green"][i], root, Vector3(-9.0 + i * 1.1, 0, 11.0), 1.1, 0.0)
	Kit.m3("station_green", root, Vector3(-2.2, 0, 7.4), 0.9, -PI / 2)
	line(root, Vector3(-8.8, 0, 8.4), 6, Vector3(1, 0, 0), ["scrap", "pet", "cardboard"])
	Kit.m3("station_blue", root, Vector3(-8.2, 0, 6.4), 0.8, 0.0)
	Kit.m3("worker_work_g", root, Vector3(-5.6, 0, 7.2), 0.9, 0.0)
	Kit.m3("worker_idle_g", root, Vector3(-3.4, 0, 10.4), 0.9, -0.6)
	# expedición (abajo)
	Kit.m3("station_yellow", root, Vector3(4.5, 0, 9.0), 0.9, 0.0)
	line(root, Vector3(1.5, 0, 10.6), 6, Vector3(1, 0, 0), ["box", "box", "gift"])
	Kit.m3("pallet_stack", root, Vector3(1.8, 0, 7.6), 0.9, 0.3)
	Kit.m3("forklift", root, Vector3(7.8, 0, 9.2), 1.0, 2.6)
	Kit.m3("worker_work", root, Vector3(3.0, 0, 9.4), 0.9, 0.0)
	Kit.m3("slot_marker", root, Vector3(6.4, 0, 6.2), 0.9)
	# exterior
	for p: Vector3 in [Vector3(12.5, 0, 9), Vector3(12.8, 0, 3), Vector3(12.0, 0, -3), Vector3(-6, 0, 15.2), Vector3(2, 0, 15), Vector3(8, 0, 14.6), Vector3(-17, 0, 8), Vector3(-24, 0, -6)]:
		Kit.m3("tree", root, p, 1.3, p.x)
	for p: Vector3 in [Vector3(11.5, 0, 12), Vector3(-1, 0, 14), Vector3(-17.2, 0, -10)]:
		Kit.m3("bush", root, p, 1.2)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = 27.0
	root.add_child(cam)
	var target := Vector3(-1.0, 0, 1.5)
	var yaw: float = deg_to_rad(42.0)
	var pitch: float = deg_to_rad(50.0)
	cam.position = target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * 60.0
	cam.look_at(target)
	cam.current = true
	cam.far = 200.0
	cam.v_offset = -4.6
	Kit.top_bar(ui, "NIVEL 5 - FÁBRICA PRINCIPAL", 0.62)
	var obj := Kit.panel(Kit.GREEN, 24, 5, 8, Color("2a8a3a"), 3)
	var orow := Kit.hbox(8)
	orow.add_child(Kit.text("✔", 26, Kit.WHITE, 5, Color("1d6b2b")))
	orow.add_child(Kit.text("Objetivo: clasificar y empaquetar pedido (12/20)", 23, Kit.WHITE, 6, Color("1d6b2b")))
	obj.add_child(orow)
	Kit.place(ui, obj, Vector2(70, 132))
	for z: Array in [["ZONA DE\nRECEPCIÓN", Vector3(-13, 0, -1)], ["ALMACÉN Y\nLOGÍSTICA", Vector3(5, 2.5, -7)], ["ZONA\nCLASIFICADORA", Vector3(-7, 0, -1)], ["ZONA DE\nEMPAQUETADO", Vector3(6, 0, 3.5)], ["PLANTA DE\nRECICLAJE", Vector3(-6, 0, 9.5)]]:
		var l := Kit.text(z[0], 26, Color("ffd98a"), 11, Color("6b3d10"))
		Kit.place(ui, l, sp(z[1]) - Vector2(110, 95), Vector2(220, 80))
		l.pivot_offset = Vector2(110, 40)
		l.rotation_degrees = -20.0
	zone_card(Vector2(170, 800))
	Kit.bottom_nav(ui, 0)


func zone_card(pos: Vector2) -> void:
	var card := Kit.panel(Color("fff6e6"), 22, 6, 0, Color("f39b3d"), 4)
	var col := Kit.vbox(10)
	var head := Kit.panel(Color("ff9f1c"), 18, 0, 8)
	(head.get_theme_stylebox("panel") as StyleBoxFlat).corner_radius_bottom_left = 0
	(head.get_theme_stylebox("panel") as StyleBoxFlat).corner_radius_bottom_right = 0
	head.add_child(Kit.text("ZONA CLASIFICADORA", 26, Kit.WHITE, 8, Color("8a4a08")))
	col.add_child(head)
	var row := Kit.hbox(18)
	var a := Kit.vbox(4)
	a.add_child(Kit.text("Puestos: 2/4", 22, Kit.NAVY))
	var pr := Kit.hbox(2)
	for k: String in ["person", "person", "person_empty", "person_empty"]:
		pr.add_child(Kit.icon(k, 40))
	a.add_child(pr)
	row.add_child(a)
	var b := Kit.vbox(4)
	b.add_child(Kit.text("Producción", 22, Kit.NAVY))
	var rr := Kit.hbox(4)
	for k: String in ["coin", "gem", "star"]:
		rr.add_child(Kit.icon(k, 36))
	b.add_child(rr)
	row.add_child(b)
	col.add_child(row)
	col.add_child(Kit.text("Progreso: 12/20 pedidos clasificados", 20, Kit.NAVY))
	var pw := Kit.hbox(0)
	pw.add_child(Kit.progress(320, 20, 0.6, Kit.GREEN))
	col.add_child(pw)
	var bw := Kit.hbox(0)
	bw.add_child(Kit.pill_button("JUGAR", Kit.ORANGE, 34, "play", 230))
	col.add_child(bw)
	col.add_child(Kit.text("+150 monedas al completar", 18, Color("8a4a08")))
	var pad := MarginContainer.new()
	for s: String in ["left", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + s, 14)
	pad.add_child(col)
	var outer := Kit.vbox(0)
	card.add_child(pad)
	Kit.place(ui, card, pos, Vector2(380, 0))


# ---------------------------------------------------------------- 5 puestos de una zona
func build_puestos(root: Node3D) -> void:
	Kit.world(root, Color("9fb4d6"), Color("d8e0f4"))
	Kit.m3("floor_tiles", root)
	Kit.m3("back_wall", root, Vector3(0, 0, -9.5))
	var spots: Array[Vector3] = [Vector3(-3.3, 0, -3.6), Vector3(3.3, 0, -3.6), Vector3(-3.3, 0, 2.4), Vector3(3.3, 0, 2.4)]
	for k: int in spots.size():
		var p: Vector3 = spots[k]
		Kit.m3("station_red" if k < 3 else "station_grey", root, p + Vector3(-1.2, 0, -0.6), 0.95, 0.0)
		Kit.m3("conveyor", root, p + Vector3(1.1, 0, -0.6), 0.85, 0.0)
		if k < 3:
			for n: int in 2:
				Kit.m3(["crate", "barrel", "box"][(k + n) % 3], root, p + Vector3(0.6 + n * 1.1, 0.68, -0.6), 0.55, n)
			Kit.m3("chute_" + ["red", "blue", "yellow"][k], root, p + Vector3(2.4, 0, 0.2), 0.45, 0.0)
		if k < 2:
			Kit.m3("worker_work", root, p + Vector3(0.6, 0, 0.6), 1.05, PI)
		elif k == 2:
			Kit.m3("slot_marker", root, p + Vector3(0.6, 0, 0.9), 1.0)
	Kit.m3("pallet_stack", root, Vector3(0, 0, -7.4), 1.1)
	Kit.m3("arm_yellow", root, Vector3(-6.8, 0, -7.4), 1.0, 2.4)
	Kit.m3("arm_red", root, Vector3(6.8, 0, -7.4), 1.0, 0.6)
	cam = Kit.camera(root, Vector3(0.6, 13.4, 9.8), Vector3(0.6, 0.0, 0.0), 46.0)
	Kit.top_bar(ui, "NIVEL 5 - ZONA CLASIFICADORA", 0.62)
	Kit.objective(ui, "Pedido de la zona: 80 productos (34/80)", 0.42, "Nivel 2")
	var cards: Array = [
		["Puesto 1 · Ana", "Automático", 0.4, Kit.GREEN, "8/20 · +40 monedas/h"],
		["Puesto 2 · Luis", "Automático", 0.75, Kit.GREEN, "15/20 · +40 monedas/h"],
		["Puesto 3 · Libre", "", 0.0, Kit.ORANGE, ""],
		["Puesto 4", "", 0.0, Color("8d98b8"), ""],
	]
	for k: int in 4:
		var c: Array = cards[k]
		var card := Kit.panel(Kit.WHITE, 18, 5, 8, c[3], 4)
		var col := Kit.vbox(4)
		col.add_child(Kit.text(c[0], 21, Kit.NAVY))
		if k < 2:
			col.add_child(Kit.text(c[1], 18, Color("2a8a3a")))
			var pw := Kit.hbox(0)
			pw.add_child(Kit.progress(190, 18, c[2], Kit.GREEN))
			col.add_child(pw)
			col.add_child(Kit.text(c[4], 16, Kit.NAVY))
		elif k == 2:
			var bw := Kit.hbox(0)
			bw.add_child(Kit.pill_button("JUGAR", Kit.ORANGE, 26, "play", 180))
			col.add_child(bw)
			col.add_child(Kit.text("o contrata: 500", 16, Kit.NAVY))
		else:
			var lr := Kit.hbox(6)
			lr.add_child(Kit.icon("lock", 34))
			lr.add_child(Kit.text("Zona nivel 3", 18, Kit.NAVY))
			col.add_child(lr)
		card.add_child(col)
		var anchor: Vector2 = sp(spots[k] + Vector3(0.3, 3.4, -0.4))
		var cp: Vector2 = anchor - Vector2(115, 70)
		cp.x = clampf(cp.x, 10, 720 - 245)
		Kit.place(ui, card, cp, Vector2(230, 0))
	var info := Kit.panel(Kit.WHITE, 20, 6, 12)
	var ic := Kit.vbox(6)
	for t: String in ["Juegas tú: 1-2 min, recompensa completa y estrellas", "Trabajador: lo hace solo, más lento y cobra sueldo"]:
		var l := Kit.text("• " + t, 20, Kit.NAVY)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		ic.add_child(l)
	info.add_child(ic)
	Kit.place(ui, info, Vector2(40, 958), Vector2(640, 0))
	var up := Kit.pill_button("MEJORAR ZONA · 1.000", Kit.GREEN, 28, "", 420)
	Kit.place(ui, up, Vector2(150, 1064))
	Kit.bottom_nav(ui, 0)
