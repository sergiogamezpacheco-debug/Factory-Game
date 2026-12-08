class_name UiStyle
extends RefCounted
## Estilo común de la interfaz: paneles gruesos y redondeados, tipo juguete.

const BLUE := Color("2f6fe0")
const NAVY := Color("23346b")
const GREEN := Color("3fc24f")
const ORANGE := Color("ffa21f")
const CREAM := Color("fff8ec")


static func box(color: Color, radius: int = 28) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_border_width_all(4)
	style.border_width_bottom = 10
	style.border_color = color.darkened(0.3)
	style.set_content_margin_all(14)
	style.shadow_color = Color(0, 0, 0, 0.22)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 5)
	return style


static func label(text: String, size: int, color: Color = Color.WHITE) -> Label:
	var node := Label.new()
	node.text = text
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_color_override("font_outline_color", NAVY)
	node.add_theme_constant_override("outline_size", 8 if color == Color.WHITE else 0)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func button(text: String, color: Color, size: int = 34) -> Button:
	var node := Button.new()
	node.text = text
	node.focus_mode = Control.FOCUS_NONE
	node.custom_minimum_size = Vector2(96, 96)
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_outline_color", NAVY)
	node.add_theme_constant_override("outline_size", 8)
	for state_name: String in ["normal", "hover", "focus"]:
		node.add_theme_stylebox_override(state_name, box(color))
	node.add_theme_stylebox_override("pressed", box(color.darkened(0.15)))
	return node
