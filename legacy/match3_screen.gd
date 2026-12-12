# Puzle tres en raya guardado (fuera del juego por decisión de diseño).
extends Screen
## Partida de un puesto de clasificación. La lógica está en PuzzleSession/MatchBoard.

const NONE := Vector2i(-1, -1)
const BINS: Array[String] = ["red", "blue", "yellow", "green"]
const Y: float = 1.6

var puesto: int = 0
var session: PuzzleSession
var nodes: Dictionary = {}
var chutes: Array[Node3D] = []
var busy: bool = false
var ended: bool = false
var selected: Vector2i = NONE
var _press_cell: Vector2i = NONE
var _press_pos: Vector2 = Vector2.ZERO
var _timer: Label
var _moves: Label
var _counts: Array[Label] = []
var _bar: Bar
var _hint_b: Button
var _shuffle_b: Button
var _bounce: Tween


func title() -> String:
	return "PUESTO %d" % (puesto + 1)


func build() -> void:
	session = company.new_session()
	Build.hall(self)
	Kit.m3("board_hazard", self)
	for k: int in 4:
		chutes.append(Kit.m3("chute_" + BINS[k], self, Vector3(-2.7 + k * 1.8, 0, 4.55)))
	_spawn_all(false)
	cam = Kit.camera(self, Vector3(0, 15.5, 10.2), Vector3(0, 0.6, 1.25), 37.0)
	top_bar()
	_hud()


func _hud() -> void:
	var obj := Kit.panel(Kit.WHITE, 22, 6, 12)
	var col := Kit.vbox(8)
	col.add_child(Kit.text("Clasifica la mercancía en su contenedor", 24, Kit.NAVY))
	var row := Kit.hbox(10)
	_bar = Bar.new(430, 24, Color("ffbe1f"), true)
	row.add_child(_bar)
	row.add_child(Kit.icon("timer", 34))
	_timer = Kit.text("2:00", 26, Kit.NAVY)
	_timer.custom_minimum_size = Vector2(70, 0)
	row.add_child(_timer)
	col.add_child(row)
	obj.add_child(col)
	Kit.place(ui, obj, Vector2(70, 124), Vector2(580, 0))
	var cnt := Kit.panel(Kit.WHITE, 20, 6, 10)
	var r := Kit.hbox(14)
	var c0 := Kit.vbox(-6)
	c0.add_child(Kit.text("Movimientos", 18, Kit.NAVY))
	_moves = Kit.text("", 40, Kit.NAVY)
	c0.add_child(_moves)
	r.add_child(c0)
	for k: int in 4:
		var c := Kit.vbox(-4)
		c.add_child(Kit.thumb(str(Catalog.product(k)["model"]), 50))
		var l := Kit.text("", 20, Kit.NAVY)
		_counts.append(l)
		c.add_child(l)
		r.add_child(c)
	cnt.add_child(r)
	Kit.place(ui, cnt, Vector2(0, 232))
	cnt.reset_size()
	cnt.position.x = (720 - cnt.get_combined_minimum_size().x) / 2.0
	var tools := Kit.hbox(14)
	var exit := Kit.button("SALIR", Kit.BLUE, 24, 180, 80)
	exit.name = "Exit"
	exit.pressed.connect(func() -> void:
		if not ended:
			_finish("Has salido del puesto"))
	tools.add_child(exit)
	_hint_b = Kit.button("", Color("ffb020"), 24, 200, 80)
	_hint_b.name = "Hint"
	_hint_b.pressed.connect(_hint)
	tools.add_child(_hint_b)
	_shuffle_b = Kit.button("", Kit.BLUE, 24, 220, 80)
	_shuffle_b.name = "Shuffle"
	_shuffle_b.pressed.connect(_shuffle)
	tools.add_child(_shuffle_b)
	Kit.place(ui, tools, Vector2(0, screen_h() - 120))
	tools.reset_size()
	tools.position.x = (720 - tools.get_combined_minimum_size().x) / 2.0
	_update_hud()


