extends Node
## Imágenes de la propuesta de fábricas, comercios y ciudad (27-12-2026). No forma parte del juego.

const OUT: String = "res://test_output/pro/"
var w: Node3D
var u: Control
var layer: CanvasLayer


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func snap(n: String) -> void:
	await wait(0.35)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT) + "n_" + n + ".png")
	print("FOTO ", n)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Game.reset()
	var only: PackedStringArray = OS.get_cmdline_user_args()
	for f: Callable in [mezcla, jabon, imprenta, guillotina, costura, patrones, reactor, soplado, colada, forja, circuito, soldadura, montaje, dron, sierra, edificios, ciudad]:
		if only.is_empty() or f.get_method() in only:
			await f.call()
	get_tree().quit()


# ---------------------------------------------------------------- piezas
func stage(bg: String, at: Vector3 = Vector3.ZERO, size: float = 12.0, yaw: float = 0.0, pitch: float = 48.0) -> void:
	if w != null:
		w.queue_free()
		layer.queue_free()
		await get_tree().process_frame
	w = Node3D.new()
	add_child(w)
	Kit.world(w, Color(bg), Color("dfe7fb"), Vector3(-52, -34, 0))
	for l: Node in w.get_children():
		if l is DirectionalLight3D:
			(l as DirectionalLight3D).light_energy *= 0.72
		elif l is WorldEnvironment:
			(l as WorldEnvironment).environment.ambient_light_energy = 0.34
	Build.ortho_camera(w, at, size, yaw, pitch)
	layer = CanvasLayer.new()
	add_child(layer)
	u = Control.new()
	u.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(u)


func bx(sz: Vector3, at: Vector3, col: String, p: Node = null) -> MeshInstance3D:
	return Build.slab(w if p == null else p, sz, at, Color(col))


func cy(r: float, h: float, at: Vector3, col: String, top: float = -1.0, p: Node = null, seg: int = 20) -> MeshInstance3D:
	return Build.cyl(w if p == null else p, r, h, at, Color(col), top, seg)


func ball(r: float, at: Vector3, col: Color, p: Node = null, glow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 24
	m.rings = 12
	m.material = skin(col, glow)
	mi.mesh = m
	mi.position = at
	(w if p == null else p).add_child(mi)
	return mi


func skin(col: Color, glow: bool = false) -> StandardMaterial3D:
	var mt := StandardMaterial3D.new()
	mt.albedo_color = col
	mt.roughness = 0.5
	if col.a < 1.0:
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow:
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mt


func ring(r: float, th: float, at: Vector3, col: String, p: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := TorusMesh.new()
	m.inner_radius = r - th
	m.outer_radius = r + th
	m.material = skin(Color(col))
	mi.mesh = m
	mi.position = at
	(w if p == null else p).add_child(mi)
	return mi


func hud(t: String, tip: String, v: float, note: String, col: String = "ff9f1c") -> void:
	var p := Kit.panel(Color(col), 26, 8, 10, Color.WHITE, 4)
	p.add_child(Kit.text(t, 40, Kit.WHITE, 10, Color(col).darkened(0.55)))
	Kit.place(u, p, Vector2(90, 150), Vector2(540, 0))
	var q := Kit.panel(Color(0.09, 0.13, 0.3, 0.88), 24, 0, 12, Color.WHITE, 2)
	var c := Kit.vbox(8)
	var l := Kit.text(tip, 28, Kit.WHITE, 6)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(600, 0)
	c.add_child(l)
	var b := Bar.new(600, 28, Color("3cbf4f"))
	b.value = v
	c.add_child(b)
	c.add_child(Kit.text(note, 24, Color("ffe27a"), 5))
	q.add_child(c)
	Kit.place(u, q, Vector2(48, 1010), Vector2(624, 0))


func paint(f: Callable) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.draw.connect(func() -> void: f.call(c))
	u.add_child(c)
	return c


func hand(at: Vector2) -> void:
	paint(func(c: Control) -> void:
		c.draw_arc(at, 50, 0, TAU, 40, Color(1, 1, 1, 0.9), 7, true)
		c.draw_circle(at, 26, Color(1, 1, 1, 0.55)))


func belt(z: float, d: float = 2.4) -> void:
	bx(Vector3(16, 0.5, d + 0.4), Vector3(0, -0.5, z), "ffb020")
	bx(Vector3(16, 0.52, d), Vector3(0, -0.5, z), "3b4a6b")
	for i: int in 9:
		bx(Vector3(0.12, 0.54, d), Vector3(-7.2 + i * 1.8, -0.5, z), "5a6b92")


# ---------------------------------------------------------------- limpieza
func mezcla() -> void:
	await stage("bfeee8", Vector3(0, 1.6, 0), 11.5, 0.0, 22.0)
	bx(Vector3(16, 0.4, 6), Vector3(0, -0.4, 0), "e9fffb")
	cy(2.3, 0.3, Vector3(0, 0, 0), "5a6b92", -1, null, 32)
	cy(2.15, 2.1, Vector3(0, 0.3, 0), "36c9b9", -1, null, 32)
	var g := cy(2.2, 3.9, Vector3(0, 0.3, 0), "ffffff", -1, null, 32)
	g.material_override = skin(Color(1, 1, 1, 0.22))
	for i: int in 3:
		var x: float = -2.7 + i * 2.7
		var col: String = ["2f8cff", "ffd21f", "ffffff"][i]
		cy(0.85, 1.7, Vector3(x, 5.5, 0), col, -1, null, 24)
		cy(0.9, 0.25, Vector3(x, 7.2, 0), "5a6b92", -1, null, 24)
		cy(0.2, 0.7, Vector3(x * 0.62, 4.8, 0), "5a6b92")
	cy(0.13, 2.6, Vector3(-1.67, 2.3, 0), "2f8cff")
	for i: int in 9:
		ball(0.16 + (i % 3) * 0.09, Vector3(-1.6 + i * 0.4, 2.45 + (i % 2) * 0.12, 1.2), Color(1, 1, 1, 0.75))
	var k := Kit.panel(Kit.WHITE, 22, 6, 12)
	var kv := Kit.vbox(6)
	kv.add_child(Kit.text("MUESTRA", 24, Kit.NAVY))
	var sw := Kit.panel(Color("2bb8a6"), 18, 0, 0)
	sw.custom_minimum_size = Vector2(140, 96)
	kv.add_child(sw)
	k.add_child(kv)
	Kit.place(u, k, Vector2(24, 300))
	hand(Vector2(150, 930))
	hud("MEZCLA", "Mantén cada grifo hasta igualar el color de la muestra", 0.82, "Color igual al 82 %", "1fa89a")
	await snap("mezcla")


func jabon() -> void:
	await stage("c9f3ee", Vector3(0, 0.6, 0.4), 11.0, 0.0, 40.0)
	bx(Vector3(20, 0.2, 14), Vector3(0, -0.8, 0), "e4fbf7")
	belt(0.5, 2.6)
	bx(Vector3(2.4, 0.06, 2.6), Vector3(0, 0.04, 0.5), "3fcf5e")
	for i: int in 4:
		var x: float = -4.1 + i * 2.6
		var c: String = ["ff9fc6", "ffe27a", "9fe0ff", "c9a5f0"][i]
		bx(Vector3(1.7, 0.6, 1.2), Vector3(x, 0.05, 0.5), c)
		if i < 1:
			ring(0.36, 0.07, Vector3(x, 0.66, 0.5), "ffffff")
	for x: float in [-1.7, 1.7]:
		cy(0.2, 4.4, Vector3(x, 0, -1.3), "8d98b8")
	bx(Vector3(4.2, 0.8, 1.6), Vector3(0, 4.0, -0.9), "2f74d8")
	cy(0.35, 1.6, Vector3(0, 2.4, 0.1), "c9d1e2")
	bx(Vector3(2.0, 0.6, 1.6), Vector3(0, 1.9, 0.3), "ef3b4a")
	hand(Vector2(360, 860))
	hud("TROQUEL", "Toca cuando la pastilla pase por la marca verde", 0.6, "6 de 10 pastillas perfectas", "1fa89a")
	await snap("jabon")


# ---------------------------------------------------------------- papelería
func imprenta() -> void:
	await stage("fff0c2", Vector3.ZERO, 12.0, 0.0, 62.0)
	bx(Vector3(20, 0.2, 20), Vector3(0, -0.6, 0), "ffe39a")
	for z: float in [-4.6, 3.4]:
		var r := cy(0.7, 9.4, Vector3(4.7, 0.4, z), "8d98b8")
		r.rotation.z = PI / 2.0
		r.position = Vector3(0, 0.4, z)
	bx(Vector3(7.6, 0.1, 8.0), Vector3(0, -0.1, -0.6), "ffffff")
	paint(func(c: Control) -> void:
		var draw := func(o: Vector2, col: Color) -> void:
			c.draw_circle(o + Vector2(0, -20), 96, col)
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(-150, 150), o + Vector2(150, 150), o + Vector2(96, 214), o + Vector2(-96, 214)]), col)
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(-10, 136), o + Vector2(-10, -140), o + Vector2(120, 110)]), col)
			c.draw_arc(o + Vector2(0, -20), 124, 0, TAU, 40, col, 10, true)
		draw.call(Vector2(360, 560), Color(0.0, 0.68, 0.94, 0.75))
		draw.call(Vector2(360, 560), Color(1.0, 0.85, 0.0, 0.6))
		draw.call(Vector2(398, 596), Color(0.93, 0.1, 0.55, 0.62))
		for e: Array in [[Vector2(150, 360), Vector2(150, 360)], [Vector2(570, 360), Vector2(606, 396)]]:
			for k: int in 2:
				var m: Vector2 = e[k]
				var col: Color = [Color("16224d"), Color(0.93, 0.1, 0.55)][k]
				c.draw_arc(m, 20, 0, TAU, 30, col, 4, true)
				c.draw_line(m - Vector2(32, 0), m + Vector2(32, 0), col, 4)
				c.draw_line(m - Vector2(0, 32), m + Vector2(0, 32), col, 4)
		c.draw_line(Vector2(500, 716), Vector2(462, 680), Color("16224d"), 9)
		c.draw_colored_polygon(PackedVector2Array([Vector2(444, 662), Vector2(484, 676), Vector2(458, 702)]), Color("16224d")))
	hand(Vector2(530, 746))
	hud("IMPRENTA", "Arrastra cada color hasta que las marcas coincidan", 0.7, "Quedan los rosas", "e0a100")
	await snap("imprenta")


