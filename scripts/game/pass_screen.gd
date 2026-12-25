class_name PassScreen
extends Screen
## Pase de temporada gratis: 20 pasos con premios de aspecto, según la fecha real.

const NAMES: Dictionary = {"gift": "Regalos para la plaza", "snowman": "Muñeco de nieve", "xmas_tree": "Árbol gigante", "p_rosas": "Ramo gigante", "p_novia": "Ramo de novia", "heart_arch": "Arco de flores", "p_lavanda": "Lavanda para la plaza", "p_centro": "Centro de flores", "p_bonsai": "Bonsái gigante",
	"pot_girasol": "Girasoles", "sailboat": "Velero de adorno", "lighthouse": "Faro en miniatura", "crate": "Cajas de cosecha", "tree": "Árbol de la plaza", "pumpkin": "Calabaza gigante", "lollipop": "Piruleta gigante", "candy_red": "Caramelo gigante"}
var s: Dictionary
var body: Control


func title() -> String:
	return "PASE"


func build() -> void:
	s = Pass.season(company.now())
	top_bar()
	nav(-1)
	if s.is_empty():
		gradient_bg(Kit.BLUE, Color("a9d2ff"))
		ribbon("PRÓXIMO PASE MUY PRONTO", 300, Kit.BLUE, 600, 32)
		return
	gradient_bg(Color(str(s["a"])), Color(str(s["b"])))
	Kit.place(ui, Kit.thumb_live(str(s["hero"]), 200, 0.3, 10.0), Vector2(14, 190), Vector2(200, 200))
	Kit.place(ui, Kit.thumb_live(str(s["hero2"]), 170, -0.3, 10.0), Vector2(534, 206), Vector2(170, 170))
	ribbon(str(s["name"]).to_upper(), 124, Color(str(s["c"])), 600, 34)
	_draw()


func _draw() -> void:
	if body != null:
		ui.remove_child(body)
		body.queue_free()
	body = Control.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(body)
	var st: int = Pass.step(company)
	var got: int = Pass.claimed(company)
	var step: int = int(Pass.cfg()["step"])
	var into: int = Pass.points(company) - st * step
	var inf := Kit.vbox(5)
	var dl: int = Pass.days_left(company.now())
	inf.add_child(Kit.text("Gratis · %s" % ("último día" if dl == 0 else "queda%s %d día%s" % ["n" if dl > 1 else "", dl, "s" if dl > 1 else ""]), 22, Kit.WHITE, 7))
	inf.add_child(Kit.text("PASO %d DE %d" % [st, Pass.STEPS], 31, Color("ffe27a"), 9))
	var pb := Bar.new(290, 30, Color("ffc21f"))
	pb.value = 1.0 if st >= Pass.STEPS else float(into) / step
	inf.add_child(pb)
	inf.add_child(Kit.text("¡Pase completo!" if st >= Pass.STEPS else "%d / %d puntos" % [into, step], 21, Kit.WHITE, 6))
	Kit.place(body, inf, Vector2(215, 218), Vector2(290, 0))
	# Cómo ganar puntos
	var pts: Dictionary = Pass.cfg()["points"]
	var foot := Kit.panel(Kit.CREAM, 26, 6, 12)
	var fv := Kit.vbox(6)
	fv.add_child(Kit.text("CÓMO GANAR PUNTOS HOY", 22, Kit.NAVY))
	var rows: Array = []
	for d: Dictionary in Goals.daily(company):
		if not bool(d["claimed"]) and rows.size() < 2:
			rows.append(["box", str(d["text"]), "cobrar" if bool(d["done"]) else "%s / %s" % [fmt(int(d["progress"])), fmt(int(d["target"]))], int(pts["daily"])])
	var dy: Dictionary = Records.daily(company, LabScreen.DAILY_POOL)
	rows.append(["trophy", "Supera el reto del día", "1 / 1" if bool(dy["done"]) else "0 / 1", int(pts["reto"])])
	rows.append(["truck", "Cada pedido que envíes", "", int(pts["order"])])
	rows.append(["gift", "Partida de 3 estrellas", "", int(pts["stars3"])])
	for e: Array in rows:
		var r := Kit.hbox(10)
		r.add_child(Kit.thumb(str(e[0]), 38))
		var a := left_text(str(e[1]), 19, Kit.NAVY, 0, true)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(a)
		if e[2] != "":
			r.add_child(Kit.text(str(e[2]), 19, Color("5a648c")))
		r.add_child(Kit.text("+%d" % int(e[3]), 23, Color("c25b00")))
		fv.add_child(r)
	foot.add_child(fv)
	Kit.place(body, foot, Vector2(20, 0), Vector2(680, 0))
	var fh: float = foot.get_combined_minimum_size().y
	foot.position.y = screen_h() - 124.0 - fh
	# Pasos
	var list := Kit.vbox(10)
	for i: int in range(1, Pass.STEPS + 1):
		list.add_child(_step(i, i <= got, i <= st))
	var sc := Kit.scroll(list, screen_h() - 124.0 - fh - 12.0 - 398.0)
	Kit.place(body, sc, Vector2(20, 398), Vector2(692, 0))
	(func() -> void:
		await get_tree().process_frame
		if is_instance_valid(sc):
			sc.scroll_vertical = maxi(0, (got - 1) * 114)).call_deferred()


func _step(i: int, got: bool, open: bool) -> Control:
	var now: bool = open and not got
	var e: Dictionary = Pass.reward(s, i)
	var kind: String = str(e["kind"])
	var p := Kit.panel(Color("d9f3d6") if got else (Color("fff3c4") if now else Kit.WHITE), 24, 6, 8, Kit.GREEN if got else (Color("ffb400") if now else Color("b9c3d8")), 5 if now else 3)
	p.custom_minimum_size = Vector2(672, 104)
	var h := Kit.hbox(14)
	var nb := Kit.panel(Color(str(s["c"])) if open else Color("8d98b8"), 28, 0, 6)
	nb.custom_minimum_size = Vector2(56, 56)
	nb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nb.add_child(Kit.text(str(i), 25, Kit.WHITE, 6))
	h.add_child(nb)
	h.add_child(Kit.icon("coin" if kind == "coins" else "gem", 70) if kind in ["coins", "gems"] else Kit.thumb(str(e["model"]), 80, 0.4, 14.0))
	var v := Kit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(left_text({"coins": "%d monedas" % int(e.get("n", 0)), "gems": "%d gemas" % int(e.get("n", 0)), "hat": "Adorno para tus camiones"}.get(kind, NAMES.get(str(e.get("model", "")), "Adorno")), 25, Kit.NAVY, 0, true))
	if kind in ["decor", "hat"]:
		v.add_child(left_text("Para siempre en tu polígono" if kind == "decor" else "Lo llevan todos en el techo", 18, Color("5a648c")))
	h.add_child(v)
	if got:
		h.add_child(Kit.text("✔", 42, Color("2a8a3a")))
	elif now:
		var b := Kit.button("RECOGER", Kit.GREEN, 22, 160, 66)
		b.name = "ClaimStep%d" % i
		b.disabled = i != Pass.claimed(company) + 1
		b.pressed.connect(func() -> void:
			var r: Dictionary = Pass.claim(company)
			Sfx.play("achievement")
			if str(r.get("kind", "")) in ["decor", "hat"]:
				toast("Ya lo tienes puesto: míralo en el mapa")
			Game.save()
			_draw())
		h.add_child(b)
	else:
		var lk := Kit.icon("lock", 42)
		lk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(lk)
	p.add_child(h)
	return p
