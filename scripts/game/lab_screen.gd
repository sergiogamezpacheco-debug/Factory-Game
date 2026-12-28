class_name LabScreen
extends Screen
## Minijuegos de las secciones de cada fábrica de nivel 1, en modo práctica.

const TYPES: Array = [["alimentacion", "Alimentación"], ["golosinas", "Golosinas"], ["jugueteria", "Juguetería"], ["floristeria", "Flores"], ["limpieza", "Limpieza"], ["papeleria", "Papelería"], ["textil", "Textil"], ["quimica", "Química"], ["metalurgia", "Metalurgia"], ["electronica", "Electrónica"], ["tecnologia", "Tecnología"], ["puerto", "Otros"]]
const PRODUCTION: Dictionary = {
	"alimentacion": ["Línea de envasado", "Mantén para llenar hasta la marca y tapa en el momento justo.", "drink_zumo", "filling"],
	"golosinas": ["Cocina y moldeado", "Cuece hasta el punto justo y vierte en el molde a tiempo.", "lollipop", "craft"],
	"floristeria": ["Riego y cuidados", "Riega hasta la franja verde y quita bichos y hojas secas.", "pot_rosa", "garden"],
	"jugueteria": ["Montaje", "Infla, rellena o atornilla sin pasarte y remata en el momento justo.", "toy_teddy", "craft"],
}

## Minijuegos que pueden salir en el reto del día.
const DAILY_POOL: Array = [["alimentacion", "reception"], ["alimentacion", "filling"], ["golosinas", "craft"], ["jugueteria", "craft"], ["floristeria", "garden"], ["floristeria", "arrange"], ["alimentacion", "packing"], ["golosinas", "finish"], ["puerto", "cafe"], ["puerto", "bakery"], ["puerto", "grill"], ["puerto", "stock"], ["puerto", "dress"], ["puerto", "machine"], ["puerto", "fire"], ["puerto", "recycle"], ["puerto", "crane"], ["jugueteria", "loading"], ["limpieza", "mix"], ["papeleria", "print"], ["textil", "sew"], ["textil", "nest"], ["quimica", "reactor"], ["metalurgia", "forge"], ["electronica", "wire"], ["tecnologia", "board"]]

const FINISH: Dictionary = {
	"alimentacion": ["Etiquetado", "Frota para sacar las burbujas de la etiqueta sin arrugarla.", "drink_leche"],
	"golosinas": ["Rebozado", "Frota para cubrir cada golosina de azúcar, ácido o chocolate.", "gummy"],
	"floristeria": ["Arreglo", "Corta las hojas secas y pulveriza cada planta.", "pot_girasol", "arrange"],
	"jugueteria": ["Pintura", "Pinta cada juguete con el aerosol sin que chorree.", "toy_car_blue"],
}


func title() -> String:
	return "MINIJUEGOS"


