class_name FinishScreen
extends MinigameScreen
## Puesto ACABADO: se frota la pieza con el dedo. Golosinas: rebozar; Juguetería: pintar con aerosol;
## Alimentación: alisar la etiqueta para sacar las burbujas.

const K: float = 5.0
const TOP: float = 0.45
const AT := Vector3(0, 0.96, 1.05)
## Rectángulo de la silueta que cubre la textura pintada y sus píxeles.
const SPAN := Vector2(0.8, 0.96)
const PX := Vector2i(160, 192)
const NAMES: Dictionary = {"golosinas": "Reboza %d golosinas", "jugueteria": "Pinta %d juguetes", "alimentacion": "Etiqueta %d envases"}
const HELP: Dictionary = {
	"golosinas": "Elige lo que pide la pieza y frota con el dedo hasta cubrirla. Si te paras, se hace un pegote.",
	"jugueteria": "Elige el color que pide y pinta sin salirte. Si te paras, la pintura chorrea.",
	"alimentacion": "Frota despacio desde el centro hacia fuera para sacar las burbujas. Si corres, se arruga.",
}
const BASE: Dictionary = {"golosinas": "", "jugueteria": "a9b2c4", "alimentacion": ""}

var job: FinishJob
var cfg: Dictionary = {}
## Producto y unidades de cada pieza: [[producto, unidades], …].
var plan: Array = []
var made: Array[int] = []
var tool: int = -1
var phase: String = "in"
var piece: Node3D
var canvas: Image
var skin: ImageTexture
var bubble_nodes: Array[MeshInstance3D] = []
var hand: Node3D
var _covers: Dictionary = {}
var _brush: Image
var _down: bool = false
var _last := Vector2.ZERO
var _warned: bool = false
var _dirty: bool = false
var _tool_row: HBoxContainer
var _ticket: Label
var _swatch: Panel
var _left_l: Label
var _meter: Control
var _ring: Control
var _ready_b: Button


func section() -> String:
	return "Acabado"


func objective() -> String:
	return NAMES[type_id] % plan.size()


func smooth() -> bool:
	return type_id == "alimentacion"


func can_retry() -> bool:
	return not from_factory or company.can_play(f, "acabado")


func setup_world() -> void:
	cfg = company.finish_cfg()
	if not NAMES.has(type_id):
		type_id = "golosinas"
	time_left = float(cfg["seconds"])
	made.resize(Catalog.products(type_id).size())
	made.fill(0)
	_plan()
	job = FinishJob.new(randi(), "smooth" if smooth() else "cover", plan.size(), (cfg["tools"][type_id] as Array).size(), type_id == "jugueteria")
	Kit.world(self, Color("9fb4d6"), Color("d4dcf0"))
	backdrop()
	for x: float in [-4.5, -1.5, 1.5, 4.5]:
		Kit.m3("conveyor", self, Vector3(x, 0, -3.4))
	Kit.m3("worker_work", self, Vector3(-3.3, 0, -2.2), 1.2, 0.5)
	Kit.box3(self, Vector3(5.6, 0.85, 5.6), Vector3(0, 0.42, 0.9), Color("8a94a8"))
	Kit.box3(self, Vector3(5.7, 0.1, 5.7), Vector3(0, 0.89, 0.9), Color("56617e"))
	for x: float in [-2.72, 2.72]:
		Kit.box3(self, Vector3(0.12, 0.02, 5.5), Vector3(x, 0.95, 0.9), Color("ffc928"))
	cam = Kit.camera(self, Vector3(0, 9.4, 6.6), Vector3(0, 0.6, 0.9), 40.0)
	_brush = Image.create(41, 41, false, Image.FORMAT_RGBA8)
	for y: int in 41:
		for x: int in 41:
			var d: float = Vector2(x - 20, y - 20).length() / 20.0
			_brush.set_pixel(x, y, Color(1, 1, 1, 1.0 - smoothstep(0.82, 1.0, d)))
	_hand()


## Qué piezas pasan por la mesa: en la fábrica, lo que hay sin acabar; en práctica, productos variados.
func _plan() -> void:
	var pieces: int = int(cfg["pieces"])
	var per: int = int(cfg["per_piece"])
	if from_factory:
		for q: Array in company.finish_queue(f):
			var left: int = int(q[1])
			while left > 0 and plan.size() < pieces:
				plan.append([int(q[0]), mini(per, left)])
				left -= per
	else:
		var pool: Array[int] = open_kinds()
		if make_kind >= 0:
			pool = [make_kind]
		for i: int in pieces:
			plan.append([pool[(i + randi_range(0, 1)) % pool.size()], per])
	if plan.is_empty():
		plan.append([0, 0])


