class_name Hud
extends CanvasLayer
## Interfaz vertical: movimientos, estrellas, ayuda, victoria y derrota.

signal restart_requested

var restart_button: Button
var end_restart_button: Button
var moves_label: Label
var remaining_label: Label
var hint_label: Label
var end_panel: Control
var end_title: Label
var end_detail: Label
var end_stars: StarRow
var stars: StarRow


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_top(root)
	_build_bottom(root)
	_build_end(root)


func set_moves(value: int) -> void:
	moves_label.text = str(value)
	moves_label.pivot_offset = moves_label.size / 2.0
	moves_label.scale = Vector2.ONE * 1.35
	moves_label.create_tween().tween_property(moves_label, "scale", Vector2.ONE, 0.2)


func set_progress(remaining: int, star_count: int) -> void:
	remaining_label.text = "Quedan %d" % remaining
	stars.filled = star_count


func set_hint(text: String) -> void:
	hint_label.text = text


func show_end(victory: bool, star_count: int, detail: String) -> void:
	end_title.text = "¡NIVEL SUPERADO!" if victory else "SIN MOVIMIENTOS"
	end_detail.text = detail
	end_stars.filled = star_count if victory else 0
	end_restart_button.text = "JUGAR DE NUEVO" if victory else "REINTENTAR"
	end_panel.visible = true
	var card: Control = end_panel.get_child(0).get_child(0)
	await get_tree().process_frame
	card.pivot_offset = card.size / 2.0
	card.scale = Vector2.ONE * 0.4
	card.create_tween().tween_property(card, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Margen superior para muescas y barra de estado.
func _top_inset() -> float:
	if not OS.has_feature("mobile"):
		return 0.0
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var window: Vector2i = DisplayServer.window_get_size()
	return float(safe.position.y) * get_viewport().get_visible_rect().size.y / maxf(window.y, 1.0)


func _build_top(root: Control) -> void:
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	row.offset_left = 20
	row.offset_right = -20
	row.offset_top = 20 + _top_inset()
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(row)

	var level_panel := PanelContainer.new()
	level_panel.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.BLUE))
	level_panel.custom_minimum_size = Vector2(170, 0)
	var level_column := VBoxContainer.new()
	level_column.add_child(UiStyle.label("NIVEL 1", 32))
	remaining_label = UiStyle.label("", 24)
	level_column.add_child(remaining_label)
	level_panel.add_child(level_column)
	row.add_child(level_panel)

	var star_panel := PanelContainer.new()
	star_panel.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.CREAM))
	star_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stars = StarRow.new(26.0)
	star_panel.add_child(stars)
	row.add_child(star_panel)

	var moves_panel := PanelContainer.new()
	moves_panel.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.NAVY))
	moves_panel.custom_minimum_size = Vector2(190, 0)
	var moves_column := VBoxContainer.new()
	moves_column.add_theme_constant_override("separation", -6)
	moves_column.add_child(UiStyle.label("Movimientos", 22))
	moves_label = UiStyle.label("0", 52)
	moves_column.add_child(moves_label)
	moves_panel.add_child(moves_column)
	row.add_child(moves_panel)


func _build_bottom(root: Control) -> void:
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_left = 20
	row.offset_right = -20
	row.offset_top = -128
	row.offset_bottom = -24
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(row)

	var hint_panel := PanelContainer.new()
	hint_panel.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.CREAM))
	hint_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_label = UiStyle.label("", 27, UiStyle.NAVY)
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_panel.add_child(hint_label)
	row.add_child(hint_panel)

	restart_button = UiStyle.button("Reiniciar", UiStyle.ORANGE, 30)
	restart_button.custom_minimum_size = Vector2(190, 96)
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	row.add_child(restart_button)


func _build_end(root: Control) -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.08, 0.1, 0.25, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.visible = false
	root.add_child(shade)
	end_panel = shade

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.BLUE, 44))
	card.custom_minimum_size = Vector2(600, 0)
	center.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 28)
	card.add_child(column)
	end_title = UiStyle.label("", 52)
	column.add_child(end_title)
	end_stars = StarRow.new(64.0)
	column.add_child(end_stars)
	end_detail = UiStyle.label("", 30)
	column.add_child(end_detail)
	end_restart_button = UiStyle.button("", UiStyle.GREEN, 40)
	end_restart_button.pressed.connect(func() -> void: restart_requested.emit())
	column.add_child(end_restart_button)
