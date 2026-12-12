extends TestBase
## Juega los cuatro minijuegos de Alimentación con toques simulados.


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.reset()
	app = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(app)
	await wait(0.8)
	app.show_lab()
	await wait(0.8)
	await shot("20_minijuegos")

	# Producción
	await tap_named("Lab_filling")
	await wait(0.8)
	var fs: FillingScreen = app.screen
	await play_filling(fs, "21_envasado")
	await wait(1.4)
	check(fs.finished and fs.line.good_total() >= 1, "envasado: botellas válidas (%d buenas, %d rechazadas)" % [fs.line.good_total(), fs.line.rejects])
	await shot("22_envasado_fin")
	await tap_named("Back")
	await wait(0.6)

	# Recepción
	await tap_named("Lab_reception")
	await wait(0.8)
	var rs: ReceptionScreen = app.screen
	var n: int = 0
	while not rs.check.done() and n < 30:
		n += 1
		await until(func() -> bool: return not rs.busy and rs.box_node != null, 3.0)
		var b: Dictionary = rs.check.current()
		var target: Vector3 = ReceptionScreen.ZONES[int(b["kind"])] if rs.check.should_accept(b) else ReceptionScreen.REJECT
		await swipe(rs.sp(rs.box_node.position + Vector3(0, 0.4, 0)), rs.sp(target))
		if n == 3:
			await shot("23_recepcion")
		await wait(0.5)
	await wait(1.4)
	check(rs.finished and rs.check.mistakes == 0, "recepción sin fallos")
	await shot("24_recepcion_fin")
	await tap_named("Back")
	await wait(0.6)

	# Empaquetado
	await tap_named("Lab_packing")
	await wait(0.8)
	var ps: PackingScreen = app.screen
	var guard: int = 0
	while not ps.finished and guard < 80:
		guard += 1
		await wait(0.3)
		if ps.phase == "choose":
			await tap_named("Box%d" % ps.box.best_box())
			await wait(0.4)
		elif ps.phase == "fill":
			var moved: bool = false
			for i: int in 4:
				if moved or ps.slots[i] == null:
					continue
				var k: int = int(ps.slots[i]["kind"])
				var from: Vector2 = ps.sp((ps.slots[i]["node"] as Node3D).position + Vector3(0, 0.5, 0))
				if ps.box.remaining(k) <= 0:
					await swipe(from, ps.sp(PackingScreen.BIN))
					moved = true
					continue
				for rot: bool in [false, true]:
					if moved:
						break
					if rot and k != PackingBox.PACK:
						continue
					for y: int in ps.box.size.y:
						for x: int in ps.box.size.x:
							if not moved and ps.box.fits(k, Vector2i(x, y), rot):
								if rot != bool(ps.slots[i]["rot"]):
									await touch(from)
									await wait(0.2)
								var c: Vector3 = ps._cell_center(Vector2i(x, y), PackingBox.piece_size(k, rot))
								await swipe(from, ps.sp(Vector3(c.x, 1.0, c.z)))
								moved = true
			if guard == 6:
				await shot("25_empaquetado")
		elif ps.phase == "seal":
			var w: float = ps.box.size.x * PackingScreen.CELL
			var a: Vector2 = ps.sp(PackingScreen.ORIGIN + Vector3(-w, 0, 0))
			var b: Vector2 = ps.sp(PackingScreen.ORIGIN + Vector3(w, 0, 0))
			for r: int in 3:
				await swipe(a, b, 6)
				await swipe(b, a, 6)
			await wait(1.0)
	await wait(1.4)
	check(ps.finished and ps.orders_done == ps.orders_target, "empaquetado: pedidos preparados")
	await shot("26_empaquetado_fin")
	await tap_named("Back")
	await wait(0.6)

	# Expedición
	await tap_named("Lab_loading")
	await wait(0.8)
	var ls: LoadingScreen = app.screen
	var g2: int = 0
	while not ls.load.done() and g2 < 20:
		g2 += 1
		await until(func() -> bool: return not ls.busy, 2.0)
		var b: Dictionary = ls.load.next_box()
		var col: int = 0 if ls.load.balance() > 0.0 else 1
		var cell := Vector2i(-1, -1)
		for c2: int in [col, 1 - col]:
			for row: int in TruckLoad.ROWS:
				if cell.x < 0 and TruckLoad.stop_for_row(row) == int(b["stop"]) and ls.load.cells[row * TruckLoad.COLS + c2] == null:
					cell = Vector2i(c2, row)
		await swipe(ls.sp(ls.queue_nodes[0].position + Vector3(0, 0.4, 0)), ls.sp(ls.cell_pos(cell)))
		if g2 == 5:
			await shot("27_expedicion")
		await wait(0.4)
	await wait(1.6)
	check(ls.finished and ls.load.done(), "camión cargado (fallos: %d)" % ls.load.mistakes)
	await shot("28_expedicion_fin")
	print("LAB: %d fallos" % failures)
	get_tree().quit(1 if failures > 0 else 0)
