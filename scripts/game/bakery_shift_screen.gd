class_name BakeryShiftScreen
extends MinigameScreen
## Turno en la panadería. Cada masa se pliega cuatro veces al ritmo (deslizando hacia donde marca la flecha
## cuando el aro se cierra) y da tres panes, que se sacan del horno cuando su barra está en verde.

const BEAT: float = 1.25
const DOUGH := Vector3(0, 1.12, 1.5)
const SLOT_X: float = 1.5

var k: Dictionary = {}
var job: BakeryJob
var phase: String = ""
var root3: Node3D
var dough: Node3D
var guide: Control
var hint_l: Label
var combo_l: Label
var tray: Control
var bars: Array[Control] = []
var loaves: Array[Node3D] = []
var people: Array[Node3D] = []
## Aro: tiempo que falta para el golpe y dirección del pliegue (0 izquierda, 1 derecha, 2 arriba, 3 abajo).
var beat_t: float = BEAT
var dir_i: int = 0
var _from := Vector2.ZERO
var _down: bool = false
var _done_fold: bool = false
var _flash: float = 0.0
var _paid: bool = false


func section() -> String:
	return "Panadería"


func objective() -> String:
	return "Amasa al ritmo y saca cada pan en su punto"


func exit_note() -> String:
	return "Se cobra lo que ya has servido. Los clientes sin atender siguen en la cola."


func setup_world() -> void:
	var cfg: Dictionary = Cafe.cfg({"shop": "panaderia"})
	var n: int = int(cfg["shift"]["clients"])
	var menu: Array[String] = Cafe.menu(5, {"shop": "panaderia"})
	if from_cafe:
		k = company.factory_by_uid(uid)["cafe"]
		n = maxi(1, Cafe.shift_size(k))
		menu = Cafe.menu(int(k["level"]), k)
		k["busy"] = true
	job = BakeryJob.new(randi(), menu, n)
	time_left = float(cfg["shift"]["seconds"])
	Kit.world(self, Color("f3cfa0"), Color("b7a392"), Vector3(-50, 25, 0))
	Build.slab(self, Vector3(20, 0.2, 30), Vector3(0, -0.3, 0), Color("c9a071"))
	Build.slab(self, Vector3(20, 9, 0.3), Vector3(0, 0, -7), Color("e9c793"))
	Build.slab(self, Vector3(20, 1.6, 0.36), Vector3(0, 0, -7), Color("9c5836"))
	Build.slab(self, Vector3(12, 1.0, 5.4), Vector3(0, 0, 1.0), Color("9c5836"))
	Build.slab(self, Vector3(12.2, 0.12, 5.6), Vector3(0, 0.95, 1.0), Color("b98458"))
	for i: int in 9:
		Build.slab(self, Vector3(12.2, 0.012, 0.04), Vector3(0, 1.065, -1.5 + i * 0.62), Color("a5724a"))
	root3 = Node3D.new()
	add_child(root3)
	cam = Kit.camera(self, Vector3(0, 6.2, 7.2), Vector3(0, 1.2, 0.4), 46.0)
	coin_from = Vector2(360, 560)


func setup_ui() -> void:
	guide = Control.new()
	guide.set_anchors_preset(Control.PRESET_FULL_RECT)
	guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide.draw.connect(_draw_guide)
	ui.add_child(guide)
	combo_l = Kit.text("", 38, Color("ffd21f"), 12)
	Kit.place(ui, combo_l, Vector2(0, 250), Vector2(720, 50))
	var np := Kit.panel(Kit.NAVY, 20, 4, 10)
	hint_l = Kit.text("", 24, Kit.WHITE)
	hint_l.custom_minimum_size = Vector2(620, 0)
	np.add_child(hint_l)
	Kit.place(ui, np, Vector2(40, screen_h() - 300.0), Vector2(640, 0))
	_batch()


func _exit_tree() -> void:
	super._exit_tree()
	k.erase("busy")
	Sfx.loop(false)


static func model_of(id: String) -> String:
	return str(Cafe.item(id)["model"])


func _clear() -> void:
	for c: Node in root3.get_children():
		root3.remove_child(c)
		c.queue_free()
	for b: Control in bars:
		b.queue_free()
	bars.clear()
	loaves.clear()


