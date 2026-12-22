class_name ReceptionScreen
extends MinigameScreen
## Recepción · Control de entrada: cada caja a su palé o a rechazo, según el albarán.

const ZONES: Array[Vector3] = [Vector3(-3.6, 0, -0.9), Vector3(-3.6, 0, 2.5), Vector3(3.6, 0, -0.9), Vector3(3.6, 0, 2.5)]
const REJECT := Vector3(0, 0, 4.3)
const TABLE := Vector3(0, 0.84, 0.7)

var check: ReceptionCheck
var box_node: Node3D
var queue_nodes: Array[Node3D] = []
var dragging: bool = false
var stacks: Array[int] = [0, 0, 0, 0]
var tag: PanelContainer
var zone_labels: Array[Label] = []
var albaran: Array[Label] = []
var busy: bool = false


func section() -> String:
	return "Recepción"


func objective() -> String:
	return "Revisa la descarga del camión con el albarán"


func setup_world() -> void:
	pick_slots()
	var today: int = int(Time.get_unix_time_from_system() / 86400.0)
	var with_expiry: bool = bool(Catalog.factory_type(type_id).get("expires", true))
	if from_factory:
		var damaged: int = mini(int(f["defects"]), 3)
		var expired: int = mini(int(f.get("expired", 0)), 2)
		var good: int = mini(int(f["incoming"]) - company.bad_boxes(f), 10)
		check = ReceptionCheck.new(randi(), today, 1, maxi(good, 0), damaged, expired, with_expiry)
	else:
		check = ReceptionCheck.new(randi(), today, 1, -1, 3, -1, with_expiry)
	time_left = float(Catalog.data()["reception"]["time"])
	Kit.world(self, Color("9fb4d6"), Color("d4dcf0"))
	Kit.m3("floor_tiles", self)
	Kit.m3("back_wall", self, Vector3(0, 0, -10))
	Kit.m3("truck", self, Vector3(0, 0, -8.2), 1.0, PI / 2)
	Kit.m3("conveyor", self, Vector3(0, 0, -2.4), 1.0, PI / 2)
	Kit.box3(self, Vector3(1.6, 0.8, 1.4), Vector3(0, 0.4, 0.7), Color("8a94a8"))
	Kit.box3(self, Vector3(1.7, 0.06, 1.5), Vector3(0, 0.82, 0.7), Color("d3d9e4"))
	for k: int in 4:
		Kit.box3(self, Vector3(2.4, 0.03, 2.4), ZONES[k] + Vector3(0, 0.02, 0), Color(liquid(k), 0.55), true)
		Kit.m3("pallet", self, ZONES[k], 1.0)
	Kit.m3("wheelie_red", self, REJECT, 1.6)
	Kit.m3("worker_tablet", self, Vector3(2.1, 0, -2.3), 1.1, -0.6)
	Kit.m3("forklift", self, Vector3(-5.6, 0, -4.5), 1.0, 0.8)
	# Un poco más cerca que en v0.4 para distinguir bien el estado de cada caja.
	cam = Kit.camera(self, Vector3(0, 9.8, 6.4), Vector3(0, 0, 0.55), 50.0)
	for i: int in 3:
		_spawn_box(i)


func setup_ui() -> void:
	var p := Kit.panel(Kit.WHITE, 18, 5, 8)
	var row := Kit.hbox(8)
	row.add_child(Kit.text("ALBARÁN", 18, Kit.NAVY))
	for k: int in 4:
		row.add_child(Kit.thumb(model(k), 40))
		var l := Kit.text("", 20, Kit.NAVY)
		albaran.append(l)
		row.add_child(l)
	p.add_child(row)
	Kit.place(ui, p, Vector2(0, 232))
	p.reset_size()
	p.position.x = (720 - p.get_combined_minimum_size().x) / 2.0
	var today := Kit.panel(Kit.NAVY, 14, 0, 6)
	today.add_child(Kit.text("Hoy: " + _date(check.today), 20, Kit.WHITE))
	Kit.place(ui, today, Vector2(250, 300))
	for k: int in 4:
		var l := Kit.text("", 20, Kit.WHITE, 6)
		zone_labels.append(l)
		var at: Vector2 = sp(ZONES[k] + Vector3(0, 0.1, 0.9))
		Kit.place(ui, l, at - Vector2(70, 0), Vector2(140, 30))
	var rl := Kit.text("RECHAZO", 22, Kit.WHITE, 8, Color("8a1d22"))
	Kit.place(ui, rl, sp(REJECT + Vector3(0, 1.6, 0)) - Vector2(70, 20), Vector2(140, 30))
	var bad: String = "rota, mojada, caducada" if check.expires else "rota, mojada"
	info("Arrastra cada caja a su palé. Si está %s o no viene en el albarán, a RECHAZO: aceptarla te costará dinero." % bad, screen_h() - 200)
	_refresh()
	_show_current()


func _date(day: int) -> String:
	var d: Dictionary = Time.get_date_dict_from_unix_time(day * 86400)
	return "%02d/%02d/%d" % [d["day"], d["month"], d["year"]]


func _box_model(b: Dictionary) -> Node3D:
	var model: String = {"golpe": "box_broken", "mojada": "box_soaked"}.get(str(b["defect"]), "box")
	var n: Node3D = Kit.m3(model, self, Vector3.ZERO, 1.25)
	Kit.box3(n, Vector3(0.34, 0.02, 0.34), Vector3(0.14, 0.58, 0.14), liquid(int(b["kind"])), true)
	return n


