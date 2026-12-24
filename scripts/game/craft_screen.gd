class_name CraftScreen
extends FillingScreen
## Producción de Golosinas (cocina y moldeado) y de Juguetería (montaje).
## Misma base que el envasado: mantener hasta la franja verde y acertar el momento de la herramienta,
## pero cada producto simula su proceso real (cocer y verter, inflar y sellar, rellenar y coser...).

const POUR_HELP: String = "Mantén VERTER cuando un hueco pase bajo la boquilla y suelta al llegar al verde. Entre huecos se derrama."

## [mantener, tocar, ayuda mantener, ayuda tocar] por fábrica y producto.
const VERBS: Dictionary = {
	"golosinas": [
		["MANTÉN PARA COCER", "VERTER", "Mantén para cocer el almíbar y suelta cuando el termómetro esté en la franja verde.", POUR_HELP],
		["MANTÉN PARA COCER", "VERTER", "Cuece la gelatina hasta la franja verde: si te pasas, se quema.", POUR_HELP],
		["MANTÉN PARA COCER", "VERTER", "Cuece el caramelo de la piruleta hasta la franja verde.", POUR_HELP],
		["MANTÉN PARA COCER", "VERTER", "Cuece la goma base del chicle hasta la franja verde.", POUR_HELP],
	],
	"jugueteria": [
		["MANTÉN PARA INFLAR", "¡SELLAR!", "Infla la pelota hasta la franja verde: si te pasas, revienta.", "Pulsa ¡SELLAR! cuando la selladora esté sobre la válvula."],
		["MANTÉN PARA RELLENAR", "¡COSER!", "Rellena el peluche hasta la franja verde: ni flojo ni a reventar.", "Pulsa ¡COSER! cuando la aguja esté centrada."],
		["MANTÉN PARA INYECTAR", "¡DESMOLDAR!", "Inyecta el plástico en el molde hasta la franja verde.", "Pulsa ¡DESMOLDAR! cuando el brazo esté encima."],
		["MANTÉN PARA ATORNILLAR", "¡ENCAJAR!", "Atornilla el chasis hasta la franja verde: si aprietas de más, se rompe.", "Pulsa ¡ENCAJAR! cuando la carrocería esté encima."],
	],
}
const FILL_MSG: Dictionary = {
	"golosinas": {"perfecto": "¡Punto exacto!", "bien": "Bien cocido", "falta": "Crudo", "sobra": "Muy hecho", "derrame": "¡Quemado!"},
	"jugueteria": {"perfecto": "¡Perfecto!", "bien": "Bien", "falta": "Flojo", "sobra": "Demasiado", "derrame": "¡Roto!"},
}
const TAP_MSG: Dictionary = {
	"golosinas": {"perfecto": "¡En el molde!", "bien": "Vale", "torcido": "Fuera del molde"},
	"jugueteria": {"perfecto": "¡Encajado!", "bien": "Montado", "torcido": "Torcido"},
}

var item: Node3D
var mold_fill: MeshInstance3D
var pot_fill: MeshInstance3D
var steam: CPUParticles3D
# Vertido en molde (caramelos, gominolas y piruletas)
var tray: DepositTray
var cav_fill: Array[Node3D] = []
var cav_well: Array[MeshInstance3D] = []
var stream: MeshInstance3D
var guide: MeshInstance3D
var pour_b: Button
var pouring: bool = false
var molds_ui: Control
var _spill_t: float = 0.0
## Multiplicador de la velocidad del molde (pruebas automáticas).
var tray_speed: float = 1.0
## Golosinas: cada molde gasta hasta 6 unidades de mercancía y da una golosina por hueco bien lleno.
var units_used: int = 0
var units_made: Array[int] = [0, 0, 0, 0]


## Todas las golosinas se cuecen y después se vierten en molde.
func depositing() -> bool:
	return theme() == "golosinas"


