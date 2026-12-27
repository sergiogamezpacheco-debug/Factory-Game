class_name PourScreen
extends WorkScreen
## Metalurgia · Producción: baja el dedo para inclinar el cazo y llena cada molde hasta la marca.

const TOP: float = 0.95
const LO: float = 0.82
const HI: float = 1.0
const MOLDS: int = 3
var tilt: float = 0.0
var fill: float = 0.0
var notes: Array = []
var molds: Array[Node3D] = []
var metal: Array[MeshInstance3D] = []
var ladle: Node3D
var stream: MeshInstance3D
var gauge: Control
var _y0: float = -1.0


func trade() -> String:
	return "metalurgia"


func objective() -> String:
	return "Cuela %d series de tres moldes" % job.rounds


func scene() -> void:
	table(TOP - 0.3)
	slab(self, Vector3(12, 0.3, 1.7), Vector3(0, TOP - 0.3, 1.0), "ffb020")
	slab(self, Vector3(12, 0.32, 1.4), Vector3(0, TOP - 0.3, 1.0), "3b4256")
	slab(self, Vector3(9.0, 0.3, 0.4), Vector3(0, 5.2, -0.2), "ffb020")
	slab(self, Vector3(0.1, 1.3, 0.1), Vector3(1.05, 4.0, 0.6), "c9d1e2")
	ladle = group(Vector3(1.05, 3.45, 1.0))
	cyl(ladle, 0.62, 1.15, Vector3(0, -0.55, 0), "4b5468", 0.78, 24)
	var hot := cyl(ladle, 0.68, 0.05, Vector3(0, 0.56, 0), "ffd21f", -1.0, 24)
	hot.material_override = glow(Color("ffc21f"))
	slab(ladle, Vector3(0.3, 0.12, 0.3), Vector3(-0.8, 0.5, 0), "4b5468")
	stream = cyl(self, 0.1, 1.0, Vector3(0, TOP + 0.4, 1.0), "ffb020")
	stream.material_override = glow(Color("ffb020"))
	stream.visible = false
	cam = Kit.camera(self, Vector3(0, 5.0, 8.6), Vector3(0, 2.0, 0.5), 34.0)


func controls() -> void:
	gauge = meter(Vector2(634, 420), Vector2(58, 340), func(c: Control) -> void: draw_meter(c, fill / 1.12, LO / 1.12, HI / 1.12, -1.0, Color("ff9f1c")))


func begin() -> void:
	notes.clear()
	for i: int in MOLDS:
		var n := group(Vector3(i * 2.2, TOP, 1.0))
		slab(n, Vector3(1.5, 0.55, 1.2), Vector3.ZERO, "8d98b8")
		slab(n, Vector3(1.2, 0.04, 0.9), Vector3(0, 0.54, 0), "3b4256")
		var m := slab(n, Vector3(1.18, 0.06, 0.88), Vector3(0, 0.0, 0), "ff9f1c")
		m.material_override = glow(Color("ffb020"))
		m.visible = false
		molds.append(n)
		metal.append(m)
	_mold()


func clear() -> void:
	for n: Node3D in molds:
		n.queue_free()
	molds.clear()
	metal.clear()


func _mold() -> void:
	fill = 0.0
	tilt = 0.0
	_y0 = -1.0
	hint_l.text = "Pon el dedo y bájalo para inclinar el cazo. Súbelo para cortar"
	gauge.queue_redraw()
	live = true


func _unhandled_input(e: InputEvent) -> void:
	if finished or paused:
		return
	var t := e as InputEventScreenTouch
	if t != null:
		if t.pressed and live:
			_y0 = t.position.y
		elif not t.pressed:
			_y0 = -1.0
			tilt = 0.0
			if live and fill > 0.12:
				_end()
		return
	var d := e as InputEventScreenDrag
	if d != null and _y0 >= 0.0 and live:
		tilt = clampf((d.position.y - _y0) / 240.0, 0.0, 1.0)


func _end() -> void:
	live = false
	Sfx.loop(false)
	var i: int = notes.size()
	var r: String = "perfecto" if fill >= 0.88 and fill <= HI else ("bien" if fill >= LO - 0.1 and fill <= HI + 0.02 else "mal")
	notes.append(r)
	metal[i].create_tween().tween_property(metal[i].material_override, "albedo_color", pcol() if r != "mal" else Color("7a5a4a"), 0.7)
	if notes.size() >= MOLDS:
		close(WorkJob.merge(notes), Vector2(360, 470), ["¡Colada perfecta!", "Buena colada", "Mala colada"])
		return
	float_text({"perfecto": "¡Hasta el borde!", "bien": "Vale", "mal": "Se queda corto" if fill < LO else "¡Se derrama!"}[r], r != "mal", Vector2(360, 470))
	var tw := create_tween()
	tw.tween_interval(0.45)
	tw.tween_callback(func() -> void:
		for n: Node3D in molds:
			n.create_tween().tween_property(n, "position:x", n.position.x - 2.2, 0.4).set_trans(Tween.TRANS_SINE))
	tw.tween_interval(0.42)
	tw.tween_callback(_mold)


func process_game(delta: float) -> void:
	ladle.rotation.z = lerpf(ladle.rotation.z, tilt * 1.05, minf(1.0, delta * 12.0))
	var flow: float = maxf(0.0, tilt - 0.25) / 0.75
	stream.visible = flow > 0.0 and live
	Sfx.loop(stream.visible)
	if not stream.visible:
		return
	var lip: Vector3 = ladle.to_global(Vector3(-0.85, 0.55, 0))
	var low: float = TOP + 0.55
	stream.position = Vector3(minf(lip.x, 0.35), (lip.y + low) / 2.0, 1.0)
	stream.scale = Vector3(0.5 + flow, lip.y - low, 0.5 + flow)
	fill += delta * flow * 0.72
	var m: MeshInstance3D = metal[notes.size()]
	m.visible = true
	m.position.y = 0.06 + minf(fill, 1.0) * 0.5
	gauge.queue_redraw()
	if fill > 1.1:
		burst(Vector3(0, TOP + 0.7, 1.4), Color("ffb020"), 18)
		_y0 = -1.0
		tilt = 0.0
		_end()
