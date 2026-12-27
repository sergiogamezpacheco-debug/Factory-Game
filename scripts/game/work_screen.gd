class_name WorkScreen
extends MinigameScreen
## Base de los minijuegos de las siete fábricas nuevas: una pieza por ronda, su producto y sus unidades, y lo que se guarda al salir.

const TABLE: Dictionary = {"limpieza": ["7fc4bd", "a9e0da"], "papeleria": ["b98352", "d9a870"], "textil": ["c4849c", "e3adc0"], "quimica": ["7a68a8", "a294cc"],
	"metalurgia": ["5d6679", "8a94a8"], "electronica": ["4f8f68", "7fbf98"], "tecnologia": ["5a7ab0", "8fabd8"]}

var job: WorkJob
## [[producto, unidades], …]
var plan: Array = []
var made: Array[int] = []
var used: int = 0
var hint_l: Label
var card_v: VBoxContainer
var ticket: Control
## Se puede tocar: la pieza está en su sitio.
var live: bool = false
var rng := RandomNumberGenerator.new()


# ---------------------------------------------------------------- lo que dice cada minijuego
func trade() -> String:
	return ""


func finishing() -> bool:
	return false


func rounds_max() -> int:
	return 4


func per_piece() -> int:
	return int(company.finish_cfg()["per_piece"]) if finishing() else int(Catalog.data()["work"]["units"])


func scene() -> void:
	pass


func controls() -> void:
	pass


## Empieza la ronda: `live = true` cuando se pueda tocar.
func begin() -> void:
	pass


## Quita lo de la ronda anterior.
func clear() -> void:
	pass


# ---------------------------------------------------------------- común
func section() -> String:
	return "Acabado" if finishing() else "Producción"


func can_retry() -> bool:
	if not from_factory:
		return true
	return company.can_play(f, "acabado") if finishing() else int(f["stock"]) >= 1


func kind() -> int:
	return int(plan[mini(job.round_i, plan.size() - 1)][0])


func pcol() -> Color:
	return Color(str(product(kind())["color"]))


func setup_world() -> void:
	if type_id != trade():
		type_id = trade()
		kinds.assign(range(Catalog.products(type_id).size()))
	rng.seed = randi()
	time_left = float(Catalog.data()["work"]["time"])
	made.resize(Catalog.products(type_id).size())
	made.fill(0)
	var per: int = per_piece()
	if finishing():
		if from_factory:
			for e: Array in company.finish_queue(f):
				var left: int = int(e[1])
				while left > 0 and plan.size() < rounds_max():
					plan.append([int(e[0]), mini(per, left)])
					left -= per
		else:
			for i: int in rounds_max():
				plan.append([i % 4, per])
	else:
		var n: int = clampi(ceili(int(f["stock"]) / float(per)), 1, rounds_max()) if from_factory else rounds_max()
		var left: int = int(f["stock"]) if from_factory else n * per
		var pool: Array[int] = open_kinds()
		var so_far: Array[int] = []
		so_far.resize(made.size())
		so_far.fill(0)
		for i: int in n:
			var k: int = make_kind
			if k < 0:
				k = company.needed_kind(f, so_far, pool) if from_factory else pool[i % pool.size()]
				if k < 0:
					k = pool[randi() % pool.size()]
			var u: int = mini(per, left)
			left -= u
			so_far[k] += u
			plan.append([k, u])
	if plan.is_empty():
		plan.append([0, 0])
	job = WorkJob.new(plan.size())
	Kit.world(self, Color("bcd0ea"), Color("d8e0f0"))
	for l: Node in get_children():
		if l is DirectionalLight3D:
			(l as DirectionalLight3D).light_energy *= 0.74
		elif l is WorldEnvironment:
			(l as WorldEnvironment).environment.ambient_light_energy *= 0.8
	backdrop()
	scene()


func table(top: float = 0.95) -> void:
	var c: Array = TABLE[trade()]
	Build.slab(self, Vector3(6.6, top - 0.1, 4.6), Vector3(0, 0, 0.7), Color(str(c[0])))
	Build.slab(self, Vector3(6.8, 0.1, 4.8), Vector3(0, top - 0.1, 0.7), Color(str(c[1])))


