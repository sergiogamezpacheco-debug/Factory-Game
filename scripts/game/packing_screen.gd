class_name PackingScreen
extends MinigameScreen
## Empaquetado · Preparar pedido: elegir caja, encajar piezas y precintar.

const CELL: float = 0.95
const ORIGIN := Vector3(0, 0.95, -0.3)
const SLOTS: Array[float] = [-2.5, -0.85, 0.85, 2.5]
const BELT_Z: float = 3.3
const BIN := Vector3(4.4, 0, 2.0)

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
var seal: float = 0.0
var seal_last: float = 0.0
var choose_row: HBoxContainer
var order_row: HBoxContainer
var order_panel: PanelContainer
var clear_b: Button
var clients: Array = []
var real_orders: Array[int] = []
var order_idx: int = -1


func section() -> String:
	return "Empaquetado"


func objective() -> String:
	return "Prepara %d pedidos: caja justa, sin huecos sobrantes y precintada" % orders_target


func setup_world() -> void:
	orders_target = int(Catalog.data()["packing"]["orders"])
	time_left = float(Catalog.data()["packing"]["time"])
	var group: String = str(Catalog.factory_type(type_id)["season"])
	clients = Catalog.data()["clients"][group]
	if from_factory:
		company.split_partial(f)
		real_orders = company.packable_orders(f).slice(0, 3)
		orders_target = maxi(real_orders.size(), 1)
	Kit.world(self, Color("9fb4d6"), Color("d4dcf0"))
	Kit.m3("floor_tiles", self)
	Kit.m3("back_wall", self, Vector3(0, 0, -9))
	Kit.box3(self, Vector3(5.4, 0.85, 4.6), Vector3(0, 0.42, -0.3), Color("8a94a8"))
	Kit.box3(self, Vector3(5.5, 0.08, 4.7), Vector3(0, 0.88, -0.3), Color("d3d9e4"))
	for x: float in [-3.0, 0.0, 3.0]:
		Kit.m3("conveyor", self, Vector3(x, 0, BELT_Z))
	Kit.m3("wheelie_red", self, BIN, 1.3)
	Kit.m3("tape_roll", self, Vector3(-3.4, 0.92, -1.8), 1.0)
	Kit.m3("arm_yellow", self, Vector3(-4.6, 0, -1.0), 1.0, 0.4)
	Kit.m3("pallet_stack", self, Vector3(4.8, 0, -3.0), 1.0)
	cam = Kit.camera(self, Vector3(0, 10.5, 8.4), Vector3(0, 0.4, 0.6), 50.0)
	ghosts = Node3D.new()
	add_child(ghosts)
	_new_order()


func setup_ui() -> void:
	order_panel = Kit.panel(Kit.WHITE, 18, 5, 8)
	order_row = Kit.hbox(8)
	order_panel.add_child(order_row)
	Kit.place(ui, order_panel, Vector2(0, 232))
	choose_row = Kit.hbox(14)
	for i: int in PackingBox.BOXES.size():
		var s: Vector2i = PackingBox.BOXES[i]
		var b := Kit.button("CAJA\n%d×%d" % [s.x, s.y], Color("c98a2c"), 24, 180, 96)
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
		var used: Array[int] = []
		for k: int in need.size():
			if int(need[k]) > 0:
				used.append(k)
		pick_slots(used)
		box = PackingBox.from_need(randi(), kinds.map(func(k: int) -> int: return Company.at(need, k)))
	else:
		box = PackingBox.new(randi())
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
		info("Elige la caja más pequeña en la que quepa el pedido.")


func _update_order() -> void:
	for c: Node in order_row.get_children():
		c.queue_free()
	var who: String = str(f["orders"][order_idx]["client"]) if from_factory and order_idx >= 0 else str(clients[orders_done % clients.size()])
	order_row.add_child(Kit.text(who, 20, Kit.NAVY))
	for k: int in 5:
		if box.need[k] > 0:
			order_row.add_child(Kit.thumb(_model_for(k), 40))
			order_row.add_child(Kit.text("%d/%d" % [box.placed[k], box.need[k]], 20, Color("2a8a3a") if box.remaining(k) == 0 else Kit.NAVY))
	order_panel.reset_size()
	order_panel.position.x = (720 - order_panel.get_combined_minimum_size().x) / 2.0
	set_progress((orders_done + (0.5 if phase != "choose" else 0.0)) / float(orders_target))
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
	info("Arrastra los productos del pedido a la caja. Toca un pack para girarlo. Lo que no es del pedido, al cubo.")