func _update_hud() -> void:
	_moves.text = str(session.moves_left)
	for k: int in 4:
		_counts[k].text = "%d/%d" % [mini(session.sorted[k], session.targets[k]), session.targets[k]]
		_counts[k].label_settings.font_color = Color("2a8a3a") if session.sorted[k] >= session.targets[k] else Kit.NAVY
	var done: int = 0
	var goal: int = 0
	for k: int in 4:
		done += mini(session.sorted[k], session.targets[k])
		goal += session.targets[k]
	_bar.value = float(done) / float(goal)
	_hint_b.text = "PISTA ×%d" % session.hints
	_hint_b.disabled = session.hints <= 0
	_shuffle_b.text = "MEZCLAR ×%d" % session.shuffles
	_shuffle_b.disabled = session.shuffles <= 0


func _process(delta: float) -> void:
	if ended:
		return
	session.time_left = maxf(0.0, session.time_left - delta)
	var t: int = int(ceil(session.time_left))
	_timer.text = "%d:%02d" % [t / 60, t % 60]
	_timer.label_settings.font_color = Kit.RED if t <= 15 else Kit.NAVY
	if session.time_left <= 0.0 and not busy:
		_finish("¡Se acabó el tiempo!")


# ---------------------------------------------------------------- piezas
func cell_pos(c: Vector2i) -> Vector3:
	return Vector3(c.x - 3, Y, c.y - 3)


func _model(kind: int) -> String:
	return "bomb" if kind == MatchBoard.BOMB else str(Catalog.product(kind)["model"])


func _spawn(c: Vector2i, kind: int, from: Vector3) -> Node3D:
	var n: Node3D = Kit.m3(_model(kind), self, from, 1.0, randf_range(-0.2, 0.2))
	n.set_meta("kind", kind)
	nodes[c] = n
	return n


func _spawn_all(animated: bool) -> void:
	for n: Node3D in nodes.values():
		n.queue_free()
	nodes.clear()
	for y: int in MatchBoard.SIZE:
		for x: int in MatchBoard.SIZE:
			var c := Vector2i(x, y)
			var n: Node3D = _spawn(c, session.board.kind_at(c), cell_pos(c))
			if animated:
				n.scale = Vector3.ONE * 0.1
				n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.25).set_delay((x + y) * 0.02).set_trans(Tween.TRANS_BACK)


# ---------------------------------------------------------------- entrada táctil
func _cell_at(p: Vector2) -> Vector2i:
	var best: Vector2i = NONE
	var dist: float = 56.0
	for y: int in MatchBoard.SIZE:
		for x: int in MatchBoard.SIZE:
			var d: float = p.distance_to(sp(cell_pos(Vector2i(x, y)) + Vector3(0, 0.25, 0)))
			if d < dist:
				dist = d
				best = Vector2i(x, y)
	return best


func _unhandled_input(e: InputEvent) -> void:
	if busy or ended:
		return
	var touch := e as InputEventScreenTouch
	if touch != null and touch.index == 0:
		if touch.pressed:
			_press_cell = _cell_at(touch.position)
			_press_pos = touch.position
		else:
			if _press_cell != NONE and touch.position.distance_to(_press_pos) < 28.0:
				_tap(_press_cell)
			_press_cell = NONE
		return
	var drag := e as InputEventScreenDrag
	if drag != null and drag.index == 0 and _press_cell != NONE:
		var d: Vector2 = drag.position - _press_pos
		if d.length() > 36.0:
			var dir := Vector2i(signi(int(d.x)), 0) if absf(d.x) > absf(d.y) else Vector2i(0, signi(int(d.y)))
			var a: Vector2i = _press_cell
			_press_cell = NONE
			_select(NONE)
			_attempt(a, a + dir)


func _tap(c: Vector2i) -> void:
	if selected == NONE:
		_select(c)
	elif absi(selected.x - c.x) + absi(selected.y - c.y) == 1:
		var a: Vector2i = selected
		_select(NONE)
		_attempt(a, c)
	else:
		_select(NONE if c == selected else c)


