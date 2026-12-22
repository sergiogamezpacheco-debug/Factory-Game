class_name FillingScreen
extends MinigameScreen
## Producción · Línea de envasado: mantén para llenar, suelta en la marca y tapa a tiempo.

const FILL_X: float = -1.4
const CAP_X: float = 1.8
const H: float = 1.5

var line: FillingLine
var phase: String = "move"
var holding: bool = false
var bottle: Node3D
var liquid_mesh: MeshInstance3D
var band: MeshInstance3D
var cap_node: Node3D
var cap_t: float = 0.0
var fill_result: String = ""
var gauge: Control
var hold_b: Button
var cap_b: Button
var crate_count: int = 0
## Multiplicador de la velocidad del tapón (pruebas automáticas).
var cap_speed: float = 1.0


func section() -> String:
	return "Producción"


func objective() -> String:
	return "Envasa %d unidades: llena hasta la franja verde y tapa" % line.target


func can_retry() -> bool:
	return not from_factory or int(f["stock"]) >= 1


func setup_world() -> void:
	var bottles: int = int(Catalog.data()["filling"]["bottles"])
	if from_factory:
		bottles = mini(bottles, int(f["stock"]))
	line = FillingLine.new(randi(), maxi(bottles, 1), open_kinds())
	time_left = float(Catalog.data()["filling"]["time"])
	Kit.world(self, Color("9fb4d6"), Color("d4dcf0"))
	Kit.m3("floor_tiles", self)
	Kit.m3("back_wall", self, Vector3(0, 0, -9))
	for x: float in [-3.0, 0.0, 3.0]:
		Kit.m3("conveyor", self, Vector3(x, 0, 0))
	# Llenadora
	Kit.box3(self, Vector3(1.4, 0.2, 1.2), Vector3(FILL_X, 3.4, 0), Color("2f74d8"))
	Kit.box3(self, Vector3(0.2, 2.6, 0.2), Vector3(FILL_X - 0.8, 2.1, -0.4), Color("8a94a8"))
	Kit.box3(self, Vector3(0.18, 0.5, 0.18), Vector3(FILL_X, 3.05, 0), Color("c8cfdc"))
	Kit.m3("station_blue", self, Vector3(FILL_X - 1.8, 0, -1.6), 1.0, 0.0)
	# Taponadora
	Kit.box3(self, Vector3(2.6, 0.14, 0.3), Vector3(CAP_X, 3.2, 0), Color("8a94a8"))
	Kit.box3(self, Vector3(0.2, 2.5, 0.2), Vector3(CAP_X + 1.3, 1.95, -0.4), Color("8a94a8"))
	Kit.m3("station_red", self, Vector3(CAP_X + 1.8, 0, -1.8), 1.0, 0.0)
	cap_node = _cyl(0.2, 0.18, Color("e8494f"))
	cap_node.position = Vector3(CAP_X, 2.9, 0)
	# Destinos
	Kit.m3("pallet", self, Vector3(5.6, 0, 1.6), 1.0)
	Kit.m3("wheelie_red", self, Vector3(3.6, 0, 2.6), 1.2)
	Kit.m3("worker_work", self, Vector3(-4.6, 0, 1.6), 1.1, 0.6)
	Kit.m3("pallet_stack", self, Vector3(-6.0, 0, -3.5), 1.0)
	cam = Kit.camera(self, Vector3(0.4, 6.0, 7.4), Vector3(0.4, 1.4, 0.2), 52.0)
	_new_bottle()


func setup_ui() -> void:
	gauge = Control.new()
	gauge.custom_minimum_size = Vector2(56, 380)
	gauge.draw.connect(_draw_gauge)
	Kit.place(ui, gauge, Vector2(640, 300), Vector2(56, 380))
	var row := Kit.hbox(16)
	hold_b = Kit.button("MANTÉN PARA LLENAR", Kit.BLUE, 28, 380, 110)
	hold_b.name = "Fill"
	hold_b.button_down.connect(func() -> void: holding = phase == "fill")
	hold_b.button_up.connect(_release)
	row.add_child(hold_b)
	cap_b = Kit.button("¡TAPAR!", Kit.RED, 30, 230, 110)
	cap_b.name = "Cap"
	cap_b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	cap_b.pressed.connect(_cap)
	row.add_child(cap_b)
	Kit.place(ui, row, Vector2(0, screen_h() - 150))
	row.reset_size()
	row.position.x = (720 - row.get_combined_minimum_size().x) / 2.0
	info("Mantén pulsado para llenar y suelta cuando el líquido esté en la franja verde.", screen_h() - 270)
	_refresh_buttons()