func _build_carton() -> void:
	if carton != null:
		carton.queue_free()
	carton = Node3D.new()
	add_child(carton)
	carton.position = ORIGIN
	var w: float = box.size.x * CELL
	var d: float = box.size.y * CELL
	var kraft := Color("b98a5e")
	Kit.box3(carton, Vector3(w + 0.2, 0.08, d + 0.2), Vector3(0, 0.04, 0), kraft.darkened(0.15))
	for s: float in [-1.0, 1.0]:
		Kit.box3(carton, Vector3(w + 0.2, 0.7, 0.1), Vector3(0, 0.35, s * (d / 2.0 + 0.05)), kraft)
		Kit.box3(carton, Vector3(0.1, 0.7, d + 0.2), Vector3(s * (w / 2.0 + 0.05), 0.35, 0), kraft)
		var fl := Kit.box3(carton, Vector3(w + 0.2, 0.05, 0.6), Vector3(0, 0.72, s * (d / 2.0 + 0.3)), kraft.lightened(0.1))
		fl.rotation.x = s * 0.6
	for x: int in range(1, box.size.x):
		Kit.box3(carton, Vector3(0.03, 0.01, d), Vector3(x * CELL - w / 2.0, 0.09, 0), kraft.darkened(0.3))
	for y: int in range(1, box.size.y):
		Kit.box3(carton, Vector3(w, 0.01, 0.03), Vector3(0, 0.09, y * CELL - d / 2.0), kraft.darkened(0.3))
	carton.scale = Vector3(0.2, 0.2, 0.2)
	carton.create_tween().tween_property(carton, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK)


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
		if phase == "seal":
			seal_last = plane_point(t.position, 1.0).x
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
		var x: float = plane_point(d.position, 1.0).x
		seal += absf(x - seal_last)
		seal_last = x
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
		burst(_cell_center(cell, s) + Vector3(0, 0.5, 0), Color("fff26b"), 6)
		slots[i] = null
		_fill_slots()
		_update_order()
		if box.complete():
			_start_seal()
	else:
		float_text("No está en el pedido" if res == "no_pedido" else "No cabe ahí", false)
		_return(i)
		_update_order()


func _start_seal() -> void:
	phase = "seal"
	seal = 0.0
	float_text("¡Pedido completo!", true)
	info("Desliza el dedo de lado a lado sobre la caja para precintarla.")
	var w: float = box.size.x * CELL
	tape = Kit.box3(carton, Vector3(0.01, 0.03, 0.34), Vector3(-w / 2.0, 0.8, 0), Color("f7e3b2"))


func _update_tape() -> void:
	var w: float = box.size.x * CELL + 0.3
	var v: float = clampf(seal / (w * 2.0), 0.0, 1.0)
	(tape.mesh as BoxMesh).size.x = maxf(w * v, 0.01)
	tape.position.x = -w / 2.0 + w * v / 2.0
	if v >= 1.0 and phase == "seal":
		phase = "done"
		if from_factory and order_idx >= 0:
			company.pack_order(f, order_idx)
		orders_done += 1
		_mistakes_total += box.mistakes
		float_text("¡Precintado!", true)
		var label := Kit.box3(carton, Vector3(0.6, 0.02, 0.4), Vector3(0.4, 0.83, 0.5), Color.WHITE)
		label.scale = Vector3.ONE * 0.1
		var tw := carton.create_tween()
		tw.tween_property(label, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK)
		tw.tween_interval(0.3)
		tw.tween_property(carton, "position", ORIGIN + Vector3(7, 0, 0), 0.5).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(func() -> void:
			carton.queue_free()
			carton = null
			if orders_done >= orders_target:
				end_game("¡Pedidos preparados!")
			else:
				_new_order())
		_update_order()


var _mistakes_total: int = 0


func results() -> Dictionary:
	var m: int = _mistakes_total + (box.mistakes if phase != "done" else 0)
	var stars: int = 3 if m == 0 else (2 if m <= 2 else 1)
	var final_stars: int = stars if orders_done >= orders_target else mini(stars, 1)
	var lines: Array[String] = ["Pedidos preparados: %d de %d" % [orders_done, orders_target], "Fallos: %d" % m]
	if from_factory:
		lines.append_array(company.finish_packing(final_stars)["lines"])
	return {"stars": final_stars, "lines": lines}
