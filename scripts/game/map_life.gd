class_name MapLife
extends Node3D
## Vida del mapa: vehículos por las carreteras, humo de las fábricas con la cadena activa, obras al
## construir, zonas bloqueadas con personalidad, flores, ciudad al fondo, ciclo de día y noche,
## barco del puerto llegando y zarpando, gaviotas y barcas de pesca.

const NIGHT_BG := Color("1b2550")
const DUSK_BG := Color("f3b27a")

var ms: MapScreen
var company: Company
var vehicles: Array[Dictionary] = []
var smokes: Array[Dictionary] = []
var night_nodes: Array[Node3D] = []
var gulls: Array[Node3D] = []
var fishers: Array[Node3D] = []
var travel_boat: Node3D
var beam: Node3D
var train: Node3D
var env: Environment
var sun: DirectionalLight3D
var fill: DirectionalLight3D
var animated: Dictionary = {}
## Burbujas de aviso sobre las fábricas: uid -> {node, holder, key, panel, label}.
var icons: Dictionary = {}
var _disc_cache: Dictionary = {}
var _spawn_t: float = 0.0
var _check_t: float = 0.0
var _t: float = 0.0
var _phase: String = ""
var rng := RandomNumberGenerator.new()


func setup(map: MapScreen) -> void:
	ms = map
	company = map.company
	rng.seed = 2026
	for c: Node in ms.get_children():
		if c is WorldEnvironment and env == null:
			env = (c as WorldEnvironment).environment
		elif c is DirectionalLight3D:
			if sun == null:
				sun = c
			elif fill == null:
				fill = c
	_zones()
	_city()
	_flowers()
	_sea_life()
	update_daytime()


func cw(c: Vector2) -> Vector3:
	return ms.cell_to_world(c)


# ---------------------------------------------------------------- zonas bloqueadas con personalidad
func _sign(at: Vector2, text: String) -> void:
	var p: Vector3 = cw(at)
	var sg := Node3D.new()
	add_child(sg)
	sg.position = p
	sg.rotation.y = PI / 4.0
	for dx: float in [-2.0, 2.0]:
		Build.slab(sg, Vector3(0.25, 3.6, 0.25), Vector3(dx, 0, 0), Color("8a5a2b"))
	Build.slab(sg, Vector3(5.6, 2.6, 0.2), Vector3(0, 1.8, 0), Color("ffffff"))
	Build.slab(sg, Vector3(5.8, 0.5, 0.24), Vector3(0, 4.3, 0), Color("e8494f"))
	var l := Kit.label3(self, text, p + Vector3(0, 3.2, 0), 170, Color("e8494f"))
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.outline_size = 28
	l.outline_modulate = Color.WHITE


## Zonas que tiene props (para que el mapa no ponga árboles encima).
static func prop_rects() -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	for r: Array in Catalog.data()["map"].get("props", []):
		out.append(Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3])))
	return out


