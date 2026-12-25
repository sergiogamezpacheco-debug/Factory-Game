class_name SpecialScreen
extends MinigameScreen
## Producción de los productos de nivel 2 y 4: cada uno se fabrica de una forma distinta.
## La mecánica (SpecialJob) sale del campo "game" del producto en data/economy.json.

const TOP: float = 0.95
const C := Vector3(0, 0.95, 0)

## [objetivo, ayuda, texto del botón]
const TEXTS: Dictionary = {
	"batido": ["Batidora", "Gira el dedo en círculos sobre la batidora a buen ritmo: si vas muy rápido, salpica.", ""],
	"conserva": ["Autoclave", "Mantén pulsado para dar presión y suelta para bajarla. Sigue la franja verde.", "MANTÉN PARA DAR PRESIÓN"],
	"helado": ["Tres bolas", "Suelta cada bola justo encima de la tarrina. Si cae torcida, se pierde.", "¡SOLTAR BOLA!"],
	"yogur": ["Dos capas", "Mantén para echar la fruta hasta la primera marca. Después, el yogur hasta la segunda.", "MANTÉN: FRUTA"],
	"chocolatina": ["Templado", "Mantén pulsado para calentar y suelta para enfriar. Sigue la franja verde.", "MANTÉN PARA CALENTAR"],
	"regaliz": ["Enrollado", "Gira el dedo en círculos para enrollar la tira a buen ritmo: si tiras fuerte, se rompe.", ""],
	"bombon": ["Decorado", "Elige una cobertura y toca los bombones que la llevan en la ficha.", ""],
	"huevo": ["Montaje", "Suelta cada parte del huevo centrada: abajo, arriba y el lazo.", "¡SOLTAR!"],
	"muneca": ["Vestuario", "Elige un color y toca la parte de la muñeca que lo lleva en la ficha.", ""],
	"puzle": ["Troquelado", "Arrastra cada pieza a su color. Tócala para girarla hasta formar el círculo.", ""],
	"maqueta": ["Montaje del avión", "Arrastra cada pieza a su silueta. Tócala para girarla.", ""],
	"juego_mesa": ["Contenido", "Elige una pieza y toca los huecos de la caja que la llevan en la ficha.", ""],
}
const BOUQUETS: Dictionary = {
	"ramo_rosas": ["Ramo", "Pon las flores del encargo, elige el papel y ata el lazo dando vueltas."],
	"ramo_campo": ["Ramo", "Margaritas, girasoles y lavanda según el encargo."],
	"ramo_novia": ["Ramo de novia", "Rosas, orquídeas y margaritas: sin equivocarte de flor."],
	"centro": ["Centro de mesa", "Reparte tulipanes, orquídeas y girasoles y remátalo con un lazo."],
}
const TOOLS: Dictionary = {
	"bombon": [["BLANCO", "fff3dc"], ["AVELLANA", "d99a4e"], ["FRESA", "ff5f8f"]],
	"muneca": [["ROSA", "ff6fae"], ["AZUL", "3f8cf0"], ["AMARILLO", "ffc928"], ["VERDE", "35b96b"]],
	"juego_mesa": [["DADO", "f2f5fb"], ["FICHA ROJA", "e8494f"], ["FICHA AZUL", "3f8cf0"], ["CARTAS", "ffc928"]],
}
const DOLL_PARTS: Array[String] = ["Pelo", "Vestido", "Zapatos", "Lazo"]
const PUZZLE_COLORS: Array[String] = ["e8494f", "ffc928", "3f8cf0", "35b96b"]

var job: SpecialJob
var id: String = ""
var game: String = ""
var busy: bool = true
var stage: Node3D
var holding: bool = false
var used: int = 0
var made: int = 0
var per_round: int = 3
var hold_b: Button
var gauge: Control
var hint: Control
var tools_row: HBoxContainer
var card: Control
var state_l: Label
var tool: int = 0
var crate_count: int = 0

var liquid_node: MeshInstance3D
var spinner: Node3D
var shaker: Node3D
var spiral: MultiMeshInstance3D
var hanging: Node3D
var hang_t: float = 0.0
var last_x: float = 0.0
var layer_nodes: Array[MeshInstance3D] = []
var slot_pos: Array[Vector3] = []
var slot_nodes: Array[Node3D] = []
## Piezas del encaje: {node, home, target, sym}
var parts: Array[Dictionary] = []
var drag: int = -1
var press_pos := Vector2.ZERO
var last_angle: float = 0.0
var touching: bool = false
var turned_now: float = 0.0


## Tipo de tanda de cada producto ("" = se hace en la línea normal de la fábrica).
static func game_of(type: String, kind: int) -> String:
	return str(Catalog.product(kind, type).get("game", ""))


## Pantalla que lo fabrica: los ramos tienen la suya.
static func script_for(type: String, kind: int) -> Script:
	return BouquetScreen if game_of(type, kind) == "bouquet" else SpecialScreen


func section() -> String:
	return "Producción"


func objective() -> String:
	return "%s · %s: %d tandas" % [product(make_kind)["name"], TEXTS[id][0], job.rounds]


func can_retry() -> bool:
	return not from_factory or int(f["stock"]) >= 1


