class_name CraftScreen
extends FillingScreen
## Producción de Golosinas (cocina y moldeado) y de Juguetería (montaje).
## Misma base que el envasado: mantener hasta la franja verde y acertar el momento de la herramienta,
## pero cada producto simula su proceso real (cocer y verter, inflar y sellar, rellenar y coser...).

## [mantener, tocar, ayuda mantener, ayuda tocar] por fábrica y producto.
const VERBS: Dictionary = {
	"golosinas": [
		["MANTÉN PARA COCER", "¡VERTER!", "Mantén para cocer el almíbar y suelta cuando el termómetro esté en la franja verde.", "Pulsa ¡VERTER! cuando la boquilla esté sobre el molde."],
		["MANTÉN PARA COCER", "¡VERTER!", "Cuece la gelatina hasta la franja verde: si te pasas, se quema.", "Pulsa ¡VERTER! cuando la boquilla esté sobre el molde."],
		["MANTÉN PARA COCER", "¡PALITO!", "Cuece el caramelo de la piruleta hasta la franja verde.", "Pulsa ¡PALITO! cuando el palo esté justo encima."],
		["MANTÉN PARA AMASAR", "¡CORTAR!", "Amasa la goma de mascar hasta la franja verde.", "Pulsa ¡CORTAR! cuando la cuchilla esté centrada."],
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
var pot_fill: MeshInstance3D
var steam: CPUParticles3D


func theme() -> String:
	return "golosinas" if type_id == "golosinas" else "jugueteria"


func verbs() -> Array:
	return VERBS[theme()][line.kind] if line != null else VERBS[theme()][0]


func section() -> String:
	return "Producción"


func objective() -> String:
	if theme() == "golosinas":
		return "Cocina %d tandas: cuece hasta la franja verde y vierte en el molde" % line.target
	return "Monta %d juguetes: ajusta hasta la franja verde y remata a tiempo" % line.target


func setup_world() -> void:
	var units: int = int(Catalog.data()["craft"]["units"])
	if from_factory:
		units = mini(units, int(f["stock"]))
	line = FillingLine.new(randi(), maxi(units, 1))
	time_left = float(Catalog.data()["craft"]["time"])
	Kit.world(self, Color("9fb4d6"), Color("d4dcf0"))
	Kit.m3("floor_tiles", self)
	Kit.m3("back_wall", self, Vector3(0, 0, -9))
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
		Build.cyl(cap_node, 0.22, 0.5, Vector3(0, -0.25, 0), Color("ff6fa8"), 0.08)
		Kit.box3(cap_node, Vector3(0.12, 0.5, 0.12), Vector3(0, 0.15, 0), Color("5d6679"))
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
	cam = Kit.camera(self, Vector3(0.4, 6.0, 7.4), Vector3(0.4, 1.4, 0.2), 52.0)
	_new_bottle()


func setup_ui() -> void:
	super.setup_ui()
	_refresh_texts()


func _refresh_texts() -> void:
	if hold_b == null:
		return
	var v: Array = verbs()
	hold_b.text = v[0]
	cap_b.text = v[1]
	info("%s: %s" % [product(line.kind)["name"], v[2]])


## Pieza en curso: molde (golosinas) o juguete a medio montar.
func _new_bottle() -> void:
	line.begin()
	bottle = Node3D.new()
	add_child(bottle)
	bottle.position = Vector3(-5.5, 0.78, 0)
	if theme() == "golosinas":
		Kit.m3("mold_tray", bottle, Vector3.ZERO, 0.42, 0.0)
		if pot_fill != null:
			(pot_fill.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = liquid(line.kind)
	else:
		Kit.box3(bottle, Vector3(1.1, 0.08, 1.1), Vector3(0, 0.04, 0), Color("8a94a8"))
		item = Kit.m3(model(line.kind), bottle, Vector3(0, 0.08, 0), 0.6)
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
		tw.tween_property(bottle, "position:y", 0.92, 0.1)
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
	if theme() == "golosinas":
		for i: int in 6:
			var piece: Node3D = Kit.m3(model(line.kind), bottle, Vector3((i - 2.5) * 0.26 + offset * 0.6, 0.12, 0), 0.28)
			if res == "torcido" or not ok:
				piece.rotation.z = 0.8
	elif item != null:
		if ok:
			item.scale = Vector3.ONE * 1.3
		else:
			item.rotation.z = 0.9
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
		if line.done() or (from_factory and line.used >= int(f["stock"])):
			end_game("¡Producción terminada!" if line.done() else "Sin mercancía")
		elif not finished:
			_new_bottle())


func _draw_gauge() -> void:
	var h: float = gauge.size.y
	gauge.draw_style_box(Kit.sb(Color("1b2a55"), 20, Color.TRANSPARENT, 0, 0, 0), Rect2(0, 0, 56, h))
	if line == null:
		return
	var y0: float = h - (line.target_level + FillingLine.GOOD) * h
	gauge.draw_rect(Rect2(4, y0, 48, FillingLine.GOOD * 2.0 * h), Color(0.3, 1.0, 0.4, 0.6))
	gauge.draw_rect(Rect2(4, h - line.target_level * h - 2, 48, 4), Color.WHITE)
	var lv: float = minf(line.level, 1.0)
	var col: Color = Color("ff5a3c").lerp(Color("ffd23c"), 0.3) if theme() == "golosinas" else Color("4aa8ff")
	gauge.draw_rect(Rect2(10, h - lv * h, 36, lv * h), col)


func results() -> Dictionary:
	var noun: String = "Tandas" if theme() == "golosinas" else "Juguetes"
	var lines: Array[String] = ["%s buenos: %d · perfectos: %d · desechados: %d" % [noun, line.good_total(), line.perfect, line.rejects]]
	if from_factory:
		lines.append_array(company.finish_production(f, line.used, line.good, line.stars())["lines"])
	return {"stars": line.stars(), "lines": lines}