# ---------------------------------------------------------------- masa
func _batch() -> void:
	if job.done():
		end_game("¡Turno terminado!")
		return
	_clear()
	set_progress(float(job.batch) / job.batches())
	phase = "fold"
	Build.slab(root3, Vector3(3.8, 0.05, 2.8), Vector3(0, 1.07, 1.5), Color("d9b27c"))
	for i: int in 26:
		Build.cyl(root3, 0.05 + 0.05 * (i % 3), 0.01, Vector3(sin(i * 2.4) * (0.3 + i * 0.055), 1.125, 1.5 + cos(i * 2.4) * (0.3 + i * 0.038)), Color("f6ead0"))
	dough = Kit.m3("dough_ball", root3, DOUGH, 1.0)
	dough.scale = Vector3(3.0, 2.2, 2.4)
	for e: Array in [["loaf", Vector3(-3.0, 1.07, -0.7), 1.3], ["croissant", Vector3(2.9, 1.07, -0.6), 1.5], ["baguette", Vector3(-1.5, 1.07, -0.9), 1.1], ["jar_sugar", Vector3(1.6, 1.07, -0.8), 1.4]]:
		Kit.m3(str(e[0]), root3, e[1], float(e[2]), 0.3)
	_crowd()
	_tray()
	hint_l.text = "Masa %d de %d · desliza hacia la flecha cuando el aro se cierre" % [job.batch + 1, job.batches()]
	_next_fold()


## Los tres clientes de esta masa, con lo que esperan.
func _crowd() -> void:
	people.clear()
	var it: Array[String] = job.items()
	for i: int in it.size():
		var p: Node3D = Kit.m3("person_%d" % ((job.batch * 3 + i) % 6), root3, Vector3((i - (it.size() - 1) / 2.0) * 2.3, 0, -3.6), 1.5)
		p.set_meta("t", i * 1.4)
		people.append(p)


func _tray() -> void:
	if tray != null:
		tray.queue_free()
	tray = Kit.panel(Color(1, 1, 1, 0.97), 24, 5, 12)
	var h := Kit.hbox(10)
	for id: String in job.items():
		var b := Kit.panel(Color("ffe9c4"), 20, 5, 8, Color("e0a040"), 3)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := Kit.vbox(2)
		var ct := CenterContainer.new()
		ct.add_child(Kit.thumb(model_of(id), 84))
		v.add_child(ct)
		v.add_child(Kit.text(str(Cafe.item(id)["name"]).to_upper(), 20, Color("8a4a12")))
		b.add_child(v)
		h.add_child(b)
	tray.add_child(h)
	Kit.place(ui, tray, Vector2(18, screen_h() - 200.0), Vector2(684, 0))


func _next_fold() -> void:
	beat_t = BEAT
	_done_fold = false
	var d: int = randi_range(0, 3)
	dir_i = d if d != dir_i else (d + 1) % 4


const DIRS: Array[Vector2] = [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]


func _draw_guide() -> void:
	if phase != "fold" or finished:
		return
	var c: Vector2 = sp(DOUGH + Vector3(0, 0.6, 0))
	guide.draw_arc(c, 92, 0, TAU, 60, Color(1, 1, 1, 0.95), 9, true)
	var k2: float = clampf(beat_t / BEAT, -0.4, 1.0)
	var hot: bool = absf(beat_t) < 0.13
	if not _done_fold:
		guide.draw_arc(c, 92.0 + maxf(-30.0, k2 * 150.0), 0, TAU, 60, Color("6dff7a") if hot else Color("ffd21f"), 11, true)
	if _flash > 0.0:
		guide.draw_circle(c, 92, Color(0.4, 1.0, 0.5, _flash * 0.45))
	var d: Vector2 = DIRS[dir_i]
	var n := Vector2(-d.y, d.x)
	var a: Vector2 = c - d * 52.0
	var tip: Vector2 = c + d * 66.0
	for w: Array in [[34.0, Kit.NAVY, 8.0], [22.0, Color.WHITE, 0.0]]:
		guide.draw_line(a - d * float(w[2]) * 0.5, tip - d * 34.0, w[1], w[0])
		var g: float = w[2]
		guide.draw_colored_polygon(PackedVector2Array([tip + d * g, tip - d * (42.0 + g * 0.4) + n * (40.0 + g), tip - d * (42.0 + g * 0.4) - n * (40.0 + g)]), w[1])