func setup_ui() -> void:
	ticket = Control.new()
	ticket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(ticket)
	var card := Kit.panel(Color(1, 1, 1, 0.97), 24, 5, 14)
	card_v = Kit.vbox(10)
	hint_l = Kit.text("", 24, Color("c25b00"))
	hint_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_l.custom_minimum_size = Vector2(640, 0)
	card_v.add_child(hint_l)
	controls()
	card.add_child(card_v)
	Kit.place(ui, card, Vector2(18, 0), Vector2(684, 0))
	card.reset_size()
	card.position.y = screen_h() - 18.0 - card.get_combined_minimum_size().y
	card.resized.connect(func() -> void: card.position.y = screen_h() - 18.0 - card.size.y)
	_next()


func _next() -> void:
	for c: Node in ticket.get_children():
		ticket.remove_child(c)
		c.queue_free()
	var p := Kit.panel(Color.WHITE, 18, 5, 6, Kit.ORANGE, 4)
	var row := Kit.hbox(8)
	row.add_child(Kit.thumb(model(kind()), 58))
	row.add_child(Kit.text("%d de %d" % [job.round_i + 1, job.rounds], 22, Kit.NAVY))
	p.add_child(row)
	ticket.add_child(p)
	p.reset_size()
	ticket.position = Vector2(14, 234)
	begin()


## Cierra la pieza con su nota y pasa a la siguiente.
func close(res: String, at: Vector2 = Vector2(360, 430), words: Array = ["¡Perfecto!", "Bien", "Estropeado"]) -> void:
	live = false
	Sfx.loop(false)
	var i: int = job.round_i
	job.finish(res)
	used += int(plan[i][1])
	if res != "mal":
		Company.add_at(made, int(plan[i][0]), int(plan[i][1]))
	float_text(str(words[["perfecto", "bien", "mal"].find(res)]), res != "mal", at)
	set_progress(float(job.round_i) / job.rounds)
	await get_tree().create_timer(0.9).timeout
	if finished or not is_inside_tree():
		return
	clear()
	if job.done():
		end_game("¡Trabajo terminado!")
	else:
		_next()


func results() -> Dictionary:
	live = false
	Sfx.loop(false)
	var st: int = job.stars()
	var lines: Array[String] = ["Piezas buenas: %d de %d" % [job.good, job.rounds], "Perfectas: %d" % job.perfect]
	if from_factory:
		if finishing():
			lines.append_array(company.finish_finishing(f, made, st)["lines"])
		else:
			lines.append_array(company.finish_production(f, used, made, st)["lines"])
	return {"stars": st, "lines": lines}


func exit_note() -> String:
	return "Las piezas ya terminadas se guardan, pero no hay recompensa." if from_factory else super.exit_note()


func abandon() -> void:
	if not from_factory:
		return
	if finishing():
		company.apply_finishing(f, made)
	elif used > 0:
		company.apply_production(f, used, made)


# ---------------------------------------------------------------- piezas de interfaz
## Botón grande que se mantiene pulsado.
func hold_btn(n: String, t: String, col: Color, cb: Callable, w: float = 0.0) -> Button:
	var b := Kit.button(t, col, 24, w, 100)
	b.name = n
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.button_down.connect(func() -> void: cb.call(true))
	b.button_up.connect(func() -> void: cb.call(false))
	return b


## Lienzo a pantalla completa por debajo de las tarjetas.
func canvas(draw: Callable) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void: draw.call(c))
	ui.add_child(c)
	ui.move_child(c, 0)
	return c


func meter(at: Vector2, size: Vector2, draw: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void: draw.call(c))
	Kit.place(ui, c, at, size)
	return c


static func glass(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.15
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func glow(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func slab(p: Node, size: Vector3, at: Vector3, col: String) -> MeshInstance3D:
	return Build.slab(p, size, at, Color(col))


func cyl(p: Node, r: float, h: float, at: Vector3, col: String, top: float = -1.0, seg: int = 20) -> MeshInstance3D:
	return Build.cyl(p, r, h, at, Color(col), top, seg)


func group(at: Vector3) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = at
	return n


func slide(n: Node3D, from: Vector3, to: Vector3, t: float = 0.35, done: Callable = Callable()) -> void:
	n.position = from
	var tw := n.create_tween()
	tw.tween_property(n, "position", to, t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if done.is_valid():
		tw.tween_callback(done)


func _touch(e: InputEvent) -> InputEventScreenTouch:
	return e as InputEventScreenTouch if live and not finished and not paused else null
