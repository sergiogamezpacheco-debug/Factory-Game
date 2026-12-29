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
	var cell := Vector2i(5, 5)
	check(c.plot_at(cell)["id"] == "A1" and c.placement("alimentacion", cell, 0) == "ok", "parcela A1 libre: verde")
	check(c.placement("alimentacion", Vector2i(24, 5), 0) == "fuera", "sobre la avenida no hay parcela")
	check(c.placement("alimentacion", Vector2i(30, 5), 0) == "zona", "distrito industrial cerrado")
	check(c.placement("alimentacion", Vector2i(20, 5), 0) == "no_cabe", "una fábrica no cabe en una parcela pequeña")
	check(c.placement("almacen", Vector2i(20, 5), 0) == "no_cabe", "el almacén ya no va en parcela: se monta en el patio")
	check(c.plots().size() == 25 and c.plot_rect(c.plot("A1")).size == Vector2i(8, 6), "25 parcelas; las de fábrica, de 8×6")
	check(c.placement("limpieza", cell, 0) == "nivel", "limpieza bloqueada hasta nivel 5")
	var fb: Dictionary = c.place("alimentacion", Vector2i(6, 6), 0, "agro", "expres")
	check(not fb.is_empty() and c.coins == 1000 and fb["plot"] == "A1" and fb["cell"] == Vector2i(3, 4), "construye alimentación (500) en su parcela")
	check(not c.building_on("A1").is_empty(), "la parcela queda ocupada")
	check(c.placement("golosinas", Vector2i(12, 5), 0) == "limite", "nivel 1: una sola fábrica")
	check(c.road_side(fb) == Vector2i(0, 1) and c.has_road_access(fb), "la parcela da a la calle por el sur")
	check(c.road_cells().has(Vector2i(24, 5)) and c.road_cells()[Vector2i(0, 1)] == "hw", "calles fijas y autovía")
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
	var refund: int = c.refund_box(f)
	check(refund == int(round(float(f["price_now"]) * c.box_units() * 0.5)), "el proveedor barato devuelve la mitad")
	c.finish_reception(f, chk, chk.stars())
	check(int(f["incoming"]) == 0 and int(f["stock"]) == 24, "recepción: 8 cajas buenas = 24 uds (%d)" % int(f["stock"]))
	check(c.coins == coins_r + refund - fine + 5 * chk.stars(), "aceptar la caducada multa y la rota se devuelve")
	check(int(f["defects"]) == 0 and int(f["expired"]) == 0, "defectos revisados")
	check(c.can_play(f, "produccion"), "con mercancía ya se puede producir")
	var made: Array[int] = [3, 3, 3, 3]
	c.finish_production(f, 12, made, 3)
	check(int(f["stock"]) == 12 and f["products"] == [3, 3, 3, 3, 0, 0, 0, 0], "producción consume y produce")
	f["products"] = [20, 20, 20, 20]
	var pk: Array[int] = c.packable_orders(f)
	check(pk.size() == 2 and c.pack_order(f, pk[0]), "empaqueta un pedido")
	var coins0: int = c.coins
	var fee: int = c.ship_quote(f)
	check(fee >= 20, "enviar con la mejor empresa cuesta %d" % fee)
	check(c.ship_packed(f, 3) == 1 and (f["shipments"] as Array).size() == 1, "expedición envía lo preparado")
	c.time_offset += 200.0
	c.tick(0.01)
	check(c.till_total() > 0 and c.coins == coins0 - fee and (f["shipments"] as Array).is_empty(), "el cliente paga")

	# Acabado: opcional, desde el nivel 3 y con extra en el precio
	var ca := Company.create()
	var fa: Dictionary = ca.place("golosinas", Vector2i(5, 5), 0, "dulcemix", "expres")["factory"]
	fa["products"] = [10, 4, 0, 0, 0, 0, 0, 0]
	check((fa["sections"]["acabado"] as Array).is_empty() and ca.play_block(fa, "acabado").contains("nivel 3"), "acabado cerrado antes del nivel 3")
	check(not Plant.factory_reqs(ca, fa).any(func(r: Dictionary) -> bool: return str(r["text"]).contains("Acabado")), "acabado no cuenta para subir de nivel")
	fa["level"] = 3
	Plant.ensure(fa)
	check(ca.can_play(fa, "acabado") and (fa["sections"]["acabado"] as Array).size() == Plant.puestos_for(fa, "acabado"), "acabado abierto en el nivel 3")
	fa["orders"] = [{"client": "Kiosco", "need": [6, 0, 0, 0, 0, 0, 0, 0], "unit_price": 10.0, "xp": 20, "packed": false}]
	check(int(ca.finish_queue(fa)[0][0]) == 0, "primero lo que piden los pedidos")
	var plain: int = ca.order_value(fa, fa["orders"][0])
	ca.finish_finishing(fa, [4, 9, 0, 0, 0, 0, 0, 0] as Array[int], 3)
	check(int(fa["finished"][0]) == 4 and int(fa["finished"][1]) == 4, "nunca hay más acabados que productos")
	check(ca.pack_order(fa, 0) and int(fa["orders"][0]["finished"]) == 4 and int(fa["finished"][0]) == 0 and int(fa["products"][0]) == 4, "se empaquetan antes los acabados")
	check(ca.order_value(fa, fa["orders"][0]) == plain + ca.finish_extra(fa, fa["orders"][0]) and ca.finish_extra(fa, fa["orders"][0]) == int(round(plain * 0.15 * 4.0 / 6.0)), "extra del 15 %% por unidad acabada (%d + %d)" % [plain, ca.finish_extra(fa, fa["orders"][0])])
	fa["orders"] = []
	fa["order_timer"] = -9999.0
	fa["sections"]["acabado"][0]["worker"] = {"name": "Ana", "speed": 1.0, "precision": 1.0, "salary": 1.0}
	for i: int in 28:
		ca.tick(1.0)
	check(int(fa["finished"][0]) == 4 and ca.work_block(fa, "acabado") != "", "el trabajador acaba lo que queda y para (%s)" % str(fa["finished"]))
	var sa: Dictionary = JSON.parse_string(JSON.stringify(ca.to_dict()))
	check(int(Company.from_dict(sa).factories()[0]["factory"]["finished"][1]) == 4, "los acabados se guardan")
	var olda: Dictionary = sa["buildings"][0]["factory"]
	olda.erase("finished")
	olda["sections"].erase("acabado")
	olda.erase("synced")
	olda["wear"].erase("acabado")
	var gained: Dictionary = Company.from_dict(sa).factories()[0]["factory"]
	check((gained["sections"]["acabado"] as Array).size() == Plant.puestos_for(gained, "acabado") and (gained["finished"] as Array).size() == 8, "partida antigua: gana el puesto de Acabado")

	# Prima por rapidez: +20 % antes de su hora, sin castigo después
	var cru := Company.create()
	var fru: Dictionary = cru.place("golosinas", Vector2i(5, 5), 0, "dulcemix", "expres")["factory"]
	var got: Array[int] = []
	for late: bool in [false, true]:
		fru["shipments"] = []
		fru["orders"] = [{"client": "Kiosco", "need": [6, 4, 0, 0], "unit_price": 7.0, "xp": 20, "packed": true, "rush": cru.now() + (-5.0 if late else 60.0)}]
		cru.ship_packed(fru, 3)
		got.append(int(fru["shipments"][0]["value"]))
	check(got[0] == int(round(got[1] * 1.2)) and got[1] > 0, "prima por rapidez +20 %% y tarde sin castigo (%d / %d)" % got)
	check(cru.new_order(fru).has("rush"), "los pedidos nuevos llevan hora de prima")

	# Envío parcial: con parte de un pedido se puede empaquetar
	var cpar := Company.create()
	var bpar: Dictionary = cpar.place("golosinas", Vector2i(5, 5), 0, "dulcemix", "expres")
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

	# Parcelas: E4 da al norte, las especiales solo admiten su instalación
	var c4 := Company.create()
	c4.coins = 50000
	var b4: Dictionary = c4.place("golosinas", Vector2i(32, 22), 0, "dulcemix", "expres")
	check(not b4.is_empty() and b4["plot"] == "E3" and c4.road_side(b4) == Vector2i(0, -1), "parcela E3 mira al norte")
	c4.unlock_all = true
	check(c4.placement("laboratorio", Vector2i(40, 29), 0) == "no_cabe" and c4.placement("logistica", Vector2i(40, 29), 0) == "ok", "la parcela logística solo admite el centro logístico")
	check(c4.free_plots_for("tren").size() == 1, "una sola terminal de tren")
	var sup: Dictionary = Catalog.factory_type("jugueteria")["suppliers"][0]
	var toy_chk := ReceptionCheck.new(1, 20000, 1, -1, 3, -1, false)
	var toy_bad: int = 0
	var toy_exp: int = 0
	for bx: Dictionary in toy_chk.boxes:
		toy_bad += 1 if str(bx["defect"]) != "" else 0
		toy_exp += 1 if str(bx["defect"]) == "caducada" else 0
	check(toy_bad == 3 and toy_exp == 0, "práctica de juguetes: cajas rotas y mojadas, ninguna caducada")
	check(float(sup["expired_rate"]) == 0.0 and not bool(Catalog.factory_type("jugueteria")["expires"]), "los juguetes no caducan")

	# Mar y puerto
	var cp := Company.create()
	cp.rng.seed = 9
	cp.coins = 100000
	check(cp.is_sea(Vector2i(20, 41)) and not cp.is_water(Vector2i(20, 40)) and not cp.is_water(Vector2i(20, 20)), "el mar empieza en la fila 41")
	check(cp.placement("puerto", Vector2i(30, 39), 0) == "nivel", "puerto bloqueado hasta nivel 10")
	var xp10: int = 0
	for i: int in 9:
		xp10 += int(Catalog.data()["levels_xp"][i])
	cp.add_xp(xp10)
	check(cp.level == 10 and xp10 <= 6000, "nivel 10 con %d exp (relativamente rápido)" % xp10)
	check(cp.placement("puerto", Vector2i(5, 5), 0) == "no_cabe", "el puerto solo va en el muelle")
	var fp: Dictionary = cp.place("alimentacion", Vector2i(5, 5), 0, "agro", "expres")
	var ff: Dictionary = fp["factory"]
	var pb: Dictionary = cp.place("puerto", Vector2i(30, 39), 0)
	check(not pb.is_empty() and pb["quay"] == Vector2i(0, 1) and pb["plot"] == "PUERTO", "puerto en el muelle, mirando al mar")
	check(cp.placement("puerto", Vector2i(26, 39), 0) == "ocupado", "solo un puerto")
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
	check(cp.transit_boxes(ff) == 20 and int(ff["incoming"]) == inc0, "la importación sale del puerto en camión")
	cp.time_offset += 30.0
	cp.tick(0.1)
	check(int(ff["incoming"]) == inc0 + 20, "la importación llega a Recepción")
	Harbor.finish_crane(cp, 3, 3)
	check(str(pp["state"]) == "viaje" and (pp["voyages"] as Array).size() == 1, "el barco zarpa con la exportación")
	var coins_e: int = cp.coins
	cp.time_offset += 200.0
	cp.tick(0.1)
	check(cp.coins + cp.till_total() > coins_e and (pp["voyages"] as Array).is_empty(), "el cliente extranjero paga")
	check(Harbor.upgrade(cp, pp) and Harbor.contract(cp, pp, "ferry") == "" and Harbor.capacity(pb) == 60, "puerto nivel 2: ferry de 60 cajas")
	cp.hire(pp, "atraque", 0, cp.candidates()[0])
	cp.hire(pp, "grua", 0, cp.candidates()[0])
	check(cp.workers() == 2 and Payroll.ceiling(cp) > 0, "trabajadores del puerto cobran")
	Harbor.buy_import(cp, ff, int(fp["uid"]))
	cp.time_offset += 400.0
	cp.tick(0.1)
	for i: int in 30:
		cp.tick(5.0)
	check(str(pp["state"]) == "viaje" and (pp["cargo"] as Array).is_empty(), "amarrador y gruista lo hacen solos")
	var dp: Dictionary = JSON.parse_string(JSON.stringify(cp.to_dict()))
	var cp2 := Company.from_dict(dp)
	check(not cp2.port().is_empty() and cp2.port()["quay"] == Vector2i(0, 1) and str(cp2.port()["port"]["boat"]) == "ferry", "guardar y cargar el puerto")
	# Partida del mapa antiguo: los edificios pasan a parcelas y las carreteras desaparecen
	var oldd: Dictionary = JSON.parse_string(JSON.stringify(cp.to_dict()))
	oldd.erase("map_v")
	oldd["buildings"].append({"uid": 90, "kind": "carretera", "cell": [16, 23], "rot": 0})
	oldd["buildings"].append({"uid": 91, "kind": "almacen", "cell": [31, 22], "rot": 0})
	for raw: Dictionary in oldd["buildings"]:
		raw.erase("plot")
	var mig := Company.from_dict(oldd)
	var kinds: Array = []
	var plots_ok: bool = true
	for bm: Dictionary in mig.buildings:
		kinds.append(bm["kind"])
		plots_ok = plots_ok and bm.has("plot") and mig.fits(str(bm["kind"]), mig.plot(str(bm["plot"])))
	check(not "carretera" in kinds and not "almacen" in kinds and mig.migration_refund == 300 and plots_ok and mig.pending_note != "", "migración al mapa por distritos")
	check(str(mig.port()["plot"]) == "PUERTO" and mig.port()["quay"] == Vector2i(0, 1), "el puerto migrado va al muelle")

	# Trabajadores
	var cand: Array[Dictionary] = c.candidates()
	check(cand.size() == 3 and float(cand[0]["speed"]) > 0.0, "agencia con 3 candidatos")
	c.coins = 5000
	check(c.hire(f, "produccion", 0, cand[0]) and c.workers() == 1, "contrata en producción")
	var st: int = int(f["stock"])
	c.tick(30.0)
	check(int(f["stock"]) < st, "el trabajador produce solo")
	check(c.upgrade(f) and c.factory_level(f) == 2, "mejora la fábrica a nivel 2 (sin obra)")
	check((f["sections"]["produccion"] as Array).size() == 2 and Plant.section_level(f, "produccion") == 2, "al subir la fábrica sube todo: 2º puesto de producción")

	# Niveles
	var c2 := Company.create()
	c2.add_xp(100 + 250 + 450 + 700)
	check(c2.level == 5 and c2.unlocked("limpieza") and c2.max_factories() == 5, "nivel 5 con 1.500 exp: abre la 2ª tanda")

	# Guardado
	var d: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict()))
	var c3 := Company.from_dict(d)
	check(c3.factories().size() == 1 and c3.buildings.size() == 1 and c3.workers() == 1, "guardar y cargar")
	check(c3.factories()[0]["plot"] == "A1" and c3.factories()[0]["cell"] == Vector2i(3, 4) and int(c3.factories()[0]["factory"]["level"]) == 2, "parcela y nivel guardados")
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
	var fl: Dictionary = cl.place("alimentacion", Vector2i(5, 5), 0, "dulcemix", "expres")["factory"]
	cl.stats["orders_shipped"] = 1000
	cl.add_xp(3000000)
	check(not cl.place("reciclaje", Vector2i(3, 22), 0).is_empty(), "planta de reciclaje en su parcela")
	for lv: int in range(1, 10):
		check(cl.upgrade(fl), "obra al nivel %d" % (lv + 1))
		if Plant.building(fl):
			check(Plant.factory_block(cl, fl) != "", "no hay dos obras a la vez")
			cl.time_offset += Plant.build_seconds_for_level(lv) + 1.0
			cl.tick(0.1)
	check(cl.factory_level(fl) == 10, "fábrica a nivel 10")
	check(Plant.robots(fl) == 5 and cl.puestos_for(fl, "produccion") == 1, "nivel 10: 5 robots y un solo puesto humano")
	check(Plant.power_per_min(fl) > 0.0, "los robots gastan electricidad")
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
	var fl2: Dictionary = low.place("alimentacion", Vector2i(5, 5), 0, "dulcemix", "expres")["factory"]
	fl2["wear"]["produccion"] = 99.0
	Plant.add_wear(low, fl2, "produccion", 5.0)
	check((fl2["fault"] as Dictionary).is_empty(), "sin averías antes del nivel 4 de empresa")
	check(not Plant.map_icon(low, fl2).is_empty(), "icono de aviso sobre la fábrica")

	# Residuos y planta de reciclaje
	var cr := Company.create()
	cr.coins = 100000
	cr.add_xp(100 + 250 + 450 + 700)
	var frb: Dictionary = cr.place("alimentacion", Vector2i(5, 5), 0, "agro", "expres")
	var fr: Dictionary = frb["factory"]
	Recycle.add_waste(cr, fr, "recepcion", 10)
	check(Recycle.waste_total(fr) > 0.0, "las secciones dejan residuos")
	var c_before: int = cr.coins
	Recycle.add_waste(cr, fr, "recepcion", 200)
	check(Recycle.waste_total(fr) < 1.0 and cr.coins == c_before and int(Payroll.pending(cr)["residuos"]) > 0, "sin planta: la recogida municipal va a los pagos de la semana")
	check(Recycle.waste_id("alimentacion") == "alimentario" and (fr["waste"] as Dictionary).keys() == ["alimentario"], "cada fábrica genera un solo tipo de residuo")
	check(cr.placement("reciclaje", Vector2i(12, 5), 0) == "no_cabe", "la planta solo va en su parcela")
	var pb2: Dictionary = cr.place("reciclaje", Vector2i(3, 22), 0)
	check(not pb2.is_empty() and pb2.has("recycle") and cr.placement("reciclaje", Vector2i(3, 22), 0) == "ocupado", "planta de reciclaje (solo una)")
	var rp: Dictionary = pb2["recycle"]
	Recycle.add_waste(cr, fr, "produccion", 60)
	for i: int in 3:
		cr.tick(5.0)
	check(Recycle.stored(rp) > 0, "con planta: los residuos van a su almacén")
	rp["store"] = {"carton": 3, "vidrio": 2}
	check(Recycle.sort_item(cr, rp, "carton", "carton") and int(rp["recovered"]["carton"]) == 1, "cartón bien clasificado se recupera")
	check(not Recycle.processable(rp, "vidrio") and Recycle.sort_item(cr, rp, "vidrio", "resto"), "nivel 1: el vidrio va a resto")
	check(not Recycle.sort_item(cr, rp, "carton", "plastico"), "fallo: cartón al plástico")
	var cs: int = cr.coins
	check(Recycle.sell(cr, rp) == 3 and cr.coins == cs + 3, "vende lo recuperado")
	cr.add_xp(600 + 700)
	check(Recycle.upgrade(cr, rp) and Recycle.processable(rp, "vidrio") and "vidrio" in Recycle.bins(rp), "nivel 2: vidrio y metal")
	check(Recycle.hire_sorter(cr, rp, "Paco"), "contrata un clasificador")
	rp["store"] = {"plastico": 6}
	var rec0: int = cr.stat_value("recycled")
	for i: int in 10:
		cr.tick(6.0)
	check(cr.stat_value("recycled") > rec0 and int(rp["recovered"].get("plastico", 0)) > 0, "el clasificador trabaja solo")

	# Residuos externos (planta a nivel 5)
	check(not Recycle.external_open(rp), "sin nivel 5 no hay residuos externos")
	rp["level"] = 5
	rp["store"] = {}
	var ofs: Array = Recycle.offers(cr, rp)
	check(ofs.size() == 3 and Recycle.accept_offer(cr, rp, ofs[0]) and Recycle.stored(rp) == int(ofs[0]["units"]), "acepta residuos de una fábrica externa")
	check(not Recycle.accept_offer(cr, rp, ofs[0]), "cada oferta se acepta una vez")

	# Tráfico y reparto: la compra viaja en camión y una fábrica parada no tiene viajes
	var ct2 := Company.create()
	ct2.rng.seed = 3
	ct2.coins = 5000
	var ftb: Dictionary = ct2.place("alimentacion", Vector2i(5, 5), 0, "agro", "expres")
	var ft: Dictionary = ftb["factory"]
	for i: int in 20:
		ct2.tick(1.0)
	check(ct2.trips.is_empty(), "fábrica parada: ningún camión")
	var rb: Dictionary = ct2.buy_lot(ft)
	check(rb["ok"] and ct2.trips.size() == 1 and int(ft["incoming"]) == 10 and ct2.transit_boxes(ft) == int(rb["boxes"]), "comprar saca un camión")
	var dt2: Dictionary = JSON.parse_string(JSON.stringify(ct2.to_dict()))
	check(Company.from_dict(dt2).factories()[0]["factory"]["transit"].size() == 1, "el camión en camino se guarda")
	ct2.time_offset += 25.0
	ct2.tick(0.1)
	check(int(ft["incoming"]) == 10 + int(rb["boxes"]) and ct2.transit_boxes(ft) == 0, "el camión descarga en Recepción")
	ft["stock"] = 400
	check(ct2.buy_block(ft) != "" and not ct2.buy_lot(ft)["ok"], "almacén lleno: no deja comprar")
	ft["stock"] = 0

	# Productos nuevos de los niveles 2 y 4
	for tid: String in ["alimentacion", "golosinas", "jugueteria"]:
		var counts: Array[int] = []
		for lv: int in [1, 2, 3, 4]:
			counts.append(Perks.kinds({"type": tid, "level": lv}).size())
		check(counts == [4, 6, 6, 8] and Perks.new_kinds(tid, 2) == [4, 5] and Perks.new_kinds(tid, 1).is_empty(), "%s: 4 productos, 6 al nivel 2 y 8 al nivel 4" % tid)
		for pd: Dictionary in Catalog.products(tid):
			check(FileAccess.file_exists("res://assets/models/v2/%s.glb" % pd["model"]), "modelo de %s" % pd["name"])
	var cn := Company.create()
	cn.coins = 500000
	cn.unlock_all = true
	var ba: Dictionary = cn.place("golosinas", Vector2i(5, 5), 0, "dulcemix", "expres")
	var bb2: Dictionary = cn.place("golosinas", Vector2i(12, 5), 0, "dulcemix", "expres")
	var bj: Dictionary = cn.place("jugueteria", Vector2i(32, 15), 0, "toyimport", "expres")
	var na: Dictionary = ba["factory"]
	var nb: Dictionary = bb2["factory"]
	var seen_new: bool = false
	for i: int in 40:
		var o1: Dictionary = cn.new_order(na)
		check((o1["need"] as Array).size() == 8 and int(o1["need"][4]) + int(o1["need"][5]) + int(o1["need"][6]) + int(o1["need"][7]) == 0, "nivel 1: solo piden los básicos")
	na["level"] = 4
	for i: int in 40:
		var o2: Dictionary = cn.new_order(na)
		seen_new = seen_new or int(o2["need"][6]) + int(o2["need"][7]) > 0
	check(seen_new, "nivel 4: piden bombones o huevos de Pascua")
	na["orders"] = [{"client": "Kiosco", "need": [0, 0, 0, 0, 0, 0, 3, 2], "unit_price": 7.0, "xp": 20, "packed": false}]
	na["products"] = [1, 1, 1, 1]
	check(cn.needed_kind(na) == 6 and cn.packable_orders(na).is_empty(), "partida antigua con 4 productos: falta el bombón")
	var mk: Array[int] = [0, 0, 0, 0, 0, 0, 3, 2]
	cn.apply_production(na, 5, mk)
	check(cn.packable_orders(na) == [0] and cn.pack_order(na, 0) and int(na["products"][6]) == 0, "se fabrican y empaquetan los productos nuevos")

	# Traslados entre fábricas propias
	na["products"] = [20, 0, 0, 0, 0, 0, 6, 0]
	na["stock"] = 30
	check(Transfer.targets(cn, int(ba["uid"])).size() == 1 and Transfer.targets(cn, int(bj["uid"])).is_empty(), "solo entre fábricas de la misma actividad")
	check(Transfer.block(cn, na, bj["factory"], 0, 5) != "" and Transfer.block(cn, na, nb, 6, 5) != "", "no a otra actividad ni a una fábrica que no vende ese producto")
	var cc: int = cn.coins
	var sent: Dictionary = Transfer.send(cn, int(ba["uid"]), int(bb2["uid"]), 0, 10)
	check(bool(sent["ok"]) and cn.coins == cc - Transfer.cost(10) and int(na["products"][0]) == 10 and Transfer.inbound(nb) == 10, "sale el camión con 10 caramelos")
	check(int(nb["products"][0]) == 0 and str(cn.trips[-1]["kind"]) == "traslado" and int(cn.trips[-1]["from"]) == int(ba["uid"]), "van por la calle de una fábrica a otra")
	check(bool(Transfer.send(cn, int(ba["uid"]), int(bb2["uid"]), Transfer.GOODS, 30)["ok"]) and int(na["stock"]) == 0, "también mercancía revisada")
	cn = Company.from_dict(JSON.parse_string(JSON.stringify(cn.to_dict())))
	nb = cn.factory_by_uid(int(bb2["uid"]))["factory"]
	check(Transfer.inbound(nb) == 40, "el traslado se guarda")
	var st1: int = int(nb["stock"])
	cn.time_offset += 60.0
	Transfer.tick(cn, nb, cn.now())
	check(int(nb["products"][0]) == 10 and int(nb["stock"]) == st1 + 30 and Transfer.inbound(nb) == 0, "llega al almacén de destino")
	nb["stock"] = 5000
	check(Transfer.block(cn, cn.factory_by_uid(int(ba["uid"]))["factory"], nb, 0, 1) == "No cabe en el almacén de destino", "no cabe si el destino está lleno")

	# Del barco al tren
	var ci := Company.create()
	ci.coins = 500000
	ci.unlock_all = true
	var pbi: Dictionary = ci.place("puerto", Vector2i(30, 39), 0)
	var tbi: Dictionary = ci.place("tren", Vector2i(35, 34), 0)
	check(not pbi.is_empty() and not tbi.is_empty(), "puerto y terminal")
	var pi: Dictionary = pbi["port"]
	var ri: Dictionary = tbi["rail"]
	Harbor.contract(ci, pi, "pequeno")
	check(not Harbor.transit_on(ci), "sin terminal a nivel 3 no hay tránsito")
	ri["level"] = 3
	pi["eta"] = ci.now()
	Harbor.tick(ci, 0.1)
	check(str(pi["state"]) == "esperando" and (pi["transit"] as Array).size() == 2, "el barco trae 2 contenedores de paso")
	Harbor.dock(ci, false)
	for it: Dictionary in Harbor.containers(ci):
		check(str(it["kind"]) == "transit" and str(it["color"]) == "green", "contenedor verde")
		Harbor.move_container(ci, it)
	check((ri["transit"] as Array).size() == 2 and Railway.waiting(ci, ri).is_empty() and str(ci.trips[-1]["kind"]) == "puerto_tren", "van en camión a la terminal")
	check(Harbor.try_depart(ci), "el barco zarpa")
	ci.time_offset += 60.0
	check(Railway.waiting(ci, ri).size() == 2, "esperan al tren")
	ri["eta"] = ci.now()
	Railway.tick(ci, 0.1)
	check(str(ri["state"]) == "agujas", "el tren para a recogerlos")
	Railway.do_task(ci, "agujas")
	for it: Dictionary in Railway.containers(ci):
		Railway.move_container(ci, it)
	check((ri["voyages"] as Array).size() == 2 and (ri["transit"] as Array).is_empty() and int(ri["loaded"]) == 10, "suben al tren")
	Railway.depart(ci, ri)
	ci.time_offset += 400.0
	pi["state"] = "sin_barco"
	Railway.tick(ci, 0.1)
	check(ci.till_total() > 150, "el tren los entrega y se cobra (%d)" % ci.till_total())

	# Instalaciones del patio y niveles con temática
	var f1: Dictionary = {"type": "alimentacion", "level": 1, "annex": {}}
	var f3: Dictionary = {"type": "alimentacion", "level": 3, "annex": {}}
	check(Perks.annex_level(f1, "almacen") == 1 and Perks.annex_level(f1, "camara") == 0 and Perks.annex_level(f1, "moldes") == 0, "el patio llega solo con el nivel y según la temática")
	check(Perks.annex_level(f3, "almacen") == 3 and Perks.annex_level(f3, "camara") == 1 and Perks.storage(f3) > Perks.storage(f1), "al subir la fábrica sube el patio")
	for tid: String in ["alimentacion", "golosinas", "jugueteria"]:
		check(Perks.theme(tid).size() == 10 and Perks.annexes(tid).size() == 4, "%s: 10 niveles propios y 4 instalaciones" % tid)
	var f9: Dictionary = {"type": "alimentacion", "level": 9, "annex": {}}
	check(Perks.mult(f9, "price_mult") > 1.25 and Perks.mult(f9, "waste_mult") < 0.9 and Perks.add(f9, "orders_add") == 2.0, "los efectos de los niveles se acumulan")
	var old6: Dictionary = {"type": "golosinas", "level": 6, "slevel": {"recepcion": 6, "produccion": 6, "empaquetado": 5, "expedicion": 6}}
	Plant.migrate_levels(old6)
	check(int(old6["level"]) == 10, "partida antigua: lo automatizado pasa al nivel 10")

	# Terminal de tren y puerto seco
	var cv := Company.create()
	cv.rng.seed = 21
	cv.coins = 5000000
	check(cv.placement("tren", Vector2i(35, 34), 0) == "nivel" and Railway.terminal(cv).is_empty(), "terminal bloqueada al principio")
	cv.unlock_all = true
	var fvb: Dictionary = cv.place("golosinas", Vector2i(32, 15), 0, "dulcemix", "expres")
	var fv: Dictionary = fvb["factory"]
	var tb: Dictionary = cv.place("tren", Vector2i(35, 34), 0)
	check(not tb.is_empty() and tb["plot"] == "TREN" and tb.has("rail"), "la terminal se monta en el descampado")
	var rl: Dictionary = tb["rail"]
	check(Railway.import_quote(cv, fv) < cv.lot_quote(fv) * 2, "a granel sale más barato")
	check(Railway.buy_import(cv, fv, int(fvb["uid"]))["ok"], "compra 20 cajas a granel")
	cv.time_offset += 61.0
	cv.tick(0.1)
	check(str(rl["state"]) == "agujas" and Railway.play_block(cv, "agujas") == "" and Railway.play_block(cv, "portico") != "", "llega el tren y espera la aguja")
	Railway.finish_game(cv, "agujas", 3, "")
	check(str(rl["state"]) == "anden" and Railway.containers(cv).size() == 1, "el tren entra en la vía de carga")
	Railway.move_container(cv, Railway.containers(cv)[0])
	check(cv.transit_boxes(fv) == 20, "un camión lleva la carga a la fábrica")
	cv.tick(0.1)
	check(str(rl["state"]) == "viaje" and not Railway.orders_open(cv), "sin más que mover, el tren se va; nivel 1 sin envíos")
	for lv: int in range(1, 5):
		check(Railway.upgrade(cv, rl) and Railway.building(rl), "obra de la terminal al nivel %d" % (lv + 1))
		cv.time_offset += 30000.0
		cv.tick(0.1)
	check(int(rl["level"]) == 5 and Railway.open_sections(rl).size() == 4, "puerto seco automatizado con 4 puestos")
	check(Railway.upgrade_module(cv, rl, "vias") and Railway.capacity(rl) == 330, "mejora suelta: vías +10 %")
	fv["orders"] = []
	fv["rail_timer"] = 999.0
	cv.tick(0.1)
	check(Railway.order_count(fv) >= 1, "aparecen pedidos por tren")
	var ro: Dictionary = fv["orders"][-1]
	ro["packed"] = true
	ro["intl"] = true
	check(cv.packed_orders(fv).is_empty(), "el pedido de tren no sale en camión")
	check(Railway.call_train(cv, rl) or float(rl["eta"]) - cv.now() <= 25.0, "nivel 5: llama a su tren")
	cv.time_offset += 30.0
	cv.tick(0.1)
	check(str(rl["state"]) == "agujas", "el tren llamado llega")
	for i: int in 50:
		cv.tick(1.0)
	check(str(rl["state"]) == "anden", "si nadie cambia la aguja, entra solo")
	check(Railway.work_block(cv, "aduana") == "", "hay papeles internacionales que revisar")
	Railway.finish_game(cv, "aduana", 3, "")
	Railway.finish_game(cv, "vagones", 3, "")
	for i: int in 30:
		cv.tick(1.0)
	check((rl["voyages"] as Array).size() == 1 and str(rl["state"]) == "viaje", "el envío sale en tren")
	var cvc: int = cv.coins
	cv.time_offset += 200.0
	cv.tick(0.1)
	check((rl["voyages"] as Array).is_empty() and cv.coins + cv.till_total() > cvc, "el cliente internacional paga")
	var dv: Dictionary = JSON.parse_string(JSON.stringify(cv.to_dict()))
	check(int(Railway.terminal(Company.from_dict(dv))["rail"]["level"]) == 5, "guardar y cargar la terminal")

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

	_cafe_and_orders()
	_people_and_seasons()
	_town()
	_week_and_bank()
	_trades()
	_hood()
	_services()
	_partners()
	print("ECONOMIA: %d fallos" % failures)
	quit(1 if failures > 0 else 0)