func setup_ui() -> void:
	var tk := Kit.panel(Color(1, 1, 1, 0.94), 16, 4, 8)
	var th := Kit.hbox(10)
	_ticket = Kit.text("", 24, Kit.NAVY)
	th.add_child(_ticket)
	_swatch = Panel.new()
	_swatch.custom_minimum_size = Vector2(34, 34)
	th.add_child(_swatch)
	tk.add_child(th)
	Kit.place(ui, tk, Vector2(16, 226))
	var pn := Kit.panel(Color(1, 1, 1, 0.94), 16, 4, 8)
	_left_l = Kit.text("", 22, Kit.NAVY)
	_left_l.custom_minimum_size = Vector2(180, 0)
	pn.add_child(_left_l)
	Kit.place(ui, pn, Vector2(16, 290))
	_meter = Control.new()
	_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_meter.draw.connect(func() -> void: draw_meter(_meter, job.progress(), 0.8 if smooth() else FinishJob.GOOD, 1.0, FinishJob.PERFECT, Color("4aa8ff")))
	Kit.place(ui, _meter, Vector2(646, 300), Vector2(58, 380))
	info(HELP[type_id], screen_h() - 290)
	_ring = Control.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.visible = false
	_ring.draw.connect(func() -> void: _ring.draw_arc(Vector2.ZERO, 54.0, 0, TAU, 40, Color("ffd21f"), 6.0, true))
	ui.add_child(_ring)
	var row := Kit.hbox(10)
	_tool_row = Kit.hbox(10)
	var tools: Array = cfg["tools"][type_id]
	for i: int in tools.size():
		var col := Color(str(tools[i][1]))
		var b := Kit.button(str(tools[i][0]), col, 18, 158, 84)
		b.name = "Tool%d" % i
		if col.get_luminance() > 0.62:
			b.add_theme_color_override("font_color", Kit.NAVY)
			b.add_theme_color_override("font_pressed_color", Kit.NAVY)
			b.add_theme_color_override("font_hover_color", Kit.NAVY)
			b.add_theme_constant_override("outline_size", 0)
		b.pressed.connect(pick_tool.bind(i))
		_tool_row.add_child(b)
	row.add_child(_tool_row)
	_ready_b = Kit.button("LISTO", Kit.GREEN, 24, 160, 84)
	_ready_b.name = "Done"
	_ready_b.pressed.connect(finish_piece)
	row.add_child(_ready_b)
	Kit.place(ui, row, Vector2(16, screen_h() - 140), Vector2(688, 0))
	_next()


# ---------------------------------------------------------------- pieza
func _next() -> void:
	var kind: int = int(plan[job.index][0])
	var pts: PackedVector2Array = Molds.shape(type_id, kind)
	job.begin(pts)
	# Chocolate sobre chocolate no se ve: se pide otra cobertura
	if type_id == "golosinas" and kind in [4, 6] and job.want == 2:
		job.want = job.index % 2
	_warned = false
	piece = Node3D.new()
	add_child(piece)
	piece.scale = Vector3(K, 1.0, K)
	var base: Color = Color(str(BASE[type_id])) if BASE[type_id] != "" else Color(str(Catalog.product(kind, type_id)["color"]))
	Molds.prism(piece, pts, TOP, Vector3.ZERO, base)
	bubble_nodes.clear()
	if smooth():
		_label(kind)
	else:
		canvas = Image.create(PX.x, PX.y, false, Image.FORMAT_RGBA8)
		skin = ImageTexture.create_from_image(canvas)
		var top := MeshInstance3D.new()
		top.mesh = Molds.face(pts, SPAN)
		var m := StandardMaterial3D.new()
		m.albedo_texture = skin
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.5
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		top.material_override = m
		top.position.y = TOP + 0.012
		top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.add_child(top)
		var t: Array = cfg["tools"][type_id][job.want]
		_ticket.text = "PIDE: %s" % t[0]
		_swatch.add_theme_stylebox_override("panel", Kit.sb(Color(str(t[1])), 10, Kit.NAVY, 3, 0, 0))
	if smooth():
		_ticket.text = str(Catalog.product(kind, type_id)["name"])
		_swatch.visible = false
	_details(kind)
	phase = "in"
	piece.position = AT + Vector3(-9, 0, 0)
	var tw := piece.create_tween()
	tw.tween_property(piece, "position", AT, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: phase = "rub")
	Sfx.play("whoosh")
	_refresh()


