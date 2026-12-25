class_name BouquetScreen
extends MinigameScreen
## Ramos: pon las flores del encargo, elige el papel y ata el lazo dando vueltas con el dedo.

const AT := Vector3(0, 0.95, 1.5)
const PAPERS: Array = [["ROSA", "ffb7d2"], ["KRAFT", "d9b07a"], ["BLANCO", "f6f8fc"]]
const NAMES: Dictionary = {"rosa": ["ROSA", "e8304f"], "tulipan": ["TULIPÁN", "ff9f1c"], "girasol": ["GIRASOL", "f0b400"], "margarita": ["MARGARITA", "8fb8e8"], "lavanda": ["LAVANDA", "9a6be8"], "orquidea": ["ORQUÍDEA", "ff7ac4"]}

var job: BouquetJob
var phase: String = ""
var work: Node3D
var stems: Array[Node3D] = []
var tools: HBoxContainer
var ticket: Control
var hint_l: Label
var tie_ring: Control
var used: int = 0
var made: int = 0
var per_round: int = 2
var _last: float = 0.0
var _touch: bool = false


func section() -> String:
	return "Producción"


func objective() -> String:
	return "%s: %d encargos" % [product(make_kind)["name"], job.rounds]


func can_retry() -> bool:
	return not from_factory or int(f["stock"]) >= 1


func setup_world() -> void:
	if type_id != "floristeria":
		type_id = "floristeria"
		kinds.assign(range(Catalog.products(type_id).size()))
	if make_kind < 0 or SpecialScreen.game_of(type_id, make_kind) == "":
		make_kind = 4
	per_round = int(Catalog.data()["special"]["units"][type_id])
	time_left = float(Catalog.data()["bouquet"]["time"])
	var n: int = int(Catalog.data()["special"]["rounds"])
	if from_factory:
		n = clampi(ceili(int(f["stock"]) / float(per_round)), 1, n)
	job = BouquetJob.new(randi(), str(product(make_kind)["id"]), n)
	Kit.world(self, Color("bfe6c4"), Color("d4e8d4"))
	GardenScreen.greenhouse(self)
	Build.slab(self, Vector3(6.4, 0.86, 5.2), Vector3(0, 0, 0.9), Color("c4849c"))
	Build.slab(self, Vector3(6.6, 0.1, 5.4), Vector3(0, 0.85, 0.9), Color("e2a9bb"))
	Kit.m3("c_lola", self, Vector3(-1.7, 0, -2.4), 1.5, 0.35)
	for i: int in 3:
		var roll := Build.cyl(self, 0.16, 1.2, Vector3.ZERO, Color(str(PAPERS[i][1])), -1.0, 14)
		roll.rotation = Vector3(0, 0, PI / 2.0)
		roll.position = Vector3(1.55, 1.12 + (i % 2) * 0.26, -0.3 - i * 0.35)
	work = Node3D.new()
	add_child(work)
	work.position = AT
	cam = Kit.camera(self, Vector3(0, 5.0, 7.6), Vector3(0, 1.55, 0.6), 33.0)


func setup_ui() -> void:
	ticket = Control.new()
	ui.add_child(ticket)
	var card := Kit.panel(Color(1, 1, 1, 0.97), 24, 5, 12)
	var v := Kit.vbox(8)
	hint_l = Kit.text("", 23, Color("c25b00"))
	v.add_child(hint_l)
	tools = Kit.hbox(8)
	tools.custom_minimum_size = Vector2(656, 136)
	v.add_child(tools)
	card.add_child(v)
	Kit.place(ui, card, Vector2(18, screen_h() - 216.0), Vector2(684, 200))
	tie_ring = Control.new()
	tie_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	tie_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tie_ring.visible = false
	tie_ring.draw.connect(func() -> void:
		var c: Vector2 = tie_center()
		tie_ring.draw_arc(c, 130, 0, TAU, 60, Color(1, 1, 1, 0.55), 14, true)
		tie_ring.draw_arc(c, 130, -PI / 2.0, -PI / 2.0 + TAU * clampf(job.turn / (TAU * 1.6), 0.0, 1.0), 60, Color("ff5f8f"), 14, true)
		for k: int in 3:
			var a: float = Time.get_ticks_msec() / 400.0 + k * TAU / 3.0
			var p: Vector2 = c + Vector2.from_angle(a) * 130.0
			var d := Vector2.from_angle(a + PI / 2.0)
			tie_ring.draw_colored_polygon(PackedVector2Array([p + d * 24, p - d * 10 + d.orthogonal() * 18, p - d * 10 - d.orthogonal() * 18]), Color.WHITE))
	ui.add_child(tie_ring)
	_begin()


