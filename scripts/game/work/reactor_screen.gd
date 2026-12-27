class_name ReactorScreen
extends WorkScreen
## Química · Producción: calor y presión suben solos. Abre cada válvula lo justo para tener las dos agujas en verde.

const TOP: float = 0.95
var sim: WorkJob.Reactor
var cool: bool = false
var vent: bool = false
var dial_h: Control
var dial_p: Control
var arc: Control
var core: MeshInstance3D
var valves: Array[Node3D] = []
var steam: CPUParticles3D
var _alarms: int = 0


func trade() -> String:
	return "quimica"


func rounds_max() -> int:
	return 3


func per_piece() -> int:
	return super.per_piece() + 2


func objective() -> String:
	return "Completa %d reacciones con las agujas en verde" % job.rounds


func scene() -> void:
	table(TOP)
	cyl(self, 1.0, 0.35, Vector3(0, TOP, 0.4), "5a6b92", -1.0, 28)
	core = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.15
	sm.height = 2.3
	core.mesh = sm
	core.position = Vector3(0, TOP + 1.35, 0.4)
	add_child(core)
	var band := cyl(self, 1.2, 0.16, Vector3(0, TOP + 1.27, 0.4), "ffd21f", -1.0, 32)
	band.scale = Vector3(0.99, 1, 0.99)
	cyl(self, 0.24, 0.9, Vector3(0, TOP + 2.35, 0.4), "8d98b8")
	for s: float in [-1.0, 1.0]:
		cyl(self, 0.5, 2.0, Vector3(s * 2.35, TOP, 0.0), "4ac8ff" if s < 0 else "ff9f1c", -1.0, 24)
		cyl(self, 0.52, 0.16, Vector3(s * 2.35, TOP + 2.0, 0.0), "ffffff", -1.0, 24)
		var p := Kit.box3(self, Vector3(1.5, 0.18, 0.18), Vector3(s * 1.6, TOP + 0.8, 0.5), Color("c9d1e2"))
		p.name = "Pipe"
		var v := group(Vector3(s * 1.55, TOP + 0.8, 0.95))
		var rim := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.25
		tm.outer_radius = 0.38
		tm.material = glow(Color("ef3b4a"))
		rim.mesh = tm
		rim.rotation.x = PI / 2.0
		v.add_child(rim)
		Kit.box3(v, Vector3(0.6, 0.08, 0.06), Vector3.ZERO, Color("a81f2e"))
		Kit.box3(v, Vector3(0.08, 0.6, 0.06), Vector3.ZERO, Color("a81f2e"))
		valves.append(v)
	steam = CPUParticles3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.12
	bm.height = 0.24
	bm.material = glass(Color(1, 1, 1, 0.5))
	steam.mesh = bm
	steam.amount = 24
	steam.direction = Vector3.UP
	steam.spread = 18.0
	steam.initial_velocity_min = 1.4
	steam.initial_velocity_max = 2.4
	steam.gravity = Vector3.ZERO
	steam.position = Vector3(0, TOP + 3.2, 0.4)
	steam.emitting = false
	add_child(steam)
	cam = Kit.camera(self, Vector3(0, 4.4, 9.4), Vector3(0, 2.3, 0.4), 34.0)


func controls() -> void:
	var row := Kit.hbox(14)
	row.add_child(hold_btn("Cool", "ENFRIAR", Color("2f9be8"), func(on: bool) -> void: cool = on))
	row.add_child(hold_btn("Vent", "SOLTAR PRESIÓN", Color("f08a1c"), func(on: bool) -> void: vent = on))
	card_v.add_child(row)
	dial_h = meter(Vector2(40, 330), Vector2(220, 220), func(c: Control) -> void: _dial(c, sim.heat, "CALOR"))
	dial_p = meter(Vector2(460, 330), Vector2(220, 220), func(c: Control) -> void: _dial(c, sim.press, "PRESIÓN"))
	arc = meter(Vector2(285, 330), Vector2(150, 150), func(c: Control) -> void:
		c.draw_circle(Vector2(75, 75), 70, Color("1b2a55"))
		c.draw_arc(Vector2(75, 75), 54, -PI / 2.0, -PI / 2.0 + TAU * clampf(sim.green / WorkJob.Reactor.NEED, 0.001, 1.0), 40, Color("4fd06a"), 18, true)
		var s: float = maxf(0.0, WorkJob.Reactor.NEED - sim.green)
		c.draw_string(Kit.font(), Vector2(0, 90), "%d s" % int(ceil(s)), HORIZONTAL_ALIGNMENT_CENTER, 150, 40, Color.WHITE))


func _dial(c: Control, v: float, t: String) -> void:
	var m := Vector2(110, 110)
	c.draw_circle(m, 106, Color("c9d1e2"))
	c.draw_circle(m, 98, Color.WHITE)
	var a0: float = PI * 0.8
	var k: float = PI * 1.4
	c.draw_arc(m, 78, a0, a0 + k, 48, Color("dfe4ee"), 22, true)
	c.draw_arc(m, 78, a0 + k * WorkJob.Reactor.LO, a0 + k * WorkJob.Reactor.HI, 24, Color("4fd06a"), 22, true)
	c.draw_arc(m, 78, a0 + k * WorkJob.Reactor.RED, a0 + k, 12, Color("ef3b4a"), 22, true)
	var a: float = a0 + k * v
	c.draw_line(m, m + Vector2.from_angle(a) * 76, Color("16224d"), 9, true)
	c.draw_circle(m, 14, Color("16224d"))
	c.draw_string(Kit.font(), Vector2(0, 178), t, HORIZONTAL_ALIGNMENT_CENTER, 220, 24, Color("16224d"))


func begin() -> void:
	sim = WorkJob.Reactor.new()
	_alarms = 0
	core.material_override = glow(pcol().darkened(0.1))
	hint_l.text = "Mantén cada botón solo lo justo: las dos agujas, en verde"
	live = true


func process_game(delta: float) -> void:
	if not live:
		return
	sim.step(delta, cool, vent)
	steam.emitting = vent
	valves[0].rotation.z += delta * (4.0 if cool else 0.0)
	valves[1].rotation.z += delta * (4.0 if vent else 0.0)
	core.scale = Vector3.ONE * (1.0 + sim.press * 0.05 + sin(time_left * 9.0) * 0.008 * sim.heat)
	(core.material_override as StandardMaterial3D).albedo_color = pcol().darkened(0.1).lerp(Color("ff3b2a"), maxf(0.0, sim.heat - 0.6))
	if sim.alarms > _alarms:
		_alarms = sim.alarms
		float_text("¡Demasiado!", false, Vector2(360, 600))
	for c: Control in [dial_h, dial_p, arc]:
		c.queue_redraw()
	if sim.done():
		cool = false
		vent = false
		steam.emitting = false
		burst(core.position + Vector3(0, 1.2, 0), pcol(), 16)
		close(sim.judge(), Vector2(360, 620), ["¡Reacción perfecta!", "Reacción completa", "Lote estropeado"])