func _zones() -> void:
	var locked: Array = Catalog.data()["map"]["locked"]
	for z: Dictionary in locked:
		var r: Array = z["rect"]
		var name: String = str(z["name"])
		var lv: int = int(z["level"])
		if name.contains("oeste"):
			# Polígono químico: depósitos, tuberías y chimenea
			for i: int in 4:
				var tp: Vector3 = cw(Vector2(4.0 + (i % 2) * 3.5, 15.0 + (i / 2) * 3.5))
				Build.cyl(self, 1.3, 3.2, tp, Color("eef1f8"), -1.0, 16)
				Build.cyl(self, 1.32, 0.3, tp + Vector3(0, 2.2, 0), Color("e8494f"), -1.0, 16)
				Build.cyl(self, 1.0, 0.4, tp + Vector3(0, 3.2, 0), Color("c3c9d4"), 0.3, 16)
			Build.slab(self, Vector3(12, 0.25, 0.25), cw(Vector2(5.75, 16.75)) + Vector3(0, 1.4, 0), Color("ffc928"))
			Build.slab(self, Vector3(0.25, 0.25, 12), cw(Vector2(5.75, 16.75)) + Vector3(0, 1.0, 0), Color("2f74d8"))
			Build.cyl(self, 0.5, 8.0, cw(Vector2(10.5, 21.0)), Color("c3c9d4"), 0.35, 12)
			for k: int in 3:
				Build.cyl(self, 0.47 - k * 0.03, 0.4, cw(Vector2(10.5, 21.0)) + Vector3(0, 5.5 + k * 0.9, 0), Color("e8494f"), -1.0, 12)
			_sign(Vector2(10.5, 20.0), "SE VENDE\nNivel %d" % lv)
		elif name.contains("este"):
			# Zona tecnológica: placas solares, antenas y oficinas de cristal
			for i: int in 12:
				var sp: Vector3 = cw(Vector2(38.5 + (i % 4) * 2.0, 3.5 + (i / 4) * 2.4))
				var panel := Kit.box3(self, Vector3(3.4, 0.08, 1.9), sp + Vector3(0, 0.7, 0), Color("1d3f8c"))
				panel.rotation.x = -0.5
				Build.slab(self, Vector3(0.1, 0.6, 0.1), sp, Color("8a94a8"))
			for i: int in 2:
				var ap: Vector3 = cw(Vector2(44.5, 11.0 + i * 2.5))
				Build.cyl(self, 0.08, 5.0, ap, Color("dfe6f0"), -1.0, 6)
				var tip := Kit.box3(self, Vector3(0.25, 0.25, 0.25), ap + Vector3(0, 5.1, 0), Color("ff3b3b"), true)
				tip.add_to_group("blink")
			Build.slab(self, Vector3(4.0, 3.0, 3.0), cw(Vector2(40.0, 13.0)), Color(0.65, 0.88, 1.0))
			Build.slab(self, Vector3(4.2, 0.2, 3.2), cw(Vector2(40.0, 13.0)) + Vector3(0, 3.0, 0), Color("2f74d8"))
			_sign(Vector2(41.0, 20.5), "SE VENDE\nNivel %d" % lv)
		elif name.contains("norte"):
			# Estación de tren con vía y un tren que pasa
			var row: float = 6.5
			var track := Node3D.new()
			add_child(track)
			track.position = cw(Vector2(9.5, row))
			Build.slab(track, Vector3(94, 0.06, 1.6), Vector3(0, 0.01, 0), Color("b8a589"))
			for sz: float in [-0.45, 0.45]:
				Build.slab(track, Vector3(94, 0.08, 0.1), Vector3(0, 0.07, sz), Color("6b7186"))
			Build.slab(track, Vector3(0.6, 1.0, 2.0), Vector3(46.5, 0, 0), Color("e8494f"))
			Build.slab(self, Vector3(9.0, 2.4, 3.0), cw(Vector2(22.0, 4.2)), Color("f6ead2"))
			Build.slab(self, Vector3(9.6, 0.3, 3.6), cw(Vector2(22.0, 4.2)) + Vector3(0, 2.4, 0), Color("e8494f"))
			Build.slab(self, Vector3(9.0, 0.3, 1.6), cw(Vector2(22.0, 5.4)) + Vector3(0, 0.0, 0), Color("c3c9d4"))
			var st := Kit.label3(self, "ESTACIÓN", cw(Vector2(22.0, 5.0)) + Vector3(0, 2.0, 0.6), 90, Color("ffffff"))
			st.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			train = Node3D.new()
			add_child(train)
			Kit.box3(train, Vector3(4.0, 1.6, 1.4), Vector3(0, 1.0, 0), Color("e8494f"))
			Kit.box3(train, Vector3(1.2, 0.5, 1.2), Vector3(1.2, 2.0, 0), Color("2b2e3b"))
			for k: int in 3:
				Kit.box3(train, Vector3(4.2, 1.3, 1.4), Vector3(-4.6 - k * 4.6, 0.9, 0), [Color("2f74d8"), Color("ffc928"), Color("3fcf5e")][k])
			train.position = cw(Vector2(-20.0, row))
			_sign(Vector2(28.5, 11.0), "SE VENDE\nNivel %d" % lv)


