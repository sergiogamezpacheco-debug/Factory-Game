class_name Bar
extends Control
## Barra de progreso redondeada con valor animable.

var fill: Color = Color("3cbf4f")
var star: bool = false
var value: float = 0.0:
	set(v):
		value = clampf(v, 0.0, 1.0)
		queue_redraw()


func _init(w: float = 200.0, h: float = 20.0, color: Color = Color("3cbf4f"), with_star: bool = false) -> void:
	custom_minimum_size = Vector2(w, h)
	fill = color
	star = with_star
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var h: float = size.y
	var r: int = int(h / 2.0)
	draw_style_box(Kit.sb(Color("1b2a55"), r, Color.TRANSPARENT, 0, 0, 0), Rect2(Vector2.ZERO, size))
	if value > 0.0:
		var f := Kit.sb(fill, maxi(r - 2, 1), Color.TRANSPARENT, 0, 0, 0)
		f.shadow_size = 0
		var w: float = maxf((size.x - 4.0) * value, h - 4.0)
		draw_style_box(f, Rect2(2, 2, w, h - 4.0))
		draw_rect(Rect2(r, 4, maxf(w - r * 2.0, 0.0), h * 0.2), Color(1, 1, 1, 0.3))
	if star:
		var p := Vector2(size.x * maxf(value, 0.06), h / 2.0)
		draw_colored_polygon(Kit.star_points(p, h * 0.95), Color("b7790b"))
		draw_colored_polygon(Kit.star_points(p - Vector2(0, 1), h * 0.8), Color("ffd21f"))