func check(ok: bool, name: String) -> void:
	print(("OK    " if ok else "FALLO ") + name)
	if not ok:
		failures += 1


func _cafe_and_orders() -> void:
	# Cafetería
	var cc := Company.new()
	cc.coins = 20000
	cc.level = 12
	cc.unlock_all = true
	var cpl: Array = cc.free_plots_for("cafeteria")
	check(not cpl.is_empty() and cpl.all(func(p: Dictionary) -> bool: return str(p["kind"]) == "pequena"), "la cafetería solo va en parcelas pequeñas")
	var cb: Dictionary = cc.place("cafeteria", cc.plot_rect(cpl[0]).position, 0)
	var ck: Dictionary = cb["cafe"]
	check(Cafe.menu(1) == ["donut", "coffee"] and Cafe.menu(4).size() == 5, "la carta crece con el nivel")
	ck["queue"] = 0.0
	Cafe.tick(cc, 120.0)
	check(Cafe.waiting(ck) >= 4, "llegan clientes solos (%d)" % Cafe.waiting(ck))
	Cafe.tick(cc, 99999.0)
	check(Cafe.waiting(ck) == Cafe.queue_cap(ck), "la cola tiene tope")
	var cc0: int = cc.coins
	var cr0: float = float(ck["rating"])
	var cres: Dictionary = Cafe.finish_shift(cc, ck, 8, 1, [{"id": "donut", "q": 1.0}, {"id": "coffee", "q": 1.0}], 12, 1.0)
	check(int(cres["net"]) > 12 and cc.coins == cc0 + int(cres["net"]) and float(ck["rating"]) > cr0 and Cafe.waiting(ck) == 3, "turno: cobra, sube la valoración y vacía la cola")
	check(Cafe.hire(cc, ck, "Ana") and Cafe.hire_block(cc, ck) != "" and Payroll.ceiling(cc) > 0, "un camarero a nivel 1, con sueldo")
	ck["queue"] = 5.0
	cc0 = cc.coins
	for z: int in 40:
		Cafe.tick(cc, 1.0)
	check(cc.stat_value("cafe_served") > 8 and cc.coins + cc.till_total() > cc0, "el camarero sirve solo")
	var free_cost: float = Cafe.ingredient_cost(cc, "coffee")
	check(not cc.place("alimentacion", cc.plot_rect(cc.free_plots_for("alimentacion")[0]).position, 0).is_empty() and Cafe.ingredient_cost(cc, "coffee") < free_cost, "con Alimentación los ingredientes cuestan menos")
	var cload: Company = Company.from_dict(JSON.parse_string(JSON.stringify(cc.to_dict())))
	check(int(Cafe.building(cload)["cafe"]["level"]) == 1 and (Cafe.building(cload)["cafe"]["staff"] as Array).size() == 1, "la cafetería se guarda")
	check(CafeShift.pour_penalty(0.42, 0.4) == 0.0 and CafeShift.slush_quality([[0, 0.5], [1, 0.5]], 0, 1) == 1.0 and CafeShift.slush_quality([[1, 0.5], [0, 0.5]], 0, 1) < 0.8, "calidad de café y granizado")
	var sh := CafeShift.new(7, 5, 9)
	for z: int in 4000:
		sh.tick(0.1)
	check(sh.done() and sh.lost == 9 and sh.stars() == 1, "sin atender, todos se van")
	# Pedidos: siguiente paso, rechazo y resumen al volver
	var cf: Dictionary = cc.factories()[0]["factory"]
	var od: Dictionary = {"client": "Kiosco", "need": [3, 0, 0, 0, 0, 0, 0, 0], "unit_price": 7.0, "xp": 20, "packed": false}
	cf["orders"] = [od]
	cf["products"] = [0, 0, 0, 0, 0, 0, 0, 0]
	cf["stock"] = 0
	cf["incoming"] = 0
	cf["transit"] = []
	var steps: Array[String] = [cc.order_step(cf, od)]
	cf["incoming"] = 5
	steps.append(cc.order_step(cf, od))
	cf["stock"] = 5
	steps.append(cc.order_step(cf, od))
	cf["products"][0] = 3
	steps.append(cc.order_step(cf, od))
	check(cc.orders_to_do() == 1, "aviso en el menú: un pedido por empaquetar")
	cc.pack_order(cf, 0)
	steps.append(cc.order_step(cf, od))
	check(steps == (["comprar", "recepcion", "fabricar", "empaquetar", "listo"] as Array[String]), "siguiente paso de cada pedido (%s)" % str(steps))
	check(not cc.reject_order(cf, od), "un pedido preparado no se rechaza")
	od["packed"] = false
	cf["order_timer"] = 9999.0
	check(cc.reject_order(cf, od) and (cf["orders"] as Array).is_empty() and cc.next_order_in(cf) > 10.0, "rechazar deja hueco y el siguiente tarda")
	var sv: Dictionary = cc.to_dict()
	sv["saved_at"] = float(sv["saved_at"]) - 3600.0
	check(Company.from_dict(sv).away.has("coins") and cload.away.is_empty(), "resumen al volver tras una hora")


