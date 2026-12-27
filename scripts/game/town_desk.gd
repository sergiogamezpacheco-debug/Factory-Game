class_name TownDesk
extends Control
## Botones de la izquierda del mapa (misiones y evento), libro de misiones, diálogos, obras y estrenos.

var ms: MapScreen
var company: Company
var box: VBoxContainer
var _sig: String = ""
## Misión que ya se ha presentado sola en esta sesión.
static var _shown: int = -1


func setup(m: MapScreen) -> void:
	ms = m
	company = m.company
	name = "TownDesk"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	box = Kit.vbox(24)
	box.alignment = BoxContainer.ALIGNMENT_BEGIN
	Kit.place(self, box, Vector2(14, 158))
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(update)
	add_child(t)
	update()
	auto.call_deferred()


## En las pruebas automáticas nada sale solo (salvo SF_STORY=1).
func _quiet() -> bool:
	return App.in_test() and OS.get_environment("SF_STORY") != "1"


func free_to_talk() -> bool:
	if ms.placing != "" or not ms.ui.is_visible_in_tree() or company.tutorial < 99:
		return false
	for c: Node in ms.ui.get_children():
		if c.is_in_group("modal") and not c.is_queued_for_deletion():
			return false
	return true


## Lo que sale solo: primero el estreno de una obra, luego la misión terminada o nueva.
func auto() -> void:
	if _quiet() or not is_inside_tree() or not free_to_talk():
		return
	if not company.premieres.is_empty():
		premiere()
		return
	var m: Dictionary = Story.current(company)
	if m.is_empty() or not company.has_factory():
		return
	var i: int = int(company.story.get("i", 0)) * 2 + (1 if Story.ready(company) else 0)
	if i != _shown and (Story.ready(company) or not Story.accepted(company)):
		_shown = i
		open_story()


func update() -> void:
	auto()
	var on: Dictionary = Events.active(company)
	var ev: bool = not on.is_empty() or Events.wait_left(company) <= 0.0 and not (Events.offer(company).is_empty() and Events.missing(company).is_empty())
	var et: String = "%d/%d" % [Events.progress(company), int(on["target"])] if not on.is_empty() else "!"
	var sig: String = "%s|%d|%s|%s|%s" % [ms.placing, waiting(), str(ev), et, str(company.has_factory())]
	if sig == _sig:
		return
	_sig = sig
	for c: Node in box.get_children():
		box.remove_child(c)
		c.queue_free()
	visible = ms.placing == "" and company.has_factory()
	var n: int = waiting()
	box.add_child(ms.round_btn("Goals", 104, "paper", Color("8b3fd1"), "MISIONES", str(n) if n > 0 else "", func() -> void: ms.open_goals()))
	if ev:
		box.add_child(ms.round_btn("Event", 104, "gift", Color("d6336c"), "EVENTO", et, func() -> void: ms.open_event()))


## Cosas que te esperan en el libro de misiones.
func waiting() -> int:
	var m: Dictionary = Story.current(company)
	return Goals.pending(company) + Pass.waiting(company) + (1 if not m.is_empty() and (Story.ready(company) or not Story.accepted(company)) else 0)


