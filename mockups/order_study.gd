extends Node
## Imágenes de la propuesta de orden y coherencia (27-12-2026). No forma parte del juego.

const OUT: String = "res://test_output/pro/"
const INK := Color("5a648c")
var app: App
var c: Company
var uids: Dictionary = {}


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func snap(n: String) -> void:
	await wait(0.6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT) + n + ".png")
	print("FOTO ", n)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var only: PackedStringArray = OS.get_cmdline_user_args()
	Game.reset()
	c = Game.company
	c.unlock_all = true
	c.level = 14
	c.tutorial = 99
	c.coins = 200000
	for t: String in ["alimentacion", "golosinas", "jugueteria", "cafeteria", "panaderia", "puerto", "reciclaje"]:
		var fp: Array = c.free_plots_for(t)
		if fp.is_empty():
			continue
		var b: Dictionary = c.place(t, c.plot_rect(fp[0]).position, 0, "", "expres")
		uids[t] = int(b["uid"])
		if b.has("factory"):
			b["factory"]["level"] = {"alimentacion": 3, "golosinas": 3, "jugueteria": 3}[t]
			for sec: String in Company.CHAIN:
				if sec != "empaquetado":
					b["factory"]["sections"][sec][0]["worker"] = {"name": "X", "speed": 1.0, "precision": 0.9, "salary": 2.0}
			b["factory"]["stock"] = 40
			b["factory"]["incoming"] = 5
	c.coins = 24380
	c.gems = 46
	app = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(app)
	await wait(0.5)
	for f: Callable in [now, hud_a, hud_b, tap_factory, tap_shop, tap_port, inside, build_menu, confirm, office, book, profile]:
		if only.is_empty() or f.get_method() in only:
			await f.call()
	get_tree().quit()


# ---------------------------------------------------------------- piezas
func map_at(t: String, zoom: float, off: Vector3 = Vector3.ZERO) -> Control:
	app.show_map()
	await wait(0.4)
	var m: MapScreen = app.screen
	m.cam_target = (m.rect_center(c.brect(c.factory_by_uid(uids[t]))) if t != "centro" else m.rect_center(m.world.season._hub())) + off
	m.zoom = zoom
	m._update_camera()
	for uid: int in m.world.life.icons:
		var h: Variant = m.world.life.icons[uid]["holder"]
		if h != null and is_instance_valid(h):
			(h as Node3D).scale = Vector3.ONE * 0.001
	return bare()


## Deja el escenario y quita la interfaz de ahora.
func bare() -> Control:
	var s: Screen = app.screen
	Kit.close_modals(s.ui)
	s.ui.visible = false
	var l := CanvasLayer.new()
	l.layer = 20
	s.add_child(l)
	var u := Control.new()
	u.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.add_child(u)
	return u


