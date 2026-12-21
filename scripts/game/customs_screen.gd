class_name CustomsScreen
extends MinigameScreen
## Puerto seco · Aduana: comparar la declaración con el contenedor (escáner, báscula, número y
## precinto) y SELLAR si todo cuadra o RETENER si algo no coincide.

var chk: CustomsCheck
var holder: Node3D
var card_box: Control
var stamp_b: Button
var hold_b: Button
var busy: bool = false


func section() -> String:
	return "Aduana"


func objective() -> String:
	return "Compara los papeles con el contenedor: sella si coincide, retén si no"


func setup_world() -> void:
	var cfg: Dictionary = Railway.cfg()["customs"]
	time_left = float(cfg["time"])
	chk = CustomsCheck.new(randi(), int(cfg["items"]))
	Kit.world(self, Color("cfe0f2"), Color("e3ecff"))
	Build.slab(self, Vector3(40, 0.2, 40), Vector3(0, -0.2, 0), Color("c5cdd8"))
	Kit.box3(self, Vector3(40, 0.02, 0.2), Vector3(0, 0.01, 2.4), Color("ffc928"))
	# Arco del escáner y garita
	for x: float in [-2.6, 2.6]:
		Build.slab(self, Vector3(0.5, 3.6, 1.0), Vector3(x, 0, 0), Color("3b6fc4"))
	Build.slab(self, Vector3(5.7, 0.6, 1.0), Vector3(0, 3.6, 0), Color("3b6fc4"))
	Kit.box3(self, Vector3(4.6, 0.12, 0.1), Vector3(0, 3.5, 0.5), Color("7ff0ff"), true)
	Build.slab(self, Vector3(2.0, 2.4, 2.0), Vector3(-5.2, 0, -1.4), Color("f6f1e4"))
	Build.slab(self, Vector3(2.4, 0.3, 2.4), Vector3(-5.2, 2.4, -1.4), Color("3cbf4f"))
	Kit.m3("worker_tablet", self, Vector3(3.8, 0, 1.4), 1.3, -0.5)
	holder = Node3D.new()
	add_child(holder)
	cam = Kit.camera(self, Vector3(0, 6.0, 12.5), Vector3(0, -2.2, 0), 46.0)


func setup_ui() -> void:
	card_box = Control.new()
	card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(card_box)
	var row := Kit.hbox(16)
	hold_b = Kit.button("RETENER", Kit.RED, 28, 310, 110)
	hold_b.name = "Hold"
	hold_b.pressed.connect(func() -> void: decide(false))
	row.add_child(hold_b)
	stamp_b = Kit.button("SELLAR", Kit.GREEN, 28, 310, 110)
	stamp_b.name = "Stamp"
	stamp_b.pressed.connect(func() -> void: decide(true))
	row.add_child(stamp_b)
	Kit.place(ui, row, Vector2(30, screen_h() - 150), Vector2(660, 0))
	_show_item()


func _sheet_col(head: String, bg: Color, rows: Array) -> Control:
	var p := Kit.panel(bg, 18, 5, 12)
	p.custom_minimum_size = Vector2(322, 0)
	var col := Kit.vbox(8)
	col.add_child(Kit.text(head, 22, Color("c25b00")))
	for r: Array in rows:
		col.add_child(Kit.text(str(r[0]), 15, Color("5a648c")))
		col.add_child(Kit.text(str(r[1]), 24, Kit.NAVY))
	p.add_child(col)
	return p


func _show_item() -> void:
	for c: Node in card_box.get_children():
		c.queue_free()
	for c: Node in holder.get_children():
		c.queue_free()
	var it: Dictionary = chk.current()
	if it.is_empty():
		return
	var names: Array[String] = ["container_red", "container_blue", "container_yellow", "container_green"]
	Kit.m3(names[chk.index % 4], holder, Vector3(0, 0.1, 0), 3.4)
	var num := Kit.label3(holder, str(it["painted"]), Vector3(0, 0.9, 0.95), 130)
	num.name = "Painted"
	Kit.box3(holder, Vector3(0.22, 0.3, 0.12), Vector3(1.75, 0.8, 0.85), Color("3cbf4f") if bool(it["sealed"]) else Color("ff4b55"), true)
	holder.position = Vector3(-9, 0, 0)
	holder.create_tween().tween_property(holder, "position", Vector3.ZERO, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var row := Kit.hbox(14)
	row.add_child(_sheet_col("DECLARACIÓN", Color("fff8ec"), [["Contenido", it["goods"]], ["Peso", "%d kg" % int(it["weight"])], ["Contenedor", it["number"]], ["Destino", it["country"]]]))
	row.add_child(_sheet_col("LO QUE VES", Color("e8f6ff"), [["Escáner", it["seen"]], ["Báscula", "%d kg" % int(it["real"])], ["Pintado", it["painted"]], ["Precinto", "Cerrado" if bool(it["sealed"]) else "¡Roto!"]]))
	Kit.place(card_box, row, Vector2(30, screen_h() - 560), Vector2(660, 0))


func decide(accept: bool) -> void:
	if finished or busy or chk.done():
		return
	var it: Dictionary = chk.current()
	var ok: bool = chk.decide(accept)
	var why: String = {"contenido": "contenido distinto", "peso": "el peso no cuadra", "numero": "número cambiado", "precinto": "precinto roto"}.get(str(it["fault"]), "")
	float_text(("¡Sellado!" if accept else "Retenido: " + why) if ok else ("Se coló: " + why if accept else "Estaba bien"), ok, Vector2(360, 420))
	set_progress(float(chk.index) / float(chk.items.size()))
	if chk.done():
		end_game("¡Inspección terminada!")
		return
	busy = true
	await get_tree().create_timer(0.35).timeout
	busy = false
	if not finished:
		_show_item()


func results() -> Dictionary:
	var lines: Array[String] = ["Revisados: %d de %d · retenidos: %d · fallos: %d" % [chk.index, chk.items.size(), chk.retained, chk.mistakes]]
	if from_rail:
		lines.append_array(Railway.finish_game(company, "aduana", chk.stars(), "Documentación sellada: sin riesgo de multa")["lines"])
	return {"stars": chk.stars(), "lines": lines}


func can_retry() -> bool:
	return not from_rail
