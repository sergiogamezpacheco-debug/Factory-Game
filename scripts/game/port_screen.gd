class_name PortScreen
extends Screen
## Puerto: muelle con grúa pórtico, barco contratado, patio de contenedores y puestos de Atraque y Grúa.
## Se gira como en el mapa: el agua queda por el lado del muelle.

const SPOTS: Dictionary = {"atraque": Vector3(-6.0, 0.3, 1.0), "grua": Vector3(2.6, 0.3, 4.6)}
const ZONES: Dictionary = {"atraque": Rect2(-12.0, -2.0, 9.0, 5.0), "grua": Rect2(-2.0, -2.0, 8.0, 9.0)}
const EXPLAIN: Dictionary = {
	"atraque": "Gobierna el barco contra la corriente, tócale el muelle despacio dentro del atraque y lanza las amarras.",
	"grua": "Descarga los contenedores de importación en la fila de cada fábrica y sube la exportación al barco.",
}

var uid: int = -1
var open_panel: String = ""
var b: Dictionary
var p: Dictionary
var rig: OrthoRig
var root: Node3D
var dyn: Node3D
var cards: Control
var trolley: Node3D
var boat: Node3D
var walkers: Array[Dictionary] = []
var info_l: Label
var _t: float = 0.0


func title() -> String:
	return "PUERTO"


func build() -> void:
	b = company.factory_by_uid(uid)
	p = b["port"]
	Kit.world(self, Color("9fd3f5"), Color("e3ecff"), Vector3(-55, -40, 0))
	root = Node3D.new()
	add_child(root)
	root.rotation.y = MapScreen.face(b["quay"])
	Build.slab(root, Vector3(120, 0.1, 60), Vector3(0, -0.12, -30), Color("1f6f8b"))
	Build.slab(root, Vector3(120, 0.3, 60), Vector3(0, -0.02, 30), Color("74bf55"))
	Build.slab(root, Vector3(30, 0.6, 16), Vector3(0, -0.3, 8), Color("b9bfcc"))
	for x: int in range(-14, 15, 2):
		Kit.box3(root, Vector3(0.04, 0.01, 16), Vector3(x, 0.305, 8), Color("aab1bf"))
	Kit.box3(root, Vector3(30, 0.02, 0.3), Vector3(0, 0.31, 0.5), Color("ffc928"))
	for i: int in 13:
		var x: float = -12.0 + i * 2.0
		Kit.m3("bollard", root, Vector3(x, 0.3, 0.25), 1.4)
		var tire := Build.cyl(root, 0.3, 0.16, Vector3(x + 1.0, 0.0, -0.05), Color("2b2e3b"), -1.0, 10)
		tire.rotation.x = PI / 2.0
	_crane()
	# Nave, oficina y patio
	Build.slab(root, Vector3(8, 3.2, 3.4), Vector3(-6, 0.3, 11.5), Color("dfe6f0"))
	Build.slab(root, Vector3(8.4, 0.3, 3.8), Vector3(-6, 3.5, 11.5), Color("2f74d8"))
	Build.slab(root, Vector3(2.4, 2.2, 0.08), Vector3(-6, 0.3, 9.76), Color("4b5468"))
	Build.slab(root, Vector3(2.6, 4.2, 2.6), Vector3(9.5, 0.3, 11.5), Color("f6ead2"))
	Build.slab(root, Vector3(2.9, 0.3, 2.9), Vector3(9.5, 4.5, 11.5), Color("e8494f"))
	var sign := Kit.label3(root, "PUERTO", Vector3(9.5, 5.4, 11.5), 120, Color("ffffff"))
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	for z: float in [6.0, 7.6]:
		Kit.box3(root, Vector3(10, 0.02, 1.2), Vector3(7.0, 0.31, z), Color("ffe08a"))
	var yl := Kit.label3(root, "EXPORTACIÓN", Vector3(7.0, 0.4, 8.6), 80, Color("8a5a00"))
	yl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	Kit.m3("lighthouse", root, Vector3(13.5, 0.3, 1.5), 1.0)
	for c: Vector3 in [Vector3(-9, 0, -9), Vector3(6, 0, -14)]:
		Kit.m3("buoy", root, c, 1.1)
	dyn = Node3D.new()
	root.add_child(dyn)
	rig = OrthoRig.new(self, root.to_global(Vector3(0, 0, 2)), 26.0)
	cam = rig.cam
	cam.v_offset = 1.0
	rig.zmin = 12.0
	rig.zmax = 36.0
	rig.bounds = Rect2(-14, -14, 28, 28)
	rig.on_change = _layout_cards
	rig.on_tap = _tap
	cards = Control.new()
	cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(cards)
	top_bar()
	var head := Kit.panel(Kit.BLUE, 16, 4, 6)
	var hr := Kit.hbox(10)
	hr.add_child(Kit.text("Puerto · Nivel %d" % int(p["level"]), 22, Kit.WHITE, 6))
	var up := Kit.button("MEJORAR", Kit.GREEN, 18, 140, 44)
	up.name = "Upgrade"
	up.pressed.connect(open_upgrade)
	hr.add_child(up)
	var bb := Kit.button("BARCOS", Kit.ORANGE, 18, 130, 44)
	bb.name = "Boats"
	bb.pressed.connect(open_boats)
	hr.add_child(bb)
	head.add_child(hr)
	Kit.place(ui, head, Vector2(14, 120))
	var ip := Kit.panel(Color(1, 1, 1, 0.94), 18, 4, 10)
	info_l = Kit.text("", 20, Kit.NAVY)
	info_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_l.custom_minimum_size = Vector2(640, 0)
	ip.add_child(info_l)
	Kit.place(ui, ip, Vector2(24, screen_h() - 250))
	nav(-1)
	if open_panel == "upgrade":
		open_upgrade.call_deferred()


