extends SceneTree
## godot --headless -s tests/test_economy.gd

var failures: int = 0


func _initialize() -> void:
	# Tablero
	for s: int in [1, 2, 3, 4, 5]:
		var b := MatchBoard.new(s)
		check(b.find_groups().is_empty() and b.has_move(), "tablero %d sin grupos y con movimiento" % s)
	var b := MatchBoard.new(11)
	var h: Array[Vector2i] = b.hint()
	var steps: Array = b.try_swap(h[0], h[1])
	check(not steps.is_empty(), "la pista es un movimiento válido")
	var empty: bool = false
	for v: int in b.cells:
		empty = empty or v == MatchBoard.EMPTY
	check(not empty and b.find_groups().is_empty(), "tablero estable tras resolver")
	var removed: int = 0
	var spawned: int = 0
	for st: Dictionary in steps:
		removed += (st["removed"] as Array).size()
		spawned += (st["spawned"] as Array).size()
	check(removed > 0 and spawned >= removed - steps.size(), "retira y repone piezas")
	var copy := b.cells.duplicate()
	check(b.try_swap(Vector2i(0, 0), Vector2i(2, 0)).is_empty() and b.cells == copy, "no intercambia celdas lejanas")
	var bb := MatchBoard.new(21)
	bb.set_kind(Vector2i(3, 3), MatchBoard.BOMB)
	var bs: Array = bb.try_swap(Vector2i(3, 3), Vector2i(3, 4))
	check(not bs.is_empty() and (bs[0]["removed"] as Array).size() == 9, "la bomba retira 3x3")

	# Empresa
	var c := Company.create()
	c.rng.seed = 5
	check(not c.build_factory("electronica", "agro", "expres"), "electrónica bloqueada en nivel 1")
	check(c.build_factory("alimentacion", "agro", "expres"), "construye alimentación")
	check(c.coins == 600 and c.stock == 30 and c.orders.size() == 3, "coste y primer lote")
	check(not c.build_factory("alimentacion", "agro", "expres"), "solo una fábrica por ahora")
	var before: int = c.coins
	var r: Dictionary = c.buy_lot()
	check(r["ok"] and c.coins == before - int(r["cost"]) and c.stock == 30 + int(r["delivered"]), "compra lote")
	check(c.can_play(0) and not c.can_play(1), "puesto 2 bloqueado en nivel 1")
	var session := c.new_session(9)
	session.sorted = [7, 5, 6, 5]
	session.moves_left = 9
	var stock_before: int = c.stock
	var res: Dictionary = c.finish_puzzle(session)
	check(res["won"] and res["stars"] == 3 and c.stock == stock_before - 20 and c.products[0] == 5, "partida suma productos")
	check(res["xp"] == 40, "experiencia por partida")
	c.add_xp(c.xp_needed() - c.xp)
	check(c.level == 2 and c.puesto_unlocked(1), "sube de nivel y abre el puesto 2")
	check(c.hire(1) and c.workers() == 1, "contrata trabajador")
	var s0: int = c.stock
	c.tick(16.5)
	check(c.stock == s0 - 2, "el trabajador clasifica solo")
	c.products = [20, 20, 20, 20]
	var coins0: int = c.coins
	check(c.ship(0) and c.shipments.size() == 1, "envía pedido")
	c.time_offset += 100.0
	c.tick(0.01)
	check(c.shipments.is_empty() and c.coins > coins0, "el cliente paga al llegar")
	var d: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict()))
	var c2 := Company.from_dict(d)
	check(c2.level == c.level and c2.products == c.products and c2.supplier_id == "agro" and c2.workers() == 1, "guardar y cargar")

	print("ECONOMIA: %d fallos" % failures)
	quit(1 if failures > 0 else 0)


func check(ok: bool, name: String) -> void:
	print(("OK    " if ok else "FALLO ") + name)
	if not ok:
		failures += 1