## Ojos, ventanillas y detalles que quedan por encima del acabado.
func _details(kind: int) -> void:
	var bits: Array = []
	match "%s%d" % [type_id, kind]:
		"golosinas1", "jugueteria1":
			bits = [[-0.06, -0.21, 0.035, 0.035, "1b2233"], [0.06, -0.21, 0.035, 0.035, "1b2233"], [0, -0.145, 0.05, 0.028, "1b2233"]]
		"jugueteria4":
			bits = [[-0.05, -0.26, 0.03, 0.035, "1b2233"], [0.05, -0.26, 0.03, 0.035, "1b2233"]]
		"jugueteria3":
			bits = [[0.1, 0, 0.09, 0.2, "4d6f9c"], [-0.14, 0, 0.07, 0.2, "4d6f9c"]]
		"jugueteria6":
			bits = [[0, -0.24, 0.09, 0.09, "4d6f9c"]]
		"alimentacion0", "alimentacion1", "alimentacion2", "alimentacion3":
			bits = [[0, -0.39, 0.24, 0.1, "e8494f"]]
		"alimentacion4":
			bits = [[0.09, -0.38, 0.06, 0.14, "e8494f"]]
		"alimentacion5":
			bits = [[0, -0.27, 0.56, 0.05, "c9d1de"], [0, 0.37, 0.56, 0.05, "c9d1de"]]
	for e: Array in bits:
		Molds.prism(piece, Molds._box(Vector2.ZERO, Vector2(float(e[2]), float(e[3])), minf(float(e[2]), float(e[3])) * 0.3), 0.06, Vector3(float(e[0]), TOP, float(e[1])), Color(str(e[4])))


const LABEL_AT := Vector2(0, 0.1)


func _label(kind: int) -> void:
	var p: Dictionary = Catalog.product(kind, type_id)
	var at := Vector3(LABEL_AT.x, TOP, LABEL_AT.y)
	Molds.prism(piece, Molds._box(Vector2.ZERO, FinishJob.LABEL * 2.0 + Vector2(0.025, 0.025), 0.035), 0.015, at, Color("2f5fae"))
	Molds.prism(piece, Molds._box(Vector2.ZERO, FinishJob.LABEL * 2.0, 0.03), 0.03, at, Color("e9dfca"))
	Molds.prism(piece, Molds._oval(Vector2.ZERO, Vector2(0.13, 0.13), 26), 0.015, at + Vector3(0, 0.03, 0), (Color(str(p["color"])).darkened(0.12) if kind != 1 else Color("5aa9e6")))
	Molds.prism(piece, Molds._oval(Vector2.ZERO, Vector2(0.09, 0.09), 26), 0.015, at + Vector3(0, 0.045, 0), Color(str(p["color"])).lightened(0.35))
	for y: float in [-0.165, 0.165]:
		Molds.prism(piece, Molds._box(Vector2.ZERO, Vector2(0.4, 0.018), 0.005), 0.012, at + Vector3(0, 0.03, y), Color("c0392b"))
	for b: Dictionary in job.bubbles:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 16
		sm.rings = 8
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("9cc4ea")
		m.roughness = 0.1
		sm.material = m
		mi.mesh = sm
		mi.scale = Vector3(float(b["r"]), float(b["r"]) * K * 0.7, float(b["r"]))
		piece.add_child(mi)
		b["node"] = mi
		bubble_nodes.append(mi)
	_place_bubbles()


func _place_bubbles() -> void:
	for b: Dictionary in job.bubbles:
		var p: Vector2 = b["p"]
		(b["node"] as MeshInstance3D).position = Vector3(LABEL_AT.x + p.x, TOP + 0.05, LABEL_AT.y + p.y)
	for n: MeshInstance3D in bubble_nodes.duplicate():
		if job.bubbles.all(func(b: Dictionary) -> bool: return b["node"] != n):
			bubble_nodes.erase(n)
			burst(n.global_position + Vector3(0, 0.1, 0), Color("cfe8ff"), 8)
			n.queue_free()
			Sfx.play("bubble")
			Sfx.vibrate(15)