# ---------------------------------------------------------------- ciudad al fondo y flores
func _city() -> void:
	var cols: Array[Color] = [Color("f6ead2"), Color("dfe6f0"), Color("ffd6c2"), Color("cfe3ff"), Color("e6d8ff")]
	for i: int in 34:
		var c := Vector2(rng.randf_range(-34.0, -14.0), rng.randf_range(-30.0, 30.0)) if i < 22 else Vector2(rng.randf_range(-20.0, 40.0), rng.randf_range(-34.0, -16.0))
		var h: float = rng.randf_range(4.0, 14.0)
		var w: float = rng.randf_range(3.0, 5.5)
		var col: Color = cols[i % cols.size()]
		Build.slab(self, Vector3(w, h, w), cw(c), col)
		Build.slab(self, Vector3(w + 0.2, 0.3, w + 0.2), cw(c) + Vector3(0, h, 0), col.darkened(0.25))
		for k: int in int(h / 1.6):
			var win := Kit.box3(self, Vector3(w + 0.04, 0.35, w + 0.04), cw(c) + Vector3(0, 1.0 + k * 1.6, 0), Color("ffe9a0"), true)
			win.visible = false
			night_nodes.append(win)


func _flowers() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.2
	sm.radial_segments = 6
	sm.rings = 2
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	sm.material = mat
	mm.mesh = sm
	var xf: Array[Transform3D] = []
	var cl: Array[Color] = []
	var palette: Array[Color] = [Color("ff6fa8"), Color("ffd21f"), Color("ffffff"), Color("b07cff"), Color("ff7b54")]
	var n: int = company.map_size()
	var o: Rect2i = company.base_open_rect()
	var centers: Array[Vector2] = []
	for i: int in 70:
		centers.append(Vector2(rng.randf_range(-8.0, n + 8.0), rng.randf_range(-8.0, n + 8.0)))
	for i: int in 560:
		var c: Vector2 = centers[i % centers.size()] + Vector2(rng.randf_range(-1.2, 1.2), rng.randf_range(-1.2, 1.2))
		var ci := Vector2i(floori(c.x), floori(c.y))
		if o.grow(1).has_point(ci) or ms._near_wet(ci) or absi(ci.y - company.road_row()) <= 1:
			continue
		var inside_prop: bool = false
		for r: Rect2i in prop_rects():
			inside_prop = inside_prop or r.grow(1).has_point(ci)
		if inside_prop:
			continue
		xf.append(Transform3D(Basis(), cw(c) + Vector3(0, 0.08, 0)))
		cl.append(palette[(i % centers.size()) % palette.size()])
	mm.instance_count = xf.size()
	for i: int in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, cl[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)


# ---------------------------------------------------------------- mar: gaviotas, barcas, faro
func _sea_life() -> void:
	for i: int in 5:
		var g := Node3D.new()
		add_child(g)
		for s: float in [-1.0, 1.0]:
			var w := Kit.box3(g, Vector3(0.7, 0.06, 0.16), Vector3(s * 0.3, 0, 0), Color("ffffff"))
			w.rotation.z = s * 0.35
		g.set_meta("ph", rng.randf() * TAU)
		g.set_meta("c", Vector2(rng.randf_range(8.0, 44.0), rng.randf_range(36.0, 44.0)))
		gulls.append(g)
	for i: int in 2:
		var b: Node3D = Kit.m3("boat_small", self, Vector3.ZERO, 0.8)
		b.set_meta("ph", i * 3.0)
		fishers.append(b)
	beam = Kit.box3(self, Vector3(1.1, 0.9, 1.1), cw(Vector2(37.0, 37.5)) + Vector3(0, MapScreen.WATER_Y + 4.1, 0), Color(1.0, 0.95, 0.55), true)
	beam.visible = false