func _crane() -> void:
	for lx: float in [-1.4, 1.4]:
		for lz: float in [1.2, 5.0]:
			Build.slab(root, Vector3(0.4, 6.6, 0.4), Vector3(lx, 0.3, lz), Color("e8494f"))
	Build.slab(root, Vector3(3.4, 0.5, 4.4), Vector3(0, 6.9, 3.1), Color("e8494f"))
	Build.slab(root, Vector3(0.9, 0.5, 18.0), Vector3(0, 7.4, -1.0), Color("ffc928"))
	Build.slab(root, Vector3(2.0, 1.4, 1.8), Vector3(0, 7.4, 6.0), Color("f6ead2"))
	trolley = Node3D.new()
	root.add_child(trolley)
	Kit.box3(trolley, Vector3(1.3, 0.6, 1.0), Vector3(0, 7.1, 0), Color("2f74d8"))
	Kit.box3(trolley, Vector3(0.06, 3.0, 0.06), Vector3(0, 5.3, 0), Color("2b2e3b"))
	Kit.box3(trolley, Vector3(1.4, 0.18, 0.7), Vector3(0, 3.8, 0), Color("ffc928"))
	trolley.position.z = 3.0


func refresh() -> void:
	super.refresh()
	if dyn == null:
		return
	for holder: Node in [dyn, cards]:
		for c: Node in holder.get_children():
			holder.remove_child(c)
			c.queue_free()
	walkers.clear()
	boat = null
	var bd: Dictionary = Harbor.boat(b)
	var st: String = str(p["state"])
	if not bd.is_empty() and st in ["esperando", "amarrado"]:
		var z: float = -3.2 if st == "amarrado" else -14.0
		boat = Kit.m3(str(bd["model"]), dyn, Vector3(-1.0, -0.2, z), 1.4, PI / 2.0)
		boat.name = "Boat"
	# Exportaciones esperando en el patio
	var ex: int = Harbor.exports_ready(company).size()
	for i: int in mini(ex, 10):
		Kit.m3("container_yellow", dyn, Vector3(3.2 + (i % 5) * 1.5, 0.3 + (i / 5) * 0.52, 6.8), 1.0)
	for s: String in Harbor.SECTIONS:
		var list: Array = p["sections"][s]
		for i: int in list.size():
			var spot: Vector3 = SPOTS[s] + Vector3(i * 1.4, 0, 0)
			if (list[i]["worker"] as Dictionary).is_empty():
				Kit.m3("slot_marker", dyn, spot + Vector3(0, 0.03, 0), 0.8)
				var plus := Kit.label3(dyn, "+", spot + Vector3(0, 1.0, 0), 160, Color("ffd21f"))
				plus.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			else:
				var wk: Node3D = Kit.m3("worker_work", dyn, spot, 1.05, PI)
				walkers.append({"node": wk, "base": spot, "s": s})
	_build_cards()
	_info()