func setup_world() -> void:
	var cfg: Dictionary = Catalog.data()["special"]
	if make_kind < 0 or game_of(type_id, make_kind) == "":
		for k: int in Catalog.products(type_id).size():
			if make_kind < 0 and game_of(type_id, k) != "":
				make_kind = k
	id = str(product(make_kind)["id"])
	game = game_of(type_id, make_kind)
	per_round = int(cfg["units"][type_id])
	time_left = float(cfg["time"])
	var rounds: int = int(cfg["rounds"])
	if from_factory:
		rounds = mini(rounds, ceili(int(f["stock"]) / float(per_round)))
	var slots: int = 4 if game == "jigsaw" or id == "muneca" else 6
	job = SpecialJob.new(randi(), game, rounds, slots, (TOOLS[id] as Array).size() if TOOLS.has(id) else 3)
	Kit.world(self, Color("9fb4d6"), Color("d4dcf0"))
	backdrop()
	for x: float in [-4.5, -1.5, 1.5, 4.5]:
		Kit.m3("conveyor", self, Vector3(x, 0, -3.6))
	var wide: bool = game in ["jigsaw", "recipe"]
	Kit.box3(self, Vector3(5.6, 0.85, 5.0 if wide else 3.0), Vector3(0, 0.42, 0.7 if wide else 0.0), Color("d98f45"))
	Kit.box3(self, Vector3(5.7, 0.1, 5.1 if wide else 3.1), Vector3(0, 0.89, 0.7 if wide else 0.0), Color("f0c493"))
	Kit.m3("worker_work", self, Vector3(-3.2, 0, -2.3), 1.2, 0.5)
	Kit.m3("pallet", self, Vector3(3.9, 0, -1.2), 1.0)
	if wide:
		cam = Kit.camera(self, Vector3(0, 9.4, 6.6), Vector3(0, 0.6, 0.65), 41.0)
	else:
		cam = Kit.camera(self, Vector3(0, 5.6, 7.6), Vector3(0, 1.75, 0), 40.0)


func setup_ui() -> void:
	state_l = Kit.text("", 24, Kit.NAVY)
	var sp_panel := Kit.panel(Color(1, 1, 1, 0.94), 16, 4, 8)
	sp_panel.add_child(state_l)
	state_l.custom_minimum_size = Vector2(250, 0)
	Kit.place(ui, sp_panel, Vector2(16, 226))
	info(str(TEXTS[id][1]), screen_h() - 280)
	match game:
		"balance", "layers", "spin":
			gauge = Control.new()
			gauge.draw.connect(_draw_gauge)
			Kit.place(ui, gauge, Vector2(640, 300), Vector2(60, 420))
	if game in ["balance", "layers"]:
		hold_b = Kit.button(str(TEXTS[id][2]), Kit.BLUE, 30, 560, 116)
		hold_b.name = "Hold"
		hold_b.button_down.connect(func() -> void: holding = not busy)
		hold_b.button_up.connect(_hold_end)
		Kit.place(ui, hold_b, Vector2(80, screen_h() - 160))
	elif game == "stack":
		hold_b = Kit.button(str(TEXTS[id][2]), Kit.GREEN, 32, 560, 116)
		hold_b.name = "Drop"
		hold_b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		hold_b.pressed.connect(_drop_piece)
		Kit.place(ui, hold_b, Vector2(80, screen_h() - 160))
	elif game == "spin":
		hint = Control.new()
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hint.draw.connect(_draw_ring)
		Kit.place(ui, hint, Vector2.ZERO, Vector2(720, screen_h()))
	elif game == "recipe":
		_build_tools()
		var cp := Kit.panel(Kit.WHITE, 16, 5, 10, Kit.ORANGE, 3)
		card = Control.new()
		card.custom_minimum_size = Vector2(300, 130)
		card.draw.connect(_draw_card)
		cp.add_child(card)
		cp.name = "Card"
		Kit.place(ui, cp, Vector2(384, 226))
	_begin()


func _process(delta: float) -> void:
	super._process(delta)
	if spinner != null and is_instance_valid(spinner) and not paused:
		spinner.rotation.y += turned_now
		turned_now = 0.0


# ---------------------------------------------------------------- tandas
func _begin() -> void:
	if stage != null:
		stage.queue_free()
	stage = Node3D.new()
	add_child(stage)
	spinner = null
	shaker = null
	spiral = null
	hanging = null
	slot_pos.clear()
	slot_nodes.clear()
	layer_nodes.clear()
	parts.clear()
	last_x = 0.0
	holding = false
	touching = false
	call("_stage_" + id)
	busy = false
	if hold_b != null:
		hold_b.disabled = false
		if game == "layers":
			hold_b.text = str(TEXTS[id][2])
	_refresh()


func _refresh() -> void:
	match game:
		"balance":
			state_l.text = "En su punto: %d %%" % int(round(100.0 * job.inside / maxf(job.counted, 0.01)))
		"spin":
			state_l.text = "Vueltas: %d de %d" % [int(job.turned), int(SpecialJob.TURNS)]
		"stack":
			state_l.text = "Piezas: %d de %d" % [job.drops.size(), SpecialJob.DROPS]
		"layers":
			state_l.text = "Capa %d de 2" % mini(job.layer + 1, 2)
		_:
			state_l.text = "Tanda %d de %d" % [job.index + 1, job.rounds]
	set_progress(job.index / float(job.rounds))
	for c: Control in [gauge, hint, card]:
		if c != null:
			c.queue_redraw()


func _finish_round() -> void:
	busy = true
	holding = false
	Sfx.loop(false)
	if hold_b != null:
		hold_b.disabled = true
	var res: String = job.finish()
	var use: int = per_round
	if from_factory:
		use = mini(use, int(f["stock"]) - used)
	used += use
	if res != "mal":
		made += use
	float_text({"perfecto": "¡Perfecto!", "bien": "Bien: +%d" % use, "mal": "Tanda perdida"}[res], res != "mal", Vector2(360, 470))
	set_progress(job.index / float(job.rounds))
	var tw := create_tween()
	tw.tween_interval(0.55)
	if res != "mal":
		tw.tween_callback(_show_product)
		tw.tween_interval(0.85)
	else:
		tw.tween_interval(0.3)
	tw.tween_callback(func() -> void:
		if finished:
			return
		if job.done() or (from_factory and used >= int(f["stock"])):
			end_game("¡Producción terminada!" if job.done() else "Sin mercancía")
		else:
			_begin())


