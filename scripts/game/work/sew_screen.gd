class_name SewScreen
extends WorkScreen
## Textil · Producción: la tela avanza sola; muévela con el dedo a los lados para que la aguja siga la línea.

const C := Vector2(360, 650)
const LEN: float = 8.5
const AMP: float = 150.0
const STEP: float = 78.0
var t: float = 0.0
var x: float = 0.0
var seam_id: int = 0
var inside: float = 0.0
var stitches: Array[Vector2] = []
var board: Control
var going: bool = false


func trade() -> String:
	return "textil"


func rounds_max() -> int:
	return 3


func per_piece() -> int:
	return super.per_piece() + 2


func objective() -> String:
	return "Cose %d prendas siguiendo la línea" % job.rounds


func scene() -> void:
	table()
	cam = Kit.camera(self, Vector3(0, 4.7, 8.0), Vector3(0, 1.75, 0.5), 34.0)


func controls() -> void:
	board = canvas(_paint)


func begin() -> void:
	seam_id = rng.randi_range(0, 6)
	t = 0.0
	x = 0.0
	inside = 0.0
	stitches.clear()
	going = false
	hint_l.text = "Pon el dedo en la tela para empezar a coser"
	live = true


func seam_x(at: float) -> float:
	return WorkJob.seam(at, seam_id) * AMP


func error() -> float:
	return absf(seam_x(t) + x)


func _paint(c: Control) -> void:
	var col: Color = pcol()
	c.draw_style_box(Kit.sb(Color("f7e6ee"), 24), Rect2(C - Vector2(330, 300), Vector2(660, 620)))
	c.draw_style_box(Kit.sb(col, 16), Rect2(C + Vector2(-250 + x, -290), Vector2(500, 600)))
	for i: int in 12:
		var yy: float = fposmod(i * 50.0 + t * STEP, 600.0) - 290.0
		c.draw_line(C + Vector2(-236 + x, yy), C + Vector2(236 + x, yy), Color(1, 1, 1, 0.12), 3)
	# Línea por coser (arriba) y costura hecha (abajo)
	var prev := Vector2.INF
	for i: int in 40:
		var at: float = t + i * 0.1
		if at > LEN:
			break
		var p: Vector2 = C + Vector2(seam_x(at) + x, -(at - t) * STEP)
		if prev != Vector2.INF and i % 2 == 0:
			c.draw_line(prev, p, Color.WHITE, 9, true)
		prev = p
	for s: Vector2 in stitches:
		var q: Vector2 = C + Vector2(s.x + x, (t - s.y) * STEP)
		if q.y < C.y + 300:
			c.draw_line(q, q + Vector2(0, 13), Color("ffe14a") if col.b > 0.3 else Color.WHITE, 8)
	# Brazo de la máquina y aguja
	c.draw_style_box(Kit.sb(Color("fff8ec"), 26, Color("d9c7ce"), 4), Rect2(C + Vector2(-46, -268), Vector2(390, 118)))
	c.draw_style_box(Kit.sb(Color("fff8ec"), 22, Color("d9c7ce"), 4), Rect2(C + Vector2(-46, -190), Vector2(92, 104)))
	c.draw_circle(C + Vector2(210, -210), 30, Color("e0528f"))
	c.draw_circle(C + Vector2(210, -210), 13, Color.WHITE)
	var jump: float = absf(sin(t * 24.0)) * 26.0 if going else 20.0
	c.draw_line(C + Vector2(0, -90), C + Vector2(0, -jump), Color("8a94a8"), 7)
	c.draw_style_box(Kit.sb(Color("8a94a8"), 6), Rect2(C + Vector2(-30, 2), Vector2(18, 44)))
	c.draw_style_box(Kit.sb(Color("8a94a8"), 6), Rect2(C + Vector2(12, 2), Vector2(18, 44)))
	c.draw_arc(C, 24, 0, TAU, 30, Color("4fd06a") if error() < 26.0 else Color("ef3b4a"), 6, true)


func _unhandled_input(e: InputEvent) -> void:
	if not live or finished or paused:
		return
	var tc := e as InputEventScreenTouch
	if tc != null:
		going = tc.pressed
		Sfx.loop(going, "belt")
		if going:
			hint_l.text = "Mueve la tela a los lados: la aguja, sobre la línea"
		return
	var d := e as InputEventScreenDrag
	if d != null and going:
		x = clampf(x + d.relative.x, -200.0, 200.0)


func process_game(delta: float) -> void:
	if live and going:
		t += delta
		if error() < 26.0:
			inside += delta
		if stitches.is_empty() or t - stitches[-1].y > 0.24:
			stitches.append(Vector2(-x, t))
		if t >= LEN:
			going = false
			var q: float = inside / LEN
			close("perfecto" if q >= 0.86 else ("bien" if q >= 0.6 else "mal"), C - Vector2(0, 120), ["¡Costura perfecta!", "Bien cosida", "Muy torcida"])
	board.queue_redraw()
