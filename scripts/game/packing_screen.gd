class_name PackingScreen
extends MinigameScreen
## Empaquetado · Preparar pedido: elegir caja, encajar las piezas, cerrar las solapas, precintar y
## pegar la etiqueta correcta. Los pedidos grandes se reparten en varias cajas.

const CELL: float = 0.95
const ORIGIN := Vector3(0, 0.95, -0.3)
const SLOTS: Array[float] = [-2.5, -0.85, 0.85, 2.5]
const BELT_Z: float = 3.3
const BIN := Vector3(3.7, 0, 1.9)
const WALL: float = 0.7
const KRAFT := Color("b98a5e")

var box: PackingBox
var orders_done: int = 0
var orders_target: int = 3
var phase: String = "choose"
var carton: Node3D
var ghosts: Node3D
var slots: Array = [null, null, null, null]
var queue: Array[Dictionary] = []
var drag_slot: int = -1
var press_pos := Vector2.ZERO
var tape: MeshInstance3D
var roll: Node3D
var walls: Node3D
## Solapas de la caja: {node, mesh, short, open, closed}. Primero se pliegan las cortas.
var flaps: Array[Dictionary] = []
var box_h: float = WALL
## Cajas del pedido actual, por cuál va y cuántas unidades vale cada pieza.
var boxes: Array[PackingBox] = []
var box_i: int = 0
var unit: int = 1
var boxes_total: int = 1
var boxes_done: int = 0
var labels_row: HBoxContainer
var label_opts: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var seal: float = 0.0
var seal_last: float = 0.0
var choose_row: HBoxContainer
var order_row: HBoxContainer
var order_panel: PanelContainer
var ship_l: Label
var clear_b: Button
var clients: Array = []
var real_orders: Array[int] = []
var order_idx: int = -1


func section() -> String:
	return "Empaquetado"


func objective() -> String:
	return "Prepara %s: encaja, cierra y etiqueta" % ("el pedido" if orders_target == 1 else "%d pedidos" % orders_target)


func setup_world() -> void:
	orders_target = int(Catalog.data()["packing"]["orders"])
	time_left = float(Catalog.data()["packing"]["time"])
	_rng.randomize()
	var group: String = str(Catalog.factory_type(type_id)["season"])
	clients = Catalog.data()["clients"][group]
	if from_factory:
		company.split_partial(f)
		# Hasta 3 pedidos por partida, sin pasar de 4 cajas en total
		var pk: Dictionary = Catalog.data()["packing"]
		var total: int = 0
		var pieces: int = 0
		for i: int in company.packable_orders(f).slice(0, 3):
			var need: Array = f["orders"][i]["need"]
			var pl: Dictionary = PackingBox.plan(0, _slots_of(need).map(func(k: int) -> int: return Company.at(need, k)))
			var n: int = (pl["boxes"] as Array).size()
			if not real_orders.is_empty() and total + n > int(pk["max_boxes"]):
				break
			real_orders.append(i)
			total += n
			for b: PackingBox in pl["boxes"]:
				pieces += b.area_needed()
		orders_target = maxi(real_orders.size(), 1)
		boxes_total = maxi(total, 1)
		time_left = maxf(90.0, float(pk["base"]) + float(pk["per_piece"]) * pieces + float(pk["per_box"]) * total)
	else:
		boxes_total = orders_target
	Kit.world(self, Color("9fb4d6"), Color("d4dcf0"))
	backdrop()
	Kit.box3(self, Vector3(5.4, 0.85, 4.6), Vector3(0, 0.42, -0.3), Color("8a94a8"))
	Kit.box3(self, Vector3(5.5, 0.08, 4.7), Vector3(0, 0.88, -0.3), Color("d3d9e4"))
	for x: float in [-3.0, 0.0, 3.0]:
		Kit.m3("conveyor", self, Vector3(x, 0, BELT_Z))
	Kit.m3("wheelie_red", self, BIN, 1.3)
	roll = Kit.m3("tape_roll", self, Vector3(-3.4, 0.92, -1.8), 1.0)
	Kit.m3("arm_yellow", self, Vector3(-4.6, 0, -1.0), 1.0, 0.4)
	Kit.m3("pallet_stack", self, Vector3(4.8, 0, -3.0), 1.0)
	cam = Kit.camera(self, Vector3(0, 10.5, 8.4), Vector3(0, 0.4, 0.75), 46.0)
	ghosts = Node3D.new()
	add_child(ghosts)
	_new_order()


