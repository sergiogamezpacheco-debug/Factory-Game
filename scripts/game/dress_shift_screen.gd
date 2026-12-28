class_name DressShiftScreen
extends ShopShiftScreen
## Turno en la tienda de ropa: el cliente enseña una foto unos segundos y hay que repetir su conjunto.

const SHOW: float = 3.2
const SKIN: Array[String] = ["f3c9a5", "c98a5e", "8a5a3a", "ffdcc0", "a86f47", "e8b088"]
const HAIR: Array[String] = ["4a2f22", "1f1a1a", "d9a24a", "8a3f22", "2b2430", "6b4a32"]
const ROW_Y: Dictionary = {"cabeza": 318.0, "arriba": 500.0, "abajo": 678.0, "pies": 838.0}

var job: DressJob
var phase: String = "photo"
var board: Control
var show_t: float = 0.0
var ready_b: Button
var peek_b: Button
var pad: Control


func shop() -> String:
	return "ropa"


func objective() -> String:
	return "Memoriza la foto y viste igual a cada cliente"


func served() -> Array:
	return job.served


func quality() -> float:
	return job.quality()


func total() -> int:
	return job.wants.size()


func start(menu: Array[String], n: int) -> void:
	job = DressJob.new(randi(), menu, n)


func scene() -> void:
	Kit.world(self, Color("f6d9ea"), Color("d8c4d2"), Vector3(-50, 25, 0))
	HoodArt.boutique_room(self, 5)
	cam = Kit.camera(self, Vector3(0, 5.4, 11.0), Vector3(0, 2.0, -2.0), 44.0)


func setup_ui() -> void:
	board = canvas(_draw_board)
	pad = Control.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(pad)
	for r: String in DressJob.ROWS:
		for s: int in [-1, 1]:
			var b := Kit.button("◀" if s < 0 else "▶", Color("b0479b"), 34, 92, 96)
			b.name = ("Prev_" if s < 0 else "Next_") + r
			b.pressed.connect(func() -> void:
				if phase == "dress":
					job.turn(r, s)
					Sfx.play("tap")
					board.queue_redraw())
			Kit.place(pad, b, Vector2(40 if s < 0 else 588, float(ROW_Y[r]) - 48.0))
	var row := Kit.hbox(14)
	peek_b = Kit.button("VER FOTO", Color("8d62e0"), 24, 220, 92)
	peek_b.name = "Peek"
	peek_b.pressed.connect(func() -> void:
		if phase == "dress":
			job.peeks += 1
			_photo(1.4))
	row.add_child(peek_b)
	ready_b = Kit.button("¡LISTO!", Kit.GREEN, 32, 420, 92)
	ready_b.name = "Ready"
	ready_b.pressed.connect(_deliver)
	row.add_child(ready_b)
	Kit.place(pad, row, Vector2(32, screen_h() - 214.0))
	hint(screen_h() - 100.0)
	_photo(SHOW)


func _photo(t: float) -> void:
	phase = "photo"
	show_t = t
	pad.visible = false
	hint_l.text = "Cliente %d de %d · fíjate bien en la ropa" % [job.client + 1, job.wants.size()]
	set_progress(float(job.client) / job.wants.size())
	board.queue_redraw()


func process_game(delta: float) -> void:
	if phase == "photo":
		show_t -= delta
		board.queue_redraw()
		if show_t <= 0.0:
			phase = "dress"
			pad.visible = true
			hint_l.text = "Cambia cada prenda hasta que quede como en la foto"


func _deliver() -> void:
	if phase != "dress":
		return
	phase = "wait"
	pad.visible = false
	var n: int = job.right()
	var clean: bool = job.peeks == 0
	Sfx.play("cash" if n == 4 else "tap")
	float_text("¡Idéntico!" if n == 4 else "%d de 4 prendas" % n, n >= 3, Vector2(360, 260))
	if n == 4 and clean:
		burst(Vector3(0, 2.6, 0), Color("ffd21f"), 16)
	await get_tree().create_timer(0.9).timeout
	if finished:
		return
	job.deliver()
	if job.done():
		end_game("¡Turno terminado!")
	else:
		_photo(SHOW)