func lt(t: String, size: int, col: Color, w: float = 0.0) -> Label:
	var l := Kit.text(t, size, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if w > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(w, 0)
	return l


func grow(ct: Control) -> Control:
	ct.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return ct


func pill(u: Control, at: Vector2, w: float, pic: Control, t: String) -> void:
	var p := Kit.panel(Color(0.09, 0.13, 0.3, 0.85), 24, 0, 6, Color.WHITE, 2)
	p.add_child(Kit.text(t, 25, Kit.WHITE, 5))
	Kit.place(u, p, at, Vector2(w, 48))
	Kit.place(u, pic, at + Vector2(-22, -4), pic.custom_minimum_size)


## Arriba solo tres cosas: quién eres, tu dinero y tus obreros.
func top(u: Control, workers: String = "1/2") -> void:
	round_b(u, Vector2(12, 14), 100, "c_carmen", Kit.BLUE, "", "")
	var p := Kit.panel(Color(0.09, 0.13, 0.3, 0.85), 18, 0, 6, Color.WHITE, 2)
	p.add_child(Kit.text("Oficina 4", 22, Color("ffe27a")))
	Kit.place(u, p, Vector2(2, 108), Vector2(122, 0))
	pill(u, Vector2(178, 22), 158, Kit.icon("coin", 54), "24.380")
	pill(u, Vector2(384, 22), 104, Kit.icon("gem", 54), "46")
	pill(u, Vector2(536, 22), 160, Kit.thumb("worker_idle", 56), workers)


func round_b(u: Control, at: Vector2, d: float, pic: String, col: Color, t: String, num: String, tcol: Color = Kit.WHITE) -> Control:
	var h := Control.new()
	h.size = Vector2(d, d)
	h.draw.connect(func() -> void:
		var m := Vector2(d, d) / 2.0
		h.draw_circle(m + Vector2(0, 6), d / 2.0, Color(0, 0, 0, 0.3))
		h.draw_circle(m, d / 2.0, Color.WHITE)
		h.draw_circle(m, d / 2.0 - 6.0, col)
		h.draw_circle(m - Vector2(0, d * 0.06), d / 2.0 - 13.0, col.lightened(0.28)))
	Kit.place(u, h, at, Vector2(d, d))
	var s: float = d * 0.62
	if pic.begins_with("="):
		Kit.place(h, Kit.text(pic.substr(1), int(d * 0.5), Kit.WHITE, 8, col.darkened(0.5)), Vector2(0, d * 0.14), Vector2(d, d * 0.62))
	else:
		var tex: Texture2D = Kit.icon_texture(pic) if pic.begins_with("b_") else null
		Kit.place(h, Kit._icon_rect(s, tex) if tex != null else (Kit.icon(pic, s) if pic in ["coin", "gem", "gear"] else Kit.thumb(pic, s)), Vector2((d - s) / 2.0, d * 0.13), Vector2(s, s))
	if t != "":
		Kit.place(h, Kit.text(t, 23, tcol, 9), Vector2(-40, d - 26), Vector2(d + 80, 30))
	if num != "":
		var b := Kit.panel(Kit.RED, 18, 0, 5, Color.WHITE, 3)
		var l := Kit.text(num, 20, Kit.WHITE)
		l.custom_minimum_size = Vector2(24, 0)
		b.add_child(l)
		Kit.place(h, b, Vector2(d - 34, -6))
	return h


## Las tres burbujas del mapa: cobrar, te necesita y en obras.
func bubble(u: Control, at: Vector2, kind: String) -> void:
	if kind == "obra":
		var p := Kit.panel(Color("16224d"), 16, 0, 7)
		var v := Kit.vbox(4)
		v.add_child(Kit.text("12 min", 24, Kit.WHITE))
		var b := Bar.new(140, 18, Color("ffc21f"))
		b.value = 0.6
		v.add_child(b)
		p.add_child(v)
		Kit.place(u, p, at - Vector2(77, 40), Vector2(154, 0))
		return
	var d: float = 88.0
	var h := Control.new()
	h.draw.connect(func() -> void:
		h.draw_colored_polygon(PackedVector2Array([Vector2(d * 0.3, d * 0.86), Vector2(d * 0.7, d * 0.86), Vector2(d * 0.5, d * 1.16)]), Color.WHITE)
		h.draw_circle(Vector2(d, d) / 2.0, d / 2.0, Color.WHITE)
		h.draw_circle(Vector2(d, d) / 2.0, d / 2.0 - 6.0, Color("ffe9a8") if kind == "cobrar" else Color("ff9f1c")))
	Kit.place(u, h, at - Vector2(d / 2.0, d), Vector2(d, d))
	if kind == "cobrar":
		Kit.place(h, Kit.icon("coin", 58), Vector2(15, 15), Vector2(58, 58))
	else:
		Kit.place(h, Kit.text("!", 62, Kit.WHITE, 8, Color("8a4a00")), Vector2(0, 4), Vector2(d, d))


func uv(t: String) -> Vector2:
	var m: MapScreen = app.screen
	return m.sp(m.rect_center(c.brect(c.factory_by_uid(uids[t]))) + Vector3(-1.5, 4.5, -1.5))


func bubbles(u: Control) -> void:
	bubble(u, uv("alimentacion"), "te")
	bubble(u, uv("golosinas"), "obra")
	bubble(u, uv("cafeteria"), "cobrar")


# ---------------------------------------------------------------- 1 mapa
func now() -> void:
	app.show_map()
	await wait(0.4)
	var m: MapScreen = app.screen
	m.cam_target = m.rect_center(c.brect(c.factory_by_uid(uids["golosinas"]))) + Vector3(3, 0, 3)
	m.zoom = 40.0
	m._update_camera()
	await snap("o_now")


func hud_a() -> void:
	var u: Control = await map_at("golosinas", 40.0, Vector3(3, 0, 3))
	bubbles(u)
	top(u)
	round_b(u, Vector2(16, 176), 104, "paper", Color("8b3fd1"), "MISIONES", "3")
	round_b(u, Vector2(22, 1070), 176, "truck", Kit.ORANGE, "PEDIDOS", "2")
	round_b(u, Vector2(522, 1070), 176, "worker_work", Kit.GREEN, "CONSTRUIR", "")
	await snap("o_hud_a")


func hud_b() -> void:
	var u: Control = await map_at("golosinas", 40.0, Vector3(3, 0, 3))
	bubbles(u)
	top(u)
	round_b(u, Vector2(16, 176), 104, "paper", Color("8b3fd1"), "MISIONES", "3")
	var p := Kit.panel(Kit.BLUE, 0, 0, 0)
	Kit.place(u, p, Vector2(0, 1166), Vector2(720, 114))
	var on := Kit.panel(Color("5aa5ff"), 0, 0, 0)
	Kit.place(u, on, Vector2(240, 1166), Vector2(240, 114))
	for i: int in 3:
		var e: Array = [["truck", "PEDIDOS"], ["tree", "MAPA"], ["worker_work", "CONSTRUIR"]][i]
		Kit.place(u, Kit.thumb(e[0], 70), Vector2(85 + i * 240, 1170), Vector2(70, 70))
		Kit.place(u, Kit.text(e[1], 24, Kit.WHITE, 7), Vector2(i * 240, 1238), Vector2(240, 30))
	await snap("o_hud_b")


# ---------------------------------------------------------------- 2 tocar un edificio
func bar(u: Control, t: String, sub: String, list: Array) -> void:
	Kit.place(u, Kit.text(t, 36, Kit.WHITE, 12), Vector2(0, 968), Vector2(720, 44))
	Kit.place(u, Kit.text(sub, 23, Color("ffe27a"), 9), Vector2(0, 1012), Vector2(720, 32))
	var d: float = 146.0
	var gap: float = 22.0
	var x: float = (720.0 - list.size() * d - (list.size() - 1) * gap) / 2.0
	for i: int in list.size():
		var e: Array = list[i]
		var b := round_b(u, Vector2(x + i * (d + gap), 1078), d, e[0], e[1], e[2], "")
		if e.size() > 3:
			var cp := Kit.panel(Color("16224d"), 14, 0, 4)
			var ch := Kit.hbox(4)
			ch.add_child(Kit.icon("coin", 26))
			ch.add_child(Kit.text(e[3], 21, Kit.WHITE))
			cp.add_child(ch)
			Kit.place(b, cp, Vector2(14, -22), Vector2(118, 0))


func tap_factory() -> void:
	var u: Control = await map_at("alimentacion", 26.0, Vector3(2, 0, 3))
	top(u)
	bar(u, "Alimentación · Nivel 3", "Falta empaquetar 2 pedidos", [["=i", Kit.BLUE, "INFO"], ["=▲", Kit.GREEN, "MEJORAR", "12.000"], ["worker_idle", Color("8b3fd1"), "EQUIPO"], ["b_alimentacion", Kit.ORANGE, "ENTRAR"]])
	await snap("o_tap_factory")


func tap_shop() -> void:
	var u: Control = await map_at("panaderia", 19.0, Vector3(1, 0, 2))
	top(u)
	bar(u, "Panadería · Nivel 2", "10 clientes esperando", [["=i", Kit.BLUE, "INFO"], ["=▲", Kit.GREEN, "MEJORAR", "5.200"], ["worker_idle", Color("8b3fd1"), "EQUIPO"], ["loaf", Kit.ORANGE, "ENTRAR"]])
	await snap("o_tap_shop")


func tap_port() -> void:
	var u: Control = await map_at("puerto", 40.0, Vector3(0, 0, 2))
	top(u)
	bar(u, "Puerto · Nivel 1", "El barco espera carga", [["=i", Kit.BLUE, "INFO"], ["=▲", Kit.GREEN, "MEJORAR", "9.000"], ["worker_idle", Color("8b3fd1"), "EQUIPO"], ["sailboat", Kit.ORANGE, "ENTRAR"]])
	await snap("o_tap_port")


# ---------------------------------------------------------------- 3 dentro
func inside() -> void:
	app.show_factory(uids["alimentacion"])
	await wait(1.0)
	var fs: FactoryScreen = app.screen
	var pos: Dictionary = {}
	for n: Node in fs.ui.find_children("Card_*", "Control", true, false):
		pos[str(n.name).trim_prefix("Card_")] = (n as Control).get_global_rect().get_center()
	var u: Control = bare()
	top(u)
	round_b(u, Vector2(16, 160), 88, "=←", Kit.BLUE, "MAPA", "")
	var st: Dictionary = {"recepcion": ["box", Kit.GREEN, "EN MARCHA"], "produccion": ["drink_zumo", Kit.GREEN, "EN MARCHA"], "acabado": ["tape_roll", Kit.GREEN, "EN MARCHA"], "empaquetado": ["open_box", Kit.ORANGE, "TU TURNO"], "expedicion": ["truck", Color("8d98b8"), "ESPERA"]}
	for s: String in st:
		if not pos.has(s):
			continue
		var e: Array = st[s]
		var big: bool = s == "empaquetado"
		var d: float = 138.0 if big else 104.0
		var at: Vector2 = pos[s] - Vector2(d, d) / 2.0 + Vector2(0, -20)
		round_b(u, at.clamp(Vector2(8, 200), Vector2(712 - d, 900)), d, e[0], e[1], e[2], "2" if big else "")
	var p := Kit.panel(Kit.CREAM, 28, 7, 14, Kit.ORANGE, 5)
	var v := Kit.vbox(10)
	var h := Kit.hbox(4)
	var steps: Array = [["COMPRAR", 2], ["FABRICAR", 2], ["EMPAQUETAR", 1], ["ENVIAR", 0], ["COBRAR", 0]]
	for e: Array in steps:
		var col: Color = [Color("c9d1e2"), Kit.ORANGE, Kit.GREEN][e[1]]
		var sp := Kit.panel(col, 14, 0, 6)
		grow(sp)
		sp.add_child(Kit.text(str(e[0]), 17, Kit.WHITE if e[1] > 0 else INK))
		h.add_child(sp)
	v.add_child(h)
	var r := Kit.hbox(12)
	r.add_child(Kit.thumb("open_box", 84))
	var vv := Kit.vbox(2)
	grow(vv)
	vv.add_child(lt("SIGUIENTE PASO", 19, Color("c25b00")))
	vv.add_child(lt("Empaqueta 2 pedidos: te esperan 198 monedas", 24, Kit.NAVY, 340))
	r.add_child(vv)
	r.add_child(Kit.button("ENTRAR", Kit.ORANGE, 28, 180, 88))
	v.add_child(r)
	p.add_child(v)
	Kit.place(u, p, Vector2(16, 1052), Vector2(688, 0))
	await snap("o_inside")


# ---------------------------------------------------------------- 4 construir y mejorar
func sheet(u: Control, y: float, t: String) -> VBoxContainer:
	var p := Kit.panel(Kit.CREAM, 30, 0, 16, Kit.ORANGE, 5)
	Kit.place(u, p, Vector2(10, y), Vector2(700, 1290.0 - y))
	var v := Kit.vbox(12)
	var h := Kit.hbox(10)
	var l := lt(t, 36, Kit.NAVY)
	grow(l)
	h.add_child(l)
	h.add_child(Kit.close_x(func() -> void: pass))
	v.add_child(h)
	p.add_child(v)
	# La hoja mide lo que ocupa su contenido y sale siempre de abajo
	(func() -> void:
		await get_tree().process_frame
		await get_tree().process_frame
		p.size.y = 0
		p.reset_size()
		p.size.x = 700
		p.position.y = 1280.0 - p.size.y + 8.0).call_deferred()
	return v


func tabs(v: Control, list: Array, on: int) -> void:
	var h := Kit.hbox(8)
	for i: int in list.size():
		var b := Kit.button(str(list[i]), Kit.BLUE if i == on else Color("a9b4cc"), 21, 0, 62)
		grow(b)
		h.add_child(b)
	v.add_child(h)


func row(v: Control, pic: String, t: String, sub: String, right: Control, col: Color = Color("c9d1e2"), val: float = -1.0) -> void:
	var p := Kit.panel(Kit.WHITE, 20, 4, 9, col, 3)
	var h := Kit.hbox(12)
	var tex: Texture2D = Kit.icon_texture(pic) if pic.begins_with("b_") else null
	h.add_child(Kit._icon_rect(80, tex) if tex != null else Kit.thumb(pic, 80))
	var c2 := Kit.vbox(3)
	grow(c2)
	c2.alignment = BoxContainer.ALIGNMENT_CENTER
	c2.add_child(lt(t, 25, Kit.NAVY))
	if val >= 0.0:
		var b := Bar.new(300, 22, Color("ffc21f"))
		b.value = val
		c2.add_child(b)
	c2.add_child(lt(sub, 19, INK, 340))
	h.add_child(c2)
	right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(right)
	p.add_child(h)
	v.add_child(p)


func price(t: String, ok: bool = true) -> Control:
	return Kit.button(t, Kit.GREEN if ok else Color("a9b4cc"), 24, 158, 70)


func build_menu() -> void:
	var u: Control = await map_at("golosinas", 30.0, Vector3(6, 0, 10))
	top(u)
	bubble(u, uv("golosinas"), "obra")
	var v := sheet(u, 520, "Construir")
	tabs(v, ["MEJORAR", "NUEVO", "ADORNOS"], 0)
	row(v, "b_golosinas", "Golosinas → Nivel 4", "12 min · 1 obrero trabajando", Kit.button("3 💎" if false else "TERMINAR", Color("8b3fd1"), 20, 158, 70), Kit.ORANGE, 0.6)
	row(v, "b_alimentacion", "Alimentación → Nivel 4", "2 productos y más almacén · 30 min", price("12.000"))
	row(v, "b_panaderia", "Panadería → Nivel 3", "Horno doble · 10 min", price("5.200"))
	row(v, "b_jugueteria", "Juguetería → Nivel 4", "Te faltan 1.620 monedas", price("26.000", false))
	row(v, "b_oficina", "Oficina → Nivel 5", "Antes: sube Alimentación al nivel 4", price("IR", true))
	await snap("o_build")


func stat(v: Control, t: String, a: float, b: float, txt: String, plus: String) -> void:
	var h := Kit.hbox(10)
	var l := lt(t, 23, Kit.NAVY)
	l.custom_minimum_size = Vector2(172, 0)
	h.add_child(l)
	var g := Control.new()
	g.custom_minimum_size = Vector2(290, 34)
	g.draw.connect(func() -> void:
		g.draw_style_box(Kit.sb(Color("d5dcea"), 15, Color.TRANSPARENT, 0, 0, 0), Rect2(0, 2, 290, 30))
		g.draw_style_box(Kit.sb(Color("7fe08a"), 15, Color.TRANSPARENT, 0, 0, 0), Rect2(0, 2, 290 * b, 30))
		g.draw_style_box(Kit.sb(Color("2f9a4a"), 15, Color.TRANSPARENT, 0, 0, 0), Rect2(0, 2, 290 * a, 30)))
	Kit.place(g, Kit.text(txt, 20, Kit.WHITE, 6), Vector2(0, 2), Vector2(290, 30))
	h.add_child(g)
	h.add_child(Kit.text(plus, 24, Color("2a8a3a")))
	v.add_child(h)


func confirm() -> void:
	var u: Control = await map_at("alimentacion", 26.0, Vector3(5, 0, 9))
	top(u)
	var v := sheet(u, 420, "Alimentación → Nivel 4")
	var h := Kit.hbox(10)
	for k: int in [3, 4]:
		var pn := Kit.panel(Color("dfe6f2") if k == 3 else Color("d9f3d6"), 20, 0, 6, Color("b9c3d8") if k == 3 else Kit.GREEN, 4)
		pn.add_child(Kit.thumb_build(func(root: Node3D) -> void: FactoryLevels.model(root, "alimentacion", 8.0, 6.0, k), 230, -0.7, 32.0, 1.25))
		h.add_child(pn)
		if k == 3:
			h.add_child(Kit.text("▶", 44, Kit.ORANGE))
	v.add_child(h)
	stat(v, "Producción", 0.45, 0.6, "13 por minuto", "+4")
	stat(v, "Almacén", 0.5, 0.62, "120 unidades", "+30")
	stat(v, "Puestos", 0.4, 0.6, "8", "+4")
	var nw := Kit.panel(Color("fff3c4"), 18, 0, 10, Color("ffb400"), 3)
	var nh := Kit.hbox(12)
	nh.add_child(Kit.text("NUEVO", 24, Color("c25b00")))
	nh.add_child(Kit.thumb("p_conserva", 60))
	nh.add_child(Kit.thumb("p_batido", 60))
	nh.add_child(Kit.text("2 productos y un muelle", 23, Kit.NAVY))
	nw.add_child(nh)
	v.add_child(nw)
	var b := Kit.button("MEJORAR · 12.000 · 30 min", Kit.GREEN, 31, 640, 104)
	v.add_child(b)
	v.add_child(Kit.text("Usa 1 de tus 2 obreros. La fábrica sigue abierta.", 20, INK))
	await snap("o_confirm")


# ---------------------------------------------------------------- 5 oficina, misiones, perfil
func office() -> void:
	var u: Control = await map_at("centro", 34.0, Vector3(4, 0, 12))
	top(u)
	var v := sheet(u, 470, "Oficina central · Nivel 4")
	v.add_child(lt("Es la única llave del juego: su nivel abre todo lo demás.", 22, INK, 640))
	var lv := Kit.hbox(8)
	for i: int in range(1, 9):
		var on: bool = i <= 4
		var pn := Kit.panel(Kit.GREEN if on else (Kit.ORANGE if i == 5 else Color("c9d1e2")), 16, 4, 6)
		grow(pn)
		pn.add_child(Kit.text(str(i), 28, Kit.WHITE, 5))
		lv.add_child(pn)
	v.add_child(lv)
	v.add_child(lt("AL SUBIR A NIVEL 5 SE ABRE", 22, Color("c25b00")))
	var g := Kit.hbox(10)
	for e: Array in [["b_reciclaje", "Reciclaje"], ["b_floristeria", "Flores"], ["worker_idle", "3.er obrero"], ["=5", "Fábricas al 5"]]:
		var pn := Kit.panel(Color("fff3c4"), 18, 4, 8, Color("ffb400"), 3)
		grow(pn)
		var pv := Kit.vbox(2)
		var cc := CenterContainer.new()
		var tex: Texture2D = Kit.icon_texture(e[0]) if str(e[0]).begins_with("b_") else null
		cc.add_child(Kit._icon_rect(88, tex) if tex != null else (Kit.text("Nv 5", 40, Kit.GREEN, 8) if str(e[0]).begins_with("=") else Kit.thumb(e[0], 88)))
		cc.custom_minimum_size = Vector2(0, 90)
		pv.add_child(cc)
		pv.add_child(Kit.text(e[1], 19, Kit.NAVY))
		pn.add_child(pv)
		g.add_child(pn)
	v.add_child(g)
	v.add_child(lt("TE FALTA", 22, Color("c25b00")))
	for e: Array in [["Alimentación a nivel 4", false], ["Golosinas a nivel 4 · en obras, 12 min", null], ["30 pedidos enviados · llevas 34", true]]:
		var r := Kit.hbox(12)
		r.add_child(Kit.text("✔" if e[1] == true else "●", 28, Kit.GREEN if e[1] == true else Color("d9780f")))
		var l := lt(e[0], 24, Kit.NAVY)
		grow(l)
		r.add_child(l)
		if e[1] == false:
			r.add_child(Kit.button("IR", Kit.BLUE, 24, 110, 54))
		v.add_child(r)
	v.add_child(price("MEJORAR · 20.000", false))
	await snap("o_office")


func book() -> void:
	var u: Control = await map_at("centro", 34.0, Vector3(4, 0, 12))
	top(u)
	var v := sheet(u, 330, "Misiones")
	tabs(v, ["HOY", "HISTORIA", "PASE", "LOGROS"], 0)
	var k := Kit.panel(Color("e4577f").lightened(0.7), 20, 4, 10, Color("e4577f"), 3)
	var kh := Kit.hbox(12)
	kh.add_child(Kit.thumb("xmas_tree", 78))
	var kv := Kit.vbox(4)
	grow(kv)
	kv.add_child(lt("Pase de Navidad · paso 7 de 20", 24, Kit.NAVY))
	var pb := Bar.new(400, 26, Color("ffc21f"))
	pb.value = 0.6
	kv.add_child(pb)
	kv.add_child(lt("Todo lo que hagas aquí suma puntos", 19, INK))
	kh.add_child(kv)
	k.add_child(kh)
	v.add_child(k)
	row(v, "c_carmen", "Envía 3 pedidos", "2 de 3 · 150 monedas y 1 gema", Kit.button("IR", Kit.BLUE, 24, 140, 66), Kit.BLUE, 0.66)
	row(v, "trophy", "Reto del día", "Línea de envasado · 3 gemas", Kit.button("ENTRAR", Kit.ORANGE, 22, 140, 66), Kit.ORANGE)
	row(v, "box", "Fabrica 120 productos", "120 de 120", Kit.button("COBRAR", Kit.GREEN, 22, 140, 66), Kit.GREEN, 1.0)
	row(v, "gift", "Evento: Reyes Magos", "Empieza cuando quieras · 20 min", Kit.button("ENTRAR", Kit.ORANGE, 22, 140, 66), Kit.ORANGE)
	await snap("o_book")


func profile() -> void:
	var u: Control = await map_at("centro", 34.0, Vector3(4, 0, 12))
	top(u)
	var v := sheet(u, 330, "Tu empresa")
	tabs(v, ["CUENTAS", "RÉCORDS", "AJUSTES"], 2)
	for e: Array in [["SONIDO", [["Música", true], ["Efectos", true], ["Vibración", false]]], ["PANTALLA", [["Texto grande", false], ["Símbolos", false], ["Zurdos", false]]]]:
		v.add_child(lt(e[0], 22, Color("c25b00")))
		var g := Kit.hbox(10)
		for o: Array in e[1]:
			var p := Kit.panel(Kit.WHITE, 18, 4, 10, Kit.GREEN if o[1] else Color("c9d1e2"), 3)
			grow(p)
			var pv := Kit.vbox(6)
			pv.add_child(Kit.text(o[0], 21, Kit.NAVY))
			var sw := Control.new()
			sw.custom_minimum_size = Vector2(180, 44)
			var on: bool = o[1]
			sw.draw.connect(func() -> void:
				sw.draw_style_box(Kit.sb(Kit.GREEN if on else Color("a9b4cc"), 21, Color.TRANSPARENT, 0, 0, 0), Rect2(46, 1, 88, 42))
				sw.draw_circle(Vector2(112 if on else 68, 22), 17, Color.WHITE))
			pv.add_child(sw)
			p.add_child(pv)
			g.add_child(p)
		v.add_child(g)
	v.add_child(lt("GRÁFICOS", 22, Color("c25b00")))
	tabs(v, ["AUTOMÁTICO", "BAJO", "MEDIO", "ALTO"], 0)
	v.add_child(lt("AYUDA", 22, Color("c25b00")))
	var h := Kit.hbox(10)
	for t: String in ["REPETIR TUTORIAL", "GUÍA DE BURBUJAS"]:
		var b := Kit.button(t, Kit.BLUE, 22, 0, 70)
		grow(b)
		h.add_child(b)
	v.add_child(h)
	v.add_child(Kit.text("El modo pruebas solo sale en tu versión, no en la pública", 19, INK))
	await snap("o_profile")
