class_name LayerScreen
extends WorkScreen
## Alta tecnología · Producción: elige la pieza que pide el plano y suéltala cuando esté encima de las demás.

const TOP: float = 0.95
## Capas de cada aparato, de abajo arriba: [nombre, color, alto].
const PARTS: Dictionary = {
	"movil": [["Carcasa", "1d2b5e", 0.3], ["Batería", "ff9f1c", 0.24], ["Placa", "2fa84f", 0.16], ["Pantalla", "7fd0ff", 0.14]],
	"dron": [["Base", "3b4468", 0.26], ["Batería", "ff9f1c", 0.3], ["Placa", "2fa84f", 0.16], ["Tapa", "f4f7fb", 0.26]],
	"aspirador": [["Base", "3b4468", 0.24], ["Motor", "8d98b8", 0.36], ["Batería", "ff9f1c", 0.24], ["Tapa", "f4f7fb", 0.2]],
	"solar": [["Marco", "8d98b8", 0.2], ["Celdas", "2447a8", 0.14], ["Cableado", "ffd21f", 0.12], ["Cristal", "bfe6ff", 0.12]],
	"reloj": [["Caja", "1d2b5e", 0.26], ["Batería", "ff9f1c", 0.2], ["Sensor", "ef3b4a", 0.16], ["Pantalla", "7fd0ff", 0.14]],
	"gafas": [["Marco", "8b5fd6", 0.3], ["Lentes", "7fd0ff", 0.2], ["Placa", "2fa84f", 0.16], ["Visor", "1d2b5e", 0.22]],
	"patinete": [["Tabla", "27c3b6", 0.2], ["Batería", "ff9f1c", 0.26], ["Placa", "2fa84f", 0.16], ["Tapa", "3b4468", 0.16]],
	"robot": [["Piernas", "3b4468", 0.34], ["Cuerpo", "ef3b4a", 0.42], ["Placa", "2fa84f", 0.16], ["Cabeza", "f4f7fb", 0.4]],
}
const SIZE := Vector2(1.5, 1.9)
var layers: Array = []
var step: int = 0
var falling: Node3D
var swing: float = 0.0
var notes: Array = []
var wrong: int = 0
var stack: Node3D
var high: float = 0.0
var opts: HBoxContainer
var phase: String = ""
var pace: float = 1.0


func trade() -> String:
	return "tecnologia"


func rounds_max() -> int:
	return 3


func objective() -> String:
	return "Monta %d aparatos capa a capa" % job.rounds


func scene() -> void:
	table(TOP)
	cyl(self, 1.5, 0.1, Vector3(0, TOP, 0.8), "dfe9ff", -1.0, 34)
	slab(self, Vector3(6.0, 0.22, 0.4), Vector3(0, 5.0, 0.4), "5a7ab0")
	cam = Kit.camera(self, Vector3(0, 6.0, 8.2), Vector3(0, 2.15, 0.6), 34.0)


func controls() -> void:
	opts = Kit.hbox(12)
	opts.custom_minimum_size = Vector2(0, 112)
	card_v.add_child(opts)


func begin() -> void:
	layers = PARTS[str(product(kind())["id"])]
	step = 0
	wrong = 0
	high = 0.1
	notes.clear()
	stack = group(Vector3(0, TOP, 0.8))
	_ask()


func clear() -> void:
	if stack != null:
		stack.queue_free()
		stack = null


func _box(l: Array) -> Node3D:
	var n := Node3D.new()
	var b := Kit.box3(n, Vector3(SIZE.x, float(l[2]), SIZE.y), Vector3(0, float(l[2]) / 2.0, 0), Color(str(l[1])))
	if str(l[0]) in ["Pantalla", "Cristal", "Lentes"]:
		b.material_override = glass(Color(Color(str(l[1])), 0.7))
	if str(l[0]) == "Placa":
		for i: int in 4:
			Kit.box3(n, Vector3(0.3, 0.1, 0.3), Vector3(-0.45 + (i % 2) * 0.9, float(l[2]) + 0.05, -0.55 + (i / 2) * 0.9), Color(["1d2b5e", "ffd21f", "ef3b4a", "8d98b8"][i]))
	return n


