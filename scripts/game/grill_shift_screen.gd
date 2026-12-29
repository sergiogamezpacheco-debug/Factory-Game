class_name GrillShiftScreen
extends MinigameScreen
## Turno en el food truck: primero la plancha (tocar la carne en verde para girarla y otra vez para sacarla)
## y luego montar cada hamburguesa del ticket soltando las capas centradas.

const PLATE := Vector3(0, 1.08, 1.5)
const NAMES: Dictionary = {"lettuce": "LECHUGA", "tomato": "TOMATE", "cheese": "QUESO", "patty": "CARNE", "bun_top": "PAN"}
const COLORS: Dictionary = {"lettuce": "5fae34", "tomato": "e8402f", "cheese": "f0a81a", "patty": "8a5234", "bun_top": "d9943c"}
const HEIGHT: Dictionary = {"lettuce": 0.11, "tomato": 0.12, "cheese": 0.08, "patty": 0.21, "bun_top": 0.2}
const S: float = 1.75

var k: Dictionary = {}
var job: GrillJob
var phase: String = ""
var root3: Node3D
var hint_l: Label
var tray: Control
var ticket_p: Control
var meats: Array[Node3D] = []
var over: Control
var stack: Node3D
var stack_y: float = 0.0
## Centro de la última capa: la siguiente se apoya en ella.
var last_x: float = 0.0
var falling: Node3D
var fall_id: String = ""
var swing_t: float = 0.0
var swing_v: float = 1.0
var people: Array[Node3D] = []
var _round_shown: int = -1
var _paid: bool = false


func section() -> String:
	return "Food truck"


func objective() -> String:
	return "Carne en su punto y hamburguesas bien montadas"


func exit_note() -> String:
	return "Se cobra lo que ya has servido. Los clientes sin atender siguen en la cola."


func setup_world() -> void:
	var cfg: Dictionary = Cafe.cfg({"shop": "foodtruck"})
	var n: int = int(cfg["shift"]["clients"])
	var level: int = 5
	if from_cafe:
		k = company.factory_by_uid(uid)["cafe"]
		n = maxi(1, Cafe.shift_size(k))
		level = int(k["level"])
		k["busy"] = true
	job = GrillJob.new(randi(), level, n)
	time_left = float(cfg["shift"]["seconds"])
	Kit.world(self, Color("a8dcff"), Color("aab2bd"), Vector3(-50, 25, 0))
	Build.slab(self, Vector3(20, 0.2, 30), Vector3(0, -0.3, 0), Color("8ea0ac"))
	Build.slab(self, Vector3(20, 9, 0.3), Vector3(0, 0, -7), Color("d8434a"))
	Build.slab(self, Vector3(9.0, 3.2, 0.2), Vector3(0, 1.6, -6.9), Color("9fd6f0"))
	CafeArt.awning(self, 9.6, Vector3(0, 5.4, -6.8), Color("ffcf2e"), Color.WHITE, 1.2)
	Build.slab(self, Vector3(12, 1.0, 5.4), Vector3(0, 0, 1.0), Color("aeb7c6"))
	Build.slab(self, Vector3(12.2, 0.12, 5.6), Vector3(0, 0.95, 1.0), Color("8792a4"))
	root3 = Node3D.new()
	add_child(root3)
	cam = Kit.camera(self, Vector3(0, 6.2, 7.2), Vector3(0, 1.2, 0.4), 46.0)
	coin_from = Vector2(360, 560)


func setup_ui() -> void:
	over = Control.new()
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.draw.connect(_draw_over)
	ui.add_child(over)
	var np := Kit.panel(Kit.NAVY, 20, 4, 10)
	hint_l = Kit.text("", 23, Kit.WHITE)
	hint_l.custom_minimum_size = Vector2(620, 0)
	np.add_child(hint_l)
	Kit.place(ui, np, Vector2(40, screen_h() - 300.0), Vector2(640, 0))
	_grill()


func _exit_tree() -> void:
	super._exit_tree()
	k.erase("busy")
	Sfx.loop(false)


