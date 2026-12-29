class_name Biz
extends RefCounted
## Ventanas iguales para todos los edificios: información, mejorar y equipo. También la nómina de la semana.

var s: Screen
var c: Company


static func of(scr: Screen) -> Biz:
	var z := Biz.new()
	z.s = scr
	z.c = scr.company
	return z


static func dec(v: float) -> String:
	return ("%.1f" % v).replace(".", ",")


static func level_of(b: Dictionary) -> int:
	for k: String in ["factory", "cafe", "port", "rail", "recycle", "hall", "school", "fire"]:
		if b.has(k):
			return int(b[k]["level"])
	return 0


static func name_of(b: Dictionary) -> String:
	return str(Railway.level_def(b["rail"])["name"]) if b.has("rail") else str(Catalog.item(str(b["kind"]))["name"])


## Qué le pasa ahora mismo, en una frase.
func status(b: Dictionary) -> String:
	if b.has("factory"):
		var ic: Dictionary = Plant.map_icon(c, b["factory"])
		if c.till_full(b):
			return "Caja llena: los envíos esperan a que cobres"
		return str(ic["text"]) if not ic.is_empty() else str(Books.brake(c, b["factory"])["text"])
	if b.has("hall"):
		return Hood.status(c)
	if b.has("school"):
		return School.status(c)
	if b.has("fire"):
		return FireHouse.status(c)
	if b.has("cafe"):
		return "%d clientes esperando" % Cafe.waiting(b["cafe"])
	if b.has("recycle"):
		return "%d residuos por clasificar" % Recycle.stored(b["recycle"])
	if b.has("port"):
		return "Sin barco contratado" if Harbor.boat(b).is_empty() else "%d envíos en ruta" % (b["port"]["voyages"] as Array).size()
	if b.has("rail"):
		var r: Dictionary = b["rail"]
		return "El tren llega en %s" % Plant.clock(maxf(0.0, float(r["eta"]) - c.now())) if str(r["state"]) == "viaje" else "Hay un tren en la terminal"
	return str(Catalog.item(str(b["kind"])).get("desc", ""))


func enter(b: Dictionary) -> void:
	var uid: int = int(b["uid"])
	if b.has("factory"):
		s.app.show_factory(uid)
	elif b.has("cafe"):
		s.app.show_cafe(uid)
	elif b.has("recycle"):
		s.app.show_recycle(uid)
	elif b.has("port"):
		s.app.show_port(uid)
	elif b.has("rail"):
		s.app.show_rail(uid)


func _done(b: Dictionary) -> void:
	Kit.close_modals(s.ui)
	Game.save()
	if s is MapScreen:
		c.changed.emit()
	else:
		enter(b)


