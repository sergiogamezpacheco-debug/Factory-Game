class_name BoardScreen
extends WorkScreen
## Alta tecnología · Acabado: una placa con el hueco transparente de cada pieza. Arrastra cada una a su sitio;
## tócala en la bandeja para girarla.

const O := Vector2(360, 604)
const TRAY: int = 4
## Piezas de cada aparato: [forma, x, y, giro en cuartos, escala]. Las formas están en `_shape`.
const PLANS: Dictionary = {
	"dron": [["brazo", -118, -118, 0, 1.0], ["brazo", 118, -118, 1, 1.0], ["brazo", 118, 118, 2, 1.0], ["brazo", -118, 118, 3, 1.0], ["cuerpo", 0, 0, 0, 1.0], ["helice", -196, -196, 0, 1.0], ["helice", 196, -196, 0, 1.0], ["helice", 196, 196, 0, 1.0], ["helice", -196, 196, 0, 1.0], ["camara", 0, 118, 0, 1.0]],
	"movil": [["marco", 0, 0, 0, 1.0], ["bateria", 0, 66, 0, 1.0], ["chip", -44, -86, 0, 1.0], ["camara", 56, -148, 0, 0.8], ["altavoz", 0, 186, 0, 1.0]],
	"aspirador": [["disco", 0, 0, 0, 1.0], ["bateria", 0, 84, 1, 0.8], ["rueda", -176, 0, 0, 1.0], ["rueda", 176, 0, 0, 1.0], ["cepillo", 0, -176, 0, 1.0], ["chip", 0, -44, 0, 1.0]],
	"solar": [["celda", -124, -112, 0, 1.0], ["celda", 124, -112, 0, 1.0], ["celda", -124, 112, 0, 1.0], ["celda", 124, 112, 0, 1.0], ["bateria", 0, 0, 0, 0.8], ["cable", 0, 222, 0, 1.0]],
	"reloj": [["correa", 0, -188, 0, 1.0], ["correa", 0, 188, 2, 1.0], ["disco", 0, 0, 0, 0.72], ["bateria", 0, 40, 1, 0.7], ["chip", 0, -58, 0, 0.8]],
	"gafas": [["visor", 0, 0, 0, 1.0], ["lente", -92, 0, 0, 1.0], ["lente", 92, 0, 0, 1.0], ["correa", -236, 0, 3, 0.7], ["correa", 236, 0, 1, 0.7], ["chip", 0, -128, 0, 0.8]],
	"patinete": [["tabla", 0, 40, 0, 1.0], ["rueda", -196, 128, 0, 1.0], ["rueda", 196, 128, 0, 1.0], ["bateria", 0, 40, 1, 0.8], ["mastil", 176, -96, 0, 1.0], ["cable", 176, -226, 0, 0.7]],
	"robot": [["torso", 0, 10, 0, 1.0], ["cabeza", 0, -166, 0, 1.0], ["pata", -56, 180, 0, 1.0], ["pata", 56, 180, 0, 1.0], ["mano", -154, 10, 0, 1.0], ["mano", 154, 10, 2, 1.0], ["bateria", 0, 40, 0, 0.7]],
}
## Las que son iguales giradas no se dan giradas.
const ROUND: Array[String] = ["helice", "camara", "disco", "rueda", "lente", "cuerpo", "chip", "celda"]
var pieces: Array[Dictionary] = []
var queue: Array[int] = []
var drag: int = -1
var drag_at: Vector2
var start_at: Vector2
var faults: int = 0
var board: Control
var tray_y: float = 0.0
var spin: float = 0.0


func trade() -> String:
	return "tecnologia"


func finishing() -> bool:
	return true


func rounds_max() -> int:
	return 3


func per_piece() -> int:
	return super.per_piece() + 1


func objective() -> String:
	return "Completa la placa de %d aparatos" % job.rounds


func setup_world() -> void:
	super.setup_world()
	# En práctica se empieza por el dron
	if not from_factory and plan.size() > 1:
		plan[0][0] = 1
		plan[1][0] = 0


func scene() -> void:
	table()
	cam = Kit.camera(self, Vector3(0, 4.7, 8.0), Vector3(0, 1.75, 0.5), 34.0)


func controls() -> void:
	board = canvas(_paint)


