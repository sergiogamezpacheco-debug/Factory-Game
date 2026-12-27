class_name WireScreen
extends WorkScreen
## Electrónica · Producción: une cada pareja de color arrastrando el dedo, sin que los cables se crucen.

const N: int = 6
const CELL: float = 96.0
const O := Vector2(72, 350)
const COLS: Array[String] = ["ffd21f", "ff5f5f", "4ac8ff", "d08bff", "ff9f1c"]
var ends: Array = []
var wires: Array = []
var drag: int = -1
var breaks: int = 0
var board: Control


func trade() -> String:
	return "electronica"


func objective() -> String:
	return "Conecta %d placas sin cruzar cables" % job.rounds


func scene() -> void:
	table()
	cam = Kit.camera(self, Vector3(0, 4.7, 8.0), Vector3(0, 1.75, 0.5), 34.0)


func controls() -> void:
	board = canvas(_paint)


func begin() -> void:
	var paths: Array = WorkJob.circuit(rng, N, clampi(3 + job.round_i, 3, 5))
	ends.clear()
	wires.clear()
	for p: Array in paths:
		ends.append([p[0], p[-1]])
		wires.append([])
	drag = -1
	breaks = 0
	hint_l.text = "Arrastra de un punto a su pareja. Los cables no se cruzan"
	live = true
	board.queue_redraw()


func at(c: Vector2i) -> Vector2:
	return O + (Vector2(c) + Vector2(0.5, 0.5)) * CELL


func linked(i: int) -> bool:
	return (wires[i] as Array).size() > 1 and (ends[i] as Array).has(wires[i][0]) and (ends[i] as Array).has(wires[i][-1])


func _paint(c: Control) -> void:
	c.draw_style_box(Kit.sb(Color("17573a"), 26), Rect2(O - Vector2(22, 22), Vector2.ONE * (N * CELL + 44)))
	c.draw_style_box(Kit.sb(Color("2a8f58"), 18), Rect2(O - Vector2(8, 8), Vector2.ONE * (N * CELL + 16)))
	for x: int in N:
		for y: int in N:
			c.draw_circle(at(Vector2i(x, y)), 8, Color("1c6b40"))
	for i: int in wires.size():
		var w: Array = wires[i]
		var col := Color(COLS[i])
		for k: int in w.size() - 1:
			c.draw_line(at(w[k]), at(w[k + 1]), col.darkened(0.25), 32)
			c.draw_line(at(w[k]), at(w[k + 1]), col, 24)
		for q: Vector2i in w:
			c.draw_circle(at(q), 12, col)
	for i: int in ends.size():
		for q: Vector2i in ends[i]:
			c.draw_circle(at(q), 35, Color.WHITE)
			c.draw_circle(at(q), 28, Color(COLS[i]))
			# También se distinguen sin mirar el color
			c.draw_string(Kit.font(), at(q) + Vector2(-20, 11), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 40, 30, Color("16224d"))


func _cell(p: Vector2) -> Vector2i:
	return Vector2i(((p - O) / CELL).floor())


func _unhandled_input(e: InputEvent) -> void:
	if not live or finished or paused:
		return
	var t := e as InputEventScreenTouch
	if t != null:
		if t.pressed:
			var c: Vector2i = _cell(t.position)
			drag = -1
			for i: int in ends.size():
				if (ends[i] as Array).has(c):
					drag = i
					wires[i] = [c]
				elif (wires[i] as Array).has(c) and not linked(i):
					drag = i
					wires[i] = (wires[i] as Array).slice(0, (wires[i] as Array).find(c) + 1)
			if drag >= 0:
				Sfx.play("tap")
		else:
			drag = -1
		board.queue_redraw()
		return
	var d := e as InputEventScreenDrag
	if d != null and drag >= 0:
		# Pasa por todas las casillas del gesto, aunque el dedo vaya rápido
		for k: int in range(1, 9):
			_to(_cell(d.position - d.relative * (1.0 - k / 8.0)))
			if drag < 0:
				break
		board.queue_redraw()


func _to(c: Vector2i) -> void:
	var w: Array = wires[drag]
	var last: Vector2i = w[-1]
	if c == last or c.x < 0 or c.y < 0 or c.x >= N or c.y >= N:
		return
	if w.size() > 1 and w[-2] == c:
		w.pop_back()
		return
	if absi(c.x - last.x) + absi(c.y - last.y) != 1 or w.has(c):
		return
	for i: int in ends.size():
		if i != drag and (ends[i] as Array).has(c):
			return
	for i: int in wires.size():
		if i != drag and (wires[i] as Array).has(c):
			wires[i] = []
			breaks += 1
			float_text("¡Cable cortado!", false, at(c))
	w.append(c)
	Sfx.play("tick")
	if (ends[drag] as Array).has(c):
		drag = -1
		if range(wires.size()).all(func(i: int) -> bool: return linked(i)):
			close("perfecto" if breaks == 0 else "bien", Vector2(360, 560), ["¡Circuito perfecto!", "¡Funciona!", ""])
		else:
			float_text("¡Conectado!", true, at(c))
