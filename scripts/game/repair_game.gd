class_name RepairGame
extends Control
## Minijuego de reparación: la aguja recorre el indicador y hay que apretar cada tornillo cuando
## pasa por la franja verde. Leve: 4 tornillos, media: 5, grave: 6 (y la aguja va más rápido).
## Tres fallos y hay que volver a empezar.

signal done(ok: bool)

var kind: String = "leve"
var needle: float = 0.0
var dir: float = 1.0
var speed: float = 0.9
var zone: Vector2 = Vector2(0.42, 0.58)
var hits: int = 0
var need: int = 4
var misses: int = 0
var gauge: Control
var info: Label
var screws: HBoxContainer
var finished: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group("modal")
	need = {"leve": 4, "media": 5, "grave": 6}.get(kind, 4)
	speed = {"leve": 0.8, "media": 1.0, "grave": 1.25}.get(kind, 0.9)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var p := Kit.panel(Color.WHITE, 26, 6, 18)
	var col := Kit.vbox(14)
	col.add_child(Kit.text("REPARACIÓN", 34, Kit.NAVY))
	info = Kit.text("Aprieta cada tornillo cuando la aguja esté en verde", 20, Color("5a648c"))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(560, 0)
	col.add_child(info)
	screws = Kit.hbox(10)
	screws.alignment = BoxContainer.ALIGNMENT_CENTER
	for i: int in need:
		var sc := Kit.text("⚙", 44, Color("b8bfcc"))
		screws.add_child(sc)
	col.add_child(screws)
	gauge = Control.new()
	gauge.custom_minimum_size = Vector2(560, 70)
	gauge.draw.connect(_draw_gauge)
	col.add_child(gauge)
	var b := Kit.button("APRETAR", Kit.ORANGE, 30, 360, 96)
	b.name = "Tighten"
	b.pressed.connect(_press)
	col.add_child(b)
	var c := Kit.button("SALIR", Color("8d98b8"), 18, 160, 50)
	c.name = "RepairExit"
	c.pressed.connect(func() -> void: _end(false))
	col.add_child(c)
	p.add_child(col)
	add_child(p)
	p.reset_size()
	p.position = Vector2((720.0 - p.get_combined_minimum_size().x) / 2.0, 300)
	_new_zone()


func _new_zone() -> void:
	var w: float = {"leve": 0.2, "media": 0.16, "grave": 0.13}.get(kind, 0.18)
	var c: float = randf_range(0.15 + w / 2.0, 0.85 - w / 2.0)
	zone = Vector2(c - w / 2.0, c + w / 2.0)


func _process(delta: float) -> void:
	if finished:
		return
	needle += dir * speed * delta
	if needle >= 1.0:
		needle = 1.0
		dir = -1.0
	elif needle <= 0.0:
		needle = 0.0
		dir = 1.0
	gauge.queue_redraw()


func _draw_gauge() -> void:
	var w: float = gauge.size.x
	gauge.draw_rect(Rect2(0, 18, w, 34), Color("e3e8f2"))
	gauge.draw_rect(Rect2(zone.x * w, 18, (zone.y - zone.x) * w, 34), Color("3fcf5e"))
	gauge.draw_rect(Rect2(0, 18, w, 34), Color("5a648c"), false, 3.0)
	var x: float = needle * w
	gauge.draw_rect(Rect2(x - 4, 6, 8, 58), Color("1d2b5e"))


func _press() -> void:
	if finished:
		return
	if needle >= zone.x and needle <= zone.y:
		(screws.get_child(hits) as Label).add_theme_color_override("font_color", Color("1f8f4e"))
		hits += 1
		Sfx.play("ratchet")
		speed *= 1.08
		if hits >= need:
			info.text = "¡Arreglado!"
			_end(true)
			return
		_new_zone()
	else:
		misses += 1
		Sfx.play("bad")
		Sfx.vibrate(60)
		info.text = "¡Se ha soltado! Fallos: %d/3" % misses
		if misses >= 3:
			_end(false)


func _end(ok: bool) -> void:
	finished = true
	await get_tree().create_timer(0.5).timeout
	done.emit(ok)
	queue_free()