func begin() -> void:
	pieces.clear()
	queue.clear()
	faults = 0
	drag = -1
	spin = 0.0
	tray_y = O.y + 322.0
	for e: Array in PLANS[str(product(kind())["id"])]:
		var turn: int = int(e[3])
		if not ROUND.has(str(e[0])):
			turn = (turn + [0, 0, 1, 2, 3][rng.randi_range(0, 4)]) % 4
		pieces.append({"shape": e[0], "at": O + Vector2(e[1], e[2]), "want": int(e[3]), "turn": turn, "s": float(e[4]), "in": false})
		queue.append(pieces.size() - 1)
	# La base sale primero; el resto, mezcladas
	for i: int in range(queue.size() - 1, 1, -1):
		var j: int = rng.randi_range(1, i)
		var t: int = queue[i]
		queue[i] = queue[j]
		queue[j] = t
	hint_l.text = "Arrastra cada pieza a su hueco. Tócala para girarla"
	live = true


func slot(i: int) -> Vector2:
	return Vector2(108 + i * 168, tray_y + 104)


## Contornos de cada pieza: [[polígono, color, tono], …], mirando hacia arriba.
func _shape(id: String) -> Array:
	var c: Color = pcol()
	match id:
		"cuerpo":
			return [[_r(0, 0, 116, 150, 30), Color("eef2f8")], [_r(0, -14, 64, 78, 14), c]]
		"brazo":
			return [[PackedVector2Array([Vector2(-104, -84), Vector2(-84, -104), Vector2(78, 58), Vector2(58, 78)]), Color("5d6a8c")], [Shapes.oval(Vector2(-78, -78), Vector2(32, 32)), Color("3b4468")]]
		"helice":
			return [[Shapes.oval(Vector2.ZERO, Vector2(74, 74), 28), Color(c, 0.55)], [_r(0, 0, 136, 22, 11), c], [_r(0, 0, 22, 136, 11), c], [Shapes.oval(Vector2.ZERO, Vector2(16, 16)), Color("3b4468")]]
		"camara":
			return [[_r(0, 0, 72, 60, 16), Color("3b4468")], [Shapes.oval(Vector2.ZERO, Vector2(22, 22)), Color("7fd0ff")], [Shapes.oval(Vector2(-7, -7), Vector2(7, 7)), Color.WHITE]]
		"marco":
			return [[_r(0, 0, 250, 460, 40), Color("1d2b5e")], [_r(0, 0, 214, 412, 24), Color("44558f")]]
		"bateria":
			return [[_r(0, 8, 104, 156, 14), Color("ff9f1c")], [_r(0, -78, 42, 20, 6), Color("8d98b8")], [_r(0, 24, 60, 14, 5), Color.WHITE], [_r(0, -26, 60, 14, 5), Color.WHITE], [_r(0, -26, 14, 60, 5), Color.WHITE]]
		"chip":
			return [[_r(0, 0, 90, 90, 10), Color("ffd21f")], [_r(0, 0, 70, 70, 8), Color("16224d")], [_r(0, 0, 34, 34, 5), Color("4ac8ff")]]
		"altavoz":
			return [[_r(0, 0, 150, 40, 18), Color("8d98b8")], [_r(-40, 0, 14, 14, 7), Color("3b4468")], [_r(0, 0, 14, 14, 7), Color("3b4468")], [_r(40, 0, 14, 14, 7), Color("3b4468")]]
		"disco":
			return [[Shapes.oval(Vector2.ZERO, Vector2(216, 216), 48), Color("eef2f8")], [Shapes.oval(Vector2.ZERO, Vector2(186, 186), 48), Color("d5deec")]]
		"rueda":
			return [[_r(0, 0, 54, 118, 18), Color("2b3352")], [_r(0, 0, 22, 62, 9), Color("8d98b8")]]
		"cepillo":
			return [[_r(0, 0, 184, 46, 14), Color("3fae6a")], [_r(0, -26, 168, 16, 6), Color("ffd21f")]]
		"celda":
			return [[_r(0, 0, 228, 204, 12), Color("8d98b8")], [_r(-54, -48, 98, 88, 5), Color("2447a8")], [_r(54, -48, 98, 88, 5), Color("5d86e8")], [_r(-54, 48, 98, 88, 5), Color("5d86e8")], [_r(54, 48, 98, 88, 5), Color("2447a8")]]
		"cable":
			return [[_r(0, 0, 190, 26, 13), Color("ffd21f")], [_r(-94, 0, 32, 44, 8), Color("3b4468")], [_r(94, 0, 32, 44, 8), Color("ef3b4a")]]
		"correa":
			return [[PackedVector2Array([Vector2(-64, 78), Vector2(-44, -70), Vector2(-26, -86), Vector2(26, -86), Vector2(44, -70), Vector2(64, 78)]), c], [_r(0, -40, 14, 14, 7), Color.WHITE], [_r(0, -4, 14, 14, 7), Color.WHITE]]
		"visor":
			return [[_r(0, 0, 400, 210, 66), c], [_r(0, 0, 350, 160, 48), Color("16224d")]]
		"lente":
			return [[Shapes.oval(Vector2.ZERO, Vector2(66, 66), 30), Color("8d98b8")], [Shapes.oval(Vector2.ZERO, Vector2(50, 50), 30), Color("7fd0ff")]]
		"tabla":
			return [[_r(0, 0, 340, 84, 30), c], [_r(0, 0, 280, 44, 16), Color("16224d")]]
		"mastil":
			return [[_r(0, 0, 34, 230, 12), Color("5d6a8c")], [_r(0, -106, 130, 30, 14), Color("3b4468")]]
		"torso":
			return [[_r(0, 0, 210, 230, 36), c], [_r(0, -64, 120, 36, 12), Color.WHITE]]
		"cabeza":
			return [[_r(0, 0, 160, 116, 34), Color("eef2f8")], [_r(0, 6, 120, 52, 16), Color("16224d")], [_r(-30, 6, 18, 22, 8), Color("7ff0ff")], [_r(30, 6, 18, 22, 8), Color("7ff0ff")], [_r(0, -68, 12, 24, 4), Color("8d98b8")]]
		"pata":
			return [[_r(0, -8, 62, 104, 16), Color("5d6a8c")], [_r(0, 48, 88, 34, 14), Color("3b4468")]]
		_:
			return [[_r(0, 0, 54, 150, 24), Color("8d98b8")], [_r(12, 66, 62, 50, 20), Color("3b4468")]]