func _unix(t: String) -> float:
	return float(Time.get_unix_time_from_datetime_string(t))


func _people_and_seasons() -> void:
	# Trabajadores: sueldo según atributos, experiencia y especialidad
	var c := Company.create()
	c.rng.seed = 3
	c.coins = 90000
	c.level = 12
	c.unlock_all = true
	var base: Dictionary = {"name": "Ana", "speed": 0.8, "precision": 0.75, "spec": "", "lv": 1, "exp": 0}
	var fast: Dictionary = base.duplicate()
	fast["speed"] = 1.3
	var boss: Dictionary = base.duplicate()
	boss["spec"] = "jefe"
	check(Staff.salary(fast) > Staff.salary(base) and Staff.salary(boss) > Staff.salary(base), "el sueldo sube con los atributos y la especialidad")
	base["salary"] = Staff.salary(base)
	var s0: float = float(base["salary"])
	check(not Staff.gain(base, 10) and Staff.gain(base, 40) and int(base["lv"]) == 2 and float(base["speed"]) > 0.8 and float(base["salary"]) > s0, "aprende trabajando: sube de nivel y de sueldo")
	check(str(c.candidates(3, "produccion")[2]["spec"]) == "jefe" and str(c.candidates(3, "recepcion")[2]["spec"]) == "comprador", "la agencia ofrece jefe de línea y comprador")
	var fb: Dictionary = c.place("floristeria", c.plot_rect(c.free_plots_for("floristeria")[0]).position, 0)
	var f: Dictionary = fb["factory"]
	check(Catalog.products("floristeria").size() == 8 and Perks.kinds(f).size() == 4, "flores: 4 plantas al empezar y 8 productos en total")
	# Producción automática: depende de los empleados
	f["plan"] = {"kind": 2, "keep": 10}
	f["autobuy"] = 30
	f["orders"] = []
	f["order_timer"] = -99999.0
	f["stock"] = 0
	f["incoming"] = 0
	f["transit"] = []
	check(int(Staff.plan(f)["kind"]) == -1 and Staff.autobuy(f) == 0, "sin jefe ni comprador no hay plan ni compra automática")
	f["sections"]["produccion"][0]["worker"] = Staff.candidate(c.rng, "jefe")
	f["sections"]["recepcion"][0]["worker"] = Staff.candidate(c.rng, "comprador")
	check(c._most_needed(f) == 2, "el jefe de línea sigue el plan")
	check(Staff.tick_autobuy(c, f) and c.transit_boxes(f) > 0 and not Staff.tick_autobuy(c, f), "el comprador pide un lote y espera a que llegue")
	# Horas sin jugar: según la plantilla
	var h0: float = Staff.offline_seconds(Company.create())
	var h1: float = Staff.offline_seconds(c)
	f["sections"]["empaquetado"][0]["worker"] = Staff.candidate(c.rng, "nocturno")
	check(h0 == 7200.0 and h1 == 10800.0 and Staff.offline_seconds(c) == 19800.0, "trabajo sin jugar: 2 h, 3 h con dos empleados y 5,5 h con turno de noche")
	# Clientes fieles
	for i: int in 3:
		Loyalty.delivered(c, "Hotel Miramar", true, 0)
	check(Loyalty.stars(c, "Hotel Miramar") == 1 and Loyalty.price_bonus(c, "Hotel Miramar") > 0.0, "a tiempo y sin roturas: cliente conocido")
	Loyalty.delivered(c, "Hotel Miramar", false, 0)
	check(Loyalty.points(c, "Hotel Miramar") == 7, "llegar tarde no resta")
	Loyalty.delivered(c, "Hotel Miramar", false, 2)
	check(Loyalty.points(c, "Hotel Miramar") == 6, "tarde y con roturas resta")
	c.loyal = {"A": 40, "B": 40, "C": 40}
	check(Loyalty.rep_level(c) >= 2 and Loyalty.zone_level(c, 8) < 8 and Loyalty.rep_price(c) > 1.0, "la reputación paga mejor y abre distritos antes")
	# Temporadas y eventos
	c.time_offset += _unix("2027-02-10T12:00:00") - c.now()
	check(Seasons.name_at(c.now()) == "San Valentín" and Seasons.multiplier("flowers", c.now()) >= 3.0, "San Valentín triplica las flores")
	check(str(Events.offer(c)["id"]) == "valentin", "evento de San Valentín para la fábrica de flores")
	var party: int = 0
	f["level"] = 4
	for i: int in 60:
		party += 1 if c.new_order(f).has("event") else 0
	check(party > 15, "encargos de San Valentín y bodas (%d de 60)" % party)
	var r0: float = c.season_mult(f)
	check(Events.start(c) and c.season_mult(f) == r0 * 2.0 and not Events.start(c), "el evento dobla los pedidos y no se repite")
	var coins: int = c.coins
	var gems: int = c.gems
	c.stat("orders_floristeria", 5)
	check(Events.tick(c) and c.coins > coins and c.gems == gems + 4 and not Events.tick(c), "premio una sola vez al llegar al objetivo")
	check(Events.wait_left(c) > 20000.0, "el siguiente evento tarda ocho horas")
	c.time_offset += _unix("2026-10-28T12:00:00") - c.now()
	check(Events.offer(c).is_empty() and str(Events.missing(c)["id"]) == "halloween", "Halloween pide la fábrica de golosinas")
	# Récords y reto del día
	check(not Records.add(c, "garden", 2, 30.0) and Records.add(c, "garden", 3, 12.0) and not Records.add(c, "garden", 1, 5.0), "récord solo si mejora el anterior")
	check(int(Records.of(c, "garden")["stars"]) == 3 and Records.medals(c)[2] == 1, "medalla de oro")
	var pool: Array = [["a", "x"], ["b", "y"], ["c", "z"]]
	check(Records.daily(c, pool)["seed"] == Records.daily(c, pool)["seed"] and not Records.finish_daily(c, 2) and Records.finish_daily(c, 3) and not Records.finish_daily(c, 3), "reto del día: 3 estrellas y una vez al día")
	var l: Company = Company.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check(int(l.loyal["A"]) == 40 and int(l.records["garden"]["score"]) == 312 and str(l.event["id"]) == "valentin", "se guardan clientes, récords y evento")
	var lf: Dictionary = l.factories()[0]["factory"]
	check(str(lf["sections"]["produccion"][0]["worker"]["spec"]) == "jefe" and int(lf["plan"]["kind"]) == 2, "se guardan la especialidad y el plan")
	# Minijuegos de flores
	var g := GardenJob.new(5, 3)
	for i: int in 1200:
		var w: int = -1
		for k: int in 3:
			if str(g.plants[k]["bad"]) != "":
				g.clean(k)
			if not bool(g.plants[k]["done"]) and float(g.plants[k]["water"]) < 0.55 and w < 0:
				w = k
		g.step(0.05, w)
	check(g.done() and g.perfect == 3 and g.stars() == 3, "plantas bien cuidadas florecen (%d)" % g.good)
	var dry := GardenJob.new(5, 3)
	for i: int in 1200:
		dry.step(0.05, -1)
	check(dry.good == 0, "sin regar no florece ninguna")
	var bq := BouquetJob.new(4, "ramo_novia", 1)
	for e: Array in bq.want:
		for i: int in int(e[1]):
			bq.add(str(e[0]))
	check(bq.full() and not bq.add("girasol") and bq.wrap(bq.paper) and bq.tie(TAU * 2.0) and bq.finish() == "bien", "ramo con una flor de más: bien, no perfecto")
	var ar := ArrangeJob.new(4, 1)
	for i: int in ar.leaves.size():
		if bool(ar.leaves[i]["dry"]):
			ar.cut(i)
	ar.mist = 0.7
	check(ar.dry_left() == 0 and ar.finish() == "perfecto", "cortar solo lo seco y pulverizar en verde")