func _draw_board(c: Control) -> void:
	var i: int = job.client
	if phase == "photo":
		c.draw_set_transform(Vector2(360, 610), -0.03)
		c.draw_style_box(Kit.sb(Color("ffffff"), 14, Color("d9d2e2"), 4, 0, 0), Rect2(-262, -360, 524, 780))
		c.draw_rect(Rect2(-232, -330, 464, 650), Color("ffe1f0"))
		c.draw_set_transform(Vector2.ZERO)
		figure(c, Vector2(360, 612), 0.98, job.target, i)
		var w: float = 440.0 * clampf(show_t / SHOW, 0.0, 1.0)
		c.draw_style_box(Kit.sb(Color("b0479b"), 9, Color.TRANSPARENT, 0, 0, 0), Rect2(360 - w / 2.0, 968, maxf(18.0, w), 18))
		return
	c.draw_style_box(Kit.sb(Color(1, 1, 1, 0.93), 30, Color("b0479b"), 6, 0, 0), Rect2(150, 240, 420, 690))
	figure(c, Vector2(360, 590), 0.98, job.look() if phase != "wait" or not job.done() else job.target, i)


# ---------------------------------------------------------------- dibujo del cliente
static func _poly(c: CanvasItem, o: Vector2, s: float, pts: Array, col: Color) -> void:
	var p := PackedVector2Array()
	for q: Vector2 in pts:
		p.append(o + q * s)
	c.draw_colored_polygon(p, col)
	p.append(p[0])
	c.draw_polyline(p, col.darkened(0.28), 3.0 * s, true)


static func _mirror(pts: Array) -> Array:
	var out: Array = pts.duplicate()
	for i: int in range(pts.size() - 1, -1, -1):
		var q: Vector2 = pts[i]
		if absf(q.x) > 0.01:
			out.append(Vector2(-q.x, q.y))
	return out


## Persona de frente con cuatro prendas: {cabeza, arriba, abajo, pies} = [forma, color].
static func figure(c: CanvasItem, o: Vector2, s: float, look: Dictionary, who: int) -> void:
	var skin := Color(SKIN[who % SKIN.size()])
	var hair := Color(HAIR[(who * 5 + 1) % HAIR.size()])
	var long: bool = who % 2 == 0
	var col := func(r: String) -> Color: return Color(str(look[r][1]))
	# Piernas y pies
	for x: float in [-38.0, 38.0]:
		c.draw_line(o + Vector2(x, 70) * s, o + Vector2(x, 262) * s, skin, 40.0 * s)
	_shoes(c, o, s, str(look["pies"][0]), col.call("pies"), skin)
	_low(c, o, s, str(look["abajo"][0]), col.call("abajo"))
	if long:
		_poly(c, o, s, _mirror([Vector2(0, -292), Vector2(70, -270), Vector2(84, -190), Vector2(78, -110), Vector2(0, -120)]), hair)
	# Brazos y manos
	for x: float in [-1.0, 1.0]:
		c.draw_line(o + Vector2(x * 78, -80) * s, o + Vector2(x * 108, 62) * s, skin, 32.0 * s)
		c.draw_circle(o + Vector2(x * 110, 70) * s, 19.0 * s, skin)
	c.draw_line(o + Vector2(0, -150) * s, o + Vector2(0, -96) * s, skin.darkened(0.08), 36.0 * s)
	_top(c, o, s, str(look["arriba"][0]), col.call("arriba"))
	# Cabeza
	c.draw_circle(o + Vector2(0, -205) * s, 66.0 * s, skin)
	_poly(c, o, s, _mirror([Vector2(0, -278), Vector2(48, -266), Vector2(70, -214), Vector2(44, -236), Vector2(0, -242)]), hair)
	for x: float in [-1.0, 1.0]:
		c.draw_circle(o + Vector2(x * 24, -200) * s, 7.0 * s, Color("2b2430"))
		c.draw_circle(o + Vector2(x * 40, -178) * s, 9.0 * s, Color(1.0, 0.45, 0.45, 0.35))
	c.draw_arc(o + Vector2(0, -184) * s, 18.0 * s, 0.4, PI - 0.4, 14, Color("7a2f2f"), 5.0 * s, true)
	_hat(c, o, s, str(look["cabeza"][0]), col.call("cabeza"))


