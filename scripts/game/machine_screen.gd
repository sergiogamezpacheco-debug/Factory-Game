class_name MachineScreen
extends MinigameScreen
## Práctica de la escuela: el maestro mueve los mandos de una máquina y hay que repetir el orden.

const NAMES: Array[String] = ["PALANCA", "BOTÓN", "VÁLVULA", "LLAVE"]
const COLS: Array[String] = ["e8494f", "ffb400", "2f9be8", "35b565"]

var job: MachineJob
var phase: String = "show"
var pads: Array[Button] = []
var arts: Array[Control] = []
var lit: Array[float] = [0.0, 0.0, 0.0, 0.0]
var hint_l: Label
var dots: Control
var gears: Array[Node3D] = []
## Más rápido en las pruebas.
var pace: float = 1.0


func section() -> String:
	return "Escuela"


func objective() -> String:
	return "Repite el orden de los mandos en cuatro máquinas"


func setup_world() -> void:
	time_left = 90.0
	job = MachineJob.new(randi())
	Kit.world(self, Color("ffe6a8"), Color("d8d2c2"), Vector3(-50, 25, 0))
	Build.slab(self, Vector3(30, 0.2, 20), Vector3(0, -0.2, 0), Color("d9b98a"))
	Build.slab(self, Vector3(14, 7, 0.3), Vector3(0, 0, -3.2), Color("fff0c8"))
	Build.slab(self, Vector3(5.6, 2.4, 0.2), Vector3(0, 2.7, -3.0), Color("8a5a2b"))
	Build.slab(self, Vector3(5.3, 2.1, 0.24), Vector3(0, 2.85, -3.0), Color("2f5a4a"))
	for e: Array in [[-1.2, 3.9, 0.7], [0.15, 3.65, 0.5], [1.3, 3.95, 0.62]]:
		var g := Node3D.new()
		add_child(g)
		g.position = Vector3(e[0], e[1], -2.8)
		var r: float = e[2]
		var dc := Build.cyl(g, r * 0.8, 0.12, Vector3.ZERO, Color("a9c7bd"), -1.0, 18)
		dc.rotation.x = PI / 2.0
		dc.position = Vector3.ZERO
		for i: int in 8:
			Build.slab(g, Vector3(r * 0.34, r * 0.34, 0.12), Vector3(cos(i * PI / 4.0) * r * 0.86, sin(i * PI / 4.0) * r * 0.86 - r * 0.17, 0), Color("a9c7bd"))
		gears.append(g)
	Kit.m3("worker_cheer", self, Vector3(-3.3, 0, -1.4), 1.5, 0.35)
	for i: int in 3:
		Kit.m3("person_%d" % (i * 2 + 1), self, Vector3(1.6 + i * 1.1, 0, -1.6), 1.15, -0.2)
	cam = Kit.camera(self, Vector3(0, 3.4, 9.5), Vector3(0, 0.2, 0), 46.0)


func setup_ui() -> void:
	var card := Kit.panel(Color("5c6f8c"), 30, 6, 14, Color("3b4a66"), 6)
	var v := Kit.vbox(12)
	hint_l = Kit.text("", 26, Kit.WHITE, 6)
	hint_l.custom_minimum_size = Vector2(620, 40)
	v.add_child(hint_l)
	dots = Control.new()
	dots.custom_minimum_size = Vector2(620, 34)
	dots.draw.connect(_draw_dots)
	v.add_child(dots)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	for i: int in MachineJob.PADS:
		var b := Kit.button("", Color(COLS[i]).darkened(0.12), 24, 312, 224)
		b.name = "Pad%d" % i
		var art := Control.new()
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.draw.connect(func() -> void: _draw_pad(art, i))
		b.add_child(art)
		b.pressed.connect(func() -> void: _press(i))
		pads.append(b)
		arts.append(art)
		grid.add_child(b)
	v.add_child(grid)
	card.add_child(v)
	Kit.place(ui, card, Vector2(24, 0), Vector2(672, 0))
	card.reset_size()
	card.position.y = screen_h() - 26.0 - card.get_combined_minimum_size().y
	_show_seq()


func _show_seq() -> void:
	phase = "show"
	hint_l.text = "Máquina %d de %d · mira bien" % [job.round_i + 1, MachineJob.LENGTHS.size()]
	set_progress(float(job.round_i) / MachineJob.LENGTHS.size())
	dots.queue_redraw()
	await get_tree().create_timer(0.7 * pace).timeout
	for p: int in job.seq.duplicate():
		if finished or not is_inside_tree():
			return
		lit[p] = 1.0
		Sfx.play("pop")
		await get_tree().create_timer(0.62 * pace).timeout
	if finished or not is_inside_tree():
		return
	phase = "play"
	hint_l.text = "¡Ahora tú! En el mismo orden"