## v0.22: personajes, cuentas, negocios de calle, pase de temporada y estrenos.
func _town() -> void:
	var c := Company.create()
	c.rng.seed = 5
	c.coins = 200000
	c.level = 3
	check(str(Story.current(c)["who"]) == "carmen" and not Story.accepted(c) and not Story.claim(c), "Carmen trae la primera misión")
	Story.accept(c)
	c.stat("orders_shipped", 2)
	check(Story.progress(c) == 2 and not Story.ready(c), "la misión cuenta desde que se acepta")
	c.stat("orders_shipped")
	var g0: int = c.gems
	check(Story.claim(c) and c.gems == g0 + 1 and str(Story.current(c)["who"]) == "noa", "se cobra y pasa a la siguiente")
	for m: Dictionary in Story.list():
		check(Catalog.data()["cast"].has(m["who"]) and str(m["text"]).length() < 150, "misión %s bien definida" % m["id"])
	# Negocios de calle
	c.unlock_all = true
	c.level = 20
	var pb: Dictionary = c.place("panaderia", c.plot_rect(c.free_plots_for("panaderia")[0]).position, 0)
	var ft: Dictionary = c.place("foodtruck", c.plot_rect(c.free_plots_for("foodtruck")[0]).position, 0)
	var cf: Dictionary = c.place("cafeteria", c.plot_rect(c.free_plots_for("cafeteria")[0]).position, 0)
	check(not pb.is_empty() and not ft.is_empty() and not cf.is_empty() and Cafe.all(c).size() == 3, "panadería, food truck y cafetería a la vez")
	check(c.free_plots_for("panaderia").is_empty() and is_same(Cafe.building(c), cf), "una panadería como mucho; la cafetería sigue siendo la suya")
	var k: Dictionary = pb["cafe"]
	check(Cafe.menu(1, k) == (["hogaza", "barra"] as Array[String]) and Cafe.menu(5, k).size() == 4 and str(Cafe.level_def(k)["name"]) == "Horno de barrio", "la carta de la panadería crece con el nivel")
	c.buildings.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["uid"]) < int(b["uid"]))
	var money: int = c.coins
	var out: Dictionary = Cafe.finish_shift(c, k, 3, 0, [{"id": "hogaza", "q": 1.0}, {"id": "barra", "q": 1.0}, {"id": "hogaza", "q": 0.5}], 4, 0.9)
	check(c.coins == money + int(out["net"]) and int(out["net"]) > 0 and c.stat_value("bakery_served") == 3, "turno de panadería cobrado")
	# Cuentas
	var s: Dictionary = Books.sums(c, 0, int(pb["uid"]))
	check(Books.income(s) == int(out["sales"]) + 4 and Books.spent(s) == int(out["cost"]) and Books.profit(s) == int(out["net"]), "las cuentas cuadran con lo cobrado")
	check(Cafe.hire(c, k, "Rosa"), "se contrata panadera")
	c.tick(60.0)
	check(float(Books.sums(c, 0, int(pb["uid"])).get("sueldos", 0.0)) < -2.5, "los sueldos se apuntan en su negocio")
	var fb: Dictionary = c.place("alimentacion", c.plot_rect(c.free_plots_for("alimentacion")[0]).position, 0)
	var f: Dictionary = fb["factory"]
	check(bool(Books.brake(c, f)["bad"]) and str(Books.brake(c, f)["section"]) == "recepcion", "sin gente, la fábrica está parada")
	for sec: String in Company.CHAIN:
		f["sections"][sec][0]["worker"] = {"name": "X", "speed": 0.3 if sec == "empaquetado" else 1.0, "precision": 0.9, "salary": 2.0}
	f["stock"] = 20
	var rt: Dictionary = Books.rates(c, f)
	check(rt.size() == Company.CHAIN.size() and float(rt["produccion"]) > 0.0, "unidades por minuto de cada puesto")
	# Estrenos: subir de nivel deja aviso para el mapa
	f["build_until"] = c.now() + 1.0
	c.gems = 50
	check(Plant.speedup(c, f) and c.premieres.size() == 1 and int(c.premieres[0]["level"]) == 2, "la obra terminada se estrena en el mapa")
	# Pase de temporada
	var xmas: float = float(Time.get_unix_time_from_datetime_string("2026-12-25T10:00:00"))
	var jan: float = float(Time.get_unix_time_from_datetime_string("2027-01-03T10:00:00"))
	var feb: float = float(Time.get_unix_time_from_datetime_string("2027-02-10T10:00:00"))
	check(str(Pass.season(xmas)["id"]) == "navidad" and Pass.key(xmas) == Pass.key(jan) and Pass.key(feb) == "valentin2027", "el pase sigue la fecha real y no se corta en Nochevieja")
	check(Pass.season(float(Time.get_unix_time_from_datetime_string("2027-01-20T10:00:00"))).is_empty() and Pass.days_left(xmas) == 12, "entre temporadas no hay pase")
	var c2 := Company.create()
	c2.time_offset = xmas - Time.get_unix_time_from_system()
	if not Pass.season(c2.now()).is_empty():
		Pass.earn(c2, "order", 25)
		check(Pass.step(c2) == 1 and Pass.waiting(c2) == 1, "100 puntos, un paso")
		var m0: int = c2.coins
		check(str(Pass.claim(c2)["kind"]) == "coins" and c2.coins > m0 and Pass.claim(c2).is_empty(), "el premio se cobra una vez")
		c2.season_pass["pts"] = 99999
		while not Pass.claim(c2).is_empty():
			pass
		check(Pass.claimed(c2) == 20 and c2.decor.size() == 3 and c2.truck_hat != "", "20 pasos: tres adornos y el gorro de los camiones")
	var c3 := Company.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check(Story.current(c3)["id"] == Story.current(c)["id"] and Cafe.all(c3).size() == 3 and Books.sums(c3, 0).size() > 0, "todo se guarda y se recupera")
	# Panadería: masa al ritmo y horno
	var bj := BakeryJob.new(3, Cafe.menu(5, k), 7)
	check(bj.batches() == 3 and bj.items().size() == 3, "tandas de tres")
	for i: int in 4:
		bj.fold(0.05)
	check(bj.kneaded() and bj.dough_quality() == 1.0, "cuatro pliegues a tiempo")
	bj.load_oven()
	for o: Dictionary in bj.oven:
		o["t"] = 0.7
	check(bj.take(0) == 1.0 and bj.take(0) == 0.0, "en verde, perfecto; no se saca dos veces")
	check(bj.bake(9.0).size() == 2 and bj.oven_empty() and float(bj.served[1]["q"]) < 0.6, "lo olvidado se quema")
	# Food truck
	var gj := GrillJob.new(4, 5, 6)
	check(gj.rounds() == 2 and gj.patties.size() >= 3, "dos tandas")
	for t: Dictionary in gj.tickets:
		check(str((t["layers"] as Array)[-1]) == "bun_top" and (t["layers"] as Array).has("patty"), "ticket con carne y pan")
	for i: int in gj.patties.size():
		for side: int in 2:
			gj.patties[i]["t"] = 0.7
			gj.turn(i)
	check(gj.grilled() and gj.ready_q[0] == 1.0, "carne en su punto por los dos lados")
	check(gj.drop("fries", 0.0) == 0.0 and gj.drop(gj.want(), 0.9) == 0.0, "capa equivocada o descentrada: se cae")
	while gj.want() != "":
		gj.drop(gj.want(), 0.05)
	for e: String in gj.extras_left.duplicate():
		gj.add_extra(e)
	check(gj.ticket_ready() and gj.deliver() > 0.6 and gj.ticket_i == 1, "hamburguesa entregada")