# ---------------------------------------------------------------- mejorar
## Lo que hace falta saber de la próxima mejora de cualquier edificio.
func plan(b: Dictionary) -> Dictionary:
	var out: Dictionary = {"level": level_of(b), "cost": -1, "secs": 0.0, "gains": [], "reqs": [], "block": "", "left": 0.0, "gems": 0, "kinds": []}
	var g: Array = out["gains"]
	if b.has("factory"):
		var f: Dictionary = b["factory"]
		out["left"] = Plant.build_left(c, f) if Plant.building(f) else 0.0
		out["gems"] = Plant.speedup_gems(c, f) if Plant.building(f) else 0
		out["go"] = func() -> void: c.upgrade(f)
		out["fast"] = func() -> void: Plant.speedup(c, f)
		if int(f["level"]) >= Plant.MAX_LEVEL:
			return out
		var next: int = int(f["level"]) + 1
		var nx: Dictionary = Perks.level_def(str(f["type"]), next)
		out["name"] = str(nx["name"])
		out["cost"] = Plant.factory_cost(c, f)
		out["secs"] = Plant.build_seconds(c, f)
		out["reqs"] = Plant.factory_reqs(c, f)
		out["block"] = Plant.factory_block(c, f)
		out["kinds"] = Perks.new_kinds(str(f["type"]), next)
		g.append("%s. %s" % [str(nx["adds"]).trim_suffix("."), str(nx["text"]).trim_suffix(".")])
		var fut: Dictionary = {"type": f["type"], "level": next, "annex": {}}
		var more: int = 0
		for sec: String in Company.SECTIONS:
			more += Plant.puestos_for(fut, sec) - Plant.puestos_for(f, sec)
		if more > 0:
			g.append("+%d puesto%s de trabajo" % [more, "" if more == 1 else "s"])
		g.append("Todas las secciones trabajan un %d %% más rápido" % int(round(float(Plant.cfg()["section_speed_bonus"]) * 100.0)))
		for a: Dictionary in Perks.annexes(str(f["type"])):
			var al: int = Perks.annex_level(fut, str(a["id"]))
			if al > Perks.annex_level(f, str(a["id"])):
				g.append("%s%s: %s" % [a["name"], " nueva en el patio" if al == 1 else " a nivel %d" % al, str(a["text"]).replace(" por nivel", "").replace(" en cada nivel", "")])
		if next == Plant.MAX_LEVEL:
			g.append("Un robot en cada sección: gastan luz y piden mecánico, pero hace falta menos gente")
	elif b.has("cafe"):
		var k: Dictionary = b["cafe"]
		out["cost"] = Cafe.upgrade_cost(k)
		out["go"] = func() -> void: Cafe.upgrade(c, k)
		if int(out["cost"]) >= 0:
			var nx: Dictionary = Cafe.cfg(k)["levels"][int(k["level"])]
			out["name"] = str(nx["name"])
			g.append_array([str(nx["text"]), "%d sitios para tu gente" % int(nx["staff"]), "Caben %d clientes en la cola" % int(nx["queue"])])
			out["block"] = Cafe.upgrade_block(c, k)
	elif b.has("hall"):
		var hl: Dictionary = b["hall"]
		out["cost"] = Hood.upgrade_cost(hl)
		out["go"] = func() -> void: Hood.upgrade(c, hl)
		if int(out["cost"]) >= 0:
			var nx: Dictionary = Hood.cfg()["levels"][int(hl["level"])]
			out["name"] = str(nx["name"])
			g.append_array([str(nx["text"]), "Caben %d vecinos (ahora %d)" % [Hood.capacity({"level": int(hl["level"]) + 1}), Hood.capacity(hl)]])
			out["block"] = Hood.upgrade_block(c, hl)
	elif b.has("school") or b.has("fire"):
		var sch: bool = b.has("school")
		var sv: Dictionary = b["school"] if sch else b["fire"]
		out["cost"] = School.upgrade_cost(sv) if sch else FireHouse.upgrade_cost(sv)
		out["go"] = func() -> void:
			if sch:
				School.upgrade(c, sv)
			else:
				FireHouse.upgrade(c, sv)
		if int(out["cost"]) >= 0:
			var nx: Dictionary = (School.cfg() if sch else FireHouse.cfg())["levels"][int(sv["level"])]
			out["name"] = str(nx["name"])
			g.append(str(nx["text"]))
			if sch:
				g.append("Todos aprenden un %d %% más rápido al trabajar" % int(round((float(nx["learn"]) - 1.0) * 100.0)))
			out["block"] = School.upgrade_block(c, sv) if sch else FireHouse.upgrade_block(c, sv)
	elif b.has("recycle"):
		var p: Dictionary = b["recycle"]
		out["cost"] = Recycle.upgrade_cost(p)
		out["go"] = func() -> void: Recycle.upgrade(c, p)
		if int(out["cost"]) >= 0:
			out["name"] = "Planta de nivel %d" % (int(p["level"]) + 1)
			g.append(str(Recycle.cfg()["levels"][int(p["level"])]["text"]))
			out["block"] = Recycle.upgrade_block(c, p)
	elif b.has("port"):
		var p: Dictionary = b["port"]
		out["cost"] = Harbor.upgrade_cost(p)
		out["go"] = func() -> void: Harbor.upgrade(c, p)
		if int(out["cost"]) >= 0:
			out["name"] = "Puerto de nivel %d" % (int(p["level"]) + 1)
			for bd: Dictionary in Harbor.boats():
				if int(bd["port_level"]) == int(p["level"]) + 1:
					g.append("Nuevo barco: %s, %d cajas" % [str(bd["name"]).to_lower(), int(bd["capacity"])])
			g.append("Más puestos de trabajo en el muelle")
			out["block"] = "" if c.coins >= int(out["cost"]) else "No tienes monedas suficientes"
	elif b.has("rail"):
		var r: Dictionary = b["rail"]
		if Railway.building(r):
			out["left"] = maxf(0.0, float(r["build_until"]) - c.now())
			out["gems"] = Railway.speedup_gems(c, r)
		out["cost"] = Railway.upgrade_cost(r)
		out["go"] = func() -> void: Railway.upgrade(c, r)
		out["fast"] = func() -> void: Railway.speedup(c, r)
		if int(out["cost"]) >= 0:
			var nx: Dictionary = Railway.cfg()["levels"][int(r["level"])]
			out["name"] = str(nx["name"])
			out["secs"] = float(nx["build"])
			g.append_array([str(nx["text"]), "%d cajas por tren, un %d %% más baratas" % [int(nx["capacity"]), int(round(float(nx["discount"]) * 100.0))]])
			out["block"] = Railway.upgrade_block(c, r)
	return out


