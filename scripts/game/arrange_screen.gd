class_name ArrangeScreen
extends MinigameScreen
## Acabado de Flores: corta con el dedo solo las hojas secas y pulveriza agua hasta la franja verde.

const AT := Vector3(0, 0.95, 0.8)

var job: ArrangeJob
var cfg: Dictionary = {}
## [[producto, unidades], …]
var plan: Array = []
var made: Array[int] = []
var phase: String = ""
var piece: Node3D
var leaf_n: Array[Node3D] = []
var spray_b: Button
var gauge: Control
var hint_l: Label
var spraying: bool = false
var fog: CPUParticles3D
var trail: Line2D
var _down: bool = false


func section() -> String:
	return "Acabado"


func objective() -> String:
	return "Arregla %d plantas" % plan.size()


func can_retry() -> bool:
	return not from_factory or company.can_play(f, "acabado")


func setup_world() -> void:
	if type_id != "floristeria":
		type_id = "floristeria"
		kinds.assign(range(Catalog.products(type_id).size()))
	cfg = company.finish_cfg()
	time_left = float(cfg["seconds"]) + 10.0
	made.resize(Catalog.products(type_id).size())
	made.fill(0)
	var per: int = int(cfg["per_piece"])
	if from_factory:
		for e: Array in company.finish_queue(f):
			var left: int = int(e[1])
			while left > 0 and plan.size() < int(cfg["pieces"]):
				plan.append([int(e[0]), mini(per, left)])
				left -= per
	else:
		for i: int in int(cfg["pieces"]):
			plan.append([i % 4, per])
	if plan.is_empty():
		plan.append([0, 0])
	job = ArrangeJob.new(randi(), plan.size())
	Kit.world(self, Color("bfe6c4"), Color("d4e8d4"))
	GardenScreen.greenhouse(self)
	Build.slab(self, Vector3(6.4, 0.86, 5.2), Vector3(0, 0, 0.9), Color("7fae8c"))
	Build.slab(self, Vector3(6.6, 0.1, 5.4), Vector3(0, 0.85, 0.9), Color("a9cfae"))
	Build.cyl(self, 1.0, 0.05, AT + Vector3(0, 0.0, 0), Color("d5dbe8"), 1.05, 34)
	fog = CPUParticles3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.05
	sm.height = 0.1
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.75, 0.93, 1.0, 0.75)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mm
	fog.mesh = sm
	fog.amount = 40
	fog.lifetime = 0.6
	fog.direction = Vector3(-1, -0.15, 0)
	fog.spread = 24.0
	fog.initial_velocity_min = 3.0
	fog.initial_velocity_max = 5.0
	fog.gravity = Vector3(0, -2, 0)
	fog.position = AT + Vector3(2.4, 1.9, 0.4)
	fog.emitting = false
	add_child(fog)
	cam = Kit.camera(self, Vector3(0, 4.7, 8.0), Vector3(0, 1.75, 0.5), 34.0)


func setup_ui() -> void:
	var card := Kit.panel(Color(1, 1, 1, 0.97), 24, 5, 14)
	var v := Kit.vbox(10)
	hint_l = Kit.text("", 24, Color("c25b00"))
	v.add_child(hint_l)
	spray_b = Kit.button("MANTÉN PARA PULVERIZAR", Color("2f9be8"), 28, 600, 104)
	spray_b.name = "Spray"
	spray_b.button_down.connect(func() -> void: _spray(true))
	spray_b.button_up.connect(func() -> void: _spray(false))
	v.add_child(spray_b)
	card.add_child(v)
	Kit.place(ui, card, Vector2(18, screen_h() - 200.0), Vector2(684, 184))
	gauge = Control.new()
	gauge.draw.connect(func() -> void: draw_meter(gauge, job.mist, ArrangeJob.LO, ArrangeJob.HI, -1.0, Color("7fd0ff")))
	Kit.place(ui, gauge, Vector2(634, 420), Vector2(58, 340))
	trail = Line2D.new()
	trail.width = 9.0
	trail.default_color = Color(1, 1, 1, 0.85)
	ui.add_child(trail)
	_begin()