## Tarjetas de arriba del libro: la historia, el pase de la temporada y el reto del día.
func cards(col: VBoxContainer) -> void:
	var t: float = company.now()
	var tops: Array[String] = []
	for g: Array in [["food", "alimentación"], ["candy", "golosinas"], ["toys", "juguetes"], ["flowers", "flores"], ["home", "limpieza"], ["paper", "papelería"], ["fashion", "ropa"], ["tech", "tecnología"]]:
		if Seasons.multiplier(g[0], t) > 1.05:
			tops.append("%s ×%s" % [g[1], Biz.dec(Seasons.multiplier(g[0], t))])
	col.add_child(ms.left_text("%s%s" % [Seasons.name_at(t), " · se vende más: " + ", ".join(tops) if not tops.is_empty() else ""], 20, Color("d9480f"), 610))
	var m: Dictionary = Story.current(company)
	if not m.is_empty():
		var p: Dictionary = Story.person(str(m["who"]))
		var ready: bool = Story.ready(company)
		_card(col, "Story", str(p["model"]), "%s te necesita" % p["name"] if not Story.accepted(company) else "Encargo de %s" % p["name"], "%d de %d" % [Story.progress(company), int(m["target"])], float(Story.progress(company)) / maxf(1.0, float(m["target"])), "COBRAR" if ready else "VER", Kit.GREEN if ready else Kit.BLUE, open_story)
	var s: Dictionary = Pass.season(t)
	if not s.is_empty():
		var w: int = Pass.waiting(company)
		_card(col, "Pass", str(s["hero"]), "Pase de temporada", "%d premio%s por recoger" % [w, "" if w == 1 else "s"] if w > 0 else "Todo lo que haces suma puntos", -1.0, "COBRAR" if w > 0 else "VER", Kit.GREEN if w > 0 else Kit.BLUE, func() -> void: ms.app.show_pass())
	_card(col, "Nav4", "trophy", "Reto del día y práctica", "La misma partida para todos", -1.0, "ENTRAR", Kit.ORANGE, func() -> void: ms.app.show_lab())


func _card(col: VBoxContainer, n: String, pic: String, t: String, sub: String, v: float, bt: String, bc: Color, cb: Callable) -> void:
	var p := Kit.panel(Kit.WHITE, 18, 4, 8, bc, 3)
	var r := Kit.hbox(12)
	r.add_child(Kit.icon("trophy", 62) if pic == "trophy" else Kit.thumb(pic, 66))
	var b := Kit.vbox(3)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_child(ms.left_text(t, 22, Kit.NAVY, 0, true))
	if v >= 0.0:
		var bar := Bar.new(300, 18, Color("ffc21f"))
		bar.value = clampf(v, 0.0, 1.0)
		b.add_child(bar)
	b.add_child(ms.left_text(sub, 18, Color("5a648c"), 0, true))
	r.add_child(b)
	var k := Kit.button(bt, bc, 20, 140, 60)
	k.name = n
	k.pressed.connect(cb)
	r.add_child(k)
	p.add_child(r)
	col.add_child(p)


