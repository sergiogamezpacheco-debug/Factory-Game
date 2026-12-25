class_name GardenScreen
extends MinigameScreen
## Producción de Flores: seis macetas a la vez. Mantén el dedo sobre una para regarla y toca bichos y hojas secas.

const TOP: float = 0.95
const POT_S: float = 1.35
const FLOWER: Dictionary = {"pot_rosa": "fl_rosa", "pot_tulipan": "fl_tulipan", "pot_girasol": "fl_girasol", "pot_margarita": "fl_margarita"}

var job: GardenJob
var pot_kind: Array[int] = []
var pots: Array[Node3D] = []
var plant_n: Array[Node3D] = []
var bad_n: Array[Node3D] = []
var meters: Control
var can: Node3D
var drops: CPUParticles3D
var hold: int = -1
var used: int = 0
var made: Array[int] = []
var per_pot: int = 3
var _t: float = 0.0


func section() -> String:
	return "Producción"


func objective() -> String:
	return "Riega y cuida %d plantas hasta que florezcan" % job.plants.size()


func can_retry() -> bool:
	return not from_factory or int(f["stock"]) >= 1


func basics() -> Array[int]:
	if make_kind >= 0:
		return [make_kind]
	return open_kinds().filter(func(k: int) -> bool: return SpecialScreen.game_of(type_id, k) == "")


func setup_world() -> void:
	var cfg: Dictionary = Catalog.data()["garden"]
	if type_id != "floristeria":
		type_id = "floristeria"
		kinds.assign(range(Catalog.products(type_id).size()))
	per_pot = int(cfg["per_pot"])
	time_left = float(cfg["time"])
	var n: int = int(cfg["pots"])
	if from_factory:
		n = clampi(ceili(int(f["stock"]) / float(per_pot)), 1, n)
	job = GardenJob.new(randi(), n)
	job.bloomed.connect(_on_bloom)
	job.trouble.connect(_on_trouble)
	made.resize(Catalog.products(type_id).size())
	made.fill(0)
	var plan: Array[int] = []
	plan.resize(made.size())
	plan.fill(0)
	var pool: Array[int] = basics()
	for i: int in n:
		var k: int = pool[randi() % pool.size()]
		if from_factory:
			var nk: int = company.needed_kind(f, plan, pool)
			k = nk if nk >= 0 else k
		plan[k] += per_pot
		pot_kind.append(k)
	Kit.world(self, Color("bfe6c4"), Color("d4e8d4"))
	greenhouse(self)
	# Mesa de cultivo
	Build.slab(self, Vector3(6.4, 0.86, 5.4), Vector3(0, 0, 0.9), Color("b98352"))
	Build.slab(self, Vector3(6.6, 0.1, 5.6), Vector3(0, 0.85, 0.9), Color("d3a06c"))
	for x: int in 7:
		Build.slab(self, Vector3(0.04, 0.02, 5.5), Vector3(-2.7 + x * 0.9, 0.945, 0.9), Color("b5814f"))
	for i: int in n:
		var root := Node3D.new()
		add_child(root)
		root.position = _spot(i, n)
		pots.append(root)
		Kit.m3("pot_empty", root, Vector3.ZERO, POT_S)
		var pl := Node3D.new()
		pl.position.y = 0.45
		root.add_child(pl)
		plant_n.append(pl)
		var b := Node3D.new()
		root.add_child(b)
		bad_n.append(b)
		_draw_plant(i)
	can = Kit.m3("watering", self, Vector3(0, 5, 0), 1.5)
	can.visible = false
	drops = CPUParticles3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.035
	sm.height = 0.09
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color("7fd0ff")
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mm
	drops.mesh = sm
	drops.amount = 22
	drops.lifetime = 0.45
	drops.direction = Vector3(0.2, -1, 0)
	drops.spread = 14.0
	drops.initial_velocity_min = 1.0
	drops.initial_velocity_max = 1.8
	drops.gravity = Vector3(0, -9, 0)
	drops.emitting = false
	add_child(drops)
	cam = Kit.camera(self, Vector3(0, 9.0, 8.4), Vector3(0, 0.75, 0.3), 37.0)


func _spot(i: int, n: int) -> Vector3:
	var cols: int = mini(3, n)
	return Vector3((i % 3 - (cols - 1) / 2.0) * 1.85, TOP, -0.15 + (i / 3) * 2.45)


