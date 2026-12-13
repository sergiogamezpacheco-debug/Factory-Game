extends Node
## Maquetas de las tres propuestas de río (PROPUESTA_RIO.md), con la cámara del mapa.
## Uso: xvfb-run godot --rendering-driver opengl3 res://mockups/rivers.tscn

const OUT: String = "res://test_output/rios/"
## Lienzo vertical en coordenadas locales: x = horizontal de la pantalla, z = vertical (+z abajo).
var root: Node3D
var ui: CanvasLayer


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Kit.world(self, Color("8fd0ff"), Color("e8f1ff"))
	var cam := Build.ortho_camera(self, Vector3(0, 0, 0), 23.0, 45.0, 52.0)
	cam.current = true
	ui = CanvasLayer.new()
	add_child(ui)
	for job: Array in [["rio_a", "A · Río natural", "Meandros, orillas de tierra, piedras, juncos y puente de piedra", _scene_a],
			["rio_b", "B · Canal industrial", "Muros de hormigón, esclusa, barcazas, dársena y escollera con faro", _scene_b],
			["rio_c", "C · Costa de postal", "Estuario, playa con sombrillas, isleta, rocas, olas y faro", _scene_c]]:
		root = Node3D.new()
		root.rotation.y = PI / 4.0
		add_child(root)
		(job[3] as Callable).call()
		var cap := _caption(str(job[1]), str(job[2]))
		for i: int in 6:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + str(job[0]) + ".png"))
		root.queue_free()
		cap.queue_free()
		await get_tree().process_frame
	print("RIOS OK")
	get_tree().quit()


func _caption(t: String, sub: String) -> Control:
	var p := Kit.panel(Color(1, 1, 1, 0.95), 22, 4, 14)
	var c := Kit.vbox(2)
	c.add_child(Kit.text(t, 34, Kit.NAVY))
	var s := Kit.text(sub, 20, Color("5a648c"))
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.custom_minimum_size = Vector2(620, 0)
	c.add_child(s)
	p.add_child(c)
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(holder)
	holder.add_child(p)
	p.position = Vector2(30, 34)
	return holder