func _unhandled_input(e: InputEvent) -> void:
	if finished or paused or phase != "fold":
		return
	var t := e as InputEventScreenTouch
	if t != null:
		_down = t.pressed
		_from = t.position
		return
	var d := e as InputEventScreenDrag
	if d != null and _down and not _done_fold and _from.distance_to(d.position) > 46.0:
		_down = false
		var v: Vector2 = (d.position - _from).normalized()
		_fold(v.dot(DIRS[dir_i]) > 0.7)


func _fold(right_way: bool) -> void:
	if _done_fold or phase != "fold":
		return
	_done_fold = true
	var q: float = job.fold(beat_t, right_way)
	var at: Vector2 = sp(DOUGH + Vector3(0, 0.6, 0)) + Vector2(0, -150)
	float_text("¡Perfecto!" if q >= 1.0 else ("Bien" if q >= 0.7 else ("Al revés" if not right_way else ("Pronto" if beat_t > 0.0 else "Tarde"))), q >= 0.7, at)
	_flash = 1.0 if q >= 0.7 else 0.0
	combo_l.text = "PLIEGUE %d DE %d" % [job.folds.size(), BakeryJob.FOLDS]
	burst(DOUGH + Vector3(0, 0.6, 0), Color("fff8ea"), 14)
	# La masa se dobla hacia el lado de la flecha
	var dv: Vector2 = DIRS[dir_i]
	var s0 := Vector3(2.6, 2.6, 2.2)
	var tw := dough.create_tween()
	tw.tween_property(dough, "scale", Vector3(s0.x * (1.35 if dv.x != 0.0 else 0.8), 1.3, s0.z * (1.35 if dv.y != 0.0 else 0.8)), 0.12)
	tw.tween_property(dough, "position", DOUGH + Vector3(dv.x, 0, dv.y) * 0.25, 0.1)
	tw.tween_property(dough, "scale", s0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(dough, "position", DOUGH, 0.2)
	var done: bool = job.kneaded()
	tw.tween_callback(func() -> void:
		if finished:
			return
		if done:
			_open_oven()
		else:
			_next_fold())


# ---------------------------------------------------------------- horno
func _open_oven() -> void:
	_clear()
	combo_l.text = ""
	phase = "bake"
	guide.queue_redraw()
	Sfx.play("whoosh")
	job.load_oven()
	hint_l.text = "Toca cada pan cuando su barra esté en verde"
	Build.slab(root3, Vector3(8.4, 4.4, 1.6), Vector3(0, 1.0, -2.6), Color("a8583c"))
	for r: int in 6:
		for x: int in 9:
			Build.slab(root3, Vector3(0.8, 0.6, 0.06), Vector3(-3.55 + x * 0.88 + (0.2 if r % 2 == 0 else 0.0), 1.05 + r * 0.72, -1.8), Color("bf6c4b") if (x + r) % 3 != 0 else Color("9a4a31"))
	Build.slab(root3, Vector3(5.6, 2.2, 0.1), Vector3(0, 1.4, -1.72), Color("3a1a12"))
	Kit.box3(root3, Vector3(5.3, 0.4, 0.06), Vector3(0, 1.66, -1.64), Color("ff8a2f"), true)
	Build.slab(root3, Vector3(5.6, 0.12, 1.5), Vector3(0, 1.35, -0.95), Color("6d7486"))
	for i: int in job.oven.size():
		var x: float = (i - (job.oven.size() - 1) / 2.0) * 1.75
		var n: Node3D = Kit.m3(model_of(str(job.oven[i]["id"])), root3, Vector3(x, 1.5, -0.85), 1.5, 0.3)
		loaves.append(n)
		var bar := Control.new()
		bar.size = Vector2(158, 30)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var idx: int = i
		bar.draw.connect(func() -> void: _draw_bake(bar, idx))
		ui.add_child(bar)
		var at: Vector2 = sp(n.position + Vector3(0, 1.0, 0))
		bar.position = Vector2(at.x - 79.0, at.y - 70.0)
		bars.append(bar)
		var hit := Control.new()
		hit.name = "Loaf%d" % i
		hit.size = Vector2(160, 190)
		hit.position = Vector2(at.x - 80.0, at.y - 80.0)
		hit.mouse_filter = Control.MOUSE_FILTER_STOP
		hit.gui_input.connect(func(e: InputEvent) -> void:
			var mb := e as InputEventMouseButton
			if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_take(idx))
		bar.add_child(hit)
		hit.position -= bar.position


func _draw_bake(c: Control, i: int) -> void:
	if i >= job.oven.size():
		return
	var o: Dictionary = job.oven[i]
	if bool(o["out"]):
		return
	var t: float = float(o["t"])
	var w: float = c.size.x - 12.0
	c.draw_style_box(Kit.sb(Color("1b2a55"), 15, Color.WHITE, 2, 0, 0), Rect2(Vector2.ZERO, c.size))
	c.draw_rect(Rect2(6 + w * BakeryJob.LO, 6, w * (BakeryJob.HI - BakeryJob.LO), 18), Color("2f8a45"))
	var ok: bool = t >= BakeryJob.LO and t <= BakeryJob.HI
	var col: Color = Color("6dff7a") if ok else (Color("ffd21f") if t < BakeryJob.LO else Kit.RED)
	c.draw_rect(Rect2(6, 9, w * clampf(t, 0.0, 1.0), 12), col)
	var s: String = "¡YA!" if ok else ("CRUDO" if t < BakeryJob.LO else "SE QUEMA")
	var f: Font = Kit.font()
	c.draw_string_outline(f, Vector2(0, -10), s, HORIZONTAL_ALIGNMENT_CENTER, c.size.x, 24, 9, Kit.NAVY)
	c.draw_string(f, Vector2(0, -10), s, HORIZONTAL_ALIGNMENT_CENTER, c.size.x, 24, col if not ok else Color.WHITE)


func _take(i: int) -> void:
	if finished or paused or phase != "bake" or bool(job.oven[i]["out"]):
		return
	_out(i, job.take(i))


func _out(i: int, q: float) -> void:
	bars[i].visible = false
	var n: Node3D = loaves[i]
	float_text("¡Perfecto!" if q >= 1.0 else ("Bien" if q >= 0.6 else ("Crudo" if float(job.oven[i]["t"]) < BakeryJob.LO else "Quemado")), q >= 0.6, bars[i].position + Vector2(79, 0))
	if q < 0.6 and float(job.oven[i]["t"]) > BakeryJob.LO:
		for mi: Node in n.find_children("*", "MeshInstance3D", true, false):
			var m := StandardMaterial3D.new()
			m.albedo_color = Color("3a2a22")
			(mi as MeshInstance3D).material_override = m
	var tw := n.create_tween()
	tw.tween_property(n, "position", Vector3(n.position.x, 2.4, 0.6), 0.18)
	tw.tween_property(n, "position", Vector3(n.position.x, 1.1, 1.9), 0.18).set_ease(Tween.EASE_IN)
	if job.oven_empty():
		phase = "serve"
		await get_tree().create_timer(0.85).timeout
		if finished:
			return
		Sfx.play("cash")
		job.next_batch()
		_batch()


func process_game(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 2.5)
	for p: Node3D in people:
		if is_instance_valid(p):
			p.position.y = absf(sin(time_left * 2.4 + float(p.get_meta("t")))) * 0.07
	match phase:
		"fold":
			if not _done_fold:
				beat_t -= delta
				if beat_t < -0.42:
					_fold(true)
			guide.queue_redraw()
		"bake":
			for i: int in job.bake(delta):
				_out(i, BakeryJob.bake_quality(1.0))
			for b: Control in bars:
				b.queue_redraw()


func _pay() -> Dictionary:
	if _paid:
		return {}
	_paid = true
	if not from_cafe:
		return {}
	var q: float = job.quality()
	var n: int = job.served.size()
	var out: Dictionary = Cafe.finish_shift(company, k, n, 0, job.served, int(round(n * q * float(Cafe.cfg(k)["shift"]["tip"]))) if q > 0.75 else 0, q)
	Game.save()
	return out


func abandon() -> void:
	_pay()


func results() -> Dictionary:
	var q: float = job.quality()
	var n: int = job.served.size()
	var all: bool = n >= job.wants.size()
	var stars: int = 0 if n == 0 else (3 if q >= 0.86 and all else (2 if q >= 0.66 else 1))
	var lines: Array[String] = ["Clientes servidos: %d de %d" % [n, job.wants.size()], "Calidad: %d %%" % int(round(q * 100.0))]
	var out: Dictionary = _pay()
	if not out.is_empty():
		lines.append("Ventas %d · propinas %d · ingredientes −%d" % [int(out["sales"]), int(out["tips"]), int(out["cost"])])
		lines.append("Ganas %d monedas" % int(out["net"]))
	return {"stars": stars, "lines": lines}


func can_retry() -> bool:
	return not from_cafe or Cafe.shift_size(k) >= 3