func guillotina() -> void:
	await stage("ffeab0", Vector3(0, 0.6, 0), 11.0, -28.0, 42.0)
	bx(Vector3(20, 0.2, 20), Vector3(0, -0.8, 0), "ffdf8c")
	bx(Vector3(8.4, 0.6, 6.0), Vector3(0, -0.6, 0), "8d98b8")
	bx(Vector3(5.6, 1.1, 4.2), Vector3(-0.6, 0, 0.2), "ffffff")
	for i: int in 5:
		bx(Vector3(5.62, 0.03, 4.22), Vector3(-0.6, 0.18 + i * 0.2, 0.2), "d8deea")
	for i: int in 9:
		bx(Vector3(0.12, 0.04, 0.26), Vector3(1.2, 1.1, -1.7 + i * 0.48), "ef3b4a")
	bx(Vector3(0.9, 1.1, 4.2), Vector3(3.6, 0, 0.5), "fff8ec")
	var arm := Node3D.new()
	w.add_child(arm)
	arm.position = Vector3(1.5, 0.6, -2.9)
	arm.rotation.x = -0.42
	bx(Vector3(0.2, 0.9, 6.4), Vector3(0, 0, 3.0), "c9d1e2", arm)
	bx(Vector3(0.5, 0.5, 1.7), Vector3(0, 0.3, 6.9), "ef3b4a", arm)
	hand(Vector2(500, 560))
	hud("GUILLOTINA", "Desliza hacia abajo justo en la línea roja", 0.45, "Corte perfecto: ×3 seguidos", "e0a100")
	await snap("guillotina")


# ---------------------------------------------------------------- textil
func costura() -> void:
	await stage("ffd9e6", Vector3(0, 0.3, 0.4), 11.0, 0.0, 58.0)
	bx(Vector3(20, 0.2, 20), Vector3(0, -0.6, 0), "f7c4d6")
	bx(Vector3(7.8, 0.2, 9.6), Vector3(0, -0.3, 0.9), "4aa8ff")
	var pts: Array[Vector3] = []
	for i: int in 23:
		var t: float = i / 22.0
		pts.append(Vector3(sin(t * 5.2) * 1.9, 0.0, -3.3 + t * 8.2))
	for i: int in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var done: bool = i >= 9
		var s := bx(Vector3(0.16 if done else 0.1, 0.07, a.distance_to(b) * (0.95 if done else 0.5)), (a + b) / 2.0 + Vector3(0, -0.1, 0), "ffd21f" if done else "ffffff")
		s.rotation.y = atan2(b.x - a.x, b.z - a.z)
	var n: Vector3 = pts[9]
	bx(Vector3(6.6, 1.5, 1.5), n + Vector3(2.6, 2.0, -0.3), "ff5f9e")
	bx(Vector3(1.3, 1.9, 1.3), n + Vector3(0, 1.7, -0.3), "ff5f9e")
	cy(0.09, 1.7, n + Vector3(0, 0, 0), "e8edf6")
	bx(Vector3(0.7, 0.12, 0.9), n + Vector3(0, 0.0, 0.1), "8d98b8")
	cy(0.42, 0.8, n + Vector3(3.6, 3.4, -0.3), "ffd21f")
	hand(Vector2(290, 830))
	hud("COSTURA", "Mueve la tela para que la aguja siga la línea", 0.6, "Puntada recta: 94 %", "e0528f")
	await snap("costura")


func patrones() -> void:
	await stage("ffe4ee", Vector3.ZERO, 12.0, 0.0, 88.0)
	paint(func(c: Control) -> void:
		c.draw_style_box(Kit.sb(Color("c25b86"), 18), Rect2(54, 262, 612, 470))
		c.draw_style_box(Kit.sb(Color("ffe9a8"), 10), Rect2(70, 278, 580, 438))
		for i: int in 14:
			c.draw_line(Vector2(70, 300 + i * 31), Vector2(650, 300 + i * 31), Color(0.9, 0.7, 0.3, 0.25), 2)
		var shape := func(o: Vector2, p: Array, col: Color) -> void:
			var q := PackedVector2Array()
			for v: Vector2 in p:
				q.append(o + v)
			c.draw_colored_polygon(q, col)
			q.append(q[0])
			c.draw_polyline(q, Color.WHITE, 5, true)
		var body: Array = [Vector2(40, 0), Vector2(75, 24), Vector2(115, 24), Vector2(150, 0), Vector2(176, 46), Vector2(156, 66), Vector2(156, 210), Vector2(34, 210), Vector2(34, 66), Vector2(14, 46)]
		shape.call(Vector2(76, 288), body, Color("4aa8ff"))
		shape.call(Vector2(258, 288), body, Color("4aa8ff"))
		var sl: Array = [Vector2(0, 40), Vector2(60, 0), Vector2(120, 40), Vector2(104, 130), Vector2(16, 130)]
		shape.call(Vector2(452, 292), sl, Color("ff8fb3"))
		shape.call(Vector2(452, 432), sl, Color("ff8fb3"))
		shape.call(Vector2(84, 520), [Vector2(0, 0), Vector2(330, 0), Vector2(330, 46), Vector2(0, 46)], Color("3fae6a"))
		shape.call(Vector2(84, 580), [Vector2(0, 0), Vector2(150, 0), Vector2(150, 118), Vector2(0, 118)], Color("8b3fd1"))
		c.draw_style_box(Kit.sb(Color("ffffff"), 26), Rect2(54, 760, 612, 210))
		shape.call(Vector2(96, 790), [Vector2(0, 0), Vector2(150, 0), Vector2(150, 118), Vector2(0, 118)], Color("8b3fd1"))
		shape.call(Vector2(300, 792), sl, Color("ff8fb3"))
		shape.call(Vector2(480, 840), [Vector2(0, 0), Vector2(150, 0), Vector2(150, 46), Vector2(0, 46)], Color("3fae6a")))
	hand(Vector2(172, 850))
	hud("PATRONES", "Coloca las piezas en la tela sin dejar huecos", 0.76, "Tela aprovechada: 76 %. Lo que sobra son retales", "e0528f")
	await snap("patrones")


# ---------------------------------------------------------------- química
func gauge(at: Vector2, v: float, t: String) -> void:
	paint(func(c: Control) -> void:
		c.draw_circle(at, 104, Color.WHITE)
		c.draw_arc(at, 82, PI * 0.8, PI * 2.2, 40, Color("dfe4ee"), 24, true)
		c.draw_arc(at, 82, PI * 1.35, PI * 1.72, 20, Color("3cbf4f"), 24, true)
		c.draw_arc(at, 82, PI * 1.95, PI * 2.2, 20, Color("ef3b4a"), 24, true)
		var a: float = PI * 0.8 + PI * 1.4 * v
		c.draw_line(at, at + Vector2(cos(a), sin(a)) * 80, Color("16224d"), 10, true)
		c.draw_circle(at, 15, Color("16224d")))
	Kit.place(u, Kit.text(t, 24, Kit.NAVY), at + Vector2(-100, 42), Vector2(200, 30))


