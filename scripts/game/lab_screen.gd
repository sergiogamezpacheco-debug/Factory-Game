class_name LabScreen
extends Screen
## Minijuegos de las secciones de la fábrica de Alimentación, en modo práctica.

const GAMES: Array = [
	["Recepción", "Control de entrada", "Revisa el albarán y rechaza cajas golpeadas, mojadas, caducadas o que sobran.", "box_dent", "reception"],
	["Producción", "Línea de envasado", "Mantén para llenar hasta la marca y tapa en el momento justo.", "drink_zumo", "filling"],
	["Empaquetado", "Preparar pedido", "Elige la caja justa, encaja los productos y precinta.", "pack_agua", "packing"],
	["Expedición", "Cargar el camión", "Coloca cada caja en la zona de su parada y reparte el peso.", "crate", "loading"],
]


func title() -> String:
	return "MINIJUEGOS"


static func script_for(id: String) -> Script:
	match id:
		"reception":
			return ReceptionScreen
		"filling":
			return FillingScreen
		"packing":
			return PackingScreen
		_:
			return LoadingScreen


func build() -> void:
	Kit.world(self, Color("9fb4d6"), Color("d4dcf0"))
	Kit.m3("floor_tiles", self)
	Kit.m3("back_wall", self, Vector3(0, 0, -6))
	Kit.m3("station_yellow", self, Vector3(-2.5, 0, -2.5), 1.2, 0.3)
	Kit.m3("worker_cheer", self, Vector3(1.5, 0, -1.0), 1.4, -0.3)
	cam = Kit.camera(self, Vector3(0, 6, 9), Vector3(0, 1, 0), 50.0)
	top_bar()
	var col := Kit.vbox(12)
	col.add_child(Kit.text("Fábrica de Alimentación · secciones", 28, Kit.WHITE, 8))
	for g: Array in GAMES:
		var p := Kit.panel(Kit.WHITE, 20, 5, 12)
		var row := Kit.hbox(12)
		row.add_child(Kit.thumb(g[3], 90))
		var info := Kit.vbox(2)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var h := Kit.text("%s · %s" % [g[0], g[1]], 24, Kit.NAVY)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		info.add_child(h)
		var d := Kit.text(g[2], 18, Color("5a648c"))
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(330, 0)
		info.add_child(d)
		row.add_child(info)
		var b := Kit.button("JUGAR", Kit.ORANGE, 24, 130, 70)
		b.name = "Lab_" + str(g[4])
		var id: String = g[4]
		b.pressed.connect(func() -> void: app.show_minigame(script_for(id), false))
		row.add_child(b)
		p.add_child(row)
		col.add_child(p)
	Kit.place(ui, col, Vector2(20, 130), Vector2(680, 0))
	nav(4)
