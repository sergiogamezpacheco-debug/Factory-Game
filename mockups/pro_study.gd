extends Node
## Imágenes de las propuestas D1, D2, D3, D4, K7, L4 y L6 (25-12-2026). No forma parte del juego.
## Uso: xvfb-run godot --rendering-driver opengl3 --resolution 720x1280 res://mockups/pro_study.tscn -- [filtro]

const OUT: String = "res://test_output/pro/"
var app: App
var c: Company
var uids: Dictionary = {}
var only: String = ""


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func snap(n: String) -> void:
	await wait(0.5)
	for t: Node in app.screen.ui.get_children():
		if t.name.begins_with("Toast"):
			(t as CanvasItem).visible = false
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT) + n + ".png")
	print("FOTO ", n)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for a: String in OS.get_cmdline_user_args():
		only = a
	Game.reset()
	c = Game.company
	c.coins = 24380
	c.gems = 46
	c.unlock_all = true
	c.level = 14
	c.tutorial = 99
	app = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(app)
	await wait(0.4)
	for t: String in ["alimentacion", "golosinas", "jugueteria", "cafeteria", "puerto", "tren", "reciclaje"]:
		var fp: Array = c.free_plots_for(t)
		if fp.is_empty():
			continue
		var b: Dictionary = c.place(t, c.plot_rect(fp[0]).position, 0, "", "expres")
		if b.is_empty():
			continue
		uids[t] = int(b["uid"])
		if b.has("factory"):
			b["factory"]["level"] = {"alimentacion": 6, "golosinas": 4, "jugueteria": 3}[t]
	var tp: Dictionary = c.place("tren", c.plot_rect(c.plot("TREN")).position, 0)
	if not tp.is_empty():
		uids["tren"] = int(tp["uid"])
	c.coins = 24380
	c.gems = 46
	for f: Callable in [d1, d2, d3, d4, k7, l4, l6]:
		if only == "" or f.get_method() == only:
			await f.call()
	get_tree().quit()


func clean() -> Control:
	var u: Control = app.screen.ui
	Kit.close_modals(u)
	return u


func map_at(uid: int, zoom: float, off: Vector3 = Vector3.ZERO) -> MapScreen:
	app.show_map()
	await wait(0.6)
	var m: MapScreen = app.screen
	m.cam_target = m.rect_center(c.brect(c.factory_by_uid(uid))) + off
	m.zoom = zoom
	m._update_camera()
	return m


func ribbon(u: Control, t: String, y: float, col: Color, w: float = 520.0, size: int = 38) -> void:
	var p := Kit.panel(col, 24, 8, 10, Color.WHITE, 4)
	p.add_child(Kit.text(t, size, Kit.WHITE, 10, col.darkened(0.5)))
	Kit.place(u, p, Vector2(360.0 - w / 2.0, y), Vector2(w, 0))


