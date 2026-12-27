class_name PrintScreen
extends WorkScreen
## Papelería · Producción: la hoja sale con los colores movidos. Arrastra cada tinta hasta que sus marcas coincidan.

const INKS: Array = [["AZUL", Color(0.05, 0.62, 0.95, 0.72)], ["ROSA", Color(0.95, 0.1, 0.55, 0.6)], ["AMARILLA", Color(1.0, 0.84, 0.0, 0.62)]]
const C := Vector2(360, 660)
var off: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var ink: int = 1
var notes: Array = []
var board: Control
var pic: int = 0


func trade() -> String:
	return "papeleria"


func objective() -> String:
	return "Ajusta los colores de %d láminas" % job.rounds


func scene() -> void:
	table()
	cam = Kit.camera(self, Vector3(0, 4.7, 8.0), Vector3(0, 1.75, 0.5), 34.0)


func controls() -> void:
	board = canvas(_paint)


func begin() -> void:
	pic = kind() % 4
	notes.clear()
	ink = 1
	for i: int in [1, 2]:
		off[i] = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(60.0, 105.0)
	_say()
	board.modulate.a = 0.0
	board.create_tween().tween_property(board, "modulate:a", 1.0, 0.25)
	live = true


func _say() -> void:
	hint_l.text = "Arrastra la tinta %s hasta que las marcas coincidan" % str(INKS[ink][0])
	board.queue_redraw()


## Dibujo de la lámina con una tinta: barco, casa, cohete o flor.
func _art(c: Control, o: Vector2, col: Color, i: int) -> void:
	match pic:
		0:
			if i != 1:
				c.draw_colored_polygon(PackedVector2Array([o + Vector2(-130, 70), o + Vector2(130, 70), o + Vector2(82, 134), o + Vector2(-82, 134)]), col)
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(-8, 58), o + Vector2(-8, -140), o + Vector2(104, 40)]), col)
			if i != 0:
				c.draw_circle(o + Vector2(-86, -96), 34, col)
		1:
			if i != 1:
				c.draw_rect(Rect2(o + Vector2(-92, -20), Vector2(184, 150)), col)
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(-120, -14), o + Vector2(0, -130), o + Vector2(120, -14)]), col)
			if i != 0:
				c.draw_rect(Rect2(o + Vector2(-24, 46), Vector2(48, 84)), col)
		2:
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -146), o + Vector2(46, -70), o + Vector2(46, 70), o + Vector2(-46, 70), o + Vector2(-46, -70)]), col)
			if i != 1:
				c.draw_circle(o + Vector2(0, -36), 24, col)
			if i != 0:
				c.draw_colored_polygon(PackedVector2Array([o + Vector2(-30, 76), o + Vector2(30, 76), o + Vector2(0, 142)]), col)
				c.draw_colored_polygon(PackedVector2Array([o + Vector2(48, 20), o + Vector2(94, 90), o + Vector2(48, 70)]), col)
				c.draw_colored_polygon(PackedVector2Array([o + Vector2(-48, 20), o + Vector2(-94, 90), o + Vector2(-48, 70)]), col)
		_:
			for k: int in 6:
				if (k + i) % 3 != 0 or i == 0:
					c.draw_circle(o + Vector2.from_angle(TAU * k / 6.0) * 72, 42, col)
			if i != 0:
				c.draw_circle(o, 38, col)


func _mark(c: Control, at: Vector2, col: Color) -> void:
	c.draw_arc(at, 15, 0, TAU, 26, col, 4, true)
	c.draw_line(at - Vector2(25, 0), at + Vector2(25, 0), col, 3)
	c.draw_line(at - Vector2(0, 25), at + Vector2(0, 25), col, 3)


func _paint(c: Control) -> void:
	c.draw_style_box(Kit.sb(Color("6f7f9f"), 24), Rect2(C - Vector2(300, 290), Vector2(600, 580)))
	for y: float in [-262.0, 262.0]:
		c.draw_style_box(Kit.sb(Color("aab4c8"), 22), Rect2(C + Vector2(-318, y - 26), Vector2(636, 52)))
	c.draw_style_box(Kit.sb(Color("fffdf6"), 6), Rect2(C - Vector2(236, 226), Vector2(472, 452)))
	for i: int in 3:
		if i <= ink or not live:
			_art(c, C + off[i], INKS[i][1], i)
	for q: Vector2 in [Vector2(-200, -190), Vector2(200, -190), Vector2(-200, 190), Vector2(200, 190)]:
		_mark(c, C + q, Color("16224d"))
		if live:
			_mark(c, C + q + off[ink], Color(INKS[ink][1], 1.0))
	if live and off[ink].length() > 24.0:
		var a: Vector2 = C + off[ink]
		var d: Vector2 = -off[ink].normalized()
		c.draw_line(a, a + d * (off[ink].length() - 12.0), Color("16224d"), 6, true)
		var tip: Vector2 = a + d * off[ink].length()
		c.draw_colored_polygon(PackedVector2Array([tip, tip - d * 24 + d.orthogonal() * 13, tip - d * 24 - d.orthogonal() * 13]), Color("16224d"))


func _unhandled_input(e: InputEvent) -> void:
	if not live or finished or paused:
		return
	var d := e as InputEventScreenDrag
	if d != null:
		off[ink] = (off[ink] + d.relative).limit_length(170.0)
		board.queue_redraw()
		return
	var t := e as InputEventScreenTouch
	if t != null and not t.pressed and off[ink].length() < 34.0:
		var r: String = WorkJob.judge(off[ink].length(), 9.0, 22.0)
		if r == "mal":
			return
		notes.append(r)
		off[ink] = off[ink] * (0.0 if r == "perfecto" else 0.4)
		if ink < 2:
			float_text("¡Clavado!" if r == "perfecto" else "Casi", true, C - Vector2(0, 250))
			ink += 1
			_say()
		else:
			live = false
			board.queue_redraw()
			close(WorkJob.merge(notes), C - Vector2(0, 250), ["¡Impresión perfecta!", "Buena impresión", "Borrosa"])