func theme() -> String:
	return "golosinas" if type_id == "golosinas" else "jugueteria"


func verbs() -> Array:
	return VERBS[theme()][line.kind] if line != null else VERBS[theme()][0]


func section() -> String:
	return "Producción"


func objective() -> String:
	if theme() == "golosinas":
		return "Cocina y llena %d moldes" % line.target
	return "Monta %d juguetes a tiempo" % line.target


func setup_world() -> void:
	var units: int = int(Catalog.data()["craft"]["units"])
	if from_factory:
		if type_id == "golosinas":
			units = mini(units, int(ceil(int(f["stock"]) / float(DepositTray.CAVITIES))))
		else:
			units = mini(units, int(f["stock"]))
	line = FillingLine.new(randi(), maxi(units, 1), line_kinds())
	time_left = float(Catalog.data()["craft"]["time"])
	Kit.world(self, Color("9fb4d6"), Color("d4dcf0"))
	front_props = [["pallet_stack", Vector3(-2.1, 0, 3.9), 0.3], ["crate", Vector3(1.9, 0, 3.7), 0.4]]
	backdrop()
	for x: float in [-3.0, 0.0, 3.0]:
		Kit.m3("conveyor", self, Vector3(x, 0, 0))
	if theme() == "golosinas":
		Kit.m3("stove", self, Vector3(FILL_X, 0, -1.9), 1.0, 0.0)
		Kit.m3("pot", self, Vector3(FILL_X, 0.98, -1.9), 1.0, 0.0)
		pot_fill = _cyl(0.66, 1.0, Color("ff8fb8"))
		pot_fill.position = Vector3(FILL_X, 1.1, -1.9)
		pot_fill.scale.y = 0.05
		steam = CPUParticles3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.12
		sm.height = 0.24
		var mm := StandardMaterial3D.new()
		mm.albedo_color = Color(1, 1, 1, 0.55)
		mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.material = mm
		steam.mesh = sm
		steam.amount = 14
		steam.lifetime = 1.2
		steam.direction = Vector3.UP
		steam.spread = 20.0
		steam.initial_velocity_min = 0.6
		steam.initial_velocity_max = 1.2
		steam.gravity = Vector3(0, 0.3, 0)
		steam.position = Vector3(FILL_X, 2.0, -1.9)
		steam.emitting = false
		add_child(steam)
		# Tubo de la olla a la boquilla
		Kit.box3(self, Vector3(3.4, 0.16, 0.16), Vector3((FILL_X + CAP_X) / 2.0, 3.3, -1.2), Color("8a94a8"))
		Kit.box3(self, Vector3(2.6, 0.14, 0.3), Vector3(CAP_X, 3.2, 0), Color("8a94a8"))
		cap_node = Node3D.new()
		add_child(cap_node)
		Kit.box3(cap_node, Vector3(0.9, 0.55, 0.9), Vector3(0, 0.3, 0), Color("ff8fb8"))
		Kit.box3(cap_node, Vector3(0.95, 0.08, 0.95), Vector3(0, 0.6, 0), Color("e0598f"))
		Build.cyl(cap_node, 0.22, 0.5, Vector3(0, -0.45, 0), Color("c7cfdd"), 0.06)
		# Chorro de almíbar y guía de dónde cae
		stream = _cyl(0.07, 1.0, Color("ff8fb8"))
		stream.visible = false
		guide = Kit.box3(self, Vector3(0.04, 1.5, 0.04), Vector3(CAP_X, 1.65, 0), Color(1, 0.9, 0.2, 0.5), true)
		guide.visible = false
		Kit.m3("jar_sugar", self, Vector3(FILL_X - 2.4, 0, -2.6), 1.2)
		Kit.m3("jar_glucose", self, Vector3(FILL_X - 1.6, 0, -3.2), 1.2)
	else:
		Kit.box3(self, Vector3(2.0, 0.85, 1.4), Vector3(FILL_X, 0.42, -1.9), Color("d98f45"))
		Kit.box3(self, Vector3(2.1, 0.08, 1.5), Vector3(FILL_X, 0.88, -1.9), Color("e8b98a"))
		Kit.m3("arm_blue", self, Vector3(FILL_X - 1.6, 0, -2.2), 0.9, 0.4)
		Kit.box3(self, Vector3(2.6, 0.14, 0.3), Vector3(CAP_X, 3.2, 0), Color("8a94a8"))
		cap_node = Node3D.new()
		add_child(cap_node)
		Kit.box3(cap_node, Vector3(0.14, 0.7, 0.14), Vector3(0, 0.0, 0), Color("5d6679"))
		Kit.box3(cap_node, Vector3(0.6, 0.18, 0.5), Vector3(0, -0.4, 0), Color("ffc928"))
		for i: int in 3:
			Kit.m3(["wheelie_red", "wheelie_blue", "wheelie_yellow"][i], self, Vector3(-6.0 + i * 0.9, 0, -3.6), 0.8)
	cap_node.position = Vector3(CAP_X, 2.9, 0)
	Kit.m3("pallet", self, Vector3(5.6, 0, 1.6), 1.0)
	Kit.m3("wheelie_red", self, Vector3(3.6, 0, 2.6), 1.2)
	Kit.m3("worker_work", self, Vector3(-4.6, 0, 1.6), 1.1, 0.6)
	if theme() == "golosinas":
		cam = Kit.camera(self, Vector3(0.6, 5.2, 5.8), Vector3(0.6, 1.0, -0.4), 49.0)
	else:
		cam = Kit.camera(self, Vector3(0.4, 6.0, 7.4), Vector3(0.4, 1.6, 0.2), 47.0)
	_new_bottle()