# ---------------------------------------------------------------- herramienta
func _hand() -> void:
	hand = Node3D.new()
	add_child(hand)
	hand.visible = false


func _tool_model() -> void:
	for c: Node in hand.get_children():
		c.queue_free()
	if smooth() or tool < 0:
		return
	var col := Color(str(cfg["tools"][type_id][tool][1]))
	if type_id == "jugueteria":
		# Aerosol
		Build.cyl(hand, 0.24, 0.8, Vector3(0.55, 0.9, -0.3), col, -1.0, 14)
		Build.cyl(hand, 0.2, 0.14, Vector3(0.55, 1.7, -0.3), Color("e9edf5"), 0.12, 14)
	else:
		# Bote con tapa agujereada, boca abajo
		var pot := Node3D.new()
		hand.add_child(pot)
		pot.position = Vector3(0.5, 1.5, -0.35)
		pot.rotation.z = 2.4
		Build.cyl(pot, 0.28, 0.6, Vector3.ZERO, col, -1.0, 14)
		Build.cyl(pot, 0.3, 0.14, Vector3(0, 0.6, 0), Color("d3d9e4"), -1.0, 14)


func pick_tool(i: int) -> void:
	tool = i
	Sfx.play("tap")
	_tool_model()
	for c: int in _tool_row.get_child_count():
		var b := _tool_row.get_child(c) as Button
		b.modulate = Color.WHITE if c == i else Color(0.62, 0.66, 0.78)


## Imagen entera del acabado (con su grano); al frotar se va descubriendo por zonas.
func _cover(i: int) -> Image:
	if _covers.has(i):
		return _covers[i]
	var t: Array = cfg["tools"][type_id][i]
	var col := Color(str(t[1]))
	var img := Image.create(PX.x, PX.y, false, Image.FORMAT_RGBA8)
	img.fill(col)
	if str(t[2]) == "grano":
		var r := RandomNumberGenerator.new()
		r.seed = 7 + i
		for n: int in 2600:
			img.fill_rect(Rect2i(r.randi_range(0, PX.x - 2), r.randi_range(0, PX.y - 2), 2, 2), col.lightened(0.6) if n % 2 else col.darkened(0.16))
	_covers[i] = img
	return img


func _px(p: Vector2) -> Vector2:
	return (p / SPAN + Vector2(0.5, 0.5)) * Vector2(PX)


func _paint(a: Vector2, b: Vector2) -> void:
	var n: int = maxi(1, int(_px(a).distance_to(_px(b)) / 6.0))
	for i: int in n + 1:
		_stamp(a.lerp(b, float(i) / n), _cover(tool), _brush)
	_dirty = true


func _stamp(p: Vector2, src: Image, mask: Image) -> void:
	var o := Vector2i(_px(p)) - mask.get_size() / 2
	var r := Rect2i(o, mask.get_size()).intersection(Rect2i(Vector2i.ZERO, PX))
	if r.size.x <= 0 or r.size.y <= 0:
		return
	# El recorte de la máscara tiene que coincidir con la zona de la pieza
	var m: Image = mask.get_region(Rect2i(r.position - o, r.size))
	canvas.blend_rect_mask(src.get_region(r), m, Rect2i(Vector2i.ZERO, r.size), r.position)


## Pegote o chorretón: mancha más oscura que baja un poco.
func _blot(p: Vector2) -> void:
	var dark := Image.create(PX.x, PX.y, false, Image.FORMAT_RGBA8)
	dark.fill(Color(str(cfg["tools"][type_id][tool][1])).darkened(0.35))
	var small: Image = _brush.duplicate()
	small.resize(15, 15)
	var drops: int = 9 if type_id == "jugueteria" else 2
	for i: int in drops:
		_stamp(p + Vector2(0, i * 0.018), dark, small)
	_dirty = true


# ---------------------------------------------------------------- juego
func finger(p: Vector2) -> Vector2:
	var g: Vector3 = plane_point(p, AT.y + TOP)
	return Vector2(g.x - AT.x, g.z - AT.z) / K


