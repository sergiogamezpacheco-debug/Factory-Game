class_name ForgeScreen
extends WorkScreen
## Metalurgia · Acabado: golpea cuando el aro llegue a su marca y el metal esté naranja. Si se enfría, al horno.

const TOP: float = 0.95
const HITS: int = 5
const COLD: float = 0.35
const HOT: float = 0.9
var heat: float = 1.0
var beat: float = 0.0
var pace: float = 1.0
var hits: int = 0
var faults: int = 0
var heating: bool = false
var bar: MeshInstance3D
var hammer: Node3D
var piece: Node3D
var gauge: Control
var ring_c: Control
var _busy: bool = false


func trade() -> String:
	return "metalurgia"


func finishing() -> bool:
	return true


func objective() -> String:
	return "Forja %d piezas a golpe de martillo" % job.rounds


func scene() -> void:
	table(TOP)
	cyl(self, 0.95, 0.5, Vector3(0, TOP, 0.8), "8a5a2b", -1.0, 24)
	slab(self, Vector3(1.2, 0.35, 0.8), Vector3(0, TOP + 0.5, 0.8), "6b7690")
	slab(self, Vector3(2.5, 0.42, 1.05), Vector3(0, TOP + 0.85, 0.8), "8d98b8")
	# Horno al lado
	slab(self, Vector3(1.3, 2.0, 1.4), Vector3(-2.5, TOP, -0.4), "8a3a22")
	slab(self, Vector3(0.8, 0.8, 0.06), Vector3(-2.5, TOP + 0.5, 0.32), "ffb020").material_override = glow(Color("ff9a2a"))
	hammer = group(Vector3(0.5, TOP + 3.1, 0.8))
	slab(hammer, Vector3(0.7, 0.65, 0.85), Vector3(0, -0.3, 0), "4b5468")
	slab(hammer, Vector3(2.0, 0.2, 0.2), Vector3(1.2, -0.1, 0), "b5651d")
	cam = Kit.camera(self, Vector3(0, 5.0, 8.4), Vector3(0, 2.1, 0.5), 34.0)


func controls() -> void:
	card_v.add_child(hold_btn("Oven", "MANTÉN: AL HORNO", Color("d9582b"), func(on: bool) -> void: heating = on and live, 640.0))
	gauge = meter(Vector2(24, 420), Vector2(58, 340), func(c: Control) -> void: draw_meter(c, heat, COLD, HOT, -1.0, _metal()))
	ring_c = canvas(func(c: Control) -> void:
		if not live or heating:
			return
		var at: Vector2 = sp(Vector3(0, TOP + 1.5, 0.9))
		c.draw_arc(at, 58, 0, TAU, 40, Color(1, 1, 1, 0.9), 9, true)
		var r: float = 58.0 + 110.0 * (1.0 - _pulse())
		c.draw_arc(at, r, 0, TAU, 48, Color("4fd06a") if on_beat() else Color("ffd21f"), 7, true))


## 1 cuando el aro llega a la marca.
func _pulse() -> float:
	return beat / 1.15


func on_beat() -> bool:
	return _pulse() > 0.74


func _metal() -> Color:
	return Color("6b7690").lerp(Color("ff6a1f"), clampf(heat * 1.6 - 0.3, 0.0, 1.0)).lerp(Color("ffe27a"), clampf((heat - 0.7) * 2.6, 0.0, 1.0))


func begin() -> void:
	heat = 0.85
	beat = 0.0
	hits = 0
	faults = 0
	heating = false
	piece = group(Vector3(0, TOP + 1.27, 0.8))
	bar = slab(piece, Vector3(1.0, 0.6, 0.6), Vector3.ZERO, "ff7a2a")
	bar.material_override = glow(_metal())
	_say()
	live = true


func _say() -> void:
	hint_l.text = "Metal frío: mantén el botón para calentarlo" if heat < COLD else "Golpea cuando el aro toque la marca (%d de %d)" % [hits, HITS]


func clear() -> void:
	if piece != null:
		piece.queue_free()
		piece = null


func _unhandled_input(e: InputEvent) -> void:
	var t: InputEventScreenTouch = _touch(e)
	if t == null or not t.pressed or heating or _busy or t.position.y > screen_h() - 230.0:
		return
	_busy = true
	var ok: bool = on_beat() and heat >= COLD
	var cold: bool = heat < COLD
	var tw := hammer.create_tween()
	tw.tween_property(hammer, "position:y", TOP + 2.25, 0.07)
	tw.tween_callback(func() -> void: _strike(ok, cold))
	tw.tween_property(hammer, "position:y", TOP + 3.1, 0.2)
	tw.tween_callback(func() -> void: _busy = false)


func _strike(ok: bool, cold: bool) -> void:
	if not live:
		return
	Sfx.play("box")
	shake(0.06)
	beat = 0.0
	if not ok:
		faults += 1
		float_text("¡Está frío!" if cold else "¡A destiempo!", false, Vector2(360, 470))
		_say()
		return
	hits += 1
	heat = maxf(0.0, heat - 0.07)
	burst(Vector3(0, TOP + 1.7, 1.1), Color("ffd21f"), 12)
	Sfx.vibrate(25)
	var k: float = float(hits) / HITS
	bar.create_tween().tween_property(bar, "scale", Vector3(1.0 + k * 0.9, 1.0 - k * 0.55, 1.0 + k * 0.25), 0.1)
	bar.position.y = 0.3 * (1.0 - k * 0.55)
	if hits >= HITS:
		var done := Kit.m3(model(kind()), piece, Vector3(0, 0.1, 0.0), 1.7, 0.4)
		done.scale = Vector3.ONE * 0.2
		done.create_tween().tween_property(done, "scale", Vector3.ONE * 1.7, 0.3).set_trans(Tween.TRANS_BACK)
		bar.visible = false
		close("perfecto" if faults == 0 else ("bien" if faults <= 3 else "mal"), Vector2(360, 470), ["¡Forja perfecta!", "Buena pieza", "Pieza rajada"])
	else:
		_say()


func process_game(delta: float) -> void:
	if live and piece != null:
		if heating:
			heat = minf(1.0, heat + delta * 0.45)
			piece.position = piece.position.lerp(Vector3(-2.5, TOP + 0.6, 0.6), delta * 9.0)
		else:
			heat = maxf(0.0, heat - delta * 0.055)
			piece.position = piece.position.lerp(Vector3(0, TOP + 1.27, 0.8), delta * 9.0)
			beat = fmod(beat + delta * pace, 1.15)
		var was: bool = hint_l.text.begins_with("Metal")
		if was != (heat < COLD):
			_say()
		if bar.visible:
			(bar.material_override as StandardMaterial3D).albedo_color = _metal()
	gauge.queue_redraw()
	ring_c.queue_redraw()