## El producto terminado aparece en grande y salta al palé.
func _show_product() -> void:
	if stage != null:
		stage.queue_free()
		stage = null
		spinner = null
	var n := Kit.m3(model(make_kind), self, C + Vector3(0, 0.05, 0.2), 0.4)
	burst(C + Vector3(0, 1.4, 0.2), Color("fff26b"), 18)
	var spot := Vector3(3.6 + (crate_count % 2) * 0.6, 0.25, -1.5 + (crate_count / 2 % 2) * 0.6)
	crate_count += 1
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * 3.0, 0.22).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(n, "rotation:y", 0.6, 0.3)
	tw.tween_interval(0.2)
	tw.tween_property(n, "position", spot, 0.3).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(n, "scale", Vector3.ONE * 1.0, 0.3)


func process_game(delta: float) -> void:
	if busy:
		return
	match game:
		"balance":
			job.balance_step(delta, holding)
			_balance_view(delta)
			if job.balance_done():
				_finish_round()
			else:
				_refresh()
		"layers":
			if holding:
				Sfx.loop(true)
				if job.layer_pour(delta):
					_hold_end()
				_layers_view()
		"stack":
			hang_t += delta * job.speed
			if hanging != null:
				hanging.position.x = sin(hang_t * (2.3 + job.index * 0.25 + job.drops.size() * 0.35)) * 1.7
		"spin":
			job.spin_step(delta, turned_now)
			_spin_view()
			if job.spin_done():
				_finish_round()
			_refresh()


func _hold_end() -> void:
	if game == "layers" and holding and not busy:
		Sfx.loop(false)
		var r: String = job.layer_next()
		float_text({"perfecto": "¡Justo!", "bien": "Bien", "mal": "Fuera de la marca"}[r], r != "mal", Vector2(360, 470))
		if job.layers_done():
			_finish_round()
		else:
			hold_b.text = "MANTÉN: YOGUR"
			_refresh()
	holding = false


# ---------------------------------------------------------------- mantener en la franja
func _stage_chocolatina() -> void:
	Kit.m3("stove", stage, C + Vector3(0, -0.02, 0), 0.9)
	shaker = Kit.m3("pot", stage, C + Vector3(0, 0.88, 0), 1.25)
	liquid_node = _cyl(0.8, 0.06, C + Vector3(0, 1.5, 0), Color("6b3a1e"))
	spinner = Node3D.new()
	stage.add_child(spinner)
	spinner.position = C + Vector3(0, 1.55, 0)
	var spoon := Kit.box3(spinner, Vector3(0.1, 1.3, 0.1), Vector3(0.4, 0.5, 0), Color("d9a066"))
	spoon.rotation.z = -0.25
	for i: int in 3:
		Kit.m3("p_chocolatina", stage, C + Vector3(-2.2, 0.02, -0.8 + i * 0.7), 1.0, 0.3)


func _stage_conserva() -> void:
	shaker = Node3D.new()
	stage.add_child(shaker)
	shaker.position = C
	Build.cyl(shaker, 1.05, 1.5, Vector3(0, 0.12, 0), Color("aeb9cc"), -1.0, 24)
	Build.cyl(shaker, 1.12, 0.14, Vector3(0, 0.3, 0), Color("5d6679"), -1.0, 24)
	Build.cyl(shaker, 1.12, 0.14, Vector3(0, 1.55, 0), Color("5d6679"), -1.0, 24)
	Build.cyl(shaker, 0.95, 0.25, Vector3(0, 1.68, 0), Color("c8cfdc"), 0.5, 24)
	Build.cyl(shaker, 0.12, 0.35, Vector3(0, 1.9, 0), Color("e8494f"))
	for i: int in 3:
		Kit.box3(shaker, Vector3(0.16, 0.3, 0.12), Vector3(-0.75 + i * 0.75, 1.62, 0.95 - absf(i - 1.0) * 0.3), Color("ffc928"))
	var dial := Kit.box3(shaker, Vector3(0.62, 0.62, 0.06), Vector3(0, 0.95, 1.05), Color.WHITE)
	dial.name = "Dial"
	spinner = null
	liquid_node = Kit.box3(shaker, Vector3(0.05, 0.26, 0.03), Vector3(0, 0.95, 1.1), Color("e8494f"))
	for s: float in [-1.0, 1.0]:
		for i: int in 2:
			Kit.m3("p_conserva", stage, C + Vector3(s * 2.1, 0.02, -0.5 + i * 0.9), 1.5)


func _balance_view(delta: float) -> void:
	var heat: float = clampf((job.v - job.center) / 0.4, 0.0, 1.0)
	if id == "chocolatina":
		turned_now = delta * 3.0
		_paint(liquid_node, Color("8d5230").lerp(Color("2a140a"), heat))
	else:
		liquid_node.rotation.z = lerpf(2.0, -2.0, job.v)
	if shaker != null:
		shaker.position.x = C.x + (randf_range(-0.03, 0.03) * job.v if heat > 0.0 else 0.0)
	if heat > 0.45 and randf() < delta * 9.0:
		burst(C + Vector3(randf_range(-0.4, 0.4), 2.1, 0), Color(1, 1, 1, 0.8), 5)


