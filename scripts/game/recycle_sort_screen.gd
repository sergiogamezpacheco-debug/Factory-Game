class_name RecycleSortScreen
extends MinigameScreen
## Reciclaje · Triaje en cinta: los residuos avanzan por la cinta y hay que arrastrar cada uno a su
## contenedor antes de que llegue al final. Lo que la planta aún no trata va a RESTO.
## Cada 10 aciertos la prensa hace una bala (bonus de tiempo).

const BELT_Z: float = -1.0
const BIN_Z: float = 3.2
const START_X: float = -6.5
const END_X: float = 6.5

var p: Dictionary = {}
var plant_uid: int = -1
var bins: Array[String] = []
var bin_x: Dictionary = {}
var items: Array[Dictionary] = []
var queue: Array[String] = []
var drag: Dictionary = {}
var spawn_t: float = 0.0
var speed: float = 1.3
var ok_n: int = 0
var bad_n: int = 0
var lost_n: int = 0
var total: int = 0
var rng := RandomNumberGenerator.new()


func section() -> String:
	return "Reciclaje"


func objective() -> String:
	return "Arrastra cada residuo a su contenedor antes de que llegue al final de la cinta"


static func waste_node(parent: Node, type: String) -> Node3D:
	var td: Dictionary = Recycle.type_def(type)
	var model: String = str(td.get("model", ""))
	if model != "":
		return Kit.m3(model, parent, Vector3.ZERO, 1.6, randf() * TAU)
	var n := Node3D.new()
	parent.add_child(n)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.42
	sm.height = 0.66
	sm.radial_segments = 8
	sm.rings = 4
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(str(td.get("color", "8b5a2b")))
	sm.material = m
	mi.mesh = sm
	mi.position.y = 0.25
	n.add_child(mi)
	Build.slab(n, Vector3(0.06, 0.2, 0.06), Vector3(0, 0.5, 0), Color("3c8a2e"))
	return n


func setup_world() -> void:
	rng.randomize()
	var owner: Dictionary = company.factory_by_uid(uid) if uid >= 0 else {}
	if owner.has("recycle"):
		p = owner["recycle"]
		from_plant = true
		queue = Recycle.next_items(p, 40, rng)
	else:
		p = Recycle.new_plant()
		p["level"] = 2
		for t: String in ["carton", "plastico", "organico", "vidrio", "metal", "carton", "plastico"]:
			p["store"][t] = int(p["store"].get(t, 0)) + 4
		queue = Recycle.next_items(p, 28, rng)
	total = queue.size()
	time_left = float(Recycle.cfg()["sort_time"])
	Kit.world(self, Color("bfe8c9"), Color("e3f2e6"))
	Kit.m3("floor_tiles", self)
	Kit.box3(self, Vector3(15.0, 0.8, 1.6), Vector3(START_X + 6.5, 0.4, BELT_Z), Color("4b5468"))
	Kit.box3(self, Vector3(15.0, 0.06, 1.4), Vector3(START_X + 6.5, 0.83, BELT_Z), Color("2b2e3b"))
	Kit.box3(self, Vector3(1.8, 2.4, 1.8), Vector3(START_X - 1.2, 1.2, BELT_Z), Color("ffc928"))
	Kit.box3(self, Vector3(1.8, 2.6, 1.8), Vector3(END_X + 1.2, 1.3, BELT_Z), Color("8a94a8"))
	bins = Recycle.bins(p)
	for i: int in bins.size():
		var id: String = bins[i]
		var x: float = -4.5 + i * (9.0 / maxf(1.0, bins.size() - 1))
		bin_x[id] = x
		var td: Dictionary = Recycle.type_def(id)
		Kit.m3(str(td.get("bin", "station_grey")) if id != "resto" else "station_grey", self, Vector3(x, 0, BIN_Z), 1.3)
		var l := Kit.label3(self, (str(td["name"]) if id != "resto" else "Resto").to_upper(), Vector3(x, 0.05, BIN_Z + 1.25), 64, Color(str(td.get("color", "5a648c"))).darkened(0.35))
		l.rotation.x = -PI / 2.0
		l.outline_size = 12
		l.outline_modulate = Color.WHITE
	cam = Kit.camera(self, Vector3(0, 13.5, 8.5), Vector3(0, 0, 1.2), 50.0)


func setup_ui() -> void:
	info("Arrastra cada residuo a su contenedor. Lo que la planta aún no trata (o no sabes dónde va) va a RESTO.", screen_h() - 200)
	set_progress(0.0)


