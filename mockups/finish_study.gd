extends TestBase
## Estudio (24-12-2026) del puesto ACABADO: imágenes de cómo se vería. No está en el juego.
## godot --rendering-driver opengl3 --resolution 720x1280 res://mockups/finish_study.tscn


class Finish extends MinigameScreen:
	const TITLES: Dictionary = {"golosinas": "Azucarado: cubre los ositos", "jugueteria": "Pintura: cubre el coche", "alimentacion": "Etiquetado: alisa las burbujas"}
	const HELP: Dictionary = {
		"golosinas": "Pasa el dedo por encima para echar azúcar. No dejes huecos ni te pases en un sitio.",
		"jugueteria": "Arrastra el aerosol sin salirte. Si te paras, la pintura chorrea.",
		"alimentacion": "Desliza el dedo del centro hacia fuera para sacar el aire de la etiqueta.",
	}
	const TOOLS: Dictionary = {"golosinas": [["AZÚCAR", "f2f5fb"], ["ÁCIDO", "a6e34b"], ["CHOCOLATE", "7a4424"]], "jugueteria": [["AZUL", "3f8cf0"], ["ROJO", "e8494f"], ["AMARILLO", "ffc928"]], "alimentacion": []}
	const DONE: Dictionary = {"golosinas": 0.62, "jugueteria": 0.71, "alimentacion": 0.54}
	var rng := RandomNumberGenerator.new()

	func section() -> String:
		return "Acabado"

	func objective() -> String:
		return TITLES[type_id]

	func setup_world() -> void:
		time_left = 48.0
		rng.seed = 5
		Kit.world(self, Color("9fb4d6"), Color("d4dcf0"))
		backdrop()
		for x: float in [-4.5, -1.5, 1.5, 4.5]:
			Kit.m3("conveyor", self, Vector3(x, 0, -3.4))
		for i: int in 3:
			Kit.m3(model([1, 3, 0][["golosinas", "jugueteria", "alimentacion"].find(type_id)]), self, Vector3(-2.4 + i * 2.0, 0.78, -3.4), 1.2)
		Kit.box3(self, Vector3(5.6, 0.85, 5.6), Vector3(0, 0.42, 0.9), Color("8a94a8"))
		Kit.box3(self, Vector3(5.7, 0.1, 5.7), Vector3(0, 0.89, 0.9), Color("4b5672"))
		Kit.m3("worker_work", self, Vector3(-3.3, 0, -2.2), 1.2, 0.5)
		var at := Vector3(0, 0.96, 1.0)
		match type_id:
			"golosinas":
				_piece(Molds.scaled(Molds.shape("golosinas", 1), 5.0), at, 0.42, Color("22a045"), Color("d8cfe6"), true)
			"jugueteria":
				_piece(Transform2D(PI / 2.0, Vector2(6.2, 6.2), 0.0, Vector2.ZERO) * Molds.shape("jugueteria", 3), at, 0.55, Color("a3adc0"), Color("2f74d8"), false)
				Kit.box3(self, Vector3(1.35, 0.1, 0.7), at + Vector3(0, 0.56, -0.55), Color("4d6f9c"))
				Kit.box3(self, Vector3(1.35, 0.1, 0.5), at + Vector3(0, 0.56, 1.0), Color("4d6f9c"))
			_:
				var bottle: PackedVector2Array = Molds._join([Molds._box(Vector2(0, 0.35), Vector2(2.5, 3.3), 0.4), Molds._box(Vector2(0, -1.75), Vector2(1.0, 1.5), 0.2)])
				Molds.prism(self, bottle, 0.5, at, Color("ff9f1c"))
				Kit.box3(self, Vector3(1.1, 0.55, 0.45), at + Vector3(0, 0.28, -2.4), Color("e8494f"))
				Molds.prism(self, Molds._box(Vector2(0, 0.45), Vector2(2.3, 2.1), 0.12), 0.05, at + Vector3(0, 0.5, 0), Color("e6dcc6"))
				Molds.prism(self, Molds._oval(Vector2(0, 0.45), Vector2(0.62, 0.62), 28), 0.03, at + Vector3(0, 0.56, 0), Color("ff9f1c"))
				Molds.prism(self, Molds._oval(Vector2(0, 0.45), Vector2(0.42, 0.42), 28), 0.03, at + Vector3(0, 0.58, 0), Color("ffd27a"))
				for b: Array in [[-0.75, -0.2, 0.2], [-0.5, 0.95, 0.26], [0.05, 1.15, 0.16], [-0.9, 0.5, 0.15], [0.35, -0.3, 0.14]]:
					var mi := MeshInstance3D.new()
					var sm := SphereMesh.new()
					sm.radius = float(b[2])
					sm.height = float(b[2]) * 1.1
					var m := StandardMaterial3D.new()
					m.albedo_color = Color("8fb7dd")
					m.roughness = 0.15
					sm.material = m
					mi.mesh = sm
					mi.position = at + Vector3(float(b[0]), 0.54, float(b[1]))
					add_child(mi)
		cam = Kit.camera(self, Vector3(0, 9.4, 6.6), Vector3(0, 0.6, 0.9), 40.0)

	## Pieza grande con la parte ya cubierta en otro color.
	func _piece(pts: PackedVector2Array, at: Vector3, h: float, base: Color, cover: Color, grains: bool) -> void:
		Molds.prism(self, pts, h, at, base)
		var stroke: PackedVector2Array = Geometry2D.offset_polyline(PackedVector2Array([Vector2(-1.3, -1.9), Vector2(1.3, -1.6), Vector2(-1.3, -0.9), Vector2(1.3, -0.4), Vector2(-1.2, 0.2), Vector2(0.55, 0.75)]), 0.42, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND)[0]
		for part: PackedVector2Array in Geometry2D.intersect_polygons(pts, stroke):
			Molds.prism(self, part, 0.03, at + Vector3(0, h, 0), cover)
			if grains:
				for i: int in 420:
					var p := Vector2(rng.randf_range(-1.3, 1.3), rng.randf_range(-2.2, 2.0))
					if Geometry2D.is_point_in_polygon(p, part):
						Kit.box3(self, Vector3(0.05, 0.05, 0.05), at + Vector3(p.x, h + 0.05, p.y), [Color.WHITE, Color("dff3ff"), Color("ffe3f1")][i % 3])

	func setup_ui() -> void:
		var pn := Kit.panel(Color(1, 1, 1, 0.94), 16, 4, 8)
		var l := Kit.text("Cubierto: %d %%" % int(DONE[type_id] * 100.0) if type_id != "alimentacion" else "Burbujas: quedan 5", 24, Kit.NAVY)
		l.custom_minimum_size = Vector2(250, 0)
		pn.add_child(l)
		Kit.place(ui, pn, Vector2(16, 226))
		var g := Control.new()
		g.draw.connect(func() -> void: draw_meter(g, DONE[type_id], 0.88, 0.99, 0.95, Color("4aa8ff")))
		if type_id != "alimentacion":
			Kit.place(ui, g, Vector2(640, 300), Vector2(60, 420))
		info(HELP[type_id], screen_h() - 280)
		var finger := Control.new()
		finger.draw.connect(func() -> void:
			finger.draw_circle(Vector2.ZERO, 58.0, Color(1, 1, 1, 0.3))
			finger.draw_arc(Vector2.ZERO, 58.0, 0, TAU, 40, Color("ffd21f"), 7.0, true)
			var d := Vector2(1, 0.25).normalized()
			for i: int in 3:
				var c: Vector2 = d * (84.0 + i * 24.0)
				finger.draw_polyline(PackedVector2Array([c - d * 12.0 + d.orthogonal() * 16.0, c, c - d * 12.0 - d.orthogonal() * 16.0]), Color("ffd21f"), 8.0, true))
		ui.add_child(finger)
		finger.position = sp(Vector3(0.55 if type_id != "alimentacion" else 0.95, 1.5, 1.9))
		var row := Kit.hbox(12)
		for t: Array in TOOLS[type_id]:
			var col := Color(str(t[1]))
			var b := Kit.button(str(t[0]), col, 22, 220, 96)
			if col.get_luminance() > 0.55:
				b.add_theme_color_override("font_color", Kit.NAVY)
				b.add_theme_constant_override("outline_size", 0)
			row.add_child(b)
		Kit.place(ui, row, Vector2(18, screen_h() - 160))
		set_progress(0.25)

	func results() -> Dictionary:
		return {"stars": 1, "lines": []}


