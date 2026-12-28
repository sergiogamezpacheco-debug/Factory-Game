class_name ShopShiftScreen
extends MinigameScreen
## Base de los turnos de las tiendas del barrio: cola, cobro, propinas y resultado.

var k: Dictionary = {}
var hint_l: Label
var _paid: bool = false
var _day: String = ""


func shop() -> String:
	return ""


func section() -> String:
	return str(Catalog.item(shop())["name"])


func exit_note() -> String:
	return "Se cobra lo que ya has servido. Los clientes sin atender siguen en la cola."


func served() -> Array:
	return []


func quality() -> float:
	return 0.0


func total() -> int:
	return 0


func start(_menu: Array[String], _n: int) -> void:
	pass


func scene() -> void:
	pass


func setup_world() -> void:
	var cfg: Dictionary = Cafe.cfg({"shop": shop()})
	var n: int = int(cfg["shift"]["clients"])
	var menu: Array[String] = Cafe.menu(5, {"shop": shop()})
	if from_cafe:
		k = company.factory_by_uid(uid)["cafe"]
		n = maxi(1, Cafe.shift_size(k))
		menu = Cafe.menu(int(k["level"]), k)
		k["busy"] = true
	time_left = float(cfg["shift"]["seconds"])
	coin_from = Vector2(360, 560)
	start(menu, n)
	scene()


func hint(at_y: float) -> void:
	var np := Kit.panel(Kit.NAVY, 20, 4, 10)
	hint_l = Kit.text("", 24, Kit.WHITE)
	hint_l.custom_minimum_size = Vector2(620, 0)
	hint_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	np.add_child(hint_l)
	Kit.place(ui, np, Vector2(40, at_y), Vector2(640, 0))


func canvas(draw: Callable) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void: draw.call(c))
	ui.add_child(c)
	return c


func _exit_tree() -> void:
	super._exit_tree()
	k.erase("busy")


func _pay() -> Dictionary:
	if _paid:
		return {}
	_paid = true
	if not from_cafe:
		return {}
	var n: int = served().size()
	var q: float = quality()
	var out: Dictionary = Cafe.finish_shift(company, k, n, 0, served(), int(round(n * q * float(Cafe.cfg(k)["shift"]["tip"]))) if q > 0.75 else 0, q)
	Game.save()
	return out


func abandon() -> void:
	_pay()


func results() -> Dictionary:
	var q: float = quality()
	var n: int = served().size()
	var stars: int = 0 if n == 0 else (3 if q >= 0.86 and n >= total() else (2 if q >= 0.62 else 1))
	var lines: Array[String] = ["Clientes atendidos: %d de %d" % [n, total()], "Calidad: %d %%" % int(round(q * 100.0))]
	var out: Dictionary = _pay()
	if not out.is_empty():
		lines.append("Ventas %d · propinas %d · mercancía −%d" % [int(out["sales"]), int(out["tips"]), int(out["cost"])])
		lines.append("Ganas %d monedas" % int(out["net"]))
	return {"stars": stars, "lines": lines}


func can_retry() -> bool:
	return not from_cafe or Cafe.shift_size(k) >= 3