func reactor() -> void:
	await stage("e2d6ff", Vector3(0, 2.4, 0), 12.0, -14.0, 18.0)
	bx(Vector3(20, 0.3, 12), Vector3(0, -0.3, 0), "cbb8f5")
	cy(2.0, 0.6, Vector3(0, 0, 0), "5a6b92")
	ball(2.2, Vector3(0, 2.4, 0), Color("7a4fd8"))
	ring(2.24, 0.12, Vector3(0, 2.4, 0), "ffd21f")
	cy(0.4, 1.6, Vector3(0, 4.4, 0), "8d98b8")
	for x: float in [-3.6, 3.6]:
		cy(0.9, 3.4, Vector3(x, 0, -0.6), "ff9f1c" if x < 0 else "3fcf5e")
		cy(0.92, 0.3, Vector3(x, 3.4, -0.6), "ffffff")
		var p := cy(0.18, absf(x) - 1.6, Vector3(x * 0.72, 1.4, 0.3), "c9d1e2")
		p.rotation.z = PI / 2.0
		var v := ring(0.62, 0.13, Vector3(x * 0.72, 1.4, 1.1), "ef3b4a")
		v.rotation.x = PI / 2.0
	gauge(Vector2(170, 372), 0.52, "CALOR")
	gauge(Vector2(550, 372), 0.83, "PRESIÓN")
	hand(Vector2(178, 786))
	hand(Vector2(540, 790))
	hud("REACTOR", "Con dos dedos, abre y cierra las válvulas: agujas en verde", 0.55, "11 segundos en verde de 20", "7a4fd8")
	await snap("reactor")


func soplado() -> void:
	await stage("eadfff", Vector3(0, 2.2, 0), 9.5, 0.0, 14.0)
	bx(Vector3(20, 0.4, 8), Vector3(0, -0.4, 0), "cbb8f5")
	for x: float in [-2.5, 2.5]:
		bx(Vector3(1.6, 4.6, 2.2), Vector3(x, 0, -0.4), "8d98b8")
		bx(Vector3(0.3, 4.6, 2.24), Vector3(x * 0.72, 0, -0.4), "5a6b92")
	var b := cy(1.1, 2.7, Vector3(0, 0.1, 0), "4aa8ff", 1.0, null, 28)
	b.material_override = skin(Color(0.3, 0.7, 1.0, 0.72))
	cy(1.0, 0.7, Vector3(0, 2.8, 0), "4aa8ff", 0.38, null, 28).material_override = skin(Color(0.3, 0.7, 1.0, 0.72))
	cy(0.36, 0.6, Vector3(0, 3.5, 0), "2f74d8")
	cy(0.24, 1.6, Vector3(0, 4.1, 0), "c9d1e2")
	for i: int in 3:
		bx(Vector3(0.1, 0.5, 0.1), Vector3(-0.5 + i * 0.5, 1.2 + i * 0.3, 1.1), "ffffff")
	paint(func(c: Control) -> void:
		c.draw_polyline(PackedVector2Array([Vector2(252, 742), Vector2(252, 520), Vector2(322, 440), Vector2(322, 408), Vector2(398, 408), Vector2(398, 440), Vector2(468, 520), Vector2(468, 742), Vector2(252, 742)]), Color("3cbf4f"), 8, true))
	hand(Vector2(360, 880))
	hud("SOPLADO", "Mantén para inflar y suelta al llenar el molde", 0.78, "Si te pasas, revienta", "7a4fd8")
	await snap("soplado")


# ---------------------------------------------------------------- metalurgia
func colada() -> void:
	await stage("3a4157", Vector3(0, 1.8, 0), 11.5, 0.0, 24.0)
	bx(Vector3(20, 0.3, 10), Vector3(0, -0.6, 0), "555f7a")
	belt(0.4, 2.2)
	for i: int in 4:
		var x: float = -4.4 + i * 2.6
		bx(Vector3(2.0, 0.8, 1.7), Vector3(x, 0.05, 0.4), "8d98b8")
		if i < 2:
			bx(Vector3(1.6, 0.1, 1.3), Vector3(x, 0.8, 0.4), "ff9f1c").material_override = skin(Color("ffb020") if i == 1 else Color("e0622a"), true)
		else:
			bx(Vector3(1.6, 0.06, 1.3), Vector3(x, 0.82, 0.4), "3b4256")
	var l := Node3D.new()
	w.add_child(l)
	l.position = Vector3(0.6, 3.4, 0.4)
	l.rotation.z = 0.62
	cy(1.1, 2.1, Vector3(0, 0, 0), "4b5468", 1.35, l, 24)
	cy(1.2, 0.08, Vector3(0, 2.06, 0), "ffd21f", -1, l, 24).material_override = skin(Color("ffd21f"), true)
	cy(0.16, 3.4, Vector3(-1.62, 1.0, 0.4), "ffc21f").material_override = skin(Color("ffb020"), true)
	bx(Vector3(12, 0.5, 0.6), Vector3(0, 6.6, -0.4), "ffb020")
	bx(Vector3(0.14, 1.8, 0.14), Vector3(0.2, 5.0, 0.2), "c9d1e2")
	for i: int in 8:
		ball(0.07, Vector3(-1.6 + sin(i * 2.1) * 0.9, 1.3 + (i % 4) * 0.4, 1.0), Color("ffd21f"), null, true)
	hand(Vector2(490, 480))
	hud("COLADA", "Inclina el cazo y llena cada molde hasta el borde", 0.5, "2 de 4 moldes · sin derrames", "d9582b")
	await snap("colada")


func forja() -> void:
	await stage("3a4157", Vector3(0, 1.2, 0), 9.5, -20.0, 32.0)
	bx(Vector3(20, 0.3, 12), Vector3(0, -0.8, 0), "555f7a")
	cy(1.5, 1.1, Vector3(0, -0.5, 0), "8a5a2b")
	bx(Vector3(2.0, 0.6, 1.3), Vector3(0, 0.6, 0), "6b7690")
	bx(Vector3(3.8, 0.7, 1.6), Vector3(0, 1.2, 0), "8d98b8")
	bx(Vector3(3.6, 0.3, 0.6), Vector3(-0.6, 1.9, 0), "ff7a2a").material_override = skin(Color("ff7a2a"), true)
	bx(Vector3(1.1, 0.32, 0.62), Vector3(0.4, 1.9, 0), "ffd21f").material_override = skin(Color("ffd860"), true)
	var h := Node3D.new()
	w.add_child(h)
	h.position = Vector3(0.6, 3.3, 0)
	h.rotation.z = -0.5
	bx(Vector3(1.0, 1.0, 1.5), Vector3.ZERO, "4b5468", h)
	bx(Vector3(3.4, 0.3, 0.3), Vector3(2.0, 0.35, 0), "b5651d", h)
	for i: int in 12:
		ball(0.07, Vector3(0.4 + cos(i * 0.9) * (0.7 + i * 0.09), 2.4 + (i % 5) * 0.28, sin(i * 1.3) * 0.9), Color("ffe27a"), null, true)
	paint(func(c: Control) -> void:
		c.draw_style_box(Kit.sb(Color.WHITE, 24), Rect2(36, 290, 84, 520))
		for i: int in 48:
			c.draw_rect(Rect2(52, 306 + i * 10.2, 52, 11), Color("fff0a0").lerp(Color("5a2a3a"), i / 47.0))
		c.draw_style_box(Kit.sb(Color(0, 0, 0, 0), 12, Color("3cbf4f"), 7), Rect2(42, 380, 72, 130))
		c.draw_colored_polygon(PackedVector2Array([Vector2(122, 448), Vector2(158, 426), Vector2(158, 470)]), Color.WHITE))
	hand(Vector2(410, 610))
	hud("FORJA", "Golpea con ritmo mientras el metal está naranja", 0.66, "Si se enfría, vuelve al horno", "d9582b")
	await snap("forja")


