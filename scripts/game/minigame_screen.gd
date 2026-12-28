class_name MinigameScreen
extends Screen
## Base de los minijuegos de sección: objetivo, tiempo, aviso, resultado y utilidades táctiles.

## uid de la fábrica real; -1 = práctica.
var uid: int = -1
var from_factory: bool = false
## Minijuego de un puesto del puerto (uid = edificio del puerto).
var from_port: bool = false
var from_plant: bool = false
## Turno en la cafetería.
var from_cafe: bool = false
## Minijuego de un puesto de la terminal de tren.
var from_rail: bool = false
## Práctica de la escuela o salida de los bomberos.
var from_town: bool = false
var f: Dictionary = {}
var type_id: String = "alimentacion"
var time_left: float = 90.0
## Producto real de cada hueco del minijuego (Recepción y Empaquetado usan 4 huecos).
var kinds: Array[int] = []
## Producto elegido en Producción (-1 = lo que falte para los pedidos).
var make_kind: int = -1
var finished: bool = false
## Reto del día: misma partida para todos.
var daily: bool = false
## Pausado mientras se pregunta si salir.
var paused: bool = false
var _timer_l: Label
var _bar: Bar
var _info: Label
var _info_panel: PanelContainer


func section() -> String:
	return ""


func objective() -> String:
	return ""


func build() -> void:
	var owner: Dictionary = company.factory_by_uid(uid) if uid >= 0 else {}
	from_factory = owner.has("factory")
	from_port = owner.has("port")
	from_plant = owner.has("recycle")
	from_cafe = owner.has("cafe")
	from_rail = owner.has("rail")
	from_town = owner.has("school") or owner.has("fire")
	company.rail_busy = from_rail
	if from_factory:
		f = owner["factory"]
		type_id = str(f["type"])
	else:
		type_id = app.lab_type if app != null else str(Catalog.data()["lab_type"])
	kinds.assign(range(Catalog.products(type_id).size()))
	setup_world()
	top_bar()
	var obj := Kit.panel(Kit.WHITE, 22, 6, 12)
	var col := Kit.vbox(8)
	var t := Kit.text(objective(), 23, Kit.NAVY)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(560, 0)
	col.add_child(t)
	var row := Kit.hbox(10)
	_bar = Bar.new(430, 24, Color("ffbe1f"), true)
	row.add_child(_bar)
	row.add_child(Kit.icon("timer", 34))
	_timer_l = Kit.text("", 26, Kit.NAVY)
	_timer_l.custom_minimum_size = Vector2(70, 0)
	row.add_child(_timer_l)
	col.add_child(row)
	obj.add_child(col)
	Kit.place(ui, obj, Vector2(70, 120), Vector2(580, 0))
	var exit := Kit.button("✖", Kit.RED, 26, 54, 54)
	exit.name = "Exit"
	exit.pressed.connect(request_exit)
	Kit.place(ui, exit, Vector2(8, 128))
	setup_ui()


func _exit_tree() -> void:
	if company != null and from_rail:
		company.rail_busy = false


## Botón ✖ o botón atrás del móvil: pregunta antes de abandonar la partida.
func request_exit() -> void:
	if finished:
		go_back()
		return
	if paused:
		return
	paused = true
	var col := Kit.modal(ui, "¿Salir del minijuego?", 660.0, false)
	var t := Kit.text(exit_note(), 22, Kit.NAVY)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(560, 0)
	col.add_child(t)
	var row := Kit.hbox(14)
	var stay := Kit.button("SEGUIR", Kit.GREEN, 24, 220, 76)
	stay.name = "Stay"
	stay.pressed.connect(resume)
	row.add_child(stay)
	var leave := Kit.button("SALIR", Kit.RED, 24, 220, 76)
	leave.name = "ConfirmExit"
	leave.pressed.connect(func() -> void:
		abandon()
		go_back())
	row.add_child(leave)
	col.add_child(row)


