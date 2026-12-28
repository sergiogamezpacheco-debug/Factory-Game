class_name App
extends Node
## Cambia entre pantallas. La partida vive en el autoload Game.

var screen: Screen
var factory_uid: int = -1
## Fábrica cuyos minijuegos se practican en la pantalla MINIJUEGOS.
var lab_type: String = "alimentacion"


func _ready() -> void:
	add_to_group("app")
	Game.company.breakdown.connect(func(_s: String) -> void:
		Sfx.play("breakdown")
		Sfx.vibrate_double())
	Game.company.message.connect(func(t: String) -> void:
		if t.contains("ha pagado"):
			Sfx.play("cash"))
	Game.company.goal_done.connect(func(t: String) -> void:
		Sfx.play("achievement" if t.begins_with("¡Logro") else "mission")
		if screen != null:
			screen.toast(t))
	show_map()
	if not in_test() or OS.get_environment("SF_SPLASH") == "1":
		var sp := Splash.new()
		screen.add_child(sp)
		sp.setup(screen as MapScreen)


## Pruebas automáticas: sin portada, diálogos ni estrenos que salgan solos.
static func in_test() -> bool:
	var cs: Node = (Engine.get_main_loop() as SceneTree).current_scene
	return cs != null and (cs.scene_file_path.begins_with("res://tests/") or cs.scene_file_path.begins_with("res://mockups/"))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		back()


## Botón atrás de Android (no cierra el juego):
## minijuego → pregunta si salir; ventana abierta → la cierra; fábrica, puerto o MINIJUEGOS → mapa;
## en el mapa → cancela la colocación o pregunta si salir del juego.
func back() -> void:
	if screen == null:
		return
	if screen is MinigameScreen:
		var mg := screen as MinigameScreen
		if mg.finished:
			mg.go_back()
		elif mg.paused:
			mg.resume()
		else:
			mg.request_exit()
		return
	var open: bool = false
	for c: Node in screen.ui.get_children():
		if c.is_in_group("modal"):
			open = true
	if open:
		Kit.close_modals(screen.ui)
		return
	if screen is MapScreen:
		var ms := screen as MapScreen
		if ms.placing != "":
			ms._cancel()
			return
		_ask_quit()
		return
	show_map()


func _ask_quit() -> void:
	var col := Kit.modal(screen.ui, "¿Salir de Sort Factory?", 660.0, false)
	col.add_child(Kit.text("Tu partida se guarda.", 22, Kit.NAVY))
	var row := Kit.hbox(14)
	var stay := Kit.button("SEGUIR", Kit.GREEN, 24, 220, 76)
	stay.name = "Stay"
	stay.pressed.connect(func() -> void: Kit.close_modals(screen.ui))
	row.add_child(stay)
	var leave := Kit.button("SALIR", Kit.RED, 24, 220, 76)
	leave.name = "QuitGame"
	leave.pressed.connect(func() -> void:
		Game.save()
		get_tree().quit())
	row.add_child(leave)
	col.add_child(row)


## Cortinilla corta entre pantallas.
var _curtain: ColorRect


func _fade() -> void:
	if _curtain == null:
		var layer := CanvasLayer.new()
		layer.layer = 40
		add_child(layer)
		_curtain = ColorRect.new()
		_curtain.color = Color("1d2b5e")
		_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
		_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(_curtain)
	_curtain.modulate.a = 0.85
	_curtain.create_tween().tween_property(_curtain, "modulate:a", 0.0, 0.22)


func _open(s: Screen) -> void:
	_fade()
	s.app = self
	Sfx.hum(false)
	Sfx.ambient("")
	Sfx.place(_place_of(s))
	if screen != null:
		screen.queue_free()
	screen = s
	add_child(s)


func show_map(open_catalog: bool = false) -> void:
	var s := MapScreen.new()
	s.open_catalog_on_start = open_catalog
	_open(s)


func show_factory(uid: int = -1, panel: String = "") -> void:
	var c: Company = Game.company
	if c.factory_by_uid(uid).is_empty():
		var list: Array[Dictionary] = c.factories()
		if list.is_empty():
			show_map()
			return
		uid = int(list[0]["uid"])
	factory_uid = uid
	var s := FactoryScreen.new()
	s.uid = uid
	s.open_panel = panel
	_open(s)


func show_port(uid: int, panel: String = "") -> void:
	var s := PortScreen.new()
	s.uid = uid
	s.open_panel = panel
	_open(s)


func show_rail(uid: int, panel: String = "") -> void:
	var s := RailScreen.new()
	s.uid = uid
	s.open_panel = panel
	_open(s)


func show_recycle(uid: int) -> void:
	var s := RecycleScreen.new()
	s.uid = uid
	_open(s)


func show_cafe(uid: int) -> void:
	var s := CafeScreen.new()
	s.uid = uid
	_open(s)


## Pedidos de todas las fábricas, o solo de una.
func show_orders(only: int = -1) -> void:
	var s := OrdersScreen.new()
	s.only = only
	_open(s)


## Cuentas de la empresa, o de una fábrica.
func show_company(only: int = -1) -> void:
	var s := CompanyScreen.new()
	s.only = only
	_open(s)


func show_bank() -> void:
	_open(BankScreen.new())


func show_pass() -> void:
	_open(PassScreen.new())


func show_people() -> void:
	_open(PeopleScreen.new())


func show_lab() -> void:
	_open(LabScreen.new())


## uid < 0: modo práctica (sin efecto en la economía).
## kind: producto elegido en Producción (-1 = lo que falte para los pedidos).
func show_minigame(script: Script, uid: int = -1, kind: int = -1) -> void:
	var s: MinigameScreen = script.new()
	s.uid = uid
	s.make_kind = kind
	_open(s)


## Música de cada sitio.
func _place_of(s: Screen) -> String:
	if s is CafeScreen or s is CafeShiftScreen or s is BakeryShiftScreen or s is GrillShiftScreen or s is ShopShiftScreen:
		return "cafe"
	if s is MinigameScreen:
		return "juego"
	if s is FactoryScreen or s is PortScreen or s is RailScreen or s is RecycleScreen:
		return "fabrica"
	return "mapa"


## Reto del día: el minijuego de hoy con la misma partida para todos.
func show_daily() -> void:
	var d: Dictionary = Records.daily(Game.company, LabScreen.DAILY_POOL)
	lab_type = str(d["type"])
	var s: MinigameScreen = LabScreen.script_for(str(d["id"])).new()
	s.daily = true
	seed(int(d["seed"]))
	_open(s)
	randomize()
