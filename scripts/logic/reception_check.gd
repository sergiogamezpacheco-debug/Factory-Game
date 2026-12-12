class_name ReceptionCheck
extends RefCounted
## Recepción: comparar cada caja con el albarán y aceptarla en su zona o rechazarla.
## Una caja se acepta si no tiene defectos visibles, no está caducada y aún falta de ese producto.

const DEFECTS: Array[String] = ["golpe", "mojada", "caducada"]

var expected: Array[int] = [0, 0, 0, 0]
var received: Array[int] = [0, 0, 0, 0]
var boxes: Array[Dictionary] = []
var index: int = 0
var mistakes: int = 0
var today: int = 0
var log: Array[String] = []
var rng := RandomNumberGenerator.new()


## good_total < 0: albarán aleatorio (práctica). Si no, reparte good_total cajas buenas.
func _init(seed_value: int, today_day: int, extra_good: int = 1, good_total: int = -1, defects: int = 3) -> void:
	rng.seed = seed_value
	today = today_day
	if good_total < 0:
		for k: int in 4:
			expected[k] = rng.randi_range(2, 3)
	else:
		for n: int in good_total:
			expected[rng.randi_range(0, 3)] += 1
	for k: int in 4:
		for n: int in expected[k]:
			boxes.append(_box(k, ""))
	for n: int in defects:
		boxes.append(_box(rng.randi_range(0, 3), DEFECTS[n % DEFECTS.size()]))
	for n: int in extra_good:
		var extra: Dictionary = _box(rng.randi_range(0, 3), "")
		extra["extra"] = true
		boxes.append(extra)
	# Barajar sin que la primera caja sea defectuosa, para aprender el gesto.
	for i: int in range(boxes.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: Dictionary = boxes[i]
		boxes[i] = boxes[j]
		boxes[j] = t
	for i: int in boxes.size():
		if str(boxes[i]["defect"]) == "":
			var first: Dictionary = boxes[0]
			boxes[0] = boxes[i]
			boxes[i] = first
			break


func _box(kind: int, defect: String) -> Dictionary:
	var expires: int = today - rng.randi_range(2, 40) if defect == "caducada" else today + rng.randi_range(20, 300)
	return {"kind": kind, "defect": defect, "expires": expires, "lot": "L-%03d" % rng.randi_range(100, 999)}


func current() -> Dictionary:
	return boxes[index] if index < boxes.size() else {}


func should_accept(b: Dictionary) -> bool:
	return str(b["defect"]) == "" and int(b["expires"]) >= today and received[int(b["kind"])] < expected[int(b["kind"])]


## accept=false significa enviarla a rechazo. Devuelve un texto para el jugador.
func decide(accept: bool, zone_kind: int = -1) -> String:
	var b: Dictionary = current()
	if b.is_empty():
		return ""
	index += 1
	var k: int = int(b["kind"])
	var ok: bool = should_accept(b)
	var out: String
	if accept:
		if not ok:
			mistakes += 1
			if int(b["expires"]) < today:
				out = "¡Estaba caducada!"
			elif str(b["defect"]) != "":
				out = "¡Caja %s aceptada!" % ("golpeada" if b["defect"] == "golpe" else "mojada")
			else:
				out = "¡Sobraba: no viene en el albarán!"
		elif zone_kind != k:
			mistakes += 1
			out = "Zona equivocada"
		else:
			received[k] += 1
			out = "Correcto"
	else:
		if ok:
			mistakes += 1
			out = "Era una caja buena"
		else:
			out = "Bien rechazada"
	log.append(out)
	return out


func done() -> bool:
	return index >= boxes.size()


func progress() -> float:
	return float(index) / float(boxes.size())


func stars() -> int:
	if mistakes == 0:
		return 3
	return 2 if mistakes <= 2 else 1


func accepted_total() -> int:
	var t: int = 0
	for v: int in received:
		t += v
	return t


## Cajas reales (no sobrantes) ya revisadas.
func real_boxes_seen() -> int:
	var n: int = 0
	for i: int in index:
		if not boxes[i].get("extra", false):
			n += 1
	return n


func defect_count_seen() -> int:
	var n: int = 0
	for i: int in index:
		if str(boxes[i]["defect"]) != "":
			n += 1
	return n