func _info() -> void:
	var bd: Dictionary = Harbor.boat(b)
	var lines: Array[String] = []
	if bd.is_empty():
		lines.append("Sin barco. Pulsa BARCOS y contrata uno para exportar e importar.")
	else:
		lines.append("%s · %s" % [bd["name"], _state_text()])
		lines.append("Importación para el próximo barco: %d/%d cajas · exportaciones listas: %d · en ruta: %d" % [
				Harbor.boxes_in(p["orders"]), int(bd["capacity"]), Harbor.exports_ready(company).size(), (p["voyages"] as Array).size()])
	if not bd.is_empty() and Harbor.transit_ready(company):
		lines.append("Tránsito al tren: %s" % ("%d contenedores verdes por pasar" % (p["transit"] as Array).size() if not (p["transit"] as Array).is_empty() else ("cada barco trae contenedores que siguen en tren" if Harbor.transit_on(company) else "parado")))
	info_l.text = "\n".join(lines)


func _state_text() -> String:
	match str(p["state"]):
		"viaje":
			return "llega en %s" % _mmss(float(p["eta"]) - company.now())
		"esperando":
			return "esperando atraque"
		"amarrado":
			return "amarrado: %d contenedores por mover" % Harbor.containers(company).size()
		_:
			return "sin barco"


static func _mmss(sec: float) -> String:
	var s: int = maxi(0, int(sec))
	return "%d:%02d" % [s / 60, s % 60]


func _process(delta: float) -> void:
	if dyn == null:
		return
	_t += delta
	if boat != null and is_instance_valid(boat):
		boat.position.y = -0.2 + sin(_t * 1.4) * 0.06
		boat.rotation.z = sin(_t * 1.1) * 0.02
	var crane_busy: bool = Harbor.work_block(company, "grua") == "" and _hired("grua") > 0
	trolley.position.z = lerpf(-3.2, 5.5, (sin(_t * 0.9) + 1.0) / 2.0) if crane_busy else lerpf(trolley.position.z, 3.0, delta)
	for w: Dictionary in walkers:
		var n: Node3D = w["node"]
		if not is_instance_valid(n):
			continue
		var active: bool = Harbor.work_block(company, str(w["s"])) == ""
		var base: Vector3 = w["base"]
		n.position = base + (Vector3(sin(_t * 0.8) * 2.0, absf(sin(_t * 6.0)) * 0.06, 0) if active else Vector3(0, absf(sin(_t * 2.0)) * 0.03, 0))
	if int(_t * 2.0) != int((_t - delta) * 2.0):
		_info()


func _hired(s: String) -> int:
	var n: int = 0
	for pu: Dictionary in p["sections"][s]:
		if not (pu["worker"] as Dictionary).is_empty():
			n += 1
	return n


func _unhandled_input(e: InputEvent) -> void:
	rig.input(e)


func _tap(pos: Vector2) -> void:
	var g: Vector3 = root.to_local(rig.ground(pos, 0.3))
	for s: String in ZONES:
		if (ZONES[s] as Rect2).has_point(Vector2(g.x, g.z)):
			open_section(s)
			return


func _status(s: String) -> String:
	if s == "atraque":
		return "Barco esperando" if str(p["state"]) == "esperando" else "Sin barco que atracar"
	return "Contenedores: %d" % Harbor.containers(company).size()


func _build_cards() -> void:
	for s: String in Harbor.SECTIONS:
		var list: Array = p["sections"][s]
		var hired: int = _hired(s)
		var playable: bool = Harbor.play_block(company, s) == ""
		var card := Kit.panel(Color(1, 1, 1, 0.94), 14, 4, 5, Kit.ORANGE if playable else (Kit.GREEN if hired > 0 else Color("8d98b8")), 3)
		var col := Kit.vbox(0)
		var head := Kit.hbox(6)
		head.add_child(Kit.text(Company.SECTION_NAMES[s].to_upper(), 16, Color("5a648c")))
		head.add_child(Kit.icon("person" if hired > 0 else "person_empty", 22))
		head.add_child(Kit.text("%d/%d" % [hired, list.size()], 15, Color("5a648c")))
		col.add_child(head)
		col.add_child(Kit.text(_status(s), 17, Kit.NAVY))
		if playable:
			col.add_child(Kit.text("▶ ENTRAR", 19, Color("d97a00")))
		elif hired == 0:
			col.add_child(Kit.text("Contratar ▶", 17, Color("2f74d8")))
		card.add_child(col)
		card.name = "Card_" + s
		Kit.tappable(card, open_section.bind(s))
		cards.add_child(card)
	_layout_cards()


