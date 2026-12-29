class_name MapLife
extends Node3D
## Vida del mapa: camiones de cada compra, pedido y recogida, tren, humo de las fábricas con la cadena activa, obras al
## construir, zonas bloqueadas con personalidad, flores, ciudad al fondo, ciclo de día y noche,
## barco del puerto llegando y zarpando, gaviotas y barcas de pesca.

## Tamaño fijo en pantalla del cartel de obra: se lee igual de lejos que de cerca.
const SIGN_PX: float = 0.00105
const NIGHT_BG := Color("1b2550")
const DUSK_BG := Color("f3b27a")

## Sol del polígono: el mismo en el mapa y en el interior de las fábricas.
const SUN_DIR := Vector3(-44, -68, 0)

var ms: MapWorld
var company: Company
var vehicles: Array[Dictionary] = []
var smokes: Array[Dictionary] = []
var night_nodes: Array[Node3D] = []
var gulls: Array[Node3D] = []
var fishers: Array[Node3D] = []
var travel_boat: Node3D
var beam: Node3D
var train: Node3D
var train_x: float = 99.0
var _train_row: float = 37.5
var _train_in: bool = false
var _train_lv: int = -1
## Barreras del paso a nivel de la avenida: {pole, lamp}.
var barrier: Array[Dictionary] = []
## Vehículos de los viajes en marcha: id del viaje -> {node, pts, len, trip}.
var trucks: Dictionary = {}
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


func setup(map: MapWorld, host: Node) -> void:
	ms = map
	company = map.company
	rng.seed = 2026
	for c: Node in host.get_children():
		if c is WorldEnvironment and env == null:
			env = (c as WorldEnvironment).environment
		elif c is DirectionalLight3D:
			if sun == null:
				sun = c
			elif fill == null:
				fill = c
	_sea_life()
	update_daytime()


func cw(c: Vector2) -> Vector3:
	return ms.cell_to_world(c)


# ---------------------------------------------------------------- mar: gaviotas, barcas, faro
func _sea_life() -> void:
	for i: int in 5:
		var g := Node3D.new()
		add_child(g)
		for s: float in [-1.0, 1.0]:
			var w := Kit.box3(g, Vector3(0.7, 0.06, 0.16), Vector3(s * 0.3, 0, 0), Color("ffffff"))
			w.rotation.z = s * 0.35
		g.set_meta("ph", rng.randf() * TAU)
		g.set_meta("c", Vector2(rng.randf_range(8.0, 44.0), rng.randf_range(38.0, 46.0)))
		gulls.append(g)
	for i: int in 2:
		var b: Node3D = Kit.m3("boat_small", self, Vector3.ZERO, 0.8)
		b.set_meta("ph", i * 3.0)
		fishers.append(b)
	beam = Kit.box3(self, Vector3(1.4, 1.1, 1.4), cw(Vector2(2.5, 42.5)) + Vector3(0, MapWorld.WATER_Y + 6.3, 0), Color(1.0, 0.95, 0.55), true)
	beam.visible = false


# ---------------------------------------------------------------- fábricas: chimenea, humo y ventanas
## Llamado por el mapa al crear cada edificio.
func decorate(bd: Dictionary, n: Node3D) -> void:
	smokes = smokes.filter(func(e: Dictionary) -> bool: return is_instance_valid(e["node"]))
	night_nodes = night_nodes.filter(func(e: Node3D) -> bool: return is_instance_valid(e))
	if bd.has("factory"):
		var body: Node3D = n.get_meta("body", n)
		var w: float = 8.0
		var d: float = 6.0
		var cp := Vector3(-w / 2.0 + 0.7, 0, -d / 2.0 + 0.7)
		if str(bd["kind"]) != "floristeria":
			Build.cyl(body, 0.3, 4.2, cp, Color("9aa3b8"), 0.24, 10)
			Build.cyl(body, 0.31, 0.3, cp + Vector3(0, 3.6, 0), Color("e8494f"), -1.0, 10)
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
		body.add_child(sm)
		sm.name = "Smoke"
		smokes.append({"node": sm, "uid": int(bd["uid"])})
	if ms.inside < 0 and (bd.has("hall") or bd.has("fire") or bd.has("factory") or bd.has("cafe") or bd.has("port") or bd.has("rail")):
		icons[int(bd["uid"])] = {"node": n, "holder": null, "key": "", "panel": "", "label": null}
		_update_icon(int(bd["uid"]))
		if bd.has("factory") and Plant.building(bd["factory"]):
			_scaffold(n.get_meta("body", n), bd)
	if ms.inside >= 0:
		return
	var uid: int = int(bd["uid"])
	if uid == company.last_built and not animated.has(uid) and str(bd["kind"]) not in ["carretera", "arbol", "seto"]:
		animated[uid] = true
		company.last_built = -1
		_build_anim(n, bd)


