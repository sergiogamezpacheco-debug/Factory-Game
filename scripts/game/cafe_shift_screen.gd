class_name CafeShiftScreen
extends MinigameScreen
## Turno en la barra. Cada cliente trae su comanda; se prepara en la barra con el dedo:
## rosquilla (glasear, elegir topping y espolvorear), café (mantener cada chorro hasta su línea),
## bebida (hielo, limón y llenar), batido (dos frutas y batir hasta la zona verde) y granizado (dos sabores).

const TOP: float = 1.0
const AT := Vector3(0, TOP, 1.4)
const SCALE: float = 1.62
const SLOT_Z: float = -2.3
const SECTORS: int = 14
const ADVANCE: Dictionary = {"coffee": 0.34, "drink": 0.5, "slush": 0.42, "blend": 0.55}

var k: Dictionary = {}
var shift: CafeShift
var level: int = 5
var slot: int = -1
var item_i: int = -1
var order: Dictionary = {}
## glaze, top, rub, pour, fruit, blend, cream, "" (nada) o "out" (sirviendo)
var phase: String = ""
var q: float = 1.0
var step: int = 0
var value: float = 0.0
var layers: Array = []
var pouring: int = -1
var ice: int = 0
var lemon: bool = false
var wrong: int = 0
var picks: Array[int] = []
var top_pick: int = 0
var covered: Array[bool] = []
var work: Node3D
var glass: CafeArt.Glass
var stream_n: MeshInstance3D
var donut_n: Node3D
var clients: Dictionary = {}
var tickets: Array[Control] = []
var slot_x: Array[float] = []
var tools: Control
var head_l: Label
var hint_l: Label
var head_icon: Control
var meter: Control
var redo_b: Button
var _rub: bool = false
var _sprinkles: int = 0
var _finished_pay: bool = false


func section() -> String:
	return "Cafetería"


func objective() -> String:
	return "Prepara lo que pide cada cliente antes de que se canse"


func exit_note() -> String:
	return "Se cobra lo que ya has servido. Los clientes sin atender siguen en la cola."


func opts(key: String) -> Array:
	return Cafe.cfg()["options"][key]


func setup_world() -> void:
	var owner: Dictionary = company.factory_by_uid(uid) if uid >= 0 else {}
	var n: int = int(Cafe.cfg()["shift"]["clients"])
	if from_cafe:
		k = owner["cafe"]
		level = int(k["level"])
		n = maxi(1, Cafe.shift_size(k))
		k["busy"] = true
	shift = CafeShift.new(randi(), level, n)
	shift.arrived.connect(_on_arrived)
	shift.left.connect(_on_left)
	time_left = float(Cafe.cfg()["shift"]["seconds"])
	Kit.world(self, Color("ffd9c2"), Color("bba9b4"), Vector3(-50, 25, 0))
	# Sala al fondo
	for x: int in 12:
		for z: int in 8:
			Build.slab(self, Vector3(1.3, 0.1, 1.3), Vector3(-7.15 + x * 1.3, -0.1, -9.5 + z * 1.3), Color("fff3e2") if (x + z) % 2 == 0 else Color("f3a9bf"))
	Build.slab(self, Vector3(18, 7.0, 0.3), Vector3(0, 0, -9.6), Color("f7d9b8"))
	Build.slab(self, Vector3(18, 1.6, 0.36), Vector3(0, 0, -9.6), Color("b9744a"))
	for x: float in [-3.4, 0.0, 3.4]:
		Build.slab(self, Vector3(2.6, 2.6, 0.1), Vector3(x, 2.1, -9.4), Color("a8e4ff"))
		for dx: float in [-1.3, 0.0, 1.3]:
			Build.slab(self, Vector3(0.12, 2.7, 0.14), Vector3(x + dx, 2.05, -9.38), Color.WHITE)
		CafeArt.awning(self, 2.9, Vector3(x, 4.9, -9.4), CafeArt.PINK, Color.WHITE, 0.7)
	for e: Array in [[Vector3(-3.4, 0, -6.6), "3fae6a", 2], [Vector3(3.4, 0, -6.6), "3f9be8", 5]]:
		CafeArt.table(self, e[0], Color(str(e[1])), false)
		Kit.m3("person_%d_sit" % int(e[2]), self, (e[0] as Vector3) + Vector3(-0.95 * signf(e[0].x), 0, 0), 1.0, PI / 2.0 * -signf(e[0].x) + PI)
	# Barra de trabajo
	Build.slab(self, Vector3(9, 0.92, 4.4), Vector3(0, 0, 0.8), Color("e4577f"))
	Build.slab(self, Vector3(9.2, 0.1, 4.7), Vector3(0, 0.9, 0.8), Color("c08a5c"))
	for i: int in 9:
		Build.slab(self, Vector3(9.2, 0.012, 0.03), Vector3(0, TOP - 0.005, -1.3 + i * 0.5), Color("a87448"))
	Build.cyl(self, 0.98, 0.04, AT + Vector3(0, -0.03, 0), Color("d5dbe8"), 1.05, 40)
	Build.cyl(self, 0.82, 0.02, AT + Vector3(0, -0.005, 0), Color("bfc8da"), 0.82, 40)
	CafeArt.coffee_machine(self, Vector3(-2.35, TOP, -0.4), 0.95)
	if level >= 3:
		CafeArt.blender(self, Vector3(2.0, TOP, -0.5), Color("ff7fa0"), 1.1)
	if level >= 4:
		CafeArt.slush_machine(self, Vector3(3.3, TOP, -0.4), 0.95)
	else:
		CafeArt.showcase(self, Vector3(2.9, TOP, -0.5), 1.5)
	work = Node3D.new()
	add_child(work)
	work.position = AT
	work.scale = Vector3.ONE * SCALE
	var ns: int = shift.slots.size()
	for i: int in ns:
		slot_x.append((i - (ns - 1) / 2.0) * (2.0 if ns == 2 else 1.62))
	cam = Kit.camera(self, Vector3(0, 4.2, 5.7), Vector3(0, 1.3, -0.5), 46.0)
	coin_from = Vector2(360, 560)


