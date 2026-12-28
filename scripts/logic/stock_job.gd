class_name StockJob
extends RefCounted
## Reglas del supermercado: reponer estantes retirando lo caducado y dar bien el cambio en la caja.

const BATCH: int = 3
const COINS: Array[int] = [1, 2, 5, 10]

var wants: Array[String] = []
var menu: Array[String] = []
var batch: int = 0
## Productos del carro: {id, old, date, done}.
var cart: Array[Dictionary] = []
var good: int = 0
var bad: int = 0
## Cliente en caja: {total, paid, give}.
var bill: Dictionary = {}
var client: int = 0
var served: Array = []
var rng := RandomNumberGenerator.new()


func _init(seed_v: int, menu_v: Array[String], n: int) -> void:
	rng.seed = seed_v
	menu = menu_v
	for i: int in n:
		wants.append(menu[rng.randi_range(0, menu.size() - 1)])
	load_cart()


func batches() -> int:
	return ceili(float(wants.size()) / BATCH)


func done() -> bool:
	return batch >= batches()


func clients() -> int:
	return mini(BATCH, wants.size() - batch * BATCH)


## Seis productos por carro, uno o dos caducados. La fecha se cuenta en días desde hoy.
func load_cart() -> void:
	cart.clear()
	good = 0
	bad = 0
	client = 0
	var old: int = rng.randi_range(1, 2)
	for i: int in 6:
		var is_old: bool = i < old
		cart.append({"id": menu[(i + batch) % menu.size()], "old": is_old, "date": -rng.randi_range(1, 9) if is_old else rng.randi_range(3, 40), "done": false})
	for i: int in range(cart.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: Dictionary = cart[i]
		cart[i] = cart[j]
		cart[j] = t


## Deja el producto en un estante ("" = cubo de caducados). Devuelve si está bien puesto.
func put(i: int, shelf: String) -> bool:
	var it: Dictionary = cart[i]
	if bool(it["done"]):
		return false
	var ok: bool = shelf == "" if bool(it["old"]) else shelf == str(it["id"])
	if ok:
		it["done"] = true
		good += 1
	else:
		bad += 1
	return ok


func stocked() -> bool:
	return cart.all(func(e: Dictionary) -> bool: return bool(e["done"]))


func stock_quality() -> float:
	return clampf(1.0 - bad * 0.2, 0.3, 1.0)


## Cuenta del cliente: importe, billete y cambio que se puede dar con las monedas.
func next_bill() -> Dictionary:
	var total: int = rng.randi_range(6, 38)
	var notes: Array[int] = [10, 20, 50]
	var paid: int = 50
	for n: int in notes:
		if n > total:
			paid = n
			break
	bill = {"id": wants[batch * BATCH + client], "total": total, "paid": paid, "give": 0}
	return bill


func change() -> int:
	return int(bill["paid"]) - int(bill["total"])


func add_coin(v: int) -> void:
	bill["give"] = int(bill["give"]) + v


## Entrega el cambio. Devuelve la diferencia (0 = exacto).
func hand_over() -> int:
	var off: int = int(bill["give"]) - change()
	var q: float = 1.0 if off == 0 else 0.4
	served.append({"id": bill["id"], "q": lerpf(stock_quality(), q, 0.55)})
	client += 1
	return off


func next_batch() -> void:
	batch += 1
	if not done():
		load_cart()


func quality() -> float:
	var t: float = 0.0
	for s: Dictionary in served:
		t += float(s["q"])
	return t / maxf(1.0, served.size())