func setup_ui() -> void:
	order_panel = Kit.panel(Kit.WHITE, 18, 5, 8)
	var ov := Kit.vbox(2)
	order_row = Kit.hbox(8)
	order_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ov.add_child(order_row)
	ship_l = Kit.text("", 18, Color("5a648c"))
	ov.add_child(ship_l)
	order_panel.add_child(ov)
	Kit.place(ui, order_panel, Vector2(0, 222))
	labels_row = Kit.hbox(12)
	labels_row.name = "Labels"
	labels_row.visible = false
	Kit.place(ui, labels_row, Vector2(10, screen_h() - 222))
	choose_row = Kit.hbox(12)
	for i: int in PackingBox.BOXES.size():
		var s: Vector2i = PackingBox.BOXES[i]
		var b := Kit.button("CAJA\n%d×%d" % [s.x, s.y], Color("c98a2c"), 24, 160, 96)
		b.name = "Box%d" % i
		b.pressed.connect(_choose.bind(i))
		choose_row.add_child(b)
	Kit.place(ui, choose_row, Vector2(0, screen_h() - 140))
	choose_row.reset_size()
	choose_row.position.x = (720 - choose_row.get_combined_minimum_size().x) / 2.0
	clear_b = Kit.button("VACIAR CAJA", Kit.RED, 22, 240, 70)
	clear_b.name = "Clear"
	clear_b.visible = false
	clear_b.pressed.connect(func() -> void:
		box.clear()
		for c: Node in carton.get_children():
			if c.has_meta("piece"):
				queue.append({"kind": int(c.get_meta("piece")), "rot": false})
				c.queue_free()
		_fill_slots()
		_update_order())
	Kit.place(ui, clear_b, Vector2(240, screen_h() - 120))
	_update_order()
	info("Elige la caja más pequeña en la que quepa el pedido.", screen_h() - 260)


func _new_order() -> void:
	if from_factory and orders_done < real_orders.size():
		order_idx = real_orders[orders_done]
		var need: Array = f["orders"][order_idx]["need"]
		pick_slots(_slots_of(need))
		var pl: Dictionary = PackingBox.plan(randi(), kinds.map(func(k: int) -> int: return Company.at(need, k)))
		unit = int(pl["unit"])
		boxes = pl["boxes"]
	else:
		boxes = [PackingBox.new(randi())]
	box_i = 0
	_next_box()


## Productos que lleva un pedido.
static func _slots_of(need: Array) -> Array[int]:
	var used: Array[int] = []
	for k: int in need.size():
		if int(need[k]) > 0:
			used.append(k)
	return used


func _next_box() -> void:
	box = boxes[box_i]
	phase = "choose"
	queue.clear()
	for k: int in 5:
		for n: int in box.need[k]:
			queue.append({"kind": k, "rot": false})
	for n: int in 2:
		queue.append({"kind": randi() % (4 if from_factory else 5), "rot": false, "extra": true})
	queue.shuffle()
	for i: int in 4:
		if slots[i] != null:
			(slots[i]["node"] as Node3D).queue_free()
		slots[i] = null
	if choose_row != null:
		choose_row.visible = true
		_update_order()
		info("Elige la caja más pequeña en la que quepa todo." if boxes.size() == 1 else "No cabe en una sola caja: prepara la %d de %d." % [box_i + 1, boxes.size()])


