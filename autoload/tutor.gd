extends CanvasLayer
## Tutorial guiado de la primera partida: un bocadillo con el paso actual y un marco que resalta lo
## que hay que tocar. Avanza solo al detectar lo que hace el jugador; se puede saltar.
## El paso se guarda en la partida (Company.tutorial; 99 = terminado).

const DONE: int = 99
const STEPS: Array = [
	["¡Hola! Soy Carmen, tu encargada. Vamos a montar tu primera fábrica. Pulsa CONSTRUIR.", ["Catalog"]],
	["Elige ALIMENTACIÓN: es la más rápida para empezar. Pulsa CONSTRUIR.", ["Place_alimentacion"]],
	["Las parcelas libres brillan en verde. Toca la que quieras (ya hay una elegida) y pulsa CONSTRUIR.", ["Confirm"]],
	["Elige proveedor y después empresa de logística: más barato o más fiable, tú decides.", []],
	["¡Fábrica construida! Tócala en el mapa: sale su barra. Pulsa ENTRAR.", ["Enter"]],
	["Ha llegado tu primer lote. Toca RECEPCIÓN y pulsa ENTRAR para revisar las cajas.", ["Play", "Card_recepcion"]],
	["Ahora PRODUCCIÓN: convierte la mercancía en productos. Toca la sección y ENTRAR.", ["Play", "Card_produccion"]],
	["EMPAQUETADO: prepara un pedido con lo que has fabricado.", ["Play", "Card_empaquetado"]],
	["EXPEDICIÓN: carga el camión y envía el pedido al cliente.", ["Play", "Card_expedicion"]],
	["Contrata trabajadores para que la fábrica funcione sola. Toca una sección y pulsa CONTRATAR.", ["Cand0", "Hire_", "Card_recepcion"]],
	["Cuando el camión entregue, saldrá una moneda sobre la fábrica. Vuelve al MAPA y toca el edificio para cobrar.", ["Nav0"]],
	["¡Ya sabes lo básico! Los sueldos se pagan juntos cada domingo: arriba ves cuánto llevas. Mejora la fábrica, cumple pedidos y sube de nivel para desbloquear más.", []],
]