# ---------------------------------------------------------------- girar
func _stage_regaliz() -> void:
	Kit.box3(stage, Vector3(3.4, 0.06, 2.8), C + Vector3(0, 0.0, 0), Color("dfe6f0"))
	spinner = Node3D.new()
	stage.add_child(spinner)
	spinner.position = C + Vector3(0, 0.2, 0)
	var ball := SphereMesh.new()
	ball.radius = 0.15
	ball.height = 0.3
	ball.radial_segments = 10
	ball.rings = 5
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.35
	ball.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = ball
	mm.instance_count = 130
	mm.visible_instance_count = 4
	for i: int in 130:
		var a: float = sqrt(i * 1.15 + 1.0) * 2.25
		var r: float = 0.075 * a
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(cos(a) * r, 0, sin(a) * r)))
		mm.set_instance_color(i, Color("c4203a") if i % 6 < 3 else Color("8f1127"))
	spiral = MultiMeshInstance3D.new()
	spiral.multimesh = mm
	spinner.add_child(spiral)
	liquid_node = Kit.box3(stage, Vector3(2.6, 0.2, 0.2), C + Vector3(-2.2, 0.14, 0.2), Color("c4203a"))


func _stage_batido() -> void:
	Build.cyl(stage, 0.8, 0.5, C, Color("e8494f"), 0.65, 20)
	Build.cyl(stage, 0.16, 0.12, C + Vector3(0, 0.12, 0.72), Color("ffc928"))
	spinner = Node3D.new()
	stage.add_child(spinner)
	spinner.position = C + Vector3(0, 0.5, 0)
	liquid_node = _cyl(0.72, 1.2, C + Vector3(0, 1.12, 0), Color("fff6ea"), 0.75)
	var cols: Array[String] = ["e8494f", "ff6fae", "ffc928", "e8494f", "ff6fae", "ffc928", "e8494f", "35b96b"]
	for i: int in cols.size():
		var a: float = i * TAU / cols.size()
		var s := _ball(spinner, 0.17, Vector3(cos(a) * 0.62, 0.2 + (i % 4) * 0.26, sin(a) * 0.62), Color(cols[i]))
		slot_nodes.append(s)
	var glass := _cyl(0.8, 1.6, C + Vector3(0, 1.3, 0), Color("dff4ff"), 0.28)
	glass.name = "Glass"
	Build.cyl(stage, 0.84, 0.14, C + Vector3(0, 2.1, 0), Color("5d6679"), -1.0, 20)


func _spin_view() -> void:
	var k: float = clampf(job.turned / SpecialJob.TURNS, 0.0, 1.0)
	if spiral != null:
		spiral.multimesh.visible_instance_count = 4 + int(k * 126.0)
		liquid_node.scale.x = maxf(1.0 - k, 0.02)
		liquid_node.position.x = -0.9 - 1.3 * (1.0 - k)
	else:
		_paint(liquid_node, Color(Color("fff6ea").lerp(Color("ff8fbe"), k), 0.8))
		for n: Node3D in slot_nodes:
			n.scale = Vector3.ONE * (1.0 - k * 0.85)
	if job.pace > SpecialJob.SPIN_MAX and randf() < 0.12:
		burst(C + Vector3(0, 1.9 if id == "batido" else 0.4, 0), Color("ff8fbe") if id == "batido" else Color("c4203a"), 5)


func _draw_ring() -> void:
	if busy:
		return
	var c: Vector2 = sp(C + Vector3(0, 1.0 if id == "batido" else 0.1, 0))
	var r: float = 205.0
	hint.draw_arc(c, r, 0, TAU, 64, Color(1, 1, 1, 0.35), 26.0)
	var a0: float = job.turned * TAU
	for i: int in 3:
		var a: float = a0 + i * TAU / 3.0
		hint.draw_arc(c, r, a, a + 1.2, 20, Color("ffd21f"), 10.0)
		var p: Vector2 = c + Vector2.from_angle(a + 1.32) * r
		var d: Vector2 = Vector2.from_angle(a + 1.32 + PI / 2.0)
		var n: Vector2 = d.orthogonal()
		hint.draw_colored_polygon(PackedVector2Array([p + d * 22.0, p - d * 10.0 + n * 20.0, p - d * 10.0 - n * 20.0]), Color("ffd21f"))


# ---------------------------------------------------------------- soltar centrado
func _stage_helado() -> void:
	Build.cyl(stage, 0.5, 0.75, C, Color("bfeaf5"), 0.72, 20)
	Build.cyl(stage, 0.6, 0.25, C + Vector3(0, 0.25, 0), Color("3aa7c9"), 0.67, 20)
	Build.cyl(stage, 0.76, 0.08, C + Vector3(0, 0.72, 0), Color.WHITE, -1.0, 20)
	Kit.box3(stage, Vector3(3.8, 0.12, 0.2), C + Vector3(0, 3.35, 0), Color("8a94a8"))
	_hang()


func _stage_huevo() -> void:
	Build.cyl(stage, 0.42, 0.24, C, Color("e9c04a"), 0.5, 20)
	Kit.box3(stage, Vector3(3.8, 0.12, 0.2), C + Vector3(0, 3.35, 0), Color("8a94a8"))
	_hang()


## Pieza que cuelga de la guía. El origen queda en su base.
func _hang() -> void:
	hanging = Node3D.new()
	stage.add_child(hanging)
	hanging.position = Vector3(-1.7, C.y + 2.45, 0)
	hang_t = 0.0
	Kit.box3(hanging, Vector3(0.08, 0.5, 0.08), Vector3(0, 0.75, 0), Color("5d6679"))
	var i: int = job.drops.size()
	var body := Node3D.new()
	body.name = "Body"
	hanging.add_child(body)
	if id == "helado":
		_ball(body, 0.5, Vector3(0, 0.3, 0), Color(["ffeeb8", "ff8fbe", "a5ecc8"][i]))
	elif i == 2:
		for s: float in [-1.0, 1.0]:
			var b := _ball(body, 0.26, Vector3(s * 0.26, 0.12, 0), Color("e8494f"))
			b.scale = Vector3(1.0, 0.6, 0.4)
			b.rotation.z = s * 0.4
		_ball(body, 0.12, Vector3(0, 0.1, 0.05), Color("a3241b"))
	else:
		var half := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.72
		sm.height = 0.72
		sm.is_hemisphere = true
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color("6b3a1e")
		mt.roughness = 0.35
		sm.material = mt
		half.mesh = sm
		body.add_child(half)
		if i == 0:
			half.rotation.x = PI
			half.position.y = 0.72
		else:
			half.scale.y = 1.35
		Build.cyl(body, 0.735 if i == 0 else 0.66, 0.1, Vector3(0, 0.55 if i == 0 else 0.3, 0), Color("ff8fbe") if i == 0 else Color("ffc928"), -1.0, 24)


