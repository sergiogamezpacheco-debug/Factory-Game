class_name CafeIcon
extends Control
## Dibujo de lo que pide el cliente: rosquilla con su glaseado y topping, taza con sus capas, vaso con hielos…

var order: Dictionary = {}
var done: bool = false


static func make(o: Dictionary, px: float) -> CafeIcon:
	var c := CafeIcon.new()
	c.order = o
	c.custom_minimum_size = Vector2(px, px)
	c.size = Vector2(px, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Texto corto del pedido: «ROSQUILLA · CHOCO + COCO».
static func text_of(o: Dictionary) -> String:
	var p: Dictionary = Cafe.cfg()["options"]
	match str(o["id"]):
		"donut":
			return "ROSQUILLA · %s + %s" % [p["glazes"][int(o["glaze"])][0], p["tops"][int(o["top"])][0]]
		"coffee":
			return "CAFÉ · %s" % str(p["coffees"][int(o["kind"])]["name"]).to_upper()
		"drink":
			return "%s · %d HIELO%s%s" % [p["drinks"][int(o["drink"])][0], int(o["ice"]), "" if int(o["ice"]) == 1 else "S", " + LIMÓN" if bool(o["lemon"]) else ""]
		"shake":
			return "BATIDO · %s + %s%s" % [p["fruits"][int(o["a"])][0], p["fruits"][int(o["b"])][0], " + NATA" if bool(o["cream"]) else ""]
	return "GRANIZADO · %s ABAJO, %s ARRIBA" % [p["slush"][int(o["a"])][0], p["slush"][int(o["b"])][0]]


func _cup(x0: float, x1: float, y0: float, y1: float, taper: float, layers: Array) -> void:
	var s: float = size.x
	var pts := func(a: float, b: float) -> PackedVector2Array:
		var ya: float = lerpf(y1, y0, a)
		var yb: float = lerpf(y1, y0, b)
		var ta: float = taper * (1.0 - a)
		var tb: float = taper * (1.0 - b)
		return PackedVector2Array([Vector2(x0 + ta, ya) * s, Vector2(x1 - ta, ya) * s, Vector2(x1 - tb, yb) * s, Vector2(x0 + tb, yb) * s])
	draw_colored_polygon(pts.call(0.0, 1.0), Color("e6f3fb"))
	var y: float = 0.0
	for l: Array in layers:
		if float(l[1]) > 0.0:
			draw_colored_polygon(pts.call(y, y + float(l[1])), l[0])
			y += float(l[1])
	var o: PackedVector2Array = pts.call(0.0, 1.0)
	o.append(o[0])
	draw_polyline(o, Kit.NAVY, maxf(2.0, s * 0.035), true)


func _draw() -> void:
	var s: float = size.x
	var p: Dictionary = Cafe.cfg()["options"]
	match str(order.get("id", "")):
		"donut":
			var c := Vector2(s, s) * 0.5
			draw_circle(c, s * 0.46, Color("a8682c"))
			draw_circle(c, s * 0.43, Color("e6a452"))
			draw_circle(c, s * 0.37, Color(str(p["glazes"][int(order["glaze"])][1])))
			var tc := Color(str(p["tops"][int(order["top"])][1]))
			var k: int = int(order["top"])
			for i: int in 14:
				var a: float = i * 2.399
				var q: Vector2 = c + Vector2.from_angle(a) * s * (0.21 + 0.1 * float(i % 3) / 2.0)
				if k == 0:
					var fc: Color = [tc, Color("ffd21f"), Color("4aa8ff")][i % 3]
					draw_line(q, q + Vector2.from_angle(a * 1.7) * s * 0.07, fc.darkened(0.1), s * 0.04)
				else:
					draw_circle(q, s * (0.045 if k != 2 else 0.032), tc.darkened(0.35))
					draw_circle(q, s * (0.034 if k != 2 else 0.024), tc)
			draw_circle(c, s * 0.14, Color("a8682c"))
			draw_circle(c, s * 0.115, Color.WHITE)
		"coffee":
			var mix: Array = []
			for m: Array in p["coffees"][int(order["kind"])]["mix"]:
				mix.append([Color(str(p["pours"][m[0]])), float(m[1])])
			draw_arc(Vector2(s * 0.77, s * 0.5), s * 0.13, -PI / 2.0, PI / 2.0, 14, Kit.NAVY, s * 0.05)
			_cup(0.14, 0.76, 0.2, 0.86, 0.07, mix)
		"drink":
			_cup(0.22, 0.78, 0.14, 0.92, 0.07, [[Color(str(p["drinks"][int(order["drink"])][1])), 0.85]])
			for i: int in int(order["ice"]):
				var q := Vector2(0.4 + 0.2 * (i % 2), 0.36 + 0.16 * i) * s
				draw_rect(Rect2(q - Vector2.ONE * s * 0.08, Vector2.ONE * s * 0.16), Color("5fa8d8"))
				draw_rect(Rect2(q - Vector2.ONE * s * 0.065, Vector2.ONE * s * 0.13), Color("eaf8ff"))
			if bool(order["lemon"]):
				draw_circle(Vector2(0.8, 0.18) * s, s * 0.17, Color("c9a400"))
				draw_circle(Vector2(0.8, 0.18) * s, s * 0.14, Color("ffe94a"))
				draw_circle(Vector2(0.8, 0.18) * s, s * 0.06, Color("fff8b0"))
		"shake":
			if bool(order["cream"]):
				for q: Vector2 in [Vector2(0.36, 0.2), Vector2(0.62, 0.2), Vector2(0.5, 0.11)]:
					draw_circle(q * s, s * 0.14, Color("b9c3d8"))
				for q: Vector2 in [Vector2(0.36, 0.2), Vector2(0.62, 0.2), Vector2(0.5, 0.11)]:
					draw_circle(q * s, s * 0.115, Color.WHITE)
			_cup(0.22, 0.78, 0.24, 0.94, 0.09, [[Color(str(p["fruits"][int(order["a"])][1])), 0.5], [Color(str(p["fruits"][int(order["b"])][1])), 0.5]])
		"slush":
			var up := Color(str(p["slush"][int(order["b"])][1]))
			draw_circle(Vector2(0.5, 0.32) * s, s * 0.27, Kit.NAVY)
			draw_circle(Vector2(0.5, 0.32) * s, s * 0.235, up)
			_cup(0.2, 0.8, 0.32, 0.94, 0.1, [[Color(str(p["slush"][int(order["a"])][1])), 0.5], [up, 0.5]])
	if done:
		draw_circle(Vector2(0.78, 0.78) * s, s * 0.24, Color.WHITE)
		draw_circle(Vector2(0.78, 0.78) * s, s * 0.2, Kit.GREEN)
		draw_polyline(PackedVector2Array([Vector2(0.68, 0.78) * s, Vector2(0.76, 0.87) * s, Vector2(0.89, 0.69) * s]), Color.WHITE, s * 0.06)