## Texto del aviso al salir a medias.
func exit_note() -> String:
	return "Se pierde lo que lleves en esta partida."


## Qué se conserva al salir a medias (por defecto, nada).
func abandon() -> void:
	pass


func resume() -> void:
	Kit.close_modals(ui)
	paused = false


## Vuelve a la fábrica, al puerto o a MINIJUEGOS según de dónde se entró.
func go_back() -> void:
	if from_factory:
		app.show_factory(uid)
	elif from_port:
		app.show_port(uid)
	elif from_plant:
		app.show_recycle(uid)
	elif from_cafe:
		app.show_cafe(uid)
	elif from_rail:
		app.show_rail(uid)
	elif from_town:
		app.show_map()
		var ms := app.screen as MapScreen
		ms.cam_target = ms.rect_center(company.brect(company.factory_by_uid(uid)))
		ms._update_camera()
	else:
		app.show_lab()


func title() -> String:
	return section().to_upper()


func setup_world() -> void:
	pass


func setup_ui() -> void:
	pass


func process_game(_delta: float) -> void:
	pass


## Devuelve {"stars": int, "lines": Array[String]}.
func results() -> Dictionary:
	return {"stars": 1, "lines": []}


func set_progress(v: float) -> void:
	_bar.value = v


func info(text_value: String, y: float = -1.0) -> void:
	if _info == null:
		_info_panel = Kit.panel(Color(1, 1, 1, 0.94), 20, 5, 10)
		_info = Kit.text("", 23, Kit.NAVY)
		_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_info.custom_minimum_size = Vector2(620, 0)
		_info_panel.add_child(_info)
		Kit.place(ui, _info_panel, Vector2(30, y if y >= 0.0 else screen_h() - 250))
	_info.text = text_value


func _process(delta: float) -> void:
	if finished or paused:
		return
	time_left = maxf(0.0, time_left - delta)
	var t: int = int(ceil(time_left))
	_timer_l.text = "%d:%02d" % [t / 60, t % 60]
	_timer_l.label_settings.font_color = Kit.RED if t <= 15 else Kit.NAVY
	process_game(delta)
	if time_left <= 0.0 and not finished:
		end_game("¡Se acabó el tiempo!")


func end_game(reason: String) -> void:
	if finished:
		return
	finished = true
	Sfx.loop(false)
	Sfx.play("stars")
	if self is LoadingScreen:
		Sfx.play("truck")
	var r: Dictionary = results()
	var best: bool = Records.add(company, record_key(), int(r["stars"]), time_left)
	if daily:
		Records.finish_daily(company, int(r["stars"]))
	await get_tree().create_timer(0.7).timeout
	var col := Kit.modal(ui, reason, 660.0, false)
	var stars := StarRow.new(56.0)
	stars.filled = int(r["stars"])
	col.add_child(stars)
	if best:
		var bl := Kit.text("¡NUEVO RÉCORD! %d puntos" % Records.score(int(r["stars"]), time_left), 26, Color("d6336c"))
		bl.name = "Record"
		col.add_child(bl)
	if daily:
		col.add_child(Kit.text("¡Reto del día superado!" if int(r["stars"]) >= 3 else "Reto del día: hacen falta 3 estrellas", 22, Color("8b3fd1")))
	for line: String in r["lines"]:
		var l := Kit.text(line, 24, Kit.NAVY)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(600, 0)
		col.add_child(l)
	if not from_factory and not from_port and not from_plant and not from_rail and not from_cafe and not from_town:
		col.add_child(Kit.text("Modo práctica: no cambia tu economía", 18, Color("5a648c")))
	var row := Kit.hbox(14)
	var back := Kit.button("A LA FÁBRICA" if from_factory else ("AL PUERTO" if from_port else ({"panaderia": "A LA PANADERÍA", "foodtruck": "AL FOOD TRUCK", "supermercado": "AL SÚPER", "ropa": "A LA TIENDA"}.get(str(company.factory_by_uid(uid)["kind"]), "A LA CAFETERÍA") if from_cafe else "A LA PLANTA" if from_plant else ("A LA TERMINAL" if from_rail else ("AL BARRIO" if from_town else "MINIJUEGOS")))), Kit.BLUE, 24, 250, 76)
	back.name = "Back"
	back.pressed.connect(go_back)
	row.add_child(back)
	var again := Kit.button("OTRA VEZ", Kit.ORANGE, 24, 220, 76)
	again.name = "Again"
	again.disabled = not can_retry()
	again.pressed.connect(func() -> void: app.show_minigame(get_script(), uid if from_factory or from_port or from_plant or from_rail or from_cafe or from_town else -1, make_kind))
	row.add_child(again)
	col.add_child(row)


