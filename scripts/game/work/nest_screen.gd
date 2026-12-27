class_name NestScreen
extends WorkScreen
## Textil · Acabado: coloca los patrones en la tela sin dejar huecos.

const W: int = 5
const H: int = 4
const CELL: float = 104.0
const O := Vector2(100, 326)
const COLS: Array[String] = ["4aa8ff", "ff8fb3", "3fcf5e", "ffb02e", "9a6bf0"]
var parts: Array = []
## Esquina de cada pieza en la tela, o (-1, -1) si está en la bandeja.
var spot: Array[Vector2i] = []
var home: Array[Vector2] = []
var drag: int = -1
var drag_at: Vector2
var grab: Vector2
var moves: int = 0
var tray_y: float = 0.0
var board: Control


func trade() -> String:
	return "textil"


func finishing() -> bool:
	return true


func rounds_max() -> int:
	return 2


func per_piece() -> int:
	return super.per_piece() * 2


func objective() -> String:
	return "Aprovecha la tela en %d piezas" % job.rounds


func scene() -> void:
	table()
	cam = Kit.camera(self, Vector3(0, 4.7, 8.0), Vector3(0, 1.75, 0.5), 34.0)


func controls() -> void:
	board = canvas(_paint)


func begin() -> void:
	parts = WorkJob.cut_cloth(rng, W, H, 5).map(func(p: Array) -> Array: return WorkJob.normal(p))
	spot.clear()
	home.clear()
	moves = 0
	drag = -1
	tray_y = O.y + H * CELL + 34.0
	for i: int in parts.size():
		spot.append(Vector2i(-1, -1))
		home.append(Vector2(40 + (i % 3) * 216, tray_y + 18 + (i / 3) * 168))
	hint_l.text = "Arrastra las piezas a la tela hasta llenarla"
	live = true
	board.queue_redraw()


## En la bandeja se ven más pequeñas.
func _size(i: int) -> float:
	return CELL if i == drag or spot[i].x >= 0 else 44.0


func _pos(i: int) -> Vector2:
	if i == drag:
		return drag_at - grab
	return O + Vector2(spot[i]) * CELL if spot[i].x >= 0 else home[i]


func _piece(c: Control, i: int) -> void:
	var s: float = _size(i)
	var at: Vector2 = _pos(i)
	var col := Color(COLS[i])
	for q: Vector2i in parts[i]:
		c.draw_rect(Rect2(at + Vector2(q) * s, Vector2(s + 0.5, s + 0.5)), col)
	for q: Vector2i in parts[i]:
		var r := Rect2(at + Vector2(q) * s, Vector2(s, s))
		for e: Array in [[Vector2i.UP, r.position, r.position + Vector2(s, 0)], [Vector2i.DOWN, r.position + Vector2(0, s), r.end], [Vector2i.LEFT, r.position, r.position + Vector2(0, s)], [Vector2i.RIGHT, r.position + Vector2(s, 0), r.end]]:
			if not (parts[i] as Array).has(q + (e[0] as Vector2i)):
				c.draw_line(e[1], e[2], Color.WHITE, 6 if s > 60.0 else 3)
		c.draw_circle(r.get_center(), s * 0.07, Color(1, 1, 1, 0.45))


func _paint(c: Control) -> void:
	if parts.is_empty():
		return
	c.draw_style_box(Kit.sb(Color("c25b86"), 22), Rect2(O - Vector2(18, 18), Vector2(W, H) * CELL + Vector2(36, 36)))
	c.draw_rect(Rect2(O, Vector2(W, H) * CELL), Color("ffe9b8"))
	for x: int in W + 1:
		c.draw_dashed_line(O + Vector2(x * CELL, 0), O + Vector2(x * CELL, H * CELL), Color("d9b46a"), 2, 9)
	for y: int in H + 1:
		c.draw_dashed_line(O + Vector2(0, y * CELL), O + Vector2(W * CELL, y * CELL), Color("d9b46a"), 2, 9)
	c.draw_style_box(Kit.sb(Color(1, 1, 1, 0.95), 24), Rect2(18, tray_y, 684, 350))
	for i: int in parts.size():
		if i != drag:
			_piece(c, i)
	if drag >= 0:
		var g: Vector2i = _cell()
		if fits(drag, g):
			for q: Vector2i in parts[drag]:
				c.draw_rect(Rect2(O + Vector2(g + q) * CELL + Vector2(4, 4), Vector2(CELL - 8, CELL - 8)), Color(0.2, 0.8, 0.35, 0.45))
		_piece(c, drag)


func _cell() -> Vector2i:
	return Vector2i(((drag_at - grab - O) / CELL).round())


func fits(i: int, at: Vector2i) -> bool:
	for q: Vector2i in parts[i]:
		var p: Vector2i = at + q
		if p.x < 0 or p.y < 0 or p.x >= W or p.y >= H:
			return false
		for k: int in parts.size():
			if k != i and spot[k].x >= 0 and (parts[k] as Array).has(p - spot[k]):
				return false
	return true


func _unhandled_input(e: InputEvent) -> void:
	if not live or finished or paused:
		return
	var t := e as InputEventScreenTouch
	if t != null:
		if t.pressed:
			var best: float = 70.0
			for i: int in parts.size():
				for q: Vector2i in parts[i]:
					var s: float = _size(i)
					var d: float = (_pos(i) + (Vector2(q) + Vector2(0.5, 0.5)) * s).distance_to(t.position)
					if d < best and d < maxf(48.0, s * 0.62):
						best = d
						drag = i
						grab = (Vector2(q) + Vector2(0.5, 0.5)) * CELL
			drag_at = t.position
			if drag >= 0:
				spot[drag] = Vector2i(-1, -1)
				Sfx.play("tap")
		elif drag >= 0:
			var g: Vector2i = _cell()
			var i: int = drag
			var ok: bool = fits(i, g)
			drag = -1
			moves += 1
			if ok:
				spot[i] = g
				Sfx.play("plop")
				Sfx.vibrate(15)
				if spot.all(func(s: Vector2i) -> bool: return s.x >= 0):
					close("perfecto" if moves <= parts.size() + 4 else "bien", Vector2(360, 460), ["¡Sin retales!", "Tela aprovechada", ""])
		board.queue_redraw()
		return
	var d := e as InputEventScreenDrag
	if d != null and drag >= 0:
		drag_at = d.position
		board.queue_redraw()