func setup_ui() -> void:
	super.setup_ui()
	pour_b = Kit.button("VERTER", Color("e0598f"), 32, 230, 110)
	pour_b.name = "Pour"
	pour_b.button_down.connect(func() -> void: pouring = phase == "pour")
	pour_b.button_up.connect(func() -> void: pouring = false)
	cap_b.get_parent().add_child(pour_b)
	molds_ui = Control.new()
	molds_ui.draw.connect(_draw_molds)
	molds_ui.visible = false
	Kit.place(ui, molds_ui, Vector2(110, 250), Vector2(500, 120))
	_refresh_buttons()
	_refresh_texts()


func _refresh_buttons() -> void:
	super._refresh_buttons()
	if pour_b == null:
		return
	pour_b.visible = depositing()
	cap_b.visible = not depositing()
	pour_b.disabled = phase != "pour"
	molds_ui.visible = depositing()
	molds_ui.queue_redraw()


## Barras de llenado de cada hueco con su franja verde; el hueco bajo la boquilla, resaltado.
func _draw_molds() -> void:
	var w: float = molds_ui.size.x
	var h: float = molds_ui.size.y
	molds_ui.draw_style_box(Kit.sb(Color(1, 1, 1, 0.94), 18, Color.TRANSPARENT, 0, 0, 0), Rect2(0, 0, w, h))
	molds_ui.draw_string(Kit.font(), Vector2(14, 30), "MOLDE", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Kit.NAVY)
	molds_ui.draw_colored_polygon(Transform2D(0.0, Vector2(84, 84), 0.0, Vector2(48, 74)) * Molds.shape(type_id, line.kind), liquid(line.kind).darkened(0.1))
	var n: int = DepositTray.CAVITIES
	var bw: float = 52.0
	var gap: float = (w - 110.0 - n * bw) / float(n - 1)
	var top: float = 12.0
	var bh: float = h - 24.0
	var maxv: float = 1.4
	var under: int = tray.cavity_under() if tray != null and phase == "pour" else -1
	for i: int in n:
		var x: float = 100.0 + i * (bw + gap)
		var r := Rect2(x, top, bw, bh)
		molds_ui.draw_rect(r, Color("3b2f4d"))
		var y_good: float = top + bh - DepositTray.GOOD_MAX / maxv * bh
		var h_good: float = (DepositTray.GOOD_MAX - DepositTray.GOOD_MIN) / maxv * bh
		molds_ui.draw_rect(Rect2(x, y_good, bw, h_good), Color(0.3, 0.9, 0.4, 0.35))
		var y_p: float = top + bh - DepositTray.PERFECT_MAX / maxv * bh
		var h_p: float = (DepositTray.PERFECT_MAX - DepositTray.PERFECT_MIN) / maxv * bh
		molds_ui.draw_rect(Rect2(x, y_p, bw, h_p), Color(0.3, 1.0, 0.4, 0.55))
		var fv: float = tray.fill[i] if tray != null else 0.0
		var fh: float = minf(fv, maxv) / maxv * bh
		var col: Color = liquid(line.kind) if fv <= DepositTray.GOOD_MAX else Color("ff4b4b")
		molds_ui.draw_rect(Rect2(x + 8, top + bh - fh, bw - 16, fh), col)
		if i == under:
			molds_ui.draw_rect(r.grow(3), Color("ffd21f"), false, 5.0)
		elif tray != null and tray.judged > DepositTray.CAVITIES - 1 - i:
			var res: String = tray.cavity_result(i)
			molds_ui.draw_rect(r.grow(2), Color("2a8a3a") if res in ["perfecto", "bien"] else Color("e8494f"), false, 4.0)


