class_name FireScreen
extends MinigameScreen
## Aviso de los bomberos: mantén el dedo sobre cada ventana con fuego. El depósito se vacía y se rellena al soltar.

const FRONT: float = -0.6
const SIZE := Vector2(9.4, 5.0)
const FLOOR: float = 1.75

var job: FireJob
var house: Node3D
var flames: Dictionary = {}
var drops: Array[MeshInstance3D] = []
var finger: Vector2 = Vector2(-1, -1)
var hint_l: Label
var tank_c: Control
var live: bool = false
var _t: float = 0.0


func section() -> String:
	return "Bomberos"


func objective() -> String:
	return "Apaga tres incendios antes de que se extiendan"


func setup_world() -> void:
	time_left = 90.0
	job = FireJob.new(randi())
	Kit.world(self, Color("ffcf9e"), Color("d8c4b4"), Vector3(-50, 25, 0))
	Build.slab(self, Vector3(40, 0.2, 30), Vector3(0, -0.2, -4), Color("8ecb68"))
	Build.slab(self, Vector3(40, 0.06, 6.0), Vector3(0, -0.02, 3.4), Color("6b7489"))
	Build.slab(self, Vector3(40, 0.1, 1.2), Vector3(0, -0.02, 0.4), Color("d9d2c4"))
	for x: float in [-8.0, 8.0]:
		HoodArt._block(self, Vector3(x * 1.35, 0, -4.4), Vector2(6.0, 4.6), 4, int(absf(x)) + (1 if x > 0.0 else 0))
	HoodArt.engine(self, Vector3(0.3, 0.04, 2.6), 0.0, 1.0)
	Kit.m3("person_4", self, Vector3(-2.7, 0.04, 2.7), 1.0, 2.6)
	for i: int in 16:
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.13
		sm.height = 0.26
		sm.radial_segments = 8
		sm.rings = 4
		sm.material = WorkScreen.glow(Color("bfeaff"))
		m.mesh = sm
		m.visible = false
		add_child(m)
		drops.append(m)
	cam = Kit.camera(self, Vector3(0, 6.0, 17.5), Vector3(0, 4.0, 0), 40.0)


func setup_ui() -> void:
	var card := Kit.panel(Color(1, 1, 1, 0.97), 24, 5, 14)
	var v := Kit.vbox(8)
	hint_l = Kit.text("", 24, Color("c25b00"))
	hint_l.custom_minimum_size = Vector2(620, 0)
	hint_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hint_l)
	tank_c = Control.new()
	tank_c.custom_minimum_size = Vector2(620, 44)
	tank_c.draw.connect(_draw_tank)
	v.add_child(tank_c)
	card.add_child(v)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Kit.place(ui, card, Vector2(30, screen_h() - 170.0), Vector2(660, 0))
	_house()


func _house() -> void:
	if house != null:
		house.queue_free()
	flames.clear()
	house = Node3D.new()
	add_child(house)
	HoodArt._block(house, Vector3(0, 0, FRONT - SIZE.y / 2.0), SIZE, FireJob.ROWS + 1, job.round_i * 2 + 1)
	hint_l.text = "Mantén el dedo en la ventana para echar agua. Suelta para rellenar el depósito"
	set_progress(float(job.round_i) / job.rounds())
	live = true


## Centro de la ventana (columna, fila) en el mundo. Las mismas medidas que HoodArt._block.
func window_at(q: Vector2i) -> Vector3:
	var cols: int = maxi(3, int(SIZE.x / 1.7))
	return Vector3((q.x - (cols - 1) / 2.0) * (SIZE.x - 0.8) / cols, (q.y + 1) * FLOOR + 0.85, FRONT + 0.1)


func aim() -> Vector2i:
	var best := Vector2i(-1, -1)
	var d: float = 78.0
	for x: int in FireJob.COLS:
		for y: int in FireJob.ROWS:
			var l: float = cam.unproject_position(window_at(Vector2i(x, y))).distance_to(finger)
			if l < d:
				d = l
				best = Vector2i(x, y)
	return best


func _unhandled_input(e: InputEvent) -> void:
	if finished or paused:
		return
	var t := e as InputEventScreenTouch
	if t != null:
		finger = t.position if t.pressed else Vector2(-1, -1)
	var d := e as InputEventScreenDrag
	if d != null and finger.x >= 0.0:
		finger = d.position