func _week_and_bank() -> void:
	# Caja del edificio, nómina de la semana y banco central
	var c := Company.create()
	c.rng.seed = 9
	c.coins = 6000
	var b: Dictionary = c.place("alimentacion", Vector2i(5, 5), 0, "agro", "expres")
	var f: Dictionary = b["factory"]
	var uid: int = int(b["uid"])
	c.till_add(uid, 400)
	var m0: int = c.coins
	check(c.coins == m0 and c.till_total() == 400 and c.till_ready(b), "el dinero se queda en la caja del edificio")
	check(c.collect(uid) == 400 and c.coins == m0 + 400 and c.till_total() == 0, "al tocarlo se cobra")
	c.till_add(uid, c.till_cap(b))
	check(c.till_full(b) and str(Books.brake(c, f)["text"]).begins_with("Caja llena"), "con la caja llena, los envíos esperan")
	c.collect(uid)
	var cand: Dictionary = c.candidates(1, "produccion")[0]
	var wk: int = Payroll.weekly(float(cand["salary"]))
	check(int(cand["hire"]) < wk / 4 and int(cand["hire"]) > 60, "fichar cuesta el alta y un adelanto (%d de %d)" % [int(cand["hire"]), wk])
	c.hire(f, "produccion", 0, cand)
	var m1: int = c.coins
	for i: int in 60:
		Payroll.accrue(c, 60.0)
	check(c.coins == m1 and absf(float(Payroll.pending(c)["sueldos"]) - float(cand["salary"]) * 60.0) < 2.0, "el sueldo se acumula sin tocar el dinero")
	Payroll.accrue(c, 60.0 * 60.0 * 100.0)
	check(int(Payroll.pending(c)["sueldos"]) == wk and Payroll.ceiling(c) == wk, "una semana completa como mucho")
	c.till_add(uid, 100)
	Payroll.settle(c)
	check(c.coins == m1 + 100 - wk and c.owed == 0 and int(Payroll.pending(c)["total"]) == 0, "al cerrar la semana se cobra todo y se paga la nómina")
	Payroll.accrue(c, 60.0 * 60.0 * 100.0)
	c.coins = 50
	Payroll.settle(c)
	check(c.coins == 0 and c.owed == wk - 50 and Payroll.speed(c) == 0.5, "si no llega, quedan atrasos y se trabaja a medio ritmo")
	c.coins = 20000
	check(Payroll.pay_owed(c) and Payroll.speed(c) == 1.0, "atrasos pagados")
	c.pay_week = Goals.week_key(c) - 1
	check(Payroll.tick(c) and not Payroll.tick(c), "se cierra una vez por semana")
	check(Payroll.seconds_left(c) > 0.0 and Payroll.seconds_left(c) <= 604800.0, "falta menos de una semana")
	Payroll.accrue(c, 600.0)
	c.fire(f, "produccion", 0)
	check(int(Payroll.pending(c)["sueldos"]) > 0, "al despedir se debe lo trabajado")
	# Banco
	check(not Bank.is_open(c), "el banco abre en el nivel 2")
	c.level = 5
	c.week = {"in": 4000.0}
	var sc0: int = Bank.score(c)
	var lim: int = Bank.limit(c)
	check(Bank.is_open(c) and Bank.block(c) == "" and sc0 > 30 and lim > 1000, "presta según la solvencia (%d puntos, %d)" % [sc0, lim])
	check(not Bank.borrow(c, lim + 100, 4), "no presta por encima del límite")
	var q: Dictionary = Bank.quote(c, 2000, 4)
	check(int(q["quota"]) * 4 > 2000 and int(q["total"]) < 2600, "cuota fija con interés (%d)" % int(q["quota"]))
	var m2: int = c.coins
	check(Bank.borrow(c, 2000, 4) and c.coins == m2 + 2000 and Bank.debt(c) == 2000 and Bank.limit(c) < lim, "el préstamo entra y baja lo que te queda por pedir")
	check(int(Payroll.pending(c)["banco"]) == int(q["quota"]), "la cuota se cobra con la semana")
	var again: Company = Company.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check(Bank.debt(again) == 2000 and again.pay_week == c.pay_week, "préstamos y semana se guardan")
	c.bills = {}
	Payroll.settle(c)
	c.coins = 0
	var s1: int = Bank.score(c)
	var d1: int = Bank.debt(c)
	Payroll.settle(c)
	check(Bank.debt(c) > d1 and Bank.overdue(c) and Bank.block(c) != "" and Bank.score(c) < s1, "cuota sin pagar: recargo, peor solvencia y sin más préstamos")
	c.coins = 30000
	for i: int in 6:
		Payroll.settle(c)
	check(Bank.loans(c).is_empty() and Bank.score(c) > s1, "devuelto entero: sube la solvencia (%d)" % Bank.score(c))
	check(Bank.borrow(c, 500, 8) and Bank.repay(c, 0) and Bank.loans(c).is_empty(), "se puede devolver antes")
	# Una fábrica antigua con las secciones desparejadas queda a su nivel
	var old: Dictionary = {"type": "alimentacion", "level": 4, "slevel": {"produccion": 1}, "sections": {"recepcion": [], "produccion": [{"worker": {}, "carry": 0.0}], "empaquetado": [], "expedicion": []}}
	Plant.ensure(old)
	check((old["sections"]["produccion"] as Array).size() == Plant.puestos_for(old, "produccion") and not old.has("slevel"), "partida antigua: las secciones pasan al nivel de la fábrica")