## Obra: andamio, grúa y polvo; después el edificio aparece con un rebote y confeti.
func _build_anim(n: Node3D, bd: Dictionary) -> void:
	var wd: Vector2 = n.get_meta("wd", Vector2(company.brect(bd).size) * ms.cell_size())
	var w: float = wd.x - 1.0
	var d: float = wd.y - 1.0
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
				img.set_pixel(x, y, Color.WHITE if d > 39.0 else col)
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
	if b.is_empty():
		return
	# Solo tres avisos: avería o tarea («!»), monedas por cobrar y obra en marcha
	var ic: Dictionary = Plant.map_icon(company, b["factory"]) if b.has("factory") else {}
	if b.has("hall") and Hood.mood(company) <= float(Hood.cfg()["need"]):
		ic = {"icon": "!", "color": Color("ff8a1f")}
	if b.has("fire") and FireHouse.ready(company):
		ic = {"icon": "!", "color": Color("ff4b55")}
	if company.till_ready(b) and str(ic.get("icon", "")) not in ["⚠", "⏳"]:
		ic = {"icon": "💰", "color": Color("ffc21f")}
	var key: String = str(ic.get("icon", ""))
	if e["label"] != null and is_instance_valid(e["label"]) and key == "⏳":
		_work_sign(e, ic)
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
	if key == "⏳":
		h.position.y = 7.4
		h.set_meta("y", 7.4)
		var back := _strip(h, Color("16224d"), Vector2(230, 86), 2)
		back.name = "Back"
		_strip(h, Color("ffc21f"), Vector2(200, 24), 3, 24.0).name = "Fill"
		var tl := Kit.label3(h, "", Vector3.ZERO, 42, Color.WHITE)
		tl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tl.outline_size = 0
		tl.fixed_size = true
		tl.pixel_size = SIGN_PX
		tl.outline_modulate = Color("16224d")
		tl.no_depth_test = true
		tl.render_priority = 5
		tl.outline_render_priority = 4
		tl.offset = Vector2(0, 16)
		e["label"] = tl
		e["holder"] = h
		_work_sign(e, ic)
		return
	var sp := Sprite3D.new()
	sp.texture = _disc(ic["color"])
	sp.pixel_size = 0.042
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.shaded = false
	h.add_child(sp)
	var toward: Vector3 = Vector3(sin(PI / 4.0) * cos(deg_to_rad(52.0)), sin(deg_to_rad(52.0)), cos(PI / 4.0) * cos(deg_to_rad(52.0))) * 0.6
	if key == "💰":
		var coin := Build.cyl(h, 0.95, 0.24, toward, Color("ffcf2e"), -1.0, 20)
		coin.basis = Basis(Quaternion(Vector3.UP, toward.normalized()))
		var cl := Kit.label3(h, "$", toward * 1.6, 120, Color("fff1a8"))
		cl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		cl.outline_modulate = Color("b7790b")
		cl.pixel_size = 0.009
	else:
		var l := Kit.label3(h, "!", toward, 150, Color.WHITE)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.pixel_size = 0.0125
		l.outline_size = 0
	e["holder"] = h


## Tira de color que mira siempre a la cámara y se ve por delante de todo.
func _strip(h: Node3D, col: Color, px: Vector2, prio: int, down: float = 0.0) -> Sprite3D:
	var img := Image.create(int(px.x), int(px.y), false, Image.FORMAT_RGBA8)
	var r: float = minf(26.0, px.y / 2.0)
	for y: int in int(px.y):
		for x: int in int(px.x):
			var cx: float = clampf(x + 0.5, r, px.x - r)
			var cy: float = clampf(y + 0.5, r, px.y - r)
			if Vector2(x + 0.5 - cx, y + 0.5 - cy).length() <= r:
				img.set_pixel(x, y, col)
	var s := Sprite3D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.pixel_size = SIGN_PX
	s.fixed_size = true
	s.centered = false
	s.offset = Vector2(-px.x / 2.0, -px.y / 2.0 - down)
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.shaded = false
	s.no_depth_test = true
	s.render_priority = prio
	h.add_child(s)
	return s


## Tiempo que falta y barra de la obra, legibles desde cualquier distancia del mapa.
func _work_sign(e: Dictionary, ic: Dictionary) -> void:
	(e["label"] as Label3D).text = str(ic["text"])
	var fillb := (e["holder"] as Node3D).get_node("Fill") as Sprite3D
	fillb.region_enabled = true
	fillb.region_rect = Rect2(0, 0, 200.0 * clampf(float(ic.get("progress", 0.0)), 0.08, 1.0), 24)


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


