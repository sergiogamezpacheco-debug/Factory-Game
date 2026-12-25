class_name RailScreen
extends Screen
## Terminal de tren y puerto seco: maqueta según el nivel, estado del tren, puestos de trabajo,
## compras a granel, mejoras sueltas y mejora de nivel.

const EXPLAIN: Dictionary = {
	"agujas": "Cambia la aguja para que cada vagón entre en la vía de su color.",
	"portico": "Descarga lo comprado a granel y sube al tren los envíos de tus fábricas.",
	"vagones": "Reparte el peso en el vagón. Si nadie lo hace, un 6 % de la carga llega dañada.",
	"aduana": "Compara la documentación con el contenedor. Sin revisar, los envíos internacionales pueden llevar multa.",
}

var uid: int = -1
var open_panel: String = ""
var b: Dictionary
var r: Dictionary
var rig: OrthoRig
const SHORT: Dictionary = {"agujas": "AGUJAS", "portico": "DESCARGA", "vagones": "VAGONES", "aduana": "ADUANA"}

var root: Node3D
var train: Node3D
var cards_box: Control
var _t: float = 0.0


func title() -> String:
	return "TERMINAL"


func build() -> void:
	b = company.factory_by_uid(uid)
	r = b["rail"]
	Kit.world(self, Color("bfe3f7"), Color("e3ecff"), Vector3(-55, -40, 0))
	MapLife.follow_clock(self)
	root = Node3D.new()
	add_child(root)
	root.rotation.y = PI
	Build.slab(root, Vector3(120, 0.2, 80), Vector3(0, -0.22, 0), Color("88cf62"))
	Build.slab(root, Vector3(120, 0.06, 4.0), Vector3(0, -0.02, 6.2), Color("5f6678"))
	for i: int in 30:
		Build.slab(root, Vector3(1.4, 0.02, 0.14), Vector3(-58.0 + i * 4.0, 0.05, 6.2), Color("ffffff"))
	RailArt.track(root, -58.0, 58.0, -5.0)
	for i: int in 14:
		Kit.m3("tree", root, Vector3(-30.0 + i * 4.6, -0.02, 10.5 + (i % 3) * 1.4), 1.0, i)
	RailArt.terminal(root, Vector2(36, 8), int(r["level"]))
	train = RailArt.train(self, [3, 3, 4, 5, 6, 7][int(r["level"])], int(r["level"]) >= 5)
	rig = OrthoRig.new(self, Vector3(-2, 0, 0), 26.0)
	cam = rig.cam
	cam.v_offset = -1.5
	rig.zmin = 14.0
	rig.zmax = 44.0
	rig.bounds = Rect2(-18, -6, 36, 12)
	rig.on_change = _layout_cards
	top_bar()
	head_card("%s · Nivel %d" % [Railway.level_def(r)["name"], int(r["level"])], "", Color("8a5a2b"), _open_info, open_upgrade)
	cards_box = Control.new()
	cards_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(cards_box)
	nav(-1)
	if open_panel == "upgrade":
		open_upgrade.call_deferred()


func refresh() -> void:
	super.refresh()
	if cards_box == null:
		return
	for c: Node in cards_box.get_children():
		cards_box.remove_child(c)
		c.queue_free()
	for s: String in Railway.SECTIONS:
		cards_box.add_child(_section_card(s))
	_layout_cards()
	_foot()
	_info()


## Cada ficha sobre su zona de la terminal.
func _layout_cards() -> void:
	if cards_box == null or root == null:
		return
	var y1: float = screen_h() - 372.0 - 180.0
	var at: Dictionary = {"agujas": Vector3(9.0, 0, -5.0), "portico": Vector3(0.0, 2.5, -2.0), "vagones": Vector3(-7.5, 0, -4.0), "aduana": Vector3(-6.0, 0, 6.0)}
	for c: Node in cards_box.get_children():
		var card := c as Control
		var q: Vector2 = sp(root.to_global(at[str(card.name).trim_prefix("Card_")]))
		card.position = Vector2(clampf(q.x - 75.0, 4.0, 566.0), clampf(q.y - 56.0, 236.0, y1))
	spread_chips(cards_box, 236.0, y1)


