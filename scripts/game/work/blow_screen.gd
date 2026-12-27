class_name BlowScreen
extends WorkScreen
## Química · Acabado: mantén para inflar el envase y suelta cuando llene el molde.

const TOP: float = 0.95
const LO: float = 0.86
const HI: float = 1.0
const HITS: int = 2
var v: float = 0.12
var on: bool = false
var speed: float = 0.5
var notes: Array = []
var bubble: Node3D
var halves: Array[Node3D] = []
var gauge: Control


func trade() -> String:
	return "quimica"


func finishing() -> bool:
	return true


func objective() -> String:
	return "Sopla envases hasta llenar %d moldes dobles" % job.rounds


func scene() -> void:
	table(TOP)
	for s: float in [-1.0, 1.0]:
		var n := group(Vector3(s * 1.5, TOP, 0.5))
		slab(n, Vector3(0.7, 2.7, 1.3), Vector3(s * 0.25, 0, 0), "8d98b8")
		slab(n, Vector3(0.12, 2.5, 1.32), Vector3(s * -0.12, 0.1, 0), "5a6b92")
		slab(n, Vector3(1.6, 0.4, 0.4), Vector3(s * 1.3, 1.1, 0), "c9d1e2")
		halves.append(n)
	slab(self, Vector3(1.2, 0.5, 0.9), Vector3(0, TOP + 3.5, 0.5), "2f74d8")
	cyl(self, 0.16, 1.0, Vector3(0, TOP + 2.75, 0.5), "c9d1e2")
	cam = Kit.camera(self, Vector3(0, 4.3, 9.0), Vector3(0, 2.5, 0.4), 34.0)


func controls() -> void:
	card_v.add_child(hold_btn("Blow", "MANTÉN PARA SOPLAR", Color("7a4fd8"), _hold, 640.0))
	gauge = meter(Vector2(634, 420), Vector2(58, 340), func(c: Control) -> void: draw_meter(c, v / 1.12, LO / 1.12, HI / 1.12, -1.0, Color("9a6bf0")))


func begin() -> void:
	notes.clear()
	_piece()


func _piece() -> void:
	v = 0.12
	on = false
	speed = rng.randf_range(0.42, 0.72)
	if bubble != null:
		bubble.queue_free()
	bubble = group(Vector3(0, TOP + 2.75, 0.5))
	var col: Color = pcol()
	var parts: Array = [cyl(bubble, 0.95, 1.7, Vector3(0, -2.6, 0), "ffffff", 0.95, 28), cyl(bubble, 0.95, 0.6, Vector3(0, -0.9, 0), "ffffff", 0.3, 28), cyl(bubble, 0.95, 0.06, Vector3(0, -2.66, 0), "ffffff", 0.95, 28)]
	for p: MeshInstance3D in parts:
		p.material_override = glass(Color(col, 0.62))
	var cap := cyl(bubble, 0.24, 0.34, Vector3(0, -0.32, 0), "ffffff")
	cap.material_override = glow(col.darkened(0.3))
	_shape()
	hint_l.text = "Mantén y suelta en la franja verde: si te pasas, revienta"
	live = true


func _shape() -> void:
	bubble.scale = Vector3(v, 0.25 + 0.75 * v, v)
	gauge.queue_redraw()


func _hold(down: bool) -> void:
	if down:
		on = live
		Sfx.loop(on, "bubble")
	elif on:
		on = false
		Sfx.loop(false)
		if v > 0.3:
			_note(WorkJob.judge(0.0 if v >= 0.92 and v <= HI else (1.0 if v < LO - 0.12 else 0.5), 0.1, 0.6))


func _note(r: String) -> void:
	live = false
	notes.append(r)
	var words: Array = ["¡Lleno justo!", "Un poco flaco", "Se queda corto" if v <= HI else "¡Reventó!"]
	if v > HI:
		burst(Vector3(0, TOP + 1.3, 0.9), pcol(), 26)
		bubble.visible = false
	else:
		bounce(bubble)
	if notes.size() >= HITS:
		close(WorkJob.merge(notes), Vector2(360, 480), words if r == WorkJob.merge(notes) else ["¡Perfectos!", "Buenos envases", "Mal soplados"])
		return
	float_text(str(words[["perfecto", "bien", "mal"].find(r)]), r != "mal", Vector2(360, 480))
	await get_tree().create_timer(0.8).timeout
	if not finished and is_inside_tree():
		_piece()


func clear() -> void:
	if bubble != null:
		bubble.queue_free()
		bubble = null


func process_game(delta: float) -> void:
	if on and live:
		v += delta * speed
		_shape()
		if v > HI + 0.06:
			on = false
			Sfx.loop(false)
			_note("mal")