func _press(i: int) -> void:
	if phase != "play" or finished or paused:
		return
	lit[i] = 1.0
	var r: String = job.press(i)
	dots.queue_redraw()
	if r == "bien":
		Sfx.play("pop")
		return
	phase = "wait"
	float_text("¡Máquina en marcha!" if r == "serie" else "Ese no era", r == "serie", Vector2(360, 420))
	if r == "serie":
		Sfx.play("repaired")
	await get_tree().create_timer(0.9 * pace).timeout
	if finished or not is_inside_tree():
		return
	if job.done():
		end_game("¡Práctica aprobada!")
	else:
		_show_seq()


func process_game(delta: float) -> void:
	for i: int in lit.size():
		if lit[i] > 0.0:
			lit[i] = maxf(0.0, lit[i] - delta * 2.4)
			arts[i].queue_redraw()
	for i: int in gears.size():
		if i < job.round_i:
			gears[i].rotation.z += delta * (1.4 if i % 2 == 0 else -1.8)


func _draw_dots() -> void:
	var n: int = job.seq.size()
	for i: int in n:
		var at := Vector2(dots.size.x / 2.0 + (i - (n - 1) / 2.0) * 44.0, 17)
		dots.draw_circle(at, 14.0, Color("2b364e"))
		if i < job.at:
			dots.draw_circle(at, 10.0, Color("7ff0a0"))


## Cada mando con su dibujo; `lit` lo mueve y lo ilumina.
func _draw_pad(c: Control, i: int) -> void:
	var o: Vector2 = c.size / 2.0 + Vector2(0, -14)
	var on: float = lit[i]
	if on > 0.0:
		var sb: StyleBoxFlat = Kit.sb(Color(1, 1, 1, 0.6 * on), 24, Color(1, 1, 1, on), 8, 0, 0)
		sb.shadow_size = 0
		c.draw_style_box(sb, Rect2(Vector2.ZERO, c.size))
	var w := Color.WHITE
	var k := Color("2b364e")
	match i:
		0:
			c.draw_style_box(Kit.sb(k, 12, Color.TRANSPARENT, 0, 0, 0), Rect2(o + Vector2(-56, 34), Vector2(112, 34)))
			var tip: Vector2 = o + Vector2(0, 40) + Vector2(0, -100).rotated(lerpf(-0.5, 0.6, on))
			c.draw_line(o + Vector2(0, 40), tip, w, 16.0, true)
			c.draw_circle(tip, 25.0, k)
			c.draw_circle(tip, 20.0, w)
		1:
			c.draw_circle(o, 72.0, k)
			c.draw_circle(o + Vector2(0, -12.0 * (1.0 - on)), 56.0, w)
			c.draw_circle(o + Vector2(0, -12.0 * (1.0 - on)), 44.0, Color(COLS[1]))
		2:
			var a: float = on * 1.6
			c.draw_arc(o, 58.0, 0, TAU, 40, k, 26.0, true)
			c.draw_arc(o, 58.0, 0, TAU, 40, w, 16.0, true)
			for j: int in 3:
				c.draw_line(o, o + Vector2(56, 0).rotated(a + j * TAU / 3.0), w, 13.0, true)
			c.draw_circle(o, 19.0, k)
		3:
			c.draw_set_transform(o, on * 1.1)
			c.draw_circle(Vector2(-46, 0), 36.0, w)
			c.draw_circle(Vector2(-46, 0), 16.0, Color(COLS[3]).darkened(0.12))
			c.draw_line(Vector2(-14, 0), Vector2(78, 0), w, 18.0)
			for x: float in [48.0, 70.0]:
				c.draw_line(Vector2(x, 0), Vector2(x, 32), w, 15.0)
			c.draw_set_transform(Vector2.ZERO)
	c.draw_string_outline(Kit.font(), Vector2(0, c.size.y - 22), NAMES[i], HORIZONTAL_ALIGNMENT_CENTER, c.size.x, 26, 8, k)
	c.draw_string(Kit.font(), Vector2(0, c.size.y - 22), NAMES[i], HORIZONTAL_ALIGNMENT_CENTER, c.size.x, 26, w)


func results() -> Dictionary:
	var st: int = job.stars()
	var lines: Array[String] = ["Máquinas en marcha: %d de %d" % [job.round_i, MachineJob.LENGTHS.size()], "Fallos: %d" % job.errors]
	if from_town:
		var n: int = School.practice(company, st)
		if n > 0:
			lines.append("%d curso%s un %d %% más corto%s" % [n, "" if n == 1 else "s", st * 20, "" if n == 1 else "s"])
		Game.save()
	return {"stars": st, "lines": lines}


func can_retry() -> bool:
	return not from_town or School.can_practice(company)


func exit_note() -> String:
	return "Los cursos siguen igual y puedes volver a la práctica cuando quieras."
