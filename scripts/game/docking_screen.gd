class_name DockingScreen
extends MinigameScreen
## Puerto · Atraque: gobierna el barco contra la corriente, frena y toca el muelle despacio
## dentro del atraque amarillo. Después lanza las amarras de proa y popa en el momento justo.

var sim: DockingSim
var boat: Node3D
var rope_ring: MeshInstance3D
var phase: String = "sail"
var steer: float = 0.0
var braking: bool = false
var left_b: Button
var right_b: Button
var brake_b: Button
var rope_b: Button
var gauge: Control
var dist_l: Label
var cur_l: Label
var flows: Array[Node3D] = []
var _rope_t: float = 0.0
## Multiplicador de la velocidad del lazo (pruebas automáticas).
var rope_speed: float = 1.0
var half_len: float = 1.7
var _last_tap: int = -1000


func section() -> String:
	return "Atraque"


func objective() -> String:
	return "Atraca el barco: despacio y dentro del atraque amarillo"


func can_retry() -> bool:
	return not from_port or Harbor.work_block(company, "atraque") == ""


func setup_world() -> void:
	var model: String = "boat_small"
	var half: float = 0.7
	if from_port:
		var bd: Dictionary = Harbor.boat(company.port())
		model = str(bd.get("model", "boat_small"))
	match model:
		"ferry":
			half = 1.1
			half_len = 3.2
		"ferry_big":
			half = 1.5
			half_len = 5.0
	sim = DockingSim.new(randi(), half, 0.9 if model == "boat_small" else 1.1)
	time_left = float(Catalog.data()["port"]["docking"]["time"])
	Kit.world(self, Color("9fd3f5"), Color("e3ecff"))
	Build.slab(self, Vector3(80, 0.1, 120), Vector3(0, -0.12, 20), Color("1f6f8b"))
	var w: float = DockingSim.HALF_W
	for sx: float in [-1.0, 1.0]:
		# Muros del canal: hormigón con bordillo amarillo, bolardos y farolas
		Build.slab(self, Vector3(14, 0.8, 70), Vector3(sx * (w + 7.0), -0.4, 30), Color("74bf55"))
		Build.slab(self, Vector3(2.4, 0.82, 70), Vector3(sx * (w + 1.2), -0.4, 30), Color("9aa3b3"))
		Kit.box3(self, Vector3(0.18, 0.02, 70), Vector3(sx * (w + 0.12), 0.43, 30), Color("ffc928"))
		for i: int in 12:
			Kit.m3("bollard", self, Vector3(sx * (w + 0.35), 0.42, 4.0 + i * 3.5), 1.2)
		for i: int in 6:
			Build.cyl(self, 0.06, 2.4, Vector3(sx * (w + 1.6), 0.42, 6.0 + i * 7.0), Color("4b5468"), -1.0, 6)
			Kit.box3(self, Vector3(0.3, 0.12, 0.24), Vector3(sx * (w + 1.4), 2.82, 6.0 + i * 7.0), Color("fff3a0"), true)
		for i: int in 9:
			Kit.m3("tree", self, Vector3(sx * (w + 4.5 + (i % 3) * 2.2), 0.4, 6.0 + i * 5.5), 1.3, i)
		for z: float in [10.0, 22.0]:
			Kit.m3("buoy", self, Vector3(sx * (w - 0.6), 0, z), 1.0)
	# Muelle al fondo con el atraque marcado
	Build.slab(self, Vector3(w * 2.0 + 16.0, 1.0, 6.0), Vector3(0, -0.4, -3.0), Color("b9bfcc"))
	Kit.box3(self, Vector3(w * 2.0 + 16.0, 0.02, 0.3), Vector3(0, 0.61, -0.4), Color("ffc928"))
	var bx: float = sim.berth_x
	var tol: float = DockingSim.BERTH_TOL + sim.boat_half
	Kit.box3(self, Vector3(tol * 2.0, 0.04, 3.0), Vector3(bx, 0.03, 1.4), Color(1.0, 0.85, 0.1, 0.45), true)
	for sx: float in [-tol, tol]:
		Kit.box3(self, Vector3(0.12, 0.05, 3.0), Vector3(bx + sx, 0.05, 1.4), Color("ffc928"), true)
	for sx: float in [-1.0, 1.0]:
		Kit.m3("bollard", self, Vector3(bx + sx * 1.2, 0.6, -0.3), 1.6)
		var tire := Build.cyl(self, 0.32, 0.18, Vector3(bx + sx * 0.6, 0.0, 0.02), Color("2b2e3b"), -1.0, 10)
		tire.rotation.x = PI / 2.0
	Kit.m3("container_red", self, Vector3(-5.0, 0.6, -3.5), 1.4)
	Kit.m3("container_blue", self, Vector3(5.5, 0.6, -3.0), 1.4, 0.2)
	Kit.m3("worker_idle", self, Vector3(bx + 2.0, 0.6, -1.2), 1.2)
	boat = Kit.m3(model, self, Vector3(sim.x, -0.15, sim.z + half_len), 1.0, 0.0)
	rope_ring = Build.cyl(self, 0.55, 0.12, Vector3(bx, 0.66, -0.3), Color("fff26b"), 0.55, 20)
	(rope_ring.mesh.surface_get_material(0) as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rope_ring.visible = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i: int in 26:
		var fl := Kit.box3(self, Vector3(1.0, 0.03, 0.1), Vector3(rng.randf_range(-w, w), 0.02, rng.randf_range(2.0, 40.0)), Color(1, 1, 1, 0.7), true)
		flows.append(fl)
	cam = Kit.camera(self, Vector3(0, 9.0, sim.z + 9.0), Vector3(0, 0, sim.z - 4.0), 55.0)


func setup_ui() -> void:
	gauge = Control.new()
	gauge.draw.connect(_draw_gauge)
	Kit.place(ui, gauge, Vector2(640, 300), Vector2(56, 380))
	var chips := Kit.hbox(10)
	var dp := Kit.panel(Kit.NAVY, 14, 0, 6)
	dist_l = Kit.text("", 20, Kit.WHITE)
	dp.add_child(dist_l)
	chips.add_child(dp)
	var cp := Kit.panel(Color("1d6fb8"), 14, 0, 6)
	cur_l = Kit.text("", 20, Kit.WHITE)
	cp.add_child(cur_l)
	chips.add_child(cp)
	Kit.place(ui, chips, Vector2(70, 260))
	var row := Kit.hbox(12)
	left_b = Kit.button("◀ BABOR", Kit.BLUE, 24, 200, 110)
	left_b.name = "Left"
	left_b.button_down.connect(func() -> void: steer = -1.0)
	left_b.button_up.connect(func() -> void: steer = 0.0 if steer < 0.0 else steer)
	row.add_child(left_b)
	brake_b = Kit.button("FRENAR", Kit.RED, 26, 210, 110)
	brake_b.name = "Brake"
	brake_b.button_down.connect(func() -> void: braking = true)
	brake_b.button_up.connect(func() -> void: braking = false)
	row.add_child(brake_b)
	right_b = Kit.button("ESTRIBOR ▶", Kit.BLUE, 24, 200, 110)
	right_b.name = "Right"
	right_b.button_down.connect(func() -> void: steer = 1.0)
	right_b.button_up.connect(func() -> void: steer = 0.0 if steer > 0.0 else steer)
	row.add_child(right_b)
	Kit.place(ui, row, Vector2(0, screen_h() - 150))
	row.reset_size()
	row.position.x = (720 - row.get_combined_minimum_size().x) / 2.0
	rope_b = Kit.button("¡AMARRA!", Kit.ORANGE, 30, 360, 110)
	rope_b.name = "Rope"
	rope_b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	rope_b.pressed.connect(_rope)
	rope_b.visible = false
	Kit.place(ui, rope_b, Vector2(180, screen_h() - 150))
	info("Gobierna con BABOR y ESTRIBOR contra la corriente y FRENA antes de llegar: toca el muelle despacio dentro del atraque amarillo.", screen_h() - 270)


func process_game(delta: float) -> void:
	var w: float = DockingSim.HALF_W
	for fl: Node3D in flows:
		fl.position.x += sim.current * delta * 1.5
		if fl.position.x > w:
			fl.position.x = -w
		elif fl.position.x < -w:
			fl.position.x = w
	if phase == "sail":
		var ev: String = sim.step(delta, steer, braking)
		boat.position = Vector3(sim.x, -0.15 + sin(sim.t * 2.0) * 0.04, sim.z + half_len)
		boat.rotation.y = -clampf(sim.vx * 0.12, -0.25, 0.25)
		cam.position = Vector3(sim.x * 0.3, 9.0, sim.z + 9.0)
		cam.look_at(Vector3(sim.x * 0.3, 0, sim.z - 4.0))
		dist_l.text = "Muelle: %d m" % int(ceil(sim.z))
		cur_l.text = "Corriente %s %.1f" % ["→" if sim.current > 0.0 else "←", absf(sim.current)]
		gauge.queue_redraw()
		if ev == "banda":
			float_text("¡Golpe con la orilla!", false, sp(boat.position + Vector3(0, 2, 0)))
		elif ev == "contacto":
			_contact()
	elif phase == "ropes":
		_rope_t += delta * rope_speed
		rope_ring.position.x = sim.berth_x + (-1.2 if sim.ropes.is_empty() else 1.2) + sim.rope_offset(_rope_t)


func _contact() -> void:
	phase = "ropes"
	var msg: String
	var good: bool = not sim.hit and sim.in_berth()
	if sim.hit:
		msg = "¡Golpe contra el muelle! (%.1f)" % sim.contact_speed
		burst(boat.position + Vector3(0, 1, -1), Color("ffffff"), 18)
	elif not sim.in_berth():
		msg = "Fuera del atraque"
	else:
		msg = "¡Atracado suave!"
	float_text(msg, good, sp(boat.position + Vector3(0, 2, 0)))
	cam.position = Vector3(sim.berth_x, 7.0, 7.5)
	cam.look_at(Vector3(sim.berth_x, 0, -0.5))
	for btn: Button in [left_b, right_b, brake_b]:
		btn.visible = false
	rope_b.visible = true
	rope_ring.visible = true
	_rope_t = 0.0
	info("Pulsa ¡AMARRA! cuando el lazo amarillo esté sobre el bolardo (proa y popa).")


func _rope() -> void:
	if phase != "ropes" or sim.done() or Time.get_ticks_msec() - _last_tap < 250:
		return
	_last_tap = Time.get_ticks_msec()
	var bollard_x: float = sim.berth_x + (-1.2 if sim.ropes.is_empty() else 1.2)
	var r: String = sim.throw_rope(rope_ring.position.x - bollard_x)
	float_text({"perfecto": "¡Amarra perfecta!", "bien": "Amarrada", "fallida": "Amarra fallida"}[r], r != "fallida", sp(rope_ring.position + Vector3(0, 1.5, 0)))
	if r != "fallida":
		burst(rope_ring.position, Color("fff26b"))
	set_progress(0.5 + sim.ropes.size() * 0.25)
	if sim.done():
		phase = "done"
		rope_b.disabled = true
		end_game("¡Barco amarrado!" if not sim.hit else "Amarrado con golpe")


func _draw_gauge() -> void:
	var h: float = gauge.size.y
	gauge.draw_style_box(Kit.sb(Color("1b2a55"), 20, Color.TRANSPARENT, 0, 0, 0), Rect2(0, 0, 56, h))
	if sim == null:
		return
	var vmax: float = 3.6
	var safe_y: float = h - DockingSim.SAFE / vmax * h
	gauge.draw_rect(Rect2(4, safe_y, 48, h - safe_y - 4), Color(0.3, 1.0, 0.4, 0.45))
	var lv: float = clampf(sim.vz / vmax, 0.0, 1.0)
	gauge.draw_rect(Rect2(10, h - lv * h, 36, lv * h), Color("ff6b6b") if sim.vz > DockingSim.SAFE else Color("7dff8a"))


func results() -> Dictionary:
	var lines: Array[String] = ["Velocidad al tocar: %.1f (seguro hasta %.1f)" % [sim.contact_speed, DockingSim.SAFE],
			"%s · golpes con la orilla: %d" % ["Dentro del atraque" if sim.in_berth() else "Fuera del atraque", sim.bumps]]
	var fails: int = sim.ropes.count("fallida")
	lines.append("Amarras: %d de %d bien" % [sim.ropes.size() - fails, sim.ropes.size()])
	if from_port and sim.docked:
		lines.append_array(Harbor.finish_docking(company, sim.stars(), sim.hit)["lines"])
	return {"stars": sim.stars() if sim.docked else 1, "lines": lines}
