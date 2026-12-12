class_name LoadingScreen
extends MinigameScreen
## Expedición · Cargar el camión: cada caja en la zona de su parada y peso repartido.

const CW: float = 1.35
const CD: float = 1.15
const ZONE_COLORS: Array[Color] = [Color("3cbf4f"), Color("ffbe1f"), Color("ef3b4a")]
const QUEUE_Z: float = 5.6

var load: TruckLoad
var queue_nodes: Array[Node3D] = []
var dragging: bool = false
var busy: bool = false
var balance_ui: Control


func section() -> String:
	return "Expedición"


func objective() -> String:
	return "Carga el camión: cada caja en la zona de su parada y el peso repartido"


func cell_pos(c: Vector2i) -> Vector3:
	return Vector3((c.x - 0.5) * CW, 0.32, (c.y - 2.5) * CD)


func setup_world() -> void:
	load = TruckLoad.new(randi())
	time_left = float(Catalog.data()["loading"]["time"])
	Kit.world(self, Color("9fb4d6"), Color("d4dcf0"))
	Kit.m3("floor_tiles", self)
	var L: float = TruckLoad.ROWS * CD
	var W: float = TruckLoad.COLS * CW
	Kit.box3(self, Vector3(W + 0.4, 0.3, L + 0.4), Vector3(0, 0.15, 0), Color("5d6679"))
	for s: float in [-1.0, 1.0]:
		Kit.box3(self, Vector3(0.15, 1.6, L + 0.4), Vector3(s * (W / 2.0 + 0.27), 1.0, 0), Color("eef1f8"))
	Kit.box3(self, Vector3(W + 0.7, 1.6, 0.15), Vector3(0, 1.0, -L / 2.0 - 0.27), Color("eef1f8"))
	Kit.box3(self, Vector3(W + 0.8, 1.8, 1.6), Vector3(0, 1.1, -L / 2.0 - 1.2), Color("ff8a1f"))
	Kit.box3(self, Vector3(W + 0.5, 0.6, 0.1), Vector3(0, 1.5, -L / 2.0 - 2.0), Color("a8e4ff"))
	for row: int in TruckLoad.ROWS:
		var stop: int = TruckLoad.stop_for_row(row)
		Kit.box3(self, Vector3(W - 0.1, 0.02, CD - 0.08), Vector3(0, 0.31, (row - 2.5) * CD), Color(ZONE_COLORS[stop - 1], 0.45), true)
	for stop: int in [1, 2, 3]:
		var row: int = (3 - stop) * 2
		var lb := Kit.label3(self, "PARADA %d" % stop, Vector3(0, 0.35, (row + 0.5 - 2.5) * CD), 90, ZONE_COLORS[stop - 1].lightened(0.3))
		lb.rotation.x = -PI / 2
		lb.modulate.a = 0.85
	Kit.box3(self, Vector3(6.0, 0.3, 2.0), Vector3(0, 0.15, QUEUE_Z), Color("8a94a8"))
	Kit.m3("worker_cheer", self, Vector3(3.0, 0, 3.8), 1.1, -0.4)
	Kit.m3("forklift", self, Vector3(-3.4, 0, 4.0), 1.0, 0.6)
	cam = Kit.camera(self, Vector3(0, 13.0, 7.5), Vector3(0, 0, 0.9), 46.0)
	for i: int in 3:
		_spawn(i)


func setup_ui() -> void:
	balance_ui = Control.new()
	balance_ui.custom_minimum_size = Vector2(520, 60)
	balance_ui.draw.connect(_draw_balance)
	Kit.place(ui, balance_ui, Vector2(100, 236), Vector2(520, 60))
	info("Arrastra la primera caja de la rampa a la zona de su parada. Reparte las pesadas (caja de madera) a izquierda y derecha.", screen_h() - 200)
	set_progress(0.0)


func _box_node(b: Dictionary) -> Node3D:
	var n: Node3D = Kit.m3("crate" if int(b["weight"]) == 3 else "box", self, Vector3.ZERO, 1.25)
	Kit.box3(n, Vector3(0.5, 0.02, 0.5), Vector3(0, 0.66, 0), ZONE_COLORS[int(b["stop"]) - 1], true)
	var l := Kit.label3(n, str(b["stop"]), Vector3(0, 0.69, 0), 120)
	l.rotation.x = -PI / 2
	return n