func _ready() -> void:
	shots_dir = "res://test_output/mockups"
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.reset()
	app = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(app)
	await wait(0.5)
	var c: Company = Game.company
	c.coins = 48250
	c.unlock_all = true
	c.level = 12
	c.tutorial = 99
	for t: String in ["golosinas", "jugueteria", "alimentacion"]:
		app.lab_type = t
		app.show_minigame(Finish, -1)
		await wait(0.8)
		await shot("acabado_" + t)
	var b: Dictionary = c.place("golosinas", c.plot_rect(c.free_plots_for("golosinas")[0]).position, 0, "", "expres")
	var f: Dictionary = b["factory"]
	f["level"] = 3
	f["stock"] = 60
	f["products"] = [9, 14, 6, 5, 3, 0, 0, 0]
	app.show_factory(int(b["uid"]))
	await wait(0.8)
	var fs: FactoryScreen = app.screen
	# Puesto nuevo entre producción y empaquetado, sobre la cinta
	Kit.box3(fs.root, Vector3(3.0, 0.03, 4.0), Vector3(0.1, 0.03, 1.6), Color("d45fa0"))
	Kit.m3("station_red", fs.root, Vector3(0.1, 0, 1.6), 1.0, 0.0)
	var card: Control = fs._chips["empaquetado"]["node"]
	var copy: Control = card.duplicate()
	fs.cards.add_child(copy)
	copy.draw.connect(func() -> void:
		var o := Vector2(FactoryScreen.CHIP.x / 2.0, 58)
		copy.draw_circle(o + Vector2(0, 4), 52.0, Color(0.05, 0.1, 0.3, 0.35))
		copy.draw_circle(o, 50.0, Color.WHITE)
		copy.draw_arc(o, 44.5, 0, TAU, 48, Color("dfe5f2"), 9.0, true)
		copy.draw_arc(o, 44.5, -PI / 2.0, 1.6, 48, Kit.ORANGE, 9.0, true))
	for l: Node in copy.find_children("*", "Label", true, false):
		if (l as Label).text == "EMPAQUETADO":
			(l as Label).text = "ACABADO"
		elif (l as Label).text == "CONTRATAR":
			(l as Label).text = "ENTRAR"
	copy.position = fs._w(Vector3(0.3, 1.2, -1.2)) - Vector2(70, 70)
	for r: Node in copy.find_children("*", "TextureRect", true, false):
		if (r as Control).size.x > 50.0:
			(r as TextureRect).texture = Kit.icon_texture("m_gummy")
	await shot("acabado_fabrica")
	get_tree().quit()