func _layout_cards() -> void:
	if cards == null or root == null:
		return
	for c: Node in cards.get_children():
		var card := c as Control
		var s: String = str(card.name).trim_prefix("Card_")
		if not SPOTS.has(s):
			continue
		card.reset_size()
		var size: Vector2 = card.get_combined_minimum_size()
		var at: Vector2 = sp(root.to_global(SPOTS[s] + Vector3(0, 0, 1.6)))
		card.position = Vector2(clampf(at.x - size.x / 2.0, 6.0, 714.0 - size.x), clampf(at.y, 230.0, screen_h() - 270.0 - size.y))


# ---------------------------------------------------------------- ventanas
func _minigame_for(s: String) -> Script:
	return DockingScreen if s == "atraque" else CraneScreen


func open_section(s: String) -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, Company.SECTION_NAMES[s])
	col.add_child(Kit.text(_status(s), 24, Kit.NAVY))
	var e := Kit.text(EXPLAIN[s], 20, Color("5a648c"))
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	e.custom_minimum_size = Vector2(600, 0)
	col.add_child(e)
	var list: Array = p["sections"][s]
	for i: int in list.size():
		var wk: Dictionary = list[i]["worker"]
		var pn := Kit.panel(Color("f3f6fb"), 14, 3, 8)
		var row := Kit.hbox(10)
		if wk.is_empty():
			row.add_child(Kit.icon("person_empty", 40))
			var l := Kit.text("Puesto %d libre" % (i + 1), 20, Kit.NAVY)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l)
			var h := Kit.button("CONTRATAR", Kit.GREEN, 18, 160, 54)
			h.name = "Hire_%s_%d" % [s, i]
			h.pressed.connect(open_agency.bind(s, i))
			row.add_child(h)
		else:
			row.add_child(Kit.icon("person", 40))
			var l2 := Kit.text("%s · vel. ×%.2f · precisión %d %%" % [wk["name"], float(wk["speed"]), int(float(wk["precision"]) * 100)], 18, Kit.NAVY)
			l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l2)
			var fire := Kit.button("DESPEDIR", Kit.RED, 16, 130, 50)
			var idx: int = i
			fire.pressed.connect(func() -> void:
				company.fire(p, s, idx)
				open_section(s))
			row.add_child(fire)
		pn.add_child(row)
		col.add_child(pn)
	var why: String = Harbor.play_block(company, s)
	if why != "":
		var wl := Kit.text("⛔ " + why, 19, Kit.RED)
		wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		wl.custom_minimum_size = Vector2(600, 0)
		col.add_child(wl)
	var actions := Kit.hbox(12)
	var play := Kit.button("ENTRAR", Kit.ORANGE, 26, 180, 76)
	play.name = "Play"
	play.disabled = why != ""
	play.pressed.connect(func() -> void: app.show_minigame(_minigame_for(s), uid))
	actions.add_child(play)
	if s == "grua" and str(p["state"]) == "amarrado" and (p["cargo"] as Array).is_empty():
		var go := Kit.button("ZARPAR", Kit.BLUE, 22, 160, 76)
		go.name = "Depart"
		go.pressed.connect(func() -> void:
			Harbor.depart_now(company)
			Kit.close_modals(ui))
		actions.add_child(go)
	if s == "grua" and Harbor.transit_ready(company):
		var on: bool = Harbor.transit_on(company)
		var tb := Kit.button("TRÁNSITO AL TREN: %s" % ("SÍ" if on else "NO"), Color("2fa84f") if on else Color("8d98b8"), 20, 380, 60)
		tb.name = "TransitToggle"
		tb.pressed.connect(func() -> void:
			p["transit_on"] = not on
			company.changed.emit()
			open_section(s))
		col.add_child(tb)
	actions.add_child(_close_button())
	col.add_child(actions)


func open_agency(s: String, i: int) -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Agencia de empleo")
	col.add_child(Kit.text("Puesto %d de %s" % [i + 1, Company.SECTION_NAMES[s]], 22, Color("5a648c")))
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
		info.add_child(Kit.attr("Precisión", float(c["precision"]), Kit.GREEN, "%d %%" % int(float(c["precision"]) * 100), 110, 130, 70))
		info.add_child(Kit.text("Sueldo %.1f monedas/min" % float(c["salary"]), 18, Kit.NAVY))
		row.add_child(info)
		var h := Kit.button("CONTRATAR\n%d" % int(c["hire"]), Kit.GREEN, 18, 140, 76)
		h.name = "Cand%d" % n
		h.disabled = company.coins < int(c["hire"])
		h.pressed.connect(func() -> void:
			company.hire(p, s, i, c)
			open_section(s))
		row.add_child(h)
		pn.add_child(row)
		col.add_child(pn)
	var r := Kit.hbox(0)
	r.add_child(_close_button())
	col.add_child(r)


