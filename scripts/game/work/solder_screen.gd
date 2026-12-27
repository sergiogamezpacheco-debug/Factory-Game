class_name SolderScreen
extends WorkScreen
## Electrónica · Acabado: mantén el soldador en cada punto y suelta con el anillo en verde.

const LO: float = 0.62
const HI: float = 0.86
const POINTS: int = 4
const C := Vector2(360, 660)
var spots: Array[Vector2] = []
var notes: Array = []
var state: Array[String] = []
var on: int = -1
var v: float = 0.0
var speed: float = 0.8
var board: Control
var smoke: Array[Vector3] = []


func trade() -> String:
	return "electronica"


func finishing() -> bool:
	return true


func objective() -> String:
	return "Suelda los puntos de %d piezas" % job.rounds


func scene() -> void:
	table()
	cam = Kit.camera(self, Vector3(0, 4.7, 8.0), Vector3(0, 1.75, 0.5), 34.0)


func controls() -> void:
	board = canvas(_paint)


func begin() -> void:
	notes.clear()
	state.clear()
	spots.clear()
	var base: Array[Vector2] = [Vector2(-190, -150), Vector2(180, -170), Vector2(-170, 160), Vector2(200, 130)]
	for b: Vector2 in base:
		spots.append(C + b + Vector2(rng.randf_range(-30, 30), rng.randf_range(-30, 30)))
		state.append("")
	speed = rng.randf_range(0.62, 0.95)
	on = -1
	hint_l.text = "Mantén en un punto y suelta con el anillo en verde"
	live = true
	board.queue_redraw()


func _paint(c: Control) -> void:
	c.draw_style_box(Kit.sb(Color("17573a"), 28), Rect2(C - Vector2(310, 290), Vector2(620, 580)))
	c.draw_style_box(Kit.sb(Color("2a8f58"), 22), Rect2(C - Vector2(298, 278), Vector2(596, 556)))
	# Pistas hasta el chip del centro
	for i: int in spots.size():
		var p: Vector2 = spots[i]
		var q := Vector2(C.x + signf(p.x - C.x) * 84.0, C.y + signf(p.y - C.y) * 46.0)
		c.draw_polyline(PackedVector2Array([p, Vector2(p.x, q.y), q]), Color("7fd08a") if state[i] in ["perfecto", "bien"] else Color("1c6b40"), 11, true)
	c.draw_style_box(Kit.sb(Color("1d2b5e"), 12, Color("0f1a40"), 4), Rect2(C - Vector2(88, 88), Vector2(176, 176)))
	c.draw_style_box(Kit.sb(pcol(), 8), Rect2(C - Vector2(46, 46), Vector2(92, 92)))
	for k: int in 6:
		for s: float in [-1.0, 1.0]:
			c.draw_rect(Rect2(C.x + s * 100.0 - 12, C.y - 74 + k * 26, 24, 12), Color("ffd21f"))
	for i: int in spots.size():
		var p: Vector2 = spots[i]
		c.draw_circle(p, 34, Color("c9d1e2"))
		c.draw_circle(p, 24, {"": Color("8a5a2b"), "perfecto": Color("eef3fa"), "bien": Color("cfd8e6"), "mal": Color("3a2a22")}[state[i]])
		if state[i] == "perfecto":
			c.draw_circle(p - Vector2(7, 8), 7, Color.WHITE)
		if state[i] == "" and i != on:
			c.draw_arc(p, 46, 0, TAU, 36, Color(1, 1, 1, 0.65), 5, true)
	if on >= 0:
		var p: Vector2 = spots[on]
		c.draw_arc(p, 74, 0, TAU, 48, Color("1b2a55"), 22, true)
		c.draw_arc(p, 74, -PI / 2.0 + TAU * LO, -PI / 2.0 + TAU * HI, 24, Color("4fd06a"), 22, true)
		c.draw_arc(p, 74, -PI / 2.0, -PI / 2.0 + TAU * clampf(v, 0.001, 1.0), 48, Color("ffe27a") if v < LO else (Color.WHITE if v <= HI else Color("ef3b4a")), 11, true)
		c.draw_circle(p, 24.0 * minf(1.0, v + 0.3), Color("ffd86a"))
		# Soldador
		var a := Vector2(0.72, -0.7)
		c.draw_line(p, p + a * 70, Color("ffb020"), 8, true)
		c.draw_line(p + a * 66, p + a * 150, Color("c9d1e2"), 18, true)
		c.draw_line(p + a * 145, p + a * 280, Color("2f74d8"), 38, true)
	for s: Vector3 in smoke:
		c.draw_circle(Vector2(s.x, s.y), 10 + (1.0 - s.z) * 22, Color(1, 1, 1, s.z * 0.4))


func _unhandled_input(e: InputEvent) -> void:
	var t := e as InputEventScreenTouch
	if t == null or finished or paused:
		return
	if t.pressed and live and on < 0:
		for i: int in spots.size():
			if state[i] == "" and spots[i].distance_to(t.position) < 72.0:
				on = i
				v = 0.0
				Sfx.loop(true, "bubble")
	elif not t.pressed and on >= 0:
		_end()


func _end() -> void:
	Sfx.loop(false)
	var i: int = on
	on = -1
	if v < 0.2:
		board.queue_redraw()
		return
	var r: String = "perfecto" if v >= LO and v <= HI else ("bien" if v >= LO - 0.16 and v <= HI + 0.08 else "mal")
	state[i] = r
	notes.append(r)
	board.queue_redraw()
	if notes.size() >= POINTS:
		close(WorkJob.merge(notes), C - Vector2(0, 210), ["¡Soldadura perfecta!", "Bien soldada", "No hace contacto"])
	else:
		float_text({"perfecto": "¡Perfecto!", "bien": "Vale", "mal": "¡Quemado!" if v > HI else "Falta calor"}[r], r != "mal", spots[i] - Vector2(0, 90))


func process_game(delta: float) -> void:
	for k: int in range(smoke.size() - 1, -1, -1):
		smoke[k] += Vector3(sin(time_left * 5.0 + k) * 20.0 * delta, -90.0 * delta, -delta * 1.1)
		if smoke[k].z <= 0.0:
			smoke.remove_at(k)
	if on >= 0 and live:
		v += delta * speed
		if smoke.size() < 14 and randf() < delta * 14.0:
			smoke.append(Vector3(spots[on].x, spots[on].y - 14, 1.0))
		if v >= 1.02:
			_end()
	board.queue_redraw()
