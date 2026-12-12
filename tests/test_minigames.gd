extends SceneTree
## godot --headless -s tests/test_minigames.gd

var failures: int = 0


func _initialize() -> void:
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

	print("MINIJUEGOS: %d fallos" % failures)
	quit(1 if failures > 0 else 0)


func check(ok: bool, name: String) -> void:
	print(("OK    " if ok else "FALLO ") + name)
	if not ok:
		failures += 1