static func _hat(c: CanvasItem, o: Vector2, s: float, shape: String, col: Color) -> void:
	match shape:
		"gorra":
			_poly(c, o, s, [Vector2(-66, -236), Vector2(-58, -278), Vector2(-26, -302), Vector2(26, -302), Vector2(58, -278), Vector2(66, -236)], col)
			_poly(c, o, s, [Vector2(-10, -244), Vector2(66, -244), Vector2(112, -224), Vector2(62, -222), Vector2(-6, -228)], col.darkened(0.2))
		"gorro":
			_poly(c, o, s, [Vector2(-68, -230), Vector2(-60, -286), Vector2(-24, -318), Vector2(24, -318), Vector2(60, -286), Vector2(68, -230)], col)
			_poly(c, o, s, [Vector2(-74, -252), Vector2(74, -252), Vector2(72, -222), Vector2(-72, -222)], col.lightened(0.35) if col.v < 0.9 else col.darkened(0.15))
			c.draw_circle(o + Vector2(0, -326) * s, 20.0 * s, col.lightened(0.5) if col.v < 0.9 else Color("c9d1e2"))
		"sombrero":
			_poly(c, o, s, [Vector2(-52, -244), Vector2(-44, -314), Vector2(44, -314), Vector2(52, -244)], col)
			_poly(c, o, s, [Vector2(-120, -240), Vector2(-60, -256), Vector2(60, -256), Vector2(120, -240), Vector2(60, -226), Vector2(-60, -226)], col)
			c.draw_line(o + Vector2(-50, -262) * s, o + Vector2(50, -262) * s, col.darkened(0.4), 13.0 * s)
		"lazo":
			for x: float in [-1.0, 1.0]:
				_poly(c, o, s, [Vector2(0, -276), Vector2(x * 56, -312), Vector2(x * 56, -244)], col)
			c.draw_circle(o + Vector2(0, -277) * s, 15.0 * s, col.darkened(0.2))


static func _top(c: CanvasItem, o: Vector2, s: float, shape: String, col: Color) -> void:
	var sleeve: float = 0.42 if shape in ["camiseta", "rayas"] else 0.95
	var low: float = 64.0 if shape != "abrigo" else 150.0
	for x: float in [-1.0, 1.0]:
		var a: Vector2 = o + Vector2(x * 74, -86) * s
		var b: Vector2 = o + Vector2(x * 107, 58) * s
		c.draw_line(a, a.lerp(b, sleeve), col.darkened(0.28), 54.0 * s)
		c.draw_line(a, a.lerp(b, sleeve - 0.02), col.darkened(0.08), 47.0 * s)
	_poly(c, o, s, _mirror([Vector2(0, -112), Vector2(30, -120), Vector2(84, -102), Vector2(76, 0), Vector2(78 if shape != "abrigo" else 98, low), Vector2(0, low)]), col)
	var ink: Color = col.darkened(0.3)
	match shape:
		"camiseta":
			c.draw_circle(o + Vector2(0, -28) * s, 26.0 * s, col.lightened(0.55) if col.v < 0.9 else Color("ffb400"))
		"rayas":
			for i: int in 4:
				c.draw_line(o + Vector2(-72, -70 + i * 36) * s, o + Vector2(72, -70 + i * 36) * s, Color.WHITE if col.get_luminance() < 0.8 else Color("5a648c"), 13.0 * s)
		"sudadera":
			_poly(c, o, s, _mirror([Vector2(0, -92), Vector2(52, -126), Vector2(38, -84), Vector2(0, -62)]), col.darkened(0.18))
			_poly(c, o, s, [Vector2(-46, 46), Vector2(-34, 4), Vector2(34, 4), Vector2(46, 46)], col.darkened(0.14))
			for x: float in [-12.0, 12.0]:
				c.draw_line(o + Vector2(x, -66) * s, o + Vector2(x, -30) * s, Color.WHITE if col.v < 0.95 or col.s > 0.1 else Color("8d98b8"), 5.0 * s)
		"abrigo":
			c.draw_line(o + Vector2(0, -92) * s, o + Vector2(0, low) * s, ink, 5.0 * s)
			for x: float in [-1.0, 1.0]:
				_poly(c, o, s, [Vector2(0, -78), Vector2(x * 44, -118), Vector2(x * 34, -50)], col.darkened(0.2))
			for i: int in 3:
				c.draw_circle(o + Vector2(18, -24 + i * 44) * s, 8.0 * s, Color("ffd76a"))