func _spawn_box(offset: int) -> void:
	var idx: int = check.index + offset
	if idx >= check.boxes.size():
		return
	var n: Node3D = _box_model(check.boxes[idx])
	n.position = TABLE if offset == 0 else Vector3(0, 0.78, -1.0 - offset * 1.2)
	if offset == 0:
		box_node = n
	else:
		queue_nodes.append(n)


func _refresh() -> void:
	for k: int in 4:
		albaran[k].text = "%d/%d" % [check.received[k], check.expected[k]]
		albaran[k].label_settings.font_color = Color("2a8a3a") if check.received[k] >= check.expected[k] else Kit.NAVY
		zone_labels[k].text = "%s %d/%d" % [product(k)["name"], check.received[k], check.expected[k]]
		var w: float = maxf(140.0, zone_labels[k].get_combined_minimum_size().x)
		zone_labels[k].size.x = w
		zone_labels[k].position.x = clampf(sp(ZONES[k] + Vector3(0, 0.1, 0.9)).x - w / 2.0, 6.0, 714.0 - w)
	set_progress(check.progress())


## Ficha de la caja en la mesa: fija bajo la escena para no tapar los palés ni sus rótulos.
func _show_current() -> void:
	if tag != null:
		tag.queue_free()
		tag = null
	if check.done() or box_node == null:
		return
	var b: Dictionary = check.current()
	tag = Kit.panel(Color("fffbe6"), 14, 4, 10, Color("c98a2c"), 3)
	tag.name = "BoxTag"
	var r := Kit.hbox(10)
	r.add_child(Kit.thumb(model(int(b["kind"])), 54))
	var col := Kit.vbox(0)
	var nm := Kit.text(str(product(int(b["kind"]))["name"]), 24, Kit.NAVY)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(nm)
	var lot := Kit.text("Lote " + str(b["lot"]), 17, Color("5a648c"))
	lot.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(lot)
	r.add_child(col)
	var exp_l := Kit.text("Caduca: " + _date(int(b["expires"])) if check.expires else "Sin caducidad", 22, Kit.NAVY)
	exp_l.custom_minimum_size = Vector2(250, 0)
	r.add_child(exp_l)
	tag.add_child(r)
	Kit.place(ui, tag, Vector2(0, screen_h() - 320))
	tag.reset_size()
	tag.position.x = (720 - tag.get_combined_minimum_size().x) / 2.0


func _unhandled_input(e: InputEvent) -> void:
	if finished or busy or box_node == null:
		return
	var t := e as InputEventScreenTouch
	if t != null and t.index == 0:
		if t.pressed:
			dragging = t.position.distance_to(sp(box_node.position + Vector3(0, 0.4, 0))) < 110.0
		elif dragging:
			dragging = false
			_drop(plane_point(t.position, 0.0))
		return
	var d := e as InputEventScreenDrag
	if d != null and dragging:
		box_node.position = plane_point(d.position, 1.2)


func _drop(p: Vector3) -> void:
	var best: int = -2
	var dist: float = 2.0
	for k: int in 4:
		var dd: float = Vector2(p.x, p.z).distance_to(Vector2(ZONES[k].x, ZONES[k].z))
		if dd < dist:
			dist = dd
			best = k
	if Vector2(p.x, p.z).distance_to(Vector2(REJECT.x, REJECT.z)) < dist:
		best = -1
	if best == -2:
		box_node.create_tween().tween_property(box_node, "position", TABLE, 0.2)
		return
	var accept: bool = best >= 0
	var msg: String = check.decide(accept, best)
	var good: bool = msg in ["Correcto", "Bien rechazada"]
	if ReceptionCheck.is_bad_accept(msg):
		var fine: int = company.bad_accept_fine(f) if from_factory else 12
		msg += "\n-%d monedas" % fine
	float_text(msg, good)
	busy = true
	var n: Node3D = box_node
	box_node = null
	var tw := n.create_tween()
	if accept:
		var spot: Vector3 = ZONES[best] + Vector3(-0.4 + (stacks[best] % 2) * 0.8, 0.24 + (stacks[best] / 4) * 0.72, -0.4 + (stacks[best] / 2 % 2) * 0.8)
		stacks[best] += 1
		tw.tween_property(n, "position", spot, 0.22).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(n, "scale", Vector3.ONE * 0.95, 0.1)
	else:
		tw.tween_property(n, "position", REJECT + Vector3(0, 2.0, 0), 0.18)
		tw.tween_property(n, "position", REJECT + Vector3(0, 0.8, 0), 0.15)
		tw.tween_callback(n.queue_free)
	if good:
		burst(n.position + Vector3(0, 0.6, 0), Color("fff26b"))
	_refresh()
	tw.tween_callback(_advance)


func _advance() -> void:
	busy = false
	if check.done():
		end_game("¡Descarga revisada!")
		return
	if not queue_nodes.is_empty():
		box_node = queue_nodes.pop_front()
		box_node.create_tween().tween_property(box_node, "position", TABLE, 0.3)
	for n: Node3D in queue_nodes:
		n.create_tween().tween_property(n, "position:z", n.position.z + 1.2, 0.3)
	_spawn_box(2)
	_show_current()


func results() -> Dictionary:
	var lines: Array[String] = ["Aceptadas: %d · fallos: %d" % [check.accepted_total(), check.mistakes]]
	var errs: Dictionary = {}
	for l: String in check.log:
		if not l in ["Correcto", "Bien rechazada"]:
			errs[l] = int(errs.get(l, 0)) + 1
	for k: String in errs:
		lines.append("%s ×%d" % [k, errs[k]])
	if from_factory:
		lines.append_array(company.finish_reception(f, check, check.stars())["lines"])
	return {"stars": check.stars(), "lines": lines}