func tie_center() -> Vector2:
	return sp(AT + Vector3(0, 0.55, 0))


func _begin() -> void:
	for c: Node in work.get_children():
		work.remove_child(c)
		c.queue_free()
	work.position = AT
	work.scale = Vector3.ONE
	stems.clear()
	phase = "flowers"
	hint_l.text = "Pon las flores del encargo"
	_ticket()
	_clear()
	for fl: String in job.offer():
		var b := _tool("Flower_" + fl, str(NAMES[fl][0]), Color(str(NAMES[fl][1])), "fl_" + fl)
		b.pressed.connect(_flower.bind(fl))


func _clear() -> void:
	for c: Node in tools.get_children():
		tools.remove_child(c)
		c.queue_free()


func _tool(id: String, t: String, col: Color, model: String) -> Button:
	var b := Kit.button("", col.lerp(Color.WHITE, 0.3), 20, 0, 130)
	b.name = id
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := Kit.vbox(0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	var h := Kit.hbox(0)
	if model != "":
		h.add_child(Kit.thumb(model, 82))
	else:
		var s := Kit.panel(col, 14, 4, 0, Color.WHITE, 4)
		s.custom_minimum_size = Vector2(70, 70)
		h.add_child(s)
	v.add_child(h)
	v.add_child(Kit.text(t, 18, Kit.WHITE, 8, col.darkened(0.65)))
	b.add_child(v)
	tools.add_child(b)
	return b


## Encargo: dibujo y cuántas faltan de cada flor, papel y número de ramo.
func _ticket() -> void:
	for c: Node in ticket.get_children():
		ticket.remove_child(c)
		c.queue_free()
	var p := Kit.panel(Color.WHITE, 18, 5, 10, Kit.ORANGE, 4)
	var row := Kit.hbox(12)
	row.add_child(Kit.text("%d/%d" % [job.round_i + 1, job.rounds], 22, Color("5a648c")))
	for w: Array in job.want:
		var v := Kit.vbox(0)
		v.add_child(Kit.thumb("fl_" + str(w[0]), 62))
		var have: int = int(job.got.get(w[0], 0))
		v.add_child(Kit.text("%d/%d" % [have, int(w[1])] if have < int(w[1]) else "✔", 22, Kit.NAVY if have < int(w[1]) else Color("2a8a3a")))
		row.add_child(v)
	var pv := Kit.vbox(4)
	var s := Kit.panel(Color(str(PAPERS[job.paper][1])), 12, 0, 0, Color("8d98b8"), 3)
	s.custom_minimum_size = Vector2(54, 54)
	pv.add_child(s)
	pv.add_child(Kit.text(str(PAPERS[job.paper][0]), 18, Kit.NAVY))
	row.add_child(pv)
	p.add_child(row)
	ticket.add_child(p)
	p.reset_size()
	ticket.position = Vector2(360.0 - p.get_combined_minimum_size().x / 2.0, 236)


func _flower(fl: String) -> void:
	if phase != "flowers" or finished or paused:
		return
	if not job.add(fl):
		float_text("Esa no va", false, Vector2(360, 470))
		return
	Sfx.play("plop")
	var k: int = stems.size()
	var t: float = k * 2.4
	var a: float = 0.1 + 0.13 * sqrt(float(k))
	var n: Node3D = Kit.m3("fl_" + fl, work, Vector3(-cos(t) * sin(a) * 0.55, 1.6, -sin(t) * sin(a) * 0.55), 1.7)
	n.rotation = Vector3(a * sin(t), 0, -a * cos(t))
	n.create_tween().tween_property(n, "position:y", 0.02, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	stems.append(n)
	_ticket()
	if job.full():
		phase = "paper"
		hint_l.text = "Envuélvelo en el papel del encargo"
		_clear()
		for i: int in PAPERS.size():
			var b := _tool("Paper_%d" % i, str(PAPERS[i][0]), Color(str(PAPERS[i][1])), "")
			b.pressed.connect(_paper.bind(i))


func _paper(i: int) -> void:
	if phase != "paper" or finished or paused:
		return
	if not job.wrap(i):
		float_text("Otro papel", false, Vector2(360, 470))
	else:
		Sfx.play("tape")
	var col := Color(str(PAPERS[i][1]))
	var cone := Build.cyl(work, 0.12, 0.9, Vector3(0, 0.45, 0), col, 0.66, 18)
	cone.scale = Vector3.ONE * 0.2
	cone.create_tween().tween_property(cone, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	phase = "tie"
	hint_l.text = "Ata el lazo: da vueltas con el dedo"
	_clear()
	tools.add_child(Kit.text("↻", 90, Color("ff5f8f")))
	tie_ring.visible = true


func _unhandled_input(e: InputEvent) -> void:
	if finished or paused or phase != "tie":
		return
	var t := e as InputEventScreenTouch
	if t != null:
		_touch = t.pressed
		_last = (t.position - tie_center()).angle()
		return
	var d := e as InputEventScreenDrag
	if d == null or not _touch:
		return
	var a: float = (d.position - tie_center()).angle()
	var da: float = wrapf(a - _last, -PI, PI)
	_last = a
	work.rotation.y += da
	if job.tie(da):
		_close()


func _close() -> void:
	phase = "out"
	tie_ring.visible = false
	var ring := CafeArt.torus(work, 0.16, 0.05, Vector3(0, 0.47, 0), Color("ff5f8f"))
	ring.name = "Bow"
	for x: float in [-0.17, 0.17]:
		var l := Build.cyl(work, 0.15, 0.06, Vector3.ZERO, Color("ff5f8f"), -1.0, 14)
		l.rotation = Vector3(PI / 2.0, 0, 0)
		l.position = Vector3(x, 0.5, 0.17)
		l.scale.z = 0.65
	work.rotation.y = 0.0
	var res: String = job.finish()
	var units: int = per_round if not from_factory else mini(per_round, int(f["stock"]) - used)
	used += maxi(0, units)
	if res != "mal":
		made += maxi(0, units)
	float_text({"perfecto": "¡Ramo perfecto!", "bien": "Buen ramo", "mal": "No es el encargo"}[res], res != "mal", Vector2(360, 480))
	if res != "mal":
		burst(AT + Vector3(0, 1.4, 0), Color("ff8fb8"), 16)
	set_progress(float(job.round_i) / job.rounds)
	bounce(work)
	var tw := work.create_tween()
	tw.tween_interval(0.75)
	tw.tween_property(work, "position", AT + Vector3(5.5, 0.6, -1.0), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if job.done():
			end_game("¡Encargos listos!")
		else:
			job.begin()
			_begin())


func process_game(_delta: float) -> void:
	if tie_ring.visible:
		tie_ring.queue_redraw()


func _made() -> Array[int]:
	var out: Array[int] = []
	out.resize(Catalog.products(type_id).size())
	out.fill(0)
	out[make_kind] = made
	return out


func results() -> Dictionary:
	var lines: Array[String] = ["Ramos buenos: %d de %d · perfectos: %d" % [job.good, job.rounds, job.perfect]]
	if from_factory:
		lines.append_array(company.finish_production(f, used, _made(), job.stars())["lines"])
	return {"stars": job.stars(), "lines": lines}


func exit_note() -> String:
	return "Los ramos terminados se guardan." if from_factory else super.exit_note()


func abandon() -> void:
	if from_factory and used > 0:
		company.apply_production(f, used, _made())