## Datos de la etiqueta correcta de esta caja.
func label_data() -> Dictionary:
	var o: Dictionary = f["orders"][order_idx] if from_factory and order_idx >= 0 else {"client": clients[orders_done % clients.size()]}
	var inside: Array[int] = []
	for k: int in 4:
		if box.need[k] > 0:
			inside.append(kinds[k])
	return {"client": str(o["client"]), "city": ParcelLabel.city(o), "care": ParcelLabel.care(type_id, inside), "box": box_i + 1, "boxes": boxes.size()}


func _update_order() -> void:
	for c: Node in order_row.get_children():
		c.queue_free()
	var ld: Dictionary = label_data()
	ship_l.text = "%s · %s · %s%s%s" % [ld["client"], ld["city"], ParcelLabel.CARE_NAMES[ld["care"]], " · Caja %d de %d" % [ld["box"], ld["boxes"]] if boxes.size() > 1 else "", " · piezas de %d uds" % unit if unit > 1 else ""]
	for k: int in 5:
		if box.need[k] > 0:
			order_row.add_child(Kit.thumb(_model_for(k), 44))
			order_row.add_child(Kit.text("%d/%d" % [box.placed[k], box.need[k]], 23, Color("2a8a3a") if box.remaining(k) == 0 else Kit.NAVY))
	order_panel.reset_size()
	order_panel.position.x = (720 - order_panel.get_combined_minimum_size().x) / 2.0
	set_progress((boxes_done + (0.0 if phase == "choose" else (0.4 if phase == "fill" else 0.7))) / float(boxes_total))
	if clear_b != null:
		clear_b.visible = phase == "fill" and box.stuck()


func _choose(i: int) -> void:
	if phase != "choose":
		return
	var had: int = box.mistakes
	if not box.choose_box(i):
		float_text("No cabe todo", false)
		return
	float_text("Caja justa" if box.mistakes == had else "Caja demasiado grande", box.mistakes == had)
	choose_row.visible = false
	_build_carton()
	phase = "fill"
	_fill_slots()
	_update_order()
	info("Arrastra a la caja lo del pedido y al cubo lo que sobra.%s" % (" Toca un pack para girarlo." if box.need[PackingBox.PACK] > 0 else ""))


func _build_carton() -> void:
	if carton != null:
		carton.queue_free()
	carton = Node3D.new()
	add_child(carton)
	carton.position = ORIGIN
	var w: float = box.size.x * CELL
	var d: float = box.size.y * CELL
	var kraft: Color = KRAFT
	box_h = WALL
	Kit.box3(carton, Vector3(w + 0.2, 0.08, d + 0.2), Vector3(0, 0.04, 0), kraft.darkened(0.15))
	walls = Node3D.new()
	carton.add_child(walls)
	walls.scale.y = WALL
	flaps.clear()
	for s: float in [-1.0, 1.0]:
		Kit.box3(walls, Vector3(w + 0.2, 1.0, 0.1), Vector3(0, 0.5, s * (d / 2.0 + 0.05)), kraft)
		Kit.box3(walls, Vector3(0.1, 1.0, d + 0.2), Vector3(s * (w / 2.0 + 0.05), 0.5, 0), kraft)
		# Solapa corta (delante y detrás) y solapa larga (lados): las largas se juntan en el centro
		_add_flap(Vector3(0, 0, s * (d / 2.0 + 0.05)), Vector3(w + 0.1, 0.05, 0.6), Vector3(0, 0, -s * 0.3), Vector3(s * (PI + 0.6), 0, 0), true)
		var half: float = w / 2.0 + 0.05
		_add_flap(Vector3(s * half, 0.05, 0), Vector3(half - 0.02, 0.05, d + 0.2), Vector3(-s * half / 2.0, 0, 0), Vector3(0, 0, -s * (PI + 0.35)), false)
	for x: int in range(1, box.size.x):
		Kit.box3(carton, Vector3(0.03, 0.01, d), Vector3(x * CELL - w / 2.0, 0.09, 0), kraft.darkened(0.3))
	for y: int in range(1, box.size.y):
		Kit.box3(carton, Vector3(w, 0.01, 0.03), Vector3(0, 0.09, y * CELL - d / 2.0), kraft.darkened(0.3))
	carton.scale = Vector3(0.2, 0.2, 0.2)
	carton.create_tween().tween_property(carton, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK)