## Nombre del minijuego en la tabla de récords.
func record_key() -> String:
	var k: String = str((get_script() as Script).resource_path).get_file().trim_suffix("_screen.gd")
	if self is SpecialScreen or self is BouquetScreen:
		return "%s_%s_%d" % [k, type_id, make_kind]
	return "%s_%s" % [k, type_id] if k in ["reception", "packing", "loading", "craft", "finish"] else k


func can_retry() -> bool:
	return true


# ---------------------------------------------------------------- utilidades
func plane_point(p: Vector2, y: float) -> Vector3:
	var o: Vector3 = cam.project_ray_origin(p)
	var d: Vector3 = cam.project_ray_normal(p)
	if absf(d.y) < 0.0001:
		return o
	return o + d * ((y - o.y) / d.y)


var _streak: int = 0


## Sonido propio de cada minijuego al acertar.
func themed_sfx() -> String:
	if self is ReceptionScreen:
		return "box"
	if self is PackingScreen:
		return "tape"
	if self is LoadingScreen:
		return "box"
	if self is FillingScreen:
		return "bubble"
	if self is CraftScreen:
		return "plop"
	if self is CraneScreen:
		return "ratchet"
	if self is RecycleSortScreen:
		return "box"
	return ""


func float_text(t: String, good: bool, at: Vector2 = Vector2(360, 520)) -> void:
	var perfect: bool = good and (t.contains("erfect") or t.contains("¡Justo"))
	Sfx.play(("perfect" if perfect else "good") if good else "bad")
	if good and themed_sfx() != "":
		Sfx.play(themed_sfx())
	Sfx.vibrate(25 if good else 70)
	_streak = _streak + 1 if good else 0
	if not good:
		shake(0.09)
	if _streak >= 3 and _streak % 3 == 0:
		confetti(at)
		shake(0.05)
		Sfx.play("combo%d" % clampi(_streak / 3, 1, 3))
	if perfect:
		company.stat("perfects")
		company.stat("perfect_run")
		if company.stat_value("perfect_run") == 3:
			company.stat("perfect_streak3")
	elif company != null:
		company.stats["perfect_run"] = 0
	var l := Kit.text(t, 44, Color("7dff8a") if good else Color("ff6b6b"), 12, Color("1d2b5e"))
	ui.add_child(l)
	l.reset_size()
	var s: Vector2 = l.get_combined_minimum_size()
	l.position = Vector2(clampf(at.x - s.x / 2.0, 10, 710 - s.x), at.y - s.y / 2.0)
	l.pivot_offset = s / 2.0
	l.scale = Vector2.ONE * 0.4
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(l, "position:y", l.position.y - 50, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.25)
	tw.tween_callback(l.queue_free)


## Pequeña sacudida de cámara.
func shake(amount: float) -> void:
	if cam == null:
		return
	var tw := cam.create_tween()
	for i: int in 4:
		var k: float = amount * (1.0 - i / 4.0)
		tw.tween_property(cam, "h_offset", k if i % 2 == 0 else -k, 0.035)
	tw.tween_property(cam, "h_offset", 0.0, 0.035)