func upgrade(b: Dictionary) -> void:
	Kit.close_modals(s.ui)
	var p: Dictionary = plan(b)
	var col := Kit.modal(s.ui, "Mejorar · %s" % name_of(b))
	if float(p["left"]) > 0.0:
		col.add_child(Kit.text("En obras: nivel %d en %s" % [int(p["level"]) + 1, Plant.clock(float(p["left"]))], 25, Color("c25b00")))
		var fb := Kit.button("TERMINAR YA · %d GEMAS" % int(p["gems"]), Color("8b3fd1"), 24, 440, 84)
		fb.name = "SpeedUp"
		fb.disabled = c.gems < int(p["gems"])
		fb.pressed.connect(func() -> void:
			(p["fast"] as Callable).call()
			Sfx.play("build")
			_done(b))
		_center(col, fb)
		return
	if int(p["cost"]) < 0:
		col.add_child(Kit.text("Ya está al nivel máximo", 25, Kit.NAVY))
		return
	var h := Kit.hbox(14)
	h.add_child(Kit.text("NIVEL %d" % int(p["level"]), 30, Color("5a648c")))
	h.add_child(Kit.text("▶", 30, Kit.ORANGE))
	h.add_child(Kit.text("NIVEL %d" % (int(p["level"]) + 1), 34, Color("2a8a3a")))
	col.add_child(h)
	col.add_child(Kit.text(str(p["name"]), 25, Kit.NAVY))
	if not (p["kinds"] as Array).is_empty():
		var nw := Kit.panel(Color("fff3c4"), 18, 0, 10, Color("ffb400"), 3)
		var nh := Kit.hbox(14)
		nh.name = "NewProducts"
		nh.add_child(Kit.text("NUEVO", 23, Color("c25b00")))
		for k: int in p["kinds"]:
			nh.add_child(Kit.thumb(str(Catalog.product(k, str(b["kind"]))["model"]), 78))
			nh.add_child(Kit.text(str(Catalog.product(k, str(b["kind"]))["name"]), 20, Kit.NAVY))
		nw.add_child(nh)
		col.add_child(nw)
	for g: String in p["gains"]:
		col.add_child(_line("✔", g, Color("2a8a3a")))
	for r: Dictionary in p["reqs"]:
		if not bool(r["ok"]):
			col.add_child(_line("✖", "Te faltan %s monedas" % Screen.fmt(int(p["cost"]) - c.coins) if str(r["text"]).begins_with("Monedas") else str(r["text"]), Kit.RED))
	if (p["reqs"] as Array).is_empty() and str(p["block"]) != "":
		col.add_child(_line("✖", str(p["block"]), Kit.RED))
	var up := Kit.button("MEJORAR · %s · %s" % [Screen.fmt(int(p["cost"])), "al momento" if float(p["secs"]) <= 0.0 else Plant.clock(float(p["secs"]))], Kit.GREEN, 28, 600, 92)
	up.name = "DoUpgrade"
	up.disabled = str(p["block"]) != ""
	up.pressed.connect(func() -> void:
		(p["go"] as Callable).call()
		Sfx.play("build")
		Sfx.vibrate(40)
		_done(b))
	_center(col, up)
	if c.coins < int(p["cost"]) and Bank.is_open(c):
		var bk := Kit.button("PEDIR UN PRÉSTAMO", Kit.BLUE, 22, 340, 66)
		bk.name = "GoBank"
		bk.pressed.connect(func() -> void: s.app.show_bank())
		_center(col, bk)


func _center(col: Control, ct: Control) -> void:
	var r := Kit.hbox(0)
	r.add_child(ct)
	col.add_child(r)


func _line(mark: String, t: String, col: Color) -> Control:
	var r := Kit.hbox(10)
	r.add_child(Kit.text(mark, 22, col))
	r.add_child(s.left_text(t, 20, Kit.NAVY if mark != "✖" else col, 570))
	return r


# ---------------------------------------------------------------- equipo
## Todos los puestos de un edificio: [{label, w, hire, fire, key}].
func posts(b: Dictionary, back: Callable) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for part: String in ["factory", "port", "rail"]:
		if not b.has(part):
			continue
		var d: Dictionary = b[part]
		for sec: String in d["sections"]:
			var list: Array = d["sections"][sec]
			for i: int in list.size():
				out.append({"label": str(Company.SECTION_NAMES.get(sec, sec)), "w": list[i]["worker"], "key": "%s_%d" % [sec, i],
					"hire": func() -> void: agency(d, sec, i, back),
					"fire": func() -> void:
						c.fire(d, sec, i)
						back.call()})
	if b.has("factory"):
		var f: Dictionary = b["factory"]
		out.append({"label": "Mantenimiento", "w": f["mechanic"], "key": "mecanico", "fee": Payroll.hire_fee(float(Plant.cfg()["mechanic"]["salary"])), "week": Payroll.weekly(float(Plant.cfg()["mechanic"]["salary"])),
			"hire": func() -> void:
				Plant.hire_mechanic(c, f, _any_name())
				back.call(),
			"fire": func() -> void:
				Plant.fire_mechanic(c, f)
				back.call()})
	if b.has("cafe"):
		var k: Dictionary = b["cafe"]
		var sal: float = float(Cafe.cfg(k)["barista"]["salary"])
		for i: int in Cafe.staff_max(k):
			out.append({"label": "Mostrador", "w": k["staff"][i] if i < (k["staff"] as Array).size() else {}, "key": "tienda_%d" % i, "fee": Payroll.hire_fee(sal), "week": Payroll.weekly(sal),
				"hire": func() -> void:
					Cafe.hire(c, k, _any_name())
					back.call(),
				"fire": func() -> void:
					Payroll.leave(c, k["staff"][i])
					(k["staff"] as Array).remove_at(i)
					c.changed.emit()
					back.call()})
	if b.has("recycle"):
		var p: Dictionary = b["recycle"]
		var sal2: float = float(Recycle.cfg()["sorter"]["salary"])
		out.append({"label": "Clasificación", "w": p["sorter"], "key": "reciclaje", "fee": Payroll.hire_fee(sal2), "week": Payroll.weekly(sal2),
			"hire": func() -> void:
				Recycle.hire_sorter(c, p, _any_name())
				back.call(),
			"fire": func() -> void:
				Payroll.leave(c, p["sorter"])
				p["sorter"] = {}
				c.changed.emit()
				back.call()})
	return out


func _any_name() -> String:
	var names: Array = Catalog.data()["worker"]["names"]
	return str(names[randi() % names.size()])