func _add_flap(hinge: Vector3, size: Vector3, center: Vector3, open: Vector3, short: bool) -> void:
	var n := Node3D.new()
	carton.add_child(n)
	n.position = hinge + Vector3(0, WALL, 0)
	n.rotation = open
	var m := Kit.box3(n, size, center, KRAFT.lightened(0.12 if short else 0.2))
	flaps.append({"node": n, "mesh": m, "y": hinge.y, "short": short, "closed": false})


func _cell_center(c: Vector2i, s: Vector2i) -> Vector3:
	var w: float = box.size.x * CELL
	var d: float = box.size.y * CELL
	return ORIGIN + Vector3((c.x + s.x / 2.0) * CELL - w / 2.0, 0.09, (c.y + s.y / 2.0) * CELL - d / 2.0)


func _model_for(kind: int) -> String:
	if kind == PackingBox.PACK:
		return str(Catalog.factory_type(type_id)["big_item"]["model"])
	return model(kind)


func _piece_node(kind: int, rot: bool) -> Node3D:
	var big: bool = kind == PackingBox.PACK
	var n: Node3D = Kit.m3(_model_for(kind), self, Vector3.ZERO, (1.7 if _model_for(kind) == "pack_agua" else 1.15) if big else 1.9)
	if big and _model_for(kind) != "pack_agua":
		n.scale = Vector3(2.2, 1.1, 1.1)
	n.rotation.y = PI / 2 if rot else 0.0
	return n


func _fill_slots() -> void:
	for i: int in 4:
		if slots[i] == null and not queue.is_empty():
			var q: Dictionary = queue.pop_front()
			var n: Node3D = _piece_node(int(q["kind"]), bool(q["rot"]))
			n.position = Vector3(SLOTS[i] - 4.0, 0.78, BELT_Z)
			n.create_tween().tween_property(n, "position:x", SLOTS[i], 0.35)
			slots[i] = {"kind": q["kind"], "rot": q["rot"], "node": n}


func _unhandled_input(e: InputEvent) -> void:
	if finished:
		return
	var t := e as InputEventScreenTouch
	if t != null and t.index == 0:
		if phase == "close":
			if t.pressed:
				_fold_at(t.position)
			return
		if phase == "seal":
			seal_last = plane_point(t.position, ORIGIN.y + box_h).z
			return
		if phase != "fill":
			return
		if t.pressed:
			press_pos = t.position
			drag_slot = -1
			for i: int in 4:
				if slots[i] != null and t.position.distance_to(sp((slots[i]["node"] as Node3D).position + Vector3(0, 0.5, 0))) < 80.0:
					drag_slot = i
		elif drag_slot >= 0:
			var i: int = drag_slot
			drag_slot = -1
			for c: Node in ghosts.get_children():
				c.queue_free()
			if t.position.distance_to(press_pos) < 20.0:
				_rotate(i)
			else:
				_drop(i, plane_point(t.position, 1.0))
		return
	var d := e as InputEventScreenDrag
	if d == null:
		return
	if phase == "seal":
		var z: float = plane_point(d.position, ORIGIN.y + box_h).z
		seal += absf(z - seal_last)
		seal_last = z
		_update_tape()
	elif phase == "fill" and drag_slot >= 0:
		var n: Node3D = slots[drag_slot]["node"]
		var p1: Vector3 = plane_point(d.position, 1.0)
		n.position = p1 + Vector3(0, 0.5, 0)
		_ghost(drag_slot, p1)


func _target_cell(i: int, p: Vector3) -> Vector2i:
	var s: Vector2i = PackingBox.piece_size(int(slots[i]["kind"]), bool(slots[i]["rot"]))
	var w: float = box.size.x * CELL
	var d: float = box.size.y * CELL
	var lx: float = p.x - ORIGIN.x + w / 2.0 - (s.x - 1) * CELL / 2.0
	var lz: float = p.z - ORIGIN.z + d / 2.0 - (s.y - 1) * CELL / 2.0
	return Vector2i(floori(lx / CELL), floori(lz / CELL))