# ---------------------------------------------------------------- electrónica
func circuito() -> void:
	await stage("d7f5dd", Vector3.ZERO, 12.0, 0.0, 88.0)
	paint(func(c: Control) -> void:
		c.draw_style_box(Kit.sb(Color("1c6b40"), 26), Rect2(66, 290, 588, 588))
		c.draw_style_box(Kit.sb(Color("2a8f58"), 20), Rect2(78, 302, 564, 564))
		var s: float = 94.0
		var o := Vector2(125, 349)
		for x: int in 6:
			for y: int in 6:
				c.draw_circle(o + Vector2(x, y) * s, 9, Color("1c6b40"))
		var paths: Array = [["ffd21f", [Vector2(0, 0), Vector2(0, 3), Vector2(2, 3), Vector2(2, 5)], true], ["ff5f5f", [Vector2(1, 0), Vector2(1, 2), Vector2(3, 2), Vector2(3, 4), Vector2(5, 4)], true], ["4ac8ff", [Vector2(2, 0), Vector2(4, 0), Vector2(4, 2)], false], ["d08bff", [Vector2(0, 5), Vector2(0, 4)], false]]
		for p: Array in paths:
			var q := PackedVector2Array()
			for v: Vector2 in p[1]:
				q.append(o + v * s)
			c.draw_polyline(q, Color(p[0]), 26, true)
			for v: Vector2 in q:
				c.draw_circle(v, 13, Color(p[0]))
		var ends: Array = [["ffd21f", Vector2(0, 0), Vector2(2, 5)], ["ff5f5f", Vector2(1, 0), Vector2(5, 4)], ["4ac8ff", Vector2(2, 0), Vector2(4, 3)], ["d08bff", Vector2(0, 5), Vector2(1, 4)]]
		for e: Array in ends:
			for k: int in 2:
				c.draw_circle(o + (e[k + 1] as Vector2) * s, 32, Color.WHITE)
				c.draw_circle(o + (e[k + 1] as Vector2) * s, 25, Color(e[0])))
	hand(Vector2(501, 537))
	hud("CIRCUITO", "Une cada pareja de color sin cruzar los cables", 0.55, "2 de 4 cables", "2fa84f")
	await snap("circuito")


func soldadura() -> void:
	await stage("d7f5dd", Vector3(0, 0.3, 0), 9.0, -24.0, 48.0)
	bx(Vector3(20, 0.2, 20), Vector3(0, -0.6, 0), "b9e6c6")
	bx(Vector3(6.4, 0.3, 5.0), Vector3(0, -0.3, 0), "2a8f58")
	bx(Vector3(1.7, 0.35, 1.7), Vector3(-0.2, 0, -0.3), "1d2b5e")
	for i: int in 4:
		for k: int in 4:
			var a: float = k * PI / 2.0
			var at := Vector3(-0.2, 0.02, -0.3) + Vector3(cos(a), 0, sin(a)) * 1.0 + Vector3(-sin(a), 0, cos(a)) * (-0.6 + i * 0.4)
			bx(Vector3(0.18, 0.12, 0.18), at, "ffd21f" if k < 2 else "c9d1e2")
	for e: Array in [[Vector3(-2.3, 0, 1.6), "ef3b4a"], [Vector3(2.3, 0, 1.6), "2f8cff"], [Vector3(2.3, 0, -1.7), "ff9f1c"]]:
		cy(0.35, 0.8, e[0], e[1])
	var iron := Node3D.new()
	w.add_child(iron)
	iron.position = Vector3(-1.2, 0.2, 0.3)
	iron.rotation = Vector3(0.5, 0, 0.75)
	cy(0.03, 0.8, Vector3.ZERO, "ffb020", 0.12, iron)
	cy(0.14, 1.3, Vector3(0, 0.8, 0), "c9d1e2", -1, iron)
	cy(0.34, 2.3, Vector3(0, 2.1, 0), "2f74d8", -1, iron)
	ball(0.2, Vector3(-1.2, 0.2, 0.3), Color("fff0a0"), null, true)
	var hot := Vector2(292, 640)
	paint(func(c: Control) -> void:
		c.draw_arc(hot, 72, -PI / 2.0, PI * 1.5, 40, Color(1, 1, 1, 0.6), 16, true)
		c.draw_arc(hot, 72, -PI / 2.0, PI * 0.75, 40, Color("3cbf4f"), 16, true))
	hud("SOLDADURA", "Mantén en cada punto y suelta con el anillo en verde", 0.5, "8 de 16 puntos", "2fa84f")
	await snap("soldadura")


# ---------------------------------------------------------------- alta tecnología
func montaje() -> void:
	await stage("d3e4ff", Vector3(0, 2.4, 0), 12.5, -32.0, 34.0)
	bx(Vector3(6, 0.3, 8), Vector3(0, -1.6, 0), "a9c4f2")
	var layers: Array = [["1d2b5e", 0.3, 0.0], ["3fcf5e", 0.16, 1.2], ["ff9f1c", 0.3, 2.2]]
	for l: Array in layers:
		bx(Vector3(2.8, l[1], 5.2), Vector3(0, l[2] - 0.8, 0), l[0])
	for i: int in 3:
		bx(Vector3(0.7, 0.2, 0.7), Vector3(-0.7 + i * 0.7, 0.56, -1.4 + i * 1.2), ["1d2b5e", "ffd21f", "ef3b4a"][i])
	bx(Vector3(2.8, 0.16, 5.2), Vector3(0, 3.0, 0), "7fd0ff").material_override = skin(Color(0.5, 0.82, 1.0, 0.55))
	for z: float in [-2.4, 2.4]:
		for x: float in [-1.3, 1.3]:
			bx(Vector3(0.05, 3.6, 0.05), Vector3(x, -0.7, z), "ffffff")
	var names: Array = [["7fd0ff", "Pantalla"], ["2f74d8", "Altavoz"], ["ff9f1c", "Batería"]]
	for i: int in 3:
		var p := Kit.panel(Kit.WHITE, 22, 6, 10, Kit.GREEN if i == 0 else Color("c9d1e2"), 5)
		var v := Kit.vbox(4)
		var s := Kit.panel(Color(names[i][0]), 12, 0, 0)
		s.custom_minimum_size = Vector2(150, 74)
		v.add_child(s)
		v.add_child(Kit.text(names[i][1], 24, Kit.NAVY))
		p.add_child(v)
		Kit.place(u, p, Vector2(66 + i * 206, 838))
	hand(Vector2(150, 880))
	hud("MONTAJE", "Elige la pieza que toca y bájala hasta que encaje", 0.75, "Pieza 4 de 5 · móvil", "2f74d8")
	await snap("montaje")


func drone(p: Node3D, at: Vector3, s: float = 1.0) -> Node3D:
	var d := Node3D.new()
	p.add_child(d)
	d.position = at
	d.scale = Vector3.ONE * s
	bx(Vector3(1.0, 0.4, 1.3), Vector3.ZERO, "ffffff", d)
	bx(Vector3(0.6, 0.2, 0.7), Vector3(0, 0.4, 0), "2f74d8", d)
	ball(0.2, Vector3(0, 0.0, 0.7), Color("16224d"), d)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			bx(Vector3(0.9, 0.12, 0.12), Vector3(x * 0.6, 0.2, z * 0.8), "8d98b8", d)
			cy(0.1, 0.3, Vector3(x, 0.15, z), "5a6b92", -1, d)
			cy(0.6, 0.04, Vector3(x, 0.46, z), "ff9f1c", -1, d).material_override = skin(Color(1.0, 0.62, 0.1, 0.6))
	return d


func dron() -> void:
	await stage("9fd8ff", Vector3(0, 0, 0), 14.0, -20.0, 26.0)
	for i: int in 5:
		var r := ring(1.7, 0.2, Vector3(sin(i * 1.3) * 2.0, 1.6 - i * 0.2 + sin(i) * 0.6, 5.0 - i * 5.0), "3cbf4f" if i == 1 else "ffd21f")
		r.rotation.x = PI / 2.0
	drone(w, Vector3(-1.4, -1.0, 6.4), 1.5).rotation = Vector3(0.15, PI, 0.2)
	for i: int in 10:
		var c := Vector3(-7 + (i * 37 % 15), -6.0, -10 + (i * 23 % 20))
		bx(Vector3(2.2, 1.4 + i % 3, 2.2), c, ["ffd9a8", "ffb3a0", "cfe3ff", "e9d9ff"][i % 4])
		bx(Vector3(2.4, 0.3, 2.4), c + Vector3(0, 1.4 + i % 3, 0), ["ef6f5a", "2f74d8", "8b5fd6"][i % 3])
	bx(Vector3(60, 0.2, 60), Vector3(0, -6.2, 0), "8fd46f")
	hand(Vector2(560, 860))
	hud("VUELO DE PRUEBA", "Lleva el dron por los aros antes de venderlo", 0.4, "2 de 5 aros · 14 s", "2f74d8")
	await snap("dron")


