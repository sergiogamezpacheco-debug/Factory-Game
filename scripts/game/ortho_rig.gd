class_name OrthoRig
extends RefCounted
## Cámara ortográfica isométrica: arrastrar para desplazar y pellizcar para acercar.
## press_hook(pos) -> bool: si devuelve true, el arrastre lo gestiona drag_hook(pos).

var cam: Camera3D
var target := Vector3.ZERO
var zoom: float = 30.0
var zmin: float = 14.0
var zmax: float = 80.0
var bounds := Rect2(-50, -50, 100, 100)
var yaw: float = deg_to_rad(45.0)
var pitch: float = deg_to_rad(52.0)
var on_change: Callable
var on_tap: Callable
var press_hook: Callable
var drag_hook: Callable
var touches: Dictionary = {}
var moved: float = 0.0
var _pinch: float = 0.0
var _custom_drag: bool = false


func _init(parent: Node, start: Vector3, start_zoom: float) -> void:
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	# Lo justo para lo que cabe en pantalla: con más margen se pierde precisión y parpadean las caras juntas
	cam.near = 1.0
	cam.far = 190.0
	parent.add_child(cam)
	cam.current = true
	target = start
	zoom = start_zoom
	apply()


func apply() -> void:
	target.x = clampf(target.x, bounds.position.x, bounds.end.x)
	target.z = clampf(target.z, bounds.position.y, bounds.end.y)
	zoom = clampf(zoom, zmin, zmax)
	cam.size = zoom
	cam.look_at_from_position(target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * 80.0, target)
	if on_change.is_valid():
		on_change.call()


func ground(p: Vector2, y: float = 0.0) -> Vector3:
	var o: Vector3 = cam.project_ray_origin(p)
	var d: Vector3 = cam.project_ray_normal(p)
	return o + d * ((y - o.y) / d.y)


func input(e: InputEvent) -> void:
	if e is InputEventMagnifyGesture:
		zoom /= (e as InputEventMagnifyGesture).factor
		apply()
		return
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoom *= 0.9 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1
		apply()
		return
	var t := e as InputEventScreenTouch
	if t != null:
		if t.pressed:
			touches[t.index] = t.position
			if touches.size() == 1:
				moved = 0.0
				_custom_drag = press_hook.is_valid() and bool(press_hook.call(t.position))
			elif touches.size() == 2:
				_pinch = (touches.values()[0] as Vector2).distance_to(touches.values()[1])
		else:
			if touches.size() == 1 and moved < 18.0 and on_tap.is_valid():
				on_tap.call(t.position)
			touches.erase(t.index)
		return
	var d := e as InputEventScreenDrag
	if d == null or not touches.has(d.index):
		return
	var prev: Vector2 = touches[d.index]
	touches[d.index] = d.position
	if touches.size() >= 2:
		var dist: float = (touches.values()[0] as Vector2).distance_to(touches.values()[1])
		if _pinch > 0.0 and dist > 0.0:
			zoom *= _pinch / dist
			apply()
		_pinch = dist
		moved = 999.0
		return
	moved += prev.distance_to(d.position)
	if _custom_drag and drag_hook.is_valid():
		drag_hook.call(d.position)
		return
	var a: Vector3 = ground(prev)
	var b: Vector3 = ground(d.position)
	target -= Vector3(b.x - a.x, 0, b.z - a.z)
	apply()
