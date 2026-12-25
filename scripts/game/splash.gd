class_name Splash
extends CanvasLayer
## Portada: el polígono vivo de fondo, el logo, los personajes y el botón JUGAR…. En temporada, con sus adornos.
## Mientras llena la barra se cargan de verdad los modelos que más se usan.

signal done

const LOOKS: Dictionary = {
	"navidad": ["NAVIDAD EN EL POLÍGONO", "c8323c", "xmas_tree", "snowman"],
	"valentin": ["SAN VALENTÍN EN EL POLÍGONO", "d6336c", "p_rosas", "p_novia"],
	"primavera": ["PRIMAVERA EN EL POLÍGONO", "2f8a4f", "p_tulipanes", "p_centro"],
	"verano": ["VERANO EN EL POLÍGONO", "e0861a", "pot_girasol", "slush"],
	"halloween": ["HALLOWEEN EN EL POLÍGONO", "6b2fa0", "pumpkin", "lollipop"],
}
const TIPS: Array[String] = ["Cargando los camiones…", "Encendiendo las máquinas…", "Abriendo las persianas…"]
static var _keep: Array[Resource] = []

var ms: MapScreen
var root: Control
var bar: Bar
var text: Label
var play: Button
var _files: Array[String] = []
var _total: int = 1
var _t: float = 0.0
var _heroes: Array[Control] = []
var _logo: Control


static func logo(parent: Control, y: float, s: float, w: float = 720.0) -> Control:
	var h := Control.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.size = Vector2(w, 260.0 * s)
	h.position = Vector2(0, y)
	h.pivot_offset = h.size / 2.0
	parent.add_child(h)
	for e: Array in [["SORT", 0.0, "ffcf2e", 150], ["FACTORY", 122.0, "ff7a3a", 118]]:
		Kit.place(h, Kit.text(str(e[0]), int(int(e[3]) * s), Color(str(e[2])), int(34 * s), Kit.NAVY), Vector2(0, float(e[1]) * s), Vector2(w, 150 * s))
	return h


func setup(m: MapScreen) -> void:
	ms = m
	layer = 30
	ms.ui.visible = false
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var h: float = ms.screen_h()
	var g := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.gradient = Gradient.new()
	gt.gradient.offsets = PackedFloat32Array([0.0, 0.42, 0.72, 1.0])
	gt.gradient.colors = PackedColorArray([Color(0.1, 0.25, 0.7, 0.85), Color(0.1, 0.25, 0.7, 0.0), Color(0.05, 0.1, 0.35, 0.0), Color(0.05, 0.1, 0.35, 0.85)])
	gt.fill_to = Vector2(0, 1)
	g.texture = gt
	g.set_anchors_preset(Control.PRESET_FULL_RECT)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(g)
	_logo = logo(root, 90, 1.0)
	var look: String = ms.world.season.look
	var wt: String = SeasonDecor.weather(ms.company.now(), look)
	if LOOKS.has(look):
		var e: Array = LOOKS[look]
		var rb := Kit.panel(Color(str(e[1])), 24, 8, 8, Color.WHITE, 4)
		rb.add_child(Kit.text(str(e[0]), 26, Kit.WHITE, 8, Color(str(e[1])).darkened(0.5)))
		Kit.place(root, rb, Vector2(100, 394), Vector2(520, 0))
		Kit.place(root, Kit.thumb_live(str(e[2]), 230, 0.3, 10.0), Vector2(-20, h - 610), Vector2(230, 230))
		Kit.place(root, Kit.thumb_live(str(e[3]), 190, -0.4, 10.0), Vector2(530, h - 580), Vector2(190, 190))
	for e: Array in [["c_carmen_cheer", -46.0], ["c_paco_cheer", 406.0]]:
		var p := Kit.thumb_live(str(e[0]), 360, 0.25, 8.0)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Kit.place(root, p, Vector2(float(e[1]), h - 510), Vector2(360, 360))
		_heroes.append(p)
	if wt != "":
		root.add_child(SeasonDecor.SkyFx.new(wt))
	text = Kit.text(TIPS[randi() % TIPS.size()], 24, Kit.WHITE, 8)
	Kit.place(root, text, Vector2(0, h - 190), Vector2(720, 36))
	bar = Bar.new(520, 34, Color("ffc21f"))
	Kit.place(root, bar, Vector2(100, h - 146), Vector2(520, 34))
	play = Kit.button("JUGAR", Kit.ORANGE, 46, 360, 118)
	play.name = "PlayGame"
	play.visible = false
	play.pressed.connect(_go)
	Kit.place(root, play, Vector2(180, h - 230), Vector2(360, 118))
	Kit.place(root, Kit.text("Lost Anarchy Games · v%s" % ProjectSettings.get_setting("application/config/version"), 20, Kit.WHITE, 6), Vector2(0, h - 80), Vector2(720, 34))
	for fn: String in ["truck", "box", "crate", "pallet_stack", "rack", "forklift", "worker_idle", "worker_work", "worker_carry", "worker_talk", "worker_cheer", "station_red", "station_green", "station_yellow", "station_grey", "open_box", "floor_tiles", "back_wall", "drink_zumo", "drink_leche", "lollipop", "gummy", "toy_teddy", "toy_car_blue", "pot_rosa", "barista", "donut", "cup_coffee", "soda", "slush", "person_0", "person_1", "person_2", "person_3", "person_4", "person_5", "loaf", "burger", "sailboat", "container_red", "container_blue", "container_green", "container_yellow"]:
		if ResourceLoader.exists("res://assets/models/v2/%s.glb" % fn):
			_files.append(fn)
	_total = maxi(1, _files.size())


func _process(delta: float) -> void:
	_t += delta
	for i: int in _heroes.size():
		_heroes[i].position.y = ms.screen_h() - 510.0 - absf(sin(_t * 3.4 + i * 0.7)) * 16.0
	_logo.scale = Vector2.ONE * (1.0 + sin(_t * 2.0) * 0.015)
	if _t < 0.25:
		return
	if not _files.is_empty():
		_keep.append(load("res://assets/models/v2/%s.glb" % _files.pop_back()))
		bar.value = 1.0 - float(_files.size()) / _total
		return
	if not play.visible:
		bar.visible = false
		text.visible = false
		play.visible = true
		play.pivot_offset = play.size / 2.0
		play.scale = Vector2.ONE * 0.4
		play.create_tween().tween_property(play, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _go() -> void:
	Sfx.play("whoosh")
	play.disabled = true
	var tw := root.create_tween()
	tw.tween_property(root, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func() -> void:
		ms.ui.visible = true
		done.emit()
		queue_free())