func _clear() -> void:
	falling = null
	for c: Node in root3.get_children():
		root3.remove_child(c)
		c.queue_free()
	meats.clear()
	for c: Control in [tray, ticket_p]:
		if c != null and is_instance_valid(c):
			c.queue_free()
	tray = null
	ticket_p = null


func _crowd() -> void:
	people.clear()
	var a: int = job.ticket_i
	for i: int in range(a, mini(job.tickets.size(), a + 3)):
		var p: Node3D = Kit.m3("person_%d" % (i % 6), root3, Vector3((i - a - 1) * 2.4, 0, -4.4), 1.6)
		p.set_meta("t", i * 1.4)
		people.append(p)


# ---------------------------------------------------------------- plancha
func _grill() -> void:
	_clear()
	_round_shown = job.round_i
	phase = "grill"
	Sfx.loop(true, "pour")
	set_progress(float(job.ticket_i) / job.tickets.size())
	hint_l.text = "Toca la carne en verde: una vez la gira, otra la saca"
	Build.slab(root3, Vector3(6.6, 0.2, 3.5), Vector3(0, 1.05, 1.1), Color("4a5268"))
	for i: int in 13:
		Build.slab(root3, Vector3(0.06, 0.03, 3.3), Vector3(-3.0 + i * 0.5, 1.25, 1.1), Color("6a738c"))
	_crowd()
	var n: int = job.patties.size()
	var cols: int = 3 if n > 4 else 2
	for i: int in n:
		var rows: int = ceili(float(n) / cols)
		var in_row: int = mini(cols, n - (i / cols) * cols)
		var at := Vector3((i % cols - (in_row - 1) / 2.0) * 1.85, 1.28, 1.1 + (i / cols - (rows - 1) / 2.0) * 1.7)
		var m: Node3D = Kit.m3("patty_raw", root3, at, 1.5)
		m.set_meta("at", at)
		meats.append(m)


func _draw_over() -> void:
	if finished:
		return
	if phase == "grill":
		for i: int in job.patties.size():
			var p: Dictionary = job.patties[i]
			if bool(p["out"]):
				continue
			var c: Vector2 = sp((meats[i].get_meta("at") as Vector3) + Vector3(0, 0.35, 0))
			var t: float = float(p["t"])
			var ok: bool = t >= GrillJob.LO and t <= GrillJob.HI
			over.draw_arc(c, 58, 0, TAU, 40, Color(0.1, 0.14, 0.3, 0.8), 14, true)
			over.draw_arc(c, 58, -PI / 2.0 + TAU * GrillJob.LO, -PI / 2.0 + TAU * GrillJob.HI, 20, Color("2f9a4a"), 12, true)
			over.draw_arc(c, 58, -PI / 2.0, -PI / 2.0 + TAU * clampf(t, 0.02, 1.0), 40, Color("7dff8a") if ok else (Color("ffd21f") if t < GrillJob.LO else Kit.RED), 7, true)
			if ok:
				var s: String = "¡GIRA!" if int(p["side"]) == 0 else "¡SACA!"
				over.draw_string_outline(Kit.font(), c + Vector2(-60, 12), s, HORIZONTAL_ALIGNMENT_CENTER, 120, 28, 10, Kit.NAVY)
				over.draw_string(Kit.font(), c + Vector2(-60, 12), s, HORIZONTAL_ALIGNMENT_CENTER, 120, 28, Color.WHITE)
	elif phase == "build" and falling != null:
		var a: Vector2 = sp(falling.position)
		var b: Vector2 = sp(PLATE + Vector3(0, stack_y, 0))
		var y: float = a.y + 40.0
		while y < b.y - 20.0:
			over.draw_circle(Vector2(a.x, y), 5, Color(1, 1, 1, 0.8))
			y += 24.0


