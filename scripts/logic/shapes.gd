class_name Shapes
extends RefCounted
## Siluetas de los productos, tumbadas (x, z) con la cabeza hacia -z. Caben en 0,56 × 0,84 (algún saliente pasa un poco).

static var _cache: Dictionary = {}


static func oval(c: Vector2, r: Vector2, n: int = 20) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in n:
		out.append(c + Vector2(cos(TAU * i / n) * r.x, sin(TAU * i / n) * r.y))
	return out


static func box(c: Vector2, s: Vector2, r: float = 0.06) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k: int in 4:
		var q := Vector2([1, -1, -1, 1][k], [1, 1, -1, -1][k])
		for i: int in 4:
			out.append(c + q * (s / 2.0 - Vector2(r, r)) + Vector2.from_angle(PI / 2.0 * (k + i / 3.0)) * r)
	return out


static func join(parts: Array[PackedVector2Array]) -> PackedVector2Array:
	var acc: PackedVector2Array = parts[0]
	for i: int in range(1, parts.size()):
		acc = Geometry2D.merge_polygons(acc, parts[i])[0]
	return acc


## Silueta de cada producto.
static func shape(type: String, kind: int) -> PackedVector2Array:
	var key: String = "%s%d" % [type, kind]
	if _cache.has(key):
		return _cache[key]
	var p := PackedVector2Array()
	match key:
		"golosinas0":
			p = join([oval(Vector2.ZERO, Vector2(0.23, 0.25)),
				PackedVector2Array([Vector2(-0.05, -0.18), Vector2(0.05, -0.18), Vector2(0.19, -0.41), Vector2(0, -0.36), Vector2(-0.19, -0.41)]),
				PackedVector2Array([Vector2(0.05, 0.18), Vector2(-0.05, 0.18), Vector2(-0.19, 0.41), Vector2(0, 0.36), Vector2(0.19, 0.41)])])
		"golosinas1", "jugueteria1":
			p = join([oval(Vector2(0, 0.1), Vector2(0.18, 0.2)), oval(Vector2(0, -0.19), Vector2(0.17, 0.155)),
				oval(Vector2(-0.135, -0.32), Vector2(0.075, 0.075), 12), oval(Vector2(0.135, -0.32), Vector2(0.075, 0.075), 12),
				oval(Vector2(-0.2, 0.03), Vector2(0.075, 0.1), 12), oval(Vector2(0.2, 0.03), Vector2(0.075, 0.1), 12),
				oval(Vector2(-0.12, 0.3), Vector2(0.09, 0.11), 12), oval(Vector2(0.12, 0.3), Vector2(0.09, 0.11), 12)])
		"golosinas2":
			p = join([oval(Vector2(0, -0.14), Vector2(0.27, 0.27), 24), box(Vector2(0, 0.25), Vector2(0.09, 0.34), 0.02)])
		"golosinas3":
			p = box(Vector2.ZERO, Vector2(0.34, 0.68), 0.07)
		"jugueteria0":
			p = oval(Vector2.ZERO, Vector2(0.28, 0.28), 24)
		"jugueteria2":
			p = join([box(Vector2(0, 0.17), Vector2(0.56, 0.28), 0.03), box(Vector2(0, -0.1), Vector2(0.28, 0.32), 0.03), box(Vector2(0, -0.29), Vector2(0.12, 0.1), 0.02)])
		"jugueteria3":
			p = join([box(Vector2.ZERO, Vector2(0.62, 0.3), 0.08), box(Vector2(-0.18, 0), Vector2(0.13, 0.4), 0.03), box(Vector2(0.18, 0), Vector2(0.13, 0.4), 0.03)])
		"golosinas4":
			p = box(Vector2.ZERO, Vector2(0.44, 0.74), 0.05)
		"golosinas5":
			p = join([oval(Vector2(0, -0.08), Vector2(0.27, 0.27), 28), box(Vector2(0.21, 0.17), Vector2(0.12, 0.48), 0.05)])
		"golosinas6":
			p = box(Vector2.ZERO, Vector2(0.5, 0.5), 0.14)
		"golosinas7":
			for i: int in 32:
				var a: float = TAU * i / 32.0
				p.append(Vector2(cos(a) * 0.27 * (1.0 + 0.16 * sin(a)), sin(a) * 0.36))
		"jugueteria4":
			p = join([oval(Vector2(0, -0.25), Vector2(0.16, 0.16)), PackedVector2Array([Vector2(-0.08, -0.12), Vector2(0.08, -0.12), Vector2(0.25, 0.24), Vector2(-0.25, 0.24)]),
				box(Vector2(0, -0.02), Vector2(0.48, 0.1), 0.04), box(Vector2(-0.09, 0.3), Vector2(0.11, 0.24), 0.04), box(Vector2(0.09, 0.3), Vector2(0.11, 0.24), 0.04)])
		"jugueteria5":
			p = join([box(Vector2(0, 0.05), Vector2(0.46, 0.46), 0.03), oval(Vector2(0, -0.24), Vector2(0.1, 0.1))])
			p = Geometry2D.clip_polygons(p, oval(Vector2(0, 0.24), Vector2(0.09, 0.09)))[0]
		"jugueteria6":
			p = join([box(Vector2(0, 0.0), Vector2(0.15, 0.8), 0.07), box(Vector2(0, -0.08), Vector2(0.62, 0.17), 0.06), box(Vector2(0, 0.32), Vector2(0.32, 0.11), 0.04)])
		"jugueteria7":
			p = join([oval(Vector2(0, -0.22), Vector2(0.15, 0.15)), PackedVector2Array([Vector2(-0.07, -0.12), Vector2(0.07, -0.12), Vector2(0.2, 0.26), Vector2(-0.2, 0.26)]), box(Vector2(0, 0.31), Vector2(0.5, 0.14), 0.05)])
		"alimentacion0", "alimentacion1", "alimentacion2", "alimentacion3":
			p = join([box(Vector2(0, 0.1), Vector2(0.52, 0.64), 0.09), box(Vector2(0, -0.27), Vector2(0.2, 0.3), 0.04)])
		"alimentacion4":
			p = join([PackedVector2Array([Vector2(-0.29, -0.24), Vector2(0.29, -0.24), Vector2(0.23, 0.42), Vector2(-0.23, 0.42)]), box(Vector2(0, -0.26), Vector2(0.62, 0.08), 0.03), box(Vector2(0.09, -0.36), Vector2(0.06, 0.2), 0.02)])
		"alimentacion5":
			p = box(Vector2(0, 0.05), Vector2(0.56, 0.7), 0.05)
		"alimentacion6":
			p = join([PackedVector2Array([Vector2(-0.29, -0.16), Vector2(0.29, -0.16), Vector2(0.24, 0.4), Vector2(-0.24, 0.4)]), oval(Vector2(-0.12, -0.2), Vector2(0.16, 0.16)), oval(Vector2(0.12, -0.2), Vector2(0.16, 0.16)), oval(Vector2(0, -0.29), Vector2(0.15, 0.13))])
		"alimentacion7":
			p = join([PackedVector2Array([Vector2(-0.29, -0.22), Vector2(0.29, -0.22), Vector2(0.24, 0.38), Vector2(-0.24, 0.38)]), box(Vector2(0, -0.24), Vector2(0.64, 0.09), 0.03)])
		_:
			p = oval(Vector2.ZERO, Vector2(0.24, 0.3))
	if Geometry2D.is_polygon_clockwise(p):
		p.reverse()
	_cache[key] = p
	return p
