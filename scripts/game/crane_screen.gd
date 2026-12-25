class_name CraneScreen
extends MinigameScreen
## Puerto · Grúa de contenedores: el carro va y viene por la pluma y el spreader se balancea.
## ENGANCHA cuando está sobre el contenedor marcado y SUÉLTALO en la fila de su color.

const COLOR_MODEL: Dictionary = {"red": "container_red", "purple": "container_purple", "blue": "container_blue", "yellow": "container_yellow", "green": "container_green"}
const ROW_NAMES: Array[String] = ["Alimentación", "Golosinas", "Juguetería"]
const QUAY_X: float = -0.9
const BOOM_Y: float = 8.0

var job: CraneJob
var items: Array[Dictionary] = []
var trolley: Node3D
var spreader: Node3D
var cable: MeshInstance3D
var carried: Node3D
var waiting: Array[Node3D] = []
var marker: MeshInstance3D
var act_b: Button
var moved: int = 0
var _last_tap: int = -1000


func section() -> String:
	return "Grúa"


func objective() -> String:
	return "Mueve %d contenedores: engancha alineado y suelta en su fila" % job.moves.size()


func can_retry() -> bool:
	return not from_port or Harbor.work_block(company, "grua") == ""


## Puntos que cambia la grúa pórtico de la terminal (PorticoScreen).
func from_real() -> bool:
	return from_port


func containers() -> Array[Dictionary]:
	return Harbor.containers(company)


func move_real(item: Dictionary) -> void:
	Harbor.move_container(company, item)


func finish_real(count: int, s: int) -> Array:
	return Harbor.finish_crane(company, count, s)["lines"]


func _transport() -> void:
	var bm: String = "boat_small"
	if from_port:
		bm = str(Harbor.boat(company.port()).get("model", "boat_small"))
	var ship := Kit.m3("ferry" if bm == "boat_small" else bm, self, Vector3(1.5, -0.4, -4.3), 1.4, PI / 2.0)
	ship.name = "Ship"


func setup_world() -> void:
	var defs: Array = []
	if from_real():
		var list: Array[Dictionary] = containers()
		for i: int in mini(list.size(), int(Catalog.data()["port"]["crane"]["max_moves"])):
			items.append(list[i])
			defs.append({"kind": list[i]["kind"], "color": list[i]["color"]})
	else:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		for i: int in 4:
			defs.append({"kind": "import", "color": CraneJob.ROW_COLORS[rng.randi_range(0, 2)]})
		for i: int in 2:
			defs.append({"kind": "export", "color": "yellow"})
	if defs.is_empty():
		defs.append({"kind": "export", "color": "yellow"})
	job = CraneJob.new(randi(), defs, 0.3)
	time_left = float(Catalog.data()["port"]["crane"]["time"])
	# El eje de la pluma va a lo largo de z: el barco arriba (fondo) y el patio abajo (cerca).
	Kit.world(self, Color("9fd3f5"), Color("e3ecff"))
	Build.slab(self, Vector3(40, 0.1, 30), Vector3(0, -0.12, QUAY_X - 15.0), Color("1f6f8b"))
	Build.slab(self, Vector3(40, 0.6, 16), Vector3(0, -0.3, QUAY_X + 8.0), Color("b9bfcc"))
	Kit.box3(self, Vector3(40, 0.02, 0.3), Vector3(0, 0.31, QUAY_X + 0.3), Color("ffc928"))
	for i: int in 9:
		Kit.m3("bollard", self, Vector3(-8.0 + i * 2.0, 0.3, QUAY_X + 0.15), 1.3)
	_transport()
	for i: int in 3:
		var col: Color = {"red": Color("e8494f"), "purple": Color("a65be0"), "blue": Color("2f74d8")}[CraneJob.ROW_COLORS[i]]
		Kit.box3(self, Vector3(4.0, 0.03, 1.3), Vector3(0, 0.32, CraneJob.ROWS[i]), col)
		_mark(self, CraneJob.ROW_COLORS[i], Vector3(1.75, 0.36, CraneJob.ROWS[i]))
		var l := Kit.label3(self, ROW_NAMES[i], Vector3(4.2, 0.36, CraneJob.ROWS[i]), 80, Color("ffffff"))
		l.rotation.x = -PI / 2.0
	if job.has_train:
		Kit.box3(self, Vector3(4.0, 0.03, 1.2), Vector3(0, 0.32, CraneJob.TRAIN_ROW), Color("2fa84f"))
		var tl := Kit.label3(self, "Al tren", Vector3(4.2, 0.36, CraneJob.TRAIN_ROW), 80, Color("ffffff"))
		tl.rotation.x = -PI / 2.0
	Kit.box3(self, Vector3(4.0, 0.03, 1.3), Vector3(0, 0.32, CraneJob.EXPORT_ROW), Color("ffc928"))
	var el := Kit.label3(self, "Exportación", Vector3(4.2, 0.36, CraneJob.EXPORT_ROW), 80, Color("ffffff"))
	el.rotation.x = -PI / 2.0
	# Grúa pórtico
	for lx: float in [-2.6, 2.6]:
		for lz: float in [-0.4, 1.6]:
			Build.slab(self, Vector3(0.35, BOOM_Y, 0.35), Vector3(lx, 0.3, lz), Color("e8494f"))
	Build.slab(self, Vector3(5.6, 0.4, 0.5), Vector3(0, BOOM_Y, -0.4), Color("e8494f"))
	Build.slab(self, Vector3(5.6, 0.4, 0.5), Vector3(0, BOOM_Y, 1.6), Color("e8494f"))
	Build.slab(self, Vector3(0.8, 0.5, 17.0), Vector3(0, BOOM_Y + 0.3, 0.6), Color("ffc928"))
	Build.slab(self, Vector3(1.6, 1.2, 1.8), Vector3(0, BOOM_Y + 0.8, 1.6), Color("f6ead2"))
	trolley = Node3D.new()
	add_child(trolley)
	Kit.box3(trolley, Vector3(1.1, 0.5, 1.0), Vector3(0, BOOM_Y + 0.05, 0), Color("2f74d8"))
	cable = Kit.box3(trolley, Vector3(0.06, 1.0, 0.06), Vector3.ZERO, Color("2b2e3b"))
	spreader = Node3D.new()
	trolley.add_child(spreader)
	Kit.box3(spreader, Vector3(1.6, 0.16, 0.7), Vector3.ZERO, Color("ffc928"))
	marker = Kit.box3(self, Vector3(1.6, 0.06, 0.9), Vector3(0, 0.34, 0), Color(1, 1, 1, 0.85), true)
	# Los primeros en moverse quedan arriba de su pila.
	var total: Dictionary = {}
	for m: Dictionary in job.moves:
		total[m["from"]] = int(total.get(m["from"], 0)) + 1
	var seen: Dictionary = {}
	for m: Dictionary in job.moves:
		var k: int = int(seen.get(m["from"], 0))
		seen[m["from"]] = k + 1
		var level: int = int(total[m["from"]]) - 1 - k
		var y: float = (1.4 if m["kind"] != "export" else 0.3) + level * 0.64
		var c: Node3D = Kit.m3(COLOR_MODEL.get(str(m["color"]), "container_green"), self, Vector3(0, y, float(m["from"])), 1.25)
		_mark(c, str(m["color"]), Vector3(0, 0.62, 0))
		waiting.append(c)
	Kit.m3("worker_tablet", self, Vector3(-3.5, 0.3, 8.6), 1.1, 0.4)
	cam = Kit.camera(self, Vector3(5.0, 13.5, 13.5), Vector3(0.6, 1.4, 0.4), 52.0)