func _turn(i: int, burnt: bool = false) -> void:
	var p: Dictionary = job.patties[i]
	if bool(p["out"]) and not burnt:
		return
	var early: bool = float(p["t"]) < GrillJob.LO
	var q: float = 0.1 if burnt else job.turn(i)
	var out: bool = bool(p["out"])
	var m: Node3D = meats[i]
	var at: Vector3 = m.get_meta("at")
	float_text("¡Perfecto!" if q >= 1.0 else ("Bien" if q >= 0.6 else ("Cruda" if early and not burnt else "Quemada")), q >= 0.6, sp(at) + Vector2(0, -80))
	var nm: Node3D = Kit.m3("patty", root3, at, 1.5)
	nm.set_meta("at", at)
	meats[i] = nm
	m.queue_free()
	if burnt or (q < 0.5 and not early):
		for mi: Node in nm.find_children("*", "MeshInstance3D", true, false):
			var mt := StandardMaterial3D.new()
			mt.albedo_color = Color("2e211b")
			(mi as MeshInstance3D).material_override = mt
	var tw := nm.create_tween()
	if out:
		tw.tween_property(nm, "position", at + Vector3(0, 1.2, 0), 0.15)
		tw.tween_property(nm, "position", Vector3(4.6, 1.3, 0.2), 0.25)
		tw.tween_callback(nm.hide)
	else:
		tw.tween_property(nm, "position:y", at.y + 0.9, 0.14).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(nm, "rotation:x", PI, 0.28)
		tw.tween_property(nm, "position:y", at.y + 0.18, 0.14).set_ease(Tween.EASE_IN)
	if job.grilled() and phase == "grill":
		phase = "wait"
		Sfx.loop(false)
		await get_tree().create_timer(0.7).timeout
		if not finished:
			_build()


# ---------------------------------------------------------------- montaje
func _build() -> void:
	if job.done():
		end_game("¡Turno terminado!")
		return
	if job.round_i != _round_shown:
		_grill()
		return
	_clear()
	phase = "build"
	set_progress(float(job.ticket_i) / job.tickets.size())
	Build.cyl(root3, 1.25, 0.08, Vector3(0, 1.07, 1.5), Color("c5ccd9"), 1.35, 40)
	_crowd()
	stack = Node3D.new()
	root3.add_child(stack)
	stack.position = PLATE + Vector3(0, 0.08, 0)
	Kit.m3("bun_bottom", stack, Vector3.ZERO, S)
	stack_y = 0.2 * S
	last_x = PLATE.x
	_ticket()
	_tray()
	_hint()


func _hint() -> void:
	if job.want() != "":
		hint_l.text = "Toca %s, abajo" % _with_article(job.want()) if falling == null else "¡Toca cuando esté en el centro!"
	else:
		hint_l.text = "Añade lo que falta: %s" % " y ".join(job.extras_left)
	_light_next()


func _with_article(id: String) -> String:
	return {"lettuce": "la LECHUGA", "tomato": "el TOMATE", "cheese": "el QUESO", "patty": "la CARNE", "bun_top": "el PAN de arriba"}.get(id, str(NAMES.get(id, id)))


## El siguiente ingrediente late en la bandeja; los demás se apagan un poco.
func _light_next() -> void:
	if tray == null or not is_instance_valid(tray):
		return
	for b: Node in tray.find_children("Add_*", "Button", true, false):
		var id: String = str(b.name).trim_prefix("Add_")
		var on: bool = id == job.want() or (job.want() == "" and job.extras_left.has(id))
		var c := b as Control
		c.modulate = Color.WHITE if on else Color(0.62, 0.62, 0.68)
		if c.has_meta("tw"):
			(c.get_meta("tw") as Tween).kill()
			c.remove_meta("tw")
			c.scale = Vector2.ONE
		if on and falling == null:
			c.pivot_offset = Vector2(c.size.x / 2.0, 62.0)
			var tw: Tween = c.create_tween().set_loops()
			tw.tween_property(c, "scale", Vector2.ONE * 1.07, 0.35)
			tw.tween_property(c, "scale", Vector2.ONE, 0.35)
			c.set_meta("tw", tw)