func _trades() -> void:
	# Las siete fábricas nuevas
	for tid: String in Trades.GAMES:
		var t: Dictionary = Catalog.factory_type(tid)
		var counts: Array[int] = []
		for lv: int in [1, 2, 3, 4]:
			counts.append(Perks.kinds({"type": tid, "level": lv}).size())
		check(counts == [4, 6, 6, 8] and Perks.theme(tid).size() == 10 and Perks.annexes(tid).size() == 4 and (t["suppliers"] as Array).size() == 3, "%s: 8 productos, 10 niveles, 4 instalaciones y 3 proveedores" % tid)
		check((t["products"] as Array).all(func(p: Dictionary) -> bool: return FileAccess.file_exists("res://assets/models/v2/%s.glb" % p["model"])), "%s: todos los modelos" % tid)
		check((Catalog.data()["clients"] as Dictionary).has(str(t["season"])) and Seasons.multiplier(str(t["season"]), 1798000000.0) > 0.0, "%s: clientes y temporada" % tid)
		check(Recycle.waste_id(tid) != "" and float(t["base_price"]) > float(t["suppliers"][2]["unit_price"]) * 1.2, "%s: residuo propio y margen con cualquier proveedor" % tid)
	var c := Company.create()
	c.rng.seed = 4
	c.coins = 9000000
	c.unlock_all = true
	c.level = 25
	var e: Dictionary = c.place("electronica", c.plot_rect(c.free_plots_for("electronica")[0]).position, 0, "taipei", "expres")
	var f: Dictionary = e["factory"]
	f["price_now"] = 20.0
	var alone: float = c.goods_cost(f)
	check(Trades.discount(c, "electronica") == 0.0, "sin otras fábricas no hay descuento")
	c.place("metalurgia", c.plot_rect(c.free_plots_for("metalurgia")[0]).position, 0, "ferrominas", "expres")
	check(is_equal_approx(c.goods_cost(f), alone * 0.8), "con Metalurgia, la mercancía de Electrónica cuesta un 20 % menos")
	c.place("quimica", c.plot_rect(c.free_plots_for("quimica")[0]).position, 0, "petrosur", "expres")
	check(is_equal_approx(c.goods_cost(f), alone * 0.6) and Trades.helpers(c, "electronica").size() == 2, "con Metalurgia y Química, un 40 % menos")
	check(c.till_cap(e) > 3000 * 3, "la caja de las fábricas caras es mayor (%d)" % c.till_cap(e))
	# Un trabajador las lleva solo
	f["stock"] = 20
	c.hire(f, "produccion", 0, c.candidates(1, "produccion")[0])
	for i: int in 600:
		c.tick(1.0)
	var n: int = 0
	for v: Variant in f["products"]:
		n += int(v)
	check(n > 0, "un trabajador fabrica electrónica (%d)" % n)