func sierra() -> void:
	await stage("f1dcc0", Vector3(0, 0.6, 0), 10.5, -24.0, 42.0)
	bx(Vector3(20, 0.2, 20), Vector3(0, -0.8, 0), "e3c59b")
	bx(Vector3(7.6, 0.8, 6.2), Vector3(0, -0.7, 0), "8d98b8")
	var log3 := cy(0.95, 5.4, Vector3.ZERO, "a8683a", -1, null, 18)
	log3.rotation.x = PI / 2.0
	log3.position = Vector3(-0.6, 1.0, 0.4)
	var end := cy(0.9, 0.08, Vector3.ZERO, "f2cf95", -1, null, 18)
	end.rotation.x = PI / 2.0
	end.position = Vector3(-0.6, 1.0, 3.14)
	var saw := cy(1.5, 0.1, Vector3.ZERO, "e8edf6", -1, null, 26)
	saw.rotation.z = PI / 2.0
	saw.position = Vector3(0.5, 0.7, -0.6)
	for i: int in 3:
		bx(Vector3(1.0, 0.25, 5.0), Vector3(2.7, 0.1 + i * 0.28, 0.2), "f2cf95")
	for i: int in 9:
		bx(Vector3(0.12, 0.08, 0.12), Vector3(0.6 + sin(i * 2.0) * 0.7, 0.6 + (i % 4) * 0.3, 0.8 + cos(i) * 0.7), "ffe0a0")
	hand(Vector2(330, 760))
	hud("ASERRADERO", "Empuja el tronco: ni rápido ni parado", 0.6, "Tablas rectas: 7 de 9", "a8683a")
	await snap("sierra")


# ---------------------------------------------------------------- edificios
func lot(size: float = 9.0) -> Node3D:
	var n := Node3D.new()
	w.add_child(n)
	bx(Vector3(size + 1.2, 0.2, size), Vector3(0, -0.2, 0), "9ad977", n)
	bx(Vector3(size + 0.2, 0.06, size - 1.0), Vector3(0, 0, 0), "d5d9e6", n)
	return n


func nave(n: Node3D, a: String, b: String, roof: String, h: float = 2.6, sz: Vector2 = Vector2(5.6, 3.8)) -> void:
	bx(Vector3(sz.x, h, sz.y), Vector3(-0.4, 0, -0.9), a, n)
	bx(Vector3(sz.x + 0.04, 0.5, sz.y + 0.04), Vector3(-0.4, 0, -0.9), b, n)
	bx(Vector3(sz.x + 0.5, 0.35, sz.y + 0.5), Vector3(-0.4, h, -0.9), roof, n)
	var f: float = -0.9 + sz.y / 2.0
	bx(Vector3(1.5, 1.7, 0.08), Vector3(-1.6, 0, f + 0.02), "3b4a6b", n)
	for i: int in 2:
		bx(Vector3(1.0, 0.8, 0.08), Vector3(0.2 + i * 1.4, 0.8, f + 0.02), "8fd4ff", n)


func toldo(n: Node3D, a: String, h: float = 2.0, z: float = 1.3) -> void:
	for i: int in 8:
		var s := bx(Vector3(0.7, 0.1, 1.2), Vector3(-2.85 + i * 0.7, h, z), a if i % 2 == 0 else "ffffff", n)
		s.rotation.x = 0.4


func shot_b(id: String, f: Callable) -> void:
	await stage("dcebff", Vector3(0, 1.7, 0), 11.4, -38.0, 34.0)
	var n := lot()
	f.call(n)
	await snap("b_" + id)