# ---------------------------------------------------------------- fábricas: chimenea, humo y ventanas
## Llamado por el mapa al crear cada edificio.
func decorate(bd: Dictionary, n: Node3D) -> void:
	smokes = smokes.filter(func(e: Dictionary) -> bool: return is_instance_valid(e["node"]))
	night_nodes = night_nodes.filter(func(e: Node3D) -> bool: return is_instance_valid(e))
	if bd.has("factory"):
		var s: Array = Catalog.item(str(bd["kind"]))["size"]
		var w: float = float(s[0]) * ms.cell_size()
		var d: float = float(s[1]) * ms.cell_size()
		var cp := Vector3(-w / 2.0 + 0.7, 0, -d / 2.0 + 0.7)
		Build.cyl(n, 0.3, 4.2, cp, Color("9aa3b8"), 0.24, 10)
		Build.cyl(n, 0.31, 0.3, cp + Vector3(0, 3.6, 0), Color("e8494f"), -1.0, 10)
		var sm := CPUParticles3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.35
		sp.height = 0.6
		sp.radial_segments = 6
		sp.rings = 3
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.92, 0.92, 0.95, 0.75)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sp.material = mat
		sm.mesh = sp
		sm.amount = 10
		sm.lifetime = 2.6
		sm.direction = Vector3(0.3, 1, 0)
		sm.spread = 12.0
		sm.gravity = Vector3(0.25, 0.4, 0)
		sm.initial_velocity_min = 0.9
		sm.initial_velocity_max = 1.4
		sm.scale_amount_min = 0.6
		sm.scale_amount_max = 1.0
		var curve := Curve.new()
		curve.add_point(Vector2(0, 0.5))
		curve.add_point(Vector2(1, 1.8))
		sm.scale_amount_curve = curve
		sm.position = cp + Vector3(0, 4.3, 0)
		sm.emitting = false
		n.add_child(sm)
		sm.name = "Smoke"
		smokes.append({"node": sm, "uid": int(bd["uid"])})
	if bd.has("factory"):
		icons[int(bd["uid"])] = {"node": n, "holder": null, "key": "", "panel": "", "label": null}
		_update_icon(int(bd["uid"]))
		if Plant.building(bd["factory"]):
			_scaffold(n, bd)
	var uid: int = int(bd["uid"])
	if uid == company.last_built and not animated.has(uid) and str(bd["kind"]) not in ["carretera", "arbol", "seto"]:
		animated[uid] = true
		_build_anim(n, bd)


## Obra: andamio, grúa y polvo; después el edificio aparece con un rebote y confeti.
func _build_anim(n: Node3D, bd: Dictionary) -> void:
	var s: Array = Catalog.item(str(bd["kind"]))["size"]
	var w: float = float(s[0]) * ms.cell_size()
	var d: float = float(s[1]) * ms.cell_size()
	var site := Node3D.new()
	add_child(site)
	site.position = n.position
	site.rotation = n.rotation
	for x: float in [-w / 2.0 + 0.3, w / 2.0 - 0.3]:
		for z: float in [-d / 2.0 + 0.3, d / 2.0 - 0.3]:
			Build.slab(site, Vector3(0.1, 2.6, 0.1), Vector3(x, 0, z), Color("ffb020"))
	for y: float in [0.9, 1.8, 2.6]:
		Build.slab(site, Vector3(w - 0.4, 0.08, 0.1), Vector3(0, y, -d / 2.0 + 0.3), Color("ffb020"))
		Build.slab(site, Vector3(w - 0.4, 0.08, 0.1), Vector3(0, y, d / 2.0 - 0.3), Color("ffb020"))
	Build.slab(site, Vector3(0.25, 4.5, 0.25), Vector3(w / 2.0 + 0.4, 0, 0), Color("ffc928"))
	var jib := Kit.box3(site, Vector3(4.0, 0.2, 0.25), Vector3(w / 2.0 - 1.0, 4.5, 0), Color("ffc928"))
	var dust := CPUParticles3D.new()
	var dm := SphereMesh.new()
	dm.radius = 0.4
	dm.height = 0.6
	dm.radial_segments = 6
	dm.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.78, 0.65, 0.7)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.material = mat
	dust.mesh = dm
	dust.amount = 16
	dust.lifetime = 1.2
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(w / 2.0, 0.2, d / 2.0)
	dust.direction = Vector3.UP
	dust.initial_velocity_min = 0.5
	dust.initial_velocity_max = 1.2
	site.add_child(dust)
	n.scale = Vector3(1, 0.02, 1)
	var tw := site.create_tween()
	tw.tween_property(jib, "rotation:y", PI * 0.8, 1.6)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(dust) or not is_instance_valid(n):
			return
		dust.emitting = false
		var up := n.create_tween()
		up.tween_property(n, "scale", Vector3.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_confetti(n.position + Vector3(0, 3.0, 0))
		Sfx.play("perfect"))
	tw.tween_interval(0.6)
	tw.tween_callback(site.queue_free)