static func script_for(id: String) -> Script:
	var own: Script = Trades.script_for(id)
	if own != null:
		return own
	match id:
		"reception":
			return ReceptionScreen
		"filling":
			return FillingScreen
		"garden":
			return GardenScreen
		"arrange":
			return ArrangeScreen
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
		"bakery":
			return BakeryShiftScreen
		"grill":
			return GrillShiftScreen
		"stock":
			return StockShiftScreen
		"dress":
			return DressShiftScreen
		"machine":
			return MachineScreen
		"fire":
			return FireScreen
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
			["Panadería", "Masa y horno", "Pliega la masa al ritmo y saca cada pan cuando esté en su punto.", "loaf", "bakery"],
			["Food truck", "Plancha y montaje", "Gira la carne a tiempo y monta la hamburguesa del ticket sin que se caiga.", "burger", "grill"],
			["Supermercado", "Estantes y caja", "Repón cada producto, tira lo caducado y da el cambio justo.", "drink_leche", "stock"],
			["Tienda de ropa", "Vestir al cliente", "Memoriza la foto y repite el conjunto prenda a prenda.", "p_camiseta", "dress"],
			["Escuela", "Práctica de taller", "Mira el orden de los mandos y repítelo sin equivocarte.", "gear", "machine"],
			["Bomberos", "Apagar el incendio", "Apunta la manguera a cada ventana antes de que el fuego salte.", "person_4", "fire"],
			["Atraque", "Amarrador", "Gobierna contra la corriente, toca el muelle despacio y lanza las amarras.", "boat_small", "docking"],
			["Grúa", "Gruista", "Engancha cada contenedor alineado y suéltalo en la fila de su color.", "container_yellow", "crane"],
			["Reciclaje", "Triaje en cinta", "Arrastra cada residuo a su contenedor antes de que acabe la cinta.", "pet", "recycle"],
			["Tren", "Cambio de agujas", "Manda cada vagón a la vía de su color.", "container_blue", "switch"],
			["Tren", "Carga de vagones", "Reparte el peso y respeta cada estación.", "crate", "wagon"],
			["Puerto seco", "Aduana", "Compara los papeles con el contenedor y sella o retén.", "paper", "customs"],
		]
	var own: bool = Trades.has(t)
	var g0: Array = Trades.game(t, 0) if own else []
	var g1: Array = Trades.game(t, 1) if own else []
	var prod: Array = [g0[1], g0[2], g0[3], g0[0]] if own else PRODUCTION[t]
	var fin: Array = [g1[1], g1[2], g1[3], g1[0]] if own else FINISH[t]
	var out: Array = [
		["Recepción", "Control de entrada", "Revisa el albarán y rechaza cajas rotas, mojadas, caducadas o que sobran.", "box_broken", "reception"],
		["Producción", prod[0], prod[1], prod[2], prod[3]],
		["Acabado", fin[0], fin[1], fin[2], fin[3] if fin.size() > 3 else "finish"],
		["Empaquetado", "Preparar pedido", "Elige la caja justa, encaja, cierra, precinta y pega la etiqueta correcta.", "open_box", "packing"],
		["Expedición", "Cargar el camión", "Coloca cada caja en la zona de su parada y reparte el peso.", "truck", "loading"],
	]
	for k: int in Catalog.products(t).size():
		if SpecialScreen.game_of(t, k) != "":
			var p: Dictionary = Catalog.product(k, t)
			var tx: Array = SpecialScreen.BOUQUETS.get(str(p["id"]), SpecialScreen.TEXTS.get(str(p["id"]), []))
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
	var tabs := GridContainer.new()
	tabs.columns = 4
	tabs.add_theme_constant_override("h_separation", 8)
	tabs.add_theme_constant_override("v_separation", 6)
	for td: Array in TYPES:
		var tb := Kit.button(td[1], Kit.BLUE if td[0] == app.lab_type else Color("8d98b8"), 18, 164, 46)
		tb.name = "LabTab_" + str(td[0])
		var tid: String = td[0]
		tb.pressed.connect(func() -> void:
			app.lab_type = tid
			app.show_lab())
		tabs.add_child(tb)
	col.add_child(tabs)
	col.add_child(Kit.text("Práctica · %s" % ("tiendas, puerto, tren y reciclaje" if app.lab_type == "puerto" else "secciones de %s" % Catalog.factory_type(app.lab_type)["name"]), 26, Kit.WHITE, 8))
	var list := Kit.vbox(12)
	list.add_child(_daily_card())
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
		var rec: Dictionary = Records.of(company, _key(g))
		if not rec.is_empty():
			var ml := Kit.text("%s · récord %d" % [["", "Bronce", "Plata", "Oro"][int(rec["stars"])], int(rec["score"])], 19, [Color.WHITE, Color("a8642a"), Color("6f7f9f"), Color("c98a00")][int(rec["stars"])])
			ml.name = "Medal"
			ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			info.add_child(ml)
		var b := Kit.button("ENTRAR", Kit.ORANGE, 22, 130, 70)
		b.name = "Lab_" + str(g[4])
		var id: String = g[4]
		var kind: int = int(g[5]) if g.size() > 5 else -1
		b.pressed.connect(func() -> void: app.show_minigame(SpecialScreen.script_for(app.lab_type, kind) if kind >= 0 else script_for(id), -1, kind))
		row.add_child(b)
		p.add_child(row)
		list.add_child(p)
	col.add_child(Kit.scroll(list, screen_h() - 124.0 - 150.0 - 34.0 - 24.0 - 130.0))
	Kit.place(ui, col, Vector2(20, 124), Vector2(680, 0))
	nav(4, "PRÁCTICA")


## Clave del récord de cada tarjeta.
func _key(g: Array) -> String:
	var id: String = str(g[4])
	if g.size() > 5:
		return "%s_%s_%d" % [str(SpecialScreen.script_for(app.lab_type, int(g[5])).resource_path).get_file().trim_suffix("_screen.gd"), app.lab_type, int(g[5])]
	var k: String = str(script_for(id).resource_path).get_file().trim_suffix("_screen.gd")
	return "%s_%s" % [k, app.lab_type] if k in ["reception", "packing", "loading", "craft", "finish"] else k


func _daily_card() -> Control:
	var d: Dictionary = Records.daily(company, DAILY_POOL)
	var g: Array = []
	for x: Array in games(str(d["type"])):
		if str(x[4]) == str(d["id"]):
			g = x
	var p := Kit.panel(Color("fff3c4"), 20, 6, 12, Color("ffb400"), 5)
	var row := Kit.hbox(12)
	row.add_child(Kit.thumb(str(g[3]), 90))
	var v := Kit.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for e: Array in [["RETO DEL DÍA", 26, Color("c25b00")], ["%s · %s" % [g[0], g[1]], 21, Kit.NAVY], ["Hecho. Mañana, otro" if bool(d["done"]) else "Consigue 3 estrellas: +3 gemas y monedas", 18, Color("5a648c")]]:
		var l := Kit.text(str(e[0]), int(e[1]), e[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(l)
	var m: Array[int] = Records.medals(company)
	var ml := Kit.text("Tus medallas: %d oro · %d plata · %d bronce" % [m[2], m[1], m[0]], 18, Color("5a648c"))
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(ml)
	row.add_child(v)
	var b := Kit.button("✔" if bool(d["done"]) else "ENTRAR", Kit.GREEN if bool(d["done"]) else Color("d6336c"), 22, 130, 74)
	b.name = "Daily"
	b.pressed.connect(func() -> void: app.show_daily())
	row.add_child(b)
	p.add_child(row)
	return p