func _hood() -> void:
	var c := Company.create()
	c.rng.seed = 8
	c.coins = 500000
	c.level = 4
	check(c.free_plots_for("ayuntamiento").is_empty(), "el barrio está cerrado hasta el nivel 5")
	c.level = 8
	check(c.placement("supermercado", Vector2i(3, -8)) == "ayuntamiento", "sin ayuntamiento no se abren tiendas en el barrio")
	check(Hood.crowd(c) == 1.0 and Hood.orders(c) == 1.0 and Hood.due(c) == 0 and Hood.candidates(c) == 3, "sin barrio no cambia nada")
	var hb: Dictionary = c.place("ayuntamiento", Vector2i(25, -8))
	var h: Dictionary = hb["hall"]
	check(str(hb["plot"]) == "AYTO" and c.placement("ayuntamiento", Vector2i(25, -8)) != "ok", "ayuntamiento en su solar, uno solo")
	check(Hood.pop(c) == 20 and Hood.tiers(h) == ([1, 0, 0, 0, 0, 0] as Array[int]), "llegan los primeros vecinos a una casa")
	for lv: int in range(1, 6):
		h["level"] = lv
		h["pop"] = float(Hood.capacity(h))
		var t: Array[int] = Hood.tiers(h)
		check(t.count(0) == 6 - int(Hood.level_def(h)["blocks"]) and t.max() == lv and t.filter(func(x: int) -> bool: return x > 0).min() == lv, "ayuntamiento %d: casas llenas %s para %d vecinos" % [lv, str(t), Hood.capacity(h)])
	h["level"] = 1
	h["pop"] = 20.0
	# Sin comida, ropa ni trabajo no crece, pero no se va nadie
	check(Hood.cover(c, "luz") == 1.0 and Hood.cover(c, "comida") == 0.0 and not Hood.grows(c), "sin nada que ofrecer, no crece")
	Hood.tick(c, 36000.0)
	check(Hood.pop(c) == 20, "descuidado no pierde vecinos")
	var fits_town: bool = true
	for pl: Dictionary in c.plots():
		var k: String = str(pl.get("kind", ""))
		fits_town = fits_town and c.fits("supermercado", pl) == (k == "barrio") and c.fits("ropa", pl) == (k == "barrio") and (k != "barrio" or (not c.fits("alimentacion", pl) and c.fits("panaderia", pl)))
	check(fits_town, "las tiendas del barrio van en el barrio y las fábricas no")
	var sm: Dictionary = c.place("supermercado", Vector2i(3, -8))
	var ro: Dictionary = c.place("ropa", Vector2i(8, -8))
	check(sm.has("cafe") and ro.has("cafe") and Hood.cover(c, "comida") == 1.0 and Hood.cover(c, "ropa") == 1.0, "supermercado y tienda de ropa cubren comida y ropa")
	check(Hood.grows(c), "con comida, ropa y luz ya crece")
	var p0: int = Hood.pop(c)
	for i: int in 120:
		Hood.tick(c, 60.0)
	check(Hood.pop(c) > p0 and Hood.pop(c) <= Hood.capacity(h), "en dos horas pasa de %d a %d vecinos" % [p0, Hood.pop(c)])
	h["pop"] = 60.0
	check(Hood.crowd(c) > 1.0 and Hood.orders(c) > 1.0, "más vecinos, más clientes y pedidos")
	check(Hood.upgrade_block(c, h) == "" and Hood.upgrade(c, h) and int(h["level"]) == 2 and Hood.upgrade_block(c, h).begins_with("Necesitas nivel"), "el ayuntamiento sube con el barrio lleno")
	c.level = 20
	check(Hood.upgrade_block(c, h).begins_with("Necesitas 162 vecinos"), "y pide vecinos para el siguiente")
	h["level"] = 5
	h["pop"] = 1080.0
	check(Hood.candidates(c) == 4 and Hood.cover(c, "luz") < 0.5, "con %d vecinos falta luz" % Hood.pop(c))
	check(not c.place("solar", Vector2i(13, -8)).is_empty() and Hood.cover(c, "luz") == 1.0, "la central solar da luz a todo el barrio")
	check(Hood.crowd(c) <= 1.8 and Hood.orders(c) <= 1.4, "las ventajas tienen tope")
	# El domingo paga, en proporción a los días
	h["since"] = c.now() - 302400.0
	check(absi(Hood.due(c) - Hood.weekly(c) / 2) <= 1, "a media semana, medio contrato")
	h["since"] = c.now() - 700000.0
	var due: int = Hood.weekly(c)
	c.owed = 0
	var m0: int = c.coins
	Payroll.settle(c)
	check(due > 5000 and int(c.week_report["barrio"]) == due and c.coins == m0 + due and Hood.due(c) == 0, "el domingo el ayuntamiento paga %d" % due)
	var c2: Company = Company.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check(Hood.pop(c2) == Hood.pop(c) and int(Hood.hall(c2)["hall"]["level"]) == 5 and Cafe.owned(c2, "ropa"), "el barrio se guarda y se carga")
	# Una partida antigua sin barrio sigue igual
	var old := Company.create()
	old.coins = 9999
	check(Hood.hall(Company.from_dict(JSON.parse_string(JSON.stringify(old.to_dict())))).is_empty(), "las partidas de antes cargan sin barrio")


