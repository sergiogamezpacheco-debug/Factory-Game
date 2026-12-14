class_name TestBase
extends Node
## Utilidades de prueba: toques, arrastres, pulsación mantenida y capturas.

var failures: int = 0
var app: App
var shots_dir: String = "res://test_output/game"


func find(n: String) -> Control:
	return app.screen.ui.find_child(n, true, false) as Control


func tap_named(n: String) -> void:
	await wait(0.4)
	var c: Control = find(n)
	if c == null or not c.is_visible_in_tree():
		check(false, "no encuentro " + n)
		return
	if c is Button and (c as Button).disabled:
		check(false, n + " desactivado")
		return
	await touch(c.get_global_rect().get_center())
	await wait(0.3)


func _ev(pressed: bool, p: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.pressed = pressed
	e.position = get_viewport().get_screen_transform() * p
	Input.parse_input_event(e)


func touch(p: Vector2) -> void:
	_ev(true, p)
	await frames(2)
	_ev(false, p)
	await frames(2)


func press(p: Vector2) -> void:
	_ev(true, p)
	await frames(2)


func release(p: Vector2) -> void:
	_ev(false, p)
	await frames(2)


func swipe(a: Vector2, b: Vector2, steps: int = 8) -> void:
	var st: Transform2D = get_viewport().get_screen_transform()
	_ev(true, a)
	await frames(1)
	for i: int in range(1, steps + 1):
		var d := InputEventScreenDrag.new()
		d.position = st * a.lerp(b, float(i) / steps)
		d.relative = st.basis_xform((b - a) / steps)
		Input.parse_input_event(d)
		await frames(1)
	_ev(false, b)
	await frames(2)


func frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func shot(n: String) -> void:
	await wait(0.3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots_dir, n])


func check(ok: bool, n: String) -> void:
	print(("OK    " if ok else "FALLO ") + n)
	if not ok:
		failures += 1


func until(cond: Callable, timeout: float = 5.0) -> bool:
	var t: float = 0.0
	while not cond.call() and t < timeout:
		await get_tree().process_frame
		t += get_process_delta_time()
	return cond.call()


## Juega la línea de envasado soltando en la marca y tapando centrado.
func play_filling(fs: FillingScreen, shot_name: String = "") -> void:
	var first: bool = true
	fs.line.speed = 0.35
	fs.cap_speed = 0.12
	while not fs.finished:
		if fs is CraftScreen and (fs as CraftScreen).depositing():
			await _play_pour(fs as CraftScreen, "" if not first else shot_name)
			first = false
			continue
		if not await until(func() -> bool: return fs.phase == "fill" or fs.finished, 4.0):
			break
		if fs.finished:
			break
		var bp: Vector2 = fs.hold_b.get_global_rect().get_center()
		await press(bp)
		await until(func() -> bool: return fs.line.level >= fs.line.target_level - 0.03, 20.0)
		if first and shot_name != "":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots_dir, shot_name])
		await release(bp)
		first = false
		if fs is CraftScreen and (fs as CraftScreen).depositing():
			await _play_pour(fs as CraftScreen, shot_name)
			continue
		if not await until(func() -> bool: return fs.phase == "cap", 3.0):
			break
		# Pulsa cuando el tapón se acerca al centro (anticipa el retraso de pocos fps).
		var cb: Vector2 = fs.cap_b.get_global_rect().get_center()
		await until(func() -> bool: return absf(fs.cap_node.position.x - FillingScreen.CAP_X) < 0.2, 10.0)
		_ev(true, cb)
		_ev(false, cb)
		await frames(2)
		await wait(0.2)


## Vertido en molde: mantiene VERTER mientras haya un hueco sin llenar bajo la boquilla.
func _play_pour(cs: CraftScreen, shot_name: String) -> void:
	cs.tray_speed = 0.5
	if not await until(func() -> bool: return cs.phase == "pour" or cs.finished, 4.0):
		return
	cs.tray.speed = 0.5
	var pp: Vector2 = cs.pour_b.get_global_rect().get_center()
	var down: bool = false
	var shot_done: bool = false
	while cs.phase == "pour" and not cs.finished:
		var i: int = cs.tray.cavity_under()
		# Suelta un poco antes del borde del hueco para no derramar con pocos fps.
		var want: bool = i >= 0 and cs.tray.fill[i] < 0.9 and cs.tray.tray_x + DepositTray.cavity_offset(i) < DepositTray.WIDTH / 2.0 - 0.1
		if want != down:
			_ev(want, pp)
			down = want
		if down and not shot_done and shot_name != "":
			shot_done = true
			await frames(2)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_vertido.png" % [shots_dir, shot_name])
		await frames(1)
	if down:
		_ev(false, pp)
	await wait(0.2)


func play_reception(rs: ReceptionScreen, shot_name: String = "") -> void:
	var n: int = 0
	while not rs.check.done() and n < 30 and not rs.finished:
		n += 1
		await until(func() -> bool: return not rs.busy and rs.box_node != null, 3.0)
		var b: Dictionary = rs.check.current()
		var target: Vector3 = ReceptionScreen.ZONES[int(b["kind"])] if rs.check.should_accept(b) else ReceptionScreen.REJECT
		await swipe(rs.sp(rs.box_node.position + Vector3(0, 0.4, 0)), rs.sp(target))
		if n == 3 and shot_name != "":
			await shot(shot_name)
		await wait(0.5)


func play_packing(ps: PackingScreen, shot_name: String = "") -> void:
	var guard: int = 0
	while not ps.finished and guard < 90:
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
					if moved or (rot and k != PackingBox.PACK):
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
			if guard == 6 and shot_name != "":
				await shot(shot_name)
		elif ps.phase == "seal":
			var w: float = ps.box.size.x * PackingScreen.CELL
			var a: Vector2 = ps.sp(PackingScreen.ORIGIN + Vector3(-w, 0, 0))
			var b: Vector2 = ps.sp(PackingScreen.ORIGIN + Vector3(w, 0, 0))
			for r: int in 3:
				await swipe(a, b, 6)
				await swipe(b, a, 6)
			await wait(1.0)


func play_loading(ls: LoadingScreen, shot_name: String = "") -> void:
	var g2: int = 0
	while not ls.load.done() and g2 < 20 and not ls.finished:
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
		if g2 == 5 and shot_name != "":
			await shot(shot_name)
		await wait(0.4)


func pinch(center: Vector2, from_d: float, to_d: float) -> void:
	var st: Transform2D = get_viewport().get_screen_transform()
	for i: int in 2:
		var e := InputEventScreenTouch.new()
		e.index = i
		e.pressed = true
		e.position = st * (center + Vector2((-1 if i == 0 else 1) * from_d / 2.0, 0))
		Input.parse_input_event(e)
	await frames(1)
	for step: int in range(1, 7):
		var d: float = lerpf(from_d, to_d, step / 6.0)
		for i: int in 2:
			var m := InputEventScreenDrag.new()
			m.index = i
			m.position = st * (center + Vector2((-1 if i == 0 else 1) * d / 2.0, 0))
			Input.parse_input_event(m)
		await frames(1)
	for i: int in 2:
		var e := InputEventScreenTouch.new()
		e.index = i
		e.pressed = false
		e.position = st * center
		Input.parse_input_event(e)
	await frames(2)