func _confetti(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.18, 0.04, 0.12)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = m
	p.mesh = bm
	p.amount = 40
	p.lifetime = 1.4
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 7.0
	var g := Gradient.new()
	g.set_color(0, Color("ff4b55"))
	g.set_color(1, Color("2f8cff"))
	g.add_point(0.33, Color("ffd21f"))
	g.add_point(0.66, Color("3fcf5e"))
	p.color_initial_ramp = g
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)


# ---------------------------------------------------------------- iconos sobre las fábricas
func _disc(col: Color) -> Texture2D:
	var key: String = col.to_html()
	if _disc_cache.has(key):
		return _disc_cache[key]
	var img := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	for y: int in 96:
		for x: int in 96:
			var d: float = Vector2(x - 47.5, y - 47.5).length()
			if d < 46.0:
				img.set_pixel(x, y, col if d > 38.0 else Color.WHITE)
	var tex := ImageTexture.create_from_image(img)
	_disc_cache[key] = tex
	return tex


func _update_icon(uid: int) -> void:
	if not icons.has(uid):
		return
	var e: Dictionary = icons[uid]
	var n: Node3D = e["node"]
	if not is_instance_valid(n):
		icons.erase(uid)
		return
	var b: Dictionary = company.factory_by_uid(uid)
	if not b.has("factory"):
		return
	var ic: Dictionary = Plant.map_icon(company, b["factory"])
	var key: String = str(ic.get("icon", ""))
	if e["label"] != null and is_instance_valid(e["label"]) and key == "⏳":
		(e["label"] as Label3D).text = str(ic["text"])
	if key == str(e["key"]):
		return
	e["key"] = key
	e["panel"] = str(ic.get("panel", ""))
	if e["holder"] != null and is_instance_valid(e["holder"]):
		(e["holder"] as Node3D).queue_free()
	e["holder"] = null
	e["label"] = null
	if key == "":
		return
	var h := Node3D.new()
	n.add_child(h)
	h.position = Vector3(0, 6.4, 0)
	h.set_meta("y", 6.4)
	h.set_meta("ph", float(uid) * 1.7)
	h.rotation.y = -n.rotation.y
	var sp := Sprite3D.new()
	sp.texture = _disc(ic["color"])
	sp.pixel_size = 0.042
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.shaded = false
	h.add_child(sp)
	var toward: Vector3 = Vector3(sin(PI / 4.0) * cos(deg_to_rad(52.0)), sin(deg_to_rad(52.0)), cos(PI / 4.0) * cos(deg_to_rad(52.0))) * 0.6
	match key:
		"🚚":
			Kit.m3("truck", h, toward + Vector3(0, -0.35, 0), 0.26, -PI / 4.0)
		"📦":
			Kit.m3("box", h, toward + Vector3(0, -0.45, 0), 1.2, PI / 4.0)
		"👷":
			Kit.m3("worker_idle", h, toward + Vector3(0, -0.8, 0), 1.1, PI / 4.0)
		"⬆":
			var head := Build.cyl(h, 0.6, 0.6, toward + Vector3(0, 0.0, 0), Color("3fcf5e"), 0.0, 4)
			head.rotation.y = PI / 4.0
			Build.slab(h, Vector3(0.36, 0.6, 0.36), toward + Vector3(0, -0.6, 0), Color("3fcf5e"))
		_:
			var t: String = {"⚠": "!", "💤": "Zz", "⏳": str(ic.get("text", ""))}.get(key, "!")
			var l := Kit.label3(h, t, toward, 150 if key == "⚠" else (90 if key == "💤" else 54), ic["color"] if key != "⏳" else Color("1d2b5e"))
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.outline_size = 10 if key != "⏳" else 0
			l.outline_modulate = Color("1d2b5e") if key == "⚠" else Color.WHITE
			if key == "⏳":
				e["label"] = l
	e["holder"] = h


## Burbuja tocada en la pantalla: {uid, panel} o {}.
func icon_hit(p: Vector2, cam: Camera3D) -> Dictionary:
	var best: Dictionary = {}
	var bd: float = 60.0
	for uid: int in icons:
		var e: Dictionary = icons[uid]
		if e["holder"] == null or not is_instance_valid(e["holder"]):
			continue
		var q: Vector2 = cam.unproject_position((e["holder"] as Node3D).global_position)
		if q.distance_to(p) < bd:
			bd = q.distance_to(p)
			best = {"uid": uid, "panel": e["panel"]}
	return best