func _foot() -> void:
	var n: int = Harbor.boxes_in(r["orders"])
	var btns: Array = [["Bulk", "A GRANEL", Color("c98a2c"), open_bulk, true], ["Modules", "EQUIPAR", Color("8b3fd1"), open_modules, true]]
	if int(r["level"]) >= Railway.MAX_LEVEL:
		btns.append(["CallTrain", "LLAMAR · %d" % int(Railway.cfg()["call_cost"]), Kit.BLUE, func() -> void: Railway.call_train(company, r), Railway.call_block(company, r) == ""])
	for s: String in Railway.SECTIONS:
		if int(r["level"]) >= int(Railway.section_def(s)["level"]) and Railway.play_block(company, s) == "":
			btns.append(["PlayNow", "ENTRAR", Kit.ORANGE, open_section.bind(s), true])
			break
	var travelling: int = (r["voyages"] as Array).filter(func(v: Dictionary) -> bool: return float(v["eta"]) > 0.0).size()
	var sub: String = "%d de %d cajas · %d envíos listos · %d en ruta" % [n, Railway.capacity(r), Railway.ready_orders(company).size(), travelling]
	var wt: int = Railway.waiting(company, r).size()
	if wt > 0:
		sub += " · %d contenedores del barco" % wt
	foot_card("container_green", "Próximo tren", sub, float(n) / float(Railway.capacity(r)), Color("8a5a2b"), btns)


func _open_info() -> void:
	var parts: Array = [["Cómo funciona", "1. Compra a granel (20 cajas).\n2. Cuando llegue el tren, desvíalo a la vía de carga.\n3. Descarga y carga los contenedores: los camiones hacen el resto."]]
	for s: String in Railway.SECTIONS:
		parts.append([str(Railway.section_def(s)["name"]) + ("" if int(r["level"]) >= int(Railway.section_def(s)["level"]) else " · nivel %d" % int(Railway.section_def(s)["level"])), str(EXPLAIN[s])])
	info_window("La terminal", parts)


func _hired(s: String) -> int:
	var n: int = 0
	for pu: Dictionary in r["sections"][s]:
		n += 0 if (pu["worker"] as Dictionary).is_empty() else 1
	return n


func _section_card(s: String) -> Control:
	var need: int = int(Railway.section_def(s)["level"])
	var locked: bool = int(r["level"]) < need
	var playable: bool = not locked and Railway.play_block(company, s) == ""
	var hired: int = _hired(s)
	var col: Color = Color("8d98b8") if locked else (Kit.ORANGE if playable else (Kit.GREEN if hired > 0 else Color("8a5a2b")))
	var left: int = Railway.containers(company).size() if s == "portico" and str(r["state"]) == "anden" else 0
	var sub: String = "Nivel %d" % need if locked else ("¡Te espera!" if playable else ("%d/%d trabajando" % [hired, (r["sections"][s] as Array).size()] if hired > 0 else "Contratar"))
	var pic: String = {"agujas": "container_blue", "portico": "container_green", "vagones": "crate"}.get(s, "paper")
	var c := round_chip("Card_" + s, pic, col, 0.7 if playable else (1.0 if hired > 0 else 0.0), str(left) if left > 0 else "", str(SHORT[s]), sub, _open_info if locked else open_section.bind(s), playable)
	if locked:
		c.modulate = Color(0.8, 0.84, 0.94, 0.92)
	return c


func _state_text() -> String:
	match str(r["state"]):
		"viaje":
			return "Próximo tren en %s" % Plant.clock(maxf(0.0, float(r["eta"]) - company.now()))
		"agujas":
			return "¡El tren espera! Entra solo en %d s" % int(maxf(0.0, float(Railway.cfg()["auto_switch_seconds"]) - float(r["auto_t"])))
	return "Tren en el andén · %d por mover" % Railway.containers(company).size()


func _info() -> void:
	if head_sub == null:
		return
	head_sub.text = "Obra: nivel %d en %s" % [int(r["level"]) + 1, Plant.clock(maxf(0.0, float(r["build_until"]) - company.now()))] if Railway.building(r) else _state_text()


func _process(delta: float) -> void:
	if train == null:
		return
	_t += delta
	var target: float = 60.0
	match str(r["state"]):
		"agujas":
			target = 20.0
		"anden":
			target = -4.0
	var z: float = 3.0 if str(r["state"]) == "anden" else 5.0
	train.position = Vector3(lerpf(train.position.x if _t > 0.1 else target, target, minf(1.0, delta * 1.2)), 0, lerpf(train.position.z if _t > 0.1 else z, z, minf(1.0, delta)))
	if int(_t * 2.0) != int((_t - delta) * 2.0):
		_info()


