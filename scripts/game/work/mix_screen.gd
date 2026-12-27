class_name MixScreen
extends WorkScreen
## Limpieza · Producción: mantén cada grifo hasta su marca para que la cuba tenga el color de la muestra.

const TOP: float = 0.95
var want: Array[float] = []
var got: Array[float] = [0.0, 0.0, 0.0]
var cols: Array[Color] = []
var on: int = -1
var liquid_n: MeshInstance3D
var streams: Array[MeshInstance3D] = []
var tanks: Array[MeshInstance3D] = []
var swatch: Control
var btns: Array[Button] = []
var bars: Array[Control] = []


func trade() -> String:
	return "limpieza"


func objective() -> String:
	return "Prepara %d mezclas del color de la muestra" % job.rounds


func scene() -> void:
	table(TOP)
	cyl(self, 1.35, 0.14, Vector3(0, TOP, 0.9), "5a6b92", -1.0, 32)
	liquid_n = cyl(self, 1.2, 1.0, Vector3(0, TOP + 0.14, 0.9), "e8f6f6", -1.0, 32)
	var g := cyl(self, 1.26, 1.9, Vector3(0, TOP + 0.14, 0.9), "ffffff", -1.0, 32)
	g.material_override = glass(Color(1, 1, 1, 0.2))
	slab(self, Vector3(4.6, 0.16, 0.4), Vector3(0, 4.35, 0.5), "5a6b92")
	for i: int in 3:
		var x: float = -1.55 + i * 1.55
		tanks.append(cyl(self, 0.52, 1.0, Vector3(x, 4.5, 0.5), "ffffff", -1.0, 24))
		cyl(self, 0.56, 0.16, Vector3(x, 5.5, 0.5), "5a6b92", -1.0, 24)
		cyl(self, 0.12, 0.5, Vector3(x * 0.45, 3.85, 0.8), "5a6b92")
		var pipe := Kit.box3(self, Vector3(absf(x) * 0.6 + 0.12, 0.12, 0.12), Vector3(x * 0.72, 4.28, 0.75), Color("5a6b92"))
		pipe.visible = i != 1
		var s := cyl(self, 0.075, 1.0, Vector3(x * 0.45, 2.9, 0.8), "ffffff")
		s.visible = false
		streams.append(s)
	cam = Kit.camera(self, Vector3(0, 4.6, 9.6), Vector3(0, 2.75, 0.4), 34.0)


func controls() -> void:
	var row := Kit.hbox(12)
	for i: int in 3:
		var v := Kit.vbox(6)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var m := Control.new()
		m.custom_minimum_size = Vector2(0, 30)
		m.draw.connect(_measure.bind(m, i))
		v.add_child(m)
		bars.append(m)
		var b := hold_btn("Tap_%d" % i, "MANTÉN", Kit.BLUE, _open.bind(i))
		btns.append(b)
		v.add_child(b)
		row.add_child(v)
	card_v.add_child(row)
	swatch = meter(Vector2(560, 236), Vector2(146, 150), func(c: Control) -> void:
		c.draw_style_box(Kit.sb(Color.WHITE, 20, Color("c9d1e2"), 3), Rect2(0, 0, 146, 150))
		c.draw_style_box(Kit.sb(WorkJob.blend(cols, want), 14), Rect2(12, 12, 122, 84)))
	var sl := Kit.text("MUESTRA", 20, Kit.NAVY)
	Kit.place(swatch, sl, Vector2(0, 104), Vector2(146, 34))


## Medida de cada grifo con su franja verde.
func _measure(c: Control, i: int) -> void:
	var w: float = c.size.x
	c.draw_style_box(Kit.sb(Color("1b2a55"), 14), Rect2(0, 0, w, 30))
	if want.is_empty():
		return
	var k: float = (w - 12.0) / 0.55
	c.draw_rect(Rect2(6 + (want[i] - 0.035) * k, 5, 0.07 * k, 20), Color("4fd06a"))
	c.draw_style_box(Kit.sb(cols[i], 8), Rect2(6, 10, maxf(4.0, minf(got[i], 0.55) * k), 10))
	c.draw_circle(Vector2(6 + minf(got[i], 0.55) * k, 15), 9, Color.WHITE)


func begin() -> void:
	cols = [pcol(), Color("ffffff"), Color("ffd21f") if pcol().b > 0.6 else Color("2f8cff")]
	want = WorkJob.recipe(rng)
	got = [0.0, 0.0, 0.0]
	for i: int in 3:
		(tanks[i].mesh as CylinderMesh).material.albedo_color = cols[i]
		streams[i].material_override = glow(cols[i])
	hint_l.text = "Mantén cada grifo hasta la franja verde"
	_paint()
	live = true


func _open(down: bool, i: int) -> void:
	if down and not live:
		return
	if not down and on != i:
		return
	on = i if down else -1
	for k: int in 3:
		streams[k].visible = k == on
	Sfx.loop(on >= 0)
	if not down and live and range(3).all(func(k: int) -> bool: return got[k] >= want[k] - 0.035):
		_close()


func _close() -> void:
	var notes: Array = range(3).map(func(k: int) -> String: return WorkJob.judge(absf(got[k] - want[k]), 0.04, 0.09))
	var res: String = "mal" if WorkJob.likeness(want, got) < 0.72 else ("perfecto" if notes.count("perfecto") == 3 else "bien")
	if res != "mal":
		burst(Vector3(0, TOP + 1.8, 0.9), WorkJob.blend(cols, got), 16)
	close(res, Vector2(360, 470), ["¡Color perfecto!", "Se parece bastante", "Ese color no es"])


func _paint() -> void:
	var t: float = got[0] + got[1] + got[2]
	liquid_n.visible = t > 0.01
	liquid_n.scale.y = maxf(0.02, t * 1.7)
	liquid_n.position.y = TOP + 0.14 + t * 0.85
	(liquid_n.mesh as CylinderMesh).material.albedo_color = WorkJob.blend(cols, got)
	swatch.queue_redraw()
	for b: Control in bars:
		b.queue_redraw()


func process_game(delta: float) -> void:
	if on >= 0 and live:
		got[on] = minf(0.6, got[on] + delta * 0.2)
		_paint()