## Andamio fijo mientras dura la obra de mejora.
func _scaffold(n: Node3D, bd: Dictionary) -> void:
	var s: Array = Catalog.item(str(bd["kind"]))["size"]
	var w: float = float(s[0]) * ms.cell_size()
	var d: float = float(s[1]) * ms.cell_size()
	for x: float in [-w / 2.0 + 0.3, w / 2.0 - 0.3]:
		for z: float in [-d / 2.0 + 0.3, d / 2.0 - 0.3]:
			Build.slab(n, Vector3(0.1, 3.6, 0.1), Vector3(x, 0, z), Color("ffb020"))
	for y: float in [1.2, 2.4, 3.6]:
		Build.slab(n, Vector3(w - 0.4, 0.08, 0.1), Vector3(0, y, d / 2.0 - 0.3), Color("ffb020"))
		Build.slab(n, Vector3(0.1, 0.08, d - 0.4), Vector3(w / 2.0 - 0.3, y, 0), Color("ffb020"))
	Build.slab(n, Vector3(0.25, 5.5, 0.25), Vector3(w / 2.0 + 0.5, 0, -d / 2.0 + 0.5), Color("ffc928"))
	var jib := Kit.box3(n, Vector3(4.5, 0.2, 0.25), Vector3(w / 2.0 - 1.2, 5.5, -d / 2.0 + 0.5), Color("ffc928"))
	var tw := jib.create_tween().set_loops()
	tw.tween_property(jib, "rotation:y", 0.8, 3.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(jib, "rotation:y", -0.4, 3.0).set_trans(Tween.TRANS_SINE)


# ---------------------------------------------------------------- vehículos
func _road_path(from: Vector2i, to: Vector2i, roads: Dictionary) -> Array[Vector2i]:
	var prev: Dictionary = {from: from}
	var q: Array[Vector2i] = [from]
	var head: int = 0
	while head < q.size():
		var c: Vector2i = q[head]
		head += 1
		if c == to:
			var out: Array[Vector2i] = [c]
			while prev[out[-1]] != out[-1]:
				out.append(prev[out[-1]])
			out.reverse()
			return out
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var nn: Vector2i = c + d
			if roads.has(nn) and not prev.has(nn):
				prev[nn] = c
				q.append(nn)
	return []


func _door_cell(b: Dictionary, roads: Dictionary) -> Vector2i:
	var r: Rect2i = company.footprint(str(b["kind"]), b["cell"], int(b["rot"]))
	for y: int in range(r.position.y - 1, r.end.y + 1):
		for x: int in range(r.position.x - 1, r.end.x + 1):
			var c := Vector2i(x, y)
			if not r.has_point(c) and roads.has(c):
				return c
	return Vector2i(-1, -1)


func _spawn_vehicle() -> void:
	if vehicles.size() >= 7:
		return
	var row: int = company.road_row()
	var n: int = company.map_size()
	var pts: Array[Vector3] = []
	var col := Color.WHITE
	var facts: Array[Dictionary] = company.factories()
	if not facts.is_empty() and rng.randf() < 0.6:
		var roads: Dictionary = company.connected_roads()
		var b: Dictionary = facts[rng.randi_range(0, facts.size() - 1)]
		var door: Vector2i = _door_cell(b, roads)
		if door.x < 0:
			return
		var edge := Vector2i(0 if rng.randf() < 0.5 else n - 1, row)
		var path: Array[Vector2i] = _road_path(edge, door, roads)
		if path.is_empty():
			return
		var f: Dictionary = b["factory"]
		var delivering: bool = not (f["shipments"] as Array).is_empty() or rng.randf() < 0.4
		if delivering:
			path.reverse()
		for c: Vector2i in path:
			pts.append(cw(Vector2(c) + Vector2(0.5, 0.5)))
		if delivering:
			pts.append(cw(Vector2(-12 if path[-1].x < n / 2 else n + 12, row + 0.5)))
		else:
			pts.insert(0, cw(Vector2(-12 if path[0].x < n / 2 else n + 12, row + 0.5)))
		col = Color("ffffff") if delivering else Color("ff8c1f")
		if rng.randf() < 0.2:
			Sfx.play("horn")
	else:
		var left: bool = rng.randf() < 0.5
		var lane: float = 0.3 if left else 0.7
		pts = [cw(Vector2(-14 if left else n + 14, row + lane)), cw(Vector2(n + 14 if left else -14, row + lane))]
	var v: Node3D = Kit.m3("truck", self, pts[0], 0.42)
	vehicles.append({"node": v, "pts": pts, "i": 0, "speed": rng.randf_range(4.5, 6.5)})


func _move_vehicles(delta: float) -> void:
	for v: Dictionary in vehicles.duplicate():
		var node: Node3D = v["node"]
		var pts: Array = v["pts"]
		var i: int = int(v["i"])
		if i >= pts.size() - 1:
			vehicles.erase(v)
			node.queue_free()
			continue
		var target: Vector3 = pts[i + 1]
		var to: Vector3 = target - node.position
		var step: float = float(v["speed"]) * delta
		if to.length() <= step:
			node.position = target
			v["i"] = i + 1
		else:
			node.position += to.normalized() * step
			node.rotation.y = atan2(-to.z, to.x)


# ---------------------------------------------------------------- día y noche (reloj real)
func hour() -> float:
	var forced: String = OS.get_environment("SF_HOUR")
	if forced != "":
		return float(forced)
	var t: Dictionary = Time.get_time_dict_from_system()
	return float(t["hour"]) + float(t["minute"]) / 60.0


func update_daytime() -> void:
	var h: float = hour()
	var ph: String = "dia"
	if h >= 21.0 or h < 6.5:
		ph = "noche"
	elif h >= 19.0 or h < 8.0:
		ph = "atardecer"
	if ph == _phase:
		return
	_phase = ph
	if env != null and sun != null:
		var v: Array = {
			"noche": [NIGHT_BG, Color("6a7cc4"), 0.32, Color("a9bcff"), 0.22, 0.08],
			"atardecer": [DUSK_BG, Color("ffd2b8"), 0.42, Color("ffad66"), 0.62, 0.22],
			"dia": [Color("a8dcff"), Color("e3ecff"), 0.5, Color("fff4e0"), 0.88, 0.3],
		}[ph]
		env.background_color = v[0]
		env.ambient_light_color = v[1]
		env.ambient_light_energy = v[2]
		sun.light_color = v[3]
		sun.light_energy = v[4]
		if fill != null:
			fill.light_energy = v[5]
	for nd: Node3D in night_nodes:
		if is_instance_valid(nd):
			nd.visible = ph == "noche"
	Sfx.ambient("amb_night" if ph == "noche" else "amb_day")
	for nd: Node in get_tree().get_nodes_in_group("night_light"):
		(nd as Node3D).visible = ph != "dia"
	if beam != null:
		beam.visible = ph != "dia"


## Cadena activa: alguna sección con trabajador y algo con lo que trabajar.
func chain_active(f: Dictionary) -> bool:
	for s: String in Company.SECTIONS:
		var hired: bool = false
		for p: Dictionary in f["sections"][s]:
			hired = hired or not (p["worker"] as Dictionary).is_empty()
		if hired and company.work_block(f, s) == "":
			return true
	return false


# ---------------------------------------------------------------- barco del puerto en ruta
func _port_boat() -> void:
	var b: Dictionary = company.port()
	var bd: Dictionary = Harbor.boat(b)
	if b.is_empty() or bd.is_empty() or str(b["port"]["state"]) != "viaje":
		if travel_boat != null:
			travel_boat.queue_free()
			travel_boat = null
		return
	var p: Dictionary = b["port"]
	var left: float = float(p["eta"]) - company.now()
	var cycle: float = float(bd["cycle"])
	var k: float = -1.0
	var arriving: bool = left < 25.0
	if arriving:
		k = 1.0 - clampf(left / 25.0, 0.0, 1.0)
	elif cycle - left < 25.0:
		k = 1.0 - clampf((cycle - left) / 25.0, 0.0, 1.0)
	if k < 0.0:
		if travel_boat != null:
			travel_boat.visible = false
		return
	var r: Rect2i = company.footprint("puerto", b["cell"], int(b["rot"]))
	var quay: Vector2i = b["quay"]
	var near: Vector3 = ms.rect_center(r) + Vector3(quay.x, 0, quay.y) * (3.0 * ms.cell_size() / 2.0 + 5.0)
	var far: Vector3 = near + Vector3(quay.x, 0, quay.y) * 40.0 + Vector3(25.0, 0, 0)
	if travel_boat == null:
		travel_boat = Kit.m3(str(bd["model"]), self, far, 1.0)
		Sfx.play("ship")
	travel_boat.visible = true
	var pos: Vector3 = far.lerp(near, k)
	var dir: Vector3 = (near - far).normalized() * (1.0 if arriving else -1.0)
	travel_boat.position = pos + Vector3(0, MapScreen.WATER_Y - 0.25 + sin(_t * 1.4) * 0.05, 0)
	travel_boat.rotation.y = atan2(-dir.x, -dir.z)


func _process(delta: float) -> void:
	_t += delta
	_spawn_t -= delta
	if _spawn_t <= 0.0:
		_spawn_t = rng.randf_range(2.5, 5.0)
		_spawn_vehicle()
	_move_vehicles(delta)
	_check_t -= delta
	if _check_t <= 0.0:
		_check_t = 1.0
		for s: Dictionary in smokes:
			if not is_instance_valid(s["node"]):
				continue
			var node: CPUParticles3D = s["node"]
			var b: Dictionary = company.factory_by_uid(int(s["uid"]))
			node.emitting = b.has("factory") and (chain_active(b["factory"]) or not (b["factory"].get("fault", {}) as Dictionary).is_empty())
			if b.has("factory"):
				var broken: bool = not (b["factory"].get("fault", {}) as Dictionary).is_empty()
				var mesh_mat: StandardMaterial3D = (node.mesh as SphereMesh).material
				mesh_mat.albedo_color = Color(0.2, 0.2, 0.22, 0.85) if broken else Color(0.92, 0.92, 0.95, 0.75)
		for uid: int in icons.keys():
			_update_icon(uid)
		update_daytime()
		_port_boat()
	for uid: int in icons:
		var hh: Variant = icons[uid]["holder"]
		if hh != null and is_instance_valid(hh):
			var h3 := hh as Node3D
			h3.position.y = float(h3.get_meta("y")) + sin(_t * 3.0 + float(h3.get_meta("ph"))) * 0.18
	for g: Node3D in gulls:
		var c: Vector2 = g.get_meta("c")
		var a: float = _t * 0.35 + float(g.get_meta("ph"))
		g.position = cw(c + Vector2(cos(a), sin(a)) * 3.5) + Vector3(0, 4.5 + sin(_t * 2.0 + a) * 0.3, 0)
		g.rotation.y = -a
		for w: Node in g.get_children():
			(w as Node3D).rotation.z = (0.35 + sin(_t * 8.0 + a) * 0.3) * signf((w as Node3D).position.x)
	for i: int in fishers.size():
		var b2: Node3D = fishers[i]
		var a2: float = _t * 0.03 + float(b2.get_meta("ph"))
		b2.position = cw(Vector2(14.0 + i * 16.0 + sin(a2) * 6.0, 42.0 + cos(a2) * 2.5)) + Vector3(0, MapScreen.WATER_Y - 0.15, 0)
		b2.rotation.y = -a2 + (PI if i == 1 else 0.0)
	if beam != null and _phase != "dia":
		beam.visible = fmod(_t, 2.0) < 1.2
	if train != null:
		# Va y viene entre la estación y las afueras, con parada en el andén
		var cyc: float = fmod(_t, 50.0)
		var k: float = 0.0
		if cyc < 15.0:
			k = smoothstep(0.0, 1.0, cyc / 15.0)
		elif cyc < 25.0:
			k = 1.0
		elif cyc < 40.0:
			k = 1.0 - smoothstep(0.0, 1.0, (cyc - 25.0) / 15.0)
		train.position = cw(Vector2(-12.0 + k * 38.0, 6.5))
	for n: Node in get_tree().get_nodes_in_group("blink"):
		(n as Node3D).visible = fmod(_t, 1.4) < 0.7
