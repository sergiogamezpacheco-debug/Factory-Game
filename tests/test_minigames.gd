extends SceneTree
## godot --headless -s tests/test_minigames.gd

var failures: int = 0


func _initialize() -> void:
	# Acabado: cubrir frotando
	var fj := FinishJob.new(4, "cover", 2, 3)
	fj.begin(Shapes.shape("golosinas", 1))
	for y: int in range(-9, 10):
		fj.rub(Vector2(-0.3, y * 0.05), Vector2(0.3, y * 0.05), 0.1)
	check(fj.complete() and fj.finish() == "perfecto", "acabado: cubierto entero = perfecto (%.2f)" % fj.progress())
	fj = FinishJob.new(4, "cover", 2, 3, true)
	fj.begin(Shapes.shape("jugueteria", 3))
	fj.rub(Vector2(-0.3, 0), Vector2(0.0, 0), 0.1)
	check(fj.progress() > 0.1 and fj.judge() == "mal", "acabado: a medias no vale (%.2f)" % fj.progress())
	var why: String = ""
	for i: int in 12:
		why += fj.rub(Vector2.ZERO, Vector2.ZERO, 0.1)
	check(why == "pegote", "acabado: parado se amontona")
	why = ""
	for i: int in 4:
		why += fj.rub(Vector2(0.5, 0.5), Vector2(0.9, 0.5), 0.1)
	check(why.contains("fuera"), "acabado: pintar fuera mancha")
	var fs := FinishJob.new(4, "smooth", 1)
	fs.begin(Shapes.shape("alimentacion", 0))
	check(fs.bubbles.size() == 6, "etiqueta con 6 burbujas")
	var bub: Vector2 = fs.bubbles[0]["p"]
	check(fs.rub(bub, bub + Vector2(0.05, 0), 0.005) == "arruga", "etiqueta: deprisa se arruga")
	var tries: int = 0
	while not fs.bubbles.is_empty() and tries < 200:
		tries += 1
		var bp: Vector2 = fs.bubbles[0]["p"]
		fs.rub(bp, bp + Vector2(0.03 if bp.x >= 0.0 else -0.03, 0), 0.05)
	check(fs.complete() and fs.finish() == "bien", "etiqueta: sin burbujas pero con una arruga = bien")
	for t: String in ["golosinas", "jugueteria", "alimentacion"]:
		for k: int in 8:
			var pts: PackedVector2Array = Shapes.shape(t, k)
			check(not Geometry2D.triangulate_polygon(pts).is_empty() and pts.size() >= 8, "silueta %s %d" % [t, k])

	# Recepción
	var r := ReceptionCheck.new(3, 20000)
	var n: int = r.boxes.size()
	check(n >= 10, "recepción genera %d cajas" % n)
	while not r.done():
		var b: Dictionary = r.current()
		r.decide(r.should_accept(b), int(b["kind"]))
	check(r.mistakes == 0 and r.received == r.expected, "recepción perfecta = albarán completo")
	var r2 := ReceptionCheck.new(3, 20000)
	var bad_found: bool = false
	while not r2.done():
		var b: Dictionary = r2.current()
		if not r2.should_accept(b) and not bad_found:
			bad_found = true
			check(r2.decide(true, int(b["kind"])).begins_with("¡"), "aceptar una caja mala avisa")
		else:
			r2.decide(r2.should_accept(b), int(b["kind"]))
	check(r2.mistakes == 1 and r2.stars() == 2, "un fallo = 2 estrellas")

	# Envasado
	var f := FillingLine.new(5, 3)
	f.level = f.target_level + 0.01
	check(f.judge_fill() == "perfecto", "llenado justo en la marca")
	f.level = f.target_level - 0.2
	check(f.judge_fill() == "falta", "llenado corto")
	check(f.pour(10.0) and f.judge_fill() == "derrame", "desbordar es derrame")
	check(f.judge_cap(0.05) == "perfecto" and f.judge_cap(0.5) == "torcido", "tapado")
	f.begin()
	check(not f.finish("falta", "perfecto") and f.rejects == 1, "envase corto se rechaza")
	for i: int in 3:
		f.begin()
		f.finish("perfecto", "perfecto")
	check(f.done() and f.good_total() == 3 and f.used == 4, "envasado completo")

	# Pedidos que no caben en una caja
	for total: int in [5, 16, 17, 25, 45, 70]:
		var pl: Dictionary = PackingBox.plan(3, [total - total / 3, total / 3, 0, 0])
		var sum: int = 0
		var fit_ok: bool = true
		for bx: PackingBox in pl["boxes"]:
			sum += bx.area_needed()
			fit_ok = fit_ok and bx.area_needed() > 0 and bx.area_needed() <= PackingBox.MAX_ROOM and bx.choose_box(bx.best_box())
		check(fit_ok and sum * int(pl["unit"]) >= total and sum <= PackingBox.MAX_PIECES + 2, "pedido de %d: %d cajas de piezas de %d" % [total, (pl["boxes"] as Array).size(), int(pl["unit"])])
	# Etiquetas: tres distintas y una sola correcta
	var lr := RandomNumberGenerator.new()
	for i: int in 30:
		var ops: Array[Dictionary] = ParcelLabel.options(lr, {"client": "Bar Central", "city": "Madrid", "care": "frio", "box": 1, "boxes": 1 + i % 3}, ["Bar Central", "Tienda del barrio"])
		var seen: Dictionary = {}
		for l: Dictionary in ops:
			seen["%s%s%s%d" % [l["client"], l["city"], l["care"], int(l["box"])]] = true
		if ops.size() != 3 or seen.size() != 3 or ops.filter(func(l: Dictionary) -> bool: return bool(l["ok"])).size() != 1:
			check(false, "etiquetas distintas con una correcta")
	check(ParcelLabel.care("alimentacion", [0, 1]) == "frio" and ParcelLabel.care("alimentacion", [0]) == "fragil" and ParcelLabel.care("alimentacion", [2]) == "normal", "trato según el contenido")
	# Producción especial
	for tid: String in ["alimentacion", "golosinas", "jugueteria"]:
		for pd: Dictionary in Catalog.products(tid):
			if int(pd.get("level", 1)) > 1:
				check(str(pd.get("game", "")) in SpecialJob.GAMES, "%s tiene minijuego propio" % pd["name"])
	var sj := SpecialJob.new(1, "balance", 1)
	while not sj.balance_done():
		sj.balance_step(0.02, sj.v + sj.vel * 0.4 < sj.center)
	check(sj.judge() != "mal", "templado: siguiendo la franja sale bien")
	sj = SpecialJob.new(1, "balance", 1)
	while not sj.balance_done():
		sj.balance_step(0.02, true)
	check(sj.finish() == "mal" and sj.done() and sj.rejects == 1 and sj.stars() == 1, "templado: sin soltar se quema")
	sj = SpecialJob.new(1, "spin", 1)
	while not sj.spin_done():
		sj.spin_step(0.02, TAU * 1.2 * 0.02)
	check(sj.judge() == "perfecto", "girar a buen ritmo")
	sj = SpecialJob.new(1, "stack", 1)
	check(sj.drop(0.05) == "perfecto" and sj.drop(0.3) == "bien" and not sj.stack_done() and sj.drop(0.9) == "mal" and sj.judge() == "mal", "soltar: si se cae, se pierde")
	sj = SpecialJob.new(1, "recipe", 1, 6, 3)
	for i: int in 6:
		sj.put(i, sj.want[i])
	check(sj.recipe_done() and sj.finish() == "perfecto" and sj.stars() == 3, "copiar la ficha")
	sj = SpecialJob.new(1, "jigsaw", 1, 4)
	sj.turns[0] = 1
	check(sj.fit(0, true) == "gira" and sj.fit(1, false) == "sitio", "encajar: hay que girarla y acertar el sitio")
	sj.turn(0)
	sj.turn(0)
	sj.turn(0)
	check(sj.fit(0, true) == "ok", "encajar: girada entra")

	# Limpieza, Papelería, Textil, Química, Metalurgia, Electrónica y Alta tecnología
	var wr := RandomNumberGenerator.new()
	wr.seed = 12
	var cloth_ok: bool = true
	var wire_ok: bool = true
	var mix_ok: bool = true
	for i: int in 60:
		var seen_c: Dictionary = {}
		for part: Array in WorkJob.cut_cloth(wr, 5, 4, 5):
			cloth_ok = cloth_ok and part.size() >= 2
			for q: Vector2i in part:
				cloth_ok = cloth_ok and not seen_c.has(q)
				seen_c[q] = true
		cloth_ok = cloth_ok and seen_c.size() == 20
		var used_c: Dictionary = {}
		var paths: Array = WorkJob.circuit(wr, 6, 3 + i % 3)
		wire_ok = wire_ok and paths.size() == 3 + i % 3
		for path: Array in paths:
			wire_ok = wire_ok and path.size() >= 4
			for q: Vector2i in path:
				wire_ok = wire_ok and not used_c.has(q)
				used_c[q] = true
		var rec: Array[float] = WorkJob.recipe(wr)
		mix_ok = mix_ok and absf(rec[0] + rec[1] + rec[2] - 0.8) < 0.001 and rec.min() > 0.1
	check(cloth_ok, "patrones: las piezas llenan la tela justa")
	check(wire_ok, "circuitos: siempre hay solución sin cruces")
	check(mix_ok and WorkJob.likeness([0.3, 0.3, 0.2] as Array[float], [0.3, 0.3, 0.2] as Array[float]) == 1.0, "mezclas: tres medidas posibles")
	var re := WorkJob.Reactor.new()
	while not re.done() and re.time < 60.0:
		re.step(0.05, re.heat > 0.6, re.press > 0.6)
	check(re.done() and re.judge() == "perfecto", "reactor: con las dos válvulas a tiempo sale perfecto")
	re = WorkJob.Reactor.new()
	for i: int in 400:
		re.step(0.05, false, false)
	check(re.alarms >= 1 and re.green < WorkJob.Reactor.NEED, "reactor: sin tocar nada, se pasa")
	check(WorkJob.merge(["perfecto", "perfecto"]) == "perfecto" and WorkJob.merge(["perfecto", "bien"]) == "bien" and WorkJob.merge(["mal", "perfecto"]) == "mal", "notas de una pieza")

	# Supermercado y tienda de ropa
	var full_menu: Array[String] = Cafe.menu(5, {"shop": "supermercado"})
	var stock_ok: bool = true
	var change_ok: bool = true
	for sd: int in 40:
		var stk := StockJob.new(sd, Cafe.menu(1 + sd % 5, {"shop": "supermercado"}), 9)
		while not stk.done():
			var olds: int = 0
			for q: int in stk.cart.size():
				olds += 1 if bool(stk.cart[q]["old"]) else 0
				stock_ok = stock_ok and bool(stk.cart[q]["old"]) == (int(stk.cart[q]["date"]) < 0)
				stock_ok = stock_ok and stk.put(q, "" if bool(stk.cart[q]["old"]) else str(stk.cart[q]["id"]))
			stock_ok = stock_ok and olds in [1, 2] and stk.stocked()
			for q: int in stk.clients():
				stk.next_bill()
				change_ok = change_ok and stk.change() > 0
				stk.add_coin(stk.change())
				change_ok = change_ok and stk.hand_over() == 0
			stk.next_batch()
		stock_ok = stock_ok and stk.served.size() == 9 and stk.quality() == 1.0
	check(stock_ok and full_menu.size() == 5, "supermercado: uno o dos caducados por carro y nueve clientes")
	check(change_ok, "supermercado: siempre hay cambio que dar")
	var stk2 := StockJob.new(3, full_menu, 3)
	stk2.put(0, "otro")
	stk2.next_bill()
	check(stk2.hand_over() < 0 and stk2.quality() < 0.7, "supermercado: estante equivocado y sin cambio bajan la nota")
	var dress_ok: bool = true
	for sd: int in 40:
		var dj := DressJob.new(sd, Cafe.menu(5, {"shop": "ropa"}), 5)
		while not dj.done():
			for dr: String in DressJob.ROWS:
				var uniq: Dictionary = {}
				for o: Array in dj.options[dr]:
					uniq[str(o)] = true
				dress_ok = dress_ok and uniq.size() == 4 and dj.options[dr].has(dj.target[dr]) and dj.look()[dr] != dj.target[dr]
				while dj.look()[dr] != dj.target[dr]:
					dj.turn(dr, 1)
			dress_ok = dress_ok and dj.deliver() == 4
		dress_ok = dress_ok and dj.quality() == 1.0
	check(dress_ok, "ropa: cuatro opciones distintas, la buena siempre está y nunca sale puesta")
	var dj2 := DressJob.new(1, Cafe.menu(1, {"shop": "ropa"}), 1)
	dj2.peeks = 1
	check(dj2.deliver() == 0 and dj2.quality() <= 0.1, "ropa: sin acertar nada, la nota es mínima")

	# Escuela y bomberos
	var mcj := MachineJob.new(4)
	while not mcj.done():
		mcj.press(mcj.seq[mcj.at])
	check(mcj.stars() == 3 and mcj.errors == 0, "escuela: las cuatro series sin fallos, tres estrellas")
	mcj = MachineJob.new(4)
	mcj.press(mcj.seq[0])
	check(mcj.press((mcj.seq[1] + 1) % 4) == "mal" and mcj.at == 0 and mcj.errors == 1 and mcj.stars() == 0, "escuela: al fallar se repite la serie")
	var fire_ok: bool = true
	for sd: int in 20:
		var frj := FireJob.new(sd)
		var tt: float = 0.0
		while not frj.done() and tt < 90.0:
			# Va a la ventana con más fuego y suelta cuando se queda sin agua
			var hot := Vector2i(-1, -1)
			for q: Vector2i in frj.fires:
				if hot.x < 0 or float(frj.fires[q]["heat"]) > float(frj.fires[hot]["heat"]):
					hot = q
			while frj.fires.has(hot) and tt < 90.0:
				frj.step(0.05, hot, not frj.dry)
				tt += 0.05
			for w: int in 8:
				frj.step(0.05, Vector2i(-1, -1), false)
				tt += 0.05
			if frj.clear():
				frj.next_round()
		fire_ok = fire_ok and frj.done() and frj.stars() >= 2
	check(fire_ok, "bomberos: siempre se puede apagar a tiempo")
	var frk := FireJob.new(2)
	var n0: int = frk.fires.size()
	for w: int in 600:
		frk.step(0.05, Vector2i(-1, -1), false)
	check(frk.fires.size() > n0 and frk.spreads > 0, "bomberos: sin agua el fuego se extiende")
	frk = FireJob.new(2)
	for w: int in 200:
		frk.step(0.05, Vector2i(-1, -1), true)
	check(frk.dry or frk.tank < 1.0, "bomberos: el depósito se vacía")

	# Empaquetado
	var p := PackingBox.new(8)
	var best: int = p.best_box()
	check(p.choose_box(best) and p.mistakes == 0, "elige la caja óptima")
	var placed_ok: bool = true
	for k: int in 5:
		while p.remaining(k) > 0:
			var done_one: bool = false
			for y: int in p.size.y:
				for x: int in p.size.x:
					for rot: bool in [false, true]:
						if not done_one and p.fits(k, Vector2i(x, y), rot):
							done_one = p.place(k, Vector2i(x, y), rot) == "ok"
			if not done_one:
				placed_ok = false
				break
	check(placed_ok and p.complete(), "pedido encajado")
	check(p.place(0, Vector2i.ZERO, false) == "no_pedido" and p.mistakes == 1, "pieza que sobra cuenta fallo")

	# Carga
	var t := TruckLoad.new(4)
	check(t.queue.size() == 12, "12 cajas a cargar")
	var b0: Dictionary = t.next_box()
	var wrong_row: int = 5 if int(b0["stop"]) != 1 else 0
	check(t.place(Vector2i(0, wrong_row)) == "zona" and t.mistakes == 1, "zona equivocada no se coloca")
	t.mistakes = 0
	while not t.done():
		var b: Dictionary = t.next_box()
		var rows: Array[int] = []
		for row: int in TruckLoad.ROWS:
			if TruckLoad.stop_for_row(row) == int(b["stop"]):
				rows.append(row)
		var target_col: int = 0 if t.balance() > 0.0 else 1
		var placed: bool = false
		for col: int in [target_col, 1 - target_col]:
			for row: int in rows:
				if not placed and t.place(Vector2i(col, row)) == "ok":
					placed = true
		if not placed:
			break
	check(t.done() and t.finish() and t.stars() == 3, "carga equilibrada por paradas")

	# Atraque: un piloto sencillo corrige la deriva y frena antes del muelle.
	var ds := DockingSim.new(4)
	var guard: int = 0
	while not ds.docked and guard < 4000:
		guard += 1
		var err: float = ds.berth_x - ds.x
		var steer: float = clampf(err * 1.2 - ds.vx * 0.9 - ds.current * 0.5, -1.0, 1.0)
		ds.step(0.05, steer, ds.z < 9.0 and ds.vz > 0.7)
	check(ds.docked and not ds.hit and ds.in_berth(), "atraque: llega despacio y dentro del atraque (v=%.2f, desvío=%.2f)" % [ds.contact_speed, ds.offset])
	check(ds.throw_rope(0.05) == "perfecto" and ds.throw_rope(0.9) == "fallida" and ds.done(), "amarras: perfecta y fallida")
	var fast := DockingSim.new(4)
	while not fast.docked:
		fast.step(0.05, 0.0, false)
	check(fast.hit and fast.stars() < 3, "sin frenar golpea el muelle")
	# Grúa: enganchar alineado y soltar en la fila de su color.
	var cj := CraneJob.new(2, [{"kind": "import", "color": "purple"}, {"kind": "export", "color": "yellow"}], 0.0)
	cj.pos = float(cj.current()["from"]) + 2.0
	check(cj.tap() == "fallo" and cj.mistakes == 1, "grúa: enganchar desalineado es fallo")
	cj.pos = float(cj.current()["from"])
	check(cj.tap() == "perfecto" and cj.phase == "drop", "grúa: engancha alineado")
	cj.pos = CraneJob.ROWS[0]
	check(cj.tap() == "fila" and cj.mistakes == 2, "grúa: fila de otro color no vale")
	cj.pos = CraneJob.ROWS[1]
	check(cj.tap() == "perfecto" and cj.index == 1, "grúa: importación en la fila de golosinas")
	cj.pos = CraneJob.EXPORT_ROW
	cj.tap()
	cj.pos = CraneJob.SHIP[2]
	check(cj.tap() != "fallo" and cj.done() and cj.stars() == 2, "grúa: exportación al barco")
	var steps: int = 0
	var ct := CraneJob.new(2, [{"kind": "transit", "color": "green"}], 0.0)
	ct.pos = CraneJob.SHIP[0]
	ct.tap()
	ct.pos = CraneJob.ROWS[0]
	check(ct.phase == "drop" and ct.tap() == "fila", "grúa: el contenedor de paso no va a la fila de una fábrica")
	ct.pos = CraneJob.TRAIN_ROW
	ct.tap()
	check(ct.done() and ct.row_load[CraneJob.TRAIN_SLOT] == 1, "grúa: el contenedor de paso va a la fila del tren")
	var fl2 := FillingLine.new(5, 3, [4, 7])
	check(fl2.kind in [4, 7], "envasado: solo productos abiertos")
	var cj2 := CraneJob.new(3, [{"kind": "import", "color": "red"}])
	while cj2.pos < 0.0 and steps < 1000:
		cj2.step(0.05)
		steps += 1
	check(cj2.pos >= 0.0 and steps < 1000, "grúa: el carro se mueve")
	# Vertido en molde: llenar cada hueco al pasar bajo la boquilla.
	var dt := DepositTray.new()
	var exits: Array[int] = []
	while not dt.passed():
		var i: int = dt.cavity_under()
		var e: int = dt.step(0.02, i >= 0 and dt.fill[i] < 0.95)
		if e >= 0:
			exits.append(e)
	check(dt.result() == "perfecto" and dt.spill < 0.05 and exits == [5, 4, 3, 2, 1, 0], "vertido: huecos llenos, sin derrame, salen en orden (%s)" % dt.result())
	var lazy := DepositTray.new()
	while not lazy.passed():
		lazy.step(0.02, true)
	check(lazy.result() == "mal" and lazy.spill > 0.8, "vertido: mantener todo el rato derrama y rebosa")
	var none := DepositTray.new()
	while not none.passed():
		none.step(0.02, false)
	check(none.result() == "mal" and none.count("falta") == 6, "vertido: sin verter, huecos vacíos")
	# Agujas del tren
	var sw := RailSwitch.new(4, 8)
	while not sw.done():
		var nw: Dictionary = sw.next_wagon()
		if not nw.is_empty():
			sw.set_track(int(nw["color"]))
		sw.step(0.05)
	check(sw.good == 8 and sw.bad == 0 and sw.stars() == 3, "agujas: 8 vagones en su vía")
	var sw2 := RailSwitch.new(4, 6)
	while not sw2.done():
		var nw2: Dictionary = sw2.next_wagon()
		if not nw2.is_empty():
			sw2.set_track((int(nw2["color"]) + 1) % 3)
		sw2.step(0.05)
	check(sw2.bad == 6 and sw2.stars() == 1, "agujas: vía equivocada cuenta como fallo")
	# Aduana
	var cc := CustomsCheck.new(8, 8)
	var faulty: int = 0
	while not cc.done():
		var ci: Dictionary = cc.current()
		faulty += 0 if str(ci["fault"]) == "" else 1
		var same: bool = ci["goods"] == ci["seen"] and int(ci["weight"]) == int(ci["real"]) and ci["number"] == ci["painted"] and bool(ci["sealed"])
		check(same == (str(ci["fault"]) == ""), "aduana: el fallo se ve en los papeles")
		cc.decide(same)
	check(faulty > 0 and cc.mistakes == 0 and cc.stars() == 3, "aduana: %d contenedores retenidos" % faulty)

	print("MINIJUEGOS: %d fallos" % failures)
	quit(1 if failures > 0 else 0)


func check(ok: bool, name: String) -> void:
	print(("OK    " if ok else "FALLO ") + name)
	if not ok:
		failures += 1