func rich(t: String, size: int, col: Color, w: float, left: bool = true) -> Label:
	var l := Kit.text(t, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(w, 0)
	if left:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


func full(u: Control, a: Color, b: Color) -> void:
	var bg := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([a, b])
	g.fill_to = Vector2(0, 1)
	bg.texture = g
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	u.add_child(bg)
	u.move_child(bg, 0)


func blank() -> Control:
	app._open(Screen.new())
	await wait(0.3)
	if app.screen.ui.get_node_or_null("Toasts") != null:
		app.screen.ui.get_node("Toasts").queue_free()
	return app.screen.ui


## Retrato grande de un personaje.
func bust(m: String, px: float, zoom: float = 1.0) -> TextureRect:
	return Kit.thumb_live(m, px, 0.25, 8.0, zoom)


# ---------------------------------------------------------------- D1
const CAST: Array = [["c_carmen", "CARMEN", "Encargada", "2f74d8", "Te da las misiones y presenta lo nuevo"], ["c_paco", "PACO", "Mecánico", "ff9f1c", "Averías, mejoras y robots"], ["c_noa", "NOA", "Repartidora", "ef3b4a", "Pedidos, camiones y urgencias"],
	["c_julio", "DON JULIO", "Tendero", "3cbf4f", "Cliente fiel de Alimentación"], ["c_lola", "LOLA", "Florista", "e0559f", "Bodas, San Valentín y ramos"], ["c_nico", "NICO", "Tienda online", "22b0a0", "Encargos raros de juguetes"]]


func d1() -> void:
	var m: MapScreen = await map_at(uids["alimentacion"], 24.0, Vector3(3, 0, 6))
	var u: Control = m.ui
	var sh := ColorRect.new()
	sh.color = Color(0.06, 0.09, 0.2, 0.45)
	sh.set_anchors_preset(Control.PRESET_FULL_RECT)
	u.add_child(sh)
	var b := bust("c_carmen", 460, 1.05)
	Kit.place(u, b, Vector2(-70, 500), Vector2(460, 460))
	var p := Kit.panel(Kit.CREAM, 30, 8, 20, Kit.ORANGE, 4)
	var v := Kit.vbox(14)
	v.add_child(rich("¡El supermercado se ha quedado sin zumo! Si mandamos 3 pedidos antes de las ocho, se hacen clientes fijos.", 27, Kit.NAVY, 620))
	var r := Kit.hbox(12)
	r.add_child(Kit.thumb("drink_zumo", 64))
	r.add_child(Kit.text("0 / 3", 28, Color("c25b00")))
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(60, 1)
	r.add_child(sp)
	r.add_child(Kit.icon("coin", 44))
	r.add_child(Kit.text("+400", 30, Color("d97a00")))
	r.add_child(Kit.icon("gem", 40))
	r.add_child(Kit.text("+2", 30, Color("8b3fd1")))
	v.add_child(r)
	var br := Kit.hbox(14)
	br.add_child(Kit.button("AHORA NO", Color("8d98b8"), 22, 200, 76))
	br.add_child(Kit.button("¡VAMOS!", Kit.GREEN, 30, 380, 76))
	v.add_child(br)
	p.add_child(v)
	Kit.place(u, p, Vector2(24, 890), Vector2(672, 0))
	var tag := Kit.panel(Kit.BLUE, 18, 5, 8, Color.WHITE, 4)
	tag.add_child(Kit.text("CARMEN · Encargada", 25, Kit.WHITE, 7))
	Kit.place(u, tag, Vector2(300, 846))
	await snap("D1_a_mision")
	# Reparto
	u = await blank()
	full(u, Color("4f8fe6"), Color("bfe0ff"))
	ribbon(u, "LA GENTE DEL POLÍGONO", 40, Kit.BLUE, 640)
	for i: int in CAST.size():
		var e: Array = CAST[i]
		var col := Color(str(e[3]))
		var card := Kit.panel(Kit.CREAM, 26, 7, 10, col, 5)
		var cv := Kit.vbox(4)
		var hold := Kit.panel(col.lightened(0.55), 20, 0, 0)
		hold.custom_minimum_size = Vector2(300, 208)
		var cc := CenterContainer.new()
		cc.add_child(bust(str(e[0]), 206, 1.1))
		hold.add_child(cc)
		cv.add_child(hold)
		cv.add_child(Kit.text(str(e[1]), 27, col.darkened(0.25)))
		cv.add_child(Kit.text(str(e[2]), 20, Color("5a648c")))
		cv.add_child(rich(str(e[4]), 18, Kit.NAVY, 300, false))
		card.add_child(cv)
		Kit.place(u, card, Vector2(26 + (i % 2) * 340, 140 + (i / 2) * 372), Vector2(326, 360))
	await snap("D1_b_personajes")
	# Cliente en la fábrica: reacción según el servicio
	u = await blank()
	full(u, Color("ffe2ee"), Color("ffb9d3"))
	ribbon(u, "CLIENTES FIELES", 40, Color("c22a63"), 560)
	var rows: Array = [["c_lola", "Lola", 3, "¡Qué puntuales! La boda del sábado es vuestra.", "Paga +15 % · pide bodas", "3cbf4f"], ["c_julio", "Don Julio", 2, "Todo perfecto. Subo el pedido a 12 cajas.", "Paga +10 %", "3cbf4f"], ["c_nico", "Nico", 1, "Bien, pero la última caja llegó floja.", "Paga +5 %", "ff9f1c"]]
	for i: int in rows.size():
		var e: Array = rows[i]
		var card := Kit.panel(Kit.WHITE, 26, 7, 12, Color(str(e[5])), 4)
		var h := Kit.hbox(14)
		h.add_child(bust(str(e[0]) + ("_cheer" if i == 0 else ""), 230, 1.05))
		var v2 := Kit.vbox(8)
		var hh := Kit.hbox(6)
		hh.add_child(Kit.text(str(e[1]), 30, Kit.NAVY))
		for s: int in 3:
			hh.add_child(Kit.text("★", 34, Color("ffb400") if s < int(e[2]) else Color("d5dae6")))
		v2.add_child(hh)
		var bub := Kit.panel(Color("eef3fb"), 18, 0, 12)
		bub.add_child(rich("«%s»" % e[3], 22, Kit.NAVY, 370))
		v2.add_child(bub)
		v2.add_child(rich(str(e[4]), 21, Color("2a8a3a"), 380))
		h.add_child(v2)
		card.add_child(h)
		Kit.place(u, card, Vector2(20, 150 + i * 340), Vector2(680, 316))
	await snap("D1_c_clientes")


# ---------------------------------------------------------------- D2
func chip(u: Control, at: Vector2, ic: Control, col: Color, v: float, num: String, t: String, sub: String, alert: bool = false) -> void:
	var r := Control.new()
	r.size = Vector2(112, 112)
	r.draw.connect(func() -> void:
		var m := Vector2(56, 56)
		r.draw_circle(m + Vector2(0, 5), 56, Color(0, 0, 0, 0.25))
		r.draw_circle(m, 56, Color.WHITE)
		r.draw_arc(m, 49, 0, TAU, 48, Color("d8deea"), 10, true)
		r.draw_arc(m, 49, -PI / 2.0, -PI / 2.0 + TAU * v, 48, col, 10, true)
		r.draw_circle(m, 41, col.lightened(0.72)))
	Kit.place(u, r, at - Vector2(56, 56))
	Kit.place(u, ic, at - ic.custom_minimum_size / 2.0, ic.custom_minimum_size)
	if num != "":
		var n := Kit.panel(Kit.RED if alert else Kit.NAVY, 18, 0, 5, Color.WHITE, 3)
		n.add_child(Kit.text(num, 20, Kit.WHITE))
		Kit.place(u, n, at + Vector2(26, -62))
	var l := Kit.panel(Color(1, 1, 1, 0.96), 16, 4, 6)
	var lv := Kit.vbox(0)
	lv.add_child(Kit.text(t, 21, Kit.NAVY))
	lv.add_child(Kit.text(sub, 18, col.darkened(0.3)))
	l.add_child(lv)
	u.add_child(l)
	l.reset_size()
	l.position = at + Vector2(-l.get_combined_minimum_size().x / 2.0, 62)


func hide_old(u: Control, s: Screen) -> void:
	for ch: Node in u.get_children():
		if ch is Control and (ch as Control).position.y > 110.0 and (ch as Control).position.y < 1150.0:
			(ch as Control).visible = false
	if s.get("cards") != null:
		(s.get("cards") as Control).visible = false


func footer(u: Control, model: String, t: String, sub: String, v: float, col: Color, btn: String) -> void:
	var p := Kit.panel(Color(1, 1, 1, 0.97), 24, 6, 12)
	var h := Kit.hbox(14)
	h.add_child(Kit.thumb(model, 92))
	var vb := Kit.vbox(6)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var a := Kit.text(t, 24, Kit.NAVY)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(a)
	var bar := Bar.new(330, 26, col)
	bar.value = v
	vb.add_child(bar)
	var b := Kit.text(sub, 19, Color("5a648c"))
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(b)
	h.add_child(vb)
	h.add_child(Kit.button(btn, Kit.ORANGE, 24, 180, 84))
	p.add_child(h)
	Kit.place(u, p, Vector2(18, 1010), Vector2(684, 0))


func head(u: Control, t: String, sub: String, col: Color) -> void:
	var p := Kit.panel(Kit.CREAM, 24, 6, 10, col, 4)
	var h := Kit.hbox(12)
	var v := Kit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var a := Kit.text(t, 28, Kit.NAVY)
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(a)
	var b := Kit.text(sub, 19, Color("5a648c"))
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(b)
	h.add_child(v)
	h.add_child(Kit.button("i", Kit.BLUE, 28, 62, 62))
	h.add_child(Kit.button("MEJORAR", Kit.GREEN, 22, 170, 62))
	p.add_child(h)
	Kit.place(u, p, Vector2(18, 122), Vector2(684, 0))


func d2() -> void:
	app.show_port(int(uids["puerto"]))
	await wait(1.0)
	var bd: Dictionary = c.factory_by_uid(int(uids["puerto"]))
	bd["port"]["boat"] = "pequeno"
	bd["port"]["state"] = "amarrado"
	app.screen.refresh()
	await snap("D2_a_puerto_hoy")
	hide_old(app.screen.ui, app.screen)
	head(app.screen.ui, "Puerto · Nivel 2", "Barco pequeño amarrado · zarpa en 1:40", Color("1d6fb8"))
	chip(app.screen.ui, Vector2(170, 560), Kit.thumb("sailboat", 64), Color("1d6fb8"), 1.0, "", "ATRAQUE", "Hecho ✔")
	chip(app.screen.ui, Vector2(420, 480), Kit.thumb("container_red", 70), Kit.ORANGE, 0.45, "6", "GRÚA", "¡Te espera!", true)
	chip(app.screen.ui, Vector2(570, 720), Kit.thumb("container_yellow", 66), Kit.GREEN, 0.7, "3", "EXPORTAR", "3 listos")
	footer(app.screen.ui, "boat_small", "Barco pequeño", "11 de 20 contenedores", 0.55, Color("1d6fb8"), "ENTRAR")
	await snap("D2_b_puerto_nuevo")
	if uids.has("tren"):
		var tb: Dictionary = c.factory_by_uid(int(uids["tren"]))
		tb["rail"]["level"] = 3
		tb["rail"]["build_until"] = 0.0
		app.show_rail(int(uids["tren"]))
		await wait(1.0)
		await snap("D2_c_terminal_hoy")
		hide_old(app.screen.ui, app.screen)
		head(app.screen.ui, "Terminal intermodal · Nivel 3", "Próximo tren en 2:15", Color("8a5a2b"))
		chip(app.screen.ui, Vector2(160, 520), Kit.thumb("container_blue", 66), Color("8a5a2b"), 0.3, "4", "AGUJAS", "Elige vía")
		chip(app.screen.ui, Vector2(390, 640), Kit.thumb("container_green", 66), Kit.ORANGE, 0.6, "8", "DESCARGA", "¡Te espera!", true)
		chip(app.screen.ui, Vector2(590, 500), Kit.thumb("pallet_stack", 66), Kit.GREEN, 0.8, "", "GRANEL", "−25 % hoy")
		footer(app.screen.ui, "container_green", "Pedido nacional", "72 de 120 unidades", 0.6, Color("8a5a2b"), "ENTRAR")
		await snap("D2_d_terminal_nuevo")


# ---------------------------------------------------------------- D3
func logo(u: Control, y: float, s: float) -> void:
	for e: Array in [["SORT", 0.0, "ffcf2e"], ["FACTORY", 0.82, "ff7a3a"]]:
		var l := Kit.text(str(e[0]), int(150 * s if e[0] == "SORT" else 118 * s), Color(str(e[2])), int(34 * s), Kit.NAVY)
		Kit.place(u, l, Vector2(0, y + float(e[1]) * 150.0 * s), Vector2(720, 150 * s))


func d3() -> void:
	OS.set_environment("SF_HOUR", "19")
	for k: int in 2:
		var m: MapScreen = await map_at(uids["golosinas"], 36.0, Vector3(4, 0, 10))
		var u: Control = m.ui
		for ch: Node in u.get_children():
			if ch is CanvasItem:
				(ch as CanvasItem).visible = false
		m.set_process(false)
		var g := TextureRect.new()
		var gt := GradientTexture2D.new()
		gt.gradient = Gradient.new()
		gt.gradient.colors = PackedColorArray([Color(0.1, 0.25, 0.7, 0.85), Color(0.1, 0.25, 0.7, 0.0), Color(0.05, 0.1, 0.35, 0.0), Color(0.05, 0.1, 0.35, 0.85)])
		gt.gradient.offsets = PackedFloat32Array([0.0, 0.42, 0.72, 1.0])
		gt.fill_to = Vector2(0, 1)
		g.texture = gt
		g.set_anchors_preset(Control.PRESET_FULL_RECT)
		u.add_child(g)
		logo(u, 90, 1.0)
		if k == 1:
			Kit.place(u, Kit.thumb_live("xmas_tree", 300, 0.3, 10.0), Vector2(-30, 830), Vector2(300, 300))
			Kit.place(u, Kit.thumb_live("snowman", 250, -0.4, 10.0), Vector2(500, 880), Vector2(250, 250))
			var fl := Control.new()
			fl.set_anchors_preset(Control.PRESET_FULL_RECT)
			fl.draw.connect(func() -> void:
				seed(4)
				for i: int in 130:
					fl.draw_circle(Vector2(randf() * 720, randf() * 1280), randf_range(2, 6), Color(1, 1, 1, randf_range(0.5, 0.95))))
			u.add_child(fl)
			ribbon(u, "NAVIDAD EN EL POLÍGONO", 410, Color("c8323c"), 520, 28)
			var bar := Bar.new(520, 34, Color("ffc21f"))
			bar.value = 0.62
			bar.size = Vector2(520, 34)
			Kit.place(u, bar, Vector2(100, 1150), Vector2(520, 34))
			Kit.place(u, Kit.text("Cargando los camiones… 62 %", 24, Kit.WHITE, 8), Vector2(0, 1100), Vector2(720, 40))
		else:
			Kit.place(u, bust("c_carmen_cheer", 360), Vector2(-50, 770), Vector2(360, 360))
			Kit.place(u, bust("c_paco_cheer", 360), Vector2(410, 770), Vector2(360, 360))
			var b := Kit.button("JUGAR", Kit.ORANGE, 46, 360, 118)
			Kit.place(u, b, Vector2(180, 1050), Vector2(360, 118))
			Kit.place(u, Kit.text("Lost Anarchy Games · v0.21", 20, Kit.WHITE, 6), Vector2(0, 1200), Vector2(720, 34))
		await snap("D3_%s" % ["a_portada", "b_navidad"][k])
	OS.set_environment("SF_HOUR", "12")


# ---------------------------------------------------------------- D4
func d4() -> void:
	var b: Dictionary = c.factory_by_uid(int(uids["golosinas"]))
	for k: int in 3:
		b["factory"]["level"] = [4, 4, 5][k]
		var m: MapScreen = await map_at(uids["golosinas"], 17.0, Vector3(0, 0, 1.5))
		m.world._signature = "x"
		m.world.redraw()
		var u: Control = m.ui
		for ch: Node in u.get_children():
			if ch is CanvasItem:
				(ch as CanvasItem).visible = false
		for sp: Node in m.find_children("*", "Sprite3D", true, false):
			(sp as Sprite3D).visible = false
		m.world.set_process(false)
		m.set_process(false)
		m.world.life.set_process(false)
		var at: Vector3 = m.rect_center(c.brect(b))
		if k == 1:
			var n := Node3D.new()
			m.add_child(n)
			n.position = at
			for x: int in 7:
				for z: float in [-5.0, 5.0]:
					Build.slab(n, Vector3(0.12, 6.0, 0.12), Vector3(-6.0 + x * 2.0, 0, z), Color("ffc21f"))
			for y: float in [1.6, 3.4, 5.2]:
				for z: float in [-5.0, 5.0]:
					Build.slab(n, Vector3(12.4, 0.12, 0.7), Vector3(0, y, z), Color("c98b4e"))
			for x: float in [-6.0, 6.0]:
				for y: float in [1.6, 3.4, 5.2]:
					Build.slab(n, Vector3(0.7, 0.12, 10.2), Vector3(x, y, 0), Color("c98b4e"))
			for e: Array in [["worker_work", Vector3(-3, 3.5, 5.1)], ["worker_carry", Vector3(2, 1.7, 5.1)], ["c_paco", Vector3(6.4, 0, 7.6)], ["worker_talk", Vector3(-6.4, 0, 7.4)]]:
				Kit.m3(str(e[0]), n, e[1], 1.4, 0.6)
			Build.slab(n, Vector3(0.6, 11.0, 0.6), Vector3(-7.6, 0, -4), Color("ff9f1c"))
			Build.slab(n, Vector3(11.0, 0.5, 0.5), Vector3(-3.4, 11.0, -4), Color("ff9f1c"))
			Build.slab(n, Vector3(0.05, 3.4, 0.05), Vector3(0.6, 7.6, -4), Color("33405f"))
			Build.slab(n, Vector3(2.4, 0.4, 1.6), Vector3(0.6, 7.3, -4), Color("f8b3d2"))
			ribbon(u, "¡EN OBRAS!", 130, Color("d9780f"), 420)
			var bar := Bar.new(520, 40, Color("ffc21f"))
			bar.value = 0.7
			Kit.place(u, bar, Vector2(100, 1080), Vector2(520, 40))
			Kit.place(u, Kit.text("Paco y su equipo: faltan 2:10", 24, Kit.WHITE, 8), Vector2(0, 1034), Vector2(720, 40))
			Kit.place(u, Kit.button("TERMINAR YA · 3 GEMAS", Color("8b3fd1"), 24, 400, 80), Vector2(160, 1140), Vector2(400, 80))
			await snap("D4_b_obras")
		elif k == 2:
			ribbon(u, "¡NIVEL 5!", 120, Kit.GREEN, 400, 48)
			var cf := Control.new()
			cf.set_anchors_preset(Control.PRESET_FULL_RECT)
			cf.draw.connect(func() -> void:
				seed(9)
				for i: int in 90:
					cf.draw_set_transform(Vector2(randf() * 720, randf_range(90, 760)), randf() * TAU)
					cf.draw_rect(Rect2(-8, -5, 16, 10), [Color("ffcf2e"), Color("ff5f8f"), Color("4aa8ff"), Color("6fdc5a")][i % 4]))
			u.add_child(cf)
			var p := Kit.panel(Kit.CREAM, 30, 8, 16, Kit.ORANGE, 4)
			var v := Kit.vbox(10)
			var h := Kit.hbox(10)
			for lv: int in [4, 5]:
				var pn := Kit.panel(Color("dfe6f2") if lv == 4 else Color("d9f3d6"), 20, 0, 8, Color("b9c3d8") if lv == 4 else Kit.GREEN, 4)
				var pv := Kit.vbox(0)
				pv.add_child(Kit.text("ANTES · Nv 4" if lv == 4 else "AHORA · Nv 5", 21, Kit.NAVY))
				var lvl: int = lv
				pv.add_child(Kit.thumb_build(func(root: Node3D) -> void: Build.building(root, "golosinas", 11, 9, lvl), 250, -0.7, 32.0, 1.35))
				pn.add_child(pv)
				h.add_child(pn)
				if lv == 4:
					h.add_child(Kit.text("▶", 40, Kit.ORANGE))
			v.add_child(h)
			v.add_child(rich("+1 producto: bombones   ·   +6 % en cada pedido", 23, Color("2a8a3a"), 620, false))
			v.add_child(Kit.button("ENTRAR A VERLA", Kit.ORANGE, 28, 420, 80))
			p.add_child(v)
			Kit.place(u, p, Vector2(20, 790), Vector2(680, 0))
			await snap("D4_c_estreno")


# ---------------------------------------------------------------- K7
func mg(u: Control, t: String, v: float, time: String) -> void:
	Kit.top_bar(u, "NIVEL 14", 0.5)
	Kit.objective(u, t, v, time)


func stage(bg: Color, wall: Color, counter: Color, stripe: Color) -> Control:
	var u: Control = await blank()
	var s: Screen = app.screen
	for ch: Node in s.get_children():
		if ch is Node3D or ch is WorldEnvironment:
			s.remove_child(ch)
			ch.queue_free()
	Kit.world(s, bg, Color("c9b4a4"), Vector3(-50, 25, 0))
	Build.slab(s, Vector3(20, 9, 0.3), Vector3(0, 0, -7), wall)
	Build.slab(s, Vector3(20, 0.2, 30), Vector3(0, -0.3, 0), bg.darkened(0.1))
	Build.slab(s, Vector3(12, 1.0, 5.4), Vector3(0, 0, 1.0), counter)
	Build.slab(s, Vector3(12.2, 0.12, 5.6), Vector3(0, 0.95, 1.0), stripe)
	s.cam = Kit.camera(s, Vector3(0, 6.2, 7.2), Vector3(0, 1.2, 0.4), 46.0)
	return u


func tray(u: Control, list: Array) -> void:
	var p := Kit.panel(Color(1, 1, 1, 0.97), 24, 5, 12)
	var h := Kit.hbox(10)
	for e: Array in list:
		var col := Color(str(e[2]))
		var b := Kit.panel(col.lightened(0.35), 20, 7, 8, col.darkened(0.15), 3)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := Kit.vbox(2)
		var ct := CenterContainer.new()
		ct.add_child(Kit.thumb_live(str(e[0]), 92, 0.5, 30.0))
		v.add_child(ct)
		v.add_child(Kit.text(str(e[1]), 19, Kit.WHITE, 7, col.darkened(0.6)))
		b.add_child(v)
		h.add_child(b)
	p.add_child(h)
	Kit.place(u, p, Vector2(18, 1050), Vector2(684, 0))


func note(u: Control, t: String, y: float = 960.0) -> void:
	var p := Kit.panel(Kit.NAVY, 20, 4, 10)
	p.add_child(Kit.text(t, 24, Kit.WHITE))
	u.add_child(p)
	p.reset_size()
	p.position = Vector2(360 - p.get_combined_minimum_size().x / 2.0, y)


func hand(u: Control, at: Vector2, r: float = -0.4) -> void:
	var h := Control.new()
	h.draw.connect(func() -> void:
		h.draw_set_transform(at, r)
		for g: Array in [[7.0, Kit.NAVY], [0.0, Color("ffd9b8")]]:
			var w: float = g[0]
			h.draw_circle(Vector2(0, -34), 19 + w, g[1])
			h.draw_rect(Rect2(-19 - w, -34, 38 + 2 * w, 70), g[1])
			h.draw_circle(Vector2(8, 62), 42 + w, g[1])
			h.draw_circle(Vector2(-30, 44), 17 + w, g[1])
			h.draw_rect(Rect2(-26 - w, 70, 66 + 2 * w, 60 + w), g[1]))
	u.add_child(h)


func k7() -> void:
	# Panadería: amasar
	var u: Control = await stage(Color("f3cfa0"), Color("f6dcb4"), Color("b9744a"), Color("c9966a"))
	var s: Screen = app.screen
	Build.slab(s, Vector3(3.4, 0.05, 2.6), Vector3(0, 1.07, 1.5), Color("e7c79a"))
	for i: int in 26:
		var fl := Build.cyl(s, 0.05 + 0.05 * (i % 3), 0.01, Vector3(sin(i * 2.4) * (0.3 + i * 0.05), 1.125, 1.5 + cos(i * 2.4) * (0.3 + i * 0.035)), Color("fff8ea"))
		fl.scale.y = 1.0
	var d: Node3D = Kit.m3("dough_ball", s, Vector3(0, 1.1, 1.5), 2.6)
	d.scale = Vector3(3.3, 2.0, 2.4)
	for e: Array in [["loaf", Vector3(-3.0, 1.07, -0.7), 1.3], ["croissant", Vector3(2.7, 1.07, -0.6), 1.5], ["baguette", Vector3(-1.3, 1.07, -0.9), 1.1], ["baguette", Vector3(-0.8, 1.07, -0.9), 1.1], ["jar_sugar", Vector3(1.4, 1.07, -0.8), 1.4]]:
		Kit.m3(str(e[0]), s, e[1], float(e[2]), 0.3)
	Kit.m3("c_julio", s, Vector3(0, 0, -3.4), 1.9)
	mg(u, "Amasa: estira y pliega al ritmo", 0.45, "0:48")
	hand(u, Vector2(480, 720))
	var ar := Control.new()
	ar.draw.connect(func() -> void:
		ar.draw_arc(Vector2(360, 760), 190, PI * 1.1, PI * 1.9, 30, Color(1, 1, 1, 0.9), 14, true)
		ar.draw_colored_polygon(PackedVector2Array([Vector2(548, 730), Vector2(500, 706), Vector2(562, 676)]), Color(1, 1, 1, 0.9)))
	u.add_child(ar)
	Kit.place(u, Kit.text("¡PLIEGUE ×3!", 40, Color("ffd21f"), 12), Vector2(0, 470), Vector2(720, 60))
	note(u, "Desliza hacia dentro para plegar la masa")
	tray(u, [["loaf", "HOGAZA", "c98a3c"], ["baguette", "BARRA", "e0a040"], ["croissant", "CRUASÁN", "ff9f1c"]])
	await snap("K7_a_panaderia_amasar")
	# Panadería: horno
	u = await stage(Color("e9b98a"), Color("b5573f"), Color("8a4630"), Color("a8684a"))
	s = app.screen
	Build.slab(s, Vector3(7.0, 4.6, 1.6), Vector3(0, 1.0, -2.4), Color("c96a4a"))
	for r: int in 6:
		for x: int in 8:
			Build.slab(s, Vector3(0.8, 0.62, 0.06), Vector3(-3.05 + x * 0.87 + (0.2 if r % 2 == 0 else 0.0), 1.05 + r * 0.74, -1.6), Color("d98060") if (x + r) % 3 != 0 else Color("b5553a"))
	Build.slab(s, Vector3(4.6, 2.3, 0.1), Vector3(0, 1.5, -1.52), Color("3a1a12"))
	Build.slab(s, Vector3(4.4, 0.5, 0.1), Vector3(0, 1.55, -1.46), Color("ff7a1f"))
	for i: int in 3:
		Kit.m3(["loaf", "croissant", "loaf"][i], s, Vector3(-1.4 + i * 1.4, 1.75, -1.2), 1.15)
	for i: int in 3:
		Kit.m3("dough_ball", s, Vector3(-1.8 + i * 1.8, 1.1, 1.7), 1.2)
	mg(u, "Saca cada pan en su punto", 0.6, "0:35")
	for i: int in 3:
		var bar := Bar.new(150, 26, [Color("ffd21f"), Kit.GREEN, Kit.RED][i])
		bar.value = [0.45, 0.72, 0.95][i]
		Kit.place(u, bar, Vector2(115 + i * 170, 420), Vector2(150, 26))
		Kit.place(u, Kit.text(["CRUDO", "¡YA!", "SE QUEMA"][i], 22, Kit.WHITE, 8), Vector2(115 + i * 170, 384), Vector2(150, 34))
	hand(u, Vector2(392, 680))
	note(u, "Toca el pan cuando la barra esté en verde")
	tray(u, [["dough_ball", "METER", "d9a86a"], ["loaf", "CORTAR", "c98a3c"], ["croissant", "GLASEAR", "ff9f1c"]])
	await snap("K7_b_panaderia_horno")
	# Food truck: plancha
	u = await stage(Color("a8dcff"), Color("e8494f"), Color("cfd6e2"), Color("8d98a8"))
	s = app.screen
	CafeArt.awning(s, 9.0, Vector3(0, 6.0, -6.8), Color("ffcf2e"), Color.WHITE, 1.2)
	Build.slab(s, Vector3(5.4, 0.2, 3.2), Vector3(0, 1.05, 1.1), Color("4a5268"))
	for i: int in 11:
		Build.slab(s, Vector3(0.06, 0.03, 3.0), Vector3(-2.5 + i * 0.5, 1.25, 1.1), Color("6a738c"))
	for i: int in 6:
		Kit.m3("patty_raw" if i in [1, 5] else "patty", s, Vector3(-1.5 + (i % 3) * 1.5, 1.28, 0.4 + (i / 3) * 1.4), 1.35)
	for i: int in 3:
		Kit.m3("c_" + ["nico", "noa", "lola"][i], s, Vector3(-2.6 + i * 2.6, 0, -4.2), 1.8)
	mg(u, "Dales la vuelta en su punto", 0.35, "0:52")
	hand(u, Vector2(400, 700))
	Kit.place(u, Kit.text("¡En su punto!", 38, Color("7dff8a"), 12), Vector2(0, 440), Vector2(720, 60))
	note(u, "Desliza hacia arriba para girar la carne")
	tray(u, [["patty_raw", "CARNE", "e8506a"], ["bun_top", "TOSTAR", "e2a04c"], ["cheese", "QUESO", "ffb81f"], ["fries", "PATATAS", "e8494f"]])
	await snap("K7_c_foodtruck_plancha")
	# Food truck: montar
	u = await stage(Color("a8dcff"), Color("e8494f"), Color("cfd6e2"), Color("b9744a"))
	s = app.screen
	CafeArt.awning(s, 9.0, Vector3(0, 6.0, -6.8), Color("ffcf2e"), Color.WHITE, 1.2)
	Build.cyl(s, 1.25, 0.08, Vector3(0, 1.08, 1.6), Color("d5dbe8"), 1.35, 40)
	var y: float = 1.16
	for e: Array in [["bun_bottom", 0.2], ["lettuce", 0.12], ["patty", 0.22], ["cheese", 0.08], ["tomato", 0.12], ["patty", 0.22], ["cheese", 0.08]]:
		Kit.m3(str(e[0]), s, Vector3(0.05 * sin(y * 9.0), y, 1.6), 1.7, y)
		y += float(e[1]) * 1.55
	Kit.m3("bun_top", s, Vector3(0.75, y + 0.9, 1.6), 1.7)
	Kit.m3("fries", s, Vector3(-2.1, 1.08, 1.2), 1.7, 0.3)
	Kit.m3("soda", s, Vector3(2.2, 1.08, 1.1), 1.9)
	for i: int in 3:
		Kit.m3("c_" + ["noa", "nico", "carmen"][i], s, Vector3(-2.6 + i * 2.6, 0, -4.2), 1.8)
	mg(u, "Monta la hamburguesa del ticket", 0.7, "0:29")
	var tk := Kit.panel(Color.WHITE, 16, 4, 8, Kit.ORANGE, 5)
	var tv := Kit.vbox(-26)
	for m: String in ["bun_top", "cheese", "patty", "tomato", "cheese", "patty", "lettuce", "bun_bottom"]:
		var cc := CenterContainer.new()
		cc.add_child(Kit.thumb_live(m, 62, 0.5, 18.0))
		tv.add_child(cc)
	tk.add_child(tv)
	Kit.place(u, tk, Vector2(24, 300))
	note(u, "Suelta cada capa centrada: si se tuerce, se cae")
	tray(u, [["lettuce", "LECHUGA", "6ab83a"], ["tomato", "TOMATE", "e8402f"], ["cheese", "QUESO", "ffb81f"], ["bun_top", "PAN", "e2a04c"]])
	await snap("K7_d_foodtruck_montar")


# ---------------------------------------------------------------- L4
func money(h: Control, t: String, v: String, col: Color) -> void:
	var p := Kit.panel(col.lightened(0.75), 18, 0, 10)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := Kit.vbox(0)
	b.add_child(Kit.text(t, 19, col.darkened(0.35)))
	b.add_child(Kit.text(v, 32, col.darkened(0.15)))
	p.add_child(b)
	h.add_child(p)


func l4() -> void:
	var u: Control = await blank()
	full(u, Color("4f8fe6"), Color("a9d2ff"))
	Kit.top_bar(u, "MI EMPRESA", 0.6)
	var card := Kit.panel(Kit.CREAM, 28, 7, 16)
	var v := Kit.vbox(12)
	v.add_child(Kit.text("ESTA HORA", 26, Kit.NAVY))
	var h := Kit.hbox(10)
	money(h, "Ingresos", "+4.860", Color("3cbf4f"))
	money(h, "Gastos", "−1.720", Color("ef3b4a"))
	money(h, "Beneficio", "+3.140", Color("ff9f1c"))
	v.add_child(h)
	var ch := Control.new()
	ch.custom_minimum_size = Vector2(640, 250)
	ch.draw.connect(func() -> void:
		var g: Array = [310, 420, 380, 520, 610, 480, 700, 760]
		for i: int in 4:
			ch.draw_line(Vector2(0, 20 + i * 60), Vector2(640, 20 + i * 60), Color("dfe4ee"), 2)
		for i: int in g.size():
			var hh: float = float(g[i]) / 760.0 * 185.0
			ch.draw_style_box(Kit.sb(Kit.ORANGE if i == 7 else Color("8fb8f0"), 10, Color.TRANSPARENT, 0, 0, 0), Rect2(14 + i * 79, 205 - hh, 56, hh))
			var t: String = "%dh" % (11 + i)
			ch.draw_string(Kit.font(), Vector2(24 + i * 79, 238), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("5a648c")))
	v.add_child(ch)
	card.add_child(v)
	Kit.place(u, card, Vector2(18, 126), Vector2(684, 0))
	var data: Array = [["b_alimentacion", "Alimentación", "+1.480", 0.9, "Todo en marcha", "3cbf4f"], ["b_golosinas", "Golosinas", "+1.020", 0.62, "Frena: EMPAQUETADO", "ef3b4a"], ["b_jugueteria", "Juguetería", "+390", 0.35, "Frena: sin mercancía", "ff9f1c"], ["b_cafeteria", "Cafetería", "+250", 0.5, "Contrata un camarero", "2f74d8"]]
	for i: int in data.size():
		var e: Array = data[i]
		var col := Color(str(e[5]))
		var p := Kit.panel(Kit.WHITE, 22, 6, 10, col, 4)
		var r := Kit.hbox(12)
		r.add_child(Kit._icon_rect(96, Kit.icon_texture(str(e[0]))))
		var c2 := Kit.vbox(4)
		c2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var a := Kit.text(str(e[1]), 25, Kit.NAVY)
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		c2.add_child(a)
		var bar := Bar.new(300, 20, col)
		bar.value = float(e[3])
		c2.add_child(bar)
		var n := Kit.text(str(e[4]), 20, col.darkened(0.2))
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		c2.add_child(n)
		r.add_child(c2)
		var m := Kit.vbox(4)
		m.add_child(Kit.text(str(e[2]), 30, Color("2a8a3a")))
		m.add_child(Kit.button("ARREGLAR" if i in [1, 2, 3] else "ENTRAR", Kit.ORANGE if i in [1, 2, 3] else Kit.BLUE, 19, 150, 54))
		r.add_child(m)
		p.add_child(r)
		Kit.place(u, p, Vector2(18, 608 + i * 134), Vector2(684, 0))
	app.screen.nav(1)
	await snap("L4_a_empresa")
	u = await blank()
	full(u, Color("8d62e0"), Color("d9c4ff"))
	Kit.top_bar(u, "MI EMPRESA", 0.6)
	var c3 := Kit.panel(Kit.CREAM, 28, 7, 16)
	var w := Kit.vbox(14)
	var hh2 := Kit.hbox(12)
	hh2.add_child(Kit._icon_rect(110, Kit.icon_texture("b_golosinas")))
	var tt := Kit.vbox(0)
	tt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tt.add_child(Kit.text("Golosinas · Nv 4", 32, Kit.NAVY))
	tt.add_child(Kit.text("+1.020 por hora", 26, Color("2a8a3a")))
	hh2.add_child(tt)
	w.add_child(hh2)
	w.add_child(Kit.text("Lo que hace cada puesto por minuto", 21, Color("5a648c")))
	for e: Array in [["Recepción", 24, "3cbf4f", ""], ["Producción", 18, "3cbf4f", ""], ["Empaquetado", 7, "ef3b4a", "FRENA A TODA LA FÁBRICA"], ["Expedición", 15, "3cbf4f", ""]]:
		var pn := Kit.panel(Color("ffe4e4") if e[3] != "" else Kit.WHITE, 18, 4, 10, Color(str(e[2])), 5 if e[3] != "" else 2)
		var pv := Kit.vbox(4)
		var pr := Kit.hbox(10)
		var nm := Kit.text(str(e[0]), 24, Kit.NAVY)
		nm.custom_minimum_size = Vector2(190, 0)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		pr.add_child(nm)
		var br := Bar.new(320, 30, Color(str(e[2])))
		br.value = float(e[1]) / 24.0
		pr.add_child(br)
		pr.add_child(Kit.text(str(e[1]), 28, Color(str(e[2])).darkened(0.2)))
		pv.add_child(pr)
		if e[3] != "":
			pv.add_child(Kit.text(str(e[3]), 20, Color("b81c3a")))
			var bs := Kit.hbox(10)
			bs.add_child(Kit.button("CONTRATAR", Color("8b3fd1"), 20, 200, 62))
			bs.add_child(Kit.button("MEJORAR", Kit.GREEN, 20, 200, 62))
			bs.add_child(Kit.button("ENTRAR", Kit.ORANGE, 20, 180, 62))
			pv.add_child(bs)
		pn.add_child(pv)
		w.add_child(pn)
	w.add_child(Kit.text("En qué se va el dinero", 21, Color("5a648c")))
	for e: Array in [["Sueldos (4 empleados)", "−310"], ["Mercancía", "−420"], ["Reparto", "−96"], ["Averías", "−40"]]:
		var r3 := Kit.hbox(10)
		var a3 := Kit.text(str(e[0]), 22, Kit.NAVY)
		a3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		a3.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		r3.add_child(a3)
		r3.add_child(Kit.text(str(e[1]), 24, Color("d0303f")))
		w.add_child(r3)
	c3.add_child(w)
	Kit.place(u, c3, Vector2(18, 130), Vector2(684, 0))
	app.screen.nav(1)
	await snap("L4_b_fabrica")


# ---------------------------------------------------------------- L6
func l6() -> void:
	for k: int in 2:
		var th: Dictionary = [{"t": "PASE DE NAVIDAD", "a": "17407a", "b": "7fc4f0", "c": "c8323c", "hero": "xmas_tree", "h2": "snowman", "days": "Quedan 12 días", "pr": [["gift", "Regalos"], ["coin", "300"], ["snowman", "Muñeco de nieve"], ["gem", "5"], ["xmas_tree", "Árbol gigante"]]},
			{"t": "PASE DE SAN VALENTÍN", "a": "b3205c", "b": "ffb3cf", "c": "e0457f", "hero": "heart_arch", "h2": "p_novia", "days": "Del 1 al 20 de febrero", "pr": [["p_rosas", "Ramo del patio"], ["coin", "300"], ["heart_arch", "Arco de flores"], ["gem", "5"], ["p_novia", "Camión nupcial"]]}][k]
		var u: Control = await blank()
		full(u, Color(str(th["a"])), Color(str(th["b"])))
		Kit.place(u, Kit.thumb_live(str(th["hero"]), 250, 0.3, 10.0), Vector2(10, 120), Vector2(250, 250))
		Kit.place(u, Kit.thumb_live(str(th["h2"]), 190, -0.3, 10.0), Vector2(520, 170), Vector2(190, 190))
		ribbon(u, str(th["t"]), 36, Color(str(th["c"])), 600, 40)
		var inf := Kit.vbox(6)
		inf.add_child(Kit.text(str(th["days"]), 25, Kit.WHITE, 7))
		inf.add_child(Kit.text("PASO 7 DE 20", 32, Color("ffe27a"), 9))
		var pb := Bar.new(270, 32, Color("ffc21f"))
		pb.value = 0.6
		inf.add_child(pb)
		inf.add_child(Kit.text("60 / 100 puntos", 21, Kit.WHITE, 6))
		Kit.place(u, inf, Vector2(240, 160), Vector2(280, 0))
		for i: int in 5:
			var got: bool = i < 2
			var now: bool = i == 2
			var y: float = 390.0 + i * 128.0
			var p := Kit.panel(Color("d9f3d6") if got else (Color("fff3c4") if now else Kit.WHITE), 24, 6, 8, Kit.GREEN if got else (Color("ffb400") if now else Color("b9c3d8")), 5 if now else 3)
			var h := Kit.hbox(14)
			var nb := Kit.panel(Color(str(th["c"])) if i <= 2 else Color("8d98b8"), 30, 0, 6)
			nb.custom_minimum_size = Vector2(60, 60)
			nb.add_child(Kit.text(str(5 + i), 28, Kit.WHITE, 6))
			h.add_child(nb)
			var e: Array = th["pr"][i]
			h.add_child(Kit.icon(str(e[0]), 78) if e[0] in ["coin", "gem"] else Kit.thumb_live(str(e[0]), 90, 0.4, 14.0))
			var t := Kit.text({"coin": "%s monedas", "gem": "%s gemas"}.get(e[0], "%s") % e[1], 26, Kit.NAVY)
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			h.add_child(t)
			if got:
				h.add_child(Kit.text("✔", 46, Color("2a8a3a")))
			elif now:
				h.add_child(Kit.button("RECOGER", Kit.GREEN, 23, 170, 68))
			else:
				h.add_child(Kit.icon("lock", 46))
			p.add_child(h)
			Kit.place(u, p, Vector2(20, y), Vector2(680, 112))
		var foot := Kit.panel(Kit.CREAM, 26, 6, 12)
		var fv := Kit.vbox(8)
		fv.add_child(Kit.text("CÓMO GANAR PUNTOS HOY", 23, Kit.NAVY))
		for e: Array in [[["toy_teddy", "Envía 5 pedidos de Juguetería", "3 / 5", "+30"], ["trophy", "Supera el reto diario", "0 / 1", "+20"]], [["p_rosas", "Haz 4 ramos de rosas", "1 / 4", "+30"], ["trophy", "Supera el reto diario", "0 / 1", "+20"]]][k]:
			var r := Kit.hbox(10)
			r.add_child(Kit.thumb("gift", 46) if e[0] == "trophy" else Kit.thumb_live(str(e[0]), 50, 0.4, 14.0))
			var a := Kit.text(str(e[1]), 22, Kit.NAVY)
			a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			r.add_child(a)
			r.add_child(Kit.text(str(e[2]), 22, Color("5a648c")))
			r.add_child(Kit.text(str(e[3]), 24, Color("c25b00")))
			fv.add_child(r)
		foot.add_child(fv)
		Kit.place(u, foot, Vector2(20, 1050), Vector2(680, 0))
		await snap("L6_%s" % ["a_navidad", "b_valentin"][k])