func _select(c: Vector2i) -> void:
	if _bounce != null:
		_bounce.kill()
	if selected != NONE and nodes.has(selected):
		(nodes[selected] as Node3D).position = cell_pos(selected)
	selected = c
	if c != NONE:
		var n: Node3D = nodes[c]
		_bounce = n.create_tween().set_loops()
		_bounce.tween_property(n, "position:y", Y + 0.35, 0.25).set_trans(Tween.TRANS_SINE)
		_bounce.tween_property(n, "position:y", Y + 0.1, 0.25).set_trans(Tween.TRANS_SINE)


# ---------------------------------------------------------------- jugadas
func _attempt(a: Vector2i, b: Vector2i) -> void:
	if not session.board.inside(b) or not nodes.has(a) or not nodes.has(b):
		return
	busy = true
	var na: Node3D = nodes[a]
	var nb: Node3D = nodes[b]
	var tw := create_tween().set_parallel()
	tw.tween_property(na, "position", cell_pos(b), 0.14)
	tw.tween_property(nb, "position", cell_pos(a), 0.14)
	await tw.finished
	var steps: Array = session.board.try_swap(a, b)
	if steps.is_empty():
		var back := create_tween().set_parallel()
		back.tween_property(na, "position", cell_pos(a), 0.16).set_trans(Tween.TRANS_BACK)
		back.tween_property(nb, "position", cell_pos(b), 0.16).set_trans(Tween.TRANS_BACK)
		await back.finished
		busy = false
		return
	nodes[a] = nb
	nodes[b] = na
	session.moves_left -= 1
	for i: int in steps.size():
		await _play_step(steps[i], i)
	_update_hud()
	busy = false
	if session.is_over():
		_finish("")


func _play_step(step: Dictionary, index: int) -> void:
	if step.get("shuffled", false):
		_pop_text("¡Sin jugadas! Mezclando")
		await get_tree().create_timer(0.4).timeout
		_spawn_all(true)
		await get_tree().create_timer(0.5).timeout
		return
	session.apply(step)
	var exploded: bool = false
	for r: Dictionary in step["removed"]:
		var c: Vector2i = r["cell"]
		if not nodes.has(c):
			continue
		var n: Node3D = nodes[c]
		nodes.erase(c)
		var k: int = r["kind"]
		if k == MatchBoard.BOMB:
			exploded = true
			_burst(n.position + Vector3(0, 0.5, 0), Color("ff8a2a"), 26)
			n.queue_free()
		else:
			_fly(n, k)
	if exploded:
		_pop_text("¡BOOM!")
		Input.vibrate_handheld(80)
	elif index >= 1:
		_pop_text("¡COMBO x%d!" % (index + 1))
	_update_hud()
	await get_tree().create_timer(0.38).timeout
	var bomb: Vector2i = step["bomb"]
	if bomb != NONE and nodes.has(bomb):
		(nodes[bomb] as Node3D).queue_free()
		var bn: Node3D = _spawn(bomb, MatchBoard.BOMB, cell_pos(bomb))
		bn.scale = Vector3.ONE * 0.2
		bn.create_tween().tween_property(bn, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK)
		_pop_text("¡Bomba creada!")
	var moved: Dictionary = {}
	for m: Dictionary in step["moves"]:
		var from: Vector2i = m["from"]
		if nodes.has(from):
			moved[m["to"]] = nodes[from]
			nodes.erase(from)
	var tw := create_tween().set_parallel()
	var any: bool = false
	for to: Vector2i in moved:
		nodes[to] = moved[to]
		tw.tween_property(moved[to], "position", cell_pos(to), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		any = true
	for s: Dictionary in step["spawned"]:
		var c: Vector2i = s["cell"]
		var start: Vector3 = cell_pos(Vector2i(c.x, int(s["from_row"]))) + Vector3(0, 0.8, 0)
		var n: Node3D = _spawn(c, int(s["kind"]), start)
		tw.tween_property(n, "position", cell_pos(c), 0.26).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		any = true
	if any:
		await tw.finished
	else:
		tw.kill()


func _fly(n: Node3D, kind: int) -> void:
	var start: Vector3 = n.position
	var end: Vector3 = chutes[kind].position + Vector3(0, 1.25, 0)
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * 1.25, 0.08)
	tw.tween_method(func(t: float) -> void:
		n.position = start.lerp(end, t) + Vector3(0, sin(t * PI) * 1.6, 0)
		n.rotation.y = t * TAU
		n.scale = Vector3.ONE * lerpf(1.25, 0.55, t)
	, 0.0, 1.0, 0.36)
	tw.tween_callback(func() -> void:
		_squash(chutes[kind])
		n.queue_free())
	_burst(start + Vector3(0, 0.4, 0), Color("fff26b"), 8)