static func _r(x: float, y: float, w: float, h: float, r: float) -> PackedVector2Array:
	return Shapes.box(Vector2(x, y), Vector2(w, h), minf(r, minf(w, h) * 0.46))


func _draw_piece(c: Control, id: String, at: Vector2, turn: float, s: float, ghost: bool = false) -> void:
	var xf := Transform2D(turn * PI / 2.0 + spin_of(at), Vector2(s, s), 0.0, at)
	for i: int in _shape(id).size():
		var e: Array = _shape(id)[i]
		var p: PackedVector2Array = xf * (e[0] as PackedVector2Array)
		if ghost:
			if i > 0 and id != "brazo":
				continue
			c.draw_colored_polygon(p, Color(1, 1, 1, 0.2))
			p.append(p[0])
			c.draw_polyline(p, Color(1, 1, 1, 0.85), 4, true)
			continue
		c.draw_colored_polygon(p, e[1])
		if i == 0:
			p.append(p[0])
			c.draw_polyline(p, Color("16224d"), 3.5, true)


## Al terminar, las hélices giran.
func spin_of(at: Vector2) -> float:
	return spin if spin > 0.0 and pieces.any(func(p: Dictionary) -> bool: return str(p["shape"]) == "helice" and (p["at"] as Vector2).is_equal_approx(at)) else 0.0


func _tray_scale(i: int) -> float:
	var big: Rect2 = Rect2(Vector2.ZERO, Vector2.ZERO)
	for e: Array in _shape(str(pieces[i]["shape"])):
		for v: Vector2 in e[0]:
			big = big.expand(v)
	return minf(float(pieces[i]["s"]), 138.0 / maxf(big.size.x, big.size.y))


