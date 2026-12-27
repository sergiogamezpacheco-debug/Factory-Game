class_name PeopleScreen
extends Screen
## «La gente del polígono»: los personajes y qué hay pendiente con cada uno.


func title() -> String:
	return "GENTE"


func build() -> void:
	gradient_bg(Color("4f8fe6"), Color("bfe0ff"))
	top_bar()
	ribbon("LA GENTE DEL POLÍGONO", 126, Kit.BLUE, 640, 34)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 14)
	var m: Dictionary = Story.current(company)
	for id: String in Catalog.data()["cast"]:
		var p: Dictionary = Story.person(id)
		var col := Color(str(p["color"]))
		var card := Kit.panel(Kit.CREAM, 26, 7, 10, col, 5)
		var v := Kit.vbox(3)
		var hold := Kit.panel(col.lightened(0.55), 20, 0, 0)
		hold.custom_minimum_size = Vector2(306, 184)
		var cc := CenterContainer.new()
		cc.add_child(Kit.thumb_live(str(p["model"]), 184, 0.25, 8.0, 1.1))
		hold.add_child(cc)
		v.add_child(hold)
		v.add_child(Kit.text(str(p["name"]).to_upper(), 26, col.darkened(0.25)))
		v.add_child(Kit.text(str(p["role"]), 19, Color("5a648c")))
		var st: String = str(p["line"])
		for cn: String in Catalog.data()["cast_clients"]:
			if str(Catalog.data()["cast_clients"][cn]) == id and company.loyal.has(cn):
				st = "%s %s" % ["★".repeat(Loyalty.stars(company, cn)) + "☆".repeat(3 - Loyalty.stars(company, cn)), "cliente de %s" % cn]
		var mine: bool = str(m.get("who", "")) == id
		if mine:
			st = "Misión: %d de %d" % [Story.progress(company), int(m["target"])] if Story.accepted(company) else "¡Tiene una misión para ti!"
		var l := Kit.text(st, 18, Color("c25b00") if mine else Kit.NAVY)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(300, 46)
		v.add_child(l)
		card.add_child(v)
		card.name = "Person_" + id
		g.add_child(card)
	Kit.place(ui, Kit.scroll(g, screen_h() - 112.0 - 214.0), Vector2(20, 204), Vector2(690, 0))
	nav(-1, "LA GENTE")