var bubble: PanelContainer
var label: Label
var ok_b: Button
var ring: Control
var _t: float = 0.0
var _target_rect := Rect2()


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	ring = Control.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring.draw.connect(_draw_ring)
	add_child(ring)
	bubble = Kit.panel(Color(1, 1, 1, 0.97), 22, 6, 12, Color("ffc928"), 4)
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := Kit.hbox(10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := Kit.thumb("c_carmen", 78)
	row.add_child(pic)
	var col := Kit.vbox(4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label = Kit.text("", 21, Kit.NAVY)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(520, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(label)
	var br := Kit.hbox(10)
	br.alignment = BoxContainer.ALIGNMENT_END
	ok_b = Kit.button("¡VAMOS!", Kit.GREEN, 18, 150, 46)
	ok_b.name = "TutorialOk"
	ok_b.pressed.connect(func() -> void: _set_step(DONE))
	br.add_child(ok_b)
	var skip := Kit.button("SALTAR", Color("8d98b8"), 16, 120, 46)
	skip.name = "TutorialSkip"
	skip.pressed.connect(func() -> void: _set_step(DONE))
	br.add_child(skip)
	col.add_child(br)
	row.add_child(col)
	bubble.add_child(row)
	add_child(bubble)
	bubble.visible = false


func _company() -> Company:
	# En los tests automáticos el tutorial no aparece (salvo SF_TUTORIAL=1)
	var cs: Node = get_tree().current_scene
	if cs != null and cs.scene_file_path.begins_with("res://tests/") and OS.get_environment("SF_TUTORIAL") != "1":
		return null
	return Game.company


func _app() -> App:
	return get_tree().get_first_node_in_group("app") as App


func _set_step(n: int) -> void:
	var c: Company = _company()
	if c == null:
		return
	c.tutorial = n
	Game.save()


func _find(root: Node, names: Array) -> Control:
	for want: String in names:
		for n: Node in root.find_children(want + "*", "Control", true, false):
			var ctl := n as Control
			if ctl.is_visible_in_tree() and ctl.size.x > 0.0:
				return ctl
	return null


func _f() -> Dictionary:
	var c: Company = _company()
	var list: Array[Dictionary] = c.factories()
	return list[0]["factory"] if not list.is_empty() else {}


## ¿Está hecho el paso actual?
func _done(step: int, app: App) -> bool:
	var c: Company = _company()
	var f: Dictionary = _f()
	match step:
		0:
			return c.has_factory() or _find(app.screen.ui, ["Place_alimentacion"]) != null
		1:
			return c.has_factory() or (app.screen is MapScreen and (app.screen as MapScreen).placing != "")
		2:
			return c.has_factory() or _find(app.screen.ui, ["Pick_"]) != null
		3:
			return c.has_factory()
		4:
			return app.screen is FactoryScreen
		5:
			return not f.is_empty() and int(f["stock"]) > 0
		6:
			var made: int = 0
			if not f.is_empty():
				for v: Variant in f["products"]:
					made += int(v)
			return made > 0 or (not f.is_empty() and not c.packed_orders(f).is_empty())
		7:
			return not f.is_empty() and (not c.packed_orders(f).is_empty() or not (f["shipments"] as Array).is_empty())
		8:
			return not f.is_empty() and (not (f["shipments"] as Array).is_empty() and c.packed_orders(f).is_empty())
		9:
			return c.workers() > 0
		10:
			return c.stat_value("collected") > 0
	return false


func _process(delta: float) -> void:
	_t += delta
	var c: Company = _company()
	var app: App = _app()
	if c == null or app == null or app.screen == null or c.tutorial >= DONE or app.screen is MinigameScreen or not app.screen.ui.visible:
		bubble.visible = false
		_target_rect = Rect2()
		ring.queue_redraw()
		return
	# Avanza todos los pasos ya cumplidos (p. ej. si el jugador se adelanta)
	var guard: int = 0
	while c.tutorial < STEPS.size() - 1 and _done(c.tutorial, app) and guard < 12:
		c.tutorial += 1
		guard += 1
		Sfx.play("notify")
	var st: Array = STEPS[c.tutorial]
	label.text = str(st[0])
	ok_b.visible = c.tutorial == STEPS.size() - 1
	bubble.visible = true
	var target: Control = _find(app.screen.ui, st[1]) if not (st[1] as Array).is_empty() else null
	_target_rect = target.get_global_rect() if target != null else Rect2()
	var h: float = get_viewport().get_visible_rect().size.y
	bubble.reset_size()
	var bh: float = bubble.get_combined_minimum_size().y
	var top: bool = _target_rect.size.x > 0.0 and _target_rect.get_center().y > h * 0.5
	bubble.position = Vector2(14, 176 if top or _target_rect.size.x == 0.0 and app.screen is MapScreen and (app.screen as MapScreen).placing != "" else h - 128 - bh)
	if _target_rect.size.x > 0.0 and Rect2(bubble.position, bubble.size).intersects(_target_rect):
		bubble.position.y = 176 if bubble.position.y > h * 0.5 else h - 128 - bh
	ring.queue_redraw()


func _draw_ring() -> void:
	if _target_rect.size.x <= 0.0 or not bubble.visible:
		return
	var pulse: float = 6.0 + sin(_t * 6.0) * 4.0
	var r: Rect2 = _target_rect.grow(pulse)
	ring.draw_rect(r, Color("ffd21f"), false, 6.0)
	ring.draw_rect(r.grow(3), Color(1, 0.82, 0.12, 0.35), false, 4.0)
	# Flecha que señala desde arriba
	var tip := Vector2(r.get_center().x, r.position.y - 8.0 - absf(sin(_t * 5.0)) * 12.0)
	ring.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-22, -30), tip + Vector2(22, -30)]), Color("ffd21f"))
	ring.draw_rect(Rect2(tip + Vector2(-8, -58), Vector2(16, 30)), Color("ffd21f"))
