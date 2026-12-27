class_name BankScreen
extends Screen
## Banco central: tu solvencia, cuánto te prestan y los préstamos en marcha.

var amount: int = 0
var weeks: int = 4
var body: Control


func title() -> String:
	return "BANCO"


func build() -> void:
	gradient_bg(Color("2f6b57"), Color("b9e3cf"))
	top_bar()
	nav(-1, "BANCO CENTRAL")
	_draw()


func _draw() -> void:
	if body != null:
		ui.remove_child(body)
		body.queue_free()
	var v := Kit.vbox(12)
	if not Bank.is_open(company):
		var lk := Kit.panel(Kit.CREAM, 28, 7, 20)
		lk.add_child(left_text("El banco abre sus puertas cuando tu empresa llega al nivel %d y tiene al menos una fábrica." % int(Bank.cfg()["level"]), 24, Kit.NAVY, 620))
		v.add_child(lk)
	else:
		v.add_child(_solvency())
		v.add_child(_offer())
		for i: int in Bank.loans(company).size():
			v.add_child(_loan(i))
	body = Kit.scroll(v, screen_h() - 126.0 - 126.0)
	Kit.place(ui, body, Vector2(18, 126), Vector2(684, screen_h() - 252.0))


func _solvency() -> Control:
	var card := Kit.panel(Kit.CREAM, 28, 7, 14)
	var row := Kit.hbox(18)
	var sc: int = Bank.score(company)
	var g: Dictionary = Bank.grade(company)
	var col: Color = {"A": Color("2fa84f"), "B": Color("7cc63f"), "C": Kit.ORANGE, "D": Kit.RED}[str(g["id"])]
	var dial := Control.new()
	dial.custom_minimum_size = Vector2(190, 190)
	dial.draw.connect(func() -> void:
		var m := Vector2(95, 95)
		dial.draw_arc(m, 78, PI * 0.75, PI * 2.25, 48, Color("dfe4ee"), 20, true)
		dial.draw_arc(m, 78, PI * 0.75, PI * 0.75 + PI * 1.5 * maxf(0.02, sc / 100.0), 48, col, 20, true))
	Kit.place(dial, Kit.text(str(sc), 58, Kit.NAVY), Vector2(0, 50), Vector2(190, 64))
	Kit.place(dial, Kit.text(str(g["name"]).to_upper(), 20, col.darkened(0.25)), Vector2(0, 112), Vector2(190, 28))
	row.add_child(dial)
	var v := Kit.vbox(8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(left_text("TU SOLVENCIA", 24, Color("c25b00")))
	for p: Array in Bank.parts(company):
		var r := Kit.hbox(8)
		var l := left_text(str(p[0]), 19, Kit.NAVY)
		l.custom_minimum_size = Vector2(224, 0)
		r.add_child(l)
		var b := Bar.new(140, 20, Kit.GREEN if int(p[1]) * 2 >= int(p[2]) else Kit.ORANGE)
		b.value = float(p[1]) / float(p[2])
		r.add_child(b)
		var n := Kit.text(str(int(p[1])), 20, Kit.NAVY)
		n.custom_minimum_size = Vector2(34, 0)
		r.add_child(n)
		v.add_child(r)
	row.add_child(v)
	card.add_child(row)
	return card


func _offer() -> Control:
	var card := Kit.panel(Kit.WHITE, 28, 7, 16, Kit.GREEN, 4)
	var v := Kit.vbox(12)
	var why: String = Bank.block(company)
	if why != "":
		v.add_child(left_text("AHORA NO TE PRESTAN", 24, Kit.RED))
		v.add_child(left_text(why, 22, Kit.NAVY, 630))
		card.add_child(v)
		return card
	var lim: int = Bank.limit(company)
	if amount <= 0 or amount > lim:
		amount = _step(lim, 0.5)
	v.add_child(left_text("TE PRESTAMOS HASTA %s" % fmt(lim), 26, Color("1f8f4e")))
	v.add_child(left_text("¿Cuánto necesitas?", 20, Color("5a648c")))
	var h := Kit.hbox(10)
	var opts: Array[float] = [0.25, 0.5, 0.75, 1.0]
	for i: int in opts.size():
		var n: int = _step(lim, opts[i])
		h.add_child(_opt("Amt_%d" % i, fmt(n), n == amount, func() -> void:
			amount = n
			_draw()))
	v.add_child(h)
	v.add_child(left_text("¿En cuántas semanas lo devuelves?", 20, Color("5a648c")))
	var t := Kit.hbox(10)
	for w: Variant in Bank.cfg()["terms"]:
		var n: int = int(w)
		t.add_child(_opt("Term_%d" % n, "%d semanas" % n, n == weeks, func() -> void:
			weeks = n
			_draw()))
	v.add_child(t)
	var q: Dictionary = Bank.quote(company, amount, weeks)
	var box := Kit.panel(Color("eaf6ee"), 20, 0, 12)
	var bv := Kit.vbox(4)
	bv.add_child(Kit.text("%d cuotas de %s" % [weeks, fmt(int(q["quota"]))], 34, Kit.NAVY))
	bv.add_child(Kit.text("Devuelves %s · interés del %s %% a la semana" % [fmt(int(q["total"])), Biz.dec(float(q["rate"]) * 100.0)], 20, Color("5a648c")))
	bv.add_child(Kit.text("Se cobra al cerrar la semana, con los sueldos", 20, Color("5a648c")))
	box.add_child(bv)
	v.add_child(box)
	var go := Kit.button("PEDIR %s" % fmt(amount), Kit.GREEN, 32, 600, 96)
	go.name = "Borrow"
	go.pressed.connect(func() -> void:
		coin_from = Vector2(360, 800)
		if Bank.borrow(company, amount, weeks):
			Sfx.play("cash")
			amount = 0
			Game.save()
		_draw())
	v.add_child(go)
	card.add_child(v)
	return card


## Cantidades redondas.
static func _step(lim: int, k: float) -> int:
	return maxi(100, int(round(lim * k / 100.0)) * 100)


func _opt(n: String, t: String, on: bool, cb: Callable) -> Button:
	var b := Kit.button(t, Kit.BLUE if on else Color("a9b4cc"), 23, 0, 74)
	b.name = n
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(cb)
	return b


func _loan(i: int) -> Control:
	var l: Dictionary = Bank.loans(company)[i]
	var late: bool = int(l["late"]) > 0
	var card := Kit.panel(Color("ffe3e3") if late else Kit.CREAM, 24, 6, 14, Kit.RED if late else Color("c9d1e2"), 3)
	card.name = "Loan_%d" % i
	var v := Kit.vbox(8)
	v.add_child(left_text("PRÉSTAMO DE %s" % fmt(int(l["amount"])), 24, Kit.NAVY))
	var b := Bar.new(630, 24, Kit.GREEN)
	b.value = clampf(1.0 - float(l["left"]) / float(l["amount"]), 0.0, 1.0)
	v.add_child(b)
	v.add_child(left_text("Cuota sin pagar: el recargo sube la deuda" if late else "Cuota %d de %d · %s cada semana" % [int(l["paid"]) + 1, int(l["weeks"]), fmt(int(l["quota"]))], 20, Kit.RED if late else Color("5a648c")))
	var n: int = int(ceil(float(l["left"])))
	var r := Kit.button("DEVOLVERLO YA · %s" % fmt(n), Kit.BLUE, 22, 420, 70)
	r.name = "Repay_%d" % i
	r.disabled = company.coins < n
	r.pressed.connect(func() -> void:
		Bank.repay(company, i)
		Sfx.play("cash")
		_draw())
	var hb := Kit.hbox(0)
	hb.add_child(r)
	v.add_child(hb)
	card.add_child(v)
	return card