func _drop_piece() -> void:
	if busy or finished or paused or hanging == null:
		return
	var i: int = job.drops.size()
	var x: float = hanging.position.x
	var r: String = job.drop(x - last_x)
	var n: Node3D = hanging
	hanging = null
	n.get_child(0).queue_free()
	var y: float = C.y + (0.62 + i * 0.52 if id == "helado" else [0.2, 0.92, 1.88][i])
	var tw := n.create_tween()
	if r == "mal":
		tw.tween_property(n, "position", Vector3(x + signf(x - last_x) * 0.5, C.y + 0.1, 0.4), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(n, "rotation:z", -signf(x - last_x) * 1.4, 0.3)
	else:
		tw.tween_property(n, "position:y", y, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		last_x = x
	float_text({"perfecto": "¡Centrada!", "bien": "Vale", "mal": "¡Se cae!"}[r], r != "mal", Vector2(360, 470))
	_refresh()
	if job.stack_done():
		busy = true
		tw.tween_interval(0.25)
		tw.tween_callback(_finish_round)
	else:
		tw.tween_callback(_hang)


# ---------------------------------------------------------------- dos capas
const TUB_H: float = 1.7


func _stage_yogur() -> void:
	layer_nodes.append(_cyl(0.7, 1.0, C, Color("7b4fd0")))
	layer_nodes.append(_cyl(0.7, 1.0, C, Color("fdfdf8")))
	for i: int in 2:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.75
		tm.outer_radius = 0.84
		var gm := StandardMaterial3D.new()
		gm.albedo_color = Color("1fae4c")
		tm.material = gm
		ring.mesh = tm
		ring.position = C + Vector3(0, job.marks[i] * TUB_H + 0.05, 0)
		stage.add_child(ring)
	_cyl(0.76, TUB_H, C + Vector3(0, TUB_H / 2.0 + 0.05, 0), Color("dff4ff"), 0.3)
	Kit.box3(stage, Vector3(0.5, 0.4, 0.5), C + Vector3(0, 2.5, 0), Color("2f74d8"))
	Build.cyl(stage, 0.1, 0.3, C + Vector3(0, 2.05, 0), Color("c8cfdc"))
	Kit.m3("p_yogur", stage, C + Vector3(-2.0, 0.02, 0.2), 1.8, 0.3)
	Kit.m3("p_yogur", stage, C + Vector3(2.0, 0.02, 0.2), 1.8, -0.3)
	_layers_view()


func _layers_view() -> void:
	var a: float = job.levels[0]
	var b: float = maxf(job.levels[1] - a, 0.0) if job.layer > 0 else 0.0
	_layer(0, 0.0, a)
	_layer(1, a, b)
	_refresh()


func _layer(i: int, from: float, h: float) -> void:
	var n: MeshInstance3D = layer_nodes[i]
	n.visible = h > 0.002
	n.scale.y = maxf(h * TUB_H, 0.001)
	n.position.y = C.y + 0.05 + (from + h / 2.0) * TUB_H


# ---------------------------------------------------------------- copiar la ficha
func _build_tools() -> void:
	tools_row = Kit.hbox(12)
	var list: Array = TOOLS[id]
	for i: int in list.size():
		var col := Color(str(list[i][1]))
		var b := Kit.button(str(list[i][0]), col, 21, (700.0 - 12.0 * list.size()) / list.size(), 96)
		b.name = "Tool%d" % i
		if col.get_luminance() > 0.6:
			for c: String in ["font_color", "font_hover_color", "font_pressed_color"]:
				b.add_theme_color_override(c, Kit.NAVY)
			b.add_theme_constant_override("outline_size", 0)
		b.pressed.connect(_pick_tool.bind(i))
		tools_row.add_child(b)
	Kit.place(ui, tools_row, Vector2(10, screen_h() - 150))
	_pick_tool(0)


func _pick_tool(i: int) -> void:
	tool = i
	for k: int in tools_row.get_child_count():
		var b := tools_row.get_child(k) as Button
		var col := Color(str(TOOLS[id][k][1]))
		for st: String in ["normal", "hover", "focus"]:
			b.add_theme_stylebox_override(st, Kit.sb(col, 22, Kit.NAVY if k == i else col.darkened(0.3), 7 if k == i else 3, 6, 8))


func _stage_bombon() -> void:
	Kit.box3(stage, Vector3(3.9, 0.2, 2.8), C + Vector3(0, 0.05, 0.2), Color("1f6b43"))
	Kit.box3(stage, Vector3(3.6, 0.06, 2.5), C + Vector3(0, 0.17, 0.2), Color("fff0d8"))
	for i: int in 6:
		var p: Vector3 = C + Vector3(-1.15 + (i % 3) * 1.15, 0.2, -0.4 + (i / 3) * 1.2)
		slot_pos.append(p)
		Build.cyl(stage, 0.42, 0.34, p, Color("6b3a1e"), 0.34, 18)


func _stage_juego_mesa() -> void:
	Kit.box3(stage, Vector3(4.1, 0.3, 3.0), C + Vector3(0, 0.1, 0.2), Color("2f9e63"))
	for i: int in 6:
		var p: Vector3 = C + Vector3(-1.25 + (i % 3) * 1.25, 0.26, -0.45 + (i / 3) * 1.3)
		slot_pos.append(p)
		Kit.box3(stage, Vector3(1.1, 0.03, 1.15), p, Color("1d6b41"))


func _stage_muneca() -> void:
	Kit.box3(stage, Vector3(3.2, 0.05, 4.2), C + Vector3(0, 0.03, 0.4), Color("ffe3ef"))
	# Muñeca tumbada en la mesa: cabeza arriba
	var grey := Color("e3e6ee")
	var o: Vector3 = C + Vector3(0, 0.1, 0.4)
	var hair := _ball(stage, 0.78, o + Vector3(0, 0.12, -1.12), grey)
	hair.scale = Vector3(1.0, 0.4, 0.95)
	var face := _ball(stage, 0.55, o + Vector3(0, 0.3, -0.92), Color("ffd2ac"))
	face.scale = Vector3(1.0, 0.5, 0.95)
	for s: float in [-1.0, 1.0]:
		_ball(stage, 0.07, o + Vector3(s * 0.2, 0.56, -0.86), Color("1d2b5e"))
		var arm := Kit.box3(stage, Vector3(0.2, 0.2, 0.8), o + Vector3(s * 0.75, 0.12, 0.1), Color("ffd2ac"))
		arm.rotation.y = s * 0.6
		Kit.box3(stage, Vector3(0.22, 0.2, 0.6), o + Vector3(s * 0.25, 0.1, 1.2), Color("ffd2ac"))
	var dress := _prism(stage, [Vector2(-0.35, -0.4), Vector2(0.35, -0.4), Vector2(0.95, 0.95), Vector2(-0.95, 0.95)], 0.36, o, grey)
	var shoes := Node3D.new()
	stage.add_child(shoes)
	for s: float in [-1.0, 1.0]:
		Kit.box3(shoes, Vector3(0.34, 0.28, 0.32), o + Vector3(s * 0.26, 0.14, 1.6), grey)
	var bow := Node3D.new()
	stage.add_child(bow)
	for s: float in [-1.0, 1.0]:
		var b := _ball(bow, 0.26, o + Vector3(s * 0.26, 0.5, -1.55), grey)
		b.scale = Vector3(1.0, 0.5, 0.7)
	slot_nodes = [hair, dress, shoes, bow]
	slot_pos = [o + Vector3(-0.62, 0.3, -1.1), o + Vector3(0, 0.3, 0.4), o + Vector3(0, 0.2, 1.6), o + Vector3(0, 0.5, -1.55)]


func _tap_slot(p: Vector2) -> void:
	var best: int = -1
	var dist: float = 95.0
	for i: int in slot_pos.size():
		var d: float = p.distance_to(sp(slot_pos[i]))
		if d < dist:
			dist = d
			best = i
	if best < 0 or job.got[best] != -1:
		return
	if not job.put(best, tool):
		float_text("Mira la ficha", false, sp(slot_pos[best]) - Vector2(0, 50))
		return
	_fill_slot(best)
	Sfx.play("plop")
	Sfx.vibrate(20)
	burst(slot_pos[best] + Vector3(0, 0.4, 0), Color("fff26b"), 6)
	card.queue_redraw()
	if job.recipe_done():
		_finish_round()


func _fill_slot(i: int) -> void:
	var col := Color(str(TOOLS[id][job.got[i]][1]))
	var p: Vector3 = slot_pos[i]
	match id:
		"bombon":
			Build.cyl(stage, 0.36, 0.1, p + Vector3(0, 0.33, 0), col, 0.26, 18)
			_ball(stage, 0.12, p + Vector3(0, 0.46, 0), Color("4a2612"))
		"muneca":
			_paint(slot_nodes[i], col)
		_:
			match job.got[i]:
				0:
					Kit.box3(stage, Vector3(0.5, 0.5, 0.5), p + Vector3(0, 0.27, 0), Color.WHITE)
					for q: Vector2 in [Vector2.ZERO, Vector2(-0.14, -0.14), Vector2(0.14, 0.14)]:
						_ball(stage, 0.05, p + Vector3(q.x, 0.52, q.y), Color("1d2b5e"))
				3:
					for k: int in 4:
						var c := Kit.box3(stage, Vector3(0.55, 0.05, 0.8), p + Vector3(0, 0.05 + k * 0.06, 0), Color("ffc928") if k % 2 else Color.WHITE)
						c.rotation.y = -0.15 + k * 0.1
				_:
					Build.cyl(stage, 0.3, 0.3, p, col, 0.12, 16)
					_ball(stage, 0.2, p + Vector3(0, 0.42, 0), col)


## Ficha del pedido: lo que tiene que llevar cada hueco (los ya hechos llevan su visto).
func _draw_card() -> void:
	card.draw_string(Kit.font(), Vector2(4, 22), "FICHA", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("c25b00"))
	var n: int = job.want.size()
	for i: int in n:
		var col := Color(str(TOOLS[id][job.want[i]][1]))
		var p := Vector2(110.0 + (i % 3) * 72.0, 34.0 + (i / 3) * 62.0)
		if id == "muneca":
			p = Vector2(30.0 + (i % 2) * 150.0, 54.0 + (i / 2) * 50.0)
			card.draw_string(Kit.font(), p + Vector2(28, 8), DOLL_PARTS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Kit.NAVY)
		if id == "juego_mesa" and job.want[i] in [0, 3]:
			var s := Vector2(40, 40) if job.want[i] == 0 else Vector2(32, 46)
			card.draw_style_box(Kit.sb(col, 7, Kit.NAVY, 3, 0, 0), Rect2(p - s / 2.0, s))
			if job.want[i] == 0:
				for q: float in [-9.0, 0.0, 9.0]:
					card.draw_circle(p + Vector2(q, q), 4.0, Kit.NAVY)
		else:
			card.draw_circle(p, 23.0, Kit.NAVY)
			card.draw_circle(p, 19.5, col)
		if job.got[i] != -1:
			card.draw_polyline(PackedVector2Array([p + Vector2(-9, 0), p + Vector2(-2, 8), p + Vector2(11, -9)]), Color("0f7a35"), 6.0)


# ---------------------------------------------------------------- encajar piezas
func _stage_puzle() -> void:
	Kit.box3(stage, Vector3(2.7, 0.06, 2.7), C + Vector3(0, 0.02, -0.35), Color("fff8e6"))
	for i: int in 4:
		var col := Color(PUZZLE_COLORS[i])
		var x: float = -1.0 if i % 2 == 0 else 1.0
		var z: float = -1.0 if i < 2 else 1.0
		var target: Vector3 = C + Vector3(x * 0.61, 0.07, -0.35 + z * 0.61)
		Kit.box3(stage, Vector3(1.18, 0.03, 1.18), target, col.darkened(0.4))
		_part(func(n: Node3D) -> void:
			Kit.box3(n, Vector3(1.16, 0.16, 1.16), Vector3(0, 0.08, 0), col)
			# Cuarto de círculo con el centro en la esquina interior del puzle
			var pts: Array[Vector2] = [Vector2(-x * 0.58, -z * 0.58)]
			for k: int in 9:
				var a: float = k / 8.0 * PI / 2.0
				pts.append(pts[0] + Vector2(x * cos(a), z * sin(a)) * 0.95)
			_prism(n, pts, 0.03, Vector3(0, 0.16, 0), Color.WHITE)
			var inner: Array[Vector2] = [pts[0]]
			for k: int in 9:
				var a: float = k / 8.0 * PI / 2.0
				inner.append(pts[0] + Vector2(x * cos(a), z * sin(a)) * 0.5)
			_prism(n, inner, 0.04, Vector3(0, 0.17, 0), col.darkened(0.35)), target, 4, i)


func _stage_maqueta() -> void:
	Kit.box3(stage, Vector3(3.8, 0.06, 3.0), C + Vector3(0, 0.02, -0.35), Color("2f5fb8"))
	# [centro, tamaño, color, simetría]: fuselaje, alas, cola y morro
	var defs: Array = [[Vector2(0, -0.35), Vector2(0.5, 2.1), "f2f5fa", 2], [Vector2(0, -0.1), Vector2(3.2, 0.6), "e8494f", 2],
			[Vector2(0, -1.45), Vector2(1.4, 0.38), "ffc928", 2], [Vector2(0, 0.92), Vector2(0.9, 0.16), "5d6679", 2]]
	for i: int in 4:
		var d: Array = defs[i]
		var size: Vector2 = d[1]
		var target: Vector3 = C + Vector3((d[0] as Vector2).x, 0.07 + (0.14 if i == 1 else 0.0), (d[0] as Vector2).y)
		Kit.box3(stage, Vector3(size.x + 0.08, 0.02, size.y + 0.08), Vector3(target.x, C.y + 0.06 + i * 0.003, target.z), Color("9cc4ff").darkened(0.08 * i))
		_part(func(n: Node3D) -> void:
			Kit.box3(n, Vector3(size.x, 0.18, size.y), Vector3(0, 0.09, 0), Color(str(d[2])))
			if i == 0:
				_ball(n, 0.22, Vector3(0, 0.2, 0.35), Color("7fc8ff"))
			elif i == 1:
				for s: float in [-1.0, 1.0]:
					Build.cyl(n, 0.18, 0.03, Vector3(s * 1.15, 0.18, 0), Color.WHITE)
			elif i == 3:
				_ball(n, 0.13, Vector3(0, 0.12, 0), Color("ffc928")), target, int(d[3]), i)


## Pieza suelta en la bandeja de abajo, girada al azar.
func _part(builder: Callable, target: Vector3, sym: int, i: int) -> void:
	var n := Node3D.new()
	stage.add_child(n)
	builder.call(n)
	var k: int = (i * 3 + job.index) % 4 if id == "puzle" else i
	var home := Vector3(-2.0 + k * 1.33, C.y + 0.1, 2.3)
	n.position = home
	n.scale = Vector3.ONE * (0.95 if id == "puzle" else 0.62)
	n.rotation.y = -job.turns[i] * PI / 2.0
	parts.append({"node": n, "home": home, "target": target, "sym": sym})


func _part_at(p: Vector2) -> int:
	var best: int = -1
	var dist: float = 90.0
	for i: int in parts.size():
		if not job.fitted[i]:
			var d: float = p.distance_to(sp((parts[i]["node"] as Node3D).position))
			if d < dist:
				dist = d
				best = i
	return best


func _drop_part(i: int) -> void:
	var pt: Dictionary = parts[i]
	var n: Node3D = pt["node"]
	var t: Vector3 = pt["target"]
	var near: bool = Vector2(n.position.x - t.x, n.position.z - t.z).length() < 0.6
	var on_board: bool = n.position.z < 1.35
	if not on_board:
		_send_home(i)
		return
	match job.fit(i, near, int(pt["sym"])):
		"ok":
			n.create_tween().tween_property(n, "position", t, 0.12)
			n.scale = Vector3.ONE
			bounce(n)
			Sfx.play("plop")
			burst(t + Vector3(0, 0.4, 0), Color("fff26b"), 8)
			_refresh()
			if job.jigsaw_done():
				_finish_round()
		"gira":
			float_text("Gírala", false, sp(t))
			_send_home(i)
		_:
			float_text("Ahí no va", false, sp(n.position))
			_send_home(i)


func _send_home(i: int) -> void:
	var n: Node3D = parts[i]["node"]
	n.create_tween().tween_property(n, "position", parts[i]["home"], 0.2)
	n.create_tween().tween_property(n, "scale", Vector3.ONE * (0.95 if id == "puzle" else 0.62), 0.2)


# ---------------------------------------------------------------- toques
func _unhandled_input(e: InputEvent) -> void:
	if finished or paused or busy:
		return
	var tc := e as InputEventScreenTouch
	if tc != null and tc.index == 0:
		if game == "recipe" and tc.pressed:
			_tap_slot(tc.position)
		elif game == "spin":
			touching = tc.pressed
			last_angle = _finger_angle(tc.position)
		elif game == "jigsaw":
			if tc.pressed:
				press_pos = tc.position
				drag = _part_at(tc.position)
			elif drag >= 0:
				var i: int = drag
				drag = -1
				if tc.position.distance_to(press_pos) < 18.0:
					job.turn(i)
					Sfx.play("tap")
					var n: Node3D = parts[i]["node"]
					_send_home(i)
					n.create_tween().tween_property(n, "rotation:y", n.rotation.y - PI / 2.0 if absf(fposmod(n.rotation.y, PI / 2.0)) < 0.01 else -job.turns[i] * PI / 2.0, 0.14)
				else:
					_drop_part(i)
		return
	var d := e as InputEventScreenDrag
	if d == null or d.index != 0:
		return
	if game == "spin" and touching:
		var a: float = _finger_angle(d.position)
		turned_now += -wrapf(a - last_angle, -PI, PI)
		last_angle = a
	elif game == "jigsaw" and drag >= 0:
		var n: Node3D = parts[drag]["node"]
		n.scale = Vector3.ONE
		n.position = plane_point(d.position - Vector2(0, 40), C.y + 0.4)


func _finger_angle(p: Vector2) -> float:
	return (p - sp(C + Vector3(0, 1.0 if id == "batido" else 0.1, 0))).angle()


# ---------------------------------------------------------------- utilidades
func _draw_gauge() -> void:
	match game:
		"balance":
			var on: bool = job.in_band()
			draw_meter(gauge, job.v, job.center - SpecialJob.BAND, job.center + SpecialJob.BAND, -1.0, Color("ffb02e") if on else Color("ff5a3c"))
		"spin":
			var top: float = 2.6
			draw_meter(gauge, job.pace / top, SpecialJob.SPIN_MIN / top, SpecialJob.SPIN_MAX / top, -1.0, Color("4aa8ff"))
		"layers":
			var i: int = mini(job.layer, 1)
			draw_meter(gauge, job.levels[i], job.marks[i] - SpecialJob.LAYER_GOOD, job.marks[i] + SpecialJob.LAYER_GOOD, job.marks[i], Color("9a6bf0") if i == 0 else Color("f4f1e4"))


func _cyl(r: float, h: float, pos: Vector3, col: Color, alpha: float = 1.0) -> MeshInstance3D:
	var mi: MeshInstance3D = Build.cyl(stage, r, h, pos - Vector3(0, h / 2.0, 0), Color(col, alpha), -1.0, 24)
	if alpha < 1.0:
		(mi.mesh.surface_get_material(0) as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mi


func _ball(parent: Node, r: float, pos: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 18
	sm.rings = 9
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.45
	sm.material = m
	mi.mesh = sm
	mi.position = pos
	parent.add_child(mi)
	return mi


## Pieza plana con la forma `pts` (x, z) y la altura `h`.
func _prism(parent: Node, pts: Array, h: float, pos: Vector3, col: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = pts.size()
	# Las caras tienen que quedar hacia arriba: orden de los puntos siempre igual
	if ((pts[1] as Vector2) - (pts[0] as Vector2)).cross((pts[2] as Vector2) - (pts[0] as Vector2)) < 0.0:
		pts = pts.duplicate()
		pts.reverse()
	for i: int in range(1, n - 1):
		for p: Vector2 in [pts[0], pts[i], pts[i + 1]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x, h, p.y))
	for i: int in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		var out := Vector3(b.y - a.y, 0, a.x - b.x).normalized()
		for v: Vector3 in [Vector3(a.x, 0, a.y), Vector3(a.x, h, a.y), Vector3(b.x, h, b.y), Vector3(a.x, 0, a.y), Vector3(b.x, h, b.y), Vector3(b.x, 0, b.y)]:
			st.set_normal(out)
			st.add_vertex(v)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.position = pos
	parent.add_child(mi)
	return mi


func _paint(n: Node, col: Color) -> void:
	var mi := n as MeshInstance3D
	if mi != null and mi.mesh != null:
		(mi.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = col
	for c: Node in n.get_children():
		_paint(c, col)


# ---------------------------------------------------------------- resultado
func _made() -> Array[int]:
	var out: Array[int] = []
	out.resize(Catalog.products(type_id).size())
	out.fill(0)
	out[make_kind] = made
	return out


func results() -> Dictionary:
	var lines: Array[String] = ["%s: %d unidades" % [product(make_kind)["name"], made if from_factory else job.good * per_round],
			"Tandas buenas: %d de %d · perfectas: %d" % [job.good, job.rounds, job.perfect]]
	if from_factory:
		lines.append_array(company.finish_production(f, used, _made(), job.stars())["lines"])
	return {"stars": job.stars(), "lines": lines}


func exit_note() -> String:
	return "Lo que ya hayas fabricado se guarda." if from_factory else "Se pierde lo que lleves en esta partida."


func abandon() -> void:
	if from_factory and used > 0:
		company.apply_production(f, used, _made())