func edificios() -> void:
	await shot_b("limpieza", func(n: Node3D) -> void:
		nave(n, "d6f6f1", "27c3b6", "27c3b6")
		cy(0.8, 1.7, Vector3(-1.4, 2.9, -0.9), "ffffff", -1, n)
		cy(0.8, 0.5, Vector3(-1.4, 4.6, -0.9), "2f8cff", 0.3, n)
		cy(0.35, 0.5, Vector3(-1.4, 5.1, -0.9), "ff5f8f", -1, n)
		for i: int in 7:
			ball(0.25 + (i % 3) * 0.13, Vector3(-0.2 + i * 0.35, 3.3 + (i * 7 % 5) * 0.35, -0.7 + (i % 2) * 0.7), Color(0.75, 0.95, 1.0, 0.7), n)
		cy(0.7, 2.6, Vector3(3.4, 0, -1.6), "4ac8c0", -1, n)
		cy(0.7, 2.6, Vector3(3.4, 0, 0.1), "ffd21f", -1, n))
	await shot_b("papeleria", func(n: Node3D) -> void:
		nave(n, "fff3cf", "ffc928", "e0a100")
		var p := Node3D.new()
		n.add_child(p)
		p.position = Vector3(-2.6, 3.5, -0.9)
		p.rotation.z = -PI / 2.0
		cy(0.42, 3.4, Vector3(0, 0.6, 0), "ffb020", -1, p, 6)
		cy(0.42, 0.8, Vector3(0, 4.0, 0), "f2cf95", 0.04, p, 6)
		cy(0.44, 0.5, Vector3(0, 0.1, 0), "ff5f8f", -1, p, 12)
		for i: int in 3:
			var r := cy(0.7, 1.3, Vector3.ZERO, "ffffff", -1, n)
			r.rotation.x = PI / 2.0
			r.position = Vector3(3.3, 0.72 if i < 2 else 1.95, -2.4 + (i % 2) * 1.5 + (0.75 if i == 2 else 0.0)))
	await shot_b("textil", func(n: Node3D) -> void:
		nave(n, "ffe3ec", "ff8fb3", "e0528f")
		for i: int in 3:
			var x: float = -2.0 + i * 1.6
			cy(0.62, 0.18, Vector3(x, 2.95, -0.9), "f2cf95", -1, n)
			cy(0.45, 1.2, Vector3(x, 3.1, -0.9), ["2f8cff", "ffd21f", "3fcf5e"][i], -1, n)
			cy(0.62, 0.18, Vector3(x, 4.3, -0.9), "f2cf95", -1, n)
		for i: int in 4:
			var r := cy(0.36, 2.4, Vector3.ZERO, ["4aa8ff", "ff5f8f", "ffd21f", "8b5fd6"][i], -1, n)
			r.rotation.x = PI / 2.0
			r.position = Vector3(3.0 + (i % 2) * 0.76, 0.4 + (i / 2) * 0.72, -1.0))
	await shot_b("quimica", func(n: Node3D) -> void:
		nave(n, "e8deff", "7a4fd8", "5b34b0", 2.4, Vector2(4.2, 3.6))
		for i: int in 2:
			ball(1.05, Vector3(3.0, 1.5, -2.0 + i * 2.5), Color("ffffff"), n)
			for a: int in 4:
				bx(Vector3(0.12, 1.0, 0.12), Vector3(3.0 + cos(a * PI / 2 + 0.8) * 0.75, 0, -2.0 + i * 2.5 + sin(a * PI / 2 + 0.8) * 0.75), "8d98b8", n)
		cy(0.35, 4.6, Vector3(-3.2, 0, -2.4), "ff9f1c", -1, n)
		for i: int in 3:
			cy(0.38, 0.3, Vector3(-3.2, 1.4 + i * 1.3, -2.4), "ffffff", -1, n)
		var p := cy(0.14, 5.6, Vector3.ZERO, "3fcf5e", -1, n)
		p.rotation.z = PI / 2.0
		p.position = Vector3(0.2, 3.2, -0.6))
	await shot_b("metalurgia", func(n: Node3D) -> void:
		nave(n, "c3cad9", "8a94a8", "5a6478")
		cy(1.0, 2.4, Vector3(-1.6, 2.6, -1.1), "4b5468", 0.7, n)
		cy(0.72, 0.12, Vector3(-1.6, 5.0, -1.1), "ffb020", -1, n).material_override = skin(Color("ffb020"), true)
		for i: int in 3:
			var c := ring(0.62, 0.28, Vector3(3.2, 0.9 if i < 2 else 2.2, -2.2 + (i % 2) * 1.5 + (0.75 if i == 2 else 0.0)), ["d9782f", "b8c2d6", "d9782f"][i], n)
			c.rotation.x = PI / 2.0
		bx(Vector3(7.4, 0.35, 0.35), Vector3(0.6, 4.2, 1.7), "ffb020", n)
		for x: float in [-3.0, 4.1]:
			bx(Vector3(0.3, 4.2, 0.3), Vector3(x, 0, 1.7), "ffb020", n)
		bx(Vector3(0.1, 1.5, 0.1), Vector3(1.6, 2.7, 1.7), "3b4256", n)
		bx(Vector3(1.6, 0.4, 0.4), Vector3(1.6, 2.3, 1.7), "ef3b4a", n))
	await shot_b("electronica", func(n: Node3D) -> void:
		nave(n, "dff7e4", "3fcf5e", "2a8f58")
		bx(Vector3(2.4, 0.5, 2.4), Vector3(-0.8, 2.95, -0.9), "1d2b5e", n)
		bx(Vector3(1.1, 0.1, 1.1), Vector3(-0.8, 3.45, -0.9), "8fd4ff", n)
		for i: int in 4:
			for s: float in [-1.0, 1.0]:
				bx(Vector3(0.5, 0.15, 0.2), Vector3(-0.8 + s * 1.4, 3.0, -1.7 + i * 0.52), "ffd21f", n)
		for i: int in 2:
			cy(0.6, 2.2 + i * 0.6, Vector3(3.3, 0, -1.8 + i * 1.7), "ff9f1c" if i == 0 else "2f8cff", -1, n)
			cy(0.24, 0.25, Vector3(3.3, 2.2 + i * 0.6, -1.8 + i * 1.7), "c9d1e2", -1, n))
	await shot_b("tecnologia", func(n: Node3D) -> void:
		nave(n, "e6efff", "2f74d8", "1f4fa3", 2.2)
		ball(1.7, Vector3(-1.2, 2.5, -0.9), Color(0.55, 0.85, 1.0, 0.75), n)
		drone(n, Vector3(1.9, 4.2, -0.4), 0.75)
		cy(0.08, 3.6, Vector3(3.4, 0, -2.4), "8d98b8", -1, n)
		var d := cy(0.2, 0.5, Vector3(3.4, 3.4, -2.4), "ffffff", 0.95, n)
		d.rotation.z = -0.7
		for i: int in 3:
			var s := bx(Vector3(1.4, 0.08, 1.1), Vector3(3.3, 0.6, -1.0 + i * 1.3), "2447a8", n)
			s.rotation.x = 0.5)
	# Fábricas nuevas
	await shot_b("granja", func(n: Node3D) -> void:
		bx(Vector3(3.6, 2.2, 3.4), Vector3(-1.8, 0, -1.6), "d8432f", n)
		for i: int in 5:
			bx(Vector3(3.9 - i * 0.75, 0.32, 3.7), Vector3(-1.8, 2.2 + i * 0.32, -1.6), "7a4a2b", n)
		bx(Vector3(1.4, 1.6, 0.1), Vector3(-1.8, 0, 0.14), "ffffff", n)
		cy(0.75, 3.6, Vector3(0.9, 0, -2.3), "e8edf6", -1, n)
		ball(0.76, Vector3(0.9, 3.6, -2.3), Color("ef3b4a"), n)
		bx(Vector3(3.8, 0.1, 6.4), Vector3(3.0, 0.02, 0), "8a5a2b", n)
		for r: int in 5:
			for k: int in 7:
				ball(0.26, Vector3(1.6 + r * 0.7, 0.3, -2.7 + k * 0.9), Color(["5fbf3f", "ffb020"][r % 2]), n)
		for i: int in 2:
			var c := Vector3(-3.0 + i * 1.7, 0.4, 2.2)
			bx(Vector3(1.0, 0.6, 0.55), c, "ffffff", n)
			bx(Vector3(0.4, 0.3, 0.57), c + Vector3(0.1, 0.3, 0), "3b3b46", n)
			bx(Vector3(0.36, 0.36, 0.4), c + Vector3(0.66, 0.35, 0), "ffffff", n)
			for x: float in [-0.35, 0.35]:
				bx(Vector3(0.14, 0.42, 0.4), c + Vector3(x, -0.4, 0), "3b3b46", n))
	await shot_b("madera", func(n: Node3D) -> void:
		nave(n, "f2d9b0", "a8683a", "7a4a2b")
		var s := cy(1.4, 0.16, Vector3.ZERO, "e8edf6", -1, n, 24)
		s.rotation.x = PI / 2.0
		s.position = Vector3(-0.8, 3.6, 0.9)
		for i: int in 12:
			var t := bx(Vector3(0.3, 0.3, 0.16), Vector3(-0.8 + cos(i * TAU / 12) * 1.45, 3.45 + sin(i * TAU / 12) * 1.45, 0.9), "c3cad9", n)
			t.rotation.z = i * TAU / 12.0
		for i: int in 6:
			var l := cy(0.42, 2.8, Vector3.ZERO, "a8683a", -1, n)
			l.rotation.x = PI / 2.0
			l.position = Vector3(2.7 + [0, 0.86, 1.72, 0.43, 1.29, 0.86][i], 0.44 + [0, 0, 0, 0.74, 0.74, 1.48][i], -0.4))
	await shot_b("vidrio", func(n: Node3D) -> void:
		nave(n, "dff3f7", "35a7c4", "1f7f9c")
		for i: int in 3:
			var c := Color([Color(0.3, 0.8, 0.5, 0.75), Color(0.4, 0.75, 1.0, 0.75), Color(1.0, 0.7, 0.3, 0.8)][i])
			cy(0.48, 1.3, Vector3(-2.2 + i * 1.5, 2.95, -0.9), "ffffff", -1, n).material_override = skin(c)
			cy(0.46, 0.45, Vector3(-2.2 + i * 1.5, 4.25, -0.9), "ffffff", 0.17, n).material_override = skin(c)
			cy(0.17, 0.6, Vector3(-2.2 + i * 1.5, 4.7, -0.9), "ffffff", -1, n).material_override = skin(c)
		cy(1.0, 1.7, Vector3(3.3, 0, -0.9), "b5502f", 0.7, n)
		cy(0.4, 2.0, Vector3(3.3, 1.7, -0.9), "8a3a22", -1, n)
		bx(Vector3(0.8, 0.7, 0.1), Vector3(3.3, 0.3, 0.05), "ffb020", n).material_override = skin(Color("ffb020"), true))
	await shot_b("automocion", func(n: Node3D) -> void:
		nave(n, "ffe1dc", "ef3b4a", "b81c3a", 2.4)
		Kit.m3("toy_car_yellow", n, Vector3(-0.6, 2.75, -0.9), 2.3, 0.7)
		for i: int in 3:
			Kit.m3(["toy_car_blue", "toy_car_red", "toy_car_green"][i], n, Vector3(3.5, 0.05, -2.4 + i * 1.9), 1.05, 0.0))
	# Comercios
	await shot_b("super", func(n: Node3D) -> void:
		nave(n, "e9ffe9", "3cbf4f", "2f8f3d", 2.8)
		toldo(n, "3cbf4f", 2.1)
		bx(Vector3(1.9, 0.9, 1.1), Vector3(-0.4, 3.7, -0.6), "ef3b4a", n)
		for x: float in [-0.7, 0.7]:
			var r := cy(0.24, 0.2, Vector3.ZERO, "16224d", -1, n)
			r.rotation.x = PI / 2.0
			r.position = Vector3(-0.4 + x, 3.4, 0.0)
		bx(Vector3(0.9, 0.14, 0.2), Vector3(-1.7, 4.6, -0.6), "ef3b4a", n)
		for i: int in 3:
			Kit.m3("crate", n, Vector3(1.6 + i * 1.0, 0.05, 2.3), 0.8, 0.3))
	await shot_b("ropa", func(n: Node3D) -> void:
		nave(n, "fff0f6", "e0528f", "8b3fd1", 2.8, Vector2(4.8, 3.6))
		toldo(n, "e0528f", 2.1, 1.15)
		bx(Vector3(1.5, 1.7, 0.4), Vector3(-0.4, 3.3, 0.0), "4aa8ff", n)
		for x: float in [-1.0, 1.0]:
			var s := bx(Vector3(0.95, 0.6, 0.4), Vector3(-0.4 + x * 1.05, 4.2, 0.0), "4aa8ff", n)
			s.rotation.z = x * -0.5
		for i: int in 2:
			Kit.m3("person_%d" % (i + 1), n, Vector3(2.6 + i, 0.05, 1.6), 0.7, 0.4))
	await shot_b("heladeria", func(n: Node3D) -> void:
		nave(n, "fff6e0", "8fe0d0", "ff9fc6", 2.4, Vector2(4.4, 3.4))
		toldo(n, "ff9fc6", 1.9, 1.05)
		cy(0.08, 1.9, Vector3(-0.4, 2.7, -0.8), "e8a552", 0.75, n)
		ball(0.85, Vector3(-0.4, 5.0, -0.8), Color("ff8fb3"), n)
		ball(0.62, Vector3(-0.4, 6.0, -0.8), Color("fff0c8"), n)
		ball(0.2, Vector3(-0.4, 6.7, -0.8), Color("ef3b4a"), n)
		for i: int in 2:
			cy(0.5, 0.08, Vector3(2.6 + i * 1.3, 0.8, 0.6 + i * 1.2), "ffffff", -1, n)
			cy(0.07, 0.8, Vector3(2.6 + i * 1.3, 0, 0.6 + i * 1.2), "8d98b8", -1, n))
	await shot_b("electrolinera", func(n: Node3D) -> void:
		bx(Vector3(6.6, 0.4, 3.6), Vector3(-0.2, 3.0, 0.4), "2f74d8", n)
		bx(Vector3(6.64, 0.14, 3.64), Vector3(-0.2, 3.1, 0.4), "3fcf5e", n)
		for x: float in [-2.8, 2.4]:
			bx(Vector3(0.3, 3.0, 0.3), Vector3(x, 0, -0.8), "ffffff", n)
		for i: int in 3:
			bx(Vector3(0.6, 1.5, 0.5), Vector3(-2.2 + i * 2.0, 0, -0.6), "ffffff", n)
			bx(Vector3(0.4, 0.4, 0.06), Vector3(-2.2 + i * 2.0, 0.9, -0.32), "3fcf5e", n)
			if i < 2:
				Kit.m3(["toy_car_blue", "toy_car_red"][i], n, Vector3(-2.2 + i * 2.0, 0.05, 1.3), 1.1, 0.0)
		bx(Vector3(2.4, 1.8, 2.0), Vector3(2.8, 0, -2.8), "eaf2ff", n))
	await shot_b("cine", func(n: Node3D) -> void:
		nave(n, "4a2f7a", "ffb020", "2c1a52", 3.2)
		bx(Vector3(4.6, 1.0, 0.5), Vector3(-0.4, 2.1, 1.3), "ffffff", n)
		for i: int in 9:
			ball(0.12, Vector3(-2.5 + i * 0.52, 3.2, 1.5), Color("ffd21f"), n, true)
			ball(0.12, Vector3(-2.5 + i * 0.52, 2.05, 1.5), Color("ffd21f"), n, true)
		bx(Vector3(1.9, 1.3, 1.0), Vector3(-0.4, 3.6, -0.8), "16224d", n)
		for x: float in [-0.5, 0.5]:
			var r := cy(0.6, 0.3, Vector3.ZERO, "c9d1e2", -1, n)
			r.rotation.x = PI / 2.0
			r.position = Vector3(-0.4 + x, 5.4, -0.8))
	# Ciudad y servicios
	await shot_b("ayuntamiento", func(n: Node3D) -> void: _townhall(n))
	await shot_b("escuela", func(n: Node3D) -> void:
		nave(n, "fff1d6", "ff9f1c", "d9582b", 2.6)
		var t := ring(0.75, 0.22, Vector3(-0.6, 4.0, 0.2), "ffd21f", n)
		t.rotation.x = PI / 2.0
		for i: int in 8:
			var g := bx(Vector3(0.4, 0.36, 0.34), Vector3(-0.6 + cos(i * TAU / 8) * 1.08, 3.82 + sin(i * TAU / 8) * 1.08, 0.2), "ffd21f", n)
			g.rotation.z = i * TAU / 8.0
		for i: int in 3:
			Kit.m3("worker_idle", n, Vector3(2.3 + i * 0.8, 0.05, 1.8 - i * 0.7), 0.7, 0.3))
	await shot_b("bomberos", func(n: Node3D) -> void:
		nave(n, "ffdcd6", "d8232f", "8a1d22", 2.6, Vector2(5.0, 3.6))
		bx(Vector3(1.3, 5.0, 1.3), Vector3(-2.9, 0, -2.0), "d8232f", n)
		bx(Vector3(1.6, 0.3, 1.6), Vector3(-2.9, 5.0, -2.0), "8a1d22", n)
		bx(Vector3(2.8, 1.0, 1.2), Vector3(2.4, 0.3, 2.2), "ef3b4a", n)
		bx(Vector3(0.8, 0.6, 1.1), Vector3(3.3, 1.3, 2.2), "8fd4ff", n)
		bx(Vector3(2.4, 0.14, 0.5), Vector3(2.0, 1.5, 2.2), "ffffff", n)
		for x: float in [1.5, 3.3]:
			var r := cy(0.36, 1.3, Vector3.ZERO, "16224d", -1, n)
			r.rotation.x = PI / 2.0
			r.position = Vector3(x, 0.36, 2.2))
	await shot_b("eolica", func(n: Node3D) -> void:
		for i: int in 3:
			var at := Vector3(-2.8 + i * 2.8, 0, -1.6 + (i % 2) * 2.6)
			cy(0.24, 5.2, at, "ffffff", 0.13, n)
			ball(0.26, at + Vector3(0, 5.3, 0.16), Color("c9d1e2"), n)
			for k: int in 3:
				var bl := Node3D.new()
				n.add_child(bl)
				bl.position = at + Vector3(0, 5.3, 0.3)
				bl.rotation.z = k * TAU / 3.0 + i * 0.5
				bx(Vector3(0.24, 2.1, 0.08), Vector3(0, 0.1, 0), "ffffff", bl)
		bx(Vector3(1.6, 1.2, 1.2), Vector3(3.0, 0, 2.2), "2f74d8", n))
	await shot_b("depuradora", func(n: Node3D) -> void:
		for i: int in 3:
			var at: Vector3 = [Vector3(-2.2, 0, -1.4), Vector3(1.6, 0, -1.6), Vector3(-0.6, 0, 1.9)][i]
			cy(1.5, 0.6, at, "c3cad9", -1, n, 28)
			cy(1.3, 0.05, at + Vector3(0, 0.6, 0), ["7a8f5a", "4a9fc0", "4ac8ff"][i], -1, n, 28)
			bx(Vector3(2.9, 0.14, 0.24), at + Vector3(0, 0.75, 0), "ffb020", n)
		nave_small(n, Vector3(3.2, 0, 1.8)))


