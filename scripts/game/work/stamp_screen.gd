class_name StampScreen
extends WorkScreen
## Limpieza · Acabado: las pastillas pasan por la cinta; toca cuando estén en la marca para grabarlas.

const TOP: float = 0.95
const HITS: int = 3
var bars: Array[Node3D] = []
var press: Node3D
var notes: Array = []
var speed: float = 1.5
var _down: bool = false


func trade() -> String:
	return "limpieza"


func finishing() -> bool:
	return true


func objective() -> String:
	return "Graba %d tandas de pastillas" % job.rounds


func scene() -> void:
	table(TOP - 0.3)
	slab(self, Vector3(12, 0.3, 1.9), Vector3(0, TOP - 0.3, 1.0), "ffb020")
	slab(self, Vector3(12, 0.32, 1.6), Vector3(0, TOP - 0.3, 1.0), "3b4a6b")
	slab(self, Vector3(1.5, 0.04, 1.6), Vector3(0, TOP + 0.02, 1.0), "3fcf5e")
	for x: float in [-1.25, 1.25]:
		cyl(self, 0.13, 3.1, Vector3(x, TOP, -0.1), "8d98b8")
	slab(self, Vector3(3.0, 0.6, 1.1), Vector3(0, TOP + 2.9, 0.1), "2f74d8")
	press = group(Vector3(0, TOP + 1.7, 0.9))
	cyl(press, 0.22, 1.3, Vector3(0, 0.3, 0), "c9d1e2")
	slab(press, Vector3(1.35, 0.4, 1.05), Vector3.ZERO, "ef3b4a")
	cam = Kit.camera(self, Vector3(0, 5.6, 8.2), Vector3(0, 1.7, 0.5), 34.0)


func begin() -> void:
	notes.clear()
	speed = 1.5 + job.round_i * 0.22
	hint_l.text = "Toca cuando la pastilla pase por la marca verde"
	for i: int in HITS:
		var n := group(Vector3(-3.6 - i * 2.3, TOP + 0.04, 1.0))
		var s := Kit.box3(n, Vector3(1.1, 0.34, 0.8), Vector3(0, 0.17, 0), pcol().lightened(0.35))
		s.name = "Body"
		bars.append(n)
	live = true


func clear() -> void:
	for b: Node3D in bars:
		b.queue_free()
	bars.clear()


## La pastilla sin grabar más cercana a la marca.
func target() -> Node3D:
	for b: Node3D in bars:
		if not b.has_meta("ok"):
			return b
	return null


func _unhandled_input(e: InputEvent) -> void:
	var t: InputEventScreenTouch = _touch(e)
	if t == null or not t.pressed or _down:
		return
	var b: Node3D = target()
	if b == null:
		return
	_down = true
	var err: float = absf(b.position.x)
	var tw := press.create_tween()
	tw.tween_property(press, "position:y", TOP + 0.4, 0.07)
	tw.tween_callback(func() -> void: _hit(b, err))
	tw.tween_property(press, "position:y", TOP + 1.7, 0.18)
	tw.tween_callback(func() -> void: _down = false)


func _hit(b: Node3D, err: float) -> void:
	if err > 0.95:
		float_text("¡Aún no!", false, sp(Vector3(0, 2.4, 1.0)))
		return
	var r: String = WorkJob.judge(err, 0.16, 0.42)
	b.set_meta("ok", true)
	notes.append(r)
	Sfx.play("box")
	shake(0.04)
	var mark := Kit.box3(b, Vector3(0.5, 0.03, 0.4), Vector3(clampf(-b.position.x, -0.3, 0.3), 0.35, 0), pcol().darkened(0.25) if r != "mal" else Color("7a3a4a"))
	mark.rotation.y = 0.0 if r != "mal" else 0.5
	bounce(b)
	if notes.size() < HITS:
		float_text({"perfecto": "¡Perfecto!", "bien": "Bien", "mal": "Torcido"}[r], r != "mal", sp(b.position + Vector3(0, 1.2, 0)))
	else:
		close(WorkJob.merge(notes), sp(Vector3(0, 2.4, 1.0)), ["¡Tanda perfecta!", "Tanda grabada", "Tanda torcida"])


func process_game(delta: float) -> void:
	for b: Node3D in bars:
		b.position.x += delta * speed
	var b: Node3D = target()
	if live and b != null and b.position.x > 1.3:
		b.set_meta("ok", true)
		notes.append("mal")
		if notes.size() >= HITS:
			close(WorkJob.merge(notes), sp(Vector3(0, 2.4, 1.0)), ["¡Tanda perfecta!", "Tanda grabada", "Se han escapado"])
		else:
			float_text("¡Se escapa!", false, sp(Vector3(1.2, 2.2, 1.0)))