## Esconde las burbujas de aviso mientras se mira una obra o un estreno.
func bubbles(on: bool) -> void:
	for uid: int in icons:
		var h: Variant = icons[uid]["holder"]
		if h != null and is_instance_valid(h):
			(h as Node3D).visible = on


## Obra de mejora: andamio alrededor de la nave, operarios, Paco dirigiendo y grúa que gira.
func _scaffold(n: Node3D, _bd: Dictionary) -> void:
	var w: float = 4.7
	var d: float = 3.7
	for x: int in 5:
		for z: float in [-d, d]:
			Build.slab(n, Vector3(0.11, 4.6, 0.11), Vector3(-w + x * w / 2.0, 0, z), Color("ffc21f"))
	for x: float in [-w, w]:
		for z: float in [-d / 3.0, d / 3.0]:
			Build.slab(n, Vector3(0.11, 4.6, 0.11), Vector3(x, 0, z), Color("ffc21f"))
	for y: float in [1.3, 2.7, 4.1]:
		for z: float in [-d, d]:
			Build.slab(n, Vector3(w * 2.0 + 0.5, 0.1, 0.6), Vector3(0, y, z), Color("c98b4e"))
		for x: float in [-w, w]:
			Build.slab(n, Vector3(0.6, 0.1, d * 2.0 + 0.4), Vector3(x, y, 0), Color("c98b4e"))
	for e: Array in [["worker_work", Vector3(-2.4, 2.8, d)], ["worker_carry", Vector3(1.6, 1.4, d)], ["worker_work", Vector3(w, 1.4, 0.8)], ["c_paco", Vector3(3.4, 0, d + 1.5)], ["worker_talk", Vector3(-3.8, 0, d + 1.4)]]:
		var p: Node3D = Kit.m3(str(e[0]), n, e[1], Kit.FOLK, 0.6)
		if str(e[0]) == "worker_carry":
			# Pasea el material por el andamio
			var tp := p.create_tween().set_loops()
			var x0: float = (e[1] as Vector3).x
			tp.tween_property(p, "rotation:y", -PI / 2.0, 0.2)
			tp.tween_property(p, "position:x", x0 - 3.2, 4.0)
			tp.tween_property(p, "rotation:y", PI / 2.0, 0.2)
			tp.tween_property(p, "position:x", x0, 4.0)
	Kit.m3("pallet_stack", n, Vector3(0.2, 0, d + 1.5), 0.8)
	Build.slab(n, Vector3(0.45, 8.6, 0.45), Vector3(-w - 1.0, 0, -d + 0.4), Color("ff9f1c"))
	var jib := Node3D.new()
	n.add_child(jib)
	jib.position = Vector3(-w - 1.0, 8.6, -d + 0.4)
	Kit.box3(jib, Vector3(9.0, 0.38, 0.4), Vector3(3.2, 0, 0), Color("ff9f1c"))
	Kit.box3(jib, Vector3(0.9, 0.7, 0.7), Vector3(-1.0, -0.1, 0), Color("5d6679"))
	Kit.box3(jib, Vector3(0.05, 2.6, 0.05), Vector3(6.4, -1.4, 0), Color("33405f"))
	Kit.box3(jib, Vector3(1.7, 0.3, 1.1), Vector3(6.4, -2.8, 0), Color("f8b3d2"))
	var tw := jib.create_tween().set_loops()
	tw.tween_property(jib, "rotation:y", 0.35, 4.0).set_trans(Tween.TRANS_SINE)
	tw.tween_property(jib, "rotation:y", -0.75, 4.0).set_trans(Tween.TRANS_SINE)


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


## Casilla de calle frente a la entrada de la parcela del edificio.
func _door_cell(b: Dictionary, roads: Dictionary) -> Vector2i:
	var r: Rect2i = company.brect(b)
	var fd: Vector2i = Company.face_dir(str(company.plot(str(b.get("plot", ""))).get("face", "s")))
	var mid := Vector2i(r.position.x + r.size.x / 2, r.position.y + r.size.y / 2)
	var c: Vector2i = Vector2i(mid.x, r.end.y) if fd.y > 0 else (Vector2i(mid.x, r.position.y - 1) if fd.y < 0 else (Vector2i(r.end.x, mid.y) if fd.x > 0 else Vector2i(r.position.x - 1, mid.y)))
	for k: int in 3:
		if roads.has(c + fd * k):
			return c + fd * k
	return Vector2i(-1, -1)


## Casilla de calle de donde sale o a donde llega un edificio (algunos la traen en sus datos).
func _gate(b: Dictionary, roads: Dictionary) -> Vector2i:
	var pl: Dictionary = company.plot(str(b.get("plot", "")))
	if pl.has("door"):
		return Vector2i(int(pl["door"][0]), int(pl["door"][1]))
	return _door_cell(b, roads)