func _cyl(r: float, h: float, color: Color, alpha: float = 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 20
	cm.rings = 1
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color, alpha)
	m.roughness = 0.2
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cm.material = m
	mi.mesh = cm
	add_child(mi)
	return mi


## Siguiente producto: el que más falta para los pedidos de la fábrica.
func _next_piece() -> void:
	line.begin()
	if from_factory:
		var k: int = company.needed_kind(f, made_so_far())
		if k >= 0:
			line.kind = k


func made_so_far() -> Array[int]:
	return line.good


## Medidas del envase: botella, vaso, lata o tarrina.
func vessel() -> Dictionary:
	match str(product(line.kind).get("vessel", "")):
		"vaso":
			return {"r": 0.42, "wall": Color("ffe0ec"), "a": 0.35}
		"lata":
			return {"r": 0.5, "wall": Color("c9d2e0"), "a": 0.45}
		"tarrina":
			return {"r": 0.58, "wall": Color("bfeaf5"), "a": 0.4}
	return {}


func _new_bottle() -> void:
	_next_piece()
	bottle = Node3D.new()
	add_child(bottle)
	bottle.position = Vector3(-5.5, 0.78, 0)
	var ves: Dictionary = vessel()
	var wide: bool = not ves.is_empty()
	var r: float = float(ves.get("r", 0.34))
	var glass := _cyl(r, H, ves.get("wall", Color("dff4ff")), float(ves.get("a", 0.32)))
	remove_child(glass)
	bottle.add_child(glass)
	glass.position.y = H / 2.0
	var neck := _cyl(0.16, 0.3, Color("dff4ff"), 0.32)
	remove_child(neck)
	bottle.add_child(neck)
	neck.position.y = H + 0.15
	neck.visible = not wide
	liquid_mesh = _cyl(r - 0.04, 1.0, liquid(line.kind))
	remove_child(liquid_mesh)
	bottle.add_child(liquid_mesh)
	liquid_mesh.scale.y = 0.001
	band = _cyl(r + 0.03, (FillingLine.GOOD * 2.0) * H, Color(0.3, 1.0, 0.4), 0.45)
	(band.mesh.surface_get_material(0) as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	remove_child(band)
	bottle.add_child(band)
	band.position.y = line.target_level * H
	var mark := _cyl(r + 0.04, 0.03, Color(1, 1, 1), 0.9)
	remove_child(mark)
	band.add_child(mark)
	phase = "move"
	var tw := bottle.create_tween()
	tw.tween_property(bottle, "position:x", FILL_X, 0.45).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		phase = "fill"
		_refresh_buttons())
	_refresh_buttons()
	if gauge != null:
		gauge.queue_redraw()


func _set_level(v: float) -> void:
	liquid_mesh.scale.y = maxf(v * H, 0.001)
	liquid_mesh.position.y = v * H / 2.0
	gauge.queue_redraw()


func process_game(delta: float) -> void:
	if phase == "fill" and holding:
		if line.pour(delta):
			holding = false
			_release()
		_set_level(minf(line.level, 1.0))
	elif phase == "cap":
		cap_t += delta * cap_speed
		cap_node.position.x = CAP_X + sin(cap_t * (3.2 + line.index * 0.12)) * 0.9


func _release() -> void:
	holding = false
	if phase != "fill" or line.level <= 0.0:
		return
	fill_result = line.judge_fill()
	var msg: Dictionary = {"perfecto": "¡Perfecto!", "bien": "Bien", "falta": "Le falta", "sobra": "Se ha pasado", "derrame": "¡Derrame!"}
	float_text(msg[fill_result], fill_result in ["perfecto", "bien"], cam.unproject_position(bottle.position + Vector3(0, 2.2, 0)))
	if fill_result == "derrame":
		burst(bottle.position + Vector3(0, H, 0), liquid(line.kind), 18)
	band.visible = false
	phase = "move"
	_refresh_buttons()
	var tw := bottle.create_tween()
	tw.tween_property(bottle, "position:x", CAP_X, 0.5).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		phase = "cap"
		cap_t = 0.0
		info("Pulsa ¡TAPAR! cuando el tapón esté justo encima del envase.")
		_refresh_buttons())