func _ghost(i: int, p: Vector3) -> void:
	for c: Node in ghosts.get_children():
		c.queue_free()
	var k: int = int(slots[i]["kind"])
	var rot: bool = bool(slots[i]["rot"])
	var cell: Vector2i = _target_cell(i, p)
	var s: Vector2i = PackingBox.piece_size(k, rot)
	if cell.x < -1 or cell.y < -1 or cell.x > box.size.x or cell.y > box.size.y:
		return
	var ok: bool = box.fits(k, cell, rot)
	var g := Kit.box3(ghosts, Vector3(s.x * CELL - 0.08, 0.04, s.y * CELL - 0.08), _cell_center(cell, s) + Vector3(0, 0.03, 0), Color(0.3, 1, 0.4, 0.6) if ok else Color(1, 0.3, 0.3, 0.6), true)
	g.name = "Ghost"


func _rotate(i: int) -> void:
	if int(slots[i]["kind"]) != PackingBox.PACK:
		return
	slots[i]["rot"] = not bool(slots[i]["rot"])
	var n: Node3D = slots[i]["node"]
	n.create_tween().tween_property(n, "rotation:y", PI / 2 if bool(slots[i]["rot"]) else 0.0, 0.15)


func _return(i: int) -> void:
	var n: Node3D = slots[i]["node"]
	n.create_tween().tween_property(n, "position", Vector3(SLOTS[i], 0.78, BELT_Z), 0.2)


func _drop(i: int, p: Vector3) -> void:
	var k: int = int(slots[i]["kind"])
	var n: Node3D = slots[i]["node"]
	if Vector2(p.x, p.z).distance_to(Vector2(BIN.x, BIN.z)) < 1.4:
		if box.remaining(k) > 0:
			queue.append({"kind": k, "rot": false})
			float_text("Era del pedido: vuelve a la cinta", false)
		else:
			float_text("Retirado", true)
		var tw := n.create_tween()
		tw.tween_property(n, "position", BIN + Vector3(0, 1.4, 0), 0.2)
		tw.tween_callback(n.queue_free)
		slots[i] = null
		_fill_slots()
		return
	var cell: Vector2i = _target_cell(i, p)
	var rot: bool = bool(slots[i]["rot"])
	var res: String = box.place(k, cell, rot)
	if res == "ok":
		var s: Vector2i = PackingBox.piece_size(k, rot)
		n.reparent(carton)
		n.set_meta("piece", k)
		n.create_tween().tween_property(n, "global_position", _cell_center(cell, s), 0.12)
		get_tree().create_timer(0.13).timeout.connect(func() -> void:
			if is_instance_valid(n):
				bounce(n))
		burst(_cell_center(cell, s) + Vector3(0, 0.5, 0), Color("fff26b"), 6)
		slots[i] = null
		_fill_slots()
		_update_order()
		if box.complete():
			_start_close()
	else:
		float_text("No está en el pedido" if res == "no_pedido" else "No cabe ahí", false)
		_return(i)
		_update_order()


## Caja llena: las paredes suben hasta tapar los productos y toca plegar las solapas.
func _start_close() -> void:
	phase = "close"
	float_text("¡Caja llena!", true)
	info("Toca las solapas para cerrarlas: primero las dos cortas y después las largas.")
	var top: float = WALL
	for c: Node in carton.get_children():
		if c.has_meta("piece"):
			top = maxf(top, Kit._aabb(c, Transform3D(Basis.from_scale((c as Node3D).scale), Vector3.ZERO)).size.y + 0.16)
	box_h = minf(top, 1.6)
	var tw := carton.create_tween().set_parallel()
	tw.tween_property(walls, "scale:y", box_h, 0.25)
	for c: Node in carton.get_children():
		if c.has_meta("piece"):
			tw.tween_property(c, "scale", (c as Node3D).scale * 0.82, 0.25)
	for fl: Dictionary in flaps:
		tw.tween_property(fl["node"], "position:y", box_h + float(fl["y"]), 0.25)
	_update_order()