func nave_small(n: Node3D, at: Vector3) -> void:
	bx(Vector3(1.8, 1.6, 1.8), at, "e6efff", n)
	bx(Vector3(2.0, 0.25, 2.0), at + Vector3(0, 1.6, 0), "2f8f6b", n)


func _townhall(n: Node3D) -> void:
	bx(Vector3(5.8, 2.6, 3.2), Vector3(0, 0.3, -0.8), "fbeed2", n)
	bx(Vector3(6.4, 0.3, 4.2), Vector3(0, 0, -0.6), "d9d2c0", n)
	for i: int in 4:
		bx(Vector3(6.2 - i * 0.6, 0.28, 3.6 - i * 0.5), Vector3(0, 2.9 + i * 0.28, -0.8), "c25b32", n)
	bx(Vector3(1.6, 5.4, 1.6), Vector3(0, 0.3, -0.4), "fff8e6", n)
	bx(Vector3(1.9, 0.25, 1.9), Vector3(0, 5.7, -0.4), "d9d2c0", n)
	cy(1.2, 1.5, Vector3(0, 5.95, -0.4), "c25b32", 0.05, n, 4)
	var k := cy(0.55, 0.1, Vector3.ZERO, "ffffff", -1, n)
	k.rotation.x = PI / 2.0
	k.position = Vector3(0, 4.7, 0.45)
	bx(Vector3(0.08, 0.4, 0.06), Vector3(0, 4.7, 0.52), "16224d", n)
	bx(Vector3(0.9, 1.5, 0.1), Vector3(0, 0.3, 0.42), "8a5a2b", n)
	for x: float in [-2.2, -1.3, 1.3, 2.2]:
		bx(Vector3(0.5, 1.1, 0.08), Vector3(x, 1.0, 0.84), "8fd4ff", n)
		bx(Vector3(0.6, 0.12, 0.3), Vector3(x, 0.85, 0.9), "ef5f8f", n)


# ---------------------------------------------------------------- la ciudad
func house(at: Vector3, col: String, roof: String, ry: float = 0.0) -> void:
	var n := Node3D.new()
	w.add_child(n)
	n.position = at
	n.rotation.y = ry
	bx(Vector3(2.0, 1.3, 1.8), Vector3.ZERO, col, n)
	for i: int in 4:
		bx(Vector3(2.3 - i * 0.55, 0.24, 2.0), Vector3(0, 1.3 + i * 0.24, 0), roof, n)
	bx(Vector3(0.42, 0.8, 0.06), Vector3(-0.4, 0, 0.92), "8a5a2b", n)
	bx(Vector3(0.5, 0.42, 0.06), Vector3(0.45, 0.45, 0.92), "8fd4ff", n)