func _refresh_texts() -> void:
	if hold_b == null:
		return
	var v: Array = verbs()
	hold_b.text = v[0]
	cap_b.text = v[1]
	info("%s: %s" % [product(line.kind)["name"], v[2]])


func made_so_far() -> Array[int]:
	return units_made if depositing() else line.good


## Pieza en curso: molde (golosinas) o juguete a medio montar.
func _new_bottle() -> void:
	_next_piece()
	bottle = Node3D.new()
	add_child(bottle)
	bottle.position = Vector3(-5.5, 0.78, 0)
	if depositing():
		_build_tray()
		if pot_fill != null:
			(pot_fill.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = liquid(line.kind)
	else:
		# Base con la silueta del juguete; los bloques se inyectan dentro de su molde
		Kit.box3(bottle, Vector3(1.5, 0.12, 1.3), Vector3(0, 0.06, 0), Color("8a94a8"))
		var plan: PackedVector2Array = Molds.scaled(Molds.shape(type_id, line.kind), 1.7)
		Molds.well(bottle, plan, Vector3(0, 0.12, 0))
		mold_fill = null
		if line.kind == 2:
			mold_fill = Molds.prism(bottle, Molds.grown(plan, -0.02), 1.0, Vector3(0, 0.13, 0), liquid(2))
			mold_fill.scale.y = 0.001
		item = Kit.m3(model(line.kind), bottle, Vector3(0, 0.13, 0), 0.6)
		item.visible = mold_fill == null
		# El molde de inyección se inclina para ver bien cómo se llena
		bottle.rotation.x = 0.5 if mold_fill != null else 0.0
	# Pieza fantasma para que el envasado comparta las mismas utilidades.
	liquid_mesh = MeshInstance3D.new()
	band = MeshInstance3D.new()
	bottle.add_child(liquid_mesh)
	bottle.add_child(band)
	phase = "move"
	var tw := bottle.create_tween()
	var stop: float = FILL_X if theme() == "jugueteria" else FILL_X + 0.6
	tw.tween_property(bottle, "position:x", stop, 0.45).set_trans(Tween.TRANS_QUAD)
	if theme() == "jugueteria":
		tw.tween_property(bottle, "position:z", -1.9, 0.25)
		tw.tween_property(bottle, "position:y", 1.2 if mold_fill != null else 0.92, 0.1)
	tw.tween_callback(func() -> void:
		phase = "fill"
		_refresh_buttons())
	_refresh_buttons()
	_refresh_texts()
	if gauge != null:
		gauge.queue_redraw()


func _set_level(v: float) -> void:
	if theme() == "golosinas":
		pot_fill.scale.y = 0.05 + v * 0.65
		pot_fill.position.y = 1.1 + pot_fill.scale.y / 2.0
		steam.emitting = v > 0.35
		steam.amount = 14
	elif mold_fill != null:
		mold_fill.scale.y = 0.001 + v * 0.34
	elif item != null:
		var s: float = 0.6 + v * 1.1
		item.scale = Vector3(s, s, s)
		item.rotation.y = v * 3.0
	gauge.queue_redraw()


func _release() -> void:
	holding = false
	if phase != "fill" or line.level <= 0.0:
		return
	fill_result = line.judge_fill()
	var at: Vector3 = Vector3(FILL_X, 2.6, -1.9)
	float_text(FILL_MSG[theme()][fill_result], fill_result in ["perfecto", "bien"], cam.unproject_position(at))
	if steam != null:
		steam.emitting = false
	if fill_result == "derrame":
		burst(at, Color("4b4b4b") if theme() == "golosinas" else Color("ff6b6b"), 18)
	phase = "move"
	_refresh_buttons()
	var tw := bottle.create_tween()
	if depositing():
		tray = DepositTray.new()
		tray.speed = tray_speed
		(stream.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = liquid(line.kind)
		tw.tween_property(bottle, "position:x", CAP_X + tray.tray_x, 0.5).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(func() -> void:
			phase = "pour"
			pot_fill.scale.y = 0.05
			guide.visible = true
			info(verbs()[3])
			_refresh_buttons())
		return
	if theme() == "jugueteria":
		tw.tween_property(bottle, "position", Vector3(FILL_X, 0.78, 0), 0.25)
	tw.tween_property(bottle, "position:x", CAP_X, 0.5).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		phase = "cap"
		cap_t = 0.0
		if theme() == "golosinas":
			pot_fill.scale.y = 0.05
		info(verbs()[3])
		_refresh_buttons())


func _cap() -> void:
	if phase != "cap":
		return
	var offset: float = cap_node.position.x - CAP_X
	var res: String = line.judge_cap(offset)
	phase = "move"
	_refresh_buttons()
	var ok: bool = line.finish(fill_result, res)
	float_text(TAP_MSG[theme()][res], res != "torcido", cam.unproject_position(bottle.position + Vector3(0, 2.4, 0)))
	var drop := cap_node.create_tween()
	drop.tween_property(cap_node, "position:y", 2.2, 0.08)
	drop.tween_property(cap_node, "position:y", 2.9, 0.15)
	if mold_fill != null:
		mold_fill.visible = false
		bottle.rotation.x = 0.0
		item.visible = true
		bounce(item)
	if item != null:
		if ok:
			item.scale = Vector3.ONE * 1.3
		else:
			item.rotation.z = 0.9
	_exit_piece(ok)


## Bandeja o pieza terminada: a la caja si es buena, al cubo si no.
func _exit_piece(ok: bool) -> void:
	set_progress(float(line.good_total()) / float(line.target))
	var b: Node3D = bottle
	var out := b.create_tween()
	out.tween_interval(0.4)
	if ok:
		var spot := Vector3(5.2 + (crate_count % 3) * 0.4, 0.25, 1.3 + (crate_count / 3 % 3) * 0.4)
		crate_count += 1
		out.tween_property(b, "position", Vector3(4.6, 0.78, 0), 0.35)
		out.tween_property(b, "position", spot, 0.3).set_trans(Tween.TRANS_QUAD)
		out.tween_property(b, "scale", Vector3.ONE * 0.4, 0.2)
		burst(spot + Vector3(0, 0.5, 0), Color("fff26b"))
	else:
		out.tween_property(b, "position", Vector3(3.6, 1.6, 1.8), 0.35)
		out.tween_property(b, "position", Vector3(3.6, 0.5, 2.6), 0.2)
		out.tween_callback(b.queue_free)
	out.tween_callback(func() -> void:
		var spent: int = units_used if depositing() else line.used
		if line.done() or (from_factory and spent >= int(f["stock"])):
			end_game("¡Producción terminada!" if line.done() else "Sin mercancía")
		elif not finished:
			_new_bottle())


func _draw_gauge() -> void:
	if line == null:
		return
	draw_meter(gauge, line.level, line.target_level - FillingLine.GOOD, line.target_level + FillingLine.GOOD, line.target_level, Color("ff8a3c") if theme() == "golosinas" else Color("4aa8ff"))


func results() -> Dictionary:
	var lines: Array[String] = []
	if theme() == "golosinas":
		var total: int = 0
		for v: int in units_made:
			total += v
		lines.append("Moldes buenos: %d · desechados: %d · golosinas: %d" % [line.good_total(), line.rejects, total])
	else:
		lines.append("Juguetes buenos: %d · perfectos: %d · desechados: %d" % [line.good_total(), line.perfect, line.rejects])
	if from_factory:
		if depositing():
			lines.append_array(company.finish_production(f, units_used, units_made, line.stars())["lines"])
		else:
			lines.append_array(company.finish_production(f, line.used, line.good, line.stars())["lines"])
	return {"stars": line.stars(), "lines": lines}



# ---------------------------------------------------------------- vertido en molde
func _build_tray() -> void:
	cav_fill.clear()
	cav_well.clear()
	var length: float = DepositTray.CAVITIES * DepositTray.SPACING + 0.4
	Kit.box3(bottle, Vector3(length, 0.1, 1.12), Vector3(0, 0.05, 0), Color("dfe6f0"))
	Kit.box3(bottle, Vector3(length, 0.12, 0.06), Vector3(0, 0.06, 0.56), Color("b9c2d3"))
	Kit.box3(bottle, Vector3(length, 0.12, 0.06), Vector3(0, 0.06, -0.56), Color("b9c2d3"))
	for i: int in DepositTray.CAVITIES:
		var x: float = DepositTray.cavity_offset(i)
		# Cada hueco tiene la silueta de la golosina que se fabrica
		cav_well.append(Molds.well(bottle, Molds.shape(type_id, line.kind), Vector3(x, 0.1, 0)))
		var fl: MeshInstance3D = Molds.prism(bottle, Molds.grown(Molds.shape(type_id, line.kind), -0.015), 1.0, Vector3(x, 0.115, 0), liquid(line.kind))
		fl.scale.y = 0.001
		cav_fill.append(fl)
		if line.kind == 2:
			Kit.box3(bottle, Vector3(0.05, 0.05, 0.42), Vector3(x, 0.15, 0.32), Color("ffffff"))


func process_game(delta: float) -> void:
	if phase != "pour":
		super.process_game(delta)
		return
	var was_under: int = tray.cavity_under()
	var ev: int = tray.step(delta, pouring)
	bottle.position.x = CAP_X + tray.tray_x
	for i: int in DepositTray.CAVITIES:
		var fv: float = tray.fill[i]
		var hgt: float = minf(fv, 1.4) * 0.2
		cav_fill[i].scale.y = maxf(hgt, 0.001)
		cav_fill[i].scale.x = 1.0 + maxf(0.0, fv - DepositTray.GOOD_MAX) * 0.6
		var lit: bool = i == tray.cavity_under()
		(cav_well[i].mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color("ffd21f") if lit else Color("4a3a5e")
	# Chorro desde la boquilla hasta lo que haya debajo
	stream.visible = pouring
	Sfx.loop(pouring)
	if pouring:
		var bottom: float = 0.9 + (minf(tray.fill[was_under], 1.4) * 0.2 if was_under >= 0 else 0.0)
		var tip: float = cap_node.position.y - 0.7
		stream.scale.y = tip - bottom
		stream.position = Vector3(CAP_X, (tip + bottom) / 2.0, 0)
		if was_under < 0:
			_spill_t += delta
			if _spill_t > 0.12:
				_spill_t = 0.0
				var blob := Kit.box3(bottle, Vector3(0.22, 0.03, 0.22), Vector3(CAP_X - bottle.position.x, 0.115, randf_range(-0.2, 0.2)), liquid(line.kind))
				blob.rotation.y = randf() * TAU
	if ev >= 0:
		var res: String = tray.cavity_result(ev)
		var msg: Dictionary = {"perfecto": "¡Justo!", "bien": "Bien", "falta": "Le falta", "rebosa": "¡Rebosa!"}
		float_text(msg[res], res in ["perfecto", "bien"], cam.unproject_position(bottle.position + Vector3(DepositTray.cavity_offset(ev), 0.8, 0)))
		var mark := Kit.label3(bottle, "✔" if res in ["perfecto", "bien"] else "✖", Vector3(DepositTray.cavity_offset(ev), 0.5, 0), 120, Color("2ecc40") if res in ["perfecto", "bien"] else Color("ff3b3b"))
		mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	molds_ui.queue_redraw()
	if tray.passed():
		_finish_tray()


func _finish_tray() -> void:
	pouring = false
	Sfx.loop(false)
	stream.visible = false
	guide.visible = false
	phase = "move"
	_refresh_buttons()
	var res: String = {"perfecto": "perfecto", "bien": "bien", "mal": "torcido"}[tray.result()]
	var ok: bool = line.finish(fill_result, res)
	var use: int = DepositTray.CAVITIES
	if from_factory:
		use = mini(use, int(f["stock"]) - units_used)
	units_used += use
	if ok:
		Company.add_at(units_made, line.kind, mini(use, tray.count("perfecto") + tray.count("bien")))
	var msg: Dictionary = {"perfecto": "¡Molde perfecto!", "bien": "Molde aceptable", "torcido": "Molde desechado"}
	float_text(msg[res] if ok else (msg[res] if res == "torcido" else "Mal cocido: desechado"), ok, cam.unproject_position(bottle.position + Vector3(0, 1.6, 0)))
	# Desmoldado: las golosinas bien hechas aparecen en su hueco
	for i: int in DepositTray.CAVITIES:
		if ok and tray.cavity_result(i) in ["perfecto", "bien"]:
			cav_fill[i].visible = false
			_lay_candy(Vector3(DepositTray.cavity_offset(i), 0.12, 0))
	_exit_piece(ok)


## La golosina sale tumbada, encajada en su silueta.
func _lay_candy(at: Vector3) -> void:
	var n := Node3D.new()
	bottle.add_child(n)
	n.position = at
	match line.kind:
		0:
			Kit.m3(model(0), n, Vector3(0, -0.02, 0), 1.2, PI / 2.0)
		3:
			Kit.m3(model(3), n, Vector3.ZERO, 1.3, PI / 2.0)
		_:
			var lie := Node3D.new()
			n.add_child(lie)
			lie.rotation.x = -PI / 2.0
			var m: Node3D = Kit.m3(model(line.kind), lie, Vector3.ZERO, 1.0)
			var box: AABB = _bounds(m)
			var k: float = 0.8 / box.size.y
			m.scale = Vector3.ONE * k
			m.position = Vector3(0, -0.4 - box.position.y * k, -box.position.z * k)


func _bounds(n: Node3D) -> AABB:
	var out := AABB()
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (c as MeshInstance3D).get_aabb()
		out = b if out.size == Vector3.ZERO else out.merge(b)
	return out


func abandon() -> void:
	if not from_factory:
		return
	if depositing():
		if units_used > 0:
			company.apply_production(f, units_used, units_made)
	else:
		super.abandon()