func _begin() -> void:
	phase = "cut"
	hint_l.text = "Corta con el dedo las hojas secas, no las verdes"
	spray_b.disabled = true
	piece = Node3D.new()
	add_child(piece)
	piece.position = AT + Vector3(-5.0, 0, 0)
	var k: int = int(plan[job.round_i][0])
	Kit.m3(str(product(k)["model"]), piece, Vector3.ZERO, 2.7)
	leaf_n.clear()
	for i: int in job.leaves.size():
		var a: float = lerpf(-1.25, 1.25, float(i) / (job.leaves.size() - 1))
		var n := Node3D.new()
		piece.add_child(n)
		n.position = Vector3(sin(a) * 1.25, 1.35 + cos(a) * 0.75 + (0.16 if i % 2 == 0 else -0.12), 0.55)
		var dry: bool = bool(job.leaves[i]["dry"])
		var col: Color = Color("a5702a") if dry else Color("5fbf4a")
		var st := Kit.box3(n, Vector3(0.05, 0.5, 0.05), Vector3(-sin(a) * 0.2, -0.24, -0.1), col.darkened(0.2))
		st.rotation.z = -a * 0.6
		var l := Build.cyl(n, 0.27, 0.05, Vector3.ZERO, col, -1.0, 14)
		l.scale.x = 0.55
		l.rotation = Vector3(PI / 2.0 - 0.2, 0, -a * 0.7)
		var vein := Kit.box3(n, Vector3(0.03, 0.42, 0.02), Vector3(0, 0, 0.05), col.darkened(0.3))
		vein.rotation.z = -a * 0.7
		if dry:
			# También se distinguen sin mirar el color: rotas y con agujeros
			for q: Vector3 in [Vector3(-0.05, 0.08, 0.05), Vector3(0.05, -0.07, 0.05)]:
				var hole := Build.cyl(n, 0.045, 0.02, Vector3.ZERO, Color("5b3a1a"), -1.0, 8)
				hole.rotation.x = PI / 2.0
				hole.position = q
		leaf_n.append(n)
	piece.create_tween().tween_property(piece, "position", AT, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	gauge.queue_redraw()


func _unhandled_input(e: InputEvent) -> void:
	if finished or paused or phase != "cut":
		return
	var t := e as InputEventScreenTouch
	if t != null:
		_down = t.pressed
		trail.clear_points()
		if t.pressed:
			_cut(t.position, t.position)
		return
	var d := e as InputEventScreenDrag
	if d != null and _down:
		trail.add_point(d.position)
		if trail.get_point_count() > 9:
			trail.remove_point(0)
		_cut(d.position - d.relative, d.position)


func _cut(a: Vector2, b: Vector2) -> void:
	for i: int in leaf_n.size():
		if phase != "cut" or bool(job.leaves[i]["cut"]):
			continue
		var p: Vector2 = sp(leaf_n[i].global_position)
		if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) > 30.0:
			continue
		var ok: bool = job.cut(i)
		var n: Node3D = leaf_n[i]
		var tw := n.create_tween()
		tw.tween_property(n, "position", n.position + Vector3(randf_range(-0.7, 0.7), -2.2, 0.6), 0.5).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(n, "rotation", Vector3(2, 3, 1), 0.5)
		tw.tween_callback(n.hide)
		if ok:
			Sfx.play("tick")
		else:
			float_text("¡Esa estaba sana!", false, p)
		if job.dry_left() == 0:
			phase = "mist"
			trail.clear_points()
			hint_l.text = "Ahora pulveriza hasta la franja verde"
			spray_b.disabled = false


func _spray(on: bool) -> void:
	if on and (phase != "mist" or finished or paused):
		return
	if not on and not spraying:
		return
	spraying = on
	fog.emitting = on
	Sfx.loop(on, "pour")
	if not on and job.mist > 0.06:
		_close()


func _close() -> void:
	phase = "out"
	spray_b.disabled = true
	var i: int = job.round_i
	var res: String = job.finish()
	if res != "mal":
		Company.add_at(made, int(plan[i][0]), int(plan[i][1]))
		burst(AT + Vector3(0, 1.6, 0), Color("9ff0a8"), 14)
	float_text({"perfecto": "¡Perfecta!", "bien": "Bien arreglada", "mal": "Queda sin acabado"}[res], res != "mal", Vector2(360, 440))
	set_progress(float(job.round_i) / job.rounds)
	var tw := piece.create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(piece, "position", AT + Vector3(5.5, 0, 0), 0.35).set_ease(Tween.EASE_IN)
	tw.tween_callback(piece.queue_free)
	tw.tween_callback(func() -> void:
		if job.done():
			end_game("¡Plantas arregladas!")
		else:
			job.begin()
			_begin())


func process_game(delta: float) -> void:
	if spraying:
		job.mist = minf(1.0, job.mist + delta * 0.55)
		gauge.queue_redraw()
		if job.mist >= 1.0:
			_spray(false)


func results() -> Dictionary:
	var st: int = job.stars()
	var lines: Array = ["Plantas bien arregladas: %d de %d" % [job.good, job.rounds]]
	if from_factory:
		lines.append_array(company.finish_finishing(f, made, st)["lines"])
	return {"stars": st, "lines": lines}


func exit_note() -> String:
	return "Se guardan las piezas ya acabadas, pero no hay recompensa." if from_factory else super.exit_note()


func abandon() -> void:
	if from_factory:
		company.apply_finishing(f, made)