func setup_ui() -> void:
	for i: int in shift.slots.size():
		var t := Kit.panel(Color.WHITE, 16, 4, 7, Color("d0d7e6"), 4)
		t.name = "Ticket%d" % i
		t.visible = false
		Kit.tappable(t, _pick.bind(i))
		ui.add_child(t)
		tickets.append(t)
	var card := Kit.panel(Color(1, 1, 1, 0.97), 24, 5, 12)
	card.name = "WorkCard"
	var col := Kit.vbox(10)
	var head := Kit.hbox(12)
	head_icon = Control.new()
	head_icon.custom_minimum_size = Vector2(76, 76)
	head_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(head_icon)
	var v := Kit.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_l = Kit.text("", 23, Kit.NAVY)
	head_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head_l.custom_minimum_size = Vector2(440, 0)
	v.add_child(head_l)
	hint_l = Kit.text("", 20, Color("c25b00"))
	hint_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(hint_l)
	head.add_child(v)
	redo_b = Kit.button("REPETIR", Color("8d98b8"), 17, 104, 62)
	redo_b.name = "Redo"
	redo_b.pressed.connect(func() -> void:
		if phase not in ["", "out"]:
			_start(slot, item_i))
	head.add_child(redo_b)
	col.add_child(head)
	tools = Kit.hbox(8)
	tools.custom_minimum_size = Vector2(656, 126)
	col.add_child(tools)
	card.add_child(col)
	Kit.place(ui, card, Vector2(18, screen_h() - 262.0), Vector2(684, 246))
	meter = Control.new()
	meter.size = Vector2(58, 260)
	meter.position = Vector2(626, screen_h() - 580.0)
	meter.visible = false
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.draw.connect(func() -> void: draw_meter(meter, value, 0.68, 0.88, -1.0, Color("ff8fb8")))
	ui.add_child(meter)
	_idle()


func _exit_tree() -> void:
	super._exit_tree()
	k.erase("busy")
	Sfx.loop(false)


# ---------------------------------------------------------------- clientes
func _on_arrived(i: int) -> void:
	var s: Dictionary = shift.slots[i]
	var look: int = int(s["look"])
	var n: Node3D = Kit.m3("person_%d" % look, self, Vector3(-7.0, 0, SLOT_Z - 0.6), 1.18, PI / 2.0)
	clients[i] = {"node": n, "look": look, "ready": false}
	var tw := n.create_tween()
	tw.tween_property(n, "position", Vector3(slot_x[i], 0, SLOT_Z), 0.7)
	tw.tween_property(n, "rotation:y", 0.0, 0.15)
	tw.tween_callback(func() -> void:
		if clients.has(i) and clients[i]["node"] == n:
			clients[i]["ready"] = true
			_ticket(i)
			if slot < 0:
				_next())


