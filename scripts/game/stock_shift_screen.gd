class_name StockShiftScreen
extends ShopShiftScreen
## Turno en el supermercado: llena los estantes, tira lo caducado y cobra dando el cambio justo.

const MONTHS: Array[String] = ["ENE", "FEB", "MAR", "ABR", "MAY", "JUN", "JUL", "AGO", "SEP", "OCT", "NOV", "DIC"]
const BIN := Rect2(492, 616, 200, 190)

var job: StockJob
var phase: String = "stock"
var layer: Control
var board: Control
var items: Array[Control] = []
var drag: int = -1
var _home: Array[Vector2] = []
var _full: Dictionary = {}
var give_l: Label


func shop() -> String:
	return "supermercado"


func objective() -> String:
	return "Repón los estantes, tira lo caducado y da el cambio"


func served() -> Array:
	return job.served


func quality() -> float:
	return job.quality()


func total() -> int:
	return job.wants.size()


func start(menu: Array[String], n: int) -> void:
	job = StockJob.new(randi(), menu, n)


func scene() -> void:
	Kit.world(self, Color("d3ebda"), Color("c8d8d0"), Vector3(-50, 25, 0))
	HoodArt.market_room(self, 5)
	cam = Kit.camera(self, Vector3(0, 6.0, 11.0), Vector3(0, 2.4, -2.0), 44.0)


func setup_ui() -> void:
	board = canvas(_draw_board)
	layer = Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(layer)
	hint(screen_h() - 96.0)
	_stock()


func _clear() -> void:
	for c: Node in layer.get_children():
		layer.remove_child(c)
		c.queue_free()
	items.clear()
	_home.clear()
	drag = -1


static func date_text(days: int) -> String:
	var d: Dictionary = Time.get_date_dict_from_unix_time(int(Time.get_unix_time_from_system()) + days * 86400)
	return "%d %s" % [int(d["day"]), MONTHS[int(d["month"]) - 1]]


## Hueco de cada producto en la estantería.
func shelf_rect(i: int) -> Rect2:
	var n: int = job.menu.size()
	var per: int = 2 if n <= 4 else 3
	var row: int = i / per
	var w: float = 660.0 / per
	return Rect2(30 + (i % per) * w + 6, 268 + row * 168, w - 12, 156)


# ---------------------------------------------------------------- reponer
func _stock() -> void:
	if job.done():
		end_game("¡Turno terminado!")
		return
	phase = "stock"
	_clear()
	_full.clear()
	set_progress(float(job.batch) / job.batches())
	hint_l.text = "Hoy es %s. Arrastra cada producto a su estante; lo caducado, al cubo" % date_text(0)
	for i: int in job.menu.size():
		var r: Rect2 = shelf_rect(i)
		var id: String = job.menu[i]
		for j: int in 2:
			var t: TextureRect = Kit.thumb(str(Cafe.item(id)["model"]), 84)
			Kit.place(layer, t, r.position + Vector2(8 + j * 62, 22))
			t.modulate = Color(1, 1, 1, 0.95 if j == 0 else 0.35)
		var l := Kit.text(str(Cafe.item(id)["name"]).to_upper(), 20, Kit.WHITE, 6)
		Kit.place(layer, l, r.position + Vector2(0, 122), Vector2(r.size.x, 28))
	for i: int in job.cart.size():
		var e: Dictionary = job.cart[i]
		var c := Control.new()
		c.name = "Item%d" % i
		c.size = Vector2(142, 150)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var at := Vector2(34 + (i % 3) * 150, 640 + (i / 3) * 172)
		_home.append(at)
		Kit.place(layer, c, at, c.size)
		var t: TextureRect = Kit.thumb(str(Cafe.item(str(e["id"]))["model"]), 118)
		Kit.place(c, t, Vector2(12, -4))
		var tag := Kit.panel(Color.WHITE, 10, 2, 3, Kit.NAVY, 2)
		tag.add_child(Kit.text("CAD. " + date_text(int(e["date"])), 18, Kit.NAVY))
		Kit.place(c, tag, Vector2(4, 114), Vector2(134, 0))
		items.append(c)
	board.queue_redraw()


func _draw_board(c: Control) -> void:
	if phase != "stock":
		return
	var n: int = job.menu.size()
	var rows: int = ceili(n / float(2 if n <= 4 else 3))
	c.draw_style_box(Kit.sb(Color("5c6f8c"), 22, Color("3b4a66"), 6, 0, 0), Rect2(20, 256, 680, rows * 168 + 8))
	for i: int in n:
		var r: Rect2 = shelf_rect(i)
		c.draw_style_box(Kit.sb(Color("8fa3bf") if drag < 0 else Color("a9bcd6"), 12, Color.TRANSPARENT, 0, 0, 0), r)
		c.draw_rect(Rect2(r.position + Vector2(0, 112), Vector2(r.size.x, 40)), Color("2f9e62"))
	# Carro y cubo
	c.draw_style_box(Kit.sb(Color(1, 1, 1, 0.9), 24, Color("ffc21f"), 7, 0, 0), Rect2(22, 612, 460, 368))
	c.draw_style_box(Kit.sb(Color("e8494f"), 18, Color("a3122a"), 5, 0, 0), BIN)
	c.draw_style_box(Kit.sb(Color("a3122a"), 12, Color.TRANSPARENT, 0, 0, 0), Rect2(BIN.position + Vector2(-8, -14), Vector2(BIN.size.x + 16, 34)))
	var f: Font = Kit.font()
	c.draw_string(f, BIN.position + Vector2(0, 92), "CADUCADO", HORIZONTAL_ALIGNMENT_CENTER, BIN.size.x, 30, Color.WHITE)
	c.draw_string(f, BIN.position + Vector2(0, 236), "HOY", HORIZONTAL_ALIGNMENT_CENTER, BIN.size.x, 26, Kit.NAVY)
	c.draw_string(f, BIN.position + Vector2(0, 286), date_text(0), HORIZONTAL_ALIGNMENT_CENTER, BIN.size.x, 42, Color("c25b00"))