func _paint(c: Control) -> void:
	if pieces.is_empty():
		return
	c.draw_style_box(Kit.sb(Color("1f4fa3"), 30), Rect2(O - Vector2(316, 296), Vector2(632, 592)))
	c.draw_style_box(Kit.sb(Color("2f74d8"), 24), Rect2(O - Vector2(302, 282), Vector2(604, 564)))
	for i: int in 13:
		c.draw_line(O + Vector2(-302 + i * 50, -282), O + Vector2(-302 + i * 50, 282), Color(1, 1, 1, 0.07), 2)
		if i < 12:
			c.draw_line(O + Vector2(-302, -282 + i * 50), O + Vector2(302, -282 + i * 50), Color(1, 1, 1, 0.07), 2)
	for p: Dictionary in pieces:
		if bool(p["in"]):
			_draw_piece(c, str(p["shape"]), p["at"], int(p["want"]), float(p["s"]))
	for p: Dictionary in pieces:
		if not bool(p["in"]):
			_draw_piece(c, str(p["shape"]), p["at"], int(p["want"]), float(p["s"]), true)
	c.draw_style_box(Kit.sb(Color(1, 1, 1, 0.96), 24), Rect2(18, tray_y, 684, 208))
	for i: int in mini(TRAY, queue.size()):
		c.draw_style_box(Kit.sb(Color("e6edf8"), 18), Rect2(slot(i) - Vector2(78, 90), Vector2(156, 180)))
		if queue[i] != drag:
			_draw_piece(c, str(pieces[queue[i]]["shape"]), slot(i), int(pieces[queue[i]]["turn"]), _tray_scale(queue[i]))
	if drag >= 0:
		_draw_piece(c, str(pieces[drag]["shape"]), drag_at, int(pieces[drag]["turn"]), float(pieces[drag]["s"]))


## Hueco libre que admite la pieza cerca de ese punto: {i, turned} o {}.
func hole(i: int, at: Vector2) -> Dictionary:
	for k: int in pieces.size():
		var p: Dictionary = pieces[k]
		if bool(p["in"]) or str(p["shape"]) != str(pieces[i]["shape"]) or (p["at"] as Vector2).distance_to(at) > 74.0:
			continue
		return {"i": k, "turned": ROUND.has(str(p["shape"])) or int(p["want"]) == int(pieces[i]["turn"])}
	return {}


func _unhandled_input(e: InputEvent) -> void:
	if not live or finished or paused:
		return
	var t := e as InputEventScreenTouch
	if t != null:
		if t.pressed:
			for i: int in mini(TRAY, queue.size()):
				if Rect2(slot(i) - Vector2(80, 92), Vector2(160, 184)).has_point(t.position):
					drag = queue[i]
					start_at = t.position
					drag_at = t.position
					Sfx.play("tap")
		elif drag >= 0:
			_drop()
		return
	var d := e as InputEventScreenDrag
	if d != null and drag >= 0:
		drag_at = d.position + Vector2(0, -46)


func _drop() -> void:
	var i: int = drag
	drag = -1
	if start_at.distance_to(drag_at) < 60.0 and drag_at.y > tray_y:
		pieces[i]["turn"] = (int(pieces[i]["turn"]) + 1) % 4
		Sfx.play("rotate")
		return
	var h: Dictionary = hole(i, drag_at)
	if h.is_empty():
		if Rect2(O - Vector2(310, 290), Vector2(620, 580)).has_point(drag_at):
			faults += 1
			float_text("Ahí no va", false, drag_at)
		return
	if not bool(h["turned"]):
		float_text("Gírala antes", false, drag_at)
		return
	# Encaja: si el hueco era de otra pieza igual, se cambian
	var k: int = int(h["i"])
	if k != i:
		var turn: int = int(pieces[i]["turn"])
		pieces[i]["turn"] = pieces[k]["turn"]
		pieces[k]["turn"] = turn
		queue[queue.find(i)] = -1
		queue[queue.find(k)] = i
		queue.erase(-1)
	else:
		queue.erase(i)
	pieces[k]["in"] = true
	Sfx.play("ratchet")
	Sfx.vibrate(20)
	if queue.is_empty():
		spin = 0.01
		confetti(O)
		close("perfecto" if faults == 0 else ("bien" if faults <= 4 else "mal"), O - Vector2(0, 230), ["¡Listo para volar!" if str(product(kind())["id"]) == "dron" else "¡Montado perfecto!", "¡Montado!", "Piezas dañadas"])


func process_game(delta: float) -> void:
	if spin > 0.0:
		spin += delta * 16.0
	board.queue_redraw()