func open_boats() -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Barcos")
	var hint := Kit.text("Con barco contratado llegan pedidos de exportación y puedes importar lotes más baratos.", 18, Color("5a648c"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(600, 0)
	col.add_child(hint)
	var list := Kit.vbox(12)
	for bd: Dictionary in Harbor.boats():
		var id: String = str(bd["id"])
		var current: bool = id == str(p["boat"])
		var unlocked: bool = int(p["level"]) >= int(bd["port_level"]) or company.unlock_all
		var pn := Kit.panel(Kit.WHITE if unlocked else Color("e3e7f0"), 18, 4, 12, Kit.GREEN if current else Color("d0d7e6"), 4)
		var row := Kit.hbox(10)
		var pic := Kit.thumb(str(bd["model"]), 120)
		if not unlocked:
			pic.modulate = Color(0.55, 0.55, 0.6)
		row.add_child(pic)
		var c := Kit.vbox(4)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nm := Kit.text(str(bd["name"]), 26, Kit.NAVY)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		c.add_child(nm)
		var d := Kit.text(str(bd["desc"]), 17, Color("5a648c"))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(400, 0)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		c.add_child(d)
		c.add_child(Kit.attr("Capacidad", float(bd["capacity"]) / 150.0, Kit.BLUE, "%d cajas" % int(bd["capacity"]), 120, 160, 100))
		c.add_child(Kit.attr("Frecuencia", 1.0 - float(bd["cycle"]) / 600.0, Kit.GREEN, "cada %s" % _mmss(float(bd["cycle"])), 120, 160, 100))
		c.add_child(Kit.attr("Importación", float(bd["import_discount"]) / 0.5, Color("c98a2c"), "-%d %%" % int(float(bd["import_discount"]) * 100), 120, 160, 100))
		c.add_child(Kit.attr("Exportación", (float(bd["export_bonus"]) - 1.0), Color("ffbe1f"), "×%.1f" % float(bd["export_bonus"]), 120, 160, 100))
		c.add_child(Kit.text("Escala: %d monedas por llegada" % int(bd["trip_fee"]), 17, Kit.NAVY))
		var br := Kit.hbox(8)
		if current:
			br.add_child(Kit.text("✔ Contratado", 22, Color("2a8a3a")))
		elif unlocked:
			var hb := Kit.button("CONTRATAR · %s" % fmt(int(bd["contract"])), Kit.GREEN, 20, 280, 60)
			hb.name = "Contract_" + id
			hb.disabled = company.coins < int(bd["contract"])
			hb.pressed.connect(func() -> void:
				var why: String = Harbor.contract(company, p, id)
				if why != "":
					toast(why)
				Kit.close_modals(ui))
			br.add_child(hb)
		else:
			br.add_child(Kit.icon("lock", 30))
			br.add_child(Kit.text("Puerto nivel %d" % int(bd["port_level"]), 20, Kit.NAVY))
		c.add_child(br)
		row.add_child(c)
		pn.add_child(row)
		list.add_child(pn)
	col.add_child(Kit.scroll(list, minf(820.0, screen_h() - 420.0)))
	var r := Kit.hbox(0)
	r.add_child(_close_button())
	col.add_child(r)


func open_upgrade() -> void:
	Kit.close_modals(ui)
	var col := Kit.modal(ui, "Mejorar puerto")
	col.add_child(Kit.text("Nivel actual: %d" % int(p["level"]), 24, Kit.NAVY))
	var cost: int = Harbor.upgrade_cost(p)
	if cost < 0:
		col.add_child(Kit.text("Nivel máximo alcanzado", 22, Kit.NAVY))
	else:
		for bd: Dictionary in Harbor.boats():
			if int(bd["port_level"]) == int(p["level"]) + 1:
				col.add_child(Kit.text("• Desbloquea el %s (%d cajas)" % [str(bd["name"]).to_lower(), int(bd["capacity"])], 20, Kit.NAVY))
		col.add_child(Kit.text("• Más puestos de trabajo en el muelle", 20, Kit.NAVY))
	var row := Kit.hbox(12)
	if cost >= 0:
		var up := Kit.button("MEJORAR · %s" % fmt(cost), Kit.GREEN, 24, 300, 70)
		up.name = "DoUpgrade"
		up.disabled = company.coins < cost
		up.pressed.connect(func() -> void:
			Harbor.upgrade(company, p)
			app.show_port(uid))
		row.add_child(up)
	row.add_child(_close_button())
	col.add_child(row)