# ---------------------------------------------------------------- utilidades de malla
func _mat(col: Color, water: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.25 if water else 0.95
	if water:
		m.metallic_specular = 0.7
	if col.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


## Franja entre dos polilíneas de igual longitud (alturas ya y yb).
func strip(a: PackedVector2Array, b: PackedVector2Array, ya: float, yb: float, col: Color, water: bool = false) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in a.size() - 1:
		var p0 := Vector3(a[i].x, ya, a[i].y)
		var p1 := Vector3(a[i + 1].x, ya, a[i + 1].y)
		var q0 := Vector3(b[i].x, yb, b[i].y)
		var q1 := Vector3(b[i + 1].x, yb, b[i + 1].y)
		for v: Vector3 in [p0, q0, p1, p1, q0, q1]:
			st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(col, water)
	mi.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	root.add_child(mi)


## Polígono plano relleno.
func poly(pts: PackedVector2Array, y: float, col: Color, water: bool = false) -> void:
	var idx: PackedInt32Array = Geometry2D.triangulate_polygon(pts)
	if idx.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i: int in idx:
		st.add_vertex(Vector3(pts[i].x, y, pts[i].y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(col, water)
	mi.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	root.add_child(mi)


## Línea central muestreada a lo largo de z.
func path(fx: Callable, z0: float, z1: float, step: float = 0.5) -> PackedVector2Array:
	var out := PackedVector2Array()
	var z: float = z0
	while z <= z1 + 0.001:
		out.append(Vector2(float(fx.call(z)), z))
		z += step
	return out


## Desplaza la línea a la derecha (d > 0) o a la izquierda (d < 0) según su normal.
func offset(line: PackedVector2Array, d: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in line.size():
		var a: Vector2 = line[maxi(i - 1, 0)]
		var b: Vector2 = line[mini(i + 1, line.size() - 1)]
		var t: Vector2 = (b - a).normalized()
		out.append(line[i] + Vector2(-t.y, t.x) * -d)
	return out


func offset_var(line: PackedVector2Array, f: Callable) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in line.size():
		var a: Vector2 = line[maxi(i - 1, 0)]
		var b: Vector2 = line[mini(i + 1, line.size() - 1)]
		var t: Vector2 = (b - a).normalized()
		out.append(line[i] + Vector2(-t.y, t.x) * -float(f.call(i, line[i])))
	return out


func rock(pos: Vector3, s: float, col: Color = Color("9aa1ad")) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 0.8
	sm.radial_segments = 6
	sm.rings = 3
	mi.mesh = sm
	mi.material_override = _mat(col)
	mi.position = pos
	mi.scale = Vector3(s, s * 0.7, s * 0.9)
	mi.rotation.y = pos.x * 1.7 + pos.z
	root.add_child(mi)


func reeds(pos: Vector3) -> void:
	for i: int in 6:
		var a: float = i * 1.1 + pos.x
		var h: float = 0.6 + fmod(absf(pos.z * 3.1 + i * 0.7), 0.5)
		var r := Kit.box3(root, Vector3(0.06, h, 0.06), pos + Vector3(cos(a) * 0.25, h / 2.0, sin(a) * 0.25), Color("4f9a3a"))
		r.rotation.z = (i - 2.5) * 0.08
	Kit.box3(root, Vector3(0.1, 0.22, 0.1), pos + Vector3(0.1, 0.75, 0), Color("8a5a2b"))


func duck(pos: Vector3, rot: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rot
	root.add_child(n)
	var b := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.25
	sm.height = 0.36
	sm.radial_segments = 8
	sm.rings = 4
	b.mesh = sm
	b.material_override = _mat(Color("ffffff"))
	n.add_child(b)
	Kit.box3(n, Vector3(0.16, 0.18, 0.16), Vector3(0, 0.22, -0.2), Color("2e8b57"))
	Kit.box3(n, Vector3(0.08, 0.05, 0.12), Vector3(0, 0.22, -0.32), Color("ffb020"))


func palm(pos: Vector3, h: float = 3.0) -> void:
	for i: int in 6:
		Build.cyl(root, 0.16 - i * 0.012, h / 6.0, pos + Vector3(i * 0.08, i * h / 6.0, 0), Color("a0743f") if i % 2 == 0 else Color("8a6233"), -1.0, 6)
	var top: Vector3 = pos + Vector3(0.48, h, 0)
	for k: int in 6:
		var leaf := Kit.box3(root, Vector3(1.5, 0.06, 0.38), top, Color("3aa64a") if k % 2 == 0 else Color("2f8f3f"))
		leaf.rotation = Vector3(0, k * TAU / 6.0, -0.35)
		leaf.position += Vector3(cos(k * TAU / 6.0), -0.2, -sin(k * TAU / 6.0)) * 0.6


func umbrella(pos: Vector3, col: Color) -> void:
	Build.cyl(root, 0.04, 1.4, pos, Color("ffffff"), -1.0, 6)
	Build.cyl(root, 0.85, 0.35, pos + Vector3(0, 1.3, 0), col, 0.05, 8)
	Kit.box3(root, Vector3(0.6, 0.03, 1.2), pos + Vector3(0.7, 0.02, 0.3), Color("ff7b54") if col != Color("ff7b54") else Color("4aa8ff"))


func gull(pos: Vector3) -> void:
	for s: float in [-1.0, 1.0]:
		var w := Kit.box3(root, Vector3(0.5, 0.05, 0.12), pos + Vector3(s * 0.22, 0, 0), Color("ffffff"))
		w.rotation.z = s * 0.35


func trees(count: int, seed_value: int, ok: Callable, area: Rect2, y: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var n: int = 0
	var tries: int = 0
	while n < count and tries < count * 30:
		tries += 1
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if not bool(ok.call(p)):
			continue
		n += 1
		Kit.m3("tree" if rng.randf() < 0.75 else "bush", root, Vector3(p.x, y, p.y), rng.randf_range(1.1, 1.7), rng.randf() * TAU)


# ---------------------------------------------------------------- A · Río natural
func _scene_a() -> void:
	var fx := func(z: float) -> float: return 2.6 * sin(z * 0.13 + 0.6) + 1.2 * sin(z * 0.33)
	var c: PackedVector2Array = path(fx, -34.0, 34.0)
	var grass := Color("74bf55")
	var top: float = 0.45
	var bl: PackedVector2Array = offset(c, -3.4)
	var br: PackedVector2Array = offset(c, 3.4)
	var left := PackedVector2Array([Vector2(-60, -34)])
	left.append_array(bl)
	left.append(Vector2(-60, 34))
	var right := PackedVector2Array([Vector2(60, 34)])
	var rb := br.duplicate()
	rb.reverse()
	right.append_array(rb)
	right.append(Vector2(60, -34))
	poly(left, top, grass)
	poly(right, top, grass)
	for s: float in [-1.0, 1.0]:
		strip(offset(c, s * 3.4), offset(c, s * 2.75), top, 0.14, Color("a8774a"))
		strip(offset(c, s * 2.75), offset(c, s * 2.15), 0.14, 0.07, Color("e8cf94"))
	strip(offset(c, -2.2), offset(c, 2.2), 0.08, 0.08, Color("5fc7f0"), true)
	strip(offset(c, -1.25), offset(c, 1.25), 0.09, 0.09, Color("2a86d8"), true)
	for s: float in [-1.0, 1.0]:
		strip(offset(c, s * 2.25), offset(c, s * 1.95), 0.1, 0.1, Color(1, 1, 1, 0.55))
	# Brillos del agua siguiendo la corriente
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i: int in 36:
		var k: int = rng.randi_range(2, c.size() - 3)
		var t: Vector2 = (c[k + 1] - c[k - 1]).normalized()
		var p: Vector2 = c[k] + Vector2(-t.y, t.x) * rng.randf_range(-1.4, 1.4)
		var sh := Kit.box3(root, Vector3(0.08, 0.02, rng.randf_range(0.6, 1.3)), Vector3(p.x, 0.11, p.y), Color(1, 1, 1, 0.8), true)
		sh.rotation.y = atan2(t.x, t.y)
	# Piedras, juncos, árboles
	for i: int in 18:
		var k: int = rng.randi_range(2, c.size() - 3)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var t2: Vector2 = (c[k + 1] - c[k - 1]).normalized()
		var p2: Vector2 = c[k] + Vector2(-t2.y, t2.x) * -side * rng.randf_range(2.0, 3.0)
		rock(Vector3(p2.x, 0.1, p2.y), rng.randf_range(0.4, 0.9))
	for i: int in 12:
		var k: int = rng.randi_range(2, c.size() - 3)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var t3: Vector2 = (c[k + 1] - c[k - 1]).normalized()
		var p3: Vector2 = c[k] + Vector2(-t3.y, t3.x) * -side * 2.5
		reeds(Vector3(p3.x, 0.1, p3.y))
	var far := func(p: Vector2) -> bool:
		return absf(p.x - float(fx.call(p.y))) > 4.6 and not (p.y > 0.5 and p.y < 4.5) and not (p.x < -4.0 and p.y > 8.0 and p.y < 17.0)
	trees(38, 11, far, Rect2(-13, -28, 26, 56), top)
	# Puente de piedra en arco y camino
	var bz: float = 2.5
	var bx: float = float(fx.call(bz))
	poly(PackedVector2Array([Vector2(-14, bz - 1.0), Vector2(bx - 3.6, bz - 1.0), Vector2(bx - 3.6, bz + 1.0), Vector2(-14, bz + 1.0)]), top + 0.01, Color("c9b28a"))
	poly(PackedVector2Array([Vector2(bx + 3.6, bz - 1.0), Vector2(14, bz - 1.0), Vector2(14, bz + 1.0), Vector2(bx + 3.6, bz + 1.0)]), top + 0.01, Color("c9b28a"))
	for i: int in 9:
		var a: float = PI * (i + 0.5) / 9.0
		var seg := Kit.box3(root, Vector3(0.95, 0.3, 2.0), Vector3(bx - cos(a) * 3.6, top + sin(a) * 0.9, bz), Color("bba98c"))
		seg.rotation.z = -(a - PI / 2.0) * 0.45
	for s: float in [-1.0, 1.0]:
		for i: int in 8:
			var a2: float = PI * (i + 0.5) / 8.0
			Kit.box3(root, Vector3(0.5, 0.35, 0.15), Vector3(bx - cos(a2) * 3.5, top + sin(a2) * 0.9 + 0.3, bz + s * 0.95), Color("9e8e74"))
	# Fábrica junto al camino, patos y barca
	var fac: Node3D = Build.building(root, "alimentacion", 6.0, 4.5)
	fac.position = Vector3(-8.0, top, 12.5)
	fac.rotation.y = PI / 2.0
	for d: Array in [[Vector3(fx.call(-8.0) + 0.6, 0.12, -8.0), 0.4], [Vector3(fx.call(-7.2) - 0.3, 0.12, -7.0), 0.2], [Vector3(fx.call(-6.2) + 0.2, 0.12, -6.3), 0.3]]:
		duck(d[0], d[1])
	Kit.m3("sailboat", root, Vector3(float(fx.call(16.0)), 0.05, 16.0), 1.2, PI)


# ---------------------------------------------------------------- B · Canal industrial
func _quay(r: Rect2, h: float = 0.6) -> void:
	Build.slab(root, Vector3(r.size.x, h, r.size.y), Vector3(r.get_center().x, 0, r.get_center().y), Color("9aa3b3"))


func _wall_edge(a: Vector2, b: Vector2) -> void:
	# Borde de muelle: línea amarilla y bolardos cada 3 m
	var d: Vector2 = b - a
	var n := Node3D.new()
	n.position = Vector3((a.x + b.x) / 2.0, 0, (a.y + b.y) / 2.0)
	n.rotation.y = -atan2(d.y, d.x)
	root.add_child(n)
	Kit.box3(n, Vector3(d.length(), 0.02, 0.22), Vector3(0, 0.61, 0), Color("ffc928"))
	var count: int = int(d.length() / 3.0)
	for i: int in count:
		var t: float = (i + 0.5) / float(count)
		Kit.m3("bollard", root, Vector3(a.x + d.x * t, 0.6, a.y + d.y * t), 1.1)


func lamp(pos: Vector3) -> void:
	Build.cyl(root, 0.06, 2.6, pos, Color("4b5468"), -1.0, 6)
	Kit.box3(root, Vector3(0.6, 0.08, 0.14), pos + Vector3(0.25, 2.6, 0), Color("4b5468"))
	Kit.box3(root, Vector3(0.24, 0.12, 0.2), pos + Vector3(0.48, 2.52, 0), Color("fff3a0"), true)


func _scene_b() -> void:
	Build.slab(root, Vector3(120, 0.1, 120), Vector3(0, -0.1, 0), Color("1f6f8b"))
	var w: float = 2.4
	# Muelles del canal
	_quay(Rect2(-40, -40, 40 - w, 46))
	_quay(Rect2(w, -40, 40 - w, 46))
	# Muros (cara interior más oscura)
	for s: float in [-1.0, 1.0]:
		Kit.box3(root, Vector3(0.12, 0.5, 46), Vector3(s * (w + 0.06), 0.35, -17), Color("7d8595"))
		_wall_edge(Vector2(s * (w + 0.1), -26), Vector2(s * (w + 0.1), 6))
		for z: float in [-20.0, -6.0, 2.0]:
			for k: int in 2:
				Kit.box3(root, Vector3(0.05, 0.55, 0.05), Vector3(s * (w - 0.05), 0.33, z + k * 0.4), Color("e8494f"))
			for k: int in 4:
				Kit.box3(root, Vector3(0.05, 0.04, 0.45), Vector3(s * (w - 0.05), 0.15 + k * 0.13, z + 0.2), Color("e8494f"))
	for z: float in [-22.0, -14.0, -2.0]:
		lamp(Vector3(-w - 0.6, 0.6, z))
		lamp(Vector3(w + 0.6, 0.6, z + 4.0))
	# Esclusa: dos pares de compuertas y caseta
	for gz: float in [-15.0, -9.0]:
		for s: float in [-1.0, 1.0]:
			var g := Kit.box3(root, Vector3(w * 1.08, 0.75, 0.22), Vector3(s * w * 0.48, 0.38, gz), Color("6b4a2b"))
			g.rotation.y = s * 0.22
			Kit.box3(root, Vector3(w * 1.08, 0.06, 0.3), Vector3(s * w * 0.48, 0.78, gz), Color("ffc928"))
	Kit.box3(root, Vector3(4.8, 0.02, 5.8), Vector3(0, 0.2, -12), Color("2b8aa6"))
	Build.slab(root, Vector3(2.0, 1.6, 1.8), Vector3(-w - 2.0, 0.6, -12), Color("f6ead2"))
	Build.slab(root, Vector3(2.3, 0.2, 2.1), Vector3(-w - 2.0, 2.2, -12), Color("e8494f"))
	var lk := Kit.label3(root, "ESCLUSA", Vector3(-w - 2.0, 3.0, -12), 110, Color("ffffff"))
	lk.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# Dársena
	_quay(Rect2(-40, 6, 31, 18))
	_quay(Rect2(9, 6, 31, 18))
	_quay(Rect2(-9, 6, 18, 0.01))
	for s: float in [-1.0, 1.0]:
		Kit.box3(root, Vector3(0.12, 0.5, 18), Vector3(s * 9.06, 0.35, 15), Color("7d8595"))
		_wall_edge(Vector2(s * 9.1, 7), Vector2(s * 9.1, 22))
	for s: float in [-1.0, 1.0]:
		Kit.box3(root, Vector3(9 - w, 0.5, 0.12), Vector3(s * (w + (9 - w) / 2.0), 0.35, 6.06), Color("7d8595"))
		_wall_edge(Vector2(s * w, 6.1), Vector2(s * 9.0, 6.1))
	# Escollera con faro y mar abierto
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i: int in 34:
		var x: float = rng.randf_range(-11.0, -1.4) if i % 2 == 0 else rng.randf_range(3.2, 11.0)
		rock(Vector3(x, 0.0, 24.0 + rng.randf_range(-0.7, 0.7)), rng.randf_range(0.8, 1.4), Color("8e959f"))
	Kit.m3("lighthouse", root, Vector3(-1.6, 0.3, 24.2), 0.9)
	Kit.box3(root, Vector3(60, 0.02, 30), Vector3(0, 0.02, 40), Color("1b62c4"))
	# Ondas del agua
	for i: int in 40:
		var p := Vector2(rng.randf_range(-w + 0.3, w - 0.3), rng.randf_range(-30, 6)) if i < 16 else Vector2(rng.randf_range(-8.5, 8.5), rng.randf_range(7, 23))
		Kit.box3(root, Vector3(rng.randf_range(0.5, 1.2), 0.02, 0.08), Vector3(p.x, 0.12, p.y), Color(0.75, 0.9, 1.0, 0.7), true)
	# Barcazas, grúa, contenedores, nave y fábrica
	Kit.m3("boat_small", root, Vector3(-6.5, 0.0, 13.0), 1.4, 0.0)
	Kit.m3("ferry", root, Vector3(6.4, -0.1, 15.5), 1.0, PI)
	Kit.m3("boat_small", root, Vector3(0.9, 0.0, -24.0), 1.1, PI)
	for lx: float in [10.2, 12.6]:
		for lz: float in [12.0, 15.0]:
			Build.slab(root, Vector3(0.25, 4.6, 0.25), Vector3(lx, 0.6, lz), Color("e8494f"))
	Build.slab(root, Vector3(6.0, 0.35, 0.45), Vector3(9.6, 5.2, 13.5), Color("ffc928"))
	Build.slab(root, Vector3(2.8, 0.35, 3.4), Vector3(11.4, 4.9, 13.5), Color("e8494f"))
	var cols: Array[String] = ["container_red", "container_blue", "container_yellow", "container_purple", "container_green"]
	for i: int in 8:
		Kit.m3(cols[i % cols.size()], root, Vector3(-12.0 + (i % 4) * 1.3, 0.6 + (i / 4) * 0.52, 18.5), 1.0, PI / 2.0)
	# Césped y árboles al fondo, carretera del muelle y naves
	for sx: float in [-1.0, 1.0]:
		Kit.box3(root, Vector3(4.0, 0.03, 34), Vector3(sx * 10.0, 0.62, -13.0), Color("74bf55"))
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 4
	for i: int in 14:
		var sx2: float = -1.0 if i % 2 == 0 else 1.0
		Kit.m3("tree", root, Vector3(sx2 * rng2.randf_range(8.6, 11.4), 0.62, rng2.randf_range(-29, 3)), rng2.randf_range(1.0, 1.5), rng2.randf() * TAU)
	for sx: float in [-1.0, 1.0]:
		Kit.box3(root, Vector3(2.2, 0.02, 34), Vector3(sx * 5.4, 0.62, -13.0), Color("5d6274"))
		for z: int in range(-29, 4, 3):
			Kit.box3(root, Vector3(0.12, 0.02, 1.2), Vector3(sx * 5.4, 0.64, z), Color("ffffff"))
	for i: int in 3:
		Build.slab(root, Vector3(3.6, 1.8, 2.6), Vector3(-11.5 + i * 0.0, 0.6, 9.5 + i * 3.4), Color("dfe6f0"))
		Build.slab(root, Vector3(3.8, 0.18, 2.8), Vector3(-11.5, 2.4, 9.5 + i * 3.4), [Color("2f74d8"), Color("e8494f"), Color("2aa198")][i])
	for i: int in 12:
		Kit.m3(cols[i % cols.size()], root, Vector3(11.0 + (i % 2) * 0.6, 0.6 + (i / 6) * 0.52, 17.0 + (i / 2 % 3) * 1.3), 1.0, 0.0)
	Kit.m3("boat_small", root, Vector3(-0.8, 0.0, -2.0), 0.9, 0.0)
	var fac: Node3D = Build.building(root, "golosinas", 7.0, 5.0)
	fac.position = Vector3(-8.0, 0.6, -6.0)
	fac.rotation.y = PI / 2.0
	Build.slab(root, Vector3(4.5, 2.2, 3.0), Vector3(8.0, 0.6, -18.0), Color("dfe6f0"))
	Build.slab(root, Vector3(4.8, 0.2, 3.3), Vector3(8.0, 2.8, -18.0), Color("2f74d8"))
	Kit.m3("truck", root, Vector3(6.0, 0.6, -6.0), 0.9, 0.0)


# ---------------------------------------------------------------- C · Costa de postal
func _scene_c() -> void:
	Build.slab(root, Vector3(140, 0.1, 140), Vector3(0, -0.12, 0), Color("1d7fd1"))
	var coast := func(x: float) -> float: return 3.0 + 1.4 * sin(x * 0.35) + 0.6 * sin(x * 0.9)
	var rx := func(z: float) -> float: return -2.0 + 0.8 * sin(z * 0.2)
	var hw := func(z: float) -> float: return 1.7 + maxf(0.0, z + 6.0) * 0.45
	var top: float = 0.4
	var cl := PackedVector2Array()
	var cs := PackedVector2Array()
	var x: float = -40.0
	while x <= 40.0:
		cl.append(Vector2(x, float(coast.call(x))))
		cs.append(Vector2(x, float(coast.call(x)) - 2.6))
		x += 0.5
	var c: PackedVector2Array = path(rx, -40.0, 4.0)
	var lft := offset_var(c, func(i: int, p: Vector2) -> float: return -float(hw.call(p.y)) - 0.9)
	var rgt := offset_var(c, func(i: int, p: Vector2) -> float: return float(hw.call(p.y)) + 0.9)
	# Tierra a cada lado (termina antes de la arena)
	var left := PackedVector2Array([Vector2(-60, -40)])
	for p: Vector2 in lft:
		if p.y < float(coast.call(p.x)) - 2.6:
			left.append(p)
	var lx_end: float = left[left.size() - 1].x
	for i: int in range(cs.size() - 1, -1, -1):
		if cs[i].x < lx_end:
			left.append(cs[i])
	left.append(Vector2(-60, cs[0].y))
	poly(left, top, Color("74bf55"))
	var right := PackedVector2Array([Vector2(60, -40), Vector2(60, cs[cs.size() - 1].y)])
	var tmp := PackedVector2Array()
	for p: Vector2 in rgt:
		if p.y < float(coast.call(p.x)) - 2.6:
			tmp.append(p)
	var rx_end: float = tmp[tmp.size() - 1].x
	for i: int in range(cs.size() - 1, -1, -1):
		if cs[i].x > rx_end:
			right.append(cs[i])
	tmp.reverse()
	right.append_array(tmp)
	poly(right, top, Color("74bf55"))
	# Playa: de la hierba al agua
	var sand := Color("f2dc9b")
	var cl_l := PackedVector2Array()
	var cs_l := PackedVector2Array()
	var cl_r := PackedVector2Array()
	var cs_r := PackedVector2Array()
	for i: int in cl.size():
		if cl[i].x < lx_end:
			cl_l.append(cl[i] + Vector2(0, 0.6))
			cs_l.append(cs[i])
		elif cl[i].x > rx_end:
			cl_r.append(cl[i] + Vector2(0, 0.6))
			cs_r.append(cs[i])
	strip(cs_l, cl_l, top, 0.03, sand)
	strip(cs_r, cl_r, top, 0.03, sand)
	# Orillas del río y desembocadura
	strip(lft, offset_var(c, func(i: int, p: Vector2) -> float: return -float(hw.call(p.y))), top, 0.05, sand)
	strip(offset_var(c, func(i: int, p: Vector2) -> float: return float(hw.call(p.y))), rgt, 0.05, top, sand)
	strip(offset_var(c, func(i: int, p: Vector2) -> float: return -float(hw.call(p.y))), offset_var(c, func(i: int, p: Vector2) -> float: return float(hw.call(p.y))), 0.06, 0.06, Color("43c9e0"), true)
	# Agua poco profunda turquesa y espuma de las olas
	var sh_a := PackedVector2Array()
	var sh_b := PackedVector2Array()
	for p: Vector2 in cl:
		sh_a.append(p + Vector2(0, 0.4))
		sh_b.append(p + Vector2(0, 4.5))
	strip(sh_a, sh_b, 0.02, 0.0, Color("3fd0dc"), true)
	for off: float in [0.8, 2.0, 3.4]:
		var fa := PackedVector2Array()
		var fb := PackedVector2Array()
		for p: Vector2 in cl:
			fa.append(p + Vector2(0, off + 0.15 * sin(p.x * 1.3 + off)))
			fb.append(p + Vector2(0, off + 0.28 + 0.15 * sin(p.x * 1.3 + off)))
		strip(fa, fb, 0.04, 0.04, Color(1, 1, 1, 0.75 - off * 0.12))
	# Isleta con palmeras y banco de arena
	var isl := PackedVector2Array()
	for i: int in 14:
		var a: float = i * TAU / 14.0
		isl.append(Vector2(5.5 + cos(a) * 2.6, 13.0 + sin(a) * 1.7))
	poly(isl, 0.18, sand)
	palm(Vector3(5.0, 0.18, 12.8), 2.8)
	palm(Vector3(6.3, 0.18, 13.6), 2.3)
	var bank := PackedVector2Array()
	for i: int in 12:
		var a2: float = i * TAU / 12.0
		bank.append(Vector2(-2.4 + cos(a2) * 1.6, 6.8 + sin(a2) * 0.7))
	poly(bank, 0.08, Color("f6e6b4"))
	# Promontorio de rocas con el faro
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i: int in 16:
		rock(Vector3(8.5 + rng.randf_range(-1.6, 1.6), rng.randf_range(0.0, 0.6), float(coast.call(8.5)) + rng.randf_range(-0.6, 1.8)), rng.randf_range(0.9, 1.6), Color("8e959f"))
	Kit.m3("lighthouse", root, Vector3(8.5, 0.9, float(coast.call(8.5)) + 0.4), 1.0)
	for i: int in 6:
		rock(Vector3(rng.randf_range(-10, 10), 0.0, rng.randf_range(10, 20)), rng.randf_range(0.6, 1.1), Color("8e959f"))
	# Sombrillas, palmeras y pasarela
	var ucol: Array[Color] = [Color("ff7b54"), Color("4aa8ff"), Color("ffd21f"), Color("e8494f")]
	for i: int in 4:
		var ux: float = -10.5 + i * 1.8
		umbrella(Vector3(ux, 0.22, float(coast.call(ux)) - 1.0), ucol[i])
	for px: float in [-12.0, 11.5, 13.0]:
		palm(Vector3(px, top, float(coast.call(px)) - 3.2), 2.6)
	for i: int in 7:
		Kit.box3(root, Vector3(1.0, 0.08, 0.95), Vector3(-6.2, 0.28, float(coast.call(-6.2)) - 0.6 + i), Color("b07a45"))
		for s: float in [-0.45, 0.45]:
			Build.cyl(root, 0.06, 0.4, Vector3(-6.2 + s, -0.1, float(coast.call(-6.2)) - 0.6 + i), Color("7a5230"), -1.0, 5)
	# Barcas, velero y gaviotas
	Kit.m3("boat_small", root, Vector3(-6.2, -0.05, float(coast.call(-6.2)) + 6.8), 1.0, 0.3)
	Kit.m3("boat_small", root, Vector3(1.5, -0.05, 18.0), 0.9, 1.9)
	Kit.m3("sailboat", root, Vector3(-3.0, 0.0, 16.0), 1.6, 0.8)
	for g: Vector3 in [Vector3(-2, 4.5, 9), Vector3(0, 5.2, 11), Vector3(3, 4.8, 8), Vector3(-6, 5.5, 4)]:
		gull(g)
	# Pueblo costero y fábrica tierra adentro
	trees(22, 3, func(p: Vector2) -> bool: return absf(p.x - float(rx.call(p.y))) > float(hw.call(p.y)) + 2.5 and p.y < float(coast.call(p.x)) - 3.5 and not (p.x > 2.0 and p.y < -8.0 and p.y > -20.0), Rect2(-13, -30, 26, 30), top)
	var fac: Node3D = Build.building(root, "jugueteria", 7.0, 5.0)
	fac.position = Vector3(7.5, top, -14.0)
	fac.rotation.y = PI / 2.0