func _spawn(offset: int) -> void:
	if offset >= load.queue.size():
		return
	var n: Node3D = _box_node(load.queue[offset])
	n.position = Vector3(-1.6 + offset * 1.6, 0.3, QUEUE_Z)
	queue_nodes.append(n)


func _unhandled_input(e: InputEvent) -> void:
	if finished or busy or queue_nodes.is_empty():
		return
	var n: Node3D = queue_nodes[0]
	var t := e as InputEventScreenTouch
	if t != null and t.index == 0:
		if t.pressed:
			dragging = t.position.distance_to(sp(n.position + Vector3(0, 0.4, 0))) < 100.0
		elif dragging:
			dragging = false
			_drop(plane_point(t.position, 0.3))
		return
	var d := e as InputEventScreenDrag
	if d != null and dragging:
		n.position = plane_point(d.position, 1.2)


func _drop(p: Vector3) -> void:
	var n: Node3D = queue_nodes[0]
	var c := Vector2i(roundi(p.x / CW + 0.5), roundi(p.z / CD + 2.5))
	if c.x < 0 or c.x >= TruckLoad.COLS or c.y < 0 or c.y >= TruckLoad.ROWS:
		n.create_tween().tween_property(n, "position", Vector3(-1.6, 0.3, QUEUE_Z), 0.2)
		return
	var stop: int = int(load.next_box()["stop"])
	var res: String = load.place(c)
	if res != "ok":
		float_text("Parada %d va en su zona" % stop if res == "zona" else "Hueco ocupado", false)
		n.create_tween().tween_property(n, "position", Vector3(-1.6, 0.3, QUEUE_Z), 0.25)
		return
	queue_nodes.pop_front()
	busy = true
	var tw := n.create_tween()
	tw.tween_property(n, "position", cell_pos(c), 0.15)
	burst(cell_pos(c) + Vector3(0, 0.8, 0), Color("fff26b"), 6)
	set_progress(1.0 - load.queue.size() / 12.0)
	balance_ui.queue_redraw()
	for i: int in queue_nodes.size():
		queue_nodes[i].create_tween().tween_property(queue_nodes[i], "position:x", -1.6 + i * 1.6, 0.25)
	_spawn(2)
	tw.tween_callback(func() -> void:
		busy = false
		if load.done():
			var ok: bool = load.finish()
			float_text("Carga equilibrada" if ok else "Carga desequilibrada", ok)
			end_game("¡Camión cargado!"))


func _draw_balance() -> void:
	var w: float = balance_ui.size.x
	balance_ui.draw_style_box(Kit.sb(Kit.WHITE, 18, Color.TRANSPARENT, 0, 4, 0), Rect2(0, 0, w, 60))
	balance_ui.draw_rect(Rect2(w / 2.0 - w * 0.125 * 0.8, 34, w * 0.25 * 0.8, 14), Color(0.3, 0.9, 0.4, 0.5))
	balance_ui.draw_rect(Rect2(40, 39, w - 80, 4), Color("1d2b5e"))
	var b: float = load.balance() if load != null else 0.0
	var x: float = w / 2.0 + b * (w / 2.0 - 40) * 0.8
	balance_ui.draw_colored_polygon(PackedVector2Array([Vector2(x, 30), Vector2(x - 12, 14), Vector2(x + 12, 14)]), Kit.RED if absf(b) > 0.25 else Kit.GREEN)
	balance_ui.draw_string(Kit.font(), Vector2(12, 24), "IZQ.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Kit.NAVY)
	balance_ui.draw_string(Kit.font(), Vector2(w - 56, 24), "DER.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Kit.NAVY)
	balance_ui.draw_string(Kit.font(), Vector2(w / 2.0 - 30, 24), "PESO", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Kit.NAVY)


func results() -> Dictionary:
	var stars: int = load.stars() if load.done() else 1
	var lines: Array[String] = ["Cajas cargadas: %d de 12 · fallos: %d" % [12 - load.queue.size(), load.mistakes]]
	if from_factory:
		lines.append_array(company.finish_loading(f, stars if load.done() else 0)["lines"])
	return {"stars": stars, "lines": lines}