## Invernadero de fondo: cristal, vigas y mesas con plantas. Lo comparten los tres minijuegos de Flores.
static func greenhouse(n: Node3D) -> void:
	Build.slab(n, Vector3(34, 0.1, 30), Vector3(0, -0.1, 0), Color("9ac07a"))
	Build.slab(n, Vector3(9.0, 0.03, 30), Vector3(0, 0, 0), Color("d9c7a0"))
	Build.slab(n, Vector3(34, 7.0, 0.1), Vector3(0, 0, -5.6), Color("bfe9f2"))
	for i: int in 12:
		Build.slab(n, Vector3(0.14, 7.0, 0.2), Vector3(-9.35 + i * 1.7, 0, -5.5), Color("f4faf6"))
	for y: float in [1.3, 3.2, 5.1]:
		Build.slab(n, Vector3(34, 0.14, 0.2), Vector3(0, y, -5.5), Color("f4faf6"))
	for i: int in 5:
		Build.slab(n, Vector3(1.5, 0.8, 0.9), Vector3(-3.6 + i * 1.8, 0, -4.4), Color("a8683a"))
		Kit.m3(["pot_rosa", "p_lavanda", "pot_girasol", "p_orquidea", "pot_tulipan"][i], n, Vector3(-3.6 + i * 1.8, 0.8, -4.4), 1.7, i)
	for x: float in [-4.9, 4.9]:
		for z: int in 3:
			Kit.m3("bush", n, Vector3(x, 0, -2.5 + z * 2.6), 1.2, z)