func flats(at: Vector3, col: String, h: int) -> void:
	bx(Vector3(2.3, h * 0.9, 2.3), at, col)
	for y: int in h:
		for i: int in 3:
			bx(Vector3(0.4, 0.42, 0.06), at + Vector3(-0.7 + i * 0.7, 0.3 + y * 0.9, 1.17), "8fd4ff")
			bx(Vector3(0.06, 0.42, 0.4), at + Vector3(-1.17, 0.3 + y * 0.9, -0.7 + i * 0.7), "8fd4ff")
	bx(Vector3(2.5, 0.2, 2.5), at + Vector3(0, h * 0.9, 0), "ffffff")


func small(at: Vector3, s: float, f: Callable) -> void:
	var n := Node3D.new()
	w.add_child(n)
	n.position = at
	n.scale = Vector3.ONE * s
	f.call(n)


func pill(at: Vector2, wd: float, pic: Control, t: String) -> void:
	var p := Kit.panel(Color(0.09, 0.13, 0.3, 0.9), 24, 0, 6, Color.WHITE, 2)
	p.add_child(Kit.text(t, 25, Kit.WHITE, 5))
	Kit.place(u, p, at, Vector2(wd, 48))
	Kit.place(u, pic, at + Vector2(-20, -4), pic.custom_minimum_size)


func rb(at: Vector2, d: float, pic: String, col: Color, t: String, num: String = "") -> void:
	var s := Screen.new()
	var b: Control = s.round_btn("x", d, pic, col, t, num, func() -> void: pass)
	s.free()
	Kit.place(u, b, at)


func town() -> void:
	bx(Vector3(60, 0.2, 60), Vector3(0, -0.3, 0), "9ad977")
	for i: int in 5:
		var k: float = -16.0 + i * 8.0
		for ax: int in 2:
			bx(Vector3(60, 0.1, 1.9) if ax == 0 else Vector3(1.9, 0.1, 60), Vector3(0, -0.1, k) if ax == 0 else Vector3(k, -0.1, 0), "7d869c")
			for q: int in 28:
				var z: float = -28.0 + q * 2.1
				bx(Vector3(0.8, 0.02, 0.1) if ax == 0 else Vector3(0.1, 0.02, 0.8), Vector3(z, 0.01, k) if ax == 0 else Vector3(k, 0.01, z), "ffffff")
	for bxi: int in range(-2, 3):
		for bz: int in range(-2, 3):
			bx(Vector3(6.0, 0.12, 6.0), Vector3(bxi * 8 + 4, -0.1, bz * 8 + 4), "d9e6c0" if (bxi + bz) % 2 == 0 else "e6dfcc")
	var cols: Array = ["ffe3c2", "ffd0d8", "d6e8ff", "fff3b8", "d9f5d0", "eadbff"]
	var roofs: Array = ["d9582b", "2f74d8", "8b3fd1", "2f8f6b"]
	var k2: int = 0
	for b: Vector2i in [Vector2i(-2, -2), Vector2i(-2, 0), Vector2i(1, -2), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(-2, 1)]:
		for i: int in 4:
			house(Vector3(b.x * 8 + 4 - 1.5 + (i % 2) * 3.0, 0, b.y * 8 + 4 - 1.5 + (i / 2) * 3.0), cols[k2 % 6], roofs[k2 % 4])
			k2 += 1
		Kit.m3("tree", w, Vector3(b.x * 8 + 4, 0, b.y * 8 + 4), 0.8)
	for i: int in 4:
		flats(Vector3(-8 + 4 - 1.5 + (i % 2) * 3.0, 0, -16 + 4 - 1.5 + (i / 2) * 3.0), ["ffb38a", "8fc7ff", "ffd86b", "c9a5f0"][i], 3 + i % 3)
		flats(Vector3(0 + 4 - 1.5 + (i % 2) * 3.0, 0, 8 + 4 - 1.5 + (i / 2) * 3.0), ["8fe0c0", "ffb3c8", "ffd86b", "8fc7ff"][i], 2 + (i + 1) % 3)
	small(Vector3(4, 0, 4), 0.72, _townhall)
	small(Vector3(-4, 0, -4), 0.62, func(n: Node3D) -> void:
		nave(n, "e9ffe9", "3cbf4f", "2f8f3d", 2.8)
		toldo(n, "3cbf4f", 2.1))
	small(Vector3(4, 0, -4), 0.62, func(n: Node3D) -> void:
		nave(n, "fff0f6", "e0528f", "8b3fd1", 2.8)
		toldo(n, "e0528f", 2.1))
	small(Vector3(4, 0, -12), 0.62, func(n: Node3D) -> void:
		nave(n, "fff1d6", "ff9f1c", "d9582b", 2.6))
	bx(Vector3(5.6, 0.1, 5.6), Vector3(-4, 0.02, 4), "7fcc5a")
	cy(1.2, 0.3, Vector3(-4, 0.1, 4), "c3cad9")
	cy(1.0, 0.06, Vector3(-4, 0.4, 4), "4ac8ff")
	for i: int in 7:
		Kit.m3("tree", w, Vector3(-4 + cos(i * 0.9) * 2.4, 0.1, 4 + sin(i * 0.9) * 2.4), 0.9)
	for i: int in 9:
		Kit.m3(["toy_car_red", "toy_car_blue", "toy_car_yellow", "toy_car_green"][i % 4], w, Vector3(-14 + i * 3.6, 0.02, [-8.45, 0.45, 8.45][i % 3]), 0.42, PI / 2.0)
	for i: int in 16:
		Kit.m3("person_%d" % (i % 6), w, Vector3(-7.0 + (i * 29 % 15), 0.02, -6.7 + (i * 17 % 4) * 4.45), 0.45, i * 0.8)
	Kit.m3("truck", w, Vector3(8.45, 0, 3.0), 0.5, 0.0)


func ciudad() -> void:
	await stage("a8dcff", Vector3(0, 0, 0), 22.0, -45.0, 42.0)
	town()
	rb(Vector2(10, 8), 92, "c_carmen", Kit.BLUE, "")
	pill(Vector2(140, 18), 176, Kit.icon("coin", 50), "24.380")
	pill(Vector2(358, 18), 116, Kit.icon("gem", 48), "46")
	pill(Vector2(520, 18), 188, Kit.thumb("person_2", 52), "640")
	var p := Kit.panel(Color(1, 1, 1, 0.96), 24, 6, 12)
	var h := Kit.hbox(14)
	for e: Array in [["COMIDA", 0.85, "3cbf4f"], ["ROPA", 0.3, "ef3b4a"], ["TRABAJO", 0.65, "ff9f1c"], ["LUZ", 0.9, "3cbf4f"]]:
		var v := Kit.vbox(4)
		v.add_child(Kit.text(e[0], 21, Kit.NAVY))
		var b := Bar.new(142, 22, Color(e[2]))
		b.value = e[1]
		v.add_child(b)
		h.add_child(v)
	p.add_child(h)
	Kit.place(u, p, Vector2(28, 124), Vector2(664, 0))
	rb(Vector2(22, 1076), 164, "tree", Kit.BLUE, "POLÍGONO")
	rb(Vector2(534, 1076), 164, "worker_work", Kit.GREEN, "CONSTRUIR")
	await snap("ciudad")
	# Tocar un barrio
	await stage("a8dcff", Vector3(-1.0, 0, 3.0), 15.0, -45.0, 42.0)
	town()
	var q := Kit.panel(Kit.CREAM, 30, 8, 18, Kit.ORANGE, 4)
	var c := Kit.vbox(10)
	var t := Kit.text("Barrio del Parque · Nivel 2", 34, Kit.NAVY)
	c.add_child(t)
	c.add_child(Kit.text("160 vecinos · caben 200", 22, Color("5a648c")))
	for e: Array in [["Supermercado", "Tu fábrica de Alimentación", 0.85, "3cbf4f"], ["Tienda de ropa", "Falta: construye Textil", 0.3, "ef3b4a"], ["Parque", "Cerca de casa", 1.0, "3cbf4f"]]:
		var r := Kit.hbox(12)
		var v := Kit.vbox(2)
		v.custom_minimum_size = Vector2(330, 0)
		for k: int in 2:
			var l := Kit.text(e[k], 25 if k == 0 else 19, Kit.NAVY if k == 0 else Color("5a648c"))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			v.add_child(l)
		r.add_child(v)
		var b := Bar.new(260, 26, Color(e[3]))
		b.value = e[2]
		r.add_child(b)
		c.add_child(r)
	c.add_child(Kit.text("Con la ropa cubierta llegan 40 vecinos más", 22, Color("c25b00")))
	var hb := Kit.hbox(0)
	hb.add_child(Kit.button("MEJORAR · 18.000", Kit.GREEN, 30, 560, 92))
	c.add_child(hb)
	q.add_child(c)
	Kit.place(u, q, Vector2(24, 720), Vector2(672, 0))
	await snap("barrio")