func _unhandled_input(e: InputEvent) -> void:
	rig.input(e)


# ---------------------------------------------------------------- ventanas
static func game_for(s: String) -> Script:
	match s:
		"agujas":
			return SwitchScreen
		"portico":
			return PorticoScreen
		"vagones":
			return WagonScreen
	return CustomsScreen


func _wrap(t: String, size: int, col: Color) -> Label:
	var l := Kit.text(t, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(600, 0)
	return l


func open_section(s: String) -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, str(Railway.section_def(s)["name"]))
	col.add_child(_wrap(EXPLAIN[s], 20, Color("5a648c")))
	var list: Array = r["sections"][s]
	for i: int in list.size():
		var wk: Dictionary = list[i]["worker"]
		var pn := Kit.panel(Color("f3f6fb"), 14, 3, 8)
		var row := Kit.hbox(10)
		row.add_child(Kit.icon("person_empty" if wk.is_empty() else "person", 40))
		var l := Kit.text("Puesto %d libre" % (i + 1) if wk.is_empty() else "%s · vel. ×%.2f" % [wk["name"], float(wk["speed"])], 20, Kit.NAVY)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var idx: int = i
		if wk.is_empty():
			var h := Kit.button("CONTRATAR", Kit.GREEN, 18, 160, 54)
			h.name = "Hire_%s_%d" % [s, i]
			h.pressed.connect(func() -> void: open_agency(s, idx))
			row.add_child(h)
		else:
			var fb := Kit.button("DESPEDIR", Kit.RED, 16, 130, 50)
			fb.pressed.connect(func() -> void:
				company.fire(r, s, idx)
				open_section(s))
			row.add_child(fb)
		pn.add_child(row)
		col.add_child(pn)
	var why: String = Railway.play_block(company, s)
	if why != "":
		col.add_child(_wrap("⛔ " + why, 19, Kit.RED))
	var actions := Kit.hbox(12)
	var play := Kit.button("ENTRAR", Kit.ORANGE, 26, 200, 76)
	play.name = "Play"
	play.disabled = why != ""
	play.pressed.connect(func() -> void: app.show_minigame(game_for(s), uid))
	actions.add_child(play)
	col.add_child(actions)


func open_agency(s: String, i: int) -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Agencia de empleo")
	var cands: Array[Dictionary] = company.candidates()
	for n: int in cands.size():
		var c: Dictionary = cands[n]
		var pn := Kit.panel(Kit.WHITE, 16, 4, 10)
		var row := Kit.hbox(10)
		row.add_child(Kit.thumb("worker_idle", 56))
		var info := Kit.vbox(2)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(Kit.text(str(c["name"]), 24, Kit.NAVY))
		info.add_child(Kit.attr("Velocidad", (float(c["speed"]) - 0.6) / 0.8, Kit.BLUE, "×%.2f" % float(c["speed"]), 110, 130, 70))
		info.add_child(Kit.text("Sueldo %.1f monedas/min" % float(c["salary"]), 18, Kit.NAVY))
		row.add_child(info)
		var h := Kit.button("CONTRATAR\n%d" % int(c["hire"]), Kit.GREEN, 18, 140, 76)
		h.name = "Cand%d" % n
		h.disabled = company.coins < int(c["hire"])
		h.pressed.connect(func() -> void:
			company.hire(r, s, i, c)
			open_section(s))
		row.add_child(h)
		pn.add_child(row)
		col.add_child(pn)