func _draw_plant(i: int) -> void:
	for c: Node in plant_n[i].get_children():
		c.queue_free()
	var p: Dictionary = job.plants[i]
	var m: String = str(product(pot_kind[i])["model"])
	match int(p["stage"]):
		0:
			for a: int in 3:
				Kit.m3("sprout_1", plant_n[i], Vector3(cos(a * 2.1) * 0.14, 0, sin(a * 2.1) * 0.14), 1.0, a)
		1:
			for a: int in 3:
				Kit.m3("sprout_2", plant_n[i], Vector3(cos(a * 2.1) * 0.14, 0, sin(a * 2.1) * 0.14), 1.5, a)
		_:
			for a: int in 3:
				var fl: Node3D = Kit.m3(str(FLOWER[m]), plant_n[i], Vector3(cos(a * 2.1) * 0.13, -0.05, sin(a * 2.1) * 0.13), 1.25, a)
				fl.rotation = Vector3(sin(a * 2.1) * 0.2, 0, -cos(a * 2.1) * 0.2)
	if is_inside_tree():
		plant_n[i].scale = Vector3.ONE * 0.5
		plant_n[i].create_tween().tween_property(plant_n[i], "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func setup_ui() -> void:
	meters = Control.new()
	meters.set_anchors_preset(Control.PRESET_FULL_RECT)
	meters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meters.draw.connect(_draw_meters)
	ui.add_child(meters)
	info("Mantén el dedo sobre una maceta para regarla hasta la franja verde. Toca los bichos y las hojas secas.", screen_h() - 170)


func _draw_meters() -> void:
	for i: int in pots.size():
		var p: Dictionary = job.plants[i]
		var at: Vector2 = sp(pots[i].position + Vector3(0, 0, 0.75))
		if bool(p["done"]):
			meters.draw_circle(at + Vector2(0, 4), 25, Color.WHITE)
			meters.draw_circle(at + Vector2(0, 4), 21, Kit.GREEN)
			meters.draw_polyline(PackedVector2Array([at + Vector2(-10, 4), at + Vector2(-2, 13), at + Vector2(12, -7)]), Color.WHITE, 6.0)
			continue
		var r := Rect2(at - Vector2(62, 12), Vector2(124, 28))
		meters.draw_style_box(Kit.sb(Color("1b2a55"), 14, Color.WHITE, 3, 0, 0), r)
		var iw: float = r.size.x - 12
		meters.draw_rect(Rect2(r.position + Vector2(6 + iw * GardenJob.LOW, 6), Vector2(iw * (GardenJob.HIGH - GardenJob.LOW), 16)), Color("4fd06a"))
		var w: float = clampf(float(p["water"]), 0.0, 1.0)
		var ok: bool = job.in_green(i)
		meters.draw_rect(Rect2(r.position + Vector2(6, 11), Vector2(iw * w, 6)), Color("7fd0ff"))
		meters.draw_circle(r.position + Vector2(6 + iw * w, 14), 9, Color.WHITE)
		meters.draw_circle(r.position + Vector2(6 + iw * w, 14), 6.5, Color("2f9be8") if ok else (Color("e8a02f") if w < GardenJob.LOW else Color("ef3b4a")))
		# Crecimiento: dos hojas
		for s: int in GardenJob.STAGES - 1:
			var c: Vector2 = at + Vector2(-13 + s * 26, 32)
			meters.draw_circle(c, 9, Color("1b2a55"))
			var g: float = 1.0 if int(p["stage"]) > s else (float(p["grow"]) if int(p["stage"]) == s else 0.0)
			if g > 0.02:
				meters.draw_arc(c, 5, -PI / 2.0, -PI / 2.0 + TAU * g, 18, Color("8be05a"), 7.0)


func _unhandled_input(e: InputEvent) -> void:
	if finished or paused:
		return
	var t := e as InputEventScreenTouch
	if t != null:
		if t.pressed:
			var i: int = _pot_at(t.position)
			if i >= 0 and str(job.plants[i]["bad"]) != "":
				_clean(i)
			else:
				_hold(i)
		else:
			_hold(-1)
		return
	var d := e as InputEventScreenDrag
	if d != null:
		var j: int = _pot_at(d.position)
		if hold >= 0 and j >= 0 and j != hold:
			_hold(j)


func _pot_at(p: Vector2) -> int:
	var best: int = -1
	var bd: float = 105.0
	for i: int in pots.size():
		var dd: float = minf(p.distance_to(sp(pots[i].position + Vector3(0, 0.4, 0))), p.distance_to(sp(pots[i].position + Vector3(0, 1.2, 0))))
		if dd < bd:
			bd = dd
			best = i
	return best


func _hold(i: int) -> void:
	if i >= 0 and bool(job.plants[i]["done"]):
		i = -1
	hold = i
	Sfx.loop(i >= 0)
	can.visible = i >= 0
	drops.emitting = i >= 0
	if i >= 0:
		can.position = pots[i].position + Vector3(-1.05, 1.9, 0.1)
		can.rotation = Vector3(0, 0, -0.55)
		drops.position = pots[i].position + Vector3(0.0, 1.95, 0.1)


func _clean(i: int) -> void:
	var b: String = job.clean(i)
	Sfx.play("plop")
	for c: Node in bad_n[i].get_children():
		var n := c as Node3D
		var tw := n.create_tween()
		tw.tween_property(n, "position", n.position + Vector3(1.2, 1.4, 0), 0.3)
		tw.parallel().tween_property(n, "scale", Vector3.ZERO, 0.3)
		tw.tween_callback(n.queue_free)
	float_text("¡Bicho fuera!" if b == "bicho" else "¡Poda!", true, sp(pots[i].position + Vector3(0, 1.6, 0)))


func _on_trouble(i: int, what: String) -> void:
	if what == "charco":
		float_text("¡Encharcada!", false, sp(pots[i].position + Vector3(0, 1.5, 0)))
		return
	Sfx.play("notify")
	if what == "bicho":
		for a: int in 2:
			var g := Node3D.new()
			bad_n[i].add_child(g)
			g.position = Vector3(-0.2 + a * 0.4, 0.85 + a * 0.25, 0.35)
			var body := Build.cyl(g, 0.13, 0.13, Vector3.ZERO, Color("e8303f"), 0.07, 12)
			body.scale.z = 1.25
			Kit.box3(g, Vector3(0.02, 0.02, 0.3), Vector3(0, 0.135, 0), Color("2a2230"))
			for q: Vector3 in [Vector3(-0.06, 0.12, 0.06), Vector3(0.06, 0.12, -0.03), Vector3(-0.05, 0.12, -0.08)]:
				Kit.box3(g, Vector3(0.045, 0.03, 0.045), q, Color("2a2230"))
			Build.cyl(g, 0.07, 0.09, Vector3(0, 0, 0.15), Color("2a2230"), 0.04, 10)
	else:
		for a: int in 3:
			var l := Build.cyl(bad_n[i], 0.16, 0.025, Vector3(-0.28 + a * 0.28, 0.75 + (a % 2) * 0.2, 0.32), Color("a8752f"), -1.0, 10)
			l.scale.x = 0.5
			l.rotation = Vector3(0.9, a * 1.2, 0.4)


func _on_bloom(i: int) -> void:
	_draw_plant(i)
	var at: Vector3 = pots[i].position + Vector3(0, 1.3, 0)
	if bool(job.plants[i]["done"]):
		if hold == i:
			_hold(-1)
		for c: Node in bad_n[i].get_children():
			c.queue_free()
		var use: int = per_pot if not from_factory else mini(per_pot, int(f["stock"]) - used)
		used += maxi(0, use)
		Company.add_at(made, pot_kind[i], maxi(0, use))
		burst(at, Color(str(product(pot_kind[i])["color"])), 16)
		float_text("¡Perfecta!" if int(job.plants[i]["faults"]) == 0 else "Florecida", true, sp(at))
	else:
		Sfx.play("good")
		bounce(pots[i])


func process_game(delta: float) -> void:
	_t += delta
	job.step(delta, hold)
	set_progress(job.progress())
	for i: int in plant_n.size():
		# Las plantas con sed se inclinan
		var dry: float = clampf((GardenJob.LOW - float(job.plants[i]["water"])) / GardenJob.LOW, 0.0, 1.0) if not bool(job.plants[i]["done"]) else 0.0
		plant_n[i].rotation.z = lerpf(plant_n[i].rotation.z, dry * 0.7, delta * 3.0) + sin(_t * 1.6 + i) * 0.004
		for c: Node in bad_n[i].get_children():
			(c as Node3D).position.x += sin(_t * 7.0 + i) * 0.003
	meters.queue_redraw()
	if job.done():
		end_game("¡Todo florecido!")


func results() -> Dictionary:
	_hold(-1)
	var lines: Array[String] = ["Plantas florecidas: %d de %d" % [job.good, job.plants.size()], "Sin ningún fallo: %d" % job.perfect]
	if from_factory:
		lines.append_array(company.finish_production(f, used, made, job.stars())["lines"])
	return {"stars": job.stars(), "lines": lines}


func exit_note() -> String:
	return "Las plantas que ya han florecido se guardan." if from_factory else super.exit_note()


func abandon() -> void:
	if from_factory and used > 0:
		company.apply_production(f, used, made)