func team(b: Dictionary) -> void:
	Kit.close_modals(s.ui)
	var col := Kit.modal(s.ui, "Equipo · %s" % name_of(b))
	var list := Kit.vbox(8)
	var week: int = 0
	var on: int = 0
	var all: Array[Dictionary] = posts(b, func() -> void: team(b))
	for e: Dictionary in all:
		if not (e["w"] as Dictionary).is_empty():
			on += 1
			week += Payroll.weekly(float(e["w"]["salary"]))
		list.add_child(post_row(e))
	col.add_child(Kit.text("%d de %d puestos · hasta %s por semana" % [on, all.size(), Screen.fmt(week)], 22, Color("5a648c")))
	if all.is_empty():
		list.add_child(Kit.text("Aquí no trabaja nadie", 22, Kit.NAVY))
	col.add_child(Kit.scroll(list, minf(760.0, all.size() * 96.0 + 4.0)))
	col.add_child(Kit.text("Los sueldos se pagan juntos al cerrar la semana, %s" % Payroll.when(c), 19, Color("5a648c")))


## Un puesto: quién está, cuánto cobra y contratar o despedir.
func post_row(e: Dictionary) -> Control:
	var w: Dictionary = e["w"]
	var p := Kit.panel(Kit.WHITE if not w.is_empty() else Color("eef1f7"), 18, 4, 8, Kit.GREEN if not w.is_empty() else Color("c9d1e2"), 2)
	var r := Kit.hbox(10)
	r.add_child(Kit.icon("person_empty", 60) if w.is_empty() else Kit.thumb("person_%d" % int(w.get("look", absi(hash(str(w.get("name", "")))) % 6)), 66))
	var v := Kit.vbox(1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if w.is_empty():
		v.add_child(s.left_text(str(e["label"]), 22, Kit.NAVY, 0, true))
		v.add_child(s.left_text("Puesto libre" + (" · %s por semana" % Screen.fmt(int(e["week"])) if e.has("week") else ""), 18, Color("5a648c"), 0, true))
	else:
		v.add_child(s.left_text("%s · %s" % [str(w["name"]), str(e["label"]).to_lower()], 22, Kit.NAVY, 0, true))
		v.add_child(s.left_text("%s por semana · lleva %s" % [Screen.fmt(Payroll.weekly(float(w["salary"]))), Screen.fmt(int(Payroll.due(w)))], 18, Color("5a648c"), 0, true))
	r.add_child(v)
	var bt: Button
	if w.is_empty():
		bt = Kit.button("CONTRATAR" + ("\n%s" % Screen.fmt(int(e["fee"])) if e.has("fee") else ""), Kit.GREEN, 18, 160, 64)
		bt.name = "Hire_" + str(e["key"])
		bt.disabled = c.coins < int(e.get("fee", 0))
		bt.pressed.connect(e["hire"])
	else:
		bt = Kit.button("DESPEDIR", Kit.RED, 17, 140, 58)
		bt.name = "Fire_" + str(e["key"])
		bt.pressed.connect(e["fire"])
	r.add_child(bt)
	p.add_child(r)
	return p


## Tres candidatos para un puesto. `d` es la fábrica, el puerto o la terminal.
func agency(d: Dictionary, sec: String, i: int, back: Callable) -> void:
	Kit.close_modals(s.ui)
	var col := Kit.modal(s.ui, "Agencia de empleo")
	col.add_child(Kit.text("Puesto %d de %s" % [i + 1, Company.SECTION_NAMES.get(sec, sec)], 22, Color("5a648c")))
	var cands: Array[Dictionary] = c.candidates(Hood.candidates(c), sec)
	for n: int in cands.size():
		var w: Dictionary = cands[n]
		var p := Kit.panel(Kit.WHITE, 18, 4, 10)
		var row := Kit.hbox(10)
		row.add_child(Kit.thumb("person_%d" % int(w["look"]), 92))
		var info := Kit.vbox(2)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(s.left_text(str(w["name"]), 24, Kit.NAVY))
		var sd: Dictionary = Staff.spec_of(w)
		info.add_child(s.left_text("★ %s: %s" % [sd["name"], str(sd["text"])], 18, Color("8b3fd1"), 330))
		info.add_child(Kit.attr("Velocidad", (float(w["speed"]) - 0.6) / 0.8, Kit.BLUE, "×%.2f" % float(w["speed"]), 110, 130, 70))
		info.add_child(Kit.attr("Precisión", float(w["precision"]), Kit.GREEN, "%d %%" % int(float(w["precision"]) * 100), 110, 130, 70))
		info.add_child(s.left_text("Sueldo: hasta %s por semana" % Screen.fmt(Payroll.weekly(float(w["salary"]))), 19, Color("c25b00")))
		row.add_child(info)
		var h := Kit.button("FICHAR\n%d" % int(w["hire"]), Kit.GREEN, 20, 140, 80)
		h.name = "Cand%d" % n
		h.disabled = c.coins < int(w["hire"])
		h.pressed.connect(func() -> void:
			c.hire(d, sec, i, w)
			back.call())
		row.add_child(h)
		p.add_child(row)
		col.add_child(p)
	col.add_child(Kit.text("Al fichar pagas el alta y un adelanto. El resto, al cerrar la semana.", 18, Color("5a648c")))


# ---------------------------------------------------------------- nómina de la semana
func _money_row(v: Control, t: String, n: int, col: Color = Color("d0303f")) -> void:
	var r := Kit.hbox(10)
	var l := s.left_text(t, 23, Kit.NAVY)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(l)
	r.add_child(Kit.text(CompanyScreen.signed(n), 27, col))
	v.add_child(r)


func payroll() -> void:
	Kit.close_modals(s.ui)
	var p: Dictionary = Payroll.pending(c)
	var col := Kit.modal(s.ui, "Pagos de la semana")
	col.add_child(s.left_text("Sueldos, luz, residuos y cuotas de toda la empresa. " + ("Se paga hoy a medianoche" if Payroll.seconds_left(c) < 86400.0 else "Se paga el domingo a medianoche: %s" % Payroll.when(c)), 20, Color("5a648c"), 600.0))
	var card := Kit.panel(Kit.WHITE, 20, 4, 14)
	var v := Kit.vbox(8)
	_money_row(v, "Sueldos · %d persona%s" % [Payroll.staff(c).size(), "" if Payroll.staff(c).size() == 1 else "s"], -int(p["sueldos"]))
	for e: Array in [["luz", "Luz de los robots"], ["residuos", "Retirada de residuos"], ["banco", "Cuotas del banco"]]:
		if int(p[e[0]]) > 0:
			_money_row(v, str(e[1]), -int(p[e[0]]))
	if not Hood.hall(c).is_empty():
		_money_row(v, "Te paga el ayuntamiento", Hood.due(c), Color("2a8a3a"))
	_money_row(v, "A PAGAR HASTA AHORA", -int(p["total"]), Color("a3122a"))
	card.add_child(v)
	col.add_child(card)
	var have: int = c.coins + c.till_total() + Hood.due(c)
	var miss: int = int(p["total"]) - have
	col.add_child(Kit.text("Te faltan %s monedas para pagarlo" % Screen.fmt(miss) if miss > 0 else "Tienes de sobra: %s en la empresa" % Screen.fmt(have), 23, Kit.RED if miss > 0 else Color("2a8a3a")))
	col.add_child(Kit.text("Con tu gente, los sueldos de una semana llegan como mucho a %s" % Screen.fmt(Payroll.ceiling(c)), 19, Color("5a648c")))
	if c.owed > 0:
		var ow := Kit.button("PAGAR ATRASOS · %s" % Screen.fmt(c.owed), Kit.RED, 24, 440, 80)
		ow.name = "PayOwed"
		ow.disabled = c.coins < c.owed
		ow.pressed.connect(func() -> void:
			if Payroll.pay_owed(c):
				Sfx.play("cash")
			payroll())
		_center(col, ow)
		col.add_child(Kit.text("Con sueldos atrasados, la gente trabaja a medio ritmo", 19, Kit.RED))
	if Bank.is_open(c):
		var bk := Kit.button("BANCO CENTRAL", Kit.BLUE, 24, 340, 76)
		bk.name = "GoBank"
		bk.pressed.connect(func() -> void: s.app.show_bank())
		_center(col, bk)


## Resumen del cierre: sale una vez al abrir el mapa.
func week_report() -> void:
	var r: Dictionary = c.week_report
	c.week_report = {}
	if r.is_empty():
		return
	Kit.close_modals(s.ui)
	var col := Kit.modal(s.ui, "Semana cerrada")
	var card := Kit.panel(Kit.WHITE, 20, 4, 14)
	var v := Kit.vbox(8)
	_money_row(v, "Ventas de la semana", int(r["in"]), Color("2a8a3a"))
	if int(r.get("barrio", 0)) > 0:
		_money_row(v, "Contrato del ayuntamiento", int(r["barrio"]), Color("2a8a3a"))
	for e: Array in [["sueldos", "Sueldos"], ["luz", "Luz de los robots"], ["residuos", "Retirada de residuos"], ["banco", "Cuotas del banco"]]:
		if int(r[e[0]]) > 0:
			_money_row(v, str(e[1]), -int(r[e[0]]))
	card.add_child(v)
	col.add_child(card)
	if int(r["owed"]) > 0:
		col.add_child(Kit.text("No había bastante: debes %s en atrasos" % Screen.fmt(int(r["owed"])), 22, Kit.RED))
	if int(r["missed"]) > 0:
		col.add_child(Kit.text("El banco no ha podido cobrar %d cuota%s: recargo del 10 %%" % [int(r["missed"]), "" if int(r["missed"]) == 1 else "s"], 22, Kit.RED))
	if int(r["owed"]) == 0 and int(r["missed"]) == 0:
		col.add_child(Kit.text("Todo pagado a tiempo", 24, Color("2a8a3a")))
	var ok := Kit.button("SEGUIR", Kit.GREEN, 28, 320, 84)
	ok.name = "WeekOk"
	ok.pressed.connect(func() -> void: Kit.close_modals(s.ui))
	_center(col, ok)


# ---------------------------------------------------------------- información
func stats(b: Dictionary) -> Array:
	var bars: Array = []
	var id: String = str(b["kind"])
	if b.has("factory"):
		var f: Dictionary = b["factory"]
		Plant.ensure(f)
		var pr: Dictionary = Perks.production(c, f)
		bars.append(["Producción", float(pr["now"]) / float(pr["max"]), "%s de %s por min" % [dec(float(pr["now"])), dec(float(pr["max"]))], Color("ffbe1f")])
		bars.append(["Almacén", float(Perks.stored(c, f)) / float(Perks.storage(f)), "%d / %d" % [Perks.stored(c, f), Perks.storage(f)], Color("6db7f2")])
		bars.append(["Pedidos", float((f["orders"] as Array).size()) / float(c.max_orders(f)), "%d / %d" % [(f["orders"] as Array).size(), c.max_orders(f)], Color("c9a5f0")])
		Recycle.ensure(f)
		bars.append(["Residuos", Recycle.waste_total(f) / float(Recycle.cfg()["factory_capacity"]), "%d / %d %s" % [int(Recycle.waste_total(f)), int(Recycle.cfg()["factory_capacity"]), str(Recycle.waste_def(Recycle.waste_id(id))["name"]).to_lower()], Color("c79a68")])
	elif b.has("recycle"):
		var p: Dictionary = b["recycle"]
		bars.append(["Almacén", float(Recycle.stored(p)) / float(Recycle.capacity(p)), "%d / %d residuos" % [Recycle.stored(p), Recycle.capacity(p)], Color("c79a68")])
		bars.append(["Por vender", minf(1.0, Recycle.recovered_value(p) / 1000.0), "%s monedas" % Screen.fmt(Recycle.recovered_value(p)), Color("7ed58a")])
	elif b.has("hall"):
		var hl: Dictionary = b["hall"]
		bars.append(["Vecinos", float(hl["pop"]) / Hood.capacity(hl), "%d / %d" % [int(hl["pop"]), Hood.capacity(hl)], Color("ff9f6b")])
		for n: String in Hood.NEEDS:
			var cv: float = Hood.cover(c, n)
			bars.append([Hood.NAMES[n], cv, "cubierta" if cv >= 1.0 and n != "trabajo" else ("cubierto" if cv >= 1.0 else "llega a %d de %d" % [Hood.supply(c, n), int(hl["pop"])]), Color("7ed58a") if cv >= 1.0 else (Color("ffbe1f") if cv >= 0.5 else Color("ff8a80"))])
		return bars
	elif b.has("cafe"):
		var k: Dictionary = b["cafe"]
		bars.append(["Clientes", float(Cafe.waiting(k)) / float(Cafe.queue_cap(k)), "%d / %d esperando" % [Cafe.waiting(k), Cafe.queue_cap(k)], Color("ffbe1f")])
		bars.append(["Valoración", float(k["rating"]) / 5.0, "%s de 5" % dec(float(k["rating"])), Color("ff8fb8")])
	elif b.has("port"):
		var hb: Dictionary = Harbor.boat(b)
		if not hb.is_empty():
			bars.append(["Próximo barco", float(Harbor.boxes_in(b["port"]["orders"])) / float(hb["capacity"]), "%d / %d cajas" % [Harbor.boxes_in(b["port"]["orders"]), int(hb["capacity"])], Color("6db7f2")])
		bars.append(["En ruta", minf(1.0, (b["port"]["voyages"] as Array).size() / 6.0), "%d envíos" % (b["port"]["voyages"] as Array).size(), Color("ffbe1f")])
	elif b.has("rail"):
		var r: Dictionary = b["rail"]
		bars.append(["Importación", float(Harbor.boxes_in(r["orders"])) / float(Railway.capacity(r)), "%d / %d cajas" % [Harbor.boxes_in(r["orders"]), Railway.capacity(r)], Color("6db7f2")])
		bars.append(["Envíos listos", minf(1.0, Railway.ready_orders(c).size() / 6.0), "%d" % Railway.ready_orders(c).size(), Color("c9a5f0")])
	else:
		return bars
	var cap: int = c.till_cap(b)
	if not b.has("recycle"):
		bars.append(["Caja", float(b.get("till", 0)) / float(cap), "%s / %s monedas" % [Screen.fmt(int(b.get("till", 0))), Screen.fmt(cap)], Color("ffd21f")])
	return bars


func texts(b: Dictionary) -> Array:
	var id: String = str(b["kind"])
	var it: Dictionary = Catalog.item(id)
	var parts: Array = [["Para qué sirve", str(it.get("desc", ""))]]
	if b.has("factory"):
		var f: Dictionary = b["factory"]
		parts = [["Para qué sirve", "%s. %s" % [", ".join(Perks.kinds(f).map(func(k: int) -> String: return str(Catalog.product(k, id)["name"]))), it["desc"]]],
			["Cómo funciona", "1. Compras mercancía y llega un camión.\n2. Pasa por Recepción, Producción, Empaquetado y Expedición.\n3. Otro camión lleva el pedido y el dinero queda en la caja del edificio: tócalo en el mapa para cobrar.\nCada puesto lo juegas tú o lo cubre un trabajador."],
			["Residuos", "%s. %s" % [Recycle.waste_def(Recycle.waste_id(id))["name"], "Tu planta de reciclaje los recoge gratis." if not Recycle.plant_building(c).is_empty() else "Al llenarse el contenedor se apunta la retirada en los pagos de la semana: %s monedas por unidad." % dec(float(Recycle.waste_def(Recycle.waste_id(id))["fee"]))]]]
		var help: Array[String] = Trades.helpers(c, id)
		if not help.is_empty():
			parts.append(["Mercancía más barata", "Tienes %s: la mercancía cuesta un %d %% menos." % [" y ".join(help.map(func(h: String) -> String: return "tu planta de reciclaje" if h == "reciclaje" else str(Catalog.item(h)["name"]))), int(round(Trades.discount(c, id) * 100.0))]])
		var ax: Array[String] = []
		for a: Dictionary in Perks.annexes(id):
			var al: int = Perks.annex_level(f, str(a["id"]))
			ax.append("• %s · %s" % [a["name"], "nivel %d: %s" % [al, a["text"]] if al > 0 else "llega con el nivel %d de la fábrica" % int(a["level"])])
		parts.append(["Patio (sube solo con la fábrica)", "\n".join(ax)])
	elif b.has("school"):
		parts.append(["Ahora", "Tus empleados aprenden un %d %% más rápido mientras trabajan. %s." % [int(round((float(School.level_def(b["school"])["learn"]) - 1.0) * 100.0)), str(School.level_def(b["school"])["text"])]])
		parts.append(["Cursos", "Pulsa CURSOS y elige a quién apuntar. Sigue en su puesto y, al acabar, sube un nivel: más rápido, más preciso y con algo más de sueldo."])
		parts.append(["Práctica", "Mientras haya alguien en clase puedes jugar la práctica: cada estrella acorta su curso un 20 %."])
	elif b.has("fire"):
		parts.append(["Ahora", "%s." % str(FireHouse.level_def(b["fire"])["text"])])
		parts.append(["Avisos", "Cada %d minutos hay un aviso en el barrio. Pulsa SALIR y apaga el fuego: pagan hasta %s monedas, más cuantos más vecinos hay. Si no puedes, el aviso espera." % [int(float(FireHouse.cfg()["every"]) / 60.0), Screen.fmt(FireHouse.pay(c))]])
		parts.append(["De paso", "Al volver de un aviso, los bomberos arreglan las averías que tengas en las fábricas."])
	elif b.has("hall"):
		var w: String = Hood.worst(c)
		if Hood.cover(c, w) < 1.0:
			parts.push_front(["Falta " + str(Hood.NAMES[w]).to_lower(), str(Hood.advice(w)).left(1).to_upper() + str(Hood.advice(w)).substr(1) + "."])
		parts.append(["Cómo funciona", "Tus fábricas, tiendas y empleados cubren lo que necesitan los vecinos. Contentos, siguen llegando y sus casas crecen. Si algo falta, el barrio deja de crecer, pero no se va nadie."])
		parts.append(["Lo que ganas", "• El ayuntamiento te paga hasta %s monedas cada domingo.\n• Un %d %% más de clientes en tus tiendas.\n• Los pedidos llegan un %d %% más rápido.%s" % [Screen.fmt(Hood.weekly(c)), int(round((Hood.crowd(c) - 1.0) * 100.0)), int(round((Hood.orders(c) - 1.0) * 100.0)), "\n• Un candidato más al contratar." if Hood.candidates(c) > 3 else "\n• Con %d vecinos, un candidato más al contratar." % int(Hood.cfg()["extra_candidate"])]])
	elif b.has("recycle"):
		parts.append(["Cómo funciona", "Un camión recoge gratis la basura de tus fábricas. La clasificas en la cinta (o la clasifica un trabajador) y vendes el material recuperado."])
		parts.append(["Nivel 5", "Compra residuos a fábricas externas. Los peligrosos te los pagan a ti."])
	elif b.has("cafe"):
		parts.append(["Cómo funciona", "Los clientes hacen cola solos. Atiéndelos tú en un turno (cobras propinas) o contrata gente para que sirva mientras no estás."])
		parts.append(_goods_text(str(b["cafe"]["shop"])) if b["cafe"].has("shop") else ["Ingredientes", "Con tu fábrica de Alimentación, la leche y el zumo te cuestan un 60 % menos. Con la de Golosinas, los toppings y los granizados."])
	elif b.has("port"):
		parts.append(["Cómo funciona", "Contrata un barco. Trae mercancía más barata y se lleva los pedidos de exportación, que pagan más."])
		parts.append(["Del barco al tren", "Con la terminal a nivel 3, cada barco trae además contenedores de otras empresas. Pásalos con la grúa a la fila «Al tren» y cobras cuando el tren los entrega."])
	elif b.has("rail"):
		parts.append(["Cómo funciona", "1. Compra a granel desde Recepción (20 cajas).\n2. Cuando llegue el tren, desvíalo a la vía de carga.\n3. Descarga y carga los contenedores: los camiones hacen el resto."])
	return parts


func _goods_text(shop: String) -> Array:
	match shop:
		"supermercado":
			return ["Mercancía", "Con tus fábricas de Alimentación y Limpieza, sus productos te cuestan un 60 % menos."]
		"ropa":
			return ["Mercancía", "Con tu fábrica Textil, la ropa te cuesta un 60 % menos."]
	return ["Ingredientes", "Con tu fábrica de Alimentación, la harina, la carne y las verduras te cuestan un 60 % menos."]


func info(b: Dictionary) -> void:
	Kit.close_modals(s.ui)
	var lv: int = level_of(b)
	var col := Kit.modal(s.ui, name_of(b) + (" · Nivel %d" % lv if lv > 0 else ""))
	var list := Kit.vbox(8)
	var pic := Kit.hbox(0)
	pic.add_child(Kit.level_pic(str(b["kind"]), lv, 270))
	list.add_child(pic)
	for e: Array in stats(b):
		list.add_child(_stat_bar(str(e[0]), float(e[1]), str(e[2]), e[3]))
	for p: Array in texts(b):
		list.add_child(s.left_text(str(p[0]), 23, Color("c25b00")))
		list.add_child(s.left_text(str(p[1]), 20, Kit.NAVY, 600))
	col.add_child(Kit.scroll(list, minf(list.get_combined_minimum_size().y + 6.0, s.screen_h() - 420.0)))
	var back := Kit.button("VOLVER", Kit.BLUE, 22, 220, 64)
	back.name = "InfoBack"
	back.pressed.connect(func() -> void:
		Kit.close_modals(s.ui)
		if s is MapScreen:
			(s as MapScreen)._open_building(b))
	_center(col, back)


func _stat_bar(label: String, v: float, note: String, color: Color) -> Control:
	var row := Kit.hbox(10)
	var l := s.left_text(label, 20, Kit.NAVY)
	l.custom_minimum_size = Vector2(150, 0)
	row.add_child(l)
	var box := Control.new()
	box.custom_minimum_size = Vector2(430, 34)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.draw.connect(func() -> void:
		var bg := Kit.sb(Color("ddd6c6"), 17, Color.TRANSPARENT, 0, 0, 0)
		bg.shadow_size = 0
		box.draw_style_box(bg, Rect2(0, 0, 430, 34))
		if v > 0.02:
			var fg := Kit.sb(color, 17, Color.TRANSPARENT, 0, 0, 0)
			fg.shadow_size = 0
			box.draw_style_box(fg, Rect2(0, 0, maxf(34.0, 430.0 * clampf(v, 0.0, 1.0)), 34)))
	Kit.place(box, Kit.text(note, 18, Kit.NAVY), Vector2.ZERO, Vector2(430, 34))
	row.add_child(box)
	return row


# ---------------------------------------------------------------- escuela y bomberos
## Todos los empleados que pueden estudiar, primero los que están en clase.
func courses(b: Dictionary) -> void:
	Kit.close_modals(s.ui)
	var col := Kit.modal(s.ui, "Cursos")
	col.add_child(Kit.text("Aulas ocupadas: %d de %d" % [School.in_class(c).size(), School.rooms(c)], 22, Color("5a648c")))
	var all: Array[Dictionary] = School.pupils(c)
	all.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var a: int = (-10 if (x["w"] as Dictionary).has("class") else 0) + School.lv(x["w"])
		var z: int = (-10 if (y["w"] as Dictionary).has("class") else 0) + School.lv(y["w"])
		return a < z)
	var list := Kit.vbox(8)
	if all.is_empty():
		list.add_child(s.left_text("Aún no tienes empleados. Contrátalos con el botón EQUIPO de cualquier edificio.", 21, Kit.NAVY, 600))
	for i: int in all.size():
		list.add_child(_pupil(b, all[i], i))
	col.add_child(Kit.scroll(list, minf(700.0, maxf(1.0, all.size()) * 96.0 + 4.0)))
	if School.can_practice(c):
		var pr := Kit.button("JUGAR LA PRÁCTICA", Kit.ORANGE, 25, 460, 84)
		pr.name = "Practice"
		pr.pressed.connect(func() -> void: s.app.show_minigame(MachineScreen, int(b["uid"])))
		_center(col, pr)
		col.add_child(Kit.text("Cada estrella acorta los cursos un 20 %", 19, Color("5a648c")))


