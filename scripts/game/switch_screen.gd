class_name SwitchScreen
extends MinigameScreen
## Terminal · Cambio de agujas: los vagones llegan por la vía principal y hay que poner la aguja
## hacia la vía de su color antes de que pasen. Se toca la vía o su botón.

const COLORS: Array[Color] = [Color("ef3b4a"), Color("2f74d8"), Color("3cbf4f")]
const MODELS: Array[String] = ["container_red", "container_blue", "container_green"]
const NAMES: Array[String] = ["ROJA", "AZUL", "VERDE"]
const TX: Array[float] = [-3.2, 0.0, 3.2]
const TOP: float = -9.0
const JZ: float = 0.0

var sw: RailSwitch
var nodes: Dictionary = {}
var blade: Node3D
var arrow: MeshInstance3D
var buttons: Array[Button] = []


func section() -> String:
	return "Agujas"


func objective() -> String:
	return "Pon la aguja hacia la vía del color de cada vagón antes de que llegue"


func setup_world() -> void:
	var cfg: Dictionary = Railway.cfg()["switch"]
	time_left = float(cfg["time"])
	sw = RailSwitch.new(randi(), int(cfg["wagons"]))
	Kit.world(self, Color("bfe3f7"), Color("e3ecff"))
	Build.slab(self, Vector3(60, 0.2, 60), Vector3(0, -0.22, 0), Color("88cf62"))
	Build.slab(self, Vector3(14, 0.1, 30), Vector3(0, -0.1, 0), Color("c9b99b"))
	_rail(Vector3(0, 0, TOP - 4.0), Vector3(0, 0, JZ))
	for i: int in 3:
		_rail(Vector3(0, 0, JZ), Vector3(TX[i], 0, JZ + 3.4))
		_rail(Vector3(TX[i], 0, JZ + 3.4), Vector3(TX[i], 0, JZ + 12.0))
		Kit.box3(self, Vector3(2.0, 0.04, 6.0), Vector3(TX[i], 0.02, JZ + 7.0), COLORS[i].lightened(0.35))
	blade = Node3D.new()
	add_child(blade)
	blade.position = Vector3(0, 0.3, JZ)
	arrow = Kit.box3(blade, Vector3(0.35, 0.12, 2.4), Vector3(0, 0, 1.3), Color("ffd21f"), true)
	Build.cyl(self, 0.35, 0.9, Vector3(-1.6, 0, JZ), Color("5d6679"))
	Kit.m3("worker_tablet", self, Vector3(-2.6, 0, JZ - 0.8), 1.2, 0.8)
	Kit.m3("tree", self, Vector3(-5.6, 0, -6.0), 1.3)
	Kit.m3("tree", self, Vector3(5.4, 0, -4.0), 1.1)
	cam = Kit.camera(self, Vector3(0, 15.0, 13.0), Vector3(0, 0, 0.6), 52.0)


func _rail(a: Vector3, b: Vector3) -> void:
	var n := Node3D.new()
	add_child(n)
	n.position = (a + b) / 2.0
	var d: Vector3 = b - a
	n.rotation.y = atan2(d.x, d.z)
	var length: float = d.length()
	for i: int in int(length / 0.8):
		Build.slab(n, Vector3(1.4, 0.06, 0.24), Vector3(0, 0.02, -length / 2.0 + 0.4 + i * 0.8), Color("7a5a3c"))
	for s: float in [-0.45, 0.45]:
		Build.slab(n, Vector3(0.1, 0.1, length), Vector3(s, 0.08, 0), Color("6b748c"))


func setup_ui() -> void:
	var row := Kit.hbox(14)
	for i: int in 3:
		var b := Kit.button("VÍA %s\n%s" % [Options.symbol(["red", "blue", "green"][i]), NAMES[i]], COLORS[i], 24, 210, 110)
		b.name = "Track%d" % i
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		var k: int = i
		b.pressed.connect(func() -> void: set_track(k))
		buttons.append(b)
		row.add_child(b)
	Kit.place(ui, row, Vector2(30, screen_h() - 150), Vector2(660, 0))
	info("El primer vagón que llegue a la aguja seguirá la flecha amarilla. Toca la vía de su color.", screen_h() - 250)
	set_track(1)


func set_track(i: int) -> void:
	if finished:
		return
	sw.set_track(i)
	Sfx.play("ratchet")
	var d := Vector3(TX[i], 0, 3.4)
	blade.create_tween().tween_property(blade, "rotation:y", atan2(d.x, d.z), 0.12)
	(arrow.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = COLORS[i].lightened(0.25)


## Punto del recorrido: baja recto hasta la aguja y sigue por la vía elegida.
func _at(w: Dictionary) -> Vector3:
	var d: float = float(w["d"])
	if d <= RailSwitch.JUNCTION or int(w["track"]) < 0:
		return Vector3(0, 0.2, TOP + d)
	var over: float = d - RailSwitch.JUNCTION
	var x: float = TX[int(w["track"])]
	var diag: float = Vector2(x, 3.4).length()
	if over < diag:
		return Vector3(x * over / diag, 0.2, JZ + 3.4 * over / diag)
	return Vector3(x, 0.2, JZ + 3.4 + over - diag)


func process_game(delta: float) -> void:
	for ev: Dictionary in sw.step(delta):
		var w: Dictionary = ev["wagon"]
		if str(ev["type"]) == "aguja":
			float_text("¡Bien!" if bool(ev["ok"]) else "¡Vía equivocada!", bool(ev["ok"]), sp(Vector3(0, 1.5, JZ)))
			set_progress(float(sw.good + sw.bad) / float(sw.total))
		elif nodes.has(w["id"] if w.has("id") else -1):
			(nodes[w["id"]] as Node3D).queue_free()
			nodes.erase(w["id"])
	for w: Dictionary in sw.wagons:
		if not w.has("id"):
			w["id"] = nodes.size() + 1000 * (sw.good + sw.bad) + randi() % 100000
			var n := Node3D.new()
			add_child(n)
			Kit.box3(n, Vector3(1.0, 0.25, 2.2), Vector3(0, 0.25, 0), Color("4b5468"))
			Kit.m3(MODELS[int(w["color"])], n, Vector3(0, 0.38, 0), 1.45, PI / 2.0)
			if Options.symbols:
				var sl := Kit.label3(n, Options.symbol(["red", "blue", "green"][int(w["color"])]), Vector3(0, 1.5, 0), 120, Color.WHITE)
				sl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				sl.outline_size = 26
			nodes[w["id"]] = n
		(nodes[w["id"]] as Node3D).position = _at(w)
	if sw.done() and sw.wagons.is_empty():
		end_game("¡Tren desviado!")


func results() -> Dictionary:
	var line: String = "Vagones en su vía: %d de %d" % [sw.good, sw.total]
	var lines: Array[String] = [line]
	if from_rail:
		lines.append_array(Railway.finish_game(company, "agujas", sw.stars(), "El tren entra en la vía de carga")["lines"])
	return {"stars": sw.stars(), "lines": lines}


func can_retry() -> bool:
	return not from_rail