func setup_ui() -> void:
	act_b = Kit.button("ENGANCHAR", Kit.ORANGE, 32, 420, 120)
	act_b.name = "Act"
	act_b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	act_b.pressed.connect(_act)
	Kit.place(ui, act_b, Vector2(150, screen_h() - 160))
	info("Pulsa ENGANCHAR cuando el spreader esté sobre el contenedor marcado. Suéltalo en la fila de su color: las importaciones van a la fila de su fábrica y los envíos amarillos, al transporte.%s" % (" Los verdes, a la fila «Al tren»." if job.has_train else ""), screen_h() - 300)
	_refresh_marker()


func _hang_y() -> float:
	return 2.6


func process_game(delta: float) -> void:
	job.step(delta)
	trolley.position.z = job.pos
	var sw: float = job.hook() - job.pos
	spreader.position = Vector3(0, _hang_y(), sw)
	spreader.rotation.x = sw * 0.15
	var top: float = BOOM_Y - 0.2
	cable.scale.y = top - _hang_y()
	cable.position = Vector3(0, (top + _hang_y()) / 2.0, sw * 0.5)
	if carried != null:
		carried.position = Vector3(0, _hang_y() - 0.75, job.hook())


func _refresh_marker() -> void:
	var m: Dictionary = job.current()
	if m.is_empty():
		marker.visible = false
		return
	marker.visible = job.phase == "pick"
	marker.position.z = float(m["from"])
	act_b.text = "ENGANCHAR" if job.phase == "pick" else "SOLTAR"


func _act() -> void:
	if finished or job.done() or Time.get_ticks_msec() - _last_tap < 250:
		return
	_last_tap = Time.get_ticks_msec()
	var at: Vector2 = sp(Vector3(0, 4.0, job.hook()))
	var res: String = job.tap()
	match res:
		"perfecto", "bien":
			if job.phase == "drop":
				float_text("¡Enganchado!" if res == "perfecto" else "Enganchado", true, at)
				carried = waiting[job.index]
			else:
				_placed(res, at)
		"colocado":
			_placed(res, at)
		"fila":
			float_text("¡Fila equivocada!", false, at)
		_:
			float_text("No está alineado", false, at)
	_refresh_marker()


func _placed(res: String, at: Vector2) -> void:
	var done_index: int = job.index - 1
	var m: Dictionary = job.moves[done_index]
	var c: Node3D = carried
	carried = null
	var stack: int = job.row_load[int(m["slot"])] - 1 if m["kind"] != "export" else job.ship_load[int(m["slot"])] - 1
	var y: float = (0.3 if m["kind"] != "export" else 1.4) + stack * 0.64
	var tw := c.create_tween()
	tw.tween_property(c, "position", Vector3(0, y, float(m["to"])), 0.25).set_trans(Tween.TRANS_QUAD)
	burst(Vector3(0, y + 0.6, float(m["to"])), Color("fff26b"))
	float_text("¡Perfecto!" if res == "perfecto" else "Colocado", true, at)
	moved += 1
	if from_real() and done_index < items.size():
		move_real(items[done_index])
	set_progress(float(job.index) / float(job.moves.size()))
	if job.done():
		end_game("¡Escala terminada!")


func results() -> Dictionary:
	var lines: Array[String] = ["Contenedores: %d de %d · fallos: %d" % [job.index, job.moves.size(), job.mistakes]]
	if from_real():
		for l: Variant in finish_real(moved, job.stars()):
			lines.append(str(l))
	return {"stars": job.stars(), "lines": lines}


## Letra de cada color, para quien no los distingue.
func _mark(n: Node3D, color: String, at: Vector3) -> void:
	if Options.symbol(color) == "":
		return
	var l := Kit.label3(n, Options.symbol(color), at, 110, Color.WHITE)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.outline_size = 26
	l.no_depth_test = true
