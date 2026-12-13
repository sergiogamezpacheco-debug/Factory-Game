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

	# Trabajadores
	var cand: Array[Dictionary] = c.candidates()
	check(cand.size() == 3 and float(cand[0]["speed"]) > 0.0, "agencia con 3 candidatos")
	c.coins = 5000
	check(c.hire(f, "produccion", 0, cand[0]) and c.workers() == 1, "contrata en producción")
	var st: int = int(f["stock"])
	c.tick(30.0)
	check(int(f["stock"]) < st, "el trabajador produce solo")
	check(c.upgrade(f) and c.puestos_for(f, "produccion") == 2 and (f["sections"]["produccion"] as Array).size() == 2, "mejora: 2º puesto de producción")

	# Niveles
	var c2 := Company.create()
	c2.add_xp(100 + 250 + 450 + 700)
	check(c2.level == 5 and c2.unlocked("limpieza") and c2.max_factories() == 5, "nivel 5 con 1.500 exp: abre la 2ª tanda")

	# Guardado
	var d: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict()))
	var c3 := Company.from_dict(d)
	check(c3.factories().size() == 1 and c3.buildings.size() == 2 and c3.workers() == 1, "guardar y cargar")
	check(c3.factories()[0]["cell"] == cell, "posición guardada")

	print("ECONOMIA: %d fallos" % failures)
	quit(1 if failures > 0 else 0)


func check(ok: bool, name: String) -> void:
	print(("OK    " if ok else "FALLO ") + name)
	if not ok:
		failures += 1