func _services() -> void:
	var c := Company.create()
	c.rng.seed = 5
	c.coins = 500000
	c.level = 12
	var fb: Dictionary = c.place("alimentacion", c.plot_rect(c.free_plots_for("alimentacion")[0]).position, 0, "agrosol", "expres")
	var f: Dictionary = fb["factory"]
	check(School.learn(c, 1) == 1 and FireHouse.time_mult(c) == 1.0 and School.tick(c) == false, "sin escuela ni bomberos no cambia nada")
	check(c.placement("escuela", Vector2i(3, -8)) == "ayuntamiento", "la escuela pide ayuntamiento")
	c.place("ayuntamiento", Vector2i(25, -8))
	var sb: Dictionary = c.place("escuela", Vector2i(3, -8))
	var bb: Dictionary = c.place("bomberos", Vector2i(8, -8))
	check(sb.has("school") and bb.has("fire") and c.placement("escuela", Vector2i(13, -8)) == "ya_tienes" and c.free_plots_for("bomberos").is_empty(), "escuela y bomberos en el barrio, uno de cada")
	# Cursos
	var got: int = 0
	for i: int in 400:
		got += School.learn(c, 1)
	check(got > 460 and got < 540, "con la escuela aprenden un 25 %% más (%d de 400)" % got)
	c.hire(f, "produccion", 0, c.candidates(1, "produccion")[0])
	c.hire(f, "recepcion", 0, c.candidates(1, "recepcion")[0])
	var w: Dictionary = f["sections"]["produccion"][0]["worker"]
	var w2: Dictionary = f["sections"]["recepcion"][0]["worker"]
	var sp: float = float(w["speed"])
	var m0: int = c.coins
	check(School.enroll(c, w) and c.coins == m0 - 250 and School.block(c, w2) == "Aulas llenas" and not School.enroll(c, w), "un curso a la vez en el nivel 1")
	check(absf(School.left(c, w) - 600.0) < 2.0 and School.can_practice(c), "el primer curso dura 10 minutos")
	check(School.practice(c, 3) == 1 and absf(School.left(c, w) - 240.0) < 2.0 and not School.can_practice(c) and School.practice(c, 3) == 0, "la práctica lo acorta un 60 %, una sola vez")
	check(not School.tick(c), "no aprueba antes de tiempo")
	w["class"]["t1"] = c.now() - 1.0
	check(School.tick(c) and int(w["lv"]) == 2 and not w.has("class") and is_equal_approx(float(w["speed"]), sp + 0.05), "al acabar sube a nivel 2")
	check(School.upgrade(c, sb["school"]) and School.rooms(c) == 2 and School.upgrade_block(c, sb["school"]).begins_with("Necesitas nivel"), "la escuela sube a dos aulas")
	check(School.enroll(c, w) and School.enroll(c, w2) and absf(School.left(c, w2) - 480.0) < 2.0, "dos cursos a la vez, más cortos")
	w["lv"] = 5
	w.erase("class")
	check(School.block(c, w) == "Nivel máximo", "el nivel 5 es el máximo")
	# Los de las tiendas también estudian
	var kb: Dictionary = c.place("panaderia", c.plot_rect(c.free_plots_for("panaderia")[0]).position)
	kb["cafe"]["staff"] = []
	Cafe.hire(c, kb["cafe"], "Eva")
	var ev: Dictionary = kb["cafe"]["staff"][0]
	var sal: float = float(ev["salary"])
	check(School.pupils(c).size() == 3 and School.enroll(c, ev), "el panadero va a clase")
	ev["class"]["t1"] = 0.0
	School.tick(c)
	check(School.lv(ev) == 2 and float(ev["salary"]) > sal, "y cobra algo más al aprobar")
	# Averías
	Plant.breakdown(c, f, "produccion", "media")
	var cost: int = Plant.repair_cost(c, f)
	check(Plant.call_technician(c, f) and absf(float(f["fault"]["tech_until"]) - c.now() - 150.0) < 2.0, "con bomberos el técnico tarda la mitad")
	check(FireHouse.ready(c) and FireHouse.pay(c) == 220, "primer aviso listo, paga hasta 220")
	m0 = c.coins
	check(int(FireHouse.finish(c, 0)["coins"]) == 0 and FireHouse.ready(c), "sin estrellas el aviso espera")
	var o: Dictionary = FireHouse.finish(c, 3)
	check(int(o["coins"]) == 220 and c.coins == m0 + 220 and int(o["fixed"]) == 1 and (f["fault"] as Dictionary).is_empty(), "apagarlo paga y arregla la avería")
	check(not FireHouse.ready(c) and FireHouse.wait(c) > 2600.0 and int(FireHouse.finish(c, 3)["coins"]) == 0, "el siguiente, en 45 minutos")
	c.level = 13
	check(FireHouse.upgrade(c, bb["fire"]), "bomberos a nivel 2")
	f["stock"] = 100
	Plant.breakdown(c, f, "produccion", "grave")
	check(int(f["stock"]) == 100, "las averías graves ya no estropean mercancía")
	Plant.repair(c, f)
	Plant.breakdown(c, f, "produccion", "media")
	check(Plant.repair_cost(c, f) < cost, "y el técnico cobra menos (%d en vez de %d)" % [Plant.repair_cost(c, f), cost])
	var c2: Company = Company.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check(int(School.find(c2)["school"]["level"]) == 2 and int(FireHouse.find(c2)["fire"]["level"]) == 2 and School.in_class(c2).size() == School.in_class(c).size(), "se guardan con sus cursos")


## Proveedores y empresas de reparto: la mejor cuesta más y se nota.
func _partners() -> void:
	var c := Company.create()
	c.coins = 5000
	var f: Dictionary = c.place("alimentacion", Vector2i(5, 5), 0, "agro", "lento")["factory"]
	check(c.sign_partners(f) == 0 and c.coins == 4500, "los socios económicos no cobran alta")
	check(c.change_partners(f, "premium", "") and c.coins == 4380, "el proveedor excelente cobra alta (%d)" % c.coins)
	check(c.change_partners(f, "", "expres") and c.coins == 4180, "y el mejor reparto también")
	check(c.change_partners(f, "agro", "lento") and c.change_partners(f, "premium", "expres") and c.coins == 4180, "el alta se paga una sola vez")
	c.coins = 10
	check(not c.change_partners(f, "granja", "") and str(f["supplier"]) == "premium" and c.coins == 10, "sin dinero no hay cambio")
	var bad: Dictionary = {}
	for id: String in ["agro", "granja", "premium"]:
		f["supplier"] = id
		var n: int = 0
		var t: int = 0
		for i: int in 60:
			c.coins = 100000
			f["transit"] = []
			var r: Dictionary = c.buy_lot(f)
			n += int(r["defects"])
			t += int(r["boxes"])
		bad[id] = float(n) / t
	check(bad["agro"] > 0.3 and bad["granja"] < 0.22 and bad["premium"] < 0.06, "cajas malas: %.0f %%, %.0f %% y %.0f %%" % [bad["agro"] * 100.0, bad["granja"] * 100.0, bad["premium"] * 100.0])
	var cheap: Dictionary = Catalog.find("logistics", "lento")
	var best: Dictionary = Catalog.find("logistics", "expres")
	check(Company.carrier_fee(cheap, 300) == 9 and Company.carrier_fee(best, 300) == 42 and Company.carrier_fee(best, 50) == 20, "el mejor reparto cuesta más por pedido")
	var p0: int = Loyalty.points(c, "Prueba")
	Loyalty.delivered(c, "Prueba", true, 0, int(best["trust"]))
	check(Loyalty.points(c, "Prueba") == p0 + 4, "y suma confianza extra")
	Loyalty.delivered(c, "Prueba", false, 3, int(best["trust"]))
	check(Loyalty.points(c, "Prueba") == p0 + 3, "pero no si llega tarde y con roturas")
	# Sin monedas el pedido sale igual y el reparto se descuenta al cobrar
	f["orders"] = [c.new_order(f)]
	f["orders"][0]["packed"] = true
	c.coins = 0
	c.books = {}
	var fee: int = c.ship_quote(f)
	check(c.ship_packed(f) == 1 and c.coins == 0 and int(f["shipments"][0]["due"]) == fee, "sin monedas, el reparto queda a deber")
	var c2: Company = Company.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	check((c2.factories()[0]["factory"]["signed"] as Array).has("expres"), "las altas se guardan")