func _on_left(i: int, angry: bool) -> void:
	if not clients.has(i):
		return
	var n: Node3D = clients[i]["node"]
	var look: int = int(clients[i]["look"])
	clients.erase(i)
	tickets[i].visible = false
	if angry:
		float_text("¡Se ha ido!", false, Vector2(sp(n.position + Vector3(0, 1.4, 0)).x, 470))
	else:
		var happy: Node3D = Kit.m3("person_%d_cheer" % look, self, n.position, 1.18)
		n.queue_free()
		n = happy
	var tw := n.create_tween()
	if not angry:
		tw.tween_property(n, "position:y", 0.28, 0.14)
		tw.tween_property(n, "position:y", 0.0, 0.14)
		tw.tween_interval(0.25)
	tw.tween_property(n, "rotation:y", PI / 2.0, 0.12)
	tw.tween_property(n, "position", Vector3(7.0, 0, SLOT_Z - 0.8), 0.8)
	tw.tween_callback(n.queue_free)
	# Si justo se le estaba llevando algo, lo resuelve _hand_over
	if i == slot and phase != "out":
		slot = -1
		_idle()
		_next()


func _ticket(i: int) -> void:
	var t: Control = tickets[i]
	for c: Node in t.get_children():
		t.remove_child(c)
		c.queue_free()
	var v := Kit.vbox(5)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := Kit.hbox(5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var list: Array = shift.slots[i]["items"]
	for it: Dictionary in list:
		var ic := CafeIcon.make(it, 74 if list.size() < 2 else (68 if list.size() < 3 else 60))
		ic.done = bool(it["done"])
		row.add_child(ic)
	v.add_child(row)
	var bar := Bar.new(maxf(120.0, row.get_combined_minimum_size().x), 15, Kit.GREEN)
	bar.name = "Patience"
	v.add_child(bar)
	t.add_child(v)
	t.set_meta("bar", bar)
	t.visible = true
	t.reset_size()
	_layout_tickets()
	_mark_tickets()


## Cada comanda sobre su cliente, sin pisarse entre ellas.
func _layout_tickets() -> void:
	var y: float = sp(Vector3(0, 2.25, SLOT_Z)).y
	var on: Array[Control] = []
	for i: int in tickets.size():
		if tickets[i].visible:
			tickets[i].position = Vector2(sp(Vector3(slot_x[i], 1.2, SLOT_Z)).x - tickets[i].size.x / 2.0, y - tickets[i].size.y - 4.0)
			on.append(tickets[i])
	var x: float = 6.0
	for t: Control in on:
		t.position.x = maxf(t.position.x, x)
		x = t.position.x + t.size.x + 5.0
	x = 714.0
	for j: int in range(on.size() - 1, -1, -1):
		on[j].position.x = minf(on[j].position.x, x - on[j].size.x)
		x = on[j].position.x - 5.0


func _mark_tickets() -> void:
	for i: int in tickets.size():
		var st := tickets[i].get_theme_stylebox("panel") as StyleBoxFlat
		st.border_color = Kit.ORANGE if i == slot else Color("d0d7e6")
		st.set_border_width_all(6 if i == slot else 4)


## Tocar una comanda: se pasa a ese cliente.
func _pick(i: int) -> void:
	if finished or paused or phase == "out" or i == slot or not clients.has(i) or not bool(clients[i]["ready"]):
		return
	_start(i, shift.next_item(i))


## Siguiente cosa: lo que le falte al mismo cliente o, si no, al que menos paciencia le queda.
func _next() -> void:
	if finished:
		return
	if slot >= 0 and shift.next_item(slot) >= 0:
		_start(slot, shift.next_item(slot))
		return
	var best: int = -1
	for i: int in shift.slots.size():
		if clients.has(i) and bool(clients[i]["ready"]) and shift.next_item(i) >= 0:
			if best < 0 or float(shift.slots[i]["patience"]) < float(shift.slots[best]["patience"]):
				best = i
	if best >= 0:
		_start(best, shift.next_item(best))
	else:
		slot = -1
		_idle()


func _clear_work() -> void:
	Sfx.loop(false)
	pouring = -1
	stream_n = null
	glass = null
	donut_n = null
	for c: Node in work.get_children():
		work.remove_child(c)
		c.queue_free()
	meter.visible = false


func _idle() -> void:
	phase = ""
	_clear_work()
	_clear_tools()
	for c: Node in head_icon.get_children():
		c.queue_free()
	redo_b.visible = false
	head_l.text = "Esperando al siguiente cliente…"
	hint_l.text = ""
	_mark_tickets()


# ---------------------------------------------------------------- preparación
func _start(i: int, item: int) -> void:
	if i < 0 or item < 0 or shift.slots[i].is_empty():
		return
	slot = i
	item_i = item
	order = shift.slots[i]["items"][item]
	_clear_work()
	redo_b.visible = true
	q = 1.0
	step = 0
	value = 0.0
	layers = []
	ice = 0
	lemon = false
	wrong = 0
	picks = []
	_sprinkles = 0
	for c: Node in head_icon.get_children():
		c.queue_free()
	head_icon.add_child(CafeIcon.make(order, 76))
	head_l.text = CafeIcon.text_of(order)
	_mark_tickets()
	match str(order["id"]):
		"donut":
			donut_n = CafeArt.donut(work, Vector3.ZERO, 1.35, Color(0, 0, 0, 0))
			donut_n.rotation.x = 0.12
			_drop(donut_n)
			_phase("glaze")
		"coffee":
			glass = CafeArt.Glass.new(0.29, 0.78)
			work.add_child(glass)
			for s: Array in CafeShift.coffee_steps(int(order["kind"])):
				glass.mark(float(s[1]), Color("ffffff"))
			_phase("coffee")
		"drink":
			glass = CafeArt.Glass.new(0.27, 0.95)
			work.add_child(glass)
			glass.mark(0.85, Color("ffffff"))
			_phase("drink")
		"shake":
			var base := Build.cyl(work, 0.34, 0.24, Vector3.ZERO, Color("2b2e3b"), 0.27)
			base.name = "Base"
			glass = CafeArt.Glass.new(0.27, 0.78)
			glass.position.y = 0.24
			work.add_child(glass)
			_phase("fruit")
		_:
			glass = CafeArt.Glass.new(0.27, 0.85)
			work.add_child(glass)
			glass.mark(0.5, Color("ffffff"))
			_phase("slush")


func _drop(n: Node3D) -> void:
	var y: float = n.position.y
	n.position.y = y + 0.5
	n.create_tween().tween_property(n, "position:y", y, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _clear_tools() -> void:
	for c: Node in tools.get_children():
		tools.remove_child(c)
		c.queue_free()


## Botón de ingrediente: bola de color y nombre. `hold` lo deja pulsado mientras se vierte.
func _tool(id: String, t: String, col: Color, cb: Callable, hold: bool = false) -> Button:
	var b := Kit.button("", col.darkened(0.16) if col.get_luminance() > 0.62 else col.lerp(Color.WHITE, 0.25), 20, 0, 118)
	b.name = id
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := Kit.vbox(2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var dot := Control.new()
	dot.custom_minimum_size = Vector2(56, 56)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.draw.connect(func() -> void:
		var c := Vector2(dot.size.x / 2.0, 28)
		dot.draw_circle(c, 28, Color.WHITE)
		dot.draw_circle(c, 24, col)
		dot.draw_circle(c + Vector2(-8, -9), 6, Color(1, 1, 1, 0.45)))
	v.add_child(dot)
	v.add_child(Kit.text(t, 19, Color.WHITE, 8, col.darkened(0.65)))
	b.add_child(v)
	if hold:
		b.button_down.connect(cb.bind(true))
		b.button_up.connect(cb.bind(false))
	else:
		b.pressed.connect(cb)
	tools.add_child(b)
	return b


func _phase(p: String) -> void:
	phase = p
	_clear_tools()
	meter.visible = p == "blend"
	match p:
		"glaze":
			hint_l.text = "1 de 3 · Elige el glaseado"
			for i: int in opts("glazes").size():
				_tool("Glaze%d" % i, opts("glazes")[i][0], Color(str(opts("glazes")[i][1])), _glaze.bind(i))
		"top":
			hint_l.text = "2 de 3 · Elige el topping"
			for i: int in opts("tops").size():
				_tool("Top%d" % i, opts("tops")[i][0], Color(str(opts("tops")[i][1])), _topping.bind(i))
		"rub":
			hint_l.text = "3 de 3 · Pasa el dedo por toda la rosquilla"
			covered = []
			covered.resize(SECTORS)
			covered.fill(false)
			var pb := Bar.new(640, 34, Color("ff5f8f"))
			pb.name = "Cover"
			pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			tools.add_child(pb)
		"coffee":
			_coffee_hint()
			for i: int in 3:
				var nm: String = ["CAFÉ", "LECHE", "ESPUMA"][i]
				_tool("Pour%d" % i, nm, Color(str(Cafe.cfg()["options"]["pours"][nm])), func(on: bool) -> void: _pour(i, on), true)
		"drink":
			hint_l.text = "Hielo y limón; luego mantén la bebida hasta la línea"
			_tool("Ice", "HIELO", Color("9fdcf5"), _add_ice)
			_tool("Lemon", "LIMÓN", Color("ffe23a"), _add_lemon)
			for i: int in opts("drinks").size():
				_tool("Pour%d" % i, opts("drinks")[i][0], Color(str(opts("drinks")[i][1])), func(on: bool) -> void: _pour(i, on), true)
		"fruit":
			hint_l.text = "Echa los dos ingredientes a la batidora"
			for i: int in opts("fruits").size():
				_tool("Fruit%d" % i, opts("fruits")[i][0], Color(str(opts("fruits")[i][1])), _fruit.bind(i))
		"blend":
			hint_l.text = "Mantén BATIR y suelta en la zona verde"
			_tool("Blend", "BATIR", Color("ff5f8f"), func(on: bool) -> void: _pour(0, on), true)
		"cream":
			hint_l.text = "¿Lleva nata?"
			_tool("Cream1", "CON NATA", Color("fff8ee"), _cream.bind(true))
			_tool("Cream0", "SIN NATA", Color("c9a07a"), _cream.bind(false))
		"slush":
			hint_l.text = "Mantén cada sabor hasta la mitad: primero el de abajo"
			for i: int in opts("slush").size():
				_tool("Pour%d" % i, opts("slush")[i][0], Color(str(opts("slush")[i][1])), func(on: bool) -> void: _pour(i, on), true)


func _coffee_hint() -> void:
	var st: Array = CafeShift.coffee_steps(int(order["kind"]))
	if step < st.size():
		hint_l.text = "%d de %d · Mantén %s hasta su línea" % [step + 1, st.size(), st[step][0]]


func _glaze(i: int) -> void:
	if phase != "glaze":
		return
	Sfx.play("plop")
	if i != int(order["glaze"]):
		q -= 0.35
	var t := CafeArt.torus(donut_n, 0.27, 0.143, Vector3(0, 0.45, 0), Color(str(opts("glazes")[i][1])))
	t.scale = Vector3(0.6, 0.86, 0.6)
	var tw := t.create_tween().set_parallel()
	tw.tween_property(t, "position:y", 0.168, 0.18).set_ease(Tween.EASE_IN)
	tw.tween_property(t, "scale", Vector3(1, 0.86, 1), 0.22).set_trans(Tween.TRANS_BACK)
	burst(AT + Vector3(0, 0.5, 0), Color(str(opts("glazes")[i][1])), 8)
	_phase("top")


func _topping(i: int) -> void:
	if phase != "top":
		return
	top_pick = i
	if i != int(order["top"]):
		q -= 0.35
	_phase("rub")


func _unhandled_input(e: InputEvent) -> void:
	if finished or paused or phase != "rub":
		return
	var t := e as InputEventScreenTouch
	if t != null:
		_rub = t.pressed
		if t.pressed:
			_sprinkle(t.position, t.position)
		return
	var d := e as InputEventScreenDrag
	if d != null and _rub:
		_sprinkle(d.position - d.relative, d.position)


## Espolvorea por donde pasa el dedo; cada sector de la rosquilla se cubre una vez.
func _sprinkle(a: Vector2, b: Vector2) -> void:
	var y: float = AT.y + 0.28 * 1.35 * SCALE
	var n: int = maxi(1, int(a.distance_to(b) / 14.0))
	for i: int in n:
		if phase != "rub":
			return
		var p: Vector3 = plane_point(a.lerp(b, float(i + 1) / n), y) - AT
		var r: float = Vector2(p.x, p.z).length() / (1.35 * SCALE)
		if r < 0.06 or r > 0.56:
			continue
		var ang: float = atan2(p.z, p.x)
		var s: int = int(floor(fposmod(ang, TAU) / TAU * SECTORS)) % SECTORS
		if covered[s]:
			continue
		covered[s] = true
		_seeds(s)
		Sfx.play("tick")
		var c: int = covered.count(true)
		var bar := tools.get_node_or_null("Cover") as Bar
		if bar != null:
			bar.value = float(c) / SECTORS
		if c >= SECTORS - 1:
			for z: int in SECTORS:
				if not covered[z]:
					_seeds(z)
			_finish()


func _seeds(s: int) -> void:
	var base := Color(str(opts("tops")[top_pick][1]))
	for j: int in 4:
		var a: float = (s + randf()) / SECTORS * TAU
		var r: float = randf_range(0.19, 0.35)
		var up: float = sqrt(maxf(0.0, 0.143 * 0.143 - (r - 0.27) * (r - 0.27))) * 0.86
		var at := Vector3(cos(a) * r, 0.168 + up, sin(a) * r)
		var sz: Vector3 = [Vector3(0.062, 0.02, 0.02), Vector3(0.055, 0.018, 0.035), Vector3(0.045, 0.012, 0.014), Vector3(0.04, 0.03, 0.04)][top_pick]
		var col: Color = [base, Color("ffd21f"), Color("4aa8ff"), Color("ffffff")][j] if top_pick == 0 else base.lightened(randf() * 0.15)
		var m := Kit.box3(donut_n, sz, at + Vector3(0, 0.3, 0), col)
		m.rotation = Vector3(0, randf() * TAU, 0)
		m.create_tween().tween_property(m, "position", at, 0.16).set_ease(Tween.EASE_IN)


# ---------------------------------------------------------------- vasos
func _pour_color(i: int) -> Color:
	match phase:
		"coffee":
			return Color(str(Cafe.cfg()["options"]["pours"][["CAFÉ", "LECHE", "ESPUMA"][i]]))
		"drink":
			return Color(str(opts("drinks")[i][1]))
	return Color(str(opts("slush")[i][1]))


func _pour(i: int, on: bool) -> void:
	if finished or paused:
		return
	if on:
		if phase not in ["coffee", "drink", "slush", "blend"]:
			return
		pouring = i
		Sfx.loop(true, "pour" if phase != "blend" else "belt")
		if phase == "blend":
			return
		if layers.is_empty() or layers[-1][2] != i:
			layers.append([_pour_color(i), 0.0, i])
		stream_n = Build.cyl(work, 0.035, 1.0, Vector3.ZERO, _pour_color(i), -1.0, 10)
		return
	if pouring < 0:
		return
	pouring = -1
	Sfx.loop(false)
	if stream_n != null:
		stream_n.queue_free()
		stream_n = null
	match phase:
		"coffee":
			_coffee_step(i)
		"drink":
			if value > 0.05:
				_drink_done()
		"blend":
			if value > 0.05:
				if value < 0.68 or value > 0.88:
					q -= 0.15 if value > 0.55 and value < 0.96 else 0.35
				_phase("cream")


func _coffee_step(i: int) -> void:
	var st: Array = CafeShift.coffee_steps(int(order["kind"]))
	var before: float = 0.0
	for j: int in layers.size() - 1:
		before += float(layers[j][1])
	if value - before < 0.03:
		return
	if ["CAFÉ", "LECHE", "ESPUMA"][i] != st[step][0]:
		q -= 0.3
	var pen: float = CafeShift.pour_penalty(value, float(st[step][1]))
	q -= pen
	if pen == 0.0:
		Sfx.play("good")
	step += 1
	if step >= st.size():
		_finish()
	else:
		_coffee_hint()


func _drink_done() -> void:
	for l: Array in layers:
		if int(l[2]) != int(order["drink"]):
			wrong = 2
	q = CafeShift.drink_quality(order, ice, lemon, wrong) - CafeShift.pour_penalty(value, 0.85)
	_finish()


func _add_ice() -> void:
	if phase != "drink" or ice >= 5:
		return
	ice += 1
	Sfx.play("box")
	var c := Kit.box3(work, Vector3.ONE * 0.17, Vector3(-0.08 + 0.16 * (ice % 2), 0, 0.04 * (ice % 3)), Color(0.88, 0.97, 1.0))
	c.position.y = 0.13 + (ice - 1) * 0.15
	c.rotation = Vector3(ice * 0.4, ice * 0.9, 0.2)
	c.set_meta("ice", ice)
	_drop(c)


func _add_lemon() -> void:
	if phase != "drink" or lemon:
		return
	lemon = true
	Sfx.play("plop")
	var l := Build.cyl(work, 0.16, 0.035, Vector3.ZERO, Color("ffe23a"), -1.0, 20)
	l.position = Vector3(0.29, 1.0, 0.05)
	l.rotation = Vector3(PI / 2.0, 0, 0.3)
	var li := Build.cyl(work, 0.12, 0.04, Vector3.ZERO, Color("fff8b0"), -1.0, 20)
	li.position = l.position
	li.rotation = l.rotation


func _fruit(i: int) -> void:
	if phase != "fruit":
		return
	picks.append(i)
	Sfx.play("plop")
	for j: int in 5:
		var s := Build.cyl(glass, 0.07, 0.12, Vector3(randf_range(-0.12, 0.12), 0.05 + (picks.size() - 1) * 0.28 + j * 0.045, randf_range(-0.12, 0.12)), Color(str(opts("fruits")[i][1])), 0.05, 10)
		s.rotation = Vector3(randf() * 2.0, 0, randf() * 2.0)
		s.set_meta("fruit", true)
		_drop(s)
	if picks.size() < 2:
		return
	var want: Array[int] = [int(order["a"]), int(order["b"])]
	var have: Array[int] = picks.duplicate()
	for w: int in want:
		if have.has(w):
			have.erase(w)
		else:
			q -= 0.3
	_phase("blend")


func _cream(on: bool) -> void:
	if phase != "cream":
		return
	if on != bool(order["cream"]):
		q -= 0.3
	if on:
		Sfx.play("bubble")
		for e: Array in [[0.0, 0.26], [0.13, 0.2], [0.24, 0.12]]:
			CafeArt.torus(glass, float(e[1]) * 0.6, float(e[1]) * 0.5, Vector3(0, 0.84 + float(e[0]), 0), Color("ffffff"))
		Build.cyl(glass, 0.05, 0.1, Vector3(0, 1.12, 0), Color("ff3f5a"), 0.03, 12)
	_finish()


# ---------------------------------------------------------------- servir
func _finish() -> void:
	phase = "out"
	Sfx.loop(false)
	_clear_tools()
	meter.visible = false
	q = clampf(q, 0.0, 1.0)
	var i: int = slot
	var at: Vector2 = Vector2(360, 640)
	if q >= 0.95:
		float_text("¡Perfecto!", true, at)
	elif q >= 0.65:
		float_text("Bien", true, at)
	else:
		float_text("No es lo que pedía", false, at)
	hint_l.text = "¡Servido!"
	var tw := work.create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(work, "position", Vector3(slot_x[i], TOP + 0.35, -1.0), 0.28).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(work, "scale", Vector3.ONE * 0.9, 0.28)
	tw.tween_callback(_hand_over.bind(i))


func _hand_over(i: int) -> void:
	work.position = AT
	work.scale = Vector3.ONE * SCALE
	_clear_work()
	phase = ""
	if finished:
		return
	if shift.slots[i].is_empty() or not clients.has(i):
		slot = -1
		_next()
		return
	var tip: float = shift.serve(i, item_i, q)
	if tip < 0.0:
		_ticket(i)
		_next()
		return
	# Cliente completo: propina y monedas
	Sfx.play("cash")
	var l := Kit.text("+%d propina" % int(round(tip)), 30, Color("ffe27a"), 10)
	Kit.place(ui, l, Vector2(clampf(sp(Vector3(slot_x[i], 1.5, SLOT_Z)).x - 80, 10, 540), 430))
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", 370.0, 0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.2)
	tw.tween_callback(l.queue_free)
	_fly_coins(4)


func process_game(delta: float) -> void:
	shift.tick(delta, slot)
	set_progress(float(shift.served + shift.lost) / maxf(1.0, shift.total))
	for i: int in tickets.size():
		if not tickets[i].visible:
			continue
		var m: float = shift.mood(i)
		var bar := tickets[i].get_meta("bar") as Bar
		bar.value = m
		bar.fill = Kit.GREEN if m > 0.5 else (Kit.ORANGE if m > 0.25 else Kit.RED)
		if clients.has(i):
			var n: Node3D = clients[i]["node"]
			n.position.y = absf(sin(time_left * (3.0 if m > 0.25 else 9.0) + i)) * 0.05
	if pouring >= 0:
		_pour_tick(delta)
	if shift.done() and not finished:
		end_game("¡Turno terminado!")


func _pour_tick(delta: float) -> void:
	value = minf(1.0, value + delta * float(ADVANCE[phase]))
	if phase == "blend":
		meter.queue_redraw()
		glass.rotation.y += delta * 20.0
		glass.position.x = randf_range(-0.012, 0.012)
		for c: Node in glass.get_children():
			if c.has_meta("fruit"):
				(c as Node3D).visible = value < 0.25
		var mix: Color = Color(str(opts("fruits")[picks[0]][1])).lerp(Color(str(opts("fruits")[picks[1]][1])), 0.5).lerp(Color.WHITE, 0.2)
		glass.fill([[mix, minf(0.92, value * 3.5)]])
		return
	var used: float = 0.0
	for j: int in layers.size() - 1:
		used += float(layers[j][1])
	layers[-1][1] = value - used
	glass.fill(layers)
	var y: float = 0.04 + value * glass.h
	stream_n.scale = Vector3(1, maxf(0.05, 1.7 - y), 1)
	stream_n.position = Vector3(0, y + (1.7 - y) / 2.0, 0)
	for c: Node in work.get_children():
		if c.has_meta("ice"):
			(c as Node3D).position.y = maxf((c as Node3D).position.y, minf(y - 0.05, y - 0.16 * (ice - int(c.get_meta("ice")))))
	if value >= 1.0:
		if phase == "slush":
			_slush_done()
		else:
			_pour(pouring, false)


func _slush_done() -> void:
	pouring = -1
	if stream_n != null:
		stream_n.queue_free()
		stream_n = null
	q = CafeShift.slush_quality(layers.map(func(l: Array) -> Array: return [l[2], l[1]]), int(order["a"]), int(order["b"]))
	Build.cyl(glass, glass.r * 1.1, 0.2, Vector3(0, glass.h + 0.04, 0), layers[-1][0], 0.08, 20)
	Build.cyl(glass, 0.03, 0.7, Vector3(0.1, glass.h * 0.7, 0), Color("ffffff"), -1.0, 8).rotation.z = -0.25
	_finish()


# ---------------------------------------------------------------- final
func _pay() -> Dictionary:
	if _finished_pay or not from_cafe:
		return {}
	_finished_pay = true
	return Cafe.finish_shift(company, k, shift.served, shift.lost, shift.items, int(round(shift.tips)), shift.quality())


func abandon() -> void:
	if not shift.items.is_empty() or shift.lost > 0:
		_pay()


func results() -> Dictionary:
	var lines: Array[String] = ["Clientes contentos: %d de %d" % [shift.served, shift.total]]
	if shift.best_combo >= 3:
		lines.append("Mejor racha: %d perfectos seguidos" % shift.best_combo)
	var p: Dictionary = _pay()
	if p.is_empty():
		lines.append("Propinas: %d monedas" % int(round(shift.tips)))
	else:
		lines.append("Ventas +%d · propinas +%d · ingredientes −%d" % [p["sales"], p["tips"], p["cost"]])
		lines.append("Ganancia: %d monedas · valoración %s ★" % [p["net"], CafeScreen._dec(float(k["rating"]))])
	return {"stars": shift.stars(), "lines": lines}


func can_retry() -> bool:
	return not from_cafe or Cafe.shift_size(k) >= 3