func process_game(delta: float) -> void:
	if phase != "rub":
		return
	if not _down:
		Sfx.loop(false)
		return
	var now: Vector2 = finger(_finger_px)
	hand.position = Vector3(AT.x + now.x * K, AT.y + TOP, AT.z + now.y * K)
	_ring.position = _finger_px
	if not smooth() and tool < 0:
		if not _warned:
			_warned = true
			float_text("Elige %s" % cfg["tools"][type_id][job.want][0], false, _finger_px + Vector2(0, -90))
		return
	if not smooth() and tool != job.want:
		if not _warned:
			_warned = true
			job.mistakes += 1
			float_text("Pide %s" % cfg["tools"][type_id][job.want][0], false, _finger_px + Vector2(0, -90))
		return
	var off: Vector2 = LABEL_AT if smooth() else Vector2.ZERO
	var r: String = job.rub(_last - off, now - off, delta)
	if smooth():
		_place_bubbles()
	else:
		_paint(_last, now)
		Sfx.loop(true)
	_last = now
	match r:
		"pegote":
			_blot(now)
			float_text("¡Chorrea!" if type_id == "jugueteria" else "¡Pegote!", false, _finger_px + Vector2(0, -90))
		"fuera":
			float_text("¡Te sales!", false, _finger_px + Vector2(0, -90))
		"arruga":
			_wrinkle(now)
			float_text("¡Más despacio!", false, _finger_px + Vector2(0, -90))
	if _dirty:
		_dirty = false
		skin.update(canvas)
	_refresh()
	if job.complete():
		finish_piece()


func _wrinkle(p: Vector2) -> void:
	var q: Vector2 = (p - LABEL_AT).clamp(-FinishJob.LABEL * 0.8, FinishJob.LABEL * 0.8) + LABEL_AT
	for i: int in 3:
		var n: MeshInstance3D = Molds.prism(piece, Molds._box(Vector2.ZERO, Vector2(0.13, 0.012), 0.004), 0.03, Vector3(q.x, TOP + 0.03, q.y + (i - 1) * 0.03), Color("a08e6a"))
		n.rotation.y = 0.5 + i * 0.12


func _refresh() -> void:
	_left_l.text = ("Burbujas: %d" % job.bubbles.size()) if smooth() else "Cubierto: %d %%" % int(job.progress() * 100.0)
	_meter.queue_redraw()


## Da la pieza por terminada tal como está.
func finish_piece() -> void:
	if phase != "rub" or finished:
		return
	phase = "out"
	_down = false
	_ring.visible = false
	hand.visible = false
	Sfx.loop(false)
	var row: Array = plan[job.index]
	var r: String = job.finish()
	var at: Vector2 = sp(AT + Vector3(0, TOP, 0))
	if r == "mal":
		float_text("Sin acabado", false, at)
	else:
		made[int(row[0])] += int(row[1])
		float_text("¡Perfecto!" if r == "perfecto" else "¡Bien!", true, at)
		burst(AT + Vector3(0, 0.8, 0), Color("fff26b"), 20)
		bounce(piece)
	set_progress(float(job.index) / job.rounds)
	var old: Node3D = piece
	var tw := old.create_tween()
	tw.tween_interval(0.45)
	tw.tween_property(old, "position", AT + Vector3(9, 0, 0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(old.queue_free)
	if job.done():
		tw.tween_callback(end_game.bind("¡Acabado terminado!"))
	else:
		tw.tween_callback(func() -> void:
			if not finished:
				_next())


var _finger_px := Vector2.ZERO


func _unhandled_input(e: InputEvent) -> void:
	if finished or paused:
		return
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.index != 0:
			return
		_down = t.pressed and phase == "rub"
		_finger_px = t.position
		_last = finger(t.position)
		_warned = false
		_ring.visible = _down
		_ring.position = t.position
		hand.visible = _down
	elif e is InputEventScreenDrag and (e as InputEventScreenDrag).index == 0:
		_finger_px = (e as InputEventScreenDrag).position


func results() -> Dictionary:
	var st: int = job.stars()
	var total: int = 0
	for n: int in made:
		total += n
	var lines: Array = ["Piezas bien acabadas: %d de %d" % [job.good, job.rounds]]
	if from_factory:
		lines.append_array(company.finish_finishing(f, made, st)["lines"])
	else:
		lines.append("En la fábrica: %d unidades se pagarían un %d %% más" % [total, int(round(float(cfg["bonus"]) * 100.0))])
	return {"stars": st, "lines": lines}


func exit_note() -> String:
	return "Se guardan las piezas ya acabadas, pero no hay recompensa." if from_factory else super.exit_note()


func abandon() -> void:
	if from_factory:
		company.apply_finishing(f, made)
