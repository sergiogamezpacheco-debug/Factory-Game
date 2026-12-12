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
	fs.line.speed = 0.25
	fs.cap_speed = 0.12
	while not fs.finished:
		if not await until(func() -> bool: return fs.phase == "fill" or fs.finished, 4.0):
			break
		if fs.finished:
			break
		var bp: Vector2 = fs.hold_b.get_global_rect().get_center()
		await press(bp)
		await until(func() -> bool: return fs.line.level >= fs.line.target_level - 0.03, 6.0)
		if first and shot_name != "":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots_dir, shot_name])
		await release(bp)
		first = false
		if not await until(func() -> bool: return fs.phase == "cap", 3.0):
			break
		# Pulsa cuando el tapón se acerca al centro (anticipa el retraso de pocos fps).
		var cb: Vector2 = fs.cap_b.get_global_rect().get_center()
		await until(func() -> bool: return absf(fs.cap_node.position.x - FillingScreen.CAP_X) < 0.2, 10.0)
		_ev(true, cb)
		_ev(false, cb)
		await frames(2)
		await wait(0.2)