## La pieza se aplasta y rebota al encajar.
func bounce(n: Node3D) -> void:
	var s: Vector3 = n.scale
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3(s.x * 1.18, s.y * 0.72, s.z * 1.18), 0.07)
	tw.tween_property(n, "scale", s, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Confeti en las rachas de 3 aciertos.
func confetti(at: Vector2) -> void:
	for col: Color in [Color("ffd21f"), Color("ff5f8f"), Color("4aa8ff"), Color("3cdc6a")]:
		var p := CPUParticles2D.new()
		p.amount = 9
		p.lifetime = 1.0
		p.one_shot = true
		p.explosiveness = 0.95
		p.direction = Vector2(0, -1)
		p.spread = 65.0
		p.initial_velocity_min = 260.0
		p.initial_velocity_max = 520.0
		p.gravity = Vector2(0, 900)
		p.angular_velocity_min = -400.0
		p.angular_velocity_max = 400.0
		p.scale_amount_min = 7.0
		p.scale_amount_max = 13.0
		p.color = col
		p.position = at
		ui.add_child(p)
		p.emitting = true
		get_tree().create_timer(1.4).timeout.connect(p.queue_free)


## Muebles en primer plano: [modelo, sitio, giro].
var front_props: Array = []

## Fondo de cada fábrica: [suelo, juntas, pared, zócalo, balda].
const BACKDROPS: Dictionary = {
	"alimentacion": ["7f9bad", "6b8799", "b4ccd6", "3f7a91", "6f7d94"],
	"golosinas": ["c98f63", "a8714a", "f3c6d8", "b86a92", "a8713c"],
	"jugueteria": ["d9a866", "b98544", "ffe2a6", "5a86c9", "a8713c"],
	"floristeria": ["b9b08a", "a39a74", "cfe8d6", "5f9a72", "a8713c"],
	"limpieza": ["8fbfc4", "7aabb0", "cdeeea", "3f9c94", "6f8d94"],
	"papeleria": ["c9a878", "b08d5e", "fbeec2", "b98a2e", "a8713c"],
	"textil": ["c99aa8", "b3828f", "fbe0ea", "b0527e", "a8713c"],
	"quimica": ["9a92b8", "867ea5", "e3dbf6", "6a4fae", "7f78a0"],
	"metalurgia": ["7f8798", "6d7587", "c6ccd8", "4b5468", "6b7690"],
	"electronica": ["93b8a2", "7fa48e", "d9f0df", "2f8f58", "6f9480"],
	"tecnologia": ["8fa3c8", "7c90b5", "d9e6fb", "2f5fb0", "7488b0"],
}


## Suelo y pared con baldas de la fábrica. Con `wall_z` >= 0 solo pone el suelo.
func backdrop(wall_z: float = -5.6) -> void:
	var c: Array = BACKDROPS.get(type_id, ["9aa8c4", "8291b0", "d8dfec", "6f7f9f", "8a98ad"])
	Build.slab(self, Vector3(34, 0.1, 30), Vector3(0, -0.1, 0), Color(str(c[0])))
	for x: int in range(-13, 14):
		Kit.box3(self, Vector3(0.05, 0.012, 30), Vector3(x * 1.25, 0.002, 0), Color(str(c[1])))
	if type_id == "alimentacion":
		for z: int in range(-6, 12):
			Kit.box3(self, Vector3(34, 0.012, 0.05), Vector3(0, 0.002, z * 1.25), Color(str(c[1])))
	if wall_z >= 0.0:
		return
	# Primer plano: pasillo marcado y género a los lados, para que no quede suelo vacío
	for z: float in [2.55, 2.85]:
		Kit.box3(self, Vector3(34, 0.012, 0.12), Vector3(0, 0.006, z), Color("ffc928"))
	for e: Array in front_props:
		Kit.m3(str(e[0]), self, e[1], 1.0, float(e[2]))
	Build.slab(self, Vector3(34, 6.0, 0.3), Vector3(0, 0, wall_z), Color(str(c[2])))
	Build.slab(self, Vector3(34, 1.5, 0.36), Vector3(0, 0, wall_z), Color(str(c[3])))
	for i: int in 3:
		var x: float = (i - 1) * 3.7
		Build.slab(self, Vector3(3.1, 0.14, 0.9), Vector3(x, 2.5, wall_z + 0.55), Color(str(c[4])))
		for j: int in 4:
			var pm: String = str(Catalog.product((i * 3 + j) % Catalog.products(type_id).size(), type_id)["model"])
			Kit.m3(pm, self, Vector3(x - 1.1 + j * 0.73, 2.64, wall_z + 0.6), 0.6 if pm.begins_with("toy_car") else 1.25, 0.3 * j)



func burst(at: Vector3, color: Color, amount: int = 12) -> void:
	var p := CPUParticles3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.06
	mesh.height = 0.12
	mesh.radial_segments = 6
	mesh.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = m
	p.mesh = mesh
	p.amount = amount
	p.lifetime = 0.5
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 3.5
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(0.9).timeout.connect(p.queue_free)


func product(kind: int) -> Dictionary:
	return Catalog.product(kinds[kind], type_id)


## Productos que se pueden usar: los que ya fabrica la fábrica o, en práctica, los cuatro básicos.
func open_kinds() -> Array[int]:
	return Perks.kinds(f if from_factory else {"type": type_id, "level": 1})


## Rellena los 4 huecos con `first` y otros productos abiertos al azar.
func pick_slots(first: Array[int] = []) -> void:
	var rest: Array[int] = open_kinds().filter(func(k: int) -> bool: return not first.has(k))
	if rest.size() + first.size() > 4:
		rest.shuffle()
	kinds = first.duplicate()
	kinds.append_array(rest.slice(0, 4 - first.size()))
	kinds.sort()


func model(kind: int) -> String:
	return str(product(kind)["model"])


func liquid(kind: int) -> Color:
	var p: Dictionary = product(kind)
	return Color(str(p.get("liquid", p["color"])))


## Medidor vertical: el nivel, la franja verde y la marca comparten el mismo carril redondeado.
func draw_meter(c: Control, value: float, lo: float, hi: float, mark: float, col: Color) -> void:
	c.draw_style_box(Kit.sb(Color("1b2a55"), 24, Color("0f1b3d"), 3, 0, 0), Rect2(Vector2.ZERO, c.size))
	var r := Rect2(9, 9, c.size.x - 18, c.size.y - 18)
	c.draw_style_box(Kit.sb(Color("31447a"), 16, Color.TRANSPARENT, 0, 0, 0), r)
	var fh: float = clampf(value, 0.0, 1.0) * r.size.y
	if fh >= 2.0:
		c.draw_style_box(Kit.sb(col, int(minf(16.0, fh / 2.0)), Color.TRANSPARENT, 0, 0, 0), Rect2(r.position.x, r.end.y - fh, r.size.x, fh))
	var y1: float = r.end.y - clampf(hi, 0.0, 1.0) * r.size.y
	var y2: float = r.end.y - clampf(lo, 0.0, 1.0) * r.size.y
	c.draw_rect(Rect2(r.position.x, y1, r.size.x, y2 - y1), Color(0.25, 1.0, 0.4, 0.5))
	c.draw_rect(Rect2(r.position.x, y1, r.size.x, y2 - y1), Color("b8ffc4"), false, 2.0)
	if mark >= 0.0:
		c.draw_rect(Rect2(r.position.x, r.end.y - mark * r.size.y - 2.0, r.size.x, 4), Color.WHITE)


func stars_text(n: int) -> String:
	return "★".repeat(n) + "☆".repeat(3 - n)
