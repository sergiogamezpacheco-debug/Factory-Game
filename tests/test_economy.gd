extends SceneTree
## godot --headless -s tests/test_economy.gd

var failures: int = 0


func _initialize() -> void:
	# Tablero (puzle guardado)
	var b := MatchBoard.new(11)
	check(b.find_groups().is_empty() and b.has_move(), "tablero tres en raya guardado sigue válido")

	# Temporadas
	var xmas: float = float(Time.get_unix_time_from_datetime_string("2026-12-15T12:00:00"))
	check(Seasons.name_at(xmas) == "Navidad" and Seasons.multiplier("toys", xmas) >= 3.0, "Navidad multiplica juguetes")
	var halloween: float = float(Time.get_unix_time_from_datetime_string("2026-10-28T12:00:00"))
	check(Seasons.multiplier("candy", halloween) >= 2.5, "Halloween multiplica golosinas")
	check(Seasons.multiplier("food", float(Time.get_unix_time_from_datetime_string("2026-03-10T12:00:00"))) == 1.0, "fuera de temporada x1 (día laborable)")

	# Mapa y construcción
	var c := Company.create()
	c.rng.seed = 5
	var row: int = c.road_row()
	var cell := Vector2i(16, row - 3)
	check(c.placement("alimentacion", cell, 0) == "ok", "fábrica junto a la carretera: verde")
	check(c.placement("alimentacion", Vector2i(16, row - 1), 0) == "ocupado", "encima de la carretera: rojo")
	check(c.placement("alimentacion", Vector2i(2, 2), 0) == "fuera", "zona bloqueada: rojo")
	var far: Dictionary = c.placement_info("alimentacion", Vector2i(16, 15), 0)
	check(str(far["status"]) == "ok_camino" and (far["path"] as Array).size() == 6 and int(far["cost"]) == 500 + 6 * 10, "lejos de la carretera: se construirá el tramo (%s, %d)" % [far["status"], (far["path"] as Array).size()])
	check(c.placement("limpieza", cell, 0) == "nivel", "limpieza bloqueada hasta nivel 5")
	var fb: Dictionary = c.place("alimentacion", cell, 0, "agro", "expres")
	check(not fb.is_empty() and c.coins == 1000, "construye alimentación (500)")
	check(c.placement("golosinas", Vector2i(22, row - 3), 0) == "limite", "nivel 1: una sola fábrica")
	var road: Dictionary = c.place("carretera", Vector2i(30, row - 1), 0)
	check(not road.is_empty() and c.connected_roads().has(Vector2i(30, row - 1)), "carretera conectada")
	var f: Dictionary = fb["factory"]
	check(c.puestos_for(f, "produccion") == 1 and c.puestos_for(f, "recepcion") == 1, "nivel 1: un puesto por sección")
	check(c.workers() == 0, "empieza sin trabajadores")

	# Cadena: recepción -> producción -> empaquetado -> expedición
	check(int(f["incoming"]) == 10 and c.can_play(f, "recepcion"), "primer lote en recepción")
	check(int(f["expired"]) == 1 and c.bad_boxes(f) == 2, "primer lote: 1 rota y 1 caducada")
	check(c.play_block(f, "produccion") != "" and not c.can_play(f, "produccion"), "cadena: sin mercancía no se produce")
	check(c.play_block(f, "empaquetado") != "" and c.play_block(f, "expedicion") != "", "cadena: sin productos no se empaqueta ni se expide")
	var chk := ReceptionCheck.new(3, 20000, 1, int(f["incoming"]) - c.bad_boxes(f), int(f["defects"]), int(f["expired"]))
	var accepted_bad: bool = false
	while not chk.done():
		var bx: Dictionary = chk.current()
		var ok: bool = chk.should_accept(bx)
		if str(bx["defect"]) == "caducada" and not accepted_bad:
			accepted_bad = true
			ok = true
		chk.decide(ok, int(bx["kind"]))
	var coins_r: int = c.coins
	var fine: int = c.bad_accept_fine(f)
	var refund: int = int(round(float(f["price_now"]) * c.box_units()))
	c.finish_reception(f, chk, chk.stars())
	check(int(f["incoming"]) == 0 and int(f["stock"]) == 24, "recepción: 8 cajas buenas = 24 uds (%d)" % int(f["stock"]))
	check(c.coins == coins_r + refund - fine + 5 * chk.stars(), "aceptar la caducada multa y la rota se devuelve")
	check(int(f["defects"]) == 0 and int(f["expired"]) == 0, "defectos revisados")
	check(c.can_play(f, "produccion"), "con mercancía ya se puede producir")
	var made: Array[int] = [3, 3, 3, 3]
	c.finish_production(f, 12, made, 3)
	check(int(f["stock"]) == 12 and f["products"] == [3, 3, 3, 3], "producción consume y produce")
	f["products"] = [20, 20, 20, 20]
	var pk: Array[int] = c.packable_orders(f)
	check(pk.size() == 2 and c.pack_order(f, pk[0]), "empaqueta un pedido")
	var coins0: int = c.coins
	check(c.ship_packed(f, 3) == 1 and (f["shipments"] as Array).size() == 1, "expedición envía lo preparado")
	c.time_offset += 200.0
	c.tick(0.01)
	check(c.coins > coins0 and (f["shipments"] as Array).is_empty(), "el cliente paga")

	# Envío parcial: con parte de un pedido se puede empaquetar
	var cpar := Company.create()
	var bpar: Dictionary = cpar.place("golosinas", Vector2i(16, cpar.road_row() - 3), 0, "dulcemix", "expres")
	var fpar: Dictionary = bpar["factory"]
	fpar["orders"] = [{"client": "Kiosco", "need": [6, 4, 0, 0], "unit_price": 7.0, "xp": 20, "packed": false}]
	fpar["products"] = [5, 0, 0, 0]
	check(cpar.packable_orders(fpar).is_empty() and cpar.work_block(fpar, "empaquetado") == "", "parcial: se puede empaquetar con 5 de 10")
	check(cpar.split_partial(fpar) and (fpar["orders"] as Array).size() == 2, "parcial: se separa la parte disponible")
	var part: Dictionary = fpar["orders"][0]
	check(part["need"] == [5, 0, 0, 0] and bool(part["partial"]) and fpar["orders"][1]["need"] == [1, 4, 0, 0], "parcial: 5 se envían y quedan 5 pendientes")
	check(cpar.packable_orders(fpar) == [0] and cpar.pack_order(fpar, 0), "parcial: se empaqueta la parte")
	fpar["products"] = [2, 0, 0, 0]
	check(cpar.partial_take(fpar).is_empty(), "parcial: con menos de 4 útiles no")

	# Carretera automática y conexión posterior
	var c4 := Company.create()
	var b4: Dictionary = c4.place("golosinas", Vector2i(18, 15), 0, "dulcemix", "expres")
	check(not b4.is_empty() and c4.has_road_access(b4) and c4.buildings.size() > 1, "construir lejos crea la carretera (%d tramos)" % (c4.buildings.size() - 1))
	check(c4.road_side(b4) != Vector2i.ZERO, "lado de la carretera detectado")
	var b5: Dictionary = c4.place("almacen", Vector2i(28, 15), 0, "", "", false)
	check(not b5.is_empty() and not c4.has_road_access(b5), "sin conectar si se pide")
	check(c4.connect_road(b5) > 0 and c4.has_road_access(b5), "CONECTAR CARRETERA después")
	c4.coins = 5000
	var b6: Dictionary = c4.place("almacen", Vector2i(31, c4.road_row() - 2), 0)
	check(c4.road_side(b6) == Vector2i(0, 1), "junto a la principal: carretera al sur")
	var sup: Dictionary = Catalog.factory_type("jugueteria")["suppliers"][0]
	var toy_chk := ReceptionCheck.new(1, 20000, 1, -1, 3, -1, false)
	var toy_bad: int = 0
	var toy_exp: int = 0
	for bx: Dictionary in toy_chk.boxes:
		toy_bad += 1 if str(bx["defect"]) != "" else 0
		toy_exp += 1 if str(bx["defect"]) == "caducada" else 0
	check(toy_bad == 3 and toy_exp == 0, "práctica de juguetes: cajas rotas y mojadas, ninguna caducada")
	check(float(sup["expired_rate"]) == 0.0 and not bool(Catalog.factory_type("jugueteria")["expires"]), "los juguetes no caducan")

	# Río, mar y puerto
	var cp := Company.create()
	cp.rng.seed = 9
	cp.coins = 100000
	check(cp.is_water(Vector2i(34, 5)) and not cp.is_sea(Vector2i(34, 5)) and cp.is_sea(Vector2i(20, 40)) and cp.is_sea(Vector2i(45, 30)) and not cp.is_water(Vector2i(20, 20)) and not cp.is_water(Vector2i(31, 18)), "canal al este y mar al sur")
	check(cp.is_sea(Vector2i(20, cp.open_rect().end.y)), "el mar toca el terreno: sin zona intermedia")
	cp.unlock_all = true
	check(cp.placement("alimentacion", Vector2i(34, 16), 0) == "agua", "no se construye en el agua")
	var br: Dictionary = cp.placement_info("carretera", Vector2i(34, 10), 0)
	check(str(br["status"]) == "ok" and int(br["cost"]) == 60, "carretera sobre el agua = puente")
	cp.unlock_all = false
	check(cp.placement("puerto", Vector2i(24, 31), 0) == "nivel", "puerto bloqueado hasta nivel 10")
	var xp10: int = 0
	for i: int in 9:
		xp10 += int(Catalog.data()["levels_xp"][i])
	cp.add_xp(xp10)
	check(cp.level == 10 and xp10 <= 6000, "nivel 10 con %d exp (relativamente rápido)" % xp10)
	check(cp.placement("puerto", Vector2i(20, 20), 0) == "orilla", "puerto lejos del agua: no")
	var fp: Dictionary = cp.place("alimentacion", Vector2i(16, cp.road_row() - 3), 0, "agro", "expres")
	var ff: Dictionary = fp["factory"]
	var pb: Dictionary = cp.place("puerto", Vector2i(24, 31), 0)
	check(not pb.is_empty() and pb["quay"] == Vector2i(0, 1) and cp.has_road_access(pb), "puerto en primera línea de mar, muelle al sur y con carretera")
	check(cp.placement("puerto", Vector2i(16, 31), 0) == "un_puerto", "solo un puerto")
	var pp: Dictionary = pb["port"]
	check(not Harbor.export_open(cp) and Harbor.contract(cp, pp, "ferry") != "", "sin barco no hay exportación; el ferry pide nivel 2")
	check(Harbor.contract(cp, pp, "pequeno") == "" and str(pp["state"]) == "viaje" and Harbor.export_open(cp), "contrata el barco pequeño")
	check(Harbor.buy_import(cp, ff, int(fp["uid"]))["ok"] and Harbor.buy_import(cp, ff, int(fp["uid"]))["ok"], "importa dos lotes")
	check(not Harbor.buy_import(cp, ff, int(fp["uid"]))["ok"], "el barco pequeño no admite un tercer lote (20 cajas)")
	ff["export_timer"] = 999.0
	cp.tick(0.1)
	check(cp.export_orders(ff) == 1, "aparece un pedido de exportación")
	var eo: Dictionary = {}
	for o: Dictionary in ff["orders"]:
		if bool(o.get("export", false)):
			eo = o
	eo["packed"] = true
	check(cp.packed_orders(ff).is_empty(), "la exportación no sale en camión")
	cp.time_offset += 100.0
	cp.tick(0.1)
	check(str(pp["state"]) == "esperando" and (pp["cargo"] as Array).size() == 2, "llega el barco con la importación")
	check(Harbor.play_block(cp, "atraque") == "" and Harbor.play_block(cp, "grua") != "", "primero atraque, después grúa")
	Harbor.finish_docking(cp, 3, false)
	var conts: Array[Dictionary] = Harbor.containers(cp)
	check(conts.size() == 3, "2 contenedores de importación y 1 de exportación (%d)" % conts.size())
	var inc0: int = int(ff["incoming"])
	for ct: Dictionary in conts:
		Harbor.move_container(cp, ct)
	check(int(ff["incoming"]) == inc0 + 20, "la importación llega a Recepción")
	Harbor.finish_crane(cp, 3, 3)
	check(str(pp["state"]) == "viaje" and (pp["voyages"] as Array).size() == 1, "el barco zarpa con la exportación")
	var coins_e: int = cp.coins
	cp.time_offset += 200.0
	cp.tick(0.1)
	check(cp.coins > coins_e and (pp["voyages"] as Array).is_empty(), "el cliente extranjero paga")
	check(Harbor.upgrade(cp, pp) and Harbor.contract(cp, pp, "ferry") == "" and Harbor.capacity(pb) == 60, "puerto nivel 2: ferry de 60 cajas")
	cp.hire(pp, "atraque", 0, cp.candidates()[0])
	cp.hire(pp, "grua", 0, cp.candidates()[0])
	check(cp.workers() == 2 and cp.salaries_per_min() > 0.0, "trabajadores del puerto cobran")
	Harbor.buy_import(cp, ff, int(fp["uid"]))
	cp.time_offset += 400.0
	cp.tick(0.1)
	for i: int in 30:
		cp.tick(5.0)
	check(str(pp["state"]) == "viaje" and (pp["cargo"] as Array).is_empty(), "amarrador y gruista lo hacen solos")
	var dp: Dictionary = JSON.parse_string(JSON.stringify(cp.to_dict()))
	var cp2 := Company.from_dict(dp)
	check(not cp2.port().is_empty() and cp2.port()["quay"] == Vector2i(0, 1) and str(cp2.port()["port"]["boat"]) == "ferry", "guardar y cargar el puerto")
	# Partida antigua con un edificio sobre el río
	var old := Company.create()
	old.buildings.append({"uid": 50, "kind": "almacen", "cell": Vector2i(34, 16), "rot": 0})
	check(old.relocate_off_water() == 1 and not old.rect_has_water(old.footprint("almacen", old.buildings[0]["cell"], 0)), "edificio antiguo sobre el agua se mueve a tierra")
	# Puerto de una partida antigua (en la antigua dársena): se mueve a la costa
	var oldp := Company.create()
	oldp.buildings.append({"uid": 60, "kind": "puerto", "cell": Vector2i(29, 20), "rot": 0, "quay": Vector2i(0, -1), "port": Harbor.new_port()})
	check(oldp.relocate_port_to_shore() and oldp.port_quay(oldp.footprint("puerto", oldp.port()["cell"], int(oldp.port()["rot"]))) != Vector2i.ZERO and oldp.has_road_access(oldp.port()), "puerto antiguo recolocado en la costa con carretera")

	# Trabajadores
	var cand: Array[Dictionary] = c.candidates()
	check(cand.size() == 3 and float(cand[0]["speed"]) > 0.0, "agencia con 3 candidatos")
	c.coins = 5000
	check(c.hire(f, "produccion", 0, cand[0]) and c.workers() == 1, "contrata en producción")
	var st: int = int(f["stock"])
	c.tick(30.0)
	check(int(f["stock"]) < st, "el trabajador produce solo")
	check(c.upgrade(f) and c.factory_level(f) == 2, "mejora la fábrica a nivel 2 (sin obra)")
	check(Plant.section_block(c, f, "produccion") == "" and Plant.upgrade_section(c, f, "produccion") and c.puestos_for(f, "produccion") == 2 and (f["sections"]["produccion"] as Array).size() == 2, "mejora la sección: 2º puesto de producción")
	check(Plant.section_block(c, f, "produccion") != "", "la sección no supera el nivel de la fábrica")
	check(Plant.factory_block(c, f) != "", "para el nivel 3 faltan secciones a nivel 2")

	# Niveles
	var c2 := Company.create()
	c2.add_xp(100 + 250 + 450 + 700)
	check(c2.level == 5 and c2.unlocked("limpieza") and c2.max_factories() == 5, "nivel 5 con 1.500 exp: abre la 2ª tanda")

	# Guardado
	var d: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict()))
	var c3 := Company.from_dict(d)
	check(c3.factories().size() == 1 and c3.buildings.size() == 2 and c3.workers() == 1, "guardar y cargar")
	check(c3.factories()[0]["cell"] == cell, "posición guardada")
	# Tutorial: partida nueva empieza en el paso 0; partida antigua con fábricas lo da por hecho
	check(Company.create().tutorial == 0, "partida nueva: tutorial al principio")
	var old_save: Dictionary = d.duplicate(true)
	old_save.erase("tutorial")
	check(Company.from_dict(old_save).tutorial == 99, "partida antigua con fábricas: tutorial terminado")
	c.tutorial = 4
	check(Company.from_dict(JSON.parse_string(JSON.stringify(c.to_dict()))).tutorial == 4, "el paso del tutorial se guarda")

	# Niveles de sección, obra, averías, técnico, mantenimiento, robots
	var cl := Company.create()
	cl.coins = 10000000
	cl.add_xp(100 + 250 + 450 + 700 + 600 + 700 + 850 + 1000 + 1200 + 3000 + 4000 + 5000)
	var fl: Dictionary = cl.place("alimentacion", Vector2i(16, cl.road_row() - 3), 0, "dulcemix", "expres")["factory"]
	cl.stats["orders_shipped"] = 100
	for lv: int in range(1, 6):
		for s: String in Company.SECTIONS:
			while Plant.section_level(fl, s) < lv:
				Plant.upgrade_section(cl, fl, s)
		check(cl.upgrade(fl), "obra al nivel %d" % (lv + 1))
		if Plant.building(fl):
			check(Plant.factory_block(cl, fl) != "", "no hay dos obras a la vez")
			cl.time_offset += Plant.build_seconds_for_level(lv) + 1.0
			cl.tick(0.1)
	check(cl.factory_level(fl) == 6, "fábrica a nivel 6 (automatizable)")
	for s: String in Company.SECTIONS:
		Plant.upgrade_section(cl, fl, s)
	check(Plant.robots(fl) == 4 and cl.puestos_for(fl, "produccion") == 1, "nivel 6: 4 robots y un solo puesto humano")
	check(Plant.costs_per_min(fl) > 0.0, "los robots gastan electricidad")
	fl["incoming"] = 20
	fl["fault"] = {}
	var incl0: int = int(fl["incoming"])
	for i: int in 30:
		cl.tick(1.0)
		if not (fl["fault"] as Dictionary).is_empty():
			Plant.repair(cl, fl)
	check(int(fl["incoming"]) < incl0, "los robots trabajan solos")
	Plant.breakdown(cl, fl, "produccion", "media")
	check(Plant.blocked(fl, "produccion") and cl.work_block(fl, "produccion") != "", "avería media: sección parada")
	check(Plant.call_technician(cl, fl), "llama al técnico")
	cl.time_offset += 400.0
	cl.tick(0.1)
	check((fl["fault"] as Dictionary).is_empty(), "el técnico repara la avería")
	Plant.breakdown(cl, fl, "recepcion", "leve")
	check(not Plant.blocked(fl, "recepcion") and Plant.speed_mult(fl, "recepcion") < 1.0, "avería leve: la sección va más lenta")
	Plant.repair(cl, fl)
	fl["wear"]["empaquetado"] = 70.0
	check(Plant.maintain(cl, fl, "empaquetado") and Plant.wear(fl, "empaquetado") == 0.0, "mantenimiento: desgaste a cero")
	check(Plant.hire_mechanic(cl, fl, "Rosa") and not (fl["mechanic"] as Dictionary).is_empty(), "contrata al equipo de mantenimiento")
	var low := Company.create()
	var fl2: Dictionary = low.place("alimentacion", Vector2i(16, low.road_row() - 3), 0, "dulcemix", "expres")["factory"]
	fl2["wear"]["produccion"] = 99.0
	Plant.add_wear(low, fl2, "produccion", 5.0)
	check((fl2["fault"] as Dictionary).is_empty(), "sin averías antes del nivel 4 de empresa")
	check(not Plant.map_icon(low, fl2).is_empty(), "icono de aviso sobre la fábrica")

	# Misiones y logros
	var cg := Company.create()
	Goals.tick(cg)
	var dl: Array[Dictionary] = Goals.daily(cg)
	check(dl.size() == 3, "3 misiones diarias")
	cg.stat(str(cg.goals["daily"][0]["stat"]), 100000)
	var coins_before: int = cg.coins
	check(Goals.claim_daily(cg, str(dl[0]["id"])) and cg.coins > coins_before, "cobra una misión diaria")
	check(not Goals.weekly(cg).is_empty(), "cadena semanal activa")
	cg.stat("boxes_checked", 150)
	var gems0: int = cg.gems
	check(Goals.pending(cg) > 0 and Goals.claim_achievement(cg, "halcon") and cg.gems == gems0 + 2, "logro bronce: +2 gemas")
	var dg: Dictionary = JSON.parse_string(JSON.stringify(cg.to_dict()))
	check(int(Company.from_dict(dg).goals["ach"]["halcon"]) == 1, "los logros se guardan")

	print("ECONOMIA: %d fallos" % failures)
	quit(1 if failures > 0 else 0)


func check(ok: bool, name: String) -> void:
	print(("OK    " if ok else "FALLO ") + name)
	if not ok:
		failures += 1