# ---------------------------------------------------------------- personajes
## Diálogo a pantalla completa: el personaje a un lado y su bocadillo.
func _dialog(who: String, text: String, happy: bool = false) -> VBoxContainer:
	Kit.close_modals(ms.ui)
	Sfx.play("whoosh")
	var p: Dictionary = Story.person(who)
	var sh := ColorRect.new()
	sh.name = "Modal"
	sh.add_to_group("modal")
	sh.color = Color(0.06, 0.09, 0.2, 0.45)
	sh.set_anchors_preset(Control.PRESET_FULL_RECT)
	sh.mouse_filter = Control.MOUSE_FILTER_STOP
	ms.ui.add_child(sh)
	var h: float = ms.screen_h()
	var pic := Kit.thumb_live(str(p["model"]) + ("_cheer" if happy else ""), 460, 0.25, 8.0, 1.05)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Kit.place(sh, pic, Vector2(-420, h - 780), Vector2(460, 460))
	pic.create_tween().tween_property(pic, "position:x", -70.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var card := Kit.panel(Kit.CREAM, 30, 8, 20, Kit.ORANGE, 4)
	card.name = "Dialog"
	var col := Kit.vbox(14)
	var l := ms.left_text(text, 27, Kit.NAVY, 620)
	l.visible_ratio = 0.0
	l.create_tween().tween_property(l, "visible_ratio", 1.0, minf(1.2, text.length() * 0.012))
	col.add_child(l)
	card.add_child(col)
	Kit.place(sh, card, Vector2(24, 0), Vector2(672, 0))
	var tag := Kit.panel(Color(str(p["color"])), 18, 5, 8, Color.WHITE, 4)
	tag.add_child(Kit.text("%s · %s" % [str(p["name"]).to_upper(), p["role"]], 25, Kit.WHITE, 7))
	sh.add_child(tag)
	var fit := func() -> void:
		if not is_instance_valid(card) or not card.is_inside_tree():
			return
		card.reset_size()
		card.position.y = h - 24.0 - card.size.y
		tag.reset_size()
		tag.position = Vector2(300, card.position.y - 40.0)
		pic.position.y = card.position.y - 390.0
	card.minimum_size_changed.connect(func() -> void: fit.call_deferred())
	fit.call_deferred()
	return col


func _prize_row(m: Dictionary, prog: String) -> Control:
	var r := Kit.hbox(12)
	r.add_child(Kit.thumb(str(m["model"]), 64))
	r.add_child(Kit.text(prog, 28, Color("c25b00")))
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(50, 1)
	r.add_child(sp)
	r.add_child(Kit.icon("coin", 44))
	r.add_child(Kit.text("+%s" % Screen.fmt(int(m["coins"])), 30, Color("d97a00")))
	if int(m["gems"]) > 0:
		r.add_child(Kit.icon("gem", 40))
		r.add_child(Kit.text("+%d" % int(m["gems"]), 30, Color("8b3fd1")))
	return r


func open_story() -> void:
	var m: Dictionary = Story.current(company)
	if m.is_empty():
		ms.app.show_people()
		return
	var ready: bool = Story.ready(company)
	var on: bool = Story.accepted(company)
	var col: VBoxContainer = _dialog(str(m["who"]), str(m["done"]) if ready else str(m["text"]), ready)
	col.add_child(_prize_row(m, "%d / %d" % [Story.progress(company), int(m["target"])]))
	var own: String = str(m.get("own", ""))
	if own != "" and not on and not company.unlocked(own):
		col.add_child(Kit.text("Se abre en el nivel %d" % int(m["level"]), 20, Color("5a648c")))
	var br := Kit.hbox(14)
	var who := Kit.button("GENTE" if on else "AHORA NO", Color("8d98b8"), 22, 200, 76)
	who.name = "StoryLater"
	who.pressed.connect(func() -> void:
		if on:
			ms.app.show_people()
		else:
			Kit.close_modals(ms.ui))
	br.add_child(who)
	var go := Kit.button("¡COBRAR!" if ready else ("A POR ELLO" if on else "¡VAMOS!"), Kit.GREEN, 30, 380, 76)
	go.name = "StoryGo"
	go.pressed.connect(func() -> void:
		if ready:
			ms.coin_from = Vector2(360, ms.screen_h() - 300.0)
			Story.claim(company)
			Sfx.play("achievement")
			_shown = -1
		elif not on:
			Story.accept(company)
			Sfx.play("mission")
		Game.save()
		Kit.close_modals(ms.ui)
		update())
	br.add_child(go)
	col.add_child(br)


# ---------------------------------------------------------------- obras y estrenos
func _look_at(b: Dictionary, z: float, off: Vector3) -> void:
	ms.cam_target = ms.rect_center(company.brect(b)) + off
	ms.zoom = z
	ms._update_camera()
	ms.world.life.bubbles(false)


## Obra en marcha: cámara sobre el andamio, lo que falta y terminar con gemas.
func works(b: Dictionary, info_cb: Callable) -> void:
	Kit.close_modals(ms.ui)
	var f: Dictionary = b["factory"]
	_look_at(b, 21.0, Vector3(1.5, 0, 1.5))
	var o := Control.new()
	o.name = "Works"
	o.add_to_group("modal")
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	o.set_anchors_preset(Control.PRESET_FULL_RECT)
	ms.ui.add_child(o)
	o.tree_exiting.connect(func() -> void: ms.world.life.bubbles(true))
	var h: float = ms.screen_h()
	var rb := Kit.panel(Color("d9780f"), 24, 8, 8, Color.WHITE, 4)
	rb.add_child(Kit.text("¡EN OBRAS! NIVEL %d" % (int(f["level"]) + 1), 34, Kit.WHITE, 9, Color("6b3a05")))
	Kit.place(o, rb, Vector2(110, 176), Vector2(500, 0))
	var card := Kit.panel(Kit.CREAM, 28, 7, 14, Kit.ORANGE, 4)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var col := Kit.vbox(12)
	var r := Kit.hbox(12)
	r.add_child(Kit.thumb("c_paco", 92))
	var v := Kit.vbox(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := ms.left_text("", 23, Kit.NAVY, 500)
	v.add_child(t)
	var bar := Bar.new(500, 32, Color("ffc21f"))
	v.add_child(bar)
	r.add_child(v)
	r.add_child(Kit.close_x(func() -> void: Kit.close_modals(ms.ui)))
	col.add_child(r)
	var br := Kit.hbox(12)
	var en := Kit.button("ENTRAR", Kit.ORANGE, 24, 200, 80)
	en.name = "Enter"
	en.pressed.connect(func() -> void: ms.app.show_factory(int(b["uid"])))
	br.add_child(en)
	var now := Kit.button("", Color("8b3fd1"), 23, 370, 80)
	now.name = "FinishNow"
	now.pressed.connect(func() -> void:
		if Plant.speedup(company, f):
			Sfx.play("build")
			Kit.close_modals(ms.ui)
			premiere())
	br.add_child(now)
	var ib := Kit.button("i", Kit.BLUE, 28, 64, 80)
	ib.name = "Info"
	ib.pressed.connect(info_cb)
	br.add_child(ib)
	col.add_child(br)
	card.add_child(col)
	Kit.place(o, card, Vector2(18, h - 250), Vector2(684, 0))
	var total: float = maxf(1.0, Plant.build_seconds(company, f))
	var tick := func() -> void:
		if not Plant.building(f):
			Kit.close_modals(ms.ui)
			return
		var left: float = Plant.build_left(company, f)
		t.text = "Paco y su equipo: faltan %s" % Plant.clock(left)
		bar.value = clampf(1.0 - left / total, 0.02, 1.0)
		var gm: int = Plant.speedup_gems(company, f)
		now.text = "TERMINAR YA · %d GEMA%s" % [gm, "" if gm == 1 else "S"]
		now.disabled = company.gems < Plant.speedup_gems(company, f)
	tick.call()
	var tm := Timer.new()
	tm.wait_time = 0.5
	tm.autostart = true
	tm.timeout.connect(tick)
	o.add_child(tm)


## Obra terminada: confeti, antes y después, y qué trae el nivel.
func premiere() -> void:
	if company.premieres.is_empty():
		return
	var e: Dictionary = company.premieres.pop_front()
	var b: Dictionary = company.factory_by_uid(int(e["uid"]))
	if b.is_empty() or not b.has("factory"):
		return
	Kit.close_modals(ms.ui)
	ms.world.redraw("estreno")
	var lv: int = int(e["level"])
	var id: String = str(b["kind"])
	_look_at(b, 20.0, Vector3(3.0, 0, 4.5))
	# La ficha de obras se cierra en este mismo instante y volvería a enseñar las burbujas
	get_tree().create_timer(0.05).timeout.connect(func() -> void: ms.world.life.bubbles(false))
	var o := ColorRect.new()
	o.name = "Modal"
	o.add_to_group("modal")
	o.color = Color(0.06, 0.09, 0.2, 0.12)
	o.set_anchors_preset(Control.PRESET_FULL_RECT)
	o.mouse_filter = Control.MOUSE_FILTER_STOP
	ms.ui.add_child(o)
	o.tree_exiting.connect(func() -> void: ms.world.life.bubbles(true))
	var ts: Node = ms.ui.get_node_or_null("Toasts")
	if ts != null:
		ts.queue_free()
		ms.ui.remove_child(ts)
	var cf := Confetti.new()
	o.add_child(cf)
	Sfx.play("achievement")
	Sfx.vibrate(60)
	var rb := Kit.panel(Kit.GREEN, 24, 8, 8, Color.WHITE, 4)
	rb.add_child(Kit.text("¡NIVEL %d!" % lv, 46, Kit.WHITE, 10, Color("14501f")))
	Kit.place(o, rb, Vector2(170, 130), Vector2(380, 0))
	rb.pivot_offset = Vector2(190, 40)
	rb.scale = Vector2.ZERO
	rb.create_tween().tween_property(rb, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var card := Kit.panel(Kit.CREAM, 30, 8, 16, Kit.ORANGE, 4)
	var v := Kit.vbox(10)
	var h := Kit.hbox(10)
	for k: int in [lv - 1, lv]:
		var old: bool = k < lv
		var pn := Kit.panel(Color("dfe6f2") if old else Color("d9f3d6"), 20, 0, 8, Color("b9c3d8") if old else Kit.GREEN, 4)
		var pv := Kit.vbox(0)
		pv.add_child(Kit.text("%s · Nv %d" % ["ANTES" if old else "AHORA", k], 21, Kit.NAVY))
		pv.add_child(Kit.thumb_build(func(root: Node3D) -> void: FactoryLevels.model(root, id, 8.0, 6.0, k), 250, -0.7, 32.0, 1.25))
		pn.add_child(pv)
		h.add_child(pn)
		if old:
			h.add_child(Kit.text("▶", 40, Kit.ORANGE))
	v.add_child(h)
	var def: Dictionary = Perks.level_def(id, lv)
	var tx := Kit.text("%s: %s" % [def["name"], str(def["adds"]).trim_suffix(".")], 23, Color("2a8a3a"))
	tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tx.custom_minimum_size = Vector2(620, 0)
	v.add_child(tx)
	var r := Kit.hbox(12)
	var later := Kit.button("SEGUIR", Color("8d98b8"), 22, 180, 80)
	later.name = "PremiereClose"
	later.pressed.connect(func() -> void: Kit.close_modals(ms.ui))
	r.add_child(later)
	var go := Kit.button("ENTRAR A VERLA", Kit.ORANGE, 27, 400, 80)
	go.name = "PremiereEnter"
	go.pressed.connect(func() -> void: ms.app.show_factory(int(b["uid"])))
	r.add_child(go)
	v.add_child(r)
	card.add_child(v)
	Kit.place(o, card, Vector2(20, 0), Vector2(680, 0))
	card.reset_size()
	card.position.y = ms.screen_h() - 24.0 - card.get_combined_minimum_size().y


## Papelitos que caen por toda la pantalla.
class Confetti:
	extends Control
	var bits: Array[Dictionary] = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		for i: int in 90:
			bits.append({"p": Vector2(randf() * 720.0, randf_range(-700.0, 60.0)), "a": randf() * TAU, "v": randf_range(170.0, 330.0), "c": [Color("ffcf2e"), Color("ff5f8f"), Color("4aa8ff"), Color("6fdc5a")][i % 4]})

	func _process(delta: float) -> void:
		var alive: bool = false
		for b: Dictionary in bits:
			b["a"] = float(b["a"]) + delta * 4.0
			b["p"] = (b["p"] as Vector2) + Vector2(sin(float(b["a"])) * 40.0, float(b["v"])) * delta
			alive = alive or (b["p"] as Vector2).y < size.y + 20.0
		queue_redraw()
		set_process(alive)

	func _draw() -> void:
		for b: Dictionary in bits:
			draw_set_transform(b["p"], float(b["a"]), Vector2(1.0, 0.35 + 0.65 * absf(cos(float(b["a"]) * 1.3))))
			draw_rect(Rect2(-8, -5, 16, 10), b["c"])
