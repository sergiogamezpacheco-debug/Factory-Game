extends TestBase
## Las siete fábricas nuevas: sus 14 minijuegos con toques reales, el edificio por niveles y la cadena completa.

const ONLY: String = "SF_ONLY"


func live(s: WorkScreen, t: float = 6.0) -> bool:
	return await until(func() -> bool: return s.live or s.finished, t) and not s.finished


func hold_until(n: String, cond: Callable, t: float = 8.0) -> void:
	var at: Vector2 = find(n).get_global_rect().get_center()
	await press(at)
	await until(cond, t)
	await release(at)


func bot(s: WorkScreen, pic: String) -> void:
	s.time_left = 400.0
	var k: int = 0
	while not s.finished and k < 120:
		k += 1
		if not await live(s):
			break
		if s.is_queued_for_deletion():
			break
		match s.get_script():
			MixScreen:
				var m := s as MixScreen
				for i: int in 3:
					await hold_until("Tap_%d" % i, func() -> bool: return m.got[i] >= m.want[i] - 0.012)
					if i == 1 and k == 1:
						await shot(pic)
			StampScreen:
				var m := s as StampScreen
				await until(func() -> bool: return m.target() != null and m.target().position.x > -0.18 and not m._down, 8.0)
				if k == 2:
					await shot(pic)
					await until(func() -> bool: return m.target() != null and absf(m.target().position.x + 0.15) < 0.12 and not m._down, 5.0)
				await touch(Vector2(360, 700))
				await wait(0.12)
			PrintScreen:
				var m := s as PrintScreen
				if k == 1:
					await shot(pic)
				await swipe(Vector2(360, 660), Vector2(360, 660) - m.off[m.ink], 6)
				await wait(0.1)
			CutScreen:
				var m := s as CutScreen
				if k == 1:
					await shot(pic)
				await swipe(m.line[0], m.line[1] + Vector2(0, 8), 10)
				await wait(0.5)
			SewScreen:
				var m := s as SewScreen
				var p := Vector2(360, 700)
				await press(p)
				while m.live and m.going:
					var dx: float = clampf(-m.seam_x(m.t + 0.03) - m.x, -40.0, 40.0)
					await move(p, p + Vector2(dx, 0))
					if k == 1 and m.t > 3.0 and pic != "":
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots_dir, pic])
						pic = ""
				await release(p)
			NestScreen:
				var m := s as NestScreen
				# Resuelve la tela: busca un sitio para cada pieza
				var sol: Array = solve(m)
				for i: int in m.parts.size():
					var c: Vector2i = m.parts[i][0]
					var from: Vector2 = m._pos(i) + (Vector2(c) + Vector2(0.5, 0.5)) * m._size(i)
					await swipe(from, NestScreen.O + (Vector2(sol[i] + c) + Vector2(0.5, 0.5)) * NestScreen.CELL, 5)
					if i == 2 and k == 1:
						await shot(pic)
			ReactorScreen:
				var m := s as ReactorScreen
				var a: Vector2 = find("Cool").get_global_rect().get_center()
				var b: Vector2 = find("Vent").get_global_rect().get_center()
				while m.live:
					if m.sim.press > 0.6:
						await press(b)
						await until(func() -> bool: return m.sim.press < 0.5 or not m.live, 3.0)
						await release(b)
					elif m.sim.heat > 0.6:
						await press(a)
						await until(func() -> bool: return m.sim.heat < 0.5 or not m.live, 3.0)
						await release(a)
					else:
						await frames(1)
					if k == 1 and m.sim.green > 2.0 and pic != "":
						await shot(pic)
						pic = ""
			BlowScreen:
				var m := s as BlowScreen
				m.speed = 0.25
				await hold_until("Blow", func() -> bool: return m.v >= 0.925)
				if k == 1:
					await shot(pic)
			PourScreen:
				var m := s as PourScreen
				var p := Vector2(360, 600)
				await press(p)
				await move(p, p + Vector2(0, 170))
				await until(func() -> bool: return m.fill > 0.5, 6.0)
				if k == 2:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots_dir, pic])
				await until(func() -> bool: return m.fill > 0.89, 6.0)
				await release(p)
			ForgeScreen:
				var m := s as ForgeScreen
				m.pace = 0.4
				if m.heat < 0.45:
					await hold_until("Oven", func() -> bool: return m.heat > 0.85)
				await until(func() -> bool: return m.on_beat() and not m._busy, 4.0)
				if k == 3:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots_dir, pic])
					await until(func() -> bool: return not m.on_beat(), 2.0)
					await until(func() -> bool: return m.on_beat(), 2.0)
				await touch(Vector2(360, 700))
				await wait(0.15)
			WireScreen:
				var m := s as WireScreen
				var paths: Array = route(m)
				for i: int in paths.size():
					var w: Array = paths[i]
					await press(m.at(w[0]))
					for q: int in w.size() - 1:
						await move(m.at(w[q]), m.at(w[q + 1]))
					await release(m.at(w[-1]))
					if i == 1 and k == 1:
						await shot(pic)
			SolderScreen:
				var m := s as SolderScreen
				for i: int in m.spots.size():
					await press(m.spots[i])
					await until(func() -> bool: return m.v > 0.68, 4.0)
					if i == 1 and k == 1:
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots_dir, pic])
					await release(m.spots[i])
					await wait(0.05)
			LayerScreen:
				var m := s as LayerScreen
				m.pace = 0.3
				if m.phase == "pick":
					await touch(find("Part_" + str(m.layers[m.step][0])).get_global_rect().get_center())
				if k == 5:
					await shot(pic)
				await until(func() -> bool: return m.phase == "drop" and absf(m.falling.position.x) < 0.12, 6.0)
				await touch(Vector2(360, 600))
				await until(func() -> bool: return m.phase != "fall", 2.0)
			BoardScreen:
				var m := s as BoardScreen
				while m.live and not m.queue.is_empty():
					var i: int = m.queue[0]
					var guard: int = 0
					while not BoardScreen.ROUND.has(str(m.pieces[i]["shape"])) and int(m.pieces[i]["turn"]) != int(m.pieces[i]["want"]) and guard < 4:
						guard += 1
						await touch(m.slot(0))
					await swipe(m.slot(0), (m.pieces[i]["at"] as Vector2) + Vector2(0, 46), 5)
					if m.queue.size() == 5 and pic != "":
						await shot(pic)
						pic = ""
		await frames(2)
	await until(func() -> bool: return s.finished, 4.0)


