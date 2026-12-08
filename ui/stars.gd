class_name StarRow
extends Control
## Tres estrellas dibujadas; las conseguidas en amarillo.

var radius: float = 24.0
var filled: int = 3:
	set(value):
		filled = value
		queue_redraw()


func _init(star_radius: float = 24.0) -> void:
	radius = star_radius
	custom_minimum_size = Vector2(radius * 7.0, radius * 2.3)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	for i: int in 3:
		var center := Vector2(size.x / 2.0 + (i - 1) * radius * 2.3, size.y / 2.0)
		var points := PackedVector2Array()
		for k: int in 10:
			var r: float = radius if k % 2 == 0 else radius * 0.48
			points.append(center + Vector2(sin(k * PI / 5.0), -cos(k * PI / 5.0)) * r)
		draw_colored_polygon(points, Color("ffd21f") if i < filled else Color("8d98bd"))
		points.append(points[0])
		draw_polyline(points, Color("a8620c") if i < filled else Color("5a648c"), radius * 0.13, true)