## Vehículos ligados a lo que pasa en la empresa (Company.trips): compras, pedidos, residuos, obras,
## puerto y tren. Una fábrica parada no tiene ninguno.
func _sync_trips() -> void:
	var t: float = company.now()
	var limit: int = int(Catalog.data()["delivery"]["max_vehicles"])
	for tr: Dictionary in company.trips:
		var id: int = int(tr["id"])
		if trucks.has(id) or trucks.size() >= limit:
			continue
		var pts: Array[Vector3] = _trip_path(tr)
		if pts.size() < 2:
			continue
		var total: float = 0.0
		for i: int in pts.size() - 1:
			total += pts[i].distance_to(pts[i + 1])
		var yard: Array[Vector3] = _yard_path(tr, pts[-1] if bool(tr["in"]) else pts[0])
		var yl: float = 0.0
		if not yard.is_empty():
			var road_end: Vector3 = pts[-1] if bool(tr["in"]) else pts[0]
			var prev: Vector3 = road_end
			for p: Vector3 in yard:
				yl += prev.distance_to(p)
				prev = p
			if bool(tr["in"]):
				pts.append_array(yard)
			else:
				yard.reverse()
				yard.append_array(pts)
				pts = yard
			total += yl
		var bt: String = str(company.factory_by_uid(int(tr["uid"])).get("kind", ""))
		trucks[id] = {"node": _vehicle(str(tr["kind"]), int(tr["level"]), bt), "pts": pts, "len": total, "yard": yl, "trip": tr}
		if str(tr["kind"]) == "compra" and t - float(tr["t0"]) < 2.0 and rng.randf() < 0.35:
			Sfx.play("horn")


## Parte del viaje que el camión pasa parado en el muelle.
const DWELL: float = 0.3


func _trip_path(tr: Dictionary) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	var b: Dictionary = company.factory_by_uid(int(tr["uid"]))
	if b.is_empty():
		return pts
	var roads: Dictionary = company.road_cells()
	var n: int = company.map_size()
	var other: Dictionary = {}
	match str(tr["kind"]):
		"puerto", "puerto_tren":
			other = company.port()
		"traslado":
			other = company.factory_by_uid(int(tr.get("from", -1)))
			if other.is_empty():
				return pts
		"tren", "al_tren":
			other = Railway.terminal(company)
		"reciclaje":
			other = Recycle.plant_building(company)
	var west: bool = int(tr["id"]) % 2 == 0
	var from: Vector2i = _gate(other, roads) if not other.is_empty() else Vector2i(0 if west else n - 1, 1)
	var cells: Array[Vector2i] = _road_path(from, _gate(b, roads), roads)
	if other.is_empty():
		pts.append(cw(Vector2(-14 if west else n + 14, 1.5)))
	for c: Vector2i in cells:
		pts.append(cw(Vector2(c) + Vector2(0.5, 0.5)))
	if cells.is_empty():
		pts.clear()
	if not bool(tr["in"]):
		pts.reverse()
	return pts


## Sitio del patio donde para cada viaje (x en la parcela, con la calle en +z).
const DOCK_IN: float = 0.63
const DOCK_OUT: float = -4.03
const APRON_Z: float = 4.9