static func _low(c: CanvasItem, o: Vector2, s: float, shape: String, col: Color) -> void:
	var foot: float = 226.0 if shape in ["vaquero", "chandal"] else 146.0
	if shape == "falda":
		_poly(c, o, s, _mirror([Vector2(0, 40), Vector2(66, 40), Vector2(116, 168), Vector2(0, 178)]), col)
		for x: float in [-54.0, -18.0, 18.0, 54.0]:
			c.draw_line(o + Vector2(x * 0.7, 74) * s, o + Vector2(x * 1.3, 168) * s, col.darkened(0.25), 4.0 * s)
		return
	_poly(c, o, s, _mirror([Vector2(0, 40), Vector2(76, 40), Vector2(68, foot), Vector2(12, foot), Vector2(0, 104)]), col)
	if shape == "vaquero":
		for x: float in [-1.0, 1.0]:
			c.draw_line(o + Vector2(x * 40, foot - 18) * s, o + Vector2(x * 14, foot - 18) * s, col.lightened(0.45) if col.v < 0.95 or col.s > 0.1 else Color("8d98b8"), 9.0 * s)
			c.draw_arc(o + Vector2(x * 44, 74) * s, 18.0 * s, 0, PI, 10, col.darkened(0.3), 4.0 * s)
	elif shape == "chandal":
		for x: float in [-1.0, 1.0]:
			c.draw_line(o + Vector2(x * 62, 52) * s, o + Vector2(x * 56, foot - 6) * s, Color.WHITE if col.get_luminance() < 0.8 else Color("33405f"), 11.0 * s)


static func _shoes(c: CanvasItem, o: Vector2, s: float, shape: String, col: Color, skin: Color) -> void:
	for x: float in [-1.0, 1.0]:
		var foot: Array = [Vector2(x * 16, 246), Vector2(x * 58, 246), Vector2(x * 90, 272), Vector2(x * 90, 290), Vector2(x * 14, 290)]
		match shape:
			"deportivas":
				_poly(c, o, s, foot, col)
				c.draw_line(o + Vector2(x * 12, 288) * s, o + Vector2(x * 92, 288) * s, Color("eef1f8") if col.v < 0.95 or col.s > 0.1 else Color("8d98b8"), 11.0 * s)
			"botas":
				_poly(c, o, s, [Vector2(x * 12, 180), Vector2(x * 64, 180), Vector2(x * 62, 246), Vector2(x * 92, 270), Vector2(x * 92, 292), Vector2(x * 12, 292)], col)
				c.draw_line(o + Vector2(x * 10, 192) * s, o + Vector2(x * 66, 192) * s, col.darkened(0.3), 14.0 * s)
			"zapatos":
				_poly(c, o, s, [Vector2(x * 18, 262), Vector2(x * 54, 262), Vector2(x * 96, 280), Vector2(x * 96, 290), Vector2(x * 16, 290)], col)
				_poly(c, o, s, [Vector2(x * 16, 288), Vector2(x * 34, 288), Vector2(x * 34, 302), Vector2(x * 16, 302)], col.darkened(0.3))
			"sandalias":
				_poly(c, o, s, foot, skin)
				c.draw_line(o + Vector2(x * 12, 290) * s, o + Vector2(x * 94, 290) * s, col, 14.0 * s)
				c.draw_line(o + Vector2(x * 58, 252) * s, o + Vector2(x * 74, 288) * s, col, 14.0 * s)
				c.draw_line(o + Vector2(x * 18, 254) * s, o + Vector2(x * 58, 254) * s, col, 12.0 * s)