func _pupil(b: Dictionary, e: Dictionary, i: int) -> Control:
	var w: Dictionary = e["w"]
	var study: bool = w.has("class")
	var p := Kit.panel(Color("fff3c4") if study else Kit.WHITE, 18, 4, 8, Color("ffb400") if study else Color("c9d1e2"), 2)
	var r := Kit.hbox(10)
	r.add_child(Kit.thumb("person_%d" % int(w.get("look", absi(hash(str(w.get("name", "")))) % 6)), 66))
	var v := Kit.vbox(1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(s.left_text("%s · nivel %d" % [str(w["name"]), School.lv(w)], 22, Kit.NAVY, 0, true))
	v.add_child(s.left_text("%s · %s" % [name_of(c.factory_by_uid(int(e["uid"]))), str(e["where"]).to_lower()], 18, Color("5a648c"), 0, true))
	r.add_child(v)
	if study:
		r.add_child(Kit.text("Acaba en\n%s" % Plant.clock(School.left(c, w)), 19, Color("c25b00")))
	elif School.lv(w) >= Staff.MAX_LEVEL:
		r.add_child(Kit.text("Nivel\nmáximo", 19, Color("2a8a3a")))
	else:
		var bt := Kit.button("A NIVEL %d\n%s · %s" % [School.lv(w) + 1, Screen.fmt(School.cost(w)), Plant.clock(School.seconds(c, w))], Kit.GREEN, 17, 200, 66)
		bt.name = "Study_%d" % i
		bt.disabled = School.block(c, w) != ""
		bt.pressed.connect(func() -> void:
			School.enroll(c, w)
			Sfx.play("tap")
			Game.save()
			courses(b))
		r.add_child(bt)
	p.add_child(r)
	return p


## Salir a un aviso; si no hay, dice cuándo será el próximo.
func alert(b: Dictionary) -> void:
	if FireHouse.ready(c):
		s.app.show_minigame(FireScreen, int(b["uid"]))
	else:
		s.toast(FireHouse.status(c))