func process_game(delta: float) -> void:
	spawn_t -= delta
	if spawn_t <= 0.0 and not queue.is_empty():
		spawn_t = maxf(0.9, 2.0 - (ok_n + bad_n) * 0.04)
		var t: String = queue.pop_back()
		var n: Node3D = waste_node(self, t)
		n.position = Vector3(START_X, 0.86, BELT_Z)
		items.append({"type": t, "node": n})
	for it: Dictionary in items.duplicate():
		if not drag.is_empty() and drag["it"] == it:
			continue
		var n: Node3D = it["node"]
		n.position.x += delta * speed
		if n.position.x >= END_X:
			items.erase(it)
			n.queue_free()
			lost_n += 1
			if from_plant:
				Recycle.sort_item(company, p, str(it["type"]), "__perdido")
			float_text("Se ha escapado", false, sp(Vector3(END_X, 1.0, BELT_Z)))
			_check_end()
	speed = 1.3 + (ok_n + bad_n) * 0.03


func _unhandled_input(e: InputEvent) -> void:
	if finished or paused:
		return
	var t := e as InputEventScreenTouch
	if t != null and t.index == 0:
		if t.pressed:
			var best: Dictionary = {}
			var bd: float = 90.0
			for it: Dictionary in items:
				var dd: float = t.position.distance_to(sp((it["node"] as Node3D).position + Vector3(0, 0.3, 0)))
				if dd < bd:
					bd = dd
					best = it
			if not best.is_empty():
				drag = {"it": best}
		elif not drag.is_empty():
			_drop(drag["it"], plane_point(t.position, 0.0))
			drag = {}
		return
	var d := e as InputEventScreenDrag
	if d != null and not drag.is_empty():
		(drag["it"]["node"] as Node3D).position = plane_point(d.position, 1.4)


func _drop(it: Dictionary, at: Vector3) -> void:
	var n: Node3D = it["node"]
	var best: String = ""
	var bd: float = 1.6
	for id: String in bins:
		var dd: float = Vector2(at.x - float(bin_x[id]), at.z - BIN_Z).length()
		if dd < bd:
			bd = dd
			best = id
	if best == "":
		n.create_tween().tween_property(n, "position", Vector3(n.position.x, 0.86, BELT_Z), 0.2)
		return
	items.erase(it)
	var type: String = str(it["type"])
	var right: String = Recycle.right_bin(p, type)
	var good: bool = best == right
	if from_plant:
		Recycle.sort_item(company, p, type, best)
	if good:
		ok_n += 1
		burst(Vector3(float(bin_x[best]), 1.6, BIN_Z), Color(str(Recycle.type_def(best).get("color", "9aa3b8"))), 10)
		float_text("¡Perfecto!" if right != "resto" else "Bien: a resto", true, sp(Vector3(float(bin_x[best]), 2.0, BIN_Z)))
		if ok_n % 10 == 0:
			time_left += 5.0
			float_text("¡Bala prensada! +5 s", true)
	else:
		bad_n += 1
		var nm: String = str(Recycle.type_def(right).get("name", "Resto")) if right != "resto" else "Resto"
		float_text("Iba en %s" % nm.to_upper(), false, sp(Vector3(float(bin_x[best]), 2.0, BIN_Z)))
	var tw := n.create_tween()
	tw.tween_property(n, "position", Vector3(float(bin_x[best]), 1.2, BIN_Z), 0.15)
	tw.tween_property(n, "scale", Vector3.ONE * 0.1, 0.15)
	tw.tween_callback(n.queue_free)
	set_progress(float(ok_n + bad_n + lost_n) / maxf(1.0, total))
	_check_end()


func _check_end() -> void:
	if queue.is_empty() and items.is_empty():
		end_game("¡Cinta vacía!")


func results() -> Dictionary:
	var done: int = ok_n + bad_n + lost_n
	var acc: float = float(ok_n) / maxf(1.0, done)
	var stars: int = 3 if acc >= 0.9 and done >= 10 else (2 if acc >= 0.7 else 1)
	var lines: Array[String] = ["Bien clasificados: %d · mal: %d · escapados: %d" % [ok_n, bad_n, lost_n]]
	if from_plant:
		lines.append("Material recuperado listo para vender: %d monedas" % Recycle.recovered_value(p))
	return {"stars": stars, "lines": lines}
