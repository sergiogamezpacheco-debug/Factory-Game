extends Node
## Calidad gráfica, accesibilidad y contador de fotogramas. Se guarda en user://opciones.cfg.
## En automático empieza en alta y baja sola si el móvil no llega a 27 fotogramas por segundo.

const CFG: String = "user://opciones.cfg"
const LEVELS: Array[String] = ["baja", "media", "alta"]
const LEVEL_NAMES: Dictionary = {"auto": "Automática", "baja": "Baja", "media": "Media", "alta": "Alta"}

var quality: String = "auto"
var auto_level: int = 2
var big_text: bool = false
var symbols: bool = true
var left_hand: bool = false
var show_fps: bool = false
var _measuring: bool = true
var _t: float = 0.0
var _frames: int = 0
var _fps_l: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# En las pruebas automáticas no hay tarjeta gráfica: ni se mide ni se guarda
	_measuring = OS.get_environment("SF_NO_SAVE") == ""
	var c := ConfigFile.new()
	if _measuring and c.load(CFG) == OK:
		quality = str(c.get_value("o", "quality", "auto"))
		auto_level = clampi(int(c.get_value("o", "auto_level", 2)), 0, 2)
		big_text = bool(c.get_value("o", "big_text", false))
		symbols = bool(c.get_value("o", "symbols", true))
		left_hand = bool(c.get_value("o", "left_hand", false))
		show_fps = bool(c.get_value("o", "fps", false))
	apply.call_deferred()


func save() -> void:
	if OS.get_environment("SF_NO_SAVE") != "":
		return
	var c := ConfigFile.new()
	for e: Array in [["quality", quality], ["auto_level", auto_level], ["big_text", big_text], ["symbols", symbols], ["left_hand", left_hand], ["fps", show_fps]]:
		c.set_value("o", e[0], e[1])
	c.save(CFG)


func level() -> int:
	return auto_level if quality == "auto" else LEVELS.find(quality)


func set_quality(q: String) -> void:
	quality = q
	if q == "auto":
		auto_level = 2
		_measuring = OS.get_environment("SF_NO_SAVE") == ""
		_t = 0.0
		_frames = 0
	apply()
	save()


func apply() -> void:
	var l: int = level()
	var vp: Viewport = get_viewport()
	vp.scaling_3d_scale = [0.7, 0.85, 1.0][l]
	vp.msaa_3d = Viewport.MSAA_2X if l == 2 else Viewport.MSAA_DISABLED
	for s: Node in get_tree().get_nodes_in_group("sun"):
		(s as DirectionalLight3D).shadow_enabled = shadows()


func shadows() -> bool:
	return level() > 0


## Cuántas cosas sueltas (peatones, copos…) se dibujan.
func detail() -> float:
	return [0.35, 0.7, 1.0][level()]


func _process(delta: float) -> void:
	if show_fps:
		if _fps_l == null:
			var layer := CanvasLayer.new()
			layer.layer = 60
			add_child(layer)
			_fps_l = Label.new()
			_fps_l.position = Vector2(8, 4)
			_fps_l.add_theme_font_size_override("font_size", 20)
			_fps_l.add_theme_color_override("font_color", Color("7dff8a"))
			_fps_l.add_theme_constant_override("outline_size", 6)
			_fps_l.add_theme_color_override("font_outline_color", Color.BLACK)
			layer.add_child(_fps_l)
		_fps_l.text = "%d fps · %s · %d MB" % [Engine.get_frames_per_second(), LEVELS[level()], OS.get_static_memory_usage() / 1048576]
	if _fps_l != null:
		_fps_l.visible = show_fps
	if not _measuring or quality != "auto" or auto_level == 0:
		return
	# Se descartan los primeros segundos (carga) y los tirones sueltos
	_t += delta
	if _t < 4.0 or delta > 0.4:
		return
	_frames += 1
	if _t < 12.0:
		return
	var fps: float = _frames / 8.0
	_t = 2.0
	_frames = 0
	if fps < 27.0:
		auto_level -= 1
		apply()
		save()


## Marca de cada color para quien no los distingue ("" si está desactivado).
func symbol(key: String) -> String:
	if not symbols:
		return ""
	return {"red": "A", "blue": "B", "green": "C", "purple": "D", "yellow": "E"}.get(key, "")