## Ticket con la hamburguesa de arriba abajo, cada capa con su dibujo y su nombre. ✔ puesta, ▶ la que toca.
func _ticket() -> void:
	if ticket_p != null:
		ticket_p.queue_free()
	var t: Dictionary = job.tickets[job.ticket_i]
	ticket_p = Kit.panel(Color.WHITE, 16, 4, 8, Kit.ORANGE, 5)
	ticket_p.name = "BurgerTicket"
	ticket_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := Kit.vbox(3)
	v.add_child(Kit.text("PEDIDO %d DE %d" % [job.ticket_i + 1, job.tickets.size()], 19, Color("c25b00")))
	var layers: Array = t["layers"]
	for i: int in range(layers.size() - 1, -2, -1):
		v.add_child(_ticket_row(str(layers[i]) if i >= 0 else "bun_bottom", "PAN" if i < 0 else str(NAMES[layers[i]]), i < job.layer_i, i == job.layer_i))
	for e: String in t["extras"]:
		var left: bool = job.extras_left.has(e)
		v.add_child(_ticket_row(str(Cafe.item(e)["model"]), "PATATAS" if e == "patatas" else "BEBIDA", not left, left and job.want() == ""))
	ticket_p.add_child(v)
	Kit.place(ui, ticket_p, Vector2(14, 236))