func _cap() -> void:
	if phase != "cap":
		return
	var offset: float = cap_node.position.x - CAP_X
	var res: String = line.judge_cap(offset)
	phase = "move"
	_refresh_buttons()
	var ves: Dictionary = vessel()
	var cap_h: float = H + (0.38 if ves.is_empty() else 0.06)
	var cap := _cyl(float(ves.get("r", 0.14)) + 0.04, 0.16 if ves.is_empty() else 0.1, Color("e8494f") if ves.is_empty() else Color("e9c04a"))
	remove_child(cap)
	bottle.add_child(cap)
	cap.position = Vector3(offset, 2.2, 0)
	var tw := cap.create_tween()
	tw.tween_property(cap, "position", Vector3(offset * (0.0 if res != "torcido" else 0.6), cap_h, 0), 0.15)
	if res == "torcido":
		cap.rotation.z = 0.7
	var ok: bool = line.finish(fill_result, res)
	if OS.get_environment("SF_DEBUG") != "":
		print("DBG fill=", fill_result, " cap=", res, " off=", offset)
	var msg: Dictionary = {"perfecto": "¡Tapado!", "bien": "Tapado", "torcido": "Tapón torcido"}
	float_text(msg[res], res != "torcido", cam.unproject_position(bottle.position + Vector3(0, 2.6, 0)))
	set_progress(float(line.good_total()) / float(line.target))
	var b: Node3D = bottle
	var out := b.create_tween()
	out.tween_interval(0.35)
	if ok and not ves.is_empty():
		# El envase cerrado pasa a verse como el producto terminado
		var done_model: String = model(line.kind)
		out.tween_callback(func() -> void:
			for c: Node in b.get_children():
				(c as Node3D).visible = false
			Kit.m3(done_model, b, Vector3.ZERO, 2.2))
	if ok:
		var spot := Vector3(5.2 + (crate_count % 3) * 0.4, 0.25, 1.3 + (crate_count / 3 % 3) * 0.4)
		crate_count += 1
		out.tween_property(b, "position", Vector3(4.6, 0.78, 0), 0.35)
		out.tween_property(b, "position", spot, 0.3).set_trans(Tween.TRANS_QUAD)
		out.tween_property(b, "scale", Vector3.ONE * 0.28, 0.2)
		burst(spot + Vector3(0, 0.5, 0), Color("fff26b"))
	else:
		out.tween_property(b, "position", Vector3(3.6, 1.6, 1.8), 0.35)
		out.tween_property(b, "position", Vector3(3.6, 0.5, 2.6), 0.2)
		out.tween_callback(b.queue_free)
	out.tween_callback(func() -> void:
		if line.done() or (from_factory and line.used >= int(f["stock"])):
			end_game("¡Lote envasado!" if line.done() else "Sin mercancía")
		elif not finished:
			info("Mantén pulsado para llenar y suelta cuando el líquido esté en la franja verde.")
			_new_bottle())


func _refresh_buttons() -> void:
	if hold_b == null:
		return
	hold_b.disabled = phase != "fill"
	cap_b.disabled = phase != "cap"


func _draw_gauge() -> void:
	var h: float = gauge.size.y
	gauge.draw_style_box(Kit.sb(Color("1b2a55"), 20, Color.TRANSPARENT, 0, 0, 0), Rect2(0, 0, 56, h))
	if line == null:
		return
	var y0: float = h - (line.target_level + FillingLine.GOOD) * h
	gauge.draw_rect(Rect2(4, y0, 48, FillingLine.GOOD * 2.0 * h), Color(0.3, 1.0, 0.4, 0.6))
	gauge.draw_rect(Rect2(4, h - line.target_level * h - 2, 48, 4), Color.WHITE)
	var lv: float = minf(line.level, 1.0) if phase != "move" or fill_result == "" else minf(line.level, 1.0)
	gauge.draw_rect(Rect2(10, h - lv * h, 36, lv * h), liquid(line.kind))


func results() -> Dictionary:
	var lines: Array[String] = ["Envasadas: %d · perfectas: %d · rechazadas: %d" % [line.good_total(), line.perfect, line.rejects]]
	if from_factory:
		lines.append_array(company.finish_production(f, line.used, line.good, line.stars())["lines"])
	return {"stars": line.stars(), "lines": lines}


func exit_note() -> String:
	return "Lo que ya hayas fabricado se guarda." if from_factory else "Se pierde lo que lleves en esta partida."


func abandon() -> void:
	if from_factory and line.used > 0:
		company.apply_production(f, line.used, line.good)