func open_flaps(short: bool) -> int:
	var n: int = 0
	for fl: Dictionary in flaps:
		if bool(fl["short"]) == short and not bool(fl["closed"]):
			n += 1
	return n


func flap_point(i: int) -> Vector2:
	return sp((flaps[i]["mesh"] as Node3D).global_position)


func _fold_at(p: Vector2) -> void:
	var best: int = -1
	var dist: float = 150.0
	for i: int in flaps.size():
		if not bool(flaps[i]["closed"]) and p.distance_to(flap_point(i)) < dist:
			dist = p.distance_to(flap_point(i))
			best = i
	if best < 0:
		return
	if not bool(flaps[best]["short"]) and open_flaps(true) > 0:
		float_text("Primero las cortas", false)
		return
	flaps[best]["closed"] = true
	Sfx.play("box")
	var n: Node3D = flaps[best]["node"]
	n.create_tween().tween_property(n, "rotation", Vector3.ZERO, 0.28).set_trans(Tween.TRANS_QUAD)
	if open_flaps(true) + open_flaps(false) == 0:
		_start_seal()


func _start_seal() -> void:
	phase = "seal"
	seal = 0.0
	info("Desliza el dedo por la junta, de arriba abajo, para poner la cinta.")
	var d: float = box.size.y * CELL
	tape = Kit.box3(carton, Vector3(0.36, 0.03, 0.01), Vector3(0, box_h + 0.09, -d / 2.0), Color("f7e3b2"))
	roll.create_tween().tween_property(roll, "position", ORIGIN + Vector3(0, box_h + 0.12, -d / 2.0 - 0.1), 0.3)


func _update_tape() -> void:
	var d: float = box.size.y * CELL + 0.2
	var v: float = clampf(seal / (d * 1.3), 0.0, 1.0)
	(tape.mesh as BoxMesh).size.z = maxf(d * v, 0.01)
	tape.position.z = -d / 2.0 + d * v / 2.0
	roll.position = ORIGIN + Vector3(0, box_h + 0.12, -d / 2.0 + d * v)
	if v < 1.0 or phase != "seal":
		return
	# La cinta baja por los dos extremos
	for s: float in [-1.0, 1.0]:
		Kit.box3(carton, Vector3(0.36, 0.34, 0.03), Vector3(0, box_h - 0.08, s * (d / 2.0 + 0.02)), Color("f7e3b2"))
	float_text("¡Precintada!", true)
	roll.create_tween().tween_property(roll, "position", Vector3(-3.4, 0.92, -1.8), 0.4)
	_start_label()


func _start_label() -> void:
	phase = "label"
	info("Pega la etiqueta que coincide con el pedido de arriba.", screen_h() - 270)
	_info_panel.position.y = screen_h() - 300
	label_opts = ParcelLabel.options(_rng, label_data(), clients)
	for c: Node in labels_row.get_children():
		labels_row.remove_child(c)
		c.queue_free()
	for i: int in label_opts.size():
		var card := _label_card(label_opts[i])
		card.name = "Label%d" % i
		Kit.tappable(card, _stick.bind(i))
		labels_row.add_child(card)
	labels_row.visible = true
	_update_order()