func _ticket_row(model: String, label: String, done: bool, now: bool) -> Control:
	var p := Kit.panel(Color("ffe08a") if now else Color("eef2f8"), 10, 0, 3, Kit.ORANGE if now else Color(0, 0, 0, 0), 3 if now else 0)
	p.name = "Row_" + model
	var h := Kit.hbox(5)
	var mark := Kit.text("✔" if done else ("▶" if now else ""), 20, Color("2a8a3a") if done else Kit.ORANGE)
	mark.custom_minimum_size = Vector2(24, 0)
	h.add_child(mark)
	h.add_child(Kit.thumb(model, 44))
	var l := Kit.text(label, 19, Kit.NAVY)
	l.custom_minimum_size = Vector2(98, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	h.add_child(l)
	p.add_child(h)
	if done:
		p.modulate = Color(1, 1, 1, 0.5)
	return p


func _tray() -> void:
	if tray != null:
		tray.queue_free()
	tray = Kit.panel(Color(1, 1, 1, 0.97), 24, 5, 10)
	var h := Kit.hbox(7)
	var list: Array = [["lettuce", "lettuce"], ["tomato", "tomato"], ["cheese", "cheese"], ["patty", "patty"], ["bun_top", "bun_top"]]
	for e: String in ["patatas", "refresco"]:
		if (job.tickets as Array).any(func(t: Dictionary) -> bool: return (t["extras"] as Array).has(e)):
			list.append([e, str(Cafe.item(e)["model"])])
	for e: Array in list:
		var id: String = e[0]
		var col := Color(str(COLORS.get(id, "e8494f" if id == "patatas" else "2f74d8")))
		var b := Kit.button("", col, 18, 0, 124)
		b.name = "Add_" + id
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := Kit.vbox(2)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		var ct := CenterContainer.new()
		ct.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ct.add_child(Kit.thumb(str(e[1]), 66 if list.size() < 7 else 58))
		v.add_child(ct)
		v.add_child(Kit.text(str(NAMES.get(id, "PATATAS" if id == "patatas" else "BEBIDA")), 18, Kit.WHITE, 7, col.darkened(0.6)))
		b.add_child(v)
		b.pressed.connect(func() -> void: _add(id))
		h.add_child(b)
	tray.add_child(h)
	Kit.place(ui, tray, Vector2(12, screen_h() - 196.0), Vector2(696, 0))


func _add(id: String) -> void:
	if finished or paused or phase != "build":
		return
	if id in ["patatas", "refresco"]:
		if job.add_extra(id):
			var side: float = -1.0 if id == "patatas" else 1.0
			var n: Node3D = Kit.m3(str(Cafe.item(id)["model"]), root3, Vector3(side * 2.1, 3.0, 1.2), 1.7, 0.3)
			n.create_tween().tween_property(n, "position:y", 1.08, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			Sfx.play("plop")
			_ticket()
			_check()
		else:
			float_text("No lo ha pedido", false)
		return
	if falling != null:
		return
	if id != job.want():
		job.q_n += 1
		float_text("Ahora toca " + _with_article(job.want()) if job.want() != "" else "Falta el acompañamiento", false)
		return
	fall_id = id
	swing_t = 0.0
	falling = Kit.m3(id, root3, PLATE + Vector3(-1.6, stack_y + 1.7, 0), S)
	_hint()


func _unhandled_input(e: InputEvent) -> void:
	var t := e as InputEventScreenTouch
	if t == null or not t.pressed or finished or paused:
		return
	if phase == "grill":
		var best: int = -1
		var bd: float = 105.0
		for i: int in meats.size():
			if bool(job.patties[i]["out"]):
				continue
			var d: float = sp(meats[i].get_meta("at")).distance_to(t.position)
			if d < bd:
				bd = d
				best = i
		if best >= 0:
			_turn(best)
	elif phase == "build" and falling != null:
		_drop()


func _drop() -> void:
	var n: Node3D = falling
	falling = null
	var off: float = n.position.x - last_x
	var q: float = job.drop(fall_id, off)
	var y: float = PLATE.y + 0.08 + stack_y
	var tw := n.create_tween()
	tw.tween_property(n, "position:y", y, 0.16).set_ease(Tween.EASE_IN)
	if q <= 0.0:
		float_text("¡Se cae!", false)
		tw.tween_property(n, "position", Vector3(signf(off) * 3.2, 0.6, 2.6), 0.3)
		tw.parallel().tween_property(n, "rotation:z", -signf(off) * 2.0, 0.3)
		tw.tween_callback(n.queue_free)
		_hint()
		return
	float_text("¡Perfecto!" if q >= 1.0 else ("Bien" if q >= 0.7 else "Torcida"), q >= 0.7, Vector2(430, 420))
	# Se asienta un poco hacia el centro, para que un fallo no arrastre toda la torre
	last_x = n.position.x * 0.6
	tw.parallel().tween_property(n, "position:x", last_x, 0.16)
	stack_y += float(HEIGHT[fall_id]) * S
	tw.tween_callback(func() -> void:
		if is_instance_valid(n):
			Sfx.play("plop")
			bounce(n))
	_ticket()
	_check()


func _check() -> void:
	_hint()
	if not job.ticket_ready():
		return
	phase = "wait"
	var q: float = job.deliver()
	await get_tree().create_timer(0.35).timeout
	if finished:
		return
	float_text("¡Listo!" if q >= 0.6 else "Un poco torcida", q >= 0.6, Vector2(360, 640))
	Sfx.play("cash")
	await get_tree().create_timer(0.6).timeout
	if not finished:
		_build()


func process_game(delta: float) -> void:
	for p: Node3D in people:
		if is_instance_valid(p):
			p.position.y = absf(sin(time_left * 2.4 + float(p.get_meta("t")))) * 0.07
	if phase == "grill":
		for i: int in job.cook(delta):
			_turn(i, true)
	elif phase == "build" and falling != null:
		swing_t += delta
		falling.position.x = PLATE.x - cos(swing_t * swing_v * (2.6 + job.layer_i * 0.25)) * 1.6
	over.queue_redraw()


func _pay() -> Dictionary:
	if _paid:
		return {}
	_paid = true
	if not from_cafe:
		return {}
	var q: float = job.quality()
	var n: int = job.qualities.size()
	var out: Dictionary = Cafe.finish_shift(company, k, n, 0, job.served, int(round(n * q * 3.0 * float(Cafe.cfg(k)["shift"]["tip"]))) if q > 0.7 else 0, q)
	Game.save()
	return out


func abandon() -> void:
	_pay()


func results() -> Dictionary:
	var q: float = job.quality()
	var n: int = job.qualities.size()
	var all: bool = n >= job.tickets.size()
	var stars: int = 0 if n == 0 else (3 if q >= 0.84 and all else (2 if q >= 0.62 and n * 2 >= job.tickets.size() else 1))
	var lines: Array[String] = ["Comandas servidas: %d de %d" % [n, job.tickets.size()], "Calidad: %d %%" % int(round(q * 100.0))]
	var out: Dictionary = _pay()
	if not out.is_empty():
		lines.append("Ventas %d · propinas %d · ingredientes −%d" % [int(out["sales"]), int(out["tips"]), int(out["cost"])])
		lines.append("Ganas %d monedas" % int(out["net"]))
	return {"stars": stars, "lines": lines}


func can_retry() -> bool:
	return not from_cafe or Cafe.shift_size(k) >= 3