func open_bulk() -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Comprar a granel")
	col.add_child(_wrap("Lotes de 20 cajas un %d %% más baratos. Llegan con el próximo tren y un camión los lleva a la fábrica." % int(round(float(Railway.level_def(r)["discount"]) * 100.0)), 19, Color("5a648c")))
	for fb: Dictionary in company.factories():
		var f: Dictionary = fb["factory"]
		var pn := Kit.panel(Kit.WHITE, 16, 4, 8)
		var row := Kit.hbox(10)
		var v := Kit.vbox(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(Kit.text(str(company.ftype(f)["name"]), 22, Kit.NAVY))
		var why: String = Railway.import_block(company, f)
		v.add_child(Kit.text("Almacén %d/%d" % [Perks.stored(company, f), Perks.storage(f)] if why == "" else why, 16, Color("5a648c") if why == "" else Kit.RED))
		row.add_child(v)
		var h := Kit.button("20 CAJAS\n%s" % fmt(Railway.import_quote(company, f)), Color("c98a2c"), 18, 170, 72)
		h.name = "Bulk_%d" % int(fb["uid"])
		h.disabled = why != ""
		h.pressed.connect(func() -> void:
			var res: Dictionary = Railway.buy_import(company, f, int(fb["uid"]))
			if not bool(res["ok"]):
				toast(str(res["reason"]))
			open_bulk())
		row.add_child(h)
		pn.add_child(row)
		col.add_child(pn)
	if company.factories().is_empty():
		col.add_child(Kit.text("Todavía no tienes fábricas", 20, Kit.NAVY))


func open_modules() -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Equipar la terminal")
	col.add_child(_wrap("Ninguna mejora puede superar el nivel de la terminal.", 18, Color("5a648c")))
	for m: Dictionary in Railway.cfg()["modules"]:
		var id: String = str(m["id"])
		var why: String = Railway.module_block(company, r, id)
		var pn := Kit.panel(Kit.WHITE, 16, 4, 8)
		var row := Kit.hbox(10)
		var v := Kit.vbox(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(Kit.text("%s · Nv %d" % [m["name"], Railway.module_level(r, id)], 21, Kit.NAVY))
		v.add_child(Kit.text(str(m["text"]), 15, Color("5a648c")))
		if why != "":
			v.add_child(Kit.text(why, 15, Color("a4552a")))
		row.add_child(v)
		var h := Kit.button("SUBIR\n%s" % fmt(Railway.module_cost(r, id)), Kit.GREEN, 17, 140, 70)
		h.name = "Module_" + id
		h.disabled = why != ""
		h.pressed.connect(func() -> void:
			Railway.upgrade_module(company, r, id)
			Sfx.play("build")
			open_modules())
		row.add_child(h)
		pn.add_child(row)
		col.add_child(pn)


func open_upgrade() -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Mejorar la terminal")
	col.add_child(Kit.text("Nivel %d · %s" % [int(r["level"]), Railway.level_def(r)["name"]], 24, Kit.NAVY))
	var row := Kit.hbox(12)
	if Railway.building(r):
		col.add_child(Kit.text("Obra en marcha: %s" % Plant.clock(maxf(0.0, float(r["build_until"]) - company.now())), 22, Color("c25b00")))
		var sp := Kit.button("ACELERAR · %d 💎" % Railway.speedup_gems(company, r), Color("8b3fd1"), 22, 300, 70)
		sp.name = "SpeedUp"
		sp.disabled = company.gems < Railway.speedup_gems(company, r)
		sp.pressed.connect(func() -> void:
			Railway.speedup(company, r)
			Sfx.play("build")
			app.show_rail(uid))
		row.add_child(sp)
	elif Railway.upgrade_cost(r) < 0:
		col.add_child(Kit.text("Nivel máximo", 22, Kit.NAVY))
	else:
		var nx: Dictionary = Railway.cfg()["levels"][int(r["level"])]
		for t: String in ["Nivel %d: %s" % [int(r["level"]) + 1, nx["name"]], str(nx["text"]), "%d cajas por tren · importación −%d %%" % [int(nx["capacity"]), int(round(float(nx["discount"]) * 100.0))], "Obra: %s" % Plant.clock(float(nx["build"]))]:
			col.add_child(_wrap("• " + t, 20, Kit.NAVY))
		var why: String = Railway.upgrade_block(company, r)
		if why != "":
			col.add_child(_wrap("✖ " + why, 19, Kit.RED))
		var up := Kit.button("MEJORAR · %s" % fmt(Railway.upgrade_cost(r)), Kit.GREEN, 24, 300, 70)
		up.name = "DoUpgrade"
		up.disabled = why != ""
		up.pressed.connect(func() -> void:
			Railway.upgrade(company, r)
			Sfx.play("build")
			Sfx.vibrate(40)
			app.show_rail(uid))
		row.add_child(up)
	col.add_child(row)
