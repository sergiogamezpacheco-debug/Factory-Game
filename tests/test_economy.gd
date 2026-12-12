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
	check(c.placement("alimentacion", Vector2i(16, 15), 0) == "sin_carretera", "lejos de la carretera: aviso")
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
	var chk := ReceptionCheck.new(3, 20000, 1, int(f["incoming"]) - int(f["defects"]), int(f["defects"]))
	while not chk.done():
		var bx: Dictionary = chk.current()
		chk.decide(chk.should_accept(bx), int(bx["kind"]))
	c.finish_reception(f, chk, chk.stars())
	check(int(f["incoming"]) == 0 and int(f["stock"]) == 27, "recepción: 9 cajas buenas = 27 uds")
	var made: Array[int] = [3, 3, 3, 3]
	c.finish_production(f, 12, made, 3)
	check(int(f["stock"]) == 15 and f["products"] == [3, 3, 3, 3], "producción consume y produce")
	f["products"] = [20, 20, 20, 20]
	var pk: Array[int] = c.packable_orders(f)
	check(pk.size() == 2 and c.pack_order(f, pk[0]), "empaqueta un pedido")
	var coins0: int = c.coins
	check(c.ship_packed(f, 3) == 1 and (f["shipments"] as Array).size() == 1, "expedición envía lo preparado")
	c.time_offset += 200.0
	c.tick(0.01)
	check(c.coins > coins0 and (f["shipments"] as Array).is_empty(), "el cliente paga")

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