## Sitio de cada patrón en la tela (búsqueda).
func solve(m: NestScreen) -> Array:
	var sol: Array = []
	sol.resize(m.parts.size())
	_try(m.parts, 0, {}, sol)
	return sol


func _try(parts: Array, i: int, used: Dictionary, sol: Array) -> bool:
	if i == parts.size():
		return true
	for y: int in NestScreen.H:
		for x: int in NestScreen.W:
			var cells: Array = (parts[i] as Array).map(func(c: Vector2i) -> Vector2i: return c + Vector2i(x, y))
			if cells.all(func(c: Vector2i) -> bool: return c.x < NestScreen.W and c.y < NestScreen.H and not used.has(c)):
				var next: Dictionary = used.duplicate()
				for c: Vector2i in cells:
					next[c] = true
				sol[i] = Vector2i(x, y)
				if _try(parts, i + 1, next, sol):
					return true
	return false


## Caminos del circuito (búsqueda en profundidad por parejas).
func route(m: WireScreen) -> Array:
	var used: Dictionary = {}
	for e: Array in m.ends:
		for c: Vector2i in e:
			used[c] = true
	var out: Array = []
	_route(m.ends, 0, used, out)
	return out


func _route(ends: Array, i: int, used: Dictionary, out: Array) -> bool:
	if i == ends.size():
		return true
	# Prueba primero los caminos cortos
	var open: Array = [[ends[i][0]]]
	var tries: int = 0
	while not open.is_empty() and tries < 1500:
		tries += 1
		var p: Array = open.pop_front()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q: Vector2i = p[-1] + d
			if q == ends[i][1]:
				var next: Dictionary = used.duplicate()
				for c: Vector2i in p:
					next[c] = true
				out.append(p + [q])
				if _route(ends, i + 1, next, out):
					return true
				out.pop_back()
			elif q.x >= 0 and q.y >= 0 and q.x < WireScreen.N and q.y < WireScreen.N and not used.has(q) and not p.has(q):
				open.append(p + [q])
	return false


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	Game.reset()
	app = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(app)
	await wait(0.5)
	var c: Company = Game.company
	c.coins = 9000000
	c.unlock_all = true
	c.level = 25
	c.tutorial = 99
	var only: String = OS.get_environment(ONLY)
	# Los 14 minijuegos en práctica
	for t: String in Trades.GAMES:
		for st: int in 2:
			var g: Array = Trades.game(t, st)
			if only != "" and only != str(g[0]) and only != "juegos":
				continue
			app.lab_type = t
			app.show_lab()
			await wait(0.5)
			if st == 0:
				await shot("O0_%s" % t)
			await tap_named("Lab_" + str(g[0]))
			await wait(0.8)
			var s: WorkScreen = app.screen
			await bot(s, "O1_%s" % g[0])
			await wait(1.0)
			check(s.finished and s.job.stars() >= 2, "%s: %d de %d buenas, %d perfectas, %d estrellas" % [g[1], s.job.good, s.job.rounds, s.job.perfect, s.job.stars()])
	if only != "" and only != "mapa":
		_end()
		return
	# Una de cada en el mapa, por niveles
	var uids: Dictionary = {}
	for t: String in Trades.GAMES:
		var b: Dictionary = c.place(t, c.plot_rect(c.free_plots_for(t)[0]).position, 0, str(Catalog.factory_type(t)["suppliers"][1]["id"]), "expres")
		check(not b.is_empty(), "construye %s" % t)
		uids[t] = int(b["uid"])
	for lv: int in [1, 4, 10]:
		for t: String in uids:
			c.factory_by_uid(uids[t])["factory"]["level"] = lv
		app.show_map()
		await wait(1.5)
		for t: String in uids:
			var ms: MapScreen = app.screen
			ms.cam_target = ms.rect_center(c.brect(c.factory_by_uid(uids[t])))
			ms.zoom = 17.0
			ms._update_camera()
			await shot("O2_%s_%02d" % [t, lv])
	# Cadena completa: comprar, fabricar, acabar, empaquetar
	for t: String in ["limpieza", "metalurgia", "tecnologia"]:
		var f: Dictionary = c.factory_by_uid(uids[t])["factory"]
		f["level"] = 4
		Plant.ensure(f)
		f["stock"] = 30
		# Los robots del nivel 10 pueden haber fabricado ya algo
		(f["products"] as Array).fill(0)
		(f["finished"] as Array).fill(0)
		f["order_timer"] = -9999.0
		f["orders"] = [{"client": "Hotel Miramar", "need": [0, 2, 0, 0, 0, 0, 0, 2], "unit_price": 20.0, "xp": 10, "packed": false}]
		app.show_factory(uids[t])
		await wait(1.0)
		await shot("O3_%s" % t)
		(app.screen as FactoryScreen).play_section("produccion")
		await wait(0.8)
		var s: WorkScreen = app.screen
		check(s.plan.any(func(e: Array) -> bool: return int(e[0]) == 1) and s.plan.any(func(e: Array) -> bool: return int(e[0]) == 7), "%s: fabrica lo que piden los pedidos" % t)
		await bot(s, "")
		await wait(1.0)
		check(int(f["products"][1]) >= 2 and int(f["products"][7]) >= 2 and int(f["stock"]) < 30, "%s: productos al almacén" % t)
		app.show_factory(uids[t])
		await wait(0.6)
		(app.screen as FactoryScreen).play_section("acabado")
		await wait(0.8)
		await bot(app.screen, "")
		await wait(1.0)
		check(int(f["finished"][1]) >= 2, "%s: con acabado" % t)
		app.show_minigame(PackingScreen, uids[t])
		await wait(0.8)
		await shot("O4_%s_empaquetado" % t)
	app.show_orders()
	await wait(0.6)
	await shot("O5_pedidos")
	_end()


func _end() -> void:
	print("OFICIOS: %d fallos" % failures)
	get_tree().quit(1 if failures > 0 else 0)