func process_game(delta: float) -> void:
	_t += delta
	if not live:
		_jet(false)
		return
	var q: Vector2i = aim()
	var on: bool = finger.x >= 0.0
	var jumps: int = job.spreads
	for g: Vector2i in job.step(delta, q, on):
		burst(window_at(g) + Vector3(0, 0, 0.3), Color("ffffff"), 14)
		Sfx.play("pop")
	if job.spreads > jumps:
		float_text("¡Se extiende!", false, Vector2(360, 330))
	var spray: bool = on and not job.dry
	_jet(spray)
	Sfx.loop(spray)
	if on and job.dry:
		hint_l.text = "¡Sin agua! Suelta un momento para rellenar"
	_draw_flames()
	tank_c.queue_redraw()
	if job.clear():
		live = false
		Sfx.loop(false)
		_round_done()


func _round_done() -> void:
	job.next_round()
	float_text("¡Apagado!", true, Vector2(360, 380))
	Sfx.play("repaired")
	set_progress(float(job.round_i) / job.rounds())
	await get_tree().create_timer(1.0).timeout
	if finished or not is_inside_tree():
		return
	if job.done():
		end_game("¡Fuego apagado!")
	else:
		_house()


## Chorro desde el camión hasta la ventana (o hasta donde apunta el dedo).
func _jet(on: bool) -> void:
	var to: Vector3 = Vector3.ZERO
	if on:
		var q: Vector2i = aim()
		if q.x >= 0:
			to = window_at(q)
		else:
			var o: Vector3 = cam.project_ray_origin(finger)
			var d: Vector3 = cam.project_ray_normal(finger)
			to = o + d * ((FRONT + 0.1 - o.z) / d.z)
	var from := Vector3(-0.6, 2.2, 2.6)
	for i: int in drops.size():
		drops[i].visible = on
		if on:
			var k: float = fmod(float(i) / drops.size() + _t * 1.6, 1.0)
			drops[i].position = from.lerp(to, k) + Vector3(0, sin(k * PI) * 1.1, 0)
			drops[i].scale = Vector3.ONE * lerpf(0.7, 1.5, k)


## Llamas: tres conos que bailan, tan grandes como el fuego.
func _draw_flames() -> void:
	for q: Vector2i in flames.keys():
		if not job.fires.has(q):
			(flames[q] as Node3D).queue_free()
			flames.erase(q)
	for q: Vector2i in job.fires:
		if not flames.has(q):
			var n := Node3D.new()
			house.add_child(n)
			n.position = window_at(q) + Vector3(0, -0.45, 0.15)
			for e: Array in [[0.44, 1.35, 0.0, 0.0, "ff5a1f"], [0.3, 1.0, -0.26, 0.12, "ff8a1f"], [0.24, 0.8, 0.22, 0.18, "ffd23f"]]:
				var m := Build.cyl(n, e[0], e[1], Vector3(e[2], 0, e[3]), Color.WHITE, 0.02, 8)
				m.material_override = WorkScreen.glow(Color(str(e[4])))
			flames[q] = n
		var f: Node3D = flames[q]
		var s: float = 0.35 + float(job.fires[q]["heat"]) * 0.95
		var ph: float = q.x * 1.7 + q.y * 2.3
		f.scale = Vector3(s, s * (1.0 + sin(_t * 9.0 + ph) * 0.16), s)
		f.rotation.z = sin(_t * 6.0 + ph) * 0.09


func _draw_tank() -> void:
	var bg: StyleBoxFlat = Kit.sb(Color("d5deee"), 18, Color("5a648c"), 4, 0, 0)
	bg.shadow_size = 0
	tank_c.draw_style_box(bg, Rect2(0, 2, 620, 40))
	var fg: StyleBoxFlat = Kit.sb(Color("e8494f") if job.dry else Color("3f9be8"), 14, Color.TRANSPARENT, 0, 0, 0)
	fg.shadow_size = 0
	tank_c.draw_style_box(fg, Rect2(6, 8, maxf(28.0, 608.0 * job.tank), 28))
	tank_c.draw_string(Kit.font(), Vector2(0, 31), "AGUA", HORIZONTAL_ALIGNMENT_CENTER, 620, 22, Kit.NAVY)


func results() -> Dictionary:
	live = false
	_jet(false)
	var st: int = job.stars()
	var lines: Array[String] = ["Edificios a salvo: %d de %d" % [job.round_i, job.rounds()], "Ventanas a las que saltó el fuego: %d" % job.spreads]
	if from_town:
		var o: Dictionary = FireHouse.finish(company, st)
		if int(o["coins"]) > 0:
			lines.append("El ayuntamiento te paga %d monedas" % int(o["coins"]))
		if int(o["fixed"]) > 0:
			lines.append("De paso han reparado %d avería%s" % [int(o["fixed"]), "" if int(o["fixed"]) == 1 else "s"])
		Game.save()
	return {"stars": st, "lines": lines}


func can_retry() -> bool:
	return not from_town or FireHouse.ready(company)


func exit_note() -> String:
	return "El aviso seguirá esperando."
