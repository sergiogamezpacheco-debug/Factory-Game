class_name LabScreen
extends Screen
## Minijuegos de las secciones de cada fábrica de nivel 1, en modo práctica.

const TYPES: Array = [["alimentacion", "Alimentación"], ["golosinas", "Golosinas"], ["jugueteria", "Juguetería"], ["puerto", "Otros"]]
const PRODUCTION: Dictionary = {
	"alimentacion": ["Línea de envasado", "Mantén para llenar hasta la marca y tapa en el momento justo.", "drink_zumo", "filling"],
	"golosinas": ["Cocina y moldeado", "Cuece hasta el punto justo y vierte en el molde a tiempo.", "lollipop", "craft"],
	"jugueteria": ["Montaje", "Infla, rellena o atornilla sin pasarte y remata en el momento justo.", "toy_teddy", "craft"],
}

const FINISH: Dictionary = {
	"alimentacion": ["Etiquetado", "Frota para sacar las burbujas de la etiqueta sin arrugarla.", "drink_leche"],
	"golosinas": ["Rebozado", "Frota para cubrir cada golosina de azúcar, ácido o chocolate.", "gummy"],
	"jugueteria": ["Pintura", "Pinta cada juguete con el aerosol sin que chorree.", "toy_car_blue"],
}


func title() -> String:
	return "MINIJUEGOS"


static func script_for(id: String) -> Script:
	match id:
		"reception":
			return ReceptionScreen
		"filling":
			return FillingScreen
		"finish":
			return FinishScreen
		"craft":
			return CraftScreen
		"docking":
			return DockingScreen
		"crane":
			return CraneScreen
		"cafe":
			return CafeShiftScreen
		"recycle":
			return RecycleSortScreen
		"switch":
			return SwitchScreen
		"portico":
			return PorticoScreen
		"wagon":
			return WagonScreen
		"customs":
			return CustomsScreen
		"packing":
			return PackingScreen
		_:
			return LoadingScreen


func games(t: String) -> Array:
	if t == "puerto":
		return [
			["Cafetería", "Turno en la barra", "Rosquillas con topping, cafés, bebidas, batidos y granizados según la comanda.", "donut", "cafe"],
			["Atraque", "Amarrador", "Gobierna contra la corriente, toca el muelle despacio y lanza las amarras.", "boat_small", "docking"],
			["Grúa", "Gruista", "Engancha cada contenedor alineado y suéltalo en la fila de su color.", "container_yellow", "crane"],
			["Reciclaje", "Triaje en cinta", "Arrastra cada residuo a su contenedor antes de que acabe la cinta.", "pet", "recycle"],
			["Tren", "Cambio de agujas", "Manda cada vagón a la vía de su color.", "container_blue", "switch"],
			["Tren", "Carga de vagones", "Reparte el peso y respeta cada estación.", "crate", "wagon"],
			["Puerto seco", "Aduana", "Compara los papeles con el contenedor y sella o retén.", "paper", "customs"],
		]
	var prod: Array = PRODUCTION[t]
	var fin: Array = FINISH[t]
	var out: Array = [
		["Recepción", "Control de entrada", "Revisa el albarán y rechaza cajas rotas, mojadas, caducadas o que sobran.", "box_broken", "reception"],
		["Producción", prod[0], prod[1], prod[2], prod[3]],
		["Acabado", fin[0], fin[1], fin[2], "finish"],
		["Empaquetado", "Preparar pedido", "Elige la caja justa, encaja, cierra, precinta y pega la etiqueta correcta.", "open_box", "packing"],
		["Expedición", "Cargar el camión", "Coloca cada caja en la zona de su parada y reparte el peso.", "truck", "loading"],
	]
	for k: int in Catalog.products(t).size():
		if SpecialScreen.game_of(t, k) != "":
			var p: Dictionary = Catalog.product(k, t)
			var tx: Array = SpecialScreen.TEXTS[str(p["id"])]
			out.append([p["name"], tx[0], tx[1], p["model"], "special_%d" % k, k])
	return out


func build() -> void:
	Kit.world(self, Color("9fb4d6"), Color("d4dcf0"))
	Kit.m3("floor_tiles", self)
	Kit.m3("back_wall", self, Vector3(0, 0, -6))
	Kit.m3("station_yellow", self, Vector3(-2.5, 0, -2.5), 1.2, 0.3)
	Kit.m3("worker_cheer", self, Vector3(1.5, 0, -1.0), 1.4, -0.3)
	cam = Kit.camera(self, Vector3(0, 6, 9), Vector3(0, 1, 0), 50.0)
	top_bar()
	var col := Kit.vbox(12)
	var tabs := Kit.hbox(8)
	for td: Array in TYPES:
		var tb := Kit.button(td[1], Kit.BLUE if td[0] == app.lab_type else Color("8d98b8"), 18, 160, 58)
		tb.name = "LabTab_" + str(td[0])
		var tid: String = td[0]
		tb.pressed.connect(func() -> void:
			app.lab_type = tid
			app.show_lab())
		tabs.add_child(tb)
	col.add_child(tabs)
	col.add_child(Kit.text("Práctica · %s" % ("cafetería, puerto, tren y reciclaje" if app.lab_type == "puerto" else "secciones de %s" % Catalog.factory_type(app.lab_type)["name"]), 26, Kit.WHITE, 8))
	var list := Kit.vbox(12)
	for g: Array in games(app.lab_type):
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
		var kind: int = int(g[5]) if g.size() > 5 else -1
		b.pressed.connect(func() -> void: app.show_minigame(SpecialScreen if kind >= 0 else script_for(id), -1, kind))
		row.add_child(b)
		p.add_child(row)
		list.add_child(p)
	col.add_child(Kit.scroll(list, screen_h() - 124.0 - 58.0 - 34.0 - 24.0 - 130.0))
	Kit.place(ui, col, Vector2(20, 124), Vector2(680, 0))
	nav(4)