## Tramo final dentro de la parcela de una fábrica: explanada y, si se ve por dentro, el muelle.
func _yard_path(tr: Dictionary, road_end: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var b: Dictionary = company.factory_by_uid(int(tr["uid"]))
	if not b.has("factory"):
		return out
	var kind: String = str(tr["kind"])
	var x: float = DOCK_IN if bool(tr["in"]) else DOCK_OUT
	if kind in ["residuos", "reciclaje"]:
		x = -4.9
	elif kind == "obra":
		x = -1.6
	var face: String = str(company.plot(str(b.get("plot", ""))).get("face", "s"))
	var rot: float = MapScenery.face_rot(face)
	var gate: Vector3 = (road_end - ms.rect_center(company.brect(b))).rotated(Vector3.UP, -rot)
	# Los tráileres son más largos: maniobran y paran más cerca de la calle
	var long: bool = ms.inside >= 0 and int(tr["level"]) >= 6 and not kind in CONTAINER
	var az: float = 6.6 if long else APRON_Z
	var local: Array[Vector3] = [Vector3(gate.x, 0, az), Vector3(x, 0, az)]
	if int(b["uid"]) == ms.inside and x in [DOCK_IN, DOCK_OUT]:
		local.append(Vector3(x, 0, 5.2 if long else 3.15))
	for p: Vector3 in local:
		out.append(ms.rect_center(company.brect(b)) + p.rotated(Vector3.UP, rot) + Vector3(0, 0.1, 0))
	return out


## Contenedor que lleva encima cada tipo de viaje.
const CONTAINER: Dictionary = {"puerto": "container_red", "tren": "container_blue", "al_tren": "container_yellow", "puerto_tren": "container_green", "traslado": "container_purple"}


## Furgoneta, camión o tráiler según el nivel de la fábrica; camión de basura y de obra aparte.
func _vehicle(kind: String, lv: int, type: String = "") -> Node3D:
	var v := Node3D.new()
	add_child(v)
	match kind:
		"residuos", "reciclaje", "externo":
			Kit.box3(v, Vector3(2.3, 0.18, 0.95), Vector3(0, 0.25, 0), Color("39415a"))
			Kit.box3(v, Vector3(1.55, 0.95, 0.95), Vector3(-0.35, 0.8, 0), Color("3cbf4f"))
			Kit.box3(v, Vector3(0.25, 0.7, 0.8), Vector3(-1.2, 0.68, 0), Color("25934a"))
			Kit.box3(v, Vector3(0.65, 0.8, 0.9), Vector3(0.82, 0.72, 0), Color("ffffff"))
			Kit.box3(v, Vector3(0.05, 0.3, 0.7), Vector3(1.16, 0.88, 0), Color("a8e4ff"))
		"obra":
			Kit.box3(v, Vector3(2.4, 0.18, 0.95), Vector3(0, 0.25, 0), Color("39415a"))
			Kit.box3(v, Vector3(1.5, 0.5, 0.95), Vector3(-0.4, 0.6, 0), Color("ffc928"))
			Kit.box3(v, Vector3(1.3, 0.25, 0.75), Vector3(-0.4, 0.9, 0), Color("b98a5e"))
			Kit.box3(v, Vector3(0.65, 0.85, 0.9), Vector3(0.82, 0.75, 0), Color("ffb020"))
		_:
			if lv <= 2 and kind in ["compra", "pedido"]:
				Kit.box3(v, Vector3(1.5, 0.75, 0.8), Vector3(-0.1, 0.62, 0), Color("ffffff"))
				Kit.box3(v, Vector3(0.45, 0.45, 0.78), Vector3(0.82, 0.47, 0), Color("ffffff"))
				Kit.box3(v, Vector3(1.52, 0.16, 0.82), Vector3(-0.1, 0.5, 0), Color("ff9f1c") if kind == "compra" else Color("2f74d8"))
				Kit.box3(v, Vector3(0.3, 0.3, 0.7), Vector3(0.68, 0.82, 0), Color("a8e4ff"))
				for wx: float in [-0.55, 0.65]:
					var axle := Build.cyl(v, 0.19, 0.84, Vector3(wx, 0.19, -0.42), Color("2b2e3b"), -1.0, 10)
					axle.rotation.x = PI / 2.0
					axle.position = Vector3(wx, 0.19, 0)
			else:
				Kit.m3("truck", v, Vector3.ZERO, 0.42)
				if type == "alimentacion" and lv >= 7 and not kind in CONTAINER:
					Kit.box3(v, Vector3(1.45, 0.14, 0.82), Vector3(-0.34, 1.12, 0), Color("55b7f0"))
				if kind in CONTAINER:
					Kit.m3(CONTAINER[kind], v, Vector3(-0.35, 0.36, 0), 1.25)
				elif lv >= 6:
					Kit.box3(v, Vector3(1.9, 0.9, 0.9), Vector3(-2.2, 0.85, 0), Color("ff9f1c") if kind == "compra" else Color("2f74d8"))
					Kit.box3(v, Vector3(2.0, 0.15, 0.85), Vector3(-2.2, 0.33, 0), Color("39415a"))
	# Adorno del pase de temporada en el techo
	if company.truck_hat != "":
		Kit.m3(company.truck_hat, v, Vector3(0.72, 1.0 if lv <= 2 and kind in ["compra", "pedido"] else 1.12, 0), 0.62, 0.6)
	for c: Node in v.get_children():
		if c is MeshInstance3D and not kind in CONTAINER:
			(c as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return v


## Posición de cada vehículo según la hora de su viaje (al abrir el mapa a mitad, ya va por el camino).
func _move_trucks() -> void:
	var t: float = company.now()
	for id: int in trucks.keys():
		var e: Dictionary = trucks[id]
		var tr: Dictionary = e["trip"]
		var span: float = maxf(0.1, float(tr["t1"]) - float(tr["t0"]))
		var k: float = (t - float(tr["t0"])) / span
		var node: Node3D = e["node"]
		if k > (2.0 if bool(tr["back"]) else 1.0) or k < -0.5:
			node.queue_free()
			trucks.erase(id)
			continue
		var returning: bool = k > 1.0
		# Parada en la fábrica: al llegar descarga un rato y al salir carga antes de arrancar
		if returning:
			var gone: float = clampf((k - 1.0 - DWELL) / (1.0 - DWELL), 0.0, 1.0)
			returning = gone > 0.0
			k = 1.0 - gone
		elif not bool(tr["in"]) and float(e["yard"]) > 0.0:
			k = clampf((k - DWELL) / (1.0 - DWELL), 0.0, 1.0)
		_place_on(node, e, float(e["len"]) * clampf(k, 0.0, 1.0), returning)


func _place_on(node: Node3D, e: Dictionary, dist: float, reverse: bool) -> void:
	var pts: Array[Vector3] = e["pts"]
	var yard: float = float(e["yard"])
	var inward: bool = bool(e["trip"]["in"])
	# En la calle va por su carril; en el patio, centrado
	var lane: float = 0.55
	if yard > 0.0:
		lane *= clampf(((float(e["len"]) - yard - dist) if inward else (dist - yard)) / 1.5, 0.0, 1.0)
	for i: int in pts.size() - 1:
		var seg: float = pts[i].distance_to(pts[i + 1])
		if dist > seg and i < pts.size() - 2:
			dist -= seg
			continue
		var dir: Vector3 = (pts[i + 1] - pts[i]).normalized()
		var pos: Vector3 = pts[i] + dir * minf(dist, seg)
		# Al muelle se entra marcha atrás: el morro siempre mira a la calle
		var docking: bool = int(e["trip"]["uid"]) == ms.inside and yard > 0.0 and i == (pts.size() - 2 if inward else 0) and str(e["trip"]["kind"]) not in ["residuos", "reciclaje", "obra"]
		if docking:
			dir = dir * (-1.0 if inward else 1.0)
		elif reverse:
			dir = -dir
		node.position = pos + Vector3(-dir.z, 0, dir.x) * lane
		var want: float = atan2(-dir.z, dir.x)
		node.rotation.y = want if absf(angle_difference(node.rotation.y, want)) > 2.0 else lerp_angle(node.rotation.y, want, 0.25)
		return


## Casillas fuera del mapa donde aparecen y desaparecen coches y trenes: siempre fuera de la vista.
const ROAD_END: int = 56


## Coches de ambiente: solo por la autovía, sin entrar al polígono.
func _spawn_car() -> void:
	if vehicles.size() >= 6:
		return
	var n: int = company.map_size()
	var east: bool = rng.randf() < 0.5
	var lane: float = 2.2 if east else 0.8
	var v := Node3D.new()
	add_child(v)
	var col: Color = [Color("e8494f"), Color("ffffff"), Color("2f74d8"), Color("ffc928"), Color("8d98b8")][rng.randi_range(0, 4)]
	Kit.box3(v, Vector3(1.5, 0.35, 0.72), Vector3(0, 0.3, 0), col)
	Kit.box3(v, Vector3(0.8, 0.3, 0.64), Vector3(-0.1, 0.62, 0), Color("a8e4ff"))
	var a: Vector3 = cw(Vector2(-ROAD_END if east else n + ROAD_END, lane))
	vehicles.append({"node": v, "a": a, "b": cw(Vector2(n + ROAD_END if east else -ROAD_END, lane)), "d": 0.0, "speed": rng.randf_range(7.0, 10.0)})
	v.position = a
	v.rotation.y = 0.0 if east else PI


func _move_cars(delta: float) -> void:
	for v: Dictionary in vehicles.duplicate():
		v["d"] = float(v["d"]) + float(v["speed"]) * delta
		var a: Vector3 = v["a"]
		var b: Vector3 = v["b"]
		if float(v["d"]) >= a.distance_to(b):
			vehicles.erase(v)
			(v["node"] as Node3D).queue_free()
		else:
			(v["node"] as Node3D).position = a.move_toward(b, float(v["d"]))


# ---------------------------------------------------------------- tren
## Sin terminal pasa de largo cada poco. Con terminal sigue su horario: espera a que cambien la
## aguja, entra en la vía de carga, para y sale por el oeste.
const TRAIN_MAIN: float = 37.5
const TRAIN_SIDING: float = 36.5
const TRAIN_PERIOD: float = 75.0
const TRAIN_FROM: float = 118.0
const TRAIN_TO: float = -58.0


func _setup_train() -> void:
	var b: Dictionary = Railway.terminal(company)
	var lv: int = int(b["rail"]["level"]) if not b.is_empty() else 0
	if train != null and lv == _train_lv:
		return
	if train != null:
		train.queue_free()
	_train_lv = lv
	train = RailArt.train(self, [8, 3, 4, 5, 6, 7][lv], lv >= 5)
	if barrier.is_empty():
		for y: float in [36.6, 38.4]:
			var arm := Node3D.new()
			add_child(arm)
			arm.position = cw(Vector2(22.85 if y < 37.0 else 25.15, y))
			arm.rotation.y = 0.0 if y < 37.0 else PI
			Build.slab(arm, Vector3(0.25, 1.1, 0.25), Vector3.ZERO, Color("5d6679"))
			var pole := Node3D.new()
			arm.add_child(pole)
			pole.position = Vector3(0, 1.0, 0)
			for i: int in 5:
				Kit.box3(pole, Vector3(0.8, 0.12, 0.1), Vector3(0.5 + i * 0.8, 0, 0), Color("ff4b55") if i % 2 == 0 else Color("ffffff"))
			var lamp := Kit.box3(arm, Vector3(0.3, 0.3, 0.12), Vector3(0, 1.5, 0), Color("ff3b3b"), true)
			barrier.append({"pole": pole, "lamp": lamp})


func _move_train(delta: float) -> void:
	_setup_train()
	var b: Dictionary = Railway.terminal(company)
	if b.is_empty():
		var c: float = fmod(_t + 53.0, TRAIN_PERIOD)
		train_x = TRAIN_FROM - c * 4.2
		train.visible = train_x > TRAIN_TO
	else:
		var r: Dictionary = b["rail"]
		match str(r["state"]):
			"agujas":
				train_x = move_toward(train_x if train_x > 20.0 and train_x < 60.0 else 50.0, 50.0, delta * 5.0)
				_train_in = true
			"anden":
				train_x = move_toward(train_x if train_x > 20.0 and train_x < 60.0 else 34.0, 34.0, delta * 4.0)
				_train_in = true
			_:
				var left: float = float(r["eta"]) - company.now()
				if _train_in:
					train_x -= delta * 5.0
					_train_in = train_x > TRAIN_TO
				elif left < 14.0:
					train_x = 50.0 + maxf(0.0, left) * 4.5
					_train_in = left <= 0.3
				else:
					train_x = 199.0
		train.visible = train_x < 116.0 and train_x > TRAIN_TO
	# Con terminal toma el desvío entre las casillas 50 y 45; al salir vuelve a la vía principal
	var row: float = TRAIN_MAIN
	if not b.is_empty() and str(b["rail"]["state"]) != "viaje":
		row = lerpf(TRAIN_SIDING, TRAIN_MAIN, smoothstep(45.0, 50.0, train_x))
	_train_row = move_toward(_train_row, row, delta * 0.8)
	train.position = cw(Vector2(train_x, _train_row))
	var closed: bool = train.visible and train_x < 33.0 and train_x > 9.0
	for g: Dictionary in barrier:
		var pole: Node3D = g["pole"]
		pole.rotation.z = move_toward(pole.rotation.z, 0.0 if closed else 1.35, delta * 1.6)
		(g["lamp"] as Node3D).visible = closed and fmod(_t, 0.6) < 0.3


# ---------------------------------------------------------------- día y noche (reloj real)
static func hour() -> float:
	var forced: String = OS.get_environment("SF_HOUR")
	if forced != "":
		return float(forced)
	var t: Dictionary = Time.get_time_dict_from_system()
	return float(t["hour"]) + float(t["minute"]) / 60.0


## "dia", "atardecer" o "noche" según la hora real.
static func phase() -> String:
	var h: float = hour()
	if h >= 21.0 or h < 6.5:
		return "noche"
	return "atardecer" if h >= 19.0 or h < 8.0 else "dia"


## Pone la luz de la hora en cualquier pantalla al aire libre (mapa, fábrica, puerto, terminal…).
static func daylight(e: Environment, s: DirectionalLight3D, f: DirectionalLight3D, ph: String) -> void:
	var v: Array = {
		"noche": [NIGHT_BG, Color("6a7cc4"), 0.32, Color("a9bcff"), 0.22, 0.08],
		"atardecer": [DUSK_BG, Color("ffd2b8"), 0.42, Color("ffad66"), 0.62, 0.22],
		"dia": [Color("a8dcff"), Color("b9c8ee"), 0.42, Color("ffe9c4"), 0.72, 0.1],
	}[ph]
	e.background_color = v[0]
	e.ambient_light_color = v[1]
	e.ambient_light_energy = v[2]
	s.light_color = v[3]
	s.light_energy = v[4]
	f.light_energy = v[5]


## Luz de la hora en una pantalla sin MapLife; se repasa cada pocos segundos.
static func follow_clock(host: Node) -> void:
	var e: Environment
	var suns: Array[DirectionalLight3D] = []
	for c: Node in host.get_children():
		if c is WorldEnvironment:
			e = (c as WorldEnvironment).environment
		elif c is DirectionalLight3D:
			suns.append(c)
	var set_light := func() -> void: daylight(e, suns[0], suns[1], phase())
	set_light.call()
	var tm := Timer.new()
	tm.wait_time = 5.0
	tm.autostart = true
	tm.timeout.connect(set_light)
	host.add_child(tm)


func update_daytime() -> void:
	if phase() != _phase:
		apply_daytime()


## También al redibujar edificios: las ventanas y luces nuevas nacen apagadas.
func apply_daytime() -> void:
	var ph: String = phase()
	_phase = ph
	daylight(env, sun, fill, ph)
	for nd: Node3D in night_nodes:
		if is_instance_valid(nd):
			nd.visible = ph == "noche"
	if ms.inside < 0:
		Sfx.ambient("amb_night" if ph == "noche" else "amb_day")
	for nd: Node in get_tree().get_nodes_in_group("night_window"):
		(nd as Node3D).visible = ph == "noche"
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
## Metros que recorre el barco a la vista antes de atracar.
const SEA_WAY: float = 130.0


## Vuelta de un pesquero: dos rectas unidas por media vuelta. Devuelve [casilla, rumbo].
static func lap(s: float, x0: float, x1: float, row: float, rad: float) -> Array:
	var leg: float = x1 - x0
	var arc: float = PI * rad
	s = fposmod(s, 2.0 * (leg + arc))
	if s < leg:
		return [Vector2(x0 + s, row), Vector2.RIGHT]
	s -= leg
	if s < arc:
		var a: float = s / rad
		return [Vector2(x1 + sin(a) * rad, row + rad - cos(a) * rad), Vector2(cos(a), sin(a))]
	s -= arc
	if s < leg:
		return [Vector2(x1 - s, row + rad * 2.0), Vector2.LEFT]
	var a2: float = (s - leg) / rad
	return [Vector2(x0 - sin(a2) * rad, row + rad + cos(a2) * rad), Vector2(-cos(a2), -sin(a2))]


var _boat_v: float = 0.0


func _port_boat(delta: float) -> void:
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
		# Si pasa de largo sin carga, sigue recto hasta perderse de vista
		if travel_boat != null and travel_boat.visible:
			_boat_v = minf(9.0, _boat_v + delta * 1.5)
			travel_boat.position -= travel_boat.basis.z * _boat_v * delta
			travel_boat.visible = absf(travel_boat.position.x) < SEA_WAY + 25.0
		return
	_boat_v = 0.0
	var r: Rect2i = company.brect(b)
	var quay: Vector2i = b["quay"]
	# Navega en línea recta y paralelo al muelle, siempre de proa: entra por un lado y sale por el otro
	var out := Vector3(quay.x, 0, quay.y)
	var along := Vector3(quay.y, 0, -quay.x)
	var near: Vector3 = ms.rect_center(r) + out * (r.size.y * ms.cell_size() / 2.0 + 7.0)
	var bow: Vector3 = along
	var far: Vector3 = near - bow * SEA_WAY if arriving else near + bow * SEA_WAY
	if travel_boat == null:
		travel_boat = Kit.m3(str(bd["model"]), self, far, 1.0)
		travel_boat.position = Vector3(far.x, 0, far.z)
		Sfx.play("ship")
	travel_boat.visible = true
	var pos: Vector3 = far.lerp(near, k * (2.0 - k) if arriving else 1.0 - (1.0 - k) * (1.0 - k))
	travel_boat.position = pos + Vector3(0, MapWorld.WATER_Y - float(MapWorld.SINK.get(str(bd["model"]), 0.2)) + sin(_t * 1.4) * 0.03, 0)
	travel_boat.rotation.y = atan2(-bow.x, -bow.z)


func _process(delta: float) -> void:
	_t += delta
	_spawn_t -= delta
	if _spawn_t <= 0.0:
		_spawn_t = rng.randf_range(4.0, 9.0)
		_spawn_car()
	_move_cars(delta)
	_sync_trips()
	_move_trucks()
	_move_train(delta)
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
	_port_boat(delta)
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
		var at: Array = lap(_t * 0.7 + float(b2.get_meta("ph")) * 12.0, 4.0 + i * 6.0, 40.0 + i * 8.0, 47.5 + i * 4.0, 0.9)
		var dir: Vector2 = at[1]
		b2.position = cw(at[0]) + Vector3(0, MapWorld.WATER_Y - 0.15 + sin(_t * 1.3 + i) * 0.03, 0)
		b2.rotation.y = atan2(-dir.x, -dir.y)
	if beam != null and _phase != "dia":
		beam.visible = fmod(_t, 2.0) < 1.2
	for n: Node in get_tree().get_nodes_in_group("blink"):
		(n as Node3D).visible = fmod(_t, 1.4) < 0.7