func _unhandled_input(e: InputEvent) -> void:
	if finished or paused or phase != "stock":
		return
	var t := e as InputEventScreenTouch
	if t != null and t.pressed:
		for i: int in items.size():
			if not bool(job.cart[i]["done"]) and Rect2(items[i].position, items[i].size).grow(6).has_point(t.position):
				drag = i
				items[i].move_to_front()
				items[i].scale = Vector2.ONE * 1.12
				Sfx.play("tap")
				board.queue_redraw()
				return
	elif t != null and drag >= 0:
		var i: int = drag
		drag = -1
		items[i].scale = Vector2.ONE
		board.queue_redraw()
		_drop(i, t.position)
	var d := e as InputEventScreenDrag
	if d != null and drag >= 0:
		items[drag].position = d.position - Vector2(71, 90)


func _drop(i: int, p: Vector2) -> void:
	var where: String = "?"
	if BIN.grow(20).has_point(p):
		where = ""
	for s: int in job.menu.size():
		if shelf_rect(s).has_point(p):
			where = job.menu[s]
	if where == "?":
		items[i].create_tween().tween_property(items[i], "position", _home[i], 0.15)
		return
	if job.put(i, where):
		float_text("¡Fuera!" if where == "" else "¡Bien!", true, p + Vector2(0, -60))
		Sfx.play("coin" if where != "" else "whoosh")
		items[i].visible = false
		if where != "":
			var s2: int = job.menu.find(where)
			var n: int = int(_full.get(where, 0))
			_full[where] = n + 1
			var t: TextureRect = Kit.thumb(str(Cafe.item(where)["model"]), 84)
			Kit.place(layer, t, shelf_rect(s2).position + Vector2(8 + minf(shelf_rect(s2).size.x - 100.0, 62.0 + n * 40.0), 22))
			layer.move_child(t, 0)
	else:
		float_text("¡Caducado!" if bool(job.cart[i]["old"]) else ("Aún está bueno" if where == "" else "Ese no es su estante"), false, p + Vector2(0, -60))
		items[i].create_tween().tween_property(items[i], "position", _home[i], 0.2)
	if job.stocked():
		phase = "wait"
		await get_tree().create_timer(0.7).timeout
		if not finished:
			_till()


# ---------------------------------------------------------------- caja
func _till() -> void:
	if job.client >= job.clients():
		job.next_batch()
		_stock()
		return
	phase = "till"
	_clear()
	board.queue_redraw()
	set_progress((job.batch + float(job.client) / BATCH_F) / job.batches())
	var b: Dictionary = job.next_bill()
	hint_l.text = "Toca las monedas hasta completar el cambio"
	var card := Kit.panel(Color(1, 1, 1, 0.97), 26, 6, 16)
	var v := Kit.vbox(10)
	var top := Kit.hbox(14)
	top.add_child(Kit.thumb("person_%d" % ((job.batch * 3 + job.client) % 6), 130))
	top.add_child(Kit.thumb(str(Cafe.item(str(b["id"]))["model"]), 110))
	var tx := Kit.vbox(4)
	tx.add_child(left_text("La compra: %d" % int(b["total"]), 30, Kit.NAVY))
	tx.add_child(left_text("Te da: %d" % int(b["paid"]), 30, Color("2a8a3a")))
	top.add_child(tx)
	v.add_child(top)
	give_l = Kit.text("", 40, Color("c25b00"))
	v.add_child(give_l)
	var row := Kit.hbox(12)
	for n: int in StockJob.COINS:
		var cb := Kit.button(str(n), Color("e0a21f") if n < 10 else Color("5aa36a"), 40, 146, 128)
		cb.name = "Coin%d" % n
		cb.pressed.connect(func() -> void:
			if phase == "till":
				job.add_coin(n)
				Sfx.play("coin")
				_give())
		row.add_child(cb)
	v.add_child(row)
	var r2 := Kit.hbox(12)
	var undo := Kit.button("BORRAR", Color("8d98b8"), 24, 200, 86)
	undo.name = "Undo"
	undo.pressed.connect(func() -> void:
		if phase == "till":
			job.bill["give"] = 0
			_give())
	r2.add_child(undo)
	var ok := Kit.button("DAR CAMBIO", Kit.GREEN, 28, 400, 86)
	ok.name = "Give"
	ok.pressed.connect(_hand)
	r2.add_child(ok)
	v.add_child(r2)
	card.add_child(v)
	Kit.place(layer, card, Vector2(22, 0), Vector2(676, 0))
	card.reset_size()
	card.position.y = screen_h() - 116.0 - card.get_combined_minimum_size().y
	_give()


const BATCH_F: float = 4.0


func _give() -> void:
	give_l.text = "Le devuelves: %d" % int(job.bill["give"])


func _hand() -> void:
	if phase != "till":
		return
	phase = "wait"
	var due: int = job.change()
	var off: int = job.hand_over()
	float_text("¡Justo!" if off == 0 else ("Falta cambio: eran %d" % due if off < 0 else "De más: eran %d" % due), off == 0, Vector2(360, 480))
	Sfx.play("cash" if off == 0 else "tap")
	await get_tree().create_timer(0.8).timeout
	if not finished:
		_till()