func _label_card(l: Dictionary) -> PanelContainer:
	var card := Kit.panel(Kit.WHITE, 10, 5, 8, Color("c3cad9"), 2)
	card.custom_minimum_size = Vector2(225, 190)
	var v := Kit.vbox(3)
	var who := Kit.text(str(l["client"]), 20, Kit.NAVY)
	who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	who.custom_minimum_size = Vector2(205, 50)
	v.add_child(who)
	v.add_child(Kit.text(str(l["city"]), 24, Color("c25b00")))
	var chip := Kit.panel(ParcelLabel.CARE_COLORS[l["care"]], 8, 0, 4)
	chip.add_child(Kit.text(str(ParcelLabel.CARE_NAMES[l["care"]]), 19, Kit.WHITE))
	v.add_child(chip)
	v.add_child(Kit.text("Caja %d de %d" % [l["box"], l["boxes"]], 17, Color("5a648c")))
	var bars := Control.new()
	bars.custom_minimum_size = Vector2(205, 26)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.draw.connect(func() -> void:
		var x: float = 12.0
		var h: int = absi((str(l["client"]) + str(l["city"])).hash())
		var i: int = 0
		while x < 190.0:
			var w: float = 2.0 + float((h >> (i % 28)) & 3)
			bars.draw_rect(Rect2(x, 0, w, 26), Color("1d2b5e"))
			x += w + 3.0 + float((h >> ((i + 5) % 28)) & 1)
			i += 1)
	v.add_child(bars)
	for c: Node in v.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	return card


func _stick(i: int) -> void:
	if phase != "label" or finished:
		return
	var l: Dictionary = label_opts[i]
	if not bool(l["ok"]):
		box.mistakes += 1
		var good: Dictionary = label_data()
		var why: String = "Esa va a otro cliente"
		if str(l["city"]) != str(good["city"]):
			why = "Esa va a otra ciudad"
		elif str(l["care"]) != str(good["care"]):
			why = "Ese aviso no es"
		elif int(l["box"]) != int(good["box"]):
			why = "Ese número de caja no es"
		float_text(why, false)
		var c := labels_row.get_child(i) as Control
		c.modulate = Color(1, 1, 1, 0.35)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return
	phase = "done"
	labels_row.visible = false
	_info_panel.position.y = screen_h() - 260
	var at := Vector3(minf(0.62, box.size.x * CELL / 4.0), box_h + 0.11, box.size.y * CELL / 5.0)
	var lab := Node3D.new()
	carton.add_child(lab)
	lab.position = at
	Kit.box3(lab, Vector3(0.78, 0.02, 0.62), Vector3.ZERO, Color.WHITE)
	Kit.box3(lab, Vector3(0.78, 0.022, 0.16), Vector3(0, 0.002, -0.23), ParcelLabel.CARE_COLORS[l["care"]])
	for k: int in 7:
		Kit.box3(lab, Vector3(0.03 + 0.02 * (k % 3), 0.022, 0.2), Vector3(-0.3 + k * 0.1, 0.002, 0.16), Color("1d2b5e"))
	lab.scale = Vector3.ONE * 0.1
	boxes_done += 1
	_mistakes_total += box.mistakes
	var last: bool = box_i + 1 >= boxes.size()
	if last:
		if from_factory and order_idx >= 0:
			company.pack_order(f, order_idx)
		orders_done += 1
	float_text("¡Pedido listo!" if last else "¡Caja lista!", true)
	burst(ORIGIN + at + Vector3(0, 0.3, 0), Color("fff26b"))
	var tw := carton.create_tween()
	tw.tween_property(lab, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(0.35)
	tw.tween_property(carton, "position", ORIGIN + Vector3(7, 0, 0), 0.5).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		carton.queue_free()
		carton = null
		if not last:
			box_i += 1
			_next_box()
		elif orders_done >= orders_target:
			end_game("¡Pedidos preparados!")
		else:
			_new_order())
	set_progress(boxes_done / float(boxes_total))


var _mistakes_total: int = 0


func results() -> Dictionary:
	var m: int = _mistakes_total + (box.mistakes if phase != "done" else 0)
	var stars: int = 3 if m == 0 else (2 if m <= 2 else 1)
	var final_stars: int = stars if orders_done >= orders_target else mini(stars, 1)
	var lines: Array[String] = ["Pedidos preparados: %d de %d" % [orders_done, orders_target], "Fallos: %d" % m]
	if from_factory:
		lines.append_array(company.finish_packing(final_stars)["lines"])
	return {"stars": final_stars, "lines": lines}