func _squash(n: Node3D) -> void:
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3(1.06, 0.92, 1.06), 0.06)
	tw.tween_property(n, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _burst(at: Vector3, color: Color, amount: int) -> void:
	var p := CPUParticles3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.06
	mesh.height = 0.12
	mesh.radial_segments = 6
	mesh.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = m
	p.mesh = mesh
	p.amount = amount
	p.lifetime = 0.5
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 4.0
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(0.9).timeout.connect(p.queue_free)


func _pop_text(t: String) -> void:
	var l := Kit.text(t, 50, Color("ffe14a"), 14, Color("b4520c"))
	ui.add_child(l)
	l.reset_size()
	var s: Vector2 = l.get_combined_minimum_size()
	l.position = Vector2(360 - s.x / 2.0, 470)
	l.pivot_offset = s / 2.0
	l.rotation_degrees = -7.0
	l.scale = Vector2.ONE * 0.3
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(0.5)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)


func _hint() -> void:
	if busy or ended or session.hints <= 0:
		return
	var h: Array[Vector2i] = session.board.hint()
	if h.size() != 2:
		return
	session.hints -= 1
	_update_hud()
	for c: Vector2i in h:
		var n: Node3D = nodes[c]
		var tw := n.create_tween().set_loops(3)
		tw.tween_property(n, "scale", Vector3.ONE * 1.3, 0.2)
		tw.tween_property(n, "scale", Vector3.ONE, 0.2)


func _shuffle() -> void:
	if busy or ended or session.shuffles <= 0:
		return
	session.shuffles -= 1
	_select(NONE)
	session.board.fill()
	_spawn_all(true)
	_update_hud()


# ---------------------------------------------------------------- final
func _finish(reason: String) -> void:
	if ended:
		return
	ended = true
	_select(NONE)
	var won: bool = session.targets_met()
	var r: Dictionary = company.finish_puzzle(session)
	await get_tree().create_timer(0.5).timeout
	var col := Kit.modal(ui, "¡PUESTO COMPLETADO!" if won else (reason if reason != "" else "Sin movimientos"))
	var stars := StarRow.new(56.0)
	stars.filled = int(r["stars"])
	col.add_child(stars)
	col.add_child(Kit.text("Clasificadas: %d de %d unidades al almacén" % [int(r["units"]), company.task_size()], 26, Kit.NAVY))
	var rew := Kit.hbox(18)
	rew.add_child(Kit.text("+%d exp" % int(r["xp"]), 28, Color("2a8a3a")))
	if int(r["coins"]) > 0:
		rew.add_child(Kit.icon("coin", 36))
		rew.add_child(Kit.text("+%d" % int(r["coins"]), 28, Kit.NAVY))
	col.add_child(rew)
	var row := Kit.hbox(14)
	var back := Kit.button("A LA FÁBRICA", Kit.BLUE, 24, 250, 76)
	back.name = "Back"
	back.pressed.connect(func() -> void: app.show_factory())
	row.add_child(back)
	var again := Kit.button("OTRA VEZ", Kit.ORANGE, 24, 220, 76)
	again.name = "Again"
	again.disabled = not company.can_play(puesto)
	again.pressed.connect(func() -> void: app.show_puzzle(puesto))
	row.add_child(again)
	col.add_child(row)
	if not company.can_play(puesto):
		col.add_child(Kit.text("Compra mercancía para seguir jugando", 18, Color("5a648c")))
