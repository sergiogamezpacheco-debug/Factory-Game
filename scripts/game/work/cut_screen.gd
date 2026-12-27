class_name CutScreen
extends WorkScreen
## Papelería · Acabado: desliza el dedo de arriba abajo por la línea para cortar la pila de papel.

const C := Vector2(360, 670)
const LINES: int = 2
var line: Array[Vector2] = []
var trail: PackedVector2Array = PackedVector2Array()
var notes: Array = []
var fall: float = -1.0
var side: float = 1.0
var board: Control


func trade() -> String:
	return "papeleria"


func finishing() -> bool:
	return true


func objective() -> String:
	return "Corta a medida %d pilas de papel" % job.rounds


func scene() -> void:
	table()
	cam = Kit.camera(self, Vector3(0, 4.7, 8.0), Vector3(0, 1.75, 0.5), 34.0)


func controls() -> void:
	board = canvas(_paint)


func begin() -> void:
	notes.clear()
	_line()


func _line() -> void:
	side = 1.0 if notes.size() % 2 == 0 else -1.0
	var x: float = C.x + side * rng.randf_range(90.0, 150.0)
	var lean: float = rng.randf_range(-46.0, 46.0)
	line = [Vector2(x - lean, C.y - 250), Vector2(x + lean, C.y + 250)]
	trail.clear()
	fall = -1.0
	hint_l.text = "Pon el dedo en la flecha y baja por la línea roja"
	live = true
	board.queue_redraw()


func _paint(c: Control) -> void:
	c.draw_style_box(Kit.sb(Color("8a94a8"), 22), Rect2(C - Vector2(320, 300), Vector2(640, 600)))
	for i: int in 8:
		c.draw_line(C + Vector2(-300, -262 + i * 75), C + Vector2(300, -262 + i * 75), Color(1, 1, 1, 0.16), 3)
	if line.is_empty():
		return
	var a: Vector2 = line[0]
	var b: Vector2 = line[1]
	var l: float = C.x - 230.0
	var r: float = C.x + 230.0
	# Pila: el lado bueno y el recorte, que se cae al cortar
	var far: float = r if side > 0.0 else l
	var near: float = l if side > 0.0 else r
	var push := Vector2(side * maxf(0.0, fall) * 160.0, maxf(0.0, fall) * 90.0)
	for k: int in 4:
		var s := Vector2(0, 14 - k * 5)
		var tone: Color = Color("fffdf6") if k == 3 else Color("d9dfea")
		c.draw_colored_polygon(PackedVector2Array([Vector2(near, a.y) + s, a + s, b + s, Vector2(near, b.y) + s]), tone)
		if fall < 1.0:
			c.draw_colored_polygon(PackedVector2Array([Vector2(far, a.y) + s + push, a + s + push, b + s + push, Vector2(far, b.y) + s + push]), Color(tone, 1.0 - maxf(0.0, fall)))
	var ink: Color = pcol() if pcol().get_luminance() < 0.85 else Color("8fa4c8")
	for i: int in 9:
		c.draw_line(Vector2(near + side * 26, a.y + 50 + i * 48), Vector2(near + side * 200, a.y + 50 + i * 48), Color(ink, 0.5), 6)
	if fall < 0.0:
		c.draw_dashed_line(a, b, Color("ef3b4a"), 7, 20)
		if trail.is_empty():
			c.draw_circle(a - Vector2(0, 34), 30, Color("ef3b4a"))
			c.draw_colored_polygon(PackedVector2Array([a + Vector2(-15, -42), a + Vector2(15, -42), a + Vector2(0, -20)]), Color.WHITE)
	if trail.size() > 1:
		c.draw_polyline(trail, Color("2b3352"), 6, true)
		var p: Vector2 = trail[-1]
		c.draw_style_box(Kit.sb(Color("dfe6f0"), 6, Color("5d6679"), 3), Rect2(p.x - 9, p.y - 150, 18, 150))
		c.draw_style_box(Kit.sb(Color("ef3b4a"), 14), Rect2(p.x - 26, p.y - 210, 52, 70))


func _unhandled_input(e: InputEvent) -> void:
	if not live or finished or paused:
		return
	var t := e as InputEventScreenTouch
	if t != null:
		if t.pressed:
			if t.position.distance_to(line[0]) < 110.0:
				trail = PackedVector2Array([t.position])
		elif not trail.is_empty():
			_end()
		return
	var d := e as InputEventScreenDrag
	if d != null and not trail.is_empty():
		trail.append(d.position)
		board.queue_redraw()
		if d.position.y >= line[1].y:
			_end()


func _end() -> void:
	if trail[-1].y < line[1].y - 40.0:
		trail.clear()
		board.queue_redraw()
		float_text("Baja hasta el final", false, C - Vector2(0, 200))
		return
	var err: float = 0.0
	for p: Vector2 in trail:
		err = maxf(err, Geometry2D.get_closest_point_to_segment_uncapped(p, line[0], line[1]).distance_to(p))
	var r: String = WorkJob.judge(err, 20.0, 42.0)
	notes.append(r)
	live = false
	Sfx.play("tape")
	var tw := board.create_tween()
	tw.tween_method(func(v: float) -> void:
		fall = v
		board.queue_redraw(), 0.0, 1.0, 0.35)
	if notes.size() < LINES:
		float_text({"perfecto": "¡Corte perfecto!", "bien": "Buen corte", "mal": "Torcido"}[r], r != "mal", C - Vector2(0, 200))
		tw.tween_interval(0.2)
		tw.tween_callback(_line)
	else:
		close(WorkJob.merge(notes), C - Vector2(0, 200), ["¡A medida!", "Buen corte", "Torcido"])