## La siguiente capa y dos que no tocan.
func _ask() -> void:
	phase = "pick"
	for c: Node in opts.get_children():
		opts.remove_child(c)
		c.queue_free()
	var pool: Array = []
	for k: String in PARTS:
		for l: Array in PARTS[k]:
			if not layers.any(func(x: Array) -> bool: return x[0] == l[0]) and not pool.any(func(x: Array) -> bool: return x[0] == l[0]):
				pool.append(l)
	var list: Array = [layers[step]]
	# Un señuelo de este mismo aparato (una capa posterior) y otro de fuera
	if step + 2 < layers.size():
		list.append(layers[step + 2])
	while list.size() < 3:
		list.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	for i: int in range(2, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: Array = list[i]
		list[i] = list[j]
		list[j] = t
	for l: Array in list:
		var b := Kit.button("", Color.WHITE, 22, 0, 108)
		b.name = "Part_" + str(l[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := Kit.vbox(4)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		var h := Kit.hbox(0)
		var s := Kit.panel(Color(str(l[1])), 12, 0, 0, Color("8d98b8"), 2)
		s.custom_minimum_size = Vector2(110, 44)
		h.add_child(s)
		v.add_child(h)
		v.add_child(Kit.text(str(l[0]), 22, Kit.NAVY))
		b.add_child(v)
		b.pressed.connect(_pick.bind(l))
		opts.add_child(b)
	hint_l.text = "Pon ahora: %s (%d de %d)" % [str(layers[step][0]).to_upper(), step + 1, layers.size()]
	live = true


func _pick(l: Array) -> void:
	if not live or phase != "pick" or finished or paused:
		return
	if str(l[0]) != str(layers[step][0]):
		wrong += 1
		float_text("Esa no toca aún", false, Vector2(360, 560))
		return
	Sfx.play("plop")
	falling = _box(l)
	stack.add_child(falling)
	falling.position = Vector3(-1.9, high + 1.9, 0)
	swing = -PI / 2.0
	phase = "drop"
	hint_l.text = "Toca la pantalla cuando la pieza esté justo encima"


func _unhandled_input(e: InputEvent) -> void:
	var t: InputEventScreenTouch = _touch(e)
	if t == null or not t.pressed or phase != "drop":
		return
	phase = "fall"
	var err: float = absf(falling.position.x)
	var r: String = WorkJob.judge(err, 0.13, 0.42)
	notes.append(r)
	var x: float = 0.0 if r == "perfecto" else clampf(falling.position.x, -0.5, 0.5) * 0.35
	var n: Node3D = falling
	var tw := n.create_tween()
	tw.tween_property(n, "position:y", high, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(n, "position:x", x, 0.08)
	tw.tween_callback(func() -> void: _landed(r))


func _landed(r: String) -> void:
	high += float(layers[step][2])
	step += 1
	Sfx.play("ratchet")
	shake(0.04)
	if step < layers.size():
		float_text({"perfecto": "¡Encaja!", "bien": "Casi centrada", "mal": "Torcida"}[r], r != "mal", Vector2(360, 480))
		_ask()
		return
	phase = "done"
	live = false
	if wrong > 0 and notes.count("perfecto") == notes.size():
		notes.append("bien")
	var p := Kit.m3(model(kind()), stack, Vector3(0, high, 0), 0.1, 0.4)
	p.create_tween().tween_property(p, "scale", Vector3.ONE * 1.7, 0.35).set_trans(Tween.TRANS_BACK)
	close(WorkJob.merge(notes), Vector2(360, 440), ["¡Montaje perfecto!", "¡Funciona!", "No enciende"])


func process_game(delta: float) -> void:
	if phase == "drop" and falling != null:
		swing += delta * pace * (1.9 + step * 0.18)
		falling.position.x = sin(swing) * 1.9
